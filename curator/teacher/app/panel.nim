## Show what frame costs: curve of frame times, two bars, and row for each stage of frame.
##   Form follows two panels that exist, in pga_visualiser and in ricysoho (#1701).
##     | Part             | Shows                                                             |
##     |------------------|-------------------------------------------------------------------|
##     | curve            | share of frames under each time, for frame and for code in it     |
##     | bars             | mean frame and slowest one, split by stage                        |
##     | rows             | time of each stage, its steps, and what it copied, built or read  |
##   Curve of code stands beside curve of frames.
##     Reason: screen starts frame at its own beat, so frame time stays while code gets slower,
##         until code misses beat.
##   Rows keep one order, since person compares two faults and row that moves is hard to follow.
##   Panel draws seldom, writes text and styles of elements that stand already, and reads no size.
##     So its own row, `Stage.Report`, stays small, and it never waits for layout inside its code.
##   Person who hears page takes bar by name that lists its pieces, and count by its stage.
##     Two sentences, of slowest frame and of both figures, come once after each pick.
##       Reason: new ones twice in second would never end.

{.experimental: "strictFuncs".}

import std/[jsffi, options, sequtils]

import pkg/tallier

import ../src/works
import ./[browser, costs, counts, curves, shown, wording]


const
  ORDER_SHOWN = [
    StageShown(Stage.Compute), Stage.Light, Stage.Colour, Stage.Census, Stage.Canvas, Stage.Keep,
    Stage.Elements, Stage.Report,
  ]
    ## Hold stages in order of list and of bars.
    ##   Colours of neighbours in it stay apart for colour-blind reader (`pages/works.html`).

type  #  Define elements that panel writes.
  Row = object  ## Define row of list.
    row, mean, longest, steps: JsObject
    found: JsObject
      ## Hold cell of second line, which says what stage copied, built or read.

  Bar = object  ## Define bar of one frame.
    line: JsObject  ## Hold bar itself, whose name says what its colours show.
    stages: array[StageShown, JsObject]
    browser, whole: JsObject

var  #  Hold elements and last figures; browser calls each handler with event alone.
  ROWS_STAGE: array[StageShown, Row]
  ROW_BROWSER, ROW_WAIT: Row
  BAR_MEAN, BAR_SLOWEST: Bar
  MARKS: array[RATES.len, JsObject]  ## Hold mark of each rate.
  LEVELS: array[SHARES_LINEAR.len, JsObject]  ## Hold line of each share.
  COSTS_SHOWN: Costs  ## Hold figures of last drawing, for change of scale and of language.
  COUNTS_SHOWN: Option[Counts]  ## Hold counts beside them, none since pick.
  IS_LOGARITHMIC: bool



#[ Building ]#

proc makeRow(name: Message, colour: string): Row =
  ## Make row of list, with dot in colour of its stage, and put it at end of list.
  ##   Row stays hidden until panel has figure for it.
  result.row = make("tr")
  result.row.hidden = true
  let head = make("th")
  head.scope = cstring("row")
  head.id = cstring("stage-" & colour)
  let dot = make("i", "dot")
  dot.dataset.stage = cstring(colour)
  head.append(dot, make("span", name))
  (result.mean, result.longest, result.steps) = (make("td"), make("td"), make("td"))
  result.row.append(head, result.mean, result.longest, result.steps)
  let line = make("tr", "found")
  result.found = make("td")
  result.found.colSpan = 4
  result.found.headers = head.id  # Else reader who hears page meets count with no stage.
  line.append(result.found)
  discard byId("stages").append(result.row, line)


proc makeBar(name: Message): Bar =
  ## Make bar of one frame, with one piece for each stage and one for browser.
  result.line = make("div", "split")
  result.line.setAttribute("role", "img")
  for stage in ORDER_SHOWN:
    result.stages[stage] = make("i")
    result.stages[stage].dataset.stage = cstring($stage)
    result.line.append(result.stages[stage])
  result.browser = make("i")
  result.browser.dataset.stage = cstring("Browser")
  result.line.append(result.browser)
  result.whole = make("span")
  let (group, cell) = (make("div"), make("dd"))
  cell.append(result.line, result.whole)
  group.append(make("dt", name), cell)
  discard byId("bars").append(group)


proc makeMarks() =
  ## Make mark of each rate: its line, its rate at top and its time at foot; and line of shares.
  ##   Mark hides until first figures give axis, since each one would stand at same place.
  for i, rate in RATES:
    MARKS[i] = make("div", if rate == 120: "mark budget" else: "mark")
    MARKS[i].hidden = true
    MARKS[i].append(make("b", text = $rate), make("b"))
    discard byId("marks").append(MARKS[i])
  for level in LEVELS.mitems:
    level = make("i")
    discard byId("levels").append(level)


proc preparePanel*() =
  ## Make each element of panel once, so that later drawing makes none; `sayPanel` fills them.
  makeMarks()
  BAR_MEAN = makeBar(Message.NameEvery)
  BAR_SLOWEST = makeBar(Message.NameSlowest)
  for stage in ORDER_SHOWN: ROWS_STAGE[stage] = makeRow(LUT_NAME_BY_STAGE[stage], $stage)
  ROW_BROWSER = makeRow(Message.StageBrowser, "Browser")
  ROW_WAIT = makeRow(Message.StageWait, "Wait")



#[ Showing ]#

proc write(element: JsObject, text: string) =
  ## Write text of element, where it holds other text.
  if element.textContent.to(cstring) != cstring(text): element.textContent = cstring(text)


proc showCurve() =
  ## Draw both curves of last figures, with marks and lines of their scale.
  let costs {.cursor.} = COSTS_SHOWN
  byId("curve-frame").setAttribute("d", cstring(costs.shares_frame.toPath(IS_LOGARITHMIC)))
  byId("curve-code").setAttribute("d", cstring(costs.shares_code.toPath(IS_LOGARITHMIC)))
  for i, rate in RATES:
    let letters = max(($rate).len, language().markShown(1000 / rate).len)
    MARKS[i].hidden = not rate.isMarked(letters, costs.axis)
    MARKS[i].style.left = cstring($(100_000 / (float(rate) * costs.axis)) & "%")
  for i, share in (if IS_LOGARITHMIC: SHARES_LOGARITHMIC else: SHARES_LINEAR):
    LEVELS[i].style.top = cstring($(100 * (1 - height(1 - share, IS_LOGARITHMIC))) & "%")
    LEVELS[i].write(language().percentShown(share))


func wait(split: Split): Option[float] =
  ## Give time of frame that no stage took, and browser neither.
  ##   None where parts pass their frame, as mean of browser comes from some frames alone.
  let rest = split.whole - split.browser.get(0) - split.stages.foldl(a + b, 0.0)
  if rest >= 0: some(rest) else: none(float)


proc showBar(bar: Bar, split: Split) =
  ## Give each piece of bar its share of frame.

  template widen(piece: JsObject, ms: float) =
    ## Give piece width of its time; piece of none goes, since bar leaves gap beside each one.
    piece.hidden = ms <= 0
    piece.style.width = cstring($(100 * ms / max(split.whole, 0.001)) & "%")

  for stage in ORDER_SHOWN: bar.stages[stage].widen(split.stages[stage])
  bar.browser.widen(split.browser.get(0))
  bar.whole.write(language().millisecondsShown(split.whole))

  # Name bar by its pieces, since colours alone say them to eye.
  var parts: seq[tuple[name: string, milliseconds: float]]
  for stage in ORDER_SHOWN:
    if split.stages[stage] > 0:
      parts.add (LUT_NAME_BY_STAGE[stage].words(language()), split.stages[stage])
  if split.browser.get(0) > 0:
    parts.add (Message.StageBrowser.words(language()), split.browser.get)
  let wait = split.wait
  if wait.isSome: parts.add (Message.StageWait.words(language()), wait.get)
  bar.line.setAttribute("aria-label", cstring(language().splitShown(parts, split.whole)))


proc showTimes(row: Row; mean, longest: float) =
  ## Write both times of row.
  row.mean.write(language().numberShown(mean))
  row.longest.write(language().numberShown(longest))


proc sayFigures() =
  ## Say slowest frame and both figures to person who hears page.
  let costs {.cursor.} = COSTS_SHOWN
  byId("status").write(language().figuresShown(costs.slowest.whole, costs.code, costs.interval))


