# One operator for the transform of a multivector, built from the types of its operands

`⟇⟇~∘` transforms 𝐦 by 𝐧 in one call: the sandwich 𝐧 ⟇ 𝐦 ⟇ 𝐧̰, which pin spells in three steps. It
builds the terms of that sandwich from the types of both operands, when the code compiles. Then it
shares the sums that they have in common, and writes them out in the fewer of two orders. So each
value of each type transforms by its own terms. `pga.nim` names the operator `transform`, and two
tests of the suite `Typed operators` hold both to the chain. Every edit quotes text of P04.

## Edit `pga/operators.nim`

```nim
# Functions rather than templates, unlike full forms above: generic template over static bases
#   crashes compiler where called ("field 'sons' is not accessible"), in Nim 2.4.0 and devel.
```

```nim
#[ Sandwich ]#

# Sandwich 𝐧 ⟇ 𝐦 ⟇ 𝐧̰ sums terms ±𝐧ᵢ𝐦ₖ𝐧ⱼ that Cayley tables give for types of both operands,
#   when code compiles. So each value of each type transforms by its own terms.
# Sum has two orders, each written out from Cayley tables, and operator keeps one of fewer
#   multiplies and adds. So choice reads algebra alone, and holds on every machine.
#   Matrix multiplies 𝐧 by 𝐧 first, as coefficients commute: one product per pair of 𝐧, then
#     one multiply per entry. Entries that sum same pairs share groups of their terms.
#   Chain multiplies 𝐧 by 𝐦 first, then by 𝐧̰: one 𝐭 serves each output, but each pair of 𝐧 is
#     read twice.
#   Neither order wins on every pair of types, so count decides.

type  # Define terms of sandwich of 𝐦 by 𝐧, as matrix of entries.
  TermSandwich = object  ## Define one term c 𝐧ᵢ𝐧ⱼ of entry.
    pair: (Basis, Basis)  ## Bases i, j of operator 𝐧; cross pair i ≠ j reads 2𝐧ᵢ𝐧ⱼ.
    coefficient: int  ## Signed weight of product of pair, halved for cross pair.
  EntrySandwich = seq[TermSandwich]  ## Define factor of one basis of 𝐦 in one output.
  MatrixSandwich = array[Basis, array[Basis, EntrySandwich]]  ## Define entries by output, operand.
  ValuesSandwich = object  ## Define values that code of sandwich names, each by number.
    names: seq[NimNode]  ## Code that reads each value; coefficients of 𝐧 first, by basis.
    numbers: Table[(int, char, int), int]  ## Value by operation on two others.
    steps: NimNode  ## Code so far, where each value stands right before its first read.


func constructSandwich(a, b: Bases): MatrixSandwich {.compileTime.} =
  ## Construct sandwich 𝐧 ⟇ 𝐦 ⟇ 𝐧̰ over bases `a` of 𝐦 and pairs of bases `b` of 𝐧.
  ##   Term 𝐧ᵢ𝐦ₖ𝐧ⱼ lands where 𝐞ᵢ ⟇ 𝐞ₖ ⟇ 𝐞̰ⱼ does. Coefficients commute, so cross pair sums both
  ##     orders, which comes out even in each algebra, and keeps half, as its product reads
  ##     one basis doubled. So each rigid term weighs ±1.
  ##   Walks each pair and operand basis once, so no term is searched for; VM bounds iterations.
  ##   Bases of 𝐧 run by their flags, so those that hold last vector come last. Rigid metric drops
  ##     each cross pair without one of them, so they alone are doubled.
  let
    product = CAYLEYS_WEDGE_DOT.anti
    reverse = CAYLEYS_REVERSE.anti
    bases = b.toSeq.sortedByIt(uint(it.toFlags))
  for index, i in bases:
    for j in bases[index..^1]:
      let orders = if i == j: @[(i, j)] else: @[(i, j), (j, i)]
      for k in a:
        var sums: seq[(Basis, int)]  # Coefficient of each output basis, over both orders.
        for (left, right) in orders:
          for first in product[left][k]:
            for reversed in reverse[right]:
              for second in product[first.basis][reversed.basis]:
                let sign =
                  (if first.is_negated: -1 else: 1) * (if reversed.is_negated: -1 else: 1) *
                  (if second.is_negated: -1 else: 1)
                var is_merged = false
                for sum in sums.mitems:
                  if sum[0] == second.basis:
                    sum[1] += sign
                    is_merged = true
                    break
                if not is_merged: sums.add (second.basis, sign)
        for (output, coefficient) in sums:
          if coefficient == 0: continue
          doAssert i == j or coefficient mod 2 == 0,
            "Cross pair must weigh even; got `" & $coefficient & "` at " & $output & "."
          result[output][k].add TermSandwich(
            pair: (i, j), coefficient: if i == j: coefficient else: coefficient div 2
          )


func basesReached(matrix: MatrixSandwich): Bases {.compileTime.} =
  ## Choose output bases that some entry of sandwich reaches.
  for output in Basis:
    for entry in matrix[output]:
      if entry.len > 0: result.incl output


macro emitSandwichedByBasis(A, B: static Bases, r, m, n: untyped): untyped =
  ## Emit one assignment per basis that sandwich of bases `A` of `m` by bases `B` of `n` reaches.
  ##   Writes out matrix and chain, then keeps one of fewer operations; tie keeps matrix.
  func countOperations(x: NimNode): int =
    ## Count multiplies, adds and subtractions of emitted code, each once; negation counts none.
    ##   Add of negated term is subtraction in C, so it counts as one add.
    if x.kind == nnkInfix: result = 1
    for child in x: result += countOperations(child)

  func combine(
    values: var ValuesSandwich, x: int, operation: char, y: int, name = ""
  ): int =
    ## Write `x operation y` under name where code does not hold it yet, and give its number.
    ##   Looks value up by numbers, since hash of text costs VM eight iterations per word.
    result = values.numbers.mgetOrPut((x, operation, y), values.names.len)
    if result < values.names.len: return
    values.names.add ident(if name == "": "sum_" & $result else: name)
    values.steps.add newLetStmt(
      values.names[result], infix(values.names[x], $operation, values.names[y])
    )

  func combineProduct(values: var ValuesSandwich, term: TermSandwich): int =
    ## Combine product of pair of bases of `n`, as often as its term weighs, without its sign.
    ##   Cross pair reads its second basis doubled, so each basis doubles once at most.
    let
      (i, j) = term.pair
      factor = if i == j: ord(j) else: values.combine(ord(j), '+', ord(j), "doubled_" & $j)
      product = values.combine(ord(i), '*', factor, "pair_" & $i & "_" & $j)
    result = product
    for _ in 1..<abs(term.coefficient): result = values.combine(result, '+', product)

  func combineEntry(
    values: var ValuesSandwich, entry: EntrySandwich, siblings: seq[EntrySandwich], places: seq[int]
  ): int =
    ## Combine terms of entry at places, first one positive, as sum of two groups of them.
    ##   Siblings sum same pairs under other signs. Two that differ agree, up to one sign, on
    ##     each group. So both read same two groups, and each spends one add.
    if places.len == 1: return values.combineProduct(entry[places[0]])
    func isApart(terms: EntrySandwich, place: int): bool =
      ## Check whether term at place differs in sign from first one.
      (terms[place].coefficient < 0) != (terms[places[0]].coefficient < 0)

    # Choose groups by first sibling that differs from first one, or as halves where none does.
    var groups: array[2, seq[int]]
    for sibling in siblings:
      groups = [@[], @[]]
      for place in places:
        groups[ord(sibling.isApart(place) != siblings[0].isApart(place))].add place
      if groups[1].len > 0: break
    if groups[1].len == 0:
      groups = [places[0..<places.len div 2], places[places.len div 2..^1]]

    # Sum both groups, each up to its sign.
    let
      former = values.combineEntry(entry, siblings, groups[0])
      latter = values.combineEntry(entry, siblings, groups[1])
    values.combine(former, if entry.isApart(groups[1][0]): '-' else: '+', latter)

  func emitMatrix(matrix: MatrixSandwich): NimNode =
    ## Emit sandwich as matrix: each entry from products of pairs of `n`, then by basis of `m`.
    ##   Each product and sum stands right before its first read, so few are live at once.
    var
      siblings: Table[seq[(Basis, Basis)], seq[EntrySandwich]]  # Entries by pairs that they sum.
      values = ValuesSandwich(steps: newStmtList())
    for b in Basis:
      let basis = emitBasis(b)
      values.names.add(quote do: `n`[`basis`])
    for entries in matrix:
      for entry in entries: siblings.mgetOrPut(entry.mapIt(it.pair), @[]).add entry

    # Determine sum of each output over its entries, and values that it reads before it.
    for output in basesReached(matrix):
      var summands: seq[NimNode]
      for k, entry in matrix[output]:
        if entry.len == 0: continue
        let
          same = siblings.getOrDefault(entry.mapIt(it.pair))
          factor = values.names[values.combineEntry(entry, same, toSeq(0..<entry.len))]
          basis_k = emitBasis(k)
          summand = infix(factor, "*", quote do: `m`[`basis_k`])
        summands.add(if entry[0].coefficient < 0: prefix(summand, "-") else: summand)
      let
        b = emitBasis(output)
        value = emitSum(summands)
      values.steps.add quote do:
        `r`[`b`] = `value`
    values.steps

  func emitChain(bases: Bases): NimNode =
    ## Emit sandwich as chain: 𝐭 = 𝐧 ⟇ 𝐦 first, then 𝐭 ⟇ 𝐧̰ for each of `bases`.
    ##   Both antiproducts are spelled from Cayley tables, so 𝐭 holds only bases that output reads.
    ##   Sign of antireverse folds into each term of second antiproduct.
    let
      product = CAYLEYS_WEDGE_DOT.anti
      reverse = CAYLEYS_REVERSE.anti
    var
      terms_t, terms_output: array[Basis, seq[NimNode]]  # Terms of each basis of 𝐭, of each output.
      bases_read: Bases  # Bases of 𝐭 that some output reads.

    # Determine terms ±𝐭ₓ𝐧ᵧ of each output, and bases of 𝐭 that they read.
    for x in basesMultiplied(product, B, A):
      for y in B:
        for reversed in reverse[y]:
          for destination in product[x][reversed.basis]:
            if destination.basis notin bases: continue
            bases_read.incl x
            let
              (t, basis_y) = (ident("t_" & $x), emitBasis(y))
              term = quote do: `t` * `n`[`basis_y`]
            terms_output[destination.basis].add(
              if destination.is_negated xor reversed.is_negated: prefix(term, "-") else: term
            )

    # Determine terms ±𝐧ᵢ𝐦ₖ of each basis of 𝐭 that some output reads.
    for i in B:
      for k in A:
        for destination in product[i][k]:
          if destination.basis notin bases_read: continue
          let
            (basis_i, basis_k) = (emitBasis(i), emitBasis(k))
            term = quote do: `n`[`basis_i`] * `m`[`basis_k`]
          terms_t[destination.basis].add(if destination.is_negated: prefix(term, "-") else: term)

    # Construct body: each basis of 𝐭 once, then each output from them.
    var products = newNimNode(nnkLetSection)
    for x in bases_read:
      products.add newIdentDefs(ident("t_" & $x), newEmptyNode(), emitSum(terms_t[x]))
    result = newStmtList()
    if products.len > 0: result.add products
    for output in bases:
      let
        b = emitBasis(output)
        value = emitSum(terms_output[output])
      result.add quote do:
        `r`[`b`] = `value`

  # Keep order of fewer operations, from sum that types of both operands give.
  let
    sandwich = constructSandwich(A, B)
    matrix = emitMatrix(sandwich)
    chain = emitChain(basesReached(sandwich))
  if countOperations(chain) < countOperations(matrix): chain else: matrix


func `⟇⟇~∘`*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B],
): typeof(zeroNamed[basesReached(constructSandwich(A, B))]()) {.inline, noinit.} =
  ## Transform multivector by operator of any types, i.e. 𝐧 ⟇ 𝐦 ⟇ 𝐧̰, in fewer of two orders.
  emitSandwichedByBasis(A, B, result, m, n)


# Functions rather than templates, unlike full forms above: generic template over static bases
#   crashes compiler where called ("field 'sons' is not accessible"), in Nim 2.4.0 and devel.
```

