# One operator for the transform, on the Nimony port

This is P13 written on P21 and P04. `⟇⟇~∘` picks the same order of work as in `change.md`, and sums
its terms in the same order.

- **The plugin builds the sandwich.** `sandwiched` gives the bases of the result, and
  `computeSandwich` writes its lines. Both run `constructSandwich` over the terms of ⟇ and ~∘, which
  `defineSandwich` hands them as one text. So no code of a macro stands in `pga/operators.nim`.
- **Counts come as the lines are written.** For Nim 2, a second walk counts the operations of the
  tree that the macro made.
- **No import of tables.** `pga/operators.nim` takes no `std/tables`, so nothing slows its build as
  that import did.

### Evidence

The program of `comparison.md` transforms seven types by six kinds of operator, in 16 pairs and
through the alias. Each coefficient has the same bits as P13 for Nim 2, at all nine algebras. So
both pick the same order for each pair. Two planted faults show in this program: a cross pair of
double weight, and a lost sign of the reverse. The two tests of the suite `Typed operators` are
those of `change.md`.

The program of P04 agrees with P13 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine.

## Edit `pga.nim`

```nim
##   | ∧∨☆ | projectOrthogonalAnti | 𝐧 ∧ (𝐦 ∨ 𝐧☆) |
```

```nim
##   | ∧∨☆ | projectOrthogonalAnti | 𝐧 ∧ (𝐦 ∨ 𝐧☆) |
##   | ⟇⟇~∘| transform             | 𝐧 ⟇ 𝐦 ⟇ 𝐧̰     |
```

## Edit `pga.nim`

```nim
  ##   Moves higher-dimensional object onto lower one.
```

```nim
  ##   Moves higher-dimensional object onto lower one.

func transform*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B]
): typeof(m ⟇⟇~∘ n) {.inline, untyped.} = m ⟇⟇~∘ n
  ## Transform multivector by operator, i.e. 𝐧 ⟇ 𝐦 ⟇ 𝐧̰, as `⟇⟇~∘` reads it.
```

## Edit `pga/deps/emitters.nim`

```nim
##   result holds (`union`, `reached`, `widened`), and for lines that write them
##   (`combineOperands`, `computeTerms`).
```

```nim
##   result holds (`union`, `reached`, `sandwiched`, `widened`), and for lines that write them
##   (`combineOperands`, `computeTerms`, `computeSandwich`).
```

## Edit `pga/deps/emitters.nim`

```nim
import std/[assertions, strutils]
```

```nim
import std/[assertions, strutils, tables]
```

## Edit `pga/deps/emitters.nim`

```nim
    if term.left.isIn(left) and term.right.isIn(right): result = result or (1'u64 shl term.target)



#[ Types of Results ]#

type Evaluation = object  ## Define set of bases that call gives, once each of its sets has value.
```

```nim
    if term.left.isIn(left) and term.right.isIn(right): result = result or (1'u64 shl term.target)



type
  TermSandwich = object  ## Define one term c 𝐧ᵢ𝐧ⱼ of entry.
    i, j: int  ## Bases of operator 𝐧; cross pair i ≠ j reads 2𝐧ᵢ𝐧ⱼ.
    coefficient: int  ## Signed weight of product of pair, halved for cross pair.
  EntrySandwich = seq[TermSandwich]  ## Define factor of one basis of 𝐦 in one output.
  Sandwich = object  ## Define terms of sandwich over bases of both operands.
    names: seq[string]  ## Names of bases of algebra.
    product, reverse: seq[seq[Term]]  ## Terms of ⟇ by both factors, and of ~∘ by its one.
    a, b: uint64  ## Bases of 𝐦 and of 𝐧.
    entries: seq[EntrySandwich]  ## Entries by output, then by basis of 𝐦.
  Spelling = object  ## Define code of sandwich so far, and count of its multiplies and adds.
    code: string
    operations: int
    values: seq[string]  ## Names of values that code holds; coefficients of 𝐧 first, by basis.
    numbers: Table[(int, char, int), int]  ## Value by operation on two others.



#[ Types of Results ]#

type Evaluation = object  ## Define set of bases that call gives, once each of its sets has value.
```

