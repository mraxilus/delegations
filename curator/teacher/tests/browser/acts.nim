## Act on page as person does, on clock that suite alone moves, and read what page shows.
##   Each act is event that page listens for: click and `input` (IX.5).
##   Clock stands still between steps, so no verdict depends on speed of machine (IX.12).
##   Checks of page stand in modules of their own beside this one, and share these acts.

{.experimental: "strictFuncs".}

import std/jsffi

import ./report


const  #  Fix steps of clock.
  STEP* = 16.0  ## Move clock by this for each frame, in milliseconds.
  FRAMES_COUNTED* = 10
    ## Count steps from pick to frame whose time tally keeps first; first eight are counted.
  FRAMES_PANEL* = FRAMES_COUNTED + 5  ## Count steps from pick to first figures of times.

let  #  Name globals of browser suite reaches.
  WINDOW* {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT* {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

var FAILURES = 0  ## Hold failures of tests reported so far.



#[ Clock ]#

proc holdClock*() {.importjs:
    "(() => { window.HELD = {now: 0, reads: 0, asked: [], messages: [], put: 0, turn: 0}; " &
        "performance.now = () => HELD.now + Math.floor(++HELD.reads / 64) * 2 ** -20; " &
        "window.requestAnimationFrame = (f) => HELD.asked.push(f); " &
        "window.MessageChannel = function () { " &
        "const one = {close() { one.onmessage = null; }}; this.port1 = one; " &
        "this.port2 = {postMessage(data) { " &
        "HELD.messages.push(() => one.onmessage && one.onmessage({data})); }}; }; " &
        "const plain = CanvasRenderingContext2D.prototype; const put = plain.putImageData; " &
        "plain.putImageData = function (...given) { HELD.now += HELD.put; " &
        "return put.apply(this, given); }; " &
        "const cos = Math.cos; Math.cos = (x) => { HELD.now += HELD.turn; return cos(x); }; })()".}
  ## Hold clock, frames and messages of page, so that suite alone moves them.
  ##   Code that reads clock 64 times in row sees it move by hair, as real clock moves by then.
  ##     Tallier reads step of clock so at each pick, and reads stopped one 200,000 times.
  ##     Frame gets time without hair, so each picture still equals its reference.
  ##   Put of pixels and cosine move clock by what suite says, as code that takes time does.

proc stepClock*(milliseconds: float, paint = 0.0) {.importjs:
    "((by, paint) => { HELD.reads = 0; HELD.now += by - paint; " &
        "const asked = HELD.asked; HELD.asked = []; " &
        "for (const f of asked) f(HELD.now); HELD.now += paint; " &
        "const messages = HELD.messages; HELD.messages = []; " &
        "for (const f of messages) f(); })(#, #)".}
  ## Move clock, run each frame that page asked for, then paint for so long and hand messages on.



#[ Reading ]#

proc toArray*(iterable: JsObject): JsObject {.importjs: "Array.from(#)".}
  ## Copy iterable of browser into array.

proc styleOf*(element: JsObject): JsObject {.importjs: "getComputedStyle(#)".}
  ## Read computed style of element.

proc styleBefore*(element: JsObject): JsObject {.importjs: "getComputedStyle(#, '::before')".}
  ## Read computed style of what style sheet puts before element.

proc styleExample*(element: JsObject): JsObject {.importjs:
    "getComputedStyle(#, '::placeholder')".}
  ## Read computed style of example that empty field shows.

proc ownText*(element: JsObject): cstring {.importjs:
    "Array.from(#.childNodes).filter((n) => n.nodeType === 3).map((n) => n.data).join('').trim()".}
  ## Read text that element itself holds, without text of its children.

proc byId*(id: string): JsObject = DOCUMENT.getElementById(cstring(id))
  ## Find element of page by id.


proc all*(selector: string): seq[JsObject] =
  ## Find each element that selector names.
  DOCUMENT.querySelectorAll(cstring(selector)).toArray.to(seq[JsObject])

proc text*(element: JsObject): string = $element.textContent.to(cstring)
  ## Read text of element.

proc isShown*(element: JsObject): bool = element.getClientRects().length.to(int) > 0
  ## Tell whether element takes place on page.


proc standsInWindow*(element: JsObject): bool {.importjs:
    "((r) => r.top >= -1 && r.bottom <= innerHeight + 1)(#.getBoundingClientRect())".}
  ## Tell whether window shows whole height of element, where page stands now.



#[ Acts ]#

proc initEvent*(kind: cstring): JsObject {.importjs: "new Event(#, {bubbles: true})".}
  ## Make event as browser makes it.


proc pick*(group, value: string) =
  ## Click radio of group, as person does.
  discard all("input[name=" & group & "][value=" & value & "]")[0].click()


proc plant*(faults: varargs[string]) =
  ## Click check boxes until these faults stand and no other, as person does.
  for box in all("#faults input"):
    if box.checked.to(bool) != ($box.value.to(cstring) in faults): discard box.click()


proc turnTo*(place: string) =
  ## Move slider of colours to place, as person does.
  byId("turn").value = cstring(place)
  discard byId("turn").dispatchEvent(initEvent("input"))


proc stepPanel*() =
  ## Move page on until its panel shows figures of what person picked.
  for _ in 1..FRAMES_PANEL: stepClock(STEP)


proc ended*(name: string) =
  ## Report test as failed where any check failed since last test.
  report (if countFailures() > FAILURES: "  [FAILED] " else: "  [OK] ") & name
  FAILURES = countFailures()
