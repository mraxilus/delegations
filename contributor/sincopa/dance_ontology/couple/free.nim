## Lead each free arm round whatever passes, by route through space and time.
##
##   Joined arms and trunks go where dance takes them, so free arm is what makes way.
##     It must set off before anything comes near, as dancer tucks arm in ahead of turn.
##     Rejected: push arm once it is touched.  It is then caught behind what pushes it.
##   Few dozen places for hand stand round each shoulder, each with its elbow, all of them easy.
##     Each costs what hand strays by from where it is wanted then.
##       So arm leaves late and comes back.
##     Route is one place for each knot, and easiest is found by dynamic programming.
##     Place nought is where arm would be were nothing in its way, and route starts and ends there.
##   Knots stand `KNOT_SECONDS` apart, and `HOP_MOST` bounds hop of hand from one to next.
##     Band moves route after that, so speed of played dance is held by tests (`SPEED_MOST`).
##     Rejected: one knot for each moment.  Hand then crosses other arm within one moment.
##       Band cannot slow it there, since any slower way touches, and links stay stretched.
##   Only stretches where place nought is blocked are planned, with time either side to go round.
##   Every moment between knots is proved by `clear` once route is found.
##     Step that fails is weighed, and route sought again.
##     Place that presses on something is weighed too, and not ruled out, so route is always found.
##       Cost: route may press where nothing else is left, and `band` then has to push it clear.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./[ask, braid, clear, figure, trace]


type  #  Define what is planned together, and what is known of each step.
  Proof {.pure.} = enum  ## Define what is known of step between two places: nothing yet, or which.
    Open, Clear, Struck

  Stretch = tuple[first, last: int]  ## Define moments planned together.

const  #  Lay out map, and bound search.
  AZIMUTHS = [-50.0, -15.0, 20.0, 55.0, 95.0, 135.0]  ## Turn hand so far out from straight ahead.
  BEHIND_FROM = 100.0  ## Take hand turned further out as one behind body.
  RISE_BEHIND = -40.0  ## Keep hand behind body lower than this, as shoulder lets it go.
  RISES = [-78.0, -45.0, -10.0, 30.0, 62.0]
  SPANS = [0.27, 0.40, 0.51]  ## Reach so far from shoulder to wrist.
  COST_PLACE = 0.5  ## Weigh square of how far hand is from where it is wanted, at each moment.
  EFFORT_FREE = 1.5  ## Weigh square of how far hand and elbow move from moment to moment.
  KNOT_SECONDS = 0.05  ## Set knots of route this far apart.
  HOP_MOST = 0.36  ## Go no further than this from knot to knot: 7.2 metres in second.
  ROOM_SECONDS = 0.5  ## Plan this long either side of what is in way.
  EASE_SECONDS = 0.2  ## Take hand from where it held to where it is wanted over this long.
  STRIKES_MOST = 150  ## Give up once route was sought so often.
  GAP_ROUTE = 0.002  ## Ask this much room at each knot.
  CROWD = 0.6  ## Weigh each pair that presses, so route takes as few as it can.
  CROWD_DEEP = 40.0  ## Weigh how deep, for each metre; `band` then pushes shallow ones apart.
  BLOCKED = 8.0  ## Weigh step that passes through something.


func layMap(): seq[Carry] =
  ## Lay places out in shells round shoulder, and leave out those across own chest or up back.
  result.add CARRY_DANCE  # Never read: place nought is where arm is wanted.
  for span in SPANS:
    for azimuth in AZIMUTHS:
      for rise in RISES:
        if azimuth > BEHIND_FROM and rise > RISE_BEHIND: continue
        let
          (turn, lift) = (degToRad(azimuth), degToRad(rise))
          wrist: Vector = (
            span * cos(lift) * sin(turn), span * cos(lift) * cos(turn), span * sin(lift)
          )
        result.add (elbowLaid((0.0, 0.0, 0.0), wrist, ELBOW_HANGS), wrist)

const PLACES_ARM = layMap()  ## Hold map, once for every arm.


func body(
  pose: Pose, arm: Arm, guide: Guide, size: float
): tuple[shoulder, right, fore, up: Vector] =
  ## Read where chest holds shoulder of arm, before elbow lifts it, and which way chest faces.
  ##   `right` is out to side of this arm, so both arms read alike.
  let chest = pose.chest(arm.dancer, guide.turned, guide.stoops, size)
  (
    chest.toRoom((OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER), size),
    chest.right * arm.hand,
    chest.fore,
    chest.up,
  )


func carry(pose: Pose, arm: Arm, guide: Guide, size: float): Carry =
  ## Read where arm is, from its shoulder.
  let (shoulder, right, fore, up) = pose.body(arm, guide, size)
  func read(at: Vector): Vector =
    ## Read one point out, ahead and up, for `HUMAN` size.
    let v = (at - shoulder) * (1.0 / size)
    (dot(v, right), dot(v, fore), dot(v, up))
  (read(pose.point(arm.elbow)), read(pose.point(arm.wrist)))


func put(pose: var Pose; arm: Arm; carry: Carry; guide: Guide; size: float) =
  ## Put arm somewhere from its shoulder.
  let (shoulder, right, fore, up) = pose.body(arm, guide, size)
  for (at, v) in [(arm.elbow, carry.elbow), (arm.wrist, carry.wrist)]:
    pose.setPoint(at, shoulder + (right * v.x + fore * v.y + up * v.z) * size)


func only(figure: Figure, arm: Arm, later: set[Arm]): Figure =
  ## Leave alone each pair that arm is no part of, and each arm that is planned later.
  result = figure
  for pair in result.pairs.mitems:
    let (a, z) = (result.capsules[pair.a].arm, result.capsules[pair.z].arm)
    if a != some(arm) and z != some(arm): pair.is_let = true
    for other in later:
      if a == some(other) or z == some(other): pair.is_let = true


func crowd(figure: Figure): float =
  ## Weigh how deep watched pairs press into each other, as couple are placed; nought where none do.
  for i in 0..<figure.bound:
    let pair = figure.pairs[i]
    if pair.is_let or not figure.isNear(pair, GAP_ROUTE): continue
    let depth = GAP_ROUTE - figure.between(pair).gap
    if depth > 0.0: result += CROWD + CROWD_DEEP * depth


proc ease*(
  poses: var seq[Pose];
  figures: seq[Figure];
  moments: seq[Moment];
  is_held_first, is_held_last: bool;
  rate: float
) =
  ## Bring each arm away from its last hold, and to its next, over some moments.
  ##   End that is held counts as hold, since arm stands there wherever it is wanted.
  ##   Trace lets go of arm at once, so it stood in two places at two moments next to each other.
  let easing = max(1, int(round(EASE_SECONDS * rate)))
  for arm in Arm:
    let size = figures[0].stature[arm.dancer]
    var held = newSeq[Carry](moments.len)
    for i, moment in moments: held[i] = poses[i].carry(arm, moment.guide, size)

    # Find how far each moment is from last hold and from next.
    var
      since, until = newSeq[int](moments.len)
      (last, next) = (-1, -1)
    for i in 0..<moments.len:
      if (i == 0 and is_held_first) or not figures[moments[i].worn].contact.isFree(arm): last = i
      since[i] = last
    for i in countdown(moments.high, 0):
      if (i == moments.high and is_held_last) or
          not figures[moments[i].worn].contact.isFree(arm): next = i
      until[i] = next
    for i in 0..<moments.len:
      if since[i] == i or until[i] == i: continue
      var carry = held[i]
      if since[i] >= 0 and i - since[i] < easing:
        carry = between(held[since[i]], carry, smooth(float(i - since[i]) / float(easing)))
      if until[i] >= 0 and until[i] - i < easing:
        carry = between(held[until[i]], carry, smooth(float(until[i] - i) / float(easing)))
      poses[i].put(arm, carry, moments[i].guide, size)


