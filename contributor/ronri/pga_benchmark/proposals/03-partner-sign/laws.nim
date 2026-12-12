## Hold partner of folded tables to its definition on every grade, and typed form to whole
##   (`partner-sign`).
##   Evaluation compiles this against changed library at each algebra its claim names.
##   Exit code is verdict: every law below holds, or program stops on assertion.
##   Definition is spelled through exported operators, i.e. (-1)^(gr 𝐦 + 1) (𝐦☆)⊡ ∨ 𝐦⊟. Its
##     sign is read from grade sample was drawn at. Partner reads no grade for its sign, so laws
##     hold it to that.
##   Here ⊡ is P08's table (`compound-tables`), not pin's chain. P08's `laws.nim` holds that
##     table to pin's chain 𝐦 ∧ (𝐦⊟)☆, so this law reaches pin's partner through it.
##   Typed laws: partner takes each basis-set type library declares (`basis-set-forms`).
##     Its value equals whole form of library on widened copy of same sample of one grade.
##     Its type holds exactly bases its two tables reach in turn from bases of operand.
##     Whole multivector keeps whole form of library, so no caller of pin sees change.
##   Stop laws: under assertions, mixed-grade operand stops whole form. It also stops typed form
##     of each type of several grades. Message echoes operand in backticks.
##     Types of several grades hold single-grade operand to whole form, so stop takes mixed grade
##       alone.
##     Each stop is caught as `AssertionDefect`, so laws hold where panics are off, as evaluation
##       builds. With panics on, first stop ends program, and verdict fails.
##   Run laws: without assertions, same mixed-grade operands run each form with no stop. So build
##     without assertions does no scan, as ruling D4 asks. Claim of `danger` builds them.
##     Value of mixed grade holds no meaning, so run laws read none.
##   Each macro counts types it holds. Program holds each count to number of types named, so macro
##     that emits nothing fails.
##   Program imports no `std/options`, so typed partner that reads `Option` fails its build here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[macros, math, random, strformat]
when compileOption("assertions"):
  import std/strutils  # Stop laws alone read message, and build without assertions compiles none.

import pga


const  #  Fix samples each law checks and seed that draws them, then types and counts laws hold.
  SAMPLES = 256  ## Count seeded samples each law is checked on, at each grade and type.
  SEED = 0  ## Fix seed of sample generator, so every run checks same samples.
  NAMES_GRADES_SEVERAL = ["MultivectorEven", "MultivectorOdd", "MultivectorScalars"]
    ## Name each basis-set type library declares that holds several grades, whole aside.

  #  Name each basis-set type library declares that holds one grade: each k-vector.
  NAMES_GRADE_SINGLE = block:
    var names: seq[string]
    for grade in Grade.low..Grade.high: names.add "Multivector" & $int(grade)
    names

  COUNT_TYPES_FORMS = NAMES_GRADE_SINGLE.len + NAMES_GRADES_SEVERAL.len
    ## Count types typed laws hold: each type of one grade, then each of several grades.
  COUNT_TYPES_MIXED = NAMES_GRADES_SEVERAL.len + 1
    ## Count types stop and run laws hold: each type of several grades, then whole multivector.


proc sample(grade: Grade): Multivector =
  ## Draw multivector of one grade, every coefficient of that grade uniform in [-1, 1].
  for basis in LUT_BASES_BY_GRADE[grade]: result[basis] = rand(-1.0..1.0)



#[ Typed Laws ]#

func bases[B: static Bases](t: typedesc[MultivectorOf[B]]): Bases = B
  ## Get bases basis-set type holds.


proc sample[B: static Bases](t: typedesc[MultivectorOf[B]], grade: Grade): MultivectorOf[B] =
  ## Draw multivector of basis-set type, each coefficient of `grade` uniform in [-1, 1], others 0.
  ##   Narrows whole multivector, so law reaches no private field.
  var m: Multivector
  for basis in B:
    if basis.grade == grade: m[basis] = Coefficient(rand(-1.0..1.0))
  toMultivectorOf[bases(Multivector), B](m)


proc sampleMixed[B: static Bases](t: typedesc[MultivectorOf[B]]): MultivectorOf[B] =
  ## Draw multivector of basis-set type, every coefficient uniform in [0.5, 1].
  ##   So value holds each grade of type far above tolerance, and is mixed where type is.
  var m: Multivector
  for basis in B: m[basis] = Coefficient(rand(0.5..1.0))
  toMultivectorOf[bases(Multivector), B](m)


func basesReached(cayley: Cayley2D, a, b: Bases): Bases =
  ## Get bases that product `cayley` sends pairs of bases from `a` and `b` to.
  ##   Copies private `basesMultiplied` of `pga/operators.nim`, so law reads no internal of library.
  for x in a:
    for y in b:
      for destination in cayley[x][y]: result.incl destination.basis


