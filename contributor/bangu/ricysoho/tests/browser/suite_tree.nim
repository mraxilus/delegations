## cipra le papri pe lo tricu to `pages/tree.html` toi ne'i `headless Chromium`
##   .i ro cipra cu gasnu ta'i lo fasnu pe le papri mu'u lo nu ciska .a lo nu danre
##   .i le jbezba cu dunda `NIF` .e le pixra vu'o pe ro se cipra to `tools/browser.nim` toi
##   .i se ki'u bo le cipra cu karbi le xe fanva pe `JavaScript` le jbezba
##
## ni'o no cipra cu denpa pa temci to `IX.12` toi
##   .i ro ri cu denpa lo nu le papri cu jarco gi'e tcidu `aria-busy`
##
## ni'o le papri cu punji ro cmene be lo linji ba lo nu ri merli
##   .i se ki'u bo le cipra cu vimcu ro cmene pu lo nu karbi

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ../../src/browser/[captions, tree, tree_page]
import ../../src/ricysoho/terms
import ./report


const  # lo stodi pe le cipra
  DIRECTORY_CASES = "/drive/tree/"  ## lo vasru be ro se cipra poi le sabji samtci cu sabji ke'a
  COUNT_CASES_LEAST = 12  ## lo ni le sabji samtci cu sabji su'o se cipra
  CASE_TALE = 9  ## le namcu be le se cipra poi du le lisri be le cicyractu
  MODE_REFUSED = "refused"
    ## lo tadji be lo papri poi lo javni pe lo selvau be ke'a cu to'e curmi ro gunka
  DRAWN_BOOK_MOST = 200
    ## lo ni lo jufra pe pa clani selci'a cu se pixra ca pa nu jarco
    ##   .i le papri cu pixra lo jufra poi jibni le se viska po'o
  WORDS_SHOWN = ["English", "la .lojban.", "CC BY-SA 4.0", "·"]
    ## lo selci'a poi no liste cu vasru ke'a
    ##   .i ro bangu cu se cmene ta'i vo'a
    ##   .i le cmene be le javni cu datni to `XIII` toi
  COUNT_BLOCK = 200
    ## lo ni pa clani ju'agri cu vasru jufra
    ##   .i le ju'agri cu clani zmadu le spisa poi le papri cu na pixra ca lo nu ri se tcidu
  LANGUAGES_OTHER = [Language.Lojban, Language.English]
    ## ro bangu ta'i lo porsi poi le cipra cu cuxna


type Case = object  ## pa se cipra
  text: string
  nif: string  ## le selci'a be fi `NIF` be'o pe ro ju'agri
  bars: string
    ## le pixra be ro jufra
    ##   .i pa linji cu vasru pa jufra


let DOCUMENT {.nodecl, importc: "(typeof document === 'undefined' ? null : document)".}: JsObject
  ## le papri
  ##   .i `null` ne'i lo gunka poi le samtci be le cipra cu rinka lo nu ke'a cfari


proc byId(id: cstring): JsObject {.importjs: "document.getElementById(#)".}
  ## le dacti poi se cmene `id`
  ##   .i lo korbi be `JS`
proc queryAll(selector: cstring): seq[JsObject]
  {.importjs: "Array.from(document.querySelectorAll(#))".}
  ## ro dacti poi mapti `selector`
  ##   .i lo korbi be `JS`
proc nextFrame(): Future[void] {.importjs:
  "new Promise(function(resolve) { requestAnimationFrame(function() { resolve(); }); })".}
  ## denpa le bavla'i nu jarco
  ##   .i lo korbi be `JS`
proc inserted(text: cstring) {.importjs: "document.execCommand('insertText', false, #)".}
  ## ciska ta'i lo nu le prenu cu danre lo batke pe le skami
  ##   .i lo korbi be `JS`
proc fired(host: JsObject, name: cstring) {.importjs:
  "#.dispatchEvent(new Event(#, {bubbles: true}))".}
  ## rinka pa fasnu
  ##   .i lo korbi be `JS`
proc pressed(host: JsObject, key: cstring) {.importjs:
  "#.dispatchEvent(new KeyboardEvent('keydown', {key: #, bubbles: true, cancelable: true}))".}
  ## danre pa batke pe le skami
  ##   .i lo korbi be `JS`
proc watched(host: JsObject, then: proc()): JsObject {.importjs: """(function(host, then) {
  var watch = new MutationObserver(function() { then(); });
  watch.observe(host, {childList: true, subtree: true, characterData: true});
  return watch;
})(@)""".}
  ## gasnu ba ro nu pa dacti cu cenba
  ##   .i lo korbi be `JS`
