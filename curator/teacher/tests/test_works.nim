discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=128 -d:works.points=2000 -d:nimAllocStats"
"""
## Run suite of works as compiled program, on sheet of 128 cells to side.
##   Nim counts its blocks here, as in terminal program, since tallier sees none of them else.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "suites_works.nim"
