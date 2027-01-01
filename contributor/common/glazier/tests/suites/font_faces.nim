## Build font faces for suites by text of OpenType Specification 1.9.1, so tests hold no real one.
##   Table is list of cells of two bytes; cell can point at table that follows, whose place is
##       worked out here.
##     So it shares no code and no count with reader.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils]

const ADVANCE* = 4  ## Mark record that holds how far next letter moves.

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


func layoutScripted*(
  scripts: openArray[(string, seq[int])],
  features: openArray[(string, seq[int])],
  lookups: openArray[seq[uint8]],
  has_language = true,
): seq[uint8] =
  ## Write table `GPOS` or `GSUB`: scripts, each with features that its language names by rank.
  ##   Script without default language names none.
  var
    named = @[n(scripts.len)]
    list = @[n(features.len)]
    all = @[n(lookups.len)]
  for (name, ranks) in scripts:
    named.add tag(name)
    let language = to(words(0, 0xffff, ranks.len) & words(ranks))
    named.add to(build([if has_language: language else: n(0), n(0)]))
  for (name, ranks) in features:
    list.add tag(name)
    list.add to(words(0, ranks.len) & words(ranks))
  for one in lookups: all.add to(one)
  build([n(1), n(0), to(named.build), to(list.build), to(all.build)])


func layout*(
  features: openArray[(string, seq[int])],
  lookups: openArray[seq[uint8]],
  script = "latn",
  has_language = true,
): seq[uint8] =
  ## Write table of one script, whose language names each feature.
  layoutScripted([(script, toSeq(0..features.high))], features, lookups, has_language)


func fontFace*(tables: openArray[(string, seq[uint8])], units = 1000, has_head = true): seq[uint8] =
  ## Write font face of such tables, and one `head` that gives units of em square.
  var all = @tables
  if has_head: all.add ("head", words(1, 0, 0, 0, 0, 0, 0, 0, 0, units))
  all = all.sortedByIt(it[0])  # Records stand in order of tags.
  result = words(1, 0, all.len, 0, 0, 0)
  var at = 12 + 16 * all.len
  for (name, bytes) in all:
    result.add build(tag(name))
    result.add words(0, 0, at shr 16, at and 0xffff, bytes.len shr 16, bytes.len and 0xffff)
    at += bytes.len
  for (_, bytes) in all: result.add bytes



#[ Moves and Forms ]#

func pairs*(first: int, seconds: openArray[(int, int)]): seq[uint8] =
  ## Write pairs of one first glyph, listed one by one.
  var set = words(seconds.len)
  for (second, move) in seconds: set.add words(second, move)
  build([n(1), to(listed(first)), n(ADVANCE), n(0), n(1), to(set)])


func chain*(before, letters, after: openArray[seq[uint8]]; form = -1; place = 0): seq[uint8] =
  ## Write rule: letters, those before them with nearest first, those after, and lookup of form.
  ##   Form is that of letter at place among them.
  var cells = @[n(3), n(before.len)]
  for list in before: cells.add to(list)
  cells.add n(letters.len)
  for list in letters: cells.add to(list)
  cells.add n(after.len)
  for list in after: cells.add to(list)
  if form < 0: cells.add n(0) else: cells.add [n(1), n(place), n(form)]
  cells.build


func shifted*(by: int, glyphs: varargs[int]): seq[uint8] =
  ## Write form that stands so many glyphs further on, i.e. SingleSubstFormat1.
  build([n(1), to(listed(glyphs)), n(by)])


func swapped*(list: seq[uint8], forms: varargs[int]): seq[uint8] =
  ## Write form of each glyph in list by its name, i.e. SingleSubstFormat2.
  var cells = @[n(2), to(list), n(forms.len)]
  for form in forms: cells.add n(form)
  cells.build

func swapped*(glyph, form: int): seq[uint8] = swapped(listed(glyph), form)
  ## Write form of one glyph so.


func joined*(marks: varargs[tuple[letters: seq[int], mark: int]]): seq[uint8] =
  ## Write mark that letters join into, i.e. LigatureSubstFormat1, in order of their firsts.
  let firsts = marks.mapIt(it.letters[0]).deduplicate
  var cells = @[n(1), to(listed(firsts)), n(firsts.len)]
  for first in firsts:
    let own = marks.filterIt(it.letters[0] == first)
    var list = @[n(own.len)]
    for (letters, mark) in own: list.add to(words(mark, letters.len) & words(letters[1..^1]))
    cells.add to(list.build)
  cells.build


func joined*(pairs: varargs[tuple[first, second, mark: int]]): seq[uint8] =
  ## Write mark that each two letters join into.
  joined(pairs.mapIt((letters: @[it.first, it.second], mark: it.mark)))


func roomed*(blank: int, marks: varargs[int]): seq[uint8] =
  ## Write blank that stands after each mark, i.e. MultipleSubstFormat1.
  var cells = @[n(1), to(listed(marks)), n(marks.len)]
  for mark in marks: cells.add to(words(2, mark, blank))
  cells.build
