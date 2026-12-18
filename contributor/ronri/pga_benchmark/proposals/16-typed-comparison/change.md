# Compare multivectors of any two types

At P07, `=~` of two multivectors takes two operands of one type. So a caller who compares two
types widens both to one type first. One set spelled in two ways also gives two types. Exact `==` is
poisoned for the whole multivector alone. So `==` of two typed values builds, and it reaches the
generic `==` of Nim for objects, which compares computed floats exactly.

This change lets `=~` take two multivectors of any two types. It compares them over the bases that
either type holds, by the rule of P07. That rule weighs each difference against the largest absolute
value of its part in either multivector. A basis that one type lacks reads zero in that type. So the
result is that of both operands widened to one type, and a law holds that equality.

In each part, the comparison walks three sets of bases, each known at build time. They are the bases
of both types, and the bases that each type alone holds. So no read reaches a basis that its type
lacks, since such a read asserts. A part that holds no compared basis reads no scale. Its bound
would be finite, so the result stays the same.

`m =~ s` now compares m with the scalar s as a multivector of the scalar alone. So the widening by
hand of P07 goes, and one rule of two types holds for every comparison.

`==` takes two multivectors of any two types, and stays poisoned. Its message names `=~`, which now
works for each pair of types. So `p == r` of two typed values fails at build time, as `==` of two
whole multivectors does.

This change builds on P07, `part-scale`, whose `=~` and `scale` it quotes and reads.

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
func `=~`*[B: static Bases](m, n: MultivectorOf[B]): bool =
  ## Compare approximate equality between multivectors, i.e. 𝐦 ≈ 𝐧.
  ##   Weigh each difference against largest absolute value of its part in either.
  ##   Take parts as `CAYLEYS_PARTS` splits them, each within bases that `B` holds.
  ##   Coefficient not finite fails comparison, so such multivector equals nothing.
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for forms in CAYLEYS_PARTS.fields:
      for part in forms.fields:
        let bound = TOLERANCE_ABS * max(m.scale(part), n.scale(part))
        if bound == Inf: return false
        for b in part.bases(B):
          if not (abs(m[b] - n[b]) <= bound): return false
  true


func `=~`*[B: static Bases](m: MultivectorOf[B], s: Coefficient): bool =
  ## Compare approximate equality between multivector of any type and scalar, i.e. 𝐦 ≈ 𝐬.
  ##   Compare in type that holds bases of `B` and scalar, so one rule holds for every type.
  when Basis.scalar in Bases(B):  # Keep `B` as written: same set spelled otherwise is other type.
    var element: MultivectorOf[B]
    element[Basis.scalar] = s
    m =~ element
  else:
    # Widen by hand: `toMultivectorOf` here finds its private helper undeclared, in Nim 2.4.0.
    const bases_compared = Bases(B) + {Basis.scalar}
    var widened, element: MultivectorOf[bases_compared]
    when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
      for b in B: widened[b] = m[b]
    element[Basis.scalar] = s
    widened =~ element
```

```nim
func `=~`*[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): bool =
  ## Compare approximate equality between multivectors of any two types, i.e. 𝐦 ≈ 𝐧.
  ##   Weigh each difference against largest absolute value of its part in either.
  ##   Take parts as `CAYLEYS_PARTS` splits them, each within bases that `A` or `B` holds.
  ##     Basis that one type lacks reads zero there, so result is that of both widened.
  ##   Coefficient not finite fails comparison, so such multivector equals nothing.
  const
    bases_both = Bases(A) * Bases(B)
    bases_left = Bases(A) - Bases(B)
    bases_right = Bases(B) - Bases(A)
  for forms in CAYLEYS_PARTS.fields:
    for part in forms.fields:
      const bases_part = part.bases(Bases(A) + Bases(B))
      when bases_part.len > 0:  # Find no bound for part that compares nothing.
        let bound = TOLERANCE_ABS * max(m.scale(part), n.scale(part))
        if bound == Inf: return false

        # Compare each basis of both types, then each basis of one type against zero.
        when bases_both.card > 0:  # Skip where `A` or `B` is empty: its `index` is empty range.
          for b in part.bases(bases_both):
            if not (abs(m[b] - n[b]) <= bound): return false
        when bases_left.card > 0:
          for b in part.bases(bases_left):
            if not (abs(m[b]) <= bound): return false
        when bases_right.card > 0:
          for b in part.bases(bases_right):
            if not (abs(n[b]) <= bound): return false
  true


func `=~`*[B: static Bases](m: MultivectorOf[B], s: Coefficient): bool =
  ## Compare approximate equality between multivector of any type and scalar, i.e. 𝐦 ≈ 𝐬.
  ##   Compare with scalar as multivector of scalar alone, so rule of two types holds.
  var element {.noinit.}: MultivectorOf[{Basis.scalar}]
  element[Basis.scalar] = s
  m =~ element
```
