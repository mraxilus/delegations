## Search list of 20,000 short texts, as program in terminal does.
##   Person types query letter by letter, and program lists texts that hold it.
##     So act is one typed letter, and only last query of frame has result that anybody reads.
##   Texts are strings on heap, and stand in one list that grows once, as program makes it.
##     Article IV.6 asks for arena here, and STYLE.md §4 lets tool that shell runs once keep `seq`.
##     Reason: list of strings is what such program copies, and copy of it is fault to show.
##     Cost: each text takes allocation of its own, before first frame.
##   Search reads letters in place, with case ignored, so lean frame allocates nothing.
##     Letters are ASCII alone, since program makes its texts from its own words.

{.experimental: "strictFuncs".}

import std/strutils

import ./[forms, hoards]


const  #  Fix texts, their words, and what list shows.
  TEXTS_LIVE* = 20_000  ## Count texts that program searches.
  TEXTS_MAX* = 3 * TEXTS_LIVE  ## Bound slots of list, live ones first.
  ROWS_MAX* = 8  ## Bound texts found that program shows.
  CHOSEN_MAX* = 200  ## Count texts that person chose, which list marks.
  STEP_CHOSEN = 97  ## Count texts from one chosen text to next, so each word has some.
  LETTERS_MAX = 64  ## Bound letters of one text.
  COLOURS = ["Amber", "Ash", "Brass", "Cobalt", "Coral", "Flax", "Indigo", "Jade", "Linen",
      "Madder", "Ochre", "Plum", "Rose", "Rust", "Sable", "Teal", "Umber", "Violet", "Water",
      "Woad"]
    ## Hold first word of text.
  STITCHES = ["braid", "chain", "cloth", "crown", "fan", "ground", "half", "knot", "leaf", "net",
      "picot", "plait", "point", "ring", "rose", "spider", "star", "tally", "twist", "whole"]
    ## Hold second word of text.

type  #  Define search and its parts.
  Texts* = object  ## Define state of search.
    slots: seq[string]
    bound*: int  ## Mark live extent of texts, where every lean walk stops.
    chosen: seq[int]  ## Hold places of texts that person chose.
    are_chosen: seq[bool]  ## Tell for each slot whether person chose it.
    query*: string
    found*: int  ## Count live texts that hold query.
    found_chosen*: int  ## Count those that person chose.
    rows*: seq[int]  ## Hold places of first texts found.
    letters*: array['a'..'z', int]  ## Count each letter in live texts, for reader of census alone.
    hoard: Hoard[seq[string]]

  Letters = array[LETTERS_MAX, char]  ## Define letters of one text, whose rest is zero.

func text*(work: Texts, place: int): lent string = work.slots[place]
  ## Read text at place.



#[ Test ]#

func isAt(text, query: string; at: int): bool {.inline.} =
  ## Tell whether text holds folded query at place, with case of text ignored.
  for i in 0..<query.len:
    if text[at+i].toLowerAscii != query[i]: return false
  true


func isIn*(query, text: string): bool =
  ## Tell whether text holds folded query, with case of text ignored.
  ##   Hot path: runs once for each live text, and allocates nothing.
  for at in 0 .. text.len - query.len:
    if text.isAt(query, at): return true



#[ Forms of Test ]#

func isInBuilt(query, text: string): bool = query in text.toLowerAscii
  ## Test text through folded copy of it, new for each text (`Form.Built`).


func toLetters(text: string): Letters {.noinline.} =
  ## Give folded letters of text in storage that starts as zeros (`Form.Filled`).
  for i in 0..<min(text.len, LETTERS_MAX): result[i] = text[i].toLowerAscii


func isInFilled(query, text: string): bool =
  ## Test text through its folded letters (`Form.Filled`).
  let letters = text.toLetters
  for at in 0 .. text.len - query.len:
    var is_here = true
    for i in 0..<query.len:
      if letters[at+i] != query[i]:
        is_here = false
        break
    if is_here: return true

