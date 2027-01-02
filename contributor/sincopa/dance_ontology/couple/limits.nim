## Say how far each joint of dancer goes, how near its end it stands, and which way is easier.
##
##   Every limit is one number read off directions of links, with its slope.
##     So solver is told which way eases joint, and never tries steps to find out.
##   Two limits differ from those of `simulation/`, on evidence of people who moved free.
##     Measured salsa checks both, and sets no number here.
##       It is 18 dancers of CoMPAS3D, which nobody may sell with, and subjects 60 and 61 of CMU.
##       `PROVENANCE.md`, Comfort and pain, gives how each was read, and its figures.
##     Direction of upper arm: published edge of ten men refuses arm that hangs close to body.
##       Their trunks were strapped into shell, and everybody lets arm hang there.
##       Sixteen adults of Haering 2015 moved free, so here they decide too below horizontal.
##         Dancers agree, since 16 of 18 let arm hang there.
##         Then 0.04 in 100 of arm-moments of 18 dancers lie outside.
##         Someone of them goes into 97 in 100 of directions that are left inside.
##       Farthest of twenty-six people is no comfort, so arm also stays within reach of dancers.
##         Behind own chest it goes 60 degrees while it hangs, and 45 while it is level.
##           Clinic gives both: 60 as shoulder extends, and 45 as level arm draws back.
##             Second one is recalled, and nobody read it at source.
##           999 in 1000 arm-moments of 60 and 61 lie within 54, where `MARGIN` stops solver.
##           With level arm, middle one of 18 dancers goes 26, and furthest 55.
##         Cost: dancer as supple as study's best reaches 13 degrees further, and is refused.
##     Turn of upper arm about its own line is read off middle of shoulder's range.
##       Read off hanging arm, window seemed to change with each direction, since arm there is pole.
##       Off middle, everyday poses of issue 622 share one window, whose ends lean.
##       Outward end comes in as arm hangs and as it goes back, where shoulder turns out least.
##         One end for all let forearm of hanging arm go 100 degrees out, and 148 behind body.
##         998 in 1000 arm-moments of 60 and 61 stand 6 degrees or more inside end as it leans.
##       Cost: reading has no meaning for arm that points straight away from middle, across back.
##         No shoulder reaches there, and edge refuses it.
##   Neck is given by score, so solver judges it and never eases it.
##     Its ends are middles of 5th and 95th percentile there, least of two sexes and two sides.
##       Those were read on 192 men and 22 women, each way by itself.
##     Between ways its end is that of ellipsoid, since neck turned whole way bends little.
##       Shape is expected, and nobody measured it here.
##   Legs are given by score too, so solver judges them and never eases them.
##     Knee bends one way alone, so way shin folds shows how far thigh is turned in socket of hip.
##       It is read about line of thigh, off way that shin folds where thigh only swings.
##     Cost: leg bent by under `KNEE_STRAIGHT` shows no such way, so its turn is not judged.
##   Limit has two marks: its end, which study or table gives, and ease before it.
##     Solver keeps `MARGIN` inside end, so no pose it returns stands at one.
##
##   |----------------|---------------------------------------------|-------------------------|
##   | Code           | Authority                                   | Meaning                 |
##   |----------------|---------------------------------------------|-------------------------|
##   | `MIDDLE`       | mean joint axis, Engin and Chen, Table 3.1  | middle of reach         |
##   | `EDGES`        | Eq. 3.2.1 of same, and Haering, Fig. 15a    | furthest from middle    |
##   | `BEHIND_LOW`   | AAOS shoulder, 60 extended                  | furthest back, hanging  |
##   | `BEHIND_LEVEL` | clinical horizontal abduction, 40 to 45     | furthest back, level    |
##   | `rollUpper`    | Humphries 2016, 125 degrees out to side     | furthest turned out     |
##   |                | about 80 while arm hangs or goes back       |                         |
##   | `rollLower`    | hand behind back, AAOS, and hand to belly   | furthest turned in      |
##   | `CLIMB_UPPER`  | Architect, 2026-12-26, on four pictures     | furthest up own back    |
##   | `BEND_UPPER`   | AAOS, and middle of 5th and 95th percentile | furthest elbow bends    |
##   |                | of men in NASA-STD-3000, 3.3.2.3.1-1        |                         |
##   | `WRIST_UPPER`  | AAOS wrist, 70 to 80, held to 60            | furthest wrist bends    |
##   | `WAIST_UPPER`  | clinical thoracic rotation                  | furthest chest turns    |
##   | `NECK_…`       | NASA-STD-3000, Figure 3.3.2.3.1-1           | furthest head goes      |
##   | `THIGH_…`      | AAOS hip: 120 ahead, 30 back, 45 out, 30 in | furthest thigh goes     |
##   | `THIGH_TURN`   | AAOS hip, 45 turned out and 45 turned in    | furthest thigh turns    |
##   | `KNEE_UPPER`   | AAOS knee, 135                              | furthest knee bends     |
##   |----------------|---------------------------------------------|-------------------------|

