# Cayley derivation, on the Nimony port

This is P01 written on P21. Every table holds the terms of `change.md`, by the same three rules. It
quotes the port with the proposals of layer 0 in it. `change.md` stays beside it while the proposals
above P01 still build on the form for Nim 2.

- **Files.** The constructors stand in `pga/constructions.nim` on the port, so the derivation stands
  there, and its header gives it. `pga/cayleys.nim` names the steps in the order of the derivation.
- **Fewer tables.** The radius norm reads ∘ whole. So its name reads the table of the antidot, and
  the constant holds one table less.
- **Two helpers stay.** `constructDuals` and `constructProductsInterior` keep the constant short.
  Each now only calls `applyMap`.
- **Names that the tests read.** Nimony has no `{.all.}`, so `pga/constructions.nim` exports the ten
  routines that the routes build from. The umbrella exports none of them.
- **Tests.** Each route compares as the test runs. Nimony builds and runs one program for each
  constant, so a constant for each route would cost one such build each.

### Evidence

The program of `comparison.md` prints each term of every table, with this change and without it. At
each rigid algebra and at cga3d the two agree line for line. At cga4d, cga5d and cga6d the same
lines stand in another order in some cells of ⩔ₖ, as `change.md` says.

The suite `Internal: Cayley routes` passes at all nine algebras, with its 49 routes. Three of them
skip in the rigid algebras, and two in the conformal ones. Four faults planted in the constructors
each fail 3 to 19 routes at rga4d: a dropped sign in `applyMap`, one in `constructAnti`, a wrong
grade of the dot, and a wrong sign of an order.

A program that imports the library alone builds in 5.1 s at rga4d with P04 under it, against 5.2 s
for P04 alone, and in 11.6 s against 11.8 at cga5d. Each is the median of 5 clean builds in turns,
on 2027-01-02.

## Edit `pga/cayleys.nim`

```nim
  parts*: Partial[Formal[Cayley1D]]
  reverse*: Spatial[Cayley1D]
  metric*: Cayley1D
  exomorphism_metric*: Spatial[Cayley1D]
  wedge*: Spatial[Cayley2D]
  dual*: Spatial[Chiral[Cayley1D]]
```

```nim
  wedge*: Spatial[Cayley2D]
  metric*: Cayley1D
  exomorphism_metric*: Spatial[Cayley1D]
  dual*: Spatial[Chiral[Cayley1D]]
  parts*: Partial[Formal[Cayley1D]]
```

## Edit `pga/cayleys.nim`

```nim
  attitude*: Cayley1D
  norm_squared_radius*: Cayley2D  # Conformal only.
```

```nim
  reverse*: Spatial[Cayley1D]
  attitude*: Cayley1D
```

## Edit `pga/cayleys.nim`

```nim
    )
    parts = Partial[Formal[Cayley1D]](
```

```nim
    )
    wedge = constructSpatial(constructProductExterior(), complement)
    metric = constructMetric()
    exomorphism_metric = constructSpatial(constructExomorphismMetric(metric), complement)
    dual = constructDuals(exomorphism_metric, complement)
    parts = Partial[Formal[Cayley1D]](
```

## Edit `pga/cayleys.nim`

```nim
    metric = constructMetric()
    exomorphism_metric = constructSpatial(constructExomorphismMetric(metric), complement)
    wedge = constructSpatial(constructProductExterior(complement, Spatiality.Base), complement)
    dual = constructDuals(exomorphism_metric, complement)
    wedges_trans = Spatial[array[Order, Cayley2D]](
      base: constructProductsTransitional(
        complement.left, dual.base.right, wedge, Chirality.Right, Spatiality.Base
      ),
      anti: constructProductsTransitional(
        complement.left, dual.anti.right, wedge, Chirality.Right, Spatiality.Anti
      ),
    )
    # TODO: Filter grade of bulk contraction instead of using transwedge.
    dot = constructSpatial(
      constructProductInterior(wedges_trans.base, Spatiality.Base, as_inner = true), complement
    )
  CayleysAll(
    complement: complement,
    parts: parts,
    metric: metric,
    exomorphism_metric: exomorphism_metric,
    wedge: wedge,
    dual: dual,
    wedges_trans: wedges_trans,
    dot: dot,
    reverse: Spatial[Cayley1D](
      base: constructReverse(Spatiality.Base),
      anti: constructReverse(Spatiality.Anti),
    ),
    # TODO: Derive from base operators.
    interior: Spatial[Partial[Chiral[Cayley2D]]](
      base: constructProductsInterior(dual, wedge, Spatiality.Base),
      anti: constructProductsInterior(dual, wedge, Spatiality.Anti),
    ),
```

```nim
    wedges_trans =
      constructProductsTransitional(complement, dual.base.right, wedge, Chirality.Right)
  CayleysAll(
    complement: complement,
    wedge: wedge,
    metric: metric,
    exomorphism_metric: exomorphism_metric,
    dual: dual,
    parts: parts,
    wedges_trans: wedges_trans,
    interior: Spatial[Partial[Chiral[Cayley2D]]](
      base: constructProductsInterior(wedge.base, dual),
      anti: constructProductsInterior(wedge.anti, dual),
    ),
    dot: constructSpatial(constructDot(wedges_trans.base), complement),
```

## Edit `pga/cayleys.nim`

```nim
    norm_squared_radius: constructNormSquaredRadius(dot.anti),
```

```nim
    reverse: constructSpatial(constructReverse(), complement),
```

## Edit `pga/cayleys.nim`

```nim
  template CAYLEYS_NORM_SQUARED_RADIUS*: Cayley2D = CAYLEYS.norm_squared_radius
```

```nim
  template CAYLEYS_NORM_SQUARED_RADIUS*: Cayley2D = CAYLEYS.dot.anti
```

## Edit `pga/constructions.nim`

```nim
## Umbrella does not export it, so importer sees tables and not their construction.
```

```nim
## Umbrella does not export it, so importer sees tables and not their construction.
##   Names that only `tests/suites.nim` reads are exported too, as its routes build from them.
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
##   Constructors come in order of derivation: bases with exterior product, metric, parts,
##     transitional products, interior products with dot, geometric products, norms, reverse.
##   Cost, expected from loop bounds: one transwedge family, N³ at compile time; its conjugate
##     adds N² for each order. Maps and filters walk N² cells.
##     Conjugate holds terms of direct ⩔ₖ, in other order in some cells of CGA; suite holds net
##       terms of each cell equal.
```

## Edit `pga/constructions.nim`

```nim
  Spatiality* {.pure.} = enum Base, Anti  ## Define distinction between PGA's spacial duality.
```

```nim
  Spatiality* {.pure.} = enum Base, Anti  # Read by `tests/suites.nim` alone.
    ## Define distinction between PGA's spatial duality.
```

## Edit `pga/constructions.nim`

```nim
func add(cell: var BasesSigned, term: BasisSigned) =
```

```nim
func add*(cell: var BasesSigned, term: BasisSigned) =
```

## Edit `pga/constructions.nim`

```nim
func add(cell: var BasesSigned, terms: BasesSigned) =
```

```nim
func add*(cell: var BasesSigned, terms: BasesSigned) =
```

