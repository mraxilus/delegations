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
##
## ni'o le cipra be lo temci cu kancu lo linji .e lo nu tcidu le junla
##   .i no temci cu jdice pa jalge to `IX.12` toi

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ../../src/browser/[captions, tree, tree_page]
import ../../src/ricysoho/[prose, terms]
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
  TEXTS_STOPPED = ["mi klama zo ", "lu mi klama \n\nko cadzu .i ", "mi klama \n \ndo cadzu", "ko"]
    ## lo selci'a poi le fanmo be ke'a cu galfi le tricu
    ##   .i pa kunti cu lidne no valsi
  COUNTS = [
    ("su", 1, 1), ("mi klama su", 3, 2), ("mi klama .i do cadzu", 5, 2), ("...", 0, 0),
    ("fa'o", 1, 1),
  ]
    ## pa selci'a .e le klani be lo valsi .e le klani be lo jufra poi vasru su'o valsi
    ##   .i zo su cu cfari pa jufra poi vasru no valsi
  COUNT_NESTED_DEEP = 200
    ## lo te kancu be zo nu poi lamji
    ##   .i ca lo nu no jimte cu zasti kei le cilta cu spofu
  FRAMES_QUIET = 12  ## lo ni le cipra cu catlu le tricu poi ba'o se tcidu
  FRAMES_HELD = 4  ## lo ni le cipra cu denpa lo nu le samtci cu cusku le stuzi be ro jufra
  FRAMES_JUMPED = 6  ## lo ni le cipra cu denpa lo nu le papri cu muvdu fi pa srera
  COUNT_FOLLOWED = 60  ## lo ni pa ju'agri poi zmadu le canko le ni sraji cu vasru jufra
  FRAMES_STOPPED = 12  ## lo ni le cipra cu denpa pu lo nu sisti lo nu benji
  COUNT_QUOTED = 40  ## lo ni pa nu sitna poi na se fanmo cu vasru jufra
  READ_STREAM_MOST = 12
    ## lo ni pa stuzi be pa nu sitna cu se tcidu ca lo nu benji
    ##   .i ca lo nu le cipra cu se jmina kei le namcu cu jibni li 5
    ##   .i va'o lo nu ro valsi cu rapkra le nu sitna kei le namcu cu jibni li 118
  COUNT_BLOCK = 200
    ## lo ni pa clani ju'agri cu vasru jufra
    ##   .i le ju'agri cu clani zmadu le spisa poi le papri cu na pixra ca lo nu ri se tcidu
  TEXT_CLOCKED = "mi klama le zarci\n\ndo cadzu .i la .alis. cu cusku lu coi li'u\n\nko sipna"
    ## pa selci'a poi vasru ci ju'agri
    ##   .i ro valsi pe ri cu sepli ro drata
  WORDS_EDITED = "mi klama le zarci ku"  ## pa selci'a poi se galfi ta'i lo nu jmina pa valsi
  COUNT_STOPPED = 5  ## lo ni valsi cu klama pu lo nu le cipra cu sisti lo nu benji
  LANGUAGES_OTHER = [Language.Lojban, Language.English]
    ## ro bangu ta'i lo porsi poi le cipra cu cuxna


type Case = object  ## pa se cipra
  text: string
  nif: string  ## le selci'a be fi `NIF` be'o pe ro ju'agri
  bars: string
    ## le pixra be ro jufra
    ##   .i pa linji cu vasru pa jufra


