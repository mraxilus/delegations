# pga_benchmark

Benchmark and gap list that holds `pga` to Lengyel's typed reference: what is measured, on
what, and how far each measurement sits from its target. The words of the repository itself
are in the root glossary. Only what is specific to this project is defined here.

## Standards

The root glossary holds the default standards, and this project has selected none of its own.

## Language

**Measurand**:
One catalogued operation on stated operand kinds, such as `∧` on Point and Point. It is the
unit that everything here measures.
_Avoid_: probe, case, operation, op, benchmark case

**Catalogue**:
The compile-time list of every measurand for one algebra. Every instrument walks it, so
nothing is benchmarked by hand.
_Avoid_: table, manifest, inventory, list

**Expression**:
The library code that a measurand evaluates over `m` and `n`, such as `(m ∧ n)`.
_Avoid_: spell, formula, call, form

**Reference**:
The hand-rolled typed form of Lengyel that a measurand is measured against, written here in
Nim from the book. It is the type optimised lower bound.
_Avoid_: typed form, optimal form, oracle, ground truth

**Lower bound**:
What a measurand cannot spend less than. Each one carries two, and the library stands above
both.
_Avoid_: floor, ceiling, target, minimum, best case

**Multivector lower bound**:
The arithmetic and the bytes moved that the algebra demands of any implementation over a dense
multivector. It is derived from the axioms, and never measured.
_Avoid_: dense floor, dense bound, representation bound

**Type optimised lower bound**:
What the typed reference spends, which needs a representation that a dense multivector
cannot reach. It is measured rather than derived.
_Avoid_: typed floor, sparse bound, reference bound

**Shape**:
The arithmetic form of one operation, such as Wedge, Geometric or Norm. Each shape carries the
rule that derives its multivector lower bound.
_Avoid_: form, pattern, product type

**Chain**:
An operation that the library composes from several operators, as a projection is a dual
product and then a full product. Its multivector lower bound sums what each step demands, so
it is an estimate and never a proved minimum.
_Avoid_: composed operation, compound operation, composite, pipeline

**Kind**:
What the operand of a measurand is: General (dense, mixed grade), Scalar, or one typed
object such as Point.
_Avoid_: type, class

**Implementation**:
Which of the three is measured: the dense operator of the library, the reference, or the dense
form.
_Avoid_: side, party, subject, control

**Dense form**:
The straight-line implementation of a general measurand, generated from the tables of the
library. It assigns each coefficient once as the sum of its terms, with no fill, no intermediate and
no call. A general row is timed against it, as a typed row is timed against its reference.
_Avoid_: dense reference, bound form, oracle

**Widen / narrow**:
To put a typed object into the coefficients of its bases in the dense multivector, and to read it
back out. A narrow asserts that the other coefficients are zero.
_Avoid_: bridge, embed, extract, lift, convert

**Measurement**:
One timing or count of a measurand, with how it was taken: machine, method, date.
_Avoid_: figure, reading, sample, result

**Static measurement**:
A count read from the C that the compiler emits. It covers multiplies, adds, subtractions,
divides, zero fills, intermediates, copies, error checks and calls, and the bytes moved that
are modelled from them.
_Avoid_: inspect document, counts, static analysis

**Runtime measurement**:
A timing, an allocation count or a NaN share, taken by a run of the measurand over its
pool. A timing is stated at 4 GHz, whatever clock the processor ran at.
_Avoid_: bench document, timing, benchmark result

**Machine measurement**:
A count of the work the machine does for one measurand: instructions executed, bytes read and
bytes written. Valgrind traces it, with the measurand in a wrapper of its own.
_Avoid_: machine count, traced measurement, dynamic count

**Bytes moved**:
The bytes that one call moves, modelled from static measurements: operands read, result
written, zero fills, whole-object copies, intermediates. They are the bytes that the code names,
and never cache traffic.
_Avoid_: movement, data movement, traffic, footprint, memory cost

**Intermediate**:
A local full-width multivector that a library function declares and zero-fills
mid-chain.
_Avoid_: temporary, scratch, local

**Baseline**:
The committed static and machine measurements that the guard compares a fresh reading against.
Only the `baseline` verb moves it, after an intended change.
_Avoid_: snapshot, golden, expected, recorded

**Guard**:
The verb that fails on any static or machine measurement, or bytes moved, that grew against the
baseline. It is what `drive` runs in CI.
_Avoid_: gate, check, regression test

**Gap**:
One measurand of one algebra, with the measurements of both implementations and a stable
`G` number.
_Avoid_: row, finding, entry

**Cause**:
One design-level reason that many gaps are over, decided by a rule over the documents with
its evidence, and carrying a `D` number.
_Avoid_: design gap, theme, issue, root cause

**Over / met / unmeasured**:
The verdict of a gap or a cause. The library exceeds a target, meets every target, or has
nothing to decide on.
_Avoid_: open, closed, failing, passing

**Tolerance**:
The factor that a runtime measurement may exceed its reference by, before a gap is over on
time.
_Avoid_: time band, slack, margin, noise band

