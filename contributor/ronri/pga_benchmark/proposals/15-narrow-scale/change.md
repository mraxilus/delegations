# Narrow each element at the scale of its part

At pin, `toMultivectorOf` stops where it drops a coefficient that is not zero at the absolute
tolerance. So a far object of one grade cannot narrow to the type of its grade. The rounding of a
product leaves noise in its other grades, and that noise grows with the size of the object.

This change drops a coefficient only where `grade` counts it as zero. That is the rule of P07: the
tolerance times the largest absolute value of its part, and at least the tolerance. In a conformal
algebra the bound is also at least 16 rounding units of the largest coefficient. So a finite element
that `grade` reads as one grade narrows to the type of that grade, and to the type of no other
grade. An element whose every coefficient counts as zero narrows to every type.

One private function, `boundZero`, now holds the bound, and both `grade` and the narrowing call it.
A second private function, `rounding`, gives the 16 rounding units, and it reads zero in a rigid
algebra. So the rule of the zero test has one copy.

An infinite coefficient makes the bound of its part infinite, and `grade` then reads no grade. So
the narrowing stops on each coefficient that it drops from such a part, an exact zero included. In
a conformal algebra the coefficient also makes `rounding` infinite, so each bound is infinite, and
the narrowing stops on each coefficient that it drops. In a rigid algebra, a coefficient that it
drops from another part still drops, though `grade` reads no grade for the element. At pin, an
infinite coefficient compares equal to zero, so the narrowing drops it with no notice.

A narrowing that drops no basis, as a widening does, reads no bound and checks no coefficient. A
part that holds no dropped basis reads no bound either.

The narrowing no longer reads the private `=~` of two scalars. That function stays, since the
suites of the library reach it through `multivectors {.all.}`.

This change builds on P07, `part-scale`, whose `scale`, `bases` and `grade` it quotes.

## Edit `pga/multivectors.nim`

```nim
func scale[B: static Bases](m: MultivectorOf[B], part: static Cayley1D): Coefficient =
  ## Get largest absolute value in part of multivector, and at least one.
  result = 1
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for b in part.bases(B):
      if abs(m[b]) > result: result = abs(m[b])
```

```nim
func scale[B: static Bases](m: MultivectorOf[B], part: static Cayley1D): Coefficient =
  ## Get largest absolute value in part of multivector, and at least one.
  result = 1
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for b in part.bases(B):
      if abs(m[b]) > result: result = abs(m[b])


func rounding[B: static Bases](m: MultivectorOf[B]): Coefficient =
  ## Get 16 rounding units of largest coefficient in CGA, and zero in RGA.
  ##   Conformal product leaves rounding of its largest terms in parts far smaller than they are.
  when IS_CONFORMAL:
    # Determine largest coefficient by branch, as `max` is slower here.
    var largest: Coefficient = 0
    when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
      for coefficient in m.elements:
        if abs(coefficient) > largest: largest = abs(coefficient)
    16 * epsilon(Coefficient) * largest
  else: 0


func boundZero[B: static Bases](
  m: MultivectorOf[B], part: static Cayley1D, rounding: Coefficient
): Coefficient {.inline.} =
  ## Get bound at or under which coefficient of part counts as zero, i.e. tolerance of its scale.
  ##   In CGA, bound is at least `rounding` of multivector.
  ##   Infinite coefficient in part makes bound infinite.
  ##     In CGA, infinite coefficient anywhere makes each bound infinite, through `rounding`.
  when IS_CONFORMAL: max(TOLERANCE_ABS * m.scale(part), rounding)
  else: TOLERANCE_ABS * m.scale(part)
```

## Edit `pga/multivectors.nim`

```nim
func convertByBasis[A, B: static Bases](m: MultivectorOf[A]): MultivectorOf[B] {.inline.} =
  ## Convert multivector of at least one basis between compatible forms, basis by basis.
  for b in A:
    doAssert b in B or m[b] =~ 0.0,
      &"Attempt to convert mutlivector with coefficient conflict; got `{m[b]}` for `{b}`."
    when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
      if b in B:
        result[b] = m[b]
```

```nim
func convertByBasis[A, B: static Bases](m: MultivectorOf[A]): MultivectorOf[B] {.inline.} =
  ## Convert multivector of at least one basis between compatible forms, basis by basis.
  ##   Drop coefficient only where `grade` counts it as zero, at scale of its part in `A`.
  ##     So finite element of one grade narrows to type of that grade, and of no other grade.
  ##     Element whose every coefficient counts as zero narrows to every type.
  ##   Stop on each coefficient dropped from part with infinite coefficient, exact zero included.
  ##     In CGA, that part is each part, as `rounding` is infinite too.
  const bases_dropped = Bases(A) - Bases(B)

  # Hold each dropped coefficient to bound of its part; widening drops none, so reads none.
  when bases_dropped.card > 0:
    let rounding = m.rounding
    for forms in CAYLEYS_PARTS.fields:
      for part in forms.fields:
        const bases_part = part.bases(bases_dropped)
        when bases_part.len > 0:  # Find no bound for part that drops nothing.
          let bound = m.boundZero(part, rounding)
          for b in bases_part:
            doAssert abs(m[b]) <= bound and bound < Inf,
              &"Narrow only coefficient that counts as zero; got `{m[b]}` for `{b}`, " &
                &"at bound `{bound}`."

  # Copy each coefficient that both forms hold.
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for b in A:
      if b in B:
        result[b] = m[b]
```

## Edit `pga/multivectors.nim`

```nim
  when Bases(B).card > 0:
    when IS_CONFORMAL:
      # Determine largest coefficient by branch, as `max` is slower here.
      var largest: Coefficient = 0
      for coefficient in m.elements:
        if abs(coefficient) > largest: largest = abs(coefficient)
      let rounding = 16 * epsilon(Coefficient) * largest
    for forms in CAYLEYS_PARTS.fields:
      for part in forms.fields:
        let bound =
          when IS_CONFORMAL: max(TOLERANCE_ABS * m.scale(part), rounding)
          else: TOLERANCE_ABS * m.scale(part)
        if bound == Inf: return none[Grade]()
```

```nim
  when Bases(B).card > 0:
    let rounding = m.rounding
    for forms in CAYLEYS_PARTS.fields:
      for part in forms.fields:
        let bound = m.boundZero(part, rounding)
        if bound == Inf: return none[Grade]()
```
