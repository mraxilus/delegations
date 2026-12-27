## cipra le pixra be lo tricu to `src/browser/draw.nim` toi ne'i le jbezba
##   .i le cipra cu cipra lo du'u ro valsi cu selxra pa karda ta'i le porsi pe le selci'a
##   .i ro tanxe pe pa pinpoi cu sepli
##   .i ro jonli'i cu pencu no tanxe
##   .i ro stuzi cu klani lo mulna'u `pixel`
##   .i lo srejge cu selxra ta'i le papri
##
## ni'o le cipra pe le papri cu cipra lo du'u le papri cu jarco le mitxra ne'i `JavaScript` to
##     `tests/browser/suite_layers.nim` toi
##   .i lo flalu cu tcidu ro boi bimoi se ciska pe lo selci'agri
##   .i le jbezba cu tcidu ro le selci'a ta'i lo nu tcidu le mulselci'a
##   .i lo flalu cu tcidu ji'a le selci'a be fi `NIF` be'o poi le jbezba cu dunda ke'a

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strutils, unittest]

import crier
import ricysoho/[nif, nif_read, prose, tanru, terms]

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/browser/draw {.all.}
from ../../src/browser/editor import LINE_DEEP, rawLine


const  # lo stodi pe le cipra pe le pixra
  STEP_CORPORA = 8  ## lo du'u lo flalu cu tcidu ro boi xo kau moi se ciska pe lo selci'agri
  COUNT_TEXTS_LEAST = 200
    ## lo du'u lo flalu cu tcidu su'o xo kau selci'a
    ##   .i lo flalu pu tcidu 243 selci'a ca lo nu le cipra cu se jmina
  EXAMPLE_ERROR = (
    # `CLL 6.2`
    text: "mi klama le .i ko",  # zo le krasi pa sumti poi no valsi cu fanmo ke'a
    head: "srera · i",
    rule: "nitcu sumti-tail",
  )
    ## pa selci'a .e lo selsku be le tanxe pe le selci'a
    ##   .i le gerna cu sisti bu'u zo .i noi zvati lo stuzi pe li 13 ku'o ne'i `sumti-6` noi du le
    ##       javni pe li 97
    ##   .i le tanxe cu cusku le valsi poi zvati le stuzi ku'o .e le javni poi le gerna cu denpa
    ##       ke'a
    ##   .i le cmene be le tanxe cu du pa sampu jufra poi `ricysoho` cu dunda ke'a
  EXAMPLES_GROUP = [
    (text: "lo mlatu cu cu klama", group: GroupNotice.Manual, head: "srera · cu",
        rule: "nitcu bridi-tail"),  # lo valsi cu na ka'e drani le selci'a
    (text: "mi klama ku'o do", group: GroupNotice.Manual, head: "srera · ku'o",
        rule: "nitcu selbri-4 tail-terms"),  # `NIF` cu ciska `h` lo stuzi be `'`
    (text: "mi klama le", group: GroupNotice.Incomplete, head: "na mulno · 11",
        rule: "nitcu sumti-tail"),  # lo valsi poi ba se ciska cu ka'e mulgau le selci'a
  ]
    ## lo selci'a ce'o le se jdice ce'o lo selsku be le tanxe pe le srejge
    ##   .i va'o lo nu le gerna cu sisti bu'u le fanmo be le selci'a kei le srejge cu na mulno
  TEXTS_DEEP = [
    (text: "lo " & "nu ".repeat(28) & "klama", head: "srera · klama"),
    (text: "lo " & "nu ".repeat(27) & "broda be do", head: "srera · do"),
    (text: "mi cusku " & "lu ".repeat(30) & "coi", head: "srera · lu"),
  ]
    ## lo selci'a poi du'e gensu'a cu vasru pa stuzi pe ke'a ku'o .e lo selsku be le tanxe
    ##   .i 27 me zo nu cu se tcidu ne'i le pamoi to `DEPTH_MOST` pe `grammar.nim` toi
    ##   .i le stuzi pe le remoi cu zvati ba le romoi valsi
    ##   .i le cimoi cu vasru za'u 26 nu sitna poi no da fanmo to `NESTS_MOST` pe `grammar.nim` toi
  WIDTH_WINDOW = 200  ## le ni ganra be le pagbu be le pixra poi le cipra cu cpedu ke'a
  STEP_WINDOW = 150  ## lo ni darno be re pagbu poi le cipra cu cpedu ke'a
  COUNT_WINDOWS_LEAST = 1000  ## lo du'u le cipra cu cpedu su'o xo kau pagbu to `IX.3` toi
  TEXT_TYPED = "lo mlatu cu klama lo zarci"
    ## pa selci'a poi drani
    ##   .i ro krasi be ke'a poi fanmo pa valsi cu vasru no srera
  EXAMPLES_REFUSED = [
    ("zei mi klama", GroupNotice.Manual),  # zo zei cu jorne no valsi poi lidne ri
    ("si mi klama", GroupNotice.Manual),  # zo si cu vimcu no da
    ("bu mi", GroupNotice.Manual),
    ("lo'u le'u", GroupNotice.Manual),  # zo lo'u cu sitna no da
    ("ba'e xau klama", GroupNotice.Manual),  # no liste cu vasru zo xau
    ("li 3.1,4 du", GroupNotice.Manual),  # le porsi be lo valsi cu to'e curmi
    ("mi zei", GroupNotice.Incomplete),  # zo zei cu denpa lo valsi
    ("mi klama ba'e", GroupNotice.Incomplete),
    ("mi klama sa", GroupNotice.Incomplete),
    ("mi cusku zo", GroupNotice.Incomplete),  # zo zo cu denpa le valsi poi ri sitna ke'a
    ("mi cusku lo'u .i mi klama", GroupNotice.Incomplete),  # zo le'u ka'e fanmo le nu sitna
    ("mi klama su do", GroupNotice.Note),  # zo su cu vimcu ro da poi lidne ri
    ("mi klama si do fa'o ko", GroupNotice.Note),  # zo fa'o cu fanmo le se ciska
  ]
    ## lo selci'a ce'o le se jdice be ro pagbu poi no genvla cu vasru ke'a
    ##   .i le se jdice cu se krinu le velru'e .e le stuzi pe le pagbu

  WORD_LONG = "mlatu zei cmalu zei gerku"
    ## pa genvla poi zmadu le ni lerfu poi pa karda cu ka'e cusku ke'a to `LETTERS_MOST` toi
  CARDS_KEPT = [
    ("mi cusku zoi gy. aha gy.", @["zoi gy aha gy", "ZOI", "9–23"]),
    ("mi klama le za'i", @["za'i", "NU", "12–16"]),
    ("xqhz mi klama", @["xqhz", "Stream · Letter", "0–4"]),
    ("ba'e zoi gy. aha gy.", @["ba'e zoi gy ah…", "ZOI", "0–19"]),
    ("zoi .y'y. aha .y'y.", @["zoi y'y aha y'y", "ZOI", "0–18"]),
  ]
    ## lo selci'a ce'o ro linji be pa karda pe ri
    ##   .i le pamoi .e le cimoi cu vasru lo lerfu po'u `h`
    ##   .i le remoi cu jarco lo valsi poi `'` cu basti `h` ne'i ke'a
  HINTS: array[10, tuple[text, word: string, reason: proc(language: Language): string {.nimcall,
      noSideEffect.}]] = [
    ("lo mlatu cu cu klama", "cu", (func(l: Language): string = l.stopped(["bridi-tail"]))),
    ("mi klama ku ku", "ku", (func(l: Language): string = l.stopped(["selbri-4", "tail-terms"]))),
    ("mi klama le", "le", (func(l: Language): string = l.ended(["sumti-tail"]))),
    ("le le bu", "le bu", (func(l: Language): string = l.ended(["sumti-tail-1"]))),
    ("mi klama le xqz", "le", (func(l: Language): string = l.ended(["sumti-tail"]))),
    ("lo " & "nu ".repeat(28) & "klama", "klama",
        (func(l: Language): string = l.refused(RefusalText.Depth, none(Refusal)))),
    ("xqz mi klama", "xqz",
        (func(l: Language): string = l.refused(RefusalText.Stream, some(Refusal.Letter)))),
    ("xqzxqzxqzxqzxqzxqz mi klama", "xqzxqzxqzxqzxqzxqz",
        (func(l: Language): string = l.refused(RefusalText.Stream, some(Refusal.Letter)))),
    ("mi klama le si si si", "mi klama le si si si",
        (func(l: Language): string = l.refused(RefusalText.Erasure, none(Refusal)))),
    ("ba'e xau klama", "ba'e xau",
        (func(l: Language): string = l.refused(RefusalText.Selmaho, none(Refusal)))),
  ]
    ## lo selci'a ce'o le valsi poi pamoi le selci'a be lo srera ce'o le jufra poi bavla'i ri
    ##   .i le jufra cu krasi `terms.nim` pe `ricysoho` to `REASONS_WORD` .e `stopped` toi


