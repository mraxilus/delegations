## cipra lo nu ciska po'o ne'i `Chromium` to `#1561` .e `#1489` toi
##   .i pa papri poi ri po'o cu zvati ke'a cu pilno le cipra
##   .i ki'u bo ro papri cu mulno pu `TIMEOUT_PAGE` pe `tools/drive.nim`
##   .i ro cipra cu rinka lo nu fasnu poi lo jbobatke cu rinka ke'a
##   .i pa cipra be lo temci cu kancu le gunka po'o gi'e merli no temci to `VII.10` toi

{.experimental: "strictFuncs".}

import std/[algorithm, asyncjs, jsffi, math, options, sequtils, sets, strutils]

from ricysoho/layers import nil

from ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/articles_wikipedia/articles import
    PARAGRAPHS_WIKIPEDIA
import ../../src/browser/text_layers
from ../../src/browser/editor import Action, SHORTCUTS
import ./[report, samples]


type  # pa stuzi be le korbi .e lo batke
  PlaceShown = tuple[offset: int, top, left: float]
    ## pa stuzi poi le korbi ka'e zvati ke'a .e le stuzi be ri ne'i le papri
  KeyPlain {.pure.} = enum
    ## lo batke poi muvdu le korbi pa linji
    Down = "ArrowDown", Up = "ArrowUp"


const  # lo stodi pe le cipra
  WAIT_MOST = 1_200  ## le traji klani be lo pixra poi pa cipra cu denpa ke'a
  FRAMES_STILL = 6  ## le klani be lo pixra poi cenba no da pu lo nu le cipra cu tcidu
  PARAGRAPHS_NEAR = 4  ## le klani be lo ju'agri pe le cmalu selci'a
  PARAGRAPHS_FAR = 16  ## le klani be lo ju'agri pe le barda selci'a
  PARAGRAPH_DEEP = 6
    ## le ju'agri poi le korbi cu zvati ke'a gi'e darno le krasi .e le fanmo be le papri
  WORDS_HELD = ["coi", "ui", "ue", "oi"]
    ## lo valsi poi fanmo ro ju'agri pe pa fukpi be le selci'a poi barda
    ##   .i ro ju'agri cu cnino le gunka ki'u le valsi
    ##   .i ro fukpi cu zmadu pa pagbu be le se spuda be le gunka
  LENGTHS_LONG = 300..500  ## le klani be lo lerfu pe pa ju'agri poi vasru so'i linji
  LINES_WRITTEN = 24  ## le klani be lo linji poi le cipra cu ciska ke'a
  LINE_WRITTEN = "mi klama"  ## le selci'a be ro linji poi le cipra cu ciska ke'a
  MADE_MOST = 8
    ## le traji klani be lo dacti poi pa linji fanmo .a le pamoi lerfu be pa linji cu zbasu ke'a
  KEYS_WALKED = 40  ## le klani be lo batke poi muvdu le korbi pa linji
  UNITS_KEY_MOST = 1
    ## le traji klani be lo pagbu poi pa batke ba pa lerfu cu cenba ke'a ca le vo'a se zukte
  UNITS_LETTER_MOST = 1  ## le traji klani be lo pagbu poi pa lerfu cu basti ke'a
  FRAMES_AFTER = 40  ## le klani be lo pixra poi pa nu cuxna cu cenba no da ca ke'a
  LINES_LEAST = 12  ## le traji cmalu klani be lo linji poi le cipra cu cpacu ke'a to `IX.3` toi
  TEXT_REPLACED = "coi la .alis. .i lo melbi zdani cu barda"
    ## le selci'a poi pa nu punji cu basti ke'a
  TEXT_PASTED = "mi klama le zarci"  ## le selci'a poi basti
  WIDTHS_COLUMN = ["420px", ""]  ## lo ni ganra be le se ciska
  FRAMES_WIDTH = 4  ## le klani be lo pixra poi pa nu cenba le ni ganra cu pilno ke'a
  FRAMES_SOUGHT = 4  ## le klani be lo pixra poi pa nu sisku cu mulno pu ke'a
  QUERY_GLOSSES = "glosses"  ## le se sisku poi pa se zukte po'o cu mapti ke'a
  TEXTS_STORED = 20  ## le klani be lo se ciska poi le samtci cu ralte ca lo nu le prenu cu sisku
  TEXT_CARD = "mi klama le zarci"  ## le selci'a poi pa valsi pe ke'a cu ponse pa karda
  STATE_ON = "on"  ## le selci'a be pa linji ca lo nu le se zukte be ri cu fasnu
  STATE_OFF = "off"
  TEXTS_FEW = 2  ## le klani be lo se ciska poi ro ri ponse pa batke ne'i le liste
  INDEXES_GROWTH_MOST = 1.1
    ## le traji klani be lo nu zenba poi le nu cipra lo stuna'u cu pilno ke'a
  SHARE_CLEAR = 0.5
    ## le pagbu be le ni ganra be le se ciska be'o poi le mlana na gapru ke'a
  TOLERANCE_LINE = 6.0  ## le traji ni re lerfu be pa linji cu na dunli le gapru to `px` toi


let
  DOCUMENT {.nodecl, importc: "document".}: JsObject

proc nextFrame(): Future[void] {.importjs:
  "new Promise(function(resolve) { requestAnimationFrame(function() { resolve(); }); })".}
  ## dunda pa nupre be le bavla'i nu pixra
proc forgotten() {.importjs: "(function() { try { localStorage.clear(); } catch (e) {} })()".}
  ## vimcu ro da poi le papri pu ralte ke'a
proc focused(node: JsObject) {.importjs: "#.focus()".}
  ## punji le cuxna ne'i le dacti
proc lengthUnits(text: cstring): int {.importjs: "#.length".}
  ## kancu lo pagbu pe `UTF-16` ne'i le selci'a
proc heightPage(): float {.importjs: "(document.documentElement.scrollHeight)".}
  ## le ni clani be le papri
proc isCaretDrawn(): bool {.importjs: "(function() { var n = getSelection().focusNode; " &
  "var u = (n.nodeType === 1 ? n : n.parentElement).closest('.unit'); " &
  "return !u.classList.contains('off'); })()".}
  ## jdice lo du'u le pagbu be le korbi cu se pixra
proc heightShown(): float {.importjs: "(window.innerHeight)".}
  ## le ni clani be le se viska
proc scrolledAt(): float {.importjs: "(window.scrollY)".}
  ## le stuzi pe le gapru be le se viska
proc scrolledTo(top: float) {.importjs: "window.scrollTo(0, #)".}
  ## muvdu le papri lo nu le gapru be le se viska cu zvati `top`
proc keyed(node: JsObject, key: cstring, is_control = false) {.importjs:
  "#.dispatchEvent(new KeyboardEvent('keydown', { key: #, ctrlKey: #, " &
  "bubbles: true, cancelable: true }))".}
  ## rinka pa nu danre pa batke
proc chorded(node: JsObject, key, code: cstring) {.importjs:
  "#.dispatchEvent(new KeyboardEvent('keydown', { key: #, code: #, altKey: true, " &
  "bubbles: true, cancelable: true }))".}
  ## rinka pa nu danre pa batke ca lo nu danre `Alt`
proc inputted(editor: JsObject, kind, text: cstring) {.importjs:
  "#.dispatchEvent(new InputEvent('beforeinput', " &
  "{ inputType: #, data: #, bubbles: true, cancelable: true }))".}
  ## rinka pa nu ciska ta'i lo nu fasnu poi lo jbobatke cu rinka ke'a
proc unitsOn(): int {.importjs:
  "(document.getElementById('editor').querySelectorAll('.unit:not(.off)').length)".}
  ## le klani be lo pagbu poi se pixra
proc placesShown(): seq[PlaceShown] {.importjs: "(function() { var out = [], all = []; " &
  "var rect = function(n, a) { var r = document.createRange(); r.setStart(n, a); " &
  "r.collapse(true); var l = r.getClientRects(), b = l[l.length - 1]; " &
  "if (b && b.height) return b; " &
  "var e = n.nodeType === 3 ? n.parentElement : (n.childNodes[a] || n.childNodes[a - 1] || n); " &
  "return e.getBoundingClientRect(); }; " &
  "document.getElementById('editor').querySelectorAll('[data-s]').forEach(function(h) { " &
  "var u = h.closest('.unit'), s = u.view.s + u.start + (+h.dataset.s); " &
  "if (h.tagName === 'BR') { " &
  "all.push([s + 1, h.parentNode, Array.prototype.indexOf.call(h.parentNode.childNodes, h) + 1, " &
  "true]); return; } var t = h.firstChild; " &
  "if (!t || t.nodeType !== 3) { all.push([s, h, 0, false]); return; } " &
  "for (var k = 0; k <= t.length; k++) all.push([s + k, t, k, false]); }); " &
  "all.forEach(function(p, n) { var q = all[n + 1]; " &
  "if (p[3] && q && q[0] === p[0] && !q[3]) return; var r = rect(p[1], p[2]); " &
  "out.push({ Field0: p[0], Field1: r.top + scrollY, Field2: r.left }); }); " &
  "return out; })()".}
  ## ro stuzi poi le korbi ka'e zvati ke'a ta'i le porsi pe le selci'a
  ##   .i le cipra cu tcidu ro lerfu gi'e pilno no fancu pe le papri to `IX.2` toi
  ##   .i pa stuzi poi le samtci cu katna le linji ke'a cu ponse re kurfa
  ##   .i le samtci cu pixra le korbi ne'i le remoi kurfa po'u le krasi be le bavla'i linji
proc rangesPlain(): seq[Slice[int]] {.importjs: "(function() { return Array.from(" &
  "document.getElementById('editor').querySelectorAll('.unit.off')).map(function(u) { " &
  "var a = u.view.s + u.start, breaks = u.querySelectorAll('br[data-s]').length; " &
  "return { a: a, b: a + u.textContent.length + breaks }; }); })()".}
  ## le krasi .e le fanmo be ro pagbu poi na se pixra
  ##   .i le ni ganra be ro linji pe ri cu se cuxna ta'i lo drata
  ##   .i `textContent` na vasru lo linji fanmo
  ##   .i se ki'u bo ti ji'a kancu ro linji fanmo
  ##   .i le fanmo cu du le krasi be le bavla'i pagbu
  ##   .i le se jdima cu du lo nu le cipra na tcidu le pamoi stuzi be le bavla'i pagbu
proc startsUnits(): seq[int] {.importjs: "(Array.from(document.getElementById('editor')" &
  ".querySelectorAll('.unit'), function(u) { return u.view.s + u.start; }))".}
  ## le krasi be ro pagbu ta'i le porsi pe le selci'a
proc breaksPlain(): int {.importjs: "(document.getElementById('editor')" &
  ".querySelectorAll('.unit.off br[data-s]').length)".}
  ## le klani be lo linji fanmo pe ro pagbu poi na se pixra
proc isPlainShown(): bool {.importjs: "(Array.from(document.getElementById('editor')" &
  ".querySelectorAll('.unit.off')).some(function(u) { var r = u.getBoundingClientRect(); " &
  "return r.bottom > 0 && r.top < innerHeight; }))".}
  ## jdice lo du'u pa pagbu poi na se pixra cu zvati le se viska
proc caretOffset(): int {.importjs: "(function() { var s = getSelection(); " &
  "if (!s.rangeCount) return -1; var n = s.focusNode, k = s.focusOffset; " &
  "var start = function(h) { var u = h.closest('.unit'); " &
  "return u.view.s + u.start + (+h.dataset.s); }; " &
  "if (n.nodeType === 3) { var h = n.parentElement.closest('[data-s]'); " &
  "return h ? start(h) + k : -1; } var b = n.childNodes[k - 1]; " &
  "if (b && b.tagName === 'BR' && b.dataset.s) return start(b) + 1; " &
  "return n.dataset && n.dataset.s ? start(n) : -1; })()".}
  ## le stuzi pe le korbi ne'i le selci'a .a li -1
proc caretTop(): float {.importjs: "(function() { var s = getSelection(); " &
  "if (!s.rangeCount) return NaN; var n = s.focusNode, k = s.focusOffset; " &
  "var r = document.createRange(); r.setStart(n, k); r.collapse(true); " &
  "var b = r.getClientRects()[0]; if (b && b.height) return b.top; " &
  "var e = n.nodeType === 3 ? n.parentElement : (n.childNodes[k] || n.childNodes[k - 1] || n); " &
  "return e.getBoundingClientRect().top; })()".}
  ## le stuzi be le gapru be le korbi ne'i le se viska
proc workWatched() {.importjs: "(function() { var w = window.workHeld; if (!w) { " &
  "w = window.workHeld = { on: false, hosts: 0, rects: 0, made: 0 }; " &
  "['getAttribute', 'setAttribute'].forEach(function(n) { var f = Element.prototype[n]; " &
  "Element.prototype[n] = function(a) { if (w.on && a === 'data-s') w.hosts += 1; " &
  "return f.apply(this, arguments); }; }); " &
  "[Element.prototype, Range.prototype].forEach(function(p) { " &
  "['getClientRects', 'getBoundingClientRect'].forEach(function(n) { var f = p[n]; " &
  "p[n] = function() { if (w.on) w.rects += 1; return f.apply(this, arguments); }; }); }); " &
  "var c = Document.prototype.createElement; " &
  "Document.prototype.createElement = function() { if (w.on) w.made += 1; " &
  "return c.apply(this, arguments); }; } " &
  "w.on = true; w.hosts = w.rects = w.made = 0; })()".}
  ## cfari lo nu kancu ro nu tcidu ja ciska `data-s` kei .e ro nu tcidu lo stuzi kei .e ro nu zbasu
  ##     lo dacti
proc workCounted(): seq[int] {.importjs: "(function() { var w = window.workHeld; w.on = false; " &
  "return [w.hosts, w.rects, w.made]; })()".}
  ## sisti lo nu kancu gi'e dunda le ci klani ta'i le porsi pe `workWatched`
proc changesWatched() {.importjs: "(function() { var w = window.changesHeld; " &
  "if (w) w.disconnect(); w = window.changesHeld = new MutationObserver(function(l) { " &
  "w.later = w.later.concat(l); }); " &
  "w.later = []; w.observe(document.getElementById('editor'), { attributes: true, " &
  "childList: true, subtree: true }); })()".}
  ## cfari lo nu kancu ro nu cenba pa dacti be le se ciska
proc changesCounted(): seq[int] {.importjs: "(function() { var w = window.changesHeld, " &
  "l = w.later.concat(w.takeRecords()), units = new Set(); w.later = []; " &
  "l.forEach(function(r) { units.add(r.target.closest('.unit')); }); " &
  "return [l.length, units.size]; })()".}
  ## le klani be lo nu cenba .e le klani be lo pagbu poi ri cenba ke'a
proc faintShown(): int {.importjs: "(function() { return Array.from(document.getElementById(" &
  "'editor').querySelectorAll('.w, .cell i b span')).filter(function(n) { " &
  "return parseFloat(getComputedStyle(n).opacity) < 1 && !n.matches('.tail'); }).length; })()".}
  ## le klani be lo valsi .e lo lerfu be lo cmene poi na mulno lo ka se viska
proc clicked(node: JsObject) {.importjs: "(function(n) { var r = n.getBoundingClientRect(); " &
  "['pointerover', 'pointermove', 'click'].forEach(function(t) { n.dispatchEvent(" &
  "new PointerEvent(t, { pointerType: 'mouse', bubbles: true, cancelable: true, " &
  "clientX: r.left + 1, clientY: r.top + 1 })); }); })(#)".}
  ## rinka lo nu le pevycpu cu klama pa dacti gi'e samcu'a ri
