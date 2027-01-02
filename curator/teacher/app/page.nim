## Run page of three works, compiled to JavaScript: draw picked one in each frame, and time it.
##   Person picks picture and fault, turns colours, pauses, and opens census.
##     Each act changes state alone, and next frame shows it, so many acts cost one drawing.
##     Picks stand in `picks.nim`, and one routine shows them, whoever made them.
##       Figures of panel are keyed on their revision, so each other picture or fault drops them.
##     `Fault.Bursting` is exception on purpose: its handler draws at once.
##   Frame that shows nothing new is never asked for: paused page draws once for each act.
##   Faults of `FAULTS_BROWSER` stand in this file, since they are faults of page, not of picture.
##
##   Panel shows what frame costs (`panel.nim`), from figures that tallier takes (`costs.nim`).
##     Each stage of frame runs under clock of tally, fault of page among them.
##     Panel draws `MS_SHOWN` apart, after work of its frame, and its own time is stage too.
##     Cost: about two reads of clock for each stage of each frame.
##   State of page stands in globals, since browser calls each handler with event alone.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, math, options]

import pkg/tallier

import ../src/works
import ../src/works/posters
import ./[
  browser,
  costs,
  languages,
  lines_page,
  panel,
  picks,
  poster_page,
  settings,
  settings_page,
  shown,
  undo,
  views_page,
  wording,
]


const  #  Fix budget of frame, and size of chart.
  BUDGET = 1000 / 120  ## Give time that frame may take, in milliseconds, at 120 in each second.
  MS_SHOWN = 500.0  ## Give time from one drawing of panel to next, so that person can read it.
  HEIGHT_CHART = 64
    ## Count rows of chart of census.
    ##   Page draws them over 96 pixels, so step of one row stays under 2 pixels.
  LUT_NOTATION_BY_WORK: array[WorkDrawn, string] = [
    "𝑥′ = sin(𝑎𝑦) + 𝑐 cos(𝑎𝑥)\n𝑦′ = sin(𝑏𝑥) + 𝑑 cos(𝑏𝑦)",
    "𝑧′ = 𝑧² + 𝑐",
    "𝑐′ = 𝑐 ⊕ 𝑛 ⊕ 𝑒 ⊕ 𝑠 ⊕ 𝑤",
  ]
    ## Hold notation of each picture, which is no word of table (Article XIII).
    ##   Lace adds on ring of `teacher.nim`: cell, then its north, east, south and west.

type View = object  ## Define what page knows of its frames, beside what person picked.
  revision_measured: int  ## Hold revision of picks that figures of panel belong to.
  turns: seq[float]  ## Hold turn of colours that no frame has answered yet, one at most.
  is_turn_counted: bool  ## Tell whether tally counted frames in which colours turned, since pick.
  is_paused: bool
  is_census_open: bool
  is_census_measured: bool  ## Tell whether figures that panel shows are those of open census.
  is_asked: bool  ## Tell whether page asked browser for frame that has not come.
  time_last: float  ## Hold time of last frame, in milliseconds.
  time_shown: Option[float]  ## Hold time when panel drew last, none since pick.
  is_even: bool  ## Tell every other frame, whose margins `Fault.LaidOut` writes.

var  #  Hold state of page; browser calls each handler with event alone, so it is global.
  STUDIO_PAGE: Studio
  PAGE = View(revision_measured: -1)  ## Hold state of frames; no picks have figures yet.
  PICKED: Picked  ## Hold what person picked.
  ROWS: array[Fault, JsObject]  ## Hold row of each fault on page.
  CHART: array[LEVELS_MAX*HEIGHT_CHART, uint32]  ## Hold pixels of chart of census.
  PICTURE: JsObject  ## Hold context of canvas of picture.
  FIRST_READ: int  ## Keep byte that `Fault.ReadBack` reads, so browser cannot skip read.



#[ Showing ]#

template sheet: untyped = STUDIO_PAGE.sheet(PICKED.work)
  ## Alias sheet of picked work, never as copy.

