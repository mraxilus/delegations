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
##     Its walks end at last measure taken, last stage open and last unit open, never at capacity.
##     Its cost stands in `Instrument.ms_stage`, so reader can tell it from cost of program.
##       Panel that timed each of 5,038 objects added 5 ms to frame it timed (#743).
##   Counts slow what they count, and pages most: 100,000 small copies took 6.2 ms, and 20.8 ms
##       counted, in Chromium. So reader that wants times as they are asks for times alone.
##   All storage is made at start, for importer that never starts tally to pay none.
##     Later start keeps each list whose length stays, and on page cost of stage too (`readCost`).
##       Press of person can start tally, and on page that took 11 ms each time.
##   Program can open or close what stands here in destructor, while exception flies.
##     So each such routine holds `enforceNoRaises`, else Nim leaves destructor after it.
##       Nim works that out by itself for routine with no check, as `leaveFrameOut`.
##     Cost: Nim leaves after each `try` there too, and `stage` holds one.
##       So what destructor does after stage is lost, as after any call that can raise.

{.experimental: "strictFuncs".}

import std/options

import ./[clocks, counters, measures, readings, routines]


const  #  Bound what tally holds.
  READINGS* = 480
    ## Give frames kept with their rows by default: 4 s at 120 frames in second.
    ##   Each one takes 8 bytes for each of its `stride` cells, `COLUMNS` of them for each stage.
  TIMES* = 2048
    ## Give readings of each unit whose whole time is kept by default, for curve.
    ##   That is 17 s of frames at that rate.
  LUT_ROWS_BY_UNIT: array[Unit, int] = [READINGS, 64, 64, 64]
    ## Give readings kept with their rows by default, since frames come far more often.
  DEPTH_MAX = 64
    ## Bound stages open at once; deeper one counts, and its time stays outside.
    ##   Recursion passes any bound, so this one is what start can spare: 8 bytes for name of each
    ##       here, and `LEVEL` cells of 8 bytes for its figures.
  PLACE_FRAME = 0  ## Locate frame among units open, which no other unit takes.
  SPANS_MAX = 9  ## Bound units open at once: one frame, and eight runs, batches and acts.
  UNITS_NAMED* = {Unit.Act, Unit.Call}
    ## Name units that bear name of what they do, where frame and run take whatever comes.
  MEASURES = ord(Measure.high) + 1
  LEVEL = 2 * MEASURES + 1  ## Count cells of one open stage: at entry, held by others, start.
  STARTS_STEP = 4
    ## Bound starts that search for step of clock, since each search of stopped one is for nothing.
    ##   One takes 28 ms in Chromium 159, so it can end inside one step of coarse clock.
    ##     Of 200 searches there, 156 found step of 33 ms, so four miss it once in 400 tallies.
  PAIRS_CALIBRATED = 1024  ## Count stages opened between two reads, as cost of one is taken.
  ROUNDS_WARM = 4  ## Count rounds before first read, since engine of page runs new code slowly.
  ROUNDS_CALIBRATED = 16  ## Bound rounds read, since stopped clock never shows cost.
  STEPS_ENOUGH = 8.0
    ## Count steps of clock that calibration lasts, where `ROUNDS_CALIBRATED` leaves it that long.
    ##   Read errs by one step at most, so cost of stage then errs by eighth of itself at most.
    ##   Those rounds can end sooner where step is 1 ms, as in Firefox, and it errs by more there.
  MS_TIE = 0.001  ## Bound two reads of clock that are one, under step of each engine.
  MS_PART_LEAST = 5.0  ## Tell part of long task from this time on, as engine tells scripts.

when defined(js):
  type Taking {.pure.} = enum Times, Counts, Traces
    ## Define what start can take on page, since cost of one stage differs by it.


