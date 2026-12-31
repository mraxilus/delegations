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


func crossed*(figure: Figure, stoops: Stoops): float =
  ## Measure how deep shin or foot of any leg stands in any other leg, where couple are placed.
  ##   No capsule holds them (`figure.leg`), so `sunk` is blind to both.
  const radius = 0.04  ## Take each link as no thicker than ankle, so touch of calves passes.
  var links: seq[tuple[leg: int, is_thigh: bool, a, z: Vector]]
  for who in Dancer:
    for side in Side:
      let (i, leg) = (2 * ord(who) + ord(side), figure.leg(stoops, who, side))
      links.add (i, true, leg.hip, leg.knee)
      links.add (i, false, leg.knee, leg.ankle)
      links.add (i, false, leg.ankle, leg.ball)
  for i in 0..links.high:
    for j in i + 1 .. links.high:
      let (a, z) = (links[i], links[j])
      if a.leg == z.leg or (a.is_thigh and z.is_thigh): continue
      result = max(result, 2.0 * radius - closest(a.a, a.z, z.a, z.z).gap)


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
