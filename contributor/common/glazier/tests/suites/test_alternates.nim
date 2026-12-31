## Hold forms of letters to OpenType Specification 1.9.1, chapter `GSUB`.
##   Font faces are built in `font_faces.nim`, since those that ship are fetched, never committed.
##     Lines of real one agreed with HarfBuzz by hand, as PROVENANCE.md, Text, says.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]

import ../../src/glazier/alternates
import ./[fixtures, font_faces]


const  #  Name kinds of lookup.
  (SINGLE, ROOM, JOIN, CHAIN, EXTENSION) = (1, 2, 4, 6, 7)

var ALTERNATES: Alternates  ## Hold rules; each test reads own font face into it.


func chain(before, letters, after: openArray[seq[uint8]]; form = -1; place = 0): seq[uint8] =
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


func shifted(by: int, glyphs: varargs[int]): seq[uint8] =
  ## Write form that stands so many glyphs further on, i.e. SingleSubstFormat1.
  build([n(1), to(listed(glyphs)), n(by)])


func swapped(list: seq[uint8], forms: varargs[int]): seq[uint8] =
  ## Write form of each glyph in list by its name, i.e. SingleSubstFormat2.
  var cells = @[n(2), to(list), n(forms.len)]
  for form in forms: cells.add n(form)
  cells.build

func swapped(glyph, form: int): seq[uint8] = swapped(listed(glyph), form)
  ## Write form of one glyph so.


func joined(pairs: varargs[tuple[first, second, mark: int]]): seq[uint8] =
  ## Write mark that each two glyphs join into, i.e. LigatureSubstFormat1.
  let firsts = pairs.mapIt(it.first).deduplicate
  var cells = @[n(1), to(listed(firsts)), n(firsts.len)]
  for first in firsts:
    let own = pairs.filterIt(it.first == first)
    var marks = @[n(own.len)]
    for (_, second, mark) in own: marks.add to(words(mark, 2, second))
    cells.add to(marks.build)
  cells.build


func roomed(blank: int, marks: varargs[int]): seq[uint8] =
  ## Write blank that stands after each mark, i.e. MultipleSubstFormat1.
  var cells = @[n(1), to(listed(marks)), n(marks.len)]
  for mark in marks: cells.add to(words(2, mark, blank))
  cells.build


proc shaped(line: openArray[int], is_joining = true): seq[int] =
  ## Change line of glyphs.
  var glyphs = line.mapIt(uint16(it))
  ALTERNATES.shape(glyphs, is_joining)
  glyphs.mapIt int(it)


proc read(features: openArray[(string, seq[int])], lookups: openArray[seq[uint8]]) =
  ## Read font face of such lookups, asked for `ss01` too.
  ALTERNATES.read(fontFace({"GSUB": layout(features, lookups)}), ["ss01"])



