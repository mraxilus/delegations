discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:testing -d:nodejs -d:nimUnittestAbortOnError:on $options $file"
"""
## Hold what page reads of couple to what C build wrote, in JS build that page runs.
##   Whole number has 32 bits there, against 64 in C build, so sum that fits one can overflow other.
##   Runs on JS target alone, with its checks on: `test_states` and `test_passages` hold C build.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, unittest]

import ../couple/[passages, states]


const STATES_COUNT = 152  ## Count states that couple can hold, as map lists them.

proc readText(path: cstring): cstring {.importjs: "require('fs').readFileSync(#, 'utf8')".}
  ## Read whole file as text, through node.



suite "Internal: Couple in browser":
  test "states are as many as C build lists, and each one stands for its own twins":
    check states().len == STATES_COUNT
    check states().allIt(it.canonical == it)


  test "file of passages reads back to same bytes":
    let text = $readText("couple/passages.json")
    check readPassages(text).toJson == text
