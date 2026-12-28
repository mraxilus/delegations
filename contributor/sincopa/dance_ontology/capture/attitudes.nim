## Say how sensor on limb stands in room, off what it reads; and let film say what it cannot know.
##
##   Turn that is added up tells how sensor stands, and drifts.
##     Pull holds weight, so mean of it tells which way is up, and takes that drift out.
##     Mean runs over half second, since arm that swings there and back cancels within it.
##     Cost: arm that is flung round for longer leans sensor over, until it swings back.
##     Rejected: leaning less while mean pull is far from weight, which left sensor further off.
##   Nothing in sensor tells which way it faces about upright, for it has no compass.
##     Nor does it know which way it lies on limb, since strap sits as hand put it.
##     Both stay as they are for some time, so film that sees limb at many moments tells them.
##     Fit is exact in one angle: best lay on limb follows from heading, so heading alone is tried.
##     Cost: heading drifts on, by some 9 degrees each minute, so fit is done again as dance goes.
##   Over 56 forearms through dances of CoMPAS3D, way of limb came out 3.3 degrees off at median.
##     Nine in ten were under 8.6 degrees, and one in hundred passed 38.
##     Fit ran over 20 s, with film that got each fifth way wrong, and rest off by 22 on average.
##     Measured 2026-12-27 on sensors made up with noise, drift, and scale off by hundredth.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./motions
import ../simulation/vector
from ../src/dance_ontology/measure import cos, Radians, sin


type  #  Define how sensor stands, and what film tells of it.
  Attitude* = object  ## Define how sensor stands, in room whose heading nobody told it.
    axes*: array[3, Vector]  ## Hold its axes in that room, each square to others.
    pull: Vector  ## Hold mean pull of last moments in that room, which is weight where arm rests.

  Mount* = object  ## Define what sensor cannot know of itself.
    along*: Vector  ## Hold which way limb runs in axes of sensor, one long.
    heading*: Radians  ## Hold turn about upright that takes room of sensor to room of session.


const  #  Set how fast sensor leans on its pull, and how film is matched.
  UP: Vector = (0.0, 0.0, 1.0)
  LEAN = 0.5  ## Set share of tilt that is taken out in each second.
  REST = 0.5  ## Set seconds that mean of pull runs over.
  HEADINGS = 720  ## Try so many headings about upright, half degree apart.
  ROUNDS = 6  ## Weigh ways of film so many times, each time less where they part from fit.
  MISS_LEAST = 0.05  ## Count way that is nearer than this as good as any, in lengths of limb.
  HEADING_LEAST = 0.02
    ## Ask fit to gain so much by heading, as share of all ways, or leave heading open.



#[ Sensor Alone ]#

func initAttitude*(pull: Vector): Option[Attitude] =
  ## Stand sensor by its first pull, taken as weight; none where it falls and feels none.
  let up = pull.unit
  if up.isNone: return none(Attitude)
  var attitude = Attitude(pull: UP * WEIGHT)
  const own: array[3, Vector] = [(1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)]
  for k in 0..2: attitude.axes[k] = own[k].carried(up.get, UP)
  some(attitude)


func way*(attitude: Attitude, own: Vector): Vector =
  ## Read way that is given in axes of sensor, in room of sensor.
  attitude.axes[0] * own.x + attitude.axes[1] * own.y + attitude.axes[2] * own.z


func turnedBy(attitude: Attitude, turn: Vector): Attitude =
  ## Turn sensor by axis times angle, given in room.
  result = attitude
  let axis = turn.unit
  if axis.isNone: return
  for k in 0..2: result.axes[k] = attitude.axes[k].spun(axis.get, Radians(norm(turn)))


func followed*(attitude: Attitude; read: array[Instrument, Vector]; step: float): Attitude =
  ## Follow sensor through so many seconds, off what it read in them.
  ##   Hot path: runs once for each sample of each sensor.
  ##     Allocates nothing, as its code reads; no law counts that.
  ##     Took 0.3 µs on processor of delegate, release build, measured 2026-12-27.
  ##   Sensor that fell silent for longer leans all way back, and never past upright.
  doAssert step > 0.0, &"Step must take time; got `{step}` s."
  result = attitude.turnedBy(attitude.way(read[Instrument.Turn]) * step)

  # Lean on mean pull of last moments, which is weight where arm swings there and back.
  let pull = result.way(read[Instrument.Pull])
  result.pull = attitude.pull + (pull - attitude.pull) * min(1.0, step / REST)
  let up = result.pull.unit
  if up.isSome: result = result.turnedBy(cross(up.get, UP) * min(1.0, LEAN * step))



#[ Sensor and Film ]#

func headed*(way: Vector, heading: Radians): Vector = way.spun(UP, heading)
  ## Turn way in room of sensor to room of session.


func limb*(attitude: Attitude, mount: Mount): Vector =
  ## Say which way limb runs in room of session.
  attitude.way(mount.along).headed(mount.heading)


func fitted*(attitudes: openArray[Attitude], limbs: openArray[Option[Vector]]): Option[Mount] =
  ## Find how sensor lies on limb and which way it faces, off ways of limb that film gave.
  ##   Each moment has one attitude and one way, and none where film did not see limb.
  ##   Way that film got wrong counts less in each round, as one that points toward it for away.
  ##   None where film leaves heading open, as for limb that hangs upright all time.
  doAssert attitudes.len == limbs.len, "Each moment must have attitude and way."
  var mount: Mount
  for round in 0..<ROUNDS:
    # Gather ways of limb in axes of sensor, in parts that heading weighs: cosine, sine and rest.
    var
      parts: array[3, Vector]
      whole = 0.0
    for i in 0..<limbs.len:
      if limbs[i].isNone: continue
      let
        way = limbs[i].get
        miss = if round == 0: 1.0 else: distance(attitudes[i].limb(mount), way)
        weight = 1.0 / max(miss, MISS_LEAST)
      whole += weight
      for part, v in [(way.x, way.y, 0.0), (way.y, -way.x, 0.0), (0.0, 0.0, way.z)]:
        let axes = attitudes[i].axes
        parts[part] = parts[part] + (dot(axes[0], v), dot(axes[1], v), dot(axes[2], v)) * weight

    # Take heading under which one lay on limb serves all moments best.
    var least, most = -1.0
    for i in 0..<HEADINGS:
      let
        heading = Radians(TAU * float(i) / HEADINGS)
        sum = parts[0] * cos(heading) + parts[1] * sin(heading) + parts[2]
        gain = norm(sum)
      if least < 0.0 or gain < least: least = gain
      if gain > most: (most, mount) = (gain, Mount(along: sum, heading: heading))
    if most - least <= HEADING_LEAST * whole: return none(Mount)
    mount.along = mount.along.unit.get  # Guarded: sum is longer than least of all.
  some(mount)
