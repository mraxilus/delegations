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
##   High lock is tried on each open arm that is held high, and nothing else changes.
##     Cost: how hand comes to own shoulder is not asked, and no turn is walked with it there.
##   Everything here is asked once of state, its mirror twin and both with dancers exchanged.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strformat, strutils]

import ../simulation/vector
import ./[ask, braid, figure, lift, limits, settle, states, turn]
from ./score import DEPTH_LAID, FIRM_LAID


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

  Folding* = object  ## Define high lock of one arm, or of one arm of each dancer, tried on state.
    found*: int
    folded*: set[Arm]
    stand*: Option[Stand]  ## Hold its pose, elbow and wrist of each locked arm left out of room.

const  #  Lay out places of body.
  BEARINGS_LAID = 8  ## Try so many bearings about body.
  HEIGHTS_LAID: array[Ground.Waist..Ground.Neck, float] = [1.03, 1.25, 0.0, 1.48]
    ## Lay hand at this height on trunk and neck; shoulder has its own places.
  WAYS_SHOULDER: array[3, Vector] = [(0.0, 0.0, 1.0), (0.0, 0.7, 0.7), (0.0, -0.7, 0.7)]
    ## Lay it on top of shoulder, on front of it, and on its back.
  ALONG_LAID = 0.6  ## Lay it so far along upper arm.
  HINTS: array[3, Vector] = [(0.5, -0.5, -0.7), (0.8, 0.0, 0.3), (0.3, 0.6, -0.5)]
    ## Start with elbow down and behind, out to side, or ahead.
  STANDS_LAID = 4  ## Start from so many poses of state.
  WAY_FOLDED*: Vector = (0.0, 0.7, 0.7)
    ## Lay locked hand on front of top of own shoulder: no pose has it on crest itself.
  HINTS_FOLDED: array[3, Vector] = [(0.05, 0.22, -0.18), (0.15, 0.15, -0.05), (-0.05, 0.12, -0.24)]
    ## Start with locked elbow so far out, ahead and up of its shoulder, as body has them.
  WAYS_BACK = STARTS_STAND ..< STARTS_STAND + 200
    ## Lay state that no half turn has reached out so many more ways, to look back from it.
  STARTS_FOLDED = 100
    ## Lay arms out anew so many ways at exact half turn: eight of them missed four poses there.
  STARTS_FOLDED_OFF = 30  ## Lay them out so many ways for each facing off it.
  GAP_FOLDED = 0.03  ## Take hand as on shoulder within this of its place on skin.


func roomiest*(found: Found): Option[Stand] =
  ## Find pose of state that keeps furthest from every end, at exact half turn where one is at ease.
  result = found.off
  for stand in found.stands:
    if result.isNone or stand.room > result.get.room: result = some(stand)


func verdict*(best: Option[Stand]): Verdict =
  ## Say what model says of state, or of high lock, by its pose with most room.
  if best.isNone: Verdict.Refused
  elif best.get.room < NEAR: Verdict.Pressed
  elif best.get.off > 0.0: Verdict.EasedOff
  else: Verdict.Eased


func verdict*(found: Found): Verdict = found.roomiest.verdict
  ## Say what model says of state.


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


iterator turns*(map: Map, first: int): tuple[who: Dancer, way: int, target: State, last: int] =
  ## Yield each half turn out of state, with state it leads to and its place in map.
  for who in Dancer:
    for way in [1, -1]:
      let target = map.founds[first].state.turned(who, way)
      if target.isSome: yield (who, way, target.get, map.find(target.get))


func isTaken*(state: State): bool =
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

    # Look back at last from each pose of state that is left, until one half turn comes from reach.
    #   Which connection lies over other decides that, so state is laid out anew many ways too.
    if is_looking_back: break
    is_looking_back = true
    var desk: Desk
    for i, found in map.founds:
      if not nodes.isLeft(map.founds, i): continue
      block looking:
        for stand in found.stands & desk.standsLaid(found.state, WAYS_BACK):
          for (who, way, target, last) in map.turns(i):
            steps.add found.step(@[stand], i, last, who, way, target)
            map.steps.replaceBy steps[^1]
            if steps[^1].is_whole and
                nodes.anyIt((it.found, it.crossing) == (last, steps[^1].crossings[1])):
              break looking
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



#[ High Lock ]#

func isFoldable(state: State, arm: Arm): bool =
  ## Decide whether arm may take high lock: held high, and no arm of its dancer has modifier.
  ##   Rule 39 leaves out dancer with two of them.
  let link = state.hold.link(arm)
  if link.isNone or state.level[link.get] != Level.High: return false
  for side in Side:
    if state.is_wound[arm(arm.dancer, side)]: return false
  true


