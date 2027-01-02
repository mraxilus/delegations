## Reach browser from page, with speech, files and capabilities of host.
##   Each binding stands here once, so pages hold no JavaScript of their own.
##   Speech comes from host where it lends dictation, else from browser, else from nowhere.
##     Page then says so, and typed line takes same words.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, unicode]

import ../src/tailor/chords


type Hearing* = object  ## Define what speech calls: with reason of its end, and with words.
  ended*: proc (reason: cstring)
  partial*, final*: proc (text: cstring)


let  #  Name globals of browser.
  DOCUMENT* {.nodecl, importc: "document".}: JsObject
  WINDOW* {.nodecl, importc: "window".}: JsObject



#[ Words ]#

const IS_FALSE_LANGUAGE* {.booldefine: "tailor.is_false_language".} = false
  ## Mark build that dresses each word of page, so that drive finds one past table (XIII.9).


func dressed*(text: string): string =
  ## Put text in brackets and make it longer, as longest language could.
  let
    runes = text.toRunes
    count =
      if runes.len <= 10: runes.len * 3
      elif runes.len <= 30: runes.len * 2
      else: runes.len * 3 div 2
  var padded = runes
  while padded.len < count: padded.add " ".toRunes & runes
  "[" & $padded[0 ..< count] & "]"



#[ Elements ]#

proc byId*(id: cstring): JsObject {.importjs: "document.getElementById(#)".}
  ## Find element by its identifier.
proc all*(selector: cstring): seq[JsObject]
  {.importjs: "Array.from(document.querySelectorAll(#))".}
  ## Find each element that selector names.
proc closest*(node: JsObject, selector: cstring): JsObject {.importjs:
  "((n, s) => (n && n.closest) ? n.closest(s) : null)(#, #)".}
  ## Find node, or nearest one around it, that selector names; null where none is.
proc isNil*(node: JsObject): bool {.importjs: "(# == null)".}
  ## Tell whether browser gave nothing.
proc isSame*(a, b: JsObject): bool {.importjs: "(# === #)".}
  ## Tell whether both are one node.
proc data*(node: JsObject, name: cstring): cstring {.importjs: "(#.dataset[#] || '')".}
  ## Read data attribute; empty where node lacks it.
proc attribute*(node: JsObject, name, value: cstring) {.importjs: "#.setAttribute(#, #)".}
  ## Write attribute.
proc marked*(node: JsObject, name: cstring, is_on: bool) {.importjs: "#.classList.toggle(#, #)".}
  ## Give class to node, or take it back.
proc brought*(node: JsObject) {.importjs: "#.scrollIntoView({block: 'nearest'})".}
  ## Scroll node into view, as little as that takes.
proc centred*(node: JsObject) {.importjs: "#.scrollIntoView({block: 'center'})".}
  ## Scroll node into middle of view.
proc laid*(parent: JsObject, nodes: seq[JsObject]) {.importjs: """((parent, nodes) => {
  if (parent.children.length === nodes.length &&
      nodes.every((node, i) => parent.children[i] === node)) return;
  const held = document.activeElement;
  parent.replaceChildren(...nodes);
  if (held !== document.activeElement && held.offsetParent && parent.contains(held))
    held.focus({preventScroll: true});
})(#, #)""".}
  ## Put nodes in that order, and keep focus of keyboard, which browser drops from moved node.
proc rect*(node: JsObject): JsObject {.importjs: "#.getBoundingClientRect()".}
  ## Read place of node in window.
proc sized*(node: JsObject, handler: proc ()) {.importjs:
  "((n, h) => { new ResizeObserver(() => { h(); }).observe(n); })(#, #)".}
  ## Run handler once now, and then each time that size of node changes.
proc heightLine*(node: JsObject): float {.importjs:
  "parseFloat(getComputedStyle(#).lineHeight)".}
  ## Read height of one line of words, in pixels.
proc captured*(node, event: JsObject) {.importjs:
  "((n, e) => { try { n.setPointerCapture(e.pointerId); } catch (error) {} })(#, #)".}
  ## Give each later event of pointer to node; made event of test has no pointer to capture.


