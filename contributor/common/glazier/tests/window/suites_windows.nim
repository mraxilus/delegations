## Run suites of window in one program, for machine that has Windows itself (`tools/window.nim`).
##   Job there takes folder with one program, and starts its runs side by side.
##     Suites share one pointer and one keyboard, so they stand in one run and go one after other.
##   Each suite runs as it is imported.
##   Not covered: screen of other scale, since that of job has scale 1. Wine covers those.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

{.warning[UnusedImport]: off.}  # Each import below is run of its suite.

import ./[
  suite_controls, suite_dialogs, suite_fields, suite_handed, suite_lists, suite_numbers,
  suite_panes, suite_textures, suite_window
]
