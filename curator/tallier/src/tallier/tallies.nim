## Measure each stage of program, and close stages into readings, while somebody reads.
##   Importer names its stages in enum of its own, and holds one `Tally` over it.
##     Second cut of same time is second `Tally`, as two sides of one boundary are.
##   Stopped, each routine here asks one flag and returns, so tally stays built in (STYLE.md §3).
##
##   Every figure is difference of two reads of running counts.
##     Stage opens with one read and closes with one, and unit does same over all stages.
##     Unit that opens or closes inside stage splits stage there first (`split`).
##       So each reading sums whole: its own amounts of each stage, and rest that none holds.
##     Rejected: stage charged where it closes alone, whose act then held more than it took.
##   Stage inside itself adds nothing to its whole, since outer one holds that time already.
##
##   Hot path is `enter` and `leave`: each reads counts and clock once, and allocates nothing.
##     Its cost stands in `Instrument.ms_stage`, so reader can tell it from cost of program.
##       Panel that timed each of 5,038 objects added 5 ms to frame it timed (#743).
##   Counts slow what they count, and pages most: 100,000 small copies took 6.2 ms, and 20.8 ms
##       counted, in Chromium. So reader that wants times as they are asks for times alone.
##   All storage is made at start, for importer that never starts tally to pay none.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options

import ./[clocks, counters, measures, readings]


const  #  Bound what tally holds.
  READINGS* {.define: "tallier.readings".} = 480
    ## Bound frames kept: 4 s at 120 frames in second.
    ##   Curve over 17 s asks for 2,040, at 208 bytes for each stage of each frame.
  READINGS_OTHER = 64  ## Bound acts, runs and batches kept, each.
  DEPTH_MAX = 64  ## Bound stages open at once; deeper one counts, and its time stays outside.
  SPANS_MAX = 8  ## Bound units open at once: one frame, one run, one batch, and acts.
  MEASURES = ord(Measure.high) + 1
  LEVEL = 2 * MEASURES + 1  ## Count cells of one open stage: at entry, held by others, start.
  PAIRS_CALIBRATED = 1024  ## Count stages opened between two reads, as cost of one is taken.
  ROUNDS_WARM = 4  ## Count rounds before first read, since engine of page runs new code slowly.
  ROUNDS_CALIBRATED = 16  ## Bound rounds read, since stopped clock never shows cost.

static:
  doAssert READINGS in 2..100_000,
    "Ring keeps 2 to 100,000 frames; got `" & $READINGS & "`."


type  #  Define tally, and unit that it has open.
  Key = distinct int  ## Define name of unit that can be open: unit alone, or act by its stage.

  Span = object  ## Define one unit that is open.
    is_open: bool
    key: Key

  Tally*[S: enum] = object  ## Define what importer holds: stages open, their sums, and readings.
    is_measuring: bool
    is_counting: bool  ## Tell whether counts are taken beside times.
    count_starts: int  ## Count starts, so loop of earlier start can tell that it is late.
    instrument: Instrument
    ms_limit: float  ## Bound call past which it counts as over.
    ms_left: float  ## Hold clock as last stage closed.
    now: Amounts  ## Hold counts and clock, as last read.
    depth: int
    depth_lost: int  ## Count stages open past `DEPTH_MAX`.
    stages: array[DEPTH_MAX, int]  ## Hold ordinal of each open stage.
    levels: seq[float]  ## Hold `LEVEL` cells for each open stage.
    totals: seq[float]  ## Hold running row of each stage since start.
    spans: array[SPANS_MAX, Span]
    openings: seq[float]  ## Hold cells of reading for each span, as it opened.
    rings: array[Unit, Ring[S]]



#[ Stages ]#

proc read(tally: var Tally, is_opening: bool) =
  ## Read counts and clock; clock last as stage opens and first as it closes.
  ##   So work of tallier itself falls outside of stage that it opens or closes.
  if not is_opening: tally.now[Measure.Time] = nowMilliseconds()
  if tally.is_counting: readCounts(tally.now)
  if is_opening: tally.now[Measure.Time] = nowMilliseconds()


func isOuter(tally: Tally, level: int): bool =
  ## Tell whether no level below holds same stage.
  for below in 0..<level:
    if tally.stages[below] == tally.stages[level]: return false
  true


