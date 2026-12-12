# P15: Narrow each element at the scale of its part

**What it is.** `toMultivectorOf` drops a coefficient only where `grade` counts it as zero. That
bound is the tolerance times the largest absolute value of its part. In a conformal algebra it is
at least 16 rounding units of the largest coefficient. At pin the narrowing drops a coefficient
only within the tolerance of max(1, |x|), so only near zero. One private function now holds the
bound, and both `grade` and the narrowing call it.

**What it is for.** A finite element narrows to the type of a grade exactly where `grade` reads
that grade. At pin a far object of one grade often cannot narrow to the type of its grade, since
the noise of a product grows with the size of the object.

**What it costs.** A narrowing that drops a basis first reads the scale of each part that holds a
dropped basis. In a conformal algebra it also scans every coefficient. A widening drops nothing,
so it reads no bound.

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
- **P99, `nimony-port`.** The port copies `toMultivectorOf` of pin, with its check. Once this
  proposal lands, the copy keeps the rule of pin until the port takes this change.

## Evidence

### Before and after

At cga5d, a round point at x = 1e6 holds a stray of 1e-6 in its trivector `E3215`. Runs by hand on
2026-12-12, on a copy of the library at pin with its bases applied:

- **Before, on P07.** `grade` reads 1. The narrowing to the type of grade 1 stops: `Attempt to
  convert mutlivector with coefficient conflict; got 0.000001 for E3215`.
- **After, with this proposal.** The narrowing succeeds, and the narrowed point reads grade 1.

### Laws

### Narrowings of far objects

### Speed
