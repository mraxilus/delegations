## Settle couple into nearest pose that keeps every limit, and is easiest there.
##
##   Pose is found by least squares: each limit and each comfort is one miss, squared and weighed.
##     Each miss knows its slope, so one step moves every point at once toward where all agree.
##       That is Gauss-Newton step, damped as Levenberg and Marquardt damp it.
##     Rejected: rigid body engine that rings down to rest, and search that tries each freedom.
##       `simulation/` does both.
##   What must hold is weighed `FIRM` against comfort of about one.
##     Firmer walls bend each step they are crossed by, and solver then creeps along them.
##       At 100, one moment of two joined hands took half again as many steps, on prototype.
##     Cost: limit gives way by hair, so `GIVE` says how much, and margins are set over it.
##   Two marks stand for each joint: margin inside its end, which must hold, and ease before that.
##   Pose that breaks nothing is `is_standing`; any other is given too, and caller has to ask.
##
##   Hot path: `weigh` runs once for each step.
##     Constant: 60 spots, four arms, and room of each of 370 pairs (`clear.Rooms`).
##     Linear: one ball for each pair whose room is spent, and 90 products for each that is near.
##     Then one factoring of 34 by 34, four columns at once.
##     Allocates nothing.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./[ask, clear, figure, limits]


const  #  Lay out factor.
  WIDTH = 48  ## Count numbers of one column: `SIZE + 1`, and noughts past them.
  LANES = 4  ## Count numbers that go through at once.


type  #  Define limits, equations of one step, what they are gathered in, and what settling gives.
  Limit* {.pure.} = enum  ## Define what must hold in every pose.
    Length, Bend, Reach, Roll, Wrist, Elbows, Waist, Neck, Leg, Gap

  Row = object  ## Define slope of one miss, by points and by first four freedoms.
    bound: int
    points: array[6, int]
    slopes: array[6, Vector]
    others: array[POINTS, float]

  Equations* = object  ## Define sum of squares about one pose: its slope and its curve.
    curve: array[SIZE * SIZE, float]  ## Hold lower half alone, row by row.
    slope: Pose
    cost: float
    broken*: float  ## Hold worst miss of what must hold, in units of its give.
    worst*: Limit  ## Name limit that misses so.

  Desk* = object  ## Define scratch of one solver, so that settling allocates nothing.
    now*, next: Equations
    factor: array[SIZE * WIDTH, float]
    rise: Pose
    rooms: Rooms
    weighed*: int  ## Count poses weighed, for whoever measures cost.

  Settled* = object  ## Define what settling gives.
    pose*: Pose
    cost*: float  ## Say how uneasy pose is: comfort alone, where it stands.
    is_standing*: bool  ## Say whether every limit holds.

const  #  Weigh limits and comforts, and bound steps.
  FIRM = 25.0  ## Weigh length or gap, for each metre missed.
  FIRM_TOUCH = 80.0
    ## Weigh gap of hand that rests, since so little of it may give.
    ##   Hand is straight, so middle of it dips into round back unless heel of it is held off.
  FIRM_TURN = 15.0  ## Weigh joint past its margin, for each radian.
  FIRM_GUIDE = 5.0  ## Weigh grip past its height or its lead, for each metre: wish and no limit.
  FIRM_PLACE = 3.0  ## Weigh follow off place that score gives, for each metre.
  GIVE* = 0.003  ## Let length miss by this many metres.
  GIVE_GAP = 0.008  ## Let gap miss by this many metres; `GAP_SKIN` asks for more than that.
  SHARE_GAP = 0.8  ## Let gap miss by no more than this share of itself, as where hand rests.
  GIVE_TURN* = degToRad(2.0)  ## Let joint miss its margin by this much.
  GIVE_ELBOWS = 0.01  ## Let elbows lose this much of their order.
  DAMPING_FIRST = 1e-4
  DAMPING_MOST = 1e8  ## Give up once steps are damped to nothing.
  STEP_MOST = 0.06  ## Move no point further than this in one step, so none jumps through arm.
  STEPS_MOST* = 60
  STILL = 1e-4  ## Stop once step moves nothing by more than this.
  GAIN_LEAST = 2e-3  ## Stop once step gains less than this share of cost.
  EASE_REACH = degToRad(50.0)  ## Draw upper arm to middle of its reach from this far inside edge.
  EASE_ROLL = degToRad(35.0)  ## Draw roll inward from this far inside its end.
  COS_BEND = cos(BEND_UPPER - MARGIN)
  COS_BEND_EASE = cos(BEND_UPPER - degToRad(35.0))
  COS_WRIST = cos(WRIST_UPPER - MARGIN)
  BEND_SHOWN = degToRad(10.0)  ## Read roll only of elbow bent this far: straight arm shows none.
  COS_SHOWN = cos(BEND_SHOWN)
  ORDER_ELBOWS = 0.03  ## Keep right elbow this far to right of left one (issue 375).
  BESIDE_HEAD = RADIUS_HEAD + 0.03
    ## Ask for grip behind head this far to side of its middle: solver asks, and does not hold.
  BEHIND_HEAD = 0.06  ## Ask it whole from so far behind middle of body, and less nearer to it.
  APART_MOST = 1.2
  CONE_AHEAD = 0.6  ## Keep partner within this slope of straight ahead, so couple never circle.