type ReadingDrawn = tuple[key: string, nif: string, module: ModuleNif]
  ## pa selci'a pe lo selci'agri ta'i lo nu lo flalu cu tcidu
  ##   .i le ckiku .e le selci'a be fi `NIF` be'o poi le jbezba cu dunda ke'a ku'o .e ro jgena be ri


func drawings(module: ModuleNif, language: Language): seq[PartDrawn] =
  ## le pixra be ro pagbu ta'i le porsi
  let whole = module.whole(module.parts)
  for k in module.parts: result.add module.laidOut(k, whole, language)


func drawings(text: string, language: Language): seq[PartDrawn] =
  ## le pixra be ro pagbu be pa jboselci'a
  readTextParts(text).reading.toNifParts.readModule.drawings(language)


func places(text: string, language: Language): seq[Place] =
  ## ro selpu'i be ro pagbu be pa jboselci'a
  for drawing in text.drawings(language): result.add drawing.places


func svgs(text: string, language: Language): string =
  ## le selci'a be ro pixra be pa jboselci'a be'o ta'i le porsi
  for drawing in text.drawings(language): result.add drawing.svg


func count(places: seq[Place], group: GroupNotice): int =
  ## le klani be lo srera .a lo pagbu poi no genvla cu vasru ke'a vu'o poi se jdice `group`
  ##   .i pa karda pe pa valsi poi zvati pa srera cu na se kancu ki'u lo nu le tanxe cu se kancu
  places.countIt(it.group == some(group) and it.kind in {KindPlace.Error, KindPlace.Unread})


