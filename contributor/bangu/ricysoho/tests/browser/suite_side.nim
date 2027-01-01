## cipra le mlana pe `STYLE_SIDE` ne'i lo samtci pe lo papri to `#1920` toi
##   .i ro mupli papri cu nenri pa `iframe`
##   .i ki'u bo le ni ganra .e le ni clani be pa `iframe` cu jdice ro javni be fi `CSS` pe lo canko
##   .i se ki'u bo pa nu cipra cu cipra ro ni ganra
##   .i no jbobatke pe pa fonxa cu zvati ti
##   .i se ki'u bo pa cipra cu punji `--view-top` .e `--view-foot`
##   .i pa drata cipra cu galfi `visualViewport` gi'e pilno `fitSide` to `sidebar.nim` toi

{.experimental: "strictFuncs".}

import std/[jsffi, strutils, unittest]

import ../../src/ricysoho/[sidebar, style]
import ./report


type
  Rect = object  ## le korbi be pa dacti ta'i `px`
    left, top, right, bottom: float

  Lines {.pure.} = enum  ## le se cuxna poi jdice lo nu lo linji cu mo kau ca lo nu da se cuxna
    Wrap, Behind


const  # lo stodi pe le cipra
  SIZES = [(320, 568), (390, 844), (760, 1024), (761, 1024), (1280, 800), (1920, 1080)]
    ## le ni ganra .e le ni clani be ro canko
    ##   .i li 760 .e li 761 cu korbi le javni pe pa cmalu canko
  SHARE_KEYBOARD_SHOWN = 0.55  ## le pagbu be le canko be'o poi pa jbobatke na gapru ke'a
  TOP_KEYBOARD = 40.0  ## le ni le se viska cu muvdu le dizlo va'o lo nu pa jbobatke cu kalri
  SLACK = 0.6  ## lo ni re korbi ka'e frica ki'u lo nu le skami cu jibgau `px`
  GAP_LEAST = 16.0  ## le ni le linji cu darno le mlana
  TOUCH_LEAST = 44.0  ## le ni pa batke pe pa fonxa cu clani
  STYLE_PAGE = ".work { padding: 28px 16px 30vh; } .kind { color: rgb(1, 2, 3); } " &
    ".word:nth-child(3n) { position: relative; z-index: 1; } " &
    ".page.sided .side { animation-duration: 0s; } html { overflow-anchor: none; }"
    ## lo javni pe pa papri poi bavla'i le tarmi be ro papri
    ##   .i so'i valsi cu ponse `z-index` ki'u lo nu lo cmene be lo linji cu go'i ne'i pa papri
    ##   .i le mlana cu muvdu ze'a no temci
    ##   .i ki'u bo da'i pa nu merli cu tcidu pa stuzi be pa dacti poi ca'o muvdu
    ##   .i `Chromium` cu jgari le stuzi be pa linji ta'i vo'a
    ##   .i ku'i so'o samtci na go'i
  COUNT_WORDS = 4000
    ## lo klani be lo valsi be le mupli selci'a
    ##   .i le selci'a cu bilga lo ka zmadu le ni clani be ro canko
  WORD_LONG = "brivlabrivlabrivlabrivlabrivlabrivlabrivla"  ## pa valsi poi zmadu le mlana
  CARD = """
<aside class="side" id="side"><div class="side-body" id="side-body"><div class="card">
<div class="top"><div class="titles"><span class="title">$1</span>
<span class="kind">selbri</span></div><button class="close">&times;</button></div>
<p class="key meaning">$1</p><p class="meaning">$1 x1 goes to x2 from x3 by x4 using x5.</p>
<div class="parts"><p class="part"><b>kla</b> $1</p></div>
<table class="places"><caption class="heading">Places</caption><tbody>
<tr><th>x1</th><td class="name">goer</td><td class="filler"><button>$1</button></td></tr>
<tr><th>cus1</th><td class="name">destination</td><td class="none">empty</td></tr></tbody></table>
<div class="note"><p>$1</p><p>$1</p></div>
<ol><li><i class="sw"></i><span class="top"><span class="kind">sumti</span><q>$1</q></span></li>
</ol><ol class="plain"><li><button>klama do</button></li></ol>
<div class="actions"><button>Change <kbd>Enter</kbd></button>
<button class="danger">Delete</button></div><p class="raw">$1</p></div></div></aside>"""
    ## le mlana .e pa karda be fi ro klesi be lo pagbu


proc framed(width, height: int, html: cstring): JsObject {.importjs: """(function(width, height,
    html) {
  var frame = document.createElement('iframe');
  frame.style.cssText = 'border:0;width:' + width + 'px;height:' + height + 'px';
  document.body.appendChild(frame);
  frame.contentDocument.open();
  frame.contentDocument.write(html);
  frame.contentDocument.close();
  return frame;
})(#, #, #)""".}
  ## zbasu pa `iframe` poi vasru `html`

proc rectAt(frame: JsObject, selector: cstring): JsObject {.importjs:
  "#.contentDocument.querySelector(#).getBoundingClientRect()".}
  ## le korbi be le pamoi dacti poi `selector` cu cuxna ke'a

proc rectsAt(frame: JsObject, selector: cstring): seq[JsObject] {.importjs:
  "Array.from(#.contentDocument.querySelectorAll(#), n => n.getBoundingClientRect())".}
  ## le korbi be ro dacti poi `selector` cu cuxna ke'a

proc styleAt(frame: JsObject, selector, name: cstring): cstring {.importjs:
  "(((frame, selector, name) => frame.contentWindow.getComputedStyle(" &
  "frame.contentDocument.querySelector(selector)).getPropertyValue(name))(#, #, #))".}
  ## pa namcu pe le tarmi be le pamoi dacti poi `selector` cu cuxna ke'a

proc classed(frame: JsObject, names: cstring) {.importjs:
  "(#.contentDocument.querySelector('.page').className = #)".}
  ## punji ro klesi be le papri

proc withFields(frame: JsObject): seq[JsObject] {.importjs: """(function(frame) {
  var page = frame.contentDocument, work = page.querySelector('.work');
  work.insertAdjacentHTML('beforeend', '<textarea></textarea>' +
    '<p contenteditable="true">coi</p>' +
    ['text', 'search', 'email', 'url', 'number', 'password', 'tel', 'date'].map(
      type => '<input type="' + type + '">').join('') +
    ['button', 'checkbox', 'color', 'file', 'image', 'radio', 'range', 'reset', 'submit'].map(
      type => '<input class="mute" type="' + type + '">').join('') +
    '<input class="mute" readonly><input class="mute" inputmode="none">' +
    '<button class="mute">klama</button><a class="mute" tabindex="0">klama</a>');
  return Array.from(work.querySelectorAll('textarea, input, button, a, [contenteditable]'));
})(#)""".}
  ## jmina so'o dacti poi le prenu ka'e ciska ne'i ke'a .e so'o dacti poi na go'i to `.mute` toi

proc queued(frame: JsObject) {.importjs: """(function(frame) {
  var view = frame.contentWindow;
  view.waiting = [];
  view.setTimeout = (work, time) => view.waiting.push({work: work, time: time});
  view.requestAnimationFrame = work => view.waiting.push({work: work, time: 'frame'});
})(#)""".}
  ## ralte ro gunka poi denpa
  ##   .i se ki'u bo le cipra cu jdice lo nu ri fasnu ca ma kau to `Article IX.12` toi

proc settled(frame: JsObject): int {.importjs: """(function(frame) {
  var works = frame.contentWindow.waiting.splice(0);
  works.forEach(item => item.work());
  return works.filter(item => item.time === 0).length;
})(#)""".}
  ## gunka ro gunka poi denpa gi'e dunda lo te kancu be ro gunka poi denpa no temci

proc lowered(frame: JsObject, top, height, scale: float, name = cstring("resize"))
    {.importjs: """((frame, values, event) => {
  var page = frame.contentWindow, view = page.visualViewport;
  var root = page.document.documentElement;
  var put = (node, name, value) =>
    Object.defineProperty(node, name, {configurable: true, value: value});
  ['offsetTop', 'height', 'scale'].forEach((name, k) => put(view, name, values[k]));
  put(page, 'innerWidth', root.clientWidth / values[2]);
  put(page, 'innerHeight', root.clientHeight / values[2]);
  view.dispatchEvent(new Event(event));
})(#, [#, #, #], #)""".}
  ## punji le stuzi je clani poi `visualViewport` cu cusku ke'a gi'e cusku lo du'u ri cenba
  ##   .i pa jbobatke pe pa fonxa cu gasnu la'e di'u
  ##   .i ne'i `iOS` pa nu barda pixra cu cmalu gau ji'a `innerWidth` .e `innerHeight`

proc thumbed(frame: JsObject, is_thumbed: bool) {.importjs: """((frame, is_thumbed) => {
  frame.contentWindow.matchMedia = query =>
    ({matches: is_thumbed && query === '(hover: none) and (pointer: coarse)'});
})(#, #)""".}
  ## punji lo du'u xu kau lo degji cu jitro le skami

proc blinded(frame: JsObject) {.importjs: "(#.contentWindow.visualViewport = undefined)".}
  ## pa purci samtci cu ponse no `visualViewport`

proc styledRoot(frame: JsObject): cstring {.importjs:
  "(#.contentDocument.documentElement.style.cssText)".}
  ## le namcu poi ro dacti pe le papri cu cpacu ke'a

proc sized(frame: JsObject, width, height: int) {.importjs: """((frame, width, height) => {
  frame.style.width = width + 'px';
  frame.style.height = height + 'px';
  frame.contentDocument.documentElement.getBoundingClientRect();
  frame.contentWindow.dispatchEvent(new Event('resize'));
})(#, #, #)""".}
  ## galfi le ni ganra .e le ni clani be le canko
  ##   .i pa fonxa poi se carna cu gasnu la'e di'u

proc topped(): tuple[side, field: JsObject] =
  ## punji pa mlana .e pa dacti poi le prenu ka'e ciska ne'i ke'a le papri pe le cipra
  ##   .i le vi papri cu zvati no drata papri
  proc added(): seq[JsObject] {.importjs: """(function() {
    var box = document.createElement('div');
    box.innerHTML = '<aside></aside><input>';
    document.body.appendChild(box);
    window.kept = [window.matchMedia, window.setTimeout];
    window.waiting = [];
    window.matchMedia = () => ({matches: true});
    window.setTimeout = work => window.waiting.push(work);
    return Array.from(box.children);
  })(@)""".}
    ## zbasu le re dacti
  let nodes = added()
  (nodes[0], nodes[1])

proc resizedTop(side: JsObject) {.importjs: "(#, window.dispatchEvent(new Event('resize')))".}
  ## cusku lo du'u le ni clani be le papri pe le cipra cu cenba

proc settledTop(side: JsObject): int {.importjs: """(function(side) {
  var works = window.waiting.splice(0);
  works.forEach(work => work());
  [window.matchMedia, window.setTimeout] = window.kept;
  return works.length;
})(#)""".}
  ## gunka ro gunka poi denpa gi'e xruti le samtci pe le papri

proc placeAt(frame: JsObject): tuple[top, foot: float] =
  ## le re namcu poi `fitSide` cu ciska ke'a .a li -1 va'o lo nu ri claxu
  proc read(frame: JsObject, name: cstring): float {.importjs: """((frame, name) => {
    var text = frame.contentDocument.getElementById('side').style.getPropertyValue(name);
    return text === '' ? -1 : parseFloat(text);
  })(#, #)""".}
    ## tcidu pa namcu
  (frame.read("--view-top"), frame.read("--view-foot"))

proc fitted(frame: JsObject, top, foot: float) {.importjs: """(function(frame, top, foot) {
  var side = frame.contentDocument.getElementById('side');
  side.style.setProperty('--view-top', top + 'px');
  side.style.setProperty('--view-foot', foot + 'px');
})(#, #, #)""".}
  ## punji le stuzi be le se vasru be le mlana ta'i le samtci pe pa papri

proc freed(frame: JsObject) {.importjs:
  "#.contentDocument.getElementById('side').removeAttribute('style')".}
  ## vimcu le stuzi je clani be le se viska

proc scrolled(frame: JsObject, share: float): float {.importjs: """(function(frame, share) {
  var root = frame.contentDocument.documentElement;
  frame.contentWindow.scrollTo(0, share * (root.scrollHeight - root.clientHeight));
  return frame.contentWindow.scrollY;
})(#, #)""".}
  ## muvdu le papri gi'e dunda le stuzi be ri

proc cutsAt(frame: JsObject): seq[cstring] {.importjs: """(function(frame) {
  var body = frame.contentDocument.getElementById('side-body');
  var edge = body.getBoundingClientRect().right;
  var cuts = Array.from(body.querySelectorAll('*'))
    .filter(n => n.getBoundingClientRect().right > edge + 0.6)
    .map(n => n.tagName + '.' + n.className);
  // pa valsi poi zmadu le tanxe be vo'a na galfi le korbi be le tanxe
  if (body.scrollWidth > body.clientWidth) cuts.push('text');
  return cuts;
})(#)""".}
  ## ro dacti be le karda be'o poi bartu le mlana


proc wordsOver(frame: JsObject): int {.importjs: """(function(frame) {
  var page = frame.contentDocument, side = page.getElementById('side');
  var box = side.getBoundingClientRect(), text = page.querySelector('.text'), count = 0;
  for (var y = box.top + 13; y < box.bottom - 13; y += 6)
    for (var x = box.left + 13; x < box.right; x += 6)
      count += text.contains(page.elementFromPoint(x, y));
  return count;
})(#)""".}
  ## lo te kancu be lo stuzi be le mlana be'o poi pa dacti pe le selci'a cu gapru ke'a
  ##   .i le cukla kojna be le mlana na se kancu