func charge(tally: var Tally, level: int) =
  ## Add what stage took since its last charge to its sums, and to what outer level holds.
  let
    at = level * LEVEL
    row = tally.stages[level] * COLUMNS
    is_outer = tally.isOuter(level)
  tally.totals[row+COLUMN_CHARGES] += 1.0
  for measure in 0..<MEASURES:
    let amount = tally.now[Measure(measure)] - tally.levels[at+measure]
    tally.totals[row+COLUMN_OWN+measure] += amount - tally.levels[at+MEASURES+measure]
    if is_outer: tally.totals[row+COLUMN_WHOLE+measure] += amount
    if level > 0: tally.levels[at-LEVEL+MEASURES+measure] += amount
    tally.levels[at+measure] = tally.now[Measure(measure)]
    tally.levels[at+MEASURES+measure] = 0.0


func split(tally: var Tally) =
  ## Charge each open stage up to now, innermost first, so unit can open or close here.
  for level in countdown(tally.depth - 1, 0): tally.charge(level)


proc entered[S](tally: var Tally[S], stage: S) =
  ## Open stage on top of those open.
  tally.totals[ord(stage)*COLUMNS+COLUMN_CALLS] += 1.0
  if tally.depth == DEPTH_MAX:
    inc tally.depth_lost
    return
  let at = tally.depth * LEVEL
  tally.stages[tally.depth] = ord(stage)
  for measure in 0..<MEASURES: tally.levels[at+MEASURES+measure] = 0.0
  tally.read(is_opening = true)
  for measure in 0..<MEASURES: tally.levels[at+measure] = tally.now[Measure(measure)]
  tally.levels[at+LEVEL-1] = tally.now[Measure.Time]
  inc tally.depth


proc left[S](tally: var Tally[S], stage: S) =
  ## Close stage, and each one left open on top of it.
  ##   Stage that was open before start is not among them, so it closes nothing.
  if tally.depth_lost > 0:
    dec tally.depth_lost
    return
  var level = tally.depth - 1
  while level >= 0 and tally.stages[level] != ord(stage): dec level
  if level < 0: return
  tally.read(is_opening = false)
  while tally.depth > level:
    let
      top = tally.depth - 1
      column = tally.stages[top] * COLUMNS
      ms = tally.now[Measure.Time] - tally.levels[top*LEVEL+LEVEL-1]
    tally.charge(top)
    if ms > tally.ms_limit: tally.totals[column+COLUMN_OVER] += 1.0
    for index in 0..<SPANS_MAX:  # Item of `for` over spans would copy each one on JS.
      if not tally.spans[index].is_open: continue
      let cell = index * stride(S) + HEADS + column + COLUMN_LONGEST
      tally.openings[cell] = max(tally.openings[cell], ms)
    dec tally.depth
  tally.ms_left = tally.now[Measure.Time]


proc enter*[S](tally: var Tally[S], stage: S) =
  ## Open stage by hand, where its end stands in other routine; else take `stage`.
  if tally.is_measuring: quietly: tally.entered(stage)


proc leave*[S](tally: var Tally[S], stage: S) =
  ## Close stage that `enter` opened, and each one left open inside it.
  if tally.is_measuring: quietly: tally.left(stage)


template stage*[S](tally: var Tally[S], name: S, body: untyped): untyped =
  ## Run body as stage of that name, and give its value where it has one.
  ##   Body runs either way, so measured path and other one cannot differ.
  ##   Stage closes where body returns, breaks or raises too.
  tally.enter(name)
  try: body
  finally: tally.leave(name)


func count*[S](tally: var Tally[S], stage: S, calls = 1) =
  ## Add to calls of stage with no read of clock, as for objects walked or picks made.
  ##   It writes its parameter alone, so pure routine that takes tally can call it.
  if tally.is_measuring: tally.totals[ord(stage)*COLUMNS+COLUMN_CALLS] += float(calls)



#[ Units ]#

const UNITS = ord(Unit.high) + 1  ## Count units, past which each key names act.


func `==`(a, b: Key): bool {.borrow.}
  ## Compare keys.


func toKey(unit: Unit): Key = Key(ord(unit))
  ## Name unit that has no name of its own.


func toKey[S: enum](act: S): Key = Key(UNITS + ord(act))
  ## Name act by its stage.


func unit(key: Key): Unit = (if int(key) < UNITS: Unit(int(key)) else: Unit.Act)
  ## Get unit that key names.


func findSpan(tally: Tally, key: Key): int =
  ## Locate open unit, -1 where it is not open.
  template span: untyped = tally.spans[index]
    ## Alias unit asked about, since item of `for` over spans would copy each one on JS.
  for index in 0..<SPANS_MAX:
    if span.is_open and span.key == key: return index
  -1


