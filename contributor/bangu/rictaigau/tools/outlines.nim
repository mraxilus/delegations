## tcidu le tarmi be ro lertarmi pe pa lertai to `#2342D1` toi
##   .i le cartu po'u `CFF` cu ciska ro tarmi ta'i lo cmalu selmi'e poi ro ri cu muvdu le pinsi
##   .i `tools/letters.nim` cu merli lo blabi pe le jbini be re lerfu sepi'o ti
##
## ni'o le krasi be lo ve ciska cu du re papri be la'o gy. Adobe .gy.
##
##   |---------------|--------------------------------------------------|-----------------------|
##   | lo fancu      | lo smuni                                         | lo krasi              |
##   |---------------|--------------------------------------------------|-----------------------|
##   | `indexRead`   | pa liste be lo selci'a                           | `5176, 5. INDEX Data` |
##   | `entriesRead` | pa liste be lo namcu be'o poi se cmene           | `5176, 4. DICT Data`  |
##   | `traced`      | le tarmi be pa lertarmi                          | `5177, 4`             |
##   | `outlines`    | le tarmi be ro lertarmi                          | `5176, 2`             |
##   | `shapesRead`  | le selmi'e be ro tarmi .e ro pagbu               | `5176, 2`             |
##   | `rebuilt`     | le cartu poi ponse lo drata tarmi                | `5176, 2`             |
##   | `widened`     | le cartu poi pa kunti lertarmi be ke'a cu ganra  | `5177, 3.1`           |
##   |---------------|--------------------------------------------------|-----------------------|
##
## ni'o ro korcu linji cu binxo so'o sirji linji to `PIECES_CURVE` toi
##   .i ki'u bo `tools/letters.nim` cu cpedu lo zunle .e lo pritu be pa tarmi po'o
##
## ni'o `rebuilt` cu ciska ro liste ta'i le mintu porsi
##   .i ki'u bo ro stuzi ne'i le cartu cu cenba va'o lo nu pa tarmi cu clani zmadu
##   .i ro cnino lertarmi cu cpacu pa cmene poi cfari `z`
##
## ni'o lo jdima
##   .i pa lertai poi vasru `CID` .a pa selmi'e poi na se skicu cu rinka lo nu le zbasu cu sisti
##   .i la'e di'u cu xagmau lo nu le tarmi cu srera

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, tables]


type
  Layout = object  ## le stuzi be ro pagbu pe pa cartu po'u `CFF` to `5176, 2` toi
    at_shapes, at_private: int  ## le krasi be le liste be lo tarmi .e le krasi be le sivni liste
    private: Table[int, seq[float]]  ## ro namcu pe le sivni liste
    parts, shared: seq[string]  ## ro pagbu poi pa lertai .a ro lertai ka'e cpedu ke'a

  Point* = tuple[x, y: float]  ## pa stuzi ne'i le pixra be pa lertarmi
  Edge* = tuple[a, b: Point]  ## pa sirji linji pe le korbi be pa tarmi

  Pen = object  ## le ca stuzi .e ro linji poi le pinsi pu pixra ke'a
    at: Point
    start: Point  ## le krasi be le ca korbi
    edges: seq[Edge]
    stack: seq[float]  ## ro namcu poi denpa le bavla'i selmi'e
    hints: int  ## le klani be lo stuzi sinxa poi na tarmi da
    is_done: bool


const
  PIECES_CURVE = 16
    ## le klani be lo sirji linji poi basti pa korcu linji
    ##   .i ri na banzu lo nu pixra
    ##   .i ku'i ri banzu lo nu merli lo jbini be lo lerfu
  DEPTH_MOST = 10  ## le traji klani be lo nu pa pagbu cu cpedu pa pagbu to `5177, Appendix B` toi
  (KEY_GLYPHS, KEY_PRIVATE, KEY_PARTS) = (17, 18, 19)
    ## le cmene be le liste be lo tarmi .e le sivni liste .e le liste be lo pagbu
  (KEY_BOX, KEY_NAMES, KEY_ENCODING) = (5, 15, 16)
    ## le cmene be le tanxe be ro tarmi .e le cmene be le liste be lo cmene .e le cmene be le kevna
  STRINGS_KNOWN = 391  ## le klani be lo cmene poi ro lertai cu ponse ke'a to `5176, Appendix A` toi
  KEY_NOMINAL = 21  ## le cmene be le ni ganra poi pa tarmi cu jmina pa namcu ke'a to `5176, 15` toi
  MARK_LONG = 12  ## le pamoi bivjetka be pa cmene poi ponse re bivjetka


