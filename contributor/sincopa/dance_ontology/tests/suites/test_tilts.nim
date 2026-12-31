## Hold tilt of camera on stand to one that is known, off dancers drawn before it.
##   Dancers step over floor and lean each way, and reader misses each mark by little.
##   Not covered: real reader and real room, and body of other shares.
##     Probe outside tree tried 20 real cameras, and record gives its figures.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import ../../capture/tilts
import ../../couple/figure
import ../../simulation/vector


const
  MOMENTS = 160  ## Draw 16 seconds, ten moments each: less would show too few feet.
  SEEDS = 2  ## Draw each far stand so often.
  STATURES: array[Dancer, float] = [Dancer.Lead: 1.80, Dancer.Follow: 1.66]
  SHARES: array[Landmark, float] = [
    Landmark.Foot: 0.078, Landmark.Hip: 0.53, Landmark.Chest: 0.82, Landmark.Ear: 0.932,
  ]
  OPENING = degToRad(42.0)  ## Open camera so far from top to bottom, as phone held sideways.
  ASPECT = 16.0 / 9.0
  LEAN = degToRad(5.0)  ## Let dancer lean so far, on spread, each way.
  MISS = 0.004  ## Let reader miss mark by so much, in heights of picture: 4 pixels of 1,080.
  STANDS: array[5, tuple[down, roll, high: float]] = [
    (0.0, 0.0, 1.3), (14.0, -6.0, 1.9), (28.0, 4.0, 2.4), (-6.0, 9.0, 0.7), (10.0, 20.0, 1.5)]
    ## Hold camera so, in degrees and metres: level, off shelf, off high shelf, off chair, askew.
  STANDS_FAR: array[5, tuple[down, roll, high, far: float]] = [
    (5.0, 0.0, 3.0, 8.0), (27.0, 0.0, 3.2, 12.0), (4.0, 40.0, 1.6, 6.0), (50.0, 0.0, 4.5, 4.2),
    (-9.0, 0.0, 0.3, 4.2)]
    ## Hold camera high and far from couple, twice, then rolled far, over them, and near floor.


func stand(down, roll, high: float): Camera =
  ## Stand camera as tripod does, by where it looks.
  let at: Vector = (0.0, 0.0, high)
  initCamera(at, at + (0.0, cos(degToRad(down)), -sin(degToRad(down))), OPENING, ASPECT)
    .rolled(degToRad(roll))


func danced(rng: var Rand; cameras: openArray[Camera]; swaps = 0.0; far = 4.2): seq[Glimpse] =
  ## Let both dance so far before camera, or before each one in turn, in as many equal parts.
  ##   With `swaps`, reader puts such share of marks on other dancer.
  for i in 0..<MOMENTS:
    let
      camera = cameras[i * cameras.len div MOMENTS]
      t = 0.1 * float(i)
    var both: array[Dancer, Glimpse]
    for who in Dancer:
      let
        side = float(2 * ord(who) - 1)
        feet: Vector =
          (1.1 * sin(0.21 * t) + 0.35 * side * cos(0.9 * t), far + 0.9 * cos(0.17 * t), 0.0)
        lean = [rng.gauss(0.0, LEAN), rng.gauss(0.0, LEAN)]
      both[who].dancer = who
      for mark, share in SHARES:
        let
          high = share * STATURES[who]
          over = high - SHARES[Landmark.Foot] * STATURES[who]
          seen = camera.seen(feet + (over * lean[0], over * lean[1], high))
        if seen.isNone: continue
        both[who].marks[mark] = some([
          seen.get.across + rng.gauss(0.0, MISS), seen.get.down + rng.gauss(0.0, MISS)])
    for mark in Landmark:
      if rng.rand(1.0) < swaps: swap both[Dancer.Lead].marks[mark], both[Dancer.Follow].marks[mark]
    for who in Dancer: result.add both[who]


func off(tilt: Tilt, camera: Camera): float =
  ## Measure angle between upright of tilt and that of camera, in degrees.
  let own = tilt.camera(camera.focal, camera.aspect)
  radToDeg(float(angleBetween(
    (own.right.z, own.up.z, own.ahead.z), (camera.right.z, camera.up.z, camera.ahead.z))))


