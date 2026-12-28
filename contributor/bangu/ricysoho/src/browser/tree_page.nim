## jitro le papri pe lo tricu to `pages/tree.html` toi ne'i `JavaScript`
##   .i `parseLojbanLive` po'o cu dunda `NIF` le papri to `#1764` toi
##   .i `tree.nim` cu pixra ri
##
##   |---------------|-----------------------------------------------------------------------------|
##   | lo cmene      | lo smuni                                                                    |
##   |---------------|-----------------------------------------------------------------------------|
##   | `typed`       | le papri cu tcidu pa cnino selci'a gi'e ralte lo ju'agri poi na cenba       |
##   | `readAll`     | le genturfa'i cu tcidu ro ju'agri poi na pu se tcidu                        |
##   | `drawn`       | pixra pa jufra                                                              |
##   | `barred`      | pixra ro linji .e ro cmene poi pa linji cu ganra ke'a                       |
##   | `streamed`    | punji pa valsi le selci'a ca ro nu denpa                                    |
##   | `paced`       | cuxna le ni le papri cu sutra benji                                         |
##   | `formed`      | cuxna le tarmi be le tricu                                                  |
##   | `spoke`       | cuxna le bangu be le papri                                                  |
##   | `timedAnew`   | cfari pa cnino nu merli lo temci to `speed.nim` toi                         |
##   | `wired`       | jitro ro batke                                                              |
##   |---------------|-----------------------------------------------------------------------------|
##
## ni'o ro ju'agri cu se tcidu sepli
##   .i pa genturfa'i cu tcidu ro ju'agri ta'i lo nu `rewind` cu katna le pu selci'a bu'u li 0
##   .i ki'u bo pa nu sitna poi na se fanmo cu kuspe le romoi be le ju'agri po'o
##   .i jdima fa lo nu pa nu sitna poi kuspe re ju'agri cu se fendi
##
## ni'o le ju'agri poi le prenu cu galfi cu se tcidu fi le pamoi lerfu poi frica
##   .i `replace` cu basti le lerfu poi frica po'o va'o lo nu ri du pa cmalu spisa
##   .i va'o lo drata `rewind` cu katna le pu selci'a bu'u ri
##   .i se ki'u bo le jdima be pa valsi cu cmalu bu'u ro stuzi be pa clani ju'agri to `#1917` toi
##   .i jdima fa lo nu le pamoi lerfu poi se ciska ne'i pa drata ju'agri cu rinka lo nu ri mulno se
##       tcidu
##
## ni'o ro jufra poi le prenu na galfi ke'a cu ralte le dacti be vo'a to `hung` toi
##   .i la'e di'u jetnu ji'a va'o lo nu le jufra cu muvdu
##   .i se ki'u bo pa dacti cu ralte le stuzi be le jufra be vo'a ta'i pa ckaji pe `JavaScript` gi'e
##       na ralte ri ta'i pa ckaji pe `HTML`
##   .i ki'u bo le papri cu galfi le stuzi be ro bavla'i jufra ca lo nu pa cnino jufra cu zvati
##
## ni'o le porsi be lo nu tcidu cu du le ju'agri poi se galfi ce'o lo ju'agri poi jibni le se viska
##     ce'o ro drata
##   .i le genturfa'i cu cpacu pa ju'agri ta'i lo cmalu spisa
##   .i se ki'u bo pa cnino ju'agri cu denpa pa spisa po'o
##
## ni'o ro jufra poi darno le se viska cu selci'a po'o
##   .i le papri cu pixra pa jufra ca lo nu ri jibni to `IntersectionObserver` toi
##   .i ba bo lo nu ri darno cu vimcu le pixra gi'e ralte le ni ri sraji
##   .i jdima fa lo nu pa jufra poi na pu jibni cu cenba le ni sraji ca lo nu ri se pixra
##
## ni'o `tallier` cu merli lo temci ca lo nu le pagbu po'u `speed` cu kalri po'o to `VII.4` toi
##   .i le nu kalri cu rinka lo nu le genturfa'i cu rapli tcidu le mulno selci'a
##   .i se ki'u bo pa nu danre cu banzu lo nu le prenu cu viska lo temci
##   .i jdima fa lo nu pa clani selci'a cu se tcidu re roi
##   .i ca lo nu merli pa selci'a kei le genturfa'i cu tcidu ta'i le porsi be le selci'a po'o
##   .i jdima fa lo nu pa ju'agri poi co'a jibni le se viska cu denpa ro purci ju'agri
##   .i no nu pixra le vi pagbu cu nenri pa temci va'o lo nu no da cuxna pa bangu ca lo nu benji
##   .i ki'u bo le papri cu pixra le pagbu ca lo nu no valsi cu denpa
##   .i le temci be lo nu pa valsi cu se tcidu cu vasru le temci be lo nu benji fi le gunka
##   .i ku'i le gunka cu merli le temci be pa jufra to `timings.nim` toi
##   .i se ki'u bo le nu merli cu rinka no nu tcidu

{.experimental: "strictFuncs".}

import std/[algorithm, asyncjs, jsffi, math, options, sequtils, strutils]

from crier import GroupNotice
import tallier except Part, Row, Task

import ../javascript/[bridge, live_text]
import ../ricysoho/[layers, nif, samples, style, terms, timings]
import ./[captions, markup, pace, speed, tree]

static: doAssert IS_TIMED, "le papri cu bilga lo ka merli le temci pe ro jufra .i ko pilno " &
    "`-d:ricysoho.timed`"


type
  Form* {.pure.} = enum  ## le tarmi be le tricu
    Bars = "bars", Boxes = "boxes", Nif = "nif"

  Stage {.pure.} = enum  ## le klesi be lo temci poi `tallier` cu merli ke'a
    Word  ## lo nu pa valsi cu klama kei ku bi'o lo nu le tricu be le valsi cu se pixra
    Text  ## lo nu le genturfa'i cu tcidu pa mulno selci'a kei .e lo nu le papri cu pixra
    Drawing  ## lo nu le papri cu pixra

  Arrival = object  ## pa valsi poi klama gi'e na pu se pixra
    name: string
    place: int  ## le namcu be le valsi
    ms_from: float
      ## le tcika be lo nu le valsi cu bilga lo ka klama
      ##   .i va'o lo nu le papri cu lerci kei le valsi cu klama ba ri
    opening: Option[Opening]  ## no da va'o lo nu `tallier` na ka'e ralte le valsi
    id: Option[int]  ## le ju'agri poi vasru le valsi
    finish: int  ## le fanmo be le valsi ne'i le ju'agri
    is_timed: bool
      ## xu le temci be le valsi cu se jarco
      ##   .i na go'i va'o lo nu no da ka'e viska le papri ca lo nu le valsi cu denpa

  Clocked = object  ## ro se merli poi le pagbu po'u `speed` cu jarco ke'a
    run: Run
    pace: Pace  ## le prenu poi le papri cu simsa ke'a ca lo nu benji le se merli
    is_asked: bool  ## xu le genturfa'i cu nitcu lo nu tcidu le mulno selci'a
    is_reading: bool  ## xu le genturfa'i ca'o tcidu le mulno selci'a
    is_due: bool  ## xu le papri cu pixra le pagbu ca le bavla'i nu jarco
    timed: seq[Timed]  ## ro valsi .a ro jufra
    arrivals: seq[Arrival]  ## ro valsi poi denpa ta'i le porsi be lo nu klama
    opening: Opening  ## le mulno selci'a poi le genturfa'i ca'o tcidu
    ms_whole: float  ## le temci be lo nu tcidu le mulno selci'a
    spent: seq[Spent]  ## ro temci pe le ju'agri poi le genturfa'i ca'o tcidu
    ms_frame: float
      ## le tcika be lo nu le romoi valsi cu mulno
      ##   .i `frame` pe `tallier` cu cfari ca le mintu tcika

  Paragraph = object
    ## pa ju'agri be le selci'a
    ##   .i ri se namcu ta'i le stuzi be vo'a ne'i `paragraphs`
    ##   .i le namcu cu stali
    text: string
    is_live: bool  ## xu le ju'agri cu zvati le selci'a ca
    is_read: bool  ## xu `parts` cu tcidu `text`
    is_near: bool  ## xu le ju'agri cu jibni le se viska
    is_again: bool  ## xu le genturfa'i cu rapli tcidu le ju'agri poi pu se pixra
    parts: seq[Part]
    bounds: seq[Slice[int]]
    shown: string  ## le selci'a poi `parts` cu krasi ke'a
    host: JsObject  ## le dacti pe le ju'agri
    rest: JsObject  ## le dacti pe le selci'a poi na pu se tcidu
    hosts: seq[JsObject]  ## le dacti pe ro jufra
    is_drawn: seq[bool]
    lines: seq[LineDrawn]
      ## ro da poi jdice le pixra be ro jufra
      ##   .i kunti va'o lo nu le jufra na se pixra kei .a lo nu le tarmi na du `Form.Bars`
    count_rest: int  ## lo ni le selci'a poi na pu se tcidu cu clani ca le romoi nu pixra
    count_words: int  ## le te kancu be lo valsi pe `parts`
    count_errors: int  ## le te kancu be lo srera pe `parts`

  Held = object  ## le selci'a poi le genturfa'i cu ralte ke'a
    id: int
    text: string
    nif: cstring
    tail: cstring
    ends: seq[int]  ## le fanmo be ro linji pe `nif` to `settle` toi
    ahead: int  ## lo ni lo jufra pe le ju'agri cu stali ba lo romoi nu pixra
    is_ended: bool  ## xu le genturfa'i pu tcidu le fanmo be `text`

  StatePage = object  ## le ca tcini be le papri
    reader: JsObject
    held: Held
    paragraphs: seq[Paragraph]
      ## ro ju'agri poi pu zasti
      ##   .i pa ju'agri poi se vimcu cu ralte le stuzi be vo'a po'o
      ##   .i se ki'u bo pa namcu cu no roi sinxa pa drata ju'agri
    order: seq[int]
      ## le namcu be ro ju'agri poi zvati ca ta'i le porsi be le selci'a
      ##   .i le papri cu galfi le vi liste po'o ca ro nu ciska
      ##   .i ki'u bo lo nu fukpi ro tricu be pa clani selci'a cu nitcu so'i `ms`
    id_edited: int  ## le ju'agri poi le prenu cu galfi ca le romoi
    is_reading: bool
    form: Form
    language: Language
    count_streams: int
      ## le te kancu be lo nu benji be'o poi pu cfari
      ##   .i lo cnino cu sisti le slabu
    is_streaming: bool
    pace: Option[Pace]
      ## le prenu poi le papri cu simsa ke'a lo ka sutra ca lo nu benji
      ##   .i no da va'o lo nu no da pu cuxna
    due: Option[float]
      ## le tcika be lo nu le bavla'i valsi cu bilga lo ka klama
      ##   .i no da va'o lo nu le nu benji cu cfari za'u re'u
    text_streamed: cstring  ## le mulno selci'a be lo nu benji
    words_read: WordsRead  ## le klesi be ro valsi poi le papri pu tcidu
    at_error: int  ## le stuna'u be le srera poi le batke cu muvdu fi ke'a ca le romoi
    clocked: Clocked
    width_tree: float  ## le ni le tricu cu ganra ca le romoi nu pixra ro linji
    width_letters: float  ## le ni le mupli be lo lerfu cu ganra ca le romoi nu merli ro cmene


