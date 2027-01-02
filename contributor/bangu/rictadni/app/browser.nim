## Reach elements, events and storage of browser for scripts of tag page.
##   Machinery of page, of no concept of lojban, so it reads no tag (I.2).
##   Message is written through `write`, which names language of lojban inside it.
##   Each promise of browser settles into object `{ok, value, error}`.
##     So no exception of browser crosses into Nim.
##   Storage is convenience of one viewer: read that browser refuses gives nothing.
##     Write that it refuses gives false, so page can say so.
##     It refuses them where site data is blocked, or storage is full.
##     Cost: index of such viewer lasts one visit.
##   Each field that person types in has line of its own under it (`Field`).
##     Line says what is wrong with what field holds, in one form for each field (II.10).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi, math, strutils]

import ./words


type  #  Define storage of browser, and field with line of what is wrong with it.
  Field* = object  ## Define field that person types in, and line under it that says what is wrong.
    input*: JsObject  ## Hold field itself.
    problem*: JsObject  ## Hold line, hidden while nothing is wrong.

  Storage* {.pure.} = enum  ## Define storage of browser, by name `window` gives it.
    Browser = "localStorage"  ## Mark storage every page of site shares, and browser keeps.
    Visit = "sessionStorage"  ## Mark storage one tab has, which lasts as long as tab does.


