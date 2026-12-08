# One table for each chain, as edits on P01 and P04

Five chains of the book each read one table that P01's rules derive. So each runs as one
product, or as one map for the cocarrier. At pin, each one runs as dense products, with an
intermediate between each step.

Each of the five also takes any basis-set type, as each other operator of one table does in
P04. So an operand of any type reads the same table. The result holds the bases that the table
reaches from the bases of the operand.

### Order of edits

Other edits land in this order against the edits below:

- P14, `typed-sums`, P04, `basis-set-forms`, and P01, `cayley-derivation`, land first. P14
  lands before P04, which reads its `zeroNamed`. P04 and P01 apply in either order. Every table
  reads `applyMap` of P01, so no build holds these edits without P01. Only the first edit quotes
  text of P01, a line of its header. The block of `CAYLEY_CARRIER` is the same at pin.
- The last eight edits quote text of P04. P04 gives each operator of one table a typed form
  through a template. At pin the five have no table, so P04 writes their typed forms through
  the steps of each chain. Four edits of `pga/operators.nim` give each of the five its table
  instead. Four edits of `tests/suites.nim` then check the five as P04 checks its maps.
- P03, `partner-sign`, quotes `CAYLEY_CONTAINER` and the call of `⊡` below, so it lands after
  this change.
- The change `imports-narrow` names each symbol that `pga/operators.nim` imports. With both
  applied, the build stops on `undeclared identifier: 'CAYLEYS_SUPPORT'` under the rigid metric.
  Under the conformal metric, it stops on `undeclared identifier: 'CAYLEY_CARRIER_CO'`. Whichever
  of the two lands second adds `CAYLEYS_SUPPORT` in an import under `when IS_RIGID:`, and
  `CAYLEY_CARRIER_CO`, `CAYLEY_CENTER` and `CAYLEY_CONTAINER` to the conformal import. It
  drops `origin`, `horizon` and `infinity`, which no operator then reads.
- The change `doc-comments` writes in the header of `pga/operators.nim` that the support is
  written by hand. That line is stale once this change lands. Whichever of the two lands second
  drops `support` from that line.

## Edit `pga/cayleys.nim`

```nim
##       (attitude, carrier, duals, interior products).
```

```nim
##       (attitude, carrier, duals, interior products, chains folded to one table).
```

## Edit `pga/cayleys.nim`

```nim
when IS_CONFORMAL:
  const CAYLEY_CARRIER*: Cayley1D = block:
    var cayley = CAYLEYS_WEDGE.base
    cayley.applyConstant(Basis.infinity.toSigned, Chirality.Right)
```

```nim
when IS_RIGID:
  const CAYLEYS_SUPPORT* = block:
    var
      cayley = CAYLEYS_INTERIOR.base.weight.right
      cayley_anti = CAYLEYS_INTERIOR.anti.bulk.right
    let
      map = cayley.applyConstant(Basis.origin.toSigned, Chirality.Left)
      map_anti = cayley_anti.applyConstant(Basis.horizon, Chirality.Left)
    Spatial[Cayley2D](
      base: CAYLEYS_WEDGE.anti.applyMap(map, Chirality.Right),
      anti: CAYLEYS_WEDGE.base.applyMap(map_anti, Chirality.Right),
    )

when IS_CONFORMAL:
  const
    CAYLEY_CARRIER*: Cayley1D = block:
      var cayley = CAYLEYS_WEDGE.base
      cayley.applyConstant(Basis.infinity.toSigned, Chirality.Right)
    CAYLEY_CARRIER_CO*: Cayley1D = CAYLEY_CARRIER.applyMap(CAYLEYS_DUAL.anti.right)
    CAYLEY_CENTER*: Cayley2D = CAYLEYS_WEDGE.anti.applyMap(CAYLEY_CARRIER_CO, Chirality.Left)
    CAYLEY_CONTAINER*: Cayley2D =
      CAYLEYS_INTERIOR.base.weight.right.applyMap(CAYLEY_CARRIER, Chirality.Right)
```

## Edit `pga/operators.nim`

```nim
when IS_CONFORMAL:
  defineOperator(
    symbols = "⊟",
    docs = "Get carrier of multivector, i.e. 𝐦 ∧ 𝐞ₙ.",
    cayley = CAYLEY_CARRIER,
  )
```

```nim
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
  defineOperator(
    symbols = "⊟",
    docs = "Get carrier of multivector, i.e. 𝐦 ∧ 𝐞ₙ.",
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
  )
```

## Edit `pga/operators.nim`

