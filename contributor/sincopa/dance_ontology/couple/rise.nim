## Raise one connection from one height to next, by route that nothing blocks.
##
##   Turn changes facing of couple at one height (`turn`), and rise changes height at one facing.
##     Couple stand still in it, so each arm keeps its way round its own body, up to over heads.
##   Rise goes from pose of one state to pose of other (`states.raised`), and route goes both ways.
##     So it is asked from below and from above: lowering is same route.
##   State that stands nowhere at exact half turn is asked at nearest facing where both ends stand.
##   Hands go over heads at whatever facing: Face-to-face they come down between couple again after.
##     State held above has them down there, so its own heights would let hands stay where they are.
##     So way down from over heads to there is route of its own (`lowered`).
##   Route is found as turn that winds round body is: pose is carried on moment by moment, then
##       whole band is relaxed at once, and proved clear between each two moments.
##     Carried pose goes up on side where it starts, so where that fails, trees are grown (`grow`).
##       What they find is kept as few poses that route runs through, and strung again alike.
##   Search is long, so it runs as instrument (`tools/rises.nim`), and `rises.json` keeps start of
##       each route.  Law walks each route again from there (`tests/test_rises.nim`).
##     Cost: file is kept in tree, and has to be made again where change of model breaks route.
##   Route that is not found may still exist, and file says how much was tried.

{.experimental: "strictFuncs".}

import std/[algorithm, json, math, options, sequtils, strformat, strutils]

import ./[ask, band, figure, settle, states]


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

  Route* = object  ## Define route of rise, as far as it is proved.
    is_whole*: bool  ## Say whether it goes all way, with each end in its state.
    guides*: seq[Guide]
    poses*: seq[Pose]

const  #  Lay out moments of rise, and firmness of band.
  MOMENTS_RISE* = 48  ## Take so many moments: heights asked for go up 1.8 cm in each at most.
  KEEPING* = 0.3  ## Keep each moment near last by this weight as pose is carried on.
  STEPS_CARRY* = 24
  PULLS = [(pull: 8.0, steps: 12), (pull: 5.0, steps: 14), (pull: 3.0, steps: 8)]
    ## Relax band so firm first, so that moments agree on side, and then let it ease.
  STEPS_GUARDED = 14  ## Relax band so long with each stretch that is clear kept so.
  STEPS_STRUNG = 40  ## Relax strung band so long then: it is laid on no pose that was settled.
  BROKEN_MOST = 1.0  ## Let no limit miss by more than it may give.
  LAYS_RISE* = 60  ## Lay each of two states out so many more ways in each run of instrument.
  LAYS_SEEN = 120  ## Look for pose of state in so many ways, before it is said to stand nowhere.


func turnedOff(state: State, off: Off): Ask =
  ## Ask for state with each dancer so many steps off half turn.
  result = state.toAsk
  for who in Dancer: result.turned[who] += STEP_OFF * float(off[who])


func guideOver*(state: State, off: Off): Guide =
  ## Get guide of state, with each connection held above over heads whatever facing.
  result = state.turnedOff(off).guide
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


func proved(band: Band; first, last: State; guide_first, guide_last: Guide): Route =
  ## Keep moments of band up to first that breaks limit, or that something blocks.
  for k in 0..band.poses.high:
    if band.broken(k).amount > BROKEN_MOST or (k > 0 and not band.isClear(k)): break
    result.guides.add band.guides[k]
    result.poses.add band.poses[k]
  if result.poses.len < band.poses.len: return
  result.is_whole = true
  var figure = initFigure(first.hold)
  for (pose, state, guide) in [
    (band.poses[0], first, guide_first), (band.poses[^1], last, guide_last)
  ]:
    figure.place(guide.turned, pose)
    if not figure.isIn(pose, state, guide): result.is_whole = false


proc carried(
  desk: var Desk;
  first, last: State;
  guide_first, guide_last: Guide;
  start: Pose;
  is_free: bool;
  is_kept = false;
): Route =
  ## Carry pose of first state to heights of last one, and prove how far it goes.
  ##   Start is settled at heights of first state, unless it is pose to keep as it stands.
  var
    figure = initFigure(first.hold)
    band = initBand(Contact(hold: first.hold))
    pose = start
  if not is_kept: pose = desk.settle(figure, guide_first, start, start, KEEPING, STEPS_CARRY).pose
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
  band.proved(first, last, guide_first, guide_last)