proc drawChart() =
  ## Draw census as one bar for each level, in its own colour and on scale of logarithms.
  for level in 0..<LEVELS_MAX:
    let height = int(HEIGHT_CHART * ln(1 + float(sheet.census[level])) / ln(1 + float(CELLS)))
    for row in 0..<HEIGHT_CHART:
      let is_bar = row >= HEIGHT_CHART - height
      CHART[row*LEVELS_MAX+level] = sheet.palette[if is_bar: max(level, 1) else: 0]
  byId("chart").context2d.putPixels(CHART, LEVELS_MAX, HEIGHT_CHART)


proc showWaits() =
  ## Say when cost comes, where page is paused and has no figure of what person picked.
  byId("waits").hidden = not PAGE.is_paused or byId("script").textContent.to(cstring).len > 0


proc ask()


proc measureFrames() =
  ## Measure frames from now on, where page plays, and count first turn of colours again.
  ##   Page asks for its frame before tally follows frames, since browser runs both in that order.
  ##     Else first frame ends before page draws in it, and each stage then shows no steps.
  PAGE.is_turn_counted = false
  if PAGE.is_paused: return
  ask()
  measureAgain()


proc dropFigures() =
  ## Drop figures of frame before, and measure what page draws now from next frame.
  PAGE.revision_measured = PICKED.revision
  PAGE.is_census_measured = PAGE.is_census_open
  PAGE.time_shown = none(float)
  dropCosts(Drawn(
    work: PICKED.work, faults: PICKED.faults, is_census_open: PAGE.is_census_open
  ))
  showWaits()
  measureFrames()


proc showPicks() =
  ## Show picks: colours of page, words under picture, radio, check boxes, and place of slider.
  ##   Figures of picks before go, where these ones have another revision.
  DOCUMENT.documentElement.setAttribute("data-work", cstring($PICKED.work))
  byId("picture").label(LUT_NAME_BY_WORK[PICKED.work])
  byId("about").say(LUT_LINE_BY_WORK[PICKED.work])
  byId("notation").textContent = cstring(LUT_NOTATION_BY_WORK[PICKED.work])
  byId("veil").className = cstring(if Fault.Blurred in PICKED.faults: "veil on" else: "veil")
  byId(idChoice("work", $PICKED.work)).checked = true
  for fault in Fault: byId(idChoice("fault", $fault)).checked = fault in PICKED.faults
  let planted = cstring(language().plantedShown(PICKED.faults.len))
  if byId("planted").textContent.to(cstring) != planted:  # Person who hears page hears each write.
    byId("planted").textContent = planted
  byId("clear").setAttribute("aria-disabled", cstring($(PICKED.faults == {})))
  byId("turn").value = PICKED.turn
  if PAGE.revision_measured != PICKED.revision: dropFigures()  # Turn of colours keeps them.


proc sayValues() =
  ## Say each sentence that holds value, in language that page shows now.
  byId("budget").textContent = cstring(language().budgetShown(BUDGET))
  sayPanel()
  showPicks()
  sayPoster()
  saySettings()
  sayLine()
  sayViews()



#[ Frame ]#

proc walkRows(faults: Faults) =
  ## Build line of each row again, with same words (`Fault.Rebuilt`), and write margin of each row
  ##     and read its width at once (`Fault.LaidOut`).
  ##   One walk holds both, so each new line is laid out by itself.
  ##   Two margins differ by hundredth of pixel, so nobody sees them move.
  let (is_rebuilt, is_laid_out) = (Fault.Rebuilt in faults, Fault.LaidOut in faults)
  var width = 0
  if is_laid_out: PAGE.is_even = not PAGE.is_even
  for fault in Fault:
    if is_rebuilt:
      let (line, line_old) = (make("small"), ROWS[fault].lastElementChild)
      line.textContent = line_old.textContent  # Words of table would be copies.
      line.dataset.word = line_old.dataset.word  # Else change of language misses new line.
      line_old.replaceWith(line)
    if is_laid_out:
      ROWS[fault].style.marginRight = cstring(if PAGE.is_even: "0.01px" else: "0")
      width += ROWS[fault].offsetWidth.to(int)


proc drawFrame(time: float)


proc ask() =
  ## Ask browser for one frame, where none is asked for.
  if PAGE.is_asked: return
  PAGE.is_asked = true
  onFrame(drawFrame)


