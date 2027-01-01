# One table for each chain, on the Nimony port

This is P08 written on P21, P04 and P01. Each of the five chains reads the table of `change.md`.

- **One call for each chain.** `defineOperator` gives a generic function, so one call serves whole
  and typed multivectors. The edits of `change.md` for the typed forms go.
- **`pga/compounds.nim` holds the partner alone.** The five chains leave it, and with them go the
  three elements that stood beside an operand, `widened` of the plugin, and three sets.
- **The constant holds the tables.** `constructSupports` and two calls of `applyMap` build them, in
  the one constant that holds every table.

### Evidence

Each operator and alias over each named type gives the same bits as P08 for Nim 2, at all nine
algebras, and at cga3d with 32-bit floats. The program is that of `comparison.md` of P04. Each
operator over whole multivectors gives the same bits too, at rga3d, rga4d, cga3d and cga5d. The
suites pass at all nine algebras. An origin planted on the wrong side shows in this comparison.

Each chain now has the check of a map, so its type holds the bases that its samples reach, and no
other.

## Edit `pga/cayleys.nim`

```nim
  carrier*: Cayley1D  # Conformal only.
```

```nim
  supports*: Spatial[Cayley2D]  # Rigid only.
  carrier*: Cayley1D  # Conformal only.
  carrier_co*: Cayley1D  # Conformal only.
  center*: Cayley2D  # Conformal only.
  container*: Cayley2D  # Conformal only.
```

## Edit `pga/cayleys.nim`

```nim
      constructProductsTransitional(complement, dual.base.right, wedge, Chirality.Right)
```

```nim
      constructProductsTransitional(complement, dual.base.right, wedge, Chirality.Right)
    interior = Spatial[Partial[Chiral[Cayley2D]]](
      base: constructProductsInterior(wedge.base, dual),
      anti: constructProductsInterior(wedge.anti, dual),
    )
    carrier = constructCarrier(wedge.base)
    carrier_co = carrier.applyMap(dual.anti.right)
```

## Edit `pga/cayleys.nim`

```nim
    interior: Spatial[Partial[Chiral[Cayley2D]]](
      base: constructProductsInterior(wedge.base, dual),
      anti: constructProductsInterior(wedge.anti, dual),
    ),
```

```nim
    interior: interior,
```

## Edit `pga/cayleys.nim`

```nim
    carrier: constructCarrier(wedge.base),
```

```nim
    supports: constructSupports(interior, wedge),
    carrier: carrier,
    carrier_co: carrier_co,
    center: wedge.anti.applyMap(carrier_co, Chirality.Left),
    container: interior.base.weight.right.applyMap(carrier, Chirality.Right),
```

## Edit `pga/cayleys.nim`

```nim
template CAYLEY_ATTITUDE*: Cayley1D = CAYLEYS.attitude  ## TODO: Document.
```

```nim
template CAYLEY_ATTITUDE*: Cayley1D = CAYLEYS.attitude  ## TODO: Document.
when IS_RIGID:
  template CAYLEYS_SUPPORT*: Spatial[Cayley2D] = CAYLEYS.supports
    ## Read tables of support and antisupport.
```

## Edit `pga/cayleys.nim`

```nim
  template CAYLEY_CARRIER*: Cayley1D = CAYLEYS.carrier  ## TODO: Document.
```

```nim
  template CAYLEY_CARRIER*: Cayley1D = CAYLEYS.carrier  ## TODO: Document.
  template CAYLEY_CARRIER_CO*: Cayley1D = CAYLEYS.carrier_co  ## Read table of cocarrier.
  template CAYLEY_CENTER*: Cayley2D = CAYLEYS.center  ## Read table of center.
  template CAYLEY_CONTAINER*: Cayley2D = CAYLEYS.container  ## Read table of container.
```

## Replace `pga/compounds.nim` from `a504ad7632ad6cab`

```nim
## Define operator that compounds operators of Cayley tables: partner.
##
## Each other compound reads one table, since maps fold chain of tables into it. Partner takes sign
##   from grade of its operand, which no table holds.
## It takes type of its own expression, so it holds bases that tables reach.
##   Module is apart from `operators`, since Nimony types signatures of module before plugin there
##     has written operators that they name.

import std/[math, options]

import ./[algebra, multivectors, operators]


when IS_CONFORMAL:
  func `⊛`*[B: static Bases](m: MultivectorOf[B]): typeof(⊡(☆m) ∨ ⊟m) {.untyped.} =
    ## Get partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    let exponent = int(m.toMultivector.grade.get) + 1
    {.assume: exponent >= 0.}  # Power takes natural exponent, and grade counts bases.
    let sign = Coefficient(-1^exponent)
    sign * ⊡(☆m) ∨ ⊟m
```

## Edit `pga/constructions.nim`

```nim
##       (attitude, carrier, duals, interior products).
```

```nim
##       (attitude, carrier, duals, interior products, chains folded to one table).
```

## Edit `pga/constructions.nim`

