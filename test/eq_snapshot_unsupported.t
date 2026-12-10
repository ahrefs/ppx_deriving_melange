Errors from deriving.eq for types it doesn't support.

First-class module types are rejected.

  $ cat > input.ml <<'EOF'
  > module type S = sig
  >   val x : int
  > end
  > 
  > type t = (module S) [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 5, characters 9-19:
  5 | type t = (module S) [@@deriving eq]
               ^^^^^^^^^^
  Error: deriving.eq doesn't support payload type (module S)
  [1]

In a group, the first unsupported payload is reported, also when a later type
has a _ parameter.

  $ cat > input.ml <<'EOF'
  > type 'a t = A of 'a
  > and 'a u = B of < x : int >
  > and _ v = C [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 2, characters 16-27:
  2 | and 'a u = B of < x : int >
                      ^^^^^^^^^^^
  Error: deriving.eq doesn't support payload type < x: int   > 
  [1]

Fully abstract types are rejected.

  $ cat > input.ml <<'EOF'
  > type t [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 0-22:
  1 | type t [@@deriving eq]
      ^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.eq doesn't support abstract types
  [1]

Open (extensible) types are rejected.

  $ cat > input.ml <<'EOF'
  > type t = .. [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 0-27:
  1 | type t = .. [@@deriving eq]
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.eq doesn't support open types
  [1]

Non-variable type parameters are rejected.

  $ cat > input.ml <<'EOF'
  > type _ t = T of int [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 5-6:
  1 | type _ t = T of int [@@deriving eq]
           ^
  Error: deriving.eq doesn't support non-variable type parameters
  [1]

Arrow payloads are rejected, also without a type variable.

  $ cat > input.ml <<'EOF'
  > type t = F of (int -> int) [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 15-25:
  1 | type t = F of (int -> int) [@@deriving eq]
                     ^^^^^^^^^^
  Error: deriving.eq doesn't support payload type int -> int
  [1]

`as`-aliases are rejected.

  $ cat > input.ml <<'EOF'
  > type t = (int as 'x) [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 10-19:
  1 | type t = (int as 'x) [@@deriving eq]
                ^^^^^^^^^
  Error: deriving.eq doesn't support payload type int as 'x
  [1]

Open polymorphic variants are rejected.

  $ cat > input.ml <<'EOF'
  > type 'a t = [> `A of 'a ] [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 12-25:
  1 | type 'a t = [> `A of 'a ] [@@deriving eq]
                  ^^^^^^^^^^^^^
  Error: deriving.eq doesn't support payload type [> `A of 'a ]
  [1]

Universally quantified record fields are rejected.

  $ cat > input.ml <<'EOF'
  > type t = { f : 'a. 'a list } [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 15-26:
  1 | type t = { f : 'a. 'a list } [@@deriving eq]
                     ^^^^^^^^^^^
  Error: deriving.eq doesn't support payload type 'a . 'a list
  [1]

`ref`, `lazy_t` and `nativeint` are not built in. The generated code calls
`equal_ref`, `equal_lazy_t` and `equal_nativeint`, so it does not compile
unless the user defines them.

  $ for payload in "int ref" "int lazy_t" "nativeint"; do
  >   echo "type t = A of $payload [@@deriving eq]" > input.ml
  >   ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | sed -n 's/.*Unbound value [^A-Za-z_]*\([A-Za-z_.]*\).*/Unbound value \1/p'
  > done
  Unbound value equal_ref
  Unbound value equal_lazy_t
  Unbound value equal_nativeint

`Nativeint.t` compiles through `Nativeint.equal`.

  $ cat > input.ml <<'EOF'
  > type t = A of Nativeint.t [@@deriving eq]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml

A user-defined `equal_ref` is used.

  $ cat > input.ml <<'EOF'
  > let equal_ref equal a b = equal !a !b
  > type t = A of int ref [@@deriving eq]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml
