## Run routine by name of module that holds it, where Guard imports module of walks itself.
##   `test_guards.nim` counts it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./walks


when isMainModule: walks.countUp(10)
