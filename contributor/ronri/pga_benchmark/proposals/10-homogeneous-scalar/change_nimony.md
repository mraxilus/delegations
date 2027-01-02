# Arithmetic of homogeneous scalars, on the Nimony port

This is P10 written on P21 and P04. Each function and each absent value is that of `change.md`.

- **The plugin derives each form under ⟇.** `defineAnti` takes a function as its block. The plugin
  writes it once as it stands, and once with each name that the complement swaps.
- **The squares stand with the tables.** `constructSquares` builds ε² of both products in the one
  constant that holds every table, and holds them to rev(n) det 𝖌 there. It also holds that the
  complement swaps 𝟏 and 𝟙 with no sign, which the plugin rests on. A constant of its own would
  build and run one more program.
- **One `|⊘`.** The radius norm has one form for any type.
- **No mathematics of C.** Nimony has its own `sin`, `cos`, `exp` and `hypot`. So a result can
  differ from Nim 2 in its last places.

### Evidence

The program of `comparison.md` runs each function on a grid of 100 pairs and on 300 samples, at all
nine algebras, and at cga3d with 32-bit floats. It prints 6 801 lines in each RGA and 7 201 in each
CGA. The same results are absent as in P10 for Nim 2, and 85 to 93% of the lines hold the same bits.
At 64 bits the others lie within 6 · 10⁻¹⁵ of their size, and at 32 bits within 1.4 · 10⁻⁶. Against
it, 11 tangents at cga4d and at cga5d hold a part that is zero under one compiler, and at most
6 · 10⁻¹⁷ under the other. Three planted faults show at cga4d. They are a lost sign of ε² in `sin`,
coefficients that the plugin does not swap, and a lost sign of ε² in the tables, which stops the
build.

The program of P04 agrees with P10 for Nim 2 too, over each named type, at all nine algebras and at
cga3d with 32-bit floats. So does the program of P21, over whole multivectors, at rga3d, rga4d,
cga3d and cga5d. The size of the type of no bases alone differs, as P04 says. The suites of the
library pass at all nine. Equation 4.45 no longer skips in the conformal ones.

## Edit `pga.nim`

```nim
import ./pga/[algebra, cayleys, compounds, multivectors, operators]
```

```nim
import ./pga/[algebra, cayleys, compounds, multivectors, operators, scalars]
```

## Edit `pga.nim`

```nim
export operators
```

```nim
export operators except coefficientOr
export scalars
```

## Edit `pga.nim`

```nim
    ## Get radius norm of multivector.
```

```nim
    ## Get radius norm of multivector.
    ##   Unwrap it, then divide by weight norm for radius of round object, i.e. r = ‖𝐦‖⊘ / ‖𝐦‖∘.
```

## Edit `pga/cayleys.nim`

```nim
  carrier*: Cayley1D  # Conformal only.
```

```nim
  carrier*: Cayley1D  # Conformal only.
  squares_wedge_dot*: Spatial[Coefficient]
```

## Edit `pga/cayleys.nim`

```nim
    )
  CayleysAll(
```

```nim
    )
    reverse = Spatial[Cayley1D](
      base: constructReverse(Spatiality.Base),
      anti: constructReverse(Spatiality.Anti),
    )
    wedge_dot = Spatial[Cayley2D](
      base: constructProductGeometric(wedges_trans.base),
      anti: constructProductGeometric(wedges_trans.anti),
    )
  CayleysAll(
```

## Edit `pga/cayleys.nim`

```nim
    reverse: Spatial[Cayley1D](
      base: constructReverse(Spatiality.Base),
      anti: constructReverse(Spatiality.Anti),
    ),
```

```nim
    reverse: reverse,
```

## Edit `pga/cayleys.nim`

```nim
    wedge_dot: Spatial[Cayley2D](
      base: constructProductGeometric(wedges_trans.base),
      anti: constructProductGeometric(wedges_trans.anti),
    ),
```

```nim
    wedge_dot: wedge_dot,
```

## Edit `pga/cayleys.nim`

```nim
    carrier: constructCarrier(wedge.base),
```

```nim
    carrier: constructCarrier(wedge.base),
    squares_wedge_dot: constructSquares(wedge_dot, exomorphism_metric, reverse, complement),
```

## Edit `pga/cayleys.nim`

```nim
  ## TODO: Document.
template CAYLEY_ATTITUDE*: Cayley1D = CAYLEYS.attitude  ## TODO: Document.
```

```nim
  ## TODO: Document.
template SQUARES_WEDGE_DOT*: Spatial[Coefficient] = CAYLEYS.squares_wedge_dot
  ## Read ε² of 𝟙 ⟑ 𝟙 = ε²𝟏, and of 𝟏 ⟇ 𝟏 = ε²𝟙.
template CAYLEY_ATTITUDE*: Cayley1D = CAYLEYS.attitude  ## TODO: Document.
```

## Edit `pga/constructions.nim`

```nim
  cayley.applyConstant(Basis.vectorLast.toSigned, Chirality.Right)



#[ Basis Transformations ]#

func complement(b: Basis, chirality: Chirality): BasisSigned =
```

