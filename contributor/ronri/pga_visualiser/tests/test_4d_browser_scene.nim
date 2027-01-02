discard """
action: run
targets: "js"
matrix: "-d:nimUnittestAbortOnError:on -d:visualiser.history_capacity=4 -d:visualiser.suites=scene"
"""
## Run suites of scene, its history and its files as browser build compiles them, on JS backend.
##   Each walks pool of objects to its capacity, which none of other parts does.
##   See `test_4d_browser.nim`, which says why both backends run, and at what capacities.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

include "suites.nim"
