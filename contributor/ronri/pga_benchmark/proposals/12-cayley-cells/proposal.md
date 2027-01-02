# P12: Hold each cell of a Cayley table in an array with its count

**What it is.** Each cell of a Cayley table becomes `BasesSigned`, an array of terms beside their
count, in place of `seq[BasisSigned]`. The array holds two terms under the conformal metric, and
one under the rigid metric. This is the change that the TODO of the type block asks for. It
applies at pin, and builds on no other proposal.

**What it is for.** The type of a cell states how many terms a product of two bases can have. A
cell that needs more stops the build, with a message that names the cell. The port of the library
to Nimony holds each cell in the same form, so the library and the port share one cell.

**What it costs.** The library takes more memory and more time to build than at pin. P01, P03 and
P10 build cells, so each of them builds on this proposal and calls its builder.

## Problem

At pin, each cell of a Cayley table is a `seq[BasisSigned]`. The TODO of the type block of
`pga/cayleys.nim` asks for an array with a count in place of the `seq`. It names the 1D tables
above all, whose cells hold one term at most. A `seq` states no bound. But the metric pairs no
vectors other than 𝐞ₙ₋₁ and 𝐞ₙ. So a product of two bases has two terms at most under the
conformal metric, and one under the rigid metric.

The port of the library to Nimony already holds each cell as an array with a count. Rows S8 and H1
of `proposals/21-nimony-port/deviations.md` give it. Under Nimony, a constant `seq` reaches a plugin
in the layout of the compiler. So a plugin reads it only through an internal of the compiler.

## Idea

- **Cell.** `BasesSigned` holds `terms`, an array of `TERMS_CELL` signed bases, and `count`, the
  number of them that the cell holds. `TERMS_CELL` is 2 under the conformal metric, and 1 under the
  rigid metric. Both fields are private, so a caller reads a cell through its operations alone.
- **Reads.** A new section, Cell Operations, gives the cell the calls that the derivation and the
  operators make on a `seq`. The library exports the four that read a cell: `len`, `[]`, `items`
  and `$`. They carry no `{.compileTime.}`, so `cells.nim` of this project reads a cell at run
  time. `$` reads as the `seq` of the same terms reads.
- **Builders.** The four that build or change a cell stay private, and carry `{.compileTime.}`, as
  `find` and `delete` do. These are `[]` of a `var` cell, both `add`, and `toBasesSigned`, which
  makes a cell of one term, as `@[term]` did. The derivation calls them. P01, P03 and P10 call
  `toBasesSigned` too, and P10 reaches it from `pga/scalars.nim` through `{.all.}`.
- **Bound.** `add` stops the build where the cell is full, with a message that names the term and
  the cell. So a metric whose products have more terms stops the build, and never drops a term.
  Each check of a builder is a `doAssert`, since it runs in the build alone. So the bound holds
  under `-d:danger` too, as a build under `-d:danger` shows (Evidence).
- **Equality.** Each slot past the count holds the default term. `add` fills the next slot, and
  `delete` resets the slot that it frees. So the plain equality of two objects is the equality of
  their cells, and the cell needs no `==` of its own. `pga/scalars.nim` of P10 compares cells with
  `==`, and needs no other comparison.
- **Derivation.** Each constructor builds its cell with `toBasesSigned`, and each filter empties a
  cell with `default(BasesSigned)`. `merge` finds a term with `find` of the cell, so `sequtils`
  leaves the imports of `pga/cayleys.nim`. `slice` takes its cell as it is, since that cell holds
  one term or none. `constructExomorphismMetric` takes the one term of each vector cell with
  `toSigned`.
- **Suites.** The suites of the library read no cell at pin, so this proposal leaves them as they
  are. P01 adds the suite `Internal: Cayley routes`, which builds the table of each route in this
  cell.
- **Packed form.** The doc comment of the cell names a packed form, which is expected to build in
  less time and memory. It holds each term in 16 bits of one `uint64`, as 2 × basis + sign + 1, so
  0 marks an empty slot. The Architect ruled on 2026-11-08 that the fields stay, because they are
  easier to understand.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| `seq`, as at pin | No bound; a plugin of the port reads it through a compiler internal |
| Packed cell in one `uint64` | Harder to read, as the Architect ruled on 2026-11-08 |
| `len` and `[]` as templates | On an earlier stack: same peak at cga6d, no faster; pin unmeasured |
| `Option[BasisSigned]` in each 1D table | Two cell types, as the library held before `3121342` |
| The four builders exported too | Only the library builds a cell, in the build; ruled D34 b |
| An `==` of the cell that reads the count alone | A fifth export; plain equality holds already |
| A `seq` cell too, by implicit conversion | Hides what a builder makes; #1385D1 ruled a |

