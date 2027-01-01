discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing -d:release $options $file"
"""
## Test instrument on real clock, which every other suite moves by hand (IX.12).
##   No limit on time decides any verdict: each stage ends once clock took steps, however slow.

{.experimental: "strictFuncs".}

when defined(js): {.define: nodejs.}  # Lets `std/unittest` find Node; C build refuses flag.

when compileOption("profiler"):
  import std/nimprof

import std/[options, unittest]
when defined(js): import std/sequtils
else: import std/[os, times]

import ../src/tallier
import ../src/tallier/clocks


type Stage {.pure.} = enum Outer, Inner
  ## Define stages of suite.


const  #  Bound work of suite, and say where processor has clock.
  IS_PROCESSOR_TIMED = defined(linux) and not defined(js)
    ## Say it apart from module of clocks, which suite holds to it.
  STEPS = 20  ## Count steps of clock that each stage waits for.
  SECONDS_WORKED = 0.02  ## Give time of processor that each thread of suite works for.
  STARTS_AGAIN = 5  ## Count later starts whose cost of stage suite compares with first one.
  READS_MOST = 1_000  ## Bound reads of clock by start that searches for no step.
  READS_COARSE = 300_000  ## Count reads for each step of clock that outlasts one search.
  READS_NEVER = 1_000_000_000  ## Count more reads than suite makes, so clock stands still.
  STARTS_SEARCHING = 4  ## Count starts that search for step, as `STARTS_STEP` of tally bounds them.
  COMMAND_WORKED = "i=0; while [ $i -lt 200000 ]; do i=$((i+1)); done"
    ## Hold command of shell that works by itself, for far longer than it takes to start.


var TALLY_SUITE: Tally[Stage]  ## Hold tally of suite; global, as importer holds its own.


proc runUntilMoved() =
  ## Run until clock moved so many times.
  var last = nowMilliseconds()
  for _ in 0..<STEPS:
    while nowMilliseconds() == last: discard
    last = nowMilliseconds()


when defined(js):
  proc holdClock(reads_step: int) {.importjs: """
