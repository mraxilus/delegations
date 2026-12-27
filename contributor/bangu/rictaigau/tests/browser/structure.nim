## zbasu le selci'a be fi `NIF` .e le selpu'i be le tricu poi lo cipra cu karbi ke'a le papri
##   .i le papri cu cpedu pa pagbu ca pa nu cpedu gi'e jarco le pagbu poi jibni le se viska po'o
##       to `piecesAsked` pe `text_layers.nim` toi
##   .i ti ku'i zbasu le mulno
##   .i jdima fa lo nu ti pilno le fancu poi le gunka cu pilno ke'a
##   .i ku'i `suite_layers.nim` cu karbi le se dunda be `nifRead` le se dunda be le jbezba

{.experimental: "strictFuncs".}

from ricysoho/nif import HEADER
from ricysoho/terms import Language

from ../../src/browser/draw import nil
from ../../src/browser/text_layers {.all.} import nifAt, toParagraph, toParagraphsWhole


var LINES_READ: tuple[text: string, lines: seq[string]]
  ## le romoi selci'a poi `linesNif` cu tcidu ke'a ku'o .e ro linji be ri
  ##   .i so'i cipra cu karbi le papri le mintu selci'a
  ##   .i se ki'u bo ro cipra cu tcidu pa roi po'o


proc linesNif*(text: string): seq[string] =
  ## le linji be fi `NIF` pe ro ju'agri be `text`
  if text == LINES_READ.text: return LINES_READ.lines
  for range in text.toParagraphsWhole:
    result.add toParagraph(text[range], true).nifAt(text[range], range.a)
  LINES_READ = (text, result)


proc nifRead*(text: string): string =
  ## le mulno selci'a be fi `NIF` pe `text`
  result = HEADER
  for line in text.linesNif: result.add line & "\n"


proc treeRead*(text: string): string =
  ## ro selpu'i be ro tricu be `text`
  for line in text.linesNif: result.add draw.svg(draw.figure(line, Language.English).part, "")


proc marksRead*(line: string, view: Slice[int], language = Language.English): cstring =
  ## ro selpu'i pe le tricu poi `line` cusku ke'a gi'e pencu le ganra pagbu `view`
  ##   .i `test_draw.nim` cu cipra le du'u `marks` cu dunda ro la'e di'u
  cstring(draw.marks(draw.figure(line, language).part, view))


proc sizeRead*(line: string): (int, int) =
  ## le ni ganra .e le ni clani be le tricu pe `line`
  let part = draw.figure(line, Language.English).part
  (part.width, part.height)
