discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold map of every state that couple can hold to rules, to cards and to two real dances.
##
##   States are few, so each of them is asked, and each half turn between two of them.
##   What arm does is read here off angle it goes round body, which rules give for two states.
##   Map is asked live, and report that people read is held to it.
##     Room is held within degree: solver may end elsewhere on other machine, by less than that.
##   Each dance is read again here from its poses alone, moment by moment.
##     Moment between two facings, or with hands on way from one height to other, names no state.
##   Danger build, since every state is stood and every half turn is walked.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, os, sequtils, strformat, strutils, unittest]

import ../couple/[ask, braid, figure, map, settle, social, states, turn]
import ../couple/dance as playing
import ../simulation/vector
from ../design/asks import isRestAway, stillAsks



const  #  Count what is asked, and bound what is let.
  STATES_COUNT = 192  ## Count states up to mirror twin and exchange of dancers.
  LAYS = 12  ## Lay each state out so many ways.
  STEPS_FLOOR = 160  ## Set floor of half turns that are danced whole: 175 of 208 when set.
  ROUND_MISS = 0.375  ## Let arm as laid miss its angle by this, in turns: as `states` does.
  ROOM_GIVE = 1  ## Let room of report be so many degrees off what map finds now.
  EASED_LEAST = 170  ## Expect so many states at ease: 141 at exact half turn, and 29 off it.
  FACING_OFF = degToRad(30.0)  ## Take dancer as at half turn within this, as map does.
  LOW_MOST = 1.34  ## Take joined hands under this as low: half way between two heights.
  HIGH_MOST = 1.63  ## Take them under this as high.
  PLACED_FLOOR = 300  ## Set floor of moments of both dances that name state.
  UNPLACED_MOST = 20  ## Let so many moments name none, as hands change height over head.
  DANCED_FLOOR = 25  ## Set floor of states that two dances pass through.
  HEIGHTS: array[Level, Slice[float]] = [0.87..1.33, 1.35..1.55, 1.72..2.05]
    ## Expect joined hands so high at each level: about torso, about neck, and over head.
  REPORT = currentSourcePath.parentDir / ".." / "couple" / "states.md"

let
  STATES = states.states()  ## Keep every state, since each law asks all of them.
  MAP = surveyed(STATES)  ## Keep map, since it costs minute.


func isTurned(state: State): bool = state.is_away[Dancer.Lead] or state.is_away[Dancer.Follow]
  ## Say whether hands held above are over heads there: Face-to-face they come down between couple.


func initState(hold: Hold, level: Level): State = State(hold: hold, level: [level, level])
  ## Stand couple Face-to-face in one hold, with every arm open.


func isHeld(figure: Figure, pose: Pose, state: State): bool =
  ## Decide whether couple as placed hold state, read off points here and not by `states.isIn`.
  ##   Joined hands at height that state names, and each arm round its body as far as it says.
  result = true
  for link in Side:
    if state.hold[link].isNone: continue
    let is_down = state.level[link] == Level.Above and not state.isTurned
    if not is_down and pose[link.grip+2] notin HEIGHTS[state.level[link]]: result = false
    if state.level[link] == Level.Above: continue
    for arm in [arm(Dancer.Lead, link), arm(Dancer.Follow, state.hold[link].get)]:
      let
        quarter = 0.25 * arm.hand * (if state.is_away[arm.dancer]: -1.0 else: 1.0)
        asked = if state.is_wound[arm]: -3.0 * quarter else: quarter
      if abs(figure.round(arm) - asked) > ROUND_MISS: result = false


