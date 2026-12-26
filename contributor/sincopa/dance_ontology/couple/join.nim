## Find passages between stations: half turns of map, and changes of height, joined end to end.
##
##   Station is where first passage into it ends, so that one fits with no more work.
##     Each later passage is laid again with both its ends at their stations.
##     Where it does not hold so, couple stand still first or last, and shift their arms to it.
##   State with no station yet in reach sets off from easiest pose that map has of it.
##     States where hands are taken go first, so that most stations are reached from there.
##   Shift is straight line from pose to pose, relaxed.  Where that meets something, trees of poses
##       grow from both (`grow`).
##   Passage that cannot be joined is left out, and is no proof that couple cannot dance it.
##   Moment is left out of file only where way past it is still clear.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, random, sequtils]

import ./[ask, band, braid, clear, figure, grow, map, passages, rise, settle, states, trace, turn,
          twin]


type Joining = object  ## Define search under way.
  map: Map
  passages: Passages
  is_set: seq[bool]  ## Say of each station whether its pose is settled on.
  queue: seq[int]  ## List stations whose half turns are still to be asked, in order.
  desk: Desk

const  #  Bound laying again, and trees.
  PULLS = [(pull: 8.0, steps: 12), (pull: 5.0, steps: 14), (pull: 3.0, steps: 8)]
  STEPS_GUARDED = 40
  BROKEN_MOST = 1.0  ## Let no limit miss by more than it may give.
  MOMENTS_SHIFT = 24  ## Take so many moments to shift arms.
  GROWN_MOST = 6000  ## Grow so many poses for one shift, for each connection.
  JOINED_EVERY = 40
  JOINS_MOST = 20  ## Try so many times to join two trees.
  NEAR_JOINED = 0.30  ## Join poses that stand no further apart than this, in metres.
  STILL = 1e-6  ## Take two poses as one where no point stands further apart, in metres.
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
  (band.is_free_first, band.is_free_last, band.is_split) = (false, false, true)
  for (pull, steps) in PULLS:
    band.pull = pull
    discard band.relax(steps)
  band.is_guarded = true
  discard band.relax(STEPS_GUARDED)
  for k in 0..count:
    if band.broken(k).amount > BROKEN_MOST or (k > 0 and not band.isClear(k)): return
  band.poses


proc shifted(hold: Hold; guide: Guide; strand: seq[Pose]): seq[Pose] =
  ## Shift arms through few poses while both dancers stand still; none where that does not hold.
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
  ## Say how two connections cross in pose of state.
  var figure = initFigure(state.hold)
  figure.place(state.toAsk.turned, pose)
  state.crossing(figure.crossings.signed)


proc station(joining: var Joining; state: State; pose: Pose): tuple[at: int, twins: set[Twin]] =
  ## Name station of state that pose stands in, and changes that it is seen through there.
  ##   Station that nothing led to before takes this pose.
  let
    found = joining.map.founds[joining.map.find(state)].state
    crossing = state.crossing(pose)
  result.twins = found.twinsTo(state)
  result.at = -1
  for i, station in joining.passages.stations:
    if station.state == found and station.crossing == crossing: result.at = i
  if result.at < 0:
    result.at = joining.passages.stations.len
    joining.passages.stations.add Station(state: found, crossing: crossing)
    joining.is_set.add false
  if joining.is_set[result.at]: return
  for twin in result.twins:
    joining.passages.stations[result.at].pose = pose.seen(state.hold, twin).rounded
    break
  joining.is_set[result.at] = true
  joining.queue.add result.at


func isKnown(passages: Passages, passage: Passage): bool =
  ## Say whether same passage is there already, from this end or from other.
  let place = Place(station: passage.first)
  for choice in passages.choices(place):
    let known = passages.ways[choice.passage]
    if choice.kind != passage.kind: continue
    if passage.kind == Kind.Turn and (choice.who, choice.way) != (passage.who, passage.way):
      continue
    if passage.kind == Kind.Rise and (known.first, choice.link, choice.is_back) !=
        (passage.first, passage.link, false): continue
    if passages.target(place, choice).station == passage.last: return true


