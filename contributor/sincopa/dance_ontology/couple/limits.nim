## Say how far each joint of dancer goes, how near its end it stands, and which way is easier.
##
##   Every limit is one number read off directions of links, with its slope.
##     So solver is told which way eases joint, and never tries steps to find out.
##   Two limits differ from those of `simulation/`, on evidence of real couple.
##     Evidence is CMU motion capture, subjects 60 and 61 dancing salsa, eight trials.
##       `PROVENANCE.md`, Couple as points, gives how it was read, and its figures.
##     Direction of upper arm: published edge of ten men refuses 30.3 in 100 of their arm-moments.
##       Most hang little behind body, where men's trunks were strapped into shell.
##       Sixteen adults of Haering 2015 moved free, so here they decide too below horizontal.
##         Then 0.02 in 100 lie outside.
##     Turn of upper arm about its own line is read off middle of shoulder's range.
##       Read off hanging arm, window seemed to change with each direction, since arm there is pole.
##       Off middle, everyday poses of issue 622 share one window, whose inner end leans one way.
##       Cost: reading has no meaning for arm that points straight away from middle, across back.
##         No shoulder reaches there, and edge refuses it.
##   Limit has two marks: its end, which study or table gives, and ease before it.
##     Solver keeps `MARGIN` inside end, so no pose it returns stands at one.
##     Strain is nought until ease starts, and one at end.
##
##   |----------------|---------------------------------------------|-------------------------|
##   | Code           | Authority                                   | Meaning                 |
##   |----------------|---------------------------------------------|-------------------------|
##   | `MIDDLE`       | mean joint axis, Engin and Chen, Table 3.1  | middle of reach         |
##   | `EDGES`        | Eq. 3.2.1 of same, and Haering, Fig. 15a    | furthest from middle    |
##   | `ROLL_UPPER`   | Humphries 2016, 125 degrees out to side     | furthest turned out     |
##   | `rollLower`    | hand behind back, AAOS, and hand to belly   | furthest turned in      |
##   | `BEND_UPPER`   | AAOS elbow flexion 150, held to 145         | furthest elbow bends    |
##   | `WRIST_UPPER`  | AAOS wrist, 70 to 80, held to 60            | furthest wrist bends    |
##   | `WAIST_UPPER`  | clinical thoracic rotation                  | furthest chest turns    |
##   |----------------|---------------------------------------------|-------------------------|

{.experimental: "strictFuncs".}

import std/math

import ../simulation/[shoulder, vector]
from ../src/dance_ontology/measure import Degrees, Radians


type  #  Define reading of limit with its slopes, and joints limits hold.
  Joint* {.pure.} = enum  ## Define joints whose ends make pose uncomfortable.
    Reach,  ## Mark direction of upper arm, against edge of shoulder.
    Roll,  ## Mark upper arm turned about its own line.
    Bend,  ## Mark elbow.
    Wrist,
    Waist  ## Mark chest turned on hips.

  Reading* = object  ## Define how far past mark joint stands, and how that changes.
    past*: float  ## Hold radians past mark: negative inside.
    by_upper*: Vector  ## Hold slope by unit direction of upper arm, in chest's mirrored terms.
    by_fore*: Vector  ## Hold slope by unit direction of forearm, same terms.

const  #  Set ends of joints, ease before each, and margin solver keeps.
  MARGIN* = degToRad(6.0)  ## Keep joint this far inside its end: room for rounding and for comfort.
  EASE* = degToRad(25.0)  ## Start strain this far before end of reach, of roll and of elbow.
  BEND_UPPER* = degToRad(145.0)
  WRIST_UPPER* = degToRad(60.0)
  EASE_WRIST* = degToRad(20.0)
  WAIST_UPPER* = degToRad(40.0)
  EASE_WAIST* = degToRad(15.0)
  ROLL_UPPER* = degToRad(40.0)
    ## Bound roll outward, off forearm that points up with arm out to side.
    ##   Arm out to side and turned 125 degrees out reads 38, and hand behind head 34.
  ROLL_LOWER_SIDE = degToRad(-157.0)
    ## Bound roll inward with arm out to side: forearm 70 degrees down from level.
  ROLL_LEAN_FORE = degToRad(37.0)
    ## Set lean of inward end for arm straight ahead: forearm 30 degrees under level there.
  ROLL_LEAN_BACK = degToRad(100.0)
    ## Set lean of inward end for arm straight back: hand up back passes, as people reach it.
  COUNT_EDGES = 120  ## Count meridians edge is kept on: three degrees apart.
  STEP_TRACE = 0.5  ## Step out along meridian by this many degrees while edge is traced.
  BREAK_TRACE = 3.0
    ## Close break in adults' union narrower than this many degrees, as `shoulder` does.
  SPREAD_EDGES = 2
    ## Take least edge of this many meridians either side, then their mean.
    ##   So kept edge has no step, and lies inside published one wherever that turns outward.

const MIDDLE* = AXES_MEAN[2]
  ## Name middle of shoulder's reach: out to side, some fore, little under level.


