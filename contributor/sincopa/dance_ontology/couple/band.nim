## Settle whole motion at once, as elastic band through every moment of it.
##
##   Band holds pose of each moment, and pulls each point toward where it stands one moment on.
##     So motion is even and passes from one way of holding arms to other without jump.
##     Rejected: settle moment after moment.  Each then falls to nearest easy pose.
##       Arms arrive where next moment has none near, and snap to it.
##   Moment touches moment before and after it alone, so curve of whole band is narrow.
##     It is nought further than 34 below its diagonal, and work goes with moments, not their cube.
##   Guarded band keeps clear what was clear: step that would close stretch is taken back.
##     So band laid clear is clear when it is done.
##   Band may split its step (`is_split`): moment made worse stays, and rest moves on without it.
##     Cost: it settles elsewhere, so dance whose score was read before this keeps whole steps.
##   Moment feels only what it stands in, so stretch may go through part that neither end touches.
##     Such stretch is watched: gaps half way are weighed too, and push both its ends.
##     Few moments in trouble are then mended alone, between neighbours that stay (`mend`).
##   Pull is measured in room, since both weigh same: body that turns moves elbow 1.4 mm off line.
##
##   Hot path: one step of band weighs and factors each moment once.
##     Constant: 34 columns of 35 numbers for each moment, and 34 columns each one touches.
##     Linear: moments, and 26 KB written for each, so band of turn outgrows cache of 2 MB.
##     Allocates nothing past band itself, which is kept, but two marks for each moment if guarded.

{.experimental: "strictFuncs".}

import std/[importutils, math]

import ./[ask, clear, figure]
import ./settle {.all.}


privateAccess(Equations)  # Equations of one moment are blocks of band.


type  #  Define band.
  Eased* = object  ## Define what relaxing gives.
    cost*: float  ## Hold what every moment costs, and pull between them.
    broken*: float  ## Hold worst miss of any limit, where one is as far as it may give.
    worst*: Limit

  Band* = object  ## Define motion under way: pose, guide and equations of each moment.
    figures*: seq[Figure]  ## Hold couple in each contact motion passes through.
    worn*: seq[int]  ## Name figure of each moment.
    poses*: seq[Pose]
    guides*: seq[Guide]
    now*, next: seq[Equations]
    middles, middles_next: seq[Equations]  ## Hold gaps half way along each stretch watched.
    is_watched*: seq[bool]
      ## Say of each moment whether gaps are weighed half way from last one to it too.
      ##   Moment sees no part that its stretch alone goes through, so band never leaves it else.
    tried: seq[Pose]
    rooms, rooms_middle: seq[Rooms]
      ## Hold which pairs cannot meet yet, at each moment and half way from last one to it.
    places, places_tried: seq[Places]  ## Hold where every spot stands at each moment.
    is_clear: seq[bool]  ## Say of each moment whether stretch from last one is proved clear.
    factor: seq[float32]
      ## Hold curve, then its factor, column by column, each `WIDTH` long.
      ##   Half as wide as rest, so twice as many go through at once: step is only sought here,
      ##     and what it leads to is weighed at full width.
    rise: seq[float32]  ## Hold slope, and then step, as one run of numbers.
    ups: seq[Pose]  ## Hold right side, carried along band.
    damping, uneasy, uneasy_next: seq[float]  ## Hold damping and cost of each moment.
    desk: Desk
    pull*: float  ## Weigh each metre point moves between two moments.
    is_free_first*, is_free_last*: bool  ## Say whether end may move from where it was laid.
    is_split*: bool
      ## Say whether moment that its step makes worse is taken back alone, while rest still moves.
      ##   Otherwise whole step is refused, as dance has it: its score was read with band so.
    is_guarded*: bool  ## Say whether stretch proved clear is kept so, at cost of proof each step.
    weighed*: int  ## Count poses weighed, for whoever measures cost.

const  #  Weigh pull of band, and bound its steps.
  PULL* = 1.6  ## Weigh each metre point moves between two moments.
  SHARE_WAIST = 0.3  ## Weigh each radian waist turns by this share of that.
  STEP_BAND = 0.08  ## Move no point further than this in one step.
  STEPS_BAND* = 80
  GAIN_BAND = 1e-3  ## Stop once step gains less than this share of cost.


func weights(pull: float): Pose =
  ## Read weight of band at each freedom, squared.
  for q in 0..<SIZE: result[q] = pull * pull
  for who in Dancer: result[who.waist] = result[who.waist] * SHARE_WAIST * SHARE_WAIST


func clearance*(band: Band, i: int): Clearance =
  ## Prove stretch from last moment to this one clear, or show where it is not.
  clearance(band.figures[band.worn[i]], band.rooms[i], band.places[i-1], band.places[i])


