## pixra lo cmalu latmo lerfu ne'i pa lertai be lo lerfu pe la zbalermorna to `#2398` toi
##   .i ro lertarmi poi pa slaka .a pa lerfu cu se pixra ke'a cu ponse lo latmo lerfu bu'u le gapru
##   .i se ki'u bo ro valsi cu nitcu no cnino dacti ne'i le papri
##
## ni'o le tarmi be lo latmo lerfu cu klama la'o gy. Noto Sans .gy.
##   .i ri ciska lo tarmi ta'i la'o gy. TrueType .gy. to `OpenType 1.9.1, glyf` toi
##   .i ku'i ro lertai be lo lerfu pe la zbalermorna cu pilno `CFF`
##   .i se ki'u bo ti fanva ro linji
##
##   |------------|------------------------------------------------------|------------------------|
##   | lo fancu   | lo smuni                                             | lo krasi               |
##   |------------|------------------------------------------------------|------------------------|
##   | `contours` | ro korbi be pa lertarmi ne'i la'o gy. TrueType .gy.  | `OpenType 1.9.1, glyf` |
##   | `drawn`    | pa latmo lerfu ta'i lo pagbu poi ro tarmi cu cpedu   | `5177, 4.7`            |
##   | `label`    | le tarmi be so'o latmo lerfu poi zvati pa midju      | `5177, 3.1`            |
##   | `classed`  | le cartu poi cusku le klesi be ro cnino lertarmi     | `OpenType 1.9.1, GDEF` |
##   | `filtered` | le cartu be lo jbini poi toljundi ro cnino lertarmi  | `OpenType 1.9.1, GPOS` |
##   | `raised`   | le traji gapru be ro cpana lertarmi                  | `OpenType 1.9.1, GPOS` |
##   | `grown`    | pa lertai poi cpacu lo cnino lertarmi                | `OpenType 1.9.1`       |
##   |------------|------------------------------------------------------|------------------------|
##
## ni'o pa pagbu be pa tarmi cu se ciska pa da to `callgsubr` toi
##   .i lo tarmi be ro cnino lertarmi cu cpedu ri
##   .i se ki'u bo pa lertai cu zenba le ni clani be vo'a `26–29 kB` po'o
##
## ni'o lo jdima
##   .i le lertai cu ponse so'o latmo lerfu poi klama pa drata lertai
##   .i le re lertai cu se curmi le mintu curmi to `OFL 1.1` toi
##   .i pa lertarmi poi gunma lo drata lertarmi ka'e muvdu ri po'o
##   .i pa carna .a pa binra'o cu rinka lo nu le zbasu cu sisti

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strutils, tables]

import ./outlines


type
  Turn = tuple[at: Point, is_on: bool]  ## pa stuzi pe pa korbi .e lo du'u le korbi cu pagre ri

  Letter* = object  ## pa latmo lerfu poi ro tarmi ka'e cpedu ke'a
    code*: string  ## ro selmi'e poi bavla'i le pamoi muvdu
    start, stop: (int, int)  ## le pamoi stuzi .e le romoi stuzi be le pinsi
    width*: int  ## le ni ganra be ri ne'i le cnino lertai


const
  (FLAG_ON, FLAG_SHORT_X, FLAG_SHORT_Y, FLAG_REPEAT, FLAG_SAME_X, FLAG_SAME_Y) =
      (1, 2, 4, 8, 16, 32)
    ## ro sinxa be pa stuzi pe pa korbi to `OpenType 1.9.1, glyf` toi
  (PART_WORDS, PART_PLACED, PART_MORE, PART_SCALED) = (1, 2, 32, 0x08 or 0x40 or 0x80)
    ## ro sinxa be pa lertarmi poi pagbu pa drata lertarmi to `OpenType 1.9.1, glyf` toi
  (CLASS_MARK, KIND_PAIR, KIND_ATTACHED, FLAG_FILTERED) = (3, 2, 4, 0x10)
    ## le klesi be lo cpana lertarmi .e le klesi be lo jbini .e le sinxa be lo nu
    ##     toljundi lo lertarmi poi na cmima pa liste to `OpenType 1.9.1, GDEF` .e `GPOS` toi
  SHARE_SPELLED* = 11 / 29
    ## le ni pa cmalu lerfu cu barda ta'i le pagbu be le ni pa lerfu cu barda
    ##   .i pa lerfu be le se ciska cu barda `29 px`
    ##   .i pa cmalu cu barda `11 px`
  (SHARE_TAIL, SHARE_APART) = (0.24, 0.06)
    ## le ni pa rebla be pa latmo lerfu cu clani .e le ni le cmalu cu gapru le barda
    ##   .i le pamoi cu du le rebla be `y` ne'i la'o gy. Noto Sans .gy.
    ##   .i le remoi cu du `0.7 px` ne'i le se ciska gi'e fendi le rebla pa karsna
  (SHARE_OVER*, SQUEEZES*) = (1 / 29, [1.0, 0.86, 0.74])
    ## le ni pa cmalu ka'e cu ganra zmadu le lertarmi be ri .e le ni pa lerfu cu cinla
    ##   .i pa cmalu poi zmadu cu se pixra ta'i pa cinla lerfu
    ##   .i ki'u bo le cmalu be `mo'u` da'i cu simxu lo ka pencu ne'i la'o gy. Crisa .gy.
    ##   .i le traji cinla cu ka'e se tcidu ji'a to lo nu catlu pa pixra cu krasi la'e di'u toi
  CURVES_MOST = 7  ## le traji klani be lo korcu linji pe pa selmi'e to `5177, Appendix B` toi


