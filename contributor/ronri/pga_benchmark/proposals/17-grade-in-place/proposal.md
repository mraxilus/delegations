# P17: Write grade into its result in place

**What it is.** `grade` keeps the grade in a local while it walks the bases, and writes its result
once at the end, in place. `gradeAnti` writes its result the same way. The result type, the
signatures and each verdict stay as at pin.

**What it is for.** On the JS backend, each read of a k-vector at pin copies its option twice, and
`gradeAnti` copies it four times. With this change, `grade`, `gradeAnti` and `isMixed` copy nothing.
A read of `grade` then takes ×0.36 to ×0.53 of the time of library commit `7ef9f4d` on Node.

**What it costs.** The library writes two private fields of `Option` of `std/options`. So a rename
of these fields in a later Nim fails the build of the library, in the one routine that writes them.

## Problem

`grade` returns `Option[Grade]`, and builds it through `some`. On the JS backend, Nim copies an
object wherever code assigns it to the result of a routine, the result of a call too. So `some`
copies its new option, and `result = some(...)` copies it again. `gradeAnti` reads `grade`, then
calls `some` too.

pga_visualiser counted the cost in one still frame of its largest demo, on
[its issue (#1496)](https://github.com/mraxilus/delegations/issues/1496). The frame holds 5 038
objects, and reads the grade of each one once. Those reads made 10 076 of the 10 225 outermost
copies that the library made in that frame. It counted at pin, with Nim 2.4.4 and Chromium
153.0.8010.12, on 2026-12-18.

A copy of an option calls `nimCopy` once for the object and once for each of its two fields. So
`copies.nim` counts 6 calls for each read of a k-vector at pin, 12 for `gradeAnti` and 15 for a
mixed element.

## Idea

- **One write.** The walk holds the grade and a flag in two locals. The result is written once,
  after the walk. A mixed element returns before that, so its result stays the empty option that
  each routine starts with.
- **`fill`.** This private routine writes both fields of an option in place. `privateAccess` of
  `std/importutils` opens the two fields inside `fill` alone. So one place knows them.
- **Zero.** The local starts at the lowest grade. So an element whose every coefficient counts as
  zero reads grade 0, as at pin, with no case of its own.

## Alternatives

- **A form that writes a target and returns `bool`, with `grade` as its wrapper.** Rejected: each
  caller of `grade` still pays both copies, and the library holds two forms of one routine.
- **A packed grade in a `distinct int8`, where −1 says none.** Rejected: it changes the result
  type, so each caller changes too. On Node, it took about the same time as a write in place.
- **A local for the walk, then one `some` at the end.** Rejected: it counts 6 calls of `nimCopy`,
  as pin does.
- **`none(Grade)` or `reset` for a mixed element.** Rejected: they count 6 and 3 calls, for an
  option that stays empty.

pga_visualiser uses the first form for the reads of its frame. This project named that form for
this proposal on #1496 (fact #1496D1). It took this one instead, since it serves each caller with
no second name. Both forms copy nothing.

## Costs

- **Private fields.** `Option` of `std/options` names its fields `val` and `has`, and exports
  neither. They hold those names in Nim 2.4.0 and in 2.4.4. A rename there fails the build in
  `fill`, and cannot change a verdict in silence.
- **Time on C.** The C backend makes no such copy, so the runs show no clear gain there. Evidence
  gives the figures.
- **Import.** `pga/multivectors.nim` imports one more module of the standard library.

## Open decisions

None.

## Landing

- **P07, `part-scale`.** It replaces the whole of `grade` at pin, and edits the line of imports too.
  So the second of the two to land takes the first by hand. In `grade` of P07, the two locals and
  the one `fill` take the place of `result = some(b.grade)`, `none[Grade]()` and the last line.
- **P15, `narrow-scale`.** It changes the bound of `grade` as P07 writes it. Its quote holds the
  line `if bound == Inf: return none[Grade]()`, so it takes this change together with P07.
- **P21, `nimony-port`.** The port keeps `grade` of pin. Under Nimony the option costs no copy, and
  no other module reaches its private fields. `deviations.md` of P21 gives both, under Layer 0.

## Evidence

`laws.nim` holds `grade`, `gradeAnti` and `isMixed` to a copy of the rule of pin. It reads each
basis alone at 12 values, which stand on both sides of the tolerance and on it. Infinity and NaN
are two of them. It also reads each ordered pair of bases at each pair of these values, and 4 096
seeded elements. That is 38 848 reads at rga4d and 147 328 at cga5d. The corpus holds no subnormal
coefficient. The laws run on C at 64 and at 32 bits, and on Node.

Three mutants of the change fail the laws. One gives a mixed element the grade of its first basis.
One reads the tolerance as strict. One gives the grade as the antigrade.

`copies.nim` counts each `nimCopy` call of each read, on Node. It reads zero, each basis alone, a
mixed element, and each whole grade. With the change, each read counts none at rga3d, rga4d, cga4d
and cga5d. At pin, each read fails it.

`timing.nim` reads the grade of 2 048 seeded elements, one in eight of them mixed. It gives the
median of 41 rounds, twice. The forms take turns inside each round, so each ratio compares times of
one run. Two runs by hand on 2026-12-22 give each time of this change over that of the rule of
library commit `7ef9f4d`. They ran on a Xeon of family 6 model 85, with Nim 2.4.0, gcc 13.3.0, Node
22.24.0 and `-d:release`.

| Backend | Algebra | Against that commit | Twin against this change |
|---------|---------|------------:|-------------------------:|
| Node | rga4d | ×0.36 to ×0.48 | ×0.77 to ×0.98 |
| Node | cga5d | ×0.43 to ×0.53 | ×0.89 to ×1.18 |
| C | rga4d | ×0.95 to ×1.04 | ×0.98 to ×1.01 |
| C | cga5d | ×0.89 to ×0.98 | ×1.03 to ×1.07 |

The twin runs the same code as the change, so its column is the spread of unchanged code. On Node,
the gain stands far outside it. On C at rga4d, the change reads on both sides of that commit, so
these runs show no gain and no loss. At cga5d, it reads 2% to 11% under it, and the twin spreads by
up to 7%. So a small gain is likely there, and these runs do not show it.

Its evaluation of 2027-01-01 moves only code that reads a grade. At cga5d, the C of `grade` falls
from 1 797 lines to 401, and that of the partner `⊛`, which calls it, from 2 233 to 837. The bench
times the partner in five rows, at ×0.89 to ×0.95 of pin, on a Xeon of family 6 model 167. The other
317 rows run unchanged code, and read ×0.96 to ×1.03.

That gain in the partner is likely the place of its code, and not its work. The evaluation of P10
leaves the C of the partner as at pin, and reads the same five rows at ×0.89 to ×0.95. Two
evaluations of this proposal at library commit `7ef9f4d` read them at ×0.98 to ×1.08 on a Xeon of
model 207, and at ×0.94 to ×0.97 on one of model 85. So no evaluation shows a gain of the partner
apart from its place.
