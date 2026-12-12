## Hold laws of one unitize rule for any element (`unitize-general`).
##   Evaluation compiles this against changed library at each algebra its claim names.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Rule: element divides by √|𝐮∘𝐮|, as rigid unitization does. In CGA, round object divides by
##     its round weight norm instead: weight of its carrier 𝐮 ∧ 𝐞ₙ.
##   Laws:
##     - each kind Lengyel unitizes ends at unit weight;
##     - product of reflections ends at unit motion operator;
##     - rule is homogeneous of degree one;
##     - rule commutes with rigid motion;
##     - flat has 𝐮∘𝐮 = ‖𝐮‖□²;
##     - unit motion operator keeps 𝐮∘𝐮;
##     - in CGA, element and each of its duals share divisor;
##     - sphere tends to plane through jump no rule escapes;
##     - plane sent through sphere and back keeps flat weight;
##     - round object moved far from origin keeps round weight;
##     - each unit motion operator form of Lengyel's wiki divides by 1, and dilation by √σ.
##   Laws of types:
##     - unitize of element narrowed to type keeps type;
##     - unitize and weight norm of element narrowed to type equal whole forms;
##     - kinds and moved kinds narrow to type of their parity, and point to grade one;
##     - general values of each type narrow to that type;
##     - type of no bases unitizes to itself, at zero.
##   Figures it prints are evidence that never gates:
##     - worst error of each law;
##     - how each other test of round object fares on same moved objects;
##     - how motion moves element whose residue lies near tolerance of grade test across it;
##     - how rule reads far planes sent through sphere and back.
##   Helpers `dotAntiSelf`, `moved`, `samplePoint` and `unitizeAntidot` mirror those of
##     `limits.nim`. Helper `largest` there also reads NaN as infinity. Fix to one reaches each.
##     P07's `laws.nim` holds twins of `largest`, `part` and `unitizeAntidot`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, strformat]

import pga


type KindObject {.pure.} = enum  ## Define kind of sampled object, as rule must treat it.
  Round  ## Name round object, unitized by round weight in CGA.
  Flat  ## Name flat object, unitized by flat weight in CGA and by weight in RGA.
  Motion  ## Name motion operator, motor in RGA: unit where its antidot square is ±𝟙.
  Reflection  ## Name reflection operator, flector in RGA: unit where its antidot square is ±𝟙.

when IS_CONFORMAL:
  type Selector {.pure.} = enum  ## Define test that tells round object from any other element.
    Exact = "exact grade scan"  ## Count any nonzero coefficient.
    AbsoluteAtPin = "grade at pin, 1e-9 absolute"  ## Count coefficient past 1e-9.
    Antiscalar = "antiscalar part is zero"  ## Read round object as one with no 𝟙 part.
    PartScale = "each part at its own scale alone"  ## Scale each part, at least one, as P07 in RGA.
    Relative = "P11, 1e-9 of largest coefficient"  ## Scale by largest coefficient.

  type Part {.pure.} = enum  ## Define part of basis, by origin and infinity it holds.
    BulkRound  ## Hold neither origin nor infinity.
    WeightRound  ## Hold origin, not infinity.
    BulkFlat  ## Hold infinity, not origin.
    WeightFlat  ## Hold origin and infinity.


const  # Fix samples, scales, steps and sizes of each law, and name algebra.
  SAMPLES = 2000  ## Count samples of each law.
  SEED = 0  ## Fix seed of sample generator, so every run reads same elements.
  SCALES = [1e-100, -1e-8, 3.0, -1e8, 1e100]  ## List factors homogeneity is checked under.
  TOLERANCE_LAW = TOLERANCE_ABS  ## Bound largest relative error each law admits.
  REFLECTIONS_BACK = 10000  ## Count planes sent through sphere and back.
  STEPS_FAMILY = [1.0, 1e-2, 1e-4, 1e-6, 1e-8, 0.0]
    ## List weights of sphere in pencil toward plane.
  SIZES_SCENE = [1.0, 1e8]  ## Set deviation of each coordinate in scenes whose objects move.
  SIZES_FAR = [1e2, 1e3, 1e4, 1e6, 1e8]  ## Set deviation of points of far planes through sphere.
  SAMPLES_MOVED = 256  ## Count moved round objects each test reads, at each deviation.
  SAMPLES_BAND = 20000  ## Count rotated round points whose residue lies just past grade tolerance.
  NAME_ALGEBRA = (when IS_CONFORMAL: "cga" else: "rga") & $DIMENSIONS & "d"
    ## Name algebra of build.


