## Keep each text that panels write in one frame, and mark it by mouse as page does.
##
## Page marks by browser's own, which knows each text. Here `controls.writeAt` tells each line.
##   Rule of marks is core's (`marking.nim`); this measures lines and letters, draws and copies.
## Lines are gathered in frames that need them alone: button is down, key asked, or log is kept.
##   Marks that stand cost one compare for each text, and no mark costs one test.
##   Cost: mark shows one frame after press, 8 ms at 120 frames, since panels write before it.
## Each text is named by its place: part of panels, object of its row, and count of texts there.
##   So marks stand while list scrolls or changes, and while section that holds them is shut.
##   Words of controls are left out by their kind. Row that is button itself says so (`hideTexts`).

{.experimental: "strictFuncs".}

import std/[math, options]

import ../pga_visualiser/[look, marking, mesh]
import ./gui



#[ Types and Constants ]#

const
  LINES_MOST = 1024  ## Hold as many lines; full panel writes some hundred, and rest mark nothing.
  BYTES_MOST = 48 * 1024  ## Hold their letters.
  ALPHA_MARK = 0.43'f32  ## Lay accent behind letters so, as `::selection` of page does.
  CONTROLS_MARKED = {
    Control.CellName, Control.FieldName, Control.Figure, Control.FigureMuted, Control.FigureName,
    Control.FigureNote, Control.FigureWhere, Control.HelpAction, Control.HelpNote,
    Control.HelpOutcome, Control.HelpTouch, Control.Legend, Control.LegendAxis,
    Control.LegendFigure, Control.Note, Control.ObjectLine, Control.ObjectName, Control.Reading,
    Control.Shown,
  }
    ## Name kinds of text that person marks. Each other kind is word of control, or stands on scene.
  CONTROLS_ROW = {Control.ObjectLine, Control.ObjectName}
    ## Name kinds of text that row shows while it is shut.
  CONTROLS_CUT = {Control.ObjectName}
    ## Name kinds whose box cuts what runs past it, so that marks end at their last letter.

type
  PartTold* {.pure.} = enum  ## Define parts of panels, in order that page reads them.
    Help, Apply, Diagnostics, Objects, View

  LineWritten = object  ## Define one line as panel wrote it.
    place: Place  ## Name text and byte that line starts at.
    count: int  ## Count its bytes.
    start: int  ## Say where they stand in store.
    control: Control

  View* = tuple[x, y, width, height: float]  ## Define what panel, or its rows, shows of itself.



#[ State ]#

# Mutable, since texts are told one by one as panels are laid out, and marks outlive frame.
var
  MARKS: Marking
  ENDS_MARKED: Ends  ## Hold what is marked through one frame, so each text asks for no more.
  IS_MARKED = false
  IS_GATHERED = false  ## Tell whether this frame keeps its lines.
  IS_HIDDEN = false  ## Tell whether texts are words of row that is button.
  IS_PRESS_FREE = false  ## Tell whether press fell on control that lets mark start there.
  IS_ALL_ASKED, IS_COPY_ASKED = false
  PANEL_MARKED = PartTold.Help  ## Say where mark under way goes on: `Help`, or any part of drawer.
  IS_MARKING = false  ## Tell whether button that began mark is still down.
  SECONDS_LAST = 0.0  ## Remember when last frame was, since drag scrolls by time.
  PART_HERE = PartTold.Help
  (HANDLE_HERE, ROW_HERE) = (HANDLE_NONE, -1)
  IS_ROW_FAR = false  ## Tell whether that row stands so far out of view that page would write none.
  (TOP_LINE, HEIGHT_LINE) = (0.0, 0.0)
    ## Hold line box of next line, where letters of other font face make it taller than its kind.
  IS_JOINED = false  ## Tell whether next text goes on in line of this one, with no blank to mark.
  COUNTS: array[PartTold, int]  ## Count texts of each part outside rows.
  COUNT_ROW = 0
  PLACE_LAST: Place  ## Name text told last, which next line can go on with.
  LINES: array[LINES_MOST, Line]
  WRITTEN: array[LINES_MOST, LineWritten]
  COUNT_LINES = 0
  LETTERS: array[BYTES_MOST, char]
  COUNT_LETTERS = 0



#[ Telling ]#

