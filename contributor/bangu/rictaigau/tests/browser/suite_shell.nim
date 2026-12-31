## cipra le calku be le papri pe lo nu ciska ne'i `Chromium` to `#1561` toi
##   .i le calku cu vasru pa linji poi gapru le selci'a zi'e poi mipri vo'a ca lo nu ciska
##   .i ji'a le calku cu vasru pa liste poi pa batke cu kalri ke'a
##   .i ji'a le papri cu ralte ro se ciska be le prenu
##   .i le cipra cu punji re selci'a ne'i le samtci pu lo nu le papri cu cfari
##   .i ro cipra cu rinka lo nu fasnu poi lo jbobatke .a le pevycpu cu rinka ke'a

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, math, options, sequtils, strutils]

from ricysoho/samples import TEXT_TALE

import ../../src/browser/text_layers
from ../../src/browser/kept import Kept, keptAll
from ../../src/browser/opening import LENGTH_OPENED, plain
import ./[report, samples]


const  # lo stodi pe le cipra
  WAIT_MOST = 1_200  ## le traji klani be lo pixra poi pa cipra cu denpa ke'a
  FRAMES_STILL = 6  ## le klani be lo pixra poi cenba no da pu lo nu le cipra cu tcidu
  PREFIX_TEXTS = "ricysoho-text-"  ## le krasi be le cmene be ro vreji poi ralte pa se ciska
  TEXT_FIRST = "mi klama le zarci"  ## le romoi se ciska be le prenu
  TEXT_SECOND = "coi rodo"  ## le pu se ciska be le prenu
  TEXT_OTHER = "mi citka"  ## le se ciska pe pa drata papri
  CARET_LEFT = 3  ## le stuzi be le korbi ca lo nu le prenu cu cliva
  CARET_FIRST = 8  ## le stuzi be le korbi pe le romoi se ciska
  TEXTS_WRITTEN = 24  ## le klani be lo selci'a poi le cipra cu ciska ke'a
  TEXTS_LEAST = 20  ## le traji cmalu klani be lo selci'a poi le papri cu ralte ke'a
  SENTENCES_LONG = 40  ## le klani be lo jufra poi le se viska na vasru ro ke'a
  TEXT_GROWN = "coi la .alis. .i lo melbi zdani poi mi viska ke'a cu barda"
    ## pa ju'agri poi lo linji pe ke'a cu zenba le ni clani be ke'a
  PARAGRAPHS_LONG = 60  ## le klani be lo ju'agri poi le se viska na vasru ro ke'a
  PARAGRAPHS_VARIED = 16  ## le klani be lo ju'agri poi le klani be lo jufra pe ke'a cu cenba
  SENTENCES_VARIED = 3  ## le traji cmalu klani be lo jufra poi krefu ne'i pa ju'agri pe ri
  PARAGRAPHS_TYPED = 8  ## le klani be lo ju'agri poi klama ta'i pa nu ciska
  SENTENCES_FAR = [80, 320]
    ## le klani be lo jufra ne'i pa ju'agri poi le romoi be ke'a cu darno
    ##   .i le girzu poi vasru le pamoi cu jibni va'o le pamoi klani gi'e darno va'o le remoi
  TEXT_MARKED = "mi <b>klama</b> &amp; do"  ## pa selci'a poi vasru lo sinxa pe `HTML`
  WORD_LONG = "tarci".repeat(40)  ## pa valsi poi zmadu ro linji lo ka clani
  TEXTS_OPENED = [TEXT_TALE, "\n\nmi klama\n\n\ndo klama\n\n\n\nti\n",
      "mi " & WORD_LONG & " do klama",
      "  mi" & " ".repeat(90) & "klama\tle zarci" & " ".repeat(70) & "do",
      "ко'а клама 🙂 " & "ле зарджи ".repeat(9)]
    ## ro selci'a poi le pamoi pixra cu muvdu no valsi pe ke'a
    ##   .i ri vasru lo kunti linji .e pa clani valsi .e so'i kunti lerfu .e lo drata lerfu
  LINES_READ = 80  ## le klani be lo linji be pa selci'a poi zmadu le se viska
  SENTENCE_LONG = "mi klama le zarci poi barda gi'e melbi"  ## pa jufra poi clani re linji
  LETTERS_GONE = 100  ## le klani be lo lerfu poi pa nu vimcu ne'i pa ju'agri cu vimcu ke'a
  WIDTH_PHONE = cstring("340px")  ## le ni ganra be le se ciska bu'u pa fonxa
  WIDTH_MENU = cstring("260px")  ## le ni ganra be le liste ne'i pa fonxa poi cmalu traji
  HEIGHT_OPENED = 600.0  ## le ni clani be le pagbu be le se ciska be'o poi le cipra cu tcidu ke'a
  WORDS_OPENED_LEAST = 150
    ## le traji cmalu klani be lo valsi poi le cipra cu tcidu to `IX.3` toi
    ##   .i ri kancu ro valsi pe ro cmima be `TEXTS_OPENED` ca ro ni ganra
  FRAMES_CHOICE = 3  ## le klani be lo pixra poi pa cnino cuxna cu lidne pa nu vimcu ta'i ke'a
  FRAMES_JUMP = 30  ## le traji cmalu klani be lo pixra poi le cipra cu tcidu ba lo nu klama
  FRAMES_FACES = 4  ## le klani be lo pixra poi le papri cu punji lo cmene ca ke'a
  NAME_REPOSITORY = cstring("Delegations")  ## le cmene be le papri pe le sorcu ne'i le pluta
  PATH_SHOWN = cstring("Delegations › Bangu")  ## le pluta poi zvati le gapru be le cmene
  HEIGHT_PATH = 30.0  ## le traji ni clani be le pluta to `px` toi
  HEIGHT_SCROLLED = cstring("300vh")  ## le ni clani be pa papri poi ka'e muvdu
  PAGE_REPOSITORY = cstring("https://claude.ai/artifact/6GF2uGVac5PPzAhY5Cnf1c")
    ## le judri be le papri poi jarco ro papri pe le sorcu to `#2008` toi
  FRAMES_FACES_IDLE = 120
    ## le traji klani be lo pixra poi le cipra cu denpa lo nu ro tadji be lo lerfu cu klama ca ke'a
  HEIGHT_LINE = 48.0  ## le traji ni clani be le linji poi gapru le selci'a to `px` toi
  WIDTH_WIDE = 760.0  ## le ni ganra poi lo zmadu be ri cu na cmalu skami to `px` toi


let
  DOCUMENT {.nodecl, importc: "document".}: JsObject

proc nextFrame(): Future[void] {.importjs:
  "new Promise(function(resolve) { requestAnimationFrame(function() { resolve(); }); })".}
  ## dunda pa nupre be le bavla'i nu pixra
proc nextTask(): Future[void] {.importjs:
  "new Promise(function(resolve) { setTimeout(function() { resolve(); }, 0); })".}
  ## dunda pa nupre be le bavla'i gunka
proc sized(node: JsObject, handler: proc()): JsObject {.importjs: "(function(n, h) { " &
  "var o = new ResizeObserver(function() { h(); }); o.observe(n); return o; })(#, #)".}
  ## gunka `handler` ca lo nu le ni clani be `node` cu cenba gi'e dunda le jitro
  ##   .i ri gunka ba le jitro pe le papri
  ##   .i ji'a ri gunka pu lo nu le skami cu jarco le pixra
proc facesReady(): Future[void] {.importjs: "document.fonts.ready.then(function() {})".}
  ## dunda pa nupre be lo nu le papri cu cpacu ro tadji be lo lerfu
proc fillsPlaced(): cstring {.importjs: "(Array.from(document.querySelectorAll(" &
  "'.editor .host > .fill'), function(f) { var r = f.getBoundingClientRect(); " &
  "return Math.round(r.left) + '+' + Math.round(r.width); }).join(' '))".}
  ## le zunle .e le ni ganra be ro linji poi cmene cu lidne ke'a ta'i `px`
proc forgotten() {.importjs: "(function() { try { localStorage.clear(); } catch (e) {} })()".}
  ## vimcu ro da poi le papri pu ralte ke'a
proc facesLeft(): cstring {.importjs: "Array.from(document.fonts).filter(function(f) { " &
  "return f.status !== 'loaded'; }).map(function(f) { return f.family + ' ' + f.weight; })" &
  ".join(', ')".}
  ## ro tadji be lo lerfu poi le samtci na cpacu ke'a
proc focused(node: JsObject) {.importjs: "#.focus()".}
  ## punji le cuxna ne'i le dacti
