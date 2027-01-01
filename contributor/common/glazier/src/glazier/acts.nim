## Give each act of person to controls of window, and rest of them to program.
##   Program calls `takeEvent` of controls in place of that of window, then `take` for each event.
##     So program sees each event first, and keys that person set can win over control in focus.
##   Cost: act that comes after press waits until frame answered that press.
##
##   Browser does this for page, so `takeEvent` fails its build there.

{.experimental: "strictFuncs".}

import ./controls


when not defined(js):
  import std/options

  import ./[sdl3, windows]

  const NANOSECONDS = 1e9  ## Count them in second.

  when defined(windows):
    proc systemParametersInfo(
      action, parameter: uint32; value: ptr uint32; flags: uint32
    ): int32 {.discardable, stdcall, dynlib: "user32", importc: "SystemParametersInfoW".}
      ## Ask Windows for setting of person.


  proc linesWheel*(): Option[uint32] =
    ## Read how many lines person told system to scroll for one notch of wheel.
    ##   Windows alone has such setting, and browser asks for it at each turn.
    when defined(windows):
      const action = 0x0068'u32  # That is `SPI_GETWHEELSCROLLLINES`.
      var lines = 3'u32
      systemParametersInfo(action, 0, addr lines, 0)
      some(lines)
    else: none(uint32)


  func toButtonMouse(button: MouseButton): ButtonMouse =
    ## Name button as controls do.
    case button
    of MouseButton.Left: ButtonMouse.Left
    of MouseButton.Middle: ButtonMouse.Middle
    of MouseButton.Right: ButtonMouse.Right
    else: ButtonMouse.Other


  func toKeyControl(scancode: Scancode): KeyControl =
    ## Name key as controls do.
    case scancode
    of Scancode.Tab: KeyControl.Tab
    of Scancode.Space: KeyControl.Space
    of Scancode.Enter, Scancode.NumpadEnter: KeyControl.Enter
    of Scancode.ArrowUp: KeyControl.Up
    of Scancode.ArrowDown: KeyControl.Down
    of Scancode.ArrowLeft: KeyControl.Left
    of Scancode.ArrowRight: KeyControl.Right
    of Scancode.PageUp: KeyControl.PageUp
    of Scancode.PageDown: KeyControl.PageDown
    of Scancode.Home: KeyControl.Home
    of Scancode.End: KeyControl.End
    else: KeyControl.Other


  func toModifiers(flags: uint16): set[Modifier] =
    ## Name keys that change others, off flags of SDL3.
    for (flag, modifier) in [
      (MODIFIER_SHIFT, Modifier.Shift), (MODIFIER_CONTROL, Modifier.Control),
      (MODIFIER_ALT, Modifier.Alt), (MODIFIER_COMMAND, Modifier.Command),
    ]:
      if (flags and flag) != 0: result.incl modifier


  proc begin*(controls: var Controls, window: Window) =
    ## Begin frame of this window; program declares controls after it, then calls `finish`.
    let height = float(window.sizeDrawn.height) / window.scale
    controls.begin(height, float(getTicks()) / NANOSECONDS)


  proc takeFinger(controls: var Controls, window: Window, event: Event): bool =
    ## Give finger to controls, at its place in pixels of layout.
    ##   Trackpad moves pointer by itself, so its fingers touch nothing.
    if touchDevice(event.finger.touch_id) == cint(ord(TouchDevice.IndirectRelative)): return false
    let
      now = float(event.common.timestamp) / NANOSECONDS
      drawn = window.sizeDrawn
      x = float(event.finger.x) * float(drawn.width) / window.scale
      y = float(event.finger.y) * float(drawn.height) / window.scale
      finger = cast[int](event.finger.finger_id)  # Name alone, so its sign says nothing.
    case event.kind.toEventKind
    of EventKind.FingerDown: controls.takeFingerDown(finger, x, y, now)
    of EventKind.FingerMotion: controls.takeFingerMotion(finger, x, y, now)
    of EventKind.FingerUp: controls.takeFingerUp(finger, x, y, now)
    else: controls.takeFingerUp(finger, x, y, now, is_cancelled = true)


  proc take*(controls: var Controls, window: Window, event: Event): bool =
    ## Give event to controls, and tell whether they took it, so scene leaves it alone.
    ##   Program that acted on event itself leaves this out. Key that lifts then presses nothing.
    doAssert not controls.isAnswering,
      "Frame must answer press before next event; take events by `takeEvent` of controls."
    let now = float(event.common.timestamp) / NANOSECONDS
    case event.kind.toEventKind
    of EventKind.MouseMotion:
      result = controls.takeMotion(float(event.motion.x), float(event.motion.y), now)
    of EventKind.MouseButtonDown, EventKind.MouseButtonUp:
      let (button, x, y) = (
        event.button.button.toMouseButton.toButtonMouse, float(event.button.x),
        float(event.button.y)
      )
      result =
        if event.kind.toEventKind == EventKind.MouseButtonDown:
          controls.takeButtonDown(button, x, y, now)
        else: controls.takeButtonUp(button, x, y, now)
    of EventKind.MouseWheel:
      result = controls.takeTurn(
        float(event.wheel.mouse_x), float(event.wheel.mouse_y), float(event.wheel.y), now,
        getModState().toModifiers, linesWheel()
      )
    of EventKind.KeyDown:
      result = controls.takeKeyDown(
        event.key.scancode.toScancode.toKeyControl, event.key.modifiers.toModifiers,
        event.key.is_repeated
      )
    of EventKind.KeyUp:
      # Press nothing by key that SDL3 lets go as window loses keyboard; loss itself comes after.
      if (window.handle.getWindowFlags and WINDOW_INPUT_FOCUS) == 0: controls.takeKeysLost
      result = controls.takeKeyUp(event.key.scancode.toScancode.toKeyControl)
    of EventKind.FingerDown, EventKind.FingerMotion, EventKind.FingerUp,
        EventKind.FingerCanceled:
      result = controls.takeFinger(window, event)
    of EventKind.WindowMouseLeave: controls.takeLeave(now)
    else: discard

  var IS_CUT = false
    ## Tell whether last round stopped at press, before end of queue.
    ##   Global and mutable, since SDL3 has one queue for whole program.


  proc takeEvent*(controls: Controls, window: Window, event: var Event): bool =
    ## Take next event as window does, and report whether there was one.
    ##   It gives none too where control was pressed, so next frame answers that one first.
    if controls.isAnswering: IS_CUT = true
    elif window.takeEvent(event): result = true
    elif IS_CUT:
      # Go past mark at which SDL3 ended round that was cut, since newer events stand behind it.
      IS_CUT = false
      result = window.takeEvent(event)


  proc awaitEvent*(controls: Controls, window: Window, event: var Event, milliseconds: int): bool =
    ## Take next event as `takeEvent` does, and wait for it so long at most.
    ##   It waits for nothing while controls move, so window that rests draws until they stand.
    if controls.isMoving: controls.takeEvent(window, event)
    else: window.awaitEvent(event, milliseconds)
else:
  const REFUSAL = "Page has controls of its browser; listen to events of its elements."
    ## Say what page does in place of this.

  proc begin*(controls: var Controls, window: auto) {.error: REFUSAL.}
    ## Refuse window to page.

  proc take*(controls: var Controls; window, event: auto): bool {.error: REFUSAL.}
    ## Refuse on page.

  proc takeEvent*(controls: var Controls; window, event: auto): bool {.error: REFUSAL.}
    ## Refuse on page.

  proc awaitEvent*(
    controls: var Controls; window, event: auto; milliseconds: int
  ): bool {.error: REFUSAL.}
    ## Refuse on page.
