## Draw lace: one grid of steps on ring, where each cell adds its four neighbours to itself.
##   Ring is `Step` of `teacher.nim`, and its steps are colours of threads.
##
##   Over prime count of steps 𝑚, 𝑚^𝑘 rounds do what one wide round does: each cell adds its four
##       neighbours at distance 𝑚^𝑘.
##     Reason: sum of five terms, raised to prime power, is sum of their powers modulo prime.
##     So digits of round in base 𝑚 say which wide rounds lead there, and round 187 takes 7 of them.
##     Lace opens at that round at once, where it is widest, and opens again after its last one.
##     Cost: ring size must be prime, so works build with `-d:teacher.modulus=5`.
##
##   Every colour changes in each round, so lace never flickers: WCAG 2.2, criterion 2.3.1.
##     Criterion allows at most three flashes in one second.
##     Round comes once in `SECONDS_ROUND`, and colours fade from one round to next.
##   So frame has little to do: colour of each pair of steps, then one shading.
##     Level of cell is pair of its steps, before and after, and changes with round alone.
##   Grid holds one byte for each cell, not one `Step`, since `Step` takes eight bytes on C.

{.experimental: "strictFuncs".}

import std/strformat

import ../teacher
import ./[faults, hoards, pictures, stages]


func distanceCopies(): int =
  ## Give largest power of ring size that leaves room for copies on both sides of sheet.
  result = 1
  while result * MODULUS * 4 <= SIDE: result *= MODULUS


const  #  Fix rounds, and pace of rounds.
  DISTANCE = distanceCopies()  ## Count cells from middle to furthest wide round that sheet holds.
  ROUND_FIRST* = DISTANCE + DISTANCE div 2
    ## Name round that lace opens at: five copies of one pattern, which touch and never cross.
  ROUND_LAST* = min(2 * DISTANCE - 1, HALF - 2)
    ## Name round that lace opens again after, while neighbours of its last cell are on sheet.
  SECONDS_ROUND* = 1.6  ## Count seconds from one round to next; colours fade over all of them.
  SECONDS_FRAME_MAX* = 0.1
    ## Bound time that one frame moves lace by, so page that slept takes one round and not many.
  CODES = ["171126", "f7efe0", "d98f8f", "8fb7c9", "c9a45c"]
    ## Hold code of colour of each step: ground, linen, rose, water and brass.

  #  Hold colour of each step before any turn.
  COLOURS = block:
    var colours: array[MODULUS, Colour]
    for step in 0..<MODULUS: colours[step] = CODES[step].toColour
    colours

# Validate that ring size is prime, and that each step has thread and each pair has level.
#   Lift limit of 5 with more codes; prime 16 or below keeps pairs under 256 levels.
static:
  doAssert MODULUS in [2, 3, 5],
    &"Ring size of lace should be prime up to 5, as `-d:teacher.modulus=5`; got `{MODULUS}`."
  doAssert ROUND_FIRST < ROUND_LAST,
    &"Sheet should have room for rounds; got `{ROUND_FIRST=}` and `{ROUND_LAST=}`."


type  #  Define lace and its parts.
  Grid* = array[CELLS, uint8]  ## Define step of each cell, row by row.

  Lace* = object  ## Define state of lace.
    sheet*: Sheet  ## Hold sheet; level of its cell is pair of steps, before and now.
    grids: array[2, Grid]  ## Hold grid of round before, and grid of round now.
    now: int  ## Name which grid holds round now.
    spare: Grid  ## Hold rounds between, while lace opens.
    round*: int  ## Count rounds from one cell to grid now.
    extents: array[2, int]  ## Hold count of cells from middle to furthest thread of each grid.
    reach*: int  ## Hold same count for sheet, where cells of last round still stand.
    seconds: float  ## Count seconds since round came.
    threads: array[MODULUS, Colour]  ## Hold colour of each step at turn of sheet.
    hoard*: Hoard[Levels]  ## Keep past states; `studios.nim` alone drops them.

func gridNow*(work: Lace): lent Grid = work.grids[work.now]
  ## Read grid of round now.



#[ Rounds ]#

