## Prove that no part of couple meets another between two moments, and not at moments alone.
##
##   Between two moments every spot runs straight, at even pace, as page draws it.
##     So no spot leaves its place by more than it moves in all.
##   Gap between two parts then falls no faster than two parts together move.
##     It cannot close where gaps at both ends together exceed all that movement.
##     Where they do not, stretch is halved, and each half is asked same question.
##   So answer is proof and no sample: `isClear` never says yes to stretch it did not cover.
##     Cost: it may say no to stretch that is clear by less than `GAP_LEAST`.
##   Pair measured once is passed over until its parts have moved as far as they stood apart.
##     So nothing is measured that cannot meet yet, and answer is same as if all were (`Rooms`).
##   Links run short between moments, since elbow swings round shoulder and spot runs straight.
##     Nothing bounds that. In social dance it was 6.5 mm at most, measured halfway (2026-12-24).

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./figure


type  #  Define what stretch between two moments shows.
  Clearance* = object  ## Define whether stretch is clear, and how near it comes.
    is_clear*: bool
    gap*: float  ## Hold least gap measured along stretch, in metres.
    pair*: Option[Pair]  ## Name pair that comes nearest.

  Rooms* = object  ## Define how far parts may still move before each pair has to be measured.
    ##   Belongs to one pose under way, and holds whatever contact couple wear.
    seen: Places  ## Hold where every spot stood as rooms were last read.
    left: array[Figure.pairs.len, float32]
      ## Hold least that each gap can be by now: as it was measured, less all its parts moved.
      ##   What is asked of gap is no part of it, since contact changes that and rooms outlive it.
    stature: array[Dancer, float]  ## Hold sizes that rooms were read with; nought before any.

  Balls = object  ## Define ball round each part that holds it all along one stretch.
    middle: array[Figure.capsules.len, Vector]
    reach: array[Figure.capsules.len, float]

const  #  Bound proof.
  HALVINGS = 9  ## Halve stretch so often at most: 1 part in 512.
  GAP_LEAST* = 1e-4  ## Ask this much gap everywhere, in metres, so rounding cannot close it.
  ROUNDING = 1e-6  ## Take each part to have moved this many metres more, as rooms are half as wide.


func moves(figure: Figure; a, z: Places): array[Figure.capsules.len, float] {.noinit.} =
  ## Bound how far each part moves from one place to other: no further than further of its ends.
  for i, capsule in figure.capsules:
    result[i] = max(distance(a[capsule.a], z[capsule.a]), distance(a[capsule.z], z[capsule.z]))


func moveTo*(rooms: var Rooms, figure: Figure) =
  ## Take off each room what its two parts moved since, up to where couple are placed now.
  let places = figure.places
  if rooms.stature != figure.stature:
    for value in rooms.left.mitems: value = 0'f32
    rooms.stature = figure.stature
  else:
    let moved = figure.moves(rooms.seen, places)
    for i in 0..<figure.bound:
      rooms.left[i] -= float32(moved[figure.pairs[i].a] + moved[figure.pairs[i].z] + ROUNDING)
  rooms.seen = places


func isFar*(rooms: Rooms, i: int, gap: float): bool {.inline.} = float(rooms.left[i]) > gap
  ## Say whether pair cannot be nearer than gap asked of it, so nobody need measure it.


func put*(rooms: var Rooms, i: int, gap: float) {.inline.} = rooms.left[i] = float32(gap)
  ## Keep gap of pair just measured.


func gapAt(figure: Figure; pair: Pair; a, z: Places; share: float): float =
  ## Measure gap of one pair part way along stretch, every spot on its straight line.
  ##   Stands alone, since routine nested in one that proves would copy whole figure to heap.
  template at(spot: int): Vector = a[spot] * (1.0 - share) + z[spot] * share
    ## Place one spot part way.
  template first: untyped = figure.capsules[pair.a]
    ## Alias first capsule, since `let` of object copies it.
  template second: untyped = figure.capsules[pair.z]
    ## Alias second capsule.
  between(
    at(first.a), at(first.z), at(second.a), at(second.z),
    (first.radius_a, first.radius_z), (second.radius_a, second.radius_z),
  ).gap


func moving(figure: Figure; pair: Pair; a, z: Places): float =
  ## Bound how far one part moves against other: two that move together close no gap.
  template first: untyped = figure.capsules[pair.a]
    ## Alias first capsule, since `let` of object copies it.
  template second: untyped = figure.capsules[pair.z]
    ## Alias second capsule.
  let
    (first_a, first_z) = (z[first.a] - a[first.a], z[first.z] - a[first.z])
    (second_a, second_z) = (z[second.a] - a[second.a], z[second.z] - a[second.z])
  max(
    max(distance(first_a, second_a), distance(first_a, second_z)),
    max(distance(first_z, second_a), distance(first_z, second_z)))


func clearance(figure: Figure, i: int, a, z: Places; into: var Clearance) =
  ## Prove stretch clear for one pair, and take its gap into what is known of rest.
  let
    pair = figure.pairs[i]
    moving = figure.moving(pair, a, z)

  # Halve stretch until gaps at ends of each piece outlast all that moves in it.
  let (gap_first, gap_last) = (figure.gapAt(pair, a, z, 0.0), figure.gapAt(pair, a, z, 1.0))
  var
    pieces = 1
    is_proved = false
  for _ in 0..HALVINGS:
    is_proved = true
    var gap_prev = gap_first
    for k in 1..pieces:
      let gap = if k == pieces: gap_last else: figure.gapAt(pair, a, z, float(k) / float(pieces))
      if min(gap_prev, gap) < into.gap:
        into.gap = min(gap_prev, gap)
        into.pair = some(pair)
      if gap_prev + gap <= moving / float(pieces) + 2.0 * GAP_LEAST: is_proved = false
      gap_prev = gap
    if is_proved or into.gap <= GAP_LEAST: break
    pieces *= 2
  into.is_clear = into.is_clear and is_proved