```nim
  cayley.applyConstant(Basis.vectorLast.toSigned, Chirality.Right)



#[ Basis Transformations ]#
```

```nim
  cayley.applyConstant(Basis.vectorLast.toSigned, Chirality.Right)


func constructSupports*(
  interior: Spatial[Partial[Chiral[Cayley2D]]], wedge: Spatial[Cayley2D]
): Spatial[Cayley2D] =
  ## Construct Cayley tables for support and antisupport, i.e. 𝐦 ∨ (𝐞ₙ ∧ 𝐧☆) and 𝐦 ∧ (𝐞̄ₙ ∨ 𝐧★).
  var
    cayley = interior.base.weight.right
    cayley_anti = interior.anti.bulk.right
  let
    map = cayley.applyConstant(Basis.origin.toSigned, Chirality.Left)
    map_anti = cayley_anti.applyConstant(Basis.horizon, Chirality.Left)
  Spatial[Cayley2D](
    base: wedge.anti.applyMap(map, Chirality.Right),
    anti: wedge.base.applyMap(map_anti, Chirality.Right),
  )



#[ Basis Transformations ]#
```

## Edit `pga/constructions.nim`

```nim
func applyMap(cayley, map: Cayley1D): Cayley1D =
```

```nim
func applyMap*(cayley, map: Cayley1D): Cayley1D =
```

## Edit `pga/constructions.nim`

```nim
func applyMap(cayley: Cayley2D, map: Cayley1D, chirality: Chirality): Cayley2D =
```

```nim
func applyMap*(cayley: Cayley2D, map: Cayley1D, chirality: Chirality): Cayley2D =
```

## Edit `pga/deps/emitters.nim`

```nim
##   result holds (`union`, `reached`, `widened`), and for lines that write them
```

```nim
##   result holds (`union`, `reached`), and for lines that write them
```

## Edit `pga/deps/emitters.nim`

```nim
  of "reached": result.bases = basesReached(terms, sets[0].bases, sets[1].bases)
  of "widened":
    if sets[1].bases == sets[2].bases: result.bases = sets[2].bases
```

```nim
  of "reached": result.bases = basesReached(terms, sets[0].bases, sets[1].bases)
```

## Edit `pga/deps/emitters.nim`

```nim
  ## Input: `(stmts union <bases> <bases>)`, `(stmts reached <terms> <bases> <bases>)`, where map
  ##   takes its set twice, or `(stmts widened <element> <operand> <whole>)`.
```

```nim
  ## Input: `(stmts union <bases> <bases>)`, or `(stmts reached <terms> <bases> <bases>)`, where map
  ##   takes its set twice.
```

## Edit `pga/deps/emitters.nim`

```nim
  of "union", "reached", "widened": result = emitSet(n)
```

```nim
  of "union", "reached": result = emitSet(n)
```

## Edit `pga/multivectors.nim`

```nim
import ./[algebra, constructions]
```

```nim
import ./algebra
```

## Edit `pga/multivectors.nim`

```nim
  all*, scalars*, even*, odd*: Bases
  origin*, horizon*, infinity*: Bases  # One basis each. In RGA, `infinity` is 𝐞ₙ too.
```

```nim
  all*, scalars*, even*, odd*: Bases
```

## Edit `pga/multivectors.nim`

```nim
    odd: default(Bases),
    origin: toBases(Basis.origin),
    horizon: toBases(Basis.horizon.basis),
    infinity: toBases(Basis.vectorLast),
```

```nim
    odd: default(Bases),
```

## Edit `pga/operators.nim`

```nim
  cayley = CAYLEY_ATTITUDE,
)
when IS_CONFORMAL:
```

```nim
  cayley = CAYLEY_ATTITUDE,
)
when IS_RIGID:
  defineOperator(
    symbols = "∩",
    docs = "Get right support of multivector, i.e. 𝐦∩ = 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆).",
    cayley = CAYLEYS_SUPPORT.base,
    as_unary = true,
  )
  defineOperator(
    symbols = "∪",
    docs = "Get right antisupport of multivector, i.e. 𝐦∪ = 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).",
    cayley = CAYLEYS_SUPPORT.anti,
    as_unary = true,
  )
when IS_CONFORMAL:
```

## Edit `pga/operators.nim`

```nim
    cayley = CAYLEY_CARRIER,
```

```nim
    cayley = CAYLEY_CARRIER,
  )
  defineOperator(
    symbols = "⊞",
    docs = "Get cocarrier of multivector, i.e. 𝐦☆ ∧ 𝐞ₙ.",
    cayley = CAYLEY_CARRIER_CO,
  )
  defineOperator(
    symbols = "⊙",
    docs = "Get center of multivector, i.e. 𝐦⊞ ∨ 𝐦.",
    cayley = CAYLEY_CENTER,
    as_unary = true,
  )
  defineOperator(
    symbols = "⊡",
    docs = "Get container of multivector, i.e. 𝐦 ∧ (𝐦⊟)☆.",
    cayley = CAYLEY_CONTAINER,
    as_unary = true,
```