## Costs

- **Build.** Against pin, `import pga` peaks at ×1.48 of the memory at cga5d and ×1.24 at cga6d.
  It takes ×1.69 of the time at cga5d and ×1.99 at cga6d. Each figure is the median of the ratios
  of five rounds, in the evaluation (Evidence). Four build claims bound it: the peak at most ×1.6
  at both algebras, and the time at most ×2.25 and ×2.6. The expected cause is unmeasured.
  - The compile-time evaluator holds a value as nodes, and an empty `seq` is expected to be one
    node. A cell of this form is several nodes, empty or not, and most cells are empty.
  - Each bound of the peak sits about 5% over the ratio read at library commit `7ef9f4d`, rounded
    up. That ratio was ×1.49 at cga5d and ×1.48 at cga6d. So the bound at cga6d now sits 29% over
    its ratio, and holds that peak less strictly.
  - Over pin the cell adds 103 and 149 MiB. Over its earlier base of P14, P04, P01, P08, P03 and
    P10, it added about 50 and 196 MiB.
  - A build peaks at its largest use, and not at a sum of uses. In the evaluation of 2026-12-11, at
    commit `4cd79dfa4`, the old stack with this proposal peaked at 312.1 and 937.7 MiB. Alone at
    library commit `7ef9f4d`, it peaked at 312.2 and 912.3 MiB. So the bases hid about half of the
    cost of the cell at cga5d. This is expected from the two evaluations, and no run isolates it.
- **Suites.** The suites of the library build `import pga`, so they pay the cost of the build
  too. Their time at pin is unmeasured.
- **Run time.** None at rga4d and cga5d, where the evaluation finds no function whose counts move.
  It is expected at the other seven algebras too, since macros alone read the tables.
- **Calls of `seq`.** A caller that reads a cell through another call of `seq`, such as `high` or a
  slice, no longer compiles. No module of the library at pin makes such a call, and no line that
  P01, P03 or P10 adds makes one.
- **Builds outside the library.** An importer that builds a cell must reach the builders through
  `{.all.}`, and call them in the build alone. `dense.nim` of this project is such a caller
  (Landing).
- **Size.** A metric that pairs more vectors needs a larger `TERMS_CELL`. The library has no such
  metric.
- **Exports.** At pin, `pga/cayleys.nim` exports no routine, and other modules of the library reach
  its private names through `{.all.}`. This change exports four routines, and each one reads a
  cell. So an importer reads a cell at run time and in the build, and builds none.

## Open decisions