func largest(m: Multivector): float =
  ## Get largest absolute coefficient of multivector.
  for b in Basis: result = max(result, abs(m[b]))


func difference(m, n: Multivector): float =
  ## Get largest absolute difference of coefficients over largest coefficient of first.
  for b in Basis: result = max(result, abs(m[b] - n[b]))
  result /= m.largest


func divisor(m: Multivector): float =
  ## Read divisor rule applies, as ratio of largest coefficients before and after.
  m.largest / (^m).largest


func dotAntiSelf(m: Multivector): float =
  ## Get antiscalar part of antidot product of multivector with itself.
  (m ∘ m)[Basis.scalarAnti]


func normWeightRound(m: Multivector): float =
  ## Get round weight norm, or weight norm in RGA.
  sqrt((`|∘²`m)[Basis.scalarAnti])


func unitizeAntidot(element: Multivector): Multivector =
  ## Scale element so that its antidot square is ±𝟙: unit motion, reflection or flat weight.
  element * (1 / sqrt(abs(element.dotAntiSelf)))


func moved(element, product: Multivector): Multivector =
  ## Move element by motion or reflection operator through antisandwich, i.e. 𝐯 ⟇ 𝐮 ⟇ ~∘𝐯.
  (product ⟇ element) ⟇ ~∘product


proc samplePoint(deviation = 1.0): Multivector =
  ## Sample point at random position: round point of radius zero in CGA, unit point in RGA.
  var distance_squared = 0.0
  for b in Basis.scalar.succ..Basis.origin.pred:
    result[b] = gauss() * deviation
    distance_squared += result[b]^2
  result[Basis.origin] = 1
  when IS_CONFORMAL: result[Basis.infinity] = distance_squared / 2


proc sampleReflector(): Multivector =
  ## Sample random element of antigrade one: sphere or plane in CGA, plane in RGA.
  for b in Basis:
    if b.grade == Grade.high.pred: result[b] = gauss()


proc samplePlane(deviation = 1.0): Multivector =
  ## Sample plane through random points; plane is flat in CGA.
  result = samplePoint(deviation)
  when IS_CONFORMAL:
    for _ in 2 ..< DIMENSIONS - 1: result = result ∧ samplePoint(deviation)
    result = result ∧ initElement(Basis.infinity)
  else:
    for _ in 2..<DIMENSIONS: result = result ∧ samplePoint(deviation)


proc sampleMotor(): Multivector =
  ## Sample unit rigid motor as product of two planes.
  unitizeAntidot(samplePlane() ⟇ samplePlane())


proc sampleObjects(): seq[tuple[name: string, element: Multivector, kind: KindObject]] =
  ## Sample one object of each kind Lengyel unitizes, with its name and kind.
  var element = samplePoint()
  for grade in 1..<DIMENSIONS:
    when IS_CONFORMAL:
      result.add (&"round of grade {grade}", element, KindObject.Round)
      if grade < DIMENSIONS - 1:
        result.add (&"flat of grade {grade + 1}", element ∧ initElement(Basis.infinity),
          KindObject.Flat)
    else:
      result.add (&"flat of grade {grade}", element, KindObject.Flat)
    element = element ∧ samplePoint()
  result.add ("motor", samplePlane() ⟇ samplePlane(), KindObject.Motion)
  result.add ("flector", samplePlane() ⟇ samplePlane() ⟇ samplePlane(), KindObject.Reflection)


proc sampleElements(): seq[Multivector] =
  ## Sample objects of every kind, motion operator of two reflections, and general multivectors.
  for (_, element, _) in sampleObjects(): result.add element
  result.add sampleReflector() ⟇ sampleReflector()
  var general: Multivector
  for b in Basis: general[b] = gauss()
  result.add general


