## Say what pointer, fingers and keys do to controls of window, as browser does it for page.
##   Browser gives page its buttons, their focus and way of Tab. Window has none of it.
##   Nothing is drawn here, so program keeps looks of its own, and learns here what to show.
##   Rules alone: nothing here opens window or reads clock, so tests hold each one.
##     `acts.nim` brings them events of window.
##   Program declares each control in each frame, in order in which Tab goes on.
##     Later one stands over earlier one, as later element of page does.
##   Act is answered by boxes of last whole frame, since person acted on what that showed.
##     Cost: what frame changes about places counts from next frame on.
##   Frame answers one control at most, and acts after that wait for next frame.
##     So two acts keep their order, in whatever order their controls are declared.
##     Cost: sixty presses in second at most, on screen that shows so many frames.
##   Authority is Chromium 159 on Linux, whose page suite compares act by act.
##   |----------------------|-----------------------------------------------|
##   | Name here            | Name there                                    |
##   |----------------------|-----------------------------------------------|
##   | `is_held`            | `:active`                                     |
##   | `is_over`            | `:hover`                                      |
##   | `is_focused`         | `:focus`                                      |
##   | `is_ringed`          | `:focus-visible`                              |
##   | `is_pressed`         | event `click`                                 |
##   | `KindControl.Choice` | `<input type=radio>`, and `group` its `name`  |
##   | `KindControl.Name`   | element with listener of `click`, and no more |
##   | `KindControl.View`   | `<canvas tabindex=0>`                         |
##   | `slide`              | `<input type=range>`                          |
##   | `is_changed`         | event `input`                                 |
##   | `is_ended`           | event `change`                                |
##   | `field`              | `<input type=text>`, `<input type=number>`    |
##   | `list`               | `<select>`                                    |
##   | `shape`              | `cursor` of style sheet                       |
##   | `radius`             | `border-radius` of style sheet                |
##   | `rank`               | place in document, and order here `z-index`   |
##   | `cut`                | `overflow: clip` of style sheet               |
##   | `presses`            | `detail` of event `mousedown`                 |
##   | `standing`           | tree for screen reader                        |
##   | `start`              | sequential focus navigation starting point    |
##   | `boxMeant`           | `touch_adjustment.cc`                         |
##   |----------------------|-----------------------------------------------|
##   Difference: Tab after last control goes to first one, since window has no bar of browser.
##   Difference: key with Control, Alt or Command is for program, though page presses by Space then.

{.experimental: "strictFuncs".}

import std/[algorithm, hashes, math, options, sequtils, sets]

import ./[carets, extents, numbers, pointers, scrolls, typing]

export extents.FrameLaid, pointers.PointerShape


const  #  Fix how part shows control that Tab went to, how long tap shows, and how slider counts.
  SECONDS_TAP = 0.15
    ## Show control as held for so long after finger tapped it, since that finger is gone.
    ##   Chromium 159 took so long in each of five taps, short and long, on 2027-01-01.
  SIDE_FINGER = 25.0
    ## Take finger for box of so many pixels around its place.
    ##   Chromium takes 20 to 32 by width of finger, which SDL3 does not tell.
    ##   Finger of no width got 25 on page that listens to clicks alone, on 2027-01-01.
  HALF = 0.5  ## Bring control that stood out of view to middle of part.
  SHARE_STEP = 0.01  ## Move slider by so much of its whole way, where program gives no step.
  SHARE_SLIDER_PAGE = 0.1  ## Move slider by so much of its whole way for page key.
  SECONDS_PAIR = 0.5
    ## Take second press for pair where it comes within so long, as `event.cc` of Chromium does.
    ##   Cost: person who set other span in Windows gets this one.
  PIXELS_PAIR = 2.0  ## Take it so where it comes no further off each way.
  SECONDS_CARET = 0.5
    ## Show caret so long, and then hide it so long.
    ##   Chromium 159 turned it each 499 to 501 ms from last act, on 2027-01-01.
  SHARE_ROUNDING = 1e-6  ## Take end for step where it lacks no more than this share of step.
  ROOM: FrameLaid = (-1e9, -1e9, 2e9, 2e9)
    ## Take room this wide for one that cuts nothing, since window cuts all by itself.
  NAME_VEIL = "window under open list"
    ## Name box over whole window that takes each press beside list that stands open.
    ##   Internal of glazier, as both after it: `lists.nim` declares them.
  NAME_ENTRIES = "entries of open list"  ## Name part that scrolls them.
  NAME_ENTRY = "entry of open list"  ## Name each of them, with its place as index.
  NAME_CUT = "cut of frame"  ## Name what cuts alone, with its place in frame as index.

type  #  Define what person acts with, without library of system.
  ButtonMouse* {.pure.} = enum Left, Middle, Right, Other  ## Define buttons of mouse.

  KeyControl* {.pure.} = enum  ## Define keys that controls answer; `Other` is each other one.
    Tab, Space, Enter, Up, Down, Left, Right, PageUp, PageDown, Home, End,
    Backspace, Delete, Insert, Escape, F4,
    A, C, V, X, Y, Z,  # Keys that print these, which Control makes keys of field.
    Letter,  # Each other key that prints something.
    Other,

  Modifier* {.pure.} = enum Shift, Control, Alt, Command  ## Define keys that change other ones.

type  #  Define control, and what program learns of it.
  KindControl* {.pure.} = enum  ## Define which keys press control, and whether Tab stops at it.
    Button,  ## Press by Space and by Enter.
    Tick,  ## Press by Space alone, as box that is ticked.
    Link,  ## Press by Enter alone.
    Choice,
      ## Press by Space, as one of `group` of which one is chosen, and by arrows from one beside it.
      ##   Tab stops once at whole group.
    Name,  ## Press by pointer and finger alone; Tab goes past it.
    View,  ## Press never, though Tab stops; pointer over it is for program, as over scene.

  Press* = object  ## Define what person does to one control in this frame.
    is_pressed*: bool  ## Tell whether it was pressed since last frame.
    is_held*: bool
      ## Tell whether it looks pressed in: button or Space holds it, or finger tapped it just now.
      ##   Pointer can stand elsewhere meanwhile, and press comes only where it lifts over control.
    is_over*: bool  ## Tell whether pointer stands over it; finger never does.
    is_focused*: bool  ## Tell whether keys go to it.
    is_ringed*: bool  ## Tell whether its focus has to show, since person works by keys.
    rested*: float  ## Count seconds for which pointer has rested over it, so tip can show.

  Slide* = object  ## Define what person does to slider in this frame.
    press*: Press  ## Hold how it looks; it is never pressed.
    value*: float  ## Hold value that program goes on with.
    middle*: float
      ## Hold where middle of handle stands across in window, so program draws it there.
    is_changed*: bool  ## Tell whether that differs from value that program gave.
    is_ended*: bool
      ## Tell whether act ended that changed it, so undo takes back whole drag at once.

type  #  Define what stands in frame, for who asks of it from outside.
  FormStanding* {.pure.} = enum Sheet, Part, Group, Control, Slider, Field, Number, List, Entry
    ## Define what stands there, by routine that declares it; `Entry` is one of list that is open.

  Named* = tuple[name: string, index: int]  ## Define what names it, as program declared it.

  Standing* = object  ## Define one thing of last whole frame.
    name*: string  ## Hold name that program gave it. Entry has that of its list.
    index*: int  ## Hold its number. That of entry is its place in list.
    form*: FormStanding
    kind*: KindControl  ## Say which control it is, where `form` says that it is one.
    holder*: Option[Named]  ## Name sheet, part or group that holds it; none holds outermost ones.
    frame*: FrameLaid  ## Hold where it stands. Group has no box, so its own is empty.
    shown*: FrameLaid  ## Hold what parts and cuts around it leave of that.
    is_enabled*: bool
    is_chosen*: bool  ## Tell whether it is chosen one of its group or list.
    is_lit*: bool  ## Tell whether it is entry that Enter takes now.
    is_focused*: bool  ## Tell whether keys go to it. List has them while it stands open.
    is_over*: bool  ## Tell whether pointer stands over it, and nothing between both.

type  #  Define what frame declared.
  Id = tuple[name: Hash, index: int]  ## Define what names control, from frame to frame.

  Layer {.pure.} = enum Sheet, Part, Cut, Group, Control, Slider, Field, List
    ## Define what box is.

  Track = object  ## Define what slider can say.
    value, least, most, step, thumb: float

  Box = object  ## Define one box of frame.
    id: Id
    name: Slice[int]  ## Say where its name stands among those of frame.
    layer: Layer
    kind: KindControl
    is_enabled: bool
    frame: FrameLaid  ## Hold where it stands.
    radius: float  ## Hold how round its corners are, outside which pointer passes it by.
    shown: FrameLaid  ## Hold what parts around it leave of that.
    room: FrameLaid  ## Hold what parts leave of boxes that it holds.
    around: int  ## Name box that holds it, or -1.
    rank: int  ## Say when Tab comes to it: lower ranks first, and one rank in order of frame.
    top, most: float  ## Hold where part stood, and how far it can go.
    is_chosen: bool  ## Tell whether it is chosen one of its group.
    is_number: bool  ## Tell whether it is field of number, which drag and arrows move.
    shape: PointerShape  ## Hold how pointer looks over it.
    track: Track  ## Hold what slider said.

  Listening {.pure.} = enum Stay, Start, Stop, Move
    ## Define what window tells system of typing: nothing, that it begins or ends, or its new place.
    ##   Internal of glazier: `acts.nim` tells it.

  Side {.pure.} = enum Nobody, Scene, Controls  ## Define who has mouse while buttons are down.

  Start = object  ## Define where Tab sets out from.
    id: Option[Id]  ## Name box; none is before first one.
    is_after: bool
      ## Tell whether place is right after start of that box: person pressed inside it, or box that
      ##     stood there left. Way back then comes to that box first.

  Moved = object  ## Define what acts did to one slider since last frame.
    id: Id
    value: float
    is_ended: bool

  Way {.pure.} = enum Unknown, Across, Down  ## Define where finger on slider went first.

  Drag = object  ## Define drag of slider.
    id: Id
    is_moved: bool  ## Tell whether person moved it since program was told of end last.
    value_told: float  ## Hold value before first of those moves, so one that comes back tells none.
    finger: Option[int]  ## Name finger that drags; none for mouse.
    landed: tuple[x, y: float]  ## Hold where finger came down.
    way: Way  ## Hold whether finger slides it, or moves part around it.

  Carry = object  ## Define press on field of number that had no keyboard, which can become drag.
    id: Id
    x_press, x_last: float  ## Hold where pointer went down, and where it stood last.
    is_moved: bool  ## Tell whether it went far enough to move number.

  Looks = object  ## Define what changes how any control looks.
    over, focus, held, held_key: Option[Id]
    is_ringed: bool
    is_dark: bool  ## Tell whether caret of field is hidden for now.
    place: Option[tuple[x, y: float]]  ## Hold where pointer stands while it holds control.

  Controls* = object
    ## Define controls of one window: where they stand, and what person does to them.
    shown, laid: seq[Box]  ## Hold boxes of last whole frame, and of one under way; both are kept.
    words_shown, words_laid: string
      ## Hold name of each box of both, one after other, so frame that nobody asks allocates none.
    names: HashSet[Id]  ## Hold names of frame under way, so none stands twice.
    around: int  ## Name sheet or part that is open, or -1.
    is_laying: bool
    is_ended: bool  ## Tell whether list was asked for last time in frame, so press alone may come.
    now, height: float  ## Hold moment of frame, and height of window.

    place: Option[tuple[x, y: float]]  ## Hold where pointer stands in window.
    moved: float  ## Hold when it moved last, or came over other control.
    over: Option[Id]
    buttons: set[ButtonMouse]
    side: Side
    held: Option[Id]  ## Name control that last button went down on.
    is_held_shown: bool
      ## Tell whether it looks held: left button does it, and other one or focus that moves ends it.

    focus: Option[Id]
    is_ringed: bool
    is_by_pointer: bool  ## Tell whether pointer gave keyboard since Tab did.
    has_key: bool  ## Tell whether key went down since pointer or finger pressed anything.
    reading: Option[Id]  ## Name box whose part arrows scroll.
    start: Start
    held_key: Option[Id]  ## Name control that Space went down on.
    keys: set[KeyControl]  ## Hold keys whose way down controls took, so they take way up.
    wanted: Option[Id]  ## Name control that program gives keyboard to.
    unmet: Option[Id]  ## Name one that last frame had none for, or had grey.
    is_marking_wanted: bool  ## Tell whether that marks all text of field.
    recalled: seq[tuple[group, choice: Id]]
      ## Name choice that had keyboard last, for each group that ever had it.

    clicks: seq[Id]  ## Name controls that program asked to press, and that wait for that.
    has_acts: bool  ## Tell whether frame under way, or last one, had any act to answer.
    pressed: Option[Id]  ## Name control that was pressed since last frame began.
    answered: Option[Id]  ## Name control whose press frame under way answers.
    moved_sliders: seq[Moved]  ## Hold what acts did to sliders since last frame began.
    moved_answered: seq[Moved]  ## Hold what frame under way answers of that.
    has_answered: bool  ## Tell whether last frame answered press or slider.
    drags: seq[Drag]  ## Hold each drag under way: that of mouse, and one for each finger.
    is_drag_cut: bool  ## Tell whether slider left in last frame, in mid of drag that changed it.
    tapped: Option[Id]  ## Name control that finger pressed last, while that shows.
    tapped_until: float
    fingers: seq[int]  ## Name fingers that came down on controls.

    acts: seq[tuple[field: Id, act: ActField]]
      ## Hold what person did to fields since last frame began, in order.
    acts_answered: seq[tuple[field: Id, act: ActField]]
      ## Hold what frame under way answers of that.
    focus_answered: Option[Id]  ## Name control that had keyboard as that frame began.
    is_left: bool  ## Tell whether field lost keyboard since last frame began.
    is_marking: bool  ## Tell whether left button went down on field in focus, and is down still.
    is_pulling: bool  ## Tell whether field asked last frame for next one.
    last: tuple[x, y, at: float, count: int]  ## Hold last press on field, and its rank in row.
    carry: Option[Carry]  ## Hold press that can move number, until its button lifts.
    opened: Option[Id]  ## Name list that stands open, which has pointer and each key meanwhile.
    opened_shown, opened_laid: Option[Id]
      ## Name list whose entries stand in last whole frame, and in one under way.
    lit: int  ## Hold which of its entries is lit.
    is_blank_due: bool
      ## Tell whether key of Space did what it does to shut list already, so its text comes yet.
    moment: float  ## Hold time up to which window waited for next event.
    acted_at: float  ## Hold when last act on field was answered, from which its caret blinks.
    frames: int  ## Count frames that began, so `fields.nim` knows which fields each one declared.
    framed: tuple[prev, last: int]
      ## Hold number of last frame that reached `finish`, and of one before it.
    scale: float  ## Hold pixels of screen for one of layout.
    area: FrameLaid  ## Hold line of caret in field, so window of system stands by it.
    area_owner: Option[Id]  ## Name that field.
    is_away: bool  ## Tell whether other window has keyboard of system, so caret here is hidden.
    is_listening: bool  ## Tell whether system sends text of keys.
    is_area_moved: bool  ## Tell whether `area` changed since system heard of it.
    scroll: Scroll
    part: Option[Id]  ## Name part that `scroll` moves.
    top_last: float  ## Hold where that part stood after last frame, so program can move it too.
    turns: Turns
    part_turned: Option[Id]  ## Name part that run of wheel moves.
    number_turned: Option[Id]  ## Name field whose number it steps instead.
    sent: seq[tuple[part: Id, top: float]]  ## Hold where other parts go at once.
    looks_drawn: Looks  ## Hold what frame that was drawn last showed.



