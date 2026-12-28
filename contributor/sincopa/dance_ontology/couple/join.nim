## Find passages between stations: half turns of map, and changes of height, joined end to end.
##
##   Station is settled on where first passage into it arrives (`restings`).
##     It takes pose of map with most room there, where passage can end in that one.
##     Otherwise it takes pose near arrival, eased where that is possible.
##     Each later passage is laid again with both its ends at their stations.
##     Where it does not hold so, arms shift before it or after it, while neither dancer turns.
##       Follow may step nearer or further off as they do.
##   State with no station yet in reach sets off from easiest pose that map has of it.
##     States where hands are taken go first, so that most stations are reached from there.
##   Shift is straight line from pose to pose, relaxed.  Where that meets something, trees of poses
##       grow from both (`grow`).
##   Passage that cannot be joined is left out, and is no proof that couple cannot dance it.
##   Moment is left out of file only where way past it is still clear.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, random, sequtils]

import ./[ask, band, braid, clear, figure, grow, lift, map, passages, rise, settle, states, trace,
          turn, twin]


type Joining = object  ## Define search under way.
  map: Map
  passages: Passages
  is_set: seq[bool]  ## Say of each station whether its pose is settled on.
  queue: seq[int]  ## List stations whose half turns are still to be asked, in order.
  desk: Desk

const  #  Bound laying again, and trees.
  MOMENTS_SHIFT = 24  ## Take so many moments to shift arms.
  GROWN_MOST = 6000  ## Grow so many poses for one shift, for each connection.
  JOINED_EVERY = 40
  JOINS_MOST = 20  ## Try so many times to join two trees.
  NEAR_JOINED = 0.30  ## Join poses that stand no further apart than this, in metres.
  STILL = 1e-6  ## Take two poses as one where no point stands further apart, in metres.
  STEPS_EASED = 40  ## Settle pose of station so long, asked for room.
  SKIPS = [3, 2]  ## Leave out so many moments at once, most first.
  STRIDE_SKIPPED = 0.08  ## Let no point go further than this past moment left out, in metres.


proc held(hold: Hold; guides: seq[Guide]; poses: seq[Pose]; first, last: Pose): seq[Pose] =
  ## Lay route again with its ends at two poses that stay; none where it does not hold so.
  var band = initBand(Contact(hold: hold))
  let count = poses.high
  for k in 0..count:
    let share = float(k) / float(count)
    var pose = poses[k]
    for q in 0..<SIZE:
      pose[q] += (1.0 - share)^2 * (first[q] - poses[0][q]) + share^2 * (last[q] - poses[^1][q])
    band.lay(guides[k], pose)
  band.relaxHeld
  let route = band.proved
  if route.is_whole: result = route.poses


proc shifted(hold: Hold; guide: Guide; strand: seq[Pose]): seq[Pose] =
  ## Shift arms through few poses while neither dancer turns; none where that does not hold.
  let guides = newSeqWith(MOMENTS_SHIFT + 1, guide)
  var band = initBand(Contact(hold: hold))
  for pose in strand: band.lay(guide, pose)
  band.refine(guides)
  held(hold, guides, band.poses, strand[0], strand[^1])


proc grownBetween(
  desk: var Desk; hold: Hold; guide: Guide; link: Side; first, last: Pose; seed: int
): seq[Pose] =
  ## Shift arms by way that trees find; none where they find none.
  var
    chance = initRand(seed)
    figure = initFigure(hold)
    trees: array[2, Tree]
    joins = 0
    nearest_tried = Inf
  for i, pose in [first, last]:
    figure.place(guide.turned, pose)
    trees[i].add(pose, figure.places)
  for tries in 0..<GROWN_MOST:
    if joins > JOINS_MOST: return
    let i = tries mod 2
    if not desk.stepped(figure, trees[i], guide, guide, link, chance): continue
    if tries mod JOINED_EVERY != 0: continue
    let at = trees[i].poses.high
    var
      at_other = 0
      nearest = Inf
    for k in 0..trees[1-i].poses.high:
      let apart = stride(trees[i].poses[at], trees[1-i].poses[k])
      if apart < nearest: (nearest, at_other) = (apart, k)
    if nearest > NEAR_JOINED or (joins > 3 and nearest > 0.9 * nearest_tried): continue
    nearest_tried = min(nearest_tried, nearest)
    inc joins
    var poses = trees[i].path(at) & trees[1-i].path(at_other).reversed
    if i == 1: poses.reverse
    for count in [3, 7]:
      result = shifted(hold, guide, poses.thinned(count))
      if result.len > 0: return


proc shift(desk: var Desk; hold: Hold; guide: Guide; first, last: Pose; seed: int): seq[Pose] =
  ## Shift arms from one pose to other of same state; none where no way is found.
  if stride(first, last) < STILL: return @[first, last]
  result = shifted(hold, guide, @[first, last])
  for link in Side:
    if result.len > 0: return
    if hold[link].isSome: result = desk.grownBetween(hold, guide, link, first, last, seed)


