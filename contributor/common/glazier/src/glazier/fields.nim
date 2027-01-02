## Give window fields that person types text or number into, which answer as those of page do.
##   Browser gives page its fields. Window has none, so this one holds what person types there.
##   Nothing is drawn here: each answer says where text, its marks and its caret stand.
##     Program draws them, inside `pane.cut(field.frame)`, in looks of its own.
##   `controls.nim` says who has keyboard, `carets.nim` what each act does, `typing.nim` what one
##       word is and what one undo takes back, and `numbers.nim` which text says number.
##   Text stays with program: field reads it in each frame, and writes it where person changed it.
##     Program that writes it too wins: caret then goes to its end, and undo forgets that field.
##   Number stays with program too, and its field keeps text of it.
##     Text stays while it stands for number of program, and while person is in field.
##     Cost: number that changes by less than one part in ten million keeps its text.
##     Drag along field moves number; press without one opens it, all marked. Arrows and wheel step
##         number to next multiple. Page of `pga_visualiser` does each of these, measured there on
##         2027-01-01; browser alone only steps.
##     Text that says none changes nothing, so number that stood shows once edits end.
##   One undo serves all fields of `Fields`, as page has one for all of its own.
##     Undo that leads to other field gives it keyboard, and text comes back in next frame.
##   Cost: text of field is laid out at each key, which takes time of its letters.
##   Left out: letters that person composes stand in window of system until they are whole.
##   Page has fields of its browser, so each routine here fails its build there.

{.experimental: "strictFuncs".}

import ./controls


