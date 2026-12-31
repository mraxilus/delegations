## Derive multivector lower bound: arithmetic dense operation must spend, from axioms alone.
##   Each operation carries two lower bounds, and library stands above both. Multivector
##   lower bound is this one. It is what algebra demands of any implementation over dense
##   multivector. It is derived here and never measured. Type optimised lower bound is Lengyel's
##   typed reference, which is measured rather than derived. It needs representation
##   this one cannot reach.
##
##   Distance between them says how much of gap is representation. Rest is quality
##   of what generator emits. Work reaching first bound changes no type; work reaching
##   second changes every one.
##
##   Blades are bitmasks over dimensions. Metric is derived here rather than read from
##   library (Article II.8). Rigid algebra's last vector squares to zero, so its metric is
##   singular. Blade carrying that vector has no image. Conformal algebra pairs its last two
##   vectors off diagonal, so its metric is non-singular. Every blade there has image.
##
##   Cost: bound counts arithmetic that survives. It assumes no common subexpression is
##     shared between result coefficients. Geometric-algebra products share almost none, so bound
##     is tight for products. Where factoring would help, true minimum sits below it.
##   Cost: bound is derived, never measured, and record says so (Article VIII.1). What it
##     bounds is arithmetic and bytes moved, never time.

{.experimental: "strictFuncs".}

import std/options


type  # Define blade, algebra and shape of operation, and lower bound derived from them.
  Blade* = uint32
    ## Define basis blade as bitmask, i.e. bit `i` set where basis vector `i` is factor.
  Metric* = object  ## Define which algebra lower bound is derived for.
    dimensions*: int  ## Count basis vectors.
    is_conformal*: bool
      ## Mark conformal algebra, which pairs last two vectors; rigid algebra degenerates last one.
  Shape* {.pure.} = enum
    ## Define arithmetic shape of one operation, i.e. which rule derives its bound.
    Unknown  ## Mark shape with no rule derived yet; bound is absent rather than wrong.
    Wedge  ## Name exterior product over dense operands, i.e. terms whose factors are disjoint.
    Geometric
      ## Name geometric product over dense operands, i.e. terms whose shared factors have image.
    FormScalar  ## Name bilinear form landing in one coefficient, e.g. inner product.
    NormSquared  ## Name bilinear form of operand with itself, landing in one coefficient.
    Norm  ## Name squared norm and one root.
    NormPartSquared  ## Name sum of squares of one part's components, landing in one coefficient.
    NormPart  ## Name squared norm of one part and one root.
    Componentwise  ## Name coefficient-by-coefficient sum or difference.
    Permutation  ## Name sign change and reorder alone, i.e. no multiply and no add.
    Scale  ## Name scaling of every coefficient by one scalar.
    Unitize  ## Name norm of one part, one reciprocal, every coefficient scaled by it.
    ProductConstant
      ## Name product against constant carrying one unit component, i.e. signed reads.
    ContractBulk  ## Name antiwedge against bulk dual of second operand.
    ContractWeight  ## Name antiwedge against weight dual of second operand.
    ExpandBulk  ## Name wedge against bulk dual of second operand.
    ExpandWeight  ## Name wedge against weight dual of second operand.
    Support
      ## Name antiwedge of operand with wedge of origin against its weight dual, i.e.
      ##   `m ∨ (𝐞ₙ ∧ m☆)`.
      ##   Its count comes from one folded table rather than from sum of steps.
    SupportAnti
      ## Name wedge of operand with antiwedge of horizon against its bulk dual, i.e.
      ##   `m ∧ (𝐞̄ₙ ∨ m★)`.
      ##   Its count comes from one folded table.
    Center
      ## Name antiwedge of cocarrier with operand, i.e. `(m☆ ∧ 𝐞∞) ∨ m`, counted from one table.
    Container
      ## Name wedge of operand with weight dual of its carrier, i.e. `m ∧ (m ∧ 𝐞∞)☆`.
      ##   Counted from one folded table.
    JoinCarrier
      ## Name antiwedge of one operand with carrier of other, i.e. `t ∨ (m ∧ 𝐞∞)`.
      ##   Counted from one folded table; second step of partner.
  BoundLower* = object
    ## Define multivector lower bound of one operation, i.e. what algebra demands.
    is_derived*: bool
      ## Tell whether shape carries rule yet; where not, every count below is meaningless.
    is_chain*: bool
      ## Tell whether bound sums steps of library's own definition rather than one rule.
    multiplies*, adds*, divides*, roots*: int  ## Count arithmetic that survives.
    bytes_read*, bytes_written*: int
      ## Count bytes of operands read once, result written once; no fill, no copy, no intermediate.


