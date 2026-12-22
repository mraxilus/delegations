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
##   Pull is measured in room, since both weigh same: body that turns moves elbow 1.4 mm off line.
##
##   Hot path: one step of band weighs and factors each moment once.
##     Constant: 34 columns of 35 numbers for each moment, and 34 columns each one touches.
##     Linear: moments.
##     Allocates nothing past band itself, which is kept.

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
    tried: seq[Pose]
    places, places_tried: seq[Places]  ## Hold where every spot stands at each moment.
    is_clear: seq[bool]  ## Say of each moment whether stretch from last one is proved clear.
    factor: seq[float32]
      ## Hold curve, then its factor, column by column, each `SIZE + 1` long.
      ##   Half as wide as rest, so twice as many go through at once: step is only sought here,
      ##     and what it leads to is weighed at full width.
    rise: seq[float32]  ## Hold slope, and then step, as one run of numbers.
    ups: seq[Pose]  ## Hold right side, carried along band.
    damping, uneasy, uneasy_next: seq[float]  ## Hold damping and cost of each moment.
    desk: Desk
    pull*: float  ## Weigh each metre point moves between two moments.
    is_free_first*, is_free_last*: bool  ## Say whether end may move from where it was laid.
    is_guarded*: bool  ## Say whether stretch proved clear is kept so, at cost of proof each step.
    weighed*: int  ## Count poses weighed, for whoever measures cost.

const  #  Weigh pull of band, and bound its steps.
  PULL* = 1.6  ## Weigh each metre point moves between two moments.
  WIDTH = SIZE + 1  ## Count numbers of one column of factor.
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
  clearance(band.figures[band.worn[i]], band.places[i-1], band.places[i])


func broken*(band: Band, i: int): tuple[amount: float, worst: Limit] =
  ## Read worst miss of any limit at one moment, and which limit it is.
  (band.now[i].broken, band.now[i].worst)


func isClear(band: Band, places: seq[Places], i: int): bool =
  ## Decide whether nothing meets anything from last moment to this one.
  clearance(band.figures[band.worn[i]], places[i-1], places[i]).is_clear


proc sum(
  band: Band, poses: seq[Pose], equations: seq[Equations], uneasy: var seq[float]
): Eased =
  ## Add up what every moment costs and pull between each two.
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
    into[i].weigh(figure, band.guides[i], poses[i], poses[i], 0.0)
    places[i] = figure.places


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


proc subtract(factor: var seq[float32]; onto, source, count: int; share: float32) {.inline.} =
  ## Take share of one run of numbers off another; two runs never overlap.
  ##   Plain pointers let C compiler do several at once: it cannot know that two runs stay apart.
  let
    to = cast[ptr UncheckedArray[float32]](addr factor[onto])
    since = cast[ptr UncheckedArray[float32]](addr factor[source])
  for m in 0..<count: to[m] -= share * since[m]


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
      for k in SIZE - c ..< SIZE: band.factor[column+k] = 0'f32
      band.factor[column+SIZE] = if i < last: float32(-pull[c]) else: 0'f32
      band.factor[column] = float32(
        here.curve[c*SIZE+c] * (1.0 + damping) + damping * 1e-2 + 1e-7 + ends * pull[c])
      if is_held: band.factor[column] += 1e9'f32
      var slope = here.slope[c]
      if i > 0: slope += pull[c] * (band.poses[i][c] - band.poses[i-1][c])
      if i < last: slope += pull[c] * (band.poses[i][c] - band.poses[i+1][c])
      band.rise[i*SIZE+c] = float32(slope)

  # Factor column by column, and carry slope along.
  for j in 0..<count:
    let source = j * WIDTH
    if band.factor[source] <= 0'f32: return false
    let scale = 1'f32 / sqrt(band.factor[source])
    for k in 0..SIZE: band.factor[source+k] *= scale
    let moved = band.rise[j] * scale
    band.rise[j] = moved
    for k in 1..min(SIZE, count - 1 - j):
      let share = band.factor[source+k]
      if share == 0'f32: continue
      band.rise[j+k] -= share * moved
      band.factor.subtract(onto = (j + k) * WIDTH, source = source + k, WIDTH - k, share)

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


proc relax*(band: var Band, steps_most = STEPS_BAND): Eased =
  ## Let band go until nothing eases it further, and say how uneasy it is and what it breaks.
  ##   Each moment keeps damping of its own, since one moment in trouble would hold back all.
  let count = band.poses.len
  band.now.setLen count
  band.next.setLen count
  band.factor.setLen count * SIZE * WIDTH
  band.rise.setLen count * SIZE
  band.ups.setLen count
  band.tried.setLen count
  band.uneasy.setLen count
  band.uneasy_next.setLen count
  band.damping.setLen count
  for i in 0..<count: band.damping[i] = 1e-3
  band.places.setLen count
  band.places_tried.setLen count
  band.is_clear.setLen count
  band.weigh(band.poses, band.now, band.places)
  result = band.sum(band.poses, band.now, band.uneasy)
  if band.is_guarded:
    for i in 1..<count: band.is_clear[i] = band.isClear(band.places, i)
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
    let
      held = if band.is_guarded: band.hold else: 0
      tried = band.sum(band.tried, band.next, band.uneasy_next)
    for i in 0..<count:
      let is_worse = band.uneasy_next[i] > band.uneasy[i] * (1.0 + 1e-6) + 1e-7
      band.damping[i] = clamp(band.damping[i] * (if is_worse: 8.0 else: 0.3), 1e-7, 1e7)
    if tried.cost < result.cost:
      let gain = result.cost - tried.cost
      swap(band.poses, band.tried)
      swap(band.now, band.next)
      swap(band.places, band.places_tried)
      if band.is_guarded:
        for i in 1..<count:
          if not band.is_clear[i]: band.is_clear[i] = band.isClear(band.places, i)
      swap(band.uneasy, band.uneasy_next)
      result = tried
      refused = 0
      let is_done = held == 0 and gain < GAIN_BAND * result.cost and result.broken < 0.8
      if is_done and not is_short: break
    else:
      inc refused
      if refused > 12: break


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
