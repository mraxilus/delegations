## Hold lines of text to what pages of Chromium 159 do with them.
##   Font faces are built in `letter_faces.nim`, with 1,000 units to em square. So at 1,000 pixels
##       each unit is one pixel, and test works out each place by hand.
##     Lines of real font faces are held by `tests/window/suite_lines.nim`, against places in pages.
##   Breaks are held against what pages said, in `breaks_page.nim`.

{.experimental: "strictFuncs".}

import std/[math, random, sequtils, strformat, strutils, unicode, unittest]

import ../../src/glazier/[glyphs, lines, texts]
import ./[breaks_page, broken_texts, fixtures, font_faces, letter_faces]


const  #  Fix font faces that lines are set in.
  COUNT = 120  ## Count glyphs of each.
  (ALPHA, BE, VE) = (0x3b1, 0x431, 0x432)  # Letters of Greek, and of Cyrillic.
  (TWO, THREE, WIDE, LEANING) = (100, 101, 102, 103)
    ## Name marks for `fi` and `ffi`, and forms that other letters take.
  LARGE = Style(size: 1_000)  ## Set text so large that one unit takes one pixel.
  SAMPLES = 2_000  ## Count random texts that are broken.

func glyph(letter: char): int = ord(letter) - 31
  ## Give glyph of printed letter of ASCII, as font face maps it.

func advance(glyph: int): int = 300 + 7 * glyph
  ## Give how far glyph moves line on, which is another number for each.


func face(
  letters: openArray[(int, int, int)];
  ascent, descent: int;
  others: seq[(string, seq[uint8])] = @[];
  gap = 0;
): seq[uint8] =
  ## Write font face of such letters.
  Built(
    ascent: ascent,
    descent: descent,
    gap: gap,
    advances: (0..<COUNT).mapIt(advance(it)),
    glyphs: outlined([@[(0, 0, true), (9, 9, true)]]) & newSeqWith(COUNT - 1, newSeq[uint8]()),
    letters: segmented(letters),
    others: others,
  ).build


let  #  Build tables that font faces of this suite hold.
  MOVES = layoutScripted(
    {"DFLT": @[0], "cyrl": @[1], "grek": @[2], "latn": @[3]},
    {"kern": @[0], "kern": @[1], "kern": @[2], "kern": @[3]},
    [-10, -20, -30, -40].mapIt(lookup(
      2,
      pairs(glyph('('), [(glyph(')'), it)]),
      pairs(glyph('f'), [(glyph('i'), -99)]),
      pairs(glyph('A'), [(glyph('V'), it)]),
      pairs(TWO, [(glyph('c'), -3)]),
    ))
  )
  MARKS = layoutScripted(
    {"DFLT": @[0], "latn": @[0, 1, 2]},
    {"calt": @[2], "liga": @[0], "ss01": @[3]},
    [
      lookup(
        4,
        joined(
          [
            (letters: @[glyph('f'), glyph('f'), glyph('i')], mark: THREE),
            (letters: @[glyph('f'), glyph('i')], mark: TWO),
          ]
        )
      ),
      lookup(1, swapped(glyph('w'), WIDE)),
      lookup(6, chain([], [listed(glyph('w'))], [listed(glyph('v'))], form = 1)),
      lookup(6, chain([], [listed(glyph('l'))], [listed(glyph('v'))], form = 4)),
      lookup(1, swapped(glyph('l'), LEANING)),
    ]
  )
    ## State marks and forms: `w` before `v` takes wide form, and `l` leans where `ss01` is asked.

var  #  Hold what each test sets; global, since font face is large.
  FACES: array[2, FontFace]
  LINE: Line

FACES[0].read(
  face(
    [(32, 126, 1), (BE, VE, 97), (0x2014, 0x2014, 99)],
    800,
    200,
    @{"GPOS": MOVES, "GSUB": MARKS}
  ),
  ["ss01"]
)
FACES[1].read face([(32, 126, 1), (ALPHA, ALPHA, 110)], 1100, 320, @{"GPOS": MOVES})


