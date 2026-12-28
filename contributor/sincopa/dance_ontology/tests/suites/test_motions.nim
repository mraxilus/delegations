## Hold what sensor on limb reads to motions whose reading is known by hand.

{.experimental: "strictFuncs".}

import std/[math, random, unittest]

import ../../capture/motions
import ../../simulation/vector
from ../../src/dance_ontology/measure import Radians


const
  STEP = 1.0 / 208.0  ## Ask limb so many seconds apart, as sensor samples.
  LIMBS = 200  ## Try so many limbs in each law.
  SAME = 1e-6  ## Take two readings as one within this, in their own units.


func way(rng: var Rand): Vector =
  ## Draw way, evenly over ball.
  let
    height = rng.rand(-1.0..1.0)
    round = rng.rand(0.0..TAU)
    across = sqrt(1.0 - height * height)
  (across * cos(round), across * sin(round), height)


func carriedRound(limb: Limb, axis: Vector, by: float): Limb =
  ## Carry limb round axis through middle of room, by so many radians.
  Limb(at: limb.at.spun(axis, Radians(by)), axes: [
    limb.axes[0].spun(axis, Radians(by)), limb.axes[1].spun(axis, Radians(by)),
    limb.axes[2].spun(axis, Radians(by))])


func fallen(limb: Limb, speed: Vector, t: float): Limb =
  ## Say where limb is after so many seconds of its fall, from speed it was thrown with.
  Limb(at: limb.at + speed * t - (0.0, 0.0, 0.5 * WEIGHT * t * t), axes: limb.axes)


func wandered(limb: Limb; first, second: Vector; t: float): Limb =
  ## Say how limb stands after so many seconds, turned about axis that itself wanders.
  limb.carriedRound(first, 2.0 * sin(2.0 * t)).carriedRound(second, 1.5 * t)


func own(limb: Limb, v: Vector): Vector =
  ## Read way in room by axes of limb.
  (dot(v, limb.axes[0]), dot(v, limb.axes[1]), dot(v, limb.axes[2]))


suite "Internal: Motions":
  test "axes of limb are square, one long, and right-handed, along any limb":
    var rng = initRand(1911)
    for _ in 0..<LIMBS:
      let limb = initLimb((0.0, 0.0, 1.0), rng.way * 0.25, rng.way)
      for k in 0..2:
        check abs(norm(limb.axes[k]) - 1.0) < 1e-9
        check abs(dot(limb.axes[k], limb.axes[(k+1) mod 3])) < 1e-9
      check distance(cross(limb.axes[0], limb.axes[1]), limb.axes[2]) < 1e-9
    let along = (0.0, 0.0, -1.0)
    check abs(norm(initLimb((0.0, 0.0, 1.0), along, along).axes[1]) - 1.0) < 1e-9


  test "second axis of limb leans toward side that is given, as far as square to limb allows":
    var rng = initRand(1916)
    for _ in 0..<LIMBS:
      let
        (along, side) = (rng.way, rng.way)
        limb = initLimb((0.0, 0.0, 1.0), along, side)
      check abs(dot(limb.axes[1], side) - norm(side - along * dot(side, along))) < 1e-9


  test "turn is read whole up to half turn between two moments":
    var rng = initRand(1917)
    for _ in 0..<LIMBS:
      let
        limb = initLimb((0.0, 0.0, 0.0), rng.way, rng.way)
        (axis, by) = (rng.way, rng.rand(0.0..3.1))
        row = read(limb, limb, limb.carriedRound(axis, by), 0.5)
      check distance(row[Instrument.Turn], limb.own(axis * by)) < SAME


  test "moments that lie at no distance from each other tell nothing, and are refused":
    # They gave infinite pull and turn (2026-12-28).
    let limb = initLimb((0.0, 0.0, 1.0), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0))
    for step in [0.0, -STEP, NaN]: expect AssertionDefect: discard read(limb, limb, limb, step)


  test "limb at rest reads weight upward and no turn, whichever way it lies":
    var rng = initRand(1912)
    for _ in 0..<LIMBS:
      let
        limb = initLimb(rng.way, rng.way, rng.way)
        row = read(limb, limb, limb, STEP)
      check distance(row[Instrument.Pull], limb.own((0.0, 0.0, WEIGHT))) < SAME
      check norm(row[Instrument.Turn]) < SAME


  test "limb that falls reads no pull":
    var rng = initRand(1913)
    for _ in 0..<LIMBS:
      let
        limb = initLimb(rng.way, rng.way, rng.way)
        speed = rng.way * 3.0
      check norm(read(
        limb.fallen(speed, -STEP), limb, limb.fallen(speed, STEP), STEP)[Instrument.Pull]) < SAME


  test "limb that is swung round reads speed of swing, and pull toward middle of it":
    # Swing round upright line, as arm goes with body that turns.
    var rng = initRand(1914)
    const up: Vector = (0.0, 0.0, 1.0)
    for _ in 0..<LIMBS:
      let
        rate = rng.rand(-15.0..15.0)  # Two turns and half each second at most.
        out_by = rng.rand(0.1..0.8)
        limb = initLimb((out_by, 0.0, 1.2), rng.way, rng.way)
        row = read(
          limb.carriedRound(up, -rate * STEP), limb, limb.carriedRound(up, rate * STEP), STEP)
        want = (-rate * rate * out_by, 0.0, WEIGHT)
        # Three moments make jolt of circle short by twelfth of its bend.
        miss = rate^4 * STEP^2 * out_by / 12.0 + SAME
      check distance(row[Instrument.Turn], limb.own(up * rate)) < SAME
      check distance(row[Instrument.Pull], limb.own(want)) <= miss


  test "turns that are read one after other lead limb to where it ended":
    # Turn limb about axis that itself wanders, and add up what its sensor reads.
    var rng = initRand(1915)
    for _ in 0..<LIMBS div 20:
      let
        (first, second) = (rng.way, rng.way)
        start = initLimb((0.0, 0.0, 1.0), rng.way, rng.way)
      var led = start
      for i in 0..<208:
        let
          t = (float(i) + 0.5) * STEP
          row = read(
            start.wandered(first, second, t - 0.5 * STEP), start.wandered(first, second, t),
            start.wandered(first, second, t + 0.5 * STEP), 0.5 * STEP)
          (x, y, z) = row[Instrument.Turn]
          turn = led.axes[0] * x + led.axes[1] * y + led.axes[2] * z
        if norm(turn) > 1e-9:
          let axis = turn * (1.0 / norm(turn))
          led = Limb(at: led.at, axes: led.carriedRound(axis, norm(turn) * STEP).axes)
      let ended = start.wandered(first, second, 1.0)
      for k in 0..2: check distance(led.axes[k], ended.axes[k]) < 1e-3
