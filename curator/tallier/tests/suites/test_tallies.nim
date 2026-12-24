## Test tally against plain model: list of each stretch of work, with stages and units open then.
##   Clock is simulated, and each copy is real, so times and counts of model are exact (IX.12).
##     Suite is part of program that it counts, so its own lists and checks stand in `quietly`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, unittest]

import ../../src/tallier/[clocks, counters, measures, readings, tallies]
import ./works


type
  Stage {.pure.} = enum Pick, Place, Draw, Walked
    ## Define stages of suite.

  Work = object  ## Define one stretch of work, and stages open while it ran, outermost first.
    ms: float
    copies: int
    open: seq[Stage]


const  #  Bound random programs.
  PROGRAMS = 60
  STEPS = 120
  DEPTH_PROGRAM = 6
  FRAMES_FLOOR = 300  ## Hold count of frames below which programs prove too little.
  ACTS_FLOOR = 100  ## Hold count of acts below which programs prove too little.


var TALLY: Tally[Stage]  ## Hold tally of suite; global, as importer holds its own.


func own(works: openArray[Work], stage: Stage): tuple[ms, copies: float] =
  ## Add up work whose innermost stage is this one.
  for work in works:
    if work.open.len == 0 or work.open[^1] != stage: continue
    result.ms += work.ms
    result.copies += float(work.copies)


func whole(works: openArray[Work], stage: Stage): tuple[ms, copies: float] =
  ## Add up work done while this stage was open at any depth.
  for work in works:
    if stage notin work.open: continue
    result.ms += work.ms
    result.copies += float(work.copies)


template holds(reading: Reading[Stage], works: openArray[Work]) =
  ## Check each figure of reading against model; template, so failed check fails its test.
  var ms, copies, held_ms, held_copies = 0.0
  for work in works:
    ms += work.ms
    copies += float(work.copies)
  check reading.whole[Measure.Time] == some(ms)
  check reading.whole[Measure.Copies] == some(copies)
  check reading.whole[Measure.BytesCopied] == some(copies * BYTES_COPIED_ONCE)
  for stage in Stage:
    let
      row = reading.rows[stage]
      (own, whole) = (works.own(stage), works.whole(stage))
    check row.own[Measure.Time] == some(own.ms)
    check row.own[Measure.Copies] == some(own.copies)
    check row.whole[Measure.Time] == some(whole.ms)
    check row.whole[Measure.Copies] == some(whole.copies)
    held_ms += own.ms
    held_copies += own.copies
  check reading.rest(Measure.Time) == some(ms - held_ms)
  check reading.rest(Measure.Copies) == some(copies - held_copies)


proc rest(ms: float) = MS_SIMULATED += ms
  ## Move clock.


proc leaveEarly(steps: int): int =
  ## Return from inside of stage.
  TALLY.stage(Stage.Draw):
    for step in 0..<steps:
      rest(1.0)
      if step == 2: return step
  -1


