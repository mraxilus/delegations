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
import ./[forms, hoards, pictures, stages]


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
  ## Make span of rows up to reach from middle.
  result.first = HALF - reach
  result.last = HALF + reach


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



#[ Forms of Shading ]#

template threadAt(step: int, turn: float): Colour =
  ## Give colour of step at turn; ground never turns.
  ##   Template, since page copies object that routine only passes on.
  COLOURS[step].turned(if step == 0: 0.0 else: turn)


func pixelAgain(before, now: int; share, turn: float): uint32 {.noinline.} =
  ## Derive colour of pair again, from codes on (`Form.Repeated`).
  mixed(before.threadAt(turn), now.threadAt(turn), share).toPixel

func levelsTaken(work: Lace): Levels = work.sheet.levels
  ## Return whole grid of levels by value (`Form.Copied`).

func colourCalled(palette: Palette, level: uint8): uint32 {.noinline.} = palette[level]
  ## Read colour of level through call that compiler may not put inline (`Form.Called`).


func shadeForm(work: var Lace, share: float, form: Form): int =
  ## Shade cells that lace reaches, and count steps of it.
  ##   Hot path: linear in cells of reach; lean form copies nothing and allocates nothing.
  let span = work.reach.initSpan

  template eachCell(cell, body: untyped) =
    ## Run body for each cell of span.
    for row in span.first..span.last:
      for cell in row * SIDE + span.first .. row * SIDE + span.last: body

  result = span.cells
  case form
  of Form.Copied:
    let levels = work.levelsTaken
    eachCell(cell): work.sheet.pixels[cell] = work.sheet.palette[levels[cell]]
  of Form.Built:
    for row in span.first..span.last:
      when defined(js):
        var pixels_row: array[SIDE, uint32]  # Typed array, new for each row.
      else:
        var pixels_row = newSeq[uint32](SIDE)  # New storage on heap for each row.
      for column in span.first..span.last:
        pixels_row[column] = work.sheet.palette[work.sheet.levels[row*SIDE+column]]
      for column in span.first..span.last: work.sheet.pixels[row*SIDE+column] = pixels_row[column]
    result += span.cells  # Each cell goes into row, and then onto sheet.
  of Form.Filled:
    eachCell(cell): work.sheet.pixels[cell] = 0
    result += work.sheet.shade(span, form)
  of Form.Called:
    eachCell(cell):
      work.sheet.pixels[cell] = colourCalled(work.sheet.palette, work.sheet.levels[cell])
  of Form.Overrun: result = work.sheet.shade(SPAN_WHOLE, form)
  of Form.Repeated:
    eachCell(cell):
      let (level, turn) = (int(work.sheet.levels[cell]), work.sheet.turn)
      work.sheet.pixels[cell] = pixelAgain(level div MODULUS, level mod MODULUS, share, turn)
    result += span.cells  # Each cell derives its colour, and then takes it.
  of Form.Lean, Form.Searched, Form.Unread, Form.Bursting, Form.Hoarded, Form.LaidOut,
      Form.Rebuilt, Form.Blurred, Form.ReadBack:
    result = work.sheet.shade(span, form)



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


func compute*(work: var Lace, seconds: float, form: Form): int =
  ## Take next round where seconds bring it, and count steps of it; most frames bring none.
  ##   Fault of lace stands in shading, so form changes nothing here.
  work.seconds += min(seconds, SECONDS_FRAME_MAX)
  if work.seconds < SECONDS_ROUND: return
  work.seconds -= SECONDS_ROUND
  work.walk


func keep*(work: var Lace): int = work.hoard.keep(work.sheet.levels)
  ## Keep levels of this frame (`Form.Hoarded`); copy is no step.


func colour*(work: var Lace, form: Form): int =
  ## Give each pair of steps its colour now, and shade sheet; count steps.
  let share = work.seconds.toShare
  result = work.fade(share)
  result += work.shadeForm(share, form)


template answerStaged*(work: var Lace, by: float, timed: untyped) =
  ## Turn colours, and shade sheet at once (`Form.Bursting`).
  work.turnThreads(by)
  timed(Stage.Colour, work.colour(Form.Bursting))


template drawStaged*(
  work: var Lace; seconds: float; turns: openArray[float]; form: Form; timed: untyped
) =
  ## Draw next frame, after seconds, with each turn of colours that person asked for since.
  ##   Colours fade in each frame, so each frame colours its pairs, turned or not.
  if seconds > 0: timed(Stage.Compute, work.compute(seconds, form))
  if form == Form.Hoarded: timed(Stage.Keep, work.keep)

  # Answer turns of colours: once for all of them, or each at once.
  for by in turns:
    if form == Form.Bursting: work.answerStaged(by, timed)
    else: work.turnThreads(by)
  timed(Stage.Colour, work.colour(form))


func draw*(work: var Lace, seconds: float, turns: openArray[float], form: Form) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  work.drawStaged(seconds, turns, form, untimed)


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
