# Partner as two folded tables, on the Nimony port

This is P03 written on P21, P04, P01 and P08. The two tables are those of `change.md`.

- **One constructor folds the sign.** `constructPartnerContainer` applies the sign and both duals in
  one chain. For Nim 2, the signed table needs a name of its own, so that the tables build at 6D.
- **Both steps are operators that the umbrella hides.** `defineOperator` writes each one for any
  type, as it writes each other operator. So it needs no `as_private`.
- **`pga/compounds.nim` keeps the partner.** Its type names both steps, which the plugin writes in
  `pga/operators.nim`.
- **A type of one grade runs no scan.** The condition spells the grades by their masks, since `when`
  folds those.
- **The suite holds the chain within the tolerance.** The two tables add the terms of the chain in
  another order, so from 5D on some last places differ. At cga5d the worst of 2 000 bivectors
  differs by 2.5 · 10⁻¹³ of its size, under both compilers. Typed and whole operands still give the
  same bits.

### Evidence

The program of `comparison.md` prints the partner of 20 samples of each grade, whole, typed and
through its alias. The bits are those of P03 for Nim 2, at each conformal algebra. With `-d:mixed`,
an operand of two grades stops it under both compilers, with the message of `change.md`, at each
conformal algebra. A sign planted wrong shows in this program, and fails the test of the chain.

The program of P04 agrees with P03 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine.

## Edit `pga.nim`

```nim
export operators
```

```nim
export operators except partnerContainer, partnerMeet
```

## Edit `pga/cayleys.nim`

```nim
  container*: Cayley2D  # Conformal only.
```

```nim
  container*: Cayley2D  # Conformal only.
  partner_container*: Cayley2D  # Conformal only.
  partner_meet*: Cayley2D  # Conformal only.
```

## Edit `pga/cayleys.nim`

```nim
    carrier_co = carrier.applyMap(dual.anti.right)
```

```nim
    carrier_co = carrier.applyMap(dual.anti.right)
    container = interior.base.weight.right.applyMap(carrier, Chirality.Right)
```

## Edit `pga/cayleys.nim`

```nim
    container: interior.base.weight.right.applyMap(carrier, Chirality.Right),
```

```nim
    container: container,
    partner_container: constructPartnerContainer(container, dual.anti.right),
    partner_meet: wedge.anti.applyMap(carrier, Chirality.Right),
```

## Edit `pga/cayleys.nim`

```nim
  template CAYLEY_CONTAINER*: Cayley2D = CAYLEYS.container  ## Read table of container.
```

```nim
  template CAYLEY_CONTAINER*: Cayley2D = CAYLEYS.container  ## Read table of container.
  template CAYLEY_PARTNER_CONTAINER*: Cayley2D = CAYLEYS.partner_container
    ## Read table of first step of partner.
  template CAYLEY_PARTNER_MEET*: Cayley2D = CAYLEYS.partner_meet
    ## Read table of second step of partner.
```

## Edit `pga/compounds.nim`

```nim
## Each other compound reads one table, since maps fold chain of tables into it. Partner takes sign
##   from grade of its operand, which no table holds.
```

```nim
## Each other compound reads one table, since maps fold chain of tables into it. Partner reads two:
##   its operand stands three times in product, and table takes two operands at most.
```

## Edit `pga/compounds.nim`

```nim
import std/[math, options]
```

```nim
import std/assertions
```

## Edit `pga/compounds.nim`

```nim
  func `⊛`*[B: static Bases](m: MultivectorOf[B]): typeof(⊡(☆m) ∨ ⊟m) {.untyped.} =
    ## Get partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    let exponent = int(m.toMultivector.grade.get) + 1
    {.assume: exponent >= 0.}  # Power takes natural exponent, and grade counts bases.
    let sign = Coefficient(-1^exponent)
    sign * ⊡(☆m) ∨ ⊟m
```

