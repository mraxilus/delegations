# Typed values on the port, for the trial alone

This change goes on top of `change.md`, and only `trial.md` uses it. It gives a point, a line, a
plane and a motor of 4D their own types in each operator, as P04 does under Nim 2. The port itself
holds none of it, since P04 is written on the port next.

- **The plugin writes one overload for each pair of types.** Each overload names the element that it
  reads and writes by its offset, as `m.elements[0]`. With `m[E1]` in its place, the library took
  0.75 ms in a frame at 512 satellites, against 0.24 with offsets, in 4 rounds of one run. So the
  search for the index of a basis stays in the WebAssembly, though the basis is a constant (Y56 of
  `upstream.md`).
- **The field `elements` is public.** The generated code stands in another module than the type, and
  Nimony has no import of private names. Cost: an importer reaches the field too.
- **`toPoint` stands for `toMultivectorOf`.** Nimony reads no parameter of a type back, so the call
  of P04, `toMultivectorOf[MultivectorOdd.B, Point.B]`, has no form there. It also takes the library
  from 0.24 to 0.22 ms in the same run, against `toMultivectorOf` with both sets spelled.
- **It serves rga4d alone.** A form for each algebra is work for P04 on the port. That form can give
  each result its type by a plugin, as the sums of the port do (S11 of `deviations.md`).
- **It applies to the port as it stands.** The suite of rga4d passes with it (2027-01-02). The trial
  ran with an older text of the port, as `proposal.md` says.

## Edit `pga/deps/emitters.nim`

```nim
proc transform(n: NifCursor): NifBuilder =
  ## Emit what template asks for.
```

```nim
#[ Typed Operators ]#

type Named = object
  ## Define named type of multivector, with bases that it holds.
  name: string
  bases: seq[string]

proc constructNamed(dimensions: int): seq[Named] =
  ## List each type that holds bases of one grade, or of one parity.
  result = @[]
  for grade in 1..dimensions: result.add Named(name: "Multivector" & $grade, bases: @[])
  for name in ["MultivectorEven", "MultivectorOdd"]: result.add Named(name: name, bases: @[])
  for basis in names(dimensions):
    let grade = if basis == "S": 0 else: basis.len - 1
    if grade > 0: result[grade - 1].bases.add basis
    result[dimensions + grade mod 2].bases.add basis

proc toTypeName(bases: seq[string]; named: seq[Named]): string =
  ## Name type that holds exactly these bases, or spell it where none has them.
  for t in named:
    if t.bases == bases: return t.name
  result = "MultivectorOf[static toBases({" & bases.join(", ") & "})]"

proc constructSums(
  bases: seq[string]; table: NifCursor; left, right: Named; factor: string
): seq[string] =
  ## Sum what each basis takes from elements that two types hold, by offset of each element.
  ##   Table of one operand has no `factor`, and then `right` says nothing.
  result = newSeq[string](bases.len)
  var row = rows(table)
  for a in bases:
    let at_left = left.bases.find(a)
    if at_left >= 0 and factor.len == 0:
      result.addTerms bases, row, &("m.elements[", at_left, "]")
    elif at_left >= 0:
      var cell = rows(row)
      for b in bases:
        let at_right = right.bases.find(b)
        if at_right >= 0:
          let product = &("m.elements[", at_left, "]*", factor, ".elements[", at_right, "]")
          result.addTerms bases, cell, product
        skip cell
    skip row

proc emitOperatorTyped(n: NifCursor): NifBuilder =
  ## Input: as for `defineFunction`.
  ##
  ## Output, for each named type, or for each pair of them, as of `∧` at 2D:
  ##
  ##   func `∧`*(m: Multivector1, n: Multivector1): Multivector2 {.inline, noinit.} =
  ##     result.elements[0] = m.elements[0]*n.elements[1] + -(m.elements[1]*n.elements[0])
  ##   …
  var args = callArgs(n)
  let
    dimensions = int(intValue(firstChild(args)))
    bases = names(dimensions)
    named = constructNamed(dimensions)
  skip args
  let symbols = stringValue(args)
  skip args
  skip args
  let table = args
  skip args
  let has_operands = rows(table).exprKind == AconstrX and args.exprKind == FalseX
  let factor =
    if rows(table).exprKind != AconstrX: ""
    elif has_operands: "n"
    else: "m"

  var code = ""
  for left in named:
    for right in named:
      if not has_operands and right.name != left.name: continue
      let sums = constructSums(bases, table, left, right, factor)
      var reached: seq[string] = @[]
      for i, sum in sums:
        if sum.len > 0: reached.add bases[i]
      if reached.len == 0: continue
      let operands = "m: " & left.name & (if has_operands: ", n: " & right.name else: "")
      code.add &(
        "func `", symbols, "`*(", operands, "): ", reached.toTypeName(named),
        " {.inline, noinit.} =\n",
      )
      for i, sum in sums:
        if sum.len > 0: code.add &("  result.elements[", reached.find(bases[i]), "] = ", sum, "\n")
  result = toTree(code, n.info)



proc transform(n: NifCursor): NifBuilder =
  ## Emit what template asks for.
```

