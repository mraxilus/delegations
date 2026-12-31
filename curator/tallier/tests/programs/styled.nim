## Turn styles of box by marked routine, and once more between two counts, which nobody counts.
##   `suite_guards_page.nim` writes page that holds box and routine that turns it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../../src/tallier/probes


proc turnBox() {.importjs: "globalThis.turnBox(@)".}
  ## Turn class of box on or off.

proc turnCounted() {.apart.} = turnBox()
  ## Turn it inside count.


when isMainModule:
  for _ in 1..3:
    turnCounted()
    turnBox()