proc widthLine*(control: Control; text: cstring; count = -1; is_start = false): float =
  ## Measure one line of text, or its first `count` bytes; `is_start` as `gui.lineWidth` has it.
  let look = LUT_LOOK_BY_CONTROL[control]
  float(gui.lineWidth(
    look.face, cfloat(look.size), cfloat(look.spaced), look.is_upper, text, cint(count), is_start
  ))


proc enterPart*(part: PartTold) = (PART_HERE, HANDLE_HERE, ROW_HERE) = (part, HANDLE_NONE, -1)
  ## Say which part writes texts from here on.


proc enterRow*(handle, row: int; is_far = false) =
  ## Say which object of list writes texts from here on, and where its row stands.
  ##   Row that is far gives its name and figure alone, though window lays its open form out.
  (HANDLE_HERE, ROW_HERE, COUNT_ROW, IS_ROW_FAR) = (handle, row, 0, is_far)


proc leaveRow*() = (HANDLE_HERE, ROW_HERE, IS_ROW_FAR) = (HANDLE_NONE, -1, false)
  ## Give texts from here on to list itself.


template hideTexts*(is_button: bool, texts: untyped) =
  ## Write texts of row, and mark none of them where row is button.
  let was_hidden = IS_HIDDEN
  IS_HIDDEN = was_hidden or is_button
  texts
  IS_HIDDEN = was_hidden


proc standLine*(top, height: float) = (TOP_LINE, HEIGHT_LINE) = (top, height)
  ## Say how tall next line stands, where its kind does not tell: marks fill whole line.


proc joinLine*() = IS_JOINED = true
  ## Say that text after next line goes on in same line: marks that pass from one to other leave
  ##     room between them unmarked, as browser does.


proc freePress*() = IS_PRESS_FREE = true
  ## Let press on control begin mark too, as on name of object, which page marks.


proc drawMarked(control: Control; x, top: float; text: cstring; first, count: int) =
  ## Draw wash of accent behind letters that marks take of line.
  let
    look = LUT_LOOK_BY_CONTROL[control]
    (start, stop) = ENDS_MARKED.within(PLACE_LAST, high(int) div 2)
    from_line = text.toOpenArray(0, count - 1).toLetter(max(start - first, 0))
    to_line = text.toOpenArray(0, count - 1).toLetter(min(stop - first, count))
    is_past = stop > first + count and control notin CONTROLS_CUT and not IS_JOINED
  if from_line >= to_line and not (is_past and start < first + count): return
  let
    left = x + control.widthLine(text, from_line, is_start = true)
    # Browser cuts width of blank down to its unit, where widths of text are brought up to it.
    blank = if is_past: control.widthLine(" ") - 1.0 / unitsLayout() else: 0.0
    right = floor((x + control.widthLine(text, to_line) + blank) * scaleScreen() + 0.5) /
        scaleScreen()
    accent = LUT_RGBA_BY_TONE[Tone.Accent]
    (top_line, height_line) =
      if HEIGHT_LINE > 0.0: (TOP_LINE, HEIGHT_LINE) else: (top - look.leading, look.heightLine)
  gui.lookPause(true)  # Browser's log names no box for marks; pictures hold them.
  gui.plate(
    cfloat(left), cfloat(top_line), cfloat(right - left), cfloat(height_line), 0.0,
    [accent.red, accent.green, accent.blue, ALPHA_MARK], default(Channels), 0, 1.0,
  )
  gui.lookPause(false)


