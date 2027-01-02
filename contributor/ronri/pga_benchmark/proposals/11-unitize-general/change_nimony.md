# Unitize any element by one rule, on the Nimony port

This is P11 written on P21 and on P04. W(𝐦) and its rule are those of `change.md`.

- **One `^∘`.** P04 on the port has one function for whole and typed multivectors. So the edit of a
  second form goes, and so does the declaration ahead of it.
- **The scan stands alone.** `hasOneGrade` reads whether an element holds one grade, and
  `divisorWeight` then picks the norm. The scan gathers a bit for each grade that it finds, and does
  not stop at the second one.
- **Docs and the test** are those of `change.md`.

### Evidence

The program of `comparison.md` unitizes 2 100 samples of seven types against P11 for Nim 2. The
samples hold single and mixed grades, weights down to 10⁻¹² of the rest, infinities and NaN. At all
nine algebras each coefficient has the same bits. Two planted faults show in this program: a rule
that reads no grade, and a scan with no tolerance.

The program of P04 agrees with P11 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine.

Its times on the port are unmeasured.

## Edit `pga.nim`

```nim
##   | ^∘  | normalizeWeight   | 𝐦 ÷ ‖𝐦‖∘    |
```

```nim
##   | ^∘  | normalizeWeight   | 𝐦 ÷ W(𝐦)    |
```

## Edit `pga.nim`

```nim
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. |𝐦|∘ = 𝟙.

func unitize*[B: static Bases](m: MultivectorOf[B]): typeof(^m) {.inline, untyped.} = ^m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. 𝐦̂ = 𝐦 / ‖𝐦‖∘.
```

```nim
  ## Normalize multivector so its weight has unit antiscalar magnitude, i.e. 𝐦 ÷ W(𝐦).
  ##   In RGA, W(𝐦) = ‖𝐦‖∘ = √(𝐦∘𝐦) for any element.
  ##   In CGA, W(𝐦) = ‖𝐦‖∘ for round object, i.e. weight of its carrier 𝐦 ∧ eₙ; else √|𝐦∘𝐦|.
  ##     Round object holds one grade, and its round weight is not negligible beside √|𝐦∘𝐦|.
  ##     Each test counts size at or under tolerance times scale it is compared with as zero.
  ##   Performs no-op where W(𝐦) is 0.

func unitize*[B: static Bases](m: MultivectorOf[B]): typeof(^m) {.inline, untyped.} = ^m
  ## Normalize multivector so its weight has unit antiscalar magnitude, i.e. 𝐦̂ = 𝐦 ÷ W(𝐦).
```

## Edit `pga/operators.nim`

```nim
  ##   I.e. ‖𝐦‖∘ = √(𝐦∘𝐦).
```

```nim
  ##   In RGA, ‖𝐦‖∘ = √(𝐦∘𝐦); in CGA, √(𝐦∘𝐦) is radius norm ‖𝐦‖⊘ instead.
```

## Edit `pga/operators.nim`

```nim
#[ Unitize ]#

func `^∙`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B]
```

```nim
#[ Unitize ]#

when IS_CONFORMAL:
  func hasOneGrade[B: static Bases](m: MultivectorOf[B]): bool {.untyped.} =
    ## Determine if multivector holds one grade alone, as round object does.
    ##   Count coefficient as zero within tolerance of largest one.
    var largest = Coefficient(0.0)
    for i in 0..<B.bases.card: largest = max(largest, abs(m.stored[i]))
    var
      i = 0
      grades = 0'u  # One bit for each grade found.
    for b in B:
      if not (abs(m.stored[i]) <= TOLERANCE_ABS * largest):
        grades = grades or (1'u shl int(b.grade))
      inc i
    (grades and (grades - 1'u)) == 0'u


func `^∙`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B]
```

## Edit `pga/operators.nim`

```nim
func `^∘`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B]
  {.alwaysInline, noinit, untyped.} =
  ## Normalize multivector so weight norm has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂∘ = 𝐦 ÷ ‖𝐦‖∘.
  ##   Performs no-op where weight norm is 0.
  ##   Forced inline, since body spells bases of type, and Nimony inlines none past 200 tokens.
  let
    norm_weight_m = (`|∘²`m).coefficientOr(Basis.scalarAnti).sqrt
    reciprocal = if norm_weight_m != 0.0: 1.0 / float(norm_weight_m) else: 1.0  # As Nim 2 widens.
```