suite "Internal: Tallies":
  setup:
    TALLY.stop
    TALLY.start


  test "each reading of random program equals plain model of it":
    randomize(0)
    var (frames, acts) = (0, 0)
    for _ in 0..<PROGRAMS:
      TALLY.stop
      TALLY.start
      var
        works: seq[Work]
        open: seq[Stage]
        frame_from = -1
        act_from: array[Stage, int]
      for stage in Stage: act_from[stage] = -1
      for _ in 0..<STEPS:
        let stage = Stage(rand(2))
        case rand(7)
        of 0, 1:
          if open.len == DEPTH_PROGRAM: continue
          TALLY.enter(stage)
          quietly: open.add stage
        of 2, 3:
          if open.len > 0: TALLY.leave(open.pop)
        of 4, 5:
          let
            ms = float(1 + rand(8))  # Slice, or tuple of both, would copy on JS, and so count.
            copies = rand(2)
          rest(ms)
          for _ in 0..<copies: copyOnce()
          quietly: works.add Work(ms: ms, copies: copies, open: open)
        of 6:
          TALLY.frame
          quietly:
            if frame_from >= 0:
              TALLY.reading(Unit.Frame).get.holds(works[frame_from..^1])
              inc frames
          frame_from = works.len
        else:
          if act_from[stage] < 0:
            TALLY.begin(stage)
            act_from[stage] = works.len
          else:
            TALLY.finish(stage)
            quietly:
              let reading = TALLY.reading(Unit.Act).get
              check reading.act == some(stage)
              reading.holds(works[act_from[stage]..^1])
            act_from[stage] = -1
            inc acts
    check frames >= FRAMES_FLOOR
    check acts >= ACTS_FLOOR


  test "stage gives value, and closes where body returns, breaks or raises":
    TALLY.frame
    let value = TALLY.stage(Stage.Pick):
      rest(2.0)
      41 + 1
    check value == 42
    check leaveEarly(9) == 2
    for _ in 0..3:
      TALLY.stage(Stage.Place):
        rest(1.0)
        break
    expect ValueError:
      TALLY.stage(Stage.Place):
        rest(4.0)
        raise newException(ValueError, "stage ends here")
    rest(8.0)
    TALLY.frame
    let reading = TALLY.reading(Unit.Frame).get
    check reading.rows[Stage.Pick].own[Measure.Time] == some(2.0)
    check reading.rows[Stage.Draw].own[Measure.Time] == some(3.0)
    check reading.rows[Stage.Place].own[Measure.Time] == some(5.0)
    check reading.rows[Stage.Place].calls == 2
    check reading.rest(Measure.Time) == some(8.0)


  test "row tells longest call, and calls past limit alone":
    TALLY.stop
    TALLY.start(ms_limit = 4.0)
    TALLY.frame
    for ms in [3.0, 4.0, 5.0, 9.0, 1.0]: TALLY.stage(Stage.Draw): rest(ms)
    TALLY.frame
    TALLY.stage(Stage.Draw): rest(2.0)
    TALLY.frame
    let row = TALLY.reading(Unit.Frame, 1).get.rows[Stage.Draw]
    check (row.calls, row.calls_over, row.ms_longest) == (5, 2, 9.0)
    let row_next = TALLY.reading(Unit.Frame).get.rows[Stage.Draw]
    check (row_next.calls, row_next.calls_over, row_next.ms_longest) == (1, 0, 2.0)


  test "stage that is only counted holds calls, and no figure":
    TALLY.frame
    TALLY.count(Stage.Walked, 30)
    TALLY.count(Stage.Walked)
    TALLY.count(Stage.Pick, 5)
    TALLY.stage(Stage.Pick): rest(1.0)
    TALLY.frame
    let reading = TALLY.reading(Unit.Frame).get
    check reading.rows[Stage.Walked].calls == 31
    check reading.rows[Stage.Walked].own[Measure.Time].isNone
    check reading.rows[Stage.Walked].whole[Measure.Copies].isNone
    check reading.rows[Stage.Pick].calls == 6
    check reading.rows[Stage.Pick].own[Measure.Time] == some(1.0)
    check reading.rows[Stage.Place].own[Measure.Time] == some(0.0)  # neither ran nor counted
    check reading.rest(Measure.Time) == some(0.0)


  test "act, run and batch each give reading of their own":
    TALLY.frame
    TALLY.act(Stage.Place): rest(3.0)
    TALLY.run: TALLY.stage(Stage.Draw): rest(5.0)
    TALLY.batch(10):
      rest(1.0)
      copyOnce()
    TALLY.frame
    let act = TALLY.reading(Unit.Act).get
    check act.act == some(Stage.Place)
    check act.rows[Stage.Place].own[Measure.Time] == some(3.0)
    check TALLY.reading(Unit.Run).get.rows[Stage.Draw].own[Measure.Time] == some(5.0)
    let batch = TALLY.reading(Unit.Call).get
    check batch.calls == 10
    check batch.whole[Measure.Time] == some(10.0)
    check batch.whole[Measure.Copies] == some(10.0)
    let frame = TALLY.reading(Unit.Frame).get
    check frame.act.isNone and frame.calls == 1
    check frame.whole[Measure.Time] == some(18.0)
    check frame.rows[Stage.Place].own[Measure.Time] == some(3.0)  # act names its work in frame too


  test "tally that stopped measures nothing, and keeps readings until next start":
    TALLY.frame
    TALLY.stage(Stage.Draw): rest(1.0)
    TALLY.frame
    TALLY.stop
    check not TALLY.isMeasuring
    TALLY.stage(Stage.Draw): rest(1.0)
    TALLY.count(Stage.Walked)
    TALLY.act(Stage.Pick): rest(1.0)
    TALLY.frame
    check TALLY.len(Unit.Frame) == 1 and TALLY.len(Unit.Act) == 0
    TALLY.start
    check TALLY.len(Unit.Frame) == 0
    TALLY.frame
    TALLY.frame
    check TALLY.reading(Unit.Frame).get.rows[Stage.Draw].calls == 0


  test "tally that takes times alone holds no count, and says that reader chose so":
    TALLY.stop
    TALLY.start(is_counting = false)
    TALLY.frame
    TALLY.stage(Stage.Draw):
      rest(2.0)
      copyOnce()
    TALLY.frame
    let row = TALLY.reading(Unit.Frame).get.rows[Stage.Draw]
    check row.own[Measure.Time] == some(2.0)
    for measure in Measure:
      if measure == Measure.Time: continue
      check row.own[measure].isNone
      check TALLY.reading(Unit.Frame).get.whole[measure].isNone
      check TALLY.instrument.gaps[measure] == {Gap.Choice}
    TALLY.stop
    TALLY.start
    check TALLY.instrument.coverage[Measure.Copies] == Coverage.Least  # counts again when asked


  test "start or stop inside stage leaves later stages whole":
    TALLY.stop
    TALLY.stage(Stage.Draw):
      TALLY.start
      TALLY.frame
      TALLY.stage(Stage.Pick): rest(2.0)
    TALLY.stage(Stage.Place):
      TALLY.stop
      TALLY.start
    TALLY.frame
    TALLY.stage(Stage.Pick): rest(3.0)
    TALLY.frame
    check TALLY.reading(Unit.Frame).get.rows[Stage.Pick].own[Measure.Time] == some(3.0)
    check TALLY.reading(Unit.Frame).get.rows[Stage.Draw].own[Measure.Time] == some(0.0)


  test "stage left open by hand closes with stage around it":
    TALLY.frame
    TALLY.enter(Stage.Draw)
    TALLY.enter(Stage.Pick)
    rest(2.0)
    TALLY.leave(Stage.Draw)
    TALLY.leave(Stage.Place)  # never entered, so closes nothing
    rest(1.0)
    TALLY.frame
    let reading = TALLY.reading(Unit.Frame).get
    check reading.rows[Stage.Pick].own[Measure.Time] == some(2.0)
    check reading.rows[Stage.Draw].whole[Measure.Time] == some(2.0)
    check reading.rest(Measure.Time) == some(1.0)


  test "stage too deep to hold still counts, and its time stays with last one held":
    proc dive(depth: int) =
      ## Open so many stages inside each other.
      if depth == 0: rest(1.0)
      else: TALLY.stage(Stage.Draw): dive(depth - 1)

    TALLY.frame
    dive(200)
    TALLY.stage(Stage.Pick): rest(1.0)
    TALLY.frame
    let reading = TALLY.reading(Unit.Frame).get
    check reading.rows[Stage.Draw].calls == 200
    check reading.rows[Stage.Draw].whole[Measure.Time] == some(1.0)
    check reading.rows[Stage.Pick].own[Measure.Time] == some(1.0)


  test "two tallies cut same time, and one that stops leaves other running":
    var second: Tally[Stage]
    second.start
    TALLY.frame
    second.frame
    TALLY.stage(Stage.Pick): second.stage(Stage.Draw):
      rest(2.0)
      copyOnce()
    second.stop
    copyOnce()
    TALLY.frame
    check TALLY.reading(Unit.Frame).get.whole[Measure.Copies] == some(2.0)
    check TALLY.reading(Unit.Frame).get.rows[Stage.Pick].own[Measure.Copies] == some(1.0)


  test "tally counts none of its own work":
    const measures = [Measure.Copies, Measure.Fills, Measure.Allocations, Measure.Elements]
    TALLY.frame
    for _ in 0..<50:
      TALLY.stage(Stage.Draw): discard
      TALLY.act(Stage.Pick): discard
      discard TALLY.mean(Unit.Act, Measure.Time)
      discard TALLY.median(Unit.Act, Stage.Pick, Measure.Time)
    TALLY.frame
    let whole = TALLY.reading(Unit.Frame).get.whole
    for measure in measures: check whole[measure].get(0.0) == 0.0


  test "reading costs program one fill at most, of variable that caller declares for it":
    TALLY.frame
    TALLY.frame
    for _ in 0..<50: discard TALLY.reading(Unit.Frame)
    TALLY.frame
    let whole = TALLY.reading(Unit.Frame).get.whole
    for measure in [Measure.Copies, Measure.Allocations, Measure.Elements]:
      check whole[measure].get(0.0) == 0.0
    check whole[Measure.Fills].get(0.0) <= 50.0  # none where compiler builds it in place


  test "clock that stands still gives no step and no cost, and never 0":
    check TALLY.instrument.ms_step.isNone
    check TALLY.instrument.ms_stage.isNone