proc postsHeld() {.importjs: "(function() { var p = Worker.prototype, f = p.postMessage; " &
  "var w = []; p.postMessage = function() { w.push([this, arguments]); }; " &
  "window.postsLet = function() { p.postMessage = f; " &
  "w.forEach(function(a) { f.apply(a[0], a[1]); }); }; })()".}
  ## denpa lo nu ro nu cpedu cu klama le gunka
  ##   .i se ki'u bo le cipra cu jitro le temci be lo nu pa selci'a cu se tcidu to `IX.12` toi
proc postsLet() {.importjs: "window.postsLet()".}
  ## curmi lo nu ro nu cpedu poi denpa cu klama le gunka
proc lettered(input: JsObject, text: cstring) {.importjs: "(function(n, t) { n.value = t; " &
  "n.dispatchEvent(new Event('input', { bubbles: true })); })(#, #)".}
  ## ciska le se sisku gi'e na denpa le se facki
proc rowsListed(): seq[cstring] {.importjs: "(Array.from(document.getElementById(" &
  "'palette-list').querySelectorAll('[role=option]'), function(r) { return r.textContent; }))".}
  ## le selci'a pe ro linji pe le liste be lo se zukte
proc recordsPut(count: int) {.importjs: "(function(n) { for (var k = 1; k <= n; k++) " &
  "localStorage.setItem('ricysoho-text-' + k, k + ' 0 mi klama ' + k); })(#)".}
  ## punji lo selci'a ne'i lo vreji pe le samtci
proc recordPut(at: int, text: cstring) {.importjs:
  "localStorage.setItem('ricysoho-text-' + #, '1 0 ' + #)".}
  ## punji `text` le vreji `at`
proc recordsWatched() {.importjs: "(function() { var p = Storage.prototype; " &
  "window.recordsHeld = p.getItem; window.recordsCount = 0; " &
  "p.getItem = function() { window.recordsCount += 1; " &
  "return window.recordsHeld.apply(this, arguments); }; })()".}
  ## cfari lo nu kancu ro nu tcidu pa vreji
proc recordsCounted(): int {.importjs: "(function() { " &
  "Storage.prototype.getItem = window.recordsHeld; return window.recordsCount; })()".}
  ## sisti lo nu kancu gi'e dunda le klani
proc indexesWatched() {.importjs: "(function() { window.indexesHeld = chckIndx; " &
  "window.indexesCount = 0; chckIndx = function(i, a, b) { window.indexesCount += 1; " &
  "return window.indexesHeld(i, a, b); }; })()".}
  ## cfari lo nu kancu ro nu cipra pa stuna'u pe `chckIndx`
proc indexesCounted(): int {.importjs:
  "(function() { chckIndx = window.indexesHeld; return window.indexesCount; })()".}
  ## sisti lo nu kancu gi'e dunda le klani
proc boxesShown(): cstring {.importjs:
  "(document.getElementById('view-boxes').textContent)".}
  ## le selci'a pe ro tanxe pe le tricu
proc isInert(selector: cstring): bool {.importjs:
  "(function(s) { return document.querySelector(s).inert; })(#)".}
  ## jdice lo du'u le dacti cu se pilno no nu samcu'a
proc unitsHeld() {.importjs: "(window.unitsWas = Array.from(document.getElementById('editor')" &
  ".querySelectorAll('.unit')))".}
  ## morji ro pagbu poi ca zvati
proc unitsLost(): int {.importjs: "(window.unitsWas.filter(function(u) { " &
  "return !u.isConnected; }).length)".}
  ## le klani be lo pagbu poi `unitsHeld` pu morji ke'a gi'e ca na zvati
proc readingsWatched(words: int) {.importjs: "(function(words) { window.copyHeld = nimCopy; " &
  "window.readingsCount = 0; nimCopy = function(d, s, t) { var r = window.copyHeld(d, s, t); " &
  "if (r !== s && Array.isArray(s) && s.length >= words && s[0].spoken !== undefined) " &
  "window.readingsCount += 1; return r; }; })(#)".}
  ## cfari lo nu kancu ro nu fukpi pa liste be su'o `words` valsi
  ##   .i ro nu fukpi pa se tcidu cu vasru pa nu fukpi le liste be ro valsi be ri
  ##   .i pa nu `nimCopy` cu dunda le mintu dacti cu na se kancu
proc readingsNow(): int {.importjs: "(window.readingsCount)".}
  ## le klani pu lo nu `readingsCounted` cu sisti
proc readingsCounted(): int {.importjs:
  "(function() { nimCopy = window.copyHeld; return window.readingsCount; })()".}
  ## sisti lo nu kancu gi'e dunda le klani
proc rowsHeld() {.importjs: "(window.rowsWas = ['palette-list', 'texts'].flatMap(" &
  "function(id) { return Array.from(document.getElementById(id).children); }))".}
  ## morji ro linji .e ro batke be lo se ciska pe le liste be lo se zukte
proc rowsLost(): int {.importjs: "(window.rowsWas.filter(function(r) { " &
  "return !r.isConnected; }).length)".}
  ## le klani be lo dacti poi `rowsHeld` pu morji ke'a gi'e ca na zvati
proc countersFound(): seq[cstring] {.importjs: "(Array.from(document.querySelectorAll('*'))" &
  ".filter(function(n) { return [null, '::before', '::after'].some(function(part) { " &
  "var s = getComputedStyle(n, part); " &
  "return s.counterIncrement !== 'none' || s.counterReset !== 'none'; }); })" &
  ".map(function(n) { return n.tagName + ' ' + n.parentNode.className; }))".}
  ## ro dacti poi ke'a .a le krasi be ke'a .a le fanmo be ke'a cu ponse pa kancu
proc foldsHeavy(): seq[cstring] {.importjs: "(Array.from(document.querySelectorAll(" &
  "'details:not([open])')).filter(function(n) { " &
  "return getComputedStyle(n, '::details-content').contentVisibility === 'hidden'; })" &
  ".map(function(n) { return n.className; }))".}
  ## ro `details` poi le samtci cu ralte le tarmi be le se vasru be ke'a ca lo nu ke'a ganlo
proc editorBlurred() {.importjs: "document.getElementById('editor').blur()".}
  ## vimcu le cuxna pe le batke le selci'a
proc labelsShown(): cstring {.importjs: "(Array.from(document.getElementById('editor')" &
  ".querySelectorAll('.host > b')).map(function(n) { return n.parentNode.dataset.b + ' ' + " &
  "Array.from(n.children).map(function(c) { return c.dataset.c; }).join(''); " &
  "}).sort().join('; '))".}
  ## ro cmene be lo linji poi se viska
proc wordsIn(unit: int): seq[JsObject] {.importjs:
  "Array.from(document.querySelectorAll('.editor .unit')[#].querySelectorAll('.w'))".}
  ## ro valsi pe pa pagbu


proc settled() {.async.} =
  ## denpa lo nu le gunka cu tcidu le ca selci'a .e lo nu le papri cu sisti lo nu pixra lo pagbu
  ##   .i pa valsi poi ca'o se ciska cu denpa lo nu ri mulno to `#1489D7` toi
  ##   .i se ki'u bo ti na tcidu lo du'u le papri pu pixra le se tcidu
  ##   .i ji'a ti denpa lo nu ro pagbu poi se viska cu se pixra
  ##   .i ki'u bo pa stodi klani cu na jarco lo du'u le papri pu mulno
  var (last, same) = (-1, 0)
  for k in 0..<WAIT_MOST:
    let on = if isWaiting() or isPlainShown(): -1 else: unitsOn()
    if on >= 0 and on == last: inc same else: (last, same) = (on, 0)
    if same >= FRAMES_STILL: return
    await nextFrame()


