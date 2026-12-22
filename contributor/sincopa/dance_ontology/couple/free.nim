## Lead each free arm round whatever passes, by route through space and time.
##
##   Joined arms and trunks go where dance takes them, so free arm is what makes way.
##     It must set off before anything comes near, as dancer tucks arm in ahead of turn.
##     Rejected: push arm once it is touched.  It is then caught behind what pushes it.
##   Few dozen places for hand stand round each shoulder, each with its elbow, all of them easy.
##     Route is one place for each moment, and easiest is found by dynamic programming.
##     Place nought is where arm would be were nothing in its way, and route starts and ends there.
##   Only stretches where place nought is blocked are planned, with time either side to go round.
##   Steps of route are proved by `clear` once it is found.
##     Step that fails is weighed, and route sought again.
##     Place that presses on something is weighed too, and not ruled out, so route is always found.
##       Cost: route may press where nothing else is left, and `band` then has to push it clear.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./[ask, braid, clear, figure, trace]


type  #  Define map of places, and stretch planned over it.
  Place = object  ## Define one place for hand: out from shoulder, ahead and up, and what it costs.
    at: Vector
    cost: float

  Stretch = tuple[first, last: int]  ## Define moments planned together.

const  #  Lay out map, and bound search.
  EASE: Vector = (-0.02, 0.155, -0.290)  ## Name place hand keeps while couple dance.
  AZIMUTHS = [-50.0, -15.0, 20.0, 55.0, 95.0]  ## Turn hand so far out from straight ahead.
  RISES = [-78.0, -45.0, -10.0, 30.0, 62.0]
  SPANS = [0.27, 0.40, 0.51]  ## Reach so far from shoulder to wrist.
  COST_PLACE = 0.5  ## Weigh square of how far place is from ease.
  EFFORT_FREE = 1.5  ## Weigh square of how far hand and elbow move in one step.
  HOP_MOST = 0.32  ## Go no further than this from place to place in one step.
  ROOM_SECONDS* = 0.5  ## Plan this long either side of what is in way.
  STRIKES_MOST = 60  ## Give up once so many steps were struck out.
  GAP_ROUTE = 0.002  ## Ask this much room at each moment.
  CROWD = 0.6  ## Weigh each pair that presses, so route takes as few as it can.
  CROWD_DEEP = 40.0  ## Weigh how deep, for each metre; `band` then pushes shallow ones apart.
  BLOCKED = 8.0  ## Weigh step that passes through something.


func layMap(): seq[Place] =
  ## Lay places out in shells round shoulder, and leave out those across own chest or behind back.
  result.add Place(at: EASE)
  for span in SPANS:
    for azimuth in AZIMUTHS:
      for rise in RISES:
        let
          (turn, lift) = (degToRad(azimuth), degToRad(rise))
          at: Vector = (
            span * cos(lift) * sin(turn), span * cos(lift) * cos(turn), span * sin(lift)
          )
          away = at - EASE
        result.add Place(at: at, cost: COST_PLACE * dot(away, away))

const PLACES = layMap()  ## Hold map, once for every arm.


func put(pose: var Pose; arm: Arm; place: int; guide: Guide; size: float; easy: Pose) =
  ## Put arm at one place of map, or where it was for place nought.
  if place == 0:
    pose.setPoint(arm.elbow, easy.point(arm.elbow))
    pose.setPoint(arm.wrist, easy.point(arm.wrist))
    return
  let
    who = arm.dancer
    share = float(ord(who))
    heading = guide.turned.heading(who) + pose[who.waist]
    right: Vector = (cos(heading), sin(heading), 0.0)
    fore: Vector = (-right.y, right.x, 0.0)
    middle: Vector = (pose[ASIDE] * share, pose[APART] * share, 0.0)
  pose.layArm(arm, middle, right, fore, PLACES[place].at, size)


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


