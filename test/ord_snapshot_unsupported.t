Errors from deriving.ord for types it doesn't support.

First-class module types are rejected.

  $ cat > input.ml <<'EOF'
  > module type S = sig
  >   val x : int
  > end
  > 
  > type t = (module S) [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 5, characters 9-19:
  5 | type t = (module S) [@@deriving ord]
               ^^^^^^^^^^
  Error: deriving.ord doesn't support payload type (module S)
  [1]

Fully abstract types are rejected.

  $ cat > input.ml <<'EOF'
  > type t [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 0-23:
  1 | type t [@@deriving ord]
      ^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.ord doesn't support abstract types
  [1]

Open (extensible) types are rejected.

  $ cat > input.ml <<'EOF'
  > type t = .. [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 0-28:
  1 | type t = .. [@@deriving ord]
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.ord doesn't support open types
  [1]

Non-variable type parameters are rejected.

  $ cat > input.ml <<'EOF'
  > type _ t = T of int [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 5-6:
  1 | type _ t = T of int [@@deriving ord]
           ^
  Error: deriving.ord doesn't support non-variable type parameters
  [1]

Arrow payloads are rejected, also without a type variable.

  $ cat > input.ml <<'EOF'
  > type t = F of (int -> int) [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 15-25:
  1 | type t = F of (int -> int) [@@deriving ord]
                     ^^^^^^^^^^
  Error: deriving.ord doesn't support payload type int -> int
  [1]

Object types are rejected.

  $ cat > input.ml <<'EOF'
  > type t = < width : int > [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 9-24:
  1 | type t = < width : int > [@@deriving ord]
               ^^^^^^^^^^^^^^^
  Error: deriving.ord doesn't support payload type < width: int   > 
  [1]

`as`-aliases are rejected.

  $ cat > input.ml <<'EOF'
  > type t = (int as 'x) [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 10-19:
  1 | type t = (int as 'x) [@@deriving ord]
                ^^^^^^^^^
  Error: deriving.ord doesn't support payload type int as 'x
  [1]

Open polymorphic variants are rejected.

  $ cat > input.ml <<'EOF'
  > type 'a t = [> `A of 'a ] [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 12-25:
  1 | type 'a t = [> `A of 'a ] [@@deriving ord]
                  ^^^^^^^^^^^^^
  Error: deriving.ord doesn't support payload type [> `A of 'a ]
  [1]

Universally quantified record fields are rejected.

  $ cat > input.ml <<'EOF'
  > type t = { f : 'a. 'a list } [@@deriving ord]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 15-26:
  1 | type t = { f : 'a. 'a list } [@@deriving ord]
                     ^^^^^^^^^^^
  Error: deriving.ord doesn't support payload type 'a . 'a list
  [1]

`ref`, `lazy_t` and `nativeint` are not built in. The generated code calls
`compare_ref`, `compare_lazy_t` and `compare_nativeint`, so it does not compile
unless the user defines them.

  $ for payload in "int ref" "int lazy_t" "nativeint"; do
  >   echo "type t = A of $payload [@@deriving ord]" > input.ml
  >   ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | sed -n 's/.*Unbound value [^A-Za-z_]*\([A-Za-z_.]*\).*/Unbound value \1/p'
  > done
  Unbound value compare_ref
  Unbound value compare_lazy_t
  Unbound value compare_nativeint

`Nativeint.t` compiles through `Nativeint.compare`.

  $ cat > input.ml <<'EOF'
  > type t = A of Nativeint.t [@@deriving ord]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml
