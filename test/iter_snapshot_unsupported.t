Errors from deriving.iter for types it doesn't support. A payload without a
type variable is skipped before any check, so most cases below use `'a`. The
skipped cases are at the end.

Fully abstract types are rejected.

  $ cat > input.ml <<'EOF'
  > type t [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 0-24:
  1 | type t [@@deriving iter]
      ^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.iter doesn't support abstract types
  [1]

Open (extensible) types are rejected.

  $ cat > input.ml <<'EOF'
  > type t = .. [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 0-29:
  1 | type t = .. [@@deriving iter]
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.iter doesn't support open types
  [1]

Non-variable type parameters are rejected.

  $ cat > input.ml <<'EOF'
  > type _ t = T of int [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 5-6:
  1 | type _ t = T of int [@@deriving iter]
           ^
  Error: deriving.iter doesn't support non-variable type parameters
  [1]

Arrow payloads with a type variable are rejected.

  $ cat > input.ml <<'EOF'
  > type 'a t = F of ('a -> int) [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 18-27:
  1 | type 'a t = F of ('a -> int) [@@deriving iter]
                        ^^^^^^^^^
  Error: deriving.iter doesn't support payload type 'a -> int
  [1]

Object types with a type variable are rejected.

  $ cat > input.ml <<'EOF'
  > type 'a t = < width : 'a > [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 12-26:
  1 | type 'a t = < width : 'a > [@@deriving iter]
                  ^^^^^^^^^^^^^^
  Error: deriving.iter doesn't support payload type < width: 'a   > 
  [1]

`as`-aliases are rejected. The alias binder counts as a type variable.

  $ cat > input.ml <<'EOF'
  > type t = (int as 'x) [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 10-19:
  1 | type t = (int as 'x) [@@deriving iter]
                ^^^^^^^^^
  Error: deriving.iter doesn't support payload type int as 'x
  [1]

Open polymorphic variants with a type variable are rejected.

  $ cat > input.ml <<'EOF'
  > type 'a t = [> `A of 'a ] [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 12-25:
  1 | type 'a t = [> `A of 'a ] [@@deriving iter]
                  ^^^^^^^^^^^^^
  Error: deriving.iter doesn't support payload type [> `A of 'a ]
  [1]

Universally quantified record fields are rejected.

  $ cat > input.ml <<'EOF'
  > type t = { f : 'a. 'a list } [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 15-26:
  1 | type t = { f : 'a. 'a list } [@@deriving iter]
                     ^^^^^^^^^^^
  Error: deriving.iter doesn't support payload type 'a . 'a list
  [1]

Without a type variable, an arrow and a first-class module are skipped.

  $ cat > input.ml <<'EOF'
  > module type S = sig
  >   val x : int
  > end
  > 
  > type arrow = int -> int [@@deriving iter]
  > type packed = (module S) [@@deriving iter]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  $ ocamlformat --enable-outside-detected-project --impl output.ml
  module type S = sig
    val x : int
  end
  
  type arrow = int -> int [@@deriving iter]
  
  include struct
    let _ = fun (_ : arrow) -> ()
    let rec iter_arrow : arrow -> unit = fun _ -> () [@@ocaml.warning "-39"]
    let _ = iter_arrow
  end [@@ocaml.doc "@inline"] [@@merlin.hide]
  
  type packed = (module S) [@@deriving iter]
  
  include struct
    let _ = fun (_ : packed) -> ()
    let rec iter_packed : packed -> unit = fun _ -> () [@@ocaml.warning "-39"]
    let _ = iter_packed
  end [@@ocaml.doc "@inline"] [@@merlin.hide]

`ref` and `lazy_t` are not built in. The generated code calls `iter_ref` and
`iter_lazy_t`, so it does not compile unless the user defines them.

  $ for payload in "'a ref" "'a lazy_t"; do
  >   echo "type 'a t = A of $payload [@@deriving iter]" > input.ml
  >   ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | sed -n 's/.*Unbound value [^A-Za-z_]*\([A-Za-z_.]*\).*/Unbound value \1/p'
  > done
  Unbound value iter_ref
  Unbound value iter_lazy_t

Without a type variable, `int ref`, `int lazy_t` and `nativeint` are skipped,
so they compile.

  $ cat > input.ml <<'EOF'
  > type t = A of int ref | B of int lazy_t | C of nativeint [@@deriving iter]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml
