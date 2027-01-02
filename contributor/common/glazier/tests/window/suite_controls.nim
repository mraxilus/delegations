## Hold that each act of person reaches controls of window, and rest of them reach scene.
##   Pointer, button, wheel and keys go whole way, through system and SDL3 (`hands.nim`).
##     Suite posts fingers itself, since no tool here moves one.
##   `test_controls.nim` holds what each act does; this suite holds that it comes, and in order.
##   Not covered: trackpad that tells its fingers, since no machine here has one.

{.experimental: "strictFuncs".}

import std/[options, os, strformat, strutils, unittest]

import ../../src/glazier/[acts, controls, scrolls, sdl3, windows]

import ./hands


const  #  Fix window of suite, and where its controls stand in pixels of layout.
  SIZE: Extent = (640, 400)
  TITLE = "Controls of glazier"
  FRAME_ONE: FrameLaid = (20.0, 20.0, 120.0, 40.0)
  FRAME_TWO: FrameLaid = (20.0, 80.0, 120.0, 40.0)
  FRAME_PART: FrameLaid = (200.0, 20.0, 200.0, 200.0)
  FRAME_SLIDER: FrameLaid = (20.0, 240.0, 120.0, 20.0)
  SCENE = (x: 500, y: 300)  ## Stand over no control.
  HEIGHT_PART = 900.0
  SECONDS_FRAME = 1.0 / 60.0
  MILLISECONDS_ROUND = 20  ## Wait so long for event in one round.
  ROUNDS_MOST = 100  ## Give up after so many rounds.
  NANOSECONDS = 1e9

let SCALE = parseFloat(getEnv("GLAZIER_SCALE", "1"))
  ## Hold scale of screen, which command gives; see `tools/window.nim`.

type Shown = object  ## Define window of suite, and what its last frame said.
  window: Window
  controls: Controls
  now: float  ## Hold moment of last frame, by clock of SDL3, which suite moves itself.
  top: float
  one, two: Press
  value: float  ## Hold value of slider.
  passed: seq[EventKind]  ## List kinds of events that scene got.


proc frame(shown: var Shown) =
  ## Lay window out once.
  shown.now += SECONDS_FRAME
  shown.controls.begin(float(SIZE.height), shown.now)
  shown.one = shown.controls.press("one", FRAME_ONE)
  shown.two = shown.controls.press("two", FRAME_TWO)
  shown.controls.part("part", FRAME_PART, HEIGHT_PART, shown.top): discard
  shown.value = shown.controls.slide("slider", FRAME_SLIDER, shown.value, 0, 1).value
  shown.controls.finish


proc openShown(): Shown =
  ## Open window away from pointer, show it whole, give it keyboard, and draw it once.
  restPointer()
  var opened = openWindow(TITLE, SIZE)
  doAssert opened.isSome, "Window must open; got `" & failure() & "`."
  result = Shown(window: move opened.get)
  result.window.show
  result.window.fit(SIZE)
  result.window.focus(TITLE)
  var event: Event
  while result.window.takeEvent(event): discard
  result.now = float(getTicks()) / NANOSECONDS
  result.frame


proc await(shown: var Shown, is_met: proc(shown: Shown): bool): bool =
  ## Run loop of program until this holds of frame, and keep what scene got.
  ##   It gives false where that never comes.
  for _ in 1..ROUNDS_MOST:
    var event: Event
    while shown.controls.takeEvent(shown.window, event):
      if not shown.controls.take(shown.window, event): shown.passed.add event.kind.toEventKind
    shown.now = max(shown.now, float(getTicks()) / NANOSECONDS)
    shown.frame
    if shown.is_met: return true
    if shown.controls.awaitEvent(shown.window, event, MILLISECONDS_ROUND) and
        not shown.controls.take(shown.window, event):
      shown.passed.add event.kind.toEventKind


proc pointAt(shown: Shown; x, y: int) = shown.window.pointAt(
  int(float(x) * SCALE),
  int(float(y) * SCALE)
)
  ## Move pointer of person to pixel of layout.

proc setModState(flags: uint16) {.header: "<SDL3/SDL.h>", importc: "SDL_SetModState".}
  ## Tell SDL3 which keys that change others are down, since event of wheel names none.