## Edit `pga/constructions.nim`

```nim
func toBasesSigned(term: BasisSigned): BasesSigned =
```

```nim
func toBasesSigned*(term: BasisSigned): BasesSigned =
```

## Edit `pga/constructions.nim`

```nim
func constructParts*(partiality: Partiality): Formal[Cayley1D] =
  ## Construct Cayley table for (round/flat) bulk/weight.
  ##   We can derive RGA parts from metric instead, however, CGA requires explicit construction.
  ##   E.g. this is, in RGA, equivalent to applying exomporphism as 𝐆𝐦 or 𝔾𝐦.

  func constructPart(inclusions, exclusions: seq[Basis]): Cayley1D =
    ## Construct sub-slice of Cayley table respresenting identity map.
    result = default(Cayley1D)
    for b in Basis:
      result[b] = b.toSigned.toBasesSigned
    result.filterFactors(inclusions)
    result.filterFactors(exclusions, as_exclusions = true)

  let
    inclusions: seq[Basis] = case partiality
      of Partiality.Bulk: @[]
      of Partiality.Weight: @[Basis.origin]
    exclusions: seq[Basis] = case partiality
      of Partiality.Bulk: @[Basis.origin]
      of Partiality.Weight: @[]

  when IS_RIGID:
    Formal[Cayley1D](round: constructPart(inclusions, exclusions))
  else:
    Formal[Cayley1D](
      round: constructPart(inclusions, exclusions & @[Basis.infinity]),
      flat: constructPart(inclusions & @[Basis.infinity], exclusions),
    )


func constructNormsSquared*(
  parts: Partial[Formal[Cayley1D]],
  partiality: Partiality,
): Formal[Cayley2D] =
  ## Construct unary 2D cayley tables for squared norms from parts.

  func constructNormSquared(part: Cayley1D, partiality: Partiality): Cayley2D =
    ## Construct unary 2D cayley table for squared norm from specific part.
    result = default(Cayley2D)
    let destination = case partiality:
        of Partiality.Bulk: Basis.scalar
        of Partiality.Weight: Basis.scalarAnti
    for b in Basis:
      if part[b].len == 0: continue
      assert part[b].toSigned == b.toSigned,
        &("Provided part that is not 1-1 mapping; got `", part[b], "` for `", b, "`.")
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


func constructReverse*(spatiality: Spatiality): Cayley1D =
  ## Construct Cayley table for (anti)reverse.
  result = default(Cayley1D)
  for b in Basis:
    result[b] = b.reverse(spatiality).toBasesSigned
```

```nim
func constructProductExterior*(): Cayley2D =
  ## Construct Cayley table for exterior product; antiwedge conjugates it.
  result = default(Cayley2D)
  for m in Basis:
    for n in Basis:
      # Retrieve product reduction if not degenerate.
      let product = multiplyExterior(m.toSigned, n.toSigned)
      if product.is_degenerate: continue

      # Construct exterior product mappings.
      result[m][n].add(product.basis)
```

## Edit `pga/constructions.nim`

```nim
  result = default(Cayley1D)
  for m in Basis:
    let operand = complements.right[m].toSigned

    for term in cayley[operand.basis]:
      let product = complements.left[term.basis].toSigned
      result[m].add BasisSigned(
        basis: product.basis,
        is_negated: operand.is_negated xor term.is_negated xor product.is_negated,
      )
```

```nim
  complements.left.applyMap(cayley.applyMap(complements.right))
```

## Edit `pga/constructions.nim`

```nim
func constructDual(
  exomorphisms: Spatial[Cayley1D],
  complements: Chiral[Cayley1D],
  spatiality: Spatiality,
  chirality: Chirality,
): Cayley1D =
  ## Construct Cayley table for left/right (anti)dual.
  result = default(Cayley1D)
  let
    exomorphism = case spatiality
      of Spatiality.Base: exomorphisms.base
      of Spatiality.Anti: exomorphisms.anti
    complement = case chirality
      of Chirality.Left: complements.left
      of Chirality.Right: complements.right

  for operand in Basis:
    let product = exomorphism[operand]
    if product.len == 0: continue
    let
      product_signed = product.toSigned
      product_complement = complement[product_signed.basis].toSigned
    result[operand] = BasisSigned(
      basis: product_complement.basis,
      is_negated: product_signed.is_negated xor product_complement.is_negated,
    ).toBasesSigned


func constructDuals*(
  exomorphisms: Spatial[Cayley1D], complements: Chiral[Cayley1D]
): Spatial[Chiral[Cayley1D]] =
  ## Construct Cayley tables for left and right duals in each space.

  template constructDualsChiral(spatiality: Spatiality): Chiral[Cayley1D] =
    ## Construct left and right dual of one space.
    Chiral[Cayley1D](
      left: constructDual(exomorphisms, complements, spatiality, Chirality.Left),
      right: constructDual(exomorphisms, complements, spatiality, Chirality.Right),
    )

  Spatial[Chiral[Cayley1D]](
    base: constructDualsChiral(Spatiality.Base),
    anti: constructDualsChiral(Spatiality.Anti),
  )


func constructProductExterior*(
  complements: Chiral[Cayley1D], spatiality: Spatiality
): Cayley2D =
  ## Construct Cayley table for specific exterior/(anti)wedge product.
  result = default(Cayley2D)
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


func constructProductInterior*(
  duals: Spatial[Chiral[Cayley1D]],
  wedges: Spatial[Cayley2D],
  space_dual: Spatiality,
  space_wedge: Spatiality,
  chirality: Chirality,
): Cayley2D =
  ## Construct Cayley table for specific interior product.
  result = default(Cayley2D)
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

  # TODO: Describe stage's purpose.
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


func constructProductInterior*(
  wedges_trans: array[Order, Cayley2D], spatiality: Spatiality, as_inner = false
): Cayley2D =
  ## Construct Cayley table for specific interior product.
  ##   Note: space must agree with provided transwedges.
  result = default(Cayley2D)
  for k in Order:
    for m in Basis:

      # Reduce transwedge to interior.
      let order_m = case spatiality
        of Spatiality.Base: Order(m.grade)
        of Spatiality.Anti: Order(m.gradeAnti)
      if order_m != k: continue

      # TODO: Describe stage's purpose.
      for n in Basis:
        if as_inner and m.grade == n.grade:  # Reduce interior to inner.
          result[m][n].add(wedges_trans[k][m][n])
        elif not as_inner:
          result[n][m].add(wedges_trans[k][m][n])


func constructProductsInterior*(
  duals: Spatial[Chiral[Cayley1D]], wedges: Spatial[Cayley2D], space_wedge: Spatiality
): Partial[Chiral[Cayley2D]] =
  ## Construct Cayley tables for all interior products of one wedge.

  template constructChiral(space_dual: Spatiality): Chiral[Cayley2D] =
    ## Construct left and right interior product of one dual.
    Chiral[Cayley2D](
      left: constructProductInterior(duals, wedges, space_dual, space_wedge, Chirality.Left),
      right: constructProductInterior(duals, wedges, space_dual, space_wedge, Chirality.Right),
    )

  Partial[Chiral[Cayley2D]](
    bulk: constructChiral(Spatiality.Base),
    weight: constructChiral(Spatiality.Anti),
  )


func constructProductGeometric*(wedges_trans: array[Order, Cayley2D]): Cayley2D =
  ## Construct Cayley table for specific geometric product.
  result = default(Cayley2D)
  for order in Order:
    let
      k = int(order)
      is_negated = (k * (k - 1) div 2 and 1) == 1
    result.merge(wedges_trans[order], as_negated = is_negated)


func constructProductsTransitional*(
  complement: Cayley1D,
  dual: Cayley1D,
  wedges: Spatial[Cayley2D],
  chirality: Chirality,
  spatiality: Spatiality,
): array[Order, Cayley2D] =
  ## Construct Cayley tables for each order of specific transitional product.
  result = default(array[Order, Cayley2D])
  for order in Order:
    result[order] = constructProductTransitional(
      order,
      complement,
      dual,
      wedges,
      chirality,
      spatiality,
    )
```

