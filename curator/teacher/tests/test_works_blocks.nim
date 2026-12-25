discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=128 -d:works.points=2000 -d:useMalloc"
"""
## Run suite of works as compiled program, on sheet of 128 cells to side.
##   Memory comes from C library here, as in terminal program that counts blocks.
##     So tallier sees each block, and no memory held, which allocator of Nim alone knows.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "suites_works.nim"