proc lay(text: string, style = LARGE, scale = 1.0) = LINE.lay(FACES, style, text, scale)
  ## Lay text out in both font faces.

proc glyphs(): seq[int] = LINE.letters.mapIt(int(it.glyph))
  ## List glyphs of line.

proc places(): seq[int] = LINE.letters.mapIt(int(round(it.x)))
  ## List places of letters in whole pixels.


proc along(moves: openArray[int]): seq[int] =
  ## Add up how far glyphs of line move it on, and how far rules move each of them.
  result = @[0]
  for i, glyph in glyphs():
    result.add result[^1] + advance(glyph) + (if i < moves.len: moves[i] else: 0)
  result.setLen(result.len - 1)


func isSame(a, b: Line): bool =
  ## Tell whether two lines show one and same thing.
  a.letters == b.letters and
      (a.width, a.height, a.baseline) == (b.width, b.height, b.baseline)


proc listParts(text: string, style: Style, width: float, should_cut = false): seq[string] =
  ## List parts that text breaks into.
  for part in LINE.breakLines(FACES, style, text, width, should_cut = should_cut):
    result.add text[part]


randomize(0)



suite "Lines: Letters":
  test "the first font face that has a letter draws it, and the first of all where none has":
    lay "aα≠б"
    check LINE.letters.mapIt(it.face) == [0, 1, 0, 0]
    check glyphs() == [glyph('a'), 110, 0, 97]
    check LINE.letters.mapIt(it.at) == [0, 1, 3, 6]  # Each holds byte where it starts.


  test "blanks that follow each other are one, none stands at an end, and a field shows each":
    # End of line, tab and blank are all one to page that wraps its text.
    for (text, starts) in {"a   b ": @[0, 1, 4], "  a\n\t b\r\n": @[2, 3, 6], " \t\n": @[]}:
      lay text
      checkpoint escape(text)
      check LINE.letters.mapIt(it.at) == starts and places() == along([])
      check glyphs().countIt(it == glyph(' ')) == max(0, starts.len - 2)
    lay("  a   b ", Style(size: 1_000, is_typed: true))
    check LINE.letters.mapIt(it.at) == toSeq(0..7)


  test "a sign that the page hides takes no room, and letters join and move across it":
    for sign in ["\x7F", "\u00AD", "\u200B", "\u200D", "\u2060", "\uFE0F", "\u{E0100}"]:
      checkpoint escape(sign)
      lay "f" & sign & "i"
      check glyphs() == [TWO]
      lay "A" & sign & "V" & sign
      check LINE.letters.mapIt(it.at) == [0, 1 + sign.len] and places() == along([-40])
      check int(LINE.width) == places()[^1] + advance(glyph('V'))
    lay "f\u200Ci"  # That one is there to keep both apart.
    check glyphs() == [glyph('f'), glyph('i')] and places() == along([-99])
    lay "\u1160\uFFA0\uFFFC"  # Browser shows box for each of these.
    check glyphs() == [0, 0, 0]


  test "a sign is hidden where Unicode says so, but for those that HarfBuzz shows":
    # `Default_Ignorable_Code_Point` of Unicode 18, less U+1160, U+1BCA0 to U+1BCA3 and U+FFA0.
    const hidden = [
      0xad..0xad, 0x34f..0x34f, 0x61c..0x61c, 0x115f..0x115f, 0x17b4..0x17b5, 0x180b..0x180f,
      0x200b..0x200f, 0x202a..0x202e, 0x2060..0x206f, 0x3164..0x3164, 0xfe00..0xfe0f,
      0xfeff..0xfeff, 0xfff0..0xfff8, 0x1d173..0x1d17a, 0xe0000..0xe0fff,
    ]
    for codes in [
      0xa0..0xd7ff, 0xe000..0xffff, 0x1bc00..0x1bcff, 0x1d100..0x1d1ff, 0xdff00..0xe10ff,
    ]:
      for code in codes:
        lay "a" & $Rune(code) & "b"
        if (LINE.letters.len == 2) != hidden.anyIt(code in it):
          check code.toHex(6) == "hidden otherwise"


  test "a space that the font face lacks is as wide as its name says":
    for (space, wide) in {
      "\u00A0": 307.0, "\u2000": 500.0, "\u2001": 1_000.0, "\u2002": 500.0, "\u2003": 1_000.0,
      "\u2004": 1_000 / 3, "\u2005": 250.0, "\u2006": 1_000 / 6, "\u2007": 419.0,
      "\u2008": 405.0, "\u2009": 200.0, "\u200A": 62.5, "\u2028": 307.0, "\u2029": 307.0,
      "\u202F": 153.5, "\u205F": 4_000 / 18, "\u3000": 1_000.0,
    }:
      lay "a" & space & "a"
      checkpoint escape(space)
      check glyphs() == [glyph('a'), glyph(' '), glyph('a')]
      check abs(LINE.letters[2].x - LINE.letters[1].x - wide) < 1e-4
    var own: array[1, FontFace]
    own[0].read face([(32, 126, 1), (0x2003, 0x2003, 50)], 800, 200)
    LINE.lay(own, LARGE, "a\u2003a")
    check glyphs() == [glyph('a'), 50, glyph('a')] and places() == along([])


  test "letters join into one mark, which holds the place of the first":
    lay "office fig"
    check glyphs() == [
      glyph('o'), THREE, glyph('c'), glyph('e'), glyph(' '), TWO, glyph('g')
    ]
    check LINE.letters.mapIt(it.at) == [0, 1, 4, 5, 6, 7, 9]
    check places() == along([])
    lay("fi", Style(size: 1_000, spacing: 0.1))  # Browser joins none where it adds room.
    check glyphs() == [glyph('f'), glyph('i')]


  test "no mark joins letters of two font faces":
    FACES[1].read face([(ord('i'), ord('i'), glyph('i'))], 1100, 320)
    var first: FontFace
    first.read face([(ord('f'), ord('f'), glyph('f'))], 800, 200, @{"GPOS": MOVES, "GSUB": MARKS})
    LINE.lay([first, FACES[1]], LARGE, "fi")
    check glyphs() == [glyph('f'), glyph('i')] and places() == along([])  # Nor moves their pair.
    FACES[1].read face([(32, 126, 1), (ALPHA, ALPHA, 110)], 1100, 320, @{"GPOS": MOVES})


  test "a letter takes the form that suits its neighbour, and a field shows none that was asked":
    for (is_typed, l) in {false: LEANING, true: glyph('l')}:
      lay("wv lv", Style(size: 1_000, is_typed: is_typed))
      check glyphs() == [WIDE, glyph('v'), glyph(' '), l, glyph('v')]
      check places() == along([])  # Form moves line on by its own advance.
    for spacing in [0.1, -0.1]:  # Browser takes those alone that are asked.
      lay("wv lv", Style(size: 1_000, spacing: spacing))
      check glyphs() == [glyph('w'), glyph('v'), glyph(' '), LEANING, glyph('v')]


  test "a line that holds another text holds nothing of the one before":
    for text in ["office (α) wv", "", "a", "(б) fi", "б(", "a)()"]:
      var fresh: Line
      lay text
      fresh.lay(FACES, LARGE, text)
      check LINE.isSame(fresh)
    lay ""
    check LINE.letters.len == 0 and LINE.width == 0 and LINE.height > 0



