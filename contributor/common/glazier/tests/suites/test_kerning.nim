## Hold kerning to OpenType Specification 1.9.1, chapter `GPOS`.
##   Font faces are built in `font_faces.nim`, since those that ship are fetched, never committed.
##     Pairs of real ones agreed with HarfBuzz by hand, as PROVENANCE.md, Text, says.

{.experimental: "strictFuncs".}

import std/[random, sequtils, strformat, strutils, unicode, unittest]

import ../../src/glazier/kerning
import ./[fixtures, font_faces]


const  #  Name glyphs, which are ASCII codes here.
  (A, B, O, T, V) = (ord('A'), ord('B'), ord('O'), ord('T'), ord('V'))
  SAMPLES = 60  ## Count random font faces that are held against pairs they were built of.

var KERNING: Kerning  ## Hold moves; each test reads own font face into it.


func glyphs(): Glyphs =
  ## Give each letter glyph of its own code.
  for letter, glyph in result.mpairs: glyph = uint16(ord(letter))

func `=~`(a, b: float): bool = abs(a - b) <= 1e-6 * max(abs(b), 1)
  ## Compare moves, which `float32` rounds.

proc pair(before, letter: char): float = float(KERNING.move(Rune(before), Rune(letter)))
  ## Read move of pair.


randomize(0)



