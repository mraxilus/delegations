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
##   |--------------------|-----------------------------------------------|
##   | Name here          | Name there                                    |
##   |--------------------|-----------------------------------------------|
##   | `is_held`          | `:active`                                     |
##   | `is_over`          | `:hover`                                      |
##   | `is_focused`       | `:focus`                                      |
##   | `is_ringed`        | `:focus-visible`                              |
##   | `is_pressed`       | event `click`                                 |
##   | `KindControl.View` | `<canvas tabindex=0>`                         |
##   | `KindControl.Name` | element with listener of `click`, and no more |
##   | `start`            | sequential focus navigation starting point    |
##   | `boxMeant`         | `touch_adjustment.cc`                         |
##   |--------------------|-----------------------------------------------|
##   Difference: Tab after last control goes to first one, since window has no bar of browser.
##   Difference: key with Control, Alt or Command is for program, though page presses by Space then.

{.experimental: "strictFuncs".}

import std/[hashes, math, options, sets]

import ./[extents, scrolls]

export extents.FrameLaid


const  #  Fix how part shows control that Tab went to, and for how long tap shows.
  SECONDS_TAP = 0.15
    ## Show control as held for so long after finger tapped it, since that finger is gone.
    ##   Chromium 159 took so long in each of five taps, short and long, on 2027-01-01.
  SIDE_FINGER = 25.0
    ## Take finger for box of so many pixels around its place.
    ##   Chromium takes 20 to 32 by width of finger, which SDL3 does not tell.
    ##   Finger of no width got 25 on page that listens to clicks alone, on 2027-01-01.
  HALF = 0.5  ## Bring control that stood out of view to middle of part.
  ROOM: FrameLaid = (-1e9, -1e9, 2e9, 2e9)
    ## Take room this wide for one that cuts nothing, since window cuts all by itself.

type  #  Define what person acts with, without library of system.
  ButtonMouse* {.pure.} = enum Left, Middle, Right, Other  ## Define buttons of mouse.

  KeyControl* {.pure.} = enum  ## Define keys that controls answer; `Other` is each other one.
    Tab, Space, Enter, Up, Down, PageUp, PageDown, Home, End, Other,

  Modifier* {.pure.} = enum Shift, Control, Alt, Command  ## Define keys that change other ones.

type  #  Define control, and what program learns of it.
  KindControl* {.pure.} = enum  ## Define which keys press control, and whether Tab stops at it.
    Button,  ## Press by Space and by Enter.
    Tick,  ## Press by Space alone, as box that is ticked.
    Link,  ## Press by Enter alone.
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

type  #  Define what frame declared.
  Id = tuple[name: Hash, index: int]  ## Define what names control, from frame to frame.

  Layer {.pure.} = enum Sheet, Part, Control  ## Define what box is.

  Box = object  ## Define one box of frame.
    id: Id
    layer: Layer
    kind: KindControl
    is_enabled: bool
    frame: FrameLaid  ## Hold where it stands.
    shown: FrameLaid  ## Hold what parts around it leave of that.
    room: FrameLaid  ## Hold what parts leave of boxes that it holds.
    around: int  ## Name box that holds it, or -1.
    top, most: float  ## Hold where part stood, and how far it can go.

  Side {.pure.} = enum Nobody, Scene, Controls  ## Define who has mouse while buttons are down.

  Start = object  ## Define where Tab sets out from.
    id: Option[Id]  ## Name box; none is before first one.
    is_after: bool
      ## Tell whether place is right after start of that box: person pressed inside it, or box that
      ##     stood there left. Way back then comes to that box first.

  Looks = object  ## Define what changes how any control looks.
    over, focus, held, held_key: Option[Id]
    is_ringed: bool
    place: Option[tuple[x, y: float]]  ## Hold where pointer stands while it holds control.

  Controls* = object
    ## Define controls of one window: where they stand, and what person does to them.
    shown, laid: seq[Box]  ## Hold boxes of last whole frame, and of one under way; both are kept.
    names: HashSet[Id]  ## Hold names of frame under way, so none stands twice.
    around: int  ## Name sheet or part that is open, or -1.
    is_laying: bool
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

    pressed: Option[Id]  ## Name control that was pressed since last frame began.
    answered: Option[Id]  ## Name control whose press frame under way answers.
    has_answered: bool  ## Tell whether last frame answered press.
    tapped: Option[Id]  ## Name control that finger pressed last, while that shows.
    tapped_until: float
    fingers: seq[int]  ## Name fingers that came down on controls.
    scroll: Scroll
    part: Option[Id]  ## Name part that `scroll` moves.
    top_last: float  ## Hold where that part stood after last frame, so program can move it too.
    turns: Turns
    part_turned: Option[Id]  ## Name part that run of wheel moves.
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