#[ Boxes ]#

func toId(name: string, index: int): Id = (hash(name), index)
  ## Name control by its words, and by its number where several share them.

func right(frame: FrameLaid): float = frame.x + frame.width
  ## Read where box ends across.

func foot(frame: FrameLaid): float = frame.y + frame.height
  ## Read where box ends down.


func cut(frame, by: FrameLaid): FrameLaid =
  ## Leave what two boxes share; nothing where they stand apart.
  let (left, top) = (max(frame.x, by.x), max(frame.y, by.y))
  (left, top, max(0.0, min(frame.right, by.right) - left), max(0.0, min(frame.foot, by.foot) - top))


func find(boxes: seq[Box], id: Option[Id]): int =
  ## Find box by its name, or -1.
  ##   Walk is linear in boxes, and only acts and end of frame take it.
  if id.isNone: return -1
  for i in 0..<boxes.len:
    if boxes[i].id == id.get: return i
  -1


func ranked(boxes: seq[Box]): seq[int] =
  ## Say in what order Tab walks boxes of frame; each place names one.
  ##   Runs at press of Tab, and where box left that Tab would set out from.
  result = toSeq(0..<boxes.len)
  if boxes.allIt(it.rank == 0): return
  result.sort(proc(a, b: int): int = cmp((boxes[a].rank, a), (boxes[b].rank, b)))


func isMet(controls: Controls; at: int; x, y: float): bool =
  ## Tell whether pointer at place meets box of last frame, and not bare room at its round corner.
  ##   Browser asks for whole pixel of screen that pointer stands on. So pointer meets corner up
  ##       to one pixel before its curve at left and top, and right on it at other two.

  template box: untyped = controls.shown[at]
    ## Alias box, since copy of each one would cost more than its test.

  if box.shown.within(x, y).isNone: return false
  if not (box.radius > 0): return true
  let
    radius = min(box.radius, 0.5 * min(box.frame.width, box.frame.height))
    side = 1 / controls.scale
    across = max(box.frame.x + radius - x - side, x - box.frame.right + radius)
    down = max(box.frame.y + radius - y - side, y - box.frame.foot + radius)
  across <= 0 or down <= 0 or across * across + down * down <= radius * radius


func boxAt(controls: Controls; x, y: float): int =
  ## Find topmost box of last frame at place, or -1.
  for i in countdown(controls.shown.high, 0):
    if controls.isMet(i, x, y): return i
  -1


func partAround(controls: Controls, at: int): int =
  ## Find innermost part that holds box of last frame, or is it, and has way to go; or -1.
  result = at
  while result >= 0:
    if controls.shown[result].layer == Layer.Part and controls.shown[result].most > 0: return
    result = controls.shown[result].around


func isOurs(controls: Controls, at: int): bool =
  ## Tell whether pointer over this box is for controls, and not for scene under them.
  at >= 0 and not (
    controls.shown[at].layer == Layer.Control and controls.shown[at].kind == KindControl.View
  )


func boxMeant(controls: Controls; x, y: float): int =
  ## Find box of last frame that finger at place meant, or -1: control near it can win.
  ##   Rule is `HybridDistanceFunction` of Chromium: how much of finger or control other one
  ##       covers, and how far away control is.
  ##   Box that covers finger whole hides each one under it.
  ##   Row that part cuts counts whole, and so does one that part hides beside finger. So tap past
  ##       last row that shows can press nothing.
  ##   Finger then counts at point inside winner, and what stands on top there takes it.
  ##     So scene that is `View` wins under whole finger, and control beside finger gets nothing.
  # Widen finger to whole pixels, and take its middle at one, as browser does.
  let
    (left, top) = (floor(x - 0.5 * SIDE_FINGER), floor(y - 0.5 * SIDE_FINGER))
    (right, foot) = (ceil(x + 0.5 * SIDE_FINGER), ceil(y + 0.5 * SIDE_FINGER))
    finger: FrameLaid = (left, top, right - left, foot - top)
    reach = 0.25 * (finger.width * finger.width + finger.height * finger.height)
    (x, y) = (floor(x + 0.5), floor(y + 0.5))
  var
    best = Inf
    place = (x: x, y: y)

  # Score each control that shows under finger, topmost first, which wins where two are equal.
  for i in countdown(controls.shown.high, 0):
    let
      (box, around) = (controls.shown[i].frame, controls.shown[i].around)
      room = (if around >= 0: controls.shown[around].room else: ROOM).cut(finger)
      shared = box.cut(finger)
    if shared.width <= 0 or shared.height <= 0 or room.width <= 0 or room.height <= 0: continue
    if controls.shown[i].layer in {Layer.Control, Layer.Slider, Layer.Field, Layer.List}:
      # Weigh whole control, as browser does, also where part cuts it.
      let
        across = x - clamp(x, box.x, box.right)
        down = y - clamp(y, box.y, box.foot)
        most = min(finger.width, box.width) * min(finger.height, box.height)
        score = (across * across + down * down) / reach -
            shared.width * shared.height / max(1.0, most)
      if score < best:
        best = score
        place = if box.within(x, y).isSome: (x, y)
          else: (shared.x + 0.5 * shared.width, shared.y + 0.5 * shared.height)
    if controls.shown[i].shown.cut(finger) == finger: break
  controls.boxAt(place.x, place.y)


func isPressable(controls: Controls, at: int): bool =
  ## Tell whether pointer or finger presses what stands there.
  controls.isOurs(at) and controls.shown[at].layer == Layer.Control and
      controls.shown[at].is_enabled


func isSlider(controls: Controls, at: int): bool =
  ## Tell whether slider stands there that answers.
  at >= 0 and controls.shown[at].layer == Layer.Slider and controls.shown[at].is_enabled


func isField(controls: Controls, at: int): bool =
  ## Tell whether field stands there that answers.
  at >= 0 and controls.shown[at].layer == Layer.Field and controls.shown[at].is_enabled


func isList(controls: Controls, at: int): bool =
  ## Tell whether list stands there that answers.
  at >= 0 and controls.shown[at].layer == Layer.List and controls.shown[at].is_enabled


func isInList(controls: Controls, at: int): bool =
  ## Tell whether box belongs to list that stands open.
  at >= 0 and controls.shown[at].id.name in [hash(NAME_ENTRIES), hash(NAME_ENTRY)]


func isEntry(controls: Controls, at: int): bool =
  ## Tell whether box is entry of that list which can be chosen.
  at >= 0 and controls.shown[at].id.name == hash(NAME_ENTRY) and controls.shown[at].is_enabled


func isOverList(controls: Controls, at: int): bool =
  ## Tell whether box stands over list that is open, as bar that program declares after that one.
  let veil = controls.shown.find(some(NAME_VEIL.toId(0)))
  veil >= 0 and at > veil and not controls.isInList(at)


func isBarHeld(controls: Controls): bool =
  ## Tell whether button went down on such one, which has pointer until it lifts.
  controls.opened.isSome and controls.held.isSome and controls.held != controls.opened


func isNumber(controls: Controls, at: int): bool =
  ## Tell whether field of number stands there that answers.
  controls.isField(at) and controls.shown[at].is_number


func isStop(controls: Controls, at: int): bool =
  ## Tell whether box of last frame takes keyboard.
  ##   Part that scrolls takes it where nothing in it does, since keys could not reach it else.
  let box = controls.shown[at]
  case box.layer
  of Layer.Control: return box.is_enabled and box.kind != KindControl.Name
  of Layer.Slider, Layer.Field, Layer.List: return box.is_enabled
  of Layer.Sheet, Layer.Cut, Layer.Group: return false
  of Layer.Part:
    if box.most <= 0: return false
    for i in at + 1 ..< controls.shown.len:
      var around = controls.shown[i].around
      while around > at: around = controls.shown[around].around
      if around != at: return true
      if controls.isStop(i): return false
    true



#[ Groups ]#

func groupAround(controls: Controls, at: int): int =
  ## Find group that holds box of last frame, or -1.
  result = controls.shown[at].around
  while result >= 0 and controls.shown[result].layer != Layer.Group:
    result = controls.shown[result].around


func isChoice(controls: Controls, at: int): bool =
  ## Tell whether box is one that group lets person choose, and is not grey.
  let box = controls.shown[at]
  box.layer == Layer.Control and box.kind == KindControl.Choice and box.is_enabled


func stopWithin(controls: Controls, group: int): Option[int] =
  ## Find one of group at which Tab stops; none where it stops at nearest one that it comes to.
  ##   That is chosen one, also while other one has keyboard. Else it is one that had keyboard last,
  ##       or -1 while one of group has it still.
  var recalled = none(Id)
  for (within, choice) in controls.recalled:
    if within == controls.shown[group].id: recalled = some(choice)
  for i in group + 1 ..< controls.shown.len:
    if controls.shown[i].around < group: break  # Group ended before this box.
    if not controls.isChoice(i) or controls.groupAround(i) != group: continue
    let id = some(controls.shown[i].id)
    if controls.shown[i].is_chosen: return some(i)
    if controls.focus == id: result = some(-1)
    elif recalled == id: result = some(i)


func choiceBeside(controls: Controls, at: int, is_back: bool): int =
  ## Find next one of group, or one before, round its ends; that is one itself where it is alone.
  let (group, count) = (controls.groupAround(at), controls.shown.len)
  for i in 1..count:
    result = (if is_back: at - i + count else: at + i) mod count
    if controls.isChoice(result) and group >= 0 and controls.groupAround(result) == group: return



#[ Sliders ]#

func valueHeld(track: Track, value: float): float =
  ## Hold value between both ends, at nearest step from least one.
  ##   Value that is no number goes to least one.
  let span = if track.most > track.least: track.most - track.least else: 0.0
  var past = value - track.least
  past = if past > 0: min(past, span) else: 0.0
  if track.step > 0:
    # Count steps, of which last one fits where rounding of floats alone puts it past end.
    let count_most = floor(span / track.step + SHARE_ROUNDING)
    past = track.step * min(floor(past / track.step + 0.5), count_most)
  min(track.least + past, track.least + span)