proc make*(tag: cstring, class_name = "", text = ""): JsObject =
  ## Make element with class and text.
  result = DOCUMENT.createElement(tag)
  if class_name.len > 0: result.className = cstring(class_name)
  if text.len > 0: result.textContent = cstring(text)


proc add*(parent: JsObject, children: varargs[JsObject]) =
  ## Append each child.
  for child in children: discard parent.appendChild(child)


proc makeButton*(class_name, text: string): JsObject =
  ## Make button that submits nothing.
  result = make("button", class_name, text)
  result.attribute("type", "button")



#[ Events and time ]#

proc listen*(node: JsObject, kind: cstring, handler: proc (event: JsObject)) {.importjs:
  "#.addEventListener(#, #)".}
  ## Run handler at each event of that kind.
proc prevented*(event: JsObject) {.importjs: "#.preventDefault()".}
  ## Keep browser from what it does with event by itself.
proc now*(): float {.importjs: "performance.now()".}
  ## Read time since page opened, in milliseconds.
proc later*(handler: proc (), milliseconds: int): int {.importjs: "setTimeout(#, #)".}
  ## Run handler once that time passed; number names wait.
proc unlater*(timer: int) {.importjs: "clearTimeout(#)".}
  ## Give wait up.
proc anglesClock*(): cstring {.importjs: """((d) =>
  [(d.getHours() % 12) * 30 + d.getMinutes() / 2, d.getMinutes() * 6].join(' '))(new Date())""".}
  ## Read angles of both hands of clock, in degrees.


proc toPress*(event: JsObject): Press =
  ## Read key that event of keyboard holds; Command counts as Control, as person of Mac expects.
  let modifiers = [
    Modifier.Control: event.ctrlKey.to(bool) or event.metaKey.to(bool),
    Modifier.Alt: event.altKey.to(bool),
    Modifier.Shift: event.shiftKey.to(bool),
  ]
  result = Press(key: $event.key.to(cstring), code: $event.code.to(cstring))
  for modifier, is_held in modifiers:
    if is_held: result.modifiers.incl modifier



#[ Kept values and language ]#

proc stored*(key: cstring): cstring {.importjs:
  "((k) => { try { return localStorage.getItem(k) || ''; } catch (e) { return ''; } })(#)".}
  ## Read kept value; empty where storage fails or holds none.
proc store*(key, value: cstring) {.importjs:
  "((k, v) => { try { localStorage.setItem(k, v); } catch (e) {} })(#, #)".}
  ## Keep value, where storage works.
proc isAsking*(tag: cstring): bool {.importjs: """((t) => {
  const firsts = (navigator.languages || []).map((l) => l.split('-')[0].toLowerCase());
  return (firsts.find((first) => first === t || first === 'en') || 'en') === t;
})(#)""".}
  ## Tell whether browser asks for language before it asks for English.



#[ Host ]#

proc usable*(name: cstring, handler: proc (found: JsObject)) {.importjs:
  "((n, h) => { if (window.claude && window.claude.use) " &
  "window.claude.use(n).then(h, () => h(null)); else h(null); })(#, #)".}
  ## Ask host for capability; null where page stands alone or host refuses.
proc isFramed*(): bool {.importjs: "(window.parent !== window)".}
  ## Tell whether page stands inside another one.
proc isPressed*(): bool {.importjs: "(navigator.userActivation?.isActive ?? true)".}
  ## Tell whether person pressed something just now; browser that cannot tell says so.
  ##   Original: `isPressed` of `curator/teacher/app/lines_page.nim` (Article II.9).
proc leadTo*(node: JsObject) {.importjs: "#.focus({focusVisible: true})".}
  ## Move focus to node with its ring, which browser leaves out once person used mouse.
  ##   Original: `leadTo` of same file.
proc readText*(file: JsObject, handler: proc (text, name: cstring)) {.importjs:
  "((f, h) => f.text().then((t) => h(t, f.name)))(#, #)".}
  ## Read whole file that person picked.
