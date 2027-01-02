## Hold spot that is found again in picture to place to which it was moved.
##
##   Pictures are drawn as slow waves, so shade between points is known, and so is each move.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, unittest]

import ../../capture/greys


const
  SIZE = (width: 240, height: 160)
  WAVES = 24  ## Add up so many waves, so that no place looks like other one.
  SIZES = 4
  SPOTS = 60
  MOVE_MOST = 9.0  ## Move picture by up to so many points each way.
  EDGE = 24.0  ## Take no spot so near edge, since patch leaves picture there.
  OFF_MOST = 0.08
    ## Let spot be found so many points off, in those of smaller picture: each shade is rounded.


type Wave = object  ## Define one wave of shade: how it runs across and down, and where it starts.
  across, down, start: float


proc waves(rng: var Rand): seq[Wave] =
  ## Draw waves, each 12 to 60 points long.
  for _ in 1..WAVES:
    let (way, rate) = (rng.rand(TAU), TAU / rng.rand(12.0..60.0))
    result.add Wave(across: rate * cos(way), down: rate * sin(way), start: rng.rand(TAU))


func drawn(waves: seq[Wave]; move: Spot; larger = 1.0; bright = 1.0): Halvings =
  ## Draw waves, moved by so many points, drawn so many times larger and so bright.
  var grey = Grey(width: SIZE.width, height: SIZE.height)
  for y in 0..<SIZE.height:
    for x in 0..<SIZE.width:
      let (u, v) = ((float(x) - move.x) / larger, (float(y) - move.y) / larger)
      var sum = 0.0
      for wave in waves: sum += sin(wave.across * u + wave.down * v + wave.start)
      grey.cells.add uint8(clamp(round(128.0 + bright * 14.0 * sum), 0.0, 255.0))
  grey.halvings(SIZES)



suite "Internal: Greys":
  test "spot is found where picture moved it, also by part of point, larger and darker":
    var
      rng = initRand(3)
      count = 0
    let waves = rng.waves
    for (larger, bright) in [(1.0, 1.0), (1.0, 0.6), (1.3, 1.0), (2.0, 0.8)]:
      let
        move = Spot(
          x: float32(rng.rand(-MOVE_MOST..MOVE_MOST)), y: float32(rng.rand(-MOVE_MOST..MOVE_MOST)))
        (before, after) = (waves.drawn(Spot()), waves.drawn(move, larger, bright))
      for _ in 1..SPOTS:
        let
          spot = Spot(x: float32(rng.rand(EDGE..float(SIZE.width) - EDGE)),
            y: float32(rng.rand(EDGE..float(SIZE.height) - EDGE)))
          truth = spot * float32(larger) + move
        if not after[0].isWithin(truth, EDGE): continue
        # Look from place some points off, as turn of phone alone puts it.
        let
          guess = truth + Spot(x: float32(rng.rand(-3.0..3.0)), y: float32(rng.rand(-3.0..3.0)))
          found = before.followed(after, spot, guess, float32(1.0 / larger))
        checkpoint $larger & " " & $bright & " " & $spot & " " & $found & " " & $truth
        if found.isNone: continue
        inc count
        check norm(found.get - truth) < OFF_MOST * larger
    # Spots near edge, and ones without corner, are left out.
    check count > 2 * SPOTS
