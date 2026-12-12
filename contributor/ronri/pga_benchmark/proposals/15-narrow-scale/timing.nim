## Measure time of narrowing under rule of P15 against rule of pin (`narrow-scale`).
##   Measure it at width of this build.
##   Evaluation compiles this against changed library at rga4d, cga4d and cga5d.
##     It compiles at default width and at 32 bits.
##   Exit code says it ran, and figures it prints are evidence that never gates.
##   Rule of pin is copied here, since claim builds against changed library alone.
##     It holds each dropped coefficient within tolerance of max(1, |x|), basis by basis.
##   Rule of P15 first reads scale of each part that holds dropped basis.
##     In CGA it also scans every coefficient for largest.
##   Points have Gaussian coordinates of deviation 1000 units: unit points in RGA, round points in
##     CGA. Each coefficient outside grade one is exact zero, so both rules narrow each point.
##   Cases:
##     - whole: whole multivector narrows to type of grade one;
##     - odd: type of odd grades narrows to type of grade one, as after typed product;
##     - widen: type of grade one widens to whole multivector, and drops nothing.
##   Each timed loop sits in procedure of its own, so compiler estimates it hot, as caller's.
##   Template `timeRounds` mirrors that of `timing.nim` in P07; fix to one reaches each.
##
##   Cost: `seq` stands for caller's heap storage; 1024 points, 41 rounds, median nanoseconds
##     per narrowing.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, monotimes, random, strformat, strutils, times]

import pga


func constructBasesGrade(grade: Grade): Bases {.compileTime.} =
  ## Construct bases of grade.
  for b in Basis:
    if b.grade == grade: result.incl b


func constructBasesOdd(): Bases {.compileTime.} =
  ## Construct bases of odd grade.
  for b in Basis:
    if int(b.grade) mod 2 == 1: result.incl b


const  # Fix points each round walks, rounds timed, seed, and sets that narrowing reads.
  OBJECTS = 1024  ## Count points each round walks.
  ROUNDS = 41  ## Count rounds timed; median is reported.
  SEED = 0  ## Fix seed of sample generator, so every run reads same objects.
  BASES_WHOLE = {Basis.scalar..Basis.scalarAnti}  ## Name bases of whole multivector.
  BASES_POINT = constructBasesGrade(Grade(1))  ## Name bases of grade one.
  BASES_ODD = constructBasesOdd()  ## Name bases of odd grade.


func narrowPin[A, B: static Bases](m: MultivectorOf[A]): MultivectorOf[B] =
  ## Narrow as pin does: each dropped coefficient within tolerance of max(1, |x|).
  for b in A:
    doAssert b in B or abs(m[b]) <= TOLERANCE_ABS * max(Coefficient(1), abs(m[b])),
      &"Narrow as pin; got `{m[b]}` for `{b}`."
    if b in B:
      result[b] = m[b]


template timeRounds(label: string, loop: untyped) =
  ## Run loop `ROUNDS` times and print median nanoseconds per narrowing under label.
  var rounds: array[ROUNDS, float]
  for r in 0..<ROUNDS:
    let started = getMonoTime()
    loop
    rounds[r] = float((getMonoTime() - started).inNanoseconds) / float(OBJECTS)
  rounds.sort
  echo label, " ", formatFloat(rounds[ROUNDS div 2], ffDecimal, 2)


proc timeNarrow[A, B: static Bases](label: string, objects: seq[MultivectorOf[A]]) {.noinline.} =
  ## Measure both narrowings over objects, summing one coefficient so no loop folds away.
  var sum_pin, sum_p15: float
  timeRounds(label & " pin"):
    for i in 0..<OBJECTS:
      sum_pin += float(narrowPin[A, B](objects[i])[Basis.origin])
  timeRounds(label & " P15"):
    for i in 0..<OBJECTS:
      sum_p15 += float(toMultivectorOf[A, B](objects[i])[Basis.origin])
  doAssert sum_pin == sum_p15, &"Both rules keep same origin; got `{sum_pin}` and `{sum_p15}`."


proc main() =
  ## Print width of this build, then time each narrowing under both rules.
  randomize(SEED)
  echo "width ", FLOAT_WIDTH, " tolerance ", FLOAT_TOLERANCE
  var
    points = newSeq[Multivector](OBJECTS)
    points_odd = newSeq[MultivectorOf[BASES_ODD]](OBJECTS)
    points_typed = newSeq[MultivectorOf[BASES_POINT]](OBJECTS)
  for i in 0..<OBJECTS:
    when IS_CONFORMAL:
      var distance_squared = 0.0
    for basis in Basis.scalar.succ..Basis.origin.pred:
      let coordinate = gauss(0.0, 1000.0)
      points[i][basis] = Coefficient(coordinate)
      when IS_CONFORMAL: distance_squared += coordinate^2
    points[i][Basis.origin] = 1
    when IS_CONFORMAL: points[i][Basis.infinity] = Coefficient(distance_squared / 2)
    points_odd[i] = toMultivectorOf[BASES_WHOLE, BASES_ODD](points[i])
    points_typed[i] = toMultivectorOf[BASES_WHOLE, BASES_POINT](points[i])
  timeNarrow[BASES_WHOLE, BASES_POINT]("whole", points)
  timeNarrow[BASES_ODD, BASES_POINT]("odd", points_odd)
  timeNarrow[BASES_POINT, BASES_WHOLE]("widen", points_typed)


main()
