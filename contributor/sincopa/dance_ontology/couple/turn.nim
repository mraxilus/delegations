## Stand couple in any state, and turn either of them as far as their arms allow.
##
##   Turn is one band (`band`) from first moment to last, 96 moments to whole turn.
##     Few moments are laid first and relaxed, then filled in, and mended where they touch.
##     First seed that is proved clear and stands all through is route.
##       Cost: easier route may lie on other side of head, and nobody looks there.
##   One pair above is laid at each moment as if it stood there (`braid.laid`), from nothing.
##     It crosses nothing, so every layout is one it may pass through.
##     Rejected: stills found at both ends, and each carried on.  Neither gave easier route.
##   Two connections above are chain, and chain is braid: half turn winds one crossing more.
##     Arm above heads can also slip round far side of head, which winds none.
##       Such route touches nothing, yet it passes no state that chain has.
##     So chain is carried both ways from one still, and braid is checked at each half turn.
##       Route is refused where any half turn is not braided as it is wound.
##         So is one whose swan winds connection that ruling keeps straight (`braid.isState`).
##     Both its ends are held where couple stand still, so turn runs from state to state.
##   Connection held above turns as far as asked: one pair for ever, two pairs until they are wound.
##   Connection held low or high winds round body, so turn ends where arm does.
##     It is carried on from several stills, and route that goes furthest is kept.
##     Wraps and locks are such turns, and nothing here knows their names.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils]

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

const  #  Bound turn and search.
  MOMENTS_TURN* = 96  ## Count moments of whole turn: half turn is whole number of coarse ones.
  TRIES = 20  ## Lay braid out so many ways to find still.
  CARRIES = 2  ## Carry chain so many times from one coarse moment to next, lest it slip.
  MENDS_MOST = 6  ## Bound how often band is mended.
  REACH_MEND = 6  ## Set how many moments to either side of one in trouble are mended.
  LAYOUTS_OVER = [3, 4, 0, 7]
    ## Lay one pair held above out so (`braid.layout`), one way after other until route is found.
    ##   First alone did for each hold, dancer and way (2026-12-24).
  SEARCHES_OVER = [(coarse: 4, n: 0), (coarse: 4, n: 1), (coarse: 2, n: 0), (coarse: 2, n: 1),
                   (coarse: 4, n: 2), (coarse: 4, n: 3)]
    ## Lay every so many moments first, from seed so easy; look harder where that finds none.
  SEARCHES_SWAN = [(coarse: 2, n: 0), (coarse: 2, n: 1), (coarse: 4, n: 0), (coarse: 4, n: 1),
                   (coarse: 4, n: 2), (coarse: 4, n: 3)]
    ## Look finely first where turn ends or starts in swan of same-name chain.
    ##   Hands come down there as hoop closes, so arms go far in few moments.
    ##   Laid four moments apart, arms ended there up to 13 mm too long, from each of four seeds.
    ##     Read off band before it is cut, for follow by three half turns (2026-12-25).
  SEARCHES_ROUND = [(coarse: 4, starts: 6), (coarse: 1, starts: 2)]
    ## Look so where connection winds round body: every search is made, and furthest is kept.
    ##   Turn that ends short may have set off on side where arm runs out sooner.
    ##     From one still, L-r held high ended at 0.74 of turn, and from six it went 0.93.
  STEPS_STILL = 40
  STEPS_CARRY = 24
  PULLS = [(pull: 8.0, steps: 12), (pull: 5.0, steps: 14), (pull: 3.0, steps: 8)]
    ## Relax band so firm first, so that moments agree on side, and then let it ease.
  PULLS_OVER = [(pull: 5.0, steps: 5), (pull: 3.0, steps: 12)]
    ## Relax band over heads so: it is laid nearer to where it ends, so it wants less.
  STEPS_FILLED = 1  ## Relax filled band so before it is proved, and mend rest where it is not.
  STEPS_FINE = 14
  TOUCHED = 0.5  ## Weigh coarse band that touches: filling it in may yet clear it.
  STRIDE_WEIGHT = 1.0
  FURTHER = 0.1  ## Weigh each coarse moment that band goes further.
  KEEPING = 0.3  ## Keep each moment near last by this weight as seed is carried.
  APART_STILLS = 0.05  ## Take two stills as one where no point stands further apart than this.
  BROKEN_MOST = 1.0  ## Let no limit miss by more than it may give.
  UNKEPT = 1e3  ## Weigh route that touches or breaks limit, so any other goes before it.
  FALTERS_MOST = 3  ## End turn once so many moments in row do not stand.


