## Measure time of alias that returns result of its operator against alias of pin (`alias-results`).
##   Evaluation compiles this against changed library at rga4d and cga5d, for C and for Node.
##   Exit code says it ran, and figures it prints are evidence that never gates.
##   Functions of pin are exact copies here, since claim builds against changed library alone.
##   Five aliases stand for all: `attitude` reads least of operand, and `add`, `wedge` and
##       `unitize` read more of it.
##     `projectOrthogonal` runs two operators, one inside other.
##   On C, each form runs in wrapper behind gcc's `noinline` and `noipa`, as VII.9 asks.
##     So optimiser sees neither timed loop nor values that wrapper reads.
##     JS engine has no such boundary, so its figures hold for wrapper inside this loop alone.
##   Twin of wrapper of P18 holds same code, so its gap to P18 is spread of unchanged code.
##   Wrapper of operator calls no alias, so it reads what alias itself still costs.
##   Each wrapper keeps two coefficients of its result, so no engine drops call.
##   Forms take turns inside each round, so drift of host falls on each alike.
##   Shape of rounds mirrors `timing.nim` of P17; fix to one reaches each.
##
##   Cost: `noipa` is gcc's; clang ignores it and may inline wrapper, so figures hold for gcc.
##     1024 pairs, 41 rounds, median nanoseconds per call; each figure is taken twice.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, random, strutils]

when not defined(js):
  import std/[monotimes, times]

import pga


type  # Name each alias timed, and each form of it that rounds time in turn.
  Alias = enum
    Attitude, Add, Wedge, Unitize, ProjectOrthogonal
  Form = enum
    Pin, Forwarded, Twin, Operator
  Wrapper = proc(m, n: Multivector): Coefficient {.nimcall.}
    ## Define wrapper of one form of one alias; unary alias reads `m` alone.

const  # Fix pairs, rounds, takes and seed.
  OBJECTS = 1024  ## Count pairs each round walks.
  ROUNDS = 41  ## Count rounds timed; median is reported.
  TAKES = 2  ## Count times each median is taken, so reader sees its spread.
  SEED = 0  ## Fix seed of sample generator, so every run reads same pairs.


when defined(js):  # Mark wrapper apart; JS backend has no boundary to declare.
  {.pragma: apart.}

  proc nanoseconds(): float {.importjs: "(performance.now() * 1e6)".}
    ## Read monotonic clock of engine in nanoseconds.
else:  # Declare wrapper in C: return type, name, parameters, behind boundary.
  {.pragma: apart, codegenDecl: "__attribute__((noinline, noipa)) $1 $2$3".}

  proc nanoseconds(): float = float(getMonoTime().ticks)
    ## Read monotonic clock in nanoseconds.



#[ Forms ]#

# Forward to operator as functions of pin do.
func attitudePin(m: Multivector): Multivector {.inline.} = ⊖m
func addPin(m, n: Multivector): Multivector {.inline.} = m + n
func wedgePin(m, n: Multivector): Multivector {.inline.} = m ∧ n
func unitizePin(m: Multivector): Multivector {.inline.} = ^m
func projectOrthogonalPin(m, n: Multivector): Multivector {.inline.} = n ∨ (m ∧☆ n)


template wrapCall(name, operation: untyped) =
  ## Wrap operation on `m` and `n` in procedure that keeps two coefficients of its result.
  proc name(m {.inject.}, n {.inject.}: Multivector): Coefficient {.apart.} =
    ## Run one call behind boundary.
    let value = operation
    value[Basis.low] + value[Basis.high]


wrapCall(runAttitudePin, attitudePin(m))
wrapCall(runAttitude, attitude(m))
wrapCall(runAttitudeTwin, attitude(m))
wrapCall(runAttitudeOperator, ⊖m)
wrapCall(runAddPin, addPin(m, n))
wrapCall(runAdd, add(m, n))
wrapCall(runAddTwin, add(m, n))
wrapCall(runAddOperator, m + n)
wrapCall(runWedgePin, wedgePin(m, n))
wrapCall(runWedge, wedge(m, n))
wrapCall(runWedgeTwin, wedge(m, n))
wrapCall(runWedgeOperator, m ∧ n)
wrapCall(runUnitizePin, unitizePin(m))
wrapCall(runUnitize, unitize(m))
wrapCall(runUnitizeTwin, unitize(m))
wrapCall(runUnitizeOperator, ^m)
wrapCall(runProjectOrthogonalPin, projectOrthogonalPin(m, n))
wrapCall(runProjectOrthogonal, projectOrthogonal(m, n))
wrapCall(runProjectOrthogonalTwin, projectOrthogonal(m, n))
wrapCall(runProjectOrthogonalOperator, n ∨ (m ∧☆ n))


const WRAPPERS: array[Alias, array[Form, Wrapper]] = [
  Attitude: [
    Pin: Wrapper(runAttitudePin),
    Forwarded: runAttitude,
    Twin: runAttitudeTwin,
    Operator: runAttitudeOperator,
  ],
  Add: [
    Pin: Wrapper(runAddPin),
    Forwarded: runAdd,
    Twin: runAddTwin,
    Operator: runAddOperator,
  ],
  Wedge: [
    Pin: Wrapper(runWedgePin),
    Forwarded: runWedge,
    Twin: runWedgeTwin,
    Operator: runWedgeOperator,
  ],
  Unitize: [
    Pin: Wrapper(runUnitizePin),
    Forwarded: runUnitize,
    Twin: runUnitizeTwin,
    Operator: runUnitizeOperator,
  ],
  ProjectOrthogonal: [
    Pin: Wrapper(runProjectOrthogonalPin),
    Forwarded: runProjectOrthogonal,
    Twin: runProjectOrthogonalTwin,
    Operator: runProjectOrthogonalOperator,
  ],
]  ## List wrapper of each form of each alias.



#[ Timing ]#

proc sumCalls(run: Wrapper, lefts, rights: seq[Multivector]): float =
  ## Compute sum of kept coefficients under one wrapper, so no loop folds away.
  for i in 0..<OBJECTS: result += float(run(lefts[i], rights[i]))


proc main() =
  ## Draw pairs, then time each form of each alias in turn and print its medians.
  randomize(SEED)
  var lefts, rights = newSeq[Multivector](OBJECTS)
  for i in 0..<OBJECTS:
    for b in Basis:
      lefts[i][b] = Coefficient(gauss(0.0, 1.0))
      rights[i][b] = Coefficient(gauss(0.0, 1.0))

  for alias in Alias:
    var medians: array[Form, array[TAKES, float]]
    for take in 0..<TAKES:
      var rounds: array[Form, array[ROUNDS, float]]
      for r in 0..<ROUNDS:
        var sums: array[Form, float]
        for turn in Form:
          let
            form = Form((ord(turn) + r) mod (ord(Form.high) + 1))
            started = nanoseconds()
          sums[form] = sumCalls(WRAPPERS[alias][form], lefts, rights)
          rounds[form][r] = (nanoseconds() - started) / float(OBJECTS)
        for form in Form:
          doAssert sums[form] == sums[Pin], "Each form sums same values; got other for `" &
            $alias & "`, `" & $form & "`."
      for form in Form:
        rounds[form].sort
        medians[form][take] = rounds[form][ROUNDS div 2]

    for form in Form:
      var line = $alias & " " & $form
      for take in 0..<TAKES: line.add " " & formatFloat(medians[form][take], ffDecimal, 1)
      echo line, " ns"


main()