func weave*(target: var Grid, source: Grid, reach: int) =
  ## Give target next round of source, over cells up to reach from middle.
  ##   Hot path of its round alone: linear in cells of reach, and allocates nothing.
  ##   Sum of five steps is reduced once, and equals chain of `⊕` (`tests/suites_works.nim`).
  for row in HALF - reach .. HALF + reach:
    for cell in row * SIDE + HALF - reach .. row * SIDE + HALF + reach:
      let sum = int(source[cell]) + int(source[cell-1]) + int(source[cell+1]) +
          int(source[cell-SIDE]) + int(source[cell+SIDE])
      target[cell] = uint8(sum mod MODULUS)


func initSpan(reach: int): Span =
  ## Make span of rows and columns up to reach from middle.
  result.row_first = HALF - reach
  result.row_last = HALF + reach
  result.column_first = result.row_first
  result.column_last = result.row_last


func spread(target: var Grid; source: Grid; distance, reach: int): int =
  ## Give target wide round of source: each cell within reach, and its four neighbours at distance.
  ##   Counts cells that it clears and walks, as steps.
  ##   Each cell gives its step away, so walk covers cells of source alone, and stays on sheet.
  for cell in 0..<CELLS: target[cell] = 0
  for row in HALF - reach .. HALF + reach:
    for cell in row * SIDE + HALF - reach .. row * SIDE + HALF + reach:
      if source[cell] == 0: continue
      for place in [cell, cell - distance, cell + distance, cell - distance * SIDE,
          cell + distance * SIDE]:
        target[place] = (target[place] + source[cell]) mod MODULUS
  CELLS + reach.initSpan.cells


func open*(target, spare: var Grid): int {.discardable.} =
  ## Give target round `ROUND_FIRST`, by wide rounds from one cell in middle of sheet; count steps.
  ##   Spare grid holds every other round between, and has no meaning after.
  for cell in 0..<CELLS: target[cell] = 0
  result = CELLS
  target[HALF*SIDE+HALF] = 1
  var
    (rounds, distance, reach) = (ROUND_FIRST, 1, 0)
    is_in_spare = false
  while rounds > 0:
    for _ in 1 .. rounds mod MODULUS:
      result += (if is_in_spare: target.spread(spare, distance, reach)
          else: spare.spread(target, distance, reach))
      is_in_spare = not is_in_spare
      reach += distance
    rounds = rounds div MODULUS
    distance *= MODULUS
  if is_in_spare: target = spare


func pair(work: var Lace): int =
  ## Give each cell that either grid reaches its pair of steps, before and now, as its level.
  ##   Counts cells that it walks, as steps of stage.
  let (before, now) = (1 - work.now, work.now)
  for row in HALF - work.reach .. HALF + work.reach:
    for cell in row * SIDE + HALF - work.reach .. row * SIDE + HALF + work.reach:
      work.sheet.levels[cell] = work.grids[before][cell] * MODULUS + work.grids[now][cell]
  work.reach.initSpan.cells


func walk(work: var Lace): int =
  ## Take next round, or open again after last one, and count steps of it.
  ##   Each walk covers what stood before too, so thread of older round never stays.
  let extent_before = max(work.extents)
  work.now = 1 - work.now
  if work.round == ROUND_LAST:
    work.round = ROUND_FIRST
    result = work.grids[work.now].open(work.spare)
  else:
    inc work.round
    let reach = max(work.round, work.extents[work.now])
    work.grids[work.now].weave(work.grids[1-work.now], reach)
    result = reach.initSpan.cells
  work.extents[work.now] = work.round
  work.reach = max(extent_before, max(work.extents))
  result += work.pair



#[ Faults of Shading ]#

type Place = object  ## Define cell by its row and column, for list that grows (`Fault.Grown`).
  row, column: int


template threadAt(step: int, turn: float): Colour =
  ## Give colour of step at turn; ground never turns.
  ##   Template, since page copies object that routine only passes on.
  COLOURS[step].turned(if step == 0: 0.0 else: turn)


func pixelAgain(before, now: int; share, turn: float): uint32 {.noinline.} =
  ## Derive colour of pair again, from codes on (`Fault.Repeated`).
  mixed(before.threadAt(turn), now.threadAt(turn), share).toPixel

