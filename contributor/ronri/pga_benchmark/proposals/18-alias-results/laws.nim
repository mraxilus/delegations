## Hold that each alias returns result of its operator itself, on both backends (`alias-results`).
##   Evaluation compiles this against changed library at each algebra its claims name.
##     It compiles for C, and for Node.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Laws, for each alias of `pga.nim` that algebra of this build holds:
##     - alias is function of its own types, so code binds it and calls it as value;
##     - alias takes each argument by name of its parameter;
##     - alias gives each coefficient that its operator gives, with no tolerance;
##     - alias gives same coefficients at compile time, where no JS runs;
##     - result of alias shares no array with operand, so write to one leaves other;
##     - on JS backend, alias calls `nimCopy` as often as its operator does, and builds as many
##       arrays of coefficients.
##   Macro also refuses each body that is more or other than call of one operator.
##     Such alias could give its operand, or lose statement on JS.
##   `normCenter` still fails with its TODO, as at pin.
##   `selectElement` gives one number, so first three laws hold it alone.
##   Each alias of multivectors alone reads `SAMPLES` seeded elements, every coefficient drawn.
##     `partner` reads k-vectors in their place, since it takes no mixed element.
##     Alias that takes scalar, basis or grade reads one element, at each such value listed.
##   At pin, last law fails: each alias copies its result twice, and builds one more array.
##   Counter of copies mirrors that of `copies.nim` in P14 and P17; fix to one reaches each.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, strformat]

import pga
import pga/emitters


type  # Name costs of one call, and type of each kind of alias.
  Costs = tuple[copies, arrays: int]
    ## Define what one call costs on JS backend: `nimCopy` calls, and arrays of coefficients built.
    ##   Both stay zero on C.
  Unary[T] = proc (m: Multivector): T {.gcsafe, inline, noSideEffect.}
  Binary[A, B, T] = proc (a: A, b: B): T {.gcsafe, inline, noSideEffect.}

const  # Fix seed, samples, and elements read at compile time.
  SEED = 0  ## Fix seed of sample generator, so every run reads same elements.
  SAMPLES = 32  ## Count elements that each alias of multivectors alone reads.
  SCALARS = [Coefficient(0), 1, -2.5]  ## List scalars that sums and products take.
  GRADES = block:  # List each grade, for alias that selects one.
    var grades: array[DIMENSIONS + 1, Grade]
    for i in 0..DIMENSIONS: grades[i] = Grade(i)
    grades
  GRADES_ANTI = block:  # List each antigrade, for alias that selects one.
    var grades: array[DIMENSIONS + 1, GradeAnti]
    for i in 0..DIMENSIONS: grades[i] = GradeAnti(i)
    grades
  LEFT = block:  # Give each basis coefficient of its own.
    var m: Multivector
    for b in Basis: m[b] = Coefficient(ord(b) + 1)
    m
  RIGHT = block:  # Give each basis other coefficient than `LEFT` does, and other sign to half.
    var m: Multivector
    for b in Basis: m[b] = Coefficient(if ord(b) mod 2 == 0: ord(b) + 3 else: -2*ord(b))
    m
  VECTOR = block:  # Keep one grade of `LEFT`, for alias that takes no mixed element.
    var m: Multivector
    for b in Basis:
      if b.grade == Grade(2): m[b] = LEFT[b]
    m

var  # Count what each call does; mutable, since call under test adds to them.
  COPIES {.exportc: "copiesCounted".}: int  ## Count `nimCopy` calls.
  ARRAYS {.exportc: "arraysCounted".}: int  ## Count arrays of coefficients built.
  HELD = 0  ## Count aliases held.

when defined(js):
  {.emit: """
  if (typeof nimCopy === "function") {
    var nimCopyCounted = nimCopy;
    nimCopy = function(dest, src, ti) { copiesCounted += 1; return nimCopyCounted(dest, src, ti); };
  }
  var Float64ArrayCounted = Float64Array;
  Float64Array = function(size) { arraysCounted += 1; return new Float64ArrayCounted(size); };
  """.}



#[ Laws ]#

func isSame(m, n: Coefficient): bool = m == n or (m != m and n != n)
  ## Tell whether two coefficients are equal with no tolerance, or both NaN.
  ##   Radius norm of mixed element takes root of negative, so it is NaN on both sides.


func isSame[B: static Bases](m, n: MultivectorOf[B]): bool =
  ## Tell whether each coefficient of two multivectors is same.
  for b in B:
    if not isSame(m[b], n[b]): return false
  true


when defined(js):
  func isShared[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): bool {.
    importjs: "(#.elements === #.elements)"
  .}  ## Tell whether two multivectors hold one array of coefficients.
else:
  func isShared[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): bool = false
    ## Tell that two multivectors hold two arrays, since C returns each by value.


