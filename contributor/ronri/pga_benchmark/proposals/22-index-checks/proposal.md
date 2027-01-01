# P22: Drop the index checks that the build already made

**What it is.** One line, `{.push boundChecks: off.}`, stands at the top of `pga/operators.nim`. So
no line of that module checks an index as it runs. Every signature and every result stays as at pin.

**What it is for.** `nim js` keeps the check of each index, also where the index is a constant. So a
geometric product at rga4d calls a check hundreds of times on a page. Without the checks, it takes
0.61 µs in Chromium in place of 2.27, and at cga5d 1.01 in place of 10.22. In C, some operators
built from others gain too: a support at rga4d takes ×0.54 to ×0.58 of pin.

**What it costs.** An index of this module that missed its array would no longer stop the program.
On a page, its result would be `NaN`. In C, it would read or write other memory. None can miss
today, since `m[b]` turns each basis into a place of its type.

## Problem

Each operator writes one line for each basis, as `result[E1] = m[E1] * n[E41] - ...`. Each `m[E1]`
reads an array at a place that the build knows. The C backend works each place out, and keeps no
check. Nim 2.4.4 with `-d:release` keeps `chckIndx(place, 0, 15)` on the JS backend for each one.

V8 inlines a small function into its caller, up to a budget for each caller. An operator with
hundreds of checks passes that budget, so V8 makes a real call for each check that is left. At
cga5d, an operator also passes the size that V8 optimises at all. Evidence, V8, shows both.

In C, Nim marks a routine that indexes an array as one that can fail, also where each index is a
constant (`compiler/sempass2.nim`, line 1790). So each caller tests an error flag after the call. An
operator built from others, as a support, tests it after each step, and clears memory for a step
again.

## Idea

- **One line for the module.** The switch stands before the operators, and ends with the file, as
  each `push` of Nim does. So it reaches each operator that a macro writes there, and no code of a
  caller.
- **Why no index can miss.** `m[b]` gives each place the type `range[0..B.card-1]`, which fits the
  array of each basis-set type, narrow ones too. It also refuses a basis that the type lacks,
  through a `doAssert` that the switch leaves in place. Where a constant misses, Nim stops the
  build, with the switch and without it.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| Mend the JS backend of Nim, which checks constants too | It waits for a release of Nim |
| The switch inside each body that a macro writes | Two places for one rule, and the same counts |
| The same line in `pga/multivectors.nim` too | C loses two checks that it needs there |
| `--boundChecks:off` on the build of each caller | A caller loses the checks of its own code |
| `-d:danger` | It drops the checks of the caller too |

## Costs

- **A wrong index stays silent.** Code that someone later writes into this module with an index of
  another type gets no check. The comment beside the line says why the present code needs none.
- **The partner `⊛` still checks.** It calls `grade`, which stands in `pga/multivectors.nim`. At
  cga5d it makes 33 checks on a page for one element, against 1 357 at pin.
- **A simple operator gains little in C.** Inlined, each of the six operators of `timing.nim` reads
  ×0.97 to ×1.06 of pin. Alone, one with little work gains the most: `★m` at rga4d takes 11.2 ns in
  place of 19.2.
- **The gain of a real page is not measured.** In `pga_visualiser`, the library takes 22 to 31% of
  the script at its largest demo. So its script there can run at most 1.28 to 1.45 times as fast.

## Open decisions

None.

## Landing

- **Each other proposal.** The edit quotes one line of the header, so it applies before or after
  each one. The typed operators of P04 stand in this module too, so they lose their checks with it.
- **P14, `typed-sums`.** Its sums stand in `pga/multivectors.nim`, and it writes the same switch
  around the lines of each sum. So the two share no line.
- **P21, `nimony-port`.** The port needs no such line. Nimony 6.0.0 proves each constant index, and
  leaves its check out. A program built with it on 2027-01-01 at rga4d, under `-d:release`, holds no
  check in the C of `⟑` and of `∧`.

## Evidence

`laws.nim` runs every operator of the module on Node: 33 at a rigid algebra, and 44 at a conformal
one. It holds three laws:

- No operator checks an index, and `⊛` does so in `grade` alone. At pin this law fails at the first
  operator.
- No index misses its array. A trap counts each index past the end of an array, and a read that
  misses a constant table gives `NaN`.
- An index of a caller past the end of a `seq` still raises `IndexDefect`. This one holds in C too.

