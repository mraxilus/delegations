discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Test inspection of script: how often each line of routine ran, by counts of engine itself.
##   Program draws known list, so each figure is known beforehand.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, strutils, unittest]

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


let INSPECTION = inspectScript(PATH_PROGRAM)  ## Hold one run of program, which tests read.


suite "Internal: Scripts":
  test "each line tells how often it ran, copy among them, and branch that never ran":
    let draw = INSPECTION.find("drawAll")
    check draw.calls == 1
    check draw.runsWith("nimCopy(") == @[100, 100]
    check draw.runsWith("break") == @[101]
    let move = INSPECTION.find("∧")
    check move.calls == 100 and move.routine.module == "drawn"
    check move.runsWith("place = 0.0") == @[0]
    check move.runsWith("nimCopy(") == @[100]


  test "routine is cut out whole, though signs past ASCII stand before it":
    for inspected in INSPECTION.routines:
      checkpoint inspected.symbol
      check inspected.lines[0].text.startsWith("function " & inspected.symbol & "(")
      check inspected.lines[^1].text.strip == "}"
      check inspected.lines[0].runs == inspected.calls
      for index in 1..<inspected.lines.len:
        check inspected.lines[index].number > inspected.lines[index-1].number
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
      for line in inspected.lines: check lines[line.number-1] == line.text


  test "routines of runtime stand in no list, and answer to their name":
    for inspected in INSPECTION.routines: check inspected.routine.module == "drawn"
    check inspectScript(PATH_PROGRAM, ["nimCopy"]).find("nimCopy").calls > 100


  test "folder of temporary files can have any name":
    let
      folder_before = getEnv("TMPDIR")
      folder = getTempDir() / "tallier %41 # ü " & $getCurrentProcessId()
    createDir(folder)
    putEnv("TMPDIR", folder)
    defer:
      if folder_before.len > 0: putEnv("TMPDIR", folder_before) else: delEnv("TMPDIR")
      removeDir(folder)
    check inspectScript(PATH_PROGRAM, ["drawAll"]).find("drawAll").calls == 1


  test "work of later turn counts, and routine that nobody called is left out":
    check INSPECTION.find("drawLater").calls == 1
    for inspected in INSPECTION.routines: check inspected.routine.name != "neverDrawn"
    let named = inspectScript(PATH_PROGRAM, ["neverDrawn", "nowhere"])
    check named.find("neverDrawn").calls == 0
    check named.missing == @["nowhere"]
    check named.build.tracer.startsWith("Node v") and named.build.compiler == ""


  test "script that ends with code keeps its counts, and one that does not build raises":
    let failing = inspectScript(PATH_PROGRAM, ["drawAll"], FLAGS_DEFAULT & " -d:is_failing")
    check failing.code_exit == 3 and failing.find("drawAll").calls == 1
    expect OSError: discard inspectScript(PATH_PROGRAM.parentDir / "absent.nim")


  test "command prints runs of each line, or list of routines":
    let folder = getTempDir() / "tallier_scripted_" & $getCurrentProcessId()
    createDir(folder)
    defer: removeDir(folder)
    let command = quoteShell(folder / "inspect")
    check execCmdEx("nim c --hints:off --nimcache:" & quoteShell(folder / "cache") & " -o:" &
      command & " " & quoteShell(PATH_COMMAND)).exitCode == 0
    let (list, code_list) = execCmdEx(command & " --script " & quoteShell(PATH_PROGRAM))
    check code_list == 0 and "      100  ∧ of drawn" in list
    check list.find("∧ of drawn") < list.find("keepSigns of drawn")  # Most calls stand first.
    let (lines, code_lines) = execCmdEx(command & " --script " & quoteShell(PATH_PROGRAM) &
      " drawAll nowhere")
    check code_lines == 1 and "drawAll of drawn, calls: 1" in lines
    check "No code of `nowhere`" in lines
    var count_copies = 0
    for line in lines.splitLines:
      if "nimCopy(" in line and line.strip.startsWith("100 |"): inc count_copies
    check count_copies == 2
