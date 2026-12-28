## Draw Julia set of 𝑧 ↦ 𝑧² + 𝑐: picture whose each cell comes from one long sum.
##   Each cell starts at its own 𝑧, and its level counts turns of map until |𝑧| passes 2.
##   Number 𝑐 drifts on small circle, so spirals wind and unwind.
##
##   Set has point symmetry, i.e. −𝑧 and 𝑧 have one next value.
##     So frame walks upper half of sheet, and writes each level twice.
##     Cost: middle of sheet stands between cells, never on one, or halves would not match.
##   Two numbers stand for 𝑧 in hot loop, and not one object.
##     Page copies object that routine returns, and that is `Form.Copied` here.

{.experimental: "strictFuncs".}

import std/math

import ./[forms, hoards, pairs, pictures, stages]


const  #  Fix view, drift and turns of map.
  TURNS_MAX* = 96  ## Bound turns of map for one cell.
  LEVELS_TURN* = 2  ## Raise level by this for each turn, so last level is 192.
  WIDTH_VIEW = 3.2  ## Give width of view on plane of 𝑧.
  TURNS_SECOND = 1 / 26  ## Turn drift by this share of its circle in each second.
  NUMBERS = 16  ## Count numbers of wide value, as value of algebra with 16 bases holds them.

type  #  Define Julia set and its parts.
  Complex* = object  ## Define complex number by its two parts.
    real*, imaginary*: float

  Julia* = object  ## Define state of Julia set.
    sheet*: Sheet
    angle*: float  ## Hold place on circle of drift, in whole turns.
    hoard*: Hoard[Levels]  ## Keep past states; `studios.nim` alone drops them.

  Wide = array[NUMBERS, float]  ## Define number inside wide value, whose rest is zero.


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



#[ Forms of Map ]#

func next(z, c: Complex): Complex =
  ## Give next 𝑧 by value, i.e. 𝑧² + 𝑐 (`Form.Copied`).
  ##   Constructor stays, since page copies what it returns; fields written into `result` are none.
  Complex(
    real: z.real * z.real - z.imaginary * z.imaginary + c.real,
    imaginary: 2 * z.real * z.imaginary + c.imaginary
  )


func turnsCopied(x, y: float; c: Complex): int =
  ## Count turns, where each turn takes new 𝑧 by value (`Form.Copied`).
  var z = Complex(real: x, imaginary: y)
  while result < TURNS_MAX and z.real * z.real + z.imaginary * z.imaginary < 4:
    z = z.next(c)
    inc result


func turnsBuilt(x, y: float; c: Complex): int =
  ## Count turns from pair in storage of its own, new for each cell (`Form.Built`).
  let pair = initPair(x, y)
  turnsLean(pair[0], pair[1], c)


func fill(wide: var Wide; x, y: float) {.noinline.} =
  ## Fill wide value with zeros, then write 𝑥 and 𝑦 in it (`Form.Filled`).
  ##   Call stays out of line, since compiler drops zeros that it sees nobody read.
  for number in wide.mitems: number = 0
  wide[0] = x
  wide[1] = y


func turnsFilled(wide: var Wide; x, y: float; c: Complex): int =
  ## Count turns from wide value, filled again for each cell (`Form.Filled`).
  wide.fill(x, y)
  turnsLean(wide[0], wide[1], c)


func realNext(x_squared, y_squared, c_real: float): float {.noinline.} =
  ## Give real part of next 𝑧 through call that compiler may not put inline (`Form.Called`).
  x_squared - y_squared + c_real

func imaginaryNext(x, y, c_imaginary: float): float {.noinline.} = 2 * x * y + c_imaginary
  ## Give imaginary part of next 𝑧 through such call (`Form.Called`).


func turnsCalled(x, y: float; c: Complex): int =
  ## Count turns, where each turn makes two calls (`Form.Called`).
  var (x, y) = (x, y)
  while result < TURNS_MAX and x * x + y * y < 4:
    let y_next = imaginaryNext(x, y, c.imaginary)
    x = realNext(x * x, y * y, c.real)
    y = y_next
    inc result


