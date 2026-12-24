## Stand couple in any state, and turn either of them as far as their arms allow.
##
##   Turn is one band (`band`) from first moment to last, 96 moments to whole turn.
##     It is seeded from still found from nothing, carried on to both ends, and relaxed.
##     Every seed that is proved clear and stands is route, and easiest is kept.
##     Rejected: seed from first still alone.  Hand then sets off on side that is easy there.
##       L-r, follow turning anticlockwise, came out 1.5 times as uneasy, and touched.
##   Two connections above are chain, and chain is braid: half turn winds one crossing more.
##     Arm above heads can also slip round far side of head, which winds none.
##       Such route touches nothing, yet it passes no state that chain has.
##     So chain is seeded half turn by half turn, each from whichever end arrives in right braid.
##       Route is refused where any half turn is not braided as it is wound.
##     Both its ends are held where couple stand still, so turn runs from state to state.
##   Connection held above turns as far as asked: one pair for ever, two pairs until they are wound.
##   Connection held low or high winds round body, so turn ends where arm does.
##     Wraps and locks are such turns, and nothing here knows their names.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options]

import ./[ask, band, braid, clear, figure, settle, trace]


type  #  Define route.
  Route* = object  ## Define couple through turn, moment by moment.
    ask*: Ask  ## Hold what couple are asked as turn begins.
    who*: Dancer
    guides*: seq[Guide]
    poses*: seq[Pose]
    cost*: float  ## Say how uneasy it is, for each moment.
    gap*: float  ## Hold least gap anywhere along it, between moments too.
    stride*: float  ## Hold furthest any point moves between two moments.
    broken*: float  ## Hold worst miss of any limit, where one is as far as it may give.
    worst*: Limit
    weighed*: int  ## Count poses weighed to find it, which is what it costs.
    is_kept*: bool  ## Say whether it is clear and keeps every limit, as far as it goes.
    is_whole*: bool  ## Say whether it goes as far as asked, clear of everything, limits kept.

  Ranked = tuple[band: Band, cost: float]

  Leg = tuple[poses: seq[Pose], cost: float]  ## Define seed through one half turn.

const  #  Bound turn and search.
  MOMENTS_TURN* = 96  ## Count moments of whole turn: half turn is whole number of coarse ones.
  TRIES = 20  ## Lay braid out so many ways to find still.
  SEARCHES = [(coarse: 4, starts: 1), (coarse: 4, starts: 2), (coarse: 2, starts: 2),
              (coarse: 1, starts: 2)]
    ## Lay every so many moments first, from so many stills; look harder where that finds none.
  SEARCHES_WOUND = [(coarse: 4, starts: 6), (coarse: 1, starts: 2)]
    ## Look so where connection winds round body: every search is made, and furthest is kept.
    ##   Turn that ends short may have set off on side where arm runs out sooner.
    ##     From one still, L-r held high ended at 0.74 of turn, and from six it went 0.93.
  STEPS_STILL = 40
  STEPS_CARRY = 24
  PULLS = [(pull: 8.0, steps: 12), (pull: 5.0, steps: 14), (pull: 3.0, steps: 8)]
    ## Relax band so firm first, so that moments agree on side, and then let it ease.
  STEPS_FINE = 14
  UNBRAIDED = 2.0  ## Weigh each half turn where coarse chain does not cross as it is wound.
  TOUCHED = 0.5  ## Weigh coarse band that touches: filling it in may yet clear it.
  STRIDE_WEIGHT = 1.0
  FURTHER = 0.1  ## Weigh each coarse moment that band goes further.
  KEEPING = 0.3  ## Keep each moment near last by this weight as seed is carried.
  APART_STILLS = 0.05  ## Take two stills as one where no point stands further apart than this.
  BROKEN_MOST = 1.0  ## Let no limit miss by more than it may give.
  UNKEPT = 1e3  ## Weigh route that touches or breaks limit, so any other goes before it.
  FALTERS_MOST = 3  ## End turn once so many moments in row do not stand.


func turnedBy*(ask: Ask, who: Dancer, amount: float): Ask =
  ## Turn one dancer further, and leave other.
  result = ask
  result.turned[who] += amount


func isAbove*(ask: Ask): bool =
  ## Say whether every connection is held above, where braid alone tells one state from another.
  result = true
  for side in Side:
    if ask.hold[side].isSome and ask.level[side] != Level.Above: result = false


