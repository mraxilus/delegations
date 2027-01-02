## Hold Euclidean quantities, and arithmetic picture is built out of.
##
## Far side of algebra boundary.
##   Nothing here knows what multivector is, and nothing above may teach it.
##   `mesh`, which turns geometry into GPU primitives, imports this alone, so
##   `Multivector` is not type it can name.
##   Crossing happens in one place, `boundary.nim`.
##   Geometry that crosses is placed in `objects.nim` and `tessellate.nim`.
## Two sides answer different questions.
##   *Where object stands* is algebra's: scene object, world-space camera, ray cast from screen.
##     Lattice line, axis and anything in horizon are algebra's too.
##   *How geometry becomes triangles* is not.
##     Plane's disc and line's ribbon are stand-ins drawn for eye, carrying no geometric meaning.
##     They are built with quickest arithmetic.
## `Position` and `Direction` stay separate types because they do not mix.
##   Difference of two positions is direction; position offset by direction is position.
##   Grade-1 multivector's weight coefficient decides which it holds.
##     So confusing them silently drops perspective divide; type makes that uncompilable.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/[math, options]

# Take one thing from algebra's directory, deliberately.
#   `algebra.nim` is metric and grade constants and names no multivector (asserted by
#   layout tool). Sharing tolerance beats second one that could drift.
import pga/algebra



#[ Type Definitions ]#

type  #  Define Euclidean position and direction, frame of plane, and angle of ring.
  Position* = object  ## Define Euclidean position, in world units.
    x*, y*, z*: float

  Direction* = object  ## Define Euclidean direction, in world units.
    x*, y*, z*: float

  FramePlane* = object  ## Define orthonormal pair of directions spanning plane.
    axis_first*, axis_second*: Direction
    normal*: Direction  ## Give unit direction perpendicular to plane; same as `directionNormal(m)`.

  RingAngle* = tuple[cos_angle, sin_angle: float]
    ## Define one entry of fixed ring of angles: cosine and sine caller weights two arms by.
    ##   See `onCircleAt`.


# Forbid exact comparison, as every coordinate below is accumulated float.
func `==`*(p, q: Position): bool {.error:
  "Use approximate comparison, `=~`, or compare coordinates directly."
.}


func `==`*(d, e: Direction): bool {.error:
  "Use approximate comparison, `=~`, or compare coordinates directly."
.}



#[ Euclidean Arithmetic ]#

# Operators write `result` field by field, never as constructor.
#   JS backend `nimCopy`s constructor assigned to `result`; field writes are plain stores
#   (read in emitted JS). `framing.reachNear` subtracts once per object per frame.
#   `noinit`, as every path writes every field.
#     C then skips zero fill, and emits stores constructor did (read in emitted C).
#   Same float operations in same order, so results stay bit-identical.
#   Cost: three statements where one constructor named each field.
func `+`*(p: Position, d: Direction): Position {.noinit.} =
  ## Move position by direction.
  result.x = p.x + d.x
  result.y = p.y + d.y
  result.z = p.z + d.z


func `-`*(p: Position, d: Direction): Position {.noinit.} =
  ## Move position against direction.
  result.x = p.x - d.x
  result.y = p.y - d.y
  result.z = p.z - d.z


func `-`*(p, q: Position): Direction {.noinit.} =
  ## Subtract positions to obtain direction separating them.
  result.x = p.x - q.x
  result.y = p.y - q.y
  result.z = p.z - q.z


func `-`*(d: Direction): Direction {.noinit.} =
  ## Reverse direction.
  result.x = -d.x
  result.y = -d.y
  result.z = -d.z


func `+`*(d, e: Direction): Direction {.noinit.} =
  ## Add directions, e.g. to compose ray from steps along independent axes.
  result.x = d.x + e.x
  result.y = d.y + e.y
  result.z = d.z + e.z


func `*`*(scale: float, d: Direction): Direction {.noinit.} =
  ## Scale direction.
  result.x = scale * d.x
  result.y = scale * d.y
  result.z = scale * d.z


func toView*(place, origin: Position): Position {.noinit.} =
  ## Read world `place` about view origin `origin`, as every calculation of frame reads it.
  ##   Two doubles near each other subtract exactly, so place near eye keeps every bit.
  result.x = place.x - origin.x
  result.y = place.y - origin.y
  result.z = place.z - origin.z


func toWorld*(place, origin: Position): Position {.noinit.} =
  ## Read `place`, held about view origin `origin`, about world origin, as storage holds it.
  ##   Rounds to world's doubles: far out, remainder finer than their step is lost.
  result.x = origin.x + place.x
  result.y = origin.y + place.y
  result.z = origin.z + place.z


func rebased*(place: Position; origin_from, origin_to: Position): Position {.noinit.} =
  ## Read `place`, held about `origin_from`, about `origin_to` instead.
  ##   Origins' difference first: two near each other cancel exactly.
  ##     So place keeps every bit it had where both origins stand near it.
  result.x = (origin_from.x - origin_to.x) + place.x
  result.y = (origin_from.y - origin_to.y) + place.y
  result.z = (origin_from.z - origin_to.z) + place.z


func setTo*(place: var Position, source: Position) =
  ## Write `source`'s coordinates into `place`, one by one.
  ##   Never assigned whole.
  ##     On JS backend that is copy, or share of storage where source is call's answer.
  ##     `place` is written again in later frames.
  place.x = source.x
  place.y = source.y
  place.z = source.z


func setTo*(heading: var Direction, source: Direction) =
  ## Write `source`'s components into `heading`, one by one; see `setTo` for position.
  heading.x = source.x
  heading.y = source.y
  heading.z = source.z


