## Drive built page of forecasts in Chromium, in each mode that `data-mode` of `body` names.
##   `tools/page.nim drive` runs this script at end of page, whose only script it is.
##
##   |----------|-------------------------------------------------------------------------------|
##   | Mode     | What it holds                                                                 |
##   |----------|-------------------------------------------------------------------------------|
##   | `words`  | words stay inside their boxes, no two of them stand over each other, and page |
##   |          | never scrolls sideways                                                        |
##   | `marks`  | each dot, bar and band stands where its values say, on axis that page draws,  |
##   |          | and its colour says its verdict                                               |
##   | `themes` | both themes that viewer can name give text that eye reads on its ground      |
##   | `false`  | same as `words`, over page in false voice: each shown word comes from table   |
##   |----------|-------------------------------------------------------------------------------|
##
##   Suite reads geometry that browser drew, and values that page says as text (IX.5).
##     So fault of drawing or of style fails it, and no routine of page is called.
##   Not covered: theme that system names where viewer names none, as Chromium of drive takes no
##       setting of it.

{.experimental: "strictFuncs".}

import std/[jsffi, math, sequtils, strutils]

import ./report


const  #  Fix bounds of checks, and elements that hold values.
  SLACK = 1.5  ## Bound distance of mark from its place, in pixels, past rounding of its value.
  CONTRAST_MIN = 4.5  ## Bound contrast of text below, as WCAG 2.2 asks at 1.4.3 of small text.
  SELECTOR_VALUES = "td b, .count, .line b, .tick, .figure > b"
    ## Select elements that hold value alone, which stands in no table of words.
  SELECTOR_NAMES = "tbody th, .curve h3, .limits a"
    ## Select elements that hold name of delegate or of paper, which is no word either.

type
  Box = tuple[left, right, top, bottom: float]  ## Define box of element, in pixels of window.