func byteAt(bytes: string, at: int): int = bytes[at].ord
  ## tcidu pa bivjetka
func uint16At*(bytes: string, at: int): int = bytes.byteAt(at) shl 8 or bytes.byteAt(at + 1)
  ## tcidu pa namcu poi ponse re bivjetka
func int16At*(bytes: string, at: int): int = int(cast[int16](bytes.uint16At(at)))
  ## tcidu pa namcu poi ponse re bivjetka gi'e ka'e mleca li 0


func toBytes16*(number: int): string = $char((number shr 8) and 0xFF) & $char(number and 0xFF)
  ## ciska pa namcu sepi'o re bivjetka


func indexRead*(table: string, at: int): (seq[string], int) =
  ## ro selci'a be pa liste be'o .e le stuzi poi bavla'i le liste
  let count = table.uint16At(at)
  if count == 0: return (@[], at + 2)
  let size = table.byteAt(at + 2)
  func offset(k: int): int =
    ## le ni le selci'a `k` cu darno le stuzi poi lidne le pamoi selci'a
    for n in 0..<size: result = result shl 8 or table.byteAt(at + 3 + k * size + n)
  let base = at + 2 + (count + 1) * size
  result = (newSeq[string](count), base + offset(count))
  for k in 0..<count: result[0][k] = table[base + offset(k) ..< base + offset(k + 1)]


func numberRead(bytes: string, at: var int): float =
  ## tcidu pa namcu gi'e muvdu `at` le bavla'i stuzi
  ##   .i ro selmi'e .e ro liste cu ciska lo namcu ta'i le mintu to `5176, Table 3` toi
  let first = bytes.byteAt(at)
  case first
  of 28:
    result = float(bytes.int16At(at + 1))
    at += 3
  of 32..246:
    result = float(first - 139)
    inc at
  of 247..250:
    result = float((first - 247) * 256 + bytes.byteAt(at + 1) + 108)
    at += 2
  of 251..254:
    result = float(-(first - 251) * 256 - bytes.byteAt(at + 1) - 108)
    at += 2
  else: doAssert false, "Number should open with known byte; got `" & $first & "`."


func entriesRead*(dict: string): Table[int, seq[float]] =
  ## ro namcu pe pa liste ta'i le cmene be ri
  ##   .i pa namcu poi na mulno cu binxo li 0 ki'u lo nu no da cu cpedu ri
  var
    at = 0
    values: seq[float]
  while at < dict.len:
    case dict.byteAt(at)
    of 0..21:
      let is_long = dict.byteAt(at) == MARK_LONG
      if is_long: inc at
      if not is_long: result[dict.byteAt(at)] = values
      values.setLen 0
      inc at
    of 29:
      var value = 0
      for n in 1..4: value = value shl 8 or dict.byteAt(at + n)
      values.add float(cast[int32](value))
      at += 5
    of 30:
      inc at
      while (dict.byteAt(at) and 0xF) != 0xF: inc at
      values.add 0
      inc at
    else: values.add dict.numberRead(at)


func moved(pen: var Pen, x, y: float) =
  ## ganlo le ca korbi gi'e muvdu le pinsi
  if pen.at != pen.start: pen.edges.add (pen.at, pen.start)
  pen.at = (pen.at.x + x, pen.at.y + y)
  pen.start = pen.at
func lined(pen: var Pen, x, y: float) =
  ## pixra pa sirji linji
  let next = (x: pen.at.x + x, y: pen.at.y + y)
  pen.edges.add (pen.at, next)
  pen.at = next
func curved(pen: var Pen, steps: openArray[float]) =
  ## pixra pa korcu linji poi vo stuzi cu jdice ke'a
  ##   .i `steps` cu vasru le re ni darno be ro ri bei le prula'i
  let
    a = pen.at
    b = (x: a.x + steps[0], y: a.y + steps[1])
    c = (x: b.x + steps[2], y: b.y + steps[3])
    d = (x: c.x + steps[4], y: c.y + steps[5])
  for k in 1..PIECES_CURVE:
    let
      t = k / PIECES_CURVE
      (w_a, w_b, w_c, w_d) = ((1 - t) * (1 - t) * (1 - t), 3 * t * (1 - t) * (1 - t),
          3 * t * t * (1 - t), t * t * t)
      next = if k == PIECES_CURVE: d
        else: (x: w_a * a.x + w_b * b.x + w_c * c.x + w_d * d.x,
          y: w_a * a.y + w_b * b.y + w_c * c.y + w_d * d.y)
    pen.edges.add (pen.at, next)
    pen.at = next


