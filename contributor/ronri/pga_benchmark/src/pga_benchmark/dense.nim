## Generate dense form of every general measurand: straight-line code over dense multivector.
##   Dense form is what careful hand writes over dense multivector:
##     - each result coefficient assigned once as sum of its terms;
##     - no zero fill, no intermediate multivector, no call.
##     Its time is what general row of docket is measured against, as reference is for typed row.
##   Generator evaluates each operation symbolically at compile time over library's own Cayley
##     tables. Coefficient is polynomial over operand components. Sign map composes for free,
##     product multiplies polynomials, and like terms combine. Operand that is already product
##     becomes scalar temporaries first. So chain spends sum of its steps, as its bound does.
##     Operand that is only map of another folds into product, as compound product's bound does.
##
##   Cost: tables are library's, so dense form shares any sign library gets wrong. Chapter
##     and wiki suites hold library to reference. Suite `Internal: Dense forms` holds dense
##     form to library.
##   Cost: generation walks every cell of every table in compile-time VM; seconds at 5D.
##   Cost: measurand without recipe here fails build, so new general row brings its own.

{.experimental: "strictFuncs".}

import std/[algorithm, macros, math, sequtils]

import pga
import pga/[algebra {.all.}, cayleys {.all.}, multivectors]

import ./[catalogue, kinds]


type  # Define terms of symbolic multivector, and state of its generation.
  Factor = tuple[source, index: int]
    ## Define one factor of term: operand or temporary, and its index.
    ##   Source `m` is 0, `n` is 1, and temporaries are 2 on.
    ##   Index below zero reads source whole, as scalar operand or scalar temporary.
  Term = object  ## Define one term of coefficient: coefficient times product of factors.
    coefficient: float
    factors: seq[Factor]
  Sums = array[Basis, seq[Term]]
    ## Define multivector symbolically: each coefficient is sum of its terms.
  Emitter = object  ## Define generation state: statements so far, and source next temporary takes.
    statements: NimNode
    source_next: int


const  # Number sources of factors, and bound coefficient below which term vanishes.
  SOURCE_M = 0  ## Name source of first operand.
  SOURCE_N = 1  ## Name source of second operand.
  INDEX_WHOLE = -1  ## Mark index that reads source whole, as scalar.
  TOLERANCE_COEFFICIENT = 1e-12
    ## Bound coefficient below which combined term vanishes.
    ##   Each term starts from 1 or sign of table, so every sum is whole, and any bound under 1
    ##     serves.



#[ Polynomials ]#

func operand(source: int): Sums =
  ## Read operand whole, each coefficient one term of itself.
  for b in Basis: result[b] = @[Term(coefficient: 1.0, factors: @[(source, ord(b))])]


func operandScalar(source: int): Sums =
  ## Read scalar operand or temporary as multivector carrying it in scalar coefficient.
  result[Basis.scalar] = @[Term(coefficient: 1.0, factors: @[(source, INDEX_WHOLE)])]


func constant(b: Basis, coefficient = 1.0): Sums =
  ## Read unit constant on one basis element, signed.
  result[b] = @[Term(coefficient: coefficient, factors: @[])]


func degree(sums: Sums): int =
  ## Read greatest count of factors any term carries.
  for terms in sums:
    for term in terms: result = max(result, term.factors.len)


func combined(terms: seq[Term]): seq[Term] =
  ## Combine terms whose factors agree, in sorted order, and drop those that cancel.
  var sorted = terms
  for term in sorted.mitems: term.factors.sort
  sorted.sort(proc (left, right: Term): int = cmp($left.factors, $right.factors))
  for term in sorted:
    if result.len > 0 and result[^1].factors == term.factors:
      result[^1].coefficient += term.coefficient
    else:
      result.add term
  result = result.filterIt(abs(it.coefficient) > TOLERANCE_COEFFICIENT)


func negated(sums: Sums): Sums =
  ## Negate every term.
  for b in Basis:
    for term in sums[b]:
      result[b].add Term(coefficient: -term.coefficient, factors: term.factors)


