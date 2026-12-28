## Draw Julia set of 𝑧 ↦ 𝑧² + 𝑐: picture whose each cell comes from one long sum.
##   Each cell starts at its own 𝑧, and its level counts turns of map until |𝑧| passes 2.
##   Number 𝑐 drifts on small circle, so spirals wind and unwind.
##
##   Set has point symmetry, i.e. −𝑧 and 𝑧 have one next value.
##     So frame walks upper half of sheet, and writes each level twice.
##     Cost: middle of sheet stands between cells, never on one, or halves would not match.
##   Two numbers stand for 𝑧 in hot loop, and not one object.
##     Page copies object that routine returns, and that is `Fault.Copied` here.

{.experimental: "strictFuncs".}

import std/math

import ./[faults, hoards, pairs, pictures, stages]


const  #  Fix view, drift and turns of map.
  TURNS_MAX* = 96  ## Bound turns of map for one cell.
  LEVELS_TURN* = 2  ## Raise level by this for each turn, so last level is 192.
  WIDTH_VIEW = 3.2  ## Give width of view on plane of 𝑧.
  TURNS_SECOND = 1 / 26  ## Turn drift by this share of its circle in each second.
  NUMBERS = 16  ## Count numbers of wide value, as value of algebra with 16 bases holds them.

type  #  Define Julia set and its parts.
  Wide = array[NUMBERS, float]  ## Define number inside wide value, whose rest is zero.

  Complex* = object  ## Define complex number by its two parts.
    real*, imaginary*: float

  Julia* = object  ## Define state of Julia set.
    sheet*: Sheet
    angle*: float  ## Hold place on circle of drift, in whole turns.
    hoard*: Hoard[Levels]  ## Keep past states; `studios.nim` alone drops them.
    wide: Wide  ## Hold one storage for all cells, which `Fault.Filled` alone fills.


func straight(share: float): float =
  ## Give place of level on ramp, so that last turn of map takes last colour.
  min(share * float(LEVELS_MAX - 1) / (LEVELS_TURN * TURNS_MAX), 1)


const RAMP = constructRamp(
  [
    Stop(place: 0, code: "0b1026"),
    Stop(place: 0.05, code: "0b1026"),
    Stop(place: 0.11, code: "14305c"),
    Stop(place: 0.2, code: "1f6f8b"),
    Stop(place: 0.38, code: "6cc3b0"),
    Stop(place: 0.6, code: "f3e9c6"),
    Stop(place: 0.8, code: "e08a4f"),
    Stop(place: 1, code: "3a0f2b")
  ],
  straight
)
  ## Hold colours of turns, from deep water to ember.
  ##   First turns keep ground, so edge of sheet never shows on page.



#[ Map ]#

func toConstant*(angle: float): Complex =
  ## Give 𝑐 at place on circle of drift.
  result.real = -0.77 + 0.02 * cos(TAU * angle)
  result.imaginary = 0.17 + 0.02 * sin(TAU * angle)


func place*(cell: int, side: static int = SIDE): float {.inline.} =
  ## Give place on plane of row or column, on sheet with so many cells to side.
  ##   Middle stands between two cells.
  (float(cell) - (side - 1) / 2) * (WIDTH_VIEW / side)


func turnsLean*(x, y: float; c: Complex): int {.inline.} =
  ## Count turns of map from 𝑥 + 𝑖𝑦 until |𝑧| passes 2, up to `TURNS_MAX`.
  ##   Hot path: runs once for each pair of cells, copies nothing and allocates nothing.
  let (c_real, c_imaginary) = (c.real, c.imaginary)
  var
    (x, y) = (x, y)
    (x_squared, y_squared) = (x * x, y * y)
  while result < TURNS_MAX and x_squared + y_squared < 4:
    y = 2 * x * y + c_imaginary
    x = x_squared - y_squared + c_real
    x_squared = x * x
    y_squared = y * y
    inc result



#[ Faults of Map ]#