func readPool(): seq[ReadingDrawn] =
  ## tcidu ro boi bimoi se ciska pe lo selci'agri ta'i lo nu tcidu le mulselci'a
  ##   .i ro le selci'a cu se kansa le selci'a be fi `NIF` be'o pe vo'a .e ro jgena be ri
  let texts = textsCorpora()
  for k in countup(0, texts.high, STEP_CORPORA):
    let nif = readTextParts(texts[k][1]).reading.toNifParts
    result.add (texts[k][0], nif, nif.readModule)


func countLeaves(module: ModuleNif, k: int, is_unread: bool): int =
  ## le klani be lo genvla .a lo pagbu poi no genvla cu vasru ke'a be'o poi `k` cu vasru ke'a
  if module.nodes[k].kind != KindNif.Compound: return 0
  let children = module.children(k)
  if children.len > 0 and module.nodes[children[^1]].kind == KindNif.Literal:
    return ord(is_unread == (module.text(k) == "rivbi"))
  for child in children: result += module.countLeaves(child, is_unread)


type Rectangle = tuple[x, y, width, height: int]
  ## pa tanxe pe `SVG`
  ##   .i lo kojna cu lidne lo ni barda


func attribute(element, name: string): string =
  ## dunda lo selvau be pa ckaji pe pa pagbu pe `SVG`
  let opening = element.find(" " & name & "=\"") + name.len + 3
  element[opening ..< element.find('"', opening)]