proc textWritten(text: string) {.async.} =
  ## pixra `text` gi'e punji le korbi le krasi be ri
  drawn(cstring(text).toModel(true), none((int, int, bool)))
  scrolledTo(0)
  await settled()
  DOCUMENT.getElementById("editor").focused
  selected(0, 0)
  await nextFrame()


func paragraphsPlain(count: int): string =
  ## le selci'a poi le klani be lo ju'agri be ke'a cu du `count`
  ##   .i pa fi'u 2 lo ju'agri cu vasru so'i linji
  ##   .i ro drata ju'agri cu du pa valsi po'o
  ##   .i se ki'u bo pa barda selci'a cu cfari pa cmalu selci'a poi mintu
  let long = PARAGRAPHS_WIKIPEDIA.filterIt(it.text.len in LENGTHS_LONG)
  var paragraphs: seq[string]
  for k in 0..<count: paragraphs.add(if k mod 2 == 1: long[k div 2 mod long.len].text else: "coi")
  paragraphs.join("\n\n")


func linesShown(places: seq[PlaceShown]): seq[seq[PlaceShown]] =
  ## ro linji be le selci'a ta'i le gapru be ri
  ##   .i ro stuzi cu se porsi ta'i le selci'a
  ##   .i se ki'u bo pa cnino linji cu cfari ca lo nu le gapru cu zenba
  for place in places:
    if result.len == 0 or place.top - result[^1][0].top >= TOLERANCE_LINE: result.add @[place]
    else: result[^1].add place


func placeNearest(line: seq[PlaceShown], left: float): PlaceShown =
  ## le stuzi pe `line` poi traji lo ka jibni `left`
  result = line[0]
  for place in line:
    if abs(place.left - left) < abs(result.left - left): result = place


func line(lines: seq[seq[PlaceShown]], top: float): int =
  ## le stuna'u be le linji poi le gapru be ke'a cu traji lo ka jibni `top`
  for n, line in lines:
    if abs(line[0].top - top) < abs(lines[result][0].top - top): result = n


func placesAmiss(places, fresh: seq[PlaceShown]): seq[int] =
  ## le stuzi pe le selci'a be ro stuzi poi zvati pa liste po'o
  ##   .i re stuzi poi mintu le stuzi ne'i le selci'a .e le papri cu du
  template rounded(items: seq[PlaceShown]): untyped =
    items.mapIt((it.offset, int(round(it.top)), int(round(it.left)))).toHashSet
  for place in symmetricDifference(places.rounded, fresh.rounded): result.add place[0]
  result.sort


