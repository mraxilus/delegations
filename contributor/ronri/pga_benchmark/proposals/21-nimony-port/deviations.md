# Deviations of the port from the library

Each row gives one difference between the library and the port, with its reason. The library here is
pin `681633c` with the proposals of layer 0 in it, and Layer 0 says what the port does with each
one. The port builds on Nimony 6.0.0, commit `a02d1c5c4`. A row ends with its cause:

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

`CAYLEYS` holds all tables, and `SETS_NAMED` holds each set of bases that names a type. A template
keeps the name of each table at pin, as `CAYLEYS_WEDGE`. Nimony builds and runs one program for each
constant that calls a function. A module that imports such a constant evaluates it again. A chain of
`n` such modules takes `2ⁿ − 1` programs, and 15 tables would each add one. **Fault Y50.**

### S4: Five templates call one plugin

`defineBasis`, `defineBasisElementConstructors` and `defineOperator` keep their names, and
`pga/deps/emitters.nim` becomes the program behind them. `union` and `combineOperands` stand for the
macros of the sums (S11). Nimony keeps the plugins of its own library in such a folder `deps`. A
plugin is a program of its own, which reads and writes trees. The macro `defineMultivectors` goes
(S9). **Design.**

### S5: The plugin writes Nim text

`pga/deps/emitters.nim` spells each declaration as source and parses it with `nimparser`, which the
guide of Nimony gives for this. A version that builds trees gave the same output in 145 lines for
the operators alone. With text, the operators, the bases and their constructors take 138 lines. So
the output is the code that a person would write. `union` alone builds a tree (S11). **Choice.**

### S6: `defineOperator` wraps the template of the plugin

Its call sites keep the text of the library at pin. The wrapper passes `static(cayley)`, since a
plugin receives a bare constant as a name, and not as its value. One template serves a table of one
operand and a table of two, where the library has two macros. **Design.**

### S7: Helpers are public, and the umbrella hides them

At pin, a module reaches a private helper of another one through `{.all.}`. Nimony has no such
import, so those helpers are public in their modules. `pga.nim` names each one after `except`, and
an importer then sees the names of the library, but `zeroNamed` (S9). Nimony hides the helpers of
`repr` in its own library in the same way. The 80 names that `regress.md` checks give the answers of
Nim 2. **Missing.**

A call can still find a hidden routine through the type of its argument, by a documented rule of
Nimony. An importer cannot name such a type, so it needs a value of it first.

### S8: A cell of a table is the cell of P12, in two modules

`BasesSigned` keeps the names, the size and the docs of P12. Its type and its reads stand in
`pga/tables.nim`, and its builders in `pga/constructions.nim` (S2). A plugin reads a cell as a plain
value. `[]` states its bound as a contract, so a wrong constant index of a cell stops the build. The
count is an `int`, since a contract compares it. **Choice.**

### S9: `Bases` is an object, and not a set

`Bases` holds a mask and a count. Nimony refuses a `static` parameter of a set, since it compares
such a parameter as it is written. `{E1, E2}` and `{E2, E1}` would then name two types. An importer
writes `MultivectorOf[static(toBases(E1, E2))]` in place of `MultivectorOf[{E1, E2}]`. **Design.**

The named types, as `Multivector` and `Multivector1`, are then plain aliases. So the macro
`defineMultivectors` goes, with its comment that the indirection is necessary.

Two equal sets then give one type, in whatever order a person writes them. Nim 2 compares two sets
as written. So P14 needs five routines there, which find the named type of a set or spell the set
again in order. The port needs none of them. One of them, `zeroNamed`, is public in P14, so an
importer misses it: `default` of the type gives the same zero.

### S10: The fields of two constants are public

`BasesSigned` and `Bases` have public fields. Nimony spells a constant by its fields wherever a
module reads it, and a private field then fails to compile. **Fault Y3.**

`elements` of a multivector stays private, as in the library. So an importer cannot compute a
constant from a constant multivector, as `const K = -M`. With `let` in place of `const` it works.

### S11: A plugin gives the type of a sum, and the lines of its body

P14 gives a sum of two types the union of their bases. The port writes that type as
`MultivectorOf[union(A, B)]`. `union` is a template whose plugin returns a set. In a generic routine
the sets are not known yet, so the plugin asks the compiler to call it again in the instance. The
guide of Nimony gives this for a plugin that decides from a concrete type. **Design.**

