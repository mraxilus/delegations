## Show beside picture what page shows there: where time goes, and each control of picture.
##   Controls answer pointer, finger and keys as those of page do, by `glazier/controls`.
##     Words, colours and order are those of page, so person who knows one knows other.
##   List of stages stands at top and controls scroll under it, so cost stays in view while person
##       picks fault. Low panel has no room for that, and list scrolls away with rest.
##     List keeps one row for each stage that window can run, so no control moves under pointer.
##   Panel changes nothing itself: it says what person asked for, and window does it after frame.
##     Reason: change of picks begins new tally, which no stage of old one may outlive.
##   Cost: size of each box stands here, where page leaves it to flow of browser.
##   Not here yet: curve, census, settings as text, line that person types, and words said aloud.

{.experimental: "strictFuncs".}

import std/[math, options]

import glazier/[acts, controls, panes, windows]

import ../src/works except Colour  # That of window is meant here.
import ./[
  counts,
  looks_window,
  picks,
  shown,
  texts_window,
  timeline,
  undo_window,
]


const  #  Fix sizes in pixels of layout, as style sheet of page has them.
  WIDTH_PANEL* = 372.0  ## Give width of panel beside picture.
  HEIGHT_LEAST* = 240.0  ## Give least height of panel under picture, which shows two rows of it.
  HEIGHT_SPLIT = 560.0  ## Give least height of panel whose list of stages stays at its top.
  WIDTH_CONTENT = 640.0  ## Bound width of what panel holds, as line of text has to stay short.
  EDGE = 20.0  ## Leave so much between edge of panel and what it holds.
  GAP_PART = 24.0  ## Leave so much between two parts.
  GAP = 8.0  ## Leave so much between two things of one part.
  HEIGHT_BUTTON = 44.0  ## Give least height of button, so that finger finds it.
  HEIGHT_SMALL = 32.0  ## Give that of choice of language.
  HEIGHT_TICK = 40.0  ## Give that of row of fault.
  HEIGHT_ROW = 20.0  ## Give that of row of list.
  WIDTH_FIGURE = 72.0  ## Give width of column of times.
  SIDE_TICK = 18.0  ## Give side of box of fault.
  SIDE_THUMB = 16.0  ## Give width of handle of slider, as `glazier/controls` takes it.
  STEP_SLIDER = 0.005  ## Move slider by this at each arrow, as `step` of page does.
  STAGES_WINDOW = [
    StageShown(Stage.Compute), Stage.Light, Stage.Colour, Stage.Census, Stage.Canvas, Stage.Keep,
    Stage.Report,
  ]  ## Hold each stage that window can run, in order of list of page.

type  #  Define where panel stands, and what it takes, gives and keeps.
  Placed* = object  ## Define boxes of window, in pixels of layout.
    picture*: FrameLaid  ## Hold largest square that fits in its room.
    room*: FrameLaid  ## Hold part of window beside panel.
    panel*: FrameLaid

  TimesFrame* = object  ## Define times since pick, in milliseconds.
    whole*: float  ## Hold mean of whole frame.
    mean*, longest*: array[StageShown, float]

  Shown* = object  ## Define what panel shows.
    picks*: Picks
    language*: Language
    is_paused*: bool
    figures*: Option[TimesFrame]  ## Hold none until frames enough came since pick.

  Asked* = object  ## Define what person asked for in this frame.
    picks*: Option[Picks]
    place*: Option[float]  ## Hold place of slider that moved.
    is_turned*: bool  ## Tell whether act at slider ended, so undo takes back whole of it.
    is_switched*: bool  ## Tell whether motion stops or starts.
    language*: Option[Language]  # Choice among languages.
    way*: Option[Way]  # For `undo_window`.

  Panel* = object  ## Define panel: its controls, its ink, and where next thing stands.
    controls*: Controls
    pane: Pane
    shown: Shown
    top, height: float  ## Hold how far its rows went, and how tall they are.
    is_grown: bool  ## Tell whether last frame laid them by other height.
    left, right, x, y, foot: float  ## Hold edges of flow, its place, and foot of its row.
    list: FrameLaid  ## Hold box of list that stays over controls, of no height where it scrolls.


func place*(size: windows.Extent): Placed =
  ## Place panel beside picture, or under it, whichever leaves picture larger.
  let
    (width, height) = (float(size.width), float(size.height))
    (side_beside, side_over) = (min(height, width - WIDTH_PANEL), min(width, height - HEIGHT_LEAST))
  if side_beside >= side_over:
    result.room = (0.0, 0.0, width - WIDTH_PANEL, height)
    result.panel = (width - WIDTH_PANEL, 0.0, WIDTH_PANEL, height)
  else:
    result.room = (0.0, 0.0, width, side_over)
    result.panel = (0.0, side_over, width, height - side_over)
  let (room, side) = (result.room, max(side_beside, side_over))
  result.picture = ((room.width - side) / 2, (room.height - side) / 2, side, side)


proc initPanel*(): Panel = Panel(pane: initPane())
  ## Make panel for window that stands open.


template hue(panel: Panel, name: Hue): Colour = LUT_HUES_BY_WORK[panel.shown.picks.work][name]
  ## Give colour of page, as picked picture has it.


proc words(panel: Panel, message: Message): string = message.words(panel.shown.language)
  ## Give words of message in language that window shows.



#[ Flow ]#

func begin(panel: var Panel; frame: FrameLaid; top: float) =
  ## Begin to set things under each other in box, first one at top.
  let width = min(frame.width - 2 * EDGE, WIDTH_CONTENT)
  panel.left = frame.x + (frame.width - width) / 2
  panel.right = panel.left + width
  (panel.x, panel.y, panel.foot) = (panel.left, top, top)


func wrap(panel: var Panel, gap = GAP) =
  ## Go on under what stands in row.
  (panel.x, panel.y) = (panel.left, panel.foot + gap)
  panel.foot = panel.y


func room(panel: var Panel; width, height: float): FrameLaid =
  ## Give box of next thing: in row where it fits there, and else under it.
  if panel.x > panel.left and panel.x + width > panel.right: panel.wrap
  result = (panel.x, panel.y, width, height)
  panel.x += width + GAP
  panel.foot = max(panel.foot, panel.y + height)


proc write(panel: var Panel; words: string; look: Look; hue = Hue.Ink; gap = GAP) =
  ## Write text over whole width, and go on under it.
  let
    text = words.lay(look, panel.right - panel.left)
    box = panel.room(panel.right - panel.left, text.height)
  panel.pane.put(text, box.x, box.y, panel.hue(hue))
  panel.wrap(gap)



#[ Controls ]#

proc addRing(panel: var Panel; frame: FrameLaid; radius: float) =
  ## Draw ring around control that keys go to, as `:focus-visible` of page does.
  const far = 5.0  # Ring is 2 pixels thick, and stands 3 away, so gap of 8 leaves room for it.
  panel.pane.addBox(
    (frame.x - far, frame.y - far, frame.width + 2 * far, frame.height + 2 * far),
    StyleBox(radius: radius + far, border: panel.hue(Hue.Accent), thickness: 2),
  )


proc press(
  panel: var Panel;
  name, words: string;
  kind = KindControl.Button;
  index = 0;
  is_enabled = true;
  is_chosen = false;
  is_small = false
): bool =
  ## Show button, or one of several choices that looks as one, and tell whether it was pressed.
  ##   Words that are longer than panel break, and button grows.
  let
    look = (if is_small: Look.Row elif is_chosen: Look.Chosen else: Look.Choice)
    pad = (if is_small: 13.0 else: 19.0)
    text = words.lay(look, panel.right - panel.left - 2 * pad)
    least = (if is_small: HEIGHT_SMALL else: HEIGHT_BUTTON)
    frame = panel.room(text.width + 2 * pad, max(least, text.height + 2 * GAP))
    answer = panel.controls.press(name, frame, kind, index, is_enabled, is_chosen)
    radius = min(frame.height / 2, HEIGHT_BUTTON / 2)
    edge = (if is_chosen or answer.is_over: Hue.Accent else: Hue.Line)
  var style = StyleBox(radius: radius, thickness: 1)
  if is_enabled: style.border = panel.hue(edge)
  if is_chosen: style.ground = panel.hue(Hue.Accent)
  elif answer.is_held: style.ground = panel.hue(Hue.Raised)
  panel.pane.addBox(frame, style)
  if answer.is_ringed: panel.addRing(frame, radius)
  let ink = (if is_chosen: Hue.OnAccent elif is_enabled: Hue.Ink else: Hue.Soft)
  panel.pane.put(text, frame.x + pad, frame.y + (frame.height - text.height) / 2, panel.hue(ink))
  answer.is_pressed


