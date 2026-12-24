## Measure time of selection of one grade against route through whole multivector.
##   Evaluation compiles this against changed library at rga4d and cga5d, for C and for Node.
##     It compiles for C at default width and at 32 bits.
##   Exit code says it ran, and figures it prints are evidence that never gates.
##   Cases:
##     - runtime: grade of odd multivector known at runtime alone;
##     - static: grade one of odd multivector known at build time;
##     - whole: grade one of whole multivector known at build time.
##   Forms of each case:
##     - Route is what caller at P04 writes: widen to whole type, select there, then narrow.
##       It calls form of pin, which library keeps; whole case neither widens nor narrows;
##     - Typed is form of P19;
##     - Twin calls form of P19 again, so its gap to Typed is spread of unchanged code.
##   On C, each form runs in wrapper behind gcc's `noinline` and `noipa`, as VII.9 asks.
##     So optimiser sees neither timed loop nor values that wrapper reads.
##     JS engine has no such boundary, so its figures hold for wrapper inside this loop alone.
##   Forms take turns inside each round, so drift of host falls on each alike.
##   Shape of rounds mirrors `timing.nim` of P17; fix to one reaches each.
##
##   Cost: `noipa` is gcc's; clang ignores it and may inline wrapper, so figures hold for gcc.
##     1024 multivectors, 41 rounds, median nanoseconds per selection; each figure is taken twice.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, random, strformat, strutils]

when not defined(js):
  import std/[monotimes, times]

import pga


type  # Define each case, and each form that rounds of case time in turn.
  Case = enum
    Runtime, Static, Whole
  Form = enum
    Route, Typed, Twin

const  # Fix multivectors, rounds, takes, seed and grade known at build time.
  OBJECTS = 1024  ## Count multivectors each round walks.
  ROUNDS = 41  ## Count rounds timed; median is reported.
  TAKES = 2  ## Count times each median is taken, so reader sees its spread.
  SEED = 0  ## Fix seed of sample generator, so every run reads same multivectors.
  GRADE_STATIC = Grade(1)  ## Name grade that build knows.


when defined(js):  # Mark wrapper apart; JS backend has no boundary to declare.
  {.pragma: apart.}

  proc nanoseconds(): float {.importjs: "(performance.now() * 1e6)".}
    ## Read monotonic clock of engine in nanoseconds.
else:  # Declare wrapper in C: return type, name, parameters, behind boundary.
  {.pragma: apart, codegenDecl: "__attribute__((noinline, noipa)) $1 $2$3".}

  proc nanoseconds(): float = float(getMonoTime().ticks)
    ## Read monotonic clock in nanoseconds.



#[ Wrappers ]#

func narrow[A, B: static Bases](
  m: MultivectorOf[A], target: typedesc[MultivectorOf[B]],
): MultivectorOf[B] {.inline.} = toMultivectorOf[A, B](m)
  ## Narrow multivector to type, as caller at P04 does after it selects.


func runtimeRoute(m: MultivectorOdd, g: Grade): MultivectorOdd {.apart.} =
  ## Select grade known at runtime through whole multivector.
  m.toMultivector{g}.narrow(MultivectorOdd)


func runtimeTyped(m: MultivectorOdd, g: Grade): MultivectorOdd {.apart.} = m{g}
  ## Select grade known at runtime under P19, behind boundary.


func runtimeTwin(m: MultivectorOdd, g: Grade): MultivectorOdd {.apart.} = m{g}
  ## Select grade known at runtime under P19 again, so gap reads spread of unchanged code.


func staticRoute(m: MultivectorOdd): Multivector1 {.apart.} =
  ## Select grade one through whole multivector; `let` keeps form of pin, as at P04.
  let g = GRADE_STATIC
  m.toMultivector{g}.narrow(Multivector1)


func staticTyped(m: MultivectorOdd): Multivector1 {.apart.} = m{GRADE_STATIC}
  ## Select grade one under P19, behind boundary.


func staticTwin(m: MultivectorOdd): Multivector1 {.apart.} = m{GRADE_STATIC}
  ## Select grade one under P19 again, so gap reads spread of unchanged code.


func wholeRoute(m: Multivector): Multivector {.apart.} =
  ## Select grade one of whole multivector by form of pin; `let` keeps it, as at P04.
  let g = GRADE_STATIC
  m{g}


func wholeTyped(m: Multivector): Multivector {.apart.} = m{GRADE_STATIC}
  ## Select grade one of whole multivector under P19, behind boundary.


func wholeTwin(m: Multivector): Multivector {.apart.} = m{GRADE_STATIC}
  ## Select grade one of whole multivector under P19 again, so gap reads spread of same code.



#[ Timing ]#

template walk(selection: untyped): float =
  ## Compute sum of one coefficient of each selection of round, so no loop folds away.
  var sum = 0.0
  for i {.inject.} in 0..<OBJECTS:
    let selected = selection
    sum += float(selected[Basis.origin])
  sum


proc sumRound(
  kind: Case, form: Form; odds: seq[MultivectorOdd], wholes: seq[Multivector], grades: seq[Grade]
): float =
  ## Compute sum of one round of case under one form, each wrapper called directly.
  case kind
  of Runtime:
    case form
    of Route: walk(runtimeRoute(odds[i], grades[i]))
    of Typed: walk(runtimeTyped(odds[i], grades[i]))
    of Twin: walk(runtimeTwin(odds[i], grades[i]))
  of Static:
    case form
    of Route: walk(staticRoute(odds[i]))
    of Typed: walk(staticTyped(odds[i]))
    of Twin: walk(staticTwin(odds[i]))
  of Whole:
    case form
    of Route: walk(wholeRoute(wholes[i]))
    of Typed: walk(wholeTyped(wholes[i]))
    of Twin: walk(wholeTwin(wholes[i]))


proc main() =
  ## Draw multivectors, then time each form of each case in turn and print its medians.
  randomize(SEED)
  var
    odds = newSeq[MultivectorOdd](OBJECTS)
    wholes = newSeq[Multivector](OBJECTS)
    grades = newSeq[Grade](OBJECTS)
  for i in 0..<OBJECTS:
    grades[i] = Grade(rand(DIMENSIONS))
    for b in Basis:
      wholes[i][b] = Coefficient(gauss(0.0, 1.0))
      if int(b.grade) mod 2 == 1: odds[i][b] = wholes[i][b]

  for kind in Case:
    var medians: array[Form, array[TAKES, float]]
    for take in 0..<TAKES:
      var rounds: array[Form, array[ROUNDS, float]]
      for r in 0..<ROUNDS:
        var sums: array[Form, float]
        for turn in Form:
          let
            form = Form((ord(turn) + r) mod (ord(Form.high) + 1))
            started = nanoseconds()
          sums[form] = sumRound(kind, form, odds, wholes, grades)
          rounds[form][r] = (nanoseconds() - started) / float(OBJECTS)
        for form in Form:
          doAssert sums[form] == sums[Route] and sums[form] != 0,
            &"Each form selects same; got `{sums[form]}` for `{form}`, route `{sums[Route]}`."
      for form in Form:
        rounds[form].sort
        medians[form][take] = rounds[form][ROUNDS div 2]

    for form in Form:
      var line = &"{kind} {form}"
      for take in 0..<TAKES: line.add " " & formatFloat(medians[form][take], ffDecimal, 1)
      echo line, " ns"


main()