proc showCosts*(costs: Costs) =
  ## Show figures of times: curve, bars and rows.
  let is_first = COSTS_SHOWN.frames == 0
  COSTS_SHOWN = costs
  if is_first: sayFigures()
  byId("script").write(language().millisecondsShown(costs.code))
  byId("interval").write(language().millisecondsShown(costs.interval))
  byId("axis").write(language().axisShown(costs.axis))
  byId("slow").write(
    if costs.slow.isSome: language().slowShown(costs.slow.get, costs.frames)
    else: language().fewShown(costs.frames)
  )
  showCurve()
  BAR_MEAN.showBar(costs.mean)
  BAR_SLOWEST.showBar(costs.slowest)
  for stage in ORDER_SHOWN:
    ROWS_STAGE[stage].showTimes(costs.mean.stages[stage], costs.longest[stage])
    if costs.longest[stage] > 0: ROWS_STAGE[stage].row.hidden = false
  ROW_BROWSER.row.hidden = costs.mean.browser.isNone
  let wait = costs.mean.wait
  ROW_WAIT.row.hidden = false
  if costs.mean.browser.isSome:
    ROW_BROWSER.mean.write(language().numberShown(costs.mean.browser.get))
  ROW_WAIT.mean.write(if wait.isSome: language().numberShown(wait.get) else: "")


proc showCounts*(counts: Counts) =
  ## Show what each stage did in one frame, and hide row of stage that never ran.
  COUNTS_SHOWN = some(counts)
  for stage in ORDER_SHOWN:
    let row = ROWS_STAGE[stage]

    template found(is_found: bool, words: string) =
      ## Add words to line of row, where stage did such thing.
      if is_found: row.found.append(make("span", text = words))

    template count: untyped = counts[stage]
      ## Alias counts of stage, never as copy.

    row.row.hidden = count.runs == 0
    row.steps.write(if count.steps.isSome: language().countShown(count.steps.get) else: "")
    row.found.textContent = ""
    found(count.runs > 1, language().runsShown(count.runs))
    found(count.whole(Measure.Copies) > 0,
      language().copiesShown(count.whole(Measure.Copies), count.whole(Measure.BytesCopied)))
    found(count.whole(Measure.Allocations) > 0,
      language().arraysShown(count.whole(Measure.Allocations), count.whole(Measure.BytesAllocated)))
    found(count.whole(Measure.Elements) > 0,
      language().elementsShown(count.whole(Measure.Elements)))
    found(count.whole(Measure.SizesRead) > 0, language().sizesShown(count.whole(Measure.SizesRead)))


proc dropCosts*() =
  ## Drop each figure, so that none stays beside fault after it; rows keep their places.
  COSTS_SHOWN.frames = 0
  COUNTS_SHOWN = none(Counts)
  for id in ["script", "interval", "axis", "slow", "status"]: byId(id).textContent = ""
  for id in ["curve-frame", "curve-code"]: byId(id).setAttribute("d", "")

  proc drop(row: Row) =
    ## Drop figures of one row.
    for cell in [row.mean, row.longest, row.steps, row.found]: cell.textContent = ""

  proc drop(bar: Bar) =
    ## Drop figures of one bar.
    for piece in bar.stages: piece.style.width = "0"
    bar.browser.style.width = "0"
    bar.whole.textContent = ""
    bar.line.removeAttribute("aria-label")

  for row in ROWS_STAGE: row.drop
  ROW_BROWSER.drop
  ROW_WAIT.drop
  BAR_MEAN.drop
  BAR_SLOWEST.drop


proc turnScale*() =
  ## Change scale of curve between linear and logarithmic one, and draw it so.
  IS_LOGARITHMIC = not IS_LOGARITHMIC
  byId("log").setAttribute("aria-pressed", cstring($IS_LOGARITHMIC))
  if COSTS_SHOWN.frames > 0: showCurve()


proc isLogarithmic*(): bool = IS_LOGARITHMIC  # For settings.
  ## Tell whether curve stands on scale of logarithms.


proc sayPanel*() =
  ## Write each sentence and number of panel anew, in language that page shows now.
  for i, rate in RATES: MARKS[i].lastElementChild.write(language().markShown(1000 / rate))
  byId("span").write(language().spanShown(READINGS))
  if COUNTS_SHOWN.isSome: showCounts(COUNTS_SHOWN.get)
  if COSTS_SHOWN.frames == 0: return
  showCosts(COSTS_SHOWN)
  sayFigures()
