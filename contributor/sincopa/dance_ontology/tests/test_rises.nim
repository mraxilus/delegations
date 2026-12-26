discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold each change of height of couple to rules, to workbook of Architect and to two real dances.
##
##   Search is long, so it is kept in `couple/rises.json` with start of each route it found.
##     Each route is walked again here from there, and read off its poses alone: its ends, its
##         joints, and what it passes. So none stands on file alone.
##     Rise with no route is asked once more alone, since file says how much was tried.
##       Counts of routes are written here, so no route leaves file unseen.
##   Rules and workbook say which heights lead to lock and to wrap.
##     Model knows one part of that: how high hand may climb own back (`limits.climb`).
##   Danger build, since every route is walked.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, os, sequtils, strformat, unittest]

import ../couple/[ask, clear, figure, rise, settle, social, states, trace]
import ../couple/dance as playing
import ./naming


const
  RISES_COUNT = 186  ## Count changes of height out of states, one connection at time.
  FOUND_COUNT = 142  ## Count those that route was found for.
  UNASKED_COUNT = 4  ## Count those whose two states stand at no facing alike.
  LOCKS_COUNT = 38  ## Count those of connection with arm in lock.
  WRAPS_COUNT = 22  ## Count those over heads of connection with one arm in wrap.
  LOWERED_COUNT = 17  ## Count ends of routes with hands over heads, where map holds them lower.
  LAYS_LEAST = 60  ## Expect so many ways of standing tried where no route was found.
  GROWN_LEAST = 12_000  ## Expect so many poses grown there too.
  LAYS_FACING = 8  ## Look again so many ways at each facing where rise was not asked.
  SAME_MOST = 1e-6  ## Take two poses as one where no point stands further apart, in metres.
    ##   End that band holds still creeps by some 1e-8, since it is held by weight and not left out.
  STRIDE_MOST = 0.10  ## Let no point go further than this from one moment to next, in metres.
  DANCED_FLOOR = 25  ## Set floor of changes of height that two dances hold: 27 when set.
  HEIGHTS: array[Level, Slice[float]] = [0.87..1.33, 1.35..1.55, 1.72..2.05]
    ## Expect joined hands so high at each level: about torso, about neck, and over head.
  COUPLE = currentSourcePath.parentDir / ".." / "couple"  ## Locate folder of file and report.


proc walked(rises: seq[Rise]): seq[Route] =
  ## Walk each route from its start, and leave route empty where file has none.
  var desk: Desk
  for rise in rises:
    result.add (
      if rise.start.isNone: Route()
      else: desk.walk(rise.first, rise.last, rise.off, rise.start.get))


let  #  Walk each route once, since two laws read them.
  RISES = readRises(readFile(COUPLE / "rises.json"))  ## Keep every rise as file has it.
  ROUTES = RISES.walked  ## Keep route of each, moment by moment.


