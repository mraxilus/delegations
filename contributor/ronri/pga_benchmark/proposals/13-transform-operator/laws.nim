## Hold sandwich operator to chain pin spells, for each pair of types (`transform-operator`).
##   Evaluation compiles this against changed library at each algebra its claim names.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Chain is spelled through operators proposal leaves alone, ⟇ and ~∘, on full multivectors.
##   Laws, for each pair of types below:
##     - 𝐦 ⟇⟇~∘ 𝐧 equals (𝐧 ⟇ 𝐦) ⟇ 𝐧̰ of widened operands;
##     - its type holds exactly bases chain reaches over samples;
##     - alias `transform` reads same;
##     - code of it spends counts below, at pairs that text of proposal gives.
##   Pairs hold motor and flector parts, single grades and full type, so each kind of sum runs.
##     Across nine algebras they reach both orders that operator keeps: matrix and chain.
##     E.g. bivector by motor takes matrix at rga3d and rga4d, and chain at cga5d.
##     Full operator takes same rule as each other type.
##   Counts hold choices that no value shows: order that operator keeps, and sums that its entries
##     share. E.g. entries split into halves alone give same values, for 61 adds on line at rga4d.
##   Samples are dense in their types, every coefficient drawn, so each law reads every term.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[macros, random, strformat]

import pga


const  # Bound samples, seed and tolerance of each law.
  SAMPLES = 256  ## Count seeded samples each law is checked on, for each pair of types.
  SEED = 0  ## Fix seed of sample generator, so every run checks same samples.
  TOLERANCE_ZERO = 1e-12  ## Bound magnitude below which coefficient of chain counts as unreached.


func basesEvenAnti(): Bases {.compileTime.} =
  ## Choose bases of even antigrade, which motion operator holds alone.
  for b in Basis:
    if int(b.gradeAnti) mod 2 == 0: result.incl b


func basesOddAnti(): Bases {.compileTime.} =
  ## Choose bases of odd antigrade, which reflection operator holds alone.
  for b in Basis:
    if int(b.gradeAnti) mod 2 != 0: result.incl b


func basesOfGrade(g: int): Bases {.compileTime.} =
  ## Choose bases of grade `g`.
  for b in Basis:
    if int(b.grade) == g: result.incl b


func basesEvery(): Bases {.compileTime.} =
  ## Choose every basis, i.e. bases of full type.
  for b in Basis: result.incl b


func basesType[B: static Bases](t: typedesc[MultivectorOf[B]]): Bases =
  ## Read bases of basis-set type.
  B


proc sample[B: static Bases](r: var Rand, t: typedesc[MultivectorOf[B]]): MultivectorOf[B] =
  ## Draw sample dense in its type; each coefficient uniform in [-1, 1].
  for b in B: result[b] = r.rand(-1.0 .. 1.0)


macro operations(call: typed): untyped =
  ## Count multiplies, then adds with subtractions, that operator of `call` writes out.
  ##   Reads body of its instance, where its macro has run already, so count is of code itself.
  func count(x: NimNode, symbols: openArray[string]): int =
    ## Count calls of two operands whose operator is among `symbols`.
    if x.len == 3 and x[0].kind == nnkSym and x[0].strVal in symbols: result = 1
    for child in x: result += count(child, symbols)

  let body = call[0].getImpl.body
  newLit((count(body, ["*"]), count(body, ["+", "-"])))


template holdCount(name: string, M, N: typedesc, expected: (int, int)) =
  ## Hold operations of sandwich of type `M` by type `N` to multiplies and adds expected.
  const counted = operations(default(M) ⟇⟇~∘ default(N))
  doAssert counted == expected, name & ": operations must be `" & $expected & "`; got `" &
    $counted & "`."


template holdPair(r: var Rand, name: string, M, N: typedesc) =
  ## Hold sandwich of type `M` by type `N` to chain, its type to bases chain reaches, and alias.
  block:
    var reached: Bases
    for _ in 0 ..< SAMPLES:
      let
        m = r.sample(M)
        n = r.sample(N)
        sandwich = m ⟇⟇~∘ n
        m_full = toMultivector(m)
        n_full = toMultivector(n)
        chain = (n_full ⟇ m_full) ⟇ (~∘ n_full)
      doAssert toMultivector(sandwich) =~ chain, name & ": sandwich must equal chain."
      doAssert toMultivector(transform(m, n)) =~ chain, name & ": alias must equal chain."
      for b in Basis:
        if abs(chain[b]) > TOLERANCE_ZERO: reached.incl b
    const typed = basesType(typeof(default(M) ⟇⟇~∘ default(N)))
    doAssert reached <= typed, name & ": chain must reach no basis outside type of result."
    doAssert typed <= reached, name & ": type of result must hold no basis that chain misses."


proc main() =
  ## Hold operator to chain at each pair of types; print count held.
  var
    r = initRand(SEED)
    held = 0
  holdPair(r, "full by motor part", MultivectorOf[basesEvery()], MultivectorOf[basesEvenAnti()])
  held.inc
  holdPair(r, "full by flector part", MultivectorOf[basesEvery()], MultivectorOf[basesOddAnti()])
  held.inc
  holdPair(r, "vector by motor part", MultivectorOf[basesOfGrade(1)],
    MultivectorOf[basesEvenAnti()])
  held.inc
  holdPair(r, "bivector by motor part", MultivectorOf[basesOfGrade(2)],
    MultivectorOf[basesEvenAnti()])
  held.inc
  holdPair(r, "motor part by motor part", MultivectorOf[basesEvenAnti()],
    MultivectorOf[basesEvenAnti()])
  held.inc
  holdPair(r, "vector by vector", MultivectorOf[basesOfGrade(1)], MultivectorOf[basesOfGrade(1)])
  held.inc
  holdPair(r, "full by vector", MultivectorOf[basesEvery()], MultivectorOf[basesOfGrade(1)])
  held.inc
  holdPair(r, "vector by full", MultivectorOf[basesOfGrade(1)], MultivectorOf[basesEvery()])
  held.inc
  holdPair(r, "motor part by full", MultivectorOf[basesEvenAnti()], MultivectorOf[basesEvery()])
  held.inc
  holdPair(r, "full by full", MultivectorOf[basesEvery()], MultivectorOf[basesEvery()])
  held.inc

  # Hold count of each transform of Lengyel's reference, then of pair that keeps chain.
  type Motor = MultivectorOf[basesEvenAnti()]
  when DIMENSIONS == 3 and not IS_CONFORMAL:
    holdCount("point by motor", MultivectorOf[basesOfGrade(1)], Motor, (14, 10))
    holdCount("line by motor", MultivectorOf[basesOfGrade(2)], Motor, (14, 10))
  when DIMENSIONS == 4 and not IS_CONFORMAL:
    holdCount("point by motor", MultivectorOf[basesOfGrade(1)], Motor, (35, 36))
    holdCount("line by motor", MultivectorOf[basesOfGrade(2)], Motor, (53, 57))
    holdCount("plane by motor", MultivectorOf[basesOfGrade(3)], Motor, (35, 36))
  when DIMENSIONS == 5 and IS_CONFORMAL:
    holdCount("dipole by motor", MultivectorOf[basesOfGrade(2)], Motor, (320, 294))
  echo &"{DIMENSIONS}D, conformal {IS_CONFORMAL}: laws hold for {held} pairs of types " &
    &"on {SAMPLES} samples."


main()
