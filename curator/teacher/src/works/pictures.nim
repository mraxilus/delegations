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

import ./forms


const  #  Fix size of sheet, and count of levels.
  SIDE* {.define: "works.side".} = 512  ## Count cells along one side of sheet; validated below.
  CELLS* = SIDE * SIDE  ## Count cells of sheet.
  LEVELS_MAX* = 256  ## Count levels that cell can take, i.e. every value of `uint8`.
  HALF* = SIDE div 2  ## Count cells from middle of sheet to its edge.

# Validate side of sheet within project scope.
#   Implementation allows each even side from 32 up; lace has no room for its start below that.
#     Its walk is centred, so odd side would leave one row out.
#   Range is what this project runs: probes at 64, suite at 128 and 512, and page at 512.
#     Planted fault `Copied` of lace shows from 128 up, since lace of 64 takes too few steps.
#     Studio of 1,024 passes stack of 8 MiB, so routine that holds one there ends program.
#   Lift limit here, and give suite stub at its new end; `lace.nim` derives its steps from side.
static:
  doAssert SIDE in 64..512, &"Side of sheet should be in range 64..512; got `{SIDE}`."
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

  Span* = object  ## Define rows that work reached, which are its columns too.
    first*, last*: int

  Sheet* = object  ## Define what work draws on, and what page shows.
    levels*: Levels
    pixels*: Pixels
    palette*: Palette
    census*: Census
    turn*: float  ## Hold turn of colours so far, in whole turns.

const SPAN_WHOLE* = Span(first: 0, last: SIDE - 1)  ## Span whole sheet.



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

func colourSearched(palette: Palette, level: uint8): uint32 =
  ## Find colour of level by walk over palette, where index gives it (`Form.Searched`).
  for other in 0..<LEVELS_MAX:
    if other == int(level): return palette[other]


func cells*(span: Span): int = (span.last - span.first + 1)^2
  ## Count cells of span, whose rows are its columns too.


func shade*(sheet: var Sheet, span: Span, form: Form): int =
  ## Give each cell of span colour of its level, and count steps: cells, and levels compared.
  ##   Hot path: runs once for each frame, linear in cells of span, allocates nothing when lean.
  ##   Forms that plant their fault elsewhere shade as lean form does.
  case form
  of Form.Searched:
    for row in span.first..span.last:
      for cell in row * SIDE + span.first .. row * SIDE + span.last:
        sheet.pixels[cell] = colourSearched(sheet.palette, sheet.levels[cell])
        result += int(sheet.levels[cell]) + 1  # Walk compares each level up to its own.
  of Form.Lean, Form.Copied, Form.Built, Form.Filled, Form.Called, Form.Overrun, Form.Repeated,
      Form.Unread, Form.Bursting, Form.Hoarded, Form.LaidOut, Form.Rebuilt, Form.Blurred,
      Form.ReadBack:
    for row in span.first..span.last:
      for cell in row * SIDE + span.first .. row * SIDE + span.last:
        sheet.pixels[cell] = sheet.palette[sheet.levels[cell]]
  result += span.cells


func countLevels*(sheet: var Sheet): int =
  ## Count cells at each level, for reader of census alone, and count steps of it.
  for level in 0..<LEVELS_MAX: sheet.census[level] = 0
  for cell in 0..<CELLS: inc sheet.census[sheet.levels[cell]]
  LEVELS_MAX + CELLS


func prepare*(sheet: var Sheet) =
  ## Give each cell of sheet its ground, in colours that palette holds already.
  for cell in 0..<CELLS: sheet.pixels[cell] = sheet.palette[0]