func number(element, name: string): int =
  ## dunda lo selvau be pa ckaji pe pa pagbu pe `SVG` ta'i pa mulna'u
  element.attribute(name).parseInt


func isEntered(box: Rectangle, a, b: (int, int)): bool =
  ## jdice lo du'u pa pagbu be pa jonli'i be'o poi pinta ja sraji cu klama lo nenri be le tanxe
  ##   .i le korbi be le tanxe cu na pagbu le nenri
  let
    (left, right) = (min(a[0], b[0]), max(a[0], b[0]))
    (top, bottom) = (min(a[1], b[1]), max(a[1], b[1]))
  left < box.x + box.width and right > box.x and top < box.y + box.height and bottom > box.y


func marked(svg: string): seq[string] =
  ## fendi le selci'a pe `marks` ro selpu'i be ri
  ##   .i ro selpu'i cu du pa jonli'i .a pa girzu pe `g`
  var at = 0
  while at < svg.len:
    let ending =
      if svg.continuesWith("<g", at): svg.find("</g>", at) + 4
      else: svg.find("/>", at) + 2
    result.add svg[at ..< ending]
    at = ending


func isTouching(mark: string, view: Slice[int]): bool =
  ## jdice lo du'u pa selpu'i cu pencu le ganra pagbu `view` ja'i ro namcu poi se ciska
  ##   .i pa tanxe .a pa jonli'i cu ponse le ganra pagbu be vo'a
  ##   .i le selci'a pe pa selpu'i cu zvati le tanxe be le selpu'i .a le jonli'i be le selpu'i
  var (first, last) = (int.high, int.low)
  for element in mark.split('<'):
    var numbers: seq[int]
    if element.startsWith("rect "):
      numbers = @[element.number("x"), element.number("x") + element.number("width")]
    elif element.startsWith("line "): numbers = @[element.number("x1"), element.number("x2")]
    elif element.startsWith("polyline "):
      for pair in element.attribute("points").splitWhitespace:
        numbers.add pair.split(',')[0].parseInt
    for number in numbers: (first, last) = (min(first, number), max(last, number))
  first <= view.b and last >= view.a


let POOL = readPool()
  ## lo selci'a poi lo flalu cu tcidu ke'a
  ##   .i le selci'a cu se tcidu pa roi



