# P01: Derive every Cayley table from the metric and the orientation of 𝟙

**What it is.** `pga/cayleys.nim` derives every table from two inputs, as in Lengyel's figure
2.16: the metric and the orientation of 𝟙. Fixed definitions and three rules build the rest. One
rule, the new `applyMap`, puts a map into one operand of a table.

**What it is for.** A reader follows one derivation that matches Lengyel's, with two constructors
fewer. `applyMap` also lets a later change fold a chain of operators into one table.

**What it costs.** It replaces `pga/cayleys.nim` whole. A suite builds each table again by every
route of the library map, in code that tests alone compile.

## Problem

At pin, `constructAnti` gives the anti side of 𝐆, of the wedge and of the dot, by one rule. The
antireverse, the duals and the interior products each have a constructor of their own. Two notes
at pin ask for a derivation instead: the interior products derive from base operators, and the
dot filters a grade of bulk contraction. Nothing at pin states which tables are inputs, where
Lengyel names two in his figure 2.16.

## Idea

Every table derives from two inputs, as in Lengyel's figure 2.16: the metric and the orientation
of the volume element 𝟙. The metric enters as 𝖌 on vectors, and the exomorphism builds 𝐆 from it.
RGA makes 𝐞ₙ null. CGA pairs 𝐞ₙ₋₁ and 𝐞ₙ with 𝐞ₙ₋₁ ∙ 𝐞ₙ = −1, and names one of them origin and
the other infinity. The right complement of the origin, 𝐞̄ₙ in RGA and 𝐞̄ₙ₋₁ in CGA, is the horizon,
which the attitude reads. The parts split by these projective vectors in both algebras.

