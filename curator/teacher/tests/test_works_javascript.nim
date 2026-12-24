discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:testing -d:nodejs $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=128 -d:works.points=2000"
"""
## Run suite of works compiled to JavaScript, since page runs them there (IX.5).
##   Bindings alias on this backend where they copy on C, so fault that writes twice shows here.
##   Texts stay out, as program in terminal alone searches them; suite reports each skip.
##   Abort define is left out, so every failing test reports in one run.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "suites_works.nim"
