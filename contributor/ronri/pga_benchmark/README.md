# pga_benchmark

The benchmark and standing gap list for `pga`. That library is projective geometric algebra,
replicated from *Projective Geometric Algebra Illuminated* by Eric Lengyel, and developed in
[replications][replications].

The goal is one question, kept answered at library head. How far is each operation from what it
could spend, and which change closes the distance? Every operation that the library exports
is a measurand. Each one carries two lower bounds. The multivector lower bound is what the
algebra demands of any dense implementation. The type optimised lower bound is what a
hand-rolled typed reference spends, derived from Lengyel's own forms.

## Pages

A home page and three views answer the question: Progress, Performance and Proposals. Each page is
built from committed files alone. `drive` holds each file to the library at pin, and `head` holds
the pin to library head. A bar on top of each page links the home page and the three views. On the
home page, it also links the page of the repository.

`drive` also renders each page, and writes every string each page draws for `koch drive` to judge.
Then `koch drive` fails where a font face of the system draws a character beyond ASCII, or where
the browser synthesises a bold. Its own control
page proves that the render reads text in each of the five kinds of place that it holds. `drive`
itself fails where two blocks of a card touch, and a control page of the project proves that read.

| Page | State | What it shows |
|------|-------|---------------|
| [PGA Benchmark][home] | home | what a library of geometric algebra costs, and how to cut it |
| [Progress][progress] | view | library map: every Cayley table, as the library holds it at pin |
| [Performance][docket] | view | gap docket: every measurand at pin against both lower bounds |
| [Proposals][proposals] | view | every proposal in a graph and table, and marginalia |
| [P01 Cayley derivation][cayley-derivation] | proposal | every Cayley table from metric and 𝟙 |
| [P02 Typed multivectors][typed-multivectors] | withdrawn | k-vector types, now P04 and P09 |
| [P03 Partner sign][partner-sign] | proposal | sign of partner folded into its first table |
| [P04 Basis-set forms][basis-set-forms] | proposal | operator returns exactly bases it reaches |
| [P05 Multivector align][multivector-align] | proposal | multivector aligned to one cache line |
| [P06 Float width][float-width] | implemented | width of each float as a build option |
| [P07 Part scale][part-scale] | proposal | each part compared at its own scale |
| [P08 Compound tables][compound-tables] | proposal | one table for each of five chains |
| [P09 Object names][object-names] | proposal | names of objects over basis-set types |
| [P10 Homogeneous scalar][homogeneous-scalar] | proposal | scalar kept with its weight |
| [P11 Unitize general][unitize-general] | proposal | one unitize rule for any element |
| [P12 Cayley cells][cayley-cells] | proposal | each cell of a table an array with its count |
| [P13 Transform operator][transform-operator] | proposal | transform by the types of its operands |
| [P14 Typed sums][typed-sums] | proposal | sum and difference of any basis-set types and scalars |
| [P15 Narrow scale][narrow-scale] | proposal | narrowing by the zero test of `grade` |
| [P16 Typed comparison][typed-comparison] | proposal | `=~` across two basis-set types |
| [P17 Grade in place][grade-in-place] | proposal | `grade` writes its result with no copy |
| [P18 Alias results][alias-results] | proposal | alias returns its result with no copy on JS |
| [P19 Typed selection][typed-selection] | proposal | one grade of a multivector of any type |
| [P20 Typed queries][typed-queries] | proposal | antigrade, mixed test and text of any type |
| [P99 Nimony port][nimony-port] | deferred | the library ported to Nimony, until its release |

Progress and Performance show the library as it is. A **proposal** page shows a future state of the
library, argued in its `proposal.md` and checked by its evaluation. Each proposal has the same
shape, so the next exploration starts from the same frame. Each proposal page states what the
proposal depends on, and what its rejection blocks. The Proposals page names every proposal, draws
the undecided ones as a graph, and shows each selected proposal in place. Its second tab holds the
marginalia: small changes tried at pin, and notes on the library.

A **deferred** proposal waits on a release outside this project, as P99 waits on Nimony. It is
tested and reported once, its number counts down from P99, and the Architect asks for each update.

The library map on the Progress page reads the state of each box from the library at pin and from
the catalogue. A box has a table of its own, or the library builds it from other operators, or the
library lacks it. `drive` fails where the map draws a box in another state, or where the library
builds a table that no box stands for.

P12 holds each cell of a table in place, and builds on no other proposal. P01 lays out every Cayley
table of the library, and builds on P12. P08 builds on P01 and P04. P03 builds on P01, P04, P08 and
P12, and P10 on P04 and P12. P01, P03 and P10 each build cells, so each one builds on P12.

A proposal counts only the tables that the library builds at pin, as the library map shows them.
When the library adds a table, each proposal that the table concerns takes it into account.

## What pages are built from

