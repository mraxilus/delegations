## Mark text that stands outside fields: where mark ends, how far it grows, and what it copies.
##
## Browser marks any text of page, and window has to be told how, so both front-ends ask here.
##   Page then shows marks by browser's own, and copies what this module joins.
##   Rejected: rule of browser alone, which window would follow. Over heading or beside panel it
##     jumps to first text of page, so drag that leaves panel marks everything above it.
##   Cost: page starts and stretches each mark itself, where browser did it for nothing.
## Pointer that stands on no text takes line nearest in height, then nearest to its side.
##   So drag to right of value marks up to its end, and drag over button passes over it.
## Words of controls are none of these texts: copy then holds values and notes alone.
## Long list writes rows near view alone, and marks reach over others even so.
##   So each front-end gives their texts for copy, which then misses none.
##   Browser alone would copy what stands in page, and rows out of view do not.
##
## Pure, so tests hold it with no page; each front-end measures its own lines and letters.

{.experimental: "strictFuncs".}

import std/[algorithm, options]

import ./typing



#[ Types ]#

const
  BYTES_AROUND = BYTES_TYPED div 2 - 8
    ## Look for ends of word this far on each side; longer word is cut there.
  BELT_SCROLL = 20.0
    ## Scroll panel once drag stands this near to its edge, or past it.
    ##   Chromium does so, and moves by whole way past that line at each frame.
    ##     Read off Chromium 161 on 2027-01-01, at 15 places of pointer around both edges.
  PACE_SCROLL = 60.0  ## Take such way so many times in second, which is its rate of frames there.
  SECONDS_SCROLL_MOST = 0.1  ## Scroll no further for frame that took longer, as after stall.
  PART_BEFORE = -1  ## Rank before each part, for mark that reaches from start of all texts.
  PART_PAST = int(high(int32))  ## Rank past each part, for one that reaches to their end.
  HANDLE_NONE* = -1  ## Stand for object of text that is in no row of list.

type
  Head* {.pure.} = enum  ## Define rows that head list and name no object of scene.
    New,  ## Hold object that is being built.
    Empty,  ## Say that scene holds none.
    Unmatched,  ## Say that search found none.

  Grain* {.pure.} = enum  ## Define what mark grows by: count of presses that began it, less one.
    Letter,
    Word,
    Text,

  Line* = object  ## Define one line of text as it stands on screen.
    left*, top*, width*, height*: float

  Place* = object  ## Define place between two letters of text that stands in panels.
    part*: int  ## Rank part of panels that holds it, in order of reading.
    handle*: int  ## Name object of its row, since row moves as list changes.
    row*: int  ## Rank that row in list; -1 in no row, or where list no longer holds object.
    index*: int  ## Count texts of same part, or of same row, before it.
    at*: int  ## Count bytes of text before it.

  Ends* = array[2, Place]
    ## Define what is marked, by place that is read first and by last one.
    ##   Press and move take both within one text.

  Copied* = object  ## Define text that marks can take, as front-end gives it for copy.
    place*: Place  ## Name place before its first letter.
    text*: string
    first*, last*: Line  ## Say where its first and last line stand; zero where it is out of view.

  Marking* = object  ## Define what is marked, as it grows from what first press took.
    grain: Grain
    anchor, focus: Ends
    is_held: bool  ## Tell whether press took anything; all else means nothing until then.
    is_moved: bool  ## Tell whether drag took anything else since.
    rest: float  ## Hold part of pixel that scroll still owes.



#[ Places ]#

func toHandle*(head: Head): int = HANDLE_NONE - 1 - ord(head)
  ## Name row that heads list as its objects are named; no object of scene is below zero.


func isBlank*(text: openArray[char]): bool =
  ## Tell whether text shows nothing, as that of nameless object: page counts no such text.
  for letter in text:
    if letter != ' ': return false
  true


