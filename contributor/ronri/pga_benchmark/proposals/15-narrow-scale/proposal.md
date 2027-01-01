# P15: Narrow each element at the scale of its part

**What it is.** `toMultivectorOf` drops a coefficient only where `grade` counts it as zero. That
bound is the tolerance times the largest absolute value of its part, and at least the tolerance. In
a conformal algebra it is also at least 16 rounding units of the largest coefficient. At pin the
narrowing drops a coefficient only within the tolerance of max(1, |x|), so only near zero. One
private function now holds the bound, and both `grade` and the narrowing call it.

**What it is for.** A finite element that `grade` reads as one grade narrows to the type of that
grade, and to the type of no other grade. At pin a far object of one grade often cannot narrow to
the type of its grade, since the noise of a product grows with the size of the object. At cga5d, pin
narrows 24 of 56 objects moved once at deviation 1e4, and this proposal narrows all 56.

**What it costs.** A narrowing that drops a basis first reads the scale of each part that holds a
dropped basis. In a conformal algebra it also scans every coefficient. At cga5d a whole multivector
narrows in ×1.31 the time of library commit `7ef9f4d` at 64 bits, and in ×1.65 to ×1.70 at 32 bits.
A widening drops nothing, so it reads no bound.

## Problem

At pin, `toMultivectorOf` asserts each coefficient that it drops through the private `=~` of two
scalars. That comparison weighs the coefficient against max(1, |x|) of itself, so the tolerance is
absolute below 1. A product of large terms leaves stray coefficients in the other grades of its
result, and their noise grows with the size of the terms. So typed code that narrows the result of
a product stops on far objects. P09 states such a product: a `Motor` applied to a `Point` returns
more bases than its value holds.

