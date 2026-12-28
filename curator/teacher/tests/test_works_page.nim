discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=512 -d:works.points=20000"
"""
## Run suite of works as compiled program, on sheet and points of page that ships.
##   They are upper ends of both ranges, where `test_works.nim` takes smaller ones.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "suites_works.nim"