func isBetter(route, last: Route): bool =
  ## Say whether route is one to keep in place of last: kept before unkept, then further one.
  ##   Cost decides only between two that go equally far, or that are both unkept.
  if route.is_kept != last.is_kept: return route.is_kept
  if route.is_kept and route.poses.len != last.poses.len: return route.poses.len > last.poses.len
  route.cost < last.cost


func turnedBy*(ask: Ask, who: Dancer, amount: float): Ask =
  ## Turn one dancer further, and leave other.
  result = ask
  result.turned[who] += amount


func isAbove*(ask: Ask): bool =
  ## Say whether every connection is held above, where braid alone tells one state from another.
  result = true
  for side in Side:
    if ask.hold[side].isSome and ask.level[side] != Level.Above: result = false


func isHalf(ask: Ask): bool = abs(ask.wound - round(ask.wound)) < 0.01
  ## Say whether couple are wound by whole half turns, where braid is whole.


func countMoments(amount: float, coarse: int): int =
  ## Count moments of turn, as many times `coarse` as it takes.
  max(1, int(ceil(abs(amount) / TAU * MOMENTS_TURN / float(coarse) - 1e-6))) * coarse


func stills*(desk: var Desk, figure: var Figure, ask: Ask, most: int): seq[Settled] =
  ## Find easiest poses that stand as ask has it, from nothing, easiest first.
  ##   At half turns braid is checked, so no pose of other state slips in.
  ##   Search stops once twice as many stand as are asked for, since ways are spread evenly.
  let guide = ask.guide
  var found = 0
  for n in 0..<TRIES:
    if found >= 2 * most: break
    let
      pose = laid(ask, layout(ask, n))
      settled = desk.settle(figure, guide, pose, pose, steps_most = STEPS_STILL)
    if not settled.is_standing: continue
    if ask.hold.isTwo and ask.isHalf:
      figure.place(ask.turned, settled.pose)
      if not figure.isState(ask): continue
    inc found
    var is_new = true
    for still in result:
      if stride(still.pose, settled.pose) < APART_STILLS: is_new = false
    if not is_new: continue
    result.add settled
    for i in countdown(result.high, 1):
      if result[i].cost < result[i-1].cost: swap(result[i], result[i-1])
    if result.len > most: result.setLen most


func countWrong(figure: var Figure; ask: Ask; poses: seq[Pose]; who: Dancer; step: float): int =
  ## Count half turns where chain does not cross as it is wound, `step` turned at each moment.
  if not ask.hold.isTwo or not ask.isAbove: return
  for k, pose in poses:
    let asked = ask.turnedBy(who, step * float(k))
    if not asked.isHalf: continue
    figure.place(asked.turned, pose)
    if not figure.isState(asked): inc result


func carry(
  desk: var Desk; figure: var Figure; ask: Ask; who: Dancer; step: float; start: Pose; at, last: int
): seq[Pose] =
  ## Carry pose on from one moment to other, or as far as it stands, and keep each on way.
  let way = if last < at: -1 else: 1
  var
    pose = start
    falters = 0
    k = at
  while k != last:
    let
      (here, next) = (ask.turnedBy(who, step * float(k)), ask.turnedBy(who, step * float(k + way)))
      moved = carried(pose, here.guide, next.guide)
      settled = desk.settle(figure, next.guide, moved, moved, KEEPING, STEPS_CARRY)
    k += way
    falters = if settled.is_standing: 0 else: falters + 1
    pose = settled.pose
    if falters > FALTERS_MOST and not ask.isAbove: break
    result.add pose