type  #  Define tally, and unit that it has open.
  Key = distinct int  ## Define name of unit that can be open: unit alone, or act by its stage.

  Opening* = distinct int  ## Define number of unit as it opened, by which that one alone closes.
    ##   Two units of one name can be open at once, and each closes at its own end.
    ##   0 names none, as where tally does not measure, so to close it does nothing.

  Span = object  ## Define one unit that is open.
    is_open: bool
    key: Key
    opening: Opening

  Source* {.pure.} = enum  ## Define what reported script of page.
    LongTask, Script, Event

  Tally*[S: enum] = object  ## Define what importer holds: stages open, their sums, and readings.
    is_measuring: bool
    is_counting: bool  ## Tell whether counts are taken beside times.
    is_traced: bool  ## Tell whether routine behind each count is kept too.
    is_timing_processor: bool  ## Tell whether time of processor is taken too.
    trace: int  ## Hold number of trace that this tally began or joined.
    has_tasks, has_scripts: bool  ## Tell whether engine reports long tasks, and names scripts.
    is_left_out: bool  ## Tell whether frame that is open gives no reading once it closes.
    measures: int
      ## Bound measures taken: each one, or times alone, which come first.
    count_starts: int  ## Count starts, so loop of earlier start can tell that it is late.
    start_followed: int  ## Hold which start loop of frames follows, so no second loop joins it.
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
    spans_bound: int  ## Mark live extent of units open, where every walk stops.
    count_openings: int  ## Count units opened, over each start, so late end closes none of later.
    openings: seq[float]  ## Hold cells of reading for each span, as it opened.
    rows, times: array[Unit, int]
      ## Hold how many readings of each unit importer keeps, 0 where it chose nothing.
    rings: array[Unit, Ring[S]]
    storage: Storage  ## Hold what counters leave out for lists above.
    when defined(js):
      hearer: proc() {.raises: [].}  ## Hold routine that runs as frame opens, and as tally stops.
      costs: array[Taking, Option[float]]  ## Hold cost of one stage by what start takes.



#[ Stages ]#

proc read(tally: var Tally, is_opening: bool) =
  ## Read counts and clock; clock last as stage opens and first as it closes.
  ##   So work of tallier itself falls outside of stage that it opens or closes.
  ##   Clock of processor stands right around that one, so stage holds one read of it, 0.16 us.

  template readProcessor() =
    ## Read clock of processor, where target has it and start asked for it.
    when HAS_PROCESSOR:
      if tally.is_timing_processor: tally.now[Measure.TimeProcessor] = nowProcessor()

  if not is_opening:
    tally.now[Measure.Time] = nowMilliseconds()
    readProcessor()
  if tally.is_counting: readCounts(tally.now)
  if is_opening:
    readProcessor()
    tally.now[Measure.Time] = nowMilliseconds()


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
  for measure in 0..<tally.measures:
    let
      now = tally.now[Measure(measure)]
      amount = now - tally.levels[at+measure]
    tally.totals[row+COLUMN_OWN+measure] += amount - tally.levels[at+MEASURES+measure]
    if is_outer: tally.totals[row+COLUMN_WHOLE+measure] += amount
    if level > 0: tally.levels[at-LEVEL+MEASURES+measure] += amount
    tally.levels[at+measure] = now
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
  for measure in 0..<tally.measures: tally.levels[at+MEASURES+measure] = 0.0
  tally.read(is_opening = true)
  for measure in 0..<tally.measures: tally.levels[at+measure] = tally.now[Measure(measure)]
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
    for index in 0..<tally.spans_bound:  # Item of `for` over spans would copy each one on JS.
      if not tally.spans[index].is_open: continue
      let cell = index * stride(S) + HEADS + column + COLUMN_LONGEST
      tally.openings[cell] = max(tally.openings[cell], ms)
    dec tally.depth
  tally.ms_left = tally.now[Measure.Time]


proc enter*[S](tally: var Tally[S], stage: S) {.enforceNoRaises.} =
  ## Open stage by hand, where its end stands in other routine; else take `stage`.
  ##   Stages must nest, as those of `stage` do.
  if tally.is_measuring: quietly: tally.entered(stage)


proc leave*[S](tally: var Tally[S], stage: S) {.enforceNoRaises.} =
  ## Close stage that `enter` opened, and each one left open inside it.
  if tally.is_measuring: quietly: tally.left(stage)


template stage*[S](tally: var Tally[S], name: S, body: untyped): untyped =
  ## Run body as stage of that name, and give its value where it has one.
  ##   Body runs either way, so measured path and other one cannot differ.
  ##   Stage closes where body returns, breaks or raises too.
  ##   Body must end before other work of thread runs, so it holds no `await`.
  ##     Stages close from newest one back, so stage that waits would take in those opened since.
  ##     Take `begin` and `finish` for such work, since acts can overlap.
  let held = name  # Else name that changes in body closes other stage.
  tally.enter(held)
  try: body
  finally: tally.leave(held)


