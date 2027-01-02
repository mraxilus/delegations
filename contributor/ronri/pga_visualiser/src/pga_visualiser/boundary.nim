## Convert between algebra and picture, in one place where both languages are spoken.
##
## Everything lifting Euclidean quantity into multivector is here and nowhere else.
## So is everything reading one back out.
##   Reader asking where project leaves algebra opens one file.
##   Reader adding conversion has one place to put it.
## Geometry goes through library's own operators: support, attitude, normal, every join and meet.
##   So renderer exercises algebra it exists to show.
## Crossing itself goes through coefficient table, which is what crossing is.
##   Lift writes coefficients, and read-out reads them.
##   Lift writes into one result, not sum of one blade for each term.
##     On JS each blade and each sum allocates 16-float array outside V8's own heap.
##     Each allocation costs about 1 µs.
##     So motor's lift made 23 where it now makes one (read in emitted JS).
##   Suite holds each lift equal to its sum.
##
##   |-----------------|--------------|----------------------------------------------|
##   | Identifier      | Lengyel      | Meaning                                      |
##   |-----------------|--------------|----------------------------------------------|
##   | position        | 𝐩 ÷ pʷ       | Euclidean position of point.                 |
##   | positionSupport | sup(𝐦) = 𝐦∩  | Point of object nearest origin.              |
##   | positionAnchor  | derived      | Point to build drawing of object around.     |
##   | direction       | att(𝐦) = ⊖𝐦  | Unit direction line extends along.           |
##   | directionNormal | -𝐦☆          | Unit direction perpendicular to plane.       |
##   | directionHorizon| 𝐩 at pʷ = 0  | Unit direction horizon point stands for.  |
##   | frame           | derived      | Orthonormal pair of directions inside plane. |
##   | toMotor         | 𝐐 even grades| Eight coefficients of rigid motion.          |
##   |-----------------|--------------|----------------------------------------------|
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import pga
import ./[euclid, objects]

# Re-export both languages: module reaching for crossing needs both by definition.
#   What boundary protects is other direction: `mesh` imports `euclid` alone.
export euclid, objects



#[ Type Definitions ]#

type  #  Define rigid motion, and what crossing tally counts.
  Motor* = object  ## Define rigid motion by its eight coefficients of even grade.
    ##   Turn about line and slide along that same line, held as one value.
    ##     See `motors.nim` for algebra that builds and composes one.
    ##   Eight named floats rather than `Multivector` field.
    ##     `Camera` holds one, and JS backend deep-copies camera through `nimCopy` (Article VII.1).
    ##       Where routine returns or stores camera, as `camera.placed` and its callers do.
    ##       Where callee binds parameter to `var` it changes, as `interaction.gapDollied` does.
    ##       Never at call itself (STYLE.md §7; read in emitted JS).
    ##     Eight floats in one object cost what `Position`'s three cost.
    ##       Nested `Multivector` costs sixteen more and one object deeper.
    ##     Lifted through `toMultivector` where algebra is applied.
    ##       Algebra runs once for each frame, not once for each object.
    ##       `picking.pickWalk` derives eye and frame before its walk.
    ##       `camera.drawExtentFor` hands every reader one extent.
    ##     Same trade `mesh.directionAcross` makes, where join per segment became cross product.
    turn_x*, turn_y*, turn_z*: float
      ## Hold line direction, which is half that turns (`E41`, `E42`, `E43`).
    slide_x*, slide_y*, slide_z*: float
      ## Hold line moment, which is half that slides (`E23`, `E31`, `E12`).
    scalar*: float  ## Hold dual part that pitch of screw writes (`S`).
    antiscalar*: float = 1.0
      ## Hold weight, which is 1 where motion is none (`E1234`).
      ##   Default of 1 rather than 0, so zeroed `Camera` carries motion that moves nothing.
      ##     Zeroed motor would carry no weight at all, which names no motion.

  Crossing* {.pure.} = enum  ## Define what crossing tally counts, frames first.
    Frames,  ## Mark frames drained while tally was open, one for each `drainCrossings`.
    ToAlgebra,  ## Mark Euclidean values lifted into algebra: positions, directions and motors.
    ToEuclidean  ## Mark multivectors read back out as positions, directions and motors.

  CountsCrossing* = array[Crossing, int]  ## Define counts of frames, and values crossing each way.