func turned(pen: var Pen, is_flat: bool) =
  ## pixra lo korcu linji poi ro ri cu cfari pa sirji farna gi'e fanmo le drata
  ##   .i `is_flat` cu cusku lo du'u le pamoi cu cfari le pritu .a le zunle
  ##   .i le romoi cu ka'e ponse pa namcu poi se jmina
  var is_flat = is_flat
  for k in countup(0, pen.stack.len - 4, 4):
    let
      s = pen.stack[k..k+3]
      last = if pen.stack.len - k == 5: pen.stack[k+4] else: 0.0
    if is_flat: pen.curved([s[0], 0, s[1], s[2], last, s[3]])
    else: pen.curved([0.0, s[0], s[1], s[2], s[3], last])
    is_flat = not is_flat


func drawn(pen: var Pen, operator: int) =
  ## le pinsi cu zukte pa selmi'e poi pixra da to `5177, 4.1` toi
  template s: untyped = pen.stack
  case operator
  of 5:
    for k in countup(0, s.len - 2, 2): pen.lined(s[k], s[k+1])
  of 6, 7:
    for k, step in s:
      if (k mod 2 == 0) == (operator == 6): pen.lined(step, 0) else: pen.lined(0, step)
  of 8, 24:
    for k in countup(0, s.len - 6, 6): pen.curved(s[k..k+5])
    if operator == 24: pen.lined(s[^2], s[^1])
  of 25:
    for k in countup(0, s.len - 8, 2): pen.lined(s[k], s[k+1])
    pen.curved(s[^6..^1])
  of 26, 27:
    # pa namcu poi lidne ro girzu be vo namcu cu muvdu le pamoi stuzi po'o
    let extra = s.len mod 4
    for k in countup(extra, s.len - 4, 4):
      let side = if k == extra and extra == 1: s[0] else: 0.0
      if operator == 26: pen.curved([side, s[k], s[k+1], s[k+2], 0, s[k+3]])
      else: pen.curved([s[k], side, s[k+1], s[k+2], s[k+3], 0])
  of 30, 31: pen.turned(is_flat = operator == 31)
  else: doAssert false, "Operator should be known; got `" & $operator & "`."


func bias*(count: int): int =
  ## le namcu poi se jmina le namcu pe pa selmi'e mu'i lo nu cpacu pa pagbu to `5176, 16` toi
  ##   .i `count` cu klani ro pagbu
  if count < 1240: 107 elif count < 33900: 1131 else: 32768


func ran(pen: var Pen, code: string, parts, shared: seq[string], depth: int) =
  ## le pinsi cu zukte ro selmi'e pe `code`
  ##   .i pa selmi'e ka'e cpedu pa pagbu pe `parts` .a `shared`
  doAssert depth <= DEPTH_MOST, "Calls should nest at most `" & $DEPTH_MOST & "` deep."
  func biased(list: seq[string], number: float): string =
    ## le pagbu be fi le namcu poi le selmi'e cu cusku ke'a to `5176, 16. Local/Global Subrs` toi
    list[int(number) + list.len.bias]
  var at = 0
  while at < code.len and not pen.is_done:
    let first = code.byteAt(at)
    if first == 255:
      pen.stack.add float(code.int16At(at + 1)) +
          float(code.uint16At(at + 3)) / 65536
      at += 5
      continue
    if first == 28 or first >= 32:
      pen.stack.add code.numberRead(at)
      continue
    inc at
    case first
    of 1, 3, 18, 23, 19, 20:
      # pa stuzi sinxa na tarmi da
      #   .i ku'i le klani be ri cu jdice le ni clani be le bavla'i
      pen.hints += pen.stack.len div 2
      if first in [19, 20]: at += (pen.hints + 7) div 8
    of 4: pen.moved(0, pen.stack[^1])
    of 21: pen.moved(pen.stack[^2], pen.stack[^1])
    of 22: pen.moved(pen.stack[^1], 0)
    of 10, 29:
      let number = pen.stack.pop
      pen.ran((if first == 10: parts else: shared).biased(number), parts, shared, depth + 1)
      continue
    of 11: return
    of 14:
      pen.moved(0, 0)
      pen.is_done = true
    else: pen.drawn(first)
    pen.stack.setLen 0


