discard """
action: run
targets: "js"
matrix: "-d:nimUnittestAbortOnError:on -d:visualiser.history_capacity=4 -d:visualiser.suites=shapes"
"""
## Run suites of what both front ends draw as browser build compiles them, on JS backend.
##   Meshes, ink and ramps build large sequences, which none of other parts does.
##   See `test_4d_browser.nim`, which says why both backends run, and at what capacities.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

include "suites.nim"
