## cipra lo lerfu pe la zbalermorna .e lo skari ne'i `Chromium` to `#2342` .e `#2368` toi
##   .i `tests/suites/test_letters.nim` cu cipra ro javni sepi'o pa cmalu lertai
##   .i ti cu cipra le jetnu lertai .e le papri
##   .i re pixra cu mintu va'o lo nu ro lerfu pe le kevna cu basti ro latmo lerfu
##   .i lo skari ji'a cu se cuxna gi'e galfi lo se ciska po'o

{.experimental: "strictFuncs".}

import std/[algorithm, asyncjs, jsffi, sequtils, strutils]

import ../../src/browser/[editor, fonts, kept, opening, text_layers]
from ../../src/browser/settings import CHOICES_FIRST, TEXT_FIRST, picked, written
import ../../tools/[letters, spellings]
import ./[page, report]


const  # lo stodi pe le cipra
  EXAMPLES = [("tavla", "t a v l a", "ta v la"),
      ("do drani roda", "d o _ d r a n i _ r o d a", "do d ra ni ro da"),
      ("coi tai", "c oi _ t ai", "coi tai"), (".i", ". i", "i"), ("i", ". i", "i"),
      (".ui", "w i", "ui"), ("ia", "q a", "ia"), ("a'e", ". a ' e", "a 'e"),
      ("le'avla", "l e ' a v l a", "le 'a v la"), ("KLAma", "k l a ! m a", "k lA ma")]
    ## pa latmo selci'a .e ro lerfu be ri ne'i le kevna .e ro cmalu latmo lerfu be ri
    ##   .i `!` cu sinxa le mokca poi sinxa lo nu basna
  TEXT_LETTERS = ".i la .katrinas. cu citka lo spageti .ui\n.i la .djein. cusku zoi gy. hello " &
      "world .gy. .i mi tavla la .alis. .i do weekend"
    ## pa selci'a poi vasru pa cmene .e pa fu'ivla .e pa selci'a poi na lojbo
  NAMES = [("katrinas", "k A t r I n A s"), ("spageti", "s p A g E t I"), ("djein", "d j EI n"),
      ("alis", "A l I s")]
    ## ro valsi pe `TEXT_LETTERS` poi ponse lo mulno karsna .e ro lerfu be ri ne'i le kevna
  WORDS_LATIN = ["hello world", "weekend"]  ## ro selci'a pe `TEXT_LETTERS` poi stali lo latmo
  TEXT_DOTS = "la .djein. .a do"  ## pa cmene .e pa valsi poi pixra pa denpa sinxa
  WORDS_DOTTED = 5  ## le klani be lo denpa sinxa pe `TEXT_LETTERS` poi pa valsi cu pixra ke'a
  CONSONANTS_PAIR = "ptkflscmxbdgvrzjn"  ## ro zunsna poi le cipra cu merli le jbini be ke'a
  TEXT_COLOURED = "mi noi nelci do cu klama re zarci pu lo nu do cadzu .i la .djan. cusku lu .ui " &
      "ko'a melbi .i mi'o klama le zarci li'u\n\nmi klama le cu"
    ## pa selci'a poi vasru pa linji be ro skari .e pa clani se sitna .e pa srera
  TEXT_PLAIN = "mi klama le zarci"  ## pa selci'a poi cmalu gi'e vasru lo valsi be re skari
  COUNT_PLAIN = 40  ## le klani be lo ju'agri poi zmadu le se viska
  COUNT_BARRED = 60  ## le klani be lo ju'agri poi ponse lo linji be lo selci'a
  SCREENS_JUMPED = [1.5, 2.0, 2.5, 3.0, 3.5, 4.0]
    ## le ni le prenu cu muvdu le papri ta'i le ni clani be le se viska
  SHARES_PAGE = [0.3, 0.6, 1.0]  ## ro stuzi poi le cipra cu muvdu fi ke'a ta'i le pagbu be le papri
  KEYS_TYPED = [cstring("m"), "i", " "]  ## ro lerfu poi zbasu pa cnino pagbu
  SIZE_SCRIPT = 29.0  ## le ni lo lerfu pe la zbalermorna cu barda ta'i `px` to `#2342D4` toi
  (SPREAD_MOST, WHITE_LEAST) = (0.06, 0.18)
    ## le traji nu frica be lo blabi pe le jbini be lo lerfu pe la'o gy. Manri .gy. be'o .e le traji
    ##     cmalu jbini be re tarmi ta'i le pagbu be le ni pa lerfu cu clani
    ##   .i le pamoi cu du `0.116` ne'i le krasi lertai
  TEXT_STEPPED = "mi tavla do le zdani be mi .e le zarci be do .e le mlatu be mi .e le gerku " &
      "be do .e le zdani be do .i do sipna\nmi\n mi\n    mi\n      mi"
    ## re jufra
    ##   .i le pamoi cu clani
    ##   .i le prenu cu fendi le remoi gi'e ciska lo kunti stuzi
  STEPS_STEPPED = [2.0, 6.0, 6.0, 6.0, 6.0]
    ## le krasi be ro linji be le remoi jufra pe `TEXT_STEPPED` ta'i lo kunti stuzi to `#2311` toi
    ##   .i le pamoi jufra cu cfari le zunle
    ##   .i ro drata linji be ri cu cfari vo kunti stuzi ba la'e di'u
  WIDTHS_STEPPED = [cstring("343px"), "600px"]
    ## le ni ganra be le se ciska ne'i pa fonxa .e pa skami
    ##   .i le papri cu fendi le pamoi jufra ne'i ro ri
  INK_SPREAD = 0.1
    ## le traji nu frica be le klani be lo xinmo pe lo cmalu latmo lerfu bei le klani pe `Noto Sans`
  ROOM_SPREAD = 0.6  ## le traji nu frica be pa stuzi ta'i `px` ki'u lo nu le samtci cu rinka
  LINE_LEAST = 10.0  ## le traji cmalu ni pa linji cu dizlo le drata linji ta'i `px`
  WAIT_MOST = 6000  ## lo klani be lo nu le cipra cu denpa pa se tcidu ta'i pa pixra