proc slide(panel: var Panel, name: string, value: float): Slide =
  ## Show slider over whole width, and give what person does to it.
  const thickness = 6.0
  let frame = panel.room(panel.right - panel.left, HEIGHT_SMALL)
  result = panel.controls.slide(
    name, frame, value, least = 0, most = 1, step = STEP_SLIDER, thumb = SIDE_THUMB)
  let middle = frame.y + frame.height / 2
  for (width, hue) in [(frame.width, Hue.Line), (result.middle - frame.x, Hue.Accent)]:
    panel.pane.addBox(
      (frame.x, middle - thickness / 2, width, thickness), panel.hue(hue), thickness / 2)
  let thumb = (result.middle - SIDE_THUMB / 2, middle - SIDE_THUMB / 2, SIDE_THUMB, SIDE_THUMB)
  panel.pane.addBox(thumb, panel.hue(Hue.Accent), SIDE_THUMB / 2)
  if result.press.is_ringed: panel.addRing(frame, GAP)
  panel.wrap


proc addMark(panel: var Panel; frame: FrameLaid; is_chosen: bool) =
  ## Draw box of fault, with hook in it where that one is planted.
  let (x, y) = (frame.x, frame.y)
  if not is_chosen:
    panel.pane.addBox(frame, StyleBox(radius: 3, border: panel.hue(Hue.Soft), thickness: 1))
    return
  panel.pane.addBox(frame, panel.hue(Hue.Accent), 3)
  panel.pane.addLine(
    [Place(x: x + 4, y: y + 9.5), Place(x: x + 7.5, y: y + 13), Place(x: x + 14, y: y + 5.5)],
    panel.hue(Hue.OnAccent), 2
  )


proc tick(panel: var Panel; fault: Fault; is_chosen: bool): bool =
  ## Show row of fault, and what it does once it is planted; tell whether it was pressed.
  const (pad, indent) = (12.0, 44.0)
  let
    width = panel.right - panel.left
    name = panel.words(LUT_NAME_BY_FAULT[fault]).lay(Look.Choice, width - indent - pad)
    line = (if is_chosen: panel.words(LUT_LINE_BY_FAULT[fault]) else: "")
    text = line.lay(Look.Sentence, width - indent - pad)
    told = (if is_chosen: text.height else: 0.0)
    frame = panel.room(width, max(HEIGHT_TICK, name.height + told + 2 * GAP))
    answer = panel.controls.press("fault", frame, KindControl.Tick, index = ord(fault))
  if is_chosen or answer.is_over:
    panel.pane.addBox(frame, panel.hue(Hue.Raised), GAP)
  let
    top = frame.y + (frame.height - name.height - told) / 2
    mark: FrameLaid = (
      frame.x + pad, top + (name.height - SIDE_TICK) / 2, SIDE_TICK, SIDE_TICK,
    )
  panel.addMark(mark, is_chosen)
  if answer.is_ringed: panel.addRing(mark, 3)
  panel.pane.put(name, frame.x + indent, top, panel.hue(Hue.Ink))
  if is_chosen: panel.pane.put(text, frame.x + indent, top + name.height, panel.hue(Hue.Soft))
  panel.wrap(2)
  answer.is_pressed



#[ Parts ]#

proc writeRight(panel: var Panel; words: string; look: Look; hue: Hue; right, width: float): Text =
  ## Write text that ends at right, in row that stands, no wider than that.
  result = words.lay(look, width)
  panel.pane.put(result, right - result.width, panel.y, panel.hue(hue))


