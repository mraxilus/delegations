## Replicate ring laws of `teacher.nim` header table under one ring size; stubs here pick it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest
import ../src/teacher


iterator enumerateSteps(): Step =
  ## Yield every step of ring, i.e. `MODULUS` steps, exhaustive.
  for n in 0..<MODULUS: yield Step(n)



suite "Ring":
  test "advance is commutative and associative":
    for a in enumerateSteps():
      for b in enumerateSteps():  # `MODULUS`² pairs
        check a ⊕ b == b ⊕ a  # commutative
        check a.advance(b) == a ⊕ b  # alias forwards
        for c in enumerateSteps():  # `MODULUS`³ triples
          check (a ⊕ b) ⊕ c == a ⊕ (b ⊕ c)  # associative


  test "identity and inverse":
    for a in enumerateSteps():  # `MODULUS` steps
      check a ⊕ 𝟎 == a  # identity
      check a ⊕ a.invert == 𝟎  # inverse returns to identity
      check a.invert.invert == a  # inversion is involution
    check 𝟎.invert == 𝟎  # identity inverts to itself


  test "positions stay inside ring":
    for a in enumerateSteps():
      for b in enumerateSteps():  # `MODULUS`² pairs
        check (a ⊕ b).position in 0..<MODULUS  # never reaches `MODULUS`
    check $Step(MODULUS - 1) == $(MODULUS - 1)  # renders position


  test "poisons fail to compile":
    check not compiles(Step(0) + Step(1))  # plain sum poisoned
    check not compiles(Step(MODULUS + 1))  # value beyond ring
    # Trap: `compiles` admits `Step(MODULUS)`, which build itself rejects.
    #   Pragma `{.define.}` causes it, so any constant that holds pragma behaves so.
    #   It rejects `Step(MODULUS + 0)`, literal of same value and constant without pragma.
    #   So poison test above takes value past bound, never `MODULUS` itself.
    #   Fails once compiler agrees with its own build.
    check compiles(Step(MODULUS))  # false positive; `let s = Step(MODULUS)` fails to build
