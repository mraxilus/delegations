## Hold narrowing to zero test of `grade` among elements at every distance (`narrow-scale`).
##   Evaluation compiles this against changed library at rga3d, rga4d, cga4d and cga5d.
##     It compiles at default width and at 32 bits.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Laws, in each algebra:
##     - finite element of one grade narrows to type of that grade, and of no other grade;
##     - element whose every coefficient counts as zero narrows to every type;
##     - narrowed element reads grade of element, and in RGA finite one equals it once widened;
##     - element of one parity narrows from type of its parity as from whole element;
##     - coefficient that sits on bound of its part drops;
##     - stray in part of scale one beside far point stops, though bound of whole would drop it;
##     - narrowing stops on dropped coefficient not finite;
##     - it stops on coefficient dropped from part with infinite coefficient, exact zero included;
##     - in CGA it stops on each dropped coefficient beside infinite one, as rounding is infinite;
##     - in RGA coefficient dropped from finite part drops beside infinite one, though no grade;
##     - widening drops nothing, so element not finite widens.
##   Populations: objects of every kind moved once at each deviation, and objects moved 30 times.
##     K-vectors and general multivectors at each scale join them.
##     Objects are round and flat in CGA.
##   Figures it prints are evidence that never gate.
##     First counts objects moved once that narrow to type of grade of their kind.
##       It counts them at each deviation.
##       It counts them under rule of pin and under P15.
##       Rule of pin counts dropped coefficient as zero within tolerance of max(1, |x|).
##     Second counts narrowings whose result, once widened, equals source under `=~`, or differs.
##   Helpers mirror those of P07's `laws.nim`, which names this copy, and fix to one reaches each.
##     They are `moved`, `largest`, `isReadable`, `unitizeAntidot` and `unitized`.
##     Samplers are `pointAt`, `samplePoint`, `sampleObject`, `sampleMotion` and `sampleMovedKept`.
##     Last are `sampleGeneral` and `kinds`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, strformat]

import pga


type  # Define kind of object that laws build.
  KindObject = tuple[name: string, count_points: int, is_flat: bool]
    ## Define kind of object: points it wedges, and whether it is flat.
    ##   In CGA flat one wedges infinity too.

const  # Fix seed, deviations, scales and rounds of laws, and floor of elements they read.
  SEED = 0  ## Fix seed of sample generator, so every run reads same objects.
  DEVIATIONS = [1.0, 1e2, 1e3, 1e4, 3e4, 1e5, 1e6, 1e8]
    ## Set deviation of each coordinate, in units.
  DEVIATIONS_KEPT = [1.0, 1e2, 1e4]  ## Pick deviations of objects moved from move to move.
  MOVES_KEPT = 30  ## Count moves of object kept from move to move, unitized after each.
  SCALES = [1.0, 1e6]  ## Scale Gaussian coefficients of k-vectors and general multivectors.
  ROUNDS = 8  ## Count rounds, each reading every population at each deviation and scale.
  ELEMENTS_FLOOR = 128
    ## Bound count of elements read from below, so guard over corpus cannot skip nearly all.
    ##   Smallest corpus, rga3d, reads 256 at each width.
  BASES_WHOLE = {Basis.scalar..Basis.scalarAnti}  ## Name bases of whole multivector.
  BASES_NONE: Bases = {}  ## Name bases of type of no bases, to which only zero narrows.


func `$`(g: Grade): string {.borrow.}
  ## Print grade as its integer, so message echoes it.


func constructLutBasesByGrade(): array[Grade.low..Grade.high, Bases] {.compileTime.} =
  ## Construct bases of each grade, so laws narrow to type of grade.
  for b in Basis: result[b.grade].incl b


func constructBasesParity(as_odd: bool): Bases {.compileTime.} =
  ## Construct bases of odd grade, or of even grade.
  for b in Basis:
    if (int(b.grade) mod 2 == 1) == as_odd: result.incl b


func constructBasesPart(basis: Basis): Bases {.compileTime.} =
  ## Construct bases of part that holds basis, as `CAYLEYS_PARTS` splits it.
  for forms in CAYLEYS_PARTS.fields:
    for part in forms.fields:
      if part[basis].len != 0:  # Guard by `if`: `fields` loop refuses `continue`.
        for b in Basis:
          if part[b].len != 0: result.incl b


func constructBasisOutside(bases: Bases, kept: Bases): Basis {.compileTime.} =
  ## Construct first basis of set outside kept bases, so law drops it alone.
  for b in bases - kept: return b
  doAssert false, &"Set holds basis outside kept bases; got none in `{bases}`."


