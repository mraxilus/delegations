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


  test "loop goes before radio and rests after each pass, and gives way where pass lasts":
    # Thread of radio waits without rest. Behind it, loop of first real board stood still for up to
    #   187 ms, and band froze. Beside it, with equal rank, loop never let radio in.
    let program = readFile("boards" / "band.nim")
    func isInOrder(text: string; steps: openArray[string]): bool =
      ## Say whether text holds each step, one after other.
      var last = -1
      for step in steps:
        let at = text.find(step, last + 1)
        if at <= last: return false
        last = at
      true
    func body(program, name: string): string =
      ## Cut routine out of program.
      let start = program.find("\nproc " & name)
      if start < 0: "" else: program[start ..< max(start, program.find("\n\n\n", start + 1))]
    check program.body("setup()").isInOrder([
      "beginRadio()", "callOut()", "THREAD_LOOP.rank BEFORE_RADIO", "THREAD_CHIP.start"])
    check program.isInOrder(["BEFORE_RADIO {.importcpp: \"osPriorityAboveNormal\"",
      "BEHIND_RADIO {.importcpp: \"osPriorityBelowNormal\""])
    check program.body("watchLoop()").isInOrder([
      "lasts > MS_FROZEN", "startAnew()", "lasts > MS_USUAL", "THREAD_LOOP.rank BEHIND_RADIO"])
    check program.body("fetchReadings()").isInOrder([
      "while true:", "FLAGS_CHIP.wait", "watchLoop()"])
    check program[program.find("\nproc loop()")..^1].isInOrder([
      "MS_PASS = max(millis(), 1)", "serve()", "MS_PASS = 0", "THREAD_LOOP.rank BEFORE_RADIO",
      "rest MS_REST"])
    check program.body("give(").isInOrder(["PACKETS_HELD + 1 < PACKETS_MOST", "PACKETS_BAND.write"])
    check program.count("PACKETS_BAND.write") == 1  # Library waits for ever where radio is full.


  test "band waits for its phone as long as somebody told it, and new one does not":
    for told in [0'u16, 1, 15, 480, uint16.high]:
      check minutesAwake(is_proven = false, told) == MINUTES_NEW
    check minutesAwake(is_proven = true, 0) == 120
    for told in [1'u16, 15, 480, uint16.high]:
      check minutesAwake(is_proven = true, told) == int(told)
      # Milliseconds of wait stay inside what board counts with.
      check float(told) * 60_000.0 < float(uint32.high)
