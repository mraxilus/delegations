## Locate rig's recording, for verb that writes it and for each reader of it.
##
##   Own module, so reader that must not compile engine reads same path as verb that writes it.
##     `design/rig` writes recording, and importing it compiles engine: `design/rig_page` would
##       pay for it on each `pages` run, and `tests/test_said` runs on JS, which compiles no C.
##     Cost: one module for one constant.
##   Path is read where this file was compiled, so binary that reads it runs on machine that built
##     it, as every verb of `tools/build.nim` does.

{.experimental: "strictFuncs".}

import std/os


const PATH_RIG* = currentSourcePath().parentDir / "rig.json"
  ## Name file where recording is kept, with its stamp.