func count*[S](tally: var Tally[S], stage: S, calls = 1) {.enforceNoRaises.} =
  ## Add to calls of stage with no read of clock, as for objects walked or picks made.
  ##   It writes its parameter alone, so pure routine that takes tally can call it.
  if tally.is_measuring: tally.totals[ord(stage)*COLUMNS+COLUMN_CALLS] += float(calls)



#[ Units ]#

const UNITS = ord(Unit.high) + 1  ## Count units, past which each key names act.


# Borrow comparisons, by which open unit is found; importer can ask whether act opened at all.
func `==`(a, b: Key): bool {.borrow.}
func `==`*(a, b: Opening): bool {.borrow.}
func `<`(a, b: Opening): bool {.borrow.}


func toKey(unit: Unit): Key = Key(ord(unit))
  ## Name unit that has no name of its own.


func toKey[S: enum](act: S): Key = Key(UNITS + ord(act))
  ## Name act by its stage.


func unit(key: Key): Unit = (if int(key) < UNITS: Unit(int(key)) else: Unit.Act)
  ## Get unit that key names.


iterator places(tally: Tally, opening: Opening): int =
  ## Yield place of unit of that number, where it is open.
  for index in 0..<tally.spans_bound:  # Item of `for` over spans would copy each one on JS.
    if tally.spans[index].is_open and tally.spans[index].opening == opening: yield index


func newest(tally: Tally, key: Key): Opening =
  ## Get number of unit of that name that opened last, or number of none.
  for index in 0..<tally.spans_bound:
    let is_named = tally.spans[index].is_open and tally.spans[index].key == key
    if is_named and result < tally.spans[index].opening: result = tally.spans[index].opening


func oldestAct(tally: Tally): Opening =
  ## Get number of act that opened first, or one that no unit has where none is open.
  result = Opening(high(int))
  for index in 0..<tally.spans_bound:
    let is_act = tally.spans[index].is_open and tally.spans[index].key.unit == Unit.Act
    if is_act and tally.spans[index].opening < result: result = tally.spans[index].opening


func openAt[S](tally: var Tally[S], index: int, key: Key, ms_from: float): Opening =
  ## Open unit in place given, at counts as last read or at earlier time.
  let
    at = index * stride(S)
    is_frame = index == PLACE_FRAME
  inc tally.count_openings
  result = Opening(tally.count_openings)
  tally.spans[index].is_open = true
  tally.spans[index].key = key
  tally.spans[index].opening = result
  tally.spans_bound = max(tally.spans_bound, index + 1)
  tally.openings[at+HEAD_BROWSER] = ABSENT
  tally.openings[at+HEAD_TASKS] = if is_frame and tally.has_tasks: 0.0 else: ABSENT
  tally.openings[at+HEAD_SCRIPTS] = if is_frame and tally.has_scripts: 0.0 else: ABSENT
  for measure in Measure: tally.openings[at+HEAD_WHOLE+ord(measure)] = tally.now[measure]
  let cell_time = at + HEAD_WHOLE + ord(Measure.Time)
  tally.openings[cell_time] = min(tally.openings[cell_time], ms_from)
  for cell in 0..<tally.totals.len:
    let is_longest = cell mod COLUMNS == COLUMN_LONGEST
    tally.openings[at+HEADS+cell] = if is_longest: 0.0 else: tally.totals[cell]


func open[S](tally: var Tally[S], key: Key, ms_from = Inf): Opening =
  ## Open unit in first free place, or in that of oldest act, or not at all.
  ##   Act may never end, where run and batch end as their body does, so those keep their places.
  if key == Unit.Frame.toKey: return tally.openAt(PLACE_FRAME, key, ms_from)
  for index in PLACE_FRAME + 1 ..< SPANS_MAX:
    if not tally.spans[index].is_open: return tally.openAt(index, key, ms_from)
  for index in tally.places(tally.oldestAct): return tally.openAt(index, key, ms_from)


func close(tally: var Tally, index: int) =
  ## Take unit off those open, and draw their live extent in.
  tally.spans[index].is_open = false
  while tally.spans_bound > 0 and not tally.spans[tally.spans_bound-1].is_open:
    dec tally.spans_bound


