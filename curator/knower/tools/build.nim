## Answer every subcommand of this project: `nim r tools/build.nim <command>`, from project
##     directory.
##
##   |---------|---------------------------------------------------------------------------|
##   | Command | Effect                                                                    |
##   |---------|---------------------------------------------------------------------------|
##   | page    | build page of forecasts into `build/page/forecasts.html`                  |
##   |         | (`tools/page.nim`)                                                        |
##   | drive   | build page, run its suite and collect what it draws in Chromium, and      |
##   |         | write `build/font-faces/written.json`, which `koch drive` judges          |
##   | system  | print packages that suites and subcommands need, one to line                    |
##   |---------|---------------------------------------------------------------------------|
##   Exit: 0 done, 1 command failed, 2 usage error.
##
##   Subcommands of page run as own program, so this build script imports nothing past standard
##       library.
##     `koch list-packages` compiles and runs it before any package is restored.
##   `protoc` is for suite alone.
##     Hook writes log of claims with no `protoc`, as Architect ruled on #989 (comment 7053329096).
##   Cost: build script runs from project directory, since every path here is relative to it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]


const  #  Hold usage text, and packages that suites and subcommands need.
  USAGE = "Usage: nim r tools/build.nim <page|drive|system>\n"  ## Hold text printed on usage error.
  SYSTEM = [
    ("coreutils", "`sha256sum`, which build of page names its output with"),
    ("libbrotli1", "`koch drive` reads `woff2` font face of page through it"),
    ("protobuf-compiler", "`protoc`, which `test_claims_log` reads each line of log of claims " &
      "back with"),
    ("unzip", "unpacks Chromium of store, which `drive` runs page in"),
  ]
    ## List packages suites and subcommands need, each with reason (Article II.8).
    ##   Subcommand `system` prints names alone.


proc main(): int =
  ## Run subcommand that first argument names; usage error exits 2.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  case paramStr(1)
  of "page": execCmd("nim r --hints:off tools/page.nim page")
  of "drive": execCmd("nim r --hints:off tools/page.nim drive")
  of "system":
    for (package, _) in SYSTEM: echo package
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
