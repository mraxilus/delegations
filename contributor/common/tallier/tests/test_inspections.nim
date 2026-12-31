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

import std/[os, osproc, sequtils, strtabs, strutils, tables, unittest]

import ../src/tallier/[inspections, routines, traces]


const
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir
  PATH_PROGRAM = FOLDER_PROJECT / "tests" / "programs" / "worked.nim"
  PATH_ENDED = FOLDER_PROJECT / "tests" / "programs" / "ended.nim"
  PATH_COMMAND = FOLDER_PROJECT / "tools" / "inspect.nim"
  PATH_TIMED = FOLDER_PROJECT / "tests" / "programs" / "timed.nim"
  FLAGS_TRIED = [
    FLAGS_DEFAULT, "-d:danger", "", "-d:release -d:lto", "-d:release --debugger:native",
    "-d:release --backend:cpp", "-d:release --passC:-fno-guess-branch-probability",
  ]
    ## List builds that name lines and routines each its own way.
    ##   Nim drops flag whose text stands in other one, as `-g` does in last one here.
  STOPPED = ["main", "stop"]
    ## Name routines that are open as program ends, where callgrind drops last two instructions.


proc run(command: string): string =
  ## Run command, and give what it printed; suite stops where it failed.
  let (output, code) = execCmdEx(command)
  doAssert code == 0, "Command must pass; got `" & command & "` with:\n" & output
  output


proc countsByCallgrind(program: string, flags = ""): Table[string, int] =
  ## Count instructions of each routine and of all that it calls, by name that compiler wrote.
  let folder = getTempDir() / "tallier_callgrind_" & $getCurrentProcessId()
  createDir(folder)
  defer: removeDir(folder)
  discard run("nim c --hints:off -d:release " & flags & " --nimcache:" &
    quoteShell(folder / "cache") & " -o:" & quoteShell(folder / "program") & " " &
    quoteShell(program))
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


proc compileCommand(): string =
  ## Compile command once for each test that runs it, and give its path.
  result = getTempDir() / "tallier_command_" & $getCurrentProcessId() / "inspect"
  createDir(result.parentDir)
  discard run("nim c --hints:off --nimcache:" & quoteShell(result.parentDir / "cache") & " -o:" &
    quoteShell(result) & " " & quoteShell(PATH_COMMAND))


let
  INSPECTION = inspect(PATH_PROGRAM)  ## Hold one run of program, which each test reads.
  COMMAND = compileCommand()


proc told(arguments: varargs[string]): tuple[output: string, exitCode: int] =
  ## Run command with arguments, and give what it printed and its exit code.
  execCmdEx(quoteShellCommand(@[COMMAND] & @arguments))


