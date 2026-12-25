## Give browser page whose frames, elements and scripts are known, for `tools/drive/main.ts`.
##   Page is no page that project shows: it draws nothing for reader, and holds no words.
##   Drive reads readings as plain objects, as TypeScript panel of importer does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options]

import ../../src/tallier


type Stage {.pure.} = enum Building, Measuring, Opening, Pressing, Drawing
  ## Define stages of page.


var
  TALLY_PAGE: Tally[Stage]  ## Hold tally of page; global, since each handler reaches it.
  NAMES_ASKED = 0  ## Count names of act worked out, global since handler of key adds to it.
  IS_LOOPING = false  ## Tell whether loop of page runs; global, since loop outlives its start.
  IS_CLOSING = false  ## Tell whether loop of page closes frames itself.
  HOLDS_LEFT = 0  ## Count frames that loop of page still holds; global, since drive sets it.


proc now(): float {.importjs: "performance.now()".}
  ## Read clock of page.
proc document(): JsObject {.importjs: "document@".}
  ## Reach document of page.
proc requestFrame(handler: proc(ms: float)) {.importjs: "requestAnimationFrame(#)".}
  ## Run handler at next animation frame.
proc afterTimer(handler: proc()) {.importjs: "setTimeout(#, 0)".}
  ## Run handler from timer.


proc styled(node: JsObject): JsObject {.importjs: "getComputedStyle(#)".}
  ## Read style that page computed for node.


proc hold(ms: float) =
  ## Keep thread busy so long.
  let ms_start = now()
  while now() - ms_start < ms: discard


proc startTally() {.exportc.} =
  ## Start tally, and follow frames of page.
  TALLY_PAGE.start()
  TALLY_PAGE.follow()


proc drawFrame(ms: float) =
  ## Draw as page with loop of its own does, and hold thread in every other frame while asked to.
  if not IS_LOOPING: return
  if IS_CLOSING: TALLY_PAGE.frame()
  TALLY_PAGE.stage(Stage.Drawing):
    if HOLDS_LEFT mod 2 == 1: hold(60.0)
    if HOLDS_LEFT > 0: dec HOLDS_LEFT
  requestFrame(drawFrame)


proc startLoop(is_closing: bool) {.exportc.} =
  ## Start tally of page with loop of its own, which closes frames itself or leaves it to `follow`.
  TALLY_PAGE.start()
  if is_closing: TALLY_PAGE.follow(is_closed_by_page = true)
  else: TALLY_PAGE.follow()
  (IS_LOOPING, IS_CLOSING) = (true, is_closing)
  requestFrame(drawFrame)


proc stopLoop() {.exportc.} =
  ## Stop loop of page and its tally.
  IS_LOOPING = false
  TALLY_PAGE.stop()


proc holdFrames(count: int) {.exportc.} = HOLDS_LEFT = 2 * count
  ## Ask loop of page to hold thread in so many frames.


proc startTraced() {.exportc.} = TALLY_PAGE.start(should_trace = true)
  ## Start tally that keeps routine behind each count.


proc callersOf(measure: cstring): JsObject {.exportc.} =
  ## List callers of measure as plain objects, null where nobody can tell.
  for candidate in Measure:
    if cstring($candidate) != measure: continue
    let found = TALLY_PAGE.callers(candidate)
    if found.isNone: return nil
    var callers: seq[JsObject]
    for caller in found.get: callers.add caller.toObject
    return callers.toJs


proc buildInner() =
  ## Make two elements, and read one size.
  let made = document().createElement(cstring"p")
  made.innerHTML = cstring"<b></b>"
  discard made.offsetWidth.to(float)


proc buildNamed() {.exportc.} = buildInner()
  ## Do so for drive, under name that script gives, which holds no module.


proc stopTally() {.exportc.} = TALLY_PAGE.stop()
  ## Stop tally.


proc countFrames(): int {.exportc.} = TALLY_PAGE.numberFrame
  ## Count frames that tally closed since it started.


