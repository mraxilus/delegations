## Draw strip of band on its canvas: last ten seconds, newest at right.
##   Turn stands upward from line, and loudness hangs below it.
##   Recorder and app of phone both draw so, and neither knows of other.

{.experimental: "strictFuncs".}

import std/[dom, math]

import ./strips


type Brush {.importjs: "CanvasRenderingContext2D".} = ref object  ## Define what draws on canvas.

const
  TURN_MOST = 15.0  ## Draw turn up to so many radians per second: arm in fast spin.
  LEVEL_LEAST = 40.0  ## Draw loudness from level of quiet room.
  LEVEL_MOST = 165.0  ## Draw loudness up to clap by band.
  SHARE_TURN = 0.62  ## Give turn so much of height of strip, and loudness rest.


proc brush(canvas: Element): Brush {.importjs: "#.getContext('2d')".}
  ## Get what draws on canvas.

proc colour(element: Element): cstring {.importjs: "getComputedStyle(#).color".}
  ## Read colour that style sheet gives element, in theme that page shows now.

proc dip(brush: Brush, colour: cstring) {.importjs: "#.fillStyle = #".}
  ## Set colour that brush fills with.

proc size(canvas: Element; width, height: int) {.
  importjs: "{ const canvas = #; canvas.width = #; canvas.height = #; }"
.}
  ## Set how many points canvas has, which clears it too.

proc fill(brush: Brush; x, y, width, height: float) {.importjs: "#.fillRect(#, #, #, #)".}
  ## Fill rectangle.

proc ratioScreen(): float {.importjs: "(window.devicePixelRatio || 1)@".}
  ## Read how many points of screen one length of page has.


proc draw*(canvas, sound: Element; strip: Strip) =
  ## Draw strip on canvas, in colour of canvas and in that of element that stands for sound.
  ##   Turn takes root of its share, so slow limb still shows beside fast one.
  let (width, height) = (
    int(float(canvas.clientWidth) * ratioScreen()),
    int(float(canvas.clientHeight) * ratioScreen()))
  canvas.size(width, height)
  let
    brush = canvas.brush
    middle = float(height) * SHARE_TURN
  func root(share: float): float = sqrt(clamp(share, 0.0, 1.0))
  for (part, is_turn) in [(canvas, true), (sound, false)]:
    brush.dip part.colour
    for back in 0..<COLUMNS:
      let
        column = strip[back]
        x = floor(float(width * (COLUMNS - 1 - back)) / COLUMNS)  # Whole points leave no seam.
        wide = floor(float(width * (COLUMNS - back)) / COLUMNS) - x
      if is_turn:
        let tall = root(float(column.turn) / TURN_MOST) * (middle - 1.0)
        brush.fill(x, middle - tall, wide, tall)
      else:
        let
          share = (float(column.level) - LEVEL_LEAST) / (LEVEL_MOST - LEVEL_LEAST)
          tall = clamp(share, 0.0, 1.0) * (float(height) - middle - 2.0)
        brush.fill(x, middle + 2.0, wide, tall)
