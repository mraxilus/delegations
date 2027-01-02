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

import ./[numbers, typing]


const  #  Fix when text slides under pointer that holds it.
  PIXELS_PULL = 20.0
    ## Slide text while pointer that marks stands so near to edge of room, or past it.
    ##   Deeper pointer slides faster: by one pixel more in each sixtieth of second.
  FRAMES_PULL = 60.0  ## Count slides in second.

type  #  Define acts of person on field, and what they leave.
  Act* {.pure.} = enum  ## Define what person does to field that has keyboard.
    Press,  # Left button goes down, or finger taps.
    PressOther,  # Right or middle button goes down.
    Drag,  # Pointer moves while that button is down.
    Lift,
    Stroke,
    Letters,
    MarkAll,
    MarkByProgram,  # Mark all, as program asked, or as press opened number.
    Copy, Cut, Paste,
    PasteMarked,  # Put in what person marked last in any window, as middle button lifts on Linux.
    Raise, Lower,  # Move number by one step.
    StepByProgram,  # Move number by so many steps, which `by` counts.
    WriteByProgram,  # Put text in place of all, as act that is done.
    Carry,  # Move number along with pointer.
    CarryEnd,
    Undo, Redo,
    Enter,
    Escape,
    Open,  # List opens; each act below is for list alone.
    OpenByProgram,
    Blank,  # Blank goes on with word that person types, or opens list where `by` is over zero.
    Light,  # Pointer came to entry, which `by` names.
    Take,  # Person took entry, which `by` names.
    TakeByProgram,
    Step,  # Each one from here goes on where `by` is over zero, and back where it is under.
    Page,
    End,

  ActField* = object  ## Define one act, with what it brings.
    act*: Act
    x*, y*: float
      ## Hold where pointer stands in window. Field then counts `x` along its text, where it goes by
      ##     infinity over line of text and under it.
    count*: int  ## Count presses that came one right after other there, up to three.
    by*: float
      ## Count pixels across that `Carry` moves number by; acts of list say what it is for them.
    is_marking*: bool
      ## Tell whether marks go on: Shift was down at press, or middle button moved before it lifted.
      ##   For marks of program, tell whether other windows hear of them, since person pressed.
    stroke*: Stroke
    letters*: array[BYTES_TYPED, char]  ## Hold what was typed, up to its first zero.

  Stop* = tuple[at: int, x: float]
    ## Define place between letters: byte that stands after it, and pixels from start of text.

  Grain {.pure.} = enum Letter, Word, Text  ## Define what pointer marks at once.

  Caret* = object  ## Define text of field that person works on, and how far it slid.
    typed*: Typed
    slide*: float  ## Hold how many pixels of text stand before room of field.
    is_number*: bool  ## Tell whether text takes letters of number alone.
    stops: seq[Stop]  ## Hold each place for caret in text, in order; last one is its end.
    room: float  ## Hold width of what shows.
    is_stale: bool  ## Tell whether text changed since `stops` were laid out.
    is_revealing: bool  ## Tell whether text slides to its caret then.
    is_held*: bool  ## Tell whether button that pressed field is still down.
    is_marking: bool  ## Tell whether pointer marked anything since then.
    told, before: Option[array[BYTES_TYPED, char]]
      ## Hold text before first edit whose end program was not told of, and before first one since
      ##     program wrote last, which Escape gives back.
    grain: Grain
    held: tuple[first, last: int]  ## Hold piece that press marked, from which drag goes on.
    x_press: float  ## Hold where that press was, from start of room.
    is_extending: bool
      ## Tell whether drag marks on from caret that stands alone; key that erases leaves it so.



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
  for i, stop in caret.stops:
    if i > 0 and x < 0.5 * (caret.stops[i-1].x + stop.x): break
    result = stop.at

func slideMost(caret: Caret): float = caret.xAt(caret.typed.len) - caret.room
  ## Say how far text slides until its end stands at edge of its field; less than 0 where it fits.


func reveal*(caret: var Caret) =
  ## Slide text so its caret shows, and no further than that.
  let x = round(64 * caret.xAt(caret.typed.caret)) / 64  # Browser keeps places so.
  if x - caret.slide >= caret.room: caret.slide = floor(x - caret.room) + 1
  elif x < caret.slide: caret.slide = floor(x)
  else: return
  caret.slide = clamp(caret.slide, 0.0, max(0.0, floor(caret.slideMost)))