#[ Read Tally ]#

var  #  Count points read back out of algebra, and motors lifted into it, behind gate.
  IS_COUNTING_POINTS_READ = false
    ## Say whether anyone reads how many points `pointFrom` reads back out of algebra.
    ##   Mutable global because it is instrument, as `timings.IS_TALLYING` is: gated on its
    ##   reader, never on build flag (Art. VII.4). Closed, each read pays one load and one
    ##   branch (read in emitted JS).
    ##   Suite opens it through `countPointsRead`; no front-end does.
  COUNT_POINTS_READ = 0  ## Count points read since `countPointsRead` opened gate.
  IS_COUNTING_LIFTS = false
    ## Say whether anyone reads how many motors `toMultivector` lifts into algebra.
    ##   Instrument, gated on its reader as `IS_COUNTING_POINTS_READ` is, at same closed cost.
    ##   Suite opens it, and so does page's driven check through bridge's `nimSetCountingLifts`;
    ##   desktop never does.
  COUNT_LIFTS = 0  ## Count motors lifted since `setCountingLifts` last opened gate.


template countPointsRead*(body: untyped): int =
  ## Run `body`, and report how many points `pointFrom` read back out of algebra in it.
  ##   Pins cost where clock cannot: count reads same on every machine, and load never
  ##   moves it. See outline suite's count case.
  ##   Never nest two: inner would zero outer's count.
  COUNT_POINTS_READ = 0
  IS_COUNTING_POINTS_READ = true
  body
  IS_COUNTING_POINTS_READ = false
  COUNT_POINTS_READ


proc setCountingLifts*(is_counting: bool) =
  ## Open or close tally of motors `toMultivector` lifts; opening zeroes count.
  ##   Each read of camera's eye or frame lifts its motor once, so count is how often stance
  ##   was read. Pins cost where clock cannot: count reads same on every machine.
  if is_counting: COUNT_LIFTS = 0
  IS_COUNTING_LIFTS = is_counting


proc countLifts*(): int = COUNT_LIFTS
  ## Report how many motors `toMultivector` lifted since tally last opened.



#[ Crossing Tally ]#

var  #  Count values crossing boundary each way, behind gate.
  IS_COUNTING_CROSSINGS = false
    ## Say whether anyone reads how many values cross boundary each way.
    ##   Instrument, gated on its reader as `IS_COUNTING_POINTS_READ` is, at same closed cost.
    ##   Front-ends open it while diagnostics are shown; desktop's `--timings` run does too.
  TALLY_CROSSING: CountsCrossing  ## Count values crossing since last `drainCrossings`.


proc setCountingCrossings*(is_counting: bool) =
  ## Open or close tally of values crossing boundary; counts wait for `drainCrossings`.
  IS_COUNTING_CROSSINGS = is_counting


proc drainCrossings*(): CountsCrossing =
  ## Take every value counted since last drain, as one frame's, and leave zero behind.
  ##   Frame counts only while tally is open, so frames it was shut for never dilute mean.
  result = TALLY_CROSSING
  if IS_COUNTING_CROSSINGS: result[Crossing.Frames] = 1
  TALLY_CROSSING = default(CountsCrossing)


func perFrame*(counts: CountsCrossing, way: Crossing): float =
  ## Report mean values crossing `way` for each frame; 0 where no frame was counted.
  if counts[Crossing.Frames] == 0: 0.0
  else: float(counts[way]) / float(counts[Crossing.Frames])


template tallyCrossing(way: Crossing, is_crossed = true) =
  ## Count one value crossing `way`, where `is_crossed` and reader counts.
  ##   `is_crossed` is read only while tally is open, so closed tally pays one load and branch.
  # Cast covers tally alone: instrument's own state, which no caller reads as result.
  {.cast(noSideEffect).}:
    if IS_COUNTING_CROSSINGS and is_crossed: inc TALLY_CROSSING[way]



#[ Multivector Conversion ]#

