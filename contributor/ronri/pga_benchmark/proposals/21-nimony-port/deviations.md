# Deviations of the port from the library at pin

Each row gives one difference between the library at pin `681633c` and the port, with its reason.
The port builds on Nimony 6.0.0, commit `a02d1c5c4`. A row ends with its cause:

- **design**: Nimony documents it, or plainly means it.
- **missing**: Nimony lacks the feature or the routine of Nim 2.
- **fault**: Nimony fails, and the row names the fault as `upstream.md` lists it.
- **choice**: another form also works, and the row says why the port takes this one.

A file that no row names keeps its text, apart from these small changes. A routine that Nimony must
see from another module is public (S7), and a literal of a coefficient has a decimal point.

## Structure

### S1: `Basis` stands in a module of its own

`pga/bases.nim` holds the configuration and declares `Basis`. At pin, `pga/algebra.nim` holds both.
Nimony checks the signatures of a module before it runs the plugins of that module. So no signature
beside the call can name `Basis`. **Missing.**

### S2: The code that fills the tables stands before the tables, in modules of its own

`pga/tables.nim` holds the types, `pga/constructions.nim` the functions, and `pga/cayleys.nim` the
tables. At pin, `pga/cayleys.nim` holds all three, tables first, through `codeReordering`. A
constant of Nimony runs where it stands, so its functions come first. It also cannot reach an
iterator or a `[]` of its own module. **Missing, and fault Y4.**

### S3: One constant holds every table

`CAYLEYS` holds all tables, and `BASES` holds each set of bases that names a type. A template keeps
the name of each table at pin, as `CAYLEYS_WEDGE`. Nimony builds and runs one program for each
constant that calls a function. A module that imports such a constant evaluates it again. A chain of
`n` such modules takes `2ⁿ − 1` programs, and 15 tables would each add one. **Fault Y50.**

### S4: Three templates call one plugin

`defineBasis`, `defineBasisElementConstructors` and `defineOperator` keep their names, and
`pga/deps/emitters.nim` becomes the program behind all three. Nimony keeps the plugins of its own
library in such a folder `deps`. A plugin is a program of its own, which reads and writes trees. The
macro `defineMultivectors` goes (S9). **Design.**

### S5: The plugin writes Nim text

`pga/deps/emitters.nim` spells each declaration as source and parses it with `nimparser`, which the
guide of Nimony gives for this. A version that builds trees gave the same output in 145 lines for
the operators alone, and the whole plugin takes 138 lines now. So the output is the code that a
person would write. **Choice.**

### S6: `defineOperator` wraps the template of the plugin

Its call sites keep the text of the library at pin. The wrapper passes `static(cayley)`, since a
plugin receives a bare constant as a name, and not as its value. One template serves a table of one
operand and a table of two, where the library at pin has two macros. **Design.**

### S7: Helpers are public, and the umbrella hides them

At pin, a module reaches a private helper of another one through `{.all.}`. Nimony has no such
import, so those helpers are public in their modules. `pga.nim` names each one after `except`, and
an importer then sees the names of the library at pin. Nimony hides the helpers of `repr` in its own
library in the same way. The 72 names that `regress.md` checks give the answers of Nim 2.
**Missing.**

A call can still find a hidden routine through the type of its argument, by a documented rule of
Nimony. An importer cannot name such a type, so it needs a value of it first.

### S8: A cell is an array with a count

`BasesSigned` holds up to two terms in place, where the library at pin has `seq[BasisSigned]`. A
plugin then reads a cell as a plain value. It is also the form that a TODO of the library asks for,
and P12 proposes it at pin. A wrong constant index of a cell stops the build. **Choice.**

### S9: `Bases` is an object, and not a set

`Bases` holds a mask and a count. Nimony refuses a `static` parameter of a set, since it compares
such a parameter as it is written. `{E1, E2}` and `{E2, E1}` would then name two types. An importer
writes `MultivectorOf[static(toBases(E1, E2))]` in place of `MultivectorOf[{E1, E2}]`. **Design.**

The named types, as `Multivector` and `Multivector1`, are then plain aliases. So the macro
`defineMultivectors` goes, with its comment that the indirection is necessary.

### S10: The fields of two constants are public

`BasesSigned` and `Bases` have public fields. Nimony spells a constant by its fields wherever a
module reads it, and a private field then fails to compile. **Fault Y3.**

## Language

### L1: Three pragmas go

`{.compileTime.}`, `strictFuncs` and `codeReordering` do not exist. Nimony compiles the code of a
constant and runs it, so the same routine serves both times. Each `func` is strict. **Design.**

### L2: A check of a define is a `when`

Nimony has no `static:` block. Each check is a `when` around `{.error: "…".}`, with the message of
the library at pin. The check of the dimensions compares two bounds, since a range test would run a
program. **Missing.**

A constant of the type `range[2..6]` would also stop the build, with "value out of range: 7 notin
2..6". It names the value and no reason, and no range holds the other two checks. `{.assert: ….}`
of Nimony refuses such a constant with "expected `bool` but got: auto".

### L3: Two values are computed at start