proc holdKinds(): float =
  ## Hold each kind at unit weight after unitize: round weight for round, flat weight for flat.
  for _ in 1..SAMPLES:
    for (name, element, kind) in sampleObjects():
      let unit = ^(gauss() * 3 * element)
      when IS_CONFORMAL:
        let weight = case kind
          of KindObject.Round: unit.normWeightRound
          of KindObject.Motion, KindObject.Reflection: sqrt(abs(unit.dotAntiSelf))
          of KindObject.Flat: sqrt((`|□²`unit)[Basis.scalarAnti])
      else:
        let weight = unit.normWeightRound
      result = max(result, abs(weight - 1))
      doAssert abs(weight - 1) < TOLERANCE_LAW, &"{name} unitizes to weight; got `{weight}`."


proc holdOperatorsMotion(): float =
  ## Hold products of two and four reflections at unit antidot square after unitize.
  for _ in 1..SAMPLES:
    for count in [2, 4]:
      var operator_motion = sampleReflector()
      for _ in 2..count: operator_motion = operator_motion ⟇ sampleReflector()
      let square = abs((^(gauss() * 3 * operator_motion)).dotAntiSelf)
      result = max(result, abs(square - 1))
      doAssert abs(square - 1) < TOLERANCE_LAW, &"motion operator unitizes to unit; got `{square}`."


proc holdHomogeneity(): float =
  ## Hold unitize(λ𝐮) = sign(λ) unitize(𝐮): divisor scales by |λ|, and branch stays.
  for _ in 1..SAMPLES:
    for element in sampleElements():
      when IS_CONFORMAL:
        if abs(element.dotAntiSelf) == 0 and element.normWeightRound == 0: continue
      for scale in SCALES:
        let error = difference(float(sgn(scale)) * ^element, ^(scale * element))
        result = max(result, error)
        doAssert error < TOLERANCE_LAW, &"unitize is homogeneous; got `{error}` at `{scale}`."


proc holdCovariance(): float =
  ## Hold unitize(𝐌 ⟇ 𝐮 ⟇ ~∘𝐌) = 𝐌 ⟇ unitize(𝐮) ⟇ ~∘𝐌 for unit rigid motor 𝐌.
  for _ in 1..SAMPLES:
    let motor = sampleMotor()
    for element in sampleElements():
      let error = difference(^element.moved(motor), (^element).moved(motor))
      result = max(result, error)
      doAssert error < TOLERANCE_LAW, &"unitize commutes with rigid motion; got `{error}`."


proc holdNarrowed[B: static Bases](element: Multivector, t: typedesc[MultivectorOf[B]]): float =
  ## Hold forms of type on element narrowed to it: each keeps type, and equals its whole form.
  let narrowed = toMultivectorOf[{Basis.scalar..Basis.scalarAnti}, B](element)
  doAssert typeof(^∘narrowed) is t and typeof(^narrowed) is t and
      typeof(normalizeWeight(narrowed)) is t and typeof(unitize(narrowed)) is t,
    "Unitizing must keep type of narrowed element."
  let unit = ^element
  for typed in [
    toMultivector(^∘narrowed),
    toMultivector(^narrowed),
    toMultivector(normalizeWeight(narrowed)),
    toMultivector(unitize(narrowed)),
  ]:
    let error = difference(unit, typed)
    result = max(result, error)
    doAssert error < TOLERANCE_LAW, &"typed unitize equals its whole form; got `{error}`."
  let
    norm = (|∘element)[Basis.scalarAnti]
    error_norm = abs((|∘narrowed)[Basis.scalarAnti] - norm) / max(1.0, norm)
  result = max(result, error_norm)
  doAssert error_norm < TOLERANCE_LAW,
    &"typed weight norm equals its whole form; got `{error_norm}`."


proc holdParity(element: Multivector): float =
  ## Hold forms of type on element of one parity, narrowed to type of that parity.
  var is_even = true
  for b in Basis:
    if element[b] != 0 and int(b.grade) mod 2 == 1: is_even = false
  if is_even: element.holdNarrowed(MultivectorEven) else: element.holdNarrowed(MultivectorOdd)