func contours(tables: OrderedTable[string, string], glyph: int): seq[seq[Turn]] =
  ## ro korbi be pa lertarmi ne'i pa lertai pe la'o gy. TrueType .gy.
  let
    is_long = tables["head"].uint16At(50) == 1
    loca = tables["loca"]
  func place(k: int): int =
    ## le stuzi be le tarmi be pa lertarmi ne'i `glyf`
    if is_long: loca.uint16At(4 * k) shl 16 or loca.uint16At(4 * k + 2)
    else: 2 * loca.uint16At(2 * k)
  if glyph.place == place(glyph + 1): return
  let
    bytes = tables["glyf"][glyph.place ..< place(glyph + 1)]
    count = bytes.int16At(0)
  if count < 0:
    # pa lertarmi ka'e cusku lo drata lertarmi .e le stuzi be ri
    var (at, flags) = (10, PART_MORE)
    while (flags and PART_MORE) != 0:
      flags = bytes.uint16At(at)
      doAssert (flags and PART_PLACED) != 0 and (flags and PART_SCALED) == 0,
          "Part of glyph should only move; got `" & $flags & "`."
      let
        is_word = (flags and PART_WORDS) != 0
        x = if is_word: bytes.int16At(at + 4) else: int(cast[int8](bytes[at+4]))
        y = if is_word: bytes.int16At(at + 6) else: int(cast[int8](bytes[at+5]))
      for contour in tables.contours(bytes.uint16At(at + 2)):
        result.add contour.mapIt((at: (it.at.x + float(x), it.at.y + float(y)), is_on: it.is_on))
      at += (if is_word: 8 else: 6)
    return

  # ro sinxa cu lidne ro stuzi
  let
    lasts = toSeq(0..<count).mapIt(bytes.uint16At(10 + 2 * it))
    total = lasts[^1] + 1
  var
    at = 12 + 2 * count + bytes.uint16At(10 + 2 * count)
    flags: seq[int]
  while flags.len < total:
    flags.add bytes[at].ord
    inc at
    if (flags[^1] and FLAG_REPEAT) != 0:
      for n in 0..<bytes[at].ord: flags.add flags[^1]
      inc at
  var sides: array[2, seq[int]]
  for side, (short, same) in [(FLAG_SHORT_X, FLAG_SAME_X), (FLAG_SHORT_Y, FLAG_SAME_Y)]:
    var value = 0
    for flag in flags:
      if (flag and short) != 0:
        value += (if (flag and same) != 0: 1 else: -1) * bytes[at].ord
        inc at
      elif (flag and same) == 0:
        value += bytes.int16At(at)
        at += 2
      sides[side].add value
  var first = 0
  for last in lasts:
    result.add toSeq(first..last).mapIt((at: (float(sides[0][it]), float(sides[1][it])),
        is_on: (flags[it] and FLAG_ON) != 0))
    first = last + 1


func middle(a, b: Point): Point = ((a.x + b.x) / 2, (a.y + b.y) / 2)
  ## le stuzi poi le ni darno `a` cu dunli le ni darno `b`


