# AGENTS.md

`ppx_deriving_melange` is a subset of `ppx_deriving` that works with Melange.
Native `ppx_deriving` is the reference: same names, attributes and output,
unless the README says otherwise.

## Build and test

- Local switch: `opam switch create . --deps-only --with-test --with-dev-setup`.
  Tests also need `node`.
- Build: `dune build`. Tests: `dune runtest`. Format: `dune build @fmt`.
- One cram test: `dune build @test/<name>`, for example
  `dune build @test/show_snapshot_records`.
- Read the diff before `dune promote`. Promote saves the current output as
  expected, bugs included.
- The `.opam` file is generated from `dune-project`. Edit `dune-project`.

## Code

- One file per deriver in `src/`. Shared code is in `src/common.ml`.
- Each deriver registers with ppxlib by itself. A check for all derivers must
  be called in each one.
- Generated code uses only the stdlib, no runtime library.
- `show` builds strings without `Format`, to keep Melange bundles small. It
  uses `Format` only for custom printers. `pp` always uses `Format`.

## Tests

Each behaviour change needs both:

- Runtime cases in `test/test_<deriver>_cases.ml`. They run natively (OUnit)
  and in node (Melange).
- Snapshots of generated code in `test/<deriver>_snapshot_<topic>.t`. Errors
  go in `<deriver>_snapshot_unsupported.t`.

A new deriver goes in `src/dune`, `test/dune` and `test/test_runtime.ml`.

## Rules

- Error text: `deriving.<name> doesn't support <thing>`.
- User-visible change: add a line under `# Unreleased` in `CHANGES.md`. Scope
  change: update the README.
- Function names start with a verb. `match` instead of `if`. No abbreviations.
- Commit messages: short, lowercase (`add fold deriver`). PRs are
  squash-merged with the PR title.