let  #  Name globals of browser page reaches.
  WINDOW* {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT* {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

proc settled*(promise: JsObject): Future[JsObject] {.importjs:
    "#.then((v) => ({ok: true, value: v}), (e) => ({ok: false, error: e}))".}
  ## Settle promise into object that never rejects.

proc clipped*(text: cstring): JsObject {.importjs:
    "(navigator.clipboard ? navigator.clipboard.writeText(#) : Promise.reject(null))".}
  ## Write text to clipboard; promise rejected where clipboard is absent.

proc nextFrame*(): Future[void] {.importjs:
    "(new Promise((done) => requestAnimationFrame(() => setTimeout(done, 0))))".}
  ## Wait till browser painted, so page answers person before work that follows.

proc textNode*(text: cstring): JsObject {.importjs: "document.createTextNode(#)".}
  ## Make node of text.

proc toArray*(iterable: JsObject): JsObject {.importjs: "Array.from(#)".}
  ## Copy iterable of browser into array.

proc isTruthy*(value: JsObject): bool {.importjs: "(!!#)".}
  ## Test value is neither absent nor false.

proc readStored(storage, key: cstring): JsObject {.importjs:
    "(() => { try { return window[#].getItem(#); } catch (e) { return null; } })()".}
  ## Read value storage keeps under key; null where none, or where browser refuses read.

proc writeStored(storage, key, value: cstring): bool {.importjs:
    "(() => { try { window[#].setItem(#, #); return true; } " &
        "catch (e) { return false; } })()".}
  ## Keep value under key; false where browser refuses write.


proc toText*(value: JsObject): string = (if value.isTruthy: $value.to(cstring) else: "")
  ## Read string of browser, empty where absent.

proc byId*(id: string): JsObject = DOCUMENT.getElementById(cstring(id))
  ## Find element of page by id.

proc field*(id: string): Field = Field(input: byId(id), problem: byId(id & "-problem"))
  ## Find field of page by id, and its line, whose id closes with `-problem`.

proc storedAsIs*(key: string, storage = Storage.Browser): cstring =
  ## Read text storage keeps under key, as string of browser; empty where none or refused.
  ##   Browser compares two such strings faster than Nim copies one into its own form.
  let value = readStored(cstring($storage), cstring(key))
  if value.isTruthy: value.to(cstring) else: ""

proc stored*(key: string, storage = Storage.Browser): string = $storedAsIs(key, storage)
  ## Read text storage keeps under key; empty where none or refused.

proc store*(key: string; value: cstring; storage = Storage.Browser): bool =
  ## Keep text under key; false where browser refuses write, so caller says so.
  writeStored(cstring($storage), cstring(key), value)


proc make*(tag: string, class_name = "", text = ""): JsObject =
  ## Make element of tag, with class and text where given.
  result = DOCUMENT.createElement(cstring(tag))
  if class_name.len > 0: result.className = cstring(class_name)
  if text.len > 0: result.textContent = cstring(text)


proc asData*(element: JsObject): JsObject =
  ## Say that text of element is data, and no message of page, so nothing translates it.
  discard element.setAttribute(cstring("translate"), cstring("no"))
  element


proc asEnglish*(element: JsObject): JsObject =
  ## Say that text of element is data in English, as gloss of gismu is, whatever language page has.
  discard element.asData.setAttribute(cstring("lang"), cstring("en"))
  element


proc asLojban*(element: JsObject): JsObject =
  ## Say that text of element is lojban, which browser speaks so and translates never.
  discard element.asData.setAttribute(cstring("lang"), cstring("jbo"))
  element


proc asReport*(element: JsObject): JsObject =
  ## Say that text of element is report of command line, which is in English (`words.nim`).
  discard element.setAttribute(cstring("lang"), cstring("en"))
  discard element.setAttribute(cstring("data-report"), cstring(""))
  element


proc write*(element: JsObject, text: string) =
  ## Write words of message into element, in place of what it holds.
  ##   Lojban between its marks goes into element that names its language, and takes no translation.
  discard element.replaceChildren()
  let spans = text.split({MARKS_LOJBAN[0], MARKS_LOJBAN[1]})
  for k in 0..<spans.len:
    if spans[k].len == 0: continue
    discard element.append(
      if k mod 2 == 1: make("span", "", spans[k]).asLojban else: textNode(cstring(spans[k]))
    )


proc refuse*(field: Field, reasons: varargs[JsObject]) =
  ## Mark field as wrong, and say why in line under it, in place of what line says.
  ##   Field names line as its reason, so screen reader gives it to person who comes back.
  ##   Line comes into view, since act that finds field wrong can stand far under it.
  discard field.problem.replaceChildren()
  for reason in reasons: discard field.problem.append(reason)
  field.problem.hidden = false
  discard field.input.setAttribute(cstring("aria-invalid"), cstring("true"))
  discard field.input.setAttribute(cstring("aria-errormessage"), field.problem.id)
  let options = newJsObject()
  options.`block` = cstring("nearest")  # page moves only where line is out of sight
  discard field.problem.scrollIntoView(options)


proc refuse*(field: Field, message: string) =
  ## Mark field as wrong, and say why by words of message.
  let line = make("span")
  line.write(message)
  field.refuse(line)


proc accept*(field: Field) =
  ## Mark field as right again, and hide its line.
  if field.problem.hidden.to(bool): return
  discard field.problem.replaceChildren()
  field.problem.hidden = true
  for name in ["aria-invalid", "aria-errormessage"]:
    discard field.input.removeAttribute(cstring(name))


proc isControlled*(event: JsObject): bool = event.ctrlKey.to(bool) or event.metaKey.to(bool)
  ## Test key was pressed with Control, or with Meta, since keyboard of macOS has it there.


proc topDrawn*(element: JsObject): float = element.getBoundingClientRect().top.to(float)
  ## Read how far element stands under top of window.


proc holdAt*(element: JsObject; top: float; slack = 0.0) =
  ## Scroll page until element stands so far under top of window again, as before act moved it.
  ##   Bar of phone takes second row beside sidebar, so element goes under bar where that reaches.
  ##   Browser scrolls by whole pixels, so part of pixel can stay.
  ##     Sidebar remembers part that it owes, so after it, slack of one pixel counts none twice.
  ##   Element that bar would hide, and that sidebar put lower, stays there (#1920D4).
  ##   Page with no room left to scroll gets what it lacks at its foot, as sidebar gives it for its
  ##       own change, and next change of sidebar takes that back.
  ##   Sibling: `held` and `moved` of `ricysoho/sidebar`, which hold element only while sidebar
  ##       changes, and which other projects cannot reach (II.9).
  let
    (page, root) = (DOCUMENT.querySelector(cstring(".page")), DOCUMENT.documentElement)
    foot = DOCUMENT.querySelector(cstring(".bar")).getBoundingClientRect().bottom.to(float)
    shift = round(element.topDrawn - max(top, foot))
  if abs(shift) <= slack or (top < foot and shift > 0): return
  let
    wanted = WINDOW.scrollY.to(float) + shift
    lacking = wanted + root.clientHeight.to(float) - root.scrollHeight.to(float)
  if lacking > 0:
    page.style.minHeight = cstring("max(100vh, " & $(page.offsetHeight.to(float) + lacking) & "px)")
  let options = newJsObject()
  options.top = wanted
  options.behavior = cstring("instant")
  discard WINDOW.scrollTo(options)


proc listen*(element: JsObject, kind: string, handler: proc(event: JsObject)) =
  ## Wire handler to each event of kind at element.
  discard element.addEventListener(cstring(kind), handler)


proc focusShown*(element: JsObject) {.importjs: "#.focus({focusVisible: true})".}
  ## Give element focus with its ring, which browser leaves out once person used mouse.


proc focusInPlace*(element: JsObject) =
  ## Give element focus, and scroll nothing, so person goes on to read where they are.
  ##   Key Tab goes on from element, and browser then scrolls to next one.
  let options = newJsObject()
  options.preventScroll = true
  discard element.focus(options)


proc focusPressed*() =
  ## Give each button focus as person presses it, before its own handler runs.
  ##   Safari gives it none, so card would not know what opened it, and key Tab would start anew.
  discard DOCUMENT.addEventListener(cstring("click"), (proc(event: JsObject) =
    let button = event.target.closest(cstring("button"))
    if button.isTruthy and button != DOCUMENT.activeElement: button.focusInPlace),
    true)


proc loadFaces*() {.async.} =
  ## Load each font face of page once browser painted page, while nobody waits.
  ##   Browser loads face only once text is drawn with it, so first card would wait for its own.
  ##   Face that fails to load changes nothing: browser then draws with next font of its list.
  ##   Cost: face that no act draws with is read too.
  await nextFrame()
  for face in DOCUMENT.fonts.toArray.to(seq[JsObject]): discard face.load().settled