proc stored(key: cstring, time, caret: int, text: cstring) {.importjs:
  "(function(k, m, c, t) { localStorage.setItem(k, m + ' ' + c + ' ' + t); })(#, #, #, #)".}
  ## punji pa se ciska ne'i pa vreji pe le samtci
proc textsKept(prefix: cstring): seq[cstring] {.importjs: "(function(p) { " &
  "return Object.keys(localStorage).filter(function(k) { return k.indexOf(p) === 0; })" &
  ".map(function(k) { return /^(\\d+) \\d+ ([^]*)/.exec(localStorage.getItem(k)); })" &
  ".sort(function(a, b) { return b[1] - a[1]; }).map(function(m) { return m[2]; }); })(#)".}
  ## ro selci'a poi le samtci cu ralte ke'a
  ##   .i le romoi se cenba cu pamoi
proc keyNewest(prefix: cstring): cstring {.importjs: "(function(p) { " &
  "return Object.keys(localStorage).filter(function(k) { return k.indexOf(p) === 0; })" &
  ".sort(function(a, b) { return parseInt(localStorage.getItem(b)) - " &
  "parseInt(localStorage.getItem(a)); })[0]; })(#)".}
  ## le cmene be le vreji poi romoi se cenba
proc caretKept(prefix: cstring): int {.importjs: "(function(p) { " &
  "return Object.keys(localStorage).filter(function(k) { return k.indexOf(p) === 0; })" &
  ".map(function(k) { return localStorage.getItem(k).split(' ').map(Number); })" &
  ".sort(function(a, b) { return b[0] - a[0]; })[0][1]; })(#)".}
  ## le stuzi be le korbi ne'i le vreji poi romoi se cenba
proc storageShut(is_shut: bool) {.importjs: "(function(s) { " &
  "var w = window.storageHeld = window.storageHeld || Storage.prototype.setItem; " &
  "Storage.prototype.setItem = s ? function() { throw new Error('full'); } : w; })(#)".}
  ## rinka lo nu le samtci na curmi lo nu ralte pa da
proc storageGone(is_gone: bool) {.importjs: "(function(g) { if (!g) { " &
  "delete window.localStorage; Object.defineProperty(window, 'localStorage', window.storageWas); " &
  "return; } window.storageWas = Object.getOwnPropertyDescriptor(window, 'localStorage'); " &
  "Object.defineProperty(window, 'localStorage', { configurable: true, " &
  "get: function() { throw new Error('shut'); } }); })(#)".}
  ## rinka lo nu le samtci na curmi lo nu tcidu pa vreji
proc departed() {.importjs: "window.dispatchEvent(new Event('pagehide'))".}
  ## rinka pa nu cliva le papri
proc inputted(editor: JsObject, kind, text: cstring) {.importjs:
  "#.dispatchEvent(new InputEvent('beforeinput', " &
  "{ inputType: #, data: #, bubbles: true, cancelable: true }))".}
  ## rinka pa nu ciska ta'i lo nu fasnu poi lo jbobatke cu rinka ke'a
proc keyed(node: JsObject, key: cstring) {.importjs: "(function(n, k) { " &
  "var e = new KeyboardEvent('keydown', { key: k, bubbles: true, cancelable: true }); " &
  "n.dispatchEvent(e); })(#, #)".}
  ## rinka pa nu danre pa batke
proc lettered(input: JsObject, text: cstring) {.importjs: "(function(n, t) { n.value = t; " &
  "n.dispatchEvent(new Event('input', { bubbles: true })); })(#, #)".}
  ## ciska le se sisku
proc pointed(kinds: openArray[cstring], node: JsObject, x, y: float) {.importjs:
  "(function(l, n, x, y) { l.forEach(function(t) { n.dispatchEvent(new PointerEvent(t, " &
  "{ pointerType: 'mouse', bubbles: true, cancelable: true, clientX: x, clientY: y, " &
  "screenX: x, screenY: y })); }); })(#, #, #, #)".}
  ## rinka ro nu fasnu poi le pevycpu cu rinka ke'a bu'u pa stuzi
proc unitsOn(): int {.importjs:
  "(document.querySelectorAll('.editor .unit:not(.off)').length)".}
  ## le klani be lo pagbu poi se pixra
proc unitsPlain(): int {.importjs: "(Array.from(document.querySelectorAll(" &
  "'.editor .unit.off')).filter(function(n) { var r = n.getBoundingClientRect(); " &
  "return r.bottom > 0 && r.top < innerHeight; }).length)".}
  ## le klani be lo pagbu poi se viska gi'e na se pixra
proc unitsBeyond(): int {.importjs: "(Array.from(document.querySelectorAll(" &
  "'.editor .unit:not(.off)')).filter(function(n) { var r = n.getBoundingClientRect(); " &
  "return r.bottom <= 0 || r.top >= innerHeight; }).length)".}
  ## le klani be lo pagbu poi se pixra gi'e na se viska
proc unitsApart(): int {.importjs: "(function() { " &
  "var all = Array.from(document.querySelectorAll('.editor .unit')).filter(function(n) { " &
  "var r = n.getBoundingClientRect(); return r.bottom > 0 && r.top < innerHeight; }); " &
  "var k = all.length - 1; while (k >= 0 && !all[k].classList.contains('off')) k--; " &
  "return all.slice(0, k + 1).filter(function(n) { return !n.classList.contains('off'); " &
  "}).length; })()".}
  ## le klani be lo pagbu poi se viska gi'e se pixra zi'e poi pa pagbu poi na se pixra cu sepli ke'a
  ##     le fanmo be le selci'a
proc textAfter(): cstring {.importjs: "(function() { var s = getSelection(); " &
  "return s.focusNode.textContent.slice(s.focusOffset); })()".}
  ## ro lerfu poi bavla'i le korbi ne'i le stuzi be ri
proc composed(editor: JsObject, kind: cstring) {.importjs:
  "#.dispatchEvent(new CompositionEvent(#, { bubbles: true }))".}
  ## rinka pa nu cfari ja fanmo lo nu jorne lo lerfu
proc composedLetters(text: cstring) {.importjs: "(function(t) { " &
  "var n = getSelection().focusNode; " &
  "if (n.nodeType === 1) n = n.appendChild(document.createTextNode('')); n.appendData(t); " &
  "getSelection().collapse(n, n.length); })(#)".}
  ## jmina `text` le dacti poi le korbi cu zvati ke'a ta'i le skami ca lo nu lo lerfu cu ca'o jorne
proc textUnit(): cstring {.importjs: "(function() { var n = getSelection().focusNode; " &
  "var u = n && (n.nodeType === 1 ? n : n.parentElement).closest('.unit'); " &
  "return u ? u.textContent : ''; })()".}
  ## le selci'a be le pagbu poi le korbi cu zvati ke'a .a lo kunti selci'a
proc isUnitPlain(): bool {.importjs: "(function() { var n = getSelection().focusNode; " &
  "var u = n && (n.nodeType === 1 ? n : n.parentElement).closest('.unit'); " &
  "return !!u && u.classList.contains('off'); })()".}
  ## jdice lo du'u le pagbu poi le korbi cu zvati ke'a cu na se pixra
proc caretOffset(): int {.importjs: "(function() { var s = getSelection(); " &
  "if (!s.rangeCount || !document.getElementById('editor').contains(s.focusNode)) return -1; " &
  "var h = s.focusNode.nodeType === 3 ? s.focusNode.parentElement : s.focusNode; " &
  "h = h.closest('[data-s]'); if (!h) return -1; " &
  "var u = h.closest('.unit'); " &
  "return u.view.s + u.start + (+h.dataset.s) + s.focusOffset; })()".}
  ## le stuzi be le korbi ne'i le selci'a .a li -1
proc keyedControl(node: JsObject, key: cstring) {.importjs: "(function(n, k) { " &
  "var e = new KeyboardEvent('keydown', { key: k, ctrlKey: true, bubbles: true, " &
  "cancelable: true }); n.dispatchEvent(e); })(#, #)".}
  ## rinka pa nu danre `Ctrl` .e pa batke
proc isLineStart(): bool {.importjs: "(function() { var s = getSelection(), n = s.focusNode, " &
  "a = s.focusOffset, r = document.createRange(); var top = function(k) { r.setStart(n, k); " &
  "r.setEnd(n, k + 1); return r.getBoundingClientRect().top; }; " &
  "return a === 0 || top(a) > top(a - 1) + 1; })()".}
  ## jdice lo du'u le korbi cu zvati le krasi be pa linji poi le samtci cu katna ke'a
