## Run `Font Faces` suites: one module of shared suite, which `../suites.nim` imports in order.
##
## Tables here are written by hand, since font faces that ship are fetched and never committed.
##   Every pair of printed ASCII letters, and 20,000 lines drawn at random, agreed with HarfBuzz
##     over those font faces, on 2026-12-25; comparison needs that library, so it runs by hand.

{.experimental: "strictFuncs".}

import ./fixtures


# Window alone reads tables of font face; page has browser for that.
#   Unpacker loads library of C, which JS backend has none of.
when not defined(js):
  import ../../src/desktop/[alternates, font_tables, kerning]
  import ../../tools/woff2


  func words(values: varargs[int]): string =
    ## Write numbers as font face keeps them, two bytes each.
    for value in values: result.add chr(value shr 8 and 0xff) & chr(value and 0xff)


  func toTable(bytes: string): font_tables.Table =
    ## Read bytes as table, which lasts as long as they do.
    font_tables.Table(
      bytes: cast[ptr UncheckedArray[uint8]](unsafeAddr bytes[0]), length: bytes.len
    )


  func toHead(feature: string; lookups: openArray[string]; named: openArray[int]): string =
    ## Write head of table: Latin script, one feature that names lookups, and every lookup.
    result = words(1, 0, 10, 30, 30 + 12 + 2 * named.len)
    result.add words(1) & "latn" & words(8)  # List of scripts, then script itself.
    result.add words(4, 0) & words(0, 0xffff, 1, 0)
    result.add words(1) & feature & words(8) & words(0, named.len)
    for i in named: result.add words(i)
    result.add words(lookups.len)
    var at = 2 + 2 * lookups.len
    for lookup in lookups:
      result.add words(at)
      at += lookup.len
    for lookup in lookups: result.add lookup



  suite "Kerning":
    test "pair is moved by first part that names it, and by every lookup":
      # Two lookups: pairs one by one, then pairs by class; letters are glyphs 1 to 95.
      const
        PAIRS = words(2, 0, 1, 8) & words(1, 12, 4, 0, 1, 18) & words(1, 1, 1) &
          words(1, 2, 0xffce)  # Glyph 1 before 2 moves by -50.
        CLASSES = words(2, 0, 1, 8) & words(2, 24, 4, 0, 32, 44, 2, 2) & words(0, 0, 0, 20) &
          words(1, 2, 1, 3) & words(1, 1, 3, 1, 0, 1) & words(1, 2, 1, 1)
          # Glyphs 1 and 3 before 2 move by 20.
      let bytes = toHead("kern", [PAIRS, CLASSES], named = [0, 1])
      var
        glyphs: Glyphs
        moves: Kerning
      for i in 0..<LETTERS: glyphs[i] = int32(i + 1)
      moves.fill(cast[ptr UncheckedArray[uint8]](unsafeAddr bytes[0]), bytes.len, 1000.0, glyphs)
      for i in 0..<LETTERS:
        for j in 0..<LETTERS:
          let expected =
            if (i, j) == (0, 1): -0.03  # Both lookups name it.
            elif (i, j) == (2, 1): 0.02
            else: 0.0
          check abs(moves[i][j] - expected) < 1e-6



  suite "Alternates":
    test "letter takes form that its neighbours ask for, and first rule that it meets ends lookup":
      # Glyph 5 after 7 stays, by rule without form; glyph 5 before 6 turns into 9.
      const
        LIST = 28  # Place of lists from start of each rule.
        LEFT = words(3, 1, LIST, 1, LIST + 6, 0, 0) & words(0, 0, 0, 0, 0, 0, 0) &
          words(1, 1, 7) & words(1, 1, 5)
        RIGHT = words(3, 0, 1, LIST, 1, LIST + 6, 1, 0, 1) & words(0, 0, 0, 0, 0) &
          words(1, 1, 5) & words(1, 1, 6)
        CHAIN = words(6, 0, 2, 10, 10 + LEFT.len) & LEFT & RIGHT
        SINGLE = words(1, 0, 1, 8) & words(2, 8, 1, 9) & words(1, 1, 5)
      let bytes = toHead("calt", [CHAIN, SINGLE], named = [0])  # Second one only states forms.
      var alternates: Alternates
      alternates.read(bytes.toTable)
      for (line, expected) in [
        (@[5'u16, 6], @[9'u16, 6]), (@[7'u16, 5, 6], @[7'u16, 5, 6]), (@[5'u16], @[5'u16]),
        (@[6'u16, 5], @[6'u16, 5]), (@[5'u16, 5, 6], @[5'u16, 9, 6]),
      ]:
        var glyphs = line
        alternates.shape(glyphs)
        check glyphs == expected


    test "marks join where style sheet asks for that, and leave blanks where they stood":
      # Glyphs 5 and 6 join into 9, but before another 6, and 3 is blank after them.
      const
        LIST = 28  # Place of lists from start of each rule.
        KEEP = words(3, 0, 2, LIST, LIST + 6, 1, LIST + 6, 0) & words(0, 0, 0, 0, 0, 0) &
          words(1, 1, 5) & words(1, 1, 6)
        JOIN = words(3, 0, 2, LIST, LIST + 6, 0, 1, 0, 1) & words(0, 0, 0, 0, 0) &
          words(1, 1, 5) & words(1, 1, 6)
        CHAIN = words(6, 0, 2, 10, 10 + KEEP.len) & KEEP & JOIN
        MARKS = words(4, 0, 1, 8) & words(1, 8, 1, 14) & words(1, 1, 5) & words(1, 4) &
          words(9, 2, 6)
        ROOM = words(2, 0, 1, 8) & words(1, 8, 1, 14) & words(1, 1, 9) & words(2, 9, 3)
      let bytes = toHead("ss01", [CHAIN, MARKS, ROOM], named = [0, 2])
      var alternates: Alternates
      alternates.read(bytes.toTable)
      for (line, expected) in [
        (@[5'u16, 6], @[9'u16, 3]), (@[7'u16, 5, 6, 5], @[7'u16, 9, 3, 5]),
        (@[5'u16, 6, 6], @[5'u16, 6, 6]), (@[5'u16], @[5'u16]), (@[6'u16, 5], @[6'u16, 5]),
      ]:
        var glyphs = line
        alternates.shape(glyphs, is_joining = false)
        check glyphs == line
        alternates.shape(glyphs)
        check glyphs == expected



  suite "Unpacking":
    test "unpacked font face holds each table as `woff2` packed it":
      # Brotli keeps bytes as they are where stream says so, and test writes such stream itself.
      func stored(bytes: string): string =
        ## Write bytes as Brotli stream that packs nothing: size less one, then bytes, then end.
        let bits = (bytes.len - 1) shl 4 or 1 shl 20
        for i in 0..2: result.add chr(bits shr (8 * i) and 0xff)
        result.add bytes & "\x03"
      const TABLES = [("CFF ", "outlines, 19 bytes."), ("cmap", "letters")]
      var directory, stream: string
      for (tag, bytes) in TABLES:
        directory.add chr(if tag == "cmap": 0 else: 13) & chr(bytes.len)
        stream.add bytes
      let packed = stream.stored
      var file = SIGNATURE_WOFF2 & "OTTO" & words(0, 0, TABLES.len, 0, 0, 0, 0, packed.len)
      file.add repeat('\0', 48 - file.len) & directory & packed
      let
        unpacked = file.unpackWoff2
        table = unpacked.toTable
      check unpacked[0..3] == "OTTO"
      check table.word(4) == TABLES.len
      for i, (tag, bytes) in TABLES:
        let record = 12 + 16 * i
        check table.isTagged(record, tag)
        let (at, length) = (table.long(record + 8), table.long(record + 12))
        check at mod 4 == 0
        check unpacked[at..<at+length] == bytes


    test "file of other kind, and table that format rewrites, are refused":
      expect ValueError: discard unpackWoff2("wOFF" & repeat('\0', 60))
      # Table 10 is `glyf`, which format rewrites unless its version says otherwise.
      let file = SIGNATURE_WOFF2 & "OTTO" & words(0, 0, 1) & repeat('\0', 34) & "\x0a\x05\x05"
      expect ValueError: discard file.unpackWoff2