P07 counts a coefficient as zero at the scale of its part, but only in `grade` and `=~`. So under
P07 `grade` can read a far point as grade 1, and its narrowing to the type of grade 1 still stops.
Step 6 of the order of work on basis sets (#959) asks for a narrowing at scale, by the test that
P07 settles (#1294D1 b).

## Idea

- **One bound.** `boundZero` gives the bound of one part of a multivector: the tolerance times
  `scale` of that part, and in CGA at least `rounding`. `grade` reads it, so the change of `grade`
  is a move of its bound into the function, and no change of its rule.
- **Rounding.** `rounding` gives 16 rounding units of the largest coefficient in CGA, and 0 in RGA.
  A caller reads it once for each multivector and passes it to `boundZero` for each part.
- **Narrowing.** `convertByBasis` walks the parts of `CAYLEYS_PARTS`, as `grade` does. For each part
  that holds a dropped basis, it asserts each dropped coefficient against the bound of that part.
  The scale reads the bases of the source type alone. Then it copies each coefficient that both
  types hold.
- **Widening.** Where the target type holds each basis of the source, the set of dropped bases is
  empty at build time. So the narrowing reads no scale and no rounding.
- **Not finite.** A NaN coefficient is never within a bound, so a dropped NaN stops the narrowing.
  An infinite coefficient makes the bound of its part infinite, so the narrowing stops on each
  coefficient that it drops from that part, an exact zero included. In CGA it also makes
  `rounding` infinite, so the narrowing stops on each coefficient that it drops.
- **Comparison of scalars.** The narrowing no longer reads the private `=~` of two scalars. That
  function stays, since the suites of the library reach it through `multivectors {.all.}`.

## Alternatives

- **The scale of the whole element.** Weigh each dropped coefficient against the largest
  coefficient of the element. It reads one scan in place of one scan for each part. Rejected: it is
  a second zero test beside that of `grade`. So an element could narrow to the type of a grade that
  `grade` does not read, as P11's own scan in `^∘` already can.
- **`assert` in place of `doAssert`.** The check would then vanish under `-d:danger`, with its cost.
  Rejected: pin asserts through `doAssert`. A narrowing that loses a coefficient gives a wrong value
  with no notice, so this proposal keeps the check of pin and changes only its bound.
- **An `Option` result.** `toMultivectorOf` would return none where a coefficient does not count as
  zero. Rejected here: it changes the signature that every typed caller reads. A narrowing that
  loses a coefficient is a fault of the caller, as at pin, and not an expected absence.

## Costs

- **Time of a narrowing.** It reads the scale of each part before it drops a basis. In CGA it also
  scans every coefficient for the largest. Evidence, Speed, gives the figures.
- **Narrowing loses up to its bound.** In CGA the bound is at least 16 rounding units of the largest
  coefficient, and `=~` of P07 has no such floor. So in CGA a narrowed element can differ from its
  source under `=~` once widened. In RGA each narrowed element of the laws equals its source once
  widened, and a law holds it.
- **Infinity in RGA.** An infinite coefficient makes `grade` read no grade. In RGA a coefficient
  dropped from another part still drops. So there a narrowing can succeed on an element that
  `grade` reads as no grade.
- **Code of `grade`.** At rga4d its machine code is the same as under P07. At cga5d it holds the
  same 396 instructions and 9 calls, but register use and scheduling differ in 33 lines. Its time is
  unmeasured.

## Open decisions

None.

## Landing

- **P07, `part-scale`.** This proposal builds on P07, and so on P04 and P14 below it. It quotes
  `scale` and the bound of `grade` as P07 writes them, and `convertByBasis` as P04 leaves it.
- **P10, `homogeneous-scalar`.** Its suites narrow a multivector to `MultivectorScalars` in `sqrt`
  and `sqrtAnti`. Once both land, those narrowings read the bound of this proposal.
- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, above P07.
  There one function for each part checks the coefficients that a narrowing drops.

## Evidence

### Before and after

At cga5d, a round point at x = 1e6 holds a stray of 1e-6 in its trivector `E3215`. Runs by hand on
2026-12-12, on a copy of library commit `7ef9f4d` with its bases applied:

- **Before, on P07.** `grade` reads 1. The narrowing to the type of grade 1 stops: `Attempt to
  convert mutlivector with coefficient conflict; got 0.000001 for E3215`.
- **After, with this proposal.** The narrowing succeeds, and the narrowed point reads grade 1.

### Laws

The evaluation of 2027-01-01 holds each of its 6 claims, on a Xeon of family 6 model 167. The suites
pass at rga4d and cga5d, at 64 and at 32 bits. `laws.nim` passes at rga3d, rga4d, cga4d and cga5d,
at both widths, and `timing.nim` runs at rga4d, cga4d and cga5d.

- Each finite element of each population that `grade` reads as one grade narrows to the type of
  that grade, and to the type of no other grade. Each one that narrows reads its grade after.
- An element whose every coefficient counts as zero narrows to every type.
- In RGA each finite narrowed element equals its source once widened. In CGA, runs by hand on
  2026-12-12 count the narrowed elements that differ from their source under `=~`. They are 27 of
  1 569 at cga4d and 45 of 2 146 at cga5d at 64 bits, and 174 of 1 569 and 126 of 1 609 at 32 bits.
- An element of one parity narrows from the type of its parity as from the whole element.
- A coefficient on the bound of its part drops. A stray in the part of scale 1 beside a far point
  stops the narrowing, though the bound of the whole element would drop it.
- A dropped coefficient that is not finite stops the narrowing. So does an exact zero dropped from
  the part of an infinite coefficient, and in CGA from any part.

### Narrowings of far objects

`laws.nim` prints how many objects moved once narrow to the type of the grade of their kind. A
coordinate of each point has the deviation of its row. Runs on 2026-12-12, at 64 bits:

| Deviation | rga3d     | rga4d     | cga4d       | cga5d       |
| --------- | --------- | --------- | ----------- | ----------- |
| 1e3       | 16 and 16 | 24 and 24 | 40 and 40   | 56 and 56   |
| 1e4       | 16 and 16 | 24 and 24 | 29 and 40   | 24 and 56   |
| 1e6       | 16 and 16 | 24 and 24 | 29 and 40   | 27 and 56   |
| 1e8       | 11 and 16 | 2 and 24  | 12 and 40   | 5 and 56    |

Each cell gives pin, then P15, of every readable object: 16, 24, 40 or 56 at each row. At 32 bits
pin narrows fewer. At deviation 1e4 it narrows 11 of 16 at rga3d, 5 of 24 at rga4d, 13 of 40 at
cga4d and 5 of 56 at cga5d, and P15 narrows each one. From 1e5 most far objects at rga4d and cga5d
overflow at 32 bits, so no law reads them.

### Speed

`timing.nim` narrows 1 024 points at deviation 1 000, and gives the median of 41 rounds. Each rule
runs in a wrapper behind the gcc attributes `noinline` and `noipa`. So the optimiser sees neither
the timed loop nor the memory that the wrapper writes. Two runs by hand on 2026-12-12 give each time
under P15 over that of library commit `7ef9f4d`. They ran on a Xeon of family 6 model 173, with Nim
2.4.0, gcc 13.3.0 and `-d:release`:

| Build          | Whole           | Odd             | Widen           |
| -------------- | --------------- | --------------- | --------------- |
| rga4d, 64 bits | ×0.73 to ×0.78  | ×1.78 to ×1.94  | ×1.01 to ×1.03  |
| cga4d, 64 bits | ×0.92 to ×0.99  | ×1.09 to ×1.40  | ×1.00 to ×1.07  |
| cga5d, 64 bits | ×1.31 to ×1.32  | ×2.09           | ×1.19 to ×1.20  |
| rga4d, 32 bits | ×1.14 to ×1.35  | ×1.37 to ×2.03  | ×0.99 to ×1.03  |
| cga4d, 32 bits | ×1.69           | ×1.02 to ×1.05  | ×1.21           |
| cga5d, 32 bits | ×1.65 to ×1.70  | ×1.54 to ×1.57  | ×1.20 to ×1.21  |

- **Band.** A twin of the wrapper of P15 runs the same code, and reads ×0.97 to ×1.13 of P15. A
  widening runs the same instructions under both rules, in another order of blocks, and reads up to
  ×1.21. The order was read at cga5d, at 64 bits. So a ratio within ×0.97 to ×1.21 shows no cost of
  the rule.
- **Noise.** In one run the twin read ×0.77, where P15 read 28% slower than in the other run. That
  is the widening at cga4d, at 64 bits. The second run at rga4d, 32 bits, read each time ×1.3 to
  ×2.1 that of the first.
- **Above the band.** In both runs, the odd type narrows slower at rga4d and cga5d, at each width. A
  whole multivector narrows slower at cga5d at each width, and at cga4d at 32 bits.
- **Calls.** gcc inlines the copy of pin into its wrapper. It calls `convertByBasis` of P15, which
  calls `rounding` and `scale` for each part, also in RGA.
- **Whole at rga4d.** At 64 bits a whole multivector narrows in ×0.73 to ×0.78 the time of pin,
  below the band. Why it runs faster is unmeasured.
- **Whole at cga5d.** At 64 bits a whole multivector narrows to the type of grade 1 in 58 to 59 ns,
  against 44 to 45 ns under the rule of pin.
