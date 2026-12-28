discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:ring.modulus=2"
"""
## Run shared suite on ring of two steps.

{.experimental: "strictFuncs".}

include "suites.nim"