func broken*(band: Band, i: int): tuple[amount: float, worst: Limit] =
  ## Read worst miss of any limit at one moment, and which limit it is.
  (band.now[i].broken, band.now[i].worst)


func isClear(band: Band, places: seq[Places], i: int): bool =
  ## Decide whether nothing meets anything from last moment to this one.
  isClear(band.figures[band.worn[i]], band.rooms[i], places[i-1], places[i])


func isClear*(band: Band, i: int): bool = band.isClear(band.places, i)
  ## Decide whether nothing meets anything from last moment to this one, as band lies.


proc sum(
  band: Band; poses: seq[Pose]; equations, middles: seq[Equations]; uneasy: var seq[float]
): Eased =
  ## Add up what every moment costs, pull between each two, and gaps half way where watched.
  let pull = weights(band.pull)
  for i in 0..<poses.len:
    template into: untyped = equations
      ## Alias equations.
    result.cost += into[i].cost
    uneasy[i] = into[i].cost
    if into[i].broken > result.broken:
      result.broken = into[i].broken
      result.worst = into[i].worst
    if i == 0: continue
    var pulled = 0.0
    for q in 0..<SIZE:
      let apart = poses[i][q] - poses[i-1][q]
      pulled += pull[q] * apart * apart
    if band.is_watched[i]: pulled += middles[i].cost
    result.cost += pulled
    uneasy[i] += 0.5 * pulled
    uneasy[i-1] += 0.5 * pulled


proc weigh(
  band: var Band; poses: seq[Pose]; into: var seq[Equations]; places: var seq[Places]
) =
  ## Weigh every moment, and keep where its spots stand.
  band.weighed += poses.len
  for i in 0..<poses.len:
    template figure: untyped = band.figures[band.worn[i]]
      ## Alias figure couple wear, since `let` of object copies it.
    into[i].weigh(figure, band.rooms[i], band.guides[i], poses[i], poses[i], 0.0)
    places[i] = figure.places


proc weighMiddles(band: var Band; poses: seq[Pose]; into: var seq[Equations]) =
  ## Weigh gaps half way along each stretch that is watched.
  for i in 1..<poses.len:
    if not band.is_watched[i]: continue
    inc band.weighed
    into[i].weighMiddle(
      band.figures[band.worn[i]], band.rooms_middle[i], band.guides[i-1], band.guides[i],
      poses[i-1], poses[i])


proc hold(band: var Band): int =
  ## Take back each moment whose step would close stretch that was clear, and count them.
  ##   Moment taken back stands as before, so its neighbours are asked again, until none is left.
  ##     It ends, since band with every moment taken back is band that was.
  var
    is_held = newSeq[bool](band.poses.len)
    is_asked = newSeq[bool](band.poses.len)
    is_done = false
  while not is_done:
    is_done = true
    for i in 1..<band.poses.len:
      if is_asked[i] or not band.is_clear[i]: continue
      is_asked[i] = true
      if band.isClear(band.places_tried, i): continue
      for at in [i - 1, i]:
        if is_held[at]: continue
        is_held[at] = true
        inc result
        band.tried[at] = band.poses[at]
        band.next[at] = band.now[at]
        band.places_tried[at] = band.places[at]
        band.damping[at] = min(1e7, band.damping[at] * 30.0)
        if at > 0: is_asked[at] = false
        if at < band.poses.high: is_asked[at+1] = false
      is_done = false


func isWorse(band: Band, i: int): bool =
  ## Say whether moment is uneasier for step just tried, with its share of pull.
  band.uneasy_next[i] > band.uneasy[i] * (1.0 + 1e-6) + 1e-7


func damp(band: var Band) =
  ## Step each moment shorter next where this step made it worse, and further where it did not.
  for i in 0..<band.poses.len:
    band.damping[i] = clamp(band.damping[i] * (if band.isWorse(i): 8.0 else: 0.3), 1e-7, 1e7)


func takeBack(band: var Band) =
  ## Take back each moment that its step made worse, while rest of band still moves.
  ##   Step sees no part that is near and not yet too near, so some moment often lands in one.
  ##     Rejected: refuse whole step for it.  Three steps in four were refused so (2026-12-24).
  for i in 0..<band.poses.len:
    if not band.isWorse(i) or band.next[i].cost <= band.now[i].cost: continue
    band.tried[i] = band.poses[i]
    band.next[i] = band.now[i]
    band.places_tried[i] = band.places[i]


