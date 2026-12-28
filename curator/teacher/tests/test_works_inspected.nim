discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=32 -d:works.points=100"
"""
## Hold that inspection names each planted fault that no count of tallier's import names.
##   Import counts while program runs, and sees neither call, nor inline write, nor block that
##       allocator of Nim gives.
##     Inspection runs built program once more under valgrind, or script in Node, and sees each.
##   Program is `programs/frame.nim`, built once for each form at sizes of this stub.
##     Cost: inspection of one form takes about 7 s, so works are as small as their checks allow.
##   Counts are exact, so check reads difference from lean form, and never time (IX.12).
##   Needs Linux with valgrind, `objdump`, `setpriv` and Node (`tools/build.nim`, `SYSTEM`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strformat, strutils, unittest]

import tallier/[inspections, routines, scripts]

import ../src/[teacher, works]


type Reading {.pure.} = enum  ## Define what inspection counts, beyond counts of import.
  Blocks  ## Count calls into allocator of Nim.
  Calls  ## Count calls of routines.
  BytesWritten  ## Count bytes that routines wrote themselves.

const  #  Locate program, and give its sizes.
  PATH_FRAME = currentSourcePath().parentDir / "programs" / "frame.nim"
  TEXTS_FRAME = 100  ## Count texts that program searches, fewest that `initTexts` makes.
  FLAGS_FRAME = &"-d:release -d:teacher.modulus={MODULUS} -d:works.side={SIDE} " &
    &"-d:works.points={POINTS_LIVE} -d:works.texts={TEXTS_FRAME}"
    ## Give program sizes of this stub, so items below are those that it draws.
  LUT_ITEMS_BY_WORK: array[Work, int] = [
    Work.Attractor: POINTS_LIVE,
    Work.Julia: CELLS div 2,  # Half of sheet, since other half mirrors it.
    Work.Lace: 2 * ROUND_FIRST + 1,  # Rows, since `Form.Built` takes one block for each.
    Work.Texts: TEXTS_FRAME,
  ]
    ## Hold least count of items in one frame, each of which pays for fault.


func isFrom(routine: Routine, work: Work): bool =
  ## Tell whether routine stands in module of work.
  routine.module.extractFilename == ($work).toLowerAscii


proc inspected(form: Form): Inspection =
  ## Inspect program that draws each work once in form.
  result = inspect(PATH_FRAME, flags = &"{FLAGS_FRAME} -d:works.form={form}")
  doAssert result.code_exit == 0, &"Program should end well; got `{result.code_exit}`."


func count(inspection: Inspection; work: Work, reading: Reading): int =
  ## Count what routines of work did.
  ##   Block that one of them takes through other counts for both, so blocks show rise alone.
  for part in inspection.routines:
    if not part.routine.isFrom(work): continue
    result += (
      case reading
      of Reading.Blocks: part.share.calls_allocator
      of Reading.Calls: part.share.calls
      of Reading.BytesWritten: part.share.own.bytes_written
    )


let LEAN = inspected(Form.Lean)  ## Hold counts of lean form, which each test compares with.



suite "Inspection":
  test "each work pays for fault at each of its items":
    for (form, reading) in {
      Form.Built: Reading.Blocks,
      Form.Called: Reading.Calls,
      Form.Filled: Reading.BytesWritten,
    }:
      let other = inspected(form)
      for work in Work:
        let (before, after) = (LEAN.count(work, reading), other.count(work, reading))
        checkpoint &"Fault `{form}` of `{work}` reads `{reading}` of `{after}` for `{before}`."
        check after - before >= LUT_ITEMS_BY_WORK[work]


  test "gcc removes copied value of Julia set, so fault calls and writes nothing more in C":
    let other = inspected(Form.Copied)
    for reading in Reading:
      check other.count(Work.Julia, reading) == LEAN.count(Work.Julia, reading)
    check other.count(Work.Attractor, Reading.BytesWritten) >
      LEAN.count(Work.Attractor, Reading.BytesWritten)  # Fault stands in build.


  test "script makes call for light step at each item of picture":

    proc countCalls(form: Form, work: WorkDrawn): int =
      ## Count calls of routines of work, in script that draws each picture once.
      let inspection = inspectScript(PATH_FRAME, flags = &"{FLAGS_FRAME} -d:works.form={form}")
      doAssert inspection.code_exit == 0, &"Script should end well; got `{inspection.output}`."
      for part in inspection.routines:
        if part.routine.isFrom(work): result += part.calls

    for work in WorkDrawn.low..WorkDrawn.high:
      check countCalls(Form.Called, work) - countCalls(Form.Lean, work) >= LUT_ITEMS_BY_WORK[work]