```nim
  cayley.applyConstant(Basis.vectorLast.toSigned, Chirality.Right)



func constructSquare(
  wedge_dot: Cayley2D; exomorphism, reverse: Cayley1D; unit, element: Basis
): Coefficient =
  ## Construct square of non-unit element of homogeneous scalar under (anti)product.
  ##   I.e. ε² of 𝟙 ⟑ 𝟙 = ε²𝟏 under geometric product, or of 𝟏 ⟇ 𝟏 = ε²𝟙 under antiproduct.
  ##   Unit must be identity of product, so pair closes under it.
  let
    element_signed = element.toSigned.toBasesSigned
    square = wedge_dot[element][element]
  doAssert wedge_dot[unit][element] == element_signed and
      wedge_dot[element][unit] == element_signed,
    &("Provided product whose unit is not identity; got `", wedge_dot[unit][element], "`.")
  doAssert square.len <= 1 and (square.len == 0 or square[0].basis == unit),
    &("Provided product whose square leaves unit; got `", square, "`.")
  result =
    if square.len == 0: 0.0
    elif square[0].is_negated: -1.0
    else: 1.0

  # Hold square against metric, since 𝟙 ⟑ 𝟙 = rev(n) det 𝖌 for any dimension and metric.
  #   𝟙 ⟑ 𝟙̃ = (𝟙 ∙ 𝟙)𝟏, where 𝟙 ∙ 𝟙 = det 𝖌 is entry of 𝐆 on 𝟙, and 𝟙̃ = rev(n) 𝟙.
  #   Check is short path from 𝐆; table is long path from 𝐆, through dual and transwedges.
  #   Cost: check trusts 𝐆, as both paths start there.
  let determinant = exomorphism[element]
  var square_metric = Coefficient(0.0)
  if determinant.len > 0:
    square_metric = if determinant[0].is_negated xor reverse[element][0].is_negated: -1.0 else: 1.0
  doAssert result == square_metric,
    &("Square of product table must equal rev(n) det 𝖌; got `", result, "`.")


func constructSquares*(
  wedge_dots: Spatial[Cayley2D];
  exomorphisms, reverses: Spatial[Cayley1D];
  complements: Chiral[Cayley1D]
): Spatial[Coefficient] =
  ## Construct square of non-unit element under each product, which complement makes equal.
  ##   Also hold that complement swaps 𝟏 and 𝟙 with no sign, as plugin swaps their names.
  for (b, b_complement) in [(Basis.scalar, Basis.scalarAnti), (Basis.scalarAnti, Basis.scalar)]:
    let
      element = b_complement.toSigned.toBasesSigned
      (left, right) = (complements.left[b], complements.right[b])
    doAssert left == element and right == element,
      &("Complement must swap `", b, "` for `", b_complement, "`, unsigned; got `", left,
        "` and `", right, "`.")
  result = Spatial[Coefficient](
    base: constructSquare(
      wedge_dots.base, exomorphisms.base, reverses.base, Basis.scalar, Basis.scalarAnti
    ),
    anti: constructSquare(
      wedge_dots.anti, exomorphisms.anti, reverses.anti, Basis.scalarAnti, Basis.scalar
    ),
  )
  doAssert result.base == result.anti,
    &("Complement must carry ⟑ to ⟇, so squares agree; got `", result.base,
      "` and `", result.anti, "`.")



#[ Basis Transformations ]#

func complement(b: Basis, chirality: Chirality): BasisSigned =
```

## Edit `pga/deps/emitters.nim`

```nim
  result = toTree(code, n.info)



proc transform(n: NifCursor): NifBuilder =
  ## Emit what template asks for.
  case pluginName(n)
```

```nim
  result = toTree(code, n.info)



#[ Functions under Antiproduct ]#

proc toComplement(name: string): string =
  ## Swap name for one that complement carries it to, where it swaps 𝟏 and 𝟙.
  ##   I.e. bases, coefficients on them, squares under each product, and products.
  case name
  of "scalar": "scalarAnti"
  of "scalarAnti": "scalar"
  of "s": "t"
  of "t": "s"
  of "base": "anti"
  of "anti": "base"
  of "⟑": "⟇"
  of "⟇": "⟑"
  else: name

proc addCallComplement(tree: var NifBuilder; n: NifCursor; name: string) =
  ## Add copy of call under name given, with complement of each argument.
  var children = n
  tree.copyInto(children):
    tree.addIdent name
    skip children
    while children.hasMore:
      tree.addComplement children
      skip children

proc addComplement(tree: var NifBuilder; n: NifCursor) =
  ## Add copy of code, where complement swaps each name that it carries.
  ##   Call of function with form under antiproduct becomes call of that form, so compositions
  ##     follow: `when declared(inverseAnti): inverseAnti(m) else: inverse(m)`.
  if n.kind == Ident: tree.addIdent toComplement(n.identText)
  elif n.exprKind in {CallX, CmdX} and firstChild(n).kind == Ident:
    let name = firstChild(n).identText & "Anti"
    tree.withTree WhenS, n.info:
      tree.withTree ElifU, n.info:
        tree.withTree CallX, n.info:
          tree.addIdent "declared"
          tree.addIdent name
        tree.withTree StmtsS, n.info:
          tree.addCallComplement n, name
      tree.withTree ElseU, n.info:
        tree.withTree StmtsS, n.info:
          tree.addCallComplement n, toComplement(firstChild(n).identText)
  elif n.kind == TagLit:
    var children = n
    tree.copyInto(children):
      while children.hasMore:
        tree.addComplement children
        skip children
  else: tree.addSubtree n

