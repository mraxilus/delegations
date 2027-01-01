discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold map of every state that couple can hold to rules, to cards and to two real dances.
##
##   States are few, so each of them is asked, and each half turn between two of them.
##   What arm does is read here off angle it goes round body, which rules give for two states.
##   Map is asked live, and report that people read is held to it.
##   Each dance is read again here from its poses alone, moment by moment.
##     Moment between two facings, or with hands on way from one height to other, names no state.
##   Danger build, since every state is stood and every half turn is walked.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, os, sequtils, sets, strformat, strutils, unittest]

import ../couple/[ask, braid, clear, figure, lift, limits, map, settle, social, states, trace,
                  turn]
import ../couple/dance as playing
import ../simulation/vector
from ../design/asks import isRestAway, stillAsks
import ./naming



const  #  Count what is asked, and bound what is let.
  STATES_COUNT = 152  ## Count states up to mirror twin and exchange of dancers.
  LAYS = 12  ## Lay each state out so many ways.
  FOUND_FLOOR = 4000  ## Set floor of poses found so: 4,111 when set.
  LAYS_AGAIN = 40  ## Search so many ways again for pose that map has not kept: as many as it tries.
  STEPS_FLOOR = 129  ## Set floor of half turns that are danced whole: 130 of 150 when set.
  ROUND_MISS = 0.375  ## Let arm as laid miss its angle by this, in turns: as `states` does.
  EASED_LEAST = 150  ## Expect so many states at ease, at exact half turn or off it.
  WIDER_ASKED = degToRad(4.0)  ## Ask solver to keep joints so much further inside than margin.
  GIVE_ASKED = degToRad(3.5)  ## Let it give so much of that: folded elbow is read by its cosine.
  ASKED_FLOOR = 145  ## Set floor of states that stand when asked so: 150 when set.
  ROUND_GIVEN = 1e-9  ## Let rounding take so much off that, in radians.
  PLACED_FLOOR = 550  ## Set floor of moments of both dances that name state: 571 when set.
  UNPLACED_MOST = 12  ## Let so many name none, as hands change height over head: 7 when set.
  DANCED_FLOOR = 27  ## Set floor of states that two dances pass through: 29 when set.
  DANCED_WOUND = 6  ## Expect so many of them to have arm wound.
  FOLDINGS_COUNT = 66  ## Count high locks of one arm, and of one arm of each dancer.
  FOLDED_LEAST = 59  ## Expect so many of them at ease, at exact half turn or off it.
  FOLDS_AGAIN = 1000 .. 1039  ## Lay out so many other ways to look again for high lock.
  APART_SHARED = 0.09  ## Expect two shoulders no nearer, in metres: 0.101 when trunks touch.
  HAND_SHARED = 0.06  ## Let joined hand lie on two shoulders this far apart: 0.03 off each.
  POINTS_TRUNK = 8  ## Read trunk and head at so many places along each, and at its end.
  HAND_FOLDED = 0.12  ## Let hand lie so far from joint of own shoulder: over it and ahead.
  FOLD_MOST = degToRad(10.0)  ## Expect elbow and wrist so near their ends there: 8.2 when set.
  UNREACHED = ["L–to–l and R–to–r above, Face-to-face, swan"]
    ## List states that stand at exact half turn, and that no route found leads to.
    ##   Hands come down on way into this swan, and no lift that was found keeps it so.
  STRIDE_MOST = 0.15  ## Let no point go further than this from one moment to next, in metres.
  FACING_COUNT = 14  ## Expect so many states Face-to-face with some connection above.
  HANDS_BEHIND_FLOOR = 650
    ## Set floor of joined hands held high to partner behind, that are read: 711 when set.
  HANDS_MOVED_FLOOR = 100  ## Set floor of those that each dancer holds behind line of own head.
  BESIDE_SHORT = 0.9  ## Move hand to this share of way that head is broad, so it lies behind it.
  PRESSED = ["L-Lock-Low–to–l-lock-low and R–to–r above, Face-to-face"]
    ## List states where each pose that was found has some joint near its end.
  REFUSED = ["L–to–l and R–to–r high, Back-to-back"]
    ## List states that no pose holds: each hand would lie past head of one of two dancers.
    ##   One connection alone stands so, since couple shift aside; two ask for opposite shifts.
  REPORT = currentSourcePath.parentDir / ".." / "couple" / "states.md"

