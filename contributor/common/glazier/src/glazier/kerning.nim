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
##     Program needs that where it lays out text itself, in each frame. `lines.nim` lays out line
##         once, and asks `glyphs.nim` for pair of any letters.
##     Cost: pair with letter past those stays as wide as both, where browser may move it.
##   Page draws its own letters, so `read` fails its build there.

{.experimental: "strictFuncs".}

import std/unicode

when not defined(js):
  import std/options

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


  proc read*(kerning: var Kerning, file: openArray[uint8], glyphs: Glyphs) =
    ## Read move of each pair from font face, whose bytes program can then drop.
    ##   Font face that moves no pair leaves each move at zero.
    ##   Program stops at file that is no font face, or that breaks its own form.
    let (at, head) = (file.findTable("GPOS"), file.findTable("head"))
    doAssert head.len > 0, "Font face must hold table `head`, which gives its units."
    let units = file.word(head.a + 18)
    doAssert units in 16..16_384, "Em square must have 16 to 16384 units; got `" & $units & "`."

    template table: untyped = file.toOpenArray(at.a, at.b)
      ## Reach bytes of table.

    # Add up what lookups say of each pair, each of them by first part that names it.
    if at.len == 0:
      kerning = Kerning()
      return
    var
      moves: array[Printed, array[Printed, int]]
      parts_first: seq[int]
    for lookup in table.lookups(["kern"]):
      for first, glyph_first in glyphs:
        # Ask for parts that name first letter once, since font face can have one part for each.
        parts_first.setLen(0)
        for (kind, part) in table.parts(lookup, KIND_EXTENSION):
          if kind == KIND_PAIRS and
              table.findRank(part + table.word(part + 2), int(glyph_first)).isSome:
            parts_first.add part
        for second, glyph_second in glyphs:
          for part in parts_first:
            let move = table.findMove(part, int(glyph_first), int(glyph_second))
            if move.isNone: continue
            moves[first][second] += move.get
            break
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