func countCoefficients*(m: Metric): int =
  ## Count components dense multivector carries, i.e. 2 raised to dimensions.
  1 shl m.dimensions


func sizeOfMultivector*(m: Metric): int =
  ## Read bytes dense multivector occupies, at eight bytes for each component.
  8 * m.countCoefficients


func isNull*(m: Metric, index: int): bool =
  ## Read whether basis vector squares to zero and carries no metric image.
  ##   Rigid algebra degenerates its last vector. Conformal algebra pairs its last two off
  ##   diagonal. So neither is singular and metric stays invertible.
  not m.is_conformal and index == m.dimensions - 1


func isImaged*(m: Metric, b: Blade): bool =
  ## Read whether blade survives metric, i.e. whether every factor carries image.
  for i in 0..<m.dimensions:
    if ((b shr i) and 1) == 1 and m.isNull(i): return false
  true


func termsWedge*(m: Metric): int =
  ## Count terms exterior product spends, i.e. ordered pairs of blades sharing no factor.
  ##   Each dimension stands in one of three states for pair: in neither, in first, in
  ##   second. So count is three raised to dimensions, and metric never enters.
  result = 1
  for _ in 0..<m.dimensions: result *= 3


func termsGeometric*(m: Metric): int =
  ## Count terms geometric product spends, i.e. pairs whose shared factors carry image.
  ##   Dimension carrying image stands in four states for pair. Null dimension loses state
  ##   where both operands carry it, leaving three.
  result = 1
  for i in 0..<m.dimensions:
    result *= (if m.isNull(i): 3 else: 4)


func termsFormScalar*(m: Metric): int =
  ## Count terms bilinear form landing in one coefficient spends, i.e. blades carrying image.
  for b in 0..<m.countCoefficients:
    if m.isImaged(Blade(b)): inc result


func popcount(b: Blade): int =
  ## Count factors blade carries.
  var v = b
  while v != 0:
    result += int(v and 1)
    v = v shr 1


func bladeFull(m: Metric): Blade =
  ## Read blade carrying every factor, i.e. antiscalar.
  Blade((1 shl m.dimensions) - 1)


func origin(m: Metric): Blade =
  ## Read blade of origin vector: last in rigid algebra, second last in conformal.
  Blade(1) shl (if m.is_conformal: m.dimensions - 2 else: m.dimensions - 1)


func infinity(m: Metric): Blade =
  ## Read blade of vector at infinity, last in conformal algebra.
  Blade(1) shl (m.dimensions - 1)


func termsPart*(m: Metric): int =
  ## Count terms sum of squares over one part spends, i.e. blades of round bulk.
  ##   Rigid part splits by origin; conformal part splits by origin and infinity. Every part
  ##   holds as many blades, since toggling those factors maps one part onto other.
  let excluded = if m.is_conformal: m.origin or m.infinity else: m.origin
  for b in 0..<m.countCoefficients:
    if (Blade(b) and excluded) == 0: inc result


func bladeDual(m: Metric, b: Blade, as_weight: bool): Option[Blade] =
  ## Read blade dual of `b` lands on, sign aside, i.e. complement of its metric image.
  ##   Rigid metric keeps blade without null vector for bulk and blade with it for weight,
  ##   and drops other. Conformal metric swaps origin and infinity and drops nothing.
  if m.is_conformal:
    let (o, i) = (m.origin, m.infinity)
    var swapped = b and not (o or i)
    if (b and o) != 0: swapped = swapped or i
    if (b and i) != 0: swapped = swapped or o
    return some(m.bladeFull xor swapped)
  if m.isImaged(b) == as_weight: return none(Blade)
  some(m.bladeFull xor b)