func keep[S](tally: var Tally[S]; index, calls: int) =
  ## Close open unit at counts as last read, and keep its reading.
  let key = tally.spans[index].key
  template ring: untyped = tally.rings[key.unit]
    ## Alias ring that keeps unit that closes.
  let
    at = index * stride(S)
    number = ring.count
    cell_time = HEAD_WHOLE + ord(Measure.Time)
    to = ring.push(tally.now[Measure.Time] - tally.openings[at+cell_time])
  ring.putAt(to, HEAD_ACT, if int(key) < UNITS: ABSENT else: float(int(key) - UNITS))
  ring.putAt(to, HEAD_NUMBER, float(number))
  ring.putAt(to, HEAD_CALLS, float(calls))
  ring.putAt(to, HEAD_START, tally.openings[at+cell_time])
  ring.putAt(to, HEAD_TASK, ABSENT)
  ring.putAt(to, HEAD_LEFT, tally.ms_left)
  for head in [HEAD_BROWSER, HEAD_TASKS, HEAD_SCRIPTS]:
    ring.putAt(to, head, tally.openings[at+head])
  for measure in Measure:
    let cell = HEAD_WHOLE + ord(measure)
    ring.putAt(to, cell, tally.now[measure] - tally.openings[at+cell])
  for cell in 0..<tally.totals.len:
    let
      is_longest = cell mod COLUMNS == COLUMN_LONGEST
      opened = tally.openings[at+HEADS+cell]
    ring.putAt(to, HEADS + cell, if is_longest: opened else: tally.totals[cell] - opened)
  tally.close(index)


proc beginUnit[S](tally: var Tally[S], key: Key, ms_from = Inf): Opening =
  ## Split stages and open unit.
  tally.read(is_opening = true)
  tally.split
  tally.open(key, ms_from)


when defined(js):
  proc hearFrames*[S](tally: var Tally[S], hearer: proc() {.raises: [].}) = tally.hearer = hearer
    ## Give tally routine to run as each frame opens, whoever opens it, until tally stops.


  proc tellHearer[S](tally: var Tally[S]) =
    ## Run routine that page gave, where it gave one.
    ##   Page has one thread, so frame stays safe for thread, and tells no effect of its own.
    if tally.hearer == nil: return
    {.cast(gcsafe).}:
      {.cast(tags: []).}: tally.hearer()


proc frame*[S](tally: var Tally[S]) {.enforceNoRaises.} =
  ## Close last frame and open next one, as first act of each frame.
  if not tally.is_measuring: return
  quietly:
    tally.read(is_opening = true)
    tally.split
    if tally.spans[PLACE_FRAME].is_open and not tally.is_left_out: tally.keep(PLACE_FRAME, 1)
    tally.is_left_out = false
    discard tally.open(Unit.Frame.toKey)
  when defined(js): tally.tellHearer


proc leaveFrameOut*[S](tally: var Tally[S]) = tally.is_left_out = true
  ## Keep no reading of frame that is open, once it closes, as where page was hidden in it.


proc skipFrame*[S](tally: var Tally[S]) =
  ## Open next frame, and keep no reading of last one, as where page was hidden through it.
  tally.leaveFrameOut
  tally.frame


proc begin*[S](
  tally: var Tally[S], act: S, ms_from = Inf
): Opening {.discardable, enforceNoRaises.} =
  ## Open act whose result stands later, as load that ends some frames on; else take `act`.
  ##   With `ms_from`, act began at that earlier time, as press of key does before its handler.
  ##   Gives number by which `finish` closes this act, where others of its name overlap it.
  ##   Up to eight units stand open beside frame. Ninth takes place of oldest act, since that one
  ##       never ended, and where no act is open it gives number of none.
  if tally.is_measuring: quietly: result = tally.beginUnit(act.toKey, ms_from)


proc finishUnit[S](tally: var Tally[S], opening: Opening, calls: int) =
  ## Close unit of that number and keep its reading, where it is open.
  for index in tally.places(opening):
    tally.read(is_opening = false)
    tally.split
    tally.keep(index, calls)


proc finish*[S](tally: var Tally[S], opening: Opening, calls = 1) {.enforceNoRaises.} =
  ## Close unit of that number, once its result stands; one closed already stays so.
  if tally.is_measuring: quietly: tally.finishUnit(opening, calls)


proc finish*[S](tally: var Tally[S], act: S) {.enforceNoRaises.} =
  ## Close act of that name that `begin` opened last, once its result stands.
  if tally.is_measuring: quietly: tally.finishUnit(tally.newest(act.toKey), calls = 1)


template act*[S](tally: var Tally[S], name: S, body: untyped): untyped =
  ## Run body as act of that name, and as stage of it, so frame around it names it too.
  let
    held = name
    opening = tally.begin(held)
  tally.enter(held)
  try: body
  finally:
    tally.leave(held)
    tally.finish(opening)