proc route*(
  poses: var seq[Pose];
  figures: seq[Figure];
  moments: seq[Moment];
  arm: Arm;
  later: set[Arm];
  is_held_first, is_held_last: bool;
  rate: float;
) =
  ## Lead one free arm round what is in its way; `rate` counts moments in second.
  ##   Route may start anywhere where motion does, unless its first moment is held; so its last.
  ##   Kept whole past sixty lines: costs, search and way back share one map of places.
  var
    watched: seq[Figure]
    wanted = newSeq[Carry](moments.len)
  let
    easy = poses
    size = figures[0].stature[arm.dancer]
    room = int(round(ROOM_SECONDS * rate))
    knot = max(1, int(round(KNOT_SECONDS * rate)))
  for figure in figures: watched.add figure.only(arm, later)
  for i, moment in moments: wanted[i] = easy[i].carry(arm, moment.guide, size)

  func at(i, place: int): Carry = (if place == 0: wanted[i] else: PLACES_ARM[place])
    ## Read place of map at one moment.

  proc placed(i: int, carry: Carry): Figure =
    ## Place couple at one moment with arm somewhere.
    result = watched[moments[i].worn]
    var pose = easy[i]
    pose.put(arm, carry, moments[i].guide, size)
    result.place(moments[i].guide.turned, moments[i].guide.stoops, pose)

  proc isFree(i: int): bool = figures[moments[i].worn].contact.isFree(arm)
    ## Say whether arm is free at one moment.

  # Find stretches where place nought is blocked, each with room either side.
  var
    stretches: seq[Stretch]
    before = placed(0, wanted[0])
  for i in 1..<moments.len:
    let after = placed(i, wanted[i])
    if (isFree(i) or isFree(i - 1)) and
        not (after.crowd == 0.0 and clearance(before, after).is_clear):
      var (first, last) = (i - 1, i)
      while first > 0 and isFree(first) and i - first < room: dec first
      while last < moments.high and isFree(last) and last - i < room: inc last
      # Moment that holds parts two stretches, since route may move every moment inside one.
      if stretches.len > 0 and first <= stretches[^1].last and isFree(first):
        stretches[^1].last = max(last, stretches[^1].last)
      else: stretches.add (first, last)
    before = after

  for stretch in stretches:
    # Set knots, and weigh how crowded each place is at each.
    var knots = @[stretch.first]
    while knots[^1] < stretch.last: knots.add min(stretch.last, knots[^1] + knot)
    var
      crowds = newSeq[array[PLACES_ARM.len, float]](knots.len)
      hands = newSeq[array[PLACES_ARM.len, tuple[elbow, wrist: Vector]]](knots.len)
    let
      is_open_first = stretch.first == 0 and isFree(0) and not is_held_first
      is_open_last =
        stretch.last == moments.high and isFree(moments.high) and not is_held_last
    for k, i in knots:
      for place in 0..<PLACES_ARM.len:
        # Route ends where arm is wanted, unless motion itself starts or ends there.
        if place != 0 and
            ((k == 0 and not is_open_first) or (k == knots.high and not is_open_last)):
          crowds[k][place] = Inf
          continue
        let figure = placed(i, at(i, place))
        crowds[k][place] = figure.crowd
        hands[k][place] = (figure.elbow(arm), figure.wrist(arm))

    proc between(k, a, z, i: int): Carry =
      ## Read where arm is at one moment on its way from place at last knot to place at this one.
      let share = float(i - knots[k-1]) / float(knots[k] - knots[k-1])
      if a == 0 and z == 0: wanted[i] else: between(at(i, a), at(i, z), share)

    proc isClear(k, a, z: int): bool =
      ## Prove every moment from last knot to this one.
      var last = placed(knots[k-1], at(knots[k-1], a))
      for i in knots[k-1] + 1 .. knots[k]:
        let here = placed(i, between(k, a, z, i))
        if not clearance(last, here).is_clear: return false
        last = here
      true

    # Prove every way out of last hold and into next: few are clear, and each other way fails.
    var
      proofs = newSeq[array[PLACES_ARM.len, array[PLACES_ARM.len, Proof]]](knots.len)
      picked = newSeq[int](knots.len)
    for place in 0..<PLACES_ARM.len:
      if not is_open_first:
        proofs[1][0][place] = if isClear(1, 0, place): Proof.Clear else: Proof.Struck
      if not is_open_last:
        proofs[^1][place][0] = if isClear(knots.high, place, 0): Proof.Clear else: Proof.Struck

    # Seek easiest route, prove it, weigh each step that fails, and seek again.
    for _ in 1..STRIKES_MOST:
      var
        totals: array[PLACES_ARM.len, float]
        came = newSeq[array[PLACES_ARM.len, int]](knots.len)
      for place in 1..<PLACES_ARM.len:
        totals[place] = if is_open_first: crowds[0][place] else: Inf
      for k in 1..knots.high:
        let moving = float(knots[k] - knots[k-1])
        var next: array[PLACES_ARM.len, float]
        for z in 0..<PLACES_ARM.len:
          next[z] = Inf
          if crowds[k][z] == Inf: continue
          let
            astray = hands[k][z].wrist - hands[k][0].wrist
            cost = (crowds[k][z] + COST_PLACE * dot(astray, astray)) * moving
          for a in 0..<PLACES_ARM.len:
            if totals[a] == Inf: continue
            let
              hop = hands[k][z].wrist - hands[k-1][a].wrist
              swing = hands[k][z].elbow - hands[k-1][a].elbow
              square = dot(hop, hop) + dot(swing, swing)
            if square > HOP_MOST * HOP_MOST and a != z: continue
            var total = totals[a] + cost + EFFORT_FREE * square / moving
            if proofs[k][a][z] == Proof.Struck: total += BLOCKED * moving
            if total >= next[z]: continue
            next[z] = total
            came[k][z] = a
        totals = next
      picked[^1] = 0
      for place in 1..<PLACES_ARM.len:
        if totals[place] < totals[picked[^1]]: picked[^1] = place
      for k in countdown(knots.high - 1, 0): picked[k] = came[k+1][picked[k+1]]
      var found = 0
      for k in 1..knots.high:
        let (a, z) = (picked[k-1], picked[k])
        if proofs[k][a][z] != Proof.Open: continue
        if isClear(k, a, z): proofs[k][a][z] = Proof.Clear
        else:
          proofs[k][a][z] = Proof.Struck
          inc found
      if found == 0: break
    poses[knots[0]].put(
      arm, at(knots[0], picked[0]), moments[knots[0]].guide, size)
    for k in 1..knots.high:
      for i in knots[k-1] + 1 .. knots[k]:
        poses[i].put(arm, between(k, picked[k-1], picked[k], i), moments[i].guide, size)
