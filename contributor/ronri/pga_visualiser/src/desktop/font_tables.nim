## Read tables of font face, which keep each number in bytes from greatest to least.
##
## `kerning.nim` and `alternates.nim` read their tables through this.
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}

import std/[options, sequtils]



type Table* = object  ## Define run of bytes that font face keeps one table in.
  bytes*: ptr UncheckedArray[uint8]
  length*: int


func word*(table: Table, at: int): int =
  ## Read unsigned number of two bytes.
  ##   Files are pinned by digest, so place past end is fault of reader, and fails here.
  if at < 0 or at + 2 > table.length:
    raise newException(ValueError, "Table must hold place that is read; got `" & $at & "`.")
  int(table.bytes[at]) shl 8 or int(table.bytes[at+1])


func wordSigned*(table: Table, at: int): int = int(cast[int16](uint16(table.word(at))))
  ## Read signed number of two bytes.


func long*(table: Table, at: int): int = table.word(at) shl 16 or table.word(at + 2)
  ## Read unsigned number of four bytes.


func isTagged*(table: Table, at: int, tag: string): bool =
  ## Tell whether four letters stand at place.
  doAssert tag.len == 4, "Tag must hold four letters; got `" & tag & "`."
  for i, letter in tag:
    let pair = table.word(at + i div 2 * 2)
    if (if i mod 2 == 0: pair shr 8 else: pair and 0xff) != ord(letter): return false
  true


func rankCovered*(table: Table, at, glyph: int): Option[int] =
  ## Find rank of glyph in list of those that part of table answers for.
  if table.word(at) == 1:
    for i in 0..<table.word(at + 2):
      if table.word(at + 4 + 2 * i) == glyph: return some(i)
  else:
    for i in 0..<table.word(at + 2):
      let record = at + 4 + 6 * i
      if glyph in table.word(record)..table.word(record + 2):
        return some(table.word(record + 4) + glyph - table.word(record))


iterator covered*(table: Table, at: int): int =
  ## Walk each glyph that part of table answers for.
  for i in 0..<table.word(at + 2):
    if table.word(at) == 1: yield table.word(at + 4 + 2 * i)
    else:
      let record = at + 4 + 6 * i
      for glyph in table.word(record)..table.word(record + 2): yield glyph


func isSameList*(table: Table, a, b: int): bool =
  ## Tell whether two parts of table answer for same glyphs, listed alike.
  let count = 2 + table.word(a + 2) * (if table.word(a) == 1: 1 else: 3)
  for i in 0..<count:
    if table.word(a + 2 * i) != table.word(b + 2 * i): return false
  true


iterator lookups*(table: Table, wanted: openArray[string]): int =
  ## Walk places of lookups that wanted features of Latin name, in order of their list.
  ##   Script is default one where font face names no Latin.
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


iterator parts*(table: Table, lookup, kind_extension: int): tuple[kind, at: int] =
  ## Walk parts of lookup with kind of each, through extension that points at part further on.
  for i in 0..<table.word(lookup + 4):
    let at = lookup + table.word(lookup + 6 + 2 * i)
    if table.word(lookup) != kind_extension: yield (table.word(lookup), at)
    else: yield (table.word(at + 2), at + table.long(at + 4))
