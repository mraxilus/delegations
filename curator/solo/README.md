# solo

The charter of one delegate who works alone in one repository, in two files. `SOLO.md` holds
each decision, in words that hold for any language. `STYLE.md` spells those decisions in Nim,
and holds a worked example. Together they distil the charter of this repository for a project
that has no coordinator, no other delegate, and in some cases no network. The worked example is
the code of this project, so the tests of this repository run it.

## Use

1. Copy `SOLO.md` into the root of the new repository, as `AGENTS.md`.
2. Copy `STYLE.md` beside it. For another language, write a style file with the sections that
   `SOLO.md`, The style file, lists, and copy that file as `STYLE.md` instead.
3. Add `CLAUDE.md` beside them, with the lines `@AGENTS.md` and `@STYLE.md`, for a harness that
   reads `CLAUDE.md`.
4. Start the delegate. The section "How to start a project" of `AGENTS.md` says what it does
   first.

The two files need nothing from this repository, and no network.

## Build and test

```sh
nim r koch check              # from repository root: every check a pull request runs
nim r koch test curator/solo  # this project alone, both ring sizes
```

This needs the compiler that the project pins in `solo.nimble`, and git. The tests run as a
matrix over `-d:ring.modulus=4` and `-d:ring.modulus=5`.

## Status

`SOLO.md` is at version 5, and `STYLE.md` is at version 2. Every ring law of the worked example
is verified by exhaustive enumeration, in both ring sizes. Unreviewed by a human.
