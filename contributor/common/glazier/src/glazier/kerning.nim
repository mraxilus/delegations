## Read how far font face moves letter towards one before it, as browser does.
##   Font face states this in table `GPOS`, as lookups that feature `kern` of its script names.
##     Each lookup moves pair by first of its parts that names it, and lookups add up.
##     `stb_truetype` stops at first lookup that knows first letter, and so misses other pairs.
##       Dear ImGui reads none of it.
##   Authority is OpenType Specification 1.9.1, whose chapter on `GPOS` gives names below.
##   |---------------|----------------------------------------------------------|
##   | Part of table | What this reads of it                                    |
##   |---------------|----------------------------------------------------------|
##   | Scripts       | Latin, or default one where font face names no Latin     |
##   | Features      | `kern` alone                                             |
##   | Lookups       | Pairs, type 2, and extension that points at them, type 9 |
##   | Pairs         | Listed one by one, format 1, or by class, format 2       |
##   |---------------|----------------------------------------------------------|
##
##   Three rarer things that browser heeds are passed over:
##     Lookup of `kern` that looks at neighbours, as type 8. Noto Sans has one, which changes no
##         pair of printed ASCII; to stop at it would refuse that font face for nothing.
##     Move that pair gives to letter after its second one.
##     Old table `kern` of font face that has no `GPOS`.
##   Pairs are read once, for printed letters of ASCII, so line costs one lookup for each letter.
##     Cost: pair with letter past those stays as wide as both, where browser may move it.
##   Page draws its own letters, so `read` fails its build there.

{.experimental: "strictFuncs".}

import std/unicode

when not defined(js):
  import std/[bitops, options]

  import ./tables


type  #  Define letters whose pairs are read, and their moves.
  Printed = range[' '..'~']  ## Define letters whose pairs are read, i.e. printed ones of ASCII.

  Glyphs* = array[Printed, uint16]  ## Define glyph of each printed letter of ASCII.
    ##   Reader of outlines gives them, as `stbtt_FindGlyphIndex` does.

  Kerning* = object  ## Define how far font face moves second letter of each pair.
    ##   Room of 36 KB, so program keeps one for each font face.
    moves: array[Printed, array[Printed, float32]]

when not defined(js):
  const  #  Name forms that font face states moves in.
    KIND_PAIRS = 2  ## Mark lookup that moves pairs.
    KIND_EXTENSION = 9  ## Mark lookup whose parts stand further on.
    ADVANCE = 4  ## Mark value that moves next letter, among those that record can hold.


  func class(table: openArray[uint8]; at, glyph: int): int =
    ## Find class of glyph; glyph that none names is of class zero.
    if table.word(at) == 1:
      let first = table.word(at + 2)
      if glyph in first ..< first + table.word(at + 4):
        return table.word(at + 6 + 2 * (glyph - first))
    else:
      for i in 0..<table.word(at + 2):
        let record = at + 4 + 6 * i
        if glyph in table.word(record)..table.word(record + 2): return table.word(record + 4)


  type  #  Define what lookups say of pairs.
    Moves = array[Printed, array[Printed, int]]  ## Define move of each pair in units of font face.
    Named = array[Printed, set[Printed]]  ## Define pairs that lookup has moved already.


  proc addPart(
    moves: var Moves, named: var Named, table: openArray[uint8], part: int, glyphs: Glyphs
  ) =
    ## Add moves that one part of lookup states, for pairs that no part before it named.
    ##   Part is read once for all pairs, since font face states thousands of them.
    let
      (kinds_first, kinds_second) = (table.word(part + 4), table.word(part + 6))
      size_first = 2 * countSetBits(kinds_first)
      size_both = size_first + 2 * countSetBits(kinds_second)
      before = 2 * countSetBits(kinds_first and (ADVANCE - 1))  # Place stands before advance.

    template add(first, second: Printed; record: int) =
      ## Add move that record states, once for each pair.
      if second notin named[first]:
        named[first].incl second
        if (kinds_first and ADVANCE) != 0:
          moves[first][second] += table.wordSigned(record + before)

    # Take each pair by its second letter, where part lists pairs one by one.
    if table.word(part) == 1:
      var glyphs_second: set[uint16]
      for glyph in glyphs: glyphs_second.incl glyph
      for first, glyph_first in glyphs:
        let rank = table.findRank(part + table.word(part + 2), int(glyph_first))
        if rank.isNone: continue
        let pairs = part + table.word(part + 10 + 2 * rank.unsafeGet)
        for i in 0..<table.word(pairs):
          let
            at = pairs + 2 + i * (2 + size_both)
            glyph = uint16(table.word(at))
          if glyph notin glyphs_second: continue
          for second, glyph_second in glyphs:
            if glyph_second == glyph: add(first, second, at + 2)
      return

    # Take each pair by classes of both letters.
    let (rows, columns) = (table.word(part + 12), table.word(part + 14))
    var classes: array[Printed, int]
    for second, glyph in glyphs:
      classes[second] = table.class(part + table.word(part + 10), int(glyph))
    for first, glyph in glyphs:
      if table.findRank(part + table.word(part + 2), int(glyph)).isNone: continue
      let class_first = table.class(part + table.word(part + 8), int(glyph))
      if class_first >= rows: continue
      for second, class_second in classes:
        if class_second < columns:
          add(first, second, part + 16 + (class_first * columns + class_second) * size_both)


  proc read*(kerning: var Kerning, file: openArray[uint8], glyphs: Glyphs) =
    ## Read move of each pair from font face, whose bytes program can then drop.
    ##   Font face that moves no pair leaves each move at zero.
    ##   Program stops at file that is no font face, or that breaks its own form.
    let (at, head) = (file.findTable("GPOS"), file.findTable("head"))
    doAssert head.len > 0, "Font face must hold table `head`, which gives its units."
    let units = file.word(head.a + 18)
    doAssert units in 16..16_384, "Em square must have 16 to 16384 units; got `" & $units & "`."
    var moves: Moves

    template table: untyped = file.toOpenArray(at.a, at.b)
      ## Reach bytes of table.

    if at.len > 0:
      for lookup in table.lookups(["kern"]):
        var named: Named
        for (kind, part) in table.parts(lookup, KIND_EXTENSION):
          if kind == KIND_PAIRS: moves.addPart(named, table, part, glyphs)
    for first, row in moves:
      for second, move in row: kerning.moves[first][second] = float32(move / units)

else:
  proc read*(kerning: var Kerning, file: openArray[uint8], glyphs: Glyphs) {.error:
    "Page draws its own letters, and moves their pairs; ask it: `font-kerning: normal`."
  .}
    ## Refuse on page.


func move*(kerning: Kerning; before, letter: Rune): float32 =
  ## Read how far letter moves after one before it, as share of em square; towards it below zero.
  ##   Pair with letter past printed ones of ASCII gives zero.
  const printed = ord(Printed.low)..ord(Printed.high)
  if int(before) in printed and int(letter) in printed: kerning.moves[char(before)][char(letter)]
  else: 0