func toMultivector*(p: Position): Multivector =
  ## Convert Euclidean position to unit-weight grade-1 point.
  tallyCrossing(Crossing.ToAlgebra)
  result[Basis.E1] = p.x
  result[Basis.E2] = p.y
  result[Basis.E3] = p.z
  result[Basis.E4] = 1.0


func toMultivector*(d: Direction): Multivector =
  ## Convert Euclidean direction to grade-1 horizon point.
  ##   Weight is 0, so point stands for direction rather than place.
  tallyCrossing(Crossing.ToAlgebra)
  result[Basis.E1] = d.x
  result[Basis.E2] = d.y
  result[Basis.E3] = d.z


func toMultivector*(motor: Motor): Multivector =
  ## Lift rigid motion into even-grade multivector library operates on.
  ##   Tallied while reader counts; see `setCountingLifts`.
  # Cast covers tally alone: instrument's own state, which no caller reads as result.
  {.cast(noSideEffect).}:
    if IS_COUNTING_LIFTS: inc COUNT_LIFTS
  tallyCrossing(Crossing.ToAlgebra)
  result[Basis.E41] = motor.turn_x
  result[Basis.E42] = motor.turn_y
  result[Basis.E43] = motor.turn_z
  result[Basis.E23] = motor.slide_x
  result[Basis.E31] = motor.slide_y
  result[Basis.E12] = motor.slide_z
  result[Basis.E1234] = motor.antiscalar
  result[Basis.scalar] = motor.scalar


func motorSliding*(offset: Multivector): Multivector =
  ## Build rigid motion that slides by weightless `offset` point, and turns nothing.
  ##   Takes multivector rather than `Direction`.
  ##     So caller assembling offset as sum of points hands that sum straight over.
  ##     Sum goes over at whatever length it has.
  ##     Unit direction would throw length away.
  ##   Moment alone, at half offset, beside unit weight.
  ##     Such bivector antisquares to zero, so its exponential stops at two terms.
  ##     This *is* that motor rather than bivector to raise: see `motors.exp`.
  ##   Fails where `offset` holds weight or another grade: such value names no offset.
  ##     Reading three coefficients alone would drop that part in silence.
  ##     Every caller's offset has weight zero exactly.
  ##       It is difference of two unit-weight points, or sum of multiples of horizon points.
  doAssert offset.isWithin(Multivector1.bases - {Basis.origin}),
    "Slide must take weightless offset point alone; got `" & $offset & "`."
  result[Basis.E23] = 0.5 * offset[Basis.E1]
  result[Basis.E31] = 0.5 * offset[Basis.E2]
  result[Basis.E12] = 0.5 * offset[Basis.E3]
  result[Basis.E1234] = 1.0


func toMotorInto*(m: Multivector, motor: var Motor) =
  ## Read rigid motion back out of motor, into `motor`.
  ##   Fails where `m` holds odd-grade part: such value names no rigid motion.
  ##     Reading even grades alone would drop that part in silence.
  ##     Product of motors holds none.
  ##     Fails before its tally, as read handing no value out counts no crossing.
  ##   Writes field by field: camera stores motor each frame.
  ##     `Motor` returned and assigned is two copies on JS backend (read in emitted JS).
  doAssert m.isWithin(MultivectorEven.bases),
    "Rigid motion must read motor of even grade alone; got `" & $m & "`."
  tallyCrossing(Crossing.ToEuclidean)
  motor.turn_x = m[Basis.E41]
  motor.turn_y = m[Basis.E42]
  motor.turn_z = m[Basis.E43]
  motor.slide_x = m[Basis.E23]
  motor.slide_y = m[Basis.E31]
  motor.slide_z = m[Basis.E12]
  motor.scalar = m[Basis.scalar]
  motor.antiscalar = m[Basis.E1234]


func toMotor*(m: Multivector): Motor =
  ## Read rigid motion back out of motor; see `toMotorInto`.
  m.toMotorInto(result)



#[ Object Interrogation ]#