proc post(shown: Shown; kind: EventKind; x, y: float; seconds: float) =
  ## Post finger at place in pixels of layout, at moment of clock of SDL3.
  var event: Event
  event.finger = FingerEvent(
    finger_id: 3, x: cfloat(x / float(SIZE.width)), y: cfloat(y / float(SIZE.height))
  )
  event.common.timestamp = uint64(seconds * NANOSECONDS)
  event.kind = uint32(ord(kind))
  shown.window.postEvent event


proc difference(shown, twin: var Shown; events: openArray[Event]): string =
  ## Post events to one of them, and say where both first part; nothing where they never do.
  var event: Event
  for posted in events:
    event = posted
    if event.common.timestamp == 0: event.common.timestamp = uint64(shown.now * NANOSECONDS)
    shown.window.postEvent event
  twin.now = shown.now

  # Draw both for so long that each way ends.
  for i in 1..90:
    while shown.controls.takeEvent(shown.window, event):  # Press leaves rest for next frame.
      discard shown.controls.take(shown.window, event)
    shown.frame
    twin.frame
    let apart = max(
      abs(shown.one.rested - twin.one.rested), abs(shown.two.rested - twin.two.rested)
    )
    (shown.one.rested, twin.one.rested) = (0.0, 0.0)
    (shown.two.rested, twin.two.rested) = (0.0, 0.0)
    if result.len == 0 and (
      apart > 1e-6 or  # Event counts whole nanoseconds.
      shown.one != twin.one or shown.two != twin.two or
      # Finger tells its place in single precision.
      abs(shown.top - twin.top) > 0.001 or abs(shown.value - twin.value) > 1e-5
    ):
      result = &"frame {i}: {shown.one}, {shown.two}, {shown.top}, {shown.value} for " &
          &"{twin.one}, {twin.two}, {twin.top}, {twin.value}; rested {apart} apart"


template act(shown, twin: var Shown; name: string; events: openArray[Event]; body: untyped) =
  ## Do same to both: to twin by body, and to other one by events.
  ##   It stands outside its test, since template within test that names window keeps it open.
  body
  checkpoint name
  check shown.difference(twin, events) == ""



