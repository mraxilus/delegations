## Search list of 20,000 short texts, as program in terminal does.
##   Person types query letter by letter, and program lists texts that hold it.
##     So act is one typed letter, and only last query of frame has result that anybody reads.
##   Texts are strings on heap, and stand in one list that grows once, as program makes it.
##     Article IV.6 asks for arena here, and STYLE.md §4 lets tool that shell runs once keep `seq`.
##     Reason: list of strings is what such program copies, and copy of it is fault to show.
##     Cost: each text takes allocation of its own, before first frame.
##   Search reads letters in place, with case ignored.
##     So lean frame allocates its folded query alone.
##     Letters are ASCII alone, since program makes its texts from its own words.

{.experimental: "strictFuncs".}

import std/strutils

import ./[forms, hoards, stages]


const  #  Fix texts, their words, and what list shows.
  TEXTS_LIVE* = 20_000  ## Count texts that program searches, where caller names no count.
  SLOTS_TEXT = 3  ## Count slots of list for each live text, live ones first.
  ROWS_MAX* = 8  ## Bound texts found that program shows.
  TEXTS_CHOSEN* = 100  ## Count texts for each one that person chose, which list marks.
  STEP_CHOSEN = 97
    ## Count texts from one chosen text to next, so each first word has some from 2,000 texts on.
  LETTERS_MAX = 64  ## Bound letters of one text.
  COLOURS = ["Amber", "Ash", "Brass", "Cobalt", "Coral", "Flax", "Indigo", "Jade", "Linen",
      "Madder", "Ochre", "Plum", "Rose", "Rust", "Sable", "Teal", "Umber", "Violet", "Water",
      "Woad"]
    ## Hold first word of text.
  STITCHES = ["braid", "chain", "cloth", "crown", "fan", "ground", "half", "knot", "leaf", "net",
      "picot", "plait", "point", "ring", "rose", "spider", "star", "tally", "twist", "whole"]
    ## Hold second word of text.

type  #  Define search and its parts.
  CountTexts* = range[TEXTS_CHOSEN .. 99_999 div SLOTS_TEXT]
    ## Define counts of live texts, from first that leaves one text to choose.
    ##   Last one keeps number of last slot at five digits, as each text shows it.

  Texts* = object  ## Define state of search.
    slots: seq[string]
    bound*: int  ## Mark live extent of texts, where every lean walk stops.
    chosen: seq[int]  ## Hold places of texts that person chose.
    are_chosen: seq[bool]  ## Tell for each slot whether person chose it.
    query*: string
    found*: int  ## Count live texts that hold query.
    found_chosen*: int  ## Count those that person chose.
    rows*: seq[int]  ## Hold places of first texts found.
    letters: array['a'..'z', int]  ## Count each letter in live texts, which nobody reads.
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


func search*(work: var Texts, form: Form): int =
  ## Find live texts that hold query, and count steps: texts tested, and answers derived.
  ##   Hot path: linear in letters of live texts, and allocates one folded query when lean.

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
  result = 1 + work.bound
  case form
  of Form.Copied:
    let slots = work.slotsTaken
    walk(work.bound, place, query.isIn(slots[place]))
  of Form.Built: walk(work.bound, place, query.isInBuilt(work.slots[place]))
  of Form.Filled: walk(work.bound, place, query.isInFilled(work.slots[place]))
  of Form.Called: walk(work.bound, place, query.isInCalled(work.slots[place]))
  of Form.Overrun:
    for place in 0..<work.slots.len:  # Slots past bound are searched for nobody.
      if query.isIn(work.slots[place]) and place < work.bound:
        work.take(place)
        if work.are_chosen[place]: inc work.found_chosen
    result = 1 + work.slots.len
  of Form.Repeated:
    walk(work.bound, place, work.query.toLowerAscii.isIn(work.slots[place]))
    result += work.bound
  of Form.Searched:
    for place in 0..<work.bound:
      let
        at = work.chosen.find(place)  # Whole list of chosen texts for each text.
        is_chosen = at >= 0
      result += (if is_chosen: at + 1 else: work.chosen.len)
      if query.isIn(work.slots[place]):
        work.take(place)
        if is_chosen: inc work.found_chosen
  of Form.Lean, Form.Unread, Form.Bursting, Form.Hoarded, Form.LaidOut, Form.Rebuilt,
      Form.Blurred, Form.ReadBack:
    walk(work.bound, place, query.isIn(work.slots[place]))


func countLetters*(work: var Texts): int =
  ## Count each letter in live texts, for nobody (`Form.Unread`), and count steps of it.
  for letter in 'a'..'z': work.letters[letter] = 0
  for place in 0..<work.bound:
    result += work.slots[place].len
    for letter in work.slots[place]:
      let small = letter.toLowerAscii
      if small in 'a'..'z': inc work.letters[small]


func keep*(work: var Texts): int = work.hoard.keep(work.slots)
  ## Keep list of texts (`Form.Hoarded`); copy is no step.

func forget*(work: var Texts, form: Form) =
  ## Drop past lists that no form but `Form.Hoarded` keeps.
  if form != Form.Hoarded: work.hoard.drop


template drawStaged*(work: var Texts; queries: openArray[string]; form: Form; timed: untyped) =
  ## Draw next frame, after queries that person typed since, of which last one stands.
  ##   Each stage runs through `timed`, which takes its name and count of its steps.
  work.forget(form)
  if form == Form.Hoarded: timed(Stage.Keep, work.keep)
  for i, query in queries:
    work.query = query
    if form == Form.Bursting and i < queries.high: timed(Stage.Compute, work.search(form))
  timed(Stage.Compute, work.search(form))
  if form == Form.Unread: timed(Stage.Census, work.countLetters)


func draw*(work: var Texts, queries: openArray[string], form: Form) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  work.drawStaged(queries, form, untimed)


func initTexts*(live: CountTexts = TEXTS_LIVE): Texts =
  ## Make so many live texts, some of them chosen, before first frame.
  ##   Chosen ones grow with texts, so walk over them for each text grows as square of count.
  let slots = SLOTS_TEXT * live
  result.bound = live
  result.are_chosen = newSeq[bool](slots)
  for i in 0..<slots:
    result.slots.add COLOURS[i mod COLOURS.len] & " " &
        STITCHES[i div COLOURS.len mod STITCHES.len] & " " & align($i, 5, '0')
  for i in 0 ..< live div TEXTS_CHOSEN:
    result.chosen.add i * STEP_CHOSEN
    result.are_chosen[result.chosen[i]] = true