proc route*(
  poses: var seq[Pose];
  figures: seq[Figure];
  moments: seq[Moment];
  arm: Arm;
  later: set[Arm];
  room: int;
) =
  ## Lead one free arm round what is in its way.
  ##   `room` counts moments planned either side of what is in way.
  var watched: seq[Figure]
  for figure in figures: watched.add figure.only(arm, later)
  let easy = poses

  proc placed(i, place: int): Figure =
    ## Place couple at one moment with arm at one place.
    result = watched[moments[i].worn]
    var pose = easy[i]
    pose.put(arm, place, moments[i].guide, result.stature[arm.dancer], easy[i])
    result.place(moments[i].guide.turned, pose)

  proc isFree(i: int): bool = figures[moments[i].worn].contact.isFree(arm)
    ## Say whether arm is free at one moment.

  # Find stretches where place nought is blocked, each with room either side.
  var
    stretches: seq[Stretch]
    before = placed(0, 0)
  for i in 1..<moments.len:
    let after = placed(i, 0)
    if (isFree(i) or isFree(i - 1)) and
        not (after.crowd == 0.0 and clearance(before, after).is_clear):
      var (first, last) = (i - 1, i)
      while first > 0 and isFree(first) and i - first < room: dec first
      while last < moments.high and isFree(last) and last - i < room: inc last
      if stretches.len > 0 and first <= stretches[^1].last:
        stretches[^1].last = max(last, stretches[^1].last)
      else: stretches.add (first, last)
    before = after

  for stretch in stretches:
    let count = stretch.last - stretch.first + 1

    # Weigh how crowded each place is at each moment.
    var
      crowds = newSeq[array[PLACES.len, float]](count)
      hands = newSeq[array[PLACES.len, tuple[elbow, wrist: Vector]]](count)
    for k in 0..<count:
      let i = stretch.first + k
      for place in 0..<PLACES.len:
        if (k == 0 or k == count - 1) and place != 0:
          crowds[k][place] = Inf
          continue
        let figure = placed(i, place)
        crowds[k][place] = figure.crowd
        hands[k][place] =
          (figure.elbow(arm), figure.wrist(arm))

    # Seek easiest route, prove it, weigh each step that fails, and seek again.
    var
      struck: seq[tuple[k, a, z: int]]
      picked = newSeq[int](count)
    for _ in 0..STRIKES_MOST:
      var
        totals: array[PLACES.len, float]
        came = newSeq[array[PLACES.len, int]](count)
      for place in 1..<PLACES.len: totals[place] = Inf
      for k in 1..<count:
        var next: array[PLACES.len, float]
        for z in 0..<PLACES.len:
          next[z] = Inf
          if crowds[k][z] == Inf: continue
          for a in 0..<PLACES.len:
            if totals[a] == Inf: continue
            let
              hop = hands[k][z].wrist - hands[k-1][a].wrist
              swing = hands[k][z].elbow - hands[k-1][a].elbow
              square = dot(hop, hop) + dot(swing, swing)
            if square > HOP_MOST * HOP_MOST and a != z: continue
            var total = totals[a] + PLACES[z].cost + crowds[k][z] + EFFORT_FREE * square
            if total >= next[z]: continue
            if (k: k, a: a, z: z) in struck: total += BLOCKED
            if total >= next[z]: continue
            next[z] = total
            came[k][z] = a
        totals = next
      for k in countdown(count - 1, 0):
        picked[k] = if k == count - 1: 0 else: came[k+1][picked[k+1]]
      var
        last = placed(stretch.first, picked[0])
        found = 0
      for k in 1..<count:
        let here = placed(stretch.first + k, picked[k])
        if not clearance(last, here).is_clear:
          let step = (k: k, a: picked[k-1], z: picked[k])
          if step notin struck:
            struck.add step
            inc found
        last = here
      if found == 0: break
    for k in 0..<count:
      let i = stretch.first + k
      poses[i].put(arm, picked[k], moments[i].guide,
        figures[moments[i].worn].stature[arm.dancer], easy[i])
