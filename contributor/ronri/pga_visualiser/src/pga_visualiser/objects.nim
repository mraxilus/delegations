## Name what object is, and incidence questions visualiser asks, in algebra's own words.
##
## Module is specialised to 4D RGA, i.e. 3D Euclidean space.
##   Grade 1 is point, grade 2 is line, grade 3 is plane.
##   Grades 0 and 4 are scalar and antiscalar, carrying no geometry to draw.
## Multivector in, multivector or scalar out.
##   Nothing here names Euclidean quantity; lifting one in or reading one out is
##   `boundary.nim`'s job alone. See `euclid.nim` header for which side owns what.
## Every sign and argument order is pinned by suite case against classical closed form.
##   Classical form lives in test, algebra lives here.
## Size is judged against object's own scale, never against absolute tolerance.
##   Library's `TOLERANCE_ABS` (1e-9) is absolute.
##     Join of points metre apart one unit out carries coefficients near 1e-12, under it.
##   Kind reads scale-free copy, and horizon weighs weight against bulk.
##   Cost: rounding of zero standing alone reads as object too.
##     `isRounding` judges it against factors that made it, where caller holds them.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import pga

# Fail early rather than emit meaningless picture from algebra of wrong dimension.
static:
  doAssert DIMENSIONS == 4 and IS_RIGID,
    &"Visualiser draws 3D Euclidean space, so it needs 4D rigid PGA, i.e. " &
    &"`--define:pga.dimensions=4 --define:pga.is_conformal=false`; got `{DIMENSIONS}` " &
    &"with conformal `{IS_CONFORMAL}`."



#[ Type Definitions ]#

type  #  Define kind of geometry k-vector stands for.
  Kind* {.pure.} = enum  ## Define geometry k-vector stands for in 4D RGA.
    Point,  ## Mark grade 1.
    Line,  ## Mark grade 2.
    Plane,  ## Mark grade 3.



#[ Parts ]#

template bases*[B: static Bases](t: typedesc[MultivectorOf[B]]): Bases =
  ## Read bases library's form `t` holds, as `Multivector2` holds six of bivector.
  ##   Read off form rather than listed.
  ##     So routine reading part of multivector names bases library itself names for that part.
  B


func isWithin*(m: Multivector, bases: Bases): bool =
  ## Report whether every coefficient of `m` outside `bases` is zero.
  ##   For routine that reads part `bases` names alone: what it would drop must be nothing.
  ##   Exact rather than to tolerance.
  ##     Product of values holding no such part writes zero there exactly.
  ##     Each of its terms multiplies by zero.
  ##     NaN there is part.
  for b in Basis:
    if b notin bases and m[b] != 0.0: return false
  true


func isFinite*(m: Multivector): bool =
  ## Report whether every coefficient of `m` is finite, neither NaN nor infinite.
  for b in Basis:
    if m[b].classify in {fcNan, fcInf, fcNegInf}: return false
  true



#[ Scale ]#

const TOLERANCE_ROUNDING* = 2.0.pow(float(2 * DIMENSIONS - 52))
  ## Bound rounding one product of two multivectors leaves, against its factors' scales.
  ##   Each coefficient sums `2^DIMENSIONS` terms.
  ##     Each term is at most factors' largest coefficients multiplied.
  ##     Each step of sum loses `ε` of it: `2^(2·DIMENSIONS)·ε`.
  ##     `ε` is `2^-52`, spacing of doubles at one.
  ##   Sits between rounding and metre.
  ##     Point met on line joins with it to 2e-16 of factors.
  ##     Points metre apart join, about either one, to 6.7e-12 of theirs.
  ##     Measured; see `PROVENANCE.md`, Classification at any scale.


const  #  Bound largest coefficient of object that scene and preview hold; see `coefficientsHeld`.
  COEFFICIENT_MOST* = 1.0e60
    ## Hold largest coefficient at or under this.
    ##   Anchor of plane is product of two, and its norm squares that: four of them multiplied.
    ##     Double ends at 1.8e308, so 1e77 is where that leaves it.
    ##     Plane past it was drawn through origin, and 1e160 ended program.
  COEFFICIENT_LEAST* = 1.0 / COEFFICIENT_MOST
    ## Hold largest coefficient at or over this: same product then vanishes at other end.


func coefficientLargest*(m: Multivector): float =
  ## Read magnitude of largest coefficient, scale `m` carries whatever object it names.
  for b in Basis: result = max(result, abs(m[b]))