proc beginNameless*[S](tally: var Tally[S], unit: Unit): Opening {.enforceNoRaises.} =
  ## Open run or batch, for templates below.
  if tally.is_measuring: quietly: result = tally.beginUnit(unit.toKey)


template run*[S](tally: var Tally[S], body: untyped): untyped =
  ## Run body as one run of program, or of one of its commands.
  let opening = tally.beginNameless(Unit.Run)
  try: body
  finally: tally.finish(opening)


template repeatCalls(calls, count: int, body: untyped) =
  ## Run body so many times, and count calls that began, for templates below.
  ##   They name it first, as `repeatCalls(calls, count)`, and `stage` too.
  ##     Behind dot, name is looked up at caller, whose own routine would then run in its place.
  for call in 1..count:
    calls = call
    body


template batch*[S](tally: var Tally[S], count: int, body: untyped) =
  ## Run body so many times as one batch, since clock cannot read one call.
  ##   Body must call routine that compiler cannot see through, else it may drop or join calls.
  ##   Batch that body ends early counts calls that began.
  ##   It holds no name, so sum over batches takes those of each operation: name it as below.
  let
    calls_asked = count  # Worked out before clock is read.
    opening = tally.beginNameless(Unit.Call)
  var calls = 0
  try:
    repeatCalls(calls, calls_asked): body
  finally: tally.finish(opening, calls)


template batch*[S](tally: var Tally[S], name: S, count: int, body: untyped) =
  ## Run body so many times as one batch of that operation, which sums then find by its name.
  ##   Name is stage inside batch, so its row holds batch, and one read of clock beside it.
  ##     Row counts one call, that of whole batch, and `calls` of reading counts those of body.
  ##   Give batch routine of its own, marked `{.apart.}`, whose body calls work alone.
  ##     Loop belongs to routine around it, and gcc decides over whole routine what loop costs.
  ##       Each check that Nim writes lowers its estimate, so later loops of routine can count as
  ##           cold, and divide where first ones shift (#1788).
  ##       Without mark, `-d:lto` puts each such routine back into its one caller.
  let
    calls_asked = count
    opening = tally.beginNameless(Unit.Call)
  var calls = 0
  try:
    stage(tally, name):
      repeatCalls(calls, calls_asked): body
  finally: tally.finish(opening, calls)



#[ Page ]#

func numberFrame*(tally: Tally): int = tally.rings[Unit.Frame].count
  ## Count frames closed since start, so also number of frame that is open.


func countStarts*(tally: Tally): int = tally.count_starts
  ## Count starts, so loop that earlier start began can tell that it is late.


proc browserTook*[S](tally: var Tally[S]; number: int; ms_posted: float) =
  ## Give frame of that number what browser took since message was posted in it.
  ##   Counts from posting, from last stage that closed or from start of frame, whichever is latest.
  ##   Frame may have closed since; its end then bounds share, so no later frame counts in it.
  if not tally.is_measuring: return
  quietly:
    template ring: untyped = tally.rings[Unit.Frame]
      ## Alias ring of frames.
    let
      ms_now = nowMilliseconds()
      age = tally.numberFrame - 1 - number
      at = PLACE_FRAME * stride(S)
    if age < 0 and tally.spans[PLACE_FRAME].is_open:
      let ms_opened = tally.openings[at+HEAD_WHOLE+ord(Measure.Time)]
      tally.openings[at+HEAD_BROWSER] = ms_now - max([ms_posted, tally.ms_left, ms_opened])
    elif age in 0..<ring.len:
      let ms_from = max([ms_posted, ring.cell(age, HEAD_LEFT), ring.opened(age)])
      ring.put(age, HEAD_BROWSER, max(0.0, min(ms_now, ring.closed(age)) - ms_from))


func isFollowed*(tally: Tally): bool = tally.start_followed == tally.count_starts
  ## Tell whether loop of frames follows this start already.


proc hear*[S](tally: var Tally[S]; has_tasks, has_scripts: bool) =
  ## Learn that page follows this start, and which scripts engine reports to it.
  ##   So frame with none reads 0, and never as unheard.
  tally.start_followed = tally.count_starts
  tally.has_tasks = has_tasks
  tally.has_scripts = has_scripts