func initRow(): Row {.noinit.} =
  ## Begin row that nothing moves yet; points past `bound` are never read, so nobody fills them.
  result.bound = 0
  for value in result.others.mitems: value = 0.0


func add(row: var Row, spot: Spot, slope: Vector) =
  ## Add slope at one spot to row, through every freedom spot moves with.
  template addPoint(at: int, share: float) =
    ## Add share of slope to point that starts there, joining what row holds of it.
    block joined:
      for i in 0..<row.bound:
        if row.points[i] != at: continue
        row.slopes[i] = row.slopes[i] + slope * share
        break joined
      row.points[row.bound] = at
      row.slopes[row.bound] = slope * share
      inc row.bound

  if spot.first != NONE: addPoint(spot.first, spot.share_first)
  if spot.second != NONE: addPoint(spot.second, spot.share_second)
  row.others[APART] += slope.y * spot.share_place
  row.others[ASIDE] += slope.x * spot.share_place
  row.others[spot.dancer.waist] += dot(slope, spot.turning)


func note(equations: var Equations, limit: Limit, amount: float) =
  ## Keep worst miss of what must hold, and which limit it is.
  if amount <= equations.broken: return
  equations.broken = amount
  equations.worst = limit


func press(equations: var Equations, row: Row; miss, firm: float) =
  ## Add one weighed miss to sum of squares.
  let weight = firm * firm
  equations.cost += weight * miss * miss
  for i in 0..<row.bound:
    let
      at = row.points[i]
      slope = row.slopes[i] * weight
    equations.slope[at] += slope.x * miss
    equations.slope[at+1] += slope.y * miss
    equations.slope[at+2] += slope.z * miss
    for q in 0..<POINTS:
      let other = row.others[q]
      if other == 0.0: continue
      equations.curve[at*SIZE+q] += slope.x * other
      equations.curve[(at+1)*SIZE+q] += slope.y * other
      equations.curve[(at+2)*SIZE+q] += slope.z * other
    for j in 0..i:
      # Keep to lower half: later point gives row.
      let
        is_later = at >= row.points[j]
        (low, high) = if is_later: (row.points[j], at) else: (at, row.points[j])
        a = if is_later: slope else: row.slopes[j] * weight
        b = if is_later: row.slopes[j] else: row.slopes[i]
      equations.curve[high*SIZE+low] += a.x * b.x
      equations.curve[high*SIZE+low+1] += a.x * b.y
      equations.curve[high*SIZE+low+2] += a.x * b.z
      equations.curve[(high+1)*SIZE+low] += a.y * b.x
      equations.curve[(high+1)*SIZE+low+1] += a.y * b.y
      equations.curve[(high+1)*SIZE+low+2] += a.y * b.z
      equations.curve[(high+2)*SIZE+low] += a.z * b.x
      equations.curve[(high+2)*SIZE+low+1] += a.z * b.y
      equations.curve[(high+2)*SIZE+low+2] += a.z * b.z
  for p in 0..<POINTS:
    let other = row.others[p]
    if other == 0.0: continue
    equations.slope[p] += weight * other * miss
    for q in 0..p: equations.curve[p*SIZE+q] += weight * other * row.others[q]


func pressOne(equations: var Equations, at: int; miss, firm: float) =
  ## Add one weighed miss that one freedom alone moves.
  let weight = firm * firm
  equations.cost += weight * miss * miss
  equations.slope[at] += weight * miss
  equations.curve[at*SIZE+at] += weight


func pressLength(equations: var Equations; a, z: Spot; length, firm: float) =
  ## Press two spots to stand one length apart.
  let
    along = z.at - a.at
    apart = max(norm(along), 1e-9)
    way = along * (1.0 / apart)
  var row = initRow()
  row.add(z, way)
  row.add(a, -way)
  equations.press(row, apart - length, firm)
  if firm == FIRM: equations.note(Limit.Length, abs(apart - length) / GIVE)