suite "GSUB — Glyph Substitution Table":
  test "SequenceContextFormat3 swaps a letter whose neighbours its rule names":
    # Glyph 5 before 6 turns into 9; list by range holds 20 to 24.
    read(
      [("calt", @[0])],
      [lookup(CHAIN, chain([], [listed(5)], [listed(6)], form = 1),
          chain([ranged((20, 24)), listed(7)], [listed(5)], [], form = 2)),
        lookup(SINGLE, swapped(5, 9)), lookup(SINGLE, shifted(100, 5))],
    )
    check shaped([5, 6]) == @[9, 6]  # GSUB, Lookup type 6, format 3.
    check shaped([6, 5]) == @[6, 5]
    check shaped([5]) == @[5]
    check shaped([5, 5, 6]) == @[5, 9, 6]
    check shaped([7, 20, 5]) == @[7, 20, 105]  # Common Tables, lists before letter: nearest first.
    check shaped([7, 24, 5]) == @[7, 24, 105]
    check shaped([20, 7, 5]) == @[20, 7, 5]
    check shaped([7, 25, 5]) == @[7, 25, 5]


  test "a list by ranges holds each glyph of each range, and ranks them in turn":
    # Both rules name list whose first range is alike, and second one tells lists apart.
    read(
      [("calt", @[0])],
      [lookup(CHAIN, chain([ranged((20, 21), (30, 31))], [listed(5)], [], form = 1),
          chain([ranged((20, 21), (40, 41))], [listed(5)], [], form = 2)),
        lookup(SINGLE, swapped(5, 9)), lookup(SINGLE, swapped(5, 10))],
    )
    for before in 19..42:
      let form = case before
        of 20, 21, 30, 31: 9
        of 40, 41: 10
        else: 5
      check shaped([before, 5]) == @[before, form]  # Common Tables, Coverage format 2.

    # Forms of glyphs 5, 6 and 9 stand in order of their ranks.
    let letters = ranged((5, 6), (9, 9))
    read(
      [("calt", @[0])],
      [lookup(CHAIN, chain([], [letters], [], form = 1)),
        lookup(SINGLE, swapped(letters, 15, 16, 19))],
    )
    check shaped([5, 6, 7, 8, 9, 10]) == @[15, 16, 7, 8, 19, 10]


  test "the first rule that a letter meets ends the lookup for it, with a form or without one":
    read(
      [("calt", @[0])],
      [lookup(CHAIN, chain([listed(7)], [listed(5)], []),
          chain([], [listed(5)], [listed(6)], form = 1)),
        lookup(SINGLE, swapped(5, 9))],
    )
    check shaped([5, 6]) == @[9, 6]
    check shaped([7, 5, 6]) == @[7, 5, 6]  # GSUB, Lookup type 6: rule can state no form.


  test "a rule that names several letters passes all of them, and may change none":
    read(
      [("calt", @[0])],
      [lookup(CHAIN, chain([], [listed(5), listed(5)], []),
          chain([], [listed(5)], [], form = 1)),
        lookup(SINGLE, swapped(5, 9))],
    )
    check shaped([5, 5, 5]) == @[5, 5, 9]
    check shaped([5, 5, 5, 5]) == @[5, 5, 5, 5]


  test "lookups run in turn, each on what the one before it left":
    # Form 9 of glyph 5 has form 11 itself, and 11 lets its neighbour turn into 13.
    read(
      [("calt", @[0, 2, 4])],
      [lookup(CHAIN, chain([], [listed(5)], [], form = 1)), lookup(SINGLE, swapped(5, 9)),
        lookup(CHAIN, chain([], [listed(9)], [], form = 3)), lookup(SINGLE, shifted(2, 9)),
        lookup(CHAIN, chain([listed(11)], [listed(6)], [], form = 5)),
        lookup(SINGLE, shifted(7, 6))],
    )
    check shaped([5, 6]) == @[11, 13]  # GSUB, Table Organization: each lookup reads whole line.
    check shaped([6, 5]) == @[6, 11]

    # Table names glyph and its form alike, and swaps each once.
    read(
      [("calt", @[0, 2])],
      [lookup(CHAIN, chain([], [listed(5)], [], form = 1)), lookup(SINGLE, shifted(4, 5, 9)),
        lookup(CHAIN, chain([], [listed(9)], [], form = 3)), lookup(SINGLE, swapped(9, 20))],
    )
    check shaped([5]) == @[20]


  test "a form counted from its glyph stays within two bytes":
    read(
      [("calt", @[0])],
      [lookup(CHAIN, chain([], [listed(5)], [], form = 1)), lookup(SINGLE, shifted(-3, 5))],
    )
    check shaped([5]) == @[2]  # GSUB, SingleSubstFormat1: deltaGlyphID.


  test "joined letters turn into one mark with blanks after it, where the program asks":
    # Glyphs 5 and 6 join into 9, but before another 6, and 3 is blank after them.
    #   Glyph 8 joins 5 into 11, and 7 into 10.
    read(
      [("ss01", @[0, 2])],
      [lookup(CHAIN, chain([], [listed(5), listed(6)], [listed(6)]),
          chain([], [listed(5), listed(6)], [], form = 1),
          chain([], [listed(5, 7), listed(8)], [], form = 1)),
        lookup(JOIN, joined((5, 6, 9), (5, 8, 11), (7, 8, 10))), lookup(
          ROOM,
          roomed(3, 9, 10, 11)
        )],
    )
    check shaped([5, 6]) == @[9, 3]  # GSUB, Lookup type 4, then type 2.
    check shaped([7, 8, 5, 6, 5, 8]) == @[10, 3, 9, 3, 11, 3]
    check shaped([7, 5, 6, 5]) == @[7, 9, 3, 5]
    check shaped([5, 6, 6]) == @[5, 6, 6]
    check shaped([6, 5]) == @[6, 5]
    for line in [@[5, 6], @[7, 5, 6, 5]]: check shaped(line, is_joining = false) == line


  test "`calt` holds for all text, and other features where the program names them":
    let lookups = [
      lookup(CHAIN, chain([], [listed(5)], [], form = 2)),
      lookup(CHAIN, chain([], [listed(6)], [], form = 2)), lookup(SINGLE, shifted(10, 5, 6)),
    ]
    let file = fontFace({"GSUB": layout([("calt", @[0]), ("ss02", @[1])], lookups)})
    ALTERNATES.read(file)
    check shaped([5, 6]) == @[15, 6]
    ALTERNATES.read(file, ["ss02"])
    check shaped([5, 6]) == @[15, 16]
    check shaped([5, 6], is_joining = false) == @[15, 6]


  test "an extension stands for the subtable that it points at":
    read(
      [("calt", @[0])],
      [lookup(EXTENSION, extended(CHAIN, chain([], [listed(5)], [], form = 1))),
        lookup(SINGLE, swapped(5, 9))],
    )
    # Rule names lookup by its place in list, so extension moves none of them.
    check shaped([5]) == @[9]  # GSUB, Lookup type 7.