func drawn*(tables: OrderedTable[string, string], glyph: int, scale: Point): Letter =
  ## pa latmo lerfu ta'i lo pagbu poi ro tarmi ka'e cpedu ke'a to `5177, 4.7` toi
  ##   .i `scale` cu du le ni ganra .e le ni clani ta'i le pagbu be le ni pu barda
  let k = min(glyph, tables["hhea"].uint16At(34) - 1)
  result.width = int(round(scale.x * float(tables["hmtx"].uint16At(4 * k))))
  var
    pen: (int, int)
    curves: seq[string]
  func rounded(point: Point): (int, int) =
    ## le stuzi ne'i le cnino lertai
    (int(round(scale.x * point.x)), int(round(scale.y * point.y)))
  func step(a, b: (int, int)): string = toNumber(b[0] - a[0]) & toNumber(b[1] - a[1])
    ## le muvdu be `a` bei `b`
  template flush() =
    ## ciska ro korcu linji poi denpa
    if curves.len > 0: result.code.add curves.join & char(8)
    curves.setLen 0
  for c, contour in tables.contours(glyph):
    # le korbi cu cfari pa stuzi poi le korbi cu pagre ke'a
    var turns: seq[Turn]
    for n, turn in contour:
      let before = contour[(n + contour.len - 1) mod contour.len]
      if not turn.is_on and not before.is_on: turns.add (middle(before.at, turn.at), true)
      turns.add turn
    let first = turns.mapIt(it.is_on).find(true)
    turns = turns[first..^1] & turns[0..first]
    let start = turns[0].at.rounded
    if c == 0: result.start = start else: result.code.add step(pen, start) & char(21)
    pen = start
    var n = 1
    while n < turns.len:
      if turns[n].is_on:
        flush()
        let next = turns[n].at.rounded
        if n < turns.high: result.code.add step(pen, next) & char(5)
        if n < turns.high: pen = next
        inc n
        continue
      let
        (a, b, d) = (turns[n-1].at, turns[n].at, turns[n+1].at)
        low = rounded((a.x + (b.x - a.x) * 2 / 3, a.y + (b.y - a.y) * 2 / 3))
        high = rounded((d.x + (b.x - d.x) * 2 / 3, d.y + (b.y - d.y) * 2 / 3))
        next = d.rounded
      curves.add step(pen, low) & step(low, high) & step(high, next)
      if curves.len == CURVES_MOST: flush()
      pen = next
      n += 2
    flush()
  result.code.add char(11)
  result.stop = pen


func label*(letters: openArray[(int, Letter)], middle, low, nominal: int): string =
  ## le tarmi be so'o latmo lerfu poi le midju be ke'a cu zvati `middle`
  ##   .i ro ri cu se cmene le stuzi be vo'a ne'i le liste be lo pagbu
  ##   .i le ni ganra be le lertarmi cu du li 0
  result = toNumber(-nominal)
  var
    x = middle - letters.mapIt(it[1].width).sum div 2
    pen = (0, 0)
  for (place, letter) in letters:
    let start = (x + letter.start[0], low + letter.start[1])
    result.add toNumber(start[0] - pen[0]) & toNumber(start[1] - pen[1]) & char(21) &
        place.toNumber & char(29)
    pen = (x + letter.stop[0], low + letter.stop[1])
    x += letter.width
  result.add char(14)


func coverageRead*(table: string, at: int): seq[int] =
  ## ro lertarmi pe pa liste poi pa javni cu cpedu ke'a to `OpenType 1.9.1, Coverage table` toi
  for k in 0..<table.uint16At(at + 2):
    if table.uint16At(at) == 1: result.add table.uint16At(at + 4 + 2 * k)
    else: result.add toSeq(table.uint16At(at + 4 + 6 * k)..table.uint16At(at + 6 + 6 * k))


