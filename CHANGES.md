# Unreleased

- support OCaml 4.14
- add expression extensions `[%eq: t]`, `[%ord: t]`, and `[%show: t]`, plus the
  namespaced `[%derive.eq: t]`, `[%derive.ord: t]`, and `[%derive.show: t]`
  forms
- fix bare-attribute registration conflicts in the `eq`, `ord`, and `show`
  derivers
- support `[@printer]` on polymorphic variant tags in the `show` deriver,
  matching native `ppx_deriving` 6.2.0
- reject `type nonrec` in the `eq`, `ord`, `show`, `iter`, `map`, and `fold`
  derivers with a clear error, as native `ppx_deriving` does. A nonrec type
  that names itself, such as `type nonrec 'a t = 'a t`, used to generate
  functions that call themselves forever. This also rejects nonrec types that
  happened to work before, such as `type nonrec t = t = A | B`. `make` and
  signatures still accept `nonrec`
- print types in error messages without attributes. With ppxlib 0.39 on OCaml
  5.4 and newer, `(module S)` was printed with an internal attribute:
  `(((module S))[@ppxlib.migration.split_package_attributes_5_4 ])`. A doc
  comment on a record field was printed too
- require ppxlib 0.37 or newer
- type errors in generated code point at the field, constructor or type that
  caused them. A wrong `[@equal]` on a record field used to report
  `File "_none_", line 1`, now it reports the line of that field
- support a type used at another type argument in its own recursive group in
  the `eq`, `ord`, `show` and `iter` derivers. For example
  `type 'a nested = Leaf of 'a | Node of ('a * 'a) nested` used to fail to
  compile, and so did `type 'a box = Box of 'a and t = A of int box | B of
  string box` with `eq`, `ord` and `show`
- support types with a `constraint` and GADTs such as
  `type 'a t = I : int -> int t` in the `map` and `fold` derivers, as native
  `ppx_deriving` does. They used to fail to compile

# 0.2.0

- add `fold` deriver
- add `make` deriver
- fix a bare-attribute registration conflict in the `make` deriver

# 0.1.0

- Initial release, supporting the `eq`, `iter`, `map`, `ord`, and `show`
  derivers as a Melange-compatible subset of `ppx_deriving`
