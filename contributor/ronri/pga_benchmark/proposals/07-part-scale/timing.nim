## Measure time of comparison and grade under rule of P07 against rule of pin (`part-scale`).
##   Measure it at width of this build.
##   Evaluation compiles this against changed library at rga4d, cga4d and cga5d.
##     It compiles at default width and at 32 bits.
##   Exit code says it ran, and figures it prints are evidence that never gates.
##   Rule of pin is copied here, since claim builds against changed library alone.
##   Equal pairs read every coefficient under both rules. Unequal pairs differ in scalar: rule of
##     pin stops at first coefficient. Rule of P07 stops in part holding scalar, after it reads
##     scale of that part. In CGA it first reads and compares whole of part that bulk flat holds.
##   Points have Gaussian coordinates of deviation 1000 units: unit points in RGA, round points in
##     CGA. Grade of round points under rule of P07 also scans for largest coefficient.
##   Stray pairs, in RGA alone, are such points. One point of each holds stray of 50 tolerances
##     in its plane coefficient. Rule of P07 calls them equal, and rule of pin stops there and
##     does not.
##   Near-zero multivectors hold Gaussian coefficients of deviation tenth of tolerance. Both rules
##     call each equal to scalar zero and read every coefficient. They are drawn last, so other
##     cases read same objects as before.
##   Each timed loop sits in procedure of its own, so compiler estimates it hot, as caller's.
##   `timeRounds` mirrors that of `timing.nim` in P05, P06, P15 and P16; fix to one reaches each.
##
##   Cost: `seq` stands for caller's heap storage; 1024 pairs, 41 rounds, median nanoseconds
##     per pair.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, monotimes, options, random, strutils, times]

import pga


const  # Fix pairs each round walks, rounds timed, and seed that draws objects.
  OBJECTS = 1024  ## Count pairs each round walks.
  ROUNDS = 41  ## Count rounds timed; median is reported.
  SEED = 0  ## Fix seed of sample generator, so every run reads same objects.


func isEqualPin(m, n: Multivector): bool =
  ## Compare as pin does: each coefficient against max(1, |x|, |y|) of its own.
  for basis in Basis:
    let bound = TOLERANCE_ABS * max(Coefficient(1), max(abs(m[basis]), abs(n[basis])))
    if abs(m[basis] - n[basis]) > bound: return false
  true


func isNearPin(a, b: Coefficient): bool =
  ## Compare coefficients as pin does: difference against max(1, |a|, |b|).
  abs(a - b) <= TOLERANCE_ABS * max(Coefficient(1), max(abs(a), abs(b)))


func isEqualScalarPin(m: Multivector, s: Coefficient): bool =
  ## Compare with scalar as pin does: scalar coefficient with it, then each other one with zero.
  if not isNearPin(m[Basis.scalar], s): return false
  for basis in Basis.scalar.succ..Basis.scalarAnti:
    if not isNearPin(m[basis], 0): return false
  true


func gradePin(m: Multivector): Option[Grade] =
  ## Get grade as pin does: each coefficient at most tolerance counts as zero.
  var found_grade = false
  for basis in Basis:
    if abs(m[basis]) <= TOLERANCE_ABS: continue
    if result.isNone:
      found_grade = true
      result = some(basis.grade)
    elif result.get != basis.grade:
      return none[Grade]()
  if not found_grade: result = some(Grade.low)


template timeRounds(label: string, loop: untyped) =
  ## Run loop `ROUNDS` times and print median nanoseconds per pair under label.
  var rounds: array[ROUNDS, float]
  for r in 0..<ROUNDS:
    let started = getMonoTime()
    loop
    rounds[r] = float((getMonoTime() - started).inNanoseconds) / float(OBJECTS)
  rounds.sort
  echo label, " ", formatFloat(rounds[ROUNDS div 2], ffDecimal, 2)


proc timeEqual(label: string; left, right: seq[Multivector]) {.noinline.} =
  ## Measure both comparisons over pairs, counting equal ones so no loop folds away.
  var count_pin, count_p07 = 0
  timeRounds(label & " pin"):
    for i in 0..<OBJECTS:
      if isEqualPin(left[i], right[i]): inc count_pin
  timeRounds(label & " P07"):
    for i in 0..<OBJECTS:
      if left[i] =~ right[i]: inc count_p07
  echo label, " equal pin ", count_pin div ROUNDS, " P07 ", count_p07 div ROUNDS, " of ", OBJECTS


proc timeEqualScalar(label: string, objects: seq[Multivector]) {.noinline.} =
  ## Measure both comparisons with scalar zero over objects, counting equal ones so no loop
  ##   folds away.
  var count_pin, count_p07 = 0
  timeRounds(label & " pin"):
    for i in 0..<OBJECTS:
      if isEqualScalarPin(objects[i], 0): inc count_pin
  timeRounds(label & " P07"):
    for i in 0..<OBJECTS:
      if objects[i] =~ Coefficient(0): inc count_p07
  echo label, " equal pin ", count_pin div ROUNDS, " P07 ", count_p07 div ROUNDS, " of ", OBJECTS


proc timeGrade(label: string, objects: seq[Multivector]) {.noinline.} =
  ## Measure both grades over objects, counting grades found so no loop folds away.
  var count_pin, count_p07 = 0
  timeRounds(label & " pin"):
    for i in 0..<OBJECTS:
      if gradePin(objects[i]).isSome: inc count_pin
  timeRounds(label & " P07"):
    for i in 0..<OBJECTS:
      if objects[i].grade.isSome: inc count_p07
  echo label, " graded pin ", count_pin div ROUNDS, " P07 ", count_p07 div ROUNDS, " of ", OBJECTS


proc main() =
  ## Print width of this build, then time each comparison and grade under both rules.
  randomize(SEED)
  echo "width ", FLOAT_WIDTH, " tolerance ", FLOAT_TOLERANCE
  var left, right, unequal = newSeq[Multivector](OBJECTS)
  for i in 0..<OBJECTS:
    for basis in Basis:
      left[i][basis] = Coefficient(gauss())
    right[i] = left[i]
    unequal[i] = left[i]
    unequal[i][Basis.scalar] = left[i][Basis.scalar] + 1
  timeEqual("equal", left, right)
  timeEqual("unequal", left, unequal)
  timeGrade("grade_mixed", left)
  var points = newSeq[Multivector](OBJECTS)
  for i in 0..<OBJECTS:
    when IS_CONFORMAL:
      var distance_squared = 0.0
    for basis in Basis.scalar.succ..Basis.origin.pred:
      let coordinate = gauss(0.0, 1000.0)
      points[i][basis] = Coefficient(coordinate)
      when IS_CONFORMAL: distance_squared += coordinate^2
    points[i][Basis.origin] = 1
    when IS_CONFORMAL: points[i][Basis.infinity] = Coefficient(distance_squared / 2)
  when IS_RIGID:
    var strays = points
    for stray in strays.mitems: stray[Basis.E321] = TOLERANCE_ABS * 50
    timeEqual("stray", points, strays)
  timeGrade("grade_point", points)
  when IS_RIGID: timeGrade("grade_stray", strays)
  var nears = newSeq[Multivector](OBJECTS)
  for near in nears.mitems:
    for basis in Basis: near[basis] = Coefficient(gauss() * float(TOLERANCE_ABS) / 10)
  timeEqualScalar("zero", nears)


main()