proc sampleOver[B: static Bases](t: typedesc[MultivectorOf[B]]): Multivector =
  ## Sample Gaussian coefficient on each basis that type holds, zero elsewhere.
  for b in B: result[b] = gauss()


proc holdTyped(): float =
  ## Hold forms of type equal to whole forms, on each kind and on general values of each type.
  ##   Kinds and moved kinds narrow to type of their parity, and point also to type of grade one.
  ##   Type of no bases holds no weight, so its unitize stays zero.
  for _ in 1..SAMPLES div 8:
    let motor = sampleMotor()
    for (_, element, _) in sampleObjects():
      result = max(result, element.holdParity)
      result = max(result, element.moved(motor).holdParity)
    result = max(result, samplePoint().holdNarrowed(Multivector1))
    result = max(result, sampleOver(Multivector1).holdNarrowed(Multivector1))
    result = max(result, sampleOver(MultivectorEven).holdNarrowed(MultivectorEven))
    result = max(result, sampleOver(MultivectorOdd).holdNarrowed(MultivectorOdd))
    result = max(result, sampleOver(MultivectorScalars).holdNarrowed(MultivectorScalars))
  var top: MultivectorOf[{Basis.scalarAnti}]
  top[Basis.scalarAnti] = 1
  let empty = top ∧ top
  for unit in [^∘empty, ^empty, normalizeWeight(empty), unitize(empty)]:
    doAssert typeof(unit) is typeof(empty) and toMultivector(unit) =~ Multivector(),
      "Type of no bases must unitize to itself, at zero."