const  # lo stodi pe le papri
  BYTES_PIECE = 400
    ## le ni pa spisa poi le genturfa'i cu cpacu ke'a cu clani
    ##   .i pa cnino lerfu cu denpa su'e pa spisa
    ##   .i lo spisa poi zmadu lo ka clani cu jmina lo temci le nu denpa
    ##   .i lo spisa poi mleca lo ka clani cu jmina lo temci le nu tcidu ro spisa po'o
    ##   .i ro le namcu poi jdice cu zvati la'o gy. PROVENANCE.md .gy.
  PIXELS_NEAR = 900.0
    ## le ni le papri cu pixra lo jufra poi na ca'o se viska
    ##   .i pa nu danre cu muvdu su'e pa canko
    ##   .i ji'i `900px` cu ni pa canko pe lo skami cu sraji
    ##   .i se ki'u bo lo jufra ba'o se pixra ca lo nu co'a se viska
  PIECES_WHOLE = 2
    ## lo ni pa ju'agri cu se tcidu gi'e na se pixra
    ##   .i va'o lo nu pa ju'agri cu clani zmadu kei ro stodi jufra cu se pixra ca lo nu ro drata cu
    ##       se tcidu
    ##   .i se ki'u bo le pu tricu be pa tordu ju'agri cu stali ca ro nu ciska
  PARTS_AT_ONCE = 2
    ## lo ni lo cnino jufra cu se pixra secau lo nu denpa le nu jibni
    ##   .i pa lerfu cu ka'e fendi pa jufra fi re jufra
    ##   .i lo drata cnino jufra cu se pixra ca lo nu `IntersectionObserver` cu cusku ke'a
  SLACK_FOLLOWED = 80.0
    ## lo ni le fanmo be le tricu cu ka'e cnita le canko gi'e se jinvi lo du'u se viska
    ##   .i pa tordu jufra cu sraji `77px`
    ##   .i se ki'u bo le papri cu jersi le fanmo ba ji'a lo nu pa tordu jufra cu se jmina
  KEY_LANGUAGE = cstring("ricysoho-language")  ## le cmene be le se ralte be lo nu cuxna le bangu
  ACTS_AT_ONCE = 8  ## lo ni lo valsi cu ka'e denpa ne'i `tallier` to `SPANS_MAX` toi


var
  PAUSE_STREAM* = none(int)
    ## le temci poi jbini re valsi ca lo nu lo cipra cu jitro le papri
    ##   .i se cenba ki'u lo nu lo cipra cu denpa no temci to `IX.12` toi
    ##   .i no da va'o lo nu no cipra cu jitro
  STATE = StatePage(id_edited: -1, held: Held(id: -1))  ## le ca tcini be le papri
  WIDTHS_LABEL: array[Category, float]
    ## le ni ro cmene be lo linji cu ganra ta'i le bangu poi se cuxna to `measured` toi
  TALLY: Tally[Stage]  ## le merli be lo temci


let
  DOCUMENT {.nodecl, importc: "(typeof document === 'undefined' ? null : document)".}: JsObject
    ## le papri
    ##   .i `null` ne'i lo gunka
  WINDOW {.nodecl, importc: "(typeof window === 'undefined' ? null : window)".}: JsObject
    ## le canko
    ##   .i `null` ne'i lo gunka


proc byId(id: cstring): JsObject {.importjs: "document.getElementById(#)".}
  ## le dacti poi se cmene `id`
  ##   .i lo korbi be `JS`
proc width(host: JsObject): float {.importjs: "#.getBoundingClientRect().width".}
  ## le ni pa dacti cu ganra
  ##   .i lo korbi be `JS`
proc onResized(hosts: seq[JsObject], then: proc()) {.importjs: "(function(hosts, then) { " &
    "const watch = new ResizeObserver(function() { then(); }); " &
    "hosts.forEach(function(host) { watch.observe(host); }); })(#, #)".}
  ## gasnu ba ro nu su'o dacti cu cenba le ni vo'a barda
  ##   .i pa roi fasnu ji'a ca lo nu cfari
  ##   .i lo korbi be `JS`
proc queryAll(host: JsObject, selector: cstring): seq[JsObject]
  {.importjs: "Array.from(#.querySelectorAll(#))".}
  ## ro dacti poi mapti `selector`
  ##   .i lo korbi be `JS`
proc created(tag: cstring): JsObject {.importjs: "document.createElement(#)".}
  ## zbasu pa dacti
  ##   .i lo korbi be `JS`
proc snapshotHot(state: proc(): JsObject) {.importjs: "(function(state) { " &
  "var hot = window.claude && window.claude.hot; if (hot && hot.snapshot) hot.snapshot(state); " &
  "})(#)".}
  ## dunda pa fancu poi jarco le ca tcini be le papri ku'o lo sabji be le papri
  ##   .i lo korbi be `JS`
proc readyHot(then: proc(kept: JsObject)) {.importjs: "(function(then) { " &
  "var hot = window.claude && window.claude.hot; " &
  "if (hot && hot.ready) hot.ready(function(kept) { then(kept || null); }); else then(null); " &
  "})(#)".}
  ## gasnu ba lo nu lo sabji be le papri cu dunda le tcini poi pu selcfi
  ##   .i lo korbi be `JS`
proc attribute(host: JsObject, name, value: cstring) {.importjs: "#.setAttribute(#, #)".}
  ## punji pa ckaji
  ##   .i lo korbi be `JS`
proc attributeIs(host: JsObject, name: cstring, is_on: bool)
  {.importjs: "#.setAttribute(#, String(#))".}
  ## punji `true` .a `false` pa ckaji
  ##   .i lo korbi be `JS`
proc detached(host: JsObject) {.importjs: "#.remove()".}
  ## vimcu pa dacti
  ##   .i `jsffi` cu dunda pa se cpacu fi ro fancu
  ##   .i `Nim 2.4.4` cu punji le romoi be lo nu gasnu poi dunda da le bartu be `continue`
  ##   .i se ki'u bo le vi fancu cu dunda no da
  ##   .i lo korbi be `JS`
proc isBefore(host, next: JsObject): bool {.importjs: "(#.nextSibling === #)".}
  ## xu `next` cu lamji bavla'i `host`
  ##   .i `null` cu sinxa lo nu no da cu bavla'i
  ##   .i lo korbi be `JS`
proc toggled(host: JsObject, class: cstring, is_on: bool) {.importjs: "#.classList.toggle(#, #)".}
  ## punji ja vimcu pa klesi pe `CSS`
  ##   .i lo korbi be `JS`
proc styled(host: JsObject, name, value: cstring) {.importjs: "#.style.setProperty(#, #)".}
  ## punji pa ckaji pe `CSS`
  ##   .i lo korbi be `JS`
proc layer(host: JsObject): JsObject {.importjs: "#.children[1]".}
  ## le pixra be ro linji pe pa jufra
  ##   .i lo korbi be `JS`
proc spliced(line: JsObject, at, count: int, html: cstring) {.importjs: "(function(line, at, " &
    "count, html) { const range = document.createRange(); range.setStart(line, at); " &
    "range.setEnd(line, at + count); range.deleteContents(); " &
    "range.insertNode(range.createContextualFragment(html)); })(#, #, #, #)".}
  ## pa cnino selci'a be fi `HTML` cu basti lo dacti pe `line`
  ##   .i `at` cu stuna'u le pamoi be ri
  ##   .i `count` cu te kancu ri
  ##   .i lo korbi be `JS`
proc followed(line: JsObject, html: cstring) {.importjs: "(function(line, html) { " &
    "while (line.nextSibling) line.nextSibling.remove(); " &
    "line.insertAdjacentHTML('afterend', html); })(#, #)".}
  ## pa cnino selci'a be fi `HTML` cu basti ro dacti poi se lidne `line`
  ##   .i lo korbi be `JS`
proc rewindLive(reader: JsObject, at: int): Future[JsObject] {.importjs: "#.rewind(#)".}
  ## katna le selci'a be le genturfa'i
  ##   .i lo korbi be `JS`
proc replaceLive(reader: JsObject, first, last: int, piece: cstring): Future[JsObject]
  {.importjs: "#.replace(#, #, #)".}
  ## basti pa pagbu be le selci'a be le genturfa'i pa spisa
  ##   .i lo korbi be `JS`
