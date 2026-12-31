## Copy so often as argument says, in program that imports tallier and never starts it, or not.
##   `test_valgrind.nim` builds it both ways, and counts what each copy then costs machine.
##   Program could start tally, so compiler cannot take routes of its wrappers for constants.
##   Each round takes each wrapper once: plain form where room is unknown, and checked one where
##       compiler knows it, then `malloc`, `calloc` and `realloc`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils]


var
  INTO, FROM: array[4096, byte]  ## Hold bytes that copy moves; global, so copy stays.
  BYTES {.volatile.} = 48  ## Hold size that compiler cannot see.


when defined(is_imported):
  import ../../src/tallier

  type Stage {.pure.} = enum Whole
    ## Define one stage, since tally asks for enum.

  var TALLY_STOPPED: Tally[Stage]  ## Hold tally that nobody starts.

  proc startAsked() =
    ## Start tally where second argument asks for it, which no test does.
    if paramCount() > 1: TALLY_STOPPED.start
else:
  proc startAsked() = discard
    ## Start nothing, since nothing is imported.


{.pragma: apart, codegenDecl: "__attribute__((noinline, noipa)) $1 $2$3".}

proc movePlain(into, source: pointer) {.apart.} =
  ## Copy, move and fill where compiler sees no object, so none of its room.
  copyMem(into, source, BYTES)
  moveMem(into, source, BYTES)
  zeroMem(into, BYTES)


proc moveChecked() {.apart.} =
  ## Copy, move and fill where compiler sees object, so gcc of Ubuntu has its room checked.
  copyMem(addr INTO, addr FROM, BYTES)
  moveMem(addr INTO, addr FROM, BYTES)
  zeroMem(addr INTO, BYTES)


proc main() =
  ## Take each wrapper once in each round.
  startAsked()
  for _ in 1..parseInt(paramStr(1)):
    movePlain(addr INTO, addr FROM)
    moveChecked()
    dealloc(alloc0(BYTES))
    dealloc(realloc(alloc(BYTES), 2 * BYTES))


when isMainModule:
  main()