## Edit `pga/deps/emitters.nim`

```nim
  like: NifCursor  ## Hold literal of one of its sets, whose symbols and types result takes.

proc evaluate(name: string; arguments: NifCursor): Evaluation

proc evaluate(bases: NifCursor): Evaluation =
```

```nim
  like: NifCursor  ## Hold literal of one of its sets, whose symbols and types result takes.

proc evaluate(name: string; arguments: NifCursor): Evaluation
proc constructSandwich(texts: string; a, b: uint64): Sandwich
proc reached(sandwich: Sandwich): uint64

proc evaluate(bases: NifCursor): Evaluation =
```

## Edit `pga/deps/emitters.nim`

```nim
  of "reached": result.bases = basesReached(terms, sets[0].bases, sets[1].bases)
```

```nim
  of "reached": result.bases = basesReached(terms, sets[0].bases, sets[1].bases)
  of "sandwiched": result.bases = constructSandwich(terms, sets[0].bases, sets[1].bases).reached
```

## Edit `pga/deps/emitters.nim`

```nim
  if result != "s": result.add &(".stored[", position, "]")

proc emitComputation(n: NifCursor): NifBuilder =
```

```nim
  if result != "s": result.add &(".stored[", position, "]")

type Computation = object
  ## Define request for lines: text that tells what to compute, and both operands with their bases.
  terms: string
  left, right: uint64
  operand_left, operand_right: NifCursor

proc readComputation(n: NifCursor): Computation =
  ## Read `(stmts <name> <text> <bases> <m> <bases> <n>)`.
  var args = callArgs(n)
  let terms = stringValue(args)
  skip args
  let left = mask(args)
  skip args
  let operand_left = args
  skip args
  let right = mask(args)
  skip args
  Computation(
    terms: terms, left: left, right: right, operand_left: operand_left, operand_right: args
  )

proc emitComputation(n: NifCursor): NifBuilder =
```

## Edit `pga/deps/emitters.nim`

```nim
  var args = callArgs(n)
  let text = stringValue(args)
  skip args
  let left = mask(args)
  skip args
  let operand_left = args
  skip args
  let right = mask(args)
  skip args
  let operand_right = args

  let
    (count, terms) = toTerms(text)
    is_product = '*' in text
  var sums = newSeq[string](count)
  for term in terms:
    if not (term.left.isIn(left) and term.right.isIn(right)): continue
    var product = spellElement(operand_left, countBelow(left, term.left))
    if is_product:
      product.add &(" * ", spellElement(operand_right, countBelow(right, term.right)))
    if sums[term.target].len > 0: sums[term.target].add " + "
    sums[term.target].add(if term.is_negated: &("-(", product, ")") else: product)

  let reached = basesReached(text, left, right)
```

```nim
  let
    call = readComputation(n)
    (left, right) = (call.left, call.right)
    (count, terms) = toTerms(call.terms)
    is_product = '*' in call.terms
  var sums = newSeq[string](count)
  for term in terms:
    if not (term.left.isIn(left) and term.right.isIn(right)): continue
    var product = spellElement(call.operand_left, countBelow(left, term.left))
    if is_product:
      product.add &(" * ", spellElement(call.operand_right, countBelow(right, term.right)))
    if sums[term.target].len > 0: sums[term.target].add " + "
    sums[term.target].add(if term.is_negated: &("-(", product, ")") else: product)

  let reached = basesReached(call.terms, left, right)
```

## Edit `pga/deps/emitters.nim`

```nim
  var args = callArgs(n)
  let op = stringValue(args)
  skip args
  let left = mask(args)
  skip args
  let operand_left = args
  skip args
  let right = mask(args)
  skip args
  let operand_right = args

  let union = left or right
```

