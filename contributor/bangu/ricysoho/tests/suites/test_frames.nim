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
  COUNT_WORK = 2000  ## lo klani be lo cunso pixra poi le cipra be lo gunka cu cipra ke'a
  COUNT_OVER_LEAST = 200  ## lo traji cmalu klani be lo pixra poi zmadu `RATE_LEAST` ne'i le cunso


type  # lo cunso pixra pe le cipra pe lo gunka
  FrameDrawn = object  ## pa cunso pixra .e ro nu gunka be ri
    ms: float  ## le temci be le pixra to `ms` toi
    tasks: seq[(Work, float)]  ## ro nu gunka be le pixra ta'i le porsi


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


proc framesWorked(rng: var Rand, count: int): seq[FrameDrawn] =
  ## lo cunso pixra .e lo cunso nu gunka be ri
  ##   .i so'e pixra cu sutra gi'e vasru so'u nu gunka
  ##   .i ku'i so'u pixra cu masno to `IX.3` toi
  ##   .i so'u nu gunka cu zmadu le temci be le pixra
  for _ in 0..<count:
    var frame = FrameDrawn(ms: if rng.rand(5) == 0: rng.rand(MS_LONGEST)
        else: rng.rand(6.0) + 1.0)
    for _ in 0..<rng.rand(4):
      frame.tasks.add (Work(rng.rand(ord(Work.Browser))), rng.rand(frame.ms * 0.6))
    result.add frame


func splitReference(frames: openArray[FrameDrawn]): Split =
  ## le gunka be ro klesi be lo pixra ta'i lo nu kancu ro nu gunka be ro pixra
  let ms_budget = 1000.0 / RATE_LEAST
  var
    spents = newSeq[array[Work, float]](frames.len)  # le gunka be ro pixra
    slowest = 0
  for k, frame in frames:
    let ms = float(float32(frame.ms))
    for (work, task) in frame.tasks: spents[k][work] += float(float32(task))
    var measured = 0.0
    for work in Work.Typing..Work.Browser: measured += spents[k][work]
    spents[k][Work.Untimed] = max(0.0, ms - measured)
    for work in Work: result.every[work] += spents[k][work] / float(frames.len)
    if ms > float(float32(frames[slowest].ms)): slowest = k
    if ms <= ms_budget: continue
    inc result.count_over
    for work in Work: result.over[work] += spents[k][work]
  for work in Work:
    if result.count_over > 0: result.over[work] /= float(result.count_over)
  result.slowest = spents[slowest]
  result.ms_slowest = float(float32(frames[slowest].ms))


func isNear(a, b: float): bool = abs(a - b) <= 1e-3 * max(1.0, abs(b))
  ## jdice lo du'u `a` .e `b` cu dunli ta'i lo cmalu frica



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


  test "Work of each frame and idle rest sum to its time, over random frames":
    var
      rng = initRand(SEED_FRAMES)
      frames: FrameTimes
    let drawn = framesWorked(rng, COUNT_WORK)
    for frame in drawn:
      for (work, ms) in frame.tasks: frames.added(work, ms)
      frames.recorded(frame.ms)
    let (split, reference) = (frames.split, splitReference(drawn))
    check reference.count_over >= COUNT_OVER_LEAST
    check split.count_over == reference.count_over
    for work in Work:
      check isNear(split.every[work], reference.every[work])
      check isNear(split.over[work], reference.over[work])
      check isNear(split.slowest[work], reference.slowest[work])
    check isNear(split.ms_slowest, reference.ms_slowest)
    var sum = 0.0
    for work in Work: sum += split.slowest[work]
    check sum >= split.ms_slowest - 1e-3


  test "Rows count each call and each call over task budget, and sort by longest call":
    var
      rng = initRand(SEED_FRAMES + 1)
      frames: FrameTimes
    let drawn = framesWorked(rng, COUNT_WORK)
    var lut_row_by_work: array[Work, Row]
    for frame in drawn:
      for (work, ms) in frame.tasks:
        frames.added(work, ms)
        lut_row_by_work[work].calls += 1
        lut_row_by_work[work].longest = max(lut_row_by_work[work].longest, float(float32(ms)))
        if ms > MS_TASK_MOST: lut_row_by_work[work].over += 1
      frames.recorded(frame.ms)
    let rows = frames.rows
    check rows.len == Work.high.ord + 1 - lut_row_by_work.countIt(it.calls == 0)
    for k, row in rows:
      check row.work != Work.Untimed
      check row.calls == lut_row_by_work[row.work].calls
      check row.over == lut_row_by_work[row.work].over
      check isNear(row.longest, lut_row_by_work[row.work].longest)
      if k > 0: check rows[k-1].longest >= row.longest


  test "Work of frame that panel cut as it shut joins no later frame":
    var frames: FrameTimes
    frames.added(Work.Typing, 30.0)
    frames.emptied
    frames.added(Work.Drawing, 1.0)
    frames.recorded(2.0)
    check frames.rows.mapIt(it.work) == @[Work.Drawing]
    check isNear(frames.split.every[Work.Untimed], 1.0)


  test "Window forgets work of frames that leave it":
    var frames: FrameTimes
    for k in 0 ..< FRAMES_WINDOW + 37:
      frames.added(if k < 37: Work.Typing else: Work.Drawing, 1.0)
      frames.recorded(2.0)
    let rows = frames.rows
    check rows.len == 1
    check rows[0].work == Work.Drawing
    check rows[0].calls == FRAMES_WINDOW
    check isNear(frames.split.every[Work.Untimed], 1.0)
