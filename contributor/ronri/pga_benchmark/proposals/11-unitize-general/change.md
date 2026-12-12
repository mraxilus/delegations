# Unitize any element by one rule

At pin, unitization divides every element by its round weight norm. A flat object has no round
weight, so it stays as it is. This change divides an element by a divisor W(𝐦). In the rigid
algebra, W(𝐦) is the weight norm √(𝐦 ∘ 𝐦), as at pin. In the conformal algebra, W(𝐦) is the round
weight norm for a round object, and √|𝐦 ∘ 𝐦| for any other element.

A round object holds one grade, and its round weight is not negligible beside √|𝐦 ∘ 𝐦|. The
façade and the doc of `^` state the rule, and the doc of `normalizeWeight` defines W(𝐦). The doc
of the weight norm says that √(𝐦 ∘ 𝐦) is that norm in the rigid algebra alone. Suite Internal
gains one test. It covers motion operators, moved elements, each round and flat object, and a
plane sent through a sphere and back.

Each form takes a multivector of any basis-set type too. This change builds on P04,
`basis-set-forms`, which gives `|∘`, `^∘`, `^` and their aliases a form for any type. One private
function, `divisorWeight`, holds the rule, and `^∘` of the whole multivector and of each type both
call it. So a typed element divides by the divisor of the same element widened. The function walks
the bases of its type alone, and the type of no bases has no weight, so its divisor is 0.

`^∘` of the whole multivector keeps `inline` of pin, since its conformal body now stands in
`divisorWeight`. The edits of `pga.nim` and of the typed forms quote them as P04 leaves them. Other
edits reach code that this change touches:

- The width of each float is a build option at pin, so `largest` in `divisorWeight` and
  `distance_squared` in `toRoundPoint` are declared `Coefficient`.
- P07, `part-scale`, edits `=~` and `grade`, and no line here. The test of suite Internal compares
  two multivectors through the public `=~`, so it reads the rule of P07 once both land.
- The change `algebra-hygiene` renames `TOLERANCE_ABS`, which `divisorWeight`, `laws.nim` and
  `limits.nim` name. The second to land carries the new name into `divisorWeight` and into both
  programs.
- The change `imports-narrow` names each symbol that `pga/operators.nim` imports. Its list lacks
  `TOLERANCE_ABS`, which `divisorWeight` names in its conformal branch alone. With both applied,
  the conformal build stops on `undeclared identifier: 'TOLERANCE_ABS'`. So the second to land adds
  `TOLERANCE_ABS` to the import from `./algebra` under `when IS_CONFORMAL:`.
- The changes `doc-comments` and `doc-comments-2` edit docs next to `unitize` and `^` through
  quotes of their own, so either order holds. So does the change `conformal-norms`, which adds
  its tests before the placeholder at the end of Chapter 4. This change adds no test there.

## Edit `pga.nim`

```nim
##   | ^∘  | normalizeWeight   | 𝐦 ÷ ‖𝐦‖∘    |
##   |-----|-------------------|-------------|
```

```nim
##   | ^∘  | normalizeWeight   | 𝐦 ÷ W(𝐦)    |
##   |-----|-------------------|-------------|
```

## Edit `pga.nim`

```nim
func normalizeWeight*[A: static Bases](m: MultivectorOf[A]): auto {.inline.} = ^∘m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. |𝐦|∘ = 𝟙.

func unitize*[A: static Bases](m: MultivectorOf[A]): auto {.inline.} = ^m
  ## Normalize multivector so weight norm has unit antiscalar magnitude, i.e. 𝐦̂ = 𝐦 / ‖𝐦‖∘.
```

```nim
func normalizeWeight*[A: static Bases](m: MultivectorOf[A]): auto {.inline.} = ^∘m
  ## Normalize multivector so its weight has unit antiscalar magnitude, i.e. 𝐦 ÷ W(𝐦).
  ##   In RGA, W(𝐦) = ‖𝐦‖∘ = √(𝐦∘𝐦) for any element.
  ##   In CGA, W(𝐦) = ‖𝐦‖∘ for round object, i.e. weight of its carrier 𝐦 ∧ eₙ; else √|𝐦∘𝐦|.
  ##     Round object holds one grade, and its round weight is not negligible beside √|𝐦∘𝐦|.
  ##     Each test counts size at or under tolerance times scale it is compared with as zero.
  ##   Performs no-op where W(𝐦) is 0.

func unitize*[A: static Bases](m: MultivectorOf[A]): auto {.inline.} = ^m
  ## Normalize multivector so its weight has unit antiscalar magnitude, i.e. 𝐦̂ = 𝐦 ÷ W(𝐦).
```

