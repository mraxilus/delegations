## Hold how sensor stands to limbs whose way is known, and what film tells of it to mounts drawn.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import ../../capture/[attitudes, motions, streams]
import ../../simulation/vector
from ../../src/dance_ontology/measure import Radians


const
  STEP = 1.0 / 208.0  ## Ask limb so many seconds apart, as sensor samples.
  GAP = toSpan(0.05)  ## Read across so long at most, as recording of band does.
  LIMBS = 40  ## Follow so many limbs in each law.
  UP: Vector = (0.0, 0.0, 1.0)
  EAST: Vector = (1.0, 0.0, 0.0)


type Swing = object  #  Define arm that swings about shoulder, by three slow waves.
  axes: array[3, Vector]
  sizes, rates, starts: array[3, float]
  side: Vector


func way(rng: var Rand): Vector =
  ## Draw way, evenly over ball.
  let
    height = rng.rand(-1.0..1.0)
    round = rng.rand(0.0..TAU)
    across = sqrt(1.0 - height * height)
  (across * cos(round), across * sin(round), height)


func swung(rng: var Rand): Swing =
  ## Draw arm that swings as one that dances does: some two radians each second.
  result.side = rng.way
  for k in 0..2:
    result.axes[k] = rng.way
    result.sizes[k] = rng.rand(0.3..0.9)
    result.rates[k] = rng.rand(1.5..4.0)
    result.starts[k] = rng.rand(0.0..TAU)


func at(swing: Swing, t: float): Limb =
  ## Say where limb is after so many seconds, half metre off shoulder.
  var
    along: Vector = (0.6, 0.0, -0.8)
    side = swing.side
  for k in 0..2:
    let by = Radians(swing.sizes[k] * sin(swing.rates[k] * t + swing.starts[k]))
    along = along.spun(swing.axes[k], by)
    side = side.spun(swing.axes[k], by)
  initLimb(along * 0.5 + (0.0, 0.0, 1.4), along, side)


func own(limb: Limb, v: Vector): Vector =
  ## Read way in room by axes of limb.
  (dot(v, limb.axes[0]), dot(v, limb.axes[1]), dot(v, limb.axes[2]))


func off(a, b: Vector): float = radToDeg(float(angleBetween(a, b)))
  ## Measure degrees between two ways.


func follow(
  swing: Swing; rng: var Rand; seconds, drift, noise: float
): tuple[attitudes: seq[Attitude], limbs: seq[Limb]] =
  ## Follow sensor on swinging limb, and keep ten moments of each second.
  let
    lost = rng.way * degToRad(drift)
    first = swing.at(0.0)
  var attitude = initAttitude(first.own((0.0, 0.0, WEIGHT))).get
  for i in 0 ..< int(seconds / STEP):
    let t = float(i) * STEP
    var row = read(swing.at(t - STEP), swing.at(t), swing.at(t + STEP), STEP)
    row[Instrument.Turn] = row[Instrument.Turn] + lost + rng.way * degToRad(noise)
    row[Instrument.Pull] = row[Instrument.Pull] + rng.way * noise * 0.1
    if i > 0: attitude = attitude.followed(row, STEP)
    if i mod 21 == 0:
      result.attitudes.add attitude
      result.limbs.add swing.at(t)


type Dance = object  #  Define what sensor on swinging arm read, and how arm stood then.
  motion: Stream[Instrument, 3]
  limbs: seq[Limb]
  drift: Vector


func toReading(v: Vector): Option[Reading[3]] =
  ## Get reading of stream.
  some(Reading[3](value: [float32(v.x), float32(v.y), float32(v.z)], trust: toTrust(0.1)))


func danced(swing: Swing; rng: var Rand; seconds, drift, noise: float; rests = 0.0): Dance =
  ## Let sensor on swinging arm read through whole dance, after arm rested for so many seconds.
  let count = int(seconds / STEP)
  result.drift = rng.way * degToRad(drift)
  result.motion = initStream[Instrument, 3](count, GAP)
  for i in 0..<count:
    func stood(t: float): Limb = swing.at(max(t - rests, 0.0))
    let
      t = float(i) * STEP
      read = read(stood(t - STEP), stood(t), stood(t + STEP), STEP)
    var sample = Sample[Instrument, 3](at: Tick(0) + toSpan(t))
    sample.row[Instrument.Turn] =
      toReading(read[Instrument.Turn] + result.drift + rng.way * degToRad(noise))
    sample.row[Instrument.Pull] = toReading(read[Instrument.Pull] + rng.way * noise * 0.1)
    doAssert result.motion.add(sample) == Adding.Added
    result.limbs.add stood(t)


