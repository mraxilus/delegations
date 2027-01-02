## Answer subcommands of tailor, from its directory: `nim r tools/build.nim <subcommand>`.
##   |------------|-------------------------------------------------------------------------|
##   | Subcommand | Does                                                                    |
##   |------------|-------------------------------------------------------------------------|
##   | page       | build each page into `build/page/` (`tools/page.nim`)                   |
##   | types      | type-check drive in `tools/drive/`, and emit it into `build/drive/`     |
##   | drive      | `types` and `page`, then drive each page in Chromium, and write         |
##   |            | `build/font-faces/written.json`, which `koch drive` judges              |
##   | system     | print packages that subcommands need, one per line                      |
##   |------------|-------------------------------------------------------------------------|
##   Exit: 0 done, 1 finding or failed command, 2 usage error.
##
##   Script imports nothing past standard library, since `koch list-packages` compiles and runs it
##       before any package is restored.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]


const  #  Name files, browser and packages.
  USAGE = "Usage: nim r tools/build.nim <page|types|drive|system>\n"  ## Hold text of usage error.
  PATH_DRIVE = "build" / "drive" / "main.js"  ## Locate drive that `types` emits.
  VARIABLE_CHROMIUM = "TAILOR_CHROMIUM"
    ## Name environment variable that names Chromium to drive; empty fetches Playwright's own.
  SYSTEM = [
    ("libbrotli1", "`koch drive` reads `woff2` font face of page through it"),
    ("nodejs", "runs suites as JavaScript, type-checker and drive"),
  ]
    ## List packages, each with reason (Article II.8); `system` prints names alone.


proc run(command: string, arguments: openArray[string]) =
  ## Run command with arguments from directory of project; raise where it fails.
  let
    process = startProcess(command, args = arguments, options = {poUsePath, poParentStreams})
    code = process.waitForExit
  process.close
  if code != 0: raise newException(OSError, command & " failed; got exit `" & $code & "`.")


proc page() = run("nim", ["r", "--hints:off", "tools/page.nim"])
  ## Build each page.


proc types() = run("npx", ["tsc", "--project", "tsconfig.json"])
  ## Type-check drive and emit it; no browser and no Nim.


proc drive() =
  ## Build pages and drive, then drive them in browser.
  types()
  page()
  if getEnv(VARIABLE_CHROMIUM).len == 0: run("npx", ["playwright", "install", "chromium"])
  run("node", [PATH_DRIVE])


proc main(): int =
  ## Run subcommand that first argument names.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  try:
    case paramStr(1)
    of "page": page()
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
