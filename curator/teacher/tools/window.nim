## Build window of works and drive it: `nim r tools/window.nim <command>`, from project directory.
##
##   |---------|----------------------------------------------------------------------------|
##   | Command | Effect                                                                     |
##   |---------|----------------------------------------------------------------------------|
##   | window  | build SDL3 once, and compile `app/window.nim` to `binaries/works_window`   |
##   | drive   | build that program and `tests/window/suite_window.nim`, and run suite at   |
##   |         | each scale of screen; suite then runs program itself                       |
##   | windows | build same program for Windows, and lay out what person there gets         |
##   |---------|----------------------------------------------------------------------------|
##   Exit: 0 done, 1 build or suite failed, 2 usage error.
##
##   Steps are those of `glazier/builds`, so this program imports package, and build script none.
##     SDL3 comes from its publisher, and lands in `build/sdl3`, which runner caches.
##   Suite runs on screen of its own, so it takes neither pointer nor keyboard from person.
##   Runner starts program of `windows` on Windows itself, by each line of `runs.txt`
##       (GUIDE.md, How to run programs on Windows).
##   Cost: cold tree fetches 16 MB and builds SDL3 in about 40 s on 4 cores, and once more for
##       Windows, in about 1 min.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]

import glazier/builds


const  #  Fix usage, paths, options and scales.
  USAGE = "Usage: nim r tools/window.nim <window|drive|windows>\n"
    ## Hold text printed on usage error.
  PATH_ENTRY = "app" / "window.nim"  ## Hold source of program.
  PATH_PROGRAM = "binaries" / "works_window"  ## Hold program, which root `.gitignore` covers.
  PATH_SUITE = "tests" / "window" / "suite_window.nim"  ## Hold source of its suite.
  PATH_SUITE_BUILT = "build" / "window" / "suite_window"
  PATH_PROGRAM_WINDOWS = "build" / "window" / "works_window.exe"
    ## Hold program for Windows, which folder of person then takes.
  FOLDER_FACES = "build" / "window" / "faces"  ## Hold font faces that program takes into itself.
  FACES = [
    "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSerif-SemiBold.ttf",
    "commit-mono-latin-400-normal.woff2",
  ]
  PATH_RUNS = "build" / "windows" / "runs.txt"  ## Hold runs that runner starts there, one to line.
  README_WINDOWS = """
This program shows one of three pictures that it computes anew in every frame.
The panel beside it lists where the time of a frame goes.

Start teacher.exe. The panel picks a picture, turns its colours and plants faults in its frame.
Keys 1, 2 and 3 pick a picture too, and the wheel turns its colours.
P pauses, U undoes, and Ctrl+O opens a file of settings that the page saved.

Source and page: https://github.com/mraxilus/delegations, curator/teacher
"""  ## Hold text for person who gets folder.
  OPTIONS = ["--hints:off", "-d:release", "-d:teacher.modulus=5"]
    ## Hold options of both; `app/nim.cfg` gives ring its five steps for programs of `app/` alone.
  SECONDS_MOST = 120
    ## Bound one run of suite, which takes 4 s, since window can wait for event that never comes.
    ##   SDL3 hands gentler signal to program as event, so run that waits would outlive it.
  SCALES = ["1", "1.5"]
    ## Hold scales of screen that suite runs at: pixel of layout is one of screen, and is not.
    ##   Suite of glazier runs each other one.


proc compile(source, program: string; options: openArray[string] = []; host = Host.Linux) =
  ## Compile program with window for system, once SDL3 stands.
  prepareSdl3(host)
  fetchFaces(FOLDER_FACES, FACES)
  createDir program.parentDir
  let faces = "-d:works.faces=" & FOLDER_FACES.absolutePath
  run("nim", @["c", "-o:" & program, faces] & @OPTIONS & @options & flagsWindow(host) & source)
  echo program


proc handOver() =
  ## Lay out what person on Windows gets, and say how runner tries it there.
  compile(PATH_ENTRY, PATH_PROGRAM_WINDOWS, host = Host.Windows)
  handWindows(Handed(
    name: "teacher",
    program: PATH_PROGRAM_WINDOWS,
    readme: README_WINDOWS,
    licences: @[("font_faces", FOLDER_FACES / "LICENSE.txt")]
  ))
  writeFile(PATH_RUNS, "--try\n")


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
  of "windows":
    handOver()
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
