discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold passages that page plays: each is clear as file keeps it, and couple never jump.
##
##   Search that finds them takes minutes, so laws read `couple/passages.json`.
##     Nothing is taken from search: poses are placed, and read again.
##   File keeps millimetres, so two parts may overlap by hair where solver kept them apart.
##   Danger build, since every moment of every passage is placed, and looked at between too.

{.experimental: "strictFuncs".}

import std/[math, options, os, sequtils, sets, strformat, unittest]

import ../simulation/vector
import ../couple/[ask, braid, figure, passages, settle, states, trace, twin]
import ./naming


const
  STATIONS_COUNT = 283  ## Count poses that couple stand in between two passages.
  STATES_COUNT = 136  ## Count states that have one: those that stand at exact half turn.
  TURNS_COUNT = 345  ## Count half turns that file keeps, for each way that connections cross.
  RISES_COUNT = 195  ## Count changes of height that it keeps so.
  PAIRS_TURNED = 125  ## Count pairs of states that half turn joins: map has 130 that are danced.
  PAIRS_RISEN = 119  ## Count those that change of height joins: file has 133 at exact half turn.
  PRESSED_MOST = 7  ## Bound states with some joint pressed in each station: map has none.
  FACING_FLOOR = 40  ## Set floor of places Face-to-face with some connection above.
  SAME_MOST = 1e-9  ## Take two poses as one where no number differs by more.
  SUNK_MOST = 0.0005  ## Let two parts overlap by this much: 0.2 mm was most when set.
  LENGTH_GIVE = 0.005  ## Let arm be so much too long or short: solver gives 3 mm, and file rounds.
  LOOKS = 2  ## Look so many times from one moment to next, as page draws them.
  STRIDE_MOST = 0.15
    ## Let no point go further than this from one moment to next, in metres, nor follow step so.
  TURN_MOST = degToRad(12.0)  ## Let nobody turn further than this in one.
  COUPLE = currentSourcePath.parentDir / ".." / "couple"  ## Locate folder of file.

let PASSAGES = readPassages(readFile(COUPLE / "passages.json"))


func apart(a, z: Placing): float =
  ## Measure furthest any number differs, with whole turns folded away.
  for q in 0..<SIZE: result = max(result, abs(a.pose[q] - z.pose[q]))
  for who in Dancer: result = max(result, abs(wrapped(a.turned[who] - z.turned[who])))


func between(a, z: Placing, share: float): Placing =
  ## Go part way from one moment to next, as page does.
  for q in 0..<SIZE: result.pose[q] = a.pose[q] * (1.0 - share) + z.pose[q] * share
  for who in Dancer: result.turned[who] = a.turned[who] * (1.0 - share) + z.turned[who] * share


func sunk(figure: Figure): float =
  ## Measure how deep any two parts that may not meet overlap, where couple are placed.
  ##   Every pair is measured, since proof of `clear` stops at first that is not clear.
  for pair in figure.pairs:
    if not pair.is_let: result = max(result, -figure.between(pair).gap)


func missed(figure: Figure, pose: Pose): float =
  ## Measure how far any arm is off its length, and any held hand off its reach.
  for arm in Arm:
    let shoulder = figure.spots[figure.capsules[SPOTS_ARM*ord(arm)].a].at
    result = max(result, abs(distance(shoulder, figure.elbow(arm)) - UPPER))
    result = max(result, abs(distance(figure.elbow(arm), figure.wrist(arm)) - FORE))
    let link = figure.hold.link(arm)
    if link.isNone: continue
    let depth = distance(figure.wrist(arm), pose.point(link.get.grip))
    result = max(result, max(DEPTH_LEAST - depth, depth - DEPTH_MOST))


iterator places(): Place =
  ## Yield each station, seen through each change.
  for i in 0..PASSAGES.stations.high:
    for twin in Twin: yield Place(station: i, twin: twin)



