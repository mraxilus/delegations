## Hold reader of font faces to OpenType Specification 1.9.1, and its cubic outlines to Technical
##     Notes 5176 and 5177 of Adobe.
##   Font faces are built in `letter_faces.nim`, and each outline is worked out by hand here.
##   Those of store are held by `tests/window/suite_lines.nim`, against what fontTools reads.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strformat, strutils, unicode, unittest]

import ../../src/glazier/[glyphs, letters]
import ./[fixtures, font_faces, letter_faces]


const  #  Name contours that outlines are built of, each point with whether it goes through.
  TRIANGLE: seq[Dot] = @[(0, 0, true), (100, 0, true), (50, 80, true)]
  SAID_TRIANGLE = "M0,0 L100,0 L50,80 L0,0"  ## Hold steps that it takes.

var  #  Hold what each test reads; global, since font face is large.
  FACE: FontFace
  STEPS: seq[StepOutline]


func blanks(count: int): seq[seq[uint8]] = outlined([TRIANGLE]) & newSeqWith(
  count - 1,
  newSeq[uint8]()
)
  ## Give so many glyphs, of which first one alone has outline.

proc read(built: Built) = FACE.read(built.build)
  ## Read font face that is built.


proc letter(code: int): int =
  ## Find glyph of letter; -1 where font face lacks it.
  let glyph = FACE.glyph(Rune(code))
  if glyph.isNone: -1 else: int(glyph.get)


proc said(glyph: int): string =
  ## Write steps of outline by their signs in SVG, and each part that they stand in as `@`.
  ##   Curve whose end font face leaves out is `q`, and one whose end it states `Q`.
  FACE.outline(uint16(glyph), STEPS)
  var steps: seq[string]
  for step in STEPS:
    steps.add case step.kind
      of KindStep.None: "?"
      of KindStep.Move: &"M{step.x},{step.y}"
      of KindStep.Line: &"L{step.x},{step.y}"
      of KindStep.Quadratic: &"q{step.x_first},{step.y_first},{step.x},{step.y}"
      of KindStep.QuadraticStated: &"Q{step.x_first},{step.y_first},{step.x},{step.y}"
      of KindStep.Cubic:
        &"C{step.x_first},{step.y_first},{step.x_last},{step.y_last},{step.x},{step.y}"
      of KindStep.Part: &"@{step.x},{step.y}"
  steps.join(" ")


proc drawn(parts: varargs[seq[uint8]]): string =
  ## Say what program of one letter draws.
  FACE.read cubicFace(cubicTable([program(parts)]), 1)
  said(0)



