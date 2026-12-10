open Ppxlib
open Parsetree
open Ast_helper
open Ast_builder.Default

let mkloc txt loc = { txt; loc }
let mknoloc txt = mkloc txt !default_loc
let pvar name = Pat.var (mknoloc name)
let lid_of_string s = mknoloc (Longident.parse s)

(* Runs [build] so the code it makes points at [location], e.g. a record field, marked as generated. *)
let point_generated_code_at location build =
  let loc = { location with loc_ghost = true } in
  with_default_loc loc (fun () -> build loc)

(* Builds [fun pattern -> body] with the parameter at the current location, not at _none_. *)
let build_fun_with_parameter_location label default pattern body = Exp.fun_ ~loc:!default_loc label default pattern body

let warning_attribute message =
  let loc = !default_loc in
  {
    attr_name = mkloc "ocaml.warning" loc;
    attr_payload = PStr [ pstr_eval ~loc (estring ~loc message) [] ];
    attr_loc = loc;
  }

let mangle_type_decl ~prefix type_decl =
  match type_decl.ptype_name.txt with
  | "t" -> prefix
  | name -> prefix ^ "_" ^ name

let mangle_name ~prefix = function
  | "t" -> prefix
  | name -> prefix ^ "_" ^ name

let core_type_of_type_decl
  {
    ptype_name = name;
    ptype_params;
    ptype_cstrs = _type_constraints;
    ptype_kind = _type_kind;
    ptype_private = _type_private;
    ptype_manifest = _type_manifest;
    ptype_attributes = _type_attributes;
    ptype_loc = _type_loc;
  } =
  Typ.constr (mkloc (Lident name.txt) name.loc) (List.map fst ptype_params)

let type_parameter_name ~deriver typ =
  let raise_unsupported () =
    Location.raise_errorf ~loc:typ.ptyp_loc "deriving.%s doesn't support non-variable type parameters" deriver
  in
  match typ.ptyp_desc with
  | Ptyp_var name -> name
  | Ptyp_any -> raise_unsupported ()
  | Ptyp_arrow (_argument_label, _argument_type, _return_type) -> raise_unsupported ()
  | Ptyp_tuple _tuple_types -> raise_unsupported ()
  | Ptyp_constr (_type_path, _type_args) -> raise_unsupported ()
  | Ptyp_object (_object_fields, _object_closed_flag) -> raise_unsupported ()
  | Ptyp_class (_class_path, _class_type_args) -> raise_unsupported ()
  | Ptyp_alias (_aliased_type, _alias_name) -> raise_unsupported ()
  | Ptyp_variant (_variant_fields, _variant_closed_flag, _variant_labels) -> raise_unsupported ()
  | Ptyp_poly (_type_variables, _body_type) -> raise_unsupported ()
  | Ptyp_package _package_type -> raise_unsupported ()
  | Ptyp_extension _extension -> raise_unsupported ()
  | Ptyp_open (_open_declaration, _opened_type) -> raise_unsupported ()

let get_type_parameter_names ~deriver type_decl =
  List.map
    (fun (type_param, _variance_and_injectivity) -> type_parameter_name ~deriver type_param)
    type_decl.ptype_params

(* The types a declaration is built from: constructor arguments, record fields and the manifest. *)
let get_payload_types type_decl =
  let get_field_types fields = List.map (fun field_decl -> field_decl.pld_type) fields in
  let get_constructor_types constructor =
    match constructor.pcd_args with
    | Pcstr_tuple payload_types -> payload_types
    | Pcstr_record record_fields -> get_field_types record_fields
  in
  let kind_types =
    match type_decl.ptype_kind with
    | Ptype_variant constructors -> List.concat_map get_constructor_types constructors
    | Ptype_record record_fields -> get_field_types record_fields
    | Ptype_abstract -> []
    | Ptype_open -> []
  in
  match type_decl.ptype_manifest with
  | None -> kind_types
  | Some manifest_type -> manifest_type :: kind_types

type group_use = {
  use_type : core_type;
  used_type_decl : type_declaration;
  type_args : core_type list;
}

