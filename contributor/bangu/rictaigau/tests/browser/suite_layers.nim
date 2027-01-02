## cipra le papri poi skari lo valsi gi'e pixra lo linji ne'i `Chromium` to `text_layers.nim` toi
##   .i le sabji samtci cu dunda ro se cipra .e lo valsi .e lo linji poi le jbezba cu gunma ke'a
##       to `writeCasesLayers` pe `tools/browser.nim` toi
##   .i le papri cu pixra lo valsi .e lo linji poi mintu
##   .i le stuzi be lo nu ciska cu vasru le selci'a po'o
##   .i ro valsi cu skari ja'i le girzu be ke'a
##   .i ro linji cu zvati ro valsi pe vo'a
##   .i lo nu ciska cu stali le selci'a .e le cuxna
##   .i pa gunka .a le papri cu tcidu le selci'a
##   .i ro valsi .e ro linji cu drani ba ro nu cenba poi selzba
##   .i pa se tcidu pe pa pu selci'a cu na basti le se tcidu pe pa mupli
##   .i le papri cu tcidu le selci'a ba lo nu basti
##   .i le cuxna cu muvdu gapru ja cnita ja'i le stuzi poi ri ca zvati
##   .i le ctuca cu skicu le valsi ja'i le liste gi'e skicu ro linji poi vasru le valsi

{.experimental: "strictFuncs".}

import std/[algorithm, asyncjs, jsffi, options, random, sequtils, strutils, tables]

import ricysoho/[layers, nif_read, prose, samples]
import ricysoho/samples/citri_lo_glibau

import ../../src/browser/[kept, lessons, text_layers]
from ../../src/browser/draw {.all.} import nil  # to `parts` .e `whole` toi
from ../../src/browser/editor import Action, CAPTIONS, Caption, KINDS, Language, problemTitle,
    toParagraphs, wordClass
from ../../src/browser/sentences import toSentences
from ../../src/browser/settings import CHOICES_FIRST, TEXT_FIRST, picked, written
from ../../src/browser/text_layers {.all.} import IS_READING, JOB_CURRENT, Job, PARAGRAPHS_HELD,
    SENTENCES_HELD, SENTENCES_MOST, SENTENCES_SPARE, counted, initJob, paragraphParted,
    sentenceRead, sentencesPruned, startsParagraph, stepped
import ./[page, report, samples, structure]


const  # lo stodi pe le cipra pe lo linji
  MEANING_NONE = CAPTIONS[Caption.None][Language.English]
    ## le selci'a poi le ctuca cu jarco ke'a va'o lo nu le liste cu vasru no smuni be pa valsi
  WORDS_PUT = [".i", "ni'o", "lu", "li'u", "cu", "ku", "lo", "klama", "zo", "si", "xyz", ".i bo",
      "na", ".ui", "noi", "sei", "to", "toi", "NI'O", "NI'O bo", "ni'o ni'o xi vo", ".I", "§",
      "😀"]
    ## lo valsi poi le cipra cu punji ke'a pa ju'agri poi se tcidu ta'i ro jufra
  CASES_PARTED = [".i mi klama .i cu klama", "do klama .i mi klama .i cu klama",
      "do klama .i mi .i cu klama", "mi klama xi .i do klama", "mi klama ni'o ni'o xi vo mu cu",
      "la NI'O ni'o klama"]
    ## lo ju'agri poi le stuzi be le srera be ke'a cu frica ja'i le prula'i jufra
    ##   .i le gunka cu tcidu ri ta'i le porsi gi'e ralte le romoi jufra
    ##   .i se ki'u bo le stuzi poi pu se ralte ki'u pa drata prula'i cu na mapti
  COUNT_PARTED = 80  ## lo klani be lo cunso ju'agri poi se tcidu ta'i ro jufra
  COUNT_PARTED_LEAST = 40
    ## le traji cmalu klani be lo cunso ju'agri poi ro jufra be ke'a cu jorne to `IX.3` toi
  SENTENCES_PARTED_MOST = 4  ## le traji klani be lo jufra be pa cunso ju'agri
  DIRECTORY_CASES = "/drive/layers/"  ## lo vasru be lo se cipra poi le sabji samtci cu sabji ke'a
  COUNT_CASES_LEAST = 8  ## lo du'u le sabji samtci cu sabji su'o xo kau se cipra
  COUNT_BESIDE_LEAST = 1000
    ## lo traji cmalu klani be lo nu pa valsi poi lamji pa linji cu se cipra to `IX.3` toi
  COUNT_SIGNS_LEAST = 3
    ## lo du'u le se cipra cu vasru su'o xo kau sinxa poi zvati no valsi to `D3 a` pe `#1101` toi
  COUNT_GLOSSES_LEAST = 400
    ## lo du'u le cipra cu tcidu le glico valsi be su'o xo kau valsi poi pa sinxa na sinxa ke'a
    ##   .i le se cipra cu vasru 490 valsi .e 31 valsi poi pa sinxa cu sinxa ke'a
  COUNT_GLOSSES_PARTS_LEAST = 3
    ## lo du'u le cipra cu tcidu su'o xo kau lujvo poi le liste na vasru ke'a to `#1415D1 b` toi
  COUNT_POINTS_LEAST = 12_000
    ## lo traji cmalu klani be lo stuzi be lo linji poi le cipra cu sisku ke'a to `IX.3` toi
    ##   .i le se cipra cu ponse 14764 stuzi
  MODE_REFUSED = "refused"
    ## lo tadji be lo papri poi lo javni pe lo selvau be ke'a cu to'e curmi ro gunka
  MODE_LETTERS = "letters"
    ## lo tadji be lo papri poi jarco lo lerfu pe la zbalermorna ca le krasi to `#2342` toi
  TYPED = "mi klama le zarci .i do"  ## le selci'a poi le cipra cu ciska ke'a ta'i pa lerfu
  PASTED = " cadzu"  ## le selci'a poi le cipra cu punji ke'a
  TEXT_KEYED = "mi klama le zarci"  ## le selci'a poi le cipra cu ciska ne'i le pamoi valsi
  FRAMES_ENDED = 2
    ## lo traji klani be lo pixra poi le linji cu denpa ke'a ba lo nu le valsi cu mulno
    ##   .i le papri cu zbasu le pagbu be le valsi ca le bavla'i pixra gi'e jarco ri ca le romoi
    ##       be re pixra to `unitsLoaded` toi
    ##   .i ki'u bo le cipra cu na curmi pa drata pixra
  COUNT_CUT_LEAST = 1000
    ## lo traji cmalu klani be lo cmalu selci'a poi vasru su'o re ju'agri to `IX.3` toi
  WAIT_MOST = 6000
    ## lo klani be lo nu le cipra cu denpa pa se tcidu ta'i pa pixra
    ##   .i ri cmene pa nu sisti po'o gi'e merli no da to `IX.12` toi
  CLASS_GROUP = ["g-pred", "g-sumti", "g-num", "g-tag", "g-link", "g-free", "g-struct", "g-bad"]
    ## lo klesi pe `CSS` pe ro girzu be lo valsi to `ricysoho/style` toi
    ##   .i le liste cu na se cpacu ki'u lo nu pa srera pe le stodi cu fliba le cipra
  SEED = 1055  ## lo tsiju be lo nu cenba poi selzba
  LETTERS_CUT = ['a', ' ', '\n', '\t', '\r']
    ## lo lerfu be ro cmalu selci'a poi le papri .e le gunka cu fendi ke'a
    ##   .i pa lerfu poi na kunti cu mapti ro drata
  LENGTH_CUT = 7  ## le traji klani be lo lerfu be pa cmalu selci'a
  COPIES_WORD_MOST = 22
    ## le klani be lo nu fukpi poi pa nu pagre pa tricu cu ka'e rinka ke'a ki'u pa valsi
    ##   .i le klani cu selkancu le vi samtci to `VII.12` toi
    ##   .i ca lo nu ro nu pagre pa jgena cu fukpi le selci'a kei le klani cu du li ji'i 121000
  COUNT_EDITS = 60  ## lo klani be lo nu cenba poi selzba ku'o pe ro se cipra
  TEXT_CONVERTED = "mi se klama"  ## pa brivla poi zo se cu galfi ke'a to `D3 b` pe `#1186` toi
  CREDIT = ["Meanings come from the word lists of Logical Language Group, Inc.",
      "Logical Language Group, Inc., 2904 Beau Lane, Fairfax VA 22031 USA",
      "The lists are preliminary.",
      "The group is a source of more information on the lists and on Lojban."]
    ## lo pagbu be le selci'a pe le liste poi le javni pe le liste cu cpedu ke'a
    ##   .i le papri cu cusku le cmene .e le judri be le girzu
    ##   .i le papri cu cusku ji'a lo du'u le liste cu na mulno kei .e lo du'u le girzu cu krasi
    ##       lo zmadu datni
  CREDIT_ARTICLE = [TITLE_ARTICLE, "Lojban Wikipedia", "CC BY-SA 4.0"]
    ## lo pagbu be le selci'a pe le prosa pe `Wikipedia` poi mupli to `#1382D5 b` toi
  LINKS_ARTICLE = ["https://jbo.wikipedia.org/w/index.php?oldid=" & $REVISION_ARTICLE,
      "https://jbo.wikipedia.org/w/index.php?curid=" & $PAGE_ARTICLE & "&action=history",
      "https://creativecommons.org/licenses/by-sa/4.0/"]
    ## le judri be le terga'i .e le citri be le prosa .e le crujva to `CC BY-SA 4.0` toi
  LETTERS = ["a", " ", "'", ".", "\n", "mi", "😀"]
    ## lo pagbu be lo selci'a poi lo nu cenba cu punji ke'a
    ##   .i pa pagbu cu vasru pa lerfu poi zmadu `U+FFFF`
  TEXT_START = CAPTIONS[Caption.Start][Language.English]
    ## le selci'a poi le karda cu jarco ke'a pu lo nu le prenu cu cuxna da
  START_LESSON = cstring("#start > span:not(.hint)")
    ## le dacti poi vasru le selci'a pe `TEXT_START` gi'e na vasru le cmene be lo batke
  REACH_MOST = 24.0
    ## lo du'u le cuxna cu zvati su'e xo kau `px` lo stuzi poi le cipra cu cpedu ke'a


proc copiesWatched() {.importjs: "(function() { window.copyHeld = nimCopy; " &
  "window.copiesCount = 0; nimCopy = function(d, s, t) { window.copiesCount += 1; " &
  "return window.copyHeld(d, s, t); }; })()".}
  ## cfari lo nu kancu ro nu fukpi .e ro nu fukpi pa pagbu be lo se fukpi
proc copiesCounted(): int {.importjs:
  "(function() { nimCopy = window.copyHeld; return window.copiesCount; })()".}
  ## sisti lo nu kancu gi'e dunda le klani
proc pasted(editor: JsObject, text: cstring) {.importjs:
  "(function(e, t) { var d = new DataTransfer(); d.setData('text/plain', t); " &
  "e.dispatchEvent(new InputEvent('beforeinput', { inputType: 'insertFromPaste', " &
  "dataTransfer: d, bubbles: true, cancelable: true })); })(#, #)".}
  ## rinka pa nu punji lo selci'a
proc fired(editor: JsObject, kind: cstring) {.importjs:
  "#.dispatchEvent(new CompositionEvent(#, { bubbles: true }))".}
  ## rinka pa nu cfari ja fanmo lo nu basti
proc pressed(editor: JsObject, key: cstring) {.importjs:
  "#.dispatchEvent(new KeyboardEvent('keydown', { key: #, bubbles: true, cancelable: true }))".}
  ## rinka pa nu danre pa batke
proc hovered(node: JsObject) {.importjs: "(function(n) { var r = n.getBoundingClientRect(), " &
    "x = r.left + r.width / 2, y = r.top + r.height / 2; n.dispatchEvent(new PointerEvent(" &
    "'pointerover', { pointerType: 'mouse', bubbles: true, clientX: x, clientY: y })); " &
    "n.dispatchEvent(new MouseEvent('mouseover', { bubbles: true, clientX: x, clientY: y })); " &
    "})(#)".}
  ## rinka pa nu le korbi cu pencu le midju be le dacti
proc pointsAmiss(bar: JsObject): seq[int] {.importjs: "(function(own) { var n = 0, out = 0; " &
    "if (!own) return [0, 0]; " &
    "var b = own.dataset.b, view = own.closest('.unit').view; " &
    "document.querySelectorAll('.unit:not(.turned) .cell i[data-b=\"' + b + '\"], " &
    ".rails i[data-b=\"' + b + '\"]').forEach(function(i) { " &
    "var unit = i.closest('.unit'), is_beside = !!i.closest('.rails'); " &
    "if (unit.view !== view || " &
    "unit.classList.contains('rest') || !i.getBoundingClientRect().width) return; " &
    "var meet = function(part) { var r = i.getBoundingClientRect(), hit = is_beside ? " &
    "document.elementFromPoint(i.classList.contains('down') ? r.right - 1.5 : r.left + 1.5, " &
    "r.top + part * r.height) : " &
    "document.elementFromPoint(r.left + part * r.width, r.top + r.height / 2); " &
    "return hit && hit.closest('[id=editor]') ? hit : null; }; " &
    "if (!meet(0.5)) i.scrollIntoView({ block: 'center' }); " &
    "[0.1, 0.5, 0.7, 0.9].forEach(function(part) { " &
    "var hit = meet(part); if (!hit) return; n++; " &
    "var met = hit.closest('i[data-b]'); if (!met || met.dataset.b !== b) out++; }); }); " &
    "return [n, out]; })(#)".}
  ## le klani be ro stuzi be le linji pe `bar` poi se viska .e le klani be ro ri poi le korbi cu
  ##     facki pa drata dacti ca lo nu ri zvati ke'a
  ##   .i `bar` cu du pa pagbu be le linji
  ##   .i pa pagbu poi jibni le zunle be pa se sitna cu se pencu ta'i le ni ri clani
  ##       to `#2311D1` toi
  ##   .i ki'u bo ro ju'agri cu kancu ro linji be vo'a to `nodeWhole` toi
  ##   .i `hovered` cu benji pa fasnu le dacti
  ##   .i se ki'u bo ri na viska lo dacti poi gapru le linji
  ##   .i ti muvdu le papri va'o lo nu pa pagbu be le linji na se viska
  ##   .i ti na tcidu pa pagbu be le selci'a poi surla ki'u lo nu le skami na pixra ri ca pa gunka
proc left(node: JsObject) {.importjs: "(function(n) { n.dispatchEvent(new PointerEvent(" &
    "'pointerleave', { pointerType: 'mouse' })); n.dispatchEvent(new MouseEvent('mouseleave')); " &
    "})(#)".}
  ## rinka pa nu le korbi cu cliva le dacti
proc caretLeft(): float {.importjs:
  "(function() { var s = getSelection(); var r = document.createRange(); " &
  "r.setStart(s.focusNode, s.focusOffset); r.collapse(true); var b = r.getClientRects()[0]; " &
  "return b ? b.left : r.getBoundingClientRect().left; })()".}
  ## le stuzi pe le cuxna ne'i le papri ta'i lo mulna'u pe `px`
proc slice(text: cstring, a, b: int): cstring {.importjs: "#.slice(#, #)".}
  ## le pagbu be le selci'a poi zvati `a` bi'o `b`
proc queryIn(node: JsObject, selector: cstring): seq[JsObject]
    {.importjs: "Array.from(#.querySelectorAll(#))".}
  ## ro se ciska poi mapti `selector` ne'i `node`
proc scrolledAt(node: JsObject) {.importjs: "#.scrollIntoView({ block: 'start' })".}
  ## punji `node` le se viska
proc scrolledTop() {.importjs: "window.scrollTo(0, 0)".}
  ## punji le cfari be le papri le se viska


proc described(model: Model): string =
  ## ciska ro valsi .e ro linji pe le se tcidu ta'i lo linji poi le sabji samtci cu ciska ke'a
  for word in model.words:
    result.add "w " & $word.s & " " & $word.e & " " & $word.group & " " & $word.gloss & "\n"
  for bar in model.bars:
    result.add "b " & $bar.category & " " & $bar.first & " " & $bar.last & " " & $bar.parent &
        " " & $bar.height & "\n"


proc shownText(node: JsObject): string =
  ## ro selci'a .e ro linji fanmo ne'i `node` ta'i le porsi
  ##   .i lo selma'o .e lo linji cu se ciska fi `CSS` po'o gi'e na selci'a
  if node.nodeType.to(int) == 3: return $node.data.to(cstring)
  if node.nodeType.to(int) != 1: return ""
  if node.tagName.to(cstring) == "BR":
    return if node.classList.contains(cstring("ph")).to(bool): "" else: "\n"
  for kid in node.childNodes.to(seq[JsObject]): result.add kid.shownText


