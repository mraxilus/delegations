## Hold laws of homogeneous scalar s𝟏 + t𝟙, as library carrying this change exports it
##   (`homogeneous-scalar`).
##   Evaluation compiles this against library with change applied, at each algebra its claim
##     names. Exit code is verdict: every law below holds, or program stops on assertion.
##   Each law compares against product, complement or norm of library, or against authority:
##     - Lengyel's `DualNum` and book's Table 3.4 under rigid metric;
##     - `std/complex` where ε² = -1;
##     - idempotents where ε² = +1.
##     Here ε² is that of 𝟙 ⟑ 𝟙 = ε²𝟏.
##   Samples cover zero, basis elements and edges of each domain. Then they cover seeded pairs
##     and multivectors with each coefficient in [-1, 1].
##   Hyperbolic tangent equals ratio of Equation 3.34, sinh⟑𝐦 ⟑ (cosh⟑𝐦)⟑⁻¹, where ratio has value.
##     Ratio has value near complex poles too, and law there holds tanh to it.
##     Each part holds own relative tolerance against reference in log domain, on every sample.
##       Reference shares no cancelling step with library's form, so cancellation in form shows.
##       Samples past float range of cosh², and where parts lie decades apart, hold it alone.
##   Division of multivector of any type equals that of it widened, in type that ⟇ reaches.
##   Radius norm `|⊘`, typed and whole, and its alias `normRadius` hold one root of 𝐦∘𝐦 under ⟇.
##     Each value equals float root of ±𝐦∘𝐦 on its part; pin's root of negative square is NaN.
##     Each round object holds closed form of book, Table 4.13 at cga5d and Table 4.29 at cga4d.
##     Imaginary object has none where pair is split-complex, as no pair squares to negative there.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[complex, fenv, math, options, random, strformat]

import pga


const  #  Fix samples, floor, seed, terms, exponents, ranges of tanh, vectors, and NaN vector.
  SAMPLES = 4096  ## Count seeded samples each law is checked on.
  SAMPLES_FLOOR = SAMPLES div 8  ## Set fewest samples guarded law passes, so filtering guard fails.
  SAMPLES_TABLE = 2 * SAMPLES  ## Count samples of each round object, so rarer sign passes floor.
  SEED = 0  ## Fix seed of sample generator, so every run checks same samples.
  TERMS_SERIES = 30  ## Count terms of each power series checked against.
  EXPONENTS = 12  ## Count whole exponents, from zero, that pairs take in turn.
  EXPONENT_LARGE = 97  ## Set exponent of seven bits that authority checks, short of float range.
  MAGNITUDE_OVERFLOW = 356.0  ## Set magnitude whose cosh² passes float range, from about 355.6.
  MAGNITUDE_CANCELLATION = 12.0
    ## Set magnitude of both parts from which modulus of cosh⟑𝐦 cancels when split, from about 11.
  POLES = 5  ## Count poles of complex tanh, around zero, that samples visit.
  RADIUS_POLE_MAX = 1e-4  ## Bound distance of samples from pole, where cosh 2s + cos 2t cancels.
  RADIUS_POLE_MIN = 1e-12  ## Bound distance from below, where 1 − e^(−2|s|) rounds small s.
  MAGNITUDE_UNDERFLOW = 373.3  ## Set magnitude past which sech² underflows, from about 373.26.
  MAGNITUDE_COSH = 711.0  ## Set magnitude whose cosh passes float range, from about 710.48.
  MAGNITUDE_PART_MIN = 1e-12  ## Bound magnitude of part from below, where parts lie decades apart.
  DECADES_APART = 16.0  ## Count decades by which one part may lie below other, past precision.
  SUITE_441 = [
    0.26439620787267393, -0.48037647709926767, 0.38634158509384697, -0.18453193800986453,
  ]  ## Hold vector 441 of pool of `tests/suites.nim` at cga4d, whose roots printed NaN.

  #  Choose bases of grade one, so typed radius norm reads table of vector type.
  VECTORS = block:
    var bases: Bases
    for basis in Basis:
      if basis.grade == Grade.vector: bases.incl basis
    bases

type Logarithm = tuple[head, rest: Coefficient]
  ## Define logarithm of size as |x| and rest, so difference of two subtracts each |x| first.
  ##   Sum |x| − ln 2 rounds on grid of |x|, and two sides of power of two round ln 2 apart.
  ##     Heads within factor 2 subtract exactly instead (Sterbenz), so gap keeps every bit.



#[ Oracles ]#

func scale(m: MultivectorScalars, factor: Coefficient): MultivectorScalars =
  ## Scale both parts of homogeneous scalar by factor.
  initMultivectorScalars(factor * m[Basis.scalar], factor * m[Basis.scalarAnti])


func complement(m: MultivectorScalars): MultivectorScalars =
  ## Get complement of homogeneous scalar through library's, i.e. /𝐦.
  toMultivectorScalars(/m.toMultivector)


func product(m, n: MultivectorScalars): MultivectorScalars =
  ## Multiply homogeneous scalars through library's geometric product, i.e. 𝐦 ⟑ 𝐧.
  toMultivectorScalars(m.toMultivector ⟑ n.toMultivector)


func productAnti(m, n: MultivectorScalars): MultivectorScalars =
  ## Multiply homogeneous scalars through library's antiproduct, i.e. 𝐦 ⟇ 𝐧.
  toMultivectorScalars(m.toMultivector ⟇ n.toMultivector)


func series(
  m: MultivectorScalars, terms: array[TERMS_SERIES, Coefficient], as_anti: static bool
): MultivectorScalars =
  ## Compute power series Σ cₖ 𝐦ᵏ under library's product or antiproduct.
  ##   Independent of closed forms.
  var power = when as_anti: initMultivectorScalars(0, 1) else: initMultivectorScalars(1, 0)
  for term in terms:
    result = result + power.scale(term)
    power = when as_anti: productAnti(power, m) else: product(power, m)


func constructTerms(
  phase: static int, as_circular: static bool
): array[TERMS_SERIES, Coefficient] {.compileTime.} =
  ## Construct coefficients of exponential, or of odd or even part where phase is 1 or 0.
  ##   Exponential takes phase -1: every term 1 / k!.
  ##   Circular sine and cosine alternate signs; hyperbolic ones keep every sign positive.
  var factorial = 1.0
  for k in 0..<TERMS_SERIES:
    if k > 0: factorial *= float(k)
    result[k] =
      if phase >= 0 and k mod 2 != phase: 0.0
      elif as_circular and (k div 2) mod 2 == 1: -1 / factorial
      else: 1 / factorial


const  #  Construct coefficients of power series of exp, sin, cos, sinh and cosh, once.
  TERMS_EXP = constructTerms(-1, as_circular = false)  ## Hold coefficients of exp⟑𝐦.
  TERMS_SIN = constructTerms(1, as_circular = true)  ## Hold coefficients of sin⟑𝐦.
  TERMS_COS = constructTerms(0, as_circular = true)  ## Hold coefficients of cos⟑𝐦.
  TERMS_SINH = constructTerms(1, as_circular = false)  ## Hold coefficients of sinh⟑𝐦.
  TERMS_COSH = constructTerms(0, as_circular = false)  ## Hold coefficients of cosh⟑𝐦.


func size(m: MultivectorScalars): Coefficient =
  ## Get larger part of homogeneous scalar in magnitude, i.e. max(|s|, |t|).
  max(abs(m[Basis.scalar]), abs(m[Basis.scalarAnti]))


func isNear(actual, expected: MultivectorScalars; scale: Coefficient): bool =
  ## Decide whether pairs agree within tolerance at scale of terms that formed actual.
  ##   Product of large inverse and small part cancels to rounding of its terms, not of result.
  for basis in [Basis.scalar, Basis.scalarAnti]:
    let bound = TOLERANCE_ABS * max([1.0, scale, abs(actual[basis]), abs(expected[basis])])
    if abs(actual[basis] - expected[basis]) > bound: return false
  true


func isNearParts(actual, expected: MultivectorScalars): bool =
  ## Decide whether each part agrees within tolerance relative to its own expected value.
  ##   Floor at smallest normal float, as part below it keeps no relative precision.
  for basis in [Basis.scalar, Basis.scalarAnti]:
    let bound = max(TOLERANCE_ABS * abs(expected[basis]), minimumPositiveValue(Coefficient))
    if not (abs(actual[basis] - expected[basis]) <= bound): return false
  true


