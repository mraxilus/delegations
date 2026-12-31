discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Test inspection of script: how often each line of routine ran, by counts of engine itself.
##   Program draws known list, so each figure is known beforehand.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, os, osproc, sequtils, strutils, unicode, unittest]

import ../src/tallier/[inspections, routines, scripts]


const
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir
  PATH_PROGRAM = FOLDER_PROJECT / "tests" / "programs" / "drawn.nim"
  PATH_COMMAND = FOLDER_PROJECT / "tools" / "inspect.nim"


proc find(inspection: InspectionScript, name: string): InspectedScript =
  ## Get routine of that name; suite stops where there is none.
  for inspected in inspection.routines:
    if inspected.routine.name == name: return inspected
  doAssert false, "Inspection must hold routine; got none for `" & name & "`."


proc runsWith(inspected: InspectedScript, text: string): seq[int] =
  ## List runs of each line that holds text.
  for line in inspected.lines:
    if text in line.text: result.add line.runs


proc compileCommand(): string =
  ## Compile command once for each test that runs it, and give its path.
  ##   Last line of this module removes its folder.
  ##     Procedure of `addExitProc` cannot, since Nim frees each global before it runs (#2170).
  result = getTempDir() / "tallier_scripted_" & $getCurrentProcessId() / "inspect"
  createDir(result.parentDir)
  doAssert execCmdEx("nim c --hints:off --nimcache:" & quoteShell(result.parentDir / "cache") &
    " -o:" & quoteShell(result) & " " & quoteShell(PATH_COMMAND)).exitCode == 0


let
  INSPECTION = inspectScript(PATH_PROGRAM)  ## Hold one run of program, which tests read.
  COMMAND = compileCommand()


