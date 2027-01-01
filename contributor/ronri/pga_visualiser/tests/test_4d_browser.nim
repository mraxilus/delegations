discard """
action: run
targets: "js"
matrix: "-d:nimUnittestAbortOnError:on -d:visualiser.history_capacity=4 -d:visualiser.suites=rest"
"""
## Run shared suite as browser build compiles it, on JS backend.
##   Camera, its aim and markers run beside it, in `test_4d_browser_view` and
##   `test_4d_browser_aim`: three parts at once take third of time that one takes.
##
## Desktop entry point cannot stand in for it.
##   Rule stated once and reached through two mechanisms is held together only where both run.
##     Here those are `format.formatMagnitude` against C's `%.4g`.
##   Compiled to C alone, that comparison asks C runtime whether it agrees with itself.
## History capacity is `test_4d_small`'s, and objects and labels stay shipped.
##   History laws walk whole ring, which says nothing of backend and only runs longer at
##   default. Orrery's cases need shipped object capacity, and run here on page's own backend.
## Cases needing C entry point (`snprintf`, PNG and GIF export, arena) are skipped here.
##   Each guards itself with `when not defined(js)`.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

include "suites.nim"
