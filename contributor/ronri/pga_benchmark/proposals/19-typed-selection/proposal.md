# P19: Select one grade of a multivector of any type

**What it is.** `m{g}` selects one grade or antigrade of a multivector of any basis-set type. Where
the grade is known at build time, the result holds the bases of that grade alone. So `m{Grade(2)}`
of an even multivector is a `Multivector2`. Where the grade is known at runtime alone, the result
keeps the type of m. `selectGrade`, `selectGradeAnti` and `selectElement` take any type too.

**What it is for.** A caller keeps one grade of a typed value in one step, with no widening and no
narrowing. A sandwich of a point comes back as an odd multivector, and `{Grade(1)}` gives its point.
On C, the selection of grade 1 takes ×0.02 to ×0.06 of the time of the route through the whole type.

**What it costs.** The type of `m{g}` depends on when g is known. A whole multivector keeps its type
in both cases, so no caller at pin changes.

## Problem

At P04, `{}` and its three aliases take a whole multivector alone. So a caller who holds an odd
multivector and wants its vector part writes three steps:

1. It widens the value to the whole type, 16 coefficients at rga4d and 32 at cga5d.
2. It selects the grade there, which fills a second whole multivector.
3. It narrows the result with `toMultivectorOf`, which compares each coefficient that it drops with
   zero, although step 2 made each of them zero.