proc holdCosts(label: string, given, expected: Costs) =
  ## Hold costs of alias to costs of its operator.
  doAssert given == expected, &"Costs of operator, `{expected}`; got `{given}` for `{label}`."


template hold(label: string, call, operation: untyped) =
  ## Hold one call of alias to its operator: value, arrays, and costs.
  block:
    COPIES = 0
    ARRAYS = 0
    let
      given = call
      costs = (copies: COPIES, arrays: ARRAYS)
    COPIES = 0
    ARRAYS = 0
    let
      expected = operation
      costs_operator = (copies: COPIES, arrays: ARRAYS)
    doAssert isSame(given, expected), "Value of operator; got other for `" & label & "`."
    when given isnot Coefficient:
      doAssert not isShared(given, m), "Array of its own; got that of operand for `" & label & "`."
      holdCosts(label, costs, costs_operator)


template holdStatic(label: string, call, operation: untyped) =
  ## Hold one call of alias to its operator at compile time.
  block:
    const
      given = call
      expected = operation
    doAssert isSame(given, expected), "Value of operator at compile time; got other for `" &
      label & "`."


template holdUnary(alias: untyped, T: typedesc, element, operation: untyped) =
  ## Hold alias of one operand on each sample; operation names operand `m`.
  ##   Compile time reads `element` alone.
  block:
    let function: Unary[T] = alias
    for i in 0..<SAMPLES:
      template m: untyped {.inject.} = elements[i]
      hold(astToStr(alias), function(m), operation)
  block:
    template m: untyped {.inject.} = element
    holdStatic(astToStr(alias), alias(m = element), operation)
  HELD.inc


template holdUnary(alias: untyped, T: typedesc, operation: untyped) =
  ## Hold alias of one operand that takes mixed element, so compile time reads `LEFT`.
  holdUnary(alias, T, LEFT, operation)


template holdBinary(alias, operation: untyped) =
  ## Hold alias of two operands on pairs of samples; operation names them `m` and `n`.
  block:
    let function: Binary[Multivector, Multivector, Multivector] = alias
    for i in 0..<SAMPLES:
      template m: untyped {.inject.} = elements[i]
      template n: untyped {.inject.} = elements[SAMPLES-1-i]
      hold(astToStr(alias), function(m, n), operation)
  block:
    template m: untyped {.inject.} = LEFT
    template n: untyped {.inject.} = RIGHT
    holdStatic(astToStr(alias), alias(n = RIGHT, m = LEFT), operation)
  HELD.inc


template holdRight(alias, parameter: untyped, A, T: typedesc, values, operation: untyped) =
  ## Hold alias of multivector `m`, then other argument `s`, at each value that `s` takes.
  ##   Alias names that argument `parameter`. Call names it alone, since call that names both fits
  ##       form with scalar first too.
  block:
    let function: Binary[Multivector, A, T] = alias
    for value in values:
      template m: untyped {.inject.} = elements[0]
      template s: untyped {.inject.} = value
      hold(astToStr(alias), function(m, s), operation)
  block:
    template m: untyped {.inject.} = LEFT
    template s: untyped {.inject.} = A(1)
    holdStatic(astToStr(alias), alias(LEFT, parameter = A(1)), operation)
  HELD.inc


template holdLeft(alias, operation: untyped) =
  ## Hold alias of scalar `s`, then multivector `m`, at each value that `s` takes.
  block:
    let function: Binary[Coefficient, Multivector, Multivector] = alias
    for value in SCALARS:
      template m: untyped {.inject.} = elements[0]
      template s: untyped {.inject.} = value
      hold(astToStr(alias), function(s, m), operation)
  block:
    template m: untyped {.inject.} = LEFT
    template s: untyped {.inject.} = SCALARS[2]
    holdStatic(astToStr(alias), alias(SCALARS[2], m = LEFT), operation)
  HELD.inc


template holdGuard() =
  ## Hold that macro takes body of one operator, and refuses operand, call by name and statement.
  ##   Library of pin holds no macro, so this holds nothing there, and last law still reads pin.
  when declared(forwardResult):
    static:
      doAssert compiles((func (m: Multivector): Multivector {.forwardResult, inline.} = -m))
      doAssert not compiles((func (m: Multivector): Multivector {.forwardResult, inline.} = m))
      doAssert not compiles((func (m: Multivector): Multivector {.forwardResult, inline.} = (m)))
      doAssert not compiles(
        (func (m: Multivector): Multivector {.forwardResult, inline.} = negate(m))
      )
      doAssert not compiles(
        (
          func (m: Multivector): Multivector {.forwardResult, inline.} =
            discard ~m
            -m
        )
      )


