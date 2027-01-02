## cipra lo nu pixra lo cmalu latmo lerfu ne'i pa lertai to `tools/spellings.nim` .e `#2398` toi
##   .i ro cipra cu zbasu pa cmalu lertai
##   .i se ki'u bo ti nitcu no datnyvei .e no samtci poi jarco pa papri
##   .i `tests/browser/suite_letters.nim` cu cipra le jetnu lertai

{.experimental: "strictFuncs".}

import std/[algorithm, math, sequtils, strutils, tables, unittest]

import ../../tools/letters {.all.}  # `laid` cu na se dunda ro drata samtci
import ../../tools/outlines
import ../../tools/spellings {.all.}  # ro cmalu fancu cu na se dunda ro drata samtci
import ./shapes


const  # lo stodi pe le cipra
  CONTOUR_STRAIGHT: seq[Dot] = @[(10, 20, true), (110, 20, true), (110, 420, true)]
  CONTOUR_ROUND: seq[Dot] = @[(300, 0, false), (600, 300, false), (300, 600, false),
      (0, 300, false)]
    ## pa korbi poi no stuzi be ke'a cu pagre
    ##   .i ro xadba stuzi cu pagre to `OpenType 1.9.1, glyf` toi
  CONTOUR_MIXED: seq[Dot] = @[(200, 100, false), (300, 200, true), (200, 300, true),
      (100, 200, false)]
  CONTOUR_TAILED: seq[Dot] = @[(0, -240, true), (80, -240, true), (80, 500, true)]
    ## pa lerfu poi ponse pa rebla mu'a le lerfu po'u `y`
  PIECES = 16  ## le klani be lo sirji linji poi `traced` cu basti pa korcu linji ke'a
  GLYPHS_MARK = [5, 6, 9]  ## ro cpana lertarmi ne'i le cmalu cartu po'u `GDEF`


func curved(contour: seq[Dot]): seq[seq[Point]] =
  ## ro linji be pa korbi
  ##   .i pa sirji cu ponse re stuzi
  ##   .i pa korcu cu ponse ci stuzi
  func point(dot: Dot): Point = (float(dot[0]), float(dot[1]))
    ## le stuzi be pa cmima be pa korbi
  var dots: seq[Dot]
  for k, dot in contour:
    let before = contour[(k + contour.len - 1) mod contour.len]
    if not dot[2] and not before[2]:
      dots.add ((dot[0] + before[0]) div 2, (dot[1] + before[1]) div 2, true)
    dots.add dot
  while not dots[0][2]: dots.rotateLeft(1)
  dots.add dots[0]
  var k = 0
  while k < dots.high:
    let length = if dots[k+1][2]: 1 else: 2
    result.add dots[k..k+length].map(point)
    k += length


func placed(curve: seq[Point], share: float): Point =
  ## pa stuzi be pa linji ta'i le pagbu be le ni ri clani
  let rest = 1 - share
  if curve.len == 2: return (rest * curve[0].x + share * curve[1].x,
      rest * curve[0].y + share * curve[1].y)
  (rest * rest * curve[0].x + 2 * rest * share * curve[1].x + share * share * curve[2].x,
      rest * rest * curve[0].y + 2 * rest * share * curve[1].y + share * share * curve[2].y)


func classRead(table: string, glyph: int): int =
  ## le klesi be pa lertarmi ne'i `GDEF` ta'i le remoi tarmi be le cartu be lo klesi
  let at = table.uint16At(4)
  doAssert table.uint16At(at) == 2, "Classes should stand in ranges."
  for k in 0..<table.uint16At(at + 2):
    if glyph in table.uint16At(at + 4 + 6 * k)..table.uint16At(at + 6 + 6 * k):
      return table.uint16At(at + 8 + 6 * k)


func anchor(y: int): Field = part(laid([number(1), number(0), number(y)]))
  ## pa stuzi poi pa karsna cu cpana ke'a