proc caretBottom(): float {.importjs: "(function() { var s = getSelection(), n = s.focusNode; " &
  "var l = s.getRangeAt(0).getClientRects(), r = l[l.length - 1]; if (!r || !r.height) " &
  "r = (n.nodeType === 3 ? n.parentElement : n).getBoundingClientRect(); " &
  "return r.bottom; })()".}
  ## le dizlo be le linji pe le korbi ne'i le se viska
proc widthShown(): float {.importjs: "(window.innerWidth)".}
  ## le ni ganra be le se viska
proc windowLowered(height: float) {.importjs: "(function(h) { " &
  "window.heightFree = Object.getOwnPropertyDescriptor(window, 'innerHeight'); " &
  "Object.defineProperty(window, 'innerHeight', { configurable: true, value: h }); })(#)".}
  ## le papri cu tcidu pa cmalu ni clani be le se viska
  ##   .i ki'u bo pa papri na ka'e cenba le ni clani be le canko be vo'a
proc windowRaised() {.importjs: "(function() { " &
  "Object.defineProperty(window, 'innerHeight', window.heightFree); " &
  "window.dispatchEvent(new Event('resize')); })()".}
  ## le papri cu tcidu za'u re'u le ni clani be le se viska gi'e se cusku lo du'u ri cenba
proc heightShown(): float {.importjs: "(window.innerHeight)".}
  ## le ni clani be le se viska
proc countWorks(): int
    {.importjs: "(JSON.parse(document.getElementById('works').textContent).length)".}
  ## le klani be ro selfi'i poi le zbasu cu punji ke'a le papri to `#1382D7` toi
proc scrolledAt(): float {.importjs: "(window.scrollY)".}
  ## le stuzi pe le gapru be le se viska
proc scrolledTo(top: float) {.importjs: "window.scrollTo(0, #)".}
  ## muvdu le papri lo nu le gapru be le se viska cu zvati `top`
proc colorAt(selector: cstring): cstring {.importjs:
  "getComputedStyle(document.querySelector(#)).color".}
  ## le skari be le pamoi dacti poi mapti `selector`
proc opacity(selector: cstring): float {.importjs:
  "parseFloat(getComputedStyle(document.querySelector(#)).opacity)".}
  ## le ni pa dacti cu se viska
proc pointing(selector: cstring): cstring {.importjs:
  "getComputedStyle(document.querySelector(#)).pointerEvents".}
  ## le du'u xu kau pa dacti cu cpacu lo nu pencu
proc controlsShown(): seq[cstring] {.importjs: "(function() { return Array.from(" &
  "document.querySelectorAll('button, input, a, summary, select, textarea')).filter(" &
  "function(n) { var r = n.getBoundingClientRect(); " &
  "return r.width > 1 && r.height > 1 && getComputedStyle(n).visibility !== 'hidden'; " &
  "}).map(function(n) { return n.id || n.textContent.trim(); }); })()".}
  ## ro batke .e ro judri poi se viska
proc wordsShown(): seq[cstring] {.importjs: "(function() { var out = []; " &
  "var w = document.createTreeWalker(document.querySelector('.page'), NodeFilter.SHOW_TEXT); " &
  "while (w.nextNode()) { var n = w.currentNode, p = n.parentElement; " &
  "if (!n.data.trim() || p.closest('.editor, .bar, .path-page')) continue; " &
  "var r = document.createRange(); r.selectNodeContents(n); var b = r.getBoundingClientRect(); " &
  "if (b.width > 1 && b.height > 1 && getComputedStyle(p).visibility !== 'hidden' && " &
  "!p.closest('.hidden-text')) out.push(n.data.trim().replace(/\\s+/g, ' ')); } return out; })()".}
  ## ro selci'a poi se viska zi'e poi zvati lo bartu be le se ciska .e le gapru linji .e le pluta
proc isShown(selector: cstring): bool {.importjs: "(function(s) { " &
  "var n = document.querySelector(s); if (!n) return false; n = n.closest('label') || n; " &
  "var r = n.getBoundingClientRect(); return r.width > 1 && r.height > 1; })(#)".}
  ## jdice lo du'u pa dacti cu se viska
proc isOver(a, b: cstring): bool {.importjs: "(function(s, t) { " &
  "var a = document.querySelector(s).getBoundingClientRect(), " &
  "b = document.querySelector(t).getBoundingClientRect(); return a.left < b.right && " &
  "b.left < a.right && a.top < b.bottom && b.top < a.bottom; })(#, #)".}
  ## jdice lo du'u re dacti cu cpana simxu
proc height(selector: cstring): float {.importjs:
  "document.querySelector(#).getBoundingClientRect().height".}
  ## le ni clani be pa dacti
proc width(selector: cstring): float {.importjs:
  "document.querySelector(#).getBoundingClientRect().width".}
  ## le ni ganra be pa dacti
proc top(selector: cstring): float {.importjs:
  "document.querySelector(#).getBoundingClientRect().top".}
  ## le gapru korbi be pa dacti ne'i le se viska
proc bottom(selector: cstring): float {.importjs:
  "document.querySelector(#).getBoundingClientRect().bottom".}
  ## le dizlo korbi be pa dacti ne'i le se viska
proc countParted(selector: cstring): int {.importjs:
  "Array.from(document.querySelectorAll(#)).filter(function(n) { " &
  "var w = n.getBoundingClientRect().width; return Math.abs(w - Math.round(w)) > 0.05; }).length".}
  ## le klani be ro dacti poi le ni ganra be ke'a na mulno namcu be `px`
proc hasDefault(key: cstring, node: JsObject): bool {.importjs: "(function(k, n) { " &
  "return !n.dispatchEvent(new KeyboardEvent('keydown', { key: k, bubbles: true, " &
  "cancelable: true })); })(#, #)".}
  ## danre pa batke gi'e jdice lo du'u le papri cu jitro le nu danre


proc searched(input: JsObject, text: cstring) =
  ## ciska le se sisku gi'e na denpa lo nu le lerfu cu se pixra
  ##   .i `suite_writing.nim` cu cipra le nu denpa
  input.lettered(text)
  soughtNow()


proc settled() {.async.} =
  ## denpa lo nu le gunka cu tcidu le ca selci'a .e lo nu le papri cu sisti lo nu pixra lo pagbu
  var (last, same) = (-1, 0)
  for k in 0..<WAIT_MOST:
    let on = if isWaiting(): -1 else: unitsOn()
    if on >= 0 and on == last: inc same else: (last, same) = (on, 0)
    if same >= FRAMES_STILL: return
    await nextFrame()
  expectThat false, "page settles in bounded count of frames"


proc awaited(selector: cstring, value: float) {.async.} =
  ## denpa lo nu le ni pa dacti cu se viska cu du `value`
  for k in 0..<WAIT_MOST:
    if selector.opacity == value: return
    await nextFrame()


proc chipsCut(): seq[cstring] {.importjs: "Array.from(" &
    "document.querySelectorAll('[id=texts] .chip')).filter(function(n) { " &
    "return n.scrollWidth > n.clientWidth; }).map(function(n) { " &
    "var s = getComputedStyle(n); return s.display + ' ' + s.textOverflow + ' ' + " &
    "n.getBoundingClientRect().height.toFixed(1); })".}
  ## le tarmi .e le ni clani be ro batke poi na banzu le cmene be pa se ciska


proc keptAt(at: int, text: cstring): Future[bool] {.async.} =
  ## denpa lo nu le vreji cu ralte `text` bu'u `at`
  for k in 0..<WAIT_MOST:
    let texts = textsKept(PREFIX_TEXTS)
    if texts.len > at and texts[at] == text: return true
    await nextFrame()
  return false


proc node(selector: cstring): JsObject = DOCUMENT.querySelector(selector)
  ## le pamoi dacti poi mapti `selector`


proc openedAgain() {.importjs: "(function() { var s = document.createElement('script'); " &
  "s.text = document.querySelector('.text script').text; document.head.append(s); s.remove(); " &
  "})()".}
  ## za'u re'u gunka le samtci poi jarco le selci'a pu lo nu le papri cu bredi
proc stylesNamed(rule: cstring): JsObject {.importjs: "(function(r) { return Array.from(" &
  "document.querySelectorAll('style')).filter(function(s) { " &
  "return s.textContent.indexOf(r) >= 0; })[0] || null; })(#)".}
  ## le pamoi `style` poi vasru `rule`
