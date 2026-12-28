## Hold that program of band still becomes C++ for its board (`boards/band.nim.cfg`).
##   Tools of Arduino then build that, and no runner has them, nor board.
##     So this holds Nim side alone, and record says when board side was last built.

{.experimental: "strictFuncs".}

import std/[os, osproc, unittest]


const PATH_CACHE = "nimcache" / "band"  ## Keep what compiler makes away from other builds.


suite "Internal: Band":
  test "program of band becomes C++ for its board":
    let (written, code) = execCmdEx(
      "nim cpp --hints:off --nimcache:" & PATH_CACHE & " boards/band.nim")
    checkpoint written
    check code == 0
    check fileExists(PATH_CACHE / "@mband.nim.cpp")