The C backend compiles the same source, so the second law holds its indexes as well. Three mutants
fail the laws at rga4d. One ends the switch before the last operators, one reads a table of 4
numbers by basis, and one writes an array of 4 so.

`timing.nim` times six operators over whole multivectors, as P14 times its sums. These are runs by
hand on 2027-01-01, at pin `681633c`, on a Xeon of family 6 model 167. They were built with Nim
2.4.4, gcc 13.3.0 and `-d:release`. Each figure is the median of 7 runs, in ns for one result.

On a page, in Chromium 159, with `-d:timing.objects=8192`, since the clock of a page is coarse:

| Operator | Pin, rga4d | This change | Pin, cga5d | This change |
|----------|-----------:|------------:|-----------:|------------:|
| `m ⟑ n` | 2 270 | 610 | 10 220 | 1 010 |
| `m ⟑ n ⟑ ~m` | 5 710 | 1 730 | 22 690 | 2 690 |
| `m ∧ n` | 1 160 | 590 | 2 800 | 710 |
| `m ∨ n` | 1 110 | 660 | 2 820 | 710 |
| `m ∙ n` | 700 | 660 | 820 | 740 |
| `★m` | 680 | 660 | 780 | 700 |

The runs of one cell spread by up to a third: `m ⟑ n` at cga5d takes 855 to 1 172 ns with this
change. The issue, [the index checks (#2239)](https://github.com/mraxilus/delegations/issues/2239),
gives 1 660 there, from three runs over 1 024 objects. With this change, each product of two at
rga4d is near `★m`, which only moves numbers. So a new array for each result likely takes most of it
(not measured).

**V8.** In Node 22.24 held to one core, I raised the budget for inlining alone. Then `m ⟑ n` of pin
at rga4d falls from 1 901 to 305 ns, and this change gives 293. At cga5d that budget alone leaves it
at 95.0 µs. With a larger limit on the size of an optimised function too, it falls to 0.73 µs, and
this change gives 0.61. Each is the median of 3 runs on 2027-01-01. The flags are
`--max-inlined-bytecode-size-cumulative`, `--max-inlined-bytecode-size` and
`--max-optimized-bytecode-size`.

In C, over 1 024 objects, where nothing inlines the operator:

| Operator | Pin, rga4d | This change | Pin, cga5d | This change |
|----------|-----------:|------------:|-----------:|------------:|
| `m ⟑ n` | 57.9 | 59.3 | 263.8 | 249.8 |
| `m ⟑ n ⟑ ~m` | 91.8 | 91.0 | 507.4 | 493.4 |
| `m ∧ n` | 34.8 | 30.2 | 74.3 | 67.0 |
| `m ∨ n` | 33.4 | 27.4 | 75.4 | 67.4 |
| `m ∙ n` | 19.5 | 12.2 | 26.1 | 21.6 |
| `★m` | 19.2 | 11.2 | 22.2 | 14.9 |

Its evaluation of 2027-01-01, on that Xeon, passes each claim at rga3d, rga4d, cga4d and cga5d. The
counts of multiplies and adds stay as at pin. At the rigid algebras, the C of 11 functions loses
each test of the error flag. So does that of 15 at the conformal ones, and the partner `⊛` keeps 101
of 109 at cga5d. An operator built from others also clears less memory: a support at rga4d clears
256 bytes in place of 384. These are the ratios of their times to pin, each over every kind of
operand:

| Operator | rga3d | rga4d | cga4d | cga5d |
|----------|------:|------:|------:|------:|
| support `∩`, `∪` | ×0.94 to ×0.97 | ×0.54 to ×0.58 | | |
| cocarrier `⊞` | | | ×0.56 | ×0.67 |
| center `⊙` | | | ×0.52 | ×0.77 |
| container `⊡` | | | ×0.44 | ×0.96 to ×0.97 |
| partner `⊛` | | | ×0.76 to ×0.78 | ×0.96 |
| four projections | ×0.98 to ×1.03 | ×0.99 to ×1.01 | ×0.95 to ×1.04 | ×0.98 to ×1.05 |

The other measurands read ×0.93 to ×1.07 of pin. Functions that a change leaves alone read ×0.95 to
×1.04 over the evaluations, likely as the place of their code moves. So the container and the
partner at cga5d show no gain that stands apart from that. Under P10, whose C of the partner is that
of pin, the partner reads ×0.89 to ×0.96 too. Two projections at cga5d read ×1.05, just past that
range, and why is not known.
