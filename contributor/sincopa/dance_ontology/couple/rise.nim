## Raise one connection from one height to next, by route that nothing blocks.
##
##   Turn changes facing of couple at one height (`turn`), and rise changes height at one facing.
##     Couple stand still in it, so each arm keeps its way round its own body, up to over heads.
##   Rise goes from pose of one state to pose of other (`states.raised`), and route goes both ways.
##     So it is asked from below and from above: lowering is same route.
##   State that stands nowhere at exact half turn is asked at nearest facing where both ends stand.
##   Route is found as turn that winds round body is: pose is carried on moment by moment, then
##       whole band is relaxed at once, and proved clear between each two moments (`lift`).
##     Carried pose goes up on side where it starts, so where that fails, trees are grown (`grow`).
##       What they find is kept as few poses that route runs through, and strung again alike.
##   Search is long, so it runs as instrument (`tools/rises.nim`), and `rises.json` keeps start of
##       each route.  Law walks each route again from there (`tests/test_rises.nim`).
##     Cost: file is kept in tree, and has to be made again where change of model breaks route.
##   Route that is not found may still exist, and file says how much was tried.

{.experimental: "strictFuncs".}

import std/[algorithm, json, math, options, sequtils, strformat, strutils]

import ./[ask, band, figure, lift, settle, states, turn]


type
  Off* = array[Dancer, int]  ## Define how many steps each dancer stands off half turn (`STEP_OFF`).

  Start* = object  ## Define where walk of rise sets off, so that it is walked again alike.
    lay*: int  ## Say which way of laying state out gives its pose (`states.laid`).
    is_down*: bool  ## Say whether it sets off from state above.
    is_free*: bool  ## Say whether band may move start too, which can take it out of its state.
    strand*: seq[Pose]
      ## Hold poses that route runs through from below, where trees found it: no lay counts then.

  Rise* = object  ## Define change of height of one connection, and start of route that was found.
    first*, last*: State  ## Hold state below, and one above that it leads to, or was asked to.
    link*: Side
    off*: Off  ## Hold how far off half turn both ends stand; nought where they stand at it.
    start*: Option[Start]  ## Hold start of route that goes all way; none where none was found.
    lays*: int  ## Count ways of laying both states out that were tried, and gave no route.
    grown*: int  ## Count poses that trees grew from both states, and gave no route.

const  #  Bound search.
  LAYS_RISE* = 60  ## Lay each of two states out so many more ways in each run of instrument.
  LAYS_SEEN = 120  ## Look for pose of state in so many ways, before it is said to stand nowhere.


func turnedOff(state: State, off: Off): Ask =
  ## Ask for state with each dancer so many steps off half turn.
  result = state.toAsk
  for who in Dancer: result.turned[who] += STEP_OFF * float(off[who])


func guideOff*(state: State, off: Off): Guide = state.turnedOff(off).guide
  ## Get guide of state with each dancer so many steps off half turn.


func keepEnds(route: var Route; first, last: State) =
  ## Take route as whole only where it starts in one state and ends in other.
  if not route.is_whole: return
  var figure = initFigure(first.hold)
  for (k, state) in [(0, first), (route.poses.high, last)]:
    figure.place(route.guides[k].turned, route.poses[k])
    if not figure.isIn(route.poses[k], state): route.is_whole = false


proc strung*(first, last: State; off: Off; strand: seq[Pose]): Route =
  ## Lay route through few poses, first and last of which stay, and prove how far it goes.
  let (guide_first, guide_last) = (first.guideOff(off), last.guideOff(off))
  var band = initBand(Contact(hold: first.hold))
  for pose in strand: band.lay(guide_first, pose)
  band.refine((0..MOMENTS_LIFT).mapIt(
    between(guide_first, guide_last, float(it) / MOMENTS_LIFT)))
  band.relaxHeld
  result = band.proved
  result.keepEnds(first, last)


proc stood*(desk: var Desk; figure: var Figure; state: State; off: Off; lay: int): Option[Stand] =
  ## Stand couple in state from one way of laying it out, so far off half turn.
  ##   Figure is left placed there.
  desk.tried(figure, state, state.guideOff(off), state.laid(lay))


proc walk*(desk: var Desk; first, last: State; off: Off; start: Start): Route =
  ## Walk rise between two states from one start, lowest moment first.
  ##   Empty where state does not stand as laid out so.
  if start.strand.len > 0: return strung(first, last, off, start.strand)
  let (source, target) = if start.is_down: (last, first) else: (first, last)
  var figure = initFigure(source.hold)
  let stand = desk.stood(figure, source, off, start.lay)
  if stand.isNone: return
  let (guide, aim) = (source.guideOff(off), target.guideOff(off))
  result = desk.lifted(source.hold, guide, aim, stand.get.pose, start.is_free)
  result.keepEnds(source, target)
  if not start.is_down: return
  result.guides.reverse
  result.poses.reverse