func initComplex(real, imaginary: float): Complex {.noinline.} =
  ## Give start of cell by value (`Fault.Copied`).
  ##   Constructor stays, since page copies what it returns; fields written into `result` are none.
  Complex(real: real, imaginary: imaginary)


func fill(wide: var Wide; x, y: float) {.noinline.} =
  ## Fill wide value with zeros, then write 𝑥 and 𝑦 in it (`Fault.Filled`).
  ##   Call stays out of line, since compiler drops zeros that it sees nobody read.
  for number in wide.mitems: number = 0
  wide[0] = x
  wide[1] = y


func realNext(x_squared, y_squared, c_real: float): float {.noinline.} =
  ## Give real part of next 𝑧 through call that compiler may not put inline (`Fault.Called`).
  x_squared - y_squared + c_real

func imaginaryNext(x, y, c_imaginary: float): float {.noinline.} = 2 * x * y + c_imaginary
  ## Give imaginary part of next 𝑧 through such call (`Fault.Called`).


func turnsFaulted(
  steps: var int; x, y: float; c: Complex; is_called, is_overrun: static bool
): int =
  ## Count turns of one cell with faults that stand inside turn, i.e. same count as `turnsLean`.
  ##   Adds one step beside each turn that it takes, so steps go where loop goes.
  ##   Compiler makes one routine for each pair of answers, so no turn asks for its faults.
  ##     Reason: on page, questions in each turn took more time than most faults do.
  let (c_real, c_imaginary) = (c.real, c.imaginary)
  var
    (x, y) = (x, y)
    (x_squared, y_squared) = (x * x, y * y)

  template turn() =
    ## Give 𝑧 its next value, through two calls or in place.
    y = (when is_called: imaginaryNext(x, y, c_imaginary) else: 2 * x * y + c_imaginary)
    x = (when is_called: realNext(x_squared, y_squared, c_real)
        else: x_squared - y_squared + c_real)
    x_squared = x * x
    y_squared = y * y
    inc steps

  when is_overrun:
    for _ in 0..<TURNS_MAX:  # Goes on to last turn; |𝑧| past 2 never comes back, as |𝑐| is less.
      if x_squared + y_squared < 4: inc result
      turn()
  else:
    while result < TURNS_MAX and x_squared + y_squared < 4:
      turn()
      inc result


func countFaulted(work: var Julia, faults: Faults): int =
  ## Count turns of cells in one walk that holds each fault of set, and count steps.
  ##   Turn meets faults that stand inside it, and cell meets rest, so faults compound.
  ##   Symmetry gives lower half its levels, and `Fault.Repeated` counts each of them again.
  ##   Cell is copied once, and not at each turn.
  ##     Reason: copy at each turn past |𝑧| of 2 took page 1.3 s for one frame, and up to 6 s in
  ##         larger stack, so nobody could take faults out again.
  let
    c = work.angle.toConstant
    is_copied = Fault.Copied in faults
    is_built = Fault.Built in faults
    is_grown = Fault.Grown in faults
    is_filled = Fault.Filled in faults
    is_called = Fault.Called in faults
    is_overrun = Fault.Overrun in faults
    is_repeated = Fault.Repeated in faults
    cells = (if is_repeated: CELLS else: HALF * SIDE)
  var
    steps = 0
    listed: seq[Complex]
  if is_grown:
    for cell in 0..<cells:
      let start = Complex(real: place(cell mod SIDE), imaginary: place(cell div SIDE))
      listed.add start
  for cell in 0..<cells:
    var
      x = (if is_grown: listed[cell].real else: place(cell mod SIDE))
      y = (if is_grown: listed[cell].imaginary else: place(cell div SIDE))
    if is_copied:
      let z = initComplex(x, y)
      (x, y) = (z.real, z.imaginary)
    if is_built:
      let pair = initPair(x, y)  # New storage for each cell.
      (x, y) = (pair[0], pair[1])
    if is_filled:
      work.wide.fill(x, y)
      (x, y) = (work.wide[0], work.wide[1])
    let turns =
      if is_called and is_overrun: steps.turnsFaulted(x, y, c, is_called = true, is_overrun = true)
      elif is_called: steps.turnsFaulted(x, y, c, is_called = true, is_overrun = false)
      elif is_overrun: steps.turnsFaulted(x, y, c, is_called = false, is_overrun = true)
      else: turnsLean(x, y, c)
    if not (is_called or is_overrun): steps += turns
    work.sheet.levels[cell] = uint8(LEVELS_TURN * turns)
    if not is_repeated: work.sheet.levels[CELLS-1-cell] = uint8(LEVELS_TURN * turns)
  steps + cells * (ord(is_grown) + ord(is_filled) * NUMBERS)