```nim
  let
    call = readComputation(n)
    (op, left, right) = (call.terms, call.left, call.right)
    union = left or right
```

## Edit `pga/deps/emitters.nim`

```nim
      code.add spellElement(operand_left, countBelow(left, basis))
      if basis.isIn(right): code.add &(" ", op, " ")
    elif op == "-": code.add op
    if basis.isIn(right): code.add spellElement(operand_right, countBelow(right, basis))
    code.add "\n"
  result = toTree(code, n.info)
```

```nim
      code.add spellElement(call.operand_left, countBelow(left, basis))
      if basis.isIn(right): code.add &(" ", op, " ")
    elif op == "-": code.add op
    if basis.isIn(right): code.add spellElement(call.operand_right, countBelow(right, basis))
    code.add "\n"
  result = toTree(code, n.info)



#[ Sandwich ]#

# Sandwich 𝐧 ⟇ 𝐦 ⟇ 𝐧̰ sums terms ±𝐧ᵢ𝐦ₖ𝐧ⱼ that Cayley tables give for types of both operands.
#   So each value of each type transforms by its own terms.
# Sum has two orders, each written out from Cayley tables, and operator keeps one of fewer
#   multiplies and adds. So choice reads algebra alone, and holds on every machine.
#   Matrix multiplies 𝐧 by 𝐧 first, as coefficients commute: one product per pair of 𝐧, then
#     one multiply per entry. Entries that sum same pairs share groups of their terms.
#   Chain multiplies 𝐧 by 𝐦 first, then by 𝐧̰: one 𝐭 serves each output, but each pair of 𝐧 is
#     read twice.
#   Neither order wins on every pair of types, so count decides.

proc toFlags(name: string): uint =
  ## Read vector factors of basis from its name, one bit each.
  result = 0'u
  for i in 1..<name.len: result = result or (1'u shl (ord(name[i]) - ord('1')))

proc namesOf(count: int): seq[string] =
  ## Spell every basis of algebra that holds count of them, i.e. 2ⁿ.
  var dimensions = 0
  while (1 shl dimensions) < count: inc dimensions
  names(dimensions)

proc constructSandwich(texts: string; a, b: uint64): Sandwich =
  ## Construct sandwich 𝐧 ⟇ 𝐦 ⟇ 𝐧̰ over bases `a` of 𝐦 and pairs of bases `b` of 𝐧.
  ##   Term 𝐧ᵢ𝐦ₖ𝐧ⱼ lands where 𝐞ᵢ ⟇ 𝐞ₖ ⟇ 𝐞̰ⱼ does. Coefficients commute, so cross pair sums both
  ##     orders, which comes out even in each algebra, and keeps half, as its product reads
  ##     one basis doubled. So each rigid term weighs ±1.
  ##   Bases of 𝐧 run by their flags, so those that hold last vector come last. Rigid metric drops
  ##     each cross pair without one of them, so they alone are doubled.
  let
    tables = texts.split('|')
    (count, terms) = toTerms(tables[0])
    names = namesOf(count)
  result = Sandwich(
    names: names, product: newSeq[seq[Term]](count * count), reverse: newSeq[seq[Term]](count),
    a: a, b: b, entries: newSeq[EntrySandwich](count * count),
  )
  for term in terms: result.product[term.left * count + term.right].add term
  for term in toTerms(tables[1])[1]: result.reverse[term.left].add term

  # Order bases of 𝐧 by their vector factors.
  var bases: seq[int] = @[]
  for flags in 0..<count:
    for basis in 0..<count:
      if basis.isIn(b) and names[basis].toFlags == uint(flags): bases.add basis

  # Gather weight of each pair in each output, over both orders of pair.
  for index in 0..<bases.len:
    for index_other in index..<bases.len:
      let (i, j) = (bases[index], bases[index_other])
      for k in 0..<count:
        if not k.isIn(a): continue
        var
          outputs: seq[int] = @[]
          weights: seq[int] = @[]
        for (left, right) in [(i, j), (j, i)]:
          for first in result.product[left * count + k]:
            for reversed in result.reverse[right]:
              for second in result.product[first.target * count + reversed.target]:
                let
                  is_negated = first.is_negated xor reversed.is_negated xor second.is_negated
                  at = outputs.find(second.target)
                if at < 0:
                  outputs.add second.target
                  weights.add(if is_negated: -1 else: 1)
                else: weights[at] += (if is_negated: -1 else: 1)
          if i == j: break  # Square has one order.
        for at, output in outputs:
          if weights[at] == 0: continue
          assert i == j or weights[at] mod 2 == 0, "Cross pair must weigh even."
          result.entries[output * count + k].add TermSandwich(
            i: i, j: j, coefficient: if i == j: weights[at] else: weights[at] div 2
          )

proc reached(sandwich: Sandwich): uint64 =
  ## Gather output bases that some entry of sandwich reaches.
  result = 0'u64
  for at, entry in sandwich.entries:
    if entry.len > 0: result = result or (1'u64 shl (at div sandwich.names.len))

proc toSummand(product: string; is_negated: bool): string =
  ## Spell product as term of sum.
  if is_negated: &("-(", product, ")") else: product

proc initSpelling(): Spelling =
  ## Initialize spelling with no code.
  Spelling(code: "", operations: 0, values: @[], numbers: initTable[(int, char, int), int]())

proc combine(spelling: var Spelling; x: int; operation: char; y: int; name = ""): int =
  ## Write `x operation y` under name where code does not hold it yet, and give its number.
  result = spelling.numbers.getOrDefault((x, operation, y), -1)
  if result >= 0: return
  result = spelling.values.len
  spelling.numbers[(x, operation, y)] = result
  spelling.values.add(if name.len == 0: &("sum_", result) else: name)
  spelling.code.add &(
    "let ", spelling.values[result], " = ", spelling.values[x], " ", operation, " ",
    spelling.values[y], "\n"
  )
  inc spelling.operations

proc combineProduct(spelling: var Spelling; names: seq[string]; term: TermSandwich): int =
  ## Combine product of pair of bases of 𝐧, as often as its term weighs, without its sign.
  ##   Cross pair reads its second basis doubled, so each basis doubles once at most.
  let
    (i, j) = (term.i, term.j)
    factor = if i == j: j else: spelling.combine(j, '+', j, "doubled_" & names[j])
    product = spelling.combine(i, '*', factor, &("pair_", names[i], "_", names[j]))
  result = product
  for _ in 1..<abs(term.coefficient): result = spelling.combine(result, '+', product)

proc combineEntry(
  spelling: var Spelling;
  names: seq[string];
  entry: EntrySandwich;
  siblings: seq[EntrySandwich];
  places: seq[int]
): int =
  ## Combine terms of entry at places, first one positive, as sum of two groups of them.
  ##   Siblings sum same pairs under other signs. Two that differ agree, up to one sign, on
  ##     each group. So both read same two groups, and each spends one add.
  if places.len == 1: return spelling.combineProduct(names, entry[places[0]])

  proc isApart(terms: EntrySandwich; place, first: int): bool =
    ## Determine if term at place differs in sign from first one.
    (terms[place].coefficient < 0) != (terms[first].coefficient < 0)

  # Choose groups by first sibling that differs from first one, or as halves where none does.
  var group, group_other: seq[int] = @[]
  for sibling in siblings:
    group = @[]
    group_other = @[]
    for place in places:
      if sibling.isApart(place, places[0]) != siblings[0].isApart(place, places[0]):
        group_other.add place
      else: group.add place
    if group_other.len > 0: break
  if group_other.len == 0:
    group = places[0 ..< places.len div 2]
    group_other = places[places.len div 2 ..< places.len]

  # Sum both groups, each up to its sign.
  let
    former = spelling.combineEntry(names, entry, siblings, group)
    latter = spelling.combineEntry(names, entry, siblings, group_other)
  spelling.combine(former, (if entry.isApart(group_other[0], places[0]): '-' else: '+'), latter)

proc toKey(entry: EntrySandwich): string =
  ## Spell pairs that entry sums, which its siblings share.
  result = ""
  for term in entry: result.add &(term.i, "*", term.j, " ")

proc spellMatrix(sandwich: Sandwich; m, n: NifCursor): Spelling =
  ## Spell sandwich as matrix: each entry from products of pairs of 𝐧, then by basis of 𝐦.
  ##   Each product and sum stands right before its first read, so few are live at once.
  let (count, names) = (sandwich.names.len, sandwich.names)
  result = initSpelling()
  for basis in 0..<count: result.values.add spellElement(n, countBelow(sandwich.b, basis))
  var siblings = initTable[string, seq[EntrySandwich]]()
  for entry in sandwich.entries: siblings.mgetOrPut(entry.toKey, @[]).add entry

  let reached = sandwich.reached
  for output in 0..<count:
    if not output.isIn(reached): continue
    var sum = ""
    for k in 0..<count:
      let entry = sandwich.entries[output * count + k]
      if entry.len == 0: continue
      var places: seq[int] = @[]
      for place in 0..<entry.len: places.add place
      let factor = result.combineEntry(names, entry, siblings.getOrDefault(entry.toKey), places)
      if sum.len > 0:
        sum.add " + "
        inc result.operations
      let operand = spellElement(m, countBelow(sandwich.a, k))
      sum.add toSummand(&(result.values[factor], " * ", operand), entry[0].coefficient < 0)
      inc result.operations
    result.code.add &("result.stored[", countBelow(reached, output), "] = ", sum, "\n")

proc spellChain(sandwich: Sandwich; m, n: NifCursor): Spelling =
  ## Spell sandwich as chain: 𝐭 = 𝐧 ⟇ 𝐦 first, then 𝐭 ⟇ 𝐧̰ for each output.
  ##   Sign of antireverse folds into each term of second antiproduct.
  ##   Both antiproducts are spelled from Cayley tables, so 𝐭 holds only bases that output reads.
  let (count, names, reached) = (sandwich.names.len, sandwich.names, sandwich.reached)
  result = initSpelling()
  var
    sums_t, sums_output = newSeq[string](count)
    bases_t = 0'u64  # Bases that 𝐧 ⟇ 𝐦 reaches.
    bases_read = 0'u64  # Bases of 𝐭 that some output reads.
  for i in 0..<count:
    for k in 0..<count:
      if i.isIn(sandwich.b) and k.isIn(sandwich.a):
        for term in sandwich.product[i * count + k]: bases_t = bases_t or (1'u64 shl term.target)

  # Gather terms ±𝐭ₓ𝐧ᵧ of each output, and bases of 𝐭 that they read.
  for x in 0..<count:
    for y in 0..<count:
      if not (x.isIn(bases_t) and y.isIn(sandwich.b)): continue
      for reversed in sandwich.reverse[y]:
        for term in sandwich.product[x * count + reversed.target]:
          if not term.target.isIn(reached): continue
          bases_read = bases_read or (1'u64 shl x)
          if sums_output[term.target].len > 0:
            sums_output[term.target].add " + "
            inc result.operations
          let product = &("t_", names[x], " * ", spellElement(n, countBelow(sandwich.b, y)))
          sums_output[term.target].add toSummand(product, term.is_negated xor reversed.is_negated)
          inc result.operations

  # Gather terms ±𝐧ᵢ𝐦ₖ of each basis of 𝐭 that some output reads.
  for i in 0..<count:
    for k in 0..<count:
      if not (i.isIn(sandwich.b) and k.isIn(sandwich.a)): continue
      for term in sandwich.product[i * count + k]:
        if not term.target.isIn(bases_read): continue
        if sums_t[term.target].len > 0:
          sums_t[term.target].add " + "
          inc result.operations
        let product = &(
          spellElement(n, countBelow(sandwich.b, i)), " * ",
          spellElement(m, countBelow(sandwich.a, k))
        )
        sums_t[term.target].add toSummand(product, term.is_negated)
        inc result.operations

  # Spell each basis of 𝐭 once, then each output from them.
  for x in 0..<count:
    if x.isIn(bases_read): result.code.add &("let t_", names[x], " = ", sums_t[x], "\n")
  for output in 0..<count:
    if output.isIn(reached):
      result.code.add &(
        "result.stored[", countBelow(reached, output), "] = ", sums_output[output], "\n"
      )

proc emitSandwichOperator(n: NifCursor): NifBuilder =
  ## Emit function of sandwich over multivectors of any types.
  ##
  ## Input: `(stmts defineSandwich <dimensions> <symbols> <docs> <product> <reverse>)`.
  ##
  ## Output: as `emitOperator`, with terms of both tables as one text, and `computeSandwich`.
  var args = callArgs(n)
  let names = names(int(intValue(firstChild(args))))
  skip args
  let symbols = stringValue(args)
  skip args
  let docs = stringValue(args)
  skip args
  let product = spellTerms(names, args)
  skip args
  let texts = &(product, "|", spellTerms(names, args))
  result = toTree(&(
    "func `", symbols, "`*[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): ",
    "MultivectorOf[sandwiched(\"", texts, "\", A, B)] {.inline, noinit, untyped.} =\n",
    "  ## ", docs, "\n",
    "  computeSandwich(\"", texts, "\", A, m, B, n)\n",
  ), n.info)

proc emitSandwich(n: NifCursor): NifBuilder =
  ## Emit lines that compute sandwich, in order of fewer operations; tie keeps matrix.
  ##
  ## Input: `(stmts computeSandwich <terms> <bases> <m> <bases> <n>)`.
  ##
  ## Output, as of 𝐧 ⟇ 𝐦 ⟇ 𝐧̰ at 2D, where both operands are vectors:
  ##
  ##   let pair_E2_E2 = n.stored[1] * n.stored[1]
  ##   let doubled_E2 = n.stored[1] + n.stored[1]
  ##   let pair_E1_E2 = n.stored[0] * doubled_E2
  ##   result.stored[0] = -(pair_E2_E2 * m.stored[0]) + pair_E1_E2 * m.stored[1]
  ##   result.stored[1] = pair_E2_E2 * m.stored[1]
  let call = readComputation(n)
  let
    sandwich = constructSandwich(call.terms, call.left, call.right)
    matrix = spellMatrix(sandwich, call.operand_left, call.operand_right)
    chain = spellChain(sandwich, call.operand_left, call.operand_right)
  result = toTree(if chain.operations < matrix.operations: chain.code else: matrix.code, n.info)
```

