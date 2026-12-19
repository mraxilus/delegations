## Record, score and map each claim of delegates of this repository; library umbrella.
##   `claims_log.nim` writes each claim of reflection to log of its project (`claims.proto`).
##   `claims_scores.nim` scores claims as Metaculus does, and `claims_map.nim` maps each form.
##   `claims_prior.nim` rolls rows that can change no more into prior at head of log.
##   `sums_exact.nim` adds floats exactly, so tallies of prior and scores take no order.
##   Modules read parse of blocks of `curator/audit/src/hooks.nim`, by relative import.
##     `curator/audit` and `koch.nim` reach this umbrella by relative import too.
##     So audit and knower import each other, until step 2 of #1522 moves that parse here.
##   Cost: koch compiles this package, so its pin is `curator/audit` pin.
##   Cost: change to audit runs suites of knower, and change to knower those of audit.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./knower/[claims_log, claims_map, claims_prior, claims_scores]

export claims_log, claims_map, claims_prior, claims_scores