#[ Frame ]#

func countTurns(work: var Julia): int =
  ## Count turns of each cell of upper half, and give level to it and to its mirror.
  ##   Steps are turns of map, so sum of them is count of steps too.
  let c = work.angle.toConstant
  for row in 0..<HALF:
    let y = row.place
    for column in 0..<SIDE:
      let
        cell = row * SIDE + column
        turns = turnsLean(column.place, y, c)
        level = uint8(LEVELS_TURN * turns)
      result += turns
      work.sheet.levels[cell] = level
      work.sheet.levels[CELLS-1-cell] = level


func compute*(work: var Julia, seconds: float, faults: Faults): int =
  ## Move 𝑐 after seconds, and count turns of map of each cell.
  work.angle += seconds * TURNS_SECOND
  if faults * FAULTS_ITEM == {}: work.countTurns else: work.countFaulted(faults)


func keep*(work: var Julia): int = work.hoard.keep(work.sheet.levels)
  ## Keep levels of this frame (`Fault.Hoarded`); copy is no step.


func turnPalette(work: var Julia): int =
  ## Give palette colours of ramp at turn of sheet, and count steps.
  work.sheet.palette.turnTo(RAMP, work.sheet.turn)
  LEVELS_MAX


func colour*(work: var Julia, is_turned: bool, faults: Faults): int =
  ## Turn palette where person turned colours, or each time (`Fault.Unchanged`); shade sheet, and
  ##     count steps.
  if is_turned or Fault.Unchanged in faults: result = work.turnPalette
  result += work.sheet.shade(SPAN_WHOLE, faults)


template colourStaged(work: var Julia; is_turned: bool; faults: Faults; timed: untyped) =
  ## Colour sheet in one stage, or in stage for each row (`Fault.Clocked`).
  if Fault.Clocked in faults:
    if is_turned or Fault.Unchanged in faults: timed(Stage.Colour, work.turnPalette)
    for row in 0..<SIDE: timed(Stage.Colour, work.sheet.shade(SPAN_WHOLE.row(row), faults))
  else: timed(Stage.Colour, work.colour(is_turned, faults))


template answerStaged*(work: var Julia, by: float, faults: Faults, timed: untyped) =
  ## Turn colours, then count turns of map again and shade sheet at once (`Fault.Bursting`).
  work.sheet.turn += by
  timed(Stage.Compute, work.compute(0, faults))
  work.colourStaged(true, faults, timed)


template drawStaged*(
  work: var Julia; seconds: float; turns: openArray[float]; faults: Faults; timed: untyped
) =
  ## Draw next frame, after seconds, with each turn of colours that person asked for since.
  ##   Frame of no time moves nothing, so it counts no turn of map again.
  if seconds > 0: timed(Stage.Compute, work.compute(seconds, faults))
  if Fault.Hoarded in faults: timed(Stage.Keep, work.keep)

  # Answer turns of colours: once for all of them, or each at once.
  for by in turns:
    if Fault.Bursting in faults: work.answerStaged(by, faults, timed)
    else: work.sheet.turn += by
  work.colourStaged(turns.len > 0, faults, timed)


func draw*(work: var Julia, seconds: float, turns: openArray[float], faults: Faults) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  work.drawStaged(seconds, turns, faults, untimed)


func prepare*(work: var Julia) =
  ## Give Julia set its sheet and its first picture, before its first frame.
  work.sheet.palette.turnTo(RAMP, 0)
  work.sheet.prepare
  discard work.countTurns