proc relaxHeld*(band: var Band): bool =
  ## Relax band whose both ends stay, and say whether it is clear and keeps every limit throughout.
  (band.is_free_first, band.is_free_last, band.is_split) = (false, false, true)
  for (pull, steps) in PULLS:
    band.pull = pull
    discard band.relax(steps)
  band.is_guarded = true
  discard band.relax(STEPS_STRUNG)
  for k in 0..band.poses.high:
    if band.broken(k).amount > BROKEN_MOST or (k > 0 and not band.isClear(k)): return false
  true


proc strung*(first, last: State; off: Off; strand: seq[Pose]): Route =
  ## Lay route through few poses, first and last of which stay, and prove how far it goes.
  let (guide_first, guide_last) = (first.guideOver(off), last.guideOver(off))
  var band = initBand(Contact(hold: first.hold))
  for pose in strand: band.lay(guide_first, pose)
  band.refine((0..MOMENTS_RISE).mapIt(
    between(guide_first, guide_last, float(it) / MOMENTS_RISE)))
  discard band.relaxHeld  # What holds is read below, up to first moment that does not.
  band.proved(first, last, guide_first, guide_last)


proc stood*(desk: var Desk; figure: var Figure; state: State; off: Off; lay: int): Option[Stand] =
  ## Stand couple in state from one way of laying it out, so far off half turn.
  desk.tried(figure, state, state.turnedOff(off).guide, state.laid(lay))


proc stoodOver*(
  desk: var Desk; figure: var Figure; state: State; off: Off; lay: int
): Option[Pose] =
  ## Stand couple so with each connection above over heads, and leave figure placed there.
  let
    stand = desk.stood(figure, state, off, lay)
    guide = state.guideOver(off)
  if stand.isNone: return
  let settled = desk.settle(figure, guide, stand.get.pose, stand.get.pose, KEEPING, STEPS_CARRY)
  figure.place(guide.turned, settled.pose)
  if settled.is_standing and figure.isIn(settled.pose, state, guide): result = some(settled.pose)


proc walk*(desk: var Desk; first, last: State; off: Off; start: Start): Route =
  ## Walk rise between two states from one start, lowest moment first.
  ##   Empty where state does not stand as laid out so.
  if start.strand.len > 0: return strung(first, last, off, start.strand)
  let (source, target) = if start.is_down: (last, first) else: (first, last)
  var figure = initFigure(source.hold)
  let stand = desk.stood(figure, source, off, start.lay)
  if stand.isNone: return
  result = desk.carried(
    source, target, source.guideOver(off), target.guideOver(off), stand.get.pose, start.is_free)
  if not start.is_down: return
  result.guides.reverse
  result.poses.reverse


proc lowered*(desk: var Desk; state: State; off: Off; pose: Pose): Route =
  ## Bring hands down from over heads to where state itself holds them.
  let (over, held) = (state.guideOver(off), state.turnedOff(off).guide)
  desk.carried(state, state, over, held, pose, is_free = false, is_kept = true)


proc raised*(desk: var Desk; first, last: State; pose: Pose): Route =
  ## Raise hands from pose of first state, as it stands there, up to over heads for last one.
  let off = default(Off)
  desk.carried(
    first, last, first.toAsk.guide, last.guideOver(off), pose, is_free = false, is_kept = true)


proc facing*(desk: var Desk; first, last: State; lays = LAYS_SEEN): Option[Off] =
  ## Find facing nearest half turn at which both states stand; none where no such facing is near.
  ##   Connection above is asked for over heads, since rise ends there.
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
            if desk.stoodOver(figure, state, off, lay).isNone: continue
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
the heads where the higher state is held above. Face-to-face, the map holds those hands between the
couple, and a route of its own brings them down there. Two connections above are a chain, and one
winding of it is enough for a route.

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
These were not asked. Their two states stand at no facing alike, up to 30 degrees off the half turn,
with each connection above over the heads.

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
  result.add "\n" & UNASKED
  for rise in rises:
    if not rise.isAsked: result.add rise.toItem & "\n"
