## Do once what person waits on assayer for, so `koch check-costs` can count it.
##   That is plan of files and report of runs, since compiler takes rest of each run.
##   Texts and times here are fixed, so probe does same work in each run.
##   Unprobed: fetchBin, initToolchains, isColored, pinNim: each one runs once as run starts.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, times]
import tallier/probes
import ../src/assayer/[headers, plans, reports, runs]


const  #  Fix what person hands over, and what runs give back.
  COUNT_FILES = 10  ## Count test files named, as project of several suites has.
  COUNT_LINES = 400  ## Count lines of output of failed run, past what excerpt keeps.
  ROOT = "/work"  ## Name working directory that paths resolve against.
  COMPILER = "/opt/nim/bin/nim"  ## Name compiler that each command calls.
  NODE = "/usr/bin/node"  ## Name Node.js that runs each program of JavaScript.
  SOURCE = "discard \"\"\"\n  matrix: \"-d:k=2; -d:k=3; -d:k=5\"\n  targets: \"c js\"\n\"\"\"\n\n" &
    "import std/unittest\n"
    ## Hold test file whose header asks for three configurations over two backends.
  LINE_NOISE = "/work/src/a.nim(3, 6) Hint: 'x' is declared but not used [XDeclaredButNotUsed]"
    ## Hold line of output that explains nothing, so excerpt drops it.
  LINE_KEPT = "/work/src/a.nim(7, 3) template/generic instantiation of `x` from here"
    ## Hold line of output that excerpt keeps.
  LINE_ERROR = "/work/tests/test_1.nim(5, 14) Error: type mismatch"
    ## Hold line of output that names failure.


func step(output: string; code: int): Step =
  ## Construct step of one command that took quarter of second.
  ##   It names command, since block of failed run stops after its header without one.
  Step(command: COMPILER, output: output, code: code, duration: initDuration(milliseconds = 250))


let
  PATHS = toSeq(1..COUNT_FILES).mapIt("tests/test_" & $it & ".nim")  ## Name each test file.
  RUNS = PATHS.mapIt(it.planRuns(SOURCE.header, COMPILER, NODE, ROOT)).concat
    ## Hold plan of each file, so probe of report counts no plan.
  WIDTHS = RUNS.widths(ROOT)  ## Hold columns of report.
  PASSED = Outcome(compile: step("", 0), execution: some(step("", 0)))  ## Hold run that passes.
  FAILED = Outcome(compile: step(
    repeat(LINE_NOISE & "\n" & LINE_KEPT & "\n", COUNT_LINES div 2) & LINE_ERROR & "\n", 1
  ))  ## Hold run whose compile fails after long output.
var FOUND = 0  ## Hold sum of what probes made, so compiler drops none; they write it.


proc planFiles() {.apart.} =
  ## Read header of each file and plan its runs, as command does before it starts first one.
  for path in PATHS: FOUND += path.planRuns(SOURCE.header, COMPILER, NODE, ROOT).len


proc writeRuns() {.apart.} =
  ## Write line of each run that passed and count, as command does while runs end.
  for run in RUNS: FOUND += run.lineRun(PASSED, WIDTHS, ROOT).len
  FOUND += lineSummary(RUNS.len, 0, 0, PASSED.duration).len


proc writeFailure() {.apart.} = FOUND += RUNS[0].linesFailure(FAILED, ROOT).len
  ## Write block of run that failed after long output, once all runs are done.


proc main() =
  ## Run each probe once, and leave by failure where one makes nothing, since it does no work then.
  if RUNS.len != 6 * COUNT_FILES: quit "Each file must plan six runs; got `" & $RUNS.len & "`."
  if FAILED.compile.output.errorLast.isNone: quit "Failed run must hold line of error."
  for (probe, least) in {
    planFiles: RUNS.len, writeRuns: RUNS.len, writeFailure: LINES_EXCERPT_MAX + 1
  }:  # Plan of each run, line of each run, and whole excerpt under its header.
    let before = FOUND
    probe()
    if FOUND - before < least: quit "Probe must make `" & $least & "` parts at least."


main()