suite "Internal: Scripts":
  test "each line tells how often it ran, copy among them, and branch that never ran":
    let draw = INSPECTION.find("drawAll")
    check draw.calls == 1
    check draw.runsWith("nimCopy(") == @[100, 100]
    # Found by reviewer on 2026-12-25: line took count of its condition, so `break` read 101.
    check draw.runsWith("while (true)") == @[1]
    check draw.runsWith("if (!(") == @[101] and draw.runsWith("break") == @[1]
    let move = INSPECTION.find("∧")
    check move.calls == 100 and move.routine.module == "drawn"
    check move.runsWith("place = 0.0") == @[0]
    check move.runsWith("nimCopy(") == @[100]


  test "line whose parts ran unlike is cut into them, each at its column":
    # Found by reviewer on 2026-12-25: branch of `case` read 10 copies, where 1 ran.
    let choose = INSPECTION.find("choose")
    check choose.calls == 10 and choose.runsWith("nimCopy(") == @[1, 1]
    check choose.runsWith("if (") == @[10, 9]
    var count_parts = 0
    for index in 1..<choose.lines.len:
      let (before, part) = (choose.lines[index-1], choose.lines[index])
      if part.number != before.number: continue
      inc count_parts
      check part.runs != before.runs
      check part.text.startsWith(spaces(before.text.runeLen))
    check count_parts == 2


  test "code that other hand wrote keeps its places, and function inside it its own count":
    # Found by reviewer on 2026-12-25: lines that end in two signs moved each count by one more.
    let add = INSPECTION.find("addUp")
    check add.calls == 1 and add.routine.module == ""
    check add.runsWith("return 2 * number;") == @[10]
    check add.runsWith("sum += twice(at)") == @[10]
    check add.runsWith("for (let at") == @[1]
    check add.runsWith("if (sum < 0)") == @[1] and add.runsWith("sum = 0;") == @[1, 0]
    check add.runsWith("} else if") == @[1]  # Bracket goes with condition, which ran.
    var parts: seq[(int, string)]
    for line in add.lines:
      if line.number == add.lines[^3].number: parts.add (line.runs, line.text.strip)
    check parts == @[(1, "for (const at of [1, 2, 3])"), (3, "{ if ('∧' > '') sum += (at > 2"),
      (1, "? 0"), (2, ": 1 - 1); }")]
    check add.runsWith("return sum;") == @[1]


  test "routine is cut out whole, though signs past ASCII stand before it":
    for inspected in INSPECTION.routines:
      checkpoint inspected.symbol
      if inspected.symbol == "twice": check "const twice = " notin inspected.lines[0].text
      else: check inspected.lines[0].text.startsWith("function " & inspected.symbol & "(")
      check inspected.lines[^1].text.strip == "}"
      check inspected.lines[0].runs == inspected.calls
      for index in 1..<inspected.lines.len:
        check inspected.lines[index].number >= inspected.lines[index-1].number
        check inspected.lines[index].text.strip.len > 0


  test "each line stands under its number in script":
    let folder = getTempDir() / "tallier_numbered_" & $getCurrentProcessId()
    createDir(folder)
    defer: removeDir(folder)
    check execCmdEx("nim js --hints:off -d:nodejs " & FLAGS_DEFAULT & " -o:" &
      quoteShell(folder / "drawn.js") & " " & quoteShell(PATH_PROGRAM)).exitCode == 0
    let
      script = readFile(folder / "drawn.js")
      lines = script.splitLines
      at_signs = script.find("∧ and 𝐦")
    check at_signs >= 0 and at_signs < script.find("function drawAll")  # Else test above is idle.
    for inspected in INSPECTION.routines:
      for line in inspected.lines:
        let column = line.text.runeLen - line.text.strip(trailing = false).runeLen
        checkpoint $line & " | " & lines[line.number-1]
        check lines[line.number-1].runeSubStr(column).startsWith(line.text.strip(trailing = false))


  test "routines of runtime stand in no list, and answer to their name":
    var names: seq[string]
    for inspected in INSPECTION.routines:
      if inspected.routine.module != "drawn": names.add inspected.routine.name
    check names.sorted == @["addUp", "onPress", "twice"]  # Exported, or brought by program.
    check inspectScript(PATH_PROGRAM, ["nimCopy"]).find("nimCopy").calls > 100


  test "folder of temporary files can have any name, and nothing stays there":
    let
      folder_before = getEnv("TMPDIR")
      folder = getTempDir() / "tallier %41 # ü " & $getCurrentProcessId()
      link = folder & " link"  # Engine names place that link leads to.
    createDir(folder)
    createSymlink(folder, link)
    putEnv("TMPDIR", link)
    defer:
      if folder_before.len > 0: putEnv("TMPDIR", folder_before) else: delEnv("TMPDIR")
      removeFile(link)
      removeDir(folder)
    check inspectScript(PATH_PROGRAM, ["drawAll"]).find("drawAll").calls == 1
    check toSeq(walkDir(folder)).len == 0


  test "command that is killed stops its engine, and leaves no folder":
    # Found by reviewer on 2026-12-25: engine ran on for ever.
    let folder = getTempDir() / "tallier_ended_" & $getCurrentProcessId()
    createDir(folder)
    defer: removeDir(folder)
    check execCmdEx("mkfifo " & quoteShell(folder / "pipe")).exitCode == 0
    let
      command = startProcess(COMMAND, args = ["--script", "--flags:-d:release -d:drawn.pipe=" &
        quoteShell(folder / "pipe"), PATH_PROGRAM, "drawAll"])
      pipe = open(folder / "pipe")  # Opens once program does, and ends as engine ends.
    check pipe.readLine == "running"
    command.kill
    discard command.waitForExit
    check pipe.readAll == ""  # Engine that nobody stopped writes here before it ends.
    check not dirExists(getTempDir() / "tallier_script_" & $command.processID)
    pipe.close
    command.close


  test "work of later turn counts, and routine that nobody called is left out":
    check INSPECTION.find("drawLater").calls == 1
    for inspected in INSPECTION.routines: check inspected.routine.name != "neverDrawn"
    let named = inspectScript(PATH_PROGRAM, ["neverDrawn", "nowhere"])
    check named.find("neverDrawn").calls == 0
    check named.missing == @["nowhere"]
    check named.build.tracer.startsWith("Node v") and named.build.compiler == ""
    check named.build.flags == FLAGS_DEFAULT


  test "script that ends with code keeps its counts, and one that does not build raises":
    let failing = inspectScript(PATH_PROGRAM, ["drawAll"], FLAGS_DEFAULT & " -d:is_failing")
    check failing.code_exit == 3 and failing.find("drawAll").calls == 1
    check failing.output.strip == "arguments: 0"  # Path of engine's own files is none of them.
    for (program, flags, told) in [
      (PATH_PROGRAM.parentDir / "absent.nim", "", "cannot open"),
      (PATH_PROGRAM, " -d:is_aborting", "Script gave no counts"),
    ]:
      var message = ""
      try: discard inspectScript(program, flags = FLAGS_DEFAULT & flags)
      except OSError as error: message = error.msg
      check told in message


  test "command prints runs of each line, or list of routines":
    let (list, code_list) = execCmdEx(COMMAND & " --script --flags:'-d:danger -d:is_failing' " &
      quoteShell(PATH_PROGRAM))
    check code_list == 0 and "-d:danger -d:is_failing, Node v" in list.splitLines[0]
    check "exit `3`" in list and "arguments: 0" in list
    check "      100  ∧ of drawn\n" in list and "        3  onPress of script\n" in list
    check "2  scale of drawn (scale_" in list and "1  scale of drawn (scale_" in list
    check list.find("∧ of drawn") < list.find("keepSigns of drawn")  # Most calls stand first.
    let (lines, code_lines) = execCmdEx(COMMAND & " --script " & quoteShell(PATH_PROGRAM) &
      " drawAll nowhere")
    check code_lines == 1 and "drawAll of drawn, calls: 1" in lines
    check "No code of `nowhere`" in lines
    var count_copies = 0
    for line in INSPECTION.find("drawAll").lines:
      if "nimCopy(" notin line.text: continue
      inc count_copies
      check "\n      100 | " & ($line.number).align(5) & "  " & line.text & "\n" in lines
    check count_copies == 2


removeDir(COMMAND.parentDir)
