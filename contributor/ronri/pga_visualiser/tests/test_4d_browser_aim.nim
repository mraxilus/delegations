discard """
action: run
targets: "js"
matrix: "-d:nimUnittestAbortOnError:on -d:visualiser.history_capacity=4 -d:visualiser.suites=aim"
"""
## Run suite of camera's aim as browser build compiles it, on JS backend.
##   Alone, since it takes as long there as any other part of suites.
##   See `test_4d_browser.nim`, which says why both backends run, and at what capacities.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

include "suites.nim"