```nim
func constructDuals*(
  exomorphisms: Spatial[Cayley1D], complements: Chiral[Cayley1D]
): Spatial[Chiral[Cayley1D]] =
  ## Construct Cayley tables for left and right duals in each space, i.e. complement of 𝐆𝐦 or 𝔾𝐦.

  template constructChiral(exomorphism: Cayley1D): Chiral[Cayley1D] =
    ## Construct left and right dual of one space.
    Chiral[Cayley1D](
      left: complements.left.applyMap(exomorphism),
      right: complements.right.applyMap(exomorphism),
    )

  Spatial[Chiral[Cayley1D]](
    base: constructChiral(exomorphisms.base),
    anti: constructChiral(exomorphisms.anti),
  )


func constructParts*(partiality: Partiality): Formal[Cayley1D] =
  ## Construct Cayley table for (round/flat) bulk/weight, by presence of projective vectors.
  ##   Origin splits bulk from weight; in CGA, infinity splits round from flat.
  ##   RGA parts equal 𝐆𝐦 and 𝔾𝐦, yet one rule serves both algebras.

  func constructPart(inclusions, exclusions: seq[Basis]): Cayley1D =
    ## Construct sub-slice of Cayley table respresenting identity map.
    result = default(Cayley1D)
    for b in Basis:
      result[b] = b.toSigned.toBasesSigned
    result.filterFactors(inclusions)
    result.filterFactors(exclusions, as_exclusions = true)

  let
    inclusions: seq[Basis] = case partiality
      of Partiality.Bulk: @[]
      of Partiality.Weight: @[Basis.origin]
    exclusions: seq[Basis] = case partiality
      of Partiality.Bulk: @[Basis.origin]
      of Partiality.Weight: @[]

  when IS_RIGID:
    Formal[Cayley1D](round: constructPart(inclusions, exclusions))
  else:
    Formal[Cayley1D](
      round: constructPart(inclusions, exclusions & @[Basis.infinity]),
      flat: constructPart(inclusions & @[Basis.infinity], exclusions),
    )


func constructProductsTransitional*(
  complements: Chiral[Cayley1D],
  dual: Cayley1D,
  wedges: Spatial[Cayley2D],
  chirality: Chirality,
): Spatial[array[Order, Cayley2D]] =
  ## Construct each order of transwedge, and each order of antitranswedge as its conjugate.
  ##   I.e. 𝐦 ⩔ₖ 𝐧 = conjugate of 𝐦 ⩓ₖ 𝐧 by complements, with same net terms in every cell.
  result = default(Spatial[array[Order, Cayley2D]])
  for order in Order:
    result.base[order] = constructProductTransitional(
      order,
      complements.left,
      dual,
      wedges,
      chirality,
    )
    result.anti[order] = result.base[order].constructAnti(complements)
```

## Edit `pga/constructions.nim`

```nim
  spatiality: Spatiality,
): Cayley2D =
  ## Construct Cayley table for selected order of specific transitional product.
  result = default(Cayley2D)

  # Determine orientation of wedges.
  let
    wedge_outer = case spatiality
      of Spatiality.Base: wedges.anti
      of Spatiality.Anti: wedges.base
    wedge_inner = case spatiality
      of Spatiality.Base: wedges.base
      of Spatiality.Anti: wedges.anti

  for c in Basis:  # Note: Nesting likely required due to nature of transitive product.

    # Skip over grades of different orders.
    let order_c = case spatiality
      of Spatiality.Base: Order(c.grade)
      of Spatiality.Anti: Order(c.gradeAnti)
    if order_c != order: continue
```

```nim
): Cayley2D =
  ## Construct Cayley table for selected order of transwedge, i.e. 𝐦 ⩓ₖ 𝐧.
  ##   Strips by antiwedge and joins by wedge, i.e. Σ (𝐜̲ ∨ 𝐦) ∧ (𝐧 ∨ 𝐜★) where gr 𝐜 = k.
  result = default(Cayley2D)
  for c in Basis:  # Note: Nesting likely required due to nature of transitive product.

    # Skip over grades of different orders.
    if Order(c.grade) != order: continue
```

## Edit `pga/constructions.nim`

```nim
      let products_left = wedge_outer[operators.left][m]
```

```nim
      let products_left = wedges.anti[operators.left][m]
```

## Edit `pga/constructions.nim`

```nim
        let products_right = wedge_outer[n][operators.right]
```

```nim
        let products_right = wedges.anti[n][operators.right]
```

## Edit `pga/constructions.nim`

```nim
          products_center = wedge_inner[product_left.basis][product_right.basis]
```

```nim
          products_center = wedges.base[product_left.basis][product_right.basis]
```

## Edit `pga/constructions.nim`

```nim
        result[m][n].add BasisSigned(basis: product_center.basis, is_negated: is_negated)



func constructNormSquaredRadius*(dot_anti: Cayley2D): Cayley2D =
  ## Construct Cayley table for squared radius norm, i.e. antidot of grade N alone.
  result = dot_anti
  result.filterGrades(products = @[Grade.high])


func constructAttitude*(wedge_anti: Cayley2D): Cayley1D =
```

