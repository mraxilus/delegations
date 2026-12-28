## Answer verbs of glazier's own, from directory of project: `nim r tools/build.nim <verb>`.
##   |--------|---------------------------------------------------------|
##   | Verb   | Does                                                    |
##   |--------|---------------------------------------------------------|
##   | system | print packages that parts and suites need, one per line |
##   |--------|---------------------------------------------------------|
##   Exit: 0 done, 2 usage error.
##
##   Driver imports nothing past standard library, since `koch list-packages` compiles and runs it
##       before any package is restored.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/os


const  #  Fix usage and packages.
  USAGE = "Usage: nim r tools/build.nim <system>\n"  ## Hold text printed on usage error.
  SYSTEM = [
    ("gcc", "C compiler of each suite"),
    ("nodejs", "runs suites on backend of page"),
    ("zlib1g-dev", "deflate and checksum of PNG file; codec is external concern"),
  ]
    ## List packages, each with reason (Article II.8); `system` prints names alone.


proc main(): int =
  ## Run verb that first argument names.
  if paramCount() != 1 or paramStr(1) != "system":
    stderr.write USAGE
    return 2
  for (package, _) in SYSTEM: echo package


when isMainModule:
  quit main()
