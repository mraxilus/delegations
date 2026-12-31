## Show compile-time mechanisms constitution asks for, on ring of steps modulo `MODULUS`.
##   Project exists to be checked and copied, not used:
##     Build-time configuration validated statically.
##     Distinct type over range.
##     Symbolic operator with named alias.
##     Poisoned operator.
##     Unicode identifier.
##     Banner.
##     Matrix test.
##
##   |----------|----------|---------------------------------------|
##   | Code     | Notation | Meaning                               |
##   |----------|----------|---------------------------------------|
##   | Step     | s        | position on ring, 0 .. MODULUS − 1    |
##   | x ⊕ y    | x ⊕ y    | advance x by y, modulo MODULUS        |
##   | s.invert | −s       | step returning s to 𝟎                 |
##   | 𝟎        | 0        | identity step                         |
##   |----------|----------|---------------------------------------|
##
##   Cost: ring size is build-time define, so each size is its own build; matrix pays that.
##   Cost: distinct range grants nothing unasked, so `==` is borrowed and `position` reads
##       value back as `int`.
##   Cost: `+` on steps is poisoned, so every sum is spelled `⊕` or `advance`.
##     In return plain integer arithmetic never ignores modulus.
##   Cost model unread: no hot path exists; every operation is one addition and one modulo
##       (unmeasured).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat

const MODULUS* {.define: "teacher.modulus".} = 4  ## Count steps of ring; validated below.

# Validate ring size within project scope.
#   Implementation allows `1 .. high(int) div 2 + 1`; past it, sum of two positions overflows.
#   Ring of one step holds only `𝟎`, so each ring law holds trivially.
#     Only poison and render checks keep meaning there.
#   Upper limit is choice of scope: suite walks `MODULUS`³ triples, so its cost grows cubically.
#   Lift either limit here, and in stub of that end (`test_modulus_2.nim`, `test_modulus_16.nim`).
static:
  doAssert MODULUS in 2..16, &"Modulus should be in range 2..16; got `{MODULUS}`."


type Step* = distinct range[0..MODULUS-1]  ## Define position on ring of `MODULUS` steps.

const 𝟎* = Step(0)
  ## Name identity step; Unicode identifier exercises rune-counted width and prose scanner.

func `==`*(a, b: Step): bool {.borrow.}
  ## Compare steps by position.

func position*(s: Step): int {.inline.} = int(s)
  ## Read position of step.



#[ Ring ]#

func `⊕`*(x, y: Step): Step =
  ## Advance step `x` by step `y`, i.e. (x + y) mod MODULUS.
  Step((x.position + y.position) mod MODULUS)

func advance*(x, y: Step): Step {.inline.} = x ⊕ y
  ## Advance step by step.
  ##   I.e. add through `⊕`; reach for name in prose, symbol in equations.


func invert*(s: Step): Step =
  ## Read step that advances `s` back to `𝟎`, i.e. (MODULUS − s) mod MODULUS.
  Step((MODULUS - s.position) mod MODULUS)

func `+`*(x, y: Step): Step {.error: "Use `⊕` or `advance`; plain `+` ignores modulus.".}
  ## Poison plain sum of steps.


func `$`*(s: Step): string =
  ## Render step as its position.
  $s.position
