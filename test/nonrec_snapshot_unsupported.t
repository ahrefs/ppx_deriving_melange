The eq, ord, show, iter, map and fold derivers reject `type nonrec`.

eq:

  $ cat > input.ml <<'EOF'
  > type 'a t = 'a list [@@deriving eq]
  > module M = struct
  >   type nonrec 'a t = 'a t [@@deriving eq]
  > end
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml && ocamlformat --enable-outside-detected-project --impl output.ml
  File "input.ml", line 3, characters 2-41:
  3 |   type nonrec 'a t = 'a t [@@deriving eq]
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.eq doesn't support nonrec type declarations
  [1]

ord:

  $ cat > input.ml <<'EOF'
  > type 'a t = 'a list [@@deriving ord]
  > module M = struct
  >   type nonrec 'a t = 'a t [@@deriving ord]
  > end
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml && ocamlformat --enable-outside-detected-project --impl output.ml
  File "input.ml", line 3, characters 2-42:
  3 |   type nonrec 'a t = 'a t [@@deriving ord]
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.ord doesn't support nonrec type declarations
  [1]

show:

  $ cat > input.ml <<'EOF'
  > type 'a t = 'a list [@@deriving show]
  > module M = struct
  >   type nonrec 'a t = 'a t [@@deriving show]
  > end
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml && ocamlformat --enable-outside-detected-project --impl output.ml
  File "input.ml", line 3, characters 2-43:
  3 |   type nonrec 'a t = 'a t [@@deriving show]
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.show doesn't support nonrec type declarations
  [1]

iter:

  $ cat > input.ml <<'EOF'
  > type 'a t = 'a list [@@deriving iter]
  > module M = struct
  >   type nonrec 'a t = 'a t [@@deriving iter]
  > end
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml && ocamlformat --enable-outside-detected-project --impl output.ml
  File "input.ml", line 3, characters 2-43:
  3 |   type nonrec 'a t = 'a t [@@deriving iter]
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.iter doesn't support nonrec type declarations
  [1]

map:

  $ cat > input.ml <<'EOF'
  > type 'a t = 'a list [@@deriving map]
  > module M = struct
  >   type nonrec 'a t = 'a t [@@deriving map]
  > end
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml && ocamlformat --enable-outside-detected-project --impl output.ml
  File "input.ml", line 3, characters 2-42:
  3 |   type nonrec 'a t = 'a t [@@deriving map]
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.map doesn't support nonrec type declarations
  [1]

fold:

  $ cat > input.ml <<'EOF'
  > type 'a t = 'a list [@@deriving fold]
  > module M = struct
  >   type nonrec 'a t = 'a t [@@deriving fold]
  > end
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml && ocamlformat --enable-outside-detected-project --impl output.ml
  File "input.ml", line 3, characters 2-43:
  3 |   type nonrec 'a t = 'a t [@@deriving fold]
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  Error: deriving.fold doesn't support nonrec type declarations
  [1]