func positionInto*(m: Multivector, place: var Position, scale = 0.0): bool =
  ## Write Euclidean position of point into `place`, and report whether it has one.
  ##   False where point lies in horizon, as direction has no place.
  ##     There weight is no more than `TOLERANCE_ABS` of bulk, as `isHorizon` judges it.
  ##     That holds whatever point's own scale.
  ##   `scale` is for caller that built `m` on spot: its factors' scales multiplied.
  ##     Weight no more than `TOLERANCE_ABS` of it reads none too.
  ##       So meet whose operands run parallel, or lie in each other, reads none.
  ##       It does not read rounding's place.
  ##   Divides by signed weight rather than weight norm, so antipodal points stay distinct.
  ##   Bulk is read off coefficients, not library's norm.
  ##     `placeObject` reads every point, and `pointFrom` every outline point of every frame.
  ##   Writes `place` field by field rather than building `Option`.
  ##     Every frame places every point.
  ##     Each `Option` built is copy on JS backend (read in emitted JS).
  let
    weight = m[Basis.E4]
    bulk = sqrt(m[Basis.E1] * m[Basis.E1] + m[Basis.E2] * m[Basis.E2] + m[Basis.E3] * m[Basis.E3])
  if abs(weight) <= TOLERANCE_ABS * max(bulk, scale): return false
  place.x = m[Basis.E1] / weight
  place.y = m[Basis.E2] / weight
  place.z = m[Basis.E3] / weight
  tallyCrossing(Crossing.ToEuclidean)
  true


func position*(m: Multivector, scale = 0.0): Option[Position] =
  ## Read Euclidean position of point; none where `positionInto` writes none.
  var place: Position
  if m.positionInto(place, scale): some(place) else: none(Position)


func positionSupport*(m: Multivector): Option[Position] =
  ## Read point of object nearest origin, i.e. orthogonal projection of origin onto object.
  ##   None where object passes through origin, as support then vanishes.
  position(∩m)


func positionAnchorInto*(m: Multivector, at: var Position): bool =
  ## Choose point of object to build its drawing around into `at`, and report whether it has one.
  ##   Support point where object misses origin, origin itself where it does not.
  ##   False where object lies in horizon, as it then has no finite point at all.
  ##     `at` then keeps what it held.
  ##   Tests horizon only where support is none; private twin below takes answer held.
  ##   Writes `at` field by field, as `positionInto` does: frame anchors every line and plane.
  if positionInto(∩m, at): return true
  if m.isHorizon: return false
  at.x = 0
  at.y = 0
  at.z = 0
  true


func positionAnchorInto(m: Multivector, is_horizon: bool, at: var Position): bool =
  ## Choose point of object to build its drawing around into `at`, given its horizon answer.
  ##   For read here holding `isHorizon(m)` already, as `readLineInto` does.
  ##     One test serves each read. Same rule as twin above, which tests horizon itself.
  if positionInto(∩m, at): return true
  if is_horizon: return false
  at.x = 0
  at.y = 0
  at.z = 0
  true


func positionAnchor*(m: Multivector): Option[Position] =
  ## Choose point of object to build its drawing around; see `positionAnchorInto`.
  var at: Position
  if m.positionAnchorInto(at): some(at) else: none(Position)


# Four readers of direction share one `scale`, as `position` takes it.
#   Default zero refuses only no direction at all: object read as it stands, at own scale.
#   Caller that built `m` on spot passes its factors' scales multiplied.
#     Direction no more than `TOLERANCE_ABS` of that reads none.
#     Pair that runs parallel names none.
# Each has twin taking `is_horizon`, `isHorizon(m)` read here holds already; plain reader tests
#     it and forwards.
#   Twins are private: `readLineInto` and `readPlaneInto` test once and hand answer to each read.
#     So no caller hands in answer that disagrees with its value.
# Each writes its direction field by field into `toward`, as `euclid.normalizeInto` does.
#   Each reports whether it holds; `toward` keeps what it held where it does not.
#   Frame reads direction of every line and plane.
#     Each `Option` built is copy on JS backend (read in emitted JS).
#   Public reader building `Option` wraps each, for caller off frame's path.
func directionInto(m: Multivector, is_horizon: bool, toward: var Direction, scale = 0.0): bool =
  ## Read unit direction line extends along.
  ##   False where line lies in horizon (`isHorizon`), as its attitude then vanishes.
  if is_horizon: return false
  let attitude = ⊖m
  result = normalizeInto(
    Direction(x: attitude[Basis.E1], y: attitude[Basis.E2], z: attitude[Basis.E3]), toward, scale
  )
  tallyCrossing(Crossing.ToEuclidean, result)