func stills*(desk: var Desk, figure: var Figure, ask: Ask, most: int): seq[Settled] =
  ## Find easiest poses that stand as ask has it, from nothing, easiest first.
  ##   At half turns braid is checked, so no pose of other state slips in.
  ##   Search stops once twice as many stand as are asked for, since ways are spread evenly.
  let
    guide = ask.guide
    is_half = abs(ask.wound - round(ask.wound)) < 0.01
  var found = 0
  for n in 0..<TRIES:
    if found >= 2 * most: break
    let
      pose = laid(ask, layout(ask, n))
      settled = desk.settle(figure, guide, pose, pose, steps_most = STEPS_STILL)
    if not settled.is_standing: continue
    if ask.hold.isTwo and is_half:
      figure.place(ask.turned, settled.pose)
      if not figure.crossings.isBraid(ask): continue
    inc found
    var is_new = true
    for still in result:
      if stride(still.pose, settled.pose) < APART_STILLS: is_new = false
    if not is_new: continue
    result.add settled
    for i in countdown(result.high, 1):
      if result[i].cost < result[i-1].cost: swap(result[i], result[i-1])
    if result.len > most: result.setLen most


func gather(route: var Route, band: Band, kept: int): bool =
  ## Read gap, stride and worst limit along first moments of band, and say whether all is clear.
  result = true
  for k in 0..<kept:
    let (amount, worst) = band.broken(k)
    if amount > route.broken: (route.broken, route.worst) = (amount, worst)
    if k == 0: continue
    let clearance = band.clearance(k)
    result = result and clearance.is_clear
    route.gap = min(route.gap, clearance.gap)
    route.stride = max(route.stride, stride(band.poses[k-1], band.poses[k]))