proc pairsMade(is_last = false): string =
  ## pa cartu po'u `GPOS` poi ponse pa javni be lo karsna .e re javni be lo jbini
  ##   .i le javni be lo karsna cu bavla'i le drata va'o lo nu `is_last` cu jetnu
  ##   .i le pamoi be lo jbini cu tcidu ro cpana
  ##   .i le drata cu toljundi ri
  let
    marks = part(laid(@[number(1), number(1), number(5)]))
    bases = part(laid(@[number(1), number(2), number(1), number(2)]))
    attached = laid([number(1), marks, bases, number(1),
        part(laid([number(1), number(0), anchor(20)])),
        part(laid([number(2), anchor(300), number(0)]))])
  var lookups = @[(4, 0, attached), (2, 0, "PAIRS ONE ."), (2, 8, "PAIRS TWO .")]
  if is_last: lookups.rotateLeft(1)
  laid([number(1), number(0), part("SCRIPTS!"), part("FEATURES"), part(laid(lookups.mapIt(
      part(laid([number(it[0]), number(it[1]), number(1), part(it[2])]))).listed))])


const  # lo cmalu lertai poi cpacu lo latmo lerfu
  BASE = baseMade([glyphMade([CONTOUR_STRAIGHT], false), glyphMade([CONTOUR_ROUND], false),
      glyphMade([CONTOUR_TAILED], false)])
    ## le krasi be lo latmo lerfu
  LETTERS_BASE = {'a': 0, 'b': 1, 'y': 2}.toTable  ## le lertarmi be ro latmo lerfu pe `BASE`
  HEIGHT_MARK = 700 + 280
    ## le traji gapru be pa cpana lertarmi ne'i `fontPlain`
    ##   .i ro tarmi cu dizlo `700`
    ##   .i le cpana cu muvdu le gapru ta'i `280`


proc fontPlain(): OrderedTable[string, string] =
  ## ro cartu pe pa cmalu lertai poi cpacu lo latmo lerfu
  let
    shape = toNumber(50) & toNumber(60) & char(21) & toNumber(400) & char(6) & toNumber(640) &
        char(7) & toNumber(-400) & char(6) & char(14)
    classes = laid([number(2), number(1), number(5), number(5), number(3)])
    source = ["\x0E", shape, shape, "\x0E", "\x0E", shape].tableMade(is_named = true).table
  {"CFF ": source, "maxp": "\0\0\x50\0" & toBytes16(6),
      "head": repeat('\0', 18) & toBytes16(1000) & repeat('\0', 16) &
      [0, -200, 500, 700].map(toBytes16).join & repeat('\0', 10),
      "hhea": repeat('\0', 34) & toBytes16(2),
      "hmtx": [500, 1, 620, 2, 3, 4, 5, 6].map(toBytes16).join,
      "GDEF": laid([number(1), number(0), part(classes), number(0), number(0), number(0)]),
      "GPOS": pairsMade()}.toOrderedTable


