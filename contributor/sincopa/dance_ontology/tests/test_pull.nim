discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold pulls of hand, limb, head and dancer to couple who stand at each station of map.
##
##   Each pull is walked as person drags it: 12 steps out, and as many back.
##     So laws read every picture on way, and not only last.
##   Couple are judged by measures of their own (`placed`, `roomJoints`), and not by solver's word.
##   Danger build, since couple are settled some hundred thousand times.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options, os, random, strformat, unittest]

import ../simulation/vector
import ../couple/[ask, field, figure, limits, passages, pull, settle, states, twin]
import ./placed


type Kind {.pure.} = enum  ## Define what person pulls.
  Elbow, Hand, Knee, Foot, Head, Chest, Dancer, Step

const
  SEED = 7  ## Draw same ways in each run.
  STEPS_WAY = 12  ## Walk each pull in so many steps, and back.
  FAR = 0.3  ## Pull this far along each axis, in metres.
  TURNS: array[Kind, float] = [0.0, 0.0, 0.0, 0.0, 4.0, 4.0, 5.0, 0.0]
    ## Turn by so many radians for each metre, where pull is turn.
  SUNK_MOST = 0.004  ## Let two parts overlap by this much, in metres.
  MISSED_MOST = 0.01  ## Let arm be so much too long or short.
  ROOM_LEAST = 0.0  ## Let no joint pass its end.
  REST_MOST = 0.03  ## Let nobody move further than this where nobody pulls them.
  BACK_MIDDLE = 0.025  ## Let half of pulls, out and back, leave couple nearer than this.
  BACK_MOST = 0.06  ## Let 19 of 20 leave them nearer than this.
  SAME = 1e-9  ## Take two places as one within this.
  MIRROR_MOST = 1e-4  ## Let mirrored pull differ by this: sums are rounded in other order.
  NEAR = 0.35  ## Pull to places of field no further than this.
  SMALL = 0.03  ## Pull so little, where joint stands next to its end as often as not.
  SHORT_SHARE = 0.65  ## Let half of small pulls fall short by no more than this share.
  STEP_PLACES = 7  ## Pull to every so many places of field.
  TAKEN_MISS = 0.03  ## Let pull end so far off open place, in metres.
  TAKEN_SHARE: array[Kind.Elbow..Kind.Hand, float] = [0.7, 0.98]
    ## Expect pull to end at so many open places: 0.76 of elbows and 0.99 of hands when set.
    ##   Field of elbow reads no body that lower arm or its hand meets on way.
  COUPLE = currentSourcePath.parentDir / ".." / "couple"  ## Locate folder of file.

let PASSAGES = readPassages(readFile(COUPLE / "passages.json"))


func grabbed(station: Station, twin = Twin.Same): Posed =
  ## Stand couple at station, seen through change.
  let state = station.state.seen(twin)
  initPosed(initFigure(state.hold), station.state.toAsk.turned.seen(twin),
    station.pose.seen(station.state.hold, twin))


proc pulled(
  desk: var Desk; posed: var Posed; grabbed: Posed; kind: Kind; arm: Arm; way: Vector
) =
  ## Pull this part of couple this way, from where they were grabbed.
  let (who, side, turn) = (arm.dancer, arm.side, TURNS[kind])
  case kind
  of Kind.Elbow: desk.pullElbow(posed, grabbed, arm, grabbed.figure.elbow(arm) + way)
  of Kind.Hand:
    let
      link = grabbed.figure.hold.link(arm)
      hand = if link.isSome: grabbed.pose.point(link.get.grip) else: grabbed.figure.wrist(arm)
    desk.pullHand(posed, grabbed, arm, hand + way)
  of Kind.Knee: desk.pullKnee(posed, grabbed, who, side, grabbed.leg(who, side).knee + way)
  of Kind.Foot: desk.pullFoot(posed, grabbed, who, side, grabbed.leg(who, side).ankle + way)
  of Kind.Head: desk.bow(posed, grabbed, who, way.z * turn, way.x * turn, way.x * turn)
  of Kind.Chest: desk.twist(posed, grabbed, who, way.x * turn)
  of Kind.Dancer: desk.turn(posed, grabbed, who, way.x * turn)
  of Kind.Step: desk.step(posed, grabbed, way)


