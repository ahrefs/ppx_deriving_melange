Snapshot generated code for a mutually recursive parameterized type group.

  $ cat > input.ml <<'EOF'
  > type 'a rule = {
  >   terms : string list;
  >   search_location : 'a;
  > }
  > and 'a rule_group = {
  >   rules : 'a t list;
  > }
  > and 'a t =
  >   | Rule of 'a rule
  >   | Group of 'a rule_group
  > [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  $ ocamlformat --enable-outside-detected-project --impl output.ml
  type 'a rule = { terms : string list; search_location : 'a }
  and 'a rule_group = { rules : 'a t list }
  and 'a t = Rule of 'a rule | Group of 'a rule_group [@@deriving eq]
  
  include struct
    let _ = fun (_ : 'a rule) -> ()
    let _ = fun (_ : 'a rule_group) -> ()
    let _ = fun (_ : 'a t) -> ()
  
    let rec equal_rule : ('a -> 'a -> bool) -> 'a rule -> 'a rule -> bool =
     fun poly_a ->
      fun lhs ->
       fun rhs ->
        (let rec loop x y =
           match (x, y) with
           | [], [] -> true
           | a :: x, b :: y -> (fun (a : string) b -> a = b) a b && loop x y
           | [], _head :: _tail -> false
           | _head :: _tail, [] -> false
         in
         fun x y -> loop x y)
          lhs.terms rhs.terms
        && poly_a lhs.search_location rhs.search_location
    [@@ocaml.warning "-39"]
  
    and equal_rule_group :
        ('a -> 'a -> bool) -> 'a rule_group -> 'a rule_group -> bool =
     fun poly_a ->
      fun lhs ->
       fun rhs ->
        (let rec loop x y =
           match (x, y) with
           | [], [] -> true
           | a :: x, b :: y -> (equal poly_a) a b && loop x y
           | [], _head :: _tail -> false
           | _head :: _tail, [] -> false
         in
         fun x y -> loop x y)
          lhs.rules rhs.rules
    [@@ocaml.warning "-39"]
  
    and equal : ('a -> 'a -> bool) -> 'a t -> 'a t -> bool =
     fun poly_a ->
      fun a ->
       fun b ->
        match (a, b) with
        | Rule a0, Rule b0 -> (equal_rule poly_a) a0 b0
        | Group a0, Group b0 -> (equal_rule_group poly_a) a0 b0
        | Rule _0, _ -> false
        | Group _0, _ -> false
    [@@ocaml.warning "-39"]
  
    let _ = equal_rule
    and _ = equal_rule_group
    and _ = equal
  end [@@ocaml.doc "@inline"] [@@merlin.hide]

Unsupported mutually recursive type groups report the unsupported member payload.

  $ cat > input.ml <<'EOF'
  > type good = Good of bad
  > and bad = Bad of (int * (int -> int))
  > [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  File "input.ml", line 2, characters 25-35:
  2 | and bad = Bad of (int * (int -> int))
                               ^^^^^^^^^^
  Error: deriving.eq doesn't support payload type int -> int
  [1]

An alias whose equality references a function from the same recursive binding
group is eta-expanded: a bare application or reference is not a valid let-rec
right-hand side.

  $ cat > input.ml <<'EOF2'
  > type poly_app = float poly_abs
  > and 'a poly_abs = 'a [@@deriving eq]
  > 
  > type a = A | B
  > and b = a [@@deriving eq]
  > EOF2
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  $ ocamlformat --enable-outside-detected-project --impl output.ml
  type poly_app = float poly_abs
  and 'a poly_abs = 'a [@@deriving eq]
  
  include struct
    let _ = fun (_ : poly_app) -> ()
    let _ = fun (_ : 'a poly_abs) -> ()
  
    let rec equal_poly_app : poly_app -> poly_app -> bool =
     fun a b -> (equal_poly_abs (fun (a : float) b -> a = b)) a b
    [@@ocaml.warning "-39"]
  
    and equal_poly_abs :
        'a. ('a -> 'a -> bool) -> 'a poly_abs -> 'a poly_abs -> bool =
     fun poly_a -> fun a b -> poly_a a b
    [@@ocaml.warning "-39"]
  
    let _ = equal_poly_app
    and _ = equal_poly_abs
  end [@@ocaml.doc "@inline"] [@@merlin.hide]
  
  type a = A | B
  and b = a [@@deriving eq]
  
  include struct
    let _ = fun (_ : a) -> ()
    let _ = fun (_ : b) -> ()
  
    let rec equal_a : a -> a -> bool =
     fun a ->
      fun b ->
       match (a, b) with
       | A, A -> true
       | B, B -> true
       | A, _ -> false
       | B, _ -> false
    [@@ocaml.warning "-39"]
  
    and equal_b : b -> b -> bool = fun a b -> equal_a a b [@@ocaml.warning "-39"]
  
    let _ = equal_a
    and _ = equal_b
  end [@@ocaml.doc "@inline"] [@@merlin.hide]

Types that use each other with other variable names keep a plain 'a.

  $ cat > input.ml <<'EOF'
  > type 'a tree = Leaf of 'a | Node of 'a forest
  > and 'b forest = Forest of 'b tree list [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  $ ocamlformat --enable-outside-detected-project --impl output.ml
  type 'a tree = Leaf of 'a | Node of 'a forest
  and 'b forest = Forest of 'b tree list [@@deriving eq]
  
  include struct
    let _ = fun (_ : 'a tree) -> ()
    let _ = fun (_ : 'b forest) -> ()
  
    let rec equal_tree : ('a -> 'a -> bool) -> 'a tree -> 'a tree -> bool =
     fun poly_a ->
      fun a ->
       fun b ->
        match (a, b) with
        | Leaf a0, Leaf b0 -> poly_a a0 b0
        | Node a0, Node b0 -> (equal_forest poly_a) a0 b0
        | Leaf _0, _ -> false
        | Node _0, _ -> false
    [@@ocaml.warning "-39"]
  
    and equal_forest : ('b -> 'b -> bool) -> 'b forest -> 'b forest -> bool =
     fun poly_b ->
      fun a ->
       fun b ->
        match (a, b) with
        | Forest a0, Forest b0 ->
            (let rec loop x y =
               match (x, y) with
               | [], [] -> true
               | a :: x, b :: y -> (equal_tree poly_b) a b && loop x y
               | [], _head :: _tail -> false
               | _head :: _tail, [] -> false
             in
             fun x y -> loop x y)
              a0 b0
    [@@ocaml.warning "-39"]
  
    let _ = equal_tree
    and _ = equal_forest
  end [@@ocaml.doc "@inline"] [@@merlin.hide]

Two parameters of one type tied through another type: equal and equal_box both
get their own 'a.

  $ cat > input.ml <<'EOF'
  > type ('a, 'b) t = Left of 'a box | Right of 'b box
  > and 'c box = Box of 'c [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  $ ocamlformat --enable-outside-detected-project --impl output.ml
  type ('a, 'b) t = Left of 'a box | Right of 'b box
  and 'c box = Box of 'c [@@deriving eq]
  
  include struct
    let _ = fun (_ : ('a, 'b) t) -> ()
    let _ = fun (_ : 'c box) -> ()
  
    let rec equal :
        'a 'b.
        ('a -> 'a -> bool) ->
        ('b -> 'b -> bool) ->
        ('a, 'b) t ->
        ('a, 'b) t ->
        bool =
     fun poly_a ->
      fun poly_b ->
       fun a ->
        fun b ->
         match (a, b) with
         | Left a0, Left b0 -> (equal_box poly_a) a0 b0
         | Right a0, Right b0 -> (equal_box poly_b) a0 b0
         | Left _0, _ -> false
         | Right _0, _ -> false
    [@@ocaml.warning "-39"]
  
    and equal_box : 'c. ('c -> 'c -> bool) -> 'c box -> 'c box -> bool =
     fun poly_c ->
      fun a -> fun b -> match (a, b) with Box a0, Box b0 -> poly_c a0 b0
    [@@ocaml.warning "-39"]
  
    let _ = equal
    and _ = equal_box
  end [@@ocaml.doc "@inline"] [@@merlin.hide]

In a group that needs 'a., every function with type parameters gets it, also
equal_other, which the group does not use at int.

  $ cat > input.ml <<'EOF'
  > type 'a box = Box of 'a
  > and 'b other = Other of 'b
  > and t = Numbers of int box | Words of string box [@@deriving eq]
  > EOF
  $ ./ppx_deriving_melange_standalone.exe -impl input.ml -o output.ml
  $ ocamlformat --enable-outside-detected-project --impl output.ml
  type 'a box = Box of 'a
  and 'b other = Other of 'b
  and t = Numbers of int box | Words of string box [@@deriving eq]
  
  include struct
    let _ = fun (_ : 'a box) -> ()
    let _ = fun (_ : 'b other) -> ()
    let _ = fun (_ : t) -> ()
  
    let rec equal_box : 'a. ('a -> 'a -> bool) -> 'a box -> 'a box -> bool =
     fun poly_a ->
      fun a -> fun b -> match (a, b) with Box a0, Box b0 -> poly_a a0 b0
    [@@ocaml.warning "-39"]
  
    and equal_other : 'b. ('b -> 'b -> bool) -> 'b other -> 'b other -> bool =
     fun poly_b ->
      fun a -> fun b -> match (a, b) with Other a0, Other b0 -> poly_b a0 b0
    [@@ocaml.warning "-39"]
  
    and equal : t -> t -> bool =
     fun a ->
      fun b ->
       match (a, b) with
       | Numbers a0, Numbers b0 -> (equal_box (fun (a : int) b -> a = b)) a0 b0
       | Words a0, Words b0 -> (equal_box (fun (a : string) b -> a = b)) a0 b0
       | Numbers _0, _ -> false
       | Words _0, _ -> false
    [@@ocaml.warning "-39"]
  
    let _ = equal_box
    and _ = equal_other
    and _ = equal
  end [@@ocaml.doc "@inline"] [@@merlin.hide]