func pressDirections(
  equations: var Equations;
  a, b, c: Spot;
  by_first, by_second: Vector;
  lengths: tuple[first, second: float];
  turn, miss, firm: float
) =
  ## Press miss whose slope is by unit directions of two links that meet at `b`.
  ##   `turn` is its slope by waist of dancer whose arm it is, which `a` rides on.
  var row = initRow()
  row.add(b, by_first * (1.0 / lengths.first) - by_second * (1.0 / lengths.second))
  row.add(a, by_first * (-1.0 / lengths.first))
  row.add(c, by_second * (1.0 / lengths.second))
  row.others[a.dancer.waist] += turn
  equations.press(row, miss, firm)


func weighArm(
  equations: var Equations;
  figure: Figure;
  guide: Guide;
  arm: Arm;
) =
  ## Weigh one arm: its lengths, its joints against their ends, and how it hangs or holds.
  ##   Kept whole past sixty lines: its terms share links and frame, read once at its top.
  template shoulder: untyped = figure.spots[figure.capsules[SPOTS_ARM*ord(arm)].a]
    ## Alias shoulder, since `let` of object copies it.
  template elbow: untyped = figure.spots[figure.capsules[SPOTS_ARM*ord(arm)].z]
    ## Alias elbow.
  template wrist: untyped = figure.spots[figure.capsules[SPOTS_ARM*ord(arm)+1].z]
    ## Alias wrist.
  template tip: untyped = figure.spots[figure.capsules[SPOTS_ARM*ord(arm)+2].z]
    ## Alias end of hand.

  let
    (right, fore, up) = (
      figure.chests[arm.dancer].right, figure.chests[arm.dancer].fore, figure.chests[arm.dancer].up)
    hand = arm.hand
    size = figure.stature[arm.dancer]
    links = (first: UPPER * size, second: FORE * size)
    upper = (elbow.at - shoulder.at) * (1.0 / links.first)
    forearm = (wrist.at - elbow.at) * (1.0 / links.second)
    bend = dot(upper, forearm)
    comfort = 1.0 - guide.told[arm]
      # Say how far comfort draws shoulder and elbow: score that tells where arm is needs no guess.

  # Keep constants where no wider margin is asked, so that dance settles to last bit as it did.
  let
    margin = MARGIN + guide.wider
    (cos_bend, cos_wrist) =
      if guide.wider == 0.0 or guide.is_folded[arm]: (COS_BEND, COS_WRIST)
      else: (cos(BEND_UPPER - margin), cos(WRIST_UPPER - margin))

  # Turn directions into chest's terms and back, by templates: nested routines would allocate.
  template toChest(v: Vector): Vector =
    ## Read direction in chest's terms, left arm in mirror.
    let direction = v
    (dot(direction, right) * hand, dot(direction, fore), dot(direction, up))

  template toRoom(v: Vector): Vector =
    ## Read direction in chest's terms back into room.
    right * (v.x * hand) + fore * v.y + up * v.z

  # Hold links to their lengths, and elbow short of its end.
  equations.pressLength(shoulder, elbow, links.first, FIRM)
  equations.pressLength(elbow, wrist, links.second, FIRM)
  for (mark, firm) in [(cos_bend, FIRM_TURN), (COS_BEND_EASE, 0.6 * comfort)]:
    if bend >= mark: continue
    equations.pressDirections(
      shoulder, elbow, wrist, forearm - upper * bend, upper - forearm * bend, links, 0.0,
      bend - mark, firm)
    if firm == FIRM_TURN: equations.note(Limit.Bend, (mark - bend) / GIVE_TURN)

  # Hold shoulder short of its edge and of its roll, and draw it to middle of both.
  let
    upper_unit = upper.unit.get((0.0, 0.0, -1.0)).toChest
    fore_unit = forearm.unit.get((0.0, 0.0, -1.0)).toChest
    reading = reach(upper_unit)
  template byWaist(reading: Reading): float =
    ## Read how reading changes as chest turns under arm that stays: both directions turn back.
    hand * (reading.by_upper.x * upper_unit.y - reading.by_upper.y * upper_unit.x +
            reading.by_fore.x * fore_unit.y - reading.by_fore.y * fore_unit.x)
  for (mark, firm) in [(margin, FIRM_TURN), (EASE_REACH, 0.5 * comfort)]:
    if reading.past + mark <= 0.0: continue
    equations.pressDirections(
      shoulder, elbow, wrist, reading.by_upper.toRoom, (0.0, 0.0, 0.0), links,
      reading.byWaist, reading.past + mark, firm)
    if firm == FIRM_TURN:
      equations.note(Limit.Reach, (reading.past + mark) / GIVE_TURN)
  for (mark, firm) in [(EASE_ROLL, 0.6 * comfort), (margin, FIRM_TURN)]:
    let turned = rollPast(upper_unit, fore_unit, mark)
    if turned.past <= 0.0: break
    equations.pressDirections(
      shoulder, elbow, wrist, turned.by_upper.toRoom, turned.by_fore.toRoom, links,
      turned.byWaist, turned.past, firm)
    if firm == FIRM_TURN: equations.note(Limit.Roll, turned.past / GIVE_TURN)

  # Judge roll by its end too, as `roomJoints` reads it, since sine lets arm bent little pass it.
  if dot(upper_unit, fore_unit) <= COS_SHOWN:
    let inside = rollInside(roll(upper_unit, fore_unit).at, upper_unit).by
    equations.note(Limit.Roll, 1.0 - inside / GIVE_TURN)

  # Hold hand behind own back from climbing it.
  let climbing = climb(upper_unit, fore_unit)
  if climbing.past + margin > 0.0:
    equations.pressDirections(
      shoulder, elbow, wrist, climbing.by_upper.toRoom, climbing.by_fore.toRoom, links,
      climbing.byWaist, climbing.past + margin, FIRM_TURN)
    equations.note(Limit.Roll, (climbing.past + margin) / GIVE_TURN)

  # Let elbow drop, as its own weight has it.
  equations.pressDirections(
    shoulder, elbow, wrist, (0.0, 0.0, 1.0), (0.0, 0.0, 0.0), links, 0.0,
    upper.z + 1.0, 0.12 * comfort)

  # Carry arm where dancers keep it, or where score has it.
  if guide.firm_carry[arm] > 0.0:
    for k in 0..1:
      let
        place = (if k == 0: guide.carry[arm].elbow else: guide.carry[arm].wrist) * size
        want = right * (place.x * hand) + fore * place.y + up * place.z
        turning = fore * (place.x * hand) - right * place.y
        miss = (if k == 0: elbow.at else: wrist.at) - shoulder.at - want
      for axis in 0..2:
        let way: Vector = (float(axis == 0), float(axis == 1), float(axis == 2))
        var row = initRow()
        row.add((if k == 0: elbow else: wrist), way)
        row.add(shoulder, -way)
        row.others[arm.dancer.waist] -= dot(turning, way)
        equations.press(row, dot(miss, way), guide.firm_carry[arm])
  if figure.contact.isFree(arm): return

  # Hold hand to where partner's meets it, and wrist near straight.
  let
    along = tip.at - wrist.at
    depth = max(norm(along), 1e-9)
    palm = along * (1.0 / depth)
    bend_wrist = dot(forearm, palm)
  equations.pressLength(wrist, tip, guide.depth[arm] * size, 2.0)
  let depth_kept = clamp(depth, DEPTH_LEAST * size, DEPTH_MOST * size)
  if depth != depth_kept: equations.pressLength(wrist, tip, depth_kept, FIRM)
  for axis in 0..2:
    let way: Vector = (float(axis == 0), float(axis == 1), float(axis == 2))
    equations.pressDirections(
      elbow, wrist, tip, -way, way, (first: links.second, second: depth), 0.0,
      dot(palm - forearm, way), 0.25)
  if bend_wrist < cos_wrist:
    equations.pressDirections(
      elbow, wrist, tip, palm - forearm * bend_wrist, forearm - palm * bend_wrist,
      (first: links.second, second: depth), 0.0, bend_wrist - cos_wrist, 10.0)
    equations.note(Limit.Wrist, (cos_wrist - bend_wrist) / GIVE_TURN)


