## Hold comparison of any two types to rule of P07 on both widened (`typed-comparison`).
##   Evaluation compiles this against changed library at rga3d, rga4d, cga4d and cga5d.
##     It compiles at default width and at 32 bits.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Laws, over each ordered pair of types in `BASES_TYPES`:
##     - `m =~ n` equals rule of P07 on both widened to whole multivector;
##     - `m =~ n` equals `n =~ m`;
##     - `m =~ s` and `s =~ m` equal rule of P07 on widened m and scalar s;
##     - finite m equals itself;
##     - each mode but drawn apart gives its verdict: equal under bound, unequal past it;
##     - `==` of two multivectors fails at build time, and `=~` builds.
##   Law of spelling: type of set spelled as range compares with named type of that set.
##   Law of edge: difference on bound of its part counts as equal, and twice that does not.
##   Reference `isNearPartScale` copies rule of P07 over whole multivector, so it reads each value
##     whole (IX.2). It walks every basis of each part, and no set of type.
##   Samples: each pair draws `SAMPLES` pairs of whole multivectors, then keeps bases of each type.
##     Each draw is basis element, one grade or mixed, and each part takes scale of its own.
##     Mode sets how right draw differs from left one:
##       - copied, or shifted under or over bound of its part;
##       - stray under or over bound, in basis of one type alone;
##       - coefficient not finite, or drawn apart over each type.
##     Mode that cannot apply to pair, as stray where both types hold same set, counts as copied.
##     Corpus does not cover yet subnormal coefficients, coefficients near overflow, or -0.
##   `constructBasesParity` and `restrict` mirror those of `laws.nim` in P19 and P20; fix to one
##     reaches each.
##   Figures it prints are evidence, and floors gate them:
##     - each verdict, past `VERDICTS_FLOOR`;
##     - each mode, past `MODES_FLOOR`, counted where it applies;
##     - comparisons of finite multivector with itself, past `SELVES_FLOOR`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, strformat]

import pga


type  # Define how right draw of pair differs from left one.
  Mode = enum
    Copied, Under, Over, StrayUnder, StrayOver, NotNumber, Infinite, Apart

const  # Fix seed, scales and samples of laws, and floor of each count.
  SEED = 0  ## Fix seed of sample generator, so every run reads same pairs.
  SCALES = [1.0, 1e3, 1e6]  ## Scale Gaussian coefficients of each part.
  SAMPLES = 48  ## Count pairs that each pair of types draws.
  VERDICTS_FLOOR = 1000
    ## Bound count of each verdict from below, so corpus cannot hold one verdict alone.
    ##   Smallest corpus, rga3d, reads 2647 equal at each width.
  MODES_FLOOR = 200
    ## Bound count of each mode that applies from below, so no mode falls back for nearly all.
    ##   Smallest count, cga4d, reads 362 of mode under bound at each width.
  SELVES_FLOOR = 2000
    ## Bound count of finite multivectors compared with themselves from below.
    ##   Smallest corpus, rga3d, reads 4895 at each width.
  BASES_WHOLE = {Basis.scalar..Basis.scalarAnti}  ## Name bases of whole multivector.
  BASES_NONE: Bases = {}  ## Name bases of type of no bases.


func constructLutBasesByGrade(): array[Grade.low..Grade.high, Bases] {.compileTime.} =
  ## Construct bases of each grade, so laws compare type of each grade.
  for b in Basis: result[b.grade].incl b


func constructBasesParity(as_odd: bool): Bases {.compileTime.} =
  ## Construct bases of odd grade, or of even grade.
  for b in Basis:
    if (int(b.grade) mod 2 == 1) == as_odd: result.incl b


func constructLutPartByBasis(): array[Basis, int] {.compileTime.} =
  ## Construct index of part that holds each basis, as `CAYLEYS_PARTS` splits them.
  var (counts, i) = (default(array[Basis, int]), 0)
  for forms in CAYLEYS_PARTS.fields:
    for part in forms.fields:
      for b in Basis:
        if part[b].len != 0:
          result[b] = i
          inc counts[b]
      inc i
  for b in Basis:
    doAssert counts[b] == 1, &"Each basis lies in one part; got `{counts[b]}` for `{b}`."


func constructCountParts(): int {.compileTime.} =
  ## Construct count of parts, as `CAYLEYS_PARTS` splits them.
  for forms in CAYLEYS_PARTS.fields:
    for part in forms.fields: inc result


func constructBasesTypes(): seq[Bases] {.compileTime.} =
  ## Construct set of each type that laws compare: named types, empty type and two irregular sets.
  let lut = constructLutBasesByGrade()
  for g in Grade.low..Grade.high: result.add lut[g]
  let odd = constructBasesParity(as_odd = true)
  result.add @[constructBasesParity(as_odd = false), odd, {Basis.scalar, Basis.scalarAnti}]
  result.add @[BASES_WHOLE, BASES_NONE, lut[Grade(1)] + {Basis.scalar}]
  for b in odd: return result & (odd - {b})


const  # Derive grade sets, parts and types, so each law reads them as data.
  LUT_BASES_BY_GRADE = constructLutBasesByGrade()
  LUT_PART_BY_BASIS = constructLutPartByBasis()
  COUNT_PARTS = constructCountParts()
  BASES_TYPES = constructBasesTypes()  ## Name set of each type that laws compare.
  BASES_POINT = LUT_BASES_BY_GRADE[Grade(1)]
  BASES_POINT_RANGE = {Basis(1)..Basis(DIMENSIONS)}
    ## Spell bases of grade one as range, so type over it is other type than `Multivector1`.


var  # Count verdicts, modes and selves; mutable, as each comparison adds and `main` checks them.
  COUNTS_VERDICT: array[bool, int]
  COUNTS_MODE: array[Mode, int]
  COUNT_SELVES: int



#[ Reference ]#

func isNearPartScale(m, n: Multivector): bool =
  ## Compare as `=~` of P07 does on two whole multivectors: each difference within bound of part.
  ##   Walk every basis of each part, so comparison reads each value whole.
  for forms in CAYLEYS_PARTS.fields:
    for part in forms.fields:
      # Find scale of part in either, and at least one; NaN never raises it, as in P07.
      var scale_m, scale_n: Coefficient = 1
      for b in Basis:
        if part[b].len != 0:
          if abs(m[b]) > scale_m: scale_m = abs(m[b])
          if abs(n[b]) > scale_n: scale_n = abs(n[b])
      let bound = TOLERANCE_ABS * max(scale_m, scale_n)
      if bound == Inf: return false

      # Weigh each difference of part against bound; NaN fails.
      for b in Basis:
        if part[b].len != 0 and not (abs(m[b] - n[b]) <= bound): return false
  true



#[ Samplers ]#

func restrict[B: static Bases](w: Multivector): MultivectorOf[B] =
  ## Copy coefficients of whole multivector that type holds, so typed value reads them alone.
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for b in B: result[b] = w[b]


func scalarWhole(s: Coefficient): Multivector =
  ## Get whole multivector of scalar alone, so reference compares with scalar.
  result[Basis.scalar] = s


func scalesPart(w: Multivector): array[COUNT_PARTS, float] =
  ## Get largest absolute coefficient of each part of draw, and at least one.
  for i in 0..<COUNT_PARTS: result[i] = 1.0
  for b in Basis:
    result[LUT_PART_BY_BASIS[b]] = max(result[LUT_PART_BY_BASIS[b]], abs(float(w[b])))


proc pickBasis(bases: Bases): Basis =
  ## Pick basis of set at random, so stray and coefficient not finite land in set.
  var (i, k) = (0, rand(bases.card - 1))
  for b in bases:
    if i == k: return b
    inc i


