# Narrow each element at the scale of its part, on the Nimony port

This is P15 written on P21, P04 and P07. It drops and refuses the coefficients that `change.md`
says.

- **One loop checks what each part drops.** Its condition reads the masks of three sets: the part,
  and the two types. So a part that drops nothing finds no bound, and a widening runs no check.
- **The comparison of two coefficients goes.** Only the narrowing called it, and the tests of the
  port cannot reach it.
- **`boundZero` and `rounding`** serve `grade` and the narrowing, as in `change.md`.

### Evidence

The program of `comparison.md` narrows a sample for each of 1 200 numbers, in a process of its own,
from four types to seven. The samples hold noise of three sizes, NaN and infinities. P15 for Nim 2
refuses the same samples, and the kept ones have the same bits. That holds at all nine algebras, and
at cga3d with 32-bit floats. A narrowing that leaves rounding out shows in this program.

The program of P04 agrees with P15 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine.

## Edit `pga/multivectors.nim`

```nim
.}


func `=~`(a, b: Coefficient): bool =
  ## Compare approximate equality between scalars, i.e. 𝐬 ≈ 𝐬.
  (a - b).magnitude <= TOLERANCE_ABS * max(1.0, max(a.magnitude, b.magnitude))


iterator unrolled(bases, part: Bases): (int, Basis) {.plugin: "deps/emitters".}
  ## Repeat body for each basis of part that set holds, with its position in set.
```

```nim
.}


iterator unrolled(bases, part: Bases): (int, Basis) {.plugin: "deps/emitters".}
  ## Repeat body for each basis of part that set holds, with its position in set.
```

## Edit `pga/multivectors.nim`

```nim
    if m.elements[i].magnitude > result: result = m.elements[i].magnitude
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
    for parts in fields(SETS_NAMED.parts):
      for part in fields(parts):
        when (A.mask and part.mask and not B.mask) != 0'u64:  # Part that drops none needs no bound.
          let bound = boundZero[A, static(part)](m, rounding_m)
          for i, b in unrolled(A, static(part)):
            if b notin B:
              doAssert m.elements[i].magnitude <= bound and bound < Inf,
                &("Narrow only coefficient that counts as zero; got `", m.elements[i], "` for `", b,
                  "`, at bound `", bound, "`.")

  result = default(MultivectorOf[B])
  for b in A:
    if b in B: result[b] = m[b]
```

## Edit `pga/multivectors.nim`

```nim
  var rounding = Coefficient(0.0)
  when IS_CONFORMAL:
    for i in 0..<B.len:  # By branch, which passes over NaN where `max` would take it.
      if m.elements[i].magnitude > rounding: rounding = m.elements[i].magnitude
    rounding = Coefficient(16.0) * epsilon(Coefficient) * rounding

  var grades = 0'u  # One bit for each grade that some part holds beyond its bound.
  for parts in fields(SETS_NAMED.parts):
    for part in fields(parts):
      let bound = max(TOLERANCE_ABS * scale[B, static(part)](m), rounding)
```

```nim
  let rounding_m = m.rounding
  var grades = 0'u  # One bit for each grade that some part holds beyond its bound.
  for parts in fields(SETS_NAMED.parts):
    for part in fields(parts):
      let bound = boundZero[B, static(part)](m, rounding_m)
```
