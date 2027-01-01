# P18: Return each alias's result without a copy

**What it is.** `pga.nim` gives each operator a named alias, as `unitize` for `^`. This proposal
adds one macro, `forwardResult`, and writes it as a pragma on 56 of the 57 aliases. On the JS
backend, an alias then returns the result of its operator itself. Each alias stays a function of the
same name, parameters and result type.

**What it is for.** At pin, an alias on the JS backend builds a second result, and copies the result
of its operator into it. With this change, it builds and copies what its operator does, and no more.
On Node, an alias then takes ×0.53 to ×0.90 of the time of library commit `7ef9f4d`, by the median
of each measured alias.

**What it costs.** The macro writes one word of JavaScript, `return`, through `emit`. The suites of
the library call no alias, so none of them reaches that word. `laws.nim` of this proposal does.

## Problem

Each alias at pin is a function of one line, as
`func unitize*(m: Multivector): Multivector {.inline.} = ^m`. On the JS backend, Nim compiles its
body to `result = nimCopy(result, operator(m))`. The function first builds a multivector of zeros
as its result. Then it copies the multivector that the operator built into it. So each call builds
one more array of coefficients than its operator does, and calls `nimCopy` twice.

pga_visualiser counted the outermost copies on
[its issue (#1496)](https://github.com/mraxilus/delegations/issues/1496), at pin `681633c`, with
Nim 2.4.4 and Chromium 153.0.8010.12, on 2026-12-18:

| Alias | One still frame, 5 038 objects | One still frame, 5 objects |
|-------|------------------------------:|---------------------------:|
| `wedge` | 19 | 15 |
| `add` | 11 | 7 |
| `unitize` | 8 | 8 |
| `projectOrthogonal`, `normWeight` and `expandWeight` together | 8 | 8 |
| `wedgeDotAnti` | 1 | 1 |

With its grid shown, each frame of the scene of 5 objects calls `add` and `wedge` 1 785 times each.
The library then copies 5 355 values in each frame, and those two aliases make two thirds of them.

The copy is the smaller part of the cost. A form that drops the copy alone, and keeps the second
array, stays near the time of pin on Node (Evidence).

## Idea

- **Two marks.** `asmNoStackFrame` tells Nim to build no result for a function, and to write no
  `return` of its own. `emit` then writes the `return`. The runtime of Nim uses the same pair on
  this backend, as `isNimException` of `lib/system/jssys.nim` does.
- **One pragma.** A macro writes both marks, so an alias cannot carry one without the other. An
  alias with `asmNoStackFrame` alone would return nothing.
- **C.** The macro leaves an alias as written on the C backend. So the C of each alias is that of
  pin.
- **Compile time.** A `const` runs no JavaScript. So the macro keeps the plain assignment there,
  under `when nimvm`.
- **Conversion.** The macro binds the value under the result type of the alias, then returns it. So
  a converter that the assignment of pin would call still runs.
- **Guard.** The body must be a call of one operator and no more, or the build fails on both
  backends. A body such as `m` would return the operand itself, so a write to the result would
  change the operand. A statement before the operator would run on C alone. The guard reads the form
  of the body. That each operator builds its result is a law of `laws.nim`, and no build checks it.

## Alternatives

- **A template for each alias.** Rejected: it runs as fast, and it breaks callers.
  - `let f = unitize` compiles at pin, and fails with a template.
  - `const T = [unitize, reverse]` compiles on C with templates, and then `T[1](m)` gives a wrong
    value in silence. A run by hand printed 6.95e-310 for a coefficient of 2. On JS, the same line
    stops the compiler with an internal error.
  - The four projections name their second operand twice, so a template runs that argument twice.
- **`emit` without `asmNoStackFrame`.** Rejected: it drops the copy and keeps the second array.
- **`noinit` on each alias.** Rejected: the JS backend builds the second array all the same.
- **Callers that write the operator.** Rejected: an alias exists for a caller that cannot type the
  symbol.

This project named the template for this proposal on #1496 (fact #1496D1). It took this form
instead, for the reasons above.

## Costs

- **JavaScript in the library.** The macro holds the one `emit` of the library. The manual of Nim
  keeps `asmNoStackFrame` for functions of assembler statements alone, and this use follows the
  runtime of Nim instead. It works on Nim 2.4.0 and on 2.4.4. A later Nim that changes either mark
  breaks the aliases on JS, and no suite of the library would show it. A suite that calls each alias
  and runs on Node would. The suite of rga4d builds and passes there, at pin and with this change.
  This proposal adds none, since the library runs its suites on C alone.
- **A new alias.** Without the pragma, it gives the right value and keeps the cost of pin. Nothing
  in the library reports that. The header of `pga.nim` says when an alias takes it.
- **Stack traces.** On JS, an alias no longer stands in the trace that Nim prints in a debug build.
  Its operator does.
- **Generated docs.** `nim doc --backend:js` shows `asmNoStackFrame` in the signature of each alias.
  The docs of the C backend, which `nim doc` builds by default, show the pragmas of pin.
- **Compile time.** A program of four lines took a median of 2.74 s against 2.64 s on JS, and 3.43 s
  against 3.24 s on C. The seven runs of each spread by more than 0.6 s, so they show no clear cost.

## Open decisions

None.

## Landing

- **P04, `basis-set-forms`.** It gives most of the 57 aliases a type parameter and the result type
  `auto`. So the second of the two to land takes the first by hand. The pragma takes that form too,
  as `func unitize*[A: static Bases](m: MultivectorOf[A]): auto {.forwardResult, inline.} = ^m`. A
  run by hand built that form for `unitize`, `add` and `norm` at rga4d, on both backends.
- **P10, P11 and P13.** P10 and P11 edit aliases as P04 writes them, and P13 adds the alias
  `transform`. Each of these aliases then takes the pragma too. P10 also edits the line of imports
  that this proposal edits.
- **P08, `compound-tables`.** It gives `∩`, `∪`, `⊙`, `⊡` and `⊞` one table each. These five are
  operators that forward too, and each copies its result at pin. P08 removes that copy, so this
  proposal leaves them.
- **P21, `nimony-port`.** The port keeps the aliases of pin. Under Nimony an alias costs what its
  operator costs, in JavaScript too. So P21 takes the macro and its pragmas out again.

## Evidence

`laws.nim` holds each alias to its operator, on 32 seeded elements. An alias that takes a scalar,
a basis or a grade reads one element at each such value. The laws are these:

- code binds each alias as a value of a procedure type, which fixes the types of its parameters and
  of its result;
- code passes arguments by the names of the parameters of pin;
- each coefficient is equal with no tolerance, at runtime and at compile time;
- no result shares its array with the first operand;
- on Node, each alias calls `nimCopy` as often as its operator does, and builds as many arrays;
- the macro refuses a body that is an operand, that calls a function by its name, or that holds a
  statement before its operator;
- `normCenter` still fails with its TODO.

The program holds 43 forms of aliases at rga4d and 51 at cga5d, on both backends. At pin it passes
on C, and fails on Node.

Eleven mutants of the change fail the laws or the build on Node:

- `dualWeight` forwards to `★`;
- `subtract` swaps its operands;
- `subtract` swaps the names of its parameters;
- `reverse` loses the pragma;
- `reverse` is a template;
- `negate` returns its operand;
- `normCenter` returns a value;
- the guard refuses an operand and a call by name alone;
- the guard lets a statement through;
- the macro leaves out the branch of compile time;
- the macro leaves out `asmNoStackFrame`.

`timing.nim` calls five aliases on 1 024 seeded pairs, and gives the median of 41 rounds, twice. The
forms take turns inside each round, so each ratio compares times of one run. Six runs by hand on
2026-12-22 give twelve ratios for each cell: the median, and then the least and the greatest. They
ran on a Xeon of family 6 model 85, with Nim 2.4.0, gcc 13.3.0, Node 22.24.0 and `-d:release`. Each
ratio is the time of this change over that of library commit `7ef9f4d`.

| Alias | Node, rga4d | Node, cga5d | C, rga4d | C, cga5d |
|-------|------------:|------------:|---------:|---------:|
| `attitude` | ×0.53 (0.36 to 0.61) | ×0.55 (0.36 to 0.63) | ×1.00 | ×1.00 |
| `add` | ×0.63 (0.44 to 0.99) | ×0.73 (0.63 to 0.80) | ×1.00 | ×1.00 |
| `wedge` | ×0.68 (0.56 to 0.80) | ×0.85 (0.68 to 0.93) | ×1.00 | ×1.00 |
| `unitize` | ×0.66 (0.61 to 0.74) | ×0.66 (0.58 to 0.72) | ×1.00 | ×1.00 |
| `projectOrthogonal` | ×0.78 (0.64 to 1.03) | ×0.90 (0.80 to 0.97) | ×1.00 | ×1.00 |

A twin of each alias runs the same code, so its ratios to the alias are the spread of unchanged
code. On Node, they read ×0.61 to ×1.27, and widest for `add` at rga4d. In eight of the ten cells,
each ratio of this change stands below each ratio of the twin in that cell. In the other two, `add`
and `projectOrthogonal` at rga4d, the two ranges overlap, so there the counts carry the gain. On C,
single ratios read ×0.85 to ×1.29, and those of the twin ×0.83 to ×1.14. So C shows no gain and no
loss.

The form that drops the copy alone ran by hand on the same day and host. It returned through `emit`,
with no `asmNoStackFrame`. Over the first four aliases of the table, it read ×0.80 to ×1.23 of that
commit on Node.

A fourth form calls the operator itself. The medians of the alias read ×0.92 to ×1.03 of that form
on Node. So an alias costs about what its operator does.

Its evaluation of 2027-01-01 moves no function of the bench, at rga4d and at cga5d. So the C of each
measured operator is that of pin, and the 322 time ratios, ×0.99 to ×1.01, are what equal code reads
here. The bench calls operators and no alias. So a run by hand compared the C that Nim emits for
`laws.nim`, which calls each alias, against that of pin. With the numbers of symbols removed, no
line differs at rga4d or at cga5d.
