## cipra le liste be lo temci be lo pixra to `frames.nim` toi
##   .i le liste cu ralte lo romoi pixra po'o gi'e kancu ro pixra pa roi ne'i pa tanxe
##   .i lo cunso temci cu se cipra fi lo nu le kancu cu mintu lo nu kancu ro pixra ta'i lo pluja
##
## ni'o no papri cu casnu le porsi be lo se facki
##   .i se ki'u bo lo cmene be le vi cipra cu cfari fi `Internal:`

{.experimental: "strictFuncs".}

import std/[random, sequtils, unittest]

import ../../src/browser/frames


const  # lo stodi pe le cipra pe le liste be lo temci be lo pixra
  SEED_FRAMES = 1489  ## lo tsiju be lo cunso temci
  COUNT_RANDOM = 5000  ## lo klani be lo cunso temci poi le cipra cu cipra ke'a
  MS_LONGEST = 40.0  ## lo traji temci be pa cunso pixra to `ms` toi
  COUNT_LABELS = 2000  ## lo klani be lo cunso liste be lo cmene poi le cipra cu cipra ke'a


func sharesOverReference(times: openArray[float], ms: float): float =
  ## lo frano be lo pixra poi le temci be ke'a cu dunli ja zmadu `ms` ta'i lo nu kancu ro pixra
  var over = 0
  for time in times:
    if bucket(time) >= bucket(ms): inc over
  over / times.len


proc framesRandom(rng: var Rand, count: int): seq[float] =
  ## lo cunso temci be lo pixra
  ##   .i so'e temci cu cmalu
  ##   .i ku'i so'u temci cu barda to `IX.3` toi
  for _ in 0..<count:
    result.add:
      if rng.rand(9) == 0: rng.rand(MS_LONGEST)
      else: rng.rand(2.0) + 1.0



suite "Internal: Frame times":
  test "Each frame lands in its bucket, and a frame past last bucket lands in last bucket":
    check bucket(0.0) == 0
    check bucket(MS_BUCKET * 3.5) == 3
    check bucket(1000.0 / RATE_LEAST) == int(1000.0 / RATE_LEAST / MS_BUCKET)
    check bucket(60_000.0) == BUCKETS - 1
    check bucket(-1.0) == 0


  test "Window holds its last frames alone, and its buckets count each of them once":
    var frames: FrameTimes
    for k in 0 ..< FRAMES_WINDOW + 37:
      frames.recorded(if k < 37: 500.0 else: 2.0)
    var shares: array[BUCKETS, float]
    check frames.sharesOver(shares) == FRAMES_WINDOW
    check shares[bucket(2.0)] == 1.0
    check shares[bucket(2.0) + 1] == 0.0
    check frames.span == (bucket(2.0), bucket(2.0))


  test "Share at or over each time equals count of each frame, over random frames":
    var
      rng = initRand(SEED_FRAMES)
      frames: FrameTimes
      shares: array[BUCKETS, float]
    let times = rng.framesRandom(COUNT_RANDOM)
    for time in times: frames.recorded(time)
    let
      kept = times[^FRAMES_WINDOW .. ^1]
      (first, last) = frames.span
    check frames.sharesOver(shares) == FRAMES_WINDOW
    check shares[first] == 1.0
    for k in first .. last:
      check abs(shares[k] - kept.sharesOverReference(float(k) * MS_BUCKET)) < 1e-12
      if k > first: check shares[k] <= shares[k - 1]


  test "Band of each frame follows marks of 240, 120 and 60 frames each second":
    check band(1000.0 / RATE_FAST) == Band.Fast
    check band(1000.0 / RATE_FAST + 0.1) == Band.Good
    check band(1000.0 / RATE_LEAST) == Band.Good
    check band(1000.0 / RATE_LEAST + 0.1) == Band.Fair
    check band(1000.0 / 60.0) == Band.Fair
    check band(1000.0 / 60.0 + 0.1) == Band.Poor
    check band(5000.0) == Band.Poor


  test "One frame in hundred reads slowest time that at least hundredth of frames reach":
    var
      frames: FrameTimes
      shares: array[BUCKETS, float]
    for k in 0..<99: frames.recorded(2.0)
    frames.recorded(20.0)
    discard frames.sharesOver(shares)
    check shares.oneInHundred == 20.0
    frames.recorded(2.0)
    discard frames.sharesOver(shares)
    check shares.oneInHundred == 2.0


  test "Marks run in order of time, and each mark falls inside reach of buckets":
    for k in 1..MARKS.high: check MARKS[k - 1].ms < MARKS[k].ms
    for mark in MARKS: check bucket(mark.ms) < BUCKETS - 1
    check MARKS[0].label == "240"
    check MARKS[1].label == "120"


  test "Labels of one row never overlap, and each label takes lowest row where it fits":
    var rng = initRand(SEED_FRAMES)
    for sample in 0..<COUNT_LABELS:
      var
        (lefts, widths) = (newSeq[float](), newSeq[float]())
        left = 0.0
      for k in 0..rng.rand(MARKS.high):
        left += rng.rand(30.0)
        lefts.add left
        widths.add 4.0 + rng.rand(20.0)
      let rows = rowsLabel(lefts, widths)
      check rows.len == lefts.len
      for k in 0..<lefts.len:
        for j in 0..<k:
          if rows[j] == rows[k]: check lefts[j] + widths[j] <= lefts[k]
        for row in 0..<rows[k]:
          check (0..<k).anyIt(rows[it] == row and lefts[it] + widths[it] > lefts[k])
