## Try each state couple can hold, each half turn between them, and each place of free hand.
##
##   State stands where solver finds pose that keeps every limit (`states.stands`).
##     Search is from nothing, so it can miss one: turn into state is second look at it.
##   Half turn joins two states where route is proved clear, and ends in state it leads to.
##     Route goes both ways, so each half turn is asked once, and from its other end where it fails.
##   State is within reach where half turns lead there from one that couple can take hands in.
##     Hands are taken where every arm is open: each goes straight to partner.
##   State is near end where every pose of it has some joint pressed to its end.
##     Solver never goes nearer than `MARGIN`, so joint that stands there is pressed.
##   Couple whose joint is pressed at exact half turn may stand off it (`states.standOff`).
##     Hips stand just where ask has them, so waist alone would else take what feet would give.
##     So state is refused, or near end, only where it is so for every facing about that half turn.
##   Free hand is laid on each place of own body and of partner, and nothing else changes.
##     Cost: how it comes there is not asked, and turn walks with both free arms hanging.
##   Everything here is asked once of state, its mirror twin and both with dancers exchanged.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strformat, strutils]

import ../simulation/vector
import ./[ask, braid, figure, limits, settle, states, turn]


type  #  Define what map holds.
  Verdict* {.pure.} = enum  ## Define what model says of state, worst first.
    Refused,  ## Find no pose that keeps every limit.
    Pressed,  ## Find poses, each with some joint pressed to its end.
    EasedOff,  ## Find pose with every joint clear of its end, with dancer some way off half turn.
    Eased  ## Find such pose at exact half turn.

  Found* = object  ## Define what is found of one state.
    state*: State
    stands*: seq[Stand]  ## Hold its poses at exact half turn, easiest first.
    off*: Option[Stand]  ## Hold its pose with most room off that, where exact ones are pressed.
    is_reached*: bool

  Step* = object  ## Define half turn that leads from one state to other.
    first*, last*: int  ## Name both by their place in map.
    reached*: float  ## Hold how far it goes, in turns, from end where it goes further.
    is_whole*: bool  ## Say whether it is danced all way, and arrives in state it leads to.
    room*: float  ## Hold how near any joint of held arm comes to its end, in radians.
    target*: State  ## Hold state it leads to, by count, as dancer who turns gets there.
    arrived*: Pose  ## Hold pose it ends in, where it is whole.

  Map* = object  ## Define all that is found.
    founds*: seq[Found]
    steps*: seq[Step]

  Ground* {.pure.} = enum  ## Define places of body that free hand is laid on.
    Waist, Torso, Shoulder, Neck, Arm

  Laying* = object  ## Define where one free hand of one state can lie.
    found*: int
    arm*: Arm
    is_own*: bool  ## Say whether it lies on its own body, and not on partner.
    grounds*: set[Ground]

const  #  Say what is near end, and lay out places of body.
  NEAR* = MARGIN + degToRad(2.0)
    ## Take joint as pressed from here on: what solver keeps, and what it may give of that.
    ##   Room of states runs on past it with no gap, so state just over it is much like one under.
  BEARINGS_LAID = 8  ## Try so many bearings about body.
  HEIGHTS_LAID: array[Ground.Waist..Ground.Neck, float] = [1.03, 1.25, 0.0, 1.48]
    ## Lay hand at this height on trunk and neck; shoulder has its own places.
  WAYS_SHOULDER: array[3, Vector] = [(0.0, 0.0, 1.0), (0.0, 0.7, 0.7), (0.0, -0.7, 0.7)]
    ## Lay it on top of shoulder, on front of it, and on its back.
  ALONG_LAID = 0.6  ## Lay it so far along upper arm.
  DEPTH_LAID = 0.10  ## Lay hand on body so far past its wrist, as `score` does.
  HINTS: array[3, Vector] = [(0.5, -0.5, -0.7), (0.8, 0.0, 0.3), (0.3, 0.6, -0.5)]
    ## Start with elbow down and behind, out to side, or ahead.
  STANDS_LAID = 4  ## Start from so many poses of state.


