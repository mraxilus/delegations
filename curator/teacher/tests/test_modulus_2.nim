discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:teacher.modulus=2"
"""
## Run shared suite on ring of two steps, which is lowest that build takes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "suites.nim"