## Edit `pga/deps/emitters.nim`

```nim
  of "union", "reached", "widened": result = emitSet(n)
  of "defineFunction": result = emitOperator(n)
  of "computeTerms": result = emitComputation(n)
  of "combineOperands": result = emitCombination(n)
```

```nim
  of "union", "reached", "sandwiched", "widened": result = emitSet(n)
  of "defineFunction": result = emitOperator(n)
  of "computeTerms": result = emitComputation(n)
  of "combineOperands": result = emitCombination(n)
  of "defineSandwich": result = emitSandwichOperator(n)
  of "computeSandwich": result = emitSandwich(n)
```

## Edit `pga/operators.nim`

```nim
#[ Dynamic Operators ]#


#[ Wedge ]#

func `∧`*[B: static Bases](s: Coefficient, m: MultivectorOf[B]): MultivectorOf[B]
```

```nim
#[ Dynamic Operators ]#


#[ Sandwich ]#

template sandwiched(terms: static[string]; a, b: Bases): Bases {.plugin: "deps/emitters".}
  ## Gather bases that sandwich reaches from those of its operands, as parameter of type.


template computeSandwich(
  terms: static[string]; a: static Bases; m: untyped; b: static Bases; n: untyped
) {.plugin: "deps/emitters".}
  ## Write `result` of caller: terms of sandwich for both types, in fewer of two orders.


template defineSandwich(
  dimensions: static[int]; symbols, docs: static[string]; product, reverse: typed
) {.plugin: "deps/emitters".}
  ## Define operator that multiplies operand by another from left, and by its reverse from right.


defineSandwich(
  static(DIMENSIONS),
  "⟇⟇~∘",
  "Transform multivector by operator, i.e. 𝐧 ⟇ 𝐦 ⟇ 𝐧̰, in fewer of two orders.",
  static(CAYLEYS_WEDGE_DOT.anti),
  static(CAYLEYS_REVERSE.anti),
)



#[ Wedge ]#

func `∧`*[B: static Bases](s: Coefficient, m: MultivectorOf[B]): MultivectorOf[B]
```