func clear(equations: var Equations) =
  ## Clear equations, before pose is weighed.
  ##   Lower half of curve alone, as nothing else is ever read: whole band outgrows cache.
  for r in 0..<SIZE:
    for c in 0..r: equations.curve[r*SIZE+c] = 0.0
  for value in equations.slope.mitems: value = 0.0
  equations.cost = 0.0
  equations.broken = 0.0


func apart(figure: Figure, pair: Pair): float =
  ## Measure gap between balls round two capsules, which gap between capsules never falls under.
  template a: untyped = figure.capsules[pair.a]
    ## Alias first capsule, since `let` of object copies it.
  template z: untyped = figure.capsules[pair.z]
    ## Alias second capsule.
  distance(a.middle, z.middle) - a.reach - z.reach


func pressGap(
  equations: var Equations;
  figure: Figure;
  pair: Pair;
  share_a, share_z: float;
  away: Vector;
  miss, firm: float
) =
  ## Press gap between two parts, at places on each where they are nearest.
  template a: untyped = figure.capsules[pair.a]
    ## Alias first capsule, since `let` of object copies it.
  template z: untyped = figure.capsules[pair.z]
    ## Alias second capsule.
  var row = initRow()
  row.add(figure.spots[a.a], away * (1.0 - share_a))
  row.add(figure.spots[a.z], away * share_a)
  row.add(figure.spots[z.a], away * (share_z - 1.0))
  row.add(figure.spots[z.z], away * -share_z)
  equations.press(row, miss, firm)


