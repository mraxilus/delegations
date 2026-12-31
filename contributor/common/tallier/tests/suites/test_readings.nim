## Test ring of readings and its sums, each against plain list that keeps every reading.

{.experimental: "strictFuncs".}

import std/[algorithm, options, random, sequtils, unittest]

import ../../src/tallier/[measures, readings]


type Stage {.pure.} = enum Early, Late
  ## Define stages of suite.


const  #  Bound rings and lists of suite.
  CAPACITY = 7  ## Count readings that ring keeps with their rows.
  CAPACITY_TIMES = 17  ## Count readings whose whole time it keeps.
  READINGS_PUSHED = 40  ## Count readings pushed, so ring turns over more than five times.
  COVERAGE = block:
    var coverage: Coverages
    coverage[Measure.Time] = Coverage.Whole
    coverage


func isRun(ms: float): bool = int(ms) mod 2 == 1
  ## Tell whether late stage ran in reading that took so long.


func isOnlyCounted(ms: float): bool = int(ms) mod 4 == 2
  ## Tell whether late stage was counted there with no clock, so that it holds no figure.


func paint(ms: float): Option[float] =
  ## Give what browser took of reading that took so long, none where that never came.
  if int(ms) mod 3 == 0: none(float) else: some(ms / 4.0)


proc pushTime(ring: var Ring[Stage], ms: float) =
  ## Push reading that took so long, all of it in late stage where that ran.
  let
    to = ring.push(ms)
    row = HEADS + ord(Stage.Late) * COLUMNS
  for column in 0..<stride(Stage): ring.putAt(to, column, 0.0)
  for head in [HEAD_ACT, HEAD_BROWSER, HEAD_TASK, HEAD_TASKS, HEAD_SCRIPTS]:
    ring.putAt(to, head, ABSENT)
  ring.putAt(to, HEAD_NUMBER, float(ring.count - 1))
  ring.putAt(to, HEAD_WHOLE, ms)
  if ms.paint.isSome: ring.putAt(to, HEAD_BROWSER, ms.paint.get)
  if ms.isOnlyCounted: ring.putAt(to, row + COLUMN_CALLS, 3.0)
  if not ms.isRun: return
  ring.putAt(to, row + COLUMN_CALLS, 1.0)
  ring.putAt(to, row + COLUMN_CHARGES, 1.0)
  ring.putAt(to, row + COLUMN_OWN, ms)
  ring.putAt(to, row + COLUMN_WHOLE, ms)


func late(times: openArray[float]): seq[float] =
  ## Get what late stage took in each reading that holds figure for it.
  for ms in times:
    if not ms.isOnlyCounted: result.add (if ms.isRun: ms else: 0.0)


func rest(times: openArray[float]): seq[float] = times.mapIt(if it.isRun: 0.0 else: it)
  ## Get what no stage holds of each reading.


func painted(times: openArray[float]): seq[float] =
  ## Get what browser took of each reading, where that came.
  for ms in times:
    if ms.paint.isSome: result.add ms.paint.get


func readyRing(): Ring[Stage] =
  ## Make ring that holds no reading yet.
  discard result.prepare(CAPACITY, CAPACITY_TIMES, COVERAGE)


func asked(stage: int, count = high(int), ms_least = 0.0, as_ran = false): Asked =
  ## Ask for time.
  ask(stage, Measure.Time, true, as_ran, count, ms_least)


