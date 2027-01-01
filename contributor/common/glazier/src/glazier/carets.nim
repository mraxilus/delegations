## Follow caret of text field and what it marks, as pointer, keys and clipboard act on them.
##   Internal of glazier: `controls.nim` keeps acts of person, and `fields.nim` has them answered.
##   Rules alone: nothing here opens window, lays out letters or reads clipboard.
##     `fields.nim` says where letters stand, and what clipboard holds.
##   Authority is Chromium 159 on Linux, whose page suite compares act by act.
##     Each rule was measured there on 2027-01-01, or read in its source where line says so.
##   Text that is longer than room of field slides under it, so caret shows.
##     Press slides nothing, and undo neither. Key that moves caret or changes text does.
##   Difference: press inside what is marked drops marks, where page lets person carry text away.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./typing


const  #  Fix when text slides under pointer that holds it.
  PIXELS_PULL = 20.0
    ## Slide text while pointer that marks stands so near to edge of room, or past it.
    ##   Deeper pointer slides faster: by one pixel more in each sixtieth of second.
  FRAMES_PULL = 60.0  ## Count slides in second.

type  #  Define acts of person on field, and what they leave.
  Act* {.pure.} = enum  ## Define what person does to field that has keyboard.
    Press,  # Button goes down, or finger taps.
    Drag,  # Pointer moves while that button is down.
    Lift,
    Stroke,
    Letters,
    MarkAll,
    Copy, Cut, Paste,
    PasteMarked,  # Put in what person marked last in any window, as middle button does on Linux.
    Undo, Redo,
    Enter,
    Escape,

  ActField* = object  ## Define one act, with what it brings.
    act*: Act
    x*: float  ## Hold where pointer stands across in window.
    count*: int  ## Count presses that came one right after other there, up to three.
    is_marking*: bool  ## Tell whether Shift was down, so marks go on from where they began.
    stroke*: Stroke
    letters*: array[BYTES_TYPED, char]  ## Hold what was typed, up to its first zero.

  Stop* = tuple[at: int, x: float]
    ## Define place between letters: byte that stands after it, and pixels from start of text.

  Grain {.pure.} = enum Letter, Word, Text  ## Define what pointer marks at once.

  Caret* = object  ## Define text of field that person works on, and how far it slid.
    typed*: Typed
    slide*: float  ## Hold how many pixels of text stand before room of field.
    stops: seq[Stop]  ## Hold each place for caret in text, in order; last one is its end.
    room: float  ## Hold width of what shows.
    is_stale: bool  ## Tell whether text changed since `stops` were laid out.
    is_revealing: bool  ## Tell whether text slides to its caret then.
    is_held*: bool  ## Tell whether button that pressed field is still down.
    grain: Grain
    held: tuple[first, last: int]  ## Hold piece that press marked, from which drag goes on.



#[ Places ]#

func isStale*(caret: Caret): bool = caret.is_stale
  ## Tell whether text changed, so letters have to be laid out before next act.


func marked*(caret: Caret): tuple[first, last: int] =
  ## Read which bytes are marked; none where both are one.
  (min(caret.typed.start, caret.typed.caret), max(caret.typed.start, caret.typed.caret))


func xAt*(caret: Caret, at: int): float =
  ## Read how far place stands from start of text; letter that joins other one shares its place.
  for stop in caret.stops:
    if stop.at > at: break
    result = stop.x


func stopNear(caret: Caret, x: float): int =
  ## Find place for caret that is nearest to this one; text takes each side of it too.
  result = if caret.stops.len > 0: caret.stops[0].at else: 0
  for i in 1..<caret.stops.len:
    if x < 0.5 * (caret.stops[i-1].x + caret.stops[i].x): return
    result = caret.stops[i].at


func reveal(caret: var Caret) =
  ## Slide text so its caret shows, and so that it leaves no room behind its end.
  let
    width = if caret.stops.len > 0: caret.stops[^1].x else: 0.0
    x = caret.xAt(caret.typed.caret)
  if caret.slide > width - caret.room: caret.slide = max(0.0, round(width - caret.room))
  if x - caret.slide > caret.room: caret.slide = ceil(x - caret.room)
  elif x < caret.slide: caret.slide = round(x)
  else: return
  caret.slide = clamp(caret.slide, 0.0, max(0.0, floor(width - caret.room)))


func lay*(caret: var Caret, stops: openArray[Stop], room: float) =
  ## Take places of letters as they stand now, and width of field that shows them.
  caret.stops.setLen(0)
  for stop in stops: caret.stops.add stop
  caret.room = room
  caret.is_stale = false
  if caret.is_revealing: caret.reveal
  # Keep text at its end, where it got shorter or its field got wider.
  let width = if caret.stops.len > 0: caret.stops[^1].x else: 0.0
  if caret.slide > max(0.0, width - room): caret.slide = max(0.0, round(width - room))
  caret.is_revealing = false



