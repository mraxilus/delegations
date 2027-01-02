## Replicate laws of `pga_benchmark` under one algebra; stubs beside this file pick which.
##   Every stub names its algebra on its `matrix:` line, so `nim.cfg`'s default never
##   decides what ran. Library sources are read at compile time from Atlas checkout. So
##   catalogue is held to what library exports rather than to what this project remembers.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import std/[
  algorithm, compilesettings, importutils, json, macros, math, options, os, osproc, random,
  sequtils, strutils, tables, unittest,
]
from std/unicode import runeLen

import tallier except Gap, Row, Tally  # Names of `gaps.nim`, `rows.nim` and `trace.nim` win.

import ../src/pga_benchmark
import ../src/pga_benchmark/[
  bound, cells, changes, clock, definitions, dense, files, gaps, guard, head, inspector, markdown,
  measurements, model, notes, proposals, report, trace,
]
import ../src/pga_benchmark/pages/[
  completion, docket, evaluation, home, hops, layers, lineages, listing, proposal, render, rows,
  search, shell, worded, words,
]
from ../src/pga_benchmark/evaluations {.all.} import
  algebrasEvaluated, buildCosts, Candidate, checkClaims, chosen, clocksApart, compareNan,
  compileCost, CostBuild, digestEdits, ENTRY_LIBRARY, functionsChanged, PAIRS_STEADY, pairTimes,
  prepareBase, prepareCopy, readLibrary, Reason, RUNS_EVALUATION, termsSorted, Toolchain
from ../src/pga_benchmark/batches {.all.} import
  BATCHES, isCountingProved, LUT_ROUTINE_BY_ROUND, nodeFigure, nodeMeasurand, Round, runBatches,
  SUM_ROUND, TALLY_ROUNDS
from ../src/pga_benchmark/catalogue {.all.} import isTypingSound
from ../src/pga_benchmark/clock {.all.} import
  CLOCK_RESTED, CYCLES_MULTIPLY, READINGS_LEAST, READINGS_MOST, rest, STEPS_CHAIN
from ../src/pga_benchmark/inspect {.all.} import
  keyLibrary, keyReference, keyedCatalogue, stemLibrary
from ../src/pga_benchmark/inspector {.all.} import countsFolded, DEPTH_CALLS_MOST
from ../src/pga_benchmark/machine import entries
from ../src/pga_benchmark/measurements {.all.} as twins import nil
from ../src/pga_benchmark/pages/layers {.all.} import
  COUNT_LANES, crossingsShown, entriesColumns, GUTTER, heightCard, heightHeadBand,
  heightHeadColumn, Held, initLayers, INSET_CARD, INSET_CHIP, INSET_PAGE, LaidBands, laidBands,
  LaidColumns, laidColumns, linesWrapped, ordersColumns, overlaps, picks, Piece, piecesBands,
  piecesColumns, ranksEntry, Side, stackDefault, stacksFitting, straights, WIDTH_LETTER_CHIP,
  WIDTH_LETTER_HEAD, WIDTH_LETTER_NAME
from ../src/pga_benchmark/unitized import nil


template suiteInProc(name: static string, body: untyped) =
  ## Run suite in proc of its own, so C of each suite is function of its own.
  ##   `suite` writes each test into function that runs module. That one function of every test
  ##     took gcc 31 s and count of its multiplies 51 s at rga4d. Measured on 2026-10-19.
  proc run() {.gensym.} =
    ## Run body as suite inside function of its own.
    suite name:
      body
  run()


const  # Name library checkout and sources suites read, and floors that laws hold.
  LIBRARY =
    "../dependencies/replications.mraxilus.gitlab.com/lengyel/projective_geometric_algebra_illuminated"
    ## Locate library checkout Atlas restores, relative to this file.
  SOURCE_UMBRELLA = staticRead(LIBRARY & "/pga.nim")
    ## Read library umbrella, which holds named aliases.
  FLOOR_FUNCTIONS_REFERENCE =
    when DIMENSIONS == 4 and IS_RIGID: 73
    elif DIMENSIONS == 5 and IS_CONFORMAL: 84
    elif DIMENSIONS == 3 and IS_RIGID: 50
    elif DIMENSIONS == 4 and IS_CONFORMAL: 66
    else: 1
    ## Bound count of reference functions own nimcache holds at pin, which optimality law must read.
    ##   Fewer means guard skips one, or reference turned template; either moves floor by choice.
  FLOOR_TYPES_SIZED = 50  ## Bound least types that reader of C sizes in two files of this build.
  FLOOR_ROWS_BOUND =
    when DIMENSIONS == 4 and IS_RIGID: 107
    elif DIMENSIONS == 5 and IS_CONFORMAL: 130
    elif DIMENSIONS == 3 and IS_RIGID: 39
    elif DIMENSIONS == 4 and IS_CONFORMAL: 46
    else: 1
    ## Bound count of measurands with derived bound and emitted function at pin.
    ##   Soundness law must read that many.
  FLOOR_OBJECTS_REAL = 4
    ## Bound count of objects of each radius row whose square is not negative.
    ##   Root on 𝟙 of such object equals library's.
    ##   Fewest at pin is round point at cga5d, 10 of 64.
  FLOOR_OBJECTS_IMAGINARY = 4
    ## Bound count of objects of each radius row whose square is negative.
    ##   Reference roots negation of such square on 𝟏.
    ##   Fewest at pin is sphere at cga5d, 5 of 64.
  SOURCE_OPERATORS = staticRead(LIBRARY & "/pga/operators.nim")
    ## Read library operators, generated and hand-written.
  SOURCE_MULTIVECTORS = staticRead(LIBRARY & "/pga/multivectors.nim")
    ## Read library arithmetic and accessors.
  SOURCES_REFERENCE = [
    ("reference/rigid2", staticRead("../src/pga_benchmark/reference/rigid2.nim")),
    ("reference/rigid3", staticRead("../src/pga_benchmark/reference/rigid3.nim")),
    ("reference/conformal2", staticRead("../src/pga_benchmark/reference/conformal2.nim")),
    ("reference/conformal3", staticRead("../src/pga_benchmark/reference/conformal3.nim")),
  ]
    ## Read typed reference modules by tail of module path, whose docs state counts of each form.
  SYMBOLS_EXCLUDED = ["==", "=~", "$", "*"]
    ## List exported symbols catalogue leaves out on purpose.
    ##   Poisoned equality, approximate comparison and display are predicates or text.
    ##   `*` is template forwarding to scalar `∧`, which catalogue measures once as `scale`.


macro defineChecksCompile(measurands: static seq[Measurand]): untyped =
  ## Define one `check compiles(expression)` per measurand, with `m` and `n` bound by operand kind.
  ##   Kinds without typed reference yet bind to library's own multivector.
  result = newStmtList()
  let (m, n) = (ident"m", ident"n")  # plain idents, so expression's own `m` and `n` bind
  for p in measurands:
    let
      expression = parseExpr(p.expression)
      kind_m = if p.operands[0] == Kind.Scalar: ident"float" else: ident"Multivector"
      kind_n = if p.operands[1] == Kind.Scalar: ident"float" else: ident"Multivector"
      id = newLit(p.id)
    result.add quote do:
      block:
        var
          `m` {.used.}: `kind_m`  # Read by `expression` of measurand.
          `n` {.used.}: `kind_n`  # Read by `expression` of binary measurand; unary leaves it.
        check compiles(`expression`)  # expression of `id` parses and resolves against library
        check `id`.len > 0  # id names gap


func isCitedUnder(cite, section: string): bool =
  ## Decide whether cite falls under section: chapter `2.` holds its equations, page holds itself.
  cite == section or (section.endsWith(".") and cite.startsWith(section))


proc emitTestsReference(measurands: seq[Measurand], section: string): NimNode {.compileTime.} =
  ## Build one test per typed measurand cited under section, holding library to reference.
  ##   Operands pair pool element i with element j = (7i + 3) mod OBJECTS, so pairs vary.
  result = newStmtList()
  let
    (m, n) = (ident"m", ident"n")  # plain idents, so expression and reference bind them
    (expected, got, index) = (ident"expected", ident"got", ident"i")  # shared with radius check
    (count_real, count_imaginary) = (ident"count_real", ident"count_imaginary")  # radius alone
  for p in measurands:
    if p.reference.len == 0 or not p.cite.isCitedUnder(section): continue
    let
      expression = parseExpr(p.expression)
      reference = parseExpr(p.reference)
      m_library = parseExpr(namePoolLibrary(p.operands[0], p.grade, 0 in p.typed))
      n_library = parseExpr(namePoolLibrary(p.operands[1], p.grade, 1 in p.typed))
      m_reference = parseExpr(namePoolReference(p.operands[0]))
      n_reference = parseExpr(namePoolReference(p.operands[1]))
      name = newLit(p.id & "  # " & p.cite)
      #  Hold library to reference on images; radius row holds each sign of square on its own.
      #    Library roots 𝟙 alone, so its root of negative square reads NaN. Reference roots
      #    negation on 𝟏, which squares back under ⟇ as 𝟏 ⟇ 𝟏 = -𝟙.
      square = newCall(ident"|⊘²", newTree(nnkBracketExpr, m_library, index))
      check_pair =
        if p.symbol == "|⊘":
          quote do:
            let square_library = widen(`square`)
            check `expected` ⟇ `expected` =~ square_library  # 4.45, root squares back to 𝐦∘𝐦
            if square_library[Basis.scalarAnti] >= 0.0:
              check widen(`got`) =~ `expected`  # 4.45, real object: both root 𝐦∘𝐦 on 𝟙
              inc `count_real`
            else:
              check `expected`[Basis.scalar] >= 0.0  # 4.45, imaginary: principal root on 𝟏
              var rest_library = widen(`got`)  # Every element but antiscalar, which reads NaN.
              check rest_library[Basis.scalarAnti].isNaN  # 4.45, imaginary: library roots 𝟙, gap
              rest_library[Basis.scalarAnti] = 0.0
              check rest_library =~ default(Multivector)  # library writes no other element
              inc `count_imaginary`
        else:
          quote do:
            check widen(`got`) =~ `expected`  # library on images equals reference embedded
      #  Hold radius row to floor of each sign, so pool of one sign alone fails it.
      check_floor =
        if p.symbol == "|⊘":
          quote do:
            check `count_real` >= FLOOR_OBJECTS_REAL  # real roots equal library's
            check `count_imaginary` >= FLOOR_OBJECTS_IMAGINARY  # imaginary roots square back
        else: newEmptyNode()
    result.add quote do:
      test `name`:
        var `count_real` {.used.}, `count_imaginary` {.used.} = 0  # Read by radius row alone.
        for `index` in 0..<OBJECTS:
          let
            j = (`index` * 7 + 3) mod OBJECTS
            `expected` = block:
              let
                `m` {.used.} = `m_reference`[`index`]  # Read by `reference`.
                `n` {.used.} = `n_reference`[j]  # Read by binary `reference`; unary leaves it.
              widen(`reference`)
            `got` = block:
              let
                `m` {.used.} = `m_library`[`index`]  # Read by `expression`.
                `n` {.used.} = `n_library`[j]  # Read by binary `expression`; unary leaves it.
              `expression`
          `check_pair`
        `check_floor`


proc emitTestSkipped(): NimNode {.compileTime.} =
  ## Build placeholder test that skips where algebra carries no typed reference (Article IX.9).
  quote do:
    test "typed reference, which this algebra lacks":
      skip()


macro checkReferences(measurands: static seq[Measurand], section: static string): untyped =
  ## Emit tests of typed measurands cited under section, or one skipped test where none is.
  result = emitTestsReference(measurands, section)
  if result.len == 0: result.add emitTestSkipped()


macro checkReferencesWiki(measurands: static seq[Measurand]): untyped =
  ## Emit one suite per wiki page typed measurands cite, named `Wiki: <page>`.
  ##   Pages are those of rigidgeometricalgebra.org or conformalgeometricalgebra.org, by algebra.
  ##   One suite of one skipped test stands where algebra carries no typed reference.
  result = newStmtList()
  var pages: seq[string]
  for p in measurands:
    if p.reference.len > 0 and p.cite.startsWith("wiki:") and p.cite notin pages:
      pages.add p.cite
  for page in pages:
    let
      name = newLit("Wiki: " & page["wiki:".len .. ^1].replace('_', ' '))
      tests = emitTestsReference(measurands, page)
    result.add quote do:
      suite `name`:
        `tests`
  if pages.len == 0:
    let tests = emitTestSkipped()
    result.add quote do:
      suite "Wiki":
        `tests`


macro checkTransformsAnyNorm(measurands: static seq[Measurand]): untyped =
  ## Emit suite holding each motor transform of typed reference to library at motor scaled by 2.
  ##   Scaled motor has norm 2, so transform taking motor as unit misses factor 4 of operation.
  ##   One skipped test stands where algebra carries no transform.
  var tests = newStmtList()
  let (m, n) = (ident"m", ident"n")  # plain idents, so expression and reference bind them
  for p in measurands:
    if not p.reference.startsWith("transform("): continue
    let
      expression = parseExpr(p.expression)
      reference = parseExpr(p.reference)
      m_library = parseExpr(namePoolLibrary(p.operands[0], p.grade, 0 in p.typed))
      n_library = parseExpr(namePoolLibrary(p.operands[1], p.grade, 1 in p.typed))
      m_reference = parseExpr(namePoolReference(p.operands[0]))
      n_reference = parseExpr(namePoolReference(p.operands[1]))
      name = newLit(p.id & " at motor scaled by 2  # " & p.cite)
    tests.add quote do:
      test `name`:
        for i in 0..<OBJECTS:
          let
            j = (i * 7 + 3) mod OBJECTS
            expected = block:
              let
                `m` = `m_reference`[i]
                `n` = toMotor(2.0 * widen(`n_reference`[j]))
              widen(`reference`)
            got = block:
              let
                `m` = `m_library`[i]
                `n` = 2.0 * `n_library`[j]
              `expression`
          check widen(got) =~ expected  # library and reference agree at motor of norm 2
  if tests.len == 0: tests.add emitTestSkipped()
  result = quote do:
    suiteInProc "Reference: Motor of any norm":
      `tests`


func isNear[B: static Bases](got, expected: MultivectorOf[B]): bool =
  ## Decide whether two multivectors over one set of bases agree, as library's comparison decides.
  got =~ expected


func isNear(got, expected: float): bool =
  ## Decide whether two scalars agree within library's tolerance.
  abs(got - expected) <= TOLERANCE_ABS * max(1.0, max(abs(got), abs(expected)))


func isNear[T: object](got, expected: T): bool =
  ## Decide whether every field of two objects of one type agrees within library's tolerance.
  result = true
  for field_got, field_expected in fields(got, expected):
    result = result and isNear(field_got, field_expected)


macro checkFormsDense(measurands: static seq[Measurand]): untyped =
  ## Emit one test per general measurand holding its dense form to library expression.
  ##   Operands pair pool element i with element j = (7i + 3) mod OBJECTS, as chapters do. NaN
  ##   where library returns NaN is equality too, since conformal norms return it.
  result = newStmtList()
  let (m, n) = (ident"m", ident"n")  # plain idents, so expression and dense form bind them
  for p in measurands:
    if p.reference.len > 0: continue
    let
      expression = parseExpr(p.expression)
      dense =
        if p.arity == 2: newCall(ident(p.nameDense), m, n)
        else: newCall(ident(p.nameDense), m)
      pool_m = parseExpr(namePoolLibrary(p.operands[0], p.grade, 0 in p.typed))
      pool_n = parseExpr(namePoolLibrary(p.operands[1], p.grade, 1 in p.typed))
      name = newLit(p.id)
    result.add quote do:
      test `name`:
        for i in 0..<OBJECTS:
          let
            j = (i * 7 + 3) mod OBJECTS
            (expected, got) = block:
              let
                `m` {.used.} = `pool_m`[i]  # Read by `expression` and `dense`.
                `n` {.used.} = `pool_n`[j]  # Read by binary `expression` and `dense` alone.
              (`expression`, `dense`)
          check isAnyNan(got) == isAnyNan(expected)  # NaN exactly where library returns it
          if not isAnyNan(expected): check isNear(got, expected)  # dense form equals library


fillPools(0)



suiteInProc "Internal: Configuration":
  test "stub matrix names algebra umbrella reports":
    check DIMENSIONS in 2..6  # library's own bound
    when DIMENSIONS == 4 and IS_RIGID:
      check NAME_ALGEBRA == "rga4d"  # 3D Euclidean rigid, default of `nim.cfg`
    when DIMENSIONS == 5 and IS_CONFORMAL:
      check NAME_ALGEBRA == "cga5d"  # 3D Euclidean conformal
    when DIMENSIONS == 3 and IS_RIGID:
      check NAME_ALGEBRA == "rga3d"  # 2D Euclidean rigid
    when DIMENSIONS == 4 and IS_CONFORMAL:
      check NAME_ALGEBRA == "cga4d"  # 2D Euclidean conformal



suiteInProc "Internal: Surface":
  test "symbols are read under gate of their algebra":
    const fixture = """
defineOperator(
  symbols = "∧",
  docs = "x",
)
when IS_RIGID:
  defineOperator(
    symbols = "∩",
  )
  func `∪`*(m: Multivector): Multivector = m
else:
  defineOperator(
    symbols = "■",
  )
when IS_CONFORMAL:
  func `⊟`*(m: Multivector): Multivector = m
func `|`*(m: Multivector): Multivector =
  when IS_RIGID:
    result = m
  else:
    result = m
template `^`*(m: Multivector): Multivector = m
# symbols = "∨∧★∘" stays comment
"""
    check symbolsIn(fixture, is_conformal = false) == @["∧", "∩", "∪", "|", "^"]  # rigid gate
    check symbolsIn(fixture, is_conformal = true) == @["∧", "■", "⊟", "|", "^"]  # else gate


  test "aliases are exported plain funcs under gate of their algebra":
    const fixture = """
func selectGrade*(m: Multivector, g: Grade): Multivector {.inline.} = m{g}
when IS_RIGID:
  func bulk*(m: Multivector): Multivector {.inline.} = ∙ m
when IS_CONFORMAL:
  func bulkFlat*(m: Multivector): Multivector {.inline.} = ■ m
func add*(m, n: Multivector): Multivector {.inline.} = m + n
func add*(m: Multivector, s: float): Multivector {.inline.} = s + m
func `∧`*(s: float, m: Multivector): Multivector = m
func hidden(m: Multivector): Multivector = m
"""
    check aliasesIn(fixture, is_conformal = false) == @["selectGrade", "bulk", "add"]  # rigid
    check aliasesIn(fixture, is_conformal = true) == @["selectGrade", "bulkFlat", "add"]  # cga



suiteInProc "Internal: Catalogue":
  test "ids are unique":
    let ids = ids(CATALOGUE) & ids(MISSING)
    check ids.deduplicate.len == ids.len  # one gap per operation


  test "every typed cite falls under chapter 2 or wiki page, so one suite holds it":
    for p in CATALOGUE:
      if p.reference.len == 0: continue
      check p.cite.startsWith("2.") or p.cite.startsWith("wiki:")  # no cite left unheld


  test "every expression compiles against library":
    defineChecksCompile(CATALOGUE)


  test "symbols match every operator library exports":
    let exported = (
      symbolsIn(SOURCE_OPERATORS, IS_CONFORMAL) & symbolsIn(SOURCE_MULTIVECTORS, IS_CONFORMAL)
    ).filterIt(it notin SYMBOLS_EXCLUDED).deduplicate
    check symbols(CATALOGUE).sorted == exported.sorted  # no exported operator unmeasured


  test "inlined names every symbol library spells as template over field read":
    for symbol in INLINED:
      let head = "template `" & symbol & "`*[B: static Bases](m: MultivectorOf[B], b: Basis): "
      check head & "Coefficient =" in SOURCE_MULTIVECTORS  # template, so C carries no function
      check "m.elements[index[B](b)]" in SOURCE_MULTIVECTORS  # body is field read alone


  test "templates name every symbol library spells over another":
    for (symbol, target) in TEMPLATES:
      let line = "template `" & symbol & "`*(m: Multivector): Multivector = " & target & "m"
      check line in SOURCE_OPERATORS  # one-line template, target's function is what C holds


  test "transform spells its operator where library declares one, else chain":
    for p in CATALOGUE:
      if not p.id.startsWith("transform_"): continue
      when declared(`⟇⟇~∘`):
        check p.expression == "(m ⟇⟇~∘ n)" and p.headEmitted == "⟇⟇~∘"  # one function to count
      else:
        check p.expression == "((n ⟇ m) ⟇ (~∘ n))" and p.headEmitted == ""  # chain, as D08 names


  test "catalogue may type motor of transform alone, and its build stops else":
    when compiles(Kind.Motor):
      for p in CATALOGUE:
        checkpoint p.id
        var (bare, marked) = (p, p)
        bare.typed = {}
        marked.typed = {1}
        check bare.isTypingSound
        let is_transform = p.id.startsWith("transform_") and p.operands[1] == Kind.Motor
        check marked.isTypingSound == is_transform
    else:
      skip()  # algebra holds no motor


  test "aliases match every name library's umbrella exports":
    let
      exported = aliasesIn(SOURCE_UMBRELLA, IS_CONFORMAL)
      catalogued = (aliases(CATALOGUE) & aliases(MISSING)).deduplicate
    check catalogued.sorted == exported.sorted  # missing ones counted as gaps, not forgotten



suiteInProc "Chapter 2":
  checkReferences(CATALOGUE, "2.")

  test "unitize of point with negative weight keeps its sign  # 2.89":
    when declared(POOL_POINT):
      for p in POOL_POINT:
        var reversed = p
        reversed.w = -p.w  # weight below zero, as meet of operands in reverse order gives
        check widen(unitize(reversed)) =~ ^widen(reversed)  # 2.89, as library unitizes
        check unitize(reversed).w < 0.0  # 2.89, sign of weight kept
    else:
      skip()  # conformal algebras hold no typed point


checkReferencesWiki(CATALOGUE)



suiteInProc "Wiki: Center norm":
  test "center norm of each round object is root of its round bulk and flat weight  # 4.43":
    # Library declares `|⊙` as error, so law holds reference to two norms library does spell.
    when declared(POOL_POINTROUND):
      template holdCenter(pool: untyped) =
        ## Hold squared and root center norm of each object of pool to ‖𝐮‖∙² + ‖𝐮‖□².
        for u in pool:
          let
            𝐮 = widen(u)
            square = (`|∙²`𝐮)[Basis.scalar] + (`|□²`𝐮)[Basis.scalarAnti]
          check normCenterSquared(u).isNear(square)  # 4.43
          check normCenter(u).isNear(sqrt(square))  # 4.43

      holdCenter(POOL_POINTROUND)
      holdCenter(POOL_DIPOLE)
      holdCenter(POOL_CIRCLE)
      when declared(POOL_SPHERE): holdCenter(POOL_SPHERE)
    else:
      skip()  # rigid algebras hold no round object
checkTransformsAnyNorm(CATALOGUE)



suiteInProc "Internal: Dense forms":
  checkFormsDense(CATALOGUE)



suiteInProc "Internal: Measurements":
  test "typed pool holds part of even antigrade of each widened motor, which holds nothing else":
    # Law: library reads motor of transform at its own type where it can. So typed image must
    #   lose no coefficient of widened one. Motor is motion operator, of even antigrade alone.
    when declared(POOL_MOTOR_TYPED):
      for i in 0..<OBJECTS:
        for b in Basis:
          if b in BASES_MOTOR: check POOL_MOTOR_TYPED[i][b] == POOL_MOTOR_WIDENED[i][b]
          else: check POOL_MOTOR_WIDENED[i][b] == 0.0
    else:
      skip()  # algebra holds no typed motor

  test "operand read at its type takes typed pool, and widened one else":
    when declared(POOL_MOTOR_TYPED):
      check static(namePoolLibrary(Kind.Motor, none(int), is_typed = true)) == "POOL_MOTOR_TYPED"
      check static(namePoolLibrary(Kind.Motor, none(int))) == "POOL_MOTOR_WIDENED"
      check not compiles(static(namePoolLibrary(Kind.Point, none(int), is_typed = true)))  # none
    check static(namePoolLibrary(Kind.General, none(int), is_typed = true)) == "POOL_GENERAL"
    for p in CATALOGUE:
      checkpoint p.id
      when declared(POOL_MOTOR_TYPED):  # motor of transform alone reads at its type
        check p.typed.card == 0 or (p.typed == {1} and p.operands[1] == Kind.Motor)
      else:
        check p.typed.card == 0

  test "every pool starts at start of page, and results start half page on":
    # Pool off line puts 128-byte multivector across three lines, not two. It puts typed object
    #   across lines in other patterns. So library and reference read different layouts.
    # Distance of results from operands moved time of one build from run to run (`Results`).
    template heldToPage(pool: untyped) =
      ## Hold pool to start at start of page.
      checkpoint astToStr(pool) & " starts at " & $(cast[int](addr pool[0]) mod BYTES_PAGE)
      check cast[int](addr pool[0]) mod BYTES_PAGE == 0  # first object starts page
    var
      scalars {.noinit.}: Results[float]
      odd {.noinit.}: byte  # Moves stack, so next one starts on page by its type alone.
      whole {.noinit.}: Results[Multivector]
    checkpoint $cast[uint](addr odd)
    check cast[int](addr scalars.elements) mod BYTES_PAGE == BYTES_PAGE div 2  # narrowest result
    check cast[int](addr whole.elements) mod BYTES_PAGE == BYTES_PAGE div 2  # widest result
    heldToPage(POOL_GENERAL)
    heldToPage(POOL_GRADED[0])
    heldToPage(POOL_SCALAR)
    when declared(POOL_POINT):
      heldToPage(POOL_POINT)
      heldToPage(POOL_LINE)
      heldToPage(POOL_MOTOR)
      heldToPage(POOL_POINT_WIDENED)
      heldToPage(POOL_LINE_WIDENED)
      heldToPage(POOL_MOTOR_WIDENED)
      heldToPage(POOL_MOTOR_TYPED)
    when declared(POOL_PLANE):
      heldToPage(POOL_PLANE)
      heldToPage(POOL_PLANE_WIDENED)
    when declared(POOL_POINTROUND):
      heldToPage(POOL_POINTROUND)
      heldToPage(POOL_DIPOLE)
      heldToPage(POOL_CIRCLE)
      heldToPage(POOL_POINTROUND_WIDENED)
      heldToPage(POOL_DIPOLE_WIDENED)
      heldToPage(POOL_CIRCLE_WIDENED)
    when declared(POOL_SPHERE):
      heldToPage(POOL_SPHERE)
      heldToPage(POOL_SPHERE_WIDENED)
    when declared(POOL_POINTFLAT):
      heldToPage(POOL_POINTFLAT)
      heldToPage(POOL_LINEFLAT)
      heldToPage(POOL_POINTFLAT_WIDENED)
      heldToPage(POOL_LINEFLAT_WIDENED)
    when declared(POOL_PLANEFLAT):
      heldToPage(POOL_PLANEFLAT)
      heldToPage(POOL_PLANEFLAT_WIDENED)


  test "summarise reads median and minimum per object":
    check summarise([300.0, 100, 200], 100) == (median: 2.0, minimum: 1.0)  # odd count
    check summarise([400.0, 100, 300, 200], 100) == (median: 2.5, minimum: 1.0)  # even count


  test "time of same cycles reads same at every clock, and as wall time at clock of times":
    for clock in [2.0, 3.58, 3.88, CLOCK_TIMES]:
      let cycles = 1000.0
      check abs(nsSteady(cycles / clock, clock) - cycles / CLOCK_TIMES) < 1e-9  # clock drops out
    check nsSteady(250.0, CLOCK_TIMES) == 250.0  # nothing to restate


  test "core rests until clock is back, and as long as it may where clock never comes":
    proc scripted(clocks: seq[float]): proc (): float =
      ## Read clocks given in turn, then last one for ever.
      var index = -1
      result = proc (): float =
        index = min(index + 1, clocks.high)
        clocks[index]

    const (high, low) = (3.88, 3.58)
    var clock_rested = Inf
    check rest(scripted(@[high]), clock_rested) == READINGS_MOST  # first rest finds clock of host
    check clock_rested == high
    for (clocks, count, clock) in [
      (@[high], READINGS_LEAST, high),  # light loop came before
      (low.repeat(50) & high, 50 + READINGS_LEAST, high),  # heavy loop came before
      (high.repeat(40) & @[0.9, high], READINGS_LEAST, high),  # one low reading is interrupt
      (high.repeat(40) & @[low, low, high], 42 + READINGS_LEAST, high),  # clock fell late
      (@[high * 0.99], READINGS_LEAST, high),  # clock moved within bound, and no rest follows it
      (@[high + 0.1], READINGS_LEAST, high + 0.1),  # host raised clock
      (@[high], READINGS_MOST, high),  # and lowered it again
    ]:
      checkpoint $clocks.len & " readings given"
      check rest(scripted(clocks), clock_rested) == count
      check clock_rested == clock
    check rest(scripted(3.7.repeat(READINGS_LEAST) & low), clock_rested) == READINGS_MOST
    check clock_rested == low  # host lowered clock for long, and last readings give it
    check rest(scripted(@[low]), clock_rested) == READINGS_LEAST
    check rest(scripted(@[high]), clock_rested) == READINGS_LEAST
    check clock_rested == high  # clock came back, so next rest waits for it again


  test "longest rest outlasts low clock, and least one shows that none is on its way":
    # Window of low clock and time to lower it were measured 2027-01-01, on `linux amd64, 4 cores`.
    const
      ms_reading = float(STEPS_CHAIN * CYCLES_MULTIPLY) / 4.08e6  # at highest clock of that host
      (ms_window, ms_lowering) = (4.2, 0.11)
    check float(READINGS_MOST - READINGS_LEAST) * ms_reading > ms_window
    check float(READINGS_LEAST) * ms_reading > 2.0 * ms_lowering
    CLOCK_RESTED = Inf
    restClock()  # real one ends, whatever clock it meets
    check CLOCK_RESTED < Inf  # and it read clock of this core


  test "clock of round is higher of readings beside it, so interrupt of one shortens no round":
    const
      readings = [3.9, 3.8, 0.4, 3.8, 3.6]  # Third one met interrupt.
      (ns, clocks) = roundsSteady([100.0, 200.0, 200.0, 100.0], readings)
    check clocks == [3.9, 3.8, 3.8, 3.8]  # low one serves no round
    for r, clock in clocks:
      check ns[r] == [100.0, 200.0, 200.0, 100.0][r].nsSteady(clock)  # each at clock of its own


  test "optional result folds its value, and none folds nothing and carries no NaN":
    # Law: change whose operation returns `Option` marks absence by none, never by NaN.
    var pair: MultivectorScalars
    pair[Basis.scalar] = 2.0
    pair[Basis.scalarAnti] = 3.0
    check fold(some(pair)) == fold(pair)  # value folded as plain result folds
    check fold(some(2.0)) == 2.0  # scalar value folded
    check fold(none(MultivectorScalars)) == 0.0  # none folds nothing
    check not isAnyNan(none(MultivectorScalars))  # none is absence, not NaN
    check not isAnyNan(some(pair))  # finite value carries no NaN
    pair[Basis.scalarAnti] = NaN
    check isAnyNan(some(pair))  # NaN inside value still counts


  test "timing instrument reads clock and records finite, ordered measurements of every measurand":
    # Instrument reads real clock, as Article IX.12 lets its test do; no limit on time decides.
    measureCatalogue()
    check SINK != 0.0  # results folded, none dead
    for index, measurand in CATALOGUE:
      let measurement = MEASUREMENTS[Implementation.Library][index]
      check measurement.is_measured  # library implementation always has expression
      check measurement.ns_min <= measurement.ns_median  # minimum bounds median
      check MEASUREMENTS[Implementation.Reference][index].is_measured ==
          (measurand.reference.len > 0)  # reference implementation present where written
      check MEASUREMENTS[Implementation.Dense][index].is_measured ==
          (measurand.reference.len == 0)  # dense form present on every general measurand
    check MEASUREMENTS[Implementation.Library].anyIt(it.ns_median > 0.0)  # time was read
    check MEASUREMENTS[Implementation.Library].allIt(it.clock > 0.0)  # clock was read beside each


  test "runs combine to median of run medians, least minimum, and each run's median":
    func run(library, reference, clock_read: float): JsonNode =
      ## Build one run's document: one measurand, both implementations.
      %*{"taken": {"date": "2026-09-30", "clock_read": clock_read}, "measurands": {"wedge": {
        "library": {
          "ns_median": library, "ns_min": library - 1.0, "clock": clock_read, "share_nan": 0.0
        },
        "reference": {"ns_median": reference, "ns_min": reference - 1.0, "share_nan": 0.0}}}}
    let
      combined = combineRuns([run(12.0, 4.0, 3.6), run(10.0, 5.0, 3.9), run(11.0, 3.0, 3.8)])
      library = combined{"measurands", "wedge", "library"}
    check combined{"taken", "runs"}.getInt == 3  # run count recorded
    check combined{"taken", "clock_read"}.getFloat == 3.8  # median clock, and not first run's
    check library{"ns_median"}.getFloat == 11.0 and library{"ns_min"}.getFloat == 9.0  # combined
    check library{"ns_runs"} == %*[12.0, 10.0, 11.0]  # run order kept, pairs with reference
    check library{"clock_runs"} == %*[3.6, 3.9, 3.8] and not library.hasKey("clock")  # in order
    check combined{"measurands", "wedge", "reference", "ns_runs"} == %*[4.0, 5.0, 3.0]  # paired
    check median([4.0, 1.0, 3.0, 2.0]) == 2.5  # even count, mean of middle two


  test "machine names processor by model name, family and model of first block of cpuinfo":
    let cpuinfo = "processor\t: 0\nvendor_id\t: GenuineIntel\ncpu family\t: 6\n" &
      "model\t\t: 173\nmodel name\t: Intel(R) Xeon(R) Processor @ 2.30GHz\n\n" &
      "processor\t: 1\nmodel\t\t: 85\n"
    check processor(cpuinfo) ==
      "Intel(R) Xeon(R) Processor @ 2.30GHz, family 6 model 173"  # second block left alone
    check processor("") == PROCESSOR_UNRECORDED  # host that describes none
    check processor("processor\t: 0\nCPU part\t: 0xd0c\n") ==
      PROCESSOR_UNRECORDED  # block that names no model
    check machineNow().startsWith(hostOS & " " & hostCPU & ", ")  # stamp of this host



suiteInProc "Internal: Allocation":
  test "allocation gauge is live under this build":
    let before = getAllocStats()
    var control = newSeq[float](8)
    control[0] = 1.0
    let after = getAllocStats()
    check countAllocations(after - before) > 0  # positive control: counter moved
    check control[0] == 1.0  # control kept alive


  test "no measurand allocates in any implementation":
    measureCatalogue()
    for index, measurand in CATALOGUE:
      for it in Implementation:
        let measurement = MEASUREMENTS[it][index]
        if measurement.is_measured:
          check measurement.allocations == 0  # heap untouched over every round



suiteInProc "Internal: Lower bound":
  test "derived counts reproduce what algebra demands":
    let m = Metric(dimensions: 4, is_conformal: false)
    check boundLower(Shape.Wedge, m, 2).multiplies == 81  # three states per dimension
    check boundLower(Shape.Wedge, m, 2).adds == 65  # one add per term past first of each sum
    check boundLower(Shape.Geometric, m, 2).multiplies == 192  # null vector drops one state
    check boundLower(Shape.FormScalar, m, 2).multiplies == 8  # blades carrying metric image
    check boundLower(Shape.ContractBulk, m, 2).multiplies == 54  # 2.119
    check boundLower(Shape.ContractWeight, m, 2).multiplies == 27  # 2.120
    check boundLower(Shape.ExpandBulk, m, 2).multiplies == 27  # wiki:Expansions
    check boundLower(Shape.ExpandWeight, m, 2).multiplies == 54  # wiki:Expansions
    check boundLower(Shape.Scale, m, 2).multiplies == 16  # every coefficient times one scalar
    check boundLower(Shape.Permutation, m, 1).multiplies == 0  # sign and reorder only
    check boundLower(Shape.ProductConstant, m, 1).multiplies == 0  # constant carries unit part


  test "unitize bound is norm, one reciprocal and one scale of each coefficient":
    let
      m = Metric(dimensions: 4, is_conformal: false)
      b = boundLower(Shape.Unitize, m, 1)
    check b.multiplies == 8 + 16  # squared norm, then every coefficient
    check b.divides == 1 and b.roots == 1  # one reciprocal over one root


  test "part norm counts blades of one part, and radius norm counts whole form":
    let
      rigid = Metric(dimensions: 4, is_conformal: false)
      conformal = Metric(dimensions: 5, is_conformal: true)
    check boundLower(Shape.NormPartSquared, rigid, 1).multiplies == 8  # 2.87, bulk of 16
    check boundLower(Shape.NormPartSquared, conformal, 1).multiplies == 8  # Table 4.12
    check boundLower(Shape.NormPart, conformal, 1).roots == 1  # Table 4.12, one root
    check boundLower(Shape.NormSquared, conformal, 1).multiplies == 32  # 4.45, whole antidot
    check boundLower(Shape.Unitize, conformal, 1).multiplies == 8 + 32  # Section 4.3


  test "compound product folds its maps into one table, and bound counts that table":
    let
      rigid = Metric(dimensions: 4, is_conformal: false)
      conformal = Metric(dimensions: 5, is_conformal: true)
    check boundLower(Shape.Support, rigid, 1).multiplies == 54  # wiki:Support
    check boundLower(Shape.SupportAnti, rigid, 1).multiplies == 54  # wiki:Support
    check boundLower(Shape.Center, conformal, 1).multiplies == 162  # wiki:Conformal
    check boundLower(Shape.Container, conformal, 1).multiplies == 162  # wiki:Conformal
    check not boundLower(Shape.Support, rigid, 1).is_chain  # one table, not step sum
    check boundLower(Shape.Support, rigid, 1).bytesMoved == 256  # operand read, result written
    check boundLower(Shape.JoinCarrier, conformal, 2).multiplies == 162  # wiki:Conformal
    let partner = [Shape.Permutation, Shape.Container, Shape.JoinCarrier]
    check boundLowerOfChain(partner, conformal, 1).multiplies == 324  # two folded tables
    check boundLowerOfChain(partner, conformal, 1).is_chain  # sum of steps stays estimate


  test "conformal metric is not singular, so every blade carries image":
    let
      rigid = Metric(dimensions: 4, is_conformal: false)
      conformal = Metric(dimensions: 5, is_conformal: true)
    check rigid.isNull(3) and not rigid.isNull(0)  # last vector of rigid squares to zero
    check not conformal.isNull(4)  # conformal pairs last two off diagonal
    check conformal.termsFormScalar == 32 and rigid.termsFormScalar == 8  # every blade
    check boundLower(Shape.Geometric, conformal, 2).multiplies == 1024  # four states throughout


  test "conformal dual is signed permutation, so dual product keeps every cell of wedge":
    let conformal = Metric(dimensions: 5, is_conformal: true)
    for shape in [Shape.ContractBulk, Shape.ContractWeight, Shape.ExpandBulk,
                  Shape.ExpandWeight]:
      check boundLower(shape, conformal, 2).multiplies == 243  # every blade has image
      check boundLower(shape, conformal, 2).is_derived  # rule holds here too


  test "chain sums its steps, and step with no rule adds nothing":
    let
      rigid = Metric(dimensions: 4, is_conformal: false)
      conformal = Metric(dimensions: 5, is_conformal: true)
      projection = @[Shape.ExpandWeight, Shape.Wedge]
      b = boundLowerOfChain(projection, rigid, 2)
    check b.multiplies == 54 + 81  # dual product, then full product
    check b.is_chain and b.is_derived  # record marks estimate as estimate
    check b.bytesMoved == 128 * 3  # two read, one written, no intermediate
    # Conformal dual product keeps every cell of wedge, so chain is two full products.
    check boundLowerOfChain(projection, conformal, 2).multiplies == 486  # wiki:Expansions
    check boundLowerOfChain([Shape.Unknown], rigid, 1).is_derived == false  # no step, no claim


  test "bound moves operands read once and result written once":
    let m = Metric(dimensions: 4, is_conformal: false)
    check boundLower(Shape.Wedge, m, 2).bytesMoved == 128 * 3  # two read, one written
    check boundLower(Shape.Permutation, m, 1).bytesMoved == 128 * 2  # one read, one written
    check boundLower(Shape.Unknown, m, 2).bytesMoved == 0  # no rule, so no claim


const CACHE = querySetting(SingleValueSetting.nimcacheDir)
  ## Locate nimcache of this test binary, which inspector suites read back.
let INSPECTED = inspectCache(CACHE, STEMS_MULTIVECTOR)
  ## Read once: walking cache costs seconds, and two suites read same functions.



suiteInProc "Internal: Inspector":
  test "function that runs this module holds no suite, so gcc compiles each suite apart":
    # Case: each `suite` at module level wrote its tests into one C function, 8.1 MB at rga4d.
    #   It took gcc 31 s, measured 2026-10-19. With each suite in its own proc it holds 0.4 MB.
    var is_found = false
    for f in INSPECTED:
      if f.name == "NimMainModule":
        is_found = true
        check f.body.len < 2_000_000
    check is_found

  test "mangled names demangle to symbols":
    check demangle("XE2X88XA7__u0__OOZdependenciesZpgaZoperators") == "∧"  # non-ASCII bytes
    check demangle("barXE2X88X99__u0__pgaZoperators") == "|∙"  # special word then bytes
    check demangle("roofXE2X88X98__u0__pgaZoperators") == "^∘"  # roof is `^`
    check demangle("tildeXE2X88X98__u0__pgaZoperators") == "~∘"  # tilde is `~`
    check demangle("X7BX7D__u0__probes") == "{}"  # generic instantiated where used
    check demangle("X5BX5D__u1__pgaZmultivectors") == "[]"  # accessor
    check demangle("slash__u0__pgaZoperators") == "/"  # encoded head keeps its underscore
    check demangle("backslash__u0__pgaZoperators") == "\\"  # longest word first
    check demangle("minus__u1__pgaZmultivectors") == "-"  # ASCII operator alone
    check demangle("wedge_u0__referenceZrigid3") == "wedge"  # plain identifier
    check demangle("dualBulk_u1__referenceZrigid3") == "dualBulk"  # overload index stripped
    check demangle("nimZeroMem") == "nimZeroMem"  # no suffix at all
    check overloadIndex("X5BX5D__u1__pgaZmultivectors") == 1  # overload index read back
    check overloadIndex("wedge_u0__referenceZrigid3") == 0
    check overloadIndex("nimZeroMem") == -1  # none


  test "set of enum reads as its stem with no hash, so key holds on every machine":
    # Case: at 3d9696e, `index` formats `set[Basis]`, and key held mangled hash of set type.
    #   That hash differs between this machine and CI runner, so guard found 24 functions moved.
    const fixture = [
      "N_LIB_PRIVATE N_NIMCALL(NimStringV2, dollar___u0__OOZpgaZmultivectors)(" &
        "tySet_tyEnum_Basis__GwNZjTO9bxGEIf59by1p9aEeA x_p0) {",
      "}",
    ].join("\n")
    let found = functionsIn(fixture)
    check found.len == 1
    if found.len == 1:
      check found[0].parameters == @["set[Basis]"]

  test "library generic that timed calls instantiate is kept by its head, and helper there is not":
    # Case: under P04, sum, difference, negation and four projections are generic. Timed
    #   calls instantiate them first, so C names them after module `measurements`. Evaluations
    #   of P04, P09 and P10 at rga4d and cga5d read none of those seven.
    # Domain: each kind of module as `bench` builds it, and dense forms and timed calls as built
    #   from elsewhere. Each stands against head of catalogue and helper of bench. It goes
    #   through `keyedCatalogue`, which `inspect` writes its document by.
    const
      parameters = "(tyObject_Multivector__h* m_p0, tyObject_Multivector__h* n_p1, " &
        "tyObject_Multivector__h* Result) {"
      modules = [  # module suffix; kept with head; kept with helper's symbol
        ("OOZdependenciesZprojective_geometric_algebra_illuminatedZpgaZoperators", true, true),
        ("referenceZrigid3", true, true),
        ("dense", true, true),
        ("OOZsrcZpga95benchmarkZdense", true, true),  # dense form, built from elsewhere
        ("measurements", true, false),
        ("OOZsrcZpga95benchmarkZmeasurements", true, false),  # timed calls, as suites build them
        ("pools", false, false),  # other module of bench
        ("OOZpgaZoperators", false, false),  # library outside its checkout
      ]
      heads_mangled = ["plus__u0", "projectCentral_u0"]  # `+` encoded, and plain identifier
      helper_mangled = "fold_u0"  # helper of bench in `measurements`
    let heads = CATALOGUE.heads
    check "+" in heads and "projectCentral" in heads and "fold" notin heads
    var
      fixture: seq[string]
      expected: seq[string]
    for (module, is_kept_head, is_kept_helper) in modules:
      for (mangled, is_kept) in [(heads_mangled[0], is_kept_head),
          (heads_mangled[1], is_kept_head), (helper_mangled, is_kept_helper)]:
        let name = mangled & "__" & module
        fixture.add "static N_INLINE(void, " & name & ")" & parameters & "\n}"
        if is_kept: expected.add name
    let kept = keyedCatalogue(functionsIn(fixture.join("\n"))).mapIt(it[1].name)
    check kept.sorted == expected.sorted

  test "no helper of timed calls takes symbol of head, save generic at typed motor":
    # Law: each function of `measurements` here is helper of bench, save one instance. That is
    #   instance of library's generic that timed transform makes first at typed motor. Helper
    #   sharing head would join it.
    const count_timed_least = 1  # functions of timed calls law must read, so it is not vacuous
    let heads = CATALOGUE.heads
    var count_timed = 0
    for f in INSPECTED:
      if f.isTimed:
        inc count_timed
        checkpoint f.name
        check f.symbol notin heads or (f.symbol == "⟇⟇~∘" and STEM_MOTOR in f.parameters)
    check count_timed >= count_timed_least


  test "transform reads its motor at its type exactly where library takes that type":
    # Probe spelled here apart from catalogue's, so catalogue that types no motor fails.
    const is_typed_library =
      when IS_RIGID: compiles(default(Multivector) ⟇⟇~∘ default(MultivectorOf[BASES_MOTOR]))
      else: false
    var is_emitted = false  # instance at typed motor, which timed transform calls
    for f in INSPECTED:
      if f.symbol == "⟇⟇~∘" and STEM_MOTOR in f.parameters: is_emitted = true
    check is_emitted == is_typed_library
    let keys = keyedCatalogue(INSPECTED).mapIt(it[0])  # keys of document, as gap list joins them
    for p in CATALOGUE:
      if 1 in p.typed: check p.keyLibrary in keys
    for p in CATALOGUE:
      checkpoint p.id
      let
        is_transform = p.id.startsWith("transform_")
        expected: set[0..1] = (if is_typed_library and is_transform: {1} else: {})
      check p.typed == expected


  test "key of each typed reference names reference function baseline counts":
    # Found in `gaps.md` at `bd77447e`: `Antiscalar(normWeightSquared(m))` keyed as `Antiscalar()`.
    #   So row of each squared weight norm showed no count of its reference.
    # Test build names reference module apart from `bench`'s, so inspector keeps none of it from
    #   this cache. Law reads functions `baseline` counted instead, which gap list joins.
    const counted = staticRead("../baseline/static_" & NAME_ALGEBRA & ".json")
    if not CATALOGUE.anyIt(it.reference.len > 0):
      echo "    typed reference exists at rga3d, rga4d, cga4d and cga5d alone, so law skips (IX.9)"
      skip()
    else:
      let functions = parseJson(counted)["functions"]
      for p in CATALOGUE:
        if p.reference.len == 0: continue
        checkpoint p.id & ": " & p.reference
        check functions.hasKey(p.keyReference)


  test "typed stem is motor's alone, and a typed stem of any other kind fails":
    when compiles(Kind.Point):
      check stemLibrary(Kind.Motor, is_typed = true) == STEM_MOTOR
      expect AssertionDefect:
        discard stemLibrary(Kind.Point, is_typed = true)
    else:
      skip()  # algebra holds no typed kind


  test "functions are split and counted from fixture C":
    const
      multivector_mangled = "tyObject_Multivector__h"
      fixture = [
        "N_LIB_PRIVATE N_NIMCALL(void, XE2X88XA7__u0__OOZpgaZoperators)(" &
        multivector_mangled & "* m_p0, " & multivector_mangled & "* n_p1, " &
        multivector_mangled & "* Result) {",
        "\tNF* T1_;",
        "NF T2_;",
        multivector_mangled & " T3_;",
        "NIM_BOOL* nimErr_;",
        "{",
        "\t\tnimErr_ = nimErrorFlag();",
        "nimZeroMem(((void*) Result), sizeof(" & multivector_mangled & "));",
        "T2_ = X5BX5D__u1__OOZpgaZmultivectors(m_p0, ((tyEnum_Basis__h) 1));",
        "if (NIM_UNLIKELY((*nimErr_))) {",
        "\tgoto BeforeRet_;",
        "}",
        "(*T1_) = ((((NF) T2_) * ((NF) T2_)) + (((NF) T2_) * ((NF) T2_)));",
        "(*T1_) = (((NF) T2_) - ((NF) T2_));",
        "barXE2X88X99__u0__OOZpgaZoperators(m_p0, ((&T3_)));",
        "if (NIM_UNLIKELY((*nimErr_))) {",
        "\tgoto BeforeRet_;",
        "}",
        "}",
        "\tBeforeRet_: ;",
        "}",
        "",
        "static N_INLINE(NF, dot_u0__referenceZrigid3)(tyObject_Vector3__h* a_p0, " &
        "tyObject_Vector3__h* b_p1) {",
        "\tNF result;",
        "result = ((((NF) (*a_p0).x) * ((NF) (*b_p1).x)) + (((NF) (*a_p0).y) * ((NF) (*b_p1).y)));",
        "\treturn result;",
        "}",
        "",
        "N_LIB_PRIVATE N_NIMCALL(void, declared__u0__mod)(" &
        multivector_mangled & "* m_p0, " & multivector_mangled & "* Result);",
      ].join("\n") & "\n"
    let functions = functionsIn(fixture)
    check functions.len == 2  # declaration ending in `;` skipped
    check functions[0].symbol == "∧"  # head demangled
    check functions[0].parameters == @["Multivector", "Multivector"]  # stems in order
    check functions[0].stem_result == "Multivector" and not functions[0].is_inline  # via Result
    check functions[0].module == "OOZpgaZoperators"  # suffix after last `__`
    let c = count(functions[0].body)
    check c.multiplies == 2 and c.adds == 1 and c.subtractions == 1 and c.divides == 0  # as spelled
    check c.fills_zero == 1 and c.intermediates == 1 and c.checks == 2  # fills, locals, branches
    check c.calls == 1  # norm call counted, accessor read not
    check functions[1].symbol == "dot"  # second declaration
    check functions[1].parameters == @["Vector3", "Vector3"]  # both parameters
    check functions[1].stem_result == "float" and functions[1].is_inline  # via return type
    check count(functions[1].body).multiplies == 2  # inline body counted alike
    check functions[0].key == "∧(Multivector,Multivector)"  # key spells stems


  test "fold of callees counts what walk over every call counts, cycle of calls included":
    # Walk repeats callee for each call, so it took minutes over cache; here it stands as reference.
    const
      seed = 1978  # Any seed serves.
      count_graphs = 50
    var state = initRand(seed)

    func walked(
      name: string; own: Table[string, Counts]; sites: Table[string, CountTable[string]]; depth = 0
    ): Counts =
      ## Count function with each callee walked once per call, down to `DEPTH_CALLS_MOST` calls.
      if name notin own or depth > DEPTH_CALLS_MOST: return Counts()
      result = own[name]
      for callee, calls in sites[name]:
        if callee == name: continue
        for call in 1..calls: result = result + walked(callee, own, sites, depth + 1)

    for graph in 1..count_graphs:
      # Let `f1` call `f0` once, so walk ends soon, and each later one some before it.
      #   Every other graph has `f0` call `f1` back, so half hold cycle, and rest end early.
      var
        own: Table[string, Counts]
        sites: Table[string, CountTable[string]]
      for k in 0..5:
        let name = "f" & $k
        own[name] = Counts(multiplies: state.rand(9), intermediates: k, lines: state.rand(1..9))
        sites[name] = ["strange", name].toCountTable  # Neither absent callee nor own call counts.
        for callee in 0..<k: sites[name].inc("f" & $callee, if k == 1: 1 else: state.rand(2))
      if graph mod 2 == 0: sites["f0"].inc "f1"
      let folded = countsFolded(own, sites)
      for name in own.keys: check folded[name] == walked(name, own, sites)


  test "definition marked noinline reads as function":
    let functions = functionsIn(
      [
        "N_LIB_PRIVATE N_NOINLINE(void, measure0Library_u0__m)(void);",
        "N_LIB_PRIVATE N_NOINLINE(void, measure0Library_u0__m)(void) {",
        "\tT1_ = getMonoTime_u0__stdZmonotimes();",
        "}",
      ].join("\n") & "\n",
    )
    check functions.len == 1  # declaration skipped, definition read
    check functions[0].name == "measure0Library_u0__m" and not functions[0].is_inline  # head
    check "getMonoTime" in functions[0].body  # body runs to its closing brace


  test "instance of `MultivectorOf` reads as first type of its count, aligned or not":
    # Case: at 3d9696e, field of P05 and of P04 opens with `NIM_ALIGN(64)`, and instance kept
    #   its C name. So evaluation of P05 listed each of 38 functions at rga4d as gone and new.
    for field in ["tyArray__a elements;", "NIM_ALIGN(64) tyArray__a elements;"]:
      let functions = functionsIn(
        [
          "typedef NF tyArray__a[16];",
          "struct tyObject_MultivectorOf__h {",
          "\t" & field,
          "};",
          "N_LIB_PRIVATE N_NIMCALL(void, negate__u0__m)(tyObject_MultivectorOf__h* m_p0) {",
          "}",
        ].join("\n") & "\n",
        [(16, "Multivector")],
      )
      check functions.len == 1  # one definition read
      if functions.len == 1:
        check functions[0].parameters == @["Multivector"]  # named by count of its array
    let shared = functionsIn(  # two stems of one count: first names instance
      [
        "typedef NF tyArray__a[16];",
        "struct tyObject_MultivectorOf__h {",
        "\ttyArray__a elements;",
        "};",
        "N_LIB_PRIVATE N_NIMCALL(void, negate__u0__m)(tyObject_MultivectorOf__h* m_p0) {",
        "}",
      ].join("\n") & "\n",
      [(16, "Multivector"), (16, "Other")],
    )
    check shared.len == 1 and shared[0].parameters == @["Multivector"]


  test "fill counts bytes of type it names, and never width of result":
    # Case: `+` at rga4d fills set of its bases, 2 bytes, and read as fill of 128 (#2238).
    const
      fixture = [
        "typedef NU16 tySet_tyEnum_Basis__s;",
        "typedef NF tyArray__a[16];",
        "typedef NF tyArray__b[3];",
        "typedef struct tyObject_Opaque__o tyObject_Opaque__o;",
        "struct tyObject_MultivectorOf__h {",
        "\tNIM_ALIGN(16) tyArray__a elements;",
        "};",
        "struct tyObject_Padded__p {",
        "\tNIM_BOOL is_set;",
        "\ttyArray__b elements;",
        "\ttyObject_MultivectorOf__h* whole;",
        "\tNU8 last;",
        "};",
        "struct tyObject_Nested__n {",
        "\tNF x;",
        "\ttyObject_MultivectorOf__h whole;",
        "};",
        "typedef NF32 tyArray__c[5];",
        "typedef NU32 tySet_tyEnum_Basis__w;",
        "typedef NU8 tySet_tyEnum_Wide__v[17];",
        "struct tyObject_Word__d {",
        "\tNF x;",
        "};",
        "struct tyObject_Unsized__u {",
        "\tNF x;",
        "\ttyObject_Opaque__o rest;",
        "};",
        "N_LIB_PRIVATE N_NIMCALL(void, plus___u0__m)(tyObject_MultivectorOf__h* m_p0, " &
        "tyObject_MultivectorOf__h* Result) {",
        "nimZeroMem(((void*) (&bases_1)), sizeof(tySet_tyEnum_Basis__s));",
        "}",
        "N_LIB_PRIVATE N_NIMCALL(void, bar___u0__m)(tyObject_MultivectorOf__h* m_p0, " &
        "tyObject_MultivectorOf__h* Result) {",
        "nimZeroMem(((void*) (&T1_)), sizeof(tyObject_MultivectorOf__h));",
        "i_1 = ((NI) 0);",
        "{",
        "\twhile (1) {",
        "if ((!((i_1 < ((NI) 4))))) {",
        "\tgoto LA7;",
        "}",
        "nimZeroMem(((void*) (&T2_)), sizeof(tyObject_Padded__p));",
        "i_1 += ((NI) 1);",
        "}",
        "LA7: ;",
        "}",
        "plus___u0__m(m_p0, Result);",
        "}",
        "N_LIB_PRIVATE N_NIMCALL(void, star___u0__m)(tyObject_MultivectorOf__h* Result) {",
        "i_1 = ((NI) 0);",
        "{",
        "\twhile (1) {",
        "if ((!((i_1 < ((NI) 3))))) {",
        "\tgoto LA7;",
        "}",
        "nimZeroMem(((void*) (&T1_)), sizeof(tyObject_Unsized__u));",
        "i_1 += ((NI) 1);",
        "}",
        "LA7: ;",
        "}",
        "}",
        "N_LIB_PRIVATE N_NIMCALL(void, amp___u0__m)(tyObject_MultivectorOf__h* Result) {",
        "nimZeroMem(((void*) (&T1_)), sizeof(tyObject_Nested__n));",
        "nimZeroMem(((void*) (&T2_)), sizeof(tyArray__c));",
        "nimZeroMem(((void*) (&T3_)), sizeof(tySet_tyEnum_Basis__w));",
        "nimZeroMem(((void*) (&T4_)), sizeof(tySet_tyEnum_Wide__v));",
        "nimZeroMem(((void*) (&T5_)), sizeof(tyObject_Word__d));",
        "}",
      ].join("\n") & "\n"
      bytes_padded = 8 + 24 + 8 + 8  # Each field at its own alignment, and whole at widest.
    let
      functions = functionsIn(fixture, [(16, "Multivector")])
      total = totals(functions)
      (set, whole, unsized, each) = (functions[0], functions[1], functions[2], functions[3])
    check total[set.name].bytes_zeroed == 2 and total[set.name].fills_zero == 0  # one store
    check modelBytesMoved(set, total[set.name], 128).bytes_zeroed == 2  # model takes them so
    check total[whole.name].bytes_zeroed == 128 + 4 * bytes_padded + 2  # per trip, callee folded
    check total[whole.name].fills_zero == 1 + 4  # set of callee is no object
    check total[unsized.name].fills_unsized == 3 and total[set.name].fills_unsized == 0  # per trip
    check total[each.name].bytes_zeroed == (16 + 128) + 5 * 4 + 4 + 17 + 8  # alignment kept inside
    check total[each.name].fills_zero == 3  # set of 4 bytes and object of 8 are one store each
    expect AssertionDefect: discard modelBytesMoved(unsized, total[unsized.name], 128)  # refused


  test "gcc gives each type that reader sizes same bytes and alignment":
    # C of this build holds types of bench, of library and of standard library, so gcc judges each.
    let
      directory = getTempDir() / "pga_benchmark_sizes_" & $getCurrentProcessId()
      library = querySetting(SingleValueSetting.libPath)
    createDir directory
    var
      count_judged = 0
      paths = @[CACHE / "@psystem.nim.c"]
    for path in walkFiles(CACHE / "*measurements.nim.c"): paths.add path
    for path in paths:
      let
        source = readFile(path)
        copied = directory / "sizes.c"
      var asserted = ""
      for name, size in source.sizesTypes:
        if not name.startsWith("ty"): continue  # scalar of `nimbase.h`, judged inside each other
        asserted.add "_Static_assert(sizeof(" & name & ") == " & $size.bytes & " && _Alignof(" &
            name & ") == " & $size.alignment & ", \"" & name & "\");\n"
        inc count_judged
      writeFile(copied, source & asserted)
      let (output, code) = execCmdEx("gcc -w -fsyntax-only -I" & quoteShell(library) & " " &
        quoteShell(copied))
      if code != 0: checkpoint output
      check code == 0  # each assertion holds
    removeDir directory
    checkpoint $count_judged & " types judged"
    check count_judged >= FLOOR_TYPES_SIZED  # reader sized types at all


  test "terms inside loops of constant bound count once per trip":
    const
      multivector_mangled = "tyObject_Multivector__h"
      loop = [
        "N_LIB_PRIVATE N_NIMCALL(void, scale__u0__OOZpgaZops)(NF s_p0, " &
        multivector_mangled & "* m_p1, " & multivector_mangled & "* Result) {",
        "NI i_1;",
        "NI res_1;",
        "i_1 = ((NI) 0);",
        "{",
        "\twhile (1) {",
        "\tNF T3_;",
        "if ((!((i_1 < ((NI) 16))))) {",
        "\tgoto LA7;",
        "}",
        "T3_ = (((NF) (*m_p1).data[i_1]) * ((NF) s_p0));",
        "(*Result).data[i_1] = (((NF) T3_) + ((NF) 1.0));",
        "halve__u0__OOZpgaZops(((&(*Result).data[i_1])));",
        "i_1 += ((NI) 1);",
        "}",
        "LA7: ;",
        "}",
        "res_1 = ((NI) 0);",
        "{",
        "\twhile (1) {",
        "if ((!((res_1 <= ((NI) 3))))) {",
        "\tgoto LA9;",
        "}",
        "{",
        "\tNI j_1;",
        "j_1 = ((NI) 0);",
        "\twhile (1) {",
        "if ((!((j_1 < ((NI) 4))))) {",
        "\tgoto LA11;",
        "}",
        "(*Result).data[j_1] = (((NF) (*m_p1).data[j_1]) - ((NF) s_p0));",
        "j_1 += ((NI) 1);",
        "}",
        "LA11: ;",
        "}",
        "res_1 += ((NI) 1);",
        "}",
        "LA9: ;",
        "}",
        "{",
        "\twhile (1) {",
        "if ((!((i_1 < L_1)))) {",
        "\tgoto LA13;",
        "}",
        "(*Result).data[0] = (((NF) s_p0) * ((NF) s_p0));",
        "i_1 += ((NI) 1);",
        "}",
        "LA13: ;",
        "}",
        "}",
        "",
        "static N_INLINE(void, halve__u0__OOZpgaZops)(NF* x_p0) {",
        "(*x_p0) = (((NF) (*x_p0)) * ((NF) 0.5));",
        "}",
      ].join("\n") & "\n"
    let
      functions = functionsIn(loop)
      c = count(functions[0].body)
    check c.multiplies == 16 + 1  # 16-trip loop counts its term sixteen times; unknown bound once
    check c.adds == 16  # every term inside loop is weighted
    check c.subtractions == 4 * 4  # nested loops multiply: `<= 3` from 0 is four trips, `< 4` four
    check c.calls == 16 and c.lines == 48  # call site per trip; lines stay static
    check totals(functions)["scale__u0__OOZpgaZops"].multiplies == 17 + 16  # callee per trip


  test "divisions count as terms, once per trip, and fold from callees":
    const
      multivector_mangled = "tyObject_Multivector__h"
      divide = [
        "N_LIB_PRIVATE N_NIMCALL(void, unit__u0__OOZpgaZops)(" &
        multivector_mangled & "* m_p0, " & multivector_mangled & "* Result) {",
        "NF n_1;",
        "NI i_1;",
        "n_1 = (((NF) 1.0) / ((NF) (*m_p0).data[0]));",
        "i_1 = ((NI) 0);",
        "{",
        "\twhile (1) {",
        "if ((!((i_1 < ((NI) 4))))) {",
        "\tgoto LA7;",
        "}",
        "slasheq__u0__system(((&(*Result).data[i_1])), n_1);",
        "i_1 += ((NI) 1);",
        "}",
        "LA7: ;",
        "}",
        "}",
        "",
        "static N_INLINE(void, slasheq__u0__system)(NF* x_p0, NF y_p1) {",
        "(*x_p0) = (((NF) (*x_p0)) / ((NF) y_p1));",
        "}",
      ].join("\n") & "\n"
    let functions = functionsIn(divide)
    check count(functions[0].body).divides == 1  # reciprocal outside loop, once
    check count(functions[1].body).divides == 1  # callee's own division
    check totals(functions)["unit__u0__OOZpgaZops"].divides == 1 + 4  # folded once per trip
    check count(functions[0].body).multiplies == 0  # division is not multiply


  test "totals fold callees per call site":
    const fixture = """
N_NIMCALL(void, outer__u0__m)(tyObject_Multivector__h* m_p0, tyObject_Multivector__h* Result) {
inner__u0__m(m_p0, Result);
inner__u0__m(m_p0, Result);
}

N_NIMCALL(void, inner__u0__m)(tyObject_Multivector__h* m_p0, tyObject_Multivector__h* Result) {
(*Result) = (((NF) 1.0) * ((NF) 2.0));
}
"""
    let totals = totals(functionsIn(fixture))
    check totals["inner__u0__m"].multiplies == 1  # own
    check totals["outer__u0__m"].multiplies == 2 and totals["outer__u0__m"].calls == 2  # twice
    let rooted = totals(functionsIn(fixture), ["outer__u0__m"])
    check rooted["outer__u0__m"] == totals["outer__u0__m"]  # fold from root agrees with whole
    check "inner__u0__m" notin rooted  # callee counted, never reported unasked


  test "model derives bytes moved from stems and counts":
    let f = FunctionC(
      symbol: "∧",
      parameters: @["Multivector", "Multivector"],
      stem_result: "Multivector",
    )
    let
      counts = Counts(fills_zero: 1, bytes_zeroed: 130, intermediates: 2, copies: 1)
      m = modelBytesMoved(f, counts, 128)
    check m.bytes_read == 256 and m.bytes_written == 128  # two in, one out
    check m.bytes_zeroed == 130 and m.bytes_copied == 128  # bytes of fills, and one width
    check m.bytes_intermediates == 256  # two locals, one width each
    check m.bytes_moved == 898  # sum of every cause
    check sizeOfStem("Point", 128) == 32 and sizeOfStem("float", 128) == 8  # typed sizes
    check sizeOfStem("Unknown", 128) == 0  # unknown stems add nothing
    check sizeOfStem("Point", 64, "referenceZrigid2") == 24  # 2D point, not 3D one
    check sizeOfStem("Circle", 128, "referenceZconformal2") == 32  # 2D circle, not 3D one
    check sizeOfStem(STEM_MOTOR, SIZE_MULTIVECTOR) == sizeof(MultivectorOf[BASES_MOTOR])  # motor


  test "model knows size of each stem typed reference reads or returns":
    # Unknown stem moves no byte, so reference returning new type reads lighter than it is.
    #   Radius root returning `ScalarHomogeneous` wrote 0 bytes in place of 16 (#1140).
    var compared = 0
    for f in INSPECTED:
      if not f.module.tailModule.startsWith("reference/"): continue
      for stem in f.parameters & f.stem_result:
        checkpoint f.key & " reads or returns `" & stem & "`"
        check sizeOfStem(stem, SIZE_MULTIVECTOR, f.module) > 0  # model knows stem's bytes
      inc compared
    check compared >= FLOOR_FUNCTIONS_REFERENCE  # guard skips no reference function


  test "no lower bound outruns what library spends on same operation":
    let metric = Metric(dimensions: DIMENSIONS, is_conformal: IS_CONFORMAL)
    # Count only functions law reads. Counting every body of cache reads all of unittest too,
    #   which costs minutes (Article IX.8).
    var roots: seq[string]
    for f in INSPECTED:
      for p in CATALOGUE:
        if f.symbol == p.headEmitted and f.name notin roots: roots.add f.name
    let total = totals(INSPECTED, roots)
    var
      rows_derived = 0
      rows_compared = 0
    for p in CATALOGUE:
      let head = p.headEmitted
      if head.len == 0 or head in INLINED: continue
      let b = p.boundLower(metric)
      if not b.is_derived: continue
      inc rows_derived
      var is_compared = false
      # Operator carrying scalar overload spells same symbol at same arity. So stems of
      #   parameters are what tells two apart.
      var operands_dense, operands_scalar = 0
      for i in 0..<int(p.arity):
        if p.operands[i] == Kind.Scalar: inc operands_scalar else: inc operands_dense
      for f in INSPECTED:
        if f.symbol != head: continue
        var dense, scalar = 0
        for stem in f.parameters:
          if stem == "Multivector": inc dense elif stem == "float": inc scalar
        if dense != operands_dense or scalar != operands_scalar: continue
        # Bound is what algebra demands, so library meets it and never beats it. Totals
        #   fold callees, since bound of chain counts arithmetic wherever it is spent.
        check b.multiplies <= total[f.name].multiplies  # derivation is sound
        is_compared = true
      if is_compared: inc rows_compared
    check rows_derived >= FLOOR_ROWS_BOUND  # guard skips no derived bound
    check rows_compared == rows_derived  # every derived bound meets its library function


  test "dense form spends multivector lower bound, and moves only operands and result":
    let metric = Metric(dimensions: DIMENSIONS, is_conformal: IS_CONFORMAL)
    var roots: seq[string]
    for f in INSPECTED:
      if f.symbol.startsWith("dense"): roots.add f.name
    let total = totals(INSPECTED, roots)
    var compared = 0
    for p in CATALOGUE:
      if p.reference.len > 0: continue
      let b = p.boundLower(metric)
      for f in INSPECTED:
        if f.symbol != p.nameDense: continue
        let counts = total[f.name]
        checkpoint p.id & " spends " & $counts.multiplies & " against " & $b.multiplies
        if b.is_derived and b.is_chain:
          # Chain bound sums steps over dense operands. Step reading zeros of one before it
          #   spends less. So dense form may stand below estimate and never above it.
          check counts.multiplies <= b.multiplies  # chain at or below its estimate
        elif b.is_derived:
          check counts.multiplies == b.multiplies  # one rule, met exactly
        check counts.fills_zero == 0 and counts.intermediates == 0  # no fill, no local
        check counts.copies == 0 and counts.calls == 0 and counts.checks == 0  # straight line
        inc compared
        break
    check compared == CATALOGUE.countIt(it.reference.len == 0)  # every general row has one


  test "typed reference spends no fill, no copy and no error check, so it is optimal code":
    if not CATALOGUE.anyIt(it.reference.len > 0):
      echo "    typed reference exists at rga3d, rga4d, cga4d and cga5d alone, so law skips (IX.9)"
      skip()
    else:
      var compared = 0
      for f in INSPECTED:
        if not f.module.tailModule.startsWith("reference/"): continue
        let counts = count(f.body)
        checkpoint f.key & " fills " & $counts.fills_zero & ", copies " & $counts.copies &
            ", checks " & $counts.checks
        # Call to Nim function costs fill of its result and check of error flag after it.
        #   So form shared with another function is spelled in place. Result built in
        #   temporary and copied whole is written twice, so form writes it once from scalars.
        check counts.fills_zero == 0 and counts.copies == 0 and counts.checks == 0  # as hand code
        inc compared
      check compared >= FLOOR_FUNCTIONS_REFERENCE  # guard skips no reference function

  test "doc of each typed reference form states multiplies, adds and divides its C spends":
    func countsStated(source: string): Table[string, array[3, int]] =
      ## Read multiplies, adds with subtractions, and divides each form's doc states.
      ##   Key them as inspector keys its C, e.g. `wedge(Point,Point)`.
      var key = ""
      for line in source.splitLines:
        if line.startsWith("func ") and "*(" in line:
          let params = line[line.find("*(") + 2 ..< line.find("):")]
          var names, stems: seq[string]
          for part in params.split(", "):
            let at = part.find(": ")
            names.add(if at < 0: part else: part[0 ..< at])
            if at >= 0:
              for _ in names: stems.add part[at + 2 .. ^1]
              names.setLen 0
          key = line["func ".len ..< line.find("*(")] & "(" & stems.join(",") & ")"
          result[key] = [0, 0, 0]
        elif key.len > 0 and line.startsWith("  ##"):
          let words = line.splitWhitespace
          for i in 1 ..< words.len:
            if not words[i - 1].allCharsInSet(Digits): continue
            case words[i].strip(chars = {',', '.', ';'})
            of "mul": result[key][0] += words[i - 1].parseInt
            of "add", "sub": result[key][1] += words[i - 1].parseInt
            of "div": result[key][2] += words[i - 1].parseInt
            else: discard
        else:
          key = ""

    if not CATALOGUE.anyIt(it.reference.len > 0):
      echo "    typed reference exists at rga3d, rga4d, cga4d and cga5d alone, so law skips (IX.9)"
      skip()
    else:
      var
        stated: Table[string, array[3, int]]
        compared = 0
      for (module, source) in SOURCES_REFERENCE:
        for key, counts in source.countsStated: stated[module & " " & key] = counts
      for f in INSPECTED:
        let module = f.module.tailModule
        if not module.startsWith("reference/"): continue
        let
          counts = count(f.body)
          spent = [counts.multiplies, counts.adds + counts.subtractions, counts.divides]
        checkpoint f.key & " states " & $stated.getOrDefault(module & " " & f.key) & ", spends " &
            $spent
        check stated.getOrDefault(module & " " & f.key, [-1, -1, -1]) == spent  # doc reads C
        inc compared
      check compared >= FLOOR_FUNCTIONS_REFERENCE  # guard skips no reference function


  test "each timed loop sits in C function of its own":
    # One function holding every loop puts error check after each call. Compiler's estimate
    #   of reaching code below drains to zero, so it optimises rest for size. So library's
    #   loops stay scalar while straight-line forms vectorise.
    var functions_timing = 0
    for path in walkFiles(CACHE / "*measurements.nim.c"):
      for f in functionsIn(readFile(path)):
        let times = f.body.count("getMonoTime")
        if times == 0: continue
        inc functions_timing
        let
          clocks = f.body.count("readClock")
          rest = f.body.find("restClock")
        checkpoint f.name & " reads time " & $times & " times, and clock " & $clocks
        check times == 2  # one timed loop: time read before and after each round
        check clocks == 2  # clock read once before first round, and after each one
        check f.body.count("restClock") == 1 and rest < f.body.find("readClock")
          # core rests before clock is read, so loop before this one lowers no clock here
        check rest < f.body.find("getAllocStats")  # rest can allocate, and its loop cannot
        check f.body.count("roundsSteady") == 1  # each round restated, and once
    let pairs_measured = CATALOGUE.len + CATALOGUE.countIt(it.reference.len > 0) +
        (if HAS_FORMS_DENSE: CATALOGUE.countIt(it.reference.len == 0) else: 0)
    checkpoint $functions_timing & " timing functions for " & $pairs_measured & " measured pairs"
    check functions_timing == pairs_measured  # one function per measurand per implementation


  test "timed loop binds result returned by value, so no temporary is zero-filled":
    # Result of three floats or fewer returns by value. Assigned straight into its element under
    #   Nim 2.3.1, it passed through temporary. Call site zero-filled that temporary out of line
    #   where function is large, about 11 ns. Nim 2.4.0 assigns it in place. Reference returns
    #   so, and library's norms return two scalars so.
    let returning_scalars = INSPECTED.filterIt(it.stem_result == "MultivectorScalars")
        .mapIt(it.name)
    var calls, filled, calls_library, filled_library = 0
    for path in walkFiles(CACHE / "*measurements.nim.c"):
      let source = readFile(path)
      for f in functionsIn(source):
        if not f.name.startsWith("measure"): continue  # timed loops alone, not callees
        let lines = f.body.splitLines
        for index, line in lines:
          for name in returning_scalars:
            let at = line.find(" = " & name & "(")
            if at < 0: continue
            inc calls_library
            let target = line[0..<at].split({' ', '\t', ';'})[^1]  # after any line marker
            if index > 0 and lines[index-1].strip.startsWith("nimZeroMem") and
                ("(&" & target & ")") in lines[index-1]:
              inc filled_library
      let lines = source.splitLines
      for index, line in lines:
        if "referenceZ" notin line: continue
        inc calls
        if index > 0 and lines[index-1].startsWith("nimZeroMem") and line.startsWith("T"):
          inc filled
    check calls > 0  # loops that call reference are read
    check filled == 0  # no reference result passes through zero-filled temporary
    check calls_library > 0  # loops that call library's norms are read
    check filled_library == 0  # no norm's two scalars pass through zero-filled temporary


  test "own nimcache holds every catalogued symbol at its arity":
    let functions = INSPECTED
    var keys: seq[string]
    for f in functions: keys.add f.key
    for p in CATALOGUE:
      if p.symbol.len == 0: continue
      if p.symbol in INLINED: continue  # template over field read emits no function
      var is_found = false
      for f in functions:
        if f.symbol != p.emitted: continue
        var arity = 0
        for stem in f.parameters:
          if stem in ["Multivector", STEM_MOTOR, "float"]: inc arity
        if arity == int(p.arity): is_found = true
      check is_found  # every spelled operator is emitted at its arity
    when IS_RIGID and DIMENSIONS == 4:
      check "wedge(Point,Point)" in keys  # typed reference reached from suites
      for f in functions:
        if f.key == "wedge(Point,Point)":
          check count(f.body).multiplies == 12 and count(f.body).subtractions == 6  # as documented
    when IS_RIGID and DIMENSIONS == 3:
      check "wedge(Point,Point)" in keys  # typed reference reached from suites
      for f in functions:
        if f.key == "wedge(Point,Point)":
          check count(f.body).multiplies == 6 and count(f.body).subtractions == 3  # as documented



suiteInProc "Internal: Unitized":
  # Program `unitized` times Lengyel's code in homogeneous form against form whose point has
  #   unit weight. Suite holds each form to its pair, and each row of its record to C of its forms.

  test "unitized form agrees with homogeneous form where weight is one":
    when IS_RIGID and DIMENSIONS == 4:
      template checkLayout(U: typedesc, i, j: int) =
        ## Hold every form of layout U to its homogeneous form, on elements i and j of pools.
        let
          (a, b) = (POOL_POINT[i], POOL_POINT[j])
          p = unitized.PointHomogeneous(x: a.x, y: a.y, z: a.z, w: 1.0)
          q = unitized.PointHomogeneous(x: b.x, y: b.y, z: b.z, w: 1.0)
          (p_unit, q_unit) = (U(x: a.x, y: a.y, z: a.z), U(x: b.x, y: b.y, z: b.z))
          line = unitized.Line(
            vx: POOL_LINE[i].v.x, vy: POOL_LINE[i].v.y, vz: POOL_LINE[i].v.z,
            mx: POOL_LINE[i].m.x, my: POOL_LINE[i].m.y, mz: POOL_LINE[i].m.z,
          )
          plane = unitized.Plane(
            x: POOL_PLANE[j].x, y: POOL_PLANE[j].y, z: POOL_PLANE[j].z, w: POOL_PLANE[j].w,
          )
          motor = unitized.Motor(
            vx: POOL_MOTOR[j].v.x, vy: POOL_MOTOR[j].v.y, vz: POOL_MOTOR[j].v.z,
            vw: POOL_MOTOR[j].vw, mx: POOL_MOTOR[j].m.x, my: POOL_MOTOR[j].m.y,
            mz: POOL_MOTOR[j].m.z, mw: POOL_MOTOR[j].mw,
          )
        var
          (line_homogeneous, line_unit) = (unitized.Line(), unitized.Line())
          (plane_homogeneous, plane_unit) = (unitized.Plane(), unitized.Plane())
          (moved_homogeneous, moved_unit) = (unitized.PointHomogeneous(), U())
        unitized.join(p, q, line_homogeneous)
        unitized.join(p_unit, q_unit, line_unit)
        check isNear(line_homogeneous, line_unit)  # w = 1 drops each product with w, nothing else
        unitized.join(line, p, plane_homogeneous)
        unitized.join(line, p_unit, plane_unit)
        check isNear(plane_homogeneous, plane_unit)  # w = 1 drops each product of moment with w
        check isNear(unitized.meet(p, plane), unitized.meet(p_unit, plane))  # drops w times g.w
        unitized.antisupport(p, plane_homogeneous)
        unitized.antisupport(p_unit, plane_unit)
        check isNear(plane_homogeneous, plane_unit)  # w = 1 drops each product with w
        unitized.transform(p, motor, moved_homogeneous)
        unitized.transform(p_unit, motor, moved_unit)
        let moved_expected =
          U(x: moved_homogeneous.x, y: moved_homogeneous.y, z: moved_homogeneous.z)
        check moved_homogeneous.w == 1.0  # motor keeps weight of point
        check isNear(moved_expected, moved_unit)  # w = 1 drops each product with w
        for weight in [a.w, -a.w]:
          let point = unitized.PointHomogeneous(x: a.x, y: a.y, z: a.z, w: weight)
          var
            unit_book = unitized.PointHomogeneous()
            unit_code = U()
          unitized.unitizeBook(point, unit_book)
          unitized.unitizeCode(point, unit_code)
          let unit_signed = U(
            x: unit_book.x * unit_book.w, y: unit_book.y * unit_book.w,
            z: unit_book.z * unit_book.w,
          )
          check isNear(abs(unit_book.w), 1.0) and unit_book.w * weight > 0.0  # 2.89, sign kept
          check isNear(unit_code, unit_signed)  # code divides by signed w, so differs by its sign
      for i in 0..<OBJECTS:
        let j = (i * 7 + 3) mod OBJECTS  # pair elements as bench pairs them
        checkLayout(unitized.PointUnitized, i, j)
        checkLayout(unitized.PointPadded, i, j)
    else:
      skip()  # forms of Lengyel's code are of projective 3D space, which rga4d alone models


  test "each row of unitized record saves multiplies that C of its two forms differs by":
    # Case: record held `"saved": -1` on row `unitize, book against code`, from literal that
    #   `pass` of `unitized.nim` passed. Code's unitize spares one multiply, so row saves 1.
    when IS_RIGID and DIMENSIONS == 4:
      const
        record = staticRead("../baseline/unitized.json")  ## Read takes of `unitized`, as committed.
        rows_recorded = 2 * 2 * 6
          ## Count rows record holds: two takes of two sizes, six operations.
        lut_forms_by_row = {
          "join two points": (
            "join(PointHomogeneous,PointHomogeneous,Line)",
            "join(PointUnitized,PointUnitized,Line)",
          ),
          "join line and point":
            ("join(Line,PointHomogeneous,Plane)", "join(Line,PointUnitized,Plane)"),
          "meet point and plane": ("meet(PointHomogeneous,Plane)", "meet(PointUnitized,Plane)"),
          "antisupport":
            ("antisupport(PointHomogeneous,Plane)", "antisupport(PointUnitized,Plane)"),
          "transform by motor": (
            "transform(PointHomogeneous,Motor,PointHomogeneous)",
            "transform(PointUnitized,Motor,PointUnitized)",
          ),
          "unitize, book against code": (
            "unitizeBook(PointHomogeneous,PointHomogeneous)",
            "unitizeCode(PointHomogeneous,PointUnitized)",
          ),
        }.toTable
          ## Pair homogeneous form and unitized form each row times, keyed as inspector keys them.
      var multiplies: Table[string, int]
      for f in INSPECTED: multiplies[f.key] = count(f.body).multiplies
      var rows_read = 0
      for take in parseJson(record)["takes"]:
        for size, timing in take:
          for name, row in timing["rows"]:
            checkpoint size & " objects: " & name
            check name in lut_forms_by_row  # every row names its two forms
            if name notin lut_forms_by_row: continue
            let
              (key_homogeneous, key_unit) = lut_forms_by_row[name]
              key_padded = key_unit.replace("PointUnitized", "PointPadded")
            for key in [key_homogeneous, key_unit, key_padded]:
              check key in multiplies  # form reached from suite above, so its C is read
            if [key_homogeneous, key_unit, key_padded].anyIt(it notin multiplies): continue
            let saved = multiplies[key_homogeneous] - multiplies[key_unit]
            check row["saved"].getInt == saved  # record states what C spares, sign included
            check multiplies[key_padded] == multiplies[key_unit]  # pad costs no arithmetic
            inc rows_read
      check rows_read == rows_recorded  # guard skipped no row
    else:
      skip()  # forms of Lengyel's code are of projective 3D space, which rga4d alone models


  test "each timed call of unitized reads its operands in place, so no copy stalls a load":
    # Case: `pass` copied each operand into temporary, as `T48_ = (*pools_p0).unitized.items[i_8]`,
    #   since result shared root `pools`. Vectorised join read 16 bytes across two stores of that
    #   copy, so no store forwarded. Record held unitized join at ×2.2 of homogeneous one.
    when IS_RIGID and DIMENSIONS == 4:
      const
        forms = ["join", "meet", "antisupport", "transform", "unitizeBook", "unitizeCode"]
          ## List forms that timed loops call, as C names them before overload index.
        calls_timed = 6 * 4  ## Count calls that timed loops make: six rows, four layouts each.
      var sink = 0.0
      let timing = unitized.take(16, 1, 1, sink)  # reaches `pass`, so its C is read
      check timing["rows"].len == 6  # one row for each operation
      var calls_read = 0
      for f in INSPECTED:
        if f.symbol != "pass" or not f.module.endsWith("unitized"): continue
        for line in f.body.splitLines:
          if not forms.anyIt((it & "_u") in line): continue
          checkpoint line.strip
          check "(&T" notin line  # operand read in place, never through copied temporary
          inc calls_read
      check calls_read == calls_timed  # every timed call read
    else:
      skip()  # forms of Lengyel's code are of projective 3D space, which rga4d alone models



suiteInProc "Internal: Guard":
  const
    path = "baseline/rga4d.json"
    key = "∧(Multivector,Multivector)"

  func node(multiplies, checks, fills_zero, bytes: int): JsonNode =
    ## Build one function as inspect does, from counts and bytes moved.
    let c = Counts(multiplies: multiplies, checks: checks, fills_zero: fills_zero)
    %*{
      "symbol": "∧", "module": "pga/operators", "params": ["Multivector", "Multivector"],
      "returns": "Multivector", "inline": false, "own": nodeCounts(c), "total": nodeCounts(c),
      "movement": nodeBytesMoved(BytesMoved(bytes_moved: bytes)),
    }

  func documentStatic(functions: JsonNode, flags = "-d:release", dimensions = 4): JsonNode =
    ## Build static measurements document around functions.
    result = document(
      "static",
      nodeAlgebra("rga4d", dimensions, false, 128),
      %*{"date": "2026-09-13", "machine": "m", "nim": "n", "pga": "p", "flags": flags},
    )
    result["functions"] = functions

  func one(name: string, f: JsonNode): JsonNode =
    ## Build functions object holding one function.
    result = newJObject()
    result[name] = f


  test "equal documents pass with nothing to say":
    let
      same = one(key, node(81, 178, 1, 512))
      v = compare(documentStatic(same), documentStatic(same), path)
    check v.findings.len == 0 and v.improvements.len == 0  # gate silent


  test "grown count is one finding naming function, metric and both values":
    let
      before = documentStatic(one(key, node(81, 178, 1, 512)))
      v = compare(before, documentStatic(one(key, node(90, 178, 1, 512))), path)
    check v.findings.len == 1 and v.improvements.len == 0  # one metric grew
    check v.findings[0].render ==
        path & ":0: Total `multiplies` of `" & key & "` grew; got `90`, baseline `81`."  # IV.4


  test "shrunk count is improvement, never finding":
    let
      before = documentStatic(one(key, node(81, 178, 1, 512)))
      v = compare(before, documentStatic(one(key, node(81, 0, 1, 512))), path)
    check v.findings.len == 0 and v.improvements.len == 1  # baseline moves by choice
    check "checks" in v.improvements[0] and "got `0`" in v.improvements[0]  # what shrank


  test "bytes moved are gated with counts":
    let
      before = documentStatic(one(key, node(81, 178, 1, 512)))
      v = compare(before, documentStatic(one(key, node(81, 178, 1, 640))), path)
    check v.findings.len == 1 and "bytes_moved" in v.findings[0].message  # bytes moved grew


  test "function absent in either document is finding":
    let
      present = documentStatic(one(key, node(81, 178, 1, 512)))
      absent = documentStatic(newJObject())
      before = compare(present, absent, path)
    check before.findings.len == 1 and "absent now" in before.findings[0].message  # gone
    let after = compare(absent, present, path)
    check after.findings.len == 1 and "absent from baseline" in after.findings[0].message  # new


  test "documents of another build are not compared":
    let
      same = one(key, node(81, 178, 1, 512))
      flags = compare(documentStatic(same), documentStatic(same, flags = "-d:danger"), path)
    check flags.findings.len == 1 and "`flags`" in flags.findings[0].message  # build differs
    let algebras = compare(documentStatic(same), documentStatic(same, dimensions = 5), path)
    check algebras.findings.len == 1 and "`dimensions`" in algebras.findings[0].message  # differs
    let schema = compare(documentStatic(same), %*{"schema": 2}, path)
    check schema.findings.len == 1 and "Schema differs" in schema.findings[0].message  # refused


  test "lower bound that moves either way or vanishes is finding":
    func bounded(bound: JsonNode): JsonNode =
      ## Build static document whose one measurand `wedge` carries bound given; none for nil.
      result = documentStatic(newJObject())
      result["measurands"] = %*{"wedge": {}}
      if not bound.isNil: result["measurands"]["wedge"]["bound"] = bound
    func multiplies(count: int): JsonNode =
      ## Build lower bound of count multiplies, other fields fixed.
      %*{"multiplies": count, "adds": 0, "divides": 0, "roots": 0, "bytes_moved": 384}
    let
      baseline = bounded(multiplies(81))
      same = compare(baseline, bounded(multiplies(81)), path)
      shrunk = compare(baseline, bounded(multiplies(64)), path)
      grown = compare(baseline, bounded(multiplies(90)), path)
      gone = compare(baseline, bounded(nil), path)
    check same.findings.len == 0 and same.improvements.len == 0  # derivation unchanged
    check shrunk.findings.len == 1 and shrunk.findings[0].render ==
        path & ":0: Lower bound `multiplies` of `wedge` moved; got `64`, baseline `81`."  # IV.4
    check grown.findings.len == 1 and "got `90`" in grown.findings[0].message  # equality gate
    check gone.findings.len == 1 and
        gone.findings[0].message == "Lower bound absent now; got `wedge`."  # bound lost



suiteInProc "Internal: Machine":
  const
    path = "baseline/machine_rga4d.json"
    symbols = """
0000000000001000 0000000000000100 T machine_drive
0000000000002000 0000000000000040 t wrapper0_u0__machine
0000000000003000 0000000000000040 t wrapper1_u0__machine
0000000000004000 0000000000000020 t unitize__pgaZnorms_u3
0000000000005000 0000000000000008 B SINK
0000000000004020 0000000000000000 t sizeless
                 U sqrt@GLIBC_2.2.5
"""
      ## List symbols as `nm -S` prints them: driver, two wrappers, callee, data, sizeless, foreign.
    written = "machine_drive\t109000\nadd\t10a000\nunitize\t10b000\n"
      ## List entries as `machine` writes them, binary loaded `0x108000` past its file addresses.
    trace = """
==1== Lackey, an example Valgrind tool
I  00109000,4
 S 1ffefff000,8
I  0010a000,4
 L 00200000,8
 L 00200008,8
I  0010a004,3
 S 00300000,16
I  0010a010,3
 S 00500000,8
I  0010a010,3
 S 00500008,8
I  0010a017,5
 S 1ffeffef00,8
I  0010c000,4
 M 00300000,8
I  0010c004,1
 L 1ffeffef00,8
I  0010a01c,1
 L 1ffefff008,8
I  00109010,4
 S 00400000,8
I  0010b000,4
I  07000000,4
 L 07100000,32
I  0010b004,1
I  00109020,4
==1== Exit
"""
      ## Hold trace of driver calling two wrappers.
      ##   First stores, fills two words by `rep`, and calls function of binary that modifies.
      ##   Second runs one instruction in shared object.

  func tallied(text: string): Tally =
    ## Read trace text into tally over fixture entries and symbols.
    result = initTally(parseEntries(written), parseSymbols(symbols))
    for line in text.splitLines: result.read(line)

  func documentMachine(node: JsonNode; compiler_c = "gcc 13.3.0"; id = "add"): JsonNode =
    ## Build machine document holding one measurand's work.
    result = document(
      "machine",
      nodeAlgebra("rga4d", 4, false, 128),
      %*{
        "date": "2026-10-21", "machine": "m", "nim": "n", "pga": "p", "flags": "-d:release",
        "compiler_c": compiler_c, "tracer": "valgrind-3.22.0 --tool=lackey",
      },
    )
    result["measurands"] = newJObject()
    result["measurands"][id] = node

  func work(instructions, bytes_written: int; is_shared_reached = false): JsonNode =
    ## Build work of one wrapper.
    nodeWork(Work(
      instructions: instructions,
      bytes_read: 417,
      bytes_written: bytes_written,
      is_shared_reached: is_shared_reached,
    ))

  let statics = %*{
    "measurands": {"add": {"library": "+(Multivector,Multivector)"}, "sandwich": {"library": ""}},
    "functions": {"+(Multivector,Multivector)": {
      "total": {"fills_zero": 1, "copies": 0}, "movement": {"bytes_moved": 512},
    }},
  }
    ## Hold static document beside machine one: `add` names library function, `sandwich` composes.


  test "symbols keep functions of binary with size, and skip data and foreign ones":
    check parseSymbols(symbols).mapIt(it.name) == @[
      "machine_drive", "wrapper0_u0__machine", "wrapper1_u0__machine", "unitize__pgaZnorms_u3",
      "sizeless",
    ]  # data `B` and undefined `U` skipped; sizeless kept, and counts in no extent


  test "work of wrapper runs from its entry to first instruction back in driver":
    let works = tallied(trace).works
    check works.mapIt(it[0]) == @["add", "unitize"]  # order `machine` listed
    check works[0][1] == Work(
      instructions: 8,  # own four, return among them, `rep` twice, callee's two; never driver's
      bytes_read: 40,  # two loads, callee's modify, two returns
      bytes_written: 48,  # store, two words of `rep`, call's push, callee's modify
      is_shared_reached: false,  # callee lies in binary's text
    )
    check works[1][1] == Work(
      instructions: 3, bytes_read: 32, bytes_written: 0, is_shared_reached: true
    )  # instruction at `0x7000000` lies past binary's text


  test "trace ending inside wrapper, or missing one, is refused":
    let cut = trace[0 ..< trace.find("I  00109010")]
    expect ValueError: discard tallied(cut).works  # ends inside `add`
    let half = trace[0 ..< trace.find("I  0010b000")]
    expect ValueError: discard tallied(half).works  # holds no work of `unitize`
    expect ValueError: discard tallied(trace & "I  0010a000,4\nI  00109000,4\n").works  # twice


  test "entries open with driver, and symbol table sizes it":
    expect ValueError: discard initTally(parseEntries("add\t10a000\n"), parseSymbols(symbols))
    expect ValueError: discard initTally(parseEntries(written), parseSymbols(""))
    expect ValueError: discard initTally(
      parseEntries(written & "subtract\t10a000\n"), parseSymbols(symbols)
    )  # two measurands share one entry
    expect ValueError: discard parseEntries("add 10a000\n")  # tab separates name and address


  test "copy is read apart, and its wrapper says whether they agree":
    let parsed = parseEntries(written & "add\t10a020\tcopy\nunitize\t10b020\tcopy\n")
    check parsed.mapIt(it.is_copy) == @[false, false, false, true, true]
    var tally = initTally(parsed, parseSymbols(symbols))
    for line in (trace & "I  0010a020,4\n L 00200000,8\nI  00109030,4\n" &
        "I  0010b020,4\nI  07000000,4\n L 07100000,32\nI  0010b024,1\nI  00109040,4\n").splitLines:
      tally.read(line)
    let works = tally.works
    check works.mapIt(it[1].is_copy_apart) == @[true, false]  # copy of `add` runs 1 of 8
    check nodeWork(works[0][1]){"is_copy_apart"}.getBool  # document says so
    var unread = initTally(parseEntries(written & "add\t10a020\tcopy\n"), parseSymbols(symbols))
    for line in trace.splitLines: unread.read(line)
    expect ValueError: discard unread.works  # copy listed and never run
    expect ValueError: discard parseEntries("add\t10a000\ttwin\n")  # mark other than `copy`


  test "equal machine documents pass with nothing to say":
    let v = compareMachine(documentMachine(work(82, 392)), documentMachine(work(82, 392)),
        statics, path)
    check v.findings.len == 0 and v.improvements.len == 0  # zero band holds


  test "grown machine measurement is finding, with static count of its function beside it":
    let v = compareMachine(documentMachine(work(82, 392)), documentMachine(work(83, 392)),
        statics, path)
    check v.findings.len == 1 and v.improvements.len == 0  # one instruction more is growth
    check v.findings[0].render == path & ":0: Machine `instructions` of `add` grew; got `83`, " &
        "baseline `82`, beside static `+(Multivector,Multivector)` of `1` fills, `0` copies " &
        "and `512` bytes moved."  # VII.10, IV.4
    let composed = compareMachine(
      documentMachine(work(900, 392), id = "sandwich"),
      documentMachine(work(900, 520), id = "sandwich"),
      statics,
      path,
    )
    check composed.findings.len == 1 and composed.findings[0].message.endsWith(
      "got `520`, baseline `392`, and no static function names it."
    )  # measurand composing several calls names no library function


  test "shrunk machine measurement is improvement, never finding":
    let v = compareMachine(documentMachine(work(82, 392)), documentMachine(work(82, 264)),
        statics, path)
    check v.findings.len == 0 and v.improvements.len == 1  # baseline moves by choice
    check "`bytes_written` of `add` shrank; got `264`" in v.improvements[0]  # what shrank


  test "machine document of another compiler is refused, never compared":
    let v = compareMachine(
      documentMachine(work(82, 392)),
      documentMachine(work(90, 392), compiler_c = "clang 18.1.3"),
      statics,
      path,
    )
    check v.findings.len == 1 and v.findings[0].message ==
        "Build `compiler_c` differs; got `clang 18.1.3`, baseline `gcc 13.3.0`."  # VII.11
    let static_kind = compareMachine(documentMachine(work(82, 392)),
        document("static", newJObject(), newJObject()), statics, path)
    check static_kind.findings.len == 1 and "Kind differs" in static_kind.findings[0].message


  test "wrapper reaching shared object is finding, though its counts hold":
    let v = compareMachine(
      documentMachine(work(82, 392)),
      documentMachine(work(82, 392, is_shared_reached = true)),
      statics,
      path,
    )
    check v.findings.len == 1 and v.findings[0].message.endsWith("zero no longer; got `add`.")


  test "wrapper whose copy reads other counts is finding":
    var apart = documentMachine(work(82, 392))
    apart["measurands"]["add"]["is_copy_apart"] = %true
    let v = compareMachine(documentMachine(work(82, 392)), apart, statics, path)
    check v.findings.len == 1 and v.findings[0].message.endsWith(
      "moves with code around it; got `add`."
    )  # coupling through C file, which three flags of gcc lift


  test "measurand absent in either machine document is finding":
    let
      present = documentMachine(work(82, 392))
      other = documentMachine(work(82, 392), id = "subtract")
      v = compareMachine(present, other, statics, path)
    check v.findings.mapIt(it.message) == @[
      "Measurand absent now; got `add`.", "Measurand absent from baseline; got `subtract`."
    ]


  test "each wrapper is its own function behind boundary optimiser cannot see through":
    # VII.9: gcc's `noipa` keeps driver from inlining, cloning, folding or dropping each call.
    let listed = entries()
    check listed.len == 2 * CATALOGUE.len + 1  # driver, then wrapper and copy per measurand
    check listed.mapIt(it.address).deduplicate.len == listed.len  # no two share one entry
    check listed[1 .. CATALOGUE.len].mapIt(it.name) == CATALOGUE.mapIt(it.id)  # in order
    check listed[1 .. CATALOGUE.len].allIt(not it.is_copy)
    check listed[CATALOGUE.len + 1 .. ^1].mapIt(it.name) == CATALOGUE.mapIt(it.id)  # then copies
    check listed[CATALOGUE.len + 1 .. ^1].allIt(it.is_copy)
    var declared = 0
    for path in walkFiles(CACHE / "*machine.nim.c"):
      for line in readFile(path).splitLines:
        if line.startsWith("__attribute__((noinline, noipa))") and line.endsWith(";"):
          inc declared
    check declared == 2 * CATALOGUE.len + 1  # every wrapper, copy and driver declared so



suiteInProc "Internal: Batches":
  test "tallier reads rounds of each measurand as one batch, and its counters move":
    check LUT_ROUTINE_BY_ROUND.len == CATALOGUE.len  # one routine per measurand
    TALLY_ROUNDS.start(is_counting = true)
    if not isCountingProved():
      checkpoint $TALLY_ROUNDS.instrument.coverage
      check false  # text copies, fills and takes blocks, else zero below says nothing
    var count_read = 0
    for round, routine in LUT_ROUTINE_BY_ROUND:
      check $round == CATALOGUE[ord(round)].id  # name of batch is that of its measurand
      TALLY_ROUNDS.batch(round, 2): routine()
      let reading = TALLY_ROUNDS.reading(Unit.Call).get
      if reading.calls == 2 and reading.whole[Measure.Time].get > 0.0: inc count_read
      if reading.whole[Measure.Allocations].get > 0.0: checkpoint $round
      check reading.whole[Measure.Allocations].get == 0.0  # as gauge of bench reads
    check count_read == CATALOGUE.len  # clock read each batch
    TALLY_ROUNDS.stop()

    TALLY_ROUNDS.start(is_counting = false)
    check not isCountingProved()  # counter that never moves proves nothing
    TALLY_ROUNDS.stop()


  test "batches of measurand start once core has rested, and clock is read after each one":
    TALLY_ROUNDS.start(is_counting = false)
    check runBatches(Round.low).allIt(it > 0.0)  # clock of each batch
    check nodeMeasurand(Round.low, is_counting = false)["ns_median"].getFloat > 0.0
    TALLY_ROUNDS.stop()
    var count_found = 0
    for path in walkFiles(CACHE / "*batches.nim.c"):
      for f in functionsIn(readFile(path)):
        if not f.name.startsWith("runBatches"): continue
        inc count_found
        check f.body.count("restClock") == 1 and f.body.count("readClock") == 1  # one loop
        check f.body.find("restClock") < f.body.find("readClock")  # as in `measurements.nim`
    check count_found == 1


  macro listTwins(): untyped =
    ## List procedure of `measurements.nim` that times library at each measurand, in order.
    result = nnkBracket.newTree()
    for index in 0..<CATALOGUE.len:
      result.add newDotExpr(ident"twins", ident("measure" & $index & "Library"))

  test "round of each measurand folds to sum of its twin in bench":
    const twins_listed = listTwins()
    var count_summed = 0
    for round, routine in LUT_ROUTINE_BY_ROUND:
      SINK = 0.0
      twins_listed[ord(round)]()
      routine()
      if SUM_ROUND != SINK: checkpoint $round
      check SUM_ROUND == SINK  # same expression, operands, order and count of objects
      if SUM_ROUND != 0.0: inc count_summed
    check count_summed * 5 >= CATALOGUE.len * 4  # law on zeros alone would hold nothing
      # Others sum to 0 in both, as round weight of flat line does, since object lacks that part.


  test "figure of measurand takes its own batches alone, and none where tallier took none":
    const (busy, idle) = (Round.low, Round.high)
    TALLY_ROUNDS.start(is_counting = true)
    var text = ""
    for _ in 1..BATCHES:  # In turns, and busy ones twice, so median of all is busy.
      TALLY_ROUNDS.batch(busy, 1): text = $POOL_GENERAL[0]
      TALLY_ROUNDS.batch(idle, ROUNDS): discard
      TALLY_ROUNDS.batch(busy, 1): text = $POOL_GENERAL[1]
    check nodeFigure(busy, Measure.Copies).getFloat > 0.0 and text.len > 0  # busy ones count
    let counts = nodeMeasurand(idle, is_counting = true)
    for count in ["blocks", "copies", "fills"]:
      check counts[count].kind == JFloat and counts[count].getFloat == 0.0  # idle ones alone

    # Hold time to median taken here, over its own batches, of one object of one round.
    var times: seq[float]
    for age in 0 ..< 3 * BATCHES:
      let row = TALLY_ROUNDS.reading(Unit.Call, age).get.rows[idle]
      if row.calls > 0: times.add row.whole[Measure.Time].get
    check times.len == BATCHES  # each batch left its time, under its own name
    times.sort
    let ns = times[BATCHES div 2] * 1e6 / float(ROUNDS * OBJECTS)
    check abs(nodeMeasurand(idle, is_counting = false)["ns_median"].getFloat - ns) <= 1e-9 * ns
    let halved =
      nodeMeasurand(idle, is_counting = false, [0.1, CLOCK_TIMES / 2.0, CLOCK_TIMES])  # median
    check abs(halved["ns_median"].getFloat - ns / 2.0) <= 1e-9 * ns  # half clock, half cycles

    # Hold busy ones to their own count where idle ones outnumber them, as in ring of three rounds.
    for _ in 1..2*BATCHES: TALLY_ROUNDS.batch(idle, 1): discard
    check nodeFigure(busy, Measure.Copies).getFloat > 0.0  # batch of other name is no zero
    TALLY_ROUNDS.stop()

    TALLY_ROUNDS.start(is_counting = false)
    for _ in 1..BATCHES: TALLY_ROUNDS.batch(idle, 1): discard
    for count in ["blocks", "copies", "fills"]:
      check nodeMeasurand(idle, is_counting = true)[count].kind == JNull  # absent is no zero
    TALLY_ROUNDS.stop()


  test "count that inspector of tallier reads otherwise is finding, either way":
    func read(works: JsonNode, compiler = "gcc 13.3.0"): JsonNode =
      ## Build machine document of wrappers given, counted by compiler named.
      result = document("machine", nodeAlgebra("rga4d", 4, false, 128), %*{
        "nim": "n", "flags": "f", "flags_machine": [], "compiler_c": compiler, "tracer": "t"
      })
      result["measurands"] = works

    let
      works = %*{
        "add": {"instructions": 42, "bytes_read": 264, "bytes_written": 128},
        "norm": {"instructions": 63, "bytes_read": 113, "bytes_written": 168},
      }
      apart = %*{
        "add": {"instructions": 43, "bytes_read": 264, "bytes_written": 136},
        "norm": {"instructions": 63, "bytes_read": 105, "bytes_written": 168},
      }
      fewer = %*{"add": works["add"]}
    check checkInspected(read(works), read(works), "m.json").len == 0  # alike
    let findings = checkInspected(read(works), read(apart), "m.json")
    check findings.len == 3  # two counts above, one below
    check "got `43`, baseline `42`" in findings[0].message  # both counts named
    check "`bytes_written` of `add`" in findings[1].message  # each kind of count is held
    check "`bytes_read` of `norm`" in findings[2].message  # count below is finding too
    check checkInspected(read(works), read(fewer), "m.json").len == 1  # wrapper unread
    check checkInspected(read(fewer), read(works), "m.json").len == 1  # baseline lacks it
    check checkInspected(read(newJObject()), read(works), "m.json").len == 1  # empty baseline
    let other = checkInspected(read(works), read(apart, "gcc 14.2.0"), "m.json")
    check other.len == 1 and "compiler_c" in other[0].message  # build named, and no count


  test "count of tallier is held to bench and to reach of machine, and absent one is finding":
    func counted(blocks, copies, fills: JsonNode, pga = "p"): JsonNode =
      ## Build document of one measurand with counts given, at commit of library given.
      %*{
        "taken": {"nim": "n", "pga": pga, "flags": "f"},
        "measurands": {"add": {"blocks": blocks, "copies": copies, "fills": fills}},
      }

    func benched(allocations: int): JsonNode =
      ## Build runtime document of one measurand with allocations given.
      %*{
        "taken": {"nim": "n", "pga": "p", "flags": "f"},
        "measurands": {"add": {"library": {"allocations": allocations}}},
      }

    func reached(is_shared_reached: bool): JsonNode =
      ## Build machine document of one wrapper with reach given.
      %*{"measurands": {"add": {"is_shared_reached": is_shared_reached}}}

    let (none, some) = (%0.0, %1.0)
    check checkCounted(counted(none, none, none), benched(0), reached(false), "r").len == 0  # alike
    check checkCounted(counted(some, none, none), benched(0), reached(false), "r").len == 1  # block
    check checkCounted(counted(none, some, some), benched(0), reached(false), "r").len == 2  # calls
    check checkCounted(counted(none, some, some), benched(0), reached(true), "r").len == 0  # reach
    check checkCounted(counted(none, none, none), benched(3), reached(false), "r").len == 1
      # block that bench reads and tallier misses
    check checkCounted(counted(some, none, none), benched(3), reached(false), "r").len == 0  # both
    for index in 0..2:  # Each count in turn is one tallier could not take.
      var figures = [none, none, none]
      figures[index] = newJNull()
      let absent = counted(figures[0], figures[1], figures[2])
      check checkCounted(absent, benched(0), reached(false), "r").len == 1  # absent is no zero

    # Hold each document to other: same measurands, and same build.
    let
      zeros = counted(none, none, none)
      bare = %*{"taken": zeros["taken"], "measurands": {}}
      twice = zeros.copy
    twice["measurands"]["norm"] = zeros["measurands"]["add"]
    check checkCounted(bare, benched(0), reached(false), "r").len == 1  # no round
    check checkCounted(twice, benched(0), reached(false), "r").len == 1  # baseline lacks one
    check checkCounted(zeros, bare, reached(false), "r").len == 1  # empty baseline
    let other = checkCounted(counted(some, some, some, "q"), benched(0), reached(false), "r")
    check other.len == 1 and "`pga` differs" in other[0].message  # build named, and no count


  test "time of measurand is least over runs, so load in most of them moves no ratio":
    func run(add, norm: float): JsonNode =
      ## Build document of one timed run of two measurands.
      %*{"measurands": {"add": {"ns_median": add}, "norm": {"ns_median": norm}}}

    let runtime = %*{"measurands": {
      "add": {"library": {"ns_median": 2.0}}, "norm": {"library": {"ns_median": 4.0}}
    }}
    let ratios = ratiosTimed([run(2.4, 8.0), run(90.0, 8.0), run(2.2, 8.0)], runtime)
    check ratios.len == 2 and ratios[0].id == "add" and ratios[1].id == "norm"  # least first
    check abs(ratios[0].ratio - 1.1) < 1e-9 and ratios[1].ratio == 2.0  # 90 and 2.4 left out
    let lacking = %*{"measurands": {"add": {"ns_median": 2.0}}}
    check ratiosTimed([run(2.0, 8.0), lacking], runtime).len == 1  # one run lacks it


  test "times of two hosts give no ratio, since it would tell hosts apart and not programs":
    func timed(host: string): JsonNode =
      ## Build document of one timed run at host given.
      %*{"taken": {"machine": host}, "measurands": {"add": {"ns_median": 2.0}}}

    let runtime = %*{
      "taken": {"machine": "one"}, "measurands": {"add": {"library": {"ns_median": 2.0}}}
    }
    check ratiosTimed([timed("one"), timed("one")], runtime).len == 1  # one host in all
    check ratiosTimed([timed("two"), timed("two")], runtime).len == 0  # bench ran elsewhere
    check ratiosTimed([timed("one"), timed("two")], runtime).len == 0  # one run did
    check hostApart([timed("one"), timed("two"), timed("three")], runtime) == some("two")
      # notice names first host that differs, wherever it stands
    check hostApart([timed("one"), timed("one")], runtime).isNone



suiteInProc "Internal: Gaps":
  const key_wedge = "∧(Multivector,Multivector)"

  func nodeFunction(
    symbol, module: string; is_inline: bool; multiplies, checks, fills_zero, bytes: int
  ): JsonNode =
    ## Build one inspected function.
    let c = Counts(multiplies: multiplies, checks: checks, fills_zero: fills_zero)
    %*{
      "symbol": symbol, "module": module, "params": [], "returns": "", "inline": is_inline,
      "own": nodeCounts(c), "total": nodeCounts(c),
      "movement": nodeBytesMoved(BytesMoved(bytes_moved: bytes)),
    }

  func documentStaticFixture(): JsonNode =
    ## Build static measurements document: two library operators, accessor, reference form.
    result = document(
      "static",
      nodeAlgebra("rga4d", 4, false, 128),
      %*{"date": "2026-09-13", "machine": "m", "nim": "n", "pga": "p", "flags": "f"},
    )
    var functions = newJObject()
    functions[key_wedge] = nodeFunction("∧", "pga/operators", false, 81, 178, 1, 512)
    functions["wedge(Point,Point)"] = nodeFunction("wedge", "reference/rigid3", true, 12, 0, 0, 112)
    functions["~(Multivector)"] = nodeFunction("~", "pga/operators", false, 0, 0, 1, 384)
    functions["[](Multivector,Basis)"] = nodeFunction("[]", "pga/multivectors", true, 0, 0, 0, 136)
    result["functions"] = functions
    result["measurands"] = %*{
      "wedge": {"symbol": "∧", "library": key_wedge, "reference": ""},
      "wedge_point_point": {
        "symbol": "∧", "library": key_wedge, "reference": "wedge(Point,Point)"
      },
      "select_part": {"symbol": "[]", "library": "[](Multivector,Basis)", "reference": ""},
      "transform_point_motor": {
        "symbol": "", "library": "", "reference": "transform(Point,Motor)"
      },
    }
    result["missing"] = newJObject()

  func measurement(ns: float): JsonNode =
    ## Build one bench measurement.
    %*{"ns_median": ns, "ns_min": ns, "allocations": 0, "share_nan": 0.0}

  func documentRuntimeFixture(): JsonNode =
    ## Build runtime measurements document over same measurands.
    result = document(
      "runtime",
      nodeAlgebra("rga4d", 4, false, 128),
      %*{
        "date": "2026-09-13", "machine": "m", "rounds": 3, "objects": 64,
        "is_allocation_measured": true,
      },
    )
    result["measurands"] = %*{
      "wedge": {"library": measurement(24.1), "reference": newJNull()},
      "wedge_point_point": {"library": measurement(24.1), "reference": measurement(1.3)},
      "select_part": {"library": measurement(0.5), "reference": newJNull()},
      "transform_point_motor": {"library": measurement(60.0), "reference": measurement(5.0)},
    }

  let algebras_fixture = @[
    Algebra(
      name: "rga4d",
      measurements_static: documentStaticFixture(),
      measurements_runtime: documentRuntimeFixture(),
    ),
  ]

  func decideRule(rule: Rule, algebras: seq[Algebra], gaps: seq[Gap]): Decision =
    ## Decide cause carrying rule.
    for d in CAUSES:
      if d.rule == rule: return d.decideCause(algebras, gaps)


  test "gaps are decided against reference and against zero":
    let gaps = gapsAlgebra(algebras_fixture[0])
    check gaps.len == 4  # one per measurand
    let by = gaps.mapIt((it.measurand, it)).toTable
    check by["wedge"].status == Status.Over and "checks" in by["wedge"].metrics_over  # absolute
    check "multiplies" notin by["wedge"].metrics_over  # no reference, no relative target
    check by["wedge_point_point"].metrics_over ==
        @["multiplies", "bytes", "fills_zero", "checks", "time"]  # in decided order
    check by["select_part"].status == Status.Met  # nothing spent, nothing exceeded
    check by["transform_point_motor"].metrics_over == @["time"]  # composed expression, timing alone


  test "gap without counts or timing is unmeasured":
    let gaps = gapsAlgebra(
      Algebra(
        name: "rga4d",
        measurements_static: documentStaticFixture(),
        measurements_runtime: nil,
      ),
    )
    let by = gaps.mapIt((it.measurand, it)).toTable
    check by["transform_point_motor"].status == Status.Unmeasured  # nothing to decide on
    check "time" notin by["wedge_point_point"].metrics_over  # no bench, no time verdict


  test "docket keeps identifiers across reorder and allots next to new key":
    var
      gaps = gapsAlgebra(algebras_fixture[0])
      docket = toDocket(nil)
    gaps.assign(docket)
    check gaps[0].id == "G001" and gaps[3].id == "G004" and docket.next == 5  # in order
    gaps.reverse
    var again = toDocket(docket.toJson)
    gaps.assign(again)
    check gaps[0].id == "G004" and gaps[3].id == "G001" and again.next == 5  # never renumbered
    gaps.add Gap(key: "cga5d/wedge", algebra: "cga5d", measurand: "wedge")
    gaps.assign(again)
    check gaps[^1].id == "G005" and again.next == 6  # next number, never one reused


  test "causes are decided by rule with evidence":
    let
      gaps = gapsAlgebra(algebras_fixture[0])
      checks = decideRule(Rule.Checks, algebras_fixture, gaps)
    check checks.status == Status.Over and "1 of 3 library functions" in checks.evidence  # ∧
    check "`" & key_wedge & "` with 178" in checks.evidence  # most
    check decideRule(Rule.Inline, algebras_fixture, gaps).evidence ==
        "no library operator of 2 that a measurand times."  # light `~` is timed by none
    check decideRule(Rule.FillsZero, algebras_fixture, gaps).evidence.startsWith(
      "2 of 3")  # ∧ and ~
    check decideRule(Rule.Terms, algebras_fixture, gaps).evidence == "1 gaps. The widest is " &
        "rga4d/wedge_point_point, which spends 81 multiplies against 12."  # widest gap named
    check decideRule(Rule.Time, algebras_fixture, gaps).evidence ==
        "2 gaps. The worst is rga4d/wedge_point_point, at 24.1 ns against 1.3 ns."  # worst ratio
    check decideRule(Rule.Nan, algebras_fixture, gaps).status == Status.Met  # every share zero
    check decideRule(Rule.Compound, algebras_fixture, gaps).evidence ==
        "rga4d/transform_point_motor."  # composed expression named
    check decideRule(Rule.Missing, algebras_fixture, gaps).status == Status.Met  # nothing missing
    check decideRule(Rule.Cayley, algebras_fixture, gaps).status ==
        Status.Unmeasured  # not readable here


  test "cause on inlining counts operators that a measurand times, and no other":
    # `$` prints and no measurand times it, so it costs no timed call.
    var document = documentStaticFixture()
    document["functions"]["$(Basis)"] = nodeFunction("$", "pga/algebra", false, 0, 0, 0, 0)
    document["measurands"]["reverse"] = %*{
      "symbol": "~", "library": "~(Multivector)", "reference": ""
    }
    let
      algebras = @[Algebra(name: "rga4d", measurements_static: document)]
      inline = decideRule(Rule.Inline, algebras, @[])
    check inline.status == Status.Over
    check inline.evidence == "1 of 3 library operators that a measurand times, for example " &
        "rga4d `~(Multivector)`."  # ∧ and [] timed too; [] is inline, and $ untimed


  test "causes count library functions, never reference or dense form":
    check isModuleLibrary("pga/operators")  # library's own
    check not isModuleLibrary("reference/rigid3")  # typed reference
    check not isModuleLibrary("dense")  # dense form, as bench build names it
    check not isModuleLibrary("pga_benchmark/dense")  # dense form, as test build names it


  test "rendered list fits width and names every gap":
    let (text, docket) = generate(algebras_fixture, toDocket(nil))
    var widest = 0
    for line in text.splitLines: widest = max(widest, runeLen(line))
    check widest <= WIDTH  # form check reads product
    check "| G002 | wedge_point_point | 81/12 | 0/0 | 512/112 | 0/0 | 178/0 | 24.1/1.3 | over |" in
        text  # cells read library/reference
    check "| G004 | transform_point_motor | – | – | – | – | – | 60.0/5.0 | over |" in
        text  # composed expression has no counts
    check "- **D05, over.**" in text and "- **D10, unmeasured.**" in text  # proposal verdicts
    check "Gaps: 4. Over 3, met 1, unmeasured 0." in text  # summary
    check docket.next == 5  # docket grew with gaps


  test "restamped runtime names commit bench ran at":
    var restamped_runtime = documentRuntimeFixture()
    restamped_runtime["taken"]["measured_at"] = %"d9be8ae"
    let
      algebras_carried = @[Algebra(
        name: "rga4d",
        measurements_static: documentStaticFixture(),
        measurements_runtime: restamped_runtime,
      )]
      (text, _) = generate(algebras_carried, toDocket(nil))
      (text_timed, _) = generate(algebras_fixture, toDocket(nil))
    check "It ran at pga `d9be8ae`, which emits the same C as the pin." in
        text.splitWhitespace.join(" ")  # header names commit timed at
    check "emits the same C" notin text_timed  # measured at stamp says nothing more


  test "wrap breaks at spaces within width and indents continuation":
    check wrap("aa bb cc", 5) == @["aa bb", "cc"]  # fits, then breaks
    check wrap("aa bb cc", 5, "  ") == @["aa bb", "  cc"]  # continuation indented
    check wrap("∧∧∧ ∧∧∧", 3) == @["∧∧∧", "∧∧∧"]  # runes, not bytes



suiteInProc "Internal: Markdown":
  test "blocks keep kind, level and line they open on":
    let blocks = parseBlocks(
      "# Title\n\nWhy it is.\nStill why.\n\n- one\n- two\n\n" & "| a | b |\n|---|---|\n| 1 | 2 |\n",
    )
    check blocks.len == 4  # heading, paragraph, bullets, table
    check blocks[0].kind == KindBlock.Heading and blocks[0].level == 1  # title
    check blocks[1].lines == @["Why it is.", "Still why."] and blocks[1].line == 3  # paragraph
    check blocks[2].kind == KindBlock.Bullets and blocks[2].lines == @["one", "two"]  # list
    check blocks[3].kind == KindBlock.Table and blocks[3].lines.len == 3  # rows kept


  test "fence keeps its lines verbatim and closes on run at least as long":
    let blocks = parseBlocks("````nim\nlet a = 1\n```\n  indented\n````\nafter\n")
    check blocks[0].kind == KindBlock.Fence and blocks[0].language == "nim"  # after opening run
    check blocks[0].lines == @["let a = 1", "```", "  indented"]  # shorter run stays inside
    check blocks[1].kind == KindBlock.Paragraph  # fence closed


  test "inline markup renders, and everything else is escaped":
    check renderInline("`a < b` and **b** and _c_") ==
        "<code>a &lt; b</code> and <strong>b</strong> and <em>c</em>"  # three markers
    check renderInline("[site](https://x.y/z?a=1&b=2)") ==
        "<a href=\"https://x.y/z?a=1&amp;b=2\">site</a>"  # link escaped once
    check renderInline("snake_case_name <b>") == "snake_case_name &lt;b&gt;"  # no false italic


  test "table renders header row when second row divides":
    let html = renderBlocks(parseBlocks("| a | b |\n|---|---|\n| 1 | 2 |\n"))
    check "<th>a</th>" in html and "<td>1</td>" in html and "---" notin html  # header split


  test "fenced line takes one line: its newline breaks it, so its span flows inline":
    const shell_html = staticRead("../pages/shell.html")
    check "</span>\n<span class=\"cl\">" in renderFence(@["a", "b"], "")  # copy keeps newline
    for rule in shell_html.split('}'):
      let body = rule.split('{')
      if body.len < 2 or body[^2].strip != "pre.code .cl": continue
      check "display: block" notin body[^1]  # block line after newline doubles each line
    check "pre.code code { padding: 0;" in shell_html  # inline pad would indent first line alone


  test "Nim fence marks keywords, declared name, doc comment, comment, literal and pragma":
    check renderNim("func `∧`*[A: static set[Basis]](m: Of[A]): int {.noinit.} =") ==
        "<span class=\"kw\">func</span> <span class=\"nm\">`∧`</span>*[A: " &
        "<span class=\"kw\">static</span> set[Basis]](m: Of[A]): int " &
        "<span class=\"pr\">{.noinit.}</span> ="  # name after declaring keyword alone
    check renderNim("  ## Read `B` < 2.") ==
        "  <span class=\"doc\">## Read `B` &lt; 2.</span>"  # doc comment whole, escaped
    check renderNim("let s = \"# no \\\" end\"  # yes") ==
        "<span class=\"kw\">let</span> s = " &
        "<span class=\"st\">&quot;# no \\&quot; end&quot;</span>  " &
        "<span class=\"cm\"># yes</span>"  # hash in literal opens no comment
    check renderNim("format(proc(m: K))") ==
        "format(<span class=\"kw\">proc</span>(m: K))"  # keyword whole word, type names none


  test "fence marks Nim alone, and shell colours each mark it makes":
    const shell_html = staticRead("../pages/shell.html")
    check "<span class=\"kw\">func</span>" in renderFence(@["func a"], "nim")  # Nim marked
    check "class=\"kw\"" notin renderFence(@["func a"], "")  # other language stays plain
    for class in ["kw", "nm", "doc", "cm", "st", "pr"]:
      check "pre.code ." & class & ", .diff ." & class & " {" in shell_html  # drawn, in diff too



suiteInProc "Internal: Definitions":
  const source = """## Module doc.

import std/strutils

type  ## Kinds of thing.
  Kind* = enum  ## Kinds.
    A, B
  Thing* = object
    field: int

const LIMIT = 3  ## Limit.

func f*(x: int): int =
  ## Double x.
  x * 2

when defined(fast):
  func `+`(
    a: int
  ): int =
    ## Triple a.
    a * 3

suite "S":
  test "t":
    check true

defineIt(
  name = "x",
)"""


  test "definitions split routines, members, imports and statements, under when and suite":
    let found = splitDefinitions(source.splitLines)
    check found.mapIt(it.kind & " " & it.name) == @[
      "doc module", "import ", "type Kind", "type Thing", "const LIMIT", "func f", "func +",
      "test t", "statement defineIt( name = \"x\", )",
    ]  # section members apart, operator unticked, statement named by its head
    check found[5].head.len == 1 and found[5].doc == @["  ## Double x."] and
        found[5].body == @["  x * 2"]  # head, doc and body apart
    check found[6].head.len == 3 and found[6].context == "when defined(fast)"  # head spans lines
    check found[7].context == "suite \"S\""  # test under its suite
    check found[3].first == 7 and found[3].body == @["    field: int"]  # member keeps its fields


  test "pairs by same head first, then in order, and removed stands after what it followed":
    let
      before = splitDefinitions(@[
        "func a(x: int): int = x", "func a(x: float): float = x", "func b(): int = 1",
        "func d(): int = 2",
      ])
      after = splitDefinitions(@[
        "func a(x: float): float = -x", "func a(x: int): int = x", "func c(): int = 1",
        "func d(): int = 2",
      ])
    check pairDefinitions(before, after).mapIt((it.before, it.after)) ==
        @[(1, 0), (0, 1), (2, -1), (-1, 2), (3, 3)]  # overloads by head, rename as two


suiteInProc "Internal: Changes":
  const
    record = "changes/sign.md"
    library = "let x = 1\nlet y = 2\nlet z = 1\n"


  test "change reads title, why and edits in order":
    let (change, findings) = parseChange(
      record,
      "# Sign\n\nWhy.\n\n## Edit `pga/a.nim`\n\n" &
      "FENCEnim\nlet y = 2\nFENCE\n\nFENCEnim\nlet y = 3\nFENCE\n".replace("FENCE", "```"),
    )
    check findings.len == 0  # well formed
    check change.title == "Sign" and change.why.len == 1  # title and why
    check change.edits.len == 1 and change.edits[0].path == "pga/a.nim"  # one edit
    check change.edits[0].quote == "let y = 2"  # first fence quotes
    check change.edits[0].replacement == "let y = 3"  # second fence replaces


  test "quote found once is replaced; found twice or nowhere is finding":
    var files = {"pga/a.nim": library}.toTable
    let
      once = Change(edits: @[Edit(path: "pga/a.nim", quote: "let y = 2", replacement: "let y = 3")])
      twice = Change(edits: @[Edit(path: "pga/a.nim", quote: " = 1", replacement: " = 4", line: 5)])
      nowhere = Change(edits: @[Edit(path: "pga/a.nim", quote: "let w", replacement: "")])
    check applyChange(files, once, record).len == 0  # applies
    check files["pga/a.nim"] == "let x = 1\nlet y = 3\nlet z = 1\n"  # replaced in place
    let ambiguous = applyChange(files, twice, record)
    check ambiguous.len == 1 and ambiguous[0].render ==
        record & ":5: Quote must occur once in `pga/a.nim`; got `2`."  # never guess
    check applyChange(files, nowhere, record).len == 1  # stale quote


  test "quote that is no whole lines is finding, so it leaves no rest of line behind":
    const held = "export a\nexport b except c\n\nlet d = 1\n"
    # Each quote stands once: cut before, cut after, then blank line that file lacks at each end.
    for (quote, line) in [
      ("b except c", 2),
      ("export b", 2),
      ("xport a", 1),
      ("export a\n", 1),
      ("\nexport b except c", 1),
      ("let d = 1\n", 4),
    ]:
      var files = {"pga.nim": held}.toTable
      let
        change = Change(edits: @[Edit(path: "pga.nim", quote: quote, replacement: "e", line: 5)])
        why = applyChange(files, change, record)
      checkpoint quote
      check why.len == 1 and why[0].render == record &
          ":5: Quote must hold whole lines of `pga.nim`; got part of them at line `" & $line & "`."
      check files["pga.nim"] == held  # left as it stood
    # Each quote holds whole lines: first, one with its blank line, last, and last of open file.
    for (text, quote, after) in [
      (held, "export a", "e\nexport b except c\n\nlet d = 1\n"),
      (held, "export b except c\n", "export a\ne\nlet d = 1\n"),
      (held, "\nlet d = 1", "export a\nexport b except c\ne\n"),
      ("export a\nexport b", "export b", "export a\ne"),
    ]:
      var files = {"pga.nim": text}.toTable
      let change = Change(edits: @[Edit(path: "pga.nim", quote: quote, replacement: "e")])
      checkpoint quote
      check applyChange(files, change, record).len == 0 and files["pga.nim"] == after


  test "whole-file replacement holds to digest of file at pin":
    var files = {"pga/a.nim": library}.toTable
    let
      fresh = Change(
        edits: @[
          Edit(
            kind: KindEdit.Replace,
            path: "pga/a.nim",
            replacement: "new\n",
            digest: digest(library),
          ),
        ],
      )
      stale = Change(
        edits: @[
          Edit(kind: KindEdit.Replace, path: "pga/a.nim", replacement: "new\n", digest: "0"),
        ],
      )
    check applyChange(files, stale, record).len == 1  # file moved on at head
    check applyChange(files, fresh, record).len == 0 and files["pga/a.nim"] == "new\n"  # replaced


  test "new file is added where absent; file standing at its path is finding":
    let (change, findings) = parseChange(
      record,
      "# Sign\n\n## Add `pga/b.nim`\n\nFENCEnim\nlet b = 1\nFENCE\n".replace("FENCE", "```"),
    )
    check findings.len == 0 and change.edits.len == 1  # well formed
    check change.edits[0].kind == KindEdit.Add and change.edits[0].path == "pga/b.nim"  # new file
    var files = {"pga/a.nim": library}.toTable
    check applyChange(files, change, record).len == 0  # applies
    check files["pga/b.nim"] == "let b = 1\n"  # added whole
    check files["pga/a.nim"] == library  # other file untouched
    let again = applyChange(files, change, record)
    check again.len == 1 and "holds file already" in again[0].message  # never overwrite


  test "section that is neither edit, replace nor add is finding":
    let (_, findings) = parseChange(record, "# Sign\n\n## Rename things\n")
    check findings.len == 1 and "neither Edit, Replace nor Add" in findings[0].message  # malformed



suiteInProc "Internal: Notes":
  const
    record = "marginalia/notes.md"
    source = "Notes.\n\n## Odd grade\n\n`pga/a.nim` · decide\n\n" &
        "FENCEnim\nlet y = 2\nFENCE\n\nSay why.\n"


  test "note reads title, file, status, quote and body":
    let (notes, findings) = parseNotes(record, source.replace("FENCE", "```"))
    check findings.len == 0 and notes.lead.len == 1 and notes.items.len == 1  # one note
    let note = notes.items[0]
    check note.title == "Odd grade" and note.path == "pga/a.nim"  # heading, then file
    check note.status == "decide"  # verdict after file
    check note.quote == "let y = 2" and note.body.len == 1  # anchor and body


  test "anchor is located at pin, and stale anchor is finding":
    let
      (notes, _) = parseNotes(record, source.replace("FENCE", "```"))
      files = {"pga/a.nim": "let x = 1\nlet y = 2\n"}.toTable
      moved = {"pga/a.nim": "let y = 3\n"}.toTable
    check checkAnchors(notes, files, record).len == 0  # quote found once
    check notes.items[0].lineAt(files) == 2  # located where it stands
    check checkAnchors(notes, moved, record).len == 1  # quote gone from library



suiteInProc "Internal: Head":
  const pin = "bd6b23c590d7e1da91a1ea288a1a4b94dedbf315"


  test "pin passes when library tree is head's, whatever repository commit":
    check checkHead(pin, "tree1", "ffffffff", "tree1", "atlas.lock").len == 0  # same tree
    let lag = checkHead(pin, "tree1", "ffffffff", "tree2", "atlas.lock")
    check lag.len == 1 and "Pin lags library head" in lag[0].message  # library moved
    check checkHead(pin, "tree1", "", "", "atlas.lock").len == 1  # head unread is finding


  test "commit of library is read by its directory, wherever it stands in lock":
    const
      directory = "replications.mraxilus.gitlab.com"
      held = staticRead("../atlas.lock")
    let
      locked = %*{"items": {"aaa": {"commit": "1111111"}, directory: {"commit": pin}}}
      bare = %*{"items": {"aaa": {"commit": "1111111"}}}
    check locked.commitLocked(directory) == pin  # second item, which reader by place misses
    check bare.commitLocked(directory) == ""  # other package alone
    check newJObject().commitLocked(directory) == ""  # no items
    check parseJson(held).commitLocked(directory).len == pin.len  # lock as committed


  test "package file requires each commit that lock holds":
    func countRequired(package: string, lock: JsonNode): int =
      ## Count items of lock whose URL and commit package file requires, commit by its first digits.
      ##   Project of this repository is required by name, which its URL with folder marks.
      ##   Item that package file requires twice counts as none, since two lines can disagree.
      const digits_min = 7  #  Bound digits of commit, as this project writes them.
      for name, item in lock["items"].pairs:
        let
          url = item["url"].getStr
          required = if "?subdir=" in url: name else: url
          parts = package.split("\nrequires \"" & required)
          commit = "#" & item["commit"].getStr
        if parts.len != 2: continue
        let named = parts[1].split('"')[0]
        if named.len > digits_min and commit.startsWith(named): inc result

    const
      package = staticRead("../pga_benchmark.nimble")
      lock = staticRead("../atlas.lock")
    let held = parseJson(lock)
    check held["items"].len > 0  # lock names library, so law below reads something
    check countRequired(package, held) == held["items"].len  # both files, as committed

    # Hold mistake as review of whole project found it, at `4cdd7d6` (#1552).
    const
      url = "https://gitlab.com/mraxilus/replications"
      line_found = "\nrequires \"" & url & "#3d9696e\"\n"
      line_fixed = "\nrequires \"" & url & "#7ef9f4d\"\n"
    let found = %*{
      "items": {"pga": {"url": url, "commit": "7ef9f4dbfaaad9c229feee3787e16f25b612ab63"}}
    }
    check countRequired(line_found, found) == 0  # other commit
    check countRequired(line_fixed, found) == 1  # first digits
    check countRequired(line_fixed & line_found, found) == 0  # second line disagrees
    check countRequired("\nrequires \"" & url & "#7ef9\"\n", found) == 0  # too few digits
    check countRequired("\nrequires \"" & url & "\"\n", found) == 0  # no commit

    # Hold project of this repository, which package file names and lock locates by folder.
    let named = %*{
      "items": {
        "tallier": {"url": "https://x/delegations?subdir=curator%2Ftallier", "commit": "7dbdfb6fc8"}
      }
    }
    check countRequired("\nrequires \"tallier#7dbdfb6fc8\"\n", named) == 1  # by name
    check countRequired("\nrequires \"tallier#0002fbb440\"\n", named) == 0  # other commit


  test "measurement and evaluation must be taken at pin":
    let
      fresh = %*{"taken": {"pga": pin}, "edits_digest": "d1"}
      stale = %*{"taken": {"pga": "0bc4655"}, "edits_digest": "d1"}
    check checkStamp(fresh, pin, "baseline/runtime_rga4d.json").len == 0  # at pin
    check checkStamp(stale, pin, "baseline/runtime_rga4d.json").len == 1  # re-take
    check checkEvaluation(fresh, pin, "d1", "evaluations/sign.json").len == 0  # current
    check checkEvaluation(fresh, pin, "d2", "evaluations/sign.json").len == 1  # edits changed since


  test "built page must match digest it was published at, and README its URL":
    let
      built = {"docket": "a1", "marginalia": "b2"}.toTable
      publications = %*{
        "docket": {"url": "https://x/1", "digest": "a1"},
        "marginalia": {"url": "https://x/2", "digest": "b0"},
        "retired": {"url": "https://x/3", "digest": "c3"},
      }
      readme = "Pages: https://x/1 and https://x/2 and https://x/3."
      findings = checkPublished(built, publications, readme, "pages/published.json")
    check findings.len == 2  # marginalia changed, retired page left in publications
    check "`marginalia`" in findings[0].message or
        "`marginalia`" in findings[1].message  # changed page named
    check checkPublished(built, publications, "Pages: https://x/1.", "p").len == 4  # URLs unnamed


  test "digest of C reads every file by name, and leaves pin's commit out":
    let
      at_pin = @[("b.nim.c", "x = \"" & pin & "\";"), ("a.nim.c", "y")]
      at_head = @[("a.nim.c", "y"), ("b.nim.c", "x = \"ffff\";")]
    check digestSources(at_pin, pin) == digestSources(at_head, "ffff")  # order and commit aside
    check digestSources(at_pin, pin) != digestSources(@[("a.nim.c", "y")], pin)  # file gone
    check digestSources(@[("a.nim.c", "y")], pin) !=
        digestSources(@[("a.nim.c", "z")], pin)  # one byte of C moved


  test "digest names type hashes by order, so checkouts at two paths take one digest":
    let
      here = @[("a.nim.c", "typedef struct tyObject_M__IkjEFFLcwCB5cipET7bBTw M;\nM x;")]
      there = @[("a.nim.c", "typedef struct tyObject_M__Y6c3NLon59ae9aWWHEZFTy0Q M;\nM x;")]
      reshaped = @[("a.nim.c", "typedef struct tyObject_M__Y6c3NLon59ae9aWWHEZFTy0Q M;\nM y;")]
    check digestSources(here, pin) == digestSources(there, pin)  # hash alone differs
    check digestSources(here, pin) != digestSources(reshaped, pin)  # body still counts
    check digestSources(@[("a.nim.c", "f__u12();")], pin) !=
        digestSources(@[("a.nim.c", "f__u13();")], pin)  # short suffix is no hash


  test "digest leaves out header full build writes, so it reads as C alone at any path":
    const
      generated = "/* Generated by Nim Compiler v2.3.1 */\n"
      body = "#define NIM_INTBITS 64\nint x;\n"
      here = "/* Compiled for: Linux, amd64, gcc */\n/* Command for C compiler:\n" &
          "   gcc -c -O3 -o /a/cache/@ma.nim.c.o /a/cache/@ma.nim.c */\n"
      there = "/* Compiled for: Linux, amd64, gcc */\n/* Command for C compiler:\n" &
          "   gcc -c -O3 -o /b/c/cache/@ma.nim.c.o /b/c/cache/@ma.nim.c */\n"
    let alone = digestSources(@[("a.nim.c", generated & body)], pin)
    check digestSources(@[("a.nim.c", generated & here & body)], pin) == alone  # full build
    check digestSources(@[("a.nim.c", generated & there & body)], pin) == alone  # other path
    check digestSources(@[("a.nim.c", generated & body & "int y;\n")], pin) != alone  # body


  test "restamp moves stamp only where builds emit C figures were timed on":
    const old = "0bc4655"
    let
      digests = %*{"plain": "d1", "alloc": "d2"}
      timed = %*{"taken": {"pga": old, "date": "2026-10-03"}, "digest_c": digests}
      moved = restamped(timed, digests, pin)
    check checkRestamp(digests, digests, old, pin, "r.json", "run `bench`").len == 0  # same C
    check checkRestamp(digests, %*{"plain": "d1", "alloc": "d3"}, old, pin, "r.json",
      "run `bench`").len == 1  # one build moved
    check checkRestamp(nil, digests, pin, pin, "r.json", "run `bench`").len == 0  # at pin, first
    check checkRestamp(nil, digests, old, pin, "r.json", "run `bench`").len == 1  # away, none
    check checkRestamp(nil, digests, "", pin, "r.json", "run `bench`").len == 1  # edits moved
    check moved{"taken", "pga"}.getStr == pin  # stamp at pin
    check moved{"taken", "measured_at"}.getStr == old  # names commit timed at
    check moved{"taken", "date"}.getStr == "2026-10-03"  # date of timing kept
    check restamped(moved, digests, "ffff"){"taken", "measured_at"}.getStr == old  # first stays
    check not restamped(%*{"taken": {"pga": pin}}, digests, pin)["taken"].hasKey(
      "measured_at")  # backfill at own pin
    check stampMoved(%*{"pga": old}, pin)["pga"].getStr == pin  # stamp alone


  test "evaluation at pin with digest at every algebra leaves restamp nothing to move":
    let
      done = %*{"taken": {"pga": pin}, "edits_digest": "d1",
        "algebras": {"rga4d": {"digest_c": {"pristine": "a", "changed": "b"}}}}
      bare = %*{"taken": {"pga": pin}, "edits_digest": "d1", "algebras": {"rga4d": {}}}
    check done.isRestamped(pin, "d1")  # nothing to move
    check not bare.isRestamped(pin, "d1")  # digest to take
    check not done.isRestamped(pin, "d2")  # edits moved
    check not done.isRestamped("ffff", "d1")  # pin moved


  test "restamped figures name commit they were measured at":
    check pinMeasured(%*{"pga": pin}) == ""  # measured at stamp
    check pinMeasured(%*{"pga": pin, "measured_at": "0bc4655aa"}) ==
        "<code>0bc4655</code>"  # restamped
    check pinMeasured(nil) == ""  # no stamp



suiteInProc "Internal: Proposals":
  const
    directory_sign = "proposals/01-sign"
    shape = "\n**What it is.** It.\n\n**What it is for.** For.\n\n**What it costs.** Cost.\n" &
      "\n## Problem\n\n## Idea\n\n## Alternatives\n\n## Costs\n\n## Open decisions\n" &
      "\n## Landing\n\n## Evidence\n"
      ## Hold argument of standard shape, after its title.
    record_sign = "# P01: Sign\n" & shape

  func numbered(
    number: int;
    status = "proposed";
    bases: seq[int] = @[];
    compiler = "nim";
    change, change_nimony = "";
  ): Proposal =
    ## Read well-formed proposal at number, with status, building on proposals `bases` number.
    let
      directory = "proposals/" & align($number, 2, '0') & "-p" & $number
      heading = "# P" & align($number, 2, '0') & ": P\n"
    parseProposal(
      heading,
      change,
      %*{
        "status": status,
        "implemented_in": "abc",
        "builds_on": bases.mapIt("p" & $it),
        "compiler": compiler,
        "claims": [],
      },
      directory,
      change_nimony,
    )[0]


  test "summary is three labelled paragraphs and sections are seven, in order, else finding":
    let
      claims = %*{"status": "proposed", "builds_on": [], "claims": []}
      (_, loose) = parseProposal("# P01: Sign\n\nWhy.\n", "", claims, directory_sign)
      (_, swapped) = parseProposal(
        record_sign.replace("## Problem", "## Spare").replace("## Idea", "## Problem")
          .replace("## Spare", "## Idea"),
        "",
        claims,
        directory_sign,
      )
    check loose.len == 2 and "`unlabelled paragraph`" in loose[0].message  # summary needs labels
    check "got ``" in loose[1].message  # sections absent
    check swapped.len == 1 and "got `Idea`, `Problem`, `Alternatives`" in swapped[0].message
      # order


  test "proposal reads number, title, status, base proposals and claims of every known kind":
    let
      claims = %*{"status": "proposed", "builds_on": ["base"], "claims": [{"kind": "suites"},
        {"kind": "build", "algebra": "rga6d", "metric": "peakmem", "at_most": 0.7},
        {"kind": "program", "path": "p.nim", "algebras": ["rga4d"]}]}
      (proposal, findings) = parseProposal(record_sign, "", claims, directory_sign)
    check findings.len == 0 and proposal.title == "Sign"  # well formed, citation read off
    check proposal.number == 1 and proposal.name == "sign"  # number, then name, from path
    check proposal.citation == "P01" and not proposal.isFrozen  # cited as RFC is
    check proposal.builds_on == @["base"] and proposal.claims.len == 3  # bases and claims
    check proposal.programs == @["proposals/01-sign/p.nim"]  # program beside its proposal
    let
      claims_base = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "program", "path": "a.nim", "algebras": ["rga4d"]}]}
      (base, _) = parseProposal("# P04: Base\n\nWhy.\n", "", claims_base, "proposals/04-base")
    check programs([base, proposal]) ==
      @["proposals/04-base/a.nim", "proposals/01-sign/p.nim"]  # base first, then own


  test "unknown claim, missing title and claims that are not JSON are findings":
    let
      odd = %*{"status": "proposed", "builds_on": [], "claims": [{"kind": "vibes"}]}
      (_, unknown) = parseProposal(record_sign, "", odd, directory_sign)
      (_, untitled) = parseProposal(
        "Why.\n",
        "",
        %*{"status": "proposed", "builds_on": [], "claims": []},
        directory_sign,
      )
      (_, broken) = parseProposal(record_sign, "", nil, directory_sign)
    check unknown.len == 1 and "`vibes`" in unknown[0].message  # never skipped in silence
    check untitled.len == 1 and untitled[0].path == directory_sign & "/proposal.md"  # needs title
    check broken.len == 1 and broken[0].path == directory_sign & "/claims.json"  # needs object


  test "reference link is finding, since page renders it as its raw text":
    const definitions = [  # Six definitions of P11 before links went inline, as one paragraph.
      "[rigid]: https://rigidgeometricalgebra.org/wiki/index.php?title=Unitization",
      "[point]: https://rigidgeometricalgebra.org/wiki/index.php?title=Point",
      "[hestenes]: https://davidhestenes.net/geocalc/pdf/OldWine.pdf",
      "[mann]: https://cs.uwaterloo.ca/~smann/Papers/AGACSE12b.pdf",
      "[keninck]: https://arxiv.org/pdf/2206.07496",
      "[hitzer]: https://arxiv.org/pdf/1306.1660",
    ]
    let
      claims = %*{"status": "proposed", "builds_on": [], "claims": []}
      text_p11 = record_sign & "\n" & definitions.join("\n") & "\n"
      line_first = text_p11.splitLines.find(definitions[0]) + 1
      (_, findings_p11) = parseProposal(text_p11, "", claims, directory_sign)
      text_list = record_sign & "\n- [s]: https://x.y/z\n"
      (_, findings_list) = parseProposal(text_list, "", claims, directory_sign)
      (_, findings_tight) = parseProposal(
        record_sign & "\n[s]:https://x.y/z\n", "", claims, directory_sign)
    check findings_p11.len == definitions.len  # P11 showed all six raw
    for k, finding in findings_p11:
      check finding.line == line_first + k  # each definition at its own line
      check "`" & definitions[k] & "`" in finding.message
    check findings_list.len == 1 and
        findings_list[0].line == text_list.splitLines.find("- [s]: https://x.y/z") + 1
      # list item renders raw too; line list opens on
    check findings_tight.len == 1  # colon needs no space after it

    # Keep lines page renders as written free of findings: inline link, then near misses.
    for text in [
      "See [site](https://x.y/z).",
      "[site](https://x.y/z) cites x]: y",
      "[]: https://x.y/z",
      "[s]:",
      "See x]: y",
    ]:
      checkpoint "text: `" & text & "`"
      let (_, findings) = parseProposal(
        record_sign & "\n" & text & "\n", "", claims, directory_sign)
      check findings.len == 0


  test "suites or program claim builds with its defines, and defines elsewhere are findings":
    let
      defined = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "suites", "defines": ["pga.float_width=32"]},
        {"kind": "program", "path": "p.nim", "algebras": ["rga4d"], "defines": ["a=1", "b=2"]}]}
      (proposal, findings) = parseProposal(record_sign, "", defined, directory_sign)
      misplaced = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "tables", "pairs": [], "algebras": ["rga4d"], "defines": ["a=1"]}]}
      unformed = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "suites", "defines": ["pga.float_width"]}, {"kind": "suites", "defines": "a=1"}]}
    check findings.len == 0 and proposal.claims.len == 2  # both kinds take defines
    check flagsDefine(proposal.claims[0]) == @["-d:pga.float_width=32"]  # spelled as flag
    check flagsDefine(proposal.claims[1]) == @["-d:a=1", "-d:b=2"]  # in order named
    check flagsDefine(%*{"kind": "suites"}).len == 0  # claim naming none builds as default
    check parseProposal(record_sign, "", misplaced, directory_sign)[1].len == 1  # other kind
    check parseProposal(record_sign, "", unformed, directory_sign)[1].len == 2  # each form


  test "tables claim compares terms in order or sorted, and terms elsewhere are findings":
    let
      named = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "tables", "pairs": [], "algebras": ["rga4d"], "terms": "sorted"},
        {"kind": "tables", "pairs": [], "algebras": ["rga4d"], "terms": "order"}]}
      (proposal, findings) = parseProposal(record_sign, "", named, directory_sign)
      misplaced = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "suites", "terms": "sorted"}]}
      unformed = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "tables", "pairs": [], "algebras": ["rga4d"], "terms": "net"},
        {"kind": "tables", "pairs": [], "algebras": ["rga4d"], "terms": 1}]}
    check findings.len == 0 and proposal.claims.len == 2  # both ways known
    check parseProposal(record_sign, "", misplaced, directory_sign)[1].len == 1  # other kind
    check parseProposal(record_sign, "", unformed, directory_sign)[1].len == 2  # each form


  test "tables or build claim compares against pin or base, and against elsewhere is finding":
    let
      named = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "tables", "pairs": [], "algebras": ["rga4d"], "against": "base"},
        {"kind": "tables", "pairs": [], "algebras": ["rga4d"], "against": "pin"},
        {"kind": "build", "algebra": "cga5d", "metric": "peak", "at_most": 1.5, "against": "base"},
        {"kind": "build", "algebra": "cga5d", "metric": "peak", "at_most": 1.5, "against": "pin"}]}
      (proposal, findings) = parseProposal(record_sign, "", named, directory_sign)
      unformed = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "tables", "pairs": [], "algebras": ["rga4d"], "against": "head"},
        {"kind": "build", "algebra": "cga5d", "metric": "peak", "at_most": 1.5, "against": 1}]}
      found_unformed = parseProposal(record_sign, "", unformed, directory_sign)[1]
    check findings.len == 0 and proposal.claims.len == 4  # both sides on both kinds
    check proposal.claims.getElems.mapIt(it.isAgainstBase) == @[true, false, true, false]
    check not isAgainstBase(%*{"kind": "tables"})  # claim naming neither compares against pin
    for kind in KINDS_CLAIM:
      if kind in ["tables", "build"]: continue
      let
        placed = %*{"status": "proposed", "builds_on": [], "claims": [
          {"kind": kind, "against": "base"}]}
        found = parseProposal(record_sign, "", placed, directory_sign)[1]
      check found.len == 1 and "Against" in found[0].message  # no other kind has pristine side
    check found_unformed.len == 2 and
        found_unformed.allIt("`pin` or `base`" in it.message)  # each form


  test "program claim spells command and extension of its backend, JS for Node; no other kind":
    let
      named = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "program", "path": "p.nim", "algebras": ["rga4d"], "backend": "js"},
        {"kind": "program", "path": "q.nim", "algebras": ["rga4d"], "backend": "c"}]}
      (proposal, findings) = parseProposal(record_sign, "", named, directory_sign)
      unknown = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": "program", "path": "p.nim", "algebras": ["rga4d"], "backend": "wasm"}]}
    check findings.len == 0 and proposal.claims.len == 2  # both backends known
    check commandBackend(proposal.claims[0]) == @["js", "-d:nodejs"]  # JS runs under Node
    check commandBackend(proposal.claims[1]) == @["c"]
    check commandBackend(%*{"kind": "program"}) == @["c"]  # claim naming none builds C
    check extensionBackend(proposal.claims[0]) == ".js"  # Node reads script by extension
    check extensionBackend(proposal.claims[1]) == ""
    for kind in KINDS_CLAIM:
      if kind == "program": continue
      let placed = %*{"status": "proposed", "builds_on": [], "claims": [
        {"kind": kind, "backend": "js"}]}
      let found = parseProposal(record_sign, "", placed, directory_sign)[1]
      check found.len == 1 and "Backend" in found[0].message  # no other kind builds on one
    check parseProposal(record_sign, "", unknown, directory_sign)[1].len == 1  # two backends


  test "path without number, title without citation and unknown status are findings":
    let
      claims = %*{"status": "proposed", "builds_on": [], "claims": []}
      (_, unnumbered) = parseProposal(record_sign, "", claims, "proposals/sign")
      (_, uncited) = parseProposal("# Sign\n" & shape, "", claims, directory_sign)
      (_, unplaced) =
        parseProposal(
          record_sign,
          "",
          %*{"status": "dreamt", "builds_on": [], "claims": []},
          directory_sign,
        )
    check unnumbered.len == 2  # path lacks number, so title cites none it could match
    check "`01-sign`" in unnumbered[0].message  # names form path needs
    check uncited.len == 1 and "`P01: `" in uncited[0].message  # title opens with citation
    check unplaced.len == 1 and "`dreamt`" in unplaced[0].message  # four statuses only


  test "implemented proposal needs its commit, and implemented or withdrawn is frozen":
    let
      (bare, why) = parseProposal(
        record_sign,
        "",
        %*{"status": "implemented", "builds_on": [], "claims": []},
        directory_sign,
      )
    check why.len == 1 and "`implemented_in`" in why[0].message  # commit it landed in
    check bare.isImplemented and bare.isFrozen  # frozen as well
    check numbered(1, "withdrawn").isFrozen and not numbered(1, "withdrawn").isImplemented
    check numbered(1, "implemented").implemented_in == "abc"  # commit read from claims


  test "numbers are unique and gapless, so none is freed or taken twice":
    check checkNumbers([numbered(1), numbered(2)]).len == 0  # one, then two
    check checkNumbers([numbered(1), numbered(1)]).len == 1  # taken twice
    let skipped = checkNumbers([numbered(1), numbered(3)])
    check skipped.len == 1 and "`P02`" in skipped[0].message  # two was freed


  test "deferred proposal is frozen, and top block counts down from P98 apart from running one":
    let deferred = numbered(98, "deferred")
    check deferred.isDeferred and deferred.isFrozen and not deferred.isImplemented
      # tested apart, and no longer applied at pin
    check checkNumbers([numbered(1), numbered(2), numbered(98)]).len == 0  # two blocks, no gap
    let
      skipped = checkNumbers([numbered(1), numbered(98), numbered(96)])
      unopened = checkNumbers([numbered(1), numbered(97)])
    check skipped.len == 1 and "`P97`" in skipped[0].message  # top block counts down
    check unopened.len == 1 and "`P98`" in unopened[0].message  # top block opens at P98
    check checkNumbers([numbered(1), numbered(99)]).len > 0  # P99 cites P21, so it stays free


  test "proposal for Nimony is proposed and tested apart, and unknown compiler is finding":
    func compiled(compiler: JsonNode): (Proposal, seq[Finding]) =
      ## Read well-formed proposal that names compiler.
      let claims = %*{"status": "proposed", "compiler": compiler, "builds_on": [], "claims": []}
      parseProposal(record_sign, "", claims, directory_sign)

    let
      (port, why_port) = compiled(%"nimony")
      (_, why_unknown) = compiled(%"nim3")
    check why_port.len == 0 and port.compiler == Compiler.Nimony
    check port.isTestedApart and not port.isFrozen and not port.isDeferred
      # evaluation leaves it out, and its change still applies at pin
    check compiled(%"nim")[0].compiler == Compiler.Nim
    let silent =
      parseProposal(record_sign, "", %*{"status": "proposed", "builds_on": [], "claims": []},
        directory_sign)[0]
    check silent.compiler == Compiler.Nim and not silent.isTestedApart  # names none, so Nim
    check numbered(98, "deferred").isTestedApart  # release it waits on builds it, not Nim
    check why_unknown.len == 1 and "nim3" in why_unknown[0].message  # names unknown one
    for odd in [newJNull(), %3, %["nimony"]]:
      check compiled(odd)[1].len == 1  # compiler that is no string is finding, never Nim


  test "builds on must list names, and absent list is finding, since proposal states its bases":
    let
      (_, single) = parseProposal(
        record_sign,
        "",
        %*{"status": "proposed", "builds_on": "base", "claims": []},
        directory_sign,
      )
      (_, silent) =
        parseProposal(record_sign, "", %*{"status": "proposed", "claims": []}, directory_sign)
    check single.len == 1 and "`\"base\"`" in single[0].message  # string is no list
    check silent.len == 1 and "`none`" in silent[0].message  # silence states nothing


  test "dependencies come each after its bases, once, so diamond applies four changes in order":
    let
      diamond = [numbered(1), numbered(2, bases = @[1]), numbered(3, bases = @[1]),
        numbered(4, bases = @[3, 2])]
      (order, findings) = dependencies(diamond, diamond[3])
    check findings.len == 0 and order.mapIt(it.name) == @["p1", "p3", "p2"]  # base first, once
    check dependencies(diamond, diamond[0])[0].len == 0  # root needs nothing
    check dependents(diamond, diamond[0]).mapIt(it.name) == @["p2", "p3", "p4"]  # downstream
    check dependents(diamond, diamond[2]).mapIt(it.name) == @["p4"]  # through one edge
    check dependents(diamond, diamond[3]).len == 0  # leaf blocks nothing
    check basesToward(diamond, diamond[3], diamond[0]).mapIt(it.name) == @["p2", "p3"]
      # reached through both, in number order
    check basesToward(diamond, diamond[3], diamond[1]).len == 0  # direct base needs no path


  test "implemented base drops out, and cycle, unknown, withdrawn or deferred base is finding":
    let
      landed = [numbered(1, "implemented"), numbered(2, bases = @[1])]
      looped = [numbered(1, bases = @[2]), numbered(2, bases = @[1])]
      lost = [numbered(1, bases = @[7])]
      dropped = [numbered(1, "withdrawn"), numbered(2, bases = @[1])]
      waiting = [numbered(98, "deferred"), numbered(1, bases = @[98])]
      (cycle, why_cycle) = dependencies(looped, looped[0])
      (_, why_lost) = dependencies(lost, lost[0])
      (_, why_dropped) = dependencies(dropped, dropped[1])
      (_, why_waiting) = dependencies(waiting, waiting[1])
    let (held, why_held) = dependencies(landed, landed[1])
    check held.len == 0 and why_held.len == 0  # library holds base
    check dependents(landed, landed[0]).len == 0  # rejecting landed one blocks nothing
    check cycle.mapIt(it.name) == @["p2"] and why_cycle.len == 1  # walk stops, once
    check "cycle" in why_cycle[0].message and why_cycle[0].path == looped[0].directory
    check why_lost.len == 1 and "`p7`" in why_lost[0].message  # names unknown base
    check why_dropped.len == 1 and "`P01`" in why_dropped[0].message  # cites withdrawn one
    check why_dropped[0].message.startsWith("Proposal builds on withdrawn proposal")
      # names status of base
    check why_waiting.len == 1 and "deferred proposal; got `P98`" in why_waiting[0].message
      # deferred base is frozen too


  test "proposal for Nim builds on none for Nimony, and port builds on any":
    for (base, own, is_sound) in [("nim", "nim", true), ("nim", "nimony", true),
        ("nimony", "nimony", true), ("nimony", "nim", false)]:
      let
        pair = [numbered(1, compiler = base), numbered(2, bases = @[1], compiler = own)]
        landed =
          [numbered(1, "implemented", compiler = base), numbered(2, bases = @[1], compiler = own)]
        (needed, why) = dependencies(pair, pair[1])
      checkpoint base & " below " & own
      check needed.len == ord(is_sound) and why.len == ord(not is_sound)
      if not is_sound: check "for Nimony; got `P01`" in why[0].message  # Nim reads no such base
      check dependencies(landed, landed[1])[1].len == 0  # library holds base, so it needs none
    let chain = [numbered(1, compiler = "nimony"), numbered(2, bases = @[1], compiler = "nimony"),
      numbered(3, bases = @[2])]
    check dependencies(chain, chain[2])[1].len == 1  # found at first base, and once



  test "edits to port go after port over its bases, then after those of each base it lacks":
    func adding(name: string): string =
      ## Write change that adds one file of name.
      "# Add " & name & "\n\nWhy.\n\n## Add `" & name & "`\n\n```nim\ndiscard\n```\n"

    let
      held = numbered(1, change = adding("held.nim"))
      held_above = numbered(2, bases = @[1], change = adding("held_above.nim"))
      port = numbered(3, bases = @[2], compiler = "nimony", change = adding("port.nim"))
      base = numbered(
        4, bases = @[1], change = adding("base.nim"), change_nimony = adding("base_ported.nim")
      )
      base_above = numbered(5, bases = @[4], change_nimony = adding("base_above_ported.nim"))
      own = numbered(
        6, bases = @[5], change = adding("own.nim"), change_nimony = adding("own_ported.nim")
      )
      bare = numbered(7, bases = @[4], change = adding("bare.nim"))
      empty = numbered(8)
      over = numbered(9, bases = @[7, 8], change_nimony = adding("over_ported.nim"))
      dropped = numbered(10, "withdrawn", compiler = "nimony", change = adding("dropped.nim"))
      all = [held, held_above, port, base, base_above, own, bare, empty, over, dropped]
      (changes, why) = changesNimony(all, own)
    check why.len == 0 and changes.mapIt(it.edits[0].path) ==
        @["held.nim", "held_above.nim", "port.nim", "base_ported.nim", "base_above_ported.nim"]
      # Base that port holds goes in as written for Nim, and other one as written for port.
      #   Each base stands after those it builds on, and withdrawn port counts for none.
    check own.change_nimony.edits[0].path == "own_ported.nim"
    check own.change.edits[0].path == "own.nim"  # both texts stand, each in its own field
    check changesNimony(all, over)[1].mapIt(it.message) ==
        @["Edits to port need those of each base; got none for `P07`."]  # empty one needs none
    check changesNimony([held, base], base)[1][0].message.endsWith("one proposed port; got `0`.")


  test "text for port that holds no edit is finding at its own file":
    let (_, why) = parseProposal(
      "# P01: P\n",
      "",
      %*{"status": "proposed", "builds_on": [], "claims": []},
      "proposals/01-p",
      "## Bad\n",
    )
    check why.anyIt(it.path == "proposals/01-p/change_nimony.md")


  test "page shows edits to port under heading of their own, over port, after edits at pin":
    func adding(name: string): string =
      ## Write change that adds one file of name.
      "# Add " & name & "\n\nWhy.\n\n## Add `" & name & "`\n\n```nim\ndiscard\n```\n"

    func rendered(proposal: Proposal, others: seq[Proposal]): string =
      ## Render page of proposal beside others, over empty library.
      bodyProposal(
        proposal,
        others & @[proposal],
        nil,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        "",
      )

    let
      port = numbered(1, compiler = "nimony", change = adding("port.nim"))
      edit = "# Edit\n\nReason of edit.\n\n## Edit `port.nim`\n\n```nim\ndiscard\n```\n\n" &
          "```nim\nreplaced\n```\n"
      twice = numbered(2, change = adding("own.nim"), change_nimony = edit)
      body = rendered(twice, @[port])
      (at_pin, at_port) = (body.find("own.nim"), body.find(words(Message.FilesNimonyTitle)))
    check at_pin > 0 and at_port > at_pin and body.find("Reason of edit.", at_port) > 0
    check body.find("replaced", at_port) > 0  # code of edit follows its reason
    check body.find(words(Message.FileEdited), at_port) > 0  # quote stands in file that port adds
    check body.find(words(Message.FileAbsent)) < 0
    check words(Message.FilesNimonyTitle) notin rendered(
      numbered(2, change = adding("own.nim")), @[port]
    )



suiteInProc "Internal: Evaluations":
  func run(ns: openArray[(string, float, float)]): JsonNode =
    ## Build one bench run: library median and NaN share per measurand.
    result = %*{"measurands": {}}
    for (id, time, nan) in ns:
      result["measurands"][id] = %*{"library": {"ns_median": time, "share_nan": nan}}


  proc writeLibrary(name: string): Toolchain =
    ## Write library at pin into temporary directory of `name` and this algebra; toolchain on it.
    ##   Pin holds types and modules that table program imports, and no umbrella or table.
    ##   Directory names process too, so two checks at once never remove each other's library.
    ##   Three rounds of build claim run loop that takes median, at bounded cost.
    let
      root = getTempDir() / ("pga_benchmark_" & name & "_" & NAME_ALGEBRA & "_" &
          $getCurrentProcessId())
      library = root / "library" / "pga_checkout"
    removeDir root
    createDir library / "pga"
    writeFile(
      library / "pga" / "algebra.nim",
      "type\n  Basis* = enum\n    E0, E1\n  BasisSigned* = object\n    basis*: Basis\n" &
      "    is_negated*: bool\n",
    )
    writeFile(library / "pga" / "cayleys.nim", "import ./algebra\n")
    writeFile(library / "pga" / "multivectors.nim", "import ./algebra\n")
    Toolchain(library: library, work: root / "work", flags: "-d:release", builds: 3)


  # Stack own change on base that adds umbrella and tables pin lacks.
  #   Base umbrella fills two million integers as it compiles, and own change fills one.
  #   Peak reads 94.4 MiB at base and 37.3 MiB with own change, ×0.40, by `[SuccessX]`.
  #     Measured under Nim 2.4.0 on 2026-12-08, on Xeon of family 6 model 207.
  #   So build claim against base holds at ×0.8 only where its pristine side reads base.
  const
    tables_base =
        "\nconst\n  TABLE_KEPT* = [E0: @[BasisSigned(basis: E0)], E1: @[]]\n" &
        "  TABLE_MOVED* = [E0: @[BasisSigned(basis: E1)], E1: @[]]\n"
    umbrella_base =
        "import pga/cayleys\n\nconst WEIGHT* = block:\n  var weights: seq[int]\n" &
        "  for i in 0..<2_000_000: weights.add i\n  weights.len\n"
    change_base = Change(title: "Base", edits: @[
      Edit(kind: KindEdit.Add, path: "pga.nim", replacement: umbrella_base),
      Edit(kind: KindEdit.Add, path: "pga/deps/emitters.nim", replacement: "discard\n"),
      Edit(
        path: "pga/cayleys.nim",
        quote: "import ./algebra",
        replacement: "import ./algebra\n" & tables_base.strip(leading = false),
      ),
    ])
    change_own = Change(title: "Own", edits: @[
      Edit(
        path: "pga/cayleys.nim",
        quote: "  TABLE_MOVED* = [E0: @[BasisSigned(basis: E1)], E1: @[]]",
        replacement: "  TABLE_MOVED* = [E0: @[BasisSigned(basis: E1, is_negated: true)], E1: @[]]",
      ),
      Edit(
        path: "pga.nim",
        quote: "  for i in 0..<2_000_000: weights.add i",
        replacement: "  for i in 0..<1: weights.add i",
      ),
    ])

  let claims_stacked = %*[
    {"kind": "tables", "pairs": [["TABLE_KEPT", "TABLE_KEPT"], ["TABLE_MOVED", "TABLE_MOVED"]],
      "algebras": ["rga4d"], "against": "base"},
    {"kind": "tables", "pairs": [["TABLE_KEPT", "TABLE_KEPT"]], "algebras": ["rga4d"]},
    {"kind": "build", "algebra": "rga4d", "metric": "peak", "at_most": 0.8, "against": "base"},
    {"kind": "build", "algebra": "rga4d", "metric": "peak", "at_most": 0.8},
  ]


  test "sorted terms compare each cell as multiset, so order drops out and every term counts":
    let
      table = %*{"E1,E2": [{"to": "E12", "neg": false}, {"to": "E1", "neg": true}]}
      reordered = %*{"E1,E2": [{"to": "E1", "neg": true}, {"to": "E12", "neg": false}]}
      cancelled = %*{"E1,E2": [{"to": "E12", "neg": false}, {"to": "E1", "neg": true},
        {"to": "E3", "neg": false}, {"to": "E3", "neg": true}]}
      doubled = %*{"E1,E2": [{"to": "E12", "neg": false}, {"to": "E12", "neg": false},
        {"to": "E1", "neg": true}]}
    check table != reordered  # JSON counts order
    check termsSorted(table) == termsSorted(reordered)  # sorted does not
    check termsSorted(cancelled) != termsSorted(table)  # cancelling pair is work, so counts
    check termsSorted(doubled) != termsSorted(table)  # term twice counts twice
    check termsSorted(%*{"E1": [{"to": "E1", "neg": true}]}) !=
        termsSorted(%*{"E1": [{"to": "E1", "neg": false}]})  # sign counts


  test "evaluation measures 3D algebras, and all four only when thorough":
    check algebrasEvaluated(false) == @["rga4d", "cga5d"]  # default, 3D Euclidean
    check algebrasEvaluated(true) == @["rga4d", "cga5d", "rga3d", "cga4d"]  # thorough adds


  test "evaluation keeps each algebra that last one holds":
    func earlier(names: varargs[string]): JsonNode =
      ## Build evaluation that holds algebras named.
      result = %*{"algebras": {}}
      for name in names: result["algebras"][name] = newJObject()
    check algebrasEvaluated(false, earlier("rga4d", "cga4d")) == @["rga4d", "cga5d", "cga4d"]
    check algebrasEvaluated(false, earlier("rga4d", "cga5d")) == @["rga4d", "cga5d"]  # none more
    check algebrasEvaluated(true, earlier("rga4d")) == algebrasEvaluated(true)  # no second one
    let each = algebrasEvaluated(
      [Candidate(name: "old"), Candidate(name: "new")],
      is_thorough = false,
      {"old": earlier("rga4d", "rga3d"), "other": earlier("cga4d")}.toTable,
    )
    check each["old"] == @["rga4d", "cga5d", "rga3d"]  # from its own evaluation
    check each["new"] == @["rga4d", "cga5d"] and each.len == 2  # from none, and of no other one


  test "evaluation tries all, stale or named candidates, and never one that Nim does not build":
    let
      own = Candidate(name: "own")
      other = Candidate(name: "other")
      port = Candidate(name: "port", is_apart: true)
      candidates = [own, port, other]

    func names(stale: openArray[Candidate], which: string): seq[string] =
      ## Name candidates evaluation tries, in order.
      candidates.chosen(stale, which).mapIt(it.name)

    check names([], "all") == @["own", "other"]
    check names([port, other], "stale") == @["other"]  # port has no evaluation, so reads stale
    check names([port], "own") == @["own"]  # name chooses among all, stale or not
    check names([port], "port").len == 0 and names([], "absent").len == 0  # verb says so


  test "library read refuses checkout that holds no Nim file":
    let
      missing = getTempDir() / "pga_benchmark_library_missing"
      empty = getTempDir() / "pga_benchmark_library_empty"
    removeDir missing
    createDir empty
    expect IOError:
      discard readLibrary(missing)  # page would quote no line of library
    expect IOError:
      discard readLibrary(empty)  # checkout that failed to restore
    removeDir empty


  test "base copy holds edits of candidate's bases and none of its own, and pin serves else":
    let
      toolchain = writeLibrary("base")
      stacked = Candidate(
        name: "stacked",
        path: "proposals/02-stacked",
        changes: @[change_base, change_own],
        claims: claims_stacked,
      )
      alone = Candidate(
        name: "alone",
        path: "changes/alone.md",
        changes: @[change_own],
        claims: claims_stacked,
      )
      pinned = Candidate(
        name: "pinned",
        path: "proposals/03-pinned",
        changes: @[change_base, change_own],
        claims: %*[claims_stacked[1], claims_stacked[3]],
      )
      text_pin = readFile(toolchain.library / "pga" / "cayleys.nim")
      based = prepareBase(toolchain, stacked, toolchain.work / stacked.name)
    check based == toolchain.work / "stacked" / "base" / "pga_checkout"
      # apart from changed copy, under checkout's name
    check readFile(based / "pga" / "cayleys.nim") == text_pin & tables_base  # base, not own
    check readFile(based / "pga.nim") == umbrella_base  # base adds umbrella, own leaves it
    check readFile(based / "pga" / "deps" / "emitters.nim") == "discard\n"  # new directory too
    check not fileExists(toolchain.library / "pga.nim")  # pin stays as it was
    check prepareBase(toolchain, alone, toolchain.work / alone.name) == toolchain.library and
        not dirExists(toolchain.work / alone.name)  # empty base is pin, so nothing copied
    check prepareBase(toolchain, pinned, toolchain.work / pinned.name) == toolchain.library and
        not dirExists(toolchain.work / pinned.name)  # no claim against base, so nothing copied
    removeDir toolchain.work.parentDir


  test "claim against base compares own change alone, where claim against pin reads whole stack":
    let
      toolchain = writeLibrary("claims")
      stacked = Candidate(
        name: "stacked",
        path: "proposals/02-stacked",
        changes: @[change_base, change_own],
        claims: claims_stacked,
      )
      directory = toolchain.work / stacked.name
    createDir directory
    let
      (copy, findings) = prepareCopy(toolchain, stacked, stacked.changes, directory)
      verdicts = checkClaims(
        toolchain,
        copy,
        directory,
        stacked,
        newJObject(),
        newJObject(),
        [evaluations.Algebra(name: "rga4d", dimensions: 4, is_conformal: false)],
      )
    check findings.len == 0 and "is_negated: true" in readFile(copy / "pga" / "cayleys.nim")
      # copy holds own change
    check verdicts.getElems.mapIt(it{"passed"}.getBool) == @[false, false, true, false]
    check verdicts[0]{"detail"} ==
        %*[{"reason": "table", "algebra": "rga4d", "table": "TABLE_MOVED"}]
      # own change alone moves cell
    let details = verdicts.getElems.mapIt(it{"detail"}[0])
    check details.allIt(it{"algebra"}.getStr == "rga4d")
    check details.mapIt(it{"reason"}.getStr) == ["table", "build", "cost", "build"]
    check details[1]{"side"}.getStr == "pristine" and details[1]{"message"}.getStr.len > 0
      # pin lacks table base adds
    let (peaks, seconds) = (details[2]{"peak_mib"}, details[2]{"seconds"})
    check peaks[1].getFloat < peaks[0].getFloat and seconds[0].getFloat > 0
      # own change lightens heavy umbrella base adds
    check details[2]{"ratio"}.getFloat in 0.01..0.99  # after over before
    check details[2]{"rounds"}.getInt == toolchain.builds
    check details[3]{"side"}.getStr == "pristine" and details[3]{"round"}.getInt == 1
      # pin lacks umbrella base adds
    removeDir toolchain.work.parentDir


  test "times pair runs by measurand, median of ratios, rounded":
    let
      before = @[run([("a", 10.0, 0.0)]), run([("a", 12.0, 0.0)]), run([("a", 11.0, 0.0)])]
      after = @[run([("a", 5.0, 0.0)]), run([("a", 6.0, 0.0)]), run([("a", 5.5, 0.0)])]
      times = pairTimes(before, after)
    check times["a"][0].getFloat == 11.0 and times["a"][1].getFloat == 5.5  # medians
    check times["a"][2].getFloat == 0.5  # ratio of each run, then median


  test "pair of runs that met two clocks is left out, where enough pairs of one clock are left":
    func timed(ns, clock: float): JsonNode =
      ## Build document of one run of measurand `a` at clock given.
      %*{"measurands": {"a": {"library": {"ns_median": ns, "clock": clock, "share_nan": 0.0}}}}

    func sides(steady, apart: int): (seq[JsonNode], seq[JsonNode]) =
      ## Build runs of both sides: pairs of one clock, which read ×2, and of two, which read ×3.
      for k in 1..steady: (result[0].add timed(10.0, 3.88); result[1].add timed(20.0, 3.89))
      for k in 1..apart: (result[0].add timed(10.0, 3.88); result[1].add timed(30.0, 3.58))

    for (steady, apart, ratio, is_apart) in [
      (RUNS_EVALUATION, 0, 2.0, false),  # one clock throughout
      (PAIRS_STEADY, RUNS_EVALUATION - PAIRS_STEADY, 2.0, false),  # fewest that stand alone
      (PAIRS_STEADY - 1, RUNS_EVALUATION - PAIRS_STEADY + 1, 3.0, true),  # one fewer: each counts
    ]:
      let (before, after) = sides(steady, apart)
      checkpoint $steady & " pairs at one clock, " & $apart & " at two"
      check pairTimes(before, after)["a"][2].getFloat == ratio
      check clocksApart(before, after) ==
          (if is_apart: %*{"a": [3.88, 3.58, 3.2514]} else: newJObject())  # 3 * 3.88 / 3.58
    let old = @[run([("a", 10.0, 0.0)])]  # run that names no clock
    check clocksApart(old, old).len == 0 and pairTimes(old, old)["a"][2].getFloat == 1.0


  test "loop that meets both clocks by chance in each build is not apart":
    func timed(is_low: bool): JsonNode =
      ## Build document of one run of measurand `a`, whose cycles no clock moves.
      let clock = if is_low: 3.58 else: 3.88
      %*{"measurands": {"a": {"library": {"ns_median": 10.0, "clock": clock, "share_nan": 0.0}}}}

    var before, after: seq[JsonNode]
    for run in 0..<RUNS_EVALUATION:  # Each build is low in half of its runs; half of pairs agree.
      before.add timed(run mod 2 == 0)
      after.add timed(run mod 4 < 2)
    check clocksApart(before, after).len == 0
    check pairTimes(before, after)["a"][2].getFloat == 1.0


  test "fewest pairs of one clock outvote odd pairs, at share measured 2027-01-01":
    const
      share_odd = 0.157
        ## Hold share of pairs past 2% of code that did not change: 211 loops over 41 pairs at
        ##   cga5d, on `linux amd64, 4 cores`, 2027-01-01.
      bound = 2.5e-4  ## Bound chance per measurand, as for whole runs below.
    var off = 0.0  # chance that more than half of pairs are odd
    for k in PAIRS_STEADY div 2 + 1 .. PAIRS_STEADY:
      off += float(binom(PAIRS_STEADY, k)) * pow(share_odd, float(k)) *
          pow(1.0 - share_odd, float(PAIRS_STEADY - k))
    checkpoint "pairs " & $PAIRS_STEADY & ", chance " & $off
    check off < bound


  test "runs of evaluation outvote whole runs that machine slows, at share measured 2026-11-01":
    const
      share_slow = 0.37
        ## Hold share of runs of one binary 1.2 times its fastest or slower, as whole: 51
        ##   runs on `linux amd64, 4 cores`, 2026-11-01.
      bound = 2.5e-4
        ## Bound chance per measurand: one false median in some 16 evaluations of 246 measurands.
    let side = share_slow * (1.0 - share_slow)  # pair whose ratio leaves 1 upward, as downward
    var off = 0.0  # chance that more than half of pairs leave 1 on one side
    for k in RUNS_EVALUATION div 2 + 1 .. RUNS_EVALUATION:
      off += 2.0 * float(binom(RUNS_EVALUATION, k)) * pow(side, float(k)) *
          pow(1.0 - side, float(RUNS_EVALUATION - k))
    checkpoint "runs " & $RUNS_EVALUATION & ", chance " & $off
    check off < bound  # median of paired ratios reads slow run as change, rarely


  test "NaN shares that moved are kept, and only those":
    let
      before = @[run([("norm", 1.0, 0.5), ("wedge", 1.0, 0.0)])]
      after = @[run([("norm", 1.0, 0.0), ("wedge", 1.0, 0.0)])]
      moved = compareNan(before, after)
    check moved.len == 1 and moved["norm"][0].getFloat == 0.5  # signed root clears NaN
    check not moved.hasKey("wedge")  # unmoved measurand left out


  test "compiler success line gives seconds and peak memory":
    let output = "......\nHint: mm: orc\n29867 lines; 0.213s; 38.008MiB peakmem; proj: a.nim; " &
        "out: a.json [SuccessX]\n"
    check compileCost(output) == (0.213, 38.008)  # both read
    check compileCost("Error: type mismatch\n") == (0.0, 0.0)  # failed build reads nothing


  test "build claim reads median of paired ratios over rounds whose first side alternates":
    let  # Rounds of P12 at cga5d on stable `tanh`, measured 2026-12-10: base, then P12.
      seconds_base = [3.642, 4.510, 4.584, 3.850, 3.686]
      seconds_changed = [10.272, 10.364, 10.380, 8.248, 8.013]
    var order: seq[string]

    proc compile(
      toolchain: Toolchain; library, directory, side: string; algebra: evaluations.Algebra
    ): CostBuild =
      ## Read cost of next round of side, and log side, in order compiler would run it.
      order.add side
      let round = order.countIt(it == side) - 1
      if side == "changed": (seconds_changed[round], 312.055, "")
      else: (seconds_base[round], 262.078, "")

    let (before, after, ratio, failed) = buildCosts(
      Toolchain(builds: 5), "pristine", "changed", "", "base", evaluations.Algebra(), compile
    )
    check failed.isNone  # every round built
    check order == @["base", "changed", "changed", "base", "base", "changed", "changed", "base",
        "base", "changed"]  # first side alternates, so no side always leads
    check ratio.seconds == 10.380 / 4.584  # round 3; ratio of medians would read ×2.67
    check ratio.peak == 312.055 / 262.078  # peak never varies
    check (before.seconds, after.seconds) == (3.850, 10.272)  # medians page shows beside ratio


  test "build claim stops at first round that fails or reads no success line, naming side":
    var calls: int

    proc compile(
      toolchain: Toolchain; library, directory, side: string; algebra: evaluations.Algebra
    ): CostBuild =
      ## Build every compile but third, changed side of round 2, which reads no success line.
      inc calls
      if calls == 3: (0.0, 0.0, "") else: (4.0, 262.0, "")

    proc fail(
      toolchain: Toolchain; library, directory, side: string; algebra: evaluations.Algebra
    ): CostBuild =
      ## Fail every compile, as pristine side that lacks module of change does.
      (0.0, 0.0, "Error: cannot open file: cayleys")

    let
      toolchain = Toolchain(builds: 5)
      algebra = evaluations.Algebra()
      silent = buildCosts(toolchain, "pristine", "changed", "", "base", algebra, compile)
      failed = buildCosts(toolchain, "pristine", "changed", "", "pin", algebra, fail)
    check silent.failed.get == (2, "changed", "")  # zero read fails, never holds
    check calls == 4  # stops after round that failed
    check failed.failed.get == (1, "pin", "Error: cannot open file: cayleys")  # side named
    expect AssertionDefect:
      discard buildCosts(
        Toolchain(builds: 0), "pristine", "changed", "", "pin", evaluations.Algebra(), compile
      )


  test "build claim compiles library alone, so no module of harness sets its peak":
    for line in ENTRY_LIBRARY.splitLines:
      check line.len == 0 or line == "import pga"  # inspector change once moved P01 to ×0.76


  test "function on one side only is null on other, so document prints":
    let
      counts = %*{"total": {"multiplies": 3}, "movement": {"bytes_moved": 8}}
      before = %*{"functions": {"f(M)": counts}}
      after = %*{"functions": {"f(M)": counts, "g(M)": counts}}
      moved = functionsChanged(before, after)
    check moved.len == 1 and moved["g(M)"]["before"].kind == JNull  # new function
    check functionsChanged(after, before)["g(M)"]["after"].kind == JNull  # gone function
    check pretty(moved).len > 0  # prints, where nil node crashed


  test "dense form changed build leaves out is no moved function, where one it holds still is":
    let
      counts = %*{"total": {"multiplies": 3}, "movement": {"bytes_moved": 8}}
      other = %*{"total": {"multiplies": 4}, "movement": {"bytes_moved": 8}}
      before = %*{"functions": {"f(M)": counts, "denseF(M)": counts},
        "measurands": {"f": {"library": "f(M)", "dense": "denseF(M)"}}}
      left_out = %*{"functions": {"f(M)": counts}}
      held = %*{"functions": {"f(M)": counts, "denseF(M)": other}}
    check functionsChanged(before, left_out).len == 0  # built without dense forms by design
    check functionsChanged(before, held).len == 1  # dense form built and moved


  test "instance whose number alone moved is no moved function, where one whose counts moved is":
    let
      counts = %*{"total": {"multiplies": 3}, "movement": {"bytes_moved": 8}}
      other = %*{"total": {"multiplies": 4}, "movement": {"bytes_moved": 8}}
      before = %*{"functions": {"f(M)": counts, "f(M)#u7695": counts}}
      renumbered = %*{"functions": {"f(M)": counts, "f(M)#u8687": counts}}
      changed = %*{"functions": {"f(M)": counts, "f(M)#u8687": other}}
      moved = functionsChanged(before, changed)
    check functionsChanged(before, renumbered).len == 0  # compiler numbered instance again
    check moved.len == 2  # counts differ, so instance reads gone and new
    check moved["f(M)#u7695"]["after"].kind == JNull  # gone under number of pin
    check moved["f(M)#u8687"]["before"].kind == JNull  # new under number of change


  test "digest moves with edits, claims and programs, and never with prose":
    let
      edit = Edit(path: "pga/a.nim", quote: "x", replacement: "y")
      one = Change(title: "One", edits: @[edit])
      reworded = Change(title: "Other words", edits: @[edit])
      claims = %*[{"kind": "suites"}]
    check digestEdits([one], claims, @[]) == digestEdits([reworded], claims, @[])  # prose
    check digestEdits([one], claims, @[]) != digestEdits([one], %*[], @[])  # claims
    check digestEdits([one], claims, @["a"]) != digestEdits([one], claims, @["b"])  # program
    let
      built = %*[{"kind": "program", "path": "p.nim", "algebras": ["rga4d"]}]
      built_js = %*[{"kind": "program", "path": "p.nim", "algebras": ["rga4d"], "backend": "js"}]
    check digestEdits([one], built, @["a"]) != digestEdits([one], built_js, @["a"])  # backend



suiteInProc "Internal: Figures":
  test "figure is one image alone, path resolved against proposal's directory":
    let
      node = Block(
        kind: KindBlock.Paragraph,
        line: 3,
        lines: @["![Map. Each arrow is one", "rule.](../../pages/map.svg)"],
      )
      figure = node.figure("proposals/01-cayley-derivation")
      inline = Block(kind: KindBlock.Paragraph, lines: @["See ![map](map.svg) here."])
    check figure.isSome and figure.get.path == "pages/map.svg"  # `..` folded
    check figure.get.caption == "Map. Each arrow is one rule." and figure.get.line == 3  # joined
    check inline.figure("proposals/01-p").isNone  # image inside sentence stays text


  test "proposal page names each define its claims build with, and JS where claim names it":
    let
      record = Proposal(number: 1, name: "p", directory: "proposals/01-p", title: "P",
        claims: newJArray())
      evaluation = %*{"algebras": {}, "claims": [
        {"kind": "suites", "defines": ["pga.float_width=32"], "passed": true, "detail": []},
        {"kind": "program", "path": "w.nim", "algebras": ["rga4d"], "passed": true,
          "detail": []},
        {"kind": "program", "path": "j.nim", "algebras": ["rga4d"], "backend": "js",
          "passed": true, "detail": []}]}
      body = bodyProposal(
        record,
        [record],
        evaluation,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        "",
      )
    check ("changed library, with " & code("pga.float_width=32")) in body  # define named
    check ("runs clean at rga4d</li>") in body  # claim naming none reads as before
    check ("runs clean on JS at rga4d</li>") in body  # backend named where claim names JS


  test "proposal page says whether tables claim compares terms in order or sorted":
    let
      record = Proposal(number: 1, name: "p", directory: "proposals/01-p", title: "P",
        claims: newJArray())
      evaluation = %*{"algebras": {}, "claims": [
        {"kind": "tables", "pairs": [["A", "A"]], "algebras": ["rga4d"], "passed": true,
          "detail": []},
        {"kind": "tables", "pairs": [["B", "B"]], "algebras": ["cga5d"], "terms": "sorted",
          "passed": true, "detail": []}]}
      body = bodyProposal(
        record,
        [record],
        evaluation,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        "",
      )
    check "1 table equals pristine one cell for cell at rga4d" in body  # in order by default
    check "1 table equals pristine one cell for cell at cga5d, terms of each cell in any order" in
      body


  test "proposal page says whether tables or build claim compares against pin or base":
    let
      record = Proposal(number: 1, name: "p", directory: "proposals/01-p", title: "P",
        claims: newJArray())
      evaluation = %*{"algebras": {}, "claims": [
        {"kind": "tables", "pairs": [["A", "A"]], "algebras": ["rga4d"], "against": "base",
          "passed": true, "detail": []},
        {"kind": "tables", "pairs": [["B", "B"]], "algebras": ["cga5d"], "against": "pin",
          "passed": true, "detail": []},
        {"kind": "build", "algebra": "cga5d", "metric": "peak", "at_most": 1.5,
          "against": "base", "passed": true, "detail": []},
        {"kind": "build", "algebra": "cga6d", "metric": "seconds", "at_most": 2.5,
          "passed": true, "detail": []}]}
      body = bodyProposal(
        record,
        [record],
        evaluation,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        "",
      )
    check "1 table equals base one cell for cell at rga4d" in body  # base named
    check "1 table equals pristine one cell for cell at cga5d" in body  # pin keeps its words
    check "costs at most ×1.50 of base peak memory at cga5d" in body
    check "costs at most ×2.50 of pristine seconds at cga6d" in body  # naming neither reads pin


  test "proposal page words each reason of claim from its fields":
    let
      record = Proposal(number: 1, name: "p", directory: "proposals/01-p", title: "P",
        claims: newJArray())
      details = %*[
        {"reason": "suites", "algebra": "rga4d", "failed": 2},
        {"reason": "build", "algebra": "rga4d", "side": "changed", "message": "Error: a < b"},
        {"reason": "build", "algebra": "cga5d", "side": "changed", "message": ""},
        {"reason": "build", "algebra": "cga5d", "side": "base", "round": 2, "message": ""},
        {"reason": "build", "algebra": "cga5d", "side": "pristine", "message": "Error: no"},
        {"reason": "table", "algebra": "rga4d", "table": "TABLE_MOVED"},
        {"reason": "exit", "algebra": "rga4d", "code": 1, "message": "law fails"},
        {"reason": "exit", "algebra": "rga4d", "code": 2, "message": ""},
        {"reason": "cost", "algebra": "cga5d", "peak_mib": [615.04, 912.26],
          "seconds": [12.9, 27.614], "ratio": 1.974, "rounds": 5},
        {"reason": "count", "algebra": "rga4d", "got": 1250},
        {"reason": "count", "algebra": "rga4d", "got": nil},
        {"reason": "kind", "kind": "speed"},
      ]
      evaluation = %*{"algebras": {}, "claims": [
        {"kind": "suites", "passed": false, "detail": details},
        {"kind": "build", "algebra": "cga5d", "metric": "seconds", "at_most": 2.5,
          "passed": true, "detail": [details[8]]}]}
      body = bodyProposal(
        record,
        [record],
        evaluation,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        "",
      )
      expected = [
        "rga4d: 2 tests failed",
        "rga4d: did not build; Error: a &lt; b",
        "cga5d: did not build",
        "cga5d: base library did not build",
        "cga5d: pristine library did not build; Error: no",
        "rga4d: " & code("TABLE_MOVED") & " differs",
        "rga4d: program ended with code 1; law fails",
        "rga4d: program ended with code 2",
        "cga5d: peak memory ×1.97, 615.0 → 912.3 MiB; time 12.90 → 27.61 s; median of 5 rounds",
        "rga4d: counted 1 250",
        "rga4d: no count stands there",
        "No evaluation checks a claim of kind " & code("speed"),
      ]
    check details.getElems.mapIt(parseEnum[Reason](it{"reason"}.getStr)).deduplicate.len ==
        Reason.high.ord + 1  # each reason read
    check ("<span class=\"detail\">" & expected.join("<br>") & "</span>") in body
    check "cga5d: time ×1.97, 12.90 → 27.61 s; peak memory 615.0 → 912.3 MiB; median of 5 rounds" in
        body  # ratio beside measure that claim bounds
    check [0, 1, 2].mapIt(textDetailSuites("a", it)) ==
        ["a: 0 tests failed", "a: 1 test failed", "a: 2 tests failed"]


  test "proposal page embeds SVG figure names, with caption beneath":
    let
      node = Block(kind: KindBlock.Paragraph, lines: @["![Map.](../../pages/map.svg)"])
      record = Proposal(
        number: 1,
        name: "p",
        directory: "proposals/01-p",
        title: "P",
        body: @[node],
        claims: newJArray(),
      )
      figures = {"pages/map.svg": "<svg id=\"m\"></svg>"}.toTable
      body = bodyProposal(
        record,
        [record],
        nil,
        initTable[string, string](),
        figures,
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        "",
      )
      bare = bodyProposal(
        record,
        [record],
        nil,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        "",
      )
    check "<div class=\"figure-art\"><svg id=\"m\"></svg></div><figcaption>Map.</figcaption>" in
        body  # SVG whole, caption beneath
    check "<figure" notin bare and "Map." in bare  # absent file renders as text


  test "proposal page opens with summary card, then five sections, then code and evidence apart":
    let
      record = Proposal(
        number: 1,
        name: "p",
        directory: "proposals/01-p",
        title: "P",
        body: parseBlocks("**What it is.** It.\n\n**What it is for.** For.\n\n" &
          "**What it costs.** Cost.\n\n## Problem\n\nWhy.\n\n## Landing\n\nAfter P02.\n\n" &
          "## Laws\n\nArgument.\n"),
        claims: newJArray(),
      )
      body = bodyProposal(
        record,
        [record],
        nil,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        " · <a href=\"u\">docket</a>",
      )
    check "<dl class=\"summary\"><div><dt>What it is</dt><dd>It.</dd></div>" in body  # labelled
    check body.find("</dl>") < body.find("id=\"p-problem\"")  # card before sections
    var at = 0
    for (mark, name) in [("1", "problem"), ("2", "idea"), ("3", "alternatives"), ("4", "costs"),
        ("5", "open-decisions"), ("A", "code"), ("B", "evidence")]:
      let found = body.find("id=\"p-" & name & "\"><h2><span class=\"num\">" & mark)
      check found > at  # each section marked, in order
      at = found
    check "<section class=\"block prose appendix\" data-words=\"Appendix\" id=\"p-code\">" in
        body  # appendix opens
    check body.find("After P02.") > body.find("id=\"p-code\"")  # landing inside code
    check body.find("Argument.") > body.find("id=\"p-evidence\"")  # other section last
    check body.find("<footer class=\"pages\"><a href=\"u\">docket</a></footer>") > at  # links last


  test "P01 links library map where it is published, and map shows every rule of P01":
    const
      argument = staticRead("../proposals/01-cayley-derivation/proposal.md")
      svg = staticRead("../pages/derivation-map.svg")
      published = staticRead("../pages/published.json")
    let url = parseJson(published){"progress", "url"}.getStr
    check url.len > 0 and "](" & url & ")" in argument  # P01 links map at its publication
    for rule in ["constructAnti", "applyMap", "applyConstant", "constructProductsTransitional"]:
      check rule in svg  # each of three rules marks its line or box



suiteInProc "Internal: Edits":
  const source_pin = "func outer*(a: int;\n    b: int): int {.inline.} =\n  ## Doc.\n" &
      "  for x in 0 ..< a:\n    result += x\n\nimport std/math\n"
    ## Hold library file at pin: routine whose signature spans two lines, then top-level import.

  func edit(quote, replacement: string; digest = ""): Change =
    ## Build change of one edit to `pga/a.nim`: whole-file replacement where digest is given.
    let kind = if digest.len > 0: KindEdit.Replace else: KindEdit.Quote
    Change(edits: @[Edit(kind: kind, path: "pga/a.nim", quote: quote, replacement: replacement,
      digest: digest)])

  let files = {"pga/a.nim": source_pin}.toTable
    ## Hold library files edits read their line and context from.


  test "edit renders open as diff under list of files, naming routine it sits in at pin":
    let
      html = htmlEdits(edit("    result += x", "    result -= x"), files)
      counts = "<span class=\"removed\">-1</span> <span class=\"added\">+1</span>"
    check html.startsWith("<ul class=\"files\"><li><code>pga/a.nim</code> " & counts)  # files
    check "<details class=\"edit\" open><summary>" in html  # open
    check "<code>pga/a.nim:5</code> · " & counts in html  # where, and how much
    check "inside</span><code>func outer*(a: int; b: int): int</code>" in html  # joined, bare
    check "<tr class=\"removed\"><td class=\"ln\">5</td><td class=\"ln\"></td>" &
        "<td class=\"sign\">-</td><td class=\"text\">    result += x</td></tr>" in html  # before
    check "<tr class=\"added\"><td class=\"ln\"></td><td class=\"ln\">5</td>" &
        "<td class=\"sign\">+</td><td class=\"text\">    result -= x</td></tr>" in html  # after


  test "diff keeps context beside change and folds longer unchanged run to its count":
    var lines: seq[string]
    for index in 1..20: lines.add "let x" & $index & " = " & $index
    var changed = lines
    changed[9] = "let x10 = 0"
    let
      quote = lines.join("\n")
      html = htmlEdits(edit(quote, changed.join("\n")), {"pga/a.nim": quote & "\n"}.toTable)
    check "<tr class=\"fold\"><td colspan=\"4\">6 unchanged lines</td></tr>" in html  # head
    check "<tr class=\"fold\"><td colspan=\"4\">7 unchanged lines</td></tr>" in html  # tail
    check ">let x7 = 7<" in html and ">let x13 = 13<" in html  # three lines beside change
    check ">let x6 = 6<" notin html and ">let x14 = 14<" notin html  # rest folded
    check html.find(">let x10 = 10<") < html.find(">let x10 = 0<")  # removal before addition


  test "new file renders every line added, numbered from one":
    let
      change = Change(
        edits: @[
          Edit(kind: KindEdit.Add, path: "pga/b.nim", replacement: "let a = 1\nlet b = 2\n"),
        ],
      )
      html = htmlEdits(change, files)
    check "adds <code>pga/b.nim</code> · <span class=\"removed\">-0</span>" in html  # where
    check "<td class=\"ln\"></td><td class=\"ln\">2</td><td class=\"sign\">+</td>" &
        "<td class=\"text\">let b = 2</td>" in html  # numbered after alone


  test "edit inside routine whose header closes at its own indent names that routine":
    let
      source = "macro define(\n  symbols: string;\n): untyped =\n  ## Doc.\n  var x = 1\n"
      html = htmlEdits(edit("  var x = 1", "  var x = 2"), {"pga/a.nim": source}.toTable)
    check "inside</span><code>macro define(symbols: string): untyped</code>" in html  # as pga


  test "edit that defines routines lists their signatures, nested ones left out":
    let
      replacement = "func added(x: int): int =\n  func helper(): int = 1\n  x + helper()\n\n" &
          "test \"adds\":\n  check added(1) == 2"
      html = htmlEdits(edit("import std/math", replacement), files)
    check "defines</span><code>func added(x: int): int</code><code>test &quot;adds&quot;</code>" in
        html  # outer routine and test, body dropped
    check "helper" notin html.split("</summary>")[0]  # nested routine stays in body


  test "whole-file replacement lists signatures file lacked, operators and pragmas kept apart":
    let
      replacement = "func `==`(a, b: Order): bool {.borrow.}\nproc b*(x: int) =\n  discard\n"
      html = htmlEdits(edit("", replacement, "abc"), files)
    check "<code>func `==`(a, b: Order): bool</code><code>proc b*(x: int)</code>" in html  # bare
    let kept = htmlEdits(edit("", source_pin & replacement, "abc"), files)
    check "func outer" notin kept.split("</summary>")[0]  # signature file held is left out
    check "class=\"signatures\"" notin htmlEdits(edit("import std/math", "import std/os"),
      files)  # top-level statement sits in no routine



  test "code folds each file, shows signature and doc of each change, and folds its body":
    let
      source = "func f*(): int =\n  ## Doc f.\n  1\n\nfunc h(): int = 3\n"
      change = Change(edits: @[
        Edit(kind: KindEdit.Quote, path: "pga/b.nim", quote: "  1", replacement: "  2"),
        Edit(kind: KindEdit.Quote, path: "pga/b.nim", quote: "func h(): int = 3",
          replacement: "func g(): int =\n  ## Doc g.\n  4"),
      ])
      html = htmlCode(change, {"pga/b.nim": source}.toTable)
    check html.startsWith("<details class=\"file\"><summary><code>pga/b.nim</code>")  # closed
    check "1 changed · 1 added · 1 removed" in html  # tally of definitions
    check "<details class=\"body\"><summary>body · 1 line · " in html  # body folded, counted
    check " open><summary>body" notin html  # every body closed at rest
    check html.find("Doc f.") < html.find("<details class=\"body\">")  # doc above body
    check html.find("badge removed") < html.find("badge added")  # removal before addition


  test "added file names its status once, and runs bare lines as one block":
    let
      change = Change(edits: @[Edit(kind: KindEdit.Add, path: "pga/n.nim",
        replacement: "import std/math\nimport std/strutils\n\nfunc k*(): int =\n" &
          "  ## Doc k.\n  5\n")])
      html = htmlCode(change, initTable[string, string]())
    check "<span class=\"status\">added</span>" in html  # file says it is new
    check "class=\"badge" notin html  # each definition says it no more
    check html.count("<div class=\"definition added\">") == 2  # imports together, then routine


  test "change outside every definition shows as other lines":
    let html = htmlCode(
      Change(edits: @[Edit(kind: KindEdit.Quote, path: "pga/c.nim", quote: "# TODO: one.",
        replacement: "# TODO: two.")]),
      {"pga/c.nim": "# TODO: one.\nfunc z(): int = 0\n"}.toTable,
    )
    check "other lines</span>" in html and "TODO: two." in html  # comment reaches page
    check "definition changed" notin html  # routine beside it is unchanged


  test "replacement written against another digest still shows, under both digests":
    let
      source = "func a*(): int = 1\n"
      change = Change(edits: @[Edit(kind: KindEdit.Replace, path: "pga/r.nim",
        replacement: "func a*(): int = 2\n", digest: "0000000000000000")])
      html = htmlCode(change, {"pga/r.nim": source}.toTable)
    check "1 changed" in html  # replacement stands against file at pin
    check "0000000000000000" in html and digest(source) in html  # note names both digests


  test "edit whose quote file at pin lacks shows as written, under its count":
    let
      change = Change(edits: @[Edit(kind: KindEdit.Quote, path: "pga/q.nim",
        quote: "func gone(): int = 0\n", replacement: "func gone(): int = 1\n")])
      html = htmlCode(change, {"pga/q.nim": "func kept(): int = 2\n"}.toTable)
    check "finds its quote 0 times" in html  # note says why edit stands apart
    check "<span class=\"nm\">gone</span>(): int = 1" in html  # edit reaches page as written
    let inside = Change(edits: @[Edit(kind: KindEdit.Quote, path: "pga/q.nim", quote: "kept",
      replacement: "held")])
    check words(Message.EditPartial) in
        htmlCode(inside, {"pga/q.nim": "func kept(): int = 2\n"}.toTable)


  test "each kind of edit that misfits shows, under status that agrees with its note":
    # P06 and port to Nimony, both frozen then, misfit at pin `7ef9f4d`, and lost code.
    #   They were 30 edits of 32, and 16 of 21.
    let held = {"pga/h.nim": "func a*(): int = 1\n"}.toTable
    for (edit, label, status) in [
      (Edit(kind: KindEdit.Add, path: "pga/h.nim", replacement: "func a*(): int = 2\n"),
        "file held already", "replaced"),
      (Edit(kind: KindEdit.Replace, path: "pga/n.nim", replacement: "func n*(): int = 3\n",
        digest: "0"), "file absent", "added"),
      (Edit(kind: KindEdit.Replace, path: "pga/h.nim", replacement: "func a*(): int = 4\n",
        digest: "0"), "digest moved", "replaced"),
      (Edit(kind: KindEdit.Quote, path: "pga/m.nim", quote: "func m(): int = 0\n",
        replacement: "func m(): int = 5\n"), "1 as written", "absent"),
    ]:
      let html = htmlCode(Change(edits: @[edit]), held)
      check label in html  # tally names how edit misfits
      check "<span class=\"status\">" & status & "</span>" in html  # status agrees with note
    for (text, count) in [("func kept(): int = 2\n", 0), ("func b(): int = 0\n".repeat(2), 2)]:
      let html = htmlCode(Change(edits: @[Edit(kind: KindEdit.Quote, path: "pga/q.nim",
        quote: "func b(): int = 0\n", replacement: "func b(): int = 1\n")]),
        {"pga/q.nim": text}.toTable)
      check "finds its quote " & $count & " times" in html  # count of quote reaches page


  test "function that change runs at other clock says so, with its ratio in wall time":
    let
      baselines = {"rga4d": %*{"measurands": {
        "a": {"library": "f(M)"}, "b": {"library": "f(M)"}, "c": {"library": "f(M)"},
        "d": {"library": "g(M)"}, "e": {"library": "h(M)"}, "i": {"library": "k(M)"},
        "j": {"library": "k(M)"}, "l": {"library": "p(M)"}}}}.toTable
      counts = %*{"multiplies": 10, "bytes_moved": 100}
      moved = %*{"before": counts, "after": {"multiplies": 5, "bytes_moved": 50}}
      times = %*{"a": [10.0, 4.6, 0.46], "b": [10.0, 5.0, 0.5], "c": [10.0, 7.0, 0.7],
          "d": [10.0, 5.0, 0.5], "e": [10.0, 10.0, 1.0], "i": [10.0, 5.0, 0.5],
          "j": [10.0, 5.0, 0.5], "l": [10.0, 5.0, 0.5]}
      evaluation = %*{"pin_suites": {}, "algebras": {"rga4d": {
        "suites": {"ok": 3, "failed": 0},
        "functions": {"f(M)": moved, "g(M)": moved, "k(M)": moved, "p(M)": moved},
        "times": times,
        "clocks_apart": {
          "a": [3.88, 3.58, 0.5], "b": [3.88, 3.58, 0.54], "c": [3.88, 3.58, 0.76],
          "d": [3.88, 3.58, 0.5],  # each build met both clocks, so wall time agrees with cycles
          "e": [3.88, 3.58, 1.08],  # change left `h(M)` alone
          "i": [3.58, 3.88, 0.46],  # `j` met one clock, so half of `k(M)` alone did this
          "l": [3.88, 3.87, 0.54],  # host moved clock of pairs, and both builds ran at one
        }}}}
      spread = Spread(low: 0.9, high: 1.1, count: 30)
      said = "In most runs, <code>f(M)</code> ran at 3.58 GHz with the change and at 3.88 GHz at " &
          "pin. So it took ×0.54 of the wall time of pin there."  # median of its three rows
    for html in [htmlEvidence(evaluation, baselines, spread),
        tableTimes(evaluation, baselines, spread)]:
      check said in html
      check html.count("GHz with the change") == 1  # no other function ran at clock of its own


  test "evidence shows one row per function that moved, gains first, and counts rest":
    let
      baselines = {"rga4d": %*{"measurands": {
        "a": {"library": "f(M)", "symbol": "∧"}, "b": {"library": "f(M)", "symbol": "∧"},
        "c": {"library": "g(M)", "symbol": "∨"}, "d": {"library": "k(M)", "symbol": "∙"}}}}.toTable
      counts = %*{"multiplies": 10, "bytes_moved": 100}
      evaluation = %*{"pin_suites": {"rga4d": {"ok": 3, "failed": 0}}, "algebras": {"rga4d": {
        "suites": {"ok": 3, "failed": 0},
        "functions": {
          "f(M)": {"before": counts, "after": {"multiplies": 5, "bytes_moved": 50}},
          "g(M)": {"before": counts, "after": counts},
          "k(M)": {"before": counts, "after": {"multiplies": 20, "bytes_moved": 100}},
          "h(M)": {"before": counts, "after": counts}},
        "times": {"a": [10.0, 5.0, 0.5], "b": [10.0, 6.0, 0.6], "c": [10.0, 10.0, 1.0],
          "d": [10.0, 15.0, 1.5]}}}}
      html = htmlEvidence(evaluation, baselines, Spread(low: 0.9, high: 1.1, count: 30))
    check html.count("<tr><td>") == 2  # f and k; g stayed within spread
    check html.find("<code>f(M)</code>") < html.find("<code>k(M)</code>")  # gain before loss
    check "<span class=\"serves\">a, b</span>" in html  # operations f serves, named once
    check "class=\"gain\"" in html and "class=\"loss\"" in html  # each side drawn
    check "1 operation whose function moved stayed within spread." in html  # rest counted
    check "Other functions moved: <code>h(M)</code>." in html  # helper named


suiteInProc "Internal: Search":
  test "row shows while its words hold every word typed, case folded in ASCII":
    const words = "wedge_point_point g007 ∧ wedge point"
    check isFound(words, toWords(""))  # nothing typed shows every row
    check isFound(words, toWords("  "))  # blanks alone are no word
    check isFound(words, toWords("WEDGE"))  # case folds, as row words do
    check isFound(words, toWords("g00 ∧"))  # each word may be part of one
    check not isFound(words, toWords("wedge dot"))  # one word missing hides row
    check not isFound(words, toWords("Ⅹ"))  # symbol absent hides row



type CellFixed = object
  ## Define fixture cell that holds its terms in place with their count, as P12 proposes.
  terms: array[2, BasisSigned]
  count: range[0..2]


iterator items(cell: CellFixed): BasisSigned =
  ## Yield each term of fixture cell, in order.
  for i in 0..<cell.count: yield cell.terms[i]


suiteInProc "Internal: Cells":
  test "table reads cell for cell, sign included, in both cell shapes":
    let wedge = cells(CAYLEYS_WEDGE.base)
    check wedge["E1,E2"] == %*[{"to": "E12", "neg": false}]  # 𝐞₁ ∧ 𝐞₂ = 𝐞₁₂
    check wedge["E2,E1"] == %*[{"to": "E12", "neg": true}]  # antisymmetric
    check not wedge.hasKey("E1,E1")  # vector wedge itself vanishes
    check cells(CAYLEY_ATTITUDE).len > 0  # 1D table reads too


  test "table reads cell that holds its terms in place with their count":
    var table: array[Basis, CellFixed]
    table[Basis.E1] = CellFixed(
      terms: [BasisSigned(basis: Basis.E12), BasisSigned(basis: Basis.E1, is_negated: true)],
      count: 2,
    )
    table[Basis.E2] =
      CellFixed(terms: [BasisSigned(basis: Basis.E2), BasisSigned(basis: Basis.E1)], count: 1)
    let read = cells(table)
    check read["E1"] == %*[{"to": "E12", "neg": false}, {"to": "E1", "neg": true}]  # in order
    check read["E2"] == %*[{"to": "E2", "neg": false}]  # term past count left out
    check read.len == 2  # empty cells left out



suiteInProc "Internal: Pages":
  let ids_docket = %*{"ids": {"rga4d/wedge": "G001", "rga4d/wedge_point_point": "G002"}}
    ## Hold docket file allotting both rows of `sheetDocket`.

  func sheetDocket(multiplies_library, multiplies_reference: int; runtime: JsonNode): Sheet =
    ## Build one algebra: general and typed wedge over one library function, bound of 54.
    let bound = %*{"multiplies": 54, "bytes_moved": 384, "shape": "Wedge", "is_chain": false}
    Sheet(
      name: "rga4d",
      title: "Rigid 4D",
      dimensions: 4,
      measurements_static: %*{
        "measurands": {
          "wedge": {"library": "∧(M,M)", "dense": "denseWedge(M,M)", "symbol": "∧",
            "bound": bound},
          "wedge_point_point": {"library": "∧(M,M)", "reference": "wedge(P,P)", "symbol": "∧",
            "bound": bound},
        },
        "functions": {
          "∧(M,M)": {"total": {"multiplies": multiplies_library},
            "movement": {"bytes_moved": 512}},
          "wedge(P,P)": {"total": {"multiplies": multiplies_reference},
            "movement": {"bytes_moved": 112}},
        },
      },
      measurements_runtime: %*{"taken": {"date": "d", "machine": "m"}, "measurands": runtime},
    )


  test "shell names font faces it embeds, and assembly fills every token":
    let
      text_shell =
        "<title>@TITLE@</title><style>src: url(@EMBED:a.woff2@) url(@EMBED:b.ttf@)</style>@BODY@"
      page = assemble(
        text_shell,
        "A & B",
        "<p>body</p>",
        {
          "a.woff2": "xyz".toDataUrl("a.woff2"), "b.ttf": "uvw".toDataUrl("b.ttf"),
        }.toTable,
      )
    check fontFacesAsked(text_shell) == @["a.woff2", "b.ttf"]  # both font faces asked, in order
    check page == "<title>A &amp; B</title><style>src: url(data:font/woff2;base64,eHl6) " &
        "url(data:font/ttf;base64,dXZ3)</style><p>body</p>"  # each byte, media type by extension


  test "font face goes in at each token that names it, and token of font face unknown stays":
    let font_faces = {"a.ttf": "xyz".toDataUrl("a.ttf")}.toTable
    for (text_shell, page) in {
      "@BODY@": "B",  # shell with no token
      "@EMBED:a.ttf@": "data:font/ttf;base64,eHl6",  # token is whole shell
      "(@EMBED:a.ttf@)(@EMBED:a.ttf@)":
        "(data:font/ttf;base64,eHl6)(data:font/ttf;base64,eHl6)",
      "(@EMBED:b.ttf@)(@EMBED:a.ttf@)": "(@EMBED:b.ttf@)(data:font/ttf;base64,eHl6)",
      "(@EMBED:a.ttf": "(@EMBED:a.ttf",  # token that nothing closes
    }:
      check assemble(text_shell, "", "B", font_faces) == page
    check fontFacesAsked("(@EMBED:a.ttf@)(@EMBED:a.ttf@)") == @["a.ttf"]  # named once
    for font_face in ["a.otf", "a", ""]:
      expect ValueError: discard "xyz".toDataUrl(font_face)  # media type that shell never names


  test "page goes up inside skeleton, and shell carries none of its own":
    const shell_html = staticRead("../pages/shell.html")
    let
      page = "<title>T</title><p>∧</p>"
      document = hosted(page)
      (opening, closing) = SKELETON_HOST
    check document.startsWith("<!doctype html>")  # standards mode
    check "<meta charset=\"utf-8\">" in opening  # page's text read as UTF-8
    check "name=\"viewport\"" in opening  # phone width laid out as phone holds it
    check document[opening.len .. ^(closing.len+1)] == page  # page whole, unchanged
    check opening.endsWith("<body>") and closing.startsWith("</body>")  # page inside body
    for tag in ["<!doctype", "<html", "<head", "<body", "<meta"]:
      check tag notin shell_html.toLowerAscii  # shell holds no skeleton, so none doubles
    check digestPage(page) == digest(document)  # skeleton counts in digest of publication


  test "page holds no byte beyond ASCII, so it reads alike in any decoding, as #1481D8 asks":
    let page = assemble(
      "<title>@TITLE@</title><style>a::after { content: \" ↓\"; }</style>@BODY@" &
        "<script>const dot = \"·\", letter = \"𝐆\";</script>",
      "Layer · 𝐆",
      "<p title=\"·\">Layer 0 · 𝐆</p>",
      initTable[string, DataUrl](),
    )
    check page.allIt(ord(it) < 0x80)  # host read page as Latin-1 on #1481, though it says UTF-8
    check "<title>Layer &#183; &#119814;</title>" in page  # title takes character reference
    check "<p title=\"&#183;\">Layer 0 &#183; &#119814;</p>" in page  # so do text and attribute
    check "content: \" \\002193 \"" in page  # style takes CSS escape, closed by space it eats
    check "dot = \"\\u00B7\", letter = \"\\uD835\\uDC06\"" in page  # script takes UTF-16 units


  test "bold letter with bar mark is boxed with its mark, and tags, SVG and script pass as are":

    func stripped(html: string): string =
      ## Drop tags, leaving text reader copies.
      var is_tag = false
      for c in html:
        if c == '<': is_tag = true
        elif c == '>': is_tag = false
        elif not is_tag: result.add c

    const shell_html = staticRead("../pages/shell.html")
    let
      prose = "<p>Below, 𝐜̱ is left, (𝐜̄∧𝐚) right, and 𝐆̲𝐦̲̅ both.</p>"
      marked = htmlMarked(prose)
      kept = "<svg><text>𝐜̱</text></svg><script>let a = \"𝐜̱\"</script><p title=\"𝐜̱\">c̄</p>"
    check "<span class=\"word\"><span class=\"mark under\">𝐜̱</span></span>" in marked
      # bar under, mark kept in box
    check "<span class=\"word\">(<span class=\"mark over\">𝐜̄</span>∧𝐚)</span>" in marked
      # whole word kept on one line
    check "<span class=\"mark under tall\">𝐆̲</span><span class=\"mark under over\">𝐦̲̅</span>" in
        marked  # capital is tall, two marks draw two bars
    check "over tall" in htmlMarked("𝐛̄") and "tall" notin htmlMarked("𝐞̄")  # ascender only
    check stripped(marked) == stripped(prose)  # text reader copies is text source holds
    check htmlMarked(kept) == kept  # SVG, script, attribute and Latin letter pass as they are
    for rule in [".mark.under::after", ".mark.over::before", ".mark.over.tall::before", ".word"]:
      check rule in shell_html  # shell draws each box marking makes


  test "every Noto font face ships whole, as TrueType of its own release":
    for font_face in FONT_FACES:
      if font_face.toLowerAscii.startsWith("noto"):
        check font_face.endsWith(".ttf")  # Article X.8: Noto font face whole, never subset


  test "spread reads functions left alone where others moved, over runs in use, and holds 99%":
    var
      measurands = newJObject()
      times = newJObject()  # 400 ratios, evenly from ×0.90 to ×1.10
      times_few = newJObject()  # 100 ratios, each ×1.00
    for i in 0 ..< 400:
      measurands["m" & $i] = %*{"library": "f" & $i}
      times["m" & $i] = %*[1.0, 1.0, 0.9 + 0.2 * float(i) / 399.0]
    for i in 0 ..< 100: times_few["m" & $i] = %*[1.0, 1.0, 1.0]
    measurands["sum"] = %*{"library": "+"}
    measurands["chain"] = %*{"library": ""}  # composition, which no function names
    let
      baselines = {"rga4d": %*{"measurands": measurands},
          "cga5d": %*{"measurands": measurands}}.toTable
      moved = %*{"+": {"before": {"adds": 2}, "after": {"adds": 1}}}
      current = %*{"taken": {"runs": RUNS_EVALUATION}, "algebras": {
        "rga4d": {"functions": moved, "times": times},
        "cga5d": {"functions": {}, "times": {"m0": [1.0, 1.0, 0.1], "m1": [1.0, 1.0, 9.0]}},
      }}
      older = %*{"taken": {"runs": 5}, "algebras": {"cga5d": {"functions": moved,
          "times": {"m0": [1.0, 1.0, 0.5], "m1": [1.0, 1.0, 2.0]}}}}
      few = %*{"taken": {"runs": RUNS_EVALUATION},
          "algebras": {"rga4d": {"functions": moved, "times": times_few}}}
      quiet = %*{"taken": {"runs": RUNS_EVALUATION},
          "algebras": {"rga4d": {"functions": {}, "times": times}}}
    times["sum"] = %*[1.0, 1.0, 0.2]  # function that change moved
    times["chain"] = %*[1.0, 1.0, 0.3]
    let read = spread([current, older], baselines)
    check read.count == 400  # moved, chain, quiet algebra and evaluation over five runs left out
    check read.low == times["m2"][2].getFloat and read.high == times["m397"][2].getFloat
      # 99%: two ratios of 400 cut from each end
    check "99% of 400 time ratios" in textSpread(read.low, read.high, read.count, 1)
    for document in [few, quiet]:  # 100 ratios cut none from each end, and quiet one gives none
      let assumed = spread([document], baselines)
      check assumed.count == 0 and assumed.low < 1.0 and assumed.high > 1.0


  test "every grid in shell and docket bounds its columns, so wide content scrolls in place":
    const shell_html = staticRead("../pages/shell.html")
    let
      docket = bodyDocket([sheetDocket(81, 12, %*{})], ids_docket, [], "bd6b23c590d7", "")
      style_docket = docket.split("<style>")[1].split("</style>")[0]
    var unbounded: seq[string]
    for rule in (shell_html & style_docket).split('}'):
      let body = rule.split('{')
      if body.len < 2 or "display: grid" notin body[^1]: continue
      if "grid-template-columns" notin body[^1]: unbounded.add body[^2].strip
    checkpoint "unbounded: " & unbounded.join(", ")
    check unbounded.len == 0  # grid child of auto width widens page at phone width


  test "rule reads choice inside its own controls, so no click walks whole page":
    # Case: 124 rules opened with `body:has()`, so each key and each click styled for 0.07 s.
    const
      shell_html = staticRead("../pages/shell.html")
      subjects = [".controls", ".tabs", ".tiles", "header", "label"]
        ## List small parts of page, whose elements browser walks for each such rule.
    let
      docket = bodyDocket([sheetDocket(81, 12, %*{})], ids_docket, [], "bd6b23c590d7", "")
      listing = bodyListing([], 0, 0, "", "", "bd6b23c590d7")
    var count = 0
    for css in [shell_html, docket, listing, htmlWalker("")]:
      var at = css.find(":has(")
      while at >= 0:
        let subject = css[css.rfind(Whitespace + {'}', '~', ',', '>'}, last = at)+1..<at]
        if subject != "`":  # Comment of shell names selector between backticks.
          check subject.replace(":not(") in subjects
          inc count
        at = css.find(":has(", at + 1)
    check count > 10  # rules are read at all


  test "each input of Performance stands before part that it rules, as rule of sibling asks":
    let
      docket = bodyDocket([sheetDocket(81, 12, %*{})], ids_docket, [], "bd6b23c590d7", "")
      body = docket[0..<docket.find("<style>")] & docket[docket.find("</style>")..^1]
      places = ["id=\"typed\"", "class=\"tabs\"", "class=\"overview\"", "class=\"controls\"",
        "class=\"rows\""].mapIt(body.find(it))
    check places.allIt(it >= 0) and places.isSorted  # tick, tabs, facts, dropdowns, then rows
    check "<div class=\"rows\"" notin body[0..<places[3]]  # no rows before their dropdowns


  test "rule through class and bare tag never outranks one-class rule of element it reaches":
    # Case: Performance summary drew its bars over each other at 1100 px, as Architect found.
    #   Shell's `.summary div`, written for proposal page's summary card, reached docket's
    #   `div.summary` too. It outranked `.aggregate`, `.bars` and `.bar` on their columns.
    # Domain: every element docket and proposal page draw, under every rule they ship.
    const
      shell_html = staticRead("../pages/shell.html")
      characters_name = {'a'..'z', '0'..'9', '-', '_'}  # Class name, as pages spell it.
      characters_tag = {'a'..'z', '0'..'9'}
      tags_void = ["br", "hr", "img", "input", "link", "meta", "source", "wbr"]

    func rules(css: string):
        (Table[string, seq[string]], seq[tuple[name, tag: string, properties: seq[string]]]) =
      ## Read properties of each one-class rule by class, and each rule through class and tag.
      ##   Rule inside `@media` counts as one outside, since either can apply.
      var
        text = css
        start = text.find("/*")
      while start >= 0:
        text.delete(start .. text.find("*/", start) + 1)
        start = text.find("/*")
      for rule in text.split('}'):
        let parts = rule.split('{')
        if parts.len < 2: continue
        let properties = parts[^1].split(';').mapIt(it.split(':')[0].strip).filterIt(it.len > 0)
        for selector in parts[^2].split(','):
          let words = selector.splitWhitespace
          if words.len == 0 or words.len > 2 or not words[0].startsWith('.'): continue
          let name = words[0][1..^1]
          if not name.allCharsInSet(characters_name): continue
          if words.len == 1: result[0].mgetOrPut(name, @[]).add properties
          elif words[1].allCharsInSet(characters_tag): result[1].add (name, words[1], properties)

    func outranked(body, css: string): seq[string] =
      ## Name each property that rule through ancestor's class and bare tag takes.
      ##   It takes it from element's own one-class rule.
      ##     E.g. `.summary div` takes `display` from `.bar`.
      ##   Class and tag outrank one class, so own rule loses wherever both set property.
      let (rules_class, rules_tag) = rules(css)
      var
        open: seq[tuple[tag: string, classes: seq[string]]]  # Elements open, outermost first.
        at = body.find('<')
      while at >= 0:
        let
          stop = body.find('>', at)
          inside = body[at+1..<stop]
        at = body.find('<', stop)

        # Close innermost open element of tag; skip comment and doctype.
        if inside.startsWith('/'):
          var index = open.high
          while index >= 0 and open[index].tag != inside[1..^1]: dec index
          if index >= 0: open.setLen(index)
          continue
        if inside.startsWith('!'): continue

        # Read tag and classes; script and style hold no element.
        let
          tag = inside.splitWhitespace[0]
          start = inside.find(" class=\"")
          classes =
            if start < 0: @[]
            else: inside[start+8..<inside.find('"', start + 8)].splitWhitespace
        if tag in ["script", "style"]: at = body.find("</" & tag, stop)

        # Gather what ancestors' rules set on tag, then name what element's own rules lose.
        var reaching: seq[(string, string)]
        for (_, classes_ancestor) in open:
          for (name, tag_rule, properties) in rules_tag:
            if tag_rule != tag or name notin classes_ancestor: continue
            for property in properties: reaching.add ("." & name & " " & tag, property)
        for name in classes:
          for (rule, property) in reaching:
            if property notin rules_class.getOrDefault(name): continue
            result.add "`" & rule & "` over `." & name & "` on `" & property & "`"
        if tag notin tags_void and tag notin ["script", "style"]: open.add (tag, classes)
      result = result.deduplicate

    func styles(body: string): string =
      ## Read rules page carries in its own `style` elements.
      for part in body.split("<style>")[1..^1]: result.add part.split("</style>")[0] & "\n"

    let
      overlay = Overlay(
        name: "p",
        title: "P01: P",
        url: "u",
        functions: {"rga4d": %*{"∧(M,M)": {"after": {"multiplies": 54, "bytes_moved": 384}}}}
          .toTable,
      )
      docket = bodyDocket([sheetDocket(81, 12, %*{})], ids_docket, [overlay], "bd6b23c590d7", "")
      record = Proposal(
        number: 1,
        name: "p",
        directory: "proposals/01-p",
        title: "P",
        body: parseBlocks("**What it is.** It.\n\n## Problem\n\nWhy.\n"),
        claims: newJArray(),
      )
      proposal = bodyProposal(
        record,
        [record],
        nil,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
        "",
      )
    for body in [docket, proposal]:
      let found = outranked(body, shell_html & styles(body))
      checkpoint "outranked: " & found.join(", ")
      check found.len == 0  # own rule of element holds, so no page's rule reshapes another's
    check "<dl class=\"summary\">" in proposal  # proposal page's card still read


  test "every stack holds each family of sans stack before any family shell does not ship":
    const shell_html = staticRead("../pages/shell.html")
    var shipped, gaps: seq[string]
    for rule in shell_html.split("@font-face")[1..^1]:
      let family = rule.split('"')[1]
      if family notin shipped: shipped.add family
    var stacks: seq[seq[string]]  # sans first, then serif and mono
    for name in ["sans", "serif", "mono"]:
      let
        at = shell_html.find("--" & name & ": ") + name.len + 4
        families = shell_html[at..<shell_html.find(';', at)].split(',')
      stacks.add @[]
      for family in families:
        let bare = family.strip.strip(chars = {'"'})
        if bare notin shipped: break
        stacks[^1].add bare
    for stack in stacks[1..^1]:
      for family in stacks[0]:
        if family notin stack: gaps.add stack[0] & " stack lacks " & family
    checkpoint "gaps: " & gaps.join(", ")
    check gaps.len == 0  # Article X.8: stack falls to font face page ships, never to system


  test "every family shell ships reaches weight 600, so browser synthesises no bold":
    const shell_html = staticRead("../pages/shell.html")
    var heaviest: Table[string, int]  # heaviest weight font faces of each family cover
    for rule in shell_html.split("@font-face")[1..^1]:
      let
        family = rule.split('"')[1]
        at = rule.find("font-weight: ") + "font-weight: ".len
        weights = rule[at..<rule.find(';', at)].splitWhitespace.mapIt(it.parseInt)
      heaviest[family] = max(heaviest.getOrDefault(family), weights.max)
    var light: seq[string]
    for family, weight in heaviest.pairs:
      if weight < 600: light.add family & " at " & $weight
    checkpoint "light: " & light.join(", ")
    check light.len == 0  # Article X.8: bold asked of lighter set is bold browser synthesises


  test "docket rows carry identifiers docket file allots":
    let
      sheet = Sheet(
        name: "rga4d",
        title: "Rigid 4D",
        dimensions: 4,
        measurements_static: %*{"measurands": {"wedge": {"library": "∧(M,M)", "symbol": "∧"}},
          "functions": {"∧(M,M)": {"total": {"multiplies": 81}}}},
        measurements_runtime: %*{"taken": {"date": "d", "machine": "m"}, "measurands": {}},
      )
      ids = %*{"schema": 1, "kind": "docket", "next": 8, "ids": {"rga4d/wedge": "G007"}}
    check "G007 · ∧" in bodyDocket([sheet], ids, [], "bd6b23c590d7", "")  # shown beside symbol


  test "docket measures typed row against reference, general row against multivector bound":
    let
      body = bodyDocket([sheetDocket(81, 12, %*{})], ids_docket, [], "bd6b23c590d7", "")
    check "library 81 multiplies, reference 12, multivector lower bound 54\"" in body  # typed
    check "library 81 multiplies, multivector lower bound 54\"" in body  # general, no tick
    check ">×6.75<" in body and ">×1.50<" in body  # each over what it is measured against
    check body.count("<b style=") == 2  # tick at multivector bound, typed row only, both counts


  test "header names each date runs were taken on, with algebras timed then":
    var later = sheetDocket(81, 12, %*{})
    later.name = "rga3d"
    later.title = "Rigid 3D"
    later.measurements_runtime["taken"]["date"] = %"e"
    let
      both = bodyDocket([sheetDocket(81, 12, %*{}), later], ids_docket, [], "bd6b23c590d7", "")
      one = bodyDocket([sheetDocket(81, 12, %*{})], ids_docket, [], "bd6b23c590d7", "")
    check "time d for Rigid 4D, e for Rigid 3D, m" in both  # each algebra under its own date
    check "time d, m" in one  # one date stays plain


  test "time bar is median of run ratios, and each run is one tick":
    let
      runs = %*{"wedge_point_point": {
        "library": {"ns_median": 11.0, "share_nan": 0.0, "ns_runs": [12.0, 10.0, 11.0]},
        "reference": {"ns_median": 4.0, "share_nan": 0.0, "ns_runs": [4.0, 5.0, 3.0]}}}
      body = bodyDocket([sheetDocket(81, 12, runs)], ids_docket, [], "bd6b23c590d7", "")
    check ">×3.00<" in body  # median of 3.00, 2.00 and 3.67; ratio of medians reads 2.75
    check "runs ×3.00 ×2.00 ×3.67" in body  # each run named, in run order
    check body.count("<s style=") == 3  # one tick for each run


  test "general row times against its dense form":
    let
      runs = %*{"wedge": {
        "library": {"ns_median": 8.5, "share_nan": 0.0, "ns_runs": [8.0, 9.0]},
        "dense": {"ns_median": 3.5, "share_nan": 0.0, "ns_runs": [4.0, 3.0]}}}
      body = bodyDocket([sheetDocket(81, 12, runs)], ids_docket, [], "bd6b23c590d7", "")
    check "library 8.5 ns, dense form 3.5 ns" in body  # general row names what it times against
    check ">×2.50<" in body and body.count("<s style=") == 2  # median of 2.00 and 3.00, two ticks


  test "each dropdown option has rule that reads it, and each row class that rule wants":
    let
      runs = %*{"wedge_point_point": {
        "library": {"ns_median": 11.0, "share_nan": 0.0, "ns_runs": [12.0, 10.0, 11.0]},
        "reference": {"ns_median": 4.0, "share_nan": 0.0, "ns_runs": [4.0, 5.0, 3.0]}}}
      body = bodyDocket([sheetDocket(81, 12, runs)], ids_docket, [], "bd6b23c590d7", "")

    func tagOpening(body, measurand: string): string =
      ## Read opening tag of row naming measurand.
      let
        at = body.find("<span class=\"n\">" & measurand & "</span>")
        start = body.rfind("<details ", last = at)
      body[start..body.find('>', start)]

    let (typed, general) = (tagOpening(body, "wedge_point_point"), tagOpening(body, "wedge"))
    for select in ["sort", "show", "operation", "operand"]:
      check "<select id=\"" & select & "\">" in body  # dropdown, never radio
    check "type=\"radio\" name=\"sort\"" notin body and "name=\"show\"" notin body  # none left
    for key in ["bytes", "multiplies", "time", "spread", "divides", "checks"]:
      check "--o-" & key & ":" in typed  # rank under every sort
      check "option[value=\"" & key & "\"]:checked)~.algebra details.row { order: var(--o-" &
          key in body
    for name_class in ["over-multiplies", "over-bytes", "over-time", "over", "typed"]:
      check " " & name_class & " " in typed or " " & name_class & "\"" in typed  # 81>12, ×3
      check "value=\"" & name_class & "\"]:checked)~.algebra details.row:not(." & name_class &
          ")" in body
    check "over-time" notin general and "at-bound" notin general  # untimed; 512 bytes > 384
    check "--o-spread:0" in typed and "--o-spread:1" in general  # runs spread; none sorts last
    check "operation-wedge operand-point" in typed and "operand-" notin general  # id split
    check ":not(.operation-wedge)" in body and ":not(.operand-point)" in body  # one rule each
    check "<option value=\"wedge\" class=\"in-rga4d\">wedge ∧</option>" in body  # symbol beside


  test "search box finds row by its words, and shell hides row script marks unfound":
    const
      shell_html = staticRead("../pages/shell.html")
      source_find = staticRead("../src/pga_benchmark/pages/find.nim")
    let
      sheets = [sheetDocket(81, 12, %*{})]
      body = bodyDocket(sheets, ids_docket, [], "bd6b23c590d7", "filter()")
      bare = bodyDocket(sheets, ids_docket, [], "bd6b23c590d7", "")
    check "<input type=\"search\" id=\"find\"" in body and body.count("<script>") == 1  # one
    check "<script>filter()</script>" in body and "<script>" notin bare  # as driver passes it
    check "data-find=\"wedge_point_point g002 ∧ wedge point point\"" in body  # id, kinds, lower
    check "data-find=\"wedge g001 ∧ wedge\"" in body  # general row: no operand kind
    check "classList.add(\"unfound\")" in source_find and
        "details.row.unfound { display: none; }" in shell_html  # script marks, shell hides


  test "typed id splits at longest operand kind, one kind per operand":
    let
      sheet = Sheet(
        name: "cga5d",
        title: "Conformal 5D",
        dimensions: 5,
        measurements_static: %*{"measurands": {
          "bulk_flat_round_point": {"library": "■(M)", "reference": "bulkFlat(R)", "arity": 1},
          "wedge_round_point_dipole": {"library": "∧(M,M)", "reference": "wedge(R,D)",
            "arity": 2}},
          "functions": {}},
        measurements_runtime: %*{"taken": {"date": "d", "machine": "m"}, "measurands": {}},
      )
      body = bodyDocket([sheet], %*{"ids": {}}, [], "bd6b23c590d7", "")
    check "operation-bulk_flat operand-round_point" in body  # round point, never point
    check "operation-wedge operand-round_point operand-dipole" in body  # both, in id order
    check "operand-point" notin body and "operation-bulk_flat_round" notin body  # no half kind


  test "count over reference that spends none reads its excess, never infinite ratio":
    let body = bodyDocket([sheetDocket(81, 0, %*{})], ids_docket, [], "bd6b23c590d7", "")
    check ">81 over 0<" in body and "class=\"open\"" in body  # bar runs to axis end
    check "×inf" notin body and "×nan" notin body  # no ratio divides by zero


  test "proposal draws one bar per count, segment per fate of each operation, counts beside":

    func buildOverlay(title, url: string; functions: JsonNode): Overlay =
      ## Build one proposal changing functions of `rga4d` alone.
      Overlay(name: title, title: title, url: url, functions: {"rga4d": functions}.toTable)

    let
      overlays = [
        buildOverlay("P01: Swap", "u", %*{"∧(M,M)": {"after": {"multiplies": 81,
          "bytes_moved": 384}}}),
        buildOverlay("P02: Drop", "", %*{"∧(M,M)": {"after": nil}}),
        buildOverlay("P03: Keep", "", %*{}),
      ]
      body = bodyDocket([sheetDocket(54, 12, %*{})], ids_docket, overlays, "bd6b23c590d7", "")
      bar = "<i class=\"$1\" style=\"left:0.00%;width:100.00%\"></i></div><span class=\"v\">$2<"
    check body.count("<a href=\"u\">P01: Swap</a>") == 1  # link once, over its algebras
    check "<p>P02: Drop</p>" in body  # unpublished proposal named, unlinked
    check bar % ["lost", "1 → 0 of 1"] in body  # 54 at bound of 54, then 81 over it
    check bar % ["gained", "0 → 1 of 1"] in body  # 512 over 384, then 384 at it
    check bar % ["lost", "1 of 1 → 0 of 0"] in body  # dropped function leaves its count
    check "<div class=\"track\"></div><span class=\"v\">0 of 1 → 0 of 0<" in body  # none at it
    check bar % ["kept", "1 → 1 of 1"] in body  # untouched function keeps its fate
    check "Rigid 4D, multiplies: 1 of 1 at bound now, 0 of 1 with proposal; 0 brought to it, " &
        "1 taken off it" in body  # tip says every count
    check "class=\"gained\">brought to bound by proposal</span>" in body  # legend names fate
    check "/" notin body[body.find("Proposals against")..<body.find("How each figure")].replace(
        "</", "")  # no count left as fraction text


  test "verdict chips say when evaluation removes NaN results":
    let
      baselines = {"rga4d": %*{"measurands": {}}}.toTable
      document_evaluation = %*{
        "pin_suites": {"rga4d": {"ok": 1, "failed": 0}}, "algebras": {"rga4d": {
        "suites": {"ok": 1, "failed": 0}, "functions": {}, "times": {},
        "nan": {"norm": [0.5, 0.0]}}}}
      chips = chipsVerdict(document_evaluation, baselines, Spread(low: 0.9, high: 1.1))
    check "NaN gone in 1" in chips and "chip pass" in chips  # gain named, suites held
    check "no evaluation" in chipsVerdict(nil, baselines, Spread())  # absent evaluation is said



  test "home quotes docket's count of operations at multivector bound on multiplies":
    check countAtBound(sheetDocket(54, 12, %*{}), ids_docket) == (1, 1)  # at bound of 54
    check countAtBound(sheetDocket(81, 12, %*{}), ids_docket) == (0, 1)  # over it


  test "every page opens with its path and each view, linked where published":
    let
      urls = {"home": "https://x/h", "docket": "https://x/d"}.toTable
      docket = htmlBar(urls, "docket")
      proposal = htmlBar(urls, "proposals", is_view = false)
      path_home = "<nav aria-label=\"Path\"><a href=\"" & URL_REPOSITORY & "\">Delegations</a>" &
          "<span aria-hidden=\"true\"> › </span><a href=\"" & URL_DOMAIN & "\">Ronri</a>"
    check path_home & "<span aria-hidden=\"true\"> › </span><a href=\"https://x/h\">" &
        "PGA Benchmark</a></nav>" in docket  # path links repository, domain and home
    check path_home & "</nav>" in htmlBar(urls, "home")  # home leaves itself out of its path
    check "PGA Benchmark</nav>" in htmlBar(initTable[string, string](), "docket")
      # unpublished home named, unlinked
    check "<a class=\"here\" aria-current=\"page\" href=\"https://x/d\">Performance</a>" in
        docket  # view page is marked as current page
    check "<span>Progress</span>" in docket  # unpublished view named, unlinked
    check "<span class=\"here\">Proposals</span>" in proposal  # its view marked, not page
    check docket.find("Progress") < docket.find("Performance") and
        docket.find("Performance") < docket.find("Proposals")  # views in order


  test "title of page is its whole path, whose parts are those of bar":
    check titlePath() == "Delegations › Ronri › PGA Benchmark"  # home ends path
    check titlePath(toData("P04 Basis-set forms")) ==
        "Delegations › Ronri › PGA Benchmark › P04 Basis-set forms"  # as hook of koch asks


  test "home shows picture, title and text of each page, and figure of each view":
    const drawing = "<svg/>"
    let
      map = Row(title: "Map", url: "https://x/a", state: "view", shows: "what `it` is")
      sums = Row(title: "P14 Sums", state: "proposed", shows: "sums")
      body = bodyHome(
        Card(row: Row(title: "Home", shows: "what costs")),
        [Card(row: map, drawing: drawing, figure: "2/4", measure: "boxes")],
        [Card(row: sums)],
        "bd6b23c590d7",
      )
      plate = "<img class=\"plate\" alt=\"\" width=\"320\" height=\"200\" src=\"" &
          "data:image/svg+xml;base64,PHN2Zy8+\">"
    check "<li><a class=\"tile\" href=\"https://x/a\">" & plate & "<h2>Map</h2><p class=\"" &
        "headline\"><b>2/4</b> boxes</p><p class=\"shows\">what <code>it</code> is</p></a></li>" in
        body  # published view linked, with its figure and no state
    check "<li><div class=\"tile\"><div class=\"plate\"></div><h3>P14 Sums</h3><p class=\"" &
        "shows\">sums</p><p class=\"state\">proposed</p></div></li>" in body
      # unpublished proposal unlinked, on bare ground, with its state and no figure
    check "<h1>PGA Benchmark</h1><p class=\"shows\">what costs</p>" in body  # head says what it is
    check "pga <code>bd6b23c</code>" in body  # pin named


  test "row of page gives its title, address, state, text and picture, and no other row does":
    let rows = rows(
      "| Page | State | Shows |\n|---|---|---|\n| [A][a] ![][a.svg] | view | what |\n" &
      "| [B][b] ![][b.svg] | proposed |\n| [C](https://x/c) | view | what |\n\n" &
      "| `src/` | sources | build |\n\n[a]: https://x/a\n[a.svg]: pages/a.svg\n"
    )
    check rows == @[
      Row(title: "A", url: "https://x/a", state: "view", shows: "what", picture: "pages/a.svg")
    ]  # row that lacks cell, row with no picture and row of other table name none
    check rows.row("https://x/a").title == "A" and rows.row("https://x/b") == Row()
    check [Row(title: "A")].row("") == Row()  # unpublished page has no address to find it by


  test "table of pages names each published page, its picture and state of its proposal":
    let
      rows = [
        Row(title: "A", url: "u/a", state: "proposed", picture: "a.svg"),
        Row(title: "B", url: "u/b", state: "view"),
      ]
      urls = {"a": "u/a", "b": "u/b", "c": "u/c"}.toTable
      found = checkRows(rows, urls, {"a": "withdrawn"}.toTable, "README.md").mapIt(it.message)
    check found.len == 3
    check found.anyIt("holds, `withdrawn`; got `proposed` for `a`" in it)  # record moved on
    check found.anyIt("names its picture; got none for `b`" in it)
    check found.anyIt("got none for `c`" in it)
    check checkRows(rows[0..0], {"a": "u/a"}.toTable, {"a": "proposed"}.toTable, "r").len == 0


  test "each published page has row, picture on ground of its domain, and title as page has it":
    const
      rows = rows(staticRead("../README.md"))
      published = staticRead("../pages/published.json")
      drawings = block:
        var drawings: seq[string]
        for row in rows: drawings.add staticRead("../" & row.picture)
        drawings
      colours = ["#a43e41", "#7c2a2e", "#e28f86", "#ffefe3", "#f7b953"]
        ## List colours of `ronri`, ground first, as table of `GUIDE.md` gives them.
    check rows.len == parseJson(published).len  # one row for each page, and no other
    for name, page in parseJson(published).pairs:
      check rows.row(page{"url"}.getStr).picture == "pages/pictures/" & name & ".svg"
    check rows[0].title == words(Message.ViewHome)  # koch takes name of project from first row
    for i, (_, message) in VIEWS: check rows[i+1].title == words(message)  # bar and card agree
    for i, drawing in drawings:
      check " width=\"320\" height=\"200\" viewBox=\"0 0 320 200\">\n<rect width=\"320\" " &
          "height=\"200\" fill=\"" & colours[0] & "\"/>" in drawing  # ground fills it
      check "<text" notin drawing  # card says it beside picture
      check drawings.find(drawing) == i  # no two pages share picture
      for part in drawing.split('#')[1 .. ^1]: check "#" & part[0..<6] in colours


  test "page of proposal tested apart says why, with no failing chip for its evaluation":
    for (status, compiler, standing, reason) in [
      (StatusProposal.Deferred, Compiler.Nim, "deferred", Message.EvidenceDeferred),
      (StatusProposal.Proposed, Compiler.Nimony, "proposed", Message.EvidenceNimony),
    ]:
      let
        record = Proposal(
          number: 98,
          name: "p",
          directory: "proposals/98-p",
          title: "P",
          status: status,
          compiler: compiler,
          claims: newJArray(),
        )
        body = bodyProposal(
          record,
          [record],
          nil,
          initTable[string, string](),
          initTable[string, string](),
          initTable[string, JsonNode](),
          Spread(),
          initTable[string, string](),
          "bd6b23c590d7",
          "",
        )
      checkpoint standing
      check "<p class=\"meta\">" & standing & " · pga <code>bd6b23c</code>" in body  # in header
      check "<span class=\"chip \">" & words(Message.TestedApart) & "</span>" in body  # chip too
      check "no evaluation" notin body and "Claims</h3>" notin body  # nothing reads as failure
      check words(reason) in body  # says why, and that notes hold evidence



suiteInProc "Internal: Shown words":
  const
    map_raw = staticRead("../pages/derivation-map.svg")  ## Read library map as committed.
    sources = [staticRead("../src/pga_benchmark/pages/completion.nim"),
      staticRead("../src/pga_benchmark/pages/docket.nim"),
      staticRead("../src/pga_benchmark/pages/evaluation.nim"),
      staticRead("../src/pga_benchmark/pages/home.nim"),
      staticRead("../src/pga_benchmark/pages/hops.nim"),
      staticRead("../src/pga_benchmark/pages/layers.nim"),
      staticRead("../src/pga_benchmark/pages/listing.nim"),
      staticRead("../src/pga_benchmark/pages/marginalia.nim"),
      staticRead("../src/pga_benchmark/pages/proposal.nim"),
      staticRead("../src/pga_benchmark/pages/shell.nim"),
      staticRead("../src/pga_benchmark/pages/walker.nim"), staticRead("../tools/verbs.nim")]
      ## Read each source that shows words.

  func isNaming(source, message: string): bool =
    ## Tell whether source names message, and no longer name that opens alike.
    var at = source.find(message)
    while at >= 0:
      if at + message.len == source.len or source[at+message.len] notin Letters: return true
      at = source.find(message, at + 1)

  func wordsMap(text: string): seq[string] =
    ## List words of text of map past its tokens and tags: letters in row, two or more.
    ##   Name of code, in `tspan` of class `code`, is none.
    const mark_code = "<tspan class=\"code\">"
    var
      at = 0
      word = ""
    while at <= text.len:
      let is_letter = at < text.len and text[at] in Letters
      if is_letter: word.add text[at]
      elif word.len >= 2: result.add word
      if not is_letter: word = ""
      if at == text.len: break
      if text.continuesWith(mark_code, at): at = text.find("</tspan>", at)
      if text[at] == '<': at = text.find('>', at)
      elif text[at] == MARK_TOKEN: at = text.find(MARK_TOKEN, at + 1)
      inc at


  test "each message holds plain words, which stand in text and in attribute alike":
    for message, row in LUT_WORDS_BY_MESSAGE:
      for language, text in row:
        checkpoint $message & " in " & $language
        check text.len > 0
        for sign in ['<', '>', '"', '&', MARK_TOKEN]: check sign notin text


  test "no two languages share words of one message":
    when Language.low == Language.high: skip()  # one language; starts with second
    else:
      for message, row in LUT_WORDS_BY_MESSAGE:
        for language, text in row:
          for other in Language:
            checkpoint $message
            check other == language or row[other] != text


  test "each message is shown by some page, so no row outlives its place":
    for message in Message:
      checkpoint $message
      check sources.anyIt(it.isNaming("Message." & $message)) or
          (MARK_TOKEN & $message & MARK_TOKEN) in map_raw


  test "message that counts chooses its plural at zero, one and two":
    check [0, 1, 2].mapIt(textMoved(it)) ==
        ["0 functions moved", "1 function moved", "2 functions moved"]
    check [0, 1, 2].mapIt(textOperations(it)) ==
        ["median over 0 operations", "median over 1 operation", "median over 2 operations"]
    check [0, 1, 2].mapIt(textUnchanged(it)) ==
        ["0 unchanged lines", "1 unchanged line", "2 unchanged lines"]
    check [0, 1, 2].mapIt(textDefinitions(it)) == ["0 definitions", "1 definition", "2 definitions"]
    check [0, 1, 2].mapIt(textProposals(it)) == ["0 proposals", "1 proposal", "2 proposals"]
    check [0, 1, 2].mapIt(textChanges(it)) == ["0 changes", "1 change", "2 changes"]
    check [0, 1, 2].mapIt(textNotes(it)) == ["0 notes", "1 note", "2 notes"]
    check [0, 1, 2].mapIt(textSummed(it, false)) ==
        ["0 operations.", "1 operation.", "2 operations."]
    check [0, 1, 2].mapIt(textSummed(it, true)) == ["0 measurands with all three.",
      "1 measurand with all three.", "2 measurands with all three."]
    check [0, 1, 2].mapIt(textBody(it)) == ["body · 0 lines", "body · 1 line", "body · 2 lines"]
    check [0, 1, 2].mapIt(textFlat(it).startsWith($it & (if it == 1: " operation " else:
      " operations "))) == [true, true, true]
    check [0, 1, 2].mapIt((if it == 1: "quote 1 time in" else: "quote " & $it & " times in") in
        textQuoted(it)) == [true, true, true]
    check [0, 1, 2].mapIt(textSpentAlone(true, it)) == [
      "library 0 bytes; nothing derived to measure against",
      "library 1 byte; nothing derived to measure against",
      "library 2 bytes; nothing derived to measure against"]
    check [0, 1, 2].mapIt(textSpent(false, it, 3, true, some(2))) == [
      "library 0 multiplies, reference 3, multivector lower bound 2",
      "library 1 multiply, reference 3, multivector lower bound 2",
      "library 2 multiplies, reference 3, multivector lower bound 2"]
    check textMovement(0, 1, 2, 1, 0, true) ==
        "Library: 0 zero fills, 1 intermediate, 2 copies, 1 error check, 0 divides, inline."
    check textMovement(1, 0, 1, 2, 1, false) ==
        "Library: 1 zero fill, 0 intermediates, 1 copy, 2 error checks, 1 divide, not inline."
    check [0, 1, 2].mapIt(textClaimTables(it, false, false, "rga4d")) == [
      "0 tables equal pristine ones cell for cell at rga4d",
      "1 table equals pristine one cell for cell at rga4d",
      "2 tables equal pristine ones cell for cell at rga4d"]
    check [0, 1, 2].mapIt(textTimeMedian(it, 1.5, 0.0, true)) == [
      "Time, median of 0 runs: library 1.5 ns.", "Time, median of 1 run: library 1.5 ns.",
      "Time, median of 2 runs: library 1.5 ns."]
    check [0, 1, 2].mapIt(textHop(it, ["Bases", "Metric", "Parts"][0..<it])) ==
        ["0 in 0 blocks", "1 in Bases", "2 in 2 blocks"]
    check [0, 1, 2].mapIt(textClaimCount("m", it, "adds", "rga4d")) ==
        ["adds of m at rga4d: 0", "adds of m at rga4d: 1", "adds of m at rga4d: 2"]
    for fact in Fact:  # each figure of Progress takes its words from its count
      checkpoint $fact
      let worded = [0, 1, 2].mapIt(textFact(fact, it).split(' ')[0])
      check worded in [@["boxes", "box", "boxes"], @["routes", "route", "routes"],
        @["places", "place", "places"]]
    check textFact(Fact.BoxesTabled, 1) == "box the library builds from a table of its own"
    check [0, 1, 2].mapIt(textSpread(0.9, 1.1, it, it)) == [
      "Times outside ×0.90 to ×1.10 count as moved. That spread is assumed, since the " &
          "evaluations here time too few functions that a change left alone.",
      "Times outside ×0.90 to ×1.10 count as moved. That spread holds 99% of 1 time ratio, over " &
          "1 run. Each one times a function that a change left alone, while it moved others.",
      "Times outside ×0.90 to ×1.10 count as moved. That spread holds 99% of 2 time ratios, " &
          "over 2 runs. Each one times a function that a change left alone, while it moved " &
          "others."]
    check [0, 1, 2].mapIt(textListed(["a", "b", "c"][0..it])) == ["a", "a and b", "a, b and c"]


  test "value that person reads is written apart from value that style sheet reads":
    check [0, 7, 999, 2125, -1234567].mapIt(grouped(it)) == ["0", "7", "999", "2 125", "−1 234 567"]
    check decimal(1234.5678) == "1234.57" and decimal(0.5, 1) == "0.5"
    check textRatio(0.725) in ["×0.72", "×0.73"] and textPercent(12) == "12%"
    check fixed(12.5) == "12.50"  # style sheet reads decimal point in every language


  test "false language runs each message longer, by its own words, and none of its markup":
    check lengthened("Find") == "Find Find Find"  # three times, up to 10 characters
    check lengthened("undecided works").runeLen in 30..45  # twice, up to 30
    check lengthened("Select a proposal in the graph to read it").runeLen in 61..80  # half again
    check lengthened("by <a href=\"x\">P01</a>") == "by <a href=\"x\">P01</a> by P01 by P01"
    check lengthened("a" & MARK_DATA_OPEN & "b" & MARK_DATA_CLOSE).count(MARK_DATA_OPEN) == 1
    for message in Message: check words(message) == LUT_WORDS_BY_MESSAGE[message][LANGUAGE_SHOWN]
      # build that ships runs none longer


  test "word that no table holds is finding, and message or datum is none":

    func message(text: string): string =
      ## Give text as message of false language.
      MARK_MESSAGE_OPEN & text & MARK_MESSAGE_CLOSE

    func datum(text: string): string =
      ## Give text as datum of false language.
      MARK_DATA_OPEN & text & MARK_DATA_CLOSE

    func assembled(body: string): string =
      ## Assemble page of body as build does, so each mark stands as character reference.
      assemble("@BODY@", "", body, initTable[string, DataUrl]())

    let passing = [
      "<p>" & message("Every box") & " · 4D ×1/8 &amp; " & datum("P04 Basis set forms") & "</p>",
      "<p>" & message("as <a href=\"https://x/y\">" & datum("P01 Title") & "</a> says") & "</p>",
      "<p title=\"" & message("Clear") & "\" class=\"note wide\"><code>nimZeroMem</code></p>",
      "<style>.note{color:red}</style><script>const a = 'word';</script><!-- plain words -->",
      "<svg><text>where gr</text></svg><pre class=\"code\"><code>let a = 1</code></pre>",
    ]
    for body in passing: check checkWorded(assembled(body), "p").len == 0
    let failing = {
      "<p>Every box</p>": "in text; add message to `words.nim`, or mark datum by `toData`; got " &
          "`Every box`.",
      "<p>" & message("Every") & " box</p>": "got `box`.",
      "<pre>terms of table</pre>": "got `terms of table`.",
      "<p>4D Œuvre</p>": "got `Œuvre`.",  # word opens past ASCII
      "<p>Ωμέγα</p>": "got `Ωμέγα`.",  # word has no letter of ASCII
      "<p>" & MARK_MESSAGE_OPEN & "Every box</p>": "got `1` messages and `0` data open",
    }
    for (body, words_finding) in failing:
      let findings = checkWorded(assembled(body), "p")
      checkpoint body
      check findings.len == 1 and words_finding in findings[0].message
    for attribute in ATTRIBUTES_SHOWN:
      let findings = checkWorded(assembled("<p " & attribute & "=\"Clear\"></p>"), "p")
      checkpoint attribute
      check findings.len == 1 and "in `" & attribute & "`; " in findings[0].message


  test "each word of library map is token of table, and each token names message":
    const notation = ["cos", "cosh", "exp", "gr", "pq", "sin", "sinh", "tan", "tanh"]
      ## List functions of book, and product of two factors, which every language writes alike.
    check wordsMap("<text>where k = gr 𝐮<tspan class=\"code\">Basis.origin</tspan></text>") ==
        @["where", "gr"]  # reading that finds no word shows nothing
    for tag in ["text", "title", "desc"]:
      var
        at = map_raw.find("<" & tag & " ")
        count = 0
      while at >= 0:
        let ending = map_raw.find("</" & tag & ">", at)
        checkpoint map_raw[at..<ending]
        if not map_raw.continuesWith("<text class=\"code ", at):  # names of code alone
          check wordsMap(map_raw[at..<ending]).allIt(it in notation)
        inc count
        at = map_raw.find("<" & tag & " ", ending)
      check count == map_raw.count("</" & tag & ">") and count > 0
    let filled = svgWorded(map_raw)
    check MARK_TOKEN notin filled and "Interior products</text>" in filled
    check svgWorded("<text>@MapNothing@ @MapInput@</text>") == "<text>@MapNothing@ input</text>"
      # token that names no message stays


  test "page names its language on root, and on element that holds its body":
    const shell_html = staticRead("../pages/shell.html")
    let document = hosted(assemble(shell_html, "T", "<p>B</p>", initTable[string, DataUrl]()))
    check "<html lang=\"en\">" in document
    check "<div lang=\"en\"><p>B</p></div>" in document
    check document.count("lang=\"en\"") == 2
    check "walker.setAttribute(\"lang\", cstring($LANGUAGE_SHOWN))" in sources[10]
      # walker stands outside that element
    var strings = shell_html.split("content: \"")  # style draws words by attribute alone
    strings.delete(0)
    for text in strings: check text[0..<text.find('"')].allIt(it notin Letters)



suiteInProc "Internal: Proposal list":
  func listed(number: int, status = "proposed", bases: seq[int] = @[]): Proposal =
    ## Build proposal at number, titled after it, with status and bases by number.
    let citation = "P" & align($number, 2, '0')
    parseProposal(
      "# " & citation & ": Title " & $number & "\n",
      "",
      %*{"status": status, "implemented_in": "abc", "builds_on": bases.mapIt("p" & $it),
        "claims": []},
      "proposals/" & align($number, 2, '0') & "-p" & $number,
    )[0]

  let
    proposals = @[listed(1), listed(2, bases = @[1]), listed(3, bases = @[2]),
      listed(4, "implemented"), listed(5)]
    urls = {"p1": "https://example.org/p1", "p3": ""}.toTable
    proposals_skipping = @[listed(1), listed(2), listed(3, bases = @[1]), listed(4, bases = @[2]),
      listed(5), listed(6, bases = @[3, 4, 5])]
      ## Hold P06 on two bases of layer 1, P03 in its row, and on P05 of layer 0, which skips.

  func shownBy(figure, selection: string): seq[string] =
    ## List tag of each piece figure shows while `selection` is selected, solid or dashed.
    for element in figure.split("<i class=\"segment")[1..^1]:
      let tag = element[0..<element.find("></i>")]
      for attribute in ["data-solid=\"", "data-dashed=\""]:
        let at = tag.find(attribute)
        if at < 0: continue
        let from_names = at + attribute.len
        if selection in tag[from_names..<tag.find('"', from_names)].split(' '):
          result.add tag
          break

  func linksPiece(tag: string): seq[string] =
    ## Read links piece runs along, base first, from its tag.
    let at = tag.find("data-link=\"") + "data-link=\"".len
    tag[at..<tag.find('"', at)].split(", ")

  func style(figure, piece, link: string; selection = ""): string =
    ## Read style of first piece of class `piece` that runs along link in figure.
    ##   Piece is first that `selection` shows, where given; links route by selection.
    for element in figure.split("<i class=\"" & piece & "\" data-link=\"")[1..^1]:
      let tag = "\" data-link=\"" & element[0..<element.find("></i>")]
      if link notin linksPiece(tag): continue
      if selection.len > 0 and
          shownBy("<i class=\"segment" & tag & "></i>", selection).len == 0: continue
      return tag[tag.find("style=\"") + "style=\"".len..^2]

  func left(piece: string): string =
    ## Read left edge of piece from its style.
    piece[piece.find("left: calc(") + "left: calc(".len..<piece.find("); ")]

  func reach(piece: string): string =
    ## Read right end of horizontal piece from its style.
    let at_end = piece.find("width: calc((") + "width: calc((".len
    piece[at_end..<piece.find(") - (", at_end)]

  func pointHead(figure, link: string): string =
    ## Read point of arrowhead of link in figure, as end of its piece and its height.
    ##   Head is headed piece along link with fewest links.
    ##     Line out of base that runs straight into one card carries links that leave it on way.
    var (piece, fewest) = ("", int.high)
    for element in figure.split("<i class=\"segment h arrow-right\" data-link=\"")[1..^1]:
      let tag = "\" data-link=\"" & element[0..<element.find("></i>")]
      if link in linksPiece(tag) and linksPiece(tag).len < fewest:
        (piece, fewest) = (tag[tag.find("style=\"") + "style=\"".len..^2], linksPiece(tag).len)
    reach(piece) & "; " & piece[piece.find("top: ")..^2]


  test "proposal page states what it depends on and what rejection blocks, through which one":
    let
      body = bodyProposal(
        proposals[1],
        proposals,
        nil,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        urls,
        "bd6b23c590d7",
        "",
      )
      root = htmlDependencies(proposals, proposals[0], urls)
      leaf = htmlDependencies(proposals, proposals[2], urls)
    check "<dt>Depends on</dt><dd><span><a href=\"https://example.org/p1\">P01</a> Title 1" &
        "</span></dd>" in body  # base cited, linked and titled
    check "<dt>Blocks if rejected</dt><dd><span>P03 Title 3</span></dd>" in body
      # unpublished one cited, unlinked
    check "<dt>Depends on</dt><dd><span class=\"none\">none</span></dd>" in root  # needs none
    check "P03 Title 3 (through P02)" in root  # downstream named with path
    check "P01</a> Title 1 (through P02)" in leaf  # upstream named with path
    check "Blocks if rejected</dt><dd><span class=\"none\">none</span>" in leaf  # leaf blocks none
    check "<div class=\"layers static\">" in body and "Proposals one link from P02" in body
      # neighbourhood drawn under what proposal depends on


  test "layers place each proposal one past its deepest base, and keep links no path implies":
    let layers = initLayers(proposals & listed(6, bases = @[1, 3]))
    check layers.proposals.mapIt(it.number) == @[1, 2, 3, 5, 6]  # implemented P04 left out
    check layers.layers == @[0, 1, 2, 0, 3]  # each one layer past its deepest base
    check layers.rows == @[0, 0, 0, 1, 0]  # number order within layer
    check layers.links == @[(0, 1), (1, 2), (2, 4)]  # P01 to P06 implied through P02 and P03
    check layers.is_under[0][4] and not layers.is_under[3][4]  # `is_under` closes over paths alone


  test "overview draws each card in both layouts, and lineage of selection, its own links solid":
    let overview = htmlLayers(proposals, urls)
    check overview.count("class=\"node\"") == 8  # four undecided, once in each layout
    check overview.count("</label><label class=\"node unpick\" for=\"pick-none\" data-pick=\"") ==
        8  # twin follows each card, so it stands over it
    check overview.count("data-pick=\"p1\" title=\"Clear selection\" style=\"--column: 0; " &
        "--row: 0\"></label>") == 1  # twin takes place of its card, in columns
    check "#pick-p1:checked~section .layers .unpick[data-pick=\"p1\"]{display:block;" &
        "opacity:1}" in overview  # twin shows over selected card alone, clear of fade
    check "<style>" & STYLE_UNPICK in overview  # twin hidden at rest, clear, link of card over it
    check overview.count("<label class=\"node\" for=\"pick-p1\" title=\"P01: Title 1\"") == 2
      # card selects proposal for reading, in each layout
    check "data-near=\"p1 p2 p3\"" in overview and "data-near=\"p5\"" in overview
      # lineage keeps P01 lit, P05 alone keeps itself
    check "--column: 2; --row: 0\">" in overview  # P03 in third column
    check "<b>Layer 0</b> · needs nothing</div>" in overview  # layers count from zero, as #1481D3
    check "<b>Layer 2</b> · after layer 1</div>" in overview  # head names layer before it
    check "top: calc(0px + 0 * var(--step-y))\">" in overview  # first band starts at top
    check "top: calc(36px + 1 * var(--step-y))\">" in overview
      # P02 under head and one card, which shell sizes by width
    check "<i class=\"segment h arrow-right\" data-link=\"p1 p2\" data-solid=\"p1 p2\" " in
        overview  # entry carries arrowhead; link named, and drawn solid by its ends
    check overview.count("<i class=\"segment") == overview.count(" data-link=\"")
      # each piece names its link, so `drive` tells two links of one line apart
    check "data-link=\"p1 p2\" data-solid=\"p1 p2\" data-dashed=\"p3\" style=" in overview and
        "data-link=\"p2 p3\" data-solid=\"p2 p3\" data-dashed=\"p1\" style=" in overview
      # lineage of P03 holds link of P01, and lineage of P01 link of P03, dashed as #1481D1 rules
    check "data-dashed=\"p5" notin overview  # P05 alone holds no lineage
    check "#pick-p1:checked~section .layers [data-solid~=\"p1\"]{display:block}" in overview
    check "#pick-p1:checked~section .layers [data-dashed~=\"p1\"]{display:block;" &
        "border-style:dashed}" in overview
    check overview.count("[data-solid~=\"p1\"]") == 1  # one rule draws own links of P01
    check htmlLayers([listed(1, "implemented")], urls) == ""  # nothing undecided, nothing drawn


  test "links into one card from one layer join at first exit they share, under one head":
    let
      overview = htmlLayers(proposals_skipping, urls)
      at_bands = overview.find("<div class=\"layers-bands\"")
      (columns, bands) = (overview[0..<at_bands], overview[at_bands..^1])
    for figure in [columns, bands]:
      check pointHead(figure, "p3 p6") == pointHead(figure, "p4 p6")
        # P03 and P04 stand in layer 1, so they enter P06 at one point, in each layout (#1481D4).
    check "top: calc(var(--head-h) + 0 * var(--step-y) + var(--card-h) / 2 - 9px + " &
        "var(--line-w) / 2)" in style(columns, "segment v", "p4 p6", selection = "p6")
      # in columns, P04 rises to line P03 leaves on, where P06 shows both, and stops half line under
    check style(bands, "segment h", "p4 p6", selection = "p6") == "left: calc(20px + " &
        "var(--line-w) / 2); width: calc((40px) - (20px + var(--line-w) / 2)); top: calc(84px + " &
        "4 * var(--step-y) + var(--card-h) - 16px)"
      # in bands, P04 joins lane of P03 at its own exit (#1481D6), half line short, as lane runs on
    check linksPiece(shownBy(bands, "p6").filterIt(it.startsWith(" v\"") and
        "p4 p6" in linksPiece(it))[0]) == @["p3 p6", "p4 p6"]
      # so one line runs down to P06, drawn once for both
    for selection in ["p3", "p4", "p6"]:
      check shownBy(columns, selection).allIt(not (it.startsWith(" v\"") and
          "p3 p6" in linksPiece(it)))  # P03 and P06 share row, so link runs straight (#1481D5).


  test "link that skips layer keeps own line, and enters under own arrowhead, as #1481D7 rules":
    let
      overview = htmlLayers(proposals_skipping, urls)
      at_bands = overview.find("<div class=\"layers-bands\"")
      (columns, bands) = (overview[0..<at_bands], overview[at_bands..^1])
    for figure in [columns, bands]:
      check pointHead(figure, "p5 p6") != pointHead(figure, "p3 p6")
        # P05 stands in layer 0, so it joins no line of layer 1, in each layout.
    check pointHead(columns, "p5 p6") ==
        "2 * var(--step-x); top: calc(var(--head-h) + 0 * var(--step-y) + var(--card-h) / 2 - 21px"
      # in columns, 12 px over entry of layer 1, so its rise from gap under row takes no short jog
    check left(style(columns, "segment h arrow-right", "p5 p6")) !=
        left(style(columns, "segment h arrow-right", "p3 p6"))
      # in columns, up line of its own in gap before P06, apart from line of layer 1
    check pointHead(bands, "p5 p6") == "40px; top: calc(144px + 5 * var(--step-y) + 16px"
      # in bands, 12 px under entry of layer 1, at 132 px
    check style(bands, "segment v", "p5 p6").startsWith("left: calc(12px);")
      # in bands, down lane of P05, apart from lane of layer 1
    check overview.count("<i class=\"segment v\" data-link=\"p5 p6\"") == 2 + 1
      # P05 skips: down bus of P05, up line of its own into P06, and down one lane in bands


  test "links into one card enter by side they come from, so none crosses other (#1481D9 rejected)":
    let
      overview = htmlLayers(
        @[listed(1), listed(2), listed(3, bases = @[1]), listed(4, bases = @[3]),
          listed(5, bases = @[3, 2]), listed(6, bases = @[3])],
        urls,
      )
      columns = overview[0..<overview.find("<div class=\"layers-bands\"")]
    check pointHead(columns, "p3 p5").endsWith("var(--card-h) / 2 - 5px")
      # P03 comes down from row above, so it enters 12 px over P02
    check pointHead(columns, "p2 p5").endsWith("var(--card-h) / 2 + 7px")
      # P02 skips layer and rises from gap under row, so it enters under P03, 31 px over that gap
    for hop in columns.split("<i class=\"hop\" data-hop=\"")[1..^1]:
      check "p5" notin hop[0..<hop.find('"')].split(' ')  # no selection of P05 shows crossing


  test "links out of one base leave on one line where selection shows no other link of trunk":
    # Case: on Proposals page (#1481) at 390 px, line of P04 to P08 split from other lines of P04.
    let
      overview = htmlLayers(
        @[listed(1), listed(2), listed(3, bases = @[1]), listed(4, bases = @[2]),
          listed(5, bases = @[3, 4]), listed(6, bases = @[4]), listed(7, bases = @[4])],
        urls,
      )
      at_bands = overview.find("<div class=\"layers-bands\"")
      (columns, bands) = (overview[0..<at_bands], overview[at_bands..^1])
    for figure in [columns, bands]:
      let leaving = shownBy(figure, "p4").filterIt(it.startsWith(" v\"") and
          linksPiece(it).anyIt(it.startsWith("p4 ")))
      check leaving.len == 1  # P04 draws one line down, its links to P05, P06 and P07 on it
      check "p4 p5" in linksPiece(leaving[0])
        # P03 is not in lineage of P04, so P04 to P05 rides bus of P04, not trunk of P05
    check shownBy(bands, "p5").filterIt(it.startsWith(" v\"") and
        "p4 p5" in linksPiece(it)).mapIt(linksPiece(it)) == @[@["p3 p5", "p4 p5"]]
      # P05 draws both links of layer 1, so they join on its trunk, as #1481D6 rules.
    check overview.count("<i class=\"hop\"") == 0 and
        "for=\"pick-p2\" title=\"P02: Title 2\" data-near=\"p2 p4 p5 p6 p7\" data-needed-by=\"p4 " &
        "p5 p6 p7\" data-blocked-by=\"\" style=\"top: calc(36px + 0 * var(--step-y))\"" in bands
      # bands stand P02 over P01, so runs of P01 and P02 no longer interleave (#1481D10)


  test "trunk of card and bus of base never stand on one line that one selection shows":
    let overview = htmlLayers(
      @[listed(1), listed(2), listed(3, bases = @[1]), listed(4, bases = @[1, 2]),
        listed(5, bases = @[1, 2])],
      urls,
    )
    for selection in ["p1", "p2", "p3", "p4", "p5"]:
      let lefts = shownBy(overview[0..<overview.find("<div class=\"layers-bands\"")], selection)
          .filterIt(it.startsWith(" v\"")).mapIt(left(it[it.find("style=\"") + 7..^2]))
      check lefts == lefts.deduplicate  # no line of columns runs along another
    check style(overview, "segment v", "p1 p4", selection = "p4").startsWith(
      "left: calc(0 * var(--step-x) + var(--card-w) + var(--gap-x) / 2 + -1px);"
    )  # trunk of P04 stands right of buses of P01 and P02, so line out of P02 passes it by
    check style(overview, "segment v", "p1 p5", selection = "p5").startsWith(
      "left: calc(0 * var(--step-x) + var(--card-w) + var(--gap-x) / 2 + 5px);"
    )  # trunk of P05 stands rightmost, so lines out of P01 and P02 pass it by


  test "links alone of their base share trunk of their card, whatever its other bases serve":
    # Case: P21 builds on six proposals, four of which serve it alone. Each took line of its own
    #   beside trunk, so its gap tried 5040 orders in each layout tried, and pages took minutes.
    #   Second graph is mixed as that one is, since P01 serves P06 too.
    # Columns alone show it, since bands give each selection nearest lane, by bus or by trunk.
    for (bases, card, others, count_lines) in [
      (toSeq(1..6), listed(7, bases = toSeq(1..6)), newSeq[Proposal](), 6),
        # Base in row of card runs straight into it, so six of seven selections draw line down.
      (toSeq(2..4), listed(5, bases = toSeq(1..4)), @[listed(1), listed(6, bases = @[1])], 4),
    ]:
      let
        overview = htmlLayers(bases.mapIt(listed(it)) & @[card] & others, urls)
        columns = overview[0..<overview.find("<div class=\"layers-bands\"")]
      var lefts: seq[string]  # Place across figure of each line that runs down it.
      for selection in bases.mapIt("p" & $it) & @[card.name]:
        lefts.add shownBy(columns, selection).filterIt(it.startsWith(" v\"")).mapIt(
            left(it[it.find("style=\"") + 7..^2]))
      check lefts.len == count_lines
      check lefts.deduplicate.len == 1


  test "arrowhead ends its line at its base, so line hides none of its point":
    # Case: on Proposals page (#1481), line ran under its head to card, and hid its point.
    const shell = staticRead("../pages/shell.html")
    let overview = htmlLayers(proposals_skipping, urls)
    for (head, start) in [
      ("segment h arrow-right", ""), ("segment h arrow-left", " + var(--arrow-w)")
    ]:
      let pieces = overview.split("<i class=\"" & head & "\"")[1..^1]
      check pieces.len > 0
      for piece in pieces:
        let line = piece[0..<piece.find("></i>")]
        check line.find(start & "); width: calc((") > 0 and "- var(--arrow-w)); top:" in line
          # line stops `--arrow-w` short of its card, on headed end
    check ".layers .segment.arrow-right::after { right: calc(0px - var(--arrow-w));\n  " &
        "border-left: var(--arrow-w) solid currentColor; }" in shell
      # head stands past end of line, so its point meets card; `drive` reads it so on each page


  test "each stretch of line draws once, however many links run along it":
    # Case: on Proposals page (#1481), dashed lines of P07 ran one over other, out of phase.
    let
      fan = @[listed(1), listed(2, bases = @[1]), listed(3, bases = @[1])]
      overview = htmlLayers(fan, urls)
      at_bands = overview.find("<div class=\"layers-bands\"")
      around = htmlLayersAround(fan, fan[0], urls)
    check shownBy(overview[0..<at_bands], "p1").len == 3
      # line straight to P02, line down from it to P03, and head into P03
    check shownBy(overview[at_bands..^1], "p1").len == 4
      # line out, line down, and head into each of P02 and P03
    check around.count("<i class=\"segment") == 3 + 4  # neighbourhood draws same, in each layout


  test "each joint draws its square once: corner by its vertical, junction by line through it":
    # Case: on Proposals page (#1481), corner into P10 stood open where its lines met.
    const shell = staticRead("../pages/shell.html")
    let
      fan = @[listed(1), listed(2, bases = @[1]), listed(3, bases = @[1])]
      overview = htmlLayers(fan, urls)
      at_bands = overview.find("<div class=\"layers-bands\"")
      (columns, bands) = (overview[0..<at_bands], overview[at_bands..^1])
      exit = "var(--head-h) + 0 * var(--step-y) + var(--card-h) / 2 - 9px"
      entry = "var(--head-h) + 1 * var(--step-y) + var(--card-h) / 2 + 7px"
      gap = "0 * var(--step-x) + var(--card-w) + var(--gap-x) / 2 + -4px"
      half = "var(--line-w) / 2"
    check style(columns, "segment v", "p1 p3", "p3").startsWith("left: calc(" & gap &
        "); top: calc(" & exit & " - " & half & "); height: calc((" & entry & " + " & half &
        ") - (" & exit & " - " & half & "))")
      # link of P01 to P03 alone turns twice, so its vertical takes square of each corner
    check style(columns, "segment h", "p1 p3", "p3").startsWith("left: calc(0 * var(--step-x) + " &
        "var(--card-w)); width: calc((" & gap & " - " & half & ") - (")
      # and its line out stops half line short of first corner
    check style(columns, "segment h arrow-right", "p1 p3", "p3").startsWith("left: calc(" & gap &
        " + " & half & "); ")  # and line in starts half line past second
    check style(columns, "segment v", "p1 p3", "p1").startsWith("left: calc(" & gap &
        "); top: calc(" & exit & " + " & half & "); ")
      # line from P01 to P02 runs on through junction, so it takes square, and vertical starts under
    check style(bands, "segment h arrow-right", "p1 p2", "p1").startsWith("left: calc(20px + " &
        half & "); ")
      # lane runs on past P02 to P03, so it takes square, and line into P02 starts past it
    check style(bands, "segment v", "p1 p3", "p1").startsWith("left: calc(20px); top: " &
        "calc(36px + 0 * var(--step-y) + var(--card-h) - 16px - " & half & "); height: " &
        "calc((84px + 2 * var(--step-y) + 16px + " & half & ") - (")
      # lane turns at both ends, so it takes square of each corner
    check ".layers .segment.v { z-index: 2; width: 0; margin-left: calc(var(--line-w) / -2);\n  " &
        "border-left-width: var(--line-w); }" in shell
      # shell draws each line `--line-w` wide, centred on its axis; `drive` reads each joint so


  test "crossing takes gap where no link shown turns, for each selection that shows both":
    let
      overview = htmlLayers(
        @[listed(1), listed(2), listed(3, bases = @[2]), listed(4, bases = @[1, 3]),
          listed(5, bases = @[1, 2, 3]), listed(6, bases = @[3, 4, 5])],
        urls,
      )
      bands = overview[overview.find("<div class=\"layers-bands\"")..^1]
    check overview.count("<i class=\"hop\"") == 2  # one crossing in each layout, in any order
    check "<i class=\"hop\" data-hop=\"p6\" style=\"left: calc(100% - 20px); top: calc(144px + " &
        "3 * var(--step-y) + 16px)\"></i>" in bands
      # Buses of P01 and P03 at right both serve P04 and P05, which lineage of P06 alone draws.
      # So line into P04 from outer bus crosses inner one, by #1481D5.
    check "#pick-p6:checked~section .layers [data-hop~=\"p6\"]{display:block}" in overview
      # gap shows with selection that draws both links


  test "each layer orders its cards to cross fewest lines, and keeps number order on tie":
    # Case: on Proposals page (#1481), number order crossed line of P12 into P10 over line of P14
    #   into P04, at 1280 px. Architect chose in #1481D10 that layers order cards to cross fewest.
    func place(overview, name: string): string =
      ## Read column and row of card of proposal, in columns.
      let
        at = overview.find("<label class=\"node\" for=\"pick-" & name & "\"")
        start = overview.find("style=\"", at) + "style=\"".len
      overview[start..<overview.find('"', start)]

    let
      crossing = htmlLayers(
        @[listed(1), listed(2), listed(3, bases = @[2]), listed(4, bases = @[1]),
          listed(5, bases = @[3, 4])],
        urls,
      )
      plain = htmlLayers(proposals, urls)
      swapping = htmlLayers(
        @[listed(1), listed(2), listed(3, bases = @[1]), listed(4, bases = @[1, 2]), listed(5),
          listed(6, bases = @[1, 4, 5])],
        urls,
      )
    check crossing.count("<i class=\"hop\"") == 0
      # number order crosses line of P02 into P03 over line of P01 into P04, in columns
    check place(crossing, "p2") == "--column: 0; --row: 0" and
        place(crossing, "p1") == "--column: 0; --row: 1"
      # first layer tried first leaves number order, since it uncrosses both lines
    check place(crossing, "p3") == "--column: 1; --row: 0"  # second layer then keeps number order
    check "for=\"pick-p1\" title=\"P01: Title 1\" data-near=\"p1 p4 p5\" " &
        "data-needed-by=\"p4 p5\" data-blocked-by=\"\" style=\"top: calc(36px + 0 * " &
        "var(--step-y))\"" in crossing
      # number order crosses nothing in bands, so bands keep it, apart from columns
    check place(plain, "p5") == "--column: 0; --row: 1"  # nothing crosses, so number order stays
    check swapping[0..<swapping.find("<div class=\"layers-bands\"")].count("<i class=\"hop\"") == 0
    check place(swapping, "p5") == "--column: 0; --row: 0" and
        place(swapping, "p2") == "--column: 0; --row: 1"
      # of orders that cross nothing, swap of P01 and P05 moves fewest cards, so P02 keeps row


  test "turns over two layers clear crossing that turns over one leave, and twins keep order":
    # Case: undecided proposals of this project on 2026-12-18, without decided P02 and P06.
    #   Turns over one layer leave one crossing in columns, and turns over two clear it.
    func styleCard(overview, name: string, start: int): string =
      ## Read style of card of proposal, in layout that opens at `start`.
      let at = overview.find("style=\"", overview.find("for=\"pick-" & name & "\"", start))
      overview[at + "style=\"".len..<overview.find('"', at + "style=\"".len)]

    let
      overview = htmlLayers(
        @[listed(1, bases = @[12]), listed(3, bases = @[1, 4, 8, 12]), listed(4, bases = @[14]),
          listed(5), listed(7, bases = @[4]), listed(8, bases = @[1, 4]), listed(9, bases = @[4]),
          listed(10, bases = @[4, 12]), listed(11, bases = @[4]), listed(12),
          listed(13, bases = @[4]), listed(14), listed(15, bases = @[7]), listed(16, bases = @[7])],
        urls,
      )
      bands = overview.find("<div class=\"layers-bands\"")
    check overview[0..<bands].count("<i class=\"hop\"") == 0
      # turns over one layer leave hop in columns, so turns over two clear it
    check overview[bands..^1].count("<i class=\"hop\"") == 0
    check ["p9", "p11", "p13"].mapIt(styleCard(overview, it, 0)) ==
        @["--column: 2; --row: 2", "--column: 2; --row: 4", "--column: 2; --row: 5"]
      # twins P09, P11 and P13 share bases and dependents, so keep number order as layer turns
    check ["p9", "p11", "p13"].mapIt(styleCard(overview, it, bands)) ==
        @["top: calc(132px + 7 * var(--step-y))", "top: calc(132px + 9 * var(--step-y))",
          "top: calc(132px + 10 * var(--step-y))"]  # same in bands, apart from columns


  test "no other order of one gap, or lanes of one side, costs less over whole layout":
    # Each try of search costs only pieces that it moves, so law costs whole layout instead.
    #   Sample is sparse, so gaps hold few lines, and sides few enough for lane each.
    #   Side of more lines than lanes is left out, since search may then share outer lane.
    privateAccess(LaidBands)
    privateAccess(LaidColumns)
    privateAccess(layers.Route)
    const
      seed = 1978  # Any seed serves.
      count_graphs = 350
      floor_tried_columns = 5000  # Floor of other orders that law must read.
      floor_tried_bands = 400  # Floor of other lanes that law must read.
    var
      state = initRand(seed)
      (count_columns, count_bands) = (0, 0)

    func cost(
      pieces: seq[Piece]; links: seq[(int, int)]; layers: seq[int]; showing: seq[seq[int]]
    ): (int, int) =
      ## Count overlaps of whole layout, then crossings selections show, as search does of part.
      (overlaps(pieces, links, layers, showing), crossingsShown(pieces, showing))

    for graph in 1..count_graphs:
      var undecided: seq[Proposal]
      for number in 1..9:
        undecided.add listed(number, bases = toSeq(1..<number).filterIt(state.rand(6) == 0))
      let layers = initLayers(undecided)

      # Order lines of each gap, and entries of cards after it, every way that search may.
      #   Each other gap keeps what search gave. Tie goes to fewest cards that leave default order.
      let
        columns = laidColumns(layers)
        links = columns.routes.mapIt(layers.links[it.link])
        is_trunk = columns.routes.mapIt(it.is_trunk)
        ranks = columns.routes.mapIt(ranksEntry(layers.layers, layers.links)[it.link])
        showing = columns.routes.mapIt(it.showing)
        (orders, stacks) = ordersColumns(columns.places, links, is_trunk, ranks, showing)
        is_straight = straights(columns.places, links)
        least = cost(columns.pieces, links, layers.layers, showing)
      for gap, lines in orders:
        var
          order = toSeq(0..<lines.len)
          cards: seq[int]
          choices: seq[seq[seq[int]]]  # Card, to orders of its entries it may take, default first.
        for card, layer in layers.layers:
          let stack = stackDefault(links, ranks, card)
          if layer != gap + 1 or stack.len < 2: continue
          cards.add card
          choices.add stacksFitting(stack, is_straight[card])
        let moved = toSeq(0..<cards.len).countIt(stacks[cards[it]] != choices[it][0])
        while true:
          for pick in picks(choices.mapIt(it.len)):
            var (orders_other, stacks_other) = (orders, stacks)
            orders_other[gap] = order.mapIt(lines[it])
            for at, card in cards: stacks_other[card] = choices[at][pick[at]]
            let
              entries = entriesColumns(columns.places, links, ranks, stacks_other)
              pieces = piecesColumns(
                columns.places, links, is_trunk, ranks, entries, orders_other
              )
            check (least, moved) <=
                (cost(pieces, links, layers.layers, showing), pick.countIt(it != 0))
            inc count_columns
          if not order.nextPermutation: break

      # Give each line down one side lane of its own, every way, where side has lanes for that.
      let bands = laidBands(layers)
      for (side, routes, laid) in [
        (Side.Left, bands.routes_left, bands.pieces_left),
        (Side.Right, bands.routes_right, bands.pieces_right),
      ]:
        let
          links = routes.mapIt(layers.links[it.link])
          showing = routes.mapIt(it.showing)
          drawn = links.deduplicate
          ranks = links.mapIt(ranksEntry(layers.layers, drawn)[drawn.find(it)])
          lines = routes.mapIt((it.is_trunk, layers.links[it.link])).mapIt(
            if it[0]: (1, it[1][1], layers.layers[it[1][0]]) else: (0, it[1][0], 0))
          lines_apart = lines.deduplicate
        if lines_apart.len > COUNT_LANES: continue
        var lanes = toSeq(0..<COUNT_LANES)
        while true:
          let pieces = piecesBands(
            bands.tops, links, side, lines.mapIt(lanes[lines_apart.find(it)]), ranks
          )
          check cost(laid, links, layers.layers, showing) <=
              cost(pieces, links, layers.layers, showing)
          inc count_bands
          if not lanes.nextPermutation: break
    check count_columns >= floor_tried_columns and count_bands >= floor_tried_bands


  test "bands draw lineage of selection on sides by hops: own and odd at left, even at right":
    let
      overview = htmlLayers(proposals & listed(6, bases = @[3]), urls)
      bands = overview[overview.find("<div class=\"layers-bands\"")..^1]
    check "data-link=\"p1 p2\" data-solid=\"p1 p2\" data-dashed=\"p6\" style=" in bands
      # three hops from P06, so at left beside own link of P01 and P02, as #1481D1 rules
    check "data-link=\"p1 p2\" data-dashed=\"p3\" style=" in bands  # two hops from P03: at right
    check "data-link=\"p2 p3\" data-dashed=\"p1 p6\" style=" in bands
      # two hops from P01 down and from P06 up, so at right
    check "data-link=\"p2 p3\" data-solid=\"p2 p3\" style=" in bands  # own link alone at left
    check "<i class=\"segment v\" data-link=\"p1 p2\" data-dashed=\"p3\" style=\"left: " &
        "calc(100% - 20px);" in bands  # lane at right stands 20 px off cards, so arrowhead turns in
    check "<i class=\"segment h arrow-left\" data-link=\"p1 p2\" data-dashed=\"p3\" style=" in bands
      # link at right enters its card leftward, with own arrowhead
    check overview.count("data-dashed=\"p3\"") == 3  # link of P01 and P02, at right in bands alone
    check "data-link=\"p1 p2\" data-solid=\"p1 p2\" data-dashed=\"p3 p6\" style=" in overview
      # columns draw it once, dashed for both


  test "neighbourhood draws proposals one link away, and folds farther ones into chip":
    let around = htmlLayersAround(proposals, proposals[0], urls)
    check around.count("<div class=\"node this\" title=\"P01: Title 1\"") == 2
      # proposal itself, once in each layout
    check around.count("<div class=\"node\" title=\"P02: Title 2\"") == 2
      # dependent one link away, unlinked since unpublished
    check around.count("<div class=\"node farther\"") == 2 and "<b>P03</b> P3" in around
      # P03 folds into chip beside P02
    check "<b>Layer 2</b> · farther</div>" in around  # chip alone names its layer so
    check around.count(" data-farther") == 1 + 3
      # one dashed link: one stretch in columns, since P02 and chip share row; three in bands

    check htmlLayersAround(proposals, proposals[3], urls) == ""  # implemented P04 is decided
    check htmlLayersAround(proposals, proposals[4], urls) == ""  # P05 links to no proposal
    let fan = htmlLayersAround(
      proposals & listed(6, bases = @[2]) & listed(7, bases = @[2]), proposals[0], urls
    )
    check fan.count("<span class=\"names codes\">") == 2 and "<b>P07</b></span>" in fan
      # chip of three, past two named, lists codes alone, so it fits card


  test "list page names every proposal, with standing, claims, dependencies and blocks":
    let
      evaluations =
        {"p1": %*{"algebras": {}, "claims": [{"passed": true}, {"passed": false}]}}.toTable
      body = htmlListing(
        proposals,
        evaluations,
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        urls,
        "bd6b23c590d7",
      )
      page = bodyListing(proposals, 2, 3, body, "", "bd6b23c590d7")
    check "5 proposals · 4 undecided · 2 changes · 3 notes · pga <code>bd6b23c</code>" in page
      # counts in header
    for number in 1..5:
      check "Title " & $number & "</td>" in body  # every proposal, frozen one too
    check "<span class=\"chip fail\">1 of 2 hold</span>" in body  # one claim fails
    check "<span class=\"chip pass\">implemented</span>" in body  # frozen one stands so
    check "<td>P02, P03</td></tr>" in body  # P01 blocks both downstream
    check "<td><a href=\"https://example.org/p1\">P01</a>, P02</td>" in body  # P03 needs both
    check "<div class=\"layers overview\">" in body  # layers drawn above table


  test "list page holds every proposal whole behind its radio, none checked at rest":
    let body = htmlListing(
      proposals,
      initTable[string, JsonNode](),
      initTable[string, string](),
      initTable[string, string](),
      initTable[string, JsonNode](),
      Spread(),
      urls,
      "bd6b23c590d7",
    )
    check (1..5).mapIt("<input class=\"pick\" type=\"radio\" name=\"pick\" id=\"pick-p" & $it &
        "\">").join & "<section" in body  # radios open form, so rule of sibling reads each section
    for number in 1..5:
      let id = "pick-p" & $number
      check "<article class=\"reading\" id=\"reading-p" & $number & "\">" in body and
          "#" & id & ":checked~section #reading-p" & $number & "{display:grid}" in body
        # radio shows its reading alone
      check body.count(" for=\"" & id & "\"") == 1 + (if number == 4: 0 else: 2)
        # table row, and card in each layout of layers where undecided
      check "#" & id & ":checked~section [for=\"" & id & "\"]" in body  # labels mark choice
    check "\" checked" notin body and "checked=" notin body  # page opens with none selected
    check "<h2>P02: Title 2</h2>" in body and "<h4>Claims</h4>" in body  # nested one level down
    check "<a href=\"https://example.org/p1\">its own page</a>" in body  # published page linked
    check "<button class=\"clear\" type=\"reset\">" in body  # one control clears all


  test "list page selects one proposal at a time, and second click on card or tick clears it":
    let body = htmlListing(
      proposals,
      initTable[string, JsonNode](),
      initTable[string, string](),
      initTable[string, string](),
      initTable[string, JsonNode](),
      Spread(),
      urls,
      "bd6b23c590d7",
    )
    check body.count("type=\"checkbox\"") == 0  # no proposal selects beside another (#1544D1)
    check body.count("type=\"radio\" name=\"pick\"") == 5 + 1  # one group: each, and none
    check body.count("id=\"pick-none\"") == 1 and "<form class=\"picks\"><input " &
        "class=\"pick-none\" type=\"radio\" name=\"pick\" id=\"pick-none\" hidden>" in body
      # radio that selects none stands once, out of view, inside form its reset clears
    check body.count("<label class=\"close\" for=\"pick-none\">") == 5  # Close selects none
    check body.count("<label class=\"node unpick\" for=\"pick-none\"") == 2 * 4
      # twin of each undecided card, in each layout
    for number in 1..5:
      let (id, name) = ("pick-p" & $number, "p" & $number)
      check ("<label class=\"tick unpick\" for=\"pick-none\" data-pick=\"" & name & "\"") in body
        # twin of tick clears selection
      check ("#" & id & ":checked~section label.tick[for=\"" & id & "\"]{display:none}") in body
      check ("#" & id & ":checked~section label.tick.unpick[data-pick=\"" & name &
          "\"]{display:inline-block}") in body  # selected tick swaps for its twin
    check "label.tick.unpick{display:none;--pick-on:1;" in body  # twin hidden at rest, ticked


  test "list page names proposal tested apart so, with no failing chip for its claims":
    func listing(proposals: seq[Proposal]): string =
      ## Render list page of proposals, none evaluated.
      htmlListing(
        proposals,
        initTable[string, JsonNode](),
        initTable[string, string](),
        initTable[string, string](),
        initTable[string, JsonNode](),
        Spread(),
        initTable[string, string](),
        "bd6b23c590d7",
      )

    let
      body = listing(@[listed(1), listed(98, "deferred")])
      alone = listing(@[listed(1)])
    var port = listed(2)
    port.compiler = Compiler.Nimony
    let beside = listing(@[listed(1), port])
    check "<span class=\"chip \">deferred</span>" in body  # standing
    check "<span class=\"chip \">" & words(Message.TestedApart) & "</span>" in body  # claims chip
    check body.count("no evaluation") == alone.count("no evaluation")
      # deferred one adds no failing chip, where P01 lacks evaluation it needs
    check "<span class=\"chip \">" & words(Message.TestedApart) & "</span>" in beside  # P02 too
    check beside.count("no evaluation") == alone.count("no evaluation")  # and fails no more


  test "Proposals page opens on proposals tab, with marginalia in tab beside it":
    let page = bodyListing(proposals, 0, 0, "<p>L</p>", "<p>M</p>", "bd6b23c590d7")
    check page.count(" checked") == 1 and "id=\"view-proposals\" checked>" in page
      # proposals shown at rest, and nothing else checked
    check "<section class=\"view view-proposals\"><p>L</p></section>" in page  # proposals tab
    check "<section class=\"view view-marginalia\"><p>M</p></section>" in page  # marginalia tab
    for name in ["proposals", "marginalia"]:
      check ".tabs:has(#view-" & name & ":checked)~.view:not(.view-" & name & ")" in page
        # each tab hides other


  test "text wraps at its spaces, and word longer than its line breaks anywhere":
    check linesWrapped("", 10.0, 100.0) == 1  # line stands with no word
    check linesWrapped("ab cd efg", 10.0, 90.0) == 1  # nine letters fill line exactly
    check linesWrapped("ab cd efg", 10.0, 89.0) == 2
    check linesWrapped("abcdefghij", 10.0, 100.0) == 1  # word fills line and no more
    check linesWrapped("abcdefghijabcdefghij", 10.0, 100.0) == 2
    check linesWrapped("abcdefghijk", 10.0, 100.0) == 2
    check linesWrapped("ab abcdefghijk", 10.0, 100.0) == 3  # long word starts line of its own
    check linesWrapped("ωω ωω", 10.0, 50.0) == 1  # letters count, and not their bytes


  test "card grows by line of its name, and by row of its chips":
    privateAccess(Held)
    let
      letters = int((300.0 - INSET_CARD) / WIDTH_LETTER_NAME)  # most letters of one line
      chip_whole = "c".repeat(int((300.0 - INSET_CARD - 4 - INSET_CHIP) / WIDTH_LETTER_CHIP))
    check heightCard(Held(texts: @["a".repeat(letters)], chips: @["c"]), 300.0) == 64
    check heightCard(Held(texts: @["a ".repeat(letters div 2) & "aaa"], chips: @["c"]), 300.0) == 82
    check heightCard(Held(texts: @["a"], chips: @["c", "c"]), 300.0) == 64  # both share row
    check heightCard(Held(texts: @["a"], chips: @[chip_whole, "c"]), 300.0) == 92
    check heightCard(Held(texts: @["a"], chips: @["c " & chip_whole]), 300.0) == 82
      # chip wraps inside itself
    check heightCard(Held(texts: @["a", "b", "c"]), 300.0) == 72  # chip of figure: no chips in it
    check heightCard(Held(texts: @["a"]), 300.0) == 64  # none stands lower


  test "head of layer grows by line of longest one, at narrowest width of its layout":
    let
      width_band = float(WIDTHS_BANDS[^1] - INSET_PAGE - 2 * GUTTER)
      letters = int(width_band / WIDTH_LETTER_HEAD)  # most letters of one line of band
      heads = ["a", "a".repeat(letters)]
    check heightHeadBand(heads, 0) == 36
    check heightHeadBand(["a", "a".repeat(letters - 2) & " aa"], 0) == 54
    check heightHeadBand(["a a", "a".repeat(letters - 2) & " aa a".repeat(letters)], 0) > 72
    check heightHeadBand(heads, 40) == 54  # summary card takes width from figure
    check heightHeadColumn(["Layer 0"], 3, 0) == 40
    check heightHeadColumn(["Layer 0 of ten columns"], 10, 0) > 58
      # ten columns leave 54 px each


  test "card and head take height that their words need, at each width shell gives them":
    const shell_html = staticRead("../pages/shell.html")

    func heights(figure: string): seq[int] =
      ## Read height of head of columns, then of card at each width, columns first.
      for name in ["--head-h", "--card-wide", "--card-middle", "--card-narrow", "--card-band",
          "--card-band-narrow"]:
        let first = figure.find(name & ": ") + name.len + 2
        result.add parseInt(figure[first..<figure.find("px", first)])

    check widthsNarrowest(shell_html) == @WIDTHS_COLUMNS & @WIDTHS_BANDS
    for name in ["--card-wide", "--card-middle", "--card-narrow", "--card-band",
        "--card-band-narrow"]:
      check "var(" & name & ")" in shell_html  # shell reads height that figure gives
    check "--gap-x: 56px" in shell_html and "--gap-x: 32px" in shell_html  # gaps widths leave out
    for (rule, sizes) in {
      "body {": @["padding-inline: 16px"],
      ".chip {": @["font-size: 0.72rem", "margin: 2px 4px 2px 0", "padding: 1px 7px"],
      ".glance {": @["border-left: 3px", "border: 1px", "padding: 16px 18px"],
      ".layers {": @["line-height: 18px"],
      ".layers-bands {": @["--gap-y: 12px"],
      ".layers-bands > .layer-head, .layers-bands > .node {": @["left: 40px", "right: 40px"],
      ".layers .node {": @["border: 1px", "gap: 6px", "padding: 8px 12px"],
      ".layers .node .chips {": @["gap: 4px 6px"],
    }:
      let first = shell_html.find("\n" & rule)
      check first >= 0
      let body = shell_html[first..<shell_html.find('}', first)]
      for size in sizes:
        checkpoint rule & " " & size
        check size in body  # sizes that `layers.nim` adds heights up from
    let urls_none = initTable[string, string]()
    check heights(htmlLayers(proposals, urls_none)) == @[40, 64, 64, 64, 64, 64]
      # one line, one row of chips
    var longer = proposals
    longer[4].name = "name-of-eight-words-that-runs-over-every-card"
    let grown = heights(htmlLayers(longer, urls_none))
    check grown[0] == 40 and grown[1..^1].allIt((it - 64) mod 18 == 0)  # whole lines of name
    check grown[3] > 64 and grown[3] >= grown[1]  # narrower card takes more lines
    let bases = toSeq(1..12).mapIt(listed(it)) & @[listed(13, bases = toSeq(1..12))]
    check heights(htmlLayers(bases, urls_none))[5] > 64  # chip of twelve codes wraps on phone




func countCrossingsByBlock(svg: string): Table[string, int] =
  ## Count crossings of library map in each block whose frame spans them.
  const mark_frame = "<rect class=\"block\""

  # Read span and name of each block.
  var
    frames: seq[(float, float, string)]
    at = svg.find(mark_frame)
  while at >= 0:
    let
      tag = svg[at..svg.find('>', at)]
      top = parseFloat(tag.split("y=\"")[1].split('"')[0])
      height = parseFloat(tag.split("height=\"")[1].split('"')[0])
      name_first = svg.find('>', svg.find("class=\"blockname\"", at)) + 1
    frames.add (top, top + height, svg[name_first..<svg.find('<', name_first)])
    at = svg.find(mark_frame, at + 1)

  # Count each crossing in block that spans it.
  for crossing in crossings(svg):
    for (top, bottom, name) in frames:
      if crossing.point[1] in top..bottom: result.mgetOrPut(name, 0).inc




suiteInProc "Internal: Library map":
  const
    svg_fixture = "<rect class=\"block\" x=\"8\" y=\"0\" width=\"864\" height=\"300\"/>\n" &
      "<text class=\"blockname\" x=\"22\" y=\"19\">Products</text>\n" &
      "<g data-table=\"CAYLEYS_W.base\"><rect class=\"fixed\" x=\"0\" y=\"20\"/>\n" &
      "  <text>w</text></g>\n" &
      "<g data-ids=\"wedge\"><rect class=\"fixed\" x=\"0\" y=\"40\"/><text>∧</text></g>\n" &
      "<g>\n<g data-ids=\"support\"><rect class=\"fixed\" x=\"0\" y=\"60\"/>\n" &
      "  <text>∩</text></g>\n</g>\n" &
      "<g class=\"faded\">\n<g data-ids=\"distance\"><rect class=\"fixed\" x=\"0\" y=\"80\"/>\n" &
      "  <text>d</text><text>(a, b)</text></g>\n</g>\n" &
      "<g data-table=\"CAYLEY_M\">\n<rect class=\"input\" x=\"0\" y=\"100\"/></g>\n"
      ## Hold map of one block: table alone, table, composite, missing, and input.
    cayleys = "const\n  CAYLEYS_W* = block:\n    x\n  CAYLEY_M* = y\n  CAYLEY_P = z\n"
      ## Stand in for library declaring two tables, and one table it keeps private.
    operators = "macro defineOperator(symbols: string) = discard\n\ndefineOperator(\n" &
      "  symbols = \"∧\",\n  cayley = CAYLEYS_W.base,\n)\n"
      ## Stand in for library building wedge alone from table.
    suites = "suite \"Chapter 4\":\n  test \"Equation 4.45\":\n\n    skip()\n    # TODO: x\n\n\n" &
      "  test \"Equation 4.46\":\n    when IS_CONFORMAL: skip()\n    check true\n" &
      "  test \"Equation 4.47\":\n    skip()  # algebra holds no motor\n" &
      "  when IS_RIGID:\n    test \"Equation 4.48\":\n      skip()\n"
      ## Stand in for library suite that skips one test after blank line and one with its reason.
      ##   It skips other under one metric alone, and holds test under `when` that skips it.
    marked = svg_fixture & "<g class=\"route\" data-wrong=\"Equation 4.45\"><path " &
      "class=\"edge\" d=\"M5 0L5 60\"/></g>\n"
      ## Mark route library takes into composite box wrong at pin, by test that library skips.
  let
    catalogue = %*{"measurands": {"wedge": {"symbol": "∧", "alias": "wedge"},
      "support": {"symbol": "∩", "alias": "support"}}, "missing": {}}
      ## Stand in for catalogue holding wedge and support; distance it lacks.
    library = toLibrary(
      {PATH_CAYLEYS: cayleys, PATH_OPERATORS: operators}.toTable,
      [catalogue],
    )
    skipping = toLibrary(
      {PATH_CAYLEYS: cayleys, PATH_OPERATORS: operators, PATH_SUITES: suites}.toTable,
      [catalogue],
    )


  test "library is read from its source: tables it exports, and operations built from them":
    check library.tables == @["CAYLEYS_W", "CAYLEY_M"]  # private table left out
    check library.symbols == @["∧"] and library.served == @["CAYLEYS_W"]  # macro itself skipped
    check library.operations["support"].spelling == "∩"  # catalogue read


  test "box reads table, composite or missing, and map that fades each box so agrees":
    let boxes = boxes(svg_fixture)
    check boxes.mapIt(it.state(library)) == @[StateBox.Tabled, StateBox.Tabled,
        StateBox.Composed, StateBox.Missing, StateBox.Tabled]
    check boxes.mapIt(it.is_faded) == @[false, false, false, true, false]  # missing alone faded
    check boxes[3].title == "d, (a, b)" and boxes[3].section == "Products"  # lines parted
    check boxes[4].is_input  # input holds no state of its own
    check checkMap(boxes, library, "m.svg").len == 0  # drawn as library holds it


  test "check names box drawn against its state, and table or operation no box stands for":
    let
      drawn = svg_fixture.replace("<g>\n<g data-ids=\"support\"",
        "<g class=\"faded\">\n<g data-ids=\"support\"")
      grown = toLibrary(
        {PATH_CAYLEYS: cayleys & "  CAYLEYS_X* = q\n", PATH_OPERATORS: operators &
          "defineOperator(\n  symbols = r\"∨\",\n  cayley = CAYLEYS_W.anti,\n)\n"}.toTable,
        [catalogue],
      )
      findings = checkMap(boxes(drawn), grown, "m.svg").mapIt(it.message)
    check findings.len == 3
    check "Box `∩` is drawn faded, where library at pin holds it as composite" in findings[0]
    check findings[1].endsWith("got `∨`.")  # raw literal read, and no box stands for it
    check findings[2].endsWith("got `CAYLEYS_X`.")  # table no box or operator names


  test "route marked wrong reads wrong while library skips its test, and check names stale mark":
    check skipping.skipped == @["Equation 4.45", "Equation 4.47"]  # skip under metric is no skip
    check routes(marked).mapIt(it.wrong) == @["Equation 4.45"]
    check boxes(marked)[2].state(skipping) == StateBox.Composed  # box keeps state library holds
    check checkWrong(marked, skipping, "m.svg").len == 0
    let findings = checkWrong(marked, library, "m.svg").mapIt(it.message)
    check findings.len == 1
    check findings[0].startsWith("Route is marked wrong at pin by test that library holds")
    check findings[0].endsWith("got `Equation 4.45`.")
    let stray = checkWrong(marked.replace("<g data-ids=\"support\"",
        "<g data-ids=\"support\" data-wrong=\"Equation 4.47\""), skipping, "m.svg")
    checkpoint stray.mapIt(it.message).join("\n")
    check stray.len == 1  # mark on box draws and counts nothing
    check stray[0].message.startsWith("Mark wrong at pin stands on no route, so nothing reads it")
    check stray[0].message.endsWith("got `Equation 4.47`.")
    check stray[0].line == 7
    let sample = "<g class=\"legend\"><g class=\"route\" data-wrong=\"\"><path class=\"edge\" " &
      "d=\"M0 0L9 0\"/></g></g>\n"
    check checkWrong(sample & marked, skipping, "m.svg").len == 0  # legend sample is no mark


  test "route wrong at pin is one library takes, and its box takes one route library intends":
    const map = "<g data-ids=\"norm_radius\"><rect class=\"anti\" x=\"0\" y=\"100\" " &
      "width=\"50\" height=\"20\"/><text>‖𝐮‖⊘</text></g>\n" &
      "<g class=\"route\" data-wrong=\"Equation 4.45\"><path class=\"edge\" " &
      "d=\"M10 0L10 100\"/></g>\n" &
      "<g class=\"route intended\"><path class=\"edge\" d=\"M40 0L40 100\"/></g>\n"
      ## Hold box library takes wrong route into, and route library intends beside it.
    check checkRoutes(map, "", "m.svg").len == 0
    let lacking = checkRoutes(map.replace("route intended", "route faded"), "", "m.svg")
    checkpoint lacking.mapIt(it.message).join("\n")
    check lacking.len == 1
    check lacking[0].message.startsWith("Box whose route is wrong at pin takes 0 routes library " &
        "intends")
    let doubled = checkRoutes(map & "<g class=\"route intended\"><path class=\"edge\" " &
        "d=\"M30 0L30 100\"/></g>\n", "", "m.svg")
    checkpoint doubled.mapIt(it.message).join("\n")
    check doubled.len == 1
    check doubled[0].message.startsWith("Box whose route is wrong at pin takes 2 routes library " &
        "intends")
    let misplaced = checkRoutes(map.replace("<g class=\"route\" data-wrong",
        "<g class=\"route intended\" data-wrong"), "", "m.svg")
    checkpoint misplaced.mapIt(it.message).join("\n")
    check misplaced.len == 2
    check misplaced[0].message.startsWith("Route marked wrong at pin is no route library takes")
    check misplaced[1].message.startsWith("Box library holds takes route library intends")


  test "page draws route wrong at pin as library takes it, and counts it":
    let body = bodyCompletion(marked, skipping, "bd6b23c590d7", "")
    check "<dt>0</dt><dd>routes wrong at pin</dd>" in bodyCompletion(marked, library,
        "bd6b23c590d7", "")  # stale mark counts no route
    check "<g class=\"route\" data-wrong=\"Equation 4.45\">" in body  # route kept as drawn
    check "<g data-ids=\"support\" data-state=\"composite\">" in body  # box keeps its state
    check "<dt>1</dt><dd>route wrong at pin</dd>" in body
    check "boxes wrong at pin" notin body


  test "head of each line says which routes take it, and route shares line by its id":
    const map = "<g data-ids=\"wedge\"><rect class=\"fixed\" x=\"0\" y=\"100\" width=\"80\" " &
      "height=\"20\"/><text>∧</text></g>\n" &
      "<rect class=\"cell fixed\" x=\"0\" y=\"-25\" width=\"20\" height=\"22\"/><text>★</text>" &
      "<rect class=\"cell anti\" x=\"25\" y=\"-25\" width=\"20\" height=\"22\"/><text>☆</text>" &
      "<rect class=\"cell fixed\" x=\"50\" y=\"-25\" width=\"20\" height=\"22\"/><text>∘</text>\n" &
      "<g class=\"route\"><path class=\"edge\" id=\"map-line-wedge\" d=\"M10 0L10 100\" " &
      "marker-end=\"url(#map-arrow-half)\"/>\n<path class=\"edge\" d=\"M35 0L35 100\" " &
      "marker-end=\"url(#map-arrow)\"/></g>\n" &
      "<g class=\"route tested\" data-test=\"t\" data-shares=\"map-line-wedge\"><path " &
      "class=\"edge\" d=\"M60 0L60 100\" marker-end=\"url(#map-arrow-open)\"/></g>\n"
      ## Hold box that route library takes and tested route reach, sharing line from one cell.
    let routes = routes(map)
    check routes[1].starts == @[(60.0, 0.0), (10.0, 0.0)]  # own line, then line it shares
    check routes[1].ends == @[(60.0, 100.0), (10.0, 100.0)]
    check routes[1].shares == @["map-line-wedge"] and routes[0].shares.len == 0
    check checkHeads(map, "m.svg").len == 0  # filled, half and hollow as routes give
    let filled = checkHeads(map.replace("url(#map-arrow-half)", "url(#map-arrow)"), "m.svg")
    check filled.len == 1
    check filled[0].message.startsWith("Line takes head that its routes do not give")
    check filled[0].message.endsWith("draw `url(#map-arrow-half)`; got `url(#map-arrow)`.")
    let solid = checkHeads(map.replace("url(#map-arrow-open)", "url(#map-arrow)"), "m.svg")
    check solid.len == 1  # line of other route alone is hollow
    check solid[0].message.endsWith("draw `url(#map-arrow-open)`; got `url(#map-arrow)`.")
    let main = map.replace("route tested\" data-test=\"t\"", "route intended")
      ## Hold route library intends in place of tested route, as main path not yet built.
    check checkHeads(main, "m.svg").mapIt(it.message.split("; ")[1]) == @["draw `url(#map-arrow)`"]
    check checkHeads(main.replace("url(#map-arrow-open)", "url(#map-arrow)"), "m.svg").len == 0
    let unshared = checkHeads(map.replace(" data-shares=\"map-line-wedge\"", ""), "m.svg")
    check unshared.len == 1  # half head on line one route alone takes
    check unshared[0].message.endsWith("draw `url(#map-arrow)`; got `url(#map-arrow-half)`.")
    let lost = checkHeads(map.replace("data-shares=\"map-line-wedge\"",
        "data-shares=\"map-line-other\""), "m.svg")
    checkpoint lost.mapIt(it.message).join("\n")
    check lost.len == 2  # id names no line, and half head is no longer shared
    check lost[0].message.startsWith("Route shares line that map lacks")
    check lost[0].message.endsWith("got `map-line-other`.")
    let twice = checkHeads(map.replace("url(#map-arrow-half)", "url(#map-arrow)").replace(
        " data-shares=\"map-line-wedge\"><path ", "><path class=\"edge\" d=\"M12 0L12 100\" " &
        "marker-end=\"url(#map-arrow-open)\"/><path "), "m.svg")
    checkpoint twice.mapIt(it.message).join("\n")
    check twice.len == 1  # tested route draws line route library takes draws already
    check twice[0].message.startsWith("Two routes draw line from one cell into one box")
    check twice[0].message.endsWith("got `★` into `∧`.")
    let wrong = checkHeads(map.replace("<g class=\"route\">",
        "<g class=\"route\" data-wrong=\"Equation 4.45\">"), "m.svg")
    check wrong.mapIt(it.message.split("; ")[1]) == @["draw `url(#map-arrow-half-fail)`",
        "draw `url(#map-arrow-fail)`"]  # red head on each line of route wrong at pin
    let borrowed = checkHeads(map.replace(" id=\"map-line-wedge\"", "").replace(
        "<g class=\"route\">", "<g class=\"route\" data-shares=\"map-line-tested\">").replace(
        "d=\"M60 0L60 100\"", "id=\"map-line-tested\" d=\"M60 0L60 100\""), "m.svg")
    checkpoint borrowed.mapIt(it.message).join("\n")
    check borrowed.anyIt(it.message.startsWith("Route library takes shares line that other " &
        "route draws"))
    let itself = checkHeads(map.replace(" data-shares=\"map-line-wedge\"><path ", "><path ")
        .replace("<g class=\"route\">", "<g class=\"route\" data-shares=\"map-line-wedge\">"),
        "m.svg")
    checkpoint itself.mapIt(it.message).join("\n")
    check itself.len == 2  # route shares its own line, so half head stands where one route takes
    check itself[0].message == "Route shares its own line; drop id; got `map-line-wedge`."
    check itself[1].message.endsWith("draw `url(#map-arrow)`; got `url(#map-arrow-half)`.")
    let elsewhere = checkHeads(map.replace("d=\"M60 0L60 100\"", "d=\"M210 0L210 100\"") &
        "<g data-ids=\"dot\"><rect class=\"fixed\" x=\"200\" y=\"100\" width=\"80\" " &
        "height=\"20\"/><text>∙</text></g>\n", "m.svg")
    checkpoint elsewhere.mapIt(it.message).join("\n")
    check elsewhere.len == 1  # tested route into ∙ shares line into ∧
    check elsewhere[0].message == "Route shares line that ends on other box; share line into " &
        "its own box alone, or drop id; got `map-line-wedge`."
    let marked = checkHeads(map.replace("data-test=\"t\"", "data-test=\"t\" data-wrong=\"Eq\""),
        "m.svg")
    check marked.len == 0  # mark off route library takes is for `checkRoutes`, and head stays
    let early = checkHeads(map.replace("<rect class=\"fixed\" x=\"0\"",
        "<rect class=\"fixed\" id=\"map-line-wedge\" x=\"0\""), "m.svg")
    check early.len == 0  # id on box before line, and share still finds line
    let boxed = checkHeads(map.replace(" id=\"map-line-wedge\"", "").replace(
        "<rect class=\"fixed\" x=\"0\"", "<rect class=\"fixed\" id=\"map-line-wedge\" x=\"0\""),
        "m.svg")
    check boxed.len == 2 and boxed[0].message.startsWith("Route shares line that map lacks")
    let repeated = checkHeads(map.replace("data-shares=\"map-line-wedge\"",
        "data-shares=\"map-line-wedge map-line-wedge\""), "m.svg")
    check repeated.mapIt(it.message) == @["Route shares one line twice; drop second id; got " &
        "`map-line-wedge`."]


  test "route of each kind is read and counted, and map that meets goal passes check":
    const
      map = "<g class=\"legend\"><path class=\"edge\" d=\"M0 0L9 0\"/><g class=\"faded\">" &
        "<rect class=\"fixed\" x=\"0\" y=\"0\" width=\"9\" height=\"9\"/></g></g>\n" &
        "<rect class=\"cell fixed\" x=\"100\" y=\"-25\" width=\"50\" height=\"22\"/>" &
        "<text>★</text><g class=\"faded\"><rect class=\"cell anti\" x=\"200\" y=\"-25\" " &
        "width=\"50\" height=\"22\"/><text>☆</text></g>\n" &
        "<g data-ids=\"wedge\"><rect class=\"fixed\" x=\"0\" y=\"100\" width=\"50\" " &
        "height=\"20\"/><text>∧</text></g>\n<g data-ids=\"dot\"><rect class=\"fixed\" " &
        "x=\"100\" y=\"100\" width=\"50\" height=\"20\"/><text>∙</text></g>\n" &
        "<g class=\"faded\">\n<g data-ids=\"distance\"><rect class=\"fixed\" x=\"200\" " &
        "y=\"100\" width=\"50\" height=\"20\"/><text>d</text></g>\n</g>\n" &
        "<g class=\"route\"><path class=\"edge\" d=\"M25 0L25 100\"/></g>\n" &
        "<g class=\"route\"><path class=\"edge\" d=\"M110 0L110 100\"/>\n" &
        "<path class=\"edge\" d=\"M140 0L140 50L140 100\"/></g>\n" &
        "<g class=\"route tested\" data-test=\"dot by metric\">\n" &
        "<path class=\"edge\" d=\"M120 0L120 100\"/></g>\n" &
        "<g class=\"route faded\"><path class=\"edge\" d=\"M130 0L130 100\"/></g>\n" &
        "<g class=\"route intended\"><path class=\"edge\" d=\"M225 0L225 100\"/></g>\n"
        ## Hold legend, two cells, two boxes and one box library lacks.
        ##   Hold route of three kinds into dot, and route library intends into box it lacks.
      suite = "suite \"Internal: Routes\":\n  test \"dot by metric\":\n    check true\n"
        ## Hold suite with test of tested route.
    let
      frames = frames(map)
      routes = routes(map)
    check frames.mapIt(it.title) == @["∧", "∙", "d"]  # legend skipped
    check frames.mapIt(it.is_faded) == @[false, false, true]
    check routes.mapIt(it.kind) == @[KindRoute.Taken, KindRoute.Taken, KindRoute.Tested,
        KindRoute.Faded, KindRoute.Intended]
    check routes[1].ends == @[(110.0, 100.0), (140.0, 100.0)]  # last point of each line
    check routes[1].starts == @[(110.0, 0.0), (140.0, 0.0)]  # first point of each line
    check frames(map, kind = KindFrame.Cell).mapIt((it.title, it.is_faded)) == @[("★", false),
        ("☆", true)]
    check routes[2].test == "dot by metric" and routes[2].row == 11
    check countRoutes(map) == [KindRoute.Taken: 2, KindRoute.Tested: 1, KindRoute.Intended: 1,
        KindRoute.Faded: 1]
    check linesStray(map).len == 0  # legend sample is no route
    check checkRoutes(map, suite, "m.svg").len == 0  # one solid route into each box


  test "check names each break of goal: line, box, route, test and cell":
    const
      map = "<g data-ids=\"wedge\"><rect class=\"fixed\" x=\"0\" y=\"100\" width=\"50\" " &
        "height=\"20\"/><text>∧</text></g>\n<g class=\"faded\">\n<g data-ids=\"distance\">" &
        "<rect class=\"fixed\" x=\"200\" y=\"100\" width=\"50\" height=\"20\"/>" &
        "<text>d</text></g>\n</g>\n" &
        "<g class=\"route\"><path class=\"edge\" d=\"M25 0L25 100\"/></g>\n" &
        "<g class=\"route\"><path class=\"edge\" d=\"M30 0L30 100\"/></g>\n" &
        "<g class=\"route\"><path class=\"edge\" d=\"M225 0L225 100\"/></g>\n" &
        "<g class=\"route faded\"><path class=\"edge\" d=\"M400 0L400 50\"/></g>\n" &
        "<g class=\"route faded\"><path class=\"edge\" d=\"M35 0L35 100\"/>\n" &
        "<path class=\"edge\" d=\"M230 0L230 100\"/></g>\n" &
        "<g class=\"route tested\" data-test=\"gone\">\n" &
        "<path class=\"edge\" d=\"M40 0L40 100\"/></g>\n" &
        "<path class=\"edge\" d=\"M45 0L45 100\"/>\n" &
        "<g class=\"faded\"><rect class=\"cell fixed\" x=\"20\" y=\"-25\" width=\"30\" " &
        "height=\"22\"/><text>∧</text></g>\n<rect class=\"cell anti\" x=\"500\" " &
        "y=\"-25\" width=\"20\" height=\"22\"/><text>☆</text>\n"
        ## Map breaking each rule once.
    let findings = checkRoutes(map, "", "m.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 8
    check findings[0].line == 13 and findings[0].message.startsWith("Line stands in no route")
    check findings[1].message.endsWith("ends on no box; got `400.0 50.0`.")
    check findings[2].message.endsWith("got `∧`, `d`.")  # route on two boxes
    check findings[3].message.endsWith("names no test of suite; add test, or draw route " &
        "faded; got `gone`.")
    check findings[4].message.startsWith("Box takes 2 routes library takes")  # second route
    check findings[5].message.startsWith("Box library lacks takes route library takes")
    check findings[6].message.endsWith("routes leaving it are not all faded; got `∧`.")
    check findings[7].message.startsWith("Cell feeds no line")


  test "route library intends goes into box it lacks alone, one to each, and no test reaches it":
    const
      map = "<g data-ids=\"wedge\"><rect class=\"fixed\" x=\"0\" y=\"100\" width=\"50\" " &
        "height=\"20\"/><text>∧</text></g>\n<g class=\"faded\">\n<g data-ids=\"distance\">" &
        "<rect class=\"fixed\" x=\"200\" y=\"100\" width=\"50\" height=\"20\"/>" &
        "<text>d</text></g>\n</g>\n<g class=\"faded\">\n<g data-ids=\"angle\">" &
        "<rect class=\"fixed\" x=\"300\" y=\"100\" width=\"50\" height=\"20\"/>" &
        "<text>φ</text></g>\n</g>\n<g class=\"faded\">\n<g data-ids=\"norm_center\">" &
        "<rect class=\"fixed\" x=\"400\" y=\"100\" width=\"50\" height=\"20\"/>" &
        "<text>⊙</text></g>\n</g>\n" &
        "<g class=\"route\"><path class=\"edge\" d=\"M25 0L25 100\"/></g>\n" &
        "<g class=\"route intended\"><path class=\"edge\" d=\"M30 0L30 100\"/></g>\n" &
        "<g class=\"route intended\"><path class=\"edge\" d=\"M210 0L210 100\"/></g>\n" &
        "<g class=\"route intended\"><path class=\"edge\" d=\"M220 0L220 100\"/></g>\n" &
        "<g class=\"route tested\" data-test=\"t\">\n" &
        "<path class=\"edge\" d=\"M325 0L325 100\"/></g>\n"
        ## Box library holds with route it intends, box it lacks with two, with test, with none.
      suite = "suite \"Internal: Routes\":\n  test \"t\":\n    check true\n"
        ## Hold suite with test of tested route.
    let findings = checkRoutes(map, suite, "m.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 5
    check findings[0].message.startsWith("Route that test builds ends on box library lacks")
    check findings[1].message.endsWith("draw it solid or dashed; got `∧`.")  # opaque box
    check findings[2].message.startsWith("Box library lacks takes 2 routes library intends")
    check findings[3].message.startsWith("Box library lacks takes 0 routes library intends")
    check findings[4].message.endsWith("takes 0 routes library intends, where it takes one; " &
        "got `⊙`.")  # box no line reaches


  test "crossing is read with its hop and room, and map that spaces crossings passes check":
    const map = "<g class=\"legend\"><path class=\"edge\" d=\"M50 0L50 300\"/></g>\n" &
      "<path class=\"edge\" d=\"M0 100L300 100\"/>\n" &
      "<path class=\"hop\" d=\"M100 95L100 105\"/>\n" &
      "<path class=\"edge\" d=\"M100 0L100 200\"/>\n" &
      "<path class=\"hop\" d=\"M200 95L200 105\"/>\n" &
      "<path class=\"edge\" d=\"M200 0L200 50L200 200\"/>\n"
      ## Hold legend sample, and line under two lines that pass over it, each with its hop.
    let crossings = crossings(map)
    check crossings.mapIt(it.point) == @[(100.0, 100.0), (200.0, 100.0)]  # legend skipped
    check crossings.allIt(it.has_hop)
    check crossings.mapIt(it.distance_elbow) == @[100.0, 50.0]  # inner point of line is elbow
    check crossings.mapIt(it.distance_crossing) == @[some(100.0), some(100.0)]
    check crossings("<path class=\"edge\" d=\"M0 100L300 100\"/>\n<path class=\"edge\" " &
        "d=\"M100 0L100 200\"/>\n")[0].distance_crossing.isNone  # crossing alone
    check crossings.mapIt(it.row) == @[4, 6]  # line over
    check checkCrossings(map, "m.svg").len == 0
    check "<dt>2</dt><dd>places where lines cross</dd>" in bodyCompletion(map, library,
        "bd6b23c590d7", "")  # page counts both


  test "check names each fault of lines: hop, elbow, other crossing, stray hop, overlap and axis":
    const map = "<path class=\"edge\" d=\"M0 100L400 100\"/>\n" &
      "<path class=\"hop\" d=\"M30 95L30 105\"/>\n" &
      "<path class=\"edge\" d=\"M30 0L30 200\"/>\n" &
      "<path class=\"edge\" d=\"M200 0L200 200\"/>\n" &
      "<path class=\"hop\" d=\"M200 95L200 105\"/>\n" &
      "<path class=\"hop\" d=\"M300 95L300 105\"/>\n" &
      "<path class=\"edge\" d=\"M300 0L300 200\"/>\n" &
      "<path class=\"hop\" d=\"M340 95L340 105\"/>\n" &
      "<path class=\"edge\" d=\"M340 0L340 200\"/>\n" &
      "<path class=\"hop\" d=\"M500 495L500 505\"/>\n" &
      "<path class=\"edge\" d=\"M600 0L600 100\"/>\n" &
      "<path class=\"edge\" d=\"M600 50L600 150L700 150\"/>\n" &
      "<path class=\"hop\" d=\"M300 695L300 705\"/>\n" &
      "<path class=\"edge\" d=\"M0 700L400 700\"/>\n" &
      "<path class=\"hop\" d=\"M95 700L105 700\"/>\n" &
      "<path class=\"edge\" d=\"M100 600L100 800\"/>\n" &
      "<path class=\"edge\" d=\"M300 600L300 800\"/>\n" &
      "<path class=\"edge\" d=\"M0 900L100 900\"/>\n" &
      "<path class=\"edge\" d=\"M50 900L150 900\"/>\n" &
      "<path class=\"edge\" d=\"M500 600L600 700\"/>\n" &
      "<path class=\"hop\" d=\"M700 700\"/>\n"
      ## Hold line under four lines over: one near its end, one whose hop follows it, two close
      ##   together.
      ##   Then hold hop on no crossing, and two lines along one another.
      ##   Hold second line under two lines over.
      ##     Hop of one runs along line under, and hop of other comes before line under.
      ##   Then hold two horizontal lines along one another, line off axis, and hop of one point.
    let findings = checkCrossings(map, "m.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 11
    check findings[0].line == 3 and findings[0].message.startsWith("Lines cross 30.0 from " &
        "elbow or end, under 40.0")
    check findings[1].line == 4 and findings[1].message.startsWith("Lines cross with no hop")
    check findings[2].line == 7 and findings[2].message.startsWith("Lines cross 40.0 from " &
        "other crossing, under 60.0")
    check findings[3].line == 9  # both crossings of close pair
    check findings[4].line == 16 and findings[4].message.startsWith("Lines cross with no hop")
    check findings[5].line == 17 and findings[5].message.startsWith("Lines cross with no hop")
    check findings[6].line == 10 and findings[6].message.endsWith("got `500.0 500.0`.")
    check findings[7].line == 21 and findings[7].message.startsWith("Hop holds fewer than two")
    check findings[8].line == 12 and findings[8].message.startsWith("Two lines run along")
    check findings[9].line == 19 and findings[9].message.endsWith("got `50.0 900.0`.")
    check findings[10].line == 20 and findings[10].message.startsWith("Line runs off axis")


  test "route is read with its formulas, and check names route with no equation and stray one":
    const map = "<g class=\"legend\"><g class=\"route\"><path class=\"edge\" d=\"M0 0L9 0\"/>" &
      "</g><text class=\"lab\">sample</text></g>\n" &
      "<g class=\"route\"><path class=\"edge\" d=\"M25 0L25 100\"/>\n" &
      "<text class=\"lab\" x=\"0\" y=\"0\">𝐚 ∨ 𝐛 = <tspan>𝐮</tspan></text>\n" &
      "<text class=\"code edgecode lab\">constructAnti</text></g>\n" &
      "<g class=\"route\"><path class=\"edge\" d=\"M30 0L30 100\"/>\n" &
      "<text class=\"lab\">with 𝐛★ for 𝐛</text>\n" &
      "<text class=\"code edgecode lab\">applyMap</text></g>\n" &
      "<g class=\"route intended\"><path class=\"edge\" d=\"M35 0L35 100\"/></g>\n" &
      "<text class=\"lab\">𝐞ᵒ = 𝐞ₙ</text>\n" &
      "<g class=\"route\"><path class=\"edge\" d=\"M40 0L40 100\"/>\n" &
      "<text class=\"code edgecode lab\">x = y</text></g>\n"
      ## Hold legend sample, route with equation, route with phrase, and route with no text.
      ##   Hold formula outside every route, and route whose `=` stands in its builder alone.
    let
      routes = routes(map)
      findings = checkEquations(map, "m.svg")
    check routes.mapIt(it.formulas) == @[@["𝐚 ∨ 𝐛 = 𝐮"], @["with 𝐛★ for 𝐛"],
        newSeq[string](), newSeq[string]()]  # legend skipped, builder no formula
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 4
    check findings[0].line == 5 and findings[0].message.endsWith("got `with 𝐛★ for 𝐛`.")
    check findings[1].line == 8 and findings[1].message.endsWith("got ``.")  # no text at all
    check findings[2].line == 10 and findings[2].message.startsWith("Route carries no equation")
    check findings[3].line == 9 and findings[3].message.endsWith("got `𝐞ᵒ = 𝐞ₙ`.")  # stray


  test "label left open is named, and reading of labels goes on at next text":
    const map = "<text class=\"lab\">𝐜 = 𝐝\n" &
      "<g class=\"route\"><path class=\"edge\" d=\"M25 0L25 100\"/>\n" &
      "<text class=\"lab\">𝐚 = 𝐛</text></g>\n"
      ## Hold label left open, then route whose formula closes.
    let findings = checkEquations(map, "m.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 1
    check findings[0].line == 1 and findings[0].message.startsWith("Label never closes")
    check findings[0].message.endsWith("got `𝐜 = 𝐝`.")
    check routes(map).mapIt(it.formulas) == @[@["𝐚 = 𝐛"]]  # open label joins no route


  test "box holds notation, and check names box that holds name, alone or beside symbols":
    const map = "<g data-ids=\"angle\"><rect class=\"fixed\" y=\"0\"/>\n" &
      "<text class=\"title\">cos φ(𝐚, 𝐛)</text></g>\n" &
      "<g data-ids=\"project_central\"><rect class=\"fixed\" y=\"40\"/>\n" &
      "<text class=\"title\">central projection</text></g>\n" &
      "<g data-ids=\"project_orthogonal\"><rect class=\"fixed\" y=\"80\"/>\n" &
      "<text class=\"title\">∨∧☆</text></g>\n" &
      "<g data-ids=\"project_central_anti\"><rect class=\"anti\" y=\"120\"/>\n" &
      "<text class=\"title\">anti-projection 2</text></g>\n" &
      "<g data-ids=\"project_orthogonal_anti\"><rect class=\"anti\" y=\"160\"/>\n" &
      "<text class=\"title\">∧∨ projeção</text></g>\n" &
      "<g data-ids=\"transform_motor\"><rect class=\"fixed\" y=\"200\"/>\n" &
      "<text class=\"title\">★∧∨</text></g>\n" &
      "<g data-ids=\"scalar_sinh\"><rect class=\"fixed\" y=\"240\"/>\n" &
      "<text class=\"title\">sinh⟑𝐮, cosh⟇𝐮</text></g>\n" &
      "<g data-ids=\"norm_bulk\"><rect class=\"fixed\" y=\"280\"/>\n" &
      "<text class=\"title\">norm 𝐮</text></g>\n"
      ## Hold box of Lengyel's notation, as `cos φ(𝐚, 𝐛)`, with letters beside symbols.
      ##   Hold box that holds name alone, and box that holds symbols of its formula in order.
      ##   Hold name with hyphen and digit, and name of accented letters beside symbols.
      ##   Hold symbols out of order, and functions of four letters in notation of book.
      ##   Hold name of four letters outside book.
    let findings = checkNotation(map, "m.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 4  # order of symbols is reading's, so `★∧∨` passes
    check findings[0].line == 3 and findings[0].message.endsWith("got `central projection`.")
    check findings[1].line == 7 and findings[1].message.endsWith("got `anti-projection 2`.")
    check findings[2].line == 9 and findings[2].message.endsWith("got `∧∨ projeção`.")
    check findings[3].line == 15 and findings[3].message.endsWith("got `norm 𝐮`.")  # not of book


  test "each composite box holds symbols of its formula, in order":
    skip()
    # TODO: Derive symbol of composite box from operators of formula on its line.
    #   Approach: strip operands from right side of formula, then spell each operator as library
    #     does. E.g. `˜` under bold letter goes to `~∘`, and `−` to `-`. Compare result with
    #     title of box.
    #   Benefit: check holds whole ruling, where `checkNotation` holds names alone.
    #   Cost: map draws tilde and bar as decoration of letter, so reading needs their position.
    #   Evidence needed: six boxes of map, and box of each symbol out of order in fixture.


  test "page writes state on each box, and counts boxes by state":
    let body = bodyCompletion(svg_fixture, library, "bd6b23c590d7", "https://x/p01")
    check "<g data-ids=\"distance\" data-state=\"missing\">" in body  # state on box
    check "<g data-ids=\"support\" data-state=\"composite\">" in body
    check "<dt>2/4</dt>" in body  # input not counted
    check "as <a href=\"https://x/p01\">P01</a> lays them out" in body  # P01 linked
    check "</dt><dd>routes the library intends</dd>" in body  # each kind of route counted
    check "<dt>0</dt><dd>places where lines cross</dd>" in body  # crossings counted
    check "<td>Products</td><td>∩</td><td><code>∩</code></td><td><span class=\"chip " &
        "status\">from other operators</span></td>" in body  # row of composite box


  test "library map agrees with library at pin and catalogue at every algebra":
    const
      svg = staticRead("../pages/derivation-map.svg")
      sources = [staticRead(LIBRARY & "/" & PATH_CAYLEYS),
        staticRead(LIBRARY & "/" & PATH_OPERATORS), staticRead(LIBRARY & "/" & PATH_SUITES)]
      catalogues = [staticRead("../baseline/static_rga4d.json"),
        staticRead("../baseline/static_cga5d.json"), staticRead("../baseline/static_rga3d.json"),
        staticRead("../baseline/static_cga4d.json")]
    let
      pinned = toLibrary(
        {PATH_CAYLEYS: sources[0], PATH_OPERATORS: sources[1], PATH_SUITES: sources[2]}.toTable,
        catalogues.mapIt(parseJson(it)),
      )
      findings = checkMap(boxes(svg), pinned, "pages/derivation-map.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 0  # map lags no table, and fades each box as library builds it
    check checkWrong(svg, pinned, "pages/derivation-map.svg").len == 0  # mark names skipped test
    # Float root of square reads wrong, since library suite skips Equation 4.45.
    check routes(svg).filterIt(it.wrong.len > 0).mapIt(it.formulas) == @[@["‖𝐮‖⊘ = √‖𝐮‖⊘²"]]
    check boxes(svg).filterIt(it.ids == @["norm_radius"]).mapIt(it.state(pinned)) ==
        @[StateBox.Composed]  # box keeps state library holds
    check boxes(svgWorded(svg)).filterIt(it.section == words(Message.BlockHomogeneous)).len ==
        13  # ε² and twelve


  test "library map holds one route library takes into each box, and each test of P01":
    const
      svg = staticRead("../pages/derivation-map.svg")
      change = staticRead("../proposals/01-cayley-derivation/change.md")
    let findings = checkRoutes(svg, change, "pages/derivation-map.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 0  # each line in route, and no dashed route outlives its test
    let heads = checkHeads(svg, "pages/derivation-map.svg")
    checkpoint heads.mapIt(it.message).join("\n")
    check heads.len == 0  # each head as routes give, and each line two routes take drawn once
    check routes(svg).filterIt(it.shares.len > 0).mapIt(it.formulas[0]) == @[
        "𝐚 ⩔ₖ 𝐛 = Σ (𝐜̱ ∧ 𝐚) ∨ (𝐛 ∧ 𝐜☆)", "‖𝐮‖⊘ = ⟇√‖𝐮‖⊘²", "𝐮⊞ = (𝐮☆)⊟"]
      # line into ⩔ₖ, ‖𝐮‖⊘ and ⊞, each drawn once in route library takes
    check routes(svg).mapIt(it.starts.len - it.shares.len).foldl(a + b) == 138  # lines drawn


  test "library map crosses at hops alone, apart from elbows and other crossings, fewest found":
    const svg = staticRead("../pages/derivation-map.svg")
    let findings = checkCrossings(svg, "pages/derivation-map.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 0
    check countCrossingsByBlock(svgWorded(svg)) == {"Transitional products": 2,
      "Interior products": 3, "Properties": 2, "Conformal properties": 2}.toTable
      # fewest found in each block, and none in other blocks; PROVENANCE.md, Derivation map
    check crossings(svg).len == 9  # sum of blocks, so none in gap between blocks


  test "each route of library map carries its equation, inside its group":
    const svg = staticRead("../pages/derivation-map.svg")
    let findings = checkEquations(svg, "pages/derivation-map.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 0


  test "each box of library map holds notation, and no name":
    const svg = staticRead("../pages/derivation-map.svg")
    let findings = checkNotation(svg, "pages/derivation-map.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 0  # composite takes symbols of its formula in order, as library does


  test "check names box with no id or id of other box, and cell that names no box or other box":
    const map = "<g data-ids=\"wedge\"><rect class=\"fixed\" id=\"map-box-wedge\" x=\"0\" " &
      "y=\"100\" width=\"50\" height=\"20\"/><text>∧</text></g>\n" &
      "<g data-ids=\"dot\"><rect class=\"fixed\" id=\"map-box-wedge\" x=\"100\" y=\"100\" " &
      "width=\"50\" height=\"20\"/><text>∙</text></g>\n" &
      "<g><rect class=\"base\" x=\"200\" y=\"100\" width=\"50\" height=\"20\"/>" &
      "<text>𝐞ᵒ</text></g>\n" &
      "<g data-ids=\"power\"><rect class=\"fixed\" id=\"map-box-power\" x=\"300\" " &
      "y=\"100\" width=\"50\" height=\"40\"/><text>𝐮ⁿ, 𝐮⁻ⁿ</text><text>𝐮⁰ = 𝟏</text></g>\n" &
      "<rect class=\"cell fixed\" data-box=\"map-box-wedge\" x=\"20\" y=\"-25\" " &
      "width=\"30\" height=\"22\"/><text>∧</text>\n" &
      "<rect class=\"cell fixed\" data-box=\"map-box-power\" x=\"60\" y=\"-25\" " &
      "width=\"30\" height=\"22\"/><text>𝐮ⁿ</text>\n" &
      "<rect class=\"cell anti\" data-box=\"map-box-gone\" x=\"100\" y=\"-25\" " &
      "width=\"30\" height=\"22\"/><text>∨</text>\n" &
      "<rect class=\"cell fixed\" data-box=\"map-box-power\" x=\"140\" y=\"-25\" " &
      "width=\"30\" height=\"22\"/><text>∧</text>\n" &
      "<rect class=\"cell fixed\" x=\"180\" y=\"-25\" width=\"30\" height=\"22\"/>" &
      "<text>∧</text>\n"
      ## Map breaking each rule of ids once, beside one cell of box and one cell of part of box.
    let findings = checkIds(map, "m.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 5
    check findings[0].message.endsWith("got `map-box-wedge` for `∙` and `∧`.")  # id of other box
    check findings[0].line == 2
    check findings[1].message.endsWith("got `` for `𝐞ᵒ`.")  # box with no id
    check findings[2].message.endsWith("got `map-box-gone` for `∨`.")  # cell names no box
    check findings[3].message.startsWith("Cell names box whose title it does not hold")
    check findings[3].line == 8  # cell names other box
    check findings[4].message.endsWith("got `` for `∧`.")  # cell names nothing


  test "library map gives each box id of its own, and each cell names its box":
    const svg = staticRead("../pages/derivation-map.svg")
    let findings = checkIds(svg, "pages/derivation-map.svg")
    checkpoint findings.mapIt(it.message).join("\n")
    check findings.len == 0
    check frames(svg).len == 63 and frames(svg, kind = KindFrame.Cell).len == 60
    # Decoration alone tells apart two boxes of one title, so title check passes either one.
    let named = frames(svg, kind = KindFrame.Cell).mapIt(it.box)
    check named.countIt(it == "map-box-horizon") == 1  # bar over origin
    check named.countIt(it == "map-box-origin") == 2
    check named.countIt(it == "map-box-reverse-anti") == 1  # tilde under reverse
    check named.countIt(it == "map-box-reverse") == 0



suiteInProc "Internal: Lineages":
  const map = staticRead("../pages/derivation-map.svg")  ## Read library map lineages walk.


  test "lineage walks main lines alone, up and down, and through cell to box it names":
    const fixture = "<g data-ids=\"wedge\"><rect class=\"fixed\" id=\"map-box-a\" x=\"0\" " &
      "y=\"0\" width=\"50\" height=\"20\"/><text>a</text></g>\n" &
      "<g data-ids=\"dot\"><rect class=\"fixed\" id=\"map-box-b\" x=\"0\" y=\"100\" " &
      "width=\"50\" height=\"20\"/><text>b</text></g>\n" &
      "<g data-ids=\"norm\"><rect class=\"fixed\" id=\"map-box-c\" x=\"0\" y=\"200\" " &
      "width=\"50\" height=\"20\"/><text>c</text></g>\n" &
      "<g data-ids=\"meet\"><rect class=\"fixed\" id=\"map-box-d\" x=\"200\" y=\"0\" " &
      "width=\"50\" height=\"20\"/><text>d</text></g>\n" &
      "<g data-ids=\"join\"><rect class=\"fixed\" id=\"map-box-e\" x=\"0\" y=\"400\" " &
      "width=\"50\" height=\"20\"/><text>e</text></g>\n" &
      "<rect class=\"cell fixed\" data-box=\"map-box-a\" x=\"100\" y=\"300\" " &
      "width=\"30\" height=\"22\"/><text>a</text>\n" &
      "<g class=\"route\"><path class=\"edge\" d=\"M25 20L25 100\"/></g>\n" &
      "<g class=\"route intended\"><path class=\"edge\" d=\"M25 120L25 200\"/></g>\n" &
      "<g class=\"route tested\" data-test=\"t\"><path class=\"edge\" " &
      "d=\"M225 20L225 150L40 150L40 200\"/></g>\n" &
      "<g class=\"route faded\"><path class=\"edge\" d=\"M25 220L25 400\"/></g>\n" &
      "<g class=\"route\"><path class=\"edge\" d=\"M115 322L115 360L40 360L40 400\"/></g>\n"
      ## Hold line of each kind: taken `a` to `b`, intended `b` to `c`, tested `d` to `c`, faded
      ##   `c` to `e`.
      ##   Taken line runs from cell of `a` into `e` too.
    let links = links(fixture)
    check links.mapIt((it.box_from, it.box_into)) == @[("map-box-a", "map-box-b"),
        ("map-box-b", "map-box-c"), ("map-box-a", "map-box-e")]  # tested and faded stay out
    check links.mapIt(it.cell) == @[none(int), none(int), some(0)]  # last leaves cell
    check lineage(links, "map-box-c") == @[(id: "map-box-b", hop: -1), (id: "map-box-a", hop: -2)]
    check lineage(links, "map-box-a") == @[(id: "map-box-b", hop: 1), (id: "map-box-e", hop: 1),
        (id: "map-box-c", hop: 2)]
    check lineage(links, "map-box-e") == @[(id: "map-box-a", hop: -1)]  # faded line from c out
    check lineage(links, "map-box-d").len == 0  # tested line alone


  test "each member of lineage holds selection in its own lineage, at hop negated":
    let
      links = links(map)
      ids = frames(map).mapIt(it.id)
    var pairs = 0
    for id in ids:
      for member in lineage(links, id):
        check (id: id, hop: -member.hop) in lineage(links, member.id)
        pairs += 1
    check pairs == 1132  # every pair of box and member, over 63 boxes
    check ids.mapIt(lineage(links, it).len).max + 1 == 61  # longest lineage, selection with it
    check ids.mapIt(lineage(links, it).mapIt(abs(it.hop))).concat.max == 7  # deepest hop


  test "each member stands one hop past member nearer selection, along line that lights":
    let links = links(map)
    for id in frames(map).mapIt(it.id):
      var hops = lineage(links, id).mapIt((it.id, it.hop)).toTable
      hops[id] = 0
      for member in lineage(links, id):
        let nearer = member.hop - sgn(member.hop)  # hop of box one line toward selection
        var count = 0
        for link in links:
          let (near, far) =
            if member.hop < 0: (link.box_into, link.box_from) else: (link.box_from, link.box_into)
          if far != member.id or hops.getOrDefault(near, int.high) != nearer: continue
          count += 1
          check isLit(hops[link.box_from], hops[link.box_into])
        check count > 0


  test "line from upper member into lower member stays dim, since it passes selection by":
    let links = links(map)
    var passing = 0
    for id in frames(map).mapIt(it.id):
      var hops = lineage(links, id).mapIt((it.id, it.hop)).toTable
      hops[id] = 0
      for link in links:
        if link.box_from notin hops or link.box_into notin hops: continue
        let (hop_from, hop_into) = (hops[link.box_from], hops[link.box_into])
        check not (hop_from >= 0 and hop_into <= 0)  # no line runs back up; map holds no cycle
        let is_passing = hop_from < 0 and hop_into > 0
        check isLit(hop_from, hop_into) == not is_passing  # each other line along lineage lights
        if is_passing: passing += 1
    check passing > 0  # map holds such lines, as from wedge into antisupport, so law reads one


  test "geometric product needs ten boxes over four hops, and feeds fourteen over three":
    let
      members = lineage(links(map), "map-box-wedge-dot")
      hops = members.mapIt(it.hop)
    check members.countIt(it.hop < 0) == 10 and members.countIt(it.hop > 0) == 14
    check hops.min == -4 and hops.max == 3


  test "page carries lineage of each box, and dropping what build writes gives map back":

    func stripped(svg: string): string =
      ## Drop each attribute `svgLineages` writes, so map reads as committed.
      result = svg
      for name in ["data-hops", "data-name", "data-block", "data-from", "data-into", "data-cell",
          "id=\"map-cell"]:
        let opening = " " & (if '"' in name: name else: name & "=\"")
        var at = result.find(opening)
        while at >= 0:
          let ending = result.find('"', at + opening.len)
          result.delete(at..ending)
          at = result.find(opening, at)

    let
      written = svgLineages(map)
      links = links(map)
    check written.stripped == map
    for box in frames(written):
      let
        tag = written[box.place..written.find('>', box.place)]
        opening = tag.find("data-hops=\"") + "data-hops=\"".len
        members = toMembers(tag[opening..<tag.find('"', opening)])
      check members.sortedByIt(it.id) == lineage(links, box.id).sortedByIt(it.id)
      check members.mapIt(it.hop) == members.mapIt(it.hop).sorted  # by hop first
    check written.count(" data-from=\"") == 117  # each main line
    check written.count(" data-cell=\"map-cell-") == 75  # each main line that leaves cell
    check frames(written).filterIt(it.id == "map-box-metric").mapIt(it.name) == @["𝖌"]
      # table alone takes title after its group


  test "walker names hop by its block, or by count of blocks, and arrow by side":
    check textHop(3, ["Interior products"]) == "3 in Interior products"
    check textHop(21, ["Bases", "Metric", "Parts"]) == "21 in 3 blocks"
    check [arrow(-2), arrow(0), arrow(1)] == ["↑2", "this", "↓1"]
    check toMembers("").len == 0
    let members = lineage(links(map), "map-box-wedge-dot")
    check toMembers(toAttribute(members)) == members  # round trip


  test "arrow walks to box of next hop nearest box it leaves, on side walk runs":
    check nearest([(x: 0.0, y: 10.0), (x: 0.0, y: -5.0)], (x: 0.0, y: 0.0), 1) == some(0)
      # below for down, though box above stands nearer
    check nearest([(x: 0.0, y: 10.0), (x: 0.0, y: -5.0)], (x: 0.0, y: 0.0), -1) == some(1)
    check nearest([(x: 0.0, y: -10.0), (x: 0.0, y: -5.0)], (x: 0.0, y: 0.0), 1) == some(1)
      # nearest of all where none stands on side
    check nearest([(x: 3.0, y: 4.0), (x: 4.0, y: 3.0)], (x: 0.0, y: 0.0), 1) == some(0)  # tie
    check nearest([], (x: 0.0, y: 0.0), 1).isNone
    # Hold each walk of each lineage of map: pick stands on side where any does, and none nearer.
    let
      links = links(map)
      boxes = frames(map)
      centres = boxes.mapIt((it.id, (x: (it.left + it.right) / 2, y: (it.top + it.bottom) / 2))
        ).toTable
    var walks = 0
    for box in boxes:
      let members = @[(id: box.id, hop: 0)] & lineage(links, box.id)
      for member in members:
        for sign in [-1, 1]:
          let
            at = centres[member.id]
            places = members.filterIt(it.hop == member.hop + sign).mapIt(centres[it.id])
            picked = nearest(places, at, sign)
            ahead = places.filterIt(float(sign) * (it.y - at.y) >= 0)
            span = proc (place: Place): float = hypot(place.x - at.x, place.y - at.y)
          if places.len == 0: continue
          walks += 1
          let pool = if ahead.len > 0: ahead else: places
          check places[picked.get] in pool
          check pool.allIt(span(it) >= span(places[picked.get]))
    check walks == 2211  # every step from every member of every lineage, both ways


  test "scroll brings box into room on one axis, and leaves box inside room where it stands":
    var count = 0
    for start in 0..4:
      for ending in start + 1 .. 8:
        for low in -6..10:
          for high in low + 1 .. 12:
            let
              (low, high, start, ending) = (float(low), float(high), float(start), float(ending))
              moved = shift(low, high, start, ending)
            count += 1
            if low >= start and high <= ending: check moved == 0.0
            elif high - low <= ending - start:
              check low - moved >= start and high - moved <= ending  # inside once scrolled
            else: check low - moved == start  # start of box first, where box outgrows room
    check count > 1000


  test "style of selection rides with its script, so page without map keeps its digest":
    const shell = staticRead("../pages/shell.html")  ## Read shell every page ships.
    check "lineage-" notin shell and "#walker" notin shell  # shell holds no rule of selection
    let walker = htmlWalker("main();")
    check walker.startsWith("<style>") and walker.endsWith("<script>main();</script>")
    check "#walker {" in walker and ".map.lineage-shown" in walker  # bar and dimming ride along



suiteInProc "Internal: Render":
  const fixture = staticRead("fixtures/control_render.json")  ## Read control page of layout.


  test "control fixture expects one crowded card, and its page writes each card it names":
    let
      cards = cards(parseJson(fixture))
      body = bodyControl(cards, boxes(parseJson(fixture)), picks(parseJson(fixture)))
    check crowdedExpected(cards).len > 0  # control proves something
    check cards.anyIt(not it.is_crowded)  # one card keeps margins of shell, unexpected
    for card in cards:
      let opening = "<details class=\"card\" id=\"" & card.id & "\" open>"
      check opening in body  # each card on page, open, by id
      check crowdedExpected(cards).contains("details#" & card.id & ".card") == card.is_crowded
    check body.count("margin-top: 0 !important") == cards.countIt(it.is_crowded)  # crowded alone


  test "control fixture expects one clipped box, and its page writes each box it names":
    let
      boxes = boxes(parseJson(fixture))
      body = bodyControl(cards(parseJson(fixture)), boxes, picks(parseJson(fixture)))
    check clippedExpected(boxes).len > 0  # control proves something
    check boxes.anyIt(not it.is_clipped)  # one box takes height of what it holds, unexpected
    for box in boxes:
      check ("<div class=\"node\" id=\"" & box.id & "\"") in body  # each box on page, by id
      check clippedExpected(boxes).contains("div#" & box.id & ".node") == box.is_clipped
    check body.count("height: 24px") == boxes.countIt(it.is_clipped)  # clipped alone stands low
    check body.count("<div class=\"layers\">") == 2  # boxes, then cards, each inside `.layers`


  test "control fixture expects each fault of card of layers, and its page writes each card":
    let
      picks = picks(parseJson(fixture))
      body = bodyControl(cards(parseJson(fixture)), boxes(parseJson(fixture)), picks)
      expected = pickedExpected(picks)
    for fault in ["scrolled", "foreign", "missing", "overlapping", "doubled", "jogging", "crossing",
        "hidden", "adrift", "notched", "stacked", "others", "stuck"]:
      check expected.anyIt(it[1] == fault)  # control proves each fault read
    check picks.anyIt(not (it.is_scrolling or it.is_straying or it.is_hiding or
        it.is_overlapping or it.is_doubling or it.is_jogging or it.is_crossing or
        it.is_covering or it.is_drifting or it.is_notching or it.is_stacking or it.is_adding or
        it.is_sticking))
      # one card raises nothing, so read that raises every card raises it too
    check picks.countIt(it.is_adding) == 1 and picks[^1].is_adding
      # adding card stands last, since card after it would stay selected beside it
    check body.count("<input type=\"checkbox\"") == 1  # adding card alone ticks box out of group
    check body.count("<input type=\"radio\" name=\"pick\"") == picks.len
      # every card but adding one in one group, with radio that selects none
    check body.count("<label class=\"node unpick\" for=\"pick-none\"") ==
        picks.countIt(not (it.is_adding or it.is_sticking))  # twin over each but those two
    check body.count("height: 36px; margin-top: -36px") ==
        picks.countIt(not (it.is_adding or it.is_sticking))  # twin stands over card it follows
    for pick in picks:
      check ("<label class=\"node\" id=\"" & pick.id & "\" for=\"pick-" & pick.id & "\"") in body
        # each card on page, by id, selecting its own box
      check (("pick-" & pick.id & ":checked) .layers [data-solid~=\"" & pick.id & "\"]") in body) ==
          not pick.is_hiding  # hiding card alone has no rule for its own piece
    check body.count("top: 4000px") == picks.countIt(it.is_scrolling)  # scrolling box alone far
    check body.count("data-link=\"first first-") == picks.countIt(it.is_overlapping) and
        body.count("data-link=\"second second-") == picks.countIt(it.is_overlapping)
      # overlapping card alone draws pieces of two links that share no end
    check body.count("style=\"left: 44px; width: 40px\"") == picks.countIt(it.is_overlapping)
      # its second piece starts 4 px past end of first, so they share line, and overlap nowhere
    check body.count("data-link=\"double-") == 2 * picks.countIt(it.is_doubling)
      # doubling card alone draws one link twice, one piece over other
    check body.count("data-link=\"jog-") == 3 * picks.countIt(it.is_jogging)
      # jogging card alone draws one link: across, down, across
    check body.count("height: calc(8px + var(--line-w))") == picks.countIt(it.is_jogging)
      # its middle piece stands under least jog read takes, and takes square of each corner
    check body.count("width: calc(20px - var(--line-w) / 2)") == 2 * picks.countIt(it.is_jogging)
      # pieces across stop half line short of corner, so jogging card raises jogging alone
    check body.count("data-link=\"notch-notching notching\" style=\"left: 20px; top: calc(20px " &
        "+ var(--line-w) / 2)") == picks.countIt(it.is_notching)
      # notching card alone starts its vertical half line under its horizontal, so corner opens
    check body.count("data-link=\"stack-stacking stacking\" style=\"left: 0; top: 20px; width: " &
        "calc(20px + var(--line-w) / 2)") == picks.countIt(it.is_stacking) and
        body.count("data-link=\"stack-stacking stacking\" style=\"left: 20px; top: calc(20px " &
            "- var(--line-w) / 2)") == picks.countIt(it.is_stacking)
      # stacking card alone runs both pieces half line past corner, so both cover its square
    check body.count("data-link=\"west east\"") == picks.countIt(it.is_crossing) and
        body.count("data-link=\"west south\"") == picks.countIt(it.is_crossing)
      # crossing card alone draws two links of one base, crossing as any two do (#1481D9 rejected)
    check body.count("arrow-right\" data-solid=\"covering\" data-link=\"cover-covering " &
        "covering\" style=\"left: -40px;") == picks.countIt(it.is_covering) and
        body.count(".layers .segment.arrow-right[data-link=\"cover-covering covering\"]" &
            "::after{right:0}") ==
        picks.countIt(it.is_covering)
      # covering card alone pulls head over end of its line, point at left edge of first card
    check body.count("arrow-right\" data-solid=\"drifting\" data-link=\"drift-drifting " &
        "drifting\" style=\"left: 0px;") == picks.countIt(it.is_drifting)
      # drifting card alone draws head as shell does, point 47 px into first card
    check body.count("class=\"hop\"") == 0  # no card draws gap, so crossing stays bare
    check body.count("width: 40px") == 2 * picks.countIt(it.is_overlapping) +
        2 * picks.countIt(it.is_doubling) + picks.countIt(it.is_covering or it.is_drifting)
      # pieces of these cards stand wide enough to share line past any slack
    check body.count("style=\"display: none\">") == picks.countIt(not it.is_scrolling)
      # every other box takes `display: none`, as shell sets, so its focus scrolls nothing


  test "widths read are one past each breakpoint of shell, then narrowest phone":
    const shell = staticRead("../pages/shell.html")
    let widths = widthsNarrowest(shell)
    check widths[^1] == WIDTH_NARROWEST  # band under every breakpoint
    check widths == widths.sorted(SortOrder.Descending)  # widest first, each once
    check widths.deduplicate == widths
    for width in widths[0..^2]:
      check ("@media (max-width: " & $(width - 1) & "px)") in shell  # band starts past breakpoint
    check widthsNarrowest("@media (max-width: 860px) {} @media (max-width: 860px) {} " &
        "@media (max-width: 200px) {} @media (prefers-color-scheme: dark) {}") ==
        @[861, WIDTH_NARROWEST]  # repeat read once, breakpoint under narrowest dropped


  test "cards are clicked at widest and narrowest width read, one in each layout of layers":
    const shell = staticRead("../pages/shell.html")
    let widths = widthsNarrowest(shell)
    check widthsPicked(widths) == @[widths[0], WIDTH_NARROWEST]  # widest, then narrowest
    check widths[0] > 860 and "@media (max-width: 860px)" in shell
      # widest lays layers out as columns, narrowest as bands (`layers.nim`)
    check widthsPicked([320]) == @[320] and widthsPicked([]).len == 0  # each width once


  test "crowded pair reads as finding at its page, and control passes on cards it expects":
    let
      expected = @["details#crowded.card"]
      crowded = %*{
        "proposals": [{"element": "details#change-x.card", "between": "p, p", "gap": 0}],
        "control": [{"element": "details#crowded.card", "between": "p, p", "gap": 0}],
      }
    check checkCrowded(crowded, expected, "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: details#change-x.card: Blocks of card touch; got `p, p` at `0 px`.",
    ]  # page's pair is finding, control's expected pair is not


  test "crowded control card absent is blind, and one nobody expects is finding":
    let
      expected = @["details#crowded.card"]
      blind = checkCrowded(%*{"control": []}, expected, "control", "h")
    check blind.len == 1 and "Check is blind" in blind[0].message  # read missed it
    let spaced = %*{"control": [
      {"element": "details#crowded.card", "between": "p, p", "gap": 0},
      {"element": "details#spaced.card", "between": "p, p", "gap": 0}]}
    check checkCrowded(spaced, expected, "control", "h").len == 1  # shell left spaced card crowded
    let none = checkCrowded(newJObject(), [], "control", "h")
    check none.len == 1 and "proves nothing" in none[0].message  # vacuous control refused


  test "clipped box reads as finding at its page, and control passes at each width it expects":
    let
      expected = @["div#clipped.node"]
      clipped = %*{
        "proposals": [
          {"element": "label.node", "holds": "P04 Basis set forms", "width": 861, "overflow": 3}],
        "control": [
          {"element": "div#clipped.node", "holds": "P00", "width": 861, "overflow": 40},
          {"element": "div#clipped.node", "holds": "P00", "width": 320, "overflow": 40}],
      }
    check checkClipped(clipped, expected, [861, 320], "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: label.node `P04 Basis set forms`: Box of layers clips what it holds " &
          "at `861 px` wide; got `3 px` past edge.",
    ]  # page's box is finding, control's expected box is not


  test "clipped control box absent at one width is blind there, and one nobody expects is finding":
    let
      expected = @["div#clipped.node"]
      once = %*{"control": [
        {"element": "div#clipped.node", "holds": "P00", "width": 861, "overflow": 40}]}
      blind = checkClipped(once, expected, [861, 320], "control", "h")
    check blind.len == 1 and "Check is blind at `320 px`" in blind[0].message  # width skipped
    let fitted = %*{"control": [
      {"element": "div#clipped.node", "holds": "P00", "width": 320, "overflow": 40},
      {"element": "div#fitted.node", "holds": "P00", "width": 320, "overflow": 1}]}
    check checkClipped(fitted, expected, [320], "control", "h").len == 1  # fitted box raised
    let none = checkClipped(newJObject(), [], [320], "control", "h")
    check none.len == 1 and "proves nothing" in none[0].message  # vacuous control refused


  test "card whose click scrolls page is finding, as Architect found on Proposals page (#1481)":
    let
      expected = @[("label#scrolling.node", "scrolled")]
      picked = %*{
        "proposals": [{"element": "label.node", "holds": "P08 Compound tables", "width": 380,
            "scrolled": 1181, "foreign": 0, "missing": 0}],
        "control": [
          {"element": "label#scrolling.node", "holds": "P00 Control", "width": 861,
              "scrolled": 3100, "foreign": 0, "missing": 0},
          {"element": "label#scrolling.node", "holds": "P00 Control", "width": 380,
              "scrolled": 3100, "foreign": 0, "missing": 0}],
      }
    check checkPicked(picked, expected, [861, 380], "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: label.node `P08 Compound tables`: Click on card of layers scrolls " &
          "page; got `1181 px` at `380 px` wide.",
    ]  # page's card is finding, control's expected card is not
      # Found on Proposals page (#1481): click on card jumped down page.


  test "selected card that draws links of others is finding, as Architect found (#1481)":
    let
      expected = @[("label#straying.node", "foreign"), ("label#hiding.node", "missing")]
      picked = %*{
        "proposals": [{"element": "label.node", "holds": "P04 Basis set forms", "width": 1128,
            "scrolled": 0, "foreign": 9, "missing": 2}],
        "control": [
          {"element": "label#straying.node", "holds": "P00 Control", "width": 1128,
              "scrolled": 0, "foreign": 1, "missing": 0},
          {"element": "label#hiding.node", "holds": "P00 Control", "width": 1128,
              "scrolled": 0, "foreign": 0, "missing": 1}],
      }
    check checkPicked(picked, expected, [1128], "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: label.node `P04 Basis set forms`: Selected card of layers shows " &
          "pieces of links outside its lineage; got `9` pieces at `1128 px` wide.",
      "h/proposals.html:0: label.node `P04 Basis set forms`: Selected card of layers hides " &
          "pieces of links of its lineage; got `2` pieces at `1128 px` wide.",
    ]  # each fault of page's card is finding, control's expected faults are not
      # Found on Proposals page (#1481): selection drew links of other cards, which overlapped.


  test "selected card that runs links sharing no end along one line is finding, as on #1481":
    let
      expected = @[("label#overlapping.node", "overlapping")]
      picked = %*{
        "proposals": [{"element": "label.node", "holds": "P08 Compound tables", "width": 1128,
            "scrolled": 0, "foreign": 0, "missing": 0, "overlapping": 2}],
        "control": [{"element": "label#overlapping.node", "holds": "P00 Control", "width": 1128,
            "scrolled": 0, "foreign": 0, "missing": 0, "overlapping": 1}],
      }
    check checkPicked(picked, expected, [1128], "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: label.node `P08 Compound tables`: Selected card of layers runs links " &
          "that share no end along one line; got `2` pairs at `1128 px` wide.",
    ]  # page's pairs are finding, control's expected pair is not
      # Links into one card share their line by #1481D4, so pair read here shares no end.


  test "selected card that jogs, or crosses links with no gap, is finding, as #1481D5 rules":
    let
      expected = @[("label#jogging.node", "jogging"), ("label#crossing.node", "crossing")]
      picked = %*{
        "proposals": [{"element": "label.node", "holds": "P08 Compound tables", "width": 1280,
            "scrolled": 0, "foreign": 0, "missing": 0, "overlapping": 0, "jogging": 1,
            "crossing": 2}],
        "control": [
          {"element": "label#jogging.node", "holds": "P00 Control", "width": 1280, "scrolled": 0,
              "foreign": 0, "missing": 0, "overlapping": 0, "jogging": 1, "crossing": 0},
          {"element": "label#crossing.node", "holds": "P00 Control", "width": 1280,
              "scrolled": 0, "foreign": 0, "missing": 0, "overlapping": 0, "jogging": 0,
              "crossing": 1}],
      }
    check checkPicked(picked, expected, [1280], "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: label.node `P08 Compound tables`: Selected card of layers draws short " &
          "jogs between two turns of one link; got `1` pieces at `1280 px` wide.",
      "h/proposals.html:0: label.node `P08 Compound tables`: Selected card of layers crosses " &
          "links with no gap; got `2` crossings at `1280 px` wide.",
    ]  # page's jog and crossings are finding, control's expected ones are not
      # Found on Proposals page (#1481): P04 stepped 10 px just before its head into P08.


  test "selected card that draws stretch twice, or hides or strands arrowhead, is finding":
    let
      expected = @[("label#doubling.node", "doubled"), ("label#covering.node", "hidden"),
        ("label#drifting.node", "adrift")]
      picked = %*{
        "proposals": [{"element": "label.node", "holds": "P07 Part scale", "width": 390,
            "scrolled": 0, "foreign": 0, "missing": 0, "overlapping": 0, "doubled": 3,
            "jogging": 0, "crossing": 0, "hidden": 4, "adrift": 1}],
        "control": [
          {"element": "label#doubling.node", "holds": "P00 Control", "width": 390, "doubled": 1},
          {"element": "label#covering.node", "holds": "P00 Control", "width": 390, "hidden": 1},
          {"element": "label#drifting.node", "holds": "P00 Control", "width": 390, "adrift": 1}],
      }
    check checkPicked(picked, expected, [390], "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: label.node `P07 Part scale`: Selected card of layers draws one " &
          "stretch of line twice; got `3` pairs at `390 px` wide.",
      "h/proposals.html:0: label.node `P07 Part scale`: Selected card of layers runs line past " &
          "base of arrowhead, over its point; got `4` heads at `390 px` wide.",
      "h/proposals.html:0: label.node `P07 Part scale`: Selected card of layers points " &
          "arrowhead off edge of every card; got `1` heads at `390 px` wide.",
    ]  # page's faults are findings, control's expected ones are not
      # Found on Proposals page (#1481): dashed lines of P07 ran one over other, and line hid point.


  test "selected card that leaves square of joint open, or covers it twice, is finding":
    let
      expected = @[("label#notching.node", "notched"), ("label#stacking.node", "stacked")]
      picked = %*{
        "proposals": [{"element": "label.node", "holds": "P10 Homogeneous scalar", "width": 1280,
            "notched": 5, "stacked": 7}],
        "control": [
          {"element": "label#notching.node", "holds": "P00 Control", "width": 1280, "notched": 1},
          {"element": "label#stacking.node", "holds": "P00 Control", "width": 1280, "stacked": 1}],
      }
    check checkPicked(picked, expected, [1280], "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: label.node `P10 Homogeneous scalar`: Selected card of layers leaves " &
          "square of joint of two lines open in part; got `5` joints at `1280 px` wide.",
      "h/proposals.html:0: label.node `P10 Homogeneous scalar`: Selected card of layers covers " &
          "square of joint with both its lines; got `7` joints at `1280 px` wide.",
    ]  # page's faults are findings, control's expected ones are not
      # Found on Proposals page (#1481): corner into P10 stood open where its lines met.


  test "card that leaves card before it selected, or that second click keeps, is finding":
    let
      expected = @[("label#adding.node", "others"), ("label#sticking.node", "stuck")]
      picked = %*{
        "proposals": [{"element": "label.node", "holds": "P05 Multivector align", "width": 1128,
            "others": 1, "stuck": 1}],
        "control": [
          {"element": "label#adding.node", "holds": "P00 Control", "width": 1128, "others": 1},
          {"element": "label#sticking.node", "holds": "P00 Control", "width": 1128, "stuck": 1}],
      }
    check checkPicked(picked, expected, [1128], "control", "h").mapIt(it.render) == @[
      "h/proposals.html:0: label.node `P05 Multivector align`: Click on card of layers leaves " &
          "card before it selected, or itself not; got `1` cards at `1128 px` wide.",
      "h/proposals.html:0: label.node `P05 Multivector align`: Second click on selected card of " &
          "layers keeps it selected; got `1` cards at `1128 px` wide.",
    ]  # page's faults are findings, control's expected ones are not
      # Asked on Proposals page (#1544): one selection alone, and second tap that clears it.


  test "control fixture expects box covered and box astray, and its map ends page with walker":
    let
      walks = walks(parseJson(fixture))
      body = bodyControl(
        cards(parseJson(fixture)), boxes(parseJson(fixture)), picks(parseJson(fixture)), walks,
        walker = "<script>/* walker */</script>",
      )
      expected = walkedExpected(walks)
    for fault in ["outside", "wrong"]:
      check expected.anyIt(it[1] == fault)  # control proves each fault read
    check walks.anyIt(not (it.is_covered or it.is_astray))
      # one box raises nothing, so read that raises every box raises it too
    check body.count("<svg class=\"map\"") == 1 and "top: 6000px\">" in body
      # one map, below scrolling box at 4000 px, so its foot ends page
    check body.count("<script>/* walker */</script>") == 1  # walker runs on control as on page
    for walk in walks:
      check ("<rect id=\"" & walk.id & "\"") in body  # each box on map, by id
      check expected.contains(("rect#" & walk.id, "outside")) == walk.is_covered
      check expected.contains(("rect#" & walk.id, "wrong")) == walk.is_astray
    check "<rect id=\"covered\" x=\"10\" y=\"370\" width=\"100\" height=\"20\"" in body
      # covered box ends 10 px above foot of 400 px map, under 56 px walker at any scroll
    check "<rect id=\"shown\" x=\"10\" y=\"10\" width=\"100\" height=\"20\" " &
        "data-hops=\"covered:1\" data-name=\"shown\" data-block=\"Control\"/>" in body
      # plain box at top, linked to covered box, one hop down
    check "data-hops=\"covered:1\" data-name=\"astray\" data-block=\"Control\" " &
        "data-box=\"shown\"/>" in body
      # astray box carries lineage of shown, and names it as cell does, so tap rings shown
    let plain = bodyControl(
      cards(parseJson(fixture)), boxes(parseJson(fixture)), picks(parseJson(fixture)))
    check "<svg" notin plain and "<script>" notin plain  # no boxes of map, no map nor script


  test "control fixture expects row kept and row lost, under search box and its script":
    let
      rows = rows(parseJson(fixture))
      expected = searchedExpected(rows)
      body = bodyControl(
        cards(parseJson(fixture)), boxes(parseJson(fixture)), picks(parseJson(fixture)),
        rows = rows, finder = "/* finder */",
      )
    check expected == @[("kept control row", "kept"), ("lost control row", "lost")]
      # control proves each fault read
    check rows.anyIt(not (it.is_kept or it.is_lost))
      # one row raises nothing, so read that raises every row raises it too
    check "<input type=\"search\" id=\"find\" placeholder=\"control\">" in body
    check body.count("<script>(() => {/* finder */})();</script>") == 1
      # script runs apart from names of walker
    check body.find("(() => {/* finder */})") > body.find("id=\"row-lost\"")
      # script finds box and every row, since it stands after them
    check "<details class=\"row\" id=\"row-found\" data-find=\"found control row\"><summary>" in
        body  # row neither fault marks takes no style
    check "data-find=\"kept control row\" style=\"display: block !important\">" in body
      # outranks rule of shell that hides row
    check "<style>#find:not(:placeholder-shown)~#row-lost{display:none}</style>" in body
      # hides once box holds text, whatever its words
    let plain = bodyControl(
      cards(parseJson(fixture)), boxes(parseJson(fixture)), picks(parseJson(fixture)))
    check "id=\"find\"" notin plain  # no rows, no search box


  test "searched control fault absent is blind, and texts that fail many rows are one finding each":
    let
      expected = @[("kept control row", "kept"), ("lost control row", "lost")]
      once = %*{"docket": [], "control": [
        {"tab": "", "typed": "found", "kept": ["kept control row"], "lost": []},
        {"tab": "", "typed": "lost", "kept": ["kept control row"], "lost": ["lost control row"]}]}
    check checkSearched(once, expected, "control", "h").len == 0  # each fault, whatever text
    check checkSearched(%*{"control": []}, expected, "control", "h").mapIt(it.render) == @[
      "h/control.html:0: details.row `kept control row`: Check is blind, since control raised no " &
          "`kept` here; got none.",
      "h/control.html:0: details.row `lost control row`: Check is blind, since control raised no " &
          "`lost` here; got none.",
    ]  # read that sees nothing fails
    check checkSearched(%*{"docket": once["control"]}, expected, "control", "h").len == 5
      # faults of other page are three findings, and prove nothing of control, blind in both
    let page = %*{"docket": [
      {"tab": "algebra-rga4d", "typed": "g001", "kept": ["dot g003", "wedge g002"],
        "lost": ["wedge g001"]}]}
    check checkSearched(page, [], "control", "h").mapIt(it.render) == @[
      "h/docket.html:0: input#find `g001`: Search box keeps rows that lack words typed; got `2` " &
          "rows, first `dot g003`, on tab `algebra-rga4d`.",
      "h/docket.html:0: input#find `g001`: Search box hides rows that hold every word typed; got " &
          "`1` rows, first `wedge g001`, on tab `algebra-rga4d`.",
      "h/control.html:0: Control expects no fault of search box, so search check proves nothing; " &
          "got `0` expected.",
    ]  # page faults counted by text, and vacuous control refused
    let crossed = %*{"control": [
      {"tab": "", "typed": "kept", "kept": ["kept control row", "found control row"],
        "lost": ["kept control row", "lost control row"]}]}
    check checkSearched(crossed, expected, "control", "h").len == 2
      # row control does not expect is finding, and so is fault it expects of other row


  test "walked control fault absent at one width is blind there, and one nobody expects is finding":
    let
      expected = @[("rect#covered", "outside"), ("rect#astray", "wrong")]
      once = %*{"control": [
        {"element": "rect#covered", "tap": "select", "width": 1201, "outside": 56, "wrong": 0},
        {"element": "rect#covered", "tap": "down", "width": 320, "outside": 56, "wrong": 0},
        {"element": "rect#astray", "tap": "select", "width": 1201, "outside": 0, "wrong": 1},
        {"element": "rect#astray", "tap": "select", "width": 320, "outside": 0, "wrong": 1}]}
      blind = checkWalked(once, expected, [1201, 320], "control", "h")
    check blind.len == 0  # each fault at each width, whatever tap raised it
    let skipped = checkWalked(once, expected, [1201, 320, 861], "control", "h")
    check skipped.len == 2 and skipped.allIt("Check is blind at `861 px`" in it.message)
      # width read missed raises each fault blind there
    let page = %*{"progress": [
      {"element": "rect#map-box-wedge", "tap": "down", "width": 320, "outside": 31, "wrong": 0},
      {"element": "rect#map-box-dot", "tap": "name", "width": 1201, "outside": 0, "wrong": 1}]}
    check checkWalked(page, [], [320], "control", "h").mapIt(it.render) == @[
      "h/progress.html:0: rect#map-box-wedge `down`: Tap on walker leaves box of map outside " &
          "room above walker; got `31 px` at `320 px` wide.",
      "h/progress.html:0: rect#map-box-dot `name`: Tap on map or walker rings other box than " &
          "one tapped, or `Escape` leaves it; got `1` taps at `1201 px` wide.",
      "h/control.html:0: Control expects no fault of box of map, so walk check proves nothing; " &
          "got `0` expected.",
    ]  # page faults named by box and tap, and vacuous control refused
    let shown = %*{"control": [
      {"element": "rect#shown", "tap": "up", "width": 320, "outside": 12, "wrong": 0},
      {"element": "rect#covered", "tap": "select", "width": 320, "outside": 56, "wrong": 0}]}
    check checkWalked(shown, [("rect#covered", "outside")], [320], "control", "h").len == 1
      # fault on box control does not expect is finding, beside one it does


  test "picked control fault absent at one width is blind there, and one nobody expects is finding":
    let
      expected = @[("label#scrolling.node", "scrolled"), ("label#hiding.node", "missing")]
      once = %*{"control": [
        {"element": "label#scrolling.node", "holds": "P00", "width": 861, "scrolled": 3100,
            "foreign": 0, "missing": 0},
        {"element": "label#hiding.node", "holds": "P00", "width": 861, "scrolled": 0,
            "foreign": 0, "missing": 1},
        {"element": "label#hiding.node", "holds": "P00", "width": 320, "scrolled": 0,
            "foreign": 0, "missing": 1}]}
      blind = checkPicked(once, expected, [861, 320], "control", "h")
    check blind.len == 1 and "Check is blind at `320 px`" in blind[0].message  # width skipped
    check "`scrolled`" in blind[0].message  # names fault read missed
    let kept = %*{"control": [
      {"element": "label#hiding.node", "holds": "P00", "width": 320, "scrolled": 0,
          "foreign": 0, "missing": 1},
      {"element": "label#kept.node", "holds": "P00", "width": 320, "scrolled": 40,
          "foreign": 0, "missing": 0}]}
    check checkPicked(kept, [("label#hiding.node", "missing")], [320], "control", "h").len == 1
      # kept card raised, as card whose box shell hides would
    let hiding = %*{"control": [
      {"element": "label#hiding.node", "holds": "P00", "width": 320, "scrolled": 12,
          "foreign": 0, "missing": 1}]}
    check checkPicked(hiding, [("label#hiding.node", "missing")], [320], "control", "h").len == 1
      # fault control does not expect of card is finding, beside one it does
    let none = checkPicked(newJObject(), [], [320], "control", "h")
    check none.len == 1 and "proves nothing" in none[0].message  # vacuous control refused


  test "page whose strings lack ASCII of its bar is finding, as #784 found the collector":
    let
      bar = (@TITLES_PATH & VIEWS.mapIt(it[1])).mapIt(words(it)).join
        ## Join titles that bar of every page draws, all ASCII.
      short = bar.filterIt(it != 'D')  # First letter of path, and of no view.
      whole = %*{"home": {"runs": [
        {"codepoints": bar.mapIt(ord(it))}, {"codepoints": [ord('a'), 0x2227]}]}}
      unlinked = %*{"home": {"runs": [
        {"codepoints": short.mapIt(ord(it))}, {"codepoints": [ord('a'), 0x2227]}]}}
      past = %*{"home": {"runs": [{"codepoints": [0x2227]}, {"codepoints": [0x2228]}]}}
    check checkWritten(whole, ["home"], "h", "f/written.json").len == 0  # every string written
    let missed = checkWritten(unlinked, ["home"], "h", "f/written.json")
    check missed.len == 1 and "got `D` of bar" in missed[0].message  # path written in part
    let found = checkWritten(past, ["home"], "h", "f/written.json").mapIt(it.render)
    check found.len == 2  # ASCII string unwritten, and mixed string written past ASCII alone
    check found[0].startsWith("h/home.html:0: Collector writes every string page draws")
    check found[1].startsWith("f/written.json:0: Collector writes each character of string")
    check checkWritten(newJObject(), ["docket"], "h", "f/written.json").len == 2  # page wrote none
    check checkWritten(newJObject(), [], "h", "f/written.json").len == 0  # no page, nothing held


  test "control of false language expects message that spills, is cut or heads card, and no other":
    let
      messages = messages(parseJson(fixture))
      body = bodyWorded(messages)
    check spilledExpected(messages) == @["p#spilling", "p#cut", "div#heading.layer-head"]
    check messages.mapIt(it.id) == @["spilling", "cut", "scrolling", "heading", "wrapping"]
    for message in messages:  # each box on page by id, its message in brackets harness looks for
      let opening =
        if message.is_heading: "<div id=\"" & message.id & "\" class=\"layer-head\">"
        else: "<p id=\"" & message.id & "\" style=\"width: 120px; "
      check opening in body
    check body.count(">" & MARK_MESSAGE_OPEN & "Control") == messages.len


  test "message outside its box is finding, and control raised at each width is none":
    let
      expected = @["p#spilling", "p#cut"]
      control = %*[
        {"element": "p#spilling", "words": "a", "width": 861, "overflow": 90},
        {"element": "p#cut", "words": "a", "width": 861, "overflow": 20},
        {"element": "p#spilling", "words": "a", "width": 320, "overflow": 90},
        {"element": "p#cut", "words": "a", "width": 320, "overflow": 20}]
      spilled = %*{"control": control, "docket.worded": [
        {"element": "span.v", "words": "none none none", "width": 320, "overflow": 37}]}
    check checkSpilled(spilled, expected, [861, 320], "control", "w").mapIt(it.render) == @[
      "w/docket.worded.html:0: span.v `none none none`: Longer words leave their box, which " &
          "grows or wraps in every language (XIII.9), at `320 px` wide; got `37 px` past edge."]


  test "control of false language absent at one width is blind there, and stray one is finding":
    let
      once = %*{"control": [
        {"element": "p#spilling", "words": "a", "width": 861, "overflow": 90}]}
      blind = checkSpilled(once, ["p#spilling"], [861, 320], "control", "w")
    check blind.len == 1 and "Check is blind at `320 px`" in blind[0].message  # width skipped
    let wrapping = %*{"control": [
      {"element": "p#spilling", "words": "a", "width": 320, "overflow": 90},
      {"element": "p#wrapping", "words": "a", "width": 320, "overflow": 1}]}
    check checkSpilled(wrapping, ["p#spilling"], [320], "control", "w").len == 1  # wraps, yet read
    let none = checkSpilled(newJObject(), [], [320], "control", "w")
    check none.len == 1 and "proves nothing" in none[0].message  # vacuous control refused


  test "harness reads control of layout for layout alone, and of font faces for text alone":
    let pages = ["h/docket.html", "h/home.html"]
    check argumentsHarness(
      "f/written.json", "b/crowded.json", "b/clipped.json", "b/picked.json", "b/walked.json",
      "b/searched.json", "b/spilled.json", "h/control_render.html", [861, 320], pages,
      ["w/home.worded.html", "w/control_worded.html"], some("f/control.html"),
    ) == @[
      "f/written.json", "b/crowded.json", "b/clipped.json", "b/picked.json", "b/walked.json",
      "b/searched.json", "b/spilled.json", "--widths", "861,320", "--widths-picked", "861,320",
      "h/docket.html", "h/home.html", "--layout-only", "h/control_render.html", "--words-only",
      "w/home.worded.html", "--words-only", "w/control_worded.html", "--text-only",
      "f/control.html",
    ]  # each page read for both, control of layout never for text, so out of `written.json`
    check argumentsHarness(
      "f/written.json", "b/crowded.json", "b/clipped.json", "b/picked.json", "b/walked.json",
      "b/searched.json", "b/spilled.json", "h/control_render.html", [320], pages, [], none(string),
    ) == @[
      "f/written.json", "b/crowded.json", "b/clipped.json", "b/picked.json", "b/walked.json",
      "b/searched.json", "b/spilled.json", "--widths", "320", "--widths-picked", "320",
      "h/docket.html", "h/home.html", "--layout-only", "h/control_render.html",
    ]  # no control page of font faces, so `written.json` holds pages alone



suiteInProc "Internal: Driver":
  const
    driver = staticRead("../tools/build.nim")  ## Read dispatcher: header table, usage and packages.
    verbs = staticRead("../tools/verbs.nim")  ## Read program each verb compiling project code runs.

  func dispatched(source: string): seq[string] =
    ## Read verbs driver's dispatch answers to: quoted labels of `of` branches after case.
    let start = source.find("case paramStr(1)")
    for line in source[start..<source.len].splitLines:
      let s = line.strip
      if s.startsWith("of \""):
        result.add s[4..<s.find('"', 4)]

  func taught(source: string): seq[string] =
    ## Read verbs usage string teaches, between its angle brackets, across its literals.
    let
      start = source.find("USAGE =")
      text = source[start..<source.find("##", start)].multiReplace(("\" &", ""), ("\"", ""))
      joined = text.splitWhitespace.join
    joined[joined.find('<')+1..<joined.find('>')].split('|')

  func tabled(source: string): seq[string] =
    ## Read verbs header table rows, first cell of each row naming one.
    for line in source.splitLines:
      if not line.startsWith("##   | "): continue
      let cell = line[7..<line.find('|', 7)].strip
      if cell.len > 0 and cell != "Command" and not cell.startsWith("-"): result.add cell

  func imports(source: string): seq[string] =
    ## Read path each `import` or `from` statement of source names first, as written.
    for line in source.splitLines:
      let s = line.strip
      if s.startsWith("#"): continue
      for opener in ["import ", "from "]:
        let at = s.find(opener)
        if at < 0 or (at > 0 and not s[0..<at].endsWith(": ")): continue
        result.add s[at+opener.len .. ^1].split(' ')[0]

  func branched(source: string): Table[string, string] =
    ## Read body of each dispatch branch, keyed by verb, up to next branch or `else:`.
    var verb = ""
    for line in source[source.find("case paramStr(1)")..<source.len].splitLines:
      let s = line.strip
      if s == "else:": break
      if s.startsWith("of \""):
        verb = s[4..<s.find('"', 4)]
        result[verb] = s[s.find(':', 4+verb.len)+1 .. ^1]
      elif verb.len > 0:
        result[verb].add "\n" & s


  test "drive holds code to pin alone, and verb head alone reads library head":
    let
      start = verbs.find("proc drive() =")
      body = verbs[start..<verbs.find("\n\n\n", start)]
    check "checkoutChecked()" in body and "headChecked" notin body  # drive reads no head
    check "of \"head\": report(headChecked(commitPga()))" in verbs  # head's verdict, exit code


  test "dispatch answers to every verb usage and header teach, and no other":
    check dispatched(driver).sorted == taught(driver).sorted  # usage string
    check dispatched(driver).sorted == tabled(driver).sorted  # header table
    check "inspect" in dispatched(driver) and "bench" in dispatched(driver)  # README's verbs
    check "types" in dispatched(driver)  # what `koch check-types` runs over `package.json`


  test "dispatcher imports standard library alone, so type check compiles no project code":
    let imports = imports(driver)
    check imports.len > 0  # reader finds dispatcher's imports
    for path in imports:
      check path.startsWith("std/")  # CONTRIBUTOR.md, TypeScript and Node
    check imports(verbs).anyIt(it.startsWith("../src/"))  # reader sees project import


  test "dispatcher hands on every verb but types and system, and verbs answers each":
    let branches = branched(driver)
    var handed: seq[string]
    for verb, body in branches:
      if "delegated(" in body: handed.add verb
    check handed.sorted == dispatched(verbs).sorted  # each verb handed on is answered there
    check "types" notin handed and "system" notin handed  # neither compiles project code
    check "types()" in branches["drive"] and "browser()" in branches["drive"]  # readied first


  test "drive builds every page once, and renders each page it builds":
    let
      start = verbs.find("proc drive() =")
      body = verbs[start..<verbs.find("\n\n\n", start)]
    check body.count("pagesBuilt(") == 1  # one build serves digests and render alike
    check "pinnedChecked(pin, built)" in body  # digests of that build
    check "renderedChecked(built, font_faces)" in body  # render of that build
    check verbs.count("toDataUrl(") == 1 and "readFile(paths[index]).toDataUrl(" in verbs
      # font face is encoded once, as store gives it, for all pages
    check "(\"nodejs\"," in driver  # node that render runs under, declared


  test "dispatcher declares libbrotli1 exactly while pages ship woff2 font face":
    let is_woff2_shipped = FONT_FACES.anyIt(it.endsWith(".woff2"))
    check is_woff2_shipped  # Commit Mono ships as `woff2` at pin, so law below reads something
    check ("(\"libbrotli1\"," in driver) == is_woff2_shipped  # CONTRIBUTOR.md, Pages and assets


  test "render runs harness on command line render.nim builds, and judges layout files it writes":
    let
      start = verbs.find("proc renderedChecked(")
      body = verbs[start..<verbs.find("\n\n\n", start)]
    check "PATH_WRITTEN, PATH_CROWDED, PATH_CLIPPED, PATH_PICKED, PATH_WALKED, PATH_SEARCHED,\n" &
        "      PATH_SPILLED, path_control, widths, paths, paths_worded, control_font_faces," in body
      # arguments of `argumentsHarness`, held by `Internal: Render`
    check "widths = widthsNarrowest(text_shell)" in body  # widths come from shell pages ship
    check "checkCrowded(readDocument(PATH_CROWDED)" in body  # judge reads file harness writes
    check "readDocument(PATH_CLIPPED), clippedExpected(boxes), widths," in body
      # judge reads clipped file, held to control at each width harness read
    check "readDocument(PATH_PICKED), pickedExpected(picks), widthsPicked(widths)," in body
      # judge reads picked file, held to control at each width harness clicked
    check "readDocument(PATH_WALKED), walkedExpected(walks), widthsPicked(widths)," in body
      # judge reads walked file, held to control at each width harness tapped
    check "checkSearched(readDocument(PATH_SEARCHED), searchedExpected(rows), CONTROL," in body
      # judge reads searched file, held to rows of control
    check "cards, boxes, picks, walks, htmlWalker(compileScript(ENTRY_WALKER)), rows,\n" &
        "        compileScript(ENTRY_FIND)," in body
      # control runs style and script Progress page runs, and script Performance page runs
    check "readDocument(PATH_SPILLED), spilledExpected(messages), widths, CONTROL_WORDED," in body
      # judge reads messages outside their box, held to control of false language
    check "checkWritten(readDocument(PATH_WRITTEN)" in body  # and holds file it writes for koch


  test "drive builds false language beside its other work, and reads words no table holds":
    let
      start = verbs.find("proc drive() =")
      body = verbs[start..<verbs.find("\n\n\n", start)]

    func flags(source, name: string): string =
      ## Read flags of build under name, as source spells them.
      let first = source.find(name & " = [")
      source[first..<source.find('\n', first)]

    check body.find("startWorded()") < body.find("inspect()")  # it runs beside rest
    check "findings.add wordedChecked(process_worded)" in body  # its findings are findings
    for (name, flag) in {"FLAGS_WORDED": "words_long", "FLAGS_VERBS": "stackTrace:off"}:
      check flags(driver, name) == flags(verbs, name) and flag in flags(driver, name)  # twins agree


  test "drive holds acts of each counted page, and each such page has probes, counts and branch":
    let
      start = verbs.find("proc drive() =")
      body = verbs[start..<verbs.find("\n\n\n", start)]
      directory = currentSourcePath().parentDir
      guard = readFile(directory / "browser" / "guard_pages.nim")
      first = verbs.find("PAGES_COUNTED = [")
      names = verbs[first..<verbs.find(']', first)].split('"')
    check "processes_acts = startGuarded(built)" in body  # it counts pages of that build
    check "findings.add actsChecked(processes_acts)" in body  # its findings are findings
    check names.len == 7  # three names between quotes
    for index in countup(1, names.high, 2):
      let name = names[index]
      check fileExists(directory / "probes_" & name & ".nim")
      check fileExists(directory / "costs_" & name & ".nim")
      check "of \"" & name & "\": costs_" & name & ".COSTS" in guard  # each page takes own counts


  test "file that somebody keeps is whole, or its write raises on full disk":

    func countOpen(): int =
      ## Count files that this process holds open, as Linux lists them.
      {.cast(noSideEffect).}: toSeq(walkDir("/proc/self/fd")).len

    let path = getTempDir() / "pga_benchmark_kept_" & $getCurrentProcessId() & ".txt"
    for size in [1, 4095, 4096, 4097, 100_000]:  # about buffer of C library, 4,096 bytes
      let text = repeat('x', size)
      writeKept(path, text)
      check readFile(path) == text  # whole
      when defined(linux):
        let count_open = countOpen()
        expect IOError: writeKept("/dev/full", text)  # device that takes no byte, as full disk
        check countOpen() == count_open  # and file is closed, whichever step refused its text
    removeFile path
    when not defined(linux): skip()  # no such device there, so half of law stands untested


  test "each file that verb records, and each page that goes up, is written so full disk is told":
    const
      inspect = staticRead("../src/pga_benchmark/inspect.nim")
      openings_plain = [
        "BUILD / name & \".html\"", "path, hosted(page))\n      findings.add checkWorded",
        "PATH_WORDED,", "paths_worded[^1],", "path_control,",
      ]
        ## List opening of each plain write: pages to look at here, and files that verb reads next.
    var at = verbs.find("writeFile(")
    while at >= 0:
      let call = verbs[at+"writeFile(".len .. ^1].strip(trailing = false)
      check openings_plain.anyIt(call.startsWith(it))  # each other write tells full disk
      at = verbs.find("writeFile(", at + 1)
    check "copyFile(" notin verbs and "writeFile(" notin inspect  # these tell nobody either
    check "writeKept(path, hosted(page))" in verbs  # page that goes up


  test "header table names files verbs write":
    check "`baseline/runtime_<algebra>.json`" in driver  # what `bench` records
    check "`baseline/static_<algebra>.json`" in driver  # what `baseline` records
    check "| drive     | inspect, guard," in driver  # drive runs guard, not retired check
    check "`build/font-faces/written.json`" in driver  # what drive writes for `koch drive`
    check "`evaluations/<name>.json`" in driver  # what evaluate writes
    check "`pages/published.json`" in driver  # what published writes