func greet*(caret: var Caret) =
  ## Slide text so caret that stands alone shows, as program gives field keyboard.
  ##   Caret that was out of view comes to middle of its room, and not to edge as key brings it.
  ##   Marks slide nothing then, wherever they stand. Page does both so.
  if caret.typed.start != caret.typed.caret: return
  let x = round(64 * caret.xAt(caret.typed.caret)) / 64  # Text stands at its start until then.
  if x >= caret.room: caret.slide = min(floor(x - 0.5 * caret.room) + 1, round(caret.slideMost))


func lay*(caret: var Caret, stops: openArray[Stop], room: float) =
  ## Take places of letters as they stand now, and width of field that shows them.
  ##   Text that got shorter, or whose field got wider, leaves no room behind its end.
  caret.stops.setLen(0)
  for stop in stops: caret.stops.add stop
  (caret.room, caret.is_stale) = (room, false)
  caret.slide = clamp(caret.slide, 0.0, max(0.0, round(caret.slideMost)))
  if caret.is_revealing: caret.reveal
  caret.is_revealing = false



#[ Pointer ]#

func pieceAt(caret: Caret, place: int): tuple[first, last: int] =
  ## Find word that second press marks there; none at end of number, where page finds none.
  if caret.is_number and place == caret.typed.len: (place, place)
  else: caret.typed.text.pieceAround(place)


func follow(caret: var Caret, place: int) =
  ## Mark on by whole words up to place, from far side of word that press marked first.
  ##   Over that word itself, caret stays on side where it was last. Place at its end is past it.
  let
    (first, last) = caret.pieceAt(place)
    is_before = caret.typed.caret < caret.typed.start
  (caret.typed.start, caret.typed.caret) =
    if first < caret.held.first or (is_before and place < caret.held.last):
      (caret.held.last, first)
    else: (caret.held.first, last)


func press(caret: var Caret, act: ActField) =
  ## Put caret at pointer. Second press marks word, and third one all.
  ##   With Shift, marks go on to pointer, by words where second press marked first one.
  let
    place = caret.stopNear(act.x + caret.slide)
    is_going_on = act.is_marking and act.count <= 1
  (caret.is_held, caret.is_marking, caret.x_press) = (true, false, act.x)
  if is_going_on and caret.grain == Grain.Word: caret.follow(place)
  elif is_going_on and caret.grain == Grain.Text: discard  # Third press marked all, which stays.
  elif act.count == 2 and caret.typed.start != caret.typed.caret:
    # First press of row marked up to here with Shift, or opened number, or key marked since.
    discard
  elif act.count <= 1:
    caret.grain = Grain.Letter
    caret.typed.caret = place
    if not act.is_marking: caret.typed.start = place
  else:
    caret.grain = if act.count == 2: Grain.Word else: Grain.Text
    caret.held =
      if caret.grain == Grain.Word: caret.pieceAt(place) else: (0, caret.typed.len)
    (caret.typed.start, caret.typed.caret) = caret.held
  caret.is_extending = caret.typed.start != caret.typed.caret


func drag(caret: var Caret, x: float) =
  ## Mark on to pointer, by letters or by words, as press before it did.
  let
    place = caret.stopNear(x + caret.slide)
    marks_before = caret.marked
  case caret.grain
  of Grain.Letter:
    # Carry caret along where key left no marks, unless it stands where press would put it now.
    if caret.typed.start == caret.typed.caret and not caret.is_extending and
        caret.typed.caret != caret.stopNear(caret.x_press + caret.slide):
      caret.typed.start = place
    caret.typed.caret = place
  of Grain.Word: caret.follow(place)
  of Grain.Text: discard
  caret.is_marking = caret.is_marking or caret.typed.start != caret.typed.caret
  if caret.marked != marks_before: caret.is_extending = caret.typed.start != caret.typed.caret