((reads_step) => {
  const ms = Math.floor(performance.now());
  let reads_all = 0;
  globalThis.READS = 0;
  const value = () => { READS += 1; return ms + 16 * Math.floor(++reads_all / reads_step); };
  Object.defineProperty(performance, "now", { value, configurable: true });
})(#)""".}
    ## Move clock of engine by one step in so many reads from now on, and count its reads.
    ##   Node 18 keeps `now` read-only, so assignment would leave clock running, and say nothing.


  proc takeReads(): int {.importjs: "((reads) => { READS = 0; return reads; })(READS@)".}
    ## Give reads of clock since last call.


when IS_PROCESSOR_TIMED:
  proc work() {.thread.} =
    ## Keep processor at work until it spent so long on this thread, by clock of standard library.
    let started = cpuTime()
    while cpuTime() - started < SECONDS_WORKED: discard


suite "Internal: Clocks":
  test "start reads step of clock, and what one stage costs":
    TALLY_SUITE.start
    let (ms_step, ms_stage) = (TALLY_SUITE.instrument.ms_step, TALLY_SUITE.instrument.ms_stage)
    check ms_step.isSome and ms_step.get > 0.0
    check ms_stage.isSome and ms_stage.get > 0.0
    check ms_stage.get < Inf
    TALLY_SUITE.stop


  test "later start keeps cost of stage on page, and takes it again in compiled program":
    # Press of person can start tally, where that read took 4 ms and more of page.
    # Compiled, stage cost 4 to 6 times more once 63 threads had counted (review, 2026-12-31).
    var kept: seq[float]
    for (is_counting, should_trace, is_timed) in [
      (false, false, false), (true, false, false), (true, true, false), (false, false, true),
      (true, false, true),
    ]:
      if is_timed and not IS_PROCESSOR_TIMED: continue
      var figures: seq[float]
      for _ in 0..STARTS_AGAIN:
        TALLY_SUITE.start(is_counting = is_counting, should_trace = should_trace,
          should_time_processor = is_timed)
        figures.add TALLY_SUITE.instrument.ms_stage.get
        TALLY_SUITE.stop
      check (figures.min == figures.max) == defined(js)
      check figures[0] notin kept  # Each kind takes cost of its own.
      kept.add figures[0]
    when defined(js):
      TALLY_SUITE.start(is_counting = false)
      check TALLY_SUITE.instrument.ms_stage == some(kept[0])
      TALLY_SUITE.stop


  test "stage holds time that passed inside it, and no more than reading around it":
    TALLY_SUITE.start
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.Outer):
      runUntilMoved()
      TALLY_SUITE.stage(Stage.Inner): runUntilMoved()
    TALLY_SUITE.frame
    let
      reading = TALLY_SUITE.reading(Unit.Frame).get
      outer = reading.rows[Stage.Outer]
      inner = reading.rows[Stage.Inner]
    check inner.own[Measure.Time].get > 0.0
    check outer.own[Measure.Time].get > 0.0
    check outer.whole[Measure.Time].get >= inner.whole[Measure.Time].get
    check reading.whole[Measure.Time].get >= outer.whole[Measure.Time].get
    check reading.rest(Measure.Time).get > -1e-6  # sum of floats, so 0 may fall one bit below
    TALLY_SUITE.stop


  test "time of processor holds work of each thread, and no wait":
    when IS_PROCESSOR_TIMED:
      TALLY_SUITE.start(is_counting = false, should_time_processor = true)
      TALLY_SUITE.frame
      let ms_opened = nowProcessor()
      TALLY_SUITE.stage(Stage.Outer):
        var threads: array[2, Thread[void]]
        for thread in threads.mitems: createThread(thread, work)
        joinThreads(threads)
      let ms_worked = nowProcessor() - ms_opened
      TALLY_SUITE.stage(Stage.Inner): discard execShellCmd(COMMAND_WORKED)
      TALLY_SUITE.frame
      let reading = TALLY_SUITE.reading(Unit.Frame).get
      check reading.rows[Stage.Outer].own[Measure.TimeProcessor].get >= 2_000.0 * SECONDS_WORKED
      check reading.rows[Stage.Outer].own[Measure.TimeProcessor].get <= ms_worked
      # Other program works through that stage, and this one waits for it.
      #   Its work takes nearly all of that time, so half tells whether anybody added it here.
      check reading.rows[Stage.Inner].own[Measure.TimeProcessor].get <
        0.5 * reading.rows[Stage.Inner].own[Measure.Time].get
      TALLY_SUITE.stop
    else: skip()  # Page has no clock of processor.


  test "coarse step that first start missed is found by later one":
    # Reviewer found on 2027-01-01 that search at first start alone lost such step for good.
    when defined(js):
      holdClock(READS_COARSE)  # Stands after each test above, since those need clock that runs.
      var
        coarse: Tally[Stage]
        steps: seq[Option[float]]
      for _ in 1..3:
        coarse.start(is_counting = false)
        steps.add coarse.instrument.ms_step
        coarse.stop
      check steps == @[none(float), some(16.0), some(16.0)]
    else: skip()  # No program moves or stops monotonic clock of system.


  test "clock that stands still is searched for its step at four starts of tally at most":
    # Press of page that clears its figures starts tally again, and made 200,000 reads (#2254).
    when defined(js):
      holdClock(READS_NEVER)
      var
        stopped: Tally[Stage]
        searches: seq[bool]
      for number in 1..2 * STARTS_SEARCHING:
        stopped.start(is_counting = number mod 2 == 0)
        check stopped.instrument.ms_step.isNone and stopped.instrument.ms_stage.isNone
        stopped.stop
        searches.add takeReads() > READS_MOST
      check searches[0..<STARTS_SEARCHING].allIt(it)
      check not searches[STARTS_SEARCHING..^1].anyIt(it)
    else: skip()  # No program moves or stops monotonic clock of system.
