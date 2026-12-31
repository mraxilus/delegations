## Hold path of camera that walks to one that is known, off bodies drawn before it.
##   Hand walks round couple and shakes. Reader misses each part by little, or puts it elsewhere.
##   Not covered: bodies that some other camera placed wrong as whole, and hand of real person.
##     Probe outside tree tried measured couples, and record gives its figures.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, random, unittest]
from std/importutils import privateAccess

import ../../capture/[paths, poses]
from ../../capture/paths {.all.} import Look, cost, missed
import ../../simulation/vector


type Part {.pure.} = enum  #  Define some parts of couple, without names of their own.
  A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, P, Q, R, S, T, U, V, W, X


const
  MOMENTS = 80  ## Walk for eight seconds, ten moments each.
  STEP = 0.1
  WALKS = 4  ## Draw so many walks in each law.
  OPENING = degToRad(45.0)
  ASPECT = 16.0 / 9.0
  MISS_BODY = 0.05  ## Let other sources place each part so far off, in metres along each axis.
  MISS_SPOT = 0.005  ## Let reader miss each part by so much, in heights of picture.


type Walk = object  #  Define hand that films, and what it and other sources know of couple.
  cameras: seq[Camera]
  truths: seq[array[Part, Vector]]
  places: seq[Row[Part, 3]]
  spots: seq[array[Part, Sighting]]


func toReading(at: Vector): Reading[3] =
  ## Say place as window of all sources gives it.
  Reading[3](trust: toTrust(0.05), value: [float32(at.x), float32(at.y), float32(at.z)])


func toRow(places: array[Part, Vector]): Row[Part, 3] =
  ## Say each place so.
  for part, at in places: result[part] = some(at.toReading)


func walked(
  rng: var Rand; body, spot, strays: float; is_even = false; step = STEP; roll = 0.0
): Walk =
  ## Walk round couple, and miss bodies and spots by so much; share of spots strays anywhere.
  ##   Even walk goes straight past couple, and never turns phone.
  var shape: array[Part, Vector]
  for at in shape.mitems:
    at = (rng.rand(-0.6..0.6), rng.rand(-0.6..0.6), rng.rand(0.1..1.7))
  let (begins, pace, sways) = (rng.rand(TAU), rng.rand(0.2..0.5), rng.rand(1.0..2.5))
  for i in 0..<MOMENTS:
    let
      t = step * float(i)
      round = begins + 0.9 * sin(pace * t)
      side = pace * (t - 4.0)
      camera =
        if is_even: initCamera((side, -3.5, 1.4), (side, 0.0, 1.0), OPENING, ASPECT)
        else:
          initCamera(
            (3.2 * cos(round), 3.2 * sin(round), 1.5 + 0.1 * sin(t)),
            (0.3 * sin(0.8 * t), 0.2, 1.0 + 0.05 * sin(sways * t)), OPENING, ASPECT)
            .rolled(roll + 0.05 * sin(sways * t))
    var
      truth, guess: array[Part, Vector]
      spots: array[Part, Sighting]
    for part, at in shape:
      truth[part] = at + (0.3 * sin(0.5 * t), 0.2 * cos(0.4 * t), 0.0)
      guess[part] = truth[part] +
        (rng.gauss(0.0, 1.0), rng.gauss(0.0, 1.0), rng.gauss(0.0, 1.0)) * body
      let seen = camera.seen(truth[part])
      if seen.isNone: continue
      spots[part] = Sighting(
        across: seen.get.across + rng.gauss(0.0, spot), chance: 0.9,
        down: seen.get.down + rng.gauss(0.0, spot))
      if rng.rand(1.0) < strays:
        spots[part] = Sighting(across: rng.rand(-0.8..0.8), chance: 0.6, down: rng.rand(-0.5..0.5))
    result.cameras.add camera
    result.truths.add truth
    result.places.add guess.toRow
    result.spots.add spots


func off(path: seq[Camera], walk: Walk): tuple[place, turn: seq[float]] =
  ## Measure how far each camera stands off, in metres, and points off, in degrees, least first.
  for i, camera in path:
    result.place.add distance(camera.at, walk.cameras[i].at)
    result.turn.add radToDeg(max(
      float(angleBetween(camera.ahead, walk.cameras[i].ahead)),
      float(angleBetween(camera.up, walk.cameras[i].up))))
  sort result.place
  sort result.turn


