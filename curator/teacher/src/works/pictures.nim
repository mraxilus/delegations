## Hold sheet that each work draws on: level of each cell, and colour that each level takes.
##   Work writes levels, and shading reads colour of each level from palette.
##   So picture turns its colours with no change to work, and one act costs one shading.
##
##   Level 0 is ground, and ground never turns.
##     So cell that no work reached needs no shading, and span bounds each walk.
##     Cost: palette of 256 levels has 255 for work.
##   Pixel is one `uint32`, in order that canvas of browser reads on little-endian machine.
##     Cost: big-endian machine shows red and blue exchanged; none runs these works.
##   Storage is fixed, so sheet of 512 cells to side holds 1.3 MB for as long as program runs.

{.experimental: "strictFuncs".}

import std/[math, strformat, strutils]

import ./faults


const  #  Fix size of sheet, and count of levels.
  SIDE* {.define: "works.side".} = 512  ## Count cells along one side of sheet; validated below.
  CELLS* = SIDE * SIDE  ## Count cells of sheet.
  LEVELS_MAX* = 256  ## Count levels that cell can take, i.e. every value of `uint8`.
  HALF* = SIDE div 2  ## Count cells from middle of sheet to its edge.

# Validate side of sheet within range that is safe on every machine.
#   Implementation allows each even side from 32 up; lace has no room for its start below that.
#     Its walk is centred, so odd side would leave one row out.
#   Upper limit comes from `Fault.Copied` of lace: it puts whole grid on stack twice, i.e. 2 bytes
#       for each cell.
#     Stack of 8 MB, as Linux gives it, ends at side of 2,048.
#   Lift it once that fault keeps its copy on heap, and `test_works_ends.nim` with it.
static:
  doAssert SIDE in 32..1024, &"Side of sheet should be in range 32..1024; got `{SIDE}`."
  doAssert SIDE mod 2 == 0, &"Side of sheet should be even; got `{SIDE}`."


type  #  Define sheet and its parts.
  Levels* = array[CELLS, uint8]  ## Define level of each cell, row by row.
  Pixels* = array[CELLS, uint32]  ## Define colour of each cell, as canvas reads it.
  Palette* = array[LEVELS_MAX, uint32]  ## Define colour of each level, as canvas reads it.
  Census* = array[LEVELS_MAX, int]  ## Define count of cells at each level.

  Colour* = object  ## Define colour by its three lights, each from 0 to 1.
    red*, green*, blue*: float

  Ramp* = array[LEVELS_MAX, Colour]  ## Define colour of each level before any turn.

  Stop* = object  ## Define one place of ramp, and code of its colour, as `f5b98a`.
    place*: float
    code*: string

  Span* = object  ## Define block of cells by its first and last row and column.
    row_first*, row_last*, column_first*, column_last*: int

  Sheet* = object  ## Define what work draws on, and what page shows.
    levels*: Levels
    pixels*: Pixels
    palette*: Palette
    census*: Census
    turn*: float  ## Hold turn of colours so far, in whole turns.

const SPAN_WHOLE* = Span(row_last: SIDE - 1, column_last: SIDE - 1)  ## Span whole sheet.



#[ Colours ]#

func toColour*(code: string): Colour =
  ## Read colour from its code, i.e. two hexadecimal digits for each light.

  func light(at: int): float = fromHex[int](code[at..at+1]) / 255
    ## Read light whose digits stand at place.

  Colour(red: light(0), green: light(2), blue: light(4))


func mixed*(a, b: Colour; share: float): Colour =
  ## Mix two colours, i.e. 𝑎 + (𝑏 − 𝑎)·share.
  result.red = a.red + (b.red - a.red) * share
  result.green = a.green + (b.green - a.green) * share
  result.blue = a.blue + (b.blue - a.blue) * share


func toShares(turn: float): tuple[own, before, after: float] =
  ## Give share that each light keeps of itself, and takes of light before and after it, at turn.
  let (c, s) = (cos(TAU * turn), sin(TAU * turn))
  result.own = c + (1 - c) / 3
  result.before = (1 - c) / 3 - s / sqrt(3.0)
  result.after = (1 - c) / 3 + s / sqrt(3.0)


func turned*(colour: Colour, turn: float): Colour =
  ## Turn colour about axis of greys, so sum of its lights stays.
  ##   Grey stays as it is, and whole turn brings each colour back.
  let (own, before, after) = turn.toShares
  result.red = colour.red * own + colour.green * before + colour.blue * after
  result.green = colour.red * after + colour.green * own + colour.blue * before
  result.blue = colour.red * before + colour.green * after + colour.blue * own