func boxAt(controls: Controls; x, y: float): int =
  ## Find topmost box of last frame at place, or -1.
  for i in countdown(controls.shown.high, 0):
    if controls.shown[i].shown.within(x, y).isSome: return i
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
    if controls.shown[i].layer == Layer.Control:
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


func isStop(controls: Controls, at: int): bool =
  ## Tell whether box of last frame takes keyboard.
  ##   Part that scrolls takes it where nothing in it does, since keys could not reach it else.
  let box = controls.shown[at]
  case box.layer
  of Layer.Control: return box.is_enabled and box.kind != KindControl.Name
  of Layer.Sheet: return false
  of Layer.Part:
    if box.most <= 0: return false
    for i in at + 1 ..< controls.shown.len:
      var around = controls.shown[i].around
      while around > at: around = controls.shown[around].around
      if around != at: return true
      if controls.isStop(i): return false
    true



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


func reveal(controls: var Controls, at: int) =
  ## Bring box into view at once, in each part that holds it, innermost first.
  var
    frame = controls.shown[at].frame
    around = controls.shown[at].around
  while around >= 0:
    let box = controls.shown[around]
    if box.layer == Layer.Part:
      # Count from where part was sent since last frame, as by Tab that came before.
      var top_now = box.top
      for (part, top) in controls.sent:
        if part == box.id: top_now = top
      frame.y -= top_now - box.top
      let top = clamp(top_now + frame.wayInto(box.frame), 0.0, box.most)
      if top != top_now: controls.sent.add (box.id, top)
      frame.y -= top - top_now
    around = box.around



#[ Focus ]#

func look(controls: var Controls, now: float) =
  ## Find what pointer stands over, as it moved or as boxes did.
  var over = none(Id)
  if controls.place.isSome:
    let at = controls.boxAt(controls.place.get.x, controls.place.get.y)
    if at >= 0: over = some(controls.shown[at].id)
  if over != controls.over: (controls.over, controls.moved) = (over, now)


func leave(controls: var Controls) =
  ## Take keyboard from control that has it, whose look of hold ends then.
  if controls.held == controls.focus: controls.is_held_shown = false
  controls.held_key = none(Id)
  controls.focus = none(Id)


func focusAt(controls: var Controls, at: int) =
  ## Give keyboard to what pointer or finger pressed, and take it from every other one.
  ##   Tab goes on from there, also where that takes no keyboard.
  let
    id = if at < 0: none(Id) else: some(controls.shown[at].id)
    # Part takes keyboard from Tab alone.
    is_stop = at >= 0 and controls.shown[at].layer == Layer.Control and controls.isStop(at)
  controls.start = Start(id: id, is_after: not is_stop)
  controls.reading = id
  controls.has_key = false
  if is_stop and controls.focus == id: return  # Ring that stood goes on.
  controls.leave
  if is_stop: (controls.focus, controls.is_by_pointer) = (id, true)
  controls.is_ringed = false


func give(controls: var Controls, at: int) =
  ## Give keyboard to control, other than by pointer, and bring it into view.
  let id = some(controls.shown[at].id)
  if controls.focus != id: controls.leave
  (controls.focus, controls.reading, controls.start) = (id, id, Start(id: id))
  controls.reveal at


func step(controls: var Controls, is_back: bool): bool =
  ## Move focus to next control or back to one before, and tell whether there was any.
  let
    count = controls.shown.len
    before = controls.shown.find(controls.start.id)
    # Count from box after place where its own box left, and from first one where there is none.
    from_back = if controls.start.is_after: before + 1 else: max(before, 0)
  var found = -1
  for i in 1..count:
    # Go round once, and end at control that Tab set out from.
    let at = if is_back: (from_back - i + count) mod count else: (before + i) mod count
    if controls.isStop(at):
      found = at
      break
  if found < 0: return false
  controls.give found
  controls.is_by_pointer = false
  controls.is_ringed = true
  true


