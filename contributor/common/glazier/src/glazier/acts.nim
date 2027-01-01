## Give each act of person to controls of window, and rest of them to program.
##   Program calls `takeEvent` of controls in place of that of window, then `take` for each event.
##     So program sees each event first, and keys that person set can win over control in focus.
##   Cost: act that comes after press waits until frame answered that press.
##
##   Browser does this for page, so `takeEvent` fails its build there.

{.experimental: "strictFuncs".}

import ./controls {.all.}


when not defined(js):
  import std/[importutils, math, options]

  import ./[extents, sdl3, windows]

  privateAccess(Window)  # SDL3 wants place of caret in its own units, which no other user needs.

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


  func toKeyPrinting(keycode: uint32): KeyControl =
    ## Name key as controls do that prints something, by what layout of person prints on it.
    ##   SDL3 names letters of Latin also where layout has others, as Russian one.
    const code_other = 1'u32 shl 29  # Keys that print nothing start here, by their place.
    case keycode
    of uint32('a'): KeyControl.A
    of uint32('c'): KeyControl.C
    of uint32('v'): KeyControl.V
    of uint32('x'): KeyControl.X
    of uint32('y'): KeyControl.Y
    of uint32('z'): KeyControl.Z
    of 0'u32..31'u32, 127'u32, code_other..high(uint32): KeyControl.Other
    else: KeyControl.Letter


  func toKeyNumpad(scancode: Scancode): KeyControl =
    ## Name key of numpad as controls do, while it writes no digit.
    case scancode
    of Scancode.Numpad0: KeyControl.Insert
    of Scancode.Numpad1: KeyControl.End
    of Scancode.Numpad2: KeyControl.Down
    of Scancode.Numpad3: KeyControl.PageDown
    of Scancode.Numpad4: KeyControl.Left
    of Scancode.Numpad6: KeyControl.Right
    of Scancode.Numpad7: KeyControl.Home
    of Scancode.Numpad8: KeyControl.Up
    of Scancode.Numpad9: KeyControl.PageUp
    of Scancode.NumpadDecimal: KeyControl.Delete
    else: KeyControl.Other


  func toKeyControl(key: KeyboardEvent): KeyControl =
    ## Name key as controls do: by its place, but by what it prints where it does.
    let scancode = key.scancode.toScancode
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
    of Scancode.Backspace: KeyControl.Backspace
    of Scancode.Delete: KeyControl.Delete
    of Scancode.Insert: KeyControl.Insert
    of Scancode.Escape: KeyControl.Escape
    of Scancode.F4: KeyControl.F4
    of Scancode.Numpad1..Scancode.NumpadDecimal:
      if (key.modifiers and MODIFIER_NUMPAD) != 0: KeyControl.Letter else: scancode.toKeyNumpad
    of Scancode.NumpadDivide..Scancode.NumpadAdd, Scancode.NumpadEqual, Scancode.NumpadComma:
      KeyControl.Letter
    else: key.keycode.toKeyPrinting


  func toModifiers(flags: uint16): set[Modifier] =
    ## Name keys that change others, off flags of SDL3.
    for (flag, modifier) in [
      (MODIFIER_SHIFT, Modifier.Shift), (MODIFIER_CONTROL, Modifier.Control),
      (MODIFIER_ALT, Modifier.Alt), (MODIFIER_COMMAND, Modifier.Command),
    ]:
      if (flags and flag) != 0: result.incl modifier


  func isSign(key: KeyboardEvent): bool =
    ## Tell whether key can write sign by right Alt, as `@` in German layout.
    ##   SDL3 names that Alt apart on X11 alone, so Windows tells no such layout from other ones.
    ##     Cost: field keeps such key where layout has no sign for it, and it writes nothing then.
    (key.modifiers and MODIFIER_ALT) == MODIFIER_ALT_RIGHT and key.toKeyControl in KEYS_PRINTING


  proc listen(controls: var Controls, window: Window) =
    ## Ask system for text of keys while field has keyboard, and say where its caret stands.
    ##   Text comes for keys pressed from then on, so letter typed in same instant as press that
    ##       gives field keyboard is lost.
    controls.setAway (window.handle.getWindowFlags and WINDOW_INPUT_FOCUS) == 0
    case controls.listenTo
    of Listening.Start: window.handle.startTextInput
    of Listening.Stop: window.handle.stopTextInput
    of Listening.Move:
      let area = controls.area.frameDrawn(window.units)
      var place = Rect(x: cint(area.x), y: cint(area.y), w: cint(area.width), h: cint(area.height))
      window.handle.setTextInputArea(addr place, 0)
    of Listening.Stay: discard


  proc begin*(controls: var Controls, window: Window) =
    ## Begin frame of this window; program declares controls after it, then calls `finish`.
    let scale = window.scale
    controls.listen window
    controls.begin(float(window.sizeDrawn.height) / scale, float(getTicks()) / NANOSECONDS, scale)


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
          controls.takeButtonDown(button, x, y, now, getModState().toModifiers)
        else: controls.takeButtonUp(button, x, y, now)
    of EventKind.MouseWheel:
      result = controls.takeTurn(
        float(event.wheel.mouse_x), float(event.wheel.mouse_y), float(event.wheel.y), now,
        getModState().toModifiers, linesWheel()
      )
    of EventKind.KeyDown:
      var modifiers = event.key.modifiers.toModifiers
      if controls.isTyping and event.key.isSign: modifiers.excl Modifier.Alt
      result = controls.takeKeyDown(event.key.toKeyControl, modifiers, event.key.is_repeated)
    of EventKind.KeyUp:
      # Press nothing by key that SDL3 lets go as window loses keyboard; loss itself comes after.
      if (window.handle.getWindowFlags and WINDOW_INPUT_FOCUS) == 0: controls.takeKeysLost
      result = controls.takeKeyUp(event.key.toKeyControl)
    of EventKind.TextInput:
      let text = event.text.text
      if not text.isNil: result = controls.takeLetters(text.toOpenArray(0, text.len - 1))
    of EventKind.FingerDown, EventKind.FingerMotion, EventKind.FingerUp,
        EventKind.FingerCanceled:
      result = controls.takeFinger(window, event)
    of EventKind.WindowMouseLeave: controls.takeLeave(now)
    else: discard
    controls.listen window

  var IS_CUT = false
    ## Tell whether last round stopped at press, before end of queue.
    ##   Global and mutable, since SDL3 has one queue for whole program.


  proc takeEvent*(controls: Controls, window: Window, event: var Event): bool =
    ## Take next event as window does, and report whether there was one.
    ##   It gives none too where control was pressed, so next frame answers that one first. So it
    ##       does where program moved keyboard, which next frame hands on.
    if controls.isAnswering or controls.isHandingOn: IS_CUT = true
    elif window.takeEvent(event): result = true
    elif IS_CUT:
      # Go past mark at which SDL3 ended round that was cut, since newer events stand behind it.
      IS_CUT = false
      result = window.takeEvent(event)


  proc awaitEvent*(
    controls: var Controls, window: Window, event: var Event, milliseconds: int
  ): bool =
    ## Take next event as `takeEvent` does, and wait for it so long at most.
    ##   It waits for nothing while controls move, so window that rests draws until they stand.
    ##   Caret of field that blinks ends wait too, and `isMoving` then asks for frame.
    if controls.isMoving: return controls.takeEvent(window, event)
    let rest = controls.secondsRest(float(getTicks()) / NANOSECONDS)
    result = window.awaitEvent(
      event, if rest.isSome: min(milliseconds, int(ceil(1e3 * rest.get))) else: milliseconds
    )
    controls.wake(float(getTicks()) / NANOSECONDS)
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
