## Hold look of camera to phone that hand moves in known way, whichever way hand holds it.

{.experimental: "strictFuncs".}

import std/[math, options, random, unittest]

import ../swings
import ../../capture/[motions, phones]
import ../../simulation/vector


const
  SEED = 2071
  NOW = 1_798_437_600_000_000'u64  ## Hold microseconds at some moment of 2026.
  MICROS_READING = 5_005  ## Read phone each so many microseconds, as first one that recorded did.
  MICROS_PICTURE = 16_667  ## Take picture each so many microseconds.
  SECONDS = 40  ## Take film to last so long.
  DRIFT = 0.3  ## Let chip add so many degrees to turn in each second.
  READINGS = 20  ## Put so many readings into one piece.
  HANDS = 3  ## Try so many hands in each way of holding phone.
  UP: Vector = (0.0, 0.0, 1.0)


func off(a, b: Vector): float = radToDeg(float(angleBetween(a, b)))
  ## Measure degrees between two ways.


func seconds(at: uint64): float = float(at - NOW) / 1e6
  ## Get seconds since phone began.


proc filmed(rng: var Rand; swing: Swing; held: uint32): Recording =
  ## Record phone that films while hand swings it, with chip that drifts and is noisy.
  let drift = rng.way * degToRad(DRIFT)
  result.films = @[
    Film(file: "other.mp4", held: (held + 90) mod 360), Film(file: "film.mp4", held: held)]
  for gauge in [Gauge.Turn, Gauge.Pull]:
    var motions: Motions
    for i in 0 ..< SECONDS * 1_000_000 div MICROS_READING:
      let
        at = NOW + uint64(i * MICROS_READING)
        (t, step) = (at.seconds, 1.0 / 200.0)
        read = read(swing.at(t - step), swing.at(t), swing.at(t + step), step)
        value = if gauge == Gauge.Turn: read[Instrument.Turn] + drift + rng.way * degToRad(0.2)
          else: read[Instrument.Pull] + rng.way * 0.03
      if motions.values.len == 0: motions = Motions(gauge: gauge, at: at)
      else: motions.steps.add uint32(MICROS_READING)
      for part in [value.x, value.y, value.z]: motions.values.add float32(part)
      if motions.values.len == 3 * READINGS:
        result.motions.add motions
        reset motions
    if motions.values.len > 0: result.motions.add motions
  for i in 0 ..< SECONDS * 1_000_000 div MICROS_PICTURE - 1:
    let at = NOW + uint64(2_000 + i * MICROS_PICTURE)
    result.shots.add Shot(at: at, exposure: 8_000_000, skew: 9_000_000)
    if i mod 7 == 3: continue  # Film dropped this one.
    # Film tells moment 2 µs off shot, as first real phone did.
    result.pictures.add Picture(film: int(i mod 11 > 0), at: at + 2)


suite "Internal: Phones":
  test "camera is known to look where hand holds it, up to one heading":
    var rng = initRand(SEED)
    for held in [0'u32, 90, 180, 270]:
      for _ in 0..<HANDS:
        let
          swing = rng.swung
          recording = rng.filmed(swing, held)
          film = rng.rand(1)  # Look at either one, since phone was turned between them.
          quarters = int(recording.films[film].held) div 90
          (moments, looks) = (recording.moments(film), recording.looks(film))
        check moments.len == looks.len and moments.len > SECONDS * [4, 45][film]
        var
          leans, headings = 0.0
          first = none(float)
        for i, look in looks:
          check look.isSome
          let
            phone = swing.at((moments[i] - Instant(0)).toSeconds)
            # Turn phone clockwise by quarters: its right goes down, and its up goes right.
            (x, y) = (phone.axes[0], phone.axes[1])
            up = [y, x * -1.0, y * -1.0, x][quarters]
            ahead = phone.axes[2] * -1.0
          check off(look.get.ahead, cross(look.get.up, look.get.right)) < 1e-3
          # Compare how high each way points, which needs no heading.
          leans += (abs(look.get.up.z - up.z) + abs(look.get.ahead.z - ahead.z)) /
            float(2 * looks.len)
          # Compare heading of whichever way lies flatter, against that of first picture.
          let (seen, real) = if abs(up.z) < abs(ahead.z): (look.get.up, up)
            else: (look.get.ahead, ahead)
          let turn = float(signedAngle(seen - UP * seen.z, real - UP * real.z, UP))
          if first.isNone: first = some(turn)
          headings += abs(arcsin(sin(turn - first.get))) / float(looks.len)
        checkpoint "held " & $held & ", leans " & $radToDeg(leans) & ", heads " &
          $radToDeg(headings)
        check radToDeg(leans) < 1.0
        check radToDeg(headings) < DRIFT * SECONDS  # Nothing tells heading, so drift stays in it.


  test "moment of picture is middle of what its rows saw, and shots that film dropped count not":
    var rng = initRand(SEED + 1)
    let recording = rng.filmed(rng.swung, 0)
    for film in 0..1:
      let moments = recording.moments(film)
      var i = 0
      for picture in recording.pictures:
        if picture.film != film: continue
        check moments[i] == Instant(int64(picture.at - NOW) * 1_000 + 8_500_000)
        inc i
      check i == moments.len and i > 0


  test "phone that felt nothing tells no look, and picture alone has its first moment":
    var
      rng = initRand(SEED + 2)
      recording = rng.filmed(rng.swung, 0)
    recording.motions.setLen 0
    recording.shots.setLen 0
    let start = recording.pictures[0].at
    for i, look in recording.looks(0): check look.isNone
    check recording.moments(0)[0] == Instant(0) and start == recording.start
