## cipra le mlana pe `STYLE_SIDE` ne'i lo samtci pe lo papri to `#1920` toi
##   .i ro mupli papri cu nenri pa `iframe`
##   .i ki'u bo le ni ganra .e le ni clani be pa `iframe` cu jdice ro javni be fi `CSS` pe lo canko
##   .i se ki'u bo pa nu cipra cu cipra ro ni ganra
##   .i no jbobatke pe pa fonxa cu zvati ti
##   .i se ki'u bo pa cipra cu punji `--view-top` .e `--view-foot`
##   .i pa drata cipra cu galfi `visualViewport` gi'e pilno `fitSide` to `sidebar.nim` toi

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, strutils, unittest]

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
  GAP_LIST = 8.0  ## le ni re valsi pe pa linji be pa liste cu sepli to `.top` pe `style.nim` toi
  TOUCH_LEAST = 44.0  ## le ni pa batke pe pa fonxa cu clani
  STYLE_PAGE = ".work { padding: 28px 16px 30vh; } " &
    ".word:nth-child(3n) { position: relative; z-index: 1; } " &
    ".page.sided .side { animation-duration: 0s; } " &
    ".bar .place { white-space: nowrap; }"
    ## lo javni pe pa papri poi bavla'i le tarmi be ro papri
    ##   .i so'i valsi cu ponse `z-index` ki'u lo nu lo cmene be lo linji cu go'i ne'i pa papri
    ##   .i la rictadni cu jgari le judri linji pa linji
    ##   .i le mlana cu muvdu ze'a no temci
    ##   .i ki'u bo da'i pa nu merli cu tcidu pa stuzi be pa dacti poi ca'o muvdu
  COUNT_WORDS = 4000
    ## lo klani be lo valsi be le mupli selci'a
    ##   .i le selci'a cu bilga lo ka zmadu le ni clani be ro canko
  COUNT_SHORT = 60
    ## lo klani be lo valsi be pa tordu selci'a
    ##   .i le selci'a cu mleca le ni clani be ro canko gi'e vasru su'o re linji ne'i ro canko
  COUNT_CHANGES = 12
    ## lo te kancu be lo nu le mlana cu kalri ja ganlo
    ##   .i pa muvdu poi zmadu pa `px` cu se viska va'o lo nu ro nu cenba cu muvdu pa xadba be `px`
  TOP_COUNTED = 300.0  ## le stuzi be le jitfa dacti poi kancu ro nu tcidu to `placeCounted` toi
  COUNT_CHIPS = 6  ## lo rairterkancu be lo batke poi se jmina le gapru linji
  HEIGHT_LOW = 240  ## le ni clani be pa canko poi le gapru linji cu zmadu le xadba be ke'a
  WORD_LONG = "brivlabrivlabrivlabrivlabrivlabrivlabrivla"  ## pa valsi poi zmadu le mlana
  CARD = """
<aside class="side" id="side"><div class="side-body" id="side-body"><div class="card">
<div class="top"><div class="titles"><span class="title long">$1</span>
<span class="kind">selbri</span></div><button class="close">&times;</button></div>
<p class="key meaning">$1</p><p class="key none">empty</p>
<p class="meaning">$1 x1 goes to x2 from x3 by x4 using x5.</p>
<div class="parts"><p class="part"><b>kla</b> $1</p></div>
<table class="places"><caption class="heading">Places</caption><tbody>
<tr><th>x1</th><td class="name">goer</td><td class="filler"><button>$1</button></td></tr>
<tr><th>cus1</th><td class="name">destination</td><td class="none">empty</td></tr></tbody></table>
<div class="note"><p>$1</p><p>$1</p></div>
<ol><li><i class="sw"></i><span class="top"><span class="kind">sumti</span><q>$1</q>
<span class="en">argument</span></span><span class="sel">KOhA</span></li>
<li><i class="sw dotted"></i><span class="what">klama</span></li>
<li><i class="sw dotted"></i><span class="top"><b>cu</b><span class="sel">CU</span></span></li></ol>
<ol class="plain"><li><button>klama do</button></li></ol>
<div class="path"><button>klama</button></div>
<div class="waited"><b class="heading">Expected</b><p>$1</p></div>
<details class="entry" open><summary>jbovlaste</summary><p class="credit">$1</p></details>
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

proc linesAt(frame: JsObject, selector: cstring): seq[JsObject] {.importjs: """(function(frame,
    selector) {
  var range = frame.contentDocument.createRange();
  range.selectNodeContents(frame.contentDocument.querySelector(selector));
  return Array.from(range.getClientRects());
})(#, #)""".}
  ## le korbi be ro linji be le lerpoi pe le pamoi dacti poi `selector` cu cuxna ke'a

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


proc panelOver(frame: JsObject): int {.importjs: """(function(frame) {
  var page = frame.contentDocument, box = page.getElementById('side').getBoundingClientRect();
  var panel = page.querySelector('.frames'), rect = panel.getBoundingClientRect(), count = 0;
  for (var y = rect.top + 3; y < rect.bottom; y += 6)
    for (var x = Math.max(rect.left, box.left) + 3; x < rect.right; x += 6)
      count += panel.contains(page.elementFromPoint(x, y));
  return count;
})(#)""".}
  ## lo te kancu be lo stuzi be le mlana be'o poi le vreji be lo temci cu gapru ke'a


proc hiddenAt(frame: JsObject, selector: cstring): seq[cstring] {.importjs: """((
    frame, selector) => {
  var page = frame.contentDocument;
  return Array.from(page.querySelectorAll(selector)).filter(node => {
    var box = node.getBoundingClientRect();
    return ![box.left + 3, box.right - 3].every(x =>
      node.contains(page.elementFromPoint(x, (box.top + box.bottom) / 2)));
  }).map(node => node.textContent);
})(#, #)""".}
  ## ro dacti poi pa drata dacti cu gapru le zunle .a le pritu be ke'a


proc lostAt(frame: JsObject): seq[cstring] {.importjs: """(function(frame) {
  var page = frame.contentDocument, card = page.querySelector('.card'), lost = [];
  var names = new Set(Array.from(card.querySelectorAll('*')).flatMap(n => [...n.classList]));
  var wants = {'color': 'rgb(1, 2, 3)', 'font-size': '7px', 'padding-top': '3px',
    'margin-top': '5px', 'font-weight': '300', 'text-align': 'right'};
  var sheet = page.createElement('style');
  page.head.append(sheet);
  for (var name of names) {
    sheet.textContent = '.' + name + '{' +
      Object.entries(wants).map(([key, value]) => key + ':' + value).join(';') + '}';
    for (var node of card.querySelectorAll('.' + name)) {
      var style = frame.contentWindow.getComputedStyle(node);
      for (var key in wants)
        if (style.getPropertyValue(key) !== wants[key]) lost.push('.' + name + ' ' + key);
    }
  }
  sheet.remove();
  return lost;
})(#)""".}
  ## ro klesi be le karda be'o poi pa javni pe le papri na jinga ne'i ke'a
  ##   .i le javni cu cmene pa klesi po'o gi'e bavla'i ro javni pe ro papri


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

proc granted(frame: JsObject, media: cstring) {.importjs: """((frame, media) => {
  var walk = rules => Array.from(rules).forEach(rule => {
    if (rule.media && rule.media.mediaText.includes(media)) rule.media.mediaText = 'all';
    if (rule.cssRules) walk(rule.cssRules);
  });
  walk(frame.contentDocument.styleSheets[0].cssRules);
})(#, #)""".}
  ## ro javni poi cpedu `media` cu se pilno
  ##   .i mupli fa lo nu le prenu cu cpedu lo nu no da muvdu .a lo nu ri pilno le degji

proc slidAt(frame: JsObject): float {.importjs: """(function(frame) {
  var side = frame.contentDocument.getElementById('side');
  side.style.animation = 'slid 1s linear paused';
  var left = side.getBoundingClientRect().left;
  side.style.animation = '';
  return left;
})(#)""".}
  ## le zunle korbi be le mlana ca le krasi be lo nu ri cliva le korbi be le papri

proc recorded(frame: JsObject) {.importjs: """(function(frame) {
  var page = frame.contentDocument, add = page.addEventListener;
  page.heard = [];
  page.addEventListener = function(name, handler, options) {
    page.heard.push(name + ' ' + !!options.passive);
    return add.call(this, name, handler, options);
  };
})(#)""".}
  ## morji lo cmene be ro nu fasnu poi ca'o se ganse

proc heard(frame: JsObject): cstring {.importjs: "(#.contentDocument.heard.join(', '))".}
  ## le se morji be `recorded`

proc unanchored(frame: JsObject) {.importjs:
  "(#.contentDocument.head.insertAdjacentHTML('beforeend', " &
  "'<style>html { overflow-anchor: none; }</style>'))".}
  ## pa samtci ka'e jgari no stuzi ta'i vo'a
  ##   .i `Chromium` cu jgari le stuzi be pa linji

proc roomAt(frame: JsObject): cstring {.importjs:
  "(#.contentDocument.querySelector('.page').style.minHeight)".}
  ## le ni clani poi `toggleSide` cu ciska ke'a .a le kunti lerpoi

proc observed(frame: JsObject) {.importjs: """(function(frame) {
  var view = frame.contentWindow, Observer = view.ResizeObserver;
  view.observed = 0;
  view.ResizeObserver = function(handler) { view.observed++; return new Observer(handler); };
})(#)""".}
  ## kancu lo nu le samtci co'a merli pa dacti

proc countObserved(frame: JsObject): int {.importjs: "(#.contentWindow.observed)".}
  ## le se kancu be `observed`

proc unbarred(frame: JsObject) {.importjs: "#.contentDocument.querySelector('.bar').remove()".}
  ## pa papri ka'e ponse no gapru linji

proc wordSeen(frame: JsObject, top: float): JsObject {.importjs: """((frame, top) =>
  Array.from(frame.contentDocument.querySelectorAll('.word')).find(
    node => node.getBoundingClientRect().top >= top))(#, #)""".}
  ## le pamoi valsi poi cnita `top` ne'i le se viska

proc wordAt(frame: JsObject, k: int): JsObject {.importjs:
  "(#.contentDocument.querySelectorAll('.word')[#])".}
  ## pa valsi ta'i le namcu be ri

proc placeCounted(frame: JsObject): JsObject {.importjs: """(frame => {
  var node = frame.contentDocument.createElement('span');
  node.reads = 0;
  node.getBoundingClientRect = function() { this.reads++; return {top: """ & $TOP_COUNTED & """}; };
  return frame.contentDocument.body.appendChild(node);
})(#)""".}
  ## pa jitfa dacti poi kancu ro nu tcidu le stuzi be ke'a

proc placeGone(frame: JsObject): JsObject {.importjs: "#.contentDocument.createElement('span')".}
  ## pa dacti poi le papri na vasru ke'a mu'u pa valsi poi se vimcu

proc topAt(node: JsObject): float {.importjs: "(#.getBoundingClientRect().top)".}
  ## le stuzi be pa dacti ne'i le se viska

proc lastAt(frame: JsObject): JsObject {.importjs:
  "#.contentDocument.querySelector('.word:last-child')".}
  ## le romoi valsi

proc rowsAdded(frame: JsObject, count: int) {.importjs: """((frame, count) => {
  var tools = frame.contentDocument.querySelector('.tools');
  tools.querySelectorAll('.chip + .chip').forEach(node => node.remove());
  for (var k = 0; k < count; k++) tools.insertAdjacentHTML('beforeend',
    '<button class="chip">lo clani notci pe le papri</button>');
})(#, #)""".}
  ## jmina so'o clani batke le linji poi gapru
  ##   .i ki'u bo le linji cu se katna ta'i so'o linji

proc painted(frame: JsObject): Future[void] {.importjs: """(frame => new Promise(done =>
  frame.contentWindow.requestAnimationFrame(() => frame.contentWindow.setTimeout(done, 0))))(#)""".}
  ## denpa lo nu le skami cu pixra pa papri

proc revealed(frame: JsObject, k: int) {.importjs: """((frame, k) => {
  frame.contentWindow.scrollTo(0, frame.contentDocument.documentElement.scrollHeight);
  frame.contentDocument.querySelectorAll('.word')[k].scrollIntoView({block: 'start'});
})(#, #)""".}
  ## muvdu le papri pa valsi ta'i lo nu le samtci cu muvdu le papri pa jitro poi se cuxna

proc hasClass(frame: JsObject, name: cstring): bool {.importjs:
  "(#.contentDocument.querySelector('.page').classList.contains(#))".}
  ## jdice lo du'u xu kau le papri cu ponse pa klesi


proc toRect(rect: JsObject): Rect =
  ## le korbi ta'i `Nim`
  Rect(left: rect.left.to(float), top: rect.top.to(float), right: rect.right.to(float),
    bottom: rect.bottom.to(float))


proc footBar(frame: JsObject): float = frame.rectAt(".bar").toRect.bottom
  ## le stuzi be le dizlo be le gapru linji ne'i le se viska


func isApart(a, b: Rect): bool =
  ## lo du'u no pagbu be `a` cu cpana pa pagbu be `b`
  a.right <= b.left + SLACK or b.right <= a.left + SLACK or a.bottom <= b.top + SLACK or
    b.bottom <= a.top + SLACK


func toFree(top, low, foot: float, height: int): float =
  ## le stuzi be pa valsi ba lo nu le gapru linji cu cenba
  ##   .i `low` .e `foot` cu du le dizlo be le linji pu je ba le nu cenba
  ##   .i pa linji poi gapru le mulno canko cu mipri ro valsi
  let free = foot + 28  # `GAP_BAR`
  if foot > low and top < foot and free < float(height): free else: top


func isShown(rect: Rect): bool = rect.right > rect.left and rect.bottom > rect.top
  ## lo du'u pa dacti cu se pixra


func toHtml(count = COUNT_WORDS): string =
  ## pa papri poi vasru le linji poi gapru .e pa selci'a .e le mlana .e le vreji be lo temci
  ##   .i `count` cu du le te kancu be le valsi pe le selci'a
  let style = STYLE_SHARED & STYLE_SIDE
  # le cipra cu merli no lertai
  #   .i se ki'u bo le papri cu cpedu no lertai
  result = "<!doctype html><html><head><meta charset=\"utf-8\"><style>" &
    style[style.find(":root {") .. ^1] & STYLE_PAGE & "</style></head>" &
    "<body><main class=\"page\"><header class=\"bar\"><div><nav class=\"place\">" &
    "<a href=\"#\">Delegations</a> › <a href=\"#\">Bangu</a></nav>" &
    "<h1 class=\"brand\">cipra</h1></div><div class=\"tools\">" &
    "<button class=\"find\">Find</button><button class=\"chip\">Menu</button></div></header>" &
    "<div class=\"work\">" &
    "<p class=\"text\">"
  for k in 0..<count: result.add "<span class=\"word\">klama</span> "
  result.add "</p><p class=\"start\">Select a word<span class=\"hint\"> with Enter</span>.</p>" &
    "</div>" & CARD % WORD_LONG &
    "<aside class=\"frames\">Speed</aside></main></body></html>"


func toClasses(lines: Lines): cstring =
  ## ro klesi be le papri ca lo nu da se cuxna
  case lines
  of Lines.Wrap: "page met sided cut"
  of Lines.Behind: "page met sided"


func footAt(height: int): float = (1 - SHARE_KEYBOARD_SHOWN) * float(height) - TOP_KEYBOARD
  ## le ni pa jbobatke cu gapru le dizlo be pa canko


iterator frames(count = COUNT_WORDS): tuple[frame: JsObject, width, height: int] =
  ## pa mupli papri ne'i ro canko
  let html = cstring(toHtml(count))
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
    for frame, _, height in frames():
      for classes in ["page met", "page"]:
        checkpoint classes
        frame.classed(cstring(classes))
        check not frame.rectAt("#side").toRect.isShown
      let start = frame.rectAt(".start").toRect
      check start.isShown and start.bottom <= float(height) + SLACK  # `sticky`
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
        check frame.styleAt("#side", "border-left-width") == cstring("1px")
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
      check frame.slidAt >= frame.rectAt(".page").toRect.right - SLACK  # `@keyframes`
      frame.granted("prefers-reduced-motion: reduce")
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
      frame.recorded
      fitSide(frame.sideAt)
      # le samtci na denpa lo nu muvdu le papri
      check "touchmove true" in $frame.heard  # `passive`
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
      tapped(5 + 2, 20)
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
      # le linji na muvdu fi le pamoi
      #   .i se ki'u bo le mlana cu gapru so'o valsi
      frame.classed(Lines.Behind.toClasses)
      (count_moved, count_covered) = (0, 0)
      let
        cover = frame.rectAt("#side").toRect
        words = frame.rectsAt(".word")
        sunk = words[0].toRect.top - free[0].toRect.top  # le gapru linji pe pa fonxa cu katna
      check cover == side
      for k, rect in words:
        let (a, b) = (rect.toRect, free[k].toRect)
        count_moved += ord(a.left != b.left or a.right != b.right or a.top != b.top + sunk)
        count_covered += ord(not a.isApart(cover))
      check count_moved == 0 and count_covered > 0
      check frame.wordsOver == 0  # `z-index`
      check frame.styleAt("#side", "background-color") == cstring("rgb(255, 255, 255)")


  test "Bar gives way beside the sidebar, and wraps before the sidebar covers a part of it":
    for frame, width, _ in frames():
      let gap = if width <= 480: 8.0 else: 16.0  # pa fonxa cu ponse lo cmalu canlu
      for (classes, is_wide) in [
        ($Lines.Wrap.toClasses, false), ("page met sided structured cut deep", true),
      ]:
        checkpoint classes
        frame.classed(Lines.Behind.toClasses)
        let slim = frame.rectAt("#side").toRect
        frame.classed(cstring(classes))
        let side = frame.rectAt("#side").toRect
        check if is_wide: side.left <= slim.left else: side == slim
        check frame.hiddenAt(".bar a, .bar button").len == 0  # `flex-wrap`
        let padding = ($frame.styleAt(".bar", "padding-right")).strip(chars = {'p', 'x'}).parseFloat
        check abs(padding - (side.right - side.left + gap)) <= SLACK
        for rect in frame.rectsAt(".bar a, .bar button"):
          check rect.toRect.right <= side.left - gap + SLACK
        # le selci'a cu pilno le mulno canlu poi zunle le mlana
        check abs(frame.rectAt(".text").toRect.right - (side.left - 20)) <= SLACK  # `.deep`


  test "Sidebar shows at once, the lines wrap one frame later, and the word being read stays":
    for is_anchored in [true, false]:
      for frame, _, height in frames():
        checkpoint $is_anchored
        if not is_anchored: frame.unanchored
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
        check abs(place.topAt - top) <= 1  # le gapru linji ka'e cenba
        check frame.settled == 0 and not frame.hasClass("cut")  # `framed`
        check frame.settled == 1 and frame.hasClass("cut")  # `later`
        check abs(place.topAt - top) <= 1  # `held`
        check frame.contentWindow.scrollY.to(float) > share + 1  # pa linji poi gapru cu se katna
        page.toggleSide(is_shown = false, place = place)
        check not frame.hasClass("sided") and frame.hasClass("cut")
        for _ in 1 .. 2: discard frame.settled
        check not frame.hasClass("cut")
        # ro pagbu be pa pixra dacti cu jmina sei da'i le re nu muvdu na simxu lo ka xruti
        check place.topAt == top and frame.contentWindow.scrollY.to(float) == share  # `owed`

        # pa dacti poi na se viska cu jgari no da
        #   .i pa kunti ji'a cu go'i
        for other in [frame.wordAt(COUNT_WORDS div 10), frame.wordAt(COUNT_WORDS - 1), nil]:
          check other.isNil or other.topAt notin 0.0 .. float(height)
          let at = frame.contentWindow.scrollY.to(float)
          page.toggleSide(is_shown = true, place = other)
          for _ in 1 .. 2: discard frame.settled
          check frame.hasClass("cut")
          if not is_anchored: check frame.contentWindow.scrollY.to(float) == at  # `held`
          page.toggleSide(is_shown = false, place = other)
          for _ in 1 .. 2: discard frame.settled

        # pa nu barda pixra cu cmalu gau `innerHeight` ne'i `iOS`
        for (from_top, is_behind) in [(60.0, false), (0.7 * float(height), false), (60.0, true)]:
          checkpoint $(from_top, is_behind)
          frame.lowered(0, float(height) / 2, 2.0)
          let
            (read, low) = (frame.wordSeen(from_top), frame.footBar)
            at = read.topAt
          page.toggleSide(is_shown = true, is_behind = is_behind, place = read)
          for _ in 1 .. 2: discard frame.settled
          check abs(read.topAt - at.toFree(low, frame.footBar, height)) <= 1  # `heightClient`
          page.toggleSide(is_shown = false, place = read)
          for _ in 1 .. 2: discard frame.settled


  test "Bar that grows as the sidebar opens hides no part of the word that a person just chose":
    var count_hidden = 0
    for frame, width, height in frames():
      frame.queued
      for count in 0 .. COUNT_CHIPS:
        frame.classed("page met")
        frame.rowsAdded(count)
        discard frame.scrolled(0.5)
        let (page, low) = (frame.pageAt, frame.footBar)
        for from_top in [low - 20, low, low + 40, float(height) / 2]:
          checkpoint $(width, count, from_top)
          let
            place = frame.wordSeen(from_top)
            top = place.topAt
          var wanted = top
          for is_shown in [true, false]:
            page.toggleSide(is_shown = is_shown, place = place)
            if is_shown:
              wanted = top.toFree(low, frame.footBar, height)
              count_hidden += ord(wanted != top)
            check abs(place.topAt - wanted) <= 1  # `held`
            for _ in 1 .. 2: discard frame.settled
            check abs(place.topAt - wanted) <= 1  # `held`
    check count_hidden > SIZES.len  # `Article IX.3`


  test "Bar hides no button of its own, so such a press moves the page by the move of the button":
    for frame, _, _ in frames():
      frame.unanchored
      frame.queued
      frame.classed("page met")
      frame.rowsAdded(COUNT_CHIPS)
      discard frame.scrolled(0.5)
      let button = frame.contentDocument.querySelector(cstring(".find"))
      for is_shown in [true, false]:
        checkpoint $is_shown
        let (at, top) = (frame.contentWindow.scrollY.to(float), button.topAt)
        frame.pageAt.toggleSide(is_shown = is_shown, place = button)
        for _ in 1 .. 2: discard frame.settled
        check abs(frame.contentWindow.scrollY.to(float) - at - button.topAt + top) <= 1  # `hasPart`


  test "Press inside the sidebar scrolls nothing where the page no longer holds the pressed word":
    var count_grown = 0
    for frame, _, _ in frames():
      frame.unanchored
      frame.queued
      for count in 0 .. COUNT_CHIPS:
        checkpoint $count
        frame.classed("page met")
        frame.rowsAdded(count)
        frame.pageAt.toggleSide(is_shown = true, is_behind = true, place = frame.placeGone)
        for _ in 1 .. 2: discard frame.settled
        discard frame.scrolled(0.5)
        let
          (at, low) = (frame.contentWindow.scrollY.to(float), frame.footBar)
          button = frame.contentDocument.querySelector(cstring(".close"))
        check button.topAt < low
        for (is_shown, is_wide) in [(true, true), (false, true)]:
          frame.pageAt.toggleSide(
            is_shown = is_shown, is_behind = true, is_wide = is_wide, place = button
          )
          for _ in 1 .. 2: discard frame.settled
          if is_shown: count_grown += ord(frame.footBar > low)
          check frame.contentWindow.scrollY.to(float) == at  # `toKnown`
    check count_grown > 0  # `Article IX.3`


  test "Press inside the sidebar holds the word that was pressed in the text before it":
    # le romoi valsi be pa papri cu nitcu lo kunti stuzi
    #   .i pa batke pe le mlana cu ganlo ja ganra gasnu ri
    for (count, is_foot) in [(COUNT_SHORT, false), (COUNT_WORDS, true)]:
      for frame, width, _ in frames(count):
        frame.unanchored
        for (is_shown, is_wide, is_behind) in [
          (true, true, false), (false, false, false), (true, true, true), (false, true, true),
        ]:
          checkpoint $(width, count, is_shown, is_wide, is_behind)
          frame.queued
          frame.classed("page")
          discard frame.scrolled(float(ord(is_foot)))
          let
            (page, place) = (frame.pageAt, frame.lastAt)
            button = frame.contentDocument.querySelector(cstring(".close"))
          page.toggleSide(is_shown = true, is_behind = is_behind, place = place)
          for _ in 1 .. 2: discard frame.settled
          let top = place.topAt
          page.toggleSide(
            is_shown = is_shown, is_behind = is_behind, is_wide = is_wide, place = button
          )
          check abs(place.topAt - top) <= 1  # `toKnown`
          for _ in 1 .. 2: discard frame.settled
          check abs(place.topAt - top) <= 1  # `toKnown`


  test "Word being read stays on a page too short to scroll, and at the foot of a long one":
    var count_moved, count_stretched = 0
    for (count, is_foot) in [(COUNT_SHORT, false), (COUNT_WORDS, true)]:
      for frame, width, height in frames(count):
        checkpoint $(width, count)
        frame.queued
        frame.classed("page")
        if is_foot: discard frame.scrolled(1)
        let
          (page, place) = (frame.pageAt, frame.lastAt)
          (top, at) = (place.topAt, frame.contentWindow.scrollY.to(float))
          whole = frame.rectAt(".page").toRect
        check top in 0.0 .. float(height)
        check is_foot == (whole.bottom - whole.top > 2 * float(height))
        for is_shown in [true, false]:
          checkpoint $is_shown
          page.toggleSide(is_shown = is_shown, place = place)
          check frame.hasClass("met")
          check abs(place.topAt - top) <= 1  # `moved`
          for _ in 1 .. 2: discard frame.settled
          check frame.hasClass("cut") == is_shown
          check abs(place.topAt - top) <= 1  # `moved`
          # le prenu na ka'e muvdu le papri fi pa kunti stuzi poi no selci'a cu zvati ke'a
          if frame.roomAt != cstring(""):
            check abs(frame.rectAt(".page").toRect.bottom - float(height)) <= 1  # `stretch`
          if is_shown and frame.contentWindow.scrollY.to(float) > at + 1: inc count_moved
        # no kunti stuzi cu stali va'o lo nu le selci'a cu xruti le tordu tarmi
        if not is_foot:
          check frame.rectAt(".page").toRect == whole  # `settle`
          page.toggleSide(is_shown = true, place = place)
          for _ in 1 .. 2: discard frame.settled
        frame.sized(width, 2 * height)
        let tall = frame.rectAt(".page").toRect
        check tall.bottom - tall.top >= float(2 * height)  # `100vh`
        if not is_foot: count_stretched += ord(frame.roomAt != cstring(""))
        # le tricu cu cusku no da fi lo nu cuxna pa valsi
        frame.classed("page")
        for (is_shown, is_wide, is_met) in [
          (true, true, false), (true, false, true), (true, true, true), (false, false, true),
        ]:
          checkpoint $(is_shown, is_wide)
          page.toggleSide(is_shown = is_shown, is_wide = is_wide)
          check frame.hasClass("met") == is_met
    check count_moved >= SIZES.len  # `Article IX.3`
    check count_stretched > 0  # `Article IX.3`


  test "Empty room leaves the page once nothing holds it, and once the window gets another width":
    for frame, width, height in frames():
      frame.queued
      frame.classed("page met")
      let (page, whole) = (frame.pageAt, frame.rectAt(".page").toRect)
      proc changed(is_shown: bool, place: JsObject) =
        ## kalri ja ganlo le mlana gi'e denpa lo nu ro linji cu se katna
        page.toggleSide(is_shown = is_shown, place = place)
        for _ in 1 .. 2: discard frame.settled
      proc roomed(): cstring =
        ## jmina pa kunti stuzi ta'i lo nu ganlo le mlana bu'u le fanmo be le selci'a
        ##   .i ro linji poi cnita le se danre cu tordu binxo
        changed(true, nil)
        discard frame.scrolled(1)
        changed(false, frame.wordSeen(GAP_LEAST))
        result = frame.roomAt
        check result != cstring("")  # `Article IX.3`
      # pa selci'a poi clani cu cpacu no kunti stuzi
      discard frame.scrolled(0.5)
      for is_shown in [true, false]:
        changed(is_shown, frame.wordSeen(height / 3))
        check frame.roomAt == cstring("")  # `lacking`
      # le se danre ka'e cliva le se viska .a le papri
      for is_lost in [false, true]:
        checkpoint $is_lost
        discard roomed()
        discard frame.scrolled(0)
        for is_shown in [true, false]:
          changed(is_shown, if is_lost: nil else: frame.lastAt)
          check frame.roomAt == cstring("")  # `settle`
        let now = frame.rectAt(".page").toRect
        check now.bottom - now.top == whole.bottom - whole.top
      # pa cnino ni ganra cu galfi le ni clani be le selci'a
      #   .i pa fonxa ka'e galfi le ni clani po'o ca lo nu le prenu cu muvdu le papri
      let room = roomed()
      frame.sized(width, height - 50)
      check frame.roomAt == room
      frame.sized(width + 200, height)
      check frame.roomAt == cstring("")  # `watchWidth`


  test "Page without a bar opens its sidebar too, and a bar is measured by one observer":
    for frame, _, _ in frames(COUNT_SHORT):
      for has_bar in [true, false]:
        checkpoint $has_bar
        frame.queued
        frame.observed
        frame.classed("page")
        let page = frame.pageAt
        if not has_bar:
          frame.unbarred
          page.sideRequests = jsUndefined
        for is_shown in [true, false, true]:
          page.toggleSide(is_shown = is_shown, is_behind = true, place = frame.lastAt)
          for _ in 1 .. 2: discard frame.settled
          check frame.hasClass("sided") == is_shown and frame.hasClass("met")  # `is_behind`
        check frame.countObserved == ord(has_bar)  # `watchBar`


  test "Bar that stays costs no read of the layout, and a bar that grows costs one or two":
    var count_stays, count_grown = 0
    for frame, _, height in frames(COUNT_SHORT):
      for count in 0 .. COUNT_CHIPS:
        checkpoint $count
        frame.classed("page met")
        frame.rowsAdded(count)
        let (counted, low) = (frame.placeCounted, frame.footBar)
        frame.pageAt.toggleSide(is_shown = true, is_behind = true, place = counted)
        let
          is_grown = frame.footBar > low
          is_hidden = TOP_COUNTED.toFree(low, frame.footBar, height) != TOP_COUNTED
        check counted.reads.to(int) == 2 + ord(is_grown) + ord(is_hidden)  # `held`
        if is_grown: inc count_grown else: inc count_stays
    check count_stays > 0 and count_grown > 0  # `Article IX.3`


  test "Last request alone wraps the lines, and a page that asks for what it has reads no layout":
    for frame, _, _ in frames():
      frame.queued
      frame.classed("page met")
      frame.unbarred  # pa linji poi cenba cu jmina pa nu tcidu
      let (page, counted) = (frame.pageAt, frame.placeCounted)
      proc readsAfter(count: int) =
        ## cipra lo te kancu be lo nu tcidu le stuzi pu je ba lo nu ro denpa cu gunka
        check counted.reads.to(int) == count
        for _ in 1 .. 2: discard frame.settled
        check counted.reads.to(int) == count
        counted.reads = 0
      # no linji cu se katna va'o lo nu le mlana co'a kalri gi'e co'a ganlo ze'a pa pixra
      page.toggleSide(is_shown = true, place = counted)
      page.toggleSide(is_shown = false, place = counted)
      readsAfter(4)  # `requests`
      check not frame.hasClass("sided") and not frame.hasClass("cut")
      page.toggleSide(is_shown = true, place = counted)
      page.toggleSide(is_shown = true, is_behind = true, place = counted)
      readsAfter(2)  # `requests`
      check frame.hasClass("sided") and not frame.hasClass("cut")
      page.toggleSide(is_shown = true, is_behind = true, place = counted)
      readsAfter(0)  # `classed`
      # pa mlana poi vasru pa tricu cu ganra zmadu
      let slim = frame.rectAt("#side").toRect
      page.toggleSide(is_shown = true, is_wide = true, place = counted)
      check frame.hasClass("structured") and not frame.hasClass("deep")
      check frame.rectAt("#side").toRect.left <= slim.left
      for _ in 1 .. 2: discard frame.settled
      check frame.hasClass("cut") and frame.hasClass("deep")
      page.toggleSide(is_shown = true, is_behind = true, is_wide = true)
      for _ in 1 .. 2: discard frame.settled
      check frame.hasClass("structured")
      for name in [cstring("cut"), "deep"]: check not frame.hasClass(name)
      page.toggleSide(is_shown = true, is_wide = true)
      for _ in 1 .. 2: discard frame.settled
      page.toggleSide(is_shown = false, is_wide = true)
      for _ in 1 .. 2: discard frame.settled
      for name in [cstring("sided"), "structured", "cut", "deep"]: check not frame.hasClass(name)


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


  test "Number of a place stays whole, and each row of a list starts where its words are read":
    for frame, _, _ in frames():
      frame.classed(Lines.Wrap.toClasses)
      for row in [cstring("tr:first-child"), "tr:last-child"]:
        checkpoint $row
        check frame.linesAt(row & " th").len == 1  # `nowrap`
      # le cmene be pa stuzi cu zvati le pamoi linji be le valsi pe ri
      let
        name = frame.linesAt(".name")[0].toRect
        filler = frame.linesAt(".filler button")[0].toRect
      if filler.left >= name.right - SLACK:
        check abs(name.bottom - filler.bottom) <= SLACK  # `display: block`
      # ro valsi be pa linji be le liste cu jibni
      let (word, class) = (frame.rectAt("li .top b").toRect, frame.rectAt("li .top .sel").toRect)
      check class.left - word.right <= GAP_LIST + SLACK  # `flex-start`


  test "Each rule of the page that names one class wins over the shared rules of the card":
    for frame, _, _ in frames():
      frame.classed(Lines.Wrap.toClasses)
      for classes in [cstring("card"), "card problem"]:
        checkpoint $classes
        frame.contentDocument.querySelector(cstring(".card")).className = classes
        for name in frame.lostAt:  # `:where`
          checkpoint $name
          check false
      # pa srera cu ponse pa skari
      check frame.styleAt(".title", "color") == frame.styleAt(".danger", "background-color")
      frame.contentDocument.querySelector(cstring(".card")).className = cstring("card")
      check frame.styleAt(".title", "color") == frame.styleAt(".text", "color")


  test "Card can be closed and scrolled, and a list of the page keeps its own form":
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
      # le papri na muvdu va'o lo nu le karda cu klama le fanmo be vo'a
      check frame.styleAt(if width <= 760: "#side" else: "#side-body", "overscroll-behavior-y") ==
        cstring("contain")
      # `.key` cu jinga `.meaning`
      check frame.styleAt(".key", "font-size") ==
        cstring(if side.right - side.left <= 300: "17px" else: "19px")
      # pa liste pe pa papri cu na porsi ta'i le liste be lo linji
      check frame.styleAt(".plain li", "display") == cstring("list-item")
      # pa fonxa na ponse pa batke be fi lo lerfu
      for selector in [cstring(".start .hint"), ".card kbd"]:
        frame.classed("page")
        check frame.styleAt(selector, "display") != cstring("none")
      frame.granted("pointer: coarse")
      for selector in [cstring(".start .hint"), ".card kbd"]:
        check frame.styleAt(selector, "display") == cstring("none")


  test "Panel of times stands beside the sidebar where the window has the room, and else behind it":
    for frame, width, _ in frames():
      for classes in [$Lines.Wrap.toClasses, "page met sided structured cut deep"]:
        checkpoint classes
        frame.classed(cstring(classes))
        let (side, panel) = (frame.rectAt("#side").toRect, frame.rectAt(".frames").toRect)
        check panel.isShown and (side.isApart(panel) == (width > 760))
        if width > 760: check abs(panel.right - (side.left - 16)) <= SLACK
        else: check frame.panelOver == 0  # `z-index`


proc runPainted() {.async.} =
  ## cipra le gapru linji .e le stuzi be le se danre ba lo nu le skami cu pixra
  ##   .i ki'u bo le skami cu cusku le ni clani be le linji ca lo nu pixra po'o
  ##   .i ji'a `Chromium` cu muvdu le papri ta'i vo'a ca lo nu pixra po'o
  ##   .i ba bo benji lo famna'u pe le nu cipra
  var
    bars: seq[tuple[name: string, height, top, most: float, inner: cstring]]
    drifts: seq[tuple[name: string, drift: float]]
  for frame, width, height in frames(COUNT_WORDS):
    frame.classed("page")
    for (is_shown, count, is_low) in [
      (false, 0, false), (true, 0, false), (true, 2, false), (true, 5, false), (true, 5, true),
      (false, 0, false),
    ]:
      if is_shown: frame.pageAt.toggleSide(is_shown = true)
      else: frame.classed("page")
      frame.rowsAdded(count)
      frame.sized(width, if is_low: HEIGHT_LOW else: height)
      for _ in 1 .. 2: await frame.painted
      frame.revealed(COUNT_WORDS div 2)
      let
        bar = frame.rectAt(".bar").toRect
        top = frame.wordAt(COUNT_WORDS div 2).topAt
        most = 0.45 * float(if is_low: HEIGHT_LOW else: height)
      bars.add (
        $(width, is_shown, count, is_low), bar.bottom, top, most,
        frame.styleAt(".page", "--bar-room")
      )
  for (count, is_foot) in [(COUNT_SHORT, false), (COUNT_SHORT, true), (COUNT_WORDS, true)]:
    for frame, width, height in frames(count):
      frame.classed("page met")
      if is_foot: discard frame.scrolled(1)
      for _ in 1 .. 2: await frame.painted
      let
        place = (if is_foot: frame.lastAt else: frame.wordAt(0))
        first = place.topAt
      var wanted = first
      for k in 1 .. COUNT_CHANGES:
        # le prenu ka'e muvdu le papri ca lo nu le mlana cu kalri ja ganlo
        if k mod 3 == 0 and count == COUNT_WORDS:
          frame.contentWindow.scrollBy(0, 7)
          frame.contentWindow.scrollBy(0, -19)
          wanted = place.topAt
        let (is_shown, low) = (k mod 2 == 1, frame.footBar)
        frame.pageAt.toggleSide(is_shown = is_shown, place = place)
        for _ in 1 .. 2: await frame.painted
        # no papri ka'e muvdu le gapru be le krasi be vo'a
        if is_shown: wanted = wanted.toFree(low, frame.footBar, height)
        elif frame.contentWindow.scrollY.to(float) == 0: wanted = first
        drifts.add ($(width, count, is_foot, k), abs(place.topAt - wanted))

  suite "Internal: Bar above what the browser scrolls to":
    test "Word that the browser scrolls to stands below the bar, however many rows the bar has":
      var count_tall, count_low = 0
      for (name, height, top, most, inner) in bars:
        checkpoint $(name, height, top, most)
        let room = height + 28  # `GAP_BAR`
        check abs(top - min(room, most)) <= 1  # `45vh`
        check inner == cstring("72px")  # `inherits`
        count_tall += ord(height > 100 and room < most)
        count_low += ord(room > most)
      check count_tall > 0 and count_low > 0  # `Article IX.3`

  suite "Internal: Word that a person presses again and again":
    test "Word stays at its place, however often the sidebar opens and closes":
      for (name, drift) in drifts:
        checkpoint $(name, drift)
        check drift <= 1  # `anchored`
      check drifts.len == 3 * SIZES.len * COUNT_CHANGES  # `Article IX.3`

  # lo famna'u pe le nu cipra ba lo nu ro cipra cu selsku
  reportEnd(if countFailures() > 0: 1 else: 0)


discard runPainted()
