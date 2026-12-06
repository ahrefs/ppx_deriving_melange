A type error in generated code points at the field, constructor, tag or type
that caused it. Only the file and line are checked: the rest of the message
changes between OCaml versions.

eq: a helper function with the wrong type, used by field `a`.

  $ cat > input.ml <<'EOF'
  > type u = U
  > let equal_u (_ : int) (_ : int) = true
  > type t = {
  >   a : u;
  >   b : int;
  > } [@@deriving eq]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

ord: a helper function with the wrong type, used by field `a`.

  $ cat > input.ml <<'EOF'
  > type u = U
  > let compare_u (_ : int) (_ : int) = 0
  > type t = {
  >   a : u;
  >   b : int;
  > } [@@deriving ord]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

show: a helper function with the wrong type, used by field `a`.

  $ cat > input.ml <<'EOF'
  > type u = U
  > let pp_u (_ : int) (_ : u) = ()
  > let show_u (_ : u) = ""
  > type t = {
  >   a : u;
  >   b : int;
  > } [@@deriving show]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 5

iter: a helper function with the wrong type, used by field `a`.

  $ cat > input.ml <<'EOF'
  > type 'a u = U of 'a
  > let iter_u (_ : int) (_ : int) = ()
  > type 'a t = {
  >   a : 'a u;
  >   b : int;
  > } [@@deriving iter]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

map: a helper function with the wrong type, used by field `a`.

  $ cat > input.ml <<'EOF'
  > type 'a u = U of 'a
  > let map_u (_ : int) (_ : int) = ()
  > type 'a t = {
  >   a : 'a u;
  >   b : int;
  > } [@@deriving map]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

fold: a helper function with the wrong type, used by field `a`.

  $ cat > input.ml <<'EOF'
  > type 'a u = U of 'a
  > let fold_u (_ : int) (_ : int) = ()
  > type 'a t = {
  >   a : 'a u;
  >   b : int;
  > } [@@deriving fold]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

make: a `[@default]` with the wrong type points at the type, as in native
ppx_deriving.

  $ cat > input.ml <<'EOF'
  > type t = {
  >   a : int;
  >   b : string; [@default 1]
  > } [@@deriving make]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", lines 1-4

eq: the same helper, used by constructor `A`.

  $ cat > input.ml <<'EOF'
  > type u = U
  > let equal_u (_ : int) (_ : int) = true
  > type t =
  >   | A of u
  >   | B
  > [@@deriving eq]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

ord: the same helper, used by constructor `A`.

  $ cat > input.ml <<'EOF'
  > type u = U
  > let compare_u (_ : int) (_ : int) = 0
  > type t =
  >   | A of u
  >   | B
  > [@@deriving ord]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

iter: the same helper, used by polymorphic variant tag `A`.

  $ cat > input.ml <<'EOF'
  > type 'a u = U of 'a
  > let iter_u (_ : int) (_ : int) = ()
  > type 'a t = [
  >   | `A of 'a u
  >   | `B
  > ] [@@deriving iter]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

eq: the same helper, used by an `[%eq: ...]` extension.

  $ cat > input.ml <<'EOF'
  > type u = U
  > let equal_u (_ : int) (_ : int) = true
  > let equal_pair : int * u -> int * u -> bool =
  >   [%eq: int * u]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 4

eq: an `[@equal]` function with the wrong type.

  $ cat > input.ml <<'EOF'
  > type t = {
  >   b : (int [@equal fun x y -> x = "y"]);
  > } [@@deriving eq]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 2

show: a `[@printer]` function with the wrong type.

  $ cat > input.ml <<'EOF'
  > type t = {
  >   b : (int [@printer fun fmt x -> Format.pp_print_string fmt x]);
  > } [@@deriving show]
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | head -n 1 | cut -d, -f1,2
  File "input.ml", line 2

eq in a signature: the error for a missing `equal` points at the type in the
`.mli`.

  $ cat > input.mli <<'EOF'
  > type u = U
  > type t = A [@@deriving eq]
  > EOF
  $ cat > input.ml <<'EOF'
  > type u = U
  > type t = A
  > EOF
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.mli
  $ ocamlc -color never -w -a -c -ppx './ppx_deriving_melange_standalone.exe --as-ppx' input.ml 2>&1 | grep -o 'File "input.mli", line [0-9]*'
  File "input.mli", line 2