func summed(left, right: Sums; is_difference = false): Sums =
  ## Add or subtract coefficient by coefficient.
  let other = if is_difference: right.negated else: right
  for b in Basis: result[b] = combined(left[b] & other[b])


func mapped(sums: Sums, cayley: Cayley1D): Sums =
  ## Send each coefficient where one-dimensional table sends its basis element, signed.
  ##   Cell of several terms sends coefficient to each.
  for b in Basis:
    for destination in cayley[b]:
      for term in sums[b]:
        result[destination.basis].add Term(
          coefficient: if destination.is_negated: -term.coefficient else: term.coefficient,
          factors: term.factors,
        )


func selected(sums: Sums, grade: Grade): Sums =
  ## Keep coefficients of one grade, and drop rest.
  for b in LUT_BASES_BY_GRADE[grade]: result[b] = sums[b]



#[ Emission ]#

func nodeFactor(factor: Factor, is_scalar_m: bool): NimNode =
  ## Spell one factor: operand coefficient, scalar operand or temporary.
  let name = case factor.source
    of SOURCE_M: "m"
    of SOURCE_N: "n"
    else: "t" & $factor.source
  if factor.index == INDEX_WHOLE or (factor.source == SOURCE_M and is_scalar_m): return ident(name)
  if factor.source > SOURCE_N: return ident(name & "_" & $factor.index)
  nnkBracketExpr.newTree(ident(name), newCall(bindSym"Basis", newLit(factor.index)))


func nodeSum(terms: seq[Term], is_scalar_m = false): NimNode =
  ## Spell sum of terms, sign folded into add or subtract; zero where none.
  if terms.len == 0: return newLit(0.0)
  for index, term in terms:
    var product: NimNode = nil
    let size = abs(term.coefficient)
    if abs(size - 1.0) > TOLERANCE_COEFFICIENT or term.factors.len == 0:
      product = newLit(size)
    for factor in term.factors:
      let node = nodeFactor(factor, is_scalar_m)
      product = if product.isNil: node else: infix(product, "*", node)
    let is_negative = term.coefficient < 0
    result =
      if index == 0: (if is_negative: prefix(product, "-") else: product)
      else: infix(result, if is_negative: "-" else: "+", product)


func temporaries(emitter: var Emitter, sums: Sums): Sums =
  ## Bind each non-empty coefficient to scalar temporary, so later product reads it as one factor.
  let source = emitter.source_next
  inc emitter.source_next
  for b in Basis:
    if sums[b].len == 0: continue
    emitter.statements.add newLetStmt(ident("t" & $source & "_" & $ord(b)), nodeSum(sums[b]))
    result[b] = @[Term(coefficient: 1.0, factors: @[(source, ord(b))])]


func bindScalar(emitter: var Emitter, value: NimNode): int =
  ## Bind scalar expression to temporary, and read its source.
  result = emitter.source_next
  inc emitter.source_next
  emitter.statements.add newLetStmt(ident("t" & $result), value)


func product(emitter: var Emitter; left, right: Sums; cayley: Cayley2D): Sums =
  ## Multiply through two-dimensional table; operand already product binds temporaries first.
  let
    bound_left = if left.degree > 1: emitter.temporaries(left) else: left
    bound_right = if right.degree > 1: emitter.temporaries(right) else: right
  for a in Basis:
    if bound_left[a].len == 0: continue
    for b in Basis:
      if bound_right[b].len == 0: continue
      for destination in cayley[a][b]:
        let sign = if destination.is_negated: -1.0 else: 1.0
        for x in bound_left[a]:
          for y in bound_right[b]:
            result[destination.basis].add Term(
              coefficient: sign * x.coefficient * y.coefficient,
              factors: x.factors & y.factors,
            )
  for b in Basis: result[b] = combined(result[b])


func root(terms: seq[Term]): NimNode =
  ## Spell square root of one coefficient's sum.
  newCall(bindSym"sqrt", nodeSum(terms))



#[ Recipes ]#