- **Nothing else computes the type.** Nimony refuses `static(A.mask or B.mask)` as a parameter of a
  type, and has no `auto`.
- **The plugin keeps the symbols of its input.** An importer that names no `Bases` can then still
  add. It also keeps the type of each literal. JavaScript has another one, and Nimony compares
  literals as spelled.
- **A set united with itself is that set**, also while it is still a parameter. So a generic routine
  of an importer knows the type of `m + m`. For two types it does not, and then such a routine takes
  the pragma `untyped`.
- **`combineOperands` writes one line for each basis**, as P14 does. It names each element by its
  position, since an index of a basis runs at each call in WebAssembly (Y56 of `upstream.md`).
- **Cost.** Each pair of types runs the plugin twice as the program builds, at about 0.04 s a run.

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
a program again in every module above it (S3). A loop over the grades of 16 bases takes 5.4 ns, and
22.3 ns under Nim 2. **Fault Y50.**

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

The library has one template `[]` that is also assigned to. Nimony needs `[]=` for
`m[b] = x`. One accessor that returns `var` serves both for a container of Nimony. But Nimony
refuses that for a plain value, as an object of floats is. The library tests with
`compiles(static(b))` whether a basis is constant. The port has a contract on the index in its
place. `{.requires.}` refuses a constant basis when the program builds, and any other one when it
runs. **Design.**

### L8: `for b in Basis` has a loop of its own

`items` of `pga/algebra.nim` counts from 0. The loop of Nimony takes the first step apart, so gcc
writes a result that is shifted by one coefficient. The processor then stalls as it reads that back.
A negation written as such a loop took 26 ns at 4D with the loop of Nimony, and 2.7 with this one
(2026-12-31). `^∙` and `^∘` still run such a loop. **Fault Y51.**

### L9: Each sum is `alwaysInline`

Nimony inlines a routine only where its body takes 200 tokens at most, and the 16 lines of a sum at
4D take more. A call copies its result twice in a browser. `report.md` gives what that costs.
Cost: each use of a sum takes one line for each basis. **Design.**

The operators keep `inline`. Forced inlining makes them faster alone and not in a whole frame, as
`report.md` shows.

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

A message is `&("…; got `", b, "`.")`, where the library has `&"…; got `{b}`."`. Nimony
replaced `strformat` by this form. So each part is an expression that the compiler checks. The
messages of `{.error.}` alone join their parts with `&`, since they must be constant. **Design.**

`$` of a multivector formats a coefficient through `formatFloat`, and gives the text of Nim 2. That
text opens with a space before a negative first term, as `" - 𝐞₁"`, which looks like an oversight of
the library at pin.

### B2: No `unittest`, and no `gauss`

`tests/unittest.nim` stands in for `std/unittest` in 61 lines, with the same status lines. The tests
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

### B5: `magnitude` stands for `abs` of a coefficient

In a build for a browser it compares with zero. A `grade` that reads all 16 numbers then takes an
eighth of the time as JavaScript, and a sixth as WebAssembly. In C it calls `abs`, which is faster
there. **Fault Y57.**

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
most under the conformal metric, and one under the rigid one, as P12 has it. `add` of a cell asserts
that bound, and the port builds each table from 2D to 6D.

## Layer 0

The library under the port holds six proposals. Four of them mend a cost that Nim 2 alone has, so
the port leaves their text out. `report.md` gives figures for P05, P14, P17 and P18, and P22 gives
its own.

| Proposal | In the port | Reason |
| --- | --- | --- |
| P05, `multivector-align` | no | The allocator of Nimony starts each block at 16 bytes already |
| P12, `cayley-cells` | yes | S8 |
| P14, `typed-sums` | yes | S11, with the same types and the same numbers |
| P17, `grade-in-place` | no | `some` costs nothing there, in JavaScript too |
| P18, `alias-results` | no | An alias costs what its operator costs |
| P22, `index-checks` | no | Nimony proves each constant index as it builds |

- **P05 has no form in Nimony.** A `when` in a type cannot declare one field twice, and `align`
  takes no expression over a parameter of the type. So an object of an importer that holds a
  multivector behind a smaller field can place it at 8 bytes.
- **P17** writes private fields of `Option`, which Nimony reaches from no other module. `grade`
  keeps the text of pin.
- **P18** adds one macro, and a pragma on each alias. Both go, so each alias reads as at pin.