func apart(a, z: Posed): float =
  ## Measure furthest that any joint of one couple stands from that of other.
  for arm in Arm:
    result = max(result, distance(a.figure.elbow(arm), z.figure.elbow(arm)))
    result = max(result, distance(a.figure.wrist(arm), z.figure.wrist(arm)))
  for who in Dancer:
    for side in Side:
      let (first, last) = (a.leg(who, side), z.leg(who, side))
      result = max(result, distance(first.knee, last.knee))
      result = max(result, distance(first.ankle, last.ankle))
      result = max(result, distance(first.ball, last.ball))


func turnedBy(posed: Posed, by: float): Posed =
  ## Turn whole couple about lead.
  func round(at: Vector): Vector =
    ## Turn one place about lead.
    (at.x * cos(by) - at.y * sin(by), at.x * sin(by) + at.y * cos(by), at.z)
  let place = posed.pose.foot(Dancer.Follow).round
  result = posed
  (result.pose[ASIDE], result.pose[APART]) = (place.x, place.y)
  for at in countup(POINTS, SIZE - 3, 3): result.pose.setPoint(at, posed.pose.point(at).round)
  for turned in result.turned.mitems: turned += by
  result.figure.place(result.turned, result.stoops, result.pose)


func room(posed: Posed): float =
  ## Measure how far joint nearest its end stands inside it, over arms, necks and legs.
  result = Inf
  for arm in Arm: result = min(result, posed.figure.roomJoints(posed.pose, arm).worst.room)
  for who in Dancer:
    let stoop = posed.stoops[who]
    result = min(result, roomNeck(stoop.nod, stoop.tilt, stoop.look))
    for leg in stoop.legs: result = min(result, roomLeg(leg[Bone.Thigh], leg[Bone.Shin]))


proc drawn(random: var Rand): Vector =
  ## Draw way to pull.
  (random.rand(-FAR..FAR), random.rand(-FAR..FAR), random.rand(-FAR..FAR))


func joint(posed: Posed; kind: Kind; arm: Arm): Vector =
  ## Read where joint that is pulled stands.
  let leg = posed.leg(arm.dancer, arm.side)
  case kind
  of Kind.Elbow: posed.figure.elbow(arm)
  of Kind.Hand: posed.figure.wrist(arm)
  of Kind.Knee: leg.knee
  else: leg.ankle


func share(values: seq[float], share: float): float =
  ## Read value that this share of others lie under.
  values.sorted[min(values.high, int(share * float(values.len)))]



