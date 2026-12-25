## Tell what one routine costs machine, and which line causes it.
##   Program is built with flags that reader names, and runs once under `lackey` of valgrind.
##     `traces.nim` counts each routine there, and `assemblies.nim` reads its machine code.
##   Each instruction names line of C that made it, so each line shows what it ran.
##     `-g` tells those lines, and changes no instruction that gcc writes.
##   Counts are exact and hold on any run, where time moves with machine beside it.
##     Cost: count finds cause, and is no estimate of time.
##   Counted build is not one that ships, wherever routine is kept apart (`probes.nim`).
##   Rejected: `callgrind`, which counts no bytes, so copy that compiler writes inline is lost.
##   Needs Linux on x86-64, with `objdump` and valgrind.

{.experimental: "strictFuncs".}

import std/[options, os, osproc, strutils, tables]

import ./[assemblies, routines, symbols, traces]


const
  COMPILER = getCurrentCompilerExe()
    ## Locate compiler that builds this, which builds program too.
  FLAGS_DEFAULT* = "-d:release"  ## Name flags of build where reader gives none.


type
  LineC* = object  ## Define one line of C, with instructions that it ran.
    routine*: string  ## Name C function that it stands in, since inlined one has lines too.
    number*: int
    text*: string
    instructions*: int

  LineMachine* = object  ## Define one instruction of routine.
    text*: string
    runs*: int
    places*: seq[Place]
      ## List lines of C that made it, innermost first; last stands in routine itself.

  Inspected* = object  ## Define what one routine cost.
    routine*: Routine
    symbol*: string  ## Give name that compiler wrote.
    share*: Share
    lines_c*: seq[LineC]  ## Hold its body in order, then lines of routines put inline in it.
    lines_machine*: seq[LineMachine]

  Build* = object  ## Define what made counts, so nobody compares counts of two builds.
    nim*, compiler*, flags*, tracer*: string

  Inspection* = object  ## Define what one run of program told.
    build*: Build
    routines*: seq[Inspected]
    missing*: seq[string]
      ## List names that no machine code holds: put inline, never called, or spelled wrong.



#[ Commands ]#

proc run(command: string): string =
  ## Run command, and give what it printed; raise where it fails.
  let (output, code) = execCmdEx(command)
  if code != 0:
    raise newException(OSError, "Command failed; got `" & command & "` with:\n" & output)
  output


proc nameBuild(folder, flags: string): Build =
  ## Name compilers that made program, as program and its compiler tell.
  let compilers = run("readelf -p .comment " & quoteShell(folder / "program"))
  var names: seq[string]
  for line in compilers.splitLines:
    let at = line.find(']')
    if line.strip.startsWith("[") and at > 0: names.add line[at+1..^1].strip
  Build(
    nim: NimVersion,
    compiler: names.join(", "),
    flags: flags,
    tracer: run("valgrind --version").strip,
  )


proc trace(folder: string; symbols: seq[Symbol], code: seq[Instruction]): Trace =
  ## Run program under tracer, and read its trace as it comes, so no file holds it.
  ##   Libraries are bound at start, else first call of each would pay for its search.
  ##   Valgrind runs second half of `a and b` before it knows first one, and would list both.
  ##     `--vex-guest-chase=no` keeps it from that, as callgrind does by itself.
  result = initTrace(symbols, code)
  let process = startProcess(
    "cd " & quoteShell(folder) & " && LD_BIND_NOW=1 valgrind --tool=lackey --trace-mem=yes" &
      " --basic-counts=no --vex-guest-chase=no --log-fd=3 ./program 3>&1 >output 2>&1",
    options = {poEvalCommand},
  )
  defer: process.close
  var
    lines: File
    line = ""
  if not lines.open(process.outputHandle, fmRead):
    raise newException(IOError, "Trace of program must open.")
  while lines.readLine(line): result.read(line)
  let code_exit = process.waitForExit
  if code_exit != 0:
    raise newException(OSError, "Program failed; got exit `" & $code_exit & "` with:\n" &
      readFile(folder / "output"))
  result.finish



