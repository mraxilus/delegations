discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:nodejs -d:tallier.is_clock_simulated=true $options $file"
matrix: "-d:release; --stackTrace:on"
"""
## Run suites of what page runs, compiled to JavaScript, since page runs them there (IX.5).
##   Same laws of tally and its readings hold on both targets, so both stubs import them (IX.7).
##   Node has no document, no frame and no paint, so `tools/drive/` holds those in browser.
##   Abort define is left out, so every failing test reports in one run.

{.warning[UnusedImport]: off.}  # suite runs for effect and exports nothing

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./suites/[
  test_callers, test_counters_page, test_example, test_measures, test_pages, test_readings,
  test_tallies
]
