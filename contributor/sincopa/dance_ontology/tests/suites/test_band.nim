## Hold that program of band still becomes C++ for each of its boards (`boards/band.nim.cfg`).
##   Tools of Arduino then build that, and no runner has them, nor board.
##     So this holds Nim side alone, and record says when board side was last built.

{.experimental: "strictFuncs".}

import std/[os, osproc, strutils, unittest]


const PATH_CACHE = "nimcache" / "band"  ## Keep what compiler makes away from other builds.


suite "Internal: Band":
  test "program of band becomes C++ for each board, with chip of that board alone":
    for (board, chip, other) in [("Nano", "nano", "xiao"), ("Xiao", "xiao", "nano")]:
      let
        path = PATH_CACHE / chip
        (written, code) = execCmdEx(
          "nim cpp --hints:off -d:band.board=" & board & " --nimcache:" & path & " boards/band.nim")
      checkpoint written
      check code == 0
      check fileExists(path / "@mband.nim.cpp") and fileExists(path / "@m" & chip & ".nim.cpp")
      check not fileExists(path / "@m" & other & ".nim.cpp")


  test "no light of small board stands for pin that feeds its motion chip":
    # Files of its maker give blue light number of that pin, so program names pins of processor.
    let program = readFile("boards" / "xiao.nim")
    check "LEDB" notin program and "LEDR" notin program and "LEDG" notin program
    for pin in ["P0_26", "P0_30", "P0_6"]: check program.count("\"" & pin & "\"") == 1
