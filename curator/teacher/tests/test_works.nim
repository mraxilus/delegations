discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=128 -d:works.points=2000"
"""
## Run suite of works as compiled program, on sheet of 128 cells to side.
##   Memory comes from Nim here, as in terminal program that ships, so tallier sees no block of it.
##     `test_works_blocks.nim` runs same suite where tallier sees each one.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "suites_works.nim"
