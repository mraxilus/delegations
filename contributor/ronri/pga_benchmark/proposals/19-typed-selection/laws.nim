## Hold selection of one grade of any type to selection of whole multivector (`typed-selection`).
##   Evaluation compiles this against changed library at rga3d, rga4d, cga4d and cga5d.
##     It compiles for C at default width and at 32 bits, and for JS.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Laws, over each type in `BASES_TYPES` and each grade:
##     - `m{g}` at grade known at runtime keeps type of m, and widens to reference on widened m;
##     - `m{g}` at grade known at build time holds bases of m in that grade alone, and widens to
##       same reference;
##       - whole multivector keeps its type there;
##       - each grade that m holds whole gives named type of that grade;
##     - selection by antigrade equals selection by its grade, in type and in value;
##     - `selectGrade` and `selectGradeAnti` give type and value of operator that they name;
##     - `selectElement` reads each basis of m, and basis that m lacks fails: at build time where it
##       is known there, else on assertion;
##     - grade that algebra lacks stops selection, at runtime and at build time;
##     - each alias runs each argument once, as it is template;
##     - result shares no storage with m, so write to one leaves other as it was.
##   Reference `isolate` walks every basis of whole multivector and reads grade of each.
##     So it reads each value whole (IX.2), and neither slice nor storage of library.
##   Values compare by `isSame`, which tells -0 from 0 and holds NaN equal to NaN.
##   Samples: each type draws `SAMPLES` whole multivectors, then keeps its bases.
##     Each coefficient is Gaussian, or one in `ODDS_SPECIAL` of `SPECIALS`, not finite ones too.
##   `constructBasesParity` and `restrict` mirror those of `laws.nim` in P16 and P20, and
##     `constructBases` that of P20; fix to one reaches each.
##   Figures it prints are evidence, and floors gate them: selections that hold coefficient other
##     than zero, and special coefficients read, past `HELD_FLOOR` and `SPECIALS_FLOOR`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[macros, math, random, strformat]

import pga


const  # Fix seed and samples of laws, special values, and floor of each count.
  SEED = 0  ## Fix seed of sample generator, so every run reads same multivectors.
  SAMPLES = 64  ## Count multivectors that each type draws.
  ODDS_SPECIAL = 8  ## Draw one coefficient in this many from `SPECIALS`.
  SPECIALS = [
    Coefficient(NaN), Coefficient(Inf), Coefficient(-Inf), Coefficient(-0.0), Coefficient(0.0),
    Coefficient(1e-30), Coefficient(1e30),
  ]  ## Name coefficients that arithmetic would change and copy must keep.
  HELD_FLOOR = 1000
    ## Bound count of selections that hold coefficient other than zero from below.
    ##   So guard or empty type cannot hide form that writes nothing.
  SPECIALS_FLOOR = 500  ## Bound count of special coefficients that selections hold from below.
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
  ## Construct set of each type that laws select from.
  ##   Take named types, type of no bases, grade one spelled as range, and three irregular sets.
  for g in Grade.low..Grade.high: result.add constructBases(g)
  let (vector, odd) = (constructBases(Grade(1)), constructBasesParity(as_odd = true))
  result.add @[constructBasesParity(as_odd = false), odd, {Basis.scalar, Basis.scalarAnti}]
  result.add @[BASES_WHOLE, BASES_NONE, {Basis(1)..Basis(DIMENSIONS)}]

  # Drop scalar from whole, first basis and last from odd set, so grades start and end anywhere.
  result.add @[vector + {Basis.scalar}, BASES_WHOLE - {Basis.scalar}]
  var (first, last) = (Basis.scalarAnti, Basis.scalar)
  for b in odd:
    first = min(first, b)
    last = max(last, b)
  result.add odd - {first, last}


const BASES_TYPES = constructBasesTypes()  ## Name set of each type that laws select from.


var  # Count evidence; mutable, as each selection adds and `main` checks it.
  COUNT_HELD, COUNT_SPECIALS, COUNT_SELECTIONS: int



#[ Reference ]#

func isolate(w: Multivector, grade: Grade): Multivector =
  ## Keep coefficients of grade alone, read basis by basis from grade of each.
  for b in Basis:
    if b.grade == grade: result[b] = w[b]


