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

import std/[asyncjs, jsffi, math, options, random, sequtils, strutils]

import ../../src/browser/[captions, pace, speed, tree, tree_page]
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
  WORDS_SHOWN = ["English", "la lojban.", "CC BY-SA 4.0", "·"]
    ## lo selci'a poi no liste cu vasru ke'a
    ##   .i ro bangu cu se cmene ta'i vo'a
    ##   .i le cmene be le javni cu datni to `XIII` toi
  TEXT_REFUSED = "do cu cu klama le\n\nmi si do xyzzq\n\nli ci to'e re du li mu\n\nmi klama le"
    ## lo selci'a poi ro se jdice be lo srera cu zvati ke'a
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
  FRAMES_RESTED = 12
    ## lo ni le cipra cu catlu pa srera ba lo nu le papri cu muvdu fi ri
    ##   .i `IntersectionObserver` cu dunda lo jibni jufra ca lo pamoi be ro le nu jarco
  COUNT_TALL = 40  ## lo ni lo jufra poi lidne pa darno srera cu porsi
  SENTENCE_TALL =
    " .i mi cusku lu lo prenu poi klama lo zarci cu nelci lo nu lo gerku cu bajra li'u"
    ## pa jufra poi le pixra be ke'a cu sraji zmadu le stuzi poi se ralte pu lo nu pixra ke'a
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
  LETTERS_FIRST = "do sutra .i "
    ## lo lerfu poi se ciska bu'u le krasi be pa clani ju'agri
    ##   .i zo sutra cu cfari lo lerfu be zo su
  TOUCHED_LETTER_MOST = 3
    ## lo ni lo linji be fi `NIF` cu se pixra za'u re'u ca lo nu pa lerfu cu se ciska
    ##   .i pa valsi poi se to'e curmi cu fendi pa jufra ci linji
  READ_LETTER_MOST = 100
    ## lo ni lo stuzi cu se tcidu ca lo nu pa lerfu cu se ciska
    ##   .i ca lo nu le cipra cu se jmina kei le traji namcu cu du li 33
  COUNT_QUOTED_EDITED = 100
    ## lo ni pa clani nu sitna poi se galfi cu vasru jufra
    ##   .i le papri cu tcidu le nu sitna ta'i lo spisa poi klani zmadu `PIECES_WHOLE` pe
    ##       `tree_page.nim`
  PIECES_QUOTED = [" do", " .i mi klama", " ku", " .i mi klama le blanu ke xamgu zdani", " .i do"]
    ## lo spisa poi se jmina pa jufra pe le nu sitna gi'e rinka no srera
    ##   .i ro spisa cu muvdu ro bavla'i valsi
    ##   .i se ki'u bo lo drata valsi cu krasi pa linji be le papri gi'e cpacu lo cmene
  ANSWERS_QUOTED = [(" do", "", 1), (" do", " li'u .i do cadzu", 1), (" lu", "", 1),
      (" lu", " li'u" & " .i do cadzu".repeat(COUNT_QUOTED_EDITED), 3)]
    ## lo spisa poi se jmina pa clani nu sitna ku'o .e lo selci'a poi se lidne le nu sitna ku'o .e
    ##     lo ni le genturfa'i cu spuda
    ##   .i pa danfu cu banzu va'o lo nu `replace` cu tcidu ro da poi cenba
    ##   .i le romoi be le spisa cu jorne ro bavla'i jufra le nu sitna
    ##   .i ca la'e di'u ci danfu cu danfu `replace` .e `push` .e `finish`
  REPLACED_WORDS_MOST = 2
    ## lo ni lo pu valsi cu se pixra za'u re'u ca lo nu pa spisa cu se jmina
    ##   .i pa linji poi zenba cu cnita le valsi poi lidne le spisa
  TEXTS_BARS = [
    "to mi klama toi do sipna", "mi cusku lu mi klama, le barda. zarci  .i do sipna li'u",
    "mi cusku zoi gy. " & repeat("long ", 12) & "words .gy. le barda",
  ]
    ## lo selci'a poi lo pixra be ke'a cu vasru lo clani linji .e lo clani cmene
    ##   .i le pamoi cu vasru pa linji poi vasru lo kunti
    ##   .i le remoi cu vasru lo kunti .e lo drata sinxa bu'u le fanmo be so'o valsi
    ##   .i le cimoi cu vasru pa valsi poi clani zmadu pa linji be le tricu to `LETTERS_WIDE` toi
  FRAMES_RESIZED = 2
    ## lo ni lo nu jarco cu lidne lo nu ro linji cu se pixra ta'i le cnino ni ganra
    ##   .i `ResizeObserver` cu cusku pa cenba ba `requestAnimationFrame` ca le mintu nu jarco
  HEIGHT_PAPER = cstring("300px")
    ## le ni pa rajypau poi simsa pa pelji cu sraji
    ##   .i le jufra be `TEXT_WIDE` cu sraji zmadu ri
  TEXT_BEFORE = "coi"
    ## pa ju'agri poi lidne le se galfi
    ##   .i pa nu galfi ri cu rinka lo nu le genturfa'i na ralte le bavla'i ju'agri
  LETTERS_ANSWERED_MOST = 40
    ## lo ni lo lerfu cu se ciska ca lo nu le genturfa'i cu tcidu pa clani nu sitna
    ##   .i le te kancu cu zmadu le te kancu be lo danfu pe pa nu tcidu be le nu sitna
  SEED_EDITED = 1917  ## lo tsiju be lo cunso nu galfi
  COUNT_EDITED = 24  ## lo ni pa selci'a cu se galfi
  COUNT_COMPARED_LEAST = 600
    ## lo klani be lo jufra poi se pixra re roi gi'e se karbi
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 662
  PIECES_EDITED = ["", "a", " ", " .i ", " to ", " toi ", " su ", " klama do", "xyzzq "]
    ## lo spisa poi basti pa pagbu be pa selci'a
    ##   .i le kunti cu sinxa lo nu vimcu
  TEXT_UNFINISHED = "mi klama le "
    ## pa jufra poi na mulno
    ##   .i lo bavla'i jufra cu binxo lo krinu be lo nu ri srera
  TEXT_EDITED = "mi klama le zarci .i do cu cu cadzu .i coi do .i lu mi klama li'u cu se cusku " &
      ".i mi si do sipna .i lo gerku cu blabi .i mi klama le"
    ## pa selci'a poi vasru lo srera .e lo nu vimcu .e lo nu sitna
  TEXT_CLOCKED = "mi klama le zarci\n\ndo cadzu .i la .alis. cu cusku lu coi li'u\n\nko sipna"
    ## pa selci'a poi vasru ci ju'agri
    ##   .i ro valsi pe le vi selci'a cu sepli ro drata
  STATEMENTS_CLOCKED = [("mi klama le zarci", 4), ("do cadzu", 2),
      (".i la .alis. cu cusku lu…", 8), ("ko sipna", 2)]
    ## ro jufra pe `TEXT_CLOCKED` .e le te kancu be lo valsi
    ##   .i le se sitna cu cmima le jufra poi sitna
  WORDS_EDITED = "mi klama le zarci ku"  ## pa selci'a poi se galfi ta'i lo nu jmina pa valsi
  MS_READ = 2.0  ## le temci be pa nu cpedu fi le genturfa'i bei le junla poi le cipra cu jitro
  MS_DRAW = 3.0  ## le temci be lo nu pa jufra cu se pixra bei le mintu junla
  MS_STEP = 7.0  ## le ni pa nu tcidu le junla cu muvdu le junla poi le cipra cu jitro
  MS_SLOW = 5000.0
    ## le temci be lo nu le papri cu gunka secau lo nu pa valsi cu klama
    ##   .i ri rinka ji'a lo nu le re linji be lo prenu cu jibni
  TEXT_HELD = "mi klama le zarci do ti ta"  ## pa jufra poi cnino ca ro valsi
  TEXT_WAITING = "mi klama le zarci do ti ta ti ta ti ta ti"
    ## pa jufra
    ##   .i `tallier` na ka'e ralte ro valsi pe le jufra ca pa temci
  MS_ROUNDED = 0.05  ## lo ni pa temci poi se cusku cu ka'e zmadu le jetnu temci
  COUNT_SHORT = SLOTS_MOST + 10  ## lo ni lo ju'agri cu zvati le selci'a poi zmadu `SLOTS_MOST`
  COUNT_SCROLLED = 62
    ## lo ni pa ju'agri cu vasru jufra
    ##   .i le papri cu cpedu pa ju'agri ta'i vo spisa
  COUNT_BLOCKS = 4  ## lo ni le mintu selci'a cu vasru lo mintu ju'agri
  WIDTHS_PAGE = ["", "360px", "2400px"]  ## ro ni le papri cu ganra ca lo nu cipra lo linji
  WIDTH_PROSE_MOST = 1116.0  ## le ni pa linji be lo prosa cu ganra cu na zmadu ri
  TEXT_WIDE = "le mlatu cu citka lo finpe" & repeat(" gi'e citka lo cnino finpe", 24) &
      "\n\ndo cu cu cadzu"
    ## pa jufra poi clani zmadu ro papri ku'o .e pa jufra poi srera
  WIDTH_NARROW = "300px"  ## le ni le pagbu po'u `speed` cu ganra ne'i pa cmalu skami
  COUNT_STOPPED = 5  ## lo ni valsi cu klama pu lo nu le cipra cu sisti lo nu benji
  LANGUAGES_OTHER = [Language.Lojban, Language.English]
    ## ro bangu ta'i lo porsi poi le cipra cu cuxna


type Case = object  ## pa se cipra
  text: string
  nif: string  ## le selci'a be fi `NIF` be'o pe ro ju'agri
  drawn: string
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
proc nextTask(): Future[void] {.importjs:
  "new Promise(function(resolve) { var c = new MessageChannel(); " &
  "c.port1.onmessage = function() { resolve(); }; c.port2.postMessage(0); })".}
  ## denpa lo nu pa cnino nu gunka cu cfari bu'u no nu jarco
  ##   .i lo nu pa prenu cu danre pa batke cu cfari ta'i le mintu
  ##   .i lo nu danre ca lo nu jarco cu lidne lo nu `IntersectionObserver` cu cusku lo cnino jufra
  ##   .i se ki'u bo la'e di'u cu mipri lo srera
  ##   .i lo korbi be `JS`
proc middle(host: JsObject): float {.importjs:
  "(function(r) { return r.top + r.height / 2; })(#.getBoundingClientRect())".}
  ## dunda le jbini be le gapru be le canko bei le midju be pa dacti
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
proc written(html: cstring): cstring {.importjs: """(function(html) {
  var held = document.createElement('template');
  held.innerHTML = html;
  return held.innerHTML;
})(#)""".}
  ## pa selci'a be fi `HTML` ta'i le tarmi poi le samtci cu ciska
  ##   .i le samtci cu ciska ro pixra ta'i le mintu tarmi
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
proc roomRing(host: JsObject): float {.importjs: """(function(host) {
  const style = getComputedStyle(host);
  if (style.outlineStyle === 'none') return NaN;
  return host.getBoundingClientRect().top - parseFloat(style.outlineOffset) -
      parseFloat(style.outlineWidth);
})(#)""".}
  ## le jbini be le gapru be le canko bei le korbi poi jarco lo du'u pa dacti cu se jundi
  ##   .i pa namcu poi mleca li 0 cu sinxa lo nu le canko cu katna le korbi
  ##   .i no korbi cu sinxa lo nu le namcu na zasti
  ##   .i lo korbi be `JS`
proc roomsLeft(): seq[float] {.importjs: """(function() {
  var found = [], edge = document.querySelector('.bar .chips').getBoundingClientRect().right;
  document.querySelectorAll('.line').forEach(function(line) {
    var prev = null;
    Array.from(line.children).forEach(function(host) {
      var last = prev;
      prev = host.matches('.tk') ? host.getBoundingClientRect() : null;
      if (prev && last && prev.left < last.right - 1) {
        found.push(edge - last.right - (prev.right - prev.left));
      }
    });
  });
  return found;
})()""".}
  ## ro stuzi poi pa linji pe le tricu cu porpi bu'u ke'a zi'e poi le selci'a na vasru lo cnino
  ##     linji
  ##   .i pa namcu cu sinxa lo ni le kunti poi le korbi be le papri cu jibni ke'a cu zmadu le
  ##       bavla'i valsi
  ##   .i lo namcu poi mleca li 0 cu sinxa lo nu le valsi cu na mapti le kunti
  ##   .i lo korbi be `JS`