{.experimental: "strictFuncs".}

import std/math

import ../simulation/[shoulder, vector]
from ../simulation/rig import HUMAN
from ../src/dance_ontology/measure import Degrees, Radians


type  #  Define reading of limit with its slopes, and joints limits hold.
  Joint* {.pure.} = enum  ## Define joints whose ends make pose uncomfortable.
    Reach,  ## Mark direction of upper arm, against edge of shoulder.
    Roll,  ## Mark upper arm turned about its own line, hand up own back too (`climb`).
    Bend,  ## Mark elbow.
    Wrist,
    Waist  ## Mark chest turned on hips.

  Reading* = object  ## Define how far past mark joint stands, and how that changes.
    past*: float  ## Hold radians past mark: negative inside.
    by_upper*: Vector  ## Hold slope by unit direction of upper arm, in chest's mirrored terms.
    by_fore*: Vector  ## Hold slope by unit direction of forearm, same terms.

const  #  Set ends of joints, and margin solver keeps.
  MARGIN* = degToRad(6.0)  ## Keep joint this far inside its end: room for rounding and for comfort.
  BEND_UPPER* = degToRad(150.0)  ## Bound fold of elbow: hand on own shoulder needs 148.
  WRIST_UPPER* = degToRad(60.0)
  WAIST_UPPER* = degToRad(40.0)
  NECK_AHEAD* = degToRad(52.0)
  NECK_BACK* = degToRad(84.0)
  NECK_ASIDE* = degToRad(49.0)
  NECK_TURN* = degToRad(86.0)  ## Bound turn of head either way, with neck upright.
  THIGH_AHEAD* = degToRad(120.0)
  THIGH_BACK* = degToRad(30.0)
  THIGH_OUT* = degToRad(45.0)
  THIGH_IN* = degToRad(30.0)
  THIGH_TURN* = degToRad(45.0)  ## Bound turn of thigh in its socket, off way that knee points.
  KNEE_UPPER* = degToRad(135.0)
  KNEE_STRAIGHT* = degToRad(10.0)  ## Read way knee points from this much bend on.
  ROLL_UPPER_SIDE = degToRad(39.0)
    ## Bound roll outward with arm level or higher, off forearm that points up with arm out to side.
    ##   Arm out to side and turned 125 degrees out reads 38, and hand behind head 34.
  ROLL_LEAN_LOW = degToRad(20.0)
    ## Set how much sooner roll outward ends for arm that hangs: turned 80 degrees out there.
  ROLL_LEAN_HIGH = degToRad(20.0)
    ## Set how much sooner it ends for arm over level, so arm out to side turns no more than 125.
  ROLL_LEAN_DOWN_AHEAD = degToRad(16.0)
    ## Set how much sooner it ends for arm both ahead and under level, for same end there.
  ROLL_LEAN_AFT = degToRad(55.0)
    ## Set how much sooner it ends for arm straight back: still about 80 degrees out.
  ROLL_LEAN_AHEAD = degToRad(10.0)
    ## Set how much sooner it ends for arm straight ahead, so level arm turns 125 out all round.
    ##   Without it arm ahead turned 135, read as clinic does off forearm level with floor.
  ROLL_LOWER_SIDE = degToRad(-157.0)
    ## Bound roll inward with arm out to side: forearm 70 degrees down from level.
  ROLL_LEAN_FORE = degToRad(37.0)
    ## Set lean of inward end for arm straight ahead: forearm 30 degrees under level there.
  ROLL_LEAN_BACK = degToRad(100.0)
    ## Set lean of inward end for low arm straight back, so that hand comes behind own back.
    ##   It fades from 30 degrees under level up to level, where no hand goes up own back.
    ##   How far hand climbs there is `climb` to say, since roll shows little of it.
  CLIMB_UPPER* = -0.61
    ## Bound height of wrist behind own back, in lengths of upper arm over shoulder: 19 cm under.
    ##   Highest that couple dance is 24 cm under, and lowest that Architect refused is 14.
    ##   Read as radians, since link that lies along back lifts wrist by about its own length.
  CLIMB_BACK = -0.10
    ## Read wrist as behind own back from this far behind shoulder on, in same lengths.
    ##   Trunk and neck fill what lies between back and front there, so no arm stands in between.
  CLIMB_IN = 0.15  ## Read wrist as behind it from this far outside shoulder inward.
  CLIMB_ELBOW: Vector = (0.0, -0.6, -0.8)  ## Set way of elbow there: low and behind.
  CLIMB_NEAR = 0.50  ## Read elbow as there, by dot with that way: within 60 degrees.
  SPARE_BACK = 6.0  ## Let end rise so far as wrist comes ahead, for each length.
  SPARE_IN = 4.0  ## Let end rise so far as wrist comes outside shoulder, for each length.
  SPARE_ELBOW = 4.0  ## Let end rise so far as elbow leaves its place, for each length.
  LINK_FORE = float(HUMAN.fore) / float(HUMAN.upper)  ## Measure forearm in lengths of upper arm.
  BEHIND_LOW* = 60.0
    ## Bound how far behind own chest arm goes, in degrees, while it is 30 or more under level.
  BEHIND_LEVEL* = 45.0  ## Bound same for level arm; between two, and above, it runs straight.
  COUNT_EDGES = 120  ## Count meridians edge is kept on: three degrees apart.
  STEP_TRACE = 0.5  ## Step out along meridian by this many degrees while edge is traced.
  BREAK_TRACE = 3.0
    ## Close break in adults' union narrower than this many degrees, as `shoulder` does.
  SPREAD_EDGES = 2
    ## Take least edge of this many meridians either side, then their mean.
    ##   So kept edge has no step, and lies inside published one wherever that turns outward.

