## Measure six operations in batches, each batch in routine of its own, as README tells library to.
##   `-d:is_together` holds all batches in one routine, whose later loops gcc then judges cold.
##     Shape is that of pga_benchmark (#1788): list, checks, and outer loop that repeats batch.
##   `test_inspections.nim` reads machine code of loops, where division shows it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/macros
import ../../src/tallier
import ../../src/tallier/probes


type
  Operation {.pure.} = enum First, Second, Third, Fourth, Fifth, Sixth
    ## Define operations of library.
  Many = array[16, float]


const BATCHES = 3  ## Count batches of each operation.


var
  TALLY_LIBRARY: Tally[Operation]
  POOL: array[1024, Many]
  SUM: Many


proc scaleAdd[O: static Operation](a, b: Many): Many {.apart, noinit.} =
  ## Give sum that each operation scales its own way.
  for index in 0..<16: result[index] = a[index] * float(ord(O) + 1) + b[index]


template timeInto(operation: static Operation) =
  ## Measure operation in batches whose loop chooses operands, so cold loop shows by its division.
  for _ in 1..BATCHES:
    var place = 0
    TALLY_LIBRARY.batch(operation, 100):
      SUM = scaleAdd[operation](POOL[place], POOL[(place * 7 + 3) mod 1024])
      place = (place + 1) mod 1024


macro timeEach(): untyped =
  ## Measure each operation in turn.
  result = newStmtList()
  for operation in Operation: result.add newCall(bindSym"timeInto", newLit(operation))


proc timeAlone[O: static Operation]() {.apart.} = timeInto(O)
  ## Measure one operation in routine of its own.


proc timeTogether() {.apart.} =
  ## Measure each operation twice in one routine.
  ##   Compiler judges loop cold from eighth batch on, by checks that Nim writes before it.
  timeEach()
  timeEach()


proc main() =
  ## Measure each operation, in one way or in other.
  TALLY_LIBRARY.start(is_counting = false)
  when defined(is_together): timeTogether()
  else:
    timeAlone[Operation.First]()
    timeAlone[Operation.Second]()
    timeAlone[Operation.Third]()
    timeAlone[Operation.Fourth]()
    timeAlone[Operation.Fifth]()
    timeAlone[Operation.Sixth]()
  TALLY_LIBRARY.stop()


when isMainModule: main()
