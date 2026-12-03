# solo

The charter of one delegate who works alone in one repository, in one file: `SOLO.md`. It
distils the charter of this repository for a project that has no coordinator, no other
delegate, and in some cases no network. The worked example of that file is the code of this
project, so the tests of this repository run it.

## Use

1. Copy `SOLO.md` into the root of the new repository, as `AGENTS.md`.
2. Add `CLAUDE.md` beside it, with the line `@AGENTS.md`, for a harness that reads `CLAUDE.md`.
3. Start the delegate. The section "How to start a project" of the file says what it does
   first.

The file needs nothing from this repository, and no network.

## Build and test

```sh
nim r koch check              # from repository root: every check a pull request runs
nim r koch test curator/solo  # this project alone, both ring sizes
```

This needs the compiler that the project pins in `solo.nimble`, and git. The tests run as a
matrix over `-d:ring.modulus=4` and `-d:ring.modulus=5`.

## Status

`SOLO.md` is at version 3. Every ring law of its worked example is verified by exhaustive
enumeration, in both ring sizes. Unreviewed by a human.