suite "Internal: Twins of state":
  test "each change undoes itself, and two in either order give third":
    for station in PASSAGES.stations:
      let (state, pose) = (station.state, station.pose)
      for first in Twin:
        check state.seen(first).seen(first) == state
        for last in Twin:
          check first.then(last) == last.then(first)
          check state.seen(first).seen(last) == state.seen(first.then(last))
          let
            twice = pose.seen(state.hold, first).seen(state.seen(first).hold, last)
            once = pose.seen(state.hold, first.then(last))
          for q in 0..<SIZE: check abs(twice[q] - once[q]) < SAME_MOST


  test "joined hands are as high as name of each station says, by joints, seen through any change":
    var count = 0
    for place in places():
      let (state, moment) = (PASSAGES.state(place), PASSAGES.moment(place))
      var figure = initFigure(state.hold)
      figure.place(moment.turned, moment.pose)
      if state.is_away == [false, false] and Level.Above in state.level: inc count
      for link in Side:
        if state.hold[link].isNone: continue
        let height = moment.pose[link.grip+2]
        checkpoint &"{state.name}, `{place.twin}`: hand `{link}` of lead at `{height:.2f}` m"
        check figure.levelRead(height) == state.level[link]
    check count > FACING_FLOOR


  test "pose seen through change stands in state seen through it":
    for place in places():
      let (state, moment) = (PASSAGES.state(place), PASSAGES.moment(place))
      var figure = initFigure(state.hold)
      figure.place(moment.turned, moment.pose)
      checkpoint &"{state.name}, `{place.twin}`"
      check figure.isIn(moment.pose, state)
      if place.twin != Twin.Same: continue
      check state.crossing(figure.crossings.signed) == PASSAGES.stations[place.station].crossing