## Edit `pga/operators.nim`

```nim
func `|∘`*(m: Multivector): MultivectorScalars {.inline.} =
  ## Get (round) weight norm of multivector as size of (round) weight components.
  ##   I.e. ‖𝐦‖∘ = √(𝐦∘𝐦).
```

```nim
func `|∘`*(m: Multivector): MultivectorScalars {.inline.} =
  ## Get (round) weight norm of multivector as size of (round) weight components.
  ##   In RGA, ‖𝐦‖∘ = √(𝐦∘𝐦); in CGA, √(𝐦∘𝐦) is radius norm ‖𝐦‖⊘ instead.
```

## Edit `pga/operators.nim`

```nim
func `^∘`*(m: Multivector): Multivector {.inline, noinit.} =
  ## Normalize multivector so weight norm has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂∘ = 𝐦 ÷ ‖𝐦‖∘.
  ##   Performs no-op where weight norm is 0.
  let
    norm_weight_m = (`|∘²`m)[Basis.scalarAnti].sqrt
    reciprocal = if norm_weight_m != 0: 1.0 / norm_weight_m else: 1.0
  for b in Basis:
    result[b] = m[b] * reciprocal
```

```nim
func divisorWeight[B: static Bases](m: MultivectorOf[B]): Coefficient
  ## Get W(𝐦), which divides multivector of any type to unit antiscalar weight; see `^∘`.
  ##   Declare ahead: whole `^∘` reads it before `coefficientOr` and typed squared norms exist.
  ##     Body stands beside typed `^∘`; `codeReordering` here stops build at macro operators.


func `^∘`*(m: Multivector): Multivector {.inline, noinit.} =
  ## Normalize multivector so its weight has unit antiscalar magnitude (𝟙), i.e. 𝐦 ÷ W(𝐦).
  ##   W(𝐦) is round weight norm for round object in CGA, else √|𝐦∘𝐦|; see `normalizeWeight`.
  ##   Performs no-op where W(𝐦) is 0.
  let
    divisor = m.divisorWeight
    reciprocal = if divisor != 0: 1.0 / divisor else: 1.0
  for b in Basis:
    result[b] = m[b] * reciprocal
```

## Edit `pga/operators.nim`

```nim
template `^`*(m: Multivector): Multivector = ^∘m
  ## Normalize multivector so weight norm has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂ = 𝐦 ÷ ‖𝐦‖∘.
```

```nim
template `^`*(m: Multivector): Multivector = ^∘m
  ## Normalize multivector so its weight has unit antiscalar magnitude (𝟙).
  ##   I.e. 𝐦̂ = 𝐦 ÷ W(𝐦); see `normalizeWeight`.
```

## Edit `pga/operators.nim`

```nim
func `|∘`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline.} =
  ## Get (round) weight norm of multivector of any type, i.e. ‖𝐦‖∘ = √(𝐦∘𝐦).
```

```nim
func `|∘`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline.} =
  ## Get (round) weight norm of multivector of any type, i.e. ‖𝐦‖∘.
  ##   In RGA, ‖𝐦‖∘ = √(𝐦∘𝐦); in CGA, √(𝐦∘𝐦) is radius norm ‖𝐦‖⊘ instead.
```

## Edit `pga/operators.nim`

```nim
    reciprocal = if m_norm_bulk != 0: 1.0 / m_norm_bulk else: 1.0
  emitScaledByBasis(B, result, reciprocal, m)

func `^∘`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B] {.inline, noinit.} =
  ## Normalize multivector of any type so weight norm has unit antiscalar magnitude, keeping type.
  ##   Performs no-op where weight norm is 0.
  let
    m_norm_weight = coefficientOr(`|∘²`m, Basis.scalarAnti).sqrt
    reciprocal = if m_norm_weight != 0: 1.0 / m_norm_weight else: 1.0
  emitScaledByBasis(B, result, reciprocal, m)

func `^`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B] {.inline.} = ^∘m
  ## Normalize multivector of any type so weight norm has unit antiscalar magnitude, i.e. unitize.
```

