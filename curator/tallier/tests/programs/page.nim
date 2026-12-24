## Give browser page whose frames, elements and scripts are known, for `tools/drive/main.ts`.
##   Page is no page that project shows: it draws nothing for reader, and holds no words.
##   Drive reads readings as plain objects, as TypeScript panel of importer does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options]

import ../../src/tallier


type Stage {.pure.} = enum Building, Holding, Opening
  ## Define stages of page.


var TALLY: Tally[Stage]  ## Hold tally of page; global, since each handler reaches it.


proc now(): float {.importjs: "performance.now()".}
  ## Read clock of page.
proc document(): JsObject {.importjs: "document@".}
  ## Reach document of page.
proc requestFrame(handler: proc(ms: float)) {.importjs: "requestAnimationFrame(#)".}
  ## Run handler at next animation frame.
proc afterTimer(handler: proc()) {.importjs: "setTimeout(#, 0)".}
  ## Run handler from timer.


proc hold(ms: float) =
  ## Keep thread busy so long.
  let ms_start = now()
  while now() - ms_start < ms: discard


proc startTally() {.exportc.} =
  ## Start tally, and follow frames of page.
  TALLY.start()
  TALLY.follow()


proc stopTally() {.exportc.} = TALLY.stop()
  ## Stop tally.


proc countFrames(): int {.exportc.} = TALLY.numberFrame
  ## Count frames that tally closed since it started.


proc readingAt(unit: cstring, age: int): JsObject {.exportc.} =
  ## Get reading of frame or act as plain object, null where there is none.
  let found =
    if unit == "Act": TALLY.reading(Unit.Act, age)
    else: TALLY.reading(Unit.Frame, age)
  if found.isSome: found.get.toObject else: nil


proc instrumentRead(): JsObject {.exportc.} = TALLY.instrument.toObject
  ## Get what tally can take as plain object.


proc buildOnce() {.exportc.} =
  ## Make 13 elements in next frame, by each way that tallier counts.
  requestFrame(proc(ms: float) =
    TALLY.stage(Stage.Building):
      let
        document = document()
        list = document.createElement(cstring"ul")  # 1
        shape = document.createElementNS(  # 2
          cstring"http://www.w3.org/2000/svg", cstring"svg")
      list.innerHTML = cstring"<li><b>a</b></li><li>b</li>"  # 5
      discard list.insertAdjacentHTML(cstring"beforeend", cstring"<li><i>c</i></li>")  # 7
      let clone = list.cloneNode(true)  # 13
      discard document.body.append(list, shape, clone))


proc holdTimer() {.exportc.} = afterTimer(proc() = hold(70.0))
  ## Hold thread in timer that no stage names, longer than frame may take.


proc openLater() {.exportc.} =
  ## Begin act whose result stands three frames later.
  var frames = 0

  proc step(ms: float) =
    ## Wait for third frame, then close act.
    inc frames
    if frames < 3: requestFrame(step)
    else: TALLY.finish(Stage.Opening)

  TALLY.begin(Stage.Opening)
  requestFrame(step)


proc addButton() {.exportc.} =
  ## Add button whose press holds thread, with no stage around it.
  ##   Holds it past 16 ms, below which engine may report no event, and below 50 ms.
  let button = document().createElement(cstring"button")
  button.id = cstring"press"
  button.textContent = cstring"."
  discard button.addEventListener(cstring"click", proc(event: JsObject) = hold(30.0))
  discard document().body.append(button)