## Edit `pga/deps/emitters.nim`

```nim
  of "defineFunction": result = emitOperator(n)
```

```nim
  of "defineFunction": result = emitOperator(n)
  of "defineFunctionTyped": result = emitOperatorTyped(n)
```

## Edit `pga/multivectors.nim`

```nim
    elements: array[B.bases.card, Coefficient]  ## TODO: Document.
```

```nim
    elements*: array[B.bases.card, Coefficient]  ## TODO: Document.
```

## Edit `pga/multivectors.nim`

```nim
#[ Multivector Conversion ]#

```

```nim
#[ Multivector Conversion ]#

func toPoint*(m: MultivectorOdd): Multivector1 {.inline, noinit.} =
  ## Narrow odd multivector to its vector part, where rest is zero.
  for i in 4..7:
    doAssert m.elements[i] =~ 0.0, "Attempt to convert multivector with coefficient conflict."
  result.elements[0] = m.elements[0]
  result.elements[1] = m.elements[1]
  result.elements[2] = m.elements[2]
  result.elements[3] = m.elements[3]


```

## Edit `pga/operators.nim`

```nim
template defineOperator(symbols, docs, cayley: untyped; as_unary = false) =
```

```nim
template defineFunctionTyped(
  dimensions: static[int]; symbols, docs: static[string]; cayley: typed; as_unary: static[bool]
) {.plugin: "deps/emitters".}
  ## Define form of function for each named type, or for each pair of them.


template defineOperator(symbols, docs, cayley: untyped; as_unary = false) =
```

## Edit `pga/operators.nim`

```nim
  defineFunction(static(DIMENSIONS), symbols, static(docs), static(cayley), as_unary)
```

```nim
  defineFunction(static(DIMENSIONS), symbols, static(docs), static(cayley), as_unary)
  defineFunctionTyped(static(DIMENSIONS), symbols, static(docs), static(cayley), as_unary)
```

## Edit `pga/operators.nim`

```nim
#[ Support ]#

```

```nim
template defineScaledTyped(T: untyped) {.dirty, untyped.} =
  ## Define scaling and unitizing of named type, each of which keeps type.
  func `∧`*(s: Coefficient, m: T): T {.inline, noinit.} =
    for i in 0..<m.elements.len: result.elements[i] = s * m.elements[i]
  func `^∘`*(m: T): T {.inline, noinit.} =
    let
      norm_weight_m = (`|∘²`m)[Basis.scalarAnti].sqrt
      reciprocal = if norm_weight_m != 0.0: 1.0 / float(norm_weight_m) else: 1.0
    for i in 0..<m.elements.len: result.elements[i] = Coefficient(float(m.elements[i]) * reciprocal)
  template `^`*(m: T): T = ^∘m

defineScaledTyped(Multivector1)
defineScaledTyped(Multivector2)
defineScaledTyped(Multivector3)
defineScaledTyped(MultivectorEven)
defineScaledTyped(MultivectorOdd)



#[ Support ]#

```

## Edit `pga.nim`

```nim
func projectOrthogonalAnti*(m, n: Multivector): Multivector {.inline.} = n ∧ (m ∨☆ n)
```

```nim
func projectOrthogonal*(m: Multivector1, n: Multivector3): Multivector1 {.inline.} = n ∨ (m ∧☆ n)
  ## Project point orthogonally onto plane, i.e. 𝐧 ∨ (𝐦 ∧ 𝐧☆).

func projectOrthogonalAnti*(m, n: Multivector): Multivector {.inline.} = n ∧ (m ∨☆ n)
```
