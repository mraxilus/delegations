## Lay out where each joint of arm could go about joint before it, and what keeps it from rest.
##
##   Joint moves on ball about joint before it, so its field is one place for each way from there.
##     Elbow goes about shoulder, and wrist about elbow as it stands.
##   Each place names one bar, or none.
##     | bar  | what keeps joint from place                       | read off           |
##     |------|---------------------------------------------------|--------------------|
##     | End  | joint would stand past its stop                   | `limits`           |
##     | Body | forearm or free hand would be nearer than allowed | pairs of `figure`  |
##     | Hold | joined hands are out of reach from there          | links of both arms |
##   Stop is `MARGIN` inside end of joint, where solver stops too (`settle`).
##     So `room` is nought where drag comes to rest, and not where joint would be hurt.
##   Field says what one joint alone could do, while all else stays as it is.
##     Cost: drag can go further, since solver moves rest of couple out of way.
##   Ways are spread evenly over ball by golden angle, so no pole is crowded.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[figure {.all.}, limits]
from ./settle {.all.} import BEND_SHOWN, GIVE, GIVE_GAP, SHARE_GAP
import ../simulation/vector


type  #  Define what keeps joint from place, and field of places.
  Bar* {.pure.} = enum  ## Define what keeps joint from place, first one that does.
    None, End, Body, Hold

  Place* = object  ## Define one place that joint could take.
    at*: Vector  ## Hold it in room.
    bar*: Bar
    room*: float  ## Hold how far joint would stand inside its stop there, in radians.

const PLACES* = 720  ## Count places of field: about eight degrees apart.

type  #  Define field, and parts that lower arm keeps clear of.
  Field* = array[PLACES, Place]  ## Define where one joint could go.

  Apart = object  ## Define what lower arm keeps clear of, laid out once for field.
    bound: int
    parts: array[PAIRS_MOST, tuple[
      middle, a, z: Vector; radius_a, radius_z, reach, own_a, own_z, gap: float; is_hand: bool]]


#  Lay ways over ball: each is one step of height and golden angle on from last.
const WAYS = block:
  var ways: array[PLACES, Vector]
  for i in 0..<PLACES:
    let
      height = 1.0 - (2.0 * float(i) + 1.0) / PLACES
      across = sqrt(1.0 - height * height)
      turn = float(i) * PI * (3.0 - sqrt(5.0))
    ways[i] = (across * cos(turn), across * sin(turn), height)
  ways


func toChest(chest: Frame, arm: Arm, way: Vector): Vector =
  ## Read way in chest's terms, left arm in mirror, as limits read it.
  (dot(way, chest.right) * arm.hand, dot(way, chest.fore), dot(way, chest.up))


func shoulder(figure: Figure, arm: Arm, way: Vector): Vector =
  ## Find where shoulder rides once upper arm points this way.
  ##   It rides with elbow by fixed share (`figure.place`), so it is solved for both at once.
  let
    chest = figure.chests[arm.dancer]
    size = figure.stature[arm.dancer]
  chest.toRoom((OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER), size) +
    (way + chest.up) * (UPPER * size * SHARE_GIRDLE / (1.0 - SHARE_GIRDLE))


func other(figure: Figure, arm: Arm): Option[Arm] =
  ## Name arm that this one is joined to; none where its hand is free.
  for near in Arm:
    if near != arm and figure.hold.link(arm).isSome and
        figure.hold.link(near) == figure.hold.link(arm): return some(near)


func placeElbow*(figure: Figure; pose: Pose; arm: Arm; way: Vector): Place =
  ## Say whether elbow could go this way from shoulder, by unit way in room.
  let size = figure.stature[arm.dancer]
  result.at = figure.shoulder(arm, way) + way * (UPPER * size)
  result.room = -reach(figure.chests[arm.dancer].toChest(arm, way)).past - MARGIN
  if result.room < 0.0: result.bar = Bar.End
  elif figure.hold.link(arm).isSome and
      distance(result.at, pose.point(figure.hold.link(arm).get.grip)) >
        (FORE + DEPTH_MOST) * size + 2.0 * GIVE:
    result.bar = Bar.Hold


