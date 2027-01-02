# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-09-29 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |
| Pruned  | de53b987e9686537ecae415d637952640dafb9ce |

Origin: the Architect audited `pga` (head `0bc4655`) in the session that opened this project.
The audit measured:

- a dense-representation cost of about nine times a hand-written sparse product at 4D;
- zero-filled intermediates on every operator chain;
- no cross-module inlining;
- per-term error-flag checks;
- dead compile-time Cayley work;
- conformal norms that return NaN.

This project turns that audit into a standing instrument. It is the gap list that the
Architect reads during work on the library, and the measurements that show nothing
regressed.

Authority replicated: Lengyel's equations, through the library's own suites and through the
typed reference here. There is no vendored source. The list itself is `gaps.md`, generated
and committed, and its identifiers live in `baseline/docket.json`. The words are in
`GLOSSARY.md`, and the Architect chose every one. Nothing here counts its own gaps in prose:
`nim r tools/build.nim gaps` counts them, and the list says.

## Catalogue

Every operation that the library exports is one `Measurand` value, built at compile time
under the same `when` that the library selects its algebra with. So one list serves every
algebra. A general measurand spells each exported operator over dense multivectors. A typed
measurand spells the same operator over the operand kinds that Lengyel's reference has a form
for, and it names that form.

The transform measurands spell the motor sandwich as a chain of three steps, since the library at
pin has no operator for it. Where the library declares `⟇⟇~∘`, as P13 adds, they spell
`(m ⟇⟇~∘ n)` and name its one function. P13 builds its table from the types of both operands, so
the motor reads the typed pool where the operator takes it (Widening and pools). So an evaluation
of P13 times and counts the table of a motor, and D08 names the chain at pin.

Expressions are strings, fully parenthesised, because the header of the library warns that
`∨` parses as additive and `∧` as multiplicative. They are lowered by `parseExpr` where the
measurements are emitted. `^` is a template over `^∘` in the library, so the C carries only
the latter. `TEMPLATES` records the pair, and the suite holds it to the source of the
library. `MISSING` names the center norm, which the library declares as an error.

`INLINED` names the symbols that the library spells as a template over a field read. At the pin the
component accessor `[]` is such a template. So the C carries no function for it, and the emission
suite passes over it. A suite holds `INLINED` to the source of the library, as it holds `TEMPLATES`.
The gap row for `select_part` carries a dash for every count, and its verdict rests on time alone.

The squared norms `|∙²` and `|∘²` are spelled in backticks, as `` (`|∙²`(m)) ``. The
character `²` is no operator character to the lexer, so the prefix form splits it off as an
identifier and `parseExpr` fails on it. These two operators carry no alias in the umbrella,
so their alias field stands empty and the alias suite passes over them.

Their cite is the
equation that defines the norm. The squared quantity is what stands under its root. The
suites of the library cite none. The reference returns the weight squared norm as an
`Antiscalar`, so that widening puts it in the antiscalar coefficient where the library writes it.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Catalogue`. Ids are unique. Every
expression compiles against the library. The set of symbols equals the set of exported
operators, read out of `pga/operators.nim` and `pga/multivectors.nim`. The set of aliases
equals the exports of the umbrella. At pin, each transform spells the chain.

Verified by the evaluation of P13. Each transform counts `⟇⟇~∘` at a motor type: 82
multiplies and 90 adds and subtractions at rga4d, and 23 and 16 at rga3d.

## Reference

`reference/rigid3.nim` (4D, rigid) and `reference/conformal3.nim` (5D, conformal) hold
Lengyel's typed objects and optimal forms for 3D Euclidean space, written in Nim.
`reference/rigid2.nim` (3D, rigid) and `reference/conformal2.nim` (4D, conformal) hold them
for 2D Euclidean space. They are in 64-bit floats, so both implementations run the same
scalar. Every 3D operation was derived from the equations of the book and from the library's
own definitions. The Terathon Math Library was read as a cross-check of forms and counts, and
nothing of it was copied.

**The 2D forms come from an expansion of the definitions.** A script expands each definition
of Lengyel's exterior algebra on the components of the typed objects. At rga3d its metric is
e₁² = e₂² = 1 and e₃² = 0. At cga4d it is e₁² = e₂² = 1 and e₃ ∙ e₄ = −1. The expansion
reproduces the library on every pair of basis elements: 400 cases at rga3d, 1 245 at cga4d.
They cover every product, complement, dual, part, attitude, carrier and cocarrier.

The expansion also reproduces the support, centre, container and partner on one integer operand of
each grade. The attitude takes 𝐞̅₃, the complement of the origin, as it takes 𝐞̅₄ at cga5d. The
motor transforms factor the expansion to 14 multiplies, where it spends 30. The partners are
factored by hand, 15 multiplies for a dipole where the expansion spends 36. The script stays out of
the tree, because no checker reads its kind of file. The law suites hold every form to the library
on the pools instead.

Where the sign conventions of the library differ from Terathon's, the library's were adopted,
because the library is what is measured. The bulk and weight duals of points and planes carry
the opposite sign. The conformal antidot is the negated dot. The cocarrier of a circle reads
`LineFlat(v: -g.xyz, m: -c.v)`. The `Partner(Circle)` scalar of Terathon carries a sign typo,
and the form here is `f = gw² - v·v - g·m`, which the law suite confirms against the library.

**Each conformal round object carries the norms of the book.** The four part norms come from
Table 4.12 at cga5d and Table 4.28 at cga4d. The center norm and the radius norm come from Table
4.13 or Table 4.29. Each form takes the order of the terms of the book, and has a squared spelling
and a root, because the library measures both. The Terathon Math Library gives the same square for
each, as `SquaredBulkNorm` and its siblings, and it spells no root. A norm on the antiscalar wears
`Antiscalar`, as the rigid weight norm does.

The root of the radius norm is `ScalarHomogeneous`, the homogeneous scalar s𝟏 + t𝟙 of the glossary.
A real object has a square that is not negative, and its root lands on 𝟙 as the antiscalar. An
imaginary object puts the root of its negated square on 𝟏 as the scalar. At cga4d and cga5d, 𝟏 ⟇ 𝟏 =
−𝟙, so each root squares back under ⟇ to the square, as (4.45) asks. The library at pin takes the
root on 𝟙 alone, so an imaginary object reads NaN there.

Each radius row of the suites holds three laws, and each object meets two of them. The root of the
reference squares back under ⟇ to the square of the library. On a real object, the library equals
the reference. On an imaginary object, the root of the reference is not negative, and the library
reads NaN on the antiscalar and zero elsewhere. That NaN is the gap, and a floor of each sign keeps
both branches in the run.

The square of the center norm is the round bulk norm squared plus the flat weight norm squared
(4.43). The library declares the center norm as an error, so no measurand pairs it, and `MISSING`
names it as a gap. A law holds each form to the two norms that the library spells.

Rejected: the float root of a negative square, which gives NaN as the library at pin does. The
ruling of #1132 takes the root that the book gives. Each root costs one `abs` and one test of the
sign, and on an imaginary object the timed pair compares a root with a NaN.

Measured by hand on 2026-11-30 with `-d:release`, on a Xeon of family 6 model 207. Each form ran
alone in a loop over the round points of cga5d, for 4000 rounds in two passes. At the median, the
float root takes 1.70 ns for each object, and the root of either sign 2.11 ns. A select of each
field and a root of each clamped sign also take 2.11 ns, so the form with the test stays. The loop
is not kept, and it reads `getMonoTime` around one call for each object.

Verified by `test_cga5d.nim` and `test_cga4d.nim`. The suites `Chapter 2`, `Wiki: Flat bulk`,
`Wiki: Flat weight` and `Wiki: Radius norm` hold each form against the library on the pools. Suite
`Wiki: Center norm` holds the center norm, and suite `Internal: Inspector` holds the multiplies and
adds that each doc states to its C.

**Each conformal flat object carries the parts and norms of the book.** The pools hold the flat
point, the line and the plane at cga5d, and the flat point and the line at cga4d. The four parts,
the four norms and their squares come from Tables 4.11 and 4.12 at cga5d, and Tables 4.27 and 4.28
at cga4d. The round parts and norms of a flat object are zero, and the tables give a flat object no
center norm or radius norm. Each id names its kind head first, as its type does, so
`bulk_point_flat` is the round bulk of a flat point.

Each flat object is the carrier of a random round object, so it is a true flat. At cga4d the carrier
negates each component, so the weight of a flat point lies near −1. Rejected: components drawn
directly, which give a line whose direction and moment are not orthogonal, and so no line. The pools
draw the flats after every round object, so the round pools hold the same objects as before. The
order of draws in `fillPools` holds this, and no test does. Measured on 2026-11-29, the share of NaN
that the library gives on each round radius row reads the same before and after the flats.

Every other typed row of the catalogue takes round objects alone, and gives a flat object only as a
result, as the carrier does. Verified by `test_cga5d.nim` and `test_cga4d.nim`. The suites
`Chapter 2`, `Wiki: Flat bulk` and `Wiki: Flat weight` hold each form of a flat object against the
library on the pools.

**A typed point unitizes by the size of its weight, as the book does.** The weight norm of a
point is |w|, so the sign of w stays, as `^` of the library keeps it. Lengyel's code divides by the
signed w, so w = 1, and the Architect chose the rule of the book on 2026-10-10. The form spends
one absolute value and one multiply more than the code.

Rejected: the signed w of the code. `^` takes any multivector, where only the norm is defined, and
the sign needs the type of the object. `marginalia/notes.md` gives what the code saves, under
"Unitization keeps the sign of the weight".

Verified by `test_rga4d.nim` and `test_rga3d.nim`, suite `Chapter 2`: each point of the pool,
with its weight negated, unitizes as the library unitizes it. The pools draw w near 1, so without
the negation no measurand sees the sign.

Every form is `{.inline.}`, so it lands in the same nimcache as the operators of the library, and
the same reader counts it.

**Each form that builds an object reads its operands into scalars, and writes its result from
them alone.** A scalar takes the notation of the header of its module (III.5). So `pˣ` is the x of
a point `p`, and `lᵛˣ` is the x of the direction of a line `l`. A zero is `0.0` in each component,
and a copy goes component by component. In C, a `Vector3()` default zero-fills through
`nimZeroMem`, and a whole-object copy calls the `=dup` hook that the compiler makes for `Vector3`.
Either cost would charge the reference for work that hand-written code does not do.

The result arrives by pointer, and Nim builds C with `-fno-strict-aliasing`. So gcc must take the
result as a possible overlap of an operand. Then a form that writes one field before it reads the
next gets no vector instruction. With each read first, `reverse(Line)` at rga4d takes 14
instructions under Nim 2.4.0, and 22 where each component is read just before its write. Measured
on 2026-10-28 by `objdump` of a `noipa` wrapper of each form, built with the flags of the machine
build.

Rejected: a vector template that holds a `let`. Nim 2.4.0 zero-fills an object that `let` binds
to the result of such a template. The forms that used them held 52 fills at rga3d and rga4d.
Rejected too: `{.noalias.}` on each operand, which gives the same instructions as the scalars. It
is a promise that the compiler never checks, and it keeps the copies of the templates in C.

Three builds of the bench timed zeros and copies at rga4d and cga5d, five alternating runs each.
They ran on `linux amd64, 4 cores` on 2026-10-03 at `3121342`. The builds spell zeros and copies by
component, through `Vector3()`, and as a whole copy. At rga4d `bulk_line` runs 2.61 ns by component,
23.49 ns with `Vector3()` and 4.19 ns with the copy. The other three line rows with a default run
22.5 to 23.5 ns, and `attitude_plane` runs 3.35 ns against 2.14 ns.

Rows that use neither move ×0.65 to ×1.29, so the copy in `transform_line_motor`, ×1.04, does not
show. At cga5d a default adds 18 to 30 ns to eight rows, and a copy adds 1.6 to 4.4 ns to seven.
Why a default costs 20 ns in a line row and 1.2 ns in `attitude_plane` is not isolated.

Unitize forms take one reciprocal and multiply, as Terathon does, where the library divides each
component. The divide column shows both. A form selects the factor 1 at zero weight, in place of
an early `return`. Nim 2.4.0 fills the whole result of a function that returns early, and gcc
keeps that fill, since the result can alias the operand.

**Each motor transform spells the antisandwich 𝐐 ⟇ 𝐱 ⟇ 𝐐̰ exactly, for every motor.** In 3D the
rotation is the matrix of the quaternion (Qᵛ, Qᵛʷ), scaled by its squared norm s. The translation
is 𝐭 = 2(Qᵛʷ Qᵐ − Qᵐʷ Qᵛ + Qᵛ × Qᵐ). The weight of a point and the position of a plane take s.
The moment of a line gains 2(Qᵐʷ 𝐤 + kʷ Qᵐ + Qᵐ × 𝐤), from the quaternion k = lᵛ (Qᵛʷ, −Qᵛ).

In 2D the cosine is (Qʷ Qʷ − Qᶻ Qᶻ), and the weight takes the factor (Qᶻ Qᶻ + Qʷ Qʷ). The Architect
asked on 2026-10-28 for the form most accurate to each operation (D2 of #772). That holds even
where the form changes.

The motors of the pools are unit only to within rounding. So a form that takes s as 1 errs by
as much as it rounds. The table holds each form against the antisandwich in exact rational
arithmetic, on motors drawn as the pools draw them. Each cell reads the unit form, then the
exact one:

| Transform | Multiplies | Worst error | Root mean square error |
|-----------|------------|-------------|------------------------|
| 3D point | 25 → 35 | 1.9e-15 → 1.3e-15 | 1.79e-16 → 1.45e-16 |
| 3D line | 57 → 52 | 4.4e-15 → 2.0e-15 | 2.53e-16 → 1.69e-16 |
| 3D plane | 36 → 35 | 4.3e-15 → 2.1e-15 | 2.28e-16 → 1.47e-16 |
| 2D point | 15 → 14 | 1.71e-15 → 1.71e-15 | 1.68e-16 → 1.60e-16 |
| 2D line | 15 → 14 | 2.37e-15 → 2.37e-15 | 1.62e-16 → 1.56e-16 |

Measured on 2026-10-28 by a script in Python 3 with `fractions`. It evaluates the antisandwich
from the definitions of the book, on 6 000 samples at rga4d and 4 000 at rga3d, seed 772.
The same script holds each exact form equal to the antisandwich on 300 arbitrary rational motors,
so the form errs by rounding alone. The script stays out of the tree, as the expansion does.
Verified by `test_rga4d.nim` and `test_rga3d.nim`, suite `Reference: Motor of any norm`: each
transform equals the library at each motor of the pool, scaled by 2.

Rejected: a matrix that takes the motor as unit, 45 multiplies for a line, which keeps the error
of the unit form. Rejected too: the exact form through the quaternion, as the unit form spells it.
Its root mean square error is higher for each transform. It spends 30 multiplies for a point
against 35, 64 for a line against 52, and 38 for a plane against 35.

**No reference function calls another.** Under `--panics:off`, each call to a Nim function
fills its result with zeros and branches on the error flag after it. Hand-written code spends
neither. So each form spells every component itself, and a form that two functions share is
spelled in each. A spelled form carries the terms of the form it repeats, so their
arithmetic counts are equal.

Five alternating runs on `linux amd64, 4 cores` on 2026-10-02 time the reference with and without
those calls, one build each. At rga4d the unitize of a line, a plane and a motor ran ×0.23 to
×0.24 of its time with the call. The other changed measurands moved ×0.52 to ×1.35. In the
same runs, measurands with unchanged code moved ×0.60 to ×1.11. So outside the unitize forms,
the effect on time is not separable from code layout.

Verified by `test_rga4d.nim` and the other stubs, suite `Chapter 2` and one suite `Wiki: <page>` for
each wiki page that a typed measurand cites. For every typed measurand and every seeded sample, the
reference widened into the dense multivector equals the library within `=~`. Each check cites its
equation or wiki page. Each of the four algebras of the stubs carries a typed reference. An
algebra that the sweep alone reaches holds one skipped test in each of those suites, which names
the gap. Suite `Internal: Catalogue` holds every typed cite under
chapter 2 or a wiki page, so no cite falls outside every suite.

Suite `Internal: Inspector` reads the nimcache of the test binary itself. It holds the doc of
every reference function to the multiplies, adds and divides that its C spends. It holds every
reference function to no zero fill, no whole copy and no error check. The count it reads must reach
`FLOOR_FUNCTIONS_REFERENCE`, which is 73 at rga4d, 84 at cga5d, 50 at rga3d and 66 at cga4d.

The model of bytes moved reads the size of a typed stem from the module of its function. The
2D and 3D references share type names at other sizes: a 2D point is 24 bytes, and a 3D one 32. Suite
`Internal: Inspector` holds both sizes. A stem that the model does not know moves no byte. So that
suite also holds that the model knows each stem of each typed reference.

## Widening and pools

A widen puts each typed object into the dense multivector at the indexes of its bases. A narrow
reads it back, and asserts under `-d:testing` that every other coefficient is zero. Pools are filled
once from `randomize(0)`: dense multivectors of every grade, typed objects in general position,
lines and planes joined from points, and motors unitized. Every typed pool has a widened
image, so the two implementations read equivalent operands.

**A transform reads its motor at the type of a motor where the library can.** The pool
`POOL_MOTOR_TYPED` holds the part of even antigrade of each widened motor, at
`MultivectorOf[BASES_MOTOR]`.
Where the library's `⟇⟇~∘` takes that type, the catalogue marks the motor of each transform as
typed. Its library side then reads that pool, and the inspector keys it by the stem
`MultivectorMotor` (Inspector and bytes moved). At the pin no transform takes it, so no measurand
reads a typed operand. A motor holds its part of even antigrade alone, so the typed image loses no
coefficient.

Only the motor of a transform reads at its type. The catalogue stops its build where it types any
other operand. The namer of pools and the inspector refuse a typed name of any other kind.

- Rejected: every typed operand at its type. P04 takes each type, so each evaluation that builds
  on P04 would then time its forms in every measurand, beside the change that it weighs.

Verified by `test_rga4d.nim` and the other stubs. Suite `Chapter 2` and the `Wiki` suites run
through the widening, and suite `Internal: Measurements` runs every measurand over the pools. That
suite also holds the typed pool to the widened one, and the name of each pool. It holds that a
typed name of any other kind stops the build. Suite `Internal: Catalogue` holds the guard of the
catalogue on each measurand, typed and not.

## Measurements

`defineCatalogue` turns the catalogue into one timed loop for each measurand of each
implementation. Operands are template aliases into pool elements, and never copies, so the loop
moves only the traffic of the operation itself. Every result is folded into one sink after
the timing, so nothing is dead. The share of results that carry NaN is counted. The radius norm
at pin returns NaN where 𝐦 ∘ 𝐦 is negative, and that is measured rather than stated.

**An optional result folds its value, and none folds nothing.** None marks a value that the
operation lacks, so the share of NaN counts no none. So a change whose operation returns an
`Option` builds and times in the bench. P10 makes the radius norm such an operation. Rejected:
none counted as NaN, which would report absence as a fault of floats.

**A new routine in a module of the bench changes the C of pin.** The compiler numbers the symbols
of a module in order, so each routine renumbers the symbols after it. The bench of pin then emits
other C than the C that `bench` timed, and `restamp` finds the digest of each runtime baseline
changed. Verified by hand on 2026-11-28: `nim c --compileOnly` of the bench at rga3d, before and
after one new overload of `fold`. So the fold of an object takes a branch for `Option`, and no
overload, and the bench of pin emits the same C. `fold` and `isAnyNan` are verified by
`test_rga4d.nim` and the other stubs, suite `Internal: Measurements`.

**Each timed loop has a procedure of its own**, one for each measurand of each implementation,
as the function of a caller would call it. In one function that holds every loop, Nim puts an
error check after each call, and gcc guesses that each check may be taken. Its estimate of
reaching code below then falls to zero after the first measurand. Code that gcc estimates
never to run is optimised for size, and gcc does not vectorise its loops. So the loop of `+`
stayed scalar, while the straight-line dense form still became two-wide adds.

At rga4d at `d9be8ae`, gcc estimated 5 215 of the 5 306 blocks of that function never to run.
It analysed 5 of its loops for vectorisation. Without its guessed profile, it analysed 673 and
vectorised the loop of `+`. Three alternating runs of each build at rga4d, on `linux amd64,
4 cores` on 2026-10-03, time the library against its dense form:

| Measurand | One function | A procedure each |
|-----------|--------------|------------------|
| `+` | ×1.54 | ×0.78 |
| `-` | ×1.48 | ×0.79 |
| `-m` | ×1.85 | ×1.00 |
| `scale` | ×1.29 | ×1.01 |
| median general measurand | ×1.035 | ×1.001 |

The norms stay at ×1.7 and the antigrade selection at ×2.9, so those gaps are the library's.
Suite `Internal: Inspector` holds each timed loop in a C function of its own.

**Result elements start uninitialised (`noinit`).** A fill of zeros that the compiler sees lets it
delete each store of zero that repeats the fill. The bench then times fewer stores than a caller
pays.

Alone, `∙` at rga4d ran at 4.4 ns into elements filled once with zeros, and at 7.0 ns into elements
left uninitialised. In the bench at `3121342`, the machine code holds 245 stores of zero
with or without the fill. So there a fill gives no measurand a discount, and the `noinit`
keeps it so as the catalogue grows. Both figures are from `linux amd64, 4 cores` on 2026-10-02.

**A result of three floats or fewer is bound before it is stored.** Nim returns such a result by
value. Stored straight into its element, it passes under Nim 2.3.1 through a temporary that the
call site fills with zeros. In a large function, gcc keeps that fill as a call to an out-of-line
`rep stosq`. A caller of normal size pays nothing, because there the fill is two stores that gcc
deletes. Nim 2.4.0 stores such a result in place, so the binding holds the loop free of that fill
under either.

Of the 2D reference rows, 30 return such a result, and of the 3D ones none. Compiled unbound at
rga3d on 2026-10-28, Nim 2.3.1 sends 26 of 144 reference calls through a filled temporary, and Nim
2.4.0 sends none.

Two sessions of five alternating runs on `linux amd64, 4 cores` on 2026-10-03 time the 2D
references, one with the fill and one bound first. With the fill, those 26 rows at rga3d and 4
at cga4d take 12.1 to 15.5 ns. Bound first, they take 0.8 to 5.0 ns. Within each session,
library over reference for `complement_left_line` reads ×0.20 with the fill and ×2.98 bound
first. The other reference rows move ×0.42 to ×1.70 between the sessions.

Neither session is committed, and both ran under Nim 2.3.1. Bound first or not, the C at rga4d and
cga5d is the same byte for byte. Suite `Internal: Inspector` holds the loop to no temporary filled
with zeros.

`bench` runs `ROUNDS` rounds over `OBJECTS` objects, and reports the median and minimum
nanoseconds for each object: the runtime measurements. The allocation gauge is live only
under `-d:nimAllocStats`. The bench refuses to report allocation counts unless a positive
control raised the counter first. A zero then means zero, and never an inert instrument
(Article VII.4). The plain build reports the gauge as off, and that is the measurement taken
once compiled out.

**The bench runs five times, and each time is the median of those runs.** `bench` runs the
plain binary of each algebra in turn, algebra after algebra, `RUNS_BENCH = 5` times. So drift
of the machine lands on every algebra alike. For each implementation the runtime baseline
keeps the median of each run as `ns_runs`, in run order. `ns_median` is the median of those,
and `ns_min` is the least minimum.

One run times both implementations, so the runs pair by index, and each run gives one time
ratio. The docket draws one tick for each of those ratios. Rejected: the spread of rounds inside
one run, because it misses drift between runs. That drift is the larger part on this machine.

**The runtime baselines are from 2027-01-01 at all four algebras**, five runs each on `linux
amd64, 4 cores`, a Xeon of family 6 model 167. They ran at the pin `681633c` under Nim 2.4.4, with
nothing else on the machine. Each algebra keeps the one of three takes of that day whose median
paired spread is smallest, as the Architect ruled on 2026-10-19 (D5).

The paired spread of a measurand is its greatest run ratio over its least. The ratio is the time of
the library over that of the reference, or of the dense form where no reference stands.

A take under another compiler times other C, and a take on another processor times other
hardware. These takes ran on one processor, under one compiler. Known limitations names each
evaluation that ran on another processor or under another compiler.

The bench of 2026-10-01, run at `3121342` on 2026-10-02 in turn with the baselines of that day,
gives the drift between days. At rga4d its library runs ×1.19 to
×1.22 of its own times of 2026-10-01. Its reference runs ×1.26 to ×1.27, and its dense forms ×1.00
to ×1.01. The bench of 2026-10-02 runs ×0.99 to ×1.01 of it in the same runs.

So the machine moves between days, and not by one factor for each implementation. Times
taken at different hours never compare, and ratios within one run do.

Within these baselines, the median measurand spreads ×1.004 to ×1.013 at each algebra. The widest
spreads ×1.97, as `norm_bulk_flat_line_flat` at cga5d does. Its library takes 1.93 to 1.96 ns in
four runs, and 3.95 in the fourth, which met the low clock. Its dense form takes 1.52 to 1.58 ns.

The other two takes of each algebra are not committed, and spread ×1.01 to ×1.31 at the median
measurand. So this figure moves between takes.

So one run's time ratio is weak evidence, and the ticks on the docket say how weak.

**`ns` stays in names as a unit symbol.** The root glossary takes every prefix of SI Table 7
under `## Standards`, so `ns_median` and `ns_library` keep it (V.6). A single
letter stays only where an equation or a small index scope gives it meaning (V.6). Examples
are `i` in a scan and `a + b` in the sum of counts.