proc keyed(node: JsObject, code: cstring) {.importjs: "#.dispatchEvent(new KeyboardEvent(" &
  "'keydown', { code: #, altKey: true, bubbles: true, cancelable: true }))".}
  ## danre pa batke .e la'o gy. Alt .gy.
proc escaped(node: JsObject) {.importjs: "#.dispatchEvent(new KeyboardEvent(" &
  "'keydown', { code: 'Escape', key: 'Escape', bubbles: true, cancelable: true }))".}
  ## danre la'o gy. Escape .gy.
proc fromUnits(units: seq[int]): cstring {.importjs: "String.fromCharCode.apply(null, #)".}
  ## le selci'a poi vasru ro lerfu po'u `units`
proc faceLoaded(family: cstring): Future[JsObject] {.importjs:
  "document.fonts.load('60px ' + #, 'a')".}
  ## denpa lo nu le samtci cu tcidu pa lertai
proc inked(text, family: cstring): cstring {.importjs: "(function(t, f) { " &
  "var c = document.createElement('canvas'); c.width = 900; c.height = 140; " &
  "var g = c.getContext('2d'); g.font = '60px ' + f; g.fillText(t, 20, 90); " &
  "return c.toDataURL(); })(#, #)".}
  ## le pixra be `text`
proc inkedOver(text, family: cstring, labels: seq[cstring], share, over: float,
    squeezes: seq[float]): seq[float] {.importjs: "(function(t, f, labels, k, over, steps) { " &
  "var ink = function(t, f, size, feature) { " &
  "var c = document.createElement('canvas'); c.width = 900; c.height = 200; " &
  "c.style.fontFeatureSettings = feature; document.body.append(c); " &
  "var g = c.getContext('2d'); g.font = size + 'px ' + f; g.fillText(t, 20, 120); " &
  "var d = g.getImageData(0, 0, 900, 200).data, rows = []; c.remove(); " &
  "for (var y = 0; y < 200; y++) { var n = 0; " &
  "for (var x = 0; x < 900; x++) n += d[4 * (900 * y + x) + 3]; rows.push(n); } return rows; }; " &
  "var sum = function(rows) { return rows.reduce(function(a, b) { return a + b; }, 0); }; " &
  "var pen = document.createElement('canvas').getContext('2d'); pen.fontKerning = 'none'; " &
  "var wide = function(t, f, size) { pen.font = size + 'px ' + f; " &
  "return pen.measureText(t).width; }; " &
  "var plain = ink(t, f, 60, 'normal'), above = ink(t, f, 60, '\"ss02\"'); " &
  "var top = plain.findIndex(function(n) { return n > 0; }); " &
  "var wanted = labels.map(function(l) { var more = wide(l, f, 60) + 60 * over, " &
  "latin = wide(l, 'Noto Sans', 60 * k), step = steps.find(function(s) { " &
  "return s * latin <= more; }) || steps[steps.length - 1]; " &
  "return step * sum(ink(l, 'Noto Sans', 60 * k, 'normal')); }); " &
  "return [+(sum(plain.slice(top)) === sum(above.slice(top))), sum(above.slice(0, top)), " &
  "sum(wanted)]; })(#, #, #, #, #, #)".}
  ## le du'u `ss02` cu galfi no lerfu .e le klani be lo xinmo pe lo cmalu latmo lerfu .e le klani pe
  ##     `labels` ne'i `Noto Sans`
  ##   .i pa dacti be le pixra cu cpacu le tcila le tarmi be vo'a
  ##   .i pa cmalu poi ganra zmadu le lertarmi be vo'a cu cinla to `SQUEEZES` toi
