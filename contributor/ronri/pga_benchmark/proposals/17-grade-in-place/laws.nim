## Hold `grade`, `gradeAnti` and `isMixed` to rule of pin, on both backends (`grade-in-place`).
##   Evaluation compiles this against changed library at each algebra its claims name.
##     It compiles for C at default width and at 32 bits, and for Node.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Laws, in each algebra:
##     - `grade` equals rule of pin, which this program copies, and so does `gradeAnti`;
##     - `isMixed` holds exactly where `grade` is none.
##   Populations:
##     - each basis alone, at each value of `VALUES`;
##     - each ordered pair of bases, at each pair of those values, so last basis read decides too;
##     - seeded k-vectors, even and odd elements, and whole multivectors.
##   Corpus does not cover subnormal coefficients.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, strformat]

import pga


const  # Fix seed and samples, values that zero test splits, and floors of what laws read.
  SEED = 0  ## Fix seed of sample generator, so every run reads same elements.
  SAMPLES = 4096  ## Count sampled elements.
  VALUES = [
    Coefficient(0), -0.0, 1, -1, TOLERANCE_ABS, -TOLERANCE_ABS, TOLERANCE_ABS * 2,
    TOLERANCE_ABS / 2, 1e6, Inf, -Inf, NaN
  ]  ## List values on both sides of tolerance, on it, and not finite.
  FLOOR_GRADED = 1000  ## Bound count of elements of one grade from below.
  FLOOR_MIXED = 1000  ## Bound count of mixed elements from below.


var  # Count elements read; mutable, since each element adds to one, and `main` holds floors.
  COUNT_GRADED = 0  ## Count elements of one grade.
  COUNT_MIXED = 0  ## Count mixed elements.
    ##   Two counters, since JS backend of Nim 2.4.0 reads no element of `array[bool, int]`.


func gradePin(m: Multivector): Option[Grade] =
  ## Get grade as library at pin does; copy of its body.
  var found_grade = false
  for b in Basis:
    if abs(m[b]) <= TOLERANCE_ABS: continue

    if result.isNone:
      found_grade = true
      result = some(b.grade)
    elif result.get != b.grade:  # Detect mixed grade.
      return none[Grade]()

  if not found_grade: result = some(Grade.low)  # Assume 0𝟏 is grade 0.


proc hold(m: Multivector, label: string) =
  ## Hold three routines to rule of pin on one element.
  let
    grade = m.gradePin
    grade_now = m.grade
    grade_anti = m.gradeAnti
  doAssert grade_now.isSome == grade.isSome, &"Same verdict as pin; got other for `{label}`."
  doAssert grade_anti.isSome == grade.isSome, &"Same verdict as pin; got other for `{label}`."
  doAssert m.isMixed == grade.isNone, &"Mixed where grade is none; got other for `{label}`."
  if grade.isSome:
    doAssert grade_now.get == grade.get, &"Same grade as pin; got other for `{label}`."
    doAssert int(grade_anti.get) == DIMENSIONS - int(grade.get),
      &"Antigrade completes grade; got other for `{label}`."
  if grade.isNone: COUNT_MIXED.inc else: COUNT_GRADED.inc


proc main() =
  ## Hold every population, then print what it held.
  for b in Basis:
    for i, value in VALUES:
      var m: Multivector
      m[b] = value
      hold(m, &"{b} at value {i}")
      for c in Basis:
        if c == b: continue
        for j, value_other in VALUES:
          m[c] = value_other
          hold(m, &"{b} at value {i}, {c} at value {j}")
        m[c] = 0

  # Sample elements of one grade, of one parity, and of every grade.
  randomize(SEED)
  for i in 0..<SAMPLES:
    let grade = Grade(rand(DIMENSIONS))
    var m: Multivector
    for b in Basis:
      let is_held = case i mod 4
        of 0, 1: b.grade == grade
        of 2: int(b.grade) mod 2 == int(grade) mod 2
        else: true
      if is_held: m[b] = Coefficient(gauss(0.0, 1.0))
    hold(m, &"sample {i}")

  doAssert COUNT_GRADED >= FLOOR_GRADED,
    &"Elements of one grade reach floor `{FLOOR_GRADED}`; got `{COUNT_GRADED}`."
  doAssert COUNT_MIXED >= FLOOR_MIXED,
    &"Mixed elements reach floor `{FLOOR_MIXED}`; got `{COUNT_MIXED}`."
  echo DIMENSIONS, "D, conformal ", IS_CONFORMAL, ": ", COUNT_GRADED,
    " elements of one grade and ", COUNT_MIXED, " mixed read as at pin."


main()
