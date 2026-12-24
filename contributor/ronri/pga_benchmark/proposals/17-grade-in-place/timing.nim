## Measure time of one read of `grade` in place against that of pin (`grade-in-place`).
##   Evaluation compiles this against changed library at rga4d and cga5d, for C and for Node.
##   Exit code says it ran, and figures it prints are evidence that never gates.
##   Rule of pin is exact copy here, since claim builds against changed library alone.
##   On C, each form runs in wrapper behind gcc's `noinline` and `noipa`, as VII.9 asks.
##     So optimiser sees neither timed loop nor values that wrapper reads.
##     JS engine has no such boundary, so its figures hold for wrapper inside this loop alone.
##   Twin of wrapper of P17 holds same code, so its gap to P17 is spread of unchanged code.
##   Seven of eight elements are k-vectors with every coefficient of their grade drawn.
##     Eighth holds every coefficient, so it is mixed.
##   Forms take turns inside each round, so drift of host falls on each alike.
##   Shape of rounds mirrors `timing.nim` of P18 and P19; fix to one reaches each.
##
##   Cost: `noipa` is gcc's; clang ignores it and may inline wrapper, so figures hold for gcc.
##     2048 elements, 41 rounds, median nanoseconds per read; each figure is taken twice.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, strformat, strutils]

when not defined(js):
  import std/[monotimes, times]

import pga


type Form = enum  ## Define each form of read that rounds time in turn.
  Pin, InPlace, Twin

const  # Fix elements, rounds, takes and seed.
  OBJECTS = 2048  ## Count elements each round walks.
  ROUNDS = 41  ## Count rounds timed; median is reported.
  TAKES = 2  ## Count times each median is taken, so reader sees its spread.
  SEED = 0  ## Fix seed of sample generator, so every run reads same elements.


when defined(js):  # Mark wrapper apart; JS backend has no boundary to declare.
  {.pragma: apart.}

  proc nanoseconds(): float {.importjs: "(performance.now() * 1e6)".}
    ## Read monotonic clock of engine in nanoseconds.
else:  # Declare wrapper in C: return type, name, parameters, behind boundary.
  {.pragma: apart, codegenDecl: "__attribute__((noinline, noipa)) $1 $2$3".}

  proc nanoseconds(): float = float(getMonoTime().ticks)
    ## Read monotonic clock in nanoseconds.



#[ Forms ]#

func readPin(m: Multivector): Option[Grade] =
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


func gradePin(m: Multivector): Option[Grade] {.apart.} = m.readPin
  ## Get grade under rule of pin, behind boundary; one call deep, as other two are.


func gradeInPlace(m: Multivector): Option[Grade] {.apart.} = m.grade
  ## Get grade under P17, behind boundary.


func gradeTwin(m: Multivector): Option[Grade] {.apart.} = m.grade
  ## Get grade under P17 again, so gap reads spread of unchanged code.



#[ Timing ]#

proc sumGrades(form: Form, elements: seq[Multivector]): int =
  ## Compute sum of grades under one form, so no loop folds away; mixed one adds nothing.
  template walk(read: untyped) =
    ## Walk elements with one wrapper, called directly.
    for i in 0..<OBJECTS:
      let grade = read(elements[i])
      if grade.isSome: result += int(grade.get) + 1
  case form
  of Pin: walk(gradePin)
  of InPlace: walk(gradeInPlace)
  of Twin: walk(gradeTwin)


proc main() =
  ## Draw elements, then time each form in turn and print its medians.
  randomize(SEED)
  var elements = newSeq[Multivector](OBJECTS)
  for i in 0..<OBJECTS:
    let grade = Grade(rand(DIMENSIONS))
    for b in Basis:
      if b.grade == grade or i mod 8 == 0: elements[i][b] = Coefficient(gauss(0.0, 1.0))

  var medians: array[Form, array[TAKES, float]]
  for take in 0..<TAKES:
    var rounds: array[Form, array[ROUNDS, float]]
    for r in 0..<ROUNDS:
      var sums: array[Form, int]
      for turn in Form:
        let
          form = Form((ord(turn) + r) mod (ord(Form.high) + 1))
          started = nanoseconds()
        sums[form] = sumGrades(form, elements)
        rounds[form][r] = (nanoseconds() - started) / float(OBJECTS)
      for form in Form:
        doAssert sums[form] == sums[Pin] and sums[form] > 0,
          &"Each form sums same grades; got `{sums[form]}` for `{form}`, pin `{sums[Pin]}`."
    for form in Form:
      rounds[form].sort
      medians[form][take] = rounds[form][ROUNDS div 2]

  for form in Form:
    var line = $form
    for take in 0..<TAKES: line.add " " & formatFloat(medians[form][take], ffDecimal, 1)
    echo line, " ns"


main()