func isSame(track: Track; a, b: float): bool =
  ## Tell whether slider stands alike at both values.
  ##   Program writes 0.9 where third step of 0.3 is one bit less, so rounding is no change.
  abs(a - b) <= SHARE_ROUNDING * (if track.step > 0: track.step else: 0.0)


func middle(box: Box): float =
  ## Say where middle of handle stands across; at least value where value is no number.
  let
    (past, span) = (box.track.value - box.track.least, box.track.most - box.track.least)
    share = if past > 0 and span > 0: min(past / span, 1.0) else: 0.0
  box.frame.x + 0.5 * box.track.thumb + share * (box.frame.width - box.track.thumb)


func valueAt(box: Box, x: float): float =
  ## Say which value has middle of its handle at place; handle with no room to go stays.
  let room = box.frame.width - box.track.thumb
  if room <= 0: return box.track.value
  let share = clamp((x - box.frame.x - 0.5 * box.track.thumb) / room, 0.0, 1.0)
  box.track.valueHeld(box.track.least + share * (box.track.most - box.track.least))


func find(moves: seq[Moved], id: Id): int =
  ## Find what acts did to this slider, or -1.
  for i, moved in moves:
    if moved.id == id: return i
  -1


func valueNow(controls: Controls, at: int): float =
  ## Read value of slider, that of acts since last frame included.
  ##   In mid of frame, it is one that this frame answers, whether slider stands in it yet or not.
  let
    id = controls.shown[at].id
    moved = controls.moved_sliders.find(id)
    answered = if controls.is_laying: controls.moved_answered.find(id) else: -1
  if moved >= 0: controls.moved_sliders[moved].value
  elif answered >= 0: controls.moved_answered[answered].value
  else: controls.shown[at].track.value


func find(drags: seq[Drag], id: Option[Id]): int =
  ## Find drag of this slider, or -1.
  for i, drag in drags:
    if some(drag.id) == id: return i
  -1


func find(drags: seq[Drag], finger: Option[int]): int =
  ## Find drag by this finger, or by mouse where that is none; or -1.
  for i, drag in drags:
    if drag.finger == finger: return i
  -1


func moveTo(controls: var Controls, at: int, value: float, is_ended = false) =
  ## Keep value that act gave slider until next frame tells program, and whether that act is over.
  let
    id = controls.shown[at].id
    drag = controls.drags.find(some(id))
    moved = controls.moved_sliders.find(id)
  if drag >= 0 and not controls.drags[drag].is_moved:
    (controls.drags[drag].is_moved, controls.drags[drag].value_told) = (true, controls.valueNow(at))
  if moved < 0: controls.moved_sliders.add Moved(id: id, value: value, is_ended: is_ended)
  else: controls.moved_sliders[moved] = Moved(id: id, value: value, is_ended: is_ended)


func isChanged(drag: Drag, box: Box, value: float): bool =
  ## Tell whether person left slider at other value than it had before they moved it.
  drag.is_moved and not box.track.isSame(value, drag.value_told)


func tellEnd(controls: var Controls, drag: int) =
  ## Tell program that act of drag ended, where that changed value since it was told of end last.
  if drag < 0: return
  let
    at = controls.shown.find(some(controls.drags[drag].id))
    value = controls.valueNow(at)
  if not controls.drags[drag].isChanged(controls.shown[at], value): return
  controls.moveTo(at, value, is_ended = true)
  controls.drags[drag].is_moved = false


func endDrag(controls: var Controls, finger: Option[int]): bool {.discardable.} =
  ## End drag by this finger, or by mouse where that is none, and tell whether there was one.
  let drag = controls.drags.find(finger)
  if drag < 0: return false
  controls.tellEnd drag
  controls.drags.delete drag
  true


func beginDrag(controls: var Controls; at: int; x, y: float; finger = none(int)) =
  ## Begin drag of slider, unless other hand drags it.
  ##   Its handle comes to finger at once, and to pointer too, unless that stands on it.
  let id = controls.shown[at].id
  if controls.drags.find(some(id)) >= 0: return
  controls.drags.add Drag(id: id, finger: finger, landed: (x, y))
  var box = controls.shown[at]
  box.track.value = controls.valueNow(at)
  let past = x - box.middle + 0.5 * box.track.thumb
  if finger.isSome or past < 0 or past >= box.track.thumb: controls.moveTo(at, box.valueAt(x))


func stepLeast(track: Track): float =
  ## Say by how much one arrow moves slider.
  if track.step > 0: track.step else: SHARE_STEP * (track.most - track.least)


func slideTo(controls: var Controls, at: int, value: float) =
  ## Move slider to nearest value that it can say, as act that is done, unless it is there.
  ##   Drag of it that is under way tells that end, and begins anew from there.
  let held = controls.shown[at].track.valueHeld(value)
  if controls.shown[at].track.isSame(held, controls.valueNow(at)): return
  let drag = controls.drags.find(some(controls.shown[at].id))
  controls.moveTo(at, held, is_ended = drag < 0)
  controls.tellEnd drag


func slideBy(track: Track, key: KeyControl, value: float): Option[float] =
  ## Say where key sends value; none where key sends no slider.
  ##   Value past end goes on from that end, where its handle stands.
  let
    value = track.valueHeld(value)
    span = track.most - track.least
    step = track.stepLeast
    page = max(SHARE_SLIDER_PAGE * span, step)
  result = case key
    of KeyControl.Right, KeyControl.Up: some(value + step)
    of KeyControl.Left, KeyControl.Down: some(value - step)
    of KeyControl.PageUp: some(value + page)
    of KeyControl.PageDown: some(value - page)
    of KeyControl.Home: some(track.least)
    of KeyControl.End: some(track.most)
    else: none(float)
  if result.isSome: result = some(track.valueHeld(result.get))



#[ Parts that Scroll ]#

func takePart(controls: var Controls, at: int) =
  ## Move this part by `scroll` from here on; one that it leaves stands where it was sent.
  ##   Finger that rests on that one moves nothing more, and presses nothing.
  let id = controls.shown[at].id
  if controls.part == some(id): return
  if controls.part.isSome: controls.sent.add (controls.part.get, controls.scroll.goal)
  controls.part = some(id)
  controls.scroll = Scroll()
  controls.scroll.rest(controls.shown[at].top)
  controls.top_last = controls.shown[at].top


func send(controls: var Controls, at: int, by: float, mover: Mover) =
  ## Send part on by so many pixels from where it goes already, and no further than its ends.
  controls.takePart(at)
  let aim = clamp(controls.scroll.goal + by, 0.0, controls.shown[at].most)
  controls.scroll.ask(aim, mover)


func partFor(controls: Controls, at: int, way: float): int =
  ## Find innermost part around box that can go this way, or innermost one where none can; or -1.
  result = controls.partAround(at)
  var found = result
  while found >= 0:
    let
      box = controls.shown[found]
      top = if controls.part == some(box.id): controls.scroll.goal else: box.top
    if (if way < 0: top > 0 else: top < box.most): return found
    found = controls.partAround(box.around)


func wayInto(box: FrameLaid, part: FrameLaid): float =
  ## Say how far part has to go down to show box.
  ##   Box out of view comes to middle. One that edge cuts goes only until that edge shows it, or
  ##       until it fills part where it is taller.
  let
    is_cut_above = box.y < part.y
    is_cut_below = box.foot > part.foot
    is_taller = box.height > part.height
  if box.foot <= part.y or box.y >= part.foot:
    floor(box.y + HALF * box.height - part.y - HALF * part.height + 0.5)  # Whole pixel, as there.
  elif is_cut_above == is_cut_below: 0.0
  elif is_cut_below != is_taller: box.foot - part.foot
  else: box.y - part.y


func wayNear(frame: FrameLaid, part: FrameLaid): float =
  ## Say how far part has to go down until its nearer edge shows line of text.
  if frame.y < part.y: frame.y - part.y
  elif frame.foot > part.foot: frame.foot - part.foot
  else: 0.0


func reveal(controls: var Controls, at: int, line = none(FrameLaid)) =
  ## Bring box into view at once, in each part that holds it, innermost first.
  ##   Field that is typed into brings `line` of its caret alone, and no further than it has to.
  var
    frame = line.get(controls.shown[at].frame)
    around = controls.shown[at].around
  while around >= 0:
    let box = controls.shown[around]
    if box.layer == Layer.Part:
      # Count from where part was sent since last frame, as by Tab that came before.
      var top_now = box.top
      for (part, top) in controls.sent:
        if part == box.id: top_now = top
      frame.y -= top_now - box.top
      let
        way = if line.isSome: frame.wayNear(box.frame) else: frame.wayInto(box.frame)
        top = clamp(top_now + way, 0.0, box.most)
      if top != top_now: controls.sent.add (box.id, top)
      frame.y -= top - top_now
    around = box.around



#[ Fields ]#

func actOn(controls: var Controls, at: int, act: ActField) =
  ## Keep act on field of last frame until next one answers it.
  ##   Of moves of pointer that follow each other, last one alone counts.
  ##   Key that moves caret or changes text brings its line into view, as on page. Key that steps
  ##       number does not there either.
  let field = controls.shown[at].id
  if act.act in {Act.Stroke, Act.Letters, Act.Paste} and controls.area_owner == some(field):
    controls.reveal(at, some(controls.area))
  if act.act == Act.Drag and controls.acts.len > 0 and controls.acts[^1].act.act == Act.Drag:
    controls.acts[^1].act = act
  elif act.act == Act.Carry and controls.acts.len > 0 and controls.acts[^1].act.act == Act.Carry:
    controls.acts[^1].act.by += act.by
  else: controls.acts.add (field, act)


func endMarking(controls: var Controls) =
  ## Let button go that marks text of field in focus.
  if controls.is_marking:
    controls.actOn(controls.shown.find(controls.focus), ActField(act: Act.Lift))
  controls.is_marking = false


func carryTo(controls: var Controls, x: float) =
  ## Move number along with pointer, once that went far enough across for drag.
  let
    by = x - controls.carry.get.x_last
    is_far = abs(x - controls.carry.get.x_press) >= PIXELS_DRAG_LEAST
  controls.carry.get.x_last = x
  if not (is_far or controls.carry.get.is_moved): return
  controls.carry.get.is_moved = true
  if by != 0:
    let at = controls.shown.find(some(controls.carry.get.id))
    controls.actOn(at, ActField(act: Act.Carry, by: by))


func endCarry(controls: var Controls) =
  ## Let number go that pointer held.
  if controls.carry.isSome and controls.carry.get.is_moved:
    let at = controls.shown.find(some(controls.carry.get.id))
    controls.actOn(at, ActField(act: Act.CarryEnd))
  controls.carry = none(Carry)



#[ Lists ]#

func actOnOpened(controls: var Controls, act: Act, by = 0.0) =
  ## Keep act on list that stands open.
  let at = controls.shown.find(controls.opened)
  if at >= 0: controls.actOn(at, ActField(act: act, by: by))


func light(controls: var Controls, at: int) =
  ## Ask for light on entry that pointer came to, unless it has that already.
  let entry = controls.shown[at].id.index
  if entry == controls.lit and controls.acts.len == 0: return
  if controls.acts.len > 0 and controls.acts[^1].act.act == Act.Light:
    controls.acts[^1].act.by = float(entry)
  else: controls.actOnOpened(Act.Light, by = float(entry))



#[ Focus ]#

func recall(controls: var Controls) =
  ## Keep for group which one of it has keyboard, so Tab comes back to that one.
  let at = controls.shown.find(controls.focus)
  if at < 0: return
  let around = controls.groupAround(at)
  if around < 0: return
  let (group, choice) = (controls.shown[around].id, controls.shown[at].id)
  for kept in controls.recalled.mitems:
    if kept.group == group:
      kept.choice = choice
      return
  controls.recalled.add (group, choice)


func look(controls: var Controls, now: float) =
  ## Find what pointer stands over, as it moved or as boxes did.
  ##   Slider that it drags keeps it, wherever it goes.
  var over = none(Id)
  let drag = controls.drags.find(none(int))
  if drag >= 0: over = some(controls.drags[drag].id)
  elif controls.place.isSome:
    let at = controls.boxAt(controls.place.get.x, controls.place.get.y)
    if at >= 0: over = some(controls.shown[at].id)
  if over != controls.over: (controls.over, controls.moved) = (over, now)