func folded(letter: char): char {.noinline.} = letter.toLowerAscii
  ## Fold letter through call that compiler may not put inline (`Form.Called`).


func isInCalled(query, text: string): bool =
  ## Test text, where each letter takes call (`Form.Called`).
  for at in 0 .. text.len - query.len:
    var is_here = true
    for i in 0..<query.len:
      if text[at+i].folded != query[i]:
        is_here = false
        break
    if is_here: return true

func slotsTaken(work: Texts): seq[string] = work.slots
  ## Return whole list of texts by value (`Form.Copied`).



#[ Frame ]#

func take(work: var Texts, place: int) =
  ## Count text found at place, and list it where list has room.
  inc work.found
  if work.rows.len < ROWS_MAX: work.rows.add place


func search(work: var Texts, form: Form) =
  ## Find live texts that hold query.
  ##   Hot path: linear in letters of live texts, and allocates nothing when lean.

  template walk(bound: int; place, test: untyped) =
    ## Take each place below bound whose test holds.
    for place in 0..<bound:
      if test:
        work.take(place)
        if work.are_chosen[place]: inc work.found_chosen

  work.found = 0
  work.found_chosen = 0
  work.rows.setLen(0)
  let query = work.query.toLowerAscii
  case form
  of Form.Copied:
    let slots = work.slotsTaken
    walk(work.bound, place, query.isIn(slots[place]))
  of Form.Built: walk(work.bound, place, query.isInBuilt(work.slots[place]))
  of Form.Filled: walk(work.bound, place, query.isInFilled(work.slots[place]))
  of Form.Called: walk(work.bound, place, query.isInCalled(work.slots[place]))
  of Form.Overrun:
    for place in 0..<TEXTS_MAX:  # Slots past bound are searched for nobody.
      if query.isIn(work.slots[place]) and place < work.bound:
        work.take(place)
        if work.are_chosen[place]: inc work.found_chosen
  of Form.Repeated: walk(work.bound, place, work.query.toLowerAscii.isIn(work.slots[place]))
  of Form.Searched:
    for place in 0..<work.bound:
      let is_chosen = place in work.chosen  # Whole list of chosen texts for each text.
      if query.isIn(work.slots[place]):
        work.take(place)
        if is_chosen: inc work.found_chosen
  of Form.Lean, Form.Unread, Form.Bursting, Form.Hoarded, Form.LaidOut, Form.Blurred,
      Form.ReadBack:
    walk(work.bound, place, query.isIn(work.slots[place]))


func countLetters*(work: var Texts) =
  ## Count each letter in live texts, for reader of census alone.
  for letter in 'a'..'z': work.letters[letter] = 0
  for place in 0..<work.bound:
    for letter in work.slots[place]:
      let small = letter.toLowerAscii
      if small in 'a'..'z': inc work.letters[small]


func draw*(work: var Texts, queries: openArray[string], form: Form, is_census_open: bool) =
  ## Draw next frame, after queries that person typed since, of which last one stands.
  if form == Form.Hoarded: work.hoard.keep(work.slots) else: work.hoard.drop
  for i, query in queries:
    work.query = query
    if form == Form.Bursting and i < queries.high: work.search(form)
  work.search(form)
  if is_census_open or form == Form.Unread: work.countLetters


func initTexts*(): Texts =
  ## Make texts, some of them chosen, before first frame.
  result.bound = TEXTS_LIVE
  result.are_chosen = newSeq[bool](TEXTS_MAX)
  for i in 0..<TEXTS_MAX:
    result.slots.add COLOURS[i mod COLOURS.len] & " " &
        STITCHES[i div COLOURS.len mod STITCHES.len] & " " & align($i, 5, '0')
  for i in 0..<CHOSEN_MAX:
    result.chosen.add i * STEP_CHOSEN
    result.are_chosen[result.chosen[i]] = true