let  #  Name globals of browser suite reaches.
  WINDOW {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

proc toArray(iterable: JsObject): JsObject {.importjs: "Array.from(#)".}
  ## Copy iterable of browser into array.

proc styleOf(element: JsObject): JsObject {.importjs: "getComputedStyle(#)".}
  ## Read computed style of element.

proc runsOfText(): JsObject {.importjs:
    "(() => { const runs = []; const walker = document.createTreeWalker(document.body, 4); " &
        "while (walker.nextNode()) { const n = walker.currentNode; const p = n.parentElement; " &
        "if (n.data.trim() && !p.closest('script, style') && p.getClientRects().length) " &
        "runs.push(n); } return runs; })()".}
  ## List nodes of text that page draws.

proc boxesOfText(node: JsObject): JsObject {.importjs:
    "((n) => { const r = document.createRange(); r.selectNodeContents(n); " &
        "return Array.from(r.getClientRects()); })(#)".}
  ## Give box of each line of text of node.

proc groundUnder(element: JsObject): cstring {.importjs:
    "((e) => { while (e) { const c = getComputedStyle(e).backgroundColor; " &
        "if (c !== 'rgba(0, 0, 0, 0)') return c; e = e.parentElement; } return 'rgb(0, 0, 0)'; " &
        "})(#)".}
  ## Read colour of ground that element stands on.


var FAILURES = 0  ## Hold failures of tests reported so far.


proc all(selector: string): seq[JsObject] =
  ## Find each element that selector names.
  DOCUMENT.querySelectorAll(cstring(selector)).toArray.to(seq[JsObject])


proc all(element: JsObject, selector: string): seq[JsObject] =
  ## Find each element inside element that selector names.
  element.querySelectorAll(cstring(selector)).toArray.to(seq[JsObject])

proc text(element: JsObject): string = ($element.textContent.to(cstring)).strip
  ## Read text of element.

proc attribute(element: JsObject, name: string): string =
  ## Read attribute of element.
  $element.getAttribute(cstring(name)).to(cstring)

proc toBox(rect: JsObject): Box =
  ## Read box of rectangle of browser.
  (rect.left.to(float), rect.right.to(float), rect.top.to(float), rect.bottom.to(float))

proc box(element: JsObject): Box = element.getBoundingClientRect().toBox
  ## Read box of element.

func middle(box: Box): tuple[x, y: float] = ((box.left + box.right) / 2, (box.top + box.bottom) / 2)
  ## Give centre of box.


proc ended(name: string) =
  ## Report test as failed where any check failed since last test.
  report (if countFailures() > FAILURES: "  [FAILED] " else: "  [OK] ") & name
  FAILURES = countFailures()


func numbers(text: string): seq[float] =
  ## Read each number of text, its sign and marks between thousands included.
  var run = ""
  for c in text.replace("\u2212", "-") & " ":
    if c in Digits or (c in {'.', ','} and run.len > 0) or (c == '-' and run.len == 0): run.add c
    else:
      let number = run.replace(",", "").strip(leading = false, chars = {'.'})
      if number.len > 0 and number != "-": result.add number.parseFloat
      run = ""



#[ Words ]#

proc checkBoxes() =
  ## Hold that no text leaves window or box of its element, and none stands over other text.
  let width = WINDOW.innerWidth.to(float)
  expectThat DOCUMENT.documentElement.scrollWidth.to(float) <= width, "page never scrolls sideways"
  var lines: seq[tuple[text: string, node: int, box: Box]]
  for k, node in runsOfText().to(seq[JsObject]):
    let own = node.parentElement.box
    for rect in node.boxesOfText.to(seq[JsObject]):
      let line = rect.toBox
      if line.right - line.left < 1: continue
      let text = ($node.data.to(cstring)).strip
      expectThat line.left >= -1 and line.right <= width + 1, "`" & text & "` stays in window"
      expectThat line.left >= own.left - 1 and line.right <= own.right + 1,
        "`" & text & "` stays in its box"
      lines.add (text, k, line)
  expectThat lines.len > 150, "page draws its words; got `" & $lines.len & "` lines"

  # Compare lines of two texts; line box of small text reaches past its glyphs, so 3 px may meet.
  #   Lines of one text stay out, since line boxes of tight heading always meet.
  for i, a in lines:
    for b in lines[i+1..^1]:
      if a.node == b.node: continue
      let
        across = min(a.box.right, b.box.right) - max(a.box.left, b.box.left)
        down = min(a.box.bottom, b.box.bottom) - max(a.box.top, b.box.top)
      expectThat across <= 1 or down <= 3, "`" & a.text & "` stands clear of `" & b.text & "`"
  ended "Words stay inside their boxes and clear of each other"


proc checkVoice() =
  ## Hold that each shown word of page in false voice stands in brackets, so table holds it.
  let (values, names) = (SELECTOR_VALUES.all, SELECTOR_NAMES.all)
  for node in runsOfText().to(seq[JsObject]):
    let
      text = ($node.data.to(cstring)).strip
      element = node.parentElement
    if values.anyIt(it == element) or names.anyIt(it == element): continue
    expectThat text.startsWith("[") and text.endsWith("]"), "`" & text & "` comes from table"
  for name in ["title", "aria-label", "data-label"]:
    for element in all("[" & name & "]"):
      if names.anyIt(it == element): continue  # Role string of delegate, as its branch writes it.
      expectThat '[' in element.attribute(name), "`" & element.attribute(name) & "` of `" & name &
        "` comes from table"
  expectThat DOCUMENT.title.to(cstring).`$`.startsWith("["), "title comes from table"
  ended "Each shown word comes from table"



#[ Marks ]#

proc colourFilled(element: JsObject): string = $element.styleOf.backgroundColor.to(cstring)
  ## Read colour that element is filled with.


proc verdictShown(element: JsObject): string =
  ## Name verdict that colour of dot says, by dot of key that has same colour.
  for name in ["good", "short", "unclear"]:
    if all(".keys .dot." & name)[0].colourFilled == element.colourFilled: return name


proc heightAt(plot: JsObject, value: float): float =
  ## Give height in window at which axis of plot stands for value, from its first and last line.
  let
    lines = plot.all(".line")
    (first, last) = (lines[0], lines[^1])
    (low, high) = (first.text.numbers[0], last.text.numbers[0])
  first.box.top + (last.box.top - first.box.top) * (value - low) / (high - low)


proc checkCurves() =
  ## Hold that each dot and bar of each curve stands at values that dot says.
  ##   Page says whole percents, so mark may stand half percent off.
  var count = 0
  for plot in all(".curve .plot"):
    let
      own = plot.box
      (dots, bars) = (plot.all(".dot"), plot.all(".luck"))
      (point_x, point_y) = ((own.right - own.left) / 50, abs(plot.heightAt(1) - plot.heightAt(0)))
    expectThat dots.len > 0 and dots.len == bars.len, "each dot has its bar"
    for i, dot in dots:
      let
        said = dot.attribute("title")
        values = said.numbers  # Figure, share, count of claims, then low and high of bar.
        (centre, bar) = (dot.box.middle, bars[i].box)
      expectThat abs(centre.x - own.left - (values[0] - 50) * point_x) <= point_x / 2 + SLACK,
        "dot stands at its figure: `" & said & "`"
      expectThat abs(centre.y - plot.heightAt(values[1])) <= point_y / 2 + SLACK,
        "dot stands at its share: `" & said & "`"
      expectThat abs(bar.middle.x - centre.x) <= SLACK, "bar stands under its dot: `" & said & "`"
      expectThat abs(bar.bottom - plot.heightAt(values[3])) <= point_y / 2 + SLACK and
        abs(bar.top - plot.heightAt(values[4])) <= point_y / 2 + SLACK,
        "bar reaches from its low to its high: `" & said & "`"
      # Percents that round alike leave verdict open, so dot at end of its bar says nothing here.
      if values[1] notin [values[3], values[4]]:
        let is_outside = values[1] < values[3] or values[1] > values[4]
        expectThat (dot.verdictShown == "short") == is_outside, "colour says: `" & said & "`"
      inc count
  expectThat count > all(".curve .plot").len, "curves hold their dots; got `" & $count & "`"
  ended "Each dot and bar of each curve stands at its values"


proc checkTable() =
  ## Hold that each column of table is one axis: marks stand by value of row, and goal in line.
  let rows = all("tbody tr")
  for column in 0..3:
    let
      cells = rows.mapIt(it.all("td:not(.count)")[column])
      values = cells.mapIt(it.all("b")[0].text.numbers[0])
      centres = cells.mapIt(it.all(".dot")[0].box.middle.x - it.box.left)
      goals = cells.mapIt(it.all(".goal")[0].box.middle.x - it.box.left)
      goal = [0.0, 50, 90, 0][column]
      (least, most) = (values.minIndex, values.maxIndex)
      point = (centres[most] - centres[least]) / (values[most] - values[least])
    expectThat point > 0, "axis of column `" & $column & "` rises to right"
    for i, value in values:
      let place = centres[least] + (value - values[least]) * point
      expectThat abs(centres[i] - place) <= point + SLACK,
        "dot of `" & $value & "` stands on axis of column `" & $column & "`"
      expectThat abs(goals[i] - centres[least] - (goal - values[least]) * point) <= point + SLACK,
        "goal of column `" & $column & "` stands at `" & $goal & "`"

      # Band says its ends in tenths at most, holds its dot, and its colour says its verdict.
      let
        strip = cells[i].all(".strip")[0]
        ends = strip.attribute("title").numbers[1..2]  # First number is confidence of band.
        (dot, band) = (cells[i].all(".dot")[0], cells[i].all(".band")[0].box)
        is_across = ends[0] <= goal and goal <= ends[1]
      expectThat abs((band.right - band.left) - (ends[1] - ends[0]) * point) <= point + SLACK,
        "band is as wide as it says: `" & strip.attribute("title") & "`"
      expectThat band.left <= dot.box.middle.x + 1 and dot.box.middle.x <= band.right + 1,
        "band holds its dot"
      if goal in ends: continue  # End that rounds to goal leaves verdict open.
      if not is_across:
        let is_short = column in [0, 2] or ends[1] < goal
        expectThat (dot.verdictShown == "short") == is_short, "colour of `" & $value & "` in `" &
          $column & "` says verdict"
      else: expectThat dot.verdictShown != "short", "band across goal never falls short"
  ended "Each column of table is one axis"


proc checkWeeks() =
  ## Hold that each week stands at its values on axis that its curve draws.
  for plot in all(".week .plot"):
    let point = abs(plot.heightAt(1) - plot.heightAt(0))
    for i, dot in plot.all(".dot"):
      let
        said = dot.attribute("title")
        values = said.numbers  # Value, confidence of band, then its ends.
        band = plot.all(".band")[i].box
      expectThat abs(dot.box.middle.y - plot.heightAt(values[0])) <= point / 2 + SLACK,
        "week stands at its value: `" & said & "`"
      expectThat abs(band.bottom - plot.heightAt(values[2])) <= point / 2 + SLACK and
        abs(band.top - plot.heightAt(values[3])) <= point / 2 + SLACK,
        "band of week reaches between its ends: `" & said & "`"
  ended "Each week stands at its values"


proc checkCounts() =
  ## Hold that page loses no claim and no delegate between its parts.
  let
    counts = all(".counts")[0].text.numbers  # Claims, ranges, delegates, then days.
    few = all(".few")[0].text.numbers  # Delegates, least count, claims.
    rows = all("tbody .count").mapIt(it.text.numbers[0])
    names = all("tbody th").mapIt(it.text)
  expectThat rows.sum + few[2] == counts[0], "claims of rows and of others are all claims"
  expectThat float(rows.len) + few[0] == counts[2], "rows and others are all delegates"
  expectThat all(".grid h3").mapIt(it.text) == names, "each row has its curve, in same order"
  ended "No claim and no delegate is lost"



#[ Themes ]#

func light(colour: string): float =
  ## Compute relative luminance of colour, as WCAG 2.2 defines it.
  let parts = colour.numbers[0..2].mapIt((block:
    let part = it / 255
    if part <= 0.04045: part / 12.92 else: ((part + 0.055) / 1.055).pow(2.4)))
  0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]


