## Hold one probe, and neighbours beside which gcc splits routine that they share.
##   It was cut down from program that reviewer generated on 2026-12-25, whose shape gcc needs.
##   `-d:is_crowded` adds neighbours, and `test_guards.nim` counts it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../../src/tallier/probes


var
  SUM = 0
  FIELD: array[64, float]
  BOUND {.volatile.} = 7


proc stepLone(bound, start: int, by: float): int {.noinline.} =
  ## Step through field once.
  for index in 0..<bound: FIELD[(index * 2 + start) and 63] += by * 9.0


proc stepOver(bound, start: int, by: float): int {.inline.} =
  ## Step through routine above.
  result += stepLone(bound, 1, by)


proc stepCounted(bound, start: int, by: float): int {.inline.} =
  ## Count, then step through field.
  for index in 0..<bound: result += (index + start) mod 9
  for index in 0..<bound: FIELD[(index * 8 + start) and 63] += by * 4.0


proc stepTwice(bound, start: int, by: float): int =
  ## Step through field twice; gcc puts its first test inline, and splits off its loops.
  for index in 0..<bound: FIELD[(index * 4 + start) and 63] += by * 8.0
  for index in 0..<bound: FIELD[(index * 2 + start) and 63] += by * 8.0


proc runProbe() {.apart.} = SUM += stepTwice(BOUND, 3, 0.5)
  ## Run routine that neighbour shares.


when defined(is_crowded):
  proc runFirst() {.apart.} = SUM += stepOver(BOUND, 4, 2.0)
    ## Run beside probe.
  proc runSecond() {.apart.} =
    ## Run routine of probe with other operands.
    SUM += stepCounted(BOUND, 4, 0.5)
    SUM += stepTwice(5, 4, FIELD[3])


proc main() =
  ## Run each, over field of zeros.
  when defined(is_crowded):
    runFirst()
    FIELD = default(array[64, float])
    runSecond()
    FIELD = default(array[64, float])
  runProbe()


when isMainModule: main()
