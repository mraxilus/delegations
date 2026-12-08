# Partner as two folded tables, its sign read by grade

The partner reads its operand's grade at run time, then scales by the sign of that grade. This
change folds that sign into the left read of its first table instead, by the grade of each
term. It also folds the carrier into the antiwedge that follows. So the partner is two
generated tables, read in a chain, and its sign reads no grade.

A mixed grade has no defined partner, and the sign of the tables is exact for one grade alone.
So under assertions, the partner scans the grade of its operand. Where the operand has more than
one grade, the partner stops with a message that shows the operand (D4 a). A build without
assertions does no scan, and there a mixed operand gets a value that means nothing.

The message prints the operand, so the partner calls `$` on the path where the check fails. A
count of the emitted C folds each callee, so the count of the partner under assertions holds that
`$` too, although it runs only on a stop.

P04 gives the partner a typed form for each basis-set type. Here that form reads the same two
tables, through typed forms of the two steps. The typed steps stay private, as the whole steps
do. The type of the typed partner holds the bases that the two tables reach in turn. A type of
one grade cannot hold a mixed value, so its partner does no scan. A type of several grades does
the scan under assertions, as the whole form does.

### Order of edits

Other edits land in this order against the edits below:

- P14, `typed-sums`, P04, `basis-set-forms`, P01, `cayley-derivation`, and P08,
  `compound-tables`, land first, in the order that P08 gives. The tables below read `applyMap`
  of P01. The first edit quotes `CAYLEY_CONTAINER` of P08, and the edit of the conformal calls
  quotes the call of `⊡` of P08.
- The edit of the two typed templates quotes them as P08 leaves them. The edit of the typed
  partner quotes its comment of P08 and its body of P04. The two edits of `tests/suites.nim`
  quote the check and the test of the typed partner, as P08 leaves them.
- P12, `cayley-cells`, holds each cell of a table in place, and lands after this change (D33 b).
  This change builds the cells of `constructSignPartner` as `@[...]`. So P12 writes
  `BasisSigned(...).toBasesSigned` there.
- The change `partner-guard` quotes the same two lines of `⊛`, so it is void once this change
  lands. If it lands first, this change quotes its lines, and so puts its own check in place of
  that assert.
- The change `doc-comments` writes a line in `pga.nim` that says `partner` reads grade at run
  time. That line is stale once this change lands. Whichever of the two lands second rewrites it
  as `Requires single-grade multivector; assertions stop on mixed grade, which has no partner.`
- The change `doc-comments-2` adds to the doc of `grade` that `⊛` calls it per object. Once this
  change lands, `⊛` calls it under assertions alone. Whichever of the two lands second writes that
  clause as `` `⊛` calls it under assertions, at types of several grades``.
- The change `imports-narrow` names each symbol that `pga/operators.nim` imports. Whichever of
  the two lands second adds `CAYLEY_PARTNER_CONTAINER` and `CAYLEY_PARTNER_MEET` to the
  conformal import of `cayleys`, in the merged import of P08.

## Edit `pga/cayleys.nim`

```nim
    CAYLEY_CONTAINER*: Cayley2D =
      CAYLEYS_INTERIOR.base.weight.right.applyMap(CAYLEY_CARRIER, Chirality.Right)
```

```nim
    CAYLEY_CONTAINER*: Cayley2D =
      CAYLEYS_INTERIOR.base.weight.right.applyMap(CAYLEY_CARRIER, Chirality.Right)
    CAYLEY_PARTNER_CONTAINER*: Cayley2D = block:
      # Apply sign to left operand alone, by grade of its term.
      #   Container is quadratic, so sign on both operands would cancel.
      #   Sign on one operand is exact for operand of single grade.
      #   Signed container binds before second map: VM of Nim 2.4.0 stops at 6D where one map
      #     feeds next directly, on `stack frame too large`.
      let
        antidual = CAYLEYS_DUAL.anti.right
        antidual_signed = antidual.applyMap(constructSignPartner())
        container_signed = CAYLEY_CONTAINER.applyMap(antidual_signed, Chirality.Left)
      container_signed.applyMap(antidual, Chirality.Right)
    CAYLEY_PARTNER_MEET*: Cayley2D =
      CAYLEYS_WEDGE.anti.applyMap(CAYLEY_CARRIER, Chirality.Right)
```

The map of the sign is a constructor of its own, as each map of the basis is. Only the conformal
tables read it. The signed container has a binding of its own, so that the tables build at cga6d
too.

## Edit `pga/cayleys.nim`

```nim



#[ Basis Transformations ]#
```

```nim


when IS_CONFORMAL:
  func constructSignPartner(): Cayley1D {.compileTime, noinit.} =
    ## Construct Cayley table for sign of partner, i.e. (-1)^(grade(𝐦)+1) 𝐦.
    for b in Basis:
      result[b] = @[BasisSigned(basis: b, is_negated: int(b.grade) mod 2 == 0)]



#[ Basis Transformations ]#
```

## Edit `pga/operators.nim`

```nim
import std/[macros, math, options]
```

```nim
import std/[macros, math]
```

## Edit `pga/operators.nim`

