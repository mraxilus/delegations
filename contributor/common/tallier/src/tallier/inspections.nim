## Tell what one routine costs machine, and which line causes it.
##   Program is built with flags that reader names, and runs once under `lackey` of valgrind.
##     `traces.nim` counts each routine there, and `assemblies.nim` reads its machine code.
##   Each instruction names line of C that made it, so each line shows what it ran.
##     Debug data tells those lines, and changes no instruction that gcc writes.
##     Nim drops flag whose text stands in other flag, as `-g` does in `-fno-guess-...`.
##       So flag names format of that data too.
##     Nim can name lines of its own in their place, as `--debugger:native` has it, so that is off.
##   Counts are exact and hold on any run, where time moves with machine beside it.
##     Cost: count finds cause, and is no estimate of time.
##   Counted build is not one that ships, wherever routine is kept apart (`probes.nim`).
##   Rejected: `callgrind`, which counts no bytes, so copy that compiler writes inline is lost.
##   Needs Linux on x86-64, with `objdump` and valgrind.

{.experimental: "strictFuncs".}

import std/[options, os, osproc, posix, sequtils, strutils, tables]

import ./[allocators, assemblies, routines, symbols, traces]


const
  BYTES_PIPE = 1 shl 20
    ## Bound pipe that carries trace, by most that Linux gives program of any person.
    ##   At its first 65,536 bytes, valgrind filled it within one rest of reader, and waited.
  COMPILER = getCurrentCompilerExe()
    ## Locate compiler that builds this, which builds program too.
  DIGITS_PROCESS = 7
    ## Give width of largest id of process that Linux gives on 64 bits, i.e. 4,194,303.
  FLAGS_DEFAULT* = "-d:release"  ## Name flags of build where reader gives none.
  NAME_TRACE* = "trace"
    ## Name pipe that carries trace, in folder of inspection.
    ##   Reached by `test_inspections.nim`, as are two below, to run script with no program.
  MARK_END* = "E "  ## Open last line of trace, which gives exit code of program.
  MS_REST = 1  ## Bound rest of reader by shortest one; last line waits so long at most.
  SCRIPT_TRACE* = """
exec 3>"$1/trace"
env --default-signal LD_BIND_NOW=1 valgrind --tool=lackey --vgdb=no --trace-mem=yes \
  --basic-counts=no --vex-guest-chase=no --child-silent-after-fork=yes --log-file="$1/trace" \
  "$1/program" 3>&- >"$1/output" 2>&1 &
trap 'rm -rf "$1"; kill -9 $!; exit 1' TERM
wait $!
code=$?
trap - TERM
echo "E $code" >&3
"""
    ## Hold script of shell that runs program, whose folder is its first argument.
    ##   Shell takes `TERM` as inspection dies, also where it was killed, and then stops program.
    ##   It writes last line itself, since process that program left can hold pipe open.
    ##     From then on folder belongs to inspection, so signal removes it no more.
    ##   Program runs behind shell, which gives it no input, and closes pipe that it needs not see.
    ##     Shell has it ignore signals of keyboard too, so `env` puts them back.
    ##   Libraries are bound at start, else first call of each would pay for its search.
    ##   Nobody debugs program, so `--vgdb=no` keeps valgrind from pipes that killed one leaves.
    ##   Valgrind runs second half of `a and b` before it knows first one, and would list both.
    ##     `--vex-guest-chase=no` keeps it from that, as callgrind does by itself.
    ##   Child that program makes runs in its trace until it becomes other program, but silent.


let F_SETPIPE_SZ {.header: "<fcntl.h>", importc.}: cint
  ## Name command of system that sizes pipe, which library of Nim lacks.


