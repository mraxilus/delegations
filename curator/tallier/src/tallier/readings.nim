## Define reading of one unit of work, and ring that keeps last ones of each unit.
##   Reading is form that importer draws, prints or tests. It holds no word and no colour.
##     It covers one frame, one act, one run or one batch of calls, with row for each stage.
##   Ring keeps readings as flat floats, and builds form only where somebody asks for it.
##     So tally that closes 120 frames in second makes no object, and panel pays for what it reads.
##     Cost: row is found by column number, which this module alone knows.
##
##   Ring lays out cells by column: each cell of all its readings, then next cell of all.
##     | Columns              | Hold                                                        |
##     |----------------------|-------------------------------------------------------------|
##     | `HEAD_ACT` ..        | act, number, calls, start, browser, scripts of engine, and  |
##     |                      | clock as last stage of it closed                            |
##     | `HEAD_WHOLE` ..      | all that reading took, one column for each measure          |
##     | `HEADS` ..           | rows, one for each stage, each of `COLUMNS` columns         |
##   Row holds calls, calls over limit, longest call and charges, then its own amounts and whole
##       ones.
##     Row that was counted and never charged ran under no clock, so its figures are absent.
##   So sum over readings walks one column, whose cells lie side by side.
##     Rejected: one reading after other, where each step of sum missed cache: 30 sums over 2,048
##         readings took 1.1 ms in Chromium.
##     Cost: reading that closes writes cells that lie far apart.
##   Ring keeps whole times of more readings than rows, since curve of times covers longer.
##
##   Absence stays in cell as NaN, and leaves this module as `Option` alone (IV.4).

{.experimental: "strictFuncs".}

import std/[math, options]

import ./measures


const  #  Lay out cells of reading, and name absence.
  MEASURES = ord(Measure.high) + 1
  HEAD_ACT* = 0
  HEAD_NUMBER* = 1
  HEAD_CALLS* = 2
  HEAD_START* = 3
  HEAD_BROWSER* = 4
  HEAD_TASK* = 5
  HEAD_TASKS* = 6
  HEAD_SCRIPTS* = 7
  HEAD_LEFT* = 8
  HEAD_WHOLE* = 9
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

  Part* {.pure.} = enum  ## Define what sums take of reading beside its stages.
    Rest,  ## Take what no stage holds, as `rest` gives it.
    Browser  ## Take style, layout and paint, as `ms_browser` gives them: time alone, on page alone.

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
    ms_browser*: Option[float]
      ## Give at most style, layout and paint that engine does after script of frame, on page alone.
      ##   Script that no stage names, and that runs right after frame, counts there too.
      ##   Layout that stage forces counts in that stage instead.
    ms_tasks*: Option[float]  ## Add up long tasks, none where engine reports no such task.
    ms_scripts*: Option[float]  ## Add up scripts that engine names, none where it names none.
    task*: Option[Task]
    rows*: array[S, Row]

  Ring*[S: enum] = object  ## Define last readings of one unit, oldest one replaced first.
    capacity: int  ## Bound readings kept with their rows.
    cells: seq[float]  ## Hold `capacity` cells of each column, column after column.
    times: seq[float]  ## Hold whole time of last readings, more of them than cells hold.
    names: seq[string]  ## Name longest task of each reading.
    scratch: seq[float]  ## Hold values while their median is searched.
    count: int  ## Count readings since start, those replaced too.
    coverage: Coverages



#[ Ring ]#

func stride*[S: enum](t: typedesc[S]): int = HEADS + (ord(S.high) + 1) * COLUMNS
  ## Count columns of one reading.


func remake*[T](list: var seq[T], count: Natural): int =
  ## Make list of so many empty cells where it holds another count, and give blocks made.
  ##   List that holds that count already keeps its cells, so caller writes each one it reads.
  ##   Rejected: `list = newSeq[T](count)`, which copies whole list once more on page (read in JS).
  if list.len == count: return 0
  when not defined(js): list.reset  # Else Nim keeps old block: none counts, and none goes back.
  newSeq(list, count)
  1


func prepare*[S: enum](
  ring: var Ring[S]; capacity, capacity_times: int; coverage: Coverages
): int =
  ## Clear ring for so many readings and times of so many, and give blocks made.
  ##   Lists stand from here on, so no reading allocates later.
  ##   Press of person can start tally and so run this, so it copies no list.
  result = ring.cells.remake(capacity * stride(S)) + ring.times.remake(capacity_times) +
    ring.names.remake(capacity)
  if ring.capacity != capacity:  # Median takes readings with rows alone, and leaves any length.
    result += ring.scratch.remake(capacity)
  ring.capacity = capacity
  ring.count = 0
  ring.coverage = coverage


