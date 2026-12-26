## Raise one connection from one height to next, by route that nothing blocks.
##
##   Turn changes facing of couple at one height (`turn`), and rise changes height at one facing.
##     Couple stand still in it, so each arm keeps its way round its own body, up to over heads.
##   Rise goes from pose of one state to pose of other (`states.raised`), and route goes both ways.
##     So it is asked from below and from above: lowering is same route.
##   Hands go over heads at whatever facing: Face-to-face they come down between couple again after.
##     State held above has them down there, so its own heights would let hands stay where they are.
##   Route is found as turn that winds round body is: pose is carried on moment by moment, then
##       whole band is relaxed at once, and proved clear between each two moments.
##   Search is long, since start decides much: six poses of each state missed seven of 139 routes.
##     So it runs as instrument (`tools/rises.nim`), and `rises.json` keeps start of each route.
##       Law walks each route again from there, in share of time (`tests/test_rises.nim`).
##     Cost: file is kept in tree, and has to be made again where change of model breaks route.
##   Route that is not found may still exist, and file says how many ways of standing gave none.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, sequtils, strformat, strutils]

import ./[ask, band, figure, settle, states]


type
  Start* = object  ## Define where walk of rise sets off, so that it is walked again alike.
    lay*: int  ## Say which way of laying state out gives its pose (`states.laid`).
    is_down*: bool  ## Say whether it sets off from state above.
    is_free*: bool  ## Say whether band may move start too, which can take it out of its state.

  Rise* = object  ## Define change of height of one connection, and start of route that was found.
    first*, last*: State  ## Hold state below, and one above that it leads to, or was asked to.
    link*: Side
    start*: Option[Start]  ## Hold start of route that goes all way; none where none was found.
    lays*: int  ## Count ways of laying both states out that were tried, and gave no route.

  Route* = object  ## Define route of rise, as far as it is proved.
    is_whole*: bool  ## Say whether it goes all way, with each end in its state.
    guides*: seq[Guide]
    poses*: seq[Pose]

const  #  Lay out moments of rise, and firmness of band.
  MOMENTS_RISE* = 48  ## Take so many moments: heights asked for go up 1.8 cm in each at most.
  KEEPING = 0.3  ## Keep each moment near last by this weight as pose is carried on.
  STEPS_CARRY = 24
  PULLS = [(pull: 8.0, steps: 12), (pull: 5.0, steps: 14), (pull: 3.0, steps: 8)]
    ## Relax band so firm first, so that moments agree on side, and then let it ease.
  STEPS_GUARDED = 14  ## Relax band so long with each stretch that is clear kept so.
  BROKEN_MOST = 1.0  ## Let no limit miss by more than it may give.
  LAYS_RISE* = 60  ## Lay each of two states out so many more ways in each run of instrument.


func guideOver(state: State): Guide =
  ## Get guide of state, with each connection held above over heads whatever facing.
  result = state.toAsk.guide
  for link in Side:
    if state.hold[link].isNone or state.level[link] != Level.Above: continue
    (result.floor[link], result.ceiling[link]) = (FLOOR[Level.Above], CEILING[Level.Above])
    result.seat[link].z = SEAT_ABOVE
  result.is_led = false


func between(first, last: Guide, share: float): Guide =
  ## Go part way from one guide to other, by height that each connection keeps to.
  func mix(a, z: float): float = a * (1.0 - share) + z * share
    ## Go part way from one number to other.
  result = first
  for link in Side:
    result.floor[link] = mix(first.floor[link], last.floor[link])
    result.ceiling[link] = mix(first.ceiling[link], last.ceiling[link])
    result.pull[link] = mix(first.pull[link], last.pull[link])
    result.pull_up[link] = mix(first.pull_up[link], last.pull_up[link])
    if last.pull[link] > 0.0: result.seat[link] = last.seat[link]


proc walked(desk: var Desk; first, last: State; start: Pose; is_free: bool): Route =
  ## Carry pose of first state to heights of last one, and prove how far it goes.
  let (guide_first, guide_last) = (first.guideOver, last.guideOver)
  var
    figure = initFigure(first.hold)
    band = initBand(Contact(hold: first.hold))
    pose = desk.settle(figure, guide_first, start, start, KEEPING, STEPS_CARRY).pose
  band.lay(guide_first, pose)
  band.is_free_first = is_free
  for k in 1..MOMENTS_RISE:
    let guide = between(guide_first, guide_last, float(k) / MOMENTS_RISE)
    pose = desk.settle(figure, guide, pose, pose, KEEPING, STEPS_CARRY).pose
    band.lay(guide, pose)
  for (pull, steps) in PULLS:
    band.pull = pull
    discard band.relax(steps)
  band.is_guarded = true
  discard band.relax(STEPS_GUARDED)

  # Keep moments up to first that breaks limit, or that something blocks.
  for k in 0..band.poses.high:
    if band.broken(k).amount > BROKEN_MOST or (k > 0 and not band.isClear(k)): break
    result.guides.add band.guides[k]
    result.poses.add band.poses[k]
  if result.poses.len < band.poses.len: return
  result.is_whole = true
  for (pose, state, guide) in [
    (band.poses[0], first, guide_first), (band.poses[^1], last, guide_last)
  ]:
    figure.place(guide.turned, pose)
    if not figure.isIn(pose, state, guide): result.is_whole = false