The [library map](https://claude.ai/artifact/TsUU8dwwthrgRvbAvCeinV) draws this derivation
after Lengyel's figure 2.16, in twelve blocks in the order of the code. Each box takes the state
that the library holds at the pin. The line into a box carries its formula, with the function that
builds the table under it where it builds one.

Lengyel's figure shows RGA alone, and it predates the transwedge, by which Lengyel later unified the
geometric product. The map adds both, and it names the code that builds each table. It takes the dot
𝐚 ∙ 𝐛 = 𝐚 ⩓ₖ 𝐛 where k = gr 𝐚 = gr 𝐛 from the transwedge, as at pin. So one product gives ∧ at order
0, ∙ at equal grades, and ⟑ as a signed sum of its orders. A suite holds that this dot equals the
𝐚ᵀ𝐆𝐛 of the figure, which the map gives as a dashed route.

The blocks follow the groups of the code, from bases to properties. The last three blocks hold
the measures, the projections and the motion operators. A box draws only the inputs that it cannot
reach through another input, so ∨ also stands for the ∧ that it derives from. A solid line is the
route that the library follows, and each box in the library takes one. A dashed line is a route
that a test of the suite `Internal: Cayley routes` builds and holds equal to the table of the
library. A faded line is a route that no test builds yet. So the dot has three routes: from ⩓ₖ,
solid, and from 𝐚 ∨ 𝐛★ at equal grades and from 𝐆, both dashed. A faded box is an operator that
the library does not hold, such as the center norm, the distance and the flector. So the map
shows how complete the library is, and its goal is each box opaque, with each line solid or
dashed.

P01 lays out every Cayley table of the library. Each other proposal counts only the tables that
the library builds, and takes a new table into account when the library adds it.

### Against Lengyel's figure 2.16

| Table | Figure 2.16 | This proposal |
|-------|-------------|---------------|
| 𝐆 | input | from 𝖌, by 𝐆(𝐚 ∧ 𝐛) = 𝐆𝐚 ∧ 𝐆𝐛 |
| 𝟙 | input, by its orientation | 𝟙 = 𝐞₁ ∧ 𝐞₂ ∧ ⋯ ∧ 𝐞ₙ, the antiscalar basis |
| ∧ | fixed | 𝐞ᵢ ∧ 𝐞ⱼ = −𝐞ⱼ ∧ 𝐞ᵢ, by `multiplyExterior` on basis factors |
| Complements | from ∧ and 𝟙 | same, as 𝐮̱ ∧ 𝐮 = 𝟙 = 𝐮 ∧ 𝐮̄ |
| Reverse | from ∧, sign by grade | same sign (−1)^(k(k−1)/2) where k = gr 𝐮, by grade alone |
| 𝔾, ∨, ∘, antireverse | conjugate by complements | `constructAnti`: 𝐚 ∨ 𝐛 = 𝐮̱ where 𝐮 = 𝐚̄ ∧ 𝐛̄ |
| Duals | complement of 𝐆𝐮 or 𝔾𝐮 | same, `applyMap` |
| Transwedge | absent | 𝐚 ⩓ₖ 𝐛 = Σ (𝐜̱ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜★) where gr 𝐜 = k |
| ∙ | 𝐚ᵀ𝐆𝐛 | 𝐚 ⩓ₖ 𝐛 where k = gr 𝐚 = gr 𝐛, as a suite holds equal to 𝐚ᵀ𝐆𝐛 |
| ⟑ | from 𝐆 and ∧ | 𝐚 ⟑ 𝐛 = Σ (−1)^(k(k−1)/2) 𝐚 ⩓ₖ 𝐛 |
| ⟇ | conjugate of ⟑ | 𝐚 ⟇ 𝐛 = Σ (−1)^(k(k−1)/2) 𝐚 ⩔ₖ 𝐛, where ⩔ₖ is the conjugate of ⩓ₖ |
| Norms | √(𝐮 ∙ 𝐮) and √(𝐮 ∘ 𝐮) | ‖𝐮‖●² = 𝐮●ᵀ𝐮● as for each part, and ‖𝐮‖⊘² = 𝐮 ∘ 𝐮 in CGA |
| Projective vectors | absent | split the parts, and give the horizon and the CGA carrier |

### Three rules

| Rule | Tables it builds |
|------|------------------|
| `constructAnti`: conjugate, 𝐚 ∨ 𝐛 = 𝐮̱ where 𝐮 = 𝐚̄ ∧ 𝐛̄ | ∨, 𝔾, antireverse, ∘, ⩔ₖ |
| `applyConstant`, `applyMap`: fix or map operand | ★, ☆, 𝐚 ∨ 𝐛★ and each interior product, ⊖, ⊟ |
| Transwedge sum: Σ where gr 𝐜 = k | ⩓ₖ, ∙ at equal grades, ⟑ and ⟇ by signed sums |

Each dual is a complement after 𝐆 or 𝔾, on the left or on the right, as the library keeps both
sides. Each interior product is one dual fed into one product, by one rule. The squared radius
norm is the table of ∘ itself, so it needs no filter.

Direct constructors remain for the base reverse, for 𝐆 from 𝖌, for the parts and for the squared
norms. `constructDot` keeps the cells of 𝐚 ⩓ₖ 𝐛 where k = gr 𝐚 = gr 𝐛 holds. The antireverse is
`constructAnti` of the reverse, so `constructReverse` and `reverse` lose their `Spatiality`
parameter. `constructParts` splits each part by the presence of the projective vectors. The origin
splits bulk from weight, and in CGA infinity splits round from flat. In RGA, 𝐆 and 𝔾 give the same
parts, but one rule holds in both algebras.

The change also puts the tables and the constructors in the order of the groups that the header
of `pga/cayleys.nim` names. `negate` of `Cayley2D` loses its one caller and stays, marked `used`,
beside `negate` of `Cayley1D`. `filterGrades` loses its one caller, and both of its overloads
stay, marked `used` in the same way.

### Tables that change

The table below gives the new rule of each derived table that changes. In it, `s` is `base` or
`anti`, and `side` is `left` or `right`, as a field and as a chirality.

| Table | Rule |
|-------|------|
| `CAYLEYS_REVERSE.anti` | `CAYLEYS_REVERSE.base.constructAnti(CAYLEYS_COMPLEMENT)` |
| `CAYLEYS_DUAL.s.side` | `CAYLEYS_COMPLEMENT.side.applyMap(CAYLEYS_EXOMORPHISM_METRIC.s)` |
| `CAYLEYS_INTERIOR.s.bulk.side` | `CAYLEYS_WEDGE.s.applyMap(CAYLEYS_DUAL.base.side, side)` |
| `CAYLEYS_INTERIOR.s.weight.side` | `CAYLEYS_WEDGE.s.applyMap(CAYLEYS_DUAL.anti.side, side)` |
| `CAYLEYS_DOT.base` | `constructDot(CAYLEYS_WEDGES_TRANS.base)` |
| `CAYLEY_ATTITUDE` | `CAYLEYS_WEDGE.anti`, with `applyConstant` of `Basis.horizon` on the right |
| `CAYLEYS_NORM_SQUARED_RADIUS` | `CAYLEYS_DOT.anti` |

### Cells of one term

A cell is `BasesSigned` of P12, `cayley-cells`, which holds two terms under the conformal metric
and one under the rigid metric. Each constructor builds its cells with `toBasesSigned` of P12, and
the emitter sums the terms of a cell. Each map that these rules build holds at most one term in a
cell, so the emitter stays as at pin. `applyMap` adds each term that it builds and cancels none.
`toSigned` in `constructProductTransitional` asserts one term in each right dual. No check holds
one term in the left duals or the interior products. `merge` stays as P12 leaves it.

### Transwedge

Order k of the transwedge, 𝐚 ⩓ₖ 𝐛, sums one term for each basis 𝐜 where gr 𝐜 = k. The term strips 𝐜
from 𝐚 by its complement and from 𝐛 by its dual, and then joins the two results.

The transwedge has 32 variants. Three choices matter: which product strips, which dual strips 𝐛,
and whether the two complements are on opposed sides. Chirality changes the sum of no cell, and
grade order against antigrade order is a relabel. So eight families stay at even dimension, and
four at odd dimension, where the complements are equal.

Below, 𝐜̱ is the left complement of 𝐜 and 𝐜̄ is its right complement. The library takes ★ and ☆
by the right complement, so 𝐜̱ is the opposed side. Each pair of rows differs in that choice
alone.

**Strip by ∨, join by ∧, order by grade.**

| # | Term for each 𝐜 | Order 0 | Equal grades | Order gr 𝐚 | Signed sum |
|---|-----------------|---------|--------------|------------|------------|
| 1 | `(𝐜̱ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜★)` | ∧ | ∙ | 𝐛 ∨ 𝐚★ | ⟑, built |
| 2 | `(𝐜̄ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜★)` | ∧ | ∙, signs differ | 𝐛 ∨ 𝐚★ | ⟑, antigrade sign |
| 3 | `(𝐜̱ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜☆)` | 0 | weight on 𝟏 | 𝐛 ∨ 𝐚☆ | no unit |
| 4 | `(𝐜̄ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜☆)` | 0 | weight, signs differ | 𝐛 ∨ 𝐚☆ | no unit |

**Strip by ∧, join by ∨, order by antigrade.**

| # | Term for each 𝐜 | Order 0 | Equal grades | Order antigrade 𝐚 | Signed sum |
|---|-----------------|---------|--------------|-------------------|------------|
| 5 | `(𝐜̱ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜☆)` | ∨ | ∘ | 𝐛 ∧ 𝐚☆ | ⟇, by conjugate |
| 6 | `(𝐜̄ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜☆)` | ∨ | ∘, signs differ | 𝐛 ∧ 𝐚☆ | ⟇, grade sign |
| 7 | `(𝐜̱ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜★)` | 0 | bulk on 𝟙 | 𝐛 ∧ 𝐚★ | no unit |
| 8 | `(𝐜̄ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜★)` | 0 | bulk, signs differ | 𝐛 ∧ 𝐚★ | no unit |

In rows 2, 4, 6 and 8 the dual of 𝐚 in the column of order gr 𝐚 or antigrade 𝐚 is by the left
complement.

In families 3, 4, 7 and 8, the cells for order 0, equal grades and signed sum hold under the
rigid metric only. Under the conformal metric 𝔾 = −𝐆, so family 3 is −1 and family 7 is −5.

Family 1 is 𝐚 ⩓ₖ 𝐛, and it gives wedge, dot, geometric product and bulk contraction. Family 5 is
the antitranswedge 𝐚 ⩔ₖ 𝐛, which gives ⟇. The build takes each order of family 5 as the conjugate
of that order of family 1, as `constructAnti` takes ∨ from ∧. It takes the dot from family 1 at
equal grades, and the contraction as a map. A suite holds the identity at order gr 𝐚, so the build
and the transwedge cannot drift apart. The same suite holds that the dot equals 𝐚ᵀ𝐆𝐛, and that
each order of family 5 equals its direct sum.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| Four dual products from transwedge | Built, tables equal; four N³ families where maps cost N² |
| Left and right chirality | Tables identical in the census by hand |
| Dot as scalar part of ⟑ | Checked; equal only up to (−1)^(k(k−1)/2) |
| Blade products by bit operations | Weighed; second generator beside the derivation |
| Dot as 𝐚ᵀ𝐆𝐛 from 𝐆, as in figure 2.16 | Built, equal; ruled on 2026-10-17 for the transwedge |
| Dot as grade 0 of 𝐚 ∨ 𝐛★, as a pin note asks | Built, equal; ruled on 2026-10-17 for transwedge |
| Radius norm by `filterGrades` of ∘ | Removes no cell; ruled on 2026-10-17 to read ∘ whole |
| RGA parts as 𝐆 and 𝔾 | Built, equal; ruled on 2026-10-16 for one rule in both algebras |
| `Option` cells in `Cayley1D` | Library before `3121342`; two cell shapes, and no sum of terms |
| ⩔ₖ as a family of its own | Built, same terms; ruled D2 a, measured in Costs |
| Drop `CAYLEYS_NORM_SQUARED` | Built from parts at pin; outside this idea, so it stays |
| Sum of orders in the cell of P12 | Overflows the cell at cga3d, so the build stops |
| Each table of a route in `seq` cells | About 30 signatures of the suite change, for one route |

## Costs

- **Whole file.** The change replaces `pga/cayleys.nim` whole, from the digest `d0e6c285c7433a7a`
  of the file as P12 leaves it at pin. So each change of that file at head or in P12 needs the
  replacement written again.
- **One transwedge family.** The library sums one family, N³ at compile time, and takes each order
  of ⩔ₖ as a conjugate, N² for each order. A second family would add about 0.06 s to a build of
  9.3 s at cga6d, by two of three estimates, and 1.2 MiB to its peak of 595.3 MiB. Evidence gives
  that measurement at three algebras, and three estimates at cga6d from 0.06 s to 0.15 s. It holds
  the `seq` cells of pin, and with the cells of P12 that cost is unmeasured.
- **Terms in another order.** The conjugate of each base order holds the terms of the direct sum
  of that anti order in every cell, with the same signs. Only the order of two terms that cancel
  differs, in 6 cells at cga4d and 64 at cga5d. No cell differs at cga3d or rga6d. So the claim
  compares the antitranswedge tables with terms of each cell in any order, and every other table
  in order. The emitter adds the terms of a cell in order, so a result of ⩔ₖ can round otherwise
  in its last bit. That is expected, and not measured.
- **Test code.** The suite `Internal: Cayley routes` holds 49 tests. The constructors that this
  change replaces stay in it as direct references, so a reader compares each route with its
  direct rule.
- **One route in `seq`.** The suite builds the table of each route in the cell of P12. So a route
  that holds more terms than the cell stops the build at `add`. The sum of orders holds pairs of
  terms that cancel. It holds three terms in 4 cells at cga3d, 16 at cga4d and 64 at cga5d. So that
  route alone keeps `seq` cells, in a type of the suite, `Cayley2DSum`. The suite compares it by
  net terms.
- **One family needs one function.** Under Nim 2.4.0 at 6D, the compiler stops with "VM problem:
  stack frame too large" where a constant holds one family alone. The form that builds at 6D
  writes the base family and the conjugate of each base order into the result of one function.
- **No gain at run time.** Every exported name, type and table stays as P12 leaves it at pin, and
  each cell keeps its terms. So no operator changes its terms, none runs faster, and no caller must
  migrate.
- **Private functions.** The removed and changed functions are private. `pga/operators.nim` and
  the modules of this project that import `cayleys {.all.}` call none of them.

## Open decisions

None. The Architect ruled D1 a and D2 a on
[the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921). By D1 a, the
library adopts this derivation now, and P08 and then P03 land on it. By D2 a, ⟇ takes each order
of ⩔ₖ as the conjugate of that order of ⩓ₖ. D2 a also asks for a suite that builds each table by
every route of the library map, with the direct constructors at pin as references. On
[the order of proposals (#1385)](https://github.com/mraxilus/delegations/issues/1385), the
Architect ruled that this proposal builds each cell with `toBasesSigned` of P12 (#1385D1 a). So it
builds on P12.

## Landing

- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, where the
  constructors stand in `pga/constructions.nim`. Each table holds the same terms.
- **P08, `compound-tables`.** It quotes a line of the header of this file and reads `applyMap`,
  so it lands after this proposal. Its rigid table `CAYLEYS_SUPPORT` follows `CAYLEY_ATTITUDE`,
  and its conformal tables follow the carrier, so all five join the group of properties.
- **P03, `partner-sign`.** It builds on this proposal and on P08, so it lands after P08.
- **Change `cayleys-hygiene`.** It renames an overload of `constructProductInterior`, which this
  proposal deletes, so its edits are void once this proposal lands. Its other idea still applies,
  because this proposal writes the parity k(k−1)/2 of the reverse twice, in `reverse` and in
  `constructProductGeometric`.
- **Changes `doc-comments` and `doc-comments-2`.** Each edits `pga/cayleys.nim` too. If this
  proposal lands second, its Replace carries their text under a new digest. If a change lands
  second, its edits of that file apply as written. `doc-comments-2` also edits the import line of
  `tests/suites.nim` that this proposal edits. If `doc-comments-2` lands second, it quotes that
  line again. A line of `doc-comments` in the header of `pga.nim` points at the TODO of
  `CAYLEYS_DOT`, which this proposal removes. Whichever of the two lands second drops that
  pointer.
- **Dot doc of `doc-comments`.** Its edit that quotes `  CAYLEYS_DOT* = block:` applies after
  this proposal too. It then gives a doc to one table constant, and this proposal gives none. The
  header of `pga/cayleys.nim` states the dot already.
- **P12, `cayley-cells`.** It lands first (#1385D1 a). The Replace of this proposal starts from
  `pga/cayleys.nim` as P12 leaves it, and builds each cell with `toBasesSigned` of P12.

## Evidence

The suite `Internal: Cayley routes` builds each solid and dashed route of the map, and each
direct constructor. It holds each equal to the table of the library in the net terms of each
cell. The claim of kind `suites` runs it at rga3d, rga4d, cga4d and cga5d. A route that holds in
one algebra alone skips in the other.

A claim of kind `program` runs `laws.nim` of P12 on this stack, at the nine algebras of P12. Its
walk reads each slot of each cell of each table that pin exports, which this change derives here.
So each slot past the count holds the default term. The plain `==` of cells, which P10 uses, then
reads the terms alone once both land. A run by hand on 2026-12-12 held it at rga2d, cga3d, rga4d,
cga5d and cga6d, at 408 to 136,256 cells.

A dump on 2026-12-06 prints each table that the claims name, at library commit `7ef9f4d` and with
this change, at rga4d, cga4d and cga5d. Each cell holds the same terms with the same signs on both
sides. Only the cells that Costs names hold them in another order, and each of those cells holds two
terms that cancel.

A measurement by hand on 2026-12-06, on a Xeon of family 6 model 173 with 4 cores, gives the cost of
the second family. It compiles the library alone to C from the entry `import pga`, with an empty
cache, `-d:release` and Nim 2.4.0. That is the method of a claim of kind `build`, but no claim of
P01 checks it. Three copies of the library at commit `7ef9f4d` take turns in each run: that commit,
a copy with two families, and a copy with one family. This change takes the transwedge code of the
copy with one family as written. There, one function builds the base family and the conjugate
`constructAnti` of each base order. Each copy builds seven times at each algebra, in an order that
rotates by run.

| Algebra | Seconds, two over one | Seconds, two over pin | Peak, two | Peak, one | Peak, pin |
|---------|-----------------------|-----------------------|-----------|-----------|-----------|
| cga5d | ×1.004 | ×0.986 | 210.5 MiB | 210.5 MiB | 210.6 MiB |
| rga6d | ×1.034 | ×0.986 | 394.9 MiB | 394.6 MiB | 392.6 MiB |
| cga6d | ×1.016 | ×0.975 | 596.6 MiB | 595.3 MiB | 615.5 MiB |

Each ratio is the median of seven paired builds, and single pairs of two over one at the three
algebras spread from ×0.897 to ×1.065. The peak of each copy repeats to 0.01 MiB in each run. At
cga6d, three estimates give the time of the second family, and each lies inside that spread. The
median of two families less the median of one is 0.056 s, and ×1.016 of 9.2 s is 0.15 s. In five
more pairs, ten more families add 0.27 s to 0.94 s, so one family costs about 0.066 s at the
median. At rga6d, ×1.034 of 6.6 s gives 0.22 s, and pin builds slower than this change at each
algebra.

Those five pairs raise the peak by 0.05 MiB alone. So most of the 1.2 MiB between the copies likely
comes from how each copy builds its tables, and not from the second family. A program also compares
the tables of the two copies at cga4d, cga5d and rga6d. The anti orders hold equal net terms, and
both sides of `CAYLEYS_WEDGE_DOT` are equal cell for cell.

A census by hand on 2026-10-12 checks chirality and the family count at nine algebras: rga2d to
rga6d, and cga3d to cga6d. It calls `constructProductsTransitional` with each strip product, dual,
chirality and side of each complement. At each of the nine, its tables agree with the families
and the chirality that Idea states. The census compares the sum of each cell. By raw cells,
chirality changes the order of terms in each of the 16 variant pairs at cga3d and cga4d.