const  # Derive bases of each grade, parity and part, so each type of narrowing has its set.
  LUT_BASES_BY_GRADE = constructLutBasesByGrade()
  BASES_EVEN = constructBasesParity(as_odd = false)
  BASES_ODD = constructBasesParity(as_odd = true)
  BASES_POINT = LUT_BASES_BY_GRADE[Grade(1)]
  BASES_PART_ORIGIN = constructBasesPart(Basis.origin)
  BASIS_BESIDE_ORIGIN = constructBasisOutside(BASES_PART_ORIGIN, BASES_POINT)
    ## Pick basis outside type of point that shares part of origin.
  BASIS_APART_ORIGIN = constructBasisOutside(BASES_WHOLE - BASES_PART_ORIGIN, BASES_POINT)
    ## Pick basis outside type of point and outside part of origin.
  BASIS_STRAY = constructBasisOutside(constructBasesPart(Basis.scalarAnti), BASES_POINT)
    ## Pick basis outside type of point, in part of antiscalar, whose scale point keeps at one.
    ##   In RGA that part holds origin of unit point, and in CGA no coefficient of point.
  DISTANCE_FAR = (when IS_CONFORMAL: 100.0 else: 1e6)
    ## Place far point, so tolerance of its largest coefficient passes stray of `STRAY_FAR`.
    ##   In CGA, 16 rounding units of largest coefficient stay under that stray, at each width.
  STRAY_FAR = TOLERANCE_ABS * 1e3  ## Set stray above bound of its part, under that of largest.


var COUNTS_ROUND_TRIP: array[bool, int]
  ## Count narrowings whose result, once widened, equals source under `=~`, by that verdict.
  ##   Mutable, since each narrowing adds to it, and `main` prints it once laws end.



#[ Samplers ]#

func moved(x, product: Multivector): Multivector =
  ## Move object by unit motion or reflection operator through antisandwich, i.e. 𝐐 ⟇ 𝐱 ⟇ ~∘𝐐.
  (product ⟇ x) ⟇ ~∘product


func largest(m: Multivector): float =
  ## Get largest absolute coefficient of multivector.
  for b in Basis: result = max(result, abs(float(m[b])))


func isReadable(m: Multivector): bool =
  ## Tell whether multivector is nonzero and finite, so zero test can read it.
  for b in Basis:
    let coefficient = abs(float(m[b]))
    if coefficient != coefficient or coefficient == Inf: return false
  m.largest > 0


func unitizeAntidot(element: Multivector): Multivector =
  ## Scale element so that its antidot square is ±𝟙: unit motion, reflection or flat weight.
  element * Coefficient(1 / sqrt(abs(float((element ∘ element)[Basis.scalarAnti]))))


func unitized(m: Multivector, kind: KindObject): Multivector =
  ## Divide object by its flat weight norm if flat, else by its round weight norm.
  if kind.is_flat: m.unitizeAntidot
  else: m * Coefficient(1 / sqrt(float((`|∘²`m)[Basis.scalarAnti])))


func pointAt(position: array[3, float]): Multivector =
  ## Get point at position: round point of radius zero in CGA, unit point in RGA.
  var
    distance_squared = 0.0
    i = 0
  for b in Basis.scalar.succ..Basis.origin.pred:
    result[b] = Coefficient(position[i])
    distance_squared += position[i]^2
    inc i
  result[Basis.origin] = 1
  when IS_CONFORMAL: result[Basis.infinity] = Coefficient(distance_squared / 2)


proc samplePoint(deviation: float): Multivector =
  ## Sample point whose coordinates are Gaussian with deviation.
  var position: array[3, float]
  for i in 0 ..< ord(Basis.origin) - 1: position[i] = gauss() * deviation
  pointAt(position)


proc sampleObject(kind: KindObject, deviation: float): Multivector =
  ## Sample object through points of deviation.
  result = samplePoint(deviation)
  for _ in 2..kind.count_points: result = result ∧ samplePoint(deviation)
  when IS_CONFORMAL:
    if kind.is_flat: result = result ∧ initElement(Basis.infinity)


proc sampleMotion(deviation: float): Multivector =
  ## Sample unit rigid motion operator, product of two flat planes through points of deviation.
  let plane: KindObject = ("plane", ord(Basis.origin) - 1, true)
  unitizeAntidot(sampleObject(plane, deviation) ⟇ sampleObject(plane, deviation))


proc sampleMovedKept(kind: KindObject, deviation: float): Multivector =
  ## Sample object, then move it by rigid motion operators, unitizing after each move.
  result = sampleObject(kind, deviation)
  for _ in 1..MOVES_KEPT: result = result.moved(sampleMotion(deviation)).unitized(kind)


proc sampleGeneral(scale: float, grade: Option[Grade]): Multivector =
  ## Sample Gaussian coefficient on every basis of grade, or on every basis, times scale.
  for b in Basis:
    if grade.isNone or b.grade == grade.get: result[b] = Coefficient(gauss() * scale)