func isFolded(figure: Figure, folded: set[Arm]): bool =
  ## Decide whether each such arm is in high lock: hand on own shoulder, and elbow ahead of it.
  ##   Elbow over its shoulder is raised, and not in front, though hand can lie there then too.
  for arm in folded:
    let elbow = figure.chests[arm.dancer].toOwn(figure.elbow(arm))
    if distance(figure.tip(arm).at, figure.landing(arm).at) > GAP_FOLDED: return false
    if elbow.y <= 0.0 or elbow.z > UP_SHOULDER: return false
  true


func isShared(state: State, folded: set[Arm]): bool =
  ## Say whether arms named hold same connection, so that its hands would be on two shoulders.
  folded.card == 2 and folded.mapIt(state.hold.link(it)).deduplicate.len == 1


proc fold*(
  desk: var Desk; found: Found; folded: set[Arm]; ring: int; lays: Slice[int];
  best: var Option[Stand]
) =
  ## Look at facings of one ring for pose where locked hand of each arm lies on own shoulder.
  ##   Better pose than `best` takes its place, and search ends at first that leaves other joints
  ##       clear.
  ##   Elbow and wrist of those arms are left out of room (`states.initStand`).
  ##   Law calls it with other lays, to ask again what map found.
  let state = found.state
  var contact = Contact(hold: state.hold)
  for arm in folded: contact.rests[arm] = some(initSite(arm.side, WAY_FOLDED).ownSite)
  var figure = initFigure(contact)

  proc start(pose: Pose, guide: Guide, hint: Vector): Pose =
    ## Lay each such hand on own shoulder with elbow ahead, and let partner reach there.
    ##   Wound arm of partner stays as it was laid, since reaching straight undoes its way round.
    result = pose
    figure.place(guide.turned, pose)
    for arm in folded:
      let
        link = state.hold.link(arm).get
        partner =
          if arm.dancer == Dancer.Lead: arm(Dancer.Follow, state.hold[link].get)
          else: arm(Dancer.Lead, link)
        chest = figure.chests[arm.dancer]
        shoulder = chest.toRoom((OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER))
        tip = figure.landing(arm).at
        elbow =
          shoulder + chest.right * (hint.x * arm.hand) + chest.fore * hint.y + chest.up * hint.z
      result.setPoint(arm.elbow, elbow)
      result.setPoint(arm.wrist, tip + (elbow - tip).unit.get * DEPTH_LAID)
      result.setPoint(link.grip, tip)
      if not state.is_wound[partner]: result.reachTo(partner, tip, guide.turned, guide.stoops)

  # Count facings nearer than ring, so that each has own lays and own way of hand to shoulder.
  var facing = if ring == 0: 0 else: (2 * ring - 1) * (2 * ring - 1)
  for (ask, off) in state.facings(ring):
    var guide = ask.guide
    for arm in folded:
      guide.is_folded[arm] = true
      guide.landing[arm] = FIRM_LAID
      guide.depth[arm] = DEPTH_LAID

    # Start as state stands or is laid out, and with hand put on shoulder from there.
    #   Off half turn, hand is put there one way for each start.
    var starts: seq[Pose]
    if best.isSome: starts.add best.get.pose
    for n in 0 ..< found.stands.len + lays.len:
      let pose =
        if n < found.stands.len: found.stands[n].pose
        else: state.laid(lays.a + n - found.stands.len + facing * lays.len)
      for k, hint in HINTS_FOLDED:
        if ring == 0 or k == (n + facing) mod HINTS_FOLDED.len:
          starts.add start(pose, guide, hint)
      starts.add pose
    inc facing

    # Ask for any pose, then for room from it, since solver is content once it stands.
    for pose in starts:
      var pose = pose
      for wider in [0.0, WIDER]:
        guide.wider = wider
        var stand = desk.tried(figure, state, guide, pose)
        if stand.isNone or not figure.isFolded(folded): break
        stand.get.off = off
        if best.isNone or stand.get.room > best.get.room: best = stand
        if stand.get.room >= NEAR: return
        pose = stand.get.pose


proc fold(desk: var Desk; found: Found; folded: set[Arm]): Option[Stand] =
  ## Find pose of high lock with every other joint clear, at facing nearest half turn.
  ##   Where none is, it is one with most room.
  ##   Cost: off half turn it starts from fewer poses, since each facing asks again.
  for ring in 0..STEPS_OFF:
    let lays = if ring == 0: 0..<STARTS_FOLDED else: 0..<STARTS_FOLDED_OFF
    desk.fold(found, folded, ring, lays, result)
    if result.verdict >= Verdict.EasedOff: return


