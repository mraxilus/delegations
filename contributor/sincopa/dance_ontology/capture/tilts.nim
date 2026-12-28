## Find how camera on stand is tilted, and how high its lens is, off dancers that it saw.
##
##   |---------|-------------------------------------------------------------------------|
##   | Code    | Meaning                                                                 |
##   |---------|-------------------------------------------------------------------------|
##   | Glimpse | marks of one dancer in picture, at one moment                           |
##   | Tilt    | how far down camera looks, how far it rolls, and how high its lens is   |
##   | tilted  | tilt off glimpses of whole dance, or none where they are too few        |
##   | camera  | that camera in room: over nought of floor, looking along y              |
##   |---------|-------------------------------------------------------------------------|
##
##   Dancer stands upright on mean, and stature of both is known.
##     So feet say where on floor dancer stands, and rest of body has to rise straight over them.
##     Camera that is thought to tilt otherwise puts hips, shoulders and ears beside feet.
##   Dancers lean each way in turn, and all moments of dance are weighed together.
##     Mark that lies far off counts for little, as one that reader put on other dancer.
##   Zoom has to be known: longer one looks like dancers who stand nearer.
##     Left free, fit kept zoom 8 to 12% off (`PROVENANCE.md`).
##   Height of lens may be known or not. Where it is, tilt comes out twice as near.
##   Each half of dance is asked alone too, and how far their answers part says how sure tilt is.
##   Cost: camera has to stand still, and to see feet. One that moves needs tilt at each moment.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./cameras
from ./attitudes {.all.} import solved
import ../couple/figure
import ../simulation/vector

export cameras


type  #  Define what camera saw of dancers, and how it stands.
  Mark* {.pure.} = enum  ## Define mark that lies middle between left and right of body.
    Foot, Hip, Chest, Ear

  Glimpse* = object  ## Define what camera saw of one dancer at one moment.
    dancer*: Dancer
    marks*: array[Mark, Option[array[2, float]]]
      ## Hold each mark across to right and down, from middle of picture, in heights of picture.

  Turn {.pure.} = enum  ## Define what is sought of camera, last one only where nobody measured it.
    Down, Roll, High

  Tilt* = object  ## Define how camera on stand is held.
    turns: array[Turn, float]
    apart*: float  ## Hold angle in radians between tilts that two halves of dance give.

  Miss = object  ## Define how far one mark lies beside line that rises from feet.
    off: array[2, float]  ## Hold it across and down, in metres about where dancer stands.
    weight: float  ## Hold how much it counts: near one whole, and far one for little.

const  #  Set what body is like, and how marks are weighed.
  SHARES: array[Mark, float] = [Mark.Foot: 0.078, Mark.Hip: 0.53, Mark.Chest: 0.82, Mark.Ear: 0.932]
    ## Set height of each mark as share of stature, feet as they are held through dance.
    ##   Read off two dancers of Harmony4D. Hips 4% higher or lower moved no tilt by 0.1 degrees.
  SPREAD = 0.08  ## Count mark that lies so many metres off for half.
  LOST = ln(1.0 + 144.0)  ## Weigh mark that tilt cannot place as one that lies metre off.
  FAR_LEAST = 0.1  ## Take place as ahead of camera from so many metres on.
  SINK_LEAST = 1e-3  ## Take feet as under horizon where sight to them sinks by such share.

const  #  Set how tilt is sought.
  GLIMPSES_LEAST* = 100  ## Ask for so many glimpses with feet in each half: five seconds of two.
  DOWNS = [-10.0, 0.0, 10.0, 20.0, 30.0, 40.0, 50.0, 60.0]
    ## Start from best of these, in degrees. From level alone, camera on high shelf was not found.
  HIGH_FIRST = 1.4  ## Start so high where nobody measured it, in metres: other starts led to same.
  STEPS: array[Turn, float] = [Turn.Down: 1e-4, Turn.Roll: 1e-4, Turn.High: 1e-3]
    ## Read slope over steps so small.
  HIGH_LEAST = 0.1  ## Let no lens stand lower than this, in metres.
  ROUNDS_MOST = 30  ## Bound rounds: 20 real cameras took 15 at most.
  DAMPINGS_MOST = 8  ## Damp one round so often, before it counts as last one.
  GAIN_LEAST = 1e-7  ## Stop where round gains less than this share of cost.