proc widthsProse(): seq[float] {.importjs: """(Array.from(
  document.querySelectorAll('.about p, .faults')).map(function(host) {
    return host.getBoundingClientRect().width;
  }))""".}
  ## le ni ro pagbu poi vasru lo prosa cu ganra
  ##   .i li 0 cu sinxa lo pagbu poi ganlo
  ##   .i lo korbi be `JS`
proc widthsFaces(): seq[float] {.importjs: """(['--sans', '--serif', '--mono'].map(function(face) {
  var host = document.createElement('span');
  host.textContent = '100%';
  host.style.cssText = 'position: absolute; letter-spacing: 0; font: 14px var(' + face + ')';
  document.body.appendChild(host);
  var width = host.getBoundingClientRect().width;
  host.remove();
  return width;
}))""".}
  ## le ni pa stodi selci'a cu ganra ta'i ro ci klesi be lo lerfu
  ##   .i no tarmi pe le papri cu galfi le selci'a
  ##   .i ki'u bo da'i `letter-spacing` cu jmina pa pagbu be pa `px`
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


proc wrapWorker() {.importjs: """(function() {
  var Original = window.Worker;
  window.timesSent = 0;
  window.Worker = function(address, options) {
    var worker = new Original(address, options);
    worker.addEventListener('message', function(event) {
      var times = (event.data.answer || {}).times || [];
      if (times.some(function(ms, k) { return k % 2 === 1 && ms > 0; })) window.timesSent++;
      if (window.answered) window.answered();
    });
    return worker;
  };
  window.Worker.prototype = Original.prototype;
})()""".}
  ## kancu ro notci poi vasru su'o temci zi'e poi le gunka cu benji ke'a
  ##   .i ji'a gasnu ca ro danfu be le gunka to `onAnswer` toi
  ##   .i lo korbi be `JS`
proc onAnswer(then: proc()) {.importjs: "(window.answered = #)".}
  ## gasnu ca ro danfu be le gunka pu lo nu le papri cu cpacu ri
  ##   .i `nil` cu sisti
  ##   .i lo korbi be `JS`
proc countTimed(): int {.importjs: "(window.timesSent)".}
  ## le te kancu be lo notci poi vasru su'o temci
  ##   .i li 0 va'o lo nu no gunka cu zasti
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
  ##   .i va'o lo nu `holdEntries` na gasnu kei le bitmu cu dunda ro da ca lo nu cpacu da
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


proc holdTime(ms_read, ms_draw: float) {.importjs: """(function(msRead, msDraw) {
  var toggle = DOMTokenList.prototype.toggle, wait = window.setTimeout, now = performance.now;
  var time = window.timeHeld =
    {ms: 1000, step: 0, asks: [], timers: [], pauses: [], reads: 0, draws: 0, free: false};
  var posts = [Worker, MessagePort].map(function(type) { return type.prototype.postMessage; });
  performance.now = function() { return time.ms += time.step; };
  window.setTimeout = function(then, ms) {
    time.timers.push({then: then, at: time.ms + ms});
    time.pauses.push(ms);
    return 0;
  };
  [Worker, MessagePort].forEach(function(type, k) {
    type.prototype.postMessage = function(message) {
      var host = this;
      var ask = function() {
        time.ms += msRead;
        time.reads++;
        posts[k].call(host, message);
      };
      if (time.free) ask(); else time.asks.push(ask);
    };
  });
  DOMTokenList.prototype.toggle = function(name, isOn) {
    if (name === 'open') { time.ms += msDraw; time.draws++; }
    return toggle.call(this, name, isOn);
  };
  time.restore = function() {
    performance.now = now;
    window.setTimeout = wait;
    DOMTokenList.prototype.toggle = toggle;
    [Worker, MessagePort].forEach(function(type, k) { type.prototype.postMessage = posts[k]; });
  };
})(@)""".}
  ## jitro le junla .e ro nu denpa .e ro nu cpedu fi le genturfa'i to `IX.12` toi
  ##   .i pa nu cpedu cu muvdu le junla `ms_read`
  ##   .i pa jufra poi se pixra cu muvdu le junla `ms_draw`
  ##   .i no drata cu muvdu le junla
  ##   .i le re papri cu se cipra ki'u lo nu `MessagePort` cu cpedu va'o lo nu no gunka cu zasti
  ##   .i lo korbi be `JS`
proc freeTime(is_free: bool) {.importjs: """(function(isFree) {
  var time = window.timeHeld;
  time.free = isFree;
  if (isFree) time.asks.splice(0).forEach(function(ask) { ask(); });
})(#)""".}
  ## curmi ja to'e curmi ro nu cpedu
  ##   .i lo korbi be `JS`
proc restoreTime() {.importjs: "window.timeHeld.restore()".}
  ## xruti le junla .e ro drata poi `holdTime` cu basti ke'a
  ##   .i lo korbi be `JS`
proc stepClock(ms: float) {.importjs: "(window.timeHeld.step = #)".}
  ## ro nu tcidu le junla cu muvdu le junla
  ##   .i se ki'u bo ro temci poi le mintu cilta cu merli ke'a cu pilji `ms`
  ##   .i lo korbi be `JS`
proc moveClock(ms: float) {.importjs: "(window.timeHeld.ms += #)".}
  ## muvdu le junla
  ##   .i lo korbi be `JS`
proc asksHeld(): int {.importjs: "(window.timeHeld.asks.length)".}
  ## le te kancu be lo nu cpedu be'o poi denpa
  ##   .i lo korbi be `JS`
proc askNext() {.importjs: "window.timeHeld.asks.shift()()".}
  ## curmi pa nu cpedu
  ##   .i lo korbi be `JS`
proc arriveNext() {.importjs: """(function() {
  var time = window.timeHeld, next = time.timers.shift();
  time.ms = Math.max(time.ms, next.at);
  next.then();
})()""".}
  ## fanmo pa nu denpa
  ##   .i se ki'u bo le bavla'i valsi cu klama
  ##   .i le junla cu muvdu fi le tcika poi le papri cu cpedu ke'a gi'e na muvdu fi lo purci
  ##   .i lo korbi be `JS`
proc hidePage(is_hidden: bool) {.importjs: """(function(isHidden) {
  Object.defineProperty(document, 'hidden', {configurable: true, value: isHidden});
  document.dispatchEvent(new Event('visibilitychange'));
})(#)""".}
  ## gasnu lo nu le papri cu jinvi lo du'u xu kau no da ka'e viska vo'a
  ##   .i lo korbi be `JS`
proc pausesHeld(): seq[int] {.importjs: "(window.timeHeld.pauses.splice(0))".}
  ## ro temci poi le papri pu cpedu lo nu denpa ke'a
  ##   .i lo korbi be `JS`
proc labelsShown(): seq[cstring] {.importjs: """(function() {
  return Array.from(document.querySelectorAll('.tree .bars text')).map(function(label) {
    const own = label.getBoundingClientRect();
    const top = document.elementFromPoint(own.right - 2, (own.top + own.bottom) / 2);
    if (top === null) return null;
    return top === label ? '' : label.textContent;
  }).filter(name => name !== null);
})()""".}
  ## ro se viska cmene be lo linji
  ##   .i kunti va'o lo nu no da gapru le fanmo be le cmene
  ##   .i lo korbi be `JS`
proc wordsBarred(): seq[cstring] {.importjs: """(function() {
  const found = [];
  document.querySelectorAll('.tree .part').forEach(function(part) {
    part.querySelectorAll('.word').forEach(function(word) {
      const row = Number((/--h(\d+)/.exec(word.getAttribute('style')) || [0, 0])[1]);
      if (row === 0) return;
      const at = word.getBoundingClientRect(), middle = (at.left + at.right) / 2;
      const height = n => parseFloat(part.style.getPropertyValue('--h' + n)) || 0;
      const y = at.bottom - (height(row) - height(row - 1)) / 2;
      const hits = [-3, 0, 3].flatMap(x => [-1, 0, 1].map(gap =>
        document.elementFromPoint(middle + x, y + gap)));
      if (hits.includes(null)) return;
      found.push(hits.some(hit => hit.closest('.bars') === part.querySelector('.bars')) ? '' :
        word.textContent);
    });
  });
  return found;
})()""".}
  ## ro se viska valsi poi su'o linji cu cnita ke'a
  ##   .i kunti va'o lo nu le linji poi traji lo ka cnita cu se pixra le mapti stuzi
  ##   .i lo cripu be `ELEMENT` cu cusku lo du'u ma kau se viska bu'u pa stuzi
  ##   .i lo korbi be `JS`
proc wordsCovered(): seq[cstring] {.importjs: """(function() {
  return Array.from(document.querySelectorAll('.tree .word .w')).map(function(word) {
    const at = word.getBoundingClientRect();
    const top = document.elementFromPoint((at.left + at.right) / 2, (at.top + at.bottom) / 2);
    return top === null ? null : top === word ? '' : word.textContent;
  }).filter(text => text !== null);
})()""".}
  ## ro se viska valsi
  ##   .i kunti va'o lo nu lo nu danre cu klama le valsi
  ##   .i ki'u bo le pixra be ro linji cu gapru ro valsi
  ##   .i lo korbi be `JS`
proc strokesLoose(): seq[cstring] {.importjs: """(function() {
  const found = [], isNear = (a, b) => Math.abs(a - b) < 1.2;
  document.querySelectorAll('.tree .part').forEach(function(part) {
    const host = part.getBoundingClientRect(), place = function(node, top) {
      const at = node.getBoundingClientRect();
      return {left: at.left - host.left, right: at.right - host.left, bottom: at.bottom - host.top,
        top: (top ? top.getBoundingClientRect().bottom : at.top) - host.top};
    };
    const words = Array.from(part.querySelectorAll('.word'))
      .map(word => place(word, word.querySelector('.gl')));
    const names = Array.from(part.querySelectorAll('.bars text')).map(name => place(name));
    part.querySelectorAll('.bars path').forEach(function(path) {
      for (const stroke of path.getAttribute('d').matchAll(/M(.+?) (.+?)H([^M]+)/g)) {
        const [left, y, right] = stroke.slice(1).map(Number);
        const isLevel = box => box.top <= y && y <= box.bottom;
        const starts = words.filter(isLevel).map(word => word.left)
          .concat(names.filter(isLevel).map(name => name.right));
        const ends = words.filter(isLevel).flatMap(word => [word.right, word.right + 6.5]);
        found.push(starts.some(x => isNear(x, left - 1.5)) && ends.some(x =>
          isNear(x, right + 1.5)) ? '' : stroke[0]);
      }
    });
  });
  return found;
})()""".}
  ## ro pagbu be ro linji pe le pixra
  ##   .i kunti va'o lo nu le pagbu cu cfari bu'u le krasi be pa valsi .a le fanmo be pa cmene gi'e
  ##       fanmo bu'u le fanmo be pa valsi
  ##   .i lo korbi be `JS`
proc strokesMissed(): seq[cstring] {.importjs: """(function() {
  const found = [];
  document.querySelectorAll('.tree .bars path:last-of-type').forEach(function(path) {
    const host = path.closest('.part').getBoundingClientRect();
    for (const stroke of path.getAttribute('d').matchAll(/M(.+?) (.+?)H([^M]+)/g)) {
      const [left, y, right] = stroke.slice(1).map(Number), hits = [];
      for (let x = Math.ceil(left); x < right; x++) {
        hits.push(document.elementFromPoint(host.left + x, host.top + y));
      }
      if (hits.includes(null)) continue;
      found.push(hits.every(hit => hit.parentElement === path.parentElement) ? '' : stroke[0]);
    }
  });
  return found;
})()""".}
  ## ro se viska pagbu be ro linji pe le pixra
  ##   .i kunti va'o lo nu le farna pe le prenu cu penmi le linji bu'u ro stuzi be le pagbu
  ##   .i lo korbi be `JS`
proc layersNamed(language: cstring): bool {.importjs: """(function(language) {
  const layers = Array.from(document.querySelectorAll('.tree .bars'));
  return layers.length > 0 && layers.every(layer => layer.lang === language ||
    layer.getAttribute('lang') === language) &&
    layers.every(layer => layer.getAttribute('aria-hidden') === 'true');
})(#)""".}
  ## xu ro pixra cu cusku le bangu be vo'a gi'e se mipri lo samtci poi tcidu bacru
  ##   .i lo korbi be `JS`
proc printedAs(medium: cstring) {.importjs: """(function(medium) {
  for (const rule of document.styleSheets[0].cssRules) {
    if (rule instanceof CSSMediaRule && (rule.isPrint || rule.media.mediaText === 'print')) {
      rule.isPrint = true;
      rule.media.mediaText = medium;
    }
  }
})(#)""".}
  ## gasnu lo nu le samtci cu pilno le javni pe lo pelji
  ##   .i le cipra na ka'e prina
  ##   .i lo korbi be `JS`