func focus*(controls: var Controls, name: string, index = 0) =
  ## Give keyboard to control by end of this frame, or of next one where none is under way.
  ##   Ring shows where person works by keys, as after `focus()` of page: key came since last press
  ##       of pointer, or pointer gave no control keyboard since Tab did.
  controls.wanted = some(name.toId(index))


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
  controls.look(now)
  case controls.side
  of Side.Nobody: controls.isOurs(controls.shown.find(controls.over))
  of Side.Scene: false
  of Side.Controls: true


func takeLeave*(controls: var Controls, now: float) =
  ## Let pointer go, as it left window.
  controls.place = none(tuple[x, y: float])
  controls.look(now)


func takeButtonDown*(controls: var Controls; button: ButtonMouse; x, y, now: float): bool =
  ## Take button that goes down, and tell whether controls have it.
  controls.takeMotion(x, y, now)
  let at = controls.boxAt(x, y)
  if controls.buttons == {}:
    controls.side = if controls.isOurs(at): Side.Controls else: Side.Scene
  controls.focusAt(at)
  controls.buttons.incl button
  controls.held = if controls.isPressable(at): some(controls.shown[at].id) else: none(Id)
  controls.is_held_shown = button == ButtonMouse.Left
  controls.side == Side.Controls


func takeButtonUp*(controls: var Controls; button: ButtonMouse; x, y, now: float): bool =
  ## Take button that lifts, and tell whether controls had it.
  ##   Left one presses control that it lifts over, where last button went down on that too.
  ##   Any button that lifts ends press, so right one that comes and goes takes it back.
  ##     It ends hold of Space too, which else would press again.
  controls.takeMotion(x, y, now)
  result = controls.side == Side.Controls
  controls.buttons.excl button
  if controls.buttons == {}: controls.side = Side.Nobody
  let at = controls.boxAt(x, y)
  if button == ButtonMouse.Left and controls.isPressable(at) and
      controls.held == some(controls.shown[at].id):
    controls.pressed = controls.held
  controls.held = none(Id)
  controls.held_key = none(Id)


func takeTurn*(
  controls: var Controls; x, y, notches, now: float; modifiers: set[Modifier]; lines = none(uint32)
): bool =
  ## Take turn of wheel, in notches away from person, and tell whether controls have it.
  ##   It moves innermost part under pointer that can go that way, and stays with it for one run.
  ##   Whole notches glide. Part of one, as touchpad sends it, moves part at once.
  ##   `lines` is what person told Windows to scroll for one notch.
  controls.takeMotion(x, y, now)
  let at = controls.boxAt(x, y)
  if not controls.isOurs(at): return false
  result = true
  if modifiers * {Modifier.Shift, Modifier.Control} != {}: return  # Browser zooms or goes across.
  var bits = 0
  for modifier in modifiers: bits = bits or 1 shl ord(modifier)
  if not controls.turns.isSameRun(now, x, y, bits): controls.part_turned = none(Id)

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
  controls.fingers.add finger
  controls.scroll.land(finger, x, y, now, is_scrolling = part >= 0)
  true


func takeFingerMotion*(controls: var Controls; finger: int; x, y, now: float): bool =
  ## Follow finger, and tell whether controls have it.
  result = finger in controls.fingers
  if result: controls.scroll.move(finger, x, y, now)


func takeFingerUp*(
  controls: var Controls; finger: int; x, y, now: float; is_cancelled = false
): bool =
  ## Take finger that lifts, and tell whether controls had it.
  ##   One that never went far presses what stands under it, or near it where that is nothing.
  let place = controls.fingers.find(finger)
  if place < 0: return false
  controls.fingers.del place
  if controls.scroll.lift(finger, controls.height, now, is_cancelled):
    let at = controls.boxMeant(x, y)
    controls.focusAt(at)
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
    of KeyControl.Tab, KeyControl.Enter, KeyControl.Other: return false
  let part = controls.partFor(controls.shown.find(controls.reading), sign)
  if part < 0: return false
  let way = case key
    of KeyControl.Up, KeyControl.Down: PIXELS_ARROW
    of KeyControl.Home, KeyControl.End: controls.shown[part].most
    else: floor(SHARE_PAGE * controls.shown[part].frame.height)  # Page is whole pixels there.
  controls.send(part, sign * way, Mover.Key)
  true


