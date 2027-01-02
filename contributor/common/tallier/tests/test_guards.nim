discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Test guard: what it tells of two baselines, and what it tells of program that changed.
##   Baseline of real program is written, compiled and read again by program that imports it.
##   No baseline is committed here, so suite passes with any version of gcc.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[marshal, os, osproc, sequtils, strutils, unittest]

import ../src/tallier/[allocators, guards, inspections]


const
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir
  PATH_PROGRAM = FOLDER_PROJECT / "tests" / "programs" / "guarded.nim"
  PATH_GROWN = FOLDER_PROJECT / "tests" / "programs" / "grown.nim"
  PATH_LIMITED = FOLDER_PROJECT / "tests" / "programs" / "limited.nim"
  PATH_LINKED = FOLDER_PROJECT / "tests" / "programs" / "linked.nim"
  PATH_QUALIFIED = FOLDER_PROJECT / "tests" / "programs" / "qualified.nim"
  PATH_SPLIT = FOLDER_PROJECT / "tests" / "programs" / "split.nim"
  PATH_WALKED = FOLDER_PROJECT / "tests" / "programs" / "walked.nim"
  PATH_COMMAND = FOLDER_PROJECT / "tools" / "guard.nim"
  LENGTH_NAME = 210  ## Bound names of routines that baseline holds here: longer than two lines.
  BUILD_BEFORE = Baseline(
    nim: "2.4.4",
    compiler: "GCC 13.3.0",
    flags: "-d:release",
    tracer: "valgrind-3.22.0",
    costs: @[
      Cost(name: "∧ of algebra", counts: [2, 100, 60, 40, 40, 200, 300, 5, 3, 2_000, 3_000]),
      Cost(name: "∧ of algebra#2", counts: [1, 50, 50, 50, 50, 60, 70, 0, 0, 0, 0]),
    ],
  )
    ## Hold baseline that each small comparison starts from.


proc run(command: string): string =
  ## Run command, and give what it printed; suite stops where it failed.
  let (output, code) = execCmdEx(command)
  doAssert code == 0, "Command must pass; got `" & command & "` with:\n" & output
  output


let FOLDER = getTempDir() / "tallier_guard_" & $getCurrentProcessId()
  ## Locate folder of suite, which each test shares and end of file removes.
createDir(FOLDER)


proc readBack(text: string): Baseline =
  ## Compile module that holds baseline, and read what program that imports it got.
  writeFile(FOLDER / "costs_read.nim", text)
  writeFile(FOLDER / "reader.nim", "import std/marshal\nimport ./costs_read\n" &
    "stdout.write $$COSTS\n")
  to[Baseline](run("nim c -r --hints:off --warnings:off --path:" &
    quoteShell(FOLDER_PROJECT / "src") & " --nimcache:" & quoteShell(FOLDER / "cache") & " " &
    quoteShell(FOLDER / "reader.nim")))


let BEFORE = takeBaseline(PATH_PROGRAM)  ## Hold counts of program as it stands.


proc find(baseline: Baseline, name: string): Cost =
  ## Get cost of routine of that name; suite stops where there is none.
  for cost in baseline.costs:
    if cost.name == name: return cost
  doAssert false, "Baseline must hold routine; got none for `" & name & "`."