proc settled() {.async.} =
  ## denpa lo nu le papri cu pixra lo se tcidu pe le ca selci'a
  for k in 0 ..< WAIT_MOST:
    if not isWaiting() and not isUnread(): return
    await nextFrame()


proc drawnUnit(u: int) {.async.} =
  ## punji le pagbu `u` le se viska gi'e denpa lo nu le papri cu pixra ri
  ##   .i le papri cu pixra lo pagbu poi jibni le se viska po'o to `SCREENS_LOADED` toi
  if not unitNth(u).classList.contains(cstring("off")).to(bool): return
  unitNth(u).scrolledAt
  for _ in 0..<WAIT_MOST:
    await nextFrame()
    if not unitNth(u).classList.contains(cstring("off")).to(bool): return
  expectThat false, "part draws once it is in view: " & $u


proc shownAt(offset: int) {.async.} =
  ## punji le pagbu poi vasru le stuzi `offset` le se viska gi'e denpa lo nu le papri cu pixra ri
  var held = 0
  for u, unit in queryAll("#editor .unit"):
    let starts = unit.queryIn("[data-s]")
    if starts.len > 0 and starts[0].opening <= offset: held = u
  await drawnUnit(held)


proc wordNth(i: int): JsObject = nodeWhole(cstring(".w:not(.sign)[data-w=\"" & $i & "\"]"))
  ## le dacti be le valsi poi `i` cu stuna'u ke'a ne'i le mulno selci'a .a `null`
  ##     va'o lo nu ri na se pixra
  ##   .i pa sinxa poi zvati no valsi cu ponse le stuna'u be pa valsi ji'a gi'e na cnita da


proc spanAmissOwn(word: JsObject, bar: int): cstring {.importjs: "(function(w, b) { " &
    "var c = w.closest('.col'), at = c.getBoundingClientRect(), r = { left: at.left, " &
    "right: w.getBoundingClientRect().right, top: at.top, bottom: at.bottom }, foot = r.top + " &
    "1.3 * parseFloat(getComputedStyle(c).fontSize) + parseFloat(getComputedStyle(c)" &
    ".paddingBottom), pieces = Array.from(w.closest('.unit')" &
    ".querySelectorAll('.cell i[data-b=\"' + b + '\"]')).map(function(i) { " &
    "return i.getBoundingClientRect(); }); " &
    "if (w.closest('.unit').querySelector('.rails i[data-b=\"' + b + '\"]" &
    ":not(.down, .resumed, .right)')) return ''; " &
    "if (pieces.some(function(p) { return p.top > r.top && p.bottom < foot + 1 && " &
    "p.left <= r.left + 1.5 && p.right >= r.right - 1.5; })) return ''; " &
    "return [r].concat(pieces).map(function(p) { return [p.left, p.right, p.top, p.bottom]" &
    ".map(Math.round).join(' '); }).join(', '); })(#, #)".}
  ## kunti va'o lo nu pa dacti be le linji `bar` cu clani le mulno valsi bu'u le linji be ri
  ##   .i ji'a kunti va'o lo nu pa dacti be le linji cu jibni le zunle be le pagbu be le valsi
  ##       to `#2311D1` toi
  ##   .i va'o lo drata cusku le stuzi be le valsi .e ro dacti be le linji
  ##   .i `bar` cu kancu ro linji ne'i le ju'agri po'o
  ##   .i pa valsi poi ponse no lerfu cu tordu lo drata gi'e ponse le mintu ni gapru
  ##   .i se ki'u bo `foot` cu se kanji
  ##   .i le tanxe cu vasru ji'a le kunti stuzi poi bavla'i le valsi
  ##   .i se ki'u bo le pritu be le valsi cu se pilno


proc spanAmiss(word: JsObject, bar: int): string =
  ## le srera be lo nu le linji poi `bar` cu stuna'u ke'a ne'i le mulno selci'a cu cnita le
  ##     mulno valsi
  if word.isNull: return "no word"
  $word.spanAmissOwn(bar - word.numbersBefore("bars"))


proc isWide(word: JsObject): bool {.importjs:
    "(#.getBoundingClientRect().width > 0)".}
  ## jdice lo du'u le valsi cu ganra
  ##   .i pa valsi poi pa sinxa po'o cu sinxa ke'a cu ka'e ganra li 0


proc namesDrawn(): Future[Table[int, string]] {.async.} =
  ## le cmene poi ro linji cu ponse ke'a ne'i le se ciska
  ##   .i le cipra cu punji ro pagbu le se viska ja'i le porsi
  var
    names: Table[int, string]
    u = 0
  while not unitNth(u).isNull:
    await drawnUnit(u)
    let before = unitNth(u).numbersBefore("bars")
    for node in unitNth(u).queryIn("[data-b][data-n]"):
      names[before + parseInt($node.getAttribute("data-b").to(cstring))] =
          $node.getAttribute("data-n").to(cstring)
    inc u
  scrolledTop()
  return names


proc numberTaught(node: JsObject, name: cstring): int =
  ## le stuna'u ne'i le mulno selci'a pe le valsi .a le linji poi `node` pe le ctuca cu sinxa ke'a
  ##   .i le ctuca cu kancu ro valsi .e ro linji ne'i pa ju'agri
  ##   .i ro dacti pe le ju'agri poi le se cuxna cu zvati ke'a cu se carmi ta'i `.hl`
  DOCUMENT.querySelector("#editor .hl").numbersBefore(if name == "data-b": cstring("bars")
      else: cstring("words")) + parseInt($node.getAttribute(name).to(cstring))


proc chosenKey(): string =
  ## le valsi .a le linji poi le ctuca cu skicu ke'a ta'i zoi gy. w3 .gy. .a zoi gy. b5 .gy.
  let head = DOCUMENT.querySelector("#lesson [data-chosen]")
  if head.isNull: return ""
  let key = $head.getAttribute("data-chosen").to(cstring)
  key[0] & $(DOCUMENT.querySelector("#editor .hl").numbersBefore(if key[0] == 'b': cstring("bars")
      else: cstring("words")) + parseInt(key[1..^1]))


proc pathBars(): seq[int] =
  ## ro linji poi le ctuca cu jarco ke'a ne'i le pritu be le stedu ta'i le porsi
  for button in queryAll("#lesson .path button"): result.add button.numberTaught("data-b")


proc partKeys(): seq[string] =
  ## ro pagbu poi le ctuca cu jarco ke'a ta'i zoi gy. w3 .gy. .a zoi gy. b5 .gy.
  for item in queryAll("#lesson ol li"):
    result.add(if item.getAttribute("data-b").isNull: "w" & $item.numberTaught("data-p")
        else: "b" & $item.numberTaught("data-b"))


proc shownLesson(selector: cstring): string =
  ## le selci'a pe le pamoi dacti pe le ctuca poi mapti `selector`
  let node = DOCUMENT.querySelector(cstring("#lesson " & $selector))
  if node.isNull: "" else: $node.textContent.to(cstring)


proc isLessonShut(): bool =
  ## jdice lo du'u ge no karda cu kalri gi le papri cu ctuca lo nu cuxna
  chosenKey() == "" and
      $DOCUMENT.querySelector(START_LESSON).textContent.to(cstring) == TEXT_START


proc lessonOpened() =
  ## kalri le karda be le pamoi valsi
  ##   .i ki'u bo pa karda poi ca kalri po'o cu ctuca le valsi poi le pevycpu cu zvati ke'a
  ##       to `#1920` toi
  ##   .i pa selci'a poi vasru no valsi cu kalri no da
  let word = DOCUMENT.querySelector("#editor [data-w]")
  if not word.isNull: discard word.click()


proc shownLessons(selector: cstring): seq[string] =
  ## le selci'a pe ro dacti pe le ctuca poi mapti `selector` ta'i le porsi
  for node in queryAll(cstring("#lesson " & $selector)): result.add $node.textContent.to(cstring)


