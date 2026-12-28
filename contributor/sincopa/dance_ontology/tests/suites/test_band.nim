## Hold that program of band still becomes C++ for each of its boards (`boards/band.nim.cfg`).
##   Tools of Arduino then build that, and no runner has them, nor board.
##     So this holds Nim side alone, and record says when board side was last built.

{.experimental: "strictFuncs".}

import std/[os, osproc, strutils, unittest]

import ../../capture/bands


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


  test "each light stands for its own pin, and none for pin that feeds motion chip":
    # Files of maker of small board give its blue light number of that pin.
    #   So program names pins of processor, as `variant.cpp` of each board lists them.
    for (board, lights) in [
      ("nano", ["P0_24", "P0_16", "P0_6"]), ("xiao", ["P0_26", "P0_30", "P0_6"]),
    ]:
      let program = readFile("boards" / board & ".nim")
      for i, name in ["LIGHT_RED", "LIGHT_GREEN", "LIGHT_BLUE"]:
        checkpoint board & ", " & name
        check name & "* {.importcpp: \"" & lights[i] & "\", nodecl.}: Pin" in program
      for name in ["LEDR", "LEDG", "LEDB"]: check name notin program
    check "PIN_POWER {.importcpp: \"P1_8\", nodecl.}: Pin" in readFile("boards" / "xiao.nim")


  test "loop goes after radio, before band calls out and before chip is asked":
    # With equal rank, radio of first real board stayed silent once chip was asked each millisecond.
    let
      program = readFile("boards" / "band.nim")
      start = program.find("proc setup()")
      steps = ["beginRadio()", "  stepBack()", "  callOut()", "THREAD_CHIP.start"]
    check "importcpp: \"osThreadSetPriority(osThreadGetId(), osPriorityBelowNormal)\"" in program
    var last = start
    for step in steps:
      let at = program.find(step, last)
      checkpoint step
      require at > last
      last = at


  test "band waits for its phone as long as somebody told it, and new one does not":
    for told in [0'u16, 1, 15, 480, uint16.high]:
      check minutesAwake(is_proven = false, told) == MINUTES_NEW
    check minutesAwake(is_proven = true, 0) == 120
    for told in [1'u16, 15, 480, uint16.high]:
      check minutesAwake(is_proven = true, told) == int(told)
      # Milliseconds of wait stay inside what board counts with.
      check float(told) * 60_000.0 < float(uint32.high)
