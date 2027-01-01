## Hold how text outside fields is marked and copied (`src/pga_visualiser/marking.nim`).
##
## Places come from small domain that is walked whole: parts, rows of them, texts and letters.
##   Each front-end measures its own lines, and walk of marks compares what both make of them.
## Words inside text are held by suite of `typing.nim`, whose rule is asked here.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils, unicode, unittest]

import ../../src/pga_visualiser/[marking, typing]


const
  LETTERS_TEXT = 3  ## Count letters of each text below.
  BYTES_WORD = BYTES_TYPED div 2 - 8  ## Mark at least so much of longer word on each side.
  LINE = Line(left: 10.0, top: 20.0, width: 30.0, height: 8.0)
    ## Give line that others are moved from.


func listTexts(): seq[Place] =
  ## Give place of first letter of each text, in order of reading.
  ##   Each part holds two texts outside rows, then two rows of two; rows name objects downward.
  for part in 0..2:
    for index in 0..1: result.add Place(part: part, handle: HANDLE_NONE, row: -1, index: index)
    for row in 0..1:
      for index in 0..1: result.add Place(part: part, handle: 9 - row, row: row, index: index)


func moved(line: Line; x, y: float): Line =
  ## Give line that stands so far from this one.
  result = line
  result.left += x
  result.top += y


func letter(text: Place, at: int): Place =
  ## Give place in text that so many letters stand before.
  result = text
  result.at = at


func listPlaces(): seq[Place] =
  ## List each place of these texts, in order of reading.
  for text in listTexts():
    for at in 0..LETTERS_TEXT: result.add text.letter(at)


const
  TEXTS = listTexts()  ## Hold texts that marks run over.
  PLACES = listPlaces()  ## Hold each place that end of marks can stand in.


func marked(ends: Ends): seq[bool] =
  ## Say of each letter of all texts whether marks take it, by what they take of each text.
  for text in TEXTS:
    let (first, last) = ends.within(text, LETTERS_TEXT)
    for at in 0..<LETTERS_TEXT: result.add at in first..<last



