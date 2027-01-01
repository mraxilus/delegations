## Draw films of room through phone whose path is known, with all that phone would write down.
##
##   Laws of rooms (`test_rooms.nim`) hold path that program finds to one that was drawn here.
##     Library draws none, so it sits beside them (Article IX.11), and is no suite itself.
##   Room is box with patterned walls. Phone sways in hand, looks round, and films twice.
##     In midst of second film hand turns to wide lens, zooms, and light grows.
##   Phone reads rows one after other, slides its lens, bends its picture and adds to its chips.
##   Phone can come to rest, chip can add turn that grows, and film can show other room.
##   Not covered: blur, people who walk through picture, and walls with nothing on them.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils]
from std/random import gauss, rand, Rand

import ../capture/transcripts except Limb
import ../capture/[axes, greys, lenses, motions, trails]


type
  Sway* = object  ## Define hand that holds phone: slow waves in place and in turn.
    middle*: Vector
    sizes, rates, starts: array[6, float]
    rests*: seq[Slice[float]]
      ## Hold spans, in seconds, from when phone is laid down to when hand has it again.
    is_danced*: bool  ## Say whether two people dance before phone.
    slide*: tuple[at, pace: float]
      ## Hold from what second on phone slides evenly along wall, and how many metres in second.

  Chamber* = object  ## Define what was drawn, and what phone wrote of it.
    sway*: Sway
    recording*: Recording
    pictures*: seq[Grey]  ## Hold each picture of films, in order.

const
  NOW* = 1_798_437_600_000_000'u64  ## Hold microseconds at some moment of 2026.
  SIZE*: Size = (480, 270)
  ROOM*: Vector = (4.2, 5.0, 2.5)  ## Hold width, length and height of room, in metres.
  CHIP = (width: 4000.0, height: 3000.0)  ## Hold points of chip of main lens.
  CHIP_WIDE = (width: 3800.0, height: 2850.0)
  FOCALS = [2800.0, 1330.0]  ## Hold focal of each lens, in points of its chip.
  BENDS* = [[0.04, -0.06], [0.02, -0.01]]  ## Hold how each lens bends, as `Room.bends` has it.
  LENS: Vector = (-0.01, 0.07, -0.004)  ## Hold where lens sits in phone, off what program takes.
  FILMS* = [(0.6, 2.8), (5.6, 8.8)]  ## Hold start and end of each film, in seconds.
  WIDE = (6.4, 7.2)  ## Hold span filmed through wide lens between these.
  WISHED = 7.0  ## Let wide lens stand zoomed from here on, as phone does before it leaves it.
  ZOOMS = (7.5, 8.1)  ## Let zoom grow between these.
  ZOOM_MOST = 1.6
  BRIGHTER = 6.8  ## Let exposure double from here on.
  PACE = 20  ## Take so many pictures each second.
  MICROS_READING = 2_500  ## Read chips so many microseconds apart.
  AFTER = 0.6  ## Let recording go on for so many seconds after last film.
  SKEW = 0.0107  ## Let chip take so many seconds from its first row to its last.
  EXPOSURE = 0.008
  LAYING* = 1.5  ## Let phone take so many seconds to be laid down.
  PUSHED = 1.0  ## Let phone that slides take so many seconds to reach its pace.
  WANDER*: Vector = (1e-6, -0.7e-6, 1.3e-6)
    ## Let turn that chip adds grow by so much each second, where caller asks for it: after 10 min,
    ##     that has turned phone by fifth of radian, and off upright by as much.
  COUPLE: Vector = (2.5, 2.9, 0.0)  ## Let couple dance about this place, 2 m from phone.
  PARTS = [(wide: 0.10, top: 0.85), (wide: 0.19, top: 1.42), (wide: 0.11, top: 1.72)]
    ## Draw each dancer as three upright drums, one on other: legs, trunk and head.
  SPOTS = 500  ## Cast so many spots of room where no picture is drawn; each shows some fifty.


