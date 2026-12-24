discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:testing -d:nodejs $options $file"
"""
## Run suites of what tag page runs, compiled to JavaScript, since page runs them there (IX.5).
##   JavaScript is its own configuration of same suites, so this stub imports them (IX.7).
##   `test_suites.nim` runs every suite natively; this one runs each that page reaches.
##   Rest read files, sockets or processes, which page never does.
##   Abort define is left out, so every failing test reports in one run.
##   Cost: each suite here compiles twice, once for each backend.

{.warning[UnusedImport]: off.}  # suite runs for effect and exports nothing

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./suites/[test_commands, test_english, test_index, test_search, test_shown]