type
  LineC* = object  ## Define one line of C, with instructions that it ran.
    routine*: string  ## Name C function that it stands in, since inlined one has lines too.
    path*: string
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
    is_apart*: bool  ## Say that its source marks it so (`probes.nim`).
    share*: Share
    lines_c*: seq[LineC]  ## Hold its body in order, then lines of routines put inline in it.
    lines_machine*: seq[LineMachine]

  Build* = object  ## Define what made counts, so nobody compares counts of two builds.
    nim*, compiler*, flags*, tracer*: string
    commit*: string
      ## Name commit of program, with `+` where its repository holds changes; empty outside git.

  Inspection* = object  ## Define what one run of program told.
    build*: Build
    routines*: seq[Inspected]
    has_other_stack*: bool
      ## Say that program ran on second stack, as thread has.
      ##   Then `own` of each routine holds, but `whole` takes in what other thread did meanwhile.
    code_exit*: int  ## Give exit code of program, whose counts reach to its end in any case.
    output*: string  ## Hold what program printed.
    missing*: seq[string]
      ## List names that no machine code holds: put inline, never called, or spelled wrong.
    strays*: seq[string]
      ## List routines of allocator whose body ran inside other routine, with name of that one.
      ##   Counts of that one then hold work of allocator, and its calls into it are lost.



#[ Commands ]#

proc run*(command: string): string =
  ## Run command, and give what it printed; raise where it fails.
  ##   Reached by `scripts.nim`.
  let (output, code) = execCmdEx(command)
  if code != 0:
    raise newException(OSError, "Command failed; got `" & command & "` with:\n" & output)
  output


proc readCommit(folder: string): string =
  ## Read commit that folder stands at, empty where git knows none.
  let (commit, code) = execCmdEx("git -C " & quoteShell(folder) & " rev-parse HEAD")
  if code != 0: return ""
  let changes = execCmdEx("git -C " & quoteShell(folder) & " status --porcelain").output
  commit.strip & (if changes.len > 0: "+" else: "")


proc nameBuild*(program, flags, tracer: string; compiler = ""): Build =
  ## Name what made program that stands at path, and what counted it.
  ##   Reached by `scripts.nim`, whose program has no compiler of C.
  Build(
    nim: NimVersion,
    compiler: compiler,
    flags: flags,
    tracer: tracer,
    commit: readCommit(program.absolutePath.parentDir),
  )


proc nameCompiler(folder: string): string =
  ## Name each compiler of C whose code stands in program, as program itself tells.
  var names: seq[string]
  for line in run("readelf -p .comment " & quoteShell(folder / "program")).splitLines:
    let at = line.find(']')
    if line.strip.startsWith("[") and at > 0: names.add line[at+1..^1].strip
  names.join(", ")


iterator linesRested*(path: string, room: var string): Slice[int] =
  ## Read pipe with name into room, and give place of each line there; rest between reads.
  ##   Reached by `test_inspections.nim`, which gives it small room.
  ##   Valgrind writes each line alone, and each write wakes reader that waits on pipe.
  ##     So reader waits by time instead, where pipe held less than half of its room.
  let pipe = posix.open(cstring(path), O_RDONLY)
  defer: discard posix.close(pipe)
  discard fcntl(pipe, F_SETPIPE_SZ, cint(BYTES_PIPE))  # Trace comes without this too, but later.
  var held = 0  # Bytes of last line, whose end comes with next read.
  while true:
    doAssert held < room.len, "Room must hold longest line; got `" & $room.len & "` bytes."
    let count = posix.read(pipe, addr room[held], room.len - held)
    if count <= 0: break
    var start = 0
    while true:
      let finish = room.find('\n', start, held + count - 1)
      if finish < 0: break
      yield start..<finish
      start = finish + 1
    held = held + count - start
    if held > 0: moveMem(addr room[0], addr room[start], held)
    if count < room.len div 2: sleep(MS_REST)


