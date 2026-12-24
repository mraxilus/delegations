## Hold antigrade, mixed test and text of any type to those of whole multivector (`typed-queries`).
##   Evaluation compiles this against changed library at rga3d, rga4d, cga4d and cga5d.
##     It compiles for C at default width and at 32 bits, and for JS.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Laws, over each type in `BASES_TYPES`:
##     - `m.gradeAnti` is antigrade of one grade that m was drawn in, and none where it holds two;
##     - `m.isMixed` holds exactly where m was drawn in two grades;
##     - both equal those of m widened, coefficient within tolerance or not finite included;
##     - `$m` and `{m}` of `strformat` equal text of m widened;
##     - text names each basis that m holds past tolerance, and no other.
##   Reference of first two laws is grade set that sampler drew, so it reads no query of library.
##     Its coefficients stand far past tolerance of their part, so no rule of zero can move it.
##     Zero multivector holds grade zero, as library at pin counts it.
##   Reference of text is `$` of whole multivector, which change leaves as at pin, and last law
##     reads names from bases alone.
##   Samples: each type draws `SAMPLES` whole multivectors of each mode, then keeps its bases.
##     Mode is basis element, one grade, two grades or zero for drawn grades.
##     Mode is noise or not finite where law compares with widened multivector alone.
##   `constructBasesParity` and `restrict` mirror those of `laws.nim` in P16 and P19, and
##     `constructBases` that of P19; fix to one reaches each.
##   Figures it prints are evidence, and floor gates count of each mode where it applies.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, strformat, strutils]

import pga


type Mode = enum  ## Define what sampler draws.
  Element, OneGrade, TwoGrades, Zero, Noise, NotFinite

const  # Fix seed and samples of laws, and floor of each count.
  SEED = 0  ## Fix seed of sample generator, so every run reads same multivectors.
  SAMPLES = 24  ## Count multivectors that each type draws of each mode.
  MODES_FLOOR = 100
    ## Bound count of each mode where it applies from below, so no guard skips nearly all.
  BASES_WHOLE = {Basis.scalar..Basis.scalarAnti}  ## Name bases of whole multivector.
  BASES_NONE: Bases = {}  ## Name bases of type of no bases.


func constructBases(grade: Grade): Bases {.compileTime.} =
  ## Construct bases of one grade.
  for b in Basis:
    if b.grade == grade: result.incl b


func constructBasesParity(as_odd: bool): Bases {.compileTime.} =
  ## Construct bases of odd grade, or of even grade.
  for b in Basis:
    if (int(b.grade) mod 2 == 1) == as_odd: result.incl b


func constructBasesTypes(): seq[Bases] {.compileTime.} =
  ## Construct set of each type that laws query: named types, empty type and irregular sets.
  for g in Grade.low..Grade.high: result.add constructBases(g)
  result.add @[constructBasesParity(as_odd = false), constructBasesParity(as_odd = true)]
  result.add @[{Basis.scalar, Basis.scalarAnti}, BASES_WHOLE, BASES_NONE]
  result.add @[constructBases(Grade(1)) + {Basis.scalar}, BASES_WHOLE - {Basis(1)}]


const BASES_TYPES = constructBasesTypes()  ## Name set of each type that laws query.


var COUNTS_MODE: array[Mode, int]
  ## Count samples of each mode; mutable, as each sample adds and `main` checks it.



#[ Samplers ]#

func restrict[B: static Bases](w: Multivector): MultivectorOf[B] =
  ## Copy coefficients of whole multivector that type holds, so typed value reads them alone.
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for b in B: result[b] = w[b]


func collectGrades(bases: Bases): set[uint8] =
  ## Collect grades of bases, so sampler reads what type can hold.
  for b in bases: result.incl uint8(int(b.grade))


proc pick[T](values: set[T]): T =
  ## Pick member of set at random.
  var (i, k) = (0, rand(values.card - 1))
  for value in values:
    if i == k: return value
    inc i


proc sampleGrade(w: var Multivector, bases: Bases, grade: uint8) =
  ## Draw each coefficient of one grade, far past tolerance of any part that holds it.
  ##   Parts scale by 100 at most, and tolerance is 1e-4 at 32 bits, so 1 stands past any bound.
  for b in bases:
    if uint8(int(b.grade)) == grade:
      w[b] = Coefficient(rand(1.0..100.0) * sample([-1.0, 1.0]))