suite "Internal: Guards":
  test "each count but bytes of library is told as it rises by one, and none as it falls":
    check compare(BUILD_BEFORE, BUILD_BEFORE) == Verdict()
    for count in Count.Calls..Count.CallsLibrary:
      for (change, is_dearer) in [(1, true), (-1, false)]:
        var after = BUILD_BEFORE
        after.costs[0].counts[count] += change
        let
          before = BUILD_BEFORE.costs[0].counts[count]
          moved = Change(
            name: "∧ of algebra", count: count, before: before, after: before + change)
          verdict = compare(BUILD_BEFORE, after)
        check verdict.dearer == (if is_dearer: @[moved] else: @[])
        check verdict.cheaper == (if is_dearer: @[] else: @[moved])
        check verdict.findings.len == ord(is_dearer)
        if is_dearer: check verdict.findings[0] == "`∧ of algebra` got dearer in " & $count &
          "; got `" & $(before + 1) & "` for `" & $before & "`."


  test "routine that ran once in both is told by its whole count alone, and by no call apart":
    var after = BUILD_BEFORE
    for count in Count.Instructions..Count.InstructionsMost: after.costs[1].counts[count] += 5
    check compare(BUILD_BEFORE, after).dearer.mapIt(it.count) == @[Count.Instructions]
    # Second call that costs what first one did is more work, and no dearer call.
    after = BUILD_BEFORE
    after.costs[1].counts[Count.Calls] = 2
    after.costs[1].counts[Count.Instructions] = 100
    check compare(BUILD_BEFORE, after).dearer.mapIt(it.count) == @[Count.Calls, Count.Instructions]


  test "bytes of library are told past band for each call alone, both ways":
    for count in [Count.BytesReadLibrary, Count.BytesWrittenLibrary]:
      let band = 3 * BAND_LIBRARY  # Routine calls library three times.
      for (change, dearer, cheaper) in [(band, 0, 0), (band + 1, 1, 0), (-band, 0, 0),
          (-band - 1, 0, 1)]:
        var after = BUILD_BEFORE
        after.costs[0].counts[count] += change
        let verdict = compare(BUILD_BEFORE, after)
        check (verdict.dearer.len, verdict.cheaper.len) == (dearer, cheaper)
      var after = BUILD_BEFORE
      after.costs[0].counts[count] += 1
      check compare(BUILD_BEFORE, after, band_library = 0).dearer.len == 1
      after = BUILD_BEFORE
      after.costs[1].counts[count] += 1  # called no library before, nor now
      check compare(BUILD_BEFORE, after).dearer.len == 1


  test "routine that is gone, and routine that is new, are told by name":
    var after = BUILD_BEFORE
    after.costs[1].name = "∨ of algebra"
    let verdict = compare(BUILD_BEFORE, after)
    check verdict.absent == @["∧ of algebra#2"] and verdict.unknown == @["∨ of algebra"]
    check verdict.findings.len == 2 and verdict.dearer.len == 0


  test "count that nobody took is told apart from count of nothing":
    var after = BUILD_BEFORE
    after.costs[1].uncounted = {Count.CallsLibrary}
    let verdict = compare(BUILD_BEFORE, after)
    check verdict == Verdict(recounted: @["∧ of algebra#2"])
    check verdict.findings ==
      @["`∧ of algebra#2` takes other counts than its baseline, so write that again."]
    # Count that both took is told still, and one that either lacks is not.
    after.costs[1].counts[Count.Calls] += 1
    after.costs[1].counts[Count.CallsLibrary] += 1
    for (old, new) in [(BUILD_BEFORE, after), (after, BUILD_BEFORE)]:
      let (dearer, cheaper) = (compare(old, new).dearer, compare(old, new).cheaper)
      check (dearer & cheaper).mapIt(it.count) == @[Count.Calls]
    check compare(after, after) == Verdict()


  test "baseline of other build is told as such, and nothing is compared":
    for part in ["nim", "compiler", "flags", "tracer"]:
      var after = BUILD_BEFORE
      after.costs[0].counts[Count.Instructions] += 1_000
      for name, value in after.fieldPairs:
        when value is string:
          if name == part: value.add " of today"
      let verdict = compare(BUILD_BEFORE, after)
      check verdict.builds.len == 1 and verdict.builds[0].part == part
      check verdict.dearer.len == 0 and verdict.findings.len == 1
      check "of today" in verdict.findings[0]


  test "baseline of any text is written as module of lines that fit":
    # Tracer is that of page, whose text would fit but for name of its field before it (#2220).
    var baseline = BUILD_BEFORE
    baseline.compiler = "GCC \"13\" \\ of \t tab,\nand \"" & "∧".repeat(200) & "\"" &
      "\x80".repeat(200)  # It is no UTF-8, so these bytes make no sign (found by reviewer).
    baseline.flags = "-d:release " & "--passC:-fsome-long-flag=1 ".repeat(12) & "-d:last"
    baseline.tracer = "HeadlessChrome/153.0.8010.12 1280x800 --disable-smooth-scrolling " &
      "--font-render-hinting=none"
    baseline.costs.add Cost(name: "`==` of a/b", counts: [1, 1_234_567, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    for count in Count: baseline.costs[0].counts[count] = 1_234_567_890
    baseline.costs[1].uncounted = {Count.BytesRead, Count.CallsLibrary}
    baseline.costs[2].uncounted = {Count.low..Count.high}
    for length in 0..LENGTH_NAME:  # Name of one word, then name with word at its end.
      for name in ["x".repeat(length), "x".repeat(length) & " of module"]:
        baseline.costs.add Cost(name: name)
    let text = baseline.toModule("folder/some.nim")
    for line in text.splitLines: check line.len <= 100
    check "Instructions: 1_234_567" in text and "`some.nim`" in text
    check text.readBack == baseline


  test "command writes baseline whole or fails, and guard of same program then finds nothing":
    let
      command = FOLDER / "guard"
      path = FOLDER / "costs.nim"
    discard run("nim c --hints:off --nimcache:" & quoteShell(FOLDER / "cache_command") & " -o:" &
      quoteShell(command) & " " & quoteShell(PATH_COMMAND))
    writeFile(path, "Baseline that stood here before is gone.")
    discard run(quoteShellCommand(
      [command, "--flags:-d:is_crowded", PATH_PROGRAM, path]))
    let baseline = readFile(path).readBack
    check baseline.flags == FLAGS_GUARD & " -d:is_crowded" and baseline.costs.len == 12
    let verdict = guard(PATH_PROGRAM, baseline)
    check verdict == Verdict()
    for arguments in [@[command], @[command, PATH_PROGRAM], @[command, path, path]]:
      let (output, code) = execCmdEx(quoteShellCommand(arguments))
      check code == 2 and output.startsWith("Usage:")
    # Tell of baseline that full disk lost, which `writeFile` of Nim does not.
    let (output, code) = execCmdEx(quoteShellCommand([command, PATH_PROGRAM, "/dev/full"]))
    check code == 1 and "for `/dev/full`" in output and "Wrote" notin output


  test "guard tells routine that got dearer, and what got cheaper, over program that runs":
    var before = BEFORE
    for cost in before.costs.mitems:
      if cost.name == "countUp of guarded": dec cost.counts[Count.Instructions]
      if cost.name == "growList of guarded": inc cost.counts[Count.CallsAllocator]
      if cost.name == "readNumber of guarded": dec cost.counts[Count.BytesReadLibrary]
    let verdict = guard(PATH_PROGRAM, before)
    check verdict.findings.len == 1
    check verdict.findings[0].startsWith("`countUp of guarded` got dearer in Instructions; got `")
    check verdict.cheaper.len == 1 and verdict.cheaper[0].count == Count.CallsAllocator
    check guard(PATH_PROGRAM, before, band_library = 0).dearer.len == 2


  test "each marked routine stands in baseline by order of source, and count splits whole":
    var names: seq[string]
    for cost in BEFORE.costs: names.add cost.name
    check names == @["count_down of C", "answerKey of guarded", "copyList of guarded",
      "copyList of guarded#2",
      "countUp of guarded", "growList of guarded", "mixTwo of guarded", "readNumber of guarded",
      "squareUnread of guarded", "walkFar of guarded"]
    check BEFORE.find("copyList of guarded#2").counts[Count.Calls] == 2
    check BEFORE.find("growList of guarded").counts[Count.CallsAllocator] >= 3
    let
      copying = BEFORE.find("copyList of guarded").counts
      reading = BEFORE.find("readNumber of guarded").counts
    check copying[Count.BytesRead] >= 8_000 and copying[Count.CallsLibrary] == 0
    check reading[Count.BytesReadLibrary] >= 4 and reading[Count.CallsLibrary] == 1
    for inspected in PATH_PROGRAM.inspectApart(FLAGS_GUARD).routines:
      if not inspected.is_apart: continue
      let (whole, shared, allocator) =
        (inspected.share.whole, inspected.share.shared, inspected.share.allocator)
      checkpoint inspected.symbol
      check inspected.share.instructions_each.len == inspected.share.calls
      check inspected.share.instructions_each.foldl(a + b, 0) ==
        whole.instructions - shared.instructions - allocator.instructions
      check BEFORE.costs.anyIt(
        it.counts[Count.Calls] == inspected.share.calls and
        it.counts[Count.Instructions] + shared.instructions + allocator.instructions ==
          whole.instructions and
        it.counts[Count.BytesRead] + shared.bytes_read + allocator.bytes_read ==
          whole.bytes_read and
        it.counts[Count.BytesWritten] + shared.bytes_written + allocator.bytes_written ==
          whole.bytes_written)


  test "walk of memory counts in program itself, and hangs on no place and on no processor":
    # C library reads short text otherwise right before end of page (#2218).
    #   It also picks routines by processor, and setting of it hides what that can do.
    let walked = takeBaseline(PATH_WALKED)
    check walked.costs.len == 11
    for cost in walked.costs: check cost.counts[Count.CallsLibrary] == 0
    for place in [100, 4_090]:
      check takeBaseline(PATH_WALKED, FLAGS_GUARD & " -d:walked.place=" & $place).costs ==
        walked.costs
    putEnv("GLIBC_TUNABLES", "glibc.cpu.hwcaps=-AVX2,-AVX2_Usable,-EVEX,-MOVBE,-SSE4_2")
    defer: delEnv("GLIBC_TUNABLES")
    check takeBaseline(PATH_WALKED) == walked


  test "program keeps each name of its modules, though Guard imports one of its own":
    check takeBaseline(PATH_QUALIFIED).costs.mapIt(it.name) == @["countUp of walks"]


  test "library that program links walks memory of program by same routines":
    let library = FOLDER / "liblinked.so"
    discard run("nim c --app:lib -d:danger --hints:off --nimcache:" &
      quoteShell(FOLDER / "cache_linked") & " -o:" & quoteShell(library) & " " &
      quoteShell(PATH_LINKED))
    let linked = takeBaseline(PATH_LINKED, FLAGS_GUARD & " -d:linked.library=" & library).costs[0]
    check linked.counts[Count.CallsLibrary] == 1
    check linked.counts[Count.BytesRead] >= 4_096 and linked.counts[Count.BytesWritten] >= 4_096
    check linked.counts[Count.BytesReadLibrary] < 100


  test "one call that walks long run costs less than loop of program that it can replace":
    # Build without checks, so loop is as short as gcc writes it; flag keeps it from calling walk.
    let walked = takeBaseline(
      PATH_WALKED, FLAGS_GUARD & " -d:danger --passC:-fno-tree-loop-distribute-patterns")
    for name in ["compare", "copy", "fill", "find"]:
      checkpoint name
      check walked.find(name & "Block of walked").counts[Count.Instructions] <
        walked.find(name & "Each of walked").counts[Count.Instructions]


  test "one slow call of ten raises dearest call, and leaves first and middle one as they were":
    let steady = BEFORE.find("answerKey of guarded").counts
    check steady[Count.Calls] == 11
    check steady[Count.InstructionsFirst] > steady[Count.InstructionsMiddle]
    check steady[Count.InstructionsMiddle] == steady[Count.InstructionsMost]
    check steady[Count.InstructionsMiddle] > 0
    check steady[Count.Instructions] ==
      steady[Count.InstructionsFirst] + 10 * steady[Count.InstructionsMiddle]
    var unsteady = takeBaseline(PATH_PROGRAM, FLAGS_GUARD & " -d:is_unsteady")
    unsteady.flags = BEFORE.flags
    let verdict = compare(BEFORE, unsteady)
    check verdict.dearer.allIt(it.name == "answerKey of guarded") and verdict.cheaper.len == 0
    check verdict.dearer.mapIt(it.count) == @[Count.Instructions, Count.InstructionsMost,
      Count.BytesRead, Count.BytesWritten]


  test "middle call is lower one of two that stand in middle, wherever each call stood":
    let walked = BEFORE.find("walkFar of guarded").counts  # 3 steps, then 9, 5, 11 and 7.
    check walked[Count.InstructionsFirst] < walked[Count.InstructionsMiddle]
    check walked[Count.InstructionsMiddle] - walked[Count.InstructionsFirst] ==
      walked[Count.InstructionsMost] - walked[Count.InstructionsMiddle]


  test "routine that ran once has its one call for first, middle and dearest one":
    let once = BEFORE.find("countUp of guarded").counts
    check once[Count.Calls] == 1 and once[Count.Instructions] > 0
    for count in Count.InstructionsFirst..Count.InstructionsMost:
      check once[count] == once[Count.Instructions]


  test "routines of one name stand by order of source, also past tenth":
    let many = takeBaseline(PATH_PROGRAM, FLAGS_GUARD & " -d:is_many")
    var steps: seq[int]
    for cost in many.costs:
      if cost.name.startsWith("stepBy of guarded"): steps.add cost.counts[Count.BytesWritten]
    check steps.len == 12
    for index in 1..<steps.len: check steps[index] > steps[index-1]  # One step more each.


  test "neighbour that calls same routine, or takes memory first, moves nobody":
    # Found by reviewer on 2026-12-25: list that grows took 3,159 instructions, or 1,477 beside one.
    var crowded = takeBaseline(PATH_PROGRAM, FLAGS_GUARD & " -d:is_crowded")
    crowded.flags = BEFORE.flags
    let verdict = compare(BEFORE, crowded)
    check verdict.dearer.len == 0 and verdict.cheaper.len == 0
    check verdict.unknown == @["growOther of guarded", "mixSame of guarded"]
    let dearer = takeBaseline(PATH_PROGRAM, FLAGS_GUARD & " -d:is_dearer")
    var names: seq[string]
    for cost in BEFORE.costs:
      if dearer.find(cost.name).counts != cost.counts: names.add cost.name
    check names == @["countUp of guarded"]


  test "allocator stands apart, whatever lists program has, and nothing else goes with it":
    # Compiler put it inline beside lists of three other kinds, where it had no name (#2266).
    #   Objects by reference lost each of their calls into it so, also with no neighbour.
    #   Linker put weak routine inline with `-d:lto`, since it sees whole program.
    let grown = takeBaseline(PATH_GROWN)
    check takeBaseline(PATH_GROWN, FLAGS_GUARD & " -d:is_crowded").costs == grown.costs
    check takeBaseline(PATH_GROWN, FLAGS_GUARD & " -d:lto -d:is_crowded").costs ==
      takeBaseline(PATH_GROWN, FLAGS_GUARD & " -d:lto").costs
    check grown.find("chainNodes of grown").counts[Count.CallsAllocator] == 2 * 100
    # List of texts is routine of runtime too, and its name is that of one in allocator.
    let longer = takeBaseline(PATH_GROWN, FLAGS_GUARD & " -d:grown.count=10_000")
    for name in ["listTexts of grown", "listNumbers of grown"]:
      checkpoint name
      check longer.find(name).counts[Count.Instructions] >= 10_000
      check longer.find(name).counts[Count.CallsAllocator] == 1


  test "routine of allocator is told by its name, and header holds each that can be weak":
    for (symbol, is_allocator, is_weak) in [
      ("alignedRealloc_u0__system", true, true),
      ("collectCycles_u0__system", true, true),
      ("dealloc", true, true),  # Compiler calls it by its name alone.
      ("deallocOsPages_u0__system", true, false),  # Two collectors declare it inline.
      ("isOnStack_u0__system", true, true),  # Its pragma holds `noinline`.
      ("newSeq", true, true),  # List of older collector is block of allocator.
      ("newSeq_u9__system", false, false),  # List of texts is work of its caller.
      ("rawAlloc_u0__system", true, true),
      ("realloc_u0__system", true, true),
      ("resize_u3__system", false, false),
      ("unsureAsgnRef", true, false),
      ("alloc_u0__grown", false, false),
      ("main", false, false),
    ]:
      checkpoint symbol
      check symbol.isAllocator == is_allocator
      check symbol.isWeak == is_weak
      check "#pragma weak " & symbol & "\n" in HEADER_ALLOCATOR == is_weak


  test "each flag of guard keeps neighbour of one program from moving its probe":
    # Fault of each program shows with gcc 13.3.0 on 2026-12-28, so other gcc can ask for other one.
    const
      flag_keep = " --passC:-fkeep-inline-functions"
      flag_whole = " --passC:-fno-partial-inlining"
      flag_inline = " --passC:--param=large-unit-insns=1000000000"
      flag_copies = " --passC:-fno-ipa-cp-clone"
    check FLAGS_GUARD == FLAGS_DEFAULT & flag_keep & flag_whole & flag_inline & flag_copies
    for (path, flag_gone, names_moved) in [
      (PATH_PROGRAM, "", newSeq[string]()),
      (PATH_PROGRAM, flag_keep, @["mixTwo of guarded"]),
      (PATH_SPLIT, "", @[]),
      (PATH_SPLIT, flag_whole, @["runProbe of split"]),
      (PATH_LIMITED, "", @[]),
      (PATH_LIMITED, flag_inline, @["runInline of limited"]),
      (PATH_LIMITED, flag_copies, @["runFixed of limited"]),
    ]:
      checkpoint path.lastPathPart & " without `" & flag_gone & "`"
      let
        flags = FLAGS_GUARD.replace(flag_gone)
        beside = takeBaseline(path, flags & " -d:is_crowded")
      var names: seq[string]
      for cost in takeBaseline(path, flags).costs:
        if beside.find(cost.name) != cost: names.add cost.name
      check names == names_moved


  test "program that guard would hold less of than its reader thinks gives no baseline":
    # Found by reviewer on 2026-12-25: program with no mark gave guard that always passes.
    expect OSError: discard takeBaseline(PATH_PROGRAM, FLAGS_GUARD & " -d:is_failing")
    for (path, flags, told) in [
      (PATH_PROGRAM.parentDir / "trees.nim", "", "must mark"),
      (PATH_PROGRAM, " -d:is_idle", "got none for `neverRun of guarded`"),
      (PATH_PROGRAM, " -d:is_threaded", "one thread"),
      # Both builds spell names that header lacks, so gcc puts allocator inline there.
      (PATH_GROWN, " --debugger:native", "`alignedRealloc` in `prepareSeqAddUninit`"),
      (PATH_GROWN, " --backend:cpp", "`alignedRealloc` in `"),
    ]:
      checkpoint told
      try:
        discard takeBaseline(path, FLAGS_GUARD & flags)
        check false
      except ValueError as error: check told in error.msg


removeDir(FOLDER)