func scaleFree*(m: Multivector): Multivector =
  ## Scale `m` so its largest coefficient has magnitude one, naming same object.
  ##   Every object is homogeneous: positive multiple of it names it.
  ##   Zero where `m` is, and where its largest is subnormal, whose reciprocal overflows.
  ##   `kindInto` spells same rule inline, since frame reads it and this return copies on JS.
  let largest = m.coefficientLargest
  if largest.classify in {fcZero, fcSubnormal}: return
  (1.0 / largest) * m


func isRounding*(m: Multivector, scale: float): bool =
  ## Report whether `m` is rounding of zero, for product whose factors' scales multiply to `scale`.
  ##   Scale of factor is its `coefficientLargest`.
  ##   For caller that built `m` on spot and holds what built it: only it knows `scale`.
  m.coefficientLargest <= TOLERANCE_ROUNDING * scale



#[ Classification Tally ]#

var  #  Count classifications, and horizon tests of watched multivector, behind gate.
  IS_COUNTING_KINDS = false
    ## Say whether anyone reads how many times `kindInto` classifies multivector.
    ##   Mutable global because it is instrument, as `boundary.IS_COUNTING_POINTS_READ` is:
    ##   gated on its reader, never on build flag (Art. VII.4). Closed, each classification
    ##   pays one load and one branch.
    ##   Suite opens it, and so does page's driven check through bridge's
    ##   `nimSetCountingKinds`; desktop never does.
  COUNT_KINDS = 0  ## Count classifications since `setCountingKinds` last opened gate.
  IS_COUNTING_HORIZONS = false
    ## Say whether anyone reads how many times `isHorizon` tests `MULTIVECTOR_WATCHED`.
    ##   Instrument, gated on its reader as `IS_COUNTING_KINDS` is, at same closed cost.
    ##   Suite alone opens it, through `countHorizonTests`.
  COUNT_HORIZONS = 0  ## Count horizon tests of watched multivector since gate opened.
  MULTIVECTOR_WATCHED: Multivector
    ## Hold multivector whose horizon tests `countHorizonTests` counts.
    ##   Test of any other is not its own: plane joined to span frame tests its own horizon.


proc setCountingKinds*(is_counting: bool) =
  ## Open or close tally of classifications `kindInto` makes; opening zeroes count.
  ##   Pins cost where clock cannot: count reads same on every machine, and load never
  ##   moves it.
  if is_counting: COUNT_KINDS = 0
  IS_COUNTING_KINDS = is_counting


proc countKinds*(): int = COUNT_KINDS
  ## Report how many classifications `kindInto` made since tally last opened.


template countHorizonTests*(m: Multivector, body: untyped): int =
  ## Run `body`, and report how many times `isHorizon` tested `m` in it.
  ##   Tests of `m` alone, matched coefficient for coefficient.
  ##     Read that builds multivector of its own tests that one's horizon, which is not `m`'s.
  ##   Never nest two: inner would zero outer's count.
  MULTIVECTOR_WATCHED = m
  COUNT_HORIZONS = 0
  IS_COUNTING_HORIZONS = true
  body
  IS_COUNTING_HORIZONS = false
  COUNT_HORIZONS


func isSameCoefficients(m, n: Multivector): bool =
  ## Report whether two multivectors carry equal coefficients, each compared exactly.
  ##   For tally's match alone: geometry compares through `=~`, and `==` is poisoned.
  for b in Basis:
    if m[b] != n[b]: return false
  true



#[ Kind Classification ]#

func toLevel(read: Option[Grade]): int =
  ## Read library's grade as number, or -1 where it found none (mixed grade).
  ##   Taken by value and read through `get` with default: nothing bound, nothing copied.
  if read.isSome: int(read.get(Grade(0))) else: -1