const MIDDLE* = AXES_MEAN[2]
  ## Name middle of shoulder's reach: out to side, some fore, little under level.


func roomNeck*(nod, tilt, look: float): float =
  ## Read how far neck stands inside its end, along way it is bent and turned, in radians.
  ##   Under nought is past it. `Stoop` says what each of three is.
  let
    ahead = nod / (if nod > 0.0: NECK_AHEAD else: NECK_BACK)
    share = sqrt(ahead * ahead + (tilt / NECK_ASIDE)^2 + (look / NECK_TURN)^2)
  if share < 1e-9: return NECK_ASIDE
  sqrt(nod * nod + tilt * tilt + look * look) * (1.0 / share - 1.0)


func roomLeg*(thigh, shin: Vector): float =
  ## Read how far leg stands inside its nearest end, in radians: one of hip, or one of knee.
  ##   Both ways are unit long, as hips see them: out, ahead and up. Under nought is past end.
  let
    ahead = arctan2(thigh.y, -thigh.z)
    aside = arcsin(clamp(thigh.x, -1.0, 1.0))
    bend = arccos(clamp(dot(thigh, shin), -1.0, 1.0))
    # Carry way that shin of hanging thigh folds, which is back, along as thigh swings up.
    share = -thigh.y / max(1.0 - thigh.z, 1e-9)
    back = (0.0, -1.0, 0.0) - (thigh - (0.0, 0.0, 1.0)) * share
    aside_back = cross(thigh, back)
    turned = arctan2(dot(shin, aside_back), dot(shin, back))
  result = min(
    min(THIGH_AHEAD - ahead, THIGH_BACK + ahead), min(THIGH_OUT - aside, THIGH_IN + aside))
  result = min(result, KNEE_UPPER - bend)
  if bend > KNEE_STRAIGHT: result = min(result, THIGH_TURN - abs(turned))


func behindMost*(up: float): float =
  ## Bound how far behind own chest arm goes, in radians, by how far up its direction points.
  degToRad(BEHIND_LOW - (BEHIND_LOW - BEHIND_LEVEL) * 2.0 * max(0.0, up + 0.5))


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


func behindAt(meridian: int): float {.compileTime.} =
  ## Trace one meridian out from middle to where arm comes too far behind own chest.
  let
    φ = 2.0 * PI * float(meridian) / COUNT_EDGES
    across = AXES_MEAN[0] * cos(φ) + AXES_MEAN[1] * sin(φ)
  while result < 180.0:
    let direction = MIDDLE * cos(degToRad(result)) + across * sin(degToRad(result))
    if -direction.y > sin(behindMost(direction.z)): break
    result += STEP_TRACE
  degToRad(result - STEP_TRACE)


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
    edges[i] = min(edges[i], behindAt(i))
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