suite "Internal: Readings":
  test "ring keeps newest readings, and gives each by age":
    randomize(0)
    var
      ring = readyRing()
      times: seq[float]
    check ring.reading(Unit.Frame, 0).isNone
    check ring.slowest(Unit.Frame).isNone
    for number in 0..<READINGS_PUSHED:
      times.insert(float(rand(1..50)), 0)  # newest first
      ring.pushTime(times[0])
      check ring.len == min(times.len, CAPACITY)
      for age in 0..<ring.len:
        let reading = ring.reading(Unit.Frame, age).get
        check reading.number == number - age
        check reading.whole[Measure.Time] == some(times[age])
        let late = times[age..age].late  # empty where stage was only counted
        check reading.rows[Stage.Late].own[Measure.Time] ==
          (if late.len == 0: none(float) else: some(late[0]))
        check reading.rows[Stage.Early].own[Measure.Time] == some(0.0)  # stage that did not run
        check reading.whole[Measure.Copies].isNone  # measure that nobody took
        check reading.act.isNone and reading.task.isNone
        check reading.ms_browser == times[age].paint
      check ring.reading(Unit.Frame, ring.len).isNone
      check ring.reading(Unit.Frame, -1).isNone


  test "each sum equals that of plain list":

    func medianPlain(values: seq[float]): float =
      ## Get median of plain list.
      let (rising, middle) = (values.sorted, values.len div 2)
      if values.len mod 2 == 1: rising[middle] else: (rising[middle-1] + rising[middle]) / 2.0

    proc agrees(ring: var Ring[Stage], asked: Asked, values: seq[float]): bool =
      ## Tell whether mean, median and most of what is asked equal those of plain list.
      if values.len == 0:
        return ring.mean(asked).isNone and ring.median(asked).isNone and ring.most(asked).isNone
      abs(ring.mean(asked).get - values.foldl(a + b) / float(values.len)) < 1e-9 and
        ring.median(asked) == some(values.medianPlain) and ring.most(asked) == some(values.max)

    randomize(1)
    var
      ring = readyRing()
      times: seq[float]
    let marks = toSeq(0..60).mapIt(float(it))
    for _ in 0..<READINGS_PUSHED:
      times.insert(float(rand(1..50)), 0)
      ring.pushTime(times[0])
      let (held, long) = (times[0..<ring.len], times[0..<ring.lenTimes])
      check ring.lenTimes == min(times.len, CAPACITY_TIMES)
      for count in 1..CAPACITY + 2:
        let newest = held[0..<min(count, held.len)]
        check ring.agrees(asked(-1, count), newest)
        check ring.agrees(asked(ord(Stage.Late), count), newest.late)
        check ring.agrees(asked(ord(Stage.Early), count), newest.mapIt(0.0))
        check ring.agrees(asked(ord(Stage.Early), count, as_ran = true), @[])
        check ring.agrees(
          asked(ord(Stage.Late), count, as_ran = true), newest.filterIt(it.isRun)
        )
        for ms_least in [0.0, 10.0, 25.0, 51.0]:
          let slow = newest.filterIt(it >= ms_least)
          check ring.agrees(asked(-1, count, ms_least), slow)
          check ring.agrees(ask(Part.Rest, Measure.Time, count, ms_least), slow.rest)
          check ring.agrees(ask(Part.Browser, Measure.Time, count, ms_least), slow.painted)
          check ring.agrees(
            asked(ord(Stage.Late), count, ms_least), slow.late
          )
      for count in 1..CAPACITY_TIMES + 2:
        var written = newSeq[float](count)
        let count_written = ring.times(written)
        check count_written == min(count, long.len)
        check written[0..<count_written] == long[0..<count_written].reversed  # oldest first
      let slowest = ring.slowest(Unit.Frame).get
      check slowest.whole[Measure.Time] == some(held.max)
      check slowest.number == times.len - 1 - held.find(held.max)  # newest one wins tie
      var shares = newSeq[float](marks.len)
      check ring.shares(marks, shares) == long.len
      for index, mark in marks:
        check shares[index] == float(long.countIt(it >= mark)) / float(long.len)


  test "ring that is prepared again holds nothing, and makes lists only where lengths change":
    var ring: Ring[Stage]
    for (rows, times, blocks) in [
      (3, 5, 4), (3, 5, 0), (4, 5, 3), (4, 9, 1), (2, 2, 4), (2, 2, 0)
    ]:
      check ring.prepare(rows, times, COVERAGE) == blocks
      check ring.len == 0 and ring.lenTimes == 0 and ring.count == 0
      check ring.reading(Unit.Frame, 0).isNone and ring.mean(asked(-1)).isNone
      for number in 1..times + 1:
        ring.pushTime(float(number))
        check ring.name(0).len == 0  # name that last start left here is gone
        ring.putName(0, "task")
      check ring.len == rows and ring.lenTimes == times
      check ring.mean(asked(-1)) == some(float(times + 1) - float(rows - 1) / 2.0)
      check ring.median(asked(-1, count = 1)) == some(float(times + 1))  # Leaves other length.


  test "newest of slowest readings wins, where several took as long":
    var ring = readyRing()
    for ms in [5.0, 9.0, 3.0, 9.0, 1.0]: ring.pushTime(ms)
    check ring.slowest(Unit.Frame).get.number == 3


  test "sum of absent measure, or of no reading, is absent":
    var ring = readyRing()
    check ring.mean(asked(-1)).isNone
    check ring.median(asked(-1)).isNone
    check ring.most(asked(-1)).isNone
    # Found by reviewer on 2026-12-24: share of no reading was written as 0.
    var shares = [7.0, 7.0]
    check ring.shares([1.0, 2.0], shares) == 0
    check shares == [7.0, 7.0]  # nothing to share, so nothing is written
    ring.pushTime(3.0)
    let copies = ask(-1, Measure.Copies, true, false, 5, 0.0)
    check ring.mean(copies).isNone and ring.median(copies).isNone and ring.most(copies).isNone
    check ring.mean(asked(-1, count = 0)).isNone
    for part in Part: check ring.mean(ask(part, Measure.Copies, 5, 0.0)).isNone