proc raised*(desk: var Desk; first, last: State; pose: Pose): Route =
  ## Raise hands from pose of first state, as it stands there, to height of last one.
  result = desk.lifted(first.hold, first.toAsk.guide, last.toAsk.guide, pose)
  result.keepEnds(first, last)


proc facing*(desk: var Desk; first, last: State; lays = LAYS_SEEN): Option[Off] =
  ## Find facing nearest half turn at which both states stand; none where no such facing is near.
  var figure = initFigure(first.hold)
  for ring in 0..STEPS_OFF:
    for lead in -ring..ring:
      for follow in -ring..ring:
        if max(abs(lead), abs(follow)) != ring: continue
        let off: Off = [Dancer.Lead: lead, Dancer.Follow: follow]
        var is_standing = true
        for state in [first, last]:
          if not is_standing: break
          is_standing = false
          for lay in 0..<lays:
            if desk.stood(figure, state, off, lay).isNone: continue
            is_standing = true
            break
        if is_standing: return some(off)


proc rise*(desk: var Desk; first: State; link: Side; off: Off; lays: Slice[int]): Rise =
  ## Look for route that raises connection out of state, from each way of laying both ends out.
  ##   Each start is tried with band free to move it and with it held, since each finds some that
  ##       other misses.
  ##   Two connections above are chain, and first winding of it that route is found to is kept.
  let lasts = first.raised(link)
  result = Rise(first: first, last: lasts[0], link: link, off: off, lays: lays.a)
  for lay in lays:
    for last in lasts:
      for is_down in [false, true]:
        for is_free in [true, false]:
          let start = Start(lay: lay, is_down: is_down, is_free: is_free)
          if desk.walk(first, last, off, start).is_whole:
            result.last = last
            result.start = some(start)
            return
    inc result.lays


iterator asked*(): tuple[first: State, link: Side] =
  ## Yield each state with each connection of it that can go higher.
  ##   State that is its own mirror twin, or its own exchange, asks same of both: first is yielded.
  for first in states.states():
    var lasts: seq[seq[State]]
    for link in Side:
      let ends = first.raised(link).mapIt(it.canonical)
      if ends.len == 0 or ends.sortedByIt(it.name) in lasts: continue
      lasts.add ends.sortedByIt(it.name)
      yield (first, link)



#[ File ]#

const NUMBERS_ROW = 10  ## Write so many numbers of pose to line.


func toRows(pose: Pose): string =
  ## Write one pose of strand, so many numbers to line.
  var rows: seq[string]
  for at in countup(0, SIZE - 1, NUMBERS_ROW):
    let numbers = (at..min(SIZE, at + NUMBERS_ROW) - 1).mapIt(formatFloat(pose[it], ffDecimal, 4))
    rows.add numbers.join(", ")
  "    [" & rows.join(",\n     ") & "]"


func toJson*(rises: seq[Rise]): string =
  ## Write rises so that each is walked again alike, in order that they are asked.
  ##   Chain that route leads to is told by its winding, which alone its state below does not say.
  ##   Poses of strand are written to tenth of millimetre, one to line.
  var rows: seq[string]
  for rise in rises:
    var row = &"  {{\"state\": \"{rise.first.name}\", \"raised\": " &
      &"\"{rise.first.nameLink(rise.link)}\",\n   \"off\": [{rise.off[Dancer.Lead]}, " &
      &"{rise.off[Dancer.Follow]}], \"lays\": {rise.lays}, \"grown\": {rise.grown}"
    if rise.start.isSome:
      let start = rise.start.get
      row.add &",\n   \"wound\": {rise.last.crossed}"
      if start.strand.len == 0:
        row.add &", \"lay\": {start.lay}, \"is_down\": {start.is_down}, " &
          &"\"is_free\": {start.is_free}"
      else:
        row.add ", \"strand\": [\n" & start.strand.mapIt(it.toRows).join(",\n") & "]"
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
      first: first,
      last: first.raised(link)[0],
      link: link,
      off: [Dancer.Lead: row["off"][0].getInt, Dancer.Follow: row["off"][1].getInt],
      lays: row["lays"].getInt,
      grown: row["grown"].getInt,
    )
    if row.hasKey("wound"):
      let lasts = first.raised(link).filterIt(it.crossed == row["wound"].getInt)
      doAssert lasts.len == 1, &"Rise leads where connection goes; got `{row}`."
      rise.last = lasts[0]
      var start: Start
      if row.hasKey("lay"):
        start = Start(
          lay: row["lay"].getInt, is_down: row["is_down"].getBool, is_free: row["is_free"].getBool)
      else:
        for numbers in row["strand"]:
          doAssert numbers.len == SIZE, &"Pose has `{SIZE}` numbers; got `{numbers.len}`."
          var pose: Pose
          for q in 0..<SIZE: pose[q] = numbers[q].getFloat
          start.strand.add pose
      rise.start = some(start)
    result.add rise
  doAssert result.len == rows.len, &"File keeps no other rise; got `{rows.len}`."



