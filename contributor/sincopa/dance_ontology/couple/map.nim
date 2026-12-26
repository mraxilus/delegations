## Try each state couple can hold, each half turn between them, and each place of free hand.
##
##   State stands where solver finds pose that keeps every limit (`states.stands`).
##     Search is from nothing, so it can miss one: turn into state is second look at it.
##   Half turn joins two states where route is proved clear, and ends in state it leads to.
##     Route goes both ways, so each half turn is asked once, and from its other end where it fails.
##   State is within reach where half turns lead there from one that couple can take hands in.
##     Hands are taken where every arm is open: each goes straight to partner.
##       So chain above is taken at half turn from neutral at most.
##     Two connections may lie over each other in several ways, and each way is followed by itself.
##       So turn that arrives one way is never joined to turn that leaves from other.
##   State is near end where every pose of it has some joint pressed to its end.
##     Solver never goes nearer than `MARGIN`, so joint that stands there is pressed.
##     It never looks for more room either, so it is asked for that first (`states.WIDER`).
##   Couple whose joint is pressed at exact half turn may stand off it (`states.standOff`).
##     Hips stand just where ask has them, so waist alone would else take what feet would give.
##     So state is refused, or near end, only where it is so for every facing about that half turn.
##   Free hand is laid on each place of own body and of partner, and nothing else changes.
##     Cost: how it comes there is not asked, and turn walks with both free arms hanging.
##   Everything here is asked once of state, its mirror twin and both with dancers exchanged.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strformat, strutils]

import ../simulation/vector
import ./[ask, braid, figure, lift, limits, settle, states, turn]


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
    is_whole*: bool  ## Say whether it is danced all way, from its one state to its other.
    room*: float  ## Hold how near any joint of held arm comes to its end, in radians.
    crossings*: array[2, int]  ## Hold how connections cross where it starts and where it ends.
      ##   Each as canonical state sees it, first state before last.
    source*, target*: State
      ## Hold state it sets off from, and one it leads to, by count, as dancer who turns gets there.
    route*: Route
      ## Hold its moments, up to where it stops where it is not whole; none where none is kept.

  Node = object  ## Define state in reach, as its connections cross there, and pose couple hold.
    found, crossing: int
    state: State  ## Hold state as that pose has it, which may be twin of one in map.
    pose: Pose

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

const  #  Lay out places of body.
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


proc step(
  found: Found; stands: seq[Stand]; first, last: int; who: Dancer; way: int; target: State
): Step =
  ## Walk one half turn out of state, and look whether it starts there and arrives where it leads.
  ##   Chain whose hands cannot stay over heads all way is let rest them lower on it (`dipped`).
  let
    ask = found.state.toAsk
    amount = float(way) * PI
  var route =
    if found.state.isAbove: walk(ask, who, amount)
    else: walk(ask, who, amount, stands.mapIt(it.pose))
  result = Step(first: first, last: last, source: found.state, target: target)
  if route.is_kept: (result.reached, result.route) = (float(route.poses.high) / MOMENTS_TURN, route)
  if not route.is_whole and found.state.isAbove and found.state.hold.isTwo:
    route = dipped(ask, who, amount)
    if route.is_whole: result.reached = abs(amount) / TAU
  if not route.is_whole: return
  var figure = initFigure(found.state.hold)
  result.route = route
  result.room = Inf
  for k, pose in route.poses:
    figure.place(route.guides[k].turned, pose)
    for arm in Arm:
      if figure.hold.link(arm).isNone: continue
      result.room = min(result.room, figure.roomJoints(pose, arm).worst.room)
  result.is_whole = figure.isIn(route.poses[^1], target)
  result.crossings[1] = target.crossing(figure.crossings.signed)
  figure.place(route.guides[0].turned, route.poses[0])
  if not figure.isIn(route.poses[0], found.state): result.is_whole = false
  result.crossings[0] = found.state.crossing(figure.crossings.signed)


iterator turns(map: Map, first: int): tuple[who: Dancer, way: int, target: State, last: int] =
  ## Yield each half turn out of state, with state it leads to and its place in map.
  for who in Dancer:
    for way in [1, -1]:
      let target = map.founds[first].state.turned(who, way)
      if target.isSome: yield (who, way, target.get, map.find(target.get))


func isTaken(state: State): bool =
  ## Say whether couple can take hands there: every arm open, and chain wound by half turn at most.
  state.is_wound == default(array[Arm, bool]) and abs(state.crossed) <= 1