func traced*(code: string, parts, shared: seq[string] = @[]): seq[Edge] =
  ## ro linji pe le korbi be pa tarmi poi `code` cu ciska ke'a
  var pen: Pen
  pen.ran(code, parts, shared, 0)
  pen.edges


func laidOut(table: string): Layout =
  ## tcidu le stuzi be ro pagbu pe pa cartu po'u `CFF`
  let
    (_, at_tops) = table.indexRead(table.byteAt(2))
    (tops, at_texts) = table.indexRead(at_tops)
    (_, at_shared) = table.indexRead(at_texts)
    top = tops[0].entriesRead
    size = int(top[KEY_PRIVATE][0])
  result.shared = table.indexRead(at_shared)[0]
  result.at_shapes = int(top[KEY_GLYPHS][0])
  result.at_private = int(top[KEY_PRIVATE][1])
  result.private = table[result.at_private..<result.at_private+size].entriesRead
  if KEY_PARTS in result.private:
    result.parts = table.indexRead(result.at_private + int(result.private[KEY_PARTS][0]))[0]


func nominal(layout: Layout): int = int(layout.private.getOrDefault(KEY_NOMINAL, @[0.0])[0])
  ## le ni ganra poi pa tarmi cu jmina pa namcu ke'a


func outlines*(table: string): seq[seq[Edge]] =
  ## ro linji pe le korbi be ro tarmi pe pa cartu po'u `CFF` ta'i le porsi be lo lertarmi
  let layout = table.laidOut
  table.indexRead(layout.at_shapes)[0].mapIt(it.traced(layout.parts, layout.shared))


func indexLaid*(items: seq[string]): string =
  ## ciska pa liste be lo selci'a to `5176, 5` toi
  if items.len == 0: return toBytes16(0)
  let
    whole = 1 + items.mapIt(it.len).foldl(a + b, 0)
    size = if whole < 1 shl 8: 1 elif whole < 1 shl 16: 2 else: 3
  func offset(value: int): string =
    ## ciska pa stuzi ta'i le ni clani pe `size`
    for n in countdown(size - 1, 0): result.add char((value shr (8 * n)) and 0xFF)
  result = items.len.toBytes16 & char(size)
  var at = 1
  result.add at.offset
  for item in items:
    at += item.len
    result.add at.offset
  for item in items: result.add item


func toNumber*(value: int): string =
  ## ciska pa namcu be pa tarmi to `5177, Table 1` toi
  if value in -107..107: $char(value + 139)
  elif value in 108..1131: $char((value - 108) shr 8 + 247) & $char((value - 108) and 0xFF)
  elif value in -1131 .. -108: $char((-value - 108) shr 8 + 251) & $char((-value - 108) and 0xFF)
  else: char(28) & toBytes16(value)


func toLong(value: int): string = char(29) & toBytes16(value shr 16) & toBytes16(value)
  ## ciska pa namcu poi ro roi ponse mu bivjetka ne'i pa liste to `5176, Table 3` toi


func partsRead(dict: string): seq[(int, string)] =
  ## ro cmene pe pa liste .e le bivjetka be ro namcu be ri
  var (at, start) = (0, 0)
  while at < dict.len:
    case dict.byteAt(at)
    of 0..21:
      let
        is_long = dict.byteAt(at) == MARK_LONG
        key = if is_long: 256 + dict.byteAt(at + 1) else: dict.byteAt(at)
      result.add (key, dict[start..<at])
      at += 1 + ord(is_long)
      start = at
    of 29: at += 5
    of 30:
      inc at
      while (dict.byteAt(at) and 0xF) != 0xF: inc at
      inc at
    else: discard dict.numberRead(at)


func namesRead(table: string, at, count: int): seq[int] =
  ## le namcu be le cmene be ro lertarmi poi bavla'i le pamoi to `5176, 13` toi
  var at = at + 1
  let form = table.byteAt(at - 1)
  while result.len < count - 1:
    let first = table.uint16At(at)
    at += 2
    var left = 0
    for n in 0..<form: left = left shl 8 or table.byteAt(at + n)
    at += form
    for n in 0..left: result.add first + n


func shapesRead*(table: string): tuple[codes, shared: seq[string], nominal: int] =
  ## ro tarmi .e ro pagbu poi ro tarmi ka'e cpedu ku'o .e le ni ganra poi pa namcu cu se jmina ke'a
  let layout = table.laidOut
  (table.indexRead(layout.at_shapes)[0], layout.shared, layout.nominal)