proc walk*(desk: var Desk; first, last: State; start: Start): Route =
  ## Walk rise between two states from one start, lowest moment first.
  ##   Empty where state does not stand as laid out so.
  let (source, target) = if start.is_down: (last, first) else: (first, last)
  var figure = initFigure(source.hold)
  let stand = desk.tried(figure, source, source.toAsk.guide, source.laid(start.lay))
  if stand.isNone: return
  result = desk.walked(source, target, stand.get.pose, start.is_free)
  if not start.is_down: return
  result.guides.reverse
  result.poses.reverse


proc rise*(desk: var Desk; first: State; link: Side; lays: Slice[int]): Rise =
  ## Look for route that raises connection out of state, from each way of laying both ends out.
  ##   Each start is tried with band free to move it and with it held, since each finds some that
  ##       other misses.
  let lasts = first.raised(link)
  result = Rise(first: first, last: lasts[0], link: link, lays: lays.a)
  for lay in lays:
    for last in lasts:
      for is_down in [false, true]:
        for is_free in [true, false]:
          let start = Start(lay: lay, is_down: is_down, is_free: is_free)
          if desk.walk(first, last, start).is_whole:
            result.last = last
            result.start = some(start)
            return
    inc result.lays


iterator asked*(): tuple[first: State, link: Side] =
  ## Yield each state with each connection of it that can go higher.
  for first in states.states():
    for link in Side:
      if first.raised(link).len > 0: yield (first, link)



#[ File ]#

func toJson*(rises: seq[Rise]): string =
  ## Write rises so that each is walked again alike, in order that they are asked.
  ##   Chain that route leads to is told by its winding, which alone its state below does not say.
  ##   Each takes two lines, and floats are none, so file reads back to same bytes.
  var rows: seq[string]
  for rise in rises:
    var row = &"  {{\"state\": \"{rise.first.name}\", \"raised\": " &
      &"\"{rise.first.nameLink(rise.link)}\",\n   \"lays\": {rise.lays}"
    if rise.start.isSome:
      let start = rise.start.get
      row.add &", \"wound\": {rise.last.crossed}, \"lay\": {start.lay}, " &
        &"\"is_down\": {start.is_down}, \"is_free\": {start.is_free}"
    rows.add row & "}"
  "[\n" & rows.join(",\n") & "\n]\n"


proc readRises*(text: string): seq[Rise] =
  ## Read rises that file keeps, and check that each is one that is asked.
  let rows = text.parseJson.getElems
  for (first, link) in asked():
    doAssert result.len < rows.len, &"File keeps each rise; got `{rows.len}`."
    let row = rows[result.len]
    doAssert row["state"].getStr == first.name and row["raised"].getStr == first.nameLink(link),
      &"File keeps rises in order; got `{row}` for `{first.name}`."
    var rise = Rise(
      first: first, last: first.raised(link)[0], link: link, lays: row["lays"].getInt)
    if row.hasKey("lay"):
      let lasts = first.raised(link).filterIt(it.crossed == row["wound"].getInt)
      doAssert lasts.len == 1, &"Rise leads where connection goes; got `{row}`."
      rise.last = lasts[0]
      rise.start = some(Start(
        lay: row["lay"].getInt, is_down: row["is_down"].getBool, is_free: row["is_free"].getBool))
    result.add rise
  doAssert result.len == rows.len, &"File keeps no other rise; got `{rows.len}`."



#[ Report ]#

const
  INTRO = """
# How a couple changes height

Generated by `nim r tools/build.nim rises` from `couple/rise.nim`. Do not edit it by hand.

Each state of [the map](states.md) is asked to raise one connection by one height, while both
dancers stand still. A lock has no state held high, so it is asked straight over the heads. A route
goes both ways, so a connection that rises by it also comes down by it.

A route that is found is proved clear, with every joint inside its end. Where none was found, the
number says in how many ways both states were laid out. Such a search can still miss a route.

| From | To | Arms on that connection | Asked | Route found | None found |
| --- | --- | --- | --- | --- | --- |
"""  ## Open report: what is asked, and what answer means.
  WORDS_WOUND = ["both open", "one in a wrap", "both in a wrap"]
    ## Say how many arms on connection are in wrap.


func isLocked(rise: Rise): bool =
  ## Say whether arm on connection that rises is in lock.
  [arm(Dancer.Lead, rise.link), arm(Dancer.Follow, rise.first.hold[rise.link].get)]
    .anyIt(rise.first.lie(it) == Lie.Lock)


func sayArms(rise: Rise): string =
  ## Say how arms on connection that rises lie, before it does.
  if rise.isLocked: return "one or both in a lock"
  var count = 0
  for arm in [arm(Dancer.Lead, rise.link), arm(Dancer.Follow, rise.first.hold[rise.link].get)]:
    count += ord(rise.first.is_wound[arm])
  WORDS_WOUND[count]


func report*(rises: seq[Rise]): string =
  ## Write which changes of height were found, as page that people read.
  func toRow(rise: Rise): string =
    ## Write first three cells that rise is counted under.
    let (low, high) = (rise.first.level[rise.link], rise.last.level[rise.link])
    toLowerAscii(&"| {low} | {high} | ") & rise.sayArms & " |"
  result = INTRO
  for row in rises.mapIt(it.toRow).deduplicate:
    let asked = rises.filterIt(it.toRow == row)
    result.add &"{row} {asked.len} | {asked.countIt(it.start.isSome)} | " &
      &"{asked.countIt(it.start.isNone)} |\n"
  result.add &"\nThat is {rises.len} changes of height. No route was found for these:\n\n"
  for rise in rises:
    if rise.start.isNone:
      result.add &"- {rise.first.name}: {rise.first.nameLink(rise.link)} up, {rise.lays}\n"
