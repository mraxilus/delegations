## Run `Ramp` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../src/pga_visualiser/ramp



suite "Ramp":
  test "position rises with share, and spends equal length on each ratio":
    check positionAt(0.0) == 0.0
    check positionAt(1.0) == 1.0
    # Share outside frame is held to its ends, as where median outruns mean.
    check positionAt(-0.5) == 0.0
    check positionAt(3.0) == 1.0
    var before = 0.0
    for step in 1..1000:
      let position = positionAt(float(step) / 1000.0)
      check position > before
      before = position
    # Two decades above knee, and linear stretch under it, take third of ramp each.
    check abs(positionAt(SHARE_KNEE) - 1.0 / 3.0) < 1e-9
    check abs(positionAt(10.0 * SHARE_KNEE) - 2.0 / 3.0) < 1e-9
    # Both forms meet at knee, so no share jumps there.
    check abs(positionAt(1.0001 * SHARE_KNEE) - positionAt(SHARE_KNEE)) < 1e-4


  test "colour meets each step of ramp, and blends between two":
    for ramp in [RAMP_TREE_LABEL, RAMP_TREE_VALUE]:
      let (cold, hot) = (ramp.colourAt(0.0), ramp.colourAt(1.0))
      check cold.red == float32(ramp[0][0]) and hot.red == float32(ramp[^1][0])
      check hot.red > cold.red and hot.blue < cold.blue
      for step in 0..200:
        let
          share = float(step) / 200.0
          colour = ramp.colourAt(share)
          below = min(int(positionAt(share) * float(STEPS_RAMP_TREE - 1)), STEPS_RAMP_TREE - 2)
          (first, second) = (ramp[below][0], ramp[below+1][0])
          (low, high) = (min(first, second), max(first, second))
        check colour.red in float32(low) - 1e-6'f32 .. float32(high) + 1e-6'f32
        check colour.alpha == 1.0