func levelsTaken(work: Lace): Levels = work.sheet.levels
  ## Return whole grid of levels by value (`Fault.Copied`).

func colourCalled(palette: Palette, level: uint8): uint32 {.noinline.} = palette[level]
  ## Read colour of level through call that compiler may not put inline (`Fault.Called`).


func passRow(sheet: var Sheet; row: int; span: Span) =
  ## Take colours of row through storage of its own, new for each row (`Fault.Built`).
  when defined(js):
    var pixels_row: array[SIDE, uint32]  # Typed array, new for each row.
  else:
    var pixels_row = newSeq[uint32](SIDE)  # New storage on heap for each row.
  for column in span.column_first..span.column_last:
    pixels_row[column] = sheet.pixels[row*SIDE+column]
  for column in span.column_first..span.column_last:
    sheet.pixels[row*SIDE+column] = pixels_row[column]


func shadeFaulted(
  work: var Lace; levels: Levels; span: Span; share: float; faults: Faults
): int =
  ## Shade cells of span in one walk that holds each fault of set, and count steps.
  ##   Each cell meets each fault, so faults compound.
  ##   Answers that two faults give for one cell are equal, and `and` keeps compiler from dropping
  ##       either one.
  let
    is_called = Fault.Called in faults
    is_repeated = Fault.Repeated in faults
    is_searched = Fault.Searched in faults
  if Fault.Filled in faults:
    for cell in span.cellsWalked: work.sheet.pixels[cell] = 0

  template shadeCell(cell: int) =
    ## Give cell colour of its level, through each fault that asks for it.
    let level = levels[cell]
    var pixel = (if is_called: colourCalled(work.sheet.palette, level) else:
      work.sheet.palette[level])
    if is_searched:
      let place = level.placeSearched
      pixel = pixel and work.sheet.palette[place]
      result += place + 1  # Walk compares each level up to its own.
    if is_repeated:
      pixel = pixel and pixelAgain(int(level) div MODULUS, int(level) mod MODULUS, share,
        work.sheet.turn)
    work.sheet.pixels[cell] = pixel

  if Fault.Grown in faults:
    var listed: seq[Place]
    for row in span.row_first..span.row_last:
      for column in span.column_first..span.column_last:
        let place = Place(row: row, column: column)
        listed.add place
    for i in 0..<listed.len: shadeCell(listed[i].row * SIDE + listed[i].column)
  else:
    for cell in span.cellsWalked: shadeCell(cell)
  if Fault.Built in faults:
    for row in span.row_first..span.row_last: work.sheet.passRow(row, span)

  # Count one step for each cell coloured, zeroed, listed, passed on or derived again.
  result += span.cells * (1 + ord(is_repeated) + ord(Fault.Filled in faults) +
      ord(Fault.Grown in faults) + ord(Fault.Built in faults))


func shadeTaken(work: var Lace; span: Span; share: float; faults: Faults): int {.noinline.} =
  ## Shade one row of cells from whole grid of levels, which came by value (`Fault.Copied`).
  ##   Call stays out of line, so copy takes stack of this routine alone.
  let levels = work.levelsTaken
  work.shadeFaulted(levels, span, share, faults)


func shade(work: var Lace; span: Span; share: float; faults: Faults): int =
  ## Shade cells of span, and count steps of it.
  ##   Shading of every sheet serves lean frame, search of palette, and span of whole sheet.
  ##   Each row takes copy of whole grid under `Fault.Copied`, as page copied whole scene for each
  ##       object that it asked about (#1698).
  if faults * (FAULTS_ITEM - {Fault.Overrun}) == {}: work.sheet.shade(span, faults)
  elif Fault.Copied in faults:
    var steps = 0
    for row in span.row_first..span.row_last: steps += work.shadeTaken(span.row(row), share, faults)
    steps
  else: work.shadeFaulted(work.sheet.levels, span, share, faults)



#[ Frame ]#

func toShare(seconds: float): float =
  ## Give share of fade at seconds of round, slow at both ends, i.e. 𝑡²(3 − 2𝑡).
  let t = seconds / SECONDS_ROUND
  t * t * (3 - 2 * t)