suite "Internal: Inspections":
  test "each routine costs what callgrind counts":
    let counts = countsByCallgrind(PATH_PROGRAM)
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
      check flags != "-d:danger" or count_doubled == 2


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
    check shared.shared.instructions > 0 and shared.shared.bytes_written >= 3 * 3_000
    check shared.own.instructions + shared.shared.instructions <= shared.whole.instructions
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


  test "program that wants input, leaves its folder or ends with code gives its counts":
    # Found by reviewer on 2026-12-25: first one hung, and each other one lost every figure.
    for (how, code) in [("input", 0), ("folder", 0), ("exit", 3)]:
      checkpoint how
      let inspection = inspect(PATH_ENDED, ["work"], "-d:release -d:ended.how=" & how &
        " -d:ended.path=" & quoteShell(getCurrentDir()))
      check inspection.code_exit == code
      check inspection.find("work").share.calls == 1


  test "line that end of room cuts comes whole":
    let path = getTempDir() / "tallier_lines_" & $getCurrentProcessId()
    defer: removeFile(path)
    const lines = ["I  0400,3", " S 1ffe,8", "", "E 0"]
    writeFile(path, lines.join("\n") & "\n")
    let count_open = walkDir("/proc/self/fd").toSeq.len
    for bytes in 10..40:
      checkpoint $bytes
      var
        room = newString(bytes)  # Smallest one holds longest line with its end.
        seen: seq[string]
      for line in linesRested(path, room): seen.add room[line]
      check seen == lines
    check walkDir("/proc/self/fd").toSeq.len == count_open  # Each pipe was closed.


  test "trace that lost its end gives no counts":
    # Program kills shell, as kernel does where memory ends, so nobody knows its exit code.
    var message = ""
    try: discard inspect(PATH_ENDED, ["work"], "-d:release -d:ended.how=alone")
    except OSError as error: message = error.msg
    check "Trace must hold exit code of program" in message


  test "routine that runs other program costs what callgrind counts":
    # Found by reviewer on 2026-12-25: trace held what child ran before it became that program.
    const flags = "-d:ended.how=child"
    let child = inspect(PATH_ENDED, ["startChild"], "-d:release " & flags).find("startChild")
    check child.share.whole.instructions == countsByCallgrind(PATH_ENDED, flags)[child.symbol]


  test "process that program leaves behind holds nobody up":
    let path = getTempDir() / "tallier_behind_" & $getCurrentProcessId()
    defer: removeFile(path)
    let inspection = inspect(PATH_ENDED, ["work"], "-d:release -d:ended.how=behind -d:ended.path=" &
      quoteShell(path))
    let number = readFile(path).strip
    check inspection.find("work").share.calls == 1
    check execCmdEx("kill " & number).exitCode == 0  # It runs still, so nobody waited for it.


  test "program that ended keeps its folder until inspection read it":
    # Shell once removed folder as its reader said goodbye, where machine was busy (2026-12-25).
    let folder = getTempDir() / "tallier_script_" & $getCurrentProcessId()
    createDir(folder)
    defer: removeDir(folder)
    discard run("mkfifo " & quoteShell(folder / NAME_TRACE) & " && ln -s /bin/true " &
      quoteShell(folder / "program"))
    # Have shell get `TERM` between its last line and its end, by its own hand.
    let
      script = SCRIPT_TRACE.replace("valgrind", "true valgrind") & "kill -TERM $$\n"
      shell = startProcess("sh", args = ["-c", script, "sh", folder], options = {poUsePath})
      lines = open(folder / NAME_TRACE)
    check lines.readLine == MARK_END & "0"
    discard shell.waitForExit
    lines.close
    shell.close
    check dirExists(folder) and fileExists(folder / "output")


  test "batch in marked routine of its own keeps its loop, and batches of one routine do not":
    # Found by pga_benchmark on 2026-12-25 (#1788), and by reviewer with link-time optimiser.
    #   Second half holds that program can show fault at all, with gcc 13.3.0.
    for (flags, has_cold) in [("", false), (" -d:lto", false), (" -d:is_together", true)]:
      checkpoint flags
      var count_loops, count_divisions = 0
      for inspected in inspect(PATH_TIMED, flags = "-d:release" & flags).routines:
        if inspected.routine.name notin ["timeAlone", "timeTogether"]: continue
        inc count_loops
        for line in inspected.lines_machine:
          if line.text.startsWith("idiv"): inc count_divisions
      check count_loops == (if has_cold: 1 else: 6)
      check (count_divisions > 0) == has_cold


  test "folder has name of one length, whichever process inspects":
    # Found by root curator on 2026-12-31 (#2182): longer path can move stack, and so counts.
    for id in [1, 9, 10, 99_999, 100_000, 4_194_303]:
      check nameFolder(id).len == nameFolder(0).len
    check nameFolder(1) != nameFolder(10)


  test "command that is killed stops its program, and leaves no file":
    # Found by reviewer on 2026-12-25: valgrind ran on, with nobody to read its trace.
    #   And on 2026-12-31: three pipes that valgrind makes for its debugger stayed.
    let
      folder = getTempDir() / "tallier_killed_" & $getCurrentProcessId()
      variables = newStringTable(modeCaseSensitive)
    createDir(folder / "temporary")
    defer: removeDir(folder)
    discard run("mkfifo " & quoteShell(folder / "pipe"))
    for name, value in envPairs(): variables[name] = value
    variables["TMPDIR"] = folder / "temporary"  # Holds files of this command alone.
    let
      command = startProcess(COMMAND, env = variables, args = ["--flags:-d:release " &
        "-d:ended.how=long -d:ended.path=" & quoteShell(folder / "pipe"), PATH_ENDED, "work"])
      pipe = open(folder / "pipe")  # Opens once program does, and ends as program ends.
    check pipe.readLine == "running"
    check dirExists(folder / "temporary" / nameFolder(command.processID))
    command.kill
    discard command.waitForExit
    check pipe.readAll == ""  # Program that nobody stopped writes here before it ends.
    for _, path in walkDir(folder / "temporary"): check path == ""
    pipe.close
    command.close


  test "command prints counts, lines that cause them, and name that has no code":
    let (output, code) = told(PATH_PROGRAM, "add", "find", "countCalls")
    check code == 1
    check "No code of `find`" in output and "results of itself: 16 sums" in output
    let
      add = INSPECTION.find("add")
      calls = INSPECTION.find("countCalls").share
    check add.lines_c[^1].routine != add.lines_c[0].routine and "put inline" in output
    for line in add.lines_machine:  # Each stands beside innermost line that made it.
      if line.text.startsWith("rep stos"):
        check ($line.places[0].number & "  " & line.text) in output
        check line.places.len > 1 and line.places[0] != line.places[^1]
    check calls.calls == 2 and calls.least < calls.most
    check ("cheapest " & insertSep($calls.least, ',') & " and dearest " &
      insertSep($calls.most, ',')) in output


  test "command with no name lists each routine that ran, dearest first, with what it calls":
    let (output, code) = told("--flags:-d:danger", PATH_PROGRAM)
    check code == 0
    check "-d:release -d:danger" in output.splitLines[0]  # Flags add, as those of guard do.
    var counts: seq[int]
    for line in output.splitLines:
      let words = line.splitWhitespace
      if words.len > 3 and words[1] == "of" and words[4].replace(",", "").allCharsInSet(Digits):
        counts.add parseInt(words[4].replace(",", ""))
    let inspection = inspect(PATH_PROGRAM, flags = "-d:danger")
    check counts.len == inspection.routines.len and counts.len >= 14
    for index in 1..<counts.len: check counts[index-1] >= counts[index]
    check "heightTwice of trees" in output
    let whole = inspection.find("callOften").share.whole.instructions
    check whole > inspection.find("callOften").share.own.instructions and whole in counts


  test "command says how program ended, and what went wrong, in words of its own":
    let (ended, code_ended) = told("--flags:-d:release", PATH_ENDED, "work")
    check code_ended == 0 and "ended with exit `3`" in ended
    let (absent, code_absent) = told(PATH_PROGRAM.parentDir / "absent.nim")
    check code_absent == 1 and "absent.nim" in absent and "unhandled exception" notin absent
    let (never, code_never) =
      told("--flags:-d:release -d:ended.how=folder", PATH_ENDED, "startChild")
    check code_never == 0 and "never ran" in never
    for arguments in [@[], @["--help"], @["--flags:-d:release"]]:
      let (usage, code_usage) = told(arguments)
      check code_usage == 2 and usage.startsWith("Usage:")


  test "program with second thread says that sums with calls mix both":
    let (output, code) = told("--flags:-d:release -d:ended.how=thread", PATH_ENDED, "work")
    check code == 0 and "second stack" in output
    check inspect(PATH_ENDED, ["work"], "-d:release -d:ended.how=thread").has_other_stack
    check not INSPECTION.has_other_stack


  test "build names commit of program, and says where its files differ from it":
    let (commit, code) = execCmdEx("git -C " & quoteShell(FOLDER_PROJECT) & " rev-parse HEAD")
    if code == 0: check INSPECTION.build.commit.split('+')[0] == commit.strip
    else: check INSPECTION.build.commit == ""  # Copy of project stands outside git.


  test "program that does not build raises, with what compiler said":
    try:
      discard inspect(PATH_PROGRAM.parentDir / "absent.nim")
      check false
    except OSError as error: check "absent.nim" in error.msg


removeDir(COMMAND.parentDir)