suite "Internal: Tilts":
  test "camera on stand finds its tilt off dancers, and its height where nobody measured it":
    var rng = initRand(2401)
    for (down, roll, high) in STANDS:
      let
        camera = stand(down, roll, high)
        glimpses = rng.danced([camera])
        alone = glimpses.tilted(STATURES, camera.focal)
        told = glimpses.tilted(STATURES, camera.focal, some(high))
      require alone.isSome and told.isSome
      checkpoint $(down, roll, high, alone.get.off(camera), alone.get.high, told.get.off(camera))
      check alone.get.off(camera) < 1.0 and abs(alone.get.high - high) < 0.06
      check told.get.off(camera) < 0.5 and told.get.high == high
      check abs(radToDeg(told.get.down) - down) < 0.5 and abs(radToDeg(told.get.roll) - roll) < 0.5
      check radToDeg(told.get.apart) < 0.8


  test "marks that reader put on other dancer count for little":
    var rng = initRand(2402)
    for (down, roll, high) in STANDS:
      let
        camera = stand(down, roll, high)
        glimpses = rng.danced([camera], swaps = 0.15)
        alone = glimpses.tilted(STATURES, camera.focal)
        told = glimpses.tilted(STATURES, camera.focal, some(high))
      require alone.isSome and told.isSome
      checkpoint $(down, roll, high, alone.get.off(camera), told.get.off(camera))
      check alone.get.off(camera) < 1.6 and told.get.off(camera) < 0.8


  test "camera that stands high and far, rolled far, or over dancers finds its tilt":
    for seed in 0..<SEEDS:
      var rng = initRand(2410 + seed)
      for (down, roll, high, far) in STANDS_FAR:
        let
          camera = stand(down, roll, high)
          told = rng.danced([camera], far = far).tilted(STATURES, camera.focal, some(high))
        checkpoint $(seed, down, roll, high, far)
        require told.isSome
        check told.get.off(camera) < 1.5


  test "camera that was knocked during dance says that its halves part":
    var rng = initRand(2403)
    let
      cameras = [stand(6.0, 0.0, 1.4), stand(13.0, 0.0, 1.4)]
      told = rng.danced(cameras).tilted(STATURES, cameras[0].focal, some(1.4))
    require told.isSome
    check abs(radToDeg(told.get.apart) - 7.0) < 0.5


  test "camera of tilt stands over nought of floor, with lens and picture that caller gives":
    var rng = initRand(2405)
    let
      camera = stand(14.0, -6.0, 1.9)
      told = rng.danced([camera]).tilted(STATURES, camera.focal, some(1.9))
    require told.isSome
    let own = told.get.camera(camera.focal, ASPECT)
    check own.at == (0.0, 0.0, 1.9) and own.focal == camera.focal and own.aspect == ASPECT
    for place in [(0.4, 4.0, 1.1), (-0.8, 5.0, 0.3)]:  # Both see same place at same spot.
      let (here, there) = (own.seen(place), camera.seen(place))
      require here.isSome and there.isSome
      check abs(here.get.across - there.get.across) < 0.01
      check abs(here.get.down - there.get.down) < 0.01


  test "picture that cannot tell tilt gives none: feet alone, few bodies, and one on its head":
    var rng = initRand(2406)
    let
      camera = stand(5.0, 0.0, 1.4)
      glimpses = rng.danced([camera])
    var (feet, few, turned) = (glimpses, glimpses, glimpses)
    for i in 0..glimpses.high:
      for mark in Landmark.Hip..Landmark.Ear:
        feet[i].marks[mark] = none(array[2, float])
        if i mod 8 > 0: few[i].marks[mark] = none(array[2, float])  # Body shows now and then.
      for mark in Landmark:
        if turned[i].marks[mark].isSome:
          let seen = turned[i].marks[mark].get
          turned[i].marks[mark] = some([-seen[0], -seen[1]])
    let cut = rng.danced([stand(28.0, 0.0, 1.2)])  # It looks at floor, and sees no body whole.
    for high in [none(float), some(1.4)]:
      for blind in [feet, few, turned]: check blind.tilted(STATURES, camera.focal, high).isNone
    check cut.tilted(STATURES, camera.focal).isNone


  test "dance that shows too few feet tells no tilt, and lens or dancer of no size is refused":
    var rng = initRand(2404)
    let camera = stand(5.0, 0.0, 1.4)
    var glimpses = rng.danced([camera])
    check glimpses.tilted(STATURES, camera.focal).isSome
    for count in [GLIMPSES_LEAST, GLIMPSES_LEAST - 1, 0]:  # Second half keeps so many feet.
      var kept = glimpses
      for i in MOMENTS + count ..< kept.len: kept[i].marks[Landmark.Foot] = none(array[2, float])
      check kept.tilted(STATURES, camera.focal).isSome == (count == GLIMPSES_LEAST)
    check newSeq[Glimpse]().tilted(STATURES, camera.focal).isNone
    for focal in [0.0, -1.0, NaN, Inf]:
      expect AssertionDefect: discard glimpses.tilted(STATURES, focal)
    for stature in [0.0, NaN, Inf]:
      expect AssertionDefect: discard glimpses.tilted([1.8, stature], camera.focal)
    for high in [0.0, 0.1, -1.4, NaN, Inf]:  # Lens under feet sees nobody stand on floor.
      expect AssertionDefect: discard glimpses.tilted(STATURES, camera.focal, some(high))
    for wrong in [NaN, Inf]:
      for mark in [Landmark.Foot, Landmark.Ear]:
        var spoiled = glimpses
        spoiled[7].marks[mark] = some([0.1, wrong])
        expect AssertionDefect: discard spoiled.tilted(STATURES, camera.focal)
    for high in [14.0, 140.0]:  # Decimal that slipped, and centimetres.
      check glimpses.tilted(STATURES, camera.focal, some(high)).isNone
