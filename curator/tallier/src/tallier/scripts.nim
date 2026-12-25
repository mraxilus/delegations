## Tell how often each line of one routine ran, for program that runs on page.
##   Program is compiled to script and runs once in Node, whose engine counts each of its blocks.
##     Count is that of engine, by its precise coverage, so nothing in script is changed for it.
##     So line that calls `nimCopy` 1,000 times says so, where source hides that copy.
##   Chromium runs same engine, so counts hold there too, but its page is not here.
##     Cost: routine that needs `document` fails in Node, so take its work out of page first.
##   Rejected: time of each line, which optimiser of engine moves from run to run.
##   Needs Node 22 or later, whose `node:inspector` counts blocks.

{.experimental: "strictFuncs".}

import std/[json, options, os, osproc, strutils]

import ./[inspections, routines]


const PROGRAM_COUNTER = """
const { Session } = require('node:inspector');
const { writeFileSync } = require('node:fs');
const { pathToFileURL } = require('node:url');
const session = new Session();
session.connect();
session.post('Profiler.enable');
session.post('Profiler.startPreciseCoverage', { callCount: true, detailed: true });
process.on('exit', () => session.post('Profiler.takePreciseCoverage', (error, taken) => {
  const { href } = pathToFileURL(process.argv[2]);
  const found = taken.result.find((script) => script.url === href);
  writeFileSync(process.argv[3], JSON.stringify(found.functions));
}));
require(process.argv[2]);
"""
  ## Hold script that counts another one, whose path and file of counts are its arguments.
  ##   Engine tells its counts as JSON alone, so no other form can carry them.


type
  LineScript* = object  ## Define one line of script, with how often it ran.
    number*: int
    text*: string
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


func toLines(script: string; blocks: seq[Block]): seq[LineScript] =
  ## Cut routine into its lines, each with runs of its first sign, and leave empty ones out.
  var
    number = 1 + script[0..<blocks[0].start].count('\n')
    start = blocks[0].start
  for text in script[blocks[0].start..<blocks[0].finish].splitLines:
    var place = start
    while place < start + text.len and script[place] in Whitespace: inc place
    if place < start + text.len:
      result.add LineScript(number: number, text: text, runs: blocks.runsAt(place))
    start += text.len + 1
    inc number



#[ Inspection ]#

proc run(command: string): string =
  ## Run command, and give what it printed; raise where it fails.
  let (output, code) = execCmdEx(command)
  if code != 0:
    raise newException(OSError, "Command failed; got `" & command & "` with:\n" & output)
  output


proc readBlocks(path: string): seq[tuple[symbol: string, blocks: seq[Block]]] =
  ## Read blocks of each function, whose offsets count units of UTF-16.
  for function in parseFile(path):
    var blocks: seq[Block]
    for stretch in function["ranges"]:
      blocks.add (stretch["startOffset"].getInt, stretch["endOffset"].getInt,
        stretch["count"].getInt)
    result.add (function["functionName"].getStr, blocks)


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
  writeFile(folder / "counter.cjs", PROGRAM_COUNTER)
  (result.output, result.code_exit) = execCmdEx("node " & quoteShell(folder / "counter.cjs") &
    " " & quoteShell(path_script) & " " & quoteShell(path_counts) & " </dev/null")
  if not fileExists(path_counts):
    raise newException(OSError, "Script gave no counts; got exit `" & $result.code_exit &
      "` with:\n" & result.output)
  result.build = nameBuild(program, flags, "Node " & run("node --version").strip)

  # Choose routines by name, or each that ran and says something where no name is given.
  let
    script = readFile(path_script)
    units = script.toUnits
  var is_found = newSeq[bool](names.len)
  for (symbol, blocks_units) in readBlocks(path_counts):
    let
      found = symbol.toRoutine(is_script = true)
      routine = found.get(Routine(name: symbol))
      calls = blocks_units[0].runs
    var is_chosen = names.len == 0 and calls > 0 and found.isSome and routine.isShown
    for at, name in names:
      if routine.name != name: continue
      is_chosen = true
      is_found[at] = true
    if not is_chosen: continue
    var blocks: seq[Block]
    for (start, finish, runs) in blocks_units: blocks.add (units[start], units[finish], runs)
    result.routines.add InspectedScript(
      routine: routine, symbol: symbol, calls: calls, lines: script.toLines(blocks))
  for at, name in names:
    if not is_found[at]: result.missing.add name