proc pushLive(reader: JsObject, piece: cstring): Future[JsObject] {.importjs: "#.push(#)".}
  ## dunda pa spisa le genturfa'i
  ##   .i lo korbi be `JS`
proc finishLive(reader: JsObject): Future[JsObject] {.importjs: "#.finish()".}
  ## fanmo le selci'a be le genturfa'i
  ##   .i lo korbi be `JS`
proc timeLive(reader: JsObject, is_on: bool) {.importjs: "#.time(#)".}
  ## co'a ja co'u cpedu lo temci be ro jufra
  ##   .i lo korbi be `JS`
proc linesNif(nif: cstring): seq[cstring] {.importjs: "#.split('\\n').filter(Boolean)".}
  ## ro linji poi na kunti
  ##   .i lo korbi be `JS`
proc cutFrom(text: cstring, at: int): cstring {.importjs: "#.slice(#)".}
  ## le selci'a poi lidne no lerfu poi purci `at`
  ##   .i lo korbi be `JS`
proc cut(text: cstring, at: int): cstring {.importjs: "#.slice(0, #)".}
  ## le selci'a poi lidne `at` ta'i `UTF-16`
  ##   .i lo korbi be `JS`
proc scrollToEnd(host: JsObject) {.importjs: "#.scrollIntoView({block: 'end'})".}
  ## gasnu lo nu le papri cu muvdu kei lo nu le fanmo be pa dacti cu se viska
  ##   .i lo korbi be `JS`
proc paused(milliseconds: int): Future[void] {.importjs:
  "new Promise(function(resolve) { setTimeout(resolve, #); })".}
  ## denpa pa temci
  ##   .i lo korbi be `JS`
proc isUnseen(): bool {.importjs: "(document.hidden)".}
  ## xu no da ka'e viska le papri ki'u lo nu lo drata papri cu se jarco
  ##   .i lo korbi be `JS`
proc shownAnew(): Future[void] {.importjs:
  "new Promise(function(resolve) { document.addEventListener('visibilitychange', " &
  "function() { resolve(); }, {once: true}); })".}
  ## denpa lo nu le papri cu co'a ja co'u ka'e se viska
  ##   .i lo korbi be `JS`
proc nextFrame(): Future[void] {.importjs:
  "new Promise(function(resolve) { requestAnimationFrame(function() { resolve(); }); })".}
  ## denpa le bavla'i nu jarco
  ##   .i lo korbi be `JS`
proc onFrame(then: proc()) {.importjs: "requestAnimationFrame(function() { #(); })".}
  ## gasnu ca le bavla'i nu jarco
  ##   .i lo korbi be `JS`
proc clock(): float {.importjs: "performance.now()".}
  ## le cabna tcika ta'i le mintu junla be `tallier`
  ##   .i lo korbi be `JS`
proc initObserver(seen: proc(entries: seq[JsObject]), margin: cstring): JsObject {.importjs:
  "new IntersectionObserver(#, {rootMargin: #})".}
  ## zgana lo nu pa dacti cu jibni ja darno le se viska
  ##   .i lo korbi be `JS`
proc rect(host: JsObject): JsObject {.importjs: "#.getBoundingClientRect()".}
  ## le stuzi be pa dacti
  ##   .i lo korbi be `JS`
proc stored(key: cstring): cstring {.importjs:
  "(function(k) { try { return localStorage.getItem(k) || ''; } catch (e) { return ''; } })(#)".}
  ## le se ralte .a le kunti va'o lo nu le samtci cu to'e curmi
  ##   .i lo korbi be `JS`
proc storedTo(key, value: cstring) {.importjs:
  "(function(k, v) { try { localStorage.setItem(k, v); } catch (e) {} })(#, #)".}
  ## ralte pa selci'a
  ##   .i no da fasnu va'o lo nu le samtci cu to'e curmi
  ##   .i lo korbi be `JS`
proc parsed(text: cstring): seq[JsObject] {.importjs: "JSON.parse(#)".}
  ## tcidu pa liste ta'i `JSON`
  ##   .i lo korbi be `JS`
proc languagesAsked(): seq[cstring] {.importjs:
  "Array.from(navigator.languages || [navigator.language || ''])".}
  ## ro bangu poi le samtci cu cpedu ke'a
  ##   .i lo korbi be `JS`


var OBSERVER: JsObject
  ## le zgana be ro ju'agri .e ro jufra
  ##   .i `nil` pu lo nu le papri cu cfari


template paragraph(id: int): untyped = STATE.paragraphs[id]
  ## pa ju'agri secau lo nu fukpi ri ne'i `JavaScript`


proc paceSet(): Pace = STATE.pace.get(PACE_FASTEST)
  ## le prenu poi le papri cu simsa ke'a lo ka sutra
  ##   .i va'o lo nu no da pu cuxna kei le papri cu simsa le prenu poi traji lo ka sutra


proc said(message: Message): cstring = cstring(MESSAGES[message][STATE.language])
  ## le selci'a be pa se cusku ta'i le bangu poi se cuxna



#[ ni'o ni'o ni'o lo temci ]#

proc clockedShown() =
  ## pixra le pagbu po'u `speed`
  ##   .i le cartu poi kalri cu stali lo ka kalri
  if not TALLY.isMeasuring: return
  template own: untyped = STATE.clocked
    ## sinxa le se merli ki'u lo nu `let` cu fukpi le se merli
  let
    host = byId("times")
    was_open = not host.querySelector("details[open]").isNull
    all = own.timed.sortedByIt(it.place)  # lo valsi cu ka'e fanmo ta'i lo fatne porsi
  host.innerHTML = cstring(
    if own.is_asked or own.is_reading: toHtmlNote(Message.Timing, STATE.language)
    else: toHtmlSpeed(own.run, all, own.ms_whole, own.pace, STATE.language) &
      toHtmlStep(TALLY.instrument.ms_step, STATE.language))
  let table = host.querySelector("details")
  if was_open and not table.isNull: table.attribute("open", "")


proc clockedDue() =
  ## pixra le pagbu po'u `speed` ca le bavla'i nu jarco poi no valsi cu denpa ca ke'a
  ##   .i se ki'u bo le nu pixra le pagbu cu nenri no temci
  if STATE.clocked.is_due: return
  STATE.clocked.is_due = true
  onFrame(proc() =
    STATE.clocked.is_due = false
    if STATE.clocked.arrivals.len == 0: clockedShown())


proc framed() =
  ## cfari pa cnino `frame` pe `tallier` gi'e fanmo le purci
  ##   .i pa `frame` cu cfari ca lo nu pa valsi cu mulno gi'e fanmo ca lo nu le bavla'i cu mulno
  ##   .i se ki'u bo pa `frame` cu vasru no nu pixra lo purci valsi
  TALLY.frame
  STATE.clocked.ms_frame = clock()


proc timedAnew(run: Run, is_asked = false) =
  ## vimcu ro temci gi'e cfari pa cnino nu merli
  TALLY.stop
  TALLY.start(is_counting = false)
  STATE.clocked = Clocked(run: run, pace: paceSet(), is_asked: is_asked)
  if run == Run.Words: framed()
  clockedShown()


proc forgot() =
  ## vimcu ro temci
  ##   .i no da fasnu ca ro nu ciska poi bavla'i ki'u lo nu no temci cu zasti
  if STATE.clocked == Clocked(): return
  STATE.clocked = Clocked()
  clockedShown()


proc opened() =
  ## `tallier` cu cfari le temci be ro valsi poi `tallier` ka'e ralte ke'a
  ##   .i pa valsi poi `tallier` na ka'e ralte ke'a cu cfari ca lo nu pa pu valsi cu fanmo
  ##   .i ku'i `ms_from` cu ralte le tcika be lo nu le valsi cu bilga lo ka klama
  for k in 0 ..< min(STATE.clocked.arrivals.len, ACTS_AT_ONCE):
    template arrival: untyped = STATE.clocked.arrivals[k]
    if arrival.opening.isNone:
      arrival.opening = some(TALLY.begin(Stage.Word, arrival.ms_from))


proc arrived(name: string, place: int, due: float) =
  ## pa valsi cu klama
  ##   .i `due` cu tcika lo nu le valsi cu bilga lo ka klama
  if not TALLY.isMeasuring: return
  STATE.clocked.arrivals.add Arrival(name: name, place: place, ms_from: due, is_timed: true)
  opened()


proc hidden() =
  ## co'u ka'e viska le papri
  ##   .i le temci be ro valsi poi denpa na se jarco ki'u lo nu le samtci cu jarco no pixra ca la'e
  ##       di'u
  ##   .i le nu benji cu cfari za'u re'u ca lo nu le papri cu se viska to `streamed` toi
  STATE.due = none(float)
  for k in 0 ..< STATE.clocked.arrivals.len: STATE.clocked.arrivals[k].is_timed = false


proc located() =
  ## punji le stuzi be le romoi valsi noi klama
  if STATE.clocked.arrivals.len == 0: return
  let id = STATE.order[^1]
  STATE.clocked.arrivals[^1].id = some(id)
  STATE.clocked.arrivals[^1].finish = paragraph(id).text.len


proc isDrawn(arrival: Arrival): bool =
  ## xu le tricu be pa valsi ca se pixra
  if arrival.id.isNone: return false
  let id = arrival.id.get
  paragraph(id).is_read or STATE.held.id == id and STATE.held.text.len >= arrival.finish


proc drawnWords() =
  ## fanmo le temci be ro valsi poi le tricu be ke'a ca se pixra
  ##   .i le temci be lo nu pixra lo purci valsi cu cmima le nu denpa
  ##   .i se ki'u bo le vi temci na cmima le nu pixra le vi valsi
  template all: untyped = STATE.clocked.arrivals
  if not all.anyIt(it.isDrawn): return
  let ms_frame = STATE.clocked.ms_frame
  framed()
  let ms_drawn = TALLY.reading(Unit.Frame).get.rows[Stage.Drawing].whole[Measure.Time].get(0)
  var k = 0
  while k < min(all.len, ACTS_AT_ONCE):
    if not all[k].isDrawn:
      inc k
      continue
    TALLY.finish(all[k].opening.get)
    let
      taken = TALLY.reading(Unit.Act).get
      ms = taken.whole[Measure.Time].get(0)
      ms_drawing =
        if all[k].ms_from <= ms_frame: ms_drawn
        else: taken.rows[Stage.Drawing].whole[Measure.Time].get(0)
    if all[k].is_timed:
      STATE.clocked.timed.add Timed(name: all[k].name, place: all[k].place, words: 1,
          ms_reading: ms - ms_drawing, ms_drawing: ms_drawing)
    all.delete(k)
    opened()
  clockedDue()


proc readStatements(id: int) =
  ## jmina le temci be ro jufra pe pa ju'agri poi pu se tcidu
  ##   .i le porsi be lo nu tcidu cu du le porsi be le selci'a to `nextUnread` toi
  if STATE.clocked.is_reading and paragraph(id).is_read:
    STATE.clocked.timed.add paragraph(id).parts.toTimed(
      paragraph(id).text, STATE.clocked.spent, STATE.clocked.timed.len)
  STATE.clocked.spent.setLen(0)


proc begunText() =
  ## le genturfa'i cu rapli tcidu ro ju'agri
  ##   .i ro pixra poi zasti cu stali
  for id in STATE.order:
    paragraph(id).is_again = paragraph(id).is_read or paragraph(id).is_again
    paragraph(id).is_read = false
  STATE.held.id = -1
  STATE.clocked.is_asked = false
  STATE.clocked.is_reading = true
  STATE.clocked.opening = TALLY.begin(Stage.Text)


proc finishedText() =
  ## le mulno selci'a pu se tcidu
  if not STATE.clocked.is_reading: return
  TALLY.finish(STATE.clocked.opening)
  STATE.clocked.ms_whole = TALLY.reading(Unit.Act).get.whole[Measure.Time].get(0)
  STATE.clocked.is_reading = false
  clockedShown()



#[ ni'o ni'o ni'o lo nu pixra ]#

proc measured() =
  ## merli ro cmene be lo linji ta'i le bangu poi se cuxna
  ##   .i se ki'u bo no nu pixra cu merli ri
  ##   .i le remei poi lidne le pixra cu ponse le re lertai be le tricu
  ##   .i se ki'u bo le ni le mupli cu ganra cu cenba ca lo nu pa lertai cu klama
  let
    probe = byId("probe-letters")
    first = NAMES_CATEGORY[Category.low][STATE.language].escaped
  var names = ""
  for category in Category:
    names.add "<text>" & NAMES_CATEGORY[category][STATE.language].escaped & "</text>"
  probe.innerHTML = cstring("<span>" & first & "</span><b>" & first &
      "</b><svg class=\"bars\">" & names & "</svg>")
  let texts = probe.queryAll("text")
  for category in Category: WIDTHS_LABEL[category] = texts[category.ord].width
  STATE.width_letters = probe.width


proc readColumns(columns: var seq[Column], host: JsObject): float =
  ## tcidu le stuzi be ro valsi pe pa jufra gi'e dunda le ni le jufra cu sraji
  ##   .i ro linji cu cnita le cmene be le selma'o
  ##   .i lo nu pa fancu cu dunda pa liste cu fukpi ro stuzi ne'i `JavaScript`
  columns.setLen(0)
  let origin = host.rect
  for gloss in host.queryAll(".gl"):
    let at = gloss.rect
    columns.add ((at.left - origin.left).to(float), (at.right - origin.left).to(float),
        (at.bottom - origin.top).to(float))
  origin.height.to(float)


proc raised(host: JsObject, heights: openArray[int]): bool =
  ## punji le ni ro linji pe pa jufra cu sraji
  ##   .i jetnu va'o lo nu pa valsi cu muvdu
  for row in 1 ..< heights.len:
    let
      name = cstring("--h" & $row)
      height = cstring($heights[row] & "px")
      before = host.style.getPropertyValue(name).to(cstring)
    if before == height: continue
    host.styled(name, height)

    # pu lo nu punji pa klani kei pa valsi cu pilno le zmiku klani to `toPadding` toi
    if before != "" or heights[row] != row * HEIGHT_BARE: result = true
  var row = max(heights.len, 1)  # le pu pixra cu ka'e vasru lo za'u linji
  while host.style.getPropertyValue(cstring("--h" & $row)).to(cstring) != "":
    host.style.removeProperty(cstring("--h" & $row))
    inc row


proc barred(shown: openArray[(int, int)]) =
  ## pixra ro linji .e ro cmene be ri pe ro jufra pe `shown`
  ##   .i le papri cu tcidu ro stuzi pu lo nu ciska pa da
  ##   .i ki'u bo pa nu tcidu ba pa nu ciska cu rinka lo nu le samtci cu punji ro dacti za'u re'u
  ##   .i pa jufra poi le ni ro linji be ke'a cu sraji cu cenba cu se tcidu re roi
  ##   .i ki'u bo la'e di'u cu muvdu ro valsi poi cnita le pamoi linji be le selci'a
  if STATE.form != Form.Bars: return
  var
    columns = newSeq[seq[Column]](shown.len)
    heights = newSeq[float](shown.len)  # le ni ro jufra cu sraji
    labels = newSeq[seq[int]](shown.len)
    moved: seq[int]
  template host(n: int): untyped = paragraph(shown[n][0]).hosts[shown[n][1]]
    ## sinxa le dacti be pa jufra
  template part(n: int): untyped = paragraph(shown[n][0]).parts[shown[n][1]]
    ## sinxa pa jufra
  for n in 0 ..< shown.len: heights[n] = columns[n].readColumns(n.host)
  for n in 0 ..< shown.len:
    labels[n] = n.part.labels(columns[n], WIDTHS_LABEL)
    if n.host.raised(n.part.heights(labels[n])): moved.add n
  for n in moved: heights[n] = columns[n].readColumns(n.host)
  for n in 0 ..< shown.len:
    if columns[n].len == 0: continue
    n.host.layer.innerHTML = cstring(
      n.part.toHtmlLayer(columns[n], labels[n], WIDTHS_LABEL, STATE.language))
    n.host.styled("contain-intrinsic-height", cstring($heights[n] & "px"))  # `@media print`


proc isEndShown(): bool =
  ## xu le fanmo be le tricu cu se viska
  byId("tree").rect.bottom.to(float) <= WINDOW.innerHeight.to(float) + SLACK_FOLLOWED


proc isHidden(id, k: int): bool =
  ## xu pa jufra cu vasru no valsi gi'e se ki'u bo na se pixra mu'u lo jufra poi se vimcu zo su
  ##   .i ku'i `NIF` cu vasru ri
  ##   .i `drawn` .e `plain` cu pilno le vi fancu
  ##   .i ki'u bo `OBSERVER` cu rapkra le re fancu va'o lo nu le re fancu cu frica
  paragraph(id).parts[k].words.len == 0 and STATE.form != Form.Nif


proc drawn(id, k: int) =
  ## pixra le jufra poi se namcu `k` ne'i le ju'agri poi se namcu `id`
  ##   .i ba bo `barred` cu pixra ro linji
  template own: untyped = paragraph(id)
    ## sinxa le ju'agri ki'u lo nu `let` cu fukpi ri
  template part: untyped = own.parts[k]
    ## sinxa le jufra
  let host = own.hosts[k]
  host.toggled("plain", false)
  host.toggled("part", true)
  host.toggled("open", part.faults.anyIt(it.level == GroupNotice.Incomplete))
  host.hidden = isHidden(id, k)
  own.is_drawn[k] = true
  if STATE.form == Form.Bars:
    var line = part.toLineDrawn(own.shown, own.bounds[k], STATE.language)
    let
      splice = own.lines[k].splice(line)
      is_faulty = line.faults != own.lines[k].faults
    own.lines[k] = LineDrawn()
    own.lines[k].take(line)
    if splice.isSome:
      let words = splice.get.words
      if words.len > 0 or splice.get.count > 0:
        host.firstElementChild.spliced(splice.get.at, splice.get.count,
            cstring(part.toHtmlWords(own.shown, own.bounds[k], words)))
      if is_faulty:
        host.layer.followed(cstring(own.lines[k].faults))
      return
  host.removeAttribute("style")
  let faults = part.toHtmlFaults(STATE.language)
  case STATE.form
  of Form.Bars:
    host.innerHTML = cstring("<div class=\"line\">" & part.toHtmlLine(own.shown, own.bounds[k]) &
        "</div><svg class=\"bars\" lang=\"" & $STATE.language &
        "\" aria-hidden=\"true\"></svg>" & faults)
  of Form.Boxes:
    host.innerHTML = cstring("<div class=\"boxes\"><div class=\"r\">" &
        part.toHtmlBoxes(STATE.language) & "</div></div>" & faults)
  of Form.Nif:
    # ro ju'agri cu sepli selci'a be fi `NIF`
    #   .i se ki'u bo ro ri cu cfari lo minde
    let header = if k == 0: "<span class=\"raw\">" & HEADER.escaped & "</span>" else: ""
    host.innerHTML = cstring("<pre class=\"nif\" translate=\"no\">" & header &
        part.nif.escaped & "</pre>" & faults)


