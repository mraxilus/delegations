## Advance steps around ring of `MODULUS` steps, i.e. integers modulo `MODULUS`.
##
##   |-----------|----------|------------------------------------|
##   | Code      | Notation | Meaning                            |
##   |-----------|----------|------------------------------------|
##   | Step      | s        | position on ring, 0 .. MODULUS − 1 |
##   | x ⊕ y     | x ⊕ y    | advance x by y, modulo MODULUS     |
##   | s.inverse | −s       | step returning s to 𝟎              |
##   | 𝟎         | 0        | identity step                      |
##   |-----------|----------|------------------------------------|
##
##   Ring size is build-time define, so each size is its own build.
##     Cost: test matrix compiles once per size.
##   Plain `+` on steps is poisoned, so each sum reads `⊕` or `advance`.
##     Cost: one glyph to learn; in return no sum ignores modulus.
##   Cost model unread: no hot path; each operation is one addition and one modulo (unmeasured).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat

const MODULUS* {.define: "ring.modulus".} = 4  ## Count steps of ring; validated below.

# Validate ring size within library scope.
#   Code allows `1 .. high(int) div 2 + 1`; past it, sum of two positions overflows.
#   Ring of one step makes each law trivial, and suites walk every triple, so cost is cubic.
#   To lift either limit, change this check; past 16, sample triples in suites.
static:
  doAssert MODULUS in 2..16, &"Modulus should be in range 2..16; got `{MODULUS}`."


type Step* = distinct range[0..MODULUS-1]  ## Define position on ring of `MODULUS` steps.

const 𝟎* = Step(0)  ## Name identity step.

func `==`*(a, b: Step): bool {.borrow.}
  ## Compare steps by position.

func position*(s: Step): int {.inline.} = int(s)
  ## Read position of step.



#[ Ring ]#

func `⊕`*(x, y: Step): Step =
  ## Advance step `x` by step `y`, i.e. (x + y) mod MODULUS.
  Step((x.position + y.position) mod MODULUS)

func advance*(x, y: Step): Step {.inline.} = x ⊕ y
  ## Advance step by step; reach for name in prose, symbol in equations.


func inverse*(s: Step): Step =
  ## Read step that advances `s` back to `𝟎`, i.e. (MODULUS − s) mod MODULUS.
  Step((MODULUS - s.position) mod MODULUS)

func `+`*(x, y: Step): Step {.error: "Use `⊕` or `advance`; plain `+` ignores modulus.".}
  ## Poison plain sum of steps.