func leave(controls: var Controls) =
  ## Take keyboard from control that has it, whose look of hold ends then.
  let drag = controls.drags.find(controls.focus)
  if controls.held == controls.focus and drag < 0: controls.is_held_shown = false
  controls.tellEnd drag
  if controls.isField(controls.shown.find(controls.focus)):
    controls.is_left = true
    controls.is_marking = false
  controls.held_key = none(Id)
  if controls.opened == controls.focus: controls.actOnOpened Act.Escape  # Page takes set one too.
  controls.focus = none(Id)


func focusAt(controls: var Controls, at: int, is_giving = true) =
  ## Give keyboard to what pointer or finger pressed, and take it from every other one.
  ##   Tab goes on from there, also where that takes no keyboard.
  ##   Press that can move number only takes it, which `is_giving` says.
  let
    id = if at < 0: none(Id) else: some(controls.shown[at].id)
    # Part takes keyboard from Tab alone.
    is_stop = at >= 0 and controls.shown[at].layer != Layer.Part and controls.isStop(at)
  controls.start = Start(id: id, is_after: not is_stop)
  controls.reading = id
  controls.has_key = false
  if is_stop and controls.focus == id: return  # Ring that stood goes on.
  controls.leave
  if is_stop and is_giving: (controls.focus, controls.is_by_pointer) = (id, true)
  controls.is_ringed = false
  controls.recall


func give(controls: var Controls, at: int) =
  ## Give keyboard to control, other than by pointer, and bring it into view.
  let id = some(controls.shown[at].id)
  if controls.focus != id: controls.leave
  (controls.focus, controls.reading, controls.start) = (id, id, Start(id: id))
  controls.recall
  controls.reveal at


func step(controls: var Controls, is_back: bool): bool =
  ## Move focus to next control or back to one before, and tell whether there was any.
  let
    order = controls.shown.ranked
    count = order.len
    before = order.find(controls.shown.find(controls.start.id))
    # Count from box after place where its own box left, and from first one where there is none.
    from_back = if controls.start.is_after: before + 1 else: max(before, 0)
  var
    found = -1
    group_last = -1
    stop = none(int)
  for i in 1..count:
    # Go round once, and end at control that Tab set out from.
    let at = order[if is_back: (from_back-i+count) mod count else: (before+i) mod count]
    if not controls.isStop(at): continue
    # Stop once at each group, which is asked once for all of its choices.
    let group = if controls.isChoice(at): controls.groupAround(at) else: -1
    if group >= 0:
      if group != group_last: (group_last, stop) = (group, controls.stopWithin(group))
      if stop.get(at) != at: continue
    found = at
    break
  # Group that stands alone keeps keyboard, as button that stands alone does.
  if found < 0: found = controls.shown.find(controls.focus)
  if found < 0: return false
  let is_same = controls.focus == some(controls.shown[found].id)
  controls.give found
  controls.is_by_pointer = false
  controls.is_ringed = true
  # Field that Tab comes to has all its text marked, so next letter takes its place.
  if controls.isField(found) and not is_same: controls.actOn(found, ActField(act: Act.MarkAll))
  true


func giveNamed(controls: var Controls, at: int) =
  ## Give keyboard to control that program names, unless it has that.
  if controls.focus == some(controls.shown[at].id): return
  controls.is_ringed = controls.has_key or not controls.is_by_pointer
  controls.give at


func focus*(controls: var Controls, name: string, index = 0, is_marking = false) =
  ## Give keyboard to control by end of this frame, or of next one where none is under way.
  ##   Ring shows where person works by keys, as after `focus()` of page: key came since last press
  ##       of pointer, or pointer gave no control keyboard since Tab did.
  ##   Field gets its caret back where it stood. `is_marking` marks all of its text, as `select()`
  ##       of page does, so next letter takes its place.
  controls.wanted = some(name.toId(index))
  controls.is_marking_wanted = is_marking
  # Mark at once where field has keyboard already, so next letter takes place of it all.
  let at = controls.shown.find(controls.wanted)
  if is_marking and controls.focus == controls.wanted and controls.isField(at):
    controls.actOn(at, ActField(act: Act.MarkByProgram))
    controls.is_marking_wanted = false


func blur*(controls: var Controls) =
  ## Take keyboard from controls, so scene has each key; Tab still goes on from where it was.
  ##   Way back comes to that control itself first, as after `blur()` of page.
  ##   Program calls it after press by pointer, where keys of its scene matter more than button.
  if controls.focus.isSome: controls.start.is_after = true
  controls.leave
  controls.reading = none(Id)



#[ Acts of Pointer ]#

func takeMotion*(controls: var Controls; x, y, now: float): bool {.discardable.} =
  ## Follow pointer, and tell whether it is over controls, so scene shows nothing under it.
  ##   Who has button that is down has pointer too, wherever it goes.
  if controls.place != some((x: x, y: y)):
    controls.place = some((x: x, y: y))
    controls.moved = now
    let drag = controls.drags.find(none(int))
    if drag >= 0:
      let at = controls.shown.find(some(controls.drags[drag].id))
      if at >= 0: controls.moveTo(at, controls.shown[at].valueAt(x))
    if controls.is_marking:
      controls.actOn(controls.shown.find(controls.focus), ActField(act: Act.Drag, x: x, y: y))
    if controls.carry.isSome: controls.carryTo x
    if controls.opened.isSome and not controls.isBarHeld:
      let at = controls.boxAt(x, y)
      if controls.isEntry(at): controls.light at
  controls.look(now)
  case controls.side
  of Side.Nobody: controls.isOurs(controls.shown.find(controls.over))
  of Side.Scene: false
  of Side.Controls: true


func takeLeave*(controls: var Controls, now: float) =
  ## Let pointer go, as it left window.
  controls.place = none(tuple[x, y: float])
  controls.look(now)


func countPress(controls: var Controls; x, y, now: float) =
  ## Count press in row with those that came right before it, near to it.
  ##   Fourth one begins anew, as in Chromium 159 on Linux on 2027-01-02.
  let is_next = controls.last.count in 1..2 and now - controls.last.at <= SECONDS_PAIR and
      abs(x - controls.last.x) <= PIXELS_PAIR and abs(y - controls.last.y) <= PIXELS_PAIR
  controls.last = (x, y, now, if is_next: controls.last.count + 1 else: 1)


func openNumber(controls: var Controls, at: int) =
  ## Give keyboard to field of number that was pressed, with all its text marked.
  ##   Next letter then takes place of whole number.
  controls.focusAt at
  controls.reveal at
  controls.actOn(at, ActField(act: Act.MarkByProgram, is_marking: true))


func pressField(
  controls: var Controls;
  at: int;
  x, y, now: float;
  modifiers: set[Modifier] = {};
  is_finger = false
) =
  ## Put caret of field at pointer or finger, or mark word, or all, by press in row.
  ##   Finger counts by its place across alone, as on page. So it counts as if on line of text.
  let frame = controls.shown[at].frame
  controls.actOn(
    at,
    ActField(
      act: Act.Press,
      x: x,
      y: if is_finger: frame.y + 0.5 * frame.height else: y,
      count: controls.last.count,
      is_marking: Modifier.Shift in modifiers,
    )
  )


func takeButtonDown*(
  controls: var Controls; button: ButtonMouse; x, y, now: float; modifiers: set[Modifier] = {}
): bool =
  ## Take button that goes down, and tell whether controls have it.
  ##   Field alone asks for `modifiers`, since Shift has press mark up to it.
  ##   Field of number that had no keyboard gets it as left button lifts, unless drag moved it.
  ##     Control that had keyboard loses it at press all same.
  if button in controls.buttons: controls.endDrag none(int)  # Its lift never came, so ends here.
  controls.endCarry
  controls.takeMotion(x, y, now)
  if button == ButtonMouse.Left: controls.countPress(x, y, now)
  else: controls.last = (x, y, now, 0)
  if controls.opened.isSome:
    # Take entry as button lifts, and shut list by press beside it, which nothing else gets.
    #   Bar that stands over it is held as any control, but takes no keyboard.
    let
      at = controls.boxAt(x, y)
      is_over = controls.isOverList(at)
    controls.buttons.incl button
    controls.side = Side.Controls
    controls.held = if is_over and controls.isPressable(at): some(controls.shown[at].id)
      else: none(Id)
    controls.is_held_shown = button == ButtonMouse.Left
    if not is_over and not controls.isInList(at): controls.actOnOpened Act.Escape
    return true
  let
    at = controls.boxAt(x, y)
    is_carrying = button == ButtonMouse.Left and controls.isNumber(at) and
        controls.focus != some(controls.shown[at].id)
  if controls.buttons == {}:
    controls.side = if controls.isOurs(at): Side.Controls else: Side.Scene
  if is_carrying: controls.focusAt(at, is_giving = false) else: controls.focusAt(at)
  controls.buttons.incl button
  let is_taking = controls.isSlider(at) or controls.isField(at) or controls.isList(at) or
      controls.isPressable(at)
  controls.held = if is_taking: some(controls.shown[at].id) else: none(Id)
  controls.is_held_shown = button == ButtonMouse.Left
  if controls.isSlider(at) and button == ButtonMouse.Left: controls.beginDrag(at, x, y)
  if is_carrying: controls.carry = some(Carry(id: controls.shown[at].id, x_press: x, x_last: x))
  elif controls.isField(at):
    case button
    of ButtonMouse.Left:
      controls.pressField(at, x, y, now, modifiers)
      controls.is_marking = true
    of ButtonMouse.Middle, ButtonMouse.Right:
      controls.actOn(at, ActField(act: Act.PressOther, x: x, y: y))
    of ButtonMouse.Other: discard
  if controls.isList(at) and button == ButtonMouse.Left:
    controls.actOn(at, ActField(act: Act.Open))
  controls.side == Side.Controls


func takeButtonUp*(controls: var Controls; button: ButtonMouse; x, y, now: float): bool =
  ## Take button that lifts, and tell whether controls had it.
  ##   Left one presses control that it lifts over, where last button went down on that too.
  ##   Any button that lifts ends press, so right one that comes and goes takes it back.
  ##     It ends hold of Space too, which else would press again.
  ##   Middle one pastes in field that it went down on, wherever it lifts.
  ##   Any button takes entry of open list that it lifts over, wherever it went down, as on page.
  controls.takeMotion(x, y, now)
  let held = controls.shown.find(controls.held)
  result = controls.side == Side.Controls
  controls.buttons.excl button
  if controls.buttons == {}: controls.side = Side.Nobody
  let at = controls.boxAt(x, y)
  if controls.opened.isSome and not controls.isBarHeld:
    if controls.isEntry(at): controls.actOnOpened(Act.Take, by = float(controls.shown[at].id.index))
  elif button == ButtonMouse.Left and controls.isPressable(at) and
      controls.held == some(controls.shown[at].id):
    controls.pressed = controls.held
  controls.held = none(Id)
  controls.held_key = none(Id)
  if controls.endDrag(none(int)): controls.look(now)
  if button == ButtonMouse.Left:
    controls.endMarking
    let opened =
      if controls.carry.isSome and not controls.carry.get.is_moved:
        controls.shown.find some(controls.carry.get.id)
      else: -1
    controls.endCarry
    if opened >= 0: controls.openNumber opened  # Wherever it lifts, as on page.
  if button == ButtonMouse.Middle and controls.isField(held) and
      controls.focus == some(controls.shown[held].id):
    let is_moved = (x, y) != (controls.last.x, controls.last.y)
    controls.actOn(held, ActField(act: Act.PasteMarked, x: x, y: y, is_marking: is_moved))


func takeTurn*(
  controls: var Controls; x, y, notches, now: float; modifiers: set[Modifier]; lines = none(uint32)
): bool =
  ## Take turn of wheel, in notches away from person, and tell whether controls have it.
  ##   It moves innermost part under pointer that can go that way, and stays with it for one run.
  ##   Whole notches glide. Part of one, as touchpad sends it, moves part at once.
  ##   `lines` is what person told Windows to scroll for one notch.
  ##   Field of number that has keyboard takes it instead: each turn is one step, however far.
  ##     Run that began elsewhere goes past it, so nobody changes number by scrolling past it.
  controls.takeMotion(x, y, now)
  var at = controls.boxAt(x, y)
  if not controls.isOurs(at): return false
  result = true
  if controls.opened.isSome and controls.isOverList(at):
    at = controls.shown.find(some(NAME_ENTRIES.toId(0)))  # Turn over its bar scrolls list.
  elif controls.opened.isSome and not controls.isInList(at):
    controls.actOnOpened Act.Escape
    return
  if modifiers * {Modifier.Shift, Modifier.Control} != {}: return  # Browser zooms or goes across.
  var bits = 0
  for modifier in modifiers: bits = bits or 1 shl ord(modifier)
  if not controls.turns.isSameRun(now, x, y, bits):
    controls.part_turned = none(Id)
    controls.number_turned =
      if controls.isNumber(at) and controls.focus == some(controls.shown[at].id): controls.focus
      else: none(Id)
  if controls.number_turned.isSome:
    if notches != 0 and controls.focus == controls.number_turned and
        controls.focus == some(controls.shown[at].id):
      controls.actOn(at, ActField(act: if notches > 0: Act.Raise else: Act.Lower))
    return

  # Choose part for new run.
  var part = controls.shown.find(controls.part_turned)
  if part < 0:
    part = controls.partFor(at, -notches)
    if part < 0: return
    controls.part_turned = some(controls.shown[part].id)
  let way = -notches * lines.pixelsTurn(controls.shown[part].frame.height)
  if notches == float(int(notches)): controls.send(part, way, Mover.Wheel)
  else:
    controls.takePart(part)
    controls.scroll.rest clamp(controls.scroll.goal + way, 0.0, controls.shown[part].most)



