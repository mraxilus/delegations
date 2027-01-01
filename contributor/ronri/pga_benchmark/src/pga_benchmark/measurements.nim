## Measure time and counts of every catalogued measurand in every implementation, from one entry.
##   Each measurand becomes one timed loop over its pool, `ROUNDS` times. Median and minimum
##   nanoseconds per object are reported. Around every timed run, allocation counters are read
##   so any heap use shows as count. Every result is folded into one sink after timing
##   so nothing is optimised away. Pin's radius norm returns NaN where 𝐦 ∘ 𝐦 is negative, and
##   that is measured, not stated. So share of results carrying NaN is counted alongside.
##   Optional result folds its value, and none folds nothing and counts as no NaN.
##     So change whose operation returns `Option` builds and times in bench, as pin's operations do.
##   Operands are aliases into pools (template, never `let`). So loop reads pool element and
##   writes result element: what moves is operation's own traffic.
##   Result elements start uninitialised (`noinit`). Array filled with zeros would let C compiler
##     drop each zero store that inlined operation repeats. So it would time fewer stores than
##     any caller pays.
##   Result of three floats or fewer returns by value, and loop binds it before storing it.
##     Stored straight, under Nim 2.3.1 it passed through temporary that call site zero-filled.
##     Fill ran out of line in large function, about 11 ns per object. Nim 2.4.0 stores it in
##     place. Binding holds loop free of that fill under either. Suite `Internal: Inspector`
##     holds it.
##   Each measurand times in procedure of its own per implementation, as caller's function
##     would call it. In one function holding every loop, error check follows each call. From
##     second measurand on, it drains compiler's estimate of reaching code below it to zero.
##     Code estimated cold is optimised for size. So library's loops stay scalar while
##     straight-line forms still vectorise. Suite `Internal: Inspector` holds it.
##   Results start half page past start of page, and pools at start of one (`Results`). Place of
##     results on stack moved each run, and moved time of identical code by up to one fifth.
##   Each round counts cycles, by clock read beside it (`clock.nim`). So step of clock moves no
##     time.
##   Loop over one pool has twin in `batches.nim`, which tallier times. Fix to one is finished only
##     when both are checked (Article II.9).
##
##   Instrument gates: allocation counts are live only under `-d:nimAllocStats`.
##     `isAllocationMeasured` says so, since counter reading zero means nothing otherwise
##     (Article VII.4). Driver runs plain build for timings and instrumented one for counts.
##   Dense form runs beside library on general measurand, from same pools, and never on typed
##     one. Reference runs on typed measurand alone.
##     Dense forms read tables by name at pin, and change may rename them.
##     So build under `-d:pga_benchmark.has_forms_dense=false` neither imports nor times them.
##     Evaluation builds so.
##
##   Cost: measurements arrays hold one entry per measurand per implementation; sink is float.
##   Cost: pairing element i with element (7i + 3) mod OBJECTS costs integer ops in both.

{.experimental: "strictFuncs".}

import std/[algorithm, macros, math, monotimes, options, strutils, times]

# Typed references name objects that P09, `object-names`, names in `pga`; reference wins.
import pga except Circle, Dipole, Flector, Line, LineFlat, Motor, Plane, PlaneFlat, Point,
  PointFlat, PointRound, Sphere

import ./[catalogue, clock, kinds, pools, widening]


const HAS_FORMS_DENSE* {.booldefine: "pga_benchmark.has_forms_dense".} = true
  ## Tell whether build emits and times dense forms; evaluation compares library with pin alone.

when HAS_FORMS_DENSE: import ./dense


type  # Define measurement of one measurand, and implementation it belongs to.
  Implementation* {.pure.} = enum  ## Define which implementation measurement belongs to.
    Library, Reference, Dense
  Measurement* = object  ## Define measurements of one measurand in one implementation.
    is_measured*: bool
      ## Tell whether implementation has expression; false where it has none.
      ##   Reference has none on general measurand, and dense form has none on typed one.
    ns_median*, ns_min*: float
      ## Hold nanoseconds per object at `CLOCK_TIMES`, median and minimum over rounds.
    clock*: float  ## Hold median clock that its rounds ran at, in cycles per nanosecond.
    allocations*: int
      ## Count heap allocations over every round; meaningful only when instrument is live.
    share_nan*: float  ## Hold share of results carrying NaN in any component.