let
  STATES = states.states()  ## Keep every state, since each law asks all of them.
  MAP = surveyed(STATES)  ## Keep map, since it costs minute.
  FOLDINGS = MAP.foldings  ## Keep high locks, since they cost half of another.


func initState(hold: Hold, level: Level): State = State(hold: hold, level: [level, level])
  ## Stand couple Face-to-face in one hold, with every arm open.


func isBehindHead(figure: Figure; state: State; arm: Arm; at: Vector): bool =
  ## Read whether hand lies behind own head or past it, off capsules, and not by `states.isIn`.
  ##   Open arm holds it on own side, and arm in wrap on other one.
  let
    chest = figure.chests[arm.dancer]
    hand = at - chest.root
    aside = dot(hand, chest.right) * arm.hand * (if state.is_wound[arm]: -1.0 else: 1.0)
  for capsule in figure.capsules:
    if capsule.dancer != arm.dancer or capsule.part != Part.Head: continue
    return dot(hand, chest.fore) < 0.0 and aside < capsule.radius_a


func isHeld(figure: Figure, pose: Pose, state: State): bool =
  ## Decide whether couple as placed hold state, read off points here and not by `states.isIn`.
  ##   Joined hands at level that state names, and each arm round its body as far as it says.
  ##     Hand held high is beside each head that it is behind.
  ##     Chain above crosses as often as it is wound, and way it is wound.
  result = true
  if state.isAbove and state.hold.isTwo:
    let crossings = figure.crossings
    if crossings.signed != state.crossed or crossings.all != abs(state.crossed): result = false
  for link in Side:
    if state.hold[link].isNone: continue
    if figure.levelRead(pose[link.grip+2]) != state.level[link]: result = false
    if state.level[link] == Level.Above: continue
    for arm in [arm(Dancer.Lead, link), arm(Dancer.Follow, state.hold[link].get)]:
      let
        quarter = 0.25 * arm.hand * (if state.is_away[arm.dancer]: -1.0 else: 1.0)
        asked = if state.is_wound[arm]: -3.0 * quarter else: quarter
      if abs(figure.round(arm) - asked) > ROUND_MISS: result = false
      if state.level[link] == Level.High and figure.isBehindHead(state, arm, pose.point(link.grip)):
        result = false


func roomLeast(figure: Figure, pose: Pose): float =
  ## Read how far inside its end nearest joint of any held arm stands, as couple were last placed.
  result = Inf
  for arm in Arm:
    if figure.hold.link(arm).isNone: continue
    for room in figure.roomJoints(pose, arm): result = min(result, room)