func isWoundTwice(state: State): bool =
  ## Say whether one connection goes long way round both dancers.
  for link in Side:
    if state.hold[link].isNone: continue
    let follow = arm(Dancer.Follow, state.hold[link].get)
    if state.is_wound[arm(Dancer.Lead, link)] and state.is_wound[follow]: return true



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


  test "left to left held low wraps by half turn one way, and locks by whole turn other way":
    # Follow turns to own left as positive, seen from above.
    let
      rest = initState([some(Side.Left), none(Side)], Level.Low)
      wrap = rest.turned(Dancer.Follow, 1).get
      half = rest.turned(Dancer.Follow, -1).get
      lock = half.turned(Dancer.Follow, -1).get
    check wrap.lie(Arm.FollowLeft) == Lie.Wrap  # Rule 41.
    check half.lie(Arm.FollowLeft) == Lie.Open  # Rule 7.
    check lock.lie(Arm.FollowLeft) == Lie.Lock  # Rule 41.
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
  test "couple stand at ease in each state, but for arm wound round both dancers, and end of chain":
    for found in MAP.founds:
      if found.verdict >= Verdict.EasedOff: continue
      let is_end = found.state.isAbove and abs(found.state.crossed) >= 2
      checkpoint &"{found.state.name}: `{found.verdict}`"
      check found.state.isWoundTwice or is_end
    let count = MAP.founds.countIt(it.verdict >= Verdict.EasedOff)
    checkpoint &"`{count}` at ease"
    check count >= EASED_LEAST - 3


  test "pose of each state keeps its heights and its arms, with every joint inside its end":
    for found in MAP.founds:
      var figure = initFigure(found.state.hold)
      for stand in found.stands:
        figure.place(found.state.toAsk.turned, stand.pose)
        checkpoint found.state.name
        check figure.isHeld(stand.pose, found.state)
        check stand.room > 0.0


  test "half turn that is danced whole arrives in state that count gives":
    var count = 0
    for step in MAP.steps:
      if not step.is_whole: continue
      inc count
      var figure = initFigure(step.target.hold)
      figure.place(step.target.toAsk.turned, step.arrived)
      checkpoint &"{MAP.founds[step.first].state.name} to {step.target.name}"
      check figure.isHeld(step.arrived, step.target)
      check step.target.canonical in [MAP.founds[step.first].state, MAP.founds[step.last].state]
    check count > STEPS_FLOOR


  test "half turns reach each state that stands, from those where every arm is open":
    # Two states stand, and nothing found reaches them: record names both.
    let fars = MAP.founds.filterIt(it.stands.len > 0 and not it.is_reached)
    for found in fars: checkpoint &"not reached: {found.state.name}"
    check fars.len <= 2
    for found in fars: check found.state.isWoundTwice or abs(found.state.crossed) == 3

    # State that has arm wound is reached by half turn alone, so one leads there from next to it.
    for i, found in MAP.founds:
      if not found.is_reached or found.state.is_wound == default(array[Arm, bool]): continue
      checkpoint found.state.name
      check MAP.steps.anyIt(it.is_whole and i in [it.first, it.last] and
        MAP.founds[it.first+it.last-i].is_reached)


  test "each still card of Reference is state that stands, or quarter turn between two of them":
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
      let halves = asked.turned[Dancer(ord(card.who))] / PI
      if abs(halves - round(halves)) > 1e-6: continue

      # Name state of card, and ask map for it.
      inc count_half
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

        # Read which side each dancer turns to other, and leave moments between two facings out.
        var
          state = State(hold: figure.hold)
          is_placed = true
        for who in Dancer:
          let
            own = figure.chests[who]
            there = figure.chests[Dancer(1 - ord(who))].root - own.root
            ahead = dot((there.x, there.y, 0.0).unit.get, own.fore)
          state.is_away[who] = ahead < 0.0
          if abs(ahead) < cos(FACING_OFF): is_placed = false
        if not is_placed: continue

        # Read height of each connection, then how each arm lies.
        for link in Side:
          if state.hold[link].isNone: continue
          let height = pose[link.grip+2]
          state.level[link] =
            if height < LOW_MOST: Level.Low elif height < HIGH_MOST: Level.High else: Level.Above
        for arm in Arm:
          if state.isRound(arm): state.is_wound[arm] = abs(figure.round(arm)) > 0.5
        if state.isAbove and state.hold.isTwo: state.crossed = figure.crossings.signed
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


  test "each free hand comes to waist and torso of either dancer, in each state of one connection":
    let layings = MAP.layings
    check layings.len > 100
    for laying in layings:
      checkpoint &"{MAP.founds[laying.found].state.name}: `{laying.arm}`, own `{laying.is_own}`"
      check {Ground.Waist, Ground.Torso} <= laying.grounds


  test "report says of each state what map finds":
    let rows = readFile(REPORT).splitLines
    var
      held = ""
      count = 0
    for row in rows:
      if row.startsWith("## "): held = row[3..^1]
      if not row.startsWith("| ") or not MAP.founds.anyIt(it.state.nameHeld == held): continue
      let cells = row.split('|').mapIt(it.strip)
      for found in MAP.founds:
        if found.state.nameHeld != held or found.cells != cells[1..3]: continue
        inc count
        checkpoint &"{found.state.name}: `{row}`"
        check (cells[4] == "refused") == (found.verdict == Verdict.Refused)
        let is_edge = found.verdict != Verdict.Refused and
          abs(found.roomiest.get.room - NEAR) < degToRad(float(ROOM_GIVE))
        check is_edge or cells[4] == found.say
        if found.verdict == Verdict.Refused: continue
        check abs(parseInt(cells[6]) - toDegrees(found.roomiest.get.room)) <= ROOM_GIVE
    check count == STATES_COUNT