proc bared(html: cstring): cstring {.importjs: """(function(html) {
  var held = document.createElement('template');
  held.innerHTML = html;
  held.content.querySelectorAll('i.host').forEach(function(bar) {
    bar.classList.remove('host');
    bar.textContent = '';
  });
  return held.innerHTML;
})(#)""".}
  ## le pixra secau ro cmene be lo linji
  ##   .i le samtci cu ciska ri
  ##   .i se ki'u bo no cizra be pa ciska cu zvati re pixra
  ##   .i lo korbi be `JS`
proc wordsOutside(): seq[cstring] {.importjs: """(function() {
  var found = [], walker = document.createTreeWalker(document.querySelector('.page'), 4);
  while (walker.nextNode()) {
    var node = walker.currentNode, host = node.parentElement;
    if (!node.textContent.trim() || host.closest('[data-unlisted]')) {
      continue;
    }
    found.push(node.textContent.replace(/\s+/g, ' ').trim());
  }
  return found;
})()""".}
  ## ro selci'a poi le papri cu jarco ke'a gi'e na datni
  ##   .i ro stuzi poi vasru lo datni po'o cu ponse `data-unlisted`
  ##   .i lo korbi be `JS`
proc boxesCut(): seq[cstring] {.importjs: """(function() {
  var found = [];
  if (document.documentElement.scrollWidth > window.innerWidth) found.push('page');
  document.querySelectorAll('.bar *, .row *, summary, .credit').forEach(function(host) {
    if (host.scrollWidth > host.clientWidth + 1 && host.clientWidth > 0) {
      found.push(host.className + ' ' + host.textContent.slice(0, 40));
    }
  });
  return found;
})()""".}
  ## ro tanxe poi le selci'a be ke'a cu cliva ke'a
  ##   .i lo korbi be `JS`


proc settled() {.async.} =
  ## denpa lo nu le papri cu tcidu ro ju'agri gi'e jarco ri
  await nextFrame()
  while $byId("tree").getAttribute(cstring("aria-busy")).to(cstring) == "true": await nextFrame()
  await nextFrame()
  await nextFrame()


proc given(text: string) {.async.} =
  ## basti le selci'a ta'i lo nu le prenu cu punji pa selci'a
  byId("source").value = cstring(text)
  byId("source").fired("input")
  await settled()


proc cases(): seq[Case] =
  ## ro se cipra poi le sabji samtci cu sabji ke'a
  for k in 0 ..< readServed(DIRECTORY_CASES & "count.text").strip.parseInt:
    let path = DIRECTORY_CASES & $k
    result.add Case(text: readServed(path & ".text"), nif: readServed(path & ".nif"),
        bars: readServed(path & ".bars"))


proc partsShown(): seq[string] =
  ## le pixra be ro jufra secau ro cmene be lo linji
  ##   .i lo jufra poi na se pixra cu kunti
  for host in queryAll(".part"):
    let line = host.querySelector(cstring(".line"))
    if line.isNull: result.add ""
    else:
      let faults = host.querySelector(cstring(".faults"))
      result.add $bared(line.innerHTML.to(cstring) &
          (if faults.isNull: cstring("") else: faults.outerHTML.to(cstring)))


proc hosted(text, form: cstring) {.importjs: "(function(text, form) { " &
  "var claude = window.claude = window.claude || {}; claude.hot = {" &
  "ready: function(then) { then({text: text, form: form}); }, " &
  "snapshot: function(state) { window.stateHeld = state; }}; })(@)".}
  ## punji pa sabji be le papri be'o noi ponse pa selci'a .e pa tarmi
  ##   .i `Chromium` cu ponse no sabji
  ##   .i lo korbi be `JS`
proc stateHeld(): JsObject {.importjs: "window.stateHeld()".}
  ## le tcini poi le papri cu dunda ke'a le sabji
  ##   .i lo korbi be `JS`


proc messaged(message: Message): string = $cstring(MESSAGES[message][Language.English])
  ## le glico selci'a be pa se cusku