func kindInto*(m: Multivector, kind: var Kind): bool =
  ## Name geometry multivector stands for into `kind`, and report whether it stands for any.
  ##   False for mixed grade, and for zero, scalar and antiscalar, which draw nothing.
  ##   Grade is read off `scaleFree` copy.
  ##     So library's tolerance stands relative to largest coefficient.
  ##     Coefficient under billionth of it reads as zero, at any scale.
  ##     Never off `m` alone, whose coefficients library judges against absolute 1e-9.
  ##   Copy is skipped where weight `E4` stands at one or more, as every unit-weight point's does.
  ##     Library then reads one grade off `m`.
  ##     Largest coefficient is then at least one, so copy's threshold stands at or above library's.
  ##       It keeps subset of what library keeps, largest among them, and reads same grade.
  ##     Weight alone is read, not largest: search for largest cost as much as `grade` on
  ##     desktop's debug build.
  ##   Writes `kind` rather than building `Option`.
  ##     Every frame classifies every object.
  ##     Each `Option` built or bound is copy on JS backend (read in emitted JS).
  ##   Tallied while reader counts; see `setCountingKinds`.
  # Cast covers tally alone: instrument's own state, which no caller reads as result.
  {.cast(noSideEffect).}:
    if IS_COUNTING_KINDS: inc COUNT_KINDS
  var level = if abs(m[Basis.E4]) >= 1.0: m.grade.toLevel else: -1
  if level < 0:
    # Read grade off `scaleFree` copy, its rule spelled here: its return is copy on JS backend.
    #   Product is library's, so frame asks library what `scaleFree` would.
    let largest = m.coefficientLargest
    level =
      if largest.classify in {fcZero, fcSubnormal}: default(Multivector).grade.toLevel
      else: ((1.0 / largest) * m).grade.toLevel
  case level
  of 1: kind = Kind.Point
  of 2: kind = Kind.Line
  of 3: kind = Kind.Plane
  else: return false
  true


func classify*(m: Multivector): Option[Kind] =
  ## Name geometry multivector stands for; none where `kindInto` names none.
  var kind = Kind.Point
  if m.kindInto(kind): some(kind) else: none(Kind)


func coefficientsHeld*(m: Multivector): Multivector =
  ## Hold largest coefficient of object inside `COEFFICIENT_LEAST` to `COEFFICIENT_MOST`.
  ##   Outside them it is `scaleFree` copy, which names same object.
  ##     Reader who types 1e300 thus keeps object, and never ends program.
  ##   `m` itself, bit for bit, inside them and where it names no object.
  ##     Scalar is value rather than object, so its size is what it says.
  ##     Subnormal value names none either, and draws nothing.
  ##   NaN alone, as scalar, where any coefficient is not finite.
  ##     Value stands nowhere, though `classify` can name kind for it, and camera cannot face it.
  ##     File can hold one, and refusing whole scene for it would cost reader every other object.
  ##   Scene and preview take each multivector through here, so frame asks of no object in scene.
  ##     Edit form that stands open asks for what it stages, each time that is read.
  if not m.isFinite: return initElement(Basis.scalar, NaN)
  let largest = m.coefficientLargest
  if largest in COEFFICIENT_LEAST..COEFFICIENT_MOST or m.classify.isNone: m else: m.scaleFree


func powerOfTwo*(exponent: int): float =
  ## Build `2^exponent` by doubling or halving, exact on either backend and folded at compile
  ##   time.
  result = 1.0
  for _ in 1..exponent: result *= 2.0
  for _ in 1..(-exponent): result *= 0.5


const  #  Bound norm read exactly, and scale object up or down into normal range.
  NORM_LEAST_EXACT = powerOfTwo(-450)
    ## Bound norm under which `isHorizon` reads object again at `SCALE_HORIZON_UP`.
    ##   Norm at or above it is exact, and so is any other at least `2^-30` of it.
    ##     Each square stands at or above `2^-960`, which is normal.
  SCALE_HORIZON_UP = powerOfTwo(600)
    ## Lift object whose norms both stand under `NORM_LEAST_EXACT` into normal range.
    ##   Least coefficient `2^-1074` goes to `2^-474`, whose square stays normal.
    ##   Norm under `2^-450` goes under `2^150`, whose square does not overflow.
  SCALE_HORIZON_DOWN = powerOfTwo(-600)
    ## Drop object whose norm squared overflows into normal range.
    ##   Largest coefficient under `2^1024` goes under `2^424`, whose square stays finite.


func isWeightNegligible(m: Multivector): bool =
  ## Report whether weight norm of `m` stands at or under `TOLERANCE_ABS` of its bulk norm.
  ##   For copy that `isHorizon` scales alone: page never reaches it.
  ##     So its call costs page nothing, where object in normal range reads both norms inline.
  abs((|∘m)[Basis.scalarAnti]) <= TOLERANCE_ABS * abs((|∙m)[Basis.scalar])


