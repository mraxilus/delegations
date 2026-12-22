## cipra lo nu ciska po'o ne'i `Chromium` to `#1561` .e `#1489` toi
##   .i pa papri poi ri po'o cu zvati ke'a cu pilno le cipra
##   .i ki'u bo ro papri cu mulno pu `TIMEOUT_PAGE` pe `tools/drive.nim`
##   .i ro cipra cu rinka lo nu fasnu poi lo jbobatke cu rinka ke'a
##   .i pa cipra be lo temci cu kancu le gunka po'o gi'e merli no temci to `VII.10` toi

{.experimental: "strictFuncs".}

import std/[algorithm, asyncjs, jsffi, math, options, sequtils, sets, strutils]

import ../../src/browser/text_layers
from ../../src/ricysoho/layers import nil
from ../articles_wikipedia/articles import PARAGRAPHS_WIKIPEDIA
import ./report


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
  LENGTHS_LONG = 300..500  ## le klani be lo lerfu pe pa ju'agri poi vasru so'i linji
  LINES_WRITTEN = 24  ## le klani be lo linji poi le cipra cu ciska ke'a
  LINE_WRITTEN = "mi klama"  ## le selci'a be ro linji poi le cipra cu ciska ke'a
  MADE_MOST = 8
    ## le traji klani be lo dacti poi pa linji fanmo .a le pamoi lerfu be pa linji cu zbasu ke'a
  KEYS_WALKED = 40  ## le klani be lo batke poi muvdu le korbi pa linji
  LINES_LEAST = 12  ## le traji cmalu klani be lo linji poi le cipra cu cpacu ke'a to `IX.3` toi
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
proc inputted(editor: JsObject, kind, text: cstring) {.importjs:
  "#.dispatchEvent(new InputEvent('beforeinput', " &
  "{ inputType: #, data: #, bubbles: true, cancelable: true }))".}
  ## rinka pa nu ciska ta'i lo nu fasnu poi lo jbobatke cu rinka ke'a
proc unitsOn(): int {.importjs:
  "(document.getElementById('editor').querySelectorAll('.unit:not(.off)').length)".}
  ## le klani be lo pagbu poi se pixra
proc placesShown(): seq[PlaceShown] {.importjs: "(function() { var out = [], all = []; " &
  "var rect = function(n, a) { var r = document.createRange(); r.setStart(n, a); " &
  "r.collapse(true); var b = r.getClientRects()[0]; if (b && b.height) return b; " &
  "var e = n.nodeType === 3 ? n.parentElement : (n.childNodes[a] || n.childNodes[a - 1] || n); " &
  "return e.getBoundingClientRect(); }; " &
  "document.getElementById('editor').querySelectorAll('[data-s]').forEach(function(h) { " &
  "var s = (h.closest('.unit').start || 0) + (+h.dataset.s); if (h.tagName === 'BR') { " &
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
proc caretOffset(): int {.importjs: "(function() { var s = getSelection(); " &
  "if (!s.rangeCount) return -1; var n = s.focusNode, k = s.focusOffset; " &
  "var start = function(h) { return (h.closest('.unit').start || 0) + (+h.dataset.s); }; " &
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
  ## cfari lo nu kancu ro nu tcidu .a nu ciska `data-s` .e ro nu tcidu lo stuzi .e ro nu zbasu lo
  ##     dacti
proc workCounted(): seq[int] {.importjs: "(function() { var w = window.workHeld; w.on = false; " &
  "return [w.hosts, w.rects, w.made]; })()".}
  ## sisti lo nu kancu gi'e dunda le ci klani ta'i le porsi pe `workWatched`


proc settled() {.async.} =
  ## denpa lo nu le gunka cu tcidu le ca selci'a ku'o .e lo nu le papri cu sisti lo nu pixra lo pagbu
  ##   .i pa valsi poi ca'o se ciska cu denpa lo nu ri mulno to `#1489D7` toi
  ##   .i se ki'u bo ti na tcidu lo du'u le papri pu pixra le se tcidu
  var (last, same) = (-1, 0)
  for k in 0..<WAIT_MOST:
    let on = if isAsking(): -1 else: unitsOn()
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
  ## le selci'a be `count` ju'agri
  ##   .i ro remoi ju'agri cu vasru so'i linji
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


func lineOf(lines: seq[seq[PlaceShown]], top: float): int =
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
          at = lines.lineOf(caretTop() + scrolledAt())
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
    # le papri cu facki le pagbu poi se viska ta'i lo nu fendi re roi ca ro nu cpedu lo nu tcidu
    #   .i se ki'u bo pa selci'a poi vasru `n` roi le klani be lo pagbu cu tcidu re pa'i lo re
    #       logji be `n` stuzi
    let rects_more = 2 * int(log2(PARAGRAPHS_FAR / PARAGRAPHS_NEAR))
    for k, (name, near) in counts[0]:
      let far = counts[1][k][1]
      expectThat far[0] == near[0] and far[2] == near[2] and far[1] <= near[1] + rects_more,
          name & " does equal work in text of `" & $PARAGRAPHS_FAR & "` and of `" &
          $PARAGRAPHS_NEAR & "` paragraphs; got hosts, rects and elements `" & $far &
          "` for `" & $near & "`"
  ended "Key reads offsets and places near caret alone, so its work is equal in text 4 times as long"

  # pa linji fanmo cu jarco ca lo nu ciska ri
  #   .i le papri na pixra ro selci'a ki'u ri
  block:
    let text = paragraphsPlain(PARAGRAPHS_NEAR)
    await textWritten(text)
    let at_end = cstring(text).lengthUnits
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
      expectThat caretTop() + scrolledAt() > top, "caret stands under its first line"
      # le korbi poi cliva le valsi cu mulno ri gi'e pixra ri to `#1489D7` toi
      selected(0, 0)
      await nextFrame()
      await settled()
      let places = placesShown()
      drawn(cstring($current().text).toModel(true), none((int, int, bool)))
      await settled()
      let amiss = places.placesAmiss(placesShown())
      expectThat amiss.len == 0, "text after Enter " & name & " lies as whole draw puts it; " &
          "got other places at `" & $amiss & "`"
  ended "Enter and first letter of new line show in their own task, make few elements, and text " &
      "then lies as whole draw puts it"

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

  reportEnd(if countFailures() > 0: 1 else: 0)


# le cipra cu fasnu ne'i le papri
if DOCUMENT.jsTypeOf != "undefined":
  initReporter()
  discard runSuite()
