## Render finding of any tool in one of two forms (STYLE.md §3); library umbrella.
##   Knoller, `curator/overseer` and `koch.nim` print each finding through this package.
##     They reach this umbrella by relative import, as overseer reaches knoller.
##   No import of `src/` reaches sibling project (`LUT_REACHES_BY_PROJECT` of `imports.nim` of
##       overseer).
##     Koch compiles it with no search path to any package.
##     So package requires compiler alone.
##     So renderer never depends on knoller, which depends on it.
##   Cost: koch compiles this package, so its pin is `curator/overseer` pin.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./crier/report

export report
