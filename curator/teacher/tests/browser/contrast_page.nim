## Hold contrast of page that browser shows, by criteria of `src/contrast.nim`.
##   Style that browser computed gives each colour, so check reads page and not its source.
##     Ground of text is nearest element around it that has colour of its own.
##   Text is held to level AAA (1.4.6), and each curve and piece of bar to 1.4.11.
##     Piece `Wait` is ring in colour of lines, and is not held.
##       Reason: it is rest of bar, and its words and figure stand in text under it.
##     Border of control is not held either, since words in it name control.
##   Caller runs it while page plays and while it stands still, since each shows words of its own.
##   Cost: colour that shows only under pointer is not read, since script moves no pointer.

{.experimental: "strictFuncs".}

import std/[jsffi, strformat, strutils]

import ../../src/contrast
import ./report


const  #  Name what person has to read, beside words.
  SELECTOR_TEXTS = "body *:not(script):not(style)"  ## Select elements that can hold text.
  SELECTOR_CURVES = ".curve path"  ## Select curves, which draw in colour of their stroke.
  SELECTOR_PIECES = ".split i:not([data-stage=Wait])"  ## Select pieces of bars.
  WORKS = ["Attractor", "Julia", "Lace"]  ## Hold pictures, each of which has colours of its own.
  PIECES_LEAST = 3  ## Count pieces below which page showed no bar yet.


proc select(selector: cstring): JsObject {.importjs: "Array.from(document.querySelectorAll(#))".}
  ## Select elements of page.

proc styleOf(element: JsObject): JsObject {.importjs: "getComputedStyle(#)".}
  ## Read computed style of element.

proc isShown(element: JsObject): bool {.importjs: "(#.getClientRects().length > 0)".}
  ## Tell whether page lays element out.

proc ownText(element: JsObject): cstring {.importjs:
    "Array.from(#.childNodes).filter((n) => n.nodeType === 3).map((n) => n.data).join('').trim()".}
  ## Read text that element itself holds, without text of its children.


proc parsed(colour: string): tuple[coded: Coded, share: float] =
  ## Read colour as browser writes it, `rgb(1, 2, 3)` or `rgba(1, 2, 3, 0.5)`, with its share.
  let parts = colour.split('(')[1].strip(chars = {')'}).split(',')
  for light in Light: result.coded[light] = uint8(parts[ord(light)].strip.parseInt)
  result.share = (if parts.len > 3: parts[3].strip.parseFloat else: 1.0)


proc groundBehind(element: JsObject): Coded =
  ## Give colour that stands behind text of element: nearest one that hides what is under it.
  var each = element
  while not each.isNull:
    let (coded, share) = ($each.styleOf.backgroundColor.to(cstring)).parsed
    if share == 1: return coded
    expectThat share == 0, "ground of text is whole colour or none; got share `" & $share & "`"
    each = each.parentElement
  expectThat false, "each text has ground of known colour"  # Contrast ratio, Note 4.


proc checkContrast*(show_work: proc (work: string)) =
  ## Hold that each text and each part of figure stands out from its ground, over each picture.
  ##   Caller shows picture, with figures of its panel.
  for work in WORKS:
    show_work(work)
    for element in select(SELECTOR_TEXTS):
      let words = $element.ownText
      if words.len == 0 or not element.isShown: continue
      let
        style = element.styleOf
        (ink, share) = ($style.color.to(cstring)).parsed
        is_large = isLarge(
          ($style.fontSize.to(cstring)).strip(chars = Letters).parseFloat,
          ($style.fontWeight.to(cstring)).parseInt
        )
        ratio = contrast(ink, element.groundBehind)
      expectThat share == 1 and ratio >= ratioLeast(Criterion.Enhanced, is_large),
        &"text stands out in `{work}`; got ratio `{ratio:.2f}` of `{words}`"

    # Hold what has no words: curves, and pieces of both bars.
    var pieces = 0
    for element in select(SELECTOR_CURVES):
      let ratio = contrast(($element.styleOf.stroke.to(cstring)).parsed.coded, element.groundBehind)
      expectThat ratio >= ratioLeast(Criterion.Part), &"curve stands out; got ratio `{ratio:.2f}`"
    for element in select(SELECTOR_PIECES):
      inc pieces
      let ratio = contrast(element.groundBehind, element.parentElement.groundBehind)
      expectThat ratio >= ratioLeast(Criterion.Part), &"piece stands out; got ratio `{ratio:.2f}`"
    expectThat pieces >= PIECES_LEAST, &"bars of `{work}` have pieces; got `{pieces}`"