suite "Lines: Places":
  test "each letter stands where those before it end, moved by its pair":
    lay "xAVx"
    check places() == along([0, -40])
    check int(LINE.width) == places()[^1] + advance(glyph('x'))
    lay "fic"  # Pair counts for mark that joins two, and not for what it joins.
    check places() == along([-3])


  test "room after each letter is a share of the size, after the last one too":
    for spacing in [0.125, -0.25]:
      lay("abc", Style(size: 1_000, spacing: spacing))
      let room = int(1_000 * spacing)
      check places() == along([room, room])
      check int(LINE.width) == places()[^1] + advance(glyph('c')) + room


  test "a sign that each script uses takes the one before it, or the first at the start":
    for (text, moved) in {
      "()": -10, "(a)": 0, "a()": -40, "б()": -20, "α()": -30, "()a": -40, "() б": -20,
      "б a()": -40, "a б()": -20, "1+()": -10, "1б()": -20, "б÷()": -20, "a×()": -40,
      "a字()": -10, "()字": -10, "字б()": -20,  # Letter of any other script takes default rules.
      "бﬀ()": -40, "aΩ()": -30,  # U+FB00 is Latin, and U+2126 Greek.
    }:
      lay text
      let
        at = text.find("()")
        first = LINE.letters.mapIt(it.at).find(max(at, 0))
      checkpoint text
      if at >= 0:
        let apart = places()[first+1] - places()[first]
        check apart - advance(glyph('(')) == moved


  test "a closing bracket takes the script of its opening one, and the text goes on with it":
    # Browser leaves opening one on its list, so each later closing one of its kind takes it again.
    for (text, moved) in {
      "a(б)()": -40, "б(a)()": -20, "a[б]()": -40, "a{б}()": -40, "a(б[a]())": -20,
      "a(б]()": -20, "a(б(a))()": -20, "a(б)б()": -20,
      "a(α[б)б]()": -20,  # One that closes takes those off that opened after its own.
      "a[б]б]()": -40, "a[б(α]б)()": -20, "б(a(α)б))()": -40,
      "a⌈б⌉()": -40, "a⌊б⌋()": -40, "б⟨a⟩()": -20,
    }:
      lay text
      let
        at = text.find("()")
        first = LINE.letters.mapIt(it.at).find(at)
        apart = places()[first+1] - places()[first]
      checkpoint text
      check apart - advance(glyph('(')) == moved


  test "a screen of more pixels moves each letter by parts of a pixel of the layout":
    lay "office AV"
    let whole = LINE
    for scale in [1.25, 1.5, 2.0, 4.0]:
      lay("office AV", Style(size: 1_000 / scale), scale)
      check LINE.letters.len == whole.letters.len
      for (letter, one) in zip(LINE.letters, whole.letters):
        check abs(letter.x * scale - one.x) < 1e-6 and letter.glyph == one.glyph


  test "letters are drawn at a size that is cut to 1/64 of a pixel of the screen":
    for (size, scale, sixtyfourths) in [
      (16.0, 1.0, 1024),
      (17.3, 1.0, 1106),  # Its 1/100 come first, and 17.3 is 17.29 in 32 bits: 1106.56 parts.
      (17.3, 2.0, 2213), (12.5, 1.25, 999), (0.5, 1.0, 32)
    ]:
      checkpoint &"{size} at {scale}"
      check Style(size: size).sizeDrawn(scale) * 64 == float(sixtyfourths)
      lay("x", Style(size: size), scale)
      check LINE.size == Style(size: size).sizeDrawn(scale) and LINE.scale == scale


  test "a pair moves by its share of the size before that cut, to 1/65536 of a pixel":
    # Size 17.3 is 17.29 first and 1106/64 then. `A` takes 538 units, and pair of `AV` takes 40 off.
    #   Browser adds 609310 and -45325 parts of 1/65536 up; from cut size, second were -45302.
    lay("AV", Style(size: 17.3))
    check LINE.letters[1].x * 65_536 == float(609_310 - 45_325)


  test "no line is narrower than nothing":
    lay("abc", Style(size: 1_000, spacing: -1))
    check LINE.width == 0


  test "a line is as wide as its letters, up to the next 1/64 of a pixel":
    # Advance of `a` is 762 units: 12.192 pixels at size 16, and 780.288 parts of 1/64.
    lay("a", Style(size: 16))
    check LINE.width * 64 == 781
    lay("a", Style(size: 8), scale = 2)
    check LINE.width * 128 == 781



