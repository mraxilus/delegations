## Define reading of one unit of work, and ring that keeps last ones of each unit.
##   Reading is form that importer draws, prints or tests. It holds no word and no colour.
##     It covers one frame, one act, one run or one batch of calls, with row for each stage.
##   Ring keeps readings as flat floats, and builds form only where somebody asks for it.
##     So tally that closes 120 frames in second makes no object, and panel pays for what it reads.
##     Cost: row is found by column number, which this module alone knows.
##
##   Layout of one reading in ring, in cells of 8 bytes:
##     | Cells                | Hold                                                        |
##     |----------------------|-------------------------------------------------------------|
##     | `HEAD_ACT` ..        | act, number, calls, start, browser and longest task         |
##     | `HEAD_WHOLE` ..      | all that reading took, one cell for each measure            |
##     | `HEADS` ..           | rows, one for each stage, each of `COLUMNS` cells           |
##   Row holds calls, calls over limit, longest call and charges, then its own amounts and whole
##       ones.
##     Row that was counted and never charged ran under no clock, so its figures are absent.
##
##   Absence stays in cell as NaN, and leaves this module as `Option` alone (IV.4).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, math, options]

import ./measures


const  #  Lay out cells of reading, and name absence.
  MEASURES = ord(Measure.high) + 1
  HEAD_ACT* = 0
  HEAD_NUMBER* = 1
  HEAD_CALLS* = 2
  HEAD_START* = 3
  HEAD_BROWSER* = 4
  HEAD_TASK* = 5
  HEAD_WHOLE* = 6
  HEADS* = HEAD_WHOLE + MEASURES
  COLUMN_CALLS* = 0
  COLUMN_OVER* = 1
  COLUMN_LONGEST* = 2
  COLUMN_CHARGES* = 3
  COLUMN_OWN* = 4
  COLUMN_WHOLE* = COLUMN_OWN + MEASURES
  COLUMNS* = COLUMN_WHOLE + MEASURES
  ABSENT* = NaN  ## Mark cell that holds nothing; accessor turns it into empty `Option`.


type  #  Define reading, its rows, and ring of readings.
  Unit* {.pure.} = enum  ## Define what one reading covers.
    Frame,  ## Cover time between two frames, wait too.
    Act,  ## Cover what person asked for, until its result stands.
    Run,  ## Cover one run of program, or of one of its commands.
    Call  ## Cover batch of calls, since clock cannot read one call.

  Row* = object  ## Define what one stage took inside one reading.
    calls*: int  ## Count times it ran, and what importer adds.
    calls_over*: int  ## Count calls that took longer than limit importer sets.
    ms_longest*: float  ## Give longest call that ended inside reading, 0 where none did.
    own*: Figures  ## Leave out stages that ran inside it; absent for stage only counted.
    whole*: Figures  ## Take them in.

  Task* = object  ## Define longest script that engine of page reports, in stage or not.
    name*: string  ## Name it as engine does, by target and event; empty where it names none.
    ms*: float

  Reading*[S: enum] = object  ## Define one frame, act, run or batch of calls.
    unit*: Unit
    act*: Option[S]  ## Name act by its stage, none for each other unit.
    number*: int  ## Count readings of that unit before it, since start.
    calls*: int  ## Count calls of batch, 1 for each other unit.
    ms_start*: float  ## Give clock as it opened.
    whole*: Figures  ## Take in all that it took, in stage or not.
    ms_browser*: Option[float]  ## Give style, layout and paint, on page alone.
    task*: Option[Task]
    rows*: array[S, Row]

  Ring*[S: enum] = object  ## Define last readings of one unit, oldest one replaced first.
    cells: seq[float]
    names: seq[string]  ## Name longest task of each reading.
    scratch: seq[float]  ## Hold times while they are sorted.
    count: int  ## Count readings since start, those replaced too.
    coverage: Coverages



#[ Ring ]#

func stride*[S: enum](t: typedesc[S]): int = HEADS + (ord(S.high) + 1) * COLUMNS
  ## Count cells of one reading.


func initRing*[S: enum](capacity: int, coverage: Coverages): Ring[S] =
  ## Make ring that keeps so many readings, all at once, so none allocates later.
  Ring[S](
    cells: newSeq[float](capacity * stride(S)),
    names: newSeq[string](capacity),
    scratch: newSeq[float](capacity),
    coverage: coverage,
  )


func capacity[S](ring: Ring[S]): int = ring.names.len
  ## Count readings that ring keeps at most.


func len*[S](ring: Ring[S]): int = min(ring.count, ring.capacity)
  ## Count readings that ring holds.


func count*[S](ring: Ring[S]): int = ring.count
  ## Count readings since start, those replaced too.


func index[S](ring: Ring[S], age: int): int = (ring.count - 1 - age) mod ring.capacity
  ## Locate reading by age, 0 for newest.


func cell*[S](ring: Ring[S]; age, offset: int): float =
  ## Read one cell of reading, by age and offset.
  ring.cells[ring.index(age) * stride(S) + offset]


func push*[S](ring: var Ring[S]): int =
  ## Open place of next reading, and give offset of its first cell.
  inc ring.count
  if ring.names[ring.index(0)].len > 0: ring.names[ring.index(0)] = ""  # Else JS copies text.
  ring.index(0) * stride(S)


func put*[S](ring: var Ring[S], offset: int, value: float) = ring.cells[offset] = value
  ## Write one cell by its offset in ring.


func putHead*[S](ring: var Ring[S]; age, head: int; value: float) =
  ## Write one cell of head of reading that stands already.
  ring.cells[ring.index(age)*stride(S)+head] = value


