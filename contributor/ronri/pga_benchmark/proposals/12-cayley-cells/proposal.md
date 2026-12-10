# P12: Hold each cell of a Cayley table in an array with its count

**What it is.** Each cell of a Cayley table becomes `BasesSigned`, an array of terms beside their
count, in place of `seq[BasisSigned]`. The array holds two terms under the conformal metric, and
one under the rigid metric. This is the change that the TODO of the type block asks for. It
stands on P14, P04, P01, P08, P03 and P10.

**What it is for.** The type of a cell states how many terms a product of two bases can have. A
cell that needs more stops the build, with a message that names the cell. The port of the library
to Nimony holds each cell in the same form, so the library and the port share one cell.

**What it costs.** The library takes more memory and more time to build than its base, and its
suites take two to three times the time. One table of the suites, the sum of orders, holds more
terms than the cell, so it keeps `seq`.

## Problem

On its base, each cell of a Cayley table is a `seq[BasisSigned]`, as at pin. P01 replaces
`pga/cayleys.nim` whole, and keeps the TODO of its type block. That TODO asks for an array with a
count in place of the `seq`. It names the 1D tables above all, whose cells hold one term at most. A
`seq` states no bound. But the metric pairs no vectors other than 𝐞ₙ₋₁ and 𝐞ₙ. So a product of two
bases has two terms at most under the conformal metric, and one under the rigid metric.

