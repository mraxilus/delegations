## Measure couple as they are placed, for each suite that asks whether pose can be danced.
##
##   Measures read points and capsules alone, so they share nothing with solver but figure.
##     `measure` reads room of joints off solver too, beside what it reads for itself.

{.experimental: "strictFuncs".}

import std/[math, options, strformat, unittest]

import ../couple/[ask, figure, settle]
import ../simulation/vector

type Measured* = tuple[length, gap, past, room: float, name: string]
  ## Define what is read off pose: worst miss of length and least gap, each in metres.
  ##   Then how far worst arm is past what clinic lets it bear, and least room any joint has left.
  ##     Both are in degrees, and name says which arms these are.

const  #  Bound what clinic lets arm bear, and how finely gap is looked at.
  DOWN_HANGING* = 0.7  ## Read arm as hanging where its way points down by more than this.
  UP_LEVEL* = 0.3  ## Read arm as level where its way points up or down by less than this.
  OUT_HANGING* = 100.0  ## Bound turn of hanging arm outward, in degrees, as clinic reads it.
  OUT_LEVEL* = 126.0  ## Bound turn of level arm outward, in degrees, as clinic reads it.
  SAMPLES_PART* = 8  ## Look at so many places along each part, and one more.
  LENGTH_MISS* = 0.0031  ## Bound metres link may miss its length: `GIVE`, and rounding.


func sunk*(figure: Figure): float =
  ## Measure how deep any two parts that may not meet overlap, where couple are placed.
  ##   Every pair is measured, since proof of `clear` stops at first that is not clear.
  for pair in figure.pairs:
    if not pair.is_let: result = max(result, -figure.between(pair).gap)


func crossed*(figure: Figure, stoops: Stoops): float =
  ## Measure how deep shin or foot of any leg stands in any other leg, where couple are placed.
  ##   No capsule holds them (`figure.leg`), so `sunk` is blind to both.
  const radius = 0.04  ## Take each link as no thicker than ankle, so touch of calves passes.
  var links: seq[tuple[leg: int, is_thigh: bool, a, z: Vector]]
  for who in Dancer:
    for side in Side:
      let (i, leg) = (2 * ord(who) + ord(side), figure.leg(stoops, who, side))
      links.add (i, true, leg.hip, leg.knee)
      links.add (i, false, leg.knee, leg.ankle)
      links.add (i, false, leg.ankle, leg.ball)
  for i in 0..links.high:
    for j in i + 1 .. links.high:
      let (a, z) = (links[i], links[j])
      if a.leg == z.leg or (a.is_thigh and z.is_thigh): continue
      result = max(result, 2.0 * radius - closest(a.a, a.z, z.a, z.z).gap)


func missed*(figure: Figure, pose: Pose): float =
  ## Measure how far any arm is off its length, and any held hand off its reach.
  for arm in Arm:
    let shoulder = figure.spots[figure.capsules[SPOTS_ARM*ord(arm)].a].at
    result = max(result, abs(distance(shoulder, figure.elbow(arm)) - UPPER))
    result = max(result, abs(distance(figure.elbow(arm), figure.wrist(arm)) - FORE))
    let link = figure.hold.link(arm)
    if link.isNone: continue
    let depth = distance(figure.wrist(arm), pose.point(link.get.grip))
    result = max(result, max(DEPTH_LEAST - depth, depth - DEPTH_MOST))


func gapSampled*(
  a_from, a_to, z_from, z_to: Vector; radii_a, radii_z: tuple[first, last: float]; pieces: int
): float =
  ## Look at gap between two parts at places spread along both, which can only read it wide.
  result = Inf
  for i in 0..pieces:
    for j in 0..pieces:
      let
        (s, t) = (float(i) / float(pieces), float(j) / float(pieces))
        apart = a_from + (a_to - a_from) * s - z_from - (z_to - z_from) * t
      result = min(result, norm(apart) - radii_a.first * (1.0 - s) - radii_a.last * s -
        radii_z.first * (1.0 - t) - radii_z.last * t)


func gapSampled*(figure: Figure, pair: Pair, pieces: int): float =
  ## Look at gap between two parts of couple as placed.
  let (a, z) = (figure.capsules[pair.a], figure.capsules[pair.z])
  gapSampled(
    figure.spots[a.a].at, figure.spots[a.z].at, figure.spots[z.a].at, figure.spots[z.z].at,
    (a.radius_a, a.radius_z), (z.radius_a, z.radius_z), pieces)


func turnedOut*(upper, fore, neutral, outward: Vector): float =
  ## Read how far forearm is turned about upper arm, in degrees, from one way toward other.
  let
    from_neutral = (neutral - upper * dot(neutral, upper)).unit.get
    to_outward = (outward - upper * dot(outward, upper) -
      from_neutral * dot(outward, from_neutral)).unit.get
  radToDeg(arctan2(dot(fore, to_outward), dot(fore, from_neutral)))


