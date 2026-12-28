## Hold settled poses to arms whose places are known, by what each source adds.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]
from std/importutils import privateAccess

import ../../capture/poses {.all.}
import ../../simulation/vector


type Part {.pure.} = enum  #  Define arm of one dancer, and hand of other that it may hold.
  Shoulder, Elbow, Hand, Held


const
  ARMS = 60  ## Settle so many arms in each law.
  MOMENTS = 21  ## Hold two seconds, ten moments of each.
  MIDDLE = MOMENTS div 2  ## Judge moment that has as many before it as after it.
  BONES = [
    Bone[Part](base: Part.Shoulder, tip: Part.Elbow, length: 0.29),
    Bone[Part](base: Part.Elbow, tip: Part.Hand, length: 0.31)]
  PAIRS = [[Part.Hand, Part.Held]]
  SOLIDS = [
    Solid[Part](base: Part.Elbow, tip: Part.Hand, thick: 0.04),
    Solid[Part](base: Part.Shoulder, tip: Part.Held, thick: 0.10)]
  SPREAD_GUESS = 0.12  ## Let guess of model be so far off, in metres.
  WILD = 400  ## Settle so many windows whose sources part by metre: 2 in 100 would cost more.
  ARM_RESTING: array[Part, Vector] = [
    Part.Shoulder: (0.0, 0.0, 1.4), Part.Elbow: (0.2, 0.1, 1.2), Part.Hand: (0.4, -0.1, 1.3),
    Part.Held: (0.45, -0.05, 1.35)]  ## Stand arm there, before sources part.
  BEAT = 0.1  ## Set moments so many seconds apart.
  FOOTING_ARM = Footing[Part](
    feet: [Part.Shoulder, Part.Held],
    shares: [Part.Shoulder: 0.0, Part.Elbow: 0.7, Part.Hand: 0.3, Part.Held: 0.0])
    ## Balance arm as if it were dancer, so that every source can pull at once.
  PALM: Vector = (0.0, 0.0, REACH_TOUCH)  ## Hold held hand so far above hand that holds it.


type Arm = array[MOMENTS, array[Part, Vector]]  #  Define places of one arm over time.


func way(rng: var Rand): Vector =
  ## Draw way, evenly over ball.
  let
    height = rng.rand(-1.0..1.0)
    round = rng.rand(0.0..TAU)
    across = sqrt(1.0 - height * height)
  (across * cos(round), across * sin(round), height)


func drawn(rng: var Rand): Arm =
  ## Draw arm that turns slowly at shoulder and at elbow, and holds hand of other.
  let
    (axis_a, axis_b) = (rng.way, rng.way)
    (upper, lower) = (rng.way, rng.way)
    (rate_a, rate_b) = (rng.rand(-1.0..1.0), rng.rand(-1.0..1.0))
  for i in 0..<MOMENTS:
    let t = float(i - MIDDLE) * 0.1
    result[i][Part.Shoulder] = (0.1 * t, 0.0, 1.4)
    result[i][Part.Elbow] = result[i][Part.Shoulder] +
      upper.spunBy(axis_a, cos(rate_a * t), sin(rate_a * t)) * BONES[0].length
    result[i][Part.Hand] = result[i][Part.Elbow] +
      lower.spunBy(axis_b, cos(rate_b * t), sin(rate_b * t)) * BONES[1].length
    result[i][Part.Held] = result[i][Part.Hand] + PALM


func missed(rng: var Rand, arm: Arm): Arm =
  ## Put model's guess off arm, by one way for each part through all of window.
  for part in Part:
    let off = rng.way * SPREAD_GUESS
    for i in 0..<MOMENTS: result[i][part] = arm[i][part] + off


func toRow(places: array[Part, Vector], spread = SPREAD_GUESS): Row[Part, 3] =
  ## Say places as model does, with trust that is honest.
  for part, at in places:
    result[part] = some(Reading[3](
      trust: toTrust(spread / sqrt(3.0)),
      value: [float32(at.x), float32(at.y), float32(at.z)]))


func sighted(places: array[Part, Vector]; camera: Vector; chance = 0.95): array[Part, Sight] =
  ## Say what camera sees of places, each right.
  for part, at in places:
    result[part] = Sight(at: camera, way: (at - camera).unit.get, chance: chance)


