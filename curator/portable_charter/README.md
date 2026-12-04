# portable_charter

The portable charter is the charter of one delegate who works alone in one repository. It is
portable because a project carries it into a repository of its own, and it needs nothing from this
one. `PORTABLE_CHARTER.md` holds each decision, in words that hold for any language. A style file
spells those decisions in one language, and holds a worked example: `STYLE.md` in Nim, and
`python/STYLE.md` in Python. A project takes the core and one style file. Together they distil the
charter of this repository for a project that has no coordinator, no other delegate, and in some
cases no network.

The Nim example is the code of this project, so the tests of this repository run it. This
repository holds no Python source, so the Python example lives only in its style file.

## Use

1. Copy `PORTABLE_CHARTER.md` into the root of the new repository, as `AGENTS.md`.
2. Copy the style file of the language beside it, as `STYLE.md`: `STYLE.md` for Nim, or
   `python/STYLE.md` for Python. For another language, write a style file with the sections that
   `PORTABLE_CHARTER.md`, The style file, lists.
3. Add `CLAUDE.md` beside them, with the lines `@AGENTS.md` and `@STYLE.md`, for a harness that
   reads `CLAUDE.md`.
4. Start the delegate. The section "How to start a project" of `AGENTS.md` says what it does
   first.

The two files need nothing from this repository, and no network.

## Build and test

```sh
nim r koch check              # from repository root: every check a pull request runs
nim r koch test curator/portable_charter  # this project alone, both ring sizes
```

This needs the compiler that the project pins in `portable_charter.nimble`, and git. The tests run
as a matrix over `-d:ring.modulus=4` and `-d:ring.modulus=5`.

## Status

`PORTABLE_CHARTER.md` is at version 5, `STYLE.md` is at version 2, and `python/STYLE.md` is at
version 2. Every ring law of the Nim example is verified by exhaustive enumeration, in both ring
sizes. The Python example passed its gate outside this repository (`PROVENANCE.md`, Python style).
Unreviewed by a human.
