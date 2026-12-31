## Drive built page of forecasts in Chromium, in each mode that `data-mode` of `body` names.
##   `tools/page.nim drive` runs this script at end of page, whose only script it is.
##
##   |----------|-------------------------------------------------------------------------------|
##   | Mode     | What it holds                                                                 |
##   |----------|-------------------------------------------------------------------------------|
##   | `words`  | words stay inside their boxes, no two of them stand over each other, and page |
##   |          | never scrolls sideways; path of page stands above its heading                 |
##   | `marks`  | each mark, bar, band and line stands where its values say, on axis that page  |
##   |          | draws, looks as key says of its verdict, and lies over all else               |
##   | `themes` | both themes that viewer can name give text and marks that eye reads           |
##   | `false`  | same as `words`, over page in false voice: each shown word comes from table   |
##   |----------|-------------------------------------------------------------------------------|
##
##   Suite reads geometry that browser drew, and values that page says as text (IX.5).
##     So fault of drawing or of style fails it, and no routine of page is called.
##   Suite of drawing holds which verdict each mark takes, and which value stands beside which
##       words (`tests/suites/test_drawing.nim`).
##   Rows of logs change what page draws, so no check needs verdict or part that rows of one day
##       give.
##   Not covered: theme that system names where viewer names none, as Chromium of drive takes no
##       setting of it.

{.experimental: "strictFuncs".}

import std/[algorithm, jsffi, math, sequtils, strutils]

import ../../app/shown
import ./report


const  #  Fix bounds of checks, and elements that hold values.
  SLACK = 1.5  ## Bound distance of mark from its place, in pixels, past rounding of its value.
  CONTRAST_MIN = 4.5  ## Bound contrast of text below, as WCAG 2.2 asks at 1.4.3 of small text.
  CONTRAST_MARK_MIN = 3.0
    ## Bound contrast of mark below, as WCAG 2.2 asks at 1.4.11 of part that reader needs.
  GOALS = [0.0, 50, 90, 0]  ## List goal of each column of table, as its value reads.
  COLUMNS_AT = [0, 2]  ## List columns whose values should stand at goal; other ones pass it.
  PLAIN = Voice(language: LANGUAGE_PAGE)  ## Hold voice of page in words of table.
  ADDRESS_REPOSITORY = "https://claude.ai/artifact/6GF2uGVac5PPzAhY5Cnf1c"
    ## Hold address of page of repository, which root `README.md` names.
  ADDRESS_ARTIFACT = "https://claude.ai/artifact/"  ## Open address of each published page.
  SELECTOR_VALUES = "td b, .line b, .tick, .value, .figure > b"
    ## Select elements that hold value alone, which stands in no table of words.
  SELECTOR_NAMES = "tbody th, .curve h3, .limits a, .path a, .path span"
    ## Select elements that hold name of role, of paper or of page in path, which is no word either.

type
  Box = tuple[left, right, top, bottom: float]  ## Define box of element, in pixels of window.
  Look = tuple[hue, border, corner, turn: string]
    ## Define how mark looks past its size: its hue, width of its border, its corners and turn.