func heading(dance: Dance, stretch: Stretch): Radians =
  ## Find heading that room of sensor has at middle of stretch, since sensor has none of its own.
  let
    middle = stretch.attitudes.len div 2
    own = dance.limbs[stretch.first + middle].own(EAST)
  signedAngle(stretch.attitudes[middle].way(own), EAST, UP)


func misses(dance: Dance, stretch: Stretch): tuple[up, way: float] =
  ## Measure how far sensor leans, and how far limb points off, on mean, in degrees.
  let heading = dance.heading(stretch)
  for i, attitude in stretch.attitudes:
    let limb = dance.limbs[stretch.first + i]
    result.up += off(attitude.way(limb.own(UP)), UP) / float(stretch.attitudes.len)
    result.way += off(attitude.way(limb.own(limb.axes[0])).headed(heading), limb.axes[0]) /
      float(stretch.attitudes.len)


suite "Internal: Attitudes":
  test "sensor at rest knows which way is up from its first pull, whichever way it lies":
    var rng = initRand(2001)
    for _ in 0..<LIMBS:
      let
        limb = initLimb((0.0, 0.0, 1.0), rng.way, rng.way)
        attitude = initAttitude(limb.own((0.0, 0.0, WEIGHT))).get
      check distance(attitude.way(limb.own(UP)), UP) < 1e-9
    check initAttitude((0.0, 0.0, 0.0)).isNone  # It falls, so nothing tells up.


  test "jolt of first moments leans sensor little, since mean pull starts as weight":
    var rng = initRand(2006)
    for _ in 0..<LIMBS:
      let
        aside = cross(UP, rng.way).unit.get * WEIGHT  # Pulls as hard aside as weight does down.
        row = [Instrument.Pull: UP * WEIGHT + aside, Instrument.Turn: (0.0, 0.0, 0.0)]
      var attitude = initAttitude(UP * WEIGHT).get
      for _ in 0..<40: attitude = attitude.followed(row, STEP)  # Fifth of second.
      check off(attitude.way(UP), UP) in 0.2..2.0


  test "sensor that fell silent comes back toward up, however long it was, and never past it":
    # Step of ten seconds turned sensor over by five times its tilt (2026-12-28).
    var rng = initRand(2005)
    for _ in 0..<LIMBS:
      let
        limb = initLimb((0.0, 0.0, 1.0), rng.way, rng.way)
        weight = limb.own((0.0, 0.0, WEIGHT))
        row = [Instrument.Pull: weight, Instrument.Turn: (0.0, 0.0, 0.0)]
        tilted = initAttitude(unit(weight.unit.get + rng.way * 0.6).get * WEIGHT).get
        before = off(tilted.way(limb.own(UP)), UP)
      for step in [0.5, 2.0, 3.0, 10.0, 600.0]:
        check off(tilted.followed(row, step).way(limb.own(UP)), UP) < before
    for step in [0.0, -1.0, NaN]:
      expect AssertionDefect:
        discard initAttitude((0.0, 0.0, 1.0)).get.followed(default(array[Instrument, Vector]), step)


  test "sensor on swinging arm keeps up, through drift and noise, for minute":
    var
      rng = initRand(2002)
      misses: seq[float]
    for _ in 0 ..< LIMBS div 4:
      let run = rng.swung.follow(rng, 60.0, drift = 0.5, noise = 0.5)
      for i, attitude in run.attitudes:
        misses.add off(attitude.way(run.limbs[i].own(UP)), UP)
    var worst, sum = 0.0
    for miss in misses:
      worst = max(worst, miss)
      sum += miss / float(misses.len)
    # Drift alone would lean sensor over by up to 30 degrees.
    check sum < 3.0
    check worst < 15.0


  test "film tells how sensor lies on limb and which way it faces, though it gets fifth wrong":
    var
      rng = initRand(2003)
      misses: seq[float]
    for _ in 0..<LIMBS:
      # Lay strap some way on limb, and let film see limb by its own room.
      let
        run = rng.swung.follow(rng, 20.0, drift = 0.0, noise = 0.2)
        lay = rng.way
        heading = Radians(rng.rand(0.0..TAU))
        astray = rng.way  # Film that errs takes same thing for limb each time.
      var film: seq[Option[Vector]]
      for limb in run.limbs:
        let way = (limb.axes[0] * lay.x + limb.axes[1] * lay.y + limb.axes[2] * lay.z)
          .spun(UP, heading)
        film.add(
          if rng.rand(1.0) < 0.2: some(astray)
          elif rng.rand(1.0) < 0.1: none(Vector)
          else: unit(way + rng.way * 0.2))
      let mount = fitted(run.attitudes, film)
      check mount.isSome
      for i, limb in run.limbs:
        let way = (limb.axes[0] * lay.x + limb.axes[1] * lay.y + limb.axes[2] * lay.z)
          .spun(UP, heading)
        misses.add off(run.attitudes[i].limb(mount.get), way)
    var sum = 0.0
    for miss in misses: sum += miss / float(misses.len)
    check sum < 3.0


  test "limb that hangs upright all time leaves heading open, and so does film that saw nothing":
    var
      rng = initRand(2004)
      attitudes: seq[Attitude]
      hangs, unseen: seq[Option[Vector]]
    for _ in 0..<100:
      attitudes.add initAttitude((0.0, 0.0, WEIGHT)).get
      hangs.add some(unit(UP * -1.0 + rng.way * 0.01).get)
      unseen.add none(Vector)
    check fitted(attitudes, hangs).isNone
    check fitted(attitudes, unseen).isNone


  test "dance that is over tells drift of chip, and how sensor stood far better than live":
    # Arm that rests first tells drift whole, and one that never does tells what tilts it alone.
    for rests in [5.0, 0.0]:
      var
        rng = initRand(2007)
        whole, live: tuple[up, way: float]
      for _ in 0 ..< LIMBS div 4:
        let
          dance = rng.swung.danced(rng, 60.0 + rests, drift = 3.0, noise = 0.5, rests = rests)
          found = dance.motion.stretches
        require found.len == 1 and found[0].attitudes.len == dance.limbs.len
        if rests > 0.0: check radToDeg(distance(found[0].drift, dance.drift)) < 0.5

        # Follow same readings live, each one off those before it alone.
        var following = Stretch(attitudes: @[initAttitude(dance.limbs[0].own(UP)).get])
        for i in 1..<dance.motion.len:
          var row: array[Instrument, Vector]
          for instrument, reading in dance.motion[i].row:
            let value = reading.get.value
            row[instrument] = (float(value[0]), float(value[1]), float(value[2]))
          following.attitudes.add following.attitudes[^1].followed(row, STEP)
        let (miss, miss_live) = (dance.misses(found[0]), dance.misses(following))
        whole.up += miss.up / float(LIMBS div 4)
        whole.way += miss.way / float(LIMBS div 4)
        live.up += miss_live.up / float(LIMBS div 4)
        live.way += miss_live.way / float(LIMBS div 4)
      check whole.up < 1.0 and live.up > 5.0 * whole.up
      if rests > 0.0: check whole.way < 2.0 and live.way > 6.0 * whole.way


  test "limb at rest stands upright through its stretch, though its chip drifts and lies askew":
    var rng = initRand(2008)
    for _ in 0..<LIMBS:
      let
        limb = initLimb((0.0, 0.0, 1.0), rng.way, rng.way)
        drift = rng.way * degToRad(3.0)
      var motion = initStream[Instrument, 3](6000, GAP)
      for i in 0..<6000:
        var sample = Sample[Instrument, 3](at: Tick(0) + toSpan(float(i) * STEP))
        if i > 4000: sample.row[Instrument.Pull] = limb.own(UP * WEIGHT).toReading  # Pull is late.
        sample.row[Instrument.Turn] = drift.toReading
        discard motion.add sample
      let found = motion.stretches
      require found.len == 1
      check radToDeg(distance(found[0].drift, drift)) < 0.2
      for attitude in [found[0].attitudes[0], found[0].attitudes[^1]]:
        check off(attitude.way(limb.own(UP)), UP) < 0.2


  test "break starts stretch anew, and reading that chip had no number for breaks nothing":
    var rng = initRand(2009)
    let dance = rng.swung.danced(rng, 30.0, drift = 1.0, noise = 0.2)
    var
      motion = initStream[Instrument, 3](dance.motion.len, GAP)
      kept: seq[int]
    for i in 0..<dance.motion.len:
      if i in 2000..<2100: continue  # Radio was away for half second.
      var sample = dance.motion[i]
      if i mod 500 in 7..9: sample.row[Instrument.Turn] = none(Reading[3])
      if i mod 700 in 7..9: sample.row[Instrument.Pull] = none(Reading[3])
      discard motion.add sample
      kept.add i
    let found = motion.stretches
    require found.len == 2
    check found[0].first == 0 and found[0].attitudes.len == 2000
    check found[1].first == 2000 and found[1].attitudes.len == motion.len - 2000
    for stretch in found:
      var up = 0.0
      for i, attitude in stretch.attitudes:
        let limb = dance.limbs[kept[stretch.first + i]]
        up += off(attitude.way(limb.own(UP)), UP) / float(stretch.attitudes.len)
      check up < 3.0


  test "limb that turns evenly is no limb at rest, and weight tells so where chip cannot":
    # Turn about upright shows in chip alone, and one about level axis moves weight too.
    #   Turn about upright below bound of rest is open, as `rested` says.
    for (about, degrees, drift_most) in [
      (UP, 30.0, 0.1), (UP, 10.0, 0.1), (EAST, 30.0, 0.1), (EAST, 10.0, 0.1), (EAST, 8.0, 1.0),
      (EAST, 5.0, 1.0), (EAST, 3.0, 1.0), (EAST, 2.0, 1.0),
    ]:
      let rate = degToRad(degrees)
      var motion = initStream[Instrument, 3](4000, GAP)
      for i in 0..<4000:
        let t = float(i) * STEP
        var sample = Sample[Instrument, 3](at: Tick(0) + toSpan(t))
        sample.row[Instrument.Pull] = (UP * WEIGHT).spun(about, Radians(-rate * t)).toReading
        sample.row[Instrument.Turn] = toReading(about * rate)
        discard motion.add sample
      checkpoint $about & " at " & $degrees
      check radToDeg(norm(motion.stretches[0].drift)) < drift_most


  test "turn that chip had no number for breaks stretch, once that lasts longer than stream spans":
    var rng = initRand(2011)
    for (missing, count) in [(10, 1), (11, 2), (800, 2)]:  # Stream spans 10 readings.
      let dance = rng.swung.danced(rng, 40.0, drift = 0.0, noise = 0.2, rests = 5.0)
      var motion = initStream[Instrument, 3](dance.motion.len, GAP)
      for i in 0..<dance.motion.len:
        var sample = dance.motion[i]
        if i in 3000 ..< 3000 + missing: sample.row[Instrument.Turn] = none(Reading[3])
        discard motion.add sample
      let found = motion.stretches
      check found.len == count
      check found[^1].first == (if count == 1: 0 else: 3000 + missing)
      for stretch in found: check radToDeg(norm(stretch.drift)) < 0.5


  test "limb that rested once tells drift of each stretch, before break and after it":
    var rng = initRand(2012)
    for _ in 0 ..< LIMBS div 4:
      let dance = rng.swung.danced(rng, 40.0, drift = 3.0, noise = 0.2, rests = 5.0)
      var motion = initStream[Instrument, 3](dance.motion.len, GAP)
      for i in 0..<dance.motion.len:
        if i notin 4000..<4100: discard motion.add dance.motion[i]
      let found = motion.stretches
      require found.len == 2
      for stretch in found: check radToDeg(distance(stretch.drift, dance.drift)) < 0.5


  test "mean of pull lags by time that passed, and never by count of readings that came":
    var most = 0.0  # Hold most degrees between both.

    # Limb that is swayed and never turns tells mean alone, with nothing of turn in it.
    var whole, thin = initStream[Instrument, 3](8000, GAP)
    for i in 0..<8000:
      let t = float(i) * STEP
      var sample = Sample[Instrument, 3](at: Tick(0) + toSpan(t))
      sample.row[Instrument.Pull] = toReading(UP * WEIGHT + EAST * (4.0 * sin(TAU * t / 8.0)))
      sample.row[Instrument.Turn] = toReading((0.0, 0.0, 0.0))
      discard whole.add sample
      if i < 4000 or i mod 8 == 0: discard thin.add sample
    let (stretch, stretch_thin) = (whole.stretches[0], thin.stretches[0])
    require stretch_thin.attitudes.len == 4500
    for i in 0..<4500:
      let
        place = if i < 4000: i else: 4000 + (i - 4000) * 8
        (way, way_thin) = (stretch.attitudes[place].way(UP), stretch_thin.attitudes[i].way(UP))
      most = max(most, off(way, way_thin))
    check most < 0.5


  test "sensor feels how far way of its limb bends, and nobody tells it place or speed":
    const (seconds, rests, step) = (20.0, 5.0, 0.1)
    var
      rng = initRand(2011)
      miss, whole = 0.0
      count = 0
    for _ in 0 ..< LIMBS div 4:
      let
        swing = rng.swung
        dance = swing.danced(rng, seconds, drift = 0.5, noise = 0.3, rests = rests)
        stretch = dance.motion.stretches[0]
        heading = dance.heading(stretch)
      for i in 60..190:
        let
          t = float(i) * 0.1
          bend = stretch.bend(dance.motion, Tick(0) + toSpan(t), toSpan(step))
          truth = swing.at(t - rests - step).at + swing.at(t - rests + step).at -
            swing.at(t - rests).at * 2.0
        require bend.isSome
        miss += distance(bend.get.headed(heading), truth)
        whole += norm(truth)
        inc count
      for t in [0.0, 0.05, seconds - 0.05, seconds + 1.0]:  # One step has no readings.
        check stretch.bend(dance.motion, Tick(0) + toSpan(t), toSpan(step)).isNone
    checkpoint $(miss / float(count), whole / float(count))
    check miss / float(count) < 0.003
    check miss < 0.15 * whole


  test "bend that sensor felt comes out alike, though third of readings were lost":
    const (size, rate, step) = (4.0, TAU, 0.1)
    var
      rng = initRand(2012)
      motion = initStream[Instrument, 3](4000, GAP)
    for i in 0..<4000:
      if i > 0 and rng.rand(2) == 0: continue
      let t = float(i) * STEP
      var sample = Sample[Instrument, 3](at: Tick(0) + toSpan(t))
      sample.row[Instrument.Pull] = toReading(UP * WEIGHT + EAST * (size * sin(rate * t)))
      sample.row[Instrument.Turn] = toReading((0.0, 0.0, 0.0))
      discard motion.add sample
    let stretch = motion.stretches[0]
    for i in 30..150:
      let
        t = float(i) * 0.1037
        bend = stretch.bend(motion, Tick(0) + toSpan(t), toSpan(step))
        truth = EAST * (size * sin(rate * t) * 2.0 * (1.0 - cos(rate * step)) / rate^2)
      require bend.isSome
      check distance(bend.get, truth) < 1e-3


  test "bend is none where chip gave no pull for long, and each stretch reads what is its own":
    const step = 0.1
    var rng = initRand(2014)
    let
      swing = rng.swung
      dance = swing.danced(rng, 20.0, drift = 0.0, noise = 0.0)
    var cut = Dance(motion: initStream[Instrument, 3](dance.motion.len, GAP))
    for i in 0..<dance.motion.len:
      let t = float(i) * STEP
      var sample = dance.motion[i]
      if t > 9.0 and t < 9.2: continue  # Stretch breaks here.
      if (t > 13.96 and t < 14.04) or t > 19.6:  # Limb jolts past range, and chip gives up.
        sample.row[Instrument.Pull] = none(Reading[3])
      discard cut.motion.add sample
      cut.limbs.add dance.limbs[i]
    let stretches = cut.motion.stretches
    require stretches.len == 2
    for (own, moments) in [(0, @[2.0, 4.4, 7.1]), (1, @[11.3, 11.9, 13.7, 14.3, 17.2])]:
      for t in moments:
        let
          bend = stretches[own].bend(cut.motion, Tick(0) + toSpan(t), toSpan(step))
          truth = swing.at(t - step).at + swing.at(t + step).at - swing.at(t).at * 2.0
        check stretches[1-own].bend(cut.motion, Tick(0) + toSpan(t), toSpan(step)).isNone
        require bend.isSome
        check distance(bend.get.headed(cut.heading(stretches[own])), truth) < 0.005
    for t in [8.95, 9.1, 9.25, 13.95, 14.0, 19.6, 19.8]:
      for stretch in stretches:
        check stretch.bend(cut.motion, Tick(0) + toSpan(t), toSpan(step)).isNone
    check stretches[0].bend(cut.motion, Tick(0) + toSpan(3.0025), toSpan(0.001)).isNone
    for wrong in [0.0, -0.1]:
      expect AssertionDefect:
        discard stretches[0].bend(cut.motion, Tick(0) + toSpan(3.0), toSpan(wrong))


  test "sensor that said nothing gives no stretch, and one reading alone gives its upright":
    var motion = initStream[Instrument, 3](8, GAP)
    check motion.stretches.len == 0
    var sample = Sample[Instrument, 3](at: Tick(0))
    sample.row[Instrument.Turn] = toReading((1.0, 0.0, 0.0))
    discard motion.add sample
    check motion.stretches.len == 0  # Nothing tells its upright.
    sample.at = Tick(0) + toSpan(1.0)
    sample.row[Instrument.Pull] = toReading((0.0, WEIGHT, 0.0))
    discard motion.add sample
    let found = motion.stretches
    require found.len == 1 and found[0].attitudes.len == 1
    check found[0].first == 1 and norm(found[0].drift) < 1e-9
    check distance(found[0].attitudes[0].way((0.0, 1.0, 0.0)), UP) < 1e-6
    for spread in [0.0, -1.0, NaN, Inf, 1e-170]:
      expect AssertionDefect: discard motion.stretches(spread)