var  # Hold measurements and fold of results, mutable since bench fills them as it runs.
  MEASUREMENTS*: array[Implementation, array[CATALOGUE.len, Measurement]]
    ## Hold measurements of every measurand, filled by `measureCatalogue`.
  SINK*: float  ## Fold every result in, printed so no result is dead.


func isAllocationMeasured*(): bool =
  ## Decide whether allocation counters are live in this build.
  defined(nimAllocStats)


func countAllocations*(stats: AllocStats): int =
  ## Read allocation count out of counter difference.
  ##   `AllocStats` exports its fields to nobody and only `-` and default `$`. So count is
  ##   read back from its rendering, `(allocCount: N, deallocCount: M)`. Tool it, after
  ##   timing, never on hot path.
  let
    text = $stats
    start = text.find("allocCount: ") + "allocCount: ".len
    stop = text.find(',', start)
  parseInt(text[start..<stop])



#[ Folding ]#

func fold*(x: float): float {.inline.} =
  ## Fold scalar into sink.
  x

func fold*(x: Antiscalar): float {.inline.} =
  ## Fold antiscalar into sink.
  float(x)

func fold*[B: static Bases](m: MultivectorOf[B]): float =
  ## Fold every component multivector holds into sink, full or partial alike.
  for b in B: result += m[b]

func fold*[T: object](x: T): float =
  ## Fold every field of typed object into sink, recursively; optional result folds its value.
  ##   None folds nothing. Branch rather than overload, so build of pin numbers its symbols as
  ##     its baselines were timed on.
  when T is Option:
    if x.isSome: fold(x.get) else: 0.0
  else:
    for _, value in x.fieldPairs: result += fold(value)

func isAnyNan*(x: float): bool {.inline.} =
  ## Decide whether scalar is NaN.
  x.isNaN

func isAnyNan*(x: Antiscalar): bool {.inline.} =
  ## Decide whether antiscalar is NaN.
  float(x).isNaN

func isAnyNan*[B: static Bases](m: MultivectorOf[B]): bool =
  ## Decide whether any component multivector holds is NaN, full or partial alike.
  for b in B:
    if m[b].isNaN: return true

func isAnyNan*[T: object](x: T): bool =
  ## Decide whether any field of typed object is NaN, recursively; optional result reads its value.
  ##   None marks absence, and is never NaN.
  when T is Option:
    x.isSome and isAnyNan(x.get)
  else:
    for _, value in x.fieldPairs:
      if isAnyNan(value): return true



#[ Timing ]#

func summarise*(rounds: openArray[float], objects: int): tuple[median, minimum: float] =
  ## Read median and minimum nanoseconds per object over rounds.
  var sorted = @rounds
  sorted.sort
  let
    middle = sorted.len div 2
    median = if sorted.len mod 2 == 1: sorted[middle]
      else: (sorted[middle-1] + sorted[middle]) / 2.0
  (median: median / float(objects), minimum: sorted[0] / float(objects))


template timeRounds(rounds, clocks: var array[ROUNDS, float], loop: untyped) =
  ## Run loop `ROUNDS` times, recording nanoseconds of each at `CLOCK_TIMES`, and its clock.
  ##   Clock is read before and after each round, and higher reading stands. Interrupt makes one
  ##     reading low, and low clock would make round read short, as minimum over rounds keeps.
  var clock_before = readClock()
  for r in 0..<ROUNDS:
    let started = getMonoTime()
    loop
    let
      ns = float((getMonoTime() - started).inNanoseconds)
      clock_after = readClock()
    clocks[r] = max(clock_before, clock_after)
    rounds[r] = ns.nsSteady(clocks[r])
    clock_before = clock_after