func classed(table: string, first, count: int): string =
  ## le cartu po'u `GDEF` poi cusku lo du'u ro cnino lertarmi cu cpana pa drata
  ##   .i ji'a ri cusku le liste be ro pu cpana lertarmi to `filtered` toi
  let at = table.uint16At(4)
  var ranges: seq[(int, int, int)]  # le pamoi .e le romoi .e le klesi
  if table.uint16At(at) == 1:
    for k in 0..<table.uint16At(at + 4):
      let glyph = table.uint16At(at + 2) + k
      ranges.add (glyph, glyph, table.uint16At(at + 6 + 2 * k))
  else:
    for k in 0..<table.uint16At(at + 2):
      ranges.add (table.uint16At(at + 4 + 6 * k), table.uint16At(at + 6 + 6 * k),
          table.uint16At(at + 8 + 6 * k))
  let marks = ranges.filterIt(it[2] == CLASS_MARK)
  ranges.add (first, first + count - 1, CLASS_MARK)
  var parts = @[toBytes16(2) & ranges.len.toBytes16 &
      ranges.mapIt(it[0].toBytes16 & it[1].toBytes16 & it[2].toBytes16).join]
  for k in 1..3:
    let here = table.uint16At(4 + 2 * k)
    parts.add(if here == 0: "" else: table[here..^1])
  # le liste be lo pu cpana lertarmi cu cnino
  #   .i le stuzi be ri cu ponse vo bivjetka to `MarkGlyphSets` toi
  var (covered, place) = ("", 0)
  for (a, b, _) in marks:
    covered.add a.toBytes16 & b.toBytes16 & place.toBytes16
    place += b - a + 1
  parts.add toBytes16(1) & toBytes16(1) & toBytes16(0) & toBytes16(8) & toBytes16(2) &
      marks.len.toBytes16 & covered
  result = toBytes16(1) & toBytes16(2)
  var at_next = 4 + 2 * parts.len
  for item in parts:
    result.add(if item.len == 0: toBytes16(0) else: at_next.toBytes16)
    at_next += item.len
  result.add parts.join


func filtered(table: string): string =
  ## le cartu po'u `GPOS` poi no cnino lertarmi cu galfi lo jbini be ke'a
  ##   .i pa javni be lo jbini cu tcidu ro cpana lertarmi
  ##   .i da'i pa cnino lertarmi cu sepli re lerfu gi'e galfi le ni ri darno
  ##   .i se ki'u bo ro javni poi na toljundi ro cpana cu toljundi ro cnino po'o
  let lookups = table.uint16At(8)
  var holes: seq[int]  # ro stuzi poi re cnino bivjetka cu cfari ke'a
  for k in 0..<table.uint16At(lookups):
    let at = lookups + table.uint16At(lookups + 2 + 2 * k)
    if table.uint16At(at) == KIND_PAIR and table.uint16At(at + 2) == 0:
      holes.add at + 6 + 2 * table.uint16At(at + 4)
  result = table
  func moved(base, offset: int): string =
    ## le cnino ni pa pagbu cu darno `base`
    toBytes16(offset + 2 * holes.countIt(it > base and it <= base + offset))
  template put(at: int, bytes: string) =
    ## basti so'o bivjetka
    for n, letter in bytes: result[at+n] = letter

  # ro stuzi cu se galfi pu lo nu lo cnino bivjetka cu se jmina
  for at in [4, 6, 8]: put at, moved(0, table.uint16At(at))
  for k in 0..<table.uint16At(lookups):
    let
      place = lookups + 2 + 2 * k
      at = lookups + table.uint16At(place)
    put place, moved(lookups, table.uint16At(place))
    for n in 0..<table.uint16At(at + 4):
      put at + 6 + 2 * n, moved(at, table.uint16At(at + 6 + 2 * n))
    if at + 6 + 2 * table.uint16At(at + 4) in holes: put at + 2, FLAG_FILTERED.toBytes16
  for hole in holes.sorted(Descending): result.insert(toBytes16(0), hole)


func raised(table: string, tops: openArray[float]): float =
  ## le traji gapru be ro cpana lertarmi ba lo nu `GPOS` cu muvdu ri
  ##   .i `tops` cu du le gapru be ro tarmi pu la'e di'u
  ##   .i pa karsna cu muvdu le gapru va'o lo nu pa zunsna cu clani
  result = -Inf
  let lookups = table.uint16At(8)
  for k in 0..<table.uint16At(lookups):
    let lookup = lookups + table.uint16At(lookups + 2 + 2 * k)
    if table.uint16At(lookup) != KIND_ATTACHED: continue
    for n in 0..<table.uint16At(lookup + 4):
      let
        at = lookup + table.uint16At(lookup + 6 + 2 * n)
        marks = table.coverageRead(at + table.uint16At(at + 2))
        classes = table.uint16At(at + 6)
        (at_marks, at_bases) = (at + table.uint16At(at + 8), at + table.uint16At(at + 10))
      for m, mark in marks:
        let
          class = table.uint16At(at_marks + 2 + 4 * m)
          low = table.int16At(at_marks + table.uint16At(at_marks + 4 + 4 * m) + 4)
        for b in 0..<table.uint16At(at_bases):
          let anchor = table.uint16At(at_bases + 2 + 2 * (b * classes + class))
          if anchor == 0: continue
          result = max(result, tops[mark] + float(table.int16At(at_bases + anchor + 4) - low))


