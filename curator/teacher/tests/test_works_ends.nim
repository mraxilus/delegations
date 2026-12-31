discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
"""
## Run terminal programs at both ends of each setting that project takes at build (Article IX.13).
##   Every other suite runs at 512 cells to side or fewer, where copy of whole sheet fits stack.
##     So this one alone fails where range allows size that program cannot hold.
##   Side starts at 64 here, since terminal prints sheet in 64 columns.
##   Lowest side is 32, and `test_works_inspected.nim` draws each picture at it.
##   Page takes both ends by hand, since browser would run minutes for them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strformat, strutils, tempfiles, unittest]


type End {.pure.} = enum  ## Define ends of range that each setting has.
  Lowest
  Highest

const  #  Locate programs, and give settings at both ends, and first ones past them.
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir
  SIDE_MOST = 1024
  POINTS_MOST = 100_000
  LUT_OPTIONS_BY_END: array[End, string] = [
    "-d:teacher.modulus=2 -d:works.side=64 -d:works.points=1",
    &"-d:teacher.modulus=5 -d:works.side={SIDE_MOST} -d:works.points={POINTS_MOST}",
  ]
  OPTIONS_PAST = [
    "-d:works.side=30", &"-d:works.side={SIDE_MOST + 2}", "-d:works.points=0",
    &"-d:works.points={POINTS_MOST + 1}", "-d:teacher.modulus=1", "-d:teacher.modulus=7",
  ]
    ## Hold first value past each end; upper ones follow ends that programs run at.
  RUNS = [
    "app/terminal.nim --fault:each --rounds:1",
    "app/terminal.nim --fault:all --rounds:1",
    "app/poster_terminal.nim attractor /dev/null",
    "app/poster_terminal.nim julia /dev/null",
    "app/poster_terminal.nim lace /dev/null",
  ]
    ## Name program and its arguments; every fault stands in first one.
  FAULTS = ["Copied", "Hoarded"]  ## Name first and last fault that terminal takes.
  FAULTS_SAME = ["Lean", "Copied", "Built", "Called", "Unread", "Clocked", "Hoarded"]
    ## Name rows whose turns of Julia set are those of lean frame.


proc codes(commands: openArray[string], folder: string): seq[int] =
  ## Run commands, as many at once as machine has cores, and give exit code of each.
  ##   Output of each goes to file of its place in folder.
  var
    lines: seq[string]
    codes = newSeq[int](commands.len)
  for at, command in commands: lines.add &"{command} > {folder}/{at}.txt 2>&1"
  discard execProcesses(
    lines,
    options = {poEvalCommand},
    afterRunEvent = proc (at: int, process: Process) = codes[at] = process.peekExitCode,
  )
  codes



suite "Ends of settings":
  test "programs draw each picture under each fault, at both ends of each setting":
    let folder = createTempDir("teacher_ends_", "")
    defer: removeDir(folder)
    var commands: seq[string]
    for options in LUT_OPTIONS_BY_END:
      for run in RUNS:
        commands.add &"nim r --hints:off -d:release {options} --nimcache:{folder}/{commands.len} " &
          &"{FOLDER_PROJECT}/{run}"
    for at, code in commands.codes(folder):
      let printed = readFile(folder / &"{at}.txt")
      checkpoint &"`{commands[at]}` printed:\n" & printed
      check code == 0
      if "poster" in commands[at]: continue
      for fault in FAULTS: check fault in printed


  test "report gives each fault same turns of Julia set, so its rows compare one picture":
    let folder = createTempDir("teacher_same_", "")
    defer: removeDir(folder)
    let command = &"nim r --hints:off -d:release {LUT_OPTIONS_BY_END[End.Lowest]} " &
      &"--nimcache:{folder}/cache {FOLDER_PROJECT}/app/terminal.nim " &
      "--work:julia --fault:each --rounds:1"
    check [command].codes(folder) == @[0]
    var
      fault = ""
      turns: seq[string]  # Steps of `compute`, under each fault of list.
    for line in readFile(folder / "0.txt").splitLines:
      let cells = line.splitWhitespace
      if cells.len < 5: continue
      if cells[0] == "Julia": fault = cells[1]
      elif cells[0] == "compute" and fault in FAULTS_SAME: turns.add cells[4]
    checkpoint &"Rows `{FAULTS_SAME}` take turns `{turns}`."
    check turns.len == FAULTS_SAME.len
    check turns.deduplicate.len == 1


  test "build refuses each setting past either end":
    let folder = createTempDir("teacher_past_", "")
    defer: removeDir(folder)
    var commands: seq[string]
    for options in OPTIONS_PAST:
      commands.add &"nim check --hints:off -d:teacher.modulus=5 {options} " &
        &"{FOLDER_PROJECT}/src/works.nim"
    for at, code in commands.codes(folder):
      let printed = readFile(folder / &"{at}.txt")
      checkpoint &"`{commands[at]}` printed:\n" & printed
      check code != 0
      check " should be " in printed  # Refusal names what is right, so no other error passes.