func pull*(caret: var Caret; x, along, seconds: float): bool =
  ## Slide text while pointer that marks stands at edge of field or past it, and tell whether it
  ##     goes on.
  ##   It waits until pointer marked something since its button went down. So press that shakes
  ##       there slides nothing.
  ##   `x` counts from start of room, and `seconds` from last slide. `along` is place that marks go
  ##       to, which pointer over line of text or under it has at its start or end.
  let
    most = max(0.0, floor(caret.slideMost))
    depth = min(x - PIXELS_PULL, 0.0) + max(x - caret.room + PIXELS_PULL, 0.0)
    slide = clamp(caret.slide + depth * FRAMES_PULL * seconds, 0.0, most)
  if not caret.is_marking: return false
  if depth == 0 or (depth < 0 and caret.slide <= 0) or (depth > 0 and caret.slide >= most):
    return false
  caret.slide = slide
  caret.drag(along)
  true



#[ Keys and Clipboard ]#

func set*(caret: var Caret, typed: Typed) =
  ## Put other text in field, or other marks, and slide nothing.
  ##   Press with Shift then goes on by letters, where it went by words before.
  if caret.typed == typed: return
  caret.is_stale = caret.is_stale or caret.typed.text != typed.text
  (caret.typed, caret.grain) = (typed, Grain.Letter)
  caret.is_extending = typed.start != typed.caret


func mark(caret: var Caret; start, place: int) =
  ## Mark from one place to other, and leave text as it is.
  var typed = caret.typed
  (typed.start, typed.caret) = (start, place)
  caret.set typed

func dropMarks*(caret: var Caret) = caret.mark(caret.typed.caret, caret.typed.caret)
  ## Mark nothing, and leave caret where it is.


func edit*(caret: var Caret, typed: Typed) =
  ## Put text in field as person edits it, so its program is told of end of that later.
  if caret.typed.text != typed.text:
    if caret.told.isNone: caret.told = some(caret.typed.text)
    if caret.before.isNone: caret.before = some(caret.typed.text)
  caret.set typed


func write*(caret: var Caret, typed: Typed) =
  ## Put text of program in field, which ends no run of edits unless that left text as it was.
  ##   Escape gives back no text from before it, since that can be text of something else by now.
  if caret.told == some(caret.typed.text): caret.told = none(array[BYTES_TYPED, char])
  caret.before = none(array[BYTES_TYPED, char])
  caret.set typed

func isChanging*(caret: Caret): bool = caret.told.isSome
  ## Tell whether edits began whose end program was not told of.


func isEdited*(caret: Caret): bool =
  ## Tell whether edits whose end program was not told of left other text than they began with.
  caret.told.isSome and caret.told.get != caret.typed.text


func tell*(caret: var Caret): bool =
  ## End run of edits, and tell whether it left other text than it began with.
  result = caret.isEdited
  caret.told = none(array[BYTES_TYPED, char])
  caret.before = none(array[BYTES_TYPED, char])


func giveBack*(caret: var Caret) =
  ## Put back text that field had before edits whose end program was not told of.
  if caret.before.isSome: caret.set caret.before.get.toTyped(BYTES_TYPED, BYTES_TYPED)


func leave*(caret: var Caret) =
  ## Let button go and slide text back to its start, as field loses keyboard.
  (caret.is_held, caret.slide, caret.is_revealing) = (false, 0.0, false)


func change(caret: var Caret, steps: var Steps, field: uint32, typed: Typed, edit: Edit) =
  ## Take text that key left, and keep step of it.
  ##   Letter typed over same one is step too, and key that found nothing to do is none.
  if caret.typed != typed: steps.note(field, caret.typed, typed, edit)
  caret.edit typed
  caret.is_revealing = true


func erase(caret: var Caret, steps: var Steps, field: uint32, typed: Typed, edit: Edit) =
  ## Take text that key which erases left. Drag goes on as if it had not come.
  let is_extending = caret.is_extending
  caret.change(steps, field, typed, edit)
  caret.is_extending = is_extending


func replace*(caret: var Caret, steps: var Steps, field: uint32, typed: Typed) =
  ## Put other text in field as step of its own, and slide nothing to caret.
  caret.erase(steps, field, typed, Edit.Whole)
  caret.is_revealing = false


func cut(caret: var Caret, steps: var Steps, field: uint32) =
  ## Take marks out of text.
  caret.replace(steps, field, caret.typed.insert(""))


