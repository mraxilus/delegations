## Test tally against plain model: list of each stretch of work, with stages and units open then.
##   Clock is simulated, and each copy is real, so times and counts of model are exact (IX.12).
##     Suite is part of program that it counts, so its own lists and checks stand in `quietly`.

{.experimental: "strictFuncs".}

import std/[algorithm, options, random, sequtils, unittest]

import ../../src/tallier/[clocks, counters, measures, readings, tallies]
import ./works


type
  Stage {.pure.} = enum Pick, Place, Draw, Walked
    ## Define stages of suite.

  EventKind {.pure.} = enum Worked, Entered, Left, Counted
    ## Define what happens in random program.

  Event = object  ## Define one step of random program, and stages open then, outermost first.
    kind: EventKind
    stage: Stage  ## Name stage entered, left or counted.
    ms: float  ## Give time of work, or of call that ends.
    ms_processor: float  ## Give time that processor spent on work, over all of its threads.
    copies: int
    open: seq[Stage]

  UnitOpen = object  ## Define unit that random program has open.
    opening: Opening
    unit: Unit
    act: Option[Stage]
    event: int  ## Locate first event inside it.


const  #  Bound random programs.
  PROGRAMS = 60
  STEPS = 160
  DEPTH_PROGRAM = 6
  UNITS_PROGRAM = 8  ## Bound units open beside frame, as many as tally holds.
  MS_LIMIT = 12.0  ## Hold time past which call counts as over.
  FRAMES_FLOOR = 300  ## Hold count of frames below which programs prove too little.
  UNITS_FLOOR = 100  ## Hold count of each other unit below which programs prove too little.
  OVER_FLOOR = 100  ## Hold count of calls over limit below which programs prove too little.
  FRAMES_READ = 40  ## Count frames that sums are read over.


var TALLY_SUITE: Tally[Stage]  ## Hold tally of suite; global, as importer holds its own.


template holds(reading: Reading[Stage], events: openArray[Event], is_processor_timed: bool) =
  ## Check each figure of reading against model; template, so failed check fails its test.
  template timed(ms: float): Option[float] = (if is_processor_timed: some(ms) else: none(float))
    ## Get time of processor that reading must hold, none where nobody took it.
  var ms, ms_processor, copies, held_ms, held_copies = 0.0
  for event in events:
    if event.kind != EventKind.Worked: continue
    ms += event.ms
    ms_processor += event.ms_processor
    copies += float(event.copies)
  check reading.whole[Measure.Time] == some(ms)
  check reading.whole[Measure.TimeProcessor] == timed(ms_processor)
  check reading.whole[Measure.Copies] == some(copies)
  check reading.whole[Measure.BytesCopied] == some(copies * BYTES_COPIED_ONCE)
  for stage in Stage:
    let row = reading.rows[stage]
    var
      own_ms, own_processor, own_copies, whole_ms, whole_processor, whole_copies = 0.0
      ms_longest = 0.0
      calls, calls_over = 0
    for event in events:
      case event.kind
      of EventKind.Worked:
        if stage notin event.open: continue
        whole_ms += event.ms
        whole_processor += event.ms_processor
        whole_copies += float(event.copies)
        if event.open[^1] != stage: continue
        own_ms += event.ms
        own_processor += event.ms_processor
        own_copies += float(event.copies)
      of EventKind.Entered, EventKind.Counted:
        if event.stage == stage: inc calls
      of EventKind.Left:
        if event.stage != stage: continue
        ms_longest = max(ms_longest, event.ms)
        if event.ms > MS_LIMIT: inc calls_over
    check (row.calls, row.calls_over, row.ms_longest) == (calls, calls_over, ms_longest)
    held_ms += own_ms
    held_copies += own_copies
    if stage == Stage.Walked and calls > 0:  # counted alone, with no clock
      check row.own[Measure.Time].isNone and row.whole[Measure.Copies].isNone
      continue
    check row.own[Measure.Time] == some(own_ms)
    check row.own[Measure.TimeProcessor] == timed(own_processor)
    check row.own[Measure.Copies] == some(own_copies)
    check row.own[Measure.BytesCopied] == some(own_copies * BYTES_COPIED_ONCE)
    check row.whole[Measure.Time] == some(whole_ms)
    check row.whole[Measure.TimeProcessor] == timed(whole_processor)
    check row.whole[Measure.Copies] == some(whole_copies)
    check row.whole[Measure.BytesCopied] == some(whole_copies * BYTES_COPIED_ONCE)
  check reading.rest(Measure.Time) == some(ms - held_ms)
  check reading.rest(Measure.Copies) == some(copies - held_copies)


proc rest(ms: float) = MS_SIMULATED += ms
  ## Move clock.


proc leaveEarly(steps: int): int =
  ## Return from inside of stage.
  TALLY_SUITE.stage(Stage.Draw):
    for step in 0..<steps:
      rest(1.0)
      if step == 2: return step
  -1


func walk(tally: var Tally[Stage], items: openArray[int]): int =
  ## Add items up, and count each one from inside of pure routine, as teacher asked on #1698.
  for item in items:
    tally.count(Stage.Walked)
    result += item