**Spread**:
The range that holds 99% of the time ratios of functions that a change leaves alone while it moves
others. It reads the evaluations of the current count of runs. A time ratio outside it counts as
moved.
_Avoid_: noise band, noise floor, jitter

**Docket**:
The committed map from the key of a gap to its number. It allots the next number to a new
key, and reuses none.
_Avoid_: ledger, register, index, roll, numbering

**Publication**:
The URL of one published page, with the digest of that page as built when it was published.
`pages/published.json` holds one publication for each page.
_Avoid_: register, ledger, listing

**Shell**:
The hand-written HTML that every page is built in, `pages/shell.html`.
_Avoid_: template, layout

**View**:
One of the three pages Progress, Performance and Proposals, each of which has a figure on the home
page. Each view shows the library at the pin from one side.
_Avoid_: tab, dashboard, section

**Library map**:
The figure on the Progress page that derives every Cayley table from the metric and 𝟙, in the
order of the code. Each of its boxes shows the state that the library holds at the pin: a table of
its own, other operators, or missing.
_Avoid_: completion map, progress map, table graph

**Lineage**:
The boxes that a box uses, and the boxes that use it, by main routes, each at its hop. The lineage
of a proposal is its bases and its dependents, on each path of links, with the links between them.
_Avoid_: chain, cone, reach, family, kin, each in this sense

**Change**:
A small proposed edit to the library: one Markdown file in `changes/` that says why, then quotes
each edit with its replacement.
_Avoid_: patch, fix, diff, case

**Proposal**:
A future state of the library, explored before the Architect adopts it. One directory in
`proposals/` holds its argument, its candidate change and its claims. Its number stays its own,
cited as `P01`, and its status is proposed, implemented, withdrawn or deferred.
_Avoid_: design, plan, RFC

**Layer**:
A set of undecided proposals of one depth, where the depth of a proposal is its longest path of
undecided bases. Its number is that depth, so layer 0 builds on no undecided proposal.
_Avoid_: wave, stage, round, tier, rank

**Evaluation**:
What a change or a proposal measured when tried on a copy of the library at pin. One document
in `evaluations/` holds it.
_Avoid_: trial, experiment, validation, run

**Claim**:
One statement of a proposal that its evaluation checks, such as "tables equal".
_Avoid_: assertion, promise

**Note**:
A remark on library source, anchored by a quote. `marginalia/notes.md` holds every note.
_Avoid_: annotation, comment

**Quote**:
Lines of the library at pin that a change edits or a note is about. A quote never gives a line
number, since a line number moves with every library commit.
_Avoid_: anchor, snippet, hunk

**Library head**:
The newest commit of the library repository. The pin must hold the same library tree.
_Avoid_: reference head, latest

**Restamp**:
Move the stamp of a runtime measurement to a new pin, where every build it was taken on emits
the same C there.
_Avoid_: carry, port, rebase, re-pin

**Algebra**:
One measured setting, a dimension count and a metric, such as `rga4d`.
_Avoid_: configuration, config, target, signature

**Basis-set type**:
A type that holds the coefficients of one set of bases alone, dense in basis order, as
`MultivectorOf[B]` of the library does. A named one is an alias of a set, such as
`Multivector2`. An exact one holds the bases that an operator reaches.
_Avoid_: kind, exact kind, named kind

**Basis-set form**:
An operator of the library on basis-set types, which returns the exact basis-set type of the
bases that its table reaches.
_Avoid_: exact form, typed operator, generic product

**Comparison tolerance**:
The bound under which `=~` counts two coefficients equal and `grade` counts one as zero. It is
1e-9 at 64 bits and 1e-4 at 32 bits, times a scale that each rule chooses.
_Avoid_: tolerance, alone in this sense; places

**Homogeneous scalar**:
The pair s𝟏 + t𝟙 of a scalar and an antiscalar, which stands for the value s/t kept with its
weight t. It is a dual number under the rigid metric, a complex number at cga4d and cga5d, and a
split-complex number at cga3d and cga6d.
_Avoid_: magnitude, dual number, dual scalar

**Even antigrade**:
The parity of the bases whose antigrade, the dimension count less the grade, is even, and of a
multivector that holds only them. A motion operator has even antigrade at every algebra.
_Avoid_: antieven

**Odd antigrade**:
The parity of the bases whose antigrade, the dimension count less the grade, is odd, and of a
multivector that holds only them. A reflection operator has odd antigrade at every algebra.
_Avoid_: antiodd

**Motion operator**:
An even product of reflections in lines, planes, circles or spheres, taken as one element. It
acts by the sandwich 𝐕 ⟇ 𝐮 ⟇ 𝐕̰. It is Lengyel's motor, in the rigid and the conformal algebra.
In the conformal algebra it covers translation, rotation, transversion and dilation.
_Avoid_: versor, even versor, rotor, spinor

**Reflection operator**:
An odd product of reflections in lines, planes, circles or spheres, taken as one element. It acts
by the sandwich −𝐅 ⟇ 𝐮 ⟇ 𝐅̰. It is Lengyel's flector, in the rigid and the conformal algebra. In
the conformal algebra it covers the inversion in a sphere, or in a circle at cga4d.
_Avoid_: versor, odd versor