proc endedAt(frame: JsObject, is_end: bool) {.importjs: """((frame, is_end) => {
  ['side', 'side-body'].forEach(id => {
    var node = frame.contentDocument.getElementById(id);
    node.scrollTop = is_end ? node.scrollHeight : 0;
  });
})(#, #)""".}
  ## muvdu le karda lo krasi .a lo fanmo be ri
  ##   .i ne'i pa cmalu canko le mlana cu se muvdu
  ##   .i ne'i lo drata le karda cu go'i

proc touched(frame: JsObject, name: cstring, fingers: int, left, top: float) {.importjs: """((
    frame, name, fingers, left, top) => {
  var event = new Event(name, {bubbles: true});
  var touch = {screenX: left + 10, clientX: 10, screenY: top + 20, clientY: 20};
  event.touches = Array(name === 'touchend' ? 0 : fingers).fill(touch);
  event.changedTouches = [touch];
  frame.contentDocument.body.dispatchEvent(event);
})(#, #, #, #, #)""".}
  ## pencu le papri noi le zunle gapru kojna be ke'a cu zvati `left` .e `top` ne'i le skami
  ##   .i `headless Chromium` cu ponse no degji

proc clicked(frame: JsObject) {.importjs: "#.contentDocument.body.click()".}
  ## samcu'a pa stuzi pe le papri

proc muted(frame: JsObject) {.importjs: """(frame => {
  ['click', 'touchstart', 'touchmove', 'touchend'].forEach(name =>
    frame.contentDocument.body.addEventListener(name, event => event.stopPropagation()));
})(#)""".}
  ## pa dacti pe le papri cu sisti ro nu pencu .e ro nu samcu'a

proc reduced(frame: JsObject) {.importjs: """(frame => {
  Array.from(frame.contentDocument.styleSheets[0].cssRules).forEach(rule => {
    if (rule.media && rule.media.mediaText.includes('prefers-reduced-motion: reduce'))
      rule.media.mediaText = 'all';
  });
})(#)""".}
  ## le prenu cu cpedu lo nu no da muvdu

proc wordSeen(frame: JsObject, top: float): JsObject {.importjs: """((frame, top) =>
  Array.from(frame.contentDocument.querySelectorAll('.word')).find(
    node => node.getBoundingClientRect().top >= top))(#, #)""".}
  ## le pamoi valsi poi cnita `top` ne'i le se viska

proc wordAt(frame: JsObject, k: int): JsObject {.importjs:
  "(#.contentDocument.querySelectorAll('.word')[#])".}
  ## pa valsi ta'i le namcu be ri

proc placeCounted(frame: JsObject): JsObject {.importjs: """(frame => ({
  reads: 0, ownerDocument: frame.contentDocument,
  getBoundingClientRect() { this.reads++; return {top: 10}; },
}))(#)""".}
  ## pa jitfa dacti poi kancu ro nu tcidu le stuzi be ke'a

proc topAt(node: JsObject): float {.importjs: "(#.getBoundingClientRect().top)".}
  ## le stuzi be pa dacti ne'i le se viska

proc hasClass(frame: JsObject, name: cstring): bool {.importjs:
  "(#.contentDocument.querySelector('.page').classList.contains(#))".}
  ## jdice lo du'u xu kau le papri cu ponse pa klesi


proc toRect(rect: JsObject): Rect =
  ## le korbi ta'i `Nim`
  Rect(left: rect.left.to(float), top: rect.top.to(float), right: rect.right.to(float),
    bottom: rect.bottom.to(float))


func isApart(a, b: Rect): bool =
  ## lo du'u no pagbu be `a` cu cpana pa pagbu be `b`
  a.right <= b.left + SLACK or b.right <= a.left + SLACK or a.bottom <= b.top + SLACK or
    b.bottom <= a.top + SLACK


func isShown(rect: Rect): bool = rect.right > rect.left and rect.bottom > rect.top
  ## lo du'u pa dacti cu se pixra


func toHtml(): string =
  ## pa papri poi vasru le linji poi gapru .e pa selci'a .e le mlana .e le vreji be lo temci
  let style = STYLE_SHARED & STYLE_SIDE
  # le cipra cu merli no lertai
  #   .i se ki'u bo le papri cu cpedu no lertai
  result = "<!doctype html><html><head><meta charset=\"utf-8\"><style>" &
    style[style.find(":root {") .. ^1] & STYLE_PAGE & "</style></head>" &
    "<body><main class=\"page\"><header class=\"bar\"><h1 class=\"brand\">cipra</h1>" &
    "<div class=\"tools\"><button class=\"find\">Find</button></div></header><div class=\"work\">" &
    "<p class=\"text\">"
  for k in 0..<COUNT_WORDS: result.add "<span class=\"word\">klama</span> "
  result.add "</p><p class=\"start\">Select a word.</p></div>" & CARD % WORD_LONG &
    "<aside class=\"frames\">Speed</aside></main></body></html>"


