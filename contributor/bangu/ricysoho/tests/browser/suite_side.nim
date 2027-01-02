## cipra le mlana pe `STYLE_SIDE` ne'i lo samtci pe lo papri to `#1920` toi
##   .i ro mupli papri cu nenri pa `iframe`
##   .i ki'u bo le ni ganra .e le ni clani be pa `iframe` cu jdice ro javni be fi `CSS` pe lo canko
##   .i se ki'u bo pa nu cipra cu cipra ro ni ganra
##   .i no jbobatke pe pa fonxa cu zvati ti
##   .i se ki'u bo pa cipra cu punji `--view-top` .e `--view-foot`
##   .i pa drata cipra cu galfi `visualViewport` gi'e pilno `fitSide` to `sidebar.nim` toi
##   .i le skami cu cusku lo nu pa dacti cu cenba ca lo nu pixra po'o
##   .i se ki'u bo so'o cipra cu zvati `runPainted` gi'e denpa

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, strutils, unittest]

import ../../src/ricysoho/[sidebar, style]
import ./report


type
  Rect = object  ## le korbi be pa dacti ta'i `px`
    left, top, right, bottom: float

  Form {.pure.} = enum  ## le re tarmi be le mlana
    Strip, Tree


const  # lo stodi pe le cipra
  SIZES = [(320, 568), (390, 844), (760, 1024), (761, 1024), (1280, 800), (1920, 1080)]
    ## le ni ganra .e le ni clani be ro canko
    ##   .i li 760 .e li 761 cu korbi le javni pe pa cmalu canko
  SHARE_KEYBOARD_SHOWN = 0.55  ## le pagbu be le canko be'o poi pa jbobatke na gapru ke'a
  TOP_KEYBOARD = 40.0  ## le ni le se viska cu muvdu le dizlo va'o lo nu pa jbobatke cu kalri
  SLACK = 0.6  ## lo ni re korbi ka'e frica ki'u lo nu le skami cu jibgau `px`
  ROOM_BAR = 72.0  ## le stuzi poi le mlana cu stali pa linji be le gapru linji ke'a
  GAP_EDGE = 28.0  ## le ni le se danre cu darno le mlana .a le gapru linji to `sidebar.nim` toi
  GAP_LIST = 8.0  ## le ni re valsi pe pa linji be pa liste cu sepli to `.top` pe `style.nim` toi
  TOUCH_LEAST = 44.0  ## le ni pa batke pe pa fonxa cu clani
  STYLE_PAGE = ".work { padding: 28px 16px 30vh; } " &
    ".word:nth-child(3n) { position: relative; z-index: 1; } " &
    "* { animation-duration: 0s !important; }"
    ## lo javni pe pa papri poi bavla'i le tarmi be ro papri
    ##   .i so'i valsi cu ponse `z-index` ki'u lo nu lo cmene be lo linji cu go'i ne'i pa papri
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
  PLACE_COUNTED = (300.0, 320.0)
    ## le gapru .e le dizlo be le jitfa dacti poi kancu ro nu tcidu to `placeCounted` toi
  COUNT_CHIPS = 6  ## lo rairterkancu be lo batke poi se jmina le gapru linji
  INSETS = [("left", 59.0), ("right", 47.0), ("bottom", 21.0)]
    ## le ni pa fonxa cu katna le korbi ta'i `px`
    ##   .i ro namcu cu frica
    ##   .i ki'u bo da'i pa nu basti le zunle le pritu cu se mipri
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
<b class="heading parted">Parts</b>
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

proc pageAt(frame: JsObject): JsObject {.importjs: "#.contentDocument.querySelector('.page')".}
  ## le dacti poi ponse ro klesi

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