func weighGaps(equations: var Equations, rooms: var Rooms, figure: Figure) =
  ## Keep every two parts of couple apart, as they are placed.
  ##   `rooms` says which pairs cannot be too near yet, and those are not measured.
  rooms.moveTo figure
  for i in 0..<figure.bound:
    template pair: untyped = figure.pairs[i]
      ## Alias pair, since `let` of object copies it.
    if pair.is_let or rooms.isFar(i, pair.gap): continue
    if not figure.isNear(pair, pair.gap):
      rooms.put(i, figure.apart(pair))
      continue
    let
      (gap, share_a, share_z, away) = figure.between(pair)
      miss = gap - pair.gap
    rooms.put(i, gap)
    if miss >= 0.0: continue
    equations.pressGap(
      figure, pair, share_a, share_z, away, miss, (if pair.gap < GAP_SKIN: FIRM_TOUCH else: FIRM))
    equations.note(Limit.Gap, -miss / min(GIVE_GAP, SHARE_GAP * pair.gap))


func weighLeaning(
  equations: var Equations; figure: Figure; arm: Arm, part: Lower, firm: float
) =
  ## Draw forearm or heel of hand onto nearest part of trunk of partner.
  ##   Once only gap that keeps them apart is left, nothing presses it further.
  var
    nearest: tuple[gap, share_a, share_z: float, away: Vector] = (Inf, 0.0, 0.0, (0.0, 0.0, 0.0))
    pair = Pair(a: SPOTS_ARM * ord(arm) + 1 + ord(part))
  for z in 0..<figure.capsules.len:
    template capsule: untyped = figure.capsules[z]
      ## Alias part, since `let` of object copies it.
    if capsule.dancer == arm.dancer or capsule.part notin TRUNKS: continue
    let between = figure.between(Pair(a: pair.a, z: z))
    if between.gap < nearest.gap: (nearest, pair.z) = (between, z)
  let miss = nearest.gap - GAP_SKIN
  if miss <= 0.0: return
  equations.pressGap(figure, pair, nearest.share_a, nearest.share_z, nearest.away, miss, firm)


func weighMiddle(
  equations: var Equations;
  figure: var Figure;
  rooms: var Rooms;
  guide_a, guide_z: Guide;
  pose_a, pose_z: Pose
) {.used.} =  # Used in `band.nim`.
  ## Weigh gaps alone, half way between two moments.
  var
    pose: Pose
    turned: array[Dancer, float]
    stoops: Stoops
  for i in 0..<SIZE: pose[i] = 0.5 * (pose_a[i] + pose_z[i])
  for who in Dancer:
    turned[who] = 0.5 * (guide_a.turned[who] + guide_z.turned[who])
    stoops[who] = guide_a.stoops[who].between(guide_z.stoops[who], 0.5)
  equations.clear
  figure.place(turned, stoops, pose)
  equations.weighGaps(rooms, figure)


func weighBeside(
  equations: var Equations; figure: Figure; pose: Pose; arm: Arm; at: int, way: float
) =
  ## Press grip that is behind head of dancer whose arm holds it out to one side, as wish.
  let
    chest = figure.chests[arm.dancer]
    from_root = pose.point(at) - chest.root
    (aside, ahead) = (way * dot(from_root, chest.right), dot(from_root, chest.fore))
    miss = aside - BESIDE_HEAD
  if ahead >= 0.0 or miss >= 0.0: return
  var row = initRow()
  row.points[0] = at
  row.slopes[0] = chest.right * way
  row.bound = 1
  row.others[arm.dancer.waist] += way * dot(from_root, chest.fore)
  if arm.dancer == Dancer.Follow:
    row.others[ASIDE] -= way * chest.right.x
    row.others[APART] -= way * chest.right.y
  equations.press(row, miss, FIRM_GUIDE * min(1.0, -ahead / BEHIND_HEAD))


