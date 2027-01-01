# P20: Query and print a multivector of any type

**What it is.** `gradeAnti`, `isMixed` and `$` take a multivector of any basis-set type. Each reads
as it does on the same value in the whole type. `normCenter`, which stops the build with its TODO,
stops it for each type too.

**What it is for.** A caller prints a typed value as a multivector, as `3𝐞₁ + 𝐞₄`. At P07 it prints
the raw storage instead: `(elements: [3.0, 0.0, 0.0, 1.0])`. A failing law or an assertion on a
typed value then names its bases. The two queries need no widening by hand.

**What it costs.** `$` of a typed value widens it first, so it copies up to 16 coefficients at rga4d
and 32 at cga5d.

## Problem

P07 lets `grade` take any type. `gradeAnti` and `isMixed` read it, and still take a whole
multivector alone, so a call on a typed value fails at build time.

`$` fails in silence. `$` of a typed value builds, since `std/objectdollar` holds a generic `$` for
objects. It prints the field `elements`, and names no basis. A curator found this on
[the order of work on basis sets (#959)](https://github.com/mraxilus/delegations/issues/959): the 77
messages of the laws of P10 that print `{m=}` print a pair so.

## Idea

- **`gradeAnti` and `isMixed`.** Each keeps the body of pin, and takes any type through `grade`.
- **`$`.** One form for each other type widens its operand and calls the `$` of pin. So one body
  writes the text, and a typed value cannot read otherwise than its widened copy.
- **Order of forms.** Nim prefers the `$` of the library to that of `std/objectdollar`, since its
  parameter is more specific. It prefers the `$` of pin for a whole multivector, for the same
  reason.
- **`normCenter`.** Its stop takes any type, so the message names the TODO for a typed value too.

## Alternatives

- **One generic body of `$` that walks the bases of the type.** Rejected: it edits the body of pin,
  and saves a copy on a path that builds strings.
- **`isMixed` that reads `false` at build time for a type of one grade.** Rejected: it is wrong for
  an infinite coefficient. `grade` of P07 gives none there, so the whole form reads mixed. A mutant
  with this shortcut fails the laws.
- **A poisoned `$` for typed values.** Rejected: each message that prints a typed value would stop
  building, and a text exists.

## Costs

- **Copy in `$`.** The widening copies each coefficient of the type once. Its time beside the
  formatting of the text is unmeasured.
- **Query as a value.** At P07, code can bind `gradeAnti` as a value of a stated procedure type, and
  here that fails at build time. A caller writes a function of its own around the call. P04 has the
  same effect on each alias that it makes generic, as `unitize`.
- **Zero in text.** `$` still drops each coefficient at or under the absolute tolerance, as at pin.
  So text and `grade` can count a coefficient differently, as P07 states.
- **First sign.** `$` of pin opens a negative first term with a space, as ` - 𝐞₁`. This proposal
  keeps that text.

## Open decisions

None.

## Landing

- **P07, `part-scale`.** This proposal builds on it, and reads its typed `grade`.
- **P17, `grade-in-place`.** Both edit `gradeAnti`. The second of the two to land takes the first by
  hand: the signature of this proposal, and the body of P17.
- **P15, P16 and P19.** This change applies together with each of them, in either order. A run by
  hand on 2026-12-24 applied all four to the library.
- **`conformal-norms`.** That change fills `normCenter`, and quotes its stop. The second of the two
  to land takes the first by hand, and the norm then takes any type.
- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, above P07.
  There one `$` serves each type, and `gradeAnti` is generic from P07 on.

## Evidence

### Before and after

An odd value `q` holds 3, 1 and 2 at `E1`, `E4` and `E423`. Runs by hand on 2026-12-24:

| Expression | At P07 | With this proposal |
|------------|--------|--------------------|
| `$q`, rga4d | `(elements: [3.0, 0.0, 0.0, 1.0, 2.0, 0.0, 0.0, 0.0])` | `3𝐞₁ + 𝐞₄ + 2𝐞₄₂₃` |
| `q.gradeAnti`, rga4d | fails at build time, `undeclared field` | none, since q is mixed |
| `q.isMixed`, rga4d | fails at build time | `true` |
| `q.normCenter`, cga5d | fails at build time, `undeclared field` | fails, and names its TODO |

### Laws

`laws.nim` walks up to 13 types at each algebra: each k-vector, the even and odd types, the scalars,
the whole multivector, the type of no bases and two irregular sets. Each type draws 24 values of
each of six modes: a basis element, one grade, two grades, zero, noise about the tolerance, and a
coefficient not finite.

- `gradeAnti` gives the antigrade of the one grade that the sampler drew, and none for two.
- `isMixed` holds exactly where the sampler drew two grades.
- Both equal those of the widened value, in every mode.
- `$` and the `{m}` of `strformat` give the text of the widened value. Its terms name each basis
  past the tolerance, in order, and no other.

No law holds the stop of `normCenter`. Both forms fail to build, and only the message differs, so
`compiles` cannot tell them apart. The table above shows it by hand.

The first two laws read the grades that the sampler drew, and no query of the library. Each build
counts 144 to 312 values of each mode, over a floor of 100. The laws hold at rga3d, rga4d, cga4d and
cga5d, on C at 64 and at 32 bits, and on Node.

Six mutants of the change fail the laws at rga4d. One gives the grade as the antigrade, and one
drops the typed `$`. Two print another value, of the wrong sign or of one grade alone. One reads a
whole multivector as never mixed, and one reads the type of grade 1 so.

### Evaluation

The evaluation of 2027-01-01 moves the same functions by the same counts as that of P07, on which
this proposal builds. So the change itself moves no measured function at rga4d or cga5d. The partner
`⊛` reads ×1.10 to ×1.18 of pin at cga5d, and it reads the same in the evaluation of P07.
