## Set each text of window in its box once, and keep it until words, width or screen change.
##   Forms of text are those of style sheet of page, by which both look alike (`pages/works.html`).
##     Cost: size that changes there has to change here too, since window has no style sheet.
##   Caller lays each text in order in which it draws them, and gets name of it for that frame.
##     Text that stands in its place since last frame is not set again, and one that changed is.
##     Count of texts and of lines is fixed (Article IV.6), and panel stops program past either.
##   Font faces stand in program itself, so person who moves it takes them along.
##     Build names folder that holds them (`tools/window.nim`); check of types alone has none.

{.experimental: "strictFuncs".}

import std/strformat

when defined(testing):  # Suite asks whether each box holds longer words too (XIII.9).
  import pkg/glazier/words as longer
import glazier/[glyphs, lines, panes]


type
  Look* {.pure.} = enum  ## Define each form of text, by what page writes so.
    Heading,  ## Name part of panel.
    Choice,  ## Name act on its button, or one of several pictures.
    Chosen,  ## Name that one which stands now.
    Sentence,
    Row,  ## Name one line of list.
    Figure,
    FigureWhole  ## Give time of whole frame.

  Face {.pure.} = enum  ## Define font faces of window.
    Serif, Sans, SansBold, Mono

  Text* = distinct int  ## Define name of text that caller laid in this frame.

  TextLaid = object  ## Define text that stands in its lines.
    words: string
    look: Look
    width, scale: float
    first, count: int  ## Name its lines.
    when defined(testing):
      x, y: float  ## Hold where caller drew it last.

const  #  Bound what stands at once, and name font faces.
  TEXTS_MAX = 96  ## Bound texts of one frame; panel with each fault planted lays 74.
  LINES_MAX = 192  ## Bound their lines, two for each text.
  FOLDER_FACES {.define: "works.faces".} = ""  ## Name folder of font faces, as absolute path.
  LUT_FILE_BY_FACE: array[Face, string] = [
    "NotoSerif-SemiBold.ttf", "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf",
    "commit-mono-latin-400-normal.otf",
  ]
  LUT_FACE_BY_LOOK: array[Look, Face] = [
    Look.Heading: Face.Serif,
    Look.Choice: Face.Sans,
    Look.Chosen: Face.SansBold,
    Look.Sentence: Face.Sans,
    Look.Row: Face.Sans,
    Look.Figure: Face.Mono,
    Look.FigureWhole: Face.Mono,
  ]
  LUT_STYLE_BY_LOOK: array[Look, Style] = [
    Look.Heading: Style(size: 17, line: 1.3),
    Look.Choice: Style(size: 16, line: 1.5),
    Look.Chosen: Style(size: 16, line: 1.5),
    Look.Sentence: Style(size: 15, line: 1.45),
    Look.Row: Style(size: 14, height: 20),
    Look.Figure: Style(size: 13, height: 20),
    Look.FigureWhole: Style(size: 16, line: 1.4),
  ]


func constructFiles(): array[Face, string] {.compileTime.} =
  ## Read each font face as compiler runs; build without folder gets none.
  if FOLDER_FACES.len == 0: return
  for face in Face: result[face] = staticRead(FOLDER_FACES & "/" & LUT_FILE_BY_FACE[face])


const LUT_BYTES_BY_FACE = constructFiles()  ## Hold file of each font face.

var  #  Hold font faces and lines; each is large and grows once, so they are global.
  FACES: array[Face, FontFace]
  TEXTS: array[TEXTS_MAX, TextLaid]
  LINES: array[LINES_MAX, Line]
  LINE_BROKEN: Line  ## Hold part of text while it is broken into lines.
  COUNT_TEXTS, COUNT_LINES: int  ## Count what caller laid in this frame.
  SCALE: float  ## Hold scale of screen in this frame.
  LENGTHENINGS {.used.}: int  ## Count how often suite wants each text longer than table has it.


proc prepareTexts*() =
  ## Read font faces, once before first frame.
  for face in Face:
    doAssert LUT_BYTES_BY_FACE[face].len > 0,
      &"Build should name folder of font faces; got `{FOLDER_FACES}`."
    FACES[face].read(LUT_BYTES_BY_FACE[face].toOpenArrayByte(0, LUT_BYTES_BY_FACE[face].high))


proc beginTexts*(scale: float) =
  ## Begin frame for screen of such scale.
  ##   Text that last frame did not lay may have lost its lines to others since, so it is set anew.
  for at in COUNT_TEXTS..<TEXTS_MAX: TEXTS[at].first = -1
  (COUNT_TEXTS, COUNT_LINES, SCALE) = (0, 0, scale)


template faces(look: Look): untyped =
  ## Give font face of form as list of one, which lines and panes take.
  FACES.toOpenArray(LUT_FACE_BY_LOOK[look], LUT_FACE_BY_LOOK[look])


proc set(laid: var TextLaid) =
  ## Set text in its lines, of which each fits its width.
  laid.first = COUNT_LINES
  laid.count = 0
  let style = LUT_STYLE_BY_LOOK[laid.look]
  if laid.width == Inf:
    LINES[laid.first].lay(laid.look.faces, style, laid.words, laid.scale)
    laid.count = 1
    return
  for part in LINE_BROKEN.breakLines(
    laid.look.faces, style, laid.words, laid.width, laid.scale, should_cut = true
  ):
    LINES[laid.first+laid.count] = LINE_BROKEN
    inc laid.count


proc lay*(words: string, look: Look, width = Inf): Text =
  ## Lay words out in box of such width, and name that text for this frame.
  ##   Hot path: each text of panel passes here in each frame, and compares words with last ones.
  when defined(testing):
    var words = words
    for time in 1..LENGTHENINGS: words = words.lengthen
  let at = COUNT_TEXTS
  template laid: untyped = TEXTS[at]
    ## Alias what stands in that place, never as copy.
  if laid.first != COUNT_LINES or laid.look != look or laid.width != width or
      laid.scale != SCALE or laid.words != words:
    (laid.words, laid.look, laid.width, laid.scale) = (words, look, width, SCALE)
    laid.set
  inc COUNT_TEXTS
  COUNT_LINES = laid.first + laid.count
  Text(at)


proc height*(text: Text): float =
  ## Give height of text, all lines of it.
  for line in TEXTS[int(text)].first..<TEXTS[int(text)].first+TEXTS[int(text)].count:
    result += LINES[line].height


proc width*(text: Text): float =
  ## Give width of longest line of text.
  for line in TEXTS[int(text)].first..<TEXTS[int(text)].first+TEXTS[int(text)].count:
    result = max(result, LINES[line].width)


proc put*(pane: var Pane; text: Text; x, y: float; colour: Colour) =
  ## Draw text by upper left corner of its box.
  template laid: untyped = TEXTS[int(text)]
    ## Alias that text, never as copy.
  when defined(testing): (laid.x, laid.y) = (x, y)
  var top = y
  for line in laid.first..<laid.first+laid.count:
    pane.addText(laid.look.faces, LINES[line], x, top, colour)
    top += LINES[line].height