func pain*(figure: Figure, arm: Arm): tuple[past: float, name: string] =
  ## Read how far arm goes past what its shoulder, elbow and wrist bear, in degrees, and where.
  ##   Terms are those of clinic, read off points alone: nothing here asks `limits` or solver.
  ##     So edge that is wrong, as one that let arm lie 70 degrees behind chest, fails here.
  func spot(part: Part, count: int): tuple[a, z: Vector] =
    ## Find ends of part of own trunk, `count` such parts passed over.
    var passed = 0
    for capsule in figure.capsules:
      if capsule.arm.isSome or capsule.dancer != arm.dancer or capsule.part != part: continue
      if passed == count: return (figure.spots[capsule.a].at, figure.spots[capsule.z].at)
      inc passed
  let
    (left, right) = (spot(Part.Torso, 0), spot(Part.Torso, 1))
    up = (left.z - left.a).unit.get
    side = (right.a - left.a).unit.get
    ahead = cross(up, side)
    out_side = side * arm.hand
    shoulder = figure.spots[SPOTS_ARM*ord(arm)].at
    upper = (figure.elbow(arm) - shoulder).unit.get
    fore = (figure.wrist(arm) - figure.elbow(arm)).unit.get
    palm = (figure.tip(arm).at - figure.wrist(arm)).unit.get
    behind = radToDeg(arcsin(clamp(-dot(upper, ahead), -1.0, 1.0)))
    height = dot(upper, up)
    bend = radToDeg(arccos(clamp(dot(upper, fore), -1.0, 1.0)))
  result = (-Inf, "")
  template ask(amount: float, name: string) =
    ## Keep what is furthest past its end.
    if amount > result.past: result = (amount, name)
  ask(behind - (if height > -0.1: 47.0 else: 60.0), "arm goes back")
  if behind > 20.0: ask(radToDeg(arcsin(clamp(-dot(upper, out_side), -1.0, 1.0))) - 30.0,
    "arm goes across own back")
  if bend > 20.0:
    if height < -DOWN_HANGING:
      ask(upper.turnedOut(fore, ahead, out_side) - OUT_HANGING, "arm that hangs turns out")
    elif abs(height) < UP_LEVEL and dot(upper, out_side) > 0.0:
      # Clinic reads level arm off forearm level with floor, wherever arm points.
      let level = cross(up, upper) * arm.hand
      ask(upper.turnedOut(fore, level, up) - OUT_LEVEL, "level arm turns out")
  ask(bend - 150.0, "elbow bends")
  if not figure.contact.isFree(arm):
    ask(radToDeg(arccos(clamp(dot(fore, palm), -1.0, 1.0))) - 60.0, "wrist bends")


proc measure*(figure: var Figure, guide: Guide, pose: Pose): Measured =
  ## Measure worst miss of any link's length, least gap, and arm that comes nearest to pain.
  ##   All is read off points alone.
  figure.place(guide.turned, guide.stoops, pose)
  (result.gap, result.past, result.room) = (Inf, -Inf, Inf)
  for arm in Arm:
    let
      (past, name) = figure.pain(arm)
      nearest = figure.roomJoints(pose, arm).worst
      (room, base) = (radToDeg(nearest.room), SPOTS_ARM * ord(arm))
    if past > result.past or room < result.room:
      result.name.add &"`{arm}`: {name}, `{past:.1f}` past; "
      result.name.add &"`{nearest.joint}` has `{room:.1f}` left. "
    (result.past, result.room) = (max(result.past, past), min(result.room, room))
    result.length = max(result.length, abs(
      distance(figure.spots[base].at, figure.elbow(arm)) - UPPER * figure.stature[arm.dancer]))
    result.length = max(result.length, abs(
      distance(figure.elbow(arm), figure.wrist(arm)) - FORE * figure.stature[arm.dancer]))
  for i in 0..<figure.bound:
    let pair = figure.pairs[i]
    if pair.is_let or not figure.isNear(pair, 0.02): continue
    # Take exact gap and sample too: sample reads gap wide, and shares no code with exact one.
    result.gap = min(result.gap, figure.between(pair).gap)
    result.gap = min(result.gap, figure.gapSampled(pair, SAMPLES_PART))


template measured*(figure: var Figure, guide: Guide, pose: Pose): tuple[length, gap: float] =
  ## Measure pose, and check that no arm of it hurts, so no law that measures can pass one over.
  ##   Template, since check that fails in routine leaves test that called it marked as passed.
  let read = figure.measure(guide, pose)
  checkpoint read.name
  check read.past < 0.0
  check read.room > 0.0
  (read.length, read.gap)