proc step(band: var Band): bool =
  ## Find damped step of whole band, and leave it in `ups`.
  ##   Curve of whole band is zero further than `SIZE` below its diagonal, and stays so factored.
  ##     So column of factor is `SIZE + 1` numbers, and touches `SIZE` columns after it.
  let
    last = band.poses.high
    pull = weights(band.pull)

  # Gather curve and slope: moment's own, and pull of both neighbours.
  let count = (last + 1) * SIZE
  for i in 0..last:
    template here: untyped = band.now[i]
      ## Alias equations, since `let` of object copies them.
    let
      damping = band.damping[i]
      ends = float(i > 0) + float(i < last)
      is_held = (i == 0 and not band.is_free_first) or (i == last and not band.is_free_last)
    for c in 0..<SIZE:
      let column = (i * SIZE + c) * WIDTH
      for r in c + 1 ..< SIZE: band.factor[column+r-c] = float32(here.curve[r*SIZE+c])
      for k in SIZE - c ..< WIDTH: band.factor[column+k] = 0'f32
      band.factor[column+SIZE] = if i < last: float32(-pull[c]) else: 0'f32
      band.factor[column] = float32(
        here.curve[c*SIZE+c] * (1.0 + damping) + damping * 1e-2 + 1e-7 + ends * pull[c])
      if is_held: band.factor[column] += 1e9'f32
      var slope = here.slope[c]
      if i > 0: slope += pull[c] * (band.poses[i][c] - band.poses[i-1][c])
      if i < last: slope += pull[c] * (band.poses[i][c] - band.poses[i+1][c])
      band.rise[i*SIZE+c] = float32(slope)

  # Add gaps half way along stretches watched, shared by two moments that move them.
  #   Half of curve each is more than both together ask, so step never overshoots for them.
  #     It also keeps two moments apart in curve, so band is as narrow as before.
  for i in 1..last:
    if not band.is_watched[i]: continue
    for at in [i - 1, i]:
      for c in 0..<SIZE:
        let column = (at * SIZE + c) * WIDTH
        for r in c..<SIZE:
          band.factor[column+r-c] += float32(0.5 * band.middles[i].curve[r*SIZE+c])
        band.rise[at*SIZE+c] += float32(0.5 * band.middles[i].slope[c])

  if not band.factor.toOpenArray(0, count * WIDTH - 1).eliminate(band.rise, count): return false

  # Walk back.
  for j in countdown(count - 1, 0):
    let source = j * WIDTH
    var sum = band.rise[j]
    for k in 1..min(SIZE, count - 1 - j): sum -= band.factor[source+k] * band.rise[j+k]
    band.rise[j] = sum / band.factor[source]
    band.ups[j div SIZE][j mod SIZE] = float(band.rise[j])
  true


proc refine*(band: var Band, guides: seq[Guide]) =
  ## Put new moments evenly between those that stand, one guide for each moment there will be.
  ##   They lie on smooth curve through those (Catmull and Rom's), as arms swing on arcs.
  ##     On straight lines elbow 0.35 m out would fall 3 mm short between moments 14 degrees apart.
  ##   Every moment wears first figure, as in turn, where contact never changes.
  ##   Pull is by moment, so it is raised as moments come closer.
  let
    count = guides.high
    count_prev = band.poses.high
  var poses = newSeq[Pose](count + 1)
  for i in 0..count:
    let
      at = float(i) * float(count_prev) / float(count)
      here = min(count_prev - 1, int(at))
      (before, next, after) = (max(0, here - 1), here + 1, min(count_prev, here + 2))
      s = at - float(here)
      (s2, s3) = (s * s, s * s * s)
    for q in 0..<SIZE:
      template pose(k: int): float = band.poses[k][q]
        ## Read freedom at one moment that stands.
      poses[i][q] = pose(here) + 0.5 * (
        (pose(next) - pose(before)) * s +
        (2.0 * pose(before) - 5.0 * pose(here) + 4.0 * pose(next) - pose(after)) * s2 +
        (3.0 * (pose(here) - pose(next)) + pose(after) - pose(before)) * s3)
  band.poses = poses
  band.guides = guides
  band.pull = band.pull * float(count) / float(count_prev)
  band.worn = newSeq[int](count + 1)
  band.is_watched = newSeq[bool](count + 1)


func renew[T](run: var seq[T], count: int) =
  ## Give run so many places, each of which is written before it is read.
  ##   Neither old values nor noughts are written there first: whole band outgrows cache,
  ##     and half of all that went past it was noughts (2026-12-24).
  run.setLenUninit 0
  run.setLenUninit count