(* Where the group's types use each other, e.g. [int box] inside [and t = A of int box]. Attributes are skipped. *)
let collect_group_uses type_decls =
  let find_type_decl name = List.find_opt (fun type_decl -> String.equal type_decl.ptype_name.txt name) type_decls in
  let collector =
    object
      inherit [group_use list] Ast_traverse.fold as super
      method! attributes _attributes uses = uses

      method! core_type typ uses =
        let uses = super#core_type typ uses in
        match typ.ptyp_desc with
        | Ptyp_constr ({ txt = Lident name; _ }, type_args) ->
          (match find_type_decl name with
          | None -> uses
          | Some used_type_decl -> { use_type = typ; used_type_decl; type_args } :: uses)
        | _other_type -> uses
    end
  in
  type_decls |> List.concat_map get_payload_types |> List.concat_map (fun typ -> collector#core_type typ [])

let rec find_class_name parent_names name =
  match Hashtbl.find_opt parent_names name with
  | None -> name
  | Some parent_name -> find_class_name parent_names parent_name

let join_classes parent_names left_name right_name =
  let left_class_name = find_class_name parent_names left_name in
  let right_class_name = find_class_name parent_names right_name in
  match String.equal left_class_name right_class_name with
  | true -> ()
  | false -> Hashtbl.replace parent_names left_class_name right_class_name

let get_variable_name typ =
  match typ.ptyp_desc with
  | Ptyp_var name -> Some name
  | _other_type -> None

(* The parameters that are type variables, e.g. [["a"]] for [('a, _) t]. Unlike [get_type_parameter_names], it never fails. *)
let get_type_variable_names type_decl =
  type_decl.ptype_params
  |> List.filter_map (fun (type_param, _variance_and_injectivity) -> get_variable_name type_param)

let has_repeated_names names = names |> List.sort_uniq String.compare |> List.length < List.length names

(* Whether a constructor returns the type at something else than distinct variables, e.g. [I : int -> int t]. *)
let has_specialized_return_type type_decl =
  let is_type_variable type_arg =
    match type_arg.ptyp_desc with
    | Ptyp_var _name -> true
    | Ptyp_any -> true
    | _other_type -> false
  in
  let is_specialized_return_type return_type =
    match return_type.ptyp_desc with
    | Ptyp_constr ({ txt = Lident _type_name; _ }, type_args) ->
      (match List.for_all is_type_variable type_args with
      | false -> true
      | true -> type_args |> List.filter_map get_variable_name |> has_repeated_names)
    | _other_type -> true
  in
  match type_decl.ptype_kind with
  | Ptype_variant constructors ->
    List.exists
      (fun constructor -> Option.fold ~none:false ~some:is_specialized_return_type constructor.pcd_res)
      constructors
  | Ptype_record _record_fields -> false
  | Ptype_abstract -> false
  | Ptype_open -> false

(* Whether the type ties its own parameters, e.g. [constraint 'a = int] or [I : int -> int t]. *)
let has_restricted_parameters type_decl =
  match type_decl.ptype_cstrs with
  | _first_type_constraint :: _remaining_type_constraints -> true
  | [] -> has_specialized_return_type type_decl

(* Whether ['a.] would fail in the group, because one of its types ties its own parameters. *)
let has_type_with_restricted_parameters type_decls = List.exists has_restricted_parameters type_decls

(* Whether plain ['a] types, shared by the whole group, would tie a parameter to a fixed type or to another parameter. *)
let is_polymorphic_group_needed ~is_use_ignored type_decls =
  let uses =
    collect_group_uses type_decls |> List.filter (fun group_use -> group_use.use_type |> is_use_ignored |> not)
  in
  let is_fixed_argument type_arg =
    match type_arg.ptyp_desc with
    | Ptyp_var _name -> false
    | _other_type -> true
  in
  match List.exists (fun group_use -> List.exists is_fixed_argument group_use.type_args) uses with
  | true -> true
  | false ->
    let parent_names = Hashtbl.create 16 in
    let join_use_classes { used_type_decl; type_args; _ } =
      let parameter_names = get_type_variable_names used_type_decl in
      match List.compare_lengths parameter_names type_args = 0 with
      | false -> ()
      | true ->
        List.iter2
          (fun parameter_name type_arg ->
            match type_arg.ptyp_desc with
            | Ptyp_var name -> join_classes parent_names parameter_name name
            | _other_type -> ())
          parameter_names type_args
    in
    List.iter join_use_classes uses;
    let has_tied_parameters type_decl =
      get_type_variable_names type_decl |> List.map (find_class_name parent_names) |> has_repeated_names
    in
    List.exists has_tied_parameters type_decls

(* Whether the group's functions get ['a.]: where plain ['a] would fail, never where ['a.] fails. *)
let is_polymorphic_annotation_needed ~is_use_ignored type_decls =
  match has_type_with_restricted_parameters type_decls with
  | true -> false
  | false -> is_polymorphic_group_needed ~is_use_ignored type_decls

(* Adds ['a.] when the group needs it, e.g. ['a. 'a box -> 'a box -> bool] when the group uses [int box]. *)
let make_type_polymorphic ~deriver ~is_polymorphic_group type_decl typ =
  match get_type_parameter_names ~deriver type_decl with
  | [] -> typ
  | parameter_names ->
  match Lazy.force is_polymorphic_group with
  | false -> typ
  | true -> typ |> Typ.poly (parameter_names |> List.map (fun name -> mkloc name type_decl.ptype_loc))

(* The function name with its type, or the name alone in a group where ['a.] fails, as in native. *)
let build_function_pattern ~has_restricted_type function_name function_type =
  match Lazy.force has_restricted_type with
  | true -> pvar function_name
  | false -> Pat.constraint_ (pvar function_name) function_type

let reject_nonrec_type_declarations ~deriver ~ctxt rec_flag =
  match rec_flag with
  | Recursive -> ()
  | Nonrecursive ->
    let loc = Expansion_context.Deriver.derived_item_loc ctxt in
    Location.raise_errorf ~loc "deriving.%s doesn't support nonrec type declarations" deriver

(* Prints a type without its own attributes or ppxlib's internal ones, e.g. "(module S)". *)
let format_type_for_error typ =
  { typ with ptyp_attributes = [] } |> Clean.remove_migration_attributes#core_type |> string_of_core_type

let rec has_functor_application = function
  | Lident _name -> false
  | Ldot (path, _name) -> has_functor_application path
  | Lapply (_left, _right) -> true

let tuple_bindings prefix tuple_types =
  let patterns, expressions =
    List.mapi
      (fun i _tuple_type ->
        let name = prefix ^ string_of_int i in
        pvar name, Exp.ident (lid_of_string name))
      tuple_types
    |> List.split
  in
  Pat.tuple patterns, expressions

let constructor_pattern name payload = Pat.construct (lid_of_string name) payload

let payload_pattern prefix payload_types =
  match payload_types with
  | [] -> None
  | [ _ ] -> Some (pvar (prefix ^ "0"))
  | _ -> Some (Pat.tuple (List.mapi (fun i _typ -> pvar (prefix ^ string_of_int i)) payload_types))

let record_payload_pattern prefix fields =
  let field_patterns =
    List.map
      (fun field_decl ->
        let field_name = field_decl.pld_name in
        let field_lid = mkloc (Lident field_name.txt) field_name.loc in
        field_lid, pvar (prefix ^ field_name.txt))
      fields
  in
  Pat.record field_patterns Closed

(* Whether the expression is a syntactic function, i.e. a valid right-hand side
   of a let-rec binding. Derivers eta-expand alias expressions that fail this
   check: a bare reference or application of a function from the same recursive
   binding group (type b = a, type t = float poly_abs) is rejected by the
   compiler. *)
let is_syntactic_function expr =
  match expr.pexp_desc with
  | Pexp_function (_parameters, _type_constraint, _body) -> true
  | _other_expression -> false

(* Conservative over-approximation of the free type variables: `as`-alias names
   and `Ptyp_poly` binders are counted too. Over-collecting only means a type is
   traversed (and possibly rejected with a clear error) instead of collapsing to
   a no-op, which is the safe direction. *)
let free_type_variables typ =
  let collector =
    object
      inherit [string list] Ast_traverse.fold as super

      method! core_type typ acc =
        let acc =
          match typ.ptyp_desc with
          | Ptyp_var name -> name :: acc
          | Ptyp_alias (_aliased_type, name) -> name.txt :: acc
          | _ -> acc
        in
        super#core_type typ acc
    end
  in
  collector#core_type typ []

let reject_free_type_variables ~deriver typ =
  match List.sort_uniq String.compare (free_type_variables typ) with
  | [] -> ()
  | _first_free_variable :: _remaining_free_variables as free_variables ->
    let named = String.concat ", " (List.map (fun name -> "'" ^ name) free_variables) in
    Location.raise_errorf ~loc:typ.ptyp_loc "deriving.%s doesn't support free type variables (%s) in [%%%s: ...]"
      deriver named deriver
