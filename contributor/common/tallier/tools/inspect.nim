## Print what one routine costs machine: `nim r tools/inspect.nim <program> [routine ...]`.
##   Names no routine: prints table of each that program itself holds, dearest first.
##   Names some: prints for each its counts, its C, and its machine code, line by line.
##     Column of figures says what each line of C ran, and how often each instruction ran.
##   `--script` compiles program for page, and runs it in Node: prints how often each line ran.
##   `--flags:"<flags>"` names flags of build, beside `-d:release`, as `guard.nim` takes them.
##     So `--flags:"--opt:none --checks:on"` gives build with checks and no optimiser.
##   Program gets no input and no arguments, and runs in folder where command does.
##   Exit: 0 done, 1 routine with no machine code or failed command, 2 usage error.
##   Command itself is built for release (`inspect.nim.cfg`), since it reads each instruction.
##
##   Words here are for person who works on code, so no table holds them (Article XIII.2).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, cmdline, strformat, strutils, tables]

import ../src/tallier/[assemblies, inspections, routines, scripts, traces]


const
  USAGE = "Usage: nim r tools/inspect.nim [--script] [--flags:\"<flags>\"] <program.nim> " &
    "[routine ...]\n"
    ## Hold text of usage error.
  OPTION_SCRIPT = "--script"  ## Name argument that asks for script of page.
  OPTION_FLAGS = "--flags:"  ## Open argument that names flags of build.
  WIDTH_COUNT = 9  ## Give columns of one figure.



#[ Tables ]#

func grouped(count: int): string = insertSep($count, ',')
  ## Write count with groups of three digits.


proc printWork(name: string; width: int, work: Work) =
  ## Print one row of figures, after name that takes so many columns.
  stdout.writeLine name.alignLeft(width) & &" {work.instructions.grouped:>13}" &
    &" {work.bytes_read.grouped:>12} {work.bytes_written.grouped:>12}" &
    &" {work.floats_one.grouped:>10} {work.floats_many.grouped:>10}"


proc printHead(name: string; width: int) =
  ## Print names of columns.
  stdout.writeLine name.alignLeft(width) & &""" {"instructions":>13} {"bytes read":>12}""" &
    &""" {"written":>12} {"one float":>10} {"two, more":>10}"""


func title(routine: Routine, language = "C"): string =
  ## Write name of routine with its module, since two modules can share name.
  ##   Routine that C or script can name too stands in no module.
  routine.name & " of " & (if routine.module.len == 0: language else: routine.module)


proc printTable(routines: seq[Inspected]) =
  ## Print row for each routine with what it calls, dearest first.
  var width = 0
  for inspected in routines: width = max(width, inspected.routine.title.len)
  printHead("routine".alignLeft(width) & "calls".align(WIDTH_COUNT), width + WIDTH_COUNT)
  for inspected in routines.sortedByIt(-it.share.whole.instructions):
    printWork(inspected.routine.title.alignLeft(width) &
      inspected.share.calls.grouped.align(WIDTH_COUNT), width + WIDTH_COUNT, inspected.share.whole)



#[ Lines ]#

proc printLinesC(inspected: Inspected) =
  ## Print C of routine, then lines of others that compiler put inline in it.
  var routine = ""
  for line in inspected.lines_c:
    if line.routine != routine:
      routine = line.routine
      stdout.writeLine "\n  C of " & (if line.routine == inspected.lines_c[0].routine: routine
        else: routine & ", put inline")
    let count = if line.instructions == 0: "" else: line.instructions.grouped
    stdout.writeLine count.align(WIDTH_COUNT) & " | " & ($line.number).align(5) & "  " &
      line.text.replace("\t", "  ")


proc printLinesMachine(inspected: Inspected) =
  ## Print machine code with line of C behind each instruction, and pass by what never ran.
  stdout.writeLine "\n  Machine code, with runs of each instruction and its line of C"
  var count_still = 0
  template passBy() =
    ## Say how many instructions in turn never ran.
    if count_still > 0:
      stdout.writeLine "".align(WIDTH_COUNT) & " |        " & $count_still & " that never ran"
      count_still = 0
  for line in inspected.lines_machine:
    if line.runs == 0:
      inc count_still
      continue
    passBy()
    let number = if line.places.len == 0: "" else: $line.places[0].number
    stdout.writeLine line.runs.grouped.align(WIDTH_COUNT) & " | " & number.align(5) & "  " &
      line.text
  passBy()



#[ Command ]#

