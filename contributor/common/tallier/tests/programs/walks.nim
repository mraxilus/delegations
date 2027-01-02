## Walk numbers, in module named as program likes, as `walks.nim` of glazier is.
##   `qualified.nim` calls it by name of this module.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../../src/tallier/probes


var SUM {.volatile.} = 0


proc countUp*(count: int) {.apart.} =
  ## Add numbers up to count.
  for number in 1..count: SUM += number
