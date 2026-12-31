# P99: Port of the library to Nimony

**What it is.** The library at pin `681633c`, ported to Nimony 6.0.0, the first stable release of
the new compiler of the Nim language. Each public name and each operator stays. One plugin of 133
lines takes the place of the macros, and the compiler needs no patch.

**What it is for.** It shows what the library gains and loses under Nimony. For 9 algebras the
suites pass as under Nim 2, and 422 670 regression lines have the same bytes. The port also builds
for a browser. As WebAssembly, each kernel there takes 0.05 to 0.20 times the time of the JavaScript
of Nim 2.

**What it costs.** A clean build takes 1.7 to 3.9 times as long as under Nim 2. A second build of
the same source takes no time. The kernels run at the speed of Nim 2. Three small parts of
the standard library stand in the port, since Nimony lacks them.

## Problem

The library builds under Nim 2 alone. Nimony is to follow Nim 2, and has three differences that the
library meets at once:

- **Constants.** Nimony compiles and runs a program for each constant that calls a function. It
  does so where the constant stands, so its functions come first.
- **Macros.** A plugin takes the place of a macro. It is a program of its own, which reads and
  writes trees, and which sees no code of the library but what it imports.
- **Sets as parameters.** A `static` parameter cannot be a set, and `MultivectorOf` takes one.

## Idea

- **The text of the library stays.** The umbrella, the operators and the functions behind the
  tables keep their words and their order. `deviations.md` gives each difference, in 29 rows.
- **One plugin.** `defineBasis`, `defineBasisElementConstructors` and `defineOperator` keep their
  names and their calls. `pga/emitters.nim` spells each declaration as Nim text, and parses it.
- **One constant for all tables.** Each constant costs a program, and each module above it runs
  that program again. So the port has two constants that need one: the tables and the sets of bases.
- **Contracts for bounds.** `{.requires.}` refuses a basis that a type does not store. It also
  refuses a grade above the highest one, and a term that a cell lacks. A constant one stops the
  build.

**What becomes simpler.** The reference library works around limits of Nim 2 in these places, and
the port needs no such thing:

| In the library at pin | In the port |
| --- | --- |
| `codeReordering`, and a limit on steps of the VM | constants run as native code |
| macro `defineMultivectors`, with its note on indirection | plain aliases of a type |
| two macros `defineOperator`, over trees of `NimNode` | one template, over Nim text |
| `when compiles(static(b))` in `[]`, for a fast constant index | a contract, and an inline index |
| `seq` cells, with a TODO for an array | an array with a count, read by the plugin |
| `{.compileTime.}` on each helper of the tables | plain functions, which a test can call |

## Alternatives

- **The port of 2026-11.** It built on a commit of Nimony before the release. It needed nine patches
  of the compiler, and a plugin of 490 lines. A clean build of the rga4d suite took ten times as
  long as under Nim 2. This port replaces it. It keeps the regression program, and the names of the
  tables.
- **A plugin that builds trees.** It gave the same code in more lines, and it reads worse.
- **Function accessors for `[]`.** Their messages name the line of the caller, which a template
  loses (Y52 of `upstream.md`). But `m[b] += x` then fails, and the library allows it.
- **Macros of Nimony.** Nimony compiles a macro apart from its module. So a parameter of a type of
  that module fails, as a table would be.

## Costs

- **Build.** A clean build and run of the rga4d suite takes 5.6 s, against 2.5 s under Nim 2. At
  rga6d it takes 34.0 s, against 8.7 s. A second run of the same source takes 0.1 s at most, where
  Nim 2 takes 1.6 s and 7.5 s.
- **Kernels.** In danger builds at 4D and 5D, seven of eight kernels take 0.94 to 1.07 times the
  time of Nim 2. At 6D they take 0.43 to 1.16 times. The eighth reads grades, and takes 0.20 to 0.64
  times. `report.md` gives each one.
- **Kernels in a browser.** As JavaScript of Nimony, six of eight kernels take 0.11 to 0.41 times
  the time of Nim 2 in Node. `unitize` takes 3.57 times, since `sqrt` runs in software there (Y54 of
  `upstream.md`). The JavaScript of one kernel takes 514 KB, against 55 KB under Nim 2.
- **Sets of an importer.** `MultivectorOf[{E1, E2}]` becomes
  `MultivectorOf[static(toBases(E1, E2))]` (S9).
- **Weaker checks.** A table takes an integer as its index. A message about a basis that a type does
  not store names the line of the library alone (X2).
- **Support.** The tests hold their own `unittest` and `gauss`, and the library spells the text of a
  cell (B1 to B3).

## Open decisions

- **Where the port lives.** This proposal waited for a release, and Nimony has one now. The port can
  stay here as a report, become a branch of the library, or replace the Nim 2 source later. Nim 2
  and Nimony cannot share the source yet, since each refuses pragmas of the other.
- **Whether a page of this repository moves to it.** The gain in a browser is the largest one here.
  But a page also holds code for its document, which nobody ported.
- **What to report upstream.** Nobody posted a fault yet. `upstream.md` holds each one, with its
  test in its issue.

## Landing

- **Pin.** The change replaces the files of the library from their digests at pin `681633c`. So a
  new pin makes it stale, and its update ports the library again.
- **Check.** `applyChange` of `changes.nim` applies the change to a copy of the library at pin. Each
  suite then builds with `nimony c -r`, and the options that its header gives. The program of
  `regress.md` must print the same bytes under both compilers.
- **Not in an evaluation.** An evaluation of this project builds with Nim alone. So no page shows
  verdicts for this proposal.

## Evidence

The checks ran on 2026-12-31, on `linux amd64, 4 cores`, an Intel Xeon at 2.30 GHz, with gcc 13.3.0.
The compiler is Nimony 6.0.0, commit `a02d1c5c4`, built by Nim 2.4.4 with no patch. Nim 2.4.4 builds
the library at pin for each comparison. The sources of `change.md` hash to `0766f4b85c4aee39`, by
SHA-256 of their text in the order of their paths.

- **Suites of the library**, at each of the 9 algebras from rga2d to cga6d. They give the counts of
  Nim 2: 33 pass and 5 skip in each RGA, and 28 pass and 10 skip in each CGA.
- **Regression program of `regress.md`**, in debug builds at the 9 algebras. Its 422 670 lines
  have the same bytes as under Nim 2.
- **Same program in other builds.** Two release builds, at rga4d and cga5d, give the bytes of Nim 2.
  So do a danger build at rga3d, and 32-bit builds at rga3d, cga3d and cga5d.
- **Same program in a browser.** Built as JavaScript and as WebAssembly, it runs in Node 22.24.0 and
  gives the bytes of Nim 2. It ran so at rga3d, rga4d and cga5d, and as JavaScript at cga3d too.
- **Newest Nimony.** The suites at rga4d and cga5d also pass on master `a86153b3` of 2026-12-31.
- **Hidden names.** 72 names stay undeclared for an importer, as under Nim 2.
- **Faults set by hand.** With no negation in the plugin, 6 tests of the suite fail at rga4d, and so
  do 5971 of the 21 334 regression lines. With two digits of one basis swapped, the suite passes
  whole, and the regression program does not build. So the suites alone do not hold the order of the
  digits, and the regression does.