func direction*(m: Multivector, scale = 0.0): Option[Direction] =
  ## Read unit direction line extends along, testing horizon itself.
  var toward: Direction
  if directionInto(m, m.isHorizon, toward, scale): some(toward) else: none(Direction)


func directionHorizonInto(
  m: Multivector, is_horizon: bool, toward: var Direction, scale = 0.0
): bool =
  ## Read unit direction horizon point stands for.
  ##   False where point has weight, as it then names place rather than direction.
  if not is_horizon: return false
  result = normalizeInto(Direction(x: m[Basis.E1], y: m[Basis.E2], z: m[Basis.E3]), toward, scale)
  tallyCrossing(Crossing.ToEuclidean, result)


func directionHorizonInto*(m: Multivector, toward: var Direction, scale = 0.0): bool =
  ## Read unit direction horizon point stands for into `toward`, testing horizon itself.
  directionHorizonInto(m, m.isHorizon, toward, scale)


func directionHorizon*(m: Multivector, scale = 0.0): Option[Direction] =
  ## Read unit direction horizon point stands for, testing horizon itself.
  var toward: Direction
  if m.directionHorizonInto(toward, scale): some(toward) else: none(Direction)


func directionNormalHorizonInto(
  m: Multivector, is_horizon: bool, toward: var Direction, scale = 0.0
): bool =
  ## Read unit direction normal to pencil of directions horizon line stands for.
  ##   Line's weight lives in `E41`/`E42`/`E43`.
  ##   `E23`/`E31`/`E12` survive in horizon.
  ##     They carry same normal finite plane's attitude would leave there, unnormalized.
  ##     Confirmed component for component against `(⊖ plane)[E23], [E31], [E12]`.
  ##   False where line has weight, as it then runs along direction, not perpendicular to
  ##   pencil of them.
  if not is_horizon: return false
  result =
    normalizeInto(Direction(x: m[Basis.E23], y: m[Basis.E31], z: m[Basis.E12]), toward, scale)
  tallyCrossing(Crossing.ToEuclidean, result)


func directionNormalHorizon*(m: Multivector, scale = 0.0): Option[Direction] =
  ## Read unit direction normal to horizon line's pencil, testing horizon itself.
  var toward: Direction
  if directionNormalHorizonInto(m, m.isHorizon, toward, scale): some(toward) else: none(Direction)


func directionNormalInto(
  m: Multivector, is_horizon: bool, toward: var Direction, scale = 0.0
): bool =
  ## Read unit direction perpendicular to plane.
  ##   Antidual is negated so normal runs along plane's own weight gˣ, gʸ, gᶻ.
  ##   False where plane lies in horizon (`isHorizon`), as horizon has no normal in
  ##   Euclidean space.
  if is_horizon: return false
  let normal = -(☆m)
  result = normalizeInto(
    Direction(x: normal[Basis.E1], y: normal[Basis.E2], z: normal[Basis.E3]), toward, scale
  )
  tallyCrossing(Crossing.ToEuclidean, result)


func directionNormalInto*(m: Multivector, toward: var Direction, scale = 0.0): bool =
  ## Read unit direction perpendicular to plane into `toward`, testing horizon itself.
  directionNormalInto(m, m.isHorizon, toward, scale)


func directionNormal*(m: Multivector, scale = 0.0): Option[Direction] =
  ## Read unit direction perpendicular to plane, testing horizon itself.
  var toward: Direction
  if m.directionNormalInto(toward, scale): some(toward) else: none(Direction)


type ReadingLine* {.pure.} = enum  ## Define which reads of line hold, after one horizon test.
  Through  ## Mark line with weight: its anchor and unit direction were written.
  Across  ## Mark horizon line: unit normal of its pencil was written.
  Nothing  ## Mark that neither read holds.


