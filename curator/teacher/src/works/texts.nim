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

import ./[faults, hoards, stages]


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

  Search* = object  ## Define what one search holds from its first text to its last.
    query: string  ## Hold folded query.
    taken: seq[string]  ## Hold texts of walk by value (`Fault.Copied`); empty else.
    listed: seq[int]  ## Hold places in list that grows from empty (`Fault.Grown`); empty else.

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



#[ Faults of Test ]#

func toLetters(text: string): Letters {.noinline.} =
  ## Give folded letters of text in storage that starts as zeros (`Fault.Filled`).
  for i in 0..<min(text.len, LETTERS_MAX): result[i] = text[i].toLowerAscii

func folded(letter: char): char {.noinline.} = letter.toLowerAscii
  ## Fold letter through call that compiler may not put inline (`Fault.Called`).


func isInFaulted(query, text: string; faults: Faults): bool =
  ## Tell whether text holds folded query, with each fault of set, i.e. as `isIn` does.
  ##   Each fault reads what one before it gave, so faults compound.
  let
    is_called = Fault.Called in faults
    is_filled = Fault.Filled in faults
    is_built = Fault.Built in faults
    built = (if is_built: text.toLowerAscii else: "")  # New storage for each text.
  var letters {.noinit.}: Letters
  if is_filled: letters = (if is_built: built.toLetters else: text.toLetters)

  template letter(at: int): char =
    ## Read letter at place, from storage of last fault that holds text.
    if is_filled: letters[at] elif is_built: built[at] else: text[at]

  for at in 0 .. text.len - query.len:
    var is_here = true
    for i in 0..<query.len:
      let small = (if is_called: letter(at + i).folded else: letter(at + i).toLowerAscii)
      if small != query[i]:
        is_here = false
        break
    if is_here: return true

func countSlots*(work: Texts, faults: Faults): int =
  ## Count slots that search walks: live ones, or all (`Fault.Overrun`).
  if Fault.Overrun in faults: work.slots.len else: work.bound


func slotsTaken(work: Texts, faults: Faults): seq[string] =
  ## Return each text that search walks by value (`Fault.Copied`), so copy grows with walk.
  work.slots[0..<work.countSlots(faults)]



#[ Frame ]#

func take(work: var Texts, place: int) =
  ## Count text found at place, and list it where list has room.
  inc work.found
  if work.rows.len < ROWS_MAX: work.rows.add place


func markChosen(work: var Texts): int =
  ## Mark each live text that person chose, and count steps.
  for place in 0..<work.bound: work.are_chosen[place] = false
  for place in work.chosen: work.are_chosen[place] = true
  work.bound + work.chosen.len


func open*(work: var Texts, search: var Search, faults: Faults): int =
  ## Start search anew: drop what last one found, and fold query, which is one step.
  ##   Marks of chosen texts stand already, and `Fault.Unchanged` sets each one again.
  work.found = 0
  work.found_chosen = 0
  work.rows.setLen(0)
  search.query = work.query.toLowerAscii
  if Fault.Copied in faults: search.taken = work.slotsTaken(faults)
  result = 1
  if Fault.Unchanged in faults: result += work.markChosen


func walk(work: var Texts, query: string): int =
  ## Find live texts that hold query, and count texts tested as steps.
  ##   Hot path: linear in letters of live texts, and allocates nothing.
  for place in 0..<work.bound:
    if not query.isIn(work.slots[place]): continue
    work.take(place)
    if work.are_chosen[place]: inc work.found_chosen
  work.bound


