## cipra lo nu tcidu le tarmi be ro lertarmi to `tools/outlines.nim` .e `#2342D1` toi
##   .i ro tordu selmi'e pe la'o gy. Type 2 .gy. cu ponse pa clani tarmi poi cusku le mintu
##   .i se ki'u bo ro cipra cu karbi re tarmi be pa linji
##   .i ti nitcu no lertai
##   .i `tests/browser/suite_letters.nim` cu cipra le jetnu lertai

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, tables, unittest]

import ../../tools/outlines {.all.}  # `partsRead` .e `namesRead` cu na se dunda ro drata samtci
import ./shapes


const  # lo stodi pe le cipra
  ENDED = "\x0E"  ## le selmi'e poi fanmo pa tarmi
  STEPS = [12.0, -7, 30, 45, -60, 9, 101, -110, 88, 3, -4, 250, -300, 17]
    ## lo namcu poi le cipra cu punji ke'a ro selmi'e
    ##   .i ri vasru lo namcu poi cpedu pa bivjetka .a re ri .a ci ri


func coded(number: float): string =
  ## pa namcu ta'i le mintu tadji be le lertai
  let value = int(number)
  if abs(value) <= 107: return $char(value + 139)
  if abs(value) <= 1131:
    let rest = abs(value) - 108
    return $char((if value > 0: 247 else: 251) + rest div 256) & $char(rest mod 256)
  $char(28) & $char((value shr 8) and 0xFF) & $char(value and 0xFF)


func real(number: SomeNumber): float = float(number)
  ## pa namcu poi ka'e na mulno
func coded(operator: int, numbers: varargs[float, real]): string =
  ## pa selmi'e .e ro namcu be ri
  numbers.toSeq.map(coded).join & $char(operator)


func drawn(steps: string): seq[Edge] = traced(coded(21, 50, 60) & steps & ENDED)
  ## ro linji be pa tarmi poi cfari bu'u pa stuzi