```nim
when IS_RIGID:
  func `∩`*(m: Multivector): Multivector =
    ## Get right support of multivector, i.e. 𝐦∩ = 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆).
    const 𝐞ₙ = initElement(Basis.origin)
    m ∨ (𝐞ₙ ∧ ☆m)


  func `∪`*(m: Multivector): Multivector =
    ## Get right antisupport of multivector, i.e. 𝐦∪ = 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).
    const 𝐞̄ₙ = block:
      let h = Basis.horizon
      initElement(h.basis, if h.is_negated: -1 else: 1)
    m ∧ (𝐞̄ₙ ∨ ★m)


when IS_CONFORMAL:
  func `⊞`*(m: Multivector): Multivector =
    ## Get cocarrier of multivector, i.e. 𝐦☆ ∧ 𝐞ₙ.
    const 𝐞ₙ = initElement(Basis.infinity)
    ☆m ∧ 𝐞ₙ

  func `⊙`*(m: Multivector): Multivector = ⊞m ∨ m
    ## Get center of multivector, i.e. 𝐦⊞ ∨ 𝐦.

  func `⊡`*(m: Multivector): Multivector = m ∧ ☆(⊟m)
    ## Get container of multivector, i.e. 𝐦 ∧ (𝐦⊟)☆.

```

```nim
when IS_CONFORMAL:
```

The squared norms of P04 read one product table, with the operand on both sides. The support,
the antisupport, the center and the container read their tables in the same way. In the whole
forms, the argument `as_unary` of `defineOperator` gives this read to each of them. So one
template serves both kinds, and its name and docs say so.

## Edit `pga/operators.nim`

```nim
template defineSquaredTyped(symbol, cayley: untyped) =
  ## Define typed form of squared norm `symbol`: any type in, type that `cayley` reaches out.
  func symbol*[A: static Bases](
    m: MultivectorOf[A],
  ): typeof(zeroNamed[basesMultiplied(cayley, A, A)]()) {.inline, noinit.} =
    ## Square multivector of any type through its norm, returning bases its table reaches.
```

```nim
template defineProductUnaryTyped(symbol, cayley: untyped) =
  ## Define typed form of unary product `symbol`: any type in, type that `cayley` reaches out.
  ##   Product reads its one operand on both sides, as `as_unary` of `defineOperator` does.
  ##     So one template serves each squared norm and each chain folded to one product table.
  ##   Cost: each form takes this shared doc, which names no operator; its alias names it.
  ##     Template substitutes no parameter into doc comment, so doc per operator needs macro.
  func symbol*[A: static Bases](
    m: MultivectorOf[A],
  ): typeof(zeroNamed[basesMultiplied(cayley, A, A)]()) {.inline, noinit.} =
    ## Multiply multivector of any type by itself through its Cayley table, returning bases reached.
```

The cocarrier is a map, so it takes the template of P04 for maps, after the carrier.

## Edit `pga/operators.nim`

```nim
when IS_CONFORMAL:
  defineMapTyped(`⊟`, CAYLEY_CARRIER)
```

```nim
when IS_CONFORMAL:
  defineMapTyped(`⊟`, CAYLEY_CARRIER)
  defineMapTyped(`⊞`, CAYLEY_CARRIER_CO)
```

## Edit `pga/operators.nim`

```nim
defineSquaredTyped(`|∙²`, CAYLEYS_NORM_SQUARED.bulk.round)
defineSquaredTyped(`|∘²`, CAYLEYS_NORM_SQUARED.weight.round)
when IS_CONFORMAL:
  defineSquaredTyped(`|■²`, CAYLEYS_NORM_SQUARED.bulk.flat)
  defineSquaredTyped(`|□²`, CAYLEYS_NORM_SQUARED.weight.flat)
  defineSquaredTyped(`|⊘²`, CAYLEYS_NORM_SQUARED_RADIUS)
```

```nim
defineProductUnaryTyped(`|∙²`, CAYLEYS_NORM_SQUARED.bulk.round)
defineProductUnaryTyped(`|∘²`, CAYLEYS_NORM_SQUARED.weight.round)
when IS_RIGID:
  defineProductUnaryTyped(`∩`, CAYLEYS_SUPPORT.base)
  defineProductUnaryTyped(`∪`, CAYLEYS_SUPPORT.anti)
when IS_CONFORMAL:
  defineProductUnaryTyped(`|■²`, CAYLEYS_NORM_SQUARED.bulk.flat)
  defineProductUnaryTyped(`|□²`, CAYLEYS_NORM_SQUARED.weight.flat)
  defineProductUnaryTyped(`|⊘²`, CAYLEYS_NORM_SQUARED_RADIUS)
  defineProductUnaryTyped(`⊙`, CAYLEY_CENTER)
  defineProductUnaryTyped(`⊡`, CAYLEY_CONTAINER)
```

Each of the five now takes its typed form from its table. So this edit removes the typed forms
of P04 that run each chain. The partner stays built from others, through the typed form of `⊡`
above. The aliases of P04 in `pga.nim` forward to each operator for any type, so they need no
edit.

## Edit `pga/operators.nim`