func takeKeyDown*(
  controls: var Controls, key: KeyControl, modifiers: set[Modifier] = {}, is_repeated = false
): bool =
  ## Take key that goes down, and tell whether controls have it, so scene does nothing by it.
  ##   Call it for each key, also for one that no control answers, since ring shows after any.
  ##   Key that is held stays with who had it first.
  controls.has_key = true
  if controls.focus.isSome: controls.is_ringed = true
  if is_repeated and key notin controls.keys: return false
  let
    at = controls.shown.find(controls.focus)
    kind = if at >= 0 and controls.shown[at].layer == Layer.Control: some(controls.shown[at].kind)
      else: none(KindControl)
    is_plain = modifiers == {}
    is_shifted = modifiers == {Modifier.Shift}
  if is_plain or is_shifted:
    case key
    of KeyControl.Tab: result = controls.step(is_back = is_shifted)
    of KeyControl.Space:
      if kind in [some(KindControl.Button), some(KindControl.Tick)]:
        if not is_repeated: controls.held_key = controls.focus
        result = true
      elif kind != some(KindControl.View): result = controls.scrollBy(key, is_shifted)
    of KeyControl.Enter:
      result = kind in [some(KindControl.Button), some(KindControl.Link)]
      if result:
        controls.pressed = controls.focus
        controls.held_key = none(Id)
        controls.is_held_shown = controls.is_held_shown and controls.held != controls.focus
    of KeyControl.Up, KeyControl.Down, KeyControl.PageUp, KeyControl.PageDown, KeyControl.Home,
        KeyControl.End:
      result = is_plain and controls.scrollBy(key, is_back = false)
    of KeyControl.Other: discard
  if result: controls.keys.incl key else: controls.keys.excl key


func takeKeyUp*(controls: var Controls, key: KeyControl): bool =
  ## Take key that lifts, and tell whether controls had it on its way down.
  ##   Space presses control here, where it still has keyboard.
  result = key in controls.keys
  controls.keys.excl key
  if key != KeyControl.Space: return
  if controls.held_key.isSome: controls.pressed = controls.held_key
  controls.held_key = none(Id)


func takeKeysLost*(controls: var Controls) =
  ## Let each key go and press nothing, as window lost keyboard to other one.
  controls.held_key = none(Id)
  controls.keys = {}



#[ What Program Asks ]#

func isAnswering*(controls: Controls): bool = controls.pressed.isSome
  ## Tell whether control was pressed, so next frame has to answer before any later act is taken.


func looks(controls: Controls): Looks =
  ## Read what next frame would show.
  Looks(
    over: controls.over, focus: controls.focus, held_key: controls.held_key,
    held: if controls.is_held_shown: controls.held else: none(Id),
    is_ringed: controls.focus.isSome and controls.is_ringed,
    place: if controls.is_held_shown and controls.held.isSome: controls.place
      else: none(tuple[x, y: float])
  )


func isMoving*(controls: Controls): bool =
  ## Tell whether next frame can show controls elsewhere or otherwise, so window has to draw it.
  ##   Window that rests asks it after each event: pointer that moves within one control says no,
  ##       unless it holds that control, which then can follow it as bar does.
  ##   Frame that answers press asks for one more, since answer can change what it drew before.
  controls.isAnswering or controls.has_answered or controls.looks != controls.looks_drawn or
      controls.sent.len > 0 or controls.wanted.isSome or controls.tapped.isSome or
      (controls.part.isSome and controls.scroll.isMoving)


func isPointerTaken*(controls: Controls): bool =
  ## Tell whether pointer is for controls now, so scene shows nothing under it.
  controls.side == Side.Controls or
      (controls.side == Side.Nobody and controls.isOurs(controls.shown.find(controls.over)))

func place*(controls: Controls): Option[tuple[x, y: float]] = controls.place
  ## Read where pointer stands in window, as for control that follows it while it is held.



#[ Frame ]#

