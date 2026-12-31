## Build font faces for suites by text of OpenType Specification 1.9.1, so tests hold no real one.
##   Table is list of cells of two bytes; cell can point at table that follows, whose place is
##       worked out here.
##     So it shares no code and no count with reader.

{.experimental: "strictFuncs".}

import std/algorithm


type Cell* = object  ## Define two bytes of table: number, or place of table that it holds.
  value: int
  bytes: seq[uint8]
  is_place: bool

func n*(value: int): Cell = Cell(value: value)
  ## Write number.

func to*(bytes: seq[uint8]): Cell = Cell(bytes: bytes, is_place: true)
  ## Write place of table, which stands after this one, counted from start of this one.


func build*(cells: openArray[Cell]): seq[uint8] =
  ## Write cells, then each table that they point at.
  var behind: seq[uint8]
  for cell in cells:
    let value = if cell.is_place: 2 * cells.len + behind.len else: cell.value
    behind.add cell.bytes
    result.add [uint8(value shr 8 and 0xff), uint8(value and 0xff)]
  result.add behind


func words*(values: varargs[int]): seq[uint8] =
  ## Write table of numbers alone.
  for value in values: result.add [uint8(value shr 8 and 0xff), uint8(value and 0xff)]


func tag*(name: string): array[2, Cell] =
  ## Write tag of four letters.
  [n(ord(name[0]) shl 8 or ord(name[1])), n(ord(name[2]) shl 8 or ord(name[3]))]

func listed*(glyphs: varargs[int]): seq[uint8] = words(1, glyphs.len) & words(glyphs)
  ## Write list of glyphs one by one, i.e. Coverage format 1.


func ranged*(ranges: varargs[(int, int)]): seq[uint8] =
  ## Write list of glyphs by ranges, i.e. Coverage format 2.
  result = words(2, ranges.len)
  var rank = 0
  for (first, last) in ranges:
    result.add words(first, last, rank)
    rank += last - first + 1


func lookup*(kind: int, parts: varargs[seq[uint8]]): seq[uint8] =
  ## Write Lookup table of such kind.
  var cells = @[n(kind), n(0), n(parts.len)]
  for part in parts: cells.add to(part)
  cells.build


func extended*(kind: int, part: seq[uint8]): seq[uint8] =
  ## Write part that points at part of such kind further on, by offset of four bytes.
  words(1, kind, 0, 8) & part


func layout*(
  features: openArray[(string, seq[int])],
  lookups: openArray[seq[uint8]],
  script = "latn",
  has_language = true,
): seq[uint8] =
  ## Write table `GPOS` or `GSUB`: one script, whose language names each feature, and lookups.
  ##   Script without default language names none.
  var
    language = @[n(0), n(0xffff), n(features.len)]
    list = @[n(features.len)]
    all = @[n(lookups.len)]
  for i, (name, ranks) in features:
    language.add n(i)
    list.add tag(name)
    list.add to(words(0, ranks.len) & words(ranks))
  for one in lookups: all.add to(one)
  let
    named = if has_language: to(language.build) else: n(0)
    scripts = build(@[n(1)] & @(tag(script)) & to(build([named, n(0)])))
  build([n(1), n(0), to(scripts), to(list.build), to(all.build)])


func fontFace*(tables: openArray[(string, seq[uint8])], units = 1000, has_head = true): seq[uint8] =
  ## Write font face of such tables, and one `head` that gives units of em square.
  var all = @tables
  if has_head: all.add ("head", words(1, 0, 0, 0, 0, 0, 0, 0, 0, units))
  all = all.sortedByIt(it[0])  # Records stand in order of tags.
  result = words(1, 0, all.len, 0, 0, 0)
  var at = 12 + 16 * all.len
  for (name, bytes) in all:
    result.add build(tag(name))
    result.add words(0, 0, at shr 16, at and 0xffff, 0, bytes.len)
    at += bytes.len
  for (_, bytes) in all: result.add bytes