proc holdCounters() =
  ## Hold that both counters count on JS backend, or laws would compare zero with zero.
  when defined(js):
    var slots: array[2, Multivector]
    COPIES = 0
    ARRAYS = 0
    slots[1] = slots[0]
    slots[1] = slots[0] ∧ slots[1]
    doAssert COPIES > 0, &"Assignment between slots counts copies; got `{COPIES}` for `slots`."
    doAssert ARRAYS > 0, &"Product counts array it builds; got `{ARRAYS}` for `∧`."
    doAssert isShared(slots[1], slots[1]), "One multivector shares its array with itself."


proc main() =
  ## Draw samples, then hold each alias of `pga.nim`, in order of that file.
  holdGuard()
  holdCounters()
  randomize(SEED)
  var elements, vectors: seq[Multivector]
  for i in 0..<SAMPLES:
    var element, vector: Multivector
    let grade = Grade(rand(DIMENSIONS))
    for b in Basis:
      element[b] = Coefficient(gauss(0.0, 1.0))
      if b.grade == grade: vector[b] = element[b]
    elements.add element
    vectors.add vector

  # Hold parts, whose second argument is no multivector.
  holdRight(selectElement, b, Basis, Coefficient, Basis): m[s]
  holdRight(selectGrade, g, Grade, Multivector, GRADES): m{s}
  holdRight(selectGradeAnti, g, GradeAnti, Multivector, GRADES_ANTI): m{s}
  when IS_RIGID:
    holdUnary(bulk, Multivector): ∙m
    holdUnary(weight, Multivector): ∘m
    holdUnary(normBulk, MultivectorScalars): |∙m
    holdUnary(normWeight, MultivectorScalars): |∘m
    holdUnary(support, Multivector): ∩m
    holdUnary(supportAnti, Multivector): ∪m
  when IS_CONFORMAL:
    holdUnary(bulkFlat, Multivector): ■m
    holdUnary(bulkRound, Multivector): ∙m
    holdUnary(weightFlat, Multivector): □m
    holdUnary(weightRound, Multivector): ∘m
    holdUnary(normBulkRound, MultivectorScalars): |∙m
    holdUnary(normWeightRound, MultivectorScalars): |∘m
    holdUnary(normBulkFlat, MultivectorScalars): |■m
    holdUnary(normWeightFlat, MultivectorScalars): |□m
    holdUnary(normRadius, MultivectorScalars): |⊘m
    holdUnary(carrier, Multivector): ⊟m
    holdUnary(carrierCo, Multivector): ⊞m
    holdUnary(center, Multivector): ⊙m
    holdUnary(container, Multivector): ⊡m
    elements.swap vectors  # `⊛` takes k-vector alone.
    holdUnary(partner, Multivector, VECTOR): ⊛m
    elements.swap vectors

  # Hold norms, maps and dualities that both metrics hold.
  holdUnary(norm, MultivectorScalars): |m
  holdUnary(normalizeBulk, Multivector): ^∙m
  holdUnary(normalizeWeight, Multivector): ^∘m
  holdUnary(unitize, Multivector): ^m
  holdUnary(attitude, Multivector): ⊖m
  holdUnary(complementLeft, Multivector): \m
  holdUnary(complementRight, Multivector): /m
  holdUnary(dualBulk, Multivector): ★m
  holdUnary(dualWeight, Multivector): ☆m
  holdUnary(negate, Multivector): -m
  holdUnary(reverse, Multivector): ~m
  holdUnary(reverseAnti, Multivector): ~∘m

  # Hold sums and products, then their forms that take scalar.
  holdBinary(add): m + n
  holdBinary(subtract): m - n
  holdBinary(dot): m ∙ n
  holdBinary(dotAnti): m ∘ n
  holdBinary(wedge): m ∧ n
  holdBinary(wedgeAnti): m ∨ n
  holdBinary(wedgeDot): m ⟑ n
  holdBinary(wedgeDotAnti): m ⟇ n
  holdBinary(contractBulk): m ∨★ n
  holdBinary(contractWeight): m ∨☆ n
  holdBinary(expandBulk): m ∧★ n
  holdBinary(expandWeight): m ∧☆ n
  holdRight(add, s, Coefficient, Multivector, SCALARS): s + m
  holdLeft(add): s + m
  holdRight(subtract, s, Coefficient, Multivector, SCALARS): m - s
  holdLeft(subtract): s - m
  holdRight(wedge, s, Coefficient, Multivector, SCALARS): s ∧ m
  holdLeft(wedge): s ∧ m

  # Hold projections, which name their second operand twice.
  holdBinary(projectCentral): n ∨ (m ∧★ n)
  holdBinary(projectCentralAnti): n ∧ (m ∨★ n)
  holdBinary(projectOrthogonal): n ∨ (m ∧☆ n)
  holdBinary(projectOrthogonalAnti): n ∧ (m ∨☆ n)
  when IS_CONFORMAL: doAssert not compiles(normCenter(LEFT))
  echo DIMENSIONS, "D, conformal ", IS_CONFORMAL, ": ", HELD, " aliases return as operators do."


main()