macro defineMeasurand(
  index: static int, implementation: static Implementation, measurand: static Measurand
): untyped =
  ## Define timed run of one measurand in one implementation.
  ##   Result lands in `MEASUREMENTS[implementation][index]`.
  let expression =
    case implementation
    of Implementation.Library: measurand.expression
    of Implementation.Reference: measurand.reference
    of Implementation.Dense:
      if not HAS_FORMS_DENSE or measurand.reference.len > 0: ""
      elif measurand.arity == 2: measurand.nameDense & "(m, n)"
      else: measurand.nameDense & "(m)"
  if expression.len == 0:
    let implementation_literal = newCall(ident"Implementation", newLit(ord(implementation)))
    return quote do:
      MEASUREMENTS[`implementation_literal`][`index`] = Measurement(is_measured: false)
  let
    body = parseExpr(expression)
    (m, n) = (ident"m", ident"n")  # plain idents, so expression binds them
    implementation_literal = newCall(ident"Implementation", newLit(ord(implementation)))
    pool_m = parseExpr(
      if implementation == Implementation.Reference: namePoolReference(measurand.operands[0])
      else: namePoolLibrary(measurand.operands[0], measurand.grade, 0 in measurand.typed),
    )
    pool_n = parseExpr(
      if implementation == Implementation.Reference: namePoolReference(measurand.operands[1])
      else: namePoolLibrary(measurand.operands[1], measurand.grade, 1 in measurand.typed),
    )
  quote do:
    block:
      var
        results {.noinit.}: Results[typeof(block:
          let
            `m` {.used.} = `pool_m`[0]  # Read by `body`.
            `n` {.used.} = `pool_n`[0]  # Read by `body` of binary measurand; unary leaves it.
          `body`)]
        rounds, clocks: array[ROUNDS, float]
      let statistics_before = getAllocStats()
      # Hot path, per pool element: index and pool reads constant.
      #   Work is linear in `OBJECTS` times `ROUNDS`.
      #   Nothing allocates but `body`, and `allocations` counts what it does.
      timeRounds(rounds, clocks):
        for i in 0..<OBJECTS:
          let j = (i * 7 + 3) mod OBJECTS
          template `m`(): untyped {.used.} = `pool_m`[i]  # Read by `body`.
          template `n`(): untyped {.used.} = `pool_n`[j]  # Read by binary `body`; unary leaves it.
          when typeof(results.elements[0]) is object and
              sizeof(results.elements[0]) <= 3 * sizeof(float):
            # Result returned by value: bind first, so call site fills no temporary.
            let value = `body`
            results.elements[i] = value
          else:
            results.elements[i] = `body`
      let statistics_after = getAllocStats()
      var count_nan = 0
      for i in 0..<OBJECTS:
        if isAnyNan(results.elements[i]): inc count_nan
        else: SINK += fold(results.elements[i])
      let (median, minimum) = summarise(rounds, OBJECTS)
      MEASUREMENTS[`implementation_literal`][`index`] = Measurement(
        is_measured: true,
        ns_median: median,
        ns_min: minimum,
        clock: summarise(clocks, 1).median,
        allocations: countAllocations(statistics_after - statistics_before),
        share_nan: float(count_nan) / float(OBJECTS),
      )


macro defineCatalogue(): untyped =
  ## Define one procedure per measurand per implementation, then `measureCatalogue` calling each.
  ##   Calls follow catalogue order, and implementations of one measurand run back to back. So
  ##   machine drift lands on each alike.
  result = newStmtList()
  let calls = newStmtList()
  for index in 0..<CATALOGUE.len:
    for implementation in Implementation:
      let
        name = ident("measure" & $index & $implementation)
        timed = newCall(
          bindSym"defineMeasurand",
          newLit(index),
          newCall(ident"Implementation", newLit(ord(implementation))),
          newTree(nnkBracketExpr, ident"CATALOGUE", newLit(index)),
        )
      result.add quote do:
        proc `name`() {.noinline.} =
          `timed`
      calls.add newCall(name)
  result.add quote do:
    proc measureCatalogue*() =
      ## Measure time and counts of every measurand in every implementation; pools must be
      ##   filled first.
      ##   First recorded round warms caches; median over rounds discounts it, minimum shows
      ##   warmed cost.
      `calls`


defineCatalogue()
