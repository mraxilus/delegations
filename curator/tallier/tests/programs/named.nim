## Copy in one routine that another one calls, and print who tallier says copied.
##   `test_targets.nim` builds it with flags that change names, or that take them away.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options

import ../../src/tallier


type Stage {.pure.} = enum Whole
  ## Define one stage, since tally asks for enum.


var
  TALLY_NAMED: Tally[Stage]  ## Hold tally of program.
  TEXTS_FROM, TEXTS_INTO: seq[string]  ## Hold texts, global so copy stays.
  STEPS {.volatile.} = 0  ## Count calls, so no routine ends with one.


proc copyInner() {.noinline.} =
  ## Copy each text.
  TEXTS_INTO = TEXTS_FROM
  inc STEPS


proc copyOuter() {.noinline.} =
  ## Copy through other routine.
  copyInner()
  inc STEPS


proc main() =
  ## Copy ten texts, and print each caller on line of its own.
  for index in 0..<10: TEXTS_FROM.add "text number " & $index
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


when isMainModule:
  main()