func turnThreads*(work: var Lace, by: float) =
  ## Turn colour of each thread.
  work.sheet.turn += by
  for step in 0..<MODULUS: work.threads[step] = step.threadAt(work.sheet.turn)


func fade(work: var Lace, share: float): int =
  ## Give each pair of steps its colour at share of fade, and count pairs as steps.
  for before in 0..<MODULUS:
    for now in 0..<MODULUS:
      work.sheet.palette[before*MODULUS+now] =
        toPixelMixed(work.threads[before], work.threads[now], share)
  MODULUS * MODULUS


func compute*(work: var Lace, seconds: float, faults: Faults): int =
  ## Take next round where seconds bring it, and count steps of it; most frames bring none.
  ##   Frame with no round pairs both grids again under `Fault.Unchanged`, and rests else.
  ##   Other faults of lace stand in shading.
  work.seconds += min(seconds, SECONDS_FRAME_MAX)
  if work.seconds < SECONDS_ROUND:
    return (if Fault.Unchanged in faults: work.pair else: 0)
  work.seconds -= SECONDS_ROUND
  work.walk


func keep*(work: var Lace): int = work.hoard.keep(work.sheet.levels)
  ## Keep levels of this frame (`Fault.Hoarded`); copy is no step.


func spanShaded(work: Lace, faults: Faults): Span =
  ## Give span of cells that frame shades: those that lace reaches, or all (`Fault.Overrun`).
  ##   Each field is written by itself, since page copies span that one expression picks of two.
  let
    is_whole = Fault.Overrun in faults
    first = (if is_whole: 0 else: HALF - work.reach)
    last = (if is_whole: SIDE - 1 else: HALF + work.reach)
  result.row_first = first
  result.row_last = last
  result.column_first = first
  result.column_last = last


func colour*(work: var Lace, faults: Faults): int =
  ## Give each pair of steps its colour now, and shade sheet; count steps.
  ##   Hot path: linear in cells of reach; lean frame copies nothing and allocates nothing.
  let share = work.seconds.toShare
  result = work.fade(share)
  result += work.shade(work.spanShaded(faults), share, faults)


template colourStaged(work: var Lace; faults: Faults; timed: untyped) =
  ## Colour sheet in one stage, or in stage for each row (`Fault.Clocked`).
  if Fault.Clocked in faults:
    timed(Stage.Colour, work.fade(work.seconds.toShare))
    let span = work.spanShaded(faults)
    for row in span.row_first..span.row_last:
      timed(Stage.Colour, work.shade(span.row(row), work.seconds.toShare, faults))
  else: timed(Stage.Colour, work.colour(faults))


template answerStaged*(work: var Lace, by: float, faults: Faults, timed: untyped) =
  ## Turn colours, and shade sheet at once (`Fault.Bursting`).
  work.turnThreads(by)
  work.colourStaged(faults, timed)


template drawStaged*(
  work: var Lace; seconds: float; turns: openArray[float]; faults: Faults; timed: untyped
) =
  ## Draw next frame, after seconds, with each turn of colours that person asked for since.
  ##   Colours fade in each frame, so each frame colours its pairs, turned or not.
  if seconds > 0: timed(Stage.Compute, work.compute(seconds, faults))
  if Fault.Hoarded in faults: timed(Stage.Keep, work.keep)

  # Answer turns of colours: once for all of them, or each at once.
  for by in turns:
    if Fault.Bursting in faults: work.answerStaged(by, faults, timed)
    else: work.turnThreads(by)
  work.colourStaged(faults, timed)


func draw*(work: var Lace, seconds: float, turns: openArray[float], faults: Faults) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  work.drawStaged(seconds, turns, faults, untimed)


func prepare*(work: var Lace) =
  ## Open lace at its first round, before its first frame.
  work.sheet.palette[0] = COLOURS[0].toPixel
  work.sheet.prepare
  work.threads = COLOURS
  work.round = ROUND_FIRST
  work.reach = ROUND_FIRST
  for grid in 0..work.grids.high:
    work.grids[grid].open(work.spare)
    work.extents[grid] = ROUND_FIRST
  discard work.pair