proc pairsSpaced(letters, family: cstring): seq[float] {.importjs: "(function(s, f) { " &
  "var c = document.createElement('canvas'), g, size = 200; c.width = 400; c.height = 400; " &
  "g = c.getContext('2d', { willReadFrequently: true }); g.font = size + 'px ' + f; " &
  "var wide = function(t) { return g.measureText(t).width; }; " &
  "var side = {}; Array.from(s).forEach(function(a) { g.clearRect(0, 0, 400, 400); " &
  "g.fillText(a, 100, 250); var d = g.getImageData(0, 0, 400, 400).data, rows = []; " &
  "for (var y = 0; y < 400; y++) { var l = Infinity, r = -Infinity; " &
  "for (var x = 0; x < 400; x++) { if (d[4 * (400 * y + x) + 3] > 127) { " &
  "l = Math.min(l, x); r = Math.max(r, x + 1); } } " &
  "rows.push([l - 100, 100 + wide(a) - r]); } side[a] = rows; }); " &
  "var tall = 250 - side.v.findIndex(function(r) { return r[0] < Infinity; }); " &
  "var cap = .42 * tall, means = [], least = Infinity; " &
  "Array.from(s).forEach(function(a) { Array.from(s).forEach(function(b) { " &
  "var more = wide(a + b) - wide(a) - wide(b), sum = 0; for (var y = 0; y < 400; y++) { " &
  "var gap = side[a][y][1] + side[b][y][0]; least = Math.min(least, gap + more); " &
  "if (y < 250 && y >= 250 - tall) sum += Math.min(Math.min(side[a][y][1], cap) + " &
  "Math.min(side[b][y][0], cap), 1.5 * cap); } means.push(sum / tall + more); }); }); " &
  "var mean = means.reduce(function(a, b) { return a + b; }) / means.length; " &
  "return [Math.sqrt(means.reduce(function(a, b) { return a + (b - mean) * (b - mean); }, 0) / " &
  "means.length) / tall, least / tall]; })(#, #)".}
  ## le nu frica be lo blabi pe le jbini be ro re lerfu .e le traji cmalu jbini be lo tarmi
  ##   .i ti merli lo pixra
  ##   .i ku'i `white` pe `tools/letters.nim` cu merli lo tarmi
proc measured(text, family: cstring): float {.importjs: "(function(t, f) { " &
  "var g = document.createElement('canvas').getContext('2d'); g.font = '1000px ' + f; " &
  "return g.measureText(t).width; })(#, #)".}
  ## le ni ganra be `text` ta'i lo me `1000` pagbu be le ni pa lerfu cu barda
proc sized(node: JsObject): float {.importjs: "parseFloat(getComputedStyle(#).fontSize)".}
  ## le ni barda be lo lerfu pe pa dacti
proc chosen(setting, value: cstring) {.importjs:
  "document.querySelector('[data-setting=' + # + '][data-value=' + # + ']').click()".}
  ## danre pa batke be pa se cuxna
proc roomLetters(node: JsObject): float {.importjs: "(function(n) { var c = getComputedStyle(n); " &
  "return parseFloat(c.getPropertyValue('--letters-room')) * parseFloat(c.fontSize); })(#)".}
  ## le canlu poi pa linji cu cpacu ke'a mu'i lo cmalu latmo lerfu ta'i `px`
proc featured(node: JsObject): cstring {.importjs: "getComputedStyle(#).fontFeatureSettings".}
  ## ro tcila be le lertai poi pa dacti cu pilno ke'a
proc paddedAbove(node: JsObject): float {.importjs:
  "parseFloat(getComputedStyle(#).paddingTop)".}
  ## le canlu poi le tanxe be pa dacti cu vasru ke'a le gapru be lo lerfu
proc colourChosen(node: JsObject): cstring {.importjs: "getComputedStyle(#, '::selection').color".}
  ## le skari be lo lerfu poi se cuxna
proc colour(node: JsObject): cstring {.importjs: "getComputedStyle(#).color".}
  ## le skari be lo lerfu pe pa dacti
proc hued(selector: cstring, is_seen = false): seq[int] {.importjs: "(function(q, y) { " &
  "var root = getComputedStyle(document.documentElement), probe = document.createElement('i'); " &
  "document.body.append(probe); var hues = ['pred', 'sumti', 'num', 'tag', 'link'].map(" &
  "function(n) { var full = root.getPropertyValue('--c-' + n), half = 'color-mix(in oklab, ' + " &
  "full + ' 55%, '; return [full, half + 'var(--bg))', half + 'var(--surface))'].map(" &
  "function(c) { probe.style.color = c; return getComputedStyle(probe).color; }); }); " &
  "probe.remove(); " &
  "var counts = hues.map(function() { return 0; }); " &
  "document.querySelectorAll(q + ', ' + q + ' *').forEach(function(e) { " &
  "if (!e.getClientRects().length) return; var r = e.getBoundingClientRect(); " &
  "if (y && (r.bottom <= 0 || r.top >= innerHeight)) return; " &
  "[null, '::before', '::after'].forEach(function(p) { " &
  "var s = getComputedStyle(e, p), t = [s.color, s.backgroundColor, s.backgroundImage, " &
  "s.borderTopColor, s.borderLeftColor].join(' '); hues.forEach(function(h, k) { " &
  "if (h.some(function(c) { return t.includes(c); })) counts[k] += 1; }); }); }); " &
  "return counts; })(#, #)".}
  ## le klani be lo dacti poi se pixra gi'e se skari pa skari be pa klesi be'o ta'i ro skari
  ##   .i pa xadba skari cu se kancu ji'a to `.half` pe `ricysoho/style` toi
  ##   .i va'o lo nu `is_seen` cu jetnu kei lo dacti poi se viska po'o cu se kancu