func put(
  caret: var Caret,
  steps: var Steps,
  field: uint32,
  letters: openArray[char],
  bytes_most: int,
  edit: Edit
) =
  ## Put letters that came in place of marks, and leave out those that no number goes on with.
  ##   Marks go also where none of them is left, as on page.
  if not caret.is_number:
    caret.change(steps, field, caret.typed.insert(letters, bytes_most), edit)
    return
  let
    (first, last) = caret.marked
    taken = caret.typed.text.toOpenArray(0, first - 1).lettersTaken(
      caret.typed.text.toOpenArray(last, caret.typed.len - 1), letters
    )
  caret.change(steps, field, caret.typed.insert(taken, bytes_most), edit)


func take*(
  caret: var Caret,
  steps: var Steps,
  field: uint32,
  act: ActField,
  pasted: openArray[char],
  bytes_most: int
): Option[(uint32, Typed)] =
  ## Do to text what act does, and give what undo or redo brings back: to this field or other one.
  ##   `pasted` is what clipboard holds, for act that pastes. Copying is for caller, before this.
  ##     Clipboard that holds no text leaves nothing in place of what is marked, as on page.
  ##   Copy, Enter and Escape change no text here. Nor does what moves number, which is for
  ##       `fields.nim`.
  let
    (first, last) = caret.marked
    (start_before, caret_before) = (caret.typed.start, caret.typed.caret)
  case act.act
  of Act.Press: caret.press act
  of Act.PressOther:
    let place = caret.stopNear(act.x + caret.slide)
    if place < first or place > last or first == last: caret.mark(place, place)
  of Act.Drag: caret.drag act.x
  of Act.Lift: caret.is_held = false
  of Act.Stroke:
    # No word ends past number on page, so its marks stay there too.
    if caret.is_number and act.stroke == Stroke.WordRight and
        caret.typed.caret == caret.typed.len:
      return
    let (typed, edit) = (caret.typed.struck(act.stroke, act.is_marking), act.stroke.toEdit)
    if edit.isNone:
      # Key that moves nothing slides nothing, also where caret stands out of view.
      caret.is_revealing = typed != caret.typed
      caret.set typed
      # Arrow with no way to go ends neither run of typing nor marking by words, as others do.
      if act.stroke notin {Stroke.LetterLeft, Stroke.LetterRight}:
        steps.close
        caret.grain = Grain.Letter
    elif first == last or act.stroke in {Stroke.EraseLetterLeft, Stroke.EraseLetterRight}:
      caret.erase(steps, field, typed, edit.get)
    else: caret.cut(steps, field)  # Key that takes word takes marks as cut does.
  of Act.Letters: caret.put(steps, field, act.letters, bytes_most, Edit.Letters)
  of Act.MarkAll, Act.MarkByProgram:
    caret.mark(0, caret.typed.len)
    caret.grain = Grain.Letter
  of Act.Cut:
    if first < last: caret.cut(steps, field)
  of Act.PasteMarked:
    # Leave marks that stayed as button went down on them, unless it lifts elsewhere.
    if first < last and not act.is_marking:
      let place = caret.stopNear(act.x + caret.slide)
      caret.mark(place, place)
    caret.put(steps, field, pasted, bytes_most, Edit.Whole)
  of Act.Paste: caret.put(steps, field, pasted, bytes_most, Edit.Whole)
  of Act.Undo: result = steps.stepBack
  of Act.Redo: result = steps.stepOn
  of Act.Copy, Act.Enter, Act.Escape, Act.Raise, Act.Lower, Act.StepByProgram,
      Act.WriteByProgram, Act.Carry, Act.CarryEnd, Act.Open, Act.OpenByProgram, Act.Blank,
      Act.Light, Act.Take, Act.TakeByProgram, Act.Step, Act.Page, Act.End:
    discard
  # End run of typing where caret or marks moved by themselves; press at same place ends none.
  const acts_changing = {Act.Letters, Act.Cut, Act.Paste, Act.PasteMarked}
  let is_changing = act.act in acts_changing or
      (act.act == Act.Stroke and act.stroke.toEdit.isSome)
  if not is_changing and (caret.typed.start, caret.typed.caret) != (start_before, caret_before):
    steps.close
  if caret.is_revealing and not caret.is_stale:
    caret.reveal
    caret.is_revealing = false