func roomiest*(found: Found): Option[Stand] =
  ## Find pose of state that keeps furthest from every end, at exact half turn where one is at ease.
  result = found.off
  for stand in found.stands:
    if result.isNone or stand.room > result.get.room: result = some(stand)


func verdict*(found: Found): Verdict =
  ## Say what model says of state.
  let best = found.roomiest
  if best.isNone: Verdict.Refused
  elif best.get.room < NEAR: Verdict.Pressed
  elif best.get.off > 0.0: Verdict.EasedOff
  else: Verdict.Eased


func find*(map: Map, state: State): int =
  ## Find place of state in map, or of one that is same question.
  let wanted = state.canonical
  for i, found in map.founds:
    if found.state == wanted: return i
  raise newException(Defect, "State stands in no map: `" & state.name & "`.")


func isTaken(state: State): bool =
  ## Say whether couple can take hands there: every arm open, and chain wound by half turn at most.
  state.is_wound == default(array[Arm, bool]) and abs(state.crossed) <= 1


proc step(found: Found; first, last: int; who: Dancer; way: int; target: State): Step =
  ## Walk one half turn out of state, and look whether it arrives in state it leads to.
  let
    ask = found.state.toAsk
    route =
      if found.state.isAbove: walk(ask, who, float(way) * PI)
      else: walk(ask, who, float(way) * PI, found.stands.mapIt(it.pose))
  result = Step(first: first, last: last, target: target)
  if not route.is_kept: return
  result.reached = float(route.poses.high) / MOMENTS_TURN
  if not route.is_whole: return
  var figure = initFigure(found.state.hold)
  result.room = Inf
  for k, pose in route.poses:
    figure.place(route.guides[k].turned, pose)
    for arm in Arm:
      if figure.hold.link(arm).isNone: continue
      result.room = min(result.room, figure.roomJoints(pose, arm).worst.room)
  result.arrived = route.poses[^1]
  result.is_whole = figure.isIn(result.arrived, target)


proc surveyed*(states: seq[State]): Map =
  ## Stand each state, and walk each half turn between two of them.
  var desk: Desk
  for state in states:
    var found = Found(state: state, stands: desk.stands(state))
    if found.verdict < Verdict.Eased: found.off = desk.standOff(state, found.stands, NEAR)
    result.founds.add found

  # Walk each half turn once, from whichever end it goes from.
  for first, found in result.founds:
    if found.stands.len == 0: continue
    for who in Dancer:
      for way in [1, -1]:
        let target = found.state.turned(who, way)
        if target.isNone: continue
        let
          last = result.find(target.get)
          is_asked = result.steps.anyIt((it.first, it.last) in [(first, last), (last, first)])
        if is_asked: continue
        var best = found.step(first, last, who, way, target.get)
        if not best.is_whole and result.founds[last].stands.len > 0:
          # Look for same half turn from its other end, which starts in state as map has it.
          for (who_back, way_back) in [
            (Dancer.Lead, 1), (Dancer.Lead, -1), (Dancer.Follow, 1), (Dancer.Follow, -1)
          ]:
            let back = result.founds[last].state.turned(who_back, way_back)
            if best.is_whole or back.isNone or result.find(back.get) != first: continue
            let step = result.founds[last].step(first, last, who_back, way_back, back.get)
            if step.is_whole or step.reached > best.reached: best = step
        result.steps.add best

  # Follow half turns from each state that hands are taken in.
  var ways: seq[int]
  for i, found in result.founds.mpairs:
    found.is_reached = found.stands.len > 0 and found.state.isTaken
    if found.is_reached: ways.add i
  while ways.len > 0:
    let i = ways.pop
    for step in result.steps:
      if not step.is_whole or i notin [step.first, step.last]: continue
      let next = step.first + step.last - i
      if result.founds[next].is_reached: continue
      result.founds[next].is_reached = true
      ways.add next