suite "Internal: Outlines":
  test "Short form of each operator draws what its long form draws":
    let s = STEPS
    for (name, short, long) in [
        ("hlineto", coded(6, s[0], s[1], s[2]), coded(5, s[0], 0, 0, s[1], s[2], 0)),
        ("vlineto", coded(7, s[0], s[1], s[2]), coded(5, 0, s[0], s[1], 0, 0, s[2])),
        ("hhcurveto", coded(27, s[0], s[1], s[2], s[3]), coded(8, s[0], 0, s[1], s[2], s[3], 0)),
        ("hhcurveto with side", coded(27, s[9], s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7]),
        coded(8, s[0], s[9], s[1], s[2], s[3], 0, s[4], 0, s[5], s[6], s[7], 0)),
        ("vvcurveto", coded(26, s[0], s[1], s[2], s[3]), coded(8, 0, s[0], s[1], s[2], 0, s[3])),
        ("vvcurveto with side", coded(26, s[9], s[0], s[1], s[2], s[3]),
        coded(8, s[9], s[0], s[1], s[2], 0, s[3])),
        ("hvcurveto", coded(31, s[0], s[1], s[2], s[3]), coded(8, s[0], 0, s[1], s[2], 0, s[3])),
        ("hvcurveto with end", coded(31, s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7], s[8]),
        coded(8, s[0], 0, s[1], s[2], 0, s[3], 0, s[4], s[5], s[6], s[7], s[8])),
        ("vhcurveto", coded(30, s[0], s[1], s[2], s[3]), coded(8, 0, s[0], s[1], s[2], s[3], 0)),
        ("vhcurveto with end", coded(30, s[0], s[1], s[2], s[3], s[4]),
        coded(8, 0, s[0], s[1], s[2], s[3], s[4])),
        ("rcurveline", coded(24, s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7]),
        coded(8, s[0], s[1], s[2], s[3], s[4], s[5]) & coded(5, s[6], s[7])),
        ("rlinecurve", coded(25, s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7]),
        coded(5, s[0], s[1]) & coded(8, s[2], s[3], s[4], s[5], s[6], s[7]))]:
      checkpoint name
      check short.drawn == long.drawn
      check short.drawn.len > 1


  test "Contour closes at its start, and next contour starts where pen moves":
    let edges = traced(coded(21, 10, 20) & coded(5, 100, 0, 0, 100) & coded(22, 50) &
        coded(7, 30) & ENDED)
    check edges[0].a == (10.0, 20.0) and edges[2] == ((110.0, 120.0), (10.0, 20.0))
    check edges[3].a == (160.0, 120.0) and edges[^1].b == (160.0, 120.0)


  test "Width and hints before outline move no line":
    let plain = coded(21, 50, 60) & coded(6, 30, 40) & ENDED
    for (name, code) in [("width before move", coded(21, 500, 50, 60) & coded(6, 30, 40) & ENDED),
        ("stems", coded(1, 10, 20) & coded(3, 5, 6) & plain),
        ("width before stems", coded(1, 500, 10, 20) & plain),
        ("mask of 2 stems", coded(18, 10, 20) & coded(19, 5, 6) & "\xC0" & plain),
        ("mask of 9 stems", coded(18, 1, 2, 3, 4, 5, 6, 7, 8) & coded(19, 1, 2, 3, 4, 5, 6, 7, 8,
        9, 10) & "\xC0\x80" & plain)]:
      checkpoint name
      check code.traced == plain.traced


  test "Part that outline calls draws as its own code does":
    let
      part = coded(5, 30, 40)
      whole = coded(21, 50, 60) & part & part & ENDED
    for (operator, parts, shared) in [(10, @[part & "\x0B"], newSeq[string]()),
        (29, newSeq[string](), @[part & "\x0B"])]:
      let call = coded(operator, -107)  # le pamoi pagbu be pa cmalu liste cu ponse li ni'u 107
      check traced(coded(21, 50, 60) & call & call & ENDED, parts, shared) == whole.traced


  test "List gives each of its parts and the place after it, and names keep their numbers":
    let (items, next) = indexRead("..\x00\x03\x01\x01\x03\x03\x06abcdeX", 2)
    check items == @["ab", "", "cde"] and next == 14
    check indexRead("\x00\x00X", 0) == (newSeq[string](), 2)
    check (coded(17, 700) & coded(18, -300, 12)).entriesRead ==
        {17: @[700.0], 18: @[-300.0, 12.0]}.toTable


  test "Empty shape takes its new width, and each other shape draws as before":
    let
      call = coded(10, -107)
      drawing = coded(21, 50, 60) & call & call & ENDED
      codes = [ENDED, drawing, coded(223.0 - float(WIDTH_NOMINAL)) & ENDED, drawing]
      (table, at_shapes) = codes.tableMade([coded(5, 30, 40) & "\x0B"])
    check table.outlines[1].len > 1 and table.outlines[1] == table.outlines[3]
    # pa kunti tarmi cu cusku no namcu .a pa namcu
    for glyph in [0, 2]:
      for width in [0, 500, 2000]:
        let
          made = table.widened(glyph, width)
          (tops, _) = made.indexRead(made.indexRead(made[2].ord)[1])
          (held, _) = made.indexRead(int(tops[0].entriesRead[17][0]))
        check made.outlines == table.outlines
        check (held[glyph][0..^2] & char(20)).entriesRead[20] == @[float(width - WIDTH_NOMINAL)]
        check held[glyph][^1] == ENDED[0]
        for k, code in codes:
          if k != glyph: check held[k] == code


  test "Number goes into shape and comes back, in as few bytes as it can":
    for value in toSeq(-1200..1200) & @[-32768, -32767, 32766, 32767]:
      let bytes = value.toNumber
      checkpoint $value
      check (bytes & char(20)).entriesRead[20] == @[float(value)]
      check bytes.len == (if abs(value) <= 107: 1 elif abs(value) <= 1131: 2 else: 3)


  test "List of any length goes into table and comes back":
    # pa stuzi cu ponse pa bivjetka .a re ri .a ci ri
    #   .i ro re klani cu lamji le korbi be ri
    for lengths in [newSeq[int](), @[0], @[3, 0, 5], @[200, 60], @[254], @[255], @[256],
        @[65_534], @[65_535], @[65_536], @[70_000, 1]]:
      let items = lengths.mapIt(repeat('a', it))
      checkpoint $lengths
      check indexRead(".." & items.indexLaid & "X", 2) == (items, 2 + items.indexLaid.len)


  test "Table written anew keeps each shape and name, and takes new shapes after them":
    let
      call = coded(10, -107)
      codes = @[ENDED, coded(21, 50, 60) & call & call & ENDED, coded(21, 9, 8) & call & ENDED]
      fresh = coded(21, 5, 6) & coded(29, -107) & ENDED
      part = coded(5, 30, 40) & "\x0B"
      (table, _) = codes.tableMade([part], ["held", "too"], is_named = true)
      box = [-7, -300, 1200, 40_000]
      made = table.rebuilt(codes & fresh, @[part], count_new = 1, some(box))
      (tops, at_texts) = made.indexRead(made.indexRead(made[2].ord)[1])
      (texts, _) = made.indexRead(at_texts)
      parts = tops[0].partsRead.toTable
    check made.outlines[0..^2] == table.outlines and made.outlines[1].len > 1
    check made.outlines[^1] == (coded(21, 5, 6) & coded(5, 30, 40) & ENDED).traced
    check made.shapesRead == (codes & fresh, @[part], WIDTH_NOMINAL)
    let at_names = int((parts[15] & char(15)).entriesRead[15][0])
    check made.namesRead(at_names, 4) == @[1, 2, 391 + 2] and
        texts == @["held", "too", "z0"]
    check (parts[5] & char(5)).entriesRead[5] == box.mapIt(float(it))
    check (parts[KEY_LINE] & char(5)).entriesRead[5] == @[-100.0]  # le cmene cu ponse re bivjetka
