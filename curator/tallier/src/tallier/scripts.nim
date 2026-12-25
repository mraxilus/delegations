## Tell how often each line of one routine ran, for program that runs on page.
##   Program is compiled to script and runs once in Node, whose engine counts each of its blocks.
##     Count is that of engine, by its precise coverage, so nothing in script is changed for it.
##     So line that calls `nimCopy` 1,000 times says so, where source hides that copy.
##     Line whose parts ran unlike is cut into them, since Nim writes branch beside its condition.
##   Chromium runs same engine, so counts hold there too, but its page is not here.
##     Cost: routine that needs `document` fails in Node, so take its work out of page first.
##     Cost: `-d:nodejs` stands in build, so code that asks for it is that of Node.
##   Rejected: time of each line, which optimiser of engine moves from run to run.
##   Needs Linux, with `setpriv` and Node: 22.22.0, 18.20.8 and 16.20.2 gave same counts.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, os, osproc, sequtils, strutils]
from std/unicode import runeLen

import ./[inspections, routines]


const
  PROGRAM_COUNTER = """
const { Session } = require('node:inspector');
const { writeFileSync } = require('node:fs');
const { pathToFileURL } = require('node:url');
const [path_script, path_counts] = process.argv.splice(1, 3, process.argv[2]).slice(1);
const session = new Session();
session.connect();
session.post('Profiler.enable');
session.post('Profiler.startPreciseCoverage', { callCount: true, detailed: true });
process.on('exit', () => session.post('Profiler.takePreciseCoverage', (error, taken) => {
  const { href } = pathToFileURL(path_script);
  const found = taken.result.find((script) => script.url === href);
  writeFileSync(path_counts, JSON.stringify(found.functions));
}));
require(path_script);
"""
    ## Hold script that counts another one, whose path and file of counts are its arguments.
    ##   It takes both off, so program counted finds none.
    ##   Engine tells its counts as JSON alone, so no other form can carry them.
  SCRIPT_COUNTER = """
env --default-signal node "$1/counter.cjs" "$1/program.js" "$1/counts.json" >"$1/output" 2>&1 &
trap 'rm -rf "$1"; kill -9 $!; exit 1' TERM
wait $!
"""
    ## Hold script of shell that runs engine, whose folder is its first argument.
    ##   Shell takes `TERM` as inspection dies, also where it was killed, and then stops engine.
    ##     So does `SCRIPT_TRACE` of `inspections.nim`, which feeds pipe beside it.
    ##   Engine runs behind shell, which gives it no input.


type
  LineScript* = object  ## Define one line of script, or part of line that ran so often.
    number*: int
    text*: string  ## Hold part at its column, behind spaces, where another part stands before it.
    runs*: int

  InspectedScript* = object  ## Define what one routine of script did.
    routine*: Routine
    symbol*: string  ## Give name that compiler wrote.
    calls*: int
    lines*: seq[LineScript]

  InspectionScript* = object  ## Define what one run of script told.
    build*: Build  ## Hold engine as `tracer`, since it runs script and counts it.
    routines*: seq[InspectedScript]
    code_exit*: int
    output*: string
    missing*: seq[string]
      ## List names that script holds no routine of: never called, or spelled wrong.

  Block = tuple[start, finish, runs: int]  ## Define stretch of script that ran so often.
  Function = tuple[symbol: string, blocks: seq[Block]]
    ## Define function of script; its first block holds all of it.



#[ Lines ]#

func runsAt(blocks: seq[Block], place: int): int =
  ## Get how often script ran at that place, by innermost block that holds it.
  ##   Engine lists block after each that holds it.
  for (start, finish, runs) in blocks:
    if place in start..<finish: result = runs


func toUnits(text: string): seq[int] =
  ## Give for each unit of UTF-16 its place in text, since engine counts such units.
  for at, sign in text:
    let code = ord(sign)
    if (code and 0xC0) == 0x80: continue  # Byte goes on with sign that began before it.
    result.add at
    if code >= 0xF0: result.add at  # Sign past first plane takes two units.
  result.add text.len


func isWorking(text: string): bool = text.anyIt(it in IdentChars or it >= '\x80')
  ## Tell whether part of line does anything: its brackets and signs alone do not.


func toParts(script: string; blocks: seq[Block]; edges: seq[int]; start, finish: int): seq[Block] =
  ## Cut line where count changes inside it; brackets go with work beside them.
  var place = start
  while place < finish:
    let
      at = edges.upperBound(place)
      next = if at < edges.len: min(edges[at], finish) else: finish
      runs = blocks.runsAt(place)
    if result.len == 0: result.add (place, next, runs)
    elif result[^1].runs == runs or not script[place..<next].isWorking: result[^1].finish = next
    elif not script[result[^1].start..<place].isWorking:
      result[^1].finish = next
      result[^1].runs = runs
    else: result.add (place, next, runs)
    place = next