func strung(
  desk: var Desk; figure: var Figure; ask: Ask; who: Dancer; step: float; count, n: int
): Option[seq[Pose]] =
  ## Lay chain through whole turn by carrying it both ways from one still.
  ##   Still stands one half turn from where chain crosses nothing, or as near that as turn comes.
  ##     Rejected: start where it crosses nothing.  Slack arms have many ways to go there.
  ##     Rejected: start where it is wound most.  Same-name chain that lead turns then jams.
  ##   Where it slips out of braid all same, still of that half turn is found, and carried back.
  ##   `n` says which still it starts from, easiest first; none where so many do not stand.
  func askAt(k: int): Ask = ask.turnedBy(who, step * float(k))
    ## Say what is asked at one moment.
  func isRight(figure: var Figure, k: int, pose: Pose): bool =
    ## Say whether chain crosses as it is wound at one half turn.
    figure.place(askAt(k).turned, pose)
    figure.isState(askAt(k))

  # Stand couple at half turn next to one that crosses nothing.
  var start = none(int)
  func off(k: int): float = abs(abs(askAt(k).wound) - 1.0)
    ## Measure how far moment is from one half turn wound.
  for k in 0..count:
    if askAt(k).isHalf and (start.isNone or off(k) < off(start.get) - 0.5): start = some(k)
  if start.isNone: return
  let stills = desk.stills(figure, askAt(start.get), n + 1)
  if stills.len <= n: return
  var poses = newSeq[Pose](count + 1)
  poses[start.get] = stills[n].pose

  # Carry it to both ends, half turn by half turn, and check each.
  for (way, last) in [(-1, 0), (1, count)]:
    var at = start.get
    while at != last:
      var next = at + way
      while next != last and not askAt(next).isHalf: next += way
      for i, pose in desk.carry(figure, ask, who, step, poses[at], at, next):
        poses[at+way*(i+1)] = pose
      if askAt(next).isHalf and not figure.isRight(next, poses[next]):
        let found = desk.stills(figure, askAt(next), 1)
        if found.len == 0: return
        let back = desk.carry(figure, ask, who, step, found[0].pose, next, at)
        if figure.isRight(at, back[^1]):
          for i in 0..<back.high: poses[next-way*(i+1)] = back[i]
        poses[next] = found[0].pose
      at = next
  some(poses)


proc mendAll(band: var Band, proofs: var seq[bool]) =
  ## Relax band again wherever it touches or breaks limit, and there alone, until it does nowhere.
  ##   `proofs` says of each moment whether its stretch from last one is clear, and is kept so.
  let last = band.poses.high
  var is_stale = newSeq[bool](last + 1)
  for value in is_stale.mitems: value = true
  proofs.setLen last + 1
  for turn in 0..MENDS_MOST:
    # Prove what moved, and mark each moment in trouble.
    var troubles: seq[int]
    for k in 0..last:
      if is_stale[k] and k > 0: proofs[k] = band.isClear(k)
      is_stale[k] = false
      let is_blocked = k > 0 and not proofs[k]
      if is_blocked: band.is_watched[k] = true
      if is_blocked or band.broken(k).amount > BROKEN_MOST: troubles.add k
    if troubles.len == 0 or turn == MENDS_MOST: return

    # Mend moments round each trouble, and troubles near each other at once.
    let reach = REACH_MEND * (1 + turn div 2)
    var i = 0
    while i < troubles.len:
      var j = i
      while j < troubles.high and troubles[j+1] - troubles[j] <= 2 * reach: inc j
      let (first, final) = (max(0, troubles[i] - reach), min(last, troubles[j] + reach))
      band.mend(first, final, STEPS_FINE)
      for k in first..min(last, final + 1): is_stale[k] = true
      i = j + 1