proc seek(map: var Map) =
  ## Look again for each state that is refused, or near end, from half turns that stop close to it.
  ##   Route that is kept up to there passes poses that no lay from nothing finds.
  ##   Only half turn that leads to state as map asks it counts, and not one to twin of it.
  var desk: Desk
  for found in map.founds.mitems:
    if found.verdict >= Verdict.EasedOff: continue
    var starts: seq[Stand]
    for step in map.steps:
      if step.is_whole or step.target != found.state: continue
      let ended = found.state.toAsk.turned
      for k, pose in step.route.poses:
        var off = 0.0
        for who in Dancer: off = max(off, abs(step.route.guides[k].turned[who] - ended[who]))
        if off <= STEP_OFF * float(STEPS_OFF): starts.add Stand(pose: pose)
    if starts.len == 0: continue
    let stand = desk.standOff(found.state, starts)
    if stand.isNone: continue
    if found.off.isNone or stand.get.room > found.off.get.room: found.off = stand


func replaceBy(steps: var seq[Step], found: Step) =
  ## Keep half turn that is danced whole in place of same one that stopped short.
  if not found.is_whole: return
  for step in steps.mitems:
    if step.is_whole: continue
    if (step.first, step.last) in [(found.first, found.last), (found.last, found.first)]:
      step = found


proc reach(map: var Map) =
  ## Follow half turns from each state that hands are taken in, one way of crossing at time.
  var nodes: seq[Node]
  func add(nodes: var seq[Node], node: Node) =
    ## Put state in reach, as it is crossed there, unless it is.
    if not nodes.anyIt(it.found == node.found and it.crossing == node.crossing):
      system.add(nodes, node)

  # Start where hands are taken: straight, or one connection laid over other.
  for i, found in map.founds:
    if not found.state.isTaken: continue
    for stand in found.stands:
      let crossing = found.state.crossing(stand.signed)
      if abs(crossing) > 1: continue
      nodes.add Node(found: i, crossing: crossing, state: found.state, pose: stand.pose)

  # Follow each half turn from either end, and walk more of them where some state is still left.
  var
    steps = map.steps
    (at, walked) = (0, 0)
    is_looking_back = false
  func isLeft(nodes: seq[Node], founds: seq[Found], place: int): bool =
    ## Say whether state stands at exact half turn, and is not in reach yet.
    founds[place].stands.len > 0 and not nodes.anyIt(it.found == place)
  while true:
    while at < nodes.len:
      let node = nodes[at]
      inc at
      for step in steps:
        if not step.is_whole: continue
        if (step.first, step.crossings[0]) == (node.found, node.crossing):
          nodes.add Node(
            found: step.last, crossing: step.crossings[1], state: step.target,
            pose: step.route.poses[^1])
        if (step.last, step.crossings[1]) == (node.found, node.crossing):
          nodes.add Node(
            found: step.first,
            crossing: step.crossings[0],
            state: map.founds[step.first].state,
            pose: step.route.poses[0],
          )

    # Walk on from pose in hand to each state next to it that is left, once from each pose.
    let count = steps.len
    while walked < nodes.len and steps.len == count:
      let node = nodes[walked]
      inc walked
      for who in Dancer:
        for way in [1, -1]:
          let target = node.state.turned(who, way)
          if target.isNone: continue
          let last = map.find(target.get)
          if not nodes.isLeft(map.founds, last): continue
          steps.add Found(state: node.state).step(
            @[Stand(pose: node.pose)], node.found, last, who, way, target.get)
          if not steps[^1].is_whole: continue
          nodes.add Node(
            found: last,
            crossing: steps[^1].crossings[1],
            state: target.get,
            pose: steps[^1].route.poses[^1],
          )
          map.steps.replaceBy steps[^1]
    if at < nodes.len or walked < nodes.len: continue

    # Look back at last from each pose of state that is left, and follow every half turn again.
    if is_looking_back: break
    is_looking_back = true
    for i, found in map.founds:
      if not nodes.isLeft(map.founds, i): continue
      for stand in found.stands:
        for (who, way, target, last) in map.turns(i):
          steps.add found.step(@[stand], i, last, who, way, target)
          map.steps.replaceBy steps[^1]
    at = 0
  for node in nodes: map.founds[node.found].is_reached = true


