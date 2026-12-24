## Prove that no part of couple meets another between two moments, and not at moments alone.
##
##   Between two moments every spot runs straight, at even pace, as page draws it.
##     So no spot leaves its place by more than it moves in all.
##   Gap between two parts then falls no faster than two parts together move.
##     It cannot close where gaps at both ends together exceed all that movement.
##     Where they do not, stretch is halved, and each half is asked same question.
##   So answer is proof and no sample: `isClear` never says yes to stretch it did not cover.
##     Cost: it may say no to stretch that is clear by less than `GAP_LEAST`.
##   Links run short between moments, since elbow swings round shoulder and spot runs straight.
##     Nothing bounds that. In social dance it was 8.9 mm at most, measured halfway (2026-12-22).

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/vector
import ./figure


type  #  Define what stretch between two moments shows.
  Clearance* = object  ## Define whether stretch is clear, and how near it comes.
    is_clear*: bool
    gap*: float  ## Hold least gap measured along stretch, in metres.
    pair*: Option[Pair]  ## Name pair that comes nearest.

const  #  Bound proof.
  HALVINGS = 9  ## Halve stretch so often at most: 1 part in 512.
  GAP_LEAST* = 1e-4  ## Ask this much gap everywhere, in metres, so rounding cannot close it.


func clearance*(figure: Figure; a, z: Places): Clearance =
  ## Prove stretch between two moments clear, or show where it is not.
  ##   `figure` says which pairs are watched, and how thick each part is.
  ##     Its own places are not read.
  ##   Every point between two ends of part moves by mix of both, so no further than further one.
  ##   Kept whole past sixty lines: each stage narrows pairs that next one looks at.
  var
    travel, reach: array[Figure.capsules.len, float]
    middle: array[Figure.capsules.len, Vector]
  for i in 0..<travel.len:
    let
      (first, last) = (figure.capsules[i].a, figure.capsules[i].z)
      radius = max(figure.capsules[i].radius_a, figure.capsules[i].radius_z)
    travel[i] = max(distance(a[first], z[first]), distance(a[last], z[last]))
    middle[i] = (a[first] + a[last]) * 0.5
    reach[i] = 0.5 * distance(a[first], a[last]) + radius
  result = Clearance(is_clear: true, gap: Inf)

  for i in 0..<figure.bound:
    let
      pair = figure.pairs[i]
      moving_most = travel[pair.a] + travel[pair.z]

    # Pass over pair that may touch, and pair that balls keep apart whatever it does.
    if pair.is_let: continue
    let
      apart = middle[pair.a] - middle[pair.z]
      near = reach[pair.a] + reach[pair.z] + moving_most + GAP_LEAST
    if dot(apart, apart) >= near * near: continue

    # Bound how far one part moves against other: two that move together close no gap.
    var moving = 0.0
    for first in [figure.capsules[pair.a].a, figure.capsules[pair.a].z]:
      for second in [figure.capsules[pair.z].a, figure.capsules[pair.z].z]:
        moving = max(moving, distance(z[first] - a[first], z[second] - a[second]))

    func gapAt(share: float): float =
      ## Measure gap part way along stretch, every spot on its straight line.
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

    # Halve stretch until gaps at ends of each piece outlast all that moves in it.
    let (gap_first, gap_last) = (gapAt(0.0), gapAt(1.0))
    var
      pieces = 1
      is_proved = false
    for _ in 0..HALVINGS:
      is_proved = true
      var gap_prev = gap_first
      for k in 1..pieces:
        let gap = if k == pieces: gap_last else: gapAt(float(k) / float(pieces))
        if min(gap_prev, gap) < result.gap:
          result.gap = min(gap_prev, gap)
          result.pair = some(pair)
        if gap_prev + gap <= moving / float(pieces) + 2.0 * GAP_LEAST: is_proved = false
        gap_prev = gap
      if is_proved or result.gap <= GAP_LEAST: break
      pieces *= 2
    if not is_proved:
      result.is_clear = false
      return


func clearance*(a, z: Figure): Clearance = clearance(a, a.places, z.places)
  ## Prove stretch between two placed figures of one contact clear, or show where it is not.