proc plain(id, k: int, height: float) =
  ## vimcu le pixra be pa jufra gi'e ralte le selci'a .e le ni ri sraji noi du `height`
  let host = paragraph(id).hosts[k]
  paragraph(id).is_drawn[k] = false
  paragraph(id).lines[k] = LineDrawn()
  host.className = cstring("part plain")
  host.hidden = isHidden(id, k)
  host.textContent = cstring(paragraph(id).shown[paragraph(id).bounds[k]].strip)
  if height > 0: host.styled("min-height", cstring($height & "px"))


proc counted() =
  ## cusku le te kancu be lo valsi .e lo jufra .e lo srera vu'o poi pu se tcidu
  ##   .i ca lo nu tcidu cusku lo ni le selci'a pu se tcidu
  var words, parts, count, done, whole = 0
  for id in STATE.order:
    whole += paragraph(id).text.len
    if paragraph(id).is_read: done += paragraph(id).text.len
    elif STATE.held.id == id: done += min(STATE.held.text.len, paragraph(id).text.len - 1)
    for k in 0 ..< paragraph(id).hosts.len:
      if paragraph(id).parts[k].words.len > 0: inc parts
    words += paragraph(id).count_words
    count += paragraph(id).count_errors
  let
    is_whole = done == whole
    button = byId("errors")
  byId("status").textContent =
    if whole == 0: cstring("")
    elif is_whole: cstring(STATE.language.counted(words, parts))
    else: cstring(STATE.language.reading(100 * done div whole))
  byId("tree").attributeIs("aria-busy", not is_whole)
  button.hidden = count == 0
  button.textContent = cstring(STATE.language.errors(count))


proc hung(id: int, origins: openArray[int], count: int): seq[int] =
  ## punji le dacti be ro jufra pe pa ju'agri le papri gi'e dunda le stuna'u be ro cnino dacti
  ##   .i pa jufra poi stali cu ralte le dacti be vo'a
  ##   .i pa cnino jufra cu lebna le dacti be pa jufra poi na zasti
  ##   .i se ki'u bo ri se pixra va'o lo nu le purci cu se pixra
  ##   .i le selci'a poi na pu se tcidu cu lidne no lo pamoi be `count` jufra
  template own: untyped = paragraph(id)
    ## sinxa le ju'agri ki'u lo nu `let` cu fukpi ri
  var
    is_kept = newSeq[bool](own.hosts.len)
    hosts = newSeq[JsObject](origins.len)
    is_drawn = newSeq[bool](origins.len)
    lines = newSeq[LineDrawn](origins.len)
    free = 0  # le pu stuna'u be le bavla'i dacti poi no jufra cu ralte ke'a
  for origin in origins:
    if origin >= 0: is_kept[origin] = true
  template skip() =
    ## muvdu `free` le bavla'i dacti poi no jufra cu ralte ke'a
    while free < is_kept.len and is_kept[free]: inc free
  for k in 0 ..< origins.len:
    skip()
    let origin = if origins[k] >= 0: origins[k] else: free
    if origin >= own.hosts.len: continue
    (hosts[k], is_drawn[k]) = (own.hosts[origin], own.is_drawn[origin])
    lines[k].take(own.lines[origin])
    is_kept[origin] = true
  for k in 0 ..< own.hosts.len:
    if is_kept[k]: continue
    OBSERVER.unobserve(own.hosts[k])
    own.hosts[k].detached

  # ro dacti cu zvati le papri ta'i le porsi be lo jufra
  var next = jsNull
  for k in countdown(hosts.len, 0):
    if k == count:
      if not own.rest.isBefore(next): discard own.host.insertBefore(own.rest, next)
      next = own.rest
    if k == 0: break
    if hosts[k-1].isNil:
      hosts[k-1] = created("div")
      hosts[k-1].paragraph = id
      discard own.host.insertBefore(hosts[k-1], next)
      result.add k - 1
    hosts[k-1].place = k - 1
    next = hosts[k-1]
  (own.hosts, own.is_drawn) = (hosts, is_drawn)
  own.lines = @[]
  swap(own.lines, lines)  # `swap` cu fukpi le pamoi po'o ne'i `JavaScript`


proc arranged(id: int, is_whole: bool) =
  ## pixra le se tcidu be pa ju'agri
  ##   .i va'o lo nu `is_whole` na jetnu kei ro stodi jufra cu se pixra
  ##   .i ca la'e di'u ro pu jufra poi se lidne le se tcidu gi'e na se galfi cu stali
  ##   .i le selci'a poi na pu se tcidu cu zvati le jbini be le re girzu
  ##   .i se ki'u bo pa ju'agri poi zenba ca lo nu se tcidu cu se pixra ji'a
  ##   .i ro jufra poi na cenba cu ralte le dacti be vo'a
  ##   .i la'e di'u jetnu ji'a va'o lo nu le jufra cu muvdu to `#1917` toi
  ##   .i pa cnino jufra cu se pixra ca le nu jarco va'o lo nu le pu jufra bu'u le mintu stuzi cu se
  ##       pixra
  ##   .i se ki'u bo no pixra cu canci ca lo nu benji
  template own: untyped = paragraph(id)
    ## sinxa le ju'agri ki'u lo nu `let` cu fukpi ri
  let
    ahead = STATE.held.ahead
    start = if ahead > 0: STATE.held.ends[ahead-1] else: HEADER.len
    lines = (STATE.held.nif.cutFrom(start) & STATE.held.tail).linesNif.mapIt($it)
    count_read = ahead + lines.len  # lo ni lo jufra pu se tcidu
    count = if is_whole: count_read else: STATE.held.ends.len  # lo ni lo stodi cu se tcidu
    text = if is_whole: STATE.held.text else: own.text
    shift = text.len - own.shown.len
    behind =
      if is_whole: 0
      else: own.parts.countBehind(own.bounds, own.shown, text, STATE.held.text.len)
    count_before = own.parts.len
    renewal = own.parts.renew(STATE.words_read, ahead, lines, behind, shift)
    is_followed = STATE.is_streaming and isEndShown()
  STATE.held.ahead = STATE.held.ends.len
  var
    bounds = own.parts.bounds(text)
    origins = renewal.origins(count_before, own.parts.len)
  if count < count_read:  # ro jufra poi na stodi cu na se pixra
    own.parts.delete(count ..< count_read)
    bounds.delete(count ..< count_read)
    origins.delete(count ..< count_read)

  # pa jufra poi stali cu se pixra za'u re'u va'o po'o lo nu le pixra cu na mapti
  var stale: seq[int]
  (own.count_words, own.count_errors) = (0, 0)
  for k in 0 ..< own.parts.len:
    own.count_words += own.parts[k].words.len
    own.count_errors += own.parts[k].faults.countIt(it.level == GroupNotice.Manual)
    # `NIF` na vasru lo brale'u .e lo sinxa
    let
      is_same = origins[k] >= 0 and k notin renewal.judged and
        own.shown[own.bounds[origins[k]]] == text[bounds[k]]
      # le tarmi po'u `NIF` cu jarco ro stuzi .e le minde
      is_moved = origins[k] >= 0 and STATE.form == Form.Nif and
        (shift != 0 and k >= renewal.stay or (k == 0) != (origins[k] == 0))
    if not is_same or is_moved: stale.add k
  let
    finish = if count > 0: bounds[count-1].b + 1 else: 0  # le stuzi poi se lidne ro stodi jufra
    ending = if count < bounds.len: bounds[count].a else: text.len
    rest =
      if not is_whole: text[finish ..< ending].strip
      elif own.text.startsWith(text): own.text[text.len .. ^1].strip
      else: ""
    fresh = hung(id, origins, count)
  (own.bounds, own.shown) = (bounds, text)
  own.count_rest = rest.len
  own.is_read = is_whole and text == own.text
  own.is_again = false
  own.rest.hidden = rest.len == 0
  own.rest.textContent = cstring(rest)

  var drawn_now: seq[(int, int)]
  for k in stale:
    if own.is_drawn[k] or own.is_near and drawn_now.len < PARTS_AT_ONCE:
      drawn(id, k)
      drawn_now.add (id, k)
    else: plain(id, k, 0)
  for k in fresh: OBSERVER.observe(own.hosts[k])
  barred(drawn_now)
  if is_followed: byId("tree").scrollToEnd()


proc shown(id: int, is_whole: bool) =
  ## pixra le se tcidu be pa ju'agri gi'e merli le temci be le nu pixra
  TALLY.stage(Stage.Drawing): arranged(id, is_whole)
  if is_whole: drawnWords()


proc seen(entries: seq[JsObject]) =
  ## pixra ro jufra poi co'a jibni le se viska gi'e vimcu le pixra be ro jufra poi co'a darno
  ##   .i le samtci cu dunda le stuzi be ro dacti
  ##   .i se ki'u bo le papri cu merli no da
  var fresh: seq[(int, int)]
  for entry in entries:
    let
      host = entry.target
      is_near = entry.isIntersecting.to(bool)
      id = host.paragraph.to(int)
    if not paragraph(id).is_live: continue
    if host.place.isUndefined:
      paragraph(id).is_near = is_near
      continue
    let k = host.place.to(int)
    if k >= paragraph(id).hosts.len or paragraph(id).is_drawn[k] == is_near: continue
    if is_near:
      drawn(id, k)
      fresh.add (id, k)
    else: plain(id, k, entry.boundingClientRect.height.to(float))

  # pa nu dunda cu ka'e vasru so'o tcini be pa jufra
  #   .i le romoi po'o cu ca jetnu
  #   .i ki'u bo pa jufra poi le pixra be ke'a ba'o se vimcu cu ponse no stuzi be lo cmene
  fresh.keepItIf(paragraph(it[0]).is_drawn[it[1]])
  barred(fresh)


proc allDrawn(): seq[(int, int)] =
  ## ro jufra poi se pixra ca
  for id in STATE.order:
    for k in 0 ..< paragraph(id).hosts.len:
      if paragraph(id).is_drawn[k]: result.add (id, k)