proc printRoutine(inspected: Inspected) =
  ## Print counts of one routine, its C and its machine code.
  const width = 24  # Holds longest name of row below.
  let share = inspected.share
  stdout.writeLine ""
  if share.calls == 0:
    stdout.writeLine inspected.routine.title & " never ran in this program."
    return
  printHead(inspected.routine.title, width)
  printWork("  itself", width, share.own)
  printWork("  with what it calls", width, share.whole)
  if share.calls_shared > 0: printWork("  of that, in libraries", width, share.shared)
  if share.calls_allocator > 0: printWork("  of that, in allocator", width, share.allocator)
  stdout.writeLine &"  calls: {share.calls.grouped}, cheapest {share.least.grouped} and " &
    &"dearest {share.most.grouped} instructions"
  var results: seq[string]
  for kind, count in share.own.arithmetics:
    if count > 0: results.add count.grouped & " " & ($kind).toLowerAscii
  if results.len > 0: stdout.writeLine "  results of itself: " & results.join(", ")
  printLinesC(inspected)
  printLinesMachine(inspected)


proc printEnd(code_exit: int, output: string) =
  ## Print how program ended, where it ended with error.
  if code_exit != 0:
    stdout.writeLine "Program ended with exit `" & $code_exit & "`, and printed:\n" &
      output.strip.indent(2)


proc printMissing(names: seq[string], reason: string): int =
  ## Print each name that program holds no routine of, and give exit code.
  for name in names:
    stderr.writeLine "No code of `" & name & "`: " & reason & ", or its name is spelled otherwise."
  if names.len > 0: 1 else: 0


proc printScript(inspection: InspectionScript, has_names: bool): int =
  ## Print how often each routine of script ran, or each line of those named, and give exit code.
  let build = inspection.build
  stdout.writeLine &"Nim {build.nim}, {build.flags}, {build.tracer}"
  printEnd(inspection.code_exit, inspection.output)
  var
    width = WIDTH_COUNT
    counts: CountTable[string]
  for inspected in inspection.routines:
    counts.inc inspected.routine.title("script")
    width = max(width, inspected.calls.grouped.len)
    for line in inspected.lines: width = max(width, line.runs.grouped.len)
  for inspected in inspection.routines.sortedByIt(-it.calls):
    let
      title = inspected.routine.title("script")
      name = if counts[title] > 1: title & " (" & inspected.symbol & ")" else: title
    if not has_names:
      stdout.writeLine inspected.calls.grouped.align(width) & "  " & name
      continue
    stdout.writeLine "\n" & name & ", calls: " & inspected.calls.grouped
    for line in inspected.lines:
      stdout.writeLine line.runs.grouped.align(width) & " | " &
        ($line.number).align(5) & "  " & line.text
  printMissing(inspection.missing, "compiler left it out, since nobody calls it")


proc printInspection(inspection: Inspection, has_names: bool): int =
  ## Print what program told, and give exit code.
  ##   Build stands first, since no count holds beyond it.
  let build = inspection.build
  stdout.writeLine &"Nim {build.nim}, {build.compiler}, {build.flags}, {build.tracer}"
  printEnd(inspection.code_exit, inspection.output)
  if inspection.has_other_stack:
    stdout.writeLine "Program ran on second stack, as thread has. Counts of routine itself hold, " &
      "but those with what it calls take in what other thread did meanwhile."
  if has_names:
    for inspected in inspection.routines: printRoutine(inspected)
  else:
    stdout.writeLine ""
    printTable(inspection.routines)
  printMissing(inspection.missing, "compiler put it inline, or nobody calls it, so mark it " &
    "`{.apart.}` of `tallier/probes`")


proc main(): int =
  ## Inspect program that arguments name, print what it told, and give exit code.
  var
    program = ""
    names: seq[string]
    flags = FLAGS_DEFAULT
    is_script = false
  for argument in commandLineParams():  # Library takes operator `-` for option, so read by hand.
    if argument.startsWith(OPTION_FLAGS): flags.add " " & argument[OPTION_FLAGS.len..^1]
    elif argument == OPTION_SCRIPT and program.len == 0: is_script = true
    elif program.len > 0: names.add argument
    elif argument.startsWith("-"): break
    else: program = argument
  if program.len == 0:
    stderr.write USAGE
    return 2
  try:
    if is_script: printScript(inspectScript(program, names, flags), has_names = names.len > 0)
    else: printInspection(inspect(program, names, flags), has_names = names.len > 0)
  except OSError, IOError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    1


when isMainModule: quit(main())
