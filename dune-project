(lang dune 3.16)

(using melange 0.1)

(name ppx_deriving_melange)

(generate_opam_files true)

(maintainers
 "Vitalii Shapoval <vytalych@gmail.com>"
 "Ahrefs <github@ahrefs.com>")

(authors
 "Vitalii Shapoval <vytalych@gmail.com>"
 "Ahrefs <github@ahrefs.com>")

(license MIT)

(homepage "https://github.com/ahrefs/ppx_deriving_melange")

(bug_reports "https://github.com/ahrefs/ppx_deriving_melange/issues")

(source
 (github ahrefs/ppx_deriving_melange))

(package
 (name ppx_deriving_melange)
 (synopsis "Melange-compatible deriving plugins for OCaml")
 (description "A Melange-compatible subset of ppx_deriving: eq, fold, iter, make, map, ord, and show.")
 (depends
  (ocaml
   (>= "5.0.0"))
  (ppxlib
   (>= "0.37.0"))
  (melange
   (>= "5.0.0"))
  (ounit2 :with-test)
  (melange-fest :with-test)
  (conf-npm :with-test)
  (ocamlformat
   (and
    (= "0.29.0")
    :with-test))
  (ocaml-lsp-server :with-dev-setup)
  (odoc-driver :with-doc))
 (tags
  ("org:ahrefs" syntax melange ppx)))
