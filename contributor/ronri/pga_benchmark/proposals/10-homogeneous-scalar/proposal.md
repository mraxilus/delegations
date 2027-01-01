# P10: Give homogeneous scalars the functions of Lengyel's dual number

**What it is.** A new module, `pga/scalars.nim`, treats s𝟏 + t𝟙 as one value, the homogeneous
scalar. At pin each norm returns it, as `MultivectorScalars`. The module gives it the functions of
Lengyel's `DualNum` under each product, each written once in ε², the square of 𝟙. It also gives
the four functions of Table 3.4 of the book that `DualNum` lacks. They are a power with a whole
exponent, and the hyperbolic sine, cosine and tangent.

**What it is for.** A caller divides, roots, raises and takes the sine of a norm as one value, and
keeps a distance with its weight. A function without a value for some pair returns an `Option`, so
no NaN marks a missing value. At cga4d and cga5d the radius norm of an imaginary object is an
imaginary radius, where pin gives NaN.

**What it costs.** The root and the radius norm return an `Option` in every algebra, so a caller
at cga4d and cga5d unwraps a root that always exists. The radius norm `|⊘` moves to
`pga/scalars.nim` in both its forms, since `pga/operators.nim` cannot import the root. The change
builds on P04, whose basis-set forms give the products of pairs.

## Problem

At pin, every norm returns `MultivectorScalars`, the pair of the scalar and the antiscalar, and
takes a float root of one coefficient. The pair has `+` and `=~`, and no product, inverse, root or
exponential. Section 4.3 of the book defines the radius norm as √(𝐮 ∘ 𝐮), in (4.45). It is real
for a real object, and imaginary for an imaginary one. Under the conformal metric, 𝐦 ∘ 𝐦 is
negative for about half of all multivectors, and there the float root of `|⊘` gives NaN.

## Idea

- **Basis-set type.** The homogeneous scalar is `MultivectorScalars` at pin, the basis-set type on
  𝟏 and 𝟙. So it holds two coefficients, 16 bytes at 64 bits, in each algebra. Its part s lies on
  𝟏, and its part t on 𝟙, as the basis table of `algebra.nim` names them. It stands for the value
  s/t, kept with its weight t, as a homogeneous point keeps a position with its weight.
- **Square.** ε² is the square of 𝟙, as 𝟙 ⟑ 𝟙 = ε²𝟏, and it fixes the arithmetic of the pair.
  `constructSquare` reads it from the table of each product, into `SQUARES_WEDGE_DOT`. Its `base`
  is the square of 𝟙 under ⟑, and its `anti` the square of 𝟏 under ⟇. The Architect ruled on
  2026-10-09 that the rule reads them from the table. A static check holds both equal to
  rev(n) det 𝖌, from the metric, as the Architect ruled on 2026-10-24. The symbol follows the dual
  unit ε of Lengyel's `DualNum`, which writes the pair s + tε with ε² = 0.
- **Products.** 𝟏 is the unit of the geometric product, and 𝟙 is the unit of the antiproduct. The
  module writes no product of pairs. It takes the basis-set forms `⟑` and `⟇` of P04, which read
  the table of each product over 𝟏 and 𝟙 alone.
- **Functions.** Each of seven functions has a form under each product, as in Lengyel's `DualNum`,
  with a division. They are the inverse, the root, the inverse root, the exponential, the sine, the
  cosine and the tangent. Table 3.4 of the book adds four functions that `DualNum` lacks. They are
  a power with a whole exponent, and the hyperbolic sine, cosine and tangent. The Architect asked
  for them on 2026-12-07. Each function but the hyperbolic tangent is written once in ε², or in the
  product:
  - The power 𝐦⟑ⁿ is the product of n copies of 𝐦 under ⟑, by repeated squaring, and 𝐦⟑⁰ = 𝟏.
    When the pair is dual, it is sⁿ𝟏 + nsⁿ⁻¹t𝟙 (3.25).
  - The inverse is (s𝟏 − t𝟙) / (s² − ε²t²).
  - The root solves p² + ε²q² = s and 2pq = t through ρ = √(s² − ε²t²). The larger part comes from
    a root, and the smaller part from a division, so neither cancels.
  - The exponential is eˢ (C(t)𝟏 + S(t)𝟙). C and S are the even and odd parts of exp⟑(t𝟙) under
    ε². The hyperbolic sine is sinh s C(t)𝟏 + cosh s S(t)𝟙 under ε² too. The hyperbolic cosine
    swaps sinh s and cosh s in it. The sine and the cosine take −ε².
  - The inverse root, the tangent and the division come from these. The hyperbolic tangent takes
    two forms, below.
- **Whole exponent.** The power takes a whole exponent alone, as the Architect ruled on 2026-12-08.
  The book proves (3.25) by induction for positive whole n alone (3.26). It takes the inverse and
  the root by other means, so a caller takes them for a negative or fractional exponent.
- **Forms under ⟇.** The macro `defineAnti` derives each form under ⟇ from the body of its form
  under ⟑, once, at compile time. The library derives three anti tables in the same way, through
  `constructAnti`: those of the metric exomorphism, the exterior product and the dot. It builds the
  table of ⟇ from the anti transwedges. The macro swaps each name that the complement swaps: 𝟏
  and 𝟙, s and t, `base` and `anti`, and ⟑ and ⟇. So each function has one body, and no form
  calls a complement at run time. The Architect ruled this on 2026-10-25.
