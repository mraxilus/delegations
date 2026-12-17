## Measure time of comparison under rule of P16 against rule of P07 (`typed-comparison`).
##   Measure it at width of this build.
##   Evaluation compiles this against changed library at rga4d, cga4d and cga5d.
##     It compiles at default width and at 32 bits.
##   Exit code says it ran, and figures it prints are evidence that never gates.
##   Rule of P07 is exact copy here, since claim builds against changed library alone.
##     It reads private `scale` and `bases` of library, as P07 leaves them.
##   Each rule runs in wrapper behind gcc's `noinline` and `noipa`, as VII.9 asks.
##     So optimiser sees neither timed loop nor values that wrapper reads.
##     Twin of wrapper of P16 holds same code, so its gap to P16 is spread of unchanged code.
##   Cases:
##     - cross: point type against odd type, under P07 by two routes, each timed:
##       - widest, which widens both to whole type;
##       - narrowest, which widens point alone to odd type.
##     - same: odd type against odd type, which both rules compare as one type;
##     - scalar: point type against scalar zero, which P07 widens by hand.
##   Each pair is equal, so each rule reads every coefficient it compares; assert holds it.
##     Points have Gaussian coordinates of deviation 1000 units: unit points in RGA, round points
##       in CGA. Scalar case reads coefficients of deviation tenth of tolerance.
##   Loops of one case sit in one procedure, and run in turn: P07, P16, then twin.
##     Cross case runs P07 widened to whole type, then P07 widened to odd type, first.
##   `timeRounds` mirrors that of `timing.nim` in P07; fix to one reaches each.
##
##   Cost: `noipa` is gcc's; clang ignores it and may inline wrapper, so figures hold for gcc.
##     `seq` stands for caller's heap storage; 1024 pairs, 41 rounds, median nanoseconds
##     per comparison.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, monotimes, random, strformat, strutils, times]

import pga
import pga/multivectors {.all.}


const  # Fix pairs, rounds, seed, and declaration of wrappers.
  OBJECTS = 1024  ## Count pairs each round walks.
  ROUNDS = 41  ## Count rounds timed; median is reported.
  SEED = 0  ## Fix seed of sample generator, so every run reads same pairs.
  DECLARATION = "__attribute__((noinline, noipa)) $1 $2$3"
    ## Declare wrapper in C: return type, name, parameters, behind boundary.



#[ Rule of P07 ]#

func isNearOneType[B: static Bases](m, n: MultivectorOf[B]): bool =
  ## Compare as `=~` of two multivectors of P07 does: one type, each part at its own scale.
  when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
    for forms in CAYLEYS_PARTS.fields:
      for part in forms.fields:
        let bound = TOLERANCE_ABS * max(m.scale(part), n.scale(part))
        if bound == Inf: return false
        for b in part.bases(B):
          if not (abs(m[b] - n[b]) <= bound): return false
  true


func isNearScalarOneType[B: static Bases](m: MultivectorOf[B], s: Coefficient): bool =
  ## Compare as `=~` of multivector and scalar of P07 does: widen by hand, then compare one type.
  when Basis.scalar in Bases(B):  # Keep `B` as written: same set spelled otherwise is other type.
    var element: MultivectorOf[B]
    element[Basis.scalar] = s
    isNearOneType(m, element)
  else:
    const bases_compared = Bases(B) + {Basis.scalar}
    var widened, element: MultivectorOf[bases_compared]
    when Bases(B).card > 0:  # Skip empty set: its `index` returns empty range, which Nim refuses.
      for b in B: widened[b] = m[b]
    element[Basis.scalar] = s
    isNearOneType(widened, element)



#[ Wrappers ]#

func widen[A, B: static Bases](m: MultivectorOf[A], n: MultivectorOf[B]): MultivectorOf[B] =
  ## Widen m to type of n, as caller under P07 does before it compares one type.
  toMultivectorOf[A, B](m)


func isNearCrossWholeP07(m: Multivector1, n: MultivectorOdd): bool {.
    codegenDecl: DECLARATION.} =
  ## Compare point and odd value under P07 by widest route: widen both to whole type.
  isNearOneType(m.toMultivector, n.toMultivector)


func isNearCrossOddP07(m: Multivector1, n: MultivectorOdd): bool {.codegenDecl: DECLARATION.} =
  ## Compare point and odd value under P07 by narrowest route: widen point alone to odd type.
  isNearOneType(m.widen(n), n)


func isNearCross(m: Multivector1, n: MultivectorOdd): bool {.codegenDecl: DECLARATION.} =
  ## Compare point and odd value under rule of P16, behind boundary.
  m =~ n


func isNearCrossTwin(m: Multivector1, n: MultivectorOdd): bool {.codegenDecl: DECLARATION.} =
  ## Compare point and odd value under rule of P16 again, so gap reads spread of unchanged code.
  m =~ n


func isNearSameP07(m, n: MultivectorOdd): bool {.codegenDecl: DECLARATION.} =
  ## Compare two odd values under rule of P07, behind boundary.
  isNearOneType(m, n)


func isNearSame(m, n: MultivectorOdd): bool {.codegenDecl: DECLARATION.} =
  ## Compare two odd values under rule of P16, behind boundary.
  m =~ n