None. The Architect ruled on
[P12 at pin (#1410)](https://github.com/mraxilus/delegations/pull/1410) that each bound of the
peak is ×1.6 (#1410D1 a), by the rule that set the earlier bounds.

The Architect ruled on
[the order of proposals (#1385)](https://github.com/mraxilus/delegations/issues/1385) that this
proposal stands at pin with no base (#1385D1 a). P01, P03 and P10 build each cell with
`toBasesSigned`, so each of them builds on this proposal. The Architect also ruled on
[the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921) that the
library exports only the four operations that read a cell (D34 b).

## Landing

- **Order.** This proposal applies at pin, and lands before P01, `cayley-derivation`, P03,
  `partner-sign`, and P10, `homogeneous-scalar`. P01 replaces `pga/cayleys.nim` whole, from the
  file as this proposal leaves it. P03 builds the map of `constructSignPartner` with
  `toBasesSigned`, and P10 builds the two cells of `pga/scalars.nim` with it.
- **Change `doc-comments`.** It adds a line under the TODO of the type block, which this proposal
  removes. So that edit is void once this proposal lands. If that change lands first, this
  proposal quotes its two lines. That change also writes in the header of `pga.nim` that the
  tables hold `seq` per cell. It writes in the header of `pga/cayleys.nim` that each cell holds
  `seq`. Both lines are false once this proposal lands, so whichever of the two lands second drops
  or corrects them.
- **Change `imports-narrow`.** It names each symbol that `pga/operators.nim` imports from
  `cayleys`. The operators read each cell through `items`, so whichever of the two lands second
  adds `items` to the import of `cayleys`. Both apply at pin in either order with no misfit.
- **P21, `nimony-port`.** The port takes this cell, with its names and its docs. Its type and its
  builders stand in two modules there, and its fields are public, since Nimony asks for both.
- **Changes `cayleys-hygiene` and `doc-comments-2`.** Each edits other lines of
  `pga/cayleys.nim`. So each applies at pin with this proposal, in either order, with no misfit.
- **This project.** `dense.nim` builds each cell of one row of a scale table as `@[...]`, in one
  line. When the pin moves to a library with this proposal, that line writes
  `BasisSigned(basis: b).toBasesSigned`. It reaches `toBasesSigned` through `{.all.}`, and runs in
  the build alone, since only the macro of the dense forms calls it. `cells.nim` reads either cell
  already.

## Evidence

Two worked examples show the change as a caller meets it.

An importer that changes a cell. It runs `var cell = CAYLEYS_WEDGE.base[Basis(1)][Basis(2)]`, then
`cell.add(cell[0])`, at rga4d:

- At pin, it builds and runs. The cell grows from `@[(basis: E12, is_negated: false)]` to two
  equal terms, a cell that no product of two bases holds.
- With this proposal, the build stops at the call: `Error: type mismatch`, on `add(cell, cell[0])`.

A metric whose cell needs more terms than `TERMS_CELL`. A copy of this proposal with one term to a
conformal cell builds `import pga` at cga3d under `-d:danger`:

- At pin, no cell has a bound, so no build stops.
- With this proposal, the build stops at `add`: ``Attempt to add `(basis: E23, is_negated: true)`
  to full cell `@[(basis: E23, is_negated: false)]`; cell holds at most `1`.``

A caller that only reads a cell sees no change, as three cells show. At pin, the type of each cell
is `seq[BasisSigned]`, and with this proposal it is `BasesSigned`. Each cell reads the same terms
through `$` and `len` on both sides. An empty cell keeps the default term in its slot, and its
count hides that term.

| Cell | `$` of cell, at pin and with this proposal | `len` |
|------|--------------------------------------------|-------|
| 𝐞₄ ⟑ 𝐞₅ at cga5d | `@[(basis: E45, is_negated: false), (basis: S, is_negated: true)]` | 2 |
| 𝐞₁ ⟑ 𝐞₂ at rga4d | `@[(basis: E12, is_negated: false)]` | 1 |
| 𝐞₁ ∧ 𝐞₁ at rga4d | `@[]` | 0 |

A builder of this delegate took the figures below on 2026-12-12, under Nim 2.4.0, on `linux amd64, 4
cores`. The evaluation of this proposal ran beside them. Each library is commit `7ef9f4d` with the
edits of this proposal.

- **Laws.** `laws.nim` holds at rga2d and cga6d. Its walk reads 408 cells of 36 tables at rga2d,
  and 136,256 cells of 50 tables at cga6d. Claims of P01, P08 and P03 run it on their stacks
  too. There P01 derives each table, and P08 and P03 add seven tables that the walk reads. By hand
  on 2026-12-12, it read 440 cells of 38 tables at rga2d on the stack of P08. It read 36,416 cells
  of 53 tables at cga5d on the stack of P03.
- **Faults.** Each copy of this proposal with one fault below fails `laws.nim`, or stops its build:
  - a cell of three terms under the conformal metric fails the law of size at cga3d;
  - a cell of one term there stops the build at cga3d, where `add` names the full cell;
  - a `delete` that keeps the term of the slot that it frees fails at rga2d and cga3d;
  - a `delete` that does not shift the rest fails the law of order at cga3d;
  - a filter that empties a cell by its count alone fails the walk at rga2d and cga3d;
  - an exported `add` fails the law of exports at rga2d;
  - a `$` that drops the `@` of a `seq` fails the law of reads at rga2d.
- **Packed form.** A build of the packed form of the doc comment ran on 2026-11-08, at library
  commit `3d9696e`. It passed the suites at the nine algebras, and its 388 tables equalled those of
  that commit. At cga6d, builds there gave it about half the time and memory of the form of this
  proposal then. No build measures it at pin.

**Evaluation.** The evaluation of 2027-01-01 holds each of its 12 claims, on the machine that it
names. The tables claims read every table of pin at each of the nine algebras, through
`cells.nim`. Each of the 388 tables equals pin in order. `laws.nim` holds at the nine algebras,
and the suites of the library pass at rga4d and cga5d. No run holds the suites at pin at the other
seven algebras. No function moves its counts at rga4d and cga5d, and each time reads within 0.5%
of pin.

**Build.** Each build claim compiles `import pga` alone, with `--compileOnly`, `-d:release`, the
defines of the algebra and `-d:pga_benchmark.has_forms_dense=false`. It runs five rounds of both
sides, each from an empty cache, and reads the median of the ratios of its rounds. The peak below
comes from the claims of the peak, and the seconds from the claims of the time.

| Algebra | Peak, pin → here | Seconds, median of pin → here | Median ratio, peak and seconds |
|---------|------------------|-------------------------------|--------------------------------|
| cga5d | 215.7 → 318.8 MiB | 3.05 → 5.25 s | ×1.48 and ×1.69 |
| cga6d | 627.9 → 776.9 MiB | 9.01 → 17.91 s | ×1.24 and ×1.99 |
