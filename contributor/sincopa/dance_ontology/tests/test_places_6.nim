discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
matrix: "-d:dance_ontology.tolerance_places=6"
"""
## Run suites that fail first past range of tolerance, at fewest decimal places that it may keep.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./suites/[test_limb, test_shoulder]