proc walked(ask: Ask; who: Dancer; amount: float; coarse, starts: int): Route =
  ## Walk turn with every so many moments laid first, from each still it is seeded from.
  ##   Best of those alone is then filled in, and relaxed under guard (`band`).
  ##   Kept whole past sixty lines: every stage works on same moments and same desk.
  let
    pieces = max(1, int(ceil(abs(amount) / TAU * MOMENTS_TURN / float(coarse) - 1e-6)))
    count = pieces * coarse
    step = amount / float(count)
    is_chain = ask.hold.isTwo and ask.isAbove
    carried_by = if ask.isAbove and coarse > 1: 2 else: 1
      ## Lead wound arm by small steps, lest it falter.
  var
    desk: Desk
    figure = initFigure(ask.hold)
    halves: seq[int]  # Moments at half turns, where braid is whole.
    weighed = 0

  func askAt(k: int): Ask = ask.turnedBy(who, step * float(k))
    ## Say what is asked at one moment.

  func carryFrom(desk: var Desk; figure: var Figure; start: Pose; at, last: int): seq[Pose] =
    ## Carry pose on from one moment to other, or as far as it stands, and keep every `coarse`th.
    let way = if last < at: -1 else: 1
    var
      pose = start
      falters = 0
      k = at
    while (last - k) * way > 0:
      let
        moved = carried(pose, askAt(k).guide, askAt(k + way * carried_by).guide)
        settled = desk.settle(
          figure, askAt(k + way * carried_by).guide, moved, moved, KEEPING, STEPS_CARRY)
      k += way * carried_by
      falters = if settled.is_standing: 0 else: falters + 1
      pose = settled.pose
      if falters > FALTERS_MOST and not ask.isAbove: break
      if (k - at) mod coarse == 0: result.add pose

  func countWrong(figure: var Figure, band: Band, coarse: int): int =
    ## Count half turns where chain does not cross as it is wound.
    if not is_chain: return
    for k in halves:
      figure.place(askAt(k).turned, band.poses[k div coarse])
      if not figure.crossings.isBraid(askAt(k)): inc result

  proc rank(bands: var seq[Ranked]; band: var Band) =
    ## Let band go, weigh what comes of it, and keep it in order.
    var eased: Eased
    for (pull, steps) in PULLS:
      band.pull = pull / float(coarse)
      eased = band.relax(steps)
    weighed += band.weighed
    band.weighed = 0
    var
      route = Route(gap: Inf)
      cost = eased.cost / float(band.poses.len)
    if not route.gather(band, band.poses.len): cost += TOUCHED
    cost += max(0.0, route.broken - BROKEN_MOST) + STRIDE_WEIGHT * route.stride * route.stride
    cost += UNBRAIDED * float(countWrong(figure, band, coarse))
    cost -= FURTHER * float(band.poses.len)
    bands.add (band, cost)
    for i in countdown(bands.high, 1):
      if bands[i].cost < bands[i-1].cost: swap(bands[i], bands[i-1])

  var bands: seq[Ranked]
  if is_chain:
    # Find stills of each half turn, and carry each to half turn before and after.
    for k in countup(0, count, coarse):
      let wound = askAt(k).wound
      if abs(wound - round(wound)) < 0.01: halves.add k
    var
      stills = newSeq[seq[Settled]](halves.len)
      legs: seq[seq[Leg]]
    for h, k in halves: stills[h] = desk.stills(figure, askAt(k), starts)
    for h in 1..halves.high:
      var here: seq[Leg]
      for (first, last) in [(h - 1, h), (h, h - 1)]:
        for still in stills[first]:
          var poses = desk.carryFrom(figure, still.pose, halves[first], halves[last])
          figure.place(askAt(halves[last]).turned, poses[^1])
          let is_right = figure.crossings.isBraid(askAt(halves[last]))
          poses.insert still.pose
          if last < first: poses.reverse
          here.add (poses, (if is_right: 0.0 else: UNBRAIDED) + desk.uneasy)
          for i in countdown(here.high, 1):
            if here[i].cost < here[i-1].cost: swap(here[i], here[i-1])
      legs.add here

    # Join best leg of each half turn, then next best, each into one band through whole turn.
    for n in 0..<starts:
      var band = initBand(Contact(hold: ask.hold))
      for h in 0..<legs.len:
        if legs[h].len == 0: break
        let leg = legs[h][min(n, legs[h].high)]
        for k in (if h == 0: 0 else: 1)..leg.poses.high:
          band.lay(askAt(halves[h] + k * coarse).guide, leg.poses[k])
      if band.poses.len * coarse < count: continue
      # Hold each end that is whole half turn where couple stand still: turn joins two states.
      #   Still is one on side of head where arms arrive: another would lie through something.
      for (k, h) in [(0, 0), (band.poses.high, halves.high)]:
        if halves[h] != k * coarse: continue
        let
          asked = askAt(halves[h])
          settled = desk.settle(figure, asked.guide, band.poses[k], band.poses[k])
        figure.place(asked.turned, settled.pose)
        if not settled.is_standing or not figure.crossings.isBraid(asked): continue
        band.poses[k] = settled.pose
        if k == 0: band.is_free_first = false else: band.is_free_last = false
      bands.rank(band)
  else:
    # Carry pose on from each still, at both ends of one pair above, and at start of wound one.
    for at in (if ask.isAbove: @[0, count] else: @[0]):
      for still in desk.stills(figure, askAt(at), starts):
        var poses = desk.carryFrom(figure, still.pose, at, count - at)
        if poses.len == 0: continue
        poses.insert still.pose
        if at > 0: poses.reverse
        var band = initBand(Contact(hold: ask.hold))
        for k in 0..poses.high: band.lay(askAt(k * coarse).guide, poses[k])
        bands.rank(band)

  # Fill best in, relax it under guard, and end it where last limit holds; else take next.
  result = Route(ask: ask, who: who, cost: Inf)
  for (laid, _) in bands.mitems:
    var guides: seq[Guide]
    for k in 0..laid.poses.high * coarse: guides.add askAt(k).guide
    if coarse > 1: laid.refine(guides)
    laid.is_guarded = true
    let eased = laid.relax(STEPS_FINE)
    weighed += laid.weighed
    var
      kept = guides.len
      route = Route(ask: ask, who: who, cost: eased.cost / float(guides.len), gap: Inf)
    if not ask.isAbove or coarse == 1:
      for k in countdown(guides.high, 1):
        if laid.broken(k).amount > BROKEN_MOST: kept = k
      for k in countdown(kept - 1, 1):
        if not laid.clearance(k).is_clear: kept = k
    if kept < 2: continue
    let is_clear = route.gather(laid, kept)
    route.is_kept =
      is_clear and route.broken <= BROKEN_MOST and countWrong(figure, laid, 1) == 0
    route.is_whole = route.is_kept and kept == count + 1
    route.guides = guides[0..<kept]
    route.poses = laid.poses[0..<kept]
    if not route.is_kept: route.cost += UNKEPT
    let is_further = route.is_kept and route.poses.len > result.poses.len
    if is_further or route.cost < result.cost: result = route
    if route.is_kept and kept == guides.len: break
  result.weighed = weighed + desk.weighed


proc walk*(ask: Ask, who: Dancer, amount: float): Route =
  ## Turn one dancer by `amount` from where ask has them, by easiest route that nothing blocks.
  ##   Route ends short where arms run out, and `is_whole` then says no.
  ##   Least search that may do is made first, and wider one only where it finds no route.
  ##   Connection that winds round body is searched wide at once, as how far it goes is asked.
  var weighed = 0
  if not ask.isAbove:
    for (coarse, starts) in SEARCHES_WOUND:
      let route = walked(ask, who, amount, coarse, starts)
      weighed += route.weighed
      let is_further = route.is_kept and route.poses.len > result.poses.len
      if is_further or result.poses.len == 0: result = route
      if result.is_whole: break
  for (coarse, starts) in SEARCHES:
    if result.is_kept: break
    let route = walked(ask, who, amount, coarse, starts)
    weighed += route.weighed
    if result.poses.len == 0 or route.is_kept or route.cost < result.cost: result = route
  result.weighed = weighed