#[ Report ]#

const
  INTRO = """
# How a couple changes height

Generated by `nim r tools/build.nim rises` from `couple/rise.nim`. Do not edit it by hand.

Each state of [the map](states.md) is asked to raise one connection by one height, while both
dancers stand still. A lock has no state held high, so it is asked straight over the heads. A route
goes both ways, so a connection that rises by it also comes down by it. Where two connections of a
state are twins, one of them is asked for both.

A route that is found is proved clear, with every joint inside its end. It ends with the hands over
the heads where the higher state is held above, at each facing. Two connections above are a chain,
and one winding of it is enough for a route.

Where none was found, a list below says how much was tried. Such a search can still miss a route.

| From | To | Arms on that connection | Asked | Route found | None found | Not asked |
| --- | --- | --- | --- | --- | --- | --- |
"""  ## Open report: what is asked, and what answer means.
  NONE = """
No route was found for these, with the ways that both states were laid out, and the poses that a
growing search reached from both. Where a state stands off the half turn alone, both dancers stand
there, and the line says how far off.

"""  ## Open list of rises with no route.
  UNASKED = """
These were not asked. Either their two states stand at no facing alike, up to 30 degrees off the
half turn, or the map refuses one of them.

"""  ## Open list of rises that no way was tried for.
  WORDS_WOUND = ["both open", "one in a wrap", "both in a wrap"]
    ## Say how many arms on connection are in wrap.


func arms*(rise: Rise): array[2, Arm] =
  ## Get two arms on connection that rises: of lead, then of follow.
  [arm(Dancer.Lead, rise.link), arm(Dancer.Follow, rise.first.hold[rise.link].get)]


func isLocked*(rise: Rise): bool = rise.arms.anyIt(rise.first.lie(it) == Lie.Lock)
  ## Say whether arm on connection that rises is in lock.


func countWound*(rise: Rise): int = rise.arms.countIt(rise.first.is_wound[it])
  ## Count arms on connection that rises that are wound before it does.


func isAsked*(rise: Rise): bool = rise.start.isSome or rise.lays > 0
  ## Say whether two states stand at one facing at least, so that rise could be asked.


func report*(rises: seq[Rise]): string =
  ## Write which changes of height were found, as page that people read.
  func toRow(rise: Rise): string =
    ## Write first three cells that rise is counted under.
    let
      (low, high) = (rise.first.level[rise.link], rise.last.level[rise.link])
      arms = if rise.isLocked: "one or both in a lock" else: WORDS_WOUND[rise.countWound]
    toLowerAscii(&"| {low} | {high} | ") & arms & " |"
  func toItem(rise: Rise): string = &"- {rise.first.name}: {rise.first.nameLink(rise.link)} up"
    ## Write rise as item of list, up to what was tried for it.
  func toOff(rise: Rise): string =
    ## Say how far off half turn each dancer stands, where one does.
    if rise.off == default(Off): return ""
    let
      (lead, follow) = (rise.off[Dancer.Lead], rise.off[Dancer.Follow])
      step = int(round(radToDeg(STEP_OFF)))
    &", lead {lead * step} and follow {follow * step} degrees off"
  result = INTRO
  for row in rises.mapIt(it.toRow).deduplicate:
    let asked = rises.filterIt(it.toRow == row)
    result.add &"{row} {asked.len} | {asked.countIt(it.start.isSome)} | " &
      &"{asked.countIt(it.start.isNone and it.isAsked)} | {asked.countIt(not it.isAsked)} |\n"
  result.add &"\nThat is {rises.len} changes of height, and a route for " &
    &"{rises.countIt(it.start.isSome)}.\n\n" & NONE
  for rise in rises:
    if rise.start.isSome or not rise.isAsked: continue
    result.add &"{rise.toItem},\n  {rise.lays} ways, {rise.grown} poses{rise.toOff}\n"
  if rises.allIt(it.isAsked): return
  result.add "\n" & UNASKED
  for rise in rises:
    if not rise.isAsked: result.add rise.toItem & "\n"