The order of work on basis sets, [#959](https://github.com/mraxilus/delegations/issues/959), asks
that each routine of the library takes any basis-set type. These four routines are among the last.

## Idea

- **Grade known at build time.** The result holds the bases of m that lie in the grade, as each form
  of P04 holds the bases that it reaches. `zeroNamed` of P14 names its type, so a whole grade gives
  `Multivector0` to `MultivectorN`. A grade that m lacks gives the type of no bases.
- **One run of storage.** Basis order sorts by grade, so the coefficients of one grade stand side by
  side in each type. The form copies that run, from an offset that the build knows.
- **Grade known at runtime alone.** It names no type, so the result keeps the type of m, and every
  other coefficient is zero. The form walks the storage of m, and writes each coefficient once. A
  table that the build derives from the type gives the grade of each one.
- **Whole multivector.** It keeps its type, as each operator on it does. The form of pin stays for a
  grade known at runtime. Nim prefers the new form for a grade known at build time, and that form
  then runs the loop of pin at constant bounds.
- **Antigrade.** It reads as its grade, at build time or at runtime.
- **Aliases.** Each one stands twice, once for an argument known at build time. A parameter is no
  build-time value inside a routine, so one form alone would lose the type.
- **`selectElement`.** It reads one basis through `[]`. A basis that the type lacks fails at build
  time where the build knows it, and on an assertion otherwise, as `[]` of pin does.

## Alternatives

- **The type of m in every case.** Rejected: a caller narrows by hand, though the build knows the
  grade.
- **The type of the grade for a whole multivector too.** Rejected: a caller that stores the result
  as `Multivector` stops building.
- **A runtime form that runs the loop of pin, and skips each basis that m lacks.** Rejected: it
  takes ×1.20 to ×1.39 of the time on C at rga4d.
- **A runtime form that copies the run of storage of the grade.** Rejected: it gives no gain beyond
  the spread, and it checks each index.
- **Zero for a basis that the type lacks, in `selectElement`.** Rejected: an alias forwards, and
  `[]` stops there by design.
- **A template for each alias.** Rejected: a table of such templates gives a wrong value on C in
  silence, as P18 found.

The times of the runtime forms come from two scratch runs on 2026-12-24, on the setup of Evidence.
They time each form in turn, against the form chosen here:

- **Loop of pin.** It is faster in one build alone, at ×0.79 to ×0.80 on C at cga5d and 32 bits. At
  64 bits there it reads ×0.99 to ×1.23. On Node the two agree within the spread. The default
  algebra, rga4d, decided.
- **Run of storage.** It reads ×0.86 to ×1.36 of a copy of the form chosen here, on C.

## Costs

- **A type that depends on when the grade is known.** `m{g}` of a typed value has one type for a
  constant g and another for a variable g. A mismatch fails at build time, and never at runtime.
  `[]` of pin draws the same line for its basis.
- **Table in the file of the library.** Nim puts the table of the runtime form in the C file of the
  library, so gcc loads each entry in the file of a caller. A copy of the form beside its caller,
  where gcc folds the table, takes ×0.38 to ×0.77 of the time. No form that avoids this was tried.
- **Whole multivector at a constant grade.** It takes the new form, at ×0.47 to ×0.89 of the time of
  pin on C, and at about the same time on Node.
- **Six aliases for three names.** Each name takes one doc more.
- **Type of no bases.** `[]` of it stops the compiler itself, as at P04, and so does
  `selectElement` of it.
- **Compile time.** Each type and grade that a program uses instantiates a form anew. The laws take
  some 12 s to build and run at each algebra on C, over up to 15 types.

## Open decisions

None.

## Landing

- **P04, `basis-set-forms`.** This proposal builds on it, and so on P14. It returns the type of no
  bases, which P04 makes possible. P04 leaves the four routines as at pin, so this change quotes
  pin.
- **P18, `alias-results`.** Both edit the lines of `selectGrade` and `selectGradeAnti`. The second
  of the two to land takes the first by hand, with the pragma of P18 on each of the four forms.
- **The change `select-grade-inline`.** It marks the form of pin as `inline`. It quotes the line of
  the signature alone, which this proposal leaves, so both apply.
- **P15, `narrow-scale`.** It lets a caller narrow a value whose dropped coefficients are rounding.
  A selection drops them whatever their size. So the narrowing stays the tool that checks.
- **P99, `nimony-port`.** The port copies `{}` and the aliases of pin. It keeps them until it takes
  this change.

## Evidence

### Before and after

At rga4d, an odd value `q` holds 3, 1 and 2 at `E1`, `E4` and `E423`. Runs by hand on 2026-12-24:

- **Before, on P04 and P07.** `q{Grade(1)}` fails at build time with `Error: type mismatch`.
- **After.** `q{Grade(1)}` is a `Multivector1`, and prints `3𝐞₁ + 𝐞₄` with P20. `q{g}` of a variable
  g that holds grade 1 keeps the odd type, and prints the same.

### Laws

`laws.nim` holds each form against a reference that reads the grade of each basis of the widened
value. It walks up to 15 types at each algebra: each k-vector, the even and odd types, the scalars
and the whole multivector. Four more are the type of no bases, grade 1 spelled as a range, and
irregular sets. Each type draws 64 values, and one coefficient in eight is special: NaN, ±∞, ±0,
10⁻³⁰ or 10³⁰.

- Each form gives the bits of the reference, for a grade and for its antigrade.
- The type of each result holds the bases of m in the grade alone, and a whole grade gives its named
  type. A whole multivector keeps its type, and a runtime grade keeps the type of m.
- Each alias gives the type and the value of its operator.
- `selectElement` of a basis that the type lacks fails to build, or stops on its assertion.
- A write to a result leaves m as it was, which matters on Node, where arrays are references.

Each build counts 26 624 to 46 080 selections, and 10 624 to 15 256 of them hold a coefficient other
than zero. Floors of 1 000 selections held and 500 coefficients not finite gate the corpus. The laws
hold at rga3d, rga4d, cga4d and cga5d, on C at 64 and at 32 bits, and on Node.

Nine mutants of the change fail the laws at rga4d. Four break the copy: an offset one too large, a
table that stops early, a last coefficient dropped, and one never written. The others are a whole
multivector narrowed, an antigrade read as a grade in each form, a result with no named type, and no
build-time form of `selectElement`.

### Speed

`timing.nim` selects from 1 024 seeded values, and gives the median of 41 rounds, twice. The route
is what a caller at P04 writes: widen, select, narrow. Two runs by hand on 2026-12-24 give each time
of this change over that of the route. They ran on a Xeon of family 6 model 207, with Nim 2.4.0, gcc
13.3.0, Node 22.24.0 and `-d:release`.

| Build | Runtime grade, odd type | Constant grade, odd type | Constant grade, whole type |
|-------|------------------------:|-------------------------:|---------------------------:|
| C, rga4d, 64 bits | ×0.09 to ×0.10 | ×0.04 | ×0.50 |
| C, cga5d, 64 bits | ×0.14 to ×0.15 | ×0.02 to ×0.03 | ×0.47 to ×0.51 |
| C, rga4d, 32 bits | ×0.10 to ×0.14 | ×0.06 | ×0.82 to ×0.89 |
| C, cga5d, 32 bits | ×0.09 | ×0.02 to ×0.03 | ×0.49 to ×0.50 |
| Node, rga4d | ×0.04 to ×0.05 | ×0.03 to ×0.04 | ×0.97 to ×1.00 |
| Node, cga5d | ×0.28 to ×0.29 | ×0.03 to ×0.04 | ×1.01 to ×1.08 |

- **Band.** A twin of each form runs the same code, and reads ×0.89 to ×1.11 of it. So each gain of
  the odd type stands far outside the spread of unchanged code.
- **Route for a whole multivector.** It is the form of pin, which neither widens nor narrows. On C
  the new form is inline and knows its bounds, so it takes about half of that time at 64 bits. On
  Node the two agree within the band.
- **Size of the gain.** On C, the route takes 42 to 152 ns, and a constant grade 2.5 to 3.8 ns. On
  Node, the route takes 3.1 to 27.3 µs, and a constant grade 0.14 to 0.19 µs.