func place(row: Row[Part, 3], part: Part): Vector =
  ## Read place of settled part.
  let value = row[part].get.value
  (float(value[0]), float(value[1]), float(value[2]))


func off(row: Row[Part, 3]; part: Part; at: Vector): float = distance(row.place(part), at)
  ## Measure how far settled part stands off its place.


type Joint {.pure.} = enum  #  Define dancer in small: trunk and two feet.
  Chest, Hips, FootLeft, FootRight

const
  FOOTINGS = [Footing[Joint](
    feet: [Joint.FootLeft, Joint.FootRight],
    shares: [Joint.Chest: 0.6, Joint.Hips: 0.4, Joint.FootLeft: 0.0, Joint.FootRight: 0.0])]
  UPRIGHT: array[Joint, Vector] = [
    Joint.Chest: (0.0, 0.0, 1.2), Joint.Hips: (0.0, 0.0, 0.95),
    Joint.FootLeft: (-0.12, 0.0, 0.05), Joint.FootRight: (0.12, 0.0, 0.05)]
  EVEN = 0.20  ## Set trust in each guess of dancer to so many metres, where law says no other.


proc settledOn(
  guess: array[MOMENTS, array[Joint, Vector]]; footings: openArray[Footing[Joint]]; even = EVEN
): array[MOMENTS, array[Joint, Vector]] =
  ## Settle dancer whom guess has so, with balance asked or not.
  var window = initWindow[Joint](MOMENTS, [], footings = footings, beat = BEAT)
  for i in 0..<MOMENTS:
    var row: Row[Joint, 3]
    for joint, at in guess[i]:
      row[joint] = some(Reading[3](
        trust: toTrust(even / sqrt(3.0)), value: [float32(at.x), float32(at.y), float32(at.z)]))
    window.guess(i, row)
  window.settle
  for i in 0..<MOMENTS:
    let row = window[i]
    for joint in Joint:
      let value = row[joint].get.value
      result[i][joint] = (float(value[0]), float(value[1]), float(value[2]))


const CAMERAS: array[2, Vector] = [(0.0, -4.0, 1.4), (4.0, 0.0, 1.4)]
  ## Stand two cameras square to each other about arm.