```nim
        result[m][n].add BasisSigned(basis: product_center.basis, is_negated: is_negated)


func constructProductsInterior*(
  wedge: Cayley2D, duals: Spatial[Chiral[Cayley1D]]
): Partial[Chiral[Cayley2D]] =
  ## Construct Cayley tables for all interior products of one wedge, i.e. with dual of one operand.

  template constructChiral(dual: Chiral[Cayley1D]): Chiral[Cayley2D] =
    ## Construct left and right interior product of one dual.
    Chiral[Cayley2D](
      left: wedge.applyMap(dual.left, Chirality.Left),
      right: wedge.applyMap(dual.right, Chirality.Right),
    )

  Partial[Chiral[Cayley2D]](
    bulk: constructChiral(duals.base),
    weight: constructChiral(duals.anti),
  )


func constructDot*(wedges_trans: array[Order, Cayley2D]): Cayley2D =
  ## Construct Cayley table for dot from transwedge, i.e. 𝐦 ⩓ₖ 𝐧 where k = gr 𝐦 = gr 𝐧.
  result = default(Cayley2D)
  for m in Basis:
    for n in Basis:
      if m.grade == n.grade: result[m][n] = wedges_trans[Order(m.grade)][m][n]


func constructProductGeometric*(wedges_trans: array[Order, Cayley2D]): Cayley2D =
  ## Construct Cayley table for specific geometric product.
  result = default(Cayley2D)
  for order in Order:
    let
      k = int(order)
      is_negated = (k * (k - 1) div 2 and 1) == 1
    result.merge(wedges_trans[order], as_negated = is_negated)


func constructNormsSquared*(
  parts: Partial[Formal[Cayley1D]],
  partiality: Partiality,
): Formal[Cayley2D] =
  ## Construct unary 2D cayley tables for squared norms from parts.

  func constructNormSquared(part: Cayley1D, partiality: Partiality): Cayley2D =
    ## Construct unary 2D cayley table for squared norm from specific part.
    result = default(Cayley2D)
    let destination = case partiality:
        of Partiality.Bulk: Basis.scalar
        of Partiality.Weight: Basis.scalarAnti
    for b in Basis:
      if part[b].len == 0: continue
      assert part[b].toSigned == b.toSigned,
        &("Provided part that is not 1-1 mapping; got `", part[b], "` for `", b, "`.")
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


func constructReverse*(): Cayley1D =
  ## Construct Cayley table for reverse; antireverse conjugates it.
  result = default(Cayley1D)
  for b in Basis:
    result[b] = b.reverse.toBasesSigned


func constructAttitude*(wedge_anti: Cayley2D): Cayley1D =
```

## Edit `pga/constructions.nim`

```nim
func reverse(b: Basis, spatiality: Spatiality): BasisSigned =
  ## Get specific reverse of basis.
  let
    grade = case spatiality
      of Spatiality.Base: int(b.grade)
      of Spatiality.Anti: int(b.gradeAnti)
```

```nim
func reverse(b: Basis): BasisSigned =
  ## Get reverse of basis.
  let
    grade = int(b.grade)
```

## Edit `pga/constructions.nim`

```nim
func multiplyExterior(
```

```nim
func multiplyExterior*(
```

## Edit `pga/constructions.nim`

```nim
func toSigned(b: Basis): BasisSigned = BasisSigned(basis: b)
  ## Convert basis to signed basis assuming positive.


func toSigned(product: BasesSigned): BasisSigned =
```

```nim
func toSigned*(b: Basis): BasisSigned = BasisSigned(basis: b)
  ## Convert basis to signed basis assuming positive.


func toSigned*(product: BasesSigned): BasisSigned =
```

## Edit `pga/constructions.nim`

```nim
    ).toBasesSigned


func filterBases(
  cayley: var Cayley1D,
```

```nim
    ).toBasesSigned


func applyMap(cayley, map: Cayley1D): Cayley1D =
  ## Apply map to operand of 1D cayley, i.e. cayley(map(𝐦)).
  result = default(Cayley1D)
  for operand in Basis:
    for term_map in map[operand]:
      for term in cayley[term_map.basis]:
        result[operand].add BasisSigned(
          basis: term.basis,
          is_negated: term_map.is_negated xor term.is_negated,
        )


func applyMap(cayley: Cayley2D, map: Cayley1D, chirality: Chirality): Cayley2D =
  ## Apply map to left or right operand of 2D cayley.
  ##   I.e. cayley(map(𝐦), 𝐧) for left and cayley(𝐦, map(𝐧)) for right.
  result = default(Cayley2D)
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
```

## Edit `pga/constructions.nim`

```nim
      cayley[operand] = default(BasesSigned)


func filterBases(
  cayley: var Cayley2D,
  operands_m: seq[Basis] = default(seq[Basis]),
```

```nim
      cayley[operand] = default(BasesSigned)


func filterBases*(
  cayley: var Cayley2D,
  operands_m: seq[Basis] = default(seq[Basis]),
```

## Edit `pga/constructions.nim`

```nim
      cayley[operand] = default(BasesSigned)


func filterGrades(
  cayley: var Cayley2D,
  operands_m: seq[Grade] = default(seq[Grade]),
```

```nim
      cayley[operand] = default(BasesSigned)


func filterGrades*(
  cayley: var Cayley2D,
  operands_m: seq[Grade] = default(seq[Grade]),
```

## Edit `pga/constructions.nim`

```nim
func negate(cayley: var Cayley2D) =
```

```nim
func negate*(cayley: var Cayley2D) =
```

## Edit `pga/constructions.nim`

```nim
func slice(cayley: Cayley2D, operand: Basis, chirality: Chirality): Cayley1D =
```

```nim
func slice*(cayley: Cayley2D, operand: Basis, chirality: Chirality): Cayley1D =
```

## Edit `tests/suites.nim`

```nim
import ../pga/[digits, multivectors]

randomize(0)
```

```nim
import ../pga/[algebra, constructions, digits, multivectors, tables]

randomize(0)


type Cayley2DSum = array[Basis, array[Basis, seq[BasisSigned]]]
  ## Define product table whose cells hold any count of terms, as reference sum of orders needs.
  ##   Its pairs of terms cancel in net terms alone, so they outgrow cell of library.
```

## Edit `tests/suites.nim`

```nim
    check c == "E412"
```