suite "Internal: Pulls":
  test "couple whom nobody pulls stay where they stand":
    var desk: Desk
    for station in PASSAGES.stations:
      let was = station.grabbed
      var posed = was
      checkpoint station.state.name
      check desk.letGo(posed)
      check posed.apart(was) < REST_MOST


  test "pull parts no hands, passes no end and no body, and leads back to where it began":
    var
      desk: Desk
      random = initRand(SEED)
      worst = (sunk: 0.0, missed: 0.0, room: Inf)
      backs: array[Kind, seq[float]]
    for kind in Kind:
      for station in PASSAGES.stations:
        let (was, arm, way) = (station.grabbed, Arm(random.rand(ord(Arm.high))), random.drawn)
        checkpoint &"{station.state.name}: `{kind}`, `{arm}`, `{way}`"
        var posed = was
        for k in 1..2*STEPS_WAY:
          let share = 1.0 - abs(float(k) / STEPS_WAY - 1.0)
          desk.pulled(posed, was, kind, arm, way * share)
          let (sunk, missed) = (posed.figure.sunk, posed.figure.missed(posed.pose))
          worst.sunk = max(worst.sunk, sunk)
          worst.missed = max(worst.missed, missed)
          worst.room = min(worst.room, posed.room)
          check sunk < SUNK_MOST and missed < MISSED_MOST and posed.room > ROOM_LEAST
        backs[kind].add posed.apart(was)
    checkpoint &"deepest `{worst.sunk*1000:.2f}` mm, off `{worst.missed*1000:.2f}` mm, " &
      &"least room `{worst.room.radToDeg:.2f}` degrees"
    for kind in Kind:
      let (middle, most) = (backs[kind].share(0.5), backs[kind].share(0.95))
      checkpoint &"`{kind}` leads back within `{middle*100:.2f}` and `{most*100:.2f}` cm"
      check middle < BACK_MIDDLE
      check most < BACK_MOST


  test "pull takes free arm to each place that field leaves open":
    var
      desk: Desk
      open, taken: array[Kind.Elbow..Kind.Hand, int]
    for station in PASSAGES.stations:
      let was = station.grabbed
      for arm in Arm:
        if was.figure.hold.link(arm).isSome: continue
        for kind in Kind.Elbow..Kind.Hand:
          let
            at = was.joint(kind, arm)
            field =
              if kind == Kind.Elbow: was.figure.fieldElbow(was.pose, arm)
              else: was.figure.fieldWrist(arm)
          for i in countup(ord(arm), PLACES - 1, STEP_PLACES):
            if field[i].bar != Bar.None or distance(field[i].at, at) > NEAR: continue
            var posed = was
            for k in 1..STEPS_WAY:
              desk.pulled(posed, was, kind, arm, (field[i].at - at) * (float(k) / STEPS_WAY))
            inc open[kind]
            if distance(posed.joint(kind, arm), field[i].at) < TAKEN_MISS: inc taken[kind]
    for kind in Kind.Elbow..Kind.Hand:
      checkpoint &"`{kind}` took `{taken[kind]}` of `{open[kind]}`"
      check open[kind] > PLACES
      check float(taken[kind]) > TAKEN_SHARE[kind] * float(open[kind])


  test "pull takes leg as far as hip and knee let it, and joined hands most of way":
    var
      desk: Desk
      random = initRand(SEED)
      near: array[Kind.Hand..Kind.Foot, seq[float]]
    for station in PASSAGES.stations:
      let was = station.grabbed
      for arm in Arm:
        for kind in Kind.Hand..Kind.Foot:
          let way = random.drawn.unit.get * SMALL
          var posed = was
          desk.pulled(posed, was, kind, arm, way)
          near[kind].add distance(posed.joint(kind, arm), was.joint(kind, arm) + way)
    for kind in Kind.Hand..Kind.Foot:
      checkpoint &"half of `{kind}` came within `{near[kind].share(0.5)*100:.2f}` cm"
      check near[kind].share(0.5) < SMALL * SHORT_SHARE


  test "mirrored pull moves mirrored couple alike":
    var
      desk: Desk
      random = initRand(SEED)
      worst = 0.0
    for kind in Kind:
      for station in PASSAGES.stations:
        let (was, seen) = (station.grabbed, station.grabbed(Twin.Mirror))
        for arm in Arm:
          let way = random.drawn * (1.0 / STEPS_WAY)
          var (here, there) = (was, seen)
          desk.pulled(here, was, kind, arm, way)
          desk.pulled(there, seen, kind, arm(arm.dancer, arm.side.other), (-way.x, way.y, way.z))
          let twin = here.pose.seen(station.state.hold, Twin.Mirror)
          var apart = 0.0
          for i in 0..<SIZE: apart = max(apart, abs(twin[i] - there.pose[i]))
          worst = max(worst, apart)
          check apart < MIRROR_MOST
    checkpoint &"worst `{worst}`"


  test "change is whole at its own moment, and none at nought":
    var
      desk: Desk
      random = initRand(SEED)
    for kind in Kind:
      for station in PASSAGES.stations:
        let was = station.grabbed
        var posed = was
        desk.pulled(posed, was, kind, Arm.FollowRight, random.drawn)
        let change = posed - was
        check (was + change).apart(posed) < SAME
        check (was + change * 0.0).apart(was) < SAME


  test "change fits couple however they have turned":
    var
      desk: Desk
      random = initRand(SEED)
    for kind in Kind:
      for station in PASSAGES.stations:
        let was = station.grabbed
        var posed = was
        desk.pulled(posed, was, kind, Arm.LeadLeft, random.drawn)
        let (change, by) = (posed - was, random.rand(-PI..PI))
        check (was.turnedBy(by) + change).apart((was + change).turnedBy(by)) < SAME
