# Cayley derivation as edits at pin

Duals, interior products, antireverse and attitude read two of the three rules, in place of
constructors of their own. Each order of ⩔ₖ is the conjugate of that order of ⩓ₖ by complements,
so one transwedge family comes from its sum. The dot reads the transwedge 𝐚 ⩓ₖ 𝐛 where
k = gr 𝐚 = gr 𝐛, as at pin. The parts split by the projective vectors in both algebras. This
change adds `applyMap` and `constructDot`. `cayleys.nim` is replaced whole, since its tables and
constructors change together.

Some code loses its last reader:

- `constructProductExterior` loses its `Anti` branch, which no caller reached, and the two
  parameters that only this branch read.
- `Spatiality` has no reader in the library. It stays, marked `used`, because the tests read it.
- The radius norm reads ∘ whole, so `filterGrades` loses its one caller. Both of its overloads
  stay, marked `used`.

Every exported table keeps its name and shape, and each cell keeps its terms with their signs. In
some cells of ⩔ₖ in CGA, the conjugate holds those terms in another order than the sum at pin.
Each such cell holds a pair of terms that cancel. The emitter adds terms in the order of the cell,
so a result of ⩔ₖ can round otherwise in its last bit. That is expected, and not measured.

The suite `Internal: Cayley routes` of the library holds each route of the library map into each
Cayley table: the route that the library follows, and each other route. It also holds each
constructor at pin that this change replaces, as test code. Each route and each constructor must
equal the table of the library in the net terms of each cell. Each route has a test of its own,
so the library map can name the test of each line. A route that holds in one algebra alone skips
in the other. The suite holds that the dot equals 𝐚ᵀ𝐆𝐛, as in Lengyel's figure 2.16.

### Order of edits

Other edits of `pga/cayleys.nim` and `tests/suites.nim` land in this order against the edits
below:

- P08, `compound-tables`, quotes a line of the header of this file and reads `applyMap`, so it
  lands after this proposal. P03, `partner-sign`, quotes P08 and lands after it.
- The change `cayleys-hygiene` renames an overload of `constructProductInterior`, which this
  proposal deletes. So the edits of that change are void once this proposal lands. Its other
  idea still applies: this proposal writes the parity k(k−1)/2 of the reverse twice, in
  `reverse` and in `constructProductGeometric`. After this proposal, its edit quotes those lines.
- The changes `doc-comments` and `doc-comments-2` edit `pga/cayleys.nim` too. If this proposal
  lands second, its Replace carries their text under a new digest. If a change lands second, its
  edits of that file apply as written, with two exceptions. Two edits of `doc-comments` quote
  lines that this proposal rewrites: the type section with `Spatiality`, and the doc of
  `constructProductsTransitional`. If `doc-comments` lands second, these two edits quote the
  lines of this proposal again.
- The edit of `doc-comments` that quotes `  CAYLEYS_DOT* = block:` applies after this proposal
  too. It then gives a doc to one table constant, and this proposal gives none. The header of
  this file states the dot already.
- `doc-comments-2` also edits the import line of `tests/suites.nim` that this proposal edits. If
  `doc-comments-2` lands second, it quotes that line again.
