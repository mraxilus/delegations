discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=32 -d:works.points=100"
"""
## Hold that inspection of tallier names each planted fault that its import misses.
##   Import counts while program runs.
##     It sees no call, no write that C makes inline, and no block that allocator of Nim gives.
##     Inspection runs built program once more under valgrind, or script in Node, and sees each.
##   Program is `programs/frame.nim`, built once for each set of faults at sizes of this stub.
##     Cost: inspection of one set takes about 7 s, so works are as small as their checks allow.
##   Each check expects count that fault takes over all its items, so fault at few items fails it.
##     Counts are exact, and no check reads time (IX.12).
##   Needs Linux with packages that `SYSTEM` of `tools/build.nim` lists.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, os, sequtils, strformat, strutils, unittest]

import tallier/[inspections, routines, scripts]

import ../src/[teacher, works]


const  #  Locate program, and give its sizes.
  PATH_FRAME = currentSourcePath().parentDir / "programs" / "frame.nim"
  QUERY_FRAME = "rose"  ## Hold query of program (`programs/frame.nim`).
  TEXTS_FRAME = TEXTS_CHOSEN  ## Count texts that program searches, fewest that `initTexts` makes.
  FLAGS_FRAME = &"-d:release -d:teacher.modulus={MODULUS} -d:works.side={SIDE} " &
      &"-d:works.points={POINTS_LIVE} -d:works.texts={TEXTS_FRAME}"
    ## Give program sizes of this stub, so items below are those that it draws.
  SECONDS_FRAME = 1 / 60  ## Give time of its frame.
  ROWS_LACE = 2 * ROUND_FIRST + 1  ## Count rows and columns that lace reaches in its first frame.

  LUT_LOOP_BY_WORK: array[Work, string] = [
    Work.Attractor: "compute", Work.Julia: "compute", Work.Lace: "colour", Work.Texts: "search"
  ]
    ## Name routine of each work that runs its faults, whose whole cost holds what it calls.

  LUT_BLOCKS_BY_WORK: array[Work, int] = [
    Work.Attractor: POINTS_LIVE,
    Work.Julia: CELLS div 2,  # Upper half of sheet, which gives lower one too.
    Work.Lace: ROWS_LACE,
    Work.Texts: TEXTS_FRAME,
  ]
    ## Hold count of blocks that `Fault.Built` takes, one for each item, or for each row of lace.

  LUT_ZEROS_BY_WORK: array[Work, int] = [
    Work.Attractor: POINTS_LIVE * 16 * sizeof(float),
    Work.Julia: (CELLS div 2) * 16 * sizeof(float),
    Work.Lace: ROWS_LACE^2 * sizeof(uint32),
    Work.Texts: TEXTS_FRAME * 64,
  ]
    ## Hold count of bytes that `Fault.Filled` sets to zero, before it writes them again.

  LUT_CALLED_BY_WORK: array[Work, seq[string]] = [
    Work.Attractor: @["moveCalled"],
    Work.Julia: @["realNext", "imaginaryNext"],
    Work.Lace: @["colourCalled"],
    Work.Texts: @["folded"],
  ]
    ## Name light steps of each work, which stay calls under `Fault.Called` alone.

  LUT_DERIVED_BY_WORK: array[Work, seq[string]] = [
    Work.Attractor: @["fill", "toDrift"],
    Work.Julia: @["initComplex", "fill"],
    Work.Lace: @["pixelAgain"],
    Work.Texts: @["toLetters"],
  ]
    ## Name routines that `FAULTS_DERIVED` run for each item of work.

  FAULTS_DERIVED = {Fault.Copied, Fault.Filled, Fault.Repeated}
    ## Hold faults that work counts from its bounds, or that no import sees.
    ##   So calls of their routines alone say that their code runs.


proc flagged(faults: Faults): string =
  ## Give flags that build program with those faults.
  &"{FLAGS_FRAME} -d:works.faults=" & faults.mapIt($it).join("+")


proc inspected(faults: Faults): Inspection =
  ## Inspect program that draws each work once with those faults.
  result = inspect(PATH_FRAME, flags = faults.flagged)
  doAssert result.code_exit == 0, &"Program should end well; got `{result.code_exit}`."


proc inspectedScript(faults: Faults): InspectionScript =
  ## Inspect same program as script, which draws each picture once with those faults.
  result = inspectScript(PATH_FRAME, flags = faults.flagged)
  doAssert result.code_exit == 0, &"Script should end well; got `{result.output}`."


func module(work: Work): string = toLowerAscii($work)
  ## Name module that holds work.


proc loop(inspection: Inspection, work: Work): Inspected =
  ## Give routine of work that runs its faults.
  for part in inspection.routines:
    if part.routine.module.extractFilename != work.module: continue
    if part.routine.name == LUT_LOOP_BY_WORK[work]: return part
  doAssert false, &"Inspection should hold routine; got none for `{LUT_LOOP_BY_WORK[work]}`."


func countCalls(inspection: Inspection; module, name: string): int =
  ## Count calls of routine of that name in that module, 0 where none ran.
  for part in inspection.routines:
    if part.routine.module.extractFilename != module: continue
    if part.routine.name == name: result += part.share.calls


func countCalls(inspection: InspectionScript, name: string): int =
  ## Count such calls in script.
  for part in inspection.routines:
    if part.routine.name == name: result += part.calls


proc countTurns(): int =
  ## Count turns of map that Julia set takes in frame of program, as its own steps say.
  var
    studio {.global.}: Studio  # Its size would cross stack.
    turns = 0

  template counted(stage: Stage, steps_stage: untyped) =
    ## Keep steps of turns alone.
    let steps = steps_stage
    if stage == Stage.Compute: turns = steps

  studio.reset
  studio.prepare
  studio.drawStaged(Work.Julia, SECONDS_FRAME, [], {}, false, counted)
  turns


proc countLetters(): int =
  ## Count letters that search compares: each start in text takes letters up to first other one.
  let texts = initTexts(TEXTS_FRAME)
  for place in 0..<texts.bound:
    block search:
      let text = texts.text(place).toLowerAscii
      for start in 0 .. text.len - QUERY_FRAME.len:
        for at, letter in QUERY_FRAME:
          inc result
          if text[start+at] != letter: break
          if at == QUERY_FRAME.high: break search


proc countSteps(work: Work): int =
  ## Count light steps that each of its routines takes in one frame of work.
  case work
  of Work.Attractor: POINTS_LIVE
  of Work.Julia: countTurns()
  of Work.Lace: ROWS_LACE^2
  of Work.Texts: countLetters()

func countItems(work: Work): int =
  ## Count items that faults of work walk over in one frame.
  if work == Work.Lace: ROWS_LACE^2 else: LUT_BLOCKS_BY_WORK[work]

let LEAN = inspected({})  ## Hold counts of lean frame, which each test compares with.



suite "Inspection":
  test "each new block shows as two calls into allocator of Nim, which gives it and takes it back":
    let built = inspected({Fault.Built})
    for work in Work:
      let (before, after) = (LEAN.loop(work).share, built.loop(work).share)
      checkpoint &"Loop of `{work}` calls allocator `{after.calls_allocator}` times."
      check after.calls_allocator - before.calls_allocator == 2 * LUT_BLOCKS_BY_WORK[work]


  test "zeros that nobody reads show as bytes written":
    let filled = inspected({Fault.Filled})
    for work in Work:
      let (before, after) = (LEAN.loop(work).share.whole, filled.loop(work).share.whole)
      checkpoint &"Loop of `{work}` writes `{after.bytes_written}` bytes."
      check after.bytes_written - before.bytes_written >= LUT_ZEROS_BY_WORK[work]


  test "light step that stays call shows by its name, with call for each step":
    let called = inspected({Fault.Called})
    for work in Work:
      let steps = countSteps(work)
      check steps > 0
      for name in LUT_CALLED_BY_WORK[work]:
        checkpoint &"Routine `{name}` of `{work}` should run `{steps}` times."
        check called.countCalls(work.module, name) == steps
        check LEAN.countCalls(work.module, name) == 0


  test "same step shows by its name in script":
    let (lean, called) = (inspectedScript({}), inspectedScript({Fault.Called}))
    for work in WorkDrawn.low..WorkDrawn.high:
      for name in LUT_CALLED_BY_WORK[work]:
        checkpoint &"Routine `{name}` of `{work}` should run `{countSteps(work)}` times."
        check called.countCalls(name) == countSteps(work)
        check lean.countCalls(name) == 0


  test "fault runs its routine for each item, where no other count proves it":
    # gcc hands start of cell of Julia set over in registers, so no copy is left to count.
    let derived = inspected(FAULTS_DERIVED)
    for work in Work:
      for name in LUT_DERIVED_BY_WORK[work]:
        let runs = derived.countCalls(work.module, name) - LEAN.countCalls(work.module, name)
        checkpoint &"Routine `{name}` of `{work}` ran `{runs}` times more than in lean frame."
        check runs >= countItems(work)


  test "search of palette runs for each cell that each picture colours":
    # Second fault takes lace out of loop that it shares with others, so both loops run.
    let
      searched = inspected({Fault.Searched, Fault.Repeated})
      cells = 2 * CELLS + ROWS_LACE^2  # Attractor and Julia set colour whole sheet.
      runs = searched.countCalls("pictures", "placeSearched")
    checkpoint &"Search ran `{runs}` times for `{cells}` cells."
    check runs == cells
    check LEAN.countCalls("pictures", "placeSearched") == 0


  test "stack of every fault runs each of these routines more often than its fault alone":
    let whole = inspected(FAULTS_WORK)
    for work in Work:
      for name in LUT_CALLED_BY_WORK[work] & LUT_DERIVED_BY_WORK[work]:
        let runs = whole.countCalls(work.module, name) - LEAN.countCalls(work.module, name)
        checkpoint &"Routine `{name}` of `{work}` ran `{runs}` times more than in lean frame."
        check runs > countItems(work)