proc tellLine*(
  control: Control; x, top: float; text: cstring; count: int; first = 0; count_shown = high(int)
) =
  ## Take line that panel is about to write, and draw marks behind it.
  ##   `first` counts bytes of its text before it; zero begins next text.
  ##   `count_shown` counts those that stand there, where box cuts rest: marks take them all.
  ##   `top` is that of its letters' box, as `writeAt` takes it.
  if not (IS_MARKED or IS_GATHERED): return
  let count = if count < 0: text.len else: count
  if IS_HIDDEN or control notin CONTROLS_MARKED or (IS_ROW_FAR and control notin CONTROLS_ROW) or
      text.toOpenArray(0, count - 1).isBlank:
    (HEIGHT_LINE, IS_JOINED) = (0.0, false)
    return
  if first == 0:
    let index = if HANDLE_HERE == HANDLE_NONE: COUNTS[PART_HERE] else: COUNT_ROW
    if HANDLE_HERE == HANDLE_NONE: inc COUNTS[PART_HERE]
    else: inc COUNT_ROW
    PLACE_LAST = Place(part: int(ord(PART_HERE)), handle: HANDLE_HERE, row: ROW_HERE, index: index)
  if IS_MARKED: control.drawMarked(x, top, text, first, min(count, count_shown))
  (HEIGHT_LINE, IS_JOINED) = (0.0, false)
  if not IS_GATHERED or COUNT_LINES == LINES_MOST or COUNT_LETTERS + count > BYTES_MOST: return

  # Keep letters, since panel can write them from frame of its own routine.
  var place = PLACE_LAST
  place.at = first
  WRITTEN[COUNT_LINES] =
    LineWritten(place: place, count: count, start: COUNT_LETTERS, control: control)
  LINES[COUNT_LINES] = Line(
    left: x, top: top, width: control.widthLine(text, count),
    height: LUT_LOOK_BY_CONTROL[control].height,
  )
  copyMem(addr LETTERS[COUNT_LETTERS], text, count)
  COUNT_LETTERS += count
  inc COUNT_LINES



#[ Marks ]#

proc isMarked*(): bool = IS_MARKED
  ## Tell whether anything is marked outside fields.


proc askAll*() = IS_ALL_ASKED = true
  ## Mark each text of panels, once this frame has written them.


proc askCopy*() = IS_COPY_ASKED = true
  ## Copy what is marked, likewise.


proc leavePart*(part: PartTold) = MARKS.leave(int(ord(part)))
  ## Drop marks that end in part, as row of it unfolds and counts texts after it anew.


proc openTexts*(handles: openArray[int], head: Option[Head]) =
  ## Begin frame: no text is told yet, and marks follow rows of their objects.
  ##   `handles` are those of list from last row up, under `head` where one stands.
  ##   List is searched only for object that left row it was in, since list can hold thousands.
  let row_last = handles.high + int(head.isSome)
  for place in MARKS.rows:
    if place.handle < HANDLE_NONE:
      let is_standing = head.isSome and head.get.toHandle == place.handle
      MARKS.follow(place.handle, if is_standing: 0 else: -1)
      continue
    let position = row_last - place.row
    if position in 0..handles.high and handles[position] == place.handle: continue
    let moved = handles.find(place.handle)
    MARKS.follow(place.handle, if moved < 0: -1 else: row_last - moved)
  if gui.isFieldTyped(): MARKS.drop()
  (ENDS_MARKED, IS_MARKED) = (MARKS.ends, MARKS.isStanding)
  IS_GATHERED = IS_ALL_ASKED or IS_COPY_ASKED or IS_MARKING or gui.isKept() or
      gui.countPresses() > 0
  (COUNTS, COUNT_LINES, COUNT_LETTERS) = (default(array[PartTold, int]), 0, 0)
  (IS_PRESS_FREE, IS_JOINED, HEIGHT_LINE) = (false, false, 0.0)


func isHelp(written: LineWritten): bool = written.place.part == int(ord(PartTold.Help))
  ## Tell which panel wrote line.