func weigh(
  equations: var Equations;
  figure: var Figure;
  rooms: var Rooms;
  guide: Guide;
  pose, kept: Pose;
  keeping: float
) =
  ## Weigh pose: every limit, every comfort, and how far it is from pose kept to.
  ##   Kept whole past sixty lines: it is one list of all that has weight, in one place.
  equations.clear
  figure.place(guide.turned, guide.stoops, pose)

  # Weigh each dancer's arms, and keep their elbows in order across their own chest.
  for who in Dancer:
    let
      (right, fore) = (figure.chests[who].right, figure.chests[who].fore)
      (left_arm, right_arm) = (arm(who, Side.Left), arm(who, Side.Right))
      apart = pose.point(right_arm.elbow) - pose.point(left_arm.elbow)
      order = dot(apart, right) - ORDER_ELBOWS
    equations.weighArm(figure, guide, left_arm)
    equations.weighArm(figure, guide, right_arm)
    if order < 0.0:
      var row = initRow()
      row.add(figure.spots[figure.capsules[SPOTS_ARM*ord(right_arm)].z], right)
      row.add(figure.spots[figure.capsules[SPOTS_ARM*ord(left_arm)].z], -right)
      row.others[who.waist] += dot(apart, fore)
      equations.press(row, order, FIRM_TURN)
      equations.note(Limit.Elbows, -order / GIVE_ELBOWS)

  equations.weighGaps(rooms, figure)
  for arm in Arm:
    for part, firm in guide.leaning[arm]:
      if firm > 0.0: equations.weighLeaning(figure, arm, part, firm)

  # Hold grips to their heights, and lead them where guide says.
  for link in Side:
    let at = link.grip
    if figure.hold[link].isNone: continue
    let
      height = pose[at+2]
      under = min(0.0, height - guide.floor[link]) + max(0.0, height - guide.ceiling[link])
    if under != 0.0:
      equations.pressOne(at + 2, under, FIRM_GUIDE)
    for arm in [arm(Dancer.Lead, link), arm(Dancer.Follow, figure.hold[link].get)]:
      if guide.beside[arm] != 0.0: equations.weighBeside(figure, pose, arm, at, guide.beside[arm])
    if guide.is_led:
      let
        is_follow = guide.center == Dancer.Follow
        ahead = (if is_follow: pose[APART] - pose[at+1] else: pose[at+1]) - guide.front
      if ahead < 0.0:
        var row = initRow()
        row.points[0] = at
        row.slopes[0] = (0.0, (if is_follow: -1.0 else: 1.0), 0.0)
        row.bound = 1
        if is_follow: row.others[APART] = 1.0
        equations.press(row, ahead, FIRM_GUIDE)
    if guide.pull[link] > 0.0:
      equations.pressOne(at, pose[at] - guide.seat[link].x, guide.pull[link])
      equations.pressOne(at + 1, pose[at+1] - guide.seat[link].y, guide.pull[link])
    if guide.pull_up[link] > 0.0:
      equations.pressOne(at + 2, pose[at+2] - guide.seat[link].z, guide.pull_up[link])

  # Draw together two hands that are about to meet, and hand to where it is about to rest.
  func pressTogether(equations: var Equations; a, z: Spot; firm: float) =
    ## Press two spots onto each other, one axis at time.
    for axis in 0..2:
      let way: Vector = (float(axis == 0), float(axis == 1), float(axis == 2))
      var row = initRow()
      row.add(a, way)
      row.add(z, -way)
      equations.press(row, dot(a.at - z.at, way), firm)

  for link in Side:
    if guide.meeting[link] == 0.0 or figure.contact.meets[link].isNone: continue
    let (lead, follow) =
      (arm(Dancer.Lead, link), arm(Dancer.Follow, figure.contact.meets[link].get))
    equations.pressTogether(figure.tip(lead), figure.tip(follow), guide.meeting[link])
  for arm in Arm:
    if guide.landing[arm] == 0.0 or not figure.isDrawn(arm): continue
    equations.pressTogether(figure.tip(arm), figure.landing(arm), guide.landing[arm])

  # Stand couple easily: some way apart, partner ahead, and each waist turned as asked.
  let
    firm = FIRM_PLACE + guide.firm_place
    (ahead_firm, aside_firm) = if guide.is_placed: (firm, firm) else: (0.5, 0.7)
  equations.pressOne(APART, pose[APART] - guide.apart, ahead_firm)
  equations.pressOne(ASIDE, pose[ASIDE] - guide.aside, aside_firm)
  if pose[APART] > APART_MOST: equations.pressOne(APART, pose[APART] - APART_MOST, FIRM_TURN)
  for sign in [-1.0, 1.0]:
    let ahead = pose[APART] * CONE_AHEAD + sign * pose[ASIDE]
    if ahead >= 0.0: continue
    var row = initRow()
    row.others[APART] = CONE_AHEAD
    row.others[ASIDE] = sign
    equations.press(row, ahead, FIRM_TURN)
  for who in Dancer:
    let
      turned = pose[who.waist]
      past = abs(turned) - (WAIST_UPPER - MARGIN - guide.wider)
    equations.pressOne(who.waist, turned - guide.waists[who], guide.firm_waist)
    if past > 0.0:
      equations.pressOne(who.waist, past * float(sgn(turned)), FIRM_TURN)
      equations.note(Limit.Waist, past / GIVE_TURN)

    # Judge neck, which score alone moves, so that no pose stands on one that hurts.
    let stoop = guide.stoops[who]
    equations.note(Limit.Neck, (MARGIN - roomNeck(stoop.nod, stoop.tilt, stoop.look)) / GIVE_TURN)

    # Judge each leg that score sends somewhere, for same reason.
    for leg in stoop.legs:
      if leg[Bone.Shin] == (0.0, 0.0, 0.0): continue
      equations.note(
        Limit.Leg, (MARGIN - roomLeg(leg[Bone.Thigh], leg[Bone.Shin])) / GIVE_TURN)

  # Stay near pose kept to.
  if keeping > 0.0:
    for i in 0..<SIZE: equations.pressOne(i, pose[i] - kept[i], keeping)