proc foldings*(map: Map): seq[Folding] =
  ## Try high lock on one arm of either dancer, and on one of each, where they may take it.
  ##   Refused state is asked too, since locked arm lies otherwise than open one.
  ##   Arms that are same question are asked once, by first of them (`states.twins`).
  ##   Two dancers never lock same connection: its hands are in one place, and shoulders in two.
  ##     Verified by law "two shoulders never come so near that one joined hand lies on both".
  var desk: Desk
  for i, found in map.founds:
    var ways: array[Dancer, seq[set[Arm]]]
    for who in Dancer:
      ways[who].add {}
      for side in Side:
        if found.state.isFoldable(arm(who, side)): ways[who].add {arm(who, side)}
    for lead in ways[Dancer.Lead]:
      for follow in ways[Dancer.Follow]:
        let folded = lead + follow
        if folded == {} or found.state.isShared(folded): continue
        if folded != found.state.twins(folded)[0]: continue
        result.add Folding(found: i, folded: folded, stand: desk.fold(found, folded))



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

A high lock lays the held hand on top of the own shoulder, with the elbow in front (rule 37). It
goes round nothing, so it is no state of its own here, and is tried on each state below.

No state has an arm behind the own neck. From below, the hand climbs the own back, and the Architect
calls that painful. From above, the arm wraps behind the own head, and nobody lets it do that.

A joined hand that is held high lies beside the own head where the partner is behind, and never
behind it. Behind the line of the head, an open arm holds it on its own side, and an arm in a wrap
on the other side.
"""  ## Open report: what its words mean, and what it cannot say.


func toDegrees*(angle: float): int = int(round(radToDeg(angle)))
  ## Write angle as report has it, in whole degrees.


func say*(best: Option[Stand]): string =
  ## Say verdict in words of report, by pose with most room.
  case best.verdict
  of Verdict.Refused: "refused"
  of Verdict.Pressed: "near an end"
  of Verdict.EasedOff: &"{best.get.off.toDegrees} off"
  of Verdict.Eased: "at ease"


func sayNearest(best: Option[Stand]): string =
  ## Say which joint of pose with most room stands nearest its end, and how far off, as two cells.
  if best.isNone: return " | |"
  let
    (arm, joint) = best.get.joint
    whose = if joint == Joint.Waist: $arm.dancer else: arm.brief
  &" {toLowerAscii($joint)}, {whose} | {best.get.room.toDegrees} |"


func toItem(state: State): string = "- " & state.name
  ## Write state as item of list.


func reportFoldings(map: Map, foldings: seq[Folding]): string =
  ## Write where high lock stands, and where it does not.
  result = "\n## High locks\n\n" & """
In a high lock, the held hand lies on top of the own shoulder, with the elbow in front (rule 37).
It was tried on each open arm that is held high, where that dancer has no other modifier (rule 39).
It was tried on one dancer, and on both at once. The shape itself folds the elbow and the wrist of
that arm close to their ends. So those two joints are left out here, and the verdict speaks of every
other joint.

Two dancers never lock the same connection here, as in `L-Lock-High–to–l-lock-high`. Its joined
hands are in one place, and two shoulders do not come so near.

| Locked | High locks | At ease | Off | Near an end | Refused |
| --- | --- | --- | --- | --- | --- |
"""
  func count(name: string, foldings: seq[Folding]): string =
    ## Write one row of counts.
    result = &"| {name} | {foldings.len} |"
    for verdict in countdown(Verdict.high, Verdict.low):
      result.add &" {foldings.countIt(it.stand.verdict == verdict)} |"
    result.add '\n'
  result.add count("one arm", foldings.filterIt(it.folded.card == 1))
  result.add count("one arm of each dancer", foldings.filterIt(it.folded.card == 2))
  result.add count("All", foldings)
  result.add "\n| State | Verdict | Nearest end | Room |\n| --- | --- | --- | --- |\n"
  for folding in foldings:
    let name = map.founds[folding.found].state.name(folding.folded)
    result.add &"| {name} | {folding.stand.say} |{folding.stand.sayNearest}\n"


func report*(map: Map, layings: seq[Laying], foldings: seq[Folding]): string =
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
      result.add &"| {found.state.name} | {best.say} |{best.sayNearest} " &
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
  result.add map.reportFoldings(foldings)
