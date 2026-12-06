## Hold table of each chain to chain pin spells (`compound-tables`).
##   Evaluation compiles this against changed library at each algebra its claim names; exit code
##     is verdict: every law below holds, or program stops on assertion.
##   Each chain is spelled through operators proposal leaves alone: ∧, ∨, ☆, ★, ⊟ and right
##     complement.
##   Rigid laws: 𝐦∩ = 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆) and 𝐦∪ = 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).
##   Conformal laws: 𝐦⊞ = 𝐦☆ ∧ 𝐞∞, 𝐦⊙ = (𝐦☆ ∧ 𝐞∞) ∨ 𝐦 and 𝐦⊡ = 𝐦 ∧ (𝐦⊟)☆. Center is spelled
##     through ☆ and ∧, not through ⊞, since proposal replaces ⊞ with table too.
##   Samples are dense, every coefficient drawn, so each law reads every cell of its table.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, strformat]

import pga


const  # Fix dense samples each law checks, and seed that draws them.
  SAMPLES = 256  ## Count seeded dense samples each law is checked on.
  SEED = 0  ## Fix seed of sample generator, so every run checks same samples.

when IS_RIGID:
  const  # Name origin and horizon of rigid metric, as pin derives them.
    ELEMENT_ORIGIN = initElement(Basis.origin)  ## Name origin 𝐞ₙ, as pin's `∩` reads it.
    ELEMENT_HORIZON = complementRight(ELEMENT_ORIGIN)
      ## Name horizon 𝐞̄ₙ, right complement of origin, as `horizon` of `cayleys.nim` derives it.
else:
  const ELEMENT_INFINITY = initElement(Basis.infinity)  ## Name infinity 𝐞∞, as pin's `⊞` reads it.


proc sample(): Multivector =
  ## Draw dense multivector, every coefficient uniform in [-1, 1].
  for basis in Basis: result[basis] = rand(-1.0..1.0)


proc main(): int =
  ## Hold each table operator to pin's chain on seeded dense samples; exit zero.
  randomize(SEED)
  for _ in 1..SAMPLES:
    let m = sample()
    when IS_RIGID:
      doAssert ∩m =~ (m ∨ (ELEMENT_ORIGIN ∧ ☆m)),
        &"Support must equal its chain; got `{∩m}` for `{m}`."
      doAssert ∪m =~ (m ∧ (ELEMENT_HORIZON ∨ ★m)),
        &"Antisupport must equal its chain; got `{∪m}` for `{m}`."
    else:
      doAssert ⊞m =~ (☆m ∧ ELEMENT_INFINITY),
        &"Cocarrier must equal its chain; got `{⊞m}` for `{m}`."
      doAssert ⊙m =~ ((☆m ∧ ELEMENT_INFINITY) ∨ m),
        &"Center must equal its chain; got `{⊙m}` for `{m}`."
      doAssert ⊡m =~ (m ∧ ☆(⊟m)),
        &"Container must equal its chain; got `{⊡m}` for `{m}`."
  echo "compound-tables: laws hold at ", DIMENSIONS, "D, conformal ", IS_CONFORMAL
  0


when isMainModule:
  quit main()