#[ Camera ]#

func down*(tilt: Tilt): float = tilt.turns[Turn.Down]
  ## Read how far camera looks down from level, in radians.

func roll*(tilt: Tilt): float = tilt.turns[Turn.Roll]
  ## Read how far it is rolled clockwise as it sees, in radians.

func high*(tilt: Tilt): float = tilt.turns[Turn.High]
  ## Read how high its lens stands over floor, in metres.


func camera*(tilt: Tilt; focal, aspect: float): Camera =
  ## Stand camera over nought of floor, looking along y.
  let
    ahead: Vector = (0.0, cos(tilt.down), -sin(tilt.down))
    right: Vector = (1.0, 0.0, 0.0)
  Camera(
    ahead: ahead, aspect: aspect, at: (0.0, 0.0, tilt.high), focal: focal, right: right,
    up: cross(right, ahead)).rolled(tilt.roll)



#[ Marks ]#

func missed(camera: Camera; glimpse: Glimpse; mark: Mark; stature: float): Option[Miss] =
  ## Measure how far mark lies beside line that rises from feet.
  ##   None where camera missed one of them, and where that tilt can place neither.
  if glimpse.marks[Mark.Foot].isNone or glimpse.marks[mark].isNone: return
  let
    (foot, seen) = (glimpse.marks[Mark.Foot].get, glimpse.marks[mark].get)
    sight = camera.ahead * camera.focal + camera.right * foot[0] - camera.up * foot[1]
  if -sight.z < SINK_LEAST * camera.focal: return

  # Find where dancer stands, then where mark over that place falls in picture.
  let
    stands = sight * ((camera.at.z - SHARES[Mark.Foot] * stature) / -sight.z)
    place: Vector = (stands.x, stands.y, SHARES[mark] * stature - camera.at.z)
    far = dot(place, camera.ahead)
  if far < FAR_LEAST: return
  let
    metres = norm(stands) / camera.focal
    off = [
      (dot(place, camera.right) / far * camera.focal - seen[0]) * metres,
      (-dot(place, camera.up) / far * camera.focal - seen[1]) * metres]
  some(Miss(off: off, weight: 1.0 / (1.0 + (off[0]^2 + off[1]^2) / SPREAD^2)))


func cost(
  tilt: Tilt; glimpses: openArray[Glimpse]; statures: array[Dancer, float]; focal: float
): float =
  ## Weigh how far all marks lie off under one tilt.
  let camera = tilt.camera(focal, 1.0)
  for glimpse in glimpses:
    if glimpse.marks[Mark.Foot].isNone: continue
    for mark in Mark.Hip..Mark.Ear:
      if glimpse.marks[mark].isNone: continue
      let miss = camera.missed(glimpse, mark, statures[glimpse.dancer])
      result += (if miss.isSome: -ln(miss.get.weight) else: LOST)



#[ Search ]#

func moved(tilt: Tilt; by: array[Turn, float]): Tilt =
  ## Turn camera on by so much, and lift it.
  result = tilt
  for turn, amount in by: result.turns[turn] += amount
  result.turns[Turn.High] = max(HIGH_LEAST, tilt.turns[Turn.High] + by[Turn.High])


