## Copy in one named way, and print copies, bytes and allocations that tallier counted.
##   `test_valgrind.nim` runs it under DHAT of valgrind, which counts same work by other means.
##   Works are those of trial that pga_benchmark made on #1698, and copy checked for its room.
##   Prints once counters stop, so line itself stands outside of its own counts.
##     Second argument `silent` drops line, since DHAT would count each digit that it copies.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/os

import ../../src/tallier/[counters, measures]


type  #  Define what copy moves.
  Multi = object  ## Define object of 128 bytes.
    coefficients: array[16, float]

  Grid = array[262_144, int32]  ## Define grid of 1,048,576 bytes.


var  #  Hold work, global so compiler cannot leave it out.
  POOL, SHOWN: array[1000, Multi]
  GRIDS: array[2, Grid]
  TEXTS_FROM, TEXTS_INTO: seq[string]
  BYTES_LATE {.volatile.} = 16  ## Hold size known only at runtime.


proc copyLoop() {.noinline.} =
  ## Copy each object in one loop, which compiler may join into one call.
  for index in 0..<POOL.len: SHOWN[index] = POOL[index]


proc copyGrid() {.noinline.} = GRIDS[1] = GRIDS[0]
  ## Copy one grid whole.


proc copyTexts() {.noinline.} = TEXTS_INTO = TEXTS_FROM
  ## Copy list of short texts.


proc copyLate() {.noinline.} =
  ## Copy at size known only at runtime, into room that compiler knows.
  for index in 0..<900: copyMem(addr SHOWN[index], addr POOL[index], BYTES_LATE)


proc main(): int =
  ## Run work that first argument names.
  for index in 0..<2000: TEXTS_FROM.add "text number " & $index
  let work = paramStr(1)
  var before, after: Amounts
  discard startCounters()
  quietly: readCounts(before)
  case work
  of "loop": copyLoop()
  of "grid": copyGrid()
  of "texts": copyTexts()
  of "late": copyLate()
  else: discard
  quietly: readCounts(after)
  stopCounters()
  if paramCount() < 2:
    var line = "counted"
    for measure in [Measure.Copies, Measure.BytesCopied, Measure.Allocations]:
      line.add " " & $int(after[measure] - before[measure])
    stdout.writeLine line
  if SHOWN[3].coefficients[2] + float(GRIDS[1][5]) + float(TEXTS_INTO.len) < 0.0: return 1
  0


when isMainModule:
  quit main()