```nim
  template isOneGrade(bases: untyped): bool {.untyped.} =
    ## Determine if set lies in one grade, so its type holds no value of mixed grade.
    ##   Spells each grade out by masks, since `when` folds those and walks no set.
    ##     Cost: grade past highest one reads highest again.
    (bases.mask and not SETS_NAMED.by_grade[0].mask) == 0'u64 or
      (bases.mask and not SETS_NAMED.by_grade[1].mask) == 0'u64 or
      (bases.mask and not SETS_NAMED.by_grade[2].mask) == 0'u64 or
      (bases.mask and not SETS_NAMED.by_grade[3].mask) == 0'u64 or
      (bases.mask and not SETS_NAMED.by_grade[min(4, DIMENSIONS)].mask) == 0'u64 or
      (bases.mask and not SETS_NAMED.by_grade[min(5, DIMENSIONS)].mask) == 0'u64 or
      (bases.mask and not SETS_NAMED.by_grade[min(6, DIMENSIONS)].mask) == 0'u64


  func `⊛`*[B: static Bases](m: MultivectorOf[B]): typeof(partnerMeet(partnerContainer(m), m))
    {.inline, untyped.} =
    ## Get partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡ ∨ 𝐦⊟.
    ##   Sign follows grade of each term, so operand must have single grade.
    ##   Mixed grade has no defined partner; assertions stop on it, at cost of one grade scan.
    ##     Type of one grade holds no mixed value, so it runs no scan.
    ##   Without assertions, mixed grade gets value with no meaning.
    when not isOneGrade(B):
      assert not m.toMultivector.isMixed,
        "Partner requires multivector of single grade; got `" & $m.toMultivector & "`."
    partnerMeet(partnerContainer(m), m)
```

## Edit `pga/constructions.nim`

```nim
  )



#[ Basis Transformations ]#

func complement(b: Basis, chirality: Chirality): BasisSigned =
```

```nim
  )



func constructPartnerContainer*(container: Cayley2D, dual_anti: Cayley1D): Cayley2D =
  ## Construct Cayley table for first step of partner, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡.
  ##   Apply sign to left operand alone, by grade of its term.
  ##     Container is quadratic, so sign on both operands would cancel.
  ##     Sign on one operand is exact for operand of single grade.
  var sign = default(Cayley1D)
  for b in Basis:
    sign[b] = BasisSigned(basis: b, is_negated: int(b.grade) mod 2 == 0).toBasesSigned
  container
    .applyMap(dual_anti.applyMap(sign), Chirality.Left)
    .applyMap(dual_anti, Chirality.Right)



#[ Basis Transformations ]#

func complement(b: Basis, chirality: Chirality): BasisSigned =
```

## Edit `pga/operators.nim`

```nim
    as_unary = true,
  )

defineOperator(
```

```nim
    as_unary = true,
  )
  # Umbrella hides both steps of partner, which `compounds` reads in chain.
  defineOperator(
    symbols = "partnerContainer",
    docs = "Get first step of partner of multivector, i.e. (-1)^(grade(𝐦)+1) (𝐦☆)⊡.",
    cayley = CAYLEY_PARTNER_CONTAINER,
    as_unary = true,
  )
  defineOperator(
    symbols = "partnerMeet",
    docs = "Multiply multivectors through exterior antiproduct with carrier, i.e. 𝐦 ∨ 𝐧⊟.",
    cayley = CAYLEY_PARTNER_MEET,
  )

defineOperator(
```

## Edit `tests/suites.nim`

```nim
  test "Partner, built from others: equals its chain over full form exactly":
    when IS_RIGID: skip()  # RGA holds no round object, so no partner.
    when IS_CONFORMAL:
      # Partner reads grade of its operand, so k-vectors alone.
      checkTyped(`⊛`, chainPartnerVector, VECTORS, as_exact = false)
      checkTyped(`⊛`, chainPartnerBivector, BIVECTORS, as_exact = false)
      check typeof(⊛sampleOf[static(VECTORS)]()) is Multivector1
```

```nim
  test "Partner, two tables in chain: equals full form exactly, typed by bases they reach":
    when IS_RIGID: skip()  # RGA holds no round object, so no partner.
    when IS_CONFORMAL:
      # Partner folds sign by grade of each term, so samples of one grade alone.
      checkTypedMap(`⊛`, VECTORS)
      checkTypedMap(`⊛`, BIVECTORS)


  test "Partner, two tables in chain: equals its chain within tolerance":
    when IS_RIGID: skip()  # RGA holds no round object, so no partner.
    when IS_CONFORMAL:
      # Tables add terms of chain in another order, so last places differ from 5D on.
      for _ in 0..<SAMPLES:
        let
          m = sampleOf[static(VECTORS)]().toMultivector
          n = sampleOf[static(BIVECTORS)]().toMultivector
        check ⊛m =~ chainPartnerVector(m)
        check ⊛n =~ chainPartnerBivector(n)
```