proc emitAnti(n: NifCursor): NifBuilder =
  ## Emit function of homogeneous scalar, and its form under antiproduct.
  ##
  ## Input: `(stmts defineAnti <docs> (stmts (func <name> …)))`, before any check of its names.
  ##
  ## Output: function as written, then function `<name>Anti` with `docs`, whose body is complement.
  ##   Compiler keeps no text of comment, so docs of both forms are for reader of source alone.
  var args = callArgs(n)
  skip args
  let definition = firstChild(args)
  result = createTree()
  result.withTree StmtsS, n.info:
    result.addSubtree definition
    var children = definition
    result.copyInto(children):
      result.addIdent children.identText & "Anti"
      skip children
      while children.hasMore:
        result.addComplement children
        skip children



proc transform(n: NifCursor): NifBuilder =
  ## Emit what template asks for.
  case pluginName(n)
```

## Edit `pga/deps/emitters.nim`

```nim
  of "combineOperands": result = emitCombination(n)
```

```nim
  of "combineOperands": result = emitCombination(n)
  of "defineAnti": result = emitAnti(n)
```

## Edit `pga/multivectors.nim`

```nim
    ## Define generalised dual numbers for n-dimensional PGA.
```

```nim
    ## Define homogeneous scalar s𝟏 + t𝟙 for n-dimensional PGA.
```

## Edit `pga/multivectors.nim`

```nim
  result[b] = scalar
```

```nim
  result[b] = scalar


func initMultivectorScalars*(s, t: Coefficient): MultivectorScalars {.noinit.} =
  ## Initialize homogeneous scalar as s𝟏 + t𝟙.
  result.elements[0] = s
  result.elements[1] = t
```

## Edit `pga/operators.nim`

```nim
template coefficientOr[B: static Bases](m: MultivectorOf[B]; b: Basis): Coefficient =
  ## Read coefficient of basis, or zero where type of multivector lacks it.
```

```nim
template coefficientOr*[B: static Bases](m: MultivectorOf[B]; b: Basis): Coefficient =
  ## Read coefficient of basis, or zero where type of multivector lacks it.
  ##   `scalars` reads it too, for radius norm, and umbrella hides it.
```

## Edit `pga/operators.nim`

```nim
    result[Basis.scalarAnti] = (`|□²`m).coefficientOr(Basis.scalarAnti).sqrt


  func `|⊘`*[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline, untyped.} =
    ## Get radius norm of multivector.
    ##   Taken from antidot to avoid square root of negative.
    result = default(MultivectorScalars)
    result[Basis.scalarAnti] = (`|⊘²`m).coefficientOr(Basis.scalarAnti).sqrt
```

```nim
    result[Basis.scalarAnti] = (`|□²`m).coefficientOr(Basis.scalarAnti).sqrt
