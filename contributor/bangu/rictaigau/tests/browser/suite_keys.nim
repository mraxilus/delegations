## cipra lo batke be ro se zukte pe le papri pe lo nu ciska ne'i `Chromium` to `#1561` toi
##   .i ro nu pilno le pevycpu cu ponse pa batke poi rinka le mintu
##   .i le papri cu jarco ro batke bu'u le stuzi pe le se zukte
##   .i le batke be le selci'a cu mintu le batke be lo kampu samtci pe lo nu ciska
##   .i le cipra cu liste ro dacti poi le papri cu denpa lo nu samcu'a ke'a
##   .i se ki'u bo pa cnino batke poi no nu danre cu klama ke'a cu fliba
##   .i le samtci po'o cu ka'e danre pa batke poi le samtci cu zukte ke'a
##   .i se ki'u bo le cipra cu rinka lo nu fasnu gi'e tcidu le jalge be le papri po'o

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ../../src/browser/[editor, text_layers]
import ./report


const  # lo stodi pe le cipra
  NAME_TALE = "cicyractu .e cakyrespa"
    ## le cmene be le lisri poi le papri cu jarco ke'a ca lo nu cfari
  COUNT_TALE = 567  ## le klani be lo valsi pe le lisri
  WAIT_MOST = 1_200  ## le traji klani be lo pixra poi pa cipra cu denpa ke'a
  FRAMES_STILL = 6  ## le klani be lo pixra poi cenba no da pu lo nu le cipra cu tcidu
  STEPS_MOST = 200  ## le traji klani be lo nu danre poi pa cipra cu cadzu ta'i ke'a
  TEXT_SHORT = "mi klama le zarci"  ## pa jufra poi ponse vo valsi
  TEXT_NESTED = "lo mlatu poi mi viska ke'a cu citka lo finpe"
    ## pa jufra poi ponse so'i linji poi vasru simxu
  TEXT_PARAGRAPHS = "mi klama\n\ndo citka lo plise\n\nko'a sipna"  ## ci ju'agri
  TEXT_PROBLEM = "mi klama xyzzq le zarci"  ## pa jufra poi vasru pa srera
  CARET_INNER = 5  ## pa stuzi ne'i pa valsi pe `TEXT_SHORT`
  LINE_LONG = "mi klama le zarci\n"  ## pa linji be le clani selci'a
  LINES_LONG = 60  ## le klani be lo linji be le clani selci'a
  WORD_FILLED = 4  ## le valsi pe `TEXT_NESTED` poi le karda be ke'a cu liste lo sumti be ri
  HEIGHT_LINE = 44.0  ## le ni clani be le linji poi gapru le selci'a to `px` toi


type Press = tuple[key, code: string; is_alt, is_control, is_shift: bool]
  ## pa nu danre pa batke


const  # lo batke poi le cipra cu danre ke'a
  WIDER: Press = ("ArrowUp", "ArrowUp", true, false, false)
  NARROWER: Press = ("ArrowDown", "ArrowDown", true, false, false)
  EARLIER: Press = ("ArrowLeft", "ArrowLeft", true, false, false)
  LATER: Press = ("ArrowRight", "ArrowRight", true, false, false)
  NEXT: Press = ("n", "KeyN", true, false, false)
  WORD_LATER: Press = ("ArrowRight", "ArrowRight", false, true, false)
  PARAGRAPH_LATER: Press = ("ArrowDown", "ArrowDown", false, true, false)
  PARAGRAPH_EARLIER: Press = ("ArrowUp", "ArrowUp", false, true, false)
  KEEP: Press = ("s", "KeyS", false, true, false)
  FIND: Press = ("k", "KeyK", false, true, false)


let
  DOCUMENT {.nodecl, importc: "document".}: JsObject

proc nextFrame(): Future[void] {.importjs:
  "new Promise(function(resolve) { requestAnimationFrame(function() { resolve(); }); })".}
  ## dunda pa nupre be le bavla'i nu pixra
