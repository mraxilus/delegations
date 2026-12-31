## Keep text in browser from one visit to next, where browser allows that.
##   Storage can refuse, as in private window or in frame of host; page then forgets at its end.
##   Each part that keeps text names it by key of its own, since pages of one site share storage.
##   Module shows nothing itself, so each part says what its text holds.

{.experimental: "strictFuncs".}

import std/jsffi

import ./browser


proc readKept*(key: cstring): cstring {.importjs:
    "((key) => { try { return localStorage.getItem(key) || ''; } catch { return ''; } })(#)".}
  ## Read text that browser keeps; empty where it keeps none, or refuses.

proc keep*(key, text: cstring) {.importjs:
    "((key, text) => { try { localStorage.setItem(key, text); } catch {} })(#, #)".}
  ## Keep text in browser, where it allows that.


proc whenOther*(key: cstring, take: proc (text: string)) =
  ## Hand on each text that other tab of same page keeps by that key.
  ##   Browser tells tab that wrote text nothing, so nothing comes back to it.
  WINDOW.listen("storage", proc (event: JsObject) =
    if event.key.to(cstring) != key or event.newValue.isNull: return
    take($event.newValue.to(cstring)))
