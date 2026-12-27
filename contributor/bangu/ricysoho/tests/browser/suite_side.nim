## cipra le mlana pe `STYLE_SIDE` ne'i lo samtci pe lo papri to `#1920` toi
##   .i ro mupli papri cu nenri pa `iframe`
##   .i ki'u bo le ni ganra .e le ni clani be pa `iframe` cu jdice ro javni be fi `CSS` pe lo canko
##   .i se ki'u bo pa nu cipra cu cipra ro ni ganra
##   .i no jbobatke pe pa fonxa cu zvati ti
##   .i se ki'u bo pa cipra cu punji `--view-top` .e `--view-height`
##   .i pa drata cipra cu galfi `visualViewport` gi'e pilno `fit` to `viewport.nim` toi

{.experimental: "strictFuncs".}

import std/[jsffi, strutils, unittest]

import ../../src/ricysoho/[style, viewport]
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
  HEAD_GAP_MOST = 12.0  ## le traji darno be le linji poi gapru bei le mlana
  GAP_LEAST = 16.0  ## le ni le linji cu darno le mlana
  TOUCH_LEAST = 44.0  ## le ni pa batke pe pa fonxa cu clani
  STYLE_PAGE = ".work { padding: 28px 16px 30vh; } .kind { color: rgb(1, 2, 3); } " &
    ".word:nth-child(3n) { position: relative; z-index: 1; }"
    ## lo javni pe pa papri poi bavla'i le tarmi be ro papri
    ##   .i so'i valsi cu ponse `z-index` ki'u lo nu lo cmene be lo linji cu go'i ne'i pa papri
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
<tr><th>x2</th><td class="name">destination</td><td class="none">empty</td></tr></tbody></table>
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

proc settledTop(side: JsObject): int {.importjs: """(function(side) {
  var works = window.waiting.splice(0);
  works.forEach(work => work());
  [window.matchMedia, window.setTimeout] = window.kept;
  return works.length;
})(#)""".}
  ## gunka ro gunka poi denpa gi'e xruti le samtci pe le papri

proc placeAt(frame: JsObject): cstring {.importjs: """(function(frame) {
  var style = frame.contentDocument.getElementById('side').style;
  return style.getPropertyValue('--view-top') + ' ' + style.getPropertyValue('--view-height');
})(#)""".}
  ## le re namcu poi `fit` cu ciska ke'a

proc fitted(frame: JsObject, top, height: float) {.importjs: """(function(frame, top, height) {
  var side = frame.contentDocument.getElementById('side');
  side.style.setProperty('--view-top', top + 'px');
  side.style.setProperty('--view-height', height + 'px');
})(#, #, #)""".}
  ## punji le stuzi je clani be le se viska ta'i le samtci pe pa papri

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


proc endedAt(frame: JsObject) {.importjs: """(function(frame) {
  var body = frame.contentDocument.getElementById('side-body');
  body.scrollTop = body.scrollHeight;
})(#)""".}
  ## muvdu le karda le fanmo be ri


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
  of Lines.Wrap: "page met sided"
  of Lines.Behind: "page met sided behind"


iterator frames(): tuple[frame: JsObject, width, height: int] =
  ## pa mupli papri ne'i ro canko
  let html = cstring(toHtml())
  for (width, height) in SIZES:
    checkpoint $(width, height)
    let frame = framed(width, height, html)
    yield (frame, width, height)
    frame.remove()


initReporter()


