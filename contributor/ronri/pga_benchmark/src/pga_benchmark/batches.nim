## Measure every measurand again, through tallier: `batches <output.json>`.
##   Tallier is profiler of this repository. It is dependency, since what it does is no subject
##     here, and one clock and one set of counters then serve every project (Article II.8).
##   Verb `batches` holds its figures to those of this project, so reader knows where one can
##     stand for other. It compiles this once with `-d:release` for times. It compiles it again
##     with `-d:useMalloc` for counts, since tallier counts every block under that flag alone.
##     `-d:nimAllocStats` leaves out blocks that grow.
##   Each measurand has routine that runs one round over its pool: loop of `measurements.nim`,
##     copied here.
##     Copy keeps tallier out of C that baselines of `bench` were timed on. Fix to one is finished
##       only when both are checked (Article II.9).
##   Each such routine is kept apart, and it alone calls its expression.
##     Where second routine calls same operator, gcc can keep operator out of both. At rga4d round
##       of `projectOrthogonal` then took 1.59 times as long (2026-12-25).
##   Batch calls that routine and does nothing else, so clock takes in no work of its loop.
##     Loop that also chose operands took 7 ns more per call at rga4d. Compiler had judged it
##       cold, and divided twice there (2026-12-25).
##
##   Core rests before batches of each measurand, and clock is read after each one. Time is given
##     at `CLOCK_TIMES`, as `bench` gives each (`clock.nim`).
##
##   Each batch bears name of its measurand, so its figure takes no batch of another.
##     Tallier keeps newest 64 batches of any name, so each figure is read before next measurand.
##     Cost: enum of names, which macro lists beside routines, and row per name in each reading.
##       At cga5d program then holds 33 MiB, where one name for all held 13 MiB (2026-12-25).

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import std/[json, macros, options, os, strutils]

# Typed references name objects that P09, `object-names`, names in `pga`; reference wins.
import pga except Circle, Dipole, Flector, Line, LineFlat, Motor, Plane, PlaneFlat, Point,
  PointFlat, PointRound, Sphere
import tallier
import tallier/probes

import ./[catalogue, clock, kinds, pools, report]
when defined(testing): from ./measurements import fold, isAnyNan


const  # Name algebra, count batches, and tell what this build is for.
  NAME_ALGEBRA = (if IS_CONFORMAL: "cga" else: "rga") & $DIMENSIONS & "d"
    ## Name algebra this build measures, as `bench` does.
  BATCHES = 21
    ## Count batches of each measurand; odd, so median is one of them.
    ##   Driver runs all of them `RUNS_BENCH` times, and time is least of those medians
    ##     (`guard.nim`). Count is chosen by hand, and none was measured against others.
  IS_COUNTING = defined(useMalloc)  ## Tell whether build counts; else it times.


when defined(testing):
  var SUM_ROUND: float
    ## Hold sum of results of last round, which suite holds to that of twin in `measurements.nim`.



#[ Rounds ]#

proc keep[T](results: var T) {.apart.} =
  ## Take results out of sight of compiler, so it drops no round.
  ##   Build under test sums them too, as `bench` does, and no other build pays for that.
  when defined(testing):
    SUM_ROUND = 0.0
    for value in results:
      if not isAnyNan(value): SUM_ROUND += fold(value)


macro defineRounds(): untyped =
  ## Define routine of one round per measurand, `Round` that names each, and lookup of both.
  ##   Name of each round reads as identifier of its measurand, as documents spell it.
  result = newStmtList()
  let
    listed = nnkBracket.newTree()
    named = nnkEnumTy.newTree(newEmptyNode())
  for index in 0..<CATALOGUE.len:
    let
      measurand = CATALOGUE[index]
      name = ident("round" & $index)
      body = parseExpr(measurand.expression)
      (m, n) = (ident"m", ident"n")  # Plain idents, so expression binds them.
      pool_m = parseExpr(
        namePoolLibrary(measurand.operands[0], measurand.grade, 0 in measurand.typed))
      pool_n = parseExpr(
        namePoolLibrary(measurand.operands[1], measurand.grade, 1 in measurand.typed))
    listed.add name
    named.add nnkEnumFieldDef.newTree(ident("Round" & $index), newLit(measurand.id))
    result.add quote do:
      proc `name`() {.apart.} =
        ## Apply expression to each object of pool once.
        var results {.noinit.}: Results[typeof(block:
          let
            `m` {.used.} = `pool_m`[0]  # Read by `body`.
            `n` {.used.} = `pool_n`[0]  # Read by `body` of binary measurand; unary leaves it.
          `body`)]
        for i in 0..<OBJECTS:
          let j = (i * 7 + 3) mod OBJECTS
          template `m`(): untyped {.used.} = `pool_m`[i]  # Read by `body`.
          template `n`(): untyped {.used.} = `pool_n`[j]  # Read by binary `body`; unary leaves it.
          when typeof(results.elements[0]) is object and
              sizeof(results.elements[0]) <= 3 * sizeof(float):
            let value = `body`  # Bound first, so call site fills no temporary.
            results.elements[i] = value
          else:
            results.elements[i] = `body`
        keep(results.elements)
  let (round, lut) = (ident"Round", ident"LUT_ROUTINE_BY_ROUND")
  result.add quote do:
    type `round` {.pure.} = `named`  ## Define name of each round, in order of catalogue.
    const `lut`: array[`round`, proc () {.nimcall.}] = `listed`  ## Give routine of each round.