func walkFaulted*(work: var Texts; search: var Search; first, last: int; faults: Faults): int =
  ## Find texts from first place to last, in one walk that holds each fault of set; count steps.
  ##   Each text meets each fault, so faults compound.
  ##   Text past live ones is tested, and found by nobody (`Fault.Overrun`).
  let
    is_grown = Fault.Grown in faults
    is_repeated = Fault.Repeated in faults
    is_searched = Fault.Searched in faults
  if is_grown:
    for place in first..last: search.listed.add place
  for i in first..last:

    template isFound(text: string): bool =
      ## Test text in place, since expression that picks one of two lists would copy it.
      if is_repeated: work.query.toLowerAscii.isInFaulted(text, faults)
      else: search.query.isInFaulted(text, faults)

    let place = (if is_grown: search.listed[i] else: i)
    var is_chosen = work.are_chosen[place]
    if is_searched:
      let at = work.chosen.find(place)  # Whole list of chosen texts for each text.
      is_chosen = at >= 0
      result += (if is_chosen: at + 1 else: work.chosen.len)
    let is_here = (if Fault.Copied in faults: search.taken[place].isFound
        else: work.slots[place].isFound)
    if not is_here or place >= work.bound: continue
    work.take(place)
    if is_chosen: inc work.found_chosen
  result += (last - first + 1) * (1 + ord(is_grown) + ord(is_repeated))


func search*(work: var Texts, faults: Faults): int =
  ## Find live texts that hold query, and count steps: texts tested, and answers derived.
  ##   Hot path: linear in letters of live texts, and allocates one folded query when lean.
  var search: Search
  result = work.open(search, faults)
  result += (if faults * (FAULTS_ITEM + {Fault.Searched}) == {}: work.walk(search.query)
      else: work.walkFaulted(search, 0, work.countSlots(faults) - 1, faults))


template searchStaged*(work: var Texts; faults: Faults; timed: untyped) =
  ## Search in one stage, or in stage for each text (`Fault.Clocked`).
  if Fault.Clocked in faults:
    var search: Search
    timed(Stage.Compute, work.open(search, faults))
    for place in 0..<work.countSlots(faults):
      timed(Stage.Compute, work.walkFaulted(search, place, place, faults))
  else: timed(Stage.Compute, work.search(faults))


func countLetters*(work: var Texts): int =
  ## Count each letter in live texts, for nobody (`Fault.Unread`), and count steps of it.
  for letter in 'a'..'z': work.letters[letter] = 0
  for place in 0..<work.bound:
    result += work.slots[place].len
    for letter in work.slots[place]:
      let small = letter.toLowerAscii
      if small in 'a'..'z': inc work.letters[small]


func keep*(work: var Texts): int = work.hoard.keep(work.slots)
  ## Keep list of texts (`Fault.Hoarded`); copy is no step.

func forget*(work: var Texts, faults: Faults) =
  ## Drop past lists, where no fault keeps them (`Fault.Hoarded`).
  if Fault.Hoarded notin faults: work.hoard.drop


template drawStaged*(work: var Texts; queries: openArray[string]; faults: Faults; timed: untyped) =
  ## Draw next frame, after queries that person typed since, of which last one stands.
  ##   Each stage runs through `timed`, which takes its name and count of its steps.
  work.forget(faults)
  if Fault.Hoarded in faults: timed(Stage.Keep, work.keep)
  for i, query in queries:
    work.query = query
    if Fault.Bursting in faults and i < queries.high: work.searchStaged(faults, timed)
  work.searchStaged(faults, timed)
  if Fault.Unread in faults: timed(Stage.Census, work.countLetters)


func draw*(work: var Texts, queries: openArray[string], faults: Faults) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  work.drawStaged(queries, faults, untimed)


func initTexts*(live: CountTexts = TEXTS_LIVE): Texts =
  ## Make so many live texts, some of them chosen, before first frame.
  ##   Chosen ones grow with texts, so walk over them for each text grows as square of count.
  let slots = SLOTS_TEXT * live
  result.bound = live
  result.are_chosen = newSeq[bool](slots)
  for i in 0..<slots:
    result.slots.add COLOURS[i mod COLOURS.len] & " " &
        STITCHES[i div COLOURS.len mod STITCHES.len] & " " & align($i, 5, '0')
  for i in 0 ..< live div TEXTS_CHOSEN: result.chosen.add i * STEP_CHOSEN
  discard result.markChosen
