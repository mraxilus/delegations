discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:ring.modulus=16"
"""
## Run shared suite on ring of sixteen steps.

{.experimental: "strictFuncs".}

include "suites.nim"