func rebuilt*(
  table: string, codes, shared: seq[string], count_new: int, box = none(array[4, int])
): string =
  ## le cartu poi `codes` .e `shared` cu basti le tarmi .e le pagbu be ro lertai pe ke'a
  ##   .i `count_new` cu klani lo cnino lertarmi
  let
    (names, at_tops) = table.indexRead(table.byteAt(2))
    (tops, at_texts) = table.indexRead(at_tops)
    texts = table.indexRead(at_texts)[0]
    layout = table.laidOut
    top = tops[0].entriesRead
    size = int(top[KEY_PRIVATE][0])
    at_parts = int(layout.private.getOrDefault(KEY_PARTS, @[0.0])[0])
    at_end = if at_parts == 0: layout.at_private + size
      else: table.indexRead(layout.at_private + at_parts)[1]
    private = table[layout.at_private..<at_end]
  doAssert at_parts == 0 or at_parts >= size, "Parts should follow private part."
  doAssert box.isNone or KEY_BOX in top, "Table should have box that new one replaces."
  doAssert top.getOrDefault(KEY_ENCODING, @[0.0])[0] <= 1, "Encoding should be known one."

  # ro cnino lertarmi cu cpacu pa cmene ki'u lo nu le lertai cu cpedu la'e di'u
  let at_old = int(top.getOrDefault(KEY_NAMES, @[0.0])[0])
  doAssert count_new == 0 or at_old > 2, "Font should name its own glyphs."
  var ids = if at_old > 2: table.namesRead(at_old, codes.len - count_new) else: @[]
  for k in 0..<count_new: ids.add STRINGS_KNOWN + texts.len + k
  let texts_new = texts & toSeq(0..<count_new).mapIt("z" & $it)
  var (charset, k) = ((if ids.len > 0: $char(2) else: ""), 0)
  while k < ids.len:
    var n = k
    while n + 1 < ids.len and ids[n + 1] == ids[n] + 1: inc n
    charset.add ids[k].toBytes16 & toBytes16(n - k)
    k = n + 1

  func topLaid(at_names, at_shapes, at_private: int): string =
    ## ciska le ralju liste
    ##   .i ro namcu poi cusku pa stuzi cu ponse mu bivjetka
    ##   .i se ki'u bo le ni le liste cu clani na cenba va'o lo nu lo stuzi cu cenba
    for (key, bytes) in tops[0].partsRead:
      result.add(
        if key == KEY_NAMES and at_old > 2: at_names.toLong
        elif key == KEY_GLYPHS: at_shapes.toLong
        elif key == KEY_PRIVATE: size.toLong & at_private.toLong
        elif key == KEY_BOX and box.isSome: box.get.mapIt(it.toLong).join
        else: bytes)
      if key >= 256: result.add char(MARK_LONG) & char(key - 256) else: result.add char(key)
  # le stuzi be ro liste cu cfari ba lo nu le ralju liste cu se merli
  let
    before = table[0..<table.byteAt(2)] & names.indexLaid
    after = texts_new.indexLaid & shared.indexLaid
    shapes = codes.indexLaid
    at_names = before.len + @[topLaid(0, 0, 0)].indexLaid.len + after.len
    at_shapes = at_names + charset.len
  before & @[topLaid(at_names, at_shapes, at_shapes + shapes.len)].indexLaid & after & charset &
      shapes & private


func widened*(table: string, glyph, width: int): string =
  ## le cartu poi pa kunti lertarmi be ke'a cu ganra `width`
  ##   .i `hmtx` cu vasru le mintu namcu
  ##   .i ku'i su'o samtci cu tcidu le namcu pe le tarmi
  ##   .i da'i va'o lo nu re namcu cu frica kei le kunti stuzi cu ganra `6–9 px` po'o
  ##   .i mi pu merli la'e di'u ne'i `headless shell 153` de'i `2027-01-02`
  let layout = table.laidOut
  var codes = table.indexRead(layout.at_shapes)[0]
  doAssert codes[glyph].traced(layout.parts, layout.shared).len == 0,
      "Glyph that takes new width should draw nothing; got `" & $glyph & "`."
  codes[glyph] = toNumber(width - layout.nominal) & char(14)
  table.rebuilt(codes, layout.shared, count_new = 0)