func isHorizon*(m: Multivector): bool =
  ## Report whether object lies wholly in horizon, i.e. whether its weight vanishes.
  ##   Weight is judged against bulk, i.e. `‖𝐦‖∘ ≤ 1e-9 ‖𝐦‖∙`, whatever its own scale.
  ##     So object reads as horizon where it stands more than billion units out.
  ##     Zero reads as horizon: it has no weight.
  ##   Norms are read again off copy scaled by power of two.
  ##     That holds where both stand under `NORM_LEAST_EXACT`, or either is infinite.
  ##     Each square underflows or overflows there.
  ##     Same object would read otherwise at another scale.
  ##     Power of two keeps every bit, and object in normal range pays two tests alone.
  ##   Tallied while suite counts tests of `m`; see `countHorizonTests`.
  # Cast covers tally alone: instrument's own state, which no caller reads as result.
  {.cast(noSideEffect).}:
    if IS_COUNTING_HORIZONS and m.isSameCoefficients(MULTIVECTOR_WATCHED): inc COUNT_HORIZONS
  let
    weight = abs((|∘m)[Basis.scalarAnti])
    bulk = abs((|∙m)[Basis.scalar])
  if weight == Inf or bulk == Inf: return isWeightNegligible(SCALE_HORIZON_DOWN * m)
  if weight < NORM_LEAST_EXACT and bulk < NORM_LEAST_EXACT:
    return isWeightNegligible(SCALE_HORIZON_UP * m)
  weight <= TOLERANCE_ABS * bulk


func isHorizonPlane*(m: Multivector): bool = classify(m) == some(Kind.Plane) and isHorizon(m)
  ## Report whether object is horizon plane.
  ##   One shape drawn as sky dome (`mesh.addDome`).
  ##     Frame assembly inserts it before anything else sharing translucent veil pass.
  ##     See `main.assembleMeshes`.



#[ Incidence Vocabulary ]#

func planeThrough*(point, direction: Multivector): Multivector =
  ## Build plane through `point` perpendicular to line along `direction`.
  ##   Unitized, so `depthAgainst` reads metric distance off it.
  ##   Weight expansion of point onto own line, i.e. `p ∧ (p ∧ d)☆`.
  ##     It is plane containing `p` whose normal is line's direction.
  ##     Library's `expandWeight`, `𝐦 ∧ 𝐧☆` in catalogue.
  unitize(expandWeight(point, wedge(point, direction)))


func depthAgainst*(plane, point: Multivector): float =
  ## Measure signed distance of unit-weight point from unitized plane.
  ##   Positive on side plane's construction direction points toward, zero on it.
  ##   Meet of plane and point is volume they span.
  ##     Its one coefficient is point's height over plane.
  ##     Antigrades 1 and 3 close to 4, *scalar* handle, not `scalarAnti`.
  ##   Argument order is `plane ∨ point`; other order negates.
  ##     Suite pins point one unit along plane's direction at exactly +1.
  wedgeAnti(plane, point)[Basis.scalar]


func centroidFolded*(centroid: Multivector, place: Multivector): Multivector =
  ## Fold one more unit-weight point into running centroid.
  ##   Sum of unit-weight points is their centroid.
  ##     Sum of `n` unit points carries weight `n` and total of coordinates.
  ##     `boundary.position` divides by signed weight.
  ##   Running sum stays multivector rather than being read to place and lifted per fold.
  ##     So accumulated weight *is* count.
  ##     Caller starts from first point and folds rest in, allocating nothing, as
  ##     `camera.widened` does.
  add(centroid, place)


func inner*(m, n: Multivector): float =
  ## Read scalar of inner product between bulks, `𝐦 ∙ 𝐧`.
  ##   For two weightless points, i.e. directions, their lengths times cosine of angle between them.
  ##     Sign says which side of each other they stand, and unit pair reads cosine alone.
  (m ∙ n)[Basis.scalar]


func distanceBetween*(p, q: Multivector): float =
  ## Measure distance between two unit-weight points.
  ##   Weight norm of joining line, i.e. `‖p ∧ q‖∘`, read from norm's `scalarAnti` handle.
  ##     For unitized points join's direction lives in weight, whose length is separation.
  normWeight(wedge(p, q))[Basis.scalarAnti]


func levelPlaneThrough*(point: Multivector): Multivector =
  ## Build horizontal plane through `point`, oriented so `depthAgainst` reads up as positive.
  ##   Joined y-then-x: x∧y join reads point one unit above at -1, y∧x at +1.
  ##     Height is what every caller means.
  ##   Unitized for `depthAgainst`'s contract.
  ##   Axes written as algebra's own weightless points, `e2` then `e1`.
  ##     They are not lifted from Euclidean directions: basis element is what world axis *is* here.
  unitize(point ∧ 1.0.e2 ∧ 1.0.e1)


func groundPlane*(): Multivector =
  ## Build plane `z = 0`, oriented up-positive.
  ##   `levelPlaneThrough` at origin: one construction, two heights, so two spellings
  ##   cannot drift. Origin is unit-weight point with no bulk, `e4`.
  levelPlaneThrough(1.0.e4)