## Edit `tests/suites.nim`

```nim
# Spell each operator built from others over full multivectors, with basis elements of its own.
#   One generic function serves typed and full operands, so it gives no reference for itself.
when IS_RIGID:
  func chainSupport(m: Multivector): Multivector =
    ## Spell right support, i.e. 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆).
    m ∨ (initElement(Basis.origin) ∧ ☆m)

  func chainSupportAnti(m: Multivector): Multivector =
    ## Spell right antisupport, i.e. 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).
    m ∧ (/initElement(Basis.origin) ∨ ★m)


when IS_CONFORMAL:
  func chainCarrierCo(m: Multivector): Multivector = ☆m ∧ initElement(Basis.infinity)
    ## Spell cocarrier, i.e. 𝐦☆ ∧ 𝐞ₙ.

  func chainCenter(m: Multivector): Multivector = chainCarrierCo(m) ∨ m
    ## Spell center, i.e. 𝐦⊞ ∨ 𝐦.

  func chainContainer(m: Multivector): Multivector = m ∧ ☆(⊟m)
    ## Spell container, i.e. 𝐦 ∧ (𝐦⊟)☆.

  func chainPartnerVector(m: Multivector): Multivector = chainContainer(☆m) ∨ ⊟m
```

```nim
when IS_CONFORMAL:
  # Spell partner over full multivectors, apart from function that serves typed and full operands.
  func chainPartnerVector(m: Multivector): Multivector = ⊡(☆m) ∨ ⊟m
```

## Edit `tests/suites.nim`

```nim
    ## Spell partner of bivector, whose sign is (-1)³.


template checkTypedCompounds(a: untyped) {.untyped.} =
  ## Check each operator built from others on samples over `a` equals its chain, partner aside.
  ##   Its terms can cancel, so its type can hold basis that it never reaches.
  when IS_RIGID:
    checkTyped(`∩`, chainSupport, a, as_exact = false)
    checkTyped(`∪`, chainSupportAnti, a, as_exact = false)
  when IS_CONFORMAL:
    checkTyped(`⊞`, chainCarrierCo, a, as_exact = false)
    checkTyped(`⊙`, chainCenter, a, as_exact = false)
    checkTyped(`⊡`, chainContainer, a, as_exact = false)
```

```nim
    ## Spell partner of bivector, whose sign is (-1)³.
```

## Edit `tests/suites.nim`

```nim
  ## Check each map on samples over `a`.
```

```nim
  ## Check each map and unary product on samples over `a`.
```

## Edit `tests/suites.nim`

```nim
  checkTypedMap(`|∘²`, a)
```

```nim
  checkTypedMap(`|∘²`, a)
  when IS_RIGID:
    checkTypedMap(`∩`, a)
    checkTypedMap(`∪`, a)
```

## Edit `tests/suites.nim`

```nim
    checkTypedMap(`⊟`, a)
```

```nim
    checkTypedMap(`⊟`, a)
    checkTypedMap(`⊞`, a)
    checkTypedMap(`⊙`, a)
    checkTypedMap(`⊡`, a)
```

## Edit `tests/suites.nim`

```nim
  test "Maps: equal full maps exactly, typed by bases their tables reach":
```

```nim
  test "Maps and unary products: equal full forms exactly, typed by bases their tables reach":
```

## Edit `tests/suites.nim`

```nim
  test "Operators built from others: equal their chains over full forms exactly":
    checkTypedCompounds(SETS_NAMED.all)
    checkTypedCompounds(VECTORS)
    checkTypedCompounds(BIVECTORS)
    checkTypedCompounds(SETS_NAMED.even)
    checkTypedCompounds(SETS_NAMED.odd)
    checkTypedCompounds(SETS.scattered)
```

```nim
  test "Partner, built from others: equals its chain over full form exactly":
    when IS_RIGID: skip()  # RGA holds no round object, so no partner.
```

## Edit `tests/suites.nim`

```nim
      checkTyped(`⊛`, chainPartnerBivector, BIVECTORS, as_exact = false)


  test "Operators built from others: take type of grade that vector gives":
    let
      v = sampleOf[static(VECTORS)]()
      hyperplanes = SETS_NAMED.by_grade[Grade(DIMENSIONS - 1)]
    when IS_RIGID:
      check typeof(∩v) is Multivector1
      check basesType(∪v).mask == hyperplanes.mask
    when IS_CONFORMAL:
      check basesType(⊞v).mask == SETS_NAMED.by_grade[Grade(DIMENSIONS)].mask
      check typeof(⊙v) is Multivector1
      check basesType(⊡v).mask == hyperplanes.mask
      check typeof(⊛v) is Multivector1
```

```nim
      checkTyped(`⊛`, chainPartnerBivector, BIVECTORS, as_exact = false)
      check typeof(⊛sampleOf[static(VECTORS)]()) is Multivector1
```
