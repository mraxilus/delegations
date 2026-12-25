discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Test inspection of real program: its counts against callgrind, and its lines against its counts.
##   Callgrind follows calls by its own means, so agreement on each routine holds reader of trace.
##     It takes `--skip-plt=no`, else it leaves out two instructions of each call to library.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, strutils, tables, unittest]

import ../src/tallier/[inspections, routines, traces]


const
  PATH_PROGRAM = currentSourcePath().parentDir / "programs" / "worked.nim"
  FLAGS_TRIED = [
    FLAGS_DEFAULT, "-d:danger", "", "-d:release -d:lto", "-d:release --debugger:native",
    "-d:release --backend:cpp",
  ]
    ## List builds that name lines and routines each its own way.
  STOPPED = ["main", "stop"]
    ## Name routines that are open as program ends, where callgrind drops last two instructions.


proc run(command: string): string =
  ## Run command, and give what it printed; suite stops where it failed.
  let (output, code) = execCmdEx(command)
  doAssert code == 0, "Command must pass; got `" & command & "` with:\n" & output
  output


proc countsByCallgrind(): Table[string, int] =
  ## Count instructions of each routine and of all that it calls, by name that compiler wrote.
  let folder = getTempDir() / "tallier_callgrind_" & $getCurrentProcessId()
  createDir(folder)
  defer: removeDir(folder)
  discard run("nim c --hints:off -d:release --nimcache:" & quoteShell(folder / "cache") & " -o:" &
    quoteShell(folder / "program") & " " & quoteShell(PATH_PROGRAM))
  discard run("LD_BIND_NOW=1 valgrind --tool=callgrind --skip-plt=no --callgrind-out-file=" &
    quoteShell(folder / "counts") & " " & quoteShell(folder / "program"))
  for line in run("callgrind_annotate --inclusive=yes --threshold=100 " &
      quoteShell(folder / "counts")).splitLines:
    let at = line.find("%)")
    if at < 0: continue
    let
      place = line[at+2..^1].strip.split(" [")[0]
      count = line.splitWhitespace[0].replace(",", "")
    if count.allCharsInSet(Digits): result[place[place.rfind(':')+1..^1]] = parseInt(count)


proc find(inspection: Inspection, name: string): Inspected =
  ## Get routine of that name; suite stops where there is none.
  for inspected in inspection.routines:
    if inspected.routine.name == name: return inspected
  doAssert false, "Inspection must hold routine; got none for `" & name & "`."


let INSPECTION = inspect(PATH_PROGRAM)  ## Hold one run of program, which each test reads.


suite "Internal: Inspections":
  test "each routine costs what callgrind counts":
    let counts = countsByCallgrind()
    check INSPECTION.routines.len >= 12
    for inspected in INSPECTION.routines:
      checkpoint inspected.symbol
      let beyond = inspected.share.whole.instructions - counts[inspected.symbol]
      if inspected.routine.name in STOPPED: check beyond in 0..2
      else: check beyond == 0


  test "lines of C, and instructions, add up to count of routine in each build":
    # Found by reviewer on 2026-12-25: calls of itself put inline counted twice, body lost its
    #   start, `#line` of Nim named other file, and two bodies of one name were joined.
    for flags in FLAGS_TRIED:
      let inspection =
        if flags == FLAGS_DEFAULT: INSPECTION else: inspect(PATH_PROGRAM, flags = flags)
      var count_doubled = 0
      for inspected in inspection.routines:
        checkpoint flags & ": " & inspected.symbol
        if inspected.symbol == "height_u0__trees": inc count_doubled
        var sum_c, sum_machine = 0
        for line in inspected.lines_c:
          if line.routine == inspected.lines_c[0].routine: sum_c += line.instructions
        for line in inspected.lines_machine: sum_machine += line.runs
        check sum_machine == inspected.share.own.instructions
        check sum_c == inspected.share.own.instructions
        check inspected.lines_c.len > 0 and inspected.lines_c[0].text.endsWith("{")
      check flags != FLAGS_DEFAULT or count_doubled == 2


  test "counts tell fill from copy, one float from two, and program from library":
    let add = INSPECTION.find("add")
    check add.share.own.bytes_written >= 2 * 128  # fill of result, then result
    check add.share.own.floats_many >= 32 and add.share.own.floats_one == 0
    var is_fill_found = false
    for line in add.lines_c:
      if "nimZeroMem(" in line.text and line.instructions > 0: is_fill_found = true
    check is_fill_found
    let scale = INSPECTION.find("scale").share
    check scale.calls == 5 and scale.own.floats_one == 5 and scale.own.floats_many == 0
    check (5 * scale.least, 5 * scale.most) == (scale.own.instructions, scale.own.instructions)
    let shared = INSPECTION.find("copyShared").share
    check shared.whole.instructions_shared > 0 and shared.own.instructions_shared == 0
    check shared.whole.bytes_written > 3 * 3_000


  test "name gives its routines alone, and name with no machine code is told":
    let inspection = inspect(PATH_PROGRAM, ["negate", "find", "countCalls"], "-d:danger")
    check inspection.missing == @["find"]
    check inspection.routines.len == 2
    check inspection.find("negate").share.calls == 1
    check inspection.find("countCalls").share.whole.instructions <
      INSPECTION.find("countCalls").share.whole.instructions  # no check of overflow
    check inspection.build.flags == "-d:danger" and inspection.build.nim == NimVersion
    check "GCC" in inspection.build.compiler and "valgrind" in inspection.build.tracer


  test "first call into library costs no more than next one, however program is linked":
    let shared = inspect(PATH_PROGRAM, ["copyShared"], "-d:release --passL:-Wl,-z,lazy")
      .find("copyShared").share
    check shared.calls == 3 and shared.least == shared.most


  test "part that compiler moved away stands among lines of its routine":
    # C++ moves what follows error out of its routine, as gcc 13.3.0 does on 2026-12-25.
    let catching = inspect(PATH_PROGRAM, ["catchDeep"], "-d:release --backend:cpp")
      .find("catchDeep")
    var sum = 0
    for line in catching.lines_machine: sum += line.runs
    check sum == catching.share.own.instructions


  test "command prints counts, line that causes them, and name that has no code":
    let (output, code) = execCmdEx("nim r --hints:off " &
      quoteShell(currentSourcePath().parentDir.parentDir / "tools" / "inspect.nim") & " " &
      quoteShell(PATH_PROGRAM) & " add find")
    check code == 1
    check "add of " in output and "nimZeroMem(" in output and "addpd" in output
    check "No machine code of `find`" in output


  test "program that does not build raises, with what compiler said":
    try:
      discard inspect(PATH_PROGRAM.parentDir / "absent.nim")
      check false
    except OSError as error: check "absent.nim" in error.msg