func len*[S](ring: Ring[S]): int = min(ring.count, ring.capacity)
  ## Count readings that ring holds with their rows.


func lenTimes*[S](ring: Ring[S]): int = min(ring.count, ring.times.len)
  ## Count readings whose whole time ring holds.


func count*[S](ring: Ring[S]): int = ring.count
  ## Count readings since start, those replaced too.


func index[S](ring: Ring[S], age: int): int = (ring.count - 1 - age) mod ring.capacity
  ## Locate reading by age, 0 for newest.


func cell*[S](ring: Ring[S]; age, column: int): float =
  ## Read one cell of reading, by age and column.
  ring.cells[column * ring.capacity + ring.index(age)]


func put*[S](ring: var Ring[S]; age, column: int; value: float) =
  ## Write one cell of reading that stands already.
  ring.cells[column*ring.capacity+ring.index(age)] = value


func push*[S](ring: var Ring[S], ms: float): int =
  ## Open place of next reading, whose whole time is given, and give index of it.
  ##   Its cells hold what stood there, so caller writes each one (`putAt`).
  inc ring.count
  ring.times[(ring.count-1) mod ring.times.len] = ms
  result = ring.index(0)
  if ring.names[result].len > 0: ring.names[result] = ""  # Else JS copies text.


func putAt*[S](ring: var Ring[S]; index, column: int; value: float) {.inline.} =
  ## Write one cell of reading at index that `push` gave.
  ring.cells[column*ring.capacity+index] = value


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


func figures[S](ring: Ring[S]; age, column: int; is_taken: bool): Figures =
  ## Read figures that start at column of reading, each absent where none was taken.
  if not is_taken: return
  var values: Amounts
  for measure in Measure: values[measure] = ring.cell(age, column + ord(measure))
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
    ms_tasks: ring.cell(age, HEAD_TASKS).toOption,
    ms_scripts: ring.cell(age, HEAD_SCRIPTS).toOption,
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

type Asked* = object  ## Define which amounts sum takes, of which readings.
  stage: int  ## Give ordinal of stage, or -1 for whole reading and for part of it.
  part: Option[Part]
  measure: Measure
  as_own: bool  ## Leave out stages that ran inside it.
  as_ran: bool  ## Take readings alone in which stage ran.
  count: int  ## Bound newest readings.
  ms_least: float  ## Take readings alone that took so long.


func ask*(
  stage: int, measure: Measure; as_own, as_ran: bool; count: int, ms_least: float
): Asked =
  ## Say which amounts sum takes, for templates of tally, whose parameters share names of fields.
  Asked(
    stage: stage,
    measure: measure,
    as_own: as_own,
    as_ran: as_ran,
    count: count,
    ms_least: ms_least
  )


func ask*(part: Part, measure: Measure, count: int, ms_least: float): Asked =
  ## Say so for part of reading that is no stage.
  Asked(stage: -1, part: some(part), measure: measure, count: count, ms_least: ms_least)


func column(asked: Asked): int =
  ## Locate column of amount; that of rest holds whole, which stages are then taken from.
  if asked.part == some(Part.Browser): return HEAD_BROWSER
  if asked.stage < 0: return HEAD_WHOLE + ord(asked.measure)
  HEADS + asked.stage * COLUMNS + (if asked.as_own: COLUMN_OWN else: COLUMN_WHOLE) +
      ord(asked.measure)


iterator places[S](ring: Ring[S], asked: Asked): int =
  ## Yield place of each reading asked for, in order that column holds them.
  ##   Order is nothing to sum, so walk over whole ring starts where column does.
  ##   Reading in which stage was only counted holds no figure for it, so walk passes it by.
  ##     It passes by reading too whose share of browser never came.
  let
    count = min(asked.count, ring.len)
    first = if count == ring.len: 0 else: ring.index(count - 1)
    at_time = (HEAD_WHOLE + ord(Measure.Time)) * ring.capacity
    at_browser = HEAD_BROWSER * ring.capacity
    at_row = (HEADS + max(asked.stage, 0) * COLUMNS) * ring.capacity
    at_calls = at_row + COLUMN_CALLS * ring.capacity
    at_charges = at_row + COLUMN_CHARGES * ring.capacity
    is_whole = asked.stage < 0
    is_browser = asked.part == some(Part.Browser)
    is_missing = ring.coverage[asked.measure] == Coverage.Absent or
      (is_browser and asked.measure != Measure.Time)
  if not is_missing:
    var place = first
    for _ in 0..<count:
      let
        is_slow = asked.ms_least <= 0.0 or ring.cells[at_time+place] >= asked.ms_least
        is_taken =
          if is_whole: not is_browser or not ring.cells[at_browser+place].isNaN
          else:
            ring.cells[at_charges+place] > 0.0 or
              (not asked.as_ran and ring.cells[at_calls+place] == 0.0)
      if is_slow and is_taken: yield place
      inc place
      if place == ring.capacity: place = 0