## Edit `pga/operators.nim`

```nim
import std/[macros, math, options]

import ./[algebra, cayleys {.all.}, emitters, multivectors]
```

```nim
import std/[algorithm, macros, math, options, sequtils]
# Leave `[]` of tables out, since each `[]` that operators generate would try it too. That adds
#   3.3 s to build of `import pga` at cga6d, i.e. third of it (2027-01-01).
from std/tables import Table, getOrDefault, mgetOrPut

import ./[algebra {.all.}, cayleys {.all.}, emitters, multivectors]
```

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
func projectOrthogonalAnti*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B],
): auto {.inline.} = n ∧ (m ∨☆ n)
  ## Project multivector antiorthogonally onto another, i.e. 𝐧 ∧ (𝐦 ∨ 𝐧☆).
  ##   Moves higher-dimensional object onto lower one.
```

```nim
func projectOrthogonalAnti*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B],
): auto {.inline.} = n ∧ (m ∨☆ n)
  ## Project multivector antiorthogonally onto another, i.e. 𝐧 ∧ (𝐦 ∨ 𝐧☆).
  ##   Moves higher-dimensional object onto lower one.

func transform*[A, B: static Bases](
  m: MultivectorOf[A], n: MultivectorOf[B],
): auto {.inline.} = m ⟇⟇~∘ n
  ## Transform multivector by operator, i.e. 𝐧 ⟇ 𝐦 ⟇ 𝐧̰, as `⟇⟇~∘` reads it.
