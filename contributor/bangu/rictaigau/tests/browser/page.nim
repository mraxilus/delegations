## sabji lo fancu poi tcidu ja zukte le papri ku'o su'o re cipra
##   .i pa fancu poi pa cipra po'o cu pilno ke'a cu zvati le datnyvei be ri
##   .i se ki'u bo pa fancu cu se ciska pa roi po'o to `Article II.9` toi
##   .i jdima fa lo nu le tcidu be pa cipra cu nitcu re datnyvei

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ../../src/browser/[editor, settings]


let DOCUMENT* {.nodecl, importc: "document".}: JsObject
  ## le papri poi le cipra cu zvati ke'a


func codeFirst*(action: Action): string =
  ## le cmene be le pamoi batke be `action` ta'i `KeyboardEvent.code` ne'i le pamoi vreji
  result = KEYS_FIRST.chords(action)[0].split('+')[^1]
  if result.len == 1: result = "Key" & result
  elif result in ["Up", "Down", "Left", "Right"]: result = "Arrow" & result
func shownFirst*(action: Action): string =
  ## le cmene be le pamoi batke be `action` poi le papri cu jarco ke'a .a lo kunti
  let chords = KEYS_FIRST.chords(action)
  if chords.len > 0: chords[0].shownChord(is_apple = false) else: ""
func ariaFirst*(action: Action): string =
  ## ro batke be `action` ta'i le javni pe `aria-keyshortcuts`
  KEYS_FIRST.chords(action).mapIt(it.ariaChord).join(" ")


proc composed*(editor: JsObject, kind: cstring) {.importjs:
  "#.dispatchEvent(new CompositionEvent(#, { bubbles: true }))".}
  ## rinka pa nu cfari ja fanmo lo nu jorne lo lerfu
proc family*(node: JsObject): cstring {.importjs: "getComputedStyle(#).fontFamily".}
  ## ro cmene be lo lertai be pa dacti
proc focused*(node: JsObject) {.importjs: "#.focus()".}
  ## punji le cuxna ne'i le dacti
proc forgotten*() {.importjs: "(function() { try { localStorage.clear(); } catch (e) {} })()".}
  ## vimcu ro da poi le papri pu ralte ke'a
proc heightPage*(): float {.importjs: "(document.documentElement.scrollHeight)".}
  ## le ni clani be le papri
proc heightShown*(): float {.importjs: "(window.innerHeight)".}
  ## le ni clani be le se viska
proc indexesWatched*() {.importjs: "(function() { window.indexesHeld = chckIndx; " &
  "window.indexesCount = 0; chckIndx = function(i, a, b) { window.indexesCount += 1; " &
  "return window.indexesHeld(i, a, b); }; })()".}
  ## cfari lo nu kancu ro nu cipra pa stuna'u pe `chckIndx`
proc inputted*(editor: JsObject, kind, text: cstring) {.importjs:
  "#.dispatchEvent(new InputEvent('beforeinput', " &
  "{ inputType: #, data: #, bubbles: true, cancelable: true }))".}
  ## rinka pa nu ciska ta'i lo nu fasnu poi lo jbobatke cu rinka ke'a
proc isLayerHidden*(class_name: cstring): bool {.importjs: "(function(name) { " &
  "var units = Array.from(document.querySelectorAll('.editor .unit:not(.off)')); " &
  "var shown = units.find(function(n) { var r = n.getBoundingClientRect(); " &
  "return r.bottom > 0 && r.top < innerHeight; }) || units[0]; " &
  "return shown.classList.contains(name); })(#)".}
  ## jdice lo du'u le pamoi pagbu poi se viska cu mipri le se jarco pe `class_name`
proc nextFrame*(): Future[void] {.importjs:
  "new Promise(function(resolve) { requestAnimationFrame(function() { resolve(); }); })".}
  ## dunda pa nupre be le bavla'i nu pixra
proc nextTask*(): Future[void] {.importjs:
  "new Promise(function(resolve) { setTimeout(function() { resolve(); }, 0); })".}
  ## dunda pa nupre be le bavla'i gunka
proc node*(selector: cstring): JsObject = DOCUMENT.querySelector(selector)
  ## le pamoi dacti poi mapti `selector`
proc openedAgain*() {.importjs: "(function() { var s = document.createElement('script'); " &
  "s.text = document.querySelector('.text script').text; document.head.append(s); s.remove(); " &
  "})()".}
  ## za'u re'u gunka le samtci poi jarco le selci'a pu lo nu le papri cu bredi
proc queryAll*(selector: cstring): seq[JsObject]
    {.importjs: "Array.from(document.querySelectorAll(#))".}
  ## dunda ro dacti poi mapti `selector`
proc scrolledTo*(top: float) {.importjs: "window.scrollTo(0, #)".}
  ## muvdu le papri lo nu le gapru be le se viska cu zvati `top`
proc storedTo*(key, value: cstring) {.importjs: "localStorage.setItem(#, #)".}
  ## le samtci cu ralte `value`
proc typed*(node: JsObject, text: cstring) {.importjs: "(function(n, t) { n.value = t; " &
  "n.dispatchEvent(new Event('input', { bubbles: true })); })(#, #)".}
  ## basti le selci'a ne'i pa stuzi be lo nu ciska
proc unfocused*(node: JsObject) {.importjs: "#.blur()".}
  ## vimcu le cuxna le dacti gi'e mulno le valsi poi ca'o se ciska to `#1489D7` toi