when IS_CONFORMAL:
  func isHoldingInfinity(b: Basis): bool =
    ## Tell whether basis holds infinity, as its wedge with infinity vanishes.
    (initElement(b) ∧ initElement(Basis.infinity)).largest == 0


  func isHoldingOrigin(b: Basis): bool =
    ## Tell whether basis holds origin, as its wedge with origin vanishes.
    (initElement(b) ∧ initElement(Basis.origin)).largest == 0


  func part(b: Basis): Part =
    ## Get part of basis, by origin and infinity it holds.
    Part(2 * int(b.isHoldingInfinity) + int(b.isHoldingOrigin))


  func divisorExact(m: Multivector): float =
    ## Read divisor of rule whose round test compares round weight with zero exactly.
    let round = (`|∘²`m)[Basis.scalarAnti]
    var
      found_grade = false
      grade_first = Grade.low
      is_grade_single = true
      scale = 0.0
    for b in Basis: scale = max(scale, abs(m[b]))
    for b in Basis:
      if abs(m[b]) <= TOLERANCE_ABS * scale: continue
      if not found_grade:
        found_grade = true
        grade_first = b.grade
      elif grade_first != b.grade: is_grade_single = false
    sqrt(if round != 0 and is_grade_single: round else: abs(m.dotAntiSelf))


  func isGradeSingle(m: Multivector, selector: Selector): bool =
    ## Tell whether multivector holds one grade, as selector reads zero.
    var
      scales: array[Part, float] = [1.0, 1.0, 1.0, 1.0]
      scale = 0.0
      found_grade = false
      grade_first = Grade.low
    for b in Basis:
      scale = max(scale, abs(m[b]))
      scales[b.part] = max(scales[b.part], abs(m[b]))
    for b in Basis:
      let floor = case selector
        of Selector.Exact, Selector.Antiscalar: 0.0
        of Selector.AbsoluteAtPin: TOLERANCE_ABS
        of Selector.PartScale: TOLERANCE_ABS * scales[b.part]
        of Selector.Relative: TOLERANCE_ABS * scale
      if abs(m[b]) <= floor: continue
      if not found_grade:
        found_grade = true
        grade_first = b.grade
      elif grade_first != b.grade: return false
    true


  func divisorBy(m: Multivector, selector: Selector): float =
    ## Read divisor of rule whose round object test is selector's.
    let
      round = (`|∘²`m)[Basis.scalarAnti]
      radius = abs(m.dotAntiSelf)
      is_round = if selector == Selector.Antiscalar: round != 0 and m[Basis.scalarAnti] == 0
        else: m.isGradeSingle(selector) and round > TOLERANCE_ABS^2 * radius
    sqrt(if is_round: round else: radius)


  proc holdIdentities(): tuple[error_flat, error_motion: float] =
    ## Hold 𝐮∘𝐮 = ‖𝐮‖□² for flat 𝐮, and 𝐮∘𝐮 kept by unit motion operator 𝐯 for any 𝐮.
    for _ in 1..SAMPLES:
      for (_, element, kind) in sampleObjects():
        if kind != KindObject.Flat: continue
        let flat = (`|□²`element)[Basis.scalarAnti]
        result.error_flat = max(result.error_flat, abs(element.dotAntiSelf - flat) / flat)
      let operator_motion = unitizeAntidot(sampleReflector() ⟇ sampleReflector())
      var general: Multivector
      for b in Basis: general[b] = gauss()
      let general_moved = general.moved(operator_motion)
      result.error_motion = max(result.error_motion,
        abs(general_moved.dotAntiSelf - general.dotAntiSelf) / general_moved.largest^2)
    doAssert result.error_flat < TOLERANCE_LAW,
      &"flat has antidot of flat weight; got `{result.error_flat}`."
    doAssert result.error_motion < TOLERANCE_LAW,
      &"unit motion operator keeps antidot; got `{result.error_motion}`."


  proc holdDuality(): float =
    ## Hold W(★𝐮) = W(☆𝐮) = W(𝐮): each dual permutes basis up to sign, and keeps both norms.
    for _ in 1..SAMPLES:
      for element in sampleElements():
        let found = element.divisor
        for dual in [★element, ☆element]:
          let error = abs(dual.divisor / found - 1)
          result = max(result, error)
          doAssert error < TOLERANCE_LAW, &"dual shares divisor of element; got `{error}`."


  proc countSelectors(): seq[tuple[selector: Selector, size: float, count: int]] =
    ## Count moved round objects each test unitizes to round weight one, near and far.
    for size in SIZES_SCENE:
      var counts: array[Selector, int]
      for _ in 1..SAMPLES_MOVED:
        var operator_motion = unitizeAntidot(sampleReflector() ⟇ sampleReflector())
        for _ in 1..2:
          operator_motion = unitizeAntidot(sampleReflector() ⟇ sampleReflector()) ⟇ operator_motion
        var element = samplePoint(size)
        for _ in 2 .. 1 + rand(DIMENSIONS - 2): element = element ∧ samplePoint(size)
        let element_moved = element.moved(operator_motion)
        for selector in Selector:
          let found = if selector == Selector.Relative: element_moved.divisor
            else: element_moved.divisorBy(selector)
          let weight = element_moved.normWeightRound / found
          if abs(weight - 1) < TOLERANCE_LAW: inc counts[selector]
      for selector in Selector: result.add (selector, size, counts[selector])
      doAssert counts[Selector.Relative] == SAMPLES_MOVED,
        &"moved round object keeps round weight; got `{counts[Selector.Relative]}`."


  proc holdPencil(): seq[float] =
    ## Hold divisor of sphere 𝐬ₜ = t𝐬 + 𝐠 at |t|, and plane's at 1: divisor jumps at t = 0.
    let plane = unitizeAntidot(samplePlane())
    var sphere = samplePoint()
    for _ in 2..<DIMENSIONS: sphere = sphere ∧ samplePoint()
    sphere = ^sphere
    for step in STEPS_FAMILY:
      let found = (step * sphere + plane).divisor
      result.add found
      let expected = (if step == 0: 1.0 else: step)
      doAssert abs(found / expected - 1) < 1e-6,
        &"pencil divides by round weight, and plane by 1; got `{found}` at `{step}`."


  proc sampleBack(deviation = 1.0): Multivector =
    ## Sample plane through points at deviation, sent through random sphere and back.
    let plane = unitizeAntidot(samplePlane(deviation))
    var sphere = samplePoint()
    for _ in 2..<DIMENSIONS: sphere = sphere ∧ samplePoint()
    plane.moved(sphere).moved(sphere)


  proc countReflectionsBack(): tuple[rule, exact: int] =
    ## Count planes sent through sphere and back that rule, and exact zero test, treat as round.
    for _ in 1..REFLECTIONS_BACK:
      let
        back = sampleBack()
        flat = sqrt((`|□²`back)[Basis.scalarAnti])
      if abs(back.divisor / flat - 1) > TOLERANCE_LAW: inc result.rule
      if abs(back.divisorExact / flat - 1) > TOLERANCE_LAW: inc result.exact
    doAssert result.rule == 0,
      &"plane sent through sphere and back keeps flat weight; got `{result.rule}`."


  proc countReflectionsFar(): seq[tuple[size: float, misread, as_round: int]] =
    ## Count far planes sent through sphere and back whose divisor leaves flat weight.
    ##   Count too those rule takes for round.
    ##   Count is evidence alone, as rounding of far flat bulk leaves round weight.
    for size in SIZES_FAR:
      var misread, as_round = 0
      for _ in 1..REFLECTIONS_BACK:
        let back = sampleBack(size)
        if abs(back.divisor / sqrt((`|□²`back)[Basis.scalarAnti]) - 1) > TOLERANCE_LAW:
          inc misread
          if abs(back.divisor / back.normWeightRound - 1) < TOLERANCE_LAW: inc as_round
      result.add (size, misread, as_round)


  when DIMENSIONS == 5:
    proc readOperatorsMotion(): seq[tuple[name: string, found, expected: float]] =
      ## Read divisor of Lengyel's motion operator forms from his wiki, against divisor rule must
      ##   give.
      let
        tau = [gauss(), gauss(), gauss()]
        angle = rand(2 * PI)
      var translation, rotation, transversion, dilation: Multivector
      translation[Basis.E235] = tau[0] / 2
      translation[Basis.E315] = tau[1] / 2
      translation[Basis.E125] = tau[2] / 2
      translation[Basis.scalarAnti] = 1
      rotation[Basis.E435] = sin(angle / 2)
      rotation[Basis.scalarAnti] = cos(angle / 2)
      transversion[Basis.E423] = tau[0] / 2
      transversion[Basis.E431] = tau[1] / 2
      transversion[Basis.E412] = tau[2] / 2
      transversion[Basis.scalarAnti] = 1
      let sigma = 3.0
      dilation[Basis.E235] = (1 - sigma) / 2 * 0.5
      dilation[Basis.E315] = (1 - sigma) / 2 * 0.25
      dilation[Basis.E125] = -(1 - sigma) / 2
      dilation[Basis.E321] = -(1 - sigma) / 2
      dilation[Basis.scalarAnti] = (1 + sigma) / 2
      var transversion_near, transversion_nearer, transversion_far: Multivector
      transversion_near[Basis.E423] = 1e-9
      transversion_near[Basis.scalarAnti] = 1
      transversion_nearer[Basis.E423] = 1e-13
      transversion_nearer[Basis.scalarAnti] = 1
      transversion_far[Basis.E423] = 2.1e9 / 2
      transversion_far[Basis.E431] = -1.05e9 / 2
      transversion_far[Basis.scalarAnti] = 1
      result = @[
        ("translation", translation.divisor, 1.0),
        ("rotation about z axis", rotation.divisor, 1.0),
        ("transversion", transversion.divisor, 1.0),
        ("dilation, sigma 3", dilation.divisor, sqrt(sigma)),
        ("transversion, half tau 1e-9", transversion_near.divisor, 1.0),
        ("transversion, half tau 1e-13", transversion_nearer.divisor, 1.0),
        ("transversion, tau (2.1e9, -1.05e9, 0)", transversion_far.divisor, 1.0),
      ]
      for (name, found, expected) in result[0..5]:
        doAssert abs(found / expected - 1) < TOLERANCE_LAW, &"{name} divides by; got `{found}`."


    proc readBand(): tuple[at_origin, translated: float, flips: int] =
      ## Read divisor of round point at origin with residue 2e-9 on 𝟙.
      ##   Read it before and after translation by 10.
      ##   Count rotations about origin that move residue just past tolerance across it.
      ##     Residue crosses tolerance as largest coefficient grows.
      var point, translation, origin: Multivector
      point[Basis.origin] = 1
      point[Basis.scalarAnti] = 2e-9
      translation[Basis.E235] = 10 / 2
      translation[Basis.scalarAnti] = 1
      result.at_origin = point.divisor
      result.translated = point.moved(translation).divisor
      origin[Basis.origin] = 1
      for _ in 1..SAMPLES_BAND:
        var planes: array[2, Multivector]
        for plane in planes.mitems:
          plane = origin ∧ samplePoint() ∧ samplePoint() ∧ initElement(Basis.infinity)
        var element = samplePoint()
        element[Basis.scalarAnti] = 1.0000001e-9 * element.largest
        let rotated = element.moved(unitizeAntidot(planes[0] ⟇ planes[1]))
        if abs(rotated.divisor / element.divisor - 1) > TOLERANCE_LAW: inc result.flips