func open[S](tally: var Tally[S], key: Key) =
  ## Open unit at counts as last read; ninth unit at once is dropped.
  for index in 0..<SPANS_MAX:
    if tally.spans[index].is_open: continue
    tally.spans[index].is_open = true
    tally.spans[index].key = key
    let at = index * stride(S)
    tally.openings[at+HEAD_BROWSER] = ABSENT
    for measure in Measure: tally.openings[at+HEAD_WHOLE+ord(measure)] = tally.now[measure]
    for cell in 0..<tally.totals.len:
      let is_longest = cell mod COLUMNS == COLUMN_LONGEST
      tally.openings[at+HEADS+cell] = if is_longest: 0.0 else: tally.totals[cell]
    return


func close[S](tally: var Tally[S]; index, calls: int) =
  ## Close open unit at counts as last read, and keep its reading.
  let key = tally.spans[index].key
  template ring: untyped = tally.rings[key.unit]
    ## Alias ring that keeps unit that closes.
  let
    at = index * stride(S)
    number = ring.count
    to = ring.push
  ring.put(to + HEAD_ACT, if int(key) < UNITS: ABSENT else: float(int(key) - UNITS))
  ring.put(to + HEAD_NUMBER, float(number))
  ring.put(to + HEAD_CALLS, float(calls))
  ring.put(to + HEAD_START, tally.openings[at+HEAD_WHOLE+ord(Measure.Time)])
  ring.put(to + HEAD_BROWSER, tally.openings[at+HEAD_BROWSER])
  ring.put(to + HEAD_TASK, ABSENT)
  for measure in Measure:
    let cell = HEAD_WHOLE + ord(measure)
    ring.put(to + cell, tally.now[measure] - tally.openings[at+cell])
  for cell in 0..<tally.totals.len:
    let
      is_longest = cell mod COLUMNS == COLUMN_LONGEST
      opened = tally.openings[at+HEADS+cell]
    ring.put(to + HEADS + cell, if is_longest: opened else: tally.totals[cell] - opened)
  tally.spans[index].is_open = false


proc beginUnit[S](tally: var Tally[S], key: Key) =
  ## Split stages and open unit, in place of same one where it stands open.
  let index = tally.findSpan(key)
  if index >= 0: tally.spans[index].is_open = false
  tally.read(is_opening = true)
  tally.split
  tally.open(key)


proc finishUnit[S](tally: var Tally[S], key: Key, calls = 1) =
  ## Split stages and close unit, where it stands open.
  let index = tally.findSpan(key)
  if index < 0: return
  tally.read(is_opening = false)
  tally.split
  tally.close(index, calls)


proc frame*[S](tally: var Tally[S]) =
  ## Close last frame and open next one, as first act of each frame.
  if not tally.is_measuring: return
  quietly:
    tally.read(is_opening = true)
    tally.split
    let index = tally.findSpan(Unit.Frame.toKey)
    if index >= 0: tally.close(index, 1)
    tally.open(Unit.Frame.toKey)


proc skipFrame*[S](tally: var Tally[S]) =
  ## Open next frame, and keep no reading of last one, as where page was hidden through it.
  if not tally.is_measuring: return
  quietly: tally.beginUnit(Unit.Frame.toKey)


proc begin*[S](tally: var Tally[S], act: S) =
  ## Open act whose result stands later, as load that ends some frames on; else take `act`.
  if tally.is_measuring: quietly: tally.beginUnit(act.toKey)


proc finish*[S](tally: var Tally[S], act: S) =
  ## Close act that `begin` opened, once its result stands.
  if tally.is_measuring: quietly: tally.finishUnit(act.toKey)


template act*[S](tally: var Tally[S], name: S, body: untyped): untyped =
  ## Run body as act of that name, and as stage of it, so frame around it names it too.
  tally.begin(name)
  tally.enter(name)
  try: body
  finally:
    tally.leave(name)
    tally.finish(name)


proc beginNameless*[S](tally: var Tally[S], unit: Unit) =
  ## Open run or batch, for templates below.
  if tally.is_measuring: quietly: tally.beginUnit(unit.toKey)


proc finishNameless*[S](tally: var Tally[S], unit: Unit, calls: int) =
  ## Close run or batch, for templates below.
  if tally.is_measuring: quietly: tally.finishUnit(unit.toKey, calls)


template run*[S](tally: var Tally[S], body: untyped): untyped =
  ## Run body as one run of program, or of one of its commands.
  tally.beginNameless(Unit.Run)
  try: body
  finally: tally.finishNameless(Unit.Run, 1)


template batch*[S](tally: var Tally[S], count: int, body: untyped) =
  ## Run body so many times as one batch, since clock cannot read one call.
  ##   Body must call routine that compiler cannot see through, else it may drop or join calls.
  let calls = count
  tally.beginNameless(Unit.Call)
  for _ in 1..calls: body
  tally.finishNameless(Unit.Call, calls)



#[ Page ]#

func numberFrame*(tally: Tally): int = tally.rings[Unit.Frame].count
  ## Count frames closed since start, so also number of frame that is open.


func countStarts*(tally: Tally): int = tally.count_starts
  ## Count starts, so loop that earlier start began can tell that it is late.


proc browserTook*[S](tally: var Tally[S]; number: int; ms_posted: float) =
  ## Give frame of that number what browser took since message was posted in it.
  ##   Counts from posting, or from last stage that closed, whichever came later.
  ##   Frame may have closed since; its end then bounds share, so no later frame counts in it.
  if not tally.is_measuring: return
  quietly:
    let
      ms_from = max(ms_posted, tally.ms_left)
      ms_now = nowMilliseconds()
      age = tally.numberFrame - 1 - number
      index = tally.findSpan(Unit.Frame.toKey)
    if age < 0 and index >= 0:
      tally.openings[index*stride(S)+HEAD_BROWSER] = max(0.0, ms_now - ms_from)
    elif age in 0..<tally.rings[Unit.Frame].len:
      let ms_end = min(ms_now, tally.rings[Unit.Frame].closed(age))
      tally.rings[Unit.Frame].putHead(age, HEAD_BROWSER, max(0.0, ms_end - ms_posted))


proc taskTook*[S](tally: var Tally[S], name: string; ms_start, ms: float): bool {.discardable.} =
  ## Give frame that script ran in its name and time, and tell whether that frame has closed.
  ##   Longest script stands, and one that engine names stands before any nameless one.
  ##   Named script that runs past end of its frame is callback that closes it, so it is left out.
  ##     Nameless task may hold whole frame, so it is cut at that end instead.
  template ring: untyped = tally.rings[Unit.Frame]
    ## Alias ring of frames.
  if not tally.is_measuring: return true
  if ring.len == 0 or ms_start >= ring.closed(0): return false
  for age in 0..<ring.len:
    if ms_start < ring.opened(age): continue
    let
      ms_room = ring.closed(age) - ms_start
      held = ring.cell(age, HEAD_TASK)
      is_held_named = ring.name(age).len > 0
    if ms_room < 0.0 or (name.len > 0 and ms > ms_room): return true
    if held == held:  # Holds script already, since NaN equals nothing.
      if is_held_named and name.len == 0: return true
      if is_held_named == (name.len > 0) and held >= min(ms, ms_room): return true
    ring.putHead(age, HEAD_TASK, min(ms, ms_room))
    ring.putName(age, name)
    return true
  true



#[ Reader ]#

func isMeasuring*(tally: Tally): bool = tally.is_measuring
  ## Tell whether tally measures.


func instrument*(tally: Tally): Instrument = tally.instrument
  ## Get what tally can take in this program, as last start found it.


func len*(tally: Tally, unit: Unit): int = tally.rings[unit].len
  ## Count readings of unit that tally keeps.


template reading*[S](tally: Tally[S], unit: Unit, age = 0): Option[Reading[S]] =
  ## Get one reading by age, newest by default, none where none is so old.
  quiet(tally.rings[unit].reading(unit, age))


template slowest*[S](tally: Tally[S], unit: Unit): Option[Reading[S]] =
  ## Get reading that took longest, none where there is none.
  quiet(tally.rings[unit].reading(unit, tally.rings[unit].slowest))


func milliseconds*(tally: Tally, unit: Unit, age: int): Option[float] =
  ## Get time of one reading by age with no form built, as line of frame times needs it.
  if age < 0 or age >= tally.rings[unit].len: return none(float)
  some(tally.rings[unit].cell(age, HEAD_WHOLE + ord(Measure.Time)))


template mean*[S](
  tally: Tally[S], unit: Unit, measure: Measure, count: int = READINGS
): Option[float] =
  ## Get mean of whole readings over newest ones, none where there is none.
  quiet(tally.rings[unit].mean(-1, measure, false, count))