func eliminate[T: float32 | float64](factor, rise: var openArray[T], count: int): bool =
  ## Reduce curve kept column by column to its factor, and carry its right side along.
  ##   Say no where curve gives no step.
  ##   Shares are taken off one after other, so it rounds as one column at once would.
  ##     Social dance keeps its limits by so little that other rounding breaks one (2026-12-24).
  ##   Column holds its diagonal, then `SIZE` numbers below it, then noughts up to `WIDTH`.
  ##     So runs are cut in fours with no rest, and what they read past column is nought.
  ##   Columns go four at once, so column they touch is read and written once for four.
  ##   Four are read before any is written, so C compiler does several at once with no doubt.
  ##   Kept whole past sixty lines: its stages share one layout.
  template inLanes(to, length: int; value: untyped) =
    ## Write run of numbers, four at once, each by its place `m` in run.
    for start in countup(0, length - 1, LANES):
      var lane {.noinit.}: array[LANES, T]
      for i in 0..<LANES:
        let m {.inject.} = start + i
        lane[i] = value
      for i in 0..<LANES: factor[to+start+i] = lane[i]

  for j in countup(0, count - 1, 4):
    # Factor four columns among themselves, and carry right side along.
    for p in j..<min(j + 4, count):
      let
        since = p * WIDTH
        square = factor[since]
      if square <= T(0): return false
      let scale = T(1) / sqrt(square)
      inLanes(since, SIZE + 1): factor[since+m] * scale
      rise[p] *= scale
      for q in p + 1 ..< min(j + 4, count):
        let
          share = factor[since+q-p]
          other = since + q - p
        if share == T(0): continue
        inLanes(q * WIDTH, SIZE + 1): factor[q*WIDTH+m] - share * factor[other+m]
        rise[q] -= share * rise[p]
    if j + 4 >= count: break

    # Take their share off every column they touch.
    for t in j + 4 .. min(count - 1, j + 3 + SIZE):
      let
        to = t * WIDTH
        (a, b) = (j * WIDTH + t - j, (j + 1) * WIDTH + t - j - 1)
        (c, d) = ((j + 2) * WIDTH + t - j - 2, (j + 3) * WIDTH + t - j - 3)
        (share_a, share_b, share_c, share_d) = (factor[a], factor[b], factor[c], factor[d])
      if share_a == T(0) and share_b == T(0) and share_c == T(0) and share_d == T(0): continue
      rise[t] = rise[t] -
        share_a * rise[j] - share_b * rise[j+1] - share_c * rise[j+2] - share_d * rise[j+3]
      inLanes(to, j + 4 + SIZE - t):
        factor[to+m] - share_a * factor[a+m] - share_b * factor[b+m] -
          share_c * factor[c+m] - share_d * factor[d+m]
  true