func recipe(emitter: var Emitter; id: string; m, n: Sums): Sums =
  ## Evaluate measurand symbolically, as library defines it, from its tables.

  func norm(emitter: var Emitter, m: Sums, cayley: Cayley2D, b: Basis): Sums =
    ## Read root of one coefficient of operand's product with itself, in that coefficient alone.
    let root = emitter.bindScalar(root(emitter.product(m, m, cayley)[b]))
    result[b] = @[Term(coefficient: 1.0, factors: @[(root, INDEX_WHOLE)])]

  func unitized(emitter: var Emitter, m: Sums, cayley: Cayley2D, b: Basis): Sums =
    ## Scale operand by reciprocal of root of one coefficient of its product with itself.
    ##   Leave operand unscaled where that root is zero.
    let
      root = ident("t" & $emitter.bindScalar(root(emitter.product(m, m, cayley)[b])))
      reciprocal = emitter.bindScalar(quote do:
        if `root` != 0: 1.0 / `root` else: 1.0)
    for a in Basis:
      for term in m[a]:
        result[a].add Term(
          coefficient: term.coefficient,
          factors: term.factors & @[(reciprocal, INDEX_WHOLE)],
        )

  func container(emitter: var Emitter, m: Sums): Sums =
    ## Read container, i.e. `m ∧ (m⊟)☆`.
    when IS_CONFORMAL:
      emitter.product(
        m,
        m.mapped(CAYLEY_CARRIER).mapped(CAYLEYS_DUAL.anti.right),
        CAYLEYS_WEDGE.base,
      )
    else: m

  func cocarrier(emitter: var Emitter, m: Sums): Sums =
    ## Read cocarrier, i.e. `m☆ ∧ 𝐞∞`.
    when IS_CONFORMAL:
      emitter.product(
        m.mapped(CAYLEYS_DUAL.anti.right),
        constant(Basis.infinity),
        CAYLEYS_WEDGE.base,
      )
    else: m

  case id
  of "wedge": emitter.product(m, n, CAYLEYS_WEDGE.base)
  of "wedge_anti": emitter.product(m, n, CAYLEYS_WEDGE.anti)
  of "wedge_dot": emitter.product(m, n, CAYLEYS_WEDGE_DOT.base)
  of "wedge_dot_anti": emitter.product(m, n, CAYLEYS_WEDGE_DOT.anti)
  of "dot": emitter.product(m, n, CAYLEYS_DOT.base)
  of "dot_anti": emitter.product(m, n, CAYLEYS_DOT.anti)
  of "contract_bulk": emitter.product(m, n, CAYLEYS_INTERIOR.anti.bulk.right)
  of "contract_weight": emitter.product(m, n, CAYLEYS_INTERIOR.anti.weight.right)
  of "expand_bulk": emitter.product(m, n, CAYLEYS_INTERIOR.base.bulk.right)
  of "expand_weight": emitter.product(m, n, CAYLEYS_INTERIOR.base.weight.right)
  of "add": summed(m, n)
  of "subtract": summed(m, n, is_difference = true)
  of "project_central":
    emitter.product(n, emitter.product(m, n, CAYLEYS_INTERIOR.base.bulk.right), CAYLEYS_WEDGE.anti)
  of "project_central_anti":
    emitter.product(n, emitter.product(m, n, CAYLEYS_INTERIOR.anti.bulk.right), CAYLEYS_WEDGE.base)
  of "project_orthogonal":
    let expansion = emitter.product(m, n, CAYLEYS_INTERIOR.base.weight.right)
    emitter.product(n, expansion, CAYLEYS_WEDGE.anti)
  of "project_orthogonal_anti":
    let contraction = emitter.product(m, n, CAYLEYS_INTERIOR.anti.weight.right)
    emitter.product(n, contraction, CAYLEYS_WEDGE.base)
  of "scale":
    var scale: Cayley2D
    for b in Basis: scale[Basis.scalar][b] = @[BasisSigned(basis: b)]
    emitter.product(m, n, scale)
  of "bulk": m.mapped(CAYLEYS_PARTS.bulk.round)
  of "weight": m.mapped(CAYLEYS_PARTS.weight.round)
  of "complement_right": m.mapped(CAYLEYS_COMPLEMENT.right)
  of "complement_left": m.mapped(CAYLEYS_COMPLEMENT.left)
  of "reverse": m.mapped(CAYLEYS_REVERSE.base)
  of "reverse_anti": m.mapped(CAYLEYS_REVERSE.anti)
  of "dual_bulk": m.mapped(CAYLEYS_DUAL.base.right)
  of "dual_weight": m.mapped(CAYLEYS_DUAL.anti.right)
  of "negate": m.negated
  of "norm_bulk_squared": emitter.product(m, m, CAYLEYS_NORM_SQUARED.bulk.round)
  of "norm_weight_squared": emitter.product(m, m, CAYLEYS_NORM_SQUARED.weight.round)
  of "norm_bulk": emitter.norm(m, CAYLEYS_NORM_SQUARED.bulk.round, Basis.scalar)
  of "norm_weight": emitter.norm(m, CAYLEYS_NORM_SQUARED.weight.round, Basis.scalarAnti)
  of "norm":
    when IS_RIGID:
      summed(
        emitter.norm(m, CAYLEYS_NORM_SQUARED.bulk.round, Basis.scalar),
        emitter.norm(m, CAYLEYS_NORM_SQUARED.weight.round, Basis.scalarAnti),
      )
    else:
      summed(
        emitter.norm(m, CAYLEYS_NORM_SQUARED.bulk.flat, Basis.scalar),
        emitter.norm(m, CAYLEYS_NORM_SQUARED.weight.flat, Basis.scalarAnti),
      )
  of "normalize_bulk": emitter.unitized(m, CAYLEYS_NORM_SQUARED.bulk.round, Basis.scalar)
  of "normalize_weight", "unitize":
    emitter.unitized(m, CAYLEYS_NORM_SQUARED.weight.round, Basis.scalarAnti)
  of "attitude": m.mapped(CAYLEY_ATTITUDE)
  of "select_grade": m.selected(Grade(1))
  of "select_grade_anti": m.selected(GradeAnti(1).toBase)
  else:
    when IS_RIGID:
      case id
      of "support":
        let origin = constant(Basis.origin)
        emitter.product(
          m,
          emitter.product(origin, m.mapped(CAYLEYS_DUAL.anti.right), CAYLEYS_WEDGE.base),
          CAYLEYS_WEDGE.anti,
        )
      of "support_anti":
        let horizon = constant(Basis.horizon.basis,
          if Basis.horizon.is_negated: -1.0 else: 1.0)
        emitter.product(
          m,
          emitter.product(horizon, m.mapped(CAYLEYS_DUAL.base.right), CAYLEYS_WEDGE.anti),
          CAYLEYS_WEDGE.base,
        )
      else: raiseAssert("No dense form for `" & id & "`.")
    else:
      case id
      of "bulk_flat": m.mapped(CAYLEYS_PARTS.bulk.flat)
      of "weight_flat": m.mapped(CAYLEYS_PARTS.weight.flat)
      of "norm_bulk_flat": emitter.norm(m, CAYLEYS_NORM_SQUARED.bulk.flat, Basis.scalar)
      of "norm_weight_flat":
        emitter.norm(m, CAYLEYS_NORM_SQUARED.weight.flat, Basis.scalarAnti)
      of "norm_bulk_flat_squared": emitter.product(m, m, CAYLEYS_NORM_SQUARED.bulk.flat)
      of "norm_weight_flat_squared": emitter.product(m, m, CAYLEYS_NORM_SQUARED.weight.flat)
      of "norm_radius": emitter.norm(m, CAYLEYS_NORM_SQUARED_RADIUS, Basis.scalarAnti)
      of "norm_radius_squared": emitter.product(m, m, CAYLEYS_NORM_SQUARED_RADIUS)
      of "carrier": m.mapped(CAYLEY_CARRIER)
      of "carrier_co": emitter.cocarrier(m)
      of "center": emitter.product(emitter.cocarrier(m), m, CAYLEYS_WEDGE.anti)
      of "container": emitter.container(m)
      of "partner":
        emitter.product(
          emitter.container(m.mapped(CAYLEYS_DUAL.anti.right)),
          m.mapped(CAYLEY_CARRIER),
          CAYLEYS_WEDGE.anti,
        )
      else: raiseAssert("No dense form for `" & id & "`.")



