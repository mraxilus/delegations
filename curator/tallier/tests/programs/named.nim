## Copy in one routine that another one calls, and print who tallier says copied.
##   `test_targets.nim` builds it with flags that change names, or that take them away.
##   It also builds library of same file, whose path program takes to run copy there in its place.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[cmdline, dynlib, options]

import ../../src/tallier


type
  Stage {.pure.} = enum Whole
    ## Define one stage, since tally asks for enum.

  Texts = object  ## Define what keeps copied texts.
    texts: seq[string]


var
  TALLY_NAMED: Tally[Stage]  ## Hold tally of program.
  LIST: seq[string]  ## Hold texts, global so copy stays.
  SHELF: Texts
  STEPS {.volatile.} = 0  ## Count calls, so no routine ends with one.


proc `start=`(held: var Texts, texts: seq[string]) {.noinline.} =
  ## Copy each text, in setter whose name opens with word that spells sign `*`.
  held.texts = texts
  inc STEPS


proc `∧`(held: var Texts, texts: seq[string]) {.noinline.} =
  ## Copy through setter, in operator.
  held.start = texts
  inc STEPS


proc copyOuter() {.noinline.} =
  ## Copy through operator.
  SHELF ∧ LIST
  inc STEPS


proc printCallers() {.cdecl, dynlib, exportc: "printCallers".} =
  ## Copy ten texts, and print each caller on one line.
  for index in 0..<10: LIST.add "text number " & $index
  TALLY_NAMED.start(should_trace = true)
  copyOuter()
  TALLY_NAMED.stop
  let callers = TALLY_NAMED.callers(Measure.Copies)
  var line = "callers"
  if callers.isSome:
    for caller in callers.get:
      line.add " " & $caller.count
      for routine in caller.routines: line.add " " & routine.name
  stdout.writeLine line


proc main() =
  ## Print callers of program, or of library whose path was given.
  if paramCount() == 0:
    printCallers()
  else:
    let printed = cast[proc() {.cdecl.}](loadLib(paramStr(1)).symAddr("printCallers"))
    printed()


when isMainModule and appType != "lib":
  main()