suite "Lines: Heights":
  test "a line is as tall as its font faces need, each in whole pixels of the screen":
    for (text, size, scale, ascent, descent) in [
      ("a", 20.0, 1.0, 16, 4), ("a", 16.0, 1.0, 12, 4), ("a", 17.0, 1.0, 13, 4),
      ("a", 12.0, 2.0, 19, 5), ("aα", 20.0, 1.0, 21, 7), ("", 20.0, 1.0, 16, 4),
    ]:
      # Where room below is rounded down, line takes one more pixel there, and one less above.
      checkpoint &"{text} {size} {scale}"
      lay(text, Style(size: size), scale)
      check (LINE.baseline * scale, LINE.height * scale) == (float(ascent), float(ascent + descent))


  test "a height that falls on half a pixel is rounded as the page rounds it, in 32 bits":
    # Page said so of font face that reaches 900 units up and 200 down, as Commit Mono does.
    var face: array[1, FontFace]
    face[0].read face([(32, 126, 1)], 900, 200)
    for (size, scale, ascent, descent) in [
      (15.0, 1.0, 14, 3), (65.0, 1.0, 58, 13), (75.0, 1.0, 67, 16), (52.0, 1.25, 58, 13),
      (60.0, 1.25, 67, 16), (12.9, 1.25, 14, 4),
    ]:
      checkpoint &"{size} {scale}"
      LINE.lay(face, Style(size: size), "a", scale)
      check abs(LINE.baseline * scale - float(ascent)) < 1e-9
      check abs((LINE.height - LINE.baseline) * scale - float(descent)) < 1e-9


  test "a gap that the font face asks for stands half over the line and half under it":
    # Page rounds gap by itself: 130 units are 2.6 pixels, so 3, of which one stands over line.
    var gapped: array[2, FontFace]
    gapped[0].read face([(32, 126, 1)], 800, 200, gap = 130)
    gapped[1].read face([(ALPHA, ALPHA, 110)], 800, 200, gap = 330)
    for (text, line, baseline, height) in [
      ("a", 0.0, 17.0, 23.0), ("aα", 0.0, 19.0, 27.0), ("aα", 1.5, 21.0, 30.0)
    ]:
      LINE.lay(gapped, Style(size: 20, line: line), text)
      checkpoint &"{text} {line}"
      check (LINE.baseline, LINE.height) == (baseline, height)


  test "a multiple of the size sets the height, and letters stand in its middle":
    for (size, line, scale, height, baseline) in [
      (20.0, 1.5, 1.0, 30.0, 21.0), (20.0, 1.0, 1.0, 20.0, 16.0), (20.0, 0.5, 1.0, 10.0, 11.0),
      (20.0, 1.45, 1.0, 29.0, 20.0), (20.0, 1.55, 1.0, 31.0, 21.0), (10.0, 1.5, 2.0, 15.0, 10.5),
    ]:
      checkpoint &"{size} {line} {scale}"
      lay("aα", Style(size: size, line: line), scale)  # Second font face changes nothing here.
      check abs(LINE.height - height) <= 1 / 64 and LINE.baseline == baseline
    # Size goes to 1/64 of pixel first, and its multiple is cut to that then, as page said.
    for (size, line, sixtyfourths) in [(10.7, 1.5, 1027), (12.9, 1.4, 1156), (14.7, 1.35, 1270)]:
      lay("a", Style(size: size, line: line))
      check LINE.height * 64 == float(sixtyfourths)


  test "a multiple counts as percents, and less than 1/64 of a pixel under nothing as nothing":
    # Pages said so of font face that reaches as far as Noto Sans.
    var face: array[1, FontFace]
    face[0].read face([(32, 126, 1)], 1_069, 293)
    for (size, line, scale, sixtyfourths, baseline) in [
      (9.0, 1.3, 1.25, 936, 10), (18.0, 1.333, 1.0, 1_535, 18), (15.0, 1.333, 1.0, 1_279, 15),
      (12.0, 1.333, 1.25, 1_279, 15), (0.3, 1.0, 1.5, 29, 0),
    ]:
      checkpoint &"{size} {line} {scale}"
      LINE.lay(face, Style(size: size, line: line), "a", scale)
      check round(LINE.height * scale * 64, 6) == float(sixtyfourths)
      check round(LINE.baseline * scale, 6) == float(baseline)


  test "a height in pixels goes to the nearest 1/64, and letters stand in its middle":
    # Pages of Noto Sans said so.
    var face: array[1, FontFace]
    face[0].read face([(32, 126, 1)], 1_069, 293)
    for (size, height, scale, sixtyfourths, baseline) in [
      (12.0, 16.0, 1.0, 1_024, 12), (14.0, 20.0, 1.0, 1_280, 14), (14.0, 20.0, 1.25, 1_600, 18),
      (14.0, 20.0, 2.0, 2_560, 30), (15.5, 22.5, 1.5, 2_160, 25), (14.0, 13.37, 1.0, 856, 11),
      (14.0, 17.99, 2.0, 2_303, 28),
    ]:
      checkpoint &"{size} {height} {scale}"
      LINE.lay(face, Style(size: size, height: height), "a", scale)
      check round(LINE.height * scale * 64, 6) == float(sixtyfourths)
      check round(LINE.baseline * scale, 6) == float(baseline)
    expectStop "Style must set height of line once; got `line` of `1.5` and `height` of `20.0`.":
      lay("a", Style(size: 16, line: 1.5, height: 20))