proc leads(node, other: JsObject): bool {.importjs:
  "!!((#).compareDocumentPosition(#) & Node.DOCUMENT_POSITION_FOLLOWING)".}
  ## jdice lo du'u `node` cu lidne `other` ne'i le papri
proc wordsPlaced(host: JsObject, high: float): seq[cstring] {.importjs: "(function(h, m) { " &
  "var o = h.getBoundingClientRect(), out = [], n; " &
  "var w = document.createTreeWalker(h, NodeFilter.SHOW_TEXT); while ((n = w.nextNode())) { " &
  "for (var f of n.data.matchAll(/\\S+/g)) { var r = document.createRange(); " &
  "r.setStart(n, f.index); r.setEnd(n, f.index + f[0].length); " &
  "var c = r.getBoundingClientRect(); if (c.bottom - o.top > m) return out; " &
  "out.push(f[0] + ' ' + (c.left - o.left).toFixed(1) + ' ' + (c.top - o.top).toFixed(1)); } } " &
  "return out; })(#, #)".}
  ## ro valsi pe `host` ge'u zi'e poi ke'a gapru `high` ku'o .e le stuzi be ro valsi
  ##   .i le stuzi cu se kancu fi le krasi be `host`


proc commanded(text: cstring) =
  ## kalri le liste gi'e sisku pa se zukte gi'e zukte ri
  discard node("#palette-open").click()
  let input = node("#palette-input")
  input.searched(text)
  input.keyed("Enter")


