discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold each change of height of couple to rules, to workbook of Architect and to two real dances.
##
##   Search is long, so it is kept in `couple/rises.json` with start of each route it found.
##     Each route is walked again here from there, and read off its poses alone: its ends, its
##         joints, and what it passes. So none stands on file alone.
##     Rise with no route is asked once more alone, since file says in how many ways it failed.
##   Rules and workbook say which heights lead to lock and to wrap, and model was never told.
##   Danger build, since every route is walked.

{.experimental: "strictFuncs".}

import std/[math, options, os, sequtils, strformat, strutils, unittest]

import ../couple/[ask, clear, figure, limits, rise, settle, social, states]
import ../couple/dance as playing
import ../simulation/vector
import ./naming


const
  RISES_COUNT = 204  ## Count changes of height out of states, one connection at time.
  LOCKS_COUNT = 40  ## Count those of connection with arm in lock.
  WRAPS_COUNT = 24  ## Count those over heads of connection with one arm in wrap.
  LAYS_LEAST = 60  ## Expect so many ways of standing tried where no route was found.
  DANCED_FLOOR = 25  ## Set floor of changes of height that two dances hold: 27 when set.
  HEIGHTS: array[Level, Slice[float]] = [0.87..1.33, 1.35..1.55, 1.72..2.05]
    ## Expect joined hands so high at each level: about torso, about neck, and over head.
  COUPLE = currentSourcePath.parentDir / ".." / "couple"  ## Locate folder of file and report.

let RISES = readRises(readFile(COUPLE / "rises.json"))  ## Keep every rise as file has it.


func arms(rise: Rise): array[2, Arm] =
  ## Get two arms on connection that rises.
  [arm(Dancer.Lead, rise.link), arm(Dancer.Follow, rise.first.hold[rise.link].get)]


func isLocked(rise: Rise): bool = rise.arms.anyIt(rise.first.lie(it) == Lie.Lock)
  ## Say whether either is in lock before it rises.


func countWound(rise: Rise): int = rise.arms.countIt(rise.first.is_wound[it])
  ## Count which of them are wound before it rises.



suite "Internal: Changes of height":
  test "each connection of each state is asked for height above its own, once":
    check RISES.len == RISES_COUNT
    for state in states.states():
      for link in Side:
        let is_asked = state.hold[link].isSome and state.level[link] != Level.Above
        checkpoint &"{state.name}, `{link}`"
        check RISES.countIt(it.first == state and it.link == link) == ord(is_asked)
    for rise in RISES:
      check rise.last.hold == rise.first.hold
      check rise.last.is_away == rise.first.is_away  # Dancers stand still.
      check rise.last.level[rise.link] > rise.first.level[rise.link]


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
    var
      desk: Desk
      count = 0
    for rise in RISES:
      if rise.start.isNone: continue
      inc count
      checkpoint &"{rise.first.name}, `{rise.link}` up"
      let route = desk.walk(rise.first, rise.last, rise.start.get)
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
        if k > 0: check clearance(figure, places, figure.places).is_clear
        places = figure.places
    check count == RISES.countIt(it.start.isSome)
    check count > 0


  test "rise that file has no route for finds none from next way of standing either":
    var
      desk: Desk
      count = 0
    for rise in RISES:
      if rise.start.isSome: continue
      inc count
      checkpoint &"{rise.first.name}, `{rise.link}` up"
      check rise.lays >= LAYS_LEAST
      check desk.rise(rise.first, rise.link, rise.lays..rise.lays).start.isNone
    check count == RISES.countIt(it.start.isNone)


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
