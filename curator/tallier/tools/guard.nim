## Write what routines of program cost: `nim r tools/guard.nim <program> <baseline>`.
##   Baseline is module of Nim that test of program imports, and hands to `guard` (`guards.nim`).
##   `--flags:"<flags>"` names flags of build, beside those of `FLAGS_GUARD`.
##   Exit: 0 written, 1 failed command, 2 usage error.
##
##   Words here are for person who works on code, so no table holds them (Article XIII.2).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[cmdline, strutils]

import ../src/tallier/guards


const
  USAGE = "Usage: nim r tools/guard.nim [--flags:\"<flags>\"] <program.nim> <baseline.nim>\n"
    ## Hold text of usage error.
  OPTION_FLAGS = "--flags:"  ## Open argument that names flags of build.


proc main(): int =
  ## Count program that arguments name, write its baseline, and give exit code.
  var
    paths: seq[string]
    flags = FLAGS_GUARD
  for argument in commandLineParams():
    if argument.startsWith(OPTION_FLAGS): flags.add " " & argument[OPTION_FLAGS.len..^1]
    else: paths.add argument
  if paths.len != 2 or paths[0].startsWith("-") or paths[0] == paths[1]:
    stderr.write USAGE
    return 2
  try:
    let baseline = takeBaseline(paths[0], flags)
    writeFile(paths[1], baseline.toModule(paths[0]))
    stdout.writeLine "Wrote counts of " & $baseline.costs.len & " routines to `" & paths[1] & "`."
  except OSError, IOError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule: quit(main())
