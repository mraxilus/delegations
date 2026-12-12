## Locate rig's recording, for verb that writes it and for each reader of it.
##
##   Own module, so reader that must not compile engine reads same path as verb that writes it.
##     `design/rig` records it, and importing that compiles engine.
##       `design/rig_page` would pay for engine on each `pages` run.
##       `tests/test_said` runs on JS, which compiles no C.
##     Cost: one module for one constant.
##   Path is read where this file was compiled.
##     So binary that reads it runs on machine that built it.
##     Every verb of `tools/build.nim` does so.

{.experimental: "strictFuncs".}

import std/os


const PATH_RIG* = currentSourcePath().parentDir / "rig.json"
  ## Name file where recording is kept, with its stamp.