when not defined(js):
  import std/[math, options, sequtils, strformat]

  import ./controls {.all.}
  import ./[carets, extents, glyphs, lines, numbers, sdl3, texts, typing]


  const  #  Fix room and caret of field where program says nothing.
    INSET = 4.0
      ## Keep text so far from either side of its field.
      ##   Chromium gives field so much where page says nothing: border and padding of 2 each.
    WIDTH_CARET = 1.0  ## Draw caret so wide, as `caret` of page is.

  type  #  Define what program learns of field, and what stays of it between frames.
    Field* = object  ## Define field in this frame: what person did, and where to draw what.
      press*: Press  ## Hold how it looks; it is never pressed.
      frame*: FrameLaid  ## Hold room of its text, which cuts all of these.
      x*, y*: float  ## Hold where its line stands.
      marked*: FrameLaid  ## Hold box behind what is marked, of no width where nothing is.
      caret*: FrameLaid  ## Hold box of caret, of no width while it is hidden.
      start*, until*: int
        ## Hold bytes of text between which it is marked: where marking began, and where caret is.
        ##   Both are one where nothing is marked. They are for who says text aloud.
      is_changed*: bool  ## Tell whether person changed text or number, which program has now.
      is_ended*: bool
        ## Tell whether they entered or left it with other text or number than it had, so undo of
        ##     program takes back that whole. Number that was stepped or dragged ends so too.
      is_entered*: bool  ## Tell whether they pressed Enter, whatever text it has.
      is_dragged*: bool  ## Tell whether drag changed number, and no letter.
      number*: float
        ## Hold number that field of number says, also where program did not take it yet.
        ##   Field of text says 0.
      rank: int  ## Say where `Fields` keeps its line.
      frame_told: int  ## Count frame that it is of.

    Numeral = object  ## Define what stays of number, beside text of its field.
      number: float  ## Hold number that text stands for, as program has it.
      stood: float
        ## Hold number before act under way, which text that says none leaves.
        ##   It is one that text stands for, also where program holds other one by now.
      is_told: bool  ## Tell whether person gave number that program does not have yet.
      step: float
      write: proc(number: float): string  ## Write number of program.
      is_carried: bool  ## Tell whether drag moves it.
      begun, carried: float
        ## Hold number that showed as drag began, and where drag is, with figures that text hides.
      before: string  ## Hold text that drag began with.
      is_met: bool
        ## Tell whether text takes number of program though person is in field, as edits ended.

    Kept = object  ## Define what stays of one field.
      id: Id
      key: uint32  ## Name field for undo.
      frame_last: int  ## Count frame that declared it last.
      caret: Caret
      is_on: bool  ## Tell whether it had keyboard in that frame.
      is_brought: bool  ## Tell whether undo gave it text and keyboard, which slides nothing.
      line: Line
      style: Style
      scale, room: float  ## Hold pixels of screen for one of layout, and width that shows.
      is_laid: bool  ## Tell whether `line` holds text of caret, in that style.
      numeral: Numeral  ## Hold number, where caret says that field is one of numbers.

    Fields* = object  ## Define fields of one window, each by its name, with undo of them all.
      kept: seq[Kept]
      steps: Steps
      keys: uint32  ## Count fields that ever stood here.
      frame: int  ## Count frame under way.
      moment: float  ## Hold when that one began, which tells its window from another.
      next: int  ## Guess where next field is kept, since each frame declares them in one order.
      brought: Option[(uint32, Typed)]  ## Hold what undo brings to other field.
      pulled: tuple[frame: int, at: float]
        ## Hold in which frame text slid last under pointer that marks, and when.


  func line*(fields: Fields, field: Field): lent Line =
    ## Read line of text of field, to draw it at its place.
    ##   It stands here, since copy of it in each frame would take memory.
    ##   So it is for field of this frame alone; place of earlier one can hold other field by now.
    doAssert fields.frame > 0 and field.frame_told == fields.frame,
      "Line must be that of field which `text` gave in this frame."
    fields.kept[field.rank].line


  func shown*(fields: Fields, field: Field): string =
    ## Read text that field shows, for who says it aloud. That of number has words of person.
    ##   It is for field of this frame alone, as `line` is.
    doAssert fields.frame > 0 and field.frame_told == fields.frame,
      "Text must be that of field which this frame gave."

    template typed: untyped = fields.kept[field.rank].caret.typed
      ## Alias text, since copy of it is for nobody.

    typed.text.toOpenArray(0, typed.len - 1).substr

  func isOther(a, b: float): bool = a != b and not (a.isNaN and b.isNaN)
    ## Tell whether two numbers part; not-a-number is one number here.


  func isCut(kept: Kept): bool =
    ## Tell whether person changed field, and did not end that.
    if not kept.caret.is_number: kept.caret.isEdited
    else: (kept.caret.isChanging or kept.numeral.is_carried) and
        kept.numeral.number.isOther(kept.numeral.stood)


  func isEditCut*(fields: Fields, controls: Controls): bool =
    ## Tell whether field left in last frame, while person had changed it and not ended that.
    ##   No frame declares it then, so none can tell its end. Ask after `finish`, and keep step.
    let framed = controls.framed
    fields.kept.anyIt(it.frame_last in framed.prev..<framed.last and it.isCut)


  func begin(fields: var Fields, controls: Controls) =
    ## Forget fields that last frame did not declare, as first one of this frame is declared.
    ##   Page forgets element that left so too, with its caret and its steps of undo.
    ##   Frame that error ended says nothing of fields that it did not reach.
    if fields.frame == controls.frames and fields.moment == controls.now: return
    doAssert fields.frame < controls.frames,
      "Each window must have `Fields` of its own; these served other controls."
    for i in countdown(fields.kept.high, 0):
      if fields.kept[i].frame_last >= controls.framed.last: continue
      fields.steps.drop fields.kept[i].key
      fields.kept.delete i
    (fields.frame, fields.moment, fields.next) = (controls.frames, controls.now, 0)


  func keep(fields: var Fields, id: Id): int =
    ## Keep field from frame to frame, and say where it is kept.
    for i in 0..<fields.kept.len:
      result = (fields.next + i) mod fields.kept.len
      if fields.kept[result].id == id:
        fields.next = result + 1
        return
    inc fields.keys
    fields.kept.add Kept(id: id, key: fields.keys)
    result = fields.kept.high
    fields.next = result + 1


  proc layOut(kept: var Kept, faces: openArray[FontFace]) =
    ## Lay out text of field, and say where caret can stand in it.
    ##   Caret stands between letters as person sees them, so never between letter and its accent.
    ##     Inside letters that font face joins into one, its places part that one evenly.
    let length = kept.caret.typed.len

    template text: untyped = kept.caret.typed.text
      ## Alias text, since copy of it is for nobody.

    kept.line.lay(faces, kept.style, text.toOpenArray(0, length - 1), kept.scale)
    var
      stops: array[BYTES_TYPED, Stop]
      (count, letter, known) = (0, 0, 0)

    template stand(byte_next: int) =
      ## Say where caret stands at this byte, and at each one before it that no letter starts at.
      while letter < kept.line.letters.len and kept.line.letters[letter].at < byte_next: inc letter
      let is_known = byte_next == length or
          (letter < kept.line.letters.len and kept.line.letters[letter].at == byte_next)
      stops[count] = (byte_next, 0.0)
      if is_known:
        stops[count].x = if byte_next == length: kept.line.width else: kept.line.letters[letter].x
        for i in known + 1 ..< count:
          let share = float(i - known) / float(count - known)
          stops[i].x = stops[known].x + share * (stops[count].x - stops[known].x)
        known = count
      inc count

    for (first, _) in text.toOpenArray(0, length - 1).clusters: stand first
    stand length
    kept.caret.lay(stops.toOpenArray(0, count - 1), kept.room)
    kept.is_laid = true


  proc readClipboard(is_marked: bool): string =
    ## Read text on clipboard, or what person marked last, in one line; empty where none is.
    let text = if is_marked: getMarkedText() else: getClipboardText()
    if text.isNil: return
    result = $text
    freeText text
    result.setLen(result.joinLines)


  func along(line: Line; room: FrameLaid; x, y: float): float =
    ## Say how far along its text pointer stands, from start of room.
    ##   Over line of text it stands before its start, and under it past its end, as on page. Field
    ##       is higher than that line, so its own edges count so too.
    ##   Browser on Windows goes by its place along line alone.
    when not defined(windows):
      let top = room.y + 0.5 * (room.height - line.height)
      if y < top: return -Inf
      if y >= top + line.height: return Inf
    x - room.x


  func textMarked(caret: Caret): string =
    ## Read what is marked.
    let (first, last) = caret.marked
    for i in first..<last: result.add caret.typed.text[i]


  proc answer(
    fields: var Fields,
    controls: var Controls,
    rank: int,
    act: ActField,
    room: FrameLaid,
    bytes_most: int,
    field: var Field
  ) =
    ## Do to field what person did, and tell program of it.

    template kept: untyped = fields.kept[rank]
      ## Alias field, since copy of it would take memory.

    # Bring what act needs of system, and tell program of act that ends edits.
    var (act, pasted) = (act, "")
    act.x = kept.line.along(room, act.x, act.y)
    case act.act
    of Act.Copy, Act.Cut:
      let text = kept.caret.textMarked
      if text.len > 0: setClipboardText(cstring(text))
    of Act.Paste: pasted = readClipboard(is_marked = false)
    of Act.PasteMarked:
      when defined(linux): pasted = readClipboard(is_marked = true)
      else: return  # No other system pastes by middle button.
    of Act.PressOther:
      if not kept.is_on: kept.caret.dropMarks  # Marks of field without keyboard are gone on page.
    of Act.Enter: (field.is_entered, field.is_ended) = (true, kept.caret.tell)
    of Act.MarkByProgram:
      if not kept.is_on: kept.caret.greet  # Caret comes into view before marks do, as on page.
    of Act.Escape:
      kept.caret.giveBack
      fields.steps.drop kept.key
    of Act.WriteByProgram:
      fields.steps.drop kept.key
      kept.caret.edit default(Typed).insert(act.letters, bytes_most)
      field.is_ended = kept.caret.tell or field.is_ended
      return
    else: discard

    # Do act, and hand on step of undo that belongs to other field.
    let step = kept.caret.take(fields.steps, kept.key, act, pasted, bytes_most)
    if step.isSome:
      if step.get[0] == kept.key: kept.caret.edit step.get[1]
      else:
        fields.brought = step
        for other in fields.kept:
          if other.key == step.get[0]: controls.giveTo other.id


  func read(caret: Caret): Option[float] =
    ## Read number that text says, or none.
    caret.typed.text.toOpenArray(0, caret.typed.len - 1).toNumber


  func shown(kept: Kept): float =
    ## Read number from which step or drag goes on: one that text says, or 0 where it says none.
    ##   Text of program that says none, as with unit after it, stands for number of program.
    let is_endless = kept.numeral.number.isNaN or abs(kept.numeral.number) == Inf
    kept.caret.read.get(if kept.caret.isEdited or is_endless: 0.0 else: kept.numeral.number)


  func take(numeral: var Numeral, number: float) =
    ## Take number that person gives, and have program told where that is other one.
    numeral.is_told = numeral.is_told or number.isOther(numeral.number)
    numeral.number = number


  func readNumber(kept: var Kept) =
    ## Take number that text says by now, or one that stood where it says none or is as it was.
    kept.numeral.take(
      if kept.caret.isEdited: kept.caret.read.get(kept.numeral.stood) else: kept.numeral.stood
    )


  proc say(fields: var Fields, rank: int, number: float, text: string) =
    ## Put other text of number in field, as drag or program gives it.
    ##   Undo forgets field then, since each step of it leads to text that stood before.

    template kept: untyped = fields.kept[rank]
      ## Alias field, since copy of it would take memory.

    let typed = text.toTyped(text.len, text.len)
    kept.numeral.number = number
    if typed.text == kept.caret.typed.text: return
    fields.steps.drop kept.key
    kept.caret.write typed


  proc meet(fields: var Fields, rank: int, value: float) =
    ## Show number of program, where text stands for other one. Drag goes on from there.

    template numeral: untyped = fields.kept[rank].numeral
      ## Alias number of field, since copy of it would take memory.

    if numeral.number.isStanding(value): return
    fields.say(rank, value, numeral.write(value))
    if numeral.is_carried: numeral.carried = fields.kept[rank].shown


  proc endNumber(fields: var Fields, rank: int): bool =
    ## End edits of number, and tell whether they left other one than they began with.
    ##   Text that says none goes, and number that stands shows again.

    template numeral: untyped = fields.kept[rank].numeral
      ## Alias number of field, since copy of it would take memory.

    if not fields.kept[rank].caret.isChanging: return
    if fields.kept[rank].caret.read.isNone:
      fields.say(rank, numeral.number, numeral.write(numeral.number))
    discard fields.kept[rank].caret.tell
    result = numeral.number.isOther(numeral.stood)
    (numeral.stood, numeral.is_met) = (numeral.number, true)


  proc carry(fields: var Fields, rank: int, pixels: float) =
    ## Move number along with pointer, from one that its text shows.
    ##   Program gets each number that field shows, and no figure that it hides.
    ##   Back where drag began, number has all of its figures again, and field its text.

    template numeral: untyped = fields.kept[rank].numeral
      ## Alias number of field, since copy of it would take memory.

    if not numeral.is_carried:
      let typed = fields.kept[rank].caret.typed
      numeral.is_carried = true
      numeral.before = typed.text.toOpenArray(0, typed.len - 1).substr
      numeral.begun = fields.kept[rank].shown
      numeral.carried = numeral.begun
    let
      carried = numeral.carried + pixels * numeral.step / PIXELS_STEP_DRAG
      text = numeral.write(carried)
      is_back = text == numeral.write(numeral.begun)
    # Keep place of drag once program wrote both, since error there brings same move again.
    numeral.carried = carried
    numeral.take(if is_back: numeral.stood else: text.toNumber.get(carried))
    fields.say(rank, numeral.number, if is_back: numeral.before else: text)


  proc step(fields: var Fields, rank: int, is_up: bool, count = 1.0): bool =
    ## Move number by so many multiples of its step, as one act that is done, and tell whether it
    ##     did.
    ##   Text that says none counts as 0, as on page.

    template kept: untyped = fields.kept[rank]
      ## Alias field, since copy of it would take memory.

    let
      number = kept.shown
      next = number.stepped(kept.numeral.step, is_up, count)
    if next == number: return
    let text = next.toFigures(kept.numeral.step)
    kept.caret.replace(fields.steps, kept.key, text.toTyped(text.len, text.len))
    kept.numeral.take text.toNumber.get(next)
    kept.numeral.is_carried = false  # Drag that is under way begins anew from there.
    fields.endNumber(rank)


  proc answerNumber(
    fields: var Fields,
    controls: var Controls,
    rank: int,
    act: ActField,
    room: FrameLaid,
    bytes_most: int,
    field: var Field
  ) =
    ## Do to field of number what person did.

    template kept: untyped = fields.kept[rank]
      ## Alias field, since copy of it would take memory.

    case act.act
    of Act.Raise, Act.Lower:
      field.is_ended = fields.step(rank, act.act == Act.Raise) or field.is_ended
    of Act.StepByProgram:
      field.is_ended = fields.step(rank, act.by > 0, abs(act.by)) or field.is_ended
    of Act.WriteByProgram:
      let
        typed = default(Typed).insert(act.letters, bytes_most)
        number = typed.text.toOpenArray(0, typed.len - 1).toNumber
      if number.isNone: return
      # Text that shows already can hide figures of its number, so that one stays.
      if typed.text != kept.caret.typed.text:
        fields.steps.drop kept.key
        kept.caret.edit typed
        kept.numeral.take number.get
        kept.numeral.is_carried = false
      field.is_ended = fields.endNumber(rank) or field.is_ended
    of Act.Carry:
      fields.carry(rank, act.by)
      field.is_dragged = field.is_dragged or kept.numeral.is_told
    of Act.CarryEnd:
      field.is_ended = kept.isCut or field.is_ended
      (kept.numeral.is_carried, kept.numeral.stood) = (false, kept.numeral.number)
    of Act.Enter:
      field.is_entered = true
      field.is_ended = fields.endNumber(rank) or field.is_ended
    else:
      let before = kept.caret.typed.text
      fields.answer(controls, rank, act, room, bytes_most, field)
      if kept.caret.typed.text == before: return
      kept.readNumber


  proc declare(
    fields: var Fields,
    controls: var Controls,
    name: string,
    frame: FrameLaid,
    style: Style,
    index: int,
    is_enabled: bool,
    inset: float,
    is_number: bool,
    radius: float
  ): Field =
    ## Declare field among controls, and begin its answer with room that its text has.
    let press = controls.field(name, frame, index, is_enabled, is_number, radius)
    fields.begin controls
    let rank = fields.keep(name.toId(index))

    template kept: untyped = fields.kept[rank]
      ## Alias field, since copy of it would take memory.

    # Keep what declares field, and begin its answer.
    if kept.caret.is_number != is_number: kept.numeral.number = NaN  # No text stands for one yet.
    (kept.frame_last, kept.caret.is_number) = (fields.frame, is_number)
    result = Field(press: press, rank: rank, frame_told: fields.frame)
    result.frame = (frame.x + inset, frame.y, max(0.0, frame.width - 2 * inset), frame.height)

    # Lay text out anew where its style, its room or scale of screen changed.
    var style = style
    style.is_typed = true
    if kept.style != style or kept.scale != controls.scale or kept.room != result.frame.width:
      (kept.style, kept.scale, kept.room) = (style, controls.scale, result.frame.width)
      kept.is_laid = false


  proc work(
    fields: var Fields,
    controls: var Controls,
    faces: openArray[FontFace],
    is_enabled: bool,
    bytes_most: int,
    field: var Field
  ) =
    ## Answer what person did to field, each act on text that one before it left.
    let
      rank = field.rank
      is_number = fields.kept[rank].caret.is_number
      (press, room) = (field.press, field.frame)

    template kept: untyped = fields.kept[rank]
      ## Alias field, since copy of it would take memory.

    template answer(act: ActField) =
      ## Do one act, on number where field is one of numbers.
      if is_number:
        fields.answerNumber(controls, rank, act, room, bytes_most, field)
      else: fields.answer(controls, rank, act, room, bytes_most, field)

    # Take text that undo in other field brought, then do each act in order.
    if not kept.is_laid or kept.caret.isStale: kept.layOut(faces)
    var (is_acted, is_marked) = (false, false)
    if fields.brought.isSome and fields.brought.get[0] == kept.key:
      # Grey field keeps its text, and step is used up, as on page.
      if is_enabled:
        kept.caret.edit fields.brought.get[1]
        (kept.is_brought, is_marked) = (true, true)
        if is_number: kept.readNumber
      fields.brought = none((uint32, Typed))
    while true:
      let next = controls.actFirst(kept.id)
      if next.isNone: break
      let act = next.get
      if kept.caret.isStale: kept.layOut(faces)
      let marks_before = (kept.caret.typed.start, kept.caret.typed.caret)
      answer act
      is_acted = true
      # Third press and Tab mark all anew, also where all was marked.
      is_marked = is_marked or act.act in {Act.Press, Act.MarkAll} or
        (act.act == Act.MarkByProgram and act.is_marking) or (
        act.act notin {Act.MarkByProgram, Act.PressOther} and
        marks_before != (kept.caret.typed.start, kept.caret.typed.caret)
      )
      controls.dropActFirst kept.id
    if kept.caret.isStale: kept.layOut(faces)

    # Follow keyboard as it comes and goes.
    if press.is_focused and not kept.is_on and not (is_acted or kept.is_brought): kept.caret.greet
    if press.is_focused: kept.is_brought = false
    when defined(linux):
      # Give other windows what person marked, during drag too.
      if is_marked:
        let marked = kept.caret.textMarked
        if marked.len > 0: setMarkedText(cstring(marked))
    # Keyboard can come and go between two frames. Text that undo brought waits for it still.
    let is_left = kept.is_on or (kept.caret.isChanging and not kept.is_brought)
    if is_left and not press.is_focused:
      fields.steps.close
      kept.caret.leave
      let is_ended = if is_number: fields.endNumber(rank) else: kept.caret.tell
      field.is_ended = is_ended or field.is_ended
      if kept.caret.isStale: kept.layOut(faces)
    kept.is_on = press.is_focused

    # Slide text on while pointer holds marks at edge of field, or anywhere past it.
    let place = controls.place
    if kept.caret.is_held and place.isSome:
      # Count time from last frame alone, so text goes on from where it stands after pause.
      let
        is_going_on = fields.pulled.frame == fields.frame - 1
        seconds = if is_going_on: controls.now - fields.pulled.at else: 0.0
        (x, y) = place.get
      if kept.caret.pull(x - room.x, kept.line.along(room, x, y), seconds):
        fields.pulled = (fields.frame, controls.now)
        controls.pullOn


  proc stand(fields: Fields, controls: var Controls, frame: FrameLaid, field: var Field) =
    ## Say where text of field stands in its box, with its marks and its caret.

    template kept: untyped = fields.kept[field.rank]
      ## Alias field, since copy of it would take memory.

    let
      (first, last) = kept.caret.marked
      height = kept.line.height
    (field.start, field.until) = (kept.caret.typed.start, kept.caret.typed.caret)
    field.x = field.frame.x - kept.caret.slide
    # Put line in middle, at whole pixel of screen; browser counts up to there in 1/64 of one.
    let top = kept.scale * (frame.y + 0.5 * (frame.height - height))
    field.y = floor(round(64 * top) / 64 + 0.5) / kept.scale
    field.caret = (field.x, field.y, 0.0, height)
    field.marked = field.caret
    if field.press.is_focused:
      # Stand caret over its place by middle, in whole pixels of screen, and inside its room.
      let
        width = floor(WIDTH_CARET * kept.scale + 0.5) / kept.scale
        x = kept.scale * (field.x + kept.caret.xAt(kept.caret.typed.caret))
        left = floor(x - 0.5 * (WIDTH_CARET * kept.scale - 1)) / kept.scale
      field.marked.x += kept.caret.xAt(first)
      field.marked.width = kept.caret.xAt(last) - kept.caret.xAt(first)
      field.caret.x = max(field.frame.x, min(left, field.frame.x + field.frame.width - width))
      if first == last and not controls.isCaretDark: field.caret.width = width
      controls.keepArea(kept.id, (field.caret.x, field.y, width, height))


  proc text*(
    fields: var Fields,
    controls: var Controls,
    name: string,
    frame: FrameLaid,
    faces: openArray[FontFace],
    style: Style,
    text: var string,
    index = 0,
    is_enabled = true,
    inset = INSET,
    bytes_most = BYTES_TYPED - 1,
    radius = 0.0
  ): Field =
    ## Declare field of one line in this frame, and say what person does to it.
    ##   It stands among controls, and its name is one of theirs.
    ##   `radius` is that of its corners, outside which pointer meets what stands under it.
    ##   `bytes_most` is most bytes that person can bring its text to. Field takes no more than
    ##       `glazier.bytes_typed` leaves, and text of program that is longer is shown cut.
    ##     Cost: edit of such text writes it cut.
    ##   Text is laid out anew where it changed, or its style, its room or scale of screen did.
    ##     Cost: program that gives other font faces under same style changes that style once.
    result = fields.declare(
      controls, name, frame, style, index, is_enabled, inset, is_number = false, radius = radius
    )

    template kept: untyped = fields.kept[result.rank]
      ## Alias field, since copy of it would take memory.

    # Take text of program, where it is other one than field left.
    let given = text.toTyped(text.len, text.len)
    if given.text != kept.caret.typed.text:
      fields.steps.drop kept.key
      kept.caret.write given

    # Answer person, and give program text that they left.
    fields.work(controls, faces, is_enabled, bytes_most, result)
    if kept.caret.typed.text != given.text:
      text = kept.caret.typed.text.toOpenArray(0, kept.caret.typed.len - 1).substr
      result.is_changed = true
    fields.stand(controls, frame, result)


  proc number*(
    fields: var Fields,
    controls: var Controls,
    name: string,
    frame: FrameLaid,
    faces: openArray[FontFace],
    style: Style,
    value: var float,
    write: proc(number: float): string,
    step = 1.0,
    index = 0,
    is_enabled = true,
    inset = INSET,
    radius = 0.0
  ): Field =
    ## Declare field of number in this frame, and say what person does to it.
    ##   `radius` is that of its corners, as in `text`.
    ##   `write` gives text of number, which has to say number as field takes it: digits, sign,
    ##       point and power of ten. Word of unit stands beside field, and not in it.
    ##     It is asked where number changed, and twice for each move of drag.
    ##     So program that changes its language gives field other name, or old words stay.
    ##     Text is read with point in every language: `0,5` loses its comma and says 5.
    ##   Program that takes typed number only once it is done leaves `value` alone. It takes
    ##       `number` of answer where `is_dragged` or `is_ended`.
    ##   Program can hold number to bounds after `is_changed`, and field shows what it made of it:
    ##       at once during drag, and once edits end where person types. Drag goes on from there.
    ##   Text that person typed stays while program holds that number, with each figure of it.
    ##     So number that is undone as text comes back with figures of its text alone.
    result = fields.declare(
      controls, name, frame, style, index, is_enabled, inset, is_number = true, radius = radius
    )

    template kept: untyped = fields.kept[result.rank]
      ## Alias field, since copy of it would take memory.

    doAssert step > 0 and step < Inf, &"Step of number must be over zero and finite; got `{step}`."

    # Take number of program, unless person is in field, whose text is theirs until edits end.
    (kept.numeral.step, kept.numeral.write) = (step, write)
    if (not kept.is_on or kept.numeral.is_met) and not kept.caret.isChanging:
      fields.meet(result.rank, value)
      if not kept.numeral.is_carried: kept.numeral.stood = value
    kept.numeral.is_met = false
    let stood = kept.numeral.stood

    # Answer person, and give program number that they left.
    #   It has number already as edits end, and can show other one of its own under this name then.
    fields.work(controls, faces, is_enabled, BYTES_TYPED - 1, result)
    let is_answering = kept.numeral.is_told or result.is_ended
    if kept.numeral.is_told:
      result.is_changed = kept.numeral.number.isOther(value)
      value = kept.numeral.number
      kept.numeral.is_told = false
    # Steps up and down between two frames end at number that stood before both.
    if result.is_ended: result.is_ended = kept.numeral.stood.isOther(stood)
    result.number = kept.numeral.number
    if is_answering: controls.pullOn  # Program can take it now, or answer by other number.
    elif not kept.is_on:
      # Show number of program at once where person left field that they only looked into.
      fields.meet(result.rank, value)
      if kept.caret.isStale: kept.layOut(faces)
    fields.stand(controls, frame, result)
else:
  const REFUSAL = "Page has fields of its browser; listen to events of its `<input>`."
    ## Say what page does in place of this.

  type Fields* = object  ## Define fields, which page has no need of.

  proc text*(
    fields: var Fields;
    controls: var Controls;
    name: string;
    frame, faces, style, text: auto;
    index = 0;
    is_enabled = true;
    inset = 0.0;
    bytes_most = 0;
    radius = 0.0
  ): bool {.error: REFUSAL.}
    ## Refuse on page.

  proc number*(
    fields: var Fields;
    controls: var Controls;
    name: string;
    frame, faces, style, value, write: auto;
    step = 1.0;
    index = 0;
    is_enabled = true;
    inset = 0.0;
    radius = 0.0
  ): bool {.error: REFUSAL.}
    ## Refuse on page.