proc readingAt(unit: cstring, age: int): JsObject {.exportc.} =
  ## Get reading of frame or act as plain object, null where there is none.
  let found =
    if unit == "Act": TALLY_PAGE.reading(Unit.Act, age)
    else: TALLY_PAGE.reading(Unit.Frame, age)
  if found.isSome: found.get.toObject else: nil


proc instrumentRead(): JsObject {.exportc.} = TALLY_PAGE.instrument.toObject
  ## Get what tally can take as plain object.


proc buildOnce() {.exportc.} =
  ## Make 13 elements in next frame, by each way that tallier counts.
  requestFrame(proc(ms: float) =
    TALLY_PAGE.stage(Stage.Building):
      let
        document = document()
        list = document.createElement(cstring"ul")  # 1
        shape = document.createElementNS(  # 2
          cstring"http://www.w3.org/2000/svg", cstring"svg")
      list.innerHTML = cstring"<li><b>a</b></li><li>b</li>"  # 5
      discard list.insertAdjacentHTML(cstring"beforeend", cstring"<li><i>c</i></li>")  # 7
      let clone = list.cloneNode(true)  # 13
      discard document.body.append(list, shape, clone))


proc actWith(work: proc()): JsObject {.exportc.} =
  ## Run work of drive as act, and give its reading as plain object.
  TALLY_PAGE.act(Stage.Building): work()
  TALLY_PAGE.reading(Unit.Act).get.toObject


proc measureOnce() {.exportc.} =
  ## Read six sizes in next frame, each by other routine, and write place without any read.
  requestFrame(proc(ms: float) =
    TALLY_PAGE.stage(Stage.Measuring):
      let body = document().body
      discard body.offsetWidth.to(float)  # 1
      discard body.clientHeight.to(float)  # 2
      discard body.scrollTop.to(float)  # 3
      discard body.getBoundingClientRect()  # 4
      discard document().createRange().getClientRects()  # 5
      discard styled(body)  # 6
      body.scrollTop = 5.0)


proc holdTimer() {.exportc.} = afterTimer(proc() = hold(70.0))
  ## Hold thread in timer that no stage names, longer than frame may take.


proc openLater() {.exportc.} =
  ## Begin act whose result stands three frames later.
  var frames = 0

  proc step(ms: float) =
    ## Wait for third frame, then close act.
    inc frames
    if frames < 3: requestFrame(step)
    else: TALLY_PAGE.finish(Stage.Opening)

  TALLY_PAGE.begin(Stage.Opening)
  requestFrame(step)


proc workAside(): JsObject {.exportc.} =
  ## Make one run in worker, and give its reading as object that message carries.
  TALLY_PAGE.start()
  TALLY_PAGE.run: TALLY_PAGE.stage(Stage.Building): hold(5.0)
  let reading = TALLY_PAGE.reading(Unit.Run).get
  TALLY_PAGE.stop()
  reading.toObject


proc countAside(message: JsObject): int {.exportc.} =
  ## Count calls that reading from worker holds, once it is reading again; -1 where it is none.
  let found = message.toReading(Stage)
  if found.isNone: -1 else: found.get.rows[Stage.Building].calls


proc stagePressed(): Stage =
  ## Name stage of key, and count how often it was asked for.
  inc NAMES_ASKED
  Stage.Pressing


proc countNames(): int {.exportc.} = NAMES_ASKED
  ## Count how often `actPainted` asked for its name.


proc addButton() {.exportc.} =
  ## Add button whose press holds thread, with no stage around it.
  ##   Holds it past 16 ms, below which engine may report no event, and below 50 ms.
  let button = document().createElement(cstring"button")
  button.id = cstring"press"
  button.textContent = cstring"."
  discard button.addEventListener(cstring"click", proc(event: JsObject) = hold(30.0))
  discard button.addEventListener(cstring"keydown", proc(event: JsObject) =
    TALLY_PAGE.actPainted(stagePressed(), event): hold(20.0))
  discard document().body.append(button)
