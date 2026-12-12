## Render finding of any tool in one of two forms (STYLE.md §3); library umbrella.
##   Knoller, `curator/audit` and `koch.nim` print each finding through this package.
##     They reach this umbrella by relative import, as audit reaches knoller.
##   Every import stays inside `src/` (`tests/suites/test_imports.nim`).
##     So package requires compiler alone.
##     So renderer never depends on knoller, which depends on it.
##   Cost: koch compiles this package, so its pin is `curator/audit` pin.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./crier/report

export report