proc taskTook*[S](tally: var Tally[S]; source: Source, name: string; ms_start, ms: float) =
  ## Give frame that script ran in its name and time, once that frame closed.
  ##   Longest script stands, and one that engine names stands before any nameless one.
  ##   Named script that runs past end of its frame is callback that closes it, so it is left out.
  ##     Long task may hold whole frame, so it is cut at that end instead, and part under 5 ms goes.
  ##   Task that draws frame opens just before it, so both often read same step of clock (#1752).
  ##     Long task that starts with frame thus counts as begun in frame before it.
  ##       Else work of page in that frame reads as long task beside it.
  ##     Cost: other long task that starts in same step, once frame was painted, goes untold.
  ##   Event runs as script of its frame too, so it adds to neither sum.
  template ring: untyped = tally.rings[Unit.Frame]
    ## Alias ring of frames.
  if not tally.is_measuring: return
  let
    is_named = source != Source.LongTask
    ms_from = if is_named: ms_start else: ms_start - MS_TIE
  for age in 0..<ring.len:
    if ms_from < ring.opened(age): continue
    let
      ms_room = ring.closed(age) - ms_start
      ms_held = min(ms, ms_room)
      held = ring.cell(age, HEAD_TASK)
    if ms_held < MS_PART_LEAST or (is_named and ms > ms_room): return

    # Add script to sum of its source, where that frame was heard.
    let column =
      case source
      of Source.LongTask: HEAD_TASKS
      of Source.Script: HEAD_SCRIPTS
      of Source.Event: HEAD_TASK
    if source != Source.Event: ring.put(age, column, ring.cell(age, column) + ms_held)

    # Keep longest one, named before nameless.
    if held == held:  # Holds script already, since NaN equals nothing.
      let is_held_named = ring.name(age).len > 0
      if is_held_named and not is_named: return
      if is_held_named == is_named and held >= ms_held: return
    ring.put(age, HEAD_TASK, ms_held)
    ring.putName(age, name)
    return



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
  quiet(tally.rings[unit].slowest(unit))


func times*(tally: Tally, unit: Unit, into: var openArray[float]): int =
  ## Write times of newest readings, oldest one first, and give count of them.
  ##   Line of frame times takes them so, since form of each reading would cost it 0.2 ms.
  ##   They reach further back than rows do by default, and `keep` sets how far each one goes.
  ##   Time bears no name here, so act that comes far more often takes tally of its own.
  tally.rings[unit].times(into)


template mean*[S](
  tally: Tally[S], unit: Unit, measure: Measure, count: int = high(int), ms_least = 0.0
): Option[float] =
  ## Get mean of whole readings over newest ones, none where there is none.
  ##   With `ms_least`, each sum here takes slow readings alone, those that took so long at least.
  ##   With `as_ran`, sum of stage takes readings alone in which it ran.
  ##     Stage of 4 ms in one frame of ten else reads mean of 0.4 and median of 0.
  ##     Acts and batches take it by default, since act of other name says nothing of this one.
  ##   With `count`, sum bounds newest readings first, and then takes those in which stage ran.
  ##     Without it, sum takes each reading that stands with its rows, as `keep` chose.
  ##   With `as_own`, it leaves out stages that ran inside it.
  quiet(tally.rings[unit].mean(ask(-1, measure, false, false, count, ms_least)))


template mean*[S](
  tally: Tally[S], unit: Unit, stage: S, measure: Measure, as_own = false,
  as_ran: bool = unit in UNITS_NAMED, count: int = high(int), ms_least = 0.0
): Option[float] =
  ## Get mean of one stage over newest readings, none where there is none.
  quiet(tally.rings[unit].mean(ask(ord(stage), measure, as_own, as_ran, count, ms_least)))


template mean*[S](
  tally: Tally[S], unit: Unit, part: Part, measure: Measure, count: int = high(int), ms_least = 0.0
): Option[float] =
  ## Get mean of what no stage holds, or of what browser took, over newest readings.
  ##   Reading whose share of browser never came is left out, and none is given where none is left.
  quiet(tally.rings[unit].mean(ask(part, measure, count, ms_least)))


template median*[S](
  tally: var Tally[S], unit: Unit, measure: Measure, count: int = high(int), ms_least = 0.0
): Option[float] =
  ## Get median of whole readings over newest ones, none where there is none.
  quiet(tally.rings[unit].median(ask(-1, measure, false, false, count, ms_least)))


