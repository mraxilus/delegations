## Reach elements, events and storage of browser for scripts of tag page.
##   Machinery of page, of no concept of lojban, so it holds no word of tag (I.2).
##   Each promise of browser settles into object `{ok, value, error}`.
##     So no exception of browser crosses into Nim.
##   Storage is convenience of one viewer: read that browser refuses gives nothing.
##     Write that it refuses gives false, so page can say so.
##     It refuses them where site data is blocked, or storage is full.
##     Cost: index of such viewer lasts one visit.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi]


type Storage* {.pure.} = enum  ## Define storage of browser, by name `window` gives it.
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

proc stored*(key: string, storage = Storage.Browser): string =
  ## Read text storage keeps under key; empty where none or refused.
  readStored(cstring($storage), cstring(key)).toText

proc store*(key, value: string, storage = Storage.Browser): bool =
  ## Keep text under key; false where browser refuses write, so caller says so.
  writeStored(cstring($storage), cstring(key), cstring(value))


proc make*(tag: string, class_name = "", text = ""): JsObject =
  ## Make element of tag, with class and text where given.
  result = DOCUMENT.createElement(cstring(tag))
  if class_name.len > 0: result.className = cstring(class_name)
  if text.len > 0: result.textContent = cstring(text)


proc listen*(element: JsObject, kind: string, handler: proc(event: JsObject)) =
  ## Wire handler to each event of kind at element.
  discard element.addEventListener(cstring(kind), handler)
