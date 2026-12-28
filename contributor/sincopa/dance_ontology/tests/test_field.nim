discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold field of each joint to couple who are put there, and to solver that is asked to go there.
##
##   Field works places out by itself, so that drag stays fast.
##     So each place is held here to figure that is placed with joint there, and read as solver is.
##   Then solver is asked to take free arm to places, which field never asked it for.
##   Danger build, since couple are placed some hundred thousand times.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, strformat, unittest]

import ../couple/[ask, field, figure, limits, settle, turn]
from ../couple/settle {.all.} import GIVE, GIVE_GAP, SHARE_GAP
import ../simulation/vector


const
  HOLDS: array[7, Hold] = [
    [none(Side), none(Side)],
    [some(Side.Left), none(Side)], [some(Side.Right), none(Side)],
    [none(Side), some(Side.Left)], [none(Side), some(Side.Right)],
    [some(Side.Left), some(Side.Right)], [some(Side.Right), some(Side.Left)],
  ]  ## List every way that hands are joined.
  STEP = 7  ## Look at every so many places of each field: no line of golden angle is met twice.
  STANDS_FLOOR = 40  ## Set floor of couples that solver stands.
  SAME = 1e-9  ## Take two lengths or angles as one within this.
  APART_LEAST = degToRad(4.0)  ## Let no two ways stand nearer than this.
  APART_MOST = degToRad(12.0)  ## Let no way stand further than this from its nearest.
  TAKEN_MISS = 0.02  ## Let solver leave joint so far off open place, in metres.
  PULL = 20.0  ## Draw arm to place so firmly.
  STEPS = 60  ## Settle so long.
  TAKEN_SHARE = 0.98  ## Expect solver to keep arm at so many of open places: at each when set.
  BARRED_SHARE = 0.9
    ## Expect it to draw arm back from so many that are far past end: 1,166 of 1,210 when set.
    ##   Rest are arm all but straight, whose roll solver does not read (`BEND_SHOWN`).
  FAR_PAST = degToRad(12.0)  ## Take place as far past end from here on.


type Stood = tuple[ask: Ask, figure: Figure, pose: Pose]  ## Define couple who stand.

const SIZES: array[2, array[Dancer, float]] = [[1.0, 1.0], [1.06, 0.93]]
  ## Stand couples of middle size, and couples whose dancers differ as much as those of films do.


proc stood(): seq[Stood] =
  ## Stand couple in each hold, at each facing and height that solver finds pose for.
  var desk: Desk
  for hold in HOLDS:
    for (lead, follow) in [(0.0, 0.0), (0.0, PI), (PI, 0.0), (PI, PI)]:
      for level in [Level.Low, Level.High]:
        let ask = Ask(
          hold: hold, level: [level, level], turned: [lead, follow], is_raised: true)
        for sizes in SIZES:
          var figure = initFigure(Contact(hold: hold), sizes)
          for settled in desk.stills(figure, ask, 1):
            figure.place(ask.turned, settled.pose)
            result.add (ask, figure, settled.pose)


let STANDS = stood()  ## Keep couples that each law looks at.


proc moved(stand: Stood; arm: Arm; elbow, wrist: Vector): Stood =
  ## Put elbow and wrist of one arm at places, with all else as it stood.
  result = stand
  result.pose.setPoint(arm.elbow, elbow)
  result.pose.setPoint(arm.wrist, wrist)
  result.figure.place(stand.ask.turned, result.pose)


func isMet(figure: Figure, arm: Arm): bool =
  ## Say whether lower arm is nearer to any part than its pair allows, as solver measures it.
  for k in 0..<figure.bound:
    let pair = figure.pairs[k]
    if pair.is_let: continue
    for (own, near) in [(pair.a, pair.z), (pair.z, pair.a)]:
      if figure.capsules[own].arm != some(arm) or figure.capsules[near].arm == some(arm): continue
      if figure.capsules[own].part == Part.Upper: continue
      if figure.capsules[own].part == Part.Hand and figure.hold.link(arm).isSome: continue
      if figure.between(pair).gap < pair.gap - min(GIVE_GAP, SHARE_GAP * pair.gap): return true


func own(figure: Figure, arm: Arm, at: Vector): Vector =
  ## Read place as arm is carried: off its shoulder, out, ahead and up.
  let
    chest = figure.chests[arm.dancer]
    size = figure.stature[arm.dancer]
    off = (at - figure.spots[SPOTS_ARM * ord(arm)].at) * (1.0 / size)
  (dot(off, chest.right) * arm.hand, dot(off, chest.fore), dot(off, chest.up))


func isShort(stand: Stood, arm: Arm): bool =
  ## Say whether forearm and hand, laid straight from elbow, end short of hand that arm holds.
  let link = stand.figure.hold.link(arm)
  if link.isNone: return false
  let straight = (FORE + DEPTH_MOST) * stand.figure.stature[arm.dancer]
  distance(stand.figure.elbow(arm), stand.pose.point(link.get.grip)) > straight + 2.0 * GIVE


func isFar(stand: Stood, arm: Arm): bool =
  ## Say whether partner's arm, laid straight from its shoulder, ends short of wrist of this one.
  let link = stand.figure.hold.link(arm)
  if link.isNone: return false
  for near in Arm:
    if near == arm or stand.figure.hold.link(near) != link: continue
    let straight = (UPPER + FORE + DEPTH_MOST) * stand.figure.stature[near.dancer] +
      DEPTH_MOST * stand.figure.stature[arm.dancer]
    return distance(stand.figure.wrist(arm), stand.figure.spots[SPOTS_ARM * ord(near)].at) >
      straight + 4.0 * GIVE