template mean*[S](
  tally: Tally[S], unit: Unit, stage: S, measure: Measure, as_own = false, count: int = READINGS
): Option[float] =
  ## Get mean of one stage over newest readings, those where it did not run too.
  quiet(tally.rings[unit].mean(ord(stage), measure, as_own, count))


template median*[S](
  tally: var Tally[S], unit: Unit, measure: Measure, count: int = READINGS
): Option[float] =
  ## Get median of whole readings over newest ones, none where there is none.
  quiet(tally.rings[unit].median(-1, measure, false, count))


template median*[S](
  tally: var Tally[S], unit: Unit, stage: S, measure: Measure, as_own = false,
  count: int = READINGS
): Option[float] =
  ## Get median of one stage over newest readings, those where it did not run too.
  quiet(tally.rings[unit].median(ord(stage), measure, as_own, count))


proc shares*[S](
  tally: var Tally[S], unit: Unit, marks: openArray[float], into: var openArray[float]
) =
  ## Write share of readings that took at least each mark, marks in rising order.
  quietly: tally.rings[unit].shares(marks, into)



#[ Start and Stop ]#

proc calibrate[S](tally: var Tally[S]): Option[float] =
  ## Take time of one stage, none where clock stood still.
  ##   Opens and closes empty stages until clock moved well past its own step.

  proc runRound(tally: var Tally[S]) =
    ## Open and close so many empty stages, as program does.
    for _ in 1..PAIRS_CALIBRATED:
      quietly: tally.entered(S.low)
      quietly: tally.left(S.low)

  for _ in 1..ROUNDS_WARM: tally.runRound
  let
    ms_start = nowMilliseconds()
    ms_enough = 8.0 * tally.instrument.ms_step.get(0.0)
  var pairs = 0
  for _ in 1..ROUNDS_CALIBRATED:
    tally.runRound
    pairs += PAIRS_CALIBRATED
    if nowMilliseconds() - ms_start > ms_enough: break
  let ms = nowMilliseconds() - ms_start
  if ms > 0.0: some(ms / float(pairs)) else: none(float)


proc clear[S](tally: var Tally[S]) =
  ## Forget each stage, unit and sum, so next stage finds none open.
  tally.depth = 0
  tally.depth_lost = 0
  for index in 0..<SPANS_MAX: tally.spans[index].is_open = false
  for cell in 0..<tally.totals.len: tally.totals[cell] = 0.0


proc stop*[S](tally: var Tally[S]) =
  ## Stop to measure, once nobody reads; readings stand until next start.
  if not tally.is_measuring: return
  tally.is_measuring = false
  if tally.is_counting: stopCounters()


proc start*[S](tally: var Tally[S], ms_limit = Inf, is_counting = true) =
  ## Start to measure, since somebody reads now, and forget each earlier reading.
  ##   Tally that measures already goes on, with its readings.
  ##   Call past `ms_limit` counts as over, and none does by default.
  ##   Without `is_counting`, times alone are taken, and no routine is replaced for this tally.
  if tally.is_measuring: return
  tally.is_counting = is_counting
  tally.instrument.unseen = UNSEEN_TARGET
  if is_counting:
    let (coverage, gaps) = startCounters()
    tally.instrument.coverage = coverage
    tally.instrument.gaps = gaps
  else:
    for measure in Measure:
      let is_time = measure == Measure.Time
      tally.instrument.coverage[measure] = if is_time: Coverage.Whole else: Coverage.Absent
      tally.instrument.gaps[measure] = if is_time: {} else: {Gap.Choice}
  quietly:
    if tally.instrument.ms_step.isNone: tally.instrument.ms_step = readStep()
    tally.now = default(Amounts)
    tally.levels = newSeq[float](DEPTH_MAX * LEVEL)
    tally.totals = newSeq[float]((ord(S.high) + 1) * COLUMNS)
    tally.openings = newSeq[float](SPANS_MAX * stride(S))
    for unit in Unit:
      let capacity = if unit == Unit.Frame: READINGS else: READINGS_OTHER
      tally.rings[unit] = initRing[S](capacity, tally.instrument.coverage)
    tally.ms_limit = Inf
  tally.instrument.ms_stage = tally.calibrate
  tally.clear
  tally.ms_limit = ms_limit
  inc tally.count_starts
  tally.is_measuring = true