| Directory | What it holds | Read by |
|-----------|---------------|---------|
| `baseline/` | measurements at pin, and the docket of identifiers | docket, `gaps.md` |
| `changes/` | one small change to the library for each file: why, then quoted edits | marginalia |
| `proposals/<NN>-<name>/` | `proposal.md`, `change.md` if any, `claims.json`, programs | its page |
| `evaluations/` | what each change or proposal measured when tried at pin | proposals |
| `marginalia/notes.md` | notes on library source, each quoting the lines it is about | marginalia |
| `pages/` | shell every page is built in, library map, publications | every page |

A change, a proposal and a note quote the library, and never give a line number. A quote that
does not occur once at pin is a finding, so no file points at lines that say something else.
The list of gaps is [`gaps.md`](gaps.md), generated from `baseline/` and never edited by hand.
The words are in [`GLOSSARY.md`](GLOSSARY.md).

## When the library moves

`head` fails while the pin lags library head. The daily `head` workflow runs it and keeps
one issue open until the pin follows. To follow head:

1. Bump the commit in `pga_benchmark.nimble` and `atlas.lock`, and restore with
   `nim r koch fetch-deps`.
2. Re-take the static and machine measurements with `baseline`, and re-quote each
   change, proposal and note that `drive` names. Redraw each box of the library map that `drive`
   names, and add a box for each new table.
3. Run `restamp`. It moves each timed record whose builds emit the same C to the pin, and names
   each other one. Re-take those with `bench`, `sweep` or `evaluate <name>`. Then refresh each
   figure that a text cites from them. Name the commit of each figure of a run by hand at the
   earlier pin, since "pin" in a text means the new one.
4. Run `gaps` and `drive`. Publish each page that `drive` names from its copy in `build/hosted/`,
   which holds the doctype that the host needs. Record each one with `published <name> <url>`.

The pin of tallier moves by the steps in `PROVENANCE.md`, Dependencies.

## Build and test

```sh
nim r koch check                                # repository root: every check a pull request runs
nim r koch test contributor/ronri/pga_benchmark  # this project alone, on the pinned compiler
nim r koch drive contributor/ronri/pga_benchmark  # drive, then the verdict on font faces
nim r koch count-costs contributor/ronri/pga_benchmark  # what each step that you wait for costs
nim r tools/build.nim types         # type-check the render harness, with no browser
nim r tools/build.nim drive         # project directory: drive at pin, with no verdict on font faces
nim r tools/build.nim head          # compare pin with library head, as the daily workflow does
nim r tools/build.nim bench         # five alternating runs into baseline/runtime_<algebra>.json
nim r tools/build.nim baseline      # re-record static and machine measurements after a change
nim r tools/build.nim guard         # compare the last inspection against the baselines
nim r tools/build.nim gaps          # regenerate the gaps from baseline/: their list and docket
nim r tools/build.nim evaluate all  # try every change and proposal at pin, into evaluations/
nim r tools/build.nim evaluate all --thorough  # the same, at rga3d and cga4d as well
nim r tools/build.nim restamp       # move timed records to the pin where their C is the same
nim r tools/build.nim pages         # build every page into build/<name>.html
nim r tools/build.nim worded        # the same in a false language; name words that no table holds
nim r tools/build.nim sweep         # five runs at two to six dimensions, into baseline/sweep.json
nim r tools/build.nim unitized      # point forms of Lengyel's code, into baseline/unitized.json
nim r tools/build.nim batches       # the figures of tallier, held to those of this project
```

`inspect`, `baseline`, `batches` and `drive` run valgrind, and name the gcc that builds the counted
binary. `drive` fetches the Chromium that Playwright pins. Set `PGA_CHROMIUM` to the path of a
Chromium executable, and `drive` uses that one instead. `types` and `drive` need node and npm on
`PATH`, and `nim r tools/build.nim system` names every system package.

The pin is **Nim 2.4.4**, the release that the other projects use. Release 2.4.0 is the first that
lexes each character of `pga`. Koch fetches the pin once for each machine (`GUIDE.md`, Toolchain).

Run each verb of `tools/build.nim` with the `bin/` of the pin first on `PATH`, as koch does
(`GUIDE.md`, Toolchain). The page `docket` holds a script that `nim js` emits, and another release
of Nim emits another script. Then `drive` finds that the page changed since it was published.

## Layout

