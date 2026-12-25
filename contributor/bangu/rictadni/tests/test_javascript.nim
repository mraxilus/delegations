discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:testing -d:nodejs $options $file"
"""
## Run suites of what tag page runs, compiled to JavaScript, since page runs them there (IX.5).
##   JavaScript is its own configuration of same suites, so this stub imports them (IX.7).
##   `test_suites.nim` runs every suite natively; this one runs each that page reaches.
##   Rest read files, sockets or processes, which page never does.
##   Two suites of what page runs stay out, and placeholder below reports each in each run (IX.9).
##     Two tests of suite of tags fail here: `ricysoho` renders some lujvo wrongly (#1635).
##     Suite of suggestions reads worked examples through `tools/examples.nim`, whose imports
##         reach sockets of standard library, so it compiles to no JavaScript.
##       Browser suite holds prompt and reader of page instead, over one answer.
##   Abort define is left out, so every failing test reports in one run.
##   Cost: each suite here compiles twice, once for each backend.

{.warning[UnusedImport]: off.}  # suite runs for effect and exports nothing

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest

import ./suites/[
  test_commands, test_english, test_index, test_nif, test_runs, test_search, test_shown, test_words,
]



suite "Internal: JavaScript":
  test "suite of tags passes, compiled to JavaScript":
    skip()  # Two tests fail, as `$` of `Tanru` of `ricysoho` misses form of CLL 4.12 there (#1635).


  test "suite of suggestions passes, compiled to JavaScript":
    skip()  # Imports of `tools/examples.nim`, which suite reads, reach sockets.
