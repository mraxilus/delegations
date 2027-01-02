# Compare multivectors of any two types, on the Nimony port

This is P16 written on P21, P04 and P07. Each verdict is that of `change.md`.

- **One walk, over the typed difference.** 𝐦 − 𝐧 of two types holds the bases of either type, and
  reads a basis that one type lacks as zero. So one loop over it takes the place of three loops, for
  the bases of both types and of each type alone.
- **`m =~ s` needs no variable.** The type of no bases plus 𝐬 is the scalar alone.

### Evidence

The program of `comparison.md` draws 2 400 pairs over eight pairs of types, close to the bounds and
far from them, with NaN and infinities. It compares each pair both ways, and with zero. Each verdict
equals that of P16 for Nim 2, at each of the nine algebras. A walk over the bases of one type alone
shows in this program.

The program of P04 agrees with P16 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine.

## Edit `pga/multivectors.nim`

```nim
func `==`*(m, n: Multivector): bool {.error:
  "Use approximate comparison, `=~`, or compare elements directly."
.}
```

```nim
func `==`*[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): bool {.error:
  "Use approximate comparison, `=~`, or compare elements directly."
.}
  ## Poison exact equality of multivectors of any two types, as their coefficients are computed.
```

## Edit `pga/multivectors.nim`

```nim
func `=~`*[B: static Bases](m, n: MultivectorOf[B]): bool {.untyped.} =
  ## Compare approximate equality between multivectors, i.e. 𝐦 ≈ 𝐧.
  ##   Weigh each difference against largest absolute value of its part in either, and at least one.
  ##   Coefficient not finite fails comparison, so such multivector equals nothing.
  for parts in fields(SETS_NAMED.parts):
    for part in fields(parts):
      let bound = TOLERANCE_ABS * max(scale[B, static(part)](m), scale[B, static(part)](n))
      if bound == Inf: return false
      for i, _ in unrolled(B, static(part)):
        if not ((m.elements[i] - n.elements[i]).magnitude <= bound): return false
```

```nim
func `=~`*[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): bool {.untyped.} =
  ## Compare approximate equality between multivectors of any two types, i.e. 𝐦 ≈ 𝐧.
  ##   Weigh each difference against largest absolute value of its part in either, and at least one.
  ##     Basis that one type lacks reads zero there, so result is that of both widened.
  ##   Coefficient not finite fails comparison, so such multivector equals nothing.
  let difference = m - n  # Holds bases of either type.
  for parts in fields(SETS_NAMED.parts):
    for part in fields(parts):
      let bound = TOLERANCE_ABS * max(scale[A, static(part)](m), scale[B, static(part)](n))
      if bound == Inf: return false
      for i, _ in unrolled(union(A, B), static(part)):
        if not (difference.elements[i].magnitude <= bound): return false
```

## Edit `pga/multivectors.nim`

```nim
  ##   Compare in type that holds bases of 𝐦 and scalar, so one rule holds for every type.
  m + Coefficient(0.0) =~ default(MultivectorOf[B]) + s
```

```nim
  ##   Compare with scalar as multivector of scalar alone, so rule of two types holds.
  m =~ default(MultivectorOf[static(NOTHING)]) + s
```