func solve(desk: var Desk, step: var Pose, damping: float): bool =
  ## Find damped step that `desk.now` asks for, or say that its curve gives none.
  ##   Kept at full width, and band's at half: mirrored couple have to settle alike to 1e-6.
  for c in 0..<SIZE:
    let column = c * WIDTH
    desk.factor[column] = desk.now.curve[c*SIZE+c] * (1.0 + damping) + damping * 1e-3 + 1e-12
    for r in c + 1 ..< SIZE: desk.factor[column+r-c] = desk.now.curve[r*SIZE+c]
    for k in SIZE - c ..< WIDTH: desk.factor[column+k] = 0.0
    desk.rise[c] = desk.now.slope[c]
  if not desk.factor.eliminate(desk.rise, SIZE): return false

  # Walk back, furthest freedom first.
  for j in countdown(SIZE - 1, 0):
    var moved = desk.rise[j]
    for i in countdown(SIZE - 1, j + 1): moved -= desk.factor[j*WIDTH+i-j] * step[i]
    step[j] = moved / desk.factor[j*WIDTH]
  true


func roomJoints*(figure: Figure, pose: Pose, arm: Arm): array[Joint, float] =
  ## Read how far each joint of one arm stands inside its end, in radians: under nought is past it.
  ##   Figure is one that pose was last placed in, wherever pose is from.
  ##     So pose that nobody solved, as one asked for by hand, is judged by same ends.
  ##   Straight arm shows no roll, so that reads whole turn.
  let
    base = SPOTS_ARM * ord(arm)
    chest = figure.chests[arm.dancer]
    shoulder = figure.spots[figure.capsules[base].a].at
    (elbow, wrist, tip) = (figure.elbow(arm), figure.wrist(arm), figure.tip(arm).at)

  func toChest(v: Vector): Vector =
    ## Read direction in chest's terms, left arm in mirror.
    let way = v.unit.get((0.0, 0.0, -1.0))
    (dot(way, chest.right) * arm.hand, dot(way, chest.fore), dot(way, chest.up))

  let
    (upper, fore, palm) =
      ((elbow - shoulder).toChest, (wrist - elbow).toChest, (tip - wrist).toChest)
    bend = arccos(clamp(dot(upper, fore), -1.0, 1.0))
  result[Joint.Reach] = -reach(upper).past
  result[Joint.Roll] =
    if bend < BEND_SHOWN: TAU
    else: min(rollInside(roll(upper, fore).at, upper).by, -climb(upper, fore).past)
  result[Joint.Bend] = BEND_UPPER - bend
  result[Joint.Wrist] = WRIST_UPPER - arccos(clamp(dot(fore, palm), -1.0, 1.0))
  result[Joint.Waist] = WAIST_UPPER - abs(pose[arm.dancer.waist])


func worst*(room: array[Joint, float]): tuple[joint: Joint, room: float] =
  ## Name joint that stands nearest its end, or furthest past it, and how far inside it is.
  result = (Joint.Reach, room[Joint.Reach])
  for joint in Joint:
    if room[joint] < result.room: result = (joint, room[joint])


func miss*(desk: Desk): tuple[amount: float, worst: Limit] = (desk.now.broken, desk.now.worst)
  ## Read worst miss of any limit in pose settled last, and which limit it is.


func uneasy*(desk: Desk): float = desk.now.cost + max(0.0, desk.now.broken - 1.0)
  ## Read how uneasy pose settled last is, and more where it breaks limit.


func settle*(
  desk: var Desk,
  figure: var Figure,
  guide: Guide,
  pose_from, kept: Pose,
  keeping = 0.0,
  steps_most: int = STEPS_MOST
): Settled =
  ## Move pose to nearest one where every limit holds and nothing eases it further.
  ##   `keeping` weighs how firmly it stays near `kept`, as one moment of turn stays near last.
  result.pose = pose_from
  var damping = DAMPING_FIRST
  desk.now.weigh(figure, desk.rooms, guide, result.pose, kept, keeping)
  inc desk.weighed
  for _ in 1..steps_most:
    var step: Pose
    if not desk.solve(step, damping):
      damping = damping * 10.0 + 1e-6
      continue
    var furthest = 0.0
    for value in step: furthest = max(furthest, abs(value))
    let scale = min(1.0, STEP_MOST / max(furthest, 1e-12))
    var pose = result.pose
    for i in 0..<SIZE: pose[i] -= step[i] * scale
    desk.next.weigh(figure, desk.rooms, guide, pose, kept, keeping)
    inc desk.weighed
    if desk.next.cost < desk.now.cost:
      let gain = desk.now.cost - desk.next.cost
      result.pose = pose
      swap(desk.now, desk.next)
      damping = max(1e-9, damping * 0.2)
      let is_done = furthest < STILL or
          (gain < GAIN_LEAST * (0.02 + desk.now.cost) and desk.now.broken < 0.6)
      if scale == 1.0 and is_done: break
    else:
      damping = max(damping * 6.0, 1e-6)
      if damping > DAMPING_MOST: break
  result.cost = desk.now.cost
  result.is_standing = desk.now.broken <= 1.0