proc main() =
  ## Check every law, then print worst error of each as evidence.
  randomize(SEED)
  echo &"{NAME_ALGEBRA}: kinds Lengyel unitizes, worst |weight - 1|: {holdKinds():.1e}"
  echo &"{NAME_ALGEBRA}: products of reflections, worst |antidot square - 1|: " &
      &"{holdOperatorsMotion():.1e}"
  echo &"{NAME_ALGEBRA}: homogeneity, worst error: {holdHomogeneity():.1e}"
  echo &"{NAME_ALGEBRA}: covariance under rigid motion, worst error: {holdCovariance():.1e}"
  echo &"{NAME_ALGEBRA}: forms of type against whole forms, worst error: {holdTyped():.1e}"
  when IS_CONFORMAL:
    let (error_flat, error_motion) = holdIdentities()
    echo &"{NAME_ALGEBRA}: flat antidot against flat weight squared, worst error: " &
        &"{error_flat:.1e}"
    echo &"{NAME_ALGEBRA}: antidot kept by unit motion operator, worst error: " &
        &"{error_motion:.1e}"
    echo &"{NAME_ALGEBRA}: duality, worst relative error of divisor: {holdDuality():.1e}"
    for (selector, size, count) in countSelectors():
      echo &"{NAME_ALGEBRA}: moved round objects at deviation {size:.0e}, unitized right by " &
          &"{$selector}: {count} of {SAMPLES_MOVED}"
    let pencil = holdPencil()
    for i, step in STEPS_FAMILY:
      if step == 0: echo &"{NAME_ALGEBRA}: pencil t = 0, divisor: {pencil[i]:.6f}"
      else:
        echo &"{NAME_ALGEBRA}: pencil t = {step:.0e}, divisor over |t|: " &
            &"{pencil[i] / step:.6f}"
    let (count_rule, count_exact) = countReflectionsBack()
    echo &"{NAME_ALGEBRA}: planes through sphere and back misread, rule {count_rule}, " &
        &"exact test {count_exact}, of {REFLECTIONS_BACK}"
    when DIMENSIONS == 5:
      for (name, found, expected) in readOperatorsMotion():
        echo &"{NAME_ALGEBRA}: {name}, divisor {found:.6g}, expected {expected:.6g}"
      let (at_origin, translated, flips) = readBand()
      echo &"{NAME_ALGEBRA}: round point with residue 2e-9 on antiscalar, divisor at origin " &
          &"{at_origin:.3g}, translated by 10 {translated:.3g}"
      echo &"{NAME_ALGEBRA}: residue 1.0000001e-9 of largest coefficient, rotations about " &
          &"origin that change branch: {flips} of {SAMPLES_BAND}"
    for (size, misread, as_round) in countReflectionsFar():
      echo &"{NAME_ALGEBRA}: planes at deviation {size:.0e} through sphere and back, misread " &
          &"{misread}, taken for round {as_round}, of {REFLECTIONS_BACK}"


when isMainModule: main()