func crossing(state: State, pose: Pose): int =
  ## Say how two connections cross in pose of state, as file keeps that pose.
  ##   Two ends of connections can lie one over other, and rounding then takes crossing in or out.
  var figure = initFigure(state.hold)
  figure.place(state.toAsk.turned, pose.rounded)
  state.crossing(figure.crossings.signed)


proc place(joining: var Joining, state: State, crossing: int): int =
  ## Name station of state with this crossing, and make one where there is none.
  let found = joining.map.founds[joining.map.find(state)].state
  for i, station in joining.passages.stations:
    if station.state == found and station.crossing == crossing: return i
  joining.passages.stations.add Station(state: found, crossing: crossing)
  joining.is_set.add false
  joining.passages.stations.high


proc restings(joining: var Joining; at: int; target: State; arrival: Pose): seq[Pose] =
  ## List poses that station could take where first passage arrives, best first.
  ##   Arrival itself comes last, since turn ends with joints that it just needed, near their ends.
  ##     Pose with room is better to look at, and leaves room for passages that come later.
  let
    station = joining.passages.stations[at]
    found = joining.map.founds[joining.map.find(station.state)]
  var figure = initFigure(target.hold)
  # Take pose of map with most room, then arrival once solver was asked for room there.
  var room = 0.0
  for stand in found.stands:
    if station.state.crossing(stand.pose) != station.crossing or stand.room <= room: continue
    room = stand.room
    result.setLen 0
    for twin in station.state.twinsTo(target):
      result.add stand.pose.seen(station.state.hold, twin).rounded
  var guide = target.toAsk.guide
  guide.wider = WIDER
  let eased = joining.desk.settle(figure, guide, arrival, arrival, KEEPING, STEPS_EASED)
  figure.place(guide.turned, eased.pose)
  if eased.is_standing and figure.isIn(eased.pose, target) and
      target.crossing(eased.pose) == station.crossing: result.add eased.pose.rounded
  result.add arrival.rounded


func isKnown(passages: Passages, passage: Passage): bool =
  ## Say whether same passage is there already, from this end or from other.
  for known in passages.ways:
    if known.kind != passage.kind or known.twin != passage.twin: continue
    let (who, way) = (known.who.seen(known.twin), (-known.way).seenWay(known.twin))
    case passage.kind
    of Kind.Turn:
      if (known.first, known.last, known.who, known.way) ==
          (passage.first, passage.last, passage.who, passage.way): return true
      if (known.last, known.first, who, way) ==
          (passage.first, passage.last, passage.who, passage.way): return true
    of Kind.Rise:
      if (known.first, known.last, known.link) ==
          (passage.first, passage.last, passage.link): return true


func thinned(passage: Passage, state: State): Passage =
  ## Leave out each moment that way past it is clear without, as file keeps poses.
  ##   Way is measured from each dancer: twin that exchanges them stands room on other one, and
  ##       follow who steps moves every point there.
  result = passage
  result.poses.setLen 0
  result.shares.setLen 0
  var figure = initFigure(state.hold)
  func places(figure: var Figure, k: int): Places =
    ## Place couple in one moment as file keeps it.
    var turned = state.toAsk.turned
    if passage.kind == Kind.Turn:
      turned[passage.who] += PI * float(passage.way) * passage.shares[k]
    figure.place(turned, passage.poses[k].rounded)
    figure.places
  func strideMost(a, z: Pose): float =
    ## Measure furthest any point moves, whichever dancer room stands on.
    max(stride(a, z), stride(
      a.seen(state.hold, Twin.Exchange), z.seen(state.hold, Twin.Exchange)))
  func isWhole(share: float): bool = share == 0.0 or share == 1.0
    ## Say whether dancer stands still at share of turn.
  var k = 0
  while true:
    result.poses.add passage.poses[k].rounded
    result.shares.add passage.shares[k]
    if k == passage.poses.high: return
    var next = k + 1
    for skip in SKIPS:
      let at = k + skip
      if at > passage.poses.high: continue
      if passage.shares[k].isWhole != passage.shares[at].isWhole: continue
      if strideMost(passage.poses[k], passage.poses[at]) > STRIDE_SKIPPED: continue
      if not clearance(figure, figure.places(k), figure.places(at)).is_clear: continue
      next = at
      break
    k = next