```

## Edit `tests/suites.nim`

```nim
const EMPTY: Bases = {}
```

```nim
template checkTypedSandwich(A, B: static Bases) =
  ## Check typed sandwich of samples over `A` by samples over `B` near chain of full forms.
  ##   Operator and chain sum their terms in other orders, so they agree within tolerance alone.
  ##   Also check its type holds each basis that chain reaches, and no other.
  block:
    var reached: Bases
    for _ in 0..<SAMPLES:
      let
        m = sampleOf[A]()
        n = sampleOf[B]()
        (f, g) = (m.toMultivector, n.toMultivector)
        chain = (g ⟇ f) ⟇ (~∘ g)
      check (m ⟇⟇~∘ n).toMultivector =~ chain
      for b in Basis:
        if abs(chain[b]) > TOLERANCE_ABS: reached.incl(b)
    check basesType(sampleOf[A]() ⟇⟇~∘ sampleOf[B]()) == reached


const EMPTY: Bases = {}
```

## Edit `tests/suites.nim`

```nim
  test "Scaling, norms and unitizing: equal full forms exactly, scaling keeps type":
    checkTypedScaling(VECTORS)
    checkTypedScaling(EVEN)
    checkTypedScaling(SCATTERED)
```

```nim
  test "Scaling, norms and unitizing: equal full forms exactly, scaling keeps type":
    checkTypedScaling(VECTORS)
    checkTypedScaling(EVEN)
    checkTypedScaling(SCATTERED)


  test "Sandwich: near chain of full forms, typed by bases its table reaches":
    checkTypedSandwich(ALL, EVEN)
    checkTypedSandwich(ALL, ODD)
    checkTypedSandwich(VECTORS, EVEN)
    checkTypedSandwich(VECTORS, ODD)
    checkTypedSandwich(BIVECTORS, EVEN)
    checkTypedSandwich(EVEN, ODD)
    checkTypedSandwich(SCATTERED, VECTORS)
    checkTypedSandwich(ALL, ALL)
    checkTypedSandwich(VECTORS, ALL)
    checkTypedSandwich(EVEN, ALL)


  test "Sandwich: near chain of full forms for full samples, and alias reads operator":
    for (m, n, _) in sampleMultivectors():
      let v = sampleOf[VECTORS]()
      check m ⟇⟇~∘ n =~ (n ⟇ m) ⟇ (~∘ n)
      check (v ⟇⟇~∘ n).toMultivector =~ (n ⟇ v) ⟇ (~∘ n)
      checkSame(transform(m, n), m ⟇⟇~∘ n)
    let (v, e) = (sampleOf[VECTORS](), sampleOf[EVEN]())
    check transform(v, e).toMultivector =~ (v ⟇⟇~∘ e).toMultivector
```