The port of the library to Nimony already holds each cell as an array with a count. Rows S8 and H1
of the [Nimony Port of pga](https://claude.ai/artifact/KEr1i8zyWLksRFrmfaBnSM) give it. Under
Nimony, a constant `seq` reaches a plugin in the layout of the compiler. So a plugin reads it only
through an internal of the compiler.

## Idea

- **Cell.** `BasesSigned` holds `terms`, an array of `TERMS_CELL` signed bases, and `count`, the
  number of them that the cell holds. `TERMS_CELL` is 2 under the conformal metric, and 1 under the
  rigid metric. Both fields are private, so a caller reads a cell through its operations alone.
- **Reads.** A new section, Cell Operations, gives the cell the calls that the derivation, the
  operators and the suites make on a `seq`. The library exports the four that read a cell: `len`,
  `[]`, `items` and `$`. They carry no `{.compileTime.}`, so `cells.nim` of this project reads a
  cell at run time. `$` reads as the `seq` of the same terms reads.
- **Builders.** The four that build or change a cell stay private, and carry `{.compileTime.}`, as
  `find` and `delete` do. These are `[]` of a `var` cell, both `add`, and `toBasesSigned`, which
  makes a cell of one term, as `@[term]` did. The derivation, the two cells of P10 in
  `pga/scalars.nim` and the suites call them, each through `{.all.}`.
- **Bound.** `add` stops the build where the cell is full, with a message that names the term and
  the cell. So a metric whose products have more terms stops the build, and never drops a term.
  Each check of a builder is a `doAssert`, since it runs in the build alone. So the bound holds
  under `-d:danger` too, as a build under `-d:danger` shows (Evidence).
- **Equality.** Each slot past the count holds the default term. `add` fills the next slot, and
  `delete` resets the slot that it frees. So the plain equality of two objects is the equality of
  their cells, and the cell needs no `==` of its own. `pga/scalars.nim` of P10 compares cells with
  `==`, and keeps that comparison unchanged.
- **Derivation.** Each constructor of P01, P03 and P08 builds its cell with `toBasesSigned`, and
  each filter empties a cell with `default(BasesSigned)`. `merge` finds a term with `find` of the
  cell, so `sequtils` leaves the imports of `pga/cayleys.nim`. `slice` takes its cell as it is,
  since that cell holds one term or none. `constructExomorphismMetric` takes the one term of each
  vector cell with `toSigned`.
- **Suites.** Suite `Internal: Cayley routes` of P01 builds the table of each route in the type of
  the library. So a route that holds more terms than the cell stops the build. The sum of orders
  holds pairs of terms that cancel. Over the orders of the library, it holds three terms in 4 cells
  at cga3d, 16 at cga4d and 64 at cga5d. So that route alone keeps `seq` cells, in a type of the
  suite, `Cayley2DSum`. The suite compares it by net terms, as before.
- **Packed form.** The doc comment of the cell names a packed form, which is expected to build in
  less time and memory. It holds each term in 16 bits of one `uint64`, as 2 × basis + sign + 1, so
  0 marks an empty slot. The Architect ruled on 2026-11-08 that the fields stay, because they are
  easier to understand.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| `seq`, as on the base | No bound; a plugin of the port reads it through a compiler internal |
| Packed cell in one `uint64` | Harder to read, as the Architect ruled on 2026-11-08 |
| `len` and `[]` as templates | Built before P01; same peak memory at cga6d, and no faster |
| `Option[BasisSigned]` in each 1D table | Two cell types, as the library held before `3121342` |
| The four builders exported too | Only the library builds a cell, in the build; ruled D34 b |
| An `==` of the cell that reads the count alone | A fifth export; plain equality holds already |
| The sum of orders in the cell of the library | Overflows the cell at cga3d, so the build stops |
| Each table of a route in `seq` cells | About 30 signatures of the suite change, for one route |

## Costs

- **Build.** Against its base, `import pga` peaks at ×1.19 of the memory at cga5d and ×1.25 at
  cga6d. It takes ×1.73 to ×1.90 of the time at cga5d, and ×1.93 to ×2.25 at cga6d, over five
  builds of each side (Evidence). Four build claims bound it against the base: the peak at most
  ×1.25 and ×1.3, and the time at most ×2.25 and ×2.6. The expected cause is unmeasured. The
  compile-time evaluator holds a value as nodes, and an empty `seq` is expected to be one node. A
  cell of this form is several nodes, empty or not, and most cells are empty.
- **Suites.** The suites of the library build and run in ×2.2 of the time of the base at rga6d,
  and in ×3.0 at cga6d. One build of each side gives each figure (Evidence).
- **Run time.** None at rga4d and cga5d, where the C of the bench entry is the same as on the base
  (Evidence). It is expected at the other seven algebras too, since macros alone read the tables.
- **Calls of `seq`.** A caller that reads a cell through another call of `seq`, such as `high` or a
  slice, no longer compiles. No module of the library or of its base makes such a call.
- **Builds outside the library.** An importer that builds a cell must reach the builders through
  `{.all.}`, and call them in the build alone. `dense.nim` of this project is such a caller
  (Landing).
- **Size.** A metric that pairs more vectors needs a larger `TERMS_CELL`. The library has no such
  metric.
- **Exports.** At pin, `pga/cayleys.nim` exports no routine, and other modules of the library reach
  its private names through `{.all.}`. This change exports four routines, and each one reads a
  cell. So an importer reads a cell at run time and in the build, and builds none.
- **One route in `seq`.** The sum of orders of the suites keeps `seq` cells. A new route whose cells
  hold more terms than the cell stops the build at `add`, and then takes `seq` cells too.

## Open decisions

None. The Architect ruled on
[the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921) that this
proposal waits for P01. It then takes a new text and a new evaluation (D33 b). So the evaluations
of P01, P03 and P10 stay valid, since each of them builds its cells as `seq`. The Architect also
ruled that the library exports only the four operations that read a cell (D34 b).

## Landing

- **Order.** P14, `typed-sums`, P04, `basis-set-forms`, P01, `cayley-derivation`, P08,
  `compound-tables`, P03, `partner-sign`, and P10, `homogeneous-scalar`, land first, in that order.
  This proposal quotes `pga/cayleys.nim` as P01 replaces it, with the tables of P08 and the map of
  P03. It quotes `pga/scalars.nim` as P10 adds it, and `tests/suites.nim` as P01 leaves it.
- **Change `doc-comments`.** It adds a line under the TODO of the type block, which this proposal
  removes. So that edit is void once this proposal lands. If that change lands first, this
  proposal quotes its two lines. That change also writes in the header of `pga.nim` that the
  tables hold `seq` per cell. It writes in the header of `pga/cayleys.nim` that each cell holds
  `seq`. Both lines are false once this proposal lands, so whichever of the two lands second drops
  or corrects them.
- **Change `imports-narrow`.** It names each symbol that `pga/operators.nim` imports from
  `cayleys`. The operators read each cell through `items`, so whichever of the two lands second
  adds `items` to the import of `cayleys`. Both apply to the base in either order with no misfit.
- **Changes `cayleys-hygiene` and `doc-comments-2`.** Each edits other lines of the files that this
  proposal edits, so this proposal adds no misfit to either one, in either order. Each one
  already misfits three quotes on the base, since edits of the base move those lines.
- **This project.** `dense.nim` builds each cell of one row of a scale table as `@[...]`, in one
  line. When the pin moves to a library with this proposal, that line writes
  `BasisSigned(basis: b).toBasesSigned`. It reaches `toBasesSigned` through `{.all.}`, and runs in
  the build alone, since only the macro of the dense forms calls it. `cells.nim` reads either cell
  already.

## Evidence

Two worked examples show the change as a caller meets it.

An importer that changes a cell. It runs `var cell = CAYLEYS_WEDGE.base[Basis(1)][Basis(2)]`, then
`cell.add(cell[0])`, at rga4d:

- On the base, it builds and runs. The cell grows from `@[(basis: E12, is_negated: false)]` to two
  equal terms, a cell that no product of two bases holds.
- With this proposal, the build stops at the call: `Error: type mismatch`, on `add(cell, cell[0])`.

A metric whose cell needs more terms than `TERMS_CELL`. A copy of this proposal with one term to a
conformal cell builds `import pga` at cga3d under `-d:danger`:

- On the base, no cell has a bound, so no build stops.
- With this proposal, the build stops at `add`: ``Attempt to add `(basis: E23, is_negated: true)`
  to full cell `@[(basis: E23, is_negated: false)]`; cell holds at most `1`.``

A caller that only reads a cell sees no change, as three cells show. On the base, the type of each
cell is `seq[BasisSigned]`, and with this proposal it is `BasesSigned`. Each cell reads the same
terms through `$` and `len` on both sides. An empty cell keeps the default term in its slot, and
its count hides that term.

| Cell | `$` of cell, on the base and with this proposal | `len` |
|------|-------------------------------------------------|-------|
| 𝐞₄ ⟑ 𝐞₅ at cga5d | `@[(basis: E45, is_negated: false), (basis: S, is_negated: true)]` | 2 |
| 𝐞₁ ⟑ 𝐞₂ at rga4d | `@[(basis: E12, is_negated: false)]` | 1 |
| 𝐞₁ ∧ 𝐞₁ at rga4d | `@[]` | 0 |

The tables claims read every table that the library exports at each of the nine algebras, through
`cells.nim`. A table of pin is compared with pin, and a table that the base adds is compared with
the base. P01 holds the terms of the antitranswedge in another order in some cells of the conformal
algebras. So the claims compare each order of the antitranswedge with pin as sorted terms, as the
claims of P01 do. They also compare those orders with the base in order, at cga4d to cga6d.

A builder of this delegate took the figures below on 2026-12-08, under Nim 2.4.0, on
`linux amd64, 4 cores`, with other builds beside them. Each library is pin with the edits of the
base applied, then the edits of this proposal.

- **Tables.** Each of the 418 tables of the nine algebras equals its base, in order, with this
  proposal. Each of the 388 tables of pin equals pin, 378 in order and 10 as sorted terms alone.
  Those 10 are orders of the antitranswedge: order 2 at cga4d, 1 to 4 at cga5d, and 1 to 5 at cga6d.
- **Suites.** The suites of the library pass at the nine algebras. Each rigid algebra passes 89
  tests and skips 9, and each conformal one passes 87 and skips 11. The base gives the same counts.
- **Laws.** `laws.nim` holds at the nine algebras. Its walk reads 440 cells of 38 tables at rga2d,
  and 152,704 cells of 55 tables at cga6d.
- **Faults.** Each copy of this proposal with one fault below fails `laws.nim`, or stops its build:
  - a cell of three terms under the conformal metric fails the law of size at cga3d;
  - a cell of one term there stops the build at cga3d, where `add` names the full cell;
  - a `delete` that keeps the term of the slot that it frees fails at rga2d and cga3d;
  - a `delete` that does not shift the rest fails the law of order at cga3d;
  - a filter that empties a cell by its count alone fails the walk at rga2d and cga3d;
  - an exported `add` fails the law of exports at rga2d;
  - a `$` that drops the `@` of a `seq` fails the law of reads at rga2d.

**Build.** Each side built `import pga` alone five times at each algebra, the two sides in turn,
from an empty cache. Each build ran as the build claim runs it: `--compileOnly`, `-d:release`, the
defines of the algebra and `-d:pga_benchmark.has_forms_dense=false`. The peak was the same in each
build of a side. Each bound is the highest ratio seen, plus a margin of about 5% on the peak. The
margin on the time is 15% or more, since the ratios of seconds spread by 16% at cga6d.

| Algebra | Peak, base → here | Seconds, median of base → here | Ratio of seconds, each pair |
|---------|-------------------|--------------------------------|-----------------------------|
| cga5d | 262.2 → 312.3 MiB, ×1.19 | 5.37 → 9.80 s | ×1.73 to ×1.90, median ×1.82 |
| cga6d | 742.5 → 926.2 MiB, ×1.25 | 17.29 → 35.14 s | ×1.93 to ×2.25, median ×2.04 |

- **C of the operators.** A build of the bench entry to C against each side, from one path, ran at
  rga4d and cga5d, as the evaluation builds it. It gives 33 files of C at rga4d and 34 at cga5d.
  They differ in two ways alone. The head of each file names another command of the C compiler,
  and one instance of `formatValue` takes another number in its name. So no operator emits other
  C there.
- **Builds of the suites and of tables.** One build of each side shows two other costs, beside
  other builds, so each is rough. The suites build and run in 95 s at rga6d and 176 s at cga6d,
  where the base takes 43 s and 58 s. A program that prints every table builds in 12 s at rga6d,
  where the base takes 221 s. A constant `seq` cell is expected to cost the C compiler more than an
  array, and no figure here isolates that cause.
- **Packed form.** A build of the packed form of the doc comment ran on 2026-11-08, at pin, before
  this base. It passed the suites at the nine algebras, and its 388 tables equalled those at pin. At
  cga6d, builds before this base gave it about half the time and memory of the form of this
  proposal. No build measures it on this base.

**Evaluation.** The evaluation of 2026-12-08 holds each claim, on the machine that it names.
Against the base, `import pga` peaks at ×1.19 of the memory at cga5d and ×1.25 at cga6d. It takes
×1.73 of the time at cga5d and ×2.13 at cga6d, in one pair of builds each. The suites of the
library pass at rga3d, rga4d, cga4d and cga5d.

The times of the evaluation compare the whole stack with pin, so they show the base. The highest is
the radius norm of P10, at ×3.38 at cga4d, where the evaluation of P10 reads ×3.21. The lowest are
the tables of P08, as the support at ×0.24 at rga4d. The C above shows no change of this proposal.