proc drawStages(seconds: float, faults: Faults) =
  ## Draw picked work, put it on canvas, and plant faults of page itself; each stage timed.
  ##   Hot path: one frame of work, then one put of its pixels; nothing here copies them.
  STUDIO_PAGE.drawStaged(PICKED.work, seconds, PAGE.turns, faults, PAGE.is_census_open, timed)
  PAGE.turns.setLen(0)
  TALLY_PAGE.stage(Stage.Canvas):
    PICTURE.putPixels(sheet.pixels, SIDE, SIDE)
  if PAGE.is_census_open: TALLY_PAGE.stage(Stage.Elements): drawChart()
  if faults * {Fault.LaidOut, Fault.Rebuilt} != {}:
    TALLY_PAGE.stage(Stage.Elements): walkRows(faults)
  if Fault.ReadBack in faults:
    TALLY_PAGE.stage(Stage.Canvas): FIRST_READ = PICTURE.readFirst(SIDE, SIDE)


proc showPanel(time: float) =
  ## Show counts once they are taken, and figures of times `MS_SHOWN` apart.
  if isCounted(): showCounts(endCounting())
  if not isTimed() or time - PAGE.time_shown.get(NegInf) < MS_SHOWN: return
  PAGE.time_shown = some(time)
  TALLY_PAGE.stage(Stage.Report): showCosts(takeCosts())


proc drawFrame(time: float) =
  ## Draw one frame, and ask for next one where picture plays.
  PAGE.is_asked = false
  let interval = time - PAGE.time_last
  PAGE.time_last = time
  let seconds = (if PAGE.is_paused: 0.0 else: clamp(interval / 1000, 0, SECONDS_FRAME_MOST))
  keepFrame()
  TALLY_PAGE.stage(Stage.Frame): drawStages(seconds, PICKED.faults)
  if PAGE.is_paused: return
  showPanel(time)
  ask()



#[ Acts ]#

proc turnColours(place: float) =
  ## Turn colours to place of slider: in next frame, or at once under `Fault.Bursting`.
  ##   First turn since pick has tally count again, since no frame before it answered any turn.
  if PAGE.turns.len == 0: PAGE.turns.add 0
  let by = place - sheet.turn - PAGE.turns[0]
  if not (PAGE.is_turn_counted or PAGE.is_paused):
    PAGE.is_turn_counted = true
    measureAgain()
  if Fault.Bursting in PICKED.faults:
    PAGE.turns.setLen(0)
    TALLY_PAGE.stage(Stage.Frame): STUDIO_PAGE.answerStaged(PICKED.work, by, PICKED.faults, timed)
  else: PAGE.turns[0] += by
  ask()


proc restore(chosen: Picks) =
  ## Show picks in place of those before, as act of person, undo and redo all do.
  ##   Turn that no frame answered goes, since picks hold place of slider and not its way there.
  PAGE.turns.setLen(0)
  PICKED.put(chosen)
  showPicks()
  if abs(PICKED.turn - sheet.turn) > TURN_LEAST: turnColours(PICKED.turn)
  keepSettings()
  ask()


proc pick(chosen: Picks) =
  ## Take picks that person made.
  ##   Step is kept first, so its copy stands before frames that panel counts.
  recordUndo(chosen)
  restore(chosen)


proc moveSlider(place: float) =
  ## Turn colours while person moves slider.
  PICKED.turnTo(place)
  turnColours(place)


proc switchMotion(is_paused: bool) =
  ## Stop or start motion, measure from its start, and name act that button does next.
  ##   Button changes its words, as button of player does, and so takes no `aria-pressed`.
  ##     Button of scale keeps its words, so it takes one; both at once would say change twice.
  PAGE.is_paused = is_paused
  if is_paused: stopMeasuring()
  if not is_paused and PAGE.is_census_measured != PAGE.is_census_open: dropFigures()
  else: measureFrames()
  byId("pause").say(if is_paused: Message.NamePlay else: Message.NamePause)
  showWaits()
  keepSettings()
  ask()