func turnsOverrun(x, y: float; c: Complex): int =
  ## Count turns, and go on to last turn after |𝑧| passed 2 (`Form.Overrun`).
  var
    (x, y) = (x, y)
    is_inside = true
  for _ in 0..<TURNS_MAX:
    is_inside = is_inside and x * x + y * y < 4
    if is_inside: inc result
    let y_next = 2 * x * y + c.imaginary
    x = x * x - y * y + c.real
    y = y_next



#[ Frame ]#

func countTurns(work: var Julia, form: Form): int =
  ## Count turns of each cell of upper half, and give level to it and to its mirror.
  ##   Steps are turns of map, so sum of them is count of steps too.

  template drawHalf(turns_cell: untyped) =
    ## Write level of each pair of cells from turns of its 𝑥 and 𝑦, and add its turns to steps.
    for row in 0..<HALF:
      let y {.inject.} = row.place
      for column in 0..<SIDE:
        let
          x {.inject.} = column.place
          cell = row * SIDE + column
          turns = turns_cell
          level = uint8(LEVELS_TURN * turns)
        result += turns
        work.sheet.levels[cell] = level
        work.sheet.levels[CELLS-1-cell] = level

  let c = work.angle.toConstant
  case form
  of Form.Copied: drawHalf(turnsCopied(x, y, c))
  of Form.Built: drawHalf(turnsBuilt(x, y, c))
  of Form.Filled:
    var wide: Wide  # One storage for all cells.
    drawHalf(wide.turnsFilled(x, y, c))
    result += HALF * SIDE * NUMBERS
  of Form.Called: drawHalf(turnsCalled(x, y, c))
  of Form.Overrun:
    drawHalf(turnsOverrun(x, y, c))
    result = HALF * SIDE * TURNS_MAX  # Each cell goes on to last turn, whatever its level says.
  of Form.Repeated:
    drawHalf(turnsLean(x, y, c))
    for row in HALF..<SIDE:  # Symmetry gave each of these levels already.
      for column in 0..<SIDE:
        let turns = turnsLean(column.place, row.place, c)
        work.sheet.levels[row*SIDE+column] = uint8(LEVELS_TURN * turns)
        result += turns
  of Form.Lean, Form.Searched, Form.Unread, Form.Bursting, Form.Hoarded, Form.LaidOut,
      Form.Rebuilt, Form.Blurred, Form.ReadBack:
    drawHalf(turnsLean(x, y, c))


func compute*(work: var Julia, seconds: float, form: Form): int =
  ## Move 𝑐 after seconds, and count turns of map of each cell.
  work.angle += seconds * TURNS_SECOND
  work.countTurns(form)


func keep*(work: var Julia): int = work.hoard.keep(work.sheet.levels)
  ## Keep levels of this frame (`Form.Hoarded`); copy is no step.


func colour*(work: var Julia, is_turned: bool, form: Form): int =
  ## Turn palette where person turned colours, and shade sheet; count steps.
  if is_turned:
    work.sheet.palette.turnTo(RAMP, work.sheet.turn)
    result = LEVELS_MAX
  result += work.sheet.shade(SPAN_WHOLE, form)


template answerStaged*(work: var Julia, by: float, timed: untyped) =
  ## Turn colours, then count turns of map again and shade sheet at once (`Form.Bursting`).
  work.sheet.turn += by
  timed(Stage.Compute, work.compute(0, Form.Bursting))
  timed(Stage.Colour, work.colour(true, Form.Bursting))


template drawStaged*(
  work: var Julia; seconds: float; turns: openArray[float]; form: Form; timed: untyped
) =
  ## Draw next frame, after seconds, with each turn of colours that person asked for since.
  ##   Frame of no time moves nothing, so it counts no turn of map again.
  if seconds > 0: timed(Stage.Compute, work.compute(seconds, form))
  if form == Form.Hoarded: timed(Stage.Keep, work.keep)

  # Answer turns of colours: once for all of them, or each at once.
  for by in turns:
    if form == Form.Bursting: work.answerStaged(by, timed)
    else: work.sheet.turn += by
  timed(Stage.Colour, work.colour(turns.len > 0, form))


func draw*(work: var Julia, seconds: float, turns: openArray[float], form: Form) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  work.drawStaged(seconds, turns, form, untimed)


func prepare*(work: var Julia) =
  ## Give Julia set its sheet and its first picture, before its first frame.
  work.sheet.palette.turnTo(RAMP, 0)
  work.sheet.prepare
  discard work.countTurns(Form.Lean)
