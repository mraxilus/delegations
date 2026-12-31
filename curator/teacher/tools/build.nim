## Answer every subcommand of this project: `nim r tools/build.nim <command>`, from project
##     directory.
##
##   |----------|---------------------------------------------------------------------------|
##   | Command  | Effect                                                                    |
##   |----------|---------------------------------------------------------------------------|
##   | page     | build page of works into `build/page/works.html` (`tools/page.nim`)       |
##   | terminal | compile `app/terminal.nim`, in release mode, to `binaries/works`          |
##   | blocks   | compile it once more, to `binaries/works_blocks`, which counts blocks of  |
##   |          | memory and never ships                                                    |
##   | drive    | build page, run its suite and collect what it draws in Chromium, and      |
##   |          | write `build/font-faces/written.json`, which `koch drive` judges          |
##   | measure  | build page, and print time of its frame for each work and fault           |
##   | recount  | build page, and write what its acts cost to `tests/costs_page.nim`        |
##   | system   | print packages that subcommands and suites need, one to line                    |
##   |----------|---------------------------------------------------------------------------|
##   Exit: 0 done, 1 command failed, 2 usage error.
##
##   Subcommands of page run as own program, so this build script imports nothing of project.
##     `koch list-packages` compiles and runs build script before anything is restored.
##   Cost: build script runs from project directory, since every path here is relative to it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]


const  #  Fix usage, options of builds, and system packages.
  USAGE = "Usage: nim r tools/build.nim <page|terminal|blocks|drive|measure|" &
      "recount|" &
      "system>\n"
    ## Hold text printed on usage error.
  PATH_TERMINAL = "binaries" / "works"
    ## Hold binary of terminal program; root `.gitignore` covers it.
  PATH_TERMINAL_BLOCKS = PATH_TERMINAL & "_blocks"  ## Hold binary that counts blocks.
  SYSTEM = [
    ("binutils", "`objdump` and `readelf`, by which inspection of tallier reads program"),
    ("coreutils", "`sha256sum`, which build of page names its output with"),
    ("gcc", "compiles each program"),
    ("libbrotli1", "`koch drive` reads `woff2` font face of page through it"),
    ("nodejs", "runs each suite that is compiled as script"),
    ("unzip", "unpacks Chromium of store, which `drive` runs page in"),
    ("util-linux", "`setpriv`, which stops inspected program once its reader dies"),
    ("valgrind", "`lackey`, under which inspection counts what each routine ran"),
    ("zlib1g-dev", "packs poster of terminal, through glazier, and unpacks it in its suite"),
  ]
    ## Hold packages that subcommands and suites need, each with reason (Article II.8).
    ##   Inspection reads machine code of `gcc` too, and counts calls of script in `nodejs`.
    ##   `system` prints names alone.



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
  of "drive": execCmd("nim r --hints:off tools/page.nim drive")
  of "measure": execCmd("nim r --hints:off tools/page.nim measure")
  of "recount": execCmd("nim r --hints:off tools/page.nim recount")
  of "system":
    for (name, _) in SYSTEM: echo name
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