func isWedgeNonzero(a, b: Blade): bool =
  ## Read whether wedge of two blades survives, i.e. no shared factor.
  (a and b) == 0


func isWedgeAntiNonzero(m: Metric; a, b: Blade): bool =
  ## Read whether antiwedge of two blades survives, i.e. factors cover every dimension.
  (a or b) == m.bladeFull


func image(m: Metric, shape: Shape, s: Blade): Option[Blade] =
  ## Read blade maps of compound definition send `s` to, or nothing where product dies.
  case shape
  of Shape.Support:  # 𝐞ₙ ∧ s☆
    let t = m.bladeDual(s, as_weight = true)
    if t.isNone or not isWedgeNonzero(m.origin, t.get): return none(Blade)
    some(m.origin or t.get)
  of Shape.SupportAnti:  # 𝐞̄ₙ ∨ s★
    let
      t = m.bladeDual(s, as_weight = false)
      horizon = m.bladeFull xor m.origin
    if t.isNone or not m.isWedgeAntiNonzero(horizon, t.get): return none(Blade)
    some(horizon and t.get)
  of Shape.Center:  # s☆ ∧ 𝐞∞
    let t = m.bladeDual(s, as_weight = true)
    if t.isNone or not isWedgeNonzero(t.get, m.infinity): return none(Blade)
    some(t.get or m.infinity)
  of Shape.Container:  # (s ∧ 𝐞∞)☆
    if not isWedgeNonzero(s, m.infinity): return none(Blade)
    m.bladeDual(s or m.infinity, as_weight = true)
  of Shape.JoinCarrier:  # s ∧ 𝐞∞
    if not isWedgeNonzero(s, m.infinity): return none(Blade)
    some(s or m.infinity)
  else:
    none(Blade)


func termsCompound*(m: Metric, shape: Shape): int =
  ## Count terms compound product spends once its maps fold into one table.
  ##   Map step (dual, constant product) is signed read. So table of product against mapped
  ##   operand holds one term per pair of blades whose product survives. It holds no other term.
  ##   Pairs give distinct products of two components. So count holds under same assumption
  ##   as primitives: no subexpression shared between coefficients.
  for raw in 0..<m.countCoefficients:
    let image = m.image(shape, Blade(raw))
    if image.isNone: continue
    for other in 0..<m.countCoefficients:
      let
        a = Blade(other)
        survives = case shape
          of Shape.Support, Shape.Center, Shape.JoinCarrier: m.isWedgeAntiNonzero(a, image.get)
          of Shape.SupportAnti, Shape.Container: isWedgeNonzero(a, image.get)
          else: false
      if survives: inc result


func termsProductDual*(m: Metric; as_weight, as_expand: bool): int =
  ## Count terms product against dual of second operand spends, in rigid algebra only.
  ##   Bulk dual drops blade carrying null vector, and weight dual keeps only that blade.
  ##   Antiwedge with dual of `n` needs first operand to contain `n`. Two raised to dimensions
  ##   less grade of `n` counts such blades. Wedge needs it contained in `n` instead, which
  ##   two raised to grade of `n` counts.
  for raw in 0..<m.countCoefficients:
    let
      n = Blade(raw)
      has_null = not m.isImaged(n)
    if has_null != as_weight: continue
    let grade = n.popcount
    result += 1 shl (if as_expand: grade else: m.dimensions - grade)


