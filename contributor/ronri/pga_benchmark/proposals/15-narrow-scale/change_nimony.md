# Narrow each element at the scale of its part, on the Nimony port

This is P15 written on P21, P04 and P07. It drops and refuses the coefficients that `change.md`
says.

- **One function for each part.** `checkDropped[A, B, P]` checks the coefficients of part `P` that
  the narrowing from `A` to `B` drops. Its condition reads the masks of the three sets, so a part
  that drops nothing finds no bound, and a widening runs none of it.
- **`boundZero` and `rounding`** serve `grade` and the narrowing, as in `change.md`.

### Evidence

One program narrows a sample for each of 1 200 numbers, in a process of its own, from four types to
seven. The samples hold noise of a product at three sizes, NaN and infinities. P15 for Nim 2 refuses
the same samples, and the kept ones have the same bits. That holds at rga3d, rga4d, cga3d and cga5d,
where about half of the samples are refused.

The two programs of P04 agree with P15 for Nim 2 too. They hold each operator over each named type
at all nine algebras, and over whole multivectors at rga3d, rga4d, cga3d and cga5d. The suites of
the library pass at all nine.

## Edit `pga/multivectors.nim`

```nim
    if m.elements[i].magnitude > result: result = m.elements[i].magnitude


func isEqualWithin[B, P: static Bases](m, n: MultivectorOf[B]): bool {.inline, untyped.} =
  ## Determine if part of two multivectors differs by no more than tolerance at its scale.
```

```nim
    if m.elements[i].magnitude > result: result = m.elements[i].magnitude


func rounding[B: static Bases](m: MultivectorOf[B]): Coefficient {.inline, untyped.} =
  ## Get 16 rounding units of largest coefficient in CGA, and zero in RGA.
  ##   Conformal product leaves rounding of its largest terms in parts far smaller than they are.
  result = Coefficient(0.0)
  when IS_CONFORMAL:
    for i in 0..<B.len:  # By branch, which passes over NaN where `max` would take it.
      if m.elements[i].magnitude > result: result = m.elements[i].magnitude
    result = Coefficient(16.0) * epsilon(Coefficient) * result


func boundZero[B, P: static Bases](m: MultivectorOf[B]; rounding: Coefficient): Coefficient
  {.inline, untyped.} =
  ## Get bound at or under which coefficient of part counts as zero, i.e. tolerance of its scale.
  ##   In CGA, bound is at least `rounding` of multivector.
  ##   Infinite coefficient in part makes bound infinite.
  ##     In CGA, infinite coefficient anywhere makes each bound infinite, through `rounding`.
  max(TOLERANCE_ABS * scale[B, P](m), rounding)


func isEqualWithin[B, P: static Bases](m, n: MultivectorOf[B]): bool {.inline, untyped.} =
  ## Determine if part of two multivectors differs by no more than tolerance at its scale.
```

## Edit `pga/multivectors.nim`

```nim
func toMultivectorOf*[A, B: static Bases](m: MultivectorOf[A]): MultivectorOf[B] {.inline.} =
  ## Convert between compatible multivector forms.
  result = default(MultivectorOf[B])
  for b in A:
    if b in B:
      result[b] = m[b]
    else:
      doAssert m[b] =~ 0.0,
        &("Attempt to convert multivector with coefficient conflict; got `", m[b],
          "` for `", b, "`.")
```

```nim
func checkDropped[A, B, P: static Bases](m: MultivectorOf[A]; rounding: Coefficient)
  {.inline, untyped.} =
  ## Stop where narrowing from `A` to `B` drops coefficient of part that does not count as zero.
  ##   Part that drops no basis finds no bound. Condition spells sets by masks, since those fold.
  when (A.mask and P.mask and not B.mask) != 0'u64:
    let bound = boundZero[A, P](m, rounding)
    for i, b in unrolled(A, P):
      if b notin B:
        doAssert m.elements[i].magnitude <= bound and bound < Inf,
          &("Narrow only coefficient that counts as zero; got `", m.elements[i], "` for `", b,
            "`, at bound `", bound, "`.")


func toMultivectorOf*[A, B: static Bases](m: MultivectorOf[A]): MultivectorOf[B]
  {.inline, untyped.} =
  ## Convert between compatible multivector forms.
  ##   Drop coefficient only where `grade` counts it as zero, at scale of its part in `A`.
  ##     So finite element of one grade narrows to type of that grade, and of no other grade.
  ##     Element whose every coefficient counts as zero narrows to every type.
  ##   Stop on each coefficient dropped from part with infinite coefficient, exact zero included.
  ##     In CGA, that part is each part, as `rounding` is infinite too.
  when (A.mask and not B.mask) != 0'u64:
    let rounding_m = m.rounding
    checkDropped[A, B, static(SETS_NAMED.parts.bulk.round)](m, rounding_m)
    checkDropped[A, B, static(SETS_NAMED.parts.weight.round)](m, rounding_m)
    when IS_CONFORMAL:
      checkDropped[A, B, static(SETS_NAMED.parts.bulk.flat)](m, rounding_m)
      checkDropped[A, B, static(SETS_NAMED.parts.weight.flat)](m, rounding_m)

  result = default(MultivectorOf[B])
  for b in A:
    if b in B: result[b] = m[b]
```

## Edit `pga/multivectors.nim`

```nim
  let bound = max(TOLERANCE_ABS * scale[B, P](m), rounding)
```

```nim
  let bound = boundZero[B, P](m, rounding)
```

## Edit `pga/multivectors.nim`

```nim
  var rounding = Coefficient(0.0)
  when IS_CONFORMAL:
    for i in 0..<B.len:  # By branch, which passes over NaN where `max` would take it.
      if m.elements[i].magnitude > rounding: rounding = m.elements[i].magnitude
    rounding = Coefficient(16.0) * epsilon(Coefficient) * rounding

  var grades = gradesWithin[B, static(SETS_NAMED.parts.bulk.round)](m, rounding) or
      gradesWithin[B, static(SETS_NAMED.parts.weight.round)](m, rounding)
  when IS_CONFORMAL:
    grades = grades or gradesWithin[B, static(SETS_NAMED.parts.bulk.flat)](m, rounding) or
        gradesWithin[B, static(SETS_NAMED.parts.weight.flat)](m, rounding)
```

```nim
  let rounding_m = m.rounding
  var grades = gradesWithin[B, static(SETS_NAMED.parts.bulk.round)](m, rounding_m) or
      gradesWithin[B, static(SETS_NAMED.parts.weight.round)](m, rounding_m)
  when IS_CONFORMAL:
    grades = grades or gradesWithin[B, static(SETS_NAMED.parts.bulk.flat)](m, rounding_m) or
        gradesWithin[B, static(SETS_NAMED.parts.weight.flat)](m, rounding_m)
```
