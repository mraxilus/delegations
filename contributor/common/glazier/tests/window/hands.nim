## Act on window as person does: pointer, button, wheel and keys, given to system itself.
##   So event goes whole way, through system and SDL3, and suite reads it where program would.
##   Linux takes them by `xdotool`, and Windows by its own calls, which Wine answers too.
##   Neither moves finger: no such tool is at hand, so suite posts fingers itself.

{.experimental: "strictFuncs".}

import ../../src/glazier/[sdl3, windows]


type Hand* {.pure.} = enum  ## Define keys that suite presses.
  A, Enter, Escape, Space, Tab,


when defined(windows):
  import std/options

  {.push dynlib: "user32", sideEffect, stdcall.}
  proc setCursorPos(x, y: int32): int32 {.discardable, importc: "SetCursorPos".}
    ## Move pointer to place on screen.

  proc actMouse(flags: uint32; x, y, data: uint32; extra: uint) {.importc: "mouse_event".}
    ## Press or let go button, or turn wheel.

  proc actKey(code, scan: uint8; flags: uint32; extra: uint) {.importc: "keybd_event".}
    ## Press or let go key.

  proc focusWindow(window: pointer): int32 {.discardable, importc: "SetForegroundWindow".}
    ## Give keyboard to window.
  {.pop.}

  const CODES: array[Hand, tuple[code, scan: uint8]] =
    [
      (0x41'u8, 0x1E'u8), (0x0D'u8, 0x1C'u8), (0x1B'u8, 0x01'u8), (0x20'u8, 0x39'u8),
      (0x09'u8, 0x0F'u8),
    ]
    ## Hold number of each key for Windows, and that of its place.


  proc focus*(window: Window, title: string) =
    ## Give keyboard to window; Windows finds it with no title.
    focusWindow(window.handle.handleOfWindows)


  type Focus {.bycopy, header: "<windows.h>", importc: "GUITHREADINFO".} = object
    ## Define what holds keyboard in window that person works in.
    size {.importc: "cbSize".}: uint32
    focused {.importc: "hwndFocus".}: pointer

  proc readFocus(thread: uint32, focus: ptr Focus): int32
    {.dynlib: "user32", importc: "GetGUIThreadInfo", sideEffect, stdcall.}
    ## Read what holds keyboard; thread 0 is that of window which person works in.

  proc readClass(window: pointer, name: cstring, room: int32): int32
    {.dynlib: "user32", importc: "GetClassNameA", sideEffect, stdcall.}
    ## Read kind of window, as `Edit`, and give its length.

  proc askWindow(window: pointer, message: uint32, room: uint, text: cstring): int
    {.dynlib: "user32", importc: "SendMessageA", sideEffect, stdcall.}
    ## Ask window for something, and wait until it answers.


  proc field(): Option[pointer] =
    ## Find field of text that has keyboard; none where no such field has it.
    var
      focus = Focus(size: uint32(sizeof(Focus)))
      class: array[32, char]
    if readFocus(0, addr focus) == 0 or focus.focused == nil: return
    discard readClass(focus.focused, cast[cstring](addr class), int32(class.len))
    if $cast[cstring](addr class) == "Edit": result = some(focus.focused)


  proc textOfField*(): Option[string] =
    ## Read text of field that has keyboard; none where no such field has it.
    const message_text = 0x0D'u32  # That is `WM_GETTEXT`.
    let field = field()
    if field.isNone: return
    var text: array[1024, char]
    discard askWindow(field.get, message_text, uint(text.len), cast[cstring](addr text))
    some($cast[cstring](addr text))


  proc selectField*() =
    ## Select whole text of field that has keyboard, so what is written next takes its place.
    const message_select = 0xB1'u32  # That is `EM_SETSEL`, whose end -1 is that of text.
    let field = field()
    if field.isSome: discard askWindow(field.get, message_select, 0, cast[cstring](-1))


  proc press*(hand: Hand) =
    ## Press key and let it go.
    for flags in [0'u32, 2'u32]: actKey(CODES[hand].code, CODES[hand].scan, flags, 0)


  proc write*(text: string) =
    ## Enter text into whatever has keyboard, one character of Unicode after other.
    for letter in text:
      # Name letter by its own code: `VkKeyScan` would hang on layout of machine.
      for flags in [4'u32, 6'u32]: actKey(0, uint8(letter), flags, 0)

  proc movePointer(x, y: int) = setCursorPos(int32(x), int32(y))
    ## Move pointer to place on screen, in its pixels.


  proc click*() =
    ## Press left button and let it go.
    for flags in [2'u32, 4'u32]: actMouse(flags, 0, 0, 0, 0)

  proc turnWheel*() = actMouse(0x800, 0, 0, 120, 0)
    ## Turn wheel by one notch, away from person.
else:
  import std/[osproc, strformat, strutils]

  const NAMES: array[Hand, string] = ["a", "Return", "Escape", "space", "Tab"]
    ## Hold name of each key for X11.


  proc act(words: string) =
    ## Run one act, which is whole once `xdotool` ends.
    let (written, code) = execCmdEx("xdotool " & words)
    doAssert code == 0, &"`xdotool {words}` must end well; got `{written.strip}`."


  proc focus*(window: Window, title: string) =
    ## Give keyboard to window that is shown under this title, since no manager of windows does.
    act("search --onlyvisible --name " & title.quoteShell & " windowfocus --sync")

  proc press*(hand: Hand) = act("key " & NAMES[hand])
    ## Press key and let it go.

  proc hold*(hand: Hand) = act("keydown " & NAMES[hand])
    ## Press key, and keep it down.

  proc letGo*(hand: Hand) = act("keyup " & NAMES[hand])
    ## Let go key that was held.


  proc hide*(title: string) = act(
    "search --onlyvisible --name " & title.quoteShell & " windowunmap"
  )
    ## Take window off screen, and keyboard from it, behind back of its program.

  proc write*(text: string) = act("type --delay 0 " & text.quoteShell)
    ## Enter text into whatever has keyboard.

  proc movePointer(x, y: int) = act(&"mousemove {x} {y}")
    ## Move pointer to place on screen, in its pixels.

  proc click*() = act("click 1")
    ## Press left button and let it go.

  proc turnWheel*() = act("click 4")
    ## Turn wheel by one notch, away from person.

proc restPointer*() = movePointer(0, 0)
  ## Move pointer to corner of screen, where no window of suite opens.
  ##   System tells window of pointer that stands over it, and at moment that no suite knows.


proc pointAt*(window: Window; x, y: int) =
  ## Move pointer to pixel of screen at that place inside window.
  var left, top: cint
  window.handle.getWindowPosition(addr left, addr top)
  movePointer(int(left) + x, int(top) + y)