proc forgotten() {.importjs: "(function() { try { localStorage.clear(); } catch (e) {} })()".}
  ## vimcu ro da poi le papri pu ralte ke'a
proc focused(node: JsObject) {.importjs: "#.focus()".}
  ## punji le cuxna ne'i le dacti
proc blurred(node: JsObject) {.importjs: "#.blur()".}
  ## vimcu le cuxna fi le dacti
proc sampleNamed(name: cstring): JsObject {.importjs:
  "(Array.from(document.querySelectorAll('[data-sample]')).find(function(b) { " &
  "return b.textContent === #; }) || null)".}
  ## le batke be pa mupli to `null` va'o lo nu no batke cu ponse le cmene toi
proc clicksWatched() {.importjs: "(function() { window.CLICKED = []; " &
  "var was = EventTarget.prototype.addEventListener; " &
  "EventTarget.prototype.addEventListener = function(name) { " &
  "if (name === 'click' || name === 'change') window.CLICKED.push(this); " &
  "return was.apply(this, arguments); }; })()".}
  ## ralte ro dacti poi le papri cu denpa lo nu samcu'a ke'a
proc clicksUnkeyed(): seq[cstring] {.importjs: "(function() { " &
  "var hosts = ['editor', 'palette-back', 'view-boxes', 'trail']; " &
  "return window.CLICKED.filter(function(n) { if (n === document || n === window) return false; " &
  "if (!n.isConnected || hosts.indexOf(n.id) >= 0 || n.closest('.editor')) return false; " &
  "var r = (n.closest('label') || n).getBoundingClientRect(); " &
  "if (r.width < 2 || r.height < 2) return false; " &
  "return n.tabIndex < 0 && !n.matches('[role=option], [role=tab]'); " &
  "}).map(function(n) { return n.id || n.outerHTML.slice(0, 80); }); })()".}
  ## ro dacti poi se viska gi'e denpa lo nu samcu'a gi'e na ka'e cpacu le cuxna pe lo batke
  ##   .i le selci'a .e le liste .e le tanxe .e le pluta cu ponse le cipra be vo'a
proc pressed(node: JsObject, key, code: cstring, is_alt, is_control, is_shift: bool): bool
  {.discardable, importjs: "(function(n, k, c, a, t, s) { " &
  "return !n.dispatchEvent(new KeyboardEvent('keydown', { key: k, code: c, altKey: a, " &
  "ctrlKey: t, shiftKey: s, bubbles: true, cancelable: true })); })(#, #, #, #, #, #)".}
  ## danre pa batke gi'e jdice lo du'u le papri cu jitro le nu danre
proc inputted(editor: JsObject, kind, text: cstring) {.importjs:
  "#.dispatchEvent(new InputEvent('beforeinput', " &
  "{ inputType: #, data: #, bubbles: true, cancelable: true }))".}
  ## rinka pa nu ciska ta'i lo nu fasnu poi lo jbobatke cu rinka ke'a
proc lettered(input: JsObject, text: cstring) {.importjs: "(function(n, t) { n.value = t; " &
  "n.dispatchEvent(new Event('input', { bubbles: true })); })(#, #)".}
  ## ciska le se sisku
proc unitsOn(): int {.importjs:
  "(document.querySelectorAll('.editor .unit:not(.off)').length)".}
  ## le klani be lo pagbu poi se pixra
proc selectionShown(): seq[int] {.importjs: "(function() { var s = getSelection(); " &
  "var editor = document.getElementById('editor'); " &
  "var at = function(n, k) { if (!n || !editor.contains(n)) return -1; " &
  "var h = (n.nodeType === 3 ? n.parentElement : n).closest('[data-s]'); if (!h) return -1; " &
  "return h.closest('.unit').start + (+h.dataset.s) + k; }; " &
  "return [at(s.anchorNode, s.anchorOffset), at(s.focusNode, s.focusOffset)]; })()".}
  ## le krasi .e le fanmo be le cuxna ne'i le selci'a .a li -1