template median*[S](
  tally: var Tally[S], unit: Unit, stage: S, measure: Measure, as_own = false,
  as_ran: bool = unit in UNITS_NAMED, count: int = high(int), ms_least = 0.0
): Option[float] =
  ## Get median of one stage over newest readings, none where there is none.
  quiet(tally.rings[unit].median(ask(ord(stage), measure, as_own, as_ran, count, ms_least)))


template median*[S](
  tally: var Tally[S], unit: Unit, part: Part, measure: Measure, count: int = high(int),
  ms_least = 0.0
): Option[float] =
  ## Get median of what no stage holds, or of what browser took, over newest readings.
  quiet(tally.rings[unit].median(ask(part, measure, count, ms_least)))


template most*[S](
  tally: Tally[S], unit: Unit, measure: Measure, count: int = high(int), ms_least = 0.0
): Option[float] =
  ## Get largest amount of whole readings over newest ones, none where there is none.
  quiet(tally.rings[unit].most(ask(-1, measure, false, false, count, ms_least)))


template most*[S](
  tally: Tally[S], unit: Unit, stage: S, measure: Measure, as_own = false,
  as_ran: bool = unit in UNITS_NAMED, count: int = high(int), ms_least = 0.0
): Option[float] =
  ## Get largest amount of one stage over newest readings, none where there is none.
  quiet(tally.rings[unit].most(ask(ord(stage), measure, as_own, as_ran, count, ms_least)))


template most*[S](
  tally: Tally[S], unit: Unit, part: Part, measure: Measure, count: int = high(int), ms_least = 0.0
): Option[float] =
  ## Get largest amount that no stage holds, or that browser took, over newest readings.
  quiet(tally.rings[unit].most(ask(part, measure, count, ms_least)))


proc shares*[S](
  tally: Tally[S], unit: Unit, marks: openArray[float], into: var openArray[float]
): int =
  ## Write share of readings that took at least each mark, marks in rising order.
  ##   Gives count of readings shared among, and writes nothing where that is 0.
  ##   Takes each time that `times` can give.
  quietly: result = tally.rings[unit].shares(marks, into)



proc callers*[S](tally: Tally[S], measure: Measure): Option[seq[Caller]] =
  ## Name routines behind each copy, fill, block, element or read of size, busiest one first.
  ##   Gives none where start did not ask for it, or where nothing here can name them.
  ##   Tallies that trace at once share one trace, which holds all since first of them started.
  ##     It stays after stop, until any tally begins next one, and gives none from then on.
  ##   Take it once tally stopped, since list that it builds counts as work of program.
  if not tally.is_traced or tally.trace != numberTrace(): return
  if tally.instrument.coverage[measure] == Coverage.Absent: return
  quietly: result = readCallers(measure)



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
    ms_enough = STEPS_ENOUGH * tally.instrument.ms_step.get(0.0)
  var pairs = 0
  for _ in 1..ROUNDS_CALIBRATED:
    tally.runRound
    pairs += PAIRS_CALIBRATED
    if nowMilliseconds() - ms_start > ms_enough: break
  let ms = nowMilliseconds() - ms_start
  if ms > 0.0: some(ms / float(pairs)) else: none(float)


proc readCost[S](tally: var Tally[S]) =
  ## Read what one stage costs this start, none where clock stands still.
  ##   Compiled, each start takes it again, since it grows with each thread that counted.
  ##     That takes 0.3 ms with times alone, 0.7 ms with counts, 2.5 ms with time of processor.
  ##   On page that takes 4 ms or more, and press of person can start tally. So first start that
  ##       takes same things gives figure for each later one, since page has one thread alone.
  if tally.instrument.ms_step.isNone:
    tally.instrument.ms_stage = none(float)
    return
  when defined(js):
    let taking =
      if tally.is_traced: Taking.Traces elif tally.is_counting: Taking.Counts else: Taking.Times
    if tally.costs[taking].isNone: tally.costs[taking] = tally.calibrate
    tally.instrument.ms_stage = tally.costs[taking]
  else: tally.instrument.ms_stage = tally.calibrate


proc clear[S](tally: var Tally[S]) =
  ## Forget each stage, unit and sum, so next stage finds none open.
  tally.depth = 0
  tally.depth_lost = 0
  tally.ms_left = NegInf
  for index in 0..<SPANS_MAX: tally.spans[index].is_open = false
  tally.spans_bound = 0
  for cell in 0..<tally.totals.len: tally.totals[cell] = 0.0