proc surveyed*(states: seq[State]): Map =
  ## Stand each state, and walk each half turn between two of them.
  var desk: Desk
  for state in states:
    var found = Found(state: state, stands: desk.stands(state))
    if found.verdict < Verdict.Eased: found.off = desk.standOff(state, found.stands)
    result.founds.add found

  # Walk each half turn once, from whichever end it goes from.
  for first, found in result.founds:
    if found.stands.len == 0: continue
    for (who, way, target, last) in result.turns(first):
      if result.steps.anyIt((it.first, it.last) in [(first, last), (last, first)]): continue
      var best = found.step(found.stands, first, last, who, way, target)
      if not best.is_whole and result.founds[last].stands.len > 0:
        # Look for same half turn from its other end, which starts in state as map has it.
        let other = result.founds[last]
        for (who_back, way_back, back, place) in result.turns(last):
          if best.is_whole or place != first: continue
          let step = other.step(other.stands, last, first, who_back, way_back, back)
          if step.is_whole or step.reached > best.reached: best = step
      result.steps.add best
  result.seek
  result.reach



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
    stands = found.stands[0..<min(STANDS_LAID, found.stands.len)]
  contact.rests[arm] = some(site)
  var figure = initFigure(contact)
  if found.off.isSome: stands.add found.off.get
  for stand in stands:
    var ask = state.toAsk
    ask.turned = stand.turned
    var guide = ask.guide
    guide.firm_carry[arm] = 0.0
    guide.depth[arm] = DEPTH_LAID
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
    if found.state.hold.isTwo or found.verdict == Verdict.Refused: continue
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
lies. Its name has the form that the sheet of the Architect uses, with the facing behind it. A
height stands at the end of a connection where neither arm has a modifier. The list of states on
that sheet has no column for it. Each state stands here once. Its mirror twin gets the same answer.
So does the state where the two dancers change parts. Which connection lies over the other is no
part of a state.

| Words | Meaning |
| --- | --- |
| `L`, `R` | the left and the right arm of the lead |
| `l`, `r` | the left and the right arm of the follow |
| `L–to–l low` | both arms go to the partner by the short way round their own bodies, held low |
| `L-Wrap-Low` | the arm goes the long way, across the own front |
| `L-Lock-Low` | the arm goes the long way, behind the own back |
| `low` | the joined hands are under the shoulders |
| `high` | they are over the shoulders, and under the top of the head |
| `above` | they are over the top of the head, at each facing |
| at ease | a pose exists where each joint of a held arm stays clear of its end |
| 15 off | such a pose exists once a dancer stands so many degrees off the half turn |
| near an end | poses exist, and in each one that was found some joint is pressed to its end |
| refused | no pose that was found keeps every limit |
| room | degrees between that joint and its end, in the pose that leaves most |
| half turns | how many of those that lead to a state are danced whole, then how many there are |

The search starts from nothing, so it can miss a pose. A half turn toward a refused state is a
second look for one. A dancer may stand up to 30 degrees off a half turn, and a half turn ends at an
exact one.

No state has an arm behind the own neck. From below, the hand climbs the own back, and the Architect
calls that painful. From above, the arm wraps behind the own head, and nobody lets it do that. The
high lock of the sheet lays the hand on the own shoulder, with the elbow in front. It is not tried
here yet.
"""  ## Open report: what its words mean, and what it cannot say.


func toDegrees*(angle: float): int = int(round(radToDeg(angle)))
  ## Write angle as report has it, in whole degrees.


func say*(found: Found): string =
  ## Say verdict in words of report.
  case found.verdict
  of Verdict.Refused: "refused"
  of Verdict.Pressed: "near an end"
  of Verdict.EasedOff: &"{found.roomiest.get.off.toDegrees} off"
  of Verdict.Eased: "at ease"


func toItem(state: State): string = "- " & state.name
  ## Write state as item of list.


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
  let
    stoods = map.founds.filterIt(it.verdict > Verdict.Refused)
    fars = stoods.filterIt(not it.is_reached)
    offs = fars.filterIt(it.stands.len == 0)
  result.add &"\nHalf turns reach {stoods.len - fars.len} of the {stoods.len} states that are " &
    "not refused. They start where every arm is open,\nand where a chain is wound half a turn at " &
    &"most. These {offs.len} stand off the half turn alone, so\nno half turn ends in one:\n\n"
  for found in offs: result.add found.state.toItem & "\n"
  if fars.len > offs.len:
    result.add "\nThese stand at the half turn, and no route that was found leads to them:\n\n"
  for found in fars:
    if found.stands.len > 0: result.add found.state.toItem & "\n"

  # List states of each hold.
  for held in helds:
    result.add &"\n## {held}\n\n| State | Verdict | Nearest end | Room | Half turns |\n" &
      "| --- | --- | --- | --- | --- |\n"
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
            if joint == Joint.Waist: $arm.dancer else: arm.brief
        nearest = &" {toLowerAscii($joint)}, {whose} | {best.get.room.toDegrees} |"
      result.add &"| {found.state.name} | {found.say} |{nearest} " &
        &"{steps.countIt(it.is_whole)}/{steps.len} |\n"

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
    result.add &"{state.toItem}:\n  hand {laying.arm.brief}, on {whose}: " &
      toLowerAscii(lacks.join(", ")) & "\n"
