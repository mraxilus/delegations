## Hold what Reference's cards ask of body simulation to one question for each picture drawn.

{.experimental: "strictFuncs".}

import std/[algorithm, json, jsonutils, math, options, sequtils, sets, strformat, strutils, tables,
            unittest]

import ../../design/[asks, modelled, parts, rig_page, twins, watch]
from ../../design/rig as recording import stampRig
from ../../design/rig {.all.} import PLACE, SHOWN, toLinks
from ../../design/rig_recording import PATH_RIG
import ../../simulation/[body, hold, limb, read, rig, vector, words]
from ../../simulation/plan {.all.} import away, isMirrorSame, STRIDE
from ../../simulation/readings import KEPT_READINGS, Readings
from ../../simulation/rigid import ELBOW_END, ELBOWS_APART, faceCapsule, Mark, ON_UPPER, OVER,
  restStance, SAG, trunkCapsules
from ../../simulation/rigid {.all.} import RAISE
from ../../simulation/walk import mirrored, MOST, stands, STEP, STYLES, twinAnswering
import ../../src/dance_ontology/rotation
from ../../src/dance_ontology/draw/pose import relative
from ../../src/dance_ontology/draw/route import armOver, isSwanFaceToBack, straightArm
import ../../src/dance_ontology/[frame, measure]


