# Compare each part at its own scale, on the Nimony port

This is P07 written on P21 and P04. Each bound is that of `change.md`.

- **A loop plugin unrolls the walk of a part.** `for i, b in unrolled(B, P)` repeats its body for
  each basis of part `P` that set `B` holds, where `i` is its position. So each line reads a fixed
  place. It takes the place of the macro `bases`.
- **One function for each part.** Each part enters as a static set, as `isEqualWithin[B, P]`, and
  each caller names its parts one by one. For Nim 2, a loop walks the fields of `CAYLEYS_PARTS`.
- **`grade` gathers bits.** Each part gives a bit for each grade beyond its bound. One bit is a
  k-vector, and none counts as grade 0.
- **`gradeAnti` takes any type already.** It calls the generic `grade` in the module that declares
  it, and Nimony cannot fill in such a call for one type there. P20 asks for this form anyway.

### Evidence

One program draws 2 800 pairs over seven types, close to the bounds and far from them, with NaN and
infinities. It prints five verdicts for each pair: `=~` of two multivectors, `=~` with a scalar on
each side, and `grade` of the sample and of the sample at 10⁻¹⁵ of its size. Each verdict equals
that of P07 for Nim 2, at all nine algebras, and at cga3d with 32-bit floats. Two planted faults
show in this program: a walk past the part, and a bound with no rounding.

The two programs of P04 agree with P07 for Nim 2 too. They hold each operator over each named type
at all nine algebras, and over whole multivectors at rga3d, rga4d, cga3d and cga5d. The suites of
the library pass at all nine.

## Edit `pga/deps/emitters.nim`

```nim
##   (`combineOperands`, `computeTerms`).
```

```nim
##   (`combineOperands`, `computeTerms`).
## Comparison instead repeats its body for each basis of part (`unrolled`).
```

## Edit `pga/deps/emitters.nim`

```nim
proc transform(n: NifCursor): NifBuilder =
  ## Emit what template asks for.
```

```nim
#[ Loops ]#

type Repetition = object
  ## Define one turn of unrolled loop: its two variables, and literal that takes place of each.
  position, basis: SymId
  basis_type: NifCursor
  at, ordinal: int

proc addRepeated(tree: var NifBuilder; n: NifCursor; turn: Repetition) =
  ## Add copy of body, where literals take places of variables of loop.
  if n.kind == Symbol and n.symId == turn.position: tree.addIntLit turn.at
  elif n.kind == Symbol and n.symId == turn.basis:
    tree.withTree ConvX, n.info:
      tree.addSubtree turn.basis_type
      tree.addIntLit turn.ordinal
  elif n.kind == TagLit:
    var children = n
    tree.copyInto(children):
      while children.hasMore:
        tree.addRepeated children, turn
        skip children
  else: tree.addSubtree n

proc emitLoop(n: NifCursor): NifBuilder =
  ## Emit body once for each basis of part that set holds.
  ##
  ## Input: `(forcall unrolled (callargs <bases> <part>) (unpackflat (let <i> …) (let <b> …)) …)`.
  ##
  ## Output, as of `total += m.elements[i]` over `{S, E1, E2}` and `{E1, E2, E12}`:
  ##
  ##   total += m.elements[1]
  ##   total += m.elements[2]
  var args = firstChild(forLoopCallArgs(n))
  let bases = evaluate(args)
  skip args
  let part = evaluate(args)
  if not (bases.is_known and part.is_known): return deferExpansion()

  # Read symbol of each variable, and type of basis: `(let <symbol> <export> <pragmas> <type> …)`.
  var loop_vars = firstChild(forLoopVars(n))
  var turn = Repetition(position: firstChild(loop_vars).symId)
  skip loop_vars
  turn.basis_type = firstChild(loop_vars)
  turn.basis = turn.basis_type.symId
  for _ in 0..2: skip turn.basis_type

  result = createTree()
  result.withTree StmtsS, n.info:
    for basis in 0..63:
      if not (basis.isIn(bases.bases) and basis.isIn(part.bases)): continue
      turn.at = countBelow(bases.bases, basis)
      turn.ordinal = basis
      result.addRepeated forLoopBody(n), turn



proc transform(n: NifCursor): NifBuilder =
  ## Emit what template or loop asks for.
```

## Edit `pga/deps/emitters.nim`

```nim
  of "combineOperands": result = emitCombination(n)
```

```nim
  of "combineOperands": result = emitCombination(n)
  of "unrolled": result = emitLoop(n)
```

## Edit `pga/multivectors.nim`

```nim
import std/[assertions, bitops, math, options, strutils, syncio, unicode]

import ./[algebra, constructions]
```

```nim
import std/[assertions, bitops, fenv, math, options, strutils, syncio, unicode]

import ./[algebra, constructions, tables]
```

## Edit `pga/multivectors.nim`

```nim
  by_grade*: array[Grade.low..Grade.high, Bases]
```

```nim
  by_grade*: array[Grade.low..Grade.high, Bases]
  parts*: Partial[Formal[Bases]]  # Parts that bulk and weight extraction read.


func toBases(part: Cayley1D): Bases =
  ## Collect bases that part holds, from its table.
  result = default(Bases)
  for b in Basis:
    if part[b].len != 0: result.incl(b)


func toBases(part: Formal[Cayley1D]): Formal[Bases] =
  ## Collect bases that round part holds and, in CGA, those of flat one.
  when IS_RIGID: Formal[Bases](round: part.round.toBases)
  else: Formal[Bases](round: part.round.toBases, flat: part.flat.toBases)
```

## Edit `pga/multivectors.nim`

```nim
    by_grade: default(array[Grade.low..Grade.high, Bases]),
```

