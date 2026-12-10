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