- **Absence.** Six functions return an `Option`, because each lacks a value for some pair. They are
  the inverse, the root, the inverse root, the tangent, the hyperbolic tangent and the division.
  Each one has one type in every algebra, as the Architect ruled on 2026-10-24. At cga4d and cga5d
  the root is never none, and the caller there unwraps it. The hyperbolic tangent lacks a value only
  at its poles where ε² = −1. No float pair is one, as expected below, so its caller also unwraps a
  value that always exists. No function returns infinity or NaN to mark a pair without a value.
- **Tangent.** Under ε² = 0 the tangent of a finite pair always has a value, since the float cosine
  is never 0. At the float nearest a pole it is about 1.6 × 10¹⁶. Under ε² = −1 it is none only
  where a part of the cosine squares past the float range, as for |t| above about 355. Under
  ε² = +1 it is none where the cosine is null, as at s = t = π/4.
- **Hyperbolic tangent.** It equals sinh⟑𝐦 ⟑ (cosh⟑𝐦)⟑⁻¹, the ratio that the tangent takes (3.34).
  In each algebra that ratio is (sinh s cosh s 𝟏 + C(t) S(t) 𝟙) / (sinh² s + C(t)²). Its form has a
  value wherever the hyperbolic tangent has one, as the Architect ruled (#921D57 b). Each part also
  keeps its own relative precision, as the root does. A `when` on ε² picks one of two forms at
  compile time. Each form divides both terms of the ratio by one factor, so no step passes the float
  range:
  - Where ε² is 0 or −1, |C(t)| is at most 1, so the form divides by cosh² s. That gives
    (tanh s 𝟏 + sech² s C S 𝟙) / (tanh² s + sech² s C²), with sech s = 1 / cosh s. The form
    multiplies sech s into S and into C apart. So the part on 𝟙 becomes 0 or subnormal only where
    its exact value is below the smallest normal float.
  - The denominator is a sum of squares, so it does not cancel near a pole. It is zero only at a
    pole, where s = 0 and cos t = 0 under ε² = −1. No float pair gives none, as expected, and no law
    holds this over all floats. The least |cos t| over the doubles is about 4.7 × 10⁻¹⁹, at
    6381956970095103 · 2⁷⁹⁷ (Muller). So cos² t does not underflow. tanh² s rounds to 0 only where
    |s| is below 1.6 × 10⁻¹⁶², and there sech² s cos² t is not zero.
  - Where ε² = +1, C(t) = cosh t has no bound. So the form divides by e^(2M), where M is the larger
    of |s| and |t|. It gives (w_s tanh 2s 𝟏 + w_t tanh 2t 𝟙) / (w_s + w_t), with the weights in
    the ratio of cosh 2s to cosh 2t. Since cosh 2x = e^(2|x|) / (1 + |tanh 2x|), w_s is
    e^(2|s| − 2M) (1 + |tanh 2t|), and w_t is alike. A test of |s| against |t| at run time picks
    the weight that decays, since no type holds which part is larger. The form is never none, since
    the larger weight is at least 1.
- **Norms.** Under the rigid metric, the bulk norm of pin equals the root of 𝐦 ∙ 𝐦 under the
  geometric product. Its weight norm equals the root of 𝐦 ∘ 𝐦 under the antiproduct, as the wiki
  takes both. So they stay as at pin. A division by the weight norm unitizes a multivector. It
  turns a geometric norm into d𝟏 + 𝟙, where d is the distance, as the wiki unitizes the pair.
- **Radius norm.** Under the conformal metric, `|⊘` becomes the root of 𝐦 ∘ 𝐦 under the
  antiproduct, the radius norm of the book. Its whole form and its typed form of P04 both take the
  root of the squared radius norm `|⊘²`. The alias `normRadius` forwards to it in one line, as the
  Architect ruled on 2026-11-17. An alias only forwards, and never changes what its operator does.
- **One product.** The book computes with a pair under one product throughout, and says that the
  division of a tangent takes the product of its sine and cosine (Section 3.2). Its library takes
  the antiproduct for `*` and `/` of `DualNum`. So the radius norm takes ⟇ alone, as the Architect
  ruled on 2026-11-29. Under ⟇ the square of p𝟏 + q𝟙 is 2pq𝟏 + (q² + ε²p²)𝟙. Where ε² = −1, its
  part on 𝟙 takes each sign, so each object has a radius. Where ε² = +1, that part is never
  negative, so an imaginary object has none.
- **Radius.** The radius norm is the radius of a round object times its weight, so a division by
  the weight norm gives the radius. An imaginary object has a negative square of its radius. The
  book takes the root of the antidot and not of the dot, since u • u = −r² (4.44). The root of
  the dot would be imaginary for a real object, and real for an imaginary one. So its radius
  norm, √(u ∘ u) in (4.45), is real for a real object and imaginary for an imaginary one.
- **Place of the radius norm.** `pga/scalars.nim` imports `pga/operators.nim`, which holds the
  products of pairs. So `pga/operators.nim` cannot import the root, and both forms of `|⊘` move to
  `pga/scalars.nim`, after `sqrtAnti`. The typed form reads `coefficientOr` of `pga/operators.nim`
  through `{.all.}`, and the doc of that function names this reader.
- **Suites.** At pin the suites of the library hold a stand-in root and antiroot, under a TODO
  that waits for this module, and they skip the test of (4.45). The tests of (2.87) to (2.90) call
  the root and the antiroot of this module in their place, and check that each exists. The test of
  (4.45) holds `|⊘` under the conformal metric, and fixes which root it gives for each sign. The
  TODO keeps `abs` and `div`. P04's test of typed norms checks first that both forms of `|⊘` have a
  value or have none together, then compares the value.

The sign of 𝟙 ⟑ 𝟙 is the determinant of the metric on vectors, times (−1)^(n(n − 1)/2) for the
reverse of n vectors. The rigid metric is degenerate, so there the square is 0. The conformal
metric has two null vectors whose dot is −1, so its determinant is −1. The sign of the reverse
repeats every four dimensions, so cga3d and cga6d share ε² = +1, and cga4d and cga5d share
ε² = −1. Lengyel's algebra for 3D space is cga5d.

| Algebra        | det 𝖌 | rev(n) | ε² | Pair          |
|----------------|-------|--------|----|---------------|
| rga2d to rga6d | 0     | ±1     | 0  | dual          |
| cga3d          | −1    | −1     | +1 | split-complex |
| cga4d          | −1    | +1     | −1 | complex       |
| cga5d          | −1    | +1     | −1 | complex       |
| cga6d          | −1    | −1     | +1 | split-complex |

## Alternatives

| Option | Why it lost |
|--------|-------------|
| Dual form under every metric | Its root squares back wrong under the conformal metric |
| One form for each metric, by `when` | Three forms each, and a root that cancels a small part |
| Infinity or NaN for no value | No compiler makes a caller handle NaN in a float (IV.4) |
| A plain pair from the root at cga4d and cga5d | The Architect ruled one type in each algebra |
| ε² from the metric, held to the table | The Architect kept the table as the source on 2026-10-24 |
| Each form under ⟇ by a complement at run time | Two swaps in each call, and none by macro |
| `unitize` by the weight norm | Spends a whole ⟇, and has no value where the weight norm is zero |
| `sqrtAnti` in a conformal `unitize` | Is 0 at zero radius, and lies on 𝟏 where 𝐮 ∘ 𝐮 is negative |
| Root of 𝐦 ∙ 𝐦 under ⟑ where imaginary | It mixes two products, and loses the sign where ε² = +1 |
| Root in `normRadius`, float root in `\|⊘` | An alias only forwards, as the Architect ruled |
| `operators.nim` includes `scalars.nim` | It makes one module of two concepts |
| `\|⊘` as template that finds `sqrtAnti` | It reads a module that it does not import |
| A module of norms that imports both | It moves five norms that take no root of a pair |
| Ratio of (3.34) for tanh | None from \|s\| of about 355.6, and past 11 in both parts if split |
| Denominator 1 + u² + 2u cos 2t of tanh | It cancels near a complex pole, to none within 3 × 10⁻⁵ |
| sech² s as 1 − tanh² s in tanh | It cancels the part on 𝟙, to 0 at 20𝟏 + 10²⁰𝟙 where ε² = 0 |
| tanh on each idempotent if split | It cancels the smaller part, by 9.6 × 10⁻⁸ at 5𝟏 + 10⁻⁶𝟙 |
| Form of tanh in ε² if split | It gives NaN where \|t\| passes \|s\| by about 355 |

`unitize` keeps `^m`, which leaves a multivector of zero weight norm as it is. Under the conformal
metric, a division by a root on 𝟏 does not scale the element.

In the denominator 1 + u² + 2u cos 2t, u is e^(−2|s|). That form takes none where the denominator
is within 10⁻⁹ of zero at the scale of its terms, as `inverse` does. At cga5d it is none at
t = π/2 − 3 × 10⁻⁵, where s = 0.

### Names

At pin the library names the pair `MultivectorScalars`, and this proposal takes that name. The
Architect ruled `ScalarHomogeneous` on 2026-10-10, for the type that this proposal then added. The
constructor is `initMultivectorScalars`, as `init` names the constructor of a type. It stands in
`pga/multivectors.nim` beside `initElement`, since it builds a value of a type of that module. The
doc of the type there names the pair the homogeneous scalar, and no longer dual numbers.

| Lengyel | Proposed | Why |
|---------|----------|-----|
| `Inverse`, `Sqrt`, `Exp` | `inverse`, `sqrt`, `exp` | Bare noun of the function (V.3) |
| `Sin`, `Cos`, `Tan` | `sin`, `cos`, `tan` | Bare noun of the function (V.3) |
| None, Table 3.4 of the book | `power`, `sinh`, `cosh`, `tanh` | Bare noun of the function (V.3) |
| `InverseSqrt` | `sqrtInverse` | Head first, the qualifier last (V.2) |
| `AntiInverse` and the other anti forms | `inverseAnti` and kin | Head first, as `wedgeAnti` |
| Square of the dual unit | `SQUARES_WEDGE_DOT` | Squares read from `CAYLEYS_WEDGE_DOT` |
| None | `constructSquare` | Builds from a table, as the other `construct` functions |
| None | `defineAnti` | Emits forms, as the other `define` macros |

- The parts on 𝟏 and 𝟙 are s and t, as the basis table of `algebra.nim` names them. The operands
  are m and n, as the library names its variables.
- The mark of the product sits where Lengyel puts it, under both products. It comes before a root,
  as in ⟇√𝐦, and after the name of a function, as in sin⟑𝐦. The inverse takes the mark after its
  operand, as in 𝐦⟑⁻¹, which the curator chose and the Architect took on 2026-10-25. The power
  takes it there too, as in 𝐦⟑ⁿ.
- Lengyel's wiki calls the pair a magnitude. The library and the wiki also use that word for the
  size of a quantity, so this proposal does not.
- Nor does it name the pair dual. The pair is no dual number under the conformal metric, and the
  dual of a scalar is the antiscalar alone.

## Costs

- **One norm outside its module.** `|⊘` stands in `pga/scalars.nim`, and each other norm in
  `pga/operators.nim`. Under the conformal metric it returns `Option[MultivectorScalars]`, in both
  forms. `normRadius` returns `auto`, as each alias of P04 does, so `pga.nim` imports no
  `std/options`.
- **A private function reached.** The typed `|⊘` reads `coefficientOr` through `{.all.}`, as an
  internal of a sibling (I.6). The function stays private, and its doc names `pga/scalars.nim`.
- **Callers of `|⊘`.** No function of the library calls it, except its alias `normRadius`. Two
  tests do: the test of (4.45), and P04's test of typed norms. The catalogue of this project
  measures `|⊘`, and the bench folds the value of an `Option` where it has one.
- **Time of the radius norm.** In the evaluation, `|⊘` takes 10.64 ns at cga4d against 3.21 ns at
  pin, and 15.24 ns at cga5d against 6.84 ns. The median of the paired ratios is ×3.3 at cga4d and
  ×2.2 at cga5d. In the change, the root of the pair takes a `hypot`, a float root, a divide and 2
  tests on each path, where pin takes one float root. In return its share of NaN falls from 0.53
  to 0 at cga4d, and from 0.50 to 0 at cga5d. The evaluation ran on 2027-01-01, on a Xeon of family
  6 model 167, and states each time at 4 GHz.
- **An unwrap where a root always exists.** At cga4d and cga5d the root is never none, yet the
  caller unwraps it, since each function has one type in every algebra.
- **Split-complex root.** At cga3d and cga6d no pair squares to a negative value under ⟇. So there
  the radius norm of an imaginary object is none. A caller who wants its absolute radius takes the
  float root of −𝐦 ∘ 𝐦.
- **Derivation by name.** `defineAnti` swaps names in the code of each body. So a body names each
  part as s or t. It calls a float function that shares its name with a function of the pair
  through its operand, as `s.exp`, or by module.
- **Square outside −1 to 1.** No metric of the library gives one. Such a metric needs a scaling by
  the root of its square, in the exponential and in the root of a negative s.
- **Division of a multivector.** It is the `⟇` of P04 of 𝐦 by a pair, so it reads the columns of
  𝟏 and 𝟙 of the table alone. It takes any basis-set type, and returns the type that `⟇` reaches.
  That type can hold more bases than 𝐦, since the 𝟏 of the pair gives the dual parts of 𝐦.
- **The `⟑` of P04.** At each RGA it stops the compile for two antiscalars, because 𝟙 ⟑ 𝟙 is zero
  there. No caller compiles that call at pin either, so nothing breaks. A pair holds 𝟏 as well, so
  each product of pairs compiles.
- **Conformal part norms.** At pin each conformal norm of the library is the size of its own part,
  as Table 4.12 defines. The change `conformal-norms` fills the center norm, `normCenter`, in the
  same way. This proposal keeps the four part norms and `normCenter` as at pin. In the conformal
  algebras, only `|⊘` and its alias change.
- **Bulk and weight norms under the conformal metric.** There the root of the whole dot or antidot
  is no norm of the book. So this proposal gives no conformal bulk or weight norm, and `norm`
  stays that of pin.
- **Conformal unitization.** P11, `unitize-general`, sets the rule of unitization under the
  conformal metric. It divides a round object by its round weight norm, and any other element by
  √|𝐮 ∘ 𝐮| of that element. So a division by the weight norm here unitizes under the rigid metric
  alone.
- **Float range.** No function guards the range of a float. Where a step overflows, a part of the
  result is ∞ or NaN. `exp` of 710𝟏 is ∞𝟏 + NaN𝟙 in each algebra, and the root of 10³⁰⁸𝟏 is ∞𝟏.
  At cga4d `tan` of 800𝟙 is some pair of NaN. The hyperbolic tangent keeps a value and the relative
  precision of each part up to the largest float. Its laws hold each part within 10⁻⁹ of a
  reference, relative to that part. Below the smallest normal float, about 2.2 × 10⁻³⁰⁸, that float
  is the bound. The edges take |s| and |t| up to the largest float, and the seeded samples up to
  half of it, as the evidence gives.
- **Whole exponent alone.** A caller takes ⟑√ or the inverse for a fractional or negative exponent,
  as the book does. A real exponent can join later, if a caller needs one.
- **Hyperbolic tangent in two forms.** Each other function is written once in ε². The hyperbolic
  tangent takes a second form where ε² = +1, and a `when` on ε² picks it at compile time:
  - The form in ε² divides by cosh² s, so it squares cosh t / cosh s there. It gives NaN where |t|
    passes |s| by about 355, or where |t| passes 710.5. At cga3d it gave NaN at 0𝟏 + 355.7𝟙 and at
    711𝟏 + 711𝟙, in a run on 2026-12-10.
  - The idempotents tanh(s + t) and tanh(s − t) take one call fewer. Their sum and their difference
    cancel the smaller part. At 5𝟏 + 10⁻⁶𝟙 the part on 𝟙 loses 9.6 × 10⁻⁸ of its value.
  - Its route leaves that of the tangent, which keeps the ratio of the sine and the cosine.
- **Calls of the hyperbolic tangent.** The form calls a float function 2 times where ε² = 0, 3 times
  where ε² = −1, and 3 times where ε² = +1. The ratio calls 2, 3 and 4 times, since gcc joins the
  calls of cosh s and sinh s that its `cosh` and `sinh` each make. These counts come from the
  generated code under gcc 13.3.0, with `-O3 -fno-math-errno` and no LTO, read on 2026-12-10. gcc
  also joins the sine and the cosine of t in one `sincos`. A copy of the ratio in another C file
  calls 4, 6 and 8 times, since its calls of `cosh` and `sinh` stay calls there.
  - Where ε² is 0 or −1, the form calls tanh s and cosh s. No one call keeps both tanh s and sech s
    precise for each s without a test of the value. 1 − tanh² s cancels for a large |s|, and
    tanh s from e^(−2|s|) cancels for a small |s|. One sinh s, a root and a test of |sinh s| keep
    both precise, as a check in Python found. That form is expected to call 1 time where ε² = 0,
    and 2 times where ε² = −1. No probe timed it, and a TODO in the code holds it.
  - Where ε² = +1, the form calls tanh 2s, tanh 2t and one exponential. The idempotents call 2.
  - The form takes ×0.72 to ×0.88 of the time of the ratio, as the evidence gives. Where ε² is 0
    or −1, the two make the same count of calls. So the gain there is expected to come from the
    inverse and the product that the form drops, or from a cheaper tanh of libm. No probe split
    these two causes.
- **Precision of the hyperbolic tangent.** A probe compared each part with mpmath at 80 digits, on
  144 055 pairs, on 2026-12-10. The worst relative error of a part is 7.0 × 10⁻¹⁶ at rga4d,
  3.4 × 10⁻¹⁵ at cga5d and 5.7 × 10⁻¹⁴ at cga3d. Where ε² = +1, the form rounds |s| − |t|. So its
  error can grow with that gap, by at most about 2.2 × 10⁻¹⁶ for each unit. That bound is expected,
  and the worst error came at a gap of 287. The hyperbolic tangent itself is that sensitive there.
- **Radius zero.** The root compares its domain exactly, as no scale is in hand there. 𝐦 ∘ 𝐦 of a
  point of radius zero rounds to either side of zero. Of 4 096 such points with a weight of 0.5 to
  2, 163 have no radius norm at cga3d, and 198 at cga6d. At cga4d 204 have an imaginary one, and
  at cga5d 187 do. Pin gives NaN for the same points. A caller compares 𝐦 ∘ 𝐦 at the scale of 𝐦
  first.
- **Suites.** The suites of the library call `sqrt`, `sqrtAnti` and `|⊘` of `pga/scalars.nim`, and
  no other of its functions. The laws of the others run from this project alone.

## Open decisions

None. The Architect ruled on 2026-11-17 that `|⊘` holds the root and its alias forwards. On
2026-11-29 the Architect ruled that it takes the root under ⟇ alone, as an `Option`.

On 2026-12-10 the Architect ruled that the hyperbolic tangent takes a form with a value wherever
tanh has one (#921D57 b). The Architect also ruled that the form runs at most ×1.10 of the time of
the ratio, at each algebra measured (#921D58 a). The form takes ×0.72 to ×0.88 of that time, so it
holds the bound.

## Landing

- **Order.** After P04, since the module takes its basis-set forms `⟑` and `⟇`. After P12, since
  the module builds two cells with its builder.
- **Imports of `pga.nim`.** This proposal adds `scalars` to the import and export lines of
  `pga.nim`. P04 leaves these lines as at pin, and this edit quotes them so. The change
  `doc-comments` keeps these lines, so the quotes of this proposal fit after it. If this proposal
  lands first, that change quotes the import line again. The change `doc-comments-2` edits the
  export line, so the second of the two to land quotes it again.
- **Change `doc-comments`.** It also adds a line below the first doc line of `normRadius`. This
  proposal adds its line below the same line, so either order applies with no misfit.
- **Change `doc-comments-2`.** It adds a doc line to the stand-in `sqrt` of `tests/suites.nim`,
  which this proposal removes. If that change lands first, the edit of the stand-ins quotes that
  line too. If this proposal lands first, that edit of the change is void.
- **Change `algebra-hygiene`.** It renames `TOLERANCE_ABS`, which `inverse` of `pga/scalars.nim`
  and `laws.nim` name. The second to land carries the new name into both.
- **P12, `cayley-cells`.** It lands first (#1385D1 a). `constructSquare` and the check of the swap
  each build one cell as `BasisSigned(...).toBasesSigned`. The module reaches that builder through
  `{.all.}`, so this proposal adds a line to its doc that names `scalars.nim`.
- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, above P04.
  There the plugin derives each form under ⟇ from the form under ⟑.
- **Float width.** Each part of the pair is `Coefficient`, so the arithmetic builds at each width.
- **P09 and P11.** Each edits other lines, so either order holds. P11 edits `normalizeWeight`
  and `unitize` of `pga.nim`, and `|∘`, `^∘` and `^` of `pga/operators.nim`. If P11 lands too, the
  `unitize` of `pga.nim` stays `^m`, and calls the `^∘` of P11. In `tests/suites.nim`, P11 quotes
  the head of suite `Internal`, and this proposal quotes the test of (4.45).
- **Change `conformal-norms`.** It edits the doc of the whole `|⊘` in `pga/operators.nim`, and adds
  the center norm `|⊙` after it. It also adds a test of Table 4.13 that reads `|⊘𝐮` as a
  multivector. If that change lands first, this proposal quotes its doc of `|⊘`, and keeps `|⊙`
  after `|□`. Its test then reads the value of the `Option`. If this proposal lands first, that
  change drops its edit of the doc of `|⊘`, adds `|⊙` after `|□`, and its test reads that value.

## Evidence

`laws.nim` holds each law on 4 096 seeded samples, beside structured ones such as zero, the basis
elements and the edges of each domain. The law of the tables of the book takes 8 192 samples of
each round object, so its rarer sign passes the floor. It imports the library with P04 and this
change applied, and nothing else. Each law compares against a product, a complement or a norm of
the library, or against an authority:

- Lengyel's `DualNum` at each RGA, for its fourteen functions, and Table 3.4 for the other eight.
- `std/complex` at cga4d and cga5d, for the forms under ⟑.
- The closed forms of the radius norm in Table 4.13 at cga5d, and in Table 4.29 at cga4d.
- The function on each idempotent at cga3d and cga6d, for the forms under ⟑.
- A reference of the hyperbolic tangent in the log domain, in each algebra. It takes the logarithm
  of each factor, so no step passes the float range. It shares no cancelling step with the form.
  It keeps |x| apart from the rest of each logarithm, and subtracts |s| and |t| first. So a gap
  across a power of two keeps each bit. Against mpmath, each part of it is within 2 × 10⁻¹³ of its
  value, on the 144 055 pairs of the probe.

The laws:

- The `⟑` and `⟇` of pairs equal the whole products of the library.
- 𝐦 ⟑ 𝐦⟑⁻¹ = 𝟏 and 𝐦 ⟇ 𝐦⟇⁻¹ = 𝟙. The inverse is none exactly where s² − ε²t² is zero at the
  scale of its terms.
- ⟑√𝐦 ⟑ ⟑√𝐦 = 𝐦, with an s of zero or more. The root is none exactly outside its domain. Where t
  is small, the square of the root misses it by a few rounding errors at most.
- (⟑√𝐦)⟑⁻¹ squared gives 𝟏 with 𝐦, and tan⟑𝐦 ⟑ cos⟑𝐦 = sin⟑𝐦, wherever each has a value.
- The tangent is none exactly where the cosine has no inverse. It is none at s = t = π/4 under
  ε² = +1, and at 1𝟏 + 360𝟙 under ε² = −1.
- The exponential, the sine, the cosine, the hyperbolic sine and the hyperbolic cosine equal their
  power series, to 30 terms. The exponential of a sum is the product of the exponentials, and the
  squares of the sine and the cosine sum to 𝟏.
- exp⟑𝐦 = cosh⟑𝐦 + sinh⟑𝐦, and the squares of the hyperbolic cosine and sine differ by 𝟏.
- tanh⟑𝐦 ⟑ cosh⟑𝐦 = sinh⟑𝐦, and the hyperbolic tangent has a value on each pair. It equals the
  ratio sinh⟑𝐦 ⟑ (cosh⟑𝐦)⟑⁻¹ wherever the ratio has a value, under each product.
- Each part of the hyperbolic tangent equals the reference in the log domain, within 10⁻⁹ of its
  own value. Below the smallest normal float, that float is the bound. This holds on each sample of
  the laws of the hyperbolic tangent, the shared pairs among them.
- Where the ratio has no finite value, the hyperbolic tangent equals the reference. Where ε² is 0 or
  −1, the law takes 360𝟏 + 𝟙, and |s| from 356 to the largest float. Where ε² = +1, it takes
  12𝟏 + 12𝟙, whose value is 0.5𝟏 + 0.5𝟙. It also takes both parts from 12 to 356, or one part from
  356 to the largest float.
- Near the five poles closest to zero where ε² = −1, the hyperbolic tangent equals the ratio. The
  law takes the float nearest each pole, then pairs at 10⁻¹² to 10⁻⁴ from it, uniform in the
  logarithm. At the float nearest the pole at π/2 𝟙, it is about 1.6 × 10¹⁶𝟙, the complex value.
- Where the parts lie decades apart, the hyperbolic tangent equals the reference. Where ε² is 0 or
  −1, |s| takes values up to 711, and |t| from 10⁻¹² to half the largest float. Where ε² = +1, one
  part takes values from 10⁻¹² to 711, and the other is up to 10¹⁶ times smaller. Both parts also
  take values from 373.3 to half the largest float, within 8 of each other. The law first takes
  edges, as 20𝟏 + 10²⁰𝟙, 5𝟏 + 10⁻⁶𝟙, pairs of the largest float, and pairs on the two sides of 2³³
  and 2⁵².
- 𝐦⟑ⁿ equals the product of n copies of 𝐦 under the whole product of the library, from 𝟏. The
  exponent runs from 0 to 11 across the pairs, so 𝟎⟑⁰ = 𝟏 is a sample. Also 𝐦⟑ᵃ⁺ᵇ = 𝐦⟑ᵃ ⟑ 𝐦⟑ᵇ,
  where a is half of n, rounded down. At that exponent and at 97, 𝐦⟑ⁿ equals the authority of its
  algebra. Table 3.4 takes 1 in place of 0, since (3.25) holds for positive n alone.
- (𝐧 / 𝐦) ⟇ 𝐦 = 𝐧, for a pair, and for a whole multivector over a pair with both parts.
- The division of a typed 𝐦 equals the division of 𝐦 widened, exactly, or neither has a value. Its
  type is that of `⟇`. The law takes seven types: vector, even, odd, pair, vector with a scalar, no
  bases and whole. One pair in eight is zero, and two in eight lack one part.
- Each law holds under the antiproduct as well, but the authorities at cga3d to cga6d.
- Under the rigid metric, the root of 𝐦 ∙ 𝐦 under ⟑ equals the bulk norm of the library, and the
  root of 𝐦 ∘ 𝐦 under ⟇ equals its weight norm. A multivector divided by its weight norm equals
  `^` of the library.
- Under the conformal metric, the radius norm squared under ⟇ gives 𝐦 ∘ 𝐦 back. It has a value
  exactly where the pair has a root: always where ε² = −1, and for a real object alone where
  ε² = +1.
- Each value equals the float root of 𝐦 ∘ 𝐦 on 𝟙, or of −𝐦 ∘ 𝐦 on 𝟏, a reference that reads no
  root of a pair. The samples of each sign pass a floor.
- The radius norm of zero is 0, and a square of +∞ gives ∞𝟙. A square of −∞ gives ∞𝟏 where
  ε² = −1, and none where ε² = +1. A square of NaN gives NaN on both parts, as the float root does.
- On null points, whose 𝐦 ∘ 𝐦 rounds to either side of zero, the radius norm has a value exactly
  where the pair has a root.
- Round points of radius r and weight w take w²(2aʷaᵘ − |a|²) = ±w²r², as Table 4.13 gives. The
  radius norm of each is |w|r𝟙, |w|r𝟏 or none, and its division by the weight norm is r𝟙 or r𝟏.
- The typed `|⊘`, the whole `|⊘` and `normRadius` give one value, exactly, or none together. A
  typed vector holds it against its widened copy, on seeded vectors and on round points.
- At cga5d and cga4d, each round object takes random coefficients of each sign. Its radius norm
  equals the float root of its closed form in Table 4.13 or 4.29, on 𝟙 or on 𝟏. That reference
  reads no antidot of the library. The typed form equals the whole form exactly. The division by
  the round weight norm of Table 4.12 or 4.28 gives the radius.

A copy whose root takes the smaller part by its own root fails the law of the small part at cga3d
and cga4d. Its root of 1𝟏 + 10⁻¹⁰𝟙 misses the weight by 10⁻¹⁰, and the law stops it. So the laws
see the cancellation. A copy whose `|⊘` gives 0 where 𝐦 ∘ 𝐦 is within 10⁻⁹ of zero fails the law of
null points at cga3d. A copy whose `|⊘` gives none for NaN fails the law of NaN there.

A copy whose power multiplies on each clear bit of n fails (3.25) at rga4d, for 𝐦⟑¹ of zero. A
copy whose hyperbolic sine takes −ε² fails its series under ⟇ at cga4d, for 1𝟏. Both ran on
2026-12-08.

A copy whose hyperbolic tangent takes the ratio fails the law at 360𝟏 + 𝟙 at rga4d and cga5d, and
at 12𝟏 + 12𝟙 at cga3d. The law past the range of the ratio stops it alone too. A copy whose
denominator is 1 + u² + 2u cos 2t, with u = e^(−2|s|), fails at cga4d and cga5d. Its form under ⟇
is none at π/2 𝟏. The law near the poles stops it alone too. That copy is none within about
3 × 10⁻⁵ of the pole at π/2 𝟙, at cga5d.

Each copy below changes one step of this form, and ran on 2026-12-10. A copy that takes tanh s as
(1 − e^(−2|s|)) / (1 + e^(−2|s|)) fails the law of each part at cga5d. With the other laws of each
part off, the law near the poles stops it, by the ratio and by each part alone. A copy without
sech s in the part on 𝟙 fails the law of each part at rga4d and cga5d. A copy that swaps the two
parts where ε² = +1 fails it at cga3d. A copy that takes sech² s before S and C fails the law of
parts decades apart at rga4d, at 400𝟏 + 10³⁰⁰𝟙.

A copy that scales by sech² s and sech² t where ε² = +1 gives NaN at 400𝟏 + 10³⁰⁰𝟙. The law of parts
decades apart stops it at cga3d. A copy that takes the form in ε² where ε² = +1 gives NaN at about
−0.69𝟏 − 711𝟙. The law past the range of the ratio stops it at cga3d. A copy without the test of |s|
against |t| fails the law of each part on the shared pairs at cga3d.

A copy that takes sech² s as 1 − tanh² s, and the idempotents where ε² = +1, fails the laws of each
part. The law of parts decades apart stops it at 20𝟏 + 10²⁰𝟙 at rga4d and cga5d, and at
5𝟏 + 10⁻⁶𝟙 at cga3d. On the shared pairs, the law of each part stops it at 1𝟏 + 10⁻¹⁰𝟙 at cga3d.
Past the range of the ratio, that law stops it at about 2.75𝟏 + 356𝟙 at cga3d.

A reference that subtracts ln 2 from |s| and from |t| apart fails a correct form, where ε² = +1.
The two sides of a power of two round ln 2 apart, so the gap loses up to one unit of |x|. The law
of parts decades apart stops that reference at cga3d and cga6d, at the edge across 2⁵².

The laws hold at each of the nine algebras, by runs under Nim 2.4.0 on 2026-12-10. Each run took the
library at that day's pin, `7ef9f4d`, with this change and its bases applied. The table comes from a
run of `laws.nim` at library commit `7ef9f4d`, on 2026-11-29, and the runs of 2026-12-10 give the
same counts. That run was on `linux amd64, 4 cores`, a Xeon of family 6 model 173. It counts the
pairs with a root, of 4 114. It also counts the multivectors whose 𝐦 ∘ 𝐦 is negative, of 4 096,
where the float root of pin is NaN. For each of them `|⊘` is imaginary where ε² = −1, and none where
ε² = +1. The law of existence fixes which.

| Algebra        | ε² | Pairs with a root | 𝐦 ∘ 𝐦 negative, pin NaN | `\|⊘` of those |
|----------------|----|-------------------|-------------------------|----------------|
| rga2d to rga6d | 0  | 2 113             |                         |                |
| cga3d          | +1 | 1 090             | 2 066                   | none           |
| cga4d          | −1 | 4 114             | 2 053                   | imaginary      |
| cga5d          | −1 | 4 114             | 2 098                   | imaginary      |
| cga6d          | +1 | 1 090             | 2 041                   | none           |

The bench times one function of this proposal, `|⊘`, as `norm_radius` at cga4d and cga5d. Each
other function on a homogeneous scalar spends a few operations on two coefficients, and no record
times it.

A time probe for #921D57 b timed the hyperbolic tangent before and after this form. One source of
the probe built against two libraries. One holds P10 at `802988393`, with the ratio, and one holds
P10 at `cf21d616f`, with this form. The two libraries differ in `tanh` alone, so `cosh` and `sinh`
of P10 are the controls. Each function ran through a wrapper that the compiler does not inline.

The wrapper of `tanh` is a direct call, and `tanh` is in another C file of the library, with no
LTO. The controls ran through a proc variable. The inputs were 1 024 pairs, with s and t uniform in
[−4, 4], where the ratio has a value. One run swept them 400 times, and one take was 41 runs in one
process. Each algebra ran six takes of each build, before and after in turn, in two series.

| Algebra | ε² | Before, ns | After, ns | After / before, A and B | Controls, after / before |
|---------|----|------------|-----------|-------------------------|--------------------------|
| rga4d   | 0  | 31.52      | 22.94     | 0.728 and 0.719         | 0.978 to 1.006           |
| cga5d   | −1 | 40.15      | 35.22     | 0.877 and 0.878         | 0.995 to 1.012           |
| cga3d   | +1 | 45.26      | 34.19     | 0.755 and 0.783         | 1.011 to 1.033           |

The times are of `tanh`, and the controls are `cosh` and `sinh`. Each time is the median over the
six takes of series A, of the median of each take. Each ratio is of such medians, and each figure is
measured. So this form takes ×0.72 to ×0.88 of the time of the ratio. That is below the bound of
×1.10 that the Architect set (#921D58 a).

VII.9 asks that a change show beyond the spread of unchanged functions, in two pairs of takes. Here
the two series are the two pairs. In each series, the ratio of `tanh` lies below the ratios of both
controls at each algebra. By single pairs of takes, `tanh` lies below each pair of the controls in
takes 4 to 6. In takes 1 to 3 it overlaps them at rga4d and cga5d in series A, and at rga4d and
cga3d in series B.

Two pairs at rga4d were above 1.10, at 1.192 and 1.154. In each of them, a slow period of the
machine slowed `tanh`, `cosh` and `sinh` by about one factor. The same slow periods hit takes of the
ratio too. Each other pair of `tanh` is at most 0.906.

The probe ran from 20:50 to 20:53 UTC on 2026-12-10, on `linux amd64, 4 cores`. That is a Xeon of
family 6 model 173 at 2.30 GHz, under KVM. It took Nim 2.4.0 and gcc 13.3.0, with `-d:release`,
which gives the C flags `-O3 -fno-math-errno -fno-strict-aliasing`. The time outside [−4, 4] is
unmeasured, and so are `tanhAnti`, the whole bench and other machines.
