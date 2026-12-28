## Hold tilt of camera on stand to one that is known, off dancers drawn before it.
##   Dancers step over floor and lean each way, and reader misses each mark by little.
##   Not covered: real reader and real room. Probe outside tree tried 20 real cameras, and record
##     gives its figures.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import ../../capture/tilts
import ../../couple/figure
import ../../simulation/vector


const
  MOMENTS = 300  ## Draw half minute, ten moments each second.
  STATURES: array[Dancer, float] = [Dancer.Lead: 1.80, Dancer.Follow: 1.66]
  SHARES: array[Mark, float] = [Mark.Foot: 0.078, Mark.Hip: 0.53, Mark.Chest: 0.82, Mark.Ear: 0.932]
  OPENING = degToRad(42.0)  ## Open camera so far from top to bottom, as phone held sideways.
  ASPECT = 16.0 / 9.0
  LEAN = degToRad(5.0)  ## Let dancer lean so far, on spread, each way.
  MISS = 0.004  ## Let reader miss mark by so much, in heights of picture: 4 pixels of 1,080.
  STANDS: array[5, tuple[down, roll, high: float]] = [
    (0.0, 0.0, 1.3), (14.0, -6.0, 1.9), (28.0, 4.0, 2.4), (-6.0, 9.0, 0.7), (10.0, 20.0, 1.5)]
    ## Hold camera so, in degrees and metres: level, off shelf, off high shelf, off chair, askew.


func stand(down, roll, high: float): Camera =
  ## Stand camera as tripod does, by where it looks.
  let at: Vector = (0.0, 0.0, high)
  initCamera(at, at + (0.0, cos(degToRad(down)), -sin(degToRad(down))), OPENING, ASPECT)
    .rolled(degToRad(roll))


func danced(rng: var Rand; cameras: openArray[Camera]; swaps = 0.0): seq[Glimpse] =
  ## Let both dance before camera, or before each one in turn, in as many equal parts.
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
          (1.1 * sin(0.21 * t) + 0.35 * side * cos(0.9 * t), 4.2 + 0.9 * cos(0.17 * t), 0.0)
        lean = [rng.gauss(0.0, LEAN), rng.gauss(0.0, LEAN)]
      both[who].dancer = who
      for mark, share in SHARES:
        let
          high = share * STATURES[who]
          over = high - SHARES[Mark.Foot] * STATURES[who]
          seen = camera.seen(feet + (over * lean[0], over * lean[1], high))
        if seen.isNone: continue
        both[who].marks[mark] = some([
          seen.get.across + rng.gauss(0.0, MISS), seen.get.down + rng.gauss(0.0, MISS)])
    for mark in Mark:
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
        told = rng.danced([camera], swaps = 0.15).tilted(STATURES, camera.focal, some(high))
      require told.isSome
      checkpoint $(down, roll, high, told.get.off(camera))
      check told.get.off(camera) < 0.6


  test "camera that was knocked during dance says that its halves part":
    var rng = initRand(2403)
    let
      cameras = [stand(6.0, 0.0, 1.4), stand(13.0, 0.0, 1.4)]
      told = rng.danced(cameras).tilted(STATURES, cameras[0].focal, some(1.4))
    require told.isSome
    check abs(radToDeg(told.get.apart) - 7.0) < 0.8


  test "dance that shows too few feet tells no tilt, and lens or dancer of no size is refused":
    var rng = initRand(2404)
    let camera = stand(5.0, 0.0, 1.4)
    var glimpses = rng.danced([camera])
    check glimpses.tilted(STATURES, camera.focal).isSome
    for count in [GLIMPSES_LEAST, GLIMPSES_LEAST - 1, 0]:  # Second half keeps so many feet.
      var kept = glimpses
      for i in MOMENTS + count ..< kept.len: kept[i].marks[Mark.Foot] = none(array[2, float])
      check kept.tilted(STATURES, camera.focal).isSome == (count == GLIMPSES_LEAST)
    check newSeq[Glimpse]().tilted(STATURES, camera.focal).isNone
    for focal in [0.0, -1.0, NaN]:
      expect AssertionDefect: discard glimpses.tilted(STATURES, focal)
    expect AssertionDefect: discard glimpses.tilted([1.8, 0.0], camera.focal)