func rollUpper*(upper: Vector): tuple[at: float, slope: Vector] =
  ## Bound roll outward by how low and how far ahead or back arm points, with slope of that bound.
  result.at = ROLL_UPPER_SIDE
  if upper.z < 0.0:
    result.at += ROLL_LEAN_LOW * upper.z
    result.slope.z = ROLL_LEAN_LOW
  else:
    result.at -= ROLL_LEAN_HIGH * upper.z
    result.slope.z = -ROLL_LEAN_HIGH
  if upper.y < 0.0:
    result.at += ROLL_LEAN_AFT * upper.y
    result.slope.y = ROLL_LEAN_AFT
    return
  result.at -= ROLL_LEAN_AHEAD * upper.y
  result.slope.y = -ROLL_LEAN_AHEAD
  if upper.z < 0.0:
    result.at += ROLL_LEAN_DOWN_AHEAD * upper.y * upper.z
    result.slope.y += ROLL_LEAN_DOWN_AHEAD * upper.z
    result.slope.z += ROLL_LEAN_DOWN_AHEAD * upper.y


func rollLower*(upper: Vector): tuple[at: float, slope: Vector] =
  ## Bound roll inward by how far fore arm points, with slope of that bound.
  if upper.y > 0.0:
    return (ROLL_LOWER_SIDE + ROLL_LEAN_FORE * upper.y, (0.0, ROLL_LEAN_FORE, 0.0))
  let low = clamp(-2.0 * upper.z, 0.0, 1.0)
  result.at = ROLL_LOWER_SIDE + ROLL_LEAN_BACK * low * upper.y
  result.slope.y = ROLL_LEAN_BACK * low
  if low > 0.0 and low < 1.0: result.slope.z = -2.0 * ROLL_LEAN_BACK * upper.y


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


func rollInside*(at: float, upper: Vector): tuple[by: float, is_out: bool] =
  ## Read how far roll stands inside its nearer end, and whether that is outward one.
  ##   Past middle of far side, nearer end is one that counts.
  let
    (lower, higher) = (rollLower(upper).at, rollUpper(upper).at)
    middle = 0.5 * (lower + higher)
  var turned = at
  if turned - middle > PI: turned -= 2.0 * PI
  elif turned - middle < -PI: turned += 2.0 * PI
  result.is_out = turned > middle
  result.by = if result.is_out: higher - turned else: turned - lower


func rollPast*(upper, fore: Vector, before: float): Reading =
  ## Read how far roll is past its window, less `before`, weighed by sine of elbow's bend.
  ##   Straight arm shows no roll, so its reading fades to nought there and never jams pose.
  ##   Nought inside window: negative reading would push arm that needs no push.
  let
    read = roll(upper, fore)
    (inside, is_out) = rollInside(read.at, upper)
    bend = dot(upper, fore)
    sine = sqrt(max(1e-12, 1.0 - bend * bend))
    past = before - inside
    sign = if is_out: 1.0 else: -1.0
  if past <= 0.0: return
  result.past = past * sine
  result.by_fore = read.by_fore * (sign * sine) - upper * (past * bend / sine)
  result.by_upper = read.by_upper * (sign * sine) - fore * (past * bend / sine)
  let slope = if is_out: -rollUpper(upper).slope else: rollLower(upper).slope
  result.by_upper = result.by_upper + slope * sine


func climb*(upper, fore: Vector): Reading =
  ## Read how far hand behind own back stands past highest place it bears there.
  ##   Shoulder is turned in and drawn back at once there, so it hurts inside end of each alone.
  ##   End gives way without step where wrist comes ahead or outside, or elbow leaves its place.
  ##     So hand at own mouth, across own front or behind neck from above never meets it.
  let
    wrist = upper + fore * LINK_FORE
    (ahead, aside, away) = (
      max(0.0, wrist.y - CLIMB_BACK), max(0.0, wrist.x - CLIMB_IN),
      max(0.0, CLIMB_NEAR - dot(upper, CLIMB_ELBOW)))
    by_wrist = (
      x: (if aside > 0.0: -SPARE_IN else: 0.0), y: (if ahead > 0.0: -SPARE_BACK else: 0.0), z: 1.0)
  result.past = wrist.z - CLIMB_UPPER - SPARE_BACK * ahead - SPARE_IN * aside - SPARE_ELBOW * away
  result.by_upper = by_wrist
  result.by_fore = by_wrist * LINK_FORE
  if away > 0.0: result.by_upper = result.by_upper + CLIMB_ELBOW * SPARE_ELBOW
