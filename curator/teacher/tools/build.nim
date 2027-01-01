## Answer every subcommand of this project: `nim r tools/build.nim <command>`, from project
##     directory.
##
##   |----------------|--------------------------------------------------------------------------|
##   | Command        | Effect                                                                   |
##   |----------------|--------------------------------------------------------------------------|
##   | page           | build page of works into `build/page/works.html` (`tools/page.nim`)      |
##   | terminal       | compile `app/terminal.nim`, in release mode, to `binaries/works`         |
##   | blocks         | compile it once more, to `binaries/works_blocks`, which counts blocks of |
##   |                | memory and never ships                                                   |
##   | window         | compile `app/window.nim` to `binaries/works_window` (`tools/window.nim`) |
##   | windows        | build program of `app/window.nim` for person on Windows                  |
##   | drive          | build page, run its suite and collect what it draws in Chromium, and     |
##   |                | write `build/font-faces/written.json`, which `koch drive` judges         |
##   |                | then do same for program of `app/window.nim`, on screen of its own       |
##   | measure        | build page, and print time of its frame for each work and fault          |
##   | recount        | build page, and write what its acts cost to `tests/costs_page.nim`       |
##   | system         | print packages that subcommands and suites need, one to line             |
##   | system-windows | print those that SDL3 and its program for Windows need beside them       |
##   |----------------|--------------------------------------------------------------------------|
##   Exit: 0 done, 1 command failed, 2 usage error.
##
##   Subcommands of page run as own program, so this build script imports nothing of project.
##     Those of window do so too (`tools/window.nim`).
##     `koch list-packages` compiles and runs build script before anything is restored.
##   Cost: build script runs from project directory, since every path here is relative to it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]


const  #  Fix usage, options of builds, and system packages.
  USAGE = "Usage: nim r tools/build.nim <page|terminal|blocks|drive|measure|" &
      "recount|" &
      "window|" &
      "windows|system-windows|" &
      "system>\n"
    ## Hold text printed on usage error.
  PATH_TERMINAL = "binaries" / "works"
    ## Hold binary of terminal program; root `.gitignore` covers it.
  PATH_TERMINAL_BLOCKS = PATH_TERMINAL & "_blocks"  ## Hold binary that counts blocks.
  SYSTEM = [
    ("binutils", "`objdump` and `readelf`, by which inspection of tallier reads program"),
    ("cmake", "configures and builds SDL3, and unpacks its archive"),
    ("coreutils", "`sha256sum`, which build of page names its output with"),
    ("curl", "fetches archive of SDL3"),
    ("gcc", "compiles each program"),
    ("libbrotli1", "`koch drive` reads `woff2` font face of page through it"),
    ("libgl-dev", "headers of OpenGL, in which SDL3 opens window, and library that it links"),
    ("libgl1-mesa-dri", "OpenGL in software, for window of SDL3 on machine with no card"),
    ("libx11-dev", "headers of X11, from which SDL3 opens its window"),
    ("libxcursor-dev", "headers by which SDL3 takes pointer of theme that person chose"),
    ("libxext-dev", "headers of extensions of X11 that SDL3 asks for"),
    ("libxfixes-dev", "headers by which SDL3 hears of text that other program copied"),
    ("libxi-dev", "headers by which SDL3 takes fingers"),
    ("libxrandr-dev", "headers by which SDL3 tells one screen from next one"),
    ("make", "runs build of SDL3 that `cmake` configured"),
    ("nodejs", "runs each suite that is compiled as script"),
    ("unzip", "unpacks Chromium of store, which `drive` runs page in"),
    ("util-linux", "`setpriv`, which stops inspected program once its reader dies"),
    ("valgrind", "`lackey`, under which inspection counts what each routine ran"),
    ("xdotool", "presses key of board, as person does, in suite of `app/window.nim`"),
    ("xvfb", "screen of its own for suite of `app/window.nim`"),
    ("zlib1g-dev", "packs poster of terminal, through glazier, and unpacks it in its suite"),
  ]
    ## Hold packages that subcommands and suites need, each with reason (Article II.8).
    ##   Those of SDL3 are `PACKAGES` of `glazier/builds`, which script that imports nothing copies.
    ##   Inspection reads machine code of `gcc` too, and counts calls of script in `nodejs`.
    ##   `system` prints names alone.
  SYSTEM_WINDOWS = [  # For SDL3, and for what stands on it.
    ("g++-mingw-w64-x86-64-posix", "compiles SDL3 and program for Windows"),
    ("libz-mingw-w64-dev", "gives licence of zlib, which glazier lays beside program"),
  ]
    ## Hold packages that `windows` needs beside those above, which runner installs there alone.



#[ Subcommands ]#

proc compileTerminal(path: string, options = ""): int =
  ## Compile terminal program in release mode to path; exit code of compiler.
  ##   `app/nim.cfg` gives ring its five steps.
  result = execCmd("nim c --hints:off -d:release " & options & " -o:" & quoteShell(path) &
      " app/terminal.nim")
  if result == 0: echo path


proc main(): int =
  ## Dispatch command named as first argument.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  case paramStr(1)
  of "page": execCmd("nim r --hints:off tools/page.nim page")
  of "terminal": compileTerminal(PATH_TERMINAL)
  of "blocks": compileTerminal(PATH_TERMINAL_BLOCKS, "-d:useMalloc")
  of "drive": max([
    execCmd("nim r --hints:off tools/page.nim drive"),
    execCmd("nim r --hints:off tools/window.nim drive"),
  ])
  of "measure": execCmd("nim r --hints:off tools/page.nim measure")
  of "recount": execCmd("nim r --hints:off tools/page.nim recount")
  of "window": execCmd("nim r --hints:off tools/window.nim window")
  of "windows": execCmd("nim r --hints:off tools/window.nim windows")
  of "system":
    for (name, _) in SYSTEM: echo name
    0
  of "system-windows":
    for (name, _) in SYSTEM_WINDOWS: echo name
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