func kinds(): seq[KindObject] =
  ## List objects of every grade: round then flat in CGA, flat in RGA.
  when IS_CONFORMAL:
    for count in 1..<DIMENSIONS: result.add (&"round of grade {count}", count, false)
    for count in 1 ..< DIMENSIONS - 1: result.add (&"flat of grade {count + 1}", count, true)
  else:
    for count in 1..<DIMENSIONS: result.add (&"flat of grade {count}", count, true)



#[ Narrowing ]#

proc isNarrowable[A, B: static Bases](element: MultivectorOf[A]): bool =
  ## Tell whether element narrows to type of bases `B`; where it does, hold its grade.
  var narrowed: MultivectorOf[B]
  try:
    narrowed = toMultivectorOf[A, B](element)
  except AssertionDefect:
    return false

  # Hold that narrowed element reads grade of element, and in RGA equals it once widened.
  doAssert narrowed.grade == element.grade,
    &"Narrowed element reads grade of element; got `{narrowed.grade}` for `{element.grade}`."
  let element_whole = toMultivectorOf[A, BASES_WHOLE](element)
  if element_whole.isReadable:  # Element not finite equals nothing under `=~` of P07.
    let is_equal = toMultivectorOf[B, BASES_WHOLE](narrowed) =~ element_whole
    inc COUNTS_ROUND_TRIP[is_equal]
    when IS_RIGID: doAssert is_equal, "Finite narrowed element widened equals element, in RGA."
  true


proc isNarrowableGrade[A: static Bases, K: static int](
  element: MultivectorOf[A], grade: Grade
): bool =
  ## Tell whether element narrows to type of grade, walking grades from `K` up.
  when K <= int(Grade.high):
    if int(grade) == K: isNarrowable[A, LUT_BASES_BY_GRADE[Grade(K)]](element)
    else: isNarrowableGrade[A, K + 1](element, grade)
  else: doAssert false, &"Grade is at most `{Grade.high}`; got `{grade}`."


func isNarrowablePin(element: Multivector, grade: Grade): bool =
  ## Tell whether rule of pin narrows element to type of grade.
  ##   Pin counts each dropped coefficient as zero within tolerance of max(1, |x|).
  for b in Basis:
    if b.grade == grade: continue
    let coefficient = abs(element[b])
    if not (coefficient <= TOLERANCE_ABS * max(Coefficient(1), coefficient)): return false
  true


func grade(kind: KindObject): Grade =
  ## Get grade of kind: points it wedges, and one more for infinity of flat object in CGA.
  Grade(kind.count_points + int(IS_CONFORMAL and kind.is_flat))



#[ Laws ]#

proc holdParity[B: static Bases](element: Multivector) =
  ## Hold that element narrows from type of parity `B` as from whole element.
  let element_parity = toMultivectorOf[BASES_WHOLE, B](element)
  for grade in Grade.low..Grade.high:
    let
      is_narrowed = isNarrowableGrade[B, int(Grade.low)](element_parity, grade)
      is_narrowed_whole = isNarrowableGrade[BASES_WHOLE, int(Grade.low)](element, grade)
    doAssert is_narrowed == is_narrowed_whole,
      &"Parity type narrows to grade `{grade}` as whole element; got `{is_narrowed}`."


proc holdAgreement(element: Multivector) =
  ## Hold that finite element of one grade narrows to type of that grade, and of no other grade.
  ##   Hold too that element whose every coefficient counts as zero narrows to every type.
  ##   Hold too that element of one parity narrows from type of its parity as from whole element.
  let is_zero = isNarrowable[BASES_WHOLE, BASES_NONE](element)
  for grade in Grade.low..Grade.high:
    let is_narrowed = isNarrowableGrade[BASES_WHOLE, int(Grade.low)](element, grade)
    doAssert is_narrowed == (is_zero or element.grade == some(grade)),
      &"Element narrows to type of grade `{grade}` where `grade` reads it, or where it is zero; " &
        &"got `{is_narrowed}` for grade `{element.grade}`."

  # Find parity whose other parity holds exact zeros alone, so its type narrows with no loss.
  var is_even, is_odd = true
  for b in Basis:
    if element[b] == 0: continue
    if b in BASES_EVEN: is_odd = false else: is_even = false
  if is_even: holdParity[BASES_EVEN](element)
  elif is_odd: holdParity[BASES_ODD](element)