`TOLERANCE_ABS` and the table of grades are `let`, and not `const`. As constants, each one would run
a program again in every module above it (S3). A loop over the grades of 16 bases takes 5.3 ns, and
23.7 ns under Nim 2. **Fault Y50.**

### L4: Each result is set

Nimony refuses a `result` that a path leaves unset. Where the library at pin relies on zeros, the
port writes `result = default(T)`. **Design.**

### L5: The template that borrows operators is `{.dirty, untyped.}`

`borrowOperationsGrade` keeps its text. Nimony checks the body of a template where it stands, and
there `{.borrow.}` finds no `distinct` type (fault Y8). `untyped` moves that check to each call.
With `dirty`, an importer can also call what the template declares (fault Y10). **Design.**

### L6: Three generic routines are `{.untyped.}`

`{}`, `scalar` and `scalarAnti` keep their text, and gain that pragma. Nimony checks a generic body
before it knows the type, so `when G is GradeAnti` does not narrow it. `untyped` moves the check to
each instance, as Nim 2 has it. Without it, `I.high` also finds the `high` of Nimony, and gives a
wrong number (fault Y49). **Design.**

### L7: `[]` and `[]=` are a pair of templates, over a contract

The library at pin has one template `[]` that is also assigned to. Nimony needs `[]=` for
`m[b] = x`. One accessor that returns `var` serves both for a container of Nimony. But Nimony
refuses that for a plain value, as an object of floats is. The library tests with
`compiles(static(b))` whether a basis is constant. The port has a contract on the index in its
place. `{.requires.}` refuses a constant basis when the program builds, and any other one when it
runs. **Design.**

### L8: `for b in Basis` has a loop of its own

`items` of `pga/algebra.nim` counts from 0. The loop of Nimony takes the first step apart, so gcc
writes a result that is shifted by one coefficient. The processor then stalls as it reads that back:
negation took 26 ns at 4D, and takes 2.7 ns now. **Fault Y51.**

### L9: `+` adds the stored elements

Both sides have one type, so the loop needs no basis. A loop over the bases asks for each one
whether the type stores it, and took three times the time of Nim 2 at 5D. **Choice.**

### L10: `1.0 / x` widens by hand

At 32-bit floats, Nim 2 computes `1.0 / x` at 64 bits, and Nimony at 32. `^∙` and `^∘` write
`float(x)`, so they give the bits of Nim 2. **Design.**

### L11: `constructAlgebra` is one loop

At pin, a nested function fills a `Table` of algebras. The port starts from the order at 2D, 3D or
4D, and adds one dimension at a time. Nim 2 allows the same form. **Choice.**

### L12: A power of −1 states that its exponent is natural

The exponent of `^` is a natural number, and Nimony refuses one that it cannot prove to be natural.
The partner states it by `{.assume: exponent >= 0.}`, since a grade counts bases. The suite states
it by a contract, which also runs as a check. **Design.**

## Standard library

### B1: `&` on a tuple stands for `strformat`

A message is `&("…; got `", b, "`.")`, where the library at pin has `&"…; got `{b}`."`. Nimony
replaced `strformat` by this form. So each part is an expression that the compiler checks. The
messages of `{.error.}` alone join their parts with `&`, since they must be constant. **Design.**

`$` of a multivector formats a coefficient through `formatFloat`, and gives the text of Nim 2. That
text opens with a space before a negative first term, as `" - 𝐞₁"`, which looks like an oversight of
the library at pin.

### B2: No `unittest`, and no `gauss`

`tests/unittest.nim` stands in for `std/unittest` in 67 lines, with the same status lines. The tests
of Nimony are programs of `assert`, and eight of them declare a `check` of their own. So Nimony has
no form that keeps the text of the suite. The suite has a `gauss` of its own, since neither `random`
nor `stats` draws from a normal distribution. **Missing.**

### B3: Text of an object, and `echo` of one, take one line each

An object of Nimony has no `$` of its own, and a tuple has. So a term of a table converts itself to
a tuple, and gives the text of Nim 2. `echo` calls `write` for each argument. So the library
declares `write` for a multivector, and `echo m` works for an importer. `repr` of Nimony spells any
object, with the names of its types. **Design.**

### B4: No profiler hook

The lines that import `std/nimprof` go. **Missing.**

## Checks that differ

### X1: Stricter

- `m{Grade(7)}` stops the build. Nim 2 fails as the program runs.
- A wrong constant index of a cell stops the build. Nim 2 fails as the program runs.

### X2: Weaker

- `CAYLEYS_WEDGE.base[1]` compiles, since Nimony takes an integer as the index of an array over an
  enum. Nim 2 refuses it.
- A basis that a type does not store stops the build, as under Nim 2. But the message names the
  line of the library, and not the line of the caller (fault Y52). It gives the mask, and not the
  names of the bases.

## Limits

### H1: A cell holds two terms

The metric pairs one pair of vectors only, 𝐞ₙ₋₁ and 𝐞ₙ. So a product of two bases has two terms at
most under the conformal metric, and one under the rigid one. `add` of a cell asserts that bound,
and the port builds each table from 2D to 6D.