suite "Internal: Acts":
  test "a person presses a control by the pointer, and the scene gets what no control took":
    var shown = openShown()
    shown.pointAt(80, 40)
    check shown.await(proc(shown: Shown): bool = shown.one.is_over)
    shown.passed.setLen(0)
    click()
    check shown.await(proc(shown: Shown): bool = shown.one.is_pressed)
    check shown.one.is_focused and not shown.one.is_ringed and not shown.two.is_pressed
    check shown.passed.len == 0
    # Click once pointer is there: SDL3 puts click at last move that it saw, and Windows tells late.
    shown.pointAt(SCENE.x, SCENE.y)
    check shown.await(proc(shown: Shown): bool = not shown.one.is_over)
    click()
    check shown.await(proc(shown: Shown): bool = EventKind.MouseButtonUp in shown.passed)
    for kind in [EventKind.MouseMotion, EventKind.MouseButtonDown]: check kind in shown.passed
    check not shown.one.is_pressed and not shown.one.is_over and not shown.one.is_focused


  test "a person goes on by Tab, and presses by Space and Enter":
    var shown = openShown()
    press(Hand.Tab)
    check shown.await(proc(shown: Shown): bool = shown.one.is_ringed)
    for hand in [Hand.Space, Hand.Enter]:
      press(hand)
      check shown.await(proc(shown: Shown): bool = shown.one.is_pressed)
      check not shown.two.is_pressed
    press(Hand.Tab)
    check shown.await(proc(shown: Shown): bool = shown.two.is_ringed)
    press(Hand.Enter)
    check shown.await(proc(shown: Shown): bool = shown.two.is_pressed)
    check EventKind.KeyDown notin shown.passed and EventKind.KeyUp notin shown.passed
    # Each other key is for scene, and so is its way up.
    press(Hand.A)
    check shown.await(proc(shown: Shown): bool = EventKind.KeyUp in shown.passed)
    check EventKind.KeyDown in shown.passed


  test "a person turns the wheel over a part, and it goes as far as the system says":
    var shown = openShown()
    shown.top = 300
    shown.pointAt(300, 100)
    check shown.await(proc(shown: Shown): bool = shown.controls.isPointerTaken)
    turnWheel()
    check shown.await(proc(shown: Shown): bool = shown.top < 300)
    while shown.controls.isMoving: shown.frame
    check linesWheel().isSome == defined(windows)
    check abs(shown.top - 300 + linesWheel().pixelsTurn(FRAME_PART.height)) < 0.001
    check EventKind.MouseWheel notin shown.passed


  test "an act after a press waits for the frame that answers it":
    var
      shown = openShown()
      event: Event
    for kind in [EventKind.MouseButtonDown, EventKind.MouseButtonUp]:
      event = Event()
      event.button = MouseButtonEvent(button: uint8(ord(MouseButton.Left)), x: 80, y: 40)
      event.kind = uint32(ord(kind))
      shown.window.postEvent event
    event = Event()
    event.key = KeyboardEvent(scancode: uint32(ord(Scancode.KeyA)), is_down: true)
    event.kind = uint32(ord(EventKind.KeyDown))
    shown.window.postEvent event
    while shown.controls.takeEvent(shown.window, event):
      check shown.controls.take(shown.window, event)
    check shown.controls.isAnswering
    for _ in 1..3: check not shown.controls.takeEvent(shown.window, event)
    expect AssertionDefect: discard shown.controls.take(shown.window, event)
    check not shown.controls.awaitEvent(shown.window, event, 0)
    shown.frame
    check shown.one.is_pressed
    check shown.controls.takeEvent(shown.window, event)
    check event.kind.toEventKind == EventKind.KeyDown
    check not shown.controls.take(shown.window, event)


  test "a finger taps at its share of the window, and drags by its own moments":
    var shown = openShown()
    let begun = shown.now
    shown.post(EventKind.FingerDown, 80, 100, begun)
    shown.post(EventKind.FingerUp, 80, 100, begun + 0.05)
    check shown.await(proc(shown: Shown): bool = shown.two.is_pressed)
    check not shown.two.is_over
    # Part runs on from speed of finger, though program takes all of its moves at once.
    shown.post(EventKind.FingerDown, 300, 200, begun + 1)
    for i in 1..8:
      shown.post(EventKind.FingerMotion, 300, 200 - 15 * float(i), begun + 1 + 0.008 * float(i))
    shown.post(EventKind.FingerUp, 300, 80, begun + 1.07)
    var event: Event
    while shown.controls.takeEvent(shown.window, event):
      check shown.controls.take(shown.window, event)
    shown.now = begun + 1.07
    shown.frame
    let dragged = shown.top
    check dragged > 100
    while shown.controls.isMoving: shown.frame
    check shown.top > dragged + 50


  test "each event is the act that it tells, at its own moment":
    # Twin is told each act itself, so both answer alike where event says same.
    var
      shown = openShown()
      twin: Shown

    func key(scancode: Scancode, is_down = true, flags = 0'u16, is_repeated = false): Event =
      ## Make event of key.
      result.key = KeyboardEvent(
        scancode: uint32(ord(scancode)), is_down: is_down, modifiers: flags,
        is_repeated: is_repeated
      )
      result.kind = uint32(ord(if is_down: EventKind.KeyDown else: EventKind.KeyUp))

    func button(button: MouseButton; x, y: float; is_down = true): Event =
      ## Make event of button.
      result.button = MouseButtonEvent(button: uint8(ord(button)), x: cfloat(x), y: cfloat(y))
      let kind = if is_down: EventKind.MouseButtonDown else: EventKind.MouseButtonUp
      result.kind = uint32(ord(kind))

    func finger(kind: EventKind; x, y, seconds: float): Event =
      ## Make event of finger.
      result.finger = FingerEvent(
        finger_id: 3, x: cfloat(x / float(SIZE.width)), y: cfloat(y / float(SIZE.height))
      )
      result.common.timestamp = uint64(seconds * NANOSECONDS)
      result.kind = uint32(ord(kind))

    func bare(kind: EventKind): Event = result.kind = uint32(ord(kind))
      ## Make event that tells its kind alone.

    # Begin both at one moment, with no key down.
    twin.now = shown.now
    twin.frame
    setModState(0)

    # Press of each button, of which left one alone presses, and press within part for its keys.
    for (pressed, told) in {
      MouseButton.Right: ButtonMouse.Right, MouseButton.Middle: ButtonMouse.Middle,
      MouseButton.Unknown: ButtonMouse.Other, MouseButton.Left: ButtonMouse.Left,
    }:
      shown.act twin, $pressed, [
        button(pressed, 80, 40), button(pressed, 80, 40, is_down = false)
      ]:
        discard twin.controls.takeButtonDown(told, 80, 40, shown.now)
        discard twin.controls.takeButtonUp(told, 80, 40, shown.now)
      check shown.one.is_focused
    shown.act twin, "part", [
      button(MouseButton.Left, 300, 100), button(MouseButton.Left, 300, 100, is_down = false)
    ]:
      discard twin.controls.takeButtonDown(ButtonMouse.Left, 300, 100, shown.now)
      discard twin.controls.takeButtonUp(ButtonMouse.Left, 300, 100, shown.now)

    # Each key, of which last ones scroll.
    for (scancode, told) in {
      Scancode.ArrowDown: KeyControl.Down, Scancode.PageDown: KeyControl.PageDown,
      Scancode.ArrowUp: KeyControl.Up, Scancode.PageUp: KeyControl.PageUp,
      Scancode.End: KeyControl.End, Scancode.Home: KeyControl.Home,
      Scancode.Space: KeyControl.Space, Scancode.Tab: KeyControl.Tab,
      Scancode.Enter: KeyControl.Enter, Scancode.NumpadEnter: KeyControl.Enter,
      Scancode.KeyA: KeyControl.Other,
    }:
      let top_last = shown.top
      shown.act twin, $scancode, [key(scancode), key(scancode, is_down = false)]:
        discard twin.controls.takeKeyDown(told)
        discard twin.controls.takeKeyUp(told)
      check (shown.top != top_last) ==
          (told notin {KeyControl.Tab, KeyControl.Enter, KeyControl.Other})

    # Each arrow moves slider that was pressed, and that one alone answers those across.
    shown.act twin, "slider", [
      button(MouseButton.Left, 80, 250), button(MouseButton.Left, 80, 250, is_down = false)
    ]:
      discard twin.controls.takeButtonDown(ButtonMouse.Left, 80, 250, shown.now)
      discard twin.controls.takeButtonUp(ButtonMouse.Left, 80, 250, shown.now)
    check shown.value == 0.5
    for (scancode, told, way) in [
      (Scancode.ArrowRight, KeyControl.Right, 1.0), (Scancode.ArrowLeft, KeyControl.Left, -1.0),
      (Scancode.ArrowUp, KeyControl.Up, 1.0), (Scancode.ArrowDown, KeyControl.Down, -1.0),
    ]:
      let value_last = shown.value
      shown.act twin, $scancode, [key(scancode), key(scancode, is_down = false)]:
        discard twin.controls.takeKeyDown(told)
        discard twin.controls.takeKeyUp(told)
      check abs(shown.value - value_last - 0.01 * way) < 1e-9

    # Each key that changes others, left one and right one.
    for (flags, modifier) in {
      MODIFIER_SHIFT: Modifier.Shift, MODIFIER_CONTROL: Modifier.Control,
      MODIFIER_ALT: Modifier.Alt, MODIFIER_COMMAND: Modifier.Command,
    }:
      for flag in [flags and 0x5555, flags and 0xAAAA]:
        shown.act twin, $modifier, [
          key(Scancode.Tab, flags = flag), key(Scancode.Tab, is_down = false)
        ]:
          discard twin.controls.takeKeyDown(KeyControl.Tab, {modifier})
          discard twin.controls.takeKeyUp(KeyControl.Tab)
    setModState(MODIFIER_CONTROL)
    var wheel: Event
    wheel.wheel = MouseWheelEvent(y: -1, mouse_x: 300, mouse_y: 100)
    wheel.kind = uint32(ord(EventKind.MouseWheel))
    shown.act twin, "wheel with Control", [wheel]:
      discard twin.controls.takeTurn(300, 100, -1, shown.now, {Modifier.Control}, linesWheel())
    setModState(0)
    shown.act twin, "wheel", [wheel]:
      discard twin.controls.takeTurn(300, 100, -1, shown.now, {}, linesWheel())

    # Key that goes on, that first went to scene.
    shown.act twin, "repeat", [
      key(Scancode.Space, is_repeated = true), key(Scancode.Space, is_down = false)
    ]:
      discard twin.controls.takeKeyDown(KeyControl.Space, is_repeated = true)
      discard twin.controls.takeKeyUp(KeyControl.Space)
    shown.act twin, "motion and leave", [
      button(MouseButton.Right, 80, 100), bare(EventKind.WindowMouseLeave)
    ]:
      discard twin.controls.takeButtonDown(ButtonMouse.Right, 80, 100, shown.now)
      twin.controls.takeLeave(shown.now)

    # Finger that system takes back, and one that sends part on.
    shown.act twin, "cancelled", [
      finger(EventKind.FingerDown, 80, 100, shown.now),
      finger(EventKind.FingerCanceled, 80, 100, shown.now + 0.1),
    ]:
      discard twin.controls.takeFingerDown(3, 80, 100, shown.now)
      discard twin.controls.takeFingerUp(3, 80, 100, shown.now + 0.1, is_cancelled = true)
    var fling = @[finger(EventKind.FingerDown, 300, 200, shown.now)]
    for i in 1..8:
      let moment = shown.now + 0.008 * float(i)
      fling.add finger(EventKind.FingerMotion, 300, 200 - 15 * float(i), moment)
    fling.add finger(EventKind.FingerUp, 300, 80, shown.now + 0.07)
    let (begun, top_last) = (shown.now, shown.top)
    shown.act twin, "fling", fling:
      discard twin.controls.takeFingerDown(3, 300, 200, begun)
      for i in 1..8:
        discard twin.controls.takeFingerMotion(
          3,
          300,
          200 - 15 * float(i),
          begun + 0.008 * float(i)
        )
      discard twin.controls.takeFingerUp(3, 300, 80, begun + 0.07)
    check shown.top > top_last + 150


  test "a finger sends a part on by three heights of the window at most":
    var
      shown = openShown()
      (top, count) = (0.0, 0)

    proc frame(shown: var Shown, now: float) =
      ## Lay out part that is far longer than any finger sends it.
      shown.controls.begin(float(SIZE.height), now)
      shown.controls.part("long", FRAME_PART, 50_000, top): discard
      shown.controls.finish

    shown.controls.begin(shown.window)  # Window tells its height itself here.
    shown.controls.part("long", FRAME_PART, 50_000, top): discard
    shown.controls.finish
    for (kind, y, seconds) in [
      (EventKind.FingerDown, 200.0, 0.0), (EventKind.FingerMotion, 160.0, 0.004),
      (EventKind.FingerMotion, 90.0, 0.008), (EventKind.FingerMotion, 20.0, 0.012),
      (EventKind.FingerUp, 20.0, 0.013),
    ]: shown.post(kind, 300, y, shown.now + seconds)
    var event: Event
    while shown.controls.takeEvent(shown.window, event):
      check shown.controls.take(shown.window, event)
    shown.now += 0.013
    shown.frame(shown.now)
    let dragged = top
    while shown.controls.isMoving and count < 600:
      shown.now += SECONDS_FRAME
      shown.frame(shown.now)
      inc count
    check top - dragged > 2.5 * float(SIZE.height) and top - dragged <= 3 * float(SIZE.height)


  test "a frame of a window tells its height and its moment":
    var shown = openShown()
    let before = float(getTicks()) / NANOSECONDS
    shown.controls.begin(shown.window)
    discard shown.controls.press("one", FRAME_ONE)
    shown.controls.finish
    shown.pointAt(80, 40)
    check shown.await(proc(shown: Shown): bool = shown.one.is_over)
    shown.controls.begin(shown.window)
    let rested = shown.controls.press("one", FRAME_ONE).rested
    shown.controls.finish
    check rested >= 0 and rested <= float(getTicks()) / NANOSECONDS - before


  when not defined(windows):
    test "a key that is down as the window loses its keyboard presses nothing":
      var shown = openShown()
      press(Hand.Tab)
      hold(Hand.Space)
      check shown.await(proc(shown: Shown): bool = shown.one.is_held)
      hide(TITLE)
      check shown.await(proc(shown: Shown): bool =
        doAssert not shown.one.is_pressed, "Key must press nothing as its window goes."
        EventKind.WindowFocusLost in shown.passed)
      letGo(Hand.Space)
      check shown.one.is_focused and not shown.one.is_held


  test "each window of this suite is closed, as next suite needs":
    check not isStarted(INIT_VIDEO)