func parted(model: Model, bar: int): seq[string] =
  ## ro pagbu be pa linji ta'i le porsi pe le se ciska
  ##   .i pa pagbu cu du pa linji poi le linji cu vasru ke'a .a pa valsi poi no ri cu vasru
  var starts: seq[(int, string)]
  for k, kid in model.bars:
    if kid.parent == bar: starts.add (kid.first, "b" & $k)
  for word in model.bars[bar].first .. model.bars[bar].last:
    var is_held = false
    for kid in model.bars:
      if kid.parent == bar and kid.first <= word and word <= kid.last: is_held = true
    if not is_held: starts.add (word, "w" & $word)
  starts.sort(proc(a, b: (int, string)): int = cmp(a[0], b[0]))
  for (_, key) in starts: result.add key


proc isSound(model: Model): bool =
  ## jdice lo du'u ro valsi .e ro linji pe le se tcidu cu drani
  ##   .i ro valsi cu vasru su'o pa lerfu gi'e lidne le bavla'i valsi gi'e mintu le pagbu be le
  ##       selci'a
  ##   .i ro linji cu vasru su'o pa valsi
  ##   .i le mamta be ro linji cu lidne ri
  var after = 0
  for word in model.words:
    if word.s >= word.e or word.s < after or word.e > model.text.len: return false
    if word.text != model.text.slice(word.s, word.e): return false
    after = word.e
  for k, bar in model.bars:
    if bar.first > bar.last or bar.last >= model.words.len or bar.parent >= k: return false
  true