Verified by `test_rga4d.nim` and the other stubs, suites `Internal: Measurements` and
`Internal: Allocation`. `summarise` runs on fixture rounds, and fixture runs combine to the median
of their medians, the least minimum, and each run's median in order. A short run of the timing
instrument reads the real clock, as Article IX.12 lets an instrument test do. It shows that the
clock was read, that each minimum sits at or under its median, and that results reach a non-zero
sink. No limit on time decides it. The positive control raises the counter, and then no measurand
allocates over a preallocated loop.

## Clock and place of a time

**The clock of a core follows the code that it runs.** A program by hand ran one loop at a time at
rga4d, on a Xeon of family 6 model 167, on 2027-01-01. In five of six runs, the transform of P13 ran
at 3.58 GHz in 99% of its rounds, and in 92% in the sixth. The transform of the library ran at 3.88
in 99%, and so did a sum. `∧` and `∨` ran at 3.58 there. `⟑` ran at 3.58 in 1% to 34% of its
rounds, so one code can meet both clocks.

That program read P13 without its shared sums (#1015D2). With them, its transform runs at 3.58 GHz
too, in the evaluation of the same day.

**A low clock outlasts the loop that lowered it.** `∨` lowers the clock 66 µs after it starts, as
the median of 200 trials. Then the clock stays low to the end of a window of 4.2 ms that starts with
the loop. So it stays low for 4.0 ms after a loop of 0.2 ms, and for 1.2 ms after one of 3 ms. Each
is the median of 60 trials.

In the bench, a function of 2 to 14 ns takes 0.2 to 0.7 ms over all its rounds. So several of them
fit into one window.

A change moves where the heavy loop ends, and the loops after it then read as changed. Six unchanged
functions in a row read ×1.07 to ×1.08 of pin for that cause ([the clock of the processor
(#2272)](https://github.com/mraxilus/delegations/issues/2272)). The likely cause of the low clock is
a limit on the power of the core. A limit for heavy vector code would look the same, and no guest of
a cloud host can read which. The host also moves the clock of whole runs, from 3.88 to 4.08 GHz.

Two rules keep both out of the time of a loop (`clock.nim`).

**The core rests before each measurand, until its clock is back** (`restClock`). It runs light code
until the clock stands within 2% of the clock of a rested core for 0.3 ms. It stops after 5 ms.

The library and P12, which moves no function, ran 41 times each at rga4d and at cga5d. Of 45 346
first readings of a loop, 0.5% were low, as an interrupt makes one. Of 211 functions at cga5d, 1 to
3 met the low clock in more than 5% of runs, in three sets. Without the rest, 27 did.

- The cost: a run of the bench takes 155 ms in place of 82 at rga4d, and 396 in place of 260 at
  cga5d. Each is the median of 11 runs.
- A few loops stand near the step, and meet both clocks. `contract_weight` at rga4d met the low
  clock in 25 and 21 of 41 runs, and `dot` of two spheres at cga5d in 31 and 31. Under P22,
  `contract_weight` met it in none of 41, with the same machine code. So the place of the code
  likely counts too.
- Rejected: a rest of 2 ms. After the transforms of P13, the clock was still low in 44 of 45 loops.
- Rejected: a rest of 8 ms. It clears the clock as well, and a run then takes 1.6 s at rga4d.

**Each time is given at one clock, 4 GHz.** `timeRounds` reads the clock before and after each
round, and multiplies the time of the round by it. A chain of 4 000 multiplies gives the clock,
since each one waits three cycles for the one before it. The higher of the two readings stands,
because an interrupt makes a reading low and never high. The time is then the cycles of the round at
4 GHz, where 1 ns is 4 cycles. Each runtime document keeps the clock of each measurand in each run,
as `clock_runs`.

**So a time here hides a clock that the code itself lowers.** The transform of P13 at rga4d takes
×0.23 of the cycles of pin, and ×0.25 of its wall time. An evaluation keeps both clocks of such a
function under `clocks_apart`, with the ratio in wall time. A page then says so beside the figures,
where most rows of the function did so, as those of the partner of P03 at cga4d.

- The cost: a page draws no row for a measurand that pin serves by several functions, and so it
  gives no note there. The transforms of P13 are such, and the text of P13 gives both ratios.

- Rejected: wall time as the figure that a page draws. It moves with the host, and a loop near the
  step meets either clock. In a program, the code around a light function sets its clock too.
- The docket compares the library with its reference and its dense form in cycles alone. In the
  baselines of 2027-01-01, 5 of 581 measurands ran at another clock than their reference, and none
  than its dense form. Each of the five takes ×3.8 to ×8.8 of the cycles of its reference. Its ratio
  in wall time stands 9% at most from that, so no gap changes sides.

**Most loops take the same cycles at every clock, and a few do not.** On that Xeon, 41 loops at
rga4d and cga5d met two clocks over 300 runs. In cycles, 31 of them moved by 2% or less between the
two, and in wall time 1 did. The worst is `wedge_anti_plane_line` of the typed reference, which
reads ×0.89 at the slower clock. Why it takes fewer cycles there is not known. So a division by the
clock removes most of its step, and not all.

- The cost: a time here is not wall time. It reads near it, since the host runs at 3.5 to 4.1 GHz.
- The cost: a round that waits for main memory takes fewer cycles at a slower clock, so its time
  here would read too short. The pools fit in the second cache, at 768 KiB at most at 5D.
- The cost: no test holds the three cycles of a multiply. Another count would scale each time alike.
- Rejected: the counter of cycles of the processor, since a cloud host gives its guests none.
- Rejected: the chain in assembly. It reads the same clock within 0.1%, and ties the bench to one
  kind of processor.
- `unitized` leaves the clock in, and its module says why.

**Each pool starts a page, and the results of a round start half a page on** (`Results` in
`pools.nim`). The results stand on the stack, whose place moves at each run, and the time of one
build moved with it. The expected cause is a false dependence, where a load waits for a store of
another page whose low 12 bits match. Intel gives its processors of model 167 a counter for it,
[`LD_BLOCKS_PARTIAL.ADDRESS_ALIAS`][alias]. It counts a load that "got blocked due to false
dependencies due to partial compare on address". No counter was read here, since a cloud host gives
its guests none.

The bench before had neither the clock, the rest nor this place. It ran 41 times in turns with the
bench here, on 2027-01-01, on that Xeon:

| | Before, rga4d | Now, rga4d | Before, cga5d | Now, cga5d |
|--|---:|---:|---:|---:|
| median spread of a function | ×1.055 | ×1.006 | ×1.062 | ×1.015 |
| functions that spread over 5% | 59 of 111 | 13 of 111 | 135 of 211 | 56 of 211 |
| one pair of runs within 2% | 75% | 90% | 74% | 86% |
| one run of the bench | 60 ms | 158 ms | 210 ms | 399 ms |

The spread is the 95th percentile of the 41 times over the 5th. The pair is the library at pin and
P12, which moves no function.

**More runs did not cure the bench before.** P22 changes the C of some loops at rga4d, and leaves
the machine code of others the same. Of 89 such loops, 20 still read past 2% over all 41 pairs, down
to ×0.92. Here, 2 of 91 do: `expand_bulk` at ×1.07, and `contract_weight` at ×1.05. Both builds of
`expand_bulk` ran at one clock, so the place of its code likely moves it.

Each rule gives a part of the gain from run to run. At rga4d, with the typed references, sets of 41
runs of that day count the loops of 182 that spread over 5%. Under no rule 69 to 89 do, with the
clock alone 47 and 59, and with the clock and the place 13 to 17.

- Rejected: results at the start of a page, as the pools. Then 25 to 34 of the 182 loops spread over
  5%.
- Rejected: results at a fixed place in a page, and pools where the linker puts them. It is as
  steady from run to run, at 12 to 17 loops. But the linker chooses the distance for each build. It
  put the pools 832 bytes into a page in one build of the bench, and 1 088 in another. At another
  distance, one loop reads up to ×1.10 of itself.
- Distances of 1 024 to 3 840 bytes serve alike, at 12 to 14 loops. Half a page is the farthest from
  a false match on either side, for a result and an operand of one width.
- Of the 13 loops that stay, 4 take other cycles at another clock, as above. What moves the other 9
  is not known.
- A pool off a cache line also puts a multivector across three lines and not two. So typed and dense
  operands would read different layouts.

Suite `Internal: Measurements` holds the start of each pool and of the results, the rest of the
core, and the clock of each round. Suite `Internal: Inspector` holds each timed loop to its rest and
to its two readings of the clock, and suite `Internal: Batches` holds the batches to theirs.

## Inspector and bytes moved

The inspector reads the C that the compiler emits for the `bench` entry: the static
measurements. It splits function definitions at their braces. It reads the name mangling of
the compiler back to symbols. ASCII operator characters become words such as `bar` and
`roof`, and other bytes become `X<hex>`. `_u<n>` numbers the overloads, and `__<module>`
names the module.

It keys every function by symbol and by parameter type stems. A stem drops the hash that the
compiler puts in the name of a type, since that hash follows the path of its module. So a set of
an enum reads as `set[Basis]`, and a key holds on every machine.

A measurand keys its reference by the call that its reference expression makes, with the stems
of its operands. A conversion of one call, as `Antiscalar(normWeightSquared(m))`, takes the key of
the call that it converts. A conversion to a distinct type emits no C function. Verified by
`test_cga5d.nim`: suite `Internal: Inspector` holds that the key of each typed reference names a
function that the static baseline counts.

The compiler gives every instance of `MultivectorOf` one name with a hash. So the inspector names
each instance after the type of its count, which it reads from the array of the field.
A field that carries an alignment opens with `NIM_ALIGN`, as the types of P04 and P05 do, and the
inspector skips that word. So an aligned type keeps its key, and its evaluation lists no function
twice.

**A typed motor reads as half of every basis.** The motor holds the half of the bases of even
antigrade in each algebra. So its count names the stem `MultivectorMotor`, and the model sizes that
stem as half of `Multivector`. A count names the first stem that holds it, so at rga2d the motor
reads as `MultivectorScalars`, which holds the same two bases. Elsewhere each type of half of the
bases reads as motor, as `MultivectorEven` and `MultivectorOdd` do, at the same bytes. So the stem
does not tell a motor from a flector part, or from any other type of half of the bases.

**The inspector keeps the functions of the library, of the reference and of the dense forms.** It
knows each one by the module in its C name. The compiler names an instance of a generic after the
module that instantiates it first. In the build of `bench`, the timed calls in `measurements`
instantiate each generic that no code of the library instantiates first. There it sits beside the
helpers of the bench. So the inspector also keeps a function of `measurements` whose symbol is the
head of a measurand.

A bench build at rga4d under P04, by hand on 2026-11-19, names seven generics after that module.
They are the sum, the difference and the negation of whole multivectors, and the four projections.
The evaluations `basis-set-forms.json`, `object-names.json` and `homogeneous-scalar.json` lose none
of them at rga4d and cga5d.

The cost is that a generic of the library whose symbol no measurand names still drops from the
list. So does a generic that another module of the bench instantiates first. A function of
`measurements` that took the symbol of a head would join it. A law of the suite holds that no
helper of the bench does so at the pin.

- Rejected: every function of `measurements`. Its helpers, such as `fold` and `isAnyNan`, would
  then join the comparison of each evaluation as functions that move.

The inspector then counts what the C spells:

- multiplies, adds, subtractions and divides;
- `nimZeroMem` calls wider than a word, the bytes of every such call, intermediates and whole-object
  copies;
- `nimErr_` branches, call sites, allocation calls and lines.

A term inside a loop counts once for each trip, where the bound of the loop is a literal.
`for b in Basis` emits `res <= ((NI) 15)`, and `0 ..< 16` emits `i < ((NI) 16)`; the start of
the counter is read from its last assignment. Nested loops multiply. A bound that names a
variable counts once, because its trips are not in the text. Callees fold at each call site,
once for each trip, because the library chains operators.

**The fold of callees reads each pair of caller and callee once for each level of calls**
(`countsFolded`). A count of calls stands beside each pair, so a callee that a loop calls 256 times
is one read. Rejected: a walk of each callee again for each call. The cache of `rga4d` holds
10,062,431 calls between 3,617 pairs. The walk took 20 s over it, and the fold takes 0.03 s, in
release builds on `linux amd64, 4 cores` on 2026-12-28.

Verified by `test_rga4d.nim` and the other stubs, which hold the fold to that walk on random graphs
of calls, half of them with a cycle. By hand, both gave the same counts for each function of the
four algebras. Cost: a cycle that calls many times each way outgrows `int`, and stops `inspect`.

Functions that share stems are numbered by overload index: `{}` over grade and antigrade, and
`[]` beside its `var` twin. The compiler assigns that index in declaration order, so the keys
hold whatever order the C emits them in. Emission order moves when a module is renamed, so a
key by position would swap.

**A zero fill counts the bytes of the type that it names.** The C gives `sizeof` a type, and defines
that type before it uses it, as `typedef NU16 <set>;` or `struct <object> {`. So the inspector sizes
each type from that definition, and writes its bytes into the text of the function. A fill of a set
of bases takes 2 bytes at rga4d, and is one store of zero. So a fill of 8 bytes or less adds its
bytes, and counts as no fill of an object. The model refuses a fill whose type no definition sizes.

- The cost is a reader of C definitions of some 60 lines.
- Rejected: the bytes of the result for each fill. `+` at rga4d then read 128 bytes for 2, and `|∙`
  read 32 for 144, since it fills a whole multivector beside its result.
- A copy still counts the bytes of the result of the function whose total holds it. No function of
  the library copies at pin, so this misleads no count there.

The model turns counts and type sizes into bytes read, written, zeroed, copied and materialised for
each call. Their sum is the bytes moved. It counts the bytes that the code names, and is not a
measurement of cache traffic (Article VIII.1). The report writes them under the key `movement`,
since each committed baseline holds that key.

On the pinned commit an error-flag branch follows every call of a Nim procedure under goto
exceptions. `{.raises: [].}` on the callee does not remove it, and only `--panics:on` does, which is
unmeasured at the pin. The library does not stand behind `--panics:on`, as the Architect ruled. So
counts are taken with the flags that the documents name, `-d:release`, which is
what a user of the library gets by default.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Inspector`. It covers:

- a demangling table with overload indices;
- each kind of module, against a head of the catalogue and a helper of the bench, through
  `keyedCatalogue`, which the entry calls;
- the law that no helper of the timed calls takes the symbol of a head, save the library's
  generic at the typed motor;
- each transform, which reads its motor at its type exactly where the library takes that type;
- the stem of a typed operand, which is the motor's alone;
- a fixture C source with known counts;
- an instance named by its count, with an aligned field and without, and by the first of two
  stems of one count;
- loops of literal, nested and variable bound;
- divisions inside a loop and inside a callee, and callee folding;
- a fill of a set, of an object with padding, in a loop, and of a type that no definition sizes;
- bytes moved from stems, and the size of the typed motor;
- the nimcache of the test binary itself, which holds every catalogued symbol at its arity.

## Baseline and guard

`baseline/static_<algebra>.json` records the static measurements, and
`baseline/runtime_<algebra>.json` records the runtime ones. `baseline/machine_<algebra>.json`
records the machine measurements, as the next section says. All are schema 1, with a header
that names algebra, compiler commit, library commit, flags, machine and date.

**The machine names its processor**, as the Architect ruled on 2026-11-15. It gives the system,
the architecture and the count of cores. Then it gives the model name, family and model of the
first block of `/proc/cpuinfo` that names one. Two processors stand under one machine name in the
baselines and the stamps of the evaluations: `Intel(R) Xeon(R) Processor @ 2.10GHz, family 6 model
207` and `Intel(R) Xeon(R) Processor @ 2.30GHz, family 6 model 173`. The header of each file names
its own, and `grep -h '"machine"' baseline/*.json` prints the machine of each baseline. Neither
model name names a generation of processor, so the family and model tell the generations apart.

A host that describes no processor, as macOS or Windows, writes `processor unrecorded`. Each verb
that times or counts takes the machine from `machineNow` of `report.nim`, and `sweep` takes the
stamp of `bench`. `restamp` moves a stamp to a new pin, and keeps the machine of the run that
timed it.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Measurements`. It reads a
fixture of two blocks, where the second names another model. It also reads an empty text, and a
block that names no model.

`guard` compares a fresh inspection against the baseline. Any gated count or bytes moved that
grew is a finding, rendered as `path:0: message; got value`. Any shrink is a notice. A document
of another algebra, compiler or set of flags is refused rather than compared.

Date and machine are ignored, because static measurements owe them nothing. `drive` is the
verb that koch and CI run: inspect every algebra, guard, and hold the committed `gaps.md` and
docket to regeneration. It is deterministic because it times nothing.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Guard`. Equal documents pass
silently. One grown count is one finding, which names function, metric and both values. A shrink is
an improvement only, and bytes moved are gated. A function absent in either document is a finding,
and another build or schema is refused. A lower bound that moves either way, or that is absent now,
is a finding.

## Machine measurements

`inspect` also counts the work of the machine for each measurand, as Article VII.10 asks. The
entry `machine` puts the library expression of each measurand in a wrapper of its own. It calls
each wrapper once, on pools of two objects that seed 0 fills. So a binary measurand reads two
objects, and never one object twice.

Each wrapper is `noinit`, and carries the gcc attributes `noinline` and `noipa`. So the driver
cannot inline, clone, fold or drop a call, and the wrapper knows nothing of its operands (VII.9).
The library inlines its operators into each caller, so a count of the bench names no operator.
The count of a wrapper does.

Every wrapper shares one C file. gcc inlines a function that the file calls once, and it stops
inlining and cloning where the file has grown past its limit. Either makes the count of one
wrapper move with the others. So `inspect` builds the entry with
`-fno-inline-functions-called-once`, and sets `large-unit-insns` and `ipa-cp-unit-growth` past
any file. Then what gcc inlines into a wrapper depends on that wrapper alone.

Each wrapper has a copy, later in the same C file, which the driver calls on the same operands
after every wrapper. `guard` makes a finding of a wrapper whose copy reads other counts. That
finding holds the flags: under Nim 2.3.1 without them, one copy reads apart at rga4d and one at
cga5d.

- Rejected: a twin of the same C over other operands, such as `wedge` beside `wedge_point_point`.
  `⊛` branches on the kind of its operand, so `partner` and `partner_dipole` read apart with no
  coupling.

Valgrind's `lackey` traces the binary, under `--vex-guest-chase=no`. It lists each instruction
executed, and each access to memory with its bytes. The trace names no function. So `machine` writes
the runtime entry of each wrapper and of the driver, and `nm -S` gives the extent of the driver.

Without that flag, valgrind translates code past a test before it knows the result, and `lackey`
lists instructions that never ran. At cga4d it lists 881 974 instructions without the flag, and 877
156 with it. No wrapper holds one of them. Each count of the 581 measurands at the pin reads the
same with the flag, on 2026-12-25, as without it, on 2026-12-24. Verified by `inspect`, on each day
by hand.

The work of a wrapper opens at its entry, and closes at the first instruction back in the
driver. It holds the return and each function that the wrapper calls, but not the call itself.
That is the inclusive cost of callgrind.

`baseline/machine_<algebra>.json` records three counts and two flags for each measurand:

- the instructions executed, where each trip of a `rep` instruction is one;
- the bytes read and the bytes written, where an access that reads and writes the same bytes
  counts in both;
- whether any instruction ran outside the text of the binary, in a shared object;
- whether the copy of the wrapper read other counts.

The header names the Nim commit, the flags, the C compiler with its version, and the tracer
(VII.11). `guard` refuses a baseline whose header names another build. A grown count is a
finding, and a shrink is a notice. Each message names the static count of the library function
of the measurand beside it, because that count names the line of C (VII.10). A measurand that
composes several calls names no library function, and its message says so.

**The band of each count is zero, and this is its cause (VII.12).** Valgrind 3.22 ran the four
algebras under Nim 2.3.1 on `linux amd64, 4 cores` on 2026-10-21, at 451 measurands:

- Two runs of one binary gave the same counts for each measurand.
- A run with `GLIBC_TUNABLES=glibc.cpu.hwcaps=-AVX2,-AVX512F,-ERMS,-AVX_Fast_Unaligned_Load,-FMA`
  gave the same counts. Under it the C library reads the processor of valgrind as x86-64-v2,
  and not v3, and the trace outside the wrappers changed.
- Seeds 1 and 7 gave the counts of seed 0 for each measurand. So the values of the operands
  move no branch.
- No wrapper reaches a shared object. So no counted code runs code that the processor selects.
- Two builds that each hold every other wrapper gave the counts of the whole build. So did the
  build with a copy of each wrapper, which doubles the C file. Without the three flags of gcc, 5
  counts of 111 moved at rga4d, and 10 of 135 at cga5d. Then `wedge` and
  `wedge_round_point_dipole` at cga5d, of the same C, read 871 and 774 instructions.

**The gate pins a fault that grows a count, and the record holds its reading beside unchanged
code** (`CONTRIBUTOR.md`, Tests are paramount). The fault is `+` of the library without `inline`.
Its C body stays the same, so no static count moves. Under Nim 2.4.4 only the instructions of
`add` grow, by 2 at each algebra, and its bytes stay. In each cell below, the first figure is the
slowest and the typical reading of unchanged code, which are equal. The second figure is the
reading of the fault:

| Algebra | Instructions | Bytes read | Bytes written |
| --- | --- | --- | --- |
| rga3d | 25, fault 27 | 136, fault 136 | 64, fault 64 |
| rga4d | 42, fault 44 | 264, fault 264 | 128, fault 128 |
| cga4d | 42, fault 44 | 264, fault 264 | 128, fault 128 |
| cga5d | 72, fault 74 | 520, fault 520 | 256, fault 256 |

The readings of unchanged code are 20 runs of `inspect` and `guard` under Nim 2.4.0 on `linux
amd64, 4 cores`, on 2026-10-28 and 2026-10-29. In each run, each count of each measurand equalled
its baseline. `guard` gave no finding and no notice in any run. Under Nim 2.4.4, a run on 2026-12-24
and one on 2026-12-25, on two processors, gave those same counts at the pin. The fault was read on
2026-12-25, on a copy of the library at the pin, with `inline` taken from `+` in
`pga/multivectors.nim`.

The runner of CI read the same under Nim 2.4.0. Run 1501 of `check`, on 2026-10-29, gave no finding
and no notice, under the same gcc package. Under Nim 2.3.1, runs 1296, 1298, 1306 and 1340, on
2026-10-21 and 2026-10-22, gave no finding either. So the spread of unchanged code is zero, and the
fault reads beyond it at the instructions of `add`.

A wrapper that reaches a shared object is a finding. Its band would need readings of the
runner and of a delegate, and no record holds them.

- Cost: the counted build is not the build that ships. A shipped caller inlines the operator,
  and the driver calls the wrapper. The flags lift limits that gcc keeps for a shipped build. So
  the counts are evidence for this build alone (VII.11).
- Cost: the wrapper returns its expression as `result`, so the count holds what that call site
  pays. Under Nim 2.4.0 the operator writes straight into that result, with no temporary. Nim
  builds C with `-fno-strict-aliasing`, so gcc must take that result as a possible overlap of the
  operand. Then a map that writes one element before it reads the next gets no vector
  instruction, as `reverse` at rga4d shows in 45 instructions. The temporary of Nim 2.3.1 lets gcc
  vectorise it in 27, as does `restrict` on both pointers of its C body. Read with gcc 13.3.0 on
  2026-10-28.
- Cost: the counts are for one pair of operands. A path that another operand takes is not
  counted, such as `sqrt` of a negative number, which calls the C library.
- Cost: the C compiler joins the build. A runner image with another gcc package fails `drive`
  until `baseline` is taken again on it.
- Cost: `drive` needs valgrind, and runs the machine build of each algebra under it, about one
  second each.
- Bytes allocated are not counted. Suite `Internal: Allocation` holds that no measurand
  allocates in any implementation.
- Rejected: callgrind, which the table on #665 used. It counts each access, and not its bytes,
  so a load of 16 bytes counts as one, as a load of 8 bytes does.
- Rejected: counts of the bench, since each loop inlines its operator, and no count names it.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Machine`. A fixture trace
holds two wrappers, a callee, a `rep` instruction and a shared object. A trace that ends inside a
wrapper, or that misses one, is refused. The gate refuses another compiler, and reports growth,
shrink, a shared object, a copy that reads apart and an absent measurand. The C of the test
binary declares each wrapper and each copy behind `noipa`, at its own entry, copies after
wrappers.

## Figures of tallier

`batches` times and counts every measurand through tallier, the profiler of this repository. It
holds each figure to the same figure of this project. So a reader knows where one instrument can
stand for the other. The verb takes about 2 minutes, and never runs in CI.

A batch runs `ROUNDS` rounds over the pool of one measurand, as `bench` does, and bears the name of
that measurand. `inspect` of `tallier/inspections` reads the machine build under the flags of
`countMachine`, and adds debug data, which moves no count. This is the result on
`linux amd64, 4 cores` on 2027-01-01, at the 581 measurands of the four algebras:

| Figure of tallier | Figure of this project | Result |
| --- | --- | --- |
| time of a batch | `ns_median` of `bench` | median ratio ×0.97 to ×1.00 at each algebra |
| blocks of memory | `allocations` of `bench` | 0 in both, at every measurand |
| copies and fills | wrapper that reaches a shared object | 0, and no wrapper does |
| instructions, bytes read, bytes written | machine baseline | equal, at every wrapper |

The times come from 5 runs of 21 batches, in turns with `bench`, on one Xeon of family 6 model 167.
Each one is the least median of the five, and a second take of five gave medians in the same range.
The counts come from one run. The two readers of the last row share the tracer, the compiler and the
flags. So a fault of `lackey` would show in neither.

**The counters of a batch see no fill that gcc writes in place.** They count calls of the C library.
The C of 180 of the 581 measurands spells a zero fill of more than 8 bytes, and tallier counts 0
fills at each one. Its coverage says so, as `Least` with the gap `Compiler`.

**One ratio stands outside ×1.25 in each take: `norm` at cga4d, at ×5.69 and ×5.80.** gcc keeps such
a fill in its round, and drops it from the loop of `bench`. Tallier still counts 0 fills. Its
inspector showed the cause on 2026-12-25: 17 408 of the 44 075 instructions of the round were one
`rep stos`.

`norm` at rga4d stands at the limit, at ×1.24 and ×1.26, since gcc vectorises its loop in `bench`
alone. The container of round points at cga5d read ×0.80 in the second take alone, which is most
likely load.

Which calls gcc keeps in place moves with the code beside a round. On 2026-12-25 it called `∨` in
two rounds at cga4d that then took ×1.31 and ×1.32, and they stand inside the limit now. So
`batches` prints each such ratio, and no ratio is a finding.

**A ratio stands only where one host timed both.** The baselines of `bench` name the system, the
cores and the processor of their host, so two hosts of one model pass as one. On any other host,
`batches` prints both names and no ratio. Its counts still hold there, and read 0 findings. Between
the Xeons of model 207 and 167, the median at cga4d is ×1.33, and 401 to 406 of 581 ratios stand
outside ×1.25.

Four rules hold the program to a right figure. Each one gives what breaking it costs, at rga4d on
2026-12-25, on a Xeon of family 6 model 167:

- **One routine alone calls each expression.** With a second caller, gcc kept `projectOrthogonal`
  out of both, and its round took 37.6 ns for each object in place of 23.6 ns.
- **The batch calls one routine, and chooses no operand.** In a routine that held two batches of
  each of six operations, each batch chose its operands. gcc judged those loops cold, and divided
  twice for each call. Then `∧` read 25.5 ns, against 18.1 ns with each operation in a routine of
  its own. The likely cause (85%) is the check that Nim writes after each index and each sum. The
  program on #1788, with six such batches in one routine, held six divisions, and none with
  `--panics:on`.
- **The loop over the pool stands inside the routine.** A wrapper that takes one pair of operands
  reads 18.1 ns for `∧`, and the round reads 15.4 ns. The result of a wrapper can overlap an
  operand, so gcc reads operands again after a write. It reads 1304 bytes for each call, and the
  round reads 584 bytes for each object.
- **Each batch bears the name of its measurand, and its figure is read before the next one runs.**
  Tallier keeps the newest 64 batches of any name, which are those of three measurands. Its `median`
  takes them all where no name is given. Then `^` reads 18.0 ns, which is the time of `∧`, in place
  of 6.3 ns.

Choices, each with its cost:

- Rejected: tallier in place of the loop of `bench`. It changes the C of each timed record, so each
  one would be timed again. It also counts no share of NaN.
- Cost: `batches.nim` holds a second copy of that loop, and each file names the other.
- Rejected: a verdict on time, since the code around a loop and the load of the host move it.
- Rejected: the median of the five runs. A burst of load that covers three of them raises it. One
  such take put 64 of the 211 ratios at cga5d outside ×1.25. The least one leaves out a burst that
  spares one run. A burst over all five stays in it, as two ratios of another take showed, at ×1.38
  and ×1.46. A ratio that no other take repeats is most likely load.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Batches`. The results of each
round sum to those of its twin in `bench`, bit for bit. Each measurand runs as one batch of the
pinned tallier, whose counters first prove that they move. A figure takes its own batches alone, in
turns with busier ones, and with quiet ones that outnumber it. A count that tallier could not take
is no zero, and times of two hosts give no ratio.

A count of the inspector that differs either way is a finding. So is a copy, a fill or a block where
this project reads none, and a block that `bench` reads and tallier misses. A document of another
build is refused by name.

The counts above are verified by `nim r tools/build.nim batches`, by hand. The times above are too,
on the host that timed the baselines of `bench`. Elsewhere, build `bench.nim` and `batches.nim` with
`-d:release` and the defines of one algebra. Then run both five times in turns, and divide the least
of each.

## Lower bounds

**Each operation carries two lower bounds, and the library stands above both.** The
multivector lower bound is what the algebra demands of any implementation over a dense
multivector. The type optimised lower bound is what the typed reference spends, and it needs
a representation that a dense multivector cannot reach. The distance between them says how
much of the gap is the representation, and how much is the quality of what the generator
emits.

The two differ in kind, and the record keeps that difference (Article VIII.1). The
multivector lower bound is **derived** from the axioms, so it is a bound in the strict
sense: nothing can spend less. The type optimised lower bound is **measured**, so it is the
best known rather than the provably least. Work that reaches the first changes no type, and
work that reaches the second changes every one.

`src/pga_benchmark/bound.nim` derives the first, and reads nothing from the library
(Article II.8). Blades are bitmasks over dimensions. A rigid algebra degenerates its last
vector, so its metric is singular and a blade carrying that vector has no image. A conformal
algebra pairs its last two vectors off diagonal, so its metric is invertible and every blade
has an image.

Each operation carries a shape, and the shape carries the rule. An exterior product spends
three raised to the dimensions, because each dimension stands in one of three states for a
pair of blades. A geometric product loses one of four states for each null dimension. A
bilinear form landing in one coefficient spends one term for each blade that carries an image.

A norm of one part spends one term for each blade of that part. That is half the blades under
the rigid metric, and a quarter under the conformal metric, since the four parts are of one size.
A unitize spends the norm of one part, then one term for each coefficient. The radius norm squares
the whole antidot, so it spends what a bilinear form spends. Under the rigid metric a part holds the
blades that carry an image, so each norm counts as the bilinear form did.

A product against the dual of its second operand spends what the grade of that operand
allows. A permutation and a product against a one-component constant spend nothing. The
carrier, the cocarrier and the attitude each take that last form, and so spend nothing.

A support, an antisupport, a centre and a container each apply maps to the operand and then
take one product. A map is a signed read, so the product against the mapped operand is one
table, and the cells of that table are the bound. The supports count 54 at four dimensions,
and the centre and the container count 162 at five. Those counts rest on the same assumption
as the primitives, that no coefficient shares a subexpression with another.

The library composes some other operations from several operators. A norm reads two coefficients.
The four projections take a dual product and then a full product.

The partner is cubic in its operand, so it stays a chain of two folded tables. Those are the
container of a dual, then an antiwedge against the carrier. One table of three operands loses
the reuse of each product of a pair, so on a whole operand it spends more. At five dimensions it
spends 554 to 749 multiplies against the 324 of the chain, by a probe that P03 records under Costs
(#921D56 c).

Such an operation carries a chain of shapes, and its bound sums what each step demands. A
step that carries no rule adds nothing to that sum.

A chain bound is an estimate of that chain, and never a proved minimum. A special routine
can share work between steps, or reach the same answer by a shorter route, so the true
minimum sits below it. `gaps.md` names the steps in the shape column, so every chain bound
reads as one. Every other bound in those tables follows from the axioms alone.

Under a rigid metric a dual product thins out by grade. One dual drops the blade that carries
the null vector, and the other keeps only that blade. Under a conformal metric each dual is a
signed permutation of every blade. A product against it then keeps every cell of the wedge,
243 at five dimensions. The tables the library emits carry that count, and the bound follows.

The bound spends no zero fill, no intermediate, no error check and no allocation, because a
dense operation needs none of them to be correct. It moves its operands read once plus its
result written once. `gaps.md` carries one row for each operation of each algebra, since the
bound rests on the operation and never on the operand kinds.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Lower bound`. At four dimensions
with a rigid metric the derived counts reproduce 81 for the exterior product and 192 for the
geometric product. They reproduce 8 for the bilinear form, and 54 and 27 for the contractions. They
reproduce 27 and 54 for the expansions, 16 for a scale and 24 for a unitize.

The conformal metric is held to 1024 and to 32, and to 243 for each of the four dual
products. A chain of an expansion and an exterior product is held to their sum, 486 at five
dimensions. At five dimensions a norm of one part is held to 8, the radius norm to 32 and a
unitize to 40.

The supports are held to 54 at four dimensions, and the centre and the container to 162 at
five. The partner chain is held to 324, and to its mark as an estimate.
Suite `Internal: Inspector` holds the soundness law. No lower bound outruns what the library
spends on the same operation. That law reads the build's own nimcache, and every measurand
with a derived bound meets its library function there. It reads at least `FLOOR_ROWS_BOUND`
measurands: 107 at rga4d, 130 at cga5d, 39 at rga3d and 46 at cga4d.

**What the bound finds at the pin.** Every primitive product spends what the algebra demands,
and the operations built on top of them do not. At four dimensions the library stands at the bound
on multiplies for 101 of the 107 operations that carry one. The two supports are what stand
above it, at 162 against 54. At five dimensions it stands at the bound for 110 of the 130
that carry one. The cocarrier, the centre, the container and the partner stand above it.

The attitude and the carrier are generated from a Cayley table, so each spends no multiply,
as the algebra demands. The centre spends 486 against 162, the container 243 against 162,
and the partner 518 against 324. The cocarrier wedges against a constant that carries
one unit component. So it spends 243 multiplies where the algebra demands none.

On bytes moved the library stands at the bound for 55 of 107 operations at four dimensions,
and for 81 of 130 at five. Those are the operations that one generated function serves,
since that function writes every coefficient and fills nothing. A chain fills its
intermediates, and stands above the bound.

At four dimensions the exterior product spends the bound's 81 multiplies and moves the
bound's 384 bytes. The bulk norm spends the bound's 8 multiplies, and moves 640 bytes
against the bound's 136.

At four dimensions 65 operations carry a library function, a bound and a reference. Over
those, reaching the bound closes 54 per cent of the byte distance to the reference. It
closes 24 per cent of the multiply distance. At five dimensions 84 operations carry all
three, and reaching the bound closes 82 per cent and 39 per cent. Without the chains, the
byte shares are 51 and 47 per cent. Those shares rest on one population, so
the figures compare.

Cost: the multivector lower bound is derived, and never measured (Article VIII.1). It bounds
arithmetic and bytes moved, and never time. It assumes that no result coefficient shares a
subexpression with another, which holds for these products and would not hold where
factoring helps.

Cost: a chain bound sums the steps of the library's own definition, so it is an estimate
rather than a proved minimum. The record marks every such bound, and `gaps.md` names the
steps.

## Dense form

**A general row is timed against its dense form**, as the Architect chose. A general row has
no reference, so nothing measured stood for what a dense multivector could spend. The dense
form is that measure. It assigns each coefficient once as the sum of its terms, with no fill, no
intermediate multivector and no call.

`dense.nim` generates one dense form for each general measurand at build time. It evaluates
the operation symbolically over the library's own Cayley tables. Each coefficient is a polynomial
over the components of the operands. A sign map composes for free, a product multiplies
polynomials, and like terms combine. An operand that is already a product binds scalar
temporaries first, so a chain spends the sum of its steps.

An operand that is only a map of another folds into the product. So the support, the
antisupport, the centre and the container each spend one folded table. The partner carries
the sign of the grade of its operand, as the library's does. Its scan of the grade is
unrolled at build time, since a loop over `Basis` guards its counter against overflow even
in a release build.

**What the dense forms spend.** At rga4d and cga5d every dense form that one rule covers
spends exactly the multivector lower bound. The support and the antisupport spend 54 where
the library spends 162. The centre spends 162 where the library spends 486, and the partner
324 where the library spends 518. No dense form fills, copies, calls, checks or declares an
intermediate.

Two chains in each rigid algebra spend less than their bound. The central projection and the
orthogonal antiprojection spend 81 against 108 at rga4d, and 27 against 36 at rga3d. Their
first step leaves whole grades at zero, and the second step reads none of them. So a chain
bound is an estimate.

**What the library spends in time against them.** The runtime baselines time each dense form
beside the library, five alternating runs at four algebras. They ran on `linux amd64, 4 cores`, a
Xeon of family 6 model 167, on 2027-01-01. The median general measurand runs ×1.00 its dense form
at each algebra, since most library operators are already one generated table. The compound
operations are not. They run ×2.06 to ×6.03 their dense forms, from the antisupport at rga3d to the
cocarrier at cga5d.

The grade selection runs ×1.26 to ×3.33, and the antigrade selection ×1.67 to ×4.52. The norms run
×0.97 to ×1.12. Sum, difference and negation run ×0.86 to ×1.00, and the unitizes and
normalizations ×0.61 to ×0.95. So a dense form is a measure, and never a lower bound on time.

Rejected: a dense form written by hand for each operation. There are 40 to 47 operations at
each of four algebras, and forms by hand would drift from the library as it moves. The
tables are the library's, so a dense form shares any sign that the library gets wrong. The
chapter suites hold the library to the reference, and the suite below holds the dense form to
the library.

Verified by `test_rga4d.nim` and the other stubs, suites `Internal: Dense forms` and
`Internal: Inspector`, at all four algebras. Every dense form equals the library on the seeded
pools, NaN included. The inspector holds each dense form at the multivector lower bound, or at or
below it for a chain. It also holds each one free of fill, intermediate, copy, call and check.

## Gap list

One gap for each measurand of each algebra. A gap is over where the library exceeds its
reference on multiplies, divides or bytes moved. It is over where it spends any zero fill,
intermediate, error check or allocation, or returns any NaN. Time is over beyond a tolerance
of `TOLERANCE = 1.25` times the reference median, because medians on a shared machine move by
tens of percent between runs. A gap with no reference is decided on the absolute targets
alone.

Every key `<algebra>/<measurand>` is given a number by the docket on first sight, and keeps
it. The docket never reuses a number. It is a docket rather than a ledger, because the
glossary of the repository uses ledger for the daily read of GitHub.

Causes sit above the gaps. Each cause is decided by a rule over the documents, and carries
its evidence and the condition that closes it. The list then closes by measurement, and never
by an edit. The renderer refuses any line beyond 100 runes, because the product is committed
and form-checked.

**The cause on inlining counts the operators that a measurand times.** A light operator spends
no multiply, add or subtract, so an inline body removes a call and adds no arithmetic to the
caller. D06 counts such an operator only where a measurand names it as its library function. A
printer such as `$(Basis)` spends no arithmetic either, and no measurand names it.

- Cost: a light operator that a timed function reaches only through a call of its own goes
  uncounted. The static baseline names the top function of each measurand, and no callee.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Gaps`. It covers the gap verdicts
on fixture documents, an unmeasured gap, and docket stability across a reorder and a new key. It
also covers the verdict and evidence of every cause, the rendered width, and rune-counted wrap.
For D06 it holds a printer that no measurand times, and a light operator that one measurand times.

## Driver

`tools/build.nim` dispatches every verb from `case paramStr(1)`, so koch reads the verbs itself.
The header table of the driver says what each verb does. `sweep` compiles the bench at two to six
dimensions, rigid metric, and prints the medians of the general measurands. It runs each dimension
in turn, five times, as `bench` runs the algebras, and keeps the median of the run medians. It
never runs in CI. It records the medians in `baseline/sweep.json`, stamped as `bench` stamps its
own, and `drive` holds that stamp to the pin.

Rejected: one run of each dimension. The drift of the host then lands on one dimension alone. Two
such sweeps on 2026-10-04 differ by ×1.05 at the median cell, and three sweeps of five runs differ
by ×1.002 to ×1.004 there. Cost: four runs more add about 4 s to a sweep of about 80 s.

`unitized` times six point operations of Lengyel's code, each in the homogeneous form and in the
unitized form that skips each product with w. It takes three layouts: four floats, his three, and
three padded to four, so the saved arithmetic shows apart from the smaller layout. It takes 1024
points in cache and 1 048 576 streamed from memory. Each operation runs behind a call that the
optimiser does not inline, and writes its result in place, as return value optimisation of C++
does.

A null pair times the homogeneous form against itself. The verb takes each pair twice, as
Article VII.9 asks, and records both takes in `baseline/unitized.json`. It never runs in CI.

Rejected: a result returned by value. It passes through a temporary, and its copy reloads the
stores that the callee just made. On `linux amd64, 4 cores` on 2026-10-10, that stall put the
unitized join of two points at ×4.4 in one build and ×1.0 in another. So it timed layout, and not
arithmetic.

Each timed call reads its operands in place. Operands and results lie in two objects, so Nim sees
no alias between them. In one object, Nim copied each operand to a temporary before the call. The
vectorised join then read 16 bytes across two stores of that copy, which no store forwards. On
`linux amd64, 4 cores` on 2026-10-10, that put the unitized join of two points at ×2.2.

The program imports no library code, so its record carries no library commit, and `drive` holds
no stamp of it. Cost: the verb takes 55 s on `linux amd64, 4 cores` on 2026-10-10, and its pools
hold 400 MB.

Verified by `test_rga4d.nim`, suite `Internal: Unitized`. Where the weight is one, each unitized
form equals its homogeneous form, in both layouts. Each row of `baseline/unitized.json` saves the
multiplies that the C of its two forms differs by. Each timed call hands the element of its pool to
the form, and no temporary.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Guard`. A grown total is one
finding. With the fixture path of the suite, it renders so:

```text
baseline/rga4d.json:0: Total `multiplies` of `∧(Multivector,Multivector)` grew; got `90`,
baseline `81`.
```

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Driver`: the dispatch, the usage
string and the header table name the same verbs.

`system` prints the packages of `SYSTEM`, and each one carries its reason there. Git reads the
library head, and `curl` and `coreutils` serve `koch fetch-assets`, which fetches and checks the
font faces. `binutils` gives `show` its `objdump`. `nodejs` runs the type checker of `types` and the
render harness of `drive`. `libbrotli1` serves `koch drive`, which reads the `woff2` of Commit Mono
through it. Suite `Internal: Driver` holds that package to the `woff2` font face that pages ship.

**The driver dispatches, and imports the standard library alone.** `koch check-types` runs
`types` on the compiler of koch, and a type check compiles no project code (`CONTRIBUTOR.md`,
TypeScript and Node). So `tools/build.nim` runs `types` and `system` itself, and hands every other
verb to `tools/verbs.nim`. It runs that program through `nim r` on the compiler on `PATH`, which
koch sets to the pin. So project code compiles on the pin alone.

Before `drive`, the dispatcher type-checks and emits the harness and readies the browser, so
project code compiles once. `nim r` exits 1 for any program that fails, so the dispatcher checks
usage before it hands a verb on. Rejected: one driver that imports project modules, which
`check-types` then compiles on the compiler of koch. On Nim 2.2.12 that driver compiled 22 modules
under `src/`, and the dispatcher compiles none, by `--processing:filenames` on 2026-10-04. Cost: a
second program, which compiles again whenever its sources change.

That program builds with no stack trace (`FLAGS_VERBS`). `pages` then ran in 6.1 s in place of
9.6 s, and the build took 6 s either way (`linux amd64, 4 cores`, 2026-12-28). Rejected: a release
build. It ran `pages` in 3.0 s, but its own build took 23 s, so a delegate waits longer after each
change. Cost: a verb that raises names no line. `nim r tools/verbs.nim <verb>` then names it.

Suite `Internal: Driver` of `test_rga4d.nim` holds the imports of the dispatcher to `std/`. It
also holds each verb that the dispatcher hands on to one that `tools/verbs.nim` answers.

**A file that somebody keeps is whole, or its write raises.** `writeKept` in `files.nim` writes each
file that a verb records in git, and each page of `build/hosted/`, which goes up. It calls `fclose`
of C and reads the answer, which `writeFile` drops (`STYLE.md` §7). A full disk could otherwise cut
up to 4,095 bytes from the end of a file, and no error said so.

- Rejected: `flushFile` under `-d:nimPreviewCheckedFlush`. In `nim.cfg`, that flag renames symbols
  in the script of the Progress page, so the page goes up again for nothing. Elsewhere, each program
  that calls the routine needs a file of flags of its own.
- Rejected: the saves of `glazier`, which also keep the old file where a write fails. Git holds that
  file here, and `drive` builds each page again. So a dependency buys nothing more.
- `inspect` writes its two documents of each algebra so too, since `baseline` copies them into git
  and parses neither. Each other file of `build/` takes plain `writeFile`.

Verified by `test_rga4d.nim`, suite `Internal: Driver`. `/dev/full` takes no byte, and `writeKept`
raises there for texts of 1 byte to 100,000, and leaves no file open. On a system without that
device, the suite skips that half. The suite also names each plain write that the driver may hold.

**Each suite runs in a proc of its own.** The template `suite` of `std/unittest` writes each test
into the function that runs the module. Template `suiteInProc` in `tests/suites.nim` puts each
suite in a proc of its own. That function then holds 0.4 MB of C at rga4d, and the largest suite
about 1 MB.

Rejected: suites at module level. They put every test in one C function of 8.1 MB at rga4d. There
gcc spends 31 s on its file, and the count of its multiplies spends 51 s of the run, measured
2026-10-19.

On `linux amd64, 4 cores` on 2026-10-19, nothing else ran. There the tests of this project took
79 s in place of 221 s. The stub of rga4d took 21 s in place of 82 s, and cga5d 24 s in place of
49 s. The stub of cga4d took 19 s in place of 45 s, and rga3d 14 s in place of 32 s. Both layouts
ran the same tests, by name, at rga4d. A suite that reads no algebra still compiles once for each
of the four stubs.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Inspector`: the function that
runs the module holds under 2 MB of C. The law fails on suites at module level, where that
function holds 8 316 057 bytes.

## Costs of probes

**`tests/probes.nim` does once what somebody waits for here, so `koch check-costs` holds its cost**
(`curator/overseer/PROVENANCE.md`, Costs of probes). A delegate waits on verbs of the driver. A
reader waits on a key press in the search box of the docket, and on a tap on the library map.

| Probe | Who waits | What it does once |
| --- | --- | --- |
| `drawLayersBands` | `pages`, `drive` | draws proposals whose links cross in bands |
| `drawLayersColumns` | `pages`, `drive` | draws proposals whose links cross in columns |
| `renderProposal` | `pages`, `drive` | renders one proposal, with its evidence and one edit |
| `assemblePage` | `pages`, `drive` | puts a body and a font face in a shell, and digests the page |
| `readEmitted` | `inspect`, `drive` | counts emitted functions with what they call |
| `readTrace` | `inspect`, `drive` | reads the work of wrappers from a trace |
| `listGaps` | `gaps`, `drive` | writes the list of one algebra |
| `pressKey` | a reader | decides which rows of the docket show |
| `tapMap` | a reader | reads the lineage of a box, and picks the box that an arrow walks to |

`published` and `worded` run the steps of `pages` too.

- **The search for the order of cards is the largest part of `pages`,** 2.5 s of 6.2 s on
  2026-12-28 (Layers of proposals). It tries orders only where links cross. So each layout has a
  probe whose links cross there, and in columns the search must turn two layers at once.
- **A fold of callees that repeats its walk takes minutes of `inspect`** (Inspector and bytes
  moved). So the functions of `readEmitted` each call at two sites, and two of them call each other.
- **A probe fails where it finds other than its fixture holds.** Else a broken step would only look
  cheaper, and that is no finding.
- **Verified by hand, 2026-12-28.** Two runs gave the same counts, and so did two folders. Then each
  step got one fault, as a second read of one line, and each probe read higher. A search that never
  starts, a search over one layer alone and a filter that finds each row each failed their probe.
- **The verbs that time code have no probe,** which are `bench`, `sweep`, `unitized`, `batches` and
  `evaluate`. Their time is their setting of rounds and runs.
- Cost: each fixture is small. So a cost that grows with the real input alone moves no count, as one
  more line that the search of one gap tries (`COUNT_SEARCHED`).
- Cost: the time that a compiler, valgrind or the browser takes inside a verb has no probe. That is
  nearly all the time of `restamp` and `show`.
- `pressKey` and `tapMap` hold rules alone, since valgrind reads no browser. Counts of acts gives
  the same acts in the browser.

## Counts of acts

**`drive` holds each act of a reader to its counts in Chromium, on the three pages that have one.**
`tests/probes_docket.nim`, `tests/probes_progress.nim` and `tests/probes_proposals.nim` do each act,
and the guard of tallier counts it. `tests/costs_<page>.nim` holds the counts. The verb `acts`
compares them alone, and `recount` writes them again.

| Page | Probe | Act of a reader |
| --- | --- | --- |
| Performance | `openPage` | opens the page |
| | `pressKeyHiding`, `pressKeyShowing` | presses a key that hides rows, then one that shows them |
| | `orderRows` | picks another order |
| | `showTyped` | ticks the box of typed rows |
| | `chooseAlgebra` | picks another algebra, the slowest act of that page |
| Progress | `openPage` | opens the page |
| | `tapMap` | taps the box of the map with the most members in its lineage |
| | `walkHop` | walks one hop |
| | `clearMap` | presses the key that clears |
| Proposals | `pickCard`, `clearCard` | clicks each card of the layers, and clears it |

- **Each page is the one that ships.** So a new proposal moves the counts of a click, since each
  card more is one more to style. Its commit then holds the new counts, beside the digest of its
  page. Of 36 merges that changed Proposals from 2026-11-25 to 2026-12-31, 12 changed its content
  alone.
- Rejected: a page built from fixtures, as `tests/probes.nim` has. No proposal would then move a
  count. But a page that grows slower with its content would show nothing, and a reader waits on
  that too.
- **An act that costs less fails too.** Else counts that stand too high hide the next loss.
- **What no count shows:** a dear rule that matches nothing. The 124 rules under `body:has()` moved
  none (Costs of pages). A test holds those instead.
- Cost: `drive` compiles one more program, and starts three browsers beside its render. Alone on
  `linux amd64, 4 cores` on 2026-12-31, that took 2.4 s and 3.2 s.
- Cost: the counts hold for one Chromium, the one that Playwright 1.66.1 pins. So `acts` fails under
  another one that `PGA_CHROMIUM` names, and a move of Playwright writes the counts again.
- Cost: the engine runs with its optimiser off, so the counted build is not the one that a reader
  runs (Article VII.11).

Verified by hand on 2026-12-31, with one fault at a time. A tag that is measured before the next one
is drawn gives a tap 540 layouts, for 8. A search that reads the height of each row gives a key 148
layouts, for 4. A rule that styles the whole page while a card or cga5d is picked raises
`ElementsStyled` of nine acts.

## Changes, proposals and evaluations

**A change is Markdown, and quotes what it edits.** Each file in `changes/` holds a title,
why, and one section for each edit: a quote of the library at pin, then its replacement. A
whole-file replacement carries the digest of the file it replaces instead. A quote must occur
once at pin. A line number moves with every library commit, and a quote moves only when its
own lines do. So a change that still applies at head still says what it meant.

A section `## Add` holds a new file whole, and applies only where no file stands at its path. A
file that head adds under the same path makes the addition stale, so it is a finding and never an
overwrite. So a proposal that adds a module is a change of the library, and its laws import the
library alone. P10 adds `pga/scalars.nim` this way. Rejected: a prototype beside the library, since
no evaluation builds the library that the proposals on a prototype describe.

Verified by `test_rga4d.nim`, suite `Internal: Changes`.

**A proposal is one directory, with one shape.** `proposal.md` argues the future state,
`change.md` holds its candidate edits, and `claims.json` lists the proposals it builds on and the
claims that its evaluation checks. A proposal written again on the port holds `change_nimony.md`
too, as P21 below says. A claim is data, so the page shows each verdict beside it. The kinds are
`suites`, `tables`, `program`, `count` and `build`. Rejected: a proposal as prose alone, because
nothing could then say whether it still holds at head.

A program claim names its program relative to its proposal, so a new directory name moves no
digest.

**A program runs against the library with its bases applied.** So `laws.nim` of P09 and of P10
imports `pga` alone, and reaches the products of basis-set types that the change of P04 adds. A
program may still import a program of a base by a path relative to its own directory, and no
proposal does so now. The digest of an evaluation reads the programs of each base first, and then
its own. So a change to a program of a base moves the digest of each proposal on it.

**A suites or program claim may name `defines`**, each `name=value`, and each of its builds
passes them as `-d:`. So a proposal can hold the library at a build option other than its
default, as P06 holds its own suites at 32 bits. The defines are part of the claim, so they move
the digest of the evaluation. The page names each define beside its claim. Rejected: a config
file beside each program. It would reach programs alone, and the digest would not read it.

**A program claim may name `backend`**, `c` or `js`, and C is its default. A JS claim builds for
Node through `nim js -d:nodejs`, and `-r` runs the script there, as it runs a C binary. So a
program can count what the JS backend does, as `copies.nim` of P14 counts each `nimCopy` call. The
backend is part of the claim, so it moves the digest of the evaluation, and the page names JS
beside its claim. Rejected: a claim kind of its own for JS. It would repeat each rule of a program
claim, and add only the command and the extension of its output.

**A tables claim may name `terms`**, `order` or `sorted`, and order is its default. A sorted claim
compares each cell as a multiset of terms, so the order of terms counts for nothing. Each term, its
sign and its count still count, so a pair of terms that cancel stays a difference. P01 needs it,
since its antitranswedge holds the terms of the pin in another order in some cells. The page says
which way each tables claim compares.

Rejected: net terms, the sum of signs on each basis. A pair of terms that cancel would then pass,
where the emitter spends two products on it.

Verified by `test_rga4d.nim`, suites `Internal: Proposals` and `Internal: Evaluations`.

**Proposals build on each other as a graph without cycles,** as the Architect ruled on
2026-10-04. The Architect decides each proposal on its own. So each one lists in `builds_on` the
proposals whose changes it needs, and an empty list says that it needs none. Rejected: one base
for each proposal. A proposal that needs two others could then not say so.

`dependencies` walks the graph depth first. It gives what an adoption needs first, each one
after its own bases and once only. `dependents` gives what a rejection blocks. A cycle, an
unknown name, a withdrawn base or a `builds_on` that is not a list is a finding. A base that the
library implements drops out, since the library holds its edits.

**Each proposal page states its dependencies, and one page lists every proposal.** The page of a
proposal names what it depends on and what its rejection blocks. Where a proposal is reached through
another, the page names that one too, as `(through P08)`. The proposals tab of the Proposals page
gives each proposal its standing, its claims that hold, its dependencies and what it blocks.

**Above the table, the tab draws the undecided proposals in layers.** Layers of proposals gives
their layout.

**The proposals tab shows the selected proposal in place,** as the Architect asked. Each card of
the layers and the tick of each row of the table is a label of one radio for each proposal. The
checked proposal shows whole under the table, as its own page renders it, one heading level down.
The radios open the form. So rules of siblings tie the labels of a proposal and its reading to its
radio. The page runs no script.

The cost is weight: the page carries each proposal whole. On 2026-10-04 that was 4.5 MiB against
4.3 MiB without them, by `ls -l build`, and the share of the readings now is unmeasured.

**One proposal is selected at a time,** as #1544D1 rules. The radios form one group, with a radio
`pick-none` that selects none. A tap on another card or tick moves the selection. A twin label of
`pick-none` over the selected card and its tick clears it on a second tap, which a radio alone
keeps. The close label and the reset of the form clear it too. The twins add 11 KiB to the page:
6697 KiB against 6686 KiB, by `build pages` on 2026-12-20.

**An evaluation measures a copy of the library at pin.** It copies the checkout, applies the edits
(what the proposal depends on first, in the order of `dependencies`), and measures the copy
against the pin. It runs the suites of the
library, reads the static measurements of every function, and times each measurand. The
binaries of the pin and of the copy run alternately, 41 times each, so drift of the machine
lands on both. The time ratio of a measurand is the median of the ratios of its pairs of runs.

**An evaluation builds without dense forms**, under `-d:pga_benchmark.has_forms_dense=false`.
A dense form reads tables by their names at pin, and a change may rename them. The evaluation
compares the library with the pin, so it needs no dense form.

The pristine counts are the baseline, which holds the dense forms. So a dense form that the changed
build leaves out is no moved function. At rga4d, P08 moves 2 functions, and P01 and
`multivector-align` move none. So the spread of the pages leaves out an evaluation that moves no
function (Runs and spread of evaluations).

**An instance whose number alone moved is no moved function.** The compiler numbers an instance of
a generic function among every symbol before it. The key of a second instance carries that
number, as `index(Basis)#u7695` does at rga4d. An edit above the instance moves the number, and
the key with it. So the comparison pairs a gone key and a new key of one stem and equal counts,
and reports neither. The cost is that an instance whose number and counts both moved reads as
gone and as new.

**A build claim compiles the library alone**, from an entry that holds `import pga` and nothing
else. It compares the peak memory or the seconds that the compiler reports for its pristine side
and for the changed library. P12 makes four, of each measure at cga5d and cga6d, since its cell
costs in the build alone.

Rejected: the bench entry, which puts the harness in the measured build. With the library
fixed at `bd6b23c`, one change to `inspector.nim` alone moved the P01 side from 211.7 MiB to
261.2 MiB at rga6d on 2026-10-01. A wider bound would not hold either, since the next change to
the harness moves it again.

**A tables or build claim may name `against`**, `pin` or `base`, and pin is its default. Against
pin, its pristine side is the library at pin, so a claim of a proposal that builds on others bounds
the whole stack. Against base, its pristine side is the library at pin with the base of the
candidate applied. The base is every change of the candidate but the last, which is its own. So
the claim bounds its own change alone, and a tables claim can compare a table that a base adds.

No claim names base. P12, P13 and P14 make the build claims. P12 (#1385D1 a) and P14 build on no
other proposal, so pin is the library that each change starts from. P13 builds on P04 and
P14, so its claims bound that stack.

The evaluation copies the base once for each candidate, beside the changed copy. It copies nothing
where no claim names base. It copies nothing where the base is empty either, as for a change of
`changes/` or a proposal on no other. The library at pin then serves.

The builds of the base take caches of their own, apart from those of pin, since each cache takes
the name of its side. No test holds that name. The page names base where a claim compares against
it.

Rejected: a base side for each claim kind. A suites, program or count claim reads the changed
library alone, so it has no pristine side to choose.

Verified by `test_rga4d.nim`, suites `Internal: Proposals`, `Internal: Evaluations` and
`Internal: Figures`. On a fixture library, the base copy holds the edits of the bases and none of
its own change. A claim against base reads the cell and the build cost that its own change moves.
A claim against pin cannot build the table and the umbrella that the base adds.

The evaluation then checks the claims. The document names the pin and a digest of what it
tried: every edit, every claim and every program, and never the prose. So an evaluation is current
exactly while its edits are. Evaluations measure rga4d and cga5d, the 3D Euclidean algebras,
since each algebra more costs builds and runs. After `--thorough`, as `evaluate all
--thorough`, they measure rga3d and cga4d as well, as the Architect chose. An evaluation taken again
keeps each algebra that its last one holds, so none drops out in silence.

Verified by `test_rga4d.nim` and the other stubs, suites `Internal: Markdown`, `Internal: Changes`,
`Internal: Proposals`, `Internal: Evaluations`, `Internal: Cells` and `Internal: Figures`. They
cover parse, quote and digest rules, and claim kinds. They cover the defines, the backend and the
side that a claim may name, and the page names. They cover the programs of a proposal and its
bases, base first.

The same suites also cover an instance whose number alone moved. They cover the success line of the
compiler, and the table serialiser at pin. The serialiser reads a cell that holds its terms in place
with their count too. They cover the algebras that an evaluation measures, with the flag and without
it. A digest moves with edits, and never with prose.

## Laws of proposals

The laws of P04 and P10 hold against the library with their changes applied. They hold at each of
the nine algebras of the library, from rga2d to rga6d and from cga3d to cga6d. A copy of P10 whose
root takes the smaller part by its own root fails the law of the small part at cga3d and cga4d.
Verified by hand on 2026-10-24: the laws of P10 ran on a copy of P10 with that fault.
`proposals/11-unitize-general/laws.nim` holds the laws of its rule, and `limits.nim` its limits
over long chains and frames, at rga3d, rga4d, cga4d and cga5d.

`proposals/12-cayley-cells/laws.nim` holds the size, equality, `$` and exports of the cell of P12
at the nine algebras. It holds the order of the rest after a `delete` at the conformal algebras
alone, since a rigid cell holds one term. Its walk reads each table of pin, and each table that
P08 and P03 add where the stack declares it. Program claims of P12, P01 and P08 run it at the nine
algebras, and one of P03 at cga3d to cga6d.

A cell of three terms under the conformal metric fails the laws at cga3d. A cell of one term there
stops the build at cga3d. A `delete` that keeps the term of a freed slot fails them at rga2d and
cga3d. Verified by hand under Nim 2.4.0 on 2026-12-12 at library commit `7ef9f4d`, with the other
faults that the Evidence of P12 names.

A basis-set form of P04 that reaches no basis returns the type of no bases. At each type and pair
that they sweep, its laws hold each value to the library, which gives zero there. They hold each
map and product to the bases that the library gives on single bases of its operands. So a form
holds no basis where the library gives none. A squared norm reads pairs of bases, so its laws hold
its value alone.

Where a map drops the sign of its table, the laws fail at rga4d. Where `⟑` takes one basis more,
written as zero, they fail there too. Where a squared norm reads half its table, they fail at cga5d
and hold at rga4d, whose metric is diagonal. Verified by hand on 2026-11-19: the laws of P04 ran
under Nim 2.4.0 on a copy of the library with each fault.

**Each routine of the library takes any basis-set type,** as the Architect ruled (#921D49 f). At
pin many take a whole multivector alone, and the running proposals give each one a typed form. P19
and P20 hold the last ones: the selection of one grade with its three aliases, `gradeAnti`,
`isMixed`, `$` and the stop of `normCenter`. P10 divides a multivector of any type by a pair.

A scan of each signature found no routine left that takes a whole multivector alone. It read the
library with P01, P03, P04, P07 to P16, P19 and P20 applied. Without P10, P19 and P20 the same scan
found those eight routines, so it can see one. The suites of the library pass at rga4d and cga5d
on that library. The scan and the suites were run by hand on 2026-12-24, and no check repeats them.
`initElement` takes no multivector, and returns a whole one.

Up to 5D the laws of P04 sweep each product over every pair of named types and the whole
multivector. At 6D they sweep a vector with each type.

At cga6d every pair takes 7 minutes and 4 831 MiB to build and run. A vector with each type there
takes 2 minutes and 1 458 MiB. Each figure is the wall time of the build and the run, and the peak
resident size of the largest process of the build. The builds ran one after the other. Measured
under Nim 2.4.0 on 2026-11-19, on a Xeon of family 6 model 207.

## Runs and spread of evaluations

**The spread comes from the evaluations themselves.** It reads each function that a change leaves
alone while it moves others. Such a function keeps each of its counts, and its time still moves. The
likely cause is the place of its code, since the code beside it moves. P03 shows that for one
function: the same objects, linked at ten places, run its partner in 71 or 82 ns.

**The spread holds for the pool of functions, and for no single one.** Place moved that partner by
×1.27, far past the spread. Under P10, which leaves its C as at pin, four of its five rows stand
outside. Of ten evaluations at cga4d, `dot_anti` of two round points stands outside in eight. So a
mark on such a function shows less than a mark on another. Open questions queues a spread for each.

The pages state the spread beside the figures it qualifies. They compute it from the committed
evaluations each time they build, so the record states no figure of it as it stands now.

Rejected: the ratios of evaluations that move no function. Most of them build the same C on both
sides, so they show no such move. On 2027-01-01, 99% of their 8 778 ratios read ×0.987 to ×1.011. Of
6 920 ratios of functions left alone, 3.8% stand outside that, and 99% read ×0.954 to ×1.043. So a
page would mark about one unchanged function in 27.

- The cost: a real change of less than about 5% reads as unchanged.
- The cost: a function whose code changed and whose counts did not counts as left alone.
  `multivector-align` and `select-grade-inline` hold such functions. They move no count at all, so
  the spread leaves both out, and it holds such a function of any other change.

**The spread reads only the evaluations over the runs in use, and holds 99% of their ratios,** as
the Architect chose. An evaluation over fewer runs reads a wider range of the machine, so it is left
out. P06 keeps its evaluation over five runs, because its change is in the library at pin. At 99%,
noise marks about one time in a hundred of the pool as moved, so a mark most likely means a change.
The cost is reach: a change inside the range of the machine reads as unchanged.

Rejected: the middle 90% of the ratios. On the evaluations of 2026-11-05 that changed no function,
it marks 292 of 2 952 times as moved, and 99% marks 28. Rejected as well: every evaluation, over any
count of runs. The 451 ratios of P06 then set the low end of the spread, by accident.

**An evaluation that spreads widely takes a second take, and keeps the take whose unchanged
measurands spread less.** It spreads widely where the 90th percentile of their ratios stands past
×1.05 of the 10th, at some algebra. The rule is that of the runtime baselines (D5). The Architect
ruled it for those alone, and this project applies it to evaluations too.

The cost is a spread that reads narrower than one take gives, so a page marks more times as moved.

**A pair of runs counts where both sides ran at one clock,** within 2% (`pairsSteady`). Some loops
take other cycles at another clock, as Clock and place of a time says. On 2027-01-01 at rga4d, two
builds of `expand_bulk` with the same machine code met two clocks in 22 of 41 pairs. The bench had
no rest then. Its ratio read ×1.058 over every pair, and ×1.004 over the 19 pairs of one clock.

Since the rest, fewer loops meet two clocks. Over three sets of 41 pairs, the rule moved no ratio by
more than 0.3%.

Where fewer than 19 pairs of one clock are left, every pair counts. The evaluation then gives both
clocks of that measurand under `clocks_apart`. The host can do that alone, since it also moves the
clock between 3.88 and 3.98 GHz. Under P01 it left 109 of 211 measurands at cga5d so, and each still
read within 0.5% of pin.

The median of 19 pairs is off where 10 of them are. At cga5d up to 16% of pairs read past 2%, so
that happens 2 times in 10 000. Of 322 functions that P12 leaves alone at rga4d and cga5d, each kept
20 pairs or more. Suite `Internal: Evaluations` holds both rules.

- Rejected: the clock divided out alone, which leaves that ×1.058.
- The cost: a measurand under `clocks_apart` can still be off by a few percent. Under P22,
  `contract_weight` read ×1.05 over every pair, and ×1.00 over the 14 of one clock. A page says so
  only where its function moved, and its ratio in wall time differs from that in cycles.

**An evaluation runs each binary 41 times,** so that a run the machine slows as a whole seldom
moves the median. On `linux amd64, 4 cores` on 2026-11-01, 37% of 51 runs of one binary ran 1.2
times their fastest or slower. A pair reads the copy slow when only the run of the copy is slow,
with chance 0.37 × 0.63, and fast as often. The median is off when more than half of the pairs
read one way. For one measurand, that chance is 17% at five runs and 1.9 in 10 000 at 41. Suite
`Internal: Evaluations` holds it under 2.5 in 10 000.

In those runs, two binaries ran with the same code in every timed function, by `objdump`. The
median of five of their pairs, drawn at random, read ×0.69 to ×1.34 in 90% of draws. The median
of 31 pairs read ×0.996 to ×1.003. On 2026-11-05, 5% of runs ran slow on a machine of the same
name. There five pairs were off by ×1.77 at worst, and 31 pairs by ×1.02. Counts are exact, and
carry the verdicts.

The cost is some 45 s for each evaluation at rga4d and cga5d, since one run takes 0.16 s and 0.40 s
there.

Rejected: the ratio of the fastest runs. It agrees with the median at 31 runs. But it reads the
best run of each binary, and not the usual run.

**A build claim runs five rounds, and reads the median of their ratios** (#921D59 a, #921D60 a).
Each round compiles the pristine side and the changed side once, and divides the changed figure
by the pristine figure. One round gives no band.

Five rounds read P12 at cga5d on its earlier stack of P14, P04, P01, P08, P03 and P10.
They read ×1.93 to ×2.73 of that stack, median ×2.17. With the stable `tanh` of P10, they read
×2.14 to ×2.82, median ×2.26. Measured under Nim 2.4.0 on 2026-12-10, on a Xeon of family 6 model
173.

The pairing is the pairing of runs (`pairTimes`). A slow period that spans a round moves both of
its compiles, and its ratio less. Odd rounds compile the pristine side first, and even rounds the
changed side, so no side always leads. No measurement shows a cost of position, and the order
costs nothing. The page shows the median of each side beside the ratio, and those two medians
need not divide to the ratio.

The cost is time. The four build claims of P12 at pin take about 6.2 min, on a Xeon of family 6
model 167. That is expected, and not measured. It sums two sides of five rounds of each claim, at
the median seconds that the evaluation of P12 records. `BUILDS_EVALUATION` holds the count, odd so
that each median is one round, and the suite runs three rounds. The evaluation records the count
under `taken`.

Rejected: the ratio of the median of each side. It loses the pairing, so a slow period on one side
moves it. On the rounds with the stable `tanh`, it reads ×2.67. Rejected as well: a wider bound,
which holds the spread of one machine and not the cost of the change.

Verified by `test_rga4d.nim` and the other stubs. Suite `Internal: Evaluations` covers the pairing
of runs, the rounds of compiles and the NaN shares. Suite `Internal: Pages` covers the spread.

## Numbers and standing of proposals

**A proposal keeps its number for good,** except P21 below. Its directory opens with the number, as
`01-cayley-derivation`, and its title with the citation, as `P01`. `drive` holds the numbers
unique and without a gap, so no number goes to a second proposal. A proposal that the library
implements stays, with status `implemented` and the library commit, and a withdrawn one stays
too. `drive` applies neither at pin, and each page keeps its last evaluation. So a
citation still leads to what was proposed and measured.

**Numbers run in two blocks,** as the Architect ruled on 2026-11-15. The running block counts up
from P01, and the top block counts down from P98 through P90. The top block holds each proposal
that waits on a release outside this project when it opens. So such a proposal takes no number of
the running block, which another delegate may be about to take. `drive` holds each block unique and
without a gap. The cost is a bound: the running block holds 89 proposals before it meets the top
block.

**P21 is the one proposal that changed its number,** as the Architect ruled on
[the port as P21 (#2205)](https://github.com/mraxilus/delegations/issues/2205). It waited on Nimony
as P99, and Nimony has a stable release now. So an issue, a commit or a comment before 2027 that
cites P99 means P21. No other proposal takes P99, since two proposals would then share a citation.
The top block is empty until the next proposal waits on a release.

**A deferred proposal waits on a release outside this project,** as the Architect ruled on
2026-11-15. It is tested and reported when it opens, and its own `proposal.md` holds its evidence,
since an evaluation of this project cannot build it. `drive` freezes it, as it freezes an
implemented or a withdrawn proposal: it applies its change at no pin, and asks no evaluation of
it. So `evaluate all`, `evaluate stale` and the work of the `head` workflow leave it out. The
Architect asks for each update, and the delegate then runs its evidence again. Its page and the
list name it deferred, and show no failing chip where it has no evaluation.

**A proposal can name Nimony as its compiler,** by `"compiler": "nimony"` in its `claims.json`. An
evaluation builds with Nim 2 alone, so it leaves such a proposal out. The page and the list then say
that it is tested apart, and its own `proposal.md` holds its evidence. It is proposed as any other
proposal is, so `drive` holds its change to the pin, and the graph draws it. A proposal for
Nim 2 builds on none for Nimony, since Nim 2 reads no source of Nimony. The other way stands, since
a port takes in the text that its bases write for Nim 2.

Cost: P21 replaces whole files of the library by their digests. So `drive`
fails at a new pin that changes one of them. Somebody then ports that file again by hand, with a
build of Nimony that no runner has. Rejected: a port that stays frozen, as while it was deferred. It
would grow stale in silence, and nobody could implement it as it stands.

An evaluation that builds with Nimony is work of
[the port as P21 (#2205)](https://github.com/mraxilus/delegations/issues/2205). Its counts and its
times come from the bench and from the reader of emitted C, so both must move to Nimony first. Until
then, an evaluation of claims alone would show verdicts and no figure, and P21 gives more in its own
evidence.

**The port goes into the library whole, after the other proposals of layer 0,** as the Architect
ruled on [the port as P21 (#2205)](https://github.com/mraxilus/delegations/issues/2205). That layer
holds each proposal with no base. Each later proposal is then written again on the port, one layer
at a time. The reason: each proposal that lands before the port makes it larger, and those of layer
0 need no other one. Cost: `pga_visualiser` and the bench of this project get no later proposal,
until they build with Nimony too.

**P21 names those proposals as its bases, so its text holds them before the library does.** It
starts from the library at pin with the six in it, and `deviations.md` of P21 says what it does with
each one. So the port and the proposals above it need no wait for the library. Cost: P21 quotes
whole files by their digests, so an edit of one of the six makes P21 stale, and `drive` then fails.

**A proposal above the port carries its change twice, until an evaluation builds with Nimony.**
`change.md` quotes the pin, and `change_nimony.md` quotes the port. `drive` applies the second one
after P21 and its bases, and after the same file of each other base. So each layer moves alone, and
the proposals above it keep the form that their evaluations can build. The page shows both.

Cost: the two texts of one proposal can part, and no check compares them. So the second takes the
place of the first once an evaluation builds with Nimony. Rejected: P04 for Nimony alone, since 11
proposals for Nim 2 build on it.

**Eleven pairs of these changes quote a shared line,** so where both go in, the second takes the
first by hand. P10 collides with P01, P03, P07, P08 and P13, and P13 with P07, P08 and P19 too. P08
collides with P07 and P19, and P15 with P16. A proposal shares the collisions of each base. All 13
changes merged by hand pass the suites of the library at all nine algebras, on 2027-01-02. Rejected:
one chain of all 13, since a change of one would then move the text of each one above it.

**Each proposal on the port keeps the program that compared its two texts,** as `comparison.md`.
That of P01 prints each Cayley table, with P01 and without it. P08 needs none of its own, since the
program of P04 prints what it changes. The command `apply` of `tools/build.nim` writes each library
that such a program builds over, and `regress.md` of P21 gives the steps.

A planted fault in each new part shows in one of these programs, or fails a suite of the library.
Cost: somebody runs the programs by hand, until an evaluation builds with Nimony. And P07, P09, P15,
P16, P19 and P20 add no test to the library, so its suites do not hold them.

**The port holds five programs that must not build,** in `tests/refused`, each with the message that
it must give. A suite has to build before it runs, so it cannot hold that a misuse stops the build.
`hastur`, the test runner of Nimony, builds each program and compares the message whole. Cost: a
message can name a line of the library, as that of P19 does, so an edit above that line changes it.
Somebody then writes the file again. And no suite runs them, so `regress.md` gives the command.

**A quote must hold whole lines.** P10 quotes `export operators`, and P03 makes that line longer. An
edit of a part of a line would leave the rest of it behind another export, so `drive` names such a
quote. A blank line at either end of a quote must stand in the file too, or the edit would join two
lines.

A page then takes the library as WebAssembly, by Nimony. `trial.md` holds the figures of that route
and of the others.

A proposal for Nimony may hold more files than another one, where its compiler needs them. P21,
`nimony-port`, holds six, each as Markdown. Three are the faults of Nimony that it met, the figures
of its runs and the record of its deviations. The others are its regression program, its trial on a
page, and the typed values that the trial alone adds. That program is no module, since Nimony
refuses the line `{.experimental: "strictFuncs".}` that `STYLE.md` asks of every module. The page of
the trial is built by hand, since no runner has Nimony.

**The Architect reads each proposal, and rules on its adoption** on
[the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921). The Architect
also states each rejection, and that proposal is then withdrawn. An adopted proposal stays
`proposed` until a commit of the library holds it, since a try to implement can lead elsewhere. So
a new commit of the library is where an implementation shows.

The daily `head` workflow opens an issue for this project when the head moves past the pin. This
project then checks each proposal that is not frozen against that head, and updates it, or sets
`implemented` with that commit.

Verified by `test_rga4d.nim` and the other stubs, suites `Internal: Proposals`, `Internal: Pages`
and `Internal: Proposal list`. They cover numbers taken twice or skipped in either block, and each
status that freezes a proposal. They cover the page and the list row of a proposal tested apart too,
and the changes that go before the edits to the port.

## Layers of proposals

**The proposals tab draws the undecided proposals in layers, above its table,** as the Architect
ruled on [the graph redesign (#1452)](https://github.com/mraxilus/delegations/issues/1452). The
layer of a proposal is the length of its longest path of undecided bases, so the first layer is
layer 0. So a proposal can merge once each layer before it has merged. Each layer is a column. A
decided proposal needs no choice, so the figure leaves it out, and the table keeps it.

The Architect chose the word and the count from 0 on #1481, as #1481D3. Layered graph drawing uses
the same word for the same sets, and the charter uses it for nothing else. A count from 0 makes the
number of a layer its depth. Rejected: the word wave, and a count from 1.

A link joins a base to a proposal that builds on it. A link that a longer path implies is left
out, as P03 on P04, which P08 carries. At rest the figure draws no link, since the shell hides each
piece of a link until a rule of selection shows it. A screenshot in Chromium 158 showed so on
2026-12-18, and no test holds it.

**A selected proposal draws its lineage,** as the Architect ruled on
[layer columns (#1481)](https://github.com/mraxilus/delegations/pull/1481), as #1481D1. It draws
each link on a path through it, up to its bases and down to its dependents. Its own links, which
touch it, are solid, and the rest of its lineage is dashed. It marks with a dashed border each
proposal that it needs, washes each one that it blocks, and fades every other card. One set of
rules for each proposal reads its radio as a sibling, so the page runs no script. Each stretch of
line lists in `data-solid` the proposals that draw it solid, and in `data-dashed` those that draw
it dashed.

**Each selection draws each stretch of line once,** as the Architect found on #1481. So the dashes
of links along one line keep one phase. For each selection, the pieces along one line that overlap
or meet join into one element. A solid stretch covers a dashed one along it. Selections that draw
one stretch alike, along the same links, share its element. The cost is that two selections checked
at once can draw stretches that overlap.

`data-link` names each link along a stretch, base first, with a comma between each two.

**A headed line stops short of its card by the length of its head,** as the Architect found on
#1481. The head is 7 px long (`--arrow-w` of the shell). It stands past the end of the line. So the
line hides no part of the head, and its point meets the card.

**Each joint of two lines draws its square once,** as the Architect found on #1481. So each corner
stands square, and no part of a joint draws twice. A line that runs on through a joint takes its
square, and a line that ends there stops half a line short. Else the joint is a corner, and the
vertical runs half a line past it to take the square. The horizontal stops half a line short. The
cost is that two selections checked at once can draw a joint twice.

Rejected: a path of SVG with round joins, as on the Progress page. A path takes no `calc()` over
the shell, so the shell could no longer size the figure.

**Links into one card from one layer meet under one arrowhead,** as the Architect ruled on #1481, as
#1481D4 and #1481D7. A link that skips a layer joins no line of the layer before its card, and
enters under an arrowhead of its own. So a piece of line that two links share means one base, or one
card and one layer (intended). The suite holds it for its fixture of six. `drive` holds it for a
base and a card alone, since its read knows no layer. Costs name where two links can still meet.

In columns, two or more links into one card from one layer take a trunk in the gap before it. The
trunk joins them at the first exit that they share, as #1481D6 asks. A link that skips a layer
takes a trunk of its own, and runs to it in the gap under the row of its card. A link alone of its
layer into a card rides the bus of its base, which serves each such card of that base.

**A link of a trunk takes the trunk for a selection that draws another link of it.** Each other
selection draws the link on the bus of its base, in both layouts. So the lines out of one base leave
as one line, as the Architect found on #1481. The cost is that two selections checked at once can
draw one link twice, on the trunk and on the bus.

A link of a trunk that is alone of its base takes the trunk for every selection, since it leaves as
one line there too. Four bases of P21 serve no other proposal. With a bus for each, its gap holds
seven lines, and one layout of the graph takes 1.3 s. It takes 3 ms without them (debug build,
2027-01-01). The cost is that such a link has no line of its own to place. Of 3 000 random graphs in
number order, columns showed more crossings in 1 and fewer in 27 (scratch, 2027-01-01).

A link leaves its card 9 px over the middle. A card takes one entry for each layer that its links
leave, 12 px apart, the lowest 7 px under the middle. A link from a base in the same row enters 9 px
over the middle instead, so it runs straight, as #1481D5 rules. The lines of one gap stand 6 px
apart, centred 4 px left of its middle, so that each arrowhead keeps room.

**Each gap tries every order of its lines with each order of the entries of the cards after it.**
The Architect ruled so on #1481, by the rejection of #1481D9. The default order stands each
layer farther higher, so a link that skips rises past a jog. An order keeps each entry within 24 px
over the middle, so the head stays on the card. The gap keeps the first order of least cost.

Each try costs the pieces inside its gap alone, or one group of lines in the bands. Verified by
`test_rga4d.nim` and the other stubs: over whole layouts, no other order of a gap costs less.

The cost counts the pieces that links which may not share a line share. Then it counts each crossing
once for each selection that shows it. A tie goes to the fewest cards whose entries leave the
default order. So a line from above enters over a line that rises from below, and neither crosses
the other. That the least cost shares no such piece is intended, and the suite holds one case.

Past seven lines, a gap keeps the order of its bases. Past 5 040 tries, entries keep the default
order. Rejected: entries fixed by layer before the search (`e03120d0a`), where P04 crossed P12.

In bands, each base takes its own lane on each side. So does each trunk that joins two or more
links into one card from one layer. A line keeps apart from each line whose run one selection shows
beside it, where the two runs overlap. Lanes stand 8 px apart.

Lines first take lanes in turn, latest start first, so a run nested in another stands nearer the
cards. Then each group of lines that meet tries each choice of lanes, as the rejection of #1481D9
asks. It keeps the first choice of fewest pieces shared, then fewest crossings shown. A tie, and a
group past eight lines, keep the lanes taken in turn.

A link leaves 16 px above the bottom of its card. Links from the nearest layer enter 16 px below the
top, and each layer farther 12 px lower, since lanes come down from above.

**Each layout orders the cards of each layer so that selections show the fewest crossings,** as the
Architect ruled in #1481D10. Turns try each order of one layer with the others fixed, then of two
neighbouring layers at once. A tie goes to the fewest cards out of number order, so number order
stays where nothing crosses. Cards with the same bases and dependents draw alike, and keep number
order among themselves. Columns and bands search apart, so one layer can stand in two orders.
Rejected: one order for both layouts, which left 5 crossings, and a search of all layers at once,
over 4320 orders (harness, 2026-12-18).

**A crossing takes a gap in its horizontal line,** as on the Progress page, by #1481D5. A crossing
counts between any two links, inside both pieces. Links that share a base or a card cross as any two
do, by the rejection of #1481D9.

The gap shows for each selection that draws both links, where no piece that it draws turns or ends
at that point. There the lines read as a junction. The gap is an 8 px patch of the page colour, over
the horizontal line and under the vertical one. `drive` holds one line, no short jog, a gap at each
crossing and each joint drawn once, on the page (Render of layers).

**In bands, the side of a link follows its hops from the selection,** as #1481D1 rules. Own links
run down the left. Each other link of the lineage runs at the left where its hops are odd, and at
the right where they are even. The hops of a link are one more than the links on the shortest path
between the selection and its near end. So the links of two neighbouring hops part, and own links
keep the left. Each gutter is 40 px, and the nearest lane stands 20 px from the cards, so each
arrowhead has room to turn in.

**A click on a card leaves the page still.** Each radio of the page has `display: none`. So a
click on its label checks it, and moves no focus. The cost is that a reader on the keyboard can
select no proposal, on the layers or in the table. A label takes no focus, and the one focusable
part of a card is the link of its citation, which leaves the page.

Rejected: a box at opacity 0, which takes focus. Chromium 158 then scrolls to it under the
table: 920 px at 1280 px wide, and 1181 to 2230 px at 390 px. Rejected: a fixed place for each
box, which Chromium 158 scrolls to 0 or 10 px from the top at 390 px (probes, 2026-12-18).

Rejected: own links alone (`2c2f07bfa`), which hide the lineage of #1481D1. Rejected by #1481D4: an
entry and an arrowhead for each link (`6b9af1614`), so links into one card ran apart. Rejected by
#1481D7: one arrowhead for every link into a card (`c65555002`). A link that skips a layer then read
as part of the layer before it. Rejected: a trunk for each of its links under every selection
(`866f0e308`), which split the lines out of one base. Rejected by #1481D1: every link drawn at rest,
and sides by layer in bands.

Rejected: a graph in columns by depth with each arrow drawn at rest. Its edges crossed each other
more as proposals grew. Rejected: a dot of colour for the family of each proposal. Each proposal
would then need a family that a person keeps by hand.

**The figure has two layouts, and the shell shows one by `@media`.** Above 860 px the layers are
columns. At 860 px and below they are bands, top to bottom, as the Progress page runs. There links
run down lanes in a gutter at each side. The Architect ruled for columns and asked that the figure
read on a phone. The bands are fact #1452D4 on #1452, which the Architect can still overturn.

Each position of a card or a link is a `calc()` over the card and the gap of the shell. Heads and
lanes keep fixed px in `layers.nim`. The links run between the heads and the cards. So the
build must know the height of each one (Heights of layers, below).

Costs:

- The page carries each card twice, with one layout hidden, for 158 kB at `e03120d0a` (`ls -l`,
  2026-12-18).
- A link that skips a layer runs in the gap under the row that it ends at, so it crosses no card.
  Two that skip into cards of one row share that height, and `drive` fails where they meet.
- Lines in one gap stand 6 px apart, 4 px left of its middle. Past four, at 1127 px and below, the
  leftmost line reaches the card at its left, as the arithmetic of `piecesColumns` gives. The graph
  of 2027-01-01 holds three at most.
- Past two layers into one card, an entry in columns can stand at the top edge of the card. In that
  graph, P10 alone takes links from two layers.
- Each gutter of the bands holds three lanes. Past three, lines share the outer lane, and `drive`
  fails where their links meet.
- The gutters take 80 px of width from the cards at 860 px and below. Each card still fits.
- A card names its proposal by its directory, as `Basis set forms`, and its title on hover.
- The search of order takes 4.7 s over 20 undecided proposals, in a debug build (2027-01-01). A gap
  of seven lines has 840 times the orders of one of three, so a later card can slow it again.
- No selection shows a crossing in either layout, by the count of the search (2027-01-01).
- A crossing that only a change of three layers at once can clear stays, with its gap (unmeasured).
- An element names each link along any part of its stretch, so a read cannot tell its parts apart.

**The card that opens each proposal page draws its neighbourhood in layers,** as the Architect
ruled on #1452. It shows the proposal, and each base and dependent one link away, in the column of
its layer. Proposals farther fold into a dashed chip, beside the neighbour that they pass through.
So the figure keeps about one size on each page. Each code links to its page, and the figure takes
both layouts of the overview. A reading on the Proposals page shows it too, since a reading
renders the page.

A chip of more than two proposals lists their codes alone, so that it fits a card. Past about ten
codes it clips, as the width of a code against the narrowest card gives (expected, unmeasured).
`drive` says so where a page holds such a chip.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Proposal list`. It holds the
layers and the links that it keeps, and the cards of both layouts. It holds the lineage that a
selection draws, its own links solid and the rest dashed. It holds one arrowhead for the links into
one card from one layer, joined at their first exit. It holds a line and an arrowhead of its own for
a link that skips.

The suite also holds the order of fewest crossings in both layouts, with its tie, twins, turns and
entries. It holds one line out of a base where the other link of its trunk is not drawn. In
columns, it holds one line into a card for the bases that serve it alone. It holds
each stretch and each joint drawn once, and a headed line short of its card. It holds the place of a
trunk in its gap, a gap at a crossing, the sides by hops, and the neighbourhood with its chips.
`drive` holds each card whole, and what a click draws.

## Heights of layers

**A card of the layers takes the height that its words need.** `heightCard` in `layers.nim` finds
the height of the tallest card of a figure from the letters of its words. It does so at the
narrowest width of each band of the shell, and the shell picks the height for its own width. The
head takes one line more for each line that its words need. So longer words take taller cards and
heads, in any language (Article XIII.9). A card of one line and one row of chips is 64 px high.

The cost is an estimate. A letter of a head counts as 7.2 px wide, and a letter of a name as 7.8 px.
The largest mean over the names and heads of five pages was 7.09 px, in Chromium on 2026-12-24. A
name of wide letters, `P23 Common matrix maximum`, measured 7.64 px that day. So a card can stand
one line taller than its words need. A name of letters wider still can stand one line short, and
`drive` reports that at 320 px.

Rejected: one height in the shell for each band, because words of another length then clip.
Rejected too: cards in the flow of the page, because the build then cannot place a link.

Verified by the stubs, suite `Internal: Proposal list`: the widths equal the bands of the shell. The
suite also holds each size of the shell that a height adds up from. A line more of a name or of a
head, and a row more of chips, each adds its exact height. `drive` holds each card to what it draws
(Render of layers), and each head to the card under it (Shown words).

## Notes

`marginalia/notes.md` holds the notes on library source. Each note quotes the lines it is
about, and the page computes the line number at build from where the quote stands at pin. A
quote that no longer occurs once is a finding.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Notes`: parse, location at pin,
and a stale anchor.

## Pages

**Every page is one shell and one body.** The shell is `pages/shell.html`, committed and
hand-written. The body is rendered in Nim from committed files, so a page says only what those files
say. The words that the project itself shows come from one table (Shown words, below).

The font faces are the six that `pga_visualiser` embeds, fetched through `koch fetch-assets`
and inlined as base64. Interaction is CSS: tabs, filters and sort are inputs that rules read (Costs
of pages).

**Each font face is encoded once for all pages.** `toDataUrl` turns its bytes into a `DataUrl`, the
one type that `assemble` takes. That routine puts all six in place in one walk of the shell. An
encoding for each page, and one pass for each font face, made `pages` take 6.50 s in place of
5.84 s. Those are medians of 11 runs each, in turns, on `linux amd64, 4 cores` on 2026-12-31, and a
second pair read 6.49 and 5.88 s. Each page was the same, byte for byte.

Each piece of a page is added as an open array (`std/strbasics`), since a slice of a string copies
byte by byte on Nim 2.4.4. Verified by `test_rga4d.nim`, suites `Internal: Pages` and `Internal:
Driver`: each token takes its font face, and one place in the driver encodes.

**A page holds no byte past ASCII.** `toAscii` in `shell.nim` spells each other character as an
escape of its context. Text and attributes take a character reference, and the raw text of `style`
takes a CSS escape. The raw text of `script` takes a JavaScript escape of each UTF-16 unit.

Each page goes up in the skeleton that `hosted` writes, with a doctype, a viewport and
`<meta charset="utf-8">`. The guide of the host asks for a whole document that opens with a doctype,
as read on 2026-12-24. The digest of a publication covers the skeleton too, so a change to the
skeleton asks for every page again.

The host serves P19 and P20 as given. It puts each older page inside a base style of its own, which
it reported on 2026-12-24. The shell sets each property of that style again. So the first screen of
5 pages reads alike with it and without it, by 20 pairs of screenshots in Chromium that day. The
pairs cover 390 and 1100 px in both themes.

On 2026-12-18 the Architect saw `·` read as `Â·` on two published pages, on a phone and on a
desktop. A read of the published page of P08 that day showed that the host declared UTF-8 and stored
its bytes whole. So the page was read as Latin-1 by a cause past the page (unresolved). Escapes read
alike in any decoding that keeps ASCII. So the page holds, whatever that cause is (expected, until
the Architect reads a page published with them).

The cost is that each such character takes 6 to 12 bytes in place of 2 to 4. Verified by
`test_rga4d.nim`, suite `Internal: Pages`, which holds the escape of each context. No page that
`pages` built at `e03120d0a` held a byte past ASCII, by `grep` on 2026-12-18.

Chromium 158.0.8127.88 drew the Proposals page of `57d0eac56` alike under a declared UTF-8 and a
declared `windows-1252`, by a read by hand on 2026-12-18. The published page of P08, without
escapes, read `Layer 0 Â· farther` under `windows-1252`, as the Architect saw.

**Each Noto font face ships whole, as the TrueType of its own release** (Article X.8, as the
Architect ruled it on 2026-10-03). Commit Mono is no Noto, so it ships as the Latin `woff2` of
`@fontsource`. All six font faces are under the SIL Open Font License 1.1. The cost is weight: each
page is 4.3 to 5.2 MiB, against 0.9 to 1.8 MiB with the subsets, by `ls -l build` on 2026-10-04.

**Each stack holds every family of the sans stack before any family of the system.** So a character
that the first families of a stack lack falls to a font face that the page ships. Noto Sans draws
`ₙ`, `ₖ` and `ᵀ` in code, which no family of the mono stack holds, at a width that is not one
column. Verified by `test_rga4d.nim`, which reads the stacks of the shell, and by `koch drive`,
which judges every page that `drive` renders (below).

**Each family of one font face is declared over the weights 400 to 700** (Article X.8). Commit
Mono, Noto Sans Math and Noto Sans Symbols 2 each ship one file, at weight 400. Headings, table
heads and strong text ask them for 600 and 700. Over its declared range, the browser draws the file
as it is, and never a bold of its own. So bold code and bold maths draw their regular glyphs, at
the width that they had. `pga_visualiser` declares the same files over a range in the same way.

- Rejected: a bold file of Commit Mono. The pages ship the six font faces of `pga_visualiser`, and
  maths and symbols have no bold file at all.

The collector writes every string that a page draws, ASCII included, as the Architect ruled (D1 b
of #751). Most bold that the browser synthesises falls on ASCII, as in bold code, and `koch drive`
judges only the strings that the collector writes. On the pages of 2026-11-03 the collector writes
54 478 strings in place of 7 220, and 18.4 MB in place of 2.0 MB. Of those strings, 5 626 ask for
a weight of 600 or more, and the verdict finds no bold that the browser synthesises.

`drive` holds the collector to this, on what it writes for each page it ships. Each page must write
every character of the titles in the bar it draws, which are ASCII. The home page draws its own
title as its heading, and not in the bar. Some string must also mix ASCII with characters past it. A
collector that keeps the characters past ASCII alone fails both, on every page. Verified by
`test_rga4d.nim`, suites `Internal: Render` and `Internal: Driver`.

`test_rga4d.nim` still holds each family of the shell to a font face of weight 600 or more,
whatever text the family draws. Verified on 2026-10-28 in Chromium, where bold code keeps its width
and draws 32 % less ink than the bold of the browser.

**A proposal can carry a figure.** A paragraph of one image alone, as
`![Derivation map.](../../pages/derivation-map.svg)`, embeds the SVG that it names. The SVG lives
under `pages/`, since the layout admits hand-written markup there alone. Its colours are shell
tokens with fallbacks, so it follows the theme of the page and still reads alone. A figure that
names no file is a finding of `drive`. Rejected: a figure kept outside the repository, because no
page is built from it.

**Bar marks on bold letters are drawn by markup,** as the Architect ruled on 2026-10-04. The left
complement is written 𝐜̱, with U+0331, and the right one 𝐜̄, with U+0304. Noto Sans Math holds each
bold maths letter and both marks, but it puts each mark beside the letter. So `htmlMarked` boxes
each bold letter that carries a bar mark, together with its marks, and the shell draws the bar. The
bar under stands where the font face draws its macron below. The bar over stands 0.054em higher than
the macron of the font face, to clear the bold x-height.

The mark stays in the text and a clip hides it, so copy and search read what the source says. Each
word that holds such a letter stays on one line, because a box is a place where a line may break.
Tags, attributes, and the content of `svg`, `script` and `style` pass as they are. Rejected: the
marks as the font face places them, since each sits after its letter and meets the next sign.
Rejected: sans-serif bold letters, which carry all three anchors, since the letters change shape and
the library code that a page quotes cannot change.

In code, ★ comes from Noto Sans Math as ☆ does, because Commit Mono draws ★ smaller.

The cause is in the font face. In Noto Sans Math 2.539, the 52 letters of the bold block, U+1D400 to
U+1D433, carry a `center` anchor alone. A mark such as U+0338 uses that anchor. A top or bottom mark
finds no anchor on them, so HarfBuzz leaves it at the pen, after the letter. The italic, bold
italic, sans-serif bold and monospace blocks carry `top`, `center` and `bottom`, and so does the
Latin `c`.

Verified on 2026-10-04 by fontTools, which read the GPOS table of the font face in the store.
HarfBuzz shapes `uni0331` with an offset of 0 after `u1D41C`, and of −373 after `c`. HarfBuzz moves
a mark by its own rule only for a font face with no GPOS table. With that table removed, it puts the
same mark at an offset of −437, under the letter.

The glyph source of release 2.539 gives `cbold-math` the `center` anchor alone. Tag 3.000 holds
sources alone, with no bold letter source, and `notofonts.github.io` publishes 2.539 as its last
build. So whether a later release fixes the anchors is unverified.

**The docket draws each measure as one bar off its lower bound**, as the Architect chose.
Multiplies, bytes moved and time each give one bar from ×1 to the library over the lower
bound that the row is measured against. A typed row is measured against its reference, and a
tick on its count bars marks the multivector lower bound. A general row counts against the
multivector lower bound, and times against its dense form.

The time bar ends at the median of the run ratios, and each run is one tick on it, as the
Architect chose. So one slow run shows as one tick apart, and not as a wide span.
Every bar on the page shares one log axis in whole powers of two, so a length reads as a
factor. A count whose reference spends none has no ratio. It reads as its excess, such as
`8 over 0`, and its bar runs to the end of the axis.

Rejected: three bars of absolute values for each measure. The eye then compares three lengths
to read one factor, and a time carries no place for its variance.

**The docket sorts and filters through dropdowns**, as the Architect asked. Sort ranks rows by
how far bytes moved, multiplies or time stand over what they are measured against. It also
ranks them by the spread of their run ratios, by divides, by error checks, or in docket order.
A row with no figure for a key sorts last.

Show keeps the rows over their lower bound on any measure, or on one measure. It also keeps
the rows at that bound on both counts, the chains, and the rows with error checks, zero fills or
NaN results. A time is over when its ratio is more than `TOLERANCE`, the band that `gaps.md`
uses. Operation keeps the rows of one operation, and Operand keeps the typed rows over
one operand kind. A typed id splits into its operation and its kinds at the longest kind name,
so `bulk_flat_round_point` is `bulk_flat` over `round_point`.

One list in `docket.nim` spells each option and the rule that reads it, so the two cannot drift
apart. An option of Operation or Operand hides on an algebra with no row for it. A CSS counter above
the rows says how many show, after its word. A search box finds rows by words, as the Architect
chose at the cost of a script. A row shows while its name, identifier, symbol, operation, expression
and operand kinds hold every word typed.

That rule is `isFound` in `pages/search.nim`, which the suites run natively and the script runs
in the browser. Rejected: JavaScript in a Nim string, which no compiler reads. Rejected:
TypeScript, which brings Node and a lockfile for eight lines, where Article II.9 keeps the
source in Nim.

**The docket carries the rules that it alone draws with,** as `STYLE` in `docket.nim`. So a
change to its look moves its digest alone, and the cost is that its look reads from two files. A
class that the shell styles for another page must not mark an element of the docket. The shell
gives `.summary div` to the card of a proposal page. A rule through a class and a bare tag
outranks the own rule of each element that it reaches. Suite `Internal: Pages` of
`test_rga4d.nim` holds that law over the docket and a proposal page.

**Each count of a proposal is one bar** over the general operations bounded now, and each
operation counts once. A proposal names itself once, then gives one line to each algebra that it
changes. Grey marks an operation at the bound now and with the proposal. Blue marks one that the
proposal brings to the bound, and orange one that it takes off. The exact counts stand beside, as
`37 → 39 of 39`. Where the proposal drops a function, its operation leaves the second count, and
the label names both totals.

Rejected: green for a gain and red for a loss. The palette validator of the `dataviz` skill put
them 3.8 apart to a reader with red and green colour blindness, against a floor of 8. It put blue
and orange 24.7 apart. Verified by `test_rga4d.nim`, and by hand in Chromium 141 on 2026-10-19.
The hand check rendered the docket as `drive` wraps it, at 400 px and 1100 px in both themes.

**A publication holds each published page to its build.** `pages/published.json` maps each
page to its URL and to the digest of the page as built when it was published. `drive` builds
every page again, and any page whose digest differs is a finding. `README.md` must name the URL
of every publication, so the two copies of a URL cannot drift apart. Rejected: a page written by
hand, or by a script outside this project, because nothing held it to the files.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Pages`. Assembly fills every
token. It covers the spread until evaluations give enough ratios, the functions it reads and
the share it holds. It covers the chip that names removed NaN results.

The same suite covers the lower bound each docket row is measured against, and a general row timed
against its dense form. It covers the median of run ratios with one tick for each run, and a
reference that spends none. It covers the rule that reads each dropdown option, the classes of each
row, and the split of a typed id. It covers the words each row is found by, and the shell rule that
hides a row not found.

Suite `Internal: Figures` covers the path a figure resolves, the SVG a page embeds, and every rule
on the map. It also covers the summary above the claims. Suite `Internal: Edits` covers the diff
with its numbers and folds, a new file, and the class of the sign column. It also covers the
signatures an edit defines or sits in, and a header that closes at its own indent.

## Costs of pages

**Each act of a reader in this table takes 53 ms or less, but for the first tap on the map.** Each
figure is a median of 21 acts, then the slowest of them. They ran in Chromium 159.0.8154.112 at
1280 x 800, on `linux amd64, 4 cores` on 2026-12-31. Each holds the script, the styles and the
layout, and no paint. An opening is a median of 11, up to the second picture. The first tap is a
median of 15, each on a fresh page.

| Act | Before, `5f677697c` | Now, `dfc54cf12` |
| --- | ---: | ---: |
| A key in the search box that hides most rows | 83.0, 86.6 ms | 15.1, 20.5 ms |
| A key that shows each row again | 83.5, 97.8 ms | 19.0, 33.8 ms |
| Another order of the rows | 82.1, 111.8 ms | 11.7, 16.2 ms |
| The tick that shows typed rows | 95.7, 114.3 ms | 22.2, 30.8 ms |
| Another algebra | 124.1, 148.9 ms | 50.9, 70.4 ms |
| A click on a card of the layers | 76.7, 125.3 ms | 15.0, 21.5 ms |
| A second click, which clears it | 67.9, 85.1 ms | 5.1, 6.2 ms |
| A tap on the library map | 36.3, 55.3 ms | 10.6, 35.7 ms |
| The first tap on that map | 82 ms | 60 ms |
| The opening of Performance | 535 ms | 275 ms |
| The opening of Proposals | 685 ms | 253 ms |
| The opening of Progress | 217 ms | 203 ms |

**A rule reads an input as a sibling, or by `:has()` on the small part that holds it.** Performance
held 124 rules under `body:has()` over 41,896 elements, and Proposals held 214. By the times above,
each one cost 0.3 to 0.6 ms at each act. A trace of one key showed the time in the selectors that
found nothing. So the browser likely walks the whole page for each such rule. Now `.tabs` and
`.controls` stand before the sections that they rule, and the radios of the proposals open their
form.

- Rejected: a script that marks the chosen part with a class. The page then needs that script for
  each filter, and a page whose script fails shows every row.
- Cost: the order of the parts now carries meaning. A part that moves before its controls follows
  them no more, and a test holds that order.
- Rejected: `content-visibility: auto` on each row of Performance, so that a row out of view skips
  its styles. It moves work from a change of algebra to each scroll, and we expect a reader to
  scroll far more often. The table below gives both.
- The labels lost a rule for a radio with focus. Those radios draw no box, so none ever had focus.

| What a reader does | Each row whole | Rows out of view skipped |
| --- | ---: | ---: |
| Another algebra | 60.9, 59.4 ms | 34.7, 34.0 ms |
| The first algebra again | 37.0, 38.5 ms | 23.8, 23.9 ms |
| The tick that shows typed rows | 29.7, 31.3 ms | 24.7, 24.5 ms |
| A key that shows each row again | 21.2, 29.5 ms | 22.8, 23.2 ms |
| A scroll of 400 px through new rows | 3.0, 2.6, 2.9 ms | 9.6, 9.6, 9.5 ms |
| The same scroll once more | 2.9, 2.6, 2.6 ms | 6.5, 6.9, 6.4 ms |

Each figure is the median of one run, in the same browser on the same day. The acts ran 21 times in
each run, up to the end of the next picture. The scroll ran 40 steps in each run, and its figure is
all work of the page for one step.

- A skipped row needs a reserve of height, and a row follows the text size of the browser. A
  `reviewer` read 390 px of width at a text of 32 px. There a reserve in pixels changed the length
  of the page by up to 39%, and one press of `End` stopped short of the end.
- **A clock that stops at a forced layout misleads here.** It read 24 ms for another algebra.
  Chromium gives the rows in view their styles in the next picture, after that clock stops. So a
  time of such a rule runs up to the next picture.
- What would change this: many more rows, or a reader who changes the algebra more often than they
  scroll.

Verified by hand on 2026-12-31. Two builds drew alike in 992 states of Performance at two widths,
and in 159 states of Proposals at three. Each part had the same box, order, colour and mark. The map
held the same elements after 3,110 taps and walks. Its tags stand in another order, and none lies
over another. A planted fault in one rule of each page showed.

Verified by a `reviewer` that day: all 25 pages drew alike at rest, in 5 settings each. Chromium
alone ran all of this, so Firefox and Safari are untested.

Verified by `test_rga4d.nim`, suite `Internal: Pages`. Each `:has()` of the shell, of the map, of
Performance and of Proposals stands on one of five small parts. Each input of Performance stands
before the part that it rules. `drive` counts these acts too (Counts of acts). The elements whose
styles an act works out are as many as before, so a count of them does not show such a rule.

## Shown words

**One table in `words.nim` holds each word that the pages show** (Article XIII.1). A message that
holds no value is one row of `LUT_WORDS_BY_MESSAGE`. A message that holds a value is a
routine, whose `case` over the language gives a whole sentence in each branch. The table has one
column today, for English, as [the issue on the table (#1687)][words-table] asks.

A missing cell stops the build, and so does an empty one. A second language stops the build in each
routine too. The suites hold that each message has a place that shows it, and that no cell holds
markup.

**Each build shows one language, `LANGUAGE_SHOWN`.** The pages are static, so the language is a
constant of the build, and no argument of a renderer. So no renderer can forget it, and none can
show another language in silence. The cost is that a page that switches its language in place needs
the language as an argument of each renderer.

Rejected: the language as an argument now. It adds one argument to about 40 renderers and to each
call of the suites, and each call passes the same value.

**Data is no shown word.** The text of a proposal, a citation, a commit, a date, a formula and the
name of an operation stand as they are. The name of a measure of a claim, as `adds`, stands as the
evaluation gives it. Findings, logs and the control pages stay in the code that emits
them, in English (Article XIII.2).

**An evaluation stores the detail of a claim as fields, and the table holds its words.** Each entry
names its reason, as `cost` or `table`, with the values that the reason needs. The one text among
them is the last line of a compiler or of a program, which is data. So a second language costs its
words alone, and no evaluation runs again. The cost is one message for each reason, so a
new kind of claim adds a message beside its fields.

**The library map draws its words as tokens,** as `@MapInput@`, and `svgWorded` fills each one from
the table. The cost is that the file of the map shows its tokens when a reader opens it alone.
Rejected: English in the file with a check against the table, because then two places hold each
word.

A formula of the map writes its conditions in notation, which every language reads alike. A
condition stands after the formula or under it, as `k = gr 𝐮`, with no "where" before it. `𝐞ᵒ ∈ 𝐮○`
says which part holds a factor, and `● → ○, ■, □` says which parts take the same formula. The cost
is that no word marks a condition as one. The labels that name an operation or an operand, as
`𝐦 onto 𝐧`, are messages, and hold their notation.

Rejected: a message for each formula, since the markup of a formula then stands in the table.
Rejected too: one word "where" as a message, because code then joins pieces of a sentence (Article
XIII.3).

**`drive` finds a word that no table holds.** It builds each page a second time, in a false
language, through the verb `worded`. Each message then stands in brackets and runs longer, by the
steps of `GUIDE.md`, How to show words. Each datum stands between two marks that draw nothing
(`toData`). `worded.nim` reads each page in order, and names each word outside both.

A check of the source was rejected. The code of a page joins tags and words in one literal, and the
class of a style reads there as a word does. The second build takes about 30 s, beside the other
work of `drive`, and serves nothing else (4 cores, 2026-12-24).

**`drive` also finds a box that cuts longer words.** The harness opens each page in the false
language at the narrowest width of each band. It takes the lines of each message as the browser
draws them. It writes each message that leaves its box, at a side or at the foot, and each one that
an ancestor hides. A box that scrolls may hold more than it shows. It also writes each head of a
layer that runs into the card under it.

A control page proves that read. Its message `spilling` stands in a box narrower than its line, and
`cut` in a box that hides its second line. `heading` is a head whose card stands under its first
line. Each must raise a finding at each width. The messages `wrapping` and `scrolling` must raise
none.

A long name in code breaks on a phone, since it widens the page there. No page scrolls sideways, by
a read of 23 pages at 320 and 380 px in Chromium 159 on 2026-12-24. That read left out Performance
and Proposals.

The limits of these checks stand in Known limitations.

**A page names its language twice** (Article XIII.6). The skeleton carries `lang` on its root, and
the shell carries it on the element that holds the whole body. So the language stands where a host
writes a root of its own.

A value that a person reads goes through a routine that takes the language, as `grouped`, `decimal`
and `textRatio` do. A value in a style goes through `fixed` in `shell.nim`, with a decimal point in
every language.

The script of the walker binds its words at compile time, so it carries those words and no table.
They add 3 020 bytes to a script of 205 668, by the length of the script in `build/progress.html` on
2026-12-24.

Verified by the stubs, suite `Internal: Shown words`: the table, the plurals, the longer words, and
the check of words over fixtures of its own. Suite `Internal: Render` holds the verdict on boxes.

[words-table]: https://github.com/mraxilus/delegations/issues/1687

## Render of pages

**`drive` renders every page, and `koch drive` judges the font faces that each page draws**
(`CONTRIBUTOR.md`, Pages and assets). The driver builds the pages once, for the digests and for the
render. It wraps each page in the skeleton that it goes up in, and writes it to
`build/hosted/`. The harness in `tools/drive/` loads each one in Chromium through Playwright, and
opens every `details`. Its collector reads each string that the page draws, with the font stack,
weight and case transform of its element. That covers text nodes, SVG text, placeholders, and the
strings of `content` on `::before`, `::after` and `::marker`.

The collector also reads each `@font-face` rule of the page, and each font face that the browser
does not load. The harness writes what it reads into `build/font-faces/written.json`, in the shape
that `font_stacks.nim` in `curator/overseer/src/` gives. Each rule there names the file of its font
face. The harness writes the bytes of each `data:` source into `build/font-faces/files/`, and names
each file by the digest of its bytes. So `koch drive` reads the bytes that a viewer receives, and
the harness writes each font face once, however many pages ship it. Verified by hand on 2026-10-24:
one run wrote six files, and their names equal those of the six files of the store.

**`koch drive` gives the verdict, and its control page proves the collector in five kinds of
place.** Before it runs `drive`, it writes a control page to `build/font-faces/control.html`. The
collector reads that page as it reads every other page, and the harness writes it as page `control`.
Once `drive` passes, `koch drive` resolves the stack of each string against the font faces of its
page.

It writes `build/font-faces/found.json`, and fails where a font face of the system draws a character
beyond ASCII. It also fails where a string asks a family for a bold that no font face of the family
holds. It fails too where a font face does not load, or where the collector misses a numeral of the
control page. The suite of the resolver, `test_font_stacks.nim` in `curator/overseer`, holds each of
the four.

The project keeps no reader of `cmap` and no judge of font faces. The costs of the resolver are in
the header of `font_stacks.nim`. `koch drive` leaves its control page in `build/font-faces/`, so a
later run of `drive` alone reads it too. Where that folder holds no control page, the harness writes
`written.json` with the pages alone, and the driver prints that it does so. Nothing judges that
file, because only `koch drive` resolves it.

Before it reads, the collector shows every element through one `display: revert` rule. Chromium
styles a hidden element on demand, one at a time, and the docket hides 28 540 of its 31 355
elements. One read of the docket took 65 s that way, and three reads took 1.4 to 1.7 s with the
rule. `Date.now()` in node timed each read, in Chromium 141 on `linux amd64, 4 cores` on
2026-10-04. `display` sets no property of a font, and the 2 623 strings that the docket draws read
identical both ways.

**Each card holds its blocks apart.** Before the collector reads, the harness reads layout, in
`tools/drive/layout.ts`. It opens each `details.card`, then checks each tab that `nav.tabs` offers,
since a card behind another tab draws no box. Two blocks of one card that share a column and stand
closer than 4 px are one crowded pair. The harness writes each pair into `build/crowded.json`, and
`src/pga_benchmark/pages/render.nim` turns each one into a finding at its page:

```text
build/hosted/proposals.html:0: details#change-imports-narrow.card: Blocks of card touch; got `p, p`
at `0 px`.
```

The shell spaces a card by the gap of its grid. A `details` holds each child after its summary in
one box, so that gap stops at the summary. The shell gives each block after the summary a margin
of 10 px, the gap of a card that is not a `details`. Without that rule, 34 pairs on the proposal
list touched, and 17 pages held none.

**A control page of the project proves the layout read.** `drive` builds it through the shell from
`tests/fixtures/control_render.json`, so it ships the same styles as every page. The card `crowded`
sets an inline margin of zero on its second block, and no rule of the shell outranks it. So that
card must raise one finding. The card `spaced` keeps the margins of the shell, so it must raise
none, and it fails where the shell loses the rule.

The verdict holds the control to exactly the cards that it expects. An expected pair that is absent
is a finding, because the read is then blind. A pair that the control does not expect is a finding
too, and so is a control that expects nothing. The harness reads this page for layout alone, so it
stays out of `written.json`. It is no page that the project ships, and `koch drive` would judge it
as one. The fixture lives under `tests/`, since the suites read it as `drive` does.

`koch drive` resolves each character, and the harness does not. On a pair of 2026-10-24, three runs
of the harness over every page and both control pages took 11.4 to 12.0 s. The harness that
resolved each character itself, built from `28c559ae`, took 11.3 to 11.6 s in three runs. Those runs
read every page and the control page of layout. The wall clock timed each run, on `linux amd64, 4
cores` on 2026-10-24. The resolver of `koch drive` is unmeasured, so the pair holds the harness
alone.

Verified by `koch drive` on 2026-10-24, in Chromium 153.0.8010.12, which Playwright 1.63.0 pins.
Every page held no finding, and `found.json` held each numeral of the control page. A run
of `drive` alone with no control page wrote `written.json` with the pages alone, and said so. With
the read of placeholders removed by hand, `koch drive` failed so:

```text
contributor/ronri/pga_benchmark/build/font-faces/written.json: Collector reads text in every kind
of place control page holds; got `U+4E8C` in placeholder of field uncollected.
```

**`drive` types in the search box of Performance, and compares the rows that stand with their
words.** The script ties the words of a row to it by place alone. So a script that is one row out
shows the wrong rows. No suite sees that, since the suites run the rule of the search natively.

On each tab, `tools/drive/search.ts` types six texts with keys, with the typed rows shown:

1. The rarest word of the first row, of the middle one and of the last one, which are three texts.
2. The first and the third of those words at once.
3. Nothing, which brings each row back.
4. The symbol of the first row, then a part of its first word in upper case.

The last text stays in the box while the next tab shows, and while the typed rows hide at the end.
The read fails where a row stands on no tab before the first key. The harness writes each text whose
rows are not those that hold its words into `build/searched.json`. `render.nim` gives one finding
for each such text and fault, since a script that fails keeps hundreds of rows.

The control page holds the same box and script over three rows. One stands whatever is typed, one
hides whatever is typed, and one follows its words. The first two must raise their fault, and the
third must raise none.

- Verified by hand on 2026-12-31, by faults planted in the built page, one at a time. Each one
  failed the read, and the page as built raised none:
  - The words stood one row out, or one row always showed.
  - The box gave no answer, no rule hid a row, or no row came back.
  - Words joined by "or", as one phrase, as whole words, or as starts of words.
  - The script dropped symbols, or did not fold case.
  - The script read only the rows of the tab that shows, or the shell hid rows only beside typed
    ones.
  - One row never showed, or the box took no click.
- Cost: 3.9 to 4.1 s on Performance, by the clock of node over four runs. The whole harness took
  65.5, 65.7 and 70.8 s without the read, and 63.7, 72.8 and 73.7 s with it, in turns. So its spread
  hides the read. All ran in Chromium 159.0.8154.112 on `linux amd64, 4 cores` on 2026-12-31.
- Cost: the words of one row alone can be wrong and pass, as two rows that exchange them. So can a
  script that does not run at load, where a browser restores the text.
- Cost: the read holds a row to its `data-find`, and not to the words that it draws. Suite
  `Internal: Pages` holds that part. The dropdowns stand as they do at rest.

Costs: the read of blocks and the collector read one viewport, the default of Playwright. So a
string, a stack or a block that `@media` changes at another width is unread there. The harness
compares no two blocks that stand side by side, as the columns of a grid do.

Suite `Internal: Render` of `test_rga4d.nim` holds the verdict on blocks, on cards of layers and on
clicks on them. It holds the verdict on taps on the map and on the search box too, and the control
of each. It also holds the widths that the driver takes from the shell, and the command line of the
harness. Suite `Internal: Pages` holds the skeleton, and suite `Internal: Driver` holds one build
for both uses.

Two scripts run: the search box of the docket, `pages/find.nim`, and the walker of the map,
`pages/walker.nim`. Each is Nim, which the driver compiles to JavaScript under the flags of every
build. The compiler is pinned, so each script and the digest of each page still follow those files.

## Render of layers

**Each card of the layers holds what it draws, at each width.** A card of `.layers` has a fixed
height and hides what passes it. So a chip that wraps past its edge shows as absent, and not as
broken. After the read of blocks, the harness reads each card of `.layers` on each tab, at several
widths.

Each width is one past a breakpoint of an `@media (max-width)` rule of the shell. The last is
320 px (`WIDTH_NARROWEST`), the narrowest viewport that the pages lay out for. A wider card in one
band of width wraps no more, so the narrowest width of each band is its worst case.

The driver takes the widths from the shell, in `render.nim`, so a new breakpoint needs no edit of
the harness. The harness writes each card whose child passes its inner edge by more than 0.5 px
into `build/clipped.json`. `render.nim` turns each one into a finding at its page:

```text
build/hosted/proposals.html:0: label.node `P08 Compound tables needs P01, P04 blocks 1`: Box of
layers clips what it holds at `861 px` wide; got `4 px` past edge.
```

The control page holds two cards of layers. The card `clipped` stands 24 px high, under what it
holds, so it must raise a finding at each width. The card `fitted` takes the height of what it
holds, so it must raise none. A width where the control raises nothing is a finding, because the
read is blind there.

Verified by `drive` on 2026-12-18: no page held a clipped card, and the control raised one at each
of the five widths. A mutation by hand holds the read too. With `--card-h: 82px` at 1055 px and
below in `build/hosted/proposals.html`, the read raises P01, P04, P07 and P08 at 861 px. Each is
4 px past its edge, in Chromium 158.0.8127.88 on 2026-12-18. The sample finding above comes from
that mutation.

**A click on a card of the layers leaves the page still, and draws its lineage, no two links on one
line.** The Architect found each fault on #1481. After the read of cards, the harness clicks each
card of `.layers` that selects, on each tab. It clicks at the widest and narrowest width it reads.

It clicks with the mouse, as a reader does. The click lands 6 px inside the bottom right corner of
the card, clear of the link of its citation. The box then clears, and the page scrolls back, before
the next card.

The links that a selection shows change with the layout of the layers alone. A read at all five
widths at `6518adf4a` gave each card one count at 1128, 1056 and 861 px. It gave each card one count
at 380 and 320 px. A box with `display: none` takes no focus at any width, since no `@media` rule
changes it. So the widest width, in columns, and the narrowest, in bands, stand for the rest.

Test `cards are clicked at widest and narrowest width read, one in each layout of layers` holds the
two widths. A layout that a new `@media` rule adds between them goes unclicked.

The harness writes each card whose click scrolls the page by more than 0.5 px into
`build/picked.json`. It also writes each card whose selection shows a piece of a link outside its
lineage. A piece is outside the lineage where neither its `data-solid` nor its `data-dashed` names
the card. It also writes each card whose selection hides a piece whose `data-solid` or `data-dashed`
names it. It reads no piece of a layout that `@media` hides.

It also writes each card whose selection runs links that share no end along one line. Each piece
names each link along it in `data-link`, base first, with a comma between each two. Two pieces run
along one line where both run one way with axes within 1.5 px, and their spans meet or stand within
12 px. Links of one base, or of one card, may share their line by #1481D4, so the read leaves those
pairs out. It also leaves out a pair whose ends a third piece joins, since one line runs through
there. The 12 px is intended, and not measured: past it, the turn of either piece shows between
them.

The read knows no layer, so it does not tell a link that skips a layer from a link of the layer
before. The suite alone holds that the two keep apart (#1481D7).

It also writes each card whose selection draws a short jog. A jog is a piece under 24 px that turns
into a piece of its own link at each end. The jogs that the Architect marked on #1481 ran 10 to 22
px. A script in scratch, `jogs.js`, read them at `6b9af1614` on 2026-12-18. It clicked each card at
1280 px and listed each shown piece under 24 px.

It also writes each card whose selection draws one stretch twice. Two pieces along one line whose
spans overlap by more than 1.5 px count, whatever their links, since their dashes fall out of
phase.

It also writes each card whose selection crosses two links where no gap shows, whatever their ends,
by the rejection of #1481D9. Such a crossing is a horizontal and a vertical piece that cross inside
both, where no piece ends, and no `.hop` covers the point. Two pieces along one link meet where it
turns, so the read leaves them out.

It also writes each arrowhead whose line runs past its base, over its point. It writes each one
whose point stands more than 1.5 px off the near edge of every card at its height. The head is the
`::after` of a piece of class `arrow-right` or `arrow-left`.

It also writes each joint whose square stands open in part, and each joint whose square both its
pieces cover. A joint is where a horizontal and a vertical piece meet, and either of them ends. Its
square is as wide as both lines, centred where their axes meet. A crossing inside both pieces is no
joint.

It also clicks each card a second time where it clicked, and writes each card that stays selected.
Then it clicks the card before it, then the card, and writes each card that leaves another card
selected, or that stays unselected itself. It reads the scroll of each click on the card, and the
largest counts. One card is selected at a time, as #1544D1 rules. The read clicks no twin of a card
as a card, and reads none as a card. The first card shown has no card before it, so the read moves
no selection off another card there.

The read takes the box of each piece, and not the dashes that it paints. So a dashed corner that
starts on a gap would read as covered. Chromium 158 paints a dash at each end of a dashed piece, as
a crop at 8 times scale showed on 2026-12-18. `render.nim` turns each fault into a finding at its
page:

```text
build/hosted/proposals.html:0: label.node `P01 Cayley derivation needs P12 blocks 2`: Click on
card of layers scrolls page; got `956 px` at `1128 px` wide.
build/hosted/proposals.html:0: label.node `P10 Homogeneous scalar needs P04, P12`: Selected card
of layers crosses links with no gap; got `1` crossings at `1128 px` wide.
```

The control page holds a card of layers that selects for each fault, and the card `kept`. The card
`scrolling` checks a box that stands 4000 px down the page, so its click must scroll the page. The
card `straying` shows a piece of a link that names no card, and the card `hiding` has no rule for
its own piece. The card `overlapping` shows two pieces, 40 px wide, of links that share no end, end
to end 4 px apart.

The card `doubling` shows two pieces of one link, one over the other. The card `jogging` draws a
piece of 8 px between two turns of its link. It draws its corners as the layers do, so it raises
its jog alone. The card `crossing` crosses two links of one base, with no gap.

The card `covering` draws a head that a rule pulls over the end of its line. Its point stands at
the left edge of the first card. The card `drifting` draws a head as the shell does, with its point
47 px inside the first card. So each raises one fault of heads alone.

The card `notching` draws a corner whose vertical starts half a line under its horizontal, so part
of its square stands open. The card `stacking` draws a corner whose pieces each run half a line
past it, so both cover its square.

Each card of the control is a radio of one group, with a twin that clears it, as on the Proposals
page. The card `sticking` takes no twin, so a second click keeps it selected. The card `adding`
checks a checkbox out of the group, with no twin, so the card before it stays selected. It stands
last, since the card after it would stay selected beside it.

Each card must raise its fault at each width that the harness clicks at, and the card `kept` must
raise nothing. Each box but the far one has `display: none`, as the shell gives it.

Verified by `drive` at `adb774c27`, in Chromium 158.0.8127.88 on 2026-12-20. It clicked each card
at 1128 and 320 px, and no page raised one. Each card of the control but `kept` raised its fault at
both widths, and the card `kept` raised none.

At `55037a6b9`, with each checkbox at opacity 0, the read of scrolls raises all 14 cards at five
widths, by 897 to 2482 px. At `6b9af1614`, where each link had its own entry, the read of jogs
raised P03, P04, P08 and P14 at 1128 px. The read of crossings raised P04, P10 and P14 at 1128 px,
and P03, P08 and P12 at 320 px. Each ran through `drive` on 2026-12-18. On those pages the read of
pairs raised none, and its control card alone holds the read of pieces outside the lineage.

Costs: a card behind a closed reading draws no box, so the read of cards skips it, and the page of
its proposal holds it. The read of clicks clicks no tick of the table, so a scroll from a tick goes
unread. The suites alone hold the twin of a tick.

Before the reads of jogs and crossings (`dea951653`), the read of clicks added about 24 s to a run
of the harness. A run took 48.6 to 49.4 s with it, and 24.3 to 25.8 s without it. At all five
widths it added about 55 s: a run took 79.1 to 81.7 s with it, and 24.4 to 24.9 s without it. Three
alternating runs of each read the same pages, by the wall clock, on 2026-12-18. They ran in Chromium
158.0.8127.88 on `linux amd64, 4 cores`, a Xeon of family 6 model 207. Those reads and the clicks
of #1544D1 add work, so the cost at `adb774c27` is unmeasured.

The read of cards adds about 5.5 s to a run of the harness. The harness of `7f60146`, with no read
of cards, took 21.3 to 22.2 s a run, and that of `59953e5a0` took 26.9 to 28.4 s. Three
alternating runs of each read the same 21 pages, built with the layers, and both control pages, by
the wall clock. They ran in Chromium 158.0.8127.88 on `linux amd64, 4 cores`, a Xeon of family 6
model 207, on 2026-12-18.

## Home and views

**A home page and three views carry every page,** as the Architect proposed on 2026-10-17. The
Architect named the views Progress, Performance and Proposals on 2026-10-18. Progress shows how
complete the library is, in the library map. Performance shows how far each operation stands from
what it could spend, in the gap docket. Proposals shows what to change next.

**The home page shows every page by its picture, its title and its text,** in the form that all home
pages share (#2008). Each view also has one figure there, read from the files that the view reads.
The table of pages holds no figure, so this project builds its own home page. The cards of the
proposals follow in the order of their numbers, each with the state of its proposal.

**The table of pages in `README.md` is the source of each card and of each title.** `rows.nim` reads
it, and koch names each page by the same rows. `drive` fails where a published page has no row or no
picture, and where a row gives a proposal another state than its `claims.json`. Rejected: the text
of each card in `words.nim`, since GitHub shows the table too, and two copies can drift apart.
The cost: the reader copies a rule of `curator/overseer/src/homes.nim`, for the one form that this
table takes. Verified by `test_rga4d.nim`, suite `Internal: Pages`.

**Each page has its whole path as its title, and shows that path as links above its heading.** So
the list of published pages and the tab of a browser say where each page belongs. A bar on top of
each page holds the path, then the views, and marks the view that the page belongs to. The path
links the page of the repository, that of `ronri` and the home page. It leaves out the page itself,
since the heading names it.

`titlePath` in `shell.nim` gives the title. A hook of koch refuses a call that publishes a page
under another title, or with no link to `ronri`.

**Each page has one picture, `pages/pictures/<page>.svg`,** in the five colours of `ronri` that
`GUIDE.md` gives. Each one draws one idea of its page, in a few large shapes:

- The home page has a part of the library map, as the curator drew it. Progress has boxes that are
  built, derived or missing, Performance has bars from a lower bound, and Proposals has a graph in
  layers.
- P02, P04 and P19 have a multivector with one column for each grade.
- Each other proposal has the one thing that it changes, as a chain that becomes one table.

Each file is its own source, and no program derives it, since the ideas share no rule. A suite holds
each one to its size, its ground and its colours. It also refuses text, and a picture that two pages
share. Only the eye of a model judged what the pictures say, on the built home page (2026-12-28).

The card of the docket counts the operations at the multivector lower bound on multiplies, at the
first algebra of the docket. One figure fits a card, and the docket opens on that algebra.

**The marginalia are a tab of the Proposals page,** as the Architect ruled on 2026-10-17. The
changes and the notes record explorations, as the proposals do. The Proposals page keeps the name
and the URL of the list of proposals, and Performance keeps those of the docket. No verb builds the
marginalia page now, so `pages/published.json` does not name it.

**The library map has a page of its own, Progress,** as the Architect ruled on 2026-10-17. It grows
with the library, so it outlives P01, and P01 links to it. Each box of `pages/derivation-map.svg`
names the catalogue ids that it stands for. A box of a table alone names its constant, as
`CAYLEYS_WEDGES_TRANS.base`.

**The state of each box is read from the library at pin and from the catalogue.** An operation has
a table of its own where a call of `defineOperator` in `pga/operators.nim` names its symbol. A table
alone has one where `pga/cayleys.nim` exports its constant. The library offers an operation that the
catalogue holds at some algebra, as `baseline/static_<algebra>.json` records it. Any other box is
missing, and the page gives it a dashed edge.

**`drive` holds the map to the library at pin.** It fails where the map fades a box that has a table
of its own, or draws solid a box that has none. It also fails where the library builds an operation
from a table that no box stands for. A table that the library exports, and that no box and no
operator names, fails too. A suite holds the committed map to the same rules, so `koch check` fails
first.

The SVG fades each box itself, so the map reads alone, and the check keeps each fade true. The cost:
the table of an operation is read by its symbol, so the unary and the binary dot share one answer.
At pin the library builds both from tables. Rejected: a fade that the page alone writes. A faded
line is a route that the code does not take, and no file states which route a new table takes.

## Derivation map

The library map draws its bars in its SVG, as an underline or an overline, with the mark at size
zero. A bar over a group of signs, as in 𝐚 ∨ 𝐛 = 𝐮̱ where 𝐮 = 𝐚̄ ∧ 𝐛̄, is the decoration alone. The
font face sets an overline near its ascent, so no text stands just above a formula with a bar over
it. No bar spans a subscript, because Chromium breaks an underline in SVG around the ink of ₖ, and
ignores `text-decoration-skip-ink` there. So the conjugate of ⩓ₖ names its group, as in 𝐮̱ where
𝐮 = 𝐚̄ ⩓ₖ 𝐛̄.

The tilde and the hat are spacing marks, ˜ and ˆ, since the font face puts a combining mark beside
its letter. Two advances, of the mark and of the letter, set each over or under its letter. The
tilde under 𝐐 sits lower, to clear its tail.

The map holds thirteen blocks, in the order of the code, under its legend, and each anti table
stands under its base. The homogeneous scalars are the exception. P10 puts them in
`pga/scalars.nim`, which imports `pga/operators.nim`, where the norms stand. But the map builds
downward, and the radius norm takes their root, so they stand above the norms.

The conformal properties take a block apart from the properties, although the code keeps them in one
group. The lines of ∧, ∨ and ☆ reach both parts. Each layout of one block that a search by hand
tried crossed these lines at least 4 more times. The search ran on 2026-12-06, and holds only for
the layouts that it tried.

The block of homogeneous scalars holds twelve functions of the pair s𝟏 + t𝟙 under each product. It
also holds ε², the square of 𝟙, and P10 writes in it each function that it derives from no other
function, except the power. Eight functions are those of Lengyel's `DualNum`. Table 3.4 of the book
adds the power and the three hyperbolic functions, as the Architect ruled on 2026-12-07, and P10
holds all twelve. One box holds the form of a function under ⟑ and its form under ⟇, and its line
carries the first form. `defineAnti` derives the other form by the swap of 𝟏 and 𝟙, so no line
stands for it.

Each box of the block names its functions in the snake case of their names in P10, as `inverse
inverse_anti`. The division is the exception. P10 names it `/`, so its box takes the word `divide`.
The catalogue holds none of them at pin, so each box is faded, and so is ε².

Each formula of the block names its operands 𝐮, 𝐚 and 𝐛, as the Architect ruled on 2026-12-07. The
root names its parts p and q, as P10 does. The line of the inverse root carries (p𝟏 + q𝟙)⟑⁻¹, the
inverse of the root. That box takes lines from the root and the inverse alone, so ε² is not in its
formula.

The power takes a whole exponent n, as the Architect ruled on 2026-12-08, and the note of the block
says so. P10 builds it by repeated squaring under ⟑, so its line comes from ⟑, and no line from ε²
reaches it. Its box stands at the top left, where that line crosses no other line, since the
Architect asked for few crossings.

A line from ⟑ to a box under ε² would cross the line from ⟇ into ε² on the right. On the left, it
would cross a line into sin, cos or the tangent. Reading of the drawing holds these two claims, and
no check does, since the suite counts the crossings of the drawn map alone. Rejected: a line round
the outside of the line from ⟑ into the tangent. It needs a wider cell ⟑, and it runs in the margin
of 14 units at the left edge of the block.

Each box holds the notation of its operator, as Lengyel writes it, and the line into it carries its
formula, as in Lengyel's figure. Where the book writes an operator only as a formula, the box holds
the symbol of the library, as ∧★ for the bulk expansion. The Architect ruled so on 2026-12-06. No
box holds a name, as the Architect ruled on 2026-12-07. Rejected: the name of the operation, as
central projection, which no notation holds.

The library makes the symbol of a composite operator from the symbols of its formula, in order. So
the central projection takes ∨∧★, and its line reads 𝐦 onto 𝐧 = 𝐧 ∨ (𝐦 ∧★ 𝐧). The header of
`pga.nim` lists the four symbols of the projections. Its code declares their named functions, as
`projectCentral`, and no operator. The transform by motor takes ⟇⟇~∘ by the same rule, and the
transform by flector takes -⟇⟇~∘, because its formula opens with the negation. A symbol of ⟇ takes
22 px, since the font face draws ⟇ small.

`checkNotation` finds a box that holds a name, alone or beside symbols. A name is a run of four or
more Latin letters, one above the abbreviations of Lengyel, as att and cos. A closed list,
`NAMES_BOOK`, holds the functions of the book with four letters, as sinh, and the check passes them.
A list passes only the names that it holds, where a longer run would pass every word of four
letters, as norm. No test holds the order of the symbols, and a placeholder test reports that gap.
Verified by `test_rga4d.nim`, suite `Internal: Library map`.

Under the line stands the function that builds the table. A composite operator builds no table, so
its line carries no function. Each formula stands inside the group of its route. `checkEquations`
finds a route whose formulas hold no `=`, a formula outside every route, and a label with no closing
tag before the next text. It reads the `=` alone, so reading holds that a formula names each box
that its route uses. Verified by `test_rga4d.nim`, suite `Internal: Library map`.

A box from elsewhere is a cell of a dashed box, filled in the colour of its kind, so that no line
leaves its block. Brown text holds in RGA alone and blue text in CGA alone, so that no formula names
its algebra. The two colours are shell tokens for code, so they follow the theme.

Each box takes its own line from each box that it uses, and no two lines join or fork, as the
Architect asked on 2026-10-17. Each line turns at right angles. The formulas take the form of the
maths, as Lengyel writes them. So a unary operator, such as ★ in 𝐮★, stands after its operand. An
interior product is a product with a dual, so 𝐚 ∨★ 𝐛 = 𝐚 ∨ 𝐛★ is the formula on its line. The code
puts a unary operator first and spells ∨★ as one operator, as Nim needs, and the box takes that
spelling.

Each block takes the boxes of other blocks in dashed boxes above the boxes that they feed, and it
builds downward from them. In most blocks the dashed boxes stand on the top row. In the interior
products, the metric and the transitional products stand lower. The lines from the bases then pass
above them, and cross fewer lines. The cost is a block whose inputs do not stand on one row.

The boxes from one block share one dashed box, with a cell for each box, as the Architect asked on
2026-10-17. A separate line leaves a dashed box for each box that uses that block. A box of the same
block is never in a dashed box, since its own line reaches it.

The dashed boxes stand in the order of the blocks, unless another order crosses fewer lines, as in
the measures. The Architect asked on 2026-12-06 for few crossings, so inside a dashed box the cells
stand in the order that crosses the fewest lines. The cost is that the dashed boxes do not show the
order in which a block derives its boxes. Where many lines leave a cell, the cell is wider, so that
its lines leave the cell at least 12 units apart. The cost is a top row of uneven cells.

Each box that the formula of a route uses takes a line into that route, as the Architect ruled on
2026-12-06. That holds also where the route reaches the box through another input. So the
antisupport takes a line from ∧ as well as from ∨, though ∨ derives from ∧ in the map. Its formula
is 𝐮∪ = 𝐮 ∧ (𝐞̄ᵒ ∨ 𝐮★). A reader then checks the lines of a route against its formula alone.

A line that crosses another line passes over it. A hop, a short path in the colour of the page,
makes a gap in the line under it. The Architect also asked that crossings stand apart and away from
elbows. So each crossing stands at least 40 units from each elbow and end of both its lines, and 60
units from each other crossing. Both figures are set by eye. 40 is more than the height of most
boxes, 34, so that a hop does not read as part of a turn or an arrow.

`checkCrossings` holds each crossing to its hop and to both figures. It also finds a hop on no
crossing, two lines along one another on one axis line, and a line off axis. The Progress page
counts the crossings. Verified by `test_rga4d.nim`, suite `Internal: Library map`.

The Architect ruled on 2026-12-07 that the lines of one route run side by side where that adds no
crossing. So two lines of one route that come from one side enter one side of their box, as into ∘,
⩔ₖ, ‖𝐮‖⊘ and d(𝐚, 𝐛). Where the lines of a route come from opposite sides, as in the projections,
each keeps its own side. The cost is that no check holds the rule, so reading holds it. Rejected: a
second line on top of 𝐮̱, where the corner of the box leaves no room beside the line from ∧.

The map holds 9 crossings. The transitional products hold 2, the interior products 3, and the
homogeneous scalars none. The properties hold 2, and the conformal properties 2.

In the transitional products, ∧, ∨ and 𝐮̱ each feed both ⩓ₖ and ⩔ₖ, and their cells share the top
row. The top row, those three cells and both boxes then form a K₃,₃, so one line crosses another.
The line from ★ into ⩓ₖ crosses one more.

In the interior products, ∧ and ∨ each feed one product with ★ and one with ☆, four products in
all. The duals ★ and ☆ share one dashed box, so one line from the bases crosses another. On the side
of ★, the transitional products feed the bulk contraction and the dot. On the side of ☆, they feed
the weight expansion and the antidot. So one line that leaves 𝐆 crosses the line from ⩓ₖ into the
bulk contraction. In the same way, one line that leaves 𝔾 crosses the line from ⩔ₖ into the weight
expansion.

In the homogeneous scalars, no line crosses another. The tangent takes lines from ⟑, sin, cos and
the inverse, and its line from ⟑ runs down the left edge of the block. The hyperbolic tangent takes
one line from ε², as sinh and cosh do, since P10 derives it from no other function. That line
leaves the right side of ε², above the lines into sinh and cosh. It runs down inside the line from
⟇ into the division, so it crosses no line.

In the properties, the support and the antisupport each take ∧, ∨ and one cell of the metric. So
their lines interleave on the top row. The line from ∧ into the antisupport crosses the line from ∨
into the support. The line from ★ into the antisupport crosses the line from 𝐞ᵒ into the support.

In the conformal properties, the carrier feeds the container and the partner, and the container
feeds the partner. The cocarrier takes 𝐞∞, ∧ and ☆, which reach these three boxes from three sides.
So the line from ∧ into the cocarrier crosses the line from 𝐞∞ into the carrier. The line from ☆
into the cocarrier crosses the line from ∨ into the partner. The route of the library and the
faded route, which nothing builds, share that line.

A test holds each block to its count, and every other block and each gap between blocks to none.
Each count is the fewest that a search by hand found, and no proof shows that a layout under these
rules cannot cross fewer lines. Verified by `test_rga4d.nim`, suite `Internal: Library map`.

The last three blocks hold the measures, the projections and the motion operators. Of the
operators that Lengyel gives, the map adds the flector, the distance and the angle, as the
Architect ruled on 2026-10-17. The exponential, the logarithm and the square root of a motor are
not on it. The map also leaves out the motor that moves one object onto another, and the dilation
and the transversion of CGA.

P01 lays out every Cayley table of the library. P08 builds on it and on P04, and P03 builds on P01,
P04 and P08. The map shows how complete the library is, and a faded box is an operator that the
library does not hold yet. Other proposals count only the tables that the library builds. When the
library adds a table, each proposal that it concerns takes the new table into account.

The metric shows as its matrix in each algebra, with ellipses for the rows that repeat. The map
writes the origin as 𝐞ᵒ and infinity as 𝐞 with ∞ raised, so that neither reads as 𝐞₀ or as
another basis vector. A comma or a word parts two formulas or two signs, so the sign ∙ in the map
is always the dot product.

## Map routes and heads

The map gives every route to a box that holds at pin, and each route is one group of lines. A solid
line is the route that the library takes. A dashed line at full opacity is a route that a suite of
P01 alone builds. That suite checks it against the table of the solid line. Its group names that
test, and `checkRoutes` finds each name that the change of P01 does not hold.

A solid faded line is the route that the library intends into a box that it lacks. A dashed faded
line is a route that nothing builds. A faded box is an operator that the library does not hold, and
a faded cell feeds faded lines alone. The Architect set these kinds on 2026-12-06, and the goal with
them: nothing faded, and one solid route into each box.

`checkRoutes` holds each box that the library holds to one route that the library takes. It holds
each box that the library lacks to one route that the library intends, even where no line reaches
the box. No test reaches a box that the library lacks, since no table there can be checked. The
Progress page counts the routes of each kind. Verified by `test_rga4d.nim`, suite
`Internal: Library map`.

The head of each line says which routes take it, as the Architect ruled on 2026-12-07. A filled head
ends a line that the main path takes alone: the route that the library takes, or the route that it
intends. A hollow head ends a line of a route that a test builds or that nothing builds. A half head
ends a line that two routes share. The head of a route that is wrong at pin is red. The dashes and
the fading stay, so that the style of a line still says who builds its route.

Where two routes into one box take a line from one cell, the map draws that line once, in the route
that the library takes. The other route names its id in `data-shares`, so the lines into ⩔ₖ, ‖𝐮‖⊘
and ⊞ are shared, and the map holds 138 lines. `checkHeads` finds a line drawn twice, and a route
that shares its own line, a line into another box, or one line twice. The cost is a larger head,
from 6 to 7 units of its marker, and a half head of about 9 units reads best zoomed. Rejected: a
second copy of the line under the first, which the reader cannot see and `checkCrossings` finds as
an overlap. Verified by `test_rga4d.nim`, suite `Internal: Library map`.

A red line is a route that the library takes wrongly at its pin. Its group names the test of the
authority in `data-wrong`, as Equation 4.45 for the radius norm. The route is wrong while the suite
of the library skips that test whole, with `skip()` as the first statement of the test. A comment
can follow the skip. A test under `when` holds under some metrics, so it is no whole skip.

When the library holds the test, `checkWrong` names the stale mark, and the red stays until a hand
takes the mark out. Only a route that the library takes carries the mark, and `checkWrong` names a
mark that stands on no route, since it draws nothing. The box of a red route keeps the state that
the library holds. It also takes one route that the library intends, which shares the red line. The
Architect ruled so on 2026-12-07, since the step down from the square is what fails.

The cost is a mark by hand. A test that the library skips colours no route until the map names it.
Rejected: a red box, since the library holds the operator, and only the route into it is wrong.
Rejected: a mark by hand that no check reads, which stays red after the library fixes the route.
Verified by `test_rga4d.nim`, suite `Internal: Library map`.

The library intends the route of P10 into the radius norm, ‖𝐮‖⊘ = ⟇√‖𝐮‖⊘², the root under ⟇ of its
square. At pin the library takes a float root of the antiscalar coefficient, and that route is red.
The box is composite, and both routes share the line from the square, so its head is half and red.
Where the square is negative, as for an imaginary object, that root is NaN. The root under ⟇ gives
a value on 𝟏 there, where ε² = −1 holds. The suite skips Equation 4.45 under the TODO "Implement
correct versions of dual number operators".

The library declares the center norm with no formula, so its intended route takes 4.43 of the book:
‖𝐮‖⊙ = √(‖𝐮‖●² + ‖𝐮‖□²). Its root is the real root of the sum of the coefficients, which suite
`Wiki: Center norm` holds against Table 4.13. So the route takes no line from ⟑√ or ⟇√ of
homogeneous scalars. A quiet note on the line says that the sum adds a coefficient on 𝟙 to one on 𝟏,
as the Architect ruled on 2026-12-07. Rejected: ⟑√ of the homogeneous sum, since by hand ⟑√(3𝟏 + 𝟙)
is about 1.755𝟏 + 0.285𝟙 where Table 4.13 gives 2.

The root lands on 𝟏, as the Architect ruled on 2026-12-07. The book, read on 2026-12-08, gives that
root no unit. Its page 197 defines 4.43 as the hypotenuse of a right triangle, whose sides are the
round bulk norm and the flat weight norm. Tables 4.12 and 4.13 print each norm as a bare value. The
book writes a unit only for the radius norm, since 𝐮 ∘ 𝐮 = r²𝟙 there (4.45).

So the unit comes from the [Mathematica package][geometric-algebra] of Lengyel. It takes the root of
the dot product of 𝐮 with its conformal conjugate. That conjugate negates each basis element that
holds e₅, and keeps the rest. The dot product lands on 𝟏, and its root stays there
(`ConformalAlgebra3D.wl`, lines 678, 694 and 703, at `473a801`, read 2026-12-07).

The repository also stores a table in `Conformal-3D-Tables.nb`, section Norms. That table prints 𝟏
on the center norm of each object, and 𝟙 on the radius norm. `CenterNorm` computes that table, so
both rest on one routine. No test holds the unit, since suite `Wiki: Center norm` holds the
coefficient alone. Cost: the unit rests on the code of the author, since the book gives none.
Rejected: 𝟙, since no source that a delegate read puts the center norm there.

The cocarrier as the carrier of the antidual, (𝐮☆)⊟, has no test yet, so its route stays dashed and
faded. The library does not hold the angle, the distance, the motor or the flector. So the route
into each of them is the route that the library intends. A dashed route that holds in RGA alone has
its formula in brown.

## Selection on the map

**A tap on a box of the map lights its lineage,** as
[selection on the Progress map (#1514)](https://github.com/mraxilus/delegations/issues/1514) asks.
A main route is a route that the library takes or intends (#1514D2). A box up the lineage is one
that the selected box uses, itself or through other boxes. A box down the lineage is one that uses
it so. The rest of the map dims. A tap on the selected box, a tap off every box, or `Escape` clears
the selection.

**Each member of the lineage takes a tag of its hop** (#1514D1 and #1514D5). The hop counts the
lines from the selected box along the lineage, as ↑2 or ↓1. The tag stands at the top right corner
of a box, and under a cell. The selected box takes no tag. A cell is a copy of a box in a dashed
box, and it takes the hop of its box. A cell lights only where a lit line leaves it (#1514D3).

A line lights where both its ends hold a hop, with the selected box at hop 0, and both ends stand on
one side. On the upper side, it runs from an upper member into an upper member or into the selected
box. On the lower side, it runs from the selected box or a lower member into a lower member. A line
from an upper member into a lower member stays dim, since it passes the selected box by. `isLit` in
`hops.nim` holds this rule. Verified by `test_rga4d.nim`, suite `Internal: Lineages`, over each
line of each lineage of the map.

**The build derives each lineage, and the page carries it** (Article II.2). `links` in
`completion.nim` reads each main line whose ends meet a box or a cell, by the test of `isOn`.
`lineage` in `lineages.nim` walks those links breadth first, up and then down. `svgLineages` writes
the lineage of each box into its `data-hops`, in the order of hop, then top, then left. It also
writes the name and the block of each box, and the ends of each main line, with the cell that it
leaves.

Cost: these attributes add 38,771 bytes to the map of 83,732 bytes. The figure is `svgLineages` at
`9d0462a3f` over the map, which is the same since `eb572e53d`, measured on 2026-12-22. Rejected: a
walk in the script, which would hold the rule in JavaScript alone, where no suite runs it. Verified
by `test_rga4d.nim`, suite `Internal: Lineages`: each member holds the selected box at its hop
negated, and a round trip gives the map back.

**Each box holds an id, and each cell names its box** (#1514D4). A box takes the id
`map-box-<name>`, and a cell names that id in `data-box`. `checkIds` finds a box with no id under
that prefix, and two boxes with one id. It also finds a cell that names no box, and a cell whose
title does not fit the box that it names. The origin and the horizon share a title, so reading holds
which of them a cell names, as the bar over 𝐞ᵒ shows. Verified by `test_rga4d.nim`, suite
`Internal: Library map`.

**The walker grows in place at the foot of the view** (#1514D7 and #1514D8). It is a bar with ↑ at
its left end and ↓ at its right end, and each arrow walks one hop. The label between them gives the
hop, and counts its boxes and their blocks, as `↓1 21 in 10 blocks` (#1514D11). A tap on the label
opens each name of the hop, by block, and a tap on a name rings its box. Rejected: a label that
names each block, which took 6 lines on a phone.

**An arrow goes to the box of the next hop nearest the box that it leaves** (#1514D12). `nearest` in
`hops.nim` measures from centre to centre, in units of the map. It takes only boxes on the side of
the walk, so ↓ takes a box below, and a box on the same row counts. Where no box stands on that
side, it takes the nearest of all. A tie goes to the first box in the order of `data-hops`. Verified
by `test_rga4d.nim`, suite `Internal: Lineages`, over each walk of the map.

**Each tap keeps its box in the room above the walker** (#1514D10). The room runs from 8 px under
the top of the view to 8 px over the walker, inside the scroll box of the figure. `shift` in
`hops.nim` scrolls nothing where the box stands inside the room. Otherwise it centres the box, or
aligns its start where the box is larger than the room. The window scrolls on the vertical axis, and
the figure on the horizontal axis. The scroll is smooth, and instant where the reader asks for less
motion.

Rejected: `scrollIntoView` to the centre of the whole view, since the walker covered the box when it
grew. Verified by `test_rga4d.nim`, suite `Internal: Lineages`, over each span of box and room.

**The script is Nim, `pages/walker.nim`, compiled to JavaScript** (#1514D6). It holds the wiring of
the page alone, and its rules are in `hops.nim`, which the suites run natively. Cost: the script is
224,278 bytes, against 28,925 bytes for the search box of the docket. Tables of type information
take about two fifths of it, most of them for types of the DOM. The figures are `build/walker.js`
and `build/find.js` at `dfc54cf12`, under `-d:release`, read on 2026-12-31. A frame holds its
element, and a handle into one list of elements might cut those tables (unmeasured).

**The first tap reads the map, and no later one searches what lights.** `readMap` lists that for
each box, cell and line, so a tap marks elements. A tap on a text still compares its place with each
box. At load, that read would delay the opening by about 10 ms.

**A tap lays the page out twice.** The width of a tag follows its text, and only a layout gives it.
So `drawTags` draws every tag, then measures every tag, then places every tag.

Rejected: each tag measured as it is drawn. One tap on the box with the longest lineage then laid
the page out 135 times. The guard of tallier counted both, in Chromium 159 on 2026-12-31.

**`drive` taps the map as the host serves the page.** At the widest and the narrowest width that it
reads, and a height of 664 px, the harness taps each box. It scrolls the box to the foot of the view
first. Then it walks up to the first hop, opens the names, taps each name of each hop, and walks
down to the last hop. After each tap, the ringed box must stand inside the view above the walker, to
0.5 px, but the margins of 8 px go unchecked. A tap on a box or a name must ring that box,
and `Escape` must clear the selection.

The control page holds a box at the foot of the page, which no scroll lifts over the walker. It also
holds a box that names another box as a cell does, so a tap on it rings the other box. Each must
raise its fault at each width. Cost: the harness asks for less motion, so a smooth scroll goes
unread. Chromium alone runs the check, so WebKit, the engine of Safari, is untested. Verified by
`test_rga4d.nim`, suite `Internal: Render`, and by `drive` at `f58a6c9d7` in Chromium 158.0.8127.88,
on 2026-12-19.

## Proposal pages and code

**Every proposal page has one shape, argument first, as the Architect ordered on 2026-10-16.** A
card opens it: what the proposal is, is for and costs, what it needs and blocks, and its verdicts.
The card ends with the neighbourhood of the proposal, as Layers of proposals gives. Then five
numbered sections follow: Problem, Idea, Alternatives, Costs and Open decisions. An appendix
holds Code and Evidence, so the reader meets the idea and its cost before what checks it.

**Each fact stands once.** The page generates the dependencies, the verdicts, the code and the
measurements, so `proposal.md` restates none of them. Its summary is three labelled paragraphs,
and its sections are the five, then Landing and Evidence notes, each once, in order. `drive`
names any file that departs from it. Rejected: free headings for each proposal, which read
unorganised and said each figure up to three times.

**A link in `proposal.md` takes the inline form, `[text](address)`.** The renderer reads inline
links alone, so a reference link or a footnote shows as raw text. The parser of proposals names
each line that defines one, in a paragraph or a list, and `drive` reports it. The first `]` of the
line closes the label, so a line that opens with an inline link defines nothing. A finding in a
list names the line that the list opens on, since a block keeps no line of each item.

Verified by `test_rga3d.nim` and the other stubs, suite `Internal: Proposals`. The six old
definitions of P11 give one finding at each line, and five lines that define nothing give none.
`change.md` and the notes take no such check, so a reference link there still shows as raw text.

**Evidence condenses what the evaluation moved, as the docket draws it but static.** Per algebra,
one row stands for each function that moved: its multiplies, bytes moved and time, each a bar of
the proposal over pin. The axis runs from ×1/16 to ×16, so a bar left of the line is a gain. An
operation within the spread is counted, and a helper that moved is named. The proposal stands
with its bases applied, and the page says so.

**A proposal shows its code one block per file, folded, as the Architect asked on 2026-10-16.**
Inside, each definition that the change adds, removes or changes shows its signature and doc
comment, and folds its body. A definition is a routine, a member of a section, an import, a test
or a statement, at top level or under `when` and `suite`. Two versions pair definitions by
context, kind and name, same head first. Lines in no definition follow as other lines.

**An edit that no longer fits the library at pin still shows its code.** A whole-file replacement
whose digest the file that the change finds lacks stands against that file. Its tally reads "digest
moved", and a note names both digests. So its diff also holds each change to that file since. A
quote that the file does not hold once shows as written, with no line numbers, under its count.

`drive` names each misfit of an active proposal, and none of a frozen one, which applies at no pin.
So a deferred or an implemented proposal keeps its code on its page as the pin moves. Rejected: a
diff against the file that the digest names. Each build that `koch check` runs would then need the
history of the library, and not the pinned checkout alone.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Edits`.

**The marginalia tab shows each edit as a diff of lines, open, under a list of the files it
touches.** Each line carries its number in the file as the edit finds it. The earlier edits apply
first.

A run of unchanged lines longer than twice the context of 3 folds to its count. So a whole-file
replacement, as P01 makes, shows its hunks and not the whole file. The diff is a longest common
subsequence over the lines between the head and tail that both sides share.

The summary of each edit names the file and line, and the lines it removes and adds. It lists the
signatures of the routines, tests and suites that the edit defines, with no body, pragma or
comment. A whole-file replacement lists only the signatures that the file it replaces lacked. An
edit that defines none names the routine that it sits in, and an edit at top level names none.

**A fence of Nim marks its keywords, declared names, doc comments, comments, literals and
pragmas.** So a signature reads apart from its doc comment. Keyword, name, doc comment and literal
each take a colour token of their own. Each holds 5.4:1 or more on the code ground in both themes.
A comment takes the muted ink, and a pragma takes the second ink.

The marks read one line at a time, so a string or a comment that spans lines marks wrongly. No
fence here holds one. Each fenced line flows inline and ends at its newline, so no line doubles
and a copy keeps each line.

## Library head

**The verb `head` holds the pin to library head.** It reads the head of the library repository
with `git ls-remote`, and compares the tree of the library directory at head with its tree at
pin. A commit elsewhere in the repository changes nothing measured, so the check compares trees,
not commits. Where the trees agree, it exits 0. Where they do not, it prints its finding and
exits 1.

**`drive` holds every measurement and file to the pin.** Each baseline and each evaluation must be
taken at the pin. Each evaluation must carry the digest of its edits as they are now. Each change
and proposal must apply at pin, and each note must find its quote.

**`restamp` moves a timed record to a new pin where its C is the same.** Each runtime baseline,
the sweep and each algebra of an evaluation name the digest of the C that their timed builds
emitted. The digest leaves out the commit of the pin, since the build writes that commit into its
documents. `restamp` compiles the same builds at the pin. Where each digest holds, the record moves
its stamp to the pin, keeps its times, and names the commit it was timed at. The same C on the
same compiler and flags makes the same machine code, so the times stand.

An evaluation is tried again with its times kept, so its suites, counts and claims are taken at
the pin. Its `taken` keeps the date and the machine of those times. So a claim, a build round among
them, can be later than its `taken.date`. The suites of the library hold line numbers in their C,
so `restamp` cannot keep them.

A record whose C differs is a finding, and `bench`, `sweep` or `evaluate` takes it again. Each
evaluation timed at `d9be8ae` predates digests, and carries the digest of its builds at its own
pin. The Architect chose this rule for a head that moved only comments and form.

**The digest reads C alone, at any path.** Nim folds the path of a module into the hash in the
name of each type. The digest names each run of 20 to 32 letters and digits after `__` by its
order of first appearance. A full build also writes the command of the C compiler, with absolute
paths, at the head of each file. The digest leaves that header out, and a build that stops at C
writes none. So any checkout takes one digest, from either build.

The body of each type stays in the digest, so a type that changes shape still moves it. A copy of
the tree at a second path emits 181 such runs in the bench at rga4d. Some are module names, such
as `pureZcollectionsZtables`, which read the same at each path. Read with names by order, the C of
the copy matches the first, file for file. The sweep, built in full, takes the digest of its C
alone at each of five dimensions.

Rejected: a new timing of each record at such a head. The binaries are the same, so new times
would record the drift of this host alone, ×1.19 to ×1.27 between days at rga4d. Cost: `restamp`
compiles each evaluation at each algebra, and runs its suites and claims again.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Head`. It holds the order of
files, and the commit left out of the digest. It holds a type hash and the header of a full build,
which move no digest. It holds a move on equal digests alone, a digest taken at its own pin, and
the first commit timed at. Suite `Internal: Gaps` holds the list to name that commit.

**`drive` holds the checkout to the pin.** Any edit under the library directory of the
checkout is a finding. The checkout is under `dependencies/`, which git ignores, so a tool
that runs over this project reaches it too. A quote would then match text that the pin does
not hold.

**A read of the library refuses a checkout that holds no Nim file.** A page quotes each edit
with its lines and the signatures around it. An empty read would render each edit without them,
and nothing would fail. The refusal names `nim r koch fetch-deps`, which restores the checkout from
its lock. Verified by `test_rga4d.nim`, with a missing checkout and an empty one.

**No merge waits on `head`.** Its verdict moves with the library and not with this project.
So `drive` and the suites read no head, and they give the same verdict on the same code
(`CONTRIBUTOR.md`, Tests are paramount). The `head` workflow runs the verb daily, and keeps one
issue open for this project while the pin lags. Following head stays the choice of this
project, and the README lists the steps. Cost: the pages can show a library one day behind its
head.

Verified by `test_rga4d.nim` and the other stubs, suite `Internal: Head`: tree against commit,
stamps, digests of edits, the publications and the README. Suite `Internal: Driver` holds `drive`
to read no head, and the verb `head` to report what `checkHead` finds.

## Dependencies

**The PGA library is a pinned dependency, and never a copy.** It lives in [replications],
which carries no nimble file and holds the library three directories inside it. So the
requirement in `pga_benchmark.nimble` names the repository by URL and commit. `atlas.lock`
records the resolved commit `681633c6aa369902092d157e0cfa48ca1a4f6f39`, and `nim.cfg` names
the subdirectory that Atlas restores it to.

That commit is the head of the library on 2026-12-24, as the standing instruction of the
Architect asks. Both projects are under the Prosperity Public License 3.0.0. Rejected: a copy
of the library in this tree, which Article XI.3 forbids.

**A pin moves by hand, in the nimble file and in the lock alike.** Both must name one commit, since
a person reads the pin in the first, and each build restores it from the second. Verified by
`test_rga4d.nim` and the other stubs, suite `Internal: Head`.

Atlas does not take this pin from the requirement. The library carries no nimble file, so
`atlas install` finds no release that fits, and leaves a new clone at the head of the repository.
`atlas pin` then locks the commit that stands in the clone at `dependencies/replications`, or no
commit where that clone is absent. It also writes that directory into the lock. A build that
restores from such a lock finds no `pga`, since `nim.cfg` names the directory that the committed
lock holds, `dependencies/replications.mraxilus.gitlab.com`. Verified by hand in scratch copies on
Atlas 0.14.7 and 0.16.3, and the failed build on 0.14.7 alone, on 2026-12-22.

**Tallier is a pinned dependency too.** It is the profiler of this repository, in `curator/tallier`,
under the Prosperity Public License 3.0.0. `atlas.lock` records the commit
`49140aefc6367d9301ac1fac6248d9cdd03a9828`, the merge of #2097 on 2026-12-31. At that commit,
`batches` reads each count as it did before.
`batches.nim`, `tools/verbs.nim`, the probes and the suites import it. Cost: Atlas clones the whole
repository for it, 94 MB on 2026-12-25.

Atlas 0.16.3 does not take this pin from the requirement either. The library stops its resolver, so
`atlas install` leaves the clone of tallier at the head of `main`, and renames the clone of the
library. Verified by hand, on 2026-12-25. So the pin moves in these steps:

1. Write the commit into `requires "tallier#<commit>"` of `pga_benchmark.nimble`.
2. Check that commit out in `dependencies/tallier`, and run `atlas pin`.
3. In `atlas.lock`, write `replications.mraxilus.gitlab.com` back as the key of the library and in
   its `dir`. Rename its clone to that name too.
4. Run `nim r koch test contributor/ronri/pga_benchmark`, then `nim r tools/build.nim batches`. A
   finding there is a change of what tallier reads.

**The compiler is pinned by release**, Nim 2.4.4, which every project of this repository uses.
Release 2.4.0 is the first whose lexer holds the seven operators that the library spells, which
nim-lang/Nim#26074 added. Nim 2.2.14 holds none of them.

Nim 2.4.4 emits other C than Nim 2.4.0, in the standard library and in one dense form of the bench.
On 2026-12-24, each count of `baseline` at the pin read as it did under Nim 2.4.0 at `7ef9f4d`, at
the four algebras. Only the lines of that form and of one lookup differ. The digest of a timed
record covers all of its C. So a move of the compiler still takes each timed record again.

The stored copies in the lock of the nimble file and of `nim.cfg` are kept byte-identical to
the committed files, which the static pass checks.

**`package-lock.json` pins the Node tools, and git ignores their checkout.** The project commits
`package.json` and `package-lock.json` with the versions that `dance_ontology` pins.
`typescript` 7.1.2 type-checks the harness, and `@playwright/test` 1.66.1 drives Chromium. Both
are Microsoft's, under Apache-2.0. `@types/node` 22.20.8 is DefinitelyTyped's, under MIT, and
types the Node surface that the harness reaches. The `license` field of each entry in
`package-lock.json` gives these licences.

**Chromium is the build that Playwright pins, or the one that `PGA_CHROMIUM` names.** The lock
fixes `@playwright/test`, and that version fixes the revision of the browser. `drive` fetches it
with `npx playwright install chromium`, and keeps the one that `PGA_CHROMIUM` names instead.
Playwright publishes no checksum, so the pin is a version and not a digest.

**The Terathon Math Library was read, and not used.** The C++ library of Eric Lengyel at
[terathon] is MIT licensed, copyright (c) 1999-2024 Eric Lengyel. `TSRigid3D.h`,
`TSMotor3D.h/.cpp`, `TSFlector3D.h/.cpp` and `TSConformal3D.h/.cpp` were read to cross-check
the forms and counts derived here. No line of it is in this project. The reference is Nim,
written from the book and the library, so no notice is required, and this paragraph is
attribution rather than licence.

## Figures

**Every figure at the pin lives in a file that a verb writes, and the record copies none.** The
static counts are `baseline/static_<algebra>.json`, from `baseline`. They are exact for this
compiler commit, with loop trips weighted. The runtime medians are
`baseline/runtime_<algebra>.json`, from `bench`: five alternating runs of 40 rounds over 1024
objects, in nanoseconds for each object. Each file names its date, machine, commits and flags
under `taken`. At the pin they are from 2027-01-01 on `linux amd64, 4 cores`, a Xeon of family 6
model 167.

`gaps.md` and the docket show each gap of the pin from those files, and `show` prints the C and
the machine code of one function. The times of the point forms of Lengyel's code are
`baseline/unitized.json`, from `unitized`. The figures of each proposal before and after its edits
are in `evaluations/<name>.json`, and its page shows them. Allocation is zero on every measurand in
every implementation, with the gauge live, as the runtime baselines record. Scaling across
dimensions is in `baseline/sweep.json`, from `sweep`, by hand. It holds five alternating runs of
each algebra from rga2d to rga6d, each 40 rounds over 1024 objects.

A figure of a run by hand, dated from 2026-11-26 to 2026-12-24, comes from the library at commit
`7ef9f4d`, unless its text names another commit.

**Generated operators write each zero element, and hand-written functions leave theirs to the
default fill.** A generated operator writes every element as a straight statement, zeros included,
because generation lowers a Cayley table and nobody writes the zeros by hand. At the pin, what the
default fill would cost the generated operators is unmeasured. A hand-written function, such as a
norm, writes no zero. The Architect decided this, because the library is about PGA and not about
micro-optimisation.

Each function that a Cayley table can express moves to generation, and so gets its zeros
unrolled at no cost. At the pin `681633c` the library works this way, and its attitude and
carrier are generated. Its hand-written `-` carries `noinit` and writes each coefficient, so it
fills nothing.

Its `+` of two multivectors carries `noinit` too, and its C fills no result either. It zeroes the
set of the bases that its loop reads, which takes 2 bytes at rga4d.

The cost that stays is the fill of the other hand-written functions, as `fills_zero` in the static
baselines reads. At rga4d the norms, the normalizations, the four projections, the grade
selections and the supports fill. At cga4d the compound operations fill too.

The cost is measured at `3121342` on `linux amd64, 4 cores`, an Intel Xeon at 2.10 GHz, on
2026-10-03. The harness calls each function through a volatile procedure pointer. So the body of
each function compiles alone, and writes to memory that it cannot see. Each figure comes from two
passes, and each pass is the median of nine runs of 41 rounds over 1024 objects. Nine in ten
functions that did not change moved ×0.86 to ×1.02. The pins `d9be8ae` to `e993419`
change no norm and no generated operator, as their static baselines show, so these figures stand
for them.

At `28f4e11` each conformal norm reads one part, so its cells stand for `3121342` alone.

For the norms, a cell gives nanoseconds with the default fill, then with straight stores that
write the zeros first. The cell is the lower of the two passes:

| Norm | rga2d | rga3d | rga4d | rga5d | cga4d | cga5d | cga6d |
|------|-------|-------|-------|-------|-------|-------|-------|
| `|∙` | 2.8 / 2.8 | 4.4 / 4.4 | 15 / 7.3 | 17 / 11 | 16 / 9.6 | 21 / 17 | 45 / 31 |
| `|■` |  |  |  |  | 16 / 9.4 | 21 / 16 | 45 / 32 |
| `|∘` | 2.8 / 2.8 | 4.5 / 4.6 | 15 / 8.1 | 17 / 11 | 17 / 6.3 | 22 / 13 | 51 / 33 |
| `|□` |  |  |  |  | 16 / 6.3 | 22 / 13 | 51 / 33 |
| `|` | 4.2 / 4.2 | 5.0 / 5.0 | 28 / 16 | 32 / 20 | 31 / 19 | 42 / 35 | 94 / 83 |

The fill loses from four dimensions up, where a result holds 128 bytes or more. In the harness at
the pin, gcc emits the fill of `|∙` at rga4d as `rep stos`, under its generic tuning for x86-64.
Article VII holds the rule that these measurements set (VII.3, VII.8 and VII.9).

At the pin `^∙` and `^∘` take the root of `|∙²` or `|∘²`, and do not build the norm. Runs of the
same method on the same machine on 2026-10-03 time that form against a variant of the pin that
builds the norm. It takes ×0.36 to ×0.76 of the time from three dimensions up, and ×0.94 to ×0.97
at rga2d. Nine in ten unchanged functions in those runs moved ×0.99 to ×1.02.

## Known limitations

- Evaluations time rga4d and cga5d unless `--thorough` asks for rga3d and cga4d too. Those of P07,
  P12 and P15 to P20 time these two alone, and each other evaluation times all four. Those of P02
  and P06 hold 5 runs, and each other holds 41.
- The `build` claim reads the peak memory and seconds that the compiler reports of itself, for
  the library alone. It compares two builds on one machine, and is no measurement of the
  machine.

- The check of longer words reads no text of an SVG, since no line of it wraps. So a second language
  needs a look at the library map, and longer words there need a new layout by hand. The check reads
  no option of a list either, which the browser lays out, and no hover text. It opens no bar of the
  walker, and selects no proposal on the page of proposals, so it reads no box that either shows.
- The check of words finds a literal of two letters or more. It reads none inside code, and none
  that the script of the walker shows. That script takes its words from the table at three places,
  by reading.

- Timings come from a shared cloud container, and vary by tens of percent between runs. The
  tolerance absorbs some of that, and the rest is why timing never guards.
- One machine name can hold more than one processor. Under `linux amd64, 4 cores`, pin `3d9696e`
  ran `wedge` at cga5d in 48.49 ns on a Xeon of family 6 model 173, as the stamps at `08a1c416`
  name. It ran it in 65.19 ns on model 207, as the stamps at `748033ef` name. Pin `681633c` runs
  it in 48.65 ns on model 167. A stamp from before the ruling of 2026-11-15 names no processor.
- Two processors took the records at this pin, and the stamp of each names its own. The evaluations
  of `cayleys-hygiene`, `conformal-norms`, `imports-narrow` and `tests-pool` ran on a Xeon of family
  6 model 207. Each other record at this pin ran on model 167.
- Each evaluation timed pin in the same run, so its ratios compare one machine. The stamps of P02
  and P06 name no processor, and they ran under another build of Nim at an earlier pin. So a time of
  P02 or P06 compares with another time only where the times of pin agree.
- Bytes moved are modelled from the bytes that the code names, and never measured as cache
  traffic.
- The inspector reads text patterns of Nim 2.4.4, which Nim 2.4.0 spells alike. Another release
  could spell the same C differently. The suite that holds the reader to the nimcache of the test
  binary is what would say so. A loop whose bound is a variable counts once.
- The bench, the references and the gap list hold 64-bit floats alone. The library takes the
  width of its floats as a build option. A claim runs at 32 bits only where it names that width,
  as claims of P04, P05 and others do. SIMD forms are unmeasured, and the SSE paths of Terathon were
  not compared. The Architect ruled on 2026-10-06 that a SIMD form may come as a proposal that
  keeps 64-bit floats. That proposal comes after the width of the float is configurable, and
  with P06 it is.
- `sweep` is hand-run only. Three sweeps of five runs at `edb0c9d`, on `linux amd64, 4 cores` on
  2026-10-05 and 2026-10-06, differ by ×1.002 to ×1.004 at the median cell. At the 90th
  percentile they differ by ×1.025 to ×1.030. Five of 319 cells differ by more than ×1.10. The
  widest is `wedge_dot_anti` at rga2d, ×1.62 at 3 to 4 ns, so one fast cell is weak evidence
  alone.
- The growth from 2D to 6D holds on one machine, and likely moves between machines. Over the three
  sweeps at `edb0c9d`, `wedge_dot` grows ×601 to ×616. The C of 2D and 6D stayed the same from the
  sweep of 2026-11-26 on model 207 to that of 2026-12-06 on model 173. Yet its growth went from
  ×564 to ×415, far past the spread of one machine. It reads ×421 on model 167, on 2027-01-01.
- A change to the bench outside a measurand moves the time of that measurand. Ten alternating
  runs with and without `noinit`, on `linux amd64, 4 cores` on 2026-10-02, keep the median ratio of
  each implementation at ×0.99 to ×1.00. Single measurands move steadily from ×0.80 (`scale`)
  to ×1.16 (`wedge_anti`). Code layout is the likely cause. So a time ratio inside about ×0.6
  to ×1.4 between two builds is weak evidence of a change.
- The place of a function in its binary moves its time, and more runs do not average that out. Under
  P03, the partner at cga5d is the same machine code under Nim 2.4.0 and 2.4.4. It reads ×0.45 of
  pin in one build and ×0.57 in the other. The same objects, linked behind more bytes at ten places,
  give ×0.45, ×0.49, ×0.52 or ×0.57. A shift of 64 bytes gives the first ratio again. So one ratio
  of an evaluation, which links each side once, can move by about ×1.27 (times in P03, under
  Evidence).
- Two forms that spend the same work can differ in time. In 70 rows, the library and its dense form
  read the same static counts, lines aside. Their median reads ×1.00, but two light rows stray at
  cga5d: negation reads ×0.86, and `scale` ×0.87. The cause is unmeasured, since this machine offers
  no hardware counters, and the place of the code can be one.

## Open questions

- No fault of Nimony is reported upstream yet. Each one stands on
  [faults of Nim and Nimony (#1311)](https://github.com/mraxilus/delegations/issues/1311).
- Whether an evaluation should link each side at several places, and time each one. That would show
  how far the place of the code moves a ratio. Cost: one link and one set of runs for each place.
- Whether each function should have a spread of its own, from its ratios in the evaluations that
  leave it alone. A function that place moves far, as the partner, would then get no mark by
  mistake. Cost: a function has 16 such ratios at most today, which is few for a tail of 1%.
- Whether the inspector of tallier should replace `trace.nim` and the copies of wrappers, since both
  read the same counts. It would leave one reader of the trace in this repository. Cost: a pin of
  tallier could then move the baselines of this project.

[alias]: https://github.com/torvalds/linux/blob/master/tools/perf/pmu-events/arch/x86/rocketlake/pipeline.json
[geometric-algebra]: https://github.com/EricLengyel/Geometric-Algebra
[replications]: https://gitlab.com/mraxilus/replications
[terathon]: https://github.com/EricLengyel/Terathon-Math-Library
