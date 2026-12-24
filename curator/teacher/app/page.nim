## Run page of three works, compiled to JavaScript: draw picked one in each frame, and time it.
##   Person picks picture and fault, turns colours, pauses, and opens census.
##     Each act changes state alone, and next frame shows it, so many acts cost one drawing.
##     Fault `Form.Bursting` is exception on purpose: its handler draws at once.
##   Frame that shows nothing new is never asked for: paused page draws once for each act.
##   Faults of `FORMS_BROWSER` stand in this file, since they are faults of page and not of picture.
##
##   Two figures stand beside picture until `curator/tallier` gives its own (#1701, step 3).
##     Script is time of `drawFrame`, and interval is time from one frame to next.
##     Fault that page plants in its own frame shows in script, as layout and read of canvas.
##     Blur is work of another process, and handler of event runs between frames.
##       So neither figure names them.
##     Cost: two reads of clock in each frame.
##   State of page stands in globals, since browser calls each handler with event alone.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, jsffi, math]

import ../src/works
import ./[browser, shown]


const  #  Fix language, budget of frame, and size of chart.
  LANGUAGE = Language.English  ## Hold language of page; table holds no other.
  BUDGET = 1000 / 120  ## Give time that frame may take, in milliseconds, at 120 in each second.
  FRAMES_FIGURE = 60  ## Count frames that each figure is median of.
  FRAMES_FIRST = 5  ## Count frames before first writing, so slow fault shows its cost soon.
  FRAMES_SHOWN = 30  ## Count frames from one writing of figures to next.
  HEIGHT_CHART = 64  ## Count rows of chart of census.
  LUT_NOTATION_BY_WORK: array[WorkDrawn, string] = [
    "𝑥′ = sin(𝑎𝑦) + 𝑐 cos(𝑎𝑥)\n𝑦′ = sin(𝑏𝑥) + 𝑑 cos(𝑏𝑦)",
    "𝑧′ = 𝑧² + 𝑐",
    "𝑐′ = 𝑐 ⊕ 𝑛 ⊕ 𝑒 ⊕ 𝑠 ⊕ 𝑤",
  ]
    ## Hold notation of each picture, which is no word of table (Article XIII).
    ##   Lace adds on ring of `teacher.nim`: cell, then its north, east, south and west.

type View = object  ## Define what person picked, and what page knows of its frames.
  work: WorkDrawn
  form: Form
  turn_waiting: float  ## Hold turn of colours that no frame has answered yet.
  is_paused: bool
  is_census_open: bool
  is_asked: bool  ## Tell whether page asked browser for frame that has not come.
  time_last: float  ## Hold time of last frame, in milliseconds.
  scripts: array[FRAMES_FIGURE, float]  ## Hold time of script in each of last frames.
  intervals: array[FRAMES_FIGURE, float]  ## Hold time from frame before to each of last frames.
  frames: int  ## Count frames since last pick, so figure never mixes two forms.

var  #  Hold state of page; browser calls each handler with event alone, so it is global.
  STUDIO_PAGE: Studio
  PAGE: View
  ROWS: array[Form, JsObject]  ## Hold row of each fault on page.
  CHART: array[LEVELS_MAX*HEIGHT_CHART, uint32]  ## Hold pixels of chart of census.
  PICTURE: JsObject  ## Hold context of canvas of picture.
  FIRST_READ: int  ## Keep byte that fault `Form.ReadBack` reads, so browser cannot skip read.



#[ Showing ]#

proc drawChart() =
  ## Draw census as one bar for each level, in its own colour and on scale of logarithms.

  template sheet: untyped = STUDIO_PAGE.sheet(PAGE.work)
    ## Alias sheet of picked work, never as copy.

  for level in 0..<LEVELS_MAX:
    let height = int(HEIGHT_CHART * ln(1 + float(sheet.census[level])) / ln(1 + float(CELLS)))
    for row in 0..<HEIGHT_CHART:
      let is_bar = row >= HEIGHT_CHART - height
      CHART[row*LEVELS_MAX+level] = sheet.palette[if is_bar: max(level, 1) else: 0]
  byId("chart").context2d.putPixels(CHART, LEVELS_MAX, HEIGHT_CHART)