proc stop*[S](tally: var Tally[S]) {.enforceNoRaises.} =
  ## Stop to measure, once nobody reads; readings stand until next start.
  if not tally.is_measuring: return
  tally.is_measuring = false
  if tally.is_counting: stopCounters(tally.is_traced)
  when defined(js):
    tally.tellHearer
    tally.hearer = nil


proc keep*[S](tally: var Tally[S]; unit: Unit; rows: Positive; times: Positive = TIMES) =
  ## Choose how many newest readings of unit stand from next start on, and from each later one.
  ##   `rows` counts those with their stages, which sums, `reading` and `slowest` take.
  ##     Each one takes 0.2 kB, and 0.2 kB more for each stage.
  ##   `times` counts whole times alone, of 8 bytes each, which `times` and `shares` take.
  ##     They reach as far back as rows at least, since each row has its time.
  ##   Each call sets both, so one without `times` takes default again.
  ##   Start takes memory of each window at once, so one that memory cannot hold ends program there.
  ##   Unit that importer never names here keeps `TIMES` times, and rows of 480 frames or of 64
  ##       acts, runs or batches.
  tally.rows[unit] = rows
  tally.times[unit] = max(times, rows)


proc start*[S](
  tally: var Tally[S], ms_limit = Inf, is_counting = true, should_trace = false,
  should_time_processor = false
) {.enforceNoRaises.} =
  ## Start to measure, since somebody reads now, and forget each earlier reading.
  ##   Tally that measures already goes on, with its readings and with what it takes.
  ##   Call past `ms_limit` counts as over, and none does by default.
  ##   Without `is_counting`, times alone are taken, and no routine is replaced for this tally.
  ##   With `should_trace`, routine behind each count is kept, for `callers`.
  ##     Each count then reads stack, so ask for it for one act, and trust no time beside it.
  ##   With `should_time_processor`, `Measure.TimeProcessor` is taken, with counts or without.
  ##     Stage then costs 0.35 us more, so ask for it where program waits or runs threads.
  ##   Other tally that measures already counts none of this work, and holds its time.
  ##     Under `--mm:refc`, collector gives old lists back later, so it can hold less memory.
  if tally.is_measuring: return
  tally.is_counting = is_counting
  tally.is_traced = is_counting and should_trace
  tally.is_timing_processor = HAS_PROCESSOR and should_time_processor
  tally.measures =
    if is_counting: MEASURES
    elif tally.is_timing_processor: ord(Measure.TimeProcessor) + 1
    else: ord(Measure.Time) + 1
  var blocks = 0  # Lists that stand from start before are none of this one.
  storing(tally.storage, blocks):
    tally.instrument.unseen = unseen()
    if is_counting:
      let (coverage, gaps) = startCounters(tally.is_traced)
      tally.instrument.coverage = coverage
      tally.instrument.gaps = gaps
      tally.trace = numberTrace()
    else:
      for measure in Measure:
        let is_time = measure == Measure.Time
        tally.instrument.coverage[measure] = if is_time: Coverage.Whole else: Coverage.Absent
        tally.instrument.gaps[measure] = if is_time: {} else: {Gap.Choice}
    let is_timed = tally.is_timing_processor
    tally.instrument.coverage[Measure.TimeProcessor] =
      if is_timed: Coverage.Whole else: Coverage.Absent
    tally.instrument.gaps[Measure.TimeProcessor] =
      if is_timed: {} elif HAS_PROCESSOR: {Gap.Choice} else: {Gap.Target}
    if tally.instrument.ms_step.isNone and tally.count_starts < STARTS_STEP:
      tally.instrument.ms_step = readStep()
    tally.now = default(Amounts)
    blocks = tally.levels.remake(DEPTH_MAX * LEVEL) +
      tally.totals.remake((ord(S.high) + 1) * COLUMNS) +
      tally.openings.remake(SPANS_MAX * stride(S))
    for unit in Unit:
      let
        is_chosen = tally.rows[unit] > 0
        rows = if is_chosen: tally.rows[unit] else: LUT_ROWS_BY_UNIT[unit]
        times = if is_chosen: tally.times[unit] else: TIMES
      blocks += tally.rings[unit].prepare(rows, times, tally.instrument.coverage)
    tally.ms_limit = Inf
    tally.readCost
    tally.clear
  tally.ms_limit = ms_limit
  tally.has_tasks = false  # Nobody hears scripts for this start yet.
  tally.has_scripts = false
  inc tally.count_starts
  tally.is_measuring = true
