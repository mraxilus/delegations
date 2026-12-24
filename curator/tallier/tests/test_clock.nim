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

import ../src/tallier
import ../src/tallier/clocks


type Stage {.pure.} = enum Outer, Inner
  ## Define stages of suite.


const STEPS = 20  ## Count steps of clock that each stage waits for.


var TALLY: Tally[Stage]  ## Hold tally of suite; global, as importer holds its own.


proc runUntilMoved() =
  ## Run until clock moved so many times.
  var last = nowMilliseconds()
  for _ in 0..<STEPS:
    while nowMilliseconds() == last: discard
    last = nowMilliseconds()


suite "Internal: Clocks":
  test "start reads step of clock, and what one stage costs":
    TALLY.start
    let (ms_step, ms_stage) = (TALLY.instrument.ms_step, TALLY.instrument.ms_stage)
    check ms_step.isSome and ms_step.get > 0.0
    check ms_stage.isSome and ms_stage.get > 0.0
    check ms_stage.get < Inf
    TALLY.stop


  test "stage holds time that passed inside it, and no more than reading around it":
    TALLY.start
    TALLY.frame
    TALLY.stage(Stage.Outer):
      runUntilMoved()
      TALLY.stage(Stage.Inner): runUntilMoved()
    TALLY.frame
    let
      reading = TALLY.reading(Unit.Frame).get
      outer = reading.rows[Stage.Outer]
      inner = reading.rows[Stage.Inner]
    check inner.own[Measure.Time].get > 0.0
    check outer.own[Measure.Time].get > 0.0
    check outer.whole[Measure.Time].get >= inner.whole[Measure.Time].get
    check reading.whole[Measure.Time].get >= outer.whole[Measure.Time].get
    check reading.rest(Measure.Time).get > -1e-6  # sum of floats, so 0 may fall one bit below
    TALLY.stop