func edgeAt(meridian: int): float {.compileTime.} =
  ## Trace one meridian out from middle to where neither men nor adults reached further.
  ##   Adults decide below level alone: near vertical their figure is read poorly.
  let
    φ = 2.0 * PI * float(meridian) / COUNT_EDGES
    across = AXES_MEAN[0] * cos(φ) + AXES_MEAN[1] * sin(φ)
    men = radToDeg(float(edgeMen(Radians(φ))))
  var
    held = 0.0
    θ = 0.0
  while θ < 180.0 and θ - held <= BREAK_TRACE:
    let
      direction = MIDDLE * cos(degToRad(θ)) + across * sin(degToRad(θ))
      elevation = radToDeg(arccos(clamp(-direction.z, -1.0, 1.0)))
      plane = radToDeg(arctan2(direction.y, direction.x)) + 180.0
      i = min(int(plane), OUTLINE_ADULTS.high - 1)
      adults = OUTLINE_ADULTS[i] + (OUTLINE_ADULTS[i+1] - OUTLINE_ADULTS[i]) * (plane - float(i))
    if θ <= men or (elevation <= 90.0 and elevation <= adults): held = θ
    θ += STEP_TRACE
  degToRad(held)


#  List edge of shoulder by meridian round `MIDDLE`, in radians, from first joint axis.
const EDGES* = block:
  var traced, least, edges: array[COUNT_EDGES, float]
  for i in 0..<COUNT_EDGES: traced[i] = edgeAt(i)
  for i in 0..<COUNT_EDGES:
    least[i] = traced[i]
    for k in -SPREAD_EDGES..SPREAD_EDGES:
      least[i] = min(least[i], traced[(i+k+COUNT_EDGES) mod COUNT_EDGES])
  for i in 0..<COUNT_EDGES:
    for k in -SPREAD_EDGES..SPREAD_EDGES:
      edges[i] += least[(i+k+COUNT_EDGES) mod COUNT_EDGES] / float(2 * SPREAD_EDGES + 1)
  edges


func reach*(upper: Vector): Reading =
  ## Read how far unit direction of upper arm lies past edge of shoulder.
  ##   Slope is exact but at meridians edge is kept on, where edge turns.
  let
    (x, y, z) = (dot(AXES_MEAN[0], upper), dot(AXES_MEAN[1], upper), dot(MIDDLE, upper))
    flat = max(1e-9, x * x + y * y)
    across = sqrt(flat)
    around = arctan2(y, x) / (2.0 * PI)
    at = (if around < 0.0: around + 1.0 else: around) * COUNT_EDGES
    i = min(int(at), COUNT_EDGES - 1)
    (edge, edge_next) = (EDGES[i], EDGES[(i+1) mod COUNT_EDGES])
    rise = (edge_next - edge) * COUNT_EDGES / (2.0 * PI)
  result.past = arctan2(across, z) - edge - (edge_next - edge) * (at - float(i))
  result.by_upper = MIDDLE * (-across) + (AXES_MEAN[0] * x + AXES_MEAN[1] * y) * (z / across) -
      (AXES_MEAN[1] * x - AXES_MEAN[0] * y) * (rise / flat)


func rollLower*(upper: Vector): tuple[at, slope: float] =
  ## Bound roll inward by how far fore arm points, with slope of that bound.
  if upper.y > 0.0: (ROLL_LOWER_SIDE + ROLL_LEAN_FORE * upper.y, ROLL_LEAN_FORE)
  else: (ROLL_LOWER_SIDE + ROLL_LEAN_BACK * upper.y, ROLL_LEAN_BACK)


const UP_MIDDLE = block:  #  Hold way up, made square to `MIDDLE`: forearm that reads nought there.
  let up = (x: 0.0, y: 0.0, z: 1.0) - MIDDLE * MIDDLE.z
  up * (1.0 / norm(up))


func roll*(upper, fore: Vector): tuple[at: float, by_upper, by_fore: Vector] =
  ## Read how far upper arm is turned about its own line: nought up, positive outward.
  ##   Zero is carried from middle of reach to arm by least rotation, so it never spins on its way.
  ##   Slope by arm's direction has two parts: zero that is carried, and forearm seen along arm.
  let
    sum = MIDDLE + upper
    share = 1.0 / (1.0 + dot(MIDDLE, upper))
    zero = UP_MIDDLE - sum * (dot(sum, UP_MIDDLE) * share)
    side = cross(upper, zero)
    (along_zero, along_side) = (dot(fore, zero), dot(fore, side))
    flat = max(1e-9, along_zero * along_zero + along_side * along_side)
    square = side * along_zero - zero * along_side
  result.at = arctan2(along_side, along_zero)
  result.by_fore = square * (1.0 / flat)
  result.by_upper = square * (-dot(fore, upper) / flat) + cross(MIDDLE, upper) * share


func rollPast*(upper, fore: Vector, before: float): Reading =
  ## Read how far roll is past its window, less `before`, weighed by sine of elbow's bend.
  ##   Straight arm shows no roll, so its reading fades to nought there and never jams pose.
  ##   Past middle of far side, nearer end is one that counts.
  ##   Nought inside window: negative reading would push arm that needs no push.
  let
    read = roll(upper, fore)
    lower = rollLower(upper)
    middle = 0.5 * (lower.at + ROLL_UPPER)
    bend = dot(upper, fore)
    sine = sqrt(max(1e-12, 1.0 - bend * bend))
  var at = read.at
  if at - middle > PI: at -= 2.0 * PI
  elif at - middle < -PI: at += 2.0 * PI
  let
    is_out = at > middle
    past = if is_out: at - ROLL_UPPER + before else: lower.at + before - at
    sign = if is_out: 1.0 else: -1.0
  if past <= 0.0: return
  result.past = past * sine
  result.by_fore = read.by_fore * (sign * sine) - upper * (past * bend / sine)
  result.by_upper = read.by_upper * (sign * sine) - fore * (past * bend / sine)
  if not is_out: result.by_upper.y += lower.slope * sine


func strainFor*(past, ease: float): float = clamp(1.0 + past / ease, 0.0, 1.0)
  ## Say how much of ease before end is spent, by radians past that end: nought at ease, one at end.