suite "Internal: Paths":
  test "camera that moves evenly is found exactly, where bodies and picture are exact":
    var rng = initRand(2501)
    for _ in 0..<WALKS:
      let
        walk = rng.walked(body = 0.0, spot = 0.0, strays = 0.0, is_even = true)
        path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, STEP)
      require path.isSome and path.get.cameras.len == MOMENTS
      check path.get.fit > 0.99
      let off = path.get.cameras.off(walk)
      checkpoint $(off.place[^1], off.turn[^1])
      check off.place[^1] < 1e-3 and off.turn[^1] < 0.02
      for camera in path.get.cameras:
        check camera.focal == walk.cameras[0].focal and camera.aspect == ASPECT


  test "hand that shakes is smoothed by little at each pace of film, where all else is exact":
    var rng = initRand(2506)
    # Fast film shows less of walk in as many moments, and slow one bends more between two.
    for (step, looseness) in [(STEP, 1.0), (1.0 / 30.0, 2.5), (0.2, 3.0)]:
      for _ in 0..<WALKS:
        let
          walk = rng.walked(body = 0.0, spot = 0.0, strays = 0.0, step = step)
          path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, step)
        require path.isSome
        let off = path.get.cameras.off(walk)
        checkpoint $(step, off.place[MOMENTS div 2], off.place[^1], off.turn[^1])
        check off.place[MOMENTS div 2] < 0.002 * looseness and off.place[^1] < 0.04 * looseness
        check off.turn[MOMENTS div 2] < 0.03 * looseness and off.turn[^1] < 0.4 * looseness


  test "smoothing takes noise of reader out by as much time, whatever pace film has":
    var
      rng = initRand(2512)
      offs: array[2, seq[float]]
    for i, step in [STEP, STEP / 4.0]:
      for _ in 0..<WALKS:
        let
          walk = rng.walked(body = 0.0, spot = 4.0 * MISS_SPOT, strays = 0.0, step = step)
          path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, step)
        require path.isSome
        offs[i].add path.get.cameras.off(walk).place[MOMENTS div 2]
      sort offs[i]
    checkpoint $offs
    check offs[1][WALKS div 2] < 0.9 * offs[0][WALKS div 2]  # Four times as many looks help.


  test "camera that walks and shakes is found, though bodies are guesses and some spots stray":
    var rng = initRand(2502)
    for _ in 0..<WALKS:
      let
        walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.15)
        path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, STEP)
      require path.isSome
      let off = path.get.cameras.off(walk)
      checkpoint $(off.place[MOMENTS div 2], off.place[^1], off.turn[MOMENTS div 2], off.turn[^1])
      check off.place[MOMENTS div 2] < 0.095 and off.place[^1] < 0.24
      check off.turn[MOMENTS div 2] < 1.25 and off.turn[^1] < 3.5


  test "phone on its side is found, and wrong zoom still sends sights past their parts":
    var rng = initRand(2513)
    for roll in [-0.5 * PI, 0.5 * PI]:
      for _ in 0..<WALKS:
        let
          walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.15, roll = roll)
          focal = walk.cameras[0].focal
          path = walk.spots.pathed(walk.places, focal, ASPECT, STEP)
        require path.isSome
        let off = path.get.cameras.off(walk)
        checkpoint $(roll, off.place[^1], off.turn[^1])
        check off.place[^1] < 0.3 and off.turn[^1] < 4.5
        for zoom in [2.0 / 3.0, 1.5]:
          let other = walk.spots.pathed(walk.places, focal * zoom, ASPECT, STEP)
          require other.isSome
          checkpoint $(zoom, path.get.fit, other.get.fit)
          check other.get.fit > path.get.fit - 0.05


  test "film of ten moments is enough, and part that no source placed is passed over":
    var rng = initRand(2514)
    for _ in 0..<WALKS:
      var walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
      for places in walk.places.mitems:
        for place in places.mitems:
          if rng.rand(1.0) < 0.2: place = none(Reading[3])
      let path = walk.spots[0..<MOMENTS_FIRST]
        .pathed(walk.places[0..<MOMENTS_FIRST], walk.cameras[0].focal, ASPECT, STEP)
      require path.isSome
      for i, camera in path.get.cameras:
        checkpoint $(i, distance(camera.at, walk.cameras[i].at))
        check distance(camera.at, walk.cameras[i].at) < 0.35


  test "fit falls as more spots stray, and path of film that half fits is still given":
    for seed in 0..<WALKS:
      var last = 1.0
      for strays in [0.0, 0.2, 0.4]:
        var rng = initRand(2520 + seed)
        let
          walk = rng.walked(MISS_BODY, MISS_SPOT, strays)
          path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, STEP)
        require path.isSome
        checkpoint $(seed, strays, path.get.fit)
        check path.get.fit < last - 0.05
        last = path.get.fit
      check last in 0.4..0.65


  test "reader that takes each dancer for other one is found out, and path is same":
    var
      rng = initRand(2515)
      others: array[Part, Part]
    for part in Part: others[part] = Part((ord(part) + 12) mod 24)

    # Draw couple whose one dancer stands as other does from far side, but for so many metres.
    for unlike in [0.0, 0.15, 0.6]:
      for _ in 0..<WALKS:
        var
          walk = rng.walked(body = 0.0, spot = 0.0, strays = 0.0)
          aside: array[Part, Vector]
        for at in aside.mitems:
          at = (rng.rand(-1.0..1.0), rng.rand(-1.0..1.0), rng.rand(-0.5..0.5)) * unlike
        for i in 0..<MOMENTS:
          for part in Part.A..Part.L:
            let at = walk.truths[i][part]
            for (which, place) in [
              (part, at), (others[part], (-at.x, -at.y, at.z) + aside[part]),
            ]:
              walk.places[i][which] = some(place.toReading)
              let seen = walk.cameras[i].seen(place)
              walk.spots[i][which] =
                if seen.isNone: Sighting()
                else: Sighting(across: seen.get.across, chance: 0.9, down: seen.get.down)
        var swapped = walk.spots
        for i, spots in swapped.mpairs:
          for part in Part: spots[others[part]] = walk.spots[i][part]
        let
          focal = walk.cameras[0].focal
          path = walk.spots.pathed(walk.places, focal, ASPECT, STEP)
          fooled = swapped.pathed(walk.places, focal, ASPECT, STEP)
          named = walk.spots.pathed(walk.places, others, focal, ASPECT, STEP)
          found = swapped.pathed(walk.places, others, focal, ASPECT, STEP)
        checkpoint $(unlike, path.isSome, fooled.isSome, named.isSome, found.isSome)
        check path.isSome
        # Couple that looks same from both sides tells nobody which naming holds.
        check fooled.isSome == (unlike < 0.3)
        check named.isSome == (unlike > 0.0) and found.isSome == (unlike > 0.0)
        if named.isNone or found.isNone: continue
        check not named.get.is_swapped and found.get.is_swapped
        check named.get.cameras == path.get.cameras and found.get.cameras == path.get.cameras


  test "moments that show nobody, or two parts elsewhere, are bridged by ones beside them":
    var rng = initRand(2503)
    for _ in 0..<WALKS:
      var walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
      for i in 40..<48:
        walk.spots[i] = default(array[Part, Sighting])
        if i in 42..<45:
          for part in [Part.A, Part.B]:
            walk.spots[i][part] = Sighting(
              across: rng.rand(-0.8..0.8), chance: 0.6, down: rng.rand(-0.5..0.5))
      let path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, STEP)
      require path.isSome
      for i in 40..<48:
        let
          place = distance(path.get.cameras[i].at, walk.cameras[i].at)
          turn = radToDeg(float(angleBetween(path.get.cameras[i].ahead, walk.cameras[i].ahead)))
        checkpoint $(i, place, turn)
        check place < 0.35 and turn < 8.0
      for i, fit in path.get.fits:
        checkpoint $(i, fit)
        check (if i in 40..<48 and i notin 42..<45: fit == 0.0 else: i in 42..<45 or fit > 0.4)


  test "spots that reader itself doubts count for little, though they agree and are most":
    var rng = initRand(2509)
    for _ in 0..<WALKS:
      var walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
      for spots in walk.spots.mitems:
        for part in Part.A..Part.N:
          if spots[part].chance == 0.0: continue
          spots[part].across += 0.12
          spots[part].chance = 0.02
      let path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, STEP)
      require path.isSome
      let off = path.get.cameras.off(walk)
      checkpoint $(off.place[MOMENTS div 2], off.turn[MOMENTS div 2])
      check off.place[MOMENTS div 2] < 0.15 and off.turn[MOMENTS div 2] < 2.4


  test "part behind camera shows nothing, and costs more than one passed by at half metre":
    privateAccess(Look)
    let
      camera = initCamera((0.0, -3.0, 1.0), (0.0, 0.0, 1.0), OPENING, ASPECT)
      spot = Sighting(across: 0.0, chance: 0.9, down: 0.0)
      behind = Look(place: (0.0, -6.0, 1.0), spot: spot)  # Straight behind: it would draw as spot.
      beside = Look(place: (0.5, 0.0, 1.0), spot: spot)
    check camera.missed(behind).weight == 0.0
    check camera.missed(beside).weight > 0.0
    check camera.cost([behind]) > camera.cost([beside])


  test "sight of camera runs through part that it saw":
    var rng = initRand(2504)
    let walk = rng.walked(body = 0.0, spot = 0.0, strays = 0.0)
    for i, camera in walk.cameras:
      for part, at in walk.truths[i]:
        if walk.spots[i][part].chance == 0.0: continue
        let sight = camera.sight(walk.spots[i][part])
        check sight.at == camera.at and sight.chance == 0.9
        check distance(sight.way, (at - camera.at).unit.get) < 1e-6


  test "path runs back from moments that show most, as film begins with half of couple":
    var rng = initRand(2507)
    for _ in 0..<WALKS:
      var walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
      for i in 0..<MOMENTS:
        if i < 5: walk.spots[i] = default(array[Part, Sighting])  # Nobody has come yet.
        elif i < 65:
          for part in Part.M..Part.X: walk.spots[i][part] = Sighting()
      let path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, STEP)
      require path.isSome
      for i in 5..<MOMENTS:
        checkpoint $(i, distance(path.get.cameras[i].at, walk.cameras[i].at))
        check distance(path.get.cameras[i].at, walk.cameras[i].at) < 0.5


  test "film that never shows enough of couple gives no path":
    var
      rng = initRand(2505)
      walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
    let focal = walk.cameras[0].focal
    check newSeq[array[Part, Sighting]]().pathed(newSeq[Row[Part, 3]](), focal, ASPECT, STEP).isNone
    check walk.spots[0 ..< MOMENTS_FIRST - 1]
      .pathed(walk.places[0 ..< MOMENTS_FIRST - 1], focal, ASPECT, STEP).isNone
    for spots in walk.spots.mitems:
      for i in int(SURE_LEAST) - 1 .. ord(Part.high): spots[Part(i)] = Sighting()
    check walk.spots.pathed(walk.places, focal, ASPECT, STEP).isNone


  test "marks of nobody, which reader hardly believes, neither begin path nor lead it off":
    var rng = initRand(2510)
    for _ in 0..<WALKS:
      var walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
      proc blur(walk: var Walk; i: int) =
        ## Name each part anywhere, as reader does where picture shows nobody.
        for spot in walk.spots[i].mitems:
          spot = Sighting(across: rng.rand(-0.8..0.8), chance: 0.1, down: rng.rand(-0.5..0.5))
      for i in 0..<30: walk.blur(i)
      let path = walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, STEP)
      require path.isSome
      for i in 30..<MOMENTS:
        checkpoint $(i, distance(path.get.cameras[i].at, walk.cameras[i].at))
        check distance(path.get.cameras[i].at, walk.cameras[i].at) < 0.4
      for i in 30..<MOMENTS: walk.blur(i)
      check walk.spots.pathed(walk.places, walk.cameras[0].focal, ASPECT, STEP).isNone


  test "path that picture hardly fits is refused, as one of parts that stand elsewhere":
    var rng = initRand(2511)
    for _ in 0..<WALKS:
      let
        walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
        other = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
      check walk.spots.pathed(other.places, walk.cameras[0].focal, ASPECT, STEP).isNone


  test "lens of no size, moments that do not match and spots that are no numbers are refused":
    var
      rng = initRand(2508)
      walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
    let focal = walk.cameras[0].focal
    for wrong in [0.0, -1.0, NaN, Inf]:
      expect AssertionDefect: discard walk.spots.pathed(walk.places, wrong, ASPECT, STEP)
      expect AssertionDefect: discard walk.spots.pathed(walk.places, focal, wrong, STEP)
      expect AssertionDefect: discard walk.spots.pathed(walk.places, focal, ASPECT, wrong)
    expect AssertionDefect: discard walk.spots.pathed(walk.places[1..^1], focal, ASPECT, STEP)
    for wrong in [
      Sighting(across: NaN, chance: 0.9), Sighting(down: Inf, chance: 0.9), Sighting(chance: 2.0),
      Sighting(chance: NaN), Sighting(chance: -0.1),
    ]:
      walk.spots[30][Part.B] = wrong
      expect AssertionDefect: discard walk.spots.pathed(walk.places, focal, ASPECT, STEP)
    walk = rng.walked(MISS_BODY, MISS_SPOT, strays = 0.0)
    for wrong in [NaN, Inf, -Inf]:
      walk.places[30][Part.B] = some(Reading[3](
        trust: toTrust(0.05), value: [0'f32, float32(wrong), 1'f32]))
      walk.spots[30][Part.B] = Sighting(chance: 0.9)
      expect AssertionDefect: discard walk.spots.pathed(walk.places, focal, ASPECT, STEP)
