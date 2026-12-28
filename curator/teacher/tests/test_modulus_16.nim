discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:teacher.modulus=16"
"""
## Run shared suite on ring of sixteen steps, which is highest that build takes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "suites.nim"
