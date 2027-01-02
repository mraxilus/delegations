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
the pin to library head. A bar on top of each page links its path, from the page of the repository
on, and the three views.

The home page shows every page by its picture, its title and its text. The table below is their
source, and `drive` fails where a published page has no row or no picture there. The title of each
page is its whole path, as `Delegations › Ronri › PGA Benchmark › Progress`.

`drive` also renders each page, and writes every string each page draws for `koch drive` to judge.
Then `koch drive` fails where a font face of the system draws a character beyond ASCII, or where
the browser synthesises a bold. Its own control
page proves that the render reads text in each of the five kinds of place that it holds. `drive`
itself fails where two blocks of a card touch, and a control page of the project proves that read.

| Page | State | What it shows |
|------|-------|---------------|
| [PGA Benchmark][home] ![][home.svg] | home | what geometric algebra costs, and how to cut it |
| [Progress][progress] ![][progress.svg] | view | how complete the library is, table by table |
| [Performance][docket] ![][docket.svg] | view | how far each operation is from the least cost |
| [Proposals][proposals] ![][proposals.svg] | view | what to change next, and why |
| [P01 Cayley derivation][p01] ![][p01.svg] | proposed | every Cayley table, built from two inputs |
| [P02 Typed multivectors][p02] ![][p02.svg] | withdrawn | one type for each grade, now in P04 |
| [P03 Partner sign][p03] ![][p03.svg] | proposed | the partner of an object, with no scaling |
| [P04 Basis-set forms][p04] ![][p04.svg] | proposed | results that hold only what they can reach |
| [P05 Multivector align][p05] ![][p05.svg] | proposed | large `seq`s that start on a cache line |
| [P06 Float width][p06] ![][p06.svg] | implemented | floats of 64 or 32 bits, chosen at the build |
| [P07 Part scale][p07] ![][p07.svg] | proposed | a comparison that still holds for far objects |
| [P08 Compound tables][p08] ![][p08.svg] | proposed | five chains of products, each in one step |
| [P09 Object names][p09] ![][p09.svg] | proposed | points, lines and planes, named as in the book |
| [P10 Homogeneous scalar][p10] ![][p10.svg] | proposed | a norm and its weight, held as one value |
| [P11 Unitize general][p11] ![][p11.svg] | proposed | one rule that gives any element unit weight |
| [P12 Cayley cells][p12] ![][p12.svg] | proposed | cells of a Cayley table, each with a bound |
| [P13 Transform operator][p13] ![][p13.svg] | proposed | one call that moves and turns an object |
| [P14 Typed sums][p14] ![][p14.svg] | proposed | sums of two types, with no widening by hand |
| [P15 Narrow scale][p15] ![][p15.svg] | proposed | narrowing that rounding noise no longer stops |
| [P16 Typed comparison][p16] ![][p16.svg] | proposed | comparison of two types, with no widening |
| [P17 Grade in place][p17] ![][p17.svg] | proposed | the grade of a value, read with no copy |
| [P18 Alias results][p18] ![][p18.svg] | proposed | named operators that copy nothing on a page |
| [P19 Typed selection][p19] ![][p19.svg] | proposed | one grade, taken from a value of any type |
| [P20 Typed queries][p20] ![][p20.svg] | proposed | values of any type, printed as in the book |
| [P21 Nimony port][p21] ![][p21.svg] | proposed | the library on Nimony, the new compiler of Nim |
| [P22 Index checks][p22] ![][p22.svg] | proposed | geometric products, ×3.7 as fast on a page |

Progress and Performance show the library as it is. A **proposal** page shows a future state of the
library, argued in its `proposal.md` and checked by its evaluation. Each proposal has the same
shape, so the next exploration starts from the same frame. Each proposal page states what the
proposal depends on, and what its rejection blocks. The Proposals page names every proposal, draws
the undecided ones as a graph, and shows each selected proposal in place. Its second tab holds the
marginalia: small changes tried at pin, and notes on the library.