proc relax*(band: var Band, steps_most: int = STEPS_BAND, is_brief = false): Eased =
  ## Let band go until nothing eases it further, and say how uneasy it is and what it breaks.
  ##   Guarded band that is `is_brief` stops as soon as it is clear and keeps every limit.
  ##   Each moment keeps damping of its own, since one moment in trouble would hold back all.
  let count = band.poses.len
  band.is_watched.setLen count
  let is_watching = true in band.is_watched
  band.now.renew count
  band.next.renew count
  band.factor.renew count * SIZE * WIDTH
  band.rise.renew count * SIZE
  band.ups.renew count
  band.tried.renew count
  band.uneasy.renew count
  band.uneasy_next.renew count
  band.damping.renew count
  for i in 0..<count: band.damping[i] = 1e-3
  band.places.renew count
  band.places_tried.renew count
  band.is_clear.setLen count
  band.rooms.setLen count
  if is_watching:
    band.middles.renew count
    band.middles_next.renew count
    band.rooms_middle.setLen count
  band.weigh(band.poses, band.now, band.places)
  band.weighMiddles(band.poses, band.middles)
  result = band.sum(band.poses, band.now, band.middles, band.uneasy)
  if band.is_guarded:
    for i in 1..<count: band.is_clear[i] = band.isClear(i)
  var refused = 0
  for _ in 1..steps_most:
    if not band.step:
      for i in 0..<count: band.damping[i] = band.damping[i] * 10.0 + 1e-6
      continue
    var is_short = false
    for i in 0..<count:
      var furthest = 0.0
      for q in 0..<SIZE: furthest = max(furthest, abs(band.ups[i][q]))
      let scale = min(1.0, STEP_BAND / max(furthest, 1e-12))
      if scale < 1.0: is_short = true
      for q in 0..<SIZE: band.tried[i][q] = band.poses[i][q] - scale * band.ups[i][q]
    band.weigh(band.tried, band.next, band.places_tried)
    band.weighMiddles(band.tried, band.middles_next)

    # Take back what may not stand: guard comes last, since moment taken back moves its stretches.
    var
      tried: Eased
      held = 0
    if band.is_split:
      discard band.sum(band.tried, band.next, band.middles_next, band.uneasy_next)
      band.damp
      band.takeBack
    if band.is_guarded: held = band.hold
    if band.is_split: band.weighMiddles(band.tried, band.middles_next)
    tried = band.sum(band.tried, band.next, band.middles_next, band.uneasy_next)
    if not band.is_split: band.damp
    if tried.cost < result.cost:
      let gain = result.cost - tried.cost
      swap(band.poses, band.tried)
      swap(band.now, band.next)
      swap(band.middles, band.middles_next)
      swap(band.places, band.places_tried)
      if band.is_guarded:
        for i in 1..<count:
          if not band.is_clear[i]: band.is_clear[i] = band.isClear(i)
      swap(band.uneasy, band.uneasy_next)
      result = tried
      refused = 0
      let is_done = held == 0 and gain < GAIN_BAND * result.cost and result.broken < 0.8
      if is_done and not is_short: break
      let is_clear_all = false notin band.is_clear.toOpenArray(1, count - 1)
      if is_brief and is_clear_all and result.broken < 0.8: break
    else:
      inc refused
      if refused > 12: break


proc mend*(band: var Band; first, last, steps_most: int) =
  ## Relax few moments alone, guarded, between neighbours that stay, and leave rest of band.
  ##   So few moments in trouble cost their own number, and not that of whole band.
  ##   Band has to be relaxed once before, and moments past `first` and `last` stay where they are.
  let (from_at, to_at) = (max(0, first - 1), min(band.poses.high, last + 1))
  var part = Band(
    figures: band.figures,
    worn: band.worn[from_at..to_at],
    poses: band.poses[from_at..to_at],
    guides: band.guides[from_at..to_at],
    is_watched: band.is_watched[from_at..to_at],
    pull: band.pull,
    is_free_first: from_at == 0 and first == 0 and band.is_free_first,
    is_free_last: to_at == band.poses.high and last == to_at and band.is_free_last,
    is_split: band.is_split,
    is_guarded: true,
  )
  discard part.relax(steps_most, is_brief = true)
  band.weighed += part.weighed
  for i in from_at..to_at:
    band.poses[i] = part.poses[i-from_at]
    band.now[i] = part.now[i-from_at]
    band.places[i] = part.places[i-from_at]


func uneasy*(band: Band): float =
  ## Add up what every moment costs, and pull between each two, as band lies.
  let pull = weights(band.pull)
  for i in 0..band.poses.high:
    result += band.now[i].cost
    if i == 0: continue
    for q in 0..<SIZE:
      let apart = band.poses[i][q] - band.poses[i-1][q]
      result += pull[q] * apart * apart


func initBand*(contact: Contact, stature: array[Dancer, float] = [1.0, 1.0]): Band =
  ## Build band for one contact, with nothing laid on it yet.
  Band(
    figures: @[initFigure(contact, stature)],
    pull: PULL,
    is_free_first: true,
    is_free_last: true,
  )


func lay*(band: var Band, guide: Guide, pose: Pose, worn = 0) =
  ## Lay one more moment on band.
  band.guides.add guide
  band.poses.add pose
  band.worn.add worn