suite "Internal: Fields":
  test "ways are spread evenly, so that field shows no pole":
    let field = STANDS[0].figure.fieldElbow(STANDS[0].pose, Arm.LeadLeft)
    for i in 0..<PLACES:
      var nearest = Inf
      for k in 0..<PLACES:
        # Shoulder rides with elbow, so ways are read off wrist, whose elbow stands.
        if i != k: nearest = min(nearest, distance(field[i].at, field[k].at) / UPPER)
      check nearest > APART_LEAST and nearest < APART_MOST


  test "elbow at each place of field stands as far inside its stop as field says":
    check STANDS.len >= STANDS_FLOOR
    var ends, holds = 0
    for stand in STANDS:
      for arm in Arm:
        let field = stand.figure.fieldElbow(stand.pose, arm)
        for i in countup(0, PLACES - 1, STEP):
          let there = stand.moved(arm, field[i].at,
            field[i].at + stand.figure.wrist(arm) - stand.figure.elbow(arm))
          checkpoint &"`{arm}`, place `{i}`: `{field[i]}`"
          let
            shoulder = there.figure.spots[SPOTS_ARM * ord(arm)].at
            size = there.figure.stature[arm.dancer]
          check abs(distance(field[i].at, shoulder) - UPPER * size) < SAME
          let room = there.figure.roomJoints(there.pose, arm)[Joint.Reach] - MARGIN
          check abs(room - field[i].room) < SAME
          check (field[i].bar == Bar.End) == (room < 0.0)
          check (field[i].bar == Bar.Hold) == (room >= 0.0 and there.isShort(arm))
          if field[i].bar == Bar.Hold: inc holds
          if room < 0.0: inc ends
    check ends > STANDS.len
    check holds > STANDS.len


  test "wrist at each place of field stands as far inside its stops, and meets what field says":
    var ends, bodies, holds = 0
    for stand in STANDS:
      for arm in Arm:
        let field = stand.figure.fieldWrist(arm)
        for i in countup(0, PLACES - 1, STEP):
          let
            there = stand.moved(arm, stand.figure.elbow(arm), field[i].at)
            rooms = there.figure.roomJoints(there.pose, arm)
            room = min(rooms[Joint.Bend], rooms[Joint.Roll]) - MARGIN
          checkpoint &"`{arm}`, place `{i}`: `{field[i]}`"
          check abs(distance(field[i].at, there.figure.elbow(arm)) -
            FORE * there.figure.stature[arm.dancer]) < SAME
          check abs(room - field[i].room) < SAME
          check (field[i].bar == Bar.End) == (room < 0.0)
          if room < 0.0:
            inc ends
            continue
          check (field[i].bar == Bar.Body) == there.figure.isMet(arm)
          if field[i].bar == Bar.Body: inc bodies
          else: check (field[i].bar == Bar.Hold) == there.isFar(arm)
          if field[i].bar == Bar.Hold: inc holds
    check ends > STANDS.len
    check bodies > STANDS.len
    check holds > STANDS.len


  test "arm of couple who stand lies on place that nothing bars":
    for stand in STANDS:
      for arm in Arm:
        let
          shoulder = stand.figure.spots[SPOTS_ARM * ord(arm)].at
          (elbow, wrist) = (stand.figure.elbow(arm), stand.figure.wrist(arm))
          at_elbow = stand.figure.placeElbow(stand.pose, arm, (elbow - shoulder).unit.get)
          at_wrist = stand.figure.placeWrist(arm, (wrist - elbow).unit.get)
        checkpoint &"{stand.ask}, `{arm}`: `{at_elbow}`, `{at_wrist}`"
        # Solver lets joint miss its margin by little, and length by some millimetres.
        check at_elbow.room > -GIVE_TURN and at_wrist.room > -GIVE_TURN
        check at_elbow.bar in {Bar.None, Bar.End} and at_wrist.bar in {Bar.None, Bar.End}


  test "solver keeps free wrist at open places, and draws it back from those far past end":
    var
      desk: Desk
      open, taken, barred, stopped = 0
    for stand in STANDS:
      for arm in Arm:
        if stand.figure.hold.link(arm).isSome: continue
        let
          field = stand.figure.fieldWrist(arm)
        for i in countup(ord(arm), PLACES - 1, 61):
          let place = field[i]
          if place.bar == Bar.Body or (place.bar == Bar.End and place.room > -FAR_PAST): continue
          # Start there, since way from here to there may lead through body.
          let there = stand.moved(arm, stand.figure.elbow(arm), place.at)
          var guide = stand.ask.guide
          guide.carry[arm] = (
            stand.figure.own(arm, stand.figure.elbow(arm)), stand.figure.own(arm, place.at))
          guide.firm_carry[arm] = PULL
          var figure = stand.figure
          let settled = desk.settle(figure, guide, there.pose, there.pose, 0.05, STEPS)
          figure.place(guide.turned, settled.pose)
          # Read both off shoulder, since solver may move whole dancer.
          let off = max(
            distance(figure.own(arm, figure.wrist(arm)), guide.carry[arm].wrist),
            distance(figure.own(arm, figure.elbow(arm)), guide.carry[arm].elbow))
          if place.bar == Bar.None:
            inc open
            if off < TAKEN_MISS: inc taken
          else:
            inc barred
            if off > TAKEN_MISS or not settled.is_standing: inc stopped
    checkpoint &"open `{open}`, taken `{taken}`; barred `{barred}`, stopped `{stopped}`"
    check open > 100 and barred > 100
    check float(taken) > TAKEN_SHARE * float(open)
    check float(stopped) > BARRED_SHARE * float(barred)
