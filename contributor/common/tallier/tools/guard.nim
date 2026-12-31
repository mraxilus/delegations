## Write what routines of program cost: `nim r tools/guard.nim <program> <baseline>`.
##   Baseline is module of Nim that test of program imports, and hands to `guard` (`guards.nim`).
##   `--flags:"<flags>"` names flags of build, beside those of `FLAGS_GUARD`.
##   `--chromium:<path>` counts program in page of that browser instead (`guards_page.nim`).
##     `--page:<path>` names built page that it runs in; without it, document is blank.
##     `--script:<path>` names script that runs before each other of page.
##     Flags then stand beside `FLAGS_DEFAULT`, since rest of `FLAGS_GUARD` is for C.
##   Exit: 0 written, 1 failed command or lost baseline, 2 usage error.
##
##   Words here are for person who works on code, so no table holds them (Article XIII.2).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[cmdline, strutils]

import ../src/tallier/[guards, guards_page, inspections]


const  #  Name options of command, and tell how to call it.
  USAGE = "Usage: nim r tools/guard.nim [--flags:\"<flags>\"] " &
      "[--chromium:<path> [--page:<path>] [--script:<path>]] <program.nim> <baseline.nim>\n"
    ## Hold text of usage error.
  OPTION_FLAGS = "--flags:"  ## Open argument that names flags of build.
  OPTION_CHROMIUM = "--chromium:"  ## Open argument that names browser.
  OPTION_PAGE = "--page:"  ## Open argument that names page.
  OPTION_SCRIPT = "--script:"  ## Open argument that names script that runs before those of page.


proc main(): int =
  ## Count program that arguments name, write its baseline, and give exit code.
  var
    paths: seq[string]
    flags = ""
    host = Host()  # Window has size of its default.
    is_bare = false  # Says that option names nothing, as empty variable of shell leaves it.
  for argument in commandLineParams():
    if argument in [OPTION_CHROMIUM, OPTION_PAGE, OPTION_SCRIPT]: is_bare = true
    elif argument.startsWith(OPTION_FLAGS): flags.add " " & argument[OPTION_FLAGS.len..^1]
    elif argument.startsWith(OPTION_CHROMIUM): host.chromium = argument[OPTION_CHROMIUM.len..^1]
    elif argument.startsWith(OPTION_PAGE): host.page = argument[OPTION_PAGE.len..^1]
    elif argument.startsWith(OPTION_SCRIPT): host.script = argument[OPTION_SCRIPT.len..^1]
    else: paths.add argument
  if is_bare or paths.len != 2 or paths[0].startsWith("-") or paths[0] == paths[1] or
      (host.page.len + host.script.len > 0 and host.chromium.len == 0):
    stderr.write USAGE
    return 2

  proc write[C](baseline: BaselineOf[C]) =
    ## Write baseline into file that second path names, and raise where it did not take each byte.
    ##   `writeFile` drops last answer of system, so full disk loses baseline and nothing says so.
    ##     `guard.nim.cfg` has flush raise it.
    let file = open(paths[1], fmWrite)
    defer: file.close
    try:
      file.write baseline.toModule(paths[0])
      file.flushFile
    except IOError as error:
      raise newException(IOError,
        "Baseline must reach its file whole; got " & error.msg & " for `" & paths[1] & "`.")
    stdout.writeLine "Wrote counts of " & $baseline.costs.len & " routines to `" & paths[1] & "`."

  try:
    if host.chromium.len > 0: write takeBaselinePage(paths[0], host, FLAGS_DEFAULT & flags)
    else: write takeBaseline(paths[0], FLAGS_GUARD & flags)
  except OSError, IOError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1


when isMainModule: quit(main())