suite "cmap — Character to Glyph Index Mapping Table":
  test "format 4 maps each letter of a segment, and no other":
    read Built(
      advances: @[500],
      glyphs: blanks(40),
      letters: segmented([(65, 70, 3), (97, 97, 20), (8364, 8365, 30)])
    )
    for (code, glyph) in [(64, -1), (65, 3), (70, 8), (71, -1), (96, -1), (97, 20), (98, -1)]:
      checkpoint $code
      check letter(code) == glyph  # cmap, format 4: `startCode`, `endCode`, `idDelta`.
    check letter(8364) == 30 and letter(8365) == 31 and letter(8366) == -1
    check letter(0xffff) == -1  # Last segment maps to glyph that stands for what is missing.
    check letter(0x1d400) == -1  # Format 4 names no letter past 65535.


  test "format 4 reads a segment from its list, and shifts what it finds there but zero":
    read Built(
      advances: @[500],
      glyphs: blanks(40),
      letters: listedSegment(65, [10, 0, 12], shift = 5)
    )
    check [letter(65), letter(66), letter(67)] == [15, -1, 17]  # cmap, format 4: `idRangeOffset`.


  test "a table that maps letters by another code than Unicode is passed over":
    let (right, wrong) = (segmented([(65, 66, 1)]), segmented([(65, 66, 20)]))
    for maps in [
      @[(1, 0, wrong), (3, 0, wrong), (3, 1, right)],  # Macintosh, then symbols of Windows.
      @[(0, 3, right), (1, 0, wrong)],  # Unicode itself.
      @[(3, 1, right), (3, 2, wrong)],  # Shift JIS.
      @[(3, 1, wrong), (3, 10, ranging([(65, 66, 1)]))],  # Format 12 goes first, where both stand.
      @[(0, 4, ranging([(65, 66, 1)])), (3, 1, wrong)],
    ]:
      read Built(advances: @[500], glyphs: blanks(40), maps: maps)
      check letter(65) == 1 and letter(66) == 2  # cmap: `platformID`, `encodingID`.
    expect AssertionDefect:
      read Built(advances: @[500], glyphs: blanks(40), maps: @[(1, 0, wrong)])


  test "format 12 maps letters past 65535 too":
    read Built(
      advances: @[500],
      glyphs: blanks(40),
      letters: ranging([(65, 66, 1), (0x1d400, 0x1d404, 10)])
    )
    for (code, glyph) in [(64, -1), (65, 1), (66, 2), (67, -1), (0x1d3ff, -1), (0x1d400, 10)]:
      checkpoint $code
      check letter(code) == glyph  # cmap, format 12: `startCharCode`, `startGlyphID`.
    check letter(0x1d404) == 14 and letter(0x1d405) == -1
    # Bytes after last range name none, though they read as range of all letters.
    read Built(
      advances: @[500],
      glyphs: blanks(40),
      letters: ranging([(65, 66, 1)]) & words(0, 60, 16, 0xffff, 0, 5)
    )
    check letter(66) == 2 and letter(67) == -1


  test "a letter whose glyph the font face does not have is none":
    read Built(advances: @[500], glyphs: blanks(3), letters: segmented([(65, 90, 1)]))
    check [letter(65), letter(66), letter(67)] == [1, 2, -1]



suite "hmtx, hhea and head — Metrics":
  test "glyphs past the last advance share it":
    read Built(
      advances: @[500, 600, 700],
      glyphs: blanks(5),
      ascent: 900,
      descent: 250,
      units: 2048
    )
    for (glyph, advance) in {0: 500, 1: 600, 2: 700, 3: 700, 4: 700}:
      check FACE.advance(uint16(glyph)) == advance  # hmtx: `numberOfHMetrics`.
    check FACE.units == 2048 and FACE.reach == (ascent: 900, descent: 250, gap: 0)


  test "how far letters reach stands in hhea, or in OS/2 where the font face says so":
    # OS/2: `fsSelection` has bit 7 for it. FreeType asks `OS/2` too where `hhea` holds zeros.
    const (own, none) = ((700, 300, -90), (0, 0, 0))
    for (line, version, flags, other, reach) in [
      ((900, 250, 40), 4, 0, own, (900, 250, 40)), ((900, 250, 40), 4, 128, own, own),
      ((900, 250, 40), 4, 127 + 256, own, (900, 250, 40)),
      ((900, 250, 40), 0xffff, 128, own, (900, 250, 40)), (none, 4, 0, own, own),
      (none, 4, 0, none, (1_000, 400, 0)), ((0, 250, 40), 4, 0, own, (0, 250, 40)),
      (none, 0xffff, 0, own, none),
    ]:
      read Built(
        advances: @[500],
        glyphs: blanks(1),
        ascent: line[0],
        descent: line[1],
        gap: line[2],
        others: @{"OS/2": system(version, flags, other, (1_000, 400))},
      )
      checkpoint &"{line} {version} {flags} {other}"
      check FACE.reach == (ascent: reach[0], descent: reach[1], gap: reach[2])
    read Built(advances: @[500], glyphs: blanks(1), ascent: 900, descent: 250, gap: 40)
    check FACE.reach == (ascent: 900, descent: 250, gap: 40)


  test "a glyph that the font face does not have is refused":
    read Built(advances: @[500], glyphs: blanks(2))
    expect AssertionDefect: discard FACE.advance(2)
    expect AssertionDefect: FACE.outline(2, STEPS)



