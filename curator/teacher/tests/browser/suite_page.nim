## Drive built page of works in Chromium, in each mode that `data-mode` of `body` names.
##   `tools/page.nim drive` runs this script before script of page.
##
##   |-----------|------------------------------------------------------------------------------|
##   | Mode      | What it holds                                                                |
##   |-----------|------------------------------------------------------------------------------|
##   | `laws`    | canvas shows what library draws, for each work, fault and turn of colours,   |
##   |           | on clock that suite moves by hand                                            |
##   | `still`   | page of person who asked for less motion opens paused                        |
##   | `words`   | words of table stay inside their boxes, page never scrolls sideways, and     |
##   |           | cost of frame stays in view beside each fault                                |
##   | `false`   | same, over page in false language: each shown word comes from table          |
##   | `measure` | no law: time of frame for each work and fault, on real clock                 |
##   |-----------|------------------------------------------------------------------------------|
##
##   Suite draws reference with library of its own, so page and suite share no state.
##   Each act of suite is event that page listens for: click and `input` (IX.5).
##   Clock stands still between steps, so no verdict depends on speed of machine (IX.12).

{.experimental: "strictFuncs".}

import std/[algorithm, jsffi, strutils]

import ../../app/shown
import ../../src/works
import ./report


const  #  Fix steps of clock, and acts of suite.
  STEP = 16.0  ## Move clock by this for each frame, in milliseconds.
  FRAMES_PICTURE = 6  ## Count frames that suite compares for each work.
  FRAMES_MEASURED = 30
    ## Count frames that each figure of mode `measure` is median of; page writes one after them.
  FRAMES_FAULT = 3  ## Count frames that suite compares for each fault.
  LANGUAGE = Language.English  ## Hold language of page.
  SELECTOR_WORDS = "body *:not(script):not(style):not([data-notation])"
    ## Select elements whose text comes from table; notation of picture is no word.