proc join(
  joining: var Joining;
  passage: Passage;
  target: State;
  guides: seq[Guide];
  guide_first, guide_last: Guide;
) =
  ## Keep passage once both its ends stand at stations, and leave it out where they cannot.
  let
    source = joining.passages.stations[passage.first]
    hold = source.state.hold
    last = joining.place(target, target.crossing(passage.poses[^1]))
    station = joining.passages.stations[last]
    twins = station.state.twinsTo(target)
  var joined = passage
  joined.last = last

  # Settle on station where nothing led to it before, and end this passage there.
  if not joining.is_set[last]:
    for pose in joining.restings(last, target, passage.poses[^1]):
      joined.poses = held(hold, guides, passage.poses, source.pose, pose)
      if joined.poses.len == 0: continue
      for twin in twins:
        joined.twin = twin
        break
      joining.passages.stations[last].pose = pose.seen(target.hold, joined.twin)
      joining.is_set[last] = true
      joining.queue.add last
      joining.passages.ways.add joined.thinned(source.state)
      return
    return

  # Bend passage to its stations, or else shift arms before it and after it.
  var before: Option[seq[Pose]]
  for is_shifted in [false, true]:
    for twin in twins:
      joined.twin = twin
      if joining.passages.isKnown(joined): return
      let pose_last = station.pose.seen(station.state.hold, twin)
      if not is_shifted:
        joined.poses = held(hold, guides, passage.poses, source.pose, pose_last)
        joined.shares = passage.shares
      else:
        if before.isNone: before = some(
          joining.desk.shift(hold, guide_first, source.pose, passage.poses[0], passage.first))
        if before.get.len == 0: return
        let after =
          joining.desk.shift(hold, guide_last, passage.poses[^1], pose_last, passage.first)
        if after.len == 0: continue
        joined.poses = before.get & passage.poses[1..^1] & after[1..^1]
        joined.shares = newSeqWith(before.get.high, 0.0) & passage.shares &
          newSeqWith(after.high, 1.0)
      if joined.poses.len == 0: continue
      joining.passages.ways.add joined.thinned(source.state)
      return


proc turn(joining: var Joining, at: int) =
  ## Join each half turn out of one station.
  let
    station = joining.passages.stations[at]
    state = station.state
  for (who, way, target, _) in joining.map.turns(joining.map.find(state)):
    let
      ask = state.toAskTurn(who, target)
      amount = float(way) * PI
    var route =
      if station.state.isAbove: walk(ask, who, amount)
      else: walk(ask, who, amount, @[station.pose])
    if not route.is_whole and station.state.isAbove and station.state.hold.isTwo:
      route = dipped(ask, who, amount)
    if not route.is_whole: continue
    var figure = initFigure(station.state.hold)
    figure.place(route.guides[^1].turned, route.poses[^1])
    if not figure.isIn(route.poses[^1], target): continue
    if station.state.crossing(route.poses[0]) != station.crossing: continue
    let passage = Passage(
      first: at, kind: Kind.Turn, who: who, way: way, poses: route.poses,
      shares: route.guides.mapIt((it.turned[who] - ask.turned[who]) / amount))
    joining.join(passage, target, route.guides, route.guides[0], route.guides[^1])


proc spread(joining: var Joining, done: var int) =
  ## Follow what is reached, and then set off from what is left, until each station was asked.
  while true:
    while done < joining.queue.len:
      joining.turn(joining.queue[done])
      inc done
    var left = -1
    for i, station in joining.passages.stations:
      if joining.is_set[i]: continue
      if left < 0 or (station.state.isTaken and
          not joining.passages.stations[left].state.isTaken): left = i
    if left < 0: return
    joining.is_set[left] = true
    joining.queue.add left


proc lift(joining: var Joining, rise: Rise) =
  ## Join change of height out of each station of state below.
  ##   It goes up from station itself, or else by route that file of rises keeps.
  type Lifted = tuple[last: State, route: Route]
    ## Define way up, and state that it leads to.
  for at in 0..joining.passages.stations.high:
    let station = joining.passages.stations[at]
    if station.state != rise.first: continue
    var ways: seq[Lifted]
    for last in rise.first.raised(rise.link):
      let up = joining.desk.raised(rise.first, last, station.pose)
      if up.is_whole: ways.add (last, up)
    if ways.len == 0: ways.add (
      rise.last, joining.desk.walk(rise.first, rise.last, default(Off), rise.start.get))
    for (last, route) in ways:
      if rise.first.crossing(route.poses[0]) != station.crossing: continue
      let passage = Passage(
        first: at, kind: Kind.Rise, link: rise.link, poses: route.poses,
        shares: newSeqWith(route.poses.len, 0.0))
      joining.join(passage, last, route.guides, rise.first.toAsk.guide, last.toAsk.guide)


func used(passages: Passages): Passages =
  ## Leave out each station that no passage starts or ends at, since couple could not leave it.
  var places = newSeqWith(passages.stations.len, -1)
  for i, station in passages.stations:
    if not passages.ways.anyIt(i in [it.first, it.last]): continue
    places[i] = result.stations.len
    result.stations.add station
  for passage in passages.ways:
    var kept = passage
    (kept.first, kept.last) = (places[passage.first], places[passage.last])
    result.ways.add kept


proc joined*(map: Map, rises: seq[Rise]): Passages =
  ## Find station of each state that stands at exact half turn, and passages between them.
  var
    joining = Joining(map: map)
    done = 0
  for found in map.founds:
    for stand in found.stands:
      let crossing = found.state.crossing(stand.pose)
      if joining.passages.stations.anyIt(it.state == found.state and it.crossing == crossing):
        continue
      joining.passages.stations.add Station(
        state: found.state, crossing: crossing, pose: stand.pose.rounded)
      joining.is_set.add false
  joining.spread(done)
  for rise in rises:
    if rise.start.isSome and rise.off == default(Off): joining.lift(rise)
  joining.spread(done)
  joining.passages.used