suite "Internal: States couple can hold":
  test "each state is listed once, and its twin and its exchange are same question":
    check STATES.len == STATES_COUNT
    check STATES.deduplicate.len == STATES.len
    check STATES.mapIt(it.name).deduplicate.len == STATES.len
    for state in STATES:
      checkpoint state.name
      check state.mirrored.mirrored == state
      check state.exchanged.exchanged == state
      check state.mirrored.exchanged == state.exchanged.mirrored
      for other in [state.mirrored, state.exchanged, state.mirrored.exchanged]:
        check other.canonical == state


  test "half turn leads to state that is listed, and same half turn back leads home":
    var count = 0
    for state in STATES:
      for who in Dancer:
        for way in [1, -1]:
          let next = state.turned(who, way)
          if next.isNone: continue
          inc count
          checkpoint &"{state.name}, {who} by `{way}`: {next.get.name}"
          check next.get.canonical in STATES
          check next.get.turned(who, -way) == some(state)
    check count > 2 * STATES_COUNT


  test "no state asks for arm behind own neck, and half turn that would ask for one leads nowhere":
    var count = 0
    for state in STATES:
      for arm in Arm:
        let link = state.hold.link(arm)
        if link.isNone or state.level[link.get] != Level.High or not state.is_wound[arm]: continue
        inc count
        checkpoint state.name
        check state.is_away[arm.dancer]
    check count > 0
    for (level, is_led) in [(Level.Low, true), (Level.High, false)]:
      let half = initState([some(Side.Left), none(Side)], level).turned(Dancer.Follow, -1).get
      check half.turned(Dancer.Follow, -1).isSome == is_led


  test "state is named as sheet of Architect names it, with facing behind":
    let
      rest = initState([some(Side.Left), none(Side)], Level.Low)
      lock = rest.turned(Dancer.Follow, -1).get.turned(Dancer.Follow, -1).get
      pair = State(
        hold: [some(Side.Right), some(Side.Left)], level: [Level.High, Level.Low],
        is_away: [false, true])
      swan = initState([some(Side.Right), some(Side.Left)], Level.Above)
        .turned(Dancer.Lead, 1).get.turned(Dancer.Follow, 1).get.turned(Dancer.Follow, 1).get
    var wrap = pair
    wrap.is_wound[Arm.FollowRight] = true
    check rest.name == "L–to–l low, Face-to-face"
    check lock.name == "L–to–l-lock-low, Face-to-face"
    check lock.exchanged.name == "L-Lock-Low–to–l, Face-to-face"
    check lock.mirrored.name == "R–to–r-lock-low, Face-to-face"
    check pair.name == "L–to–r high and R–to–l low, Face-to-back"
    check wrap.name == "L–to–r-wrap-high and R–to–l low, Face-to-back"
    check swan.name == "L–to–r and R–to–l above, Back-to-face, swan"

    # High lock is named as modifier is, on arm that takes it, and changes nothing else.
    let high = initState([some(Side.Left), none(Side)], Level.High)
    check high.name({Arm.LeadLeft}) == "L-Lock-High–to–l, Face-to-face"
    check high.name({Arm.FollowLeft}) == "L–to–l-lock-high, Face-to-face"
    check pair.name({Arm.LeadLeft}) == "L-Lock-High–to–r and R–to–l low, Face-to-back"
    check wrap.name({Arm.LeadLeft}) ==
      "L-Lock-High–to–r-wrap-high and R–to–l low, Face-to-back"


  test "left to left held low wraps by half turn one way, and locks by whole turn other way":
    # Follow turns to own left as positive, seen from above.
    let
      rest = initState([some(Side.Left), none(Side)], Level.Low)
      wrap = rest.turned(Dancer.Follow, 1).get
      half = rest.turned(Dancer.Follow, -1).get
      lock = half.turned(Dancer.Follow, -1).get
    check wrap.lie(Arm.FollowLeft) == Lie.Wrap  # Rule 40.
    check half.lie(Arm.FollowLeft) == Lie.Open  # Rule 7.
    check lock.lie(Arm.FollowLeft) == Lie.Lock  # Rule 40.
    check wrap.turned(Dancer.Follow, 1).isNone  # Issue 440, 2026-10-04.
    check lock.turned(Dancer.Follow, -1).isNone  # Issue 440, 2026-10-04.


  test "arm above lies round nobody, and chain ends at its swan":
    for state in STATES:
      checkpoint state.name
      for arm in Arm:
        if state.hold.link(arm).isSome and not state.isRound(arm):
          check state.lie(arm) == Lie.Open  # Rule 8.
      check abs(state.crossed) <= 3  # Rule 30.
      for who in Dancer:
        check state.lie(arm(who, Side.Left)) == Lie.Open or
          state.lie(arm(who, Side.Right)) == Lie.Open  # Rule 39.


  test "arm laid round body goes as far round it as state says, and way it says":
    for state in STATES:
      if state.isAbove: continue
      let ask = state.toAsk
      var figure = initFigure(state.hold)
      for n in 0..<LAYS:
        figure.place(ask.turned, state.laid(n))
        for arm in Arm:
          if not state.isRound(arm): continue
          let
            quarter = 0.25 * arm.hand * (if state.is_away[arm.dancer]: -1.0 else: 1.0)
            asked = if state.is_wound[arm]: -3.0 * quarter else: quarter
          checkpoint &"{state.name}, lay `{n}`: `{arm}` goes `{figure.round(arm)}`, not `{asked}`"
          check abs(figure.round(arm) - asked) < ROUND_MISS