func apart(figure: Figure, arm: Arm): Apart =
  ## List what lower arm keeps clear of, of parts that it could come near about this elbow.
  let
    size = figure.stature[arm.dancer]
    elbow = figure.elbow(arm)
    is_free = figure.hold.link(arm).isNone
  for k in 0..<figure.bound:
    template pair: untyped = figure.pairs[k]
      ## Alias pair, since `let` of object copies it.
    if pair.is_let: continue
    for is_first in [true, false]:
      let (own, near) = if is_first: (pair.a, pair.z) else: (pair.z, pair.a)
      template mine: untyped = figure.capsules[own]
        ## Alias part of this arm.
      template their: untyped = figure.capsules[near]
        ## Alias part that it may not meet.
      if mine.arm != some(arm) or their.arm == some(arm): continue
      if mine.part == Part.Upper or (mine.part == Part.Hand and not is_free): continue
      let far = if mine.part == Part.Hand: (FORE + RELAXED) * size else: FORE * size
      if distance(elbow, their.middle) > far + mine.radius_a + their.reach + pair.gap: continue
      result.parts[result.bound] = (
        their.middle, figure.spots[their.a].at, figure.spots[their.z].at,
        their.radius_a, their.radius_z, their.reach, mine.radius_a, mine.radius_z,
        pair.gap - min(GIVE_GAP, SHARE_GAP * pair.gap), mine.part == Part.Hand)
      inc result.bound


func placeWrist(figure: Figure; arm: Arm; way: Vector; apart: Apart): Place =
  ## Say whether wrist could go this way from elbow as it stands, clear of those parts.
  ##   Hot path: runs `PLACES` times for each picture of drag, and allocates nothing.
  ##     It looks at each part of list, 20 or so, and measures those alone that ball lets near.
  let
    size = figure.stature[arm.dancer]
    chest = figure.chests[arm.dancer]
    base = SPOTS_ARM * ord(arm)
    elbow = figure.elbow(arm)
    upper = chest.toChest(arm, (elbow - figure.spots[base].at).unit.get)
    fore = chest.toChest(arm, way)
    bend = arccos(clamp(dot(upper, fore), -1.0, 1.0))
  result.at = elbow + way * (FORE * size)
  result.room = BEND_UPPER - bend - MARGIN
  if bend >= BEND_SHOWN:
    result.room = min(result.room,
      min(rollInside(roll(upper, fore).at, upper).by, -climb(upper, fore).past) - MARGIN)
  if result.room < 0.0:
    result.bar = Bar.End
    return

  # Hold lower arm there against each part that it keeps clear of.
  let
    tip = result.at + way * (RELAXED * size)
    middle_fore = elbow + way * (0.5 * FORE * size)
    middle_hand = result.at + way * (0.5 * RELAXED * size)
  for k in 0..<apart.bound:
    template part: untyped = apart.parts[k]
      ## Alias part, since `let` of tuple copies it.
    let half = 0.5 * size * (if part.is_hand: RELAXED else: FORE)
    if distance(if part.is_hand: middle_hand else: middle_fore, part.middle) >
        half + part.own_a + part.reach + part.gap: continue
    let gap = between(
      (if part.is_hand: result.at else: elbow), (if part.is_hand: tip else: result.at),
      part.a, part.z, (part.own_a, part.own_z), (part.radius_a, part.radius_z)).gap
    if gap >= part.gap: continue
    result.bar = Bar.Body
    return

  # Ask whether arm that this one is joined to reaches as far.
  let near = figure.other(arm)
  if near.isNone: return
  let far = (UPPER + FORE + DEPTH_MOST) * figure.stature[near.get.dancer] + DEPTH_MOST * size +
    4.0 * GIVE
  if distance(result.at, figure.spots[SPOTS_ARM * ord(near.get)].at) > far: result.bar = Bar.Hold


func placeWrist*(figure: Figure; arm: Arm; way: Vector): Place =
  ## Say whether wrist could go this way from elbow as it stands, by unit way in room.
  figure.placeWrist(arm, way, figure.apart(arm))


func fieldElbow*(figure: Figure, pose: Pose, arm: Arm): Field =
  ## Lay out where elbow could go about its shoulder, as couple are placed.
  for i, way in WAYS: result[i] = figure.placeElbow(pose, arm, way)


func fieldWrist*(figure: Figure, arm: Arm): Field =
  ## Lay out where wrist could go about its elbow, as couple are placed.
  let apart = figure.apart(arm)
  for i, way in WAYS: result[i] = figure.placeWrist(arm, way, apart)
