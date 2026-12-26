## Read how far font face moves pairs of letters together, as browsers read it.
##
## Font face states this in table `GPOS`, as lookups that feature `kern` of script names.
##   Each lookup moves pair by first of its parts that names it, and lookups add up.
##   `stb_truetype` stops at first lookup that knows first letter, and so misses pairs that begin
##     with mark, as `"a` and `(j`. Page then sets such words up to pixel narrower.
##   Dear ImGui reads none of it.
##
##   |---------------|----------------------------------------------------------|
##   | Part of table | What this reads of it                                    |
##   |---------------|----------------------------------------------------------|
##   | Scripts       | Latin, or default one where font face names no Latin     |
##   | Features      | `kern` alone                                             |
##   | Lookups       | Pairs, type 2, and extension that points at them, type 9 |
##   | Pairs         | Listed one by one, format 1, or by class, format 2       |
##   |---------------|----------------------------------------------------------|
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}
{.used.}  # Shim alone calls what this exports, and Nim sees no use of it.

import std/[bitops, options]

import ./font_tables



#[ Types ]#

const
  LETTERS* = 95  ## Count printed ASCII letters, from space to tilde.
  KIND_PAIRS = 2  ## Mark lookup that moves pairs.
  KIND_EXTENSION = 9  ## Mark lookup whose parts stand further on.
  ADVANCE = 4  ## Mark value that moves next letter, among those that record can hold.

type
  Glyphs* = array[LETTERS, int32]  ## Define glyph of each printed ASCII letter.
  Kerning* = array[LETTERS, array[LETTERS, float32]]
    ## Define move of second letter of each pair, as share of em square.



#[ Pairs ]#

func class(table: Table, at, glyph: int): int =
  ## Find class of glyph; glyph that none names is of class zero.
  if table.word(at) == 1:
    let first = table.word(at + 2)
    if glyph in first..<first + table.word(at + 4): return table.word(at + 6 + 2 * (glyph - first))
  else:
    for i in 0..<table.word(at + 2):
      let record = at + 4 + 6 * i
      if glyph in table.word(record)..table.word(record + 2): return table.word(record + 4)


func moved(table: Table, part, first, second: int): Option[int] =
  ## Read move that one part of lookup states for pair, in units of font face.
  let
    rank = table.rankCovered(part + table.word(part + 2), first)
    (kinds_first, kinds_second) = (table.word(part + 4), table.word(part + 6))
    size_first = 2 * countSetBits(kinds_first)
    size_both = size_first + 2 * countSetBits(kinds_second)
    before = 2 * countSetBits(kinds_first and (ADVANCE-1))  # Place stands before advance.
  if rank.isNone: return

  func advance(record: int): Option[int] =
    ## Read advance out of record of first letter.
    some(if (kinds_first and ADVANCE) == 0: 0 else: table.wordSigned(record + before))

  if table.word(part) == 1:
    let pairs = part + table.word(part + 10 + 2 * rank.unsafeGet)
    for i in 0..<table.word(pairs):
      let record = pairs + 2 + i * (2 + size_both)
      if table.word(record) == second: return advance(record + 2)
  else:
    let
      class_first = table.class(part + table.word(part + 8), first)
      class_second = table.class(part + table.word(part + 10), second)
      columns = table.word(part + 14)
    if class_first < table.word(part + 12) and class_second < columns:
      return advance(part + 16 + (class_first * columns + class_second) * size_both)


func kerningPair(table: Table, first, second: int): int =
  ## Add up moves that every lookup states for pair, in units of font face.
  for lookup in table.lookups(["kern"]):
    for (kind, part) in table.parts(lookup, KIND_EXTENSION):
      if kind != KIND_PAIRS: break
      let move = table.moved(part, first, second)
      if move.isSome:
        result += move.unsafeGet
        break


proc fill*(
  kerning: var Kerning;
  bytes: ptr UncheckedArray[uint8];
  length: int;
  units: float;
  glyphs: Glyphs;
) =
  ## Fill moves of every pair from table `GPOS` of `length` bytes; font face has `units` in em.
  let table = Table(bytes: bytes, length: length)
  for i, first in glyphs:
    for j, second in glyphs:
      kerning[i][j] = float32(float(table.kerningPair(int(first), int(second))) / units)


proc readKerning(
  bytes: ptr UncheckedArray[uint8];
  length: cint;
  units: cfloat;
  glyphs: ptr Glyphs;
  kerning: ptr Kerning;
) {.cdecl, exportc: "readKerning".} =
  ## Fill moves of every pair, for shim.
  kerning[].fill(bytes, int(length), float(units), glyphs[])