#[ Acts of Finger ]#

func takeFingerDown*(controls: var Controls; finger: int; x, y, now: float): bool =
  ## Take finger that comes down, and tell whether controls have it until it lifts.
  ##   Finger on scene takes keyboard from control at once, where page waits until it lifts.
  let at = controls.boxAt(x, y)
  if not controls.isOurs(at):
    controls.focusAt(at)
    return false
  let part = controls.partAround(at)
  if part >= 0 and not controls.scroll.isHeld: controls.takePart(part)
  if finger in controls.fingers: controls.endDrag some(finger)  # Its lift never came, so ends here.
  else: controls.fingers.add finger
  controls.scroll.land(finger, x, y, now, is_scrolling = part >= 0)
  let slider = controls.boxMeant(x, y)
  if controls.isSlider(slider): controls.beginDrag(slider, x, y, some(finger))
  true


func takeFingerMotion*(controls: var Controls; finger: int; x, y, now: float): bool =
  ## Follow finger, and tell whether controls have it.
  result = finger in controls.fingers
  let drag = controls.drags.find(some(finger))
  if drag >= 0:
    let (across, down) = (
      x - controls.drags[drag].landed.x, y - controls.drags[drag].landed.y
    )
    if controls.drags[drag].way == Way.Unknown and hypot(across, down) > PIXELS_SLOP:
      controls.drags[drag].way = if abs(across) >= abs(down): Way.Across else: Way.Down
    if controls.drags[drag].way == Way.Across:
      let at = controls.shown.find(some(controls.drags[drag].id))
      if at >= 0: controls.moveTo(at, controls.shown[at].valueAt(x))
      return
  if result: controls.scroll.move(finger, x, y, now)


func takeFingerUp*(
  controls: var Controls; finger: int; x, y, now: float; is_cancelled = false
): bool =
  ## Take finger that lifts, and tell whether controls had it.
  ##   One that never went far presses what stands under it, or near it where that is nothing.
  let place = controls.fingers.find(finger)
  if place < 0: return false
  controls.fingers.del place
  let is_sliding = controls.endDrag(some(finger))
  # Slider takes no keyboard from finger, as on page.
  #   Open list takes entry under middle of finger alone, since each place beside it shuts it.
  if controls.scroll.lift(finger, controls.height, now, is_cancelled or is_sliding):
    let at = if controls.opened.isSome: controls.boxAt(x, y) else: controls.boxMeant(x, y)
    if controls.isSlider(at): return true
    if controls.opened.isSome:
      if controls.isEntry(at):
        controls.actOnOpened(Act.Take, by = float(controls.shown[at].id.index))
      elif controls.isOverList(at):
        if controls.isPressable(at): controls.pressed = some(controls.shown[at].id)
      elif not controls.isInList(at): controls.actOnOpened Act.Escape
      return true
    let is_open = at >= 0 and controls.focus == some(controls.shown[at].id)
    controls.focusAt(at)
    if controls.isNumber(at) and not is_open:
      controls.countPress(x, y, now)
      controls.openNumber at
    elif controls.isField(at):
      controls.countPress(x, y, now)
      controls.pressField(at, x, y, now, is_finger = true)
      controls.actOn(at, ActField(act: Act.Lift))
    if controls.isList(at): controls.actOn(at, ActField(act: Act.Open))
    if controls.isPressable(at):
      controls.pressed = some(controls.shown[at].id)
      (controls.tapped, controls.tapped_until) = (controls.pressed, now + SECONDS_TAP)
      controls.held_key = none(Id)  # Space would press again.
  true



#[ Acts of Keyboard ]#

func scrollBy(controls: var Controls, key: KeyControl, is_back: bool): bool =
  ## Scroll part that has keyboard, or that person pressed last, and tell whether there is one.
  let sign = case key
    of KeyControl.Up, KeyControl.PageUp, KeyControl.Home: -1.0
    of KeyControl.Down, KeyControl.PageDown, KeyControl.End: 1.0
    of KeyControl.Space: (if is_back: -1.0 else: 1.0)
    else: return false
  let part = controls.partFor(controls.shown.find(controls.reading), sign)
  if part < 0: return false
  let way = case key
    of KeyControl.Up, KeyControl.Down: PIXELS_ARROW
    of KeyControl.Home, KeyControl.End: controls.shown[part].most
    else: floor(SHARE_PAGE * controls.shown[part].frame.height)  # Page is whole pixels there.
  controls.send(part, sign * way, Mover.Key)
  true


const KEYS_PRINTING = {
  KeyControl.Space, KeyControl.A, KeyControl.C, KeyControl.V, KeyControl.X, KeyControl.Y,
  KeyControl.Z, KeyControl.Letter
}
  ## List keys that write in field where no other key changes them.
  ##   Internal of glazier: `acts.nim` reads it too.


func toAct(key: KeyControl, modifiers: set[Modifier]): Option[ActField] =
  ## Say what key does to field; none where it does nothing there.
  ##   Table is that of `editing_behavior.cc` in Chromium 159 for Linux and Windows.
  ##     Left out: Alt with Backspace, which undoes on Windows alone.
  let
    is_shifted = Modifier.Shift in modifiers
    is_controlled = Modifier.Control in modifiers

  func stroke(plain, controlled: Stroke): Option[ActField] =
    ## Name key that goes on by letter, and by word with Control.
    some(ActField(
      act: Act.Stroke, stroke: if is_controlled: controlled else: plain, is_marking: is_shifted
    ))

  func act(act: Act, is_meant: bool): Option[ActField] =
    ## Name act that key does where its modifiers are right.
    if is_meant: some(ActField(act: act)) else: none(ActField)

  if modifiers * {Modifier.Alt, Modifier.Command} != {}: return
  case key
  of KeyControl.Left: stroke(Stroke.LetterLeft, Stroke.WordLeft)
  of KeyControl.Right: stroke(Stroke.LetterRight, Stroke.WordRight)
  of KeyControl.Home, KeyControl.Up: stroke(Stroke.TextStart, Stroke.TextStart)
  of KeyControl.End, KeyControl.Down: stroke(Stroke.TextEnd, Stroke.TextEnd)
  of KeyControl.Backspace:
    if not (is_controlled and is_shifted): stroke(Stroke.EraseLetterLeft, Stroke.EraseLeft)
    elif defined(windows): none(ActField)
    else: stroke(Stroke.EraseTextLeft, Stroke.EraseTextLeft)
  of KeyControl.Delete:
    if not is_shifted: stroke(Stroke.EraseLetterRight, Stroke.EraseRight)
    else: act(Act.Cut, not is_controlled)
  of KeyControl.Insert:
    if is_shifted: act(Act.Paste, not is_controlled) else: act(Act.Copy, is_controlled)
  of KeyControl.A: act(Act.MarkAll, is_controlled and not is_shifted)
  of KeyControl.C: act(Act.Copy, is_controlled and not is_shifted)
  of KeyControl.X: act(Act.Cut, is_controlled and not is_shifted)
  of KeyControl.V: act(Act.Paste, is_controlled)
  of KeyControl.Z: act(if is_shifted: Act.Redo else: Act.Undo, is_controlled)
  of KeyControl.Y: act(Act.Redo, is_controlled and not is_shifted)
  of KeyControl.Enter: act(Act.Enter, modifiers <= {Modifier.Shift})
  of KeyControl.Escape: act(Act.Escape, modifiers == {})
  of KeyControl.Tab, KeyControl.Space, KeyControl.PageUp, KeyControl.PageDown, KeyControl.F4,
      KeyControl.Letter, KeyControl.Other:
    none(ActField)


func toStep(key: KeyControl, modifiers: set[Modifier]): Option[ActField] =
  ## Say which way arrow steps number; none for Alt with Down, which does nothing on page.
  ##   Each other key that is held with it changes nothing there.
  if key == KeyControl.Up: some(ActField(act: Act.Raise))
  elif Modifier.Alt in modifiers: none(ActField)
  else: some(ActField(act: Act.Lower))


func takeKeyField(
  controls: var Controls, at: int, key: KeyControl, modifiers: set[Modifier], is_repeated: bool
): bool =
  ## Take key that field in focus answers, and tell whether it did.
  ##   Key that prints is its too: text that it makes comes to `takeLetters`.
  let act =
    if controls.shown[at].is_number and key in {KeyControl.Up, KeyControl.Down}:
      key.toStep(modifiers)
    else: key.toAct(modifiers)
  if act.isNone: return key in KEYS_PRINTING and modifiers <= {Modifier.Shift}
  result = true
  if is_repeated and act.get.act in {Act.Enter, Act.Escape}: return
  controls.actOn(at, act.get)
  if act.get.act == Act.Escape: controls.blur


func isInSight(controls: Controls, at: int): bool =
  ## Tell whether any of box shows in window; page opens no list that is scrolled away.
  let box = controls.shown[at].shown
  box.width > 0 and box.height > 0 and box.foot > 0 and box.y < controls.height


func actOnBlank(controls: var Controls, at: int) = controls.actOn(
  at, ActField(act: Act.Blank, by: float(controls.isInSight(at)))
)
  ## Keep blank for shut list, where it goes on with word, or opens list that is in sight.


func takeKeyList(
  controls: var Controls, at: int, key: KeyControl, modifiers: set[Modifier], is_repeated: bool
): bool =
  ## Take key that list in focus answers, and tell whether it did.
  ##   List that stands open has each key. Shut one leaves those that do nothing there on page.
  ##   Arrow with Alt opens it and shuts it.
  ##   Space opens shut list, unless it goes on with word. So text of that key is none of it.
  let
    is_open = controls.opened == some(controls.shown[at].id)
    is_plain = modifiers == {}
    is_shiftable = modifiers <= {Modifier.Shift}
    is_alternate = Modifier.Alt in modifiers and key in {KeyControl.Up, KeyControl.Down}

  template step(act_asked: Act, way: float) =
    ## Go on by key so far, or back.
    controls.actOn(at, ActField(act: act_asked, by: way))

  if is_open:
    result = true
    case key
    of KeyControl.Enter: controls.actOnOpened Act.Enter
    of KeyControl.Tab:
      if Modifier.Control notin modifiers: controls.actOnOpened Act.Enter
    of KeyControl.Escape: controls.actOnOpened Act.Escape
    of KeyControl.Up, KeyControl.Down:
      if is_alternate: controls.actOnOpened Act.Escape
      else: step(Act.Step, if key == KeyControl.Up: -1 else: 1)
    of KeyControl.PageUp: step(Act.Page, -1)
    of KeyControl.PageDown: step(Act.Page, 1)
    of KeyControl.Home: step(Act.End, -1)
    of KeyControl.End: step(Act.End, 1)
    else: discard
  elif is_alternate or
      (is_shiftable and key in {KeyControl.Enter, KeyControl.Space, KeyControl.F4}):
    result = true
    controls.is_blank_due = key == KeyControl.Space
    if is_repeated: return
    if key == KeyControl.Space: controls.actOnBlank at
    elif controls.isInSight(at): controls.actOn(at, ActField(act: Act.Open))
  elif is_plain:
    result = true
    case key
    of KeyControl.Up, KeyControl.Left: step(Act.Step, -1)
    of KeyControl.Down, KeyControl.Right: step(Act.Step, 1)
    of KeyControl.PageUp: step(Act.Page, -1)
    of KeyControl.PageDown: step(Act.Page, 1)
    of KeyControl.Home: step(Act.End, -1)
    of KeyControl.End: step(Act.End, 1)
    else: result = key in KEYS_PRINTING
  else: result = is_shiftable and key in KEYS_PRINTING