```nim
    by_grade: default(array[Grade.low..Grade.high, Bases]),
    parts: Partial[Formal[Bases]](
      bulk: constructParts(Partiality.Bulk).toBases,
      weight: constructParts(Partiality.Weight).toBases,
    ),
```

## Edit `pga/multivectors.nim`

```nim
func `=~`*(m: Multivector, s: Coefficient): bool =
  ## Compare approximate equality between multivector and scalar, i.e. 𝐦 ≈ 𝐬.

  # TODO: Scale tolerance based on max of parts in isolation (not max overall).
  if not (m[Basis.scalar] =~ s):
    return false
  for b in Basis.scalar.succ..Basis.scalarAnti:
    if not (m[b] =~ 0.0):
      return false
  true


template `=~`*(s: Coefficient, m: Multivector): bool =
  ## Compare approximate equality between scalar and multivector, i.e. 𝐬 ≈ 𝐦.
  m =~ s


# func `=~`*(m, n: Multivector): bool =
#   ## Compare approximate equality between multivectors, i.e. 𝐦 ≈ 𝐧.
#   for b in Basis:
#     if not (m[b] =~ n[b]):
#       return false
#   true


func `=~`*[B: static Bases](m, n: MultivectorOf[B]): bool =
  ## Compare approximate equality between multivectors, i.e. 𝐦 ≈ 𝐧.
  for b in B:
    if not (m[b] =~ n[b]):
      return false
  true
```

```nim
iterator unrolled(bases, part: Bases): (int, Basis) {.plugin: "deps/emitters".}
  ## Repeat body for each basis of part that set holds, with its position in set.
  ##   Body declares nothing, since each turn would declare it again.


func scale[B, P: static Bases](m: MultivectorOf[B]): Coefficient {.inline, untyped.} =
  ## Get largest absolute value in part of multivector, and at least one.
  result = Coefficient(1.0)
  for i, _ in unrolled(B, P):
    if m.elements[i].magnitude > result: result = m.elements[i].magnitude


func isEqualWithin[B, P: static Bases](m, n: MultivectorOf[B]): bool {.inline, untyped.} =
  ## Determine if part of two multivectors differs by no more than tolerance at its scale.
  let bound = TOLERANCE_ABS * max(scale[B, P](m), scale[B, P](n))
  if bound == Inf: return false
  for i, _ in unrolled(B, P):
    if not ((m.elements[i] - n.elements[i]).magnitude <= bound): return false
  true


func `=~`*[B: static Bases](m, n: MultivectorOf[B]): bool {.untyped.} =
  ## Compare approximate equality between multivectors, i.e. 𝐦 ≈ 𝐧.
  ##   Weigh each difference against largest absolute value of its part in either, and at least one.
  ##   Coefficient not finite fails comparison, so such multivector equals nothing.
  result = isEqualWithin[B, static(SETS_NAMED.parts.bulk.round)](m, n) and
      isEqualWithin[B, static(SETS_NAMED.parts.weight.round)](m, n)
  when IS_CONFORMAL:
    result = result and isEqualWithin[B, static(SETS_NAMED.parts.bulk.flat)](m, n) and
        isEqualWithin[B, static(SETS_NAMED.parts.weight.flat)](m, n)
```

## Edit `pga/multivectors.nim`

```nim
func grade*(m: Multivector): Option[Grade] =
  ## Get grade of multivector, if k-vector.
  result = none[Grade]()
  for b in Basis:
    if m[b].magnitude <= TOLERANCE_ABS: continue
    if result.isNone: result = some(b.grade)
    elif result.get != b.grade: return none[Grade]()  # Detect mixed grade.
  if result.isNone: result = some(Grade.low)  # Assume 0𝟏 is grade 0.


func gradeAnti*(m: Multivector): Option[GradeAnti] =
```

```nim
func `=~`*[B: static Bases](m: MultivectorOf[B], s: Coefficient): bool {.untyped.} =
  ## Compare approximate equality between multivector and scalar, i.e. 𝐦 ≈ 𝐬.
  ##   Compare in type that holds bases of 𝐦 and scalar, so one rule holds for every type.
  m + Coefficient(0.0) =~ default(MultivectorOf[B]) + s


template `=~`*[B: static Bases](s: Coefficient, m: MultivectorOf[B]): bool =
  ## Compare approximate equality between scalar and multivector, i.e. 𝐬 ≈ 𝐦.
  m =~ s


func gradesWithin[B, P: static Bases](m: MultivectorOf[B]; rounding: Coefficient): uint
  {.inline, untyped.} =
  ## Gather grades of bases that part holds beyond its bound, one bit each.
  ##   Infinite bound gives every bit, so overflowed multivector holds no single grade.
  let bound = max(TOLERANCE_ABS * scale[B, P](m), rounding)
  if bound == Inf: return high(uint)
  result = 0'u
  for i, b in unrolled(B, P):
    if not (m.elements[i].magnitude <= bound): result = result or (1'u shl int(b.grade))


func grade*[B: static Bases](m: MultivectorOf[B]): Option[Grade] {.untyped.} =
  ## Get grade of multivector, if k-vector.
  ##   Count coefficient as zero within tolerance of largest absolute value of its part.
  ##   In CGA, also count it as zero within 16 rounding units of largest coefficient.
  ##     Conformal product leaves rounding of its largest terms in parts far smaller than they are.
  ##   Read bases of type alone, so narrowed multivector reads as it does widened.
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
  case countSetBits(grades)
  of 0: some(Grade.low)  # Assume 0𝟏 is grade 0.
  of 1: some(Grade(trailingZeroBits(grades)))
  else: none[Grade]()  # Mixed grade.


func gradeAnti*[B: static Bases](m: MultivectorOf[B]): Option[GradeAnti] {.untyped.} =
```