proc countNearHued(flow: JsObject): int {.importjs: "(Array.from(" &
  "#.querySelectorAll('.unit:not(.off, .no-colours)')).filter(function(u) { " &
  "var r = u.getBoundingClientRect(); return r.bottom > -innerHeight && " &
  "r.top < 2 * innerHeight; }).length)".}
  ## le klani be lo pagbu poi se pixra gi'e jibni le se viska gi'e jarco lo skari
proc drawnSeen(flow: JsObject): seq[int] {.importjs: "(function(f) { var names = 0, pieces = 0; " &
  "f.querySelectorAll('.unit:not(.off)').forEach(function(u) { " &
  "var r = u.getBoundingClientRect(); if (r.bottom <= 0 || r.top >= innerHeight) return; " &
  "names += u.querySelectorAll('.cell b').length; " &
  "pieces += u.querySelectorAll('.cell .fill').length; }); return [names, pieces]; })(#)".}
  ## le klani be lo cmene be lo linji be'o .e le klani be lo tanxe be ri ne'i ro pagbu poi se viska
proc wordSeen(): JsObject {.importjs: "(Array.from(document.querySelectorAll('.editor .w')).find(" &
  "function(w) { return w.getBoundingClientRect().top > innerHeight / 3; }))".}
  ## pa valsi poi se viska
proc topShown(): float {.importjs: "(window.scrollY)".}
  ## le stuzi be le gapru be le se viska ne'i le papri
proc width(node: JsObject): float {.importjs: "#.getBoundingClientRect().width".}
  ## le ni ganra be pa dacti
proc linesStarted(flow: JsObject): seq[float] {.importjs: "(function(f) { var all = [], " &
  "left = f.getBoundingClientRect().left; f.querySelectorAll('.unit').forEach(function(u) { " &
  "var top = -Infinity; u.querySelectorAll('.w').forEach(function(w) { " &
  "var r = w.getBoundingClientRect(); if (r.top > top + 10) { all.push(r.left - left); " &
  "top = r.top; } }); }); return all; })(#)".}
  ## le krasi be ro linji be lo selci'a ta'i `px`
proc left(node: JsObject): float {.importjs: "#.getBoundingClientRect().left".}
proc top(node: JsObject): float {.importjs: "#.getBoundingClientRect().top".}
  ## le gapru be pa dacti
proc widthPlain(node: JsObject, text: cstring): float {.importjs: "(function(n, t) { " &
  "var s = document.createElement('span'), c = getComputedStyle(n); " &
  "s.style.cssText = 'position:absolute;white-space:pre;font-feature-settings:\"calt\" 0'; " &
  "s.style.fontFamily = c.fontFamily; s.style.fontSize = c.fontSize; s.textContent = t; " &
  "document.body.append(s); var w = s.getBoundingClientRect().width; s.remove(); return w; " &
  "})(#, #)".}
  ## le ni ganra be `text` ta'i le lertai be `node` secau ro javni be pa valsi


func family(font: Font): cstring = cstring("'Zbalermorna " & ($font).capitalizeAscii & "'")
  ## le cmene be pa lertai ne'i `CSS`


func toUnits(shown: string): seq[int] =
  ## ro lerfu pe le kevna poi pa mupli cu cmene ke'a
  for name in strutils.splitWhitespace(shown):
    if name == "_": result.add ' '.ord
    elif name == "!": result.add CODE_STRESS
    elif name[0] notin {'a', 'e', 'i', 'o', 'u', 'y', 'A', 'E', 'I', 'O', 'U', 'Y'}:
      result.add CODE_FIRST + LETTERS.find(name[0])
    else:
      for vowel in Vowel:
        if name == $vowel: result.add CODE_VOWEL + vowel.ord
        elif name == ($vowel).toUpperAscii: result.add CODE_FULL + vowel.ord


proc wordNamed(text: string): JsObject =
  ## le dacti be le pamoi valsi poi lerfu `text` .a `null`
  for node in queryAll("#editor .w"):
    if $node.textContent.to(cstring) == text: return node


proc settled() {.async.} =
  ## denpa lo nu le papri cu pixra lo se tcidu pe le ca selci'a
  for k in 0..<WAIT_MOST:
    if not isWaiting() and not isUnread(): return
    await nextFrame()