func toLines(script: string; blocks: seq[Block]): seq[LineScript] =
  ## Cut routine into its lines, and those into parts that ran unlike; leave empty ones out.
  ##   Line ends at `\n` alone, so code that ends its lines in two signs keeps its places.
  var
    edges: seq[int]
    number = 1 + script[0..<blocks[0].start].count('\n')
    start = blocks[0].start
    start_line = script.rfind('\n', last = start) + 1  # Function can open inside line.
  for (start, finish, _) in blocks: edges.add [start, finish]
  edges.sort
  while start < blocks[0].finish:
    let
      at = script.find('\n', start)
      finish = if at < 0: blocks[0].finish else: min(at, blocks[0].finish)
    for (start_part, finish_part, runs) in script.toParts(blocks, edges, start, finish):
      let text = script[start_part..<finish_part].strip(leading = false)
      if text.len == 0: continue
      let column = script[start_line..<start_part].runeLen
      result.add LineScript(number: number, text: spaces(column) & text, runs: runs)
    start = finish + 1
    start_line = start
    inc number



#[ Inspection ]#

proc readFunctions(path: string, units: seq[int]): seq[Function] =
  ## Read each function that engine counted, with place in text for each unit of UTF-16.
  for function in parseFile(path):
    var blocks: seq[Block]
    for stretch in function["ranges"]:
      let (start, finish) = (stretch["startOffset"].getInt, stretch["endOffset"].getInt)
      blocks.add (units[start], units[finish], stretch["count"].getInt)
    result.add (function["functionName"].getStr, blocks)


func nested(functions: seq[Function], outer: Function): seq[Block] =
  ## List blocks of function, then those of each function inside it, whose count holds there.
  ##   Engine lists function after each that holds it, and Nim itself lifts each closure out.
  ##   Others would change no count, but each line would then search all blocks of script.
  result = outer.blocks
  for inner in functions:
    let (start, finish, _) = inner.blocks[0]
    if start > outer.blocks[0].start and finish <= outer.blocks[0].finish: result.add inner.blocks


proc runCounter(folder: string): tuple[output: string, code_exit: int] =
  ## Run script in folder until it ends, and give what it printed and its exit code.
  writeFile(folder / "counter.cjs", PROGRAM_COUNTER)
  let process = startProcess(
    "setpriv", args = ["--pdeathsig", "TERM", "sh", "-c", SCRIPT_COUNTER, "sh", folder],
    options = {poUsePath})
  defer: process.close
  result.code_exit = process.waitForExit
  result.output = readFile(folder / "output")


proc inspectScript*(
  program: string; names: openArray[string] = [], flags = FLAGS_DEFAULT
): InspectionScript =
  ## Build program as script, run it once in Node, and tell what routines of those names ran.
  ##   Takes each routine that ran, where no name is given, but those of runtime.
  ##   Program gets no arguments and no input, and runs in folder of caller.
  let folder = expandFilename(getTempDir()) / "tallier_script_" & $getCurrentProcessId()
  createDir(folder)
  defer: removeDir(folder)
  let (path_script, path_counts) = (folder / "program.js", folder / "counts.json")
  discard run(quoteShell(getCurrentCompilerExe()) & " js --hints:off --warnings:off -d:nodejs " &
    flags & " -o:" & quoteShell(path_script) & " " & quoteShell(program))
  (result.output, result.code_exit) = runCounter(folder)
  if not fileExists(path_counts):
    raise newException(OSError, "Script gave no counts; got exit `" & $result.code_exit &
      "` with:\n" & result.output)
  result.build = nameBuild(program, flags, "Node " & run("node --version").strip)

  # Choose routines by name, or each that ran and says something where no name is given.
  let
    script = readFile(path_script)
    functions = readFunctions(path_counts, script.toUnits)
  var is_found = newSeq[bool](names.len)
  for function in functions:
    let
      routine = function.symbol.toRoutine(is_script = true).get(Routine(name: function.symbol))
      calls = function.blocks[0].runs
    var is_chosen = names.len == 0 and calls > 0 and function.symbol.len > 0 and routine.isShown
    for at, name in names:
      if routine.name != name: continue
      is_chosen = true
      is_found[at] = true
    if not is_chosen: continue
    result.routines.add InspectedScript(
      routine: routine,
      symbol: function.symbol,
      calls: calls,
      lines: script.toLines(functions.nested(function)),
    )
  for at, name in names:
    if not is_found[at]: result.missing.add name
