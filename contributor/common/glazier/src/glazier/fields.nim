## Give window fields that person types text into, which answer as those of page do.
##   Browser gives page its fields. Window has none, so this one holds what person types there.
##   Nothing is drawn here: each answer says where text, its marks and its caret stand.
##     Program draws them, inside `pane.cut(field.frame)`, in looks of its own.
##   `controls.nim` says who has keyboard, `carets.nim` what each act does, and `typing.nim` what
##       one word is, and what one undo takes back.
##   Text stays with program: field reads it in each frame, and writes it where person changed it.
##     Program that writes it too wins: caret then goes to its end, and undo forgets that field.
##   One undo serves all fields of `Fields`, as page has one for all of its own.
##     Undo that leads to other field gives it keyboard, and text comes back in next frame.
##   Cost: text of field is laid out at each key, which takes time of its letters.
##   Left out: letters that person composes stand in window of system until they are whole.
##   Page has fields of its browser, so each routine here fails its build there.

{.experimental: "strictFuncs".}

import ./controls


when not defined(js):
  import std/[math, options, sequtils]

  import ./controls {.all.}
  import ./[carets, extents, glyphs, lines, sdl3, texts, typing]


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
      is_changed*: bool  ## Tell whether person changed text, which program has now.
      is_ended*: bool
        ## Tell whether they entered or left it with other text than it had, so undo of program
        ##     takes back that whole.
      is_entered*: bool  ## Tell whether they pressed Enter, whatever text it has.
      rank: int  ## Say where `Fields` keeps its line.
      frame_told: int  ## Count frame that it is of.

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


  func isEditCut*(fields: Fields, controls: Controls): bool =
    ## Tell whether field left in last frame, while person had changed its text and not ended that.
    ##   No frame declares it then, so none can tell its end. Ask after `finish`, and keep step.
    let framed = controls.framed
    fields.kept.anyIt(it.frame_last in framed.prev..<framed.last and it.caret.isEdited)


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
    let top = room.y + 0.5 * (room.height - line.height)
    if y < top: -Inf
    elif y >= top + line.height: Inf
    else: x - room.x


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
    else: discard

    # Do act, and hand on step of undo that belongs to other field.
    let step = kept.caret.take(fields.steps, kept.key, act, pasted, bytes_most)
    if step.isSome:
      if step.get[0] == kept.key: kept.caret.edit step.get[1]
      else:
        fields.brought = step
        for other in fields.kept:
          if other.key == step.get[0]: controls.giveTo other.id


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
    bytes_most = BYTES_TYPED - 1
  ): Field =
    ## Declare field of one line in this frame, and say what person does to it.
    ##   It stands among controls, and its name is one of theirs.
    ##   `bytes_most` is most bytes that person can bring its text to. Field takes no more than
    ##       `glazier.bytes_typed` leaves, and text of program that is longer is shown cut.
    ##     Cost: edit of such text writes it cut.
    ##   Text is laid out anew where it changed, or its style, its room or scale of screen did.
    ##     Cost: program that gives other font faces under same style changes that style once.
    let press = controls.field(name, frame, index, is_enabled)
    fields.begin controls
    let rank = fields.keep(name.toId(index))

    template kept: untyped = fields.kept[rank]
      ## Alias field, since copy of it would take memory.

    # Begin answer with room that text has.
    kept.frame_last = fields.frame
    result = Field(press: press, rank: rank, frame_told: fields.frame)
    result.frame = (frame.x + inset, frame.y, max(0.0, frame.width - 2 * inset), frame.height)

    # Take text of program, where it is other one than field left.
    var style = style
    style.is_typed = true
    let given = text.toTyped(text.len, text.len)
    if given.text != kept.caret.typed.text:
      fields.steps.drop kept.key
      kept.caret.write given
    if kept.style != style or kept.scale != controls.scale or kept.room != result.frame.width:
      (kept.style, kept.scale, kept.room) = (style, controls.scale, result.frame.width)
      kept.is_laid = false
    if not kept.is_laid or kept.caret.isStale: kept.layOut(faces)

    # Answer what person did, each act on text that one before it left.
    var (is_acted, is_marked) = (false, false)
    if fields.brought.isSome and fields.brought.get[0] == kept.key:
      # Grey field keeps its text, and step is used up, as on page.
      if is_enabled:
        kept.caret.edit fields.brought.get[1]
        (kept.is_brought, is_acted, is_marked) = (true, true, true)
      fields.brought = none((uint32, Typed))
    for act in controls.actsOn(kept.id):
      if kept.caret.isStale: kept.layOut(faces)
      let marks_before = (kept.caret.typed.start, kept.caret.typed.caret)
      fields.answer(controls, rank, act, result.frame, bytes_most, result)
      is_acted = true
      # Third press and Tab mark all anew, also where all was marked.
      is_marked = is_marked or act.act in {Act.Press, Act.MarkAll} or (
        act.act notin {Act.MarkByProgram, Act.PressOther} and
        marks_before != (kept.caret.typed.start, kept.caret.typed.caret)
      )
    controls.dropActs kept.id
    if kept.caret.isStale: kept.layOut(faces)

    # Follow keyboard as it comes and goes.
    if press.is_focused and not kept.is_on and not (is_acted or kept.is_brought): kept.caret.greet
    if press.is_focused: kept.is_brought = false
    when defined(linux):
      # Give other windows what person marked, during drag too.
      if is_marked:
        let marked = kept.caret.textMarked
        if marked.len > 0: setMarkedText(cstring(marked))
    if kept.is_on and not press.is_focused:
      fields.steps.close
      kept.caret.leave
      result.is_ended = kept.caret.tell or result.is_ended
    kept.is_on = press.is_focused

    # Slide text on while pointer holds marks at edge of field, or anywhere past it.
    let place = controls.place
    if kept.caret.is_held and place.isSome:
      # Count time from last frame alone, so text goes on from where it stands after pause.
      let
        is_going_on = fields.pulled.frame == fields.frame - 1
        seconds = if is_going_on: controls.now - fields.pulled.at else: 0.0
        (x, y) = place.get
      if kept.caret.pull(x - result.frame.x, kept.line.along(result.frame, x, y), seconds):
        fields.pulled = (fields.frame, controls.now)
        controls.pullOn

    # Give program text that person left.
    if kept.caret.typed.text != given.text:
      text = kept.caret.typed.text.toOpenArray(0, kept.caret.typed.len - 1).substr
      result.is_changed = true

    # Say where all of it stands.
    let
      (first, last) = kept.caret.marked
      height = kept.line.height
    result.x = result.frame.x - kept.caret.slide
    # Put line in middle, at whole pixel of screen; browser counts up to there in 1/64 of one.
    let top = kept.scale * (frame.y + 0.5 * (frame.height - height))
    result.y = floor(round(64 * top) / 64 + 0.5) / kept.scale
    result.caret = (result.x, result.y, 0.0, height)
    result.marked = result.caret
    if press.is_focused:
      # Stand caret over its place by middle, in whole pixels of screen, and inside its room.
      let
        width = floor(WIDTH_CARET * kept.scale + 0.5) / kept.scale
        x = kept.scale * (result.x + kept.caret.xAt(kept.caret.typed.caret))
        left = floor(x - 0.5 * (WIDTH_CARET * kept.scale - 1)) / kept.scale
      result.marked.x += kept.caret.xAt(first)
      result.marked.width = kept.caret.xAt(last) - kept.caret.xAt(first)
      result.caret.x = max(result.frame.x, min(left, result.frame.x + result.frame.width - width))
      if first == last and not controls.isCaretDark: result.caret.width = width
      controls.keepArea(kept.id, (result.caret.x, result.y, width, height))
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
    bytes_most = 0
  ): bool {.error: REFUSAL.}
    ## Refuse on page.