## Edit `tests/suites.nim`

```nim
  checkTyped(operator, operator, a, as_exact = true)


template checkTypedMaps(a: untyped) {.untyped.} =
  ## Check each map on samples over `a`.
```

```nim
  checkTyped(operator, operator, a, as_exact = true)


template checkTypedSandwich(a, b: untyped) {.untyped.} =
  ## Check sandwich of samples over `a` by samples over `b` near chain of full forms.
  ##   Operator and chain sum their terms in other orders, so they agree within tolerance alone.
  ##   Also check its type holds each basis that chain reaches, and no other.
  block:
    var reached = default(Bases)
    for _ in 0..<SAMPLES:
      let
        m = sampleOf[static(a)]()
        n = sampleOf[static(b)]()
        (f, g) = (m.toMultivector, n.toMultivector)
        chain = (g ⟇ f) ⟇ (~∘ g)
      check (m ⟇⟇~∘ n).toMultivector =~ chain
      for c in Basis:
        if abs(chain[c]) > TOLERANCE_ABS: reached.incl(c)
    check basesType(sampleOf[static(a)]() ⟇⟇~∘ sampleOf[static(b)]()).mask == reached.mask


template checkTypedMaps(a: untyped) {.untyped.} =
  ## Check each map on samples over `a`.
```