suite "Internal: Passages":
  test "each state that stands at exact half turn has station that couple can come to and leave":
    check PASSAGES.stations.len == STATIONS_COUNT
    check PASSAGES.stations.mapIt(it.state.name).toHashSet.len == STATES_COUNT
    check PASSAGES.stations.mapIt((it.state.name, it.crossing)).toHashSet.len == STATIONS_COUNT
    for i in 0..PASSAGES.stations.high: check PASSAGES.ways.anyIt(i in [it.first, it.last])


  test "most states have station with room at each joint":
    var pressed = PASSAGES.stations.mapIt(it.state.name).toHashSet
    for station in PASSAGES.stations:
      var figure = initFigure(station.state.hold)
      figure.place(station.state.toAsk.turned, station.pose)
      var room = Inf
      for arm in Arm:
        if station.state.hold.link(arm).isSome:
          room = min(room, figure.roomJoints(station.pose, arm).worst.room)
      if room >= NEAR: pressed.excl station.state.name
    checkpoint &"`{pressed.len}` states with no such station"
    check pressed.len <= PRESSED_MOST


  test "nothing meets on any passage, no joint goes past its end, and hands stay joined":
    var worst = (sunk: 0.0, missed: 0.0)
    for i, passage in PASSAGES.ways:
      let
        state = PASSAGES.stations[passage.first].state
        moments = PASSAGES.played(
          Place(station: passage.first), Choice(passage: i, kind: passage.kind))
      var figure = initFigure(state.hold)
      checkpoint &"{state.name}, passage `{i}`"
      for k, moment in moments:
        # Read moment as file keeps it: lengths of arms hold there, and nowhere between.
        figure.place(moment.turned, moment.pose)
        worst.missed = max(worst.missed, figure.missed(moment.pose))
        check figure.missed(moment.pose) < LENGTH_GIVE
        if k == 0: continue

        # Look for parts that overlap, and joints past their end, from last moment to this one.
        for look in 1..LOOKS:
          let seen = between(moments[k-1], moment, float(look) / LOOKS)
          figure.place(seen.turned, seen.pose)
          worst.sunk = max(worst.sunk, figure.sunk)
          check figure.sunk < SUNK_MOST
          for arm in Arm:
            if state.hold.link(arm).isNone: continue
            for room in figure.roomJoints(seen.pose, arm): check room > 0.0
    checkpoint &"deepest by `{worst.sunk * 1000:.2f}` mm, off by `{worst.missed * 1000:.2f}` mm"


  test "couple never jump, from station to station and at each moment between, as any twin":
    var count = 0
    for place in places():
      let choices = PASSAGES.choices(place)
      count += choices.len
      for choice in choices:
        let moments = PASSAGES.played(place, choice)
        checkpoint &"{PASSAGES.state(place).name}, `{choice}`"
        check apart(moments[0], PASSAGES.moment(place)) < SAME_MOST
        check apart(moments[^1], PASSAGES.moment(PASSAGES.target(place, choice))) < SAME_MOST
        for k in 1..moments.high:
          let (last, moment) = (moments[k-1], moments[k])
          check stride(last.pose, moment.pose) < STRIDE_MOST
          check distance(moment.pose.foot(Dancer.Follow), last.pose.foot(Dancer.Follow)) <
            STRIDE_MOST
          for who in Dancer:
            # Dancer who turns goes one way alone, and partner stays.
            let by = moment.turned[who] - last.turned[who]
            if choice.kind == Kind.Turn and who == choice.who:
              check by * float(choice.way) >= 0.0 and abs(by) < TURN_MOST
            else: check by == 0.0
        if choice.kind == Kind.Turn:
          let by = moments[^1].turned[choice.who] - moments[0].turned[choice.who]
          check abs(by - PI * float(choice.way)) < SAME_MOST
    check count == 2 * Twin.toSeq.len * (TURNS_COUNT + RISES_COUNT)  # Each way, from both its ends.


  test "arms keep their length through each change that couple are seen by":
    # Change that turned pose and body unlike would tear arms off shoulders.
    for place in places():
      let hold = PASSAGES.hold(place)
      var figure = initFigure(hold)
      for choice in PASSAGES.choices(place):
        let moments = PASSAGES.played(place, choice)
        checkpoint &"{PASSAGES.state(place).name}, `{choice}`"
        for moment in [moments[moments.len div 3], moments[moments.len div 2]]:
          figure.place(moment.turned, moment.pose)
          check figure.missed(moment.pose) < LENGTH_GIVE


  test "passage leads to state that map says, from each state and each twin of it":
    for place in places():
      let state = PASSAGES.state(place)
      var seens: HashSet[string]
      for choice in PASSAGES.choices(place):
        let
          at = PASSAGES.target(place, choice)
          target = PASSAGES.state(at)
        checkpoint &"{state.name}, `{choice}`, {target.name}"
        case choice.kind
        of Kind.Turn: check state.turned(choice.who, choice.way) == some(target)
        of Kind.Rise:
          let (below, above) = if choice.way == 1: (state, target) else: (target, state)
          check below.raised(choice.link).anyIt(it.canonical == above.canonical)
          check below.level[choice.link] < above.level[choice.link]
        check not seens.containsOrIncl(
          $(choice.kind, choice.who, choice.way, choice.link, at))  # None is offered twice.


  test "most of what map and rises found is joined":
    var turns, rises: HashSet[(string, string)]
    for passage in PASSAGES.ways:
      let
        state = PASSAGES.stations[passage.first].state
        ends = [state.name, PASSAGES.stations[passage.last].state.name]
      case passage.kind
      of Kind.Turn: turns.incl (min(ends[0], ends[1]), max(ends[0], ends[1]))
      of Kind.Rise: rises.incl (state.name, state.nameLink(passage.link))
    check PASSAGES.ways.countIt(it.kind == Kind.Turn) == TURNS_COUNT
    check PASSAGES.ways.countIt(it.kind == Kind.Rise) == RISES_COUNT
    check turns.len == PAIRS_TURNED
    check rises.len == PAIRS_RISEN


  test "file reads back to same bytes":
    check PASSAGES.toJson == readFile(COUPLE / "passages.json")