```nim
  as_unary: static[bool] = false;
): untyped =
  ## Construct multivector product variant using provided Cayley table.
```

```nim
  as_unary: static[bool] = false;
  as_private: static[bool] = false;
): untyped =
  ## Construct multivector product variant using provided Cayley table.
  ##   Private variant serves as step of exported operator, as partner's two tables do.
```

## Edit `pga/operators.nim`

```nim
    body = assignments,
    is_quoted = true,
    is_public = true,
  )



#[ Operator Definitions ]#
```

```nim
    body = assignments,
    is_quoted = true,
    is_public = not as_private,
  )



#[ Operator Definitions ]#
```

The two steps are generated operators, so their calls stand with the calls of the carrier and
the container.

## Edit `pga/operators.nim`

```nim
  defineOperator(
    symbols = "⊡",
    docs = "Get container of multivector, i.e. 𝐦 ∧ (𝐦⊟)☆.",
    cayley = CAYLEY_CONTAINER,
    as_unary = true,
  )
```

```nim
  defineOperator(
    symbols = "⊡",
    docs = "Get container of multivector, i.e. 𝐦 ∧ (𝐦⊟)☆.",
    cayley = CAYLEY_CONTAINER,
    as_unary = true,
  )
  defineOperator(
    symbols = "partnerContainer",
    docs = "Get first step of partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡.",
    cayley = CAYLEY_PARTNER_CONTAINER,
    as_unary = true,
    as_private = true,
  )
  defineOperator(
    symbols = "partnerMeet",
    docs = "Multiply multivectors through exterior antiproduct with carrier, i.e. 𝐦 ∨ 𝐧⊟.",
    cayley = CAYLEY_PARTNER_MEET,
    as_private = true,
  )
```

The first step lands in a variable declared `noinit`. The compiler zero-fills the result of a
call that is the operand of a second call, and the variable takes no such fill.

## Edit `pga/operators.nim`

```nim
  func `⊛`*(m: Multivector): Multivector =
    ## Get partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    let sign = Coefficient(-1^(int(m.grade.get) + 1))
    sign * ⊡(☆m) ∨ ⊟m
```

```nim
  func `⊛`*(m: Multivector): Multivector {.inline, noinit.} =
    ## Get partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    ##   Sign follows grade of each term, so operand must have single grade.
    ##   Mixed grade has no defined partner; assertions stop on it, at cost of one grade scan.
    ##   Without assertions, mixed grade gets value with no meaning.
    when compileOption("assertions"):
      doAssert not m.isMixed, "Partner requires multivector of single grade; got `" & $m & "`."
    var container {.noinit.} = partnerContainer(m)  # Compiler zero-fills nested call result.
    partnerMeet(container, m)
```

The check reads `isMixed` of `pga/multivectors.nim`, which reads `std/options` there. So
`pga/operators.nim` needs no import of `std/options`, and a caller needs none either.

P04 writes each typed form of one table through a template, and each template exports its form.
The typed steps of the partner stay private, as the whole steps do. So the two templates of
products take `as_private`, as `defineOperator` does.

## Edit `pga/operators.nim`

```nim
template defineProductTyped(symbol, cayley: untyped) =
  ## Define typed form of product `symbol`: any two types in, type that `cayley` reaches out.
  func symbol*[A, B: static Bases](
    m: MultivectorOf[A], n: MultivectorOf[B],
  ): typeof(zeroNamed[basesMultiplied(cayley, A, B)]()) {.inline, noinit.} =
    ## Multiply multivectors of any types, returning bases their Cayley table reaches.
    emitMultipliedByBasis(cayley, basesMultiplied(cayley, A, B), A, B, result, m, n)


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
    emitMultipliedByBasis(cayley, basesMultiplied(cayley, A, A), A, A, result, m, m)
```

```nim
template defineProductTyped(symbol, cayley: untyped, as_private = false) =
  ## Define typed form of product `symbol`: any two types in, type that `cayley` reaches out.
  ##   Private variant serves as step of exported operator, as partner's two tables do.
  ##     Cost: signature stands twice, since template cannot choose export mark of its function.
  when as_private:
    func symbol[A, B: static Bases](
      m: MultivectorOf[A], n: MultivectorOf[B],
    ): typeof(zeroNamed[basesMultiplied(cayley, A, B)]()) {.inline, noinit.} =
      ## Multiply multivectors of any types, returning bases their Cayley table reaches.
      emitMultipliedByBasis(cayley, basesMultiplied(cayley, A, B), A, B, result, m, n)
  else:
    func symbol*[A, B: static Bases](
      m: MultivectorOf[A], n: MultivectorOf[B],
    ): typeof(zeroNamed[basesMultiplied(cayley, A, B)]()) {.inline, noinit.} =
      ## Multiply multivectors of any types, returning bases their Cayley table reaches.
      emitMultipliedByBasis(cayley, basesMultiplied(cayley, A, B), A, B, result, m, n)


template defineProductUnaryTyped(symbol, cayley: untyped, as_private = false) =
  ## Define typed form of unary product `symbol`: any type in, type that `cayley` reaches out.
  ##   Product reads its one operand on both sides, as `as_unary` of `defineOperator` does.
  ##     So one template serves each squared norm and each chain folded to one product table.
  ##   Private variant serves as step of exported operator, as partner's two tables do.
  ##     Cost: signature stands twice, since template cannot choose export mark of its function.
  ##   Cost: each form takes this shared doc, which names no operator; its alias names it.
  ##     Template substitutes no parameter into doc comment, so doc per operator needs macro.
  when as_private:
    func symbol[A: static Bases](
      m: MultivectorOf[A],
    ): typeof(zeroNamed[basesMultiplied(cayley, A, A)]()) {.inline, noinit.} =
      ## Multiply multivector of any type by itself through Cayley table, returning bases reached.
      emitMultipliedByBasis(cayley, basesMultiplied(cayley, A, A), A, A, result, m, m)
  else:
    func symbol*[A: static Bases](
      m: MultivectorOf[A],
    ): typeof(zeroNamed[basesMultiplied(cayley, A, A)]()) {.inline, noinit.} =
      ## Multiply multivector of any type by itself through Cayley table, returning bases reached.
      emitMultipliedByBasis(cayley, basesMultiplied(cayley, A, A), A, A, result, m, m)
```