func isClear(figure: Figure; i: int; a, z: Places): bool =
  ## Decide whether one pair stays apart on stretch.
  ##   Gap at first end alone proves most pairs, where it outlasts all that moves.
  template pair: untyped = figure.pairs[i]
    ## Alias pair, since `let` of object copies it.
  if figure.gapAt(pair, a, z, 0.0) > figure.moving(pair, a, z) + 2.0 * GAP_LEAST: return true
  var proof = Clearance(is_clear: true, gap: Inf)
  figure.clearance(i, a, z, proof)
  proof.is_clear


func balls(figure: Figure; a, z: Places): Balls {.noinit.} =
  ## Put ball round each part that holds it all along stretch.
  ##   Every point between two ends of part moves by mix of both, so no further than further one.
  let travel = figure.moves(a, z)
  for i in 0..<result.reach.len:
    let
      (first, last) = (figure.capsules[i].a, figure.capsules[i].z)
      radius = max(figure.capsules[i].radius_a, figure.capsules[i].radius_z)
    result.middle[i] = (a[first] + a[last]) * 0.5
    result.reach[i] = 0.5 * distance(a[first], a[last]) + radius + travel[i]


func isApart(balls: Balls, pair: Pair, by = GAP_LEAST): bool {.inline.} =
  ## Say whether balls round two parts stand so far apart, so nothing between them need be measured.
  let
    apart = balls.middle[pair.a] - balls.middle[pair.z]
    near = balls.reach[pair.a] + balls.reach[pair.z] + by
  dot(apart, apart) >= near * near


func clearance*(figure: Figure; a, z: Places): Clearance =
  ## Prove stretch between two moments clear, or show where it is not.
  ##   `figure` says which pairs are watched, and how thick each part is.
  ##     Its own places are not read.
  let balls = figure.balls(a, z)
  result = Clearance(is_clear: true, gap: Inf)
  for i in 0..<figure.bound:
    # Pass over pair that may touch, and pair that balls keep wider than one measured already.
    let by = max(result.gap, GAP_LEAST)
    if figure.pairs[i].is_let or balls.isApart(figure.pairs[i], by): continue
    figure.clearance(i, a, z, result)
    if not result.is_clear: return


func roomsAlong(
  figure: Figure; rooms: Rooms; a, z: Places
): tuple[gaps: array[Figure.pairs.len, float], least: int] {.noinit.} =
  ## Bound gap of each pair all along stretch, from rooms read at pose near it.
  ##   Every place on stretch is no further from that pose than further end of stretch is.
  ##     So room less that much stands all along it.
  let (moved_a, moved_z) = (figure.moves(rooms.seen, a), figure.moves(rooms.seen, z))
  var moved: array[Figure.capsules.len, float]
  for i in 0..<moved.len: moved[i] = max(moved_a[i], moved_z[i]) + ROUNDING
  result.least = 0
  for i in 0..<figure.bound:
    template pair: untyped = figure.pairs[i]
      ## Alias pair, since `let` of object copies it.
    result.gaps[i] =
      if pair.is_let: Inf
      else: float(rooms.left[i]) - moved[pair.a] - moved[pair.z]
    if result.gaps[i] < result.gaps[result.least]: result.least = i


func clearance*(figure: Figure; rooms: Rooms; a, z: Places): Clearance =
  ## Prove same stretch with help of rooms, for less work, and measure its least gap.
  ##   Least gap is same as without rooms: pair passed over stands wider than one measured.
  if rooms.stature != figure.stature: return clearance(figure, a, z)
  let (gaps, least) = figure.roomsAlong(rooms, a, z)
  result = Clearance(is_clear: true, gap: Inf)

  # Measure pair that may be nearest first, so most of rest are passed over.
  if gaps[least] < Inf: figure.clearance(least, a, z, result)
  for i in 0..<figure.bound:
    if not result.is_clear: return
    if i == least or gaps[i] > max(result.gap, 2.0 * GAP_LEAST): continue
    figure.clearance(i, a, z, result)


func isClear*(figure: Figure; rooms: Rooms; a, z: Places): bool =
  ## Decide whether nothing meets anything on stretch, and measure no more than that takes.
  ##   Answer is that of `clearance`. Whole dance then plays in 22% fewer instructions.
  ##     Counted by `callgrind` over social dance, on 2026-12-24.
  if rooms.stature != figure.stature: return clearance(figure, a, z).is_clear
  let
    (gaps, least) = figure.roomsAlong(rooms, a, z)
    balls = figure.balls(a, z)
  if gaps[least] < Inf and not figure.isClear(least, a, z): return false
  for i in 0..<figure.bound:
    if i == least or gaps[i] > 2.0 * GAP_LEAST or balls.isApart(figure.pairs[i]): continue
    if not figure.isClear(i, a, z): return false
  true


func clearance*(a, z: Figure): Clearance = clearance(a, a.places, z.places)
  ## Prove stretch between two placed figures of one contact clear, or show where it is not.