proc addBar(panel: var Panel) =
  ## Split mean frame by stage, in colours that list gives them.
  const height = 8.0
  let frame = panel.room(panel.right - panel.left, height)
  panel.pane.addBox(frame, panel.hue(Hue.Raised), height / 2)
  if panel.shown.figures.isSome:
    let figures = panel.shown.figures.get
    var x = frame.x
    for stage in STAGES_WINDOW:
      let width = frame.width * figures.mean[stage] / max(figures.whole, 0.001)
      if width >= 1: panel.pane.addBox((x, frame.y, width - 1, height), LUT_COLOUR_BY_STAGE[stage])
      x += width
  panel.wrap


proc addRow(panel: var Panel; name, mean, longest: string; look: Look; hue: Hue; indent = 0.0) =
  ## Write one row of list, whose figures end under each other.
  let
    right_mean = panel.right - WIDTH_FIGURE
    text = name.lay(Look.Row, right_mean - WIDTH_FIGURE - panel.left - indent)
  panel.pane.put(text, panel.left + indent, panel.y, panel.hue(hue))
  var height = max(HEIGHT_ROW, text.height)
  for (figure, right) in [(mean, right_mean), (longest, panel.right)]:
    let text = panel.writeRight(figure, look, hue, right, WIDTH_FIGURE - GAP)
    height = max(height, text.height)
  panel.foot = panel.y + height
  panel.wrap(0)


proc addTimes(panel: var Panel) =
  ## List what each stage of frame takes, in mean and at most.
  let (language, figures) = (panel.shown.language, panel.shown.figures)

  # Name list, and say beside its name what whole frame takes.
  var width = panel.right - panel.left
  if figures.isSome:
    let whole = language.millisecondsShown(figures.get.whole)
    width -= GAP + panel.writeRight(
      whole, Look.FigureWhole, Hue.Ink, panel.right, width / 2).width
  let heading = panel.words(Message.HeadSpent).lay(Look.Heading, width)
  panel.pane.put(heading, panel.left, panel.y, panel.hue(Hue.Ink))
  panel.foot = panel.y + heading.height
  panel.wrap
  panel.addBar

  # Give each stage its row, whether it ran or not, so no row moves.
  panel.addRow(
    panel.words(Message.ColumnStage), panel.words(Message.ColumnMean),
    panel.words(Message.ColumnLongest), Look.Row, Hue.Soft
  )
  for stage in STAGES_WINDOW:
    let has_run = figures.isSome and figures.get.longest[stage] > 0
    panel.pane.addBox(
      (panel.left, panel.y + 6, GAP, GAP), LUT_COLOUR_BY_STAGE[stage], GAP / 2)
    panel.addRow(
      panel.words(LUT_NAME_BY_STAGE[stage]),
      if has_run: language.numberShown(figures.get.mean[stage]) else: "",
      if has_run: language.numberShown(figures.get.longest[stage]) else: "",
      Look.Figure, Hue.Ink, indent = 2 * GAP
    )


proc addControls(panel: var Panel, asked: var Asked) =
  ## Show each control of page that window has, in order of page.
  var picks = panel.shown.picks

  # Choose language.
  panel.controls.group("languages"):  # Choice among languages.
    for language in Language:
      if panel.press(
        "language", language.nameShown, KindControl.Choice, ord(language),
        is_chosen = language == panel.shown.language, is_small = true
      ): asked.language = some(language)
  panel.wrap(GAP_PART)

  # Choose picture.
  panel.write(panel.words(Message.HeadPicture), Look.Heading)
  panel.controls.group("pictures"):
    for work in WorkDrawn.low..WorkDrawn.high:
      if panel.press(
        "picture", panel.words(LUT_NAME_BY_WORK[work]), KindControl.Choice, ord(work),
        is_chosen = work == panel.shown.picks.work
      ):
        picks.work = work
        asked.picks = some(picks)
  panel.wrap
  panel.write(panel.words(LUT_LINE_BY_WORK[panel.shown.picks.work]), Look.Sentence, Hue.Soft,
    GAP_PART)

  # Turn colours, stop motion, and go over acts.
  panel.write(panel.words(Message.NameTurn), Look.Choice)
  let turn = panel.slide("turn", picks.turns[picks.work])
  if turn.is_changed: asked.place = some(turn.value)
  asked.is_turned = turn.is_ended
  let motion = (if panel.shown.is_paused: Message.NamePlay else: Message.NamePause)
  asked.is_switched = panel.press("motion", panel.words(motion))
  for (way, message) in [(Way.Undo, Message.NameUndo), (Way.Redo, Message.NameRedo)]:
    if panel.press("undo", panel.words(message), index = ord(way), is_enabled = way.isOpen):
      asked.way = some(way)
  panel.wrap(GAP_PART)

  # Plant faults: each one that window can show, and each other one that file planted.
  panel.write(panel.words(Message.HeadFaults), Look.Heading)
  panel.write(
    panel.shown.language.plantedShown(picks.faults.len), Look.Sentence, Hue.Soft)
  if panel.press(
    "clear", panel.words(Message.NameClear), is_enabled = panel.shown.picks.faults != {}
  ):
    picks.faults = {}
    asked.picks = some(picks)
  panel.wrap
  for fault in Fault:
    let is_chosen = fault in panel.shown.picks.faults
    if fault >= Fault.LaidOut and not is_chosen: continue
    if not panel.tick(fault, is_chosen): continue
    if is_chosen: picks.faults.excl fault else: picks.faults.incl fault
    asked.picks = some(picks)