suite "Internal: Sidebar of what is selected":
  test "Nothing selected shows no sidebar, and leaves the whole width to the lines":
    for frame, width, _ in frames():
      # le prenu ka'e cuxna le re linji pu lo nu da se cuxna
      for classes in ["page met behind", "page met", "page behind", "page"]:
        checkpoint classes
        frame.classed(cstring(classes))
        check not frame.rectAt("#side").toRect.isShown
      check frame.rectAt(".start").toRect.isShown
      check frame.rectAt(".text").toRect.right >= float(width) - 16 - 15 - SLACK
      frame.classed(Lines.Wrap.toClasses)
      check frame.rectAt("#side").toRect.isShown
      check not frame.rectAt(".start").toRect.isShown


  test "Sidebar stands below the bar and above a keyboard, at each place of a scrolled page":
    for frame, _, height in frames():
      for lines in Lines:
        checkpoint $lines
        frame.classed(lines.toClasses)
        # le pamoi cu cipra pa papri poi punji no namcu
        for (is_fitted, top, tall) in [(false, 0.0, float(height)), (true, 0.0, float(height)),
            (true, TOP_KEYBOARD, SHARE_KEYBOARD_SHOWN * float(height))]:
          if is_fitted: frame.fitted(top, tall) else: frame.freed
          discard frame.scrolled(0)
          let
            still = frame.rectAt("#side").toRect
            bar = frame.rectAt(".bar").toRect
          check still.isShown and still.bottom <= top + tall + SLACK
          check still.top >= top + bar.bottom - SLACK
          check still.top <= top + bar.bottom + HEAD_GAP_MOST
          if lines == Lines.Wrap: check still.bottom >= top + tall - SLACK
          for share in [0.3, 0.7, 1.0]:
            check frame.scrolled(share) > 0
            check frame.rectAt("#side").toRect == still


  test "Sidebar keeps above a keyboard that the browser tells, at each zoom, and else stands whole":
    for frame, _, height in frames():
      let tall = SHARE_KEYBOARD_SHOWN * float(height)
      frame.queued
      frame.thumbed(false)
      frame.classed(Lines.Wrap.toClasses)
      let whole = frame.rectAt("#side").toRect
      fit(frame.contentDocument.getElementById("side"))
      check $frame.placeAt == " " and frame.rectAt("#side").toRect == whole  # `placeFree`
      # le samtci pe `iOS` cu barda pixra pa dacti poi se ciska gi'e ponse pa cmalu lerfu
      for scale in [1.0, 1.067, 2.0]:
        checkpoint $scale
        frame.lowered(TOP_KEYBOARD, tall / scale, scale)
        let side = frame.rectAt("#side").toRect
        check side.top >= TOP_KEYBOARD
        check abs(side.bottom - (TOP_KEYBOARD + tall / scale)) <= SLACK
        # pa nu barda pixra poi no jbobatke cu kansa ke'a na galfi le mlana
        frame.lowered(TOP_KEYBOARD, float(height) / scale, scale)
        check $frame.placeAt == " " and frame.rectAt("#side").toRect == whole
      # le samtci ka'e muvdu le se viska secau lo nu galfi le ni clani be ri
      frame.lowered(TOP_KEYBOARD, tall, 1.0)
      frame.lowered(TOP_KEYBOARD / 2, tall, 1.0, "scroll")
      check abs(frame.rectAt("#side").toRect.bottom - (TOP_KEYBOARD / 2 + tall)) <= SLACK
      check $frame.styledRoot == ""  # le mlana po'o cu cpacu le re namcu
      # pa nu fasnu poi galfi no da cu ciska no da
      frame.freed
      frame.lowered(TOP_KEYBOARD / 2, tall, 1.0)
      check $frame.placeAt == " "  # `shown`
      # pa papri ka'e cfari ca lo nu pa jbobatke cu kalri
      fit(frame.contentDocument.getElementById("side"))
      check abs(frame.rectAt("#side").toRect.bottom - (TOP_KEYBOARD / 2 + tall)) <= SLACK


  test "Page inside another leaves half of itself to a keyboard, while a person types on a phone":
    for frame, width, height in frames():
      let fields = frame.withFields
      frame.queued
      frame.thumbed(true)
      frame.classed(Lines.Wrap.toClasses)
      if width == SIZES[0][0]: frame.blinded  # `hasVisual`
      let whole = frame.rectAt("#side").toRect
      fit(frame.contentDocument.getElementById("side"))
      func half(tall: int): float = float(tall) / 2
        ## le korbi be le mlana ca lo nu smadi
      for is_thumbed in [false, true]:
        frame.thumbed(is_thumbed)
        for k, field in fields:
          checkpoint $is_thumbed & " " & $k
          discard field.focus()
          discard frame.settled
          let bottom = frame.rectAt("#side").toRect.bottom
          if is_thumbed and not field.classList.contains("mute").to(bool):
            check abs(bottom - half(height)) <= SLACK  # `isTyping`
          else: check bottom == whole.bottom
          discard field.blur()
          discard frame.settled
          check frame.rectAt("#side").toRect == whole
      # le mlana na cenba pu lo nu pa nu samcu'a cu mulno
      discard fields[0].focus()
      check frame.rectAt("#side").toRect == whole and frame.settled > 0  # `later`
      check abs(frame.rectAt("#side").toRect.bottom - half(height)) <= SLACK
      # le sruri papri ka'e galfi le ni clani va'o lo nu le jbobatke cu kalri
      #   .i ca la'e di'u no nu smadi cu nitcu
      let tall = int(SHARE_KEYBOARD_SHOWN * float(height))
      frame.sized(width, tall)
      check abs(frame.rectAt("#side").toRect.bottom - float(tall)) <= SLACK  # `grow`
      # pa fonxa poi se carna cu ponse pa drata ni ganra
      frame.sized(height, width)
      check abs(frame.rectAt("#side").toRect.bottom - half(width)) <= SLACK  # `grow`


  test "Page that stands in no other page guesses nothing, since the browser tells it":
    let (side, field) = topped()
    fit(side)
    discard field.focus()
    check side.settledTop == 1  # `later`
    check $side.style.cssText.to(cstring) == ""  # `isFramed`
    side.parentElement.remove()


  test "Sidebar of a phone with a real keyboard stands above it":
    skip()  # `headless Chromium` cu ponse no jbobatke


  test "Each line wraps beside the sidebar, or stays whole and runs on behind it":
    for frame, _, _ in frames():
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
      for k, rect in frame.rectsAt(".word"):
        count_moved += ord(rect.toRect != free[k].toRect)
        count_covered += ord(not rect.toRect.isApart(cover))
      check count_moved == 0 and count_covered > 0
      check frame.wordsOver == 0  # `z-index`
      check frame.styleAt("#side", "background-color") == cstring("rgb(255, 255, 255)")
      # le mlana poi gapru ro linji cu clani le karda po'o
      check cover.bottom - frame.rectAt("#side-body").toRect.bottom <= 1 + SLACK
      # pa mlana poi vasru pa tricu cu cpacu le mulno clani
      frame.classed("page met sided behind structured")
      check frame.rectAt("#side").toRect.bottom >= side.bottom - SLACK


  test "Card stays inside the sidebar at each width, and scrolls to its end above a keyboard":
    for frame, _, height in frames():
      for lines in Lines:
        checkpoint $lines
        frame.classed(lines.toClasses)
        for name in frame.cutsAt:
          checkpoint "le mlana cu bilga lo ka vasru `" & $name & "`"
          check false
        # ne'i pa cmalu mlana le valsi be pa stuzi cu cnita le cmene be ri
        let (name, filler) = (frame.rectAt(".name").toRect, frame.rectAt(".filler").toRect)
        if frame.rectAt("#side").toRect.right - frame.rectAt("#side").toRect.left <= 300:
          check abs(filler.left - name.left) <= SLACK and filler.top >= name.bottom - SLACK
        else: check filler.left >= name.right - SLACK
        for (top, tall) in [(0.0, float(height)),
            (TOP_KEYBOARD, SHARE_KEYBOARD_SHOWN * float(height))]:
          frame.fitted(top, tall)
          frame.endedAt
          let (side, last) = (frame.rectAt("#side").toRect, frame.rectAt(".raw").toRect)
          check last.isShown and last.bottom <= side.bottom + SLACK and last.top >= side.top


  test "Card can be closed and scrolled, and each rule of the page wins over a shared one":
    for frame, width, _ in frames():
      frame.classed(Lines.Wrap.toClasses)
      let (side, close) = (frame.rectAt("#side").toRect, frame.rectAt(".close").toRect)
      check close.isShown and close.right <= side.right and close.top >= side.top
      if width <= 760: check min(close.right - close.left, close.bottom - close.top) >= TOUCH_LEAST
      check frame.styleAt("#side-body", "overflow-y") == cstring("auto")
      check frame.styleAt(".kind", "color") == cstring("rgb(1, 2, 3)")  # `:where`
      # `.key` cu jinga `.meaning`
      check frame.styleAt(".key", "font-size") ==
        cstring(if side.right - side.left <= 300: "17px" else: "19px")
      # pa liste pe pa papri cu na porsi ta'i le liste be lo linji
      check frame.styleAt(".plain li", "display") == cstring("list-item")


  test "Panel of times stands beside the sidebar where the window has the room":
    for frame, width, _ in frames():
      frame.classed(Lines.Wrap.toClasses)
      let (side, panel) = (frame.rectAt("#side").toRect, frame.rectAt(".frames").toRect)
      check panel.isShown and (side.isApart(panel) == (width > 760))


# lo famna'u pe le nu cipra ba lo nu ro cipra cu selsku
reportEnd(if countFailures() > 0: 1 else: 0)