```nim
# Each operator built from others above takes any type through typed forms of those others.
#   So its type is what their tables reach in turn, which may hold bases where terms cancel.

when IS_RIGID:
  func `∩`*[B: static Bases](m: MultivectorOf[B]): auto {.inline.} =
    ## Get right support of multivector of any type, i.e. 𝐦∩ = 𝐦 ∨ (𝐞ₙ ∧ 𝐦☆).
    var 𝐞ₙ {.noinit.}: typeof(zeroNamed[{Basis.origin}]())
    𝐞ₙ[Basis.origin] = 1
    m ∨ (𝐞ₙ ∧ ☆m)

  func `∪`*[B: static Bases](m: MultivectorOf[B]): auto {.inline.} =
    ## Get right antisupport of multivector of any type, i.e. 𝐦∪ = 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).
    const h = Basis.horizon
    var 𝐞̄ₙ {.noinit.}: typeof(zeroNamed[{h.basis}]())
    𝐞̄ₙ[h.basis] = (if h.is_negated: -1 else: 1)
    m ∧ (𝐞̄ₙ ∨ ★m)

when IS_CONFORMAL:
  func `⊞`*[B: static Bases](m: MultivectorOf[B]): auto {.inline.} =
    ## Get cocarrier of multivector of any type, i.e. 𝐦☆ ∧ 𝐞ₙ.
    var 𝐞ₙ {.noinit.}: typeof(zeroNamed[{Basis.infinity}]())
    𝐞ₙ[Basis.infinity] = 1
    ☆m ∧ 𝐞ₙ

  func `⊙`*[B: static Bases](m: MultivectorOf[B]): auto {.inline.} = ⊞m ∨ m
    ## Get center of multivector of any type, i.e. 𝐦⊞ ∨ 𝐦.

  func `⊡`*[B: static Bases](m: MultivectorOf[B]): auto {.inline.} = m ∧ ☆(⊟m)
    ## Get container of multivector of any type, i.e. 𝐦 ∧ (𝐦⊟)☆.

  func `⊛`*[B: static Bases](m: MultivectorOf[B]): auto {.inline.} =
```

```nim
# Partner, built from others above, takes any type through typed forms of those others.
#   So its type is what their tables reach in turn, which may hold bases where terms cancel.

when IS_CONFORMAL:
  func `⊛`*[B: static Bases](m: MultivectorOf[B]): auto {.inline.} =
```

P04's suite checks the five among the operators built from others, whose type may hold bases
that no sample reaches. Each of the five now reads one table, as each map and squared norm of
that suite does. So each takes the check of those, which holds its type to the bases that its
samples reach, and the empty type too. The partner stays built from others.

## Edit `tests/suites.nim`

```nim
template checkTypedComposedAll(A: static Bases) =
  ## Check each typed operator built from others on samples over `A`, partner aside.
  when IS_RIGID:
    checkTypedComposed(`∩`, A)
    checkTypedComposed(`∪`, A)
  when IS_CONFORMAL:
    checkTypedComposed(`⊞`, A)
    checkTypedComposed(`⊙`, A)
    checkTypedComposed(`⊡`, A)


template checkTypedMaps(A: static Bases) =
  ## Check each typed map on samples over `A`.
```

```nim
template checkTypedMaps(A: static Bases) =
  ## Check each typed map and unary product on samples over `A`.
```

## Edit `tests/suites.nim`

```nim
  checkTypedMap(`|∙²`, A)
  checkTypedMap(`|∘²`, A)
  when IS_CONFORMAL:
    checkTypedMap(`■`, A)
    checkTypedMap(`□`, A)
    checkTypedMap(`⊟`, A)
    checkTypedMap(`|■²`, A)
    checkTypedMap(`|□²`, A)
    checkTypedMap(`|⊘²`, A)
```

```nim
  checkTypedMap(`|∙²`, A)
  checkTypedMap(`|∘²`, A)
  when IS_RIGID:
    checkTypedMap(`∩`, A)
    checkTypedMap(`∪`, A)
  when IS_CONFORMAL:
    checkTypedMap(`■`, A)
    checkTypedMap(`□`, A)
    checkTypedMap(`⊟`, A)
    checkTypedMap(`⊞`, A)
    checkTypedMap(`|■²`, A)
    checkTypedMap(`|□²`, A)
    checkTypedMap(`|⊘²`, A)
    checkTypedMap(`⊙`, A)
    checkTypedMap(`⊡`, A)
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
  test "Operators built from others: equal full forms exactly":
    checkTypedComposedAll(VECTORS)
    checkTypedComposedAll(BIVECTORS)
    checkTypedComposedAll(EVEN)
    checkTypedComposedAll(ODD)
    checkTypedComposedAll(SCATTERED)
    when IS_CONFORMAL:
      # Partner reads grade of its operand, so k-vectors alone.
      checkTypedComposed(`⊛`, VECTORS)
      checkTypedComposed(`⊛`, BIVECTORS)
```

```nim
  test "Partner, built from others: equals full form exactly":
    when IS_RIGID: skip()  # RGA holds no round object, so no partner.
    when IS_CONFORMAL:
      # Partner reads grade of its operand, so k-vectors alone.
      checkTypedComposed(`⊛`, VECTORS)
      checkTypedComposed(`⊛`, BIVECTORS)
```