proc trace(
  folder: string; symbols: seq[Symbol], code: seq[Instruction]
): tuple[trace: Trace, code_exit: int] =
  ## Run program under tracer, and read its trace as it comes, so no disk holds it.
  ##   Pipe with name carries trace, and program never holds it, so what it starts cannot either.
  result.trace = initTrace(symbols, code)
  discard run("mkfifo " & quoteShell(folder / NAME_TRACE))
  let process = startProcess(
    "setpriv", args = ["--pdeathsig", "TERM", "sh", "-c", SCRIPT_TRACE, "sh", folder],
    options = {poUsePath})
  defer:
    process.terminate  # Shell that still runs stops program then.
    discard process.waitForExit
    process.close
  var
    room = newString(BYTES_PIPE)
    has_ended = false
  for line in linesRested(folder / NAME_TRACE, room):
    has_ended = room.continuesWith(MARK_END, line.a)
    if has_ended:
      result.code_exit = parseInt(room[line.a+MARK_END.len..line.b])
      break
    result.trace.read(room.toOpenArray(line.a, line.b))
  if not has_ended:
    raise newException(OSError, "Trace must hold exit code of program; shell that runs it died.")
  if not result.trace.isStarted:
    raise newException(OSError, "Program did not start; got exit `" & $result.code_exit &
      "` with:\n" & readFile(folder / "output"))
  result.trace.finish



#[ Lines ]#

func isOpening(line: string): bool =
  ## Tell whether line of C opens function, which Nim writes at first column.
  line.len > 0 and line[0] notin Whitespace + {'#', '}'} and line.endsWith("{")


proc joinLines(code: seq[Instruction], runs: seq[int]): seq[LineC] =
  ## Join each line of routine in C with what it ran, then each that ran of others put inline.
  ##   Line of routine itself holds all that it ran, inlined calls too, so its lines sum to `own`.
  ##     Routine can be inline in itself, and only its outermost place counts there.
  var
    counts: Table[int, int]  # By number of line of routine itself.
    counts_inline: OrderedTable[Place, int]
    own: Place
    lines: seq[LineC]
  for index, instruction in code:
    if instruction.places.len == 0: continue
    if own.number == 0: own = instruction.places[^1]
    counts.mgetOrPut(instruction.places[^1].number, 0) += runs[index]
    for at, place in instruction.places[0..^2]:
      if place.routine == instruction.places[^1].routine: continue
      if place notin instruction.places[0..<at]: counts_inline.mgetOrPut(place, 0) += runs[index]
  if own.number == 0: return

  # Go back to line that opens body, since first instruction can stand further down in it.
  var texts: Table[string, seq[string]]
  proc textAt(path: string, number: int): string =
    ## Read line of C, and hold its file for next one.
    if path notin texts: texts[path] = readFile(path).splitLines
    texts[path][number-1]
  var number = own.number
  while number > 1 and not textAt(own.path, number).isOpening: dec number

  # Take body to its end, which Nim writes as `}` alone at first column.
  proc addLine(place: Place, count: int) =
    ## Add line of C that place names.
    lines.add LineC(
      routine: place.routine,
      path: place.path,
      number: place.number,
      text: textAt(place.path, place.number),
      instructions: count,
    )
  own.number = number
  while own.number <= texts[own.path].len:
    addLine(own, counts.getOrDefault(own.number))
    counts.del own.number
    if lines[^1].text == "}": break
    inc own.number

  # Add line outside body, as compiler gives to some destructor, then each routine put inline.
  for number, count in counts:
    if count > 0: addLine(Place(path: own.path, number: number, routine: own.routine), count)
  var routines: seq[string]
  for place in counts_inline.keys:
    if place.routine notin routines: routines.add place.routine
  for routine in routines:
    for place, count in counts_inline:
      if place.routine == routine and count > 0: addLine(place, count)
  lines



#[ Inspection ]#

func namesStray(trace: Trace; symbols: seq[Symbol], code: seq[Instruction]): seq[string] =
  ## Name each routine of allocator whose body ran inside routine that is none.
  ##   Header for C file of runtime keeps each out (`allocators.nim`), so others stay unseen here.
  ##     One that runtime declares inline is such one, since each program holds it so.
  for instruction in code:
    if instruction.places.len < 2 or trace.runs(instruction.address) == 0: continue
    let index = symbols.find(instruction.address)
    if index.isNone: continue
    let owner = symbols[symbols.findOwner(index.get)].name
    if owner.isAllocator: continue
    for place in instruction.places[0..^2]:
      if not place.routine.isWeak: continue
      let names = [place.routine, owner].mapIt(it.toRoutine.get(Routine(name: it)).name)
      if names.join("` in `") notin result: result.add names.join("` in `")


