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
##   | `widened`     | le cartu poi pa kunti lertarmi be ke'a cu ganra  | `5177, 3.1`           |
##   |---------------|--------------------------------------------------|-----------------------|
##
## ni'o ro korcu linji cu binxo so'o sirji linji to `PIECES_CURVE` toi
##   .i ki'u bo `tools/letters.nim` cu cpedu lo zunle .e lo pritu be pa tarmi po'o
##
## ni'o lo jdima
##   .i pa lertai poi vasru `CID` .a pa selmi'e poi na se skicu cu rinka lo nu le zbasu cu sisti
##   .i la'e di'u cu xagmau lo nu le tarmi cu srera

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, tables]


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
  KEY_NOMINAL = 21  ## le cmene be le ni ganra poi pa tarmi cu jmina pa namcu ke'a to `5176, 15` toi
  MARK_LONG = 12  ## le pamoi bivjetka be pa cmene poi ponse re bivjetka


func byteAt(bytes: string, at: int): int = bytes[at].ord
  ## tcidu pa bivjetka
func wordAt(bytes: string, at: int): int = int(cast[int16](bytes.byteAt(at) shl 8 or
    bytes.byteAt(at + 1)))
  ## tcidu pa namcu poi ponse re bivjetka gi'e ka'e mleca li 0


func toBytes16*(number: int): string = $char((number shr 8) and 0xFF) & $char(number and 0xFF)
  ## ciska pa namcu sepi'o re bivjetka


func indexRead*(table: string, at: int): (seq[string], int) =
  ## ro selci'a be pa liste be'o .e le stuzi poi bavla'i le liste
  let count = table.byteAt(at) shl 8 or table.byteAt(at + 1)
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
    result = float(bytes.wordAt(at + 1))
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


func ran(pen: var Pen, code: string, parts, shared: seq[string], depth: int) =
  ## le pinsi cu zukte ro selmi'e pe `code`
  ##   .i pa selmi'e ka'e cpedu pa pagbu pe `parts` .a `shared`
  doAssert depth <= DEPTH_MOST, "Calls should nest at most `" & $DEPTH_MOST & "` deep."
  func biased(list: seq[string], number: float): string =
    ## le pagbu be fi le namcu poi le selmi'e cu cusku ke'a to `5176, 16. Local/Global Subrs` toi
    list[int(number) + (if list.len < 1240: 107 elif list.len < 33900: 1131 else: 32768)]
  var at = 0
  while at < code.len and not pen.is_done:
    let first = code.byteAt(at)
    if first == 255:
      pen.stack.add float(code.wordAt(at + 1)) +
          float(code.byteAt(at + 3) shl 8 or code.byteAt(at + 4)) / 65536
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


func outlines*(table: string): seq[seq[Edge]] =
  ## ro linji pe le korbi be ro tarmi pe pa cartu po'u `CFF` ta'i le porsi be lo lertarmi
  let layout = table.laidOut
  table.indexRead(layout.at_shapes)[0].mapIt(it.traced(layout.parts, layout.shared))


func widened*(table: string, glyph, width: int): string =
  ## le cartu poi pa kunti lertarmi be ke'a cu ganra `width`
  ##   .i `hmtx` cu vasru le mintu namcu
  ##   .i ku'i su'o samtci cu tcidu le namcu pe le tarmi
  ##   .i da'i va'o lo nu re namcu cu frica kei le kunti stuzi cu ganra `6–9 px` po'o
  ##   .i mi pu merli la'e di'u ne'i `headless shell 153` de'i `2027-01-02`
  ##   .i le sivni liste cu bilga lo nu bavla'i le liste be lo tarmi
  ##   .i ki'u bo pa namcu po'o cu cusku le stuzi be ri
  let
    layout = table.laidOut
    (codes, at_next) = table.indexRead(layout.at_shapes)
    nominal = int(layout.private.getOrDefault(KEY_NOMINAL, @[0.0])[0])
    code = char(28) & toBytes16(width - nominal) & char(14)
    change = code.len - codes[glyph].len
    size = table.byteAt(layout.at_shapes + 2)
    at_code = layout.at_shapes + 3 + (codes.len + 1) * size +
        codes[0..<glyph].mapIt(it.len).foldl(a + b, 0)
    at_mark = table.find(char(28) & layout.at_private.toBytes16 & char(KEY_PRIVATE))
  doAssert codes[glyph].traced(layout.parts, layout.shared).len == 0,
      "Glyph that takes new width should draw nothing; got `" & $glyph & "`."
  doAssert layout.at_private == at_next and at_mark in 0..<layout.at_shapes,
      "Private part should follow shapes, with its place in 2 bytes; got `" &
      $layout.at_private & "`."

  # ro stuzi poi bavla'i le lertarmi cu zenba lo mintu namcu
  result = table[0..<at_code] & code & table[at_code+codes[glyph].len..^1]
  for k in glyph+1..codes.len:
    let at = layout.at_shapes + 3 + k * size
    var rest = change
    for n in countdown(size - 1, 0):
      rest += result.byteAt(at + n)
      result[at+n] = char(rest and 0xFF)
      rest = rest shr 8
    doAssert rest == 0, "Place of shape should fit in `" & $size & "` bytes."
  for k, letter in toBytes16(layout.at_private + change): result[at_mark+1+k] = letter