func thinned(passage: Passage, state: State): Passage =
  ## Leave out each moment that way past it is clear without, as file keeps poses.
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
      if stride(passage.poses[k], passage.poses[at]) > STRIDE_SKIPPED: continue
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
): bool =
  ## Keep passage once both its ends stand at stations; false where they cannot.
  let
    source = joining.passages.stations[passage.first]
    hold = source.state.hold
    (last, twins) = joining.station(target, passage.poses[^1])
  var joined = passage
  joined.last = last
  if joining.passages.isKnown(joined): return true
  var before: Option[seq[Pose]]
  for is_shifted in [false, true]:
    for twin in twins:
      joined.twin = twin
      let pose_last = joining.passages.stations[last].pose
        .seen(joining.passages.stations[last].state.hold, twin)
      if not is_shifted:
        joined.poses = held(hold, guides, passage.poses, source.pose, pose_last)
        joined.shares = passage.shares
      else:
        if before.isNone: before = some(
          joining.desk.shift(hold, guide_first, source.pose, passage.poses[0], passage.first))
        if before.get.len == 0: return false
        let after =
          joining.desk.shift(hold, guide_last, passage.poses[^1], pose_last, passage.first)
        if after.len == 0: continue
        joined.poses = before.get & passage.poses[1..^1] & after[1..^1]
        joined.shares = newSeqWith(before.get.high, 0.0) & passage.shares &
          newSeqWith(after.high, 1.0)
      if joined.poses.len == 0: continue
      joining.passages.ways.add joined.thinned(source.state)
      return true


proc turn(joining: var Joining, at: int) =
  ## Join each half turn out of one station.
  let
    station = joining.passages.stations[at]
    ask = station.state.toAsk
  for (who, way, target, _) in joining.map.turns(joining.map.find(station.state)):
    let route =
      if station.state.isAbove: walk(ask, who, float(way) * PI)
      else: walk(ask, who, float(way) * PI, @[station.pose])
    if not route.is_whole: continue
    var figure = initFigure(station.state.hold)
    figure.place(route.guides[^1].turned, route.poses[^1])
    if not figure.isIn(route.poses[^1], target): continue
    if station.state.crossing(route.poses[0]) != station.crossing: continue
    let passage = Passage(
      first: at, kind: Kind.Turn, who: who, way: way, poses: route.poses,
      shares: (0..route.poses.high).mapIt(float(it) / float(route.poses.high)))
    discard joining.join(passage, target, route.guides, route.guides[0], route.guides[^1])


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
  type Lifted = tuple[last: State, poses: seq[Pose], guides: seq[Guide]]
    ## Define way up, and down again to where state above holds hands.
  let (guide_first, off) = (rise.first.toAsk.guide, default(Off))
  for at in 0..joining.passages.stations.high:
    let station = joining.passages.stations[at]
    if station.state != rise.first: continue
    var ways: seq[Lifted]
    for last in rise.first.raised(rise.link):
      let up = joining.desk.raised(rise.first, last, station.pose)
      if not up.is_whole: continue
      let down = joining.desk.lowered(last, off, up.poses[^1])
      if down.is_whole:
        ways.add (last, up.poses & down.poses[1..^1], up.guides & down.guides[1..^1])
    if ways.len == 0:
      let
        route = joining.desk.walk(rise.first, rise.last, off, rise.start.get)
        up = joining.desk.lowered(rise.first, off, route.poses[0])
        down = joining.desk.lowered(rise.last, off, route.poses[^1])
      if up.is_whole and down.is_whole:
        ways.add (
          rise.last,
          up.poses.reversed & route.poses[1..^1] & down.poses[1..^1],
          up.guides.reversed & route.guides[1..^1] & down.guides[1..^1],
        )
    for (last, poses, guides) in ways:
      if rise.first.crossing(poses[0]) != station.crossing: continue
      let passage = Passage(
        first: at, kind: Kind.Rise, link: rise.link, poses: poses,
        shares: newSeqWith(poses.len, 0.0))
      if joining.join(passage, last, guides, guide_first, last.toAsk.guide): break


proc joined*(map: Map, rises: seq[Rise]): Passages =
  ## Find station of each state that stands at exact half turn, and passages between them.
  var
    joining = Joining(map: map)
    done = 0
  for found in map.founds:
    for stand in found.stands:
      let crossing = found.state.crossing(stand.signed)
      if joining.passages.stations.anyIt(it.state == found.state and it.crossing == crossing):
        continue
      joining.passages.stations.add Station(
        state: found.state, crossing: crossing, pose: stand.pose.rounded)
      joining.is_set.add false
  joining.spread(done)
  for rise in rises:
    if rise.start.isSome and rise.off == default(Off): joining.lift(rise)
  joining.spread(done)
  joining.passages
