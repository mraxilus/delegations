## Draw arm that swings as one that dances does, so that laws know where limb of sensor is.
##
##   Laws of attitudes (`suites/test_attitudes`) and of whole take (`suites/test_takes`) follow it.
##     Library draws none, so it sits beside them (Article IX.11), and is no suite itself.
##   Each law seeds generator of its own and hands it over, so nothing here draws without seed.

{.experimental: "strictFuncs".}

import std/math
from std/random import rand, Rand

import ../capture/motions
import ../simulation/vector
from ../src/dance_ontology/measure import Radians


type Swing* = object  #  Define arm that swings about shoulder, by three slow waves.
  axes: array[3, Vector]
  sizes, rates, starts: array[3, float]
  side: Vector


func way*(rng: var Rand): Vector =
  ## Draw way, evenly over ball.
  let
    height = rng.rand(-1.0..1.0)
    round = rng.rand(0.0..TAU)
    across = sqrt(1.0 - height * height)
  (across * cos(round), across * sin(round), height)


func swung*(rng: var Rand): Swing =
  ## Draw arm that swings as one that dances does: some two radians each second.
  result.side = rng.way
  for k in 0..2:
    result.axes[k] = rng.way
    result.sizes[k] = rng.rand(0.3..0.9)
    result.rates[k] = rng.rand(1.5..4.0)
    result.starts[k] = rng.rand(0.0..TAU)


func at*(swing: Swing, t: float): Limb =
  ## Say where limb is after so many seconds, half metre off shoulder.
  var
    along: Vector = (0.6, 0.0, -0.8)
    side = swing.side
  for k in 0..2:
    let by = Radians(swing.sizes[k] * sin(swing.rates[k] * t + swing.starts[k]))
    along = along.spun(swing.axes[k], by)
    side = side.spun(swing.axes[k], by)
  initLimb(along * 0.5 + (0.0, 0.0, 1.4), along, side)


func own*(limb: Limb, v: Vector): Vector =
  ## Read way in room by axes of limb.
  (dot(v, limb.axes[0]), dot(v, limb.axes[1]), dot(v, limb.axes[2]))
