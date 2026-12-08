## Hold table of each chain to chain pin spells, and its typed form to whole (`compound-tables`).
##   Evaluation compiles this against changed library at each algebra its claim names; exit code
##     is verdict: every law below holds, or program stops on assertion.
##   Each chain is spelled through operators proposal leaves alone: ∧, ∨, ☆, ★, ⊟ and right
##     complement.
##   Rigid laws: 𝐦∩ = 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆) and 𝐦∪ = 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).
##   Conformal laws: 𝐦⊞ = 𝐦☆ ∧ 𝐞∞, 𝐦⊙ = (𝐦☆ ∧ 𝐞∞) ∨ 𝐦 and 𝐦⊡ = 𝐦 ∧ (𝐦⊟)☆. Center is spelled
##     through ☆ and ∧, not through ⊞, since proposal replaces ⊞ with table too.
##   Samples are dense, every coefficient drawn, so each law reads every cell of its table.
##   Typed laws: each table operator takes each basis-set type library declares, as every other
##     operator of one table does (`basis-set-forms`).
##     Its value equals whole form of library on widened copy of same sample.
##     Its type holds exactly bases its table reaches from bases of operand: product table reads
##       operand on both sides, so each pair of its bases counts.
##     Whole multivector keeps whole form of library, so no caller of pin sees change.
##   Alias laws: each alias of table operator forwards operand of each type to its operator, in
##     type and value.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[macros, random, strformat]

import pga


const  #  Fix samples each law checks and seed that draws them, then operators and aliases held.
  SAMPLES = 256  ## Count seeded samples each law is checked on, at each type.
  SEED = 0  ## Fix seed of sample generator, so every run checks same samples.
  OPERATORS_FOLDED =
    when IS_RIGID: [("∩", "CAYLEYS_SUPPORT.base"), ("∪", "CAYLEYS_SUPPORT.anti")]
    else: [("⊞", "CAYLEY_CARRIER_CO"), ("⊙", "CAYLEY_CENTER"), ("⊡", "CAYLEY_CONTAINER")]
    ## Pair each operator that metric folds to one table with that table.
  ALIASES =
    when IS_RIGID: [("support", "∩"), ("supportAnti", "∪")]
    else: [("carrierCo", "⊞"), ("center", "⊙"), ("container", "⊡")]
    ## Pair each alias of folded operator with operator it forwards to.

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



#[ Typed Laws ]#

func bases[B: static Bases](t: typedesc[MultivectorOf[B]]): Bases = B
  ## Get bases basis-set type holds.


proc sample[B: static Bases](t: typedesc[MultivectorOf[B]]): MultivectorOf[B] =
  ## Draw multivector of basis-set type, each coefficient uniform in [-1, 1].
  ##   Narrows whole multivector, so law reaches no private field.
  var m: Multivector
  for basis in B: m[basis] = Coefficient(rand(-1.0..1.0))
  toMultivectorOf[bases(Multivector), B](m)


func basesReached(cayley: Cayley1D, a: Bases): Bases =
  ## Get bases that map `cayley` sends bases `a` to.
  ##   Copies private `basesMapped` of `pga/operators.nim`, so law reads no internal of library.
  for x in a:
    for destination in cayley[x]: result.incl destination.basis


func basesReached(cayley: Cayley2D, a: Bases): Bases =
  ## Get bases that product `cayley` sends pairs of bases `a` to, operand on both sides.
  ##   Copies private `basesMultiplied` of `pga/operators.nim`, so law reads no internal of library.
  for x in a:
    for y in a:
      for destination in cayley[x][y]: result.incl destination.basis


func namesTyped(): seq[string] {.compileTime.} =
  ## Name each basis-set type library declares but whole: each grade, each parity, then scalars.
  ##   Copies private `namesNamed` of `pga/multivectors.nim` without `Multivector`, so law reads no
  ##     internal of library.
  for grade in Grade.low..Grade.high: result.add "Multivector" & $int(grade)
  result.add ["MultivectorEven", "MultivectorOdd", "MultivectorScalars"]


macro holdForms(held: var int): untyped =
  ## Hold typed form of each folded operator at each named type, in value and type, and count each.
  ##   Whole multivector keeps whole form of library.
  result = newStmtList()
  for (operator, table) in OPERATORS_FOLDED:
    let
      symbol = nnkAccQuoted.newTree(ident(operator))
      cayley = parseExpr(table)
      message_whole = newLit(&"Whole multivector must keep whole form of `{operator}`.")
    result.add quote do:
      doAssert typeof(`symbol`(sample(Multivector))) is Multivector, `message_whole`
    for name in namesTyped():
      let
        kind = ident(name)
        message_type = newLit(&"Typed `{operator}` must hold bases its table reaches at `{name}`.")
        message_value = &"Typed `{operator}` must equal whole form at `{name}`; got `"
      result.add quote do:
        doAssert bases(typeof(`symbol`(sample(`kind`)))) == basesReached(`cayley`, bases(`kind`)),
          `message_type`
        for _ in 1..SAMPLES:
          let
            m = sample(`kind`)
            typed = `symbol`(m).toMultivector
          doAssert typed =~ `symbol`(m.toMultivector),
            `message_value` & $typed & "` for `" & $m.toMultivector & "`."
        `held`.inc


macro holdAliases(held: var int): untyped =
  ## Hold each alias of folded operator to its operator at whole multivector and each named type,
  ##   in type and value; count each type held.
  result = newStmtList()
  for (alias, operator) in ALIASES:
    let (called, symbol) = (ident(alias), nnkAccQuoted.newTree(ident(operator)))
    for name in @["Multivector"] & namesTyped():
      let
        kind = ident(name)
        message_type = newLit(&"`{alias}` must return type of `{operator}` at `{name}`.")
        message_value = &"`{alias}` must forward to `{operator}` at `{name}`; got `"
      result.add quote do:
        block:
          let m = sample(`kind`)
          doAssert typeof(`called`(m)) is typeof(`symbol`(m)), `message_type`
          doAssert `called`(m).toMultivector =~ `symbol`(m).toMultivector,
            `message_value` & $`called`(m).toMultivector & "` for `" & $m.toMultivector & "`."
        `held`.inc



#[ Program ]#

proc main(): int =
  ## Hold each table operator to pin's chain on seeded dense samples, then typed forms and aliases
  ##   at each named type; exit zero.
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
  var held_forms, held_aliases = 0
  holdForms(held_forms)
  holdAliases(held_aliases)
  const TYPES_NAMED = namesTyped().len
  doAssert held_forms == OPERATORS_FOLDED.len * TYPES_NAMED and
      held_aliases == ALIASES.len * (TYPES_NAMED + 1),
    &"Each operator and alias must hold at each named type; got `{held_forms}` and " &
    &"`{held_aliases}` for `{TYPES_NAMED}` types."
  echo "compound-tables: typed forms hold at ", held_forms, " types, aliases at ", held_aliases
  echo "compound-tables: laws hold at ", DIMENSIONS, "D, conformal ", IS_CONFORMAL
  0


when isMainModule:
  quit main()