func begin*(controls: var Controls; height, now: float) =
  ## Begin frame of window of this height; frame that error ended half way is forgotten.
  ##   Press that such frame answered stays answered, so nothing is done twice by it.
  controls.laid.setLen(0)
  controls.names.clear
  controls.around = -1
  controls.is_laying = true
  controls.looks_drawn = controls.looks
  (controls.answered, controls.pressed) = (controls.pressed, none(Id))
  (controls.height, controls.now) = (height, now)


func lay(controls: var Controls, box: Box) =
  ## Keep box of this frame, inside what is open.
  doAssert controls.is_laying, "Control must stand between `begin` and `finish`."
  doAssert not controls.names.containsOrIncl(box.id),
    "Each control must have name or index of its own in frame."
  let room = if controls.around >= 0: controls.laid[controls.around].room else: ROOM
  controls.laid.add box
  controls.laid[^1].around = controls.around
  controls.laid[^1].shown = box.frame.cut(room)
  # Sheet lets its controls stand past it, and part cuts them.
  controls.laid[^1].room = if box.layer == Layer.Part: controls.laid[^1].shown else: room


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
  is_enabled = true
): Press =
  ## Declare control in this frame, and say what person does to it.
  ##   Its name stands for it from frame to frame, and `index` tells those of one name apart.
  ##   One that is not enabled takes pointer and answers nothing, and Tab goes past it.
  let id = name.toId(index)
  controls.lay Box(id: id, layer: Layer.Control, kind: kind, is_enabled: is_enabled, frame: frame)
  result = controls.answer(id)
  if not is_enabled: result = Press(is_over: result.is_over, rested: result.rested)


func beginSheet*(controls: var Controls, name: string, frame: FrameLaid, index = 0) =
  ## Open sheet, which takes pointer from what it covers; `sheet` calls it.
  controls.lay Box(id: name.toId(index), layer: Layer.Sheet, frame: frame)
  controls.around = controls.laid.high


func endSheet*(controls: var Controls) =
  ## Close sheet or part that was opened last; `sheet` and `part` call it.
  controls.around = controls.laid[controls.around].around


template sheet*(controls: var Controls, name: string, frame: FrameLaid, body: untyped) =
  ## Declare sheet over what was declared before it, and controls of body on it.
  ##   It takes pointer over whole of its box. Control of it can stand past that.
  controls.beginSheet(name, frame)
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
  controls.lay Box(id: id, layer: Layer.Part, frame: frame, top: top, most: most)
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


func finish*(controls: var Controls) =
  ## End frame, whose boxes answer acts from here on.
  doAssert controls.is_laying and controls.around < 0, "Each sheet and part must be closed."
  controls.is_laying = false
  swap(controls.shown, controls.laid)  # Boxes of frame before stand in `laid` until next one.
  controls.has_answered = controls.answered.isSome
  controls.sent.setLen(0)

  # Have Tab go on from nearest box before one that left.
  if controls.start.id.isSome and controls.shown.find(controls.start.id) < 0:
    var at = controls.laid.find(controls.start.id)
    while at >= 0 and controls.shown.find(some(controls.laid[at].id)) < 0: dec at
    controls.start = Start(
      id: if at < 0: none(Id) else: some(controls.laid[at].id), is_after: true
    )

  # Let go what left or stands grey.
  if controls.now >= controls.tapped_until: controls.tapped = none(Id)
  let held = controls.shown.find(controls.held)
  if held < 0: controls.held = none(Id)
  elif not controls.shown[held].is_enabled: controls.is_held_shown = false
  let held_key = controls.shown.find(controls.held_key)
  if held_key < 0 or not controls.shown[held_key].is_enabled: controls.held_key = none(Id)
  let at = controls.shown.find(controls.focus)
  if at < 0 or not controls.isStop(at): controls.focus = none(Id)
  if controls.shown.find(controls.reading) < 0: controls.reading = none(Id)
  if controls.part.isSome and controls.shown.find(controls.part) < 0:
    controls.part = none(Id)
    controls.scroll = Scroll()  # Run that went on would take next tap for finger that stops it.

  # Give keyboard to control that program names.
  let wanted = controls.shown.find(controls.wanted)
  if wanted >= 0 and controls.isStop(wanted) and controls.focus != controls.wanted:
    controls.is_ringed = controls.has_key or not controls.is_by_pointer
    controls.give wanted
  controls.wanted = none(Id)
  controls.look(controls.now)