proc chosenIn(selector: cstring): cstring {.importjs: "(function(s) { " &
  "var n = document.querySelector(s); return n ? n.dataset.chosen : ''; })(#)".}
  ## le cmene be le pagbu poi `selector` cu cusku ke'a .a lo kunti selci'a
proc itemsIn(selector: cstring): seq[JsObject] {.importjs: "(function(s) { " &
  "return Array.from(document.querySelectorAll(s)).filter(function(n) { " &
  "var r = (n.closest('label') || n).getBoundingClientRect(); " &
  "return r.width > 1 && r.height > 1 && n.checkVisibility(); }); })(#)".}
  ## ro dacti poi mapti `selector` gi'e se viska ta'i le porsi be le papri
proc keysShown(selector: cstring): cstring {.importjs: "(function(s) { " &
  "var n = document.querySelector(s); if (!n) return ''; var k = n.querySelector('kbd'); " &
  "return k && k.getBoundingClientRect().width > 1 ? k.textContent : ''; })(#)".}
  ## le cmene be le batke poi se viska ne'i pa dacti .a lo kunti selci'a
proc topWhole(node: JsObject): float {.importjs: "(function(n) { " &
  "return (n.closest('label') || n).getBoundingClientRect().top + " &
  "n.closest('.palette-body').scrollTop; })(#)".}
  ## le gapru be pa dacti ne'i le liste be lo se zukte
  ##   .i lo nu le liste cu muvdu cu na cenba ri
proc rect(selector: cstring): JsObject {.importjs:
  "document.querySelector(#).getBoundingClientRect()".}
  ## le tanxe be pa dacti
proc revealed(selector: cstring) {.importjs:
  "document.querySelector(#).scrollIntoView({ block: 'nearest' })".}
  ## muvdu le papri lo nu pa dacti cu se viska


proc searched(input: JsObject, text: cstring) =
  ## ciska le se sisku gi'e na denpa lo nu le lerfu cu se pixra
  ##   .i `suite_writing.nim` cu cipra le nu denpa
  input.lettered(text)
  soughtNow()


proc node(selector: cstring): JsObject = DOCUMENT.querySelector(selector)
  ## le pamoi dacti poi mapti `selector`


proc chosenShown(): cstring = chosenIn("#lesson [data-chosen]")
  ## le cmene be le pagbu poi le karda cu ctuca ke'a .a lo kunti selci'a


proc focusOn(): JsObject = DOCUMENT.activeElement
  ## le dacti poi ponse le cuxna pe lo batke


proc press(press: Press): bool {.discardable.} =
  ## danre pa batke bu'u le dacti poi ponse le cuxna
  focusOn().pressed(cstring(press.key), cstring(press.code), press.is_alt, press.is_control,
      press.is_shift)
proc press(key: string): bool {.discardable.} = press((key, key, false, false, false))
  ## danre pa batke poi kansa no drata


proc settled() {.async.} =
  ## denpa lo nu le gunka cu tcidu le ca selci'a .e lo nu le papri cu sisti lo nu pixra lo pagbu
  var (last, same) = (-1, 0)
  for k in 0..<WAIT_MOST:
    let on = if isAsking() or current().is_moved: -1 else: unitsOn()
    if on >= 0 and on == last: inc same else: (last, same) = (on, 0)
    if same >= FRAMES_STILL: return
    await nextFrame()
  expectThat false, "page settles in bounded count of frames"


proc written(text: string) {.async.} =
  ## basti le selci'a `text` gi'e punji le korbi le krasi
  let editor = node("#editor")
  editor.focused
  selected(0, current().text.len)
  editor.inputted("insertText", cstring(text))
  # lo nu le korbi cu muvdu cu mulno le valsi
  #   .i se ki'u bo le papri cu tcidu gi'e pixra
  selected(0, 0)
  await nextFrame()
  await settled()