iterator amounts[S](ring: Ring[S], asked: Asked): float =
  ## Yield amount of each reading asked for.
  ##   Rest reads cell of each stage, in order that `rest` takes them, so both agree.
  ##     It has walk of its own, so no other sum asks for it at each reading.
  let at = asked.column * ring.capacity
  if asked.part == some(Part.Rest):
    for place in ring.places(asked):
      var left = ring.cells[at+place]
      for stage in S:
        let column = HEADS + ord(stage) * COLUMNS + COLUMN_OWN + ord(asked.measure)
        left -= ring.cells[column*ring.capacity+place]
      yield left
  else:
    for place in ring.places(asked): yield ring.cells[at+place]


func mean*[S](ring: Ring[S], asked: Asked): Option[float] =
  ## Get mean of amounts asked for, none where there is none.
  var
    sum = 0.0
    count = 0
  for amount in ring.amounts(asked):
    sum += amount
    inc count
  if count == 0: none(float) else: some(sum / float(count))


func most*[S](ring: Ring[S], asked: Asked): Option[float] =
  ## Get largest of amounts asked for, none where there is none.
  var
    found = NegInf
    is_found = false
  for amount in ring.amounts(asked):
    found = max(found, amount)
    is_found = true
  if is_found: some(found) else: none(float)


func select(values: var seq[float], rank: int): float =
  ## Get value that would stand at rank if values were sorted; none before it is larger then.
  ##   Splits part that holds rank until one value is left, so it takes few passes and no block.
  ##     `sort` of standard library makes block each time, which count of blocks would show.
  ##   Cost: list made against this choice of pivot takes pass for each value.
  var
    first = 0
    last = values.high
  while first < last:
    let pivot = values[rank]
    var
      i = first
      j = last
    while i <= j:
      while values[i] < pivot: inc i
      while pivot < values[j]: dec j
      if i > j: break
      swap(values[i], values[j])
      inc i
      dec j
    if j < rank: first = i
    if rank < i: last = j
  values[rank]


func median*[S](ring: var Ring[S], asked: Asked): Option[float] =
  ## Get median of amounts asked for, none where there is none.
  ##   Time under one step of clock reads 0 in most readings, so mean serves there (#724).
  ring.scratch.setLen(0)
  for amount in ring.amounts(asked): ring.scratch.add amount
  let count = ring.scratch.len
  if count == 0: return none(float)
  let
    middle = count div 2
    upper = ring.scratch.select(middle)
  if count mod 2 == 1: return some(upper)
  var lower = NegInf
  for index in 0..<middle: lower = max(lower, ring.scratch[index])
  some((lower + upper) / 2.0)


func slowest*[S](ring: Ring[S], unit: Unit): Option[Reading[S]] =
  ## Build form of reading that took longest, none where ring is empty; newest one wins tie.
  var
    age_most = 0
    ms_most = NegInf
  for age in 0..<ring.len:
    let ms = ring.cell(age, HEAD_WHOLE + ord(Measure.Time))
    if ms <= ms_most: continue
    age_most = age
    ms_most = ms
  ring.reading(unit, age_most)


func times*[S](ring: Ring[S], into: var openArray[float]): int =
  ## Write whole times of newest readings, oldest one first, and give count of them.
  result = min(into.len, ring.lenTimes)
  for place in 0..<result:
    into[place] = ring.times[(ring.count - result + place) mod ring.times.len]


func shares*[S](ring: Ring[S], marks: openArray[float], into: var openArray[float]): int =
  ## Write share of readings that took at least each mark, marks in rising order.
  ##   Gives count of readings shared among, and writes nothing where that is 0.
  ##   Counts each reading once, at highest mark that it reached, then sums counts downwards.
  ##     So it sorts nothing and makes no block.
  result = ring.lenTimes
  if result == 0: return
  let count = min(marks.len, into.len)
  for index in 0..<count: into[index] = 0.0
  for place in 0..<result:
    var
      reached = 0  # Marks below this one were reached, and marks from next one on were not.
      missed = count
    while reached < missed:
      let middle = (reached + missed) div 2
      if marks[middle] <= ring.times[place]: reached = middle + 1
      else: missed = middle
    if reached > 0: into[reached-1] += 1.0
  for index in countdown(count - 2, 0): into[index] += into[index+1]
  for index in 0..<count: into[index] /= float(result)
