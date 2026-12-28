## Measure couple as they are placed, for each suite that asks whether pose can be danced.
##
##   Measures read points and capsules alone, so they share nothing with solver but figure.

{.experimental: "strictFuncs".}

import std/options

import ../simulation/vector
import ../couple/figure


func sunk*(figure: Figure): float =
  ## Measure how deep any two parts that may not meet overlap, where couple are placed.
  ##   Every pair is measured, since proof of `clear` stops at first that is not clear.
  for pair in figure.pairs:
    if not pair.is_let: result = max(result, -figure.between(pair).gap)


func missed*(figure: Figure, pose: Pose): float =
  ## Measure how far any arm is off its length, and any held hand off its reach.
  for arm in Arm:
    let shoulder = figure.spots[figure.capsules[SPOTS_ARM*ord(arm)].a].at
    result = max(result, abs(distance(shoulder, figure.elbow(arm)) - UPPER))
    result = max(result, abs(distance(figure.elbow(arm), figure.wrist(arm)) - FORE))
    let link = figure.hold.link(arm)
    if link.isNone: continue
    let depth = distance(figure.wrist(arm), pose.point(link.get.grip))
    result = max(result, max(DEPTH_LEAST - depth, depth - DEPTH_MOST))
