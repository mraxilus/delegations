## Replicate ring laws of `ring.nim` header table under one ring size; each stub picks size.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest
import ../src/ring


iterator enumerateSteps(): Step =
  ## Yield every step of ring, i.e. `MODULUS` steps, exhaustively.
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
    for a in enumerateSteps():
      check a ⊕ 𝟎 == a  # identity
      check a ⊕ a.inverse == 𝟎  # inverse returns to identity
      check a.inverse.inverse == a  # involution


  test "poisons fail to compile":
    check not compiles(Step(0) + Step(1))  # plain sum poisoned