let
  DOCUMENT {.nodecl, importc: "(typeof document === 'undefined' ? null : document)".}: JsObject
    ## le papri
    ##   .i `null` ne'i lo gunka poi le samtci be le cipra cu rinka lo nu ke'a cfari
  WINDOW {.nodecl, importc: "(typeof window === 'undefined' ? null : window)".}: JsObject
    ## le canko
    ##   .i `null` ne'i lo gunka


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
  found.push(document.title);
  ['aria-label', 'placeholder', 'title'].forEach(function(name) {
    document.querySelectorAll('.page [' + name + ']').forEach(function(host) {
      found.push(host.getAttribute(name));
    });
  });
  return found;
})()""".}
  ## ro selci'a poi le papri cu jarco ke'a gi'e na datni .e ro selci'a pe lo ckaji poi lo skami cu
  ##     bacru ke'a
  ##   .i ro stuzi poi vasru lo datni .a lo te kancu cu ponse `data-unlisted`
  ##   .i `test_terms.nim` cu cipra lo te kancu
  ##   .i lo korbi be `JS`
proc boxesCut(): seq[cstring] {.importjs: """(function() {
  var found = [];
  if (document.documentElement.scrollWidth > window.innerWidth) found.push('page');
  var hosts = '.bar *, .row *, summary, .credit, .fault, .empty, .times > *, .times td, .keys *';
  document.querySelectorAll(hosts).forEach(function(host) {
    if (host.scrollWidth > host.clientWidth + 1 && host.clientWidth > 0) {
      found.push(host.className + ' ' + host.textContent.slice(0, 40));
    }
  });
  return found;
})()""".}
  ## ro tanxe poi le selci'a be ke'a cu cliva ke'a
  ##   .i lo korbi be `JS`


proc countClock() {.importjs: """(function() {
  var now = performance.now.bind(performance);
  window.countClock = 0;
  performance.now = function() { window.countClock++; return now(); };
})()""".}
  ## kancu ro nu tcidu le junla
  ##   .i lo korbi be `JS`
proc clocked(): int {.importjs: "(window.countClock || 0)".}
  ## le te kancu be lo nu pu tcidu le junla
  ##   .i lo korbi be `JS`


proc wrapObserver() {.importjs: """(function() {
  var Observer = window.IntersectionObserver;
  window.IntersectionObserver = function(then, options) {
    window.giveEntries = then;
    return new Observer(function(entries) {
      if (window.entriesHeld) Array.prototype.push.apply(window.entriesHeld, entries);
      else then(entries);
    }, options);
  };
})()""".}
  ## punji pa bitmu le jbini be le samtci bei le zgana be le papri
  ##   .i va'o lo nu `holdEntries` na gasnu kei ri cu dunda ro da ca lo nu cpacu da
  ##   .i lo korbi be `JS`
proc holdEntries() {.importjs: "(window.entriesHeld = [])".}
  ## ralte ro tcini poi le samtci cu dunda ke'a
  ##   .i lo korbi be `JS`
proc giveEntries(): seq[JsObject] {.importjs: """(function() {
  var held = window.entriesHeld;
  window.entriesHeld = null;
  window.giveEntries(held);
  return held;
})()""".}
  ## dunda ro se ralte ca pa nu dunda
  ##   .i le samtci poi masno cu gasnu la'e di'u
  ##   .i lo korbi be `JS`


proc settled() {.async.} =
  ## denpa lo nu le papri cu tcidu ro ju'agri gi'e jarco ri
  await nextFrame()
  while $byId("tree").getAttribute(cstring("aria-busy")).to(cstring) == "true": await nextFrame()
  await nextFrame()
  await nextFrame()


proc pressedStream() {.async.} =
  ## benji le selci'a gi'e denpa le fanmo
  byId("stream").click()
  while byId("source").readOnly.to(bool): await nextFrame()
  await settled()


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


proc hosted(kept: JsObject) {.importjs: "(function(kept) { " &
  "var claude = window.claude = window.claude || {}; claude.hot = {" &
  "ready: function(then) { then(kept); }, " &
  "snapshot: function(state) { window.stateHeld = state; }}; })(#)".}
  ## punji pa sabji be le papri be'o noi ponse le tcini poi pu selcfi .a no da
  ##   .i `Chromium` cu ponse no sabji
  ##   .i lo korbi be `JS`
proc stateHeld(): JsObject {.importjs: "window.stateHeld()".}
  ## le tcini poi le papri cu dunda ke'a le sabji
  ##   .i lo korbi be `JS`


proc messaged(message: Message): string = $cstring(MESSAGES[message][Language.English])
  ## le glico selci'a be pa se cusku


proc wordsTimes(selector: cstring): seq[string] =
  ## le selci'a be ro dacti poi mapti ne'i le pagbu po'u `speed`
  queryAll(selector).mapIt($it.textContent.to(cstring))


proc checkSpeed() {.async.} =
  ## cipra le pagbu po'u `speed` ta'i lo nu le prenu cu danre
  let
    fold = byId("speed").querySelector("summary")
    times = byId("times")
    words = TEXT_CLOCKED.splitWhitespace

  # lo ganlo
  countClock()
  await given(TEXT_CLOCKED)
  await pressedStream()
  expectThat clocked() == 0 and $times.textContent.to(cstring) == "",
      "closed panel reads no clock and draws nothing; got " & $clocked() & " reads"

  # lo nu kalri cu rinka lo nu tcidu le mulno selci'a
  var count_changes = 0
  let
    read_before = countRead()
    watch = watched(byId("tree"), proc() = inc count_changes)
  fold.click()
  await nextFrame()
  await settled()
  watch.disconnect()
  expectThat clocked() > 0, "open panel reads clock"
  expectThat count_changes == 0, "second reading leaves tree as it stands; got " &
      $count_changes & " changes"
  expectThat queryAll(".times .runs").len == TEXT_CLOCKED.count("\n\n") + 1,
      "each stretch has its bar; got " & $queryAll(".times .runs").len
  let tips = wordsTimes(".times .tip")
  expectThat tips.len == 3 and tips[0].endsWith("words 1 to 4") and
      tips[1].endsWith("words 5 to 14") and tips[2].endsWith("words 15 to 16"),
      "stretches cover text in its order; got " & tips.join(" | ")
  expectThat queryAll(".times path.within").len == 1 and queryAll(".times .mark").len == 0,
      "curve of stretches has no mark of next word"
  let is_counted = countRead() > read_before or countRead() == 0
  expectThat is_counted, "opened panel reads text again"

  # lo nu galfi
  byId("source").focus()
  byId("source").setSelectionRange(0, 0)
  inserted("coi .i ")
  await settled()
  expectThat queryAll(".times .slot").len == 0 and
      messaged(Message.Untimed) in $times.textContent.to(cstring),
      "typing into text forgets its times"
  await given(WORDS_EDITED)
  expectThat queryAll(".times .runs").len == 1, "new whole text is timed as it is read"

  # lo nu benji
  await given(TEXT_CLOCKED)
  await pressedStream()
  let names = wordsTimes(".times .tip b")
  expectThat names == words, "each streamed word has its bar, in order; got " & names.join(" ")
  for host in queryAll(".times .slot i"):
    let height = parseFloat(($host.style.height.to(cstring)).strip(chars = {'%'}))
    expectThat height >= 0 and height <= 100, "bar stands in its plot; got " & $height
  expectThat wordsTimes(".times .sum")[0].startsWith($words.len & " words."),
      "sum counts each word; got " & wordsTimes(".times .sum")[0]
  expectThat queryAll(".times .plot.curve .mark").len == 1, "curve marks next word"
  let table = times.querySelector("details")
  table.querySelector("summary").click()

  # lo bangu
  for language in LANGUAGES_OTHER:
    DOCUMENT.querySelector(cstring("[data-language=" & $language & "]")).click()
    await settled()
    var known: seq[string]
    for message in Message: known.add MESSAGES[message][language]
    for text in wordsTimes(".times h2, .times .keys > span, .times .ends span, .times summary, " &
        ".times .note, .times th, .times .mark span:first-child"):
      let is_clock = text.startsWith(language.resolved(0).split("0 ms")[0])
      expectThat text in known or is_clock or text in ["0", "ms"] or text[0] in Digits,
          "table of words holds `" & text & "`"
    expectThat boxesCut().len == 0, "no word of panel leaves its box in `" & $language &
        "`; got " & boxesCut().mapIt($it).join(", ")
    expectThat wordsTimes(".times .tip b") == words, "times outlive change of language"
    expectThat not times.querySelector("details[open]").isNull, "open table stays open"

  # lo nu sisti
  byId("stream").click()
  while queryAll(".times .draws").len < COUNT_STOPPED + 1: await nextFrame()
  byId("stream").click()
  await settled()
  let stopped = wordsTimes(".times .tip b")
  expectThat stopped.len >= COUNT_STOPPED and stopped == words[0 ..< stopped.len],
      "stopped stream keeps times of its words; got " & stopped.join(" ")

  # lo nu ganlo
  fold.click()
  await nextFrame()
  await nextFrame()
  let count_closed = clocked()
  await given("mi klama")
  await pressedStream()
  expectThat clocked() == count_closed and $times.textContent.to(cstring) == "",
      "panel closed again reads no clock and holds no time"

  # pa clani ju'agri cu nitcu so'i spisa
  #   .i ku'i le tricu na se pixra ca ro spisa ca lo nu rapli
  await given(repeat("mi klama le zarci .i ", COUNT_BLOCK) & "do sipna")
  count_changes = 0
  let watch_long = watched(byId("tree"), proc() = inc count_changes)
  fold.click()
  await nextFrame()
  await settled()
  watch_long.disconnect()
  expectThat count_changes == 0 and queryAll(".times .runs").len == 1,
      "second reading of long paragraph leaves tree as it stands; got " & $count_changes &
      " changes"
  fold.click()
  await nextFrame()


proc runSuite() {.async.} =
  ## pilno ro cipra ta'i lo porsi gi'e cusku le jalge
  ##   .i ro cipra cu pilno pa papri
  ##   .i se ki'u bo pa fancu cu vasru ri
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
  wrapObserver()
  # le pamoi papri cu cpacu pa se ralte
  #   .i le remoi papri cu cpacu no da
  if is_refused:
    hosted(jsNull)
    wired()
    await settled()
    expectThat $stateHeld().text.to(cstring) == $field.value.to(cstring) and
        ($field.value.to(cstring)).len > 0, "host holds example that no key touched"
  else:
    let kept = newJsObject()
    kept.text = cstring("lo mlatu cu pinxe")
    kept.form = cstring("nif")
    hosted(kept)
    wired()
    await settled()
    expectThat queryAll(".nif").len > 0 and $field.value.to(cstring) == "lo mlatu cu pinxe",
        "page takes back text and form that host held"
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

  # lo gensu'a poi dukse
  #   .i le sorcu pe lo nu pilno cu frica ne'i le re cilta
  for count in [COUNT_NESTED_DEEP, 2 * COUNT_NESTED_DEEP]:
    await given("lo " & repeat("nu ", count) & "klama")
    let faults = queryAll(".fault.bad")
    expectThat faults.len == 1 and
        $cstring(REASONS_UNIT[RefusalText.Depth][Language.English]) in
          $faults[0].textContent.to(cstring), "text nested too deep says so"
  await given("mi klama")
  expectThat queryAll(".fault").len == 0 and queryAll(".line").len > 0,
      "page reads on after text nested too deep"
  ended "Text nested too deep is refused by name, and page reads the next text"

  await checkSpeed()
  ended "Panel times each word of a stream and each stretch of a text, and only while it is open"

  # pa nu sitna poi na se fanmo ca lo nu benji
  #   .i le papri cilta po'o cu kancu ro stuzi poi se tcidu
  if is_refused:
    let quoted = "lu" & repeat(" mi klama le zarci .i", COUNT_QUOTED)
    await given(quoted)
    let before = countRead()
    await pressedStream()
    let count_read = countRead() - before
    expectThat count_read < READ_STREAM_MOST * quoted.len,
        "stream reads each byte of open quotation few times; got " & $count_read & " for " &
        $quoted.len
    ended "Stream reads an open quotation in time that grows with its length alone"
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
  for n in 0 ..< FRAMES_STOPPED: await nextFrame()
  expectThat ($field.value.to(cstring)).len < tale.text.len, "stream stands on its way"
  expectThat $stateHeld().text.to(cstring) == tale.text, "host holds whole text while it streams"
  byId("stream").click()
  expectThat not field.readOnly.to(bool), "stopped stream gives field back"
  expectThat $field.value.to(cstring) == tale.text, "stopped stream gives whole text back"
  await settled()
  expectThat nifs() == tale.nif, "stopped stream reads whole text"
  for text in TEXTS_STOPPED:
    # le genturfa'i cu tcidu le fanmo ba lo nu benji
    await given(text)
    let whole = nifs()
    await pressedStream()
    expectThat nifs() == whole, "stream of `" & text & "` ends as text read whole"
  ended "Stream puts word after word, ends as text read whole, and gives text back at a stop"

  # le papri cu muvdu ca lo nu benji
  WINDOW.scrollTo(0, 0)
  await given(repeat("mi klama le zarci .i ", COUNT_FOLLOWED) & "do sipna")
  await pressedStream()
  let bottom = byId("tree").getBoundingClientRect().bottom.to(float)
  expectThat bottom <= WINDOW.innerHeight.to(float) and
      byId("tree").getBoundingClientRect().height.to(float) > WINDOW.innerHeight.to(float),
      "end of tall paragraph stands in view after its stream; got " & $bottom
  ended "Stream keeps its end in view, though one paragraph is taller than the view"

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
  for word in ["ko'a", "ko'e"]:
    # ro ju'agri be le remoi selci'a cu cnino
    await given([word & " cu cu klama", repeat(word & " klama le zarci .i ", COUNT_FOLLOWED) &
        "do sipna", word & " cu cu cadzu"].join("\n\n"))
    WINDOW.scrollTo(0, 0)
    byId("errors").click()
    for n in 0 ..< FRAMES_JUMPED: await nextFrame()
    let top = queryAll(".part")[0].getBoundingClientRect().top.to(float)
    expectThat top > 0 and top < WINDOW.innerHeight.to(float),
        "first click after new text reaches first error; got " & $top
  ended "Error is counted, reached by a click, and says what the grammar needs"

  # lo jufra poi vasru no valsi
  for (text, count_words, count_parts) in COUNTS:
    await given(text)
    var count_changes = 0
    let watch = watched(byId("tree"), proc() = inc count_changes)
    for _ in 0 ..< FRAMES_QUIET: await nextFrame()
    watch.disconnect()
    expectThat count_changes == 0, "tree of `" & text & "` rests; got " & $count_changes &
        " changes"
    let status = $byId("status").textContent.to(cstring)
    expectThat status == Language.English.counted(count_words, count_parts), "count of `" & text &
        "` holds statements with words; got " & status
  await given("mi klama. .i do cadzu")
  await given("mi klama  .i do cadzu")
  expectThat "klama." notin $queryAll(".part")[0].textContent.to(cstring),
      "sign after last word of statement is drawn as it stands"
  ended "Tree rests once read, and counts and draws what its text holds"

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

  # pa nu dunda poi vasru re tcini be pa jufra
  let host_passed = hosts[hosts.len div 2]
  holdEntries()
  host_passed.scrollIntoView()
  for n in 0 ..< FRAMES_HELD: await nextFrame()
  hosts[^1].scrollIntoView()
  for n in 0 ..< FRAMES_HELD: await nextFrame()
  var states: seq[bool]
  for entry in giveEntries():
    if entry.target.parentElement == host_passed: states.add entry.isIntersecting.to(bool)
  expectThat states.len > 1 and true in states and not states[^1],
      "one delivery holds part that came near and left"
  expectThat host_passed.querySelector(cstring(".line")).isNull,
      "part that left before page heard of it is drawn no more"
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
      # le cmene be pa linji cu vasru pa valsi be le te kancu .e pa cmene be le gerna
      expectThat $words in known or ($words).split(" · ")[0] in known,
          "table of words holds `" & $words & "`"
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