proc saveHost(downloads: JsObject, name, text: cstring, ended: proc (state: cstring)) {.importjs:
  "((d, n, t, h) => d.save({filename: n, data: t}).then(() => h('saved'), " &
  "(e) => h((e && e.code) || 'unavailable')))(#, #, #, #)".}
  ## Offer file through host.
proc saveAlone(name, text: cstring) {.importjs: """((n, t) => {
  const link = document.createElement('a');
  link.href = URL.createObjectURL(new Blob([t], {type: 'text/plain'}));
  link.download = n; link.click(); URL.revokeObjectURL(link.href);
})(#, #)""".}
  ## Offer file through browser.
proc copy*(text: cstring, ended: proc (is_done: bool)) {.importjs:
  "((t, h) => { try { navigator.clipboard.writeText(t).then(() => h(true), () => h(false)); } " &
  "catch (e) { h(false); } })(#, #)".}
  ## Copy text, and say whether browser allowed it.


proc save*(downloads: JsObject, name, text: cstring, ended: proc (state: cstring)) =
  ## Offer file to person, by host where it lends downloads.
  if downloads.isNil:
    saveAlone(name, text)
    ended("saved")
  else: downloads.saveHost(name, text, ended)



#[ Speech ]#

proc initRecognition(
  ended: proc (reason: cstring), partial, final: proc (text: cstring)
): JsObject {.importjs: """((ended, partial, final) => {
  const Recognition = window.SpeechRecognition || window.webkitSpeechRecognition;
  if (!Recognition) return null;
  const recognition = new Recognition();
  let reason = '';
  recognition.lang = 'en-US'; recognition.continuous = true; recognition.interimResults = true;
  recognition.onstart = () => { reason = ''; };
  recognition.onresult = (event) => {
    for (let i = event.resultIndex; i < event.results.length; i++) {
      const text = event.results[i][0].transcript;
      if (event.results[i].isFinal) final(text); else partial(text);
    }
  };
  recognition.onerror = (event) => { reason = event.error; };
  recognition.onend = () => ended(reason);
  return recognition;
})(#, #, #)""".}
  ## Build speech recognition of browser; null where browser has none.
proc wireDictation(dictation: JsObject, ended: proc (reason: cstring),
    partial, final: proc (text: cstring)) {.importjs: """((d, ended, partial, final) => {
  d.onPartial((event) => { if (event.text) partial(event.text); });
  d.onFinal((event) => final(event.text));
  d.onState((event) => { if (event.state === 'idle') ended(event.reason || ''); });
})(#, #, #, #)""".}
  ## Take words that dictation of host hears.
proc startDictation(dictation: JsObject, refused: proc (reason: cstring)) {.importjs:
  "#.start({language: 'en'}).catch(((f) => (e) => f((e && e.code) || 'unavailable'))(#))".}
  ## Start dictation of host.
proc isStarted(recognition: JsObject): bool {.importjs:
  "((r) => { try { r.start(); return true; } catch (error) { return false; } })(#)".}
  ## Start recognition of browser, and tell whether it did.


var  #  Hold speech that page found, since browser gives one microphone.
  DICTATION, RECOGNITION: JsObject
  HEARING_PAGE: Hearing


proc wireSpeech*(hearing: Hearing) =
  ## Find speech of host or browser, and lead its words to page.
  HEARING_PAGE = hearing
  RECOGNITION = initRecognition(hearing.ended, hearing.partial, hearing.final)
  usable("dictation", proc (found: JsObject) =
    DICTATION = found
    let hearing = HEARING_PAGE
    if not found.isNil: found.wireDictation(hearing.ended, hearing.partial, hearing.final))


proc isListening*(): bool =
  ## Start to listen, and tell whether anything here can hear.
  if not DICTATION.isNil:
    DICTATION.startDictation(HEARING_PAGE.ended)
    return true
  not RECOGNITION.isNil and RECOGNITION.isStarted


proc stopListening*() =
  ## Stop to listen.
  if not DICTATION.isNil: discard DICTATION.stop()
  elif not RECOGNITION.isNil: discard RECOGNITION.stop()