proc fitted() =
  ## pixra ro linji pe ro jufra ta'i le ca ni le tricu cu ganra
  ##   .i `--width-tree` cu ralte le ni le tricu cu ganra tezu'e lo nu prina
  ##   .i ki'u bo pa pelji cu ganra lo drata klani
  ##   .i se ki'u bo da'i pa linji be le selci'a cu porpi pa drata stuzi
  let tree = byId("tree")
  STATE.width_tree = tree.width
  tree.styled("--width-tree", cstring($STATE.width_tree & "px"))
  barred(allDrawn())


proc resized() =
  ## pixra ro linji za'u re'u va'o lo nu le tricu .a lo lerfu cu cenba le ni vo'a ganra
  ##   .i mupli fa lo nu le canko cu cenba .e lo nu pa lertai cu klama .e lo nu le prenu cu cpedu
  ##       lo kunti poi jbini re lerfu
  let is_new = byId("probe-letters").width != STATE.width_letters
  if is_new: measured()
  if is_new or byId("tree").width != STATE.width_tree: fitted()


proc redrawn() =
  ## pixra ro jufra poi ca se pixra ku'o ta'i le cnino tarmi .a le cnino bangu
  ##   .i le ni ro drata jufra cu sraji cu cenba
  ##   .i se ki'u bo le papri cu vimcu ri
  TALLY.stage(Stage.Drawing):
    let shown = allDrawn()
    for id in STATE.order:
      for host in paragraph(id).hosts: host.removeAttribute("style")
    for (id, k) in shown:
      paragraph(id).lines[k] = LineDrawn()  # ro pagbu be le pixra cu cenba
      drawn(id, k)
    barred(shown)



#[ ni'o ni'o ni'o lo nu tcidu ]#

proc nextUnread(): int =
  ## le namcu be le ju'agri poi se tcidu ca le bavla'i
  ##   .i li -1 va'o lo nu ro ju'agri pu se tcidu
  ##   .i ca lo nu merli pa selci'a kei le porsi be le selci'a po'o cu jdice
  ##   .i ki'u bo pa ju'agri poi co'a jibni le se viska cu da'i cfipu le porsi be lo mokca
  let is_timed = STATE.clocked.is_reading
  result = STATE.id_edited
  if not is_timed and result >= 0 and paragraph(result).is_live and
      not paragraph(result).is_read:
    return
  result = -1
  for id in STATE.order:
    if paragraph(id).is_read: continue
    if is_timed or paragraph(id).is_near: return id
    if result < 0: result = id


func pieceFrom(text: string, at: int): string =
  ## le bavla'i spisa be le selci'a
  ##   .i ri fanmo bu'u pa kunti
  ##   .i se ki'u bo no valsi cu se fendi
  if text.len - at <= BYTES_PIECE: return text[at ..< text.len]
  var close = at + BYTES_PIECE
  while close < text.len and text[close] notin Whitespace: inc close
  text[at ..< close]


proc applied(change: JsObject) =
  ## galfi le `NIF` poi le papri cu ralte ke'a ja'i pa cenba
  let (at, text) = (change.at.to(int), change.text.to(cstring))
  STATE.held.nif = STATE.held.nif.cut(at) & text
  STATE.held.tail = change.tail.to(cstring)
  if STATE.clocked.is_reading:
    let times = change.times.to(seq[float])  # le stuzi ce'o le temci be ro pagbu
    for k in countup(0, times.high, 2):
      STATE.clocked.spent.add Spent(start: int(times[k]), ms: times[k+1])
  STATE.held.ahead = min(STATE.held.ahead, STATE.held.ends.settle(at, text.linesNif))


proc ended(is_nested = false) {.async.} =
  ## le genturfa'i cu tcidu le fanmo be le ju'agri poi ri ralte ke'a
  ##   .i va'o lo nu le selci'a cu cenba ca lo nu tcidu kei le papri na pixra le se tcidu
  ##   .i ku'i va'o lo nu `is_nested` jetnu kei .e lo nu le cenba cu cmalu kei le papri cu pixra ri
  ##   .i ki'u bo da'i pa prenu poi sutra ciska cu fanta ro nu pixra
  let id = STATE.held.id
  applied(await STATE.reader.finishLive)
  STATE.held.is_ended = true
  template text: untyped = paragraph(id).text
    ## le ca selci'a be le ju'agri
  let is_near = is_nested and STATE.held.text.isEditedBy(text, BYTES_PIECE)
  if paragraph(id).is_live and (is_near or text.startsWith(STATE.held.text)):
    shown(id, is_whole = true)


proc readOne(id: int) {.async.} =
  ## le genturfa'i cu tcidu pa ju'agri
  ##   .i ri sisti va'o lo nu pa drata ju'agri cu lidne kei .a lo nu le selci'a cu cenba
  ##   .i ku'i pa selci'a poi zenba bu'u le fanmo po'o cu na sisti le nu pixra
  ##   .i se ki'u bo le tricu cu cnino ca lo nu le prenu cu sutra ciska
  ##
  ## ni'o va'o lo nu pa cmalu cenba cu galfi le pu pixra kei le papri cu pixra pa pagbu be le se
  ##     tcidu pa roi po'o
  ##   .i la'e di'u cu fasnu ca lo nu le cenba .e pa bavla'i spisa ba'o se tcidu
  ##   .i ki'u bo ro jufra poi se lidne ri cu mintu le pu jufra
  ##   .i pa nu pixra ro spisa be pa clani ju'agri cu nitcu so'i temci
  ##
  ## ni'o va'o lo nu le cenba cu nenri pa clani jufra mu'u pa nu sitna kei le pu pixra cu stali
  ##   .i ki'u bo ro jufra poi nenri pa nu sitna poi na pu se fanmo cu da'i se pixra ta'i lo nu
  ##       sepli gi'e ba bo se basti pa jufra to `#859` toi
  ##   .i ca la'e di'u pa cnino lerfu na sisti le nu tcidu
  ##   .i ba bo ri basti pa pagbu be le se tcidu
  ##   .i se ki'u bo no nu sutra ciska cu rinka lo nu le pixra na cenba
  ##
  ## ni'o ca lo nu benji kei le genturfa'i cu na tcidu le fanmo be le selci'a
  ##   .i se ki'u bo ro valsi cu nitcu lo temci poi na ckini le ni le ju'agri cu clani
  ##   .i ki'u bo lo nu tcidu le fanmo cu rapkra pa nu sitna poi na pu se fanmo
  ##   .i va'o lo nu pa drata ju'agri cu se tcidu .a lo nu le nu benji cu sisti kei le fanmo cu se
  ##       tcidu
  STATE.reader.timeLive(STATE.clocked.is_reading)
  let id_held = STATE.held.id
  if id_held >= 0 and id_held != id and not STATE.held.is_ended and paragraph(id_held).is_read:
    await ended()
  template own: untyped = paragraph(id)
    ## sinxa le ju'agri ki'u lo nu `let` cu fukpi ri
  let
    text = own.text
    ahead = if STATE.held.id == id: shared(STATE.held.text, text) else: 0
    behind = if STATE.held.id == id: sharedEnd(STATE.held.text, text, ahead) else: 0
    is_growing = STATE.is_streaming and id == STATE.order[^1] and text[^1] in Whitespace
    is_edited = own.count_rest <= BYTES_PIECE and own.shown.isEditedBy(text, BYTES_PIECE)
    is_nested = is_edited and own.bounds.isEditedIn(own.shown, text, BYTES_PIECE)
    finish = text.len - sharedEnd(own.shown, text, shared(own.shown, text))  # le fanmo be le cenba
  if STATE.held.id == id and STATE.held.is_ended and text.len - ahead - behind <= BYTES_PIECE:
    # pa cmalu cenba cu na rinka lo nu tcidu ro selci'a poi se lidne ri
    let change = await STATE.reader.replaceLive(ahead, STATE.held.text.len - behind,
        cstring(text[ahead ..< text.len - behind]))
    applied(change)
    STATE.held.text = text[0 ..< change.finish.to(int)]
    STATE.held.is_ended = STATE.held.text.len == text.len
    if STATE.held.is_ended:
      if paragraph(id).is_live: shown(id, is_whole = true)
      return
  elif STATE.held.id != id or STATE.held.is_ended or ahead < STATE.held.text.len:
    applied(await STATE.reader.rewindLive(ahead))
    STATE.held.id = id
    STATE.held.text = text[0 ..< ahead]
    STATE.held.is_ended = false
  var
    count_pieces = 0
    is_shown = false  # pa pagbu be le se tcidu pu se pixra
  while STATE.held.text.len < text.len:
    # pa nu cenba pa nenri jufra cu se pixra ba lo nu ro le selci'a cu se tcidu
    let piece =
      if is_nested: text[STATE.held.text.len .. ^1]
      else: text.pieceFrom(STATE.held.text.len)
    applied(await STATE.reader.pushLive(cstring(piece)))
    STATE.held.text.add piece
    inc count_pieces
    let is_followed = is_nested and text.isEditedBy(own.text, BYTES_PIECE)
    if nextUnread() != id or not (is_followed or own.text.startsWith(STATE.held.text)): return
    let count_left = text.len - STATE.held.text.len
    if count_left == 0 or own.is_again: continue
    let is_due =
      if is_edited:
        not (is_nested or is_shown) and STATE.held.text.len >= finish + BYTES_PIECE and
          count_left > PIECES_WHOLE * BYTES_PIECE
      else: count_pieces > PIECES_WHOLE
    if is_due:
      shown(id, is_whole = false)
      is_shown = true
    if count_pieces > PIECES_WHOLE: counted()
  if is_growing: shown(id, is_whole = true)
  else: await ended(is_nested)