suite "Lines: Breaks":
  test "each two signs part as in the page":
    var count = 0
    let all = PAIRS_BROKEN.mapIt(it.signs).join
    for row in PAIRS_BROKEN:  # Kept whole: `runes` of Nim 2.4.4 writes to text that loop unpacks.
      for before in row.signs.runes:
        for after in all.runes:
          let text = "a" & $before & $after & "a"
          inc count
          if text.isBreak(1 + before.size) != ($after in row.starts):
            check text == "text that breaks as in page"
    check count == 212 * 212


  test "each sign takes the group that the page puts it in":
    # Each code stood in eight texts, and each answer is one bit beside code in FNV-1a of 64 bits.
    #   Page gave same answers on 2027-01-01 for each code of scripts that line draws, but for those
    #       that `PROVENANCE.md` names, in its section on breaks.
    var digest = 0xcbf29ce484222325'u64
    for codes in [0xa1..0x33ff, 0xf900..0xfffd, 0x1f000..0x1ffff]:
      for code in codes:
        let sign = $Rune(code)
        var answers = 0
        for i, (before, after) in [
          ("a", sign), (sign, "a"), (sign, "中"), ("中", sign), (sign, "("), ("1", sign),
          (sign, "1"), (sign, "$"),
        ]:
          if (before & after).isBreak(before.len): answers = answers or 1 shl i
        digest = (digest xor uint64(code * 256 + answers)) * 0x100000001b3'u64
    check digest == 0x1ee8d9453ead5f0a'u64


  test "each rule that looks further than two signs holds as in the page":
    for (text, wanted) in TEXTS_RULED:
      var found: seq[int]
      for at, letter in text:
        if (ord(letter) and 0xc0) != 0x80 and text.isBreak(at): found.add at
      checkpoint escape(text)
      check found == wanted


  test "no line ends before the first letter, or after the last":
    for at in [-1, 0, 3, 4]: check not "a b".isBreak(at)