func settled(
  start: Tilt; glimpses: openArray[Glimpse]; statures: array[Dancer, float]; focal: float;
  free: set[Turn]
): Tilt =
  ## Move tilt to nearest one under which marks lie least off, by what is free to move.
  ##   Kept whole past forty lines, since each round is one derivation.
  result = start
  var
    cost = result.cost(glimpses, statures, focal)
    damping = 1e-3
  for _ in 1..ROUNDS_MOST:
    # Gather how marks press on each thing that is free, and how much each gives.
    let camera = result.camera(focal, 1.0)
    var
      nudged: array[Turn, Camera]
      gives: array[Turn, array[Turn, float]]
      press: array[Turn, float]
    for turn in Turn:
      var by: array[Turn, float]
      by[turn] = STEPS[turn]
      nudged[turn] = result.moved(by).camera(focal, 1.0)
      if turn notin free: gives[turn][turn] = 1.0
    for glimpse in glimpses:
      for mark in Mark.Hip..Mark.Ear:
        let miss = camera.missed(glimpse, mark, statures[glimpse.dancer])
        if miss.isNone: continue
        var slopes: array[Turn, array[2, float]]
        for turn in free:
          let other = nudged[turn].missed(glimpse, mark, statures[glimpse.dancer])
          if other.isNone: continue
          for axis in 0..1:
            slopes[turn][axis] = (other.get.off[axis] - miss.get.off[axis]) / STEPS[turn]
        for axis in 0..1:
          for a in free:
            press[a] += miss.get.weight * slopes[a][axis] * miss.get.off[axis]
            for b in free: gives[a][b] += miss.get.weight * slopes[a][axis] * slopes[b][axis]

    # Step where that leads, and shorter each time that it leads to worse.
    var is_done = true
    for _ in 1..DAMPINGS_MOST:
      var rows: array[3, Vector]
      for a in Turn:
        var row = gives[a]
        row[a] *= 1.0 + damping
        rows[ord(a)] = (row[Turn.Down], row[Turn.Roll], row[Turn.High])
      if abs(dot(rows[0], cross(rows[1], rows[2]))) == 0.0: return
      let
        step = rows.solved((-press[Turn.Down], -press[Turn.Roll], -press[Turn.High]))
        next = result.moved([step.x, step.y, step.z])
        cost_next = next.cost(glimpses, statures, focal)
      if cost_next < cost:
        is_done = cost - cost_next < GAIN_LEAST * cost
        (result, cost, damping) = (next, cost_next, 0.2 * damping)
        break
      damping = max(1e-4, damping) * 6.0
    if is_done: return


func tilted*(
  glimpses: openArray[Glimpse]; statures: array[Dancer, float]; focal: float; high = none(float)
): Option[Tilt] =
  ## Find tilt off glimpses of whole dance, first moment first.
  ##   Statures are in metres, in shoes of that dance. Focal is in heights of picture.
  ##   With `high`, caller says how many metres over floor lens stands.
  ##   None where either half of dance holds too few glimpses of feet.
  ##   Linear in glimpses: 600 of them take some 5 ms.
  doAssert focal > 0.0 and focal < Inf, &"Focal must be some length; got `{focal}`."
  for stature in statures:
    doAssert stature > 0.0 and stature < Inf, &"Stature must be some length; got `{stature}`."
  let half = glimpses.len div 2
  var counts: array[2, int]
  for i, glimpse in glimpses:
    if glimpse.marks[Mark.Foot].isSome: inc counts[ord(i >= half)]
  if min(counts) < GLIMPSES_LEAST: return

  # Start from best of few tilts, since from far off marks lead nowhere.
  let free = if high.isSome: {Turn.Down, Turn.Roll} else: {Turn.Down, Turn.Roll, Turn.High}
  var
    best: Tilt
    least = Inf
  for down in DOWNS:
    let
      tilt = Tilt(turns: [degToRad(down), 0.0, high.get(HIGH_FIRST)])
      cost = tilt.cost(glimpses, statures, focal)
    if cost < least: (best, least) = (tilt, cost)

  # Settle it on whole dance, then on each half alone, to see how far these part.
  best = best.settled(glimpses, statures, focal, free)
  var ups: array[2, Vector]
  for i, part in [0 ..< half, half ..< glimpses.len]:
    let camera = best
      .settled(glimpses.toOpenArray(part.a, part.b), statures, focal, free)
      .camera(focal, 1.0)
    ups[i] = (camera.right.z, camera.up.z, camera.ahead.z)
  best.apart = float(angleBetween(ups[0], ups[1]))
  some(best)