proc letterNearest(index: int, x: float): int =
  ## Count bytes of line before place between two letters that stands nearest to `x`.
  let written = WRITTEN[index]
  var
    at = 0
    least = Inf
  while at <= written.count:
    let apart = abs(
      LINES[index].left +
      written.control.widthLine(cast[cstring](addr LETTERS[written.start]), at) - x
    )
    if apart < least: (result, least) = (at, apart)
    inc at
    while at < written.count and (uint8(LETTERS[written.start+at]) and 0xC0'u8) == 0x80'u8: inc at


proc lineMeant(x, y: float; view: View): int =
  ## Find line of panel that pointer means, held to what panel shows; -1 where it wrote none.
  # Lines of one panel stand together, since each writes its texts in one go.
  var (first, last) = (-1, -1)
  for index in 0..<COUNT_LINES:
    if WRITTEN[index].isHelp == (PANEL_MARKED == PartTold.Help):
      if first < 0: first = index
      last = index
  if first < 0: return -1
  first + LINES.toOpenArray(first, last).nearest(
    clamp(x, view.x, view.x + view.width), clamp(y, view.y, view.y + view.height)
  )


proc taken(index: int; x: float; grain: Grain): Ends =
  ## Read what press or move takes in line, whole by grain.
  ##   Word and text can run past their line, so lines of one text are joined first.
  let place = WRITTEN[index].place
  var
    text: array[1024, char]
    length = 0
  for other in 0..<COUNT_LINES:
    let written = WRITTEN[other]
    if not written.place.isSame(place): continue
    for at in 0..<written.count:
      if written.place.at + at < text.len: text[written.place.at+at] = LETTERS[written.start+at]
    # Blank that line broke at is written nowhere.
    if length in 1 ..< min(written.place.at, text.len): text[length] = ' '
    length = min(written.place.at + written.count, text.len)
  let (first, last) = grown(
    text.toOpenArray(0, length - 1), place.at + letterNearest(index, x), grain,
    as_windows = defined(windows),
  )
  result = [place, place]
  (result[0].at, result[1].at) = (first, last)


proc endsMarked*(): Ends = ENDS_MARKED
  ## Read what is marked in this frame.


proc textsTold*(): seq[Copied] =
  ## Give each text that marks reach into, whole, and where it stands.
  ##   On heap, since person asks for it once in while.
  for index in 0..<COUNT_LINES:
    let
      written = WRITTEN[index]
      (first, last) = ENDS_MARKED.within(written.place.start, high(int) div 2)
    if first >= last: continue
    if written.place.at == 0:
      result.add Copied(place: written.place, first: LINES[index])
    elif result.len == 0 or not result[^1].place.isSame(written.place): continue
    # Blank that line broke at is written nowhere.
    if result[^1].text.len < written.place.at: result[^1].text.add ' '
    for at in 0..<written.count: result[^1].text.add LETTERS[written.start+at]
    result[^1].last = LINES[index]


func toLogged*(text: string): string =
  ## Write copied text on one line, for log that is compared with page's.
  for letter in text:
    result.add (case letter
      of '\n': "⏎"
      of '\t': "⇥"
      else: $letter)


proc settleTexts*(
  view_help, view_rows_help, view_drawer: View, now: float
): tuple[is_copied, is_chosen: bool] =
  ## End frame: take press, move and keys by lines it wrote; say what its marks are wanted for.
  ##   `is_copied` is for clipboard, where asked. `is_chosen` is for what X11 hands to middle
  ##     button, as button that marked goes up.
  ##   Press that control took begins no mark, and keeps one that stands, as on page.
  let
    (x, y) = (float(gui.pointerX()), float(gui.pointerY()))
    sheet = gui.sheetPressed(IS_PRESS_FREE)
    count = gui.countPresses()
    seconds = now - SECONDS_LAST
  SECONDS_LAST = now
  var is_ended = false
  template lineUnder(): int =
    ## Find line that pointer means in panel where mark goes on; routine would allocate each frame.
    lineMeant(x, y, if PANEL_MARKED == PartTold.Help: view_help else: view_drawer)
  if count > 0 and sheet in [cint(ord(Sheet.HelpPanel)), cint(ord(Sheet.Drawer))]:
    PANEL_MARKED = if sheet == cint(ord(Sheet.Drawer)): PartTold.Objects else: PartTold.Help
    IS_MARKING = true
    gui.markGrab()
    let
      is_stretching = gui.isShiftHeld()
      grain = if is_stretching: MARKS.grain else: Grain(min(count, 3) - 1)
      index = lineUnder()
    if index >= 0: MARKS.press(index.taken(x, grain), grain, is_stretching)
  elif IS_MARKING:
    is_ended = not gui.isPressHeld()
    let index = lineUnder()
    if index >= 0: MARKS.stretch(index.taken(x, MARKS.grain))
    IS_MARKING = not is_ended
    if IS_MARKING:
      let view = if PANEL_MARKED == PartTold.Help: view_rows_help else: view_drawer
      gui.markScroll(cint(MARKS.scrolled(y, view.y, view.height, seconds)))
  if IS_ALL_ASKED: MARKS.takeAll()
  (ENDS_MARKED, IS_MARKED) = (MARKS.ends, MARKS.isStanding)
  result = (IS_COPY_ASKED and IS_MARKED, is_ended and IS_MARKED)
  (IS_ALL_ASKED, IS_COPY_ASKED) = (false, false)