proc runSuite() {.async.} =
  ## pilno ro cipra ta'i lo porsi gi'e cusku le jalge
  let
    is_refused = $DOCUMENT.body.dataset.mode.to(cstring) == MODE_REFUSED
    all = cases()
    field = byId("source")
  var failures = countFailures()

  template ended(name: string) =
    ## cusku le jalge be pa cipra ta'i lo nu `unittest` ciska
    report "  [" & (if countFailures() > failures: "FAILED" else: "OK") & "] " & name
    failures = countFailures()

  report "[Suite] Internal: Page of the tree" & (if is_refused: ", worker refused" else: "")
  PAUSE_STREAM = 0
  hosted("lo mlatu cu pinxe", "nif")
  wired()
  await settled()
  expectThat queryAll(".nif").len > 0 and $field.value.to(cstring) == "lo mlatu cu pinxe",
      "page takes back text and form that host held"
  hosted("", "")
  byId("form-bars").click()
  byId("samples").firstChild.click()
  await settled()
  expectThat queryAll(".part .line").len > 0, "page opens on drawn text"
  ended "Page opens on an example, drawn"

  # ro se cipra
  expectThat all.len >= COUNT_CASES_LEAST, "backend serves " & $COUNT_CASES_LEAST & " cases"
  for k in 0 ..< (if is_refused: COUNT_CASES_LEAST div 2 else: all.high):
    await given(all[k].text)
    expectThat nifs() == all[k].nif, "NIF of case " & $k & " is that of native build"
    let
      native = all[k].bars.strip(leading = false).splitLines
      shown = partsShown()
    expectThat shown.len == native.len, "case " & $k & " draws " & $native.len &
        " statements; got " & $shown.len
    for n in 0 ..< min(shown.len, native.len):
      if shown[n].len == 0: continue
      let want = $bared(cstring(native[n]))
      expectThat shown[n] == want, "statement " & $n & " of case " & $k & " is drawn as native; " &
          "got\n" & shown[n] & "\nfor\n" & want
  ended "Each text reads to NIF and drawing of native build"

  # lo nu ciska
  let typed_text = "mi klama le zarci"
  await given("")
  expectThat $queryAll(".empty")[0].textContent.to(cstring) == messaged(Message.Empty),
      "empty page says what to do"
  field.focus()
  var levels: seq[bool]
  for letter in typed_text:
    inserted(cstring($letter))
    await settled()
    levels.add queryAll(".fault.open").len > 0
  expectThat $field.value.to(cstring) == typed_text, "keys reach field"
  expectThat nifs() == all[0].nif, "typed text ends as text read whole"
  expectThat levels.anyIt(it) and not levels[^1], "text waits on its way, and no more at its end"
  ended "Text typed letter by letter waits on its way, and ends as text read whole"
  if is_refused:
    reportEnd(if countFailures() > 0: 1 else: 0)
    return

  # lo nu benji
  let tale = all[CASE_TALE]
  await given(tale.text)
  byId("stream").click()
  expectThat field.readOnly.to(bool), "field takes no key while text streams"
  expectThat $byId("stream").textContent.to(cstring) == messaged(Message.Halt), "button stops"
  var lengths: seq[int]
  while field.readOnly.to(bool):
    let length = ($field.value.to(cstring)).len
    if lengths.len == 0 or lengths[^1] != length: lengths.add length
    expectThat lengths.len < 2 or lengths[^2] < length, "stream grows"
    await nextFrame()
  await settled()
  expectThat lengths.len > 20, "stream shows text on its way; got " & $lengths.len & " lengths"
  expectThat nifs() == tale.nif, "streamed text ends as text read whole"
  byId("stream").click()
  await nextFrame()
  byId("stream").click()
  expectThat not field.readOnly.to(bool), "stopped stream gives field back"
  expectThat ($field.value.to(cstring)).len < tale.text.len, "stopped stream keeps what it showed"
  await settled()
  ended "Stream puts word after word, ends as text read whole, and stops at a click"

  # lo srera
  await given(repeat("mi klama le zarci\n\n", 60) & "do cu cu klama")
  let button = byId("errors")
  expectThat not button.hidden.to(bool) and $button.textContent.to(cstring) == "1 error",
      "page counts its error"
  button.click()
  await settled()
  await settled()
  let wrong = queryAll(".fault.bad")
  expectThat wrong.len == 1, "one statement says what stops it"
  if wrong.len == 1:
    let top = wrong[0].getBoundingClientRect().top.to(float)
    expectThat top > 0 and top < DOCUMENT.documentElement.clientHeight.to(float),
        "click on count brings error into view"
    expectThat "bridi-tail" in $wrong[0].textContent.to(cstring), "error names what grammar needs"
    expectThat queryAll(".w.stop").len == 1, "word that stops grammar is marked"
  await given("mi klama")
  expectThat byId("errors").hidden.to(bool), "count leaves with its error"
  ended "Error is counted, reached by a click, and says what the grammar needs"

  # pa clani selci'a
  let book = all[^1]
  byId("source").value = cstring(book.text)
  field.fired("input")
  while queryAll(".part .line").len == 0: await nextFrame()
  expectThat $byId("tree").getAttribute(cstring("aria-busy")).to(cstring) == "true",
      "first trees stand while book is still read"
  await settled()
  expectThat nifs() == book.nif, "book reads to NIF of native build"
  let count_drawn = queryAll(".part .line").len
  expectThat count_drawn > 0 and count_drawn < DRAWN_BOOK_MOST,
      "page draws statements near view alone; got " & $count_drawn
  let hosts = queryAll(".para")
  hosts[^1].scrollIntoView()
  await settled()
  await settled()
  expectThat not hosts[^1].querySelector(cstring(".line")).isNull, "end of book draws once seen"
  expectThat hosts[0].querySelector(cstring(".line")).isNull, "opening of book is drawn no more"
  let middle = book.text.find("\n\n", book.text.len div 2)
  field.focus()
  field.setSelectionRange(middle, middle)
  inserted(" .i mi klama")
  await settled()
  let after = queryAll(".para")
  var count_kept = 0
  for n in 0 ..< min(hosts.len, after.len):
    if hosts[n] == after[n]: inc count_kept
  expectThat after.len == hosts.len and count_kept == hosts.len,
      "typing keeps each paragraph; got " & $count_kept & " of " & $hosts.len
  ended "Book reads as native build, draws near its view alone, and keeps what typing leaves"

  # pa ju'agri poi clani
  #   .i ro pixra cu se catlu ca lo nu le papri cu galfi le tricu
  var
    count_partial = 0
    rest_partial = cstring("")
  let watch = watched(byId("tree"), proc() =
    let rest = DOCUMENT.querySelector(cstring(".raw"))
    if rest.isNull or rest.textContent.to(cstring) == cstring(""): return
    if queryAll(".part .line").len == 0: return
    inc count_partial
    rest_partial = rest.textContent.to(cstring))
  let block_long = repeat("mi klama le zarci .i ", COUNT_BLOCK) & "do sipna"
  await given(block_long)
  watch.disconnect()
  expectThat count_partial > 0, "statements of one long block draw while its rest is read"
  expectThat ($rest_partial).endsWith("do sipna"), "text that waits stands below drawn statements"
  expectThat queryAll(".part").len == COUNT_BLOCK + 1, "each statement stands once; got " &
      $queryAll(".part").len
  expectThat DOCUMENT.querySelector(cstring(".raw")).textContent.to(cstring) == cstring(""),
      "no text waits once block is read"
  ended "Long block draws each settled statement while its rest is read"

  # lo tarmi
  await given(all[2].text)
  byId("form-bars").parentElement.pressed("ArrowRight")
  expectThat queryAll(".boxes .n").len > 0 and queryAll(".line").len == 0, "arrow key gives boxes"
  expectThat DOCUMENT.activeElement == byId("form-boxes"), "focus follows form"
  byId("form-nif").click()
  expectThat queryAll(".nif").mapIt($it.textContent.to(cstring)).join("\n") & "\n" == all[2].nif,
      "NIF form shows module that programs read"
  byId("form-nif").parentElement.pressed("ArrowLeft")
  byId("form-nif").parentElement.pressed("ArrowLeft")
  expectThat queryAll(".line").len > 0, "arrow keys come back to bars"
  ended "Three forms of one tree answer to clicks and arrow keys"

  # le tcini poi stali ca lo nu lo sabji cu basti le papri
  byId("form-boxes").click()
  await given("mi klama")
  expectThat $stateHeld().text.to(cstring) == "mi klama" and
      $stateHeld().form.to(cstring) == "boxes", "host holds text and form of page"
  byId("form-bars").click()
  ended "Text and form outlive new version of page"

  # lo valsi poi se jarco
  for language in LANGUAGES_OTHER:
    DOCUMENT.querySelector(cstring("[data-language=" & $language & "]")).click()
    await settled()
    expectThat $DOCUMENT.querySelector(cstring(".page")).lang.to(cstring) == $language,
        "page names its language"
    var known = @WORDS_SHOWN
    for message in Message: known.add MESSAGES[message][language]
    for names in NAMES_CATEGORY: known.add names[language]
    for words in wordsOutside():
      expectThat $words in known, "table of words holds `" & $words & "`"
    let cut = boxesCut()
    expectThat cut.len == 0, "no word leaves its box in `" & $language & "`; got " &
        cut.mapIt($it).join(", ")
  for host in queryAll("[data-caption]"):
    host.textContent = cstring(repeat($host.textContent.to(cstring) & " ", 3))
  expectThat boxesCut().len == 0, "words three times as long wrap in their boxes; got " &
      boxesCut().mapIt($it).join(", ")
  ended "Each shown word comes from the tables, and stands in its box in each language"

  reportEnd(if countFailures() > 0: 1 else: 0)


# le gunka cu cfari fi le mintu samtci
#   .i ku'i ri cipra no da
if not DOCUMENT.isNull:
  initReporter()
  discard runSuite()