let  #  Name globals of browser suite reaches.
  WINDOW {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

proc toArray(iterable: JsObject): JsObject {.importjs: "Array.from(#)".}
  ## Copy iterable of browser into array.

proc styleOf(element: JsObject): JsObject {.importjs: "getComputedStyle(#)".}
  ## Read computed style of element.

proc styleBefore(element: JsObject): JsObject {.importjs: "getComputedStyle(#, '::before')".}
  ## Read computed style of what style sheet puts before element.

proc runsOfText(): JsObject {.importjs:
    "(() => { const runs = []; const walker = document.createTreeWalker(document.body, 4); " &
        "while (walker.nextNode()) { const n = walker.currentNode; const p = n.parentElement; " &
        "if (n.data.trim() && !p.closest('script, style, .heard') && " &
        "p.getClientRects().length) " &
        "runs.push(n); } return runs; })()".}
  ## List nodes of text that page draws; text for who hears page alone stays out.

proc boxesOfText(node: JsObject): JsObject {.importjs:
    "((n) => { const r = document.createRange(); r.selectNodeContents(n); " &
        "return Array.from(r.getClientRects()); })(#)".}
  ## Give box of each line of text of node.

proc isAtop(mark: JsObject): bool {.importjs:
    "((m) => { m.scrollIntoView({block: 'center'}); const b = m.getBoundingClientRect(); " &
        "const e = document.elementFromPoint((b.left + b.right) / 2, (b.top + b.bottom) / 2); " &
        "return e !== null && e.matches('.dot'); })(#)".}
  ## Decide whether mark, or mark beside it, lies over all else at its centre.
  ##   Two marks can meet, and each stays seen, so either one passes.

proc isClear(text: JsObject): bool {.importjs:
    "((t) => { t.scrollIntoView({block: 'center'}); const b = t.getBoundingClientRect(); " &
        "const e = document.elementFromPoint((b.left + b.right) / 2, (b.top + b.bottom) / 2); " &
        "return e === t && getComputedStyle(t).backgroundColor !== 'rgba(0, 0, 0, 0)'; })(#)".}
  ## Decide whether text lies over all else on ground of its own, so no line runs through it.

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
  ##   Width of window leaves out its scroll bar, which `innerWidth` counts.
  let width = DOCUMENT.documentElement.clientWidth.to(float)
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

  # Hold that browser rounds no glyph to whole pixels, on labels, which have no letter spacing.
  let widths = all(".line b").mapIt(it.box.right - it.box.left)
  expectThat widths.anyIt(abs(it - round(it)) > 0.1), "browser keeps true width of each glyph"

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


proc checkMessages() =
  ## Hold that page shows each message of table, so no part of it is lost or hidden.
  ##   Head of page holds two for search and tab, and label of curve one for who hears page.
  ##   Page shows one word of gap, for side it is on, and names claims that roll took once one did.
  ##   Card of phone has name of role as its head, so no column names it there.
  const elsewhere = {Message.Title, Message.Search, Message.NameAll, Message.UnitSure,
    Message.UnitCareful, Message.LimitRolledHead}
  let
    shown = runsOfText().to(seq[JsObject]).mapIt(($it.data.to(cstring)).strip)
    has_cards = all("thead")[0].getClientRects().length.to(int) == 0
  expectThat [Message.UnitSure, Message.UnitCareful].countIt(PLAIN.words(it) in shown) == 1,
    "page says one side of gap"
  for message in Message:
    if message in elsewhere or (has_cards and message == Message.ColumnRole): continue
    expectThat PLAIN.words(message) in shown, "page shows `" & PLAIN.words(message) & "`"
  for name in all("tbody th"):  # Curve shows same name, so list of texts would pass one lost here.
    expectThat name.getClientRects().length.to(int) > 0 and
      $name.styleOf.visibility.to(cstring) == "visible", "table shows role `" & name.text & "`"
  ended "Page shows each message of table, and name of each role"


proc checkHeard() =
  ## Hold that text for who hears page alone is spoken, takes no place, and stands in no sight.
  let own = all(".heard")
  expectThat own.len > 0, "page holds text for who hears it"
  for element in own:
    let (style, box) = (element.styleOf, element.box)
    expectThat $style.display.to(cstring) != "none" and
      $style.visibility.to(cstring) == "visible", "`" & element.text & "` is spoken"
    expectThat box.right - box.left <= 1 and box.bottom - box.top <= 1 and
      $style.clipPath.to(cstring) != "none", "`" & element.text & "` stands in no sight"
  ended "Text for who hears page is spoken and not seen"


proc checkLanguage() =
  ## Hold that each part of page names its language itself, since host writes root of page.
  let parts = all("body > :not(script)")
  expectThat parts.len == 3, "page has its three parts"
  for part in parts:
    expectThat part.getAttribute("lang") == DOCUMENT.documentElement.getAttribute("lang") and
      part.attribute("lang") == $LANGUAGE_PAGE, "part of page names its language"
  ended "Each part of page names its language"


proc checkPath() =
  ## Hold that path stands above heading, links each page above this one, and reads as title.
  ##   Build takes path from `koch name-pages`, so page above that has no link fails here.
  let
    path = all(".path")[0]
    names = path.all("a, span:not([aria-hidden])")
    addresses = path.all("a").mapIt(it.attribute("href"))
  expectThat path.getClientRects().length.to(int) > 0 and
    $path.styleOf.visibility.to(cstring) == "visible", "page shows its path"
  expectThat path.box.bottom <= all("h1")[0].box.top, "path stands above heading"
  expectThat names.len == 3 and addresses.len == names.len - 1,
    "each name of path but last is link; got `" & addresses.join(" ") & "`"
  expectThat addresses[0] == ADDRESS_REPOSITORY, "path opens with page of repository"
  expectThat addresses.deduplicate.len == addresses.len and
    addresses.allIt(it.startsWith(ADDRESS_ARTIFACT)), "each link of path names page of its own"
  for link in path.all("a"):
    expectThat "underline" in $link.styleOf.textDecorationLine.to(cstring),
      "link `" & link.text & "` looks as one"
  expectThat path.text.splitWhitespace.join(" ") == $DOCUMENT.title.to(cstring),
    "path reads as title; got `" & path.text & "`"
  ended "Path of page stands above its heading"


proc checkVoice() =
  ## Hold that each shown word of page in false voice stands in brackets, so table holds it.
  let (values, names) = (SELECTOR_VALUES.all, SELECTOR_NAMES.all)
  for node in runsOfText().to(seq[JsObject]):
    let
      text = ($node.data.to(cstring)).strip
      element = node.parentElement
    if values.anyIt(it == element) or names.anyIt(it == element): continue
    expectThat text.startsWith("[") and text.endsWith("]"), "`" & text & "` comes from table"
  for name in ["title", "aria-label"]:
    for element in all("[" & name & "]"):
      if names.anyIt(it == element): continue  # String of role, as its branch writes it.
      expectThat '[' in element.attribute(name), "`" & element.attribute(name) & "` of `" & name &
        "` comes from table"
  for element in all(".heard"):
    expectThat element.text.startsWith("["), "`" & element.text & "` comes from table"
  expectThat DOCUMENT.title.to(cstring).`$`.startsWith("["), "title comes from table"
  ended "Each shown word comes from table"



#[ Marks ]#

proc colourOutline(element: JsObject): string =
  ## Read colour that sets mark apart from its ground: its border where it has one, else its fill.
  let style = element.styleOf
  if ($style.borderTopWidth.to(cstring)).numbers[0] > 0: $style.borderTopColor.to(cstring)
  else: $style.backgroundColor.to(cstring)


proc look(element: JsObject): Look =
  ## Read how mark looks past its size.
  let style = element.styleOf
  (hue: element.colourOutline, border: $style.borderTopWidth.to(cstring),
    corner: $style.borderTopLeftRadius.to(cstring), turn: $style.rotate.to(cstring))


proc verdictShown(element: JsObject): string =
  ## Name verdict that look of mark says, by mark of key that looks alike; empty where none does.
  for name in ["good", "short", "unclear"]:
    if all(".keys .dot." & name)[0].look == element.look: return name


proc checkVerdict(element: JsObject; low, high, goal: float; is_at: bool; said: string) =
  ## Hold look of mark against its band and goal, as page says them in whole units or tenths.
  ##   Band that ends within unit of bound of verdict leaves it open, as page rounds each end.
  ##   Mark of few claims gives no clear answer wherever it stands, so that look always passes.
  let shown = element.verdictShown
  expectThat shown.len > 0, "mark looks as one of key: `" & said & "`"
  if shown == "unclear" or min(abs(low - goal), abs(high - goal)) < 1: return
  let expected =
    if low < goal and goal < high: (if is_at: "good" else: "unclear")
    elif is_at or high < goal: "short"
    else: "good"
  expectThat shown == expected, "look says `" & expected & "`: `" & said & "`"
  if expected == "good" and is_at:
    expectThat max(goal - low, high - goal) <= 6, "good stands near its goal: `" & said & "`"


proc checkKey() =
  ## Hold that key shows each verdict by look of its own, beside words of that verdict.
  let marks = ["good", "short", "unclear"].mapIt(all(".keys .dot." & it)[0])
  expectThat marks.mapIt(it.look).deduplicate.len == 3, "each verdict looks its own way"
  expectThat marks.mapIt((it.look.border, it.look.corner, it.look.turn)).deduplicate.len == 3,
    "each verdict has shape of its own, past its hue"
  expectThat marks.mapIt(it.parentElement.text) ==
    [Message.KeyGood, Message.KeyShort, Message.KeyUnclear].mapIt(PLAIN.words(it)),
    "words of key stand beside their verdict"
  ended "Key shows each verdict by shape, hue and words"


proc heightAt(plot: JsObject, value: float): float =
  ## Give height in window at which axis of plot stands for value, from its first and last line.
  let
    lines = plot.all(".line")
    (first, last) = (lines[0], lines[^1])
    (low, high) = (first.text.numbers[0], last.text.numbers[0])
  first.box.top + (last.box.top - first.box.top) * (value - low) / (high - low)


proc checkLine(plot: JsObject, name: string) =
  ## Hold that dashed line runs where figures are true, from 50% to 100%.
  let
    own = plot.box
    line = plot.all("path")[0].box
  expectThat abs(line.left - own.left) <= SLACK and abs(line.right - own.right) <= SLACK,
    "line of `" & name & "` runs from first figure to last"
  expectThat abs(line.bottom - plot.heightAt(50)) <= SLACK and
    abs(line.top - plot.heightAt(100)) <= SLACK, "line of `" & name & "` runs from 50% to 100%"


proc checkTicks(plot: JsObject, name: string) =
  ## Hold that each figure along foot of curve stands at its place, from 50% to 100%.
  ##   Last one ends at its place, so that it stays inside curve.
  let (own, ticks) = (plot.box, plot.all(".tick"))
  expectThat ticks.len >= 3, "foot of `" & name & "` names its figures"
  for i, tick in ticks:
    let
      place = own.left + (tick.text.numbers[0] - 50) / 50 * (own.right - own.left)
      at = (if i == ticks.high: tick.box.right else: tick.box.middle.x)
    expectThat abs(at - place) <= SLACK, "`" & tick.text & "` of `" & name & "` stands at its place"


proc checkSizes(dots: openArray[JsObject], name: string) =
  ## Hold that mark of more claims is larger, and none smaller; marks of alike counts can tie.
  ##   Least mark holds 20 claims, and half as many again widen it by 0.3 px on small curve.
  let sizes = dots.mapIt((count: it.attribute("title").numbers[2],
    width: ($it.styleOf.width.to(cstring)).numbers[0])).sorted
  for i in 1..sizes.high:
    expectThat sizes[i].width >= sizes[i-1].width, "mark of `" & name & "` grows with its claims"
  expectThat sizes[^1].count < 1.5 * sizes[0].count or sizes[^1].width > sizes[0].width + 0.2,
    "largest mark of `" & name & "` stands out"


proc checkCurves() =
  ## Hold that each mark and bar of each curve stands at values that mark says.
  ##   Page says whole percents, so mark may stand half percent off.
  var count = 0
  for plot in all(".curve .plot"):
    let
      own = plot.box
      (dots, bars) = (plot.all(".dot"), plot.all(".luck"))
      (point_x, point_y) = ((own.right - own.left) / 50, abs(plot.heightAt(1) - plot.heightAt(0)))
    plot.checkLine(plot.attribute("aria-label"))
    plot.checkTicks(plot.attribute("aria-label"))
    expectThat dots.len > 0 and dots.len == bars.len, "each mark has its bar"
    dots.checkSizes(plot.attribute("aria-label"))
    for i, dot in dots:
      let
        said = dot.attribute("title")
        values = said.numbers  # Figure, share, count of claims, then low and high of bar.
        (centre, bar) = (dot.box.middle, bars[i].box)
      expectThat abs(centre.x - own.left - (values[0] - 50) * point_x) <= point_x / 2 + SLACK,
        "mark stands at its figure: `" & said & "`"
      expectThat abs(centre.y - plot.heightAt(values[1])) <= point_y / 2 + SLACK,
        "mark stands at its share: `" & said & "`"
      expectThat abs(bar.middle.x - centre.x) <= SLACK, "bar stands under its mark: `" & said & "`"
      expectThat abs(bar.bottom - plot.heightAt(values[3])) <= point_y / 2 + SLACK and
        abs(bar.top - plot.heightAt(values[4])) <= point_y / 2 + SLACK,
        "bar reaches from its low to its high: `" & said & "`"
      # Percents that round alike leave verdict open, so mark at end of its bar says nothing here.
      if values[1] notin [values[3], values[4]]:
        let is_outside = values[1] < values[3] or values[1] > values[4]
        expectThat (dot.verdictShown == "short") == is_outside, "look says: `" & said & "`"
      inc count
  expectThat count > all(".curve .plot").len, "curves hold their marks; got `" & $count & "`"
  ended "Each mark, bar and line of each curve stands at its values"


proc checkAtop() =
  ## Hold that nothing covers any mark: no ground, bar, band or line; and none any value of weeks.
  for selector in [".curve .dot", ".strip .dot", ".week .dot"]:
    for i, dot in all(selector):
      expectThat dot.isAtop, "mark " & $i & " of `" & selector & "` lies over all else"

  for value in all(".week .value"):
    expectThat value.isClear, "no line runs through `" & value.text & "` of weeks"

  # No week need stand at its goal today, so move one onto middle of that line.
  for i, plot in all(".week .plot"):
    let
      dot = plot.all(".dot")[0]
      kept = dot.style.bottom
    dot.style.bottom = cstring("calc(" & $plot.all(".goal")[0].style.bottom.to(cstring) &
      " + 0.75px)")
    expectThat dot.isAtop, "week at goal of plot " & $i & " lies over its line"
    dot.style.bottom = kept
  ended "Nothing covers any mark or value"


proc checkAxes() =
  ## Hold that first curve names figure said along its foot, and share that came true at its top.
  let
    plot = all(".large .plot")[0].box
    (said, held) = (all(".said")[0], all(".held")[0])
  expectThat said.text == PLAIN.words(Message.AxisSaid) and said.box.top > plot.bottom,
    "figure said is named under curve"
  expectThat held.text == PLAIN.words(Message.AxisHeld) and held.box.bottom <= plot.top + SLACK,
    "share that came true is named above curve"
  ended "First curve names its axes"


proc checkTable() =
  ## Hold that each column of table is one axis: marks stand by value of row, and goal in line.
  let rows = all("tbody tr")
  for column in 0..3:
    let
      cells = rows.mapIt(it.all("td:not(.count)")[column]).filterIt(it.all(".dot").len > 0)
      values = cells.mapIt(it.all("b")[0].text.numbers[0])
      centres = cells.mapIt(it.all(".dot")[0].box.middle.x - it.box.left)
      goal = GOALS[column]
      (least, most) = (values.minIndex, values.maxIndex)
      point = (centres[most] - centres[least]) / (values[most] - values[least])

    proc place(value: float): float = centres[least] + (value - values[least]) * point
      ## Give place of value on axis of column, from left side of cell.

    expectThat point > 0, "axis of column `" & $column & "` rises to right"
    for i, value in values:
      let
        said = cells[i].all(".strip")[0].attribute("title")
        ends = said.numbers[1..2]  # First number is confidence of band.
        dot = cells[i].all(".dot")[0]
        (line, band) = (cells[i].all(".goal")[0].box, cells[i].all(".band")[0].box)
        left = cells[i].box.left
      expectThat abs(centres[i] - value.place) <= point + SLACK,
        "mark of `" & $value & "` stands on axis of column `" & $column & "`"
      expectThat abs(line.middle.x - left - goal.place) <= point + SLACK,
        "line of column `" & $column & "` stands at `" & $goal & "`"
      expectThat abs(band.left - left - ends[0].place) <= point + SLACK and
        abs(band.right - left - ends[1].place) <= point + SLACK,
        "band of column `" & $column & "` reaches between its ends: `" & said & "`"

      # Look of mark follows its band, and words for who hears page say verdict of that look.
      dot.checkVerdict(ends[0], ends[1], goal, column in COLUMNS_AT, said)
      let words = [Message.KeyGood, Message.KeyShort, Message.KeyUnclear].mapIt(PLAIN.words(it))
      expectThat ["good", "short", "unclear"].find(dot.verdictShown) ==
        words.find(cells[i].all(".heard")[0].text), "words say verdict of mark: `" & said & "`"
      expectThat cells[i].all(".heard")[1].text == said, "words say band of mark: `" & said & "`"
  ended "Each column of table is one axis"


proc checkWeeks() =
  ## Hold that each week stands at its day and values, and lines at goal and between weeks.
  for k, plot in all(".week .plot"):
    let
      point = abs(plot.heightAt(1) - plot.heightAt(0))
      (dots, bands, ticks) = (plot.all(".dot"), plot.all(".band"), plot.all(".tick"))
      own = plot.box
      path = ($plot.all("path")[0].getAttribute("d").to(cstring)).multiReplace(("M", " "),
        ("L", " ")).numbers
      values_shown = plot.all(".value")
    expectThat abs(plot.all(".goal")[0].box.middle.y - plot.heightAt(GOALS[k])) <= SLACK,
      "line stands at goal of `" & $k & "`"
    expectThat path.len == 2 * dots.len, "line runs through each week"
    for i, dot in dots:
      let
        said = dot.attribute("title")
        values = said.numbers[^4..^1]  # Value, confidence of band, then its ends.
        (centre, band) = (dot.box.middle, bands[i].box)
      expectThat abs(centre.y - plot.heightAt(values[0])) <= point / 2 + SLACK,
        "week stands at its value: `" & said & "`"
      expectThat abs(band.bottom - plot.heightAt(values[2])) <= point / 2 + SLACK and
        abs(band.top - plot.heightAt(values[3])) <= point / 2 + SLACK and
        abs(band.middle.x - centre.x) <= SLACK,
        "band of week reaches between its ends: `" & said & "`"
      expectThat abs(own.left + path[2*i] / 100 * (own.right - own.left) - centre.x) <= SLACK and
        abs(own.top + path[2*i+1] / 100 * (own.bottom - own.top) - centre.y) <= SLACK,
        "line meets mark of week: `" & said & "`"
      dot.checkVerdict(values[2], values[3], GOALS[k], k in COLUMNS_AT, said)
      for tick in ticks:
        if tick.text notin said: continue
        expectThat abs(tick.box.middle.x - centre.x) <= SLACK, "week stands over its day: `" &
          said & "`"
      if i in [0, dots.high]:
        let value = values_shown[ord(i > 0)]
        expectThat value.text in said and abs(value.box.middle.x - centre.x) <= SLACK and
          value.box.bottom <= band.top + 1, "value stands over its week: `" & said & "`"
    expectThat ticks.countIt(it.text in dots.mapIt(it.attribute("title")).join(" ")) >=
      ticks.len - 1, "days of axis are those of weeks"
  ended "Each week stands at its day and values"


proc checkCounts() =
  ## Hold that page loses no claim and no role between its parts.
  let
    counts = all(".counts")[0].text.numbers  # Claims, ranges, roles, then days.
    few = all(".few")[0].text.numbers & @[0.0, 0, 0]
      # Roles, least count, claims; page says nothing where each role takes row.
    rows = all("tbody .count b").mapIt(it.text.numbers[0])
    names = all("tbody th").mapIt(it.text)
  expectThat rows.sum + few[2] == counts[0], "claims of rows and of others are all claims"
  expectThat float(rows.len) + few[0] == counts[2], "rows and others are all roles"
  expectThat all(".grid h3").mapIt(it.text) == names, "each row has its curve, in same order"
  ended "No claim and no role is lost"



#[ Themes ]#

func light(colour: string): float =
  ## Compute relative luminance of colour, as WCAG 2.2 defines it.
  let parts = colour.numbers[0..2].mapIt((block:
    let part = it / 255
    if part <= 0.04045: part / 12.92 else: ((part + 0.055) / 1.055).pow(2.4)))
  0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]


