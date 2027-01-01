# P19: Select one grade of a multivector of any type

**What it is.** `m{g}` selects one grade or antigrade of a multivector of any basis-set type. Where
the grade is known at build time, the result holds the bases of that grade alone. So `m{Grade(2)}`
of an even multivector is a `Multivector2`. Where the grade is known at runtime alone, the result
keeps the type of m. `selectGrade`, `selectGradeAnti` and `selectElement` take any type too.

**What it is for.** A caller keeps one grade of a typed value in one step, with no widening and no
narrowing. A sandwich of a point comes back as an odd multivector, and `{Grade(1)}` gives its point.
On C, the selection of grade 1 takes ×0.02 to ×0.06 of the time of the route through the whole type.

**What it costs.** The type of `m{g}` depends on when g is known. A whole multivector keeps its type
in both cases, so each call at pin builds as before. The three aliases become templates, so code
that binds one of them as a value stops building.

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
  other coefficient is zero. The form holds one loop for each grade of the type, at bounds that the
  build knows. It copies the run of the grade, and writes zero to each other run.
- **Grade that the algebra lacks.** `Grade` holds any integer. A selection at grade 9 stops the
  program, as at pin, and fails at build time where the build knows the grade.
- **Whole multivector.** It keeps its type, as each operator on it does. The form of pin stays for a
  grade known at runtime. Nim prefers the new form for a grade known at build time, and that form
  then runs the loop of pin at constant bounds.
- **Antigrade.** It reads as its grade, at build time or at runtime.
- **Aliases.** Each one is a template, as `[]` of pin is. A parameter of a function is no build-time
  value inside it, so a function would lose the type.
- **`selectElement`.** It reads one basis through `[]`. A basis that the type lacks fails at build
  time where the build knows it, and on an assertion otherwise, as `[]` of pin does.

## Alternatives

- **The type of m in every case.** Rejected: a caller narrows by hand, though the build knows the
  grade.
- **The type of the grade for a whole multivector too.** Rejected: a caller that stores the result
  as `Multivector` stops building.
- **A runtime form that runs the loop of pin, and skips each basis that m lacks.** Rejected: it
  takes ×1.36 to ×2.73 of the time on C.
- **A runtime form that reads the grade of each coefficient from a table.** Rejected: it takes ×0.98
  to ×3.42 of the time on C. Nim puts the table in the C file of the library, so gcc loads each
  entry in the file of a caller.
- **A runtime form that copies the run of the grade, from bounds in a table.** Rejected: beside its
  caller it takes ×0.81 to ×1.38 of the time on C, and its table would move to the library too.
- **Zero for a basis that the type lacks, in `selectElement`.** Rejected: an alias forwards, and
  `[]` stops there by design.
- **Two functions for each alias, one for a `static` argument.** Rejected: that makes six forms for
  three names, and code cannot bind either form as a value.

The times of the runtime forms come from two scratch runs on 2026-12-24, on the setup of Evidence.
They cover rga4d and cga5d, at 64 and at 32 bits. On Node, the four forms agree within ×0.67 to
×1.31, and a twin of the chosen form reads ×0.80 to ×1.07 there.

## Costs

- **A type that depends on when the grade is known.** `m{g}` of a typed value has one type for a
  constant g and another for a variable g. A mismatch fails at build time, and never at runtime.
  `[]` of pin draws the same line for its basis.
- **Alias as a value.** At P04, `let f = selectGrade` builds, and here it fails at build time. A
  caller writes a function of its own around the call. P04 has the same effect on each alias that it
  makes generic, as `unitize`.
- **Macro of 19 lines.** It emits the loops of the runtime form.
- **Whole multivector at a constant grade.** It takes the new form, at ×0.49 to ×0.90 of the time of
  library commit `7ef9f4d` on C, and at about the same time on Node.
- **Type of no bases.** `[]` of it stops the compiler itself, as at P04, and so does
  `selectElement` of it.
- **Compile time.** Each type and grade that a program uses instantiates a form anew. The laws
  take 12 s to build and run at rga4d over 14 types, and 21 s at cga5d over 15, on C.

## Open decisions

None.

## Landing

- **P04, `basis-set-forms`.** This proposal builds on it, and so on P14. It returns the type of no
  bases, which P04 makes possible. P04 leaves the four routines as at pin, so this change quotes
  pin.
- **P18, `alias-results`.** It gives `selectGrade` and `selectGradeAnti` its pragma, and its laws
  bind all three aliases as values. If both land, P18 drops these names from its change and its
  laws. A template returns no value of its own, so it adds no copy on JS.
- **The change `select-grade-inline`.** It marks the form of pin as `inline`. It quotes the line of
  the signature alone, which this proposal leaves, so both apply.
- **P15, `narrow-scale`.** It lets a caller narrow a value whose dropped coefficients are rounding.
  A selection drops them whatever their size. So the narrowing stays the tool that checks.
- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, above P04.
  There `{}` at a grade known at build time is a template over `selectBases`. At a grade known at
  run time, it stays a function.

## Evidence

### Before and after

At rga4d, an odd value `q` holds 3, 1 and 2 at `E1`, `E4` and `E423`. Runs by hand on 2026-12-24:

- **Before, on P04 and P07.** `q{Grade(1)}` fails at build time with `Error: type mismatch`.
- **After.** `q{Grade(1)}` is a `Multivector1`, and prints `3𝐞₁ + 𝐞₄` with P20. `q{g}` of a variable
  g that holds grade 1 keeps the odd type, and prints the same.

### Laws

`laws.nim` holds each form against a reference that reads the grade of each basis of the widened
value. It walks up to 15 types at each algebra: each k-vector, the even and odd types, the scalars
and the whole multivector. Five more are the type of no bases, grade 1 spelled as a range, and three
irregular sets. Each type draws 64 values, and one coefficient in eight is special: NaN, ±∞, ±0,
10⁻³⁰ or 10³⁰.

- Each form gives each coefficient of the reference, for a grade and for its antigrade. The laws
  tell −0 from 0, and hold NaN equal to NaN.
- The type of each result holds the bases of m in the grade alone, and a whole grade gives its named
  type. A whole multivector keeps its type, and a runtime grade keeps the type of m.
- Each alias gives the type and the value of its operator.
- `selectElement` of a basis that the type lacks fails to build, or stops on its assertion.
- A grade that the algebra lacks stops each form, or fails to build where the build knows it.
- Each alias runs each of its arguments once.
- A write to a result leaves m as it was, which matters on Node, where arrays are references.

Each build counts 26 624 to 46 080 selections, and 10 624 to 15 256 of them hold a coefficient other
than zero. Floors of 1 000 selections held and 500 coefficients not finite gate the corpus. The laws
hold at rga3d, rga4d, cga4d and cga5d, on C at 64 and at 32 bits, and on Node.

Thirteen mutants of the change fail the laws at rga4d. Six break the copy: an offset one too large,
a last coefficient dropped, a run never written, two runs that overlap, a −0 turned into 0, and an
unknown grade let through. Three break a type: a whole multivector narrowed, a result with no named
type, and an antigrade read as a grade at build time. The others are an antigrade read as a grade at
runtime, `selectElement` or `selectGrade` as one function, and an alias that runs an argument twice.

### Speed

`timing.nim` selects from 1 024 seeded values, and gives the median of 41 rounds, twice. The route
is what a caller at P04 writes: widen, select, narrow. Two runs by hand on 2026-12-24 give each time
of this change over that of the route. They ran on a Xeon of family 6 model 207, with Nim 2.4.0, gcc
13.3.0, Node 22.24.0 and `-d:release`.

| Build | Runtime grade, odd type | Constant grade, odd type | Constant grade, whole type |
|-------|------------------------:|-------------------------:|---------------------------:|
| C, rga4d, 64 bits | ×0.04 to ×0.05 | ×0.04 | ×0.49 to ×0.51 |
| C, cga5d, 64 bits | ×0.09 to ×0.11 | ×0.02 | ×0.49 to ×0.51 |
| C, rga4d, 32 bits | ×0.07 | ×0.06 | ×0.87 to ×0.90 |
| C, cga5d, 32 bits | ×0.03 | ×0.03 | ×0.49 to ×0.50 |
| Node, rga4d | ×0.04 to ×0.05 | ×0.04 to ×0.05 | ×0.94 to ×1.05 |
| Node, cga5d | ×0.26 to ×0.29 | ×0.03 to ×0.04 | ×0.98 to ×1.01 |

- **Band.** A twin of each form runs the same code, and reads ×0.71 to ×1.13 of it. So each gain of
  the odd type stands far outside the spread of unchanged code.
- **Route for a whole multivector.** It is the form of pin, which neither widens nor narrows. On C
  the new form is inline and knows its bounds, so it takes about half of that time at 64 bits. On
  Node the two agree within the band.
- **Size of the gain.** At a constant grade of the odd type, the route takes 44 to 147 ns on C, and
  this change 2.5 to 4.2 ns. On Node, the route takes 4.1 to 5.8 µs, and this change 0.15 to 0.28
  µs.

### Evaluation

The evaluation of 2027-01-01 times grade 1 and antigrade 1 of a whole multivector, on C at 64 bits.
The first reads ×0.83 of pin at rga4d and ×0.87 at cga5d, and the second ×0.81 and ×0.82. Negation
at cga5d reads ×1.16, as P14 explains, and the other rows ×0.98 to ×1.06. The gain is smaller than
the ×0.49 to ×0.51 of `timing.nim`. The bench writes each result into an array of 128 to 256 bytes a
slot, and both sides pay that (expected).