#[ Functions ]#

func basesHeld[B: static Bases](
  t: typedesc[MultivectorOf[B]]
): Bases {.used.} =  # Used in forms that `defineFormsDense` emits.
  ## Read bases multivector type holds; read by `defineFormsDense`'s emitted forms.
  B


macro defineFormsDense*(): untyped =
  ## Define one dense form per general measurand, named by `nameDense`.
  ##   Form returns type library expression returns, so norm returns `MultivectorScalars` as
  ##     library's does. It writes each coefficient that type holds, and no other.
  ##   Partner carries sign of its operand's grade, as library's does. Grade is read as
  ##   library reads it, from first component beyond tolerance. Sign flips, never scales.
  result = newStmtList()
  for p in CATALOGUE:
    if p.reference.len > 0: continue
    let
      name = ident(p.nameDense)
      (m, n) = (ident"m", ident"n")
      is_scalar_m = p.operands[0] == Kind.Scalar
    if p.id == "select_part":
      let body = parseExpr(p.expression)
      result.add quote do:
        func `name`*(`m`: Multivector): float {.inline.} = `body`
      continue
    var emitter = Emitter(statements: newStmtList(), source_next: SOURCE_N + 1)
    let
      sums_m = if is_scalar_m: operandScalar(SOURCE_M) else: operand(SOURCE_M)
      sums = emitter.recipe(p.id, sums_m, operand(SOURCE_N))
      is_partner = p.id == "partner"
    var body = emitter.statements
    let is_negated = ident"is_negated"  # plain ident, since `quote` hides names it declares
    if is_partner:
      # Scan unrolled at build: loop over `Basis` guards its counter against overflow in
      #   release build. Partner then checks error flag that dense form never raises.
      var scan = nnkIfExpr.newTree()
      for b in Basis:
        let component = nnkBracketExpr.newTree(m, newCall(bindSym"Basis", newLit(ord(b))))
        scan.add nnkElifExpr.newTree(
          quote do: `component` > TOLERANCE_ABS or `component` < -TOLERANCE_ABS,
          newLit(int(b.grade) mod 2 == 0),
        )
      scan.add nnkElseExpr.newTree(newLit(true))  # zero reads as grade 0, as library reads it
      body.add newLetStmt(is_negated, scan)
    for b in Basis:
      let
        basis = newCall(bindSym"Basis", newLit(ord(b)))
        target = nnkBracketExpr.newTree(ident"result", basis)
        message = newLit(
          "Dense form of `" & p.id & "` sums coefficient its type lacks; got `" & $b & "`."
        )
      var assignments = newStmtList()
      if is_partner and sums[b].len > 0:
        # Sum bound once and flipped after, since select over two sums spells each twice.
        let value = ident("value_" & $ord(b))
        assignments.add newLetStmt(value, nodeSum(sums[b], is_scalar_m))
        assignments.add newAssignment(target, quote do: (if `is_negated`: -`value` else: `value`))
      else:
        assignments.add newAssignment(target, nodeSum(sums[b], is_scalar_m))
      # Coefficient type lacks is skipped where it sums nothing, and fails build where it sums
      # terms.
      let otherwise =
        if sums[b].len == 0: newStmtList(nnkDiscardStmt.newTree(newEmptyNode()))
        else: quote do: {.error: `message`.}
      body.add nnkWhenStmt.newTree(
        nnkElifBranch.newTree(
          quote do: `basis` in basesHeld(typeof(result)),
          assignments,
        ),
        nnkElse.newTree(otherwise),
      )
    let
      type_m = if is_scalar_m: ident"float" else: ident"Multivector"
      returned = newCall(ident"typeof", parseExpr(p.expression))
    result.add(
      if p.arity == 2:
        quote do:
          func `name`*(`m`: `type_m`, `n`: Multivector): `returned` {.inline, noinit.} =
            `body`
      else:
        quote do:
          func `name`*(`m`: Multivector): `returned` {.inline, noinit.} =
            `body`
    )


defineFormsDense()
