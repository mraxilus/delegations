## Test ring of readings and its sums, each against plain list that keeps every reading.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, unittest]

import ../../src/tallier/[measures, readings]


type Stage {.pure.} = enum Early, Late
  ## Define stages of suite.


const  #  Bound rings and lists of suite.
  CAPACITY = 7  ## Count readings that ring keeps.
  READINGS_PUSHED = 40  ## Count readings pushed, so ring turns over more than five times.
  COVERAGE = block:
    var coverage: Coverages
    coverage[Measure.Time] = Coverage.Whole
    coverage


proc pushTime(ring: var Ring[Stage], ms: float) =
  ## Push reading that took so long, all of it in late stage.
  let to = ring.push
  for offset in 0..<stride(Stage): ring.put(to + offset, 0.0)
  for head in [HEAD_ACT, HEAD_BROWSER, HEAD_TASK]: ring.put(to + head, ABSENT)
  ring.put(to + HEAD_NUMBER, float(ring.count - 1))
  ring.put(to + HEAD_WHOLE, ms)
  let row = to + HEADS + ord(Stage.Late) * COLUMNS
  ring.put(row + COLUMN_CALLS, 1.0)
  ring.put(row + COLUMN_CHARGES, 1.0)
  ring.put(row + COLUMN_OWN, ms)
  ring.put(row + COLUMN_WHOLE, ms)


suite "Internal: Readings":
  test "ring keeps newest readings, and gives each by age":
    randomize(0)
    var
      ring = initRing[Stage](CAPACITY, COVERAGE)
      times: seq[float]
    check ring.reading(Unit.Frame, 0).isNone
    check ring.slowest == -1
    for number in 0..<READINGS_PUSHED:
      times.insert(float(rand(1..50)), 0)  # newest first
      ring.pushTime(times[0])
      check ring.len == min(times.len, CAPACITY)
      for age in 0..<ring.len:
        let reading = ring.reading(Unit.Frame, age).get
        check reading.number == number - age
        check reading.whole[Measure.Time] == some(times[age])
        check reading.rows[Stage.Late].own[Measure.Time] == some(times[age])
        check reading.rows[Stage.Early].own[Measure.Time] == some(0.0)  # stage that did not run
        check reading.whole[Measure.Copies].isNone  # measure that nobody took
        check reading.act.isNone and reading.ms_browser.isNone and reading.task.isNone
      check ring.reading(Unit.Frame, ring.len).isNone
      check ring.reading(Unit.Frame, -1).isNone


  test "mean, median, slowest and shares equal those of plain list":
    randomize(1)
    var
      ring = initRing[Stage](CAPACITY, COVERAGE)
      times: seq[float]
    let marks = toSeq(0..60).mapIt(float(it))
    for _ in 0..<READINGS_PUSHED:
      times.insert(float(rand(1..50)), 0)
      ring.pushTime(times[0])
      let held = times[0..<ring.len]
      for count in 1..CAPACITY + 2:
        let
          newest = held[0..<min(count, held.len)]
          rising = newest.sorted
          middle = newest.len div 2
          median =
            if newest.len mod 2 == 1: rising[middle]
            else: (rising[middle-1] + rising[middle]) / 2.0
          mean = newest.foldl(a + b) / float(newest.len)
        check abs(ring.mean(-1, Measure.Time, false, count).get - mean) < 1e-9
        check abs(ring.mean(ord(Stage.Late), Measure.Time, true, count).get - mean) < 1e-9
        check ring.median(-1, Measure.Time, false, count) == some(median)
        check ring.mean(ord(Stage.Early), Measure.Time, true, count) == some(0.0)
      check held[ring.slowest] == held.max
      var shares = newSeq[float](marks.len)
      ring.shares(marks, shares)
      for index, mark in marks:
        check shares[index] == float(held.countIt(it >= mark)) / float(held.len)


  test "sum of absent measure, or of no reading, is absent":
    var ring = initRing[Stage](CAPACITY, COVERAGE)
    check ring.mean(-1, Measure.Time, false, 5).isNone
    check ring.median(-1, Measure.Time, false, 5).isNone
    ring.pushTime(3.0)
    check ring.mean(-1, Measure.Copies, false, 5).isNone
    check ring.median(-1, Measure.Copies, false, 5).isNone
    check ring.mean(-1, Measure.Time, false, 0).isNone
