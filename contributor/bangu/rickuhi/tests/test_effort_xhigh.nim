discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
matrix: "-d:rickuhi.effort=xhigh"
"""
## Run suite of service at most effort that build takes, since `test_suites.nim` runs default one.
##   Suite sends request to server of its own, so no model answers here.
##     `PROVENANCE.md` gives what model answers at each effort.

{.warning[UnusedImport]: off.}  # Suite runs for effect and exports nothing.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./suites/test_service