suite "Lines: Parts of Text":
  test "each part holds as many words as fit, with no blank at its ends":
    # Each `a` takes 762 units, and blank 307; blanks that follow each other are one.
    for (width, parts) in {
      1.0: @["a", "aa", "a"], 2_592.0: @["a", "aa", "a"], 2_593.0: @["a aa", "a"],
      3_661.0: @["a aa", "a"], 3_662.0: @["a aa  a"],
    }:
      checkpoint $width
      check "  a aa  a ".listParts(LARGE, width) == parts
    check "\n a\taa\r\na\n".listParts(LARGE, 1) == ["a", "aa", "a"]  # These are blanks too.


  test "text of blanks alone, or of nothing, has no part":
    check "".listParts(LARGE, 100).len == 0 and "   ".listParts(LARGE, 100).len == 0


  test "a line stands past the edge by less than 1/64 of a pixel, as in the page":
    # Both words and their blank take 1,831 units: 1874.944 parts of 1/64 at size 16.
    for (parts, count) in {1_873: 2, 1_874: 1, 1_875: 1}:
      checkpoint $parts
      check "a a".listParts(Style(size: 16), parts / 64).len == count


  test "a word that no line holds is cut only where it is asked":
    check "aaaa a".listParts(LARGE, 1_600) == ["aaaa", "a"]
    check "aaaa a".listParts(LARGE, 1_600, should_cut = true) == ["aa", "aa", "a"]
    # One letter stands at least.
    check "aaa".listParts(LARGE, 1, should_cut = true) == ["a", "a", "a"]


  test "parts of a random text are those that one more word at a time gives":
    # Second way lays line out anew for each word, and takes last one that fits.
    proc listSlowly(text: string, width: float, should_cut: bool): seq[string] =
      ## List parts by that way.
      var
        line: Line
        first = 0

      func isStart(at: int): bool = at == text.len or (ord(text[at]) and 0xc0) != 0x80
        ## Tell whether letter starts here, or text ends.

      proc isHolding(last: int): bool =
        ## Tell whether box holds part up to there.
        line.lay(FACES, LARGE, text[first..<last].strip(leading = false, chars = {' '}))
        int(line.width * 64) <= int(width * 64)

      while true:
        while first < text.len and text[first] == ' ': inc first
        if first == text.len: return
        var
          ends = toSeq(first + 1 .. text.len).filterIt(
            it == text.len or (it.isStart and text.isBreak(it)))
          last = ends[0]
        if should_cut and not last.isHolding:
          ends = toSeq(first + 1 .. text.len).filterIt(it.isStart)
          last = ends[0]
        for next in ends:
          if not next.isHolding: break
          last = next
        result.add text[first..<last].strip(leading = false, chars = {' '})
        first = last

    const letters = toSeq("aVA fi-бα ,5 — 字".runes)  # Script of bracket depends on part before.
    var count_broken = 0
    for i in 1..SAMPLES:
      let
        text = (1..rand(1..(if i mod 50 == 0: 300 else: 30))).mapIt($sample(letters)).join
        width = float(rand(200..(if i mod 50 == 0: 60_000 else: 12_000)))
        should_cut = rand(1) == 1
        parts = text.listParts(LARGE, width, should_cut)
      checkpoint &"{escape(text)} in {width}, {should_cut}"
      count_broken += ord(parts.len > 1)
      check parts == text.listSlowly(width, should_cut)
    check count_broken > SAMPLES div 3


  test "a byte that is no letter shows as one sign, and stops nothing":
    # Name of file can hold any byte. Page shows U+FFFD for each sign that is none.
    for _ in 1..SAMPLES:
      let broken = drawBroken()
      checkpoint escape(broken.bytes)
      var
        lines: array[2, (seq[int], float)]  # Hold glyphs and width, and those of each part below.
        parts: array[2, seq[seq[int]]]
      for i, text in [broken.bytes, broken.clean]:
        lay text
        lines[i] = (glyphs(), LINE.width)
        for (width, should_cut) in {700.0: false, 2_500.0: false, 2_501.0: true}:
          for _ in LINE.breakLines(FACES, LARGE, text, width, should_cut = should_cut):
            parts[i].add glyphs()
      check lines[0] == lines[1] and parts[0] == parts[1]


  test "bytes make a letter where they are its shortest form, and no half of UTF-16":
    # Unicode 18, table 3-7: each first byte with each second one, and ends of others.
    for first in 0x80..0xff:
      let size = if first < 0xe0: 2 elif first < 0xf0: 3 else: 4
      for second in 0..0xff:
        for third in [0x7f, 0x80, 0xbf, 0xc0]:
          var
            text = @[first, second, third, 0x80].mapIt(char(it)).join[0..<size] & "a"
            code = first and (0xff shr (size + 1))
          for i in 1..<size: code = code shl 6 or (ord(text[i]) and 0x3f)
          let is_letter = first < 0xf8 and code <= 0x10ffff and code notin 0xd800..0xdfff and
              $Rune(code) & "a" == text
          if (text.letterAt(0) == (letter: Rune(code), size: size)) != is_letter:
            check text.escape == "read otherwise"
          if is_letter:
            for at in 1..size: check text.startFrom(at) == size and text.startBefore(size) == 0


  test "text with no font face stops the program":
    expectStop "Text must have one font face at least.": LINE.lay([], LARGE, "a")


  test "the line that is given is the one that shows the part":
    var fresh: Line
    for scale in [1.0, 1.25]:
      for part in LINE.breakLines(FACES, LARGE, "aV fi (б) aaa 字字 a", 2_500, scale):
        fresh.lay(FACES, LARGE, "aV fi (б) aaa 字字 a"[part], scale)
        check LINE.isSame(fresh)


  test "a part that ends at a soft hyphen shows one, which moves with no letter before it":
    const text = "Aab\u00ADcd \u00ADe\u00AD"  # One within line stays hidden.
    var
      face: array[2, FontFace]
      found: seq[seq[int]]
    for _ in LINE.breakLines(FACES, LARGE, text, 3_054): found.add glyphs()
    check found == [
      @[glyph('A'), glyph('a'), glyph('b'), glyph('-')],
      @[glyph('c'), glyph('d'), glyph(' '), glyph('e'), glyph('-')],
    ]
    # Hyphen takes room too: three signs take 1,838 units, and it takes 398.
    check "a b\u00ADcd".listParts(LARGE, 2_236) == ["a b\u00AD", "cd"]
    check "a b\u00ADcd".listParts(LARGE, 2_235) == ["a", "b\u00AD", "cd"]
    # Page counts it there too.
    check "a b\u00AD cd".listParts(LARGE, 2_235) == ["a", "b\u00AD", "cd"]
    # It stands at its own byte, and moves line on as far as sign of keyboard does, at each size.
    for part in LINE.breakLines(FACES, LARGE, "xy a\u00ADb", 1_000):
      if LINE.letters[^1].glyph == uint16(glyph('-')): check part.a + LINE.letters[^1].at == part.b
    for size in [13.0, 17.3, 20.1, 33.7]:
      lay("a-", Style(size: size))
      let width = LINE.width
      for part in LINE.breakLines(FACES, Style(size: size), "a\u00ADb", 1):
        if part.a == 0: check LINE.width == width
    # Font face with bent hyphen of Unicode shows that one, and pair of `-` moves nothing.
    face[0].read face([(32, 126, 1), (0x2010, 0x2010, 50)], 800, 200, @{"GPOS": MOVES})
    for _ in LINE.breakLines(face, LARGE, "A\u00ADV", 1):
      if LINE.letters[0].glyph == uint16(glyph('A')):
        check glyphs() == [glyph('A'), 50] and places() == along([])
    # First font face gives it, whatever others have.
    face[0] = FACES[0]
    face[1].read face([(32, 126, 2)], 800, 200)
    for _ in LINE.breakLines(face, LARGE, "A\u00ADV", 1):
      if LINE.letters[0].glyph == uint16(glyph('A')): check glyphs() == [glyph('A'), glyph('-')]


  test "signs of a part take the script and the brackets that the text before it left":
    for (text, moved) in {
      "б ()": @[-20], "a б() a()": @[-20, -40], "() б": @[-20],  # First letter stands further on.
      "a(б )()": @[-40], "б[a ] ()": @[-20], "α 1 2 ()": @[-30],
    }:
      checkpoint text
      var found: seq[int]
      for _ in LINE.breakLines(FACES, LARGE, text, 1):  # Each word is part of its own.
        for i, glyph in glyphs():
          if i > 0 and glyph == glyph(')') and glyphs()[i-1] == glyph('('):
            found.add places()[i] - places()[i-1] - advance(glyph('('))
      check found == moved