```nim
func divisorWeight[B: static Bases](m: MultivectorOf[B]): Coefficient {.untyped.} =
  ## Get W(𝐦), which divides multivector to unit antiscalar weight; see `normalizeWeight`.
  ##   Read squared norms of type, so typed element divides as it does widened.
  let weight_squared = (`|∘²`m).coefficientOr(Basis.scalarAnti)
  when IS_RIGID: weight_squared.sqrt
  else:
    let radius_squared = abs((`|⊘²`m).coefficientOr(Basis.scalarAnti))
    let is_weighted = weight_squared > TOLERANCE_ABS * TOLERANCE_ABS * radius_squared
    (if is_weighted and m.hasOneGrade: weight_squared else: radius_squared).sqrt


func `^∘`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B]
  {.alwaysInline, noinit, untyped.} =
  ## Normalize multivector so its weight has unit antiscalar magnitude (𝟙), i.e. 𝐦 ÷ W(𝐦).
  ##   W(𝐦) is round weight norm for round object in CGA, else √|𝐦∘𝐦|; see `normalizeWeight`.
  ##   Performs no-op where W(𝐦) is 0.
  ##   Forced inline, since body spells bases of type, and Nimony inlines none past 200 tokens.
  let
    divisor = m.divisorWeight
    reciprocal = if divisor != 0.0: 1.0 / float(divisor) else: 1.0  # As Nim 2 widens.
```

## Edit `pga/operators.nim`

```nim
  ## Normalize multivector so weight norm has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂ = 𝐦 ÷ ‖𝐦‖∘.
```

```nim
  ## Normalize multivector so its weight has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂ = 𝐦 ÷ W(𝐦); see `normalizeWeight`.
```

## Edit `tests/suites.nim`

```nim
  m div (s + t)



suite "Internal":
  test "`$`(b: BasisDigits): string":
    let
      a = $BasisDigits("")
```

```nim
  m div (s + t)



when IS_CONFORMAL:
  func toRoundPoint(m: Multivector): Multivector =
    ## Lift Euclidean part of multivector to round point of radius zero.
    result = default(Multivector)
    var distance_squared = Coefficient(0.0)
    for b in Basis.scalar.succ..Basis.origin.pred:
      result[b] = m[b]
      distance_squared = distance_squared + m[b] * m[b]
    result[Basis.origin] = 1.0
    result[Basis.infinity] = distance_squared / 2.0


  proc samplePoint(): Multivector =
    ## Sample round point at random position, of radius zero.
    var position = default(Multivector)
    for b in Basis.scalar.succ..Basis.origin.pred: position[b] = Coefficient(gauss(0.0, 1.0))
    position.toRoundPoint


  proc sampleSphere(): Multivector =
    ## Sample sphere of radius one about random center.
    ##   Points lie one unit along each axis, and one unit back along first, so none lie close.
    let center = samplePoint()
    var position = center
    position[Basis.scalar.succ] = position[Basis.scalar.succ] - 1.0
    result = position.toRoundPoint
    for b in Basis.scalar.succ..Basis.origin.pred:
      position = center
      position[b] = position[b] + 1.0
      result = result ∧ position.toRoundPoint



suite "Internal":
  test "`^∘`(m: Multivector): Multivector":
    when IS_RIGID: skip()  # Round and flat objects exist in CGA alone.
    else:
      for _ in 1 .. SAMPLES div 8:
        let
          𝐚 = sampleMultivector(@[Grade.vectorAnti])
          𝐛 = sampleMultivector(@[Grade.vectorAnti])
          𝐯 = ^(3.0 ∧ (𝐚 ⟇ 𝐛))
        check abs((𝐯 ∘ 𝐯)[Basis.scalarAnti]) ∧ 𝟙 =~ 𝟙  # Product of two reflections ends unit.
        let 𝐦 = 𝐯 ⟇ samplePoint() ⟇ ~∘𝐯
        check toMultivector(|∘(^𝐦)) =~ 𝟙  # Moved round point keeps unit round weight.

        let 𝐬 = sampleSphere()
        var 𝐠 = samplePoint()
        for _ in 2 ..< DIMENSIONS - 1: 𝐠 = 𝐠 ∧ samplePoint()
        𝐠 = 𝐠 ∧ 𝐞ₙ
        let 𝐠_back = 𝐬 ⟇ (𝐬 ⟇ 𝐠 ⟇ ~∘𝐬) ⟇ ~∘𝐬
        check toMultivector(|□(^𝐠_back)) =~ 𝟙  # Plane sent through sphere and back stays unit.

        var 𝐮 = samplePoint()
        check 𝐮 ∘ 𝐮 =~ 0.0  # Round point holds radius zero.
        for grade in 1..<DIMENSIONS:
          let scale = Coefficient(3.0 * gauss(0.0, 1.0))
          check toMultivector(|∘(^(scale ∧ 𝐮))) =~ 𝟙  # Round object ends at unit round weight.
          if grade < DIMENSIONS - 1:
            check toMultivector(|□(^(scale ∧ (𝐮 ∧ 𝐞ₙ)))) =~ 𝟙  # Carrier ends at unit flat weight.
          𝐮 = 𝐮 ∧ samplePoint()


  test "`$`(b: BasisDigits): string":
    let
      a = $BasisDigits("")
```