proc runSuite() {.async.} =
  ## cipra lo nu ciska
  report "[Suite] Internal: Writing in editor"
  var failures = countFailures()

  template ended(name: string) =
    report "  [" & (if countFailures() > failures: "FAILED" else: "OK") & "] " & name
    failures = countFailures()

  forgotten()
  wiredPage()
  started(scriptText())
  let editor = DOCUMENT.getElementById("editor")
  await settled()

  # le korbi cu klama le lerfu poi traji lo ka jibni le stuzi be vo'a ne'i le bavla'i linji
  #   .i le cipra cu facki le lerfu ta'i lo nu tcidu ro stuzi
  block:
    await textWritten(paragraphsPlain(PARAGRAPHS_NEAR))
    selected(2, 2)
    await nextFrame()
    var left = -1.0  # le stuzi be le pamoi lerfu cu stali ze'a ro batke poi muvdu fi pa linji
    for key in KeyPlain:
      var seen = 0
      for n in 0..<KEYS_WALKED:
        let
          lines = placesShown().linesShown
          at = lines.line(caretTop() + scrolledAt())
          next = at + (if key == KeyPlain.Down: 1 else: -1)
        if left < 0: left = lines[at].filterIt(it.offset == caretOffset())[0].left
        if next notin 0..lines.high: break
        let wanted = lines[next].placeNearest(left)
        editor.keyed(cstring($key))
        inc seen
        expectThat caretOffset() == wanted.offset and
            abs(caretTop() + scrolledAt() - wanted.top) < TOLERANCE_LINE,
            $key & " " & $n & " puts caret on nearest letter of next line; got `" &
            $caretOffset() & "` for `" & $wanted.offset & "`"
        await nextFrame()
      expectThat seen >= LINES_LEAST, $key & " walks `" & $LINES_LEAST & "` lines; got `" &
          $seen & "`"
  ended "Arrow up and arrow down put caret on nearest letter of next line, in each line of text"

  # `Home` .e `End` cu muvdu le korbi le fanmo be le linji poi se viska
  block:
    await textWritten(paragraphsPlain(PARAGRAPHS_NEAR))
    let lines = placesShown().linesShown
    var seen = 0
    for line in lines:
      let middle = line[line.len div 2].offset
      for (key, wanted) in [(cstring("End"), line[^1].offset), ("Home", line[0].offset)]:
        selected(middle, middle)
        # le romoi stuzi pe pa linji cu ka'e du le pamoi stuzi pe le bavla'i linji
        if abs(caretTop() + scrolledAt() - line[0].top) >= TOLERANCE_LINE: continue
        inc seen
        editor.keyed(key)
        expectThat caretOffset() == wanted, $key & " reaches edge of line; got `" &
            $caretOffset() & "` for `" & $wanted & "`"
    expectThat seen >= LINES_LEAST, "test reads `" & $LINES_LEAST & "` edges; got `" & $seen & "`"
  ended "Home and End put caret at edges of line that shows"

  # pa batke cu tcidu le ju'agri pe le korbi po'o
  #   .i se ki'u bo le gunka be pa batke na zenba ta'i le klani be ro selci'a to `#1489` toi
  block:
    var counts: array[2, seq[(string, seq[int])]]
    for size, count in [PARAGRAPHS_NEAR, PARAGRAPHS_FAR]:
      template counted(name: string, body: untyped) =
        workWatched()
        body
        counts[size].add (name, workCounted())
        await settled()
      await textWritten(paragraphsPlain(count))
      selected(LENGTHS_LONG.a div 2, LENGTHS_LONG.a div 2)
      await nextFrame()
      for key in ["ArrowDown", "ArrowUp", "ArrowRight", "ArrowLeft", "End", "Home"]:
        counted(key): editor.keyed(cstring(key))
      counted("letter"): editor.inputted("insertText", "a")
      counted("Backspace"): editor.inputted("deleteContentBackward", nil)
      counted("Enter"): editor.inputted("insertParagraph", nil)
      counted("letter of new line"): editor.inputted("insertText", "a")
      counted("letter after"): editor.inputted("insertText", "b")
    # le papri cu sisku le pagbu poi se viska ta'i lo nu fendi le liste re roi
    #   .i se ki'u bo le klani be le stuzi poi se tcidu cu zenba ta'i le dugri be le klani be lo
    #       pagbu
    let rects_more = 2 * int(log2(PARAGRAPHS_FAR / PARAGRAPHS_NEAR))
    for k, (name, near) in counts[0]:
      let far = counts[1][k][1]
      expectThat far[0] == near[0] and far[2] == near[2] and far[1] <= near[1] + rects_more,
          name & " does equal work in text of `" & $PARAGRAPHS_FAR & "` and of `" &
          $PARAGRAPHS_NEAR & "` paragraphs; got hosts, rects and elements `" & $far &
          "` for `" & $near & "`"
  ended "Key reads offsets and places near caret alone, so work is equal in text 4 times as long"

  # pa linji fanmo cu jarco ca lo nu ciska ri
  #   .i le papri na pixra ro selci'a ki'u ri
  block:
    # pa cmalu ju'agri cu lidne le fanmo
    #   .i se ki'u bo pa pagbu poi na se pixra cu vasru lo linji fanmo poi fendi re ju'agri
    let text = paragraphsPlain(PARAGRAPHS_NEAR + 1)
    await textWritten(text)
    let at_end = cstring(text).lengthUnits
    var breaks_plain = 0  # le klani be lo linji fanmo poi le cipra cu cipra le fanmo be ke'a
    for (name, at) in [("inside word", 2), ("after word", 3), ("at end of text", at_end)]:
      selected(at, at)
      await nextFrame()
      let top = caretTop() + scrolledAt()
      for (act, kind, data) in [("Enter", "insertParagraph", cstring(nil)),
          ("letter", "insertText", "m"), ("letter", "insertText", "i"),
          ("Enter", "insertParagraph", nil), ("Enter", "insertParagraph", nil),
          ("letter", "insertText", "u")]:
        let (at_before, top_before) = (caretOffset(), caretTop() + scrolledAt())
        workWatched()
        editor.inputted(cstring(kind), data)
        let made = workCounted()[2]
        expectThat made <= MADE_MOST, act & " " & name & " makes few elements in its own task; " &
            "got `" & $made & "`"
        expectThat caretOffset() == at_before + 1, act & " " & name &
            " moves caret one letter in its own task; got `" & $caretOffset() & "` after `" &
            $at_before & "`"
        let top_now = caretTop() + scrolledAt()
        expectThat (act != "Enter") or top_now > top_before + TOLERANCE_LINE,
            "Enter " & name & " moves caret one line down in its own task; got `" & $top_now &
            "` after `" & $top_before & "`"
      let caret_end = caretOffset()
      expectThat caretTop() + scrolledAt() > top, "caret stands under its first line"
      # le korbi poi cliva le valsi cu mulno ri gi'e pixra ri to `#1489D7` toi
      selected(0, 0)
      await nextFrame()
      await settled()
      # le papri cu pixra ro pagbu poi jibni le se viska po'o
      #   .i se ki'u bo le cipra cu tcidu ro stuzi poi se pixra ca le re nu tcidu
      let
        (places, plain) = (placesShown(), rangesPlain())
        starts = startsUnits() & @[current().text.lengthUnits]
      expectThat plain.allIt(it.b in starts), "range of each plain part after Enter " & name &
          " ends at start of next part; got `" & $plain & "`"
      breaks_plain += breaksPlain()
      drawn(cstring($current().text).toModel(true), none((int, int, bool)))
      await settled()
      let
        ranges = plain & rangesPlain()
        kept = [places, placesShown()].mapIt(it.filterIt((let place = it;
            not ranges.anyIt(place.offset in it))))
        amiss = kept[0].placesAmiss(kept[1])
      expectThat not ranges.anyIt(it.a < caret_end and it.b > at), "parts that Enter " & name &
          " changed are drawn in both readings; got plain ones at `" & $ranges & "`"
      expectThat kept[1].len > at_end div 3, "third of places at least stand in drawn text; got `" &
          $kept[1].len & "` of text of `" & $at_end & "` letters"
      expectThat amiss.len == 0, "text after Enter " & name & " lies as whole draw puts it; " &
          "got other places at `" & $amiss & "`"
    expectThat breaks_plain > 0, "some plain part holds break, so end of its range is tested"
  ended "Enter and first letter of new line show in their own task, make few elements, and text " &
      "then lies as whole draw puts it"

  # le papri cu jgari le linji pe le korbi po'o poi le nu jgari cu cfari ke'a to `#1489D5 c` toi
  #   .i pa fonxa .a pa voksa jitro cu ka'e muvdu le korbi secau lo nu danre .a lo nu pencu le papri
  block:
    let
      editor = DOCUMENT.getElementById("editor")
      text = paragraphsPlain(PARAGRAPHS_NEAR)
      at_end = cstring(text).lengthUnits
    await textWritten(text)
    selected(at_end, at_end)
    await nextFrame()
    editor.inputted("insertText", "k")
    await nextFrame()
    let was = scrolledAt()
    expectThat was > 0, "view stands at end of text"
    selected(0, 0)
    # le papri cu jundi le ni clani be le selci'a
    #   .i se ki'u bo le cipra cu galfi le ni clani be pa pagbu
    #   .i ku'i le ni clani be bu'u be pa pagbu poi na se pixra cu stodi va'o lo cenba be lo bartu
    #       pagbu
    #   .i se ki'u bo le cipra cu cipra ji'a lo du'u le selci'a cu clani binxo
    let
      units = editor.querySelectorAll(".unit")
      height_was = editor.offsetHeight.to(int)
    var height_most = 0
    units[units.length.to(int) - 1].style.height = cstring("400px")
    for _ in 0..<FRAMES_WIDTH:
      height_most = max(height_most, editor.offsetHeight.to(int))
      await nextFrame()
    expectThat height_most > height_was, "text grows, so page watches change of its height; got `" &
        $height_most & "` after `" & $height_was & "`"
    let now = scrolledAt()
    expectThat abs(now - was) < TOLERANCE_LINE, "view stays as caret moves with no key and text " &
        "changes its height; got `" & $now & "` after `" & $was & "`"
    await settled()
  ended "Hold of caret's line ends once caret moves with no key and no touch of page"

  # ro nu cenba le ni clani cu rapli rinka lo nu jgari le linji va'o lo nu le korbi cu stali
  #   .i ki'u bo le papri cu pixra pa pagbu po'o ca pa pixra
  block:
    let
      editor = DOCUMENT.getElementById("editor")
      text = paragraphsPlain(PARAGRAPHS_NEAR)
      at_end = cstring(text).lengthUnits
    await textWritten(text)
    selected(at_end, at_end)
    await nextFrame()
    editor.inputted("insertText", "k")
    await nextFrame()
    let
      top = caretTop()
      height_was = editor.offsetHeight.to(int)
      units = editor.querySelectorAll(".unit")
      unit = units[units.length.to(int) - 2]
    for height in [300, 500]:
      # le pagbu poi clani binxo cu gapru le korbi gi'e se viska
      unit.style.height = cstring($height & "px")
      await nextFrame()
      await nextFrame()
      expectThat editor.offsetHeight.to(int) > height_was, "text above caret grows; got `" &
          $editor.offsetHeight.to(int) & "` after `" & $height_was & "`"
      expectThat abs(caretTop() - top) < TOLERANCE_LINE, "line of caret stays where text above " &
          "it grows to `" & $height & "` px; got `" & $caretTop() & "` after `" & $top & "`"
    await settled()
  ended "Line of caret stays through each change of height above it, where caret stays"

  # pa nu cuxna cu galfi le pagbu poi vasru le se cuxna po'o
  #   .i ro valsi cu stali lo ka skari
  #   .i no da cu cenba ba le nu cuxna to `#1561` toi
  #   .i le se ciska cu cnita le mlana ca le vi cipra
  #   .i ki'u bo pa mlana poi katna le se ciska cu muvdu ro valsi to `suite_editor.nim` toi
  #   .i ro valsi poi se cuxna cu zvati le zunle xadba
  #   .i ki'u bo pa valsi poi cnita le mlana cu muvdu ji'a to `asided` .e `suite_editor.nim` toi
  block:
    DOCUMENT.getElementById("editor").chorded("w", cstring(SHORTCUTS[Action.Lines].code))
    var counts: array[2, seq[(string, seq[int])]]
    for size, count in [PARAGRAPHS_NEAR, PARAGRAPHS_FAR]:
      await textWritten(paragraphsPlain(count))
      let words = wordsIn(1).filterIt(it.getBoundingClientRect().right.to(float) <
          SHARE_CLEAR * editor.getBoundingClientRect().right.to(float))
      expectThat words.len >= LINES_LEAST, "paragraph holds words to choose; got `" & $words.len &
          "`"
      # pa valsi poi pu se kalri cu ponse le klesi `seen` ne'i ro pagbu gi'e na cenba ro roi
      for k in [words.len div 2, words.len div 3]: words[k].clicked
      DOCUMENT.getElementById("editor").keyed("Escape")
      await nextFrame()
      for (name, k) in [("first click", words.len div 2), ("next click", words.len div 3),
          ("Escape", -1)]:
        changesWatched()
        if k < 0: DOCUMENT.getElementById("editor").keyed("Escape") else: words[k].clicked
        expectThat faintShown() == 0, name & " leaves each word and label at full colour in its " &
            "own task; got `" & $faintShown() & "` faint"
        let changes = changesCounted()
        counts[size].add (name, changes)
        expectThat changes[0] > 0 and changes[1] == 1, name & " changes its own paragraph alone; " &
            "got changes and paragraphs `" & $changes & "`"
        for _ in 0..<FRAMES_AFTER: await nextFrame()
        expectThat changesCounted()[0] == 0, name & " ends in its own task: nothing moves later"
    expectThat counts[0] == counts[1], "choice does equal work in text of `" & $PARAGRAPHS_FAR &
        "` and of `" & $PARAGRAPHS_NEAR & "` paragraphs; got `" & $counts[1] & "` for `" &
        $counts[0] & "`"
    DOCUMENT.getElementById("editor").chorded("w", cstring(SHORTCUTS[Action.Lines].code))
  ended "Click changes look of its own paragraph alone, in its own task, and dims no word, " &
      "where text runs on behind sidebar"

  # le linji pe le korbi cu zvati le se viska ba ro batke
  #   .i ki'u bo le samtci cu rivbi le nu le papri cu ciska ta'i vo'a
  #   .i se ki'u bo le papri na muvdu le se viska ta'i vo'a
  block:
    await textWritten("coi")
    selected(3, 3)
    var (least, most) = (Inf, -Inf)
    template shownKept(act: string) =
      let top = caretTop()
      (least, most) = (min(least, top), max(most, top))
      expectThat top >= 0 and top + TOLERANCE_LINE < heightShown(), act &
          " leaves line of caret in view; got top `" & $top & "` in view of `" &
          $heightShown() & "`"
    for n in 0..<LINES_WRITTEN:
      editor.inputted("insertParagraph", nil)
      shownKept("Enter " & $n)
      for letter in LINE_WRITTEN: editor.inputted("insertText", cstring($letter))
      shownKept("line " & $n)
      await nextFrame()
      shownKept("frame after line " & $n)
    await settled()
    shownKept("draw of lines")
    expectThat scrolledAt() > heightShown() / 2, "lines reach past first view; got scroll `" &
        $scrolledAt() & "`"
    for n in 0..<LINES_WRITTEN:
      editor.keyed("ArrowUp")
      shownKept("arrow up " & $n)
    for n in 0..<LINES_WRITTEN:
      editor.keyed("ArrowDown")
      shownKept("arrow down " & $n)
    for key in ["Home", "End"]:
      editor.keyed(cstring(key), is_control = true)
      shownKept("Ctrl+" & key)
      await settled()
      shownKept("draw after Ctrl+" & key)
  ended "Line of caret stays in view through each key that writes or moves it"

  # pa pagbu poi darno le se viska cu ponse no linji
  #   .i ku'i le prenu cu ka'e ciska ne'i ri
  #   .i le papri cu basti le dacti be ri ca lo nu le se tcidu be ri cu klama
  #   .i le korbi cu nitcu lo nu stali le lerfu be vo'a to `#1561` toi
  #   .i ji'a pa korbi poi darno le krasi be le papri cu se cipra
  #   .i ki'u bo le papri na ka'e muvdu fi le gapru be le krasi be vo'a gi'e mipri pa srera
  block:
    let
      text_far = paragraphsPlain(PARAGRAPHS_FAR)
      text_above = text_far.split("\n\n")[0..PARAGRAPH_DEEP].join("\n\n")
    await textWritten(text_far)
    for at in [0, 3, cstring(text_above).len]:
      selected(at, at)
      scrolledTo(heightPage())
      await settled()
      expectThat not isCaretDrawn(), "paragraph of caret is plain while view is far"
      editor.inputted("insertText", " ")
      let top = caretTop()
      expectThat top >= 0 and top < heightShown(), "key brings line of caret to view; got top `" &
          $top & "`"
      await settled()
      expectThat caretOffset() == at + 1, "read of plain paragraph leaves caret on its letter; " &
          "got `" & $caretOffset() & "` for `" & $(at + 1) & "`"
      expectThat abs(caretTop() - top) < TOLERANCE_LINE, "read of plain paragraph moves line of " &
          "caret nowhere; got top `" & $caretTop() & "` after `" & $top & "`"
      expectThat isCaretDrawn(), "paragraph of caret is drawn once its read comes"
  ended "Key in plain paragraph far from view keeps caret on its letter and its line in view"

  # pa nu punji cu basti ro valsi pu lo nu le cnino selci'a cu se tcidu
  #   .i ro pu valsi cu ponse no lerfu ze'a ti
  #   .i le papri cu cmene ro linji ji'a va'o lo nu le ni ganra cu cenba ca ti
  block:
    let column = DOCUMENT.querySelector(".text")
    await textWritten(TEXT_REPLACED)
    selected(0, cstring(TEXT_REPLACED).lengthUnits)
    postsHeld()
    editor.inputted("insertFromPaste", TEXT_PASTED)
    for width in WIDTHS_COLUMN:
      column.style.maxWidth = cstring(width)
      for _ in 0..<FRAMES_WIDTH: await nextFrame()
    expectThat isAsking(), "read of pasted text waits as width changes"
    postsLet()
    await settled()
    let labels = labelsShown()
    await textWritten(TEXT_PASTED)
    expectThat labels.len > 0 and labels == labelsShown(), "labels of pasted text come after its " &
        "read, as whole draw gives them; got `" & $labels & "` for `" & $labelsShown() & "`"
  ended "Change of width between paste and its read throws no error, and labels come after it"

  # le tricu cu jarco pa jufra ca ro temci
  #   .i pa nu tcidu cu denpa ze'a lo nu le papri cu ponse no linji pe le cnino selci'a
  #   .i ji'a zo ni'o cu pagbu no linji gi'e krasi le mupli
  block:
    let toggle = DOCUMENT.getElementById("show-structure")
    discard toggle.click()
    await textWritten(TEXT_REPLACED)
    selected(0, 0)
    await nextFrame()
    let boxes_old = boxesShown()
    expectThat boxes_old.len > 0, "structure shows first sentence of text"
    postsHeld()
    editorBlurred()
    discard sampleNamed(NAME_SHORT).click()
    for _ in 0..<FRAMES_WIDTH:
      expectThat boxesShown() == boxes_old, "structure keeps its sentence while sample waits " &
          "for its read; got `" & $boxesShown() & "`"
      expectThat isInert("#view-boxes") and isInert("#trail"), "sentence of old text takes no click"
      await nextFrame()
    postsLet()
    await settled()
    expectThat boxesShown().len > 0 and boxesShown() != boxes_old, "structure shows sentence of " &
        "sample once its read comes, where first word is in no bar; got `" & $boxesShown() & "`"
    expectThat not isInert("#view-boxes") and not isInert("#trail"),
        "sentence of sample takes click"
    discard toggle.click()
    await nextFrame()
  ended "Structure view shows one sentence through pick of sample, and through word of no bar"

  # le tricu cu tcidu le linji be pa jufra po'o
  block:
    let toggle = DOCUMENT.getElementById("show-structure")
    discard toggle.click()
    var counts: array[2, int]
    for size, count in [PARAGRAPHS_NEAR, PARAGRAPHS_FAR]:
      await textWritten(paragraphsPlain(count))
      indexesWatched()
      selected(LENGTHS_LONG.a div 2, LENGTHS_LONG.a div 2)
      for _ in 0..<FRAMES_WIDTH: await nextFrame()
      counts[size] = indexesCounted()
      expectThat boxesShown().len > 0, "structure shows sentence of caret"
    expectThat float(counts[1]) <= INDEXES_GROWTH_MOST * float(counts[0]), "structure of one " &
        "sentence checks as many indexes in text of `" & $PARAGRAPHS_FAR & "` paragraphs as in " &
        "text of `" & $PARAGRAPHS_NEAR & "`; got `" & $counts[1] & "` for `" & $counts[0] & "`"
    discard toggle.click()
    await nextFrame()
  ended "Structure view reads parts of its one sentence alone"

  # le lerfu cu se pixra pu lo nu le papri cu sisku
  #   .i ku'i `Enter` cu zukte pa da poi mapti ro lerfu poi pu se ciska
  block:
    let
      opener = DOCUMENT.getElementById("palette-open")
      input = DOCUMENT.getElementById("palette-input")
      back = DOCUMENT.getElementById("palette-back")
      glosses = DOCUMENT.getElementById("show-english")
    discard opener.click()
    await nextFrame()
    let rows_rest = rowsListed()
    for query in ["k", "kl", "kla"]:
      input.lettered(cstring(query))
      expectThat rowsListed() == rows_rest, "task of letter finds no word, so letter paints first"
    for _ in 0..<FRAMES_SOUGHT: await nextFrame()
    expectThat rowsListed().len > 0 and rowsListed() != rows_rest, "words of last letter come " &
        "after it paints; got `" & $rowsListed().len & "` rows"
    let was_checked = glosses.checked.to(bool)
    input.lettered(cstring(QUERY_GLOSSES))
    input.keyed("Enter")
    expectThat back.hidden.to(bool) and glosses.checked.to(bool) != was_checked, "Enter right " &
        "after letters acts on first row of those letters"
    discard opener.click()
    input.lettered(cstring(QUERY_GLOSSES))
    input.keyed("Enter")
    expectThat glosses.checked.to(bool) == was_checked, "second Enter turns glosses back"
    discard opener.click()
    input.lettered("kla")
    input.keyed("Escape")
    for _ in 0..<FRAMES_SOUGHT: await nextFrame()
    expectThat back.hidden.to(bool) and rowsListed() == rows_rest, "closed menu finds no word"
    # le papri cu tcidu le vreji ca lo nu le liste cu kalri po'o
    #   .i ki'u bo pa vreji cu ka'e barda
    recordsPut(TEXTS_STORED)
    discard opener.click()
    recordsWatched()
    input.lettered("klam")
    soughtNow()
    let (reads, rows) = (recordsCounted(), rowsListed().len)
    expectThat rows > 0 and reads == 0, "letter of search reads no kept text; got `" & $reads &
        "`"
    input.keyed("Escape")
    forgotten()
  ended "Letter of search paints before its words come, and Enter acts on letters typed so far"

  # le liste be lo se zukte cu kalri pu lo nu le papri cu pixra pa se tcidu to `#1489` toi
  #   .i ca lo nu pa valsi ca'o se ciska ku le gunka cu tcidu pa selci'a poi zmadu pa kunti lerfu
  #   .i le se tcidu be ri cu na se pixra va'o lo nu no kunti lerfu cu se ciska
  #   .i ki'u bo pa se tcidu pe pa drata selci'a cu pixra ro ju'agri za'u re'u
  block:
    let
      editor = DOCUMENT.getElementById("editor")
      back = DOCUMENT.getElementById("palette-back")
      input = DOCUMENT.getElementById("palette-input")
    # `Alt+N` cu pixra pu lo nu le valsi cu mulno
    #   .i le gunka poi denpa pa notci cu dunda le pamoi pagbu po'o
    #   .i se ki'u bo le papri cu cpacu lo drata pagbu be pa drata selci'a ba lo nu danre
    #   .i ku'i ro ju'agri cu cnino le gunka ki'u lo nu ri dunda ro pu se tcidu ne'i pa pagbu
    #   .i ji'a ro ju'agri cu cnino le papri ki'u lo nu ri cpedu lo ju'agri poi na se tcidu po'o
    for act in ["menu", "arrow", "next problem", "next problem while worker reads"]:
      let
        is_held = act == "next problem while worker reads"
        text = paragraphsPlain(PARAGRAPHS_FAR)
        # `Alt+N` cu klama pa drata pagbu ji'a
        units_most = if act in ["menu", "arrow"]: UNITS_KEY_MOST else: UNITS_KEY_MOST + 1
      # le gunka cu denpa pa notci ba le pamoi pagbu be le se spuda
      #   .i se ki'u bo pa selci'a poi zmadu pa pagbu cu na mulno secau lo notci to `IX.12` toi
      let held = WORDS_HELD.mapIt(text.replace("\n\n", " " & it & "\n\n")).join("\n\n")
      if is_held:
        drawn(Model(text: cstring(held), is_moved: true, is_placed: true),
            none((int, int, bool)))
        scrolledTo(0)
        editor.focused
      else: await textWritten(text)
      selected(1, 1)
      await nextFrame()
      editor.inputted("insertText", "k")
      if is_held: postsHeld()
      for _ in 0..<FRAMES_AFTER: await nextFrame()
      if is_held:
        expectThat current().text.lengthUnits - LENGTHS_LONG.b > LENGTH_PART_MOST, "text passes " &
            "one part of answer; got `" & $current().text.lengthUnits & "` letters"
        expectThat isAsking(), "worker still reads as key comes"
      unitsHeld()
      changesWatched()
      if act == "menu": editor.keyed("/")
      elif act == "arrow": editor.keyed("ArrowRight")
      else: editor.chorded("n", "KeyN")
      let changes = changesCounted()
      if is_held: postsLet()
      expectThat (act != "menu") or not back.hidden.to(bool), "key opens menu right after letter"
      expectThat changes[1] <= units_most, act & " right after letter changes few parts of " &
          "text in its own task; got `" & $changes[1] & "`"
      await settled()
      # le papri cu basti ro pagbu be lo ju'agri poi na pu se tcidu ca lo nu le se tcidu cu klama
      if not is_held:
        expectThat unitsLost() <= UNITS_LETTER_MOST, act & " right after letter leaves each " &
            "other paragraph in place; got `" & $unitsLost() & "` lost"
      if not back.hidden.to(bool): input.keyed("Escape")
      # le papri cu pixra ro pagbu pu ro nu tcidu
      #   .i ki'u bo pa pagbu poi zvati le korbi be le se viska cu ka'e se pixra ca pa nu tcidu po'o
      loadedAll()
      let (places, labels) = (placesShown(), labelsShown())
      drawn(cstring($current().text).toModel(true), none((int, int, bool)))
      loadedAll()
      # pa girzu poi darno le se viska cu ponse pa ni clani poi na se merli
      #   .i se ki'u bo le cipra cu karbi le pamoi fukpi po'o noi vasru le re pagbu poi cenba
      let amiss = places.placesAmiss(placesShown()).filterIt(it < cstring(text).lengthUnits)
      expectThat amiss.len == 0, "text after " & act & " right after letter lies as whole draw " &
          "puts it; got other places at `" & $amiss & "`"
      expectThat labels == labelsShown(), "labels after " & act & " right after letter are those " &
          "of whole draw; got `" & $labels & "` for `" & $labelsShown() & "`"
  ended "Menu, arrow and next problem right after letter draw no reading of other text, and " &
      "touch no other part"

  # le papri cu pixra le se tcidu poi denpa pu lo nu xruti le korbi
  #   .i ki'u bo pa karda cu cmene pa valsi ta'i le stuna'u be ri ne'i le pu se tcidu
  block:
    let
      editor = DOCUMENT.getElementById("editor")
      back = DOCUMENT.getElementById("palette-back")
      input = DOCUMENT.getElementById("palette-input")
      at_end = cstring(TEXT_CARD).lengthUnits
    for (act, word, typed, closing, text) in [
        ("Escape after new word", 0, " b", "Escape", TEXT_CARD & " b"),
        ("sign typed twice after new word", 0, " b", "/", TEXT_CARD & " b/"),
        ("Escape after all text went", 3, "", "Escape", "")]:
      await textWritten(TEXT_CARD)
      wordsIn(0)[word].clicked
      for _ in 0..<FRAMES_WIDTH: await nextFrame()
      expectThat not DOCUMENT.querySelector("#lesson .card").isNull, "card is open"
      postsHeld()
      selected(if typed == "": 0 else: at_end, at_end)
      await nextFrame()
      if typed == "": editor.inputted("deleteContentBackward", nil)
      for letter in typed:
        editor.inputted("insertText", cstring($letter))
        await nextFrame()
      editor.keyed("/")
      await nextFrame()
      expectThat not back.hidden.to(bool), "menu opens while reading waits"
      input.keyed(cstring(closing))
      let now = $current().text
      # le bavla'i lerfu cu jarco le stuzi be le korbi ji'a va'o lo nu le selci'a cu kunti
      editor.inputted("insertText", "a")
      postsLet()
      await settled()
      expectThat back.hidden.to(bool) and now == text and $current().text == text & "a",
          act & " leaves text and caret where writer had them; got `" & now & "`, and `" &
          $current().text & "` after next letter"
  ended "Menu that closes before its reading comes puts caret back at its place, with card open"

  # le batke pe lo kunti lerfu cu fukpi le se tcidu be le ju'agri be ri po'o to `VII.1` toi
  #   .i pa nu fukpi ro valsi pe le mulno selci'a cu temci gi'e banro ta'i le selci'a
  block:
    let editor = DOCUMENT.getElementById("editor")
    await textWritten(paragraphsPlain(PARAGRAPHS_NEAR))
    selected(1, 1)
    await nextFrame()
    # le gunka cu tcidu le selci'a pu lo nu ciska le kunti lerfu
    #   .i le nu danre cu fukpi no se tcidu
    #   .i ba bo le papri cu punji le se tcidu to `aheadLater` toi
    editor.inputted("insertText", "k")
    for _ in 0..<WAIT_MOST:
      if not isWaiting(): break
      await nextFrame()
    expectThat not isAsking(), "worker read text before space"
    readingsWatched(current().words.len div 2)
    editor.inputted("insertText", " ")
    let copies_key = readingsNow()
    await settled()
    let copies = readingsCounted()
    # pa nu fukpi ro valsi cu se kancu ji'a to `current` cu fukpi ri toi
    #   .i se ki'u bo pa nu kancu poi facki no da cu na cumki le nu cipra
    readingsWatched(current().words.len div 2)
    var copy = current().words
    copy.setLen(copy.len - 1)
    let copies_known = readingsCounted()
    expectThat copies_key == 0, "task of space copies no words of whole text; got `" &
        $copies_key & "` copies"
    expectThat copies == 0, "space after word copies words of its own paragraph alone, and " &
        "never all words of text; got `" & $copies & "` copies"
    expectThat copies_known > 0, "watch counts copy of all words of text"
  ended "Space after word copies no words of whole text, in its own task or later"

  # le liste cu ralte ro linji va'o lo nu no da pe ri cu cenba
  #   .i ku'i pa nu sisku .a pa cnino bangu .a pa cnino se ciska cu cupra lo cnino linji
  block:
    let
      editor = DOCUMENT.getElementById("editor")
      input = DOCUMENT.getElementById("palette-input")
      texts = DOCUMENT.getElementById("texts")
    forgotten()
    recordsPut(TEXTS_FEW)
    await textWritten(TEXT_PASTED)
    editor.keyed("/")
    let (rows, count) = (rowsListed(), texts.childElementCount.to(int))
    rowsHeld()
    input.keyed("Escape")
    editor.keyed("/")
    expectThat rows.len > 0 and rowsLost() == 0 and rowsListed() == rows, "second opening of " &
        "menu keeps each row and each text; got `" & $rowsLost() & "` lost"
    input.lettered("kla")
    soughtNow()
    expectThat rowsListed() != rows, "search shows rows of its own"
    input.keyed("Escape")
    editor.keyed("/")
    expectThat rowsListed() == rows, "opening after search shows rows at rest"
    discard DOCUMENT.querySelector("[data-language=\"jbo\"]").click()
    let rows_lojban = rowsListed()
    expectThat rows_lojban.len == rows.len and rows_lojban != rows, "open menu shows its rows in " &
        "language that person picks there; got `" & $rows_lojban & "`"
    input.keyed("Escape")
    editor.keyed("/")
    expectThat rowsListed() == rows_lojban, "opening after change of language shows rows in that " &
        "language"
    discard DOCUMENT.querySelector("[data-language=\"en\"]").click()
    input.keyed("Escape")
    # pa linji cu cenba va'o lo nu le se zukte be ri cu cenba
    editor.keyed("/")
    let at_switch = rows.mapIt($it).mapIt(it.endsWith(STATE_OFF)).find(true)
    expectThat at_switch >= 0, "some row at rest shows that its switch is off"
    for state in [STATE_ON, STATE_OFF]:
      discard DOCUMENT.querySelectorAll("#palette-list [role=option]")[at_switch].click()
      editor.keyed("/")
      expectThat ($rowsListed()[at_switch]).endsWith(state), "row shows state `" & state &
          "` of its switch; got `" & $rowsListed()[at_switch] & "`"
    input.keyed("Escape")
    recordsPut(TEXTS_FEW + 1)
    editor.keyed("/")
    expectThat rowsListed() == rows and texts.childElementCount.to(int) == count + 1,
        "opening shows text that other page kept meanwhile; got `" &
        $texts.childElementCount.to(int) & "` for `" & $count & "`"
    input.keyed("Escape")
    # pa drata papri cu ka'e basti pa vreji ca lo nu ri cu ponse pa batke ne'i le liste
    #   .i pa batke poi le pamoi linji be ke'a na cenba cu stali gi'e kalri le cnino selci'a
    let button = cstring("[data-text=\"ricysoho-text-1\"]")
    for text in ["mi klama 1\nni'o cnino", "do cadzu"]:
      recordPut(1, cstring(text))
      editor.keyed("/")
      expectThat $DOCUMENT.querySelector(button).textContent.to(cstring) == text.splitLines[0],
          "button shows first line of its text now; got `" &
          $DOCUMENT.querySelector(button).textContent.to(cstring) & "`"
      discard DOCUMENT.querySelector(button).click()
      expectThat $current().text == text, "button opens text as it is now; got `" &
          $current().text & "`"
      await settled()
      editor.keyed("/")
      let pressed = DOCUMENT.querySelectorAll("#texts [aria-pressed=\"true\"]")
      expectThat pressed.length.to(int) == 1 and
          pressed[0].getAttribute("data-text").to(cstring) == "ricysoho-text-1",
          "button of open text alone is pressed"
      input.keyed("Escape")
    forgotten()
  ended "Menu opened again builds no row and no text again, unless one of them changed"

  # pa kancu cu rinka lo nu le samtci cu cadzu ro dacti pe le papri ca ro nu le liste cu kalri
  #   .i ji'a pa `details` poi ganlo gi'e ralte le tarmi be le se vasru be vo'a cu go'i
  #   .i no cipra ne'i le papri cu ka'e merli le temci be le nu cadzu
  block:
    await textWritten(TEXT_PASTED)
    let words = wordsIn(0)
    words[0].clicked
    for _ in 0..<FRAMES_WIDTH: await nextFrame()
    expectThat DOCUMENT.querySelectorAll("details").length.to(int) > 1, "card has fold of its own"
    expectThat countersFound().len == 0, "no part of page has list counter, since each one makes " &
        "menu walk whole text; got `" & $countersFound() & "`"
    expectThat foldsHeavy().len == 0, "closed fold leaves layout; got `" & $foldsHeavy() & "`"
  ended "Folds of page cost no walk of whole text as menu opens and closes"

  reportEnd(if countFailures() > 0: 1 else: 0)


# le cipra cu fasnu ne'i le papri
if DOCUMENT.jsTypeOf != "undefined":
  initReporter()
  discard runSuite()