#[ Free Hand ]#

func sites(ground: Ground): seq[Site] =
  ## List places that stand for one part of body.
  case ground
  of Ground.Waist, Ground.Torso, Ground.Neck:
    for n in 0..<BEARINGS_LAID:
      result.add initSite(TAU * float(n) / BEARINGS_LAID, HEIGHTS_LAID[ground])
  of Ground.Shoulder:
    for side in Side:
      for way in WAYS_SHOULDER: result.add initSite(side, way)
  of Ground.Arm:
    for side in Side: result.add initSite((side, ALONG_LAID), (1.0, 0.0, 0.0))


proc canLay(desk: var Desk; found: Found; arm: Arm; site: Site): bool =
  ## Decide whether state still stands with free hand on one place.
  let state = found.state
  var
    contact = Contact(hold: state.hold)
    guide = state.toAsk.guide
  contact.rests[arm] = some(site)
  guide.firm_carry[arm] = 0.0
  guide.depth[arm] = DEPTH_LAID
  var figure = initFigure(contact)
  for stand in found.stands[0..<min(STANDS_LAID, found.stands.len)]:
    for n in 0..HINTS.len:
      # Start with arm bent to place, each way in turn, and at last with it where it hung.
      var pose = stand.pose
      if n < HINTS.len:
        figure.place(guide.turned, pose)
        let
          chest = figure.chests[arm.dancer]
          hint = HINTS[n]
          shoulder = chest.toRoom((OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER))
          tip = figure.tip(arm).at
          wrist = tip - (tip - shoulder).unit.get((0.0, 0.0, 1.0)) * DEPTH_LAID
        pose.setPoint(arm.wrist, wrist)
        pose.setPoint(arm.elbow, elbowLaid(shoulder, wrist,
          chest.right * (hint.x * arm.hand) + chest.fore * hint.y + chest.up * hint.z))
      let settled = desk.settle(figure, guide, pose, pose)
      if not settled.is_standing: continue
      figure.place(guide.turned, settled.pose)
      if figure.isIn(settled.pose, state): return true


proc layings*(map: Map): seq[Laying] =
  ## Lay each free hand of each state that holds one hand on each part of each body.
  var desk: Desk
  for i, found in map.founds:
    if found.state.hold.isTwo or found.stands.len == 0: continue
    for arm in Arm:
      if found.state.hold.link(arm).isSome: continue
      for is_own in [true, false]:
        var laying = Laying(found: i, arm: arm, is_own: is_own)
        for ground in Ground:
          for n, site in ground.sites:
            # Hand lies on its own other arm alone.
            if is_own and ground == Ground.Arm and n == ord(arm.side): continue
            if not desk.canLay(found, arm, if is_own: site.ownSite else: site): continue
            laying.grounds.incl ground
            break
        result.add laying



#[ Report ]#

const INTRO = """
# What the couple model says of each state

Generated by `nim r tools/build.nim states` from `couple/map.nim`. Do not edit it by hand.

A state is a hold, the height of each connection, the facing at a half turn, and how each held arm
lies. Each state stands here once. Its mirror twin gets the same answer. So does the state where the
two dancers change parts.

| Words | Meaning |
| --- | --- |
| at ease | a pose exists where each joint of a held arm stays clear of its end |
| at ease, 15 off | such a pose exists once a dancer stands so many degrees off the half turn |
| near an end | poses exist, and in each one that was found some joint is pressed to its end |
| refused | no pose that was found keeps every limit |
| room | degrees between that joint and its end, in the pose that leaves most |
| half turns | how many of those that lead to a state are danced whole, of how many there are |

The search starts from nothing, so it can miss a pose. A half turn toward a refused state is a
second look for one. A dancer may stand up to 30 degrees off a half turn.
"""  ## Open report: what its words mean, and what it cannot say.


func toDegrees*(angle: float): int = int(round(radToDeg(angle)))
  ## Write angle as report has it, in whole degrees.