suite "GPOS — Glyph Positioning Table":
  test "PairPosFormat1 moves the second letter of each listed pair":
    let table = layout([("kern", @[0])], [lookup(2, pairs(A, [(O, -20), (V, -80)]))])
    KERNING.read(fontFace({"GPOS": table}), glyphs())
    check pair('A', 'V') =~ -0.08  # GPOS, PairSet: move stands in units of em square.
    check pair('A', 'O') =~ -0.02
    check pair('V', 'A') == 0  # GPOS, PairSet: order of pair counts.
    check pair('O', 'V') == 0


  test "Coverage format 2 lists first letters by ranges, and ranks them in turn":
    var cells = @[n(1), to(ranged((A, B), (T, V))), n(ADVANCE), n(0), n(5)]
    for i in 1..5: cells.add to(words(1, O, -10 * i))
    let table = layout([("kern", @[0])], [lookup(2, cells.build)])
    KERNING.read(fontFace({"GPOS": table}), glyphs())
    for letter in 'A'..'Z':
      let rank = "ABTUV".find(letter)  # Common Tables, Coverage format 2: startCoverageIndex.
      check pair(letter, 'O') =~ -0.01 * float(rank + 1)


  test "PairPosFormat2 moves pairs by the classes of both letters":
    # Class 1 holds `A` and `C` first, and class 2 holds `V` and `O` second.
    let part = build([
      n(2), to(listed(A, A + 1, A + 2, A + 3, T)), n(ADVANCE), n(0), to(words(1, A, 3, 1, 0, 1)),
      to(words(2, 2, O, O, 2, V, V, 2)), n(2), n(3),
      n(0), n(0), n(-10),  # Class 0 first, which `B` states, and which `D` and `T` are left in.
      n(0), n(0), n(-70),
    ])
    KERNING.read(fontFace({"GPOS": layout([("kern", @[0])], [lookup(2, part)])}), glyphs())
    check pair('A', 'V') =~ -0.07  # GPOS, Class1Record.
    check pair('A', 'O') =~ -0.07
    check pair('T', 'O') =~ -0.01  # Common Tables, ClassDef: glyph that none names is of class 0.
    check pair('B', 'O') =~ -0.01  # Common Tables, ClassDef format 1: classes stand in turn.
    check pair('C', 'O') =~ -0.07
    check pair('D', 'O') =~ -0.01  # `D` stands just past them.
    check pair('A', 'A') == 0
    check pair('O', 'O') == 0  # GPOS, PairPosFormat2: Coverage names each first letter.


  test "a class is found among ranges of any count, and in no gap of them":
    # Ranges are searched by halves, so each count from one to eight is asked.
    for count in 1..8:
      var ranges = words(2, count)
      for i in 0..<count: ranges.add words(A + 3 * i, A + 3 * i + 1, i + 1)
      var part = @[
        n(2), to(ranged((A, ord('Z')))), n(ADVANCE), n(0), to(ranges), to(words(1, O, 1, 1)),
        n(count + 1), n(2),
      ]
      for i in 0..count: part.add [n(0), n(-10 * i)]
      KERNING.read(fontFace({"GPOS": layout([("kern", @[0])], [lookup(2, part.build)])}), glyphs())
      for letter in 'A'..'Z':
        let
          at = ord(letter) - A
          class = if at mod 3 < 2 and at div 3 < count: at div 3 + 1 else: 0
        checkpoint &"{count} {letter}"
        check pair(letter, 'O') =~ -0.01 * float(class)  # Common Tables, ClassDef format 2.


  test "a lookup moves a pair by its first subtable that names it, and lookups add up":
    let
      first = lookup(2, pairs(A, [(V, -80)]), pairs(A, [(O, -20), (V, -5)]))
      second = lookup(2, pairs(A, [(V, 30)]))
    KERNING.read(fontFace({"GPOS": layout([("kern", @[0, 1])], [first, second])}), glyphs())
    check pair('A', 'V') =~ -0.05  # GPOS, Table Organization.
    check pair('A', 'O') =~ -0.02  # GPOS, PairPosFormat1: next subtable is tried.


  test "a value record holds its fields in their order, and each one that it names":
    # Records of both letters: place across and advance of first, and place down of second.
    let part = build(
      [
        n(1), to(listed(A)), n(1 or ADVANCE), n(2), n(1),
        to(words(2, O, 7, -20, 9, V, 7, -80, 9)),
      ]
    )
    KERNING.read(fontFace({"GPOS": layout([("kern", @[0])], [lookup(2, part)])}), glyphs())
    check pair('A', 'O') =~ -0.02  # GPOS, ValueRecord.
    check pair('A', 'V') =~ -0.08

    # Record with no advance moves nothing, and still ends lookup for its pair.
    let still = build([n(1), to(listed(A)), n(1), n(0), n(1), to(words(1, V, 7))])
    KERNING.read(
      fontFace({"GPOS": layout([("kern", @[0])], [lookup(2, still, pairs(A, [(V, 9)]))])}),
      glyphs(),
    )
    check pair('A', 'V') == 0


  test "an extension stands for the subtable that it points at":
    let part = extended(2, pairs(A, [(V, -80)]))
    KERNING.read(fontFace({"GPOS": layout([("kern", @[0])], [lookup(9, part)])}), glyphs())
    check pair('A', 'V') =~ -0.08  # GPOS, Lookup type 9.


  test "features of other names move nothing, and other scripts stand in for no Latin":
    let moves = lookup(2, pairs(A, [(V, -80)]))
    for (feature, script, move) in [
      ("kern", "latn", -0.08), ("kern", "DFLT", -0.08), ("kern", "grek", 0.0), ("mark", "latn", 0.0)
    ]:
      KERNING.read(fontFace({"GPOS": layout([(feature, @[0])], [moves], script)}), glyphs())
      check pair('A', 'V') =~ move  # Common Tables, ScriptList.
    KERNING.read(fontFace([("GSUB", words(0))]), glyphs())
    check pair('A', 'V') == 0  # Font face without table moves no pair.
    KERNING.read(
      fontFace({"GPOS": layout([("kern", @[0])], [moves], has_language = false)}), glyphs()
    )
    check pair('A', 'V') == 0  # Common Tables, Script: `defaultLangSysOffset` can be NULL.


  test "a move is a share of the em square, whatever its units are":
    let table = layout([("kern", @[0])], [lookup(2, pairs(A, [(V, -128)]))])
    KERNING.read(fontFace({"GPOS": table}, units = 2048), glyphs())
    check pair('A', 'V') =~ -0.0625  # head, unitsPerEm.


  test "each pair of a random font face moves as it was written":
    for _ in 1..SAMPLES:
      var
        moves: array[' '..'~', array[' '..'~', int]]
        parts: seq[seq[uint8]]
      for first in toSeq(' '..'~').filterIt(rand(3) == 0):
        var seconds: seq[(int, int)]
        for second in ' '..'~':
          if rand(4) > 0: continue
          moves[first][second] = rand(-300..300)
          seconds.add (ord(second), moves[first][second])
        parts.add pairs(ord(first), seconds)
      KERNING.read(fontFace({"GPOS": layout([("kern", @[0])], [lookup(2, parts)])}), glyphs())
      var is_same = true
      for first, row in moves:
        for second, move in row: is_same = is_same and pair(first, second) =~ move / 1000
      check is_same