```

## Add `pga/scalars.nim`

```nim
## Define functions of homogeneous scalar s𝟏 + t𝟙 under each product, for any algebra.
##
## Map of names to Lengyel's `DualNum` (`TSDualNum.h`, Terathon Math Library) and notation:
##   Where `DualNum` lacks function, Lengyel column names Table 3.4 of book, page 126.
##
##   |-----------------|-----------------|-----------------|
##   | Name            | Lengyel         | Notation        |
##   |-----------------|-----------------|-----------------|
##   | power           | Table 3.4       | 𝐦⟑ⁿ             |
##   | powerAnti       | Table 3.4       | 𝐦⟇ⁿ             |
##   | inverse         | Inverse         | 𝐦⟑⁻¹            |
##   | inverseAnti     | AntiInverse     | 𝐦⟇⁻¹            |
##   | sqrt            | Sqrt            | ⟑√𝐦             |
##   | sqrtAnti        | AntiSqrt        | ⟇√𝐦             |
##   | sqrtInverse     | InverseSqrt     | (⟑√𝐦)⟑⁻¹        |
##   | sqrtInverseAnti | AntiInverseSqrt | (⟇√𝐦)⟇⁻¹        |
##   | exp             | Exp             | exp⟑𝐦           |
##   | expAnti         | AntiExp         | exp⟇𝐦           |
##   | sin             | Sin             | sin⟑𝐦           |
##   | sinAnti         | AntiSin         | sin⟇𝐦           |
##   | cos             | Cos             | cos⟑𝐦           |
##   | cosAnti         | AntiCos         | cos⟇𝐦           |
##   | tan             | Tan             | tan⟑𝐦           |
##   | tanAnti         | AntiTan         | tan⟇𝐦           |
##   | sinh            | Table 3.4       | sinh⟑𝐦          |
##   | sinhAnti        | Table 3.4       | sinh⟇𝐦          |
##   | cosh            | Table 3.4       | cosh⟑𝐦          |
##   | coshAnti        | Table 3.4       | cosh⟇𝐦          |
##   | tanh            | Table 3.4       | tanh⟑𝐦          |
##   | tanhAnti        | Table 3.4       | tanh⟇𝐦          |
##   | /               | operator /      | 𝐦 ⟇ 𝐧⟇⁻¹        |
##   |-----------------|-----------------|-----------------|
##
## Square ε² of 𝟙 under geometric product, i.e. 𝟙 ⟑ 𝟙 = ε²𝟏, fixes arithmetic of pair:
##   0 under rigid metric, so pair is dual number, as Lengyel's `DualNum` is;
##   -1 at cga4d and cga5d, so pair is complex number;
##   +1 at cga3d and cga6d, so pair is split-complex number.
##   Symbol follows dual unit ε of `DualNum`, which writes pair s + tε with ε² = 0.
##   Coefficients s and t lie on 𝟏 and 𝟙, as basis table of `algebra.nim` names them.
## Squares are constructed from product tables, in constant that holds all tables.
## Each function is written once in ε², as f on eigenvalues of pair.
##   Dual form reduces to Lengyel's, complex to principal complex function, split-complex to f on
##     each idempotent.
##   Cost: ε² outside -1..1 needs scaling by its root, which no metric of library gives.
##   Power alone is written in product, as repeated squaring holds in every algebra unchanged.
##     Exponent is whole alone, as Equation 3.26 proves 3.25 for positive whole n alone.
##     Cost: fractional or negative exponent takes root or inverse, as book takes them.
##   Hyperbolic tangent alone takes second form when split, scaled by e^(2 max(|s|, |t|)).
##     Form in ε², scaled by cosh² s, takes (cosh t / cosh s)² there, which passes float range.
##       It gives NaN from |t| − |s| of about 355, or |t| of 710.5 (measured 2026-12-10).
##     Cost: two forms of one function, where each other function is written once in ε².
## Each form under antiproduct is derived from its form under geometric product at compile time.
##   Complement swaps 𝟏 and 𝟙 and carries ⟑ to ⟇, as `constructAnti` carries `∧` to `∨`.
##     So `defineAnti` emits body again, with each name that `toComplement` swaps swapped.
##     Each call becomes call of its form under ⟇ where one is declared, so compositions follow.
##   Functions are not linear, so no table holds them, and derivation acts on their code.
##   Cost: body calls float function named as function of pair through its operand, e.g. `s.exp`,
##     or by module.
## Products of pairs are forms of `operators.nim`, so module writes none of them.
## Radius norm `|⊘` stands here, in both forms, as root of 𝐦∘𝐦 under antiproduct.
##   Calculation keeps one product throughout, as tangent of Section 3.2 keeps its division.
##     Root of 𝐦∙𝐦 under ⟑ for imaginary object would mix algebras of both products.
##       At cga3d and cga6d, real and imaginary radius would then square alike under each one.
##   `operators.nim` holds products of pairs that root takes, so it cannot import root.
##   Cost: one norm stands outside `operators.nim`, beside root it returns.
## Absence lives in return type, never NaN, and each function has one type in every algebra.
##   Inverse, root, inverse root, tangent, hyperbolic tangent, division and radius norm are
##     optional, as each lacks value somewhere.
##   Each unwraps by test and `get`, as `gradeAnti` does, and never by `map`.
##     Closure for `map` allocates on heap where it captures, as generated C shows.
##   Cost: root is never none at cga4d and cga5d, yet caller there unwraps it.
##   Cost: hyperbolic tangent is none at no float pair (expected), yet caller unwraps it.
##   Cost: no step guards float range, so overflow leaves ∞ or NaN in part of result.
## Root takes larger part by root and smaller by division, so neither cancels.
##   Cost: one branch on sign of s.
## Domain of root compares exactly, as no scale is in hand there.
##   Cost: 𝐦∘𝐦 of point on null cone rounds either side of zero, so caller compares at scale of 𝐦.
## Each definition precedes its use, as compiler cannot see functions that `defineAnti` emits.

import std/[math, options]

import ./[algebra, cayleys, multivectors, operators]



#[ Derivation ]#

template defineAnti(docs: static[string]; definition: untyped) {.plugin: "deps/emitters".}
  ## Define function under geometric product, and its form under antiproduct by complement.
  ##   Form under ⟇ is derived once at compile time, as each table of antiproduct is.



#[ Algebraic Family ]#

defineAnti(
  docs = "Raise homogeneous scalar to whole power under antiproduct, i.e. 𝐦⟇ⁿ, n-fold ⟇ from 𝟙.",
):
  func power*(m: MultivectorScalars, exponent: int): MultivectorScalars {.
    requires: exponent >= 0
  .} =
    ## Raise homogeneous scalar to whole power under geometric product, i.e. 𝐦⟑ⁿ, n-fold ⟑ from 𝟏.
    ##   I.e. sⁿ𝟏 + nsⁿ⁻¹t𝟙 when dual, Equation 3.25.
    ##   Exponent zero gives 𝟏 for every pair, zero pair included, as empty product.
    ##   Repeated squaring takes at most 2⌊log₂ n⌋ + 1 products, so cost grows with bits of n.
    ##     Cost: first product is by 𝟏, so one loop holds every exponent.
    result = initMultivectorScalars(s = 1.0, t = 0.0)

    # Multiply in square of each set bit of exponent, from lowest bit.
    var
      square = m
      remaining = exponent
    while remaining > 0:
      if remaining mod 2 == 1: result = result ⟑ square
      remaining = remaining div 2
      if remaining > 0: square = square ⟑ square


