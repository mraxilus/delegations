## Log, score and map each claim of delegates of this repository; library umbrella.
##   `curator/audit` and `koch.nim` reach this umbrella by relative import, as they reach crier.
##   Cost: koch compiles this package, so its pin is `curator/audit` pin.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof
