## Answer keys of text field as browser does: what is one word, and what one undo takes back.
##   Browser gives field of page all of it, and toolkit of window answers otherwise in each part.
##   Rules alone: nothing here opens window, draws or reads clipboard, so tests hold each one.
##     Program that edits text hands over those keys that `Stroke` names, and each change of text.
##   Authority is Chromium 161 on Linux, run on 2026-12-28 over each place of texts of its suite.
##   |---------------|-------------------------------------------------------|
##   | Name here     | Name in Chromium                                      |
##   |---------------|-------------------------------------------------------|
##   | `pieceAround` | `SelectClosestWordFromHitTestResult`, on second press |
##   | `stopBefore`  | `PreviousWordPositionInternal`                        |
##   | `stopAfter`   | `NextWordPositionInternal`                            |
##   | `Steps`       | `UndoStack`, one for all fields of page               |
##   | `note`        | `TypingCommand`, which joins keys into one step       |
##   | `joinLines`   | `TextFieldInputType::HandleBeforeTextInsertedEvent`   |
##   |---------------|-------------------------------------------------------|
##   Windows parts two of these otherwise, and `as_windows` says which.
##     Its rules were read in source of Chromium on 2026-12-28, and never run.
##       They are `ShouldSkipSpaceWhenMovingRight` of `editing_behavior.h`, and
##           `selectTrailingWhitespaceEnabled` of `settings.json5`.
##   Browser parts Chinese, Japanese and Thai by dictionary, and also letters of two scripts.
##     Here run of any letters is one word. Cost: those names step in longer strides than on page.
##     Space of no width is sign here, and one letter of equations takes blank before it there.
##   Field holds one line, of length that is fixed at build, so its text takes no heap.
##   Pasted text can hold letter that is cut. It counts as one sign, which page shows as U+FFFD.

{.experimental: "strictFuncs".}

import std/[options, strformat, unicode]

import ./texts


const  #  Fix how much text and how many steps are kept, and by whose rules.
  BYTES_TYPED* {.define: "glazier.bytes_typed".} = 64
    ## Hold text of field and its closing zero; set it to longest field that program has.
    ##   Cost: each step of undo holds two such texts.
  STEPS_TYPED* {.define: "glazier.steps_typed".} = 100
    ## Keep this many steps for all fields together; oldest goes first.
    ##   Cost: 17 kB with texts of 64 bytes. Browser keeps 1000.
  IS_WINDOWS = defined(windows)  ## Take rules of system that program is built for.
  LETTERS_BREAK = {'\n', '\r'}  ## End line of pasted text at any of these.

static:
  doAssert STEPS_TYPED >= 1, &"Undo must keep one step; got `{STEPS_TYPED}`."
  doAssert BYTES_TYPED >= 2, &"Field must hold one letter and zero; got `{BYTES_TYPED}` bytes."

type  #  Define text of field, what keys do to it, and what undo keeps of that.
  Kind {.pure.} = enum  ## Define what letter is to rule of words.
    Blank,  # Space of any width.
    Letter,
    Digit,  # Of ten that number is written in.
    Line,  # `_`, which joins words, and ends none by itself.
    Figure,  # `₂`, `²` or `½`, each of which stands alone.
    Sign,  # Any other, as `∧` or `.`.

  Pieces = object  ## Define letters of text, each with its kind and its place in bytes.
    count: int
    places: array[BYTES_TYPED+1, int]  ## Hold end of text past last letter.
    kinds: array[BYTES_TYPED, Kind]
    letters: array[BYTES_TYPED, Rune]
    are_marks: array[BYTES_TYPED, bool]  ## Tell which only add accent to letter before them.

  Typed* = object  ## Define text of field, with what is marked in it, in bytes.
    text*: array[BYTES_TYPED, char]  ## Hold text up to its first zero.
    start*: int  ## Tell where marking began; same as `caret` where nothing is marked.
    caret*: int

  Stroke* {.pure.} = enum  ## Define keys of field that this module answers.
    WordLeft, WordRight,
    EraseLeft, EraseRight,  # Whole word at once.
    TextStart, TextEnd,
    LetterLeft, LetterRight,
    EraseLetterLeft, EraseLetterRight,
    EraseTextLeft,  # All before caret, which browser does on Linux alone.

  Edit* {.pure.} = enum  ## Define what changed text.
    Letters,
    Erase,  # Letter before caret, or what is marked.
    EraseNext,
    EraseWord,
    EraseWordNext,
    Whole,  # Paste or cut, which is step by itself.

  Step = object  ## Define one change that undo takes back.
    field: uint32  ## Name field, as its program does.
    before, after: Typed

  Steps* = object  ## Define changes to text of every field, oldest first.
    done, held: int  ## Count steps that stand, then those together with undone ones after them.
    edit_open: Option[Edit]  ## Hold last edit of newest step, while next letter still joins it.
    steps: array[STEPS_TYPED, Step]



#[ Words ]#

func kind(letter: Rune): Kind =
  ## Sort letter as rule of words does.
  let code = int(letter)
  if letter.isWhiteSpace: Blank
  elif code in ord('0')..ord('9'): Digit
  elif code == ord('_'): Line
  elif code in [0xB2, 0xB3, 0xB9, 0xBC, 0xBD, 0xBE] or code in 0x2070..0x209C or
      code in 0x2150..0x218B or code in 0x2460..0x249B: Figure
  elif letter.isAlpha or code in 0x1D400..0x1D7CB: Letter  # Second are letters of equations.
  else: Sign


func toPieces(text: openArray[char]): Pieces =
  ## Split text into letters, and keep place of each.
  ##   Accent takes kind of letter that wears it.
  var at = 0
  while at < len(text) and text[at] != '\0':
    let (letter, size) = text.letterAt(at)
    result.places[result.count] = at
    at += size
    let is_mark = result.count > 0 and letter.isCombining
    result.are_marks[result.count] = is_mark
    result.letters[result.count] = letter
    result.kinds[result.count] = if is_mark: result.kinds[result.count-1] else: letter.kind
    inc result.count
  result.places[result.count] = at


func rankAt(pieces: Pieces, place: int): int =
  ## Find letter that starts at byte, or holds it; count of them where text ends before it.
  while result < pieces.count and pieces.places[result+1] <= place: inc result


func isJoining(pieces: Pieces, rank: int): bool =
  ## Tell whether sign joins what stands on both sides of it: `don't` is one word, and `3.14` too.
  if rank notin 1 ..< pieces.count - 1: return false
  let (before, after) = (pieces.kinds[rank-1], pieces.kinds[rank+1])
  case int(pieces.letters[rank])
  of ord('\''), 0x2019: before == after and before in {Letter, Digit}
  of 0xB7: before == Letter and after == Letter
  of ord('.'), ord(','), ord(';'): before == Digit and after == Digit
  else: false


func isBroken(pieces: Pieces, rank: int): bool =
  ## Tell whether one piece of text ends before letter, and next one starts with it.
  const kinds_word = {Letter, Digit, Line}
  let (before, after) = (pieces.kinds[rank-1], pieces.kinds[rank])
  if pieces.are_marks[rank]: return false
  if before == Blank and after == Blank: return false
  if before in kinds_word and after in kinds_word: return false
  not (pieces.isJoining(rank) or pieces.isJoining(rank - 1))


func pieceAround*(text: openArray[char], place: int, as_windows: bool = IS_WINDOWS): (int, int) =
  ## Find word, run of blanks or lone sign that place stands before, as its first and last byte.
  ##   Last piece answers for end of text. On Windows, blanks behind word go with it.
  let pieces = text.toPieces
  if pieces.count == 0: return (0, 0)
  let rank = min(pieces.rankAt(place), pieces.count - 1)
  var (first, last) = (rank, rank + 1)
  while first > 0 and not pieces.isBroken(first): dec first
  while last < pieces.count and not pieces.isBroken(last): inc last
  if as_windows:
    while last < pieces.count and pieces.kinds[last] == Blank: inc last
  (pieces.places[first], pieces.places[last])


func isSign(pieces: Pieces, rank: int): bool =
  ## Tell whether control with left takes letter for sign, as one of run of them.
  ##   `_` is one too, unless its word begins with letter or digit.
  if pieces.kinds[rank] != Line: return pieces.kinds[rank] == Sign
  var first = rank
  while first > 0 and not pieces.isBroken(first): dec first
  pieces.kinds[first] == Line


func stopBefore*(text: openArray[char], place: int): int =
  ## Find where control with left takes caret: start of word, or of run of signs.
  let pieces = text.toPieces
  var rank = pieces.rankAt(place)
  while rank > 0:
    dec rank
    if rank == 0: break
    if not pieces.isBroken(rank) or pieces.kinds[rank] == Blank: continue
    if pieces.kinds[rank] in {Letter, Digit, Figure} or not pieces.isSign(rank - 1): break
  pieces.places[rank]


func stopAfter*(text: openArray[char], place: int, as_windows: bool = IS_WINDOWS): int =
  ## Find where control with right takes caret: end of word, or of run of signs.
  ##   On Windows, start of what comes next.
  let pieces = text.toPieces
  var rank = min(pieces.rankAt(place), pieces.count)
  while rank < pieces.count:
    inc rank
    if rank == pieces.count: break
    if not pieces.isBroken(rank): continue
    if pieces.kinds[rank-1] == Blank:
      if as_windows: break
      continue
    if pieces.kinds[rank-1] in {Letter, Digit} or pieces.kinds[rank] notin {Sign, Line}: break
  if as_windows:
    while rank < pieces.count and pieces.kinds[rank] == Blank: inc rank
  pieces.places[rank]



#[ Keys ]#

func toTyped*(text: openArray[char]; start, caret: int): Typed =
  ## Take text of field, with what is marked in it.
  ##   Text past `BYTES_TYPED` is cut at start of letter, so program lets field take no more.
  var length = 0
  while length < min(len(text), BYTES_TYPED - 1) and text[length] != '\0':
    result.text[length] = text[length]
    inc length
  # Take back letter of several bytes that text went on with.
  if length < len(text):
    for start in max(length - 3, 0)..<length:
      if start + text.letterAt(start).size <= length: continue
      for place in start..<length: result.text[place] = '\0'
      length = start
      break
  (result.start, result.caret) = (clamp(start, 0, length), clamp(caret, 0, length))


func len*(typed: Typed): int =
  ## Count bytes of text.
  while result < BYTES_TYPED - 1 and typed.text[result] != '\0': inc result


func erase(typed: var Typed; first, last: int) =
  ## Take bytes out of text, and leave caret where they stood.
  let length = typed.len
  for place in first..<length:
    let source = place + last - first
    typed.text[place] = if source < length: typed.text[source] else: '\0'
  (typed.start, typed.caret) = (first, first)


func stepLeft(typed: Typed): int =
  ## Find where caret stands one letter further left, as person sees letters.
  if typed.caret == 0: 0 else: typed.text.clusterAround(typed.caret - 1)[0]


func stepRight(typed: Typed): int =
  ## Find where caret stands one letter further right, as person sees letters.
  if typed.caret >= typed.len: typed.caret else: typed.text.clusterAround(typed.caret)[1]


func struck*(typed: Typed, stroke: Stroke, is_marking: bool, as_windows: bool = IS_WINDOWS): Typed =
  ## Answer key: move caret, `is_marking` what it passes, or erase letter or word.
  ##   Erasing takes what is marked first, as browser does.
  ##   Key that goes by letters ends at side of what is marked, where it marks nothing itself.
  result = typed
  let (first, last) = (min(typed.start, typed.caret), max(typed.start, typed.caret))
  case stroke
  of Stroke.LetterLeft:
    result.caret = if first < last and not is_marking: first else: typed.stepLeft
  of Stroke.LetterRight:
    result.caret = if first < last and not is_marking: last else: typed.stepRight
  of Stroke.WordLeft: result.caret = typed.text.stopBefore(typed.caret)
  of Stroke.WordRight: result.caret = typed.text.stopAfter(typed.caret, as_windows)
  of Stroke.TextStart: result.caret = 0
  of Stroke.TextEnd: result.caret = typed.len
  of Stroke.EraseLeft, Stroke.EraseRight, Stroke.EraseLetterLeft, Stroke.EraseLetterRight,
      Stroke.EraseTextLeft:
    let reach =
      if first < last: typed.start
      else:
        case stroke
        of Stroke.EraseLeft: typed.text.stopBefore(typed.caret)
        of Stroke.EraseRight: typed.text.stopAfter(typed.caret, as_windows)
        of Stroke.EraseLetterLeft: typed.text.reachBefore(typed.caret)
        of Stroke.EraseTextLeft: 0
        else: typed.stepRight
    result.erase(min(reach, typed.caret), max(reach, typed.caret))
    return
  if not is_marking: result.start = result.caret


func toEdit*(stroke: Stroke): Option[Edit] =
  ## Say what key did to text; none for key that moves caret alone.
  case stroke
  of Stroke.EraseLeft, Stroke.EraseTextLeft: some(Edit.EraseWord)
  of Stroke.EraseRight: some(Edit.EraseWordNext)
  of Stroke.EraseLetterLeft: some(Edit.Erase)
  of Stroke.EraseLetterRight: some(Edit.EraseNext)
  of Stroke.LetterLeft, Stroke.LetterRight, Stroke.WordLeft, Stroke.WordRight, Stroke.TextStart,
      Stroke.TextEnd:
    none(Edit)


func insert*(typed: Typed, text: openArray[char], bytes_most = BYTES_TYPED - 1): Typed =
  ## Put text in place of what is marked, or at caret, which then stands after it.
  ##   What field has no room for is left out, from first letter on that does not fit.
  ##     Field whose program gave it longer text than `bytes_most` keeps that, and takes no more.
  let
    (first, last) = (min(typed.start, typed.caret), max(typed.start, typed.caret))
    length = typed.len
  var fitting = 0
  while fitting < text.len and text[fitting] != '\0':
    let size = text.letterAt(fitting).size
    if length - (last - first) + fitting + size > min(bytes_most, BYTES_TYPED - 1): break
    fitting += size
  for i in 0..<first: result.text[i] = typed.text[i]
  for i in 0..<fitting: result.text[first+i] = text[i]
  for i in last..<length: result.text[i-last+first+fitting] = typed.text[i]
  (result.start, result.caret) = (first + fitting, first + fitting)



#[ Clipboard ]#

func joinLines*(text: var openArray[char]): int =
  ## Join lines of pasted text in place, and give its new length, as field of one line takes it.
  ##   Breaks at its very end go, so line copied whole brings no blank; each other one is blank.
  var length = len(text)
  while length > 0 and text[length-1] in LETTERS_BREAK: dec length
  for place in 0..<length:
    if text[place] == '\r' and place + 1 < length and text[place+1] == '\n': continue
    text[result] = if text[place] in LETTERS_BREAK: ' ' else: text[place]
    inc result



#[ Undo ]#

func isHolding*(steps: Steps): bool = steps.held > 0
  ## Tell whether any step is kept, undone ones among them.


func close*(steps: var Steps) =
  ## End run of keys, so next letter begins step of its own.
  ##   Browser ends it as caret moves, as field loses keyboard, and as its page changes.
  steps.edit_open = none(Edit)


func isJoined(steps: Steps, field: uint32, edit: Edit): bool =
  ## Tell whether edit goes on with newest step.
  ##   Letters join any run, and so does key that erases forward.
  ##   Key that erases backward joins only one that did so before it.
  if steps.edit_open.isNone or steps.done == 0 or steps.steps[steps.done-1].field != field:
    return false
  case edit
  of Edit.Letters, Edit.EraseNext: true
  of Edit.Erase: steps.edit_open.get in {Edit.Erase, Edit.EraseWord}
  of Edit.EraseWord, Edit.EraseWordNext, Edit.Whole: false


func note*(steps: var Steps; field: uint32; before, after: Typed; edit: Edit) =
  ## Keep one change of text, in newest step or in one of its own; forget what was undone.
  if steps.isJoined(field, edit): steps.steps[steps.done-1].after = after
  else:
    if steps.done == STEPS_TYPED:
      for i in 1..<STEPS_TYPED: steps.steps[i-1] = steps.steps[i]
      dec steps.done
    steps.steps[steps.done] = Step(field: field, before: before, after: after)
    inc steps.done
  steps.held = steps.done
  steps.edit_open = if edit == Edit.Whole: none(Edit) else: some(edit)


func drop*(steps: var Steps, field: uint32) =
  ## Forget every step of field, as browser does once script writes to it, or it is gone.
  var (done, held) = (0, 0)
  for i in 0..<steps.held:
    if steps.steps[i].field == field: continue
    steps.steps[held] = steps.steps[i]
    inc held
    if i < steps.done: inc done
  if held != steps.held: steps.close()
  (steps.done, steps.held) = (done, held)


func meet*(steps: var Steps, field: uint32, text: openArray[char]) =
  ## Forget steps of field whose text is not what they left: program wrote it since.
  var known = none(Typed)
  for i in countdown(steps.done - 1, 0):
    if steps.steps[i].field == field:
      known = some(steps.steps[i].after)
      break
  if known.isNone:
    for i in steps.done..<steps.held:
      if steps.steps[i].field == field:
        known = some(steps.steps[i].before)
        break
  if known.isSome and known.get.text != text.toTyped(0, 0).text: steps.drop(field)


func stepBack*(steps: var Steps): Option[(uint32, Typed)] =
  ## Undo newest step: say which field takes which text, with what was marked before it.
  steps.close()
  if steps.done == 0: return
  dec steps.done
  some((steps.steps[steps.done].field, steps.steps[steps.done].before))


func stepOn*(steps: var Steps): Option[(uint32, Typed)] =
  ## Redo step that was undone last: say which field takes which text.
  ##   Key with nothing to redo ends no run of typing.
  if steps.done == steps.held: return
  steps.close()
  inc steps.done
  some((steps.steps[steps.done-1].field, steps.steps[steps.done-1].after))


iterator fields*(steps: Steps): uint32 =
  ## Walk fields that steps belong to; one comes again only where another stands between.
  for i in 0..<steps.held:
    if i == 0 or steps.steps[i].field != steps.steps[i-1].field: yield steps.steps[i].field