defineAnti(
  docs = "Get inverse of homogeneous scalar under antiproduct, i.e. 𝐦⟇⁻¹ with 𝐦 ⟇ 𝐦⟇⁻¹ = 𝟙.",
):
  func inverse*(m: MultivectorScalars): Option[MultivectorScalars] =
    ## Get inverse of homogeneous scalar under geometric product, i.e. 𝐦⟑⁻¹ with 𝐦 ⟑ 𝐦⟑⁻¹ = 𝟏.
    ##   I.e. (s𝟏 − t𝟙) / (s² − ε²t²) for 𝐦 = s𝟏 + t𝟙.
    ##   None where modulus s² − ε²t² is zero at scale of its two terms.
    ##     Zero pair has none in each algebra, as has pure 𝟙 when dual and s = ±t when split.
    let
      (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
      modulus_squared = s * s - SQUARES_WEDGE_DOT.base * t * t
      scale = s * s + abs(SQUARES_WEDGE_DOT.base) * t * t
    if abs(modulus_squared) <= TOLERANCE_ABS * scale: return none[MultivectorScalars]()
    some(initMultivectorScalars(s = s / modulus_squared, t = -t / modulus_squared))


defineAnti(
  docs = "Get principal root of homogeneous scalar under antiproduct, i.e. ⟇√𝐦 with t ≥ 0.",
):
  func sqrt*(m: MultivectorScalars): Option[MultivectorScalars] =
    ## Get principal root of homogeneous scalar under geometric product, i.e. ⟑√𝐦 with s ≥ 0.
    ##   Solve p² + ε²q² = s and 2pq = t for root p𝟏 + q𝟙, through modulus ρ = √(s² − ε²t²).
    ##   Complex pair always has root; negative s roots onto 𝟙, as i.
    ##   Dual pair needs positive s or zero; split-complex pair needs s ≥ |t|.
    let (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])

    # Refuse pair outside domain of real roots.
    when SQUARES_WEDGE_DOT.base == 0:
      if s < 0.0 or (s == 0.0 and t != 0.0): return none[MultivectorScalars]()
    elif SQUARES_WEDGE_DOT.base == 1:
      if s < abs(t): return none[MultivectorScalars]()

    # Take larger part by root and smaller by division, so neither cancels.
    let
      modulus =
        when SQUARES_WEDGE_DOT.base == -1: hypot(s, t)
        elif SQUARES_WEDGE_DOT.base == 0: s
        else: ((s - abs(t)) * (s + abs(t))).sqrt
      size = ((abs(s) + modulus) / 2.0).sqrt
      root =
        if size == 0.0: initMultivectorScalars(s = 0.0, t = 0.0)
        elif s >= 0.0: initMultivectorScalars(s = size, t = t / (2.0 * size))
        else: initMultivectorScalars(s = abs(t) / (2.0 * size), t = copySign(size, t))
    some(root)


defineAnti(
  docs = "Get inverse root of homogeneous scalar under antiproduct, i.e. (⟇√𝐦)⟇⁻¹.",
):
  func sqrtInverse*(m: MultivectorScalars): Option[MultivectorScalars] =
    ## Get inverse root of homogeneous scalar under geometric product, i.e. (⟑√𝐦)⟑⁻¹.
    ##   None without root or its inverse.
    let root = sqrt(m)
    if root.isNone: return none[MultivectorScalars]()
    inverse(root.get)



#[ Exponential Family ]#

template cosSin(angle, square: untyped): tuple[cos, sin: Coefficient] {.untyped.} =
  ## Get even and odd parts of exp(angle 𝐯) for 𝐯 𝐯 = square 𝐮, i.e. its 𝐮 part and its 𝐯 part.
  ##   Unit 𝐮 is 𝟏 and 𝐯 is 𝟙 under ⟑, and 𝐮 is 𝟙 and 𝐯 is 𝟏 under ⟇.
  ##   Even part sums squareᵏ angle²ᵏ / (2k)!, and odd part sums squareᵏ angle²ᵏ⁺¹ / (2k + 1)!.
  ##   Square -1 gives cosine and sine, 0 gives 1 and angle, +1 gives their hyperbolic forms.
  when square == -1.0: (cos: angle.cos, sin: angle.sin)
  elif square == 0.0: (cos: Coefficient(1.0), sin: angle)
  else: (cos: angle.cosh, sin: angle.sinh)