suite "Internal: Changes of height":
  test "each connection of each state is asked for height above its own, once":
    check RISES.len == RISES_COUNT
    for state in states.states():
      for link in Side:
        # Connection may stand under its twin, where state is its own twin.
        let ends = state.raised(link).mapIt(it.canonical.name).sorted
        checkpoint &"{state.name}, `{link}`"
        check (ends.len > 0) == (state.hold[link].isSome and state.level[link] != Level.Above)
        if ends.len == 0: continue
        check RISES.countIt(it.first == state and
          state.raised(it.link).mapIt(it.canonical.name).sorted == ends) == 1
    for rise in RISES:
      check rise.last.hold == rise.first.hold
      check rise.last.is_away == rise.first.is_away  # Dancers stand still.
      check rise.last.level[rise.link] > rise.first.level[rise.link]

      # Two connections above are chain, and each winding that its facing allows is asked.
      let lasts = rise.first.raised(rise.link)
      if not (rise.last.isAbove and rise.last.hold.isTwo): check lasts.len == 1
      else: check lasts.mapIt(it.crossed) in [@[-2, 0, 2], @[-3, -1, 1, 3]]


  test "arm in low lock never comes up over heads, as low lock is entered from low alone":
    var count = 0
    for rise in RISES:
      if not rise.isLocked: continue
      inc count
      checkpoint rise.first.name
      check rise.last.level[rise.link] == Level.Above
      check rise.start.isNone  # Rule 8, rule 37, and note of workbook on `lock`.
    check count == LOCKS_COUNT


  test "above leads to high wrap of either dancer":
    var count = 0
    for rise in RISES:
      if rise.last.level[rise.link] != Level.Above or rise.isLocked: continue
      if rise.countWound != 1: continue
      inc count
      checkpoint rise.first.name
      check rise.start.isSome  # Rule 8, and rule 37.
    check count == WRAPS_COUNT


  test "each route that file keeps is walked again, and nothing meets or strains on way":
    var count = 0
    for (rise, route) in zip(RISES, ROUTES):
      if rise.start.isNone: continue
      inc count
      checkpoint &"{rise.first.name}, `{rise.link}` up"
      check route.is_whole
      check route.poses.len == MOMENTS_RISE + 1
      check route.poses[0][rise.link.grip+2] in HEIGHTS[rise.first.level[rise.link]]
      check route.poses[^1][rise.link.grip+2] in HEIGHTS[rise.last.level[rise.link]]
      var
        figure = initFigure(rise.first.hold)
        places: Places
      for k, pose in route.poses:
        figure.place(route.guides[k].turned, pose)
        for arm in Arm:
          if rise.first.hold.link(arm).isNone: continue
          for room in figure.roomJoints(pose, arm): check room > 0.0
        if k > 0:
          check clearance(figure, places, figure.places).is_clear
          check stride(route.poses[k-1], pose) < STRIDE_MOST
        places = figure.places
    check count == FOUND_COUNT


  test "hands that are over heads at end of route come down to where map holds them there":
    var
      desk: Desk
      count = 0
    for (rise, route) in zip(RISES, ROUTES):
      if rise.start.isNone: continue
      for (state, pose) in [(rise.first, route.poses[0]), (rise.last, route.poses[^1])]:
        let (over, held) = (state.guideOver(rise.off), state.toAsk.guide)
        if Side.allIt(state.hold[it].isNone or held.floor[it] == over.floor[it]): continue
        inc count
        checkpoint &"{rise.first.name}, `{rise.link}` up, at {state.name}"
        let lowered = desk.lowered(state, rise.off, pose)
        check lowered.is_whole
        check stride(lowered.poses[0], pose) < SAME_MOST  # Way down sets off where route ends.
    check count == LOWERED_COUNT


  test "rise that file has no route for finds none from next way of standing either":
    var
      desk: Desk
      (count, count_unasked) = (0, 0)
    for rise in RISES:
      if rise.start.isSome: continue
      inc count
      checkpoint &"{rise.first.name}, `{rise.link}` up"
      if rise.lays == 0:
        inc count_unasked
        for last in rise.first.raised(rise.link):
          check desk.facing(rise.first, last, LAYS_FACING).isNone
        continue
      check rise.lays >= LAYS_LEAST
      check rise.grown >= GROWN_LEAST
      check desk.rise(rise.first, rise.link, rise.off, rise.lays..rise.lays).start.isNone
    check count == RISES_COUNT - FOUND_COUNT
    check count_unasked == UNASKED_COUNT


  test "each change of height in two social dances is one that model finds route for":
    var count = 0
    for social in Social:
      let dance = social.initScore.play
      var last = none(State)
      for i, pose in dance.poses:
        var figure = dance.placed(i)
        let state = if figure.hold == default(Hold): none(State) else: figure.named(pose)
        defer: last = state
        if last.isNone or state.isNone or last.get.hold != state.get.hold: continue
        if last.get.is_away != state.get.is_away: continue
        let links = Side.toSeq.filterIt(last.get.level[it] != state.get.level[it])
        if links.len != 1: continue
        let (low, high) =
          if last.get.level[links[0]] < state.get.level[links[0]]: (last.get, state.get)
          else: (state.get, last.get)
        if low.canonical notin states.states() or high.canonical notin states.states(): continue
        checkpoint &"{social} at moment `{i}`: {low.name} to {high.name}"
        inc count
        check RISES.anyIt(it.start.isSome and it.first == low.canonical and
          it.last.canonical == high.canonical)
    checkpoint &"`{count}` changes"
    check count > DANCED_FLOOR


  test "report is what file gives, to last word":
    check readFile(COUPLE / "rises.md") == RISES.report
