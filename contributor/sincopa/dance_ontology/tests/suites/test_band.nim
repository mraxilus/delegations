## Hold that program of band still becomes C++ for each of its boards (`boards/band.nim.cfg`).
##   Tools of Arduino then build that, and no runner has them, nor board.
##     So this holds Nim side alone, and record says when board side was last built.

{.experimental: "strictFuncs".}

import std/[os, osproc, strutils, unittest]

import ../../boards/paces
import ../../capture/bands


const PATH_CACHE = "nimcache" / "band"  ## Keep what compiler makes away from other builds.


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
  if start < 0: return
  let last = program.find("\n\n\n", start + 1)
  program[start ..< (if last < 0: program.len else: last)]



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
    check program.body("setup()").isInOrder([
      "beginRadio()", "onLost noteLost", "callOut()", "THREAD_LOOP.rank BEFORE_RADIO",
      "THREAD_CHIP.start"])
    check program.isInOrder([
      "FIRST {.importcpp: \"osPriorityHigh\"",
      "BEFORE_RADIO {.importcpp: \"osPriorityAboveNormal\"",
      "BEHIND_RADIO {.importcpp: \"osPriorityBelowNormal\"", "initThread(FIRST, STACK)"])
    check program.body("watchLoop()").isInOrder([
      "pace(MS_PASS, millis())", "of Pace.Long:", "IS_BEHIND = true",
      "THREAD_LOOP.rank BEHIND_RADIO", "of Pace.Frozen:", "ENDED_BAND = FROZE", "startAnew()"])
    check program.body("fetchReadings()").isInOrder([
      "while true:", "FLAGS_CHIP.wait", "watchLoop()"])
    check program[program.find("\nproc loop()")..^1].isInOrder([
      "MS_PASS = max(millis(), 1)", "serve()", "MS_PASS = 0", "if IS_BEHIND:", "IS_BEHIND = false",
      "THREAD_LOOP.rank BEFORE_RADIO", "rest MS_REST"])
    check program.body("noteLost(").isInOrder(["PACKETS_HELD = 0"])
    check program.body("give(").isInOrder(["handing(", "of Handing.Give:",
      "PACKETS_BAND.write", "of Handing.Break:", "if IS_BROKEN: startStuck()",
      "IS_BROKEN = true", "unlink()"])
    check program.body("serve()").isInOrder([
      "if is_heard or isPlugged(): ms_heard = millis()", "FLAGS_CHIP.set SLEEPY",
      "if not isLinked():", "PACKETS_HELD = 0", "IS_BROKEN = false",
      "if is_heard and not is_heard_before:",
      "STORE_BAND.rewind REWIND", "is_heard_before = is_heard",
      "if PACKETS_HELD == 0 or PACKETS_HELD < HELD_BEFORE or not is_heard: MS_FREE = millis()",
      "if not is_heard: return", "give waiting", "HELD_BEFORE = PACKETS_HELD"])
    check program.count("PACKETS_BAND.write") == 1  # Library waits for ever where radio is full.


  test "loop is late past what pass usually takes, and frozen past what library ever waits":
    check MS_REST > 0  # Radio gets no time from loop that never rests.
    for began in [1'u32, 40, 5_000, 1'u32 shl 31, uint32.high - 7, uint32.high]:
      for (lasts, expected) in [
        (0'u32, Pace.Usual), (1'u32, Pace.Usual), (5'u32, Pace.Usual), (6'u32, Pace.Long),
        (187'u32, Pace.Long), (1_000'u32, Pace.Long), (10_000'u32, Pace.Long),
        (10_001'u32, Pace.Frozen), (3_600_000'u32, Pace.Frozen),
      ]:
        checkpoint "began " & $began & ", lasts " & $lasts
        check pace(began, began + lasts) == expected  # Clock turns within some of these.
    for now in [0'u32, 1, 50_000, uint32.high]: check pace(0, now) == Pace.Usual  # Loop rests.
    # Loop notes pass that began at nought as one, so it can stand just after moment that is read.
    for now in [0'u32, 1, 1'u32 shl 31, uint32.high]: check pace(now + 1, now) == Pace.Usual


  test "radio gets no more packets than it may hold, and link that brings none through is broken":
    for most in 1'u8..2:
      for held in 0'u8..8:
        for (ms_since, expected) in [
          (0'u32, Handing.Hold), (5_000'u32, Handing.Hold), (5_001'u32, Handing.Break),
        ]:
          check handing(held, most, ms_since) == (if held < most: Handing.Give else: expected)


  test "radio gets two packets at time only where it sends them whole and lost none of late":
    for ms_since in [0'u32, 5_000, 10_000]:
      for is_whole in [true, false]: check heldMost(is_whole, ms_since) == 1
    for ms_since in [10_001'u32, 3_600_000, uint32.high]:
      check heldMost(is_whole = true, ms_since) == 2 and heldMost(is_whole = false, ms_since) == 1


  test "band asks radio for packets in one piece before first link, and calls out while alone":
    # Radio cut each packet into ten pieces, and phone granted one piece for each meeting on some
    #   links. First real band then brought three packets each second of sixteen.
    let program = readFile("boards" / "band.nim")
    check program.body("setup()").isInOrder([
      "beginRadio()", "IS_WHOLE = askWhole()", "callOut()"])
    # Command, count and order of its bytes are those of Bluetooth: bytes first, then microseconds.
    check program.isInOrder([
      "DEFAULT_PIECE = 0x2024'u16", "BYTES_WHOLE = 251'u16", "MICROS_WHOLE = 2120'u16"])
    check program.body("askWhole()").isInOrder([
      "[BYTES_WHOLE, MICROS_WHOLE]", "command(DEFAULT_PIECE, uint8(sizeof(wish))", "== 0"])
    check program.body("serve()").isInOrder([
      "if not isLinked():", "if millis() - ms_called > MS_CALL:", "ms_called = millis()",
      "callOut()", "else: ms_called = millis()"])
    # Packet that goes again was lost, so radio holds one at time from then on.
    check program.body("serve()").isInOrder([
      "waiting = STORE_BAND.close(gaps)", "inc HEALTH.again", "MS_AGAIN = millis()"])


  test "chip that gives nothing for two seconds has stopped, whenever that is":
    for last in [0'u32, 7_000, uint32.high - 1_000]:
      for silence in [0'u32, 5, 2_000]: check not isDumb(last, last + silence)
      for silence in [2_001'u32, 60_000]: check isDumb(last, last + silence)


  test "band takes new program for two minutes after hand started it, and none after fault did":
    for awake in [0'u32, 119_999, 120_000]:
      check isOpen(awake, is_by_hand = true) and not isOpen(awake, is_by_hand = false)
    for awake in [120_001'u32, uint32.high]: check not isOpen(awake, is_by_hand = true)


  test "band closes gaps before it sends on, and starts chip anew that stopped":
    # Emulator drives all of that, outside this repository; here order of steps alone is held.
    let program = readFile("boards" / "band.nim")
    check program.body("serve()").isInOrder([
      "if MISSING_BAND.isWritten:", ".toGaps", "if is_heard and not is_heard_before:",
      "gaps.mask = 0", "waiting = STORE_BAND.close(gaps)", "else: waiting = STORE_BAND.take"])
    check program.body("fetchReadings()").isInOrder([
      "ms_read = millis()", "if isDumb(ms_read, millis()):", "discard beginChip()"])
    for name in ["PACKETS", "LIMB", "REST", "HEALTH", "MISSING", "UPDATE", "UPDATED"]:
      checkpoint name
      check program.body("setup()").count("SERVICE_BAND.add " & name & "_BAND\n") == 1


  test "band starts no program that it did not check, and is open once since it woke":
    let program = readFile("boards" / "band.nim")
    check program.count("startOther()") == 1 and program.count("IS_OPEN =") == 2
    check program.body("serve()").isInOrder([
      "IS_OPEN = IS_OPEN and isOpen(millis(), is_by_hand = ENDED == 0)",
      "if PROGRESS.standing == updates.Standing.Whole and millis() - MS_WHOLE > MS_LAST: " &
        "startOther()"])
    let taking = program[program.find("proc noteUpdate(") ..< program.find("proc NimMain()")]
    check taking.isInOrder([
      "of updates.Act.Begin:", "refusal = updates.Standing.Refused",
      "if head.isSome and stay():", "refusal = PROGRESS.begin(",
      "is_open = IS_OPEN and isPlaced())",
      "of updates.Act.Piece:", "if PROGRESS.take(",
      "not keep(", "PROGRESS.standing = updates.Standing.Broken", "of updates.Act.End:",
      "if PROGRESS.isWhole:", "isReady(PROGRESS.head.length, PROGRESS.head.checksum)",
      "if is_ready: updates.Standing.Whole else: updates.Standing.Broken", "tellUpdate("])
    let memory = readFile("boards" / "programs.nim")
    check memory.body("keep*(").isInOrder([
      "let start = STARTS[running().other]", "for page in pages(place, count):",
      "if MEMORY_BOARD.erase(start + page * BYTES_PAGE, BYTES_PAGE) != 0: return false",
      "MEMORY_BOARD.write(bytes, start + place, count) == 0"])
    check memory.body("isReady*(").isInOrder([
      "start = STARTS[running().other]", "isBootable(words[0], words[1], start, length) and",
      ".checksum == checksum"])
    # Sketch that was loaded without starter would write record into its own code.
    check memory.body("make(").isInOrder([
      "if writes.len == 0 or not isPlaced() or not reach(): return", "for write in writes:"])
    check memory.body("stay*(").isInOrder(["prove(running())", "isKept(running())"])


  test "band says that its program is good only once somebody listened, or replaces it":
    let program = readFile("boards" / "band.nim")
    check program.count("stay()") == 2
    check program.body("serve()").isInOrder([
      "if not is_heard: ms_listened = millis()",
      "elif not is_good and millis() - ms_listened > MS_PROOF:", "is_good = true",
      "discard stay()"])


  test "band waits for its phone as long as somebody told it, and new one does not":
    for told in [0'u16, 1, 15, 480, uint16.high]:
      check minutesAwake(is_proven = false, told) == MINUTES_NEW
    check minutesAwake(is_proven = true, 0) == 120
    for told in [1'u16, 15, 480, uint16.high]:
      check minutesAwake(is_proven = true, told) == int(told)
      # Milliseconds of wait stay inside what board counts with.
      check float(told) * 60_000.0 < float(uint32.high)