proc finish(
  band: var Band; figure: var Figure; ask: Ask; who: Dancer; step: float; coarse, count: int
): Route =
  ## Fill coarse band in, relax it, and prove how far it goes.
  var
    guides: seq[Guide]
    proofs: seq[bool]
  for k in 0..band.poses.high * coarse: guides.add ask.turnedBy(who, step * float(k)).guide
  if coarse > 1: band.refine(guides)

  # Relax band over heads freely, since proof costs more than step, and mend what is not proved.
  #   Band round body is guarded instead: its last moments pass arm's reach, and no mend helps them.
  if ask.isAbove:
    discard band.relax(STEPS_FILLED)
    band.mendAll(proofs)
  else:
    band.is_guarded = true
    discard band.relax(STEPS_FINE)

  # End turn where last limit holds, and before anything meets.
  var kept = guides.len
  for k in countdown(guides.high, 1):
    if band.broken(k).amount > BROKEN_MOST: kept = k
  if not ask.isAbove:
    proofs.setLen guides.len
    for k in 1..<kept:
      proofs[k] = band.isClear(k)
      if not proofs[k]: break
  for k in countdown(kept - 1, 1):
    if not proofs[k]: kept = k

  # Read what is kept, and whether nothing blocks it.
  result = Route(
    ask: ask, who: who, cost: band.uneasy / float(guides.len), gap: Inf,
    guides: guides[0..<kept], poses: band.poses[0..<kept])
  var is_clear = kept >= 2
  for k in 0..<kept:
    let (amount, worst) = band.broken(k)
    if amount > result.broken: (result.broken, result.worst) = (amount, worst)
    if k == 0: continue
    is_clear = is_clear and proofs[k]
    result.gap = min(result.gap, band.clearance(k).gap)
    result.stride = max(result.stride, stride(band.poses[k-1], band.poses[k]))
  result.is_kept = is_clear and result.broken <= BROKEN_MOST and
    figure.countWrong(ask, result.poses, who, step) == 0
  result.is_whole = result.is_kept and kept == count + 1
  if not result.is_kept: result.cost += UNKEPT


proc walkedOver(ask: Ask; who: Dancer; amount: float; coarse, n: int): Route =
  ## Walk turn under connections held above, laid whole from its `n`-th seed (`walk`).
  let
    count = countMoments(amount, coarse)
    step = amount / float(count)
    pieces = count div coarse
  var
    desk: Desk
    figure = initFigure(ask.hold)
    band = initBand(Contact(hold: ask.hold))
    poses: seq[Pose]
  band.is_split = true
  if ask.hold.isTwo:
    let laid =
      desk.strung(figure, ask, who, step * float(coarse div CARRIES), pieces * CARRIES, n)
    if laid.isNone: return Route(ask: ask, who: who, cost: Inf, weighed: desk.weighed)
    for k in 0..pieces: poses.add laid.get[k*CARRIES]
  else:
    # One pair crosses nothing, so it is laid out at each moment as if it stood there.
    for k in 0..pieces:
      let asked = ask.turnedBy(who, step * float(k * coarse))
      poses.add laid(asked, layout(asked, LAYOUTS_OVER[n]))
  for k, pose in poses: band.lay(ask.turnedBy(who, step * float(k * coarse)).guide, pose)
  if ask.hold.isTwo:
    # Hold each end that is whole half turn where couple stand still: turn joins two states.
    #   Still is one on side of head where arms arrive: another would lie through something.
    for k in [0, pieces]:
      let asked = ask.turnedBy(who, step * float(k * coarse))
      if not asked.isHalf: continue
      let settled = desk.settle(figure, asked.guide, poses[k], poses[k])
      figure.place(asked.turned, settled.pose)
      if not settled.is_standing or not figure.isState(asked): continue
      band.poses[k] = settled.pose
      if k == 0: band.is_free_first = false else: band.is_free_last = false
  for (pull, steps) in PULLS_OVER:
    band.pull = pull / float(coarse)
    discard band.relax(steps)
  result = band.finish(figure, ask, who, step, coarse, count)
  result.weighed = band.weighed + desk.weighed