proc addHandle(panel: var Panel, frame: FrameLaid) =
  ## Show how far rows went, where not all of them fit; pointer and keys move them elsewhere.
  if panel.height <= frame.height: return
  const (width, least) = (4.0, 24.0)
  let
    height = max(least, frame.height * frame.height / panel.height)
    top = (frame.height - height) * panel.top / (panel.height - frame.height)
  panel.pane.addBox(
    (frame.x + frame.width - 2 * width, frame.y + top, width, height), panel.hue(Hue.Line),
    width / 2
  )



#[ Frame ]#

proc draw*(panel: var Panel; window: Window; frame: FrameLaid; shown: Shown): Asked =
  ## Draw panel in its box, and give what person asked for since last frame.
  ##   Hot path: each frame sets about sixty boxes and compares as many texts, and inks nothing new
  ##       but figures that changed.
  panel.shown = shown
  panel.controls.begin(window)
  beginTexts(window.scale)
  let is_split = frame.height >= HEIGHT_SPLIT
  panel.controls.sheet("panel", frame):
    panel.begin(frame, frame.y + EDGE)
    if is_split:
      panel.addTimes
      panel.wrap(GAP_PART / 2)
    let
      top = (if is_split: panel.y else: frame.y)
      rows: FrameLaid = (frame.x, top, frame.width, frame.y + frame.height - top)
      height_last = panel.height
    panel.list = (frame.x, frame.y, frame.width, top - frame.y)
    panel.controls.part("controls", rows, height_last, panel.top):
      panel.pane.cut(rows):
        panel.begin(rows, rows.y - panel.top + (if is_split: GAP else: EDGE))
        if not is_split:
          panel.addTimes
          panel.wrap(GAP_PART)
        panel.addControls(result)
        panel.height = panel.y + EDGE - rows.y + panel.top
        panel.is_grown = panel.height != height_last
    panel.addHandle(rows)
  panel.controls.finish
  if panel.controls.isDragCut: result.is_turned = true
  window.draw(panel.pane)


proc take*(panel: var Panel; window: Window; event: Event): bool =
  ## Take event of window, and tell whether panel has it.
  ##   Wheel over fixed list scrolls controls under it, as on page, where both stand in one part.
  ##     So its turn goes on to margin of their box, where no control is that could light up.
  ##     Part of its own over list would share that way, yet it would take stop of Tab.
  var event = event
  if event.kind.toEventKind == EventKind.MouseWheel:
    let
      (list, foot) = (panel.list, panel.list.y + panel.list.height)
      (x, y) = (float(event.wheel.mouse_x), float(event.wheel.mouse_y))
    if x >= list.x and x < list.x + list.width and y >= list.y and y < foot:
      (event.wheel.mouse_x, event.wheel.mouse_y) = (cfloat(list.x + 1), cfloat(foot + 1))
  panel.controls.take(window, event)


func isMoving*(panel: Panel): bool = panel.is_grown or panel.controls.isMoving
  ## Tell whether next frame shows any control otherwise.