suite "glyf — Glyph Data":
  test "points that an outline goes through are joined by lines":
    for is_long in [false, true]:
      read Built(
        advances: @[500],
        glyphs: @[outlined([TRIANGLE]), @[], outlined([TRIANGLE])],
        is_long: is_long
      )
      check said(0) == SAID_TRIANGLE and said(2) == SAID_TRIANGLE
      check said(1) == ""  # loca: glyph with no outline has place of next one.


  test "a point that it bends towards makes a curve, and one between two such is left out":
    read Built(advances: @[500], glyphs: @[outlined([@[
      (0, 0, true), (50, 100, false), (100, 0, true), (120, -40, false), (60, -80, false)
    ]])])
    check said(0) == "M0,0 Q50,100,100,0 q120,-40,90,-60 Q60,-80,0,0"


  test "an outline that begins with a bend starts at its last point, or midway to it":
    # OpenType leaves start open; FreeType takes last point, and else middle of both.
    read Built(
      advances: @[500],
      glyphs: @[
        outlined([@[(50, 100, false), (100, 0, true), (0, 0, true)]]),
        outlined([@[(0, 0, false), (100, 0, false), (100, 100, false), (0, 100, false)]]),
      ]
    )
    check said(0) == "M0,0 Q50,100,100,0 L0,0"
    check said(1) == "M0,50 q0,0,50,0 q100,0,100,50 q100,100,50,100 q0,100,0,50"


  test "each part of an outline has its own points, and one with no part shows nothing":
    let moved = TRIANGLE.mapIt((it.x + 200, it.y + 7, it.is_on))
    read Built(
      advances: @[500], glyphs: @[outlined([TRIANGLE, moved, TRIANGLE]), words(0, 0, 0, 0, 0, 0)]
    )
    check said(0) == SAID_TRIANGLE & " M200,7 L300,7 L250,87 L200,7 " & SAID_TRIANGLE
      # glyf: `endPtsOfContours`.
    check said(1) == ""  # glyf: `numberOfContours`.


  test "flags repeat, and short places and equal ones take less room":
    # Four points: one flag for all but last, steps of one byte across, and none up.
    #   Three bytes of hints stand before them.
    let bytes = words(1, 0, 0, 0, 0, 3, 3) & @[7'u8, 7, 7] &
        @[uint8(1 or 2 or 16 or 32 or 8), 2, uint8(1 or 2 or 4)] & @[10'u8, 20, 30, 40] & @[25'u8]
    read Built(advances: @[500], glyphs: @[bytes])
    check said(0) == "M10,0 L30,0 L60,0 L20,-25 L10,0"  # glyf: `X_SHORT_VECTOR` and its like.


  test "parts keep their places apart, and those within parts add up":
    read Built(
      advances: @[500],
      glyphs: @[
        outlined([TRIANGLE]),
        composed([at(0, 10, 20), at(0, -30, 40)]),
        composed([at(1, 100, 0), at(0, 5, 5)]),
        composed([at(0, 10, -20), at(0, -30, 40)], is_short = true),
      ]
    )
    check said(3) == &"@10,-20 {SAID_TRIANGLE} @-30,40 {SAID_TRIANGLE}"
    check said(1) == &"@10,20 {SAID_TRIANGLE} @-30,40 {SAID_TRIANGLE}"
    check said(2) ==
        &"@100,0 @10,20 {SAID_TRIANGLE} @100,0 @-30,40 {SAID_TRIANGLE} @5,5 {SAID_TRIANGLE}"


  test "a part is scaled or turned before it is moved":
    read Built(
      advances: @[500],
      glyphs: @[
        outlined([TRIANGLE]),
        composed([at(0, 10, 20, share(0.5))]),
        composed([at(0, 10, 20, share(-1.0), share(0.5))]),
        composed([at(0, 10, 20, share(0.0), share(1.0), share(-1.0), share(0.0))]),
        composed([at(0, 10, 20, share(0.5))], flags = 2048),  # `SCALED_COMPONENT_OFFSET`.
        composed([at(1, 0, 0, share(-1.0), share(1.0))]),
        composed([  # Each form of turn takes other room, and part after it has to be found.
          at(0, 1, 2, share(0.5)), at(0, 3, 4, share(1.0), share(0.5)),
          at(0, 5, 6, share(0.0), share(1.0), share(-1.0), share(0.0)), at(0, 7, 8),
        ]),
      ]
    )
    check said(1) == "@10,20 M0,0 L50,0 L25,40 L0,0"
    check said(2) == "@10,20 M0,0 L-100,0 L-50,40 L0,0"
    check said(3) == "@10,20 M0,0 L0,100 L-80,50 L0,0"
    check said(4) == "@5,10 M0,0 L50,0 L25,40 L0,0"
    check said(5) == "@0,0 @-10,20 M0,0 L-50,0 L-25,40 L0,0"  # Place within part is turned too.
    check said(6) == "@1,2 M0,0 L50,0 L25,40 L0,0 @3,4 M0,0 L100,0 L50,40 L0,0 " &
        &"@5,6 M0,0 L0,100 L-80,50 L0,0 @7,8 {SAID_TRIANGLE}"


  test "a place that falls on half a unit goes away from zero":
    read Built(
      advances: @[500],
      glyphs: @[
        outlined([@[(0, 0, true), (50, 50, true), (-50, -50, true)]]),
        composed([at(0, 0, 0, share(0.25))], x_least = 0),
      ]
    )
    check said(1) == "@0,0 M0,0 L13,13 L-13,-13 L0,0"  # FreeType: `FT_MulFix`.


  test "a glyph begins where the font face says, and not where its outline does":
    # FreeType moves outline by what is between both, so glyph stands right of place before it.
    read Built(
      advances: @[500, 500, 500, 500],
      indents: @[25, -40, 70, 0],
      glyphs: @[
        outlined([TRIANGLE]),
        outlined([TRIANGLE], x_least = -300),
        composed([at(0, 1, 2)], x_least = 50),
        composed([at(0, 1, 2)], flags = 512, x_least = 50),  # `USE_MY_METRICS`.
      ]
    )
    check said(0) == &"@25,0 {SAID_TRIANGLE}"
    check said(1) == &"@260,0 {SAID_TRIANGLE}"
    check said(2) == &"@20,0 @1,2 {SAID_TRIANGLE}"
    check said(3) == &"@25,0 @1,2 {SAID_TRIANGLE}"


  test "glyphs are made of others eight deep, and one that is made of itself is refused":
    read Built(
      advances: @[500], glyphs: outlined([TRIANGLE]) & (0..8).mapIt(composed([at(it, 1, 0)])))
    check said(8) == "@1,0 ".repeat(8) & SAID_TRIANGLE
    expect AssertionDefect: discard said(9)
    read Built(advances: @[500], glyphs: @[composed([at(0, 0, 0)])])
    expect AssertionDefect: discard said(0)



suite "Technical Note 5177 — Type 2 Charstring Format":
  test "4.1: lines go by pairs, or across and up in turn":
    check drawn(numbers(10, 20), op(21), numbers(5, 6, 7, 8), op(5), op(14)) ==
        "M10,20 L15,26 L22,34"
    check drawn(numbers(10), op(22), numbers(5, 6, 7), op(6), op(14)) == "M10,0 L15,0 L15,6 L22,6"
    check drawn(numbers(10), op(4), numbers(5, 6, 7), op(7), op(14)) == "M0,10 L0,15 L6,15 L6,22"


  test "4.1: a width can stand before the first operator":
    check drawn(numbers(77, 10, 20), op(21), op(14)) == "M10,20"
    check drawn(numbers(77, 10), op(22), op(14)) == "M10,0"
    check drawn(numbers(77, 10), op(4), op(14)) == "M0,10"
    check drawn(numbers(77), op(14)) == ""


  test "4.1: curves go by six numbers, or by fewer where they set out straight":
    let start = program(numbers(0, 0), op(21))
    for (values, code, said) in [
      (@[1, 2, 3, 4, 5, 6, 1, 1, 1, 1, 1, 1], 8, "C1,2,4,6,9,12 C10,13,11,14,12,15"),
      (@[1, 2, 3, 4, 5, 6, 7, 8], 24, "C1,2,4,6,9,12 L16,20"),  # `rcurveline`.
      (@[7, 8, 1, 2, 3, 4, 5, 6], 25, "L7,8 C8,10,11,14,16,20"),  # `rlinecurve`.
      (@[1, 2, 3, 4], 27, "C1,0,3,3,7,3"),  # `hhcurveto`.
      (@[9, 1, 2, 3, 4, 1, 1, 1, 1], 27, "C1,9,3,12,7,12 C8,12,9,13,10,13"),
      (@[1, 2, 3, 4], 26, "C0,1,2,4,2,8"),  # `vvcurveto`.
      (@[9, 1, 2, 3, 4, 1, 1, 1, 1], 26, "C9,1,11,4,11,8 C11,9,12,10,12,11"),
      (@[1, 2, 3, 4], 31, "C1,0,3,3,3,7"),  # `hvcurveto`.
      (@[1, 2, 3, 4, 5], 31, "C1,0,3,3,8,7"),
      (@[1, 2, 3, 4, 1, 2, 3, 4, 5], 31, "C1,0,3,3,3,7 C3,8,5,11,9,16"),
      (@[1, 2, 3, 4], 30, "C0,1,2,4,6,4"),  # `vhcurveto`.
      (@[1, 2, 3, 4, 5], 30, "C0,1,2,4,6,9"),
      (@[1, 2, 3, 4, 1, 2, 3, 4, 5], 30, "C0,1,2,4,6,4 C7,4,9,7,14,11"),
    ]:
      checkpoint &"{code} of {values}"
      check drawn(start, numbers(values), op(code), op(14)) == "M0,0 " & said


  test "4.1: a flex is two curves":
    let start = program(numbers(0, 0), op(21))
    for (values, code, said) in [
      (@[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 50], 35, "C1,2,4,6,9,12 C16,20,25,30,36,42"),
      (@[1, 2, 3, 4, 5, 6, 7], 34, "C1,0,3,3,7,3 C12,3,18,0,25,0"),  # `hflex`.
      (@[1, 2, 3, 4, 5, 6, 7, 8, 9], 36, "C1,2,4,6,9,6 C15,6,22,14,31,0"),  # `hflex1`.
      (@[9, 2, 9, 4, 9, 6, 9, 8, 9, 1, 7], 37, "C9,2,18,6,27,12 C36,20,45,21,52,0"),  # `flex1`.
      (@[2, 9, 4, 9, 6, 9, 8, 9, 1, 9, 7], 37, "C2,9,6,18,12,27 C20,36,21,45,0,52"),
    ]:
      checkpoint &"{code} of {values}"
      check drawn(start, numbers(values), op(12, code), op(14)) == "M0,0 " & said


  test "4.3: hints are passed over, and a mask takes one bit for each":
    # Nine hints take two bytes of mask; last one of them would else draw.
    check drawn(
      numbers(1, 2, 3, 4, 5, 6, 7, 8), op(18),
      numbers(1, 2, 3, 4, 5, 6, 7, 8, 9, 10), op(19, 21, 21),
      numbers(10, 20), op(21), op(14)
    ) == "M10,20"
    for count in [1, 7, 8, 9, 16]:  # Mask of eight hints takes one byte, and that of nine two.
      let mask = @[20'u8] & newSeqWith((count + 7) div 8, 21'u8)
      checkpoint $count
      check drawn(
        numbers(toSeq(1 .. 2 * count)), op(1), mask, numbers(10, 20), op(21), op(14)
      ) == "M10,20"
    check drawn(
      numbers(1, 2), op(1), numbers(3, 4), op(3), op(20, 0), numbers(5), op(22), op(14)
    ) == "M5,0"


  test "B: a program puts forty-eight numbers aside, and one more is refused":
    let many = numbers(0, 0) & op(21) & numbers(toSeq(1..48))
    check drawn(many, op(5), op(14)).count('L') == 24
    expect AssertionDefect: discard drawn(many, numbers(49), op(5), op(14))


  test "3.2: numbers stand in each of their forms":
    check drawn(op(139, 140), op(21), op(14)) == "M0,1"
    check drawn(op(32, 246), op(21), op(14)) == "M-107,107"
    check drawn(op(247, 0, 250, 255), op(21), op(14)) == "M108,1131"
    check drawn(op(251, 0, 254, 255), op(21), op(14)) == "M-108,-1131"
    check drawn(numbers(-300, 300), op(21), op(14)) == "M-300,300"
    # 5.5, -4.75.
    check drawn(op(255, 0, 5, 128, 0), op(255, 255, 251, 64, 0), op(21), op(14)) == "M6,-5"


  test "4.7: a program calls parts of its own list and of the shared one":
    let
      line = program(numbers(5, 6), op(5))
      table = cubicTable(
        [program(numbers(0, 0), op(21), numbers(-107), op(10), numbers(-106), op(29), op(14))],
        shared = [program(op(11)), program(numbers(1, 1), op(5), numbers(-107), op(29), op(11))],
        own = [program(line, line, op(11))]
      )
    FACE.read cubicFace(table, 1)
    check said(0) == "M0,0 L5,6 L10,12 L11,13"
    # Number of part counts from middle of list, which moves as list grows (4.7, `bias`).
    for (count, middle) in {1239: 107, 1240: 1131, 33_899: 1131, 33_900: 32_768}:
      checkpoint $count
      let many = newSeqWith(count - 1, op(11))
      FACE.read cubicFace(cubicTable(
        [program(
          numbers(3, 4), op(21), numbers(-middle), op(10), numbers(count - 1 - middle), op(29),
          op(14)
        )],
        shared = many & @[program(line, op(11))],
        own = @[program(line, op(11))] & many
      ), 1)
      check said(0) == "M3,4 L8,10 L13,16"


  test "4.7: a part hands numbers back, and calls others ten deep at most":
    func call(part: int): seq[uint8] = program(numbers(part - 107), op(29))
      ## Write call of shared part.
    FACE.read cubicFace(
      cubicTable(
        [program(numbers(0, 0), op(21), call(0), op(5), op(14))],
        shared = [program(numbers(5, 6), op(11))]
      ),
      1
    )
    check said(0) == "M0,0 L5,6"  # Technical Note 5177, 4.7: numbers stay where part returns.
    for depth in [10, 11]:
      let
        chain = (1..<depth).mapIt(program(call(it), op(11))) & program(
          numbers(1, 1),
          op(21),
          op(11)
        )
        table = cubicTable([program(call(0), op(14))], shared = chain)
      FACE.read cubicFace(table, 1)
      if depth == 10: check said(0) == "M1,1"  # Appendix B: nesting of subroutine calls.
      else:
        expect AssertionDefect: discard said(0)


  test "a program that computes, or that never ends, is refused":
    for parts in [
      @[numbers(1, 2), op(12, 10), op(14)],  # `add`.
      @[numbers(1, 2), op(21)],
      @[numbers(0, 0, 65, 66), op(14)],  # Letter made of two others.
      @[op(11)],
    ]:
      expect AssertionDefect: discard drawn(parts)


  test "a font face states its units as the share of the em square that each has":
    const (thousandth, zero) = (@[30'u8, 0xa0, 0x01, 0xff], number(0))
    for (shares, is_taken) in {
      @[thousandth, zero, zero, thousandth]: true,
      @[thousandth, thousandth, zero, thousandth]: false,
      @[thousandth, zero, thousandth, thousandth]: false,
      @[thousandth, zero, zero, zero]: false,
      @[zero, zero, zero, thousandth]: false,
    }:
      let more = shares.concat & numbers(0, 0) & op(12, 7)  # `FontMatrix`.
      if is_taken: FACE.read cubicFace(cubicTable([program(op(14))], more = more), 1)
      else:
        expect AssertionDefect:
          FACE.read cubicFace(cubicTable([program(op(14))], more = more), 1)


  test "a font face says that its programs are of type 2, in each form of a number":
    for more in [numbers(2) & op(12, 6), op(141, 12, 6)]:
      FACE.read cubicFace(cubicTable([program(op(14))], more = more), 1)  # `CharstringType`.
    # Place of programs stands past byte 364 where table names its font face at length.
    for length in [100, 400, 600, 1_050]:
      let table = cubicTable([program(numbers(1, 2), op(21), op(14))], length_name = length)
      FACE.read cubicFace(table, 1)
      check said(0) == "M1,2"  # Technical Note 5176, 4: numbers of two bytes.
    for more in [numbers(1) & op(12, 6), op(140, 12, 6)]:
      expect AssertionDefect: FACE.read cubicFace(cubicTable([program(op(14))], more = more), 1)


  test "a number of a dictionary that is none is refused":
    # Technical Note 5176, 4: `B` is `E`, `A` is dot, and `F` ends number.
    for number in [@[0xbf'u8], @[0xff'u8], @[0x1b'u8, 0xff], @[0xaa'u8, 0xff], @[0x1e'u8, 0x2f]]:
      let more = @[30'u8] & number & op(12, 6)
      expectStop "Number of font face must be one; got `":
        FACE.read cubicFace(cubicTable([program(op(14))], more = more), 1)


  test "a font face with several dictionaries, or in other units, is refused":
    for more in [
      numbers(1, 2, 3) & op(12, 30),  # `ROS`.
      @[30'u8, 0xa0, 0x00, 0x5f] & numbers(0, 0) & @[30'u8, 0xa0, 0x00, 0x5f] & numbers(0, 0) & op(
        12,
        7
      ),
    ]:
      expect AssertionDefect: FACE.read(cubicFace(cubicTable([program(op(14))], more = more), 1))



suite "GPOS and GSUB — Neighbours":
  test "a pair moves by the rules of its script, and by default ones where it has none":
    let lookups = [
      lookup(2, pairs(1, [(2, -10)])), lookup(2, pairs(1, [(2, -20)])),
      lookup(2, pairs(1, [(2, -30)]), pairs(1, [(2, -7), (3, -8)])), lookup(2, pairs(1, [(2, 5)])),
    ]
    read Built(advances: @[500], glyphs: blanks(5), others: @{"GPOS": layoutScripted(
      {"DFLT": @[0], "grek": @[1], "latn": @[2]},
      {"kern": @[0], "kern": @[1], "kern": @[2, 3]},
      lookups
    )})
    check FACE.kern(Script.Common, 1, 2) == -10  # Common Tables, ScriptList.
    check FACE.kern(Script.Greek, 1, 2) == -20
    check FACE.kern(Script.Cyrillic, 1, 2) == -10  # Font face names no `cyrl`.
    check FACE.kern(Script.Latin, 1, 2) == -25  # GPOS: first subtable counts, and lookups add up.
    check FACE.kern(Script.Latin, 1, 3) == -8
    check FACE.kern(Script.Latin, 2, 1) == 0
    # Each record can hold numbers for second glyph too, which move nothing (GPOS, `valueFormat2`).
    let both = words(1, 12, 4, 4, 1, 18) & words(1, 1, 1) &
        words(3, 2, -10 and 0xffff, 9, 3, -20 and 0xffff, 9, 4, -30 and 0xffff, 9)
    read Built(advances: @[500], glyphs: blanks(5), others: @{"GPOS": layoutScripted(
      {"DFLT": @[0]}, {"kern": @[0]}, [lookup(2, both)]
    )})
    check [2, 3, 4].mapIt(FACE.kern(Script.Common, 1, uint16(it))) == [-10, -20, -30]


  test "letters join into the first mark that names them all":
    let marks = joined(
      [
        (letters: @[1, 1, 2], mark: 11), (letters: @[1, 2], mark: 10), (letters: @[1, 1], mark: 12),
        (letters: @[3, 1], mark: 13),
      ]
    )
    read Built(advances: @[500], glyphs: blanks(20), others: @{"GSUB": layoutScripted(
      {"DFLT": @[1], "latn": @[0]}, {"liga": @[0], "dlig": @[0]}, [lookup(4, marks)]
    )})
    for (glyphs, mark, count) in [
      (@[1'u16, 1, 2, 3], 11'u16, 3), (@[1'u16, 2, 1], 10'u16, 2), (@[1'u16, 1, 3], 12'u16, 2),
      (@[1'u16, 1], 12'u16, 2), (@[1'u16], 1'u16, 1), (@[2'u16, 1], 2'u16, 1),
      (@[3'u16, 1, 2], 13'u16, 2), (@[1'u16, 3], 1'u16, 1),
    ]:
      checkpoint $glyphs
      check FACE.join(Script.Latin, glyphs) == (mark, count)  # GSUB, LigatureSubstFormat1.
    check FACE.join(Script.Greek, [1'u16, 2]) == (1'u16, 1)  # Default script names `dlig` alone.


  test "a glyph is found in a list of any length, and in no gap of it":
    # List is searched by halves, so each length from one to nine is asked for each glyph.
    for count in 1..9:
      let
        listed = (1..count).mapIt(3 * it)
        ranges = (1..count).mapIt((first: 5 * it, last: 5 * it + 2))
      for is_ranged in [false, true]:
        let
          list = if is_ranged: ranged(ranges) else: listed(listed)
          part = build(@[n(1), to(list), n(ADVANCE), n(0), n(ranges.len * 3)] &
            (1 .. 3 * count).mapIt(to(words(1, 1, -it))))
        read Built(
          advances: @[500], glyphs: blanks(60),
          others: @{"GPOS": layout({"kern": @[0]}, [lookup(2, part)])}
        )
        for glyph in 0..55:
          let rank =
            if not is_ranged: listed.find(glyph)
            elif glyph mod 5 <= 2 and glyph div 5 in 1..count: 3 * (glyph div 5 - 1) + glyph mod 5
            else: -1
          checkpoint &"{count} {is_ranged} {glyph}"
          check FACE.kern(Script.Latin, uint16(glyph), 1) == -(rank + 1)



suite "Internal: Font Face":
  test "a font face of bitmaps is refused by words that name outlines":
    var file = cubicFace(@[], 1)
    for i in 0 ..< file.len - 3:
      if file[i..i+3] == @[uint8(ord('C')), uint8(ord('F')), uint8(ord('F')), uint8(ord(' '))]:
        file[i..i+3] = [uint8(ord('C')), uint8(ord('B')), uint8(ord('D')), uint8(ord('T'))]
        break
    expectStop "Font face must hold outlines, in table `glyf` or `CFF `.": FACE.read file


  test "a font face is told from others by a digest of each byte of its file":
    let file = cubicFace(cubicTable([program()]), 1)
    FACE.read file
    let digest = FACE.digest
    FACE.read(file, features = ["ss01"])
    check FACE.digest == digest
    for more in 1..9:  # Bytes past last table, which nothing else reads.
      FACE.read file & newSeq[uint8](more)
      check FACE.digest != digest
      FACE.read file & newSeq[uint8](more - 1) & 1'u8
      check FACE.digest != digest


  test "a file that is no font face, or lacks what letters need, is refused":
    let whole = Built(advances: @[500], glyphs: @[outlined([TRIANGLE])]).build
    FACE.read(whole)
    for tag in ["cmap", "glyf", "head", "hhea", "hmtx", "loca", "maxp"]:
      checkpoint tag
      var other = whole
      for i in 12 ..< 12 + 16 * 7:
        if (i - 12) mod 16 == 0 and other[i..i+3] == tag.mapIt(uint8(ord(it))): other[i] = uint8(
          ord('x')
        )
      expect AssertionDefect: FACE.read(other)
    expect AssertionDefect: FACE.read(newSeq[uint8](40))
    expect AssertionDefect:
      read Built(advances: @[500], glyphs: @[outlined([TRIANGLE])], others: @{"fvar": words(1, 0)})