#[ Pointer ]#

func follow(caret: var Caret, place: int) =
  ## Mark on by whole words up to place, from far side of word that press marked first.
  let (first, last) = caret.typed.text.pieceAround(place)
  (caret.typed.start, caret.typed.caret) =
    if first < caret.held.first: (caret.held.last, first)
    elif last > caret.held.last: (caret.held.first, last)
    else: caret.held


func press(caret: var Caret, act: ActField) =
  ## Put caret at pointer. Second press marks word, and third one all.
  ##   With Shift, marks go on to pointer, by words where second press marked first one.
  let place = caret.stopNear(act.x + caret.slide)
  caret.is_held = true
  if act.is_marking and caret.grain == Grain.Word: caret.follow(place)
  elif act.count <= 1:
    caret.grain = Grain.Letter
    caret.typed.caret = place
    if not act.is_marking: caret.typed.start = place
  else:
    caret.grain = if act.count == 2: Grain.Word else: Grain.Text
    caret.held =
      if caret.grain == Grain.Word: caret.typed.text.pieceAround(place)
      else: (0, caret.typed.len)
    (caret.typed.start, caret.typed.caret) = caret.held


func drag(caret: var Caret, x: float) =
  ## Mark on to pointer, by letters or by words, as press before it did.
  if not caret.is_held: return
  let place = caret.stopNear(x + caret.slide)
  case caret.grain
  of Grain.Letter: caret.typed.caret = place
  of Grain.Word: caret.follow(place)
  of Grain.Text: discard


func pull*(caret: var Caret; x, seconds: float): bool =
  ## Slide text while pointer that marks stands at edge of field, and tell whether it goes on.
  ##   `x` counts from start of room, and `seconds` from last slide.
  if not caret.is_held: return false
  let
    width = if caret.stops.len > 0: caret.stops[^1].x else: 0.0
    most = max(0.0, floor(width - caret.room))
    depth = min(x - PIXELS_PULL, 0.0) + max(x - caret.room + PIXELS_PULL, 0.0)
    slide = clamp(caret.slide + depth * FRAMES_PULL * seconds, 0.0, most)
  if depth == 0 or (depth < 0 and caret.slide <= 0) or (depth > 0 and caret.slide >= most):
    return false
  caret.slide = slide
  caret.drag(x)
  true



#[ Keys and Clipboard ]#

func set*(caret: var Caret, typed: Typed) =
  ## Put other text in field, or other caret, and slide nothing.
  caret.is_stale = caret.is_stale or caret.typed.text != typed.text
  caret.typed = typed


func change(caret: var Caret, steps: var Steps, field: uint32, typed: Typed, edit: Edit) =
  ## Take text that key left, and keep step of it where it is other one.
  if caret.typed.text != typed.text: steps.note(field, caret.typed, typed, edit)
  caret.set typed
  caret.is_revealing = true


func take*(
  caret: var Caret, steps: var Steps, field: uint32, act: ActField, pasted: openArray[char] = []
): Option[(uint32, Typed)] =
  ## Do to text what act does, and give what undo or redo brings back: to this field or other one.
  ##   `pasted` is what clipboard holds, for act that pastes. Copying is for caller, before this.
  ##   Copy, Enter and Escape change no text here.
  let (first, last) = caret.marked
  if act.act notin {Act.Press, Act.Drag, Act.Lift}: caret.grain = Grain.Letter
  case act.act
  of Act.Press:
    steps.close
    caret.press act
  of Act.Drag: caret.drag act.x
  of Act.Lift: caret.is_held = false
  of Act.Stroke:
    let (typed, edit) = (caret.typed.struck(act.stroke, act.is_marking), act.stroke.toEdit)
    if edit.isNone:
      steps.close
      caret.set typed
      caret.is_revealing = true
    # Key that erases what is marked joins steps as Backspace does, whichever key it is.
    else: caret.change(steps, field, typed, if first < last: Edit.Erase else: edit.get)
  of Act.Letters: caret.change(steps, field, caret.typed.insert(act.letters), Edit.Letters)
  of Act.MarkAll:
    steps.close
    (caret.typed.start, caret.typed.caret) = (0, caret.typed.len)
  of Act.Cut:
    if first < last: caret.change(steps, field, caret.typed.insert(""), Edit.Whole)
  of Act.Paste, Act.PasteMarked:
    if pasted.len > 0: caret.change(steps, field, caret.typed.insert(pasted), Edit.Whole)
  of Act.Undo: result = steps.stepBack
  of Act.Redo: result = steps.stepOn
  of Act.Copy, Act.Enter, Act.Escape: discard
  if caret.is_revealing and not caret.is_stale:
    caret.reveal
    caret.is_revealing = false