func swayed*(rng: var Rand): Sway =
  ## Draw hand of one who sits and looks round.
  result.middle = (1.2, 1.1, 1.15)
  for k in 0..5:
    result.sizes[k] = if k < 3: rng.rand(0.12..0.25) else: rng.rand(0.10..0.35)
    result.rates[k] = if k < 3: rng.rand(0.8..1.8) else: rng.rand(0.5..1.4)
    result.starts[k] = rng.rand(0.0..TAU)


func at*(sway: Sway, t: float): Limb =
  ## Say where phone is after so many seconds, and how it stands.
  ##   It is held upright, and its camera looks at far corner and floor before it.
  func eased(share: float): float =
    ## Go from nought to one with no jerk at either end.
    let u = clamp(share, 0.0, 1.0)
    u * u * u * (u * (6.0 * u - 15.0) + 10.0)
  var
    waves: array[6, float]
    left = 1.0
  for rest in sway.rests:
    left = min(left, 1.0 - min(eased((t - rest.a) / LAYING), eased((rest.b - t) / LAYING)))
  for k in 0..5: waves[k] = left * sway.sizes[k] * sin(sway.rates[k] * t + sway.starts[k])
  let
    (heading, dip) = (0.95 + 1.3 * waves[3], -0.45 + 0.5 * waves[4])
    ahead: Vector = (cos(dip) * cos(heading), cos(dip) * sin(heading), sin(dip))
    level: Vector = (sin(heading), -cos(heading), 0.0)
    right = level.spunBy(ahead, cos(0.4 * waves[5]), sin(0.4 * waves[5]))
    pushed = clamp(t - sway.slide.at, 0.0, PUSHED)
    slid = sway.slide.pace * (
      pushed * pushed / (2.0 * PUSHED) + max(t - sway.slide.at - PUSHED, 0.0))
  # Screen looks back at one who films, so third axis runs against camera.
  Limb(
    at: sway.middle + (waves[0] + slid, waves[1], 0.5 * waves[2]),
    axes: [right, cross(right, ahead), -ahead])


func noise(x, y: int; seed: uint32): float32 =
  ## Draw shade for cell of wall, always same one, from nought to one.
  var value = uint32(x and 0xffff) * 374761393'u32 + uint32(y and 0xffff) * 668265263'u32 +
    seed * 2147483647'u32
  value = (value xor (value shr 13)) * 1274126177'u32
  float32((value xor (value shr 16)) and 0xffff) / 65535'f32