func basesPartner(a: Bases): Bases =
  ## Get bases that partner's two tables reach in turn from bases `a`: container, then meet.
  basesReached(CAYLEY_PARTNER_MEET, basesReached(CAYLEY_PARTNER_CONTAINER, a, a), a)


func grades(a: Bases): seq[Grade] =
  ## List grades bases `a` hold, lowest first.
  for grade in Grade.low..Grade.high:
    for basis in a:
      if basis.grade == grade:
        result.add grade
        break


proc messageStop[B: static Bases](m: MultivectorOf[B]): string =
  ## Run partner on `m`; get message of assertion it stops on, or empty where it runs.
  ##   Whole multivector reaches whole form, since Nim prefers it to typed one.
  try:
    discard ⊛m
  except AssertionDefect as defect:
    return defect.msg


macro holdForms(held: var int): untyped =
  ## Hold typed partner at each named type to whole form, in value and type, and count each.
  ##   Type of several grades takes operand of each of its grades in turn.
  ##   Whole multivector keeps whole form of library.
  result = newStmtList()
  result.add quote do:
    doAssert typeof(⊛sample(Multivector, Grade.low)) is Multivector,
      "Whole multivector must keep whole form of `⊛`."
  for name in NAMES_GRADE_SINGLE & @NAMES_GRADES_SEVERAL:
    let
      kind = ident(name)
      message_type = newLit(&"Typed `⊛` must hold bases its two tables reach at `{name}`.")
      message_value = &"Typed `⊛` must equal whole form at `{name}`; got `"
    result.add quote do:
      doAssert bases(typeof(⊛sample(`kind`, Grade.low))) == basesPartner(bases(`kind`)),
        `message_type`
      for grade in grades(bases(`kind`)):
        for _ in 1..SAMPLES:
          let
            m = sample(`kind`, grade)
            typed = (⊛m).toMultivector
          doAssert typed =~ ⊛(m.toMultivector),
            `message_value` & $typed & "` for `" & $m.toMultivector & "`."
      `held`.inc


macro holdStops(held: var int): untyped =
  ## Hold whole partner to stop on mixed-grade operand with message that echoes it.
  ##   Hold typed partner likewise, at each named type of several grades.
  ##   Count each type held.
  result = newStmtList()
  for name in @["Multivector"] & @NAMES_GRADES_SEVERAL:
    let
      kind = ident(name)
      message = &"Partner must stop on mixed grade at `{name}`, echoing operand; got `"
    result.add quote do:
      for _ in 1..SAMPLES:
        let
          m = sampleMixed(`kind`)
          message_stop = messageStop(m)
        doAssert m.toMultivector.isMixed, "Sample must hold mixed grade at `" & `name` & "`."
        doAssert ("`" & $m.toMultivector & "`") in message_stop,
          `message` & message_stop & "` for `" & $m.toMultivector & "`."
      `held`.inc


macro holdRuns(held: var int): untyped =
  ## Hold whole partner to run mixed-grade operand with no stop.
  ##   Hold typed partner likewise, at each named type of several grades.
  ##   Count each type held.
  result = newStmtList()
  for name in @["Multivector"] & @NAMES_GRADES_SEVERAL:
    let
      kind = ident(name)
      message = &"Partner must check no grade without assertions at `{name}`; stopped on `"
    result.add quote do:
      for _ in 1..SAMPLES:
        let
          m = sampleMixed(`kind`)
          message_stop = messageStop(m)
        doAssert message_stop.len == 0, `message` & message_stop & "`."
      `held`.inc



#[ Program ]#

proc main(): int =
  ## Hold partner to its definition on seeded samples of every grade.
  ##   Then hold typed forms at each named type.
  ##   Then hold stops on mixed grade under assertions, or runs of it without.
  ##   Exit zero.
  randomize(SEED)
  for grade in Grade.low..Grade.high:
    let sign = float(-1^(int(grade) + 1))
    for _ in 1..SAMPLES:
      let m = sample(grade)
      doAssert ⊛m =~ ((sign * ⊡(☆m)) ∨ ⊟m),
        &"Partner must equal its definition; got `{⊛m}` for `{m}`."
  var held_forms, held_mixed = 0
  holdForms(held_forms)
  doAssert held_forms == COUNT_TYPES_FORMS,
    &"Typed laws must hold at each named type; got `{held_forms}` types."
  when compileOption("assertions"):
    holdStops(held_mixed)
    echo "partner-sign: typed forms hold at ", held_forms, " types, stops at ", held_mixed
  else:
    holdRuns(held_mixed)
    echo "partner-sign: typed forms hold at ", held_forms, " types, runs with no check at ",
      held_mixed
  doAssert held_mixed == COUNT_TYPES_MIXED,
    &"Mixed-grade laws must hold at each type of several grades; got `{held_mixed}` types."
  echo "partner-sign: laws hold at ", DIMENSIONS, "D, conformal ", IS_CONFORMAL
  0


when isMainModule:
  quit main()
