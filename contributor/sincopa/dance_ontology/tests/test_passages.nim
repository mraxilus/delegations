discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold passages that page plays: each is clear as file keeps it, and couple never jump.
##
##   Search that finds them takes minutes, so laws read `couple/passages.json`.
##     Nothing is taken from search: poses are placed, and read again.
##   File keeps millimetres, so two parts may come nearer than solver lets them, by rounding alone.
##   Danger build, since every moment of every passage is placed.

{.experimental: "strictFuncs".}

import std/[math, options, os, sequtils, sets, strformat, unittest]

import ../couple/[ask, clear, figure, passages, settle, states, trace, twin]


const
  STATIONS_COUNT = 270  ## Count poses that couple stand in between two passages.
  STATES_COUNT = 137  ## Count states that have one: those that stand at exact half turn.
  TURNS_COUNT = 125  ## Count pairs of states that half turn joins: map has 131 that are danced.
  RISES_COUNT = 119  ## Count changes of height that are joined: file has 137 at exact half turn.
  SAME_MOST = 1e-9  ## Take two poses as one where no number differs by more.
  SUNK_MOST = 0.0005
    ## Let two parts come so near by rounding: half millimetre is most that one number is off.
  STRIDE_MOST = 0.15  ## Let no point go further than this from one moment kept to next, in metres.
  COUPLE = currentSourcePath.parentDir / ".." / "couple"  ## Locate folder of file.

let PASSAGES = readPassages(readFile(COUPLE / "passages.json"))


func apart(a, z: Placing): float =
  ## Measure furthest any number differs, with whole turns folded away.
  for q in 0..<SIZE: result = max(result, abs(a.pose[q] - z.pose[q]))
  for who in Dancer: result = max(result, abs(wrapped(a.turned[who] - z.turned[who])))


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


  test "pose seen through change stands in state seen through it":
    for place in places():
      let (state, moment) = (PASSAGES.state(place), PASSAGES.moment(place))
      var figure = initFigure(state.hold)
      figure.place(moment.turned, moment.pose)
      checkpoint &"{state.name}, `{place.twin}`"
      check figure.isIn(moment.pose, state)



suite "Internal: Passages":
  test "each state that stands at exact half turn has station, and one for each way of crossing":
    check PASSAGES.stations.len == STATIONS_COUNT
    check PASSAGES.stations.mapIt(it.state.name).toHashSet.len == STATES_COUNT
    check PASSAGES.stations.mapIt((it.state.name, it.crossing)).toHashSet.len == STATIONS_COUNT


  test "nothing meets on any passage, and no joint goes past its end":
    var worst = 0.0
    for i, passage in PASSAGES.ways:
      let
        state = PASSAGES.stations[passage.first].state
        moments = PASSAGES.played(
          Place(station: passage.first), Choice(passage: i, kind: passage.kind))
      var
        figure = initFigure(state.hold)
        places: Places
      checkpoint &"{state.name}, passage `{i}`"
      for k, moment in moments:
        figure.place(moment.turned, moment.pose)
        for arm in Arm:
          if state.hold.link(arm).isNone: continue
          for room in figure.roomJoints(moment.pose, arm): check room > 0.0
        if k > 0:
          let clearance = clearance(figure, places, figure.places)
          if not clearance.is_clear: worst = max(worst, -clearance.gap)
          check clearance.is_clear or clearance.gap > -SUNK_MOST
          check stride(moments[k-1].pose, moment.pose) < STRIDE_MOST
        places = figure.places
    checkpoint &"deepest by `{worst * 1000:.2f}` mm"


  test "couple never jump: each passage sets off where they stand, and ends where next one starts":
    for place in places():
      for choice in PASSAGES.choices(place):
        let moments = PASSAGES.played(place, choice)
        checkpoint &"{PASSAGES.state(place).name}, `{choice}`"
        check apart(moments[0], PASSAGES.moment(place)) < SAME_MOST
        check apart(moments[^1], PASSAGES.moment(PASSAGES.target(place, choice))) < SAME_MOST


  test "passage leads to state that map says, from each state and each twin of it":
    for place in places():
      let state = PASSAGES.state(place)
      for choice in PASSAGES.choices(place):
        let target = PASSAGES.state(PASSAGES.target(place, choice))
        checkpoint &"{state.name}, `{choice}`, {target.name}"
        case choice.kind
        of Kind.Turn: check state.turned(choice.who, choice.way) == some(target)
        of Kind.Rise:
          let (below, above) = if choice.way == 1: (state, target) else: (target, state)
          check below.raised(choice.link).anyIt(it.canonical == above.canonical)
          check below.level[choice.link] < above.level[choice.link]


  test "most of what map and rises found is joined":
    var turns, rises: HashSet[(string, string)]
    for passage in PASSAGES.ways:
      let
        state = PASSAGES.stations[passage.first].state
        ends = [state.name, PASSAGES.stations[passage.last].state.name]
      case passage.kind
      of Kind.Turn: turns.incl (min(ends[0], ends[1]), max(ends[0], ends[1]))
      of Kind.Rise: rises.incl (state.name, state.nameLink(passage.link))
    check turns.len == TURNS_COUNT
    check rises.len == RISES_COUNT


  test "file reads back to same bytes":
    check PASSAGES.toJson == readFile(COUPLE / "passages.json")