proc checkThemes() =
  ## Hold that each theme gives ground of its own, and each text enough contrast on it.
  var grounds: seq[float]
  for theme in ["light", "dark"]:
    DOCUMENT.documentElement.setAttribute(cstring("data-theme"), cstring(theme))
    grounds.add ($DOCUMENT.body.groundUnder).light
    for node in runsOfText().to(seq[JsObject]):
      let
        element = node.parentElement
        (ink, ground) = (($element.styleOf.color.to(cstring)).light, ($element.groundUnder).light)
        contrast = (max(ink, ground) + 0.05) / (min(ink, ground) + 0.05)
      expectThat contrast >= CONTRAST_MIN, "`" & ($node.data.to(cstring)).strip & "` reads in `" &
        theme & "`; got contrast `" & contrast.formatFloat(ffDecimal, 2) & "`"
  expectThat grounds[0] > 0.8 and grounds[1] < 0.05, "light theme is light, and dark one dark"
  expectThat all("script").len == 1, "page runs no script of its own"
  ended "Text of each theme reads on its ground"



#[ Run ]#

proc runSuite(mode: string) =
  ## Run checks of mode, then report end.
  case mode
  of "words": checkBoxes()
  of "marks":
    checkCurves()
    checkTable()
    checkWeeks()
    checkCounts()
  of "themes": checkThemes()
  of "false":
    checkBoxes()
    checkVoice()
  else: expectThat false, "mode `" & mode & "` is known"
  reportEnd(if countFailures() > 0: 1 else: 0)


proc main() =
  ## Check page once it loaded, and its font faces with it.
  initReporter()
  let mode = $DOCUMENT.body.dataset.mode.to(cstring)
  WINDOW.addEventListener(cstring("load"), proc (event: JsObject) = runSuite(mode))


main()