proc selected(host: JsObject): cstring {.importjs: """(function(host) {
  const choice = getSelection();
  choice.selectAllChildren(host);
  const text = choice.toString();
  choice.removeAllRanges();
  return text;
})(#)""".}
  ## le selci'a poi pa prenu cu fukpi ke'a va'o lo nu ri cuxna pa mulno dacti
  ##   .i lo korbi be `JS`
proc labelsCrossed(): seq[cstring] {.importjs: """(function() {
  var found = [];
  document.querySelectorAll('.times .plot').forEach(function(plot) {
    var all = Array.from(plot.querySelectorAll('.limit span, .mark span'));
    all.forEach(function(one, k) {
      var a = one.getBoundingClientRect();
      all.slice(k + 1).forEach(function(two) {
        var b = two.getBoundingClientRect();
        if (Math.min(a.right, b.right) - Math.max(a.left, b.left) > 0.5 &&
            Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) > 0.5) {
          found.push(one.textContent + ' + ' + two.textContent);
        }
      });
    });
  });
  return found;
})()""".}
  ## ro re cmene be lo linji be'o poi zvati pa mintu stuzi
  ##   .i lo korbi be `JS`
proc countReads(): int {.importjs: "(window.timeHeld.reads)".}
  ## le te kancu be lo nu pu cpedu fi le genturfa'i
  ##   .i lo korbi be `JS`
proc countDraws(): int {.importjs: "(window.timeHeld.draws)".}
  ## le te kancu be lo jufra poi pu se pixra
  ##   .i lo korbi be `JS`
proc deleted() {.importjs: "document.execCommand('delete')".}
  ## vimcu le se cuxna selci'a ta'i lo nu le prenu cu danre lo batke pe le skami
  ##   .i lo korbi be `JS`
proc watchParts() {.importjs: """(function() {
  var touched = new Set();
  var take = function(records) {
    records.forEach(function(record) {
      var host = record.target.nodeType === 1 ? record.target : record.target.parentElement;
      var nodes = Array.from(record.addedNodes).concat(Array.from(record.removedNodes));
      nodes.concat(host ? [host.closest('.part')] : []).forEach(function(node) {
        if (node && node.classList && node.classList.contains('part')) touched.add(node);
      });
    });
  };
  var watch = new MutationObserver(take);
  watch.observe(document.getElementById('tree'),
    {childList: true, subtree: true, characterData: true});
  window.takeParts = function() {
    take(watch.takeRecords());
    var places = Array.from(touched).map(function(part) { return part.place; });
    touched.clear();
    return places;
  };
  window.leaveParts = function() { watch.disconnect(); };
})()""".}
  ## co'a zgana ro jufra poi le papri cu galfi le pixra be ke'a
  ##   .i lo korbi be `JS`
proc takeParts(): seq[int] {.importjs: "window.takeParts()".}
  ## le stuna'u be ro jufra poi le pixra be ke'a cu cenba ba le romoi nu cpacu la'e di'u
  ##   .i lo korbi be `JS`
proc leaveParts() {.importjs: "window.leaveParts()".}
  ## co'u zgana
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
        drawn: readServed(path & ".drawn"))