func pattern(u, v: float; seed: uint32): float32 =
  ## Draw shade of wall at place on it, in metres: three sizes of cloud, one on other.
  for k, cell in [0.31, 0.13, 0.055]:
    let
      (x, y) = (u / cell + 100.0, v / cell + 100.0)
      (left, top) = (int(x), int(y))
      (a, b) = (float32(x - float(left)), float32(y - float(top)))
      seed_own = seed * 7'u32 + uint32(k)
    result += [0.35'f32, 0.35'f32, 0.30'f32][k] * (
      (noise(left, top, seed_own) * (1'f32 - a) + noise(left + 1, top, seed_own) * a) *
        (1'f32 - b) +
      (noise(left, top + 1, seed_own) * (1'f32 - a) + noise(left + 1, top + 1, seed_own) * a) * b)


func shaded(eye, way: Vector; room: int): float32 =
  ## Read shade of wall that is hit from place within room, looking such way.
  ##   Each room has other patterns on its walls.
  var
    near = Inf
    side = 0
  let
    (eyes, ways) = ([eye.x, eye.y, eye.z], [way.x, way.y, way.z])
    walls = [ROOM.x, ROOM.y, ROOM.z]
  for k in 0..2:
    if abs(ways[k]) < 1e-9: continue
    let far = ((if ways[k] > 0.0: walls[k] else: 0.0) - eyes[k]) / ways[k]
    if far < near: (near, side) = (far, 2 * k + int(ways[k] > 0.0))
  let
    hit = eye + way * near
    seed = uint32(6 * room + side)
  case side div 2
  of 0: pattern(hit.y, hit.z, seed)
  of 1: pattern(hit.x, hit.z, seed)
  else: pattern(hit.x, hit.y, seed)


func danced(eye, way: Vector; t: float): Option[float32] =
  ## Read shade of dancer who is hit from place, looking such way; none where way passes both.
  ##   They go round each other, spin, bounce with beat, and wander over floor.
  var near = Inf
  for k in 0..1:
    let
      (round, apart) = (1.1 * t + 0.8 * sin(0.9 * t) + PI * float(k), 0.32 + 0.16 * sin(1.7 * t))
      middle = COUPLE + (0.3 * sin(0.4 * t), 0.3 * cos(0.31 * t), 0.03 * sin(9.0 * t + float(k))) +
        (apart * cos(round), apart * sin(round), 0.0)
      spin = (if k == 0: 0.7 else: 2.2) * t + sin(2.0 * t)
      off = eye - middle
      (square, along) = (way.x * way.x + way.y * way.y, off.x * way.x + off.y * way.y)
    var low = 0.0
    for part in PARTS:
      let
        root = along * along - square * (off.x * off.x + off.y * off.y - part.wide * part.wide)
        far = if root < 0.0: Inf else: (-along - sqrt(root)) / square
        hit = off + way * far
        bottom = low
      low = part.top
      if far < 0.05 or far >= near or hit.z < bottom or hit.z > part.top: continue
      near = far
      let round_part = arctan2(hit.y, hit.x) - spin
      result = some(pattern(5.0 + 7.0 * float(k) + part.wide * round_part, hit.z, 90'u32))


func lens(t: float): int = int(t >= WIDE[0] and t < WIDE[1])
  ## Name lens through which phone films then.


func isWished(t: float): bool = t >= WISHED and t < WIDE[1]
  ## Say whether phone then notes zoom that hand asked for, and not one that picture has.


func zoom(t: float): float =
  ## Say how far phone zooms by software then, beside what its lens does.
  if t.isWished: return 1.9
  1.0 + (ZOOM_MOST - 1.0) * clamp((t - ZOOMS[0]) / (ZOOMS[1] - ZOOMS[0]), 0.0, 1.0)


func slid(t: float): tuple[x, y: float] =
  ## Say how far phone slid its lens then, in points of chip.
  (40.0 * sin(7.0 * t), 30.0 * cos(5.0 * t))


func drawn(sway: Sway; at, exposure: float; room: int): Grey =
  ## Draw picture whose first row begins to see at such second.
  let
    k = lens(at)
    chip = if k == 0: CHIP else: CHIP_WIDE
    scale = float(SIZE.width) / chip.width * zoom(at)
    focal = FOCALS[k] * scale
    light = exposure / EXPOSURE
  result = Grey(
    width: SIZE.width, height: SIZE.height, cells: newSeq[uint8](SIZE.width * SIZE.height))
  for y in 0..<SIZE.height:
    # Stand phone as it was in middle of time for which this row saw.
    let
      t = at + 0.5 * exposure +
        SKEW * (0.5 + (float(y) + 0.5 - 0.5 * float(SIZE.height)) / (chip.height * scale))
      phone = sway.at(t)
      slide = slid(t)
      right = -phone.axes[1]  # Chip stands turned by quarter in phone.
      down = -phone.axes[0]
      ahead = -phone.axes[2]
      eye = phone.at + phone.axes.outward(LENS)
    for x in 0..<SIZE.width:
      let
        a = (float(x) + 0.5 - 0.5 * float(SIZE.width) - slide.x * scale) / focal
        b = (float(y) + 0.5 - 0.5 * float(SIZE.height) - slide.y * scale) / focal
      # Take bend off, since light came straight.
      var (u, v) = (a, b)
      for _ in 1..4:
        let
          square = u * u + v * v
          share = 1.0 + square * (BENDS[k][0] + square * BENDS[k][1])
        (u, v) = (a / share, b / share)
      let
        way = ahead + right * u + down * v
        dancer = if sway.is_danced: eye.danced(way, t) else: none(float32)
        shade = if dancer.isSome: dancer.get else: eye.shaded(way, room)
      result.cells[y*SIZE.width+x] = uint8(clamp(20'f32 + float32(light) * 110'f32 * shade, 0, 255))


proc filmed*(
  rng: var Rand; sway: Sway; is_telling = false; films: openArray[(float, float)] = FILMS;
  pace = PACE; is_drawn = true; wander = default(Vector); rooms: openArray[int] = []
): Chamber =
  ## Draw films of room by phone that hand holds so, and write down what phone would.
  ##   Long films take minutes to draw, so caller can have recording alone, and no picture.
  ##   Phone may tell how its lenses bend and where they sit, as app of version 13 asks it to.
  ##   Caller may name room of each film, and give turn that chip adds more each second.
  let
    bias_turn: Vector = (rng.gauss(0.0, 0.004), rng.gauss(0.0, 0.004), rng.gauss(0.0, 0.004))
    bias_pull: Vector = (rng.gauss(0.0, 0.1), rng.gauss(0.0, 0.1), rng.gauss(0.0, 0.1))
  result.sway = sway
  template recording: untyped = result.recording
    ## Alias recording that is written.
  recording.facts = @[Fact(at: NOW, name: "sensor points", value: "Rect(0, 0 - 4000, 3000)")]
  if is_telling:
    for k, length in ["4.5", "1.5"]:
      recording.facts.add Fact(
        at: NOW, name: "bends of lens " & length,
        value: $BENDS[k][0] & ", " & $BENDS[k][1] & ", 0.0, 0.0, 0.0")
      recording.facts.add Fact(
        at: NOW, name: "place of lens " & length,
        value: "1, " & $LENS.x & ", " & $LENS.y & ", " & $LENS.z)

  # Read both chips.
  for gauge in [Gauge.Pull, Gauge.Turn]:
    var motions = Motions(gauge: gauge, at: NOW)
    for i in 0 .. int((films[^1][1] + AFTER) * 1e6) div MICROS_READING:
      let
        t = float(i * MICROS_READING) / 1e6
        step = 0.002
        reads = read(sway.at(t - step), sway.at(t), sway.at(t + step), step)
        value =
          if gauge == Gauge.Turn: reads[Instrument.Turn] + bias_turn + wander * t +
            (rng.gauss(0.0, 0.002), rng.gauss(0.0, 0.002), rng.gauss(0.0, 0.002))
          else: reads[Instrument.Pull] + bias_pull +
            (rng.gauss(0.0, 0.03), rng.gauss(0.0, 0.03), rng.gauss(0.0, 0.03))
      if i > 0: motions.steps.add uint32(MICROS_READING)
      for part in [value.x, value.y, value.z]: motions.values.add float32(part)
    recording.motions.add motions

  # Take pictures of both films, and write down how each was taken.
  for film, span in films:
    recording.films.add Film(file: "film.mp4", turn: 90, held: 0)
    for i in 0 .. int((span[1] - span[0]) * float(pace)):
      let
        t = span[0] + float(i) / float(pace)
        k = lens(t)
        exposure = if t >= BRIGHTER: 2.0 * EXPOSURE else: EXPOSURE
        chip = if k == 0: CHIP else: CHIP_WIDE
        slide = slid(t + 0.5 * exposure)
        at = NOW + uint64(round(t * 1e6))
      recording.pictures.add Picture(
        film: film, at: at + 1, along: uint64(i * 1_000_000 div pace))
      recording.shots.add Shot(
        at: at, exposure: uint64(exposure * 1e9), skew: uint64(SKEW * 1e9),
        focal: [4.5'f32, 1.5'f32][k],
        zoom: if t.isWished: 1'f32 else: float32(zoom(t) * [1.0, 0.5][k]),
        lens: @[float32(FOCALS[k]), float32(FOCALS[k]), float32(0.5 * chip.width + slide.x),
          float32(0.5 * chip.height + slide.y), 0'f32])
      if is_drawn:
        result.pictures.add sway.drawn(t, exposure, if film < rooms.len: rooms[film] else: 0)


func hush*(motions: var Motions; at, seconds: float) =
  ## Drop readings of chip from so many seconds on for so long, and let next one come later.
  let (first, count) = (int(at * 1e6) div MICROS_READING, int(seconds * 1e6) div MICROS_READING)
  motions.values.delete 3 * first .. 3 * (first + count) - 1
  motions.steps.delete first ..< first + count
  motions.steps[first] += uint32(count * MICROS_READING)


proc glimpsed*(
  rng: var Rand; chamber: Chamber; takes: openArray[Take]; chosen: openArray[int]
): seq[Glimpse] =
  ## Say where spots of walls fall in chosen pictures, as follower of marks would, and draw none.
  ##   Spot that leaves picture gets new number once it is back, since follower knows it no more.
  ##   Glimpse is off by third of point, which is more than follower misses by.
  # Scatter spots over walls, floor and ceiling.
  var spots: seq[Vector]
  for _ in 1..SPOTS:
    var spot: Vector = (rng.rand(0.0..ROOM.x), rng.rand(0.0..ROOM.y), rng.rand(0.0..ROOM.z))
    case rng.rand(2)
    of 0: spot.x = if rng.rand(1) == 0: 0.0 else: ROOM.x
    of 1: spot.y = if rng.rand(1) == 0: 0.0 else: ROOM.y
    else: spot.z = if rng.rand(1) == 0: 0.0 else: ROOM.z
    spots.add spot

  # Cast each into each picture, by row that saw it, and bend it as lens does.
  var
    numbers = newSeq[int](spots.len)  # Nought where last picture did not show spot.
    count = 0
  for i in chosen:
    let
      at = float(chamber.recording.shots[takes[i].picture].at - NOW) / 1e6
      k = lens(at)
      chip = if k == 0: CHIP else: CHIP_WIDE
      scale = float(SIZE.width) / chip.width * zoom(at)
      exposure = if at >= BRIGHTER: 2.0 * EXPOSURE else: EXPOSURE
    for n, spot in spots:
      var
        (x, y) = (0.5 * float(SIZE.width), 0.5 * float(SIZE.height))
        is_seen = true
      for _ in 1..3:
        let
          t = at + 0.5 * exposure + SKEW * (0.5 + (y - 0.5 * float(SIZE.height)) /
            (chip.height * scale))
          phone = chamber.sway.at(t)
          way = phone.axes.inward(spot - phone.at - phone.axes.outward(LENS))
          slide = slid(t)
        is_seen = -way.z > 0.1
        if not is_seen: break
        let
          (u, v) = (way.y / way.z, way.x / way.z)  # Chip stands turned by quarter in phone.
          square = u * u + v * v
          share = 1.0 + square * (BENDS[k][0] + square * BENDS[k][1])
        x = 0.5 * float(SIZE.width) + (slide.x + FOCALS[k] * u * share) * scale
        y = 0.5 * float(SIZE.height) + (slide.y + FOCALS[k] * v * share) * scale
        if max(abs(u), abs(v)) > 1.5: is_seen = false
      is_seen = is_seen and x > 4.0 and y > 4.0 and x < float(SIZE.width) - 4.0 and
        y < float(SIZE.height) - 4.0
      if not is_seen: numbers[n] = 0
      elif numbers[n] == 0:
        inc count
        numbers[n] = count
      if is_seen:
        result.add Glimpse(take: i, mark: numbers[n], spot: Spot(
          x: float32(x + rng.gauss(0.0, 0.33)), y: float32(y + rng.gauss(0.0, 0.33))))