proc wordCaret(): int =
  ## le valsi pe le korbi
  ##   .i pa kunti lerfu cu pagbu le valsi poi lidne ri
  result = -1
  let at = selectionShown()[1]
  for k in 0..<current().words.len:
    if current().words[k].s <= at: result = k


proc isInPart(name: cstring, word: int): bool =
  ## jdice lo du'u pa valsi cu pagbu le pagbu poi `name` cu cmene ke'a
  let index = parseInt(($name)[1..^1])
  if ($name)[0] == 'w': return index == word
  let bar = current().bars[index]
  word in bar.first..bar.last


proc runSuite() {.async.} =
  ## cipra lo batke be ro se zukte pe le papri
  report "[Suite] Internal: Keys of editor page"
  var failures = countFailures()

  template ended(name: string) =
    report "  [" & (if countFailures() > failures: "FAILED" else: "OK") & "] " & name
    failures = countFailures()

  forgotten()
  clicksWatched()
  wiredPage()
  # pa papri poi ralte no se ciska cu jarco pa clani lisri
  #   .i se ki'u bo le gunka po'o cu tcidu ri
  let tale = sampleNamed(NAME_TALE)
  expectThat not tale.isNull and current().text == tale.getAttribute("data-sample").to(cstring),
      "page opens on tale; got `" & $current().text & "`"
  # le cipra cu tcidu le se jarco ki'u lo nu `current` cu ka'e vasru pa selci'a poi na se jarco
  expectThat "cicyractu" in $node("#editor").textContent.to(cstring) and
      current().words.len == 0, "page shows tale before any read of it; got `" &
      $current().words.len & "` words"
  started(scriptText())
  let editor = node("#editor")
  expectThat focusOn() == editor, "page starts ready to type"
  await settled()
  expectThat current().words.len == COUNT_TALE and unitsOn() > 0 and answersTaken() > 0,
      "worker reads whole tale; got `" & $current().words.len & "` words and `" &
      $answersTaken() & "` answers"
  ended "Page opens on tale at once, and leaves its read to worker"

  await written(TEXT_SHORT)
  expectThat current().text == TEXT_SHORT, "test writes its text; got `" & $current().text & "`"

  # pa nu danre pa lerfu cu ciska ri
  #   .i no nu samcu'a cu se nitcu
  editor.blurred
  expectThat focusOn() != editor, "text gives up focus"
  let is_taken = press("m")
  expectThat focusOn() == editor and not is_taken, "letter goes to text wherever focus is"
  editor.blurred
  press("Escape")
  expectThat focusOn() == editor, "Escape goes back to text"
  ended "Page starts ready to type, and letter or Escape goes back to text"

  # le karda cu kalri ta'i pa batke gi'e selkansa le korbi
  selected(0, 0)
  await nextFrame()
  expectThat chosenShown() == "", "no card is open at first"
  press("ArrowRight")
  await nextFrame()
  expectThat chosenShown() == "", "caret that moves opens no card"
  press(WIDER)
  expectThat chosenShown() == "w0", "key opens card of word at caret; got `" & $chosenShown() & "`"
  for word in 0..3:
    # `Ctrl+→` cu klama le fanmo be pa valsi
    press(WORD_LATER)
    await nextFrame()
    await nextFrame()
    expectThat chosenShown() == cstring("w" & $word) and wordCaret() == word,
        "open card follows caret; got `" & $chosenShown() & "` for word `" & $wordCaret() & "`"
  press(WIDER)
  expectThat ($chosenShown()).startsWith("b"), "key goes from word to bar; got `" &
      $chosenShown() & "`"
  await nextFrame()
  await nextFrame()
  expectThat ($chosenShown()).startsWith("b"), "bar stays chosen while caret rests"
  press("ArrowLeft")
  await nextFrame()
  await nextFrame()
  expectThat ($chosenShown()).startsWith("w"), "caret that moves goes from bar to its word; " &
      "got `" & $chosenShown() & "`"
  press("Escape")
  press("ArrowLeft")
  await nextFrame()
  await nextFrame()
  expectThat chosenShown() == "", "card that Escape shut stays shut while caret moves; got `" &
      $chosenShown() & "`"
  selected(0, 0)
  await nextFrame()
  press(NARROWER)
  expectThat chosenShown() == "w0", "narrower opens card too; got `" & $chosenShown() & "`"
  press("Escape")
  ended "Key opens card of word at caret, and open card follows caret"

  # lo vo batke cu klama ro pagbu be pa tricu fo le krasi be le jufra
  await written(TEXT_NESTED)
  let count = current().words.len + current().bars.len
  var
    lut_path_by_name: seq[(cstring, seq[Press])]
    amiss: seq[string]
  proc known(name: cstring): bool = lut_path_by_name.anyIt(it[0] == name)
  proc walked(path: seq[Press]) =
    # cfari fo le mintu stuzi
    press("Escape")
    selected(0, 0)
    for step in path: press(step)
  walked(@[WIDER])
  lut_path_by_name.add (chosenShown(), @[WIDER])
  var at = 0
  while at < lut_path_by_name.len and at < STEPS_MOST:
    let path = lut_path_by_name[at][1]
    for step in [WIDER, NARROWER, EARLIER, LATER]:
      walked(path & @[step])
      let name = chosenShown()
      if name.len == 0 or focusOn() != editor or not name.isInPart(wordCaret()):
        amiss.add $name & " at word " & $wordCaret()
      if name.len > 0 and not known(name): lut_path_by_name.add (name, path & @[step])
    inc at
  expectThat current().bars.len >= 8, "sentence of test holds bars in bars; got `" &
      $current().bars.len & "`"
  expectThat lut_path_by_name.len == count, "Alt with arrows reaches each word and each bar; " &
      "got `" & $lut_path_by_name.len & "` of `" & $count & "`"
  expectThat amiss.len == 0, "caret stands in part that card shows, and text keeps focus; got `" &
      $amiss.deduplicate & "`"
  ended "Four keys reach each word and each bar, and caret goes along"

  # ro batke pe le karda cu xruti le cuxna fi le selci'a
  var ways = 0
  for selector in [cstring("#lesson .path button"), "#lesson table button",
      "#lesson .actions button"]:
    press("Escape")
    let at = current().words[WORD_FILLED].s
    selected(at, at)
    press(WIDER)
    let button = node(selector)
    if button.isNull: continue
    inc ways
    button.focused
    discard button.click()
    expectThat focusOn() == editor and chosenShown().len > 0 and
        chosenShown().isInPart(wordCaret()), "choice in card goes back to text, at its part: " &
        $selector & " gives `" & $chosenShown() & "` at word `" & $wordCaret() & "`"
  expectThat ways == 3, "card holds each kind of control; got `" & $ways & "`"
  expectThat keysShown("#lesson [data-action=Wider]") == "Alt+↑" or
      keysShown("#lesson [data-action=Narrower]") == "Alt+↓", "control of card shows its key"
  press("Escape")
  ended "Choice in card goes back to text, at part that it chose"

  # le srera cu se cuxna ne'i le selci'a
  #   .i se ki'u bo pa nu ciska cu basti ri
  await written(TEXT_PROBLEM)
  let word = current().words[2]
  press(NEXT)
  expectThat chosenShown() == "w2" and selectionShown() == @[word.s, word.e] and
      focusOn() == editor, "key selects problem word in text; got `" & $selectionShown() & "`"
  expectThat keysShown("#lesson .danger") == "Del", "card shows key that removes word; got `" &
      $keysShown("#lesson .danger") & "`"
  expectThat keysShown("#count-problems") == "Alt+N" and keysShown("#lesson .close") == "Esc",
      "count of problems and button that shuts card show their keys; got `" &
      $keysShown("#count-problems") & "` and `" & $keysShown("#lesson .close") & "`"
  expectThat keysShown("#lesson [data-action=Structure]") == "Alt+U",
      "card shows key of structure; got `" & $keysShown("#lesson [data-action=Structure]") & "`"
  editor.inputted("insertText", "f")
  expectThat current().text == "mi klama f le zarci", "typing replaces problem word; got `" &
      $current().text & "`"
  ended "Key goes to next problem and selects it, so typing or Delete changes it"

  # le batke be le kampu samtci pe lo nu ciska
  await written(TEXT_PARAGRAPHS)
  let starts = [0, 10, 29]
  for k in [1, 2]:
    expectThat press(PARAGRAPH_LATER) and selectionShown()[1] == starts[k],
        "Ctrl+↓ goes to start of next paragraph; got `" & $selectionShown()[1] & "` for `" &
        $starts[k] & "`"
  press(PARAGRAPH_LATER)
  expectThat selectionShown()[1] == TEXT_PARAGRAPHS.len, "Ctrl+↓ goes to end after last start; " &
      "got `" & $selectionShown()[1] & "`"
  for k in [2, 1, 0, 0]:
    press(PARAGRAPH_EARLIER)
    expectThat selectionShown()[1] == starts[k], "Ctrl+↑ goes to start of paragraph; got `" &
        $selectionShown()[1] & "` for `" & $starts[k] & "`"
  press(("ArrowDown", "ArrowDown", false, true, true))
  expectThat selectionShown() == @[0, starts[1]], "Shift with it selects paragraph; got `" &
      $selectionShown() & "`"
  expectThat press(KEEP) and node("#notice").textContent.to(cstring).len > 0,
      "Ctrl+S says that text is kept, and opens no dialog of browser"
  expectThat press(FIND) and not node("#palette-back").hidden.to(bool), "Ctrl+K opens menu"
  press("Escape")
  selected(0, 0)
  let before = current().text
  press("/")
  expectThat not node("#palette-back").hidden.to(bool) and current().text == before,
      "/ opens menu and types nothing"
  press("/")
  expectThat node("#palette-back").hidden.to(bool) and
      current().text == cstring("/" & $before),
      "second / types it in text; got `" & $current().text & "`"
  ended "Paragraph keys, Ctrl+S and / do in text what writer expects of text editor"

  # pa linji poi klama le se viska cu na se mipri le linji poi gapru le selci'a
  await written(LINE_LONG.repeat(LINES_LONG))
  selected(0, 0)
  DOCUMENT.documentElement.scrollTop = 900
  await settled()
  revealed("#editor [data-s]")
  let top = rect("#editor [data-s]").top.to(float)
  expectThat top >= HEIGHT_LINE, "line that browser brings to view stands below bar; got `" &
      $top & "`"
  let line_far = LINE_LONG.len * (LINES_LONG - 2) + CARET_INNER
  selected(line_far, line_far)
  await settled()
  DOCUMENT.documentElement.scrollTop = DOCUMENT.documentElement.scrollHeight
  await settled()
  let at_rest = DOCUMENT.documentElement.scrollTop.to(float)
  press("/")
  press("Escape")
  await settled()
  let shut = DOCUMENT.documentElement.scrollTop.to(float)
  expectThat at_rest > 0 and shut == at_rest, "menu that opens and shuts moves no page; got `" &
      $shut & "` for `" & $at_rest & "`"
  ended "Browser that moves view leaves caret below line above text, and menu moves no page"

  # le liste cu xruti le se cuxna ba lo nu ri se ganlo
  #   .i pa samtci cu punji le korbi le krasi va'o lo nu le papri cu xruti le cuxna pe le batke po'o
  await written(TEXT_SHORT)
  for (first, last) in [(CARET_INNER, CARET_INNER), (TEXT_SHORT.len, TEXT_SHORT.len),
      (3, TEXT_SHORT.len), (TEXT_SHORT.len, 3)]:
    selected(first, last)
    await nextFrame()
    press("/")
    press("Escape")
    expectThat selectionShown() == @[first, last] and focusOn() == editor,
        "menu that shuts gives back what was selected; got `" & $selectionShown() & "` for `" &
        $first & "` and `" & $last & "`"
  selected(CARET_INNER, CARET_INNER)
  await nextFrame()
  press("/")
  discard node("#show-english").click()
  discard node("#show-english").click()
  press("Escape")
  expectThat selectionShown() == @[CARET_INNER, CARET_INNER], "switch of menu keeps caret; got `" &
      $selectionShown() & "`"
  press("/")
  press("/")
  expectThat current().text == cstring(TEXT_SHORT[0..<CARET_INNER] & "/" &
      TEXT_SHORT[CARET_INNER..^1]) and selectionShown()[1] == CARET_INNER + 1,
      "second / types it at caret; got `" & $current().text & "`"
  ended "Menu that shuts leaves caret and selection where writer had them"

  # pa batke be le samtci cu stali le samtci va'o lo nu `Shift` cu se danre ji'a
  for (key, code, is_alt) in [("s", "KeyS", false), ("k", "KeyK", false), ("n", "KeyN", true)]:
    expectThat not press((key, code, is_alt, not is_alt, true)) and
        node("#palette-back").hidden.to(bool) and chosenShown() == "",
        "page takes no key of its own with Shift; got `" & key & "`"
  press(("ArrowUp", "ArrowUp", true, false, true))
  expectThat selectionShown() == @[CARET_INNER + 1, 0] and chosenShown() == "",
      "Alt+Shift+↑ selects to start of paragraph, and opens no card; got `" &
      $selectionShown() & "`"
  ended "Key of page with Shift stays with browser"

  # le liste cu se cadzu ta'i lo batke po'o
  await written(TEXT_SHORT)
  press("/")
  let input = node("#palette-input")
  expectThat focusOn() == input, "menu starts in search"
  let items = itemsIn("#palette button, #palette .menu input, #palette summary, #palette a, " &
      "#palette [role=option]")
  press("ArrowDown")
  expectThat items.len > 20 and focusOn() == items[0], "arrow down from search goes to first item"
  var visited = @[focusOn()]
  for k in 0..<STEPS_MOST:
    press("ArrowRight")
    if focusOn() == input: break
    visited.add focusOn()
  expectThat visited == items, "arrow right reaches each item of menu in its order; got `" &
      $visited.len & "` of `" & $items.len & "`"
  expectThat focusOn() == input, "arrow right past last item goes back to search"
  press("ArrowUp")
  expectThat focusOn() == items[^1], "arrow up from search goes to last item"
  for k in 1 .. items.high: press("ArrowLeft")
  expectThat focusOn() == items[0], "arrow left goes back over each item"
  press("ArrowLeft")
  expectThat focusOn() == input, "arrow left past first item goes back to search"
  for (name, sign) in [("ArrowDown", 1.0), ("ArrowUp", -1.0)]:
    # ro nu danre cu klama pa linji poi cnino
    var
      top = -sign * 1e6
      lines = 0
    for k in 0..<STEPS_MOST:
      press(name)
      if focusOn() == input: break
      let next = focusOn().topWhole
      expectThat (next - top) * sign > 0, "arrow goes on by line; got `" & $next & "` past `" &
          $top & "`"
      top = next
      inc lines
    expectThat focusOn() == input and lines > 8 and lines < items.len,
        "arrow goes through lines of menu and back to search; got `" & $lines & "`"
  press("ArrowUp")
  press("Tab")
  expectThat focusOn() == input, "Tab past last item stays in menu"
  expectThat press(("Tab", "Tab", false, false, true)) and focusOn() == items[^1],
      "Shift+Tab before first item stays in menu"
  input.focused
  press("ArrowDown")
  expectThat focusOn() == node("#show-bars"), "first item is first switch"
  let was = node("#show-bars").checked.to(bool)
  press("Enter")
  expectThat node("#show-bars").checked.to(bool) != was and
      not node("#palette-back").hidden.to(bool) and focusOn() == node("#show-bars"),
      "Enter flips switch, and menu stays on it"
  press(" ")
  expectThat node("#show-bars").checked.to(bool) == was, "space flips it back"
  press("g")
  expectThat focusOn() == input, "letter goes to search from any item"
  input.searched("new text")
  press("Enter")
  await settled()
  expectThat current().text == "" and focusOn() == editor, "Enter runs what search found, and " &
      "goes back to text"
  node("#notice").textContent = cstring("")
  expectThat press(KEEP) and node("#notice").textContent.to(cstring).len > 0,
      "Ctrl+S on empty text says that it holds nothing to keep"
  press("/")
  let sample = node("[data-sample]")
  sample.focused
  press("Enter")
  await settled()
  expectThat current().text == sample.getAttribute("data-sample").to(cstring) and
      focusOn() == editor, "Enter on sample brings its text"
  ended "Arrow keys walk whole menu, letters search, Enter or space acts, and Tab stays inside"

  # ro dacti poi denpa lo nu samcu'a cu cpacu le cuxna pe lo batke
  await written(TEXT_PROBLEM)
  var states: seq[(string, seq[cstring])]
  states.add ("page at rest", clicksUnkeyed())
  press(NEXT)
  states.add ("card of problem", clicksUnkeyed())
  press("Escape")
  selected(0, 0)
  press(WIDER)
  states.add ("card of word", clicksUnkeyed())
  press(("u", "KeyU", true, false, false))
  press(("p", "KeyP", true, false, false))
  states.add ("structure and frame times", clicksUnkeyed())
  press("Escape")
  press("/")
  states.add ("menu", clicksUnkeyed())
  input.searched("klama")
  states.add ("menu with search", clicksUnkeyed())
  press("Escape")
  for (state, unkeyed) in states:
    expectThat unkeyed.len == 0, "each control takes focus of keys in " & state & "; got `" &
        $unkeyed & "`"
  let tabs = DOCUMENT.querySelectorAll("[role=tab]")
  tabs[0].focused
  press("ArrowRight")
  expectThat focusOn() == tabs[1] and tabs[1].getAttribute("aria-selected").to(cstring) == "true",
      "arrow goes from tab to tab"
  press("Escape")
  expectThat focusOn() == editor, "Escape goes from tab to text"
  press(("u", "KeyU", true, false, false))
  press(("p", "KeyP", true, false, false))
  ended "Each control that takes click takes focus of keys too"

  # ro se zukte cu jarco le batke be vo'a
  press("/")
  for (selector, key) in [("label:has(#show-bars)", "Alt+R"), ("label:has(#show-english)", "Alt+G"),
      ("label:has(#show-gloss)", "Alt+C"), ("label:has(#show-structure)", "Alt+U"),
      ("[data-keyed=Meaning]", "Alt+M"), ("[data-keyed=Labels]", "Alt+L")]:
    expectThat keysShown(cstring(selector)) == cstring(key), "menu shows key of " & selector &
        "; got `" & $keysShown(cstring(selector)) & "`"
  press("Escape")
  for action in Action:
    let shown = cstring(SHORTCUTS[action].shown)
    var found_key = false
    for kbd in DOCUMENT.querySelectorAll("#about kbd"):
      if kbd.textContent.to(cstring) == shown: found_key = true
    expectThat found_key, "fold of keys lists `" & $shown & "` of `" & $action & "`"
  expectThat keysShown("#palette-open") == "/", "menu button shows its key"
  ended "Each choice shows its key where writer sees it, and one list holds them all"

  reportEnd(if countFailures() > 0: 1 else: 0)


# le cipra cu fasnu ne'i le papri
if DOCUMENT.jsTypeOf != "undefined":
  initReporter()
  discard runSuite()