func say*(found: Found): string =
  ## Say verdict in words of report.
  case found.verdict
  of Verdict.Refused: "refused"
  of Verdict.Pressed: "near an end"
  of Verdict.EasedOff: &"at ease, {found.roomiest.get.off.toDegrees} off"
  of Verdict.Eased: "at ease"


func sayArm(state: State, who: Dancer): string =
  ## Say which arm of one dancer is wound, and how.
  result = "open"
  for side in Side:
    let arm = arm(who, side)
    if state.is_wound[arm]: result = toLowerAscii(&"{side} {state.lie(arm)}")


func cells*(found: Found): array[3, string] =
  ## Write what tells state from others under its heading: facing, then arms of each dancer.
  let position =
    if found.state.isAbove and found.state.hold.isTwo: " " & POSITIONS[abs(found.state.crossed)]
    else: ""
  [
    found.state.nameFacing & position,
    found.state.sayArm(Dancer.Lead),
    found.state.sayArm(Dancer.Follow),
  ]


func report*(map: Map, layings: seq[Laying]): string =
  ## Write what map found, as page that people read.
  # Count states of each hold and pair of heights.
  let helds = map.founds.mapIt(it.state.nameHeld).deduplicate
  result = INTRO & "\n## Counts\n\n| Held | States | At ease | Off | Near an end | Refused |\n"
  result.add "| --- | --- | --- | --- | --- | --- |\n"
  func count(name: string, founds: seq[Found]): string =
    ## Write one row of counts.
    result = &"| {name} | {founds.len} |"
    for verdict in countdown(Verdict.high, Verdict.low):
      result.add &" {founds.countIt(it.verdict == verdict)} |"
    result.add '\n'
  for held in helds: result.add count(held, map.founds.filterIt(it.state.nameHeld == held))
  result.add count("All", map.founds)
  let fars = map.founds.filterIt(it.stands.len > 0 and not it.is_reached)
  result.add &"\nHalf turns reach {map.founds.countIt(it.is_reached)} states from those where " &
    "every arm is open.\n"
  if fars.len > 0:
    result.add "They reach none of these, though each one stands:\n\n"
    for found in fars: result.add &"- {found.state.name}\n"

  # List states of each hold.
  for held in helds:
    result.add &"\n## {held}\n\n| Facing | Lead | Follow | Verdict | Nearest end | Room | " &
      "Half turns |\n| --- | --- | --- | --- | --- | --- | --- |\n"
    for i, found in map.founds:
      if found.state.nameHeld != held: continue
      let
        steps = map.steps.filterIt(i in [it.first, it.last])
        best = found.roomiest
      var nearest = " | |"
      if best.isSome:
        let
          (arm, joint) = best.get.joint
          whose =
            if joint == Joint.Waist: &"{arm.dancer}"
            else: &"{toLowerAscii($arm.side)} of {arm.dancer}"
        nearest = &" {toLowerAscii($joint)}, {whose} | {best.get.room.toDegrees} |"
      result.add "| " & found.cells.join(" | ") & &" | {found.say} |{nearest} " &
        &"{steps.countIt(it.is_whole)} of {steps.len} |\n"

  # Say which place no free hand comes to.
  result.add "\n## Free hands\n\nEach free hand of a state with one connection was laid on the " &
    "waist, the torso,\na shoulder, the neck and an upper arm, of its own body and of the " &
    "partner." &
    &"\nThat is {layings.len} hands and bodies. These are all the places that no hand came to.\n\n"
  for laying in layings:
    let
      lacks = ({Ground.low..Ground.high} - laying.grounds).toSeq
      state = map.founds[laying.found].state
      whose = if laying.is_own: "its own body" else: "the partner"
    if lacks.len == 0: continue
    result.add &"- {state.name}:\n  {toLowerAscii($laying.arm.side)} hand of " &
      &"{laying.arm.dancer}, on {whose}: {toLowerAscii(lacks.join(\", \"))}\n"