proc sampleDraw(bases: Bases): Multivector =
  ## Draw multivector over set: basis element, one grade or mixed, each part at scale of its own.
  if bases.card == 0: return

  # Choose structure: basis elements first, then mostly one grade, mixed rarer.
  let structure = rand(3)
  var kept: Bases
  case structure
  of 0: kept = {pickBasis(bases)}
  of 1, 2: kept = bases * LUT_BASES_BY_GRADE[pickBasis(bases).grade]
  else: kept = bases

  # Scale each part on its own, as bulk and weight of far object differ.
  var scales: array[COUNT_PARTS, float]
  for i in 0..<COUNT_PARTS: scales[i] = sample(SCALES)
  for b in kept:
    result[b] = Coefficient(gauss(0.0, 1.0) * scales[LUT_PART_BY_BASIS[b]])


proc samplePair(a, b: Bases): (Multivector, Multivector, Mode) =
  ## Draw left and right multivectors of pair of types, right one differing by mode.
  let (shared, either) = (a * b, a + b)
  var mode = Mode(rand(Mode.high.ord))

  # Draw over shared bases, so both types hold draw, except where mode draws apart.
  var
    left = sampleDraw(if mode == Apart: a else: shared)
    right = if mode == Apart: sampleDraw(b) else: left
  let scales = left.scalesPart

  # Shift or stray right draw by fraction of bound of its part, under or over it.
  case mode
  of Under:
    for c in shared:
      let bound = TOLERANCE_ABS * scales[LUT_PART_BY_BASIS[c]]
      right[c] += Coefficient(rand(-0.25..0.25) * bound)
    if shared.card == 0: mode = Copied
  of Over:
    if shared.card > 0:
      let c = pickBasis(shared)
      right[c] += Coefficient(4 * TOLERANCE_ABS * scales[LUT_PART_BY_BASIS[c]])
    else: mode = Copied
  of StrayUnder, StrayOver:
    let alone = either - shared
    if alone.card > 0:
      let
        c = pickBasis(alone)
        stray = Coefficient(
          (if mode == StrayUnder: 0.25 else: 4.0) * TOLERANCE_ABS * scales[LUT_PART_BY_BASIS[c]])
      if c in a: left[c] = stray else: right[c] = stray
    else: mode = Copied
  of NotNumber, Infinite:
    if either.card > 0:
      let
        c = pickBasis(either)
        value = if mode == NotNumber: Coefficient(NaN) else: Coefficient(Inf)
      if c in a: left[c] = value else: right[c] = value
    else: mode = Copied
  of Copied, Apart: discard
  (left, right, mode)



#[ Laws ]#

proc holdPair[A, B: static Bases]() =
  ## Hold each law of comparison over pairs that two types draw, and count verdicts.
  var (m_zero, n_zero) = (default(MultivectorOf[A]), default(MultivectorOf[B]))
  doAssert not compiles(m_zero == n_zero),
    &"Exact equality of two types fails at build time; got build for `{A}` and `{B}`."
  doAssert compiles(m_zero =~ n_zero),
    &"Comparison of two types builds; got no build for `{A}` and `{B}`."

  for i in 0..<SAMPLES:
    let
      (left, right, mode) = samplePair(Bases(A), Bases(B))
      (m, n) = (restrict[A](left), restrict[B](right))
      (m_whole, n_whole) = (m.toMultivector, n.toMultivector)

    # Hold comparison of two types to reference on both widened, in either order.
    let is_near = m =~ n
    doAssert is_near == isNearPartScale(m_whole, n_whole),
      &"Comparison equals rule of P07 on both widened; got `{is_near}` in mode `{mode}`, " &
        &"for `{m_whole}` and `{n_whole}`."
    doAssert (n =~ m) == is_near,
      &"Comparison is symmetric; got `{n =~ m}` against `{is_near}` in mode `{mode}`."
    inc COUNTS_VERDICT[is_near]
    inc COUNTS_MODE[mode]

    # Hold verdict that mode fixes: equal under bound, unequal past it or not finite.
    case mode
    of Copied, Under, StrayUnder:
      doAssert is_near, &"Mode under bound reads equal; got unequal in mode `{mode}`."
    of Over, StrayOver, NotNumber, Infinite:
      doAssert not is_near, &"Mode past bound reads unequal; got equal in mode `{mode}`."
    of Apart: discard

    # Hold comparison with scalar to reference on widened multivector and scalar alone.
    let
      s = right[Basis.scalar]
      is_near_scalar = m =~ s
    doAssert is_near_scalar == isNearPartScale(m_whole, scalarWhole(s)),
      &"Comparison with scalar equals rule of P07; got `{is_near_scalar}` for `{s}` " &
        &"and `{m_whole}`."
    doAssert (s =~ m) == is_near_scalar,
      &"Comparison with scalar is symmetric; got `{s =~ m}` against `{is_near_scalar}`."

    # Hold that finite multivector equals itself.
    if isNearPartScale(m_whole, m_whole):
      doAssert m =~ m, &"Finite multivector equals itself; got none for `{m_whole}`."
      inc COUNT_SELVES


