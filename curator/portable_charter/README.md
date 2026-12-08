# portable_charter

The portable charter is the charter of one delegate who works alone in one repository. It is
portable because a project carries it into a repository of its own, and it needs nothing from this
one. `PORTABLE_CHARTER.md` holds each decision, in words that hold for any language. A style file
spells those decisions in one language, and holds a worked example.

`styles/` holds one style file for each language: `STYLE_NIM.md`, `STYLE_PYTHON.md` and
`STYLE_TYPESCRIPT.md`. A project takes the core and one style file. Together they distil the
charter of this repository for a project that has no coordinator, no other delegate, and in some
cases no network.

The Nim example is the code of this project, so the tests of this repository run it. This
repository holds no Python source, and admits TypeScript only where JavaScript is forced. So the
Python and TypeScript examples live only in their style files.

## Use

1. Copy `PORTABLE_CHARTER.md` into the root of the new repository, as `AGENTS.md`.
2. Copy the style file of the language from `styles/` beside it, as `STYLE.md`, as
   `styles/STYLE_PYTHON.md` for Python. Write a style file for another language only when the
   Architect asks for one. It holds the sections that `PORTABLE_CHARTER.md`, The style file, lists,
   and goes in `styles/`.
3. Add `CLAUDE.md` beside them, with the lines `@AGENTS.md` and `@STYLE.md`, for a harness that
   reads `CLAUDE.md`.
4. Start the delegate. The section "How to start a project" of `AGENTS.md` says what it does
   first.

The two files need nothing from this repository, and no network.

## Build and test

```sh
nim r koch check                          # from repository root: every check a pull request runs
nim r koch test curator/portable_charter  # this project alone: both ring sizes
```

This needs the compiler that the project pins in `portable_charter.nimble`, and git. The tests of
the ring run as a matrix over `-d:ring.modulus=4` and `-d:ring.modulus=5`.

## Follow the charter

The core and its styles distil the root files that `SOURCES_PORT` in
`curator/audit/src/provenance.nim` lists. They are the documents of the charter (duty 1 of
`CURATOR.md`), `AGENTS.md` and `GLOSSARY.md`. The `Ported` row of `PROVENANCE.md` names the stamp
of those files that the core last ported. Where any of them changed since, `nim r koch check` gives
a finding at that row. Then do these steps, on the branch that changed the file:

1. Read the diff of each of those files that your branch changes: `git diff origin/main...`,
   followed by `--` and the names of the files.
2. Port each rule that one delegate alone needs into `PORTABLE_CHARTER.md` or a style file.
   Compare each rule that you condense with its source, word by word, and keep each condition.
3. Write the stamp that the finding expects into the `Ported` row.

A change that the core does not carry, such as a rule of coordination, needs step 3 alone.

## Status

The core and its styles name no source, no version and no date, so each copy stands alone
(`PROVENANCE.md`, The core and the style). Each state of them is a commit of this repository, and
`git log -- curator/portable_charter/PORTABLE_CHARTER.md curator/portable_charter/styles` lists each
one. Every ring law of the Nim example is verified by exhaustive enumeration, in both ring sizes.
The Python and TypeScript examples passed their gates outside this repository (`PROVENANCE.md`,
Python style and TypeScript style). The `Ported` row names the stamp of the root files that the core
distils, as they stand. Unreviewed by a human.