func dot*(d, e: Direction): float = d.x * e.x + d.y * e.y + d.z * e.z
  ## Get inner product of directions.


func cross*(d, e: Direction): Direction =
  ## Get direction perpendicular to both, right-handed.
  ##   Picture's own across-vector, for ribbon line is drawn as.
  ##     Which way line runs is algebra's answer; how wide its quad is drawn is not.
  ##   `mesh.directionAcross` is its one caller.
  ##     Suite holds it equal to join it replaced, `directionNormal(tail ∧ head ∧ eye)`,
  ##     sign included.
  Direction(
    x: d.y * e.z - d.z * e.y,
    y: d.z * e.x - d.x * e.z,
    z: d.x * e.y - d.y * e.x,
  )


func norm*(d: Direction): float = sqrt(dot(d, d))
  ## Get magnitude of direction.


func normalizeInto*(d: Direction, unit: var Direction, scale = 0.0): bool =
  ## Scale direction to unit magnitude into `unit`, and report whether it has magnitude.
  ##   False where direction has no magnitude, as it names no direction at all.
  ##     `unit` then keeps what it held.
  ##   Magnitude is judged against `scale`, size of what direction was read from.
  ##     False where it is no more than `TOLERANCE_ABS` of that.
  ##     Default zero refuses zero alone, as direction of any length names one.
  ##     Never against absolute tolerance: line metre long one unit out runs along
  ##     direction of length 7e-12.
  ##   Writes `unit` field by field rather than building `Option`.
  ##     Frame reads direction of every line and plane.
  ##     Each `Option` built is copy on JS backend (read in emitted JS).
  let magnitude = d.norm
  if magnitude <= TOLERANCE_ABS * scale: return false
  unit.x = d.x / magnitude
  unit.y = d.y / magnitude
  unit.z = d.z / magnitude
  true


func normalize*(d: Direction, scale = 0.0): Option[Direction] =
  ## Scale direction to unit magnitude; none where `normalizeInto` writes none.
  var unit: Direction
  if d.normalizeInto(unit, scale): some(unit) else: none(Direction)


func positionOnLineNearest*(support: Position; toward: Direction; place: Position): Position =
  ## Find point of line through `support` along `toward` that stands nearest `place`.
  ##   Orthogonal projection, by components.
  ##     Frame reads it for every line it draws and picks.
  ##     Frame builds no multivector for it (Art. VII.1).
  ##   `toward` of any length. `support` itself where it has none.
  ##   Writes `result` by components: `Position` sum returned is copy on JS backend.
  let length_squared = dot(toward, toward)
  if length_squared == 0.0:
    result.setTo(support)
    return
  let along = dot(place - support, toward) / length_squared
  result.x = support.x + along * toward.x
  result.y = support.y + along * toward.y
  result.z = support.z + along * toward.z


func unitRing*[N: static int](segments: Positive): array[N, RingAngle] =
  ## Resolve `N` entries of ring stepped `segments` ways round circle.
  ##   Entry `i` sits at angle `2*PI*i/segments`.
  ##   `Positive`, since ring of no segments has no step: its angles would divide by zero.
  ##   One generator for every fixed ring project walks.
  ##     It serves plane rim and horizon line's great circle (`mesh.UNIT_CIRCLE_RIM`).
  ##       Table holds one entry past wrap, so closing segment lands on value `cos(2*PI)` takes.
  ##     It serves plane's outline loop and horizon line's outline bands too.
  ##     Third hand-rolled table would be third chance to disagree about what ring means.
  ##   Called at start-up rather than at compile time.
  ##     Compile-time `cos` need not agree with each backend's own in last bit.
  ##     Suites hold these points equal to multivector sums they replaced.
  for i in 0..<N:
    let angle = (2.0 * PI * float(i)) / float(segments)
    result[i] = (cos_angle: cos(angle), sin_angle: sin(angle))


func onCircleAtInto*(
  centre: Position;
  arm_first, arm_second: Direction;
  cos_angle, sin_angle: float;
  place: var Position;
) =
  ## Step round circle whose trigonometry caller already holds, into `place`.
  ##   Centre, plus two radius-long arms weighted by given cosine and sine.
  ##   Trig-free core of `onCircle`, for callers walking fixed ring of angles.
  ##     Rim table and shader's static corner buffer are such callers.
  ##     Each caller pays each angle's trigonometry once.
  ##   Writes `place` field by field: plane's outline steps round its whole circle each frame.
  ##     `place` may be `centre`: each coordinate reads own axis of `centre` alone.
  place.x = centre.x + cos_angle * arm_first.x + sin_angle * arm_second.x
  place.y = centre.y + cos_angle * arm_first.y + sin_angle * arm_second.y
  place.z = centre.z + cos_angle * arm_first.z + sin_angle * arm_second.z


func onCircleAt*(
  centre: Position; arm_first, arm_second: Direction; cos_angle, sin_angle: float
): Position {.noinit.} =
  ## Step round circle whose trigonometry caller already holds; see `onCircleAtInto`.
  onCircleAtInto(centre, arm_first, arm_second, cos_angle, sin_angle, result)


func onCircle*(centre: Position; arm_first, arm_second: Direction; angle: float): Position =
  ## Step round circle: centre, plus two radius-long arms weighted by angle.
  ##   Picture's own circle.
  ##     Disc is not geometric object; it is stand-in for plane, which is infinite.
  ##       So its rim and fan are stepped here rather than assembled as multivector sums.
  ##   Arms arrive already scaled; which plane they span is `boundary.frame`'s answer.
  ##   Held equal to multivector sum, point for point, by suite.
  onCircleAt(centre, arm_first, arm_second, cos(angle), sin(angle))
