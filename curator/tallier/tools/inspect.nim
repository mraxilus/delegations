## Print what one routine costs machine: `nim r tools/inspect.nim <program> [routine ...]`.
##   Names no routine: prints table of each that program itself holds, dearest first.
##   Names some: prints for each its counts, its C, and its machine code, line by line.
##     Column of figures says what each line of C ran, and how often each instruction ran.
##   `--flags:"<flags>"` names flags of build, in place of `-d:release`; empty gives plain build.
##   Exit: 0 done, 1 routine with no machine code or failed command, 2 usage error.
##
##   Words here are for person who works on code, so no table holds them (Article XIII.2).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, cmdline, strformat, strutils]

import ../src/tallier/[assemblies, inspections, routines, traces]


const
  USAGE = "Usage: nim r tools/inspect.nim [--flags:\"<flags>\"] <program.nim> [routine ...]\n"
    ## Hold text of usage error.
  OPTION_FLAGS = "--flags:"  ## Open argument that names flags of build.
  WIDTH_COUNT = 9  ## Give columns of one figure.



#[ Tables ]#

func grouped(count: int): string = insertSep($count, ',')
  ## Write count with groups of three digits.


proc printWork(name: string, work: Work) =
  ## Print one row of figures.
  stdout.writeLine &"{name:<24} {work.instructions.grouped:>12} {work.bytes_read.grouped:>12} " &
    &"{work.bytes_written.grouped:>12} {work.floats_one.grouped:>10} " &
    &"{work.floats_many.grouped:>10} {work.instructions_shared.grouped:>10}"


proc printHead(name: string) =
  ## Print names of columns.
  stdout.writeLine &"""{name:<24} {"instructions":>12} {"bytes read":>12} {"written":>12} """ &
    &"""{"one float":>10} {"two, more":>10} {"in library":>10}"""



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

proc main(): int =
  ## Inspect program that arguments name, print what it told, and give exit code.
  var
    program = ""
    names: seq[string]
    flags = FLAGS_DEFAULT
  for argument in commandLineParams():  # Library takes operator `-` for option, so read by hand.
    if argument.startsWith(OPTION_FLAGS): flags = argument[OPTION_FLAGS.len..^1]
    elif program.len == 0: program = argument
    else: names.add argument
  if program.len == 0:
    stderr.write USAGE
    return 2

  # Print build first, since no count holds beyond it.
  let
    inspection = inspect(program, names, flags)
    build = inspection.build
  stdout.writeLine &"Nim {build.nim}, {build.compiler}, {build.flags}, {build.tracer}"
  if names.len == 0:
    printHead("\nroutine")
    for inspected in inspection.routines.sortedByIt(-it.share.whole.instructions):
      printWork(inspected.routine.name & ", " & $inspected.share.calls, inspected.share.whole)
  else:
    for inspected in inspection.routines:
      let share = inspected.share
      printHead("\n" & inspected.routine.name & " of " & inspected.routine.module)
      printWork("  itself", share.own)
      printWork("  with what it calls", share.whole)
      stdout.writeLine &"  calls: {share.calls.grouped}, cheapest {share.least.grouped} and " &
        &"dearest {share.most.grouped} instructions"
      printLinesC(inspected)
      printLinesMachine(inspected)
  for name in inspection.missing:
    stderr.writeLine "No machine code of `" & name & "`: compiler put it inline, or nobody calls " &
      "it. Mark it `{.apart.}` of `tallier/probes`, or check its name."
  if inspection.missing.len > 0: 1 else: 0


when isMainModule: quit(main())