proc showFigures() =
  ## Write median of both figures, over frames since last pick.
  let count = min(PAGE.frames, FRAMES_FIGURE)
  if count == 0: return

  func median(times: array[FRAMES_FIGURE, float]): float =
    ## Give median of times that count holds.
    var sorted = times
    for i in count..<FRAMES_FIGURE: sorted[i] = Inf
    sorted.sort
    sorted[count div 2]

  let (script, interval) = (PAGE.scripts.median, PAGE.intervals.median)
  byId("script").textContent = cstring(LANGUAGE.millisecondsShown(script))
  byId("interval").textContent = cstring(LANGUAGE.millisecondsShown(interval))
  byId("bar").className = cstring(if script > BUDGET: "bar over" else: "bar")
  byId("bar").firstElementChild.style.width = cstring($min(100 * script / BUDGET, 100) & "%")


proc showWaits() =
  ## Say when cost comes, where page is paused and has no figure of what person picked.
  byId("waits").hidden = not PAGE.is_paused or byId("script").textContent.to(cstring).len > 0


proc dropFigures() =
  ## Drop both figures and their frames, so that none stays beside another fault.
  PAGE.frames = 0
  for id in ["script", "interval"]: byId(id).textContent = ""
  byId("bar").firstElementChild.style.width = "0"
  showWaits()


proc showPick() =
  ## Show picked work and fault: colours of page, words under picture, and place of slider.
  let name = LUT_NAME_BY_WORK[PAGE.work].words(LANGUAGE)
  DOCUMENT.documentElement.setAttribute("data-work", cstring($PAGE.work))
  byId("picture").setAttribute("aria-label", cstring(name))
  byId("about").textContent = cstring(LUT_LINE_BY_WORK[PAGE.work].words(LANGUAGE))
  byId("notation").textContent = cstring(LUT_NOTATION_BY_WORK[PAGE.work])
  byId("turn").value = STUDIO_PAGE.sheet(PAGE.work).turn
  byId("veil").className = cstring(if PAGE.form == Form.Blurred: "veil on" else: "veil")
  dropFigures()



#[ Frame ]#

proc layOutRows(is_even: bool) =
  ## Write margin of each row and read its width at once (`Form.LaidOut`).
  ##   Two margins differ by hundredth of pixel, so nobody sees them move.
  var width = 0
  for form in Form:
    ROWS[form].style.marginRight = cstring(if is_even: "0.01px" else: "0")
    width += ROWS[form].offsetWidth.to(int)


proc rebuildLines() =
  ## Build line under each fault again, with same words (`Form.Rebuilt`).
  for form in Form:
    ROWS[form].lastElementChild.replaceWith(
      make("small", text = LUT_LINE_BY_FORM[form].words(LANGUAGE)))


proc drawFrame(time: float)


proc ask() =
  ## Ask browser for one frame, where none is asked for.
  if PAGE.is_asked: return
  PAGE.is_asked = true
  onFrame(drawFrame)


proc drawFrame(time: float) =
  ## Draw picked work, put it on canvas, and time both.
  ##   Hot path: one frame of work, then one put of its pixels; nothing here copies them.
  let start = now()
  PAGE.is_asked = false
  let interval = time - PAGE.time_last
  PAGE.time_last = time

  # Draw work, with turns of colours that waited.
  let seconds = (if PAGE.is_paused: 0.0 else: clamp(interval / 1000, 0, 0.1))
  if PAGE.turn_waiting == 0:
    STUDIO_PAGE.draw(PAGE.work, seconds, [], PAGE.form, PAGE.is_census_open)
  else: STUDIO_PAGE.draw(PAGE.work, seconds, [PAGE.turn_waiting], PAGE.form, PAGE.is_census_open)
  PAGE.turn_waiting = 0
  PICTURE.putPixels(STUDIO_PAGE.sheet(PAGE.work).pixels, SIDE, SIDE)
  if PAGE.is_census_open: drawChart()

  # Plant faults of page itself.
  if PAGE.form == Form.LaidOut: layOutRows(PAGE.frames mod 2 == 0)
  if PAGE.form == Form.Rebuilt: rebuildLines()
  if PAGE.form == Form.ReadBack: FIRST_READ = PICTURE.readFirst(SIDE, SIDE)

  # Keep both times, and write figures seldom, so that reader can read them.
  if PAGE.is_paused: return
  PAGE.scripts[PAGE.frames mod FRAMES_FIGURE] = now() - start
  PAGE.intervals[PAGE.frames mod FRAMES_FIGURE] = interval
  inc PAGE.frames
  if PAGE.frames == FRAMES_FIRST or PAGE.frames mod FRAMES_SHOWN == 0: showFigures()
  ask()