func nameFolder*(id: Natural): string =
  ## Name folder of inspection that process of that id runs, by one length for each id.
  ##   Reached by `test_inspections.nim`, which looks for folder of command that it kills.
  ##   Path of program stands above its stack, so one digit more can move stack.
  ##     C library then copies bytes in other steps, and counts of its work move too.
  "tallier_inspect_" & ($id).align(DIGITS_PROCESS, '0')


proc inspect*(
  program: string; names: openArray[string] = [], flags = FLAGS_DEFAULT, header_system = ""
): Inspection =
  ## Build program with flags, run it once, and tell what routines of those names cost.
  ##   Takes each routine that ran, where no name is given, but those of runtime and of C.
  ##     It takes each marked one in any case, also where it never ran.
  ##   Folder of program decides its configuration, as in any build of it.
  ##   Program gets no arguments and no input, and runs in folder of caller.
  ##   C file of runtime takes in `header_system`, which `guards.nim` gives and no reader needs.
  ##     Nim takes options of one module by its name, as `system` here.
  ##     Linker builds that file no second time then, as it else does with `-d:lto`.
  ##       It sees whole program, and put weak routine inline (review, 2027-01-01).
  let folder = getTempDir() / nameFolder(getCurrentProcessId())
  createDir(folder)
  defer: removeDir(folder)
  var flags_system = ""
  if header_system.len > 0:
    let path = folder / "system.h"  # Here it goes with folder, also where guard is killed.
    writeFile(path, header_system)
    flags_system = " --system.always:" & quoteShell("-fno-lto -include " & quoteShell(path))
  discard run(quoteShell(COMPILER) & " c --hints:off --warnings:off " & flags & flags_system &
    " --lineDir:off --passC:-gdwarf-5 --nimcache:" & quoteShell(folder / "cache") & " -o:" &
    quoteShell(folder / "program") & " " & quoteShell(program))
  result.build = nameBuild(
    program, flags, run("valgrind --version").strip, compiler = nameCompiler(folder))
  let
    symbols = readFile(folder / "program").readSymbols
    code = run("objdump -dl --inlines --no-show-raw-insn " & quoteShell(folder / "program"))
      .readAssembly(folder / "cache")
    (trace, code_exit) = folder.trace(symbols, code)
  result.code_exit = code_exit
  result.has_other_stack = trace.isOnOtherStack
  result.output = readFile(folder / "output")
  result.strays = trace.namesStray(symbols, code)

  # Choose routines by name, or each that ran and says something where no name is given.
  var
    is_found = newSeq[bool](names.len)
    parts: Table[int, seq[Instruction]]  # Code of each chosen routine, by index of symbol.
  for index, symbol in symbols:
    if symbol.finish == symbol.start or symbols.findOwner(index) != index: continue
    let routine = symbol.name.toRoutine.get(Routine(name: symbol.name))
    var is_chosen = names.len == 0 and (symbol.is_apart or
      (trace.share(index).calls > 0 and routine.isShown and routine.module.len > 0))
    for at, name in names:
      if routine.name != name: continue
      is_chosen = true
      is_found[at] = true
    if not is_chosen: continue
    parts[index] = @[]
    result.routines.add Inspected(
      routine: routine,
      symbol: symbol.name,
      is_apart: symbol.is_apart,
      share: trace.share(index),
    )
  for instruction in code:
    let index = symbols.find(instruction.address)
    if index.isNone: continue
    parts.withValue(symbols.findOwner(index.get), part): part[].add instruction

  # Join code of each routine with runs, in order in which routines were chosen.
  var at_routine = 0
  for index in 0..<symbols.len:
    if index notin parts: continue
    var runs: seq[int]
    for instruction in parts[index]:
      runs.add trace.runs(instruction.address)
      result.routines[at_routine].lines_machine.add LineMachine(
        text: instruction.text, runs: runs[^1], places: instruction.places)
    result.routines[at_routine].lines_c = joinLines(parts[index], runs)
    inc at_routine
  for at, name in names:
    if not is_found[at]: result.missing.add name
