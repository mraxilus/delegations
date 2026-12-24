discard """
action: run
cmd: "nim c --hints:off -d:testing -d:tallier.is_clock_simulated=true $options $file"
matrix: "--mm:refc --threads:off -d:nimAllocStats"
"""
## Run each suite of compiled program in build whose collector counts no block, with no thread.
##   So allocations must be absent there, though flag asks for them, and memory held is whole.
##   Stub stands apart from matrix of shared suites, whose line holds no more builds (X.1).

{.experimental: "strictFuncs".}

include "test_suites.nim"