#[ Lines ]#

proc disassemble(folder: string; symbols: seq[Symbol], name: string): seq[Instruction] =
  ## Read code of one routine with its lines of C, part that compiler moved away too.
  for symbol in symbols:
    if symbol.name != name and symbol.name != name & SUFFIX_COLD: continue
    result.add run("objdump -dl --inlines --no-show-raw-insn --start-address=" & $symbol.start &
      " --stop-address=" & $symbol.finish & " " & quoteShell(folder / "program"))
      .readAssembly(folder / "cache")


proc joinLines(code: seq[Instruction], runs: seq[int]): seq[LineC] =
  ## Join each line of routine in C with what it ran, then each that ran of others put inline.
  ##   Line of routine itself holds all that it ran, inlined calls too, so its lines sum to `own`.
  var
    counts: OrderedTable[Place, int]
    own: Place
  for index, instruction in code:
    if instruction.places.len == 0: continue
    if own.number == 0: own = instruction.places[^1]  # Function opens at its first instruction.
    for place in instruction.places: counts.mgetOrPut(place, 0) += runs[index]
  if own.number == 0 or not fileExists(own.path): return

  # Take body to its end, which Nim writes as `}` alone at first column.
  var texts: Table[string, seq[string]]
  for place in counts.keys:
    if place.path notin texts: texts[place.path] = readFile(place.path).splitLines
  for number in own.number..texts[own.path].len:
    let
      text = texts[own.path][number-1]
      place = Place(path: own.path, number: number, routine: own.routine)
    result.add LineC(
      routine: own.routine, number: number, text: text, instructions: counts.getOrDefault(place))
    if text == "}": break
  for place, count in counts:
    if place.routine == own.routine or count == 0: continue
    result.add LineC(
      routine: place.routine,
      number: place.number,
      text: texts[place.path][place.number-1],
      instructions: count,
    )



#[ Inspection ]#

proc inspect*(
  program: string; names: openArray[string] = [], flags = FLAGS_DEFAULT
): Inspection =
  ## Build program with flags, run it once, and tell what routines of those names cost.
  ##   Takes each routine that program itself holds, where no name is given.
  ##   Folder of program decides its configuration, as in any build of it.
  let folder = getTempDir() / "tallier_inspect_" & $getCurrentProcessId()
  createDir(folder)
  defer: removeDir(folder)
  discard run(quoteShell(COMPILER) & " c --hints:off --warnings:off " & flags & " --passC:-g" &
    " --nimcache:" & quoteShell(folder / "cache") & " -o:" & quoteShell(folder / "program") &
    " " & quoteShell(program))
  result.build = nameBuild(folder, flags)
  let
    symbols = readFile(folder / "program").readSymbols
    code = run("objdump -d --no-show-raw-insn " & quoteShell(folder / "program")).readAssembly
    trace = folder.trace(symbols, code)

  # Choose routines by name, or by module of program where no name is given.
  let module = program.splitFile.name
  var is_found = newSeq[bool](names.len)
  for index, symbol in symbols:
    if symbol.finish == symbol.start: continue
    if symbol.name.endsWith(SUFFIX_COLD): continue
    let routine = symbol.name.toRoutine.get(Routine(name: symbol.name))
    var is_chosen = names.len == 0 and routine.module == module and trace.share(index).calls > 0
    for at, name in names:
      if routine.name != name: continue
      is_chosen = true
      is_found[at] = true
    if not is_chosen: continue

    # Read its code again with lines of C, which takes long for whole program.
    let lines = folder.disassemble(symbols, symbol.name)
    var
      inspected = Inspected(routine: routine, symbol: symbol.name, share: trace.share(index))
      runs: seq[int]
    for instruction in lines:
      runs.add trace.runs(instruction.address)
      inspected.lines_machine.add LineMachine(
        text: instruction.text, runs: runs[^1], places: instruction.places)
    inspected.lines_c = joinLines(lines, runs)
    result.routines.add inspected
  for at, name in names:
    if not is_found[at]: result.missing.add name
