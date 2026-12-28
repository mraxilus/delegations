## Run one verb of tallier's own, from directory of project: `nim r tools/build.nim <verb>`.
##   |--------|------------------------------------------------------------------------------|
##   | Verb   | Does                                                                         |
##   |--------|------------------------------------------------------------------------------|
##   | types  | type-check drive in `tools/drive/`, and emit it into `build/drive/`          |
##   | drive  | `types`, then compile page of `tests/programs/page.nim`, and drive it in     |
##   |        | Chromium: frames, elements, scripts, and what stands again once tally stops; |
##   |        | then run suite of guard that counts page. Playwright fetches its Chromium    |
##   |        | first, where `TALLIER_CHROMIUM` names none                                   |
##   | system | print packages that suites and drive need, one per line                      |
##   |--------|------------------------------------------------------------------------------|
##   Exit: 0 done, 1 finding or failed command, 2 usage error.
##
##   Driver imports nothing past standard library, since `koch list-packages` compiles and runs it
##       before any package is restored.
##   Project builds no page for reader, so `koch drive` judges no font faces here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, strutils]


const  #  Name files, browser and packages.
  USAGE = "Usage: nim r tools/build.nim <types|drive|system>\n"  ## Hold text of usage error.
  PATH_PAGE = "tests" / "programs" / "page.nim"  ## Locate program that browser runs.
  PATH_SCRIPT = "build" / "page.js"  ## Locate script that it compiles to.
  PATH_DRIVE = "build" / "drive" / "main.js"  ## Locate drive that `types` emits.
  PATH_SUITE = "tests" / "browser" / "suite_guards_page.nim"
    ## Locate suite that starts browser of its own for each count.
  PATH_SUITE_BUILT = "build" / "suite_guards_page"  ## Locate program that it compiles to.
  VARIABLE_CHROMIUM = "TALLIER_CHROMIUM"
    ## Name environment variable that names Chromium to drive; empty fetches Playwright's own.
  SYSTEM = [
    ("binutils", "`nm`, `objdump` and `readelf`, by which suites and inspection read program"),
    ("gcc", "C compiler of each suite; its linker takes `--wrap`, which counts rest on"),
    ("nodejs", "runs suites of page, type-checker and drive"),
    ("util-linux", "`setpriv`, which has program and browser of inspection end with it"),
    ("valgrind", "DHAT and callgrind, which suites hold counts to, and `lackey` of inspection"),
  ]
    ## List packages, each with reason (Article II.8); `system` prints names alone.


proc run(command: string, arguments: openArray[string]) =
  ## Run command with arguments from directory of project; raise where it fails.
  let
    process = startProcess(command, args = arguments, options = {poUsePath, poParentStreams})
    code = process.waitForExit
  process.close
  if code != 0: raise newException(OSError, command & " failed; got exit `" & $code & "`.")


proc types() = run("npx", ["tsc", "--project", "tsconfig.json"])
  ## Type-check drive and emit it; no browser and no Nim.


proc drive() =
  ## Compile page on compiler on PATH, which koch sets to pin, then drive it in browser.
  types()
  var chromium = getEnv(VARIABLE_CHROMIUM)
  if chromium.len == 0:
    run("npx", ["playwright", "install", "chromium"])
    chromium = execProcess("node", args = [
      "-p", "require('@playwright/test').chromium.executablePath()"], options = {poUsePath}).strip
  createDir(PATH_SCRIPT.parentDir)
  run("nim", ["js", "--hints:off", "-d:release", "-o:" & PATH_SCRIPT, PATH_PAGE])
  run("node", [PATH_DRIVE, PATH_SCRIPT])
  run("nim", ["c", "-r", "--hints:off", "-o:" & PATH_SUITE_BUILT, PATH_SUITE, chromium])


proc main(): int =
  ## Run verb that first argument names.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  try:
    case paramStr(1)
    of "types": types()
    of "drive": drive()
    of "system":
      for (package, _) in SYSTEM: echo package
    else:
      stderr.write USAGE
      return 2
  except CatchableError as error:
    stderr.write error.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