## Edit `tests/suites.nim`

```nim
    checkTypedScaling(SETS.scattered)
```

```nim
    checkTypedScaling(SETS.scattered)


  test "Sandwich: near chain of full forms, typed by bases its table reaches":
    checkTypedSandwich(SETS_NAMED.all, SETS_NAMED.even)
    checkTypedSandwich(SETS_NAMED.all, SETS_NAMED.odd)
    checkTypedSandwich(VECTORS, SETS_NAMED.even)
    checkTypedSandwich(VECTORS, SETS_NAMED.odd)
    checkTypedSandwich(BIVECTORS, SETS_NAMED.even)
    checkTypedSandwich(SETS_NAMED.even, SETS_NAMED.odd)
    checkTypedSandwich(SETS.scattered, VECTORS)
    checkTypedSandwich(SETS_NAMED.all, SETS_NAMED.all)
    checkTypedSandwich(VECTORS, SETS_NAMED.all)
    checkTypedSandwich(SETS_NAMED.even, SETS_NAMED.all)


  test "Sandwich: near chain of full forms for full samples, and alias reads operator":
    for (m, n, _) in sampleMultivectors():
      let v = sampleOf[static(VECTORS)]()
      check m ⟇⟇~∘ n =~ (n ⟇ m) ⟇ (~∘ n)
      check (v ⟇⟇~∘ n).toMultivector =~ (n ⟇ v) ⟇ (~∘ n)
      checkSame(transform(m, n), m ⟇⟇~∘ n)
    let (v, e) = (sampleOf[static(VECTORS)](), sampleOf[static(SETS_NAMED.even)]())
    check transform(v, e).toMultivector =~ (v ⟇⟇~∘ e).toMultivector
```
