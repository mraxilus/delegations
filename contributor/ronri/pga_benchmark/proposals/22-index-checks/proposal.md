# P22: Drop the index checks that the build already made

**What it is.** One line, `{.push boundChecks: off.}`, stands at the top of `pga/operators.nim`. So
no operator checks an index as it runs. Every signature and every result stays as at pin.

**What it is for.** `nim js` keeps the check of each index, also where the index is a constant. So a
geometric product at rga4d calls a check hundreds of times on a page. Without the checks, it takes
610 ns in Chromium in place of 2 270, and at cga5d 1 010 in place of 10 220. In C, an operator built
from others gains too: a support at rga4d takes ×0.55 to ×0.59 of pin.

**What it costs.** An index in this module that missed its array would no longer stop the program.
The type of each place fits its array, so none can miss. Two projections at cga5d read ×1.05 of pin
in C.

## Problem

Each operator writes one line for each basis, as `result[E1] = m[E1] * n[E41] - ...`. Each `m[E1]`
reads an array at a place that the build knows. The C backend works each place out, and keeps no
check. Nim 2.4.4 with `-d:release` keeps `chckIndx(place, 0, 15)` on the JS backend for each one.

V8 inlines a small function into its caller, up to a budget for each caller. An operator with
hundreds of checks passes that budget, so V8 makes a real call for each check that is left.

In C, Nim marks a routine that indexes an array as one that can fail, also where each index is a
constant (`compiler/sempass2.nim`, line 1790). So each caller tests an error flag after the call. An
operator built from others, as a support, tests it after each step, and clears memory for a step
again.

## Idea

- **One line for the module.** The switch stands before the operators, and ends with the file, as
  each `push` of Nim does. So it reaches each operator that a macro writes there, and no code of a
  caller.
- **Why no index can miss.** `m[b]` gives each place the type `range[0..B.card-1]`, which fits the
  array of each basis-set type, narrow ones too. So the type of the place is the check. Where the
  place is a constant that misses, Nim stops the build, with the switch and without it.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| The switch inside each body that a macro writes | It reads the same times, in two places |
| The same line in `pga/multivectors.nim` too | It gains nothing there, and C loses two checks |
| `--boundChecks:off` on the build of each caller | A caller loses the checks of its own code |
| `-d:danger` | It drops the checks of the caller too |

## Costs

- **A wrong index stays silent.** Code that someone later writes into this module with an index of
  another type gets no check. The comment beside the line says why the present code needs none.
- **A simple operator gains little in C.** Inlined, each of the six operators of `timing.nim` reads
  ×0.97 to ×1.06 of pin. Alone, one with little work gains the most: `★m` at rga4d takes 11.2 ns in
  place of 19.2.

## Open decisions

None.

## Landing

- **Each other proposal.** The edit quotes one line of the header, so it applies before or after
  each one. The typed operators of P04 stand in this module too, so they lose their checks with it.
- **P14, `typed-sums`.** Its sums stand in `pga/multivectors.nim`, and it writes the same switch
  around the lines of each sum. So the two share no line.
- **P21, `nimony-port`.** The port needs no such line. Nimony 6.0.0 proves each constant index, and
  leaves its check out. In the C of a program under `-d:release`, `⟑` and `∧` at rga4d hold none.

## Evidence

`laws.nim` holds three laws, in C and on Node. Each basis has a place of its own inside a whole
multivector, so no index of the module can miss. An index of a caller past the end of a `seq` still
raises `IndexDefect`. On Node, none of 12 operators calls a check. At pin the last law fails: `∧`
makes 178 checks at rga4d and 518 at cga5d.

`timing.nim` times six operators over whole multivectors, as P14 times its sums. These are runs by
hand on 2027-01-01, at pin `681633c`, on a Xeon of family 6 model 167. Each figure is the median of
7 runs, in ns for one result.

On a page, in Chromium 159, with `-d:timing.objects=8192`, since the clock of a page is coarse:

| Operator | Pin, rga4d | This change | Pin, cga5d | This change |
|----------|-----------:|------------:|-----------:|------------:|
| `m ⟑ n` | 2 270 | 610 | 10 220 | 1 010 |
| `m ⟑ n ⟑ ~m` | 5 710 | 1 730 | 22 690 | 2 690 |
| `m ∧ n` | 1 160 | 590 | 2 800 | 710 |
| `m ∨ n` | 1 110 | 660 | 2 820 | 710 |
| `m ∙ n` | 700 | 660 | 820 | 740 |
| `★m` | 680 | 660 | 780 | 700 |

Each row of this change is near the time of `★m`, which only moves numbers. So a new array for each
result likely takes most of it (not measured).

In C, alone and then inlined:

| Operator | Pin, alone, rga4d | This change | Pin, alone, cga5d | This change |
|----------|------------------:|------------:|------------------:|------------:|
| `m ⟑ n` | 57.9 | 59.3 | 263.8 | 249.8 |
| `m ⟑ n ⟑ ~m` | 91.8 | 91.0 | 507.4 | 493.4 |
| `m ∧ n` | 34.8 | 30.2 | 74.3 | 67.0 |
| `m ∨ n` | 33.4 | 27.4 | 75.4 | 67.4 |
| `m ∙ n` | 19.5 | 12.2 | 26.1 | 21.6 |
| `★m` | 19.2 | 11.2 | 22.2 | 14.9 |

Inlined, each of the twelve ratios reads ×0.97 to ×1.06 of pin.

Its evaluation of 2027-01-01, on that Xeon, passes each claim at rga3d, rga4d, cga4d and cga5d. The
counts of multiplies and adds stay as at pin. The C of 11 functions at the rigid algebras loses each
test of the error flag, and so does that of 15 at the conformal ones. The partner `⊛` keeps 101 of
109 at cga5d. An operator built from others also clears less memory: a support at rga4d clears 256
bytes in place of 384. These are the ratios of their times to pin, each over every kind of operand:

| Operator | rga3d | rga4d | cga4d | cga5d |
|----------|------:|------:|------:|------:|
| support `∩`, `∪` | ×0.92 to ×0.96 | ×0.55 to ×0.59 | | |
| cocarrier `⊞` | | | ×0.56 | ×0.66 |
| center `⊙` | | | ×0.53 to ×0.58 | ×0.77 to ×0.82 |
| container `⊡` | | | ×0.45 to ×0.49 | ×0.99 to ×1.00 |
| partner `⊛` | | | ×0.76 to ×0.83 | ×0.95 to ×0.98 |

The other measurands read ×0.92 to ×1.08 of pin, and the two antiprojections at cga5d ×1.05. Much of
that range is the clock of the processor, which steps by 8% while the bench runs, as [the clock of
the processor (#2272)](https://github.com/mraxilus/delegations/issues/2272) shows. The cause at
cga5d is not isolated.