func toClasses(lines: Lines): cstring =
  ## ro klesi be le papri ca lo nu da se cuxna
  case lines
  of Lines.Wrap: "page met sided cut"
  of Lines.Behind: "page met sided"


func footAt(height: int): float = (1 - SHARE_KEYBOARD_SHOWN) * float(height) - TOP_KEYBOARD
  ## le ni pa jbobatke cu gapru le dizlo be pa canko


iterator frames(): tuple[frame: JsObject, width, height: int] =
  ## pa mupli papri ne'i ro canko
  let html = cstring(toHtml())
  for (width, height) in SIZES:
    checkpoint $(width, height)
    let frame = framed(width, height, html)
    yield (frame, width, height)
    frame.remove()


proc sideAt(frame: JsObject): JsObject {.importjs:
  "#.contentDocument.getElementById('side')".}
  ## le mlana pe pa papri

proc pageAt(frame: JsObject): JsObject {.importjs: "#.contentDocument.querySelector('.page')".}
  ## le dacti poi ponse ro klesi


initReporter()


suite "Internal: Sidebar of what is selected":
  test "Nothing selected shows no sidebar, and leaves the whole width to the lines":
    for frame, _, _ in frames():
      for classes in ["page met", "page"]:
        checkpoint classes
        frame.classed(cstring(classes))
        check not frame.rectAt("#side").toRect.isShown
      check frame.rectAt(".start").toRect.isShown
      check frame.rectAt(".text").toRect.right >= frame.rectAt(".page").toRect.right - 16 - SLACK
      frame.classed(Lines.Wrap.toClasses)
      check frame.rectAt("#side").toRect.isShown
      check not frame.rectAt(".start").toRect.isShown


  test "Sidebar has the whole height at the right edge, and no scroll and no keyboard moves it":
    for frame, _, height in frames():
      for lines in Lines:
        checkpoint $lines
        frame.classed(lines.toClasses)
        frame.freed
        let still = frame.rectAt("#side").toRect
        check still.isShown and still.top == 0 and still.bottom == float(height)
        check abs(still.right - frame.rectAt(".page").toRect.right) <= SLACK
        frame.fitted(TOP_KEYBOARD, height.footAt)
        check frame.rectAt("#side").toRect == still
        for share in [0.3, 0.7, 1.0]:
          check frame.scrolled(share) > 0
          check frame.rectAt("#side").toRect == still


  test "Sidebar slides out of the edge, and stands at once for a person who asks for less motion":
    for frame, _, _ in frames():
      frame.classed(Lines.Wrap.toClasses)
      check frame.styleAt("#side", "animation-name") == cstring("slid")
      frame.reduced
      check frame.styleAt("#side", "animation-name") == cstring("none")


  test "Card ends above a keyboard that the browser tells, at each zoom, and else has all the room":
    for frame, _, height in frames():
      let tall = SHARE_KEYBOARD_SHOWN * float(height)
      frame.queued
      frame.thumbed(false)
      frame.classed(Lines.Wrap.toClasses)
      fitSide(frame.sideAt)
      check frame.placeAt == (-1.0, -1.0)  # `placeFree`
      # le samtci pe `iOS` cu barda pixra pa dacti poi se ciska gi'e ponse pa cmalu lerfu
      for scale in [1.0, 1.067, 2.0]:
        checkpoint $scale
        frame.lowered(TOP_KEYBOARD, tall / scale, scale)
        let foot = float(height) - TOP_KEYBOARD - tall / scale
        check frame.placeAt.top == TOP_KEYBOARD and abs(frame.placeAt.foot - foot) <= SLACK
        frame.endedAt(false)
        check frame.rectAt(".card").toRect.top >= TOP_KEYBOARD
        frame.endedAt(true)
        let last = frame.rectAt(".raw").toRect
        check last.isShown and last.bottom <= float(height) - foot + SLACK
        # pa nu barda pixra poi no jbobatke cu kansa ke'a na galfi le mlana
        frame.lowered(TOP_KEYBOARD, float(height) / scale, scale)
        check frame.placeAt == (-1.0, -1.0)
      # le samtci ka'e muvdu le se viska secau lo nu galfi le ni clani be ri
      frame.lowered(TOP_KEYBOARD, tall, 1.0)
      frame.lowered(TOP_KEYBOARD / 2, tall, 1.0, "scroll")
      check frame.placeAt.top == TOP_KEYBOARD / 2
      check abs(frame.placeAt.foot - (float(height) - TOP_KEYBOARD / 2 - tall)) <= SLACK
      check $frame.styledRoot == ""  # le mlana po'o cu cpacu le re namcu
      # pa fonxa poi mipri pa pagbu be le samtci cu clani gau le mlana
      frame.sideAt.style.bottom = cstring("-56px")
      frame.lowered(0, tall, 1.0)
      check abs(frame.placeAt.foot - (float(height) + 56 - tall)) <= SLACK  # `offsetHeight`
      frame.sideAt.style.bottom = cstring("")
      frame.lowered(TOP_KEYBOARD / 2, tall, 1.0)
      # pa nu fasnu poi galfi no da cu ciska no da
      frame.freed
      frame.lowered(TOP_KEYBOARD / 2, tall, 1.0)
      check frame.placeAt == (-1.0, -1.0)  # `shown`
      # pa papri ka'e cfari ca lo nu pa jbobatke cu kalri
      fitSide(frame.sideAt)
      check frame.placeAt.top == TOP_KEYBOARD / 2


  test "Page inside another leaves half of itself to a keyboard, while a person types on a phone":
    for frame, width, height in frames():
      let fields = frame.withFields
      frame.queued
      frame.thumbed(true)
      frame.classed(Lines.Wrap.toClasses)
      if width == SIZES[0][0]: frame.blinded  # `hasVisual`
      fitSide(frame.sideAt)
      check frame.placeAt == (-1.0, -1.0)
      # le mlana poi ganlo cu ponse no ni clani
      #   .i ba lo nu ri kalri kei no nu cenba cu fasnu
      frame.classed("page met")
      discard fields[0].focus()
      discard frame.settled
      frame.classed(Lines.Wrap.toClasses)
      check frame.placeAt == (0.0, height / 2)  # `heightClient`
      discard fields[0].blur()
      discard frame.settled
      for is_thumbed in [false, true]:
        frame.thumbed(is_thumbed)
        for k, field in fields:
          checkpoint $is_thumbed & " " & $k
          discard field.focus()
          discard frame.settled
          let is_field = is_thumbed and not field.classList.contains("mute").to(bool)
          check frame.placeAt == (if is_field: (0.0, height / 2) else: (-1.0, -1.0))  # `isTyping`
          discard field.blur()
          discard frame.settled
          check frame.placeAt == (-1.0, -1.0)
      # le mlana na cenba pu lo nu pa nu samcu'a cu mulno
      discard fields[0].focus()
      check frame.placeAt == (-1.0, -1.0) and frame.settled > 0  # `later`
      check frame.placeAt == (0.0, height / 2)
      # le sruri papri ka'e galfi le ni clani va'o lo nu le jbobatke cu kalri
      #   .i ca la'e di'u no nu smadi cu nitcu
      frame.sized(width, int(SHARE_KEYBOARD_SHOWN * float(height)))
      check frame.placeAt == (0.0, 0.0)  # `grow`
      # pa fonxa poi se carna cu ponse pa drata ni ganra
      frame.sized(height, width)
      check abs(frame.placeAt.foot - width / 2) <= SLACK  # `grow`


  test "Touch tells how far the app moved the page up, and the card starts that much lower":
    for frame, _, height in frames():
      let
        field = frame.withFields[0]
        most = height / 2  # le ni pa jbobatke cu gapru
      frame.queued
      frame.thumbed(true)
      frame.muted  # `capture`
      frame.classed(Lines.Wrap.toClasses)
      fitSide(frame.sideAt)
      proc tapped(left, top: float, fingers = 1) =
        ## pencu gi'e samcu'a
        frame.touched("touchstart", fingers, left, top)
        frame.touched("touchend", fingers, left, top)
        frame.clicked
        discard frame.settled
      # no jbobatke cu kalri
      #   .i se ki'u bo le stuzi be le papri cu ka'e cenba
      for (left, top) in [(9.0, 110.0), (5.0, 100.0)]: tapped(left, top)  # `is_guessing`
      check frame.placeAt == (-1.0, -1.0)
      discard field.focus()
      discard frame.settled
      check frame.placeAt == (0.0, most)
      # le mlana cu cenba ba lo nu le nu pencu cu mulno
      for name in [cstring("touchstart"), "touchend"]: frame.touched(name, 1, 5, 40)
      check frame.placeAt == (0.0, most)
      frame.clicked
      discard frame.settled
      check frame.placeAt == (60.0, most - 60)  # `readCorner`
      tapped(5, 100)
      check frame.placeAt == (0.0, most)
      # pa nu muvdu le papri cu rinka no nu samcu'a
      frame.touched("touchstart", 1, 5, 100)
      frame.touched("touchmove", 1, 5, 70)
      check frame.placeAt == (0.0, most)
      frame.touched("touchend", 1, 5, 70)
      check frame.placeAt == (30.0, most - 30)  # `is_dragged`
      # re degji .a pa cenba be le zunle cu sinxa lo nu barda pixra
      tapped(5, 20, fingers = 2)
      check frame.placeAt == (30.0, most - 30)  # `is_pinched`
      frame.touched("touchstart", 2, 5, 20)
      frame.touched("touchmove", 1, 5, 20)
      frame.touched("touchend", 1, 5, 20)
      check frame.placeAt == (30.0, most - 30)  # `is_pinched`
      tapped(25, 20)
      check frame.placeAt == (30.0, most - 30)  # `SLACK_CORNER`
      # pa nu srera tcidu cu catke no karda le bartu be le papri
      tapped(5, -5000)
      check frame.placeAt == (most, 0.0)  # `min`
      discard field.blur()
      discard frame.settled
      check frame.placeAt == (-1.0, -1.0)


  test "Page that stands in no other page guesses nothing, since the browser tells it":
    let (side, field) = topped()
    fitSide(side)
    discard field.focus()
    side.resizedTop
    check side.settledTop == 0  # `isFramed`
    check $side.style.cssText.to(cstring) == ""  # `isFramed`
    side.parentElement.remove()


  test "Sidebar of a phone with a real keyboard stands above it":
    skip()  # `headless Chromium` cu ponse no jbobatke


  test "Each line wraps beside the sidebar, or stays whole and runs on behind it":
    for frame, _, _ in frames():
      frame.classed("page met")
      let free = frame.rectsAt(".word")
      frame.classed(Lines.Wrap.toClasses)
      let side = frame.rectAt("#side").toRect
      var count_moved, count_covered = 0
      for k, rect in frame.rectsAt(".word"):
        count_moved += ord(rect.toRect != free[k].toRect)
        count_covered += ord(rect.toRect.right > side.left - GAP_LEAST)
      check count_moved > 0 and count_covered == 0
      # le linji na muvdu
      #   .i se ki'u bo le mlana cu gapru so'o valsi
      frame.classed(Lines.Behind.toClasses)
      (count_moved, count_covered) = (0, 0)
      let cover = frame.rectAt("#side").toRect
      check cover == side
      for k, rect in frame.rectsAt(".word"):
        count_moved += ord(rect.toRect != free[k].toRect)
        count_covered += ord(not rect.toRect.isApart(cover))
      check count_moved == 0 and count_covered > 0
      check frame.wordsOver == 0  # `z-index`
      check frame.styleAt("#side", "background-color") == cstring("rgb(255, 255, 255)")


  test "Bar gives way beside the sidebar, and a sidebar with a tree is wider, with its own room":
    for frame, width, _ in frames():
      let gap = if width <= 480: 8.0 else: 16.0  # pa fonxa cu ponse lo cmalu canlu
      frame.classed(Lines.Behind.toClasses)
      let slim = frame.rectAt("#side").toRect
      check abs(frame.rectAt(".tools").toRect.right - (slim.left - gap)) <= SLACK
      frame.classed("page met sided structured cut deep")
      let wide = frame.rectAt("#side").toRect
      check wide.left <= slim.left
      check abs(frame.rectAt(".tools").toRect.right - (wide.left - gap)) <= SLACK
      for rect in frame.rectsAt(".word"):
        if rect.toRect.right > wide.left - GAP_LEAST:
          check false
          break


  test "Sidebar shows at once, the lines wrap one frame later, and the word being read stays":
    for frame, _, height in frames():
      frame.queued
      frame.classed("page met")
      discard frame.scrolled(0.5)
      frame.contentDocument.documentElement.style.scrollBehavior = cstring("smooth")  # `scrolled`
      let
        page = frame.pageAt
        place = frame.wordSeen(height / 3)
        (top, share) = (place.topAt, frame.contentWindow.scrollY.to(float))
      page.toggleSide(is_shown = true, place = place)
      check frame.hasClass("sided") and not frame.hasClass("cut")
      check frame.settled == 0 and not frame.hasClass("cut")  # `framed`
      check frame.settled == 1 and frame.hasClass("cut")  # `later`
      check abs(place.topAt - top) <= 1  # `held`
      check frame.contentWindow.scrollY.to(float) > share + 1  # pa linji poi gapru cu se katna
      page.toggleSide(is_shown = false, place = place)
      check not frame.hasClass("sided") and frame.hasClass("cut")
      for _ in 1 .. 2: discard frame.settled
      check not frame.hasClass("cut") and abs(place.topAt - top) <= 1

      # pa dacti poi na se viska cu jgari no da
      #   .i pa kunti ji'a cu go'i
      for other in [frame.wordAt(COUNT_WORDS div 10), frame.wordAt(COUNT_WORDS - 1), nil]:
        check other.isNil or other.topAt notin 0.0 .. float(height)
        let at = frame.contentWindow.scrollY.to(float)
        page.toggleSide(is_shown = true, place = other)
        for _ in 1 .. 2: discard frame.settled
        check frame.hasClass("cut") and frame.contentWindow.scrollY.to(float) == at
        page.toggleSide(is_shown = false, place = other)
        for _ in 1 .. 2: discard frame.settled

      # le romoi nu cpedu cu jinga
      #   .i no linji cu se katna ca lo nu pa mlana cu kalri gi'e ganlo ze'a pa pixra
      let counted = frame.placeCounted
      page.toggleSide(is_shown = true, place = counted)
      page.toggleSide(is_shown = false, place = counted)
      for _ in 1 .. 2: discard frame.settled
      check not frame.hasClass("sided") and not frame.hasClass("cut")
      check counted.reads.to(int) == 0  # `cutLate`
      page.toggleSide(is_shown = true)
      page.toggleSide(is_shown = true, is_behind = true)
      for _ in 1 .. 2: discard frame.settled
      check frame.hasClass("sided") and not frame.hasClass("cut")


  test "Card stays inside the sidebar at each width, and scrolls from its start to its end":
    for frame, _, height in frames():
      for lines in Lines:
        checkpoint $lines
        frame.classed(lines.toClasses)
        for name in frame.cutsAt:
          checkpoint "le mlana cu bilga lo ka vasru `" & $name & "`"
          check false
        # ne'i pa cmalu mlana le valsi be pa stuzi cu cnita le cmene be ri
        let
          side = frame.rectAt("#side").toRect
          (name, filler) = (frame.rectAt(".name").toRect, frame.rectAt(".filler").toRect)
        if side.right - side.left <= 300:
          check abs(filler.left - name.left) <= SLACK and filler.top >= name.bottom - SLACK
        else: check filler.left >= name.right - SLACK
        # ro linji be le liste be lo stuzi cu ponse pa kamju
        for rect in frame.rectsAt(".name"): check abs(rect.toRect.left - name.left) <= SLACK
        for (top, foot) in [(0.0, 0.0), (TOP_KEYBOARD, height.footAt)]:
          frame.fitted(top, foot)
          frame.endedAt(false)
          let first = frame.rectAt(".title").toRect
          check first.isShown and first.top >= top
          frame.endedAt(true)
          let last = frame.rectAt(".raw").toRect
          check last.isShown and last.bottom <= float(height) - foot + SLACK and last.top >= top


  test "Card can be closed and scrolled, and each rule of the page wins over a shared one":
    for frame, width, _ in frames():
      frame.classed(Lines.Wrap.toClasses)
      let (side, close) = (frame.rectAt("#side").toRect, frame.rectAt(".close").toRect)
      check close.isShown and close.right <= side.right and close.top >= side.top
      if width <= 760: check min(close.right - close.left, close.bottom - close.top) >= TOUCH_LEAST
      # le mulno cmalu mlana cu se muvdu ta'i pa pagbu
      check frame.styleAt("#side-body", "overflow-y") ==
        cstring(if width <= 760: "visible" else: "auto")
      check frame.styleAt("#side", "overflow-y") ==
        cstring(if width <= 760: "auto" else: "visible")
      check frame.styleAt(".kind", "color") == cstring("rgb(1, 2, 3)")  # `:where`
      # `.key` cu jinga `.meaning`
      check frame.styleAt(".key", "font-size") ==
        cstring(if side.right - side.left <= 300: "17px" else: "19px")
      # pa liste pe pa papri cu na porsi ta'i le liste be lo linji
      check frame.styleAt(".plain li", "display") == cstring("list-item")


  test "Panel of times stands beside the sidebar where the window has the room":
    for frame, width, _ in frames():
      for classes in [$Lines.Wrap.toClasses, "page met sided structured cut deep"]:
        checkpoint classes
        frame.classed(cstring(classes))
        let (side, panel) = (frame.rectAt("#side").toRect, frame.rectAt(".frames").toRect)
        check panel.isShown and (side.isApart(panel) == (width > 760))


# lo famna'u pe le nu cipra ba lo nu ro cipra cu selsku
reportEnd(if countFailures() > 0: 1 else: 0)