let  #  Name globals of browser suite reaches.
  WINDOW {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

proc holdClock() {.importjs:
    "(() => { window.HELD = {now: 0, asked: []}; performance.now = () => HELD.now; " &
        "window.requestAnimationFrame = (f) => HELD.asked.push(f); })()".}
  ## Hold clock and frames of page, so that suite alone moves them.

proc stepClock(milliseconds: float) {.importjs:
    "((by) => { HELD.now += by; const asked = HELD.asked; HELD.asked = []; " &
        "for (const f of asked) f(HELD.now); })(#)".}
  ## Move clock, and run each frame that page asked for.

proc takeTimeToPut(milliseconds: float) {.importjs:
    "((by) => { const plain = CanvasRenderingContext2D.prototype; " &
        "const put = plain.putImageData; " &
        "plain.putImageData = function (...given) { HELD.now += by; " &
        "return put.apply(this, given); }; })(#)".}
  ## Move held clock whenever page puts pixels, as code that takes time does.

proc countReadings() {.importjs:
    "(() => { HELD.sizes = 0; HELD.elements = 0; " &
        "const size = Object.getOwnPropertyDescriptor(HTMLElement.prototype, 'offsetWidth'); " &
        "Object.defineProperty(HTMLElement.prototype, 'offsetWidth', {...size, " &
        "get() { HELD.sizes += 1; return size.get.call(this); }}); " &
        "const make = document.createElement; document.createElement = function (...given) { " &
        "HELD.elements += 1; return make.apply(this, given); }; })()".}
  ## Count each size that page reads from now on, and each element that it makes.

proc sizesRead(): int {.importjs: "(HELD.sizes)".}
  ## Read count of sizes so far.

proc elementsMade(): int {.importjs: "(HELD.elements)".}
  ## Read count of elements so far.

proc framesAsked(): int {.importjs: "(HELD.asked.length)".}
  ## Count frames that page asked for and that have not run.

proc askLessMotion() {.importjs:
    "(window.matchMedia = (query) => ({matches: query.includes('prefers-reduced-motion')}))".}
  ## Answer page as system of person who asked for less motion does.

proc isShowing(canvas: JsObject; pixels: openArray[uint32]; width, height: int): bool {.importjs:
    "((c, p, w, h) => { const shown = new Uint32Array(c.getContext('2d')" &
        ".getImageData(0, 0, w, h).data.buffer); return c.width === w && c.height === h && " &
        "shown.every((pixel, i) => pixel === p[i]); })(#, #, #, #)".}
  ## Tell whether canvas shows pixels, each of them.

proc countColours(canvas: JsObject): int {.importjs:
    "((c) => new Set(new Uint32Array(c.getContext('2d')" &
        ".getImageData(0, 0, c.width, c.height).data.buffer)).size)(#)".}
  ## Count colours that canvas shows.

proc toArray(iterable: JsObject): JsObject {.importjs: "Array.from(#)".}
  ## Copy iterable of browser into array.

proc styleOf(element: JsObject): JsObject {.importjs: "getComputedStyle(#)".}
  ## Read computed style of element.

proc ownText(element: JsObject): cstring {.importjs:
    "Array.from(#.childNodes).filter((n) => n.nodeType === 3).map((n) => n.data).join('').trim()".}
  ## Read text that element itself holds, without text of its children.

proc textLeaves(element: JsObject): bool {.importjs:
    "((e) => { const box = e.getBoundingClientRect(); " &
        "const over = parseFloat(getComputedStyle(e).fontSize) / 4; " &
        "return Array.from(e.childNodes)" &
        ".filter((n) => n.nodeType === 3 && n.data.trim()).some((n) => { " &
        "const r = document.createRange(); r.selectNodeContents(n); " &
        "const t = r.getBoundingClientRect(); return t.width > 0 && (t.left < box.left - 1 || " &
        "t.right > box.right + 1 || t.bottom > box.bottom + over || t.right > innerWidth + 1); " &
        "}); })(#)".}
  ## Tell whether text of element leaves box of element, or window.
  ##   Glyphs of tight line reach past its box by up to quarter of font size, and nothing is cut.

proc scrollToMiddle(element: JsObject) {.importjs: "#.scrollIntoView({block: 'center'})".}
  ## Scroll page until element stands in middle of window.

proc standsInWindow(element: JsObject): bool {.importjs:
    "((r) => r.top >= -1 && r.bottom <= innerHeight + 1)(#.getBoundingClientRect())".}
  ## Tell whether window shows whole height of element, where page stands now.

proc initEvent(kind: cstring): JsObject {.importjs: "new Event(#, {bubbles: true})".}
  ## Make event as browser makes it.

proc onFrameReal(handler: proc ()) {.importjs: "requestAnimationFrame(#)".}
  ## Run handler at next frame of real clock.

proc nowReal(): float {.importjs: "performance.now()".}
  ## Read real clock, in milliseconds.


var  #  Hold reference, and failures of tests reported so far.
  STUDIO_SUITE: Studio
  FAILURES = 0

proc byId(id: string): JsObject = DOCUMENT.getElementById(cstring(id))
  ## Find element of page by id.


proc all(selector: string): seq[JsObject] =
  ## Find each element that selector names.
  DOCUMENT.querySelectorAll(cstring(selector)).toArray.to(seq[JsObject])

proc text(element: JsObject): string = $element.textContent.to(cstring)
  ## Read text of element.

proc isShown(element: JsObject): bool = element.getClientRects().length.to(int) > 0
  ## Tell whether element takes place on page.


proc ended(name: string) =
  ## Report test as failed where any check failed since last test.
  report (if countFailures() > FAILURES: "  [FAILED] " else: "  [OK] ") & name
  FAILURES = countFailures()


proc pick(group, value: string) =
  ## Click radio of group, as person does.
  discard all("input[name=" & group & "][value=" & value & "]")[0].click()


proc turnTo(place: string) =
  ## Move slider of colours to place, as person does.
  byId("turn").value = cstring(place)
  discard byId("turn").dispatchEvent(initEvent("input"))


proc stepBoth(work: WorkDrawn, turns: varargs[float]) =
  ## Move page and reference by one frame.
  stepClock(STEP)
  STUDIO_SUITE.draw(work, STEP / 1000, turns, Form.Lean, false)


proc expectPicture(work: WorkDrawn, claim: string) =
  ## Expect canvas to show what reference drew.
  expectThat byId("picture").isShowing(STUDIO_SUITE.sheet(work).pixels, SIDE, SIDE), claim



#[ Laws ]#

proc checkPictures() =
  ## Hold that page draws what library draws, for each picture that person picks.
  for work in Work.Attractor..Work.Lace:
    pick("work", $work)
    for frame in 1..FRAMES_PICTURE:
      stepBoth(work)
      expectPicture(work, "frame `" & $frame & "` of `" & $work & "` equals its reference")
    expectThat byId("picture").countColours > 4, "`" & $work & "` shows more than its ground"
    expectThat $DOCUMENT.documentElement.dataset.work.to(cstring) == $work, "page wears `" & $work &
        "`"
    let name = $byId("picture").getAttribute("aria-label").to(cstring)
    expectThat name == LUT_NAME_BY_WORK[work].words(LANGUAGE), "picture has name of `" & $work & "`"
    ended "Picture `" & $work & "` equals what library draws"


proc checkFaults() =
  ## Hold that no fault changes picture, on page itself.
  for form in Form:
    pick("fault", $form)
    for work in Work.Attractor..Work.Lace:
      pick("work", $work)
      for _ in 1..FRAMES_FAULT: stepBoth(work)
      expectPicture(work, "`" & $form & "` leaves `" & $work & "` as it is")
    let is_blurred = $byId("veil").styleOf.display.to(cstring) != "none"
    expectThat is_blurred == (form == Form.Blurred), "veil stands under `Blurred` alone"
    ended "Fault `" & $form & "` changes no picture"
  pick("fault", $Form.Lean)


proc checkReadings() =
  ## Hold that page reads sizes under one fault alone, and makes elements under one alone.
  countReadings()
  for form in Form:
    pick("fault", $form)
    let (sizes, elements) = (sizesRead(), elementsMade())
    stepBoth(Work.Lace)
    expectThat (sizesRead() > sizes) == (form == Form.LaidOut), "sizes read under `" & $form & "`"
    expectThat (elementsMade() > elements) == (form == Form.Rebuilt), "elements made under `" &
        $form & "`"
  pick("fault", $Form.Lean)
  ended "Page reads sizes and makes elements under fault of each alone"


proc checkTurns() =
  ## Hold that slider turns colours, in next frame or at once.
  for form in [Form.Lean, Form.Bursting]:
    pick("fault", $form)
    for work in Work.Attractor..Work.Lace:
      pick("work", $work)
      stepBoth(work)
      let before = STUDIO_SUITE.sheet(work).turn
      for place in ["0.25", "0.4", "0.35"]: turnTo(place)
      expectPicture(work, "moves of slider wait for frame of `" & $work & "`")
      stepBoth(work, 0.35 - before)
      expectPicture(work, "colours of `" & $work & "` turn under `" & $form & "`")
      turnTo("0")
      stepBoth(work, 0 - STUDIO_SUITE.sheet(work).turn)
      expectPicture(work, "colours of `" & $work & "` turn back under `" & $form & "`")
  pick("fault", $Form.Lean)
  ended "Slider turns colours, and picture takes many moves of it in one frame"


proc checkPause() =
  ## Hold that paused page asks for no frame, and draws once for each act.
  discard byId("pause").click()
  expectThat byId("pause").text == Message.NamePlay.words(LANGUAGE), "button offers to play"
  stepClock(STEP)
  expectThat framesAsked() == 0, "paused page asks for no frame"
  turnTo("0.1")
  turnTo("0.2")
  expectThat framesAsked() == 1, "two acts of paused page ask for one frame"
  stepClock(STEP)
  expectThat framesAsked() == 0, "paused page rests after its act"

  # Pick each work and fault, and see that no picture moves.
  turnTo($STUDIO_SUITE.sheet(Work.Lace).turn)
  stepClock(STEP)
  for work in Work.Attractor..Work.Lace:
    pick("work", $work)
    for form in Form:
      pick("fault", $form)
      stepClock(STEP)
      expectPicture(work, "`" & $work & "` stands still while paused, under `" & $form & "`")
      expectThat byId("script").text.len == 0, "no figure stays from fault before `" & $form & "`"
      expectThat byId("waits").isShown, "page says when cost comes"
  pick("fault", $Form.Lean)
  stepClock(STEP)
  discard byId("pause").click()
  expectThat byId("pause").text == Message.NamePause.words(LANGUAGE), "button offers to pause"
  stepClock(STEP)
  expectThat framesAsked() == 1, "page moves again"
  ended "Paused page draws once for each act, and rests"


proc checkCensus() =
  ## Hold that chart of census draws only while person has it open.

  proc open(is_open: bool) =
    ## Open census or close it, as person does.
    byId("census").open = is_open
    discard byId("census").dispatchEvent(initEvent("toggle"))
    stepClock(STEP)

  let chart = byId("chart")
  stepClock(STEP)
  expectThat chart.countColours == 1, "closed census draws nothing"
  open(true)
  expectThat chart.countColours > 4, "open census draws its chart"
  open(false)
  ended "Census draws while it is open, and never before"


proc checkFigures() =
  ## Hold that page writes both figures, from clock of page, and drops them at each pick.
  const taken = 2.0  # Time that code takes in each frame, in milliseconds.
  takeTimeToPut(taken)
  for _ in 0..<60: stepClock(STEP)
  expectThat byId("interval").text == LANGUAGE.millisecondsShown(STEP + taken),
    "interval goes from frame to frame"
  expectThat byId("script").text == LANGUAGE.millisecondsShown(taken), "script is time of code"
  expectThat not byId("waits").isShown, "figures stand in place of words that promise them"
  pick("fault", $Form.Copied)
  for id in ["script", "interval"]:
    expectThat byId(id).text.len == 0, "`" & id & "` keeps no figure of fault before"
  ended "Figures come from clock of page, and go with each pick"


proc checkStill() =
  ## Hold that page opens paused where person asked for less motion.
  expectThat byId("pause").text == Message.NamePlay.words(LANGUAGE), "page opens paused"
  stepClock(STEP)
  STUDIO_SUITE.draw(Work.Attractor, 0, [], Form.Lean, false)
  expectPicture(Work.Attractor, "page shows picture that library opens with")
  expectThat byId("waits").isShown, "page says when cost comes"
  expectThat framesAsked() == 0, "page asks for no further frame"
  ended "Page opens paused where person asked for less motion"



#[ Words ]#

proc checkCost() =
  ## Hold that cost of frame stays in view, wherever person picks fault.
  for row in all("#faults label"):
    row.scrollToMiddle
    expectThat row.standsInWindow, "window shows fault that person picks"
    expectThat byId("cost-head").parentElement.standsInWindow, "window shows cost beside `" &
        $row.textContent.to(cstring) & "`"
  ended "Cost of frame stays in view beside each fault"


proc checkBoxes(is_false: bool) =
  ## Hold that words stay in their boxes, over each picture and fault.
  ##   Under false language, hold too that each shown word stands in brackets, as table gives it.
  byId("census").open = true
  var seen: seq[string]  # Words that failed once, so one fault prints one line.
  for work in Work.Attractor..Work.Lace:
    pick("work", $work)
    for form in Form:
      pick("fault", $form)
      for element in all(SELECTOR_WORDS):
        let words = $element.ownText
        if words.len == 0 or words in seen or not element.isShown: continue
        let
          is_inside = not element.textLeaves
          is_held = not is_false or (words.startsWith("[") and words.endsWith("]"))
        if not (is_inside and is_held): seen.add words
        expectThat is_inside, "words stay in box: `" & words & "`"
        expectThat is_held, "table holds words `" & words & "`"
      let root = DOCUMENT.documentElement
      expectThat root.scrollWidth.to(int) <= root.clientWidth.to(int), "page never scrolls sideways"
  ended "Words stay in their boxes, and page never scrolls sideways"

  # Read names that person hears and never sees.
  for element in all("[aria-label], [title], [placeholder], [alt]"):
    for name in ["aria-label", "title", "placeholder", "alt"]:
      let value = element.getAttribute(cstring(name))
      if value.isNull: continue
      let words = $value.to(cstring)
      expectThat not is_false or (words.startsWith("[") and words.endsWith("]")),
        "table holds name `" & words & "`"
  let title = $DOCUMENT.title.to(cstring)
  expectThat title == Message.Title.words(LANGUAGE, is_false), "table holds title `" & title & "`"
  ended "Table holds each name that person hears"


proc checkLanguage() =
  ## Hold that page names its language on its root, and on element that holds its words.
  expectThat $DOCUMENT.documentElement.lang.to(cstring) == $LANGUAGE, "root names language"
  for element in all("main"):
    expectThat $element.lang.to(cstring) == $LANGUAGE, "page names language on `main`"
  ended "Page names its language"



#[ Measurement ]#

proc measure() =
  ## Report figures of page for each work and fault in turn, on real clock, then end run.
  ##   Slider moves in each frame under `Form.Bursting`, and its handler is timed too.
  var
    picks: seq[(WorkDrawn, Form)]
    at = 0
    frames = 0  # Frames since pick.
    answers: seq[float]
  for work in Work.Attractor..Work.Lace:
    for form in Form: picks.add (WorkDrawn(work), form)

  proc next()

  proc watch() =
    ## Wait until page writes its figures over enough frames of this pick, then report them.
    inc frames
    if picks[at][1] == Form.Bursting:
      let start = nowReal()
      turnTo($(float(answers.len mod 90) / 100))
      answers.add nowReal() - start
    if frames <= FRAMES_MEASURED:
      onFrameReal(watch)
      return
    var line = "    " & alignLeft($picks[at][0], 10) & alignLeft($picks[at][1], 10) & "script " &
        alignLeft(byId("script").text, 10) & "interval " & byId("interval").text
    if picks[at][1] == Form.Bursting:
      line.add "  handler " & formatFloat(answers.sorted[answers.len div 2], ffDecimal, 1) & " ms"
      answers.setLen(0)
    report line
    inc at
    next()

  proc next() =
    ## Pick next work and fault, or end run.
    if at == picks.len:
      reportEnd(0)
      return
    pick("work", $picks[at][0])
    pick("fault", $picks[at][1])
    frames = 0
    answers.setLen(0)
    onFrameReal(watch)

  next()



#[ Entry ]#

proc runSuite(mode: string) =
  ## Check page in mode, then post end of run.
  report "[Suite] Page of works, mode " & mode
  case mode
  of "laws":
    checkPictures()
    checkFaults()
    checkReadings()
    checkTurns()
    checkPause()
    checkCensus()
    checkFigures()
    checkLanguage()
  of "still": checkStill()
  of "words":
    checkCost()
    checkBoxes(is_false = false)
  of "false": checkBoxes(is_false = true)
  of "measure":
    measure()
    return  # Run ends once its last figure came.
  else: expectThat false, "mode `" & mode & "` is known"
  reportEnd(if countFailures() > 0: 1 else: 0)


proc main() =
  ## Hold clock before script of page runs, and check page once it loaded.
  let mode = $DOCUMENT.body.dataset.mode.to(cstring)
  STUDIO_SUITE.prepare
  initReporter()
  if mode != "measure": holdClock()
  if mode == "still": askLessMotion()
  WINDOW.addEventListener(cstring("load"), proc (event: JsObject) = runSuite(mode))


main()