suite "Internal: Small Latin letters in a font of zbalermorna":
  test "Outline of glyph reads alike in its long form, in its short form, and as a part":
    let
      contours = [CONTOUR_STRAIGHT, CONTOUR_ROUND, CONTOUR_MIXED]
      wanted = contours.mapIt(it.mapIt(((float(it[0]), float(it[1])), it[2])))
    for is_long in [false, true]:
      let
        # le vomoi lertarmi cu vasru le pamoi re roi gi'e muvdu ri
        parts = toBytes16(-1) & repeat('\0', 8) & toBytes16(0x23) & toBytes16(0) &
            toBytes16(700) & toBytes16(-300) & toBytes16(0x02) & toBytes16(0) & char(7) &
            char(256 - 3)
        tables = baseMade([contours.glyphMade(is_short = false),
            contours.glyphMade(is_short = true), "", parts], is_long)
      check tables.contours(0).mapIt(it.mapIt((it.at, it.is_on))) == wanted
      check tables.contours(1).mapIt(it.mapIt((it.at, it.is_on))) == wanted
      check tables.contours(2).len == 0
      let moved = tables.contours(3)
      check moved.len == 2 * contours.len
      for k, contour in moved:
        let (x, y) = if k < contours.len: (700.0, -300.0) else: (7.0, -3.0)
        check contour.mapIt(((it.at.x - x, it.at.y - y), it.is_on)) == wanted[k mod contours.len]


  test "Small letter follows each line and each curve of its letter":
    for scale in [1.0, 0.5, 0.379]:
      for contours in [@[CONTOUR_STRAIGHT], @[CONTOUR_ROUND], @[CONTOUR_MIXED],
          @[CONTOUR_STRAIGHT, CONTOUR_ROUND, CONTOUR_MIXED], @[CONTOUR_ROUND & CONTOUR_ROUND &
          CONTOUR_ROUND]]:
        let
          letter = baseMade([contours.glyphMade(is_short = true)]).drawn(0, (scale, scale))
          code = [(-107, letter)].label(letter.width div 2, 0, 0)
          edges = code.traced(@[], @[letter.code])
          lines = contours.map(curved).concat
        check letter.width == int(round(600 * scale))
        var at = 0
        for line in lines:
          let pieces = if line.len == 2: 1 else: PIECES
          # pa linji poi clani li 0 cu ka'e se vimcu
          for k in 1..pieces:
            let wanted = line.placed(k / pieces)
            check abs(edges[at].b.x - scale * wanted.x) <= 1
            check abs(edges[at].b.y - scale * wanted.y) <= 1
            inc at
        check at == edges.len


  test "Letters of one label stand side by side around their middle, and label has no width":
    let
      tables = baseMade([glyphMade([CONTOUR_STRAIGHT], false), glyphMade([CONTOUR_ROUND], false)])
      letters = [tables.drawn(0, (0.5, 0.5)), tables.drawn(1, (0.5, 0.5))]
      parts = letters.mapIt(it.code)
      code = [(-107, letters[0]), (-106, letters[1]), (-107, letters[0])].label(1000, 900, 353)
      edges = code.traced(@[], parts)
      xs = edges.mapIt(it.b.x)
    # ro cmalu cu ganra `300` .e `350` .e `300`
    check edges[0].a == (1000.0 - 475 + 5, 910.0)
    check edges[^1].b == (1000.0 - 475 + 650 + 5, 910.0)
    check xs.min == 1000.0 - 475 + 5 and xs.max == 1000.0 - 475 + 650 + 55
    check edges.mapIt(it.b.y).min >= 900
    check (code[0..<2] & char(20)).entriesRead[20] == @[-353.0]  # `353` cu se jmina gi'e du li 0


  test "New glyphs are marks, each old glyph keeps its class, and a list holds each old mark":
    let
      # re tarmi be pa cartu be lo klesi cu cusku le mintu
      first = laid([number(1), number(4), number(6), number(1), number(3), number(3), number(2),
          number(0), number(3)])
      second = laid([number(2), number(4), number(4), number(4), number(1), number(5), number(6),
          number(3), number(7), number(7), number(2), number(9), number(9), number(3)])
    for classes in [first, second]:
      let
        made = laid([number(1), number(0), part(classes), part("ATTACHED"), number(0),
            part("CLASSES!")]).classed(40, 3)
        at = made.uint16At(12)
      check made.uint16At(0) == 1 and made.uint16At(2) == 2
      for (glyph, class) in {4: 1, 5: 3, 6: 3, 7: 2, 8: 0, 9: 3, 39: 0, 40: 3, 41: 3, 42: 3, 43: 0}:
        checkpoint $glyph
        check made.classRead(glyph) == class
      check made[made.uint16At(6) ..< made.uint16At(6) + 8] == "ATTACHED"
      check made.uint16At(8) == 0
      check made[made.uint16At(10) ..< made.uint16At(10) + 8] == "CLASSES!"
      check made.uint16At(at) == 1 and made.uint16At(at + 2) == 1
      let
        list = at + made.uint16At(at + 6)
        ranges = toSeq(0..<made.uint16At(list + 2)).mapIt(list + 4 + 6 * it)
      check made.coverageRead(list) == GLYPHS_MARK
      var place = 0
      for range in ranges:
        check made.uint16At(range + 4) == place  # le stuzi be le pamoi lertarmi ne'i le liste
        place += made.uint16At(range + 2) - made.uint16At(range) + 1


  test "Gaps that read every mark skip new glyphs alone, and no other rule changes":
    let
      table = pairsMade()
      made = table.filtered
      lookups = made.uint16At(8)
    check made[made.uint16At(4) ..< made.uint16At(4) + 8] == "SCRIPTS!"
    check made[made.uint16At(6) ..< made.uint16At(6) + 8] == "FEATURES"
    check made.len == table.len + 2 and made.uint16At(lookups) == 3
    for k, (flag, bytes) in [(0, ""), (0x10, "PAIRS ONE ."), (8, "PAIRS TWO .")]:
      let
        at = lookups + made.uint16At(lookups + 2 + 2 * k)
        here = at + made.uint16At(at + 6)
      check made.uint16At(at + 2) == flag and made.uint16At(at + 4) == 1
      check made[here..<here+bytes.len] == bytes
      if flag == 0x10: check made.uint16At(at + 8) == 0  # le pamoi liste pe `classed`
    check made.raised([0.0, 0, 0, 0, 0, 100]) == table.raised([0.0, 0, 0, 0, 0, 100])


  test "Highest mark stands at its own top, moved as far as its anchor moves":
    for is_last in [false, true]:
      check is_last.pairsMade.raised([0.0, 0, 0, 0, 0, 100]) == float(100 + 300 - 20)


  test "Font that grows keeps each old glyph, and each label stands over the middle of its own":
    let source = fontPlain()
    var tables = source
    tables.grown(BASE, LETTERS_BASE, [(1, "ab"), (2, "b")])
    let
      drawing = tables["CFF "].outlines
      bounds = drawing[6..^1].mapIt((it.mapIt(it.b.x).min, it.mapIt(it.b.x).max,
          it.mapIt(it.b.y).min, it.mapIt(it.b.y).max))
    check tables["maxp"].uint16At(4) == 8 and tables["hhea"].uint16At(34) == 8
    check drawing.len == 8 and drawing[0..5] == source["CFF "].outlines
    for (left, right, low, _) in bounds:
      check left < 310 and right > 310 and abs(left + right - 620) < 100
      check low > float(HEIGHT_MARK)
    check tables["GDEF"].classRead(6) == 3 and tables["GDEF"].classRead(7) == 3
    check tables["GPOS"] == pairsMade().filtered

    # le tanxe be ro lertarmi cu vasru le cnino ji'a ne'i ro cartu poi cusku ri
    let
      (lefts, right) = (bounds.mapIt(int(floor(it[0]))), int(ceil(bounds.mapIt(it[1]).max)))
      box = [min(0, lefts.min), -200, max(500, right), int(ceil(bounds.mapIt(it[3]).max))]
      (tops, _) = tables["CFF "].indexRead(tables["CFF "].indexRead(4)[1])
    check toSeq(0..3).mapIt(tables["head"].int16At(36 + 2 * it)) == box
    check tops[0].entriesRead[5] == box.mapIt(float(it))
    check [12, 14, 16].mapIt(tables["hhea"].int16At(it)) == [min(0, lefts.min), -right, right]
    check tables["hmtx"] == (@[500, 1, 620, 2, 620, 3, 620, 4, 620, 5, 620, 6] & @[0, lefts[0], 0,
        lefts[1]]).map(toBytes16).join


  test "Label with a tail stands clear of the highest mark under it":
    var tables = fontPlain()
    tables.grown(BASE, LETTERS_BASE, [(1, "y")])
    check tables["CFF "].outlines[6].mapIt(it.b.y).min > float(HEIGHT_MARK)


  test "Label wider than its glyph takes narrower letters, which stand as high as the others":
    # ro cmima cu vasru le ni le xinmo cu ganra kei .e le porsi be le ni cinla
    #   .i pa lertarmi poi se cmalu ke'a cu ganra `620`
    const rows = [("b", 450, 0), ("bb", 1150, 0), ("abb", 1815, 1), ("bbb", 1850, 2)]
    var tables = fontPlain()
    tables.grown(BASE, LETTERS_BASE, rows.mapIt((1, it[0])))
    let drawing = tables["CFF "].outlines
    for k, (text, width, level) in rows:
      checkpoint text
      let
        xs = drawing[6+k].mapIt(it.b.x)
        wanted = float(width) * SHARE_SPELLED * SQUEEZES[level]
      check abs(xs.max - xs.min - wanted) < 3
      check drawing[6+k].mapIt(it.b.y).max == drawing[6].mapIt(it.b.y).max  # le traji cu du `b`