func grown*(
  tables: var OrderedTable[string, string], base: OrderedTable[string, string],
  shapes: Table[char, int], labels: openArray[tuple[head: int, text: string]]
) =
  ## jmina pa lertarmi be ro cmima be `labels` ta'i le porsi
  let
    size = tables["head"].uint16At(18)
    count = tables["maxp"].uint16At(4)
    scale = SHARE_SPELLED * float(size) / float(base["head"].uint16At(18))
    (codes, shared, nominal) = tables["CFF "].shapesRead
    # le cmalu lerfu cu gapru ro tarmi poi pa pu lertarmi cu pixra ke'a
    tops = tables["CFF "].outlines.mapIt(it.foldl(max(a, max(b.a.y, b.b.y)), -Inf))
    low = int(ceil(max(tops.max, tables["GPOS"].raised(tops)) +
        (SHARE_TAIL + SHARE_APART) * SHARE_SPELLED * float(size)))

    (wide, widths) = (tables["hhea"].uint16At(34), tables["hmtx"])
  func width(glyph: int): int = widths.uint16At(4 * min(glyph, wide - 1))
    ## le ni ganra be pa pu lertarmi

  # ro cnino lertarmi cu cpacu pa tarmi
  #   .i pa lerfu cu se pixra pa roi ta'i ro ni cinla poi pa cmalu cu cpedu ke'a
  var
    (letters, parts) = (initTable[(char, int), (int, Letter)](), shared)
    made = codes
    bounds: seq[(Point, Point)]
  for (head, text) in labels:
    var placed: seq[(int, Letter)]
    for level, squeeze in SQUEEZES:
      placed.setLen 0
      for letter in text:
        if (letter, level) notin letters:
          let drawn = base.drawn(shapes[letter], (squeeze * scale, scale))
          letters[(letter, level)] = (parts.len, drawn)
          parts.add drawn.code
        placed.add letters[(letter, level)]
      if float(placed.mapIt(it[1].width).sum - head.width) <= SHARE_OVER * float(size): break
    made.add placed.mapIt((it[0] - shared.len.bias, it[1])).label(head.width div 2, low, nominal)
    let points = made[^1].traced(@[], parts).mapIt(it.b)
    bounds.add ((points.mapIt(it.x).min, points.mapIt(it.y).min),
        (points.mapIt(it.x).max, points.mapIt(it.y).max))
  doAssert parts.len.bias == shared.len.bias,
      "Parts should keep their places; got `" & $parts.len & "`."

  # ro cartu cu cpacu le klani be le lertarmi .e le tanxe be ri to `OpenType 1.9.1, head` toi
  var box: array[4, int]
  for k in 0..3: box[k] = tables["head"].int16At(36 + 2 * k)
  let (left, right) = (int(floor(bounds.mapIt(it[0].x).min)), int(ceil(bounds.mapIt(it[1].x).max)))
  box = [min(box[0], left), box[1], max(box[2], right),
      max(box[3], int(ceil(bounds.mapIt(it[1].y).max)))]
  tables["CFF "] = tables["CFF "].rebuilt(made, parts, labels.len, some(box))
  for (name, at, value) in [("head", 36, box[0]), ("head", 40, box[2]), ("head", 42, box[3]),
      ("maxp", 4, made.len), ("hhea", 34, made.len),
      ("hhea", 12, min(tables["hhea"].int16At(12), left)),
      ("hhea", 14, min(tables["hhea"].int16At(14), -right)),
      ("hhea", 16, max(tables["hhea"].int16At(16), right))]:
    for k, letter in value.toBytes16: tables[name][at+k] = letter

  # le ni ganra be ro cnino lertarmi cu du li 0
  var metrics: string
  for glyph in 0..<count:
    let at = if glyph < wide: 4 * glyph + 2 else: 4 * wide + 2 * (glyph - wide)
    metrics.add glyph.width.toBytes16 & widths[at..at+1]
  for (start, _) in bounds: metrics.add toBytes16(0) & int(floor(start.x)).toBytes16
  tables["hmtx"] = metrics
  tables["GDEF"] = tables["GDEF"].classed(count, labels.len)
  tables["GPOS"] = tables["GPOS"].filtered