suite "Internal: Poses":
  test "guess that nothing else speaks of stays as it is":
    var rng = initRand(2101)
    for _ in 0..<ARMS:
      let arm = rng.drawn
      var window = initWindow(MOMENTS, BONES)
      for i in 0..<MOMENTS: window.guess(i, arm[i].toRow)
      window.settle
      for i in 0..<MOMENTS:
        for part in Part: check window[i].off(part, arm[i][part]) < 1e-4


  test "each source that joins brings hand nearer to its place":
    # Add one camera, sensor on forearm, touch of hand that is known, then second camera.
    var
      rng = initRand(2102)
      misses: array[5, float]
    for _ in 0..<ARMS:
      let
        arm = rng.drawn
        guess = rng.missed(arm)
      for sources in 0..4:
        var window = initWindow(MOMENTS, BONES, cameras = 2, straps = [1], pairs = PAIRS)
        for i in 0..<MOMENTS:
          var row = guess[i].toRow
          if sources >= 3:
            row[Part.Held] = arm[i].toRow[Part.Held]
            row[Part.Held].get.trust = toTrust(0.01)
          window.guess(i, row)
          if sources >= 1: window.see(0, i, arm[i].sighted(CAMERAS[0]))
          if sources >= 2:
            window.point(0, i, (arm[i][Part.Hand] - arm[i][Part.Elbow]).unit)
          if sources >= 3: window.join(0, i, 0.99)
          if sources >= 4: window.see(1, i, arm[i].sighted(CAMERAS[1]))
        window.settle
        misses[sources] += window[MIDDLE].off(Part.Hand, arm[MIDDLE][Part.Hand]) / ARMS
    checkpoint $misses
    for sources in 1..4: check misses[sources] < 0.9 * misses[sources-1]
    check misses[4] < 0.035  # Touch says how far apart hands stand, and never where.


  test "what is seen at one moment moves moments beside it too, and each further one less":
    # Correction bends little from moment to moment, though place itself may jolt.
    var rng = initRand(2113)
    for _ in 0..<ARMS:
      let
        arm = rng.drawn
        off = rng.way * 0.1
      var
        jolted = arm
        window = initWindow[Part](MOMENTS, [], cameras = 2)
      for i in 0..<MOMENTS: jolted[i][Part.Hand] = arm[i][Part.Hand] + rng.way * 0.03
      for i in 0..<MOMENTS: window.guess(i, jolted[i].toRow)
      for camera in 0..1:
        var sights: array[Part, Sight]
        sights[Part.Hand] = Sight(at: CAMERAS[camera], chance: 0.95,
          way: (jolted[MIDDLE][Part.Hand] + off - CAMERAS[camera]).unit.get)
        window.see(camera, MIDDLE, sights)
      window.settle
      var moved: array[MOMENTS, float]
      for i in 0..<MOMENTS: moved[i] = window[i].off(Part.Hand, jolted[i][Part.Hand])
      check moved[MIDDLE] > 0.01
      for side in [-1, 1]:
        check moved[MIDDLE+side] in 0.6 * moved[MIDDLE] .. moved[MIDDLE]
        check moved[MIDDLE+2*side] in 0.3 * moved[MIDDLE] .. moved[MIDDLE+side]


  test "sight that is wrong is let go, and one that nobody trusts adds nothing":
    var rng = initRand(2103)
    for _ in 0..<ARMS:
      let
        arm = rng.drawn
        guess = rng.missed(arm)
        astray = arm[MIDDLE][Part.Hand] + rng.way * 0.8
      var plain, wrong, certain, unseen = initWindow(MOMENTS, BONES, cameras = 2)
      for i in 0..<MOMENTS:
        for window in [addr plain, addr wrong, addr certain, addr unseen]:
          window[].guess(i, guess[i].toRow)
          window[].see(0, i, arm[i].sighted(CAMERAS[0]))
        var sights = arm[i].sighted(CAMERAS[1], chance = 0.0)
        unseen.see(1, i, sights)
        if distance(astray, arm[i][Part.Hand]) < 0.5: continue
        sights[Part.Hand] = Sight(
          at: CAMERAS[1], chance: 0.6, way: (astray - CAMERAS[1]).unit.get)
        wrong.see(1, i, sights)
        sights[Part.Hand].chance = 1.0  # Reader may err however sure it is.
        certain.see(1, i, sights)
      for window in [addr plain, addr wrong, addr certain, addr unseen]: window[].settle
      let at = plain[MIDDLE][Part.Hand].get.value
      check unseen[MIDDLE][Part.Hand].get.value == at
      for window in [wrong, certain]:
        check window[MIDDLE].off(Part.Hand, (float(at[0]), float(at[1]), float(at[2]))) < 0.06


  test "limbs keep their length, whatever guess has":
    var rng = initRand(2104)
    for _ in 0..<ARMS:
      let
        arm = rng.drawn
        guess = rng.missed(arm)
      var window = initWindow(MOMENTS, BONES)
      for i in 0..<MOMENTS: window.guess(i, guess[i].toRow)
      window.settle
      for i in 0..<MOMENTS:
        for bone in BONES:
          let
            (base, tip) = (window[i][bone.base].get.value, window[i][bone.tip].get.value)
            long = sqrt((base[0]-tip[0])^2 + (base[1]-tip[1])^2 + (base[2]-tip[2])^2)
          check abs(long - bone.length) < 0.02


  test "sensor turns round forearm that guess has backward along sight":
    # One camera sees both alike, since elbow bends as far toward it as away from it.
    #   So model that is honest doubts where hand is, by what lies between two places.
    var
      rng = initRand(2105)
      with_sensor, without = 0.0
    for _ in 0..<ARMS:
      var arm: array[Part, Vector]
      let lean = rng.rand(0.3..0.9)
      arm[Part.Shoulder] = (0.0, 0.0, 1.4)
      arm[Part.Elbow] = (0.0, 0.0, 1.4 - BONES[0].length)
      arm[Part.Hand] = arm[Part.Elbow] +
        (cos(lean) * BONES[1].length, -sin(lean) * BONES[1].length, 0.0)
      arm[Part.Held] = arm[Part.Hand]
      var guess = arm
      guess[Part.Hand] = arm[Part.Hand] + (0.0, 2.0 * sin(lean) * BONES[1].length, 0.0)
      for is_worn in [false, true]:
        var window = initWindow(MOMENTS, BONES, straps = [1])
        for i in 0..<MOMENTS:
          var row = guess.toRow
          row[Part.Hand] = guess.toRow(spread = 0.4)[Part.Hand]
          window.guess(i, row)
          window.see(0, i, arm.sighted(CAMERAS[0]))
          if is_worn: window.point(0, i, (arm[Part.Hand] - arm[Part.Elbow]).unit)
        window.settle
        let miss = window[MIDDLE].off(Part.Hand, arm[Part.Hand]) / ARMS
        if is_worn: with_sensor += miss else: without += miss
    checkpoint $(without, with_sensor)
    check without > 0.2
    check with_sensor < 0.5 * without


  test "hands that are joined come to palm apart, off either side, and others stay":
    var rng = initRand(2107)
    for round in 0..<ARMS:
      var arm = rng.drawn
      let
        far = if round mod 2 == 0: 0.24 else: 0.03
        off = rng.way * far
      for i in 0..<MOMENTS: arm[i][Part.Held] = arm[i][Part.Hand] + off
      for (chance, is_joined) in [(0.999, true), (0.02, false)]:
        var window = initWindow(MOMENTS, BONES, pairs = PAIRS)
        for i in 0..<MOMENTS:
          window.guess(i, arm[i].toRow)
          window.join(0, i, chance)
        window.settle
        let
          (a, b) = (window[MIDDLE][Part.Hand].get.value, window[MIDDLE][Part.Held].get.value)
          gap = sqrt((a[0]-b[0])^2 + (a[1]-b[1])^2 + (a[2]-b[2])^2)
        if is_joined: check abs(gap - REACH_TOUCH) < 0.04
        else: check abs(gap - far) < 0.02


  test "limb that guess has in body comes out, and one that stands clear stays":
    # Lay forearm across trunk that runs from shoulder to held part, so deep in it or clear of it.
    for (off, is_clear) in [(0.05, false), (0.02, false), (0.13, true), (0.20, true)]:
      let arm: array[Part, Vector] = [
        Part.Shoulder: (0.0, 0.0, 1.4), Part.Elbow: (off, 0.15, 1.15),
        Part.Hand: (off, -0.15, 1.15), Part.Held: (0.0, 0.0, 0.9)]
      var window = initWindow[Part](MOMENTS, [], solids = SOLIDS, aparts = [[0, 1]])
      for i in 0..<MOMENTS: window.guess(i, arm.toRow)
      window.settle
      let
        row = window[MIDDLE]
        (elbow, hand) = (row[Part.Elbow].get.value, row[Part.Hand].get.value)
        (shoulder, held) = (row[Part.Shoulder].get.value, row[Part.Held].get.value)
        gap = 0.5 * (elbow[0] + hand[0]) - 0.5 * (shoulder[0] + held[0])
      if is_clear: check window[MIDDLE].off(Part.Hand, arm[Part.Hand]) < 1e-4
      else: check gap > 0.105 and gap < 0.14


  test "limbs that cross at one place part, and so do joined hands that guess puts at one":
    # They stayed there, since no way led from one to other (2026-12-28).
    for off in [0.0, 1e-13, 1e-9]:
      let arm: array[Part, Vector] = [
        Part.Shoulder: (0.0, 0.0, 1.4), Part.Elbow: (off, 0.15, 1.15),
        Part.Hand: (off, -0.15, 1.15), Part.Held: (0.0, 0.0, 0.9)]
      var window = initWindow[Part](MOMENTS, [], solids = SOLIDS, aparts = [[0, 1]])
      for i in 0..<MOMENTS: window.guess(i, arm.toRow)
      window.settle
      for i in 0..<MOMENTS:
        let row = window[i]
        check closest(
          row.place(Part.Elbow), row.place(Part.Hand), row.place(Part.Shoulder),
          row.place(Part.Held)).gap > 0.105
    var rng = initRand(2110)
    for _ in 0..<ARMS:
      var arm = rng.drawn
      for i in 0..<MOMENTS: arm[i][Part.Held] = arm[i][Part.Hand]
      var window = initWindow(MOMENTS, BONES, pairs = PAIRS)
      for i in 0..<MOMENTS:
        window.guess(i, arm[i].toRow)
        window.join(0, i, 0.999)
      window.settle
      for i in 0..<MOMENTS:
        let gap = distance(window[i].place(Part.Hand), window[i].place(Part.Held))
        check abs(gap - REACH_TOUCH) < 0.04


  test "sight that part lies far off, or behind, draws nothing and leaves each number whole":
    # Far one made cost and slope no number at all, and one behind drew as right one (2026-12-28).
    var rng = initRand(2111)
    for _ in 0..<ARMS:
      let arm = rng.drawn
      for (far, is_behind) in [(30.0, false), (1e3, false), (0.03, true), (0.4, true)]:
        var window = initWindow(MOMENTS, BONES)
        for i in 0..<MOMENTS:
          window.guess(i, arm[i].toRow)
          var sights: array[Part, Sight]
          for part in Part:
            # Lay line that passes part so far off, from camera that has part ahead or behind.
            let
              way = rng.way
              aside = cross(way, rng.way).unit.get
              back = if is_behind: -4.0 else: 4.0
            sights[part] = Sight(
              at: arm[i][part] + aside * far - way * back, chance: 0.95, way: way)
          window.see(0, i, sights)
        window.settle
        for i in 0..<MOMENTS:
          for part in Part:
            check window[i].off(part, arm[i][part]) < 1e-3
            check float32(window[i][part].get.trust) == float32(toTrust(SPREAD_GUESS / sqrt(3.0)))


  test "number that is none, chance past one, and way that is not one long are refused":
    # Each made every place of window no number, and nothing said why (2026-12-28).
    var
      rng = initRand(2112)
      window = initWindow(MOMENTS, BONES, straps = [1], pairs = PAIRS)
    let
      arm = rng.drawn
      row = arm[0].toRow
    for wrong in [float32(NaN), float32(Inf)]:
      var off = row
      off[Part.Hand].get.value[1] = wrong
      expect AssertionDefect: window.guess(0, off)
      off = row
      off[Part.Hand].get.trust = Trust(wrong)
      expect AssertionDefect: window.guess(0, off)
    for chance in [-0.1, 1.1, NaN]:
      expect AssertionDefect: window.join(0, 0, chance)
      expect AssertionDefect: window.see(0, 0, arm[0].sighted(CAMERAS[0], chance))
    for long in [0.0, 0.9, 1.1, NaN]:
      expect AssertionDefect: window.point(0, 0, some((long, 0.0, 0.0)))
      expect AssertionDefect:
        window.see(0, 0, [Part.Shoulder: Sight(chance: 0.5, way: (long, 0.0, 0.0)),
          Part.Elbow: Sight(), Part.Hand: Sight(), Part.Held: Sight()])
    for length in [0.0, -0.3, NaN]:
      expect AssertionDefect:
        discard initWindow[Part](MOMENTS, [Bone[Part](length: length)])
    window.point(0, 0, none(Vector))
    window.see(0, 0, default(array[Part, Sight]))  # Default saw nothing, so it needs no way.


  test "sight that is likelier right pulls harder, and says more":
    var
      rng = initRand(2108)
      misses: array[2, float]
    for _ in 0..<ARMS:
      let
        arm = rng.drawn
        guess = rng.missed(arm)
      var trusts: array[3, float]
      for sure, chance in [0.0, 0.2, 0.95]:
        var window = initWindow(MOMENTS, BONES)
        for i in 0..<MOMENTS:
          window.guess(i, guess[i].toRow)
          window.see(0, i, arm[i].sighted(CAMERAS[0], chance))
        window.settle
        trusts[sure] = float(window[MIDDLE][Part.Shoulder].get.trust)
        if sure > 0:
          misses[sure-1] += window[MIDDLE].off(Part.Shoulder, arm[MIDDLE][Part.Shoulder])
      check abs(trusts[0] - float(toTrust(SPREAD_GUESS / sqrt(3.0)))) < 1e-3
      check trusts[1] > trusts[0] and trusts[2] > trusts[1]
      # Sight that is right tells two ways of three, and counts for half.
      check trusts[2] <= trusts[0] + WEIGHT_SIGHT / SPREAD_SIGHT^2 * 2.0 / 3.0 + 1e-3
    check misses[1] < misses[0]


  test "each camera that sees part adds to what it is worth":
    var rng = initRand(2114)
    for _ in 0..<ARMS:
      let arm = rng.drawn
      var trusts: array[4, float]
      for seen, cameras in [{0'u8}, {1'u8}, {0'u8, 1}, {}]:
        var window = initWindow(MOMENTS, BONES, cameras = 2)
        for i in 0..<MOMENTS:
          window.guess(i, arm[i].toRow)
          for camera in 0..1:
            if uint8(camera) in cameras: window.see(camera, i, arm[i].sighted(CAMERAS[camera]))
        window.settle
        trusts[seen] = float(window[MIDDLE][Part.Hand].get.trust)
      check trusts[0] > trusts[3] and trusts[1] > trusts[3]
      check abs(trusts[2] + trusts[3] - trusts[0] - trusts[1]) < 0.02 * trusts[2]


  test "slope that settling goes down is slope of cost, and no answer costs more than guess":
    # Draw all sources at odds with each other, so that each term pulls.
    privateAccess(Window[Part])
    const step = 1e-5
    var rng = initRand(2109)
    for _ in 0..<ARMS:
      let
        arm = rng.drawn
        guess = rng.missed(arm)
      var window = initWindow(
        MOMENTS, BONES, cameras = 2, straps = [0, 1], pairs = PAIRS, solids = SOLIDS,
        aparts = [[0, 1]], footings = [FOOTING_ARM], beat = BEAT)
      for i in 0..<MOMENTS:
        window.guess(i, guess[i].toRow)
        for camera in 0..1: window.see(camera, i, rng.missed(arm)[i].sighted(CAMERAS[camera], 0.7))
        for sensor in 0..1: window.point(sensor, i, some(rng.way))
        window.join(0, i, rng.rand(1.0))
      var places, slope: Work[Part]
      for i in 0..<MOMENTS:
        places.add rng.missed(arm)[i]
        slope.add default(array[Part, Vector])
      window.said.weigh(places)
      window.said.gather(places, slope, as_pull = true)
      let
        (moment, part, way) = (rng.rand(MOMENTS - 1), rng.rand(Part.low..Part.high), rng.way)
        at = places[moment][part]
      places[moment][part] = at + way * step
      let above = window.said.cost(places)
      places[moment][part] = at - way * step
      let below = window.said.cost(places)
      check abs((above - below) / (2.0 * step) - dot(slope[moment][part], way)) <
        1e-3 * max(1.0, norm(slope[moment][part]))

      # Settle, and hold answer to guess.
      window.settle
      var guessed: Work[Part]
      for i in 0..<MOMENTS: guessed.add guess[i]
      check window.said.cost(window.places) < window.said.cost(guessed)


  test "part that model leaves out is not settled, and takes nothing from others":
    var rng = initRand(2106)
    let arm = rng.drawn
    var window = initWindow(MOMENTS, BONES)
    for i in 0..<MOMENTS:
      var row = arm[i].toRow
      row[Part.Hand] = none(Reading[3])
      window.guess(i, row)
      window.see(0, i, arm[i].sighted(CAMERAS[0]))
    window.settle
    for i in 0..<MOMENTS:
      check window[i][Part.Hand].isNone
      check window[i].off(Part.Elbow, arm[i][Part.Elbow]) < 1e-3


  test "no answer costs more than guess, however far sources part":
    # Lines that rounds take lie far off cost here, so that whole step goes over it at times.
    privateAccess(Window[Part])
    var rng = initRand(1)
    for _ in 0..<WILD:
      var window = initWindow(
        MOMENTS, BONES, cameras = 2, pairs = PAIRS, solids = SOLIDS, aparts = [[0, 1]])
      for i in 0..<MOMENTS:
        var wild: array[3, array[Part, Vector]]
        for places in wild.mitems:
          for part, at in ARM_RESTING: places[part] = at + rng.way * rng.rand(1.0)
        window.guess(i, wild[0].toRow)
        for camera in 0..1:
          window.see(camera, i, wild[1+camera].sighted(CAMERAS[camera], rng.rand(1.0)))
        window.join(0, i, rng.rand(1.0))
      for moment, part, at, trust in window.said.guessed: window.places[moment][part] = at
      let before = window.said.cost(window.places)
      window.settle
      check window.said.cost(window.places) <= before


  test "dancer whose trunk guess has behind feet comes back over them, as far as trust in it lets":
    # Two readings of one gap share it by their squares: guess of trunk and feet, and balance.
    #   Weight takes 0.6 and 0.4 of its two parts, and middle between feet takes half of each.
    const off = 0.25
    for even in [0.05, 0.10]:
      var guess: array[MOMENTS, array[Joint, Vector]]
      for i in 0..<MOMENTS:
        guess[i] = UPRIGHT
        for joint in [Joint.Chest, Joint.Hips]: guess[i][joint] = UPRIGHT[joint] + (0.0, off, 0.0)
      let
        (kept, stood) = (settledOn(guess, [], even), settledOn(guess, FOOTINGS, even))
        square = even * even / 3.0 * (0.6 * 0.6 + 0.4 * 0.4 + 0.5 * 0.5 + 0.5 * 0.5)
        balance = SPREAD_BALANCE * SPREAD_BALANCE / WEIGHT_BALANCE
        left = off * balance / (balance + square)
      func gap(at: array[Joint, Vector]): float =
        ## Measure how far weight stands behind middle between feet.
        0.6 * at[Joint.Chest].y + 0.4 * at[Joint.Hips].y -
          0.5 * (at[Joint.FootLeft].y + at[Joint.FootRight].y)
      check abs(kept[MIDDLE].gap - off) < 1e-4  # Float32 of row.
      check abs(stood[MIDDLE].gap - left) < 0.05 * left  # Ends of window ask for no balance.
      check stood[MIDDLE][Joint.Hips].y < guess[MIDDLE][Joint.Hips].y  # Trunk and feet each give.
      check stood[MIDDLE][Joint.FootLeft].y > guess[MIDDLE][Joint.FootLeft].y
      for joint in Joint: check abs(stood[MIDDLE][joint].z - guess[MIDDLE][joint].z) < 1e-4


  test "dancer who stands between feet, or on one of them, stays as guess has them":
    for share in [0.0, 0.3, 0.5, 1.0]:
      var guess: array[MOMENTS, array[Joint, Vector]]
      for i in 0..<MOMENTS:
        guess[i] = UPRIGHT
        for joint in [Joint.Chest, Joint.Hips]:
          guess[i][joint].x = UPRIGHT[Joint.FootLeft].x * (1.0 - share) +
            UPRIGHT[Joint.FootRight].x * share
      let stood = settledOn(guess, FOOTINGS)
      for i in 0..<MOMENTS:
        for joint in Joint: check distance(stood[i][joint], guess[i][joint]) < 1e-4


  test "dancer who speeds up may lean into it, and one who does not may not":
    # Speed up trunk and feet alike, with trunk ahead by what push of floor asks for.
    const speeding = 2.0  # Metres for each second and second, as dancers do half of time.
    let ahead = speeding * (0.6 * UPRIGHT[Joint.Chest].z + 0.4 * UPRIGHT[Joint.Hips].z) / EARTH
    var speeds, stands: array[MOMENTS, array[Joint, Vector]]
    for i in 0..<MOMENTS:
      let t = float(i - MIDDLE) * BEAT
      for joint in Joint:
        let lean = if joint in {Joint.Chest, Joint.Hips}: ahead else: 0.0
        stands[i][joint] = UPRIGHT[joint] + (0.0, lean, 0.0)
        speeds[i][joint] = stands[i][joint] + (0.0, 0.5 * speeding * t * t, 0.0)
    let (sped, stood) = (settledOn(speeds, FOOTINGS), settledOn(stands, FOOTINGS))
    for joint in Joint: check distance(sped[MIDDLE][joint], speeds[MIDDLE][joint]) < 1e-3
    check distance(stood[MIDDLE][Joint.Hips], stands[MIDDLE][Joint.Hips]) > 0.1 * ahead


  test "balance with no beat, or whose shares do not make one, is refused":
    var heavy = FOOTINGS[0]
    heavy.shares[Joint.Chest] = 0.7
    expect AssertionDefect: discard initWindow[Joint](MOMENTS, [], footings = FOOTINGS)
    expect AssertionDefect: discard initWindow[Joint](MOMENTS, [], footings = [heavy], beat = BEAT)