func toPixel(red, green, blue: float): uint32 {.inline.} =
  ## Render three lights as pixel of canvas, with no part of it transparent.

  func toByte(light: float): uint32 {.inline.} =
    ## Render light as one byte, cut to its range.
    uint32(int(clamp(light, 0, 1) * 255 + 0.5))

  0xff000000'u32 or (blue.toByte shl 16) or (green.toByte shl 8) or red.toByte

func toPixel*(colour: Colour): uint32 = toPixel(colour.red, colour.green, colour.blue)
  ## Render colour as pixel of canvas.


func toPixelMixed*(a, b: Colour; share: float): uint32 =
  ## Render mix of two colours as pixel, with no colour made between; equals pixel of `mixed`.
  toPixel(
    a.red + (b.red - a.red) * share,
    a.green + (b.green - a.green) * share,
    a.blue + (b.blue - a.blue) * share
  )


func constructRamp*(
  stops: openArray[Stop], curve: proc (share: float): float {.noSideEffect.}
): Ramp {.compileTime.} =
  ## Construct ramp through stops, with place of each level bent by curve.
  for level in 0..<LEVELS_MAX:
    let place = curve(level / (LEVELS_MAX - 1))
    var after = 1
    while after < stops.high and stops[after].place < place: inc after
    let (low, high) = (stops[after-1], stops[after])
    result[level] = mixed(low.code.toColour, high.code.toColour,
        (place - low.place) / (high.place - low.place))


func turnTo*(palette: var Palette, ramp: Ramp, turn: float) =
  ## Give palette colours of ramp at turn; ground never turns.
  ##   Each pixel comes straight from lights of ramp, with no colour made between.
  ##   Equals pixel of `turned` (`tests/suites_works.nim`).
  let (own, before, after) = turn.toShares
  palette[0] = ramp[0].toPixel
  for level in 1..<LEVELS_MAX:
    let (red, green, blue) = (ramp[level].red, ramp[level].green, ramp[level].blue)
    palette[level] = toPixel(
      red * own + green * before + blue * after,
      red * after + green * own + blue * before,
      red * before + green * after + blue * own
    )



#[ Shading ]#

func placeSearched*(level: uint8): int {.noinline.} =
  ## Find place of level in palette by walk over it, where level is index itself (`Fault.Searched`).
  ##   Caller counts steps from place that walk gives, so steps go where walk goes.
  for other in 0..<LEVELS_MAX:
    if other == int(level): return other


func cells*(span: Span): int =
  ## Count cells of span.
  (span.row_last - span.row_first + 1) * (span.column_last - span.column_first + 1)


func row*(span: Span, row: int): Span =
  ## Give one row of span, for stage that reads clock beside each row (`Fault.Clocked`).
  result.row_first = row
  result.row_last = row
  result.column_first = span.column_first
  result.column_last = span.column_last


iterator cellsWalked*(span: Span): int =
  ## Yield each cell of span, row by row.
  for row in span.row_first..span.row_last:
    for cell in row * SIDE + span.column_first .. row * SIDE + span.column_last: yield cell


func shade*(sheet: var Sheet, span: Span, faults: Faults): int =
  ## Give each cell of span colour of its level, and count steps: cells, and levels compared.
  ##   Hot path: runs once for each frame, linear in cells of span, allocates nothing.
  ##   Fault that stands elsewhere leaves this loop lean.
  if Fault.Searched in faults:
    for cell in span.cellsWalked:
      let place = sheet.levels[cell].placeSearched
      sheet.pixels[cell] = sheet.palette[place]
      result += place + 1  # Walk compares each level up to its own.
  else:
    for cell in span.cellsWalked: sheet.pixels[cell] = sheet.palette[sheet.levels[cell]]
  result += span.cells


func countLevels*(sheet: var Sheet): int =
  ## Count cells at each level, for reader of census alone, and count steps of it.
  for level in 0..<LEVELS_MAX: sheet.census[level] = 0
  for cell in 0..<CELLS: inc sheet.census[sheet.levels[cell]]
  LEVELS_MAX + CELLS


func prepare*(sheet: var Sheet) =
  ## Give each cell of sheet its ground, in colours that palette holds already.
  for cell in 0..<CELLS: sheet.pixels[cell] = sheet.palette[0]
