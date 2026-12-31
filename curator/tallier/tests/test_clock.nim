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
when not defined(js): import std/[os, times]

import ../src/tallier
import ../src/tallier/clocks


type Stage {.pure.} = enum Outer, Inner
  ## Define stages of suite.


const  #  Bound work of suite, and say where processor has clock.
  IS_PROCESSOR_TIMED = defined(linux) and not defined(js)
    ## Say it apart from module of clocks, which suite holds to it.
  STEPS = 20  ## Count steps of clock that each stage waits for.
  SECONDS_WORKED = 0.02  ## Give time of processor that each thread of suite works for.
  CHOICES = [  ## Hold what start can take, each choice with stage of its own cost.
    (is_counting: true, is_traced: false, is_timed: false),
    (is_counting: false, is_traced: false, is_timed: false),
    (is_counting: true, is_traced: true, is_timed: false),
    (is_counting: true, is_traced: false, is_timed: true),
    (is_counting: false, is_traced: false, is_timed: true),
  ]
  COMMAND_WORKED = "i=0; while [ $i -lt 200000 ]; do i=$((i+1)); done"
    ## Hold command of shell that works by itself, for far longer than it takes to start.


var TALLY_SUITE: Tally[Stage]  ## Hold tally of suite; global, as importer holds its own.


proc runUntilMoved() =
  ## Run until clock moved so many times.
  var last = nowMilliseconds()
  for _ in 0..<STEPS:
    while nowMilliseconds() == last: discard
    last = nowMilliseconds()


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


  test "start keeps what one stage costs for each choice, since press of person can start tally":
    var kept: seq[float]
    for round in 1..2:
      var index = 0
      for choice in CHOICES:
        if choice.is_timed and not IS_PROCESSOR_TIMED: continue  # Target has no such clock.
        TALLY_SUITE.start(
          is_counting = choice.is_counting, should_trace = choice.is_traced,
          should_time_processor = choice.is_timed
        )
        let ms_stage = TALLY_SUITE.instrument.ms_stage.get
        TALLY_SUITE.stop
        if round == 1:
          check ms_stage notin kept
          kept.add ms_stage
        check ms_stage == kept[index]
        inc index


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
