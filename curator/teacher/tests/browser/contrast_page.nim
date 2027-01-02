## Hold contrast of page that browser shows, by criteria of `src/contrast.nim`.
##   Style that browser computed gives each colour, so check reads page and not its source.
##     Ground of text is nearest element around it that has colour of its own.
##   Text is held to level AAA (1.4.6), and each figure and control that person needs to 1.4.11:
##       curves and their ghosts, pieces of bars, dots and swatches that name them, and fill of
##       check box and slider.
##     Piece `Wait` and its dot are rings in colour of lines, and are not held.
##       Reason: it is rest of bar, and its words and figure stand in text beside it.
##     Border of control is not held either, since words in it name control.
##   Nothing around either may be faint, i.e. of less than full opacity, or under filter.
##   Caller runs it while page plays and while it stands still, since each shows words of its own.
##   Cost: colour that shows only under pointer, ring of focus, marks of axis, and look of control
##       that this check does not press are not read.

{.experimental: "strictFuncs".}

import std/[jsffi, options, sequtils, strformat, strutils]

import ../../src/contrast
import ./[acts, report]


const  #  Name what person has to read, beside words, and floors of what page shows.
  SELECTOR_TEXTS = "body *:not(script):not(style)"  ## Select elements that can hold text.
  SELECTOR_CURVES = ".curve path"  ## Select curves, which draw in colour of their stroke.
  SELECTOR_PIECES = ".split i:not([data-stage=Wait]), .dot:not([data-stage=Wait])"
    ## Select pieces of bars, and dot of each row that names one.
  SELECTOR_SWATCHES = ".keys dt"  ## Select names of curves, each with line in its colour before it.
  SELECTOR_CONTROLS = "#faults input, #turn"
    ## Select check boxes of faults, and slider, whose fill browser draws.
    ##   Label shows radio of picture.
  SELECTOR_BETWEEN = ".found span + span"  ## Select counts with mark of style sheet before them.
  FAULTS_BETWEEN = ["LaidOut", "Rebuilt"]
    ## Name faults under which one stage has two counts in one line.
  WORKS = ["Attractor", "Julia", "Lace"]  ## Hold pictures, each of which has colours of its own.
  TEXTS_LEAST = 60  ## Count texts below which check did not read page.
  CURVES = 4  ## Count both curves and both ghosts, whose colours stand also while none is drawn.
  PIECES_LEAST = 6  ## Count pieces and dots below which page showed no bar yet.
  CONTROLS_LEAST = 18  ## Count check box of each fault, and slider.


func parsed(colour: string): tuple[coded: Coded, share: float] =
  ## Read colour as browser writes it, `rgb(1, 2, 3)` or `rgba(1, 2, 3, 0.5)`, with its share.
  let parts = colour.split('(')[1].strip(chars = {')'}).split(',')
  for light in Light: result.coded[light] = uint8(parts[ord(light)].strip.parseInt)
  result.share = (if parts.len > 3: parts[3].strip.parseFloat else: 1.0)


proc groundBehind(element: JsObject): Coded =
  ## Give colour that stands behind element: nearest one that hides what is under it.
  ##   Hold on way to root that nothing makes element faint.
  var
    each = element
    found = none(Coded)
  while not each.isNull:
    let
      style = each.styleOf
      name = $each.tagName.to(cstring)
      (coded, share) = ($style.backgroundColor.to(cstring)).parsed
    expectThat $style.opacity.to(cstring) == "1" and $style.filter.to(cstring) == "none",
      &"nothing around text or figure is faint; got `{name}`"
    if found.isNone:
      expectThat share in [0.0, 1.0], &"ground is whole colour or none; got share `{share}`"
      if share == 1: found = some(coded)
    each = each.parentElement
  expectThat found.isSome, "each text has ground of known colour"  # Contrast ratio, Note 4.
  found.get default(Coded)


proc checkInk(element: JsObject; ink, name: string; least: float) =
  ## Hold that ink stands out from ground of element, with no part of it transparent.
  let
    (coded, share) = ink.parsed
    ratio = contrast(coded, element.groundBehind)
  expectThat share == 1 and ratio >= least,
    &"{name} stands out; got ratio `{ratio:.2f}` and share `{share}`"


proc checkTexts() =
  ## Hold each text that page shows, that of style sheet too.
  var count = 0
  for element in all(SELECTOR_TEXTS):
    if not element.isShown: continue
    let
      style = element.styleOf
      is_large = isLarge(
        ($style.fontSize.to(cstring)).strip(chars = Letters).parseFloat,
        ($style.fontWeight.to(cstring)).parseInt
      )
      least = ratioLeast(Criterion.Enhanced, is_large)
      words = $element.ownText
      before = element.styleBefore
    if words.len > 0:
      inc count
      checkInk(element, $style.color.to(cstring), &"text `{words}`", least)
    if ($before.content.to(cstring)).strip(chars = {'"', ' '}) notin ["", "none", "normal"]:
      checkInk(element, $before.color.to(cstring), "text before element", least)
  for field in all("[data-example]"):
    let example = field.styleExample
    checkInk(field, $example.color.to(cstring), "example in field", ratioLeast(Criterion.Enhanced))
    expectThat $example.opacity.to(cstring) == "1", "example in field is whole"
  expectThat count >= TEXTS_LEAST, &"page shows texts; got `{count}`"


proc checkFigures() =
  ## Hold what has no words: curves, their names, pieces of both bars, and controls.
  const least = ratioLeast(Criterion.Part)
  var curves, pieces, controls = 0
  for element in all(SELECTOR_CURVES):
    if not element.isShown: continue
    inc curves
    let style = element.styleOf
    expectThat $style.strokeOpacity.to(cstring) == "1", "curve is whole"
    checkInk(element, $style.stroke.to(cstring), "curve", least)
  for element in all(SELECTOR_SWATCHES):
    let style = element.styleBefore
    checkInk(element, $style.borderTopColor.to(cstring), "swatch of curve", least)
    if $style.borderBottomWidth.to(cstring) != "0px":  # Swatch of ghosts has line for each one.
      checkInk(element, $style.borderBottomColor.to(cstring), "swatch of ghost", least)
  for element in all(SELECTOR_PIECES):
    inc pieces
    let ratio = contrast(element.groundBehind, element.parentElement.groundBehind)
    expectThat ratio >= least, &"piece or dot stands out; got ratio `{ratio:.2f}`"
  for element in all(SELECTOR_CONTROLS):
    inc controls
    let style = element.styleOf
    checkInk(element.parentElement, $style.accentColor.to(cstring), "control", least)
  expectThat curves == CURVES, &"page shows curves and ghosts; got `{curves}`"
  expectThat pieces >= PIECES_LEAST, &"bars have pieces, and rows have dots; got `{pieces}`"
  expectThat controls >= CONTROLS_LEAST, &"page has its controls; got `{controls}`"


proc checkContrast*() =
  ## Hold that each text and each part of figure stands out from its ground, over each picture.
  ##   Button of scale has look of its own while it is pressed, so check reads it both ways.
  for work in WORKS:
    pick("work", work)
    stepPanel()
    for _ in 1..2:
      checkTexts()
      checkFigures()
      discard byId("log").click()


proc checkContrastBetween*() =
  ## Hold contrast of mark that style sheet puts between two counts of one stage.
  ##   Page counts only while it plays, so paused page has no such mark.
  plant(FAULTS_BETWEEN)
  stepPanel()
  expectThat all(SELECTOR_BETWEEN).anyIt(it.isShown), "stage shows two counts, with mark between"
  checkTexts()
  plant()
  stepPanel()