suite "Marking":
  test "places stand in order of reading: part, then row, then text, then letter":
    for i, a in PLACES:
      for j, b in PLACES: check (a < b) == (i < j)


  test "a pointer takes the line that it stands on":
    let lines = [LINE, LINE.moved(40.0, 0.0), LINE.moved(0.0, 30.0)]
    for index, line in lines:
      for share in [0.01, 0.5, 0.99]:
        check lines.nearest(
          line.left + share * line.width, line.top + share * line.height) == index


  test "a pointer on no line takes the one nearest in height, then nearest to its side":
    let lines = [LINE, LINE.moved(40.0, 0.0), LINE.moved(0.0, 30.0)]
    check lines.nearest(45.0, 24.0) == 0  # Between two of one row, nearer to first.
    check lines.nearest(48.0, 24.0) == 1
    check lines.nearest(900.0, 24.0) == 1  # Far right of row still takes its last line.
    check lines.nearest(900.0, 50.0) == 2  # Height goes first, however far side is.
    check lines.nearest(12.0, -500.0) == 0
    check lines.nearest(12.0, 500.0) == 2
    check lines.nearest(12.0, 30.0) == 0  # Gap between two rows, nearer to upper one.
    check lines.nearest(12.0, 48.0) == 2
    check default(seq[Line]).nearest(12.0, 24.0) == -1


  test "a mark by letters takes nothing at first, and a mark by text takes it whole":
    const text = "𝐦 ∧ 𝐧"
    for at in 0..text.len:
      check text.grown(at, Grain.Letter) == (at, at)
      check text.grown(at, Grain.Text) == (0, text.len)
    check "".grown(0, Grain.Text) == (0, 0)


  test "a mark by words asks the rule of fields, on each system":
    const text = "Point 12, a ∧ b  end"
    for at in 0..text.len:
      if at < text.len and (uint8(text[at]) and 0xC0'u8) == 0x80'u8: continue  # Inside letter.
      for as_windows in [false, true]:
        check text.grown(at, Grain.Word, as_windows) == text.pieceAround(at, as_windows)
    check "".grown(0, Grain.Word) == (0, 0)


  test "a word is found in a text longer than a field holds, and no letter is cut":
    let
      text = "∧".repeat(50) & " word " & "∧".repeat(50)
      start = text.find("word")
      # Give one word longer than that, whose one plain letter brings cut inside each past it.
      long = "é".repeat(40) & "a" & "é".repeat(40)
    for at in start ..< start + 4: check text.grown(at, Grain.Word) == (start, start + 4)
    for at in 0..<long.len:
      if (uint8(long[at]) and 0xC0'u8) == 0x80'u8: continue
      let (first, last) = long.grown(at, Grain.Word)
      check validateUtf8(long[first..<last]) == -1
      check first == 0 or at - first >= BYTES_WORD
      check last == long.len or last - at >= BYTES_WORD


  test "marks run from the press to the pointer, whichever is read first":
    for a in PLACES:
      for b in PLACES:
        var marking: Marking
        marking.press([a, a], Grain.Letter)
        check not marking.isStanding
        marking.stretch([b, b])
        check marking.ends == (if a < b: [a, b] else: [b, a])
        check marking.isStanding == (a != b)
        marking.stretch([a, a])  # Pointer that comes back leaves nothing marked.
        check not marking.isStanding


  test "what the press took stays marked, as a word does while the drag goes back over it":
    let text = TEXTS[3]
    var marking: Marking
    marking.press([text.letter(1), text.letter(2)], Grain.Word)
    check marking.grain == Grain.Word
    check marking.isStanding
    marking.stretch([TEXTS[1].letter(0), TEXTS[1].letter(3)])
    check marking.ends == [TEXTS[1].letter(0), text.letter(2)]
    marking.stretch([TEXTS[5].letter(1), TEXTS[5].letter(2)])
    check marking.ends == [text.letter(1), TEXTS[5].letter(2)]


  test "a press with shift stretches marks, keeps their grain, and begins them where none are":
    let (a, b, c) = (PLACES[5], PLACES[20], PLACES[2])
    var marking: Marking
    marking.press([a, a], Grain.Word, is_stretching = true)
    check marking.grain == Grain.Word
    check marking.ends == [a, a]
    marking.press([b, b], Grain.Letter, is_stretching = true)
    check marking.grain == Grain.Word
    check marking.ends == [a, b]
    marking.press([c, c], Grain.Letter, is_stretching = true)
    check marking.ends == [c, a]
    marking.press([b, b], Grain.Letter)
    check marking.ends == [b, b]
    marking.drop()
    check not marking.isStanding


  test "each text gives the letters that stand between both ends, and no other":
    for i, a in PLACES:
      for b in PLACES[i..^1]:
        let letters_marked = marked([a, b])
        for index, text in TEXTS:
          for at in 0..<LETTERS_TEXT:
            # Letter stands between place before it and place after it.
            let is_between = not (text.letter(at) < a) and not (b < text.letter(at + 1))
            check letters_marked[index * LETTERS_TEXT + at] == is_between


  test "a text that grew shorter under its marks gives what it still holds":
    let (text, ends) = (TEXTS[0], [TEXTS[0].letter(1), TEXTS[0].letter(3)])
    check ends.within(text, 2) == (1, 2)
    check ends.within(text, 0) == (0, 0)


  test "marks follow the rows of their objects, and go once the list lost one":
    let (above, below) = (TEXTS[2].letter(1), TEXTS[4].letter(2))  # Rows 0 and 1, of 9 and 8.
    var marking: Marking
    marking.press([above, above], Grain.Letter)
    marking.stretch([below, below])
    check marking.rows.toSeq.mapIt(it.handle) == @[9, 8]  # Each row is looked for once.
    marking.follow(9, 1)
    marking.follow(8, 2)
    check marking.ends.mapIt(it.row) == @[1, 2]
    marking.follow(7, 0)  # Row of object that holds no end moves nothing.
    check marking.ends.mapIt(it.row) == @[1, 2]
    marking.follow(8, 0)  # Rows that change places turn marks around.
    check marking.ends.mapIt(it.handle) == @[8, 9]
    marking.follow(8, -1)
    check not marking.isStanding
    check marking.rows.toSeq.len == 0  # Nothing is left to follow.


  test "marks outside rows name no object":
    var marking: Marking
    marking.press([TEXTS[0], TEXTS[0]], Grain.Letter)
    marking.stretch([TEXTS[1], TEXTS[1]])
    check marking.rows.toSeq.len == 0


  test "marks that leave the list name the row alone, from either end":
    for (first, last) in [(TEXTS[2], TEXTS[6]), (TEXTS[6], TEXTS[2])]:
      var marking: Marking
      marking.press([first, first], Grain.Letter)
      marking.stretch([last, last])
      check marking.rows.toSeq == @[TEXTS[2]]


  test "marks in one row name its object once":
    var marking: Marking
    marking.press([TEXTS[2], TEXTS[2]], Grain.Letter)
    check marking.rows.toSeq == @[TEXTS[2]]
    marking.stretch([TEXTS[3], TEXTS[3]])
    check marking.rows.toSeq == @[TEXTS[2]]


  test "a row that heads the list has a name that no object and no other such row has":
    var named: seq[int]
    for head in Head:
      check head.toHandle < HANDLE_NONE
      check head.toHandle notin named
      named.add head.toHandle


  test "marks go with the part that one of their ends stands in":
    for first in TEXTS:
      for last in TEXTS:
        for part in 0..3:
          var marking: Marking
          marking.press([first, first.letter(1)], Grain.Word)
          marking.stretch([last, last.letter(1)])
          marking.leave(part)
          check marking.isStanding == (part notin [first.part, last.part])


  test "a mark of everything stays as a part counts its texts anew":
    for part in 0..3:
      var marking: Marking
      marking.takeAll()
      marking.leave(part)
      check marking.ends.marked.allIt(it)


  test "a text of blanks alone counts as none":
    for text in ["", " ", "   "]: check text.isBlank
    for text in ["a", " a", "a ", "∧", "\u00A0"]: check not text.isBlank


  test "a place inside a letter goes back to its first byte, and each other one stays":
    const text = "a∧𝐦é z"
    var at = 0
    for rune in text.runes:
      for inside in 0..<rune.size: check text.toLetter(at + inside) == at
      at += rune.size
    check text.toLetter(at) == text.len
    check "".toLetter(0) == 0


  test "units of the page count each letter as UTF-16 writes it":
    const text = "a∧𝐦é\u0301 z"
    let units = text.toUnits
    check units.len == text.len + 1
    var (at, count) = (0, 0)
    for rune in text.runes:
      for inside in 0..<rune.size: check units[at+inside] == count
      at += rune.size
      count += (if int32(rune) > 0xFFFF: 2 else: 1)
    check units[^1] == count
    check "".toUnits == @[0]


  test "each unit of the page finds its letter, and one past the end finds the end":
    const text = "a∧𝐦é\u0301 z"
    let units = text.toUnits
    for unit in 0..units[^1]:
      let at = text.toByte(unit)
      check text.toLetter(at) == at
      check units[at] == unit or (units[at] == unit - 1 and text.runeLenAt(at) == 4)
    for past in 1..3: check text.toByte(units[^1] + past) == text.len  # Text grew shorter.
    check "".toByte(4) == 0


  test "a mark of everything takes each letter, in parts that open later too":
    var marking: Marking
    marking.takeAll()
    check marking.isStanding
    check marking.ends.marked.allIt(it)
    check marking.rows.toSeq.len == 0  # No row that leaves list takes marks with it.
    let later = Place(part: 99, handle: HANDLE_NONE, row: -1)
    check marking.ends.within(later, LETTERS_TEXT) == (0, LETTERS_TEXT)
    marking.press([PLACES[7], PLACES[7]], Grain.Letter, is_stretching = true)
    check marking.ends.marked == marked([PLACES[0], PLACES[7]])  # Shift moves later end.


  test "a drag at the edge of a panel, or past it, scrolls by its way past the belt":
    let (top, height, frame) = (100.0, 400.0, 1.0 / 60.0)
    var marking: Marking
    marking.press([PLACES[3], PLACES[3]], Grain.Letter)
    check marking.scrolled(510.0, top, height, frame) == 0  # Press alone scrolls nothing.
    marking.stretch([PLACES[5], PLACES[5]])
    # Pointer, then pixels of one frame that Chromium 161 gave, less one it adds at foot.
    for (y, pixels) in [
      (480.0, 0), (490.0, 10), (498.0, 18), (510.0, 30), (550.0, 70), (650.0, 170),
      (300.0, 0), (120.0, 0), (110.0, -10), (102.0, -18), (90.0, -30),
    ]:
      check marking.scrolled(y, top, height, frame) == pixels


  test "a scroll goes as far in one second at each rate of frames, and stands after a stall":
    for rate in [24, 60, 75, 120, 160, 240]:
      var (marking, pixels) = (default(Marking), 0)
      marking.press([PLACES[3], PLACES[3]], Grain.Letter)
      marking.stretch([PLACES[5], PLACES[5]])
      for _ in 0..<rate: pixels += marking.scrolled(481.0, 100.0, 400.0, 1.0 / float(rate))
      check abs(pixels - 60) <= 1
      check marking.scrolled(481.0, 100.0, 400.0, 30.0) <= 7


  test "a part of a pixel that a scroll still owes goes once the drag leaves the edge":
    var marking: Marking
    marking.press([PLACES[3], PLACES[3]], Grain.Letter)
    marking.stretch([PLACES[5], PLACES[5]])
    let frame = 1.0 / 60.0
    check marking.scrolled(480.5, 100.0, 400.0, frame) == 0
    check marking.scrolled(300.0, 100.0, 400.0, frame) == 0
    check marking.scrolled(480.5, 100.0, 400.0, frame) == 0
    check marking.scrolled(480.5, 100.0, 400.0, frame) == 1  # Two halves without leaving.


  test "a panel too low for two belts still scrolls either way":
    var marking: Marking
    marking.press([PLACES[3], PLACES[3]], Grain.Letter)
    marking.stretch([PLACES[5], PLACES[5]])
    check marking.scrolled(100.0, 100.0, 20.0, 1.0 / 60.0) < 0
    check marking.scrolled(110.0, 100.0, 20.0, 1.0 / 60.0) == 0
    check marking.scrolled(120.0, 100.0, 20.0, 1.0 / 60.0) > 0


  test "a copy holds each marked text once in order of reading, from any order of giving":
    var texts: seq[Copied]
    for index, text in TEXTS:
      let line = LINE.moved(0.0, 40.0 * float(index))
      texts.add Copied(place: text, text: $index & "∧", first: line, last: line)
    let
      whole = [PLACES[0], TEXTS[^1].letter(9)]
      expected = (0..<TEXTS.len).mapIt($it & "∧").join("\n")
    check whole.copied(texts) == expected
    check whole.copied(texts.reversed) == expected
    check [TEXTS[2].letter(1), TEXTS[4].letter(1)].copied(texts) == "∧\n3∧\n4"
    check [TEXTS[2].letter(1), TEXTS[2].letter(1)].copied(texts) == ""


  test "a text that changed under its marks is copied by whole letters":
    for (first, last) in [(1, 4), (2, 5), (3, 9), (4, 4)]:
      let
        ends = [TEXTS[2].letter(first), TEXTS[2].letter(last)]
        copied = ends.copied([Copied(place: TEXTS[2], text: "a∧𝐦")])
      check validateUtf8(copied) == -1
      check copied == (case first
        of 1: "∧"
        of 2: "∧"
        of 3: "∧𝐦"
        else: "")


  test "a text out of view is copied on a line of its own":
    let
      name = Copied(place: TEXTS[2], text: "name", first: LINE, last: LINE)
      beside = Copied(place: TEXTS[3], text: "beside", first: LINE, last: LINE)
      hidden = Copied(place: TEXTS[4], text: "hidden")
      above = LINE.moved(0.0, -LINE.top - 1.0)  # Line that top of window cuts.
      cut = Copied(place: TEXTS[5], text: "cut", first: above, last: above)
    check [PLACES[0], PLACES[^1]].copied([name, beside, hidden, cut]) ==
      "name\tbeside\nhidden\ncut"


  test "two texts of one row are copied with a tab between, and others on lines of their own":
    for apart in [0.0, 1.0, LINE.height - 1.0, -LINE.height + 1.0]:
      check LINE.joint(LINE.moved(50.0, apart)) == "\t"
    for apart in [LINE.height, LINE.height + 20.0, -LINE.height]:
      check LINE.joint(LINE.moved(50.0, apart)) == "\n"