suite "Internal: Alternates":
  test "a font face with no rule, an empty line and a very long one stay as they are":
    ALTERNATES.read fontFace([("GPOS", words(0))])
    check shaped([5, 6]) == @[5, 6]
    read(
      [("calt", @[0])],
      [lookup(CHAIN, chain([], [listed(5)], [], form = 1)), lookup(SINGLE, swapped(5, 9))],
    )
    check shaped([]) == newSeq[int]()
    check shaped(repeat(5, 512)) == repeat(9, 512)
    check shaped(repeat(5, 513)) == repeat(5, 513)


  test "a list that each rule writes anew counts once":
    for list in [listed(20, 21), ranged((20, 21), (30, 31))]:
      var rules: seq[seq[uint8]]
      for form in 40..<140: rules.add chain([list], [listed(5)], [listed(form)])
      read(
        [("calt", @[0])],
        [lookup(CHAIN, rules[0..<60] & chain([list], [listed(5)], [], form = 1)),
          lookup(SINGLE, swapped(5, 9))]
      )
      check shaped([21, 5]) == @[21, 9]


  test "a rule of another kind stops the program, and names what it got":
    let rule = lookup(CHAIN, chain([], [listed(5), listed(6)], [], form = 1))
    expectStop "got lookup of kind `1`": read([("calt", @[0])], [lookup(SINGLE, swapped(5, 9))])
    expectStop "got format `1`": read([("calt", @[0])], [lookup(CHAIN, words(1, 0))])
    expectStop "Form must be one glyph; got lookup of kind `2`":
      read([("calt", @[0])], [rule, lookup(ROOM, roomed(3, 5))])
    expectStop "or change one; got `2` letters":
      read([("calt", @[0])], [rule, lookup(SINGLE, swapped(5, 9))])
    expectStop "must state blank": read([("calt", @[0])], [rule, lookup(JOIN, joined((5, 6, 9)))])
    expectStop "must change at most `3` letters":
      read([("calt", @[0])], [lookup(CHAIN, chain([], repeat(listed(5), 4), []))])
    expectStop "must be one font face": ALTERNATES.read([1'u8, 2, 3])
    expectStop "Rule must state form at its first letter":
      read(
        [("calt", @[0])],
        [lookup(CHAIN, chain([], [listed(5), listed(6)], [], form = 1, place = 1)),
          lookup(JOIN, joined((5, 6, 9)))],
      )
    expectStop "Forms must stand in one part; got `2`":
      read(
        [("calt", @[0])],
        [lookup(CHAIN, chain([], [listed(5)], [], form = 1)),
          lookup(SINGLE, swapped(6, 9), swapped(5, 9))],
      )
    expectStop "Joined mark must stay; got glyph `8`":
      read([("calt", @[0])], [lookup(ROOM, build([n(1), to(listed(9)), n(1), to(words(2, 8, 3))]))])
    expectStop "Joined marks must end in one blank; got glyph `4`":
      read([("calt", @[0])], [lookup(ROOM, roomed(3, 9), roomed(4, 10))])


  test "a rule can name glyphs up to a bound, and a line can hold any":
    for (glyph, form) in [(4095, 9), (5, 60_000)]:
      read(
        [("calt", @[0])],
        [lookup(CHAIN, chain([], [listed(glyph)], [], form = 1)),
          lookup(SINGLE, swapped(glyph, form))],
      )
      check shaped([glyph, 4096, 65_535]) == @[form, 4096, 65_535]
    for list in [listed(4096), ranged((4000, 4100))]:
      expectStop "Rule must name glyphs below `4096`; got `4096`":
        read(
          [("calt", @[0])],
          [lookup(CHAIN, chain([], [list], [], form = 1)), lookup(SINGLE, swapped(5, 9))],
        )