func putName*[S](ring: var Ring[S], age: int, name: string) = ring.names[ring.index(age)] = name
  ## Name longest task of reading.


func name*[S](ring: Ring[S], age: int): lent string = ring.names[ring.index(age)]
  ## Get name of longest task of reading, empty where engine names none.


func toOption(value: float): Option[float] =
  ## View cell as `Option`, empty where it holds nothing.
  if value.isNaN: none(float) else: some(value)


func opened*[S](ring: Ring[S], age: int): float = ring.cell(age, HEAD_START)
  ## Read clock as reading opened.


func closed*[S](ring: Ring[S], age: int): float =
  ## Read clock as reading closed.
  ring.opened(age) + ring.cell(age, HEAD_WHOLE + ord(Measure.Time))


func figures[S](ring: Ring[S]; age, offset: int; is_taken: bool): Figures =
  ## Read figures that start at offset of reading, each absent where none was taken.
  if not is_taken: return
  var values: Amounts
  for measure in Measure: values[measure] = ring.cell(age, offset + ord(measure))
  initFigures(values, ring.coverage)


func reading*[S](ring: Ring[S], unit: Unit, age: int): Option[Reading[S]] =
  ## Build form of one reading by age, none where ring holds none so old.
  if age < 0 or age >= ring.len: return none(Reading[S])
  let act = ring.cell(age, HEAD_ACT)
  var found = Reading[S](
    unit: unit,
    act: if act.isNaN: none(S) else: some(S(int(act))),
    number: int(ring.cell(age, HEAD_NUMBER)),
    calls: int(ring.cell(age, HEAD_CALLS)),
    ms_start: ring.opened(age),
    whole: ring.figures(age, HEAD_WHOLE, true),
    ms_browser: ring.cell(age, HEAD_BROWSER).toOption,
  )
  let ms_task = ring.cell(age, HEAD_TASK).toOption
  if ms_task.isSome:
    found.task = some(Task(name: ring.names[ring.index(age)], ms: ms_task.get))
  for stage in S:
    let
      row = HEADS + ord(stage) * COLUMNS
      calls = int(ring.cell(age, row + COLUMN_CALLS))
      is_taken = calls == 0 or ring.cell(age, row + COLUMN_CHARGES) > 0.0
    found.rows[stage] = Row(
      calls: calls,
      calls_over: int(ring.cell(age, row + COLUMN_OVER)),
      ms_longest: ring.cell(age, row + COLUMN_LONGEST),
      own: ring.figures(age, row + COLUMN_OWN, is_taken),
      whole: ring.figures(age, row + COLUMN_WHOLE, is_taken),
    )
  some(found)


func rest*[S](reading: Reading[S], measure: Measure): Option[float] =
  ## Get what no stage holds, so that rows and rest always sum to whole.
  ##   On page, that is browser, wait, and each script that no stage names.
  if reading.whole[measure].isNone: return none(float)
  var left = reading.whole[measure].get
  for row in reading.rows: left -= row.own[measure].get(0.0)  # Stage only counted holds none.
  some(left)



#[ Sums ]#

func locate(stage: int, measure: Measure, as_own: bool): int =
  ## Locate amount of stage, or of whole reading where stage is negative.
  if stage < 0: HEAD_WHOLE + ord(measure)
  else: HEADS + stage * COLUMNS + (if as_own: COLUMN_OWN else: COLUMN_WHOLE) + ord(measure)


func mean*[S](
  ring: Ring[S], stage: int, measure: Measure, as_own: bool, count: int
): Option[float] =
  ## Get mean of newest readings, none where there is none or measure is absent.
  let count_read = min(count, ring.len)
  if count_read <= 0 or ring.coverage[measure] == Coverage.Absent: return none(float)
  var sum = 0.0
  for age in 0..<count_read: sum += ring.cell(age, locate(stage, measure, as_own))
  some(sum / float(count_read))


func gather[S](ring: var Ring[S]; offset, count: int) =
  ## Sort one cell of each of newest readings into scratch.
  ring.scratch.setLen(count)
  for age in 0..<count: ring.scratch[age] = ring.cell(age, offset)
  ring.scratch.sort


func median*[S](
  ring: var Ring[S], stage: int, measure: Measure, as_own: bool, count: int
): Option[float] =
  ## Get median of newest readings, none where there is none or measure is absent.
  ##   Time under one step of clock reads 0 in most readings, so mean serves there (#724).
  let count_read = min(count, ring.len)
  if count_read <= 0 or ring.coverage[measure] == Coverage.Absent: return none(float)
  ring.gather(locate(stage, measure, as_own), count_read)
  let middle = count_read div 2
  some(
    if count_read mod 2 == 1: ring.scratch[middle]
    else: (ring.scratch[middle-1] + ring.scratch[middle]) / 2.0
  )


func slowest*[S](ring: Ring[S]): int =
  ## Get age of reading that took longest, -1 where ring is empty; newest one wins tie.
  result = -1
  var ms_most = 0.0
  for age in 0..<ring.len:
    let ms = ring.cell(age, locate(-1, Measure.Time, false))
    if result >= 0 and ms <= ms_most: continue
    result = age
    ms_most = ms


func shares*[S](ring: var Ring[S], marks: openArray[float], into: var openArray[float]) =
  ## Write share of readings that took at least each mark, marks in rising order.
  ##   Sorts times once, then walks both lists together, so curve of many marks costs one pass.
  let count = ring.len
  if count > 0: ring.gather(locate(-1, Measure.Time, false), count)
  var below = 0
  for index in 0..<min(marks.len, into.len):
    while below < count and ring.scratch[below] < marks[index]: inc below
    into[index] = if count == 0: 0.0 else: float(count - below) / float(count)
