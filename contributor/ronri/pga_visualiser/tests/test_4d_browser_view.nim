discard """
action: run
targets: "js"
matrix: "-d:nimUnittestAbortOnError:on -d:visualiser.history_capacity=4 -d:visualiser.suites=view"
"""
## Run suites of camera and of outlines as browser build compiles them, on JS backend.
##   Both walk view through many frames, which takes longest there after suite of aim.
##   See `test_4d_browser.nim`, which says why both backends run, and at what capacities.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

include "suites.nim"