suite "Internal: Map of states":
  test "couple stand at ease in each state, but in one with two low locks, and one refused":
    for found in MAP.founds:
      if found.verdict >= Verdict.EasedOff: continue
      checkpoint &"{found.state.name}: `{found.verdict}`"
      if found.state.name in REFUSED:
        check found.verdict == Verdict.Refused
        continue
      check found.state.name in PRESSED and found.verdict == Verdict.Pressed
    let count = MAP.founds.countIt(it.verdict >= Verdict.EasedOff)
    checkpoint &"`{count}` at ease"
    check count >= EASED_LEAST


  test "joined hands are as high as name of state says, by joints, at each facing":
    # Hands that rest between couple are low, whatever turn was led over heads before.
    var count = 0
    for found in MAP.founds:
      let is_facing = found.state.is_away == [false, false]
      if is_facing and Level.Above in found.state.level: inc count
      var stands = found.stands
      if found.off.isSome: stands.add found.off.get
      var figure = initFigure(found.state.hold)
      for stand in stands:
        figure.place(stand.turned, stand.pose)
        for link in Side:
          if found.state.hold[link].isNone: continue
          let height = stand.pose[link.grip+2]
          checkpoint &"{found.state.name}: hand `{link}` of lead at `{height:.2f}` m"
          check figure.levelRead(height) == found.state.level[link]
    check count == FACING_COUNT


  test "joined hand held high lies beside own head, and never behind it":
    # Pose that report judges had one behind it in 15 states (2026-12-27).
    #   `L–to–l high, Back-to-back` was one of them.
    var count = 0
    for i, found in MAP.founds:
      var stands = found.stands
      if found.off.isSome: stands.add found.off.get
      for folding in FOLDINGS:
        if folding.found == i and folding.stand.isSome: stands.add folding.stand.get
      var figure = initFigure(found.state.hold)
      for stand in stands:
        figure.place(stand.turned, stand.pose)
        for arm in Arm:
          if not found.state.isRound(arm) or not found.state.is_away[arm.dancer]: continue
          let link = found.state.hold.link(arm).get
          if found.state.level[link] != Level.High: continue
          inc count
          checkpoint &"{found.state.name}: `{arm}` holds hand"
          check not figure.isBehindHead(found.state, arm, stand.pose.point(link.grip))
    checkpoint &"`{count}` hands read"
    check count >= HANDS_BEHIND_FLOOR


  test "hand moved behind own head is refused, whichever dancer holds it":
    # Hand moves by some centimetres, so arms still lie as state says, and head alone refuses it.
    var moved: array[Dancer, int]
    for found in MAP.founds:
      var figure = initFigure(found.state.hold)
      for stand in found.stands:
        figure.place(stand.turned, stand.pose)
        if not figure.isIn(stand.pose, found.state): continue
        for arm in Arm:
          if not found.state.isRound(arm): continue
          let link = found.state.hold.link(arm).get
          if found.state.level[link] != Level.High: continue
          let own = figure.chests[arm.dancer].toOwn(stand.pose.point(link.grip))
          if own.y >= 0.0 or abs(own.x) > 2.0 * RADIUS_HEAD: continue
          var pose = stand.pose
          pose.setPoint(link.grip, stand.pose.point(link.grip) - figure.chests[arm.dancer].right *
            (own.x * (1.0 - BESIDE_SHORT * RADIUS_HEAD / abs(own.x))))
          inc moved[arm.dancer]
          checkpoint &"{found.state.name}: `{arm}`, hand at `{own}`"
          check not figure.isIn(pose, found.state)
    checkpoint &"`{moved}` hands moved"
    for who in Dancer: check moved[who] >= HANDS_MOVED_FLOOR


  test "pose of each state keeps its heights and its arms, with every joint inside its end":
    for found in MAP.founds:
      var figure = initFigure(found.state.hold)
      for stand in found.stands:
        figure.place(found.state.toAsk.turned, stand.pose)
        checkpoint found.state.name
        check figure.isHeld(stand.pose, found.state)
        check stand.room > 0.0
        check stand.room == figure.roomLeast(stand.pose)
        check found.roomiest.get.room >= stand.room
      if found.off.isNone: continue

      # Look at pose off half turn too, with dancers turned as it has them.
      let off = found.off.get
      figure.place(off.turned, off.pose)
      checkpoint &"{found.state.name}, turned `{off.turned}`"
      check figure.isHeld(off.pose, found.state)
      check off.room > 0.0
      check off.room == figure.roomLeast(off.pose)

      # Hold how far off it says it stands to how far it does: larger of two dancers.
      var furthest = 0.0
      for who in Dancer:
        furthest = max(furthest, abs(off.turned[who] - found.state.toAsk.turned[who]))
      check furthest < FACING_OFF + ROUND_GIVEN
      check abs(off.off - furthest) < ROUND_GIVEN


  test "map keeps pose with most room that its search finds, and not easiest ones alone":
    # Room over mark that verdict asks for is no matter, so search stops at that.
    var
      desk: Desk
      count = 0
    for found in MAP.founds:
      if found.state.isAbove: continue
      let ask = found.state.toAsk
      var figure = initFigure(found.state.hold)
      for n in 0..<LAYS_AGAIN:
        let
          pose = found.state.laid(n)
          settled = desk.settle(figure, ask.guide, pose, pose)
        if not settled.is_standing: continue
        figure.place(ask.turned, settled.pose)
        if not figure.isHeld(settled.pose, found.state): continue
        inc count
        let room = figure.roomLeast(settled.pose)
        checkpoint &"{found.state.name}, lay `{n}`: room `{room}`"
        check found.stands.len > 0
        if found.stands.len > 0:
          check found.stands.mapIt(it.room).max > min(room, NEAR) - ROUND_GIVEN
    checkpoint &"`{count}` found"
    check count > FOUND_FLOOR


  test "state is called near end only where solver, asked for more room, finds no pose with it":
    # Solver stops at margin and looks no further, so its first pose can press where others clear.
    var
      desk: Desk
      count = 0
    for found in MAP.founds:
      if found.verdict >= Verdict.EasedOff: continue
      var figure = initFigure(found.state.hold)
      for lead in -2..2:
        for follow in -2..2:
          var ask = found.state.toAsk
          ask.turned[Dancer.Lead] += 0.5 * FACING_OFF * float(lead)
          ask.turned[Dancer.Follow] += 0.5 * FACING_OFF * float(follow)
          var guide = ask.guide
          guide.wider = WIDER_ASKED
          for n in 0..<LAYS:
            let
              pose = found.state.laid(LAYS_AGAIN + n)
              settled = desk.settle(figure, guide, pose, pose)
            inc count
            if not settled.is_standing: continue
            figure.place(ask.turned, settled.pose)
            if not figure.isHeld(settled.pose, found.state): continue
            checkpoint &"{found.state.name}, turned `{ask.turned}`, lay `{n}`"
            check figure.roomLeast(settled.pose) < NEAR
    check count > 0


  test "solver asked for more room leaves it at each joint of each held arm":
    var
      desk: Desk
      count = 0
    for found in MAP.founds:
      if found.roomiest.isNone: continue
      let best = found.roomiest.get
      var
        ask = found.state.toAsk
        figure = initFigure(found.state.hold)
      ask.turned = best.turned
      var guide = ask.guide
      guide.wider = WIDER_ASKED
      let settled = desk.settle(figure, guide, best.pose, best.pose)
      if not settled.is_standing: continue
      inc count
      figure.place(ask.turned, settled.pose)
      checkpoint found.state.name
      check figure.roomLeast(settled.pose) > MARGIN + WIDER_ASKED - GIVE_ASKED
    checkpoint &"`{count}` stand"
    check count > ASKED_FLOOR


  test "half turn that is danced whole goes from state to state that count gives, clear all way":
    # Read each end as state that it is named for, and every moment between, lifts too.
    var (count, count_lifted) = (0, 0)
    for step in MAP.steps:
      if not step.is_whole: continue
      inc count
      let
        ends = [MAP.founds[step.first].state, MAP.founds[step.last].state]
        route = step.route
        by = Dancer.toSeq.mapIt(abs(route.guides[^1].turned[it] - route.guides[0].turned[it]))
      checkpoint &"{ends[0].name} to {ends[1].name}"
      check [step.source.canonical, step.target.canonical].toHashSet == ends.toHashSet
      check min(by) < ROUND_GIVEN and abs(max(by) - PI) < ROUND_GIVEN  # One dancer alone turns.
      var
        figure = initFigure(step.target.hold)
        places: Places
      for (k, state) in [(0, step.source), (route.poses.high, step.target)]:
        figure.place(route.guides[k].turned, route.poses[k])
        check figure.isHeld(route.poses[k], state)

      # Look for what meets, overruns limit or jumps on way.
      if route.poses.len > MOMENTS_TURN div 2 + 1: inc count_lifted
      for k, pose in route.poses:
        figure.place(route.guides[k].turned, pose)
        for arm in Arm:
          if figure.hold.link(arm).isNone: continue
          for room in figure.roomJoints(pose, arm): check room > 0.0
        if k > 0:
          check clearance(figure, places, figure.places).is_clear
          check stride(route.poses[k-1], pose) < STRIDE_MOST
        places = figure.places
    checkpoint &"`{count}` whole, `{count_lifted}` with lift"
    check count >= STEPS_FLOOR
    check count_lifted > 0


  test "joined hands are lifted from open arms, and never straight out of low lock":
    # Low lock is entered from low alone (rule 37), so lift that never refuses would pass there.
    var
      desk: Desk
      count = 0
    let above = MAP.founds.mapIt(it.state).filterIt(it.name == "L–to–l above, Face-to-face")[0]
    for found in MAP.founds:
      if found.state.hold != above.hold or found.state.is_away != above.is_away: continue
      if found.state.level[Side.Left] != Level.Low: continue
      for stand in found.stands:
        inc count
        let route = desk.lifted(
          above.hold, found.state.toAsk.guide, above.toAsk.guide, stand.pose)
        checkpoint &"{found.state.name}, `{route.poses.len}` moments"
        check route.is_whole == (found.state.is_wound == default(array[Arm, bool]))
    check count > 1


  test "half turns reach each state that stands, from those where every arm is open":
    # Half turn ends at exact one, so state that stands off it alone is reached by none.
    for found in MAP.founds:
      checkpoint found.state.name
      let is_far = found.stands.len == 0 or found.state.name in UNREACHED
      check found.is_reached == not is_far

  test "each still card of Reference, held above, is state that stands, or lies between two":
    var
      desk: Desk
      (count, count_half) = (0, 0)
    for card in stillAsks():
      var
        asked: Ask
        state: State
      for link in card.links:
        var hands: array[Dancer, Side]
        for (who, arm) in link.ends: hands[Dancer(ord(who))] = Side(ord(arm))
        asked.hold[hands[Dancer.Lead]] = some(hands[Dancer.Follow])
      if asked.hold == default(Hold): continue
      inc count
      for side in Side: asked.level[side] = Level.Above
      if card.isRestAway: asked.turned[Dancer.Follow] = PI
      asked.turned[Dancer(ord(card.who))] += float(card.turns) * TAU
      var figure = initFigure(asked.hold)
      checkpoint &"card `{card.key}`"
      check desk.stills(figure, asked, 1).len == 1

      # Name state of card, or both states that quarter turn lies between, and ask map for each.
      let
        turner = Dancer(ord(card.who))
        halves = asked.turned[turner] / PI
      if abs(halves - round(halves)) < 1e-6: inc count_half
      for half in [floor(halves + 1e-6), ceil(halves - 1e-6)]:
        asked.turned[turner] = half * PI
        state = State(hold: asked.hold, level: asked.level)
        for who in Dancer: state.is_away[who] = int(round(asked.turned[who] / PI)) mod 2 != 0
        if asked.hold.isTwo: state.crossed = int(round(asked.wound))
        check MAP.founds[MAP.find(state)].verdict > Verdict.Refused
    checkpoint &"`{count}` cards, `{count_half}` at half turns"
    check count > 80
    check count_half > 45


  test "each state that two social dances pass through is at ease, and within reach":
    var
      places: seq[int]
      (count, count_unplaced) = (0, 0)
    for social in Social:
      let dance = social.initScore.play
      for i, pose in dance.poses:
        var figure = dance.placed(i)
        if figure.hold == default(Hold): continue

        # Read state that pose stands in, and leave moments between two facings out.
        let named = figure.named(pose)
        if named.isNone: continue
        let state = named.get

        # Read height off joints of both, since two dancers differ in size.
        for link in Side:
          if state.hold[link].isNone: continue
          check figure.level(pose[link.grip+2]) == figure.levelRead(pose[link.grip+2])
        if state.canonical notin STATES:
          checkpoint &"{social} at moment `{i}` names no state: {state.name}"
          inc count_unplaced
          continue
        inc count
        let place = MAP.find(state)
        if place notin places: places.add place
        checkpoint &"{social} at moment `{i}`: {state.name}"
        check MAP.founds[place].verdict >= Verdict.EasedOff
        check MAP.founds[place].is_reached
    checkpoint &"`{count}` moments name `{places.len}` states, `{count_unplaced}` name none"
    check count > PLACED_FLOOR
    check count_unplaced < UNPLACED_MOST
    check places.len > DANCED_FLOOR
    let count_wound = places.countIt(MAP.founds[it].state.is_wound != default(array[Arm, bool]))
    checkpoint &"`{count_wound}` of them have arm wound"
    check count_wound >= DANCED_WOUND


  test "each free hand comes to waist and torso of either dancer, in each state of one connection":
    let layings = MAP.layings
    check layings.len > 100
    for laying in layings:
      checkpoint &"{MAP.founds[laying.found].state.name}: `{laying.arm}`, own `{laying.is_own}`"
      check {Ground.Waist, Ground.Torso} <= laying.grounds


  test "each arm that may take high lock is asked once, alone and beside each of other dancer":
    check FOLDINGS.len == FOLDINGS_COUNT
    for i, found in MAP.founds:
      let state = found.state
      var ways: array[Dancer, seq[set[Arm]]]
      for arm in Arm:
        let link = state.hold.link(arm)
        if link.isNone or state.level[link.get] != Level.High: continue
        if Side.anyIt(state.is_wound[arm(arm.dancer, it)]): continue
        ways[arm.dancer].add {arm}
      var both: seq[set[Arm]]
      for lead in ways[Dancer.Lead]:
        for follow in ways[Dancer.Follow]:
          # Two ends of one connection are never both asked.
          let links = (lead + follow).mapIt(state.hold.link(it).get).deduplicate
          if links.len == 2: both.add lead + follow
      for folded in ways[Dancer.Lead] & ways[Dancer.Follow] & both:
        # List sets that mirror, exchange and both lead to, where state is same after them.
        var twins = @[folded]
        func turned(folded: set[Arm]; is_mirrored, is_exchanged: bool): set[Arm] =
          ## Name same arms in mirror, of other dancer, or both.
          for arm in folded:
            result.incl arm(
              Dancer(ord(arm.dancer) xor ord(is_exchanged)),
              Side(ord(arm.side) xor ord(is_mirrored)),
            )
        if state.mirrored == state: twins.add folded.turned(true, false)
        if state.exchanged == state: twins.add folded.turned(false, true)
        if state.mirrored.exchanged == state: twins.add folded.turned(true, true)
        checkpoint &"{state.name}: `{twins}`"
        check FOLDINGS.countIt(it.found == i and it.folded in twins) == 1


  test "high lock has hand on its own shoulder, with elbow ahead, and state stands as it was":
    for folding in FOLDINGS:
      let state = MAP.founds[folding.found].state
      checkpoint state.name(folding.folded)

      # Ask it only of open arm held high, of dancer with no other modifier (rule 39).
      for arm in folding.folded:
        check state.level[state.hold.link(arm).get] == Level.High
        for side in Side: check not state.is_wound[arm(arm.dancer, side)]
      if folding.stand.isNone: continue

      # Read shape off points of pose, and every joint against its end, elbow and wrist too.
      let stand = folding.stand.get
      var figure = initFigure(state.hold)
      figure.place(stand.turned, stand.pose)
      check figure.isHeld(stand.pose, state)
      check figure.roomLeast(stand.pose) > 0.0
      for arm in folding.folded:
        let
          chest = figure.chests[arm.dancer]
          hand = chest.toOwn(figure.tip(arm).at)
          shoulder: Vector = (OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER)
          elbow = chest.toOwn(figure.elbow(arm))
        check distance(hand, shoulder) < HAND_FOLDED
        check hand.z > UP_SHOULDER  # On top of it.
        check elbow.y > 0.0  # Ahead of shoulder, and not raised over it.
        check elbow.z <= UP_SHOULDER

        # Hold what verdict leaves out: shape itself folds elbow and wrist, wherever it is danced.
        let rooms = figure.roomJoints(stand.pose, arm)
        check rooms[Joint.Bend] < FOLD_MOST
        check rooms[Joint.Wrist] < FOLD_MOST

      # Hold room it says to every other joint of held arms, and how far off half turn it stands.
      var room = Inf
      for held in Arm:
        if state.hold.link(held).isNone: continue
        for joint, inside in figure.roomJoints(stand.pose, held):
          if held in folding.folded and joint in {Joint.Bend, Joint.Wrist}: continue
          room = min(room, inside)
      check stand.room == room
      var furthest = 0.0
      for who in Dancer:
        furthest = max(furthest, abs(stand.turned[who] - state.toAsk.turned[who]))
      check furthest < FACING_OFF + ROUND_GIVEN
      check abs(stand.off - furthest) < ROUND_GIVEN


  test "high lock of one arm stands in each state that stands with that arm open":
    var count = 0
    for folding in FOLDINGS:
      let found = MAP.founds[folding.found]
      checkpoint found.state.name(folding.folded)
      if folding.folded.card == 1:
        let is_standing = found.verdict != Verdict.Refused
        check folding.stand.isSome == is_standing
      if folding.stand.verdict >= Verdict.EasedOff: inc count
    checkpoint &"`{count}` at ease"
    check count >= FOLDED_LEAST


  test "high lock that is not at ease at half turn stays so, however its arms are laid out":
    # Eight lays once left four of them out that stand at ease, so other lays are tried here.
    var
      desk: Desk
      count = 0
    for folding in FOLDINGS:
      if folding.stand.verdict == Verdict.Eased: continue
      inc count
      var best: Option[Stand]
      desk.fold(MAP.founds[folding.found], folding.folded, 0, FOLDS_AGAIN, best)
      checkpoint MAP.founds[folding.found].state.name(folding.folded)
      check best.verdict < Verdict.EasedOff
    check count == FOLDINGS.countIt(it.stand.verdict != Verdict.Eased)
    check count > 0


  test "two shoulders never come so near that one joined hand lies on both":
    # Joined hands are one place here, so no connection is locked high at both of its ends.
    #   Grid goes over how couple stand, with trunks and heads clear; no dancer bows here.
    var
      contact = Contact(hold: [some(Side.Left), some(Side.Right)])
      least = Inf
      count = 0
    for arm in Arm: contact.rests[arm] = some(initSite(arm.side, WAY_FOLDED).ownSite)
    var figure = initFigure(contact)
    func isApart(figure: Figure): bool =
      ## Say whether trunk and head of each dancer stand clear of other's, read at points of each.
      for pair in figure.pairs[0..<figure.bound]:
        let (a, z) = (figure.capsules[pair.a], figure.capsules[pair.z])
        if a.arm.isSome or z.arm.isSome: continue
        for i in 0..POINTS_TRUNK:
          for j in 0..POINTS_TRUNK:
            let
              (u, v) = (float(i) / float(POINTS_TRUNK), float(j) / float(POINTS_TRUNK))
              at = figure.spots[a.a].at * (1.0 - u) + figure.spots[a.z].at * u
              to = figure.spots[z.a].at * (1.0 - v) + figure.spots[z.z].at * v
              radii = a.radius_a * (1.0 - u) + a.radius_z * u + z.radius_a * (1.0 - v) +
                z.radius_z * v
            if distance(at, to) < radii: return false
      true
    for lead in 0..1:
      for follow in 0..1:
        for off in 0..<25:
          for waists in 0..<25:
            for apart in countup(16, 56, 4):
              for aside in countup(-32, 32, 8):
                # Turn each dancer up to 30 degrees off half turn, and each waist up to 40.
                var pose: Pose
                pose[APART] = 0.01 * float(apart)
                pose[ASIDE] = 0.01 * float(aside)
                pose[waist(Dancer.Lead)] = degToRad(20.0 * float(waists div 5 - 2))
                pose[waist(Dancer.Follow)] = degToRad(20.0 * float(waists mod 5 - 2))
                figure.place([
                  PI * float(lead) + degToRad(15.0 * float(off div 5 - 2)),
                  PI * float(follow) + degToRad(15.0 * float(off mod 5 - 2)),
                ], pose)
                let
                  own = figure.landing(Arm.LeadLeft).at
                  nearest = min(
                    distance(own, figure.landing(Arm.FollowLeft).at),
                    distance(own, figure.landing(Arm.FollowRight).at))
                inc count
                if nearest < least and figure.isApart: least = nearest
    checkpoint &"`{least:.3f}` m over `{count}` ways to stand"
    check least > APART_SHARED
    check APART_SHARED > HAND_SHARED


  test "high lock presses joint only Back-to-back, across two names, with partner in high wrap":
    for folding in FOLDINGS:
      if folding.stand.verdict != Verdict.Pressed: continue
      let state = MAP.founds[folding.found].state
      checkpoint state.name(folding.folded)
      check state.is_away == [true, true]
      check folding.folded.card == 1
      for arm in folding.folded:
        let link = state.hold.link(arm).get
        check state.hold[link].get != link
        check state.lie(
          if arm.dancer == Dancer.Lead: arm(Dancer.Follow, state.hold[link].get)
          else: arm(Dancer.Lead, link)) == Lie.Wrap


  test "report is what map gives, to last word":
    let
      kept = readFile(REPORT).splitLines
      live = MAP.report(MAP.layings, FOLDINGS).splitLines
    check kept.len == live.len
    for i in 0..<min(kept.len, live.len):
      checkpoint &"line `{i + 1}`"
      check kept[i] == live[i]