The typed partner reads the two typed steps, as the whole partner reads the whole steps. A type
of several grades holds the check of single grade under assertions, as the whole form does. The
type decides at build time, so the partner of a type of one grade compiles no scan.

## Edit `pga/operators.nim`

```nim
# Partner, built from others above, takes any type through typed forms of those others.
#   So its type is what their tables reach in turn, which may hold bases where terms cancel.

when IS_CONFORMAL:
  func `⊛`*[B: static Bases](m: MultivectorOf[B]): auto {.inline.} =
    ## Get partner of multivector of any type, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    let sign = Coefficient(-1^(int(m.toMultivector.grade.get) + 1))
    sign * ⊡(☆m) ∨ ⊟m
```

```nim
# Partner takes any type through typed forms of its two steps, which stay private as full ones do.
#   So its type is what their two tables reach in turn, which may hold bases where terms cancel.

when IS_CONFORMAL:
  defineProductUnaryTyped(partnerContainer, CAYLEY_PARTNER_CONTAINER, as_private = true)
  defineProductTyped(partnerMeet, CAYLEY_PARTNER_MEET, as_private = true)

  func `⊛`*[B: static Bases](m: MultivectorOf[B]): auto {.inline, noinit.} =
    ## Get partner of multivector of any type, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    ##   Type of one grade holds no mixed-grade value, so it runs no check.
    ##     Read in emitted C of `Multivector2` at cga5d: no scan, and no fill of `container`.
    ##   Type of several grades stops on mixed grade under assertions, as full form does.
    func isMixed(bases: Bases): bool {.compileTime.} =
      ## Determine if bases hold more than one grade, so their type can hold mixed-grade value.
      for b in bases:
        for c in bases:
          if b.grade != c.grade: return true

    # Stop on mixed grade where type can hold it, since mixed grade has no defined partner.
    when compileOption("assertions") and isMixed(B):
      doAssert not m.toMultivector.isMixed,
        "Partner requires multivector of single grade; got `" & $m.toMultivector & "`."

    # Read two folded tables in chain, as full form does.
    var container {.noinit.} = partnerContainer(m)  # Compiler zero-fills nested call result.
    partnerMeet(container, m)
```

P04's suite checks the partner as an operator built from others, whose type may hold bases that
no sample reaches. Here the partner reads two tables in chain. Its type holds exactly the bases
that its samples of vectors and bivectors reach. So the partner takes the check of each map, and
the check of operators built from others then has no caller.

## Edit `tests/suites.nim`

```nim
template checkTypedComposed(operator: untyped, A: static Bases) =
  ## Check typed `operator` built from others, on samples over `A`, equals full `operator` exactly.
  ##   Also check its type holds each basis that full `operator` reaches.
  block:
    var reached: Bases
    for _ in 0 ..< SAMPLES:
      let
        m = sampleOf[A]()
        full = operator(m.toMultivector)
      checkSame(operator(m), full)
      for b in Basis:
        if full[b] != 0: reached.incl(b)
    check reached <= basesType(operator(sampleOf[A]()))


template checkTypedMaps(A: static Bases) =
```

```nim
template checkTypedMaps(A: static Bases) =
```

## Edit `tests/suites.nim`

```nim
  test "Partner, built from others: equals full form exactly":
    when IS_RIGID: skip()  # RGA holds no round object, so no partner.
    when IS_CONFORMAL:
      # Partner reads grade of its operand, so k-vectors alone.
      checkTypedComposed(`⊛`, VECTORS)
      checkTypedComposed(`⊛`, BIVECTORS)
```

```nim
  test "Partner, two tables in chain: equals full form exactly, typed by bases they reach":
    when IS_RIGID: skip()  # RGA holds no round object, so no partner.
    when IS_CONFORMAL:
      # Partner folds sign by grade of each term, so samples of one grade alone.
      checkTypedMap(`⊛`, VECTORS)
      checkTypedMap(`⊛`, BIVECTORS)
```