func readLineInto*(m: Multivector; at: var Position; toward, normal: var Direction): ReadingLine =
  ## Read line `m` as placing needs it, testing horizon once, into `at`, `toward` and `normal`.
  ##   Line with weight writes its anchor and unit direction.
  ##   Horizon line writes unit normal of its pencil.
  ##   Fields of read that does not hold keep what they held.
  ##   Takes value alone, so no caller hands in horizon answer that disagrees with it.
  ##   Writes field by field, as `positionInto` does: placing reads every line of frame.
  # Read each into local first, so read that holds alone leaves caller's fields as they were.
  var
    anchor: Position
    axis: Direction
  let
    is_horizon = m.isHorizon
    has_anchor = positionAnchorInto(m, is_horizon, anchor)
    has_axis = directionInto(m, is_horizon, axis)
  if has_anchor and has_axis:
    at.setTo(anchor)
    toward.setTo(axis)
    return ReadingLine.Through
  var pencil: Direction
  if not directionNormalHorizonInto(m, is_horizon, pencil): return ReadingLine.Nothing
  normal.setTo(pencil)
  ReadingLine.Across


func readPlaneInto*(m: Multivector; support: var Position; normal: var Direction): bool =
  ## Read support and unit normal of plane `m`, testing horizon once, and report whether both
  ##   hold. False for horizon plane, which has neither; fields keep what they held then.
  ##   Support is origin where plane passes through it, as `positionAnchor` reads it.
  ##   Takes value alone, so no caller hands in horizon answer that disagrees with it.
  var
    anchor: Position
    perpendicular: Direction
  let
    is_horizon = m.isHorizon
    has_anchor = positionAnchorInto(m, is_horizon, anchor)
    has_normal = directionNormalInto(m, is_horizon, perpendicular)
  if not (has_anchor and has_normal): return false
  support.setTo(anchor)
  normal.setTo(perpendicular)
  true



#[ Plane Frame ]#

func spanPerpendicularInto*(
  anchor: Position, normal: Direction; first, second: var Direction
): bool =
  ## Derive orthonormal pair perpendicular to `normal`, through `anchor`, into `first` and `second`.
  ##   Reports whether both resolve.
  ##   Built as `frame` spans plane's own axes.
  ##     So caller holding normal read some other way still spans it algebraically.
  ##     It spans through joins and antiduals, not raw cross product.
  ##   Pair is arbitrary up to rotation about `normal`; only plane it spans is meaningful.
  ##     `anchor` only fixes where spanning joins are built through.
  ##   False only where library's antiduals fail to resolve, which no unit `normal` causes.
  ##     `first` may hold its axis then: caller reads neither.
  ##   Writes each axis field by field rather than building `Option` of pair.
  ##     Frame spans every plane, and every horizon line; each `Option` is copy on JS backend.

  # Pick world axis least aligned with normal, so joins below stay well conditioned.
  const axes_world = [
    Direction(x: 1, y: 0, z: 0),
    Direction(x: 0, y: 1, z: 0),
    Direction(x: 0, y: 0, z: 1),
  ]
  let alignments = [abs(normal.x), abs(normal.y), abs(normal.z)]
  var index_least = 0
  for i in 1..2:
    if alignments[i] < alignments[index_least]: index_least = i
  let axis_world = axes_world[index_least]

  # Span plane through anchor holding both helper axis and normal.
  #   Its own normal is perpendicular to both, so it lies inside plane `normal` spans.
  let
    anchor_point = anchor.toMultivector
    normal_point = normal.toMultivector
    plane_first = anchor_point ∧ axis_world.toMultivector ∧ normal_point
  if not plane_first.directionNormalInto(first): return false

  # Repeat against first axis, to obtain second axis perpendicular to it inside plane.
  let plane_second = anchor_point ∧ first.toMultivector ∧ normal_point
  plane_second.directionNormalInto(second)


func spanPerpendicular*(anchor: Position, normal: Direction): Option[(Direction, Direction)] =
  ## Derive orthonormal pair perpendicular to `normal`; see `spanPerpendicularInto`.
  var first, second: Direction
  if spanPerpendicularInto(anchor, normal, first, second): some((first, second))
  else: none((Direction, Direction))