proc runSuite() {.async.} =
  ## cipra le lertai .e le se cuxna
  report "[Suite] Internal: Letters and colours of editor page"
  var failures = countFailures()

  template ended(name: string) =
    report "  [" & (if countFailures() > failures: "FAILED" else: "OK") & "] " & name
    failures = countFailures()

  # le samtci cu ka'e cusku le selci'a be vo'a pu ro nu denpa po'o
  let script = scriptText()
  forgotten()
  var inks_word: seq[cstring]
  for font in Font:
    discard await faceLoaded(font.family)
    var inks: seq[cstring]
    for (text, shown, _) in EXAMPLES:
      let ink = cstring(text).inked(font.family)
      inks.add ink
      expectThat ink == shown.toUnits.fromUnits.inked(font.family),
          "Latin text draws as letters of its figure: `" & text & "` in " & $font
      expectThat ink != cstring(text).inked("'Noto Sans'") and
          ink != cstring("").inked(font.family), "ink of text is not Latin: `" & text & "`"
    expectThat inks.deduplicate.len == EXAMPLES.len - 1, "only `.i` and `i` draw alike in " & $font
    inks_word.add inks[0]
  expectThat inks_word.deduplicate.len == inks_word.len, "each font draws shapes of its own"
  ended "Each font of page draws Latin text as letters of zbalermorna"

  # lo cmalu latmo lerfu cu gapru ro lerfu gi'e galfi no lerfu
  #   .i le klani be lo xinmo be ri cu mintu le klani pe le latmo lertai
  for font in Font:
    for (text, _, labels) in EXAMPLES:
      let over = cstring(text).inkedOver(font.family, labels.split(' ').mapIt(cstring(it)),
          SHARE_SPELLED, SHARE_OVER, SQUEEZES.toSeq)
      expectThat over[0] == 1, "small letters change no letter under them: `" & text & "` in " &
          $font
      expectThat abs(over[1] / over[2] - 1) < INK_SPREAD, "small letters over `" & text &
          "` have ink of `" & labels & "` in " & $font & "; got `" & $over[1] & "` for `" &
          $over[2] & "`"
  ended "Each font draws small Latin letters over its letters, and changes none of them"

  # re sirji mlana cu binxo lo ka darno zmadu to `spaced` toi
  #   .i ku'i re kalri mlana cu binxo lo ka jibni zmadu
  #   .i pa karsna poi cpana na galfi le jbini be lo zunsna
  let
    manri = Font.Manri.family
    spread = cstring(CONSONANTS_PAIR).pairsSpaced(manri)
  func change(pair: string): float =
    ## le cenba be le jbini be re lerfu
    cstring(pair).measured(Font.Manri.family) - cstring(pair[0..0]).measured(Font.Manri.family) -
        cstring(pair[1..1]).measured(Font.Manri.family)
  expectThat spread[0] <= SPREAD_MOST and spread[1] >= WHITE_LEAST, "white between letters of " &
      "Manri is even, and no two touch; got `" & $spread & "`"
  expectThat "gg".change > 50 and "pb".change < 0, "two stems part and two slants close up; got `" &
      $"gg".change & "` and `" & $"pb".change & "`"
  expectThat abs(cstring("gaga").measured(manri) - cstring("gg").measured(manri)) < 0.5,
      "vowel over letter leaves gap of its letters"
  ended "Letters of Manri stand with even white between them"

  wiredPage()
  started(script)
  let editor = node("#editor")
  editor.focused
  selected(0, current().text.len)
  editor.inputted("insertText", TEXT_LETTERS)
  editor.unfocused
  await settled()
  await nextFrame()
  let
    tops = queryAll("#editor .w").mapIt(it.top)
    text_latin = editor.textContent.to(cstring)
    (font_latin, size_latin) = (wordNamed("tavla").family, wordNamed("tavla").sized)
  editor.keyed("KeyZ")
  await settled()
  await nextFrame()
  expectThat editor.textContent.to(cstring) == text_latin and current().text == TEXT_LETTERS,
      "text stays Latin letters, which copy and search read"
  expectThat ($storedAt(KEY_SETTINGS)).contains(LINE_LETTERS), "browser keeps line that start reads"
  for name in ["tavla", "citka", "la", "i"]:
    expectThat ("Zbalermorna " & ($FONT_FIRST).capitalizeAscii) in $wordNamed(name).family,
        "word takes letters of first font: " & name
    expectThat abs(wordNamed(name).sized - SIZE_SCRIPT) < 0.01,
        "letters of word are larger: " & name
  for (name, shown) in NAMES:
    let
      word = wordNamed(name)
      (width, wanted) = (word.width, word.widthPlain(shown.toUnits.fromUnits))
    expectThat abs(width - wanted) < 0.1, "name and loanword take full vowels: `" & name &
        "` is `" & $width & "` wide for `" & $wanted & "`"
  for name in WORDS_LATIN:
    expectThat wordNamed(name).family == font_latin and
        abs(wordNamed(name).sized - size_latin) < 0.01, "text that is not Lojban stays Latin, " &
        "and keeps its size: " & name
  ended "Setting draws words in zbalermorna, and keeps text and foreign words Latin"

  # le valsi cu pixra pa denpa sinxa
  #   .i se ki'u bo le ciska denpa sinxa cu ganra no da gi'e na se viska
  let
    space = node("#editor .tx:not(.dotted)")
    dotted = queryAll("#editor .tx.dotted")
  expectThat dotted.len == WORDS_DOTTED, "dot before vowel goes into word; got " & $dotted.len
  for host in dotted:
    let
      text = $host.textContent.to(cstring)
      wanted = space.widthPlain(cstring(text.replace(".", "")))
    expectThat abs(host.width - wanted) < 0.1, "dot that word draws takes no place of its own; `" &
        text & "` is `" & $host.width & "` wide for `" & $wanted & "`"
    expectThat host.colour == "rgba(0, 0, 0, 0)", "dot that word draws hides; got `" &
        $host.colour & "`"
  for host in queryAll("#editor .tx:not(.dotted)"):
    expectThat host.colour != "rgba(0, 0, 0, 0)", "dot beside name stays in sight"
  ended "Dot before vowel stands in its word once"

  # ro lertai cu basti le drata secau lo nu galfi le selci'a
  #   .i ca lo nu le papri cu jarco lo latmo lerfu kei pa nu cuxna pa lertai cu galfi no dacti
  for font in Font:
    chosen("font", cstring($font))
    await settled()
    await nextFrame()
    expectThat ($wordNamed("tavla").family).contains(($font).capitalizeAscii) and
        editor.textContent.to(cstring) == text_latin, "button puts text into its font: " & $font
    expectThat ($storedAt(KEY_SETTINGS)).contains(font.lined), "browser keeps font: " & $font
  ended "Each button of font draws text in its font, and leaves text as it was"

  # ro linji cu cpacu le canlu be lo cmalu latmo lerfu le gapru be vo'a to `#2398` toi
  #   .i no valsi cu muvdu le zunle .a le pritu
  #   .i ro dacti pe pa linji cu muvdu le dizlo le mintu ni darno
  editor.keyed("KeyG")
  await settled()
  await nextFrame()
  for font in Font:
    chosen("font", cstring($font))
    await settled()
    await nextFrame()
    func places(): seq[tuple[top, left, width: float]] =
      ## le stuzi ne'i le papri .e le ni ganra be ro valsi .e ro linji .e ro glico valsi
      ##   .i le papri cu muvdu ki'u lo nu le linji be le korbi cu stali le stuzi be vo'a
      {.cast(noSideEffect).}: queryAll("#editor .w, #editor .cell i, #editor .ann").mapIt(
          (it.top + topShown(), it.left, it.width))
    let
      before = places()
      room = wordNamed("tavla").roomLetters
      top_held = wordNamed("weekend").top  # ri cu romoi linji gi'e vasru le korbi
    # lo latmo valsi cu dizlo zmadu ne'i le mintu linji ki'u lo nu ri cmalu
    var lines: seq[float]
    for top in queryAll("#editor .w").mapIt(it.top + topShown()).sorted:
      if lines.len == 0 or top - lines[^1] > LINE_LEAST: lines.add top
    editor.keyed("KeyA")
    await settled()
    await nextFrame()
    let after = places()
    expectThat room > 2 and lines.len > 2, "font needs room over its letters: " & $font
    expectThat "ss02" in $wordNamed("tavla").featured and "ss02" notin
        $wordNamed("weekend").featured, "words take small letters, and foreign text none"
    expectThat after.mapIt((it.left, it.width)) == before.mapIt((it.left, it.width)),
        "no word gets wider, and none moves sideways: " & $font
    for k, (top, _, _) in before:
      let wanted = room * float(lines.countIt(it <= top + 1))
      expectThat abs(after[k].top - top - wanted) < ROOM_SPREAD, "line takes room over its " &
          "letters, and all that hangs on it follows; got `" & $(after[k].top - top) &
          "` for `" & $wanted & "` in " & $font
    expectThat editor.textContent.to(cstring) == text_latin, "text stays as it was: " & $font
    expectThat abs(wordNamed("weekend").top - top_held) < 1, "line of caret keeps its height in " &
        "view; got `" & $wordNamed("weekend").top & "` for `" & $top_held & "` in " & $font
    editor.keyed("KeyA")
    await settled()
    await nextFrame()
    expectThat places() == before, "second press gives each line its height back: " & $font
  editor.keyed("KeyG")
  ended "Small Latin letters give each line room, and move no word sideways"
  editor.keyed("KeyZ")
  await settled()
  await nextFrame()
  expectThat wordNamed("tavla").family == font_latin and
      queryAll("#editor .w").mapIt(it.top) == tops,
      "second press brings Latin letters back, each word at its height"
  chosen("font", cstring($FONT_FIRST))
  await nextFrame()
  expectThat wordNamed("tavla").family == font_latin and
      queryAll("#editor .w").mapIt(it.top) == tops, "font changes no Latin letter"
  ended "Latin letters come back at their height, and no choice of font changes them"

  # no skari cu sinxa pa klesi ba lo nu le prenu cu mipri lo skari
  #   .i ro se viska cu cenba ca le nu danre gi'e muvdu no da
  #   .i pa srera cu stali lo ka xunre
  editor.focused
  selected(0, current().text.len)
  editor.inputted("insertText", TEXT_COLOURED)
  await settled()
  await nextFrame()
  discard wordNamed("nelci").click()
  await settled()
  await nextFrame()

  # le tanxe be pa srera cu vasru lo cmalu latmo lerfu
  #   .i ro cmalu lerfu cu stali lo ka se viska ca lo nu se cuxna
  let (stop, word) = (node("#editor .w.stop"), wordNamed("nelci"))
  for chord in ["KeyZ", "KeyA"]: editor.keyed(cstring(chord))
  await settled()
  await nextFrame()
  expectThat stop.roomLetters > 2 and abs(stop.paddedAbove - stop.roomLetters) < 0.01,
      "box of mistake holds small letters over its word; got `" & $stop.paddedAbove & "` for `" &
      $stop.roomLetters & "`"
  # le samtci cu cusku le skari be pa drata valsi ki'u lo nu le javni cu cpedu le skari be ro valsi
  expectThat queryAll("#editor .w, #editor .tx").anyIt(it.colour == word.colourChosen),
      "selection keeps colour of text, so small letters stay in sight; got `" &
      $word.colourChosen & "`"
  for chord in ["KeyA", "KeyZ"]: editor.keyed(cstring(chord))
  await settled()
  await nextFrame()
  expectThat stop.paddedAbove == 0, "box of mistake is as it was"
  ended "Box of mistake holds small letters, and selection hides none of them"

  let
    (hues, hues_side) = (cstring("#editor").hued, cstring("#side").hued)
    places = queryAll("#editor .w, #editor .cell i").mapIt((it.top, it.width))
    red = node("#editor .w.stop").colour
  expectThat hues.allIt(it > 0), "text shows colour of each kind at first; got `" & $hues & "`"
  expectThat hues_side.foldl(a + b) > 0, "card shows colour of its word; got `" & $hues_side & "`"
  editor.keyed("KeyK")
  expectThat cstring("#editor").hued(is_seen = true).foldl(a + b) == 0 and
      cstring("#side").hued.foldl(a + b) == 0, "key takes each colour off text in view and card " &
      "in its own task; got `" & $cstring("#editor").hued(is_seen = true) & "` and `" &
      $cstring("#side").hued & "`"
  expectThat node("#editor .w.stop").colour == red, "mistake stays red"
  await settled()
  await nextFrame()
  expectThat queryAll("#editor .w, #editor .cell i").mapIt((it.top, it.width)) == places,
      "no word and no bar moves as colours go"
  expectThat cstring("#editor").hued.foldl(a + b) == 0, "parts near view follow with no key"
  selected(0, 0)
  for key in KEYS_TYPED: editor.inputted("insertText", key)
  await settled()
  await nextFrame()
  expectThat cstring("#editor").hued.foldl(a + b) == 0, "new words show no colour of kind either"
  for k in KEYS_TYPED: editor.inputted("deleteContentBackward", "")
  await settled()
  discard node("#palette-open").click()
  expectThat cstring("#about").hued.foldl(a + b) == 0, "list of colours is shut at first"
  discard node("#about summary").click()
  await nextTask()
  await nextFrame()
  expectThat cstring("#about").hued.allIt(it > 0), "list that explains colours keeps them"
  discard node("#about summary").click()
  node("#palette-input").typed("klama")
  soughtNow()
  expectThat queryAll("#palette-list .title").len > 0 and
      cstring("#palette-list").hued.foldl(a + b) == 0, "words that search finds show none"
  discard node("#palette-open").click()
  editor.keyed("KeyK")
  await settled()
  await nextFrame()
  expectThat cstring("#editor").hued.allIt(it > 0), "second press brings colours back"
  ended "Colours of kinds go and come with one key, and no word of text in view moves"

  # ca lo clani se ciska ro se viska po'o cu cenba ca le nu danre to `coloured` toi
  #   .i ki'u bo le skami da'i cu pixra ro pagbu ca pa pixra ze'a lo zmadu be `8.33 ms`
  selected(0, current().text.len)
  editor.inputted("insertText", cstring(TEXT_COLOURED & ("\n\n" & TEXT_PLAIN).repeat(COUNT_PLAIN)))
  await settled()
  for top in [0.0, heightPage(), 0.0]:
    scrolledTo(top)
    await nextFrame()
    await nextFrame()
    await settled()
  expectThat cstring("#editor").hued(is_seen = true).allIt(it > 0), "long text shows colours again"
  editor.keyed("KeyK")
  expectThat cstring("#editor").hued(is_seen = true).foldl(a + b) == 0,
      "key takes each colour off parts in view in its own task"
  expectThat cstring("#editor").hued.foldl(a + b) > 0 and
      node("#editor .flow").countNearHued > 0, "parts out of view wait for a later task"
  await settled()
  expectThat node("#editor .flow").countNearHued == 0, "parts near view follow before any scroll"
  for share in SHARES_PAGE:
    scrolledTo(share * heightPage())
    await nextFrame()
    await nextFrame()
    await settled()
    expectThat cstring("#editor").hued(is_seen = true).foldl(a + b) == 0,
        "part that comes into view shows no colour of kind, at `" & $share & "` of page"
  editor.keyed("KeyK")
  scrolledTo(0)
  await nextFrame()
  await nextFrame()
  await settled()
  expectThat cstring("#editor").hued(is_seen = true).allIt(it > 0), "parts take their colours back"
  ended "Key changes colours of parts in view at once, and each other part after it"

  # pa pagbu poi surla cu cpacu ro cmene be vo'a ca lo nu ri binxo lo se viska to `relooked` toi
  #   .i pa karda poi kalri cu cenba le ni ganra gi'e vimcu ro cmene be ri
  #   .i re nu danre le batke pe lo linji cu zbasu ro linji za'u re'u
  selected(0, current().text.len)
  editor.inputted("insertText", cstring(repeat(TEXT_COLOURED & "\n\n", COUNT_BARRED)))
  editor.unfocused
  await settled()
  for screens in SCREENS_JUMPED:
    let top = SHARES_PAGE[0] * heightPage()
    for near in countdown(SCREENS_JUMPED.len, 0):
      # ro pagbu poi se viska ba le nu danre pu se pixra
      scrolledTo(top + float(near) * heightShown())
      await nextFrame()
      await nextFrame()
      await settled()
    discard wordSeen().click()
    await nextFrame()
    await nextFrame()
    await settled()
    editor.keyed("KeyK")
    await settled()
    scrolledTo(topShown() + screens * heightShown())
    await nextFrame()
    await nextFrame()
    await settled()
    let drawn = node("#editor .flow").drawnSeen
    for _ in 0..<2:
      editor.keyed("KeyR")
      await nextFrame()
      await settled()
    let wanted = node("#editor .flow").drawnSeen
    expectThat drawn == wanted and wanted.allIt(it > 0), "part that comes into view after key " &
        "has each name and each piece of its bars, `" & $screens & "` screens on; got `" &
        $drawn & "` for `" & $wanted & "`"
    editor.escaped
    await nextFrame()
    await settled()
  ended "Part that rests as colours go shows each bar whole once it comes into view"

  # pa kunti stuzi pe la zbalermorna cu ganra zmadu le latmo
  #   .i se ki'u bo da'i vo stuzi pe lo latmo lerfu cu simsa re stuzi to `#2311` toi
  editor.focused
  selected(0, current().text.len)
  editor.inputted("insertText", TEXT_STEPPED)
  editor.unfocused
  editor.keyed("KeyZ")
  for width in WIDTHS_STEPPED:
    editor.style.width = width
    await nextFrame()
    await settled()
    await nextFrame()
    let
      starts = node("#editor .flow").linesStarted
      space_wide = wordNamed("do").widthPlain(" ")
      count_wrapped = starts.len - 1 - STEPS_STEPPED.len
      steps = @[0.0] & newSeqWith(max(0, count_wrapped), 4.0) & @STEPS_STEPPED
    expectThat count_wrapped > 0 and zip(starts, steps).allIt(
        abs(it[0] - it[1] * space_wide) <= 0.5 * it[1] + 0.5), "line stands as many spaces " &
        "deep as its place says, and spaces that person typed count toward that; got `" &
        $starts & "` with space of `" & $space_wide & "` in " & $width
  editor.style.width = ""
  ended "Continued line of zbalermorna stands four of its own spaces deep"

  # le kunti stuzi pe re denpa sinxa cu vasru pa denpa sinxa poi pagbu pa cmene
  #   .i se ki'u bo le pamoi po'o cu se jarco
  editor.focused
  selected(0, current().text.len)
  editor.inputted("insertText", TEXT_DOTS)
  editor.unfocused
  await settled()
  await nextFrame()
  let
    hosts = queryAll("#editor .tx").filterIt('.' in $it.textContent.to(cstring))
    texts = hosts.mapIt($it.textContent.to(cstring))
  expectThat texts == @[" .", ". ", "."], "each dot has place of its own; got `" & $texts & "`"
  expectThat hosts.mapIt(it.colour == "rgba(0, 0, 0, 0)") == @[false, false, true],
      "both dots of name stay in sight, and dot before vowel hides"
  editor.keyed("KeyZ")
  await settled()
  await nextFrame()
  ended "Dot of name stays in sight beside dot that next word draws"

  # le selci'a poi le papri cu jarco ke'a pu lo nu le samtci cu cfari cu ponse le mintu lerfu
  for font in Font:
    storedTo(KEY_SETTINGS, cstring(TEXT_FIRST.written(CHOICES_FIRST, CHOICES_FIRST.picked(
        Action.Letters, "zbalermorna").picked(Action.Font, $font))))
    editor.innerHTML = cstring(plain("mi tavla"))
    openedAgain()
    expectThat ($node("#editor .early").family).contains(($font).capitalizeAscii),
        "text before script takes font that person chose: " & $font
  for (written, is_chosen) in [("(letters latin)\n# " & LINE_LETTERS, false),
      ("(letters latin) # or " & LINE_LETTERS, false), ("  " & LINE_LETTERS & "  # mine", true)]:
    storedTo(KEY_SETTINGS, cstring(written))
    editor.innerHTML = cstring(plain("mi tavla"))
    openedAgain()
    expectThat ("Zbalermorna" in $node("#editor .early").family) == is_chosen,
        "line that person wrote by hand chooses letters, and comment does not: `" & written & "`"
  for is_spelled in [true, false]:
    storedTo(KEY_SETTINGS, cstring(LINE_LETTERS & "\n" & (if is_spelled: LINE_SPELLING else: "")))
    editor.innerHTML = cstring(plain("mi tavla"))
    openedAgain()
    expectThat ("ss02" in $node("#editor .early").featured) == is_spelled,
        "text before script has small Latin letters only where person chose them"
  forgotten()
  editor.innerHTML = cstring(plain("mi tavla"))
  openedAgain()
  expectThat "Zbalermorna" notin $node("#editor .early").family, "first text is Latin"
  ended "Page opens in letters that person chose"
  reportEnd(if countFailures() > 0: 1 else: 0)


# le cipra cu fasnu ne'i le papri
if DOCUMENT.jsTypeOf != "undefined":
  initReporter()
  discard runSuite()