defineRounds()


var  # Hold tally and text of control, mutable since both change as program runs.
  TALLY_ROUNDS: Tally[Round]
  TEXT: string  ## Hold text control writes, where compiler cannot drop it.



#[ Figures ]#

proc runBatches(round: Round): array[BATCHES, float] =
  ## Take batches of round once core has rested, and read clock after each one.
  restClock()
  for clock in result.mitems:
    TALLY_ROUNDS.batch(round, ROUNDS): LUT_ROUTINE_BY_ROUND[round]()
    clock = readClock()


proc nodeFigure(round: Round, measure: Measure): JsonNode =
  ## Read median of measure over batches of round, `null` where tallier took none.
  let figure = TALLY_ROUNDS.median(Unit.Call, round, measure)
  if figure.isSome: %figure.get else: newJNull()


proc nodeMeasurand(
  round: Round; is_counting: bool; clocks: openArray[float] = [CLOCK_TIMES]
): JsonNode =
  ## Read measurand of round: nanoseconds per object, or counts of one whole batch.
  ##   Time ran at median of clocks given, and reads as time at `CLOCK_TIMES`.
  if not is_counting:
    let ms = TALLY_ROUNDS.median(Unit.Call, round, Measure.Time).get
    return %*{"ns_median": nsSteady(ms * 1e6, clocks.median) / float(ROUNDS * OBJECTS)}
  %*{
    "copies": nodeFigure(round, Measure.Copies),
    "fills": nodeFigure(round, Measure.Fills),
    "blocks": nodeFigure(round, Measure.Allocations),
  }


proc isCountingProved(): bool =
  ## Prove each counter moves, so zero below means none and no idle counter.
  TALLY_ROUNDS.batch(1): TEXT = $POOL_GENERAL[0]
  let reading = TALLY_ROUNDS.reading(Unit.Call).get
  for measure in [Measure.Copies, Measure.Fills, Measure.Allocations]:
    if reading.whole[measure].get(0.0) <= 0.0: return false
  TEXT.len > 0


proc main(): int =
  ## Fill pools, take batches of every measurand, write JSON to path given.
  if paramCount() != 1:
    stderr.write "Usage: batches <output.json>\n"
    return 2
  fillPools(0)
  TALLY_ROUNDS.start(is_counting = IS_COUNTING)
  if IS_COUNTING and not isCountingProved():
    stderr.write "Counter of tallier inert under -d:useMalloc; refusing to report.\n"
    return 1
  var measurands = newJObject()
  for round in Round: measurands[$round] = nodeMeasurand(round, IS_COUNTING, runBatches(round))
  TALLY_ROUNDS.stop()
  var written = document(
    "batches",
    nodeAlgebra(NAME_ALGEBRA, DIMENSIONS, IS_CONFORMAL, SIZE_MULTIVECTOR),
    takenNow(),
  )
  written["taken"]["batches"] = %BATCHES
  written["taken"]["rounds"] = %ROUNDS
  written["taken"]["objects"] = %OBJECTS
  written["taken"]["clock"] = %CLOCK_TIMES
  written["measurands"] = measurands
  writeFile(paramStr(1), pretty(written) & "\n")
  echo "algebra ", NAME_ALGEBRA, " measurands ", measurands.len, " batches ", BATCHES,
    (if IS_COUNTING: " counted" else: " timed")
  0


when isMainModule:
  quit main()