proc readAll() {.async.} =
  ## le genturfa'i cu tcidu ro ju'agri poi na pu se tcidu
  if STATE.is_reading: return
  STATE.is_reading = true
  while true:
    if STATE.clocked.is_asked:
      begunText()
      counted()
    let id = nextUnread()
    if id < 0: break
    await readOne(id)
    readStatements(id)
    counted()
  STATE.is_reading = false
  finishedText()
  counted()


proc addParagraph(text: string): int =
  ## zbasu pa cnino ju'agri .e le dacti be ri gi'e dunda le namcu be ri
  ##   .i le papri cu jarco le selci'a pu lo nu ri se tcidu
  result = STATE.paragraphs.len
  let
    host = created("section")
    raw = created("p")
  host.className = cstring("para")
  host.paragraph = result
  raw.className = cstring("raw")
  raw.textContent = cstring(text)
  discard host.appendChild(raw)
  STATE.paragraphs.add Paragraph(text: text, is_live: true, host: host, rest: raw)


proc dropParagraph(id: int) =
  ## vimcu pa ju'agri .e le dacti be ri
  for part in paragraph(id).hosts: OBSERVER.unobserve(part)
  OBSERVER.unobserve(paragraph(id).host)
  paragraph(id).host.detached
  STATE.paragraphs[id] = Paragraph()


proc emptied() =
  ## cusku lo du'u no selci'a cu zvati
  let empty = created("p")
  empty.className = cstring("empty")
  empty.attribute("lang", cstring($STATE.language))
  empty.textContent = said(Message.Empty)
  byId("tree").textContent = ""
  discard byId("tree").appendChild(empty)


proc typed(text: string, is_timed = false) =
  ## le papri cu tcidu pa cnino selci'a
  ##   .i ro ju'agri poi na cenba cu ralte le tricu be vo'a
  ##   .i pa ju'agri poi se galfi cu jarco le pu tricu ca le nu tcidu to `isEdited` toi
  ##
  ## ni'o va'o lo nu `is_timed` cu jetnu kei le papri cu merli pa mulno cnino selci'a po'o
  ##   .i ki'u bo pa se galfi cu se tcidu fi le stuzi be le nu galfi
  ##   .i se ki'u bo le temci be le se galfi cu sinxa no pagbu be le selci'a
  ##   .i pa selci'a cu cnino va'o lo nu no ju'agri be ri cu stali
  ##   .i ku'i lo nu fendi pa ju'agri .a lo nu jorne re ju'agri cu galfi po'o
  let
    after = text.paragraphs.mapIt(text[it])
    (ahead, behind) = kept(STATE.order.mapIt(paragraph(it).text), after)
    before = STATE.order
    host = byId("tree")
    count_old = before.len - ahead - behind
    count_new = after.len - ahead - behind
  if before.len == 0: host.textContent = ""
  if is_timed and TALLY.isMeasuring and count_old + count_new > 0:
    if ahead + behind > 0 or after.len == 0 or
        (min(before.len, after.len) == 1 and isEdited(paragraph(before[0]).text, after[0])):
      forgot()
    else: timedAnew(Run.Statements, is_asked = true)

  # ro ju'agri poi se galfi cu ralte le dacti be vo'a
  #   .i ro cnino cu ponse pa cnino dacti
  var middle: seq[int]
  for k in 0 ..< count_new:
    template fresh: untyped = after[ahead + k]
    if k < count_old and isEdited(paragraph(before[ahead + k]).text, fresh):
      middle.add before[ahead + k]
      paragraph(middle[^1]).text = fresh
      paragraph(middle[^1]).is_read = false
      paragraph(middle[^1]).is_again = false
    else:
      if k < count_old: dropParagraph(before[ahead + k])
      middle.add addParagraph(fresh)
  for k in count_new ..< count_old: dropParagraph(before[ahead + k])
  STATE.order = before[0 ..< ahead] & middle & before[before.len - behind ..< before.len]
  var next = if behind > 0: paragraph(before[before.len - behind]).host else: jsNull
  for n in countdown(middle.high, 0):
    let own = paragraph(middle[n]).host
    if own.parentElement.isNull:
      discard host.insertBefore(own, next)
      OBSERVER.observe(own)
    next = own
  if middle.len > 0: STATE.id_edited = middle[0]
  if ahead + behind == 0: STATE.at_error = 0  # pa cnino selci'a
  if STATE.order.len == 0: emptied()
  counted()
  discard readAll()



#[ ni'o ni'o ni'o lo nu benji ]#

proc halted() =
  ## sisti lo nu benji
  inc STATE.count_streams
  STATE.is_streaming = false
  byId("source").readOnly = false
  byId("stream").textContent = said(Message.Stream)


proc stopped() =
  ## sisti lo nu benji gi'e xruti le mulno selci'a le stuzi be lo nu ciska
  ##   .i le selci'a cu se ponse le prenu
  ##   .i se ki'u bo ri no roi se canci
  ##   .i le genturfa'i cu tcidu le fanmo be le ju'agri poi ri ralte ke'a
  halted()
  byId("source").value = STATE.text_streamed
  typed($STATE.text_streamed)
  let id = STATE.held.id
  if id < 0 or STATE.held.is_ended or not paragraph(id).is_live: return
  paragraph(id).is_read = false
  counted()
  discard readAll()


func startsWord(text: string): seq[int] =
  ## le stuzi poi se lidne pa valsi .e pa kunti
  ##   .i le genturfa'i cu denpa pa kunti pu lo nu pa valsi cu mulno
  for at in 1 .. text.len:
    if text[at-1] notin Whitespace and (at == text.len or text[at] in Whitespace):
      result.add min(at + 1, text.len)


proc streamed() {.async.} =
  ## punji pa valsi le selci'a ca ro nu denpa
  ##   .i lo nu cuxna pa ni sutra cu galfi ro nu denpa poi bavla'i
  ##   .i le papri cu muvdu lo nu le romoi jufra cu se viska va'o lo nu ri pu se viska to `shown`
  ##       toi
  ##
  ## ni'o ro valsi cu ponse pa tcika poi na ckini lo nu gunka
  ##   .i ki'u bo pa prenu cu tavla ji'a ca lo nu le papri cu lerci
  ##   .i se ki'u bo pa masno valsi cu na rinka lo nu le temci be le bavla'i cu simlu lo ka tordu
  ##   .i ji'a lo cmalu temci poi ro nu denpa cu jmina ke'a na binxo lo barda temci
  ##
  ## ni'o no valsi cu klama ca lo nu no da ka'e viska le papri
  ##   .i ki'u bo lo samtci cu curmi pa nu denpa ca ro snidu po'o ca la'e di'u
  ##   .i se ki'u bo va'o lo drata so'i valsi cu klama ca pa mokca ca lo nu le papri cu se viska
  let
    field = byId("source")
    text = $field.value.to(cstring)
  halted()
  let mine = STATE.count_streams
  if text.isEmptyOrWhitespace: return
  STATE.is_streaming = true
  STATE.text_streamed = cstring(text)
  field.readOnly = true
  byId("stream").textContent = said(Message.Rest)
  typed("")
  if TALLY.isMeasuring: timedAnew(Run.Words)
  STATE.due = none(float)
  var
    place = 0
    start = 0
  for at in text.startsWord:
    inc place
    let due = if STATE.due.isSome: STATE.due.get else: clock()
    field.value = cstring(text[0 ..< at])
    field.scrollTop = field.scrollHeight
    arrived(text[start ..< at].strip, place, due)
    typed(text[0 ..< at])
    located()
    start = at
    let due_next = due + float(PAUSE_STREAM.get(paceSet().pause))
    STATE.due = some(due_next)
    await paused(max(0, int(ceil(due_next - clock()))))
    while isUnseen(): await shownAnew()
    if mine != STATE.count_streams: return
  stopped()



#[ ni'o ni'o ni'o lo batke ]#

proc written(text: cstring) =
  ## basti le selci'a be le prenu
  halted()
  byId("source").value = text
  typed($text, is_timed = true)


proc folded() =
  ## merli lo temci ca lo nu le pagbu po'u `speed` cu kalri po'o
  ##   .i le genturfa'i cu rapli tcidu le mulno selci'a va'o lo nu no valsi cu se benji
  if not byId("speed").open.to(bool):
    TALLY.stop
    STATE.clocked = Clocked()
    byId("times").textContent = ""
    return
  if TALLY.isMeasuring: return
  if STATE.is_streaming: timedAnew(Run.Words)
  else:
    timedAnew(Run.Statements, is_asked = STATE.order.len > 0)
    discard readAll()


proc pacedAnew() =
  ## jarco le prenu poi le papri cu simsa ke'a lo ka sutra
  for button in DOCUMENT.queryAll("[data-pace]"):
    button.attributeIs("aria-pressed", $button.dataset.pace.to(cstring) == $paceSet())
  clockedDue()


proc paced(pace: Pace) =
  ## cuxna le ni le papri cu sutra benji
  ##   .i ba lo nu benji kei le pagbu po'u `speed` cu ralte le prenu poi le se merli cu simsa ke'a
  STATE.pace = some(pace)
  if STATE.is_streaming: STATE.clocked.pace = pace
  pacedAnew()


proc formed(form: Form) =
  ## cuxna le tarmi be le tricu
  STATE.form = form
  for button in DOCUMENT.queryAll("[data-form]"):
    let is_chosen = $button.dataset.form.to(cstring) == $form
    button.attributeIs("aria-selected", is_chosen)
    button.tabIndex = if is_chosen: 0 else: -1
    if is_chosen: byId("tree").attribute("aria-labelledby", button.id.to(cstring))
  redrawn()


proc legend() =
  ## pixra le liste be ro skari
  var html: string
  for category in Category:
    if category == Category.Tail: continue
    html.add "<span class=\"key\"><i class=\"sw " & CLASS_MARK[category] & "\" style=\"--k:" &
        HUE_CATEGORY[category] & "\"></i>" & NAMES_CATEGORY[category][STATE.language].escaped &
        "</span>"
  byId("colours").innerHTML = cstring(html)