proc sampleWhole(bases: Bases, mode: Mode): Option[Multivector] =
  ## Draw multivector of mode over bases, or none where bases cannot hold mode.
  var (w, grades) = (default(Multivector), bases.collectGrades)
  case mode
  of Zero: discard
  of Element:
    if bases.card == 0: return
    w[pick(bases)] = Coefficient(rand(1.0..100.0) * sample([-1.0, 1.0]))
  of OneGrade:
    if grades.card == 0: return
    w.sampleGrade(bases, pick(grades))
  of TwoGrades:
    if grades.card < 2: return
    let first = pick(grades)
    w.sampleGrade(bases, first)
    w.sampleGrade(bases, pick(grades - {first}))
  of Noise:
    # Draw coefficients on both sides of tolerance.
    if bases.card == 0: return
    for b in bases: w[b] = Coefficient(gauss(0.0, 2 * float(TOLERANCE_ABS)))
  of NotFinite:
    if bases.card == 0: return
    w.sampleGrade(bases, pick(grades))
    w[pick(bases)] = Coefficient(sample([NaN, Inf, -Inf]))
  some(w)



#[ Laws ]#

func name(b: Basis): string =
  ## Spell basis as text of multivector does, from digits of its own name.
  if b == Basis.scalar: return "𝟏"
  if b == Basis.scalarAnti: return "𝟙"
  const subscripts = ["₀", "₁", "₂", "₃", "₄", "₅", "₆", "₇", "₈", "₉"]
  result = "𝐞"
  for digit in ($b)[1..^1]: result.add subscripts[ord(digit) - ord('0')]


proc holdText[B: static Bases](m: MultivectorOf[B], w: Multivector) =
  ## Hold text of multivector to text of it widened, and to names of bases that it holds.
  let text = $m
  doAssert text == $w and &"{m}" == text, &"Text equals that of widened; got `{text}` for `{w}`."
  doAssert "elements" notin text, &"Text is no raw storage; got `{text}`."
  var names: seq[string]
  for b in Basis:
    if abs(w[b]) > TOLERANCE_ABS: names.add b.name

  # Read name that closes each term; terms stand between spaces, and signs may stand alone.
  var closed: seq[string]
  for word in text.splitWhitespace:
    if word in ["+", "-"]: continue
    let start = max(word.find("𝟏"), max(word.find("𝟙"), word.find("𝐞")))
    doAssert start >= 0, &"Each term names its basis; got `{word}` in `{text}`."
    closed.add word[start..^1]
  if names.len == 0: doAssert text == "0𝟏", &"Zero reads as zero scalar; got `{text}`."
  else: doAssert closed == names, &"Text names each basis held; got `{closed}` for `{names}`."


proc holdType[B: static Bases]() =
  ## Hold each law over samples of one type.
  for mode in Mode:
    for i in 0..<SAMPLES:
      let drawn = sampleWhole(Bases(B), mode)
      if drawn.isNone: continue
      inc COUNTS_MODE[mode]
      let
        m = restrict[B](drawn.get)
        w = m.toMultivector

      # Hold queries to those of widened multivector.
      doAssert m.gradeAnti == w.gradeAnti,
        &"Antigrade equals that of widened; got other for `{w}` in mode `{mode}`."
      doAssert m.isMixed == w.isMixed,
        &"Mixed test equals that of widened; got `{m.isMixed}` for `{w}` in mode `{mode}`."
      holdText(m, w)

      # Hold queries to grades that sampler drew.
      if mode in {Noise, NotFinite}: continue
      var grades: set[uint8]
      for b in Basis:
        if w[b] != 0: grades.incl uint8(int(b.grade))
      if grades.card == 0: grades.incl 0'u8
      doAssert m.isMixed == (grades.card > 1),
        &"Mixed test reads drawn grades; got `{m.isMixed}` for `{w}`."
      if grades.card > 1:
        doAssert m.gradeAnti.isNone, &"Mixed multivector holds no antigrade; got one for `{w}`."
      else:
        for grade in grades:
          doAssert m.gradeAnti == some(GradeAnti(DIMENSIONS - int(grade))),
            &"Antigrade is dimension less grade; got other for `{w}`."


proc holdTypes[I: static int]() =
  ## Hold laws of type `I` and each one after it, by recursion over static indices.
  when I < BASES_TYPES.len:
    holdType[BASES_TYPES[I]]()
    holdTypes[I + 1]()


proc main() =
  ## Hold each law, then print count of each mode and hold it past its floor.
  randomize(SEED)
  holdTypes[0]()
  echo &"types {BASES_TYPES.len}, modes ", COUNTS_MODE
  for mode in Mode:
    doAssert COUNTS_MODE[mode] >= MODES_FLOOR,
      &"Corpus holds each mode past floor; got `{COUNTS_MODE[mode]}` for `{mode}`."


main()