suite "Internal: Tallies":
  setup:
    MS_SIMULATED = 0.0  # Late clock takes last bits off small steps.
    TALLY_SUITE.stop
    TALLY_SUITE.start


  test "each reading of random program equals plain model of it":
    randomize(0)
    var
      frames, overs = 0
      closed: array[Unit, int]
    for program in 0..<PROGRAMS:
      let is_asked = program mod 2 == 0  # Other half of programs asks for no time of processor.
      TALLY_SUITE.stop
      TALLY_SUITE.start(ms_limit = MS_LIMIT, should_time_processor = is_asked)
      var
        events: seq[Event]
        open: seq[Stage]
        ms_entered: seq[float]
        units: seq[UnitOpen]
        frame_from = -1
      for _ in 0..<STEPS:
        let stage = Stage(rand(2))
        case rand(9)
        of 0, 1:
          if open.len == DEPTH_PROGRAM: continue
          TALLY_SUITE.enter(stage)
          quietly:
            events.add Event(kind: EventKind.Entered, stage: stage)
            open.add stage
            ms_entered.add MS_SIMULATED
        of 2, 3:
          if open.len == 0: continue
          let last = open.pop
          TALLY_SUITE.leave(last)
          quietly:
            let ms = MS_SIMULATED - ms_entered.pop
            events.add Event(kind: EventKind.Left, stage: last, ms: ms)
            if ms > MS_LIMIT: inc overs
        of 4, 5:
          let
            ms = float(1 + rand(8))  # Slice, or tuple of both, would copy on JS, and so count.
            ms_processor = ms * float(rand(3))  # Work waits, or runs on up to three threads.
            copies = rand(2)
          rest(ms)
          MS_PROCESSOR_SIMULATED += ms_processor
          for _ in 0..<copies: copyOnce()
          quietly:
            events.add Event(
              kind: EventKind.Worked, ms: ms, ms_processor: ms_processor, copies: copies, open: open
            )
        of 6:
          TALLY_SUITE.count(Stage.Walked)
          quietly: events.add Event(kind: EventKind.Counted, stage: Stage.Walked)
        of 7:
          TALLY_SUITE.frame
          quietly:
            if frame_from >= 0:
              let reading = TALLY_SUITE.reading(Unit.Frame).get
              check reading.act.isNone
              reading.holds(events[frame_from..^1], is_asked and HAS_PROCESSOR)
              inc frames
          frame_from = events.len
        of 8:
          if units.len == UNITS_PROGRAM: continue
          let
            unit = [Unit.Act, Unit.Run, Unit.Call][rand(2)]
            opening =
              if unit == Unit.Act: TALLY_SUITE.begin(stage) else: TALLY_SUITE.beginNameless(unit)
          quietly:
            units.add UnitOpen(
              opening: opening,
              unit: unit,
              act: if unit == Unit.Act: some(stage) else: none(Stage),
              event: events.len,
            )
        else:  # Closes any unit open, so units of one name overlap in each way.
          if units.len == 0: continue
          quietly:
            let
              index = rand(units.high)
              unit = units[index]
            units.delete(index)
            TALLY_SUITE.finish(unit.opening, calls = index + 1)
            let reading = TALLY_SUITE.reading(unit.unit).get
            check (reading.act, reading.calls) == (unit.act, index + 1)
            check reading.number == TALLY_SUITE.reading(unit.unit, 1).get(reading).number +
              (if TALLY_SUITE.len(unit.unit) > 1: 1 else: 0)
            reading.holds(events[unit.event..^1], is_asked and HAS_PROCESSOR)
            inc closed[unit.unit]
    check frames >= FRAMES_FLOOR
    check overs >= OVER_FLOOR
    for unit in [Unit.Act, Unit.Run, Unit.Call]: check closed[unit] >= UNITS_FLOOR


  test "stage gives value, and closes where body returns, breaks or raises":
    TALLY_SUITE.frame
    let value = TALLY_SUITE.stage(Stage.Pick):
      rest(2.0)
      41 + 1
    check value == 42
    check leaveEarly(9) == 2
    for _ in 0..3:
      TALLY_SUITE.stage(Stage.Place):
        rest(1.0)
        break
    expect ValueError:
      TALLY_SUITE.stage(Stage.Place):
        rest(4.0)
        raise newException(ValueError, "stage ends here")
    rest(8.0)
    TALLY_SUITE.frame
    let reading = TALLY_SUITE.reading(Unit.Frame).get
    check reading.rows[Stage.Pick].own[Measure.Time] == some(2.0)
    check reading.rows[Stage.Draw].own[Measure.Time] == some(3.0)
    check reading.rows[Stage.Place].own[Measure.Time] == some(5.0)
    check reading.rows[Stage.Place].calls == 2
    check reading.rest(Measure.Time) == some(8.0)


  test "name of stage or act is worked out once, before body runs":
    # Found by reviewer on 2026-12-24: name that changed in body closed other act, and lost this.
    var
      names = 0
      name = Stage.Pick

    proc nameNext(): Stage =
      ## Give name, and count how often it was asked for.
      inc names
      name

    TALLY_SUITE.frame
    TALLY_SUITE.act(nameNext()):
      rest(1.0)
      name = Stage.Place
    TALLY_SUITE.stage(nameNext()):
      rest(2.0)
      name = Stage.Draw
    TALLY_SUITE.frame
    check names == 2
    check TALLY_SUITE.len(Unit.Act) == 1
    check TALLY_SUITE.reading(Unit.Act).get.act == some(Stage.Pick)
    let reading = TALLY_SUITE.reading(Unit.Frame).get
    check reading.rows[Stage.Pick].own[Measure.Time] == some(1.0)
    check reading.rows[Stage.Place].own[Measure.Time] == some(2.0)


  test "row tells longest call, and calls past limit alone":
    TALLY_SUITE.stop
    TALLY_SUITE.start(ms_limit = 4.0)
    TALLY_SUITE.frame
    for ms in [3.0, 4.0, 5.0, 9.0, 1.0]: TALLY_SUITE.stage(Stage.Draw): rest(ms)
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.Draw): rest(2.0)
    TALLY_SUITE.frame
    let row = TALLY_SUITE.reading(Unit.Frame, 1).get.rows[Stage.Draw]
    check (row.calls, row.calls_over, row.ms_longest) == (5, 2, 9.0)
    let row_next = TALLY_SUITE.reading(Unit.Frame).get.rows[Stage.Draw]
    check (row_next.calls, row_next.calls_over, row_next.ms_longest) == (1, 0, 2.0)


  test "stage that is only counted holds calls, and no figure":
    TALLY_SUITE.frame
    TALLY_SUITE.count(Stage.Walked, 30)
    TALLY_SUITE.count(Stage.Walked)
    TALLY_SUITE.count(Stage.Pick, 5)
    TALLY_SUITE.stage(Stage.Pick): rest(1.0)
    TALLY_SUITE.frame
    let reading = TALLY_SUITE.reading(Unit.Frame).get
    check reading.rows[Stage.Walked].calls == 31
    check reading.rows[Stage.Walked].own[Measure.Time].isNone
    check reading.rows[Stage.Walked].whole[Measure.Copies].isNone
    check reading.rows[Stage.Pick].calls == 6
    check reading.rows[Stage.Pick].own[Measure.Time] == some(1.0)
    check reading.rows[Stage.Place].own[Measure.Time] == some(0.0)  # neither ran nor counted
    check reading.rest(Measure.Time) == some(0.0)
    # Found by reviewer on 2026-12-24: each sum of such stage gave 0, where row gave no figure.
    check TALLY_SUITE.mean(Unit.Frame, Stage.Walked, Measure.Time).isNone
    check TALLY_SUITE.median(Unit.Frame, Stage.Walked, Measure.Time).isNone
    check TALLY_SUITE.most(Unit.Frame, Stage.Walked, Measure.Copies).isNone
    check TALLY_SUITE.mean(Unit.Frame, Stage.Pick, Measure.Time) == some(1.0)


  test "pure routine counts what it walks":
    TALLY_SUITE.frame
    check TALLY_SUITE.walk([1, 2, 3, 4]) == 10
    TALLY_SUITE.frame
    check TALLY_SUITE.reading(Unit.Frame).get.rows[Stage.Walked].calls == 4


  test "instrument names work that no figure shows":
    check Unseen.Painting in TALLY_SUITE.instrument.unseen
    check (Unseen.Literals in TALLY_SUITE.instrument.unseen) == defined(js)


  test "act, run and batch each give reading of their own":
    TALLY_SUITE.frame
    TALLY_SUITE.act(Stage.Place): rest(3.0)
    TALLY_SUITE.run: TALLY_SUITE.stage(Stage.Draw): rest(5.0)
    TALLY_SUITE.batch(10):
      rest(1.0)
      copyOnce()
    TALLY_SUITE.frame
    let act = TALLY_SUITE.reading(Unit.Act).get
    check act.act == some(Stage.Place)
    check act.rows[Stage.Place].own[Measure.Time] == some(3.0)
    check TALLY_SUITE.reading(Unit.Run).get.rows[Stage.Draw].own[Measure.Time] == some(5.0)
    let batch = TALLY_SUITE.reading(Unit.Call).get
    check batch.calls == 10
    check batch.whole[Measure.Time] == some(10.0)
    check batch.whole[Measure.Copies] == some(10.0)
    let frame = TALLY_SUITE.reading(Unit.Frame).get
    check frame.act.isNone and frame.calls == 1
    check frame.whole[Measure.Time] == some(18.0)
    check frame.rows[Stage.Place].own[Measure.Time] == some(3.0)  # act names its work in frame too


  test "batch counts calls that began, where its body breaks, goes on or raises":
    # Found by reviewer on 2026-12-24: batch of 10 that broke in its fourth call claimed 10.
    template holdsLast(calls_begun: int, ms: float) =
      ## Check calls and time of last batch; template, so failed check fails its test.
      check TALLY_SUITE.reading(Unit.Call).get.calls == calls_begun
      check TALLY_SUITE.reading(Unit.Call).get.whole[Measure.Time] == some(ms)

    var count = 0
    TALLY_SUITE.batch(10):
      inc count
      rest(1.0)
      if count == 4: break
    holdsLast(4, 4.0)
    TALLY_SUITE.batch(10):
      rest(1.0)
      if count > 0: continue
      rest(1.0)
    holdsLast(10, 10.0)
    expect ValueError:
      TALLY_SUITE.batch(10):
        rest(1.0)
        raise newException(ValueError, "batch ends here")
    holdsLast(1, 1.0)
    TALLY_SUITE.batch(0): rest(1.0)
    holdsLast(0, 0.0)

    # Named batch does same, and its stage closes with it.
    count = 0
    TALLY_SUITE.batch(Stage.Draw, 10):
      inc count
      rest(1.0)
      if count == 4: break
    holdsLast(4, 4.0)
    expect ValueError:
      TALLY_SUITE.batch(Stage.Draw, 10):
        rest(1.0)
        raise newException(ValueError, "batch ends here")
    holdsLast(1, 1.0)
    rest(5.0)
    var name = Stage.Pick
    TALLY_SUITE.batch(name, 3):
      rest(1.0)
      name = Stage.Place
    holdsLast(3, 3.0)
    check TALLY_SUITE.reading(Unit.Call).get.rows[Stage.Pick].own[Measure.Time] == some(3.0)
    check TALLY_SUITE.reading(Unit.Call).get.rows[Stage.Draw].own[Measure.Time] == some(0.0)
    check TALLY_SUITE.reading(Unit.Call).get.rows[Stage.Pick].ms_longest == 3.0
    TALLY_SUITE.batch(Stage.Pick, (rest(9.0); 2)): rest(1.0)  # count is worked out before clock
    holdsLast(2, 2.0)
    TALLY_SUITE.batch((rest(9.0); 2)): rest(1.0)
    holdsLast(2, 2.0)


  test "sum over batches takes those of one name alone, where sum over frames takes each":
    # Found by pga_benchmark on 2026-12-25 (#1788): median of batches of any operation read 18.0 ns
    #   for call that took 6.3 ns. Name with no `as_ran` read 0.
    for turn in 1..5:
      TALLY_SUITE.frame
      TALLY_SUITE.batch(Stage.Draw, 10): rest(4.0)
      for _ in 1..2:
        TALLY_SUITE.batch(Stage.Pick, 100): rest(float(turn) / 100.0)
    TALLY_SUITE.frame
    let batch = TALLY_SUITE.reading(Unit.Call).get
    check batch.calls == 100 and batch.act.isNone
    check batch.rows[Stage.Pick].calls == 1 and batch.rows[Stage.Draw].calls == 0
    template near(found: Option[float], ms: float): bool = abs(found.get - ms) < 1e-9
      ## Tell whether sum is that time; hundred steps of clock miss it by last bits.
    check TALLY_SUITE.median(Unit.Call, Stage.Pick, Measure.Time).near(3.0)
    check TALLY_SUITE.mean(Unit.Call, Stage.Pick, Measure.Time).near(3.0)
    check TALLY_SUITE.most(Unit.Call, Stage.Pick, Measure.Time).near(5.0)
    check TALLY_SUITE.median(Unit.Call, Stage.Draw, Measure.Time).near(40.0)
    check TALLY_SUITE.mean(Unit.Call, Stage.Draw, Measure.Time).near(40.0)
    check TALLY_SUITE.mean(Unit.Call, Stage.Walked, Measure.Time).isNone
    check TALLY_SUITE.median(Unit.Call, Stage.Walked, Measure.Time).isNone
    check TALLY_SUITE.most(Unit.Call, Stage.Walked, Measure.Time).isNone
    check TALLY_SUITE.median(Unit.Call, Stage.Draw, Measure.Time, as_ran = false).near(0.0)
    check TALLY_SUITE.median(Unit.Call, Stage.Pick, Measure.Time, count = 2).near(5.0)
    check TALLY_SUITE.median(Unit.Call, Stage.Draw, Measure.Time, count = 2).isNone

    # Frame and run in which no batch ran count with 0, as they did.
    for _ in 1..6: TALLY_SUITE.frame
    check TALLY_SUITE.median(Unit.Frame, Stage.Draw, Measure.Time).near(0.0)
    check TALLY_SUITE.mean(Unit.Frame, Stage.Draw, Measure.Time).near(200.0 / 11.0)
    TALLY_SUITE.run: TALLY_SUITE.stage(Stage.Draw): rest(6.0)
    for _ in 1..2: TALLY_SUITE.run: rest(1.0)
    check TALLY_SUITE.median(Unit.Run, Stage.Draw, Measure.Time).near(0.0)
    check TALLY_SUITE.mean(Unit.Run, Stage.Draw, Measure.Time).near(2.0)
    check TALLY_SUITE.most(Unit.Run, Stage.Walked, Measure.Time).near(0.0)


  test "sum over acts takes those of one name too":
    # Found by reviewer on 2026-12-25: median of three acts of 5 ms read 0 beside four others.
    for _ in 1..3: TALLY_SUITE.act(Stage.Pick): rest(5.0)
    for _ in 1..4: TALLY_SUITE.act(Stage.Draw): rest(1.0)
    check TALLY_SUITE.median(Unit.Act, Stage.Pick, Measure.Time) == some(5.0)
    check TALLY_SUITE.mean(Unit.Act, Stage.Pick, Measure.Time) == some(5.0)
    check TALLY_SUITE.most(Unit.Act, Stage.Walked, Measure.Time).isNone


  test "batch runs its own loop and stage, whatever routines its caller has":
    # Found by reviewer on 2026-12-25: routines of caller by these names took their place.
    template repeatCalls(calls: var int, count: int, body: untyped) = calls = -1
      ## Stand for routine of caller; so does next one.
    template stage(tally: var Tally[Stage], name: Stage, body: untyped) = discard
    var count = 0
    TALLY_SUITE.batch(4): inc count
    TALLY_SUITE.batch(Stage.Pick, 5): inc count
    check count == 9
    check TALLY_SUITE.reading(Unit.Call).get.calls == 5
    check TALLY_SUITE.reading(Unit.Call).get.rows[Stage.Pick].calls == 1


  test "unit inside other one of same name leaves that one whole":
    # Found by reviewer on 2026-12-24: inner one took place of outer one, whose time was lost.
    proc runs(depth: int) =
      ## Run so many runs, each inside last one, and each 1 ms longer than one inside it.
      rest(1.0)
      if depth > 1: TALLY_SUITE.run: runs(depth - 1)

    proc acts(depth: int) =
      ## Do same with acts.
      rest(1.0)
      if depth > 1: TALLY_SUITE.act(Stage.Pick): acts(depth - 1)

    proc batches(depth: int) =
      ## Do same with batches of two calls, whose inner one runs in each call.
      rest(1.0)
      if depth > 1: TALLY_SUITE.batch(2): batches(depth - 1)

    TALLY_SUITE.run: runs(4)
    TALLY_SUITE.act(Stage.Pick): acts(4)
    TALLY_SUITE.batch(2): batches(2)
    for unit in [Unit.Run, Unit.Act]:
      check TALLY_SUITE.len(unit) == 4
      for age in 0..<TALLY_SUITE.len(unit):
        check TALLY_SUITE.reading(unit, age).get.whole[Measure.Time] == some(float(4 - age))
    check TALLY_SUITE.len(Unit.Call) == 3
    check TALLY_SUITE.reading(Unit.Call).get.whole[Measure.Time] == some(6.0)


  test "act that begins again before first one ends gives reading of each":
    TALLY_SUITE.begin(Stage.Pick)
    rest(1.0)
    TALLY_SUITE.begin(Stage.Pick)
    rest(2.0)
    TALLY_SUITE.finish(Stage.Pick)
    rest(4.0)
    TALLY_SUITE.finish(Stage.Pick)
    TALLY_SUITE.finish(Stage.Pick)  # finds none open, so closes nothing
    check TALLY_SUITE.len(Unit.Act) == 2
    check TALLY_SUITE.reading(Unit.Act, 1).get.whole[Measure.Time] == some(2.0)
    check TALLY_SUITE.reading(Unit.Act, 0).get.whole[Measure.Time] == some(7.0)

    # Newer act takes place that other one left, below place of older act of its name.
    TALLY_SUITE.begin(Stage.Draw)
    TALLY_SUITE.begin(Stage.Pick)
    rest(1.0)
    TALLY_SUITE.finish(Stage.Draw)
    TALLY_SUITE.begin(Stage.Pick)
    rest(2.0)
    TALLY_SUITE.finish(Stage.Pick)
    check TALLY_SUITE.reading(Unit.Act).get.whole[Measure.Time] == some(2.0)


  test "ninth unit takes place of oldest act, and never of run, batch or frame around it":
    # Found by reviewer on 2026-12-24: run whose body began eight acts that never end gave nothing.
    TALLY_SUITE.frame
    TALLY_SUITE.run:
      TALLY_SUITE.batch(1):
        for _ in 0..<20: TALLY_SUITE.begin(Stage.Pick)
        rest(4.0)
    TALLY_SUITE.frame
    for unit in [Unit.Frame, Unit.Run, Unit.Call]:
      check TALLY_SUITE.len(unit) == 1
      check TALLY_SUITE.reading(unit).get.whole[Measure.Time] == some(4.0)


  test "act pushed out is oldest one, and unit that finds no place opens nothing":
    # Found by reviewer on 2026-12-24: tally that pushed out newest one passed each test.
    const places = 8
    var openings: seq[Opening]
    for index in 0..places:
      quietly: openings.add TALLY_SUITE.begin(Stage.Pick)
      rest(1.0)
    TALLY_SUITE.finish(openings[0])
    check TALLY_SUITE.len(Unit.Act) == 0
    for index in 1..places:
      TALLY_SUITE.finish(openings[index])
      check TALLY_SUITE.len(Unit.Act) == index
      check TALLY_SUITE.reading(Unit.Act).get.whole[Measure.Time] == some(float(places + 1 - index))

    # Runs alone take each place, so one more of any kind finds none, and tallies nothing wrong.
    for _ in 0..<places: discard TALLY_SUITE.beginNameless(Unit.Run)
    check TALLY_SUITE.begin(Stage.Pick) == Opening(0)
    check TALLY_SUITE.beginNameless(Unit.Run) == Opening(0)
    TALLY_SUITE.finish(Stage.Pick)
    check TALLY_SUITE.len(Unit.Act) == places


  test "end of act that earlier start began closes nothing of later start":
    # Found by reviewer on 2026-12-24: late paint closed act that later start had opened.
    let opening = TALLY_SUITE.begin(Stage.Pick)
    TALLY_SUITE.stop
    check TALLY_SUITE.begin(Stage.Pick) == Opening(0)  # tally that stopped opens nothing
    TALLY_SUITE.start
    TALLY_SUITE.begin(Stage.Pick)
    rest(1.0)
    TALLY_SUITE.finish(opening)
    check TALLY_SUITE.len(Unit.Act) == 0
    rest(1.0)
    TALLY_SUITE.finish(Stage.Pick)
    check TALLY_SUITE.reading(Unit.Act).get.whole[Measure.Time] == some(2.0)


  test "act that never ends leaves room for later ones":
    for _ in 0..<100: TALLY_SUITE.begin(Stage.Pick)
    TALLY_SUITE.finish(Stage.Pick)
    TALLY_SUITE.act(Stage.Draw): rest(3.0)
    check TALLY_SUITE.reading(Unit.Act).get.act == some(Stage.Draw)
    check TALLY_SUITE.reading(Unit.Act).get.whole[Measure.Time] == some(3.0)
    TALLY_SUITE.frame
    for _ in 0..<100: TALLY_SUITE.begin(Stage.Pick)
    TALLY_SUITE.act(Stage.Place): rest(5.0)
    TALLY_SUITE.frame
    check TALLY_SUITE.reading(Unit.Act).get.act == some(Stage.Place)
    check TALLY_SUITE.reading(Unit.Frame).get.whole[Measure.Time] == some(5.0)


  test "act that began before its handler holds that wait, and no stage does":
    MS_SIMULATED = 100.0
    TALLY_SUITE.begin(Stage.Pick, ms_from = 88.0)
    TALLY_SUITE.stage(Stage.Pick): rest(5.0)
    rest(2.0)
    TALLY_SUITE.finish(Stage.Pick)
    let reading = TALLY_SUITE.reading(Unit.Act).get
    check reading.ms_start == 88.0
    check reading.whole[Measure.Time] == some(19.0)
    check reading.rows[Stage.Pick].own[Measure.Time] == some(5.0)
    check reading.rest(Measure.Time) == some(14.0)


  test "tally that stopped measures nothing, and keeps readings until next start":
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.Draw): rest(1.0)
    TALLY_SUITE.frame
    TALLY_SUITE.stop
    check not TALLY_SUITE.isMeasuring
    TALLY_SUITE.stage(Stage.Draw): rest(1.0)
    TALLY_SUITE.count(Stage.Walked)
    TALLY_SUITE.act(Stage.Pick): rest(1.0)
    TALLY_SUITE.frame
    check TALLY_SUITE.len(Unit.Frame) == 1 and TALLY_SUITE.len(Unit.Act) == 0
    TALLY_SUITE.start
    check TALLY_SUITE.len(Unit.Frame) == 0
    TALLY_SUITE.frame
    TALLY_SUITE.frame
    check TALLY_SUITE.reading(Unit.Frame).get.rows[Stage.Draw].calls == 0


  test "tally that takes times alone holds no count, and says that reader chose so":
    TALLY_SUITE.stop
    TALLY_SUITE.start(is_counting = false)
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.Draw):
      rest(2.0)
      copyOnce()
    TALLY_SUITE.frame
    let row = TALLY_SUITE.reading(Unit.Frame).get.rows[Stage.Draw]
    check row.own[Measure.Time] == some(2.0)
    for measure in Measure:
      if measure == Measure.Time: continue
      check row.own[measure].isNone
      check TALLY_SUITE.reading(Unit.Frame).get.whole[measure].isNone
      let is_known = measure != Measure.TimeProcessor or HAS_PROCESSOR
      check TALLY_SUITE.instrument.gaps[measure] == (if is_known: {Gap.Choice} else: {Gap.Target})
    TALLY_SUITE.stop
    TALLY_SUITE.start
    check TALLY_SUITE.instrument.coverage[Measure.Copies] == Coverage.Least  # asked again
    check TALLY_SUITE.instrument.gaps[Measure.TimeProcessor] ==
      (if HAS_PROCESSOR: {Gap.Choice} else: {Gap.Target})  # which needs word of its own


  test "time of processor stands beside time of clock alone, with no count, where start asks so":
    TALLY_SUITE.stop
    TALLY_SUITE.start(is_counting = false, should_time_processor = true)
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.Draw):  # two threads at work
      rest(2.0)
      MS_PROCESSOR_SIMULATED += 4.0
    TALLY_SUITE.stage(Stage.Place): rest(3.0)  # wait for other program
    TALLY_SUITE.frame
    let reading = TALLY_SUITE.reading(Unit.Frame).get
    check reading.whole[Measure.Time] == some(5.0)
    check reading.whole[Measure.Copies].isNone
    when HAS_PROCESSOR:
      check TALLY_SUITE.instrument.coverage[Measure.TimeProcessor] == Coverage.Whole
      check TALLY_SUITE.instrument.gaps[Measure.TimeProcessor] == {}
      check reading.rows[Stage.Draw].own[Measure.TimeProcessor] == some(4.0)
      check reading.rows[Stage.Place].own[Measure.TimeProcessor] == some(0.0)
      check reading.rest(Measure.TimeProcessor) == some(0.0)
      check TALLY_SUITE.mean(Unit.Frame, Measure.TimeProcessor) == some(4.0)
    else:
      check TALLY_SUITE.instrument.gaps[Measure.TimeProcessor] == {Gap.Target}
      check reading.whole[Measure.TimeProcessor].isNone


  test "start or stop inside stage leaves later stages whole":
    TALLY_SUITE.stop
    TALLY_SUITE.stage(Stage.Draw):
      TALLY_SUITE.start
      TALLY_SUITE.frame
      TALLY_SUITE.stage(Stage.Pick): rest(2.0)
    TALLY_SUITE.stage(Stage.Place):
      TALLY_SUITE.stop
      TALLY_SUITE.start
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.Pick): rest(3.0)
    TALLY_SUITE.frame
    check TALLY_SUITE.reading(Unit.Frame).get.rows[Stage.Pick].own[Measure.Time] == some(3.0)
    check TALLY_SUITE.reading(Unit.Frame).get.rows[Stage.Draw].own[Measure.Time] == some(0.0)


  test "stage left open by hand closes with stage around it":
    TALLY_SUITE.frame
    TALLY_SUITE.enter(Stage.Draw)
    TALLY_SUITE.enter(Stage.Pick)
    rest(2.0)
    TALLY_SUITE.leave(Stage.Draw)
    TALLY_SUITE.leave(Stage.Place)  # never entered, so closes nothing
    rest(1.0)
    TALLY_SUITE.frame
    let reading = TALLY_SUITE.reading(Unit.Frame).get
    check reading.rows[Stage.Pick].own[Measure.Time] == some(2.0)
    check reading.rows[Stage.Draw].whole[Measure.Time] == some(2.0)
    check reading.rest(Measure.Time) == some(1.0)


  test "stage too deep to hold still counts, and its time stays with last one held":
    proc dive(depth: int) =
      ## Open so many stages inside each other.
      if depth == 0: rest(1.0)
      else: TALLY_SUITE.stage(Stage.Draw): dive(depth - 1)

    TALLY_SUITE.frame
    dive(200)
    TALLY_SUITE.stage(Stage.Pick): rest(1.0)
    TALLY_SUITE.frame
    let reading = TALLY_SUITE.reading(Unit.Frame).get
    check reading.rows[Stage.Draw].calls == 200
    check reading.rows[Stage.Draw].whole[Measure.Time] == some(1.0)
    check reading.rows[Stage.Pick].own[Measure.Time] == some(1.0)


  test "two tallies cut same time, and one that stops leaves other running":
    var second: Tally[Stage]
    second.start
    TALLY_SUITE.frame
    second.frame
    TALLY_SUITE.stage(Stage.Pick): second.stage(Stage.Draw):
      rest(2.0)
      copyOnce()
    second.stop
    copyOnce()
    TALLY_SUITE.frame
    check TALLY_SUITE.reading(Unit.Frame).get.whole[Measure.Copies] == some(2.0)
    check TALLY_SUITE.reading(Unit.Frame).get.rows[Stage.Pick].own[Measure.Copies] == some(1.0)


  test "tally that dies, or that is copied, adds nothing to one that measures":
    # Found by reviewer on 2026-12-24: each local tally that died took 444,960 bytes held off.
    when not (defined(js) or defined(gcDestructors)): skip()  # Collector frees it some time later.
    else:
      proc runLocal(is_counting: bool) =
        ## Run tally that lives as long as this routine, and copy of it that lives less long.
        var local: Tally[Stage]
        local.start(is_counting = is_counting)
        local.stop
        block:
          var copied = local
          copied.start(is_counting = is_counting)
          copied.stop
        check local.len(Unit.Frame) == 0  # Reads it again, else compiler moves it into copy.

      for is_counting in [true, false]:
        TALLY_SUITE.frame
        for _ in 0..<3: runLocal(is_counting)
        TALLY_SUITE.frame
        check TALLY_SUITE.reading(Unit.Frame).get.whole[Measure.BytesHeld].get(0.0) == 0.0


  test "each routine of reader gives what readings themselves hold, for each choice":
    # Found by reviewer on 2026-12-24: `mean` that swapped two choices and dropped third one passed,
    #   and so did `slowest` that gave newest.
    func isTaken(reading: Reading[Stage], as_ran: bool, ms_least: float): bool =
      ## Tell whether sum takes reading in.
      reading.whole[Measure.Time].get >= ms_least and
        (not as_ran or reading.rows[Stage.Draw].calls > 0)

    func medianPlain(values: seq[float]): float =
      ## Get median of plain list.
      let (rising, middle) = (values.sorted, values.len div 2)
      if values.len mod 2 == 1: rising[middle] else: (rising[middle-1] + rising[middle]) / 2.0

    template agrees(sums: array[3, Option[float]], values: seq[float]) =
      ## Check mean, median and most against plain list; template, so failed check fails its test.
      let
        given = sums
        plain = values
      if plain.len == 0: check given == [none(float), none(float), none(float)]
      else:
        check abs(given[0].get - plain.foldl(a + b) / float(plain.len)) < 1e-9
        check given[1] == some(plain.medianPlain)
        check given[2] == some(plain.max)

    randomize(2)
    TALLY_SUITE.frame
    for number in 0..<FRAMES_READ:
      if number mod 3 > 0:
        TALLY_SUITE.stage(Stage.Draw):
          rest(float(rand(1..9)))
          TALLY_SUITE.stage(Stage.Pick):
            rest(float(rand(1..9)))
            copyOnce()
      rest(float(rand(1..20)))
      if number mod 4 != 1:  # share of browser never comes for other frames
        TALLY_SUITE.browserTook(TALLY_SUITE.numberFrame, MS_SIMULATED - float(rand(1..9)))
      TALLY_SUITE.frame

    var readings: seq[Reading[Stage]]  # newest first
    quietly:
      for age in 0..<TALLY_SUITE.len(Unit.Frame):
        readings.add TALLY_SUITE.reading(Unit.Frame, age).get
    check readings.len == FRAMES_READ
    check readings.countIt(it.ms_browser.isSome) == FRAMES_READ * 3 div 4
    for count in [1, 5, FRAMES_READ, 10 * FRAMES_READ]:
      for ms_least in [0.0, 12.0, 30.0]:
        for measure in [Measure.Time, Measure.Copies]:
          let whole = readings[0..<min(count, FRAMES_READ)].filterIt(it.isTaken(false, ms_least))
          agrees(
            [
              TALLY_SUITE.mean(Unit.Frame, measure, count, ms_least),
              TALLY_SUITE.median(Unit.Frame, measure, count, ms_least),
              TALLY_SUITE.most(Unit.Frame, measure, count, ms_least),
            ],
            whole.mapIt(it.whole[measure].get),
          )
          let painted = whole.filterIt(it.ms_browser.isSome and measure == Measure.Time)
          for (part, values) in [
            (Part.Rest, whole.mapIt(it.rest(measure).get)),
            (Part.Browser, painted.mapIt(it.ms_browser.get)),
          ]:
            agrees(
              [
                TALLY_SUITE.mean(Unit.Frame, part, measure, count, ms_least),
                TALLY_SUITE.median(Unit.Frame, part, measure, count, ms_least),
                TALLY_SUITE.most(Unit.Frame, part, measure, count, ms_least),
              ],
              values,
            )
          for (as_own, as_ran) in [(false, false), (false, true), (true, false), (true, true)]:
            let taken = readings[0..<min(count, FRAMES_READ)].filterIt(it.isTaken(as_ran, ms_least))
            agrees(
              [
                TALLY_SUITE.mean(
                  Unit.Frame, Stage.Draw, measure, as_own, as_ran, count, ms_least
                ),
                TALLY_SUITE.median(
                  Unit.Frame, Stage.Draw, measure, as_own, as_ran, count, ms_least
                ),
                TALLY_SUITE.most(
                  Unit.Frame, Stage.Draw, measure, as_own, as_ran, count, ms_least
                ),
              ],
              taken.mapIt(
                if as_own: it.rows[Stage.Draw].own[measure].get
                else: it.rows[Stage.Draw].whole[measure].get
              ),
            )

    let times = readings.mapIt(it.whole[Measure.Time].get)
    check TALLY_SUITE.slowest(Unit.Frame).get == readings[times.find(times.max)]
    check TALLY_SUITE.slowest(Unit.Run).isNone
    var
      written = newSeq[float](2 * FRAMES_READ)
      shares = newSeq[float](3)
    check TALLY_SUITE.times(Unit.Frame, written) == FRAMES_READ
    check written[0..<FRAMES_READ] == times.reversed  # oldest first
    check TALLY_SUITE.shares(Unit.Frame, [0.0, 12.0, 100.0], shares) == FRAMES_READ
    check shares == [1.0, times.countIt(it >= 12.0) / FRAMES_READ, 0.0]


  test "times of each unit reach as far back as those of frames, unless importer chooses":
    # Asked for by `ricysoho`: page that streams words has act for each, and more than 64 (#1807).
    const count = 2048 + 5
    let expected = toSeq(5..<count).mapIt(float(1 + it mod 7))
    var
      written = newSeq[float](count)
      shares = newSeq[float](3)
    TALLY_SUITE.frame
    for index in 0..<count:
      let ms = float(1 + index mod 7)
      TALLY_SUITE.act(Stage.Pick): rest(ms)
      TALLY_SUITE.run: rest(ms)
      TALLY_SUITE.batch(1): rest(ms)
      TALLY_SUITE.frame
    for unit in Unit:
      # Rows stay fewer, since each one is large; frames come far more often than others.
      check TALLY_SUITE.len(unit) == (if unit == Unit.Frame: 480 else: 64)
      check TALLY_SUITE.times(unit, written) == 2048
      let part = if unit == Unit.Frame: 3.0 else: 1.0  # Frame holds act, run and batch.
      check written[0..<2048].mapIt(it / part) == expected  # oldest first
      check TALLY_SUITE.shares(unit, [0.0, 4.0 * part, 8.0 * part], shares) == 2048
      check shares == [1.0, expected.countIt(it >= 4.0) / 2048, 0.0]


  test "importer chooses how many readings of each unit stand, from next start on":
    # Asked for by Architect: importer sets each window, and library holds defaults alone (#1812).
    var
      tally: Tally[Stage]
      written = newSeq[float](4000)

    proc fill(count: int) =
      ## Close so many acts, runs and batches, first hundred of them slow.
      for index in 0..<count:
        let ms = if index < 100: 9.0 else: 1.0
        tally.act(Stage.Pick): rest(ms)
        tally.run: rest(ms)
        tally.batch(1): rest(ms)

    tally.keep(Unit.Act, rows = 600, times = 900)
    tally.keep(Unit.Run, rows = 1, times = 1)
    tally.keep(Unit.Call, rows = 3000)  # past times of default, which then reach as far
    for _ in 1..2:  # choice holds for later start too
      tally.start(is_counting = false)
      fill(600)
      check [Unit.Act, Unit.Run, Unit.Call].mapIt(tally.len(it)) == [600, 1, 600]
      check [Unit.Act, Unit.Run, Unit.Call].mapIt(tally.times(it, written)) == [600, 1, 600]
      check tally.mean(Unit.Act, Measure.Time) == some((100 * 9.0 + 500) / 600)  # each one kept
      check tally.most(Unit.Act, Stage.Pick, Measure.Time) == some(9.0)
      check tally.slowest(Unit.Act).get.number == 99
      check tally.reading(Unit.Run).get.number == 599
      check tally.reading(Unit.Run, 1).isNone
      fill(2500)
      check tally.len(Unit.Act) == 600 and tally.len(Unit.Call) == 3000
      check tally.times(Unit.Act, written) == 900 and tally.times(Unit.Call, written) == 3000
      tally.stop

    # Hold that choice made while tally measures waits for next start.
    tally.start(is_counting = false)
    tally.keep(Unit.Act, rows = 2, times = 2)
    fill(5)
    check tally.len(Unit.Act) == 5
    tally.stop
    tally.start(is_counting = false)
    fill(5)
    check tally.len(Unit.Act) == 2 and tally.times(Unit.Act, written) == 2
    tally.stop
    tally.keep(Unit.Act, rows = 3)  # and none said, so times take default again
    tally.start(is_counting = false)
    fill(2100)
    check tally.len(Unit.Act) == 3 and tally.times(Unit.Act, written) == TIMES
    tally.stop
    let none_kept = 0  # Literal fails as it compiles, and computed one as it runs.
    expect RangeDefect: tally.keep(Unit.Act, rows = none_kept)
    expect RangeDefect: tally.keep(Unit.Act, rows = 1, times = none_kept)


  test "tally that starts or stops adds nothing to one that measures":
    # Found by reviewer on 2026-12-24: its control added 1 copy and 1 fill, and its storage 703,392
    #   bytes held.
    var second: Tally[Stage]
    for is_counting in [true, false, true]:
      TALLY_SUITE.frame
      second.start(is_counting = is_counting)
      second.frame
      copyOnce()
      second.frame
      second.stop
      TALLY_SUITE.frame
      let whole = TALLY_SUITE.reading(Unit.Frame).get.whole
      check whole[Measure.Copies] == some(1.0)
      check whole[Measure.BytesCopied] == some(BYTES_COPIED_ONCE)
      check TALLY_SUITE.reading(Unit.Frame).get.rest(Measure.Copies) == some(1.0)
      for measure in [Measure.Fills, Measure.Allocations, Measure.BytesAllocated]:
        check whole[measure].get(0.0) == 0.0
      check whole[Measure.BytesHeld].get(0.0) == 0.0


  test "tally that starts with other lengths adds nothing to one that measures":
    # Found by reviewer on 2026-12-31: Nim kept block of list that grew or shrank in its place, so
    #   start that counted it left -4 allocations here, and -2 after median.
    var second: Tally[Stage]
    for rows in [480, 9, 900, 2, 2]:
      second.keep(Unit.Frame, rows = rows)
      second.start
      for _ in 1..3: second.frame
      discard second.median(Unit.Frame, Measure.Time)
      second.stop
      TALLY_SUITE.frame
      second.start
      second.stop
      TALLY_SUITE.frame
      let whole = TALLY_SUITE.reading(Unit.Frame).get.whole
      for measure in [Measure.Allocations, Measure.BytesAllocated, Measure.BytesHeld]:
        check whole[measure].get(0.0) == 0.0


  test "start that keeps fewer readings gives memory back":
    when defined(js): skip()  # Engine tells no page what it holds.
    else:
      var tally: Tally[Stage]

      proc hold(rows: int): int =
        ## Start tally that keeps so many frames, and give memory that program then holds.
        tally.keep(Unit.Frame, rows = rows)
        tally.start(is_counting = false)
        tally.stop
        GC_fullCollect()  # Collector frees list some time later, where build has one.
        getOccupiedMem()

      let (few, many) = (hold(5), hold(20_000))
      if many == 0: skip()  # Allocator of C tells nobody what it holds.
      else: check many > 2 * few and hold(5) <= few


  test "tally counts none of its own work":
    const
      marks = [0.0, 1.0, 2.0]
      measures = [Measure.Copies, Measure.Fills, Measure.Allocations, Measure.Elements]
    var times: array[60, float]
    TALLY_SUITE.frame
    for _ in 0..<50:
      TALLY_SUITE.stage(Stage.Draw): discard
      TALLY_SUITE.act(Stage.Pick): discard
      discard TALLY_SUITE.mean(Unit.Act, Measure.Time)
      discard TALLY_SUITE.median(Unit.Act, Stage.Pick, Measure.Time)
      discard TALLY_SUITE.most(Unit.Act, Measure.Time)
      for part in Part:
        discard TALLY_SUITE.mean(Unit.Act, part, Measure.Time)
        discard TALLY_SUITE.median(Unit.Act, part, Measure.Time)
      discard TALLY_SUITE.times(Unit.Act, times)
      discard TALLY_SUITE.shares(Unit.Act, marks, times)
    TALLY_SUITE.frame
    let whole = TALLY_SUITE.reading(Unit.Frame).get.whole
    for measure in measures: check whole[measure].get(0.0) == 0.0


  test "reading costs program one fill at most, of variable that caller declares for it":
    TALLY_SUITE.frame
    TALLY_SUITE.frame
    for _ in 0..<50: discard TALLY_SUITE.reading(Unit.Frame)
    TALLY_SUITE.frame
    let whole = TALLY_SUITE.reading(Unit.Frame).get.whole
    for measure in [Measure.Copies, Measure.Allocations, Measure.Elements]:
      check whole[measure].get(0.0) == 0.0
    check whole[Measure.Fills].get(0.0) <= 50.0  # none where compiler builds it in place


  test "clock that stands still gives no step and no cost, and never 0":
    check TALLY_SUITE.instrument.ms_step.isNone
    check TALLY_SUITE.instrument.ms_stage.isNone