- P12, `cayley-cells`, lands first (#1385D1 a). So the Replace below starts from the file as P12
  leaves it, and builds each cell with `toBasesSigned`. Each table of a route in the suite holds
  the cell of P12 too. The sum of orders holds pairs of terms that cancel beyond that cell, so it
  keeps `seq` cells, in `Cayley2DSum`.

## Edit `tests/suites.nim`

```nim
import ../pga/[algebra {.all.}, multivectors {.all.}, operators]
```

```nim
import ../pga/[algebra {.all.}, cayleys {.all.}, multivectors {.all.}, operators]
```

## Edit `tests/suites.nim`

```nim
randomize(0)
```

```nim
randomize(0)


type Cayley2DSum = array[Basis, array[Basis, seq[BasisSigned]]]
  ## Define product table whose cells hold any count of terms, as reference sum of orders needs.
  ##   Its pairs of terms cancel in net terms alone, so they outgrow cell of library.
```

## Edit `tests/suites.nim`

```nim
    check c == "E412"



suite "Chapter 2":
```

```nim
    check c == "E412"


func isEqualNet[C](a: C, b: BasesSigned): bool {.compileTime.} =
  ## Determine if two cells hold same net terms, i.e. same bases with signs summed.
  ##   First cell is cell of library, or `seq` of reference sum.
  var counts: array[Basis, int]
  for term in a: counts[term.basis] += (if term.is_negated: -1 else: 1)
  for term in b: counts[term.basis] -= (if term.is_negated: -1 else: 1)
  for count in counts:
    if count != 0: return false
  true


func countCellsDiffering(a, b: Cayley1D): int {.compileTime.} =
  ## Count cells of two maps whose net terms differ.
  for operand in Basis:
    if not isEqualNet(a[operand], b[operand]): inc result


func countCellsDiffering(a, b: Cayley2D): int {.compileTime.} =
  ## Count cells of two products whose net terms differ.
  for m in Basis:
    for n in Basis:
      if not isEqualNet(a[m][n], b[m][n]): inc result


func countCellsDiffering(a: Cayley2DSum, b: Cayley2D): int {.compileTime.} =
  ## Count cells of reference sum and product of library whose net terms differ.
  for m in Basis:
    for n in Basis:
      if not isEqualNet(a[m][n], b[m][n]): inc result


func countCellsDiffering[T](a, b: Chiral[T]): int {.compileTime.} =
  ## Count cells whose net terms differ, over left and right tables.
  countCellsDiffering(a.left, b.left) + countCellsDiffering(a.right, b.right)


func countCellsDiffering[T](a, b: Formal[T]): int {.compileTime.} =
  ## Count cells whose net terms differ, over round tables and, in CGA, flat ones.
  when IS_RIGID: countCellsDiffering(a.round, b.round)
  else: countCellsDiffering(a.round, b.round) + countCellsDiffering(a.flat, b.flat)


func countCellsDiffering[T](a, b: Partial[T]): int {.compileTime.} =
  ## Count cells whose net terms differ, over bulk and weight tables.
  countCellsDiffering(a.bulk, b.bulk) + countCellsDiffering(a.weight, b.weight)


func mapTerms(map: Cayley1D, terms: BasesSigned): BasesSigned {.compileTime.} =
  ## Map sum of terms through 1D table, term by term.
  for term in terms:
    for term_map in map[term.basis]:
      result.add BasisSigned(
        basis: term_map.basis,
        is_negated: term.is_negated xor term_map.is_negated,
      )


func multiplyTerms(cayley: Cayley2D; a, b: BasesSigned): BasesSigned {.compileTime.} =
  ## Multiply two sums of terms through 2D table, pair of terms by pair.
  for term_a in a:
    for term_b in b:
      for term in cayley[term_a.basis][term_b.basis]:
        result.add BasisSigned(
          basis: term.basis,
          is_negated: term_a.is_negated xor term_b.is_negated xor term.is_negated,
        )


func constructConjugate(cayley: Cayley1D): Cayley1D {.compileTime.} =
  ## Construct conjugate of map by complements, e.g. 𝔾𝐮 = ⟨𝐆𝐮̄⟩̲ from 𝐆.
  for b in Basis:
    result[b] = CAYLEYS_COMPLEMENT.left.mapTerms(cayley.mapTerms(CAYLEYS_COMPLEMENT.right[b]))


func constructConjugate(cayley: Cayley2D): Cayley2D {.compileTime.} =
  ## Construct conjugate of product by complements, e.g. 𝐚 ∨ 𝐛 = ⟨𝐚̄ ∧ 𝐛̄⟩̲ from wedge.
  for m in Basis:
    for n in Basis:
      let product = cayley.multiplyTerms(CAYLEYS_COMPLEMENT.right[m], CAYLEYS_COMPLEMENT.right[n])
      result[m][n] = CAYLEYS_COMPLEMENT.left.mapTerms(product)


func constructMapByConstant(cayley: Cayley2D, constant: BasisSigned): Cayley1D {.compileTime.} =
  ## Construct map that fixes right operand of product, e.g. 𝐮 ↦ 𝐮 ∨ 𝐞̄ᵒ for attitude.
  for b in Basis:
    result[b] = cayley.multiplyTerms(b.toSigned.toBasesSigned, constant.toBasesSigned)


func constructInner(cayley: Cayley2D): Cayley2D {.compileTime.} =
  ## Construct inner product from interior one, keeping cells whose operands share grade.
  for m in Basis:
    for n in Basis:
      if m.grade == n.grade: result[m][n] = cayley[m][n]


func constructProductExteriorDirect(
  complements: Chiral[Cayley1D], spatiality: Spatiality
): Cayley2D {.compileTime.} =
  ## Construct Cayley table for exterior/(anti)wedge product directly, as reference for its route.
  for m in Basis:
    for n in Basis:
      # Retrieve product reduction if not degenerate.
      let product = case spatiality
        of Spatiality.Base: multiplyExterior(m.toSigned, n.toSigned)
        of Spatiality.Anti: multiplyExterior(
          complements.right[m].toSigned,
          complements.right[n].toSigned,
        )
      if product.is_degenerate: continue

      # Construct exterior product mappings.
      result[m][n].add(case spatiality
        of Spatiality.Base: product.basis
        of Spatiality.Anti:
          let product_complement = complements.left[product.basis.basis].toSigned
          BasisSigned(
            basis: product_complement.basis,
            is_negated: product.basis.is_negated xor product_complement.is_negated,
          )
      )


func constructDualDirect(
  exomorphisms: Spatial[Cayley1D],
  complements: Chiral[Cayley1D],
  spatiality: Spatiality,
  chirality: Chirality,
): Cayley1D {.compileTime.} =
  ## Construct Cayley table for left/right (anti)dual directly, as reference for its route.
  let
    exomorphism = case spatiality
      of Spatiality.Base: exomorphisms.base
      of Spatiality.Anti: exomorphisms.anti
    complement = case chirality
      of Chirality.Left: complements.left
      of Chirality.Right: complements.right

  # Complement image of each operand under exomorphism.
  for operand, product in exomorphism:
    if product.len == 0: continue
    let
      product_signed = product.toSigned
      product_complement = complement[product_signed.basis].toSigned
    result[operand] = BasisSigned(
      basis: product_complement.basis,
      is_negated: product_signed.is_negated xor product_complement.is_negated,
    ).toBasesSigned


func constructDualsDirect(spatiality: Spatiality): Chiral[Cayley1D] {.compileTime.} =
  ## Construct left and right (anti)dual by direct constructor, one call each.
  Chiral[Cayley1D](
    left: constructDualDirect(
      CAYLEYS_EXOMORPHISM_METRIC, CAYLEYS_COMPLEMENT, spatiality, Chirality.Left
    ),
    right: constructDualDirect(
      CAYLEYS_EXOMORPHISM_METRIC, CAYLEYS_COMPLEMENT, spatiality, Chirality.Right
    ),
  )


func constructProductTransitionalDirect(
  order: Order;
  complement, dual: Cayley1D;
  wedges: Spatial[Cayley2D];
  chirality: Chirality;
  spatiality: Spatiality
): Cayley2D {.compileTime.} =
  ## Construct Cayley table for selected order of transitional product, as direct sum.
  ##   I.e. 𝐚 ⩓ₖ 𝐛 = Σ (𝐜̲ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜★) where gr 𝐜 = k,
  ##     and 𝐚 ⩔ₖ 𝐛 = Σ (𝐜̲ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜☆) where n − gr 𝐜 = k.

  # Determine orientation of wedges.
  let
    wedge_outer = case spatiality
      of Spatiality.Base: wedges.anti
      of Spatiality.Anti: wedges.base
    wedge_inner = case spatiality
      of Spatiality.Base: wedges.base
      of Spatiality.Anti: wedges.anti

  # Sum one term for each basis 𝐜 of order, over each pair of operands.
  for c in Basis:
    # Skip over grades of different orders.
    let order_c = case spatiality
      of Spatiality.Base: Order(c.grade)
      of Spatiality.Anti: Order(c.gradeAnti)
    if order_c != order: continue

    # Detect if dual degenerates.
    if dual[c].len == 0: continue

    # Determine sides for each operator.
    let
      c_complement = complement[c].toSigned
      c_dual = dual[c].toSigned
      operators = case chirality
        of Chirality.Left: Chiral[Basis](left: c_dual.basis, right: c_complement.basis)
        of Chirality.Right: Chiral[Basis](left: c_complement.basis, right: c_dual.basis)

    # Reduce left side product for each left operand.
    for m in Basis:
      let products_left = wedge_outer[operators.left][m]
      if products_left.len == 0: continue

      # Reduce right side product for each right operand.
      for n in Basis:
        let products_right = wedge_outer[n][operators.right]
        if products_right.len == 0: continue

        # Reduce product between both sides.
        let
          product_left = products_left.toSigned
          product_right = products_right.toSigned
          products_center = wedge_inner[product_left.basis][product_right.basis]
        if products_center.len == 0: continue

        # Construct transitional product mappings.
        let
          product_center = products_center.toSigned
          is_negated = (
            c_dual.is_negated xor
            c_complement.is_negated xor
            product_left.is_negated xor
            product_center.is_negated xor
            product_right.is_negated
          )
        result[m][n].add BasisSigned(basis: product_center.basis, is_negated: is_negated)


func constructProductInteriorDirect(
  duals: Spatial[Chiral[Cayley1D]];
  wedges: Spatial[Cayley2D];
  space_dual, space_wedge: Spatiality;
  chirality: Chirality
): Cayley2D {.compileTime.} =
  ## Construct Cayley table for specific interior product directly, as reference for its route.
  let
    dual = case space_dual
      of Spatiality.Base:
        case chirality
        of Chirality.Left: duals.base.left
        of Chirality.Right: duals.base.right
      of Spatiality.Anti:
        case chirality
        of Chirality.Left: duals.anti.left
        of Chirality.Right: duals.anti.right
    wedge = case space_wedge
      of Spatiality.Base: wedges.base
      of Spatiality.Anti: wedges.anti

  # Multiply other operand by dual of one operand.
  for m in Basis:
    for n in Basis:
      # Skip if necessary dual is degenerate.
      let is_degenerate = case chirality
        of Chirality.Left: dual[m].len == 0
        of Chirality.Right: dual[n].len == 0
      if is_degenerate: continue

      # Retrieve product reduction.
      let
        dual_signed = case chirality
          of Chirality.Left: dual[m].toSigned
          of Chirality.Right: dual[n].toSigned
        product = case chirality
          of Chirality.Left: wedge[dual_signed.basis][n]
          of Chirality.Right: wedge[m][dual_signed.basis]

      # Construct interior product mappings.
      for term in product:
        result[m][n].add BasisSigned(
          basis: term.basis,
          is_negated: dual_signed.is_negated xor term.is_negated,
        )


func constructProductInteriorDirect(
  wedges_trans: array[Order, Cayley2D], spatiality: Spatiality, as_inner = false
): Cayley2D {.compileTime.} =
  ## Construct interior or inner product from transwedge directly, as reference for its route.
  ##   I.e. 𝐚 ∨ 𝐛★ = 𝐛 ⩓ₖ 𝐚 where k = gr 𝐛, or 𝐚 ∙ 𝐛 = 𝐚 ⩓ₖ 𝐛 where k = gr 𝐚 = gr 𝐛.
  ##   Space must agree with transwedges, by antigrade for ⩔ₖ.
  for k in Order:
    for m in Basis:

      # Reduce transwedge to interior.
      let order_m = case spatiality
        of Spatiality.Base: Order(m.grade)
        of Spatiality.Anti: Order(m.gradeAnti)
      if order_m != k: continue

      # Keep cells of equal grades for inner product, else swap operands for interior one.
      for n in Basis:
        if as_inner and m.grade == n.grade:
          result[m][n].add(wedges_trans[k][m][n])
        elif not as_inner:
          result[n][m].add(wedges_trans[k][m][n])


func constructProductsInteriorDirect(
  space_dual, space_wedge: Spatiality
): Chiral[Cayley2D] {.compileTime.} =
  ## Construct left and right interior product by direct constructor, one call each.
  Chiral[Cayley2D](
    left: constructProductInteriorDirect(
      CAYLEYS_DUAL, CAYLEYS_WEDGE, space_dual, space_wedge, Chirality.Left
    ),
    right: constructProductInteriorDirect(
      CAYLEYS_DUAL, CAYLEYS_WEDGE, space_dual, space_wedge, Chirality.Right
    ),
  )


func constructReverseDirect(spatiality: Spatiality): Cayley1D {.compileTime.} =
  ## Construct Cayley table for (anti)reverse directly, as reference for its route.
  ##   I.e. (−1)^(k(k−1)/2) 𝐮 where k = gr 𝐮, or k = n − gr 𝐮 for antireverse.
  for b in Basis:
    let
      grade = case spatiality
        of Spatiality.Base: int(b.grade)
        of Spatiality.Anti: int(b.gradeAnti)
      is_negated = ((int(grade * (grade - 1)) div 2) and 1) == 1
    result[b] = BasisSigned(basis: b, is_negated: is_negated).toBasesSigned


func constructProductExteriorByDigits(): Cayley2D {.compileTime.} =
  ## Construct wedge by joining vector factors, with one sign for each swap to order of product.
  ##   I.e. 𝐞ᵢ ∧ 𝐞ⱼ = −𝐞ⱼ ∧ 𝐞ᵢ, so 𝐞ᵢ ∧ 𝐞ᵢ = 0.
  for m in Basis:
    for n in Basis:
      # Skip product where factor repeats.
      let digits = $m.toDigits & $n.toDigits
      var is_degenerate = false
      for i, d in digits:
        if digits.find(d) != i: is_degenerate = true
      if is_degenerate: continue

      # Count swaps that sort joined factors into order of product basis.
      let
        product = BasisDigits(digits).toBasis
        digits_product = $product.toDigits
      var swaps = 0
      for i in 0..<digits.len:
        for j in i + 1 ..< digits.len:
          if digits_product.find(digits[i]) > digits_product.find(digits[j]): inc swaps
      result[m][n] = BasisSigned(basis: product, is_negated: (swaps and 1) == 1).toBasesSigned


func constructComplementByWedge(chirality: Chirality): Cayley1D {.compileTime.} =
  ## Construct complement as basis whose wedge with operand gives 𝟙, i.e. 𝐮̲ ∧ 𝐮 = 𝟙 = 𝐮 ∧ 𝐮̄.
  for b in Basis:
    for c in Basis:
      let product = case chirality
        of Chirality.Left: CAYLEYS_WEDGE.base[c][b]
        of Chirality.Right: CAYLEYS_WEDGE.base[b][c]
      if product.len == 1 and product[0].basis == Basis.scalarAnti:
        result[b].add BasisSigned(basis: c, is_negated: product[0].is_negated)


func constructComplementLeftBySign(): Cayley1D {.compileTime.} =
  ## Construct left complement as right complement signed by grade, i.e. (−1)^(k(n−k)) 𝐮̄.
  for b in Basis:
    let is_negated = (int(b.grade) * int(b.gradeAnti) and 1) == 1
    for term in CAYLEYS_COMPLEMENT.right[b]:
      result[b].add BasisSigned(basis: term.basis, is_negated: term.is_negated xor is_negated)


func constructExomorphismMetricByWedge(): Cayley1D {.compileTime.} =
  ## Construct 𝐆 as wedge of 𝖌 on each vector factor, i.e. 𝐆(𝐚 ∧ 𝐛) = 𝐆𝐚 ∧ 𝐆𝐛.
  for b in Basis:
    var terms = CAYLEY_METRIC[Basis.scalar]
    for d in b.toDigits:
      terms = CAYLEYS_WEDGE.base.multiplyTerms(terms, CAYLEY_METRIC[BasisDigits($d).toBasis])
    result[b] = terms


func constructDualsByComplement(exomorphism: Cayley1D): Chiral[Cayley1D] {.compileTime.} =
  ## Construct left and right dual as complement of image of metric, i.e. 𝐮★ = ⟨𝐆𝐮⟩̄.
  for b in Basis:
    result.left[b] = CAYLEYS_COMPLEMENT.left.mapTerms(exomorphism[b])
    result.right[b] = CAYLEYS_COMPLEMENT.right.mapTerms(exomorphism[b])


func constructPartsByFactors(): Partial[Formal[Cayley1D]] {.compileTime.} =
  ## Construct each part as identity on bases whose projective vectors match it.
  ##   I.e. 𝐮 = 𝐮● + 𝐮○ + 𝐮■ + 𝐮□, where 𝐞ᵒ is in 𝐮○ and 𝐮□, and 𝐞∞ is in 𝐮■ and 𝐮□.
  let digit_origin = ($Basis.origin.toDigits)[0]
  for b in Basis:
    let
      digits = $b.toDigits
      is_weight = digits.find(digit_origin) >= 0
      cell = b.toSigned.toBasesSigned
    when IS_RIGID:
      if is_weight: result.weight.round[b] = cell
      else: result.bulk.round[b] = cell
    else:
      let is_flat = digits.find(($Basis.infinity.toDigits)[0]) >= 0
      if is_weight and is_flat: result.weight.flat[b] = cell
      elif is_weight: result.weight.round[b] = cell
      elif is_flat: result.bulk.flat[b] = cell
      else: result.bulk.round[b] = cell


func countCellsDifferingTranswedges(spatiality: Spatiality): int {.compileTime.} =
  ## Count cells whose net terms differ between each order of library and direct sum.
  ##   Compares order by order, since Nim 2.4.0 at 6D stops on constant of one family alone.
  let dual = case spatiality
    of Spatiality.Base: CAYLEYS_DUAL.base.right
    of Spatiality.Anti: CAYLEYS_DUAL.anti.right
  for order in Order:
    let reference = constructProductTransitionalDirect(
      order,
      CAYLEYS_COMPLEMENT.left,
      dual,
      CAYLEYS_WEDGE,
      Chirality.Right,
      spatiality,
    )
    result += (case spatiality
      of Spatiality.Base: countCellsDiffering(reference, CAYLEYS_WEDGES_TRANS.base[order])
      of Spatiality.Anti: countCellsDiffering(reference, CAYLEYS_WEDGES_TRANS.anti[order])
    )


func countCellsDifferingTranswedgesConjugate(): int {.compileTime.} =
  ## Count cells whose net terms differ between each order of ⩔ₖ and conjugate of that ⩓ₖ.
  ##   Compares order by order, since Nim 2.4.0 at 6D stops on constant of one family alone.
  for order in Order:
    result += countCellsDiffering(
      CAYLEYS_WEDGES_TRANS.base[order].constructConjugate,
      CAYLEYS_WEDGES_TRANS.anti[order],
    )


func constructProductInteriorByDual(
  cayley: Cayley2D, duals: Chiral[Cayley1D]
): Chiral[Cayley2D] {.compileTime.} =
  ## Construct interior product as product with dual of left or right operand, e.g. 𝐚 ∨ 𝐛★.
  for m in Basis:
    for n in Basis:
      result.left[m][n] = cayley.multiplyTerms(duals.left[m], n.toSigned.toBasesSigned)
      result.right[m][n] = cayley.multiplyTerms(m.toSigned.toBasesSigned, duals.right[n])


func constructDotByMetric(exomorphism: Cayley1D, unit: Basis): Cayley2D {.compileTime.} =
  ## Construct dot as bilinear form of metric, i.e. 𝐚ᵀ𝐆𝐛, or (𝐚ᵀ𝔾𝐛)𝟙 for antidot.
  for n in Basis:
    for term in exomorphism[n]:
      result[term.basis][n].add BasisSigned(basis: unit, is_negated: term.is_negated)


func constructProductGeometricBySum(
  spatiality: Spatiality, as_direct = false
): Cayley2DSum {.compileTime.} =
  ## Construct (anti)product as signed sum of transwedge orders, i.e. Σ (−1)^(k(k−1)/2) 𝐚 ⩓ₖ 𝐛.
  ##   Reads orders of library, or direct sums where `as_direct`.
  let dual = case spatiality
    of Spatiality.Base: CAYLEYS_DUAL.base.right
    of Spatiality.Anti: CAYLEYS_DUAL.anti.right
  for order in Order:
    let
      k = int(order)
      is_negated = (k * (k - 1) div 2 and 1) == 1
      cayley =
        if as_direct:
          constructProductTransitionalDirect(
            order,
            CAYLEYS_COMPLEMENT.left,
            dual,
            CAYLEYS_WEDGE,
            Chirality.Right,
            spatiality,
          )
        else:
          case spatiality
          of Spatiality.Base: CAYLEYS_WEDGES_TRANS.base[order]
          of Spatiality.Anti: CAYLEYS_WEDGES_TRANS.anti[order]
    for m in Basis:
      for n in Basis:
        for term in cayley[m][n]:
          result[m][n].add BasisSigned(
            basis: term.basis,
            is_negated: term.is_negated xor is_negated,
          )


func constructNormsSquaredByPart(): Partial[Formal[Cayley2D]] {.compileTime.} =
  ## Construct each squared norm as its part times itself, i.e. ‖𝐮‖●² = 𝐮●ᵀ𝐮●.
  ##   Bulk norms land on 𝟏, weight norms on 𝟙.
  func constructNormSquared(part: Cayley1D, unit: Basis): Cayley2D {.compileTime.} =
    ## Construct squared norm of one part, over each pair of operands it maps onto one basis.
    var preimages: array[Basis, seq[BasisSigned]]
    for operand in Basis:
      for term in part[operand]:
        preimages[term.basis].add BasisSigned(basis: operand, is_negated: term.is_negated)

    # Multiply each pair of operands landing on one basis.
    for terms in preimages:
      for m in terms:
        for n in terms:
          result[m.basis][n.basis].add BasisSigned(
            basis: unit,
            is_negated: m.is_negated xor n.is_negated,
          )

  # Square each part of each form, bulk onto 𝟏 and weight onto 𝟙.
  when IS_RIGID:
    Partial[Formal[Cayley2D]](
      bulk: Formal[Cayley2D](round: constructNormSquared(CAYLEYS_PARTS.bulk.round, Basis.scalar)),
      weight: Formal[Cayley2D](
        round: constructNormSquared(CAYLEYS_PARTS.weight.round, Basis.scalarAnti),
      ),
    )
  else:
    Partial[Formal[Cayley2D]](
      bulk: Formal[Cayley2D](
        round: constructNormSquared(CAYLEYS_PARTS.bulk.round, Basis.scalar),
        flat: constructNormSquared(CAYLEYS_PARTS.bulk.flat, Basis.scalar),
      ),
      weight: Formal[Cayley2D](
        round: constructNormSquared(CAYLEYS_PARTS.weight.round, Basis.scalarAnti),
        flat: constructNormSquared(CAYLEYS_PARTS.weight.flat, Basis.scalarAnti),
      ),
    )


func constructReverseByWedge(): Cayley1D {.compileTime.} =
  ## Construct reverse as wedge of vector factors in reverse order, i.e. 𝐞ₖ ∧ ⋯ ∧ 𝐞₁.
  for b in Basis:
    let digits = $b.toDigits
    var terms = Basis.scalar.toSigned.toBasesSigned
    for i in countdown(digits.high, 0):
      let factor = BasisDigits($digits[i]).toBasis.toSigned.toBasesSigned
      terms = CAYLEYS_WEDGE.base.multiplyTerms(terms, factor)
    result[b] = terms



suite "Internal: Cayley routes":
  #  Hold each route of library map into each Cayley table, one test for each route.
  #    Direct constructor builds table by its own rule, as reference for library's route.
  #    Compare by net terms of each cell, i.e. same bases with signs summed, zero sums dropped.
  #      Two routes can hold terms in other order, or pairs of terms that cancel.
  #      Reference cell holds `TERMS_CELL` terms, as library's does; more stops build at `add`.
  #        Reference sum of orders holds pairs beyond it, so its cells are `seq`.
  #      Conjugate ⩔ₖ holds terms of direct sum in other order, in some cells of CGA.
  #    Compare in compile-time functions, as count of differing cells.
  #      Nim 2.4.0 at 6D stops on constant of one transwedge family alone.
  #    Route that holds in one algebra alone skips in other, as map colours it.
  test "Wedge equals vector factors joined, with one sign for each swap":
    const differing = countCellsDiffering(constructProductExteriorByDigits(), CAYLEYS_WEDGE.base)
    check differing == 0  # 2.1, 2.4


  test "Left complement equals basis whose wedge on left gives 𝟙":
    const differing = countCellsDiffering(
      constructComplementByWedge(Chirality.Left),
      CAYLEYS_COMPLEMENT.left,
    )
    check differing == 0  # 2.20


  test "Right complement equals basis whose wedge on right gives 𝟙":
    const differing = countCellsDiffering(
      constructComplementByWedge(Chirality.Right),
      CAYLEYS_COMPLEMENT.right,
    )
    check differing == 0  # 2.19


  test "Left complement equals right complement signed by grade":
    const differing = countCellsDiffering(constructComplementLeftBySign(), CAYLEYS_COMPLEMENT.left)
    check differing == 0  # 2.21


  test "Antiwedge equals conjugate of wedge":
    const differing = countCellsDiffering(CAYLEYS_WEDGE.base.constructConjugate, CAYLEYS_WEDGE.anti)
    check differing == 0  # 2.25


  test "Antiwedge equals direct exterior constructor":
    const differing = countCellsDiffering(
      constructProductExteriorDirect(CAYLEYS_COMPLEMENT, Spatiality.Anti),
      CAYLEYS_WEDGE.anti,
    )
    check differing == 0  # 𝐚 ∨ 𝐛 = ⟨𝐚̄ ∧ 𝐛̄⟩̲, by complements of each pair of factors


  test "𝐆 equals wedge of metric on each vector factor":
    const differing = countCellsDiffering(
      constructExomorphismMetricByWedge(),
      CAYLEYS_EXOMORPHISM_METRIC.base,
    )
    check differing == 0  # 𝐆(𝐚 ∧ 𝐛) = 𝐆𝐚 ∧ 𝐆𝐛


  test "𝔾 equals conjugate of 𝐆":
    const differing = countCellsDiffering(
      CAYLEYS_EXOMORPHISM_METRIC.base.constructConjugate,
      CAYLEYS_EXOMORPHISM_METRIC.anti,
    )
    check differing == 0  # figure 2.16


  test "Bulk duals equal complement of 𝐆𝐮":
    const differing = countCellsDiffering(
      constructDualsByComplement(CAYLEYS_EXOMORPHISM_METRIC.base),
      CAYLEYS_DUAL.base,
    )
    check differing == 0  # figure 2.16


  test "Bulk duals equal direct dual constructor":
    const differing = countCellsDiffering(constructDualsDirect(Spatiality.Base), CAYLEYS_DUAL.base)
    check differing == 0  # 𝐮★ = ⟨𝐆𝐮⟩̄, one call for each side


  test "Weight duals equal complement of 𝔾𝐮":
    const differing = countCellsDiffering(
      constructDualsByComplement(CAYLEYS_EXOMORPHISM_METRIC.anti),
      CAYLEYS_DUAL.anti,
    )
    check differing == 0  # figure 2.16


  test "Weight duals equal direct dual constructor":
    const differing = countCellsDiffering(constructDualsDirect(Spatiality.Anti), CAYLEYS_DUAL.anti)
    check differing == 0  # 𝐮☆ = ⟨𝔾𝐮⟩̄, one call for each side


  test "Parts equal identity, split by projective vectors":
    const differing = countCellsDiffering(constructPartsByFactors(), CAYLEYS_PARTS)
    check differing == 0  # 𝐮 = 𝐮● + 𝐮○ + 𝐮■ + 𝐮□


  test "Parts equal 𝐆 and 𝔾 in RGA":
    when IS_CONFORMAL: skip()  # CGA 𝐆 exchanges 𝐞ᵒ and 𝐞∞, so 𝐆𝐮 is not 𝐮●.
    else:
      const
        differing_bulk = countCellsDiffering(
          CAYLEYS_EXOMORPHISM_METRIC.base,
          CAYLEYS_PARTS.bulk.round,
        )
        differing_weight = countCellsDiffering(
          CAYLEYS_EXOMORPHISM_METRIC.anti,
          CAYLEYS_PARTS.weight.round,
        )
      check differing_bulk == 0  # 𝐮● = 𝐆𝐮
      check differing_weight == 0  # 𝐮○ = 𝔾𝐮


  test "Transwedge equals sum over bases of each order":
    const differing = countCellsDifferingTranswedges(Spatiality.Base)
    check differing == 0  # 𝐚 ⩓ₖ 𝐛 = Σ (𝐜̲ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜★) where gr 𝐜 = k


  test "Transwedge of order zero equals wedge":
    const differing = countCellsDiffering(CAYLEYS_WEDGES_TRANS.base[Order(0)], CAYLEYS_WEDGE.base)
    check differing == 0  # 𝐚 ⩓₀ 𝐛 = 𝐚 ∧ 𝐛


  test "Antitranswedge equals conjugate of transwedge, order by order":
    const differing = countCellsDifferingTranswedgesConjugate()
    check differing == 0  # 𝐚 ⩔ₖ 𝐛 = ⟨𝐚̄ ⩓ₖ 𝐛̄⟩̲


  test "Antitranswedge equals direct sum, order by order":
    const differing = countCellsDifferingTranswedges(Spatiality.Anti)
    check differing == 0  # 𝐚 ⩔ₖ 𝐛 = Σ (𝐜̲ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜☆) where n − gr 𝐜 = k


  test "Bulk expansion equals wedge with bulk dual of one operand":
    const differing = countCellsDiffering(
      constructProductInteriorByDual(CAYLEYS_WEDGE.base, CAYLEYS_DUAL.base),
      CAYLEYS_INTERIOR.base.bulk,
    )
    check differing == 0  # 𝐚 ∧ 𝐛★, and 𝐚★ ∧ 𝐛 by left dual


  test "Weight expansion equals wedge with weight dual of one operand":
    const differing = countCellsDiffering(
      constructProductInteriorByDual(CAYLEYS_WEDGE.base, CAYLEYS_DUAL.anti),
      CAYLEYS_INTERIOR.base.weight,
    )
    check differing == 0  # 𝐚 ∧ 𝐛☆, and 𝐚☆ ∧ 𝐛 by left dual


  test "Bulk contraction equals antiwedge with bulk dual of one operand":
    const differing = countCellsDiffering(
      constructProductInteriorByDual(CAYLEYS_WEDGE.anti, CAYLEYS_DUAL.base),
      CAYLEYS_INTERIOR.anti.bulk,
    )
    check differing == 0  # 𝐚 ∨ 𝐛★, and 𝐚★ ∨ 𝐛 by left dual


  test "Weight contraction equals antiwedge with weight dual of one operand":
    const differing = countCellsDiffering(
      constructProductInteriorByDual(CAYLEYS_WEDGE.anti, CAYLEYS_DUAL.anti),
      CAYLEYS_INTERIOR.anti.weight,
    )
    check differing == 0  # 𝐚 ∨ 𝐛☆, and 𝐚☆ ∨ 𝐛 by left dual


  test "Bulk expansion equals direct interior constructor":
    const differing = countCellsDiffering(
      constructProductsInteriorDirect(Spatiality.Base, Spatiality.Base),
      CAYLEYS_INTERIOR.base.bulk,
    )
    check differing == 0  # 𝐚 ∧ 𝐛★, one call for each side


  test "Weight expansion equals direct interior constructor":
    const differing = countCellsDiffering(
      constructProductsInteriorDirect(Spatiality.Anti, Spatiality.Base),
      CAYLEYS_INTERIOR.base.weight,
    )
    check differing == 0  # 𝐚 ∧ 𝐛☆, one call for each side


  test "Bulk contraction equals direct interior constructor":
    const differing = countCellsDiffering(
      constructProductsInteriorDirect(Spatiality.Base, Spatiality.Anti),
      CAYLEYS_INTERIOR.anti.bulk,
    )
    check differing == 0  # 𝐚 ∨ 𝐛★, one call for each side


  test "Weight contraction equals direct interior constructor":
    const differing = countCellsDiffering(
      constructProductsInteriorDirect(Spatiality.Anti, Spatiality.Anti),
      CAYLEYS_INTERIOR.anti.weight,
    )
    check differing == 0  # 𝐚 ∨ 𝐛☆, one call for each side


  test "Bulk contraction equals transwedge with operands swapped":
    const differing = countCellsDiffering(
      constructProductInteriorDirect(CAYLEYS_WEDGES_TRANS.base, Spatiality.Base),
      CAYLEYS_INTERIOR.anti.bulk.right,
    )
    check differing == 0  # 𝐚 ∨ 𝐛★ = 𝐛 ⩓ₖ 𝐚 where k = gr 𝐛


  test "Weight expansion equals antitranswedge with operands swapped":
    const differing = countCellsDiffering(
      constructProductInteriorDirect(CAYLEYS_WEDGES_TRANS.anti, Spatiality.Anti),
      CAYLEYS_INTERIOR.base.weight.right,
    )
    check differing == 0  # 𝐚 ∧ 𝐛☆ = 𝐛 ⩔ₖ 𝐚 where k = n − gr 𝐛


  test "Dot equals transwedge at equal grades":
    const differing = countCellsDiffering(
      constructProductInteriorDirect(CAYLEYS_WEDGES_TRANS.base, Spatiality.Base, as_inner = true),
      CAYLEYS_DOT.base,
    )
    check differing == 0  # 𝐚 ∙ 𝐛 = 𝐚 ⩓ₖ 𝐛 where k = gr 𝐚 = gr 𝐛


  test "Dot equals 𝐚ᵀ𝐆𝐛":
    const differing = countCellsDiffering(
      constructDotByMetric(CAYLEYS_EXOMORPHISM_METRIC.base, Basis.scalar),
      CAYLEYS_DOT.base,
    )
    check differing == 0  # figure 2.16


  test "Dot equals bulk contraction at equal grades":
    const differing = countCellsDiffering(
      constructInner(CAYLEYS_INTERIOR.anti.bulk.right),
      CAYLEYS_DOT.base,
    )
    check differing == 0  # 2.119


  test "Antidot equals conjugate of dot":
    const differing = countCellsDiffering(CAYLEYS_DOT.base.constructConjugate, CAYLEYS_DOT.anti)
    check differing == 0  # figure 2.16


  test "Antidot equals (𝐚ᵀ𝔾𝐛)𝟙":
    const differing = countCellsDiffering(
      constructDotByMetric(CAYLEYS_EXOMORPHISM_METRIC.anti, Basis.scalarAnti),
      CAYLEYS_DOT.anti,
    )
    check differing == 0  # 𝐚 ∘ 𝐛 = (𝐚ᵀ𝔾𝐛)𝟙, as doc of ∘ gives it


  test "Antidot equals weight expansion at equal grades":
    const differing = countCellsDiffering(
      constructInner(CAYLEYS_INTERIOR.base.weight.right),
      CAYLEYS_DOT.anti,
    )
    check differing == 0  # 𝐚 ∘ 𝐛 = 𝐚 ∧ 𝐛☆ where gr 𝐚 = gr 𝐛


  test "Antidot equals antitranswedge at equal grades":
    const differing = countCellsDiffering(
      constructProductInteriorDirect(CAYLEYS_WEDGES_TRANS.anti, Spatiality.Anti, as_inner = true),
      CAYLEYS_DOT.anti,
    )
    check differing == 0  # 𝐚 ∘ 𝐛 = 𝐚 ⩔ₖ 𝐛 where k = n − gr 𝐚 = n − gr 𝐛


  test "Geometric product equals signed sum of transwedge orders":
    const differing = countCellsDiffering(
      constructProductGeometricBySum(Spatiality.Base),
      CAYLEYS_WEDGE_DOT.base,
    )
    check differing == 0  # 𝐚 ⟑ 𝐛 = Σ (−1)^(k(k−1)/2) 𝐚 ⩓ₖ 𝐛


  test "Geometric antiproduct equals signed sum of antitranswedge orders":
    const differing = countCellsDiffering(
      constructProductGeometricBySum(Spatiality.Anti),
      CAYLEYS_WEDGE_DOT.anti,
    )
    check differing == 0  # 𝐚 ⟇ 𝐛 = Σ (−1)^(k(k−1)/2) 𝐚 ⩔ₖ 𝐛


  test "Geometric antiproduct equals conjugate of geometric product":
    const differing = countCellsDiffering(
      CAYLEYS_WEDGE_DOT.base.constructConjugate,
      CAYLEYS_WEDGE_DOT.anti,
    )
    check differing == 0  # figure 2.16


  test "Geometric antiproduct equals signed sum of direct antitranswedge":
    const differing = countCellsDiffering(
      constructProductGeometricBySum(Spatiality.Anti, as_direct = true),
      CAYLEYS_WEDGE_DOT.anti,
    )
    check differing == 0  # 𝐚 ⟇ 𝐛 = Σ (−1)^(k(k−1)/2) 𝐚 ⩔ₖ 𝐛, with ⩔ₖ by direct sum


  test "Squared norms equal each part times itself":
    const differing = countCellsDiffering(constructNormsSquaredByPart(), CAYLEYS_NORM_SQUARED)
    check differing == 0  # ‖𝐮‖●² = 𝐮●ᵀ𝐮●, as for ○, ■ and □


  test "Squared norms equal dot and antidot of operand with itself in RGA":
    when IS_CONFORMAL: skip()  # CGA dot pairs 𝐞ᵒ with 𝐞∞, so it holds cells off diagonal.
    else:
      const
        differing_bulk = countCellsDiffering(CAYLEYS_DOT.base, CAYLEYS_NORM_SQUARED.bulk.round)
        differing_weight = countCellsDiffering(CAYLEYS_DOT.anti, CAYLEYS_NORM_SQUARED.weight.round)
      check differing_bulk == 0  # figure 2.16, ‖𝐮‖●² = 𝐮 ∙ 𝐮
      check differing_weight == 0  # figure 2.16, ‖𝐮‖○² = 𝐮 ∘ 𝐮


  test "Squared radius norm equals antidot in CGA":
    when IS_RIGID: skip()  # RGA holds no round object, so no radius norm.
    else:
      const differing = countCellsDiffering(CAYLEYS_DOT.anti, CAYLEYS_NORM_SQUARED_RADIUS)
      check differing == 0  # ‖𝐮‖⊘² = 𝐮 ∘ 𝐮


  test "Squared radius norm equals antidot filtered to antiscalar in CGA":
    when IS_RIGID: skip()  # RGA holds no round object, so no radius norm.
    else:
      const differing = block:
        var cayley = CAYLEYS_DOT.anti
        cayley.filterGrades(products = @[Grade.high])
        countCellsDiffering(cayley, CAYLEYS_NORM_SQUARED_RADIUS)
      check differing == 0  # ‖𝐮‖⊘² = 𝐮 ∘ 𝐮, kept where it lands on 𝟙


  test "Reverse equals vector factors wedged in reverse order":
    const differing = countCellsDiffering(constructReverseByWedge(), CAYLEYS_REVERSE.base)
    check differing == 0  # figure 2.16, 𝐮˜ = (−1)^(k(k−1)/2) 𝐮 where k = gr 𝐮


  test "Antireverse equals conjugate of reverse":
    const differing = countCellsDiffering(
      CAYLEYS_REVERSE.base.constructConjugate,
      CAYLEYS_REVERSE.anti,
    )
    check differing == 0  # figure 2.16


  test "Antireverse equals sign by antigrade":
    const differing = countCellsDiffering(
      constructReverseDirect(Spatiality.Anti),
      CAYLEYS_REVERSE.anti,
    )
    check differing == 0  # 𝐮̰ = (−1)^(k(k−1)/2) 𝐮 where k = n − gr 𝐮


  test "Attitude equals antiwedge with horizon":
    const differing = countCellsDiffering(
      constructMapByConstant(CAYLEYS_WEDGE.anti, Basis.horizon),
      CAYLEY_ATTITUDE,
    )
    check differing == 0  # 2.73


  test "Attitude equals filtered and sliced antiwedge":
    const differing = block:
      var cayley = CAYLEYS_WEDGE.anti
      cayley.filterBases(operands_n = @[Basis.horizon.basis])
      if Basis.horizon.is_negated: cayley.negate()
      countCellsDiffering(cayley.slice(Basis.horizon.basis, Chirality.Right), CAYLEY_ATTITUDE)
    check differing == 0  # 𝐮⊖ = 𝐮 ∨ 𝐞̄ᵒ, by filter, negate and slice


  test "Carrier equals wedge with 𝐞∞ in CGA":
    when IS_RIGID: skip()  # RGA holds no 𝐞∞, so no carrier.
    else:
      const differing = countCellsDiffering(
        constructMapByConstant(CAYLEYS_WEDGE.base, Basis.infinity.toSigned),
        CAYLEY_CARRIER,
      )
      check differing == 0  # 𝐮⊟ = 𝐮 ∧ 𝐞∞



suite "Chapter 2":
```

## Replace `pga/cayleys.nim` from `d0e6c285c7433a7a`

```nim
## Define and construct Cayley tables for any PGA.
##
## Cayleys exposed to importer so they can inspect algebra's definition.
##
## Derive tables from two inputs, as Lengyel does: metric 𝖌 on vectors, orientation of 𝟙.
##   Exterior product and reverse follow from basis alone.
##   Left and right complements solve 𝐮̲ ∧ 𝐮 = 𝟙 = 𝐮 ∧ 𝐮̄.
##   Projective vectors, origin and CGA infinity, are named.
##   Three rules derive other tables:
##     `constructAnti` conjugates table by complements, giving anti-variants
##       (antiwedge, 𝔾, antireverse, antidot, antitranswedge).
##     `applyConstant` and `applyMap` fix or map one operand of product
##       (attitude, carrier, duals, interior products).
##       Each dual composes two maps: complement after 𝐆 or 𝔾.
##     `constructProductsTransitional` sums wedge chains over one grade (transwedge orders).
##       I.e. 𝐦 ⩓ₖ 𝐧 = Σ (𝐜̲ ∨ 𝐦) ∧ (𝐧 ∨ 𝐜★) where gr 𝐜 = k.
##       ⩔ₖ conjugates each order of ⩓ₖ by complements, i.e. 𝐦 ⩔ₖ 𝐧 = 𝐮̲ where 𝐮 = 𝐦̄ ⩓ₖ 𝐧̄.
##       `constructProductGeometric` sums orders with sign, i.e. 𝐦 ⟑ 𝐧 = Σ (-1)^(k(k-1)/2) 𝐦 ⩓ₖ 𝐧.
##   Dot reads transwedge at equal grades, i.e. 𝐦 ∙ 𝐧 = 𝐦 ⩓ₖ 𝐧 where k = gr 𝐦 = gr 𝐧.
##   Parts split by presence of origin and, in CGA, of infinity.
##   Tables and constructors come in groups, in order of derivation: bases with exterior product,
##     metric, parts, transitional products, interior products with dot, geometric products,
##     norms, properties with reverse.
##   Cost, expected from loop bounds: one transwedge family, N³ at compile time; its conjugate
##     adds N² for each order. Maps and filters walk N² cells.
##     Conjugate holds terms of direct ⩔ₖ, in other order in some cells of CGA; suite holds net
##       terms of each cell equal.
##

{.experimental: "codeReordering".}
{.experimental: "strictFuncs".}

import std/[bitops, strformat]

import ./algebra {.all.}



#[ Type Definitions ]#

const TERMS_CELL = when IS_CONFORMAL: 2 else: 1
  ## Define most terms cell of Cayley table holds.
  ##   Metric pairs no vectors but 𝐞ₙ₋₁ and 𝐞ₙ.
  ##   Product of two bases thus has two terms at most under conformal metric, one under rigid.

type  #  Define type definitions dependent on `Basis` needed for macros.
  BasisSigned* = object  ## Define signed representation of basis.
    basis*: Basis  ## TODO: Document.
    is_negated*: bool = false  ## TODO: Document.
  BasesSigned* = object  ## Define cell of Cayley table, held in place with count of its terms.
    ##   Slots past count hold default term, so equality of objects is equality of cells.
    ##     `add` fills next slot, and `delete` resets slot it frees.
    ##   Fields keep cell plain to read.
    ##     Packed form is expected to build in less time and memory (unmeasured at pin).
    ##       I.e. each term in 16 bits of one `uint64`, coded 2 × basis + sign + 1.
    ##         Zero marks empty slot.
    ##       Compile-time evaluator holds integer as one node and this form as several.
    terms: array[TERMS_CELL, BasisSigned]
    count: range[0..TERMS_CELL]
  Cayley1D* =  ## Define data structure for constructing unary algebra operations (map).
    array[Basis, BasesSigned]
  Cayley2D* =  ## Define data structure for constructing binary algebra operations.
    array[Basis, array[Basis, BasesSigned]]

type  #  Define type definitions for algebraic distinctions.
  Chirality {.pure.} = enum Left, Right  ## Define distinction between PGA operation orientations.
  Partiality {.pure.} = enum Bulk, Weight  ## Define distinction between PGA's disjoint parts.
  Spatiality {.pure, used.} = enum Base, Anti  # Used in `tests/suites.nim`.
    ## Define distinction between PGA's spatial duality.

type  #  Define type defintions for containers of algebraic distinctions.
  Chiral*[T] = object  ## TODO: Document.
    left*, right*: T  ## TODO: Document.
  Formal*[T] = object  ## TODO: Document.
    when IS_RIGID:
      round*: T  ## TODO: Document.
    else:
      flat*, round*: T  ## TODO: Document.
  Partial*[T] = object  ## TODO: Document.
    bulk*, weight*: T  ## TODO: Document.
  Spatial*[T] = object  ## TODO: Document.
    base*, anti*: T  ## TODO: Document.

type Order = distinct range[0..DIMENSIONS]  ## Define type definition for transwedge order.


#func `<=`(a, b: Order): bool {.borrow.}
func `==`(a, b: Order): bool {.borrow, compileTime.}


iterator items(t: typedesc[Order]): Order =
  ## TODO: Document.
  for i in 0..DIMENSIONS: yield Order(i)



#[ Cell Operations ]#

func len*(cell: BasesSigned): int = cell.count
  ## Count terms of cell.


func `[]`*(cell: BasesSigned, i: Natural): BasisSigned =
  ## Get term of cell by position.
  assert i < cell.count, &"Attempt to read term `{i}` of cell of length `{cell.count}`."
  cell.terms[i]


iterator items*(cell: BasesSigned): BasisSigned =
  ## Yield each term of cell, in order.
  for i in 0..<cell.count: yield cell.terms[i]


func `$`*(cell: BasesSigned): string = $(@(cell.terms.toOpenArray(0, cell.count - 1)))
  ## Convert cell to string of its terms, as `seq` of same terms reads.


func `[]`(cell: var BasesSigned, i: Natural): var BasisSigned {.compileTime.} =
  ## Get term of cell by position, to change in place.
  doAssert i < cell.count, &"Attempt to change term `{i}` of cell of length `{cell.count}`."
  cell.terms[i]


func add(cell: var BasesSigned, term: BasisSigned) {.compileTime.} =
  ## Add term to cell; cell already full stops build.
  doAssert cell.count < TERMS_CELL,
    &"Attempt to add `{term}` to full cell `{cell}`; cell holds at most `{TERMS_CELL}`."
  cell.terms[cell.count] = term
  inc cell.count


func add(cell: var BasesSigned, terms: BasesSigned) {.compileTime.} =
  ## Add each term of another cell to cell.
  for term in terms: cell.add(term)


func find(cell: BasesSigned, term: BasisSigned): int {.compileTime.} =
  ## Find position of term in cell; -1 where absent.
  for i in 0..<cell.count:
    if cell.terms[i] == term: return i
  -1


func delete(cell: var BasesSigned, i: Natural) {.compileTime.} =
  ## Delete term of cell by position, keeping order of rest.
  ##   Slot freed takes default term, so equality of objects stays equality of cells.
  doAssert i < cell.count, &"Attempt to delete term `{i}` of cell of length `{cell.count}`."
  for j in i ..< cell.count - 1: cell.terms[j] = cell.terms[j + 1]
  cell.terms[cell.count - 1] = default(BasisSigned)
  dec cell.count


func toBasesSigned(term: BasisSigned): BasesSigned {.compileTime.} =
  ## Convert signed basis to singleton cayley product cell.
  result.add(term)



#[ Cayley Definitions ]#

const  #  TODO: Document.
  CAYLEYS_COMPLEMENT* = Chiral[Cayley1D](
    left: constructComplement(Chirality.Left),
    right: constructComplement(Chirality.Right),
  )  ## TODO: Document.
  CAYLEYS_WEDGE* = block:
    let base = constructProductExterior()
    Spatial[Cayley2D](
      base: base,
      anti: base.constructAnti(CAYLEYS_COMPLEMENT),
    )

const  #  TODO: Document.
  CAYLEY_METRIC* = constructMetric()  ## TODO: Document.
  CAYLEYS_EXOMORPHISM_METRIC* = block:
    let base = constructExomorphismMetric(CAYLEY_METRIC)
    Spatial[Cayley1D](
      base: base,
      anti: base.constructAnti(CAYLEYS_COMPLEMENT),
    )
  CAYLEYS_DUAL* = Spatial[Chiral[Cayley1D]](
    base: Chiral[Cayley1D](
      left: CAYLEYS_COMPLEMENT.left.applyMap(CAYLEYS_EXOMORPHISM_METRIC.base),
      right: CAYLEYS_COMPLEMENT.right.applyMap(CAYLEYS_EXOMORPHISM_METRIC.base),
    ),
    anti: Chiral[Cayley1D](
      left: CAYLEYS_COMPLEMENT.left.applyMap(CAYLEYS_EXOMORPHISM_METRIC.anti),
      right: CAYLEYS_COMPLEMENT.right.applyMap(CAYLEYS_EXOMORPHISM_METRIC.anti),
    ),
  )  ## TODO: Document.

const  #  TODO: Document.
  CAYLEYS_PARTS* = Partial[Formal[Cayley1D]](
    bulk: constructParts(Partiality.Bulk),
    weight: constructParts(Partiality.Weight),
  )  ## TODO: Document.

const  #  TODO: Document.
  CAYLEYS_WEDGES_TRANS* = constructProductsTransitional(
    CAYLEYS_COMPLEMENT,
    CAYLEYS_DUAL.base.right,
    CAYLEYS_WEDGE,
    Chirality.Right,
  )  ## TODO: Document.

const  #  TODO: Document.
  CAYLEYS_INTERIOR* = Spatial[Partial[Chiral[Cayley2D]]](
    base: Partial[Chiral[Cayley2D]](
      bulk: Chiral[Cayley2D](
        left: CAYLEYS_WEDGE.base.applyMap(CAYLEYS_DUAL.base.left, Chirality.Left),
        right: CAYLEYS_WEDGE.base.applyMap(CAYLEYS_DUAL.base.right, Chirality.Right),
      ),
      weight: Chiral[Cayley2D](
        left: CAYLEYS_WEDGE.base.applyMap(CAYLEYS_DUAL.anti.left, Chirality.Left),
        right: CAYLEYS_WEDGE.base.applyMap(CAYLEYS_DUAL.anti.right, Chirality.Right),
      ),
    ),
    anti: Partial[Chiral[Cayley2D]](
      bulk: Chiral[Cayley2D](
        left: CAYLEYS_WEDGE.anti.applyMap(CAYLEYS_DUAL.base.left, Chirality.Left),
        right: CAYLEYS_WEDGE.anti.applyMap(CAYLEYS_DUAL.base.right, Chirality.Right),
      ),
      weight: Chiral[Cayley2D](
        left: CAYLEYS_WEDGE.anti.applyMap(CAYLEYS_DUAL.anti.left, Chirality.Left),
        right: CAYLEYS_WEDGE.anti.applyMap(CAYLEYS_DUAL.anti.right, Chirality.Right),
      ),
    ),
  )  ## TODO: Document.
  CAYLEYS_DOT* = block:
    let base = constructDot(CAYLEYS_WEDGES_TRANS.base)
    Spatial[Cayley2D](
      base: base,
      anti: base.constructAnti(CAYLEYS_COMPLEMENT),
    )

const  #  TODO: Document.
  CAYLEYS_WEDGE_DOT* = Spatial[Cayley2D](
    base: constructProductGeometric(CAYLEYS_WEDGES_TRANS.base),
    anti: constructProductGeometric(CAYLEYS_WEDGES_TRANS.anti),
  )  ## TODO: Document.

const  #  TODO: Document.
  CAYLEYS_NORM_SQUARED* = Partial[Formal[Cayley2D]](
    bulk: constructNormsSquared(CAYLEYS_PARTS, Partiality.Bulk),
    weight: constructNormsSquared(CAYLEYS_PARTS, Partiality.Weight),
  )  ## TODO: Document.

when IS_CONFORMAL:
  const CAYLEYS_NORM_SQUARED_RADIUS* = CAYLEYS_DOT.anti

const  #  TODO: Document.
  CAYLEYS_REVERSE* = block:
    let base = constructReverse()
    Spatial[Cayley1D](
      base: base,
      anti: base.constructAnti(CAYLEYS_COMPLEMENT),
    )
  CAYLEY_ATTITUDE*: Cayley1D = block:
    var cayley = CAYLEYS_WEDGE.anti
    cayley.applyConstant(Basis.horizon, Chirality.Right)

when IS_CONFORMAL:
  const CAYLEY_CARRIER*: Cayley1D = block:
    var cayley = CAYLEYS_WEDGE.base
    cayley.applyConstant(Basis.infinity.toSigned, Chirality.Right)



#[ Operation Construction ]#

func constructComplement(chirality: Chirality): Cayley1D {.compileTime.} =
  ## Construct Cayley table for left and right complements.
  for b in Basis:
    result[b] = b.complement(chirality).toBasesSigned


func constructProductExterior(): Cayley2D {.compileTime.} =
  ## Construct Cayley table for exterior product; antiwedge conjugates it.
  for m in Basis:
    for n in Basis:
      # Retrieve product reduction if not degenerate.
      let product = multiplyExterior(m.toSigned, n.toSigned)
      if product.is_degenerate: continue

      # Construct exterior product mappings.
      result[m][n].add(product.basis)


func constructAnti(cayley: Cayley1D, complements: Chiral[Cayley1D]): Cayley1D {.compileTime.} =
  ## Construct anti version of 1D cayley table by applying right (left) complement before (after).
  complements.left.applyMap(cayley.applyMap(complements.right))


func constructAnti(cayley: Cayley2D, complements: Chiral[Cayley1D]): Cayley2D {.compileTime.} =
  ## Construct anti version of 2D cayley table by applying right (left) complement before (after).
  for m in Basis:
    let m_from = complements.right[m].toSigned

    for n in Basis:
      let n_from = complements.right[n].toSigned

      for term in cayley[m_from.basis][n_from.basis]:
        let product_to = complements.left[term.basis].toSigned
        result[m][n].add BasisSigned(
          basis: product_to.basis,
          is_negated: (
            m_from.is_negated xor
            n_from.is_negated xor
            term.is_negated xor
            product_to.is_negated
          ),
        )


func constructMetric(): Cayley1D {.compileTime.} =
  ## Construct metric 𝖌 simplified as 1D cayley table.
  let
    𝐞ₙ = Basis.vectorLast
    𝐞ₙ₋₁ = 𝐞ₙ.pred
  for b in Basis:
    if b.grade <= Grade.vector and b != 𝐞ₙ:
      result[b] = b.toSigned.toBasesSigned

  # Adjust metric to conformal structure if necessary.
  when IS_CONFORMAL:
    result[𝐞ₙ] = BasisSigned(basis: 𝐞ₙ₋₁, is_negated: true).toBasesSigned
    result[𝐞ₙ₋₁] = BasisSigned(basis: 𝐞ₙ, is_negated: true).toBasesSigned


func constructExomorphismMetric(metric: Cayley1D): Cayley1D {.compileTime.} =
  ## Construct metric exomorphism 𝐆 from metric 𝖌 simplified as 1D cayley table.
  ##   𝖌 expands to 𝐆 via 𝐆(𝐦 ∧ 𝐧) = (𝐆𝐦) ∧ (𝐆𝐧).
  ##   Likewise with `constructAnti` applied on output:
  ##     𝔾 via 𝔾𝐦 = 𝐆̲𝐦̲̅, i.e. right complement of 𝐦, left complement of result.
  ##     Equivalent to expanding as 𝔾 via 𝔾(𝐦 ∨ 𝐧) = (𝔾𝐦) ∨ (𝔾𝐧).
  result = metric

  # TODO: Describe stage's purpose.
  for operand in Basis:
    if operand.grade <= Grade.vector: continue
    var
      bases: seq[BasisSigned]
      is_degenerate = false

    # Determine if any vector component of basis is degenerate.
    for d in operand.toDigits:
      let basis = BasisDigits($d).toBasis
      if result[basis].len == 0:
        is_degenerate = true
        break
      bases.add(result[basis].toSigned)
    if is_degenerate: continue

    # Reconstruct resulting signed basis from vector components.
    var product = multiplyExterior(bases[0], bases[1])
    assert not product.is_degenerate
    if len(bases) > 2:
      for i in 2..<bases.len:
        product = multiplyExterior(product.basis, bases[i])

    result[operand] = product.basis.toBasesSigned


func constructParts(partiality: Partiality): Formal[Cayley1D] {.compileTime.} =
  ## Construct Cayley table for (round/flat) bulk/weight, by presence of projective vectors.
  ##   Origin splits bulk from weight; in CGA, infinity splits round from flat.
  ##   RGA parts equal 𝐆𝐦 and 𝔾𝐦, yet one rule serves both algebras.

  func constructPart(inclusions, exclusions: seq[Basis]): Cayley1D {.compileTime.} =
    ## Construct sub-slice of Cayley table respresenting identity map.
    for b in Basis:
      result[b] = b.toSigned.toBasesSigned
    result.filterFactors(inclusions)
    result.filterFactors(exclusions, as_exclusions = true)

  let
    inclusions = case partiality
      of Partiality.Bulk: @[]
      of Partiality.Weight: @[Basis.origin]
    exclusions = case partiality
      of Partiality.Bulk: @[Basis.origin]
      of Partiality.Weight: @[]

  when IS_RIGID:
    Formal[Cayley1D](round: constructPart(inclusions, exclusions))
  else:
    Formal[Cayley1D](
      round: constructPart(inclusions, exclusions & @[Basis.infinity]),
      flat: constructPart(inclusions & @[Basis.infinity], exclusions),
    )


func constructProductsTransitional(
  complements: Chiral[Cayley1D],
  dual: Cayley1D,
  wedges: Spatial[Cayley2D],
  chirality: Chirality,
): Spatial[array[Order, Cayley2D]] {.compileTime.} =
  ## Construct each order of transwedge, and each order of antitranswedge as its conjugate.
  ##   I.e. 𝐦 ⩔ₖ 𝐧 = conjugate of 𝐦 ⩓ₖ 𝐧 by complements, with same net terms in every cell.
  ##   One function writes both, since Nim 2.4.0 at 6D stops on constant of one family alone.
  for order in Order:
    result.base[order] = constructProductTransitional(
      order,
      complements.left,
      dual,
      wedges,
      chirality,
    )
    result.anti[order] = result.base[order].constructAnti(complements)


func constructProductTransitional(
  order: Order,
  complement: Cayley1D,
  dual: Cayley1D,
  wedges: Spatial[Cayley2D],
  chirality: Chirality,
): Cayley2D {.compileTime.} =
  ## Construct Cayley table for selected order of transwedge, i.e. 𝐦 ⩓ₖ 𝐧.
  ##   Strips by antiwedge and joins by wedge, i.e. Σ (𝐜̲ ∨ 𝐦) ∧ (𝐧 ∨ 𝐜★) where gr 𝐜 = k.
  for c in Basis:  # Note: Nesting likely required due to nature of transitive product.

    # Skip over grades of different orders.
    if Order(c.grade) != order: continue

    # Detect if dual degenerates.
    if dual[c].len == 0: continue

    # Determine sides for each operator.
    let
      c_complement = complement[c].toSigned
      c_dual = dual[c].toSigned
      operators = case chirality
        of Chirality.Left: Chiral[Basis](left: c_dual.basis, right: c_complement.basis)
        of Chirality.Right: Chiral[Basis](left: c_complement.basis, right: c_dual.basis)

    for m in Basis:

      # Reduce left side product.
      let products_left = wedges.anti[operators.left][m]
      if products_left.len == 0: continue

      for n in Basis:

        # Reduce right side product.
        let products_right = wedges.anti[n][operators.right]
        if products_right.len == 0: continue

        # Reduce product between both sides.
        let
          product_left = products_left.toSigned
          product_right = products_right.toSigned
          products_center = wedges.base[product_left.basis][product_right.basis]
        if products_center.len == 0: continue

        # Construct transitional product mappings.
        let
          product_center = products_center.toSigned
          is_negated = (
            c_dual.is_negated xor
            c_complement.is_negated xor
            product_left.is_negated xor
            product_center.is_negated xor
            product_right.is_negated
          )
        result[m][n].add BasisSigned(basis: product_center.basis, is_negated: is_negated)


func constructDot(wedges_trans: array[Order, Cayley2D]): Cayley2D {.compileTime.} =
  ## Construct Cayley table for dot from transwedge, i.e. 𝐦 ⩓ₖ 𝐧 where k = gr 𝐦 = gr 𝐧.
  for m in Basis:
    for n in Basis:
      if m.grade == n.grade: result[m][n] = wedges_trans[Order(m.grade)][m][n]


func constructProductGeometric(wedges_trans: array[Order, Cayley2D]): Cayley2D {.compileTime.} =
  ## Construct Cayley table for specific geometric product.
  for order in Order:
    let
      k = int(order)
      is_negated = (k * (k - 1) div 2 and 1) == 1
    result.merge(wedges_trans[order], as_negated = is_negated)


func constructNormsSquared(
  parts: Partial[Formal[Cayley1D]],
  partiality: Partiality,
): Formal[Cayley2D] {.compileTime.} =
  ## Construct unary 2D cayley tables for squared norms from parts.

  func constructNormSquared(part: Cayley1D, partiality: Partiality): Cayley2D {.compileTime.} =
    ## Construct unary 2D cayley table for squared norm from specific part.
    let destination = case partiality:
        of Partiality.Bulk: Basis.scalar
        of Partiality.Weight: Basis.scalarAnti
    for b in Basis:
      if part[b].len == 0: continue
      assert part[b].toSigned == b.toSigned,
        &"Provided part that is not 1-1 mapping; got `{part[b]}` for `{b}`."
      result[b][b].add(destination.toSigned)

  let parts_partial = case partiality
      of Partiality.Bulk: parts.bulk
      of Partiality.Weight: parts.weight
  when IS_RIGID:
    Formal[Cayley2D](round: constructNormSquared(parts_partial.round, partiality))
  else:
    Formal[Cayley2D](
      round: constructNormSquared(parts_partial.round, partiality),
      flat: constructNormSquared(parts_partial.flat, partiality),
    )


func constructReverse(): Cayley1D {.compileTime.} =
  ## Construct Cayley table for reverse; antireverse conjugates it.
  for b in Basis:
    result[b] = b.reverse.toBasesSigned



#[ Basis Transformations ]#

func complement(b: Basis, chirality: Chirality): BasisSigned {.compileTime.} =
  ## Get complement of basis (right by default).
  let
    mask = Basis.scalarAnti.toFlags
    b_anti = toBasis(not b.toFlags and mask).toSigned
    b_vee_b_anti = case chirality
      of Chirality.Left: multiplyExterior(b_anti, b.toSigned)
      of Chirality.Right: multiplyExterior(b.toSigned, b_anti)
  BasisSigned(basis: b_anti.basis, is_negated: b_vee_b_anti.basis.is_negated)


func reverse(b: Basis): BasisSigned {.compileTime.} =
  ## Get reverse of basis.
  let
    grade = int(b.grade)
    parity = ((int(grade * (grade - 1)) div 2) and 1) == 1
  BasisSigned(basis: b, is_negated: parity)


func multiplyExterior(
  a, b: BasisSigned
): tuple[basis: BasisSigned, is_degenerate: bool] {.compileTime.} =
  ## Perform exterior product of two bases, reducing to its standard basis form.
  ##   If duplicate 1-vectors are present, `is_degenerate` returns true.
  ##   Uses bit operations instead of inverting vectors anti-commutively, remaining equivalent.

  # Degenerate in presence of duplicate vectors.
  let (a_flags, b_flags) = (a.basis.toFlags, b.basis.toFlags)
  if countSetBits(a_flags) + countSetBits(b_flags) != countSetBits(a_flags xor b_flags):
    result.is_degenerate = true
    return

  # Determine parity in parts (equivalent to counting inversions and anti-commuting).
  #   If lexicographical ordering, this would simplify to parity of joining left and right inputs.
  #   Instead parity of two inputs and final output must be found relative to canonical ordering.
  #   I.e. must first map from canonical to lexicographical, compute parity, then map back.
  #   All due to using Lengyel's ordering, chosen for interop with standard linear algebra.
  let
    parity_a = isNegatedFromOrderLexicographic(a.basis) xor a.is_negated
    parity_b = isNegatedFromOrderLexicographic(b.basis) xor b.is_negated
    parity_order = isNegatedByJoinLexicographic(a_flags, b_flags)
    basis_product = toBasis(a_flags xor b_flags)
    parity_product = isNegatedFromOrderLexicographic(basis_product)
  result.basis = BasisSigned(
    basis: basis_product,
    is_negated: parity_a xor parity_b xor parity_order xor parity_product,
  )

func toSigned(b: Basis): BasisSigned {.compileTime.} = BasisSigned(basis: b)
  ## Convert basis to signed basis assuming positive.


func toSigned(product: BasesSigned): BasisSigned {.compileTime.} =
  ## Convert cayley product cell to signed basis where is singleton.
  assert product.len == 1, &"Attempt to extract singular product term from `{product}`."
  product[0]



#[ Cayley Transformations ]#

func applyConstant(
  cayley: var Cayley2D, basis: BasisSigned, chirality: Chirality
): Cayley1D {.compileTime.} =
  ## Collapse 2D cayley into 1D by applying contstant unit basis to left or right operand.

  case chirality
    of Chirality.Left:
      cayley.filterBases(operands_m = @[basis.basis])
    of Chirality.Right:
      cayley.filterBases(operands_n = @[basis.basis])

  result = cayley.slice(basis.basis, chirality)

  for operand in Basis:
    if result[operand].len == 0: continue
    let product_signed = result[operand].toSigned
    result[operand] = BasisSigned(
      basis: product_signed.basis,
      is_negated: product_signed.is_negated xor basis.is_negated,
    ).toBasesSigned


func applyMap(cayley, map: Cayley1D): Cayley1D {.compileTime.} =
  ## Apply map to operand of 1D cayley, i.e. cayley(map(𝐦)).
  for operand in Basis:
    for term_map in map[operand]:
      for term in cayley[term_map.basis]:
        result[operand].add BasisSigned(
          basis: term.basis,
          is_negated: term_map.is_negated xor term.is_negated,
        )


func applyMap(cayley: Cayley2D, map: Cayley1D, chirality: Chirality): Cayley2D {.compileTime.} =
  ## Apply map to left or right operand of 2D cayley.
  ##   I.e. cayley(map(𝐦), 𝐧) for left and cayley(𝐦, map(𝐧)) for right.
  for m in Basis:
    for n in Basis:
      let terms_map = case chirality
        of Chirality.Left: map[m]
        of Chirality.Right: map[n]
      for term_map in terms_map:
        let products = case chirality
          of Chirality.Left: cayley[term_map.basis][n]
          of Chirality.Right: cayley[m][term_map.basis]
        for term in products:
          result[m][n].add BasisSigned(
            basis: term.basis,
            is_negated: term_map.is_negated xor term.is_negated,
          )


func filterBases(
  cayley: var Cayley1D,
  operands = default(seq[Basis]),
  products = default(seq[Basis]),
  as_exclusions = false,
) {.compileTime.} =
  ## Filter out specific operands/products from 1D cayley table by bases.
  for operand in Basis:
    if cayley[operand].len == 0: continue

    # Filter by operand.
    if (operands.len != 0 and operand notin operands) or (as_exclusions and operand in operands):
      cayley[operand] = default(BasesSigned)
      continue

    # Filter by product.
    let product_signed = cayley[operand].toSigned
    if (products.len != 0 and product_signed.basis notin products) or
        (as_exclusions and product_signed.basis in products):
      cayley[operand] = default(BasesSigned)


func filterBases(
  cayley: var Cayley2D,
  operands_m = default(seq[Basis]),
  operands_n = default(seq[Basis]),
  products = default(seq[Basis]),
  as_exclusions = false,
) {.compileTime.} =
  ## Filter out specific operands/products from 2D cayley table by bases.
  for m in Basis:

    # Filter by m operands.
    if (operands_m.len != 0 and m notin operands_m) or (as_exclusions and m in operands_m):
      for n in Basis:
        cayley[m][n] = default(BasesSigned)

    for n in Basis:
      if cayley[m][n].len == 0: continue

      # Filter by n operands.
      if (operands_n.len != 0 and n notin operands_n) or (as_exclusions and n in operands_n):
        cayley[m][n] = default(BasesSigned)
        continue

      # Filter by product.
      for b in cayley[m][n]:
        if (products.len != 0 and b.basis notin products) or
            (as_exclusions and b.basis in products):
          cayley[m][n] = default(BasesSigned)  # TODO: Remove only matching elements.
          break


func filterGrades(
  cayley: var Cayley1D,
  operands = default(seq[Grade]),
  products = default(seq[Grade]),
  as_exclusions = false,
) {.compileTime, used.} =  # Not used; provided for completion.
  ## Filter out specific operands/products from 1D cayley table by grades.
  for operand in Basis:
    if cayley[operand].len == 0: continue

    # Filter by operand grade.
    if (operands.len != 0 and operand.grade notin operands) or
        (as_exclusions and operand.grade in operands):
      cayley[operand] = default(BasesSigned)
      continue

    # Filter by product grade.
    let product_signed = cayley[operand].toSigned
    if (products.len != 0 and product_signed.basis.grade notin products) or
        (as_exclusions and product_signed.basis.grade in products):
      cayley[operand] = default(BasesSigned)


func filterGrades(
  cayley: var Cayley2D,
  operands_m = default(seq[Grade]),
  operands_n = default(seq[Grade]),
  products = default(seq[Grade]),
  as_exclusions = false,
) {.compileTime, used.} =  # Not used; provided for completion.
  ## Filter out specific operands/products from 2D cayley table by bases.
  for m in Basis:

    # Filter by m operands.
    if (operands_m.len != 0 and m.grade notin operands_m) or
        (as_exclusions and m.grade in operands_m):
      for n in Basis:
        cayley[m][n] = default(BasesSigned)

    for n in Basis:
      if cayley[m][n].len == 0: continue

      # Filter by n operands.
      if (operands_n.len != 0 and n.grade notin operands_n) or
          (as_exclusions and n.grade in operands_n):
        cayley[m][n] = default(BasesSigned)
        continue

      # Filter by product.
      for b in cayley[m][n]:
        if (products.len != 0 and b.basis.grade notin products) or
            (as_exclusions and b.basis.grade in products):
          cayley[m][n] = default(BasesSigned)  # TODO: Remove only matching elements.
          break


func filterFactors(
  cayley: var Cayley1D, factors: seq[Basis], as_exclusions = false
) {.compileTime.} =
  ## Filter out specific operands/products from 1D cayley table.
  for f in factors:
    assert countSetBits(f.toFlags) == 1,
      &"Attempt to filter with non-grade 1 basis factor: `{f=}`."

  for operand in Basis:

    # Determine if basis contains filtered vector factor.
    let operand_flags = operand.toFlags
    var should_filter = false
    for f in factors:
      let flags_overlap = f.toFlags and operand_flags
      if (as_exclusions and int(flags_overlap) != 0) or
          (not as_exclusions and int(flags_overlap) == 0):
        should_filter = true
        break
    if should_filter:
      cayley[operand] = default(BasesSigned)


func merge(destination: var Cayley2D, source: Cayley2D, as_negated = false) {.compileTime.} =
  ## Merge two 2D cayley tables in place, simplifying/cancelling opposing terms.
  for m in Basis:
    for n in Basis:
      for term in source[m][n]:

        # Cancel out opposing (or matching) terms found after merge.
        #   Cancels matching where `as_negated=true`.
        let
          is_negated = not term.is_negated xor as_negated
          term_cancel = BasisSigned(basis: term.basis, is_negated: is_negated)
          position = destination[m][n].find(term_cancel)
        if position != -1:
          destination[m][n].delete(position)
          continue

        # Add term if not cancelled.
        destination[m][n].add BasisSigned(
          basis: term.basis,
          is_negated: term.is_negated xor as_negated,
        )


func negate(cayley: var Cayley1D) {.compileTime, used.} =  # Not used; provided for completion.
  ## Negate all signed basis of 1D cayley table in place.
  for operand in Basis:
    if cayley[operand].len == 0: continue
    cayley[operand][0].is_negated = not cayley[operand].toSigned.is_negated


func negate(cayley: var Cayley2D) {.compileTime, used.} =  # Not used; provided for completion.
  ## Negate all signed basis of 2D cayley table in place.
  for m in Basis:
    for n in Basis:
      for term in 0..<cayley[m][n].len:
        cayley[m][n][term].is_negated = not cayley[m][n][term].is_negated


func slice(cayley: Cayley2D, operand: Basis, chirality: Chirality): Cayley1D {.compileTime.} =
  ## Extract vertical slice of 2D cayley as 1D map.
  for b in Basis:
    let terms = case chirality
      of Chirality.Left: cayley[operand][b]
      of Chirality.Right: cayley[b][operand]
    assert terms.len <= 1,
      &"Attempt to convert 2D cayley to 1D with non-singleton product values;" &
      &" got `{terms}` for `{chirality}` `{operand}`."
    result[b] = terms



#[ Basis Ordering ]#

func isNegatedFromOrderLexicographic(b: Basis): bool {.compileTime.} =
  ## Determine if canonically ordered basis is negated relative to lexicographical order.
  const lut_parity_by_basis = block:
    var lut: array[Basis, bool]
    for basis in Basis:
      let digits = basis.toDigits
      var inversions = 0
      for i in 0..<len(digits):
        for j in i + 1 ..< len(digits):
          if digits[i] > digits[j]:
            inversions += 1

      # Determine if parity (negation) bit set.
      lut[basis] = (inversions and 1) == 1
    lut

  lut_parity_by_basis[b]


func isNegatedByJoinLexicographic(a, b: BasisFlags): bool {.compileTime.} =
  ## Determine if joining two lexicographically ordered bases negates result.
  let a_flags = uint(a)
  var
    b_flags_remaining = uint(b)
    swaps = 0

  # Count `a` flags greater than each `b` flag (i.e. requires swap).
  while b_flags_remaining != 0:
    let
      offset_b_flags_min = countTrailingZeroBits(b_flags_remaining)
      count_flags_where_a_greater = countSetBits(a_flags shr (offset_b_flags_min + 1))
    swaps += count_flags_where_a_greater

    # Clear `b` flags already accounted for.
    b_flags_remaining = b_flags_remaining and (b_flags_remaining - 1)

  # Determine if parity (negation) bit remains set.
  (swaps and 1) == 1



#[ Basis Aliasing ]#

func horizon(t: typedesc[Basis]): BasisSigned {.compileTime.} =
  ## Alias basis representing horizon (i.e. 𝐞̄ₙ in RGA; 𝐞̄ₙ₋₁ in CGA).
  ##   TODO: Is 𝐞̄ₙ₋₁ horizion in conformal?
  Basis.origin.complement(Chirality.Right)
```
