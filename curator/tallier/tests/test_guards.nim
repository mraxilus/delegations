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

import std/[os, osproc, strutils, unittest]

import ../src/tallier/[guards, inspections]


const
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir
  PATH_PROGRAM = FOLDER_PROJECT / "tests" / "programs" / "guarded.nim"
  PATH_COMMAND = FOLDER_PROJECT / "tools" / "guard.nim"
  BUILD_BEFORE = Baseline(
    nim: "2.4.4",
    compiler: "GCC 13.3.0",
    flags: "-d:release",
    tracer: "valgrind-3.22.0",
    costs: @[
      Cost(name: "∧", counts: [2, 100, 200, 300, 1_000, 2_000, 3_000]),
      Cost(name: "∧#2", counts: [1, 50, 60, 70, 0, 0, 0]),
    ],
  )
    ## Hold baseline that each small comparison starts from.


proc run(command: string): string =
  ## Run command, and give what it printed; suite stops where it failed.
  let (output, code) = execCmdEx(command)
  doAssert code == 0, "Command must pass; got `" & command & "` with:\n" & output
  output


proc find(baseline: Baseline, name: string): Cost =
  ## Get cost of routine of that name; suite stops where there is none.
  for cost in baseline.costs:
    if cost.name == name: return cost
  doAssert false, "Baseline must hold routine; got none for `" & name & "`."


suite "Internal: Guards":
  test "each count of program itself is told as it rises by one, and none as it falls":
    check compare(BUILD_BEFORE, BUILD_BEFORE) == Verdict()
    for count in Count.Calls..Count.BytesWritten:
      for (change, is_dearer) in [(1, true), (-1, false)]:
        var after = BUILD_BEFORE
        after.costs[1].counts[count] += change
        let
          before = BUILD_BEFORE.costs[1].counts[count]
          moved = Change(name: "∧#2", count: count, before: before, after: before + change)
          verdict = compare(BUILD_BEFORE, after)
        check verdict.dearer == (if is_dearer: @[moved] else: @[])
        check verdict.cheaper == (if is_dearer: @[] else: @[moved])
        check verdict.findings.len == ord(is_dearer)
        if is_dearer: check verdict.findings[0] == "`∧#2` got dearer in " & $count & "; got `" &
          $(before + 1) & "` for `" & $before & "`."


  test "count of library is told past its band alone, both ways":
    for count in Count.InstructionsLibrary..Count.BytesWrittenLibrary:
      let band = BUILD_BEFORE.costs[0].counts[count] div 20
      for (change, dearer, cheaper) in [(band, 0, 0), (band + 1, 1, 0), (-band, 0, 0),
          (-band - 1, 0, 1)]:
        var after = BUILD_BEFORE
        after.costs[0].counts[count] += change
        let verdict = compare(BUILD_BEFORE, after)
        check (verdict.dearer.len, verdict.cheaper.len) == (dearer, cheaper)
      var after = BUILD_BEFORE
      after.costs[0].counts[count] += 1
      check compare(BUILD_BEFORE, after, band_library = 0.0).dearer.len == 1
      after = BUILD_BEFORE
      after.costs[1].counts[count] += 1  # called no library before
      check compare(BUILD_BEFORE, after).dearer.len == 1


  test "routine that is gone, and routine that is new, are told by name":
    var after = BUILD_BEFORE
    after.costs[1].name = "∨"
    let verdict = compare(BUILD_BEFORE, after)
    check verdict.absent == @["∧#2"] and verdict.unknown == @["∨"]
    check verdict.findings.len == 2 and verdict.dearer.len == 0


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


  test "command writes module that program imports, and guard finds nothing in same program":
    let folder = getTempDir() / "tallier_guard_" & $getCurrentProcessId()
    createDir(folder)
    defer: removeDir(folder)
    let command = folder / "guard"
    discard run("nim c --hints:off --nimcache:" & quoteShell(folder / "cache_command") & " -o:" &
      quoteShell(command) & " " & quoteShell(PATH_COMMAND))
    discard run(quoteShell(command) & " \"--flags:-d:release -d:is_crowded\" " &
      quoteShell(PATH_PROGRAM) & " " & quoteShell(folder / "costs.nim"))
    for line in lines(folder / "costs.nim"): check line.len <= 100
    writeFile(folder / "reader.nim", "import tallier/guards\nimport ./costs\n" &
      "let verdict = guard(" & PATH_PROGRAM.escape & ", COSTS)\n" &
      "echo COSTS.costs.len, \" \", verdict.findings, \" \", verdict.cheaper.len\n")
    let told = run("nim c -r --hints:off --path:" & quoteShell(FOLDER_PROJECT / "src") &
      " --nimcache:" & quoteShell(folder / "cache") & " " & quoteShell(folder / "reader.nim"))
    check told.strip.splitLines[^1] == "5 @[] 0"  # with flags of baseline
    let (output, code) = execCmdEx(quoteShell(command))
    check code == 2 and output.startsWith("Usage:")


  test "routine that does more is told, and neighbour that calls same large one moves nobody":
    let
      before = takeBaseline(PATH_PROGRAM)
      dearer = takeBaseline(PATH_PROGRAM, FLAGS_GUARD & " -d:is_dearer")
      crowded = takeBaseline(PATH_PROGRAM, FLAGS_GUARD & " -d:is_crowded")
    let copying = before.find("copyList").counts
    check copying[Count.BytesReadLibrary] >= 8_000
    for inspected in inspect(PATH_PROGRAM, ["copyList"], FLAGS_GUARD).routines:
      let whole = inspected.share.whole
      if whole.bytes_read < 8_000: continue  # Second routine of that name calls no library.
      for (count, count_library, sum) in [
        (Count.Instructions, Count.InstructionsLibrary, whole.instructions),
        (Count.BytesRead, Count.BytesReadLibrary, whole.bytes_read),
        (Count.BytesWritten, Count.BytesWrittenLibrary, whole.bytes_written),
      ]:
        check copying[count] > 0 and copying[count] + copying[count_library] == sum
    check before.find("copyList#2").counts[Count.BytesRead] >= 80
    var names: seq[string]
    for cost in before.costs:
      if dearer.find(cost.name).counts != cost.counts: names.add cost.name
    check names == @["countUp"]
    check dearer.find("countUp").counts[Count.Instructions] >
      before.find("countUp").counts[Count.Instructions]
    check crowded.find("mixTwo") == before.find("mixTwo")
    check compare(before, Baseline(costs: crowded.costs, nim: before.nim, flags: before.flags,
      compiler: before.compiler, tracer: before.tracer)).findings ==
      @["`mixSame` is new; baseline holds no count of it."]


  test "neighbour moves count where flags of guard are left out":
    # Holds that program above can show fault at all, with gcc 13.3.0 on 2026-12-25.
    let
      alone = takeBaseline(PATH_PROGRAM, FLAGS_DEFAULT).find("mixTwo")
      beside = takeBaseline(PATH_PROGRAM, FLAGS_DEFAULT & " -d:is_crowded").find("mixTwo")
    check alone.counts[Count.Instructions] != beside.counts[Count.Instructions]


  test "program that fails gives no baseline":
    expect OSError: discard takeBaseline(PATH_PROGRAM, FLAGS_GUARD & " -d:is_failing")