func isRooted(m: MultivectorScalars): bool =
  ## Decide whether pair has real root under geometric product, by domain of its algebra.
  let (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
  when SQUARES_WEDGE_DOT.base == -1: true
  elif SQUARES_WEDGE_DOT.base == 0: s > 0 or (s == 0 and t == 0)
  else: s >= abs(t)


func isInvertible(m: MultivectorScalars): bool =
  ## Decide whether pair has inverse: modulus s² − ε²t² beyond zero at scale of its terms.
  let
    (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
    modulus_squared = s * s - SQUARES_WEDGE_DOT.base * t * t
  abs(modulus_squared) > TOLERANCE_ABS * (s * s + abs(SQUARES_WEDGE_DOT.base) * t * t)


func toComplex(m: MultivectorScalars): Complex64 =
  ## Map pair to complex number, 𝟏 to 1 and 𝟙 to i, where ε² = -1.
  complex64(m[Basis.scalar], m[Basis.scalarAnti])


func toScalars(c: Complex64): MultivectorScalars =
  ## Map complex number to pair, 1 to 𝟏 and i to 𝟙, where ε² = -1.
  initMultivectorScalars(c.re, c.im)


func idempotent(
  m: MultivectorScalars, function: proc (x: float): float {.nimcall, noSideEffect.}
): MultivectorScalars =
  ## Apply function on each idempotent of split-complex pair, i.e. at s + t and at s − t.
  let
    (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
    (plus, minus) = (function(s + t), function(s - t))
  initMultivectorScalars((plus + minus) / 2, (plus - minus) / 2)


func idempotentPower(m: MultivectorScalars, exponent: Natural): MultivectorScalars =
  ## Raise split-complex pair to whole power on each idempotent, as `idempotent` applies function.
  let
    (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
    (plus, minus) = ((s + t)^exponent, (s - t)^exponent)
  initMultivectorScalars((plus + minus) / 2, (plus - minus) / 2)



#[ Lengyel's Dual Number ]#

func inverseLengyel(s, t: Coefficient): MultivectorScalars =
  ## Transcribe `Inverse` of `TSDualNum.h`: (1 / s, -t / s²).
  let a = 1 / s
  initMultivectorScalars(a, -t * (a * a))


func sqrtLengyel(s, t: Coefficient): MultivectorScalars =
  ## Transcribe `Sqrt` of `TSDualNum.h`: (s / √s, t / (2√s)).
  let a = 1 / math.sqrt(s)
  initMultivectorScalars(s * a, t * (a * 0.5))


func sqrtInverseLengyel(s, t: Coefficient): MultivectorScalars =
  ## Transcribe `InverseSqrt` of `TSDualNum.h`: (1 / √s, -t / (2 s√s)).
  let a = 1 / math.sqrt(s)
  initMultivectorScalars(a, -t * (a * a) * (a * 0.5))


func expLengyel(s, t: Coefficient): MultivectorScalars =
  ## Transcribe `Exp` of `TSDualNum.h`: (eˢ, t eˢ).
  let a = math.exp(s)
  initMultivectorScalars(a, t * a)


func sinLengyel(s, t: Coefficient): MultivectorScalars =
  ## Transcribe `Sin` of `TSDualNum.h`: (sin s, t cos s).
  initMultivectorScalars(math.sin(s), t * math.cos(s))


func cosLengyel(s, t: Coefficient): MultivectorScalars =
  ## Transcribe `Cos` of `TSDualNum.h`: (cos s, -t sin s).
  initMultivectorScalars(math.cos(s), -t * math.sin(s))


func tanLengyel(s, t: Coefficient): MultivectorScalars =
  ## Transcribe `Tan` of `TSDualNum.h`: (tan s, t (tan² s + 1)).
  let a = math.tan(s)
  initMultivectorScalars(a, t * (a * a + 1))



#[ Book's Dual Number Operations ]#

# Transcribe column of geometric product of Table 3.4, page 126, which `DualNum` lacks.
#   Column of antiproduct is complement of this column with s and t swapped.

func powerBook(s, t: Coefficient, exponent: Positive): MultivectorScalars =
  ## Transcribe power, Equation 3.25: (sⁿ, n sⁿ⁻¹ t), for positive whole n alone.
  initMultivectorScalars(s^exponent, float(exponent) * s^(exponent - 1) * t)


func sinhBook(s, t: Coefficient): MultivectorScalars =
  ## Transcribe hyperbolic sine: (sinh s, t cosh s).
  initMultivectorScalars(math.sinh(s), t * math.cosh(s))


func coshBook(s, t: Coefficient): MultivectorScalars =
  ## Transcribe hyperbolic cosine: (cosh s, t sinh s).
  initMultivectorScalars(math.cosh(s), t * math.sinh(s))


func tanhBook(s, t: Coefficient): MultivectorScalars =
  ## Transcribe hyperbolic tangent: (tanh s, t (1 − tanh² s)).
  let a = math.tanh(s)
  initMultivectorScalars(a, t * (1 - a * a))



#[ Hyperbolic Tangent References ]#

func isFinite(m: MultivectorScalars): bool =
  ## Decide whether both parts of pair are finite, neither infinite nor NaN.
  for basis in [Basis.scalar, Basis.scalarAnti]:
    if m[basis].classify in {fcInf, fcNegInf, fcNan}: return false
  true


func tanhRatio(m: MultivectorScalars): Option[MultivectorScalars] =
  ## Get hyperbolic tangent by ratio of Equation 3.34, i.e. sinh⟑𝐦 ⟑ (cosh⟑𝐦)⟑⁻¹.
  ##   None where cosh⟑𝐦 has no inverse, and NaN where its squares pass float range.
  let cosine_inverse = inverse(cosh(m))
  if cosine_inverse.isNone: return
  some(sinh(m) ⟑ cosine_inverse.get)


func tanhRatioAnti(m: MultivectorScalars): Option[MultivectorScalars] =
  ## Get hyperbolic tangent by ratio of Equation 3.34 under antiproduct, i.e. sinh⟇𝐦 ⟇ (cosh⟇𝐦)⟇⁻¹.
  let cosine_inverse_anti = inverseAnti(coshAnti(m))
  if cosine_inverse_anti.isNone: return
  some(sinhAnti(m) ⟇ cosine_inverse_anti.get)


func logarithmCosh(x: Coefficient): Logarithm =
  ## Get logarithm of hyperbolic cosine past float range, i.e. |x| + (ln(1 + e^(−2|x|)) − ln 2).
  ##   Takes ln(1 + y) where log1p would serve, which Nim lacks.
  ##     Log domain asks absolute error of logarithm alone, and that stays few rounding errors.
  (head: abs(x), rest: ln(1 + math.exp(-2 * abs(x))) - ln(2.0))


func logarithmSinh(x: Coefficient): Logarithm =
  ## Get logarithm of hyperbolic sine of |x| past float range, i.e. ln sinh |x|.
  ##   Float sinh where finite, as |x| + ln(1 − e^(−2|x|)) − ln 2 cancels for small |x|.
  ##   Else |x| − ln 2, where e^(−2|x|) underflows, so asymptote is exact to rounding.
  let value = math.sinh(abs(x))
  (head: abs(x), rest: (if value < Inf: ln(value) - abs(x) else: -ln(2.0)))


func difference(a, b: Logarithm): Coefficient =
  ## Subtract logarithms, heads first, so gap between sizes keeps every bit.
  (a.head - b.head) + (a.rest - b.rest)


func tanhLogarithmic(s, t: Coefficient): MultivectorScalars =
  ## Get hyperbolic tangent of s𝟏 + t𝟙 in log domain, by arithmetic library's form does not share.
  ##   I.e. (sinh s cosh s 𝟏 + C S 𝟙) / (sinh² s + C²), C and S even and odd parts of exp⟑(t𝟙).
  ##   Each factor enters as logarithm of its size, so no step overflows or underflows early.
  ##   Sum of squares is larger square times 1 + e^(−2 gap) of logarithms, so it cancels nowhere.
  ##   Each part within about 2e-13 of exact, relative, over float range.
  ##     Measured 2026-12-10 against mpmath at 80 digits, on 144 055 pairs at rga4d, cga3d, cga5d.
  ##       Pairs on both sides of each power of two from 2²⁰ to 2⁵⁴ among them.
  let
    (logarithm_cosine, logarithm_sine, product) =
      when SQUARES_WEDGE_DOT.base == -1:
        (
          (head: 0.0, rest: ln(abs(math.cos(t)))),
          (head: 0.0, rest: ln(abs(math.sin(t)))),
          math.sin(t) * math.cos(t),
        )
      elif SQUARES_WEDGE_DOT.base == 0: ((head: 0.0, rest: 0.0), (head: 0.0, rest: ln(abs(t))), t)
      else: (logarithmCosh(t), logarithmSinh(t), t)
    logarithm_sinh = logarithmSinh(s)
    gap = difference(logarithm_sinh, logarithm_cosine)
    logarithm_larger = if gap >= 0: logarithm_sinh else: logarithm_cosine
    logarithm_excess = ln(1 + math.exp(-2 * abs(gap)))
  initMultivectorScalars(
    copySign(
      math.exp(difference(logarithm_sinh, logarithm_larger) +
          difference(logarithmCosh(s), logarithm_larger) - logarithm_excess),
      s,
    ),
    copySign(
      math.exp(difference(logarithm_sine, logarithm_larger) +
          difference(logarithm_cosine, logarithm_larger) - logarithm_excess),
      product,
    ),
  )



#[ Laws ]#

proc holdTables() =
  ## Hold squares and products of pairs against library.
  let (one, one_anti) = (initElement(Basis.scalar), initElement(Basis.scalarAnti))
  doAssert (one_anti ⟑ one_anti) =~ SQUARES_WEDGE_DOT.base * one,
    &"Square must agree with library's ⟑; got `{SQUARES_WEDGE_DOT.base}`."
  doAssert (one ⟇ one) =~ SQUARES_WEDGE_DOT.anti * one_anti,
    &"Square must agree with library's ⟇; got `{SQUARES_WEDGE_DOT.anti}`."
  for _ in 1..SAMPLES:
    let
      m = initMultivectorScalars(rand(-1.0..1.0), rand(-1.0..1.0))
      n = initMultivectorScalars(rand(-1.0..1.0), rand(-1.0..1.0))
    doAssert (m ⟑ n) =~ product(m, n), "Pair ⟑ must equal library's."
    doAssert (m ⟇ n) =~ productAnti(m, n), "Pair ⟇ must equal library's."


proc holdFunctions(pairs: openArray[MultivectorScalars]): array[11, int] =
  ## Hold law of each function and its anti form on pairs; count samples each guarded law passed.
  let (unit, unit_anti) = (initMultivectorScalars(1, 0), initMultivectorScalars(0, 1))
  for i, m in pairs:
    let
      (s, t) = (m[Basis.scalar], m[Basis.scalarAnti])
      is_small = abs(s) <= 1 and abs(t) <= 1

    # Hold inverse: 𝐦 ⟑ 𝐦⟑⁻¹ = 𝟏 and 𝐦 ⟇ 𝐦⟇⁻¹ = 𝟙, and none exactly where modulus vanishes.
    let (inverse_m, inverse_anti) = (inverse(m), inverseAnti(m))
    doAssert inverse_m.isSome == isInvertible(m), &"Inverse exists by modulus; got `{m=}`."
    doAssert inverse_anti.isSome == isInvertible(complement(m)), &"Antiinverse; got `{m=}`."
    if inverse_m.isSome:
      inc result[0]
      doAssert product(m, inverse_m.get).isNear(unit, m.size * inverse_m.get.size),
        &"𝐦 ⟑ 𝐦⟑⁻¹ must be 𝟏; got `{m=}`."
    if inverse_anti.isSome:
      doAssert productAnti(m, inverse_anti.get).isNear(unit_anti, m.size * inverse_anti.get.size),
        &"𝐦 ⟇ 𝐦⟇⁻¹ must be 𝟙; got `{m=}`."

    # Hold root: ⟑√𝐦 ⟑ ⟑√𝐦 = 𝐦 with s ≥ 0, and none exactly outside domain.
    let (root, root_anti) = (sqrt(m), sqrtAnti(m))
    doAssert root.isSome == isRooted(m), &"Root exists by domain; got `{m=}`."
    doAssert root_anti.isSome == isRooted(complement(m)), &"Antiroot by domain; got `{m=}`."
    if root.isSome:
      inc result[1]
      doAssert product(root.get, root.get) =~ m and root.get[Basis.scalar] >= 0,
        &"⟑√𝐦 ⟑ ⟑√𝐦 must be 𝐦, s ≥ 0; got `{root.get.toMultivector}` for `{m.toMultivector}`."
    if root_anti.isSome:
      doAssert productAnti(root_anti.get, root_anti.get) =~ m and
          root_anti.get[Basis.scalarAnti] >= 0,
        &"⟇√𝐦 ⟇ ⟇√𝐦 must be 𝐦, t ≥ 0; got `{root_anti.get.toMultivector}`."

    # Hold inverse root: (⟑√𝐦)⟑⁻¹ squared, times 𝐦 under ⟑, is 𝟏 where root and inverse exist.
    let root_inverse = sqrtInverse(m)
    if root_inverse.isSome:
      inc result[2]
      let square = product(root_inverse.get, root_inverse.get)
      doAssert product(square, m).isNear(unit, square.size * m.size),
        &"Square of (⟑√𝐦)⟑⁻¹, times 𝐦, must be 𝟏; got `{m=}`."
    let root_inverse_anti = sqrtInverseAnti(m)
    if root_inverse_anti.isSome:
      let square_anti = productAnti(root_inverse_anti.get, root_inverse_anti.get)
      doAssert productAnti(square_anti, m).isNear(unit_anti, square_anti.size * m.size),
        &"Square of (⟇√𝐦)⟇⁻¹, times 𝐦, must be 𝟙; got `{m=}`."

    # Hold exponential, circular and hyperbolic sine and cosine against power series, and laws.
    if is_small:
      inc result[3]
      doAssert exp(m) =~ series(m, TERMS_EXP, as_anti = false), &"exp⟑ is series; got `{m=}`."
      doAssert sin(m) =~ series(m, TERMS_SIN, as_anti = false), &"sin⟑ is series; got `{m=}`."
      doAssert cos(m) =~ series(m, TERMS_COS, as_anti = false), &"cos⟑ is series; got `{m=}`."
      doAssert sinh(m) =~ series(m, TERMS_SINH, as_anti = false), &"sinh⟑ is series; got `{m=}`."
      doAssert cosh(m) =~ series(m, TERMS_COSH, as_anti = false), &"cosh⟑ is series; got `{m=}`."
      doAssert expAnti(m) =~ series(m, TERMS_EXP, as_anti = true), &"exp⟇ is series; got `{m=}`."
      doAssert sinAnti(m) =~ series(m, TERMS_SIN, as_anti = true), &"sin⟇ is series; got `{m=}`."
      doAssert cosAnti(m) =~ series(m, TERMS_COS, as_anti = true), &"cos⟇ is series; got `{m=}`."
      doAssert sinhAnti(m) =~ series(m, TERMS_SINH, as_anti = true), &"sinh⟇ series; got `{m=}`."
      doAssert coshAnti(m) =~ series(m, TERMS_COSH, as_anti = true), &"cosh⟇ series; got `{m=}`."
    let n = pairs[(i+1) mod pairs.len]
    doAssert exp(n + m) =~ product(exp(n), exp(m)), &"exp⟑ of sum is product; got `{m=}`."
    doAssert expAnti(n + m) =~ productAnti(expAnti(n), expAnti(m)), &"Same under ⟇; got `{m=}`."
    doAssert product(sin(m), sin(m)) + product(cos(m), cos(m)) =~ unit,
      &"Squares of sin⟑𝐦 and cos⟑𝐦 must sum to 𝟏; got `{m=}`."
    doAssert productAnti(sinAnti(m), sinAnti(m)) + productAnti(cosAnti(m), cosAnti(m)) =~
        unit_anti,
      &"Squares of sin⟇𝐦 and cos⟇𝐦 must sum to 𝟙; got `{m=}`."
    doAssert exp(m) =~ cosh(m) + sinh(m), &"exp⟑𝐦 must be cosh⟑𝐦 + sinh⟑𝐦; got `{m=}`."
    doAssert expAnti(m) =~ coshAnti(m) + sinhAnti(m), &"Same under ⟇; got `{m=}`."
    doAssert product(cosh(m), cosh(m)) + product(sinh(m), sinh(m)).scale(-1) =~ unit,
      &"Squares of cosh⟑𝐦 and sinh⟑𝐦 must differ by 𝟏; got `{m=}`."
    doAssert productAnti(coshAnti(m), coshAnti(m)) +
        productAnti(sinhAnti(m), sinhAnti(m)).scale(-1) =~ unit_anti,
      &"Squares of cosh⟇𝐦 and sinh⟇𝐦 must differ by 𝟙; got `{m=}`."

    # Hold tangent: tan⟑𝐦 ⟑ cos⟑𝐦 = sin⟑𝐦, and none exactly where cosine has no inverse.
    let (tangent, tangent_anti) = (tan(m), tanAnti(m))
    doAssert tangent.isSome == isInvertible(cos(m)), &"Tangent exists by cosine; got `{m=}`."
    doAssert tangent_anti.isSome == isInvertible(complement(cosAnti(m))),
      &"Antitangent exists by anticosine; got `{m=}`."
    if tangent.isSome:
      inc result[4]
      doAssert product(tangent.get, cos(m)).isNear(sin(m), tangent.get.size * cos(m).size),
        &"tan⟑𝐦 ⟑ cos⟑𝐦 must be sin⟑𝐦; got `{m=}`."
    if tangent_anti.isSome:
      let scale_anti = tangent_anti.get.size * cosAnti(m).size
      doAssert productAnti(tangent_anti.get, cosAnti(m)).isNear(sinAnti(m), scale_anti),
        &"tan⟇𝐦 ⟇ cos⟇𝐦 must be sin⟇𝐦; got `{m=}`."

    # Hold hyperbolic tangent: value on each pair, as no float pair is pole.
    #   Each part within own tolerance of reference in log domain.
    #   Equal to ratio of 3.34 wherever ratio has value, and tanh⟑𝐦 ⟑ cosh⟑𝐦 = sinh⟑𝐦.
    let (tangent_hyperbolic, tangent_hyperbolic_anti) = (tanh(m), tanhAnti(m))
    doAssert tangent_hyperbolic.isSome and tangent_hyperbolic_anti.isSome,
      &"Hyperbolic tangent must have value on each pair; got `{m=}`."
    doAssert tangent_hyperbolic.get.isNearParts(tanhLogarithmic(s, t)),
      &"Each part of tanh⟑𝐦 must keep own precision; got `{tangent_hyperbolic.get}` for `{m=}`."
    doAssert tangent_hyperbolic_anti.get.isNearParts(complement(tanhLogarithmic(t, s))),
      &"Each part of tanh⟇𝐦 must keep own precision; got `{tangent_hyperbolic_anti.get}`."
    let (ratio, ratio_anti) = (tanhRatio(m), tanhRatioAnti(m))
    if ratio.isSome:
      inc result[9]
      let scale_ratio = sinh(m).size * inverse(cosh(m)).get.size
      doAssert tangent_hyperbolic.get.isNear(ratio.get, scale_ratio),
        &"tanh⟑𝐦 must equal sinh⟑𝐦 ⟑ (cosh⟑𝐦)⟑⁻¹; got `{tangent_hyperbolic.get}` for `{m=}`."
    if ratio_anti.isSome:
      inc result[10]
      let scale_ratio_anti = sinhAnti(m).size * inverseAnti(coshAnti(m)).get.size
      doAssert tangent_hyperbolic_anti.get.isNear(ratio_anti.get, scale_ratio_anti),
        &"tanh⟇𝐦 must equal sinh⟇𝐦 ⟇ (cosh⟇𝐦)⟇⁻¹; got `{tangent_hyperbolic_anti.get}` for `{m=}`."
    if tangent_hyperbolic.isSome:
      inc result[8]
      let scale_hyperbolic = tangent_hyperbolic.get.size * cosh(m).size
      doAssert product(tangent_hyperbolic.get, cosh(m)).isNear(sinh(m), scale_hyperbolic),
        &"tanh⟑𝐦 ⟑ cosh⟑𝐦 must be sinh⟑𝐦; got `{m=}`."
    if tangent_hyperbolic_anti.isSome:
      let scale_hyperbolic_anti = tangent_hyperbolic_anti.get.size * coshAnti(m).size
      doAssert productAnti(tangent_hyperbolic_anti.get, coshAnti(m)).isNear(
        sinhAnti(m), scale_hyperbolic_anti
      ), &"tanh⟇𝐦 ⟇ cosh⟇𝐦 must be sinh⟇𝐦; got `{m=}`."

    # Hold power: 𝐦⟑ⁿ is n-fold product of library, and sum of exponents is product of powers.
    #   Exponent zero gives unit, zero pair included, as empty product.
    let exponent = i mod EXPONENTS
    var (repeated, repeated_anti) = (unit, unit_anti)
    for _ in 1..exponent:
      repeated = product(repeated, m)
      repeated_anti = productAnti(repeated_anti, m)
    let
      (raised, raised_anti) = (power(m, exponent), powerAnti(m, exponent))
      part = exponent div 2
    doAssert raised.isNear(repeated, repeated.size),
      &"𝐦⟑ⁿ must be n-fold ⟑; got `{raised.toMultivector}` for `{m=}`, `{exponent=}`."
    doAssert raised_anti.isNear(repeated_anti, repeated_anti.size),
      &"𝐦⟇ⁿ must be n-fold ⟇; got `{raised_anti.toMultivector}` for `{m=}`, `{exponent=}`."
    doAssert raised.isNear(product(power(m, part), power(m, exponent - part)), raised.size),
      &"𝐦⟑ᵃ⁺ᵇ must be 𝐦⟑ᵃ ⟑ 𝐦⟑ᵇ; got `{m=}`, `{exponent=}`."
    doAssert raised_anti.isNear(
      productAnti(powerAnti(m, part), powerAnti(m, exponent - part)), raised_anti.size
    ), &"𝐦⟇ᵃ⁺ᵇ must be 𝐦⟇ᵃ ⟇ 𝐦⟇ᵇ; got `{m=}`, `{exponent=}`."

    # Hold division: (𝐧 / 𝐦) ⟇ 𝐦 = 𝐧, for pair and for multivector.
    let quotient = n / m
    if quotient.isSome:
      inc result[5]
      doAssert productAnti(quotient.get, m).isNear(n, quotient.get.size * m.size),
        &"(𝐧 / 𝐦) ⟇ 𝐦 must be 𝐧; got `{m=}`."
      let whole = toMultivectorScalars((n.toMultivector / m).get ⟇ m.toMultivector)
      doAssert whole.isNear(n, quotient.get.size * m.size), "(𝐧 / 𝐦) ⟇ 𝐦 must be 𝐧, as multivector."

    # Hold authority of algebra: Lengyel's forms, complex functions, or idempotents.
    when SQUARES_WEDGE_DOT.base == 0:
      doAssert exp(m) =~ expLengyel(s, t), &"`Exp` of Lengyel; got `{m=}`."
      doAssert sin(m) =~ sinLengyel(s, t), &"`Sin` of Lengyel; got `{m=}`."
      doAssert cos(m) =~ cosLengyel(s, t), &"`Cos` of Lengyel; got `{m=}`."
      doAssert expAnti(m) =~ complement(expLengyel(t, s)), "`AntiExp` of Lengyel."
      doAssert sinAnti(m) =~ complement(sinLengyel(t, s)), "`AntiSin` of Lengyel."
      doAssert cosAnti(m) =~ complement(cosLengyel(t, s)), "`AntiCos` of Lengyel."
      if s > 0:
        inc result[6]
        doAssert root.get =~ sqrtLengyel(s, t), &"`Sqrt` of Lengyel; got `{m=}`."
        doAssert root_inverse.get =~ sqrtInverseLengyel(s, t), "`InverseSqrt`."
        doAssert inverse_m.get =~ inverseLengyel(s, t), &"`Inverse`; got `{m=}`."
      if t > 0:
        doAssert root_anti.get =~ complement(sqrtLengyel(t, s)), "`AntiSqrt` of Lengyel."
        doAssert inverse_anti.get =~ complement(inverseLengyel(t, s)), "`AntiInverse`."
        doAssert root_inverse_anti.get =~ complement(sqrtInverseLengyel(t, s)),
          "`AntiInverseSqrt` of Lengyel."
      if tangent.isSome:
        doAssert tangent.get =~ tanLengyel(s, t), &"`Tan` of Lengyel; got `{m=}`."
      if tangent_anti.isSome:
        doAssert tangent_anti.get =~ complement(tanLengyel(t, s)), "`AntiTan` of Lengyel."
      doAssert sinh(m) =~ sinhBook(s, t), &"sinh⟑ of Table 3.4; got `{m=}`."
      doAssert cosh(m) =~ coshBook(s, t), &"cosh⟑ of Table 3.4; got `{m=}`."
      doAssert sinhAnti(m) =~ complement(sinhBook(t, s)), &"sinh⟇ of Table 3.4; got `{m=}`."
      doAssert coshAnti(m) =~ complement(coshBook(t, s)), &"cosh⟇ of Table 3.4; got `{m=}`."
      if tangent_hyperbolic.isSome:
        doAssert tangent_hyperbolic.get =~ tanhBook(s, t), &"tanh⟑ of Table 3.4; got `{m=}`."
      if tangent_hyperbolic_anti.isSome:
        doAssert tangent_hyperbolic_anti.get =~ complement(tanhBook(t, s)),
          &"tanh⟇ of Table 3.4; got `{m=}`."
      for exponent_authority in [max(exponent, 1), EXPONENT_LARGE]:
        let (expected, expected_anti) =
          (powerBook(s, t, exponent_authority), complement(powerBook(t, s, exponent_authority)))
        doAssert power(m, exponent_authority).isNear(expected, expected.size),
          &"Equation 3.25; got `{m=}`, `{exponent_authority=}`."
        doAssert powerAnti(m, exponent_authority).isNear(expected_anti, expected_anti.size),
          &"Equation 3.25 under ⟇; got `{m=}`, `{exponent_authority=}`."
    elif SQUARES_WEDGE_DOT.base == -1:
      inc result[6]
      doAssert root.get =~ sqrt(m.toComplex).toScalars, &"Principal complex root; got `{m=}`."
      doAssert exp(m) =~ exp(m.toComplex).toScalars, &"Complex exponential; got `{m=}`."
      doAssert sin(m) =~ sin(m.toComplex).toScalars, &"Complex sine; got `{m=}`."
      doAssert cos(m) =~ cos(m.toComplex).toScalars, &"Complex cosine; got `{m=}`."
      if inverse_m.isSome:
        doAssert inverse_m.get =~ inv(m.toComplex).toScalars, &"Complex inverse; got `{m=}`."
      if tangent.isSome:
        doAssert tangent.get =~ tan(m.toComplex).toScalars, &"Complex tangent; got `{m=}`."
      doAssert sinh(m) =~ sinh(m.toComplex).toScalars, &"Complex hyperbolic sine; got `{m=}`."
      doAssert cosh(m) =~ cosh(m.toComplex).toScalars, &"Complex hyperbolic cosine; got `{m=}`."
      if tangent_hyperbolic.isSome:
        doAssert tangent_hyperbolic.get =~ tanh(m.toComplex).toScalars,
          &"Complex hyperbolic tangent; got `{m=}`."
      for exponent_authority in [exponent, EXPONENT_LARGE]:
        let expected = pow(m.toComplex, float(exponent_authority)).toScalars
        doAssert power(m, exponent_authority).isNear(expected, expected.size),
          &"Complex power; got `{m=}`, `{exponent_authority=}`."
    else:
      doAssert exp(m) =~ m.idempotent(math.exp), &"Exponential on idempotents; got `{m=}`."
      doAssert sin(m) =~ m.idempotent(math.sin), &"Sine on idempotents; got `{m=}`."
      doAssert cos(m) =~ m.idempotent(math.cos), &"Cosine on idempotents; got `{m=}`."
      doAssert sinh(m) =~ m.idempotent(math.sinh), &"Hyperbolic sine on idempotents; got `{m=}`."
      doAssert cosh(m) =~ m.idempotent(math.cosh), &"Hyperbolic cosine on idempotents; `{m=}`."
      if tangent_hyperbolic.isSome:
        doAssert tangent_hyperbolic.get =~ m.idempotent(math.tanh),
          &"Hyperbolic tangent on idempotents; got `{m=}`."
      for exponent_authority in [exponent, EXPONENT_LARGE]:
        let expected = m.idempotentPower(exponent_authority)
        doAssert power(m, exponent_authority).isNear(expected, expected.size),
          &"Power on idempotents; got `{m=}`, `{exponent_authority=}`."
      if root.isSome:
        inc result[6]
        doAssert root.get =~ m.idempotent(math.sqrt), &"Root on idempotents; got `{m=}`."

    # Hold root of small part without cancellation: residual of 𝟙 within few rounding errors.
    if root.isSome and abs(t) > 0:
      let residual = abs(product(root.get, root.get)[Basis.scalarAnti] - t)
      doAssert residual <= 8 * epsilon(Coefficient) * max(abs(s), abs(t)),
        &"Root must not cancel small part; got `{residual=}` for `{m.toMultivector}`."
      inc result[7]
    if root_anti.isSome and abs(s) > 0:
      let residual_anti = abs(productAnti(root_anti.get, root_anti.get)[Basis.scalar] - s)
      doAssert residual_anti <= 8 * epsilon(Coefficient) * max(abs(s), abs(t)),
        &"Antiroot must not cancel small part; got `{residual_anti=}` for `{m.toMultivector}`."


proc holdNorms() =
  ## Hold norms of library against roots of pair: bulk and weight norms under rigid metric.
  ##   Under conformal metric, `holdRadius` holds radius norm, and this holds root of 𝐦∙𝐦 alone.
  doAssert sizeof(MultivectorScalars) == 2 * sizeof(Coefficient),
    &"Homogeneous scalar must hold two coefficients unpadded; got `{sizeof(MultivectorScalars)}`."
  doAssert (SQUARES_WEDGE_DOT.anti == 0) xor IS_CONFORMAL,
    "Pair must be dual under rigid metric alone."

  # Hold roots of basis elements against norms of library, where one part of root is zero.
  when IS_RIGID:
    for basis in Basis:
      let
        element = initElement(basis)
        bulk = sqrt(initMultivectorScalars((element ∙ element)[Basis.scalar], 0))
        weight = sqrtAnti(initMultivectorScalars(0, (element ∘ element)[Basis.scalarAnti]))
      doAssert bulk.isSome and bulk.get =~ |∙element,
        &"Root of 𝐞∙𝐞 under ⟑ must equal bulk norm of library; got `{bulk}`."
      doAssert weight.isSome and weight.get =~ |∘element,
        &"Root of 𝐞∘𝐞 under ⟇ must equal weight norm of library; got `{weight}`."

  # Hold norms on seeded multivectors.
  for _ in 1..SAMPLES:
    var m: Multivector
    for basis in Basis: m[basis] = rand(-1.0..1.0)
    let root_dot = sqrt(initMultivectorScalars((m ∙ m)[Basis.scalar], 0))
    if root_dot.isSome:
      doAssert product(root_dot.get, root_dot.get).toMultivector =~ (m ∙ m),
        &"⟑√(𝐦∙𝐦), squared under ⟑, must be 𝐦∙𝐦; got `{root_dot.get.toMultivector}`."
    when IS_RIGID:
      let
        (bulk, weight) = (normBulk(m), normWeight(m))
        root_weight = sqrtAnti(initMultivectorScalars(0, (m ∘ m)[Basis.scalarAnti]))
        unitized = norm(m) / weight
        divided = m / weight
      doAssert root_dot.isSome and root_dot.get =~ bulk,
        &"Root of 𝐦∙𝐦 under ⟑ must equal bulk norm of library; got `{root_dot}`."
      doAssert productAnti(weight, weight).toMultivector =~ (m ∘ m),
        &"‖𝐦‖∘ ⟇ ‖𝐦‖∘ must be 𝐦∘𝐦; got `{weight.toMultivector}`."
      doAssert root_weight.isSome and root_weight.get =~ weight,
        &"Root of 𝐦∘𝐦 under ⟇ must equal weight norm of library; got `{root_weight}`."
      doAssert unitized.isSome and unitized.get =~
          initMultivectorScalars((|∙m)[Basis.scalar] / (|∘m)[Basis.scalarAnti], 1),
        &"Homogeneous scalar must unitize to distance 𝟏 + 𝟙; got `{unitized}`."
      doAssert divided.isSome and divided.get =~ ^m, "Division by weight norm must equal `^`."


when IS_CONFORMAL:
  proc holdPointsRound() =
    ## Hold book's radius norm (4.45) of round point by Table 4.13: real or imaginary, any weight.
    ##   Imaginary one lands on 𝟏 where pair is complex, and has none where it is split-complex.
    ##   Division by weight norm gives radius itself, as doc of `normRadius` says.
    for sign in [1.0, -1.0]:
      for _ in 1..SAMPLES:
        let
          radius = 0.1 + rand(1.0)
          weight = rand(0.5..2.0) * (if rand(1.0) < 0.5: -1.0 else: 1.0)
          radius_weighted = abs(weight) * radius
        var (point, distance_squared) = (initElement(Basis.origin), 0.0)
        for basis in Basis.scalar.succ..Basis.origin.pred:
          point[basis] = rand(-1.0..1.0)
          distance_squared += point[basis]^2
        point[Basis.infinity] = (distance_squared + sign * radius^2) / 2
        point = point * weight
        let
          square = (point ∘ point)[Basis.scalarAnti]
          radius_norm = normRadius(point)
        doAssert abs(square - sign * radius_weighted^2) <= TOLERANCE_ABS * max(1.0, abs(square)),
          &"Square must be w²(2aʷaᵘ - |a|²), by Table 4.13; got `{square}` for `{radius=}`."
        if sign < 0 and SQUARES_WEDGE_DOT.anti == 1:
          doAssert radius_norm.isNone,
            &"Split-complex pair must have no root of negative square; got `{radius_norm}`."
          continue
        doAssert radius_norm.isSome, &"Radius norm must have value; got none for `{square=}`."
        let (root, divided) = (radius_norm.get, radius_norm.get / |∘point)
        if sign > 0:
          doAssert abs(root[Basis.scalarAnti] - radius_weighted) <= TOLERANCE_ABS and
              root[Basis.scalar] == 0,
            &"Real radius norm must land on 𝟙; got `{root.toMultivector}`."
          doAssert divided.isSome and divided.get =~ initMultivectorScalars(0, radius),
            &"Real radius norm over weight norm must be r𝟙; got `{divided}` for `{weight=}`."
        else:
          doAssert abs(root[Basis.scalar] - radius_weighted) <= TOLERANCE_ABS and
              root[Basis.scalarAnti] == 0,
            &"Imaginary radius norm must land on 𝟏, as i; got `{root.toMultivector}`."
          doAssert divided.isSome and divided.get =~ initMultivectorScalars(radius, 0),
            &"Imaginary radius norm over weight norm must be r𝟏; got `{divided}` for `{weight=}`."


  proc holdRadiusRound[B, W: static Bases](
    name: string, radius_squared: proc(u: Multivector): Coefficient
  ): tuple[name: string, real, imaginary: int] =
    ## Hold radius norm of one round object, with bases `B`, against closed form of book.
    ##   `radius_squared` gives ‖𝐮‖⊘² of Table 4.13 or 4.29; float root of ±‖𝐮‖⊘² is reference.
    ##   Round weight norm is size of bases `W`, by Table 4.12 or 4.28, and divides to radius.
    ##   Typed object reads table of its own bases, and equals whole one exactly.
    result.name = name
    for _ in 1..SAMPLES_TABLE:
      var (whole, typed) = (default(Multivector), default(MultivectorOf[B]))
      for basis in B:
        typed[basis] = rand(-1.0..1.0)
        whole[basis] = typed[basis]
      var weight = 0.0
      for basis in W: weight += whole[basis]^2
      weight = sqrt(weight)
      let
        square = radius_squared(whole)
        (radius, radius_typed) = (|⊘whole, |⊘typed)
        reference =
          if square >= 0: initMultivectorScalars(0, sqrt(square))
          else: initMultivectorScalars(sqrt(-square), 0)
      if square >= 0: inc result.real
      else: inc result.imaginary
      doAssert radius.isSome and radius.get =~ reference,
        &"Radius norm of {name} must equal root of book's form; got `{radius}` for `{square=}`."
      doAssert radius_typed.isSome and
          radius_typed.get[Basis.scalar] == radius.get[Basis.scalar] and
          radius_typed.get[Basis.scalarAnti] == radius.get[Basis.scalarAnti],
        &"Typed radius norm of {name} must equal whole one exactly; got `{radius_typed}`."
      doAssert |∘whole =~ initMultivectorScalars(0, weight),
        &"Round weight norm of {name} must equal book's; got `{|∘whole}` for `{weight=}`."
      let divided = radius.get / |∘whole
      doAssert divided.isSome and divided.get =~ scale(reference, 1 / weight),
        &"Radius norm of {name} over weight norm must be radius; got `{divided}`."


proc holdRadiusTables(): seq[tuple[name: string, real, imaginary: int]] =
  ## Hold radius norm of each round object against closed forms of book in its space.
  ##   Tables 4.11 to 4.13 give 3D space, at cga5d; Tables 4.27 to 4.29 give 2D space, at cga4d.
  ##   Book gives no table for other algebras, so law holds nothing there.
  when IS_CONFORMAL and DIMENSIONS == 5:
    result.add holdRadiusRound[{E1, E2, E3, E4, E5}, {E4}](
      "round point",
      proc(u: Multivector): Coefficient = 2 * u[E4] * u[E5] - u[E1]^2 - u[E2]^2 - u[E3]^2
    )
    result.add holdRadiusRound[
      {E41, E42, E43, E23, E31, E12, E15, E25, E35, E45}, {E41, E42, E43}
    ](
      "dipole",
      proc(u: Multivector): Coefficient =
        u[E45]^2 - u[E23]^2 - u[E31]^2 - u[E12]^2 -
            2 * (u[E15] * u[E41] + u[E25] * u[E42] + u[E35] * u[E43])
    )
    result.add holdRadiusRound[
      {E423, E431, E412, E321, E415, E425, E435, E235, E315, E125}, {E423, E431, E412}
    ](
      "circle",
      proc(u: Multivector): Coefficient =
        u[E415]^2 + u[E425]^2 + u[E435]^2 - u[E321]^2 +
            2 * (u[E423] * u[E235] + u[E431] * u[E315] + u[E412] * u[E125])
    )
    result.add holdRadiusRound[{E4235, E4315, E4125, E3215, E1234}, {E1234}](
      "sphere",
      proc(u: Multivector): Coefficient =
        u[E4235]^2 + u[E4315]^2 + u[E4125]^2 - 2 * u[E3215] * u[E1234]
    )
  elif IS_CONFORMAL and DIMENSIONS == 4:
    result.add holdRadiusRound[{E1, E2, E3, E4}, {E3}](
      "round point",
      proc(u: Multivector): Coefficient = 2 * u[E3] * u[E4] - u[E1]^2 - u[E2]^2
    )
    result.add holdRadiusRound[{E23, E31, E12, E41, E42, E43}, {E23, E31}](
      "dipole",
      proc(u: Multivector): Coefficient =
        u[E43]^2 - u[E12]^2 - 2 * (u[E23] * u[E42] - u[E31] * u[E41])
    )
    result.add holdRadiusRound[{E423, E431, E412, E321}, {E321}](
      "circle",
      proc(u: Multivector): Coefficient = u[E423]^2 + u[E431]^2 - 2 * u[E412] * u[E321]
    )


proc holdRadius(): tuple[real, negative, point_negative: int] =
  ## Hold library's radius norm against float root of ±𝐦∘𝐦, on seeded, edge and null-cone samples.
  ##   Float root of ±𝐦∘𝐦 is reference that reads no root of pair.
  ##   Value exists exactly where 𝐦∘𝐦 ≥ 0 or ε² = -1, so law fixes which one is none.
  ##   Point on null cone has radius zero, so 𝐦∘𝐦 rounds either side of zero.
  when IS_CONFORMAL:
    for _ in 1..SAMPLES:
      var m: Multivector
      for basis in Basis: m[basis] = rand(-1.0..1.0)
      let
        dot_anti = toMultivectorScalars(m ∘ m)
        square = dot_anti[Basis.scalarAnti]
        radius = |⊘m
      if square >= 0: inc result.real
      else: inc result.negative
      doAssert radius.isSome == (SQUARES_WEDGE_DOT.anti == -1 or square >= 0),
        &"Radius norm must exist exactly where pair has root; got `{radius}` for `{square=}`."
      if radius.isNone: continue
      let reference =
        if square >= 0: initMultivectorScalars(0, sqrt(square))
        else: initMultivectorScalars(sqrt(-square), 0)
      doAssert productAnti(radius.get, radius.get) =~ dot_anti,
        &"‖𝐦‖⊘ ⟇ ‖𝐦‖⊘ must be 𝐦∘𝐦; got `{radius.get.toMultivector}`."
      doAssert radius.get =~ reference,
        &"Radius norm must equal float root of ±𝐦∘𝐦 on its part; got `{radius.get.toMultivector}`."

    # Hold radius norm at zero, at infinite squares of each sign and at NaN, by policy of each.
    var (point_infinite, point_infinite_negative, multivector_nan) =
        (initElement(Basis.origin), initElement(Basis.origin), default(Multivector))
    point_infinite[Basis.infinity] = Inf
    point_infinite_negative[Basis.infinity] = -Inf
    multivector_nan[Basis.origin] = NaN
    let
      zero = |⊘default(Multivector)
      infinite = |⊘point_infinite
      infinite_negative = |⊘point_infinite_negative
      nan = |⊘multivector_nan
    doAssert zero.isSome and zero.get[Basis.scalar] == 0 and zero.get[Basis.scalarAnti] == 0,
      &"Radius norm of zero must be 0; got `{zero}`."
    doAssert infinite.isSome and infinite.get[Basis.scalarAnti] == Inf,
      &"Radius norm of infinite square must be ∞𝟙; got `{infinite}`."
    doAssert infinite_negative.isSome == (SQUARES_WEDGE_DOT.anti == -1),
      &"Root of -∞ must exist where pair is complex alone; got `{infinite_negative}`."
    if infinite_negative.isSome:
      doAssert infinite_negative.get[Basis.scalar] == Inf,
        &"Radius norm of square -∞ must be ∞𝟏; got `{infinite_negative}`."
    doAssert nan.isSome and nan.get[Basis.scalar].isNaN and nan.get[Basis.scalarAnti].isNaN,
      &"Radius norm of NaN must carry NaN, as float root does; got `{nan}`."

    # Hold radius norm of null points, whose 𝐦∘𝐦 rounds either side of zero.
    for _ in 1..SAMPLES:
      let weight = rand(0.5..2.0)  # Weight other than 1, so rounding of 𝐦∘𝐦 shows.
      var (point, distance_squared) = (initElement(Basis.origin, weight), 0.0)
      for basis in Basis.scalar.succ..Basis.origin.pred:
        point[basis] = weight * rand(-1.0..1.0)
        distance_squared += point[basis]^2
      point[Basis.infinity] = distance_squared / (2 * weight)
      let
        square = (point ∘ point)[Basis.scalarAnti]
        radius = |⊘point
      if square < 0: inc result.point_negative
      doAssert radius.isSome == (SQUARES_WEDGE_DOT.anti == -1 or square >= 0),
        &"Radius norm of null point must exist exactly where pair has root; got `{radius}`."


when IS_CONFORMAL:
  proc holdFormsRadius() =
    ## Hold typed and whole `|⊘` and alias `normRadius` to one root, on fixed count of samples.
    ##   Seeded vectors, then round points whose 𝐦∘𝐦 takes each sign in half of samples.
    ##   Typed vector reads table of its own bases, and widened one table of all.
    ##   Exact, as typed and whole forms sum same terms in same order; P04's `checkSame` holds it.
    func holdForms(vector: MultivectorOf[VECTORS]) =
      ## Hold each form of radius norm to whole one on vector, exactly, or none together.
      let
        whole = vector.toMultivector
        (typed, full) = (|⊘vector, |⊘whole)
        (alias_typed, alias_full) = (normRadius(vector), normRadius(whole))
      doAssert typed.isSome == full.isSome and alias_typed.isSome == full.isSome and
          alias_full.isSome == full.isSome,
        &"Each form of radius norm must have value where whole one has; got `{typed}`."
      if full.isNone: return
      for basis in [Basis.scalar, Basis.scalarAnti]:
        let value = full.get[basis]
        doAssert typed.get[basis] == value and alias_typed.get[basis] == value and
            alias_full.get[basis] == value,
          &"Each form of radius norm must equal whole one exactly; got `{typed.get[basis]}` for " &
          &"`{basis}`."

    # Hold forms on seeded vectors, mostly of imaginary radius, which is none where split-complex.
    for _ in 1..SAMPLES:
      var vector: MultivectorOf[VECTORS]
      for basis in VECTORS: vector[basis] = rand(-1.0..1.0)
      holdForms(vector)

    # Hold forms on round points of real and imaginary radius, by Table 4.13.
    for i in 1..SAMPLES:
      let
        sign = if i mod 2 == 0: 1.0 else: -1.0
        radius = 0.1 + rand(1.0)
      var
        point: MultivectorOf[VECTORS]
        distance_squared = 0.0
      point[Basis.origin] = 1
      for basis in Basis.scalar.succ..Basis.origin.pred:
        point[basis] = rand(-1.0..1.0)
        distance_squared += point[basis]^2
      point[Basis.infinity] = (distance_squared + sign * radius^2) / 2
      holdForms(point)


proc holdSuiteSample() =
  ## Hold roots of vector 441 of suite's pool at cga4d, whose antiroot printed `[nan, nan]`.
  when IS_CONFORMAL and DIMENSIONS == 4:
    var 𝐦: Multivector
    for k, coefficient in SUITE_441: 𝐦[Basis(k+1)] = coefficient
    let
      dot_anti = toMultivectorScalars(𝐦 ∘ 𝐦)
      radius = |⊘𝐦
    doAssert sqrt(dot_anti[Basis.scalarAnti]).isNaN, "Float root that pin takes prints NaN."
    doAssert radius.isSome, "Complex pair must have root."
    doAssert radius.get =~ initMultivectorScalars(0.6657714603000752, 0),
      &"Radius norm must be imaginary 0.665771𝟏; got `{radius.get.toMultivector}`."
    doAssert productAnti(radius.get, radius.get) =~ dot_anti, "‖𝐦‖⊘ ⟇ ‖𝐦‖⊘ must be 𝐦∘𝐦."


proc holdDivision() =
  ## Hold (𝐦 / 𝐧) ⟇ 𝐧 = 𝐦 for whole multivector and pair with both parts.
  for _ in 1..SAMPLES:
    var m: Multivector
    for basis in Basis: m[basis] = rand(-1.0..1.0)
    let
      n = initMultivectorScalars(rand(0.5..1.0), rand(1.5..2.0))
      quotient = m / n
    doAssert quotient.isSome and (quotient.get ⟇ n.toMultivector) =~ m,
      "(𝐦 / 𝐧) ⟇ 𝐧 must be 𝐦, for whole multivector."


proc holdDivisionTyped[B: static Bases](m: Multivector, n: MultivectorScalars): bool =
  ## Hold division of type `B` to that of whole multivector, and tell whether it has value.
  ##   Whole multivector here holds coefficients of `B` alone, so both divide one value.
  var typed: MultivectorOf[B]
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for basis in B: typed[basis] = m[basis]
  let (quotient, reference) = (typed / n, typed.toMultivector / n)
  doAssert quotient.isSome == reference.isSome,
    &"Typed and whole division must have value together; got `{quotient.isSome}` for `{B}`."
  doAssert quotient is Option[typeof(typed ⟇ n)],
    &"Typed division must return type of ⟇; got other type for `{B}`."
  if quotient.isNone: return
  let widened = quotient.get.toMultivector
  for basis in Basis:
    doAssert widened[basis] == reference.get[basis],
      &"Typed division must equal whole one; got `{widened[basis]}` at `{basis}` for `{B}`."
  true


proc holdDivisionTypes(): tuple[with_value, with_none: int] =
  ## Hold division of vector, even, odd, dual, irregular, empty and whole type, and count verdicts.
  ##   One pair in eight is zero, and has no inverse; two more in eight lack one part each.
  const
    bases_even = block:
      var bases: Bases
      for basis in Basis:
        if int(basis.grade) mod 2 == 0: bases.incl basis
      bases
    bases_whole = {Basis.scalar..Basis.scalarAnti}
    bases_none: Bases = {}
  for i in 1..SAMPLES:
    var m: Multivector
    for basis in Basis: m[basis] = rand(-1.0..1.0)
    let n = initMultivectorScalars(
      s = (if i mod 8 in [0, 1]: 0.0 else: rand(-2.0..2.0)),
      t = (if i mod 8 in [0, 2]: 0.0 else: rand(-2.0..2.0)),
    )
    for has_value in [
      holdDivisionTyped[VECTORS](m, n),
      holdDivisionTyped[bases_even](m, n),
      holdDivisionTyped[bases_whole - bases_even](m, n),
      holdDivisionTyped[{Basis.scalar, Basis.scalarAnti}](m, n),
      holdDivisionTyped[VECTORS + {Basis.scalar}](m, n),
      holdDivisionTyped[bases_none](m, n),
      holdDivisionTyped[bases_whole](m, n),
    ]:
      if has_value: inc result.with_value
      else: inc result.with_none


proc holdTangentHyperbolicRange(): int =
  ## Hold hyperbolic tangent past range of ratio of 3.34, each part against reference, each product.
  ##   Dual or complex: |s| from 356 to largest float, where cosh² s passes float range.
  ##   Split: one part from 356 to largest float, or both from 12, where modulus of cosh⟑𝐦 cancels.
  ##   Count samples where ratio has no finite value, so guard that filters nearly all fails.
  let largest = maximumPositiveValue(Coefficient)

  # Construct magnitudes past range of ratio: edges first, then seeded, uniform in logarithm.
  var magnitudes = @[MAGNITUDE_OVERFLOW, 360.0, 710.0, 711.0, 1e10, 1e100, largest]
  for _ in 1..SAMPLES: magnitudes.add exp(rand(ln(MAGNITUDE_OVERFLOW)..ln(largest / 2)))

  # Hold each pair, and its parts swapped under antiproduct, where ratio has no finite value.
  for i, magnitude in magnitudes:
    let
      sign = if i mod 2 == 0: 1.0 else: -1.0
      small = rand(-4.0..4.0)
      (s, t) =
        when SQUARES_WEDGE_DOT.base == 1:
          let band = rand(MAGNITUDE_CANCELLATION..MAGNITUDE_OVERFLOW)
          case i mod 3
          of 0: (small, sign * magnitude)
          of 1: (sign * magnitude, small)
          else: (sign * band, -sign * rand(MAGNITUDE_CANCELLATION..MAGNITUDE_OVERFLOW))
        else: (sign * magnitude, small)
      (m, m_anti) = (initMultivectorScalars(s, t), initMultivectorScalars(t, s))
      (ratio, ratio_anti) = (tanhRatio(m), tanhRatioAnti(m_anti))
    if (ratio.isSome and ratio.get.isFinite) or (ratio_anti.isSome and ratio_anti.get.isFinite):
      continue
    inc result
    let (tangent, tangent_anti) = (tanh(m), tanhAnti(m_anti))
    doAssert tangent.isSome and tangent.get.isNearParts(tanhLogarithmic(s, t)),
      &"tanh⟑𝐦 must equal reference past ratio; got `{tangent}` for `{m=}`."
    doAssert tangent_anti.isSome and
        tangent_anti.get.isNearParts(complement(tanhLogarithmic(s, t))),
      &"tanh⟇𝐦 must equal reference past ratio; got `{tangent_anti}` for `{m_anti=}`."


proc holdTangentHyperbolicPoles(): int =
  ## Hold hyperbolic tangent near poles s = 0, t = π/2 + kπ where complex, against ratio of 3.34.
  ##   Float nearest each pole first, then pairs within `RADIUS_POLE_MAX` of it, each product.
  ##   Ratio has value there, as modulus of cosh⟑𝐦 sums squares; count samples where it has one.
  ##   Each part also within own tolerance of reference in log domain.
  ##   Stops form over cosh 2s + cos 2t, which cancels there, and 1 − e^(−2|s|), which rounds s.
  when SQUARES_WEDGE_DOT.base == -1:
    proc distance(): Coefficient =
      ## Draw signed distance from pole along one part, uniform in logarithm of its size.
      let size = 10.0.pow(rand(log10(RADIUS_POLE_MIN)..log10(RADIUS_POLE_MAX)))
      if rand(1.0) < 0.5: -size else: size

    for i in 0 ..< POLES + SAMPLES:
      let
        pole = (float(i mod POLES - POLES div 2) + 0.5) * PI
        (s, t) = if i < POLES: (0.0, pole) else: (distance(), pole + distance())
        (m, m_anti) = (initMultivectorScalars(s, t), initMultivectorScalars(t, s))
        (ratio, ratio_anti) = (tanhRatio(m), tanhRatioAnti(m_anti))
      if ratio.isNone or ratio_anti.isNone: continue
      inc result
      let
        (tangent, tangent_anti) = (tanh(m), tanhAnti(m_anti))
        scale = sinh(m).size * inverse(cosh(m)).get.size
        scale_anti = sinhAnti(m_anti).size * inverseAnti(coshAnti(m_anti)).get.size
      doAssert tangent.isSome and tangent.get.isNear(ratio.get, scale),
        &"tanh⟑𝐦 near pole must equal ratio; got `{tangent}` for `{m=}`."
      doAssert tangent_anti.isSome and tangent_anti.get.isNear(ratio_anti.get, scale_anti),
        &"tanh⟇𝐦 near pole must equal ratio; got `{tangent_anti}` for `{m_anti=}`."
      doAssert tangent.get.isNearParts(tanhLogarithmic(s, t)) and
          tangent_anti.get.isNearParts(complement(tanhLogarithmic(s, t))),
        &"Each part of tanh near pole must keep own precision; got `{tangent}` for `{m=}`."


proc holdTangentHyperbolicParts(): int =
  ## Hold each part of hyperbolic tangent to own tolerance where parts lie decades apart.
  ##   Dual or complex: s uniform to 711, past float range of cosh, |t| from 10⁻¹² to half largest.
  ##     There sech² s scales part on 𝟙 decades below part on 𝟏, and 1 − tanh² s cancels it.
  ##   Split: one part up to 10¹⁶ times smaller than other, which runs from 10⁻¹² to 711.
  ##     There tanh(s + t) ± tanh(s − t) on idempotents cancels smaller part.
  ##     Also both parts from 373.3, within 8 of each other, where sech² of each underflows.
  ##   Edges first, then seeded; each against reference in log domain, with parts swapped under ⟇.
  ##   Count samples whose reference parts are both normal floats, so guard that filters fails.
  proc magnitude(low, high: Coefficient): Coefficient =
    ## Draw magnitude uniform in logarithm, between low and high.
    exp(rand(ln(low)..ln(high)))

  proc sign(): Coefficient =
    ## Draw sign, each with even odds.
    if rand(1.0) < 0.5: -1.0 else: 1.0

  # Construct edges: points where 1 − tanh² s or idempotents cancel, then extremes of float range.
  #   Then pairs across 2³³ and 2⁵², where |x| − ln 2 rounds ln 2 apart on each side of power.
  let largest = maximumPositiveValue(Coefficient)
  var pairs = @[
    (20.0, 1e20), (19.0, 1e9), (12.0, 1e20), (5.0, 1e-6), (1e-6, 5.0), (3.0, 1e-10),
    (10.0, 1e-3), (0.5, 1e-8), (12.0, 12.0), (400.0, 1e300), (700.0, largest),
    (largest, largest), (largest, -largest), (1e300, 1e300),
    (8589934591.5, 8589934592.5), (4503599627370494.0, 4503599627370498.0),
  ]

  # Construct seeded pairs, signs and scales as doc gives, below half of largest float.
  for i in 0 ..< SAMPLES:
    let
      (sign_s, sign_t) = (sign(), sign())
      (s, t) =
        when SQUARES_WEDGE_DOT.base == 1:
          let larger = magnitude(MAGNITUDE_PART_MIN, MAGNITUDE_COSH)
          case i mod 3
          of 0: (larger, larger * 10.0.pow(-rand(DECADES_APART)))
          of 1: (larger * 10.0.pow(-rand(DECADES_APART)), larger)
          else:
            let both = magnitude(MAGNITUDE_UNDERFLOW, largest / 2)
            (both, both + rand(-8.0..8.0))
        else: (rand(MAGNITUDE_COSH), magnitude(MAGNITUDE_PART_MIN, largest / 2))
    pairs.add (sign_s * s, sign_t * t)

  # Hold each pair, and its parts swapped under antiproduct.
  for (s, t) in pairs:
    let
      (m, m_anti) = (initMultivectorScalars(s, t), initMultivectorScalars(t, s))
      (tangent, tangent_anti) = (tanh(m), tanhAnti(m_anti))
      reference = tanhLogarithmic(s, t)
    doAssert tangent.isSome and tangent.get.isNearParts(reference),
      &"Each part of tanh⟑𝐦 must keep own precision; got `{tangent}` for `{m=}`."
    doAssert tangent_anti.isSome and tangent_anti.get.isNearParts(complement(reference)),
      &"Each part of tanh⟇𝐦 must keep own precision; got `{tangent_anti}` for `{m_anti=}`."
    if min(abs(reference[Basis.scalar]), abs(reference[Basis.scalarAnti])) >=
        minimumPositiveValue(Coefficient):
      inc result


proc main(): int =
  ## Hold laws on structured and seeded samples; print counts where they hold, and exit zero.
  randomize(SEED)
  holdTables()
  var pairs: seq[MultivectorScalars]
  for (s, t) in [
    (0.0, 0.0), (1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0), (1.0, 1.0), (1.0, -1.0),
    (-1.0, 1.0), (2.0, 1.0), (1.0, 2.0), (1.0, 1e-10), (-1.0, 1e-10), (1e-10, 1.0),
    (-0.44325163735009460, 0.0), (0.0, -0.44325163735009460), (PI / 2, 0.0), (PI / 4, PI / 4),
    (1.0, 1.0 + 1e-12),
  ]:
    pairs.add initMultivectorScalars(s, t)
  for _ in 1..SAMPLES: pairs.add initMultivectorScalars(rand(-1.0..1.0), rand(-1.0..1.0))
  let passed = holdFunctions(pairs)
  for count in passed:
    doAssert count >= SAMPLES_FLOOR, &"Guard must pass floor of samples; got `{passed}`."

  # Hold tangent without value: null cosine where split, cosine past float range where complex.
  when SQUARES_WEDGE_DOT.base == 1:
    doAssert tan(initMultivectorScalars(PI / 4, PI / 4)).isNone, "Null cosine must give none."
  elif SQUARES_WEDGE_DOT.base == -1:
    doAssert tan(initMultivectorScalars(1, 360)).isNone, "Cosine past float range must give none."

  # Hold hyperbolic tangent where ratio of 3.34 has none, each part against reference.
  #   Dual or complex: 360𝟏 + 𝟙, where cosh² s passes float range.
  #   Split: 12𝟏 + 12𝟙, where modulus of cosh⟑𝐦 cancels, and value is 0.5𝟏 + 0.5𝟙.
  let
    outside =
      when SQUARES_WEDGE_DOT.base == 1:
        initMultivectorScalars(MAGNITUDE_CANCELLATION, MAGNITUDE_CANCELLATION)
      else: initMultivectorScalars(360, 1)
    tangent_outside = tanh(outside)
    reference_outside = tanhLogarithmic(outside[Basis.scalar], outside[Basis.scalarAnti])
  doAssert tanhRatio(outside).isNone, &"Ratio must have no value here; got `{outside=}`."
  doAssert tangent_outside.isSome and tangent_outside.get.isNearParts(reference_outside),
    &"Hyperbolic tangent must equal reference where ratio has none; got `{tangent_outside}`."
  when SQUARES_WEDGE_DOT.base == 1:
    doAssert tangent_outside.get =~ initMultivectorScalars(0.5, 0.5),
      &"Hyperbolic tangent of 12𝟏 + 12𝟙 must be 0.5𝟏 + 0.5𝟙; got `{tangent_outside}`."

  # Hold hyperbolic tangent at complex pole, where cos t is float residue of zero, not zero.
  when SQUARES_WEDGE_DOT.base == -1:
    let
      pole = initMultivectorScalars(0, PI / 2)
      tangent_pole = tanh(pole)
    doAssert tangent_pole.isSome and tangent_pole.get =~ tanh(pole.toComplex).toScalars,
      &"Hyperbolic tangent at i π/2 must be complex one, about 1.6e16𝟙; got `{tangent_pole}`."

  # Hold radius norm, its forms, norms of library, division and tanh past ratio, then report counts.
  let radius = holdRadius()
  when IS_CONFORMAL:
    doAssert radius.real >= SAMPLES_FLOOR and radius.negative >= SAMPLES_FLOOR,
      &"Guard by sign must pass floor of samples on each side; got `{radius}`."
    holdFormsRadius()
  let tables = holdRadiusTables()
  for (name, real, imaginary) in tables:
    doAssert real >= SAMPLES_FLOOR and imaginary >= SAMPLES_FLOOR,
      &"Each sign of {name} must pass floor of samples; got `{real}` and `{imaginary}`."
  holdSuiteSample()
  holdNorms()
  when IS_CONFORMAL: holdPointsRound()
  holdDivision()
  let
    (passed_range, passed_poles) = (holdTangentHyperbolicRange(), holdTangentHyperbolicPoles())
    passed_parts = holdTangentHyperbolicParts()
  doAssert passed_range >= SAMPLES_FLOOR,
    &"Ratio must lack finite value on floor of samples past its range; got `{passed_range}`."
  doAssert passed_parts >= SAMPLES_FLOOR,
    &"Both parts must be normal on floor of samples decades apart; got `{passed_parts}`."
  when SQUARES_WEDGE_DOT.base == -1:
    doAssert passed_poles >= SAMPLES_FLOOR,
      &"Ratio must have value on floor of samples near poles; got `{passed_poles}`."
  let divided = holdDivisionTypes()
  doAssert min(divided.with_value, divided.with_none) >= SAMPLES_FLOOR,
    &"Division of types must pass floor on each side; got `{divided}`."
  let
    kind = if IS_CONFORMAL: "conformal" else: "rigid"
    square = SQUARES_WEDGE_DOT.base
  echo &"homogeneous-scalar: laws hold at {DIMENSIONS}D {kind}, ε² = {square}, " &
      &"{pairs.len} pairs; passed inverse {passed[0]}, root {passed[1]}, inverse root " &
      &"{passed[2]}, series " &
      &"{passed[3]}, tangent {passed[4]}, quotient {passed[5]}, authority {passed[6]}, small " &
      &"part {passed[7]}, hyperbolic tangent {passed[8]}"
  echo &"  hyperbolic tangent against ratio: {passed[9]} under ⟑, {passed[10]} under ⟇, " &
      &"{passed_poles} near complex poles; against reference past ratio: {passed_range}, " &
      &"with parts decades apart: {passed_parts}"
  echo &"  division of seven types: {divided.with_value} with value, {divided.with_none} with none"
  when IS_CONFORMAL:
    let kind_negative = if SQUARES_WEDGE_DOT.anti == -1: "imaginary" else: "none"
    echo &"  radius of {SAMPLES} multivectors: 𝐦∘𝐦 ≥ 0 {radius.real}, negative " &
        &"{radius.negative}, where float root of pin is NaN and `|⊘` is {kind_negative}; of " &
        &"{SAMPLES} null points: negative {radius.point_negative}"
    echo &"  forms of `|⊘` of {2 * SAMPLES} vectors and round points: typed and whole alike"
  if tables.len > 0:
    var line = &"  book's radius norm, {SAMPLES_TABLE} of each object, typed and whole:"
    for (name, real, imaginary) in tables: line &= &" {name} real {real}, imaginary {imaginary};"
    echo line[0..^2]
  0


when isMainModule:
  quit main()