suite "Internal: Drawing of tree":
  test "Each unit and each part that no unit holds draws one card, in order of its bytes":
    check POOL.len >= COUNT_TEXTS_LEAST
    for reading in POOL:
      for n, drawn_part in reading.module.drawings(Language.Lojban):
        let
          part = reading.module.parts[n]
          cards = drawn_part.places.filterIt(it.kind in {KindPlace.Word, KindPlace.Unread})
          starts = cards.mapIt(it.lines[2].split("–")[0].parseInt)
        check starts == starts.sorted
        for (kind, is_unread) in [(KindPlace.Word, false), (KindPlace.Unread, true)]:
          check cards.countIt(it.kind == kind) == reading.module.countLeaves(part, is_unread)


  test "Boxes of one row hold disjoint columns, a column apart, each over its own columns":
    for reading in POOL:
      for drawn_part in reading.module.drawings(Language.Lojban):
        var rows: seq[seq[Place]]
        for place in drawn_part.places:
          if place.height == 0: continue
          while rows.len <= place.height: rows.add @[]
          rows[place.height].add place
          check columnX(place.first) <= place.x and place.x <= columnX(place.last)
        for row in rows:
          let sorted = row.sortedByIt(it.first)
          for k in 1 ..< sorted.len:
            check sorted[k - 1].last < sorted[k].first
            check sorted[k].x - sorted[k - 1].x >= COLUMN

  test "Each edge passes clear of each box, and meets boxes at its two ends alone":
    for reading in POOL:
      for drawn_part in reading.module.drawings(Language.Lojban):
        let svg = drawn_part.svg
        var
          boxes: seq[Rectangle]
          edges: seq[seq[(int, int)]]
        for element in svg.split('<'):
          if element.startsWith("rect "):
            boxes.add (element.number("x"), element.number("y"), element.number("width"),
                element.number("height"))
          elif element.startsWith("line "):
            edges.add @[(element.number("x1"), element.number("y1")),
                (element.number("x2"), element.number("y2"))]
          elif element.startsWith("polyline "):
            var points: seq[(int, int)]
            for pair in element.attribute("points").splitWhitespace:
              let numbers = pair.split(',')
              points.add (numbers[0].parseInt, numbers[1].parseInt)
            edges.add points
        for edge in edges:
          for k in 1 ..< edge.len:
            for box in boxes: check not box.isEntered(edge[k - 1], edge[k])

  test "Each number of drawing is whole pixels, so native and JavaScript builds write it alike":
    for reading in POOL:
      let svg = reading.module.drawings(Language.Lojban).mapIt(it.svg).join
      for attribute in ["x=\"", "y=\"", "width=\"", "height=\"", "points=\""]:
        var at = svg.find(attribute)
        while at >= 0:
          let
            opening = at + attribute.len
            value = svg[opening ..< svg.find('"', opening)]
          check value.allCharsInSet(Digits + {' ', ',', '-'})
          at = svg.find(attribute, opening)

  test "Box names rule as its tag gives it, then outermost rule of chain, its number and count":
    var lines: seq[seq[string]]
    for place in "mi klama".places(Language.Lojban):
      if place.kind == KindPlace.Rule: lines.add place.lines
    check @["sumti-6", "… terms 80 (11)"] in lines  # le krasi be `draw.nim` to le cmene po'o toi
    check @["sentence", "… text 0 (9)"] in lines  # selkra `text` pe li 0 gi'e vasru so javni


  test "Error node draws box at byte grammar stops, naming its rule and what it needs":
    let places = EXAMPLE_ERROR.text.drawings(Language.Lojban)[0].places
    check places[^1].kind == KindPlace.Error
    check places[^1].lines == @[EXAMPLE_ERROR.head, EXAMPLE_ERROR.rule]
    let hint = places[^1].title.splitLines
    check hint.len == 4 and hint[0 .. 1] == @["i", Language.Lojban.stopped(["sumti-tail"])]
    check hint[2] == Language.Lojban.classes(hint[3].split(' ').len) and "BRIVLA" in hint[3]
    check EXAMPLE_ERROR.text.places(Language.Lojban).count(GroupNotice.Manual) == 1
    check "class=\"box err\"" in EXAMPLE_ERROR.text.svgs(Language.Lojban)


  test "Error node of text nested too deep names last word that it can and says why, since no " &
      "word can finish that text":
    for (text, head) in TEXTS_DEEP:
      checkpoint text
      let
        places = text.drawings(Language.Lojban)[0].places
        errors = places.filterIt(it.kind == KindPlace.Error)
      check errors.len == 1
      for error in errors:
        check error.group == some(GroupNotice.Manual)
        check error.lines == @[head, LINE_DEEP]
        check error.title == head.split(" · ")[1] & "\n" &
            REASONS_UNIT[RefusalText.Depth][Language.Lojban]


  test "Error box shows its whole head, wherever in the text the grammar stops":
    # lo catlu be le jboselci'a pe le papri cu facki le srera
    #   .i le tanxe cu katna le krasi be le se ciska be ri
    #   .i se ki'u bo le tanxe na jarco le stuzi
    let texts = [
      "cu",  # le gerna cu sisti bu'u li 0
      EXAMPLE_ERROR.text,  # le gerna cu sisti bu'u li 13
      "mi klama le zarci .i ".repeat(60) & EXAMPLE_ERROR.text,  # bu'u lo namcu poi zmadu li 1 ki'o
    ]
    for text in texts:
      let
        errors = text.places(Language.Lojban).filterIt(it.kind == KindPlace.Error)
        svgs = text.svgs(Language.Lojban)
      check errors.len >= 1
      for error in errors: check (">" & error.lines[0] & "<") in svgs


  test "Stop before end of text draws as error, and stop at its end as na mulno":
    for (text, group, head, rule) in EXAMPLES_GROUP:
      checkpoint text
      let
        places = text.places(Language.Lojban)
        errors = places.filterIt(it.kind == KindPlace.Error)
      check errors.len == 1
      check errors[0].group == some(group)  # ja'i `groupStop` .e `toGroupNotice`
      check errors[0].lines == @[head, rule]
      check places.count(GroupNotice.Manual) == ord(group == GroupNotice.Manual)
      check places.count(GroupNotice.Incomplete) == ord(group == GroupNotice.Incomplete)
    let (error, open) = (EXAMPLES_GROUP[0].text.svgs(Language.Lojban),
        EXAMPLES_GROUP[^1].text.svgs(Language.Lojban))
    check "class=\"card err\"" in error  # le valsi poi zvati le stuzi
    check ">ne'i sentence<" in error  # le jufra poi ca'o kalri cu krasi bu'u li 0
    check "class=\"box inc\"" in open


  test "Each start of a correct text that ends a word draws no error":
    let words = TEXT_TYPED.split(' ')
    for k in 1 .. words.len:
      let text = words[0 ..< k].join(" ")
      checkpoint text
      check text.places(Language.Lojban).count(GroupNotice.Manual) == 0


  test "Word no unit holds draws level its reason and its place give":
    for (text, group) in EXAMPLES_REFUSED:
      checkpoint text
      let
        places = text.places(Language.Lojban)
        unread = places.filterIt(it.kind == KindPlace.Unread)
      check unread.len >= 1
      for place in unread:
        check place.group == some(group)  # ja'i `groupStop` .e `toGroupNotice`
      if group == GroupNotice.Incomplete: check places.count(GroupNotice.Incomplete) >= 1
      if group == GroupNotice.Note:
        check places.count(GroupNotice.Manual) == 0 and places.count(GroupNotice.Incomplete) == 0


  test "Each error says its reason in language of page, and lists each class that fits there":
    # zo zei .e zo bu cu jorne lo valsi pu lo nu le gerna cu tcidu
    #   .i se ki'u bo no ri cu mapti pa stuzi poi le gerna cu sisti bu'u ke'a
    let texts = mapIt(EXAMPLES_GROUP, it.text) & mapIt(TEXTS_DEEP, it.text) &
        mapIt(EXAMPLES_REFUSED, it[0]) & @["mi cusku lo'u le'u klama le"]
    for text in texts:
      var titles: array[Language, seq[string]]
      for language in Language:
        for part in text.drawings(language):
          let count_marked = part.svg.count("<title lang=\"" & $language & "\">")
          check count_marked == part.places.countIt(it.kind in {KindPlace.Error, KindPlace.Unread})
          for place in part.places:
            if place.group.isNone or place.kind == KindPlace.Word: continue
            checkpoint text & ": " & place.title
            check place.title.len > 0 and "ZEI" notin place.title and "BU " notin place.title
            titles[language].add place.title
      check titles[Language.English].len == titles[Language.Lojban].len
      check titles[Language.English].len > 0
      for k in 0 ..< titles[Language.English].len:
        check titles[Language.English][k] != titles[Language.Lojban][k]


  test "Hint of each error opens with its word, then says its reason":
    # le jufra cu sinxa le valsi gi'e cusku no lerfu pe ri
    #   .i se ki'u bo le valsi cu lidne le jufra
    #   .i le gerna na pu tcidu le romoi valsi pe le mumoi selci'a
    #   .i se ki'u bo le notci be le mumoi selci'a cu sinxa le valsi poi lidne ri
    for (text, word, reason) in HINTS:
      checkpoint text
      for language in Language:
        let hints = text.places(language).filterIt(it.kind in {KindPlace.Error,
            KindPlace.Unread}).mapIt(it.title.splitLines)
        check hints.anyIt(it[0 .. 1] == @[word, reason(language)])
        for hint in hints: check hint.len == 2 or hint.len == 4  # le re romoi cu liste lo selma'o


  test "Hint of long word gives each letter, and names no language of page":
    let
      drawing = (WORD_LONG & " mi klama").drawings(Language.English)
      cards = drawing.mapIt(it.places).concat.filterIt(it.kind == KindPlace.Word)
    check cards.len == 3
    check cards.mapIt(it.title) == @[WORD_LONG, "", ""]
    check drawing[0].svg.count("<title>" & WORD_LONG & "</title>") == 1


  test "Card gives quoted text and refused word letter for letter, and names each reason":
    # `NIF` cu ciska `h` lo stuzi be `'`
    #   .i ku'i no lerfu pe pa se sitna .a pa se to'e curmi cu cenba
    for (text, lines) in CARDS_KEPT:
      checkpoint text
      check lines in text.places(Language.English).mapIt(it.lines)


  test "Second line of error gives each rule that grammar waits for, as card of page does":
    let errors = "mi klama ku ku".places(Language.English).filterIt(it.kind == KindPlace.Error)
    check errors.len == 1
    check errors[0].lines == @["srera · ku", "nitcu selbri-4 tail-terms"]
    check rawLine(some("ku"), ["selbri-4", "tail-terms"], "sentence").startsWith(
        errors[0].lines.join(" · "))


  test "Window of drawing holds each mark that touches its columns, whole, and no other mark":
    var count = 0
    for reading in POOL:
      for drawn_part in reading.module.drawings(Language.Lojban):
        let marks_all = drawn_part.marks(0..drawn_part.width).marked
        for a in countup(0, drawn_part.width, STEP_WINDOW):
          let view = a..(a + WIDTH_WINDOW)
          check drawn_part.marks(view).marked == marks_all.filterIt(it.isTouching(view))
          inc count
    check count >= COUNT_WINDOWS_LEAST


  test "Page asks marks only where those it holds end within half view of what it shows, and " &
      "answer holds view and view beside it":
    for width in [0, 100, WIDTH_WINDOW, 5000]:
      for left in countup(0, max(0, width - WIDTH_WINDOW), STEP_WINDOW):
        let asked = viewWanted(left, WIDTH_WINDOW, width, 1..0)
        check asked.isSome
        check asked.get.a == max(0, left - WIDTH_WINDOW)
        check asked.get.b == min(width, left + 2 * WIDTH_WINDOW)
        for shift in countup(-2 * WIDTH_WINDOW, 2 * WIDTH_WINDOW, 25):
          let at = left + shift
          if at < 0 or at > max(0, width - WIDTH_WINDOW): continue
          let
            is_near = max(0, at - WIDTH_WINDOW div 2) >= asked.get.a and
                min(width, at + WIDTH_WINDOW + WIDTH_WINDOW div 2) <= asked.get.b
          check viewWanted(at, WIDTH_WINDOW, width, asked.get).isNone == is_near


  test "Line of NIF draws as its part draws where no other part stands":
    for reading in POOL:
      let
        lines = reading.nif[HEADER.len..^1].strip.splitLines
        parts = reading.module.parts
      check lines.len == parts.len
      for n, line in lines:
        let
          figure = line.figure(Language.Lojban)
          whole = reading.module.whole([parts[n]])
        check figure.name == reading.module.text(parts[n]).replace('_', '-')
        check figure.part.svg == reading.module.laidOut(parts[n], whole, Language.Lojban).svg