proc holdPopulations(): int =
  ## Hold agreement over every population; print narrowings of pin and P15; count elements read.
  var counts_pin, counts_p15, counts_read: array[DEVIATIONS.len, int]
  for _ in 1..ROUNDS:
    for kind in kinds():
      for i, deviation in DEVIATIONS:
        let element = sampleObject(kind, deviation).moved(sampleMotion(deviation)).unitized(kind)
        if not element.isReadable: continue
        element.holdAgreement
        inc counts_read[i]
        if element.isNarrowablePin(kind.grade): inc counts_pin[i]
        if element.grade == some(kind.grade): inc counts_p15[i]
      for deviation in DEVIATIONS_KEPT:
        let element = sampleMovedKept(kind, deviation)
        if not element.isReadable: continue
        element.holdAgreement
        inc result
    for scale in SCALES:
      for grade in Grade.low..Grade.high:
        sampleGeneral(scale, some(grade)).holdAgreement
      sampleGeneral(scale, none(Grade)).holdAgreement
      inc result, int(Grade.high) + 2
  for i, deviation in DEVIATIONS:
    echo &"deviation {deviation:g} narrows pin {counts_pin[i]} P15 {counts_p15[i]} " &
      &"of {counts_read[i]}"
    result += counts_read[i]


proc holdBounds() =
  ## Hold narrowing at edges of bound: under every bound, on bound, and over bound of part alone.
  # Narrow zero element and element under every bound to every type.
  var element_small: Multivector
  for b in Basis: element_small[b] = TOLERANCE_ABS / 2
  for element in [default(Multivector), element_small]:
    doAssert isNarrowable[BASES_WHOLE, BASES_NONE](element),
      "Element under every bound narrows to type of no bases."
    element.holdAgreement

  # Drop coefficient that sits on bound of its part, as `grade` counts it zero there.
  var element_edge = pointAt([1.0, 0, 0])
  element_edge[BASIS_STRAY] = TOLERANCE_ABS
  doAssert isNarrowable[BASES_WHOLE, BASES_POINT](element_edge),
    &"Coefficient on bound of its part drops; got stop at `{BASIS_STRAY}`."
  element_edge.holdAgreement

  # Stop on stray in part of scale one, which tolerance of largest coefficient would drop.
  var element_far = pointAt([DISTANCE_FAR, 0, 0])
  element_far[BASIS_STRAY] = STRAY_FAR
  doAssert not isNarrowable[BASES_WHOLE, BASES_POINT](element_far) and element_far.grade.isNone,
    &"Stray `{STRAY_FAR}` at `{BASIS_STRAY}` beside far point stops narrowing, at scale of part."
  element_far.holdAgreement


proc holdNonFinite() =
  ## Hold that narrowing stops on dropped coefficient not finite, and on exact zero beside infinity.
  ##   Hold too that coefficient dropped from finite part drops beside infinite one, in RGA alone.
  ##   Hold too that widening drops nothing, so element not finite widens.
  for b in Basis:
    if b in BASES_POINT: continue
    for value in [Inf, NaN]:
      var element = samplePoint(1)
      element[b] = Coefficient(value)
      doAssert not isNarrowable[BASES_WHOLE, BASES_POINT](element),
        &"Narrowing stops on dropped coefficient not finite; got narrowed, `{value}` at `{b}`."

  # Drop one exact zero beside infinite origin, from its part and from another part.
  var element = samplePoint(1)
  element[Basis.origin] = Inf
  doAssert not isNarrowable[BASES_WHOLE, BASES_WHOLE - {BASIS_BESIDE_ORIGIN}](element),
    &"Narrowing stops on exact zero at `{BASIS_BESIDE_ORIGIN}`, in part of infinite origin."
  let is_narrowed = isNarrowable[BASES_WHOLE, BASES_WHOLE - {BASIS_APART_ORIGIN}](element)
  doAssert is_narrowed == IS_RIGID,
    &"Narrowing drops exact zero at `{BASIS_APART_ORIGIN}` outside part of infinite origin, " &
      &"in RGA alone; got `{is_narrowed}`."
  doAssert element.grade.isNone, "Element with infinite origin holds no grade."

  # Widen point that holds infinity and NaN.
  var point: MultivectorOf[BASES_POINT]
  point[Basis.origin] = Inf
  point[Basis.scalar.succ] = NaN
  let widened = toMultivectorOf[BASES_POINT, BASES_WHOLE](point)
  doAssert widened[Basis.origin] == Inf, "Widening keeps infinite origin."


proc main() =
  ## Print width of this build, then hold laws of its algebra.
  randomize(SEED)
  echo "width ", FLOAT_WIDTH, " tolerance ", FLOAT_TOLERANCE
  let count_read = holdPopulations()
  doAssert count_read >= ELEMENTS_FLOOR,
    &"Laws read enough elements; got `{count_read}` of floor `{ELEMENTS_FLOOR}`."
  echo "elements read: ", count_read
  holdBounds()
  echo &"narrowings equal once widened {COUNTS_ROUND_TRIP[true]}, " &
    &"unequal {COUNTS_ROUND_TRIP[false]}"
  holdNonFinite()  # Last, so populations draw from seed alone.


main()