proc runSuite() {.async.} =
  ## cipra le papri ne'i `Chromium`
  let
    is_refused = DOCUMENT.body.dataset.mode.to(cstring) == MODE_REFUSED
    is_lettered = DOCUMENT.body.dataset.mode.to(cstring) == MODE_LETTERS
  report "[Suite] Internal: Text layers of editor page" &
      (if is_refused: ", worker refused" elif is_lettered: ", zbalermorna" else: "")
  var failures = countFailures()

  template ended(name: string) =
    report "  [" & (if countFailures() > failures: "FAILED" else: "OK") & "] " & name
    failures = countFailures()

  # le papri cu tcidu le vreji be ro se cuxna ca lo nu cfari
  if is_lettered:
    storedTo(KEY_SETTINGS, cstring(TEXT_FIRST.written(CHOICES_FIRST, CHOICES_FIRST.picked(
        Action.Letters, "zbalermorna"))))
  wiredPage()
  started(scriptText())
  # le gunka cu tcidu le pamoi selci'a be le papri
  #   .i se ki'u bo le se spuda cu ka'e basti pa se cipra pu lo nu ri mulno
  for k in 0 ..< WAIT_MOST:
    if not isWaiting() and not isUnread(): break
    await nextFrame()
  expectThat not isAsking(), "page reads its first text in bounded count of frames"
  if is_lettered:
    expectThat "Zbalermorna" in $DOCUMENT.querySelector("#editor .w").family,
        "page starts in zbalermorna"
  # ro linji cu jarco le klesi be vo'a to `writeCasesLayers` toi
  discard DOCUMENT.querySelector("[data-value=\"role\"]").click()
  let
    editor = DOCUMENT.getElementById("editor")
    count = readServed(DIRECTORY_CASES & "count.text").strip.parseInt
  var texts, expectations, meanings, kinds, nifs, trees: seq[string]
  for k in 0 ..< count:
    texts.add readServed(DIRECTORY_CASES & $k & ".text")
    expectations.add readServed(DIRECTORY_CASES & $k & ".layers")
    meanings.add readServed(DIRECTORY_CASES & $k & ".meanings")
    kinds.add readServed(DIRECTORY_CASES & $k & ".kinds")
    nifs.add readServed(DIRECTORY_CASES & $k & ".nif")
    trees.add readServed(DIRECTORY_CASES & $k & ".tree")
  expectThat count >= COUNT_CASES_LEAST, "backend serves " & $COUNT_CASES_LEAST & " cases"
  var count_beside = 0  # ro valsi poi lamji pa linji gi'e se cipra
  for k, text in texts:
    let model = cstring(text).toModel
    expectThat model.described == expectations[k], "page folds as native build: " & text
    scrolledTop()
    drawn(model, none((int, int, bool)))
    await nextFrame()
    expectThat editor.shownText == text, "box holds text alone: " & text
    for i, word in model.words:
      await shownAt(word.s)
      let
        node = nodeWhole(cstring("[data-w=\"" & $i & "\"]"))
        is_classed = not node.isNull and
            node.classList.contains(cstring(CLASS_GROUP[word.group])).to(bool)
      expectThat is_classed, "word " & $i & " takes class of its group: " & text
    for b, bar in model.bars:
      for i in bar.first .. bar.last:
        await shownAt(model.words[i].s)
        let amiss = wordNth(i).spanAmiss(b)
        expectThat amiss.len == 0, "bar " & $b & " reaches word " & $i & "; got `" & amiss &
            "`: " & text
      for i in [bar.first - 1, bar.last + 1]:
        if i notin 0 .. model.words.high: continue
        let node = wordNth(i)
        if node.isNull or not node.isWide: continue
        inc count_beside
        expectThat node.spanAmiss(b).len > 0, "bar " & $b & " ends before word " & $i & ": " & text
  scrolledTop()
  expectThat count_beside >= COUNT_BESIDE_LEAST, "words beside bars meet floor: " & $count_beside
  ended "Page folds each case as native build does, and draws each bar under each word of it, or " &
      "beside it, alone"

  for k, text in texts:
    let nif = text.nifRead
    expectThat nif == nifs[k], "page reads NIF native build gives: " & text
    expectThat text.treeRead == trees[k],
        "tree draws as native build draws: " & text
  ended "Tree of each case takes NIF and drawing that native build gives"

  for text in texts:
    drawn(cstring(text).toModel, none((int, int, bool)))
    for offset in 0 .. cstring(text).len:
      let (node, at) = toPoint(offset)
      expectThat toOffset(node, at) == offset, "offset " & $offset & " maps back: " & text
  ended "Each offset of text maps to place of page, and back to itself"

  var random_edits = initRand(SEED)
  for text in texts:
    let model = cstring(text).toModel
    for k in 0 ..< COUNT_EDITS:
      let
        source = cstring(text)
        a = random_edits.rand(source.len)
        b = a + random_edits.rand(source.len - a)
        inserted = cstring(random_edits.sample(LETTERS))
        goal = source.slice(0, a) & inserted & source.slice(b, source.len)
        (low, high, put) = diff(source, goal)
      expectThat source.slice(0, low) & put & source.slice(high, source.len) == goal,
          "diff rebuilds text it reaches: " & $goal
      let moved = model.shifted(low, high, put, goal)
      expectThat moved.isSound, "edit keeps words and bars sound: " & $goal
      # pa valsi poi zvati lo bartu be le cenba cu stali le sinxa .e le valsi poi ke'a se tcidu
      #     ta'i ke'a
      let d = put.len - (high - low)
      for word in model.words:
        if word.sign_s < 0 or word.e <= word.s or not (word.e < low or word.s > high): continue
        let
          shift = if word.e < low: 0 else: d
          kept = moved.words.filterIt(it.s == word.s + shift and it.e == word.e + shift)
        expectThat kept.len == 1 and kept[0].sign_s == word.sign_s + shift and
            kept[0].sign_e == word.sign_e + shift and kept[0].spoken == word.spoken,
            "edit keeps sign and spoken word of each word it leaves: " & $goal
  ended "Each edit keeps each word on its letters and each bar on its words"

  # pa cenba cu stali le cmavo be `SE` pe pa brivla va'o lo nu ri stali ro valsi pe ke'a
  #   .i pa cenba poi vimcu le cmavo be `SE` cu vimcu ri
  let converted = cstring(TEXT_CONVERTED).toModel(true)
  expectThat converted.converted.len == 1, "model holds se of klama"
  for (low, high, put) in [(0, 0, cstring("do ")), (11, 11, cstring(" do"))]:
    let
      goal = cstring(TEXT_CONVERTED).slice(0, low) & put &
          cstring(TEXT_CONVERTED).slice(high, TEXT_CONVERTED.len)
      moved = converted.shifted(low, high, put, goal)
    expectThat moved.converted.len == 1 and
        $moved.words[moved.converted[0].first].spoken == "se" and
        $moved.words[moved.converted[0].head].spoken == "klama" and
        moved.converted[0].conversions == @[2], "edit keeps se of klama on its words: " & $goal
  let gone = converted.shifted(3, 6, cstring(""), cstring("mi klama"))
  expectThat gone.converted.len == 0, "edit that takes se away takes its conversion away"
  ended "Each edit keeps conversion of each brivla while its words stay"

  drawn(cstring("").toModel, none((int, int, bool)))
  editor.focused
  selected(0, 0)
  var written = ""
  for letter in TYPED:
    editor.inputted("insertText", cstring($letter))
    written.add letter
    expectThat editor.shownText == written, "box holds what was typed: " & written
    let chosen = selectionOffsets()
    expectThat chosen.isSome and chosen.get[0] == written.len and chosen.get[1] == written.len,
        "caret stands after what was typed: " & written
  # le romoi valsi pe `TYPED` cu mulno ca lo nu le cuxna cu cliva le se ciska to `#1489D7` toi
  editor.unfocused
  await settled()
  expectThat $current().text == TYPED, "page reads text typed"
  expectThat not isUnread(), "page draws its own reading of text typed"
  expectThat current().bars.len > 0, "text typed takes bars"
  expectThat current().places.len > 0, "page reads places of text typed, which it shows"
  if is_refused:
    expectThat not isWorking() and answersTaken() == 0, "page reads where it refuses worker"
  else:
    expectThat isWorking() and answersTaken() > 0, "worker reads what was typed"
  editor.focused
  selected(TYPED.len, TYPED.len)
  editor.inputted("deleteContentBackward", "")
  expectThat editor.shownText == TYPED[0 ..< ^1], "erase removes letter before caret"
  editor.pasted(PASTED)
  expectThat editor.shownText == TYPED[0 ..< ^1] & PASTED, "paste puts its text at caret"
  editor.inputted("historyUndo", "")
  expectThat editor.shownText == TYPED[0 ..< ^1], "undo takes paste away"
  editor.inputted("historyRedo", "")
  expectThat editor.shownText == TYPED[0 ..< ^1] & PASTED, "redo puts paste back"
  await settled()
  ended "Typing, erasing, paste, undo and redo keep text and caret, and page reads what was typed"

  # pa nu danre pa batke cu punji le lerfu ne'i le valsi ca le nu ri fasnu
  #   .i ku'i le linji cu se pixra ba lo nu le valsi cu mulno to `#1489D7` toi
  #   .i se ki'u bo pa nu danre pa batke cu denpa no nu pixra le linji
  drawn(cstring(TEXT_KEYED).toModel, none((int, int, bool)))
  await settled()
  editor.focused
  let
    word_keyed = DOCUMENT.querySelector("#editor .w[data-w=\"0\"]")
    unit_keyed = DOCUMENT.querySelector("#editor .unit")
    spoken_keyed = $word_keyed.textContent.to(cstring)
    at_keyed = spoken_keyed.len
  selected(at_keyed, at_keyed)
  editor.inputted("insertText", "x")
  expectThat $word_keyed.textContent.to(cstring) == spoken_keyed & "x",
      "key puts its letter in its word at once: " & $word_keyed.textContent.to(cstring)
  expectThat DOCUMENT.querySelector("#editor .unit") == unit_keyed and
      DOCUMENT.querySelector("#editor .w[data-w=\"0\"]") == word_keyed, "key draws no bar at once"
  let caret_keyed = selectionOffsets()
  expectThat caret_keyed.isSome and caret_keyed.get[0] == at_keyed + 1 and
      caret_keyed.get[1] == at_keyed + 1, "caret stands after letter: " & $caret_keyed
  editor.inputted("insertText", "y")
  expectThat $word_keyed.textContent.to(cstring) == spoken_keyed & "xy" and
      DOCUMENT.querySelector("#editor .w[data-w=\"0\"]") == word_keyed, "next key puts its " &
      "letter at once too"
  expectThat $current().text == spoken_keyed & "xy" & TEXT_KEYED[at_keyed ..^ 1],
      "page holds text typed at once: " & $current().text
  # pa nu cuxna pa drata dacti cu mulno le valsi to `#1489D7` toi
  #   .i le cipra cu xruti le cuxna ki'u lo nu le papri cu punji le korbi ca lo nu ri se cuxna po'o
  editor.unfocused
  editor.focused
  await settled()
  # le papri cu basti le dacti be le valsi po'o gi'e jgari le dacti be le pagbu to `#1489` toi
  proc isKeyedDrawn(): bool =
    let word = DOCUMENT.querySelector("#editor .w[data-w=\"0\"]")
    not word.isNull and word != word_keyed
  for k in 0..<FRAMES_ENDED:
    if isKeyedDrawn(): break
    await nextFrame()
  expectThat isKeyedDrawn(), "bars draw within `" &
      $FRAMES_ENDED & "` frames once word ends"
  expectThat editor.shownText == spoken_keyed & "xy" & TEXT_KEYED[at_keyed ..^ 1],
      "draw of bars shows text typed: " & editor.shownText
  let caret_drawn = selectionOffsets()
  expectThat caret_drawn.isSome and caret_drawn.get[0] == at_keyed + 2,
      "draw of bars keeps caret: " & $caret_drawn
  ended "Key puts its letter in its word at once, and bars draw once word ends"

  # lo se tcidu pe lo pu selci'a poi klama ba lo mupli cu basti no da
  let
    sample = sampleNamed(NAME_SHORT)
    wanted = sample.getAttribute("data-sample").to(cstring)
  selected(current().text.len, current().text.len)
  editor.inputted("insertText", "a")
  discard sample.click()
  await settled()
  for _ in 0 ..< 30: await nextFrame()
  expectThat current().text == wanted, "sample stands after answer of text before it"
  expectThat not isUnread(), "page draws its own reading of sample"
  expectThat $wanted in texts and current().described == expectations[texts.find($wanted)],
      "page draws reading of sample, not of text before"
  ended "Answer of text before a sample never stands in place of reading of sample"

  # lo se tcidu poi klama ca lo nu basti cu na se cirko
  selected(current().text.len, current().text.len)
  editor.inputted("insertText", " ")
  editor.fired("compositionstart")
  for _ in 0 ..< WAIT_MOST:
    if not isWaiting(): break
    await nextFrame()
  editor.fired("compositionend")
  await settled()
  expectThat not isUnread(), "page reads text after composition that changed nothing"
  ended "Answer that comes while input method composes is read once composition ends"

  # le cuxna cu muvdu gapru ja'i le stuzi poi ri ca zvati
  #   .i ri na muvdu ja'i lo stuzi poi ri pu zvati
  drawn(cstring(texts[0]).toModel, none((int, int, bool)))
  editor.focused
  selected(1, 1)
  editor.pressed("ArrowDown")
  await nextFrame()
  selected(8, 8)
  await nextFrame()
  let goal_left = caretLeft()
  editor.pressed("ArrowDown")
  await nextFrame()
  expectThat abs(caretLeft() - goal_left) <= REACH_MOST,
      "vertical move keeps place that caret took last: " & $caretLeft() & " for " & $goal_left
  ended "Caret moves up and down from place it took last, never from place before"

  # le ctuca poi ca kalri cu skicu le valsi poi le pevycpu cu zvati ke'a
  drawn(cstring(texts[0]).toModel, none((int, int, bool)))
  await nextFrame()
  expectThat isLessonShut(), "page opens with its call to point"
  var (glosses_read, glosses_parts) = (0, 0)
  for k, text in texts:
    let
      model = cstring(text).toModel
      found = meanings[k].split('\n')
      problemed = model.problems
    scrolledTop()
    drawn(model, none((int, int, bool)))
    await nextFrame()
    # pa linji poi jibni le zunle be pa se sitna cu ponse le cmene be vo'a bu'u re pagbu po'o
    #   .i se ki'u bo ro cmene cu se tcidu pu lo nu cuxna
    let names = await namesDrawn()
    lessonOpened()
    for i, word in model.words:
      await shownAt(word.s)
      nodeWhole(cstring("[data-w=\"" & $i & "\"]")).hovered
      let expected = found[i].split('\t')
      expectThat chosenKey() == "w" & $i, "lesson takes word under pointer: " & $word.text
      # pa valsi poi srera cu kalri le karda be le srera to le cimoi pixra pe `D1 c` toi
      if i in problemed:
        expectThat shownLesson(".problem .title") ==
            problemTitle(Language.English, $word.text, word.refusal >= 0),
            "problem word opens card of its problem: " & $word.text
        continue
      expectThat shownLesson(".titles .title") == expected[0] and shownLesson(".titles .kind") ==
          KINDS[Group(word.group)][Language.English] & " · " & wordClass($word.gloss),
          "card names word, or digit or sign that stands for it, its group and class: " &
          $word.text
      expectThat shownLessons(".meaning") == expected[5 .. ^1],
          "word takes meaning native build gives it, for each word of its sign: " & $word.text
      expectThat shownLesson(".entry p:not(.credit)") == expected[3],
          "entry of word holds definition native build gives it: " & $word.text
      # pa lujvo cu jarco pa linji ro pagbu .e le glico valsi be ri to `#1415D2 b` toi
      expectThat shownLesson(".parts .heading") ==
          (if expected[2].len > 0: CAPTIONS[Caption.Parts][Language.English] else: "") and
          shownLessons(".parts .part") == (if expected[2].len > 0: expected[2].split(" | ")
          else: @[]),
          "lujvo takes row of word and gloss for each of its rafsi, and other word none: " &
          $word.text
      # pa lujvo poi le liste na vasru ke'a cu jarco le glico valsi be ro pagbu to `#1415D1 b` toi
      #   .i pa valsi poi pa sinxa cu sinxa ke'a cu zvati le korbi be pa drata valsi
      if word.sign_s < 0:
        let column = nodeWhole(cstring("[data-w=\"" & $i & "\"]")).closest(
            cstring(".col"))
        expectThat $column.querySelector(".ann").getAttribute("data-english").to(cstring) ==
            expected[4], "word takes gloss under it that native build gives, and unlisted lujvo " &
            "glosses of its parts: " & $word.text
        inc glosses_read
        if " + " in expected[4]: inc glosses_parts
      var holding: seq[int]
      for b, bar in model.bars:
        if bar.first <= i and i <= bar.last: holding.add b
      holding.sort(proc(a, b: int): int = cmp(model.bars[a].height, model.bars[b].height))
      expectThat pathBars() == holding,
          "path names each bar that holds word, from word outward: " & $word.text
      for button in queryAll("#lesson .path button"):
        let bar = button.numberTaught("data-b")
        expectThat $button.textContent.to(cstring) == names.getOrDefault(bar),
            "bar of path takes name it takes under text: " & $word.text
      expectThat partKeys().len == 0, "word lists no parts: " & $word.text
  expectThat glosses_read >= COUNT_GLOSSES_LEAST and glosses_parts >= COUNT_GLOSSES_PARTS_LEAST,
      "cases hold " & $COUNT_GLOSSES_LEAST & " glosses under words and " &
      $COUNT_GLOSSES_PARTS_LEAST & " of parts; got `" & $glosses_read & "` and `" &
      $glosses_parts & "`"
  scrolledTop()
  ended "Lesson teaches word under pointer, its meaning and each bar that holds it as path"

  # lo sinxa poi zvati no valsi cu cuxna le pamoi valsi pe vo'a
  #   .i `Architect` jdice la'e di'u bu'u `#1101` ta'i `D3 a`
  var signs_drawn = 0
  for k, text in texts:
    let model = cstring(text).toModel
    scrolledTop()
    drawn(model, none((int, int, bool)))
    await nextFrame()
    lessonOpened()
    for i, word in model.words:
      if word.sign_s < 0 or model.words.anyIt(it.s == word.sign_s and it.e == word.sign_e):
        continue
      await shownAt(word.s)
      var first = i  # le pamoi valsi pe le sinxa
      while first > 0 and model.words[first - 1].sign_s == word.sign_s and
          model.words[first - 1].sign_e == word.sign_e: dec first
      let node = nodeWhole(cstring(".sign[data-w=\"" & $first & "\"]"))
      expectThat not node.isNull and
          $node.textContent.to(cstring) == $model.text.slice(word.sign_s, word.sign_e),
          "sign that lies in no word draws with its first word: " & text
      if node.isNull: continue
      node.hovered
      expectThat chosenKey() == "w" & $first, "pointer on sign teaches its first word: " & text
      if i == first: inc signs_drawn
  expectThat signs_drawn >= COUNT_SIGNS_LEAST,
      "cases hold " & $COUNT_SIGNS_LEAST & " signs that lie in no word"
  scrolledTop()
  ended "Sign that lies in no word takes pointer, and teaches each word it stands for"

  var (parts_glossed, points_met) = (0, 0)
  for k, text in texts:
    let
      model = cstring(text).toModel
      taught = kinds[k].split('\n')
    scrolledTop()
    drawn(model, none((int, int, bool)))
    await nextFrame()
    # le papri cu pixra lo pagbu poi jibni le se viska po'o
    #   .i se ki'u bo le cmene be ro linji cu se tcidu pu lo nu le cipra cu pencu lo linji
    let names = await namesDrawn()
    lessonOpened()
    for b, bar in model.bars:
      await shownAt(model.words[bar.first].s)
      let points = nodeWhole(cstring(".cell [data-b=\"" & $b & "\"]")).pointsAmiss
      expectThat points[1] == 0, "pointer meets bar at each place of its line; got `" &
          $points[1] & "` places amiss of `" & $points[0] & "`: " & text
      points_met += points[0]
      nodeWhole(cstring(".cell [data-b=\"" & $b & "\"]")).hovered
      let
        lesson_kind = LESSON_KIND[Category(bar.category)]
        expected = taught[b].split('\t')
      var
        above: seq[int]
        parent = bar.parent
      while parent >= 0:
        above.add parent
        parent = model.bars[parent].parent
      expectThat chosenKey() == "b" & $b, "lesson takes bar under pointer: " & text
      expectThat shownLesson(".titles .kind > span:first-child") == lesson_kind.lojban and
          b in names and lesson_kind.lojban == names.getOrDefault(b),
          "bar takes Lojban name it takes under text: " & text
      expectThat shownLesson(".titles .kind > span:last-child") == expected[0] and
          shownLesson(".meaning") == expected[1],
          "bar takes English name and text native build gives it: " & text
      expectThat pathBars() == above, "path names each bar that holds bar, from bar outward: " &
          text
      expectThat shownLesson("q.words") ==
          $model.text.slice(model.words[bar.first].s, model.words[bar.last].e),
          "lesson quotes words of bar: " & text
      for button in queryAll("#lesson .path button"):
        let held = button.numberTaught("data-b")
        expectThat held in names and $button.textContent.to(cstring) == names.getOrDefault(held),
            "bar of path takes name it takes under text: " & text
      expectThat partKeys() == model.parted(b), "lesson lists parts of bar in order: " & text
      for item in queryAll("#lesson ol li"):
        let part = item.getAttribute("data-b")
        if part.isNull:
          let
            w = item.numberTaught("data-p")
            fields = meanings[k].split('\n')[w].split('\t')
            # pa lujvo poi le liste na vasru ke'a cu jarco le glico valsi be ro pagbu
            #   .i se ki'u bo pa linji pe le karda be pa linji cu jarco le glico valsi poi le cnita
            #       cu jarco ke'a
            shown = if fields[1].endsWith(MEANING_NONE) and fields[4].len > 0:
                fields[1].replace(MEANING_NONE, fields[4])
              else: fields[1]
          expectThat $item.querySelector(".en").textContent.to(cstring) == shown,
              "word part takes gloss native build gives it, and unlisted lujvo glosses of its " &
              "parts: " & text
          if shown != fields[1]: inc parts_glossed
          expectThat $item.querySelector("b").textContent.to(cstring) == $model.words[w].text and
              $item.querySelector(".sel").textContent.to(cstring) == $model.words[w].gloss,
              "word part names word and its selma'o: " & text
        else:
          let
            p = item.numberTaught("data-b")
            name = names.getOrDefault(p)
          expectThat p in names and $item.querySelector(".kind").textContent.to(cstring) == name and
              $item.querySelector(".en").textContent.to(cstring) == taught[p].split('\t')[0] and
              $item.querySelector(".what").textContent.to(cstring) == taught[p].split('\t')[1],
              "bar part takes names and text native build gives it: " & text
          expectThat $item.querySelector("q").textContent.to(cstring) ==
              $model.text.slice(model.words[model.bars[p].first].s,
              model.words[model.bars[p].last].e), "bar part quotes its words: " & text
  expectThat parts_glossed >= COUNT_GLOSSES_PARTS_LEAST,
      "cases hold " & $COUNT_GLOSSES_PARTS_LEAST & " word parts glossed by their parts; got `" &
      $parts_glossed & "`"
  expectThat points_met >= COUNT_POINTS_LEAST, "pointer reads at least `" & $COUNT_POINTS_LEAST &
      "` places of bars; got `" & $points_met & "`"
  scrolledTop()
  ended "Lesson teaches bar under pointer, its text, each bar that holds it, and each part of it"

  # pa nu samcu'a pa pagbu .a pa linji pe le pritu cu muvdu le ctuca
  let
    model = cstring(texts[0]).toModel
    deep = block:
      var found = -1
      for b, bar in model.bars:
        if found < 0 and bar.parent >= 0 and model.parted(b).len > 1: found = b
      found
  drawn(model, none((int, int, bool)))
  await nextFrame()
  expectThat deep >= 0, "first case holds bar with parent and parts"
  discard nodeWhole(cstring(".cell [data-b=\"" & $deep & "\"]")).click()
  editor.firstElementChild.left
  let first_part = model.parted(deep)[0]
  discard DOCUMENT.querySelector("#lesson ol li").click()
  expectThat chosenKey() == first_part, "click on part moves lesson to it"
  DOCUMENT.querySelector("#editor [data-w=\"0\"]").hovered
  editor.firstElementChild.left
  expectThat chosenKey() == first_part, "part clicked stays once pointer leaves text"
  let outer = block:
    var found = -1
    for b in 0 ..< model.bars.len:
      if found < 0 and model.parted(b).anyIt(it[0] == 'b'): found = b
    found
  expectThat outer >= 0, "first case holds bar with bar among its parts"
  discard nodeWhole(cstring(".cell [data-b=\"" & $outer & "\"]")).click()
  editor.firstElementChild.left
  let
    row = DOCUMENT.querySelector("#lesson ol li[data-b]")
    picked = "b" & $row.getAttribute("data-b").to(cstring)
  discard row.click()
  expectThat chosenKey() == picked, "click on bar part moves lesson to it"
  editor.firstElementChild.left
  expectThat chosenKey() == picked, "bar part clicked stays once pointer leaves text"
  expectThat not nodeWhole(cstring("[data-b=\"" & picked[1 .. ^1] &
      "\"].hl")).isNull, "bar part clicked lights its bar under text"
  var root = deep
  while model.bars[root].parent >= 0: root = model.bars[root].parent
  discard DOCUMENT.querySelector(cstring("#lesson .path button[data-b=\"" & $root & "\"]")).click()
  expectThat chosenKey() == "b" & $root, "click on bar of path moves lesson to it"
  expectThat pathBars().len == 0, "bar that no bar holds takes no path"
  let inner = block:
    var found = -1
    for b, bar in model.bars:
      if found < 0 and bar.parent >= 0 and model.parted(b).anyIt(it[0] == 'b'): found = b
    found
  expectThat inner >= 0 and chosenKey() != "b" & $inner,
      "first case holds bar with parent and bar among its parts"
  discard nodeWhole(cstring(".cell [data-b=\"" & $inner & "\"]")).click()
  editor.firstElementChild.left
  expectThat chosenKey() == "b" & $inner, "click on bar under text moves lesson to it"
  for selector in ["#lesson .titles .kind > span:first-child", "#lesson .path button",
      "#lesson li .kind", "#lesson li q", "#lesson q.words"]:
    let found = queryAll(cstring(selector))
    expectThat found.len > 0 and found.allIt(not it.getAttribute("lang").isNull and
        $it.getAttribute("lang").to(cstring) == "jbo"),
        "Lojban of lesson takes its language: " & selector
  let keyed = DOCUMENT.querySelector("#lesson ol li")
  expectThat not keyed.isNull, "lesson of bar lists its parts"
  if not keyed.isNull:
    let pressed_key =
      if keyed.getAttribute("data-b").isNull: "w" & $keyed.getAttribute("data-p").to(cstring)
      else: "b" & $keyed.getAttribute("data-b").to(cstring)
    keyed.pressed("Enter")
    expectThat chosenKey() == pressed_key, "Enter on part moves lesson to it"
  let kept = chosenKey()
  discard DOCUMENT.querySelector("#lesson .meaning").click()
  expectThat chosenKey() == kept, "click inside lesson keeps it"
  ended "Click on part or on bar of path moves lesson to it"

  # le ctuca cu stali ba lo nu samcu'a
  drawn(cstring(texts[0]).toModel, none((int, int, bool)))
  await nextFrame()
  let chosen = DOCUMENT.querySelector("#editor [data-w=\"1\"]")
  chosen.hovered
  discard chosen.click()
  editor.firstElementChild.left
  expectThat chosenKey() == "w1", "lesson stays on word clicked once pointer leaves"
  discard chosen.click()
  editor.firstElementChild.left
  expectThat isLessonShut(), "second click lets lesson go"
  let bar = DOCUMENT.querySelector("#editor .cell [data-b=\"0\"]")
  bar.hovered
  discard bar.click()
  editor.firstElementChild.left
  expectThat chosenKey() == "b0", "lesson stays on bar clicked once pointer leaves"
  discard bar.click()
  editor.firstElementChild.left
  expectThat isLessonShut(), "second click on bar lets lesson go"
  ended "Click keeps lesson on its word or bar once pointer leaves, and second click lets it go"

  let credit = $DOCUMENT.querySelector("#about .credit").textContent.to(cstring)
  for part in CREDIT:
    expectThat part in credit.splitWhitespace.join(" "), "credit holds: " & part
  ended "Credit names group and its address, says lists are preliminary, and names group as source"

  # le prosa pe `Wikipedia` poi mupli cu se cmene gi'e se judri gi'e se crujva to `#1382D5 b` toi
  let credit_article = DOCUMENT.getElementById("credit-article")
  expectThat not credit_article.isNull, "menu credits article sample"
  if not credit_article.isNull:
    let
      text_article = ($credit_article.textContent.to(cstring)).splitWhitespace.join(" ")
      anchors = credit_article.querySelectorAll("a")
      links = toSeq(0..<anchors.length.to(int)).mapIt($anchors[it].getAttribute("href").to(cstring))
    for part in CREDIT_ARTICLE:
      expectThat part in text_article, "credit of article holds: " & part
    for link in LINKS_ARTICLE:
      expectThat link in links, "credit of article links: " & link & " in " & $links
  expectThat queryAll("[data-sample]").anyIt($it.textContent.to(cstring) == CREDIT_ARTICLE[0]),
      "samples offer article"
  ended "Credit of article sample names article, links its revision, history and licence"

  # pa nu pagre pa tricu cu fukpi no liste be lo jgena to `VII.1` toi
  #   .i ro jgena be pa selci'a cu zvati pa liste
  #   .i se ki'u bo pa nu fukpi ca ro nu pagre cu fukpi ro jgena be le mulno selci'a
  block:
    var words, copies, nodes: int
    for k, text in texts:
      let
        module = nifs[k].readModule
        reading = text.readTextMarked
      copiesWatched()
      discard draw.whole(module, draw.parts(module))
      nodes += reading.tree.counted
      copies += copiesCounted()
      words += reading.occurrences.len
    report "  Words, nodes, copies: `" & $(words, nodes, copies) & "`."
    expectThat words > 0 and nodes > words, "cases give trees to walk"
    expectThat copies <= COPIES_WORD_MOST * words, "walk of tree copies few values for each " &
        "word; got `" & $copies & "` for `" & $words & "` words"
  ended "Walk of tree by page copies no child whole"

  # le papri cu fendi le selci'a ta'i `RegExp`
  #   .i le gunka cu fendi le selci'a ta'i `toParagraphs`
  #   .i ro ju'agri cu mintu va'o ro re nu fendi to `#1489D10 b` toi
  #   .i ki'u bo le papri cu basti pa ju'agri le se tcidu poi le gunka cu benji
  #   .i le cipra cu cipra ro selci'a poi `LENGTH_CUT` cu zmadu ja dunli le ni clani be ke'a
  var
    texts_cut = @[""]
    (count_cut, first_layer) = (0, 0)
    amiss_cut: seq[string]
  for length in 1..LENGTH_CUT:
    let last_layer = texts_cut.high
    for k in first_layer..last_layer:
      for letter in LETTERS_CUT: texts_cut.add texts_cut[k] & letter
    first_layer = last_layer + 1
  for text in texts_cut:
    let paragraphs = text.toParagraphs
    var starts = @[0]
    for k in 1..<paragraphs.len: starts.add paragraphs[k].a
    if paragraphs.len > 1: inc count_cut
    if cstring(text).startsParagraph != starts: amiss_cut.add text.escape
  expectThat amiss_cut.len == 0, "page cuts text where worker cuts it; got `" & $amiss_cut.len &
      "` texts of `" & $texts_cut.len & "` that differ, first: " &
      (if amiss_cut.len > 0: amiss_cut[0] else: "")
  expectThat count_cut >= COUNT_CUT_LEAST, "at least `" & $COUNT_CUT_LEAST & "` texts hold " &
      "two paragraphs or more; got `" & $count_cut & "`"
  ended "Page cuts each short text into paragraphs where worker cuts it"

  # pa ju'agri poi se tcidu ta'i ro jufra cu mintu le ju'agri poi se tcidu ta'i lo mulno
  #   .i ro mupli cu se cipra ta'i lo mulno gi'e lidne lo cunso ju'agri
  #   .i pa jufra poi skicu no sumti cu ponse pa sumti poi no linji cu mapti ke'a va'o lo srera
  #   .i ca la'e di'u le genturfa'i cu dunda li -1 .a le mulno selci'a
  func isSamePlace(a, b: PlaceView): bool =
    ## jdice lo du'u re stuzi cu mintu kei .a lo du'u le pamoi cu ponse no sumti
    a == b or (a.first < 0 and a.head == b.head and a.place == b.place)
  proc partedAmiss(text: string): Option[string] =
    ## le pagbu be le se tcidu poi na mintu .a no da va'o lo nu le ju'agri na fendi
    let (parted, whole) = (cstring(text).toModelParted, cstring(text).toModel(true))
    if parted.isNone: return none(string)
    template model: untyped = parted.get
      ## datcme le se tcidu ta'i ro jufra
    let is_placed = model.places.len == whole.places.len and
        toSeq(0..<whole.places.len).allIt(isSamePlace(model.places[it], whole.places[it]))
    some(
      if model.words != whole.words: "words"
      elif model.bars != whole.bars or model.rows != whole.rows: "bars"
      elif model.stops != whole.stops: "stops"
      elif not is_placed or model.converted != whole.converted: "places"
      elif model.nodes != whole.nodes or model.sentences != whole.sentences: "counts"
      else: "")
  var
    sentences: seq[string]
    amiss_parted: seq[string]
    count_parted = 0
  for (_, text) in SAMPLES:
    for span in text.toSentences: sentences.add text[span].replace("\n\n", "\n")
  for k in -SAMPLES.len - CASES_PARTED.len ..< COUNT_PARTED:
    var text = ""
    if k < -SAMPLES.len: text = CASES_PARTED[k + SAMPLES.len + CASES_PARTED.len]
    elif k < 0: text = SAMPLES[k + SAMPLES.len][1].replace("\n\n", "\n")
    else:
      let first = random_edits.rand(sentences.high)
      for n in 0 ..< random_edits.rand(2 .. SENTENCES_PARTED_MOST):
        text.add sentences[min(first + n, sentences.high)]
      for n in 0 ..< random_edits.rand(2):
        var words = text.split(' ')
        words.insert(random_edits.sample(WORDS_PUT), random_edits.rand(words.high))
        text = words.join(" ")
    let amiss = text.strip.partedAmiss
    if amiss.isNone: continue
    inc count_parted
    if amiss.get.len > 0: amiss_parted.add amiss.get & " of " & text.escape
  expectThat amiss_parted.len == 0, "paragraph read by sentences equals one read whole; got `" &
      $amiss_parted.len & "` that differ, first: " &
      (if amiss_parted.len > 0: amiss_parted[0] else: "")
  expectThat count_parted >= COUNT_PARTED_LEAST, "at least `" & $COUNT_PARTED_LEAST &
      "` paragraphs join from sentences; got `" & $count_parted & "`"
  ended "Paragraph read by sentences holds what paragraph read whole holds"

  # le nu tcidu cu sisti ba ro jufra poi cnino va'o lo nu le temci cu fanmo
  #   .i pa bavla'i nu tcidu cu ranji gi'e tcidu no jufra re roi
  let steps_wanted = TEXT_WHOLE.toSentences.len
  SENTENCES_HELD.clear
  var
    job = Job()
    steps = 0
  while not job.paragraphParted(TEXT_WHOLE, -Inf)[0] and steps <= steps_wanted: inc steps
  expectThat steps == steps_wanted and SENTENCES_HELD.len == steps_wanted,
      "read whose time is over stops after each new sentence, and next one goes on from there; " &
      "got `" & $steps & "` stops for `" & $steps_wanted & "` sentences"
  PARAGRAPHS_HELD[TEXT_WHOLE] = job.paragraphParted(TEXT_WHOLE, -Inf)[1]
  for k in 0 .. SENTENCES_SPARE: discard job.sentenceRead("mi klama li " & $k)
  sentencesPruned()
  expectThat SENTENCES_HELD.len == steps_wanted, "sentences that stand in no paragraph held go " &
      "once many are held, and others stay; got `" & $SENTENCES_HELD.len & "` of `" &
      $steps_wanted & "`"
  PARAGRAPHS_HELD.del TEXT_WHOLE

  # pa ju'agri poi se tcidu ta'i lo mulno cu ralte ro jufra be vo'a ji'a
  let whole_kept = job.paragraphParted("mi klama .i si do cadzu .i ko'a blabi", Inf)[1].toJs
  expectThat whole_kept.parts.length.to(int) == 0 and whole_kept.sentences.length.to(int) == 3,
      "paragraph read whole keeps its sentences; got `" & $whole_kept.sentences.length.to(int) &
      "`"
  ended "Read of long paragraph stops between sentences, and drops sentences of no paragraph"

  # le gunka cu sisti ne'i pa clani ju'agri ba `SLICE_READ` gi'e ba bo mulno ri
  #   .i le nu tcidu ro jufra be `TEXT_WHOLE` cu temci ji'i 10 nu gunka pe `SLICE_READ`
  #   .i se ki'u bo pa masno skami cu dunda le mintu
  SENTENCES_HELD.clear
  SENTENCES_MOST = SENTENCES_SPARE
  for k in 0 .. SENTENCES_SPARE: discard job.sentenceRead("mi klama li " & $k)
  let count_spare = SENTENCES_HELD.len
  JOB_CURRENT = initJob(-1, cstring(TEXT_WHOLE), @[0, TEXT_WHOLE.len], 0..0)
  IS_READING = true
  stepped()
  let count_first = SENTENCES_HELD.len - count_spare
  expectThat IS_READING and count_first in 1 ..< steps_wanted, "worker leaves long paragraph " &
      "once its slice is over; got `" & $count_first & "` of `" & $steps_wanted & "` sentences"
  for k in 0..<WAIT_MOST:
    if not IS_READING: break
    await nextFrame()
  expectThat not IS_READING and TEXT_WHOLE in PARAGRAPHS_HELD, "worker goes on until whole " &
      "paragraph is read"
  expectThat SENTENCES_HELD.len == steps_wanted, "worker drops sentences of no paragraph at end " &
      "of read; got `" & $SENTENCES_HELD.len & "` of `" & $steps_wanted & "`"
  PARAGRAPHS_HELD.del TEXT_WHOLE
  ended "Worker leaves long paragraph after each slice, reads it to its end, and drops old " &
      "sentences"

  # le papri cu fendi pa se tcidu gi'e za'u re'u jorne ro ri ca lo nu cipra to `current` toi
  let whole = cstring(texts.join("\n\n")).toModel(true)
  drawn(whole, none((int, int, bool)))
  let joined = current()
  expectThat joined.words == whole.words and joined.bars == whole.bars and
      joined.places == whole.places and joined.converted == whole.converted and
      joined.stops == whole.stops and joined.text == whole.text,
      "paragraphs of one read, joined again, are that read"
  ended "Page cuts read into paragraphs and joins them again with no loss"

  for (id, class_name) in [("set-classes", "no-gloss"), ("set-bars", "no-bars")]:
    let toggle = DOCUMENT.getElementById(cstring(id))
    if toggle.checked.to(bool): discard toggle.click()
    expectThat cstring(class_name).isLayerHidden, "switch off hides: " & id
    discard toggle.click()
    expectThat not cstring(class_name).isLayerHidden, "switch on shows: " & id
  ended "Each switch hides its layer when off, and shows it when on"
  reportEnd(if countFailures() > 0: 1 else: 0)


# le cipra cu fasnu ne'i le papri
#   .i le gunka noi selkra le vi samtci cu spuda le papri po'o to `text_layers.nim` toi
if DOCUMENT.jsTypeOf != "undefined":
  initReporter()
  discard runSuite()
