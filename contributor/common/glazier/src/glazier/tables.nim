## Read tables of font face, which keeps each number in bytes from greatest to least.
##   Internal of glazier: `kerning.nim` and `alternates.nim` read through it, and no user imports
##       it, so its names can change with any version.
##   Authority is OpenType Specification 1.9.1 (Microsoft and Adobe).
##   |-------------|-------------------------------------|--------------------------------------|
##   | Name here   | Name there                          | Chapter there                        |
##   |-------------|-------------------------------------|--------------------------------------|
##   | `findTable` | table directory, `TableRecord`      | OpenType Font File                   |
##   | `findRank`  | Coverage table, formats 1 and 2     | OpenType Layout Common Table Formats |
##   | `covered`   | same                                | same                                 |
##   | `lookups`   | ScriptList, FeatureList, LookupList | same                                 |
##   | `parts`     | subtables, and lookup extension     | same                                 |
##   |-------------|-------------------------------------|--------------------------------------|
##
##   Font face ships with program, so table that breaks its own form stops program at once.

{.experimental: "strictFuncs".}

import std/[options, sequtils]



#[ Numbers ]#

func word*(table: openArray[uint8], at: int): int =
  ## Read unsigned number of two bytes.
  doAssert at in 0 .. table.len - 2,
    "Table must hold place that is read; got `" & $at & "` of `" & $table.len & "`."
  int(table[at]) shl 8 or int(table[at+1])

func wordSigned*(table: openArray[uint8], at: int): int = int(cast[int16](uint16(table.word(at))))
  ## Read signed number of two bytes.

func long*(table: openArray[uint8], at: int): int = table.word(at) shl 16 or table.word(at + 2)
  ## Read unsigned number of four bytes.


func isTagged(table: openArray[uint8], at: int, tag: string): bool =
  ## Tell whether four letters stand at place.
  doAssert tag.len == 4, "Tag must hold four letters; got `" & tag & "`."
  for i in [0, 2]:
    if table.word(at + i) != (ord(tag[i]) shl 8 or ord(tag[i+1])): return false
  true


func findTable*(file: openArray[uint8], tag: string): Slice[int] =
  ## Find bytes of table in font face by its tag; none where font face lacks it.
  const versions = [0x00010000, 0x4f54544f]  # Outlines of TrueType, and those of CFF (`OTTO`).
  doAssert file.len >= 12 and file.long(0) in versions,
    "File must be one font face, unpacked; got `" & $file.len & "` bytes of another kind."
  for i in 0..<file.word(4):
    let record = 12 + 16 * i
    if not file.isTagged(record, tag): continue
    let (first, count) = (file.long(record + 8), file.long(record + 12))
    # Sum of both, and either one, can leave 32 bits.
    doAssert first in 0..file.len and count in 0 .. file.len - first,
      "Table `" & tag & "` must end in its file; got `" & $count & "` bytes from `" & $first &
      "` of `" & $file.len & "`."
    return first ..< first + count
  0..<0



#[ Lists of Glyphs ]#

func findRank*(table: openArray[uint8]; at, glyph: int): Option[int] =
  ## Find rank of glyph in list of those that part of table answers for.
  if table.word(at) == 1:
    for i in 0..<table.word(at + 2):
      if table.word(at + 4 + 2 * i) == glyph: return some(i)
  else:
    for i in 0..<table.word(at + 2):
      let record = at + 4 + 6 * i
      if glyph in table.word(record)..table.word(record + 2):
        return some(table.word(record + 4) + glyph - table.word(record))


iterator covered*(table: openArray[uint8], at: int): int =
  ## Walk each glyph that part of table answers for, by its rank.
  for i in 0..<table.word(at + 2):
    if table.word(at) == 1: yield table.word(at + 4 + 2 * i)
    else:
      let record = at + 4 + 6 * i
      for glyph in table.word(record)..table.word(record + 2): yield glyph


func isSameList*(table: openArray[uint8]; a, b: int): bool =
  ## Tell whether two parts of table answer for same glyphs, listed alike.
  let count = 2 + table.word(a + 2) * (if table.word(a) == 1: 1 else: 3)
  for i in 0..<count:
    if table.word(a + 2 * i) != table.word(b + 2 * i): return false
  true



#[ Lookups ]#

iterator lookups*(table: openArray[uint8], wanted: openArray[string]): int =
  ## Walk places of lookups that wanted features of Latin name, in order of their list.
  ##   Script is default one where font face names no Latin.
  if table.len > 0:
    let
      (scripts, features, list) = (table.word(4), table.word(6), table.word(8))
      count_scripts = table.word(scripts)
    var script = 0
    for i in 0..<count_scripts:
      let record = scripts + 2 + 6 * i
      if table.isTagged(record, "latn") or (script == 0 and table.isTagged(record, "DFLT")):
        script = scripts + table.word(record + 4)
    if script != 0 and table.word(script) != 0:
      let language = script + table.word(script)
      for lookup in 0..<table.word(list):
        # Find lookup among those of each feature, so list's own order holds.
        var is_named = false
        for i in 0..<table.word(language + 4):
          let record = features + 2 + 6 * table.word(language + 6 + 2 * i)
          if not wanted.anyIt(table.isTagged(record, it)): continue
          let part = features + table.word(record + 4)
          for j in 0..<table.word(part + 2):
            if table.word(part + 4 + 2 * j) == lookup: is_named = true
        if is_named: yield list + table.word(list + 2 + 2 * lookup)


iterator parts*(table: openArray[uint8]; lookup, kind_extension: int): tuple[kind, at: int] =
  ## Walk parts of lookup with kind of each, through extension that points at part further on.
  for i in 0..<table.word(lookup + 4):
    let at = lookup + table.word(lookup + 6 + 2 * i)
    if table.word(lookup) != kind_extension: yield (table.word(lookup), at)
    else: yield (table.word(at + 2), at + table.long(at + 4))
