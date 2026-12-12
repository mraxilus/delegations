## Name palette, and one stroke width connection is drawn at.
##
##   Colours come through custom properties **with fallbacks**.
##     Inside page that defines them, picture follows page, light and dark themes included.
##     On its own, it still draws in ink somebody chose.
##     `tests/suites/test_diagram` holds every colour to naming property *and* fallback.
##     Cost of fallback: on its own picture is tuned to neither ground,
##         only readable on either.  Accepted -- picture cannot know ground
##         it will be shown on.
##   Values are ones workbench settled on.
##     They are repeated in two places that define properties.
##       Those are `design/page.nim` and `pages/app/index.html`.
##     Repeated on purpose: fallback is what reader gets when nothing defines them.
##       So it cannot itself be reference.
##   Each side has two shades of one hue: plain for follow, deep for lead.
##     So connection says whose end is whose along its own length without second mark (rule 9).

{.experimental: "strictFuncs".}

import ./terms


const  #  Colour neutral strokes and text.
  QUIET* = "var(--rule-strong, #c2bbb0)"  ## Colour neutral stroke: rims, chevrons, rings.
  FAINT* = "var(--faint, #948d85)"  ## Colour caption text.
  DIM* = "var(--dim, #6b716e)"  ## Colour name whose line has no one ink of its own to lend it.
  INK_TEXT* = "var(--ink, #1a1f1e)"  ## Colour frame's own name.

const  #  Colour each side in its hue: plain for follow, deep for lead.
  INK*: array[Arm, string] = [
    "var(--left, #3d7fd0)", "var(--right, #d0763d)"]
    ## Hold plain shade of each side's hue: follow's.
  DEEP*: array[Arm, string] = [
    "var(--left-deep, #133a72)", "var(--right-deep, #723a13)"]
    ## Hold deep shade of each side's hue: lead's.

const  #  Set width of connection's line, and least piece of it that reads as line.
  WIDTH_LINK* = 3.4  ## Set connection's stroke width.
  RUN_SEEN* = WIDTH_LINK  ## Set least piece of connection that reads as line.
    ##   Stroke is drawn with round cap.
    ##     So piece of no length at all is still drawn, as disc as wide as line.
    ##   Piece shorter than line is wide reads as dot rather than as line.
    ##     Dot sitting in middle of break reads as connection coming through it.
  CAP* = WIDTH_LINK / 2  ## Measure how far round cap reaches past endpoint.
  LONG_ENOUGH* = 999  ## Set dash longer than any line or reach on any page, for stretch after gap.


func fontLabel*(size: int): string =
  ## Write font every word of drawing is set in, at this size in drawing's own units.
  "font: " & $size & "px 'Noto Sans', ui-sans-serif, system-ui, sans-serif"


const FONT_LABEL* = fontLabel(11)  ## Set font names and labels of map and axle are set in.