proc holdPairsWith[I, J: static int]() =
  ## Hold laws of type `I` beside each type from `J` on, by recursion over static indices.
  when J < BASES_TYPES.len:
    holdPair[BASES_TYPES[I], BASES_TYPES[J]]()
    holdPairsWith[I, J + 1]()


proc holdPairs[I: static int]() =
  ## Hold laws of each type from `I` on beside every type, by recursion over static indices.
  when I < BASES_TYPES.len:
    holdPairsWith[I, 0]()
    holdPairs[I + 1]()


proc holdSpelling() =
  ## Hold that type of set spelled as range compares with named type of that set.
  doAssert not (MultivectorOf[BASES_POINT_RANGE] is Multivector1),
    "Set spelled as range gives other type than `Multivector1`; got one type."
  var (point, point_range) = (default(Multivector1), default(MultivectorOf[BASES_POINT_RANGE]))
  for b in BASES_POINT:
    point[b] = Coefficient(b.ord)
    point_range[b] = Coefficient(b.ord)
  doAssert point =~ point_range and point_range =~ point,
    "Set spelled as range compares with named type; got unequal."
  point_range[Basis(1)] += 1
  doAssert not (point =~ point_range),
    "Set spelled as range compares each coefficient; got equal past bound."


proc holdEdge() =
  ## Hold that difference on bound of its part counts as equal, in basis of one type or of both.
  var (point, whole) = (default(Multivector1), default(Multivector))
  for (basis, is_shared) in [(Basis.scalarAnti, false), (Basis(1), true)]:
    # Place difference on bound: part holds nothing else, so its scale is one.
    whole[basis] = TOLERANCE_ABS
    doAssert point =~ whole and whole =~ point,
      &"Difference on bound counts as equal; got unequal at `{basis}`, shared `{is_shared}`."
    whole[basis] = 2 * TOLERANCE_ABS
    doAssert not (point =~ whole) and not (whole =~ point),
      &"Difference past bound counts as unequal; got equal at `{basis}`, shared `{is_shared}`."
    whole[basis] = 0


proc main() =
  ## Hold each law, then print each count and hold it past its floor.
  randomize(SEED)
  holdSpelling()
  holdEdge()
  holdPairs[0]()
  echo &"types {BASES_TYPES.len}, comparisons equal {COUNTS_VERDICT[true]}, " &
    &"unequal {COUNTS_VERDICT[false]}, selves {COUNT_SELVES}"
  echo "modes ", COUNTS_MODE

  # Hold each count past its floor, so guard and fallback cannot skip nearly every sample.
  for verdict in [false, true]:
    doAssert COUNTS_VERDICT[verdict] >= VERDICTS_FLOOR,
      &"Corpus holds each verdict past floor; got `{COUNTS_VERDICT[verdict]}` for `{verdict}`."
  for mode in Mode:
    doAssert COUNTS_MODE[mode] >= MODES_FLOOR,
      &"Corpus holds each mode past floor; got `{COUNTS_MODE[mode]}` for `{mode}`."
  doAssert COUNT_SELVES >= SELVES_FLOOR,
    &"Corpus compares finite multivectors with themselves past floor; got `{COUNT_SELVES}`."


main()