proc settingsNow(): Kept =
  ## Read each setting as page shows it.
  result.put(PICKED.now)
  result.values[Setting.Motion] = toSwitch(not PAGE.is_paused)
  result.values[Setting.Scale] = toSwitch(isLogarithmic())
  result.values[Setting.Census] = toSwitch(byId("census").open.to(bool))
  result.values[Setting.Speech] = $language()  # Choice among languages.


proc showSettings(kept: Kept, is_act: bool, extent: Extent) =
  ## Show each setting that key, line or text gave, and change nothing that stands so already.
  ##   Picks of whole act are step of undo; those of act that goes on are none yet.
  let picks = kept.toPicks(PICKED.now, extent)
  if is_act: pick(picks)
  elif picks != PICKED.now: restore(picks)
  if kept.isOn(Setting.Motion) == PAGE.is_paused: switchMotion(not PAGE.is_paused)
  if kept.isOn(Setting.Scale) != isLogarithmic(): turnScale()
  byId("census").open = kept.isOn(Setting.Census)
  for language in Language:  # Choice among languages.
    if $language == kept.values[Setting.Speech] and language != language():
      showLanguage(language)
      sayValues()



#[ Entry ]#

proc addRows() =
  ## Add one row for each work and for each fault, faults of browser under heading of their own.
  for work in WorkDrawn.low..WorkDrawn.high:
    closureScope:
      let work_row = work
      byId("works").append makeChoice(
        "radio", "work", $work_row, make("span", LUT_NAME_BY_WORK[work_row]),
        proc () =
          var chosen = PICKED.now
          chosen.work = work_row
          pick(chosen)
      )
  for fault in Fault:
    closureScope:
      let fault_row = fault
      if fault_row == Fault.low:
        byId("faults").append make("p", Message.HeadFaultsWork, "group")
      if fault_row == Fault.LaidOut:
        byId("faults").append make("p", Message.HeadFaultsBrowser, "group")
      ROWS[fault_row] = makeChoice(
        "checkbox", "fault", $fault_row, make("span", LUT_NAME_BY_FAULT[fault_row]),
        proc () =
          var chosen = PICKED.now
          if fault_row in chosen.faults: chosen.faults.excl fault_row
          else: chosen.faults.incl fault_row
          pick(chosen)
      )
      ROWS[fault_row].append make("small", LUT_LINE_BY_FAULT[fault_row])
      byId("faults").append(ROWS[fault_row])


proc clear() =
  ## Take every fault out of frame, where person planted one.
  if PICKED.faults == {}: return
  var chosen = PICKED.now
  chosen.faults = {}
  pick(chosen)


proc main() =
  ## Open page on its first picture, and draw until person pauses it.
  if servedPoster(): return  # Worker runs this script too, and has no page.
  STUDIO_PAGE.prepare
  speak(language())
  prepareLanguages(proc () =
    keepSettings()
    sayValues())
  for (id, width, height) in [("picture", SIDE, SIDE), ("chart", LEVELS_MAX, HEIGHT_CHART)]:
    byId(id).width = width
    byId(id).height = height
  PICTURE = byId("picture").context2d
  addRows()
  preparePanel()
  byId("log").listen("click", proc (event: JsObject) = turnScale())
  byId("log").listen("click", proc (event: JsObject) = keepSettings())
  byId("turn").listen("input", proc (event: JsObject) =
    moveSlider(event.target.valueAsNumber.to(float)))
  byId("clear").listen("click", proc (event: JsObject) = clear())
  byId("pause").listen("click", proc (event: JsObject) = switchMotion(not PAGE.is_paused))
  byId("census").listen("toggle", proc (event: JsObject) =
    PAGE.is_census_open = event.target.open.to(bool)
    keepSettings()
    # Frame has stage more, or less, from now on; page that is paused keeps figures it has.
    if not PAGE.is_paused: dropFigures()
    ask())
  byId("turn").listen("change", proc (event: JsObject) = keepSettings())
  sayValues()
  if isMotionReduced(): switchMotion(true)
  else: ask()
  prepareViews(proc (): Picks = PICKED.now, pick)
  prepareSettings(settingsNow, showSettings)
  prepareLine(settingsNow)
  prepareUndo(proc (): Picks = PICKED.now, restore)
  preparePoster(proc (): Scene = STUDIO_PAGE.toScene(PICKED.work))


when isMainModule:
  main()