func takeLetters*(controls: var Controls, text: openArray[char]): bool =
  ## Take text that keys made, and tell whether field or list in focus has it.
  ##   Longer text than field can hold is cut there.
  let at = controls.shown.find(controls.focus)
  if not (controls.isField(at) or controls.isList(at)): return false
  let typed = text.toTyped(0, 0)
  if controls.isList(at) and typed.text[0] == ' ' and typed.text[1] == '\0':
    # Leave out blank whose key did all. One that comes alone does what that key does.
    if controls.is_blank_due: controls.is_blank_due = false
    elif controls.opened.isNone: controls.actOnBlank at
    else: controls.actOn(at, ActField(act: Act.Letters, letters: typed.text))
    return true
  # Leave out sign that key with Control sends, which prints nothing.
  if typed.text[0] >= ' ' and typed.text[0] != '\x7f':
    controls.actOn(at, ActField(act: Act.Letters, letters: typed.text))
  true


func takeKeyDown*(
  controls: var Controls, key: KeyControl, modifiers: set[Modifier] = {}, is_repeated = false
): bool =
  ## Take key that goes down, and tell whether controls have it, so scene does nothing by it.
  ##   Call it for each key, also for one that no control answers, since ring shows after any.
  ##   Key that is held stays with who had it first.
  controls.has_key = true
  controls.is_blank_due = false
  if controls.focus.isSome: controls.is_ringed = true
  if is_repeated and key notin controls.keys: return false
  let
    at = controls.shown.find(controls.focus)
    kind = if at >= 0 and controls.shown[at].layer == Layer.Control: some(controls.shown[at].kind)
      else: none(KindControl)
    is_plain = modifiers == {}
    is_shifted = modifiers == {Modifier.Shift}
  let slid =
    if (is_plain or is_shifted) and at >= 0 and controls.shown[at].layer == Layer.Slider:
      controls.shown[at].track.slideBy(key, controls.valueNow(at))
    else: none(float)
  if slid.isSome:
    result = true
    controls.slideTo(at, slid.get)
  elif controls.isField(at) and controls.takeKeyField(at, key, modifiers, is_repeated):
    result = true
  elif controls.isList(at) and controls.takeKeyList(at, key, modifiers, is_repeated):
    result = true
  elif is_plain or is_shifted:
    case key
    of KeyControl.Tab: result = controls.step(is_back = is_shifted)
    of KeyControl.Space:
      if kind in [some(KindControl.Button), some(KindControl.Tick), some(KindControl.Choice)]:
        if not is_repeated: controls.held_key = controls.focus
        result = true
      elif kind != some(KindControl.View): result = controls.scrollBy(key, is_shifted)
    of KeyControl.Enter:
      result = kind in [some(KindControl.Button), some(KindControl.Link)]
      controls.tellEnd controls.drags.find(controls.focus)
      if result:
        controls.pressed = controls.focus
        controls.held_key = none(Id)
        controls.is_held_shown = controls.is_held_shown and controls.held != controls.focus
    of KeyControl.Up, KeyControl.Down, KeyControl.Left, KeyControl.Right:
      if kind == some(KindControl.Choice):
        let beside = controls.choiceBeside(at, is_back = key in {KeyControl.Up, KeyControl.Left})
        if beside != at:
          controls.give beside
          controls.is_ringed = true
          controls.is_by_pointer = false
          controls.pressed = controls.focus
        result = true
      else: result = is_plain and controls.scrollBy(key, is_back = false)
    of KeyControl.PageUp, KeyControl.PageDown, KeyControl.Home, KeyControl.End:
      result = is_plain and controls.scrollBy(key, is_back = false)
    else: discard
  if result: controls.keys.incl key else: controls.keys.excl key


func takeKeyUp*(controls: var Controls, key: KeyControl): bool =
  ## Take key that lifts, and tell whether controls had it on its way down.
  ##   Space presses control here, where it still has keyboard.
  result = key in controls.keys
  controls.keys.excl key
  if key != KeyControl.Space: return
  let at = controls.shown.find(controls.held_key)
  if at >= 0 and
      not (controls.shown[at].kind == KindControl.Choice and controls.shown[at].is_chosen):
    controls.pressed = controls.held_key
  controls.held_key = none(Id)


func takeKeysLost*(controls: var Controls) =
  ## Let each key go and press nothing, as window lost keyboard to other one.
  controls.held_key = none(Id)
  controls.keys = {}



#[ What Program Asks ]#

func isAnswering*(controls: Controls): bool =
  ## Tell whether control was pressed, so next frame has to answer before any later act is taken.
  ##   Slider whose act ended is such one too, and so is field that person left or entered.
  ##     Undo is one as well, since it can give other field keyboard. Letters wait in order.
  const acts_last = {
    Act.Enter, Act.Escape, Act.Undo, Act.Redo, Act.CarryEnd, Act.StepByProgram,
    Act.WriteByProgram, Act.Open, Act.Blank, Act.Take
  }
  controls.pressed.isSome or controls.is_left or controls.moved_sliders.anyIt(it.is_ended) or
      (controls.acts.len > 0 and controls.acts[^1].act.act in acts_last)


func isHandingOn(controls: Controls): bool {.used.} =  # Used in `acts.nim`.
  ## Tell whether program named other control for keyboard, and no frame gave it yet.
  ##   Internal of glazier: `acts.nim` takes no event until then, since it would go to old one.
  ##     Program that names control in each round gets its events still, also where none has name.
  controls.wanted.isSome and controls.wanted notin [controls.focus, controls.unmet]


func isTyping*(controls: Controls): bool =
  ## Tell whether field or list has keyboard now, so plain letter is for it, and no key of program.
  ##   It changes with each act, so program asks it between two frames too.
  let at = controls.shown.find(controls.focus)
  controls.isField(at) or controls.isList(at)

func isWriting(controls: Controls): bool = controls.isField(controls.shown.find(controls.focus))
  ## Tell whether field has keyboard, whose caret blinks.


func secondsDark(controls: Controls, moment: float): float =
  ## Count seconds since caret was shown last anew: first half of them it shows, then it hides.
  floorMod(moment - controls.acted_at, 2 * SECONDS_CARET)


func isCaretDark*(controls: Controls): bool =
  ## Tell whether caret of field in focus is hidden for now, as it blinks.
  ##   It is hidden too while other window has keyboard, as on page.
  controls.isWriting and
      (controls.is_away or controls.secondsDark(controls.moment) >= SECONDS_CARET)


func secondsRest*(controls: Controls, now: float): Option[float] =
  ## Count seconds until caret of field blinks next; none where no field has keyboard.
  ##   Window that rests waits no longer, and draws then; `awaitEvent` of `acts.nim` sees to it.
  if controls.isWriting and not controls.is_away:
    some(SECONDS_CARET - floorMod(controls.secondsDark(now), SECONDS_CARET))
  else: none(float)

func wake*(controls: var Controls, now: float) = controls.moment = max(controls.moment, now)
  ## Say how late it is, as wait for next event ended, so `isMoving` knows of caret that blinked.


func looks(controls: Controls): Looks =
  ## Read what next frame would show.
  Looks(
    over: controls.over, focus: controls.focus, held_key: controls.held_key,
    held: if controls.is_held_shown: controls.held else: none(Id),
    is_ringed: controls.focus.isSome and controls.is_ringed,
    is_dark: controls.isCaretDark,
    place: if controls.is_held_shown and controls.held.isSome: controls.place
      else: none(tuple[x, y: float])
  )


func isMoving*(controls: Controls): bool =
  ## Tell whether next frame can show controls elsewhere or otherwise, so window has to draw it.
  ##   Window that rests asks it after each event: pointer that moves within one control says no,
  ##       unless it holds that control, which then can follow it as bar does.
  ##   Frame that answers press asks for one more, since answer can change what it drew before.
  controls.isAnswering or controls.has_answered or controls.looks != controls.looks_drawn or
      controls.sent.len > 0 or controls.wanted.isSome or controls.clicks.len > 0 or
      controls.tapped.isSome or
      controls.moved_sliders.len > 0 or controls.acts.len > 0 or controls.is_pulling or
      (controls.part.isSome and controls.scroll.isMoving)

func isDragCut*(controls: Controls): bool = controls.is_drag_cut
  ## Tell whether slider left in last frame, while person dragged it and had changed its value.
  ##   No frame declares it then, so none can tell its end. Ask this after `finish`, and keep step.


func isPointerTaken*(controls: Controls): bool =
  ## Tell whether pointer is for controls now, so scene shows nothing under it.
  controls.side == Side.Controls or
      (controls.side == Side.Nobody and controls.isOurs(controls.shown.find(controls.over)))

func presses*(controls: Controls): int = controls.last.count
  ## Count last press of left button with those that came right before it, near to it.
  ##   It is `detail` of event `mousedown` of page: one, two, three, and then one again.
  ##   Press of other button ends row, and counts as 0 here.
  ##   Ask it right after `take` of press, as where second one marks word that program drew.


func shape*(controls: Controls): PointerShape =
  ## Say how pointer looks where it stands, as browser does; `showPointer` of window shows it.
  ##   Topmost box under it says so, whatever button holds.
  ##     Slider or number keeps its own while it is dragged, wherever pointer goes.
  ##   It is arrow where no box stands. Program shows other one in its place over its scene, where
  ##       `isPointerTaken` is false. So scene keeps its own too while it is turned.
  ##   It changes with each motion, so program that draws no frame for one asks it right after that.
  if controls.carry.isSome and controls.carry.get.is_moved: return PointerShape.Across
  let at = controls.shown.find(controls.over)
  if at >= 0: result = controls.shown[at].shape

func place*(controls: Controls): Option[tuple[x, y: float]] = controls.place
  ## Read where pointer stands in window, as for control that follows it while it is held.



#[ What Screen Reader Asks ]#

func clickFirst(controls: var Controls) =
  ## Press control that program asked for first, once frame stands that had no act to answer.
  ##   So control stands as answer to each act before it left that: enabled, grey or gone.
  ##   Field that loses keyboard by it tells end of its edits before that, as on page.
  while controls.clicks.len > 0:
    let
      id = controls.clicks[0]
      at = controls.shown.find(some(id))

    template isWaiting(): bool =
      ## Tell whether frame has to come before press.
      controls.has_acts or controls.isAnswering or controls.acts.len > 0

    if isWaiting(): return
    if at >= 0 and controls.shown[at].is_enabled:  # Neither sheet nor part is.
      if controls.isField(at): controls.giveNamed at
      elif controls.focus != some(id): controls.focusAt at
      if isWaiting(): return  # It has keyboard by now, and gets press once that is told.
      if controls.isPressable(at): (controls.pressed, controls.held_key) = (some(id), none(Id))
      elif controls.isList(at):
        controls.actOn(at, ActField(act: if controls.opened == some(id): Act.Escape else: Act.Open))
    controls.clicks.delete 0


func click*(controls: var Controls, name: string, index = 0) =
  ## Press control as screen reader asks, and as its button of mouse would.
  ##   It gets keyboard, and next frame that is free answers press. Button shows no ring by that.
  ##     Space that is down on it lifts without second press, as on page.
  ##   List opens, or shuts where it stands open. Slider and view get keyboard alone.
  ##     So does field, as by `focus`, so ring of what comes after it still shows by keys before it.
  ##   One that is grey, or does not stand in last frame, does nothing.
  ##   Nothing but field scrolls into view by it, as on page.
  controls.clicks.add name.toId(index)
  if not controls.is_laying: controls.clickFirst


func write*(controls: var Controls; name, text: string; index = 0) =
  ## Put text in field in place of all that it holds, as screen reader asks; next frame answers.
  ##   It is done at once: `is_changed` and `is_ended` tell of it, and keyboard stays where it is.
  ##   Undo forgets that field, as on page. Text that is too long for field is cut.
  ##   Field of number takes text that says number, and so does slider. Other text changes nothing.
  let at = controls.shown.find(some(name.toId(index)))
  if controls.isSlider(at):
    let number = text.toNumber
    if number.isSome: controls.slideTo(at, number.get)
  elif controls.isField(at):
    var line = text
    line.setLen(line.joinLines)
    controls.actOn(
      at, ActField(act: Act.WriteByProgram, letters: line.toTyped(line.len, line.len).text)
    )


func stepBy*(controls: var Controls, name: string, steps: int, index = 0) =
  ## Move slider or number by so many of its steps, up where that is over zero, as reader asks.
  ##   It is done at once, and keyboard stays where it is; next frame answers it.
  ##   All of them are one act, so one undo takes back those of number.
  let at = controls.shown.find(some(name.toId(index)))
  if steps == 0: return
  if controls.isSlider(at):
    let track = controls.shown[at].track
    controls.slideTo(at, track.valueHeld(controls.valueNow(at)) + float(steps) * track.stepLeast)
  elif controls.isNumber(at):
    controls.actOn(at, ActField(act: Act.StepByProgram, by: float(steps)))



#[ What Stands in Frame ]#

func isInternal(box: Box): bool =
  ## Tell whether glazier declared box for itself: cut, or what open list takes pointer by.
  box.layer == Layer.Cut or box.id.name in [hash(NAME_VEIL), hash(NAME_ENTRIES)]