proc classed(frame: JsObject, form: Form) =
  ## punji ro klesi pe pa tarmi be le mlana
  frame.classed(case form
    of Form.Strip: cstring("page met sided")
    of Form.Tree: "page met sided structured cut deep")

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
  var page = frame.contentDocument, side = page.getElementById('side-body');
  var box = side.getBoundingClientRect(), text = page.querySelector('.text'), count = 0;
  for (var y = box.top + 13; y < box.bottom - 13; y += 6)
    for (var x = box.left + 13; x < box.right; x += 6)
      count += text.contains(page.elementFromPoint(x, y));
  return count;
})(#)""".}
  ## lo te kancu be lo stuzi be le mlana be'o poi pa dacti pe le selci'a cu gapru ke'a
  ##   .i le cukla kojna be le mlana na se kancu


proc panelOver(frame: JsObject): int {.importjs: """(function(frame) {
  var page = frame.contentDocument;
  var box = page.getElementById('side-body').getBoundingClientRect();
  var panel = page.querySelector('.frames'), rect = panel.getBoundingClientRect(), count = 0;
  for (var y = rect.top + 3; y < rect.bottom; y += 6)
    for (var x = Math.max(rect.left, box.left) + 3; y > box.top && x < rect.right; x += 6)
      count += panel.contains(page.elementFromPoint(x, y));
  return count;
})(#)""".}
  ## lo te kancu be lo stuzi be le mlana be'o poi le vreji be lo temci cu gapru ke'a


proc hitAt(frame: JsObject, x, y: float, selector: cstring): bool {.importjs: """((
    frame, x, y, selector) => {
  var node = frame.contentDocument.elementFromPoint(x, y);
  return !!node && !!node.closest(selector);
})(#, #, #, #)""".}
  ## jdice lo du'u xu kau pa nu samcu'a pa stuzi cu klama pa dacti poi `selector` cu cuxna ke'a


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

proc startAt(frame: JsObject, selector, name: cstring): JsObject {.importjs: """((
    frame, selector, name) => {
  var node = frame.contentDocument.querySelector(selector);
  node.style.setProperty('animation', name + ' 1s linear paused', 'important');
  var box = node.getBoundingClientRect();
  node.style.animation = '';
  return box;
})(#, #, #)""".}
  ## le korbi be pa dacti ca le krasi be lo nu ri cliva le korbi be le canko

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

proc roomAt(frame: JsObject): cstring {.importjs:
  "(#.contentDocument.documentElement.style.paddingBottom)".}
  ## le kunti stuzi poi zvati le fanmo be le papri .a le kunti lerpoi

proc observed(frame: JsObject) {.importjs: """(function(frame) {
  var view = frame.contentWindow, Observer = view.ResizeObserver;
  view.observed = 0;
  view.ResizeObserver = function(handler) {
    var observer = new Observer(handler), observe = observer.observe;
    observer.observe = function(node) { view.observed++; return observe.call(this, node); };
    return observer;
  };
})(#)""".}
  ## kancu ro dacti poi le samtci co'a merli ke'a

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
  node.getBoundingClientRect = function() {
    this.reads++;
    return {top: """ & $PLACE_COUNTED[0] & """, bottom: """ & $PLACE_COUNTED[1] & """};
  };
  return frame.contentDocument.body.appendChild(node);
})(#)""".}
  ## pa jitfa dacti poi kancu ro nu tcidu le stuzi be ke'a

proc placeGone(frame: JsObject): JsObject {.importjs: "#.contentDocument.createElement('span')".}
  ## pa dacti poi le papri na vasru ke'a mu'u pa valsi poi se vimcu

proc topAt(node: JsObject): float {.importjs: "(#.getBoundingClientRect().top)".}
  ## le stuzi be pa dacti ne'i le se viska

proc footAt(node: JsObject): float {.importjs: "(#.getBoundingClientRect().bottom)".}
  ## le dizlo be pa dacti ne'i le se viska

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

proc revealed(frame: JsObject, k: int, block_wanted = cstring("start")) {.importjs: """((
    frame, k, block) => {
  var root = frame.contentDocument.documentElement;
  frame.contentWindow.scrollTo(0, block === 'start' ? root.scrollHeight : 0);
  frame.contentDocument.querySelectorAll('.word')[k].scrollIntoView({block: block});
})(#, #, #)""".}
  ## muvdu le papri pa valsi ta'i lo nu le samtci cu muvdu le papri pa jitro poi se cuxna
  ##   .i `block_wanted` cu cuxna le gapru .a le dizlo

proc cardCut(frame: JsObject, is_cut: bool) {.importjs: """((frame, is_cut) => {
  frame.contentDocument.querySelectorAll('.card > :not(.top)').forEach(
    node => { node.hidden = is_cut; });
})(#, #)""".}
  ## mipri ja jarco ro pagbu be le karda be'o poi na cmene
  ##   .i se ki'u bo le karda cu tordu ja clani

proc worded(frame: JsObject, selector: cstring, count: int) {.importjs: """((
    frame, selector, count) => {
  frame.contentDocument.querySelectorAll(selector).forEach(
    node => { node.textContent = 'klama '.repeat(count); });
})(#, #, #)""".}
  ## punji so'i valsi ro dacti poi `selector` cu cuxna ke'a

proc fieldAdded(frame: JsObject, top: float): JsObject {.importjs: """((frame, top) => {
  var page = frame.contentDocument, field = page.createElement('input');
  field.style.cssText = 'position:absolute;left:16px;height:24px;top:' +
    (frame.contentWindow.scrollY + top) + 'px';
  page.querySelector('.work').append(field);
  return field;
})(#, #)""".}
  ## jmina pa dacti poi le prenu ka'e ciska ne'i ke'a gi'e zvati `top` ne'i le se viska

proc typedAt(field: JsObject) {.importjs: "#.focus({preventScroll: true})".}
  ## le prenu co'a ciska ne'i `field`
  ##   .i le samtci na muvdu le papri ta'i vo'a

proc cardAdded(frame: JsObject): JsObject {.importjs: """(frame => {
  var card = frame.contentDocument.querySelector('.card'), other = card.cloneNode(true);
  card.after(other);
  return other;
})(#)""".}
  ## jmina le remoi karda le mlana

proc inputAdded(frame: JsObject): JsObject {.importjs: """(frame => {
  var field = frame.contentDocument.createElement('input');
  frame.contentDocument.querySelector('.titles').append(field);
  return field;
})(#)""".}
  ## jmina pa dacti poi le prenu ka'e ciska ne'i ke'a le mlana

proc wordsAdded(frame: JsObject, count: int) {.importjs: """((frame, count) => {
  frame.contentDocument.querySelector('.text').insertAdjacentHTML('beforeend',
    '<span class="word">klama</span> '.repeat(count));
})(#, #)""".}
  ## jmina so'i valsi le fanmo be le selci'a

proc hasClass(frame: JsObject, name: cstring): bool {.importjs:
  "(#.contentDocument.querySelector('.page').classList.contains(#))".}
  ## jdice lo du'u xu kau le papri cu ponse pa klesi


proc roomNow(frame: JsObject): float =
  ## le ni clani be le kunti stuzi
  let text = $frame.roomAt
  if text == "": 0.0 else: text.strip(chars = {'p', 'x'}).parseFloat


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


proc bodyAt(frame: JsObject): Rect = frame.rectAt("#side-body").toRect
  ## le korbi be le pagbu be le mlana be'o poi le prenu cu viska ke'a
  ##   .i `.side` cu du le mulno canko gi'e na se viska


proc scrollAt(frame: JsObject): float = frame.contentWindow.scrollY.to(float)
  ## le stuzi be le papri


proc toggled(frame: JsObject, is_shown: bool, place: JsObject = nil) =
  ## kalri ja ganlo le mlana ta'i pa papri
  frame.pageAt.toggleSide(is_shown, place)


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
    "<aside class=\"frames\">Speed</aside></main><div class=\"floating\"></div>" &
    "<div class=\"palette\" hidden></div></body></html>"


func toInset(html: string): string =
  ## punji lo canlu poi pa fonxa cu katna ke'a fi le korbi be le papri
  ##   .i ki'u bo `env` cu du li 0 ne'i `headless Chromium`
  result = html
  for (side, room) in INSETS:
    result = result.replace("env(safe-area-inset-" & side & ", 0px)", $room & "px")


func footAt(height: int): float = (1 - SHARE_KEYBOARD_SHOWN) * float(height) - TOP_KEYBOARD
  ## le ni pa jbobatke cu gapru le dizlo be pa canko


iterator frames(count = COUNT_WORDS, is_cut = false): tuple[frame: JsObject, width, height: int] =
  ## pa mupli papri ne'i ro canko
  ##   .i `is_cut` cu cusku lo du'u xu kau pa fonxa cu katna le korbi
  let html = cstring(if is_cut: toHtml(count).toInset else: toHtml(count))
  for (width, height) in SIZES:
    checkpoint $(width, height)
    let frame = framed(width, height, html)
    yield (frame, width, height)
    frame.remove()


proc sideAt(frame: JsObject): JsObject {.importjs:
  "#.contentDocument.getElementById('side')".}
  ## le mlana pe pa papri

proc work(frame: JsObject): JsObject {.importjs: "#.contentDocument.querySelector('.work')".}
  ## le dacti poi vasru le selci'a

proc closeAt(frame: JsObject): JsObject {.importjs: "#.contentDocument.querySelector('.close')".}
  ## pa batke pe le mlana


initReporter()


suite "Internal: Sidebar of what is selected":
  test "Nothing selected shows no sidebar, and the open sidebar takes no width from the lines":
    for frame, _, height in frames():
      for classes in ["page met", "page"]:
        checkpoint classes
        frame.classed(cstring(classes))
        check not frame.bodyAt.isShown
      let
        start = frame.rectAt(".start").toRect
        (bar, lines) = (frame.rectAt(".bar").toRect, frame.rectsAt(".word"))
      check start.isShown and start.bottom <= float(height) + SLACK  # `sticky`
      check frame.rectAt(".text").toRect.right >= frame.rectAt(".page").toRect.right - 16 - SLACK
      frame.classed(Form.Strip)
      check frame.bodyAt.isShown and not frame.rectAt(".start").toRect.isShown
      check frame.rectAt(".bar").toRect == bar
      var count_moved = 0
      for k, rect in frame.rectsAt(".word"): count_moved += ord(rect.toRect != lines[k].toRect)
      check count_moved == 0


  test "Sidebar lies across the foot, leaves the larger half to the text, and no scroll moves it":
    for frame, _, height in frames():
      frame.classed(Form.Strip)
      frame.worded(".raw", COUNT_WORDS)  # le karda cu clani zmadu le mlana
      let (still, page) = (frame.bodyAt, frame.rectAt(".page").toRect)
      check still.isShown and still.bottom == float(height)
      check abs(still.left - page.left) <= SLACK and abs(still.right - page.right) <= SLACK
      check abs(still.bottom - still.top - (float(height) - ROOM_BAR) / 2) <= SLACK  # `50%`
      check frame.wordsOver == 0  # `z-index`
      check frame.styleAt("#side-body", "background-color") == cstring("rgb(255, 255, 255)")
      for share in [0.3, 0.7, 1.0]:
        check frame.scrolled(share) > 0
        check frame.bodyAt == still
      # pa tordu karda cu cpacu no kunti stuzi
      frame.cardCut(true)
      let
        short = frame.bodyAt
        card = frame.rectAt(".card").toRect
      check short.bottom == still.bottom and short.top > still.top
      check card.top - short.top <= 12 + SLACK and short.bottom - card.bottom <= 12 + SLACK


  test "Click beside the sidebar reaches the text, and a click on the sidebar reaches its button":
    for frame, _, height in frames():
      frame.classed(Form.Strip)
      frame.contentDocument.querySelector(cstring(".frames")).hidden = true
      let body = frame.bodyAt
      check frame.hitAt(40, body.top - 20, ".text")  # `pointer-events`
      let close = frame.rectAt(".close").toRect
      check frame.hitAt((close.left + close.right) / 2, (close.top + close.bottom) / 2, ".close")
      # le canlu poi zvati le cnita be le mlana cu jarco le selci'a ji'a
      frame.fitted(0, height.footAt)
      check frame.hitAt(40, float(height) - 20, ".text")


  test "Sidebar of a tree has the whole height at the right edge, and lines and bar give way":
    for frame, width, height in frames():
      let gap = if width <= 480: 8.0 else: 16.0  # pa fonxa cu ponse lo cmalu canlu
      frame.classed(Form.Tree)
      frame.freed
      let still = frame.rectAt("#side").toRect
      check still.isShown and still.top == 0 and still.bottom == float(height)
      check frame.styleAt("#side", "border-left-width") == cstring("1px")
      check abs(still.right - frame.rectAt(".page").toRect.right) <= SLACK
      check frame.bodyAt.top == 0
      frame.fitted(TOP_KEYBOARD, height.footAt)
      check frame.rectAt("#side").toRect == still and frame.bodyAt.top == TOP_KEYBOARD
      for share in [0.3, 0.7, 1.0]:
        check frame.scrolled(share) > 0
        check frame.rectAt("#side").toRect == still
      # le gapru linji cu se katna pu lo nu le mlana cu gapru pa pagbu be ri
      check frame.hiddenAt(".bar a, .bar button").len == 0  # `flex-wrap`
      let padding = ($frame.styleAt(".bar", "padding-right")).strip(chars = {'p', 'x'}).parseFloat
      check abs(padding - (still.right - still.left + gap)) <= SLACK
      for rect in frame.rectsAt(".bar a, .bar button"):
        check rect.toRect.right <= still.left - gap + SLACK
      check abs(frame.rectAt(".text").toRect.right - (still.left - 20)) <= SLACK  # `.deep`


  test "Sidebar moves in from its edge, and stands at once for a person who asks for less motion":
    for frame, _, height in frames():
      let edge = frame.rectAt(".page").toRect.right
      for (form, selector, name) in [
        (Form.Strip, cstring("#side-body"), cstring("risen")), (Form.Tree, "#side", "slid"),
      ]:
        frame.classed(form)
        check frame.styleAt(selector, "animation-name") == name
        let start = frame.startAt(selector, name).toRect  # `@keyframes`
        check (if form == Form.Strip: start.top >= float(height) - SLACK
          else: start.left >= edge - SLACK)
      frame.granted("prefers-reduced-motion: reduce")
      for form in Form:
        frame.classed(form)
        for selector in [cstring("#side-body"), "#side"]:
          check frame.styleAt(selector, "animation-name") == cstring("none")


  test "Sidebar stands above a keyboard that the browser tells, at each zoom, and else at the foot":
    for frame, _, height in frames():
      let tall = SHARE_KEYBOARD_SHOWN * float(height)
      frame.queued
      frame.thumbed(false)
      frame.classed(Form.Strip)
      fitSide(frame.sideAt)
      check frame.placeAt == (-1.0, -1.0)  # `placeFree`
      check frame.bodyAt.bottom == float(height)
      # le samtci pe `iOS` cu barda pixra pa dacti poi se ciska gi'e ponse pa cmalu lerfu
      for scale in [1.0, 1.067, 2.0]:
        checkpoint $scale
        frame.lowered(TOP_KEYBOARD, tall / scale, scale)
        let foot = float(height) - TOP_KEYBOARD - tall / scale
        check frame.placeAt.top == TOP_KEYBOARD and abs(frame.placeAt.foot - foot) <= SLACK
        let body = frame.bodyAt
        check body.isShown and abs(body.bottom - (float(height) - foot)) <= SLACK
        check abs(body.bottom - body.top - max(24.0, (tall / scale - ROOM_BAR) / 2)) <= SLACK
        frame.endedAt(true)
        check frame.rectAt(".raw").toRect.bottom <= float(height) - foot + SLACK
        # pa nu barda pixra poi no jbobatke cu kansa ke'a na galfi le mlana
        frame.lowered(TOP_KEYBOARD, float(height) / scale, scale)
        check frame.placeAt == (-1.0, -1.0) and frame.bodyAt.bottom == float(height)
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
      check abs(frame.bodyAt.bottom - tall) <= SLACK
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
      frame.classed(Form.Strip)
      if width == SIZES[0][0]: frame.blinded  # `hasVisual`
      fitSide(frame.sideAt)
      check frame.placeAt == (-1.0, -1.0)
      # le mlana poi ganlo cu ponse no ni clani
      #   .i ba lo nu ri kalri kei no nu cenba cu fasnu
      frame.classed("page met")
      discard fields[0].focus()
      discard frame.settled
      frame.classed(Form.Strip)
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


  test "Touch tells how far the app moved the page up, and the sidebar takes that much less room":
    for frame, _, height in frames():
      let
        field = frame.withFields[0]
        most = height / 2  # le ni pa jbobatke cu gapru
      frame.queued
      frame.thumbed(true)
      frame.muted  # `capture`
      frame.classed(Form.Strip)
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


  test "Sidebar covers what it hides of the foot, and nothing as it is closed or holds a tree":
    for frame, _, height in frames():
      for foot in [0.0, height.footAt]:
        frame.fitted(0, foot)
        check frame.pageAt.cover == 0
        frame.toggled(is_shown = true)
        let covered = frame.pageAt.cover
        check abs(covered - (float(height) - frame.bodyAt.top)) <= SLACK
        # le namcu cu se morji gi'e na se merli ca lo nu pa samtci cu cpedu ri
        frame.cardCut(true)
        check frame.pageAt.cover == covered and frame.bodyAt.top > float(height) - covered
        frame.cardCut(false)
        frame.toggled(is_shown = false)
        check frame.pageAt.cover == 0


  test "Pressed word that the sidebar would hide goes above it, and each other word stays in place":
    var count_hidden, count_free = 0
    for frame, width, height in frames():
      frame.contentDocument.documentElement.style.scrollBehavior = cstring("smooth")  # `scrolled`
      for share in [0.15, 0.3, 0.45, 0.6, 0.75, 0.95]:
        checkpoint $(width, share)
        frame.classed("page")
        discard frame.scrolled(0.5)
        let
          place = frame.wordSeen(share * float(height))
          (top, foot, at) = (place.topAt, place.footAt, frame.scrollAt)
        frame.toggled(is_shown = true, place = place)
        check frame.hasClass("sided") and frame.hasClass("met")
        let edge = frame.bodyAt.top
        if foot <= edge:
          inc count_free
          check place.topAt == top and frame.scrollAt == at
        else:
          inc count_hidden
          check abs(place.footAt - (edge - GAP_EDGE)) <= 1  # `lowest`
        # ro valsi cu stali ca lo nu le mlana cu ganlo
        let (still, moved) = (place.topAt, frame.scrollAt)
        frame.toggled(is_shown = false, place = place)
        check not frame.hasClass("sided") and frame.hasClass("met")
        check place.topAt == still and frame.scrollAt == moved
    check min(count_hidden, count_free) >= SIZES.len  # `Article IX.3`


  test "Word that the open sidebar hides in part goes above it once a person presses that word":
    for frame, _, _ in frames():
      frame.classed("page")
      discard frame.scrolled(0.5)
      frame.toggled(is_shown = true, place = frame.wordSeen(ROOM_BAR))
      let
        edge = frame.bodyAt.top
        place = frame.wordSeen(edge - 40)
      frame.contentWindow.scrollBy(0, place.footAt - edge - 8)
      let at = frame.scrollAt
      check place.topAt < edge and place.footAt > edge  # `Article IX.3`
      frame.toggled(is_shown = true, place = place)
      check abs(place.footAt - (edge - GAP_EDGE)) <= 1 and frame.scrollAt > at  # `pressed`


  test "Pressed thing taller than the free part starts below the bar":
    for frame, _, height in frames():
      frame.classed("page")
      discard frame.scrolled(0.5)
      let place = frame.fieldAdded(0.4 * float(height))
      place.style.height = cstring($height & "px")
      frame.toggled(is_shown = true, place = place)
      check abs(place.topAt - frame.footBar - GAP_EDGE) <= 1  # `highest`
      # pa dacti poi le krasi be ke'a na se viska cu stali
      frame.toggled(is_shown = false)
      frame.contentWindow.scrollBy(0, place.topAt + 20)
      let at = frame.scrollAt
      frame.toggled(is_shown = true, place = place)
      check place.topAt < 0 and place.footAt > frame.bodyAt.top  # `Article IX.3`
      check frame.scrollAt == at  # `max`


  test "Press inside the sidebar, and a page that names no word, move nothing":
    for frame, _, height in frames():
      frame.classed("page")
      discard frame.scrolled(0.5)
      for (is_shown, place) in [
        (true, frame.wordAt(COUNT_WORDS - 1)), (false, frame.closeAt), (true, nil),
        (false, nil), (true, frame.placeGone), (true, nil), (false, frame.closeAt),
      ]:
        let at = frame.scrollAt
        check place.isNil or place.topAt notin 0.0 .. float(height) or not is_shown or
          not place.isConnected.to(bool)
        frame.toggled(is_shown = is_shown, place = place)
        check frame.scrollAt == at and frame.hasClass("sided") == is_shown


  test "Last word can stand above the open sidebar, and stays in place as the sidebar closes":
    var count_moved = 0
    for count in [COUNT_SHORT, COUNT_WORDS]:
      for frame, width, height in frames(count):
        checkpoint $(width, count)
        frame.work.style.paddingBottom = cstring("0")  # no papri cu dunda pa kunti stuzi
        frame.classed("page")
        discard frame.scrolled(1)
        let
          place = frame.lastAt
          (whole, at) = (frame.contentDocument.documentElement.scrollHeight.to(float),
            frame.scrollAt)
        check place.topAt in 0.0 .. float(height)
        # le prenu ka'e muvdu le romoi linji le gapru be le mlana ta'i vo'a
        frame.toggled(is_shown = true)
        let edge = frame.bodyAt.top
        check frame.scrollAt == at
        discard frame.scrolled(1)
        check place.footAt <= edge  # `room`
        frame.toggled(is_shown = false)
        frame.classed("page")
        frame.contentWindow.scrollTo(0, at)
        # le cnino se danre cu muvdu ta'i la'e di'u
        frame.toggled(is_shown = true, place = place)
        check place.footAt <= edge
        if frame.scrollAt > at + 1:
          inc count_moved
          check abs(place.footAt - (edge - GAP_EDGE)) <= 1  # `sunk`
        # le kunti stuzi cu stali ca lo nu le prenu cu zvati ri
        let (top, moved) = (place.topAt, frame.scrollAt)
        frame.toggled(is_shown = false, place = frame.closeAt)
        check place.topAt == top and frame.scrollAt == moved  # `lacking`
        # ri cliva ca le bavla'i nu cpedu va'o lo nu no da nitcu ri
        discard frame.scrolled(0)
        for is_shown in [true, false]: frame.toggled(is_shown = is_shown)
        check frame.roomAt == cstring("")  # `footed`
        check frame.contentDocument.documentElement.scrollHeight.to(float) <= whole
    check count_moved >= SIZES.len  # `Article IX.3`


  test "Word moves no further than it needs at the end of the page too":
    # le linji po'u `.start` cu cliva ca lo nu le mlana cu kalri gi'e cmalu gau le papri
    for is_last in [false, true]:
      for frame, _, _ in frames():
        frame.work.style.paddingBottom = cstring("0")
        frame.classed("page")
        discard frame.scrolled(1)
        let
          place = (if is_last: frame.lastAt else: frame.wordSeen(ROOM_BAR))
          (top, at) = (place.topAt, frame.scrollAt)
        frame.toggled(is_shown = true, place = place)
        if is_last: check abs(place.footAt - (frame.bodyAt.top - GAP_EDGE)) <= 1  # `sunk`
        else: check place.topAt == top and frame.scrollAt == at  # `at`


  test "Empty room leaves with another width of the window, and a lower window moves nothing":
    for frame, width, height in frames():
      frame.work.style.paddingBottom = cstring("0")
      frame.classed("page")
      discard frame.scrolled(1)
      for is_shown in [true, false]: frame.toggled(is_shown = is_shown, place = frame.lastAt)
      check frame.roomAt != cstring("")  # `Article IX.3`
      let (top, at) = (frame.lastAt.topAt, frame.scrollAt)
      frame.sized(width, height - 50)
      check frame.lastAt.topAt == top and frame.scrollAt == at
      check frame.roomAt != cstring("")  # `footNeeded`
      frame.sized(width + 200, height)
      check frame.roomAt == cstring("")  # `watchSide`


  test "Word that a person saw stays in sight as the window gets lower, and a hidden one stays so":
    for frame, width, height in frames():
      for (is_long, is_near) in [(true, true), (false, true), (true, false)]:
        checkpoint $(width, is_long, is_near)
        frame.sized(width, height)
        frame.classed("page")
        frame.cardCut(not is_long)
        discard frame.scrolled(0.5)
        frame.toggled(is_shown = true, place = frame.wordSeen(ROOM_BAR))
        let place = frame.wordSeen(frame.bodyAt.top - 60)
        frame.toggled(is_shown = true, place = place)
        # le prenu ka'e muvdu le se danre le cnita be le mlana
        if not is_near: frame.contentWindow.scrollBy(0, -80)
        let (foot, at) = (place.footAt, frame.scrollAt)
        check (foot <= frame.bodyAt.top) == is_near  # `Article IX.3`
        frame.sized(width, int(SHARE_KEYBOARD_SHOWN * float(height)))
        check foot > frame.bodyAt.top  # `Article IX.3`
        if is_near: check abs(place.footAt - (frame.bodyAt.top - GAP_EDGE)) <= 1  # `heightFormer`
        else: check frame.scrollAt == at


  test "Word and field go above a keyboard that opens, and a view that only moves scrolls nothing":
    for frame, width, height in frames():
      let tall = SHARE_KEYBOARD_SHOWN * float(height)
      frame.queued
      frame.thumbed(false)
      fitSide(frame.sideAt)
      for is_field in [false, true]:
        checkpoint $(width, is_field)
        frame.lowered(0, float(height), 1.0)
        frame.classed("page")
        discard frame.scrolled(0.5)
        frame.toggled(is_shown = true, place = frame.wordSeen(ROOM_BAR))
        let place = (
          if is_field: frame.fieldAdded(0.8 * float(height))  # le jbobatke cu gapru ri
          else: frame.wordSeen(frame.bodyAt.top - 60))
        if is_field: place.typedAt
        else: frame.toggled(is_shown = true, place = place)
        frame.lowered(0, tall, 1.0)
        let edge = frame.bodyAt.top
        check abs(place.footAt - (edge - GAP_EDGE)) <= 1  # `Cause.Resized`
        check abs(frame.pageAt.cover - (float(height) - edge)) <= SLACK
        # le samtci ka'e muvdu le se viska secau lo nu galfi le ni clani be ri
        #   .i le mlana cu gapru le dacti ca le romoi nu muvdu
        frame.contentWindow.scrollBy(0, -GAP_EDGE - 10)
        let at = frame.scrollAt
        for top in [float(height) - tall, TOP_KEYBOARD, 0.0]:
          frame.lowered(top, tall, 1.0, "scroll")
          check abs(frame.bodyAt.top - (edge + top)) <= SLACK
          check abs(frame.pageAt.cover - (float(height) - frame.bodyAt.top)) <= SLACK  # `is_moved`
          check frame.scrollAt == at
        if is_field: place.remove()


  test "Field being typed in goes above a sidebar that opens, and one taller than the room stays":
    for frame, width, height in frames():
      for is_tall in [false, true]:
        checkpoint $(width, is_tall)
        frame.sized(width, height)
        frame.classed("page")
        discard frame.scrolled(0.5)
        let field = frame.fieldAdded((if is_tall: 0.4 else: 0.8) * float(height))
        if is_tall: field.style.height = cstring($height & "px")
        let still = frame.scrollAt
        field.typedAt
        # pa nu danre cu jinga le dacti poi se ciska
        let word = frame.wordSeen(0.9 * float(height))
        frame.toggled(is_shown = true, place = word)
        check abs(word.footAt - (frame.bodyAt.top - GAP_EDGE)) <= 1  # `Cause.Pressed`
        frame.toggled(is_shown = false)
        frame.contentWindow.scrollTo(0, still)
        let at = frame.scrollAt
        frame.toggled(is_shown = true)
        check field.footAt > frame.bodyAt.top or not is_tall
        if not is_tall:
          check abs(field.footAt - (frame.bodyAt.top - GAP_EDGE)) <= 1  # `is_field`
          # le prenu ka'e muvdu ri le cnita be le mlana
          frame.contentWindow.scrollTo(0, at)
        # le bartu papri ka'e cmalu gau le canko ki'u pa jbobatke
        frame.sized(width, int(SHARE_KEYBOARD_SHOWN * float(height)))
        if is_tall: check frame.scrollAt == at  # `lowest`
        else: check abs(field.footAt - (frame.bodyAt.top - GAP_EDGE)) <= 1  # `height_former`
        field.remove()


  test "Sidebar that opens with no word named scrolls to no word of an earlier press":
    for frame, width, height in frames():
      frame.classed("page")
      discard frame.scrolled(0.5)
      let place = frame.wordSeen(ROOM_BAR)
      for is_shown in [true, false]: frame.toggled(is_shown = is_shown, place = place)
      frame.contentWindow.scrollBy(0, place.footAt - 0.8 * float(height))
      let at = frame.scrollAt
      frame.toggled(is_shown = true)
      check place.footAt > frame.bodyAt.top and place.footAt < float(height)  # `Article IX.3`
      check frame.scrollAt == at  # `forgotten`


  test "Part that floats at the foot can read what the sidebar covers, and no other part pays":
    for frame, _, _ in frames():
      frame.classed("page")
      frame.toggled(is_shown = true)
      let room = cstring($frame.pageAt.cover.toInt & "px")
      for selector in [cstring("html"), ".frames", ".floating"]:
        check frame.styleAt(selector, "--side-room") == room  # `covered`
      for selector in [cstring(".page"), ".work", ".word"]:
        check frame.styleAt(selector, "--side-room") == cstring("0px")  # `inherits`


  test "Words of bar, menu and sidebar stay clear of the camera and round corners of a phone":
    for frame, width, height in frames(COUNT_SHORT, is_cut = true):
      let least = if width > 760: 32.0 else: 16.0
      frame.classed("page met sided")
      for selector in [cstring("#side-body"), ".bar"]:
        for (name, room) in [
          (cstring("padding-left"), INSETS[0][1]), ("padding-right", INSETS[1][1]),
        ]:
          check frame.styleAt(selector, name) == cstring($int(max(least, room)) & "px")  # `env`
      check frame.styleAt(".palette", "right") == cstring($int(max(least, INSETS[1][1])) & "px")
      # pa jbobatke cu gapru le katna poi zvati le dizlo
      for (foot, room) in [(0.0, INSETS[2][1]), (height.footAt, 0.0)]:
        frame.fitted(0, foot)
        frame.cardCut(true)
        let gap = frame.bodyAt.bottom - frame.rectAt(".card").toRect.bottom
        check abs(gap - (12 + room)) <= SLACK  # `--view-foot`


  test "Page can scroll past its end, and its next scroll takes back the room that this needed":
    for frame, width, height in frames(COUNT_SHORT):
      frame.work.style.paddingBottom = cstring("0")
      frame.classed("page")
      let
        root = frame.contentDocument.documentElement
        most = root.scrollHeight.to(float) - float(root.clientHeight.to(int))
      frame.observed
      for (at, lacking) in [(most + 120, 120.0), (most + 40, 40.0), (most, 0.0), (-10.0, 0.0)]:
        checkpoint $(width, at)
        frame.pageAt.scrollPage(at)
        check abs(frame.scrollAt - max(0.0, at)) <= 1  # `placed`
        check abs(frame.roomNow - lacking) <= 1  # `fitFoot`
      check frame.countObserved == 4  # `watchOnce`
      # le mlana cu pilno le mintu kunti stuzi
      frame.pageAt.scrollPage(most + 120)
      let top = frame.lastAt.topAt
      for is_shown in [true, false]: frame.toggled(is_shown = is_shown)
      check frame.lastAt.topAt == top and frame.scrollAt == most + 120  # `footNeeded`


  test "Page without a bar opens its sidebar too, and each part is measured once":
    for frame, _, _ in frames(COUNT_SHORT):
      frame.observed
      for has_bar in [true, false]:
        checkpoint $has_bar
        frame.contentWindow.observed = 0
        frame.classed("page")
        frame.pageAt.sideWatched = false
        if not has_bar: frame.unbarred
        for is_shown in [true, false, true]:
          frame.toggled(is_shown = is_shown, place = frame.lastAt)
          check frame.hasClass("sided") == is_shown and frame.hasClass("met")
        check frame.countObserved == 3 + ord(has_bar)  # `watchBar`


  test "Page that asks for what it has reads no layout, and a press reads its word twice":
    for frame, _, _ in frames():
      frame.classed("page met")
      let counted = frame.placeCounted
      proc readsAfter(is_shown: bool, place: JsObject, count: int) =
        ## cipra lo te kancu be lo nu tcidu le stuzi be le se danre
        frame.toggled(is_shown = is_shown, place = place)
        check counted.reads.to(int) == count
        counted.reads = 0
      readsAfter(is_shown = false, place = counted, count = 0)
      readsAfter(is_shown = true, place = counted, count = 2)  # le gapru .e le dizlo
      readsAfter(is_shown = true, place = counted, count = 0)
      readsAfter(is_shown = true, place = nil, count = 0)
      readsAfter(is_shown = true, place = frame.closeAt, count = 0)
      readsAfter(is_shown = false, place = counted, count = 0)


  test "Card stays inside the sidebar at each width, and scrolls from its start to its end":
    for frame, _, height in frames():
      for form in Form:
        checkpoint $form
        frame.classed(form)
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
          check last.isShown and last.bottom <= float(height) - foot + SLACK


  test "Card takes two columns in a wide sidebar and three in a wider one, and one in each other":
    for frame, width, _ in frames():
      for form in Form:
        checkpoint $(width, form)
        frame.classed(form)
        let
          card = frame.rectAt(".card").toRect
          count = (if form == Form.Tree or width < 740: 1 elif width < 1200: 2 else: 3)
        if count > 1: check frame.styleAt(".card", "column-count") == cstring($count)
        else: check frame.styleAt(".card", "display") == cstring("flex")
        # le karda na zmadu le mlana
        for rect in frame.rectsAt(".card > *"): check rect.toRect.right <= card.right + SLACK
        # le re moi kamju cu cfari le pamoi dacti poi na skicu le valsi
        if count == 3:
          let (first, top) = (frame.rectAt(".places").toRect, frame.rectAt(".titles").toRect)
          check first.left >= top.right and abs(first.top - top.top) <= 4  # `break-before`
        # ro cmene be pa pagbu cu zvati le kamju be ri
        let (heading, list) = (frame.rectAt(".parted").toRect, frame.rectAt("ol li").toRect)
        check heading.left == list.left and heading.bottom <= list.top + SLACK  # `break-after`


  test "Two cards stand side by side in a wide sidebar, and the second below the first elsewhere":
    for frame, width, _ in frames():
      let other = frame.cardAdded
      for form in Form:
        checkpoint $(width, form)
        frame.classed(form)
        let (first, second) = (frame.rectAt(".card").toRect, other.getBoundingClientRect().toRect)
        if form == Form.Strip and width >= 740:
          check first.top == second.top and second.left - first.right == 40
          check abs((first.right - first.left) - (second.right - second.left)) <= SLACK
          check frame.styleAt(".card", "column-count") == cstring("auto")
          check frame.styleAt(".card + .card", "border-top-width") == cstring("0px")
        else:
          check first.left == second.left and second.top - first.bottom == 24
          check frame.styleAt(".card + .card", "border-top-width") == cstring("1px")
      # pa karda poi se mipri cu vimcu no ni ganra
      frame.classed(Form.Strip)
      let card = other.previousElementSibling
      for (hidden, shown) in [(card, other), (other, card)]:
        (hidden.hidden, shown.hidden) = (true, false)
        let
          side = frame.contentDocument.getElementById(cstring("side-body"))
          box = shown.getBoundingClientRect().toRect
          right = side.clientWidth.to(float) - box.right  # le jitro cu cpacu pa canlu
        check abs(box.left - side.clientLeft.to(float) - right) <= SLACK
        let style = frame.contentWindow.getComputedStyle(shown)
        check style.columnCount.to(cstring) ==
          cstring(if width < 740: "auto" elif width < 1200: "2" else: "3")
        check style.borderTopWidth.to(cstring) == cstring("0px")


  test "Long words of a card stop after two lines, and each short one is whole":
    for frame, _, _ in frames():
      for form in Form:
        checkpoint $form
        frame.classed(form)
        for (selector, high) in [
          (cstring(".title"), 23.0), (".filler button", 22.0), ("li q", 18.0),
        ]:
          checkpoint $selector
          for (count, lines) in [(1, 1), (80, 2)]:
            frame.worded(selector, count)
            let box = frame.rectAt(selector).toRect
            check abs(box.bottom - box.top - float(lines) * high) <= 2  # `-webkit-line-clamp`


  test "Number of a place stays whole, and each row of a list starts where its words are read":
    for frame, _, _ in frames():
      for form in Form:
        checkpoint $form
        frame.classed(form)
        for row in [cstring("tr:first-child"), "tr:last-child"]:
          checkpoint $row
          check frame.linesAt(row & " th").len == 1  # `nowrap`
        # le cmene be pa stuzi cu zvati le pamoi linji be le valsi pe ri
        let
          name = frame.linesAt(".name")[0].toRect
          filler = frame.linesAt(".filler button")[0].toRect
        if filler.left >= name.right - SLACK:
          check abs(name.bottom - filler.bottom) <= SLACK  # `vertical-align`
        # ro valsi be pa linji be le liste cu jibni
        let (word, class) = (frame.rectAt("li .top b").toRect, frame.rectAt("li .top .sel").toRect)
        check class.left - word.right <= GAP_LIST + SLACK  # `flex-start`


  test "Each rule of the page that names one class wins over the shared rules of the card":
    for frame, _, _ in frames():
      for form in Form:
        frame.classed(form)
        for classes in [cstring("card"), "card problem"]:
          checkpoint $(form, classes)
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
      for form in Form:
        checkpoint $form
        frame.classed(form)
        let (side, close) = (frame.bodyAt, frame.rectAt(".close").toRect)
        check close.isShown and close.right <= side.right and close.top >= side.top
        if width <= 760:
          check min(close.right - close.left, close.bottom - close.top) >= TOUCH_LEAST
        # le mulno cmalu mlana be fi pa tricu cu se muvdu ta'i pa pagbu
        let is_whole = form == Form.Tree and width <= 760
        check frame.styleAt("#side-body", "overflow-y") == cstring(
          if is_whole: "visible" else: "auto")
        check frame.styleAt("#side", "overflow-y") == cstring(if is_whole: "auto" else: "visible")
        # le papri na muvdu va'o lo nu le karda cu klama le fanmo be vo'a
        check frame.styleAt(if is_whole: "#side" else: "#side-body", "overscroll-behavior-y") ==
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


  test "Panel of times stands above the sidebar where the window has the room, and else behind it":
    for frame, width, height in frames():
      frame.classed("page")
      frame.toggled(is_shown = true)
      let (body, panel) = (frame.bodyAt, frame.rectAt(".frames").toRect)
      check panel.isShown and (body.isApart(panel) == (width > 760))
      if width > 760: check abs(panel.bottom - (body.top - 16)) <= SLACK
      else: check frame.panelOver == 0  # `z-index`
      frame.toggled(is_shown = false)
      check abs(frame.rectAt(".frames").toRect.bottom - (float(height) - 16)) <= SLACK
      # pa clani vreji cu stali le nenri be le canko
      if width > 760:
        frame.worded(".frames", COUNT_WORDS)
        frame.toggled(is_shown = true)
        let tall = frame.rectAt(".frames").toRect
        check abs(tall.top - 16) <= SLACK and abs(tall.bottom - (body.top - 16)) <= SLACK
        frame.toggled(is_shown = false)
        check abs(frame.rectAt(".frames").toRect.top - 16) <= SLACK  # `max-height`
      # le mlana be fi pa tricu cu zvati le pritu
      frame.classed(Form.Tree)
      let (side, beside) = (frame.rectAt("#side").toRect, frame.rectAt(".frames").toRect)
      check side.isApart(beside) == (width > 760)
      if width > 760: check abs(beside.right - (side.left - 16)) <= SLACK


proc runPainted() {.async.} =
  ## cipra ro da poi le skami cu cusku ke'a ca lo nu pixra po'o
  ##   .i mupli fa le ni clani be le gapru linji .e le ni clani be le mlana
  ##   .i ba bo benji lo famna'u pe le nu cipra
  var
    bars: seq[tuple[name: string, height, top, most: float, inner: cstring]]
    feet: seq[tuple[name: string, foot, edge, gap: float]]
    grown, rooms: seq[tuple[name: string, got, wanted: float]]
    drifts: seq[tuple[name: string, drift: float]]
  for frame, width, height in frames(COUNT_WORDS):
    for (form, is_shown, count, is_low) in [
      (Form.Strip, false, 0, false), (Form.Strip, true, 0, false), (Form.Tree, true, 0, false),
      (Form.Tree, true, 2, false), (Form.Tree, true, 5, false), (Form.Tree, true, 5, true),
      (Form.Strip, true, 5, false),
    ]:
      frame.classed("page")
      if form == Form.Tree: frame.classed(form)
      else: frame.toggled(is_shown = is_shown)
      frame.rowsAdded(count)
      frame.sized(width, if is_low: HEIGHT_LOW else: height)
      for _ in 1 .. 2: await frame.painted
      frame.revealed(COUNT_WORDS div 2)
      let
        bar = frame.rectAt(".bar").toRect
        top = frame.wordAt(COUNT_WORDS div 2).topAt
        most = 0.45 * float(if is_low: HEIGHT_LOW else: height)
        name = $(width, form, is_shown, count, is_low)
      bars.add (name, bar.bottom, top, most, frame.styleAt(".page", "--bar-room"))
      # le samtci cu muvdu pa valsi le gapru be le mlana ji'a
      frame.revealed(COUNT_WORDS div 2, "end")
      let
        foot = frame.wordAt(COUNT_WORDS div 2).footAt
        edge = (if is_shown and form == Form.Strip: frame.bodyAt.top else: float(height))
      if not is_low: feet.add (
        name, foot, edge,
        if is_shown and form == Form.Strip: GAP_EDGE else: 96.0
      )
  for frame, width, height in frames(COUNT_WORDS):
    # pa cnino karda ka'e clani zmadu le purci
    #   .i pa jbobatke ka'e kalri ba lo nu le mlana cu kalri
    for (is_near, foot) in [(true, 0.0), (false, 0.0), (true, 0.3 * float(height))]:
      frame.cardCut(true)
      frame.freed
      frame.classed("page")
      for _ in 1 .. 2: await frame.painted
      discard frame.scrolled(0.5)
      let place = frame.wordSeen(float(height) - 130)
      frame.toggled(is_shown = true, place = place)
      for _ in 1 .. 2: await frame.painted
      # le prenu ka'e muvdu le se danre le cnita be le mlana
      if not is_near: frame.contentWindow.scrollBy(0, -80)
      let still = place.footAt
      frame.cardCut(false)
      frame.fitted(0, foot)
      for _ in 1 .. 2: await frame.painted
      grown.add ($(width, is_near, foot), place.footAt,
        if is_near: frame.bodyAt.top - GAP_EDGE else: still)
      frame.toggled(is_shown = false)
    # pa dacti poi se ciska cu se viska ca lo nu pa jbobatke cu kalri
    frame.cardCut(false)
    frame.freed
    frame.toggled(is_shown = true)
    for _ in 1 .. 2: await frame.painted
    let field = frame.fieldAdded(0.3 * float(height))
    field.typedAt
    frame.contentWindow.scrollBy(0, field.footAt - frame.bodyAt.top + 4)
    frame.fitted(0, 0.4 * float(height))
    for _ in 1 .. 2: await frame.painted
    grown.add ($(width, "field"), field.footAt, frame.bodyAt.top - GAP_EDGE)
    # pa dacti poi le prenu cu muvdu ke'a le cnita be le mlana cu stali
    frame.freed
    for _ in 1 .. 2: await frame.painted
    frame.contentWindow.scrollBy(0, field.topAt - float(height) + 40)
    let still = field.topAt
    frame.cardCut(true)  # pa tordu karda ji'a cu gapru ri
    for _ in 1 .. 2: await frame.painted
    grown.add ($(width, "field hidden"), field.topAt, still)
    field.remove()
    # pa dacti poi se ciska ne'i le mlana na basti le se danre
    frame.toggled(is_shown = false)
    frame.cardCut(true)
    frame.toggled(is_shown = true, place = frame.wordSeen(ROOM_BAR))
    let
      word = frame.wordSeen(frame.bodyAt.top - 60)
      inner = frame.inputAdded
    frame.toggled(is_shown = true, place = word)
    inner.typedAt
    for _ in 1 .. 2: await frame.painted
    frame.cardCut(false)
    for _ in 1 .. 2: await frame.painted
    grown.add ($(width, "field of card"), word.footAt, frame.bodyAt.top - GAP_EDGE)
    # pa mlana poi co'a vasru pa tricu cu gapru no dizlo
    rooms.add ($(width, "strip"), frame.pageAt.cover, float(height) - frame.bodyAt.top)
    frame.classed(Form.Tree)
    for _ in 1 .. 2: await frame.painted
    rooms.add ($(width, "tree"), frame.pageAt.cover, 0.0)
  for frame, width, height in frames(COUNT_WORDS):
    # le kunti stuzi cu cmalu binxo ca lo nu le selci'a cu banro .a lo nu le prenu cu muvdu
    frame.work.style.paddingBottom = cstring("0.4px")  # pa pagbu be `px` cu rinka no nu muvdu
    frame.contentDocument.querySelector(cstring(".start")).remove()
    proc highNow(): float = frame.contentDocument.documentElement.scrollHeight.to(float)
      ## le ni clani be le papri
    for is_grown in [true, false]:
      discard frame.scrolled(1)
      for is_shown in [true, false]: frame.toggled(is_shown = is_shown, place = frame.lastAt)
      for _ in 1 .. 2: await frame.painted
      let (room, whole, at) = (frame.roomNow, highNow(), frame.scrollAt)
      rooms.add ($(width, is_grown, "kept"), float(ord(room > 100)), 1.0)
      if is_grown:
        frame.wordsAdded(width div 20)
        let line = highNow() - whole  # le pagbu poi se jmina
        frame.contentWindow.scrollTo(0, highNow())
        for _ in 1 .. 2: await frame.painted
        rooms.add ($(width, "grown"), frame.roomNow, room - line)
        rooms.add ($(width, "grown still"), frame.scrollAt, at)
        frame.wordsAdded(COUNT_WORDS)
      else:
        frame.contentWindow.scrollBy(0, -60)
        for _ in 1 .. 2: await frame.painted
        rooms.add ($(width, "scrolled"), frame.roomNow, room - 60)
        frame.contentWindow.scrollBy(0, -float(height))
      for _ in 1 .. 2: await frame.painted
      rooms.add ($(width, is_grown, "gone"), frame.roomNow, 0.0)
  for count in [COUNT_SHORT, COUNT_WORDS]:
    for frame, width, height in frames(count):
      discard frame.scrolled(1)
      let place = frame.lastAt
      var wanted = -1.0
      for k in 1 .. COUNT_CHANGES:
        frame.toggled(is_shown = k mod 2 == 1, place = place)
        for _ in 1 .. 2: await frame.painted
        if k == 1: wanted = place.topAt
        drifts.add ($(width, count, k), abs(place.topAt - wanted))

  suite "Internal: Bar and sidebar around what the browser scrolls to":
    test "Word that the browser scrolls to stands below the bar, however many rows the bar has":
      var count_tall, count_low = 0
      for (name, height, top, most, inner) in bars:
        checkpoint $(name, height, top, most)
        let room = height + GAP_EDGE
        check abs(top - min(room, most)) <= 1  # `45vh`
        check inner == cstring("72px")  # `inherits`
        count_tall += ord(height > 100 and room < most)
        count_low += ord(room > most)
      check count_tall > 0 and count_low > 0  # `Article IX.3`


    test "Word that the browser scrolls to stands above the open sidebar":
      for (name, foot, edge, gap) in feet:
        checkpoint $(name, foot, edge, gap)
        check abs(foot - (edge - gap)) <= 1  # `--side-room`
      check feet.len == 6 * SIZES.len  # `Article IX.3`

  suite "Internal: Sidebar that changes while it is open":
    test "Pressed word and field being typed in stay above a card that grows and above a keyboard":
      for (name, got, wanted) in grown:
        checkpoint $(name, got, wanted)
        check abs(got - wanted) <= 1  # `watchSide`
      check grown.len == 6 * SIZES.len  # `Article IX.3`


    test "Empty room shrinks as text grows into it or a person scrolls up, and a tree covers none":
      for (name, got, wanted) in rooms:
        checkpoint $(name, got, wanted)
        check abs(got - wanted) <= 1  # `fitFoot`
      check rooms.len == 9 * SIZES.len  # `Article IX.3`


    test "Word stays at its place, however often the sidebar opens and closes":
      for (name, drift) in drifts:
        checkpoint $(name, drift)
        check drift == 0
      check drifts.len == 2 * SIZES.len * COUNT_CHANGES  # `Article IX.3`

  # lo famna'u pe le nu cipra ba lo nu ro cipra cu selsku
  reportEnd(if countFailures() > 0: 1 else: 0)


discard runPainted()
