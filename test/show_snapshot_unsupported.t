Every rejection path of deriving.show produces a clear error. Fully abstract
types have nothing to print.

  $ cat > input.ml <<'EOF'
  > type t [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 0-24:
  1 | type t [@@deriving show]
      ^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.show doesn't support abstract types
  [1]

Non-variable type parameters are rejected.

  $ cat > input.ml <<'EOF'
  > type _ t = T of int [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 5-6:
  1 | type _ t = T of int [@@deriving show]
           ^
  Error: deriving.show doesn't support non-variable type parameters
  [1]

Open (extensible) types are rejected.

  $ cat > input.ml <<'EOF'
  > type t = .. [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 0-29:
  1 | type t = .. [@@deriving show]
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.show doesn't support open types
  [1]

Object types are rejected.

  $ cat > input.ml <<'EOF'
  > type t = < width : int > [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 9-24:
  1 | type t = < width : int > [@@deriving show]
               ^^^^^^^^^^^^^^^
  Error: deriving.show doesn't support payload type < width: int   > 
  [1]

`as`-aliases are rejected.

  $ cat > input.ml <<'EOF'
  > type t = (int as 'x) [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 10-19:
  1 | type t = (int as 'x) [@@deriving show]
                ^^^^^^^^^
  Error: deriving.show doesn't support payload type int as 'x
  [1]

Open polymorphic variants are rejected.

  $ cat > input.ml <<'EOF'
  > type t = [> `A ] [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 9-16:
  1 | type t = [> `A ] [@@deriving show]
               ^^^^^^^
  Error: deriving.show doesn't support payload type [> `A ]
  [1]

Polymorphic variant cases with multiple (conjunctive) payloads are rejected.

  $ cat > input.ml <<'EOF'
  > type t = [ `A of int & string ] [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 11-29:
  1 | type t = [ `A of int & string ] [@@deriving show]
                 ^^^^^^^^^^^^^^^^^^
  Error: deriving.show cannot be derived for polymorphic variant cases with multiple payloads
  [1]

Universally quantified record fields are rejected.

  $ cat > input.ml <<'EOF'
  > type t = { f : 'a. 'a list } [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 15-26:
  1 | type t = { f : 'a. 'a list } [@@deriving show]
                     ^^^^^^^^^^^
  Error: deriving.show doesn't support payload type 'a . 'a list
  [1]

First-class module types are rejected.

  $ cat > input.ml <<'EOF'
  > module type S = sig
  >   val x : int
  > end
  > 
  > type t = (module S) [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 5, characters 9-19:
  5 | type t = (module S) [@@deriving show]
               ^^^^^^^^^^
  Error: deriving.show doesn't support payload type (module S)
  [1]

A first-class module type inside a rejected type is printed as written.

  $ cat > input.ml <<'EOF'
  > module type S = sig
  >   val x : int
  > end
  > 
  > type t = [> `A of (module S) ] [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 5, characters 9-30:
  5 | type t = [> `A of (module S) ] [@@deriving show]
               ^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.show doesn't support payload type [> `A of (module S) ]
  [1]

A doc comment on a record field is not printed in the error.

  $ cat > input.ml <<'EOF'
  > module type S = sig
  >   val x : int
  > end
  > 
  > type t = { f : (module S); (** the module *) } [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 5, characters 15-25:
  5 | type t = { f : (module S); (** the module *) } [@@deriving show]
                     ^^^^^^^^^^
  Error: deriving.show doesn't support payload type (module S)
  [1]

A type wildcard is rejected.

  $ cat > input.ml <<'EOF'
  > type t = _ list [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 1, characters 9-10:
  1 | type t = _ list [@@deriving show]
               ^
  Error: deriving.show doesn't support payload type _
  [1]

`ref` (like `lazy_t` and `nativeint`) is not special-cased: expansion succeeds
and references `pp_ref`, which does not exist — so use sites fail to compile
with a normal unbound-value error rather than an expansion-time one.

  $ cat > input.ml <<'EOF'
  > type t = int ref [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  $ ocamlformat --enable-outside-detected-project --impl output.ml
  type t = int ref [@@deriving show]
  
  include struct
    let _ = fun (_ : t) -> ()
  
    let rec pp : Stdlib.Format.formatter -> t -> unit =
     fun fmt x -> (pp_ref (fun fmt x -> Stdlib.Format.fprintf fmt "%d" x)) fmt x
    [@@ocaml.warning "-39"]
  
    and show : t -> string = fun x -> Stdlib.Format.asprintf "%a" pp x
    [@@ocaml.warning "-39"]
  
    let _ = pp
    and _ = show
  end [@@ocaml.doc "@inline"] [@@merlin.hide]

It does not compile, and neither do `lazy_t` and `nativeint`.

  $ for payload in "int ref" "int lazy_t" "nativeint"; do
  >   echo "type t = A of $payload [@@deriving show]" > input.ml
  >   ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | sed -n 's/.*Unbound value [^A-Za-z_]*\([A-Za-z_.]*\).*/Unbound value \1/p'
  > done
  Unbound value pp_ref
  Unbound value pp_lazy_t
  Unbound value pp_nativeint

`Nativeint.t` does not compile either: `Nativeint.pp` does not exist.

  $ cat > input.ml <<'EOF'
  > type t = A of Nativeint.t [@@deriving show]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | sed -n 's/.*Unbound value [^A-Za-z_]*\([A-Za-z_.]*\).*/Unbound value \1/p'
  Unbound value Nativeint.pp

`[@nobuiltin]` and `[@polyprinter]` have no effect.

  $ cat > input.ml <<'EOF'
  > type t = A of (int [@nobuiltin]) [@@deriving show]
  > type u = B of (int Box.t [@polyprinter fun pp fmt x -> pp fmt x]) [@@deriving show]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  $ ocamlformat --enable-outside-detected-project --impl output.ml
  type t = A of (int[@nobuiltin]) [@@deriving show]
  
  include struct
    let _ = fun (_ : t) -> ()
  
    let rec pp : Stdlib.Format.formatter -> t -> unit =
     fun fmt ->
      fun x ->
       match x with
       | A a0 ->
           Stdlib.Format.fprintf fmt "(@[<2>Input.A@ ";
           (fun fmt x -> Stdlib.Format.fprintf fmt "%d" x) fmt a0;
           Stdlib.Format.fprintf fmt "@])"
    [@@ocaml.warning "-39"]
  
    and show : t -> string =
     fun x -> match x with A a0 -> "(Input.A " ^ string_of_int a0 ^ ")"
    [@@ocaml.warning "-39"]
  
    let _ = pp
    and _ = show
  end [@@ocaml.doc "@inline"] [@@merlin.hide]
  
  type u = B of (int Box.t[@polyprinter fun pp fmt x -> pp fmt x])
  [@@deriving show]
  
  include struct
    let _ = fun (_ : u) -> ()
  
    let rec pp_u : Stdlib.Format.formatter -> u -> unit =
     fun fmt ->
      fun x ->
       match x with
       | B a0 ->
           Stdlib.Format.fprintf fmt "(@[<2>Input.B@ ";
           (Box.pp (fun fmt x -> Stdlib.Format.fprintf fmt "%d" x)) fmt a0;
           Stdlib.Format.fprintf fmt "@])"
    [@@ocaml.warning "-39"]
  
    and show_u : u -> string = fun x -> Stdlib.Format.asprintf "%a" pp_u x
    [@@ocaml.warning "-39"]
  
    let _ = pp_u
    and _ = show_u
  end [@@ocaml.doc "@inline"] [@@merlin.hide]