func isEntry(box: Box): bool = box.id.name == hash(NAME_ENTRY)
  ## Tell whether box is entry of list that stands open.


func form(box: Box): FormStanding =
  ## Say what box is, by routine of program that declared it.
  if box.isEntry: return FormStanding.Entry
  case box.layer
  of Layer.Sheet: FormStanding.Sheet
  of Layer.Part: FormStanding.Part
  of Layer.Cut, Layer.Group: FormStanding.Group
  of Layer.Control: FormStanding.Control
  of Layer.Slider: FormStanding.Slider
  of Layer.Field: (if box.is_number: FormStanding.Number else: FormStanding.Field)
  of Layer.List: FormStanding.List


func named(controls: Controls, at: int): Named =
  ## Read name of box of last frame.
  (controls.words_shown[controls.shown[at].name], controls.shown[at].id.index)


func holder(controls: Controls, at: int): int =
  ## Find what program declared it in, or -1; that of entry is its list.
  ##   Person can have shut that one since last whole frame.
  if controls.shown[at].isEntry: return controls.shown.find(controls.opened_shown)
  result = controls.shown[at].around
  while result >= 0 and controls.shown[result].isInternal: result = controls.shown[result].around


func placeUnder(controls: Controls): int =
  ## Find what stands under pointer, or -1.
  result = controls.shown.find(controls.over)
  if result >= 0 and controls.shown[result].isInternal: result = -1


func toStanding(controls: Controls; at, under: int): Standing =
  ## Say what stands there, in words of program that declared it; `under` is place under pointer.
  let
    box = controls.shown[at]
    (is_entry, holder) = (box.isEntry, controls.holder(at))
    name = controls.named(if is_entry and holder >= 0: holder else: at).name
  Standing(
    name: name,
    index: box.id.index,
    form: box.form,
    kind: box.kind,
    holder: if holder >= 0: some(controls.named(holder)) else: none(Named),
    frame: box.frame,
    shown: box.shown,
    is_enabled: box.is_enabled or box.layer in {Layer.Sheet, Layer.Part, Layer.Group},
    is_chosen: box.is_chosen,
    is_lit: is_entry and controls.lit == box.id.index,
    is_focused: controls.focus == some(box.id),
    is_over: at == under
  )


func standing*(controls: Controls): seq[Standing] =
  ## List what stands in last whole frame, in order in which Tab walks it.
  ##   It is for who asks from outside: screen reader of system, and script that drives window.
  ##     Each sheet, part and group stands there too, before what it holds of its own rank.
  ##   Entries of open list that show come last, whatever rank all else has.
  ##     `takeEntry` of lists takes one as reader asks.
  ##   It is made anew at each call, so call it where somebody listens, and not in each frame.
  let (under, order) = (controls.placeUnder, controls.shown.ranked)
  for is_entry in [false, true]:
    for at in order:
      if controls.shown[at].isEntry == is_entry and not controls.shown[at].isInternal:
        result.add controls.toStanding(at, under)


func focused*(controls: Controls): Option[Standing] =
  ## Say what has keyboard; none where keys are for scene.
  let at = controls.shown.find(controls.focus)
  if at >= 0: result = some(controls.toStanding(at, controls.placeUnder))


func under*(controls: Controls): Option[Standing] =
  ## Say what stands under pointer, topmost; none where nothing does, or none ever came.
  ##   Press of pointer falls on it. It is sheet or part itself where no control stands there.
  ##   Window beside open list is nothing, though that list takes each press there.
  let at = controls.placeUnder
  if at >= 0: result = some(controls.toStanding(at, at))



#[ Frame ]#

func begin*(controls: var Controls; height, now: float; scale = 1.0) =
  ## Begin frame of window of this height; frame that error ended half way is forgotten.
  ##   Press that such frame answered stays answered, so nothing is done twice by it.
  ##     What person typed waits on, where its field did not answer it yet.
  ##   `scale` counts pixels of screen for one of layout; text of fields is laid out for it.
  let is_cut = controls.is_laying
  controls.laid.setLen(0)
  controls.words_laid.setLen(0)
  controls.names.clear
  controls.around = -1
  controls.is_laying = true
  (controls.is_ended, controls.opened_laid) = (false, none(Id))
  if is_cut: controls.acts = controls.acts_answered & controls.acts
  controls.has_acts = controls.isAnswering or controls.moved_sliders.len > 0 or
      controls.acts.len > 0
  (controls.answered, controls.pressed) = (controls.pressed, none(Id))
  swap(controls.moved_answered, controls.moved_sliders)
  controls.moved_sliders.setLen(0)
  (controls.height, controls.now, controls.scale) = (height, now, scale)
  inc controls.frames

  # Show caret anew after each act, and where other field got keyboard.
  controls.moment = now
  if controls.acts.len > 0 or controls.focus != controls.focus_answered: controls.acted_at = now
  controls.focus_answered = controls.focus
  controls.looks_drawn = controls.looks
  swap(controls.acts_answered, controls.acts)
  controls.acts.setLen(0)
  (controls.is_left, controls.is_pulling) = (false, false)


func lay(controls: var Controls, name: string, box: Box) =
  ## Keep box of this frame and its name, inside what is open.
  doAssert controls.is_laying, "Control must stand between `begin` and `finish`."
  doAssert not controls.is_ended or box.layer == Layer.Control,
    "Press alone may stand over list; declare each other control before `open` of lists."
  doAssert not controls.names.containsOrIncl(box.id),
    "Each control must have name or index of its own in frame."
  let room = if controls.around >= 0: controls.laid[controls.around].room else: ROOM
  controls.laid.add box
  controls.laid[^1].around = controls.around
  controls.laid[^1].name = controls.words_laid.len ..< controls.words_laid.len + name.len
  controls.words_laid.add name
  let shown = box.frame.cut(room)
  if box.rank == 0 and controls.around >= 0:
    controls.laid[^1].rank = controls.laid[controls.around].rank
  # Sheet lets its controls stand past it, and part cuts them. What cuts alone shows nothing itself.
  if box.layer != Layer.Cut: controls.laid[^1].shown = shown
  controls.laid[^1].room = if box.layer in {Layer.Part, Layer.Cut}: shown else: room


func answer(controls: Controls, id: Id): Press =
  ## Say what person does to box of this name.
  let id = some(id)
  result.is_over = controls.over == id
  if result.is_over: result.rested = max(0.0, controls.now - controls.moved)
  result.is_pressed = controls.answered == id
  result.is_held = (controls.is_held_shown and controls.held == id) or
      controls.held_key == id or (controls.tapped == id and controls.now < controls.tapped_until)
  result.is_focused = controls.focus == id
  result.is_ringed = result.is_focused and controls.is_ringed


func field(
  controls: var Controls;
  name: string;
  frame: FrameLaid;
  index: int;
  is_enabled, is_number: bool;
  radius: float
): Press {.used.} =  # Used in `fields.nim`.
  ## Declare field of text or number in this frame, and say what person does to it.
  ##   Internal of glazier, as each routine here that `fields.nim` reaches: that one has its text.
  ##   Its ring shows whoever gave it keyboard, as on page, since person has to see where they type.
  let id = name.toId(index)
  controls.lay name, Box(
    id: id, layer: Layer.Field, is_enabled: is_enabled, is_number: is_number, frame: frame,
    radius: radius, shape: if is_enabled: PointerShape.Beam else: PointerShape.Arrow
  )
  result = controls.answer(id)
  result.is_ringed = result.is_focused
  if not is_enabled: result = Press(is_over: result.is_over, rested: result.rested)


func list(
  controls: var Controls,
  name: string,
  frame: FrameLaid,
  index: int,
  is_enabled: bool,
  radius: float
): Press {.used.} =  # Used in `lists.nim`.
  ## Declare list in this frame, and say what person does to it.
  ##   Internal of glazier, as each routine here that `lists.nim` reaches: that one has its entries.
  ##   Its ring shows whoever gave it keyboard, as on page, where press opens it.
  let id = name.toId(index)
  controls.lay name, Box(
    id: id,
    layer: Layer.List,
    is_enabled: is_enabled,
    frame: frame,
    radius: radius
  )
  result = controls.answer(id)
  result.is_ringed = result.is_focused
  if not is_enabled: result = Press(is_over: result.is_over, rested: result.rested)

func opened(controls: Controls): Option[Id] {.used.} = controls.opened  # Used in `lists.nim`.
  ## Read which list stands open.


func isKeyed(controls: Controls, list: Id): bool {.used.} =  # Used in `lists.nim`.
  ## Tell whether list has keyboard, or gets it by end of this frame.
  some(list) in [controls.focus, controls.wanted]


func setOpened(controls: var Controls, list: Option[Id]) {.used.} =  # Used in `lists.nim`.
  ## Keep which list stands open, or none. It has pointer and each key from end of frame on.
  controls.opened = list


func askOpen(controls: var Controls, list: Id) {.used.} =  # Used in `lists.nim`.
  ## Ask next frame to open this list, as its program wants.
  controls.acts.add (list, ActField(act: Act.OpenByProgram))


func askTake(controls: var Controls, entry: int): bool {.used.} =  # Used in `lists.nim`.
  ## Ask next frame to take this entry, of list that stands open, or that opens in that frame.
  ##   It gives false where there is none.
  var list = controls.opened
  for (id, act) in controls.acts:
    if act.act == Act.OpenByProgram: list = some(id)
  if list.isNone: return false
  controls.acts.add (list.get, ActField(act: Act.TakeByProgram, by: float(entry)))
  true


func endControls(controls: var Controls) {.used.} =  # Used in `lists.nim`.
  ## Refuse each control that comes after list in this frame, except press, which can stand over it.
  (controls.is_ended, controls.opened_laid) = (true, controls.opened)


func keepLit(controls: var Controls, entry: int) {.used.} =  # Used in `lists.nim`.
  ## Keep which entry of it is lit, so pointer that moves within that one asks for no frame.
  controls.lit = entry


func actFirst(
  controls: Controls, field: Id
): Option[ActField] {.used.} =  # Used in `fields.nim` and `lists.nim`.
  ## Read first act on this field or list since last frame that it did not answer yet.
  ##   Internal of glazier: each of both answers all in order, and calls `dropActFirst` after it.
  for (id, act) in controls.acts_answered:
    if id == field: return some(act)


func dropActFirst(
  controls: var Controls, field: Id
) {.used.} =  # Used in `fields.nim` and `lists.nim`.
  ## Forget act that field answered, so frame that error ends later has nothing done twice.
  ##   Internal of glazier.
  for i in 0..controls.acts_answered.high:
    if controls.acts_answered[i].field == field:
      controls.acts_answered.delete i
      return


func giveTo(controls: var Controls, field: Id) {.used.} =  # Used in `fields.nim`.
  ## Give keyboard to this field by end of this frame.
  ##   Internal of glazier: `fields.nim` does so where undo leads to other field.
  (controls.wanted, controls.is_marking_wanted) = (some(field), false)


func pullOn(controls: var Controls) {.used.} =  # Used in `fields.nim` and `lists.nim`.
  ## Ask for next frame, since text slides under pointer that marks, or program can have answered
  ##     number by other one, or can have drawn what list changed before it did.
  ##   Internal of glazier: both modules know of these.
  controls.is_pulling = true


func keepArea(
  controls: var Controls, field: Id, area: FrameLaid
) {.used.} =  # Used in `fields.nim` and `lists.nim`.
  ## Keep line of caret in field that has keyboard, or box of list that has it.
  ##   Window in which system shows letters under way stands by it, and part that scrolls shows it.
  ##   Internal of glazier: each of both says it, and `acts.nim` hands it on.
  controls.is_area_moved = controls.is_area_moved or controls.area != area
  (controls.area_owner, controls.area) = (some(field), area)


func now(controls: Controls): float {.used.} =  # Used in `fields.nim` and `lists.nim`.
  ## Read moment of frame under way.
  ##   Internal of glazier, as both reads after it.
  controls.now

func scale(controls: Controls): float {.used.} = controls.scale  # Used in `fields.nim`.
  ## Read how many pixels of screen one of layout takes.


func frames(controls: Controls): int {.used.} =  # Used in `fields.nim` and `lists.nim`.
  ## Count frames that began, so one that is under way has number of its own.
  controls.frames


func framed(
  controls: Controls
): tuple[prev, last: int] {.used.} =  # Used in `fields.nim` and `lists.nim`.
  ## Read numbers of last two frames that reached `finish`; error ended each other one.
  controls.framed

func area(controls: Controls): FrameLaid {.used.} = controls.area  # Used in `acts.nim`.
  ## Read where caret of field stands.
  ##   Internal of glazier: `acts.nim` tells system.