P21 needs Nimony, and an evaluation here builds with Nim 2 alone. So it is tested apart, and its own
notes hold its evidence. A **deferred** proposal waits on a release outside this project. It is
tested apart too, its number counts down from P98, and the Architect asks for each update. No
proposal is deferred now.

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
| `proposals/<NN>-<name>/` | `proposal.md`, its edits if any, `claims.json`, programs | its page |
| `evaluations/` | what each change or proposal measured when tried at pin | proposals |
| `marginalia/notes.md` | notes on library source, each quoting the lines it is about | marginalia |
| `pages/` | shell every page is built in, library map, publications | every page |
| `pages/pictures/` | one picture for each page, by the name of its page | home |
| `README.md` | the table of pages above | home, and the title of each page |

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
nim r tools/build.nim evaluate all  # try each change and proposal that Nim 2 builds, at pin
nim r tools/build.nim evaluate all --thorough  # the same, at rga3d and cga4d as well
nim r tools/build.nim apply <name>  # write the library of a proposal, and that of its bases
nim r tools/build.nim restamp       # move timed records to the pin where their C is the same
nim r tools/build.nim pages         # build every page into build/<name>.html
nim r tools/build.nim worded        # the same in a false language; name words that no table holds
nim r tools/build.nim acts          # hold each act of a reader on three pages to its counts
nim r tools/build.nim recount       # write those counts again, into tests/costs_<page>.nim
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
src/pga_benchmark/model.nim        bytes moved, from counts and sizes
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
src/pga_benchmark/files.nim        write each file that somebody keeps
src/pga_benchmark/pages/           shell assembly, one renderer per page kind, docket's search
src/pga_benchmark/pages/words.nim  every word that the pages show, in one table
tools/build.nim                    driver: every verb, standard library alone
tools/verbs.nim                    each verb that compiles project code, run through the driver
tools/drive/                       render harness: what pages draw and ship, and crowded cards
tests/                             suites, the testament stubs that run them, and the layout control
tests/probes_<page>.nim             each act of a reader on one page, whose counts drive holds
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

[p01]: https://claude.ai/artifact/2fi2hTpobqChXSTPq4vB6q
[p02]: https://claude.ai/artifact/V34TAWXNvrHBGN9fNBWYWX
[p03]: https://claude.ai/artifact/2fUYLonsQo7ejouCvCnpWf
[p04]: https://claude.ai/artifact/UPfjVLGbsVLBz756DMkPJe
[p05]: https://claude.ai/artifact/AB3BNtWPEzguWswwnx5ckh
[p06]: https://claude.ai/artifact/Q3R1yz93Drk7Cwq5qhymDZ

[p07]: https://claude.ai/artifact/6hW9rjiotnjdjBVwatW5Dj
[p08]: https://claude.ai/artifact/TczTs551nkXVaWiyHzfVAn
[p09]: https://claude.ai/artifact/XtPy7LToDTT2P8S1FfGauX
[p10]: https://claude.ai/artifact/5NwSv2YW9ZfDa5BbbVrv1D
[p11]: https://claude.ai/artifact/3P9PNEcD7JyH3YAb5GuUqy
[p12]: https://claude.ai/artifact/Jjeg6CQWsiY3s8b8D7KWmE
[p13]: https://claude.ai/artifact/G5en4TE1nRNxAuoCHHAhsw

[p14]: https://claude.ai/artifact/NdUQo9YpLqCbYi5SBpUKDB
[p15]: https://claude.ai/artifact/5RmFAuUabz3DjYGcZiaeGz
[p16]: https://claude.ai/artifact/5L9Ma72hfB29w5wKAaQdW5
[p17]: https://claude.ai/artifact/6qpsNpcaSqRkUhEzEZPfym
[p18]: https://claude.ai/artifact/6TYYjHHyxjJcQjHZravAMF
[p19]: https://claude.ai/artifact/GS2SNTrFVykWRNeYr7uqtb
[p20]: https://claude.ai/artifact/5Fx5G1aubzhcufvgzFYB5J
[p21]: https://claude.ai/artifact/L3Em5xnxr3K4CUyUo4AWN9
[p22]: https://claude.ai/artifact/EFxyPaMAB3U42dDP2TghnJ

[home.svg]: pages/pictures/home.svg
[progress.svg]: pages/pictures/progress.svg
[docket.svg]: pages/pictures/docket.svg
[proposals.svg]: pages/pictures/proposals.svg
[p01.svg]: pages/pictures/cayley-derivation.svg
[p02.svg]: pages/pictures/typed-multivectors.svg
[p03.svg]: pages/pictures/partner-sign.svg

[p04.svg]: pages/pictures/basis-set-forms.svg
[p05.svg]: pages/pictures/multivector-align.svg
[p06.svg]: pages/pictures/float-width.svg
[p07.svg]: pages/pictures/part-scale.svg
[p08.svg]: pages/pictures/compound-tables.svg
[p09.svg]: pages/pictures/object-names.svg
[p10.svg]: pages/pictures/homogeneous-scalar.svg

[p11.svg]: pages/pictures/unitize-general.svg
[p12.svg]: pages/pictures/cayley-cells.svg
[p13.svg]: pages/pictures/transform-operator.svg
[p14.svg]: pages/pictures/typed-sums.svg
[p15.svg]: pages/pictures/narrow-scale.svg
[p16.svg]: pages/pictures/typed-comparison.svg
[p17.svg]: pages/pictures/grade-in-place.svg

[p18.svg]: pages/pictures/alias-results.svg
[p19.svg]: pages/pictures/typed-selection.svg
[p20.svg]: pages/pictures/typed-queries.svg
[p21.svg]: pages/pictures/nimony-port.svg
[p22.svg]: pages/pictures/index-checks.svg