proc partsShown(): seq[string] =
  ## le pixra be ro jufra secau ro cmene be lo linji
  ##   .i lo jufra poi na se pixra cu kunti
  for host in queryAll(".part"):
    let line = host.querySelector(cstring(".line"))
    if line.isNull: result.add ""
    else:
      let faults = host.querySelector(cstring(".faults"))
      result.add $written(line.innerHTML.to(cstring) &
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


proc pacesPressed(): seq[string] =
  ## ro prenu poi le batke be ke'a cu cusku lo du'u ke'a cu se cuxna
  queryAll("[data-pace][aria-pressed=true]").mapIt($it.dataset.pace.to(cstring))


proc pressPace(pace: Pace) = DOCUMENT.querySelector(cstring("[data-pace=" & $pace & "]")).click()
  ## danre le batke be pa prenu


func milliseconds(text: string): float =
  ## le temci poi le papri cu cusku ke'a ta'i lo milti snidu .a lo snidu
  let (number, unit) = (text.split(' ')[0].replace(",", "").parseFloat, text.split(' ')[1])
  if unit == "s": 1000 * number else: number


proc countDots(): int =
  ## le te kancu be lo mokca be'o noi ro ri cu sinxa pa jufra
  for path in queryAll(".times path.dots"):
    result += ($path.getAttribute(cstring("d")).to(cstring)).count('M')


proc checkShown(names: seq[string]) {.async.} =
  ## cipra ro valsi .e ro tanxe pe le pagbu po'u `speed` ta'i ro bangu
  ##   .i `names` cu cmene ro se merli
  let times = byId("times")
  times.querySelector("details summary").click()
  for language in LANGUAGES_OTHER:
    DOCUMENT.querySelector(cstring("[data-language=" & $language & "]")).click()
    await settled()
    var known: seq[string]
    for message in Message: known.add MESSAGES[message][language]
    for text in wordsTimes(".times h2, .times .keys > span, .times .ends span, .times summary, " &
        ".times .note, .times th, .times .mark span:first-child"):
      let is_made = text.startsWith(language.resolved(1).split("1 ms")[0]) or text == language.rated
      expectThat text in known or is_made or text in ["0", "ms"] or text[0] in Digits,
          "le liste be lo notci cu vasru `" & text & "`"
    let limits = wordsTimes(".times .limit span")
    expectThat limits.len == 0 or limits == Pace.toSeq.mapIt(language.paced(it)),
        "ro linji cu cusku le temci be pa prenu bau `" & $language & "` .i ku'i `" &
        limits.join(" | ") & "`"
    expectThat boxesCut().len == 0,
        "no valsi pe le pagbu po'u `speed` cu cliva le tanxe pe vo'a bau `" & $language &
        "` .i ku'i `" & boxesCut().mapIt($it).join(", ") & "` cu cliva"
    expectThat wordsTimes(".times .tip b[lang]") == names,
        "le temci cu stali ca lo nu le bangu cu cenba"
    expectThat not times.querySelector("details[open]").isNull, "le cartu cu stali lo ka kalri"


proc expectFitted(occasion: string) =
  ## cipra lo du'u ro linji cu mapti le stuzi be ro valsi
  ##   .i `occasion` cu sinxa le tcini be le papri
  let strokes = strokesLoose()
  expectThat strokes.len > 0 and strokes.allIt($it == ""),
      "ro linji cu cfari gi'e fanmo bu'u lo korbi be lo valsi va'o `" & occasion & "` .i ku'i `" &
      strokes.mapIt($it).join(" ") & "` na go'i"
  expectThat queryAll(".tree .line + .bars:empty").len == 0,
      "ro jufra poi se pixra cu ponse lo linji va'o `" & occasion & "`"


proc expectBarred(occasion: string) =
  ## cipra ji'a lo du'u ro linji .e ro valsi cu se viska
  ##   .i `occasion` cu sinxa le tcini be le papri
  expectFitted(occasion)
  let (words, covered) = (wordsBarred(), wordsCovered())
  expectThat words.len > 0 and words.allIt($it == ""),
      "pa linji cu cnita ro valsi be vo'a va'o `" & occasion & "` .i ku'i no linji cu cnita `" &
      words.mapIt($it).join(" ") & "`"
  expectThat covered.len > 0 and covered.allIt($it == ""),
      "lo nu danre cu klama ro valsi va'o `" & occasion & "` .i ku'i su'o da gapru `" &
      covered.mapIt($it).join(" ") & "`"


proc checkWidths() {.async.} =
  ## cipra lo du'u ro pagbu be le papri cu pilno le mulno ni le papri cu ganra
  ##   .i le cipra cu cenba le papri ki'u lo nu ri na ka'e cenba le canko
  ##   .i le remoi nu cipra le papri cu fasnu ne'i pa ganra canko to `WINDOW_REFUSED` toi
  let
    page = DOCUMENT.querySelector(".page")
    folds = queryAll(".work > details")
  var count_moved = 0  # lo ni lo nu cenba le ni ganra cu muvdu lo valsi fi lo linji be ri
  await given(TEXT_WIDE)
  for fold in folds: fold.open = true
  for width in WIDTHS_PAGE:
    page.style.width = cstring(width)
    byId("tree").scrollIntoView()
    if strokesLoose().anyIt($it != ""): inc count_moved
    for _ in 0 ..< FRAMES_RESIZED: await nextFrame()
    expectBarred(width)
    let
      left = page.querySelector(".brand").getBoundingClientRect().left.to(float)
      right = page.querySelector(".bar .chips").getBoundingClientRect().right.to(float)
      rooms = roomsLeft()
      room = rooms.foldl(max(a, b), -Inf)
    for host in queryAll(".work > *:not(.hidden-text, .probe)"):
      let box = host.getBoundingClientRect()
      expectThat abs(box.left.to(float) - left) < 1 and abs(box.right.to(float) - right) < 1,
          "ro pagbu cu pilno le mulno ni le papri cu ganra .i ku'i `" &
          $host.className.to(cstring) & "` cu ganra `" & $box.width.to(float) &
          "` va'o lo nu le papri cu ganra `" & width & "`"
    expectThat rooms.len > 0, "pa linji cu porpi va'o lo nu le papri cu ganra `" & width & "`"
    expectThat room < 1,
        "pa linji cu porpi po'o bu'u le korbi be le papri .i ku'i `" & $room & "` kunti"
    let prose = widthsProse()
    expectThat prose.countIt(it > 0) > 1 and prose.allIt(it <= WIDTH_PROSE_MOST),
        "pa linji be lo prosa cu na ganra zmadu `" & $WIDTH_PROSE_MOST & "` .i ku'i `" &
        prose.mapIt($it).join(" ") & "`"
  page.style.width = ""
  expectThat count_moved == WIDTHS_PAGE.len - 1, "ro nu cenba le ni ganra cu muvdu lo valsi"

  # lo prenu ka'e cpedu lo kunti poi jbini re lerfu gi'e na cenba le canko
  let root = DOCUMENT.documentElement
  for _ in 0 ..< FRAMES_RESIZED: await nextFrame()  # le pu cenba cu fanmo
  root.style.letterSpacing = cstring("1.5px")
  expectThat strokesLoose().anyIt($it != ""), "lo kunti poi jbini re lerfu cu muvdu lo valsi"
  for _ in 0 ..< FRAMES_RESIZED: await nextFrame()
  byId("tree").scrollIntoView()
  expectBarred("letter-spacing")
  root.style.letterSpacing = cstring("")
  for _ in 0 ..< FRAMES_RESIZED: await nextFrame()

  # pa pelji cu ganra ja sraji lo drata klani gi'e rinka no fasnu
  #   .i le liste be lo rajypau cu simsa lo pelji lo ka katna pa jufra ce'u
  let tree = byId("tree")
  for (name, value) in [("width", WIDTHS_PAGE[1]), ("columns", "2")]:
    let host = if name == "width": page else: tree
    host.style.setProperty(cstring(name), cstring(value))
    if name == "columns":
      tree.style.setProperty(cstring("height"), HEIGHT_PAPER)
      tree.style.setProperty(cstring("column-fill"), cstring("auto"))
    expectThat strokesLoose().anyIt($it != ""),
        "`" & name & "` cu muvdu lo valsi secau lo javni pe lo pelji"
    printedAs("all")
    expectFitted("@media print: " & name)
    printedAs("print")
    for property in [name, "height", "column-fill"]:
      host.style.removeProperty(cstring(property))
  WINDOW.scrollTo(0, 0)
  for form in [Form.Boxes, Form.Nif]:
    byId(cstring("form-" & $form)).click()
    let right = byId("tree").getBoundingClientRect().right.to(float)
    for host in queryAll(".boxes, .nif"):
      expectThat abs(host.getBoundingClientRect().right.to(float) - right) < 1,
          "le tarmi po'u `" & $form & "` cu pilno le mulno ni le papri cu ganra"
  byId("form-bars").click()
  for fold in folds: fold.open = false


proc checkSpeed() {.async.} =
  ## cipra le pagbu po'u `speed` ta'i lo nu le prenu cu danre
  let
    fold = byId("speed").querySelector("summary")
    times = byId("times")
    words = TEXT_CLOCKED.splitWhitespace

  # lo ganlo
  #   .i le nu benji po'o cu tcidu le junla ca lo nu cfari kei .e lo nu ro valsi cu klama
  countClock()
  await given(TEXT_CLOCKED)
  expectThat clocked() == 0, "le papri na tcidu le junla ca lo nu tcidu pa selci'a .i ku'i tcidu " &
      $clocked() & " roi"
  await pressedStream()
  expectThat clocked() == words.len + 1 and $times.textContent.to(cstring) == "",
      "le pagbu po'u `speed` cu ganlo gi'e na tcidu le junla gi'e vasru no pixra .i ku'i tcidu " &
      $clocked() & " roi"
  expectThat countTimed() == 0,
      "le gunka na tcidu le junla ca lo nu le pagbu po'u `speed` cu ganlo .i ku'i " &
      $countTimed() & " danfu cu vasru lo temci"

  # lo nu kalri cu rinka lo nu tcidu le mulno selci'a
  var count_changes = 0
  let
    read_before = countRead()
    watch = watched(byId("tree"), proc() = inc count_changes)
  fold.click()
  await nextFrame()
  await settled()
  watch.disconnect()
  expectThat clocked() > 0, "le nu kalri le pagbu po'u `speed` cu rinka lo nu tcidu le junla"
  expectThat count_changes == 0,
      "le remoi nu tcidu na galfi le tricu .i ku'i galfi " & $count_changes & " roi"
  let tips = wordsTimes(".times .tip")
  expectThat countDots() == STATEMENTS_CLOCKED.len and tips.len == STATEMENTS_CLOCKED.len,
      "ro jufra cu ponse pa mokca .i ku'i " & $countDots() & " mokca .e " & $tips.len & " notci " &
      "cu zvati"
  for k, (name, count) in STATEMENTS_CLOCKED:
    let want = name & "statement " & $(k + 1) & ", " & $count & " words: "
    expectThat k < tips.len and tips[k].startsWith(want),
        "ro jufra pe le selci'a cu ponse pa notci ja'i le porsi .i ku'i `" & tips.join(" | ") &
        "` cu basti `" & want & "`"
  expectThat not tips.allIt(it.endsWith(": 0 ms")),
      "le genturfa'i cu merli le temci pe ro jufra .i ku'i `" & tips.join(" | ") & "`"
  expectThat queryAll(".times path.within").len == 1 and queryAll(".times .mark").len == 0,
      "le kruvi pe lo jufra cu vasru no sinxa be le nu le bavla'i valsi cu klama"
  let is_worker = countRead() == 0
  expectThat (countTimed() > 0) == is_worker,
      "le gunka cu benji lo temci .i ku'i benji " & $countTimed() & " roi"
  let is_counted = countRead() > read_before or is_worker
  expectThat is_counted, "le nu kalri cu rinka lo nu za'u re'u tcidu le selci'a"

  await checkShown(STATEMENTS_CLOCKED.mapIt(it[0]))

  # lo nu galfi
  byId("source").focus()
  byId("source").setSelectionRange(0, 0)
  inserted("coi .i ")
  await settled()
  expectThat queryAll(".times .slot").len == 0 and
      messaged(Message.Untimed) in $times.textContent.to(cstring),
      "le nu ciska fi le selci'a cu vimcu le temci pe le selci'a"
  await given(WORDS_EDITED)
  expectThat countDots() == 1, "le temci pe le cnino selci'a cu se merli ca lo nu tcidu"

  # lo nu benji
  await given(TEXT_CLOCKED)
  await pressedStream()
  let names = wordsTimes(".times .tip b")
  expectThat names == words,
      "ro se benji valsi cu ponse pa linji ja'i le porsi .i ku'i `" & names.join(" ") & "`"
  for host in queryAll(".times .slot i"):
    let height = parseFloat(($host.style.height.to(cstring)).strip(chars = {'%'}))
    expectThat height >= 0 and height <= 100,
        "ro linji cu selvau le pixra .i ku'i pa linji cu galtu `" & $height & "`"
  expectThat wordsTimes(".times .sum")[0].startsWith($words.len & " words."),
      "le sumji cu kancu ro valsi .i ku'i `" & wordsTimes(".times .sum")[0] & "`"
  expectThat queryAll(".times .limit").len == RATES.len and
      queryAll(".times .plot.curve .mark").len == RATES.len,
      "ro pixra be lo valsi cu vasru pa linji be ro prenu"
  await checkShown(words)

  # lo nu sisti
  #   .i le cipra cu curmi ro valsi lo nu klama
  #   .i ki'u bo pa nu danre le batke ba lo nu le romoi valsi cu klama cu cfari pa cnino nu benji
  holdTime(0, 0)
  freeTime(true)
  byId("stream").click()
  for n in 1 .. COUNT_STOPPED:
    if n > 1: arriveNext()
    while wordsTimes(".times .tip b") != words[0 ..< n]: await nextFrame()
  byId("stream").click()
  arriveNext()
  await settled()
  restoreTime()
  let stopped = wordsTimes(".times .tip b")
  expectThat stopped == words[0 ..< COUNT_STOPPED],
      "le nu sisti na vimcu le temci pe lo valsi poi pu se benji .i ku'i `" & stopped.join(" ") &
      "`"

  # lo nu ganlo
  fold.click()
  await nextFrame()
  await nextFrame()
  let (count_closed, count_timed) = (clocked(), countTimed())
  await given("mi klama")
  await pressedStream()
  expectThat clocked() == count_closed + 3 and countTimed() == count_timed and
      $times.textContent.to(cstring) == "",
      "le pagbu po'u `speed` cu ganlo za'u re'u gi'e na tcidu le junla gi'e vasru no temci .i " &
      "ku'i tcidu le junla " & $(clocked() - count_closed) & " roi gi'e cpacu " &
      $(countTimed() - count_timed) & " temci gi'e vasru `" & $times.textContent.to(cstring) & "`"

  # pa clani ju'agri cu nitcu so'i spisa
  #   .i ku'i le tricu na se pixra ca ro spisa ca lo nu rapli
  await given(repeat("mi klama le zarci .i ", COUNT_BLOCK) & "do sipna")
  count_changes = 0
  let watch_long = watched(byId("tree"), proc() = inc count_changes)
  fold.click()
  await nextFrame()
  await settled()
  watch_long.disconnect()
  expectThat count_changes == 0 and countDots() == COUNT_BLOCK + 1,
      "le remoi nu tcidu le clani ju'agri na galfi le tricu .i ku'i galfi " & $count_changes &
      " roi .i " & $countDots() & " jufra cu ponse lo mokca"
  fold.click()
  await nextFrame()


proc framed(count = FRAMES_HELD) {.async.} =
  ## denpa pa stodi klani be lo nu jarco
  for n in 0 ..< count: await nextFrame()


proc asked(count: int) {.async.} =
  ## curmi pa stodi klani be lo nu cpedu fi le genturfa'i
  ##   .i pa nu cpedu cu denpa lo nu le purci cu se spuda
  for n in 0 ..< count:
    while asksHeld() == 0: await nextFrame()
    askNext()


proc drew(count: int) {.async.} =
  ## denpa lo nu pa stodi klani be lo jufra cu se pixra
  while countDraws() < count: await nextFrame()
  await framed()


proc tipWord(language: Language, word: string, place: int; reading, drawing: float): string =
  ## le selci'a be le notci be pa valsi
  language.wordTimed(word, place, reading, drawing).replace("<br>", "")


proc sumText(count, statements, reads, draws: int): string =
  ## le krasi be le jufra poi cusku le mulno temci be pa selci'a
  Language.English.number(float(count)) & " words in " & $statements & " statements took " &
    Language.English.duration(MS_READ * float(reads) + MS_DRAW * float(draws)) & ","


proc checkWords() {.async.} =
  ## cipra ro temci be ro valsi be lo nu benji
  let
    words = TEXT_HELD.splitWhitespace
    english = Language.English
    pause_fastest = float(PACE_FASTEST.pause)
  await given(TEXT_HELD)
  PAUSE_STREAM = none(int)
  holdTime(MS_READ, MS_DRAW)
  if pacesPressed() != [$PACE_FASTEST]: pressPace(PACE_FASTEST)  # le sabji pu dunda lo drata

  # le pamoi valsi
  #   .i le genturfa'i cu xruti gi'e tcidu
  byId("stream").click()
  await framed()
  await asked(2)
  await drew(1)
  expectThat wordsTimes(".times .tip") == [english.tipWord(words[0], 1, 2 * MS_READ, MS_DRAW)],
      "le temci pe le pamoi valsi cu vasru le nu tcidu .e le nu pixra .i ku'i `" &
      wordsTimes(".times .tip").join(" | ") & "`"

  # pa valsi poi denpa le purci
  arriveNext()
  await framed()
  arriveNext()
  await framed()
  await asked(1)
  await drew(2)
  expectThat queryAll(".times .slot").len == 1,
      "le pagbu po'u `speed` na se pixra ca lo nu pa valsi cu denpa"
  await asked(1)
  await drew(3)
  expectThat wordsTimes(".times .tip")[1 .. ^1] ==
      [english.tipWord(words[1], 2, pause_fastest + MS_READ, MS_DRAW),
      english.tipWord(words[2], 3, 2 * MS_READ + MS_DRAW, MS_DRAW)],
      "le nu denpa le purci valsi cu pagbu le nu tcidu .i ku'i `" &
      wordsTimes(".times .tip").join(" | ") & "`"
  expectThat english.late([1, 0], 3) in wordsTimes(".times .sum"),
      "pa le ci valsi cu lerci le sutrai tavla .i ku'i `" &
      wordsTimes(".times .sum").join(" | ") & "`"
  let pauses_first = pausesHeld()
  expectThat pauses_first.len == 3 and pauses_first.allIt(it == PACE_FASTEST.pause),
      "ro valsi cu klama ba le temci be le sutrai .i ku'i `" & $pauses_first & "`"

  # lo nu cuxna ca lo nu benji
  #   .i ro nu denpa poi bavla'i cu cenba
  #   .i ro nu ciska be fi le selci'a cu stali
  for pace in [Pace.Speaker, Pace.Typist]:
    pressPace(pace)
    await framed()
    expectThat pacesPressed() == [$pace],
        "le batke cu cusku lo du'u `" & $pace & "` cu se cuxna"
    expectThat queryAll(".times .set").len == 2 and
        queryAll(cstring(".times .set." & $pace)).len == 2,
        "le linji be `" & $pace & "` na se katna ne'i ro pixra"
    expectThat $stateHeld().pace.to(cstring) == $pace, "le sabji cu ralte le se cuxna"

  # lo nu cuxna pa bangu ca lo nu pa valsi cu denpa
  arriveNext()
  await framed()
  DOCUMENT.querySelector("[data-language=jbo]").click()
  await asked(1)
  await drew(5)
  expectThat wordsTimes(".times .tip")[^1] ==
      Language.Lojban.tipWord(words[3], 4, MS_READ, 2 * MS_DRAW),
      "le nu pixra le tricu bau le cnino bangu cu se merli ta'i lo nu pixra .i ku'i `" &
      wordsTimes(".times .tip")[^1] & "`"
  DOCUMENT.querySelector("[data-language=en]").click()

  # lo nu sisti ca lo nu pa valsi cu denpa
  arriveNext()
  await framed()
  arriveNext()
  await framed()
  await asked(1)
  await drew(7)
  expectThat queryAll(".times .slot").len == 4,
      "le mumoi valsi cu ponse no linji ca lo nu le xamoi valsi cu denpa"
  byId("stream").click()
  await framed()
  let pauses_next = pausesHeld()
  expectThat pauses_next.len > 0 and pauses_next.allIt(it == Pace.Typist.pause),
      "ro valsi poi bavla'i cu klama ba le temci be le prenu poi se cuxna .i ku'i `" &
      $pauses_next & "`"
  expectThat wordsTimes(".times .tip b") == words[0 ..< 5],
      "le nu sisti cu rinka lo nu jarco ro valsi poi se merli .i ku'i `" &
      wordsTimes(".times .tip b").join(" ") & "`"
  arriveNext()  # le nu benji poi ba'o sisti cu denpa ji'a pa roi
  freeTime(true)
  await settled()

  # lo valsi poi zmadu le ni `tallier` cu ralte
  #   .i le pamoi valsi cu se pixra pu ro drata
  #   .i le genturfa'i cu tcidu ro drata .e le fanmo be le selci'a ca re nu cpedu
  let waiting = TEXT_WAITING.splitWhitespace
  await given(TEXT_WAITING)
  pressPace(PACE_FASTEST)
  freeTime(false)
  byId("stream").click()
  for n in 1 ..< waiting.len:
    arriveNext()
    await nextFrame()
  await framed()
  freeTime(true)
  await settled()
  var
    want: seq[string]
    times_waiting: seq[float]
  for k, word in waiting:
    let
      ms_waited = pause_fastest * float(waiting.high - k)
      ms_after = if k == 0: 0.0 else: MS_DRAW + 2 * MS_READ
    want.add english.tipWord(word, k + 1, ms_waited + 2 * MS_READ + ms_after, MS_DRAW)
    times_waiting.add ms_waited + 2 * MS_READ + ms_after + MS_DRAW
  expectThat wordsTimes(".times .tip") == want,
      "le temci pe ro valsi poi denpa cu cfari ca lo nu le valsi cu klama .i ku'i\n`" &
      wordsTimes(".times .tip").join("\n") & "`\ncu basti\n`" & want.join("\n") & "`"
  var counts: array[Pace, int]
  for pace in Pace: counts[pace] = times_waiting.countIt(it >= float(pace.pause))
  expectThat counts[Pace.Typist] in 1 ..< counts[Pace.Speaker] and
      counts[Pace.Speaker] < waiting.len,
      "le re prenu cu frica lo ka xo kau valsi cu lerci ce'u .i ku'i `" & $counts & "`"
  expectThat english.late(counts, waiting.len) in wordsTimes(".times .sum"),
      "le papri cu kancu lo valsi poi lerci ro prenu .i ku'i `" &
      wordsTimes(".times .sum").join(" | ") & "`"
  arriveNext()
  await settled()

  # pa valsi poi lerci ki'u lo nu le papri cu gunka
  #   .i le temci be ri cu cfari ca le tcika be lo nu ri bilga lo ka klama
  #   .i le bavla'i valsi cu denpa no temci
  let times = byId("times")
  await given("mi klama do")
  freeTime(false)
  discard pausesHeld()
  byId("stream").click()
  await framed()
  moveClock(MS_SLOW)
  arriveNext()
  await framed()
  let pauses_late = pausesHeld()
  expectThat pauses_late == [PACE_FASTEST.pause, 0],
      "le papri cu denpa no temci ba lo nu pa valsi cu lerci .i ku'i `" & $pauses_late & "`"
  freeTime(true)
  await framed()
  let ms_late = MS_SLOW - pause_fastest + 3 * MS_READ + MS_DRAW
  expectThat wordsTimes(".times .tip")[^1] == english.tipWord("klama", 2, ms_late, MS_DRAW),
      "le temci be le lerci valsi cu vasru le nu ri lerci .i ku'i `" &
      wordsTimes(".times .tip").join(" | ") & "`"
  arriveNext()
  await framed()
  arriveNext()
  await settled()

  # lo nu cuxna ba lo nu benji
  #   .i le pagbu po'u `speed` cu cusku le ni le se merli cu sutra
  pressPace(Pace.Typist)
  await framed()
  expectThat pacesPressed() == [$Pace.Typist] and
      queryAll(cstring(".times .set." & $PACE_FASTEST)).len == 2,
      "le linji be le prenu poi le se merli cu simsa ke'a na se katna ba lo nu cuxna lo drata"
  pressPace(PACE_FASTEST)

  # lo cmene be le re linji poi jibni ki'u le lerci valsi
  times.style.width = cstring(WIDTH_NARROW)
  for language in LANGUAGES_OTHER:
    DOCUMENT.querySelector(cstring("[data-language=" & $language & "]")).click()
    await framed()
    expectThat queryAll(".times .limit").len == RATES.len and labelsCrossed().len == 0,
        "no cmene cu zvati le stuzi be lo drata cmene bau `" & $language & "` .i ku'i `" &
        labelsCrossed().mapIt($it).join(", ") & "`"
  times.style.width = ""

  # lo nu no da ka'e viska le papri
  #   .i no valsi cu klama ca la'e di'u
  #   .i ca lo nu le papri cu se viska za'u re'u kei le bavla'i valsi cu klama
  #   .i le valsi poi pu denpa cu ponse no temci
  await given("mi klama do")
  freeTime(false)
  discard pausesHeld()
  byId("stream").click()
  await framed()
  hidePage(true)
  moveClock(MS_SLOW)
  arriveNext()
  await framed()
  expectThat $byId("source").value.to(cstring) == "mi ",
      "no valsi cu klama ca lo nu no da ka'e viska le papri"
  hidePage(false)
  await framed()
  let pauses_seen = pausesHeld()
  expectThat pauses_seen == [PACE_FASTEST.pause, PACE_FASTEST.pause],
      "le papri na snada lo ka benji so'i valsi ca pa mokca ba lo nu ri se viska .i ku'i `" &
      $pauses_seen & "`"
  freeTime(true)
  await framed()
  expectThat wordsTimes(".times .tip") ==
      [english.tipWord("klama", 2, 3 * MS_READ + MS_DRAW, MS_DRAW)],
      "no temci cu vasru lo nu no da ka'e viska le papri .i ku'i `" &
      wordsTimes(".times .tip").join(" | ") & "`"
  arriveNext()
  await framed()
  arriveNext()
  await settled()

  # lo nu ganlo ja kalri le pagbu po'u `speed` ca lo nu benji
  #   .i le ni sutra na cenba
  let fold = byId("speed").querySelector("summary")
  await given("mi klama do")
  freeTime(false)
  discard pausesHeld()
  byId("stream").click()
  await framed()
  fold.click()
  await framed()
  moveClock(MS_SLOW)
  arriveNext()
  await framed()
  let pauses_closed = pausesHeld()
  expectThat pauses_closed == [PACE_FASTEST.pause, 0] and $times.textContent.to(cstring) == "",
      "le nu ganlo le pagbu na galfi le ni le nu benji cu sutra .i ku'i `" & $pauses_closed & "`"
  fold.click()
  await framed()
  freeTime(true)
  arriveNext()
  await framed()
  expectThat wordsTimes(".times .tip b") == ["do"],
      "ro valsi poi klama ba lo nu kalri le pagbu cu ponse pa temci .i ku'i `" &
      wordsTimes(".times .tip b").join(" ") & "`"
  arriveNext()
  await settled()
  restoreTime()
  PAUSE_STREAM = some(0)


proc checkStatements() {.async.} =
  ## cipra le temci be pa mulno selci'a
  let fold = byId("speed").querySelector("summary")

  proc folded() {.async.} =
    ## kalri ja ganlo le pagbu
    fold.click()
    await framed()

  # pa selci'a poi se tcidu fi le krasi
  await given(TEXT_CLOCKED)
  await folded()
  holdTime(MS_READ, MS_DRAW)
  freeTime(true)
  await folded()
  await settled()
  let want_clocked = sumText(
    TEXT_CLOCKED.splitWhitespace.len, STATEMENTS_CLOCKED.len, countReads(), 0)
  expectThat countDraws() == 0 and countReads() > 0 and
      wordsTimes(".times .sum")[0].startsWith(want_clocked),
      "le temci pe le selci'a cu vasru ro nu cpedu .i ku'i `" & wordsTimes(".times .sum")[0] &
      "` cu basti `" & want_clocked & "`"

  # le junla pe le papri cu stali
  #   .i ku'i le junla pe le gunka cu muvdu
  #   .i se ki'u bo le genturfa'i cu merli ne'i le cilta pe vo'a
  let is_worker = countRead() == 0
  expectThat wordsTimes(".times .tip").allIt(it.endsWith(": 0 ms")) != is_worker,
      "le genturfa'i cu merli le temci pe ro jufra ne'i le cilta pe vo'a .i ku'i `" &
      wordsTimes(".times .tip").join(" | ") & "`"
  await folded()

  # ro nu tcidu le junla cu muvdu le junla
  #   .i se ki'u bo ro nu tcidu pa jufra cu jmina `MS_STEP` le temci be le jufra
  if not is_worker:
    stepClock(MS_STEP)
    await folded()
    await settled()
    for tip in wordsTimes(".times .tip"):
      let ms = tip.split(": ")[^1].milliseconds
      expectThat ms >= MS_STEP and int(ms) mod int(MS_STEP) == 0 and ms == ms.round,
          "ro nu tcidu pa jufra cu jmina `" & $MS_STEP & "` le temci be le jufra .i ku'i `" & tip &
          "`"
    await folded()
  restoreTime()

  # lo valsi poi no tricu cu vasru ke'a
  await folded()
  await given("la .djan. sa .i do cadzu .i the ko sipna")
  expectThat wordsTimes(".times .tip b[lang]") == @[".i do cadzu", ".i the ko sipna"],
      "lo valsi poi no tricu cu vasru ke'a cu ponse no mokca .i ku'i `" &
      wordsTimes(".times .tip b[lang]").join(" | ") & "`"
  await folded()

  # lo nu le papri cu muvdu ca lo nu tcidu
  #   .i le remoi ju'agri ca'o se tcidu gi'e darno le se viska
  let
    scrolled = repeat("mi klama le zarci .i ", COUNT_SCROLLED) & "do sipna"
    count_scrolled = scrolled.splitWhitespace.len
  await given(repeat(scrolled & "\n\n", COUNT_BLOCKS).strip)
  WINDOW.scrollTo(0, 0)
  await framed()
  holdTime(MS_READ, MS_DRAW)
  await folded()
  while $byId("status").textContent.to(cstring) !=
      Language.English.reading(100 div COUNT_BLOCKS):
    await asked(1)
    await nextFrame()
  await asked(2)
  await framed()
  queryAll(".para")[^1].scrollIntoView()
  await framed()
  freeTime(true)
  await settled()
  let
    count_statements = COUNT_BLOCKS * (COUNT_SCROLLED + 1)
    want = sumText(COUNT_BLOCKS * count_scrolled, count_statements, countReads(), countDraws())
  expectThat wordsTimes(".times .sum")[0].startsWith(want),
      "le nu le papri cu muvdu kei cu vimcu no temci .i ku'i `" &
      wordsTimes(".times .sum")[0] & "` cu basti `" & want & "`"
  expectThat countDots() == count_statements,
      "le nu le papri cu muvdu kei cu vimcu no jufra .i ku'i " & $countDots() & " mokca cu zvati"

  # lo nu kalri za'u re'u pu lo nu le remoi nu tcidu cu mulno
  freeTime(false)
  await folded()
  await folded()
  await asked(1)
  await folded()
  var count_changes = 0
  let watch = watched(byId("tree"), proc() = inc count_changes)
  await folded()
  freeTime(true)
  await settled()
  watch.disconnect()
  expectThat count_changes == 0,
      "le tricu cu stali va'o lo nu le pagbu po'u `speed` cu kalri re roi ca pa nu tcidu .i " &
      "ku'i cenba " & $count_changes & " roi"
  restoreTime()

  # lo jufra poi zmadu lo linji
  await given(repeat("mi\n\n", COUNT_SHORT).strip)
  let count_slots = queryAll(".times .slot").len
  expectThat countDots() == COUNT_SHORT and count_slots == COUNT_SHORT.slots.len,
      "ro jufra cu ponse pa mokca va'o lo nu pa linji cu vasru su'o re jufra .i ku'i " &
      $countDots() & " mokca .e " & $count_slots & " linji cu zvati"
  expectThat Language.English.pointed(2) in wordsTimes(".times .note"),
      "le pagbu po'u `speed` cu cusku le te kancu be lo jufra pe pa linji .i ku'i `" &
      wordsTimes(".times .note").join(" | ") & "`"
  # pa ju'agri na ponse lo temci be lo purci ju'agri
  #   .i se ki'u bo le sumji be lo temci cu na zmadu le mulno temci
  var ms_statements = 0.0
  for tip in wordsTimes(".times .tip"): ms_statements += tip.split(": ")[^1].milliseconds
  let ms_whole = wordsTimes(".times .sum b")[2].milliseconds
  expectThat ms_statements <= ms_whole + MS_ROUNDED * float(count_slots),
      "le sumji be le temci be ro jufra cu na zmadu le mulno temci .i ku'i `" & $ms_statements &
      "` cu zmadu `" & $ms_whole & "`"

  # pa cnino mulno selci'a poi simsa le purci
  await given("coi rodo\n\nmi klama le zarci")
  await given("coi rodo .i ma nuzba\n\nla .alis. cu cadzu\n\ndo sipna")
  expectThat countDots() == 4,
      "ro jufra pe le cnino selci'a cu se merli va'o lo nu le krasi be le selci'a cu mintu le " &
      "purci .i ku'i " & $countDots() & " mokca cu zvati"

  # pa clani valsi
  let times = byId("times")
  await given(repeat("a", 90) & " .i mi klama")
  for run in Run:
    if run == Run.Words: await pressedStream()
    else: await given("coi " & repeat("a", 90))
    times.style.width = cstring(WIDTH_NARROW)
    times.querySelector("details").setAttribute("open", "")
    for host in queryAll(".times .slot"):
      host.focus()
      let
        tip = host.querySelector(cstring(".tip")).getBoundingClientRect()
        room = times.getBoundingClientRect()
      expectThat tip.left.to(float) >= room.left.to(float) - 1 and
          tip.right.to(float) <= room.right.to(float) + 1,
          "le notci pe le clani valsi na cliva le pagbu po'u `speed` .i ku'i cfari bu'u `" &
          $tip.left.to(float) & "` gi'e fanmo bu'u `" & $tip.right.to(float) & "`"
    expectThat times.scrollWidth.to(int) <= times.clientWidth.to(int) + 1,
        "le clani valsi na cliva le pagbu po'u `speed` .i ku'i `" & $times.scrollWidth.to(int) &
        "` cu zmadu `" & $times.clientWidth.to(int) & "`"
    times.style.width = cstring("")
  await folded()


proc heightsAt(host: JsObject): cstring {.importjs: """(function(host) {
  return Array.from(host.style).filter(name => name.startsWith('--h')).sort()
    .map(name => name + ':' + host.style.getPropertyValue(name)).join(';');
})(#)""".}
  ## le ni ro linji pe pa jufra cu sraji

proc partsNear(): Future[seq[string]] {.async.} =
  ## le pixra be ro jufra ca lo nu le krasi be le papri cu se viska
  ##   .i le pixra cu vasru le ni ro linji cu sraji .e ro cmene be lo linji
  ##   .i lo jufra poi na se pixra cu kunti
  WINDOW.scrollTo(0, 0)
  for _ in 0 ..< FRAMES_HELD: await nextFrame()
  var shown: seq[string]
  for host in queryAll(".part"):
    let is_drawn = not host.firstElementChild.isNull
    shown.add (if is_drawn: $host.heightsAt & $written(host.innerHTML.to(cstring)) else: "")
  result = shown


proc edited(first, last: int, piece: string) =
  ## basti pa pagbu be le selci'a ta'i lo nu le prenu cu ciska
  ##   .i le selci'a cu vasru no lerfu poi zmadu pa me `byte`
  byId("source").focus()
  byId("source").setSelectionRange(first, last)
  if piece.len > 0: inserted(cstring(piece))
  elif last > first: deleted()


proc checkEdits() {.async.} =
  ## cipra lo nu galfi pa ju'agri poi pu se tcidu
  let
    field = byId("source")
    block_long = repeat("mi klama le zarci .i ", COUNT_BLOCK) & "do sipna"
  await given(block_long)
  discard await partsNear()

  # pa lerfu cu galfi pa jufra .a re jufra
  let hosts = queryAll(".part")
  var
    touched: seq[seq[int]]
    reads: seq[int]
  watchParts()
  for k, letter in LETTERS_FIRST:
    let count_read = countRead()
    # le samtci cu denpa lo nu cusku le stuzi be ro jufra
    #   .i ki'u bo pa jufra poi cenba le ni sraji cu muvdu ro bavla'i jufra
    holdEntries()
    edited(k, k, $letter)
    await settled()
    touched.add takeParts()
    reads.add countRead() - count_read
    discard giveEntries()
    discard takeParts()
  let shown = queryAll(".part")
  expectThat shown.len == hosts.len + 1,
      "pa cnino jufra cu zvati .i ku'i " & $(shown.len - hosts.len) & " cnino jufra cu zvati"
  var count_kept = 0
  for k in 1 ..< min(hosts.len, shown.len - 1):
    if hosts[k] == shown[k+1]: inc count_kept
  expectThat count_kept == hosts.len - 1,
      "ro jufra poi se lidne le se galfi cu ralte le dacti be vo'a .i ku'i " & $count_kept &
      " jufra cu ralte ri"
  expectThat touched.allIt(it.len in 1 .. TOUCHED_LETTER_MOST),
      "pa lerfu cu galfi le pixra be pa jufra .i ku'i galfi " & $touched & " jufra"
  expectThat max(reads) <= READ_LETTER_MOST,
      "pa lerfu cu rinka lo nu tcidu pa jufra .i ku'i rinka lo nu tcidu " & $reads & " me `byte`"

  # pa cnino valsi ne'i pa clani nu sitna cu galfi no pixra be lo drata valsi
  #   .i le pu pixra cu stali ca lo nu le nu sitna cu se tcidu
  #   .i ro nu galfi cu jibni le krasi be le nu sitna
  #   .i se ki'u bo so'o spisa cu se tcidu ba ri
  #   .i le romoi jufra cu vasru so'i linji
  #   .i se ki'u bo no spisa cu jmina pa cnino linji ro valsi
  let quoted = "mi cusku lu " & repeat("mi klama le zarci .i ", COUNT_QUOTED_EDITED) &
      "mi klama le blanu ke xamgu zdani be mi"
  await given(quoted)
  discard await partsNear()
  let at_quoted = quoted.find(" .i ")
  for piece in PIECES_QUOTED:
    let words = queryAll("#tree .tk")
    var count_least = words.len
    let watch = watched(byId("tree"), proc() =
      count_least = min(count_least, words.countIt(it.isConnected.to(bool))))
    edited(at_quoted, at_quoted, piece)
    await settled()
    watch.disconnect()
    let count = queryAll("#tree .tk").len
    expectThat count - words.len == piece.splitWhitespace.len,
        "lo cnino valsi pe `" & piece & "` cu se pixra .i ku'i " & $(count - words.len) &
        " cnino valsi cu zvati"
    expectThat count_least >= words.len - REPLACED_WORDS_MOST,
        "lo valsi poi na cenba cu stali ca lo nu `" & piece & "` cu se jmina .i ku'i " &
        $count_least & " lo " & $words.len & " valsi cu stali"

  # le genturfa'i cu spuda pa nu cenba so'u roi
  #   .i le papri cu benji ro bavla'i jufra ta'i pa spisa
  for (piece, after, answers_most) in ANSWERS_QUOTED:
    let quoted = "mi cusku lu " & repeat("mi klama le zarci .i ", COUNT_QUOTED_EDITED) &
        "do sipna" & after
    await given(quoted)
    var count_answers = 0  # li 0 va'o lo nu no gunka cu zasti
    onAnswer(proc() = inc count_answers)
    edited(at_quoted, at_quoted, piece)
    await settled()
    onAnswer(nil)
    expectThat count_answers <= answers_most,
        "le genturfa'i cu spuda su'e " & $answers_most & " roi ca lo nu `" & piece & "` cu se " &
        "jmina pa clani nu sitna .i ku'i spuda " & $count_answers & " roi"

  # le jufra poi se galfi cu se pixra pu lo nu ro bavla'i jufra cu se tcidu
  #   .i ca la'e di'u le selci'a poi na pu se tcidu cu se viska
  await given(TEXT_BEFORE & "\n\n" & block_long)
  edited(TEXT_BEFORE.len, TEXT_BEFORE.len, " do")
  await settled()
  let start_edited = TEXT_BEFORE.len + 5
  var is_early = none(bool)
  let watch_early = watched(byId("tree"), proc() =
    let first = DOCUMENT.querySelector(".para:nth-child(2) .part .tk")
    if is_early.isNone and not first.isNull and $first.textContent.to(cstring) == "ko":
      is_early = some(not DOCUMENT.querySelector(".para:nth-child(2) > .raw").hidden.to(bool)))
  edited(start_edited, start_edited, "ko .i ")
  await settled()
  watch_early.disconnect()
  expectThat is_early == some(true),
      "le jufra poi se galfi cu se pixra pu lo nu le mulno ju'agri cu se tcidu"

  # lo nu sutra ciska ne'i pa clani nu sitna na fanta lo nu le pixra cu cenba
  #   .i ro danfu be le genturfa'i cu rinka lo nu pa lerfu cu se ciska
  await given(TEXT_BEFORE & "\n\n" & quoted)
  edited(TEXT_BEFORE.len, TEXT_BEFORE.len, " do")
  await settled()
  var count_letters, count_changed = 0
  let watch_answered = watched(byId("tree"), proc() =
    if count_changed == 0: count_changed = count_letters)
  onAnswer(proc() =
    if count_letters < LETTERS_ANSWERED_MOST:
      inc count_letters
      edited(start_edited + at_quoted, start_edited + at_quoted, "a"))
  edited(start_edited + at_quoted, start_edited + at_quoted, " .a")
  await settled()
  onAnswer(nil)
  watch_answered.disconnect()
  expectThat count_letters == 0 or count_changed in 1 ..< LETTERS_ANSWERED_MOST,
      "le pixra be pa clani nu sitna cu cenba ca lo nu le prenu cu ciska .i ku'i cenba ba " &
      $count_changed & " lo " & $count_letters & " lerfu"

  # le pagbu poi stali cu cpacu lo cnino cmene .e lo cnino ni sraji
  #   .i no cmene cu zvati le linji pe lo'u mi do le'u pu lo nu zo .alis. cu klama
  for (start, piece) in [("", ""), ("mi do", " la .alis.")]:
    if start.len > 0:
      await given(start)
      discard await partsNear()
      edited(start.len, start.len, piece)
      await settled()
    let
      parts = await partsNear()
      text = $field.value.to(cstring)
    await given("")
    await given(text)
    let fresh = await partsNear()
    expectThat fresh == parts and fresh.len > 0,
        "`" & text[0 ..< min(text.len, 40)] & "` cu se pixra ta'i le mintu ba lo nu galfi"

  # lo jufra poi se lidne pa clani se jmina cu stali ca lo nu ri se tcidu
  await given(block_long)
  discard await partsNear()
  let
    middle = ($field.value.to(cstring)).len div 2
    after = queryAll(".part")
  var count_least = after.len
  let watch = watched(byId("tree"), proc() =
    count_least = min(count_least, after.countIt(it.isConnected.to(bool))))
  edited(middle, middle, " .i " & block_long & " .i ")
  await settled()
  watch.disconnect()
  leaveParts()
  expectThat count_least >= after.len - 2,
      "lo jufra poi na se galfi cu stali ca lo nu pa clani se jmina cu se tcidu .i ku'i " &
      $count_least & " lo " & $after.len & " jufra cu stali"

  # lo bavla'i jufra cu galfi lo du'u xu kau le pu jufra cu srera gi'e na galfi `NIF` pe ri
  await given(TEXT_UNFINISHED)
  for (first, last, piece, count) in [(TEXT_UNFINISHED.len, TEXT_UNFINISHED.len, "i ko", 1),
      (TEXT_UNFINISHED.len, TEXT_UNFINISHED.len + 4, "", 0)]:
    edited(first, last, piece)
    await settled()
    let counts = (queryAll(".fault.manual").len, queryAll(".fault.incomplete").len)
    expectThat counts == (count, 1 - count),
        "le se jdice be `" & TEXT_UNFINISHED & "` cu cenba ca lo nu `i ko` cu klama ja cliva " &
        ".i ku'i " & $counts[0] & " srera .e " & $counts[1] & " jufra poi na mulno cu zvati"

  # ro se galfi cu mintu pa cnino selci'a
  var count_compared = 0
  for form in Form:
    byId(cstring("form-" & $form)).click()
    await given("")
    await given(TEXT_EDITED)
    var
      rng = initRand(SEED_EDITED)
      seen: seq[tuple[text, nif: string, parts: seq[string]]]
    for _ in 0 ..< COUNT_EDITED:
      let
        length = ($field.value.to(cstring)).len
        first = rng.rand(length)
      edited(first, min(length, first + rng.rand(6)), PIECES_EDITED[rng.rand(PIECES_EDITED.high)])
      await settled()
      let parts = await partsNear()
      seen.add ($field.value.to(cstring), nifs(), parts)
    for (text, nif, parts) in seen:
      await given("")
      await given(text)
      expectThat nifs() == nif, "`NIF` pe `" & text & "` cu mintu ba lo nu galfi"
      let fresh = await partsNear()
      expectThat fresh.len == parts.len and fresh.len > 0,
          "`" & text & "` cu vasru " & $fresh.len & " jufra .i ku'i vasru " & $parts.len & " jufra"
      # le ni pa jufra poi na se pixra cu sraji cu jalge lo purci
      for k in 0 ..< min(fresh.len, parts.len):
        if fresh[k].len == 0 or parts[k].len == 0: continue
        inc count_compared
        expectThat fresh[k] == parts[k],
            "le " & $k & " moi jufra pe `" & text & "` cu mintu ba lo nu galfi bu'u le tarmi " &
            "po'u `" & $form & "` .i ku'i\n`" & parts[k] & "`\ncu basti\n`" & fresh[k] & "`"
  expectThat count_compared >= COUNT_COMPARED_LEAST,
      "su'o " & $COUNT_COMPARED_LEAST & " jufra cu se karbi .i ku'i " & $count_compared
  byId("form-bars").click()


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
  PAUSE_STREAM = some(0)
  wrapObserver()
  wrapWorker()
  # le pamoi papri cu cpacu pa se ralte
  #   .i le remoi papri cu cpacu no da
  if is_refused:
    hosted(jsNull)
    wired()
    await settled()
    expectThat $stateHeld().text.to(cstring) == $field.value.to(cstring) and
        ($field.value.to(cstring)).len > 0, "le sabji cu ralte le mupli poi le prenu na galfi ke'a"
    expectThat pacesPressed() == [$PACE_FASTEST] and stateHeld().pace.isUndefined,
        "le papri cu simsa le prenu poi traji lo ka sutra va'o lo nu no da cuxna"
  else:
    let kept = newJsObject()
    kept.text = cstring("lo mlatu cu pinxe")
    kept.form = cstring("nif")
    kept.pace = cstring($Pace.Typist)
    hosted(kept)
    wired()
    await settled()
    expectThat queryAll(".nif").len > 0 and $field.value.to(cstring) == "lo mlatu cu pinxe",
        "le papri cu cpacu le selci'a .e le tarmi vu'o poi le sabji pu ralte ke'a"
    expectThat pacesPressed() == [$Pace.Typist],
        "le papri cu cpacu le se cuxna prenu poi le sabji pu ralte ke'a"
  byId("form-bars").click()
  byId("samples").firstChild.click()
  await settled()
  expectThat queryAll(".part .line").len > 0,
      "le papri cu jarco lo pixra be lo selci'a ca lo nu cfari"
  expectThat $byId("tree").style.getPropertyValue(cstring("--width-tree")).to(cstring) ==
      $byId("tree").getBoundingClientRect().width.to(float) & "px",
      "le papri cu ralte le ni le tricu cu ganra pu lo nu le canko cu cenba"
  ended "Page opens on an example, drawn"

  # pa `Chromium` ka'e jibgau le ni ganra be ro lerfu pa mulno namcu
  #   .i da'i pa selci'a poi cliva le tanxe ne'i le samtci pe pa prenu cu snada vi
  let widths = widthsFaces()
  expectThat widths.allIt(it != round(it)),
      "ro lerfu cu ponse le jetnu ni ganra be vo'a .i ku'i `" & widths.join(", ") & "` cu mulno"
  ended "Letters keep their true widths, so a text that leaves its box for a person leaves it here"

  # ro se cipra
  expectThat all.len >= COUNT_CASES_LEAST,
      "le sabji samtci cu sabji su'o " & $COUNT_CASES_LEAST & " se cipra"
  for k in 0 ..< (if is_refused: COUNT_CASES_LEAST div 2 else: all.high):
    await given(all[k].text)
    expectThat nifs() == all[k].nif,
        "`NIF` pe le " & $k & " moi se cipra cu mintu le me `NIF` me'u pe le jbezba"
    let
      native = all[k].drawn.strip(leading = false).splitLines
      shown = partsShown()
    expectThat shown.len == native.len,
        "le " & $k & " moi se cipra cu ponse lo pixra be " & $native.len & " jufra .i ku'i ponse " &
        "lo pixra be " & $shown.len & " jufra"
    for n in 0 ..< min(shown.len, native.len):
      if shown[n].len == 0: continue
      let want = $written(cstring(native[n]))
      expectThat shown[n] == want,
          "le " & $n & " moi jufra pe le " & $k &
          " moi se cipra cu se pixra ta'i le jbezba .i ku'i\n`" & shown[n] & "`\ncu basti\n`" &
          want & "`"
  ended "Each text reads to NIF and drawing of native build"

  # lo nu ciska
  let typed_text = "mi klama le zarci"
  await given("")
  expectThat $queryAll(".empty")[0].textContent.to(cstring) == messaged(Message.Empty),
      "le kunti papri cu cusku le du'u le prenu ka'e gasnu ma kau"
  field.focus()
  var levels: seq[bool]
  for letter in typed_text:
    inserted(cstring($letter))
    await settled()
    levels.add queryAll(".fault.incomplete").len > 0
  expectThat $field.value.to(cstring) == typed_text,
      "ro lerfu poi le prenu cu ciska ke'a cu klama le ciska tanxe"
  expectThat nifs() == all[0].nif,
      "le tricu be le se ciska selci'a cu mintu le tricu be le mulno selci'a"
  expectThat levels.anyIt(it) and not levels[^1],
      "le selci'a cu denpa ca lo nu ciska gi'e na denpa ca lo nu fanmo"
  ended "Text typed letter by letter waits on its way, and ends as text read whole"

  # lo gensu'a poi dukse
  #   .i le sorcu pe lo nu pilno cu frica ne'i le re cilta
  for count in [COUNT_NESTED_DEEP, 2 * COUNT_NESTED_DEEP]:
    await given("lo " & repeat("nu ", count) & "klama")
    let faults = queryAll(".fault.manual")
    expectThat faults.len == 1 and
        $cstring(REASONS_UNIT[RefusalText.Depth][Language.English]) in
          $faults[0].textContent.to(cstring),
        "le papri cu cusku lo du'u le selci'a cu vasru pa gensu'a poi vasru du'e gensu'a"
  await given("mi klama")
  expectThat queryAll(".fault").len == 0 and queryAll(".line").len > 0,
      "le papri ka'e tcidu ba lo nu to'e curmi le selci'a poi vasru pa gensu'a poi vasru du'e " &
      "gensu'a"
  ended "Text nested too deep is refused by name, and page reads the next text"

  await checkSpeed()
  ended "Panel times each word of a stream and each statement of a text, and only while it is open"
  byId("speed").querySelector("summary").click()
  await nextFrame()
  await checkWords()
  ended "Time of each word runs from when it was due to its tree, by a clock that the test moves"
  await checkStatements()
  ended "Times of a text add up, whatever the person does while it is read"
  await checkEdits()
  ended "Edit of a text read before draws what it changes alone, and ends as a fresh text does"

  # pa nu sitna poi na se fanmo ca lo nu benji
  #   .i le papri cilta po'o cu kancu ro stuzi poi se tcidu
  if is_refused:
    let quoted = "lu" & repeat(" mi klama le zarci .i", COUNT_QUOTED)
    await given(quoted)
    let before = countRead()
    await pressedStream()
    let count_read = countRead() - before
    expectThat count_read < READ_STREAM_MOST * quoted.len,
        "le genturfa'i cu tcidu ro me `byte` me'u pe le se sitna so'u roi ca lo nu benji .i ku'i " &
        "tcidu " & $count_read & " me `byte` ne'i lo se sitna poi vasru " & $quoted.len & " me " &
        "`byte`"
    ended "Stream reads an open quotation in time that grows with its length alone"
  # le ni le papri cu ganra
  await checkWidths()
  ended "Line of the tree breaks at the edge of the page alone, in a small and in a wide window"
  if is_refused:
    reportEnd(if countFailures() > 0: 1 else: 0)
    return

  # lo nu benji
  let tale = all[CASE_TALE]
  await given(tale.text)
  byId("stream").click()
  expectThat field.readOnly.to(bool), "le ciska tanxe cu cpacu no lerfu ca lo nu benji"
  expectThat $byId("stream").textContent.to(cstring) == messaged(Message.Rest),
      "le batke cu cusku lo du'u lo nu danre cu rinka lo nu ro bavla'i valsi cu se viska"
  for language in [Language.Lojban, Language.English]:
    DOCUMENT.querySelector(cstring("[data-language=" & $language & "]")).click()
    expectThat $byId("stream").textContent.to(cstring) == MESSAGES[Message.Rest][language],
        "le batke cu cenba lo ka bangu ma kau ca lo nu benji .i ku'i cusku bau `" & $language & "`"
  var lengths: seq[int]
  while field.readOnly.to(bool):
    let length = ($field.value.to(cstring)).len
    if lengths.len == 0 or lengths[^1] != length: lengths.add length
    expectThat lengths.len < 2 or lengths[^2] < length, "le selci'a cu zenba ca lo nu benji"
    await nextFrame()
  await settled()
  expectThat lengths.len > 20,
      "le papri cu jarco le selci'a ca lo nu benji .i ku'i le selci'a cu cenba " & $lengths.len &
      " roi"
  expectThat nifs() == tale.nif,
      "le tricu be le se benji selci'a cu mintu le tricu be le mulno selci'a"
  byId("stream").click()
  for n in 0 ..< FRAMES_STOPPED: await nextFrame()
  expectThat ($field.value.to(cstring)).len < tale.text.len, "le nu benji cu ca'o fasnu"
  expectThat $stateHeld().text.to(cstring) == tale.text,
      "le sabji cu ralte le mulno selci'a ca lo nu benji"
  byId("stream").click()
  expectThat not field.readOnly.to(bool), "le nu sisti cu curmi lo nu ciska fi le tanxe"
  expectThat $field.value.to(cstring) == tale.text, "le nu sisti cu xruti le mulno selci'a"
  await settled()
  expectThat nifs() == tale.nif, "le nu sisti cu rinka lo nu tcidu le mulno selci'a"
  for text in TEXTS_STOPPED:
    # le genturfa'i cu tcidu le fanmo ba lo nu benji
    await given(text)
    let whole = nifs()
    await pressedStream()
    expectThat nifs() == whole,
        "le tricu be `" & text & "` ba lo nu benji cu mintu le tricu be le mulno selci'a"
  ended "Stream puts word after word, ends as text read whole, and gives text back at a stop"

  # le papri cu muvdu ca lo nu benji
  WINDOW.scrollTo(0, 0)
  await given(repeat("mi klama le zarci .i ", COUNT_FOLLOWED) & "do sipna")
  await pressedStream()
  let bottom = byId("tree").getBoundingClientRect().bottom.to(float)
  expectThat bottom <= WINDOW.innerHeight.to(float) and
      byId("tree").getBoundingClientRect().height.to(float) > WINDOW.innerHeight.to(float),
      "le fanmo be le clani ju'agri cu se viska ba lo nu benji .i ku'i zvati `" & $bottom & "`"
  ended "Stream keeps its end in view, though one paragraph is taller than the view"

  # lo srera
  await given(repeat("mi klama le zarci\n\n", 60) & "do cu cu klama")
  let button = byId("errors")
  expectThat not button.hidden.to(bool) and $button.textContent.to(cstring) == "1 error",
      "le papri cu kancu pa srera"
  button.click()
  await settled()
  await settled()
  let wrong = queryAll(".fault.manual")
  expectThat wrong.len == 1, "pa jufra cu cusku le krinu be le nu sisti"
  if wrong.len == 1:
    let top = wrong[0].getBoundingClientRect().top.to(float)
    expectThat top > 0 and top < DOCUMENT.documentElement.clientHeight.to(float),
        "le nu danre le te kancu cu rinka lo nu le srera cu se viska"
    expectThat "bridi-tail" in $wrong[0].textContent.to(cstring),
        "le srera cu cusku le se nitcu be le gerna"
    expectThat queryAll(".w.stop").len == 1,
        "le valsi poi le gerna cu sisti bu'u ke'a cu ponse pa sinxa"
    let fold = wrong[0].querySelector("details")
    expectThat not fold.open.to(bool) and fold.querySelector("code").offsetHeight.to(int) == 0,
        "le liste be lo selma'o cu ganlo"
    fold.querySelector("summary").click()
    await nextFrame()
    expectThat fold.querySelector("code").offsetHeight.to(int) > 0 and
        "BRIVLA" in $fold.querySelector("code").textContent.to(cstring),
        "le nu danre le te kancu be lo selma'o cu rinka lo nu le liste be ri cu se viska"
  await given("mi klama")
  expectThat byId("errors").hidden.to(bool), "le te kancu cu cliva ca lo nu no srera cu zvati"
  for word in ["ko'a", "ko'e"]:
    # ro ju'agri be le remoi selci'a cu cnino
    await given([word & " cu cu klama", repeat(word & " klama le zarci .i ", COUNT_FOLLOWED) &
        "do sipna", word & " cu cu cadzu"].join("\n\n"))
    WINDOW.scrollTo(0, 0)
    byId("errors").click()
    for n in 0 ..< FRAMES_JUMPED: await nextFrame()
    let top = queryAll(".part")[0].getBoundingClientRect().top.to(float)
    expectThat top > 0 and top < WINDOW.innerHeight.to(float),
        "le pamoi nu danre ba lo nu cnino selci'a cu rinka lo nu le pamoi srera cu se viska .i " &
        "ku'i zvati `" & $top & "`"
  # lo jufra poi na se pixra cu lidne ro srera
  #   .i lo nu la'e di'u se pixra cu muvdu le srera
  const jufra = "mi klama" & repeat(SENTENCE_TALL, COUNT_TALL) & " .i ko'a cu cu klama" &
      repeat(SENTENCE_TALL, 3)
  await given([jufra, jufra, jufra].join("\n\n"))
  WINDOW.scrollTo(0, 0)
  for k in 0 ..< 3:
    # lo nu danre cu se gunka secau lo nu jarco
    await nextTask()
    byId("errors").click()
    expectFitted("errors")
    let
      host = queryAll(".part")[k * (COUNT_TALL + 5) + COUNT_TALL + 1]
      middle_clicked = host.middle
      height_window = WINDOW.innerHeight.to(float)
    expectThat abs(middle_clicked - height_window / 2) < height_window / 4,
        "ro nu danre le te kancu cu rinka lo nu pa darno srera cu zvati le midju be le canko .i " &
        "ku'i le midju be le srera cu zvati `" & $middle_clicked & "`"
    # lo jufra poi ba se pixra cu ka'e muvdu le srera ca su'o nu jarco poi le papri na jitro ke'a
    var count_waiting = 0
    for part in queryAll(".part.plain"):
      if part.middle in 0.0 .. height_window: inc count_waiting
    expectThat count_waiting == 0,
        "ro jufra poi zvati le canko cu se pixra ca lo nu danre .i ku'i " & $count_waiting &
        " jufra cu denpa"
    for n in 0 ..< FRAMES_RESTED: await nextFrame()
    let middle_rested = host.middle
    expectThat abs(middle_rested - middle_clicked) < 1,
        "le srera cu stali ca lo nu lo jibni jufra cu se pixra .i ku'i muvdu `" & $middle_clicked &
        "` `" & $middle_rested & "`"

  # le prenu ka'e muvdu le papri ca lo bavla'i nu jarco
  await nextTask()
  byId("errors").click()
  WINDOW.scrollBy(0, 40)
  let place_scrolled = WINDOW.scrollY.to(float)
  for n in 0 ..< FRAMES_HELD: await nextFrame()
  expectThat abs(WINDOW.scrollY.to(float) - place_scrolled) < 1,
      "le papri cu fanta no nu le prenu cu muvdu ri ba lo nu danre le te kancu .i ku'i zvati `" &
      $WINDOW.scrollY.to(float) & "` secau lo nu zvati `" & $place_scrolled & "`"
  ended "Error is counted, reached by a click, and says what the grammar needs"

  # lo jufra poi vasru no valsi
  for (text, count_words, count_parts) in COUNTS:
    await given(text)
    var count_changes = 0
    let watch = watched(byId("tree"), proc() = inc count_changes)
    for _ in 0 ..< FRAMES_QUIET: await nextFrame()
    watch.disconnect()
    expectThat count_changes == 0,
        "le tricu be `" & text & "` cu stali .i ku'i cenba " & $count_changes & " roi"
    let status = $byId("status").textContent.to(cstring)
    expectThat status == Language.English.counted(count_words, count_parts),
        "le papri cu kancu ro jufra pe `" & text & "` zi'e poi vasru su'o valsi .i ku'i `" &
        status & "`"
  await given("mi klama. .i do cadzu")
  await given("mi klama  .i do cadzu")
  expectThat "klama." notin $queryAll(".part")[0].textContent.to(cstring),
      "lo sinxa poi se lidne le romoi valsi pe pa jufra cu mintu ne'i le selci'a .e le pixra"
  ended "Tree rests once read, and counts and draws what its text holds"

  # le pixra be ro linji cu mapti le stuzi be ro valsi
  #   .i no linji cu gapru pa cmene
  for text in TEXTS_BARS:
    await given(text)
    discard await partsNear()
    for language in LANGUAGES_OTHER:
      DOCUMENT.querySelector(cstring("[data-language=" & $language & "]")).click()
      expectBarred($language & ": " & text)
      expectThat layersNamed(cstring($language)),
          "ro pixra be lo linji cu cusku bau `" & $language & "` gi'e se mipri lo tcidu bacru"
    let missed = strokesMissed()
    expectThat missed.len > 0 and missed.allIt($it == ""),
        "le farna pe le prenu cu penmi ro linji bu'u ro stuzi be ri .i ku'i `" &
        missed.mapIt($it).join(" ") & "` na go'i"
    let labels = labelsShown()
    expectThat labels.len > 0 and labels.allIt($it == ""),
        "no linji cu gapru pa cmene ne'i le pixra be `" & text & "` .i ku'i su'o linji cu gapru `" &
        labels.mapIt($it).join(" ") & "`"
    let
      copied = $byId("tree").selected
      names = queryAll(".bars text").mapIt($it.textContent.to(cstring))
    expectThat text.splitWhitespace.join in copied.splitWhitespace.join and
        names.allIt(it notin copied),
        "lo selci'a poi se fukpi cu vasru no cmene be lo linji .i ku'i `" & copied & "`"
  ended "Bar lies under each of its words, covers no label, and stays out of copied text"

  # pa clani selci'a
  let book = all[^1]
  byId("source").value = cstring(book.text)
  field.fired("input")
  while queryAll(".part .line").len == 0: await nextFrame()
  expectThat $byId("tree").getAttribute(cstring("aria-busy")).to(cstring) == "true",
      "le pamoi tricu cu zvati ca lo nu le cukta ca'o se tcidu"
  await settled()
  expectThat nifs() == book.nif, "`NIF` pe le cukta cu mintu le me `NIF` me'u pe le jbezba"
  let count_drawn = queryAll(".part .line").len
  expectThat count_drawn > 0 and count_drawn < DRAWN_BOOK_MOST,
      "le papri cu pixra lo jufra poi jibni le se viska po'o .i ku'i pixra " & $count_drawn &
      " jufra"
  let hosts = queryAll(".para")
  hosts[^1].scrollIntoView()
  await settled()
  await settled()
  expectThat not hosts[^1].querySelector(cstring(".line")).isNull,
      "le fanmo be le cukta cu se pixra ca lo nu se viska"
  expectThat hosts[0].querySelector(cstring(".line")).isNull, "le krasi be le cukta ba'o se pixra"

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
      "pa nu dunda cu vasru le nu le pagbu cu klama .e le nu le pagbu cu cliva"
  expectThat host_passed.querySelector(cstring(".line")).isNull,
      "lo pagbu poi cliva pu lo nu le papri cu facki cu na se pixra"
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
      "le nu ciska cu ralte ro ju'agri .i ku'i " & $count_kept & " lo " & $hosts.len & " ju'agri " &
      "cu stali"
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
  expectThat count_partial > 0,
      "lo jufra pe pa clani ju'agri cu se pixra ca lo nu le drata cu ca'o se tcidu"
  expectThat ($rest_partial).endsWith("do sipna"),
      "le selci'a poi denpa cu cnita le jufra poi se pixra"
  expectThat queryAll(".part").len == COUNT_BLOCK + 1,
      "ro jufra cu zvati pa roi .i ku'i " & $queryAll(".part").len & " jufra cu zvati"
  expectThat DOCUMENT.querySelector(cstring(".raw")).textContent.to(cstring) == cstring(""),
      "no selci'a cu denpa ba lo nu le ju'agri cu se tcidu"
  ended "Long block draws each settled statement while its rest is read"

  # lo tarmi
  await given(all[2].text)
  byId("form-bars").parentElement.pressed("ArrowRight")
  expectThat queryAll(".boxes .n").len > 0 and queryAll(".line").len == 0,
      "le farna batke cu rinka lo nu jarco lo tanxe"
  expectThat DOCUMENT.activeElement == byId("form-boxes"),
      "le se jundi batke cu du le batke be le tarmi"
  byId("form-nif").click()
  expectThat queryAll(".nif").mapIt($it.textContent.to(cstring)).join("\n") & "\n" == all[2].nif,
      "le tarmi po'u `NIF` cu jarco le datni poi lo samtci cu tcidu ke'a"
  byId("form-nif").parentElement.pressed("ArrowLeft")
  byId("form-nif").parentElement.pressed("ArrowLeft")
  expectThat queryAll(".line").len > 0, "le farna batke cu xruti le linji"
  ended "Three forms of one tree answer to clicks and arrow keys"

  # le tcini poi stali ca lo nu lo sabji cu basti le papri
  byId("form-boxes").click()
  await given("mi klama")
  expectThat $stateHeld().text.to(cstring) == "mi klama" and
      $stateHeld().form.to(cstring) == "boxes",
      "le sabji cu ralte le selci'a .e le tarmi vu'o pe le papri"
  byId("form-bars").click()
  ended "Text and form outlive new version of page"

  # le stuzi be le papri
  let
    path = DOCUMENT.querySelector(cstring(".place nav"))
    stedu = DOCUMENT.querySelector(cstring("h1"))
    name = ($stedu.textContent.to(cstring)).split(": ")[0]
  expectThat $DOCUMENT.title.to(cstring) == $path.textContent.to(cstring) & " › " & name,
      "le cmene be le papri cu du le judri linji ce'o le cmene be le vi selgu'a .i ku'i du `" &
      $DOCUMENT.title.to(cstring) & "`"
  expectThat path.getBoundingClientRect().bottom.to(float) <=
      stedu.getBoundingClientRect().top.to(float), "le judri linji cu gapru le stedu"
  let link = path.querySelector(cstring("a"))
  expectThat ($link.href.to(cstring)).startsWith("https://claude.ai/artifact/"),
      "le judri linji cu judri le papri poi jarco ro selgu'a"
  link.focus()
  expectThat link.roomRing >= 0,
      "le korbi be le se jundi cu zvati le canko .i ku'i le jbini cu du `" & $link.roomRing & "`"
  link.blur()
  ended "Page gives its place among all pages, above its heading and as its title"

  # lo valsi poi se jarco
  await given(TEXT_REFUSED)
  let
    count_faults = queryAll(".fault").len
    title = DOCUMENT.title.to(cstring)
  for language in LANGUAGES_OTHER:
    DOCUMENT.querySelector(cstring("[data-language=" & $language & "]")).click()
    await settled()
    expectThat $DOCUMENT.querySelector(cstring(".page")).lang.to(cstring) == $language,
        "le papri cu cusku le cmene be le bangu pe vo'a"
    expectThat DOCUMENT.title.to(cstring) == title,
        "le cmene be le papri cu stali ca lo nu le bangu cu cenba"
    var known = @WORDS_SHOWN
    for message in Message: known.add MESSAGES[message][language]
    for names in NAMES_CATEGORY: known.add names[language]
    for words in wordsOutside():
      # le cmene be pa linji cu vasru pa valsi be le te kancu .e pa cmene be le gerna
      expectThat $words in known or ($words).split(" · ")[0] in known,
          "le liste be lo notci cu vasru `" & $words & "`"
    let levels = [Message.Refused, Message.Unfinished, Message.Note]
    expectThat queryAll(".fault b").mapIt($it.textContent.to(cstring)).deduplicate.len ==
        levels.len and queryAll(".fault").len == count_faults,
        "ro srera cu stali ca lo nu le bangu cu cenba"
    for name in queryAll(".fault b"):
      expectThat $name.textContent.to(cstring) in levels.mapIt($cstring(MESSAGES[it][language])),
          "le se jdice be pa srera cu se cmene bau `" & $language & "`"
    for fold in queryAll(".fault summary"): fold.click()
    let cut = boxesCut()
    expectThat cut.len == 0,
        "no valsi cu cliva le tanxe pe vo'a bau `" & $language & "` .i ku'i `" &
        cut.mapIt($it).join(", ") & "` cu cliva"
  for host in queryAll("[data-caption]"):
    host.textContent = cstring(repeat($host.textContent.to(cstring) & " ", 3))
  expectThat boxesCut().len == 0,
      "lo valsi poi rapli li 3 na cliva le tanxe pe vo'a .i ku'i `" &
      boxesCut().mapIt($it).join(", ") & "` cu cliva"
  ended "Each shown word comes from the tables, and stands in its box in each language"

  reportEnd(if countFailures() > 0: 1 else: 0)


# le gunka cu cfari fi le mintu samtci
#   .i ku'i ri cipra no da
if not DOCUMENT.isNull:
  initReporter()
  discard runSuite()