func boundLower*(shape: Shape, m: Metric, arity: range[1..2]): BoundLower =
  ## Derive multivector lower bound of one operation from its shape and algebra.
  ##   Dense operation needs no fill, no copy and no intermediate to be correct. So bytes
  ##   moved are operands read once and result written once.
  let size = m.sizeOfMultivector
  result.bytes_read = size * arity
  result.bytes_written = size
  result.is_derived = shape != Shape.Unknown

  case shape
  of Shape.Unknown:
    # No rule, so bytes moved are absent too rather than stated without ground.
    result.bytes_read = 0
    result.bytes_written = 0
  of Shape.Wedge:
    result.multiplies = m.termsWedge
    result.adds = m.termsWedge - m.countCoefficients
  of Shape.Geometric:
    result.multiplies = m.termsGeometric
    result.adds = m.termsGeometric - m.countCoefficients
  of Shape.FormScalar, Shape.NormSquared:
    result.multiplies = m.termsFormScalar
    result.adds = m.termsFormScalar - 1
    result.bytes_written = 8
  of Shape.Norm:
    result.multiplies = m.termsFormScalar
    result.adds = m.termsFormScalar - 1
    result.roots = 1
    result.bytes_written = 8
  of Shape.NormPartSquared:
    result.multiplies = m.termsPart
    result.adds = m.termsPart - 1
    result.bytes_written = 8
  of Shape.NormPart:
    result.multiplies = m.termsPart
    result.adds = m.termsPart - 1
    result.roots = 1
    result.bytes_written = 8
  of Shape.Componentwise:
    result.adds = m.countCoefficients
  of Shape.Permutation:
    discard
  of Shape.Scale:
    result.multiplies = m.countCoefficients
    result.bytes_read = size + 8
  of Shape.Unitize:
    # Norm of one part, one reciprocal, then every coefficient times that reciprocal.
    result.multiplies = m.termsPart + m.countCoefficients
    result.adds = m.termsPart - 1
    result.roots = 1
    result.divides = 1
  of Shape.ProductConstant:
    # Constant carries one unit component, so every surviving term is signed read.
    discard
  of Shape.ContractBulk, Shape.ContractWeight, Shape.ExpandBulk, Shape.ExpandWeight:
    # Rigid metric drops blade carrying null vector under one dual and keeps only it under
    #   other. So pairs thin out by grade. Conformal metric is non-singular. So each dual is
    #   signed permutation of every blade and product keeps every cell of wedge.
    if m.is_conformal:
      result.multiplies = m.termsWedge
      result.adds = m.termsWedge - m.countCoefficients
    else:
      let
        as_weight = shape in {Shape.ContractWeight, Shape.ExpandWeight}
        as_expand = shape in {Shape.ExpandBulk, Shape.ExpandWeight}
      result.multiplies = m.termsProductDual(as_weight, as_expand)
      result.adds = max(0, result.multiplies - m.countCoefficients)
  of Shape.Support, Shape.SupportAnti, Shape.Center, Shape.Container, Shape.JoinCarrier:
    # Maps of definition fold into one table read against operand twice; count its cells.
    result.multiplies = m.termsCompound(shape)
    result.adds = max(0, result.multiplies - m.countCoefficients)


func boundLowerOfChain*(parts: openArray[Shape], m: Metric, arity: range[1..2]): BoundLower =
  ## Add what each step of operation's own definition demands, where library composes it.
  ##   Arithmetic is sum over steps, and step carrying no rule adds nothing. Chain needs no
  ##   intermediate in memory to be correct. So bytes moved stay operands read once and
  ##   final result written once.
  ##
  ##   Cost: sum is estimate of chain, and never proved minimum. Specialised routine may
  ##     share subexpression between steps, or reach same answer by shorter route. So true
  ##     minimum sits below this. Record marks every such bound (Article VIII.1).
  var is_any_derived = false
  for part in parts:
    let b = boundLower(part, m, arity)
    if not b.is_derived: continue
    is_any_derived = true
    result.multiplies += b.multiplies
    result.adds += b.adds
    result.divides += b.divides
    result.roots += b.roots
    result.bytes_written = b.bytes_written
  if not is_any_derived: return BoundLower()
  result.is_derived = true
  result.is_chain = true
  result.bytes_read = m.sizeOfMultivector * arity


func bytesMoved*(b: BoundLower): int =
  ## Read bytes bound moves, i.e. operands read plus result written.
  b.bytes_read + b.bytes_written