proc walkedRound(
  desk: var Desk; ask: Ask; who: Dancer; amount: float; coarse: int; starts: seq[Pose]
): Route =
  ## Walk turn that winds connection round body, carried on from each pose it may start from.
  ##   Best of coarse bands is then filled in, and relaxed (`finish`).
  let
    count = countMoments(amount, coarse)
    step = amount / float(count)
  var
    figure = initFigure(ask.hold)
    bands: seq[Ranked]
    weighed = 0
  for start in starts:
    # Carry pose on by each moment, and lay every `coarse`th.
    let carried = desk.carry(figure, ask, who, step, start, 0, count)
    var band = initBand(Contact(hold: ask.hold))
    band.lay(ask.guide, start)
    for k in countup(coarse, carried.len, coarse):
      band.lay(ask.turnedBy(who, step * float(k)).guide, carried[k-1])
    if band.poses.len < 2: continue

    # Let band go, weigh what comes of it, and keep it in order.
    var
      eased: Eased
      stride_most = 0.0
      is_clear = true
    for (pull, steps) in PULLS:
      band.pull = pull / float(coarse)
      eased = band.relax(steps)
    for k in 1..band.poses.high:
      stride_most = max(stride_most, stride(band.poses[k-1], band.poses[k]))
      is_clear = is_clear and band.isClear(k)
    var cost = eased.cost / float(band.poses.len) + (if is_clear: 0.0 else: TOUCHED)
    cost += max(0.0, eased.broken - BROKEN_MOST) + STRIDE_WEIGHT * stride_most * stride_most
    cost -= FURTHER * float(band.poses.len)
    bands.add (band, cost)
    for i in countdown(bands.high, 1):
      if bands[i].cost < bands[i-1].cost: swap(bands[i], bands[i-1])

  # Finish each, best first, until one goes as far as it was laid.
  result = Route(ask: ask, who: who, cost: Inf)
  for (laid, _) in bands.mitems:
    let
      most = laid.poses.high * coarse + 1
      route = laid.finish(figure, ask, who, step, coarse, count)
    if route.isBetter(result): result = route
    if result.is_kept and result.poses.len == most: break
  for (laid, _) in bands: weighed += laid.weighed
  result.weighed = weighed + desk.weighed


proc walk*(ask: Ask, who: Dancer, amount: float): Route =
  ## Turn one dancer by `amount` from where ask has them, by easiest route that nothing blocks.
  ##   Route ends short where arms run out, and `is_whole` then says no.
  ##   Least search that may do is made first, and wider one only where it finds no route.
  ##   Connection that winds round body is searched wide at once, as how far it goes is asked.
  var weighed = 0
  result.cost = Inf
  if ask.isAbove:
    let is_swan = ask.isSwanSame or ask.turnedBy(who, amount).isSwanSame
    for (coarse, n) in (if is_swan: SEARCHES_SWAN else: SEARCHES_OVER):
      let route = walkedOver(ask, who, amount, coarse, n)
      weighed += route.weighed
      if route.isBetter(result): result = route
      if result.is_whole: break
  else:
    for (coarse, starts) in SEARCHES_ROUND:
      var
        desk: Desk
        figure = initFigure(ask.hold)
      let
        poses = desk.stills(figure, ask, starts).mapIt(it.pose)
        route = desk.walkedRound(ask, who, amount, coarse, poses)
      weighed += route.weighed
      if route.isBetter(result): result = route
      if result.is_whole: break
  result.weighed = weighed


proc walk*(ask: Ask; who: Dancer; amount: float; starts: seq[Pose]): Route =
  ## Turn one dancer by `amount` from poses that caller has, easiest first, as far as arms allow.
  ##   Connection is wound already there, as no still laid from nothing would have it (`states`).
  ##   Second search takes fewer of them, and is made only where first one ends short.
  result.cost = Inf
  var weighed = 0
  for (coarse, most) in SEARCHES_ROUND:
    var desk: Desk
    let route =
      desk.walkedRound(ask, who, amount, coarse, starts[0..<min(starts.len, most)])
    weighed += route.weighed
    if route.isBetter(result): result = route
    if result.is_whole: break
  result.weighed = weighed