func isSame(a, b: Coefficient): bool =
  ## Compare coefficients as copy keeps them: NaN is NaN, and -0 is not 0.
  if a.isNaN: b.isNaN
  else: a == b and copySign(1.0, float(a)) == copySign(1.0, float(b))


func isSame(m, n: Multivector): bool =
  ## Compare each coefficient of two whole multivectors as copy keeps it.
  for b in Basis:
    if not isSame(m[b], n[b]): return false
  true


func bases[B: static Bases](m: MultivectorOf[B]): Bases = B
  ## Get bases that type of multivector holds.


macro namedByGrade(grade: static int): untyped = ident("Multivector" & $grade)
  ## Name type of one grade, as library names it.



#[ Samplers ]#

func restrict[B: static Bases](w: Multivector): MultivectorOf[B] =
  ## Copy coefficients of whole multivector that type holds, so typed value reads them alone.
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for b in B: result[b] = w[b]


proc sampleWhole(): Multivector =
  ## Draw whole multivector: Gaussian coefficients, and special ones among them.
  for b in Basis:
    result[b] =
      if rand(ODDS_SPECIAL - 1) == 0: sample(SPECIALS)
      else: Coefficient(gauss(0.0, 10.0))



#[ Laws ]#

proc holdValue(selected, reference: Multivector, label: string) =
  ## Hold selection to reference, and count what it holds.
  doAssert isSame(selected, reference),
    &"Selection equals reference; got `{selected}` for `{reference}` by `{label}`."
  inc COUNT_SELECTIONS
  var is_held = false
  for b in Basis:
    if selected[b] != 0: is_held = true  # NaN differs from zero too.
    if selected[b].isNaN or abs(selected[b]) == Inf: inc COUNT_SPECIALS
  if is_held: inc COUNT_HELD


proc holdRuntime[B: static Bases](m: MultivectorOf[B]) =
  ## Hold selections at each grade known at runtime alone.
  let w = m.toMultivector
  for g in Grade.low..Grade.high:
    let (anti, reference) = (GradeAnti(int(Grade.high) - int(g)), isolate(w, g))
    doAssert m{g} is MultivectorOf[B] and m{anti} is MultivectorOf[B],
      &"Selection at grade known at runtime keeps type; got other type for `{B}`."
    holdValue(m{g}.toMultivector, reference, "grade")
    holdValue(m{anti}.toMultivector, reference, "antigrade")
    holdValue(m.selectGrade(g).toMultivector, reference, "selectGrade")
    holdValue(m.selectGradeAnti(anti).toMultivector, reference, "selectGradeAnti")


proc holdStatic[B: static Bases, G: static int](m: MultivectorOf[B]) =
  ## Hold selections at each grade from `G` on, known at build time, by recursion.
  when G <= int(Grade.high):
    const
      grade = Grade(G)
      anti = GradeAnti(int(Grade.high) - G)
      bases_grade = constructBases(grade)
    let reference = isolate(m.toMultivector, grade)

    # Hold type of result: bases of grade alone, named where whole grade is there.
    when Bases(B) == BASES_WHOLE:
      doAssert m{grade} is Multivector, &"Whole multivector keeps its type; got other at `{G}`."
    else:
      let bases_selected = m{grade}.bases
      doAssert bases_selected == Bases(B) * bases_grade,
        &"Result holds bases of grade alone; got `{bases_selected}` for `{B}` at `{G}`."
      when bases_grade <= Bases(B):
        doAssert m{grade} is namedByGrade(G),
          &"Whole grade gives named type; got other type for `{B}` at `{G}`."
    doAssert m{anti} is typeof(m{grade}), &"Antigrade gives type of its grade; got other at `{G}`."
    doAssert m.selectGrade(grade) is typeof(m{grade}),
      &"`selectGrade` gives type of operator; got other type for `{B}` at `{G}`."
    doAssert m.selectGradeAnti(anti) is typeof(m{grade}),
      &"`selectGradeAnti` gives type of operator; got other type for `{B}` at `{G}`."

    # Hold value of result.
    holdValue(m{grade}.toMultivector, reference, "static grade")
    holdValue(m{anti}.toMultivector, reference, "static antigrade")
    holdValue(m.selectGrade(grade).toMultivector, reference, "static selectGrade")
    holdValue(m.selectGradeAnti(anti).toMultivector, reference, "static selectGradeAnti")
    holdStatic[B, G + 1](m)