func isNearSameTwin(m, n: MultivectorOdd): bool {.codegenDecl: DECLARATION.} =
  ## Compare two odd values under rule of P16 again, so gap reads spread of unchanged code.
  m =~ n


func isNearScalarP07(m: Multivector1, s: Coefficient): bool {.codegenDecl: DECLARATION.} =
  ## Compare point value and scalar under rule of P07, behind boundary.
  isNearScalarOneType(m, s)


func isNearScalar(m: Multivector1, s: Coefficient): bool {.codegenDecl: DECLARATION.} =
  ## Compare point value and scalar under rule of P16, behind boundary.
  m =~ s


func isNearScalarTwin(m: Multivector1, s: Coefficient): bool {.codegenDecl: DECLARATION.} =
  ## Compare point value and scalar under rule of P16 again, so gap reads spread of unchanged code.
  m =~ s



#[ Timing ]#

template timeRounds(label: string, loop: untyped) =
  ## Run loop `ROUNDS` times and print median nanoseconds per comparison under label.
  var rounds: array[ROUNDS, float]
  for r in 0..<ROUNDS:
    let started = getMonoTime()
    loop
    rounds[r] = float((getMonoTime() - started).inNanoseconds) / float(OBJECTS)
  rounds.sort
  echo label, " ", formatFloat(rounds[ROUNDS div 2], ffDecimal, 2)


proc holdCounts(counts: openArray[int]) =
  ## Hold that each rule counts every pair of each round equal, so each read every coefficient.
  for count in counts:
    doAssert count == OBJECTS * ROUNDS,
      &"Each rule counts every pair equal; got `{count}` of `{OBJECTS * ROUNDS}`."


proc timeCross(points: seq[Multivector1], odds: seq[MultivectorOdd]) {.noinline.} =
  ## Measure each wrapper of cross case, counting equal pairs so no loop folds away.
  var count_whole, count_odd, count_p16, count_twin: int
  timeRounds("cross P07 whole"):
    for i in 0..<OBJECTS: count_whole += ord(isNearCrossWholeP07(points[i], odds[i]))
  timeRounds("cross P07 odd"):
    for i in 0..<OBJECTS: count_odd += ord(isNearCrossOddP07(points[i], odds[i]))
  timeRounds("cross P16"):
    for i in 0..<OBJECTS: count_p16 += ord(isNearCross(points[i], odds[i]))
  timeRounds("cross twin"):
    for i in 0..<OBJECTS: count_twin += ord(isNearCrossTwin(points[i], odds[i]))
  holdCounts([count_whole, count_odd, count_p16, count_twin])


proc timeSame(odds, odds_copied: seq[MultivectorOdd]) {.noinline.} =
  ## Measure each wrapper of same case, counting equal pairs so no loop folds away.
  var count_p07, count_p16, count_twin: int
  timeRounds("same P07"):
    for i in 0..<OBJECTS: count_p07 += ord(isNearSameP07(odds[i], odds_copied[i]))
  timeRounds("same P16"):
    for i in 0..<OBJECTS: count_p16 += ord(isNearSame(odds[i], odds_copied[i]))
  timeRounds("same twin"):
    for i in 0..<OBJECTS: count_twin += ord(isNearSameTwin(odds[i], odds_copied[i]))
  holdCounts([count_p07, count_p16, count_twin])


proc timeScalar(smalls: seq[Multivector1]) {.noinline.} =
  ## Measure each wrapper of scalar case, counting equal pairs so no loop folds away.
  var count_p07, count_p16, count_twin: int
  timeRounds("scalar P07"):
    for i in 0..<OBJECTS: count_p07 += ord(isNearScalarP07(smalls[i], 0))
  timeRounds("scalar P16"):
    for i in 0..<OBJECTS: count_p16 += ord(isNearScalar(smalls[i], 0))
  timeRounds("scalar twin"):
    for i in 0..<OBJECTS: count_twin += ord(isNearScalarTwin(smalls[i], 0))
  holdCounts([count_p07, count_p16, count_twin])


proc main() =
  ## Print width of this build, then time each case under both rules.
  randomize(SEED)
  echo "width ", FLOAT_WIDTH, " tolerance ", FLOAT_TOLERANCE
  var
    points, smalls = newSeq[Multivector1](OBJECTS)
    odds, odds_copied = newSeq[MultivectorOdd](OBJECTS)

  # Draw points and their copies in odd type, and small values for scalar case.
  for i in 0..<OBJECTS:
    when IS_CONFORMAL:
      var distance_squared = 0.0
    for basis in Basis.scalar.succ..Basis.origin.pred:
      let coordinate = gauss(0.0, 1000.0)
      points[i][basis] = Coefficient(coordinate)
      when IS_CONFORMAL: distance_squared += coordinate^2
    points[i][Basis.origin] = 1
    when IS_CONFORMAL: points[i][Basis.infinity] = Coefficient(distance_squared / 2)
    for basis in Basis.scalar.succ..Basis(DIMENSIONS):
      odds[i][basis] = points[i][basis]
      smalls[i][basis] = Coefficient(gauss(0.0, float(TOLERANCE_ABS) / 10))
    odds_copied[i] = odds[i]

  timeCross(points, odds)
  timeSame(odds, odds_copied)
  timeScalar(smalls)


main()
