## Reach elements, events, canvas and clock of browser for script of page.
##   Machinery of page, of no concept of works, so it names none of them (I.2).
##   Sibling: `contributor/bangu/rictadni/app/browser.nim`, whose element routines this file takes.
##     Curator project imports no contributor project, so they stand in both (II.9).
##     Fix to one is finished only when other is checked.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/jsffi


let  #  Name globals of browser page reaches.
  WINDOW* {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT* {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

proc now*(): float {.importjs: "performance.now()".}
  ## Read clock of page, in milliseconds.

proc onFrame*(handler: proc (time: float)) {.importjs: "requestAnimationFrame(#)".}
  ## Run handler before browser paints next frame, with time of that frame in milliseconds.

proc isMotionReduced*(): bool {.importjs: "matchMedia('(prefers-reduced-motion: reduce)').matches".}
  ## Tell whether person asked their system for less motion.

proc context2d*(canvas: JsObject): JsObject {.importjs: "#.getContext('2d', {alpha: false})".}
  ## Open canvas for drawing, with no part of it transparent.

proc putPixels*(context: JsObject; pixels: openArray[uint32]; width, height: int) {.importjs:
    "((c, p, w, h) => c.putImageData(new ImageData(new Uint8ClampedArray(p.buffer, " &
        "p.byteOffset, p.byteLength), w, h), 0, 0))(#, #, #, #)".}
  ## Put pixels on canvas through view of their storage, so that no routine of Nim copies them.

proc readFirst*(context: JsObject; width, height: int): int {.importjs:
    "((c, w, h) => c.getImageData(0, 0, w, h).data[0])(#, #, #)".}
  ## Read whole picture back from browser, and give its first byte.

proc toArray*(elements: JsObject): seq[JsObject] {.importjs: "Array.from(#)".}
  ## Copy list of browser into sequence.

proc byId*(id: string): JsObject = DOCUMENT.getElementById(cstring(id))
  ## Find element of page by id.

proc all*(selector: string): seq[JsObject] = DOCUMENT.querySelectorAll(cstring(selector)).toArray
  ## Find each element that selector names.


proc make*(tag: string, class_name = "", text = ""): JsObject =
  ## Make element of tag, with class and text where given.
  result = DOCUMENT.createElement(cstring(tag))
  if class_name.len > 0: result.className = cstring(class_name)
  if text.len > 0: result.textContent = cstring(text)


proc listen*(element: JsObject, kind: string, handler: proc (event: JsObject)) =
  ## Wire handler to each event of kind at element.
  discard element.addEventListener(cstring(kind), handler)


proc isTyping*(event: JsObject): bool {.importjs:
    "((e) => e.target.matches('textarea, input[type=text]'))(#)".}
  ## Tell whether person types into field, where each key is letter of theirs.


func idChoice*(group, value: string): string = group & "-" & value
  ## Name radio or check box on page, by its group and its value.


proc makeChoice*(kind, group, value: string; words: JsObject; take: proc ()): JsObject =
  ## Make label that holds radio or check box of group and its words, and wire pick of it.
  result = make("label")
  let choice = make("input")
  choice.id = cstring(idChoice(group, value))
  choice["type"] = cstring(kind)
  choice.name = cstring(group)
  choice.value = cstring(value)
  choice.listen("change", proc (event: JsObject) = take())
  result.append(choice, words)