func setAway(controls: var Controls, is_away: bool) {.used.} =  # Used in `acts.nim`.
  ## Say whether other window has keyboard of system. List that stands open shuts then.
  ##   Internal of glazier: `acts.nim` asks system.
  if is_away and not controls.is_away: controls.actOnOpened Act.Escape
  controls.is_away = is_away


func listenTo(controls: var Controls): Listening {.used.} =  # Used in `acts.nim`.
  ## Say once what system has to hear of typing since it heard last.
  ##   Internal of glazier: `acts.nim` tells it.
  let is_typing = controls.isTyping
  if is_typing != controls.is_listening:
    controls.is_listening = is_typing
    return if is_typing: Listening.Start else: Listening.Stop
  if is_typing and controls.is_area_moved:
    controls.is_area_moved = false
    return Listening.Move


func answerPart*(controls: Controls, name: string, index = 0): Press =
  ## Say what person does to part that scrolls.
  ##   It takes keyboard where no control in it does, and its ring has to show then.
  controls.answer name.toId(index)


func press*(
  controls: var Controls,
  name: string,
  frame: FrameLaid,
  kind = KindControl.Button,
  index = 0,
  is_enabled = true,
  is_chosen = false,
  shape = (
    if kind == KindControl.Link and is_enabled: PointerShape.Hand else: PointerShape.Arrow
  ),
  radius = 0.0
): Press =
  ## Declare control in this frame, and say what person does to it.
  ##   Its name stands for it from frame to frame, and `index` tells those of one name apart.
  ##   One that is not enabled takes pointer and answers nothing, and Tab goes past it.
  ##   `is_chosen` says which `Choice` of group is chosen, so Tab finds it.
  ##   `shape` is that of pointer over it. Link alone shows hand where program says nothing.
  ##     It counts for grey one too, as `cursor` of page does, so give that one arrow.
  ##   `radius` is that of its corners, outside which pointer meets what stands under it.
  let id = name.toId(index)
  controls.lay name, Box(
    id: id, layer: Layer.Control, kind: kind, is_enabled: is_enabled, is_chosen: is_chosen,
    frame: frame, radius: radius, shape: shape
  )
  result = controls.answer(id)
  if not is_enabled: result = Press(is_over: result.is_over, rested: result.rested)


func slide*(
  controls: var Controls;
  name: string;
  frame: FrameLaid;
  value, least, most: float;
  step = 0.0;
  thumb = 16.0;
  index = 0;
  is_enabled = true
): Slide =
  ## Declare slider in this frame, and say what person does to it.
  ##   Value goes from `least` at left to `most` at right, by `step`, or by any way where that is 0.
  ##   `thumb` is width of its handle, whose middle stands half of that inside each end at most.
  let id = name.toId(index)
  controls.lay name, Box(
    id: id, layer: Layer.Slider, is_enabled: is_enabled, frame: frame,
    track: Track(value: value, least: least, most: most, step: step, thumb: thumb)
  )
  result.press = controls.answer(id)
  result.value = value
  let moved = controls.moved_answered.find(id)
  if moved >= 0:
    result.value = controls.moved_answered[moved].value
    result.is_changed = result.value != value
    result.is_ended = controls.moved_answered[moved].is_ended
    controls.laid[^1].track.value = result.value  # Act before next frame goes on from there.
  result.middle = controls.laid[^1].middle
  if not is_enabled: result.press = Press(
    is_over: result.press.is_over,
    rested: result.press.rested
  )


func beginGroup*(controls: var Controls, name: string, index = 0) =
  ## Open group of which one is chosen; `group` calls it.
  controls.lay name, Box(id: name.toId(index), layer: Layer.Group)
  controls.around = controls.laid.high


func beginSheet*(
  controls: var Controls, name: string, frame: FrameLaid, index = 0, radius = 0.0, rank = 0
) =
  ## Open sheet, which takes pointer from what it covers; `sheet` calls it.
  ##   `radius` is that of its corners, outside which pointer meets what stands under it.
  ##     They cut nothing of what sheet holds, as on page.
  ##   `rank` says when Tab comes to it: lower ranks first, and one rank in order of frame.
  ##     So sheet that lies under others can come after them, as `z-index` leaves order of page.
  ##     What stands on no sheet has rank 0, and sheet with that has rank of what holds it.
  controls.lay name, Box(
    id: name.toId(index), layer: Layer.Sheet, frame: frame, radius: radius, rank: rank
  )
  controls.around = controls.laid.high


func beginCut*(controls: var Controls, frame: FrameLaid) =
  ## Cut what is declared from here on to this box; `cut` calls it.
  controls.lay NAME_CUT, Box(id: NAME_CUT.toId(controls.laid.len), layer: Layer.Cut, frame: frame)
  controls.around = controls.laid.high


func endSheet*(controls: var Controls) =
  ## Close sheet, part, cut or group that was opened last; each template of those calls it.
  controls.around = controls.laid[controls.around].around


template sheet*(
  controls: var Controls, name: string, frame: FrameLaid, radius: float, rank: int, body: untyped
) =
  ## Declare sheet over what was declared before it, and controls of body on it.
  ##   It takes pointer over its box, and leaves it outside round corners. Control of it can stand
  ##       past both.
  ##   `radius` and `rank` are those of `beginSheet`.
  controls.beginSheet(name, frame, 0, radius, rank)
  try: body
  finally: controls.endSheet


template sheet*(
  controls: var Controls, name: string, frame: FrameLaid, radius: float, body: untyped
) =
  ## Declare sheet so, with rank of what holds it.
  ##   Nim gives no block to template whose default stands before it, so each form stands alone.
  controls.sheet(name, frame, radius, 0, body)


template sheet*(controls: var Controls, name: string, frame: FrameLaid, rank: int, body: untyped) =
  ## Declare sheet so, with sharp corners.
  ##   Call names `radius` and `rank`, since whole number without name is rank, never radius.
  controls.sheet(name, frame, 0.0, rank, body)


template sheet*(controls: var Controls, name: string, frame: FrameLaid, body: untyped) =
  ## Declare sheet so, with sharp corners and rank of what holds it.
  controls.sheet(name, frame, 0.0, 0, body)


template cut*(controls: var Controls, frame: FrameLaid, body: untyped) =
  ## Let pointer meet controls of body inside this box alone, as `overflow: clip` of page does.
  ##   It takes no pointer itself, and scrolls nothing: Tab comes to control that it cuts, as ever.
  ##   It is for rows that pass under heading, and for control that slides out of edge.
  ##   `cut` of pane does so for what program draws.
  controls.beginCut(frame)
  try: body
  finally: controls.endSheet


template group*(controls: var Controls, name: string, body: untyped) =
  ## Declare group of which one is chosen: each `Choice` of body belongs to it.
  controls.beginGroup name
  try: body
  finally: controls.endSheet


func beginPart*(
  controls: var Controls, name: string, frame: FrameLaid, height: float, top: var float, index = 0
) =
  ## Open part that scrolls, and say where it stands now; `part` calls it.
  let
    id = name.toId(index)
    most = if height > frame.height: height - frame.height else: 0.0
  for (part, top_sent) in controls.sent:
    if part == id: top = top_sent
  # Stand at top where size or place is no number yet, since later frames go on from here.
  if not (top > 0): top = 0.0
  if controls.part != some(id): top = clamp(top, 0.0, most)
  else:
    if top != controls.top_last: controls.scroll.rest(top)  # Program moved it, or Tab did.
    top = controls.scroll.step(controls.now, 0.0, most)
    controls.top_last = top
  controls.lay name, Box(id: id, layer: Layer.Part, frame: frame, top: top, most: most)
  controls.around = controls.laid.high


template part*(
  controls: var Controls,
  name: string,
  frame: FrameLaid,
  height: float,
  top: var float,
  body: untyped
) =
  ## Declare part that shows box of `frame`, over what is `height` tall inside.
  ##   `top` is of program: it holds how far part went, and body draws and declares by it.
  ##     Program that writes other number there moves part at once, as by its bar.
  ##   Controls of body take pointer inside box alone.
  ##   Each one has to be declared, also where it is out of view, since Tab brings it in.
  controls.beginPart(name, frame, height, top)
  try: body
  finally: controls.endSheet


func shift*(controls: var Controls, name: string, top: var float, by: float, index = 0) =
  ## Move part by so many pixels, as rows above what shows grew by as much, so that stays in place.
  ##   What moves part goes on: glide of wheel or key, finger, and its run. Program that writes
  ##       `top` by itself ends each of them.
  ##   Call it once rows are laid out, or between two frames. Next frame stands by it.
  let id = name.toId(index)
  top += by
  for sent in controls.sent.mitems:
    if sent.part == id: sent.top += by
  let (shown, laid) = (controls.shown.find(some(id)), controls.laid.find(some(id)))
  if shown >= 0: controls.shown[shown].top += by
  if laid >= 0: controls.laid[laid].top += by
  if controls.part == some(id):
    controls.scroll.shift(by)
    controls.top_last += by


func finish*(controls: var Controls) =
  ## End frame, whose boxes answer acts from here on.
  doAssert controls.is_laying and controls.around < 0, "Each sheet and part must be closed."
  controls.is_laying = false
  controls.framed = (controls.framed.last, controls.frames)
  swap(controls.shown, controls.laid)  # Boxes of frame before stand in `laid` until next one.
  swap(controls.words_shown, controls.words_laid)
  controls.opened_shown = controls.opened_laid
  controls.has_answered = controls.answered.isSome or controls.moved_answered.len > 0
  controls.sent.setLen(0)

  # Have Tab go on from nearest box before one that left.
  if controls.start.id.isSome and controls.shown.find(controls.start.id) < 0:
    let order = controls.laid.ranked
    var at = order.find(controls.laid.find(controls.start.id))
    while at >= 0 and (
      controls.laid[order[at]].layer == Layer.Cut or  # Its name tells only its place in frame.
      controls.shown.find(some(controls.laid[order[at]].id)) < 0
    ): dec at
    controls.start = Start(
      id: if at < 0: none(Id) else: some(controls.laid[order[at]].id), is_after: true
    )

  # Let go what left or stands grey.
  if controls.now >= controls.tapped_until: controls.tapped = none(Id)
  let held = controls.shown.find(controls.held)
  if held < 0: controls.held = none(Id)
  elif not controls.shown[held].is_enabled: controls.is_held_shown = false
  controls.is_drag_cut = false
  for i in countdown(controls.drags.high, 0):
    let
      drag = controls.drags[i]
      (at, before) = (controls.shown.find(some(drag.id)), controls.laid.find(some(drag.id)))
    if controls.isSlider(at): continue
    # Tell end to slider that stands there still, and keep for program that one which left had any.
    if at >= 0 and controls.shown[at].layer == Layer.Slider: controls.tellEnd i
    elif before >= 0 and drag.isChanged(controls.laid[before], controls.laid[before].track.value):
      controls.is_drag_cut = true
    controls.drags.delete i
    # Finger that rested or went across never told scroll so, and its lift would pass for tap.
    if drag.finger.isSome and drag.way != Way.Down:
      discard controls.scroll.lift(
        drag.finger.get, controls.height, controls.now, is_cancelled = true
      )
  for i in countdown(controls.recalled.high, 0):
    if controls.recalled[i].group notin controls.names: controls.recalled.delete i
  let held_key = controls.shown.find(controls.held_key)
  if held_key < 0 or not controls.shown[held_key].is_enabled: controls.held_key = none(Id)
  let at = controls.shown.find(controls.focus)
  if at < 0 or not controls.isStop(at):
    controls.focus = none(Id)
    controls.is_marking = false
  if controls.shown.find(controls.reading) < 0: controls.reading = none(Id)
  if controls.part.isSome and controls.shown.find(controls.part) < 0:
    controls.part = none(Id)
    controls.scroll = Scroll()  # Run that went on would take next tap for finger that stops it.

  # Give keyboard to control that program names.
  let wanted = controls.shown.find(controls.wanted)
  if wanted >= 0 and controls.isStop(wanted): controls.giveNamed wanted
  if controls.isField(wanted) and controls.is_marking_wanted:
    controls.actOn(wanted, ActField(act: Act.MarkByProgram))
  controls.unmet = if controls.focus == controls.wanted: none(Id) else: controls.wanted
  if controls.opened.isSome:
    # Shut list that left at once. One that lost keyboard shuts in next frame, by which it is drawn.
    if controls.shown.find(controls.opened) < 0: controls.opened = none(Id)
    elif controls.opened != controls.focus: controls.actOnOpened Act.Escape

  # Let number go whose field stands grey or got keyboard, or left, which `fields.nim` tells.
  if controls.carry.isSome:
    let at = controls.shown.find(some(controls.carry.get.id))
    if at < 0: controls.carry = none(Carry)
    elif not controls.isNumber(at) or controls.focus == some(controls.carry.get.id):
      controls.endCarry
  controls.wanted = none(Id)
  controls.clickFirst
  controls.look(controls.now)
