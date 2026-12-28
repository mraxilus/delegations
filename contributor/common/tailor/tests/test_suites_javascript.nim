discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:testing -d:nodejs -d:release $options $file"
"""
## Run every suite compiled to JavaScript, since pages run module there (IX.5).
##   Bindings alias on this backend where they copy on C, so fault that writes twice shows here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

include "test_suites.nim"
