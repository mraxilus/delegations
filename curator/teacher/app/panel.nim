## Show what frame costs: curve of frame times, two bars, and row for each stage of frame.
##   Form follows two panels that exist, in pga_visualiser and in ricysoho (#1701).
##     | Part             | Shows                                                             |
##     |------------------|-------------------------------------------------------------------|
##     | curve            | share of frames under each time, for frame and for code in it     |
##     | bars             | mean frame and slowest one, split by stage                        |
##     | rows             | time of each stage, its steps, and what it copied, built or read  |
##   Ghost of both curves stays while fault is planted: those of same picture with none.
##     So person sees what fault costs, beside figures of it.
##     Panel keeps one ghost for each picture, with census shut and with it open, since open one
##         costs time of its own.
##     Cost: picture that opens with fault has no ghost until person takes each fault away.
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
  FRAMES_GHOST = 100
    ## Count frames from which newer figures without fault take place of older ones.
    ##   Hundredth of fewer is no frame, so panel names no slowest hundredth of them either.
    ##   Fewer do so only where older ones are fewer still, as where person plants next fault soon.

type  #  Define what figures stand for, and elements that panel writes.
  Drawn* = object
    ## Define what frame draws; figures of two frames can be compared where one thing differs.
    work*: WorkDrawn
    faults*: Faults
    is_census_open*: bool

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
  DRAWN_LAST: Drawn  ## Hold what frame behind last figures draws.
  GHOSTS: array[WorkDrawn, array[2, Costs]]
    ## Hold last figures without fault, for each picture with census shut and open; `frames` of 0
    ##     says that there are none.
    ##   Number of `bool` is index, since script of JS backend finds nothing by `bool` itself.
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


template ghost: untyped = GHOSTS[DRAWN_LAST.work][ord(DRAWN_LAST.is_census_open)]
  ## Alias figures without fault of what frame draws, never as copy.


proc keepGhost() =
  ## Keep last figures as ghost, where no fault stood behind them.
  if DRAWN_LAST.faults == {} and COSTS_SHOWN.frames > 0 and
      COSTS_SHOWN.frames >= min(ghost.frames, FRAMES_GHOST):
    ghost = COSTS_SHOWN


proc hasGhost(): bool = DRAWN_LAST.faults != {} and ghost.frames > 0
  ## Tell whether ghosts stand behind curves, as they do only beside fault.


proc axisDrawn(): float =
  ## Give axis that holds both curves and both ghosts, 0 where none of them stands.
  if COSTS_SHOWN.frames > 0: result = COSTS_SHOWN.axis
  if hasGhost(): result = max(result, ghost.axis)


template draw(name: string; costs: untyped; is_shown: bool) =
  ## Draw both curves of figures on axis that all share, or take them away.
  ##   Each path goes to its element at once, since script copies text that it keeps.
  let times_wider = (if is_shown: int(axisDrawn() / costs.axis) else: 1)
  byId(name & "-frame").setAttribute("d", cstring(
    if is_shown: costs.shares_frame.toPath(IS_LOGARITHMIC, times_wider) else: ""))
  byId(name & "-code").setAttribute("d", cstring(
    if is_shown: costs.shares_code.toPath(IS_LOGARITHMIC, times_wider) else: ""))

proc drawGhosts() = draw("ghost", ghost, hasGhost())
  ## Draw ghosts of both curves, where fault stands beside them.
  ##   Caller asks only where ghosts, axis or scale are others, since panel draws twice in second.

proc drawCurves() = draw("curve", COSTS_SHOWN, COSTS_SHOWN.frames > 0)
  ## Draw both curves of last figures, where there are any.


proc sayCurves() =
  ## Say what curves show: their axis, times of ghosts, and marks and lines of their scale.
  ##   Marks keep their places where no curve stands.
  let axis = axisDrawn()
  byId("ghosts").className = cstring(if hasGhost(): "ghosts" else: "ghosts absent")
  byId("ghost").write(
    if hasGhost(): language().ghostShown(ghost.code, ghost.interval) else: "")
  byId("axis").write(if axis > 0: language().axisShown(axis) else: "")
  if axis == 0: return
  for i, rate in RATES:
    let letters = max(($rate).len, language().markShown(1000 / rate).len)
    MARKS[i].hidden = not rate.isMarked(letters, axis)
    MARKS[i].style.left = cstring($(100_000 / (float(rate) * axis)) & "%")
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


proc sayCosts() =
  ## Say figures of times: those of curves, bars and rows.
  let costs {.cursor.} = COSTS_SHOWN
  byId("script").write(language().millisecondsShown(costs.code))
  byId("interval").write(language().millisecondsShown(costs.interval))
  byId("slow").write(
    if costs.slow.isSome: language().slowShown(costs.slow.get, costs.frames)
    else: language().fewShown(costs.frames)
  )
  sayCurves()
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


proc showCosts*(costs: Costs) =
  ## Show figures of times: curves, and what they say.
  ##   Count that began again, as at first turn of colours, gives fewer frames than figures before.
  let (is_first, axis_last) = (COSTS_SHOWN.frames == 0, axisDrawn())
  if costs.frames < COSTS_SHOWN.frames: keepGhost()
  COSTS_SHOWN = costs
  if is_first: sayFigures()
  if axisDrawn() != axis_last: drawGhosts()
  drawCurves()
  sayCosts()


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


proc dropCosts*(drawn: Drawn) =
  ## Drop each figure, so that none stays beside fault after it; rows keep their places.
  ##   Next ones are those of what frame draws from now on, and ghost of that one shows at once.
  keepGhost()
  DRAWN_LAST = drawn
  COSTS_SHOWN.frames = 0
  COUNTS_SHOWN = none(Counts)
  for id in ["script", "interval", "slow", "status"]: byId(id).textContent = ""
  drawGhosts()
  drawCurves()
  sayCurves()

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
  drawGhosts()
  drawCurves()
  sayCurves()


proc isLogarithmic*(): bool = IS_LOGARITHMIC  # For settings.
  ## Tell whether curve stands on scale of logarithms.


proc sayPanel*() =
  ## Write each sentence and number of panel anew, in language that page shows now.
  for i, rate in RATES: MARKS[i].lastElementChild.write(language().markShown(1000 / rate))
  byId("span").write(language().spanShown(READINGS))
  if COUNTS_SHOWN.isSome: showCounts(COUNTS_SHOWN.get)
  if COSTS_SHOWN.frames == 0:
    sayCurves()  # Ghosts can stand alone, as where page is paused.
    return
  sayCosts()
  sayFigures()
