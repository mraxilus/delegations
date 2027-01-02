## Read, record, score and map each claim of delegates of this repository; library umbrella.
##   `blocks.nim` reads blocks of subagents and each claim, and reports what `stop` holds of them.
##   `usages.nim` counts tokens, cost and time of subagent from its transcript, and blocks are held
##       to it.
##   `claims_log.nim` writes each claim of reflection to log of its project (`claims.proto`).
##   `claims_scores.nim` scores claims as Metaculus does, and `claims_map.nim` maps each form.
##   `claims_measures.nim` measures how well delegates forecast, and `claims_page.nim` gathers what
##       page of knower shows of it.
##   `claims_prior.nim` rolls rows that can change no more into prior at head of log.
##   `sums_exact.nim` adds floats exactly, so tallies of prior and scores take no order.
##   `writes.nim` writes each file of log whole or not at all; umbrella exports neither.
##   Modules read transcript through `curator/overseer/src/transcripts.nim`, by relative import.
##     They read other modules of overseer so too, as `checks.nim` and `tree.nim`.
##     `curator/overseer` and `koch.nim` reach this umbrella by relative import, so overseer and
##         knower import each other.
##     No module of `src/` imports `hooks.nim`, so parse of blocks keeps one direction (#1522).
##   Cost: koch compiles this package, so its pin is `curator/overseer` pin.
##   Cost: change to overseer runs suites of knower, and change to knower those of overseer.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./knower/[
  blocks, claims_log, claims_map, claims_measures, claims_page, claims_prior, claims_scores, usages
]

export blocks, claims_log, claims_map, claims_measures, claims_page, claims_prior, claims_scores
export usages