proc runSuite() {.async.} =
  ## cipra le calku be le papri
  report "[Suite] Internal: Shell of editor page"
  var failures = countFailures()

  template ended(name: string) =
    report "  [" & (if countFailures() > failures: "FAILED" else: "OK") & "] " & name
    failures = countFailures()

  # le papri cu jarco le selci'a pu lo nu le samtci pe ri cu cfari to `opening.nim` toi
  let editor = DOCUMENT.getElementById("editor")
  expectThat $editor.textContent.to(cstring) == TEXT_TALE.replace("\n", ""),
      "page shows first sample before its script runs"
  expectThat editor.contentEditable.to(cstring) == "false" and
      editor.getAttribute("aria-readonly").to(cstring) == "true" and
      controlsShown() == @[NAME_REPOSITORY],
      "box takes no letter that script loses, and no control shows but link of path; got `" &
      $controlsShown() & "`"
  expectThat editor.leads(stylesNamed("@font-face")), "page holds its text before its font faces"
  forgotten()
  stored(PREFIX_TEXTS & "1", 1, 0, TEXT_SECOND)
  stored(PREFIX_TEXTS & "2", 2, CARET_FIRST, TEXT_FIRST)
  openedAgain()
  expectThat $editor.textContent.to(cstring) == TEXT_FIRST,
      "page shows newest text of writer before its script runs; got `" &
      $editor.textContent.to(cstring) & "`"
  # le samtci cu ka'e fliba lo nu tcidu ro vreji
  #   .i le papri cu jarco le mupli gi'e cusku no srera
  editor.innerHTML = cstring(plain(TEXT_TALE))
  storageGone(true)
  openedAgain()
  storageGone(false)
  expectThat $editor.textContent.to(cstring) == TEXT_TALE.replace("\n", ""),
      "page keeps sample where browser refuses storage"
  wiredPage()
  started(scriptText())
  expectThat editor.contentEditable.to(cstring) == "true" and
      editor.getAttribute("aria-readonly").isNull and node(".page.opening").isNull,
      "box takes letters and buttons show once script runs"
  expectThat current().text == TEXT_FIRST, "page starts with newest text of writer; got `" &
      $current().text & "`"
  await settled()
  expectThat current().words.len == 4 and unitsOn() > 0, "worker reads text of writer"
  expectThat DOCUMENT.activeElement == editor and caretOffset() == CARET_FIRST,
      "caret stands where writer left it, and box takes keys; got `" & $caretOffset() & "`"

  # le pamoi pixra cu lidne lo nu le papri cu cpacu le tadji be lo lerfu pe lo cmene
  #   .i ki'u bo le cmene cu ganra ta'i pa drata tadji pu lo nu ri klama
  await facesReady()
  for _ in 0..<FRAMES_FACES: await nextFrame()
  # le pamoi karda cu denpa no tadji be lo lerfu
  for _ in 0..<FRAMES_FACES_IDLE:
    if facesLeft() == "": break
    await nextFrame()
  expectThat facesLeft() == "" and node("#lesson .card").isNull,
      "page loads each font face before first card opens; got `" & $facesLeft() & "` left"
  let fills_first = fillsPlaced()
  drawn(current(), some((CARET_FIRST, CARET_FIRST, false)))
  await settled()
  expectThat fills_first != "" and fills_first == fillsPlaced(), "first drawing puts bars where " &
      "each later one does; got `" & $fills_first & "` for `" & $fillsPlaced() & "`"
  editor.inputted("insertText", "a")
  var typed = current().text
  let is_kept = await keptAt(0, typed)
  expectThat typed != cstring(TEXT_FIRST) and is_kept, "page keeps each edit; got `" &
      $textsKept(PREFIX_TEXTS) & "`"
  expectThat textsKept(PREFIX_TEXTS).len == 2 and textsKept(PREFIX_TEXTS)[1] == TEXT_SECOND,
      "edit leaves other text of writer alone; got `" & $textsKept(PREFIX_TEXTS) & "`"

  # pa drata papri cu galfi le mintu vreji
  stored(keyNewest(PREFIX_TEXTS), 3, 0, TEXT_OTHER)
  editor.inputted("insertText", "u")
  let is_kept_both = await keptAt(0, current().text)
  expectThat is_kept_both and TEXT_OTHER in textsKept(PREFIX_TEXTS),
      "edit loses no text that other page wrote in same place; got `" &
      $textsKept(PREFIX_TEXTS) & "`"
  forgotten()
  stored(PREFIX_TEXTS & "1", 1, 0, TEXT_SECOND)
  editor.inputted("deleteContentBackward", "")
  let is_kept_back = await keptAt(0, typed)
  expectThat is_kept_back, "page keeps text again once its place is empty; got `" &
      $textsKept(PREFIX_TEXTS) & "`"
  ended "Page starts with last text of writer and its caret, and keeps each edit"

  # le pamoi pixra cu muvdu no valsi poi le papri pu jarco ke'a
  #   .i pa clani linji cu se kruca ta'i le mintu ne'i le re selci'a
  block:
    let ahead = editor.cloneNode(false)
    ahead.contentEditable = cstring"false"
    var count_words = 0
    for width in [cstring"", WIDTH_PHONE]:
      editor.style.width = width
      ahead.style.width = width
      for text in TEXTS_OPENED:
        ahead.innerHTML = cstring(plain(text))
        editor.before(ahead)
        let
          placed = ahead.wordsPlaced(HEIGHT_OPENED)
          color_opened = colorAt(".early")
        ahead.remove()
        scrolledTo(0)
        drawn(Model(text: cstring(text), is_moved: true, is_placed: true), none((int, int, bool)))
        let placed_first = editor.wordsPlaced(HEIGHT_OPENED)
        expectThat color_opened == colorAt("#editor .raw .tx"), "first drawing keeps colour of " &
            "text; got `" & $colorAt("#editor .raw .tx") & "` for `" & $color_opened & "`"
        count_words += placed.len
        expectThat placed == placed_first, "first drawing keeps place of each word; got `" &
            $placed_first & "` for `" & $placed & "` at width `" & $width & "`"
        await settled()
    expectThat count_words > WORDS_OPENED_LEAST, "places of words meet floor; got `" &
        $count_words & "`"
    editor.style.width = cstring""

  # le linji poi le samtci cu katna ke'a ponse le krasi be vo'a ji'a pu lo nu le gunka cu tcidu
  #   .i `Home` cu klama le krasi be le linji poi le korbi cu zvati ke'a
  block:
    editor.style.width = WIDTH_PHONE
    drawn(Model(text: cstring((TEXT_FIRST & " ").repeat(LINES_READ)), is_moved: true,
        is_placed: true), none((int, int, bool)))
    editor.focused
    let at = TEXT_FIRST.len * 3 + 1
    selected(at, at)
    let bottom = caretBottom()
    editor.keyed("Home")
    expectThat caretOffset() < at and isLineStart() and abs(caretBottom() - bottom) <= 1.0,
        "Home goes to start of line that browser wraps in text not read; got `" & $caretOffset() &
        "` from `" & $at & "`"
    editor.style.width = cstring""

  # le se viska cu stali va'o lo nu le prenu pu muvdu le papri ze'a lo nu le samtci cu klama
  block:
    let kept_long = Kept(key: cstring(PREFIX_TEXTS & "9"), text: cstring((TEXT_FIRST & "\n\n")
        .repeat(LINES_READ)), caret: 0)
    for (top, caret) in [(0.0, 0), (0.0, kept_long.text.len), (heightShown(), 0)]:
      scrolledTo(top)
      opened(Kept(key: kept_long.key, text: kept_long.text, caret: caret))
      expectThat (if top > 0: scrolledAt() == top else: caretBottom() in 0.0 .. heightShown()),
          "page that script takes over keeps place of reader, and else shows caret; got `" &
          $scrolledAt() & "` for `" & $top & "`, caret at `" & $caretBottom() & "`"
      await settled()
    keptAll()[0].opened
    await settled()
  # pa clani linji cu se katna ba pa mulno valsi
  #   .i ro lerfu be le se ciska be le prenu cu jarco vo'a gi'e binxo no pagbu be le papri
  let ahead = editor.cloneNode(false)
  ahead.innerHTML = cstring(plain(TEXT_MARKED))
  expectThat $ahead.textContent.to(cstring) == TEXT_MARKED and
      ahead.querySelector("b").isNull, "marks of text show as themselves before script runs; " &
      "got `" & $ahead.innerHTML.to(cstring) & "`"
  ahead.innerHTML = cstring(plain((TEXT_FIRST & " ").repeat(LENGTH_OPENED)))
  let opened_long = $ahead.textContent.to(cstring)
  expectThat opened_long.len in LENGTH_OPENED div 2 .. LENGTH_OPENED and
      opened_long.splitWhitespace.allIt(it in TEXT_FIRST.split(' ')), "page shows start of long " &
      "text alone before its script runs; got `" & $opened_long.len & "` letters"
  # pa clani valsi cu se katna ne'i vo'a
  #   .i no lerfu cu se fendi
  for (text, rest) in [("a".repeat(2 * LENGTH_OPENED), "a"), ("mi " & "ж".repeat(LENGTH_OPENED),
      "ж"), ("klama\tdo\t".repeat(LENGTH_OPENED), "\tdo")]:
    ahead.innerHTML = cstring(plain(text))
    let shown = $ahead.textContent.to(cstring)
    expectThat shown.len in LENGTH_OPENED div 2 .. LENGTH_OPENED and text.startsWith(shown) and
        shown.endsWith(rest), "page shows start of text with few spaces before its script runs; " &
        "got `" & $shown.len & "` of `" & $text.len & "`"
  let count_lines = plain((TEXT_FIRST & "\n\n").repeat(LENGTH_OPENED)).count("<br>")
  expectThat count_lines in 1 .. LENGTH_OPENED div TEXT_FIRST.len * 2, "page shows start of text " &
      "of many paragraphs alone before its script runs; got `" & $count_lines & "` lines"
  ended "Page shows text before its script runs, and its first drawing moves no word of it"

  # le samtci na curmi lo nu ralte ze'a pa temci
  #   .i ba ri le papri cu ciska le mintu vreji gi'e cupra no drata vreji
  let count_kept = textsKept(PREFIX_TEXTS).len
  for round in 1..2:
    node("#notice").textContent = cstring("")
    storageShut(true)
    editor.inputted("insertText", "x")
    for _ in 0..<WAIT_MOST:
      if node("#notice").textContent.to(cstring).len > 0: break
      await nextFrame()
    expectThat node("#notice").textContent.to(cstring).len > 0,
        "page says that browser keeps nothing, at loss `" & $round & "`"
    storageShut(false)
    editor.inputted("insertText", "y")
    let is_kept_after = await keptAt(0, current().text)
    expectThat is_kept_after and textsKept(PREFIX_TEXTS).len == count_kept,
        "page keeps text in same place once browser lets it; got `" & $textsKept(PREFIX_TEXTS) &
        "`"
  ended "Page says each loss of keeping, and keeps text again in its own place"

  # le vreji cu ralte le stuzi be le korbi ji'a poi cenba secau lo nu ciska
  selected(CARET_LEFT, CARET_LEFT)
  await nextFrame()
  departed()
  expectThat caretKept(PREFIX_TEXTS) == CARET_LEFT, "page that writer leaves keeps caret; got `" &
      $caretKept(PREFIX_TEXTS) & "`"
  let text_newest = current().text
  discard node("#palette-open").click()
  discard node("[data-text]:nth-child(2)").click()
  await settled()
  departed()
  expectThat current().text != text_newest and textsKept(PREFIX_TEXTS)[0] == current().text and
      textsKept(PREFIX_TEXTS).len == count_kept, "page opens again on text that writer left; " &
      "got `" & $textsKept(PREFIX_TEXTS) & "`"
  discard node("#palette-open").click()
  discard node("[data-text]:nth-child(2)").click()
  await settled()
  expectThat current().text == text_newest, "test goes back to its text"
  editor.inputted("deleteContentBackward", "")
  typed = current().text
  let is_kept_last = await keptAt(0, typed)
  expectThat is_kept_last, "page keeps edit after change of text"
  ended "Page that writer leaves keeps caret and open text"

  await settled()
  let sample = sampleNamed(NAME_SHORT)
  discard node("#palette-open").click()
  discard sample.click()
  await settled()
  expectThat current().text == sample.getAttribute("data-sample").to(cstring) and
      not node("#palette-back").isNull and node("#palette-back").hidden.to(bool),
      "sample replaces text and shuts menu"
  expectThat textsKept(PREFIX_TEXTS) == @[typed, cstring(TEXT_SECOND)],
      "sample is no text of writer; got `" & $textsKept(PREFIX_TEXTS) & "`"
  editor.focused
  editor.inputted("insertText", "a ")
  let
    own = current().text
    is_kept_own = await keptAt(0, own)
  expectThat is_kept_own and textsKept(PREFIX_TEXTS) == @[own, typed, cstring(TEXT_SECOND)],
      "edited sample is new text of writer, beside others; got `" & $textsKept(PREFIX_TEXTS) & "`"
  commanded("new text")
  await settled()
  expectThat current().text == "" and textsKept(PREFIX_TEXTS).len == 3,
      "new text empties box and keeps each text; got `" & $current().text & "`"
  discard node("#palette-open").click()
  let texts = DOCUMENT.querySelectorAll("[data-text]")
  expectThat texts.length.to(int) == 3, "menu offers each text of writer; got `" &
      $texts.length.to(int) & "`"
  if texts.length.to(int) == 3: discard texts[1].click()
  await settled()
  expectThat current().text == typed, "press on text of writer brings it back; got `" &
      $current().text & "`"
  for n in 1..TEXTS_WRITTEN:
    commanded("new text")
    editor.inputted("insertText", cstring("mi klama " & $n))
    if not await keptAt(0, cstring("mi klama " & $n)): break
  expectThat textsKept(PREFIX_TEXTS).len >= TEXTS_LEAST and
      textsKept(PREFIX_TEXTS)[0] == cstring("mi klama " & $TEXTS_WRITTEN),
      "page keeps newest texts first; got `" & $textsKept(PREFIX_TEXTS).len & "`"
  ended "Sample, new text and text of writer replace box, and none of them loses text of writer"

  let width = "#editor".width
  discard sampleNamed(NAME_LONG).click()
  await settled()
  expectThat "#editor".height > heightShown(), "long sample passes view"
  expectThat "#editor".width == width, "text keeps its width once page scrolls; got `" &
      $"#editor".width & "` and `" & $width & "`"
  # le selci'a poi se basti cu clani gi'e se ciska le prenu
  #   .i ki'u bo le papri cu ponse no selfi'i va'o lo nu no xe fanva cu zvati to `#819D3 a` toi
  let text_long = $current().text & " .i " & TEXT_FIRST
  commanded("new text")
  editor.inputted("insertText", cstring(text_long))
  await settled()
  scrolledTo("#editor".height / 2)
  await settled()
  expectThat scrolledAt() > 0, "long text of writer stands scrolled before pick"
  discard sampleNamed(NAME_LONG).click()
  expectThat scrolledAt() == 0, "text that is picked shows its start; got `" & $scrolledAt() & "`"
  scrolledTo("#editor".height / 2)
  await settled()
  expectThat scrolledAt() > 0, "picked text stands scrolled before its second pick"
  discard sampleNamed(NAME_LONG).click()
  expectThat scrolledAt() == 0, "text that is picked again shows its start; got `" &
      $scrolledAt() & "`"
  ended "Text that is picked starts at its top, and scroll bar moves no word"

  # pa clani cmene cu fanmo `…` gi'e na katna pa lerfu
  #   .i le samtci cu punji `…` ne'i pa `block` po'o
  #   .i no batke poi du `flex` cu go'i
  #   .i le cipra na ka'e tcidu `…`
  #   .i se ki'u bo ri cu tcidu le tarmi poi rinka
  node("#menu").style.width = WIDTH_MENU
  discard node("#palette-open").click()
  let names_cut = chipsCut()
  expectThat names_cut.len > 0 and
      names_cut.allIt($it == "block ellipsis " & $"[data-sample]".height),
      "long name of kept text ends in mark, on one line; got `" & $names_cut & "`"
  node("#palette-input").keyed("Escape")
  node("#menu").style.width = cstring""
  ended "Name of kept text that its button cannot hold ends in mark of a cut"

  commanded("new text")
  for word in ["mi klama", " ", "le zarci", " "]: editor.inputted("insertText", cstring(word))
  await settled()
  expectThat controlsShown() == @[NAME_REPOSITORY, "palette-open"],
      "one control shows beside text, and link of path; got `" & $controlsShown() & "`"
  # pa samtci poi mulgau le ni ganra be ro lerfu cu mipri pa selci'a poi cliva le tanxe be vo'a
  expectThat countParted("#editor .tx") > 0, "browser gives letters their true widths"
  expectThat ".bar".height <= HEIGHT_LINE, "line above text is one line; got `" &
      $".bar".height & "`"
  expectThat wordsShown().len <= 1, "one hint alone stands at foot of view; got `" &
      $wordsShown() & "`"
  discard node("#editor .w").click()
  node("#editor").keyed("Escape")
  expectThat wordsShown().len == 0, "hint goes once writer chose word; got `" & $wordsShown() & "`"
  ended "Page shows text, one line with one control above it, and nothing below"

  expectThat ".path-page".node.textContent.to(cstring) == PATH_SHOWN and
      ".path-page a".node.getAttribute("href").to(cstring) == PAGE_REPOSITORY,
      "path leads to page of repository; got `" & $".path-page".node.textContent.to(cstring) & "`"
  expectThat ".path-page".bottom <= ".bar".top, "path stands above line of name"
  let height_path = ".path-page".height
  expectThat height_path in 1.0..HEIGHT_PATH, "path is one line; got `" & $height_path & "`"
  node(".page").style.minHeight = HEIGHT_SCROLLED
  scrolledTo(HEIGHT_PATH)
  expectThat ".path-page".bottom <= 0 and ".bar".top == 0, "path leaves with text, and name stays"
  node(".page").style.minHeight = cstring""
  scrolledTo(0)
  ended "Path to page of repository stands above name, and takes no room once text scrolls"

  expectThat hasDefault("/", editor), "/ opens menu from text"
  for selector in ["#show-bars", "#show-english", "#show-gloss", "#show-structure",
      "[data-reading=meaning]", "[data-reading=role]", "[data-language=en]", "[data-language=jbo]",
      "[data-sample]", "[data-work]", "[data-text]"]:
    # le batke pe lo selfi'i cu zvati va'o po'o lo nu le zbasu cu punji pa selfi'i
    if selector == "[data-work]" and countWorks() == 0: continue
    expectThat isShown(cstring(selector)), "menu shows each choice at once: " & selector
  if widthShown() > WIDTH_WIDE:
    expectThat not isOver("#palette", "#editor .w"), "menu leaves first word in sight"
  let input = node("#palette-input")
  expectThat input.placeholder.to(cstring) == "Search words and commands",
      "empty search says what it finds; got `" & $input.placeholder.to(cstring) & "`"
  discard node("[data-language=jbo]").click()
  expectThat input.placeholder.to(cstring) == "sisku lo valsi .e lo se zukte",
      "search speaks language of page; got `" & $input.placeholder.to(cstring) & "`"
  discard node("[data-language=en]").click()
  let was = node("#show-english").checked.to(bool)
  discard node("#show-english").closest("label").click()
  expectThat node("#show-english").checked.to(bool) != was and
      not node("#palette-back").hidden.to(bool), "switch flips and leaves menu open"
  discard node("#show-english").closest("label").click()
  node("#show-english").keyed("Escape")
  expectThat node("#palette-back").hidden.to(bool), "Escape shuts menu from switch"
  discard node("#palette-open").click()
  let about = node("#about")
  expectThat not about.isNull, "menu has fold of keys, colours and sources"
  if not about.isNull:
    discard about.querySelector("summary").click()
    expectThat about.querySelectorAll("kbd[data-shortcut]").length.to(int) > 0 and
        about.querySelectorAll(".legend").length.to(int) == 2 and
        about.querySelectorAll(".credit").length.to(int) == 3 and "#credit-article".isShown,
        "fold shows keys, colours and notices of sources"
    # le samtci poi cusku le papri cu cusku le cmene pa roi po'o
    expectThat node(".brand [lang=jbo]").getAttribute("aria-hidden").to(cstring) == "true",
        "reader of screen hears name of page once"
    expectThat "#repository a".isShown and
        "#repository a".node.getAttribute("href").to(cstring) == PAGE_REPOSITORY,
        "fold links page of repository"
  node("#palette-input").searched("glosses")
  expectThat "#palette-list [role=option] kbd".node.textContent.to(cstring) == "Alt+G",
      "row of command teaches its key"
  expectThat not "#show-bars".isShown, "search lists what matches alone"
  node("#palette-input").keyed("Escape")
  ended "One menu shows each choice at once, beside text, and teaches keys"

  editor.focused
  pointed([cstring("pointermove")], editor, 5, 300)
  await awaited(".bar", 1)
  expectThat ".bar".opacity == 1, "line shows at rest"
  editor.inputted("insertText", "d")
  await awaited(".bar", 0)
  expectThat ".bar".opacity == 0, "line fades while writer types"
  let word = node("#editor .w")
  pointed([cstring("pointerover"), "pointermove"], word, 5, 300)
  expectThat node("#editor .hl").isNull, "pointer that rests marks no word while writer types"
  await nextFrame()
  expectThat ".bar".opacity == 0, "pointer that rests brings no line back"
  pointed([cstring("pointerover"), "pointermove"], word, 9, 300)
  expectThat not node("#editor .hl").isNull, "pointer that moves marks word"
  await awaited(".bar", 1)
  expectThat ".bar".opacity == 1, "pointer that moves brings line back"
  editor.inputted("insertText", "o")
  discard hasDefault("/", editor)
  await awaited(".bar", 1)
  expectThat ".bar".opacity == 1, "menu brings line back"
  node("#palette-input").keyed("Escape")
  ended "Line above text fades while writer types, and comes back with pointer or menu"

  # le karda cu ponse pa drata pluta poi ro batke pe ke'a cu cuxna pa linji
  discard node("#editor .w").click()
  expectThat "#lesson .path button".isShown, "card shows button of each bar that holds its word"
  editor.focused
  editor.inputted("insertText", "d")
  await awaited(".path-page", 0)
  expectThat ".path-page".opacity == 0 and ".path-page a".pointing == "none",
      "path fades with line of name, and takes no tap that writer cannot see"
  expectThat "#lesson .path button".isShown and "#lesson .path".opacity == 1,
      "card keeps its buttons while writer types; got `" & $"#lesson .path".opacity & "`"
  node(".path-page a").focused
  await awaited(".path-page", 1)
  expectThat ".path-page".opacity == 1, "key that reaches path brings it back"
  editor.focused
  node("#editor").keyed("Escape")
  ended "Path fades while writer types, and leaves path of card alone"

  # le tricu cu se viska ca lo nu ri kalri to `#1561` toi
  #   .i ki'u bo pa se ciska poi clani cu punji le stuzi be ri le bartu be le se viska
  block:
    let text_long = TEXT_FIRST & (" .i " & TEXT_FIRST).repeat(SENTENCES_LONG)
    for (name, text) in [("short", TEXT_FIRST), ("long", text_long)]:
      drawn(cstring(text).toModel(true), none((int, int, bool)))
      await settled()
      editor.focused
      selected(0, 0)
      let line_rest = caretBottom()
      discard node("#show-structure").click()
      await settled()
      let (panel, caret) = (node("#structure").getBoundingClientRect(), caretBottom())
      expectThat panel.left.to(float) >= node("#editor").getBoundingClientRect().right.to(float) and
          abs(panel.top.to(float)) <= 1.0 and panel.bottom.to(float) <= heightShown() + 1,
          "structure of " & name & " text opens beside text; got `" & $panel.top.to(float) &
          "` to `" & $panel.bottom.to(float) & "` of `" & $heightShown() & "`"
      expectThat abs(caret - line_rest) < 1, "line of caret of " & name & " text keeps its place"
      editor.keyedControl("End")
      await settled()
      expectThat caretBottom() < heightShown(), "line of caret at end of " & name & " text shows"
      let (host, box) = (node("#view-boxes").getBoundingClientRect(),
          node("#view-boxes .here").getBoundingClientRect())
      expectThat box.top.to(float) >= host.top.to(float) - 1 and
          box.top.to(float) < host.bottom.to(float), "box of word at caret stands in view of " &
          "structure"
      discard node("#show-structure").click()
      await settled()
  ended "Structure opens beside text, and hides no line of caret"

  # le linji pe le korbi cu stali ba lo nu klama lo darno to `#1561` toi
  #   .i ki'u bo ro pagbu poi gapru cu banro ca lo nu ri se pixra
  #   .i ji'a ro pagbu poi jibni le linji pe le korbi cu se pixra pu ro drata
  block:
    let text_long = (TEXT_GROWN & "\n\n").repeat(PARAGRAPHS_LONG) & TEXT_GROWN
    drawn(cstring(text_long).toModel(true), none((int, int, bool)))
    editor.focused
    selected(0, 0)
    await settled()
    editor.keyedControl("End")
    let (line, plain) = (caretBottom(), unitsPlain())
    expectThat line > 0 and line < heightShown(), "key shows end of long text"
    expectThat plain > 1, "jump shows paragraphs that page did not draw yet; got `" & $plain & "`"
    var (drift, count_sized, is_apart) = (0.0, 0, false)
    let watch = editor.sized(proc() =
      drift = max(drift, abs(caretBottom() - line))
      inc count_sized)
    for k in 0..<WAIT_MOST:
      await nextFrame()
      if unitsApart() > 0: is_apart = true
      if k > FRAMES_JUMP and not isWaiting(): break
    await settled()
    watch.disconnect()
    expectThat unitsPlain() == 0, "each paragraph in view gets its bars"
    expectThat count_sized > 1, "text grows after jump; got `" & $count_sized & "` readings"
    expectThat drift < 2, "line of caret keeps its place while bars come; got drift of `" &
        $drift & "`"
    expectThat not is_apart, "bars come from line of caret outward"
  ended "Jump through long text holds line of caret while bars come"

  # pa nu muvdu le papri secau lo nu danre cu sisti lo nu jgari le linji pe le korbi to `#1561` toi
  #   .i mu'a lo nu sisku sepi'o le samtci cu muvdu le papri gi'e rinka no nu danre
  block:
    let text_long = toSeq(0..<PARAGRAPHS_VARIED).mapIt(
        (TEXT_FIRST & " .i ").repeat(SENTENCES_VARIED + it mod SENTENCES_VARIED) & TEXT_FIRST).join(
        "\n\n")
    scrolledTo(0)
    drawn(cstring(text_long).toModel(true), none((int, int, bool)))
    editor.focused
    selected(0, 0)
    await settled()
    editor.inputted("insertText", " ")
    for k in 0..<WAIT_MOST:
      if not isWaiting(): break
      await nextFrame()
    let goal = floor(node("#editor").getBoundingClientRect().height.to(float) / 2)
    scrolledTo(goal)
    let plain = unitsPlain()
    expectThat goal > 2 * heightShown(), "middle of text stands far below caret; got `" & $goal &
        "`"
    expectThat plain > 0, "scroll shows paragraphs that page did not draw yet; got `" & $plain & "`"
    var (count_sized, is_back) = (0, false)
    let watch = editor.sized(proc() =
      if caretBottom() > 0: is_back = true
      inc count_sized)
    for k in 0..<FRAMES_JUMP: await nextFrame()
    await settled()
    watch.disconnect()
    expectThat count_sized > 1, "text grows after scroll; got `" & $count_sized & "` readings"
    expectThat not is_back and scrolledAt() > heightShown(), "page stays where scroll put it, " &
        "and brings no line of caret back; got `" & $scrolledAt() & "` of `" & $goal & "`"
    # pa pixra cu ka'e vasru pa nu cenba .e pa nu muvdu le se viska
    #   .i ca la'e di'u le papri cu tcidu le nu cenba pu lo nu ri zgana le nu muvdu
    scrolledTo(0)
    editor.focused
    selected(0, 0)
    await nextFrame()
    editor.inputted("insertFromPaste", cstring(TEXT_FIRST & "\n\n"))
    scrolledTo(goal)
    for k in 0..<FRAMES_JUMP: await nextFrame()
    expectThat scrolledAt() > heightShown() and caretBottom() < 0,
        "scroll in frame of change holds too; got `" & $scrolledAt() & "` of `" & $goal & "`"
  ended "Scroll with no key or pointer ends hold of line of caret"

  # pa lerfu poi xruti le se viska le korbi cu jarco ro linji poi se viska to `#1489` toi
  #   .i le valsi poi ca'o se ciska na mulno
  #   .i ku'i ro drata pagbu poi na pu se pixra cu se pixra ca lo nu ri klama le se viska
  #   .i ji'a ro stuzi poi zvati ba le valsi cu vasru le lerfu be vo'a
  for count in SENTENCES_FAR:
    let text_long = (TEXT_FIRST & " .i ").repeat(count) & TEXT_FIRST
    scrolledTo(0)
    drawn(cstring(text_long).toModel(true), none((int, int, bool)))
    editor.focused
    let at = text_long.find(" .i", TEXT_FIRST.len + 1)
    selected(at, at)
    await settled()
    scrolledTo(node("#editor").getBoundingClientRect().height.to(float))
    for k in 0..<FRAMES_JUMP: await nextFrame()
    await settled()
    var typed = ""
    for letter in ["k", "a"]:
      # pa nu danre pa batke cu fasnu ne'i pa drata gunka gi'e na se vasru pa nu pixra
      await nextTask()
      editor.inputted("insertText", cstring(letter))
      typed.add letter
      let (line, plain) = (caretBottom(), unitsPlain())
      expectThat (plain > 1) == (letter == "k"), "first letter alone shows sentences that page " &
          "did not draw yet; got `" & $plain & "` after `" & letter & "`"
      expectThat line > 0 and line < heightShown(), "letter brings line of caret to view"
      for k in 0..<FRAMES_JUMP: await nextFrame()
      expectThat unitsPlain() <= 1, "each sentence in view but one of word gets its bars while " &
          "word is open; got `" & $unitsPlain() & "` plain after `" & letter & "`"
      expectThat ($textUnit()).strip.endsWith(TEXT_FIRST.splitWhitespace[^1] & typed),
          "sentence of open word shows each letter; got `" & $textUnit() & "`"

      # pa pagbu poi banro cu ka'e catke pa drata le bartu be le se viska
      expectThat unitsBeyond() <= 1, "no sentence out of view gets its bars while word is open; " &
          "got `" & $unitsBeyond() & "`"
      expectThat abs(caretBottom() - line) < 2, "line of caret keeps its place while bars come"

      # le stuzi be le remoi lerfu be pa valsi cu jarco ro lerfu poi bavla'i
      for start in [text_long.find("klama", at), text_long.rfind("klama")]:
        selected(start + typed.len + 2, start + typed.len + 2)
        expectThat ($textAfter()).startsWith("ama"), "place after open word stands at its own " &
            "letter; got `" & $textAfter() & "` at `" & $start & "`"
      selected(at + typed.len, at + typed.len)
    editor.inputted("insertText", " ")
    for k in 0..<WAIT_MOST:
      if not isAsking(): break
      await nextFrame()
    await nextFrame()
    await nextTask()
    expectThat unitsPlain() == 0, "sentence of word gets its bars in task of its read"
    await settled()
    let whole = current().text.toModel(true)
    expectThat current().words == whole.words and current().bars == whole.bars,
        "text after word equals one read whole"
  ended "Letter after scroll far from caret brings bars of each sentence that it shows"

  # ca lo nu pa valsi cu ca'o se ciska kei pa nu vimcu .a pa barda se viska cu ka'e jarco lo pagbu
  #     poi na pu se pixra gi'e rinka no nu muvdu le papri to `place_drawn` toi
  #   .i ji'a pa pagbu poi basti so'i ju'agri cu ka'e gapru le mulno se viska pu lo nu ri se pixra
  for (act, gone, is_far) in [("deletion", 3, true), ("deletion", 12, false),
      ("taller window", 0, true)]:
    let
      part = TEXT_FIRST & " .i " & TEXT_FIRST & "\n\n"
      at = "mi klama".len
    scrolledTo(0)
    drawn(cstring(part.repeat(SENTENCES_FAR[^1] div 2) & TEXT_FIRST).toModel(true),
        none((int, int, bool)))
    editor.focused
    selected(at, at)
    await settled()
    if gone == 0: windowLowered(floor(heightShown() / 3))
    if is_far: scrolledTo(node("#editor").getBoundingClientRect().height.to(float))
    for k in 0..<FRAMES_JUMP: await nextFrame()
    await settled()
    await nextTask()
    editor.inputted("insertText", "ka")
    for k in 0..<FRAMES_JUMP: await nextFrame()
    if gone == 0: windowRaised()
    else:
      selected(at + 2, at + 2 + gone * part.len + 3)
      for k in 0..<FRAMES_CHOICE: await nextFrame()
      await nextTask()
      editor.inputted("deleteContentBackward", "")
    for k in 0..<FRAMES_JUMP: await nextFrame()
    expectThat unitsPlain() <= (if gone == 0: 1 else: 0), act & " shows bars of each sentence " &
        "that it brings to view; got `" & $unitsPlain() & "` plain after `" & $gone &
        "` paragraphs went"
    editor.inputted("insertText", " ")
    await settled()

  # pa nu vimcu ne'i pa ju'agri cu cenba le dacti po'o be le jufra gi'e cpedu no nu pixra
  #     to `textPatched` toi
  #   .i se ki'u bo le papri cu cpedu ta'i vo'a
  block:
    let at = "mi klama".len
    scrolledTo(0)
    editor.style.width = WIDTH_PHONE
    drawn(cstring((SENTENCE_LONG & " .i ").repeat(SENTENCES_FAR[^1] div 2) & SENTENCE_LONG).toModel(
        true), none((int, int, bool)))
    editor.focused
    selected(at, at)
    await settled()
    scrolledTo(node("#editor").getBoundingClientRect().height.to(float))
    for k in 0..<FRAMES_JUMP: await nextFrame()
    await settled()
    await nextTask()
    editor.inputted("insertText", "ka")
    for k in 0..<FRAMES_JUMP: await nextFrame()
    selected(at + 2, at + 2 + LETTERS_GONE)
    await nextTask()
    editor.inputted("deleteContentBackward", "")
    for k in 0..<FRAMES_JUMP: await nextFrame()
    expectThat unitsPlain() <= 1, "deletion in one paragraph shows bars of each sentence that it " &
        "brings to view; got `" & $unitsPlain() & "` plain"
    editor.inputted("insertText", " ")
    await settled()
    editor.style.width = cstring("")

  # pa nu vimcu poi xruti le selci'a poi pu se tcidu cu pixra le jufra be le valsi ji'a
  block:
    let at = "mi klama".len
    scrolledTo(0)
    drawn(cstring((TEXT_FIRST & "\n\n").repeat(SENTENCES_FAR[^1]) & TEXT_FIRST).toModel(true),
        none((int, int, bool)))
    editor.focused
    selected(at, at)
    await settled()
    scrolledTo(node("#editor").getBoundingClientRect().height.to(float))
    for k in 0..<FRAMES_JUMP: await nextFrame()
    await settled()
    editor.inputted("insertText", "k")
    for k in 0..<FRAMES_JUMP: await nextFrame()
    editor.inputted("deleteContentBackward", "")
    for k in 0..<FRAMES_JUMP: await nextFrame()
    expectThat unitsPlain() == 0, "deletion that gives back text that worker read shows bars of " &
        "each sentence in view; got `" & $unitsPlain() & "` plain"
  ended "Deletion or taller window draws each sentence that it shows while word is open"

  # pa nu muvdu le papri lo darno cu vimcu no lerfu be pa valsi poi ca'o se ciska to `isTyped` toi
  block:
    let at = TEXT_FIRST.len
    scrolledTo(0)
    drawn(cstring((TEXT_FIRST & "\n\n").repeat(SENTENCES_FAR[^1]) & TEXT_FIRST).toModel(true),
        none((int, int, bool)))
    editor.focused
    selected(at, at)
    await settled()
    editor.inputted("insertText", "ka")
    for share in [0.2, 1.0]:
      scrolledTo(node("#editor").getBoundingClientRect().height.to(float) * share)
      for k in 0..<FRAMES_JUMP: await nextFrame()
      expectThat ($textUnit()).strip == TEXT_FIRST & "ka", "open word keeps its letters while " &
          "view stands far from it; got `" & $textUnit() & "` at `" & $share & "` of text"
    editor.inputted("insertText", " ")
    await settled()

    # le skami cu ciska le selci'a ca lo nu lo lerfu cu ca'o jorne
    #   .i se ki'u bo no nu ciska poi le papri cu jitro ke'a cu galfi pa pagbu
    let word = TEXT_FIRST & "ka"
    scrolledTo(0)
    selected(word.len, word.len)
    editor.composed("compositionstart")
    composedLetters("kab")
    scrolledTo(node("#editor").getBoundingClientRect().height.to(float))
    for k in 0..<FRAMES_JUMP: await nextFrame()
    expectThat ($textUnit()).startsWith(word & "kab"), "word in composition keeps its " &
        "letters while view stands far from it; got `" & $textUnit() & "`"
    composedLetters("a")
    editor.composed("compositionend")
    await settled()
    expectThat ($current().text).startsWith(word & "kaba"), "word of composition ends " &
        "where writer put it; got `" & ($current().text)[0 ..< 2 * TEXT_FIRST.len] & "`"
  ended "Open word keeps its letters while view stands far from it"

  # pa jufra poi na se pixra cu jgari le dacti be vo'a ca lo nu lo lerfu cu ca'o jorne ne'i ri
  #   .i le skami cu muvdu le papri fi le korbi
  #   .i se ki'u bo le jufra cu binxo lo ka jibni
  #   .i ku'i le papri cu pixra le jufra ba lo nu le nu jorne cu mulno
  block:
    let
      text = (TEXT_FIRST & "\n\n").repeat(SENTENCES_FAR[^1]) & TEXT_FIRST
      at = text.len
    scrolledTo(0)
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    editor.focused
    await settled()
    selected(at, at)
    let is_plain = isUnitPlain()
    editor.composed("compositionstart")
    composedLetters(" mi")
    scrolledTo(node("#editor").getBoundingClientRect().height.to(float))
    for k in 0..<FRAMES_JUMP: await nextFrame()
    expectThat is_plain and $textUnit() == TEXT_FIRST & " mi", "sentence that is not drawn " &
        "keeps letters in composition while view comes to it; got `" & $textUnit() & "`"
    composedLetters(" klama")
    editor.composed("compositionend")
    await settled()
    for k in 0..<FRAMES_JUMP: await nextFrame()
    expectThat $current().text == text & " mi klama" and not isUnitPlain(),
        "page takes composed letters where writer put them, then draws that sentence"
  ended "Composition in sentence that is not drawn keeps its letters"

  # pa clani selci'a poi klama ta'i pa nu ciska cu jarco ro linji be vo'a secau pa batke
  #     to `#1782` toi
  #   .i mu'a pa jbobatke pe pa fonxa cu ka'e cusku ro valsi pa roi
  block:
    let text_long = (TEXT_FIRST & " .i " & TEXT_FIRST & "\n\n").repeat(PARAGRAPHS_TYPED) &
        TEXT_FIRST
    for text in [text_long, "mi klama"]:
      scrolledTo(0)
      drawn(cstring("").toModel(true), none((int, int, bool)))
      editor.focused
      selected(0, 0)
      editor.inputted("insertText", cstring(text))
      for k in 0..<WAIT_MOST:
        if current().words.len > 0 and unitsPlain() == 0: break
        await nextFrame()
      expectThat current().words.len == text.splitWhitespace.len and unitsPlain() == 0,
          "text of several words that arrives as one typed text shows its bars; got `" &
          $current().words.len & "` words and `" & $unitsPlain() & "` plain sentences in view"
  ended "Text of several words that arrives as one typed text shows its bars with no key after it"

  reportEnd(if countFailures() > 0: 1 else: 0)


# le cipra cu fasnu ne'i le papri
if DOCUMENT.jsTypeOf != "undefined":
  initReporter()
  discard runSuite()