proc holdInvalid[B: static Bases](m: MultivectorOf[B]) =
  ## Hold that grade that algebra lacks stops selection by operator and by alias.
  ##   Form of pin stops on index of its table, and typed form on range, so law reads `Defect`.
  for g in [int(Grade.low) - 1, int(Grade.high) + 1]:
    doAssertRaises(Defect): discard m{Grade(g)}
    doAssertRaises(Defect): discard m{GradeAnti(g)}
    doAssertRaises(Defect): discard m.selectGrade(Grade(g))
    doAssertRaises(Defect): discard m.selectGradeAnti(GradeAnti(g))
  const (g, anti) = (Grade(int(Grade.high) + 1), GradeAnti(int(Grade.high) + 1))
  doAssert not compiles(m{g}) and not compiles(m{anti}),
    &"Grade that algebra lacks fails at build time; got build for `{B}`."


proc holdArguments[B: static Bases](m: MultivectorOf[B]) =
  ## Hold that each alias runs each argument once, at argument known at runtime alone.
  var count = 0
  proc next[T](value: T): T =
    ## Count one run of argument, and pass its value on.
    inc count
    value
  discard next(m).selectGrade(next(Grade(1)))
  discard next(m).selectGradeAnti(next(GradeAnti(1)))
  when Bases(B).card > 0:  # Skip type of no bases, whose `[]` stops compiler itself.
    for b in B:
      discard next(m).selectElement(next(b))
      break
    doAssert count == 6, &"Aliases run each argument once; got `{count}` runs of 6 for `{B}`."
  else:
    doAssert count == 4, &"Aliases run each argument once; got `{count}` runs of 4 for `{B}`."


proc holdStorage[B: static Bases](m: MultivectorOf[B]) =
  ## Hold that write to result of selection leaves operand as it was.
  let before = m.toMultivector
  when Bases(B).card > 0:
    for b in B:
      const grade = Grade(1)
      let g = b.grade
      var selected = m{g}
      selected[b] = 42
      doAssert isSame(m.toMultivector, before), &"Selection shares no storage; got write at `{b}`."
      when (Bases(B) * constructBases(grade)).card > 0:
        if b.grade == grade:
          var selected_static = m{grade}
          selected_static[b] = 42
          doAssert isSame(m.toMultivector, before),
            &"Selection at build time shares no storage; got write at `{b}`."


proc holdElements[B: static Bases, I: static int](m: MultivectorOf[B]) =
  ## Hold `selectElement` at each basis from index `I` on, by recursion.
  ##   Skip type of no bases: `[]` of it stops compiler itself, so `compiles` cannot ask.
  when Bases(B).card > 0 and I <= int(Basis.scalarAnti):
    const b = Basis(I)
    var b_runtime = b
    when b in Bases(B):
      doAssert isSame(m.selectElement(b), m[b]) and isSame(m.selectElement(b_runtime), m[b]),
        &"`selectElement` reads basis; got other coefficient at `{b}`."
    else:
      doAssert not compiles(m.selectElement(b)),
        &"Basis that type lacks fails at build time; got build for `{b}` of `{B}`."
      doAssertRaises(AssertionDefect): discard m.selectElement(b_runtime)
    holdElements[B, I + 1](m)


proc holdTypes[I: static int]() =
  ## Hold each law over type `I` and each one after it, by recursion over static indices.
  when I < BASES_TYPES.len:
    const bases_type = BASES_TYPES[I]
    for i in 0..<SAMPLES:
      let m = restrict[bases_type](sampleWhole())
      holdRuntime(m)
      holdStatic[bases_type, 0](m)
      holdStorage(m)
      if i == 0:
        holdElements[bases_type, 0](m)
        holdInvalid(m)
        holdArguments(m)
    holdTypes[I + 1]()


proc main() =
  ## Hold each law, then print each count and hold it past its floor.
  randomize(SEED)
  holdTypes[0]()
  echo &"types {BASES_TYPES.len}, selections {COUNT_SELECTIONS}, held {COUNT_HELD}, " &
    &"not finite {COUNT_SPECIALS}"
  doAssert COUNT_HELD >= HELD_FLOOR,
    &"Selections hold coefficients past floor; got `{COUNT_HELD}`."
  doAssert COUNT_SPECIALS >= SPECIALS_FLOOR,
    &"Selections hold coefficients not finite past floor; got `{COUNT_SPECIALS}`."


main()