const  #  Set face, rounding, bounds, floors and refusals laws of Reference read.
  NOSE = 0.12  ## Set metres nose sits ahead of head's axis, by ANSUR II head length 0.20 / 0.19 m.
  FACE_HALF = 0.07  ## Set metres from middle of face to cheek: half breadth across cheekbones,
                    ##     about 0.14 m by ANSUR II.
                    ##   Estimate and not tape.
  FACE_SLOP = 0.005  ## Bound metres arm may sit inside face: engine's own linear slop, which it
                    ##     never resolves (`test_rigid.SLOP`).
  PLACE_RIG = 1.0 / 10.0^PLACE
    ## Hold place rig's recording rounds every figure to, metres and turns alike
    ##     (`design/rig.PLACE`).
  LEAP_RIG = float(STEP.toRadians) * float(HUMAN.shoulder_out + span(HUMAN)) + 0.08
    ## Bound move of any joint of joined hand's arm, or any join, between two moments of rig sweep.
    ##   It is bound each walk is held to (`test_rigid.LEAP`), 195 mm on true-size hand.
  WORST_SHOWN* = 12
    ## Count cases furthest out that failure lists.
    ##   Exported for `test_shoulder.nim`, which lists its moments past edge by it.
  FLOOR_AWAY_RIG = 106
    ## Set floor of moments past face to face that law on hands over crown reads.
    ##   Moments come from rig's sweeps over crown.
    ##   Floor is half of 213 read 2026-10-12, on recording of wall on step.
    ##   Fix may stop sweep early or carry it further.
    ##   Reader that loses its way, by wrong rest or wrong keys, reads nearly none.
  TURNS_PLANNED = [
    (card: "One hand, same name · above", positive: MOST),
    (card: "One hand, cross name · above", positive: MOST),
    (card: "Chain, cross name · above", positive: 1.7100'turnsSimulation),
    (card: "Chain, same name · above", positive: 1.6625'turnsSimulation),
    (card: "Chain, cross name · high", positive: 0.8438'turnsSimulation),
    (card: "Chain, same name · high", positive: 0.6500'turnsSimulation),
    (card: "Chain, cross name · low", positive: 0.8650'turnsSimulation),
    (card: "Chain, same name · low", positive: 0.7400'turnsSimulation),
  ]
    ## List floor turns plan carries each rig sweep from rest, at band of its hold.
    ##   Way that turns positive, follow turning: rig keeps that way alone (`seen.shown`).
    ##     So table floors no other.
    ##   Floor is furthest of every style toward all sweep asks (`walk.MOST`).
    ##     Plan reads own path and its mirror's (`walk.pathsFor`).
    ##     Engine stands each moment (`walk.replayedWay`, `rigid.gives`).
    ##     Each chain runs through swan its card draws (`rig.sweptSwan`).
    ##   Keyed by card and level as rig names its sweep, in order of `design/rig.SHOWN`.
    ##     So `floors` prints table row for row.
    ##   Measured by `nim r tools/build.nim floors`, each to where no plan carries turn further.
    ##     It prints each row with style and start of its path.
    ##     Every row 2026-11-19, on physics of `032503f2`.
    ##     Rows other than chains above read as on 2026-10-29, on physics of `fd756cfb`.
    ##     Style and start of each row: `PROVENANCE.md`, Planned sweep.
    ##   Each chain above stops soon past swan (`PROVENANCE.md`, Planned swan).
    ##     No plan that winds swan as card draws it carries chain further.
    ##     Cost: same-name chain's floor is 1.6625, as Architect ruled on pull request 976, D1.
  REASON_WHOLE = "lead's turn of same-name chain held above, from Face-to-back, to whole " &
      "turn: no plan inside shoulder's edge passes 0.71 of turn, and no wall tried carries walk " &
      "there but by chance"
    ## Explain why shoulder's edge refuses whole turn of same-name chain held above.
  REASON_HALF_MORE = "lead's turn of same-name chain held above, from Face-to-back, to turn " &
      "and half: plans that reach it lift follow's upper arms behind head, up to 90 degrees past " &
      "shoulder's edge, and none inside edge passes 0.71 of turn"
    ## Explain why shoulder's edge refuses turn and half of same-name chain held above.
  REASON_SWAN = "lead's turn of same-name chain held above, from Face-to-back, to turn and " &
      "half that ends at D01: no walk stands D01 as its card draws it, and no plan through it " &
      "carries turn"
    ## Say why swan as drawn refuses turn and half of same-name chain held above, to D01.
  CARDS_REFUSED = [
    (key: "pw_la_4", reason: REASON_WHOLE),
    (key: "pw_fo_4", reason: REASON_WHOLE),
    (key: "pc_la", reason: REASON_HALF_MORE),
    (key: "pw_la_5", reason: REASON_HALF_MORE),
    (key: "pc_fo", reason: REASON_HALF_MORE),
    (key: "pw_fo_5", reason: REASON_HALF_MORE),
    (key: "pw_la_0", reason: REASON_SWAN),
    (key: "pw_fo_0", reason: REASON_SWAN),
  ]
    ## List cards that law of every card refuses, each with its reason.
    ##   Shoulder's edge refuses six (Architect, issue 611, 2026-10-11, D1).
    ##     First wall tried for two at whole turn, then each card still failing named here.
    ##     Measured 2026-10-11 and 2026-10-12 by probes outside tree.
    ##       See `PROVENANCE.md`, Planned turn, and Open questions.
    ##   Swan as drawn refuses two (Architect, pull request 976, 2026-12-06, D2).
    ##     Neither reaches D01 as card draws it, read 2026-12-03 (`PROVENANCE.md`, Planned swan).
    ##   `la` is lead's turn and `fo` follow's orbit, which asks same (`asks.turner`).

type Lifted = tuple[card: string, at: float, who: Body, arm: Arm, z: float]
  ## Define one joined hand at one recorded moment past face to face.
  ##   It holds card, turns from rest, whose hand, and height carried at (`limb.pointCarried`).


func arranged(stance: array[Body, Stance]): tuple[axis, facing: float] =
  ## Read where follow stands and how they face, both against lead, in degrees clockwise from above.
  ##   It is what `pose.relative` reads off drawing, read off simulation's stance.
  ##   Simulation counts anticlockwise from its x, and drawing clockwise from up page.
  ##     Up page is simulation's y.

  func page(radians: float): float = 90.0 - radToDeg(radians)
    ## Turn simulation's bearing into page's: degrees clockwise from up page.

  let
    (one, two) = (stance[Body.One], stance[Body.Two])
    bearing = page(arctan2(two.centre.y - one.centre.y, two.centre.x - one.centre.x))
  (floorMod(bearing - page(float(one.facing)), 360.0),
   floorMod(page(float(two.facing)) - page(float(one.facing)), 360.0))


func apart(a, b: float): float =
  ## Measure how far two bearings in degrees are apart, round either way.
  let d = floorMod(a - b, 360.0)
  min(d, 360.0 - d)


proc capsuleAt*(frame: JsonNode, i: int): tuple[a, z: Vector] =
  ## Read two ends of `i`th capsule of one recorded moment.
  ##   Exported for `test_shoulder.nim`, which reads links of rig's recording by it.
  ((frame[6*i].getFloat, frame[6*i+1].getFloat, frame[6*i+2].getFloat),
   (frame[6*i+3].getFloat, frame[6*i+4].getFloat, frame[6*i+5].getFloat))


proc palmMiddles(recording: JsonNode): array[Body, array[Arm, int]] =
  ## Find capsule of each hand that `rig.carry` is read along: middle of its three
  ##     (`rigid.handCapsules`).
  ##   Hand recorded with fewer than two capsules fails, so no hand reads capsule nought.
  for who in Body:
    for arm in Arm:
      var seen = 0
      for i, tag in recording["tag"].getElems:
        if tag[0].getInt != ord(who) or tag[1].getInt != ord(arm) or
            tag[2].getInt != ord(Mark.Palm): continue
        if seen == 1: result[who][arm] = i
        inc seen
      doAssert seen > 1, &"No hand of three capsules recorded for `{who}` `{arm}`; got `{seen}`."


proc cardSweep*(sweep: JsonNode): string =
  ## Name sweep of rig's recording as viewer names it: hold, then band (`rig_view.start`).
  ##   Exported for `test_shoulder.nim`, which names its arm-moments by it.
  ##   Copy in `test_said.nim` reads same name in node, so fix to one is checked in other.
  sweep["hold"].getStr & " · " & sweep["band"].getStr


proc toArmPose(still: JsonNode, who: Body, arm: Arm, join: Vector): ArmPose =
  ## Build one arm as recording keeps it, from engine's own capsules, holding at `join`.
  ##   Each limb's capsule runs its radius in from both joints.
  ##   Sibling: `test_shoulder.armMomentsRig` reads elbow at forearm link's origin instead.
  ##     That is judge's reading (`rigid.armPoseNow`).
  ##     Here elbow is upper arm's own end, as page draws it.
  ##     Two differ by elbow's parting, up to 7.8 mm in `One hand, same name · above`.
  let
    tags = still["tag"].getElems
    frame = still["points"][^1]
    radii = still["radii"].getElems
  var capsules: array[Mark.Upper..Mark.Fore, tuple[a, z: Vector, radius: float]]
  for i, tag in tags:
    let (who_tag, arm_tag, mark) = (Body(tag[0].getInt), Arm(tag[1].getInt), Mark(tag[2].getInt))
    if who_tag == who and arm_tag == arm and mark in {Mark.Upper, Mark.Fore}:
      let (a, z) = capsuleAt(frame, i)
      capsules[mark] = (a, z, radii[i].getFloat)
  let
    (upper, fore) = (capsules[Mark.Upper], capsules[Mark.Fore])
    upward = unit(upper.z - upper.a).get
    forward = unit(fore.z - fore.a).get
  result.shoulder = upper.a - upward * upper.radius
  result.elbow = upper.z + upward * upper.radius
  result.wrist = fore.z + forward * fore.radius
  result.join = join


proc lineHand(still: JsonNode, who: Body, arm: Arm): tuple[a, z: Vector] =
  ## Read hand's own line as recording keeps it: middle of its three capsules (`palmMiddles`).
  capsuleAt(still["points"][^1], palmMiddles(still)[who][arm])


proc toArms(still: JsonNode, links: seq[Link]): Arms =
  ## Build every connection's two arms, lead's first, as recording keeps them.
  ##   Join of each connection is found where it lies, on both its hands' lines.
  ##     Mirror twin keeps its twin's joins in its twin's order (`twins.mirrorStill`).
  ##     So order names no connection.
  ##   Read by order, C06, which mirrors C02, laid its joins on other connection.
  ##     It crossed nothing, where C02 crosses twice, measured 2026-10-08.
  let joins = still["joins"][^1].getElems
  for link in links:
    let
      a = lineHand(still, link.ends[0].body, link.ends[0].arm)
      b = lineHand(still, link.ends[1].body, link.ends[1].arm)
    var
      join: Vector
      nearest = Inf
    for j in 0 ..< joins.len div 3:
      let
        point: Vector = (joins[3*j].getFloat, joins[3*j+1].getFloat, joins[3*j+2].getFloat)
        off = closest(point, point, a.a, a.z).gap + closest(point, point, b.a, b.z).gap
      if off < nearest:
        (join, nearest) = (point, off)
    result.add [toArmPose(still, link.ends[0].body, link.ends[0].arm, join),
                toArmPose(still, link.ends[1].body, link.ends[1].arm, join)]


proc momentRig(recording: JsonNode, m: int): JsonNode =
  ## Keep moment `m` of rig sweep as still keeps its one moment, so still's readers read it
  ##     (`toArms`).
  %*{"tag": recording["tag"], "radii": recording["radii"], "points": [recording["points"][m]],
     "joins": [recording["joins"][m]]}


proc gapFace(recording, frame: JsonNode): float =
  ## Measure nearest any arm of either dancer comes to either face at one recorded moment.
  ##   Distance is past both radii.
  ##   Face is placed off recording's own head and torso, as `rigid.faceCapsule` sets it.
  ##   Torso is two capsules side by side, left first (`rigid.trunkCapsules`).
  ##     So they give chest's right, and head is last capsule of trunk.
  let
    (tags, radii) = (recording["tag"], recording["radii"])
    face = faceCapsule(HUMAN)
    (head_low, head_high, _) = trunkCapsules(HUMAN)[^1]
    offset = face.a - (head_low + head_high) * 0.5
    upward: Vector = (0.0, 0.0, 1.0)
  var faces: seq[Vector]
  for who in Body:
    var trunk: seq[int]
    for i in 0..<tags.len:
      if tags[i][0].getInt == ord(who) and tags[i][2].getInt == ord(Mark.Trunk): trunk.add i
    let
      rightward = unit(capsuleAt(frame, trunk[1]).a - capsuleAt(frame, trunk[0]).a).get
      forward = cross(upward, rightward)
      head = capsuleAt(frame, trunk[^1])
    faces.add (head.a + head.z) * 0.5 + rightward * offset.x + forward * offset.y +
        upward * offset.z
  result = Inf
  for i in 0..<tags.len:
    if tags[i][2].getInt notin [ord(Mark.Upper), ord(Mark.Fore), ord(Mark.Palm)]: continue
    let limb = capsuleAt(frame, i)
    for centre in faces:
      result = min(
        result,
        closest(limb.a, limb.z, centre, centre).gap - radii[i].getFloat - float(face.radius),
      )


proc isCrossed(recording, frame: JsonNode): bool =
  ## Decide whether one dancer's own arms cross above elbow at one recorded moment.
  ##   Judged as `rigid.crossed` judges it.
  ##     Elbows out of order, or other arm on upper arm short of its elbow's end.
  ##   Each capsule of arm stops its radius short of both joints (`plan.placeArm`).
  ##   Torso is two capsules side by side, left first (`rigid.trunkCapsules`).
  ##     So they give chest's right.
  let (tags, radii) = (recording["tag"], recording["radii"])
  var
    lines: seq[tuple[who: Body, arm: Arm, mark: Mark, a, z: Vector]]
    trunks: array[Body, seq[int]]
  for i in 0..<tags.len:
    let
      tag = tags[i]
      (who, arm, mark) = (Body(tag[0].getInt), Arm(tag[1].getInt), Mark(tag[2].getInt))
      (a, z) = capsuleAt(frame, i)
    if mark == Mark.Trunk: trunks[who].add i
    elif mark in {Mark.Upper, Mark.Fore}:
      let along = unit(z - a).get * radii[i].getFloat
      lines.add (who, arm, mark, a - along, z + along)
  for who in Body:
    let
      (left, right) = (capsuleAt(frame, trunks[who][0]), capsuleAt(frame, trunks[who][1]))
      rightward = unit(right.a - left.a).get
    var elbows: array[Arm, Vector]
    for line in lines:
      if line.who == who and line.mark == Mark.Upper: elbows[line.arm] = line.z
    if Metres(dot(elbows[Arm.Right] - elbows[Arm.Left], rightward)) < ELBOWS_APART: return true
  for upper in lines:
    if upper.mark != Mark.Upper: continue
    for other in lines:
      if other.who != upper.who or other.arm == upper.arm: continue
      let met = closest(upper.a, upper.z, other.a, other.z)
      if Metres(met.gap) - 2.0 * HUMAN.limb < ON_UPPER and
          Metres((1.0 - met.t) * distance(upper.a, upper.z)) > ELBOW_END:
        return true
  false


func roundedUnder(place, line, along: float): float =
  ## Bound metres carried point may read under engine's own.
  ##   Point is carried `along` past first of two recorded points, on their line.
  ##   Each figure is rounded to `place`, and two points stand at least `line` apart.
  ##   First point's own rounding, and turn of line by both points' rounding across it.
  place / 2.0 + along * sqrt(3.0) * place / line


proc heldMoments(recording: JsonNode): int =
  ## Count moments one rig sweep holds: every moment it keeps but one it stops at, where walk gave
  ##     (`seen.shownAsked`).  Planned sweep keeps no such moment: its last stands.
  recording["at"].len -
      (if recording["stopped"].getBool and not recording{"planned"}.getBool: 1 else: 0)


proc heldRig(recording: JsonNode): seq[Hand] =
  ## Find joined hands of one rig sweep, two to each join.
  ##   Of each dancer, it is one whose hand's line passes nearest each join at rest.
  let
    middle = palmMiddles(recording)
    joins = recording["joins"][0]
  for j in 0 ..< joins.len div 3:
    let join: Vector = (joins[3*j].getFloat, joins[3*j+1].getFloat, joins[3*j+2].getFloat)
    for who in Body:
      var (nearest, gap) = (Arm.Left, Inf)
      for arm in Arm:
        let
          line = capsuleAt(recording["points"][0], middle[who][arm])
          off = closest(join, join, line.a, line.z).gap
        if off < gap: (nearest, gap) = (arm, off)
      result.add (who, nearest)


proc carriedRig(recording: JsonNode, m: int, hand: Hand): Vector =
  ## Find where `hand` is carried at moment `m`, as `limb.pointCarried` reads it.
  ##   Middle of its hand's capsules, run back its radius to wrist, then `rig.carry` along it.
  let
    i = palmMiddles(recording)[hand.body][hand.arm]
    (a, z) = capsuleAt(recording["points"][m], i)
  a + unit(z - a).get * (HUMAN.carry - Metres(recording["radii"][i].getFloat))


proc liftedRig(recording: JsonNode): tuple[hands: seq[Lifted], moments: int] =
  ## List each joined hand of rig sweep at each moment couple are `RAISE` or more from face to face.
  ##   Give where it is carried (`carriedRig`).
  ##   Joined hand is one of each dancer whose line passes nearest each join at rest (`heldRig`).
  ##     Rest is Face-to-back where two chests face one way at nought.
  ##   Moments read are those sweep holds (`heldMoments`).
  ##     Every rig sweep is planned, and keeps no moment that gave (`seen.shownAsked`).
  let
    card = cardSweep(recording)
    look = recording["faces"][0]
    is_away = look[2].getFloat * look[6].getFloat + look[3].getFloat * look[7].getFloat > 0.0
    held = heldRig(recording)
  for m in 0..<heldMoments(recording):
    let at = recording["at"][m].getFloat
    if away(TurnsSimulation(at), is_away) < RAISE: continue
    inc result.moments
    for hand in held:
      result.hands.add (card, at, hand.body, hand.arm, carriedRig(recording, m, hand).z)


proc jointsHeld(recording, frame: JsonNode; held: seq[Hand]): seq[Vector] =
  ## Find shoulder, elbow and wrist of each joined hand's arm at one recorded moment.
  ##   Each arm capsule stops its radius short of both joints (`plan.placeArm`).
  ##   `isCrossed` reads it so too.
  let (tags, radii) = (recording["tag"], recording["radii"])
  for hand in held:
    for i in 0..<tags.len:
      let mark = tags[i][2].getInt
      if tags[i][0].getInt != ord(hand.body) or tags[i][1].getInt != ord(hand.arm) or
          mark notin [ord(Mark.Upper), ord(Mark.Fore)]: continue
      let
        (a, z) = capsuleAt(frame, i)
        along = unit(z - a).get * radii[i].getFloat
      if mark == ord(Mark.Upper): result.add [a - along, z + along]
      else: result.add z + along


proc leapsRig(recording: JsonNode): seq[tuple[at, leap: float]] =
  ## Measure furthest any joint of joined hand's arm, or any join, moves into each moment of sweep.
  ##   Move is from moment before, over moments one rig sweep holds (`jointsHeld`, `heldMoments`).
  let
    held = heldRig(recording)
    frames = recording["points"]
    joins = recording["joins"]
  for m in 1..<heldMoments(recording):
    let
      before = jointsHeld(recording, frames[m-1], held)
      now = jointsHeld(recording, frames[m], held)
    var leap = 0.0
    for k in 0..<now.len: leap = max(leap, distance(before[k], now[k]))
    for j in 0 ..< joins[m].len div 3:
      let
        join_before: Vector = (joins[m-1][3*j].getFloat, joins[m-1][3*j+1].getFloat,
                               joins[m-1][3*j+2].getFloat)
        join_now: Vector = (joins[m][3*j].getFloat, joins[m][3*j+1].getFloat,
                            joins[m][3*j+2].getFloat)
      leap = max(leap, distance(join_before, join_now))
    result.add (recording["at"][m].getFloat, leap)


func named(hand: Lifted): string =
  ## Name joined hand at one moment as pages name it: card, whose hand, turns, and height.
  let
    who = (if hand.who == Body.One: "lead" else: "follow")
    arm = (if hand.arm == Arm.Left: "left" else: "right")
  &"{hand.card} {who} {arm} {hand.at:+.2f}: {hand.z:.3f} m"


proc turnsHeldRig(kept: JsonNode): seq[tuple[card: string, held: float]] =
  ## Read turns from rest of furthest moment each rig sweep holds, by its card and level.
  ##   Each sweep is its way that turns positive (`seen.shown`).
  for sweep in kept["sweeps"]:
    var held = 0.0
    if sweep.hasKey("at"):
      for m in 0..<heldMoments(sweep): held = max(held, abs(sweep["at"][m].getFloat))
    result.add (cardSweep(sweep), held)


func floorPlanned(card: string): Option[float] =
  ## Read turns plan carries rig's sweep `card`, at band of its hold, way that turns positive.
  ##   Turns come from `TURNS_PLANNED`; none where table names no such card.
  for planned in TURNS_PLANNED:
    if planned.card == card: return some(float(planned.positive))



suite "Internal: What each card asks of simulation":
  var ask_by_key = initTable[string, StillAsk]()
  for ask in stillAsks(): ask_by_key[ask.key] = ask


  test "one picture is one question, whichever section draws it":
    #  Ask each frame as chain position it draws.
    #    Standard diagram's A16 is hand to hand wound half turn clockwise, which is chain's C05.
    #    A17 is C03.
    #    Asked with opposite signs, simulation stood A16 in C03's pose and A17 in C05's.
    #      That is mirror of what each card draws.
    #    Crossed pair is chain's own.
    #      A09, left to left over right to right Face-to-face, is D05.
    #      A11, right over left, is D03.
    #      Red with crossed pair's half turn asked one way, or either way.
    #        A11 stood A09's crossing, measured 2026-10-02.
    for (frame, chain) in [("A16", "C05"), ("A17", "C03"), ("A09", "D05"), ("A11", "D03")]:
      checkpoint frame & " against " & chain
      let (frame_ask, chain_ask) = (ask_by_key[frame], ask_by_key[chain])
      check frame_ask.links == chain_ask.links
      check frame_ask.rest == chain_ask.rest
      check frame_ask.who == chain_ask.who
      check float(frame_ask.turns) == float(chain_ask.turns)  # Exact: one question.
      check frame_ask.is_either_way == chain_ask.is_either_way
      check frame_ask.over == chain_ask.over


  test "page counts clockwise seen from above, and simulation anticlockwise":
    #  Ask C05 negative: chain's C05 is wound half turn clockwise.
    #    Simulation turns anticlockwise for positive turns.
    check float(ask_by_key["C05"].turns) == -0.5  # Exact: half turn, whole in binary.
    check float(ask_by_key["C03"].turns) == 0.5  # Exact: half turn, whole in binary.
    check wayTurn(HalfTurns.half) == Way.Clockwise

    # Hold each sense to its own type, so page's turn reaches simulation through one routine.
    let
      stances = standFaceToFace(Metres(1.0))
      (page, simulation) = (0.5'turns, 0.5'turnsSimulation)
    check not compiles(StillAsk(turns: page)) and compiles(StillAsk(turns: simulation))
    check not compiles(turned(stances, Body.Two, page))
    check compiles(turned(stances, Body.Two, page.toTurnsSimulation))
    for wind in STEPS:
      check float(wind.toTurnsSimulation) == -float(wind)  # Exact: negation rounds nothing.


  test "every single-hand card stands where its cell draws follow, facing as drawn":
    #  Hold that simulation turns one dancer on their own spot, and partner stays where they stand:
    #      lead who turned quarter has follow at their side, and follow who turned is still
    #      ahead.  So who turns is half of what card asks, and drawing says which half
    #      (`parts.quarterPose`).
    #    Red with every single-hand card wound by turning follow alone, measured 2026-10-02:
    #        every lead's turn and every orbit of follow stood follow ahead of lead.
    for single_index, single in SINGLES:
      for manner in Manner:
        for quarter in 0..<QUARTERS_ROUND:
          let
            ask = ask_by_key[&"st_{MANNERS[manner].tag}_{single_index}_{quarter}"]
            stood = arranged(
              turned(restStance(Metres(1.0), ask.isRestAway), ask.who, ask.turns),
            )
            drawn = relative(quarterPose(manner, quarter))
          checkpoint ask.key & ": stood " & $stood & ", drawn " & $drawn
          check isNought(apart(stood.axis, drawn.axis), 360.0)
          check isNought(apart(stood.facing, drawn.facing), 360.0)


  test "two cards of one cell stand one arrangement, turned by one dancer":
    #  Orbit lands where partner's axis turn lands (`parts.LUT_ROUND_BY_MANNER`).
    #    Page folds both onto one cell.
    #    So both turn one dancer, and hands go over one crown.
    #    Red with orbit asked over walker's crown, measured 2026-10-02.
    #      Every orbit's still stood its other manner's pose, follow's orbit as follow's own turn.
    for single_index in 0..<SINGLES.len:
      for manner in Manner:
        for mate in Manner:
          for quarter in 0..<QUARTERS_ROUND:
            for other in 0..<QUARTERS_ROUND:
              if placeComparable(quarterPose(manner, quarter)) !=
                  placeComparable(quarterPose(mate, other)):
                continue
              if quarter == 0: continue
              let
                one = ask_by_key[&"st_{MANNERS[manner].tag}_{single_index}_{quarter}"]
                two = ask_by_key[&"st_{MANNERS[mate].tag}_{single_index}_{other}"]
              checkpoint one.key & " against " & two.key
              check one.who == two.who
              check one.head == two.head


  test "every card carries joined hands over crown of dancer who turns":
    #  Carry hands over turner's crown: connection goes round dancer whose facing turns against it.
    #    Over crown, it goes round over their head.
    #    Orbit keeps walker facing centre, so centre dancer turns against connection.
    #      So hands go over their crown (`asks.turner`).
    #    Red with orbit asked over walker's crown, and every still turned by follow alone.
    #      Measured 2026-10-02.
    for ask in stillAsks():
      checkpoint ask.key
      check ask.head == ask.who
    for question in questions():
      checkpoint question.key
      check question.head == question.who


  test "every single-hand move ends where its cell's walk ends":
    #  End move at next quarter.
    #    Page walks each manner's own dancer clockwise, quarter per card (`parts.singleTurnParts`).
    #    Move ends where next quarter draws couple.
    #    Red with lead's own turn and lead's orbit turned by chain's sense, measured 2026-10-02.
    #      Both went anticlockwise, and every quarter of them ended in mirror image of its cell.
    var moves = 0
    for question in questions():
      if not question.key.startsWith("tr_"): continue
      let
        parts = question.key.split('_')
        manner = block:
          var found = Manner.low
          for candidate in Manner:
            if MANNERS[candidate].tag == parts[1]: found = candidate
          found
        stood = arranged(
          turned(restStance(Metres(1.0), question.is_away), question.who, question.turns),
        )
        drawn = relative(quarterPose(manner, parseInt(parts[4])))
      inc moves
      checkpoint question.key & ": stood " & $stood & ", drawn " & $drawn
      check isNought(apart(stood.axis, drawn.axis), 360.0)
      check isNought(apart(stood.facing, drawn.facing), 360.0)
    check moves == SINGLES.len * 4 * QUARTERS_ROUND



suite "Internal: Each hold rests at named facing":
  test "each chain rests where its connections run parallel, and alternates from there":
    #  Hold that hand to hand runs parallel Face-to-face, and crossed pair Face-to-back (rule 31).
    #    Chain steps by half turns, so facing is rest at whole turns and other
    #        of two at halves.
    for (holds, rest, other) in [(HAND_TO_HAND, Facing.FaceToFace, Facing.FaceToBack),
                                 (PAIRED, Facing.FaceToBack, Facing.FaceToFace)]:
      check facingRest(holds) == rest
      for wind in STEPS:
        let is_whole = float(wind) =~ round(float(wind))
        check facingAt(holds, wind) == some(if is_whole: rest else: other)


  test "simulation is told each card's rest where it stands couple":
    #  Check rest told.
    #    Stance simulation stands couple in, read by simulation's own words, is what card named.
    #    Card names its rest from model (`parts.facingRest`), and simulation is told only `away`.
    #    Distance puts no one at other side of other.
    for ask in stillAsks():
      checkpoint ask.key
      check facingName(restStance(Metres(1.0), ask.isRestAway)) == some(ask.rest.toFacing.name)


  test "simulation is asked no rest it cannot stand":
    #  Hold that simulation stands couple Face-to-face or follow turned half, and no other rest.
    #    Card converts its rest once (`asks.toRest`), so every other facing is refused there.
    for rest in Facing:
      if rest in {Facing.FaceToFace, Facing.FaceToBack}:
        check rest.toRest.toFacing == rest
      else:
        expect Defect: discard rest.toRest



suite "Internal: Simulation against Reference":
  #  Read each still as page shows it, so twin card is read as still it mirrors
  #      (`design/twins`).
  let recorded = block:
    var stills = initTable[string, JsonNode]()
    for still in stillsShown(parseFile(PATH_RIG)): stills[still["key"].getStr] = still
    stills
  var ask_by_key = initTable[string, StillAsk]()
  for ask in stillAsks(): ask_by_key[ask.key] = ask


  test "every crossed still lays connection its card names over at lead's crossing":
    #  Read card as named for lead's arm on top where lead's two arms cross (`route.armOver`).
    #    That crossing is one nearest lead along both connections.
    #    Frame names its own (`Frame.over`).
    #    Red with A11 asked A09's way about, measured 2026-10-02.
    #      It stood left over right, where card draws right over left.
    #    A16 and A17 draw C05 and C03, so they name what those name.
    #    Red with A17 asked to cross nothing, measured 2026-10-04.
    #      It stood 0.44 m apart, where C03 crosses at 0.36.
    var named: seq[(string, Arm)]
    for i, target in FRAMES:
      if target.over.isSome:
        let key = &"A{i * 2 + 1:02}"
        if not (ask_by_key[key].turns =~ 0'turnsSimulation):
          named.add (key, (if target.over.get == Side.Left: Arm.Left else: Arm.Right))
    for (tag, arms) in [("C", HAND_TO_HAND), ("D", PAIRED)]:
      for i, wind in STEPS:
        if not (wind =~ 0'turns): named.add (&"{tag}{i + 1:02}", armOver(wind).toArm)
    let chains = named
    for (frame, chain) in [("A16", "C05"), ("A17", "C03")]:
      for (key, arm) in chains:
        if key == chain: named.add (frame, arm)
    check named.len == 16
    for (key, arm) in named:
      let
        ask = ask_by_key[key]
        found = crossings(toArms(recorded[key], ask.links))
      checkpoint key & ": " & $found.len & " crossings"
      check found.len > 0
      if found.len == 0: continue
      var first = found[0]
      for crossing in found:
        if crossing.along + crossing.across < first.along + first.across: first = crossing
      check ask.links[first.over].ends[0].arm == arm


  test "every swan crosses three times round pair that runs straight, as card draws":
    #  Check swan (Architect, 2026-10-05, issue 375): one connection hoops, other passes through.
    #    Three crossings are held round straight line (rule 31, `design/checks`).
    #    Facing at swan sets which pair is straight (`route.straightArm`).
    #    Straight pair winds on itself less than hoop (`read.writhe`).
    #      It runs no further in plan (`read.runInPlan`).
    #    Red as planned before, measured 2026-11-03.
    #      C01 and C07 crossed twice.
    #      D01 and D07 wound pair card keeps straight.
    #        D01 wound lead's left pair -0.54 and ran it 2.19 lengths.
    #        Right pair wound -0.19 and ran 1.69.
    var swans = 0
    for (tag, arms) in [("C", HAND_TO_HAND), ("D", PAIRED)]:
      for i in [STEPS.low, STEPS.high]:
        let
          key = &"{tag}{i + 1:02}"
          ask = ask_by_key[key]
          straight = straightArm(STEPS[i], isSwanFaceToBack(arms)).toArm
          stood = toArms(recorded[key], ask.links)
          pole = (if ask.links[0].ends[0].arm == straight: 0 else: 1)
          hoop = 1 - pole
        checkpoint &"`{key}` crosses `{crossings(stood).len}` times.  Lead's {straight} pair " &
            &"winds `{writhe(stood, pole)}` and runs `{runInPlan(stood, pole)}`; other winds " &
            &"`{writhe(stood, hoop)}` and runs `{runInPlan(stood, hoop)}`."
        check crossings(stood).len == 3
        check abs(writhe(stood, pole)) < abs(writhe(stood, hoop))
        check runInPlan(stood, pole).get <= runInPlan(stood, hoop).get
        inc swans
    check swans == 4


  test "every chain rig sweeps over crown winds its swan as card draws it":
    #  Hold that rig sweeps each chain way that turns positive (`seen.shown`).
    #    Sweep passes through swan C01 or D01 draws.
    #    Sweep reaches that swan, and each moment at wind nearest swan stands as card's still does.
    #      Card's still is held by law above: three crossings round pair card draws straight.
    #      That pair winds on itself less than hoop (`read.writhe`).
    #      It runs no further in plan (`read.runInPlan`).
    #    Domain: rig's two chains swept over crown.
    #      Rig keeps moment every stride of plan as `plan.STRIDE` sets it.
    #      So sweep that passes swan keeps one within stride of it.
    #      Plan that poses arms again keeps several moments at one wind (`walk.atSwan`).
    #      Cost: rig keeps no way that turns negative, so no law reads swept swan of C07 or D07.
    #    Red as swept before, measured 2026-11-19.
    #      Cross-name chain crossed twice at +1.49.
    #      Same-name chain crossed once at +1.49, and three times at +1.45 round lead's right pair.
    #        D01 draws left pair straight.
    let sweeps = parseFile(PATH_RIG)["sweeps"]
    var swans = 0
    for (tag, arms) in [("C", HAND_TO_HAND), ("D", PAIRED)]:
      let
        key = &"{tag}{STEPS.low + 1:02}"
        ask = ask_by_key[key]
        straight = straightArm(STEPS[STEPS.low], isSwanFaceToBack(arms)).toArm
        pole = (if ask.links[0].ends[0].arm == straight: 0 else: 1)
        hoop = 1 - pole
        turns_asked = float(ask.turns)  # Recording reads plain float.
      check ask.turns > 0'turnsSimulation
      for i, cut in SHOWN:
        let links = cut.toLinks
        if cut.band != Band.Crown or links != ask.links: continue
        let sweep = sweeps[i]
        check sweep["hold"].getStr == cut.name and
            sweep["band"].getStr == LUT_WORD_BY_BAND[cut.band]
        var
          nearest = 0
          furthest = 0.0
        for m in 0..<heldMoments(sweep):
          let turns = sweep["at"][m].getFloat
          furthest = max(furthest, turns)
          if abs(turns - turns_asked) < abs(sweep["at"][nearest].getFloat - turns_asked):
            nearest = m
        let at = sweep["at"][nearest].getFloat
        checkpoint &"`{cut.name}` swept over crown holds to `{furthest:+.4f}`, and stands " &
            &"nearest `{key}` at `{at:+.4f}`."
        check furthest + PLACE_RIG / 2.0 >= turns_asked
        check abs(at - turns_asked) <= float(STRIDE) + PLACE_RIG
        for m in 0..<heldMoments(sweep):
          if sweep["at"][m].getFloat != at: continue
          let stood = toArms(momentRig(sweep, m), ask.links)
          checkpoint &"Moment `{m}` crosses `{crossings(stood).len}` times.  Lead's {straight} " &
              &"pair winds `{writhe(stood, pole)}` and runs `{runInPlan(stood, pole)}`; other " &
              &"winds `{writhe(stood, hoop)}` and runs `{runInPlan(stood, hoop)}`."
          check crossings(stood).len == 3
          check abs(writhe(stood, pole)) < abs(writhe(stood, hoop))
          check runInPlan(stood, pole).get <= runInPlan(stood, hoop).get
        inc swans
    check swans == 2


  test "every moving card that ends at swan asks for swan its card draws":
    #  Hold that moving card of chain that ends at swan asks for that swan.
    #    It asks for pair that still card of that swan draws straight.
    #    Architect ruled so on pull request 976, 2026-11-26.
    #    Page's wind of card's end names its still, and not turn of manner's own dancer.
    #      Each manner reaches same seven positions (rule 32), and two of four turn chain other way.
    #    Domain: every moving card of both chains, each manner's whole chain and its six edges.
    #      They are 56 in all.
    #      Edge asks its furthest end (`modelled.questions`).
    #      So whole chain and its two end edges end at swan: 24 cards.
    #    Red as asked before, read 2026-11-26: no moving card named its swan.
    #    Red too with pair read off turn of manner's own dancer, on 12 cards, read same day.
    #    Turns of each card where follow turns are held to its swan's own.
    #      So law reads sign of swan too.
    #    Red with those turns negated, read 2026-12-06: 12 cards failed.
    var
      question_by_key = initTable[string, Question]()
      swans, others = 0
    for question in questions(): question_by_key[question.key] = question
    for (key, still) in [("h", "C"), ("p", "D")]:
      for manner in Manner:
        let tag = MANNERS[manner].tag
        var ends = @[(&"{key}c_{tag}", STEPS.len - 1)]
        for i in 0 ..< STEPS.len - 1:
          let far = (if abs(STEPS[i]) > abs(STEPS[i+1]): i else: i + 1)
          ends.add (&"{key}w_{tag}_{i}", far)
        for (card, step) in ends:
          let
            question = question_by_key[card]
            wind = STEPS[step]
          checkpoint &"`{card}` ends at page's wind `{float(wind):+.1f}`, and names " &
              &"`{question.straight}`."
          if not (abs(wind) =~ abs(STEPS[^1])):
            check question.straight.isNone
            inc others
            continue
          let swan = ask_by_key[&"{still}{step + 1:02}"]
          check swan.straight.isSome
          check question.straight == swan.straight
          if question.who == Body.Two:
            check float(question.turns) == float(swan.turns)  # Exact: both are page's own wind.
          inc swans
    check swans == 24
    check others == 32


  test "every still stands easiest pose that held, and its search tried every pose short of ease":
    #  Hold that carried walk tries every distance, and planner every style and way.
    #    Each keeps pose nearest to ease that holds (`walk.standing`, `walk.plannedStill`).
    #    Search ends early only at pose at ease, which nothing betters.
    #    Red with first plan that held kept, measured 2026-10-03.
    #      C06 stood follow's waist at its end, discomfort 1.00.
    #      Other path of same style held at 0.19.
    var distances = 0
    for _ in stands(HUMAN): inc distances
    var checked = 0
    for key, still in recorded:
      if not still.hasKey("at"): continue
      let
        ask = ask_by_key[key]
        ways = (if ask.is_either_way: 2 else: 1)
        paths = (if isMirrorSame(ask.links): 2 else: 1)
        candidates = (if still["planned"].getBool: STYLES.len * paths * ways else: distances * ways)
        stood = still["strain"].getFloat
      var easiest = Inf
      for discomfort in still["tried"].getElems:
        if discomfort.kind != JNull: easiest = min(easiest, discomfort.getFloat)
      checkpoint &"`{key}` stood at discomfort `{stood}`; easiest pose tried held at `{easiest}`."
      check stood == easiest  # Exact: one recording writes both.
      if stood > 0.0: check still["tried"].len == candidates
      inc checked
    check checked == stillAsks().len


  test "each reflected twin card names card that keeps answer to its mirror twin":
    #  Hold that twin card keeps no still of its own (`design/rig`).
    #    It names first card that asks its mirror twin unreflected (`walk.twinAnswering`).
    #    Page shows that still mirrored.
    #    Where no card asks it, twin card keeps that answer itself and names itself.
    #    Mirror is its own undoing, figure for figure, on every still that holds.
    let kept = parseFile(PATH_RIG)
    var marks, dofs: seq[string]
    for name in kept["marks"]: marks.add name.getStr
    for name in kept["dofs"]: dofs.add name.getStr
    func isAnswerTo(other, ask: StillAsk; links: seq[Link]; turns: TurnsSimulation): bool =
      ## Decide whether `other` asks question that answers twin `ask`, unreflected.
      ##   Turns compare exactly, as `design/rig.keeperTwin` compares them.
      not twinAnswering(other.links, other.turns, other.isRestAway).is_reflected and
          other.links == links and float(other.turns) == float(turns) and
          other.isRestAway == ask.isRestAway and other.head == ask.head and
          other.is_either_way == ask.is_either_way and other.who == ask.who and
          other.over == mirrored(ask.over)
    var twins, keeping = 0
    for still in kept["stills"]:
      let
        ask = ask_by_key[still["key"].getStr]
        twin = twinAnswering(ask.links, ask.turns, ask.isRestAway)
      checkpoint ask.key
      check still.hasKey("mirror") == twin.is_reflected
      if still.hasKey("at") and still["at"].len > 0:
        let key = still["key"].getStr
        var plain = still.copy
        if plain.hasKey("mirror"): plain.delete("mirror")
        check mirrorStill(mirrorStill(still, key, marks, dofs), key, marks, dofs) == plain
      if not twin.is_reflected: continue
      inc twins
      var askers: seq[string]
      for other in stillAsks():
        if other.isAnswerTo(ask, twin.links, twin.turns): askers.add other.key
      if askers.len == 0:
        inc keeping
        check still["mirror"].getStr == ask.key
        check still.hasKey("turns")
      else:
        check still["mirror"].getStr == askers[0]
        check not still.hasKey("turns")
    checkpoint &"`{twins}` twin cards, `{keeping}` keep their own answer"
    check twins > 0


  test "every sweep and still names hand that gave, and none where nothing gave":
    #  Check that recording names hand each stop gave at, dancer and arm by ordinal.
    #    It names `null` where nothing gave: way run free, way no plan carries further, and still.
    #      Still stands where nothing gives (`seen.Shown`).
    #    Twin card keeping no still of its own names no stop.
    #    Domain: rig's sweeps and stills, and each way report reads (`readings.WayRead`).
    #      Rig's sweeps are planned and its stills stand, so no rig entry names hand.
    #      Report's walks stop, and name one.
    #    Red with hand kept as plain value, measured 2026-10-24.
    #      Of those nothing stopped, 4 sweeps and 57 stills named lead's left hand.
    let kept = parseFile(PATH_RIG)
    var (named, unnamed) = (0, 0)
    for entry in kept["sweeps"].getElems & kept["stills"].getElems:
      if not entry.hasKey("why"): continue
      let (hold, why, whose) = (entry["hold"].getStr, entry["why"].getStr, entry["whose"])
      checkpoint &"`{hold}` stopped by `{why}` names hand `{whose}`"
      if why == $Stop.None:
        check whose.kind == JNull
        inc unnamed
        continue
      inc named
      check whose.kind == JArray and whose.len == 2
      if whose.kind == JArray and whose.len == 2:
        check whose[0].getInt in 0..ord(Body.high)
        check whose[1].getInt in 0..ord(Arm.high)
    for key, sweep in parseFile(KEPT_READINGS).jsonTo(Readings).sweeps:
      for (way, reading) in [("negative", sweep.negative), ("positive", sweep.positive)]:
        checkpoint &"`{key}` {way} stopped by `{reading.why}` names hand `{reading.whose}`"
        if reading.why == Stop.None:
          check reading.whose.isNone
          inc unnamed
        else:
          check reading.whose.isSome
          inc named
    checkpoint &"`{named}` name a hand, `{unnamed}` name none"
    check named > 0
    check unnamed > 0


  test "each arm's girdle stands on its own side of its chest, in every still page shows":
    #  Hold arm to its side: page colours each arm by side it is named for (`rig_view.inkArm`).
    #    So arm named left is to stand left.
    #    Twin card's still is mirrored, so each arm is named as arm of other side (`design/twins`).
    #      Named unmirrored, it would be drawn in other arm's colour.
    var (stills, girdles) = (0, 0)
    for key, still in recorded:
      if not still.hasKey("at") or still["at"].len == 0: continue
      inc stills
      let (tags, row, look) = (still["tag"], still["points"][0], still["faces"][0])
      for i in 0..<tags.len:
        if tags[i][2].getInt != ord(Mark.Girdle): continue
        let
          (who, side) = (tags[i][0].getInt, tags[i][1].getInt)
          (at_x, at_y) = (look[4*who].getFloat, look[4*who+1].getFloat)
          (fore_x, fore_y) = (look[4*who+2].getFloat, look[4*who+3].getFloat)
          (a, z) = capsuleAt(row, i)
          (middle_x, middle_y) = ((a.x + z.x) / 2.0, (a.y + z.y) / 2.0)
          rightward = (middle_x - at_x) * fore_y - (middle_y - at_y) * fore_x
        checkpoint &"`{key}` girdle of `{who}` `{side}` stands `{rightward:.3f}` rightward"
        check (rightward > 0.0) == (side == ord(Arm.Right))
        inc girdles
    check girdles == 4 * stills


  test "each still page shows lists its torso's left capsule first":
    #  Hold that torso is two capsules side by side, left first (`rigid.trunkCapsules`).
    #    So laws read chest's right off them.
    #    Twin card's still is mirrored (`design/twins`).
    #    Red with mirror that left torso's capsules in place, read 2026-10-04.
    #      Every twin card listed right one first, so face law put face behind head.
    var (stills, torsos) = (0, 0)
    for key, still in recorded:
      if not still.hasKey("at") or still["at"].len == 0: continue
      inc stills
      let (tags, row, look) = (still["tag"], still["points"][0], still["faces"][0])
      for who in 0..1:
        var trunk: seq[int]
        for i in 0..<tags.len:
          if tags[i][0].getInt == who and tags[i][2].getInt == ord(Mark.Trunk): trunk.add i
        let
          (left, right) = (capsuleAt(row, trunk[0]), capsuleAt(row, trunk[1]))
          (fore_x, fore_y) = (look[4*who+2].getFloat, look[4*who+3].getFloat)
          across = (right.a + right.z - left.a - left.z) * 0.5
          rightward = across.x * fore_y - across.y * fore_x
        checkpoint &"`{key}` torso of `{who}` lists left capsule `{rightward:.3f}` left of right"
        check rightward > 0.0
        inc torsos
    check torsos == 2 * stills


  test "face's sphere covers face alone, reaching nose and no wider than face":
    #  Answer Architect, 2026-10-04: smaller face first, sphere covering face alone.
    #    So arm may pass close to brow and cheek.
    #    Red with sphere of head's own radius 5 cm ahead.
    #      It reached 14 cm ahead of head's axis and 9 cm to either side.
    let
      face = faceCapsule(HUMAN)
      (head_low, head_high, _) = trunkCapsules(HUMAN)[^1]
      ahead = face.a.y - ((head_low + head_high) * 0.5).y
      radius = float(face.radius)  # Plain, as `FACE_SLOP` bounds gaps read from recording too.
    checkpoint &"face reaches `{ahead + radius:.3f}` m ahead, `{radius:.3f}` m to side"
    check abs(ahead + radius - NOSE) <= FACE_SLOP
    check radius <= FACE_HALF


  test "every arm keeps clear of every face, in every still and every moment of every sweep":
    #  Hold that each dancer keeps each arm clear of every face, own and partner's (#375).
    #    Each still is read as page shows it, so twin card is read as still it mirrors.
    #    Red with no face in planner or engine, measured 2026-10-03.
    #      Of 652 recorded moments, 313 held arm inside face, 47 mm at deepest.
    #      Nearly all were dancer's own forearm across own face, with hand over crown.
    let kept = parseFile(PATH_RIG)
    var
      moments = 0
      inside: seq[string]
      deepest = Inf
    for recording in stillsShown(kept) & kept["sweeps"].getElems:
      let name =
        if recording.hasKey("key"): recording["key"].getStr
        else: recording["hold"].getStr & " " & recording["band"].getStr
      for moment, frame in recording["points"].getElems:
        let gap = gapFace(recording, frame)
        inc moments
        deepest = min(deepest, gap)
        if gap < -FACE_SLOP: inside.add &"{name}@{moment}"
    let inside_first = inside[0..<min(inside.len, WORST_SHOWN)].join(" ")
    checkpoint &"`{inside.len}` of `{moments}` moments hold arm inside face, deepest at " &
        &"`{deepest}` m: {inside_first}"
    check moments >= stillAsks().len
    check inside.len == 0


  test "joined hands stay over crown in every moment walk holds past face to face":
    #  Answer Architect, issue 611, 2026-10-11: hands stay above heads past face to face.
    #    That holds at every moment of sweep, not in stills alone (`test_rigid.nim`, still laws).
    #    Read as those read it.
    #      Each joined hand is carried no lower than crown band less `SAG`.
    #      That holds once couple are `RAISE` of turn or more from face to face.
    #      There `rigid.up` is whole.
    #      Hips' wind says so, as judge reads it, and chest, which waist turns off hips, does not.
    #    Carried point is read (`limb.pointCarried`), and not join.
    #      Ruling quotes band, 1.735 to 2.00 m.
    #      Join may sit under it while carried point is inside, as in stills.
    #    Domain: moments of rig's four sweeps over crown, way each turns positive (`seen.shown`).
    #      They are at least `FLOOR_AWAY_RIG`.
    #      Each is planned, and keeps no moment that gave (`seen.shownAsked`, `heldMoments`).
    #      Cost: rig sweeps way that turns positive alone.
    #        So no law reads hands of way that turns negative, where lowest hand found sank.
    #      Law reads hands of moments sweep holds, and not how far it turns.
    #        Law below holds that each way turns as far as plan carries it with hands lifted.
    #    Architect, pull request 629, 2026-10-12, D2: joined hands must be above past quarter turn.
    #      Quarter turn counts from face to face, as walk's judge reads it (`rigid.up` whole).
    #      This law keeps that reading.
    #      Still holds band coming back from eighth too (`rigid.height`).
    #    Rig rounds its figures, so hand may read under engine's by its rounding (`roundedUnder`).
    #      Hand gripped palm deep, nearest its wrist, turns most.
    #    Regression of issue 611, as found on 2026-10-11.
    #      Each card is kept, and its quoted hand read wherever its moment is still recorded.
    #      L-r above at +1.42: follow's right hand at 1.405 m.
    #        Rig sweeps same hold, read next.
    #      `One hand, cross name · above` at +1.42: follow's right hand at 1.406 m.
    #      `Chain, cross name · above` at +0.60: follow's left hand at 1.696 m.
    #      L-l above at -0.40: follow's left hand at 1.363 m, and R-r above at +0.40 is its mirror.
    #      L-l.R-r above at -1.86: lead's right hand at 1.667 m.
    #      Each of those three lies on way rig does not sweep, so law reads none of them.
    #    Red before its fix, read 2026-10-12 on recording of wall with slope at 270 alone.
    #      It failed on 64 of rig's 212 moments.
    let
      rig = parseFile(PATH_RIG)
      floor_crown = float(HUMAN.band[Band.Crown].lower - SAG)
      under_rig = roundedUnder(
        PLACE_RIG,
        float(gripAtPalm(HUMAN)),
        float(HUMAN.carry - handThick(HUMAN) / 2.0),
      )
      quoted = [
        (card: "One hand, cross name · above", at: 1.42, who: Body.Two, arm: Arm.Right),
        (card: "Chain, cross name · above", at: 0.60, who: Body.Two, arm: Arm.Left),
      ]
    var
      cards: HashSet[string]
      got_rig: tuple[hands: seq[Lifted], moments: int]
    for sweep in rig["sweeps"]:
      if sweep["band"].getStr != "above": continue
      cards.incl sweep["hold"].getStr & " · above"
      if not sweep.hasKey("at"): continue
      let got = liftedRig(sweep)
      got_rig.hands.add got.hands
      got_rig.moments += got.moments
    var
      under: seq[Lifted]
      moments_under: HashSet[(string, float)]
      by_card: CountTable[string]
    for hand in got_rig.hands:
      if hand.z >= floor_crown - under_rig: continue
      under.add hand
      if (hand.card, hand.at) notin moments_under: by_card.inc hand.card
      moments_under.incl (hand.card, hand.at)
    under.sort(proc (a, b: Lifted): int = cmp(a.z, b.z))
    by_card.sort
    var shown: seq[string]
    for card, count in by_card: shown.add &"{card} {count}"
    var worst: seq[string]
    for hand in under[0..<min(under.len, WORST_SHOWN)]: worst.add hand.named
    checkpoint &"Moments past face to face read: `{got_rig.moments}` of rig's sweeps over crown; " &
        &"hands read under `{floor_crown:.3f}` m less `{under_rig * 1000.0:.2f}` mm of rounding."
    check got_rig.moments >= FLOOR_AWAY_RIG
    let (shown_all, worst_all) = (shown.join(", "), worst.join("\n      "))
    checkpoint &"`{moments_under.len}` of `{got_rig.moments}` moments hold joined hand under " &
        &"crown band.\n    By card: {shown_all}.\n    Lowest:\n      {worst_all}"
    for (card, at, who, arm) in quoted:
      var (in_range, found) = (0, 0)
      for hand in got_rig.hands:
        if hand.card != card or not (hand.at =~ at): continue
        inc in_range
        if hand.who == who and hand.arm == arm: inc found
      checkpoint &"Quoted: `{card}`, {who} {arm} at {at:+.2f}: `{found}` of `{in_range}` " &
          "joined hands read there."
      check card in cards
      if in_range > 0: check found > 0
    check moments_under.len == 0


  test "every way rig sweeps turns as far as plan carries it":
    #  Answer Architect on two rulings, and hold plan to floor of each way.
    #    Pull request 629, 2026-10-12, D1: where walk alone lets joined hands sink, plan lifts them.
    #    Issue 375, 2026-10-04, D5: recording keeps planned turn of each sweep, as of each still.
    #    Plan keeps joined hands inside band and every upper arm inside shoulder's edge.
    #      It does so through `plan.bandAt` and `plan.marginsArm`.
    #      So turn it carries is floor of each way (`TURNS_PLANNED`).
    #    Way holds as far as its furthest moment, in turns from rest (`heldMoments`).
    #      Planned way keeps no moment that gave.
    #    Domain: way of each of rig's eight sweeps that turns positive (`seen.shown`).
    #      Four are held above, two held high and two held low.
    #      Every hold read names its floor, and none is left unread.
    #      Cost: way that turns negative is held to no floor, since rig keeps none.
    #    Plan's moments keep hands in band and arms inside edge; laws that read moments hold that.
    #      Laws of joined hands over crown (above) and held low or high (below) read them.
    #      Shoulder's edge holds it too (`test_shoulder.nim`).
    #    Rig rounds turn of each moment, so way may read under its floor by half that.
    #    Regression of pull request 629, as found on 2026-10-12 in recordings of `bc656d30`.
    #      Cross-name chain held above stops at 1.26 of turn either way.
    #        There follow's joined hand leaves its band.
    #      Same-name chain held above stops at +1.80, by lead's wrist.
    #        It stops at -1.66, by arm through arm.
    #      Rig holds `Chain, cross name · above` to 1.24 and `Chain, same name · above` to +1.78.
    #      Rig keeps no way that turns negative.
    #      Cost: same-name chain's floor, 1.6625, lies under that +1.78.
    #        So law does not read it short (`TURNS_PLANNED`).
    let
      by_rig = turnsHeldRig(parseFile(PATH_RIG))
      ways_rig = SHOWN.len
    var short, unfloored: seq[string]
    for (card, held) in by_rig:
      let floor = floorPlanned(card)
      if floor.isNone:
        unfloored.add card
        continue
      checkpoint &"`{card}`: holds to `{held:.4f}` of turn, plan carries `{floor.get:.4f}`."
      if held + PLACE_RIG / 2.0 < floor.get: short.add &"{card} {held:.4f}"
    checkpoint &"Ways read: `{by_rig.len}` of rig's sweeps.  Short of plan: " &
        &"`{short.join(\", \")}`.  With no floor: `{unfloored.join(\", \")}`."
    check by_rig.len == ways_rig
    check unfloored.len == 0
    check short.len == 0


  test "every rig sweep turns from rest one step at most between two moments":
    #  Hold that each way keeps every moment from rest to where it ends, each one step on from last.
    #    Step is walked (`walk.STEP`) or planned (`plan.STRIDE`).
    #    Step is none where plan poses arms again at one turn.
    #    Moment left out of way leaves step of two.
    #    Law above reads how far each way turns.
    #    Laws of hands and edge read moments each way keeps.
    #      So none of them sees way that leaves out moments it could not hold.
    #    Domain: every moment of each rig sweep, way that turns positive, from its first moment.
    #      First moment is rest (`seen.shown`).
    #      Sweep that holds no rest keeps no moment; half of sweeps is floor read.
    #    Rig rounds turn of each moment, so step may read long or back by that.
    #    Gap found 2026-10-12 in review of `cd9ec9a8`.
    #      Moments 0.80 to 1.20 of turn were taken out of `Chain, cross name · above`.
    #      They were taken out of L-r.R-l above in `cd9ec9a8:design/turns.json` too.
    #      Every law passed.
    #      Rig keeps first alone.
    let
      step_most = float(max(STEP, STRIDE))
      sweeps_least = SHOWN.len div 2
    var
      gaps: seq[string]
      read = 0
    for sweep in parseFile(PATH_RIG)["sweeps"]:
      if not sweep.hasKey("at"): continue
      let
        card = cardSweep(sweep)
        turns = sweep["at"].getElems.mapIt(it.getFloat)
      if turns.len == 0: continue
      inc read
      if abs(turns[0]) > PLACE_RIG / 2.0: gaps.add &"{card} rests at {abs(turns[0]):.4f}"
      for m in 1..<turns.len:
        let step = turns[m] - turns[m-1]
        if step < -PLACE_RIG or step > step_most + PLACE_RIG:
          gaps.add &"{card} {turns[m-1]:+.4f} to {turns[m]:+.4f}"
    checkpoint &"Rig sweeps read: `{read}`.  Gaps: `{gaps.join(\", \")}`."
    check read >= sweeps_least
    check gaps.len == 0


  test "every rig sweep moves no joint of joined hand's arm, nor its join, past leap":
    #  Answer Architect, issue 375, 2026-10-08.
    #    Eight sweeps of rig viewer look comfortable frame by frame.
    #    D5 there, 2026-10-04: each sweep is planned moment by moment, as still is.
    #    Leap is bound each walk is held to (`LEAP_RIG`).
    #    Read shoulder, elbow and wrist of each joined hand's arm, and each join (`leapsRig`).
    #      Breadth of hand is not read (issue 605).
    #    Domain: every moment each rig sweep holds (`heldMoments`), way that turns positive.
    #    Rig rounds every figure, so leap may read long by twice that.
    #    Red with six sweeps carried, read 2026-10-25 on recording of `b1ff5d83`.
    #      It failed 19 moments of 4 sweeps, 478 mm at most, `Chain, same name · high` at +0.02.
    var
      over: seq[string]
      (moments, worst) = (0, 0.0)
    for sweep in parseFile(PATH_RIG)["sweeps"]:
      if not sweep.hasKey("at"): continue
      let card = cardSweep(sweep)
      for (at, leap) in leapsRig(sweep):
        inc moments
        worst = max(worst, leap)
        if leap > LEAP_RIG + 2.0 * PLACE_RIG:
          over.add &"{card} {at:+.2f}: {int(round(leap * 1000.0))} mm"
    let over_first = over[0..<min(over.len, WORST_SHOWN)].join(", ")
    checkpoint &"`{over.len}` of `{moments}` moments leap past " &
        &"`{int(round(LEAP_RIG * 1000.0))}` mm, worst `{int(round(worst * 1000.0))}` mm: " &
        &"{over_first}"
    check moments > 0
    check over.len == 0


  test "every rig sweep crosses dancer's own arms below elbow alone, in every moment":
    #  Enforce D5 on issue 375, 2026-10-04: every still and plan keeps elbow rule.
    #    Each sweep keeps it once planned as still is.
    #    Read as still law below reads it (`isCrossed`).
    #    Domain: every moment each rig sweep holds (`heldMoments`), way that turns positive.
    #    Red with six sweeps carried, read 2026-10-25 on recording of `b1ff5d83`.
    #      It failed 4 moments of `Chain, cross name · high`, +0.88 to +0.94.
    var
      crossed: seq[string]
      moments = 0
    for sweep in parseFile(PATH_RIG)["sweeps"]:
      if not sweep.hasKey("at"): continue
      let card = cardSweep(sweep)
      for m in 0..<heldMoments(sweep):
        inc moments
        if isCrossed(sweep, sweep["points"][m]):
          crossed.add &"{card} {sweep[\"at\"][m].getFloat:+.2f}"
    let crossed_first = crossed[0..<min(crossed.len, WORST_SHOWN)].join(", ")
    checkpoint &"`{crossed.len}` of `{moments}` moments cross above elbow: {crossed_first}"
    check moments > 0
    check crossed.len == 0


  test "every rig sweep held low or high keeps joined hands in its band, in every moment":
    #  Plan holds each joined hand's carried point in band of hold (`plan.bandAt`).
    #    Judge reads that point too (`rigid.pointCarried`).
    #    Under band by `SAG` stops hold (`rigid.handUnder`).
    #    Plan lets hand over band by `OVER`, as facing over crown.
    #    Domain: every moment each rig sweep held low or high holds (`heldMoments`).
    #      Every joined hand is read (`heldRig`), way that turns positive.
    #    Rig rounds its figures, so hand may read off band by its rounding (`roundedUnder`).
    #    Red with those sweeps carried, read 2026-10-25 on recording of `b1ff5d83`.
    #      It read 151 joined hands off band, in each of four sweeps, carried from 0.878 to 1.597 m.
    let rounding = roundedUnder(
      PLACE_RIG,
      float(gripAtPalm(HUMAN)),
      float(HUMAN.carry - handThick(HUMAN) / 2.0),
    )
    var
      off: seq[string]
      (moments, sweeps) = (0, 0)
    for sweep in parseFile(PATH_RIG)["sweeps"]:
      let named = sweep["band"].getStr
      if named == LUT_WORD_BY_BAND[Band.Crown] or not sweep.hasKey("at"): continue
      inc sweeps
      let
        card = sweep["hold"].getStr & " · " & named
        band = HUMAN.band[(if named==LUT_WORD_BY_BAND[Band.Torso]: Band.Torso else: Band.Neck)]
        held = heldRig(sweep)
      for m in 0..<heldMoments(sweep):
        inc moments
        for hand in held:
          let z = carriedRig(sweep, m, hand).z
          if z < float(band.lower - SAG) - rounding or z > float(band.upper + OVER) + rounding:
            off.add &"{card} {hand.body} {hand.arm} {sweep[\"at\"][m].getFloat:+.2f}: {z:.3f} m"
    let off_first = off[0..<min(off.len, WORST_SHOWN)].join(", ")
    checkpoint &"`{off.len}` joined hands off band in `{moments}` moments of `{sweeps}` sweeps: " &
        &"{off_first}"
    check sweeps == SHOWN.countIt(it.band != Band.Crown)
    check moments > 0
    check off.len == 0


  test "every still crosses arms below elbow alone, in every moment":
    #  Hold that each dancer's own arms cross at hands or forearms, and never above elbow.
    #    Ruling is Architect's, 2026-10-04; judge reads it so (`rigid.crossed`).
    #    Each still is read as page shows it.
    #    Red with no rule, read 2026-10-04.
    #      At D02 and D06 follow's elbows swapped.
    #      Follow's upper arms lay on each other 9 cm before elbow.
    var
      crossed: seq[string]
      moments = 0
    for key, still in recorded:
      for frame in still["points"].getElems:
        inc moments
        if isCrossed(still, frame): crossed.add key
    let crossed_all = crossed.join(" ")
    checkpoint &"`{crossed.len}` of `{moments}` moments cross above elbow: {crossed_all}"
    check moments > 0
    check crossed.len == 0


  test "simulation models every card Reference draws, but cards it refuses":
    #  Hold that simulation models every card Reference draws, but cards it refuses.
    #    Every position and movement Reference draws is one dancers take with ease.
    #      So card simulation cannot reach is fault of simulation, never of card.
    #    Red with arms carried by pulls on hands alone, measured 2026-10-02.
    #      It left 33 of 231 cards unmodelled, all four swans and every whole chain among them.
    #    Card shoulder's edge stops is refused (Architect, issue 611, 2026-10-11, D1).
    #    So is card reaching no swan as drawn (Architect, pull request 976, 2026-12-06, D2).
    #    Law names each with its reason (`CARDS_REFUSED`), and Reference shows it not modelled.
    #    Each refused card stays unmodelled.
    #      So change that models one fails here, and lifts its refusal.
    let answers = parseFile(PATH_MODELLED)["answers"]
    var unmodelled, modelled_refused: seq[string]
    for key, answer in answers.pairs:
      let is_refused = CARDS_REFUSED.anyIt(it.key == key)
      if is_refused and answer.getBool: modelled_refused.add key
      elif not is_refused and not answer.getBool: unmodelled.add key
    checkpoint "unmodelled: " & unmodelled.join(" ")
    checkpoint "refused, yet modelled: " & modelled_refused.join(" ")
    check answers.len == questions().len
    for refused in CARDS_REFUSED:
      checkpoint &"`{refused.key}` refused: {refused.reason}"
      check answers.hasKey(refused.key)
    check unmodelled.len == 0
    check modelled_refused.len == 0



suite "Internal: Each recording is of tree it is kept in":
  #  Check stamps: verb whose stamp is unchanged records nothing again (`design/stamps`).
  #    So recording kept with other stamp is of other physics, other questions or other verb.
  #    Page would show it as this tree's answer.
  test "answers the Reference's badges carry the stamp the tree gives":
    check parseFile(PATH_MODELLED)["stamp"].getStr == stampModelled()


  test "recording the rig viewer plays carries the stamp the tree gives":
    check parseFile(PATH_RIG)["stamp"].getStr == stampRig()


  test "rig viewer folds in the recording without its stamp, each twin mirrored, nothing left out":
    #  Stamp changes with any change to physics, where page shows none.  Twin card is folded
    #      in as still it names, mirrored (`design/twins`).
    let
      kept = parseFile(PATH_RIG)
      page = foldRecording(kept)
      shown = stillsShown(kept)
    check not page.hasKey("stamp")
    for field, value in kept.pairs:
      if field notin ["stamp", "stills"]: check page[field] == value
    check page["stills"].len == kept["stills"].len
    for i, still in kept["stills"].getElems:
      check page["stills"][i] == shown[i]
      if not still.hasKey("mirror"): check page["stills"][i] == still



suite "Internal: Stills C cards show, as they stand":
  #  Watch C01 to C07, which Architect left standing, unconfirmed (issue 611).
  #    Every law holds their moments as it holds any other.
  #    This watch reports where one moved, judging none.
  test "each still a C card shows stands within a millimetre of its snapshot, as page shows it":
    #  Move past `MOVE_WATCHED` fails, naming card, capsule, end and move.
    #    It names verb that writes snapshot again too.
    #      That verb runs by hand, in pull request that moves still, and never to quiet this.
    #    Twin card is read as page shows it, still it names mirrored (`design/twins`).
    #      So card that comes to show other still moves too.
    #    Card whose still holds no pose, or comes to hold one, is named as moved.
    let
      kept = parseFile(PATH_RIG)
      snapshot = parseFile(PATH_WATCHED)
      marks = kept["marks"].getElems
    var shown: Table[string, JsonNode]
    for still in stillsShown(kept): shown[still["key"].getStr] = still
    var
      moved: seq[string]
      (ends, capsules_held) = (0, 0)
    for card in WATCHED:
      check card in shown
      check snapshot.hasKey(card)
      if card notin shown or not snapshot.hasKey(card): continue
      let held = snapshot[card].getElems
      capsules_held += held.len
      if not shown[card].hasKey("points"):
        if held.len > 0: moved.add &"{card} holds no pose, where snapshot holds {held.len} capsules"
        continue
      let
        tags = shown[card]["tag"].getElems
        frame = shown[card]["points"][0]
      if tags.len != held.len:
        moved.add &"{card} holds {tags.len} capsules, where snapshot holds {held.len}"
        continue
      for i in 0..<tags.len:
        var tag: seq[int]
        for figure in tags[i]: tag.add figure.getInt
        let was = @[held[i][0].getInt, held[i][1].getInt, held[i][2].getInt]
        if tag != was:
          moved.add &"{card} capsule {i} is {tag}, where snapshot holds {was}"
          continue
        let (end_a, end_z) = capsuleAt(frame, i)
        for (side, now, offset) in [("a", end_a, 0), ("z", end_z, 3)]:
          let
            was: Vector = (held[i][3+offset].getFloat, held[i][4+offset].getFloat,
                           held[i][5+offset].getFloat)
            move = distance(now, was)
          inc ends
          if move > MOVE_WATCHED:
            let
              who = (if tag[0] == ord(Body.One): "lead" else: "follow")
              arm = (if tag[1] == ord(Arm.Left): "left" else: "right")
            moved.add &"{card} capsule {i}, {who} {arm} {marks[tag[2]].getStr}, end {side} " &
                &"moved {move * 1000.0:.1f} mm"
    let moved_all = moved.join("\n    ")
    checkpoint &"`{moved.len}` changes, `{ends}` of `{2 * capsules_held}` ends compared, past " &
        &"`{MOVE_WATCHED * 1000.0}` mm; where change is meant, write snapshot again with " &
        &"`nim r tools/build.nim watched` in pull request that makes it:\n    {moved_all}"
    check moved.len == 0
    check ends == 2 * capsules_held
