## Run each test file under each configuration of its testament header, all in parallel.
##   Module is library umbrella.
##   Testament runs configurations of one file one after another.
##     It runs in parallel only across category directories, under `testament all`.
##     So project kept directory for each configuration to run them at once.
##   Assayer runs every configuration of every file at once, each its own compile, with its own
##       cache.
##   Three steps follow testament, so file passing here passes there:
##     Header reads as testament reads it (`headers.nim`).
##     Command builds as testament builds it (`plans.nim`).
##     Verdict falls as testament gives it (`runs.nim`).
##   Report reads as test runners that read well write theirs (`reports.nim`).
##   Compiler of each pin comes from toolchain of knoller (`compilers.nim`).
##     Toolchain serves each pin from PATH, cache or fetch.
##     Knoller is package, at commit `atlas.lock` pins.
##       So assayer builds wherever Atlas fetches that commit.
##       So assayer needs no checkout of repository knoller lives in.
##   Command line, `assayer [--jobs:n] [--nim:path] file...`, lives in `command.nim`.
##     Umbrella runs it as program and exports none of it, since library caller needs none.
##
##   Cost: change to knoller reaches assayer only once lock moves to newer commit.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./assayer/[command, headers, plans, reports, runs]

export headers, plans, reports, runs


when isMainModule:
  quit main()