defineAnti(
  docs = "Raise e to homogeneous scalar under antiproduct, i.e. exp⟇𝐦 = eᵗ (S(s) 𝟏 + C(s) 𝟙).",
):
  func exp*(m: MultivectorScalars): MultivectorScalars =
    ## Raise e to homogeneous scalar under geometric product, i.e. exp⟑𝐦 = eˢ (C(t) 𝟏 + S(t) 𝟙).
    ##   C and S are even and odd parts of exp⟑(t𝟙), under ε².
    let
      (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
      (scale, parts) = (s.exp, cosSin(t, SQUARES_WEDGE_DOT.base))
    initMultivectorScalars(s = scale * parts.cos, t = scale * parts.sin)


defineAnti(
  docs = """Get sine of homogeneous scalar under antiproduct, i.e. sin⟇𝐦.
  I.e. cos t S(s) 𝟏 + sin t C(s) 𝟙.""",
):
  func sin*(m: MultivectorScalars): MultivectorScalars =
    ## Get sine of homogeneous scalar under geometric product, i.e. sin⟑𝐦.
    ##   I.e. sin s C(t) 𝟏 + cos s S(t) 𝟙.
    ##   C and S take -ε², as sine and cosine alternate signs of exponential series.
    let
      (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
      parts = cosSin(t, -SQUARES_WEDGE_DOT.base)
    initMultivectorScalars(s = s.sin * parts.cos, t = s.cos * parts.sin)


defineAnti(
  docs = """Get cosine of homogeneous scalar under antiproduct, i.e. cos⟇𝐦.
  I.e. −sin t S(s) 𝟏 + cos t C(s) 𝟙.""",
):
  func cos*(m: MultivectorScalars): MultivectorScalars =
    ## Get cosine of homogeneous scalar under geometric product, i.e. cos⟑𝐦.
    ##   I.e. cos s C(t) 𝟏 − sin s S(t) 𝟙.
    ##   C and S take -ε², as for sine.
    let
      (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
      parts = cosSin(t, -SQUARES_WEDGE_DOT.base)
    initMultivectorScalars(s = s.cos * parts.cos, t = -s.sin * parts.sin)


defineAnti(
  docs = "Get tangent of homogeneous scalar under antiproduct, i.e. tan⟇𝐦 = sin⟇𝐦 ⟇ (cos⟇𝐦)⟇⁻¹.",
):
  func tan*(m: MultivectorScalars): Option[MultivectorScalars] =
    ## Get tangent of homogeneous scalar under geometric product, i.e. tan⟑𝐦 = sin⟑𝐦 ⟑ (cos⟑𝐦)⟑⁻¹.
    ##   None where cosine has no inverse:
    ##     never when dual, as float cosine never vanishes, so pole gives about 1.6e16;
    ##     where cosine squares past float range when complex, as for |t| above about 355;
    ##     where cosine is null when split-complex, as at s = t = π/4.
    ##   Product rather than closed form over cos 2s, which cancels near pole.
    let cosine_inverse = inverse(cos(m))
    if cosine_inverse.isNone: return none[MultivectorScalars]()
    some(sin(m) ⟑ cosine_inverse.get)


defineAnti(
  docs = """Get hyperbolic sine of homogeneous scalar under antiproduct, i.e. sinh⟇𝐦.
  I.e. cosh t S(s) 𝟏 + sinh t C(s) 𝟙.""",
):
  func sinh*(m: MultivectorScalars): MultivectorScalars =
    ## Get hyperbolic sine of homogeneous scalar under geometric product, i.e. sinh⟑𝐦.
    ##   I.e. sinh s C(t) 𝟏 + cosh s S(t) 𝟙, odd part of exp⟑𝐦.
    ##   C and S take ε², as for exponential, since hyperbolic series keep its signs.
    let
      (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
      parts = cosSin(t, SQUARES_WEDGE_DOT.base)
    initMultivectorScalars(s = s.sinh * parts.cos, t = s.cosh * parts.sin)


defineAnti(
  docs = """Get hyperbolic cosine of homogeneous scalar under antiproduct, i.e. cosh⟇𝐦.
  I.e. sinh t S(s) 𝟏 + cosh t C(s) 𝟙.""",
):
  func cosh*(m: MultivectorScalars): MultivectorScalars =
    ## Get hyperbolic cosine of homogeneous scalar under geometric product, i.e. cosh⟑𝐦.
    ##   I.e. cosh s C(t) 𝟏 + sinh s S(t) 𝟙, even part of exp⟑𝐦.
    ##   C and S take ε², as for hyperbolic sine.
    let
      (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
      parts = cosSin(t, SQUARES_WEDGE_DOT.base)
    initMultivectorScalars(s = s.cosh * parts.cos, t = s.sinh * parts.sin)


defineAnti(
  docs = """Get hyperbolic tangent of homogeneous scalar under antiproduct, i.e. tanh⟇𝐦.
  I.e. sinh⟇𝐦 ⟇ (cosh⟇𝐦)⟇⁻¹, by form of tanh⟑𝐦 with s and t swapped.""",
):
  func tanh*(m: MultivectorScalars): Option[MultivectorScalars] =
    ## Get hyperbolic tangent of homogeneous scalar under geometric product, i.e. tanh⟑𝐦.
    ##   I.e. sinh⟑𝐦 ⟑ (cosh⟑𝐦)⟑⁻¹ = (sinh s cosh s 𝟏 + C S 𝟙) / (sinh² s + C²), C and S under ε².
    ##     Denominator sums squares, so it cancels nowhere, near pole included.
    ##   Keeps value, and relative precision of each part, up to largest float.
    ##     Laws hold each part within `TOLERANCE_ABS` of reference in log domain, relative.
    ##       On edges to largest float, seeds to half of it, floor at smallest normal float.
    ##   Divides by cosh² s when dual or complex, where |C| ≤ 1:
    ##     (tanh s 𝟏 + sech² s C S 𝟙) / (tanh² s + sech² s C²), with sech s = 1 / cosh s.
    ##     Multiplies sech s into S and into C apart, so part on 𝟙 underflows only below normal.
    ##     None at pole alone, where s = 0 and cos t = 0 when complex.
    ##       No float pair is one, as |cos t| ≥ 4.7e-19 over floats, so denominator stays positive.
    ##         Bound is Muller's, at 6381956970095103 · 2⁷⁹⁷, which no law holds (expected).
    ##     Cost: tanh s and cosh s, as no one call keeps both precise for every s without test.
    ##       1 − tanh² s cancels for large |s|, and tanh s from e^(−2|s|) cancels for small |s|.
    ##     TODO: Take both from one sinh s, root and test of |sinh s|, if timing shows it faster.
    ##       I.e. tanh s = sinh s / √(1 + sinh² s), sech s = 1 / √(1 + sinh² s), till it overflows.
    ##       Expected 1 call when dual and 2 when complex, at worst 2.4e-16 and 3.4e-16 relative.
    ##         Error measured in Python against mpmath, s from 1e-320 to 712, 2026-12-10.
    ##       Needs time pair against this form, and laws of each part, before it replaces it.
    ##   Scales by e^(2 max(|s|, |t|)) when split, where C = cosh t passes float range:
    ##     (w_s tanh 2s 𝟏 + w_t tanh 2t 𝟙) / (w_s + w_t), weights in ratio of cosh 2s to cosh 2t.
    ##     cosh 2x = e^(2|x|) / (1 + |tanh 2x|), so w_s = e^(2|s| − 2M) (1 + |tanh 2t|), w_t alike.
    ##       M = max(|s|, |t|), so one exponential decays, and no step overflows.
    ##       Comparison of |s| and |t| picks which one, as no type holds larger part (IV.8).
    ##     Never none, as larger weight is at least 1.
    ##     Cost: three calls, where idempotents take two but cancel smaller part.
    ##       tanh(s + t) ± tanh(s − t) loses part on 𝟙 where |t| ≪ |s|, and on 𝟏 where |s| ≪ |t|.
    ##   Calls float functions 2 times when dual, 3 when complex, 3 when split, where ratio calls
    ##       2, 3 and 4 (measured in generated C, gcc 13.3.0, `-O3 -fno-math-errno`, 2026-12-10).
    ##     Ratio calls 4, 6 and 8 where its `cosh` and `sinh` stay calls, as from another C file.
    ##   Takes ×0.72 to ×0.88 time of ratio, for s and t in [−4, 4] (measured 2026-12-10).
    ##   Worst relative error of part against mpmath at 80 digits, on 144 055 pairs (measured):
    ##     7.0e-16 when dual, 3.4e-15 when complex, 5.7e-14 when split, 2026-12-10.
    ##     Split rounds |s| − |t|, so its error grows with that gap, as condition of tanh does.
    ##       I.e. at most about 2.2e-16 per unit of gap (expected), 5.7e-14 at gap of 287.
    let (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])

    # Scale terms by larger hyperbolic cosine, so no step leaves float range and no part cancels.
    when SQUARES_WEDGE_DOT.base != 1:
      let
        tangent_hyperbolic = s.tanh
        secant_hyperbolic = 1.0 / s.cosh
        parts = cosSin(t, SQUARES_WEDGE_DOT.base)
        cosine_scaled = secant_hyperbolic * parts.cos
        modulus_squared = tangent_hyperbolic * tangent_hyperbolic + cosine_scaled * cosine_scaled
      if modulus_squared == 0.0:  # Pole, as sum of squares is zero only there.
        return none[MultivectorScalars]()
      some(initMultivectorScalars(
        s = tangent_hyperbolic / modulus_squared,
        t = secant_hyperbolic * parts.sin * cosine_scaled / modulus_squared,
      ))
    else:
      let
        (tangent_hyperbolic_s, tangent_hyperbolic_t) = ((2.0 * s).tanh, (2.0 * t).tanh)
        decay = (-2.0 * abs(abs(s) - abs(t))).exp
        one = Coefficient(1.0)  # Literal in tuple is `float` at every width.
        (decay_s, decay_t) = if abs(s) >= abs(t): (one, decay) else: (decay, one)
        weight_s = decay_s * (1.0 + abs(tangent_hyperbolic_t))
        weight_t = decay_t * (1.0 + abs(tangent_hyperbolic_s))
        total = weight_s + weight_t
      some(initMultivectorScalars(
        s = weight_s * tangent_hyperbolic_s / total, t = weight_t * tangent_hyperbolic_t / total
      ))



#[ Division ]#

func `/`*(m, n: MultivectorScalars): Option[MultivectorScalars] =
  ## Divide homogeneous scalars under antiproduct, i.e. 𝐦 ⟇ 𝐧⟇⁻¹, as Lengyel's `DualNum` does.
  ##   None where 𝐧 has no inverse under antiproduct.
  let n_inverse_anti = inverseAnti(n)
  if n_inverse_anti.isNone: return none[MultivectorScalars]()
  some(m ⟇ n_inverse_anti.get)


func `/`*[B: static Bases](
  m: MultivectorOf[B], n: MultivectorScalars
): Option[typeof(m ⟇ n)] {.untyped.} =
  ## Divide multivector of any type by homogeneous scalar under antiproduct, i.e. 𝐦 ⟇ 𝐧⟇⁻¹.
  ##   Result holds bases that ⟇ of 𝐦 and homogeneous scalar reaches.
  let n_inverse_anti = inverseAnti(n)
  if n_inverse_anti.isNone: return none[typeof(m ⟇ n)]()
  some(m ⟇ n_inverse_anti.get)



#[ Radius Norm ]#

when IS_CONFORMAL:
  func `|⊘`*[B: static Bases](m: MultivectorOf[B]): Option[MultivectorScalars] {.untyped.} =
    ## Get radius norm of multivector as root under antiproduct, i.e. ‖𝐦‖⊘ = ⟇√(𝐦∘𝐦).
    ##   Real for real object, on 𝟙. Imaginary object has root on 𝟏, as i, at cga4d and cga5d.
    ##   None where 𝐦∘𝐦 has no root, as for imaginary object at cga3d and cga6d.
    sqrtAnti(initMultivectorScalars(s = 0.0, t = (`|⊘²`m).coefficientOr(Basis.scalarAnti)))
```

## Edit `tests/suites.nim`

```nim
    dec c


# TODO: Add sqrt, abs, div, exp, etc. to library when homogeneous scalars are in.
func sqrt[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline.} =
  ## Find square root of dual number via geometric product, i.e. ⟑√𝐦.
  let
    m_scalars = m.toMultivectorScalars
    s = m_scalars[Basis.scalar]
    t = m_scalars[Basis.scalarAnti]
  result = default(MultivectorScalars)
  if s != 0.0:
    result[Basis.scalar] = s.sqrt
    result[Basis.scalarAnti] = t / (2.0 * s.sqrt)


func sqrtAnti[B: static Bases](m: MultivectorOf[B]): MultivectorScalars {.inline.} =
  ## Find square root of dual number via geometric antiproduct, i.e. ⟇√𝐦.
  let
    m_scalars = m.toMultivectorScalars
    s = m_scalars[Basis.scalar]
    t = m_scalars[Basis.scalarAnti]
  result = default(MultivectorScalars)
  if t != 0.0:
    result[Basis.scalar] = s / (2.0 * t.sqrt)
    result[Basis.scalarAnti] = t.sqrt


func abs(m: Multivector): Multivector {.noinit.} =
  ## Find absolute value of multivector elementwise, i.e. |𝐦|.
```

```nim
    dec c


# TODO: Add abs to library, and div that is no-op at zero norm.
func abs(m: Multivector): Multivector {.noinit.} =
  ## Find absolute value of multivector elementwise, i.e. |𝐦|.
```

## Edit `tests/suites.nim`

```nim
        check |∙𝐦 =~ sqrt(𝐦 ∙ 𝐦)  # 2.87
        check |∘𝐦 =~ sqrtAnti(𝐦 ∘ 𝐦)  # 2.88
        check ^𝐦 =~ 𝐦 div |∘𝐦  # 2.89a
        check ^𝐦 =~ 𝐦 div sqrtAnti(𝐦 ∘ 𝐦)  # 2.89b
```

```nim
        let
          root = sqrt(toMultivectorScalars(𝐦 ∙ 𝐦))
          root_anti = sqrtAnti(toMultivectorScalars(𝐦 ∘ 𝐦))
        check root.isSome and root_anti.isSome
        check |∙𝐦 =~ root.get  # 2.87
        check |∘𝐦 =~ root_anti.get  # 2.88
        check ^𝐦 =~ 𝐦 div |∘𝐦  # 2.89a
        check ^𝐦 =~ 𝐦 div root_anti.get  # 2.89b
```

## Edit `tests/suites.nim`

```nim
        check |𝐦 =~ |∙𝐦 + |∘𝐦  # 2.90a
        check |𝐦 =~ sqrt(𝐦 ∙ 𝐦) + sqrtAnti(𝐦 ∘ 𝐦)  # 2.90b
```

```nim
          root = sqrt(toMultivectorScalars(𝐦 ∙ 𝐦))
          root_anti = sqrtAnti(toMultivectorScalars(𝐦 ∘ 𝐦))
        check |𝐦 =~ |∙𝐦 + |∘𝐦  # 2.90a
        check root.isSome and root_anti.isSome
        check |𝐦 =~ root.get + root_anti.get  # 2.90b
```

## Edit `tests/suites.nim`

```nim
    skip()
    # TODO: Implement correct versions of dual number operators.
    # when IS_RIGID: skip()
    # when IS_CONFORMAL:
    #   for 𝐦, 𝐧, 𝐨 in sampleMultivectors():
    #     if not(|⊘𝐦 =~ sqrtAnti(𝐦 ∘ 𝐦)):
    #       Echo &"{𝐦=}, {𝐦 ∘ 𝐦=}, {|⊘𝐦=}, {`|⊘²`(𝐦)=}, {sqrtAnti(𝐦 ∘ 𝐦)=}".
    #     check |⊘𝐦 =~ sqrtAnti(𝐦 ∘ 𝐦)
```

```nim
    when IS_RIGID: skip()
    when IS_CONFORMAL:
      let samples_floor = SAMPLES div 8  #  Fewest of each sign, so guard that skips a sign fails.
      var real, imaginary = 0
      for 𝐦, _, _ in sampleMultivectors():
        let
          square = (𝐦 ∘ 𝐦)[Basis.scalarAnti]
          radius = |⊘𝐦
        if square >= 0.0: inc real
        else: inc imaginary
        check radius.isSome == (SQUARES_WEDGE_DOT.anti == -1.0 or square >= 0.0)  # 4.45
        if radius.isNone: continue
        check (radius.get ⟇ radius.get) =~ toMultivectorScalars(𝐦 ∘ 𝐦)  # 4.45
        if square >= 0.0:
          check radius.get =~ initMultivectorScalars(0.0, sqrt(square))  # 4.45, real
        else:
          check radius.get =~ initMultivectorScalars(sqrt(-square), 0.0)  # 4.45, imaginary
      check real >= samples_floor and imaginary >= samples_floor  # 4.45, each sign
```

## Edit `tests/suites.nim`

```nim
      checkSame(|⊘m, |⊘f)
```

```nim
      let
        radius_typed = |⊘m
        radius_full = |⊘f
      check radius_typed.isSome == radius_full.isSome
      if radius_typed.isSome: checkSame(radius_typed.get, radius_full.get)
```
