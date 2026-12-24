## Give suites work whose counts are known, on both targets.
##   Size of each copy stands in volatile variable, so no compiler writes copy inline (C), and
##       each value goes through list, so Nim copies it (JS).

{.experimental: "strictFuncs".}

import ../../src/tallier/[counters, measures]


const BYTES_COPIED_ONCE* = 1_600.0  ## Count bytes that one call of `copyOnce` copies.


when defined(js):
  var LIST_FROM, LIST_INTO: seq[float]
    ## Hold values that copy reads and writes; global, so Nim cannot leave copy out.
  for index in 0..<200: LIST_FROM.add float(index)

  proc copyOnce*() =
    ## Copy 200 numbers as one value.
    LIST_FROM[0] += 1.0
    LIST_INTO = LIST_FROM
else:
  var
    BLOCK_FROM, BLOCK_INTO: array[4096, byte]  ## Hold bytes that copy reads and writes.
    SIZE {.volatile.} = 1_600  ## Hold size that compiler cannot see.

  proc copyOnce*() {.noinline.} = copyMem(addr BLOCK_INTO, addr BLOCK_FROM, SIZE)
    ## Copy bytes in one call, whose size is known only at runtime.


  proc fillOnce*() {.noinline.} = zeroMem(addr BLOCK_INTO, SIZE)
    ## Fill bytes in one call, whose size is known only at runtime.


template taken*(body: untyped): Amounts =
  ## Get what body took.
  var before, after: Amounts
  quietly: readCounts(before)
  body
  quietly:
    readCounts(after)
    for measure in Measure: after[measure] -= before[measure]
  after
