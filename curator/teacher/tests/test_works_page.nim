discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=512 -d:works.points=20000"
"""
## Run suite of works as compiled program, on sheet and points of page that ships.
##   Person meets these sizes most; `test_works_ends.nim` holds ends of both ranges.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "suites_works.nim"