suite "Internal: Kerning":
  test "a pair past printed ASCII stays as wide as both letters":
    let table = layout([("kern", @[0])], [lookup(2, pairs(A, [(V, -80)]))])
    KERNING.read(fontFace({"GPOS": table}), glyphs())
    for (before, letter) in [("é", "V"), ("A", "×"), ("\n", "V"), ("A", "\x7f")]:
      check KERNING.move(before.runeAt(0), letter.runeAt(0)) == 0


  test "a lookup of another kind is passed over, and the next one still moves its pairs":
    # Chain of format 3 that names nothing, i.e. type 8, stands before pairs.
    let table = layout(
      [("kern", @[0, 1])], [lookup(8, words(3, 0, 0, 0, 0)), lookup(2, pairs(A, [(V, -80)]))]
    )
    KERNING.read(fontFace({"GPOS": table}), glyphs())
    check pair('A', 'V') =~ -0.08


  test "a pair past the classes that a font face states stays as it is":
    # Classes 2 and 3 are named, and table holds rows and columns of classes 0 and 1 alone.
    let part = build([
      n(2), to(listed(A, B)), n(ADVANCE), n(0), to(words(1, A, 2, 1, 2)),
      to(words(1, O, 6, 1, 0, 0, 0, 0, 3)), n(2), n(2), n(0), n(-10), n(0), n(-70), n(-99), n(-99),
    ])
    KERNING.read(fontFace({"GPOS": layout([("kern", @[0])], [lookup(2, part)])}), glyphs())
    check pair('A', 'O') =~ -0.07
    check pair('A', 'T') == 0
    check pair('B', 'O') == 0


  test "a font face whose units no em square has stops the program":
    let table = layout([("kern", @[0])], [lookup(2, pairs(A, [(V, -80)]))])
    expectStop "Font face must hold table `head`":
      KERNING.read(fontFace({"GPOS": table}, has_head = false), glyphs())
    for units in [0, 15, 16_385]:
      expectStop "Em square must have 16 to 16384 units; got `" & $units & "`":
        KERNING.read(fontFace({"GPOS": table}, units), glyphs())
    for units in [16, 16_384]:
      KERNING.read(fontFace({"GPOS": table}, units), glyphs())
      check pair('A', 'V') =~ -80 / units


  test "a file that is no font face stops the program, and so does a table that ends early":
    let file = fontFace({"GPOS": layout([("kern", @[0])], [lookup(2, pairs(A, [(V, -80)]))])})
    expectStop "must be one font face, unpacked; got `3` bytes":
      KERNING.read([1'u8, 2, 3], glyphs())
    expectStop "must be one font face, unpacked":  # Packed one, i.e. WOFF2.
      KERNING.read("wOF2".mapIt(uint8(it)) & file, glyphs())
    expectStop "must end in its file": KERNING.read(file[0..^3], glyphs())

    # Offset and length of `GPOS`, whose record is first one, can each leave 32 bits, and sum too.
    #   So reader that adds them up unchecked fails here in 32 bits alone.
    for (at, bytes) in [
      (20, [0x7f'u8, 0xff, 0xff, 0xff]), (20, [0xff'u8, 0xff, 0xff, 0xf0]),
      (24, [0x7f'u8, 0xff, 0xff, 0xff]), (24, [0xff'u8, 0xff, 0xff, 0xff]),
    ]:
      var broken = file
      for i, one in bytes: broken[at+i] = one
      expectStop "Table `GPOS` must end in its file": KERNING.read(broken, glyphs())
    let cut = layout([("kern", @[0])], [lookup(2, words(1, 200))])
    expectStop "Table must hold place that is read": KERNING.read(fontFace({"GPOS": cut}), glyphs())