```nim
    reciprocal = if m_norm_bulk != 0: 1.0 / m_norm_bulk else: 1.0
  emitScaledByBasis(B, result, reciprocal, m)


func divisorWeight[B: static Bases](m: MultivectorOf[B]): Coefficient =
  ## Get W(𝐦), which divides multivector of any type to unit antiscalar weight; see `^∘`.
  ##   Serve whole multivector and each type alike, so typed element divides as it does widened.
  ##   Read squared norms of type, and scan its bases alone; type of no bases holds no weight.
  when Bases(B).card == 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    Coefficient(0)
  elif IS_CONFORMAL:
    let
      norm_weight_round_squared_m = coefficientOr(`|∘²`m, Basis.scalarAnti)
      norm_radius_squared_m = abs(coefficientOr(`|⊘²`m, Basis.scalarAnti))
    var is_round =
      norm_weight_round_squared_m > TOLERANCE_ABS * TOLERANCE_ABS * norm_radius_squared_m
    if is_round:  # Scan grades only where round weight passes, and stop at second grade.
      var
        largest: Coefficient = 0.0
        found_grade = false
        grade_first = Grade.low
      for b in B: largest = max(largest, abs(m[b]))
      for b in B:
        if abs(m[b]) <= TOLERANCE_ABS * largest: continue
        if not found_grade:
          found_grade = true
          grade_first = b.grade
        elif b.grade != grade_first:
          is_round = false
          break
    (if is_round: norm_weight_round_squared_m else: norm_radius_squared_m).sqrt
  else:
    coefficientOr(`|∘²`m, Basis.scalarAnti).sqrt


func `^∘`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B] {.inline, noinit.} =
  ## Normalize multivector of any type so its weight has unit antiscalar magnitude, keeping type.
  ##   I.e. 𝐦 ÷ W(𝐦), as for whole multivector; see `normalizeWeight`.
  ##   Performs no-op where W(𝐦) is 0.
  let
    divisor = m.divisorWeight
    reciprocal = if divisor != 0: 1.0 / divisor else: 1.0
  emitScaledByBasis(B, result, reciprocal, m)

func `^`*[B: static Bases](m: MultivectorOf[B]): MultivectorOf[B] {.inline.} = ^∘m
  ## Normalize multivector of any type so its weight has unit antiscalar magnitude, i.e. unitize.
```

## Edit `tests/suites.nim`

```nim
  m div (s + t)



suite "Internal":
```

```nim
  m div (s + t)


when IS_CONFORMAL:
  func toRoundPoint(m: Multivector): Multivector =
    ## Lift Euclidean part of multivector to round point of radius zero.
    var distance_squared: Coefficient = 0.0
    for b in Basis.scalar.succ..Basis.origin.pred:
      result[b] = m[b]
      distance_squared += m[b]^2
    result[Basis.origin] = 1
    result[Basis.infinity] = distance_squared / 2


  proc samplePoint(): Multivector =
    ## Sample round point at random position, of radius zero.
    var position: Multivector
    for b in Basis.scalar.succ..Basis.origin.pred: position[b] = gauss()
    position.toRoundPoint


  proc sampleSphere(): Multivector =
    ## Sample sphere of radius one about random center.
    ##   Points lie one unit along each axis, and one unit back along first, so none lie close.
    let center = samplePoint()
    var position = center
    position[Basis.scalar.succ] = position[Basis.scalar.succ] - 1
    result = position.toRoundPoint
    for b in Basis.scalar.succ..Basis.origin.pred:
      position = center
      position[b] = position[b] + 1
      result = result ∧ position.toRoundPoint



suite "Internal":
  test "`^∘`(m: Multivector): Multivector":
    when IS_RIGID: skip()  # Round and flat objects exist in CGA alone.
    else:
      for _ in 1 .. SAMPLES div 8:
        let
          𝐚 = sampleMultivector(@[Grade.vectorAnti])
          𝐛 = sampleMultivector(@[Grade.vectorAnti])
          𝐯 = ^(3 ∧ (𝐚 ⟇ 𝐛))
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
        check 𝐮 ∘ 𝐮 =~ 0  # Round point holds radius zero.
        for grade in 1..<DIMENSIONS:
          let scale = 3 * gauss()
          check toMultivector(|∘(^(scale ∧ 𝐮))) =~ 𝟙  # Round object ends at unit round weight.
          if grade < DIMENSIONS - 1:
            check toMultivector(|□(^(scale ∧ (𝐮 ∧ 𝐞ₙ)))) =~ 𝟙  # Carrier ends at unit flat weight.
          𝐮 = 𝐮 ∧ samplePoint()


```