func contrast(a, b: string): float =
  ## Compute contrast of two colours, as WCAG 2.2 defines it.
  (max(a.light, b.light) + 0.05) / (min(a.light, b.light) + 0.05)


proc checkThemes() =
  ## Hold that each theme gives ground of its own, and each text and mark enough contrast on it.
  var grounds: seq[float]
  for theme in ["light", "dark"]:
    DOCUMENT.documentElement.setAttribute(cstring("data-theme"), cstring(theme))
    grounds.add ($DOCUMENT.body.groundUnder).light
    for node in runsOfText().to(seq[JsObject]):
      let
        element = node.parentElement
        found = contrast($element.styleOf.color.to(cstring), $element.groundUnder)
      expectThat found >= CONTRAST_MIN, "`" & ($node.data.to(cstring)).strip & "` reads in `" &
        theme & "`; got contrast `" & found.formatFloat(ffDecimal, 2) & "`"

    # Hold marks too: each shape, bar and band, and each line that has goal or truth on it.
    for selector in [".dot", ".luck", ".band", ".goal", ".plot path"]:
      for element in all(selector):
        let
          ground = $element.parentElement.groundUnder
          outline =
            if selector == ".plot path": $element.styleOf.stroke.to(cstring)
            else: element.colourOutline
          found = contrast(outline, ground)
        expectThat found >= CONTRAST_MARK_MIN, "`" & selector & "` shows in `" & theme &
          "`; got contrast `" & found.formatFloat(ffDecimal, 2) & "`"
        expectThat $element.styleOf.opacity.to(cstring) == "1" and
          $element.styleOf.visibility.to(cstring) == "visible", "`" & selector & "` is drawn"

    # Any verdict can stand on ground of first curve, so hold each one there.
    let
      mark = all(".large .dot")[0]
      class_kept = mark.className
    for name in ["good", "short", "unclear"]:
      mark.className = cstring("dot " & name)
      let found = contrast(mark.colourOutline, $mark.parentElement.groundUnder)
      expectThat found >= CONTRAST_MARK_MIN, "mark `" & name & "` shows on first curve in `" &
        theme & "`; got contrast `" & found.formatFloat(ffDecimal, 2) & "`"
    mark.className = class_kept

    # Text names blue, orange and grey, so key must have them.
    let hues = ["good", "short", "unclear"].mapIt(all(".keys .dot." & it)[0].colourOutline.numbers)
    expectThat hues[0][2] > 1.5 * hues[0][0] and hues[1][0] > 1.5 * hues[1][2] and
      max(hues[2]) < 1.3 * min(hues[2]), "good is blue, short is orange, and unclear is grey"
  expectThat grounds[0] > 0.8 and grounds[1] < 0.05, "light theme is light, and dark one dark"
  expectThat all("script").len == 1, "page runs no script of its own"
  ended "Text and marks of each theme read on their ground"



#[ Run ]#

proc runSuite(mode: string) =
  ## Run checks of mode, then report end.
  case mode
  of "words":
    checkBoxes()
    checkMessages()
    checkHeard()
    checkLanguage()
    checkPath()
  of "marks":
    checkKey()
    checkCurves()
    checkAxes()
    checkTable()
    checkWeeks()
    checkCounts()
    checkAtop()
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