```nim
    check c == "E412"


func isEqualNet[C](a: C, b: BasesSigned): bool {.untyped.} =
  ## Determine if two cells hold same net terms, i.e. same bases with signs summed.
  ##   First cell is cell of library, or `seq` of reference sum.
  var counts = default(array[Basis, int])
  for term in a: counts[term.basis] += (if term.is_negated: -1 else: 1)
  for term in b: counts[term.basis] -= (if term.is_negated: -1 else: 1)
  for count in counts:
    if count != 0: return false
  true


func countCellsDiffering(a, b: Cayley1D): int =
  ## Count cells of two maps whose net terms differ.
  result = 0
  for operand in Basis:
    if not isEqualNet(a[operand], b[operand]): inc result


func countCellsDiffering(a, b: Cayley2D): int =
  ## Count cells of two products whose net terms differ.
  result = 0
  for m in Basis:
    for n in Basis:
      if not isEqualNet(a[m][n], b[m][n]): inc result


func countCellsDiffering(a: Cayley2DSum, b: Cayley2D): int =
  ## Count cells of reference sum and product of library whose net terms differ.
  result = 0
  for m in Basis:
    for n in Basis:
      if not isEqualNet(a[m][n], b[m][n]): inc result


func countCellsDiffering[T](a, b: Chiral[T]): int {.untyped.} =
  ## Count cells whose net terms differ, over left and right tables.
  countCellsDiffering(a.left, b.left) + countCellsDiffering(a.right, b.right)


func countCellsDiffering[T](a, b: Formal[T]): int {.untyped.} =
  ## Count cells whose net terms differ, over round tables and, in CGA, flat ones.
  when IS_RIGID: countCellsDiffering(a.round, b.round)
  else: countCellsDiffering(a.round, b.round) + countCellsDiffering(a.flat, b.flat)


func countCellsDiffering[T](a, b: Partial[T]): int {.untyped.} =
  ## Count cells whose net terms differ, over bulk and weight tables.
  countCellsDiffering(a.bulk, b.bulk) + countCellsDiffering(a.weight, b.weight)


func mapTerms(map: Cayley1D, terms: BasesSigned): BasesSigned =
  ## Map sum of terms through 1D table, term by term.
  result = default(BasesSigned)
  for term in terms:
    for term_map in map[term.basis]:
      result.add BasisSigned(
        basis: term_map.basis,
        is_negated: term.is_negated xor term_map.is_negated,
      )


func multiplyTerms(cayley: Cayley2D; a, b: BasesSigned): BasesSigned =
  ## Multiply two sums of terms through 2D table, pair of terms by pair.
  result = default(BasesSigned)
  for term_a in a:
    for term_b in b:
      for term in cayley[term_a.basis][term_b.basis]:
        result.add BasisSigned(
          basis: term.basis,
          is_negated: term_a.is_negated xor term_b.is_negated xor term.is_negated,
        )


func constructConjugate(cayley: Cayley1D): Cayley1D =
  ## Construct conjugate of map by complements, e.g. 𝔾𝐮 = ⟨𝐆𝐮̄⟩̲ from 𝐆.
  result = default(Cayley1D)
  for b in Basis:
    result[b] = CAYLEYS_COMPLEMENT.left.mapTerms(cayley.mapTerms(CAYLEYS_COMPLEMENT.right[b]))


func constructConjugate(cayley: Cayley2D): Cayley2D =
  ## Construct conjugate of product by complements, e.g. 𝐚 ∨ 𝐛 = ⟨𝐚̄ ∧ 𝐛̄⟩̲ from wedge.
  result = default(Cayley2D)
  for m in Basis:
    for n in Basis:
      let product = cayley.multiplyTerms(CAYLEYS_COMPLEMENT.right[m], CAYLEYS_COMPLEMENT.right[n])
      result[m][n] = CAYLEYS_COMPLEMENT.left.mapTerms(product)


func constructMapByConstant(cayley: Cayley2D, constant: BasisSigned): Cayley1D =
  ## Construct map that fixes right operand of product, e.g. 𝐮 ↦ 𝐮 ∨ 𝐞̄ᵒ for attitude.
  result = default(Cayley1D)
  for b in Basis:
    result[b] = cayley.multiplyTerms(b.toSigned.toBasesSigned, constant.toBasesSigned)


func constructInner(cayley: Cayley2D): Cayley2D =
  ## Construct inner product from interior one, keeping cells whose operands share grade.
  result = default(Cayley2D)
  for m in Basis:
    for n in Basis:
      if m.grade == n.grade: result[m][n] = cayley[m][n]


func constructProductExteriorDirect(
  complements: Chiral[Cayley1D], spatiality: Spatiality
): Cayley2D =
  ## Construct Cayley table for exterior/(anti)wedge product directly, as reference for its route.
  result = default(Cayley2D)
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
): Cayley1D =
  ## Construct Cayley table for left/right (anti)dual directly, as reference for its route.
  result = default(Cayley1D)
  let
    exomorphism = case spatiality
      of Spatiality.Base: exomorphisms.base
      of Spatiality.Anti: exomorphisms.anti
    complement = case chirality
      of Chirality.Left: complements.left
      of Chirality.Right: complements.right

  # Complement image of each operand under exomorphism.
  for operand in Basis:
    let product = exomorphism[operand]
    if product.len == 0: continue
    let
      product_signed = product.toSigned
      product_complement = complement[product_signed.basis].toSigned
    result[operand] = BasisSigned(
      basis: product_complement.basis,
      is_negated: product_signed.is_negated xor product_complement.is_negated,
    ).toBasesSigned


func constructDualsDirect(spatiality: Spatiality): Chiral[Cayley1D] =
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
): Cayley2D =
  ## Construct Cayley table for selected order of transitional product, as direct sum.
  ##   I.e. 𝐚 ⩓ₖ 𝐛 = Σ (𝐜̲ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜★) where gr 𝐜 = k,
  ##     and 𝐚 ⩔ₖ 𝐛 = Σ (𝐜̲ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜☆) where n − gr 𝐜 = k.
  result = default(Cayley2D)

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
): Cayley2D =
  ## Construct Cayley table for specific interior product directly, as reference for its route.
  result = default(Cayley2D)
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
): Cayley2D =
  ## Construct interior or inner product from transwedge directly, as reference for its route.
  ##   I.e. 𝐚 ∨ 𝐛★ = 𝐛 ⩓ₖ 𝐚 where k = gr 𝐛, or 𝐚 ∙ 𝐛 = 𝐚 ⩓ₖ 𝐛 where k = gr 𝐚 = gr 𝐛.
  ##   Space must agree with transwedges, by antigrade for ⩔ₖ.
  result = default(Cayley2D)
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
): Chiral[Cayley2D] =
  ## Construct left and right interior product by direct constructor, one call each.
  Chiral[Cayley2D](
    left: constructProductInteriorDirect(
      CAYLEYS_DUAL, CAYLEYS_WEDGE, space_dual, space_wedge, Chirality.Left
    ),
    right: constructProductInteriorDirect(
      CAYLEYS_DUAL, CAYLEYS_WEDGE, space_dual, space_wedge, Chirality.Right
    ),
  )


func constructReverseDirect(spatiality: Spatiality): Cayley1D =
  ## Construct Cayley table for (anti)reverse directly, as reference for its route.
  ##   I.e. (−1)^(k(k−1)/2) 𝐮 where k = gr 𝐮, or k = n − gr 𝐮 for antireverse.
  result = default(Cayley1D)
  for b in Basis:
    let
      grade = case spatiality
        of Spatiality.Base: int(b.grade)
        of Spatiality.Anti: int(b.gradeAnti)
      is_negated = ((int(grade * (grade - 1)) div 2) and 1) == 1
    result[b] = BasisSigned(basis: b, is_negated: is_negated).toBasesSigned


func constructProductExteriorByDigits(): Cayley2D =
  ## Construct wedge by joining vector factors, with one sign for each swap to order of product.
  ##   I.e. 𝐞ᵢ ∧ 𝐞ⱼ = −𝐞ⱼ ∧ 𝐞ᵢ, so 𝐞ᵢ ∧ 𝐞ᵢ = 0.
  result = default(Cayley2D)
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


func constructComplementByWedge(chirality: Chirality): Cayley1D =
  ## Construct complement as basis whose wedge with operand gives 𝟙, i.e. 𝐮̲ ∧ 𝐮 = 𝟙 = 𝐮 ∧ 𝐮̄.
  result = default(Cayley1D)
  for b in Basis:
    for c in Basis:
      let product = case chirality
        of Chirality.Left: CAYLEYS_WEDGE.base[c][b]
        of Chirality.Right: CAYLEYS_WEDGE.base[b][c]
      if product.len == 1 and product[0].basis == Basis.scalarAnti:
        result[b].add BasisSigned(basis: c, is_negated: product[0].is_negated)


func constructComplementLeftBySign(): Cayley1D =
  ## Construct left complement as right complement signed by grade, i.e. (−1)^(k(n−k)) 𝐮̄.
  result = default(Cayley1D)
  for b in Basis:
    let is_negated = (int(b.grade) * int(b.gradeAnti) and 1) == 1
    for term in CAYLEYS_COMPLEMENT.right[b]:
      result[b].add BasisSigned(basis: term.basis, is_negated: term.is_negated xor is_negated)


func constructExomorphismMetricByWedge(): Cayley1D =
  ## Construct 𝐆 as wedge of 𝖌 on each vector factor, i.e. 𝐆(𝐚 ∧ 𝐛) = 𝐆𝐚 ∧ 𝐆𝐛.
  result = default(Cayley1D)
  for b in Basis:
    var terms = CAYLEY_METRIC[Basis.scalar]
    for d in b.toDigits:
      terms = CAYLEYS_WEDGE.base.multiplyTerms(terms, CAYLEY_METRIC[BasisDigits($d).toBasis])
    result[b] = terms


func constructDualsByComplement(exomorphism: Cayley1D): Chiral[Cayley1D] =
  ## Construct left and right dual as complement of image of metric, i.e. 𝐮★ = ⟨𝐆𝐮⟩̄.
  result = default(Chiral[Cayley1D])
  for b in Basis:
    result.left[b] = CAYLEYS_COMPLEMENT.left.mapTerms(exomorphism[b])
    result.right[b] = CAYLEYS_COMPLEMENT.right.mapTerms(exomorphism[b])


func constructPartsByFactors(): Partial[Formal[Cayley1D]] =
  ## Construct each part as identity on bases whose projective vectors match it.
  ##   I.e. 𝐮 = 𝐮● + 𝐮○ + 𝐮■ + 𝐮□, where 𝐞ᵒ is in 𝐮○ and 𝐮□, and 𝐞∞ is in 𝐮■ and 𝐮□.
  result = default(Partial[Formal[Cayley1D]])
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


func countCellsDifferingTranswedges(spatiality: Spatiality): int =
  ## Count cells whose net terms differ between each order of library and direct sum.
  result = 0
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


func countCellsDifferingTranswedgesConjugate(): int =
  ## Count cells whose net terms differ between each order of ⩔ₖ and conjugate of that ⩓ₖ.
  result = 0
  for order in Order:
    result += countCellsDiffering(
      CAYLEYS_WEDGES_TRANS.base[order].constructConjugate,
      CAYLEYS_WEDGES_TRANS.anti[order],
    )


func constructProductInteriorByDual(
  cayley: Cayley2D, duals: Chiral[Cayley1D]
): Chiral[Cayley2D] =
  ## Construct interior product as product with dual of left or right operand, e.g. 𝐚 ∨ 𝐛★.
  result = default(Chiral[Cayley2D])
  for m in Basis:
    for n in Basis:
      result.left[m][n] = cayley.multiplyTerms(duals.left[m], n.toSigned.toBasesSigned)
      result.right[m][n] = cayley.multiplyTerms(m.toSigned.toBasesSigned, duals.right[n])


func constructDotByMetric(exomorphism: Cayley1D, unit: Basis): Cayley2D =
  ## Construct dot as bilinear form of metric, i.e. 𝐚ᵀ𝐆𝐛, or (𝐚ᵀ𝔾𝐛)𝟙 for antidot.
  result = default(Cayley2D)
  for n in Basis:
    for term in exomorphism[n]:
      result[term.basis][n].add BasisSigned(basis: unit, is_negated: term.is_negated)


func constructProductGeometricBySum(
  spatiality: Spatiality, as_direct = false
): Cayley2DSum =
  ## Construct (anti)product as signed sum of transwedge orders, i.e. Σ (−1)^(k(k−1)/2) 𝐚 ⩓ₖ 𝐛.
  ##   Reads orders of library, or direct sums where `as_direct`.
  result = default(Cayley2DSum)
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


func constructNormsSquaredByPart(): Partial[Formal[Cayley2D]] =
  ## Construct each squared norm as its part times itself, i.e. ‖𝐮‖●² = 𝐮●ᵀ𝐮●.
  ##   Bulk norms land on 𝟏, weight norms on 𝟙.
  func constructNormSquared(part: Cayley1D, unit: Basis): Cayley2D =
    ## Construct squared norm of one part, over each pair of operands it maps onto one basis.
    result = default(Cayley2D)
    var preimages = default(array[Basis, seq[BasisSigned]])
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


func constructReverseByWedge(): Cayley1D =
  ## Construct reverse as wedge of vector factors in reverse order, i.e. 𝐞ₖ ∧ ⋯ ∧ 𝐞₁.
  result = default(Cayley1D)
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
  #      Reference cell holds `TERMS_CELL` terms, as library's does; more stops run at `add`.
  #        Reference sum of orders holds pairs beyond it, so its cells are `seq`.
  #      Conjugate ⩔ₖ holds terms of direct sum in other order, in some cells of CGA.
  #    Compare as test runs, as count of differing cells, since each constant is build of its own.
  #    Route that holds in one algebra alone skips in other, as map colours it.
  test "Wedge equals vector factors joined, with one sign for each swap":
    let differing = countCellsDiffering(constructProductExteriorByDigits(), CAYLEYS_WEDGE.base)
    check differing == 0  # 2.1, 2.4


  test "Left complement equals basis whose wedge on left gives 𝟙":
    let differing = countCellsDiffering(
      constructComplementByWedge(Chirality.Left),
      CAYLEYS_COMPLEMENT.left,
    )
    check differing == 0  # 2.20


  test "Right complement equals basis whose wedge on right gives 𝟙":
    let differing = countCellsDiffering(
      constructComplementByWedge(Chirality.Right),
      CAYLEYS_COMPLEMENT.right,
    )
    check differing == 0  # 2.19


  test "Left complement equals right complement signed by grade":
    let differing = countCellsDiffering(constructComplementLeftBySign(), CAYLEYS_COMPLEMENT.left)
    check differing == 0  # 2.21


  test "Antiwedge equals conjugate of wedge":
    let differing = countCellsDiffering(CAYLEYS_WEDGE.base.constructConjugate, CAYLEYS_WEDGE.anti)
    check differing == 0  # 2.25


  test "Antiwedge equals direct exterior constructor":
    let differing = countCellsDiffering(
      constructProductExteriorDirect(CAYLEYS_COMPLEMENT, Spatiality.Anti),
      CAYLEYS_WEDGE.anti,
    )
    check differing == 0  # 𝐚 ∨ 𝐛 = ⟨𝐚̄ ∧ 𝐛̄⟩̲, by complements of each pair of factors


  test "𝐆 equals wedge of metric on each vector factor":
    let differing = countCellsDiffering(
      constructExomorphismMetricByWedge(),
      CAYLEYS_EXOMORPHISM_METRIC.base,
    )
    check differing == 0  # 𝐆(𝐚 ∧ 𝐛) = 𝐆𝐚 ∧ 𝐆𝐛


  test "𝔾 equals conjugate of 𝐆":
    let differing = countCellsDiffering(
      CAYLEYS_EXOMORPHISM_METRIC.base.constructConjugate,
      CAYLEYS_EXOMORPHISM_METRIC.anti,
    )
    check differing == 0  # figure 2.16


  test "Bulk duals equal complement of 𝐆𝐮":
    let differing = countCellsDiffering(
      constructDualsByComplement(CAYLEYS_EXOMORPHISM_METRIC.base),
      CAYLEYS_DUAL.base,
    )
    check differing == 0  # figure 2.16


  test "Bulk duals equal direct dual constructor":
    let differing = countCellsDiffering(constructDualsDirect(Spatiality.Base), CAYLEYS_DUAL.base)
    check differing == 0  # 𝐮★ = ⟨𝐆𝐮⟩̄, one call for each side


  test "Weight duals equal complement of 𝔾𝐮":
    let differing = countCellsDiffering(
      constructDualsByComplement(CAYLEYS_EXOMORPHISM_METRIC.anti),
      CAYLEYS_DUAL.anti,
    )
    check differing == 0  # figure 2.16


  test "Weight duals equal direct dual constructor":
    let differing = countCellsDiffering(constructDualsDirect(Spatiality.Anti), CAYLEYS_DUAL.anti)
    check differing == 0  # 𝐮☆ = ⟨𝔾𝐮⟩̄, one call for each side


  test "Parts equal identity, split by projective vectors":
    let differing = countCellsDiffering(constructPartsByFactors(), CAYLEYS_PARTS)
    check differing == 0  # 𝐮 = 𝐮● + 𝐮○ + 𝐮■ + 𝐮□


  test "Parts equal 𝐆 and 𝔾 in RGA":
    when IS_CONFORMAL: skip()  # CGA 𝐆 exchanges 𝐞ᵒ and 𝐞∞, so 𝐆𝐮 is not 𝐮●.
    else:
      let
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
    let differing = countCellsDifferingTranswedges(Spatiality.Base)
    check differing == 0  # 𝐚 ⩓ₖ 𝐛 = Σ (𝐜̲ ∨ 𝐚) ∧ (𝐛 ∨ 𝐜★) where gr 𝐜 = k


  test "Transwedge of order zero equals wedge":
    let differing = countCellsDiffering(CAYLEYS_WEDGES_TRANS.base[Order(0)], CAYLEYS_WEDGE.base)
    check differing == 0  # 𝐚 ⩓₀ 𝐛 = 𝐚 ∧ 𝐛


  test "Antitranswedge equals conjugate of transwedge, order by order":
    let differing = countCellsDifferingTranswedgesConjugate()
    check differing == 0  # 𝐚 ⩔ₖ 𝐛 = ⟨𝐚̄ ⩓ₖ 𝐛̄⟩̲


  test "Antitranswedge equals direct sum, order by order":
    let differing = countCellsDifferingTranswedges(Spatiality.Anti)
    check differing == 0  # 𝐚 ⩔ₖ 𝐛 = Σ (𝐜̲ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜☆) where n − gr 𝐜 = k


  test "Bulk expansion equals wedge with bulk dual of one operand":
    let differing = countCellsDiffering(
      constructProductInteriorByDual(CAYLEYS_WEDGE.base, CAYLEYS_DUAL.base),
      CAYLEYS_INTERIOR.base.bulk,
    )
    check differing == 0  # 𝐚 ∧ 𝐛★, and 𝐚★ ∧ 𝐛 by left dual


  test "Weight expansion equals wedge with weight dual of one operand":
    let differing = countCellsDiffering(
      constructProductInteriorByDual(CAYLEYS_WEDGE.base, CAYLEYS_DUAL.anti),
      CAYLEYS_INTERIOR.base.weight,
    )
    check differing == 0  # 𝐚 ∧ 𝐛☆, and 𝐚☆ ∧ 𝐛 by left dual


  test "Bulk contraction equals antiwedge with bulk dual of one operand":
    let differing = countCellsDiffering(
      constructProductInteriorByDual(CAYLEYS_WEDGE.anti, CAYLEYS_DUAL.base),
      CAYLEYS_INTERIOR.anti.bulk,
    )
    check differing == 0  # 𝐚 ∨ 𝐛★, and 𝐚★ ∨ 𝐛 by left dual


  test "Weight contraction equals antiwedge with weight dual of one operand":
    let differing = countCellsDiffering(
      constructProductInteriorByDual(CAYLEYS_WEDGE.anti, CAYLEYS_DUAL.anti),
      CAYLEYS_INTERIOR.anti.weight,
    )
    check differing == 0  # 𝐚 ∨ 𝐛☆, and 𝐚☆ ∨ 𝐛 by left dual


  test "Bulk expansion equals direct interior constructor":
    let differing = countCellsDiffering(
      constructProductsInteriorDirect(Spatiality.Base, Spatiality.Base),
      CAYLEYS_INTERIOR.base.bulk,
    )
    check differing == 0  # 𝐚 ∧ 𝐛★, one call for each side


  test "Weight expansion equals direct interior constructor":
    let differing = countCellsDiffering(
      constructProductsInteriorDirect(Spatiality.Anti, Spatiality.Base),
      CAYLEYS_INTERIOR.base.weight,
    )
    check differing == 0  # 𝐚 ∧ 𝐛☆, one call for each side


  test "Bulk contraction equals direct interior constructor":
    let differing = countCellsDiffering(
      constructProductsInteriorDirect(Spatiality.Base, Spatiality.Anti),
      CAYLEYS_INTERIOR.anti.bulk,
    )
    check differing == 0  # 𝐚 ∨ 𝐛★, one call for each side


  test "Weight contraction equals direct interior constructor":
    let differing = countCellsDiffering(
      constructProductsInteriorDirect(Spatiality.Anti, Spatiality.Anti),
      CAYLEYS_INTERIOR.anti.weight,
    )
    check differing == 0  # 𝐚 ∨ 𝐛☆, one call for each side


  test "Bulk contraction equals transwedge with operands swapped":
    let differing = countCellsDiffering(
      constructProductInteriorDirect(CAYLEYS_WEDGES_TRANS.base, Spatiality.Base),
      CAYLEYS_INTERIOR.anti.bulk.right,
    )
    check differing == 0  # 𝐚 ∨ 𝐛★ = 𝐛 ⩓ₖ 𝐚 where k = gr 𝐛


  test "Weight expansion equals antitranswedge with operands swapped":
    let differing = countCellsDiffering(
      constructProductInteriorDirect(CAYLEYS_WEDGES_TRANS.anti, Spatiality.Anti),
      CAYLEYS_INTERIOR.base.weight.right,
    )
    check differing == 0  # 𝐚 ∧ 𝐛☆ = 𝐛 ⩔ₖ 𝐚 where k = n − gr 𝐛


  test "Dot equals transwedge at equal grades":
    let differing = countCellsDiffering(
      constructProductInteriorDirect(CAYLEYS_WEDGES_TRANS.base, Spatiality.Base, as_inner = true),
      CAYLEYS_DOT.base,
    )
    check differing == 0  # 𝐚 ∙ 𝐛 = 𝐚 ⩓ₖ 𝐛 where k = gr 𝐚 = gr 𝐛


  test "Dot equals 𝐚ᵀ𝐆𝐛":
    let differing = countCellsDiffering(
      constructDotByMetric(CAYLEYS_EXOMORPHISM_METRIC.base, Basis.scalar),
      CAYLEYS_DOT.base,
    )
    check differing == 0  # figure 2.16


  test "Dot equals bulk contraction at equal grades":
    let differing = countCellsDiffering(
      constructInner(CAYLEYS_INTERIOR.anti.bulk.right),
      CAYLEYS_DOT.base,
    )
    check differing == 0  # 2.119


  test "Antidot equals conjugate of dot":
    let differing = countCellsDiffering(CAYLEYS_DOT.base.constructConjugate, CAYLEYS_DOT.anti)
    check differing == 0  # figure 2.16


  test "Antidot equals (𝐚ᵀ𝔾𝐛)𝟙":
    let differing = countCellsDiffering(
      constructDotByMetric(CAYLEYS_EXOMORPHISM_METRIC.anti, Basis.scalarAnti),
      CAYLEYS_DOT.anti,
    )
    check differing == 0  # 𝐚 ∘ 𝐛 = (𝐚ᵀ𝔾𝐛)𝟙, as doc of ∘ gives it


  test "Antidot equals weight expansion at equal grades":
    let differing = countCellsDiffering(
      constructInner(CAYLEYS_INTERIOR.base.weight.right),
      CAYLEYS_DOT.anti,
    )
    check differing == 0  # 𝐚 ∘ 𝐛 = 𝐚 ∧ 𝐛☆ where gr 𝐚 = gr 𝐛


  test "Antidot equals antitranswedge at equal grades":
    let differing = countCellsDiffering(
      constructProductInteriorDirect(CAYLEYS_WEDGES_TRANS.anti, Spatiality.Anti, as_inner = true),
      CAYLEYS_DOT.anti,
    )
    check differing == 0  # 𝐚 ∘ 𝐛 = 𝐚 ⩔ₖ 𝐛 where k = n − gr 𝐚 = n − gr 𝐛


  test "Geometric product equals signed sum of transwedge orders":
    let differing = countCellsDiffering(
      constructProductGeometricBySum(Spatiality.Base),
      CAYLEYS_WEDGE_DOT.base,
    )
    check differing == 0  # 𝐚 ⟑ 𝐛 = Σ (−1)^(k(k−1)/2) 𝐚 ⩓ₖ 𝐛


  test "Geometric antiproduct equals signed sum of antitranswedge orders":
    let differing = countCellsDiffering(
      constructProductGeometricBySum(Spatiality.Anti),
      CAYLEYS_WEDGE_DOT.anti,
    )
    check differing == 0  # 𝐚 ⟇ 𝐛 = Σ (−1)^(k(k−1)/2) 𝐚 ⩔ₖ 𝐛


  test "Geometric antiproduct equals conjugate of geometric product":
    let differing = countCellsDiffering(
      CAYLEYS_WEDGE_DOT.base.constructConjugate,
      CAYLEYS_WEDGE_DOT.anti,
    )
    check differing == 0  # figure 2.16


  test "Geometric antiproduct equals signed sum of direct antitranswedge":
    let differing = countCellsDiffering(
      constructProductGeometricBySum(Spatiality.Anti, as_direct = true),
      CAYLEYS_WEDGE_DOT.anti,
    )
    check differing == 0  # 𝐚 ⟇ 𝐛 = Σ (−1)^(k(k−1)/2) 𝐚 ⩔ₖ 𝐛, with ⩔ₖ by direct sum


  test "Squared norms equal each part times itself":
    let differing = countCellsDiffering(constructNormsSquaredByPart(), CAYLEYS_NORM_SQUARED)
    check differing == 0  # ‖𝐮‖●² = 𝐮●ᵀ𝐮●, as for ○, ■ and □


  test "Squared norms equal dot and antidot of operand with itself in RGA":
    when IS_CONFORMAL: skip()  # CGA dot pairs 𝐞ᵒ with 𝐞∞, so it holds cells off diagonal.
    else:
      let
        differing_bulk = countCellsDiffering(CAYLEYS_DOT.base, CAYLEYS_NORM_SQUARED.bulk.round)
        differing_weight = countCellsDiffering(CAYLEYS_DOT.anti, CAYLEYS_NORM_SQUARED.weight.round)
      check differing_bulk == 0  # figure 2.16, ‖𝐮‖●² = 𝐮 ∙ 𝐮
      check differing_weight == 0  # figure 2.16, ‖𝐮‖○² = 𝐮 ∘ 𝐮


  test "Squared radius norm equals antidot in CGA":
    when IS_RIGID: skip()  # RGA holds no round object, so no radius norm.
    else:
      let differing = countCellsDiffering(CAYLEYS_DOT.anti, CAYLEYS_NORM_SQUARED_RADIUS)
      check differing == 0  # ‖𝐮‖⊘² = 𝐮 ∘ 𝐮


  test "Squared radius norm equals antidot filtered to antiscalar in CGA":
    when IS_RIGID: skip()  # RGA holds no round object, so no radius norm.
    else:
      let differing = block:
        var cayley = CAYLEYS_DOT.anti
        cayley.filterGrades(products = @[Grade.high])
        countCellsDiffering(cayley, CAYLEYS_NORM_SQUARED_RADIUS)
      check differing == 0  # ‖𝐮‖⊘² = 𝐮 ∘ 𝐮, kept where it lands on 𝟙


  test "Reverse equals vector factors wedged in reverse order":
    let differing = countCellsDiffering(constructReverseByWedge(), CAYLEYS_REVERSE.base)
    check differing == 0  # figure 2.16, 𝐮˜ = (−1)^(k(k−1)/2) 𝐮 where k = gr 𝐮


  test "Antireverse equals conjugate of reverse":
    let differing = countCellsDiffering(
      CAYLEYS_REVERSE.base.constructConjugate,
      CAYLEYS_REVERSE.anti,
    )
    check differing == 0  # figure 2.16


  test "Antireverse equals sign by antigrade":
    let differing = countCellsDiffering(
      constructReverseDirect(Spatiality.Anti),
      CAYLEYS_REVERSE.anti,
    )
    check differing == 0  # 𝐮̰ = (−1)^(k(k−1)/2) 𝐮 where k = n − gr 𝐮


  test "Attitude equals antiwedge with horizon":
    let differing = countCellsDiffering(
      constructMapByConstant(CAYLEYS_WEDGE.anti, Basis.horizon),
      CAYLEY_ATTITUDE,
    )
    check differing == 0  # 2.73


  test "Attitude equals filtered and sliced antiwedge":
    let differing = block:
      var cayley = CAYLEYS_WEDGE.anti
      cayley.filterBases(operands_n = @[Basis.horizon.basis])
      if Basis.horizon.is_negated: cayley.negate()
      countCellsDiffering(cayley.slice(Basis.horizon.basis, Chirality.Right), CAYLEY_ATTITUDE)
    check differing == 0  # 𝐮⊖ = 𝐮 ∨ 𝐞̄ᵒ, by filter, negate and slice


  test "Carrier equals wedge with 𝐞∞ in CGA":
    when IS_RIGID: skip()  # RGA holds no 𝐞∞, so no carrier.
    else:
      let differing = countCellsDiffering(
        constructMapByConstant(CAYLEYS_WEDGE.base, Basis.infinity.toSigned),
        CAYLEY_CARRIER,
      )
      check differing == 0  # 𝐮⊟ = 𝐮 ∧ 𝐞∞
```
