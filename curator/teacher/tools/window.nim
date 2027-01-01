## Build window of works and drive it: `nim r tools/window.nim <command>`, from project directory.
##
##   |---------|----------------------------------------------------------------------------|
##   | Command | Effect                                                                     |
##   |---------|----------------------------------------------------------------------------|
##   | window  | build SDL3 once, and compile `app/window.nim` to `binaries/works_window`   |
##   | drive   | build that program and `tests/window/suite_window.nim`, and run suite at   |
##   |         | each scale of screen; suite then runs program itself                       |
##   |---------|----------------------------------------------------------------------------|
##   Exit: 0 done, 1 build or suite failed, 2 usage error.
##
##   Steps are those of `glazier/builds`, so this program imports package, and build script none.
##     SDL3 comes from its publisher, and lands in `build/sdl3`, which runner caches.
##   Suite runs on screen of its own, so it takes neither pointer nor keyboard from person.
##   Cost: cold tree fetches 16 MB and builds SDL3 in about 40 s on 4 cores.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]

import glazier/builds


const  #  Fix usage, paths, options and scales.
  USAGE = "Usage: nim r tools/window.nim <window|drive>\n"  ## Hold text printed on usage error.
  PATH_ENTRY = "app" / "window.nim"  ## Hold source of program.
  PATH_PROGRAM = "binaries" / "works_window"  ## Hold program, which root `.gitignore` covers.
  PATH_SUITE = "tests" / "window" / "suite_window.nim"  ## Hold source of its suite.
  PATH_SUITE_BUILT = "build" / "window" / "suite_window"
  OPTIONS = ["--hints:off", "-d:release", "-d:teacher.modulus=5"]
    ## Hold options of both; `app/nim.cfg` gives ring its five steps for programs of `app/` alone.
  SECONDS_MOST = 120
    ## Bound one run of suite, which takes 4 s, since window can wait for event that never comes.
    ##   SDL3 hands gentler signal to program as event, so run that waits would outlive it.
  SCALES = ["1", "1.5"]
    ## Hold scales of screen that suite runs at: pixel of layout is one of screen, and is not.
    ##   Suite of glazier runs each other one.


proc compile(source, program: string, options: openArray[string] = []) =
  ## Compile program with window, once SDL3 stands.
  prepareSdl3(Host.Linux)
  createDir program.parentDir
  run("nim", @["c", "-o:" & program] & @OPTIONS & @options & flagsWindow(Host.Linux) & source)
  echo program


proc drive(): int =
  ## Build program and its suite, and run suite on screen of each scale; count runs that failed.
  compile(PATH_ENTRY, PATH_PROGRAM)
  compile(PATH_SUITE, PATH_SUITE_BUILT, ["-d:testing"])
  for scale in SCALES:
    echo "Window at scale ", scale, ":"
    let command = commandWindow(
      Host.Linux, PATH_SUITE_BUILT, [], scale,
      ["TEACHER_SCALE=" & scale, "TEACHER_WINDOW=" & PATH_PROGRAM],
    )
    if execCmd("timeout --signal=KILL " & $SECONDS_MOST & " " & command) != 0: inc result
  if result > 0: stderr.writeLine "Suite of window should pass; got " & $result & " failed runs."


proc main(): int =
  ## Dispatch command named as first argument.
  case (if paramCount() == 1: paramStr(1) else: "")
  of "window":
    compile(PATH_ENTRY, PATH_PROGRAM)
    0
  of "drive": min(drive(), 1)
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