func frameInto*(anchor: Position, normal: Direction, axes: var FramePlane): bool =
  ## Derive orthonormal pair inside plane through `anchor` normal to `normal`, into `axes`.
  ##   Reports whether pair resolves.
  ##   For caller holding plane's anchor and normal already, as placing does.
  ##   False only where `spanPerpendicularInto` resolves none.
  ##     Caller reads no field of `axes` then.
  ##   `normal` is written last, so `axes.normal` may be argument itself.
  if not spanPerpendicularInto(anchor, normal, axes.axis_first, axes.axis_second): return false
  axes.normal.setTo(normal)
  true


func frame*(anchor: Position, normal: Direction): Option[FramePlane] =
  ## Derive orthonormal pair inside plane through `anchor` normal to `normal`; see `frameInto`.
  var axes: FramePlane
  if frameInto(anchor, normal, axes): some(axes) else: none(FramePlane)


func frame*(m: Multivector): Option[FramePlane] =
  ## Derive orthonormal pair of directions lying inside plane.
  ##   Pair is arbitrary up to rotation about normal; only plane it spans is meaningful.
  ##   None where plane lies in horizon, as it then spans no Euclidean directions.
  let
    normal = directionNormal(m)
    anchor = positionAnchor(m)
  if normal.isNone or anchor.isNone: return
  frame(anchor.get, normal.get)


func directionFromInto*(m: Multivector, toward: var Direction) =
  ## Read weightless point back out as direction, at its own length, into `toward`.
  ##   For caller that carried direction through algebra and wants it whole, as camera's frame does.
  ##     Length is part of answer, so nothing normalizes and nothing refuses.
  ##   Writes field by field: frame carries three axes.
  ##     Each `Direction` returned is copy on JS backend.
  tallyCrossing(Crossing.ToEuclidean)
  toward.x = m[Basis.E1]
  toward.y = m[Basis.E2]
  toward.z = m[Basis.E3]


func directionFrom*(m: Multivector): Direction =
  ## Read weightless point back out as direction, at its own length; see `directionFromInto`.
  m.directionFromInto(result)


func pointFromInto*(m: Multivector, place: var Position) =
  ## Read point assembled through algebra back out as place, into `place`; see `pointFrom`.
  ##   Writes field by field: frame reads two for each line drawn and each axis.
  ##     Each `Position` returned is copy on JS backend.
  let weight = m[Basis.E4]
  doAssert weight != 0.0, &"Assembled point must carry weight, its assembly is wrong; got `{m}`."
  tallyCrossing(Crossing.ToEuclidean)
  # Cast covers tally alone: instrument's own state, which no caller reads as result.
  {.cast(noSideEffect).}:
    if IS_COUNTING_POINTS_READ: inc COUNT_POINTS_READ
  place.x = m[Basis.E1] / weight
  place.y = m[Basis.E2] / weight
  place.z = m[Basis.E3] / weight


func pointFrom*(m: Multivector): Position =
  ## Read point assembled through algebra back out as place.
  ##   Every caller builds `m` as unit-weight point plus weightless directions.
  ##     So weight is exactly one and read cannot refuse.
  ##   Weight is tested against zero alone, not against bulk as `position` tests it.
  ##     Assembled weight is exact, and bulk only says how far out point stands.
  ##       Horizon drawn past `1 / TOLERANCE_ABS` read as direction there.
  ##       Assert then stopped frame.
  ##   Asserted rather than defaulted: zero weight here means assembly upstream is wrong.
  ##   Tallied while suite counts; see `countPointsRead`.
  ##   Writes `result` through `pointFromInto`, so value returned is built once.
  m.pointFromInto(result)


func pointAlong*(place: Position, direction: Direction, length: float): Position =
  ## Place point `length` along `direction` from `place`, i.e. 𝐩 + s𝐝.
  ##   Unit-weight point plus weightless one, scaled: sum keeps weight one, so read cannot
  ##   refuse. Each coordinate is one product and one sum, as Euclidean offset would be.
  pointFrom(add(place.toMultivector, wedge(length, direction.toMultivector)))