func toLetter*(text: openArray[char]; at: int): int =
  ## Bring place inside letter back to its first byte, as where text changed under mark.
  result = at
  while result in 1..<text.len and (uint8(text[result]) and 0xC0'u8) == 0x80'u8: dec result


func `<`*(a, b: Place): bool =
  ## Tell whether first place is read before second one.
  (a.part, a.row, a.index, a.at) < (b.part, b.row, b.index, b.at)


func past(value, low, high: float): float = max(max(low - value, value - high), 0.0)
  ## Measure how far value stands outside bounds; zero within them.


func nearest*(lines: openArray[Line]; x, y: float): int =
  ## Find line that pointer means: nearest in height, then nearest to its side; -1 of none.
  result = -1
  var least = (Inf, Inf)
  for index, line in lines:
    let apart = (
      y.past(line.top, line.top + line.height), x.past(line.left, line.left + line.width)
    )
    if apart < least: (result, least) = (index, apart)


func grown*(text: openArray[char]; at: int; grain: Grain; as_windows = false): (int, int) =
  ## Find first and last byte of what mark takes at once around place, by its grain.
  case grain
  of Grain.Letter: (at, at)
  of Grain.Text: (0, text.len)
  of Grain.Word:
    # Cut text to what rule of fields holds, between two letters.
    var (first, last) = (text.toLetter(max(at-BYTES_AROUND, 0)), min(at + BYTES_AROUND, text.len))
    while last < text.len and (uint8(text[last]) and 0xC0'u8) == 0x80'u8: inc last
    if first == last: return (at, at)
    let (before, after) = pieceAround(text.toOpenArray(first, last - 1), at - first, as_windows)
    (first + before, first + after)


func start*(place: Place): Place =
  ## Find place before first letter of same text.
  result = place
  result.at = 0


func isSame*(a, b: Place): bool =
  ## Tell whether two places stand in one text.
  (a.part, a.row, a.index) == (b.part, b.row, b.index)



#[ Marks ]#

func grain*(marking: Marking): Grain = marking.grain
  ## Tell what mark under way grows by.


func press*(marking: var Marking; ends: Ends; grain: Grain; is_stretching = false) =
  ## Begin mark with what press took, or stretch one that stands up to it, as with shift.
  if not (is_stretching and marking.is_held):
    (marking.grain, marking.anchor, marking.is_held) = (grain, ends, true)
  (marking.focus, marking.is_moved, marking.rest) = (ends, false, 0.0)


func stretch*(marking: var Marking, ends: Ends) =
  ## Move other end of mark to what pointer took now.
  if ends != marking.focus: (marking.focus, marking.is_moved) = (ends, true)


func takeAll*(marking: var Marking) =
  ## Mark each text of panels, and with it rows that list writes only once they come near view.
  let
    first = Place(part: PART_BEFORE, handle: HANDLE_NONE, row: -1)
    last = Place(part: PART_PAST, handle: HANDLE_NONE, row: -1)
  marking.press([first, first], Grain.Letter)
  marking.stretch([last, last])


func drop*(marking: var Marking) = marking = Marking()
  ## Mark nothing.


func ends*(marking: Marking): Ends =
  ## Read what is marked: from first place that either end took to last one.
  let (anchor, focus) = (marking.anchor, marking.focus)
  [
    if focus[0] < anchor[0]: focus[0] else: anchor[0],
    if anchor[1] < focus[1]: focus[1] else: anchor[1],
  ]


func isStanding*(marking: Marking): bool =
  ## Tell whether anything is marked.
  if not marking.is_held: return false  # Asked each time list is drawn: page copies each place.
  let ends = marking.ends
  ends[0] < ends[1]


func within*(ends: Ends; text: Place; length: int): (int, int) =
  ## Find first and last byte that marks take of text; same twice where they take none.
  ##   `text` is place of its first letter.
  let
    first = if text.isSame(ends[0]): min(ends[0].at, length) elif text < ends[0]: length else: 0
    last = if text.isSame(ends[1]): min(ends[1].at, length) elif text < ends[1]: length else: 0
  (first, max(first, last))


func scrolled*(marking: var Marking; y, top, height, seconds: float): int =
  ## Say how many pixels panel goes on by in this frame, while drag stands at its edge or past it.
  ##   Press that has not moved scrolls nothing.
  if not marking.is_moved: return
  let
    belt = min(BELT_SCROLL, 0.5 * height)
    past = y - clamp(y, top + belt, top + height - belt)
  if past == 0.0:
    marking.rest = 0.0
    return
  marking.rest += past * PACE_SCROLL * min(seconds, SECONDS_SCROLL_MOST)
  result = int(marking.rest)
  marking.rest -= float(result)


iterator rows*(marking: Marking): Place =
  ## Yield place in each row that holds end of marks, and each such row once.
  let (anchor, focus) = (marking.anchor[0], marking.focus[0])
  if marking.is_held and anchor.handle != HANDLE_NONE: yield anchor
  if marking.is_held and focus.handle notin [HANDLE_NONE, anchor.handle]: yield focus


func follow*(marking: var Marking; handle, row: int) =
  ## Take rank that row of object has now; marks go once list no longer holds it.
  if row < 0:
    marking.drop()
    return
  for place in marking.anchor.mitems:
    if place.handle == handle: place.row = row
  for place in marking.focus.mitems:
    if place.handle == handle: place.row = row


func leave*(marking: var Marking, part: int) =
  ## Drop marks that end in part whose texts are counted anew, as where rows of it unfold.
  for ends in [marking.anchor, marking.focus]:
    for place in ends:
      if marking.is_held and place.part == part:
        marking.drop()
        return



#[ Letters of Page ]#

func toUnits*(text: string): seq[int] =
  ## Count units of UTF-16 before each byte of text, and before its end.
  ##   Page counts its letters so. Byte inside letter counts as first one of it does.
  var units = 0
  for letter in text:
    let code = uint8(letter)
    if (code and 0xC0'u8) == 0x80'u8:
      result.add result[^1]
      continue
    result.add units
    units += (if code >= 0xF0'u8: 2 else: 1)
  result.add units


func toByte*(text: string, unit: int): int =
  ## Count bytes before letter that unit of UTF-16 belongs to; all of text from its end on.
  var least = -1
  for at, count in text.toUnits:
    if count > unit: break
    if count > least: (result, least) = (at, count)



#[ Copies ]#

func joint*(before, after: Line): string =
  ## Say what stands between two texts that are copied: tab in one row, else new line.
  ##   So name and figure of reading land in two cells of sheet.
  ##   Takes last line of first text, and first line of second one.
  ##   Text out of view has no line, and each text of list is on line of its own.
  if before.height <= 0.0 or after.height <= 0.0: "\n"
  elif after.top < before.top + before.height and before.top < after.top + after.height: "\t"
  else: "\n"


func copied*(ends: Ends, texts: openArray[Copied]): string =
  ## Join what marks take of texts, in order of reading, whatever order they come in.
  ##   Text that changed under its marks gives whole letters even so.
  func isRead(a, b: Copied): int =
    if a.place < b.place: -1 elif b.place < a.place: 1 else: 0
  var line_before = none(Line)
  for text in texts.sorted(isRead):
    let
      (start, stop) = ends.within(text.place, text.text.len)
      (first, last) = (text.text.toLetter(start), text.text.toLetter(stop))
    if first == last: continue
    if line_before.isSome: result.add joint(line_before.get, text.first)
    result.add text.text[first..<last]
    line_before = some(text.last)