#[ Acts ]#

proc pickWork(work: WorkDrawn) =
  ## Take work that person picked.
  PAGE.work = work
  PAGE.turn_waiting = 0
  showPick()
  ask()


proc pickForm(form: Form) =
  ## Take fault that person picked.
  PAGE.form = form
  showPick()
  ask()


proc turnColours(place: float) =
  ## Turn colours to place of slider: in next frame, or at once under `Form.Bursting`.
  let by = place - STUDIO_PAGE.sheet(PAGE.work).turn - PAGE.turn_waiting
  if PAGE.form == Form.Bursting: STUDIO_PAGE.answer(PAGE.work, by)
  else: PAGE.turn_waiting += by
  ask()


proc pause(is_paused: bool) =
  ## Stop or start motion, and name act that button does next.
  PAGE.is_paused = is_paused
  PAGE.frames = 0
  byId("pause").textContent = cstring(
    (if is_paused: Message.NamePlay else: Message.NamePause).words(LANGUAGE)
  )
  showWaits()
  ask()



#[ Entry ]#

proc makeRadio(group, value, words: string; is_picked: bool; take: proc ()): JsObject =
  ## Make label that holds radio of group and its words, and wire pick of it.
  result = make("label")
  let radio = make("input")
  radio["type"] = cstring("radio")
  radio.name = cstring(group)
  radio.value = cstring(value)
  radio.checked = is_picked
  radio.listen("change", proc (event: JsObject) = take())
  result.append(radio, make("span", text = words))


proc addRows() =
  ## Add one row for each work and for each fault, faults of browser under heading of their own.
  for work in WorkDrawn.low..WorkDrawn.high:
    closureScope:
      let picked = work
      byId("works").append makeRadio("work", $picked, LUT_NAME_BY_WORK[picked].words(LANGUAGE),
          picked == PAGE.work, proc () = pickWork(picked))
  for form in Form:
    closureScope:
      let picked = form
      if picked == Form.Copied:
        byId("faults").append make("p", "group", Message.HeadFaultsWork.words(LANGUAGE))
      if picked == Form.LaidOut:
        byId("faults").append make("p", "group", Message.HeadFaultsBrowser.words(LANGUAGE))
      ROWS[picked] = makeRadio("fault", $picked, LUT_NAME_BY_FORM[picked].words(LANGUAGE),
          picked == PAGE.form, proc () = pickForm(picked))
      ROWS[picked].append make("small", text = LUT_LINE_BY_FORM[picked].words(LANGUAGE))
      byId("faults").append(ROWS[picked])


proc main() =
  ## Open page on its first picture, and draw until person pauses it.
  STUDIO_PAGE.prepare
  DOCUMENT.documentElement.lang = cstring($LANGUAGE)
  for (id, width, height) in [("picture", SIDE, SIDE), ("chart", LEVELS_MAX, HEIGHT_CHART)]:
    byId(id).width = width
    byId(id).height = height
  PICTURE = byId("picture").context2d
  byId("budget").textContent = cstring(LANGUAGE.budgetShown(BUDGET))
  addRows()
  byId("turn").listen("input", proc (event: JsObject) =
    turnColours(event.target.valueAsNumber.to(float)))
  byId("pause").listen("click", proc (event: JsObject) = pause(not PAGE.is_paused))
  byId("census").listen("toggle", proc (event: JsObject) =
    PAGE.is_census_open = event.target.open.to(bool)
    ask())
  showPick()
  if isMotionReduced(): pause(true)
  else: ask()


when isMainModule:
  main()