```
src/pga_benchmark.nim              umbrella: algebra name and re-exports
src/pga_benchmark/catalogue.nim    every measurand as data, per algebra
src/pga_benchmark/reference/       Lengyel's typed objects and forms, rigid 4D and conformal 5D
src/pga_benchmark/widening.nim     typed objects into and out of the dense multivector
src/pga_benchmark/pools.nim        seeded operand pools, every implementation
src/pga_benchmark/measurements.nim timed loops emitted from the catalogue
src/pga_benchmark/bench.nim        entry: runtime measurements of every measurand
src/pga_benchmark/batches.nim      entry: every measurand again, timed and counted by tallier
src/pga_benchmark/inspector.nim    static measurements read out of emitted C
src/pga_benchmark/model.nim        movement from counts and sizes
src/pga_benchmark/bound.nim        multivector lower bound, derived from the algebra
src/pga_benchmark/dense.nim        dense form of each general measurand, from library's tables
src/pga_benchmark/inspect.nim      entry: static measurements of one nimcache
src/pga_benchmark/machine.nim      entry: each measurand once, in a wrapper that valgrind traces
src/pga_benchmark/trace.nim        instructions and bytes of each wrapper, read from the trace
src/pga_benchmark/guard.nim        compare static and machine measurements against the baselines
src/pga_benchmark/gaps.nim         gaps, causes, docket, rendering
src/pga_benchmark/markdown.nim     records read as blocks, and rendered for pages
src/pga_benchmark/changes.nim      changes: quoted edits, applied at pin
src/pga_benchmark/notes.nim        notes on library source, anchored by quote
src/pga_benchmark/proposals.nim    proposal directories: record, change, claims
src/pga_benchmark/evaluations.nim  try change or proposal on copy of library at pin
src/pga_benchmark/head.nim         hold pin to head, and every file and page to pin
src/pga_benchmark/pages/           shell assembly, one renderer per page kind, docket's search
src/pga_benchmark/pages/words.nim  every word that the pages show, in one table
tools/build.nim                    driver: every verb, standard library alone
tools/verbs.nim                    each verb that compiles project code, run through the driver
tools/drive/                       render harness: what pages draw and ship, and crowded cards
tests/                             suites, the testament stubs that run them, and the layout control
```

## Status

Measured on the pinned compiler and on library head `681633c`, which is the pin. The runtime
baselines were timed at the pin, or at a commit that emits the same C. Each evaluation names the
pin it was timed at. The library
stands above both lower bounds; `gaps.md` counts the gaps, and the docket shows each one.
Unreviewed by a human. See `PROVENANCE.md` for the figures, and for what each subsystem was
checked against.

[replications]: https://gitlab.com/mraxilus/replications
[home]: https://claude.ai/artifact/UVdybSYjYs3oHkt6bsR1sU
[progress]: https://claude.ai/artifact/TsUU8dwwthrgRvbAvCeinV
[docket]: https://claude.ai/artifact/XyT583x9RnTKixers2q4gT
[proposals]: https://claude.ai/artifact/CW9ZL5eotsVYrZPjMnTLoG

[cayley-derivation]: https://claude.ai/artifact/2fi2hTpobqChXSTPq4vB6q
[typed-multivectors]: https://claude.ai/artifact/V34TAWXNvrHBGN9fNBWYWX
[partner-sign]: https://claude.ai/artifact/2fUYLonsQo7ejouCvCnpWf
[basis-set-forms]: https://claude.ai/artifact/UPfjVLGbsVLBz756DMkPJe
[multivector-align]: https://claude.ai/artifact/AB3BNtWPEzguWswwnx5ckh
[float-width]: https://claude.ai/artifact/Q3R1yz93Drk7Cwq5qhymDZ

[part-scale]: https://claude.ai/artifact/6hW9rjiotnjdjBVwatW5Dj
[compound-tables]: https://claude.ai/artifact/TczTs551nkXVaWiyHzfVAn
[object-names]: https://claude.ai/artifact/XtPy7LToDTT2P8S1FfGauX
[homogeneous-scalar]: https://claude.ai/artifact/5NwSv2YW9ZfDa5BbbVrv1D
[unitize-general]: https://claude.ai/artifact/3P9PNEcD7JyH3YAb5GuUqy
[cayley-cells]: https://claude.ai/artifact/Jjeg6CQWsiY3s8b8D7KWmE
[transform-operator]: https://claude.ai/artifact/G5en4TE1nRNxAuoCHHAhsw

[typed-sums]: https://claude.ai/artifact/NdUQo9YpLqCbYi5SBpUKDB
[narrow-scale]: https://claude.ai/artifact/5RmFAuUabz3DjYGcZiaeGz
[typed-comparison]: https://claude.ai/artifact/5L9Ma72hfB29w5wKAaQdW5
[grade-in-place]: https://claude.ai/artifact/6qpsNpcaSqRkUhEzEZPfym
[alias-results]: https://claude.ai/artifact/6TYYjHHyxjJcQjHZravAMF
[typed-selection]: https://claude.ai/artifact/GS2SNTrFVykWRNeYr7uqtb
[typed-queries]: https://claude.ai/artifact/5Fx5G1aubzhcufvgzFYB5J
[nimony-port]: https://claude.ai/artifact/L3Em5xnxr3K4CUyUo4AWN9