proc spoke(language: Language) =
  ## cuxna le bangu be le papri
  ##   .i ro stuzi poi ponse pa cmene pe `Message` cu cusku ri ta'i le bangu
  STATE.language = language
  DOCUMENT.documentElement.attribute("lang", cstring($language))
  DOCUMENT.querySelector(".page").attribute("lang", cstring($language))
  DOCUMENT.title = said(Message.Title)
  for node in DOCUMENT.queryAll("[data-caption]"):
    node.textContent = said(parseEnum[Message]($node.dataset.caption.to(cstring)))
  for node in DOCUMENT.queryAll("[data-label]"):
    node.attribute("aria-label", said(parseEnum[Message]($node.dataset.label.to(cstring))))
  for node in DOCUMENT.queryAll("[data-hint]"):
    node.attribute("placeholder", said(parseEnum[Message]($node.dataset.hint.to(cstring))))
  for node in DOCUMENT.queryAll("[data-language]"):
    node.attributeIs("aria-pressed", $node.dataset.language.to(cstring) == $language)
  if STATE.is_streaming: byId("stream").textContent = said(Message.Rest)
  if STATE.order.len == 0: emptied()
  legend()
  measured()
  counted()
  redrawn()
  clockedShown()


proc languageFirst(): Language =
  ## le bangu poi le prenu pu cuxna ke'a .a le pamoi bangu poi le samtci cu cpedu ke'a gi'e zvati le
  ##     liste
  for asked in @[KEY_LANGUAGE.stored] & languagesAsked():
    let code = ($asked).split('-')[0].toLowerAscii
    for language in Language:
      if code == $language: return language
  Language.English


proc jumped() =
  ## muvdu le bavla'i srera
  ##   .i ro jufra poi jibni le srera cu se pixra pu lo nu le prenu cu viska
  ##   .i ki'u bo lo jufra poi ba se pixra cu galfi le stuzi be le srera
  ##   .i lo jufra poi traji lo ka jibni cu lidne lo drata ki'u lo nu lo nu ri se pixra cu galfi lo
  ##       du'u ma kau jibni
  ##   .i no nu jarco cu se denpa
  ##   .i se ki'u bo lo masno skami cu na galfi le jalge
  ##   .i ji'a le prenu ka'e muvdu le papri ba zi lo nu danre
  var
    all: seq[(int, int)]  # ro jufra
    wrong: seq[int]  # lo stuna'u be ro jufra poi srera
  for id in STATE.order:
    for k in 0 ..< paragraph(id).hosts.len:
      if paragraph(id).parts[k].faults.anyIt(it.level == GroupNotice.Manual): wrong.add all.len
      all.add (id, k)
  if wrong.len == 0: return
  let
    at = wrong[STATE.at_error mod wrong.len]
    options = newJsObject()
  options["block"] = cstring("center")
  STATE.at_error = STATE.at_error mod wrong.len + 1

  proc isWaiting(n: int): bool =
    ## xu pa jufra cu denpa lo nu se pixra
    let (id, k) = all[n]
    not paragraph(id).is_drawn[k] and not isHidden(id, k)
  template rectAt(n: int): JsObject = paragraph(all[n][0]).hosts[all[n][1]].rect
    ## le stuzi be pa jufra
  while true:
    paragraph(all[at][0]).hosts[all[at][1]].scrollIntoView(options)
    var fresh: seq[(int, int)]
    if at.isWaiting: fresh.add all[at]
    else:
      # pa jufra poi gapru jo'u pa jufra poi cnita
      for n in countdown(at - 1, 0):
        if rectAt(n).bottom.to(float) < -PIXELS_NEAR: break
        if n.isWaiting:
          fresh.add all[n]
          break
      for n in at + 1 .. all.high:
        if rectAt(n).top.to(float) > WINDOW.innerHeight.to(float) + PIXELS_NEAR: break
        if n.isWaiting:
          fresh.add all[n]
          break
    if fresh.len == 0: break
    for (id, k) in fresh: drawn(id, k)
    barred(fresh)


proc offered(name, text: cstring) =
  ## jmina pa batke be pa mupli
  ##   .i pa fancu be ro mupli cu ralte le mupli be vo'a po'o
  let button = created("button")
  button.className = cstring("chip")
  button.attribute("type", "button")
  button.attribute("lang", "jbo")
  button.textContent = name
  button.addEventListener(cstring("click"), proc(event: JsObject) = written(text))
  discard byId("samples").appendChild(button)


proc wiredForms() =
  ## jitro ro batke be lo tarmi
  ##   .i lo farna batke pe le skami cu cuxna le lamji to `WAI-ARIA` toi
  proc chosen(form: Form): proc(event: JsObject) =
    result = proc(event: JsObject) = formed(form)
  for form in Form:
    let button = byId(cstring("form-" & $form))
    button.addEventListener(cstring("click"), chosen(form))
  byId("form-bars").parentElement.addEventListener(cstring("keydown"), proc(event: JsObject) =
    let step = case $event.key.to(cstring)
      of "ArrowRight": 1
      of "ArrowLeft": Form.high.ord
      else: 0
    if step == 0: return
    event.preventDefault()
    let form = Form((STATE.form.ord + step) mod (Form.high.ord + 1))
    formed(form)
    byId(cstring("form-" & $form)).focus())


proc keptAcross() =
  ## ralte le selci'a poi le prenu pu ciska ke'a ku'o ca lo nu lo sabji be le papri cu basti ri
  ##   .i le sabji cu dunda `window.claude.hot`
  ##   .i va'o lo nu ri na zasti kei le papri cu ralte no da
  let field = byId("source")
  snapshotHot(proc(): JsObject =
    result = newJsObject()
    result.text = if STATE.is_streaming: STATE.text_streamed.toJs else: field.value
    result.form = cstring($STATE.form)
    if STATE.pace.isSome: result.pace = cstring($STATE.pace.get))


proc nifs*(): string =
  ## le selci'a be fi `NIF` be'o pe ro ju'agri ta'i lo porsi
  ##   .i `tests/browser/suite_tree.nim` po'o cu cpacu le vi fancu
  ##   .i se ki'u bo ri karbi ji'a lo ju'agri poi na se pixra
  for id in STATE.order:
    result.add HEADER
    for part in paragraph(id).parts: result.add part.nif & "\n"


proc countRead*(): int = STATE.reader.countRead().to(int)
  ## le te kancu be lo stuzi poi le paprycilta cu tcidu ke'a to `live_text.nim` toi
  ##   .i `tests/browser/suite_tree.nim` po'o cu cpacu le vi fancu


proc wired*() =
  ## jitro ro batke gi'e tcidu le pamoi mupli
  STATE.reader = parseLojbanLive(jsUndefined)
  STATE.held.nif = cstring(HEADER)
  STATE.held.tail = ""
  OBSERVER = initObserver(proc(entries: seq[JsObject]) =
    TALLY.stage(Stage.Drawing): seen(entries), cstring($int(PIXELS_NEAR) & "px 0px"))
  byId("source").addEventListener(cstring("input"), proc(event: JsObject) =
    typed($byId("source").value.to(cstring), is_timed = true))
  byId("stream").addEventListener(cstring("click"), proc(event: JsObject) =
    if STATE.is_streaming:
      # le valsi poi ba'o se merli cu se pixra
      #   .i `stopped` cu punji ro drata valsi
      STATE.clocked.arrivals.setLen(0)
      stopped()
      clockedDue()
    else: discard streamed())
  byId("speed").addEventListener(cstring("toggle"), proc(event: JsObject) = folded())
  DOCUMENT.addEventListener(cstring("visibilitychange"), proc(event: JsObject) =
    if isUnseen(): hidden())
  byId("clear").addEventListener(cstring("click"), proc(event: JsObject) =
    written("")
    byId("source").focus())
  byId("errors").addEventListener(cstring("click"), proc(event: JsObject) =
    TALLY.stage(Stage.Drawing): jumped())
  wiredForms()
  proc speaking(language: Language): proc(event: JsObject) =
    result = proc(event: JsObject) =
      storedTo(KEY_LANGUAGE, cstring($language))
      spoke(language)
  for node in DOCUMENT.queryAll("[data-language]"):
    node.addEventListener(cstring("click"),
        speaking(parseEnum[Language]($node.dataset.language.to(cstring))))
  proc pacing(pace: Pace): proc(event: JsObject) =
    result = proc(event: JsObject) = paced(pace)
  for node in DOCUMENT.queryAll("[data-pace]"):
    node.addEventListener(cstring("click"),
        pacing(parseEnum[Pace]($node.dataset.pace.to(cstring))))
  pacedAnew()
  for (name, text) in SAMPLES: offered(cstring(name), cstring(text))
  for work in byId("works").textContent.to(cstring).parsed:
    offered(work.name.to(cstring), work.text.to(cstring))
    byId("credits").append(work.source)
  # le ni ro valsi .e ro cmene cu ganra cu cenba ca lo nu lo lertai cu bredi
  #   .i ro linji be le selci'a cu cenba ca lo nu le canko cu cenba
  onResized(@[byId("probe"), byId("probe-letters")], resized)
  spoke(languageFirst())
  readyHot(proc(kept: JsObject) =
    keptAcross()
    if kept.isNil or kept.text.isUndefined:
      written(cstring(TEXT_TALE))
      return
    formed(parseEnum[Form]($kept.form.to(cstring), Form.Bars))
    if not kept.pace.isUndefined: paced(parseEnum[Pace]($kept.pace.to(cstring), PACE_FASTEST))
    written(kept.text.to(cstring)))


if not DOCUMENT.isNull and not defined(testing): wired()
