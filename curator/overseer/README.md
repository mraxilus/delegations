# overseer

The checker of the repository, driven by `koch.nim` at the root. It reads the tree as git sees
it, and reports each broken rule as a finding. It also restores dependencies through Atlas,
and runs the suites of every project through testament.

What it enforces is listed once, in `CURATOR.md` under "Checks reference". The root `README.md`
links that list under "Branches and checks", and copies none of it.

Authority replicated: none. The checker holds the rules of this repository, and mirrors no
book, paper or standard.

## Build and test

```sh
nim r koch test curator/overseer                  # this project alone: every suite, as one program
nim r curator/overseer/tests/suites/test_form.nim  # one suite, while you change its module
nim r koch check                                   # every check a pull request runs
```

This needs the compiler that the project pins in `overseer.nimble`, git, and `libbrotli1`. The check
of costs needs valgrind and binutils too. Atlas and testament ship with Nim, and koch fetches the
pinned compiler where nothing on the machine serves it. The suite of the store reads the bytes of
each font face, and fetches each font face that the store lacks. So a cold store needs the network.

## Published pages

| Page | State | What it shows |
| --- | --- | --- |
| [Overseer][claims] ![][home.svg] | reference | the rules of this repository and what checks them |

[claims]: https://claude.ai/artifact/FW9fgYJKjdRBFeuSYfRS9T
[home.svg]: pages/pictures/overseer.svg

The page of the repository links the home page of each project, and the root `README.md` links it.
`nim r koch build-home` builds it (`CURATOR.md`, duty 14).

## Where to start

Read the modules in the order that their `import` lines give, then `koch.nim` at the root.
`src/overseer.nim` is the umbrella, and it does not restate that order, because a second copy
drifts. The rules are data at the top of each module, and `PROVENANCE.md` records why each one
is shaped as it is.

## Status

Each check module has its suite under `tests/suites/`, and `checker.nim` reports a module
without one. `tests/test_suites.nim` imports every suite, so testament compiles them as one
program on the compiler that this project pins. The shell steps of
`ledger.yml` and `watch.yml` have no suite. They are verified by hand through a stub for `gh`,
as `PROVENANCE.md` records. Unreviewed by a human.
