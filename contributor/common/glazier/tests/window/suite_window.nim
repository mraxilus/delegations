## Hold window by opening one: its sizes at some scale of screen, what it draws and what it hears.
##   `tools/window.nim` builds suite and runs it on screen of each scale, on Linux and under Wine.
##     It names scale in `GLAZIER_SCALE`, so suite asks for number that it did not read off SDL3.
##   Each act of person goes through system itself (`hands.nim`), and fingers through queue of SDL3.
##   Not covered: real card, screen of real density, two screens, macOS, and Wayland.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[enumutils, hashes, math, options, os, sequtils, strutils, unittest]

when not defined(windows):
  import std/[osproc, strformat, tempfiles]
  from std/posix import kill, Pid, SIGHUP

import ../../src/glazier/[extents, opengl, sdl3, windows {.all.}]
import ./hands


const  #  Fix window that suite opens, and how long it listens.
  TITLE = "Glazier under test"
  SIZE: Extent = (640, 400)
  SIZE_LEAST: Extent = (320, 200)
  ROUNDS_MOST = 500  ## Bound waits that bring no event while system passes act on.
  MILLISECONDS_ROUND = 20  ## Wait so long in each; 1 is cut to 0 on Windows.

const CODES_PAGE = """
4=KeyA 5=KeyB 6=KeyC 7=KeyD 8=KeyE 9=KeyF 10=KeyG 11=KeyH 12=KeyI 13=KeyJ 14=KeyK 15=KeyL 16=KeyM
17=KeyN 18=KeyO 19=KeyP 20=KeyQ 21=KeyR 22=KeyS 23=KeyT 24=KeyU 25=KeyV 26=KeyW 27=KeyX 28=KeyY
29=KeyZ 30=Digit1 31=Digit2 32=Digit3 33=Digit4 34=Digit5 35=Digit6 36=Digit7 37=Digit8 38=Digit9
39=Digit0 40=Enter 41=Escape 42=Backspace 43=Tab 44=Space 45=Minus 46=Equal 47=BracketLeft
48=BracketRight 49=Backslash 51=Semicolon 52=Quote 53=Backquote 54=Comma 55=Period 56=Slash
57=CapsLock 58=F1 59=F2 60=F3 61=F4 62=F5 63=F6 64=F7 65=F8 66=F9 67=F10 68=F11 69=F12
70=PrintScreen 71=ScrollLock 72=Pause 73=Insert 74=Home 75=PageUp 76=Delete 77=End 78=PageDown
79=ArrowRight 80=ArrowLeft 81=ArrowDown 82=ArrowUp 83=NumLock 84=NumpadDivide 85=NumpadMultiply
86=NumpadSubtract 87=NumpadAdd 88=NumpadEnter 89=Numpad1 90=Numpad2 91=Numpad3 92=Numpad4
93=Numpad5 94=Numpad6 95=Numpad7 96=Numpad8 97=Numpad9 98=Numpad0 99=NumpadDecimal
100=IntlBackslash 101=ContextMenu 103=NumpadEqual 104=F13 105=F14 106=F15 107=F16 108=F17 109=F18
110=F19 111=F20 112=F21 113=F22 114=F23 115=F24 133=NumpadComma 135=IntlRo 136=KanaMode
137=IntlYen 138=Convert 139=NonConvert 144=Lang1 145=Lang2 146=Lang3 147=Lang4 148=Lang5
224=ControlLeft 225=ShiftLeft 226=AltLeft 227=MetaLeft 228=ControlRight 229=ShiftRight
230=AltRight 231=MetaRight
"""
  ## Pair number of each key with name that page gets for it.
  ##   Read off `ui/events/keycodes/dom/dom_code_data.inc` of Chromium 159.0.8154.112.

let SCALE = getEnv("GLAZIER_SCALE", "1").parseFloat
  ## Hold scale of screen, as `tools/window.nim` set it.


when not defined(windows):
  # Stand in for one answer of system, since no screen here changes its scale while program runs.
  #   Linker takes this one before that of library, which answers still where nothing is told.
  #   Windows links library whole, so it has room for no second one.
  {.passC: "-D_GNU_SOURCE".}
  let NEXT {.header: "<dlfcn.h>", importc: "RTLD_NEXT".}: pointer
    ## Name each library after this program, where search for routine begins.

  var  #  Set what system says next; mutable, since each test writes it.
    SCALE_TOLD = 0'f32  ## Hold scale; 0 leaves that of system.
    DENSITY_TOLD = 1'f32  ## Hold pixels for each unit of SDL3; 2 plays system that counts points.
    FLAGS_TOLD = 0'u64  ## Hold flags that window has on top of its own.
    FRAMES_WAITED = cint(-1)  ## Hold how many frames of screen window asked to wait for.
    HAS_SCREEN = true  ## Say whether driver waits for screen, as one in software does not.
    RATE_TOLD = 0'f32  ## Hold frames that screen shows in second; 0 tells none.
    SCREEN_TOLD = 0'u32  ## Name screen under window, which alone has that rate; 0 leaves own one.
    CLOCK = 1_000_000_000'u64  ## Hold nanoseconds of test, which no test waits for.
    FRAMES_SWAPPED = 0  ## Count frames that window gave to screen.
    PAUSES: seq[tuple[frame: int, nanoseconds: uint64]]
      ## Hold each pause that window made, and after which frame.

  proc symbolOf(library: pointer, name: cstring): pointer {.header: "<dlfcn.h>", importc: "dlsym".}
    ## Find routine that library after this program holds under name.


  proc scaleOfScreen(window: HandleWindow): cfloat
    {.cdecl, exportc: "SDL_GetWindowDisplayScale".} =
    ## Answer in place of SDL3.
    if SCALE_TOLD != 0: return SCALE_TOLD
    let own = NEXT.symbolOf("SDL_GetWindowDisplayScale")
    cast[proc (window: HandleWindow): cfloat {.cdecl.}](own)(window)


  proc flagsOfWindow(window: HandleWindow): uint64 {.cdecl, exportc: "SDL_GetWindowFlags".} =
    ## Answer in place of SDL3, since screen with no manager of windows lets none fill it.
    let own = NEXT.symbolOf("SDL_GetWindowFlags")
    FLAGS_TOLD or cast[proc (window: HandleWindow): uint64 {.cdecl.}](own)(window)


  proc densityOfScreen(window: HandleWindow): cfloat
    {.cdecl, exportc: "SDL_GetWindowPixelDensity".} = DENSITY_TOLD
    ## Answer in place of SDL3, for system that counts window in points, as macOS does.


  proc intervalSet(interval: cint): bool {.cdecl, exportc: "SDL_GL_SetSwapInterval".} =
    ## Keep what window asks, since driver in software has no screen to wait for.
    FRAMES_WAITED = interval
    HAS_SCREEN

  proc framesWaited(): cint = FRAMES_WAITED
    ## Read how many frames of screen each frame of window waits for.

  proc clock(): uint64 {.cdecl, exportc: "SDL_GetTicksNS".} = CLOCK
    ## Give time of test in place of true one.


  proc pause(nanoseconds: uint64) {.cdecl, exportc: "SDL_DelayNS".} =
    ## Let time of test pass at once, and keep how much window waited.
    PAUSES.add (FRAMES_SWAPPED, nanoseconds)
    CLOCK += nanoseconds


  proc swapWindow(window: HandleWindow): bool {.cdecl, exportc: "SDL_GL_SwapWindow".} =
    ## Count frame, and give it to SDL3.
    inc FRAMES_SWAPPED
    let own = NEXT.symbolOf("SDL_GL_SwapWindow")
    cast[proc (window: HandleWindow): bool {.cdecl.}](own)(window)


  proc screenOfWindow(window: HandleWindow): uint32 {.cdecl, exportc: "SDL_GetDisplayForWindow".} =
    ## Answer in place of SDL3, since machine of test has one screen.
    if SCREEN_TOLD != 0: return SCREEN_TOLD
    let own = NEXT.symbolOf("SDL_GetDisplayForWindow")
    cast[proc (window: HandleWindow): uint32 {.cdecl.}](own)(window)


  proc modeOfScreen(display: uint32): ptr DisplayMode
    {.cdecl, codegenDecl: "const $# $#$#", exportc: "SDL_GetCurrentDisplayMode".} =
    ## Give mode of screen that test names, or none; header says that nobody may write it.
    ##   Each other screen has one frame in second, so window that asks wrong one waits too long.
    var mode {.global.}: DisplayMode
    mode.refresh_rate = if display == SCREEN_TOLD: RATE_TOLD else: 1
    if RATE_TOLD < 0: nil else: addr mode


  proc sizeInPixels(window: HandleWindow; width, height: ptr cint): bool
    {.cdecl, exportc: "SDL_GetWindowSizeInPixels".} =
    ## Answer likewise, from size that window has in units of SDL3.
    window.getWindowSize(width, height)
    width[] = cint(float(width[]) * DENSITY_TOLD)
    height[] = cint(float(height[]) * DENSITY_TOLD)
    true


proc open(is_scaled = true): Window =
  ## Open window of suite, and stop where system gives none.
  var opened = openWindow(TITLE, SIZE, SIZE_LEAST, is_scaled)
  doAssert opened.isSome, "Window must open; got `" & failure() & "`."
  move opened.get


proc openShown(): Window =
  ## Open window away from pointer, show it whole on its screen, and give it keyboard.
  restPointer()
  result = open()
  result.show
  result.fit(SIZE)
  result.focus(TITLE)
  var event: Event
  while result.takeEvent(event): discard


proc await(window: Window, kind: EventKind, is_waiting = true): Option[Event] =
  ## Take events until one of this kind comes; none where queue stays without it.
  ##   `is_waiting` waits for each one, and else queue is asked for what stands in it.
  var
    event: Event
    rounds = 0
  while rounds < ROUNDS_MOST:
    let is_taken =
      if is_waiting: window.awaitEvent(event, MILLISECONDS_ROUND)
      else: window.takeEvent(event)
    if not is_taken: inc rounds
    elif event.kind.toEventKind == kind: return some(event)


proc isFilled(window: Window): bool =
  ## Fill window with one colour, and tell whether each corner of it took that.
  let drawn = window.sizeDrawn
  viewport(0, 0, int32(drawn.width), int32(drawn.height))
  clearColor(1, 0.5, 0, 1)
  clear(COLOR_BUFFER_BIT)
  for (x, y) in [(0, 0), (drawn.width - 1, 0), (0, drawn.height - 1),
      (drawn.width - 1, drawn.height - 1)]:
    var pixel: array[3, uint8]
    pixelStorei(PACK_ALIGNMENT, 1)
    readPixels(int32(x), int32(y), 1, 1, RGB, UNSIGNED_BYTE, addr pixel)
    if pixel != [255'u8, 128, 0]: return false
  true

when defined(windows):
  proc intervalRead(interval: ptr cint): bool
    {.header: "<SDL3/SDL.h>", importc: "SDL_GL_GetSwapInterval".}
    ## Read what driver holds.


  proc framesWaited(): cint =
    ## Read how many frames of screen each frame of window waits for.
    discard intervalRead(addr result)

when not defined(windows):
  const HINT_SCALE = "SDL_VIDEO_X11_SCALING_FACTOR"  ## Name hint that holds that scale.

  let PRIORITY_OVERRIDE {.header: "<SDL3/SDL.h>", importc: "SDL_HINT_OVERRIDE".}: cint
    ## Name priority of hint that stands over environment.

  proc overrideHint(name, value: cstring; priority: cint): bool
    {.header: "<SDL3/SDL.h>", importc: "SDL_SetHintWithPriority".}
    ## Set hint though environment holds it.

when not defined(windows):
  proc readInteger(name: Enum, value: ptr cint) {.header: "<GL/gl.h>", importc: "glGetIntegerv".}
    ## Read number that OpenGL holds.
else:
  proc readInteger(name: Enum, value: ptr cint)
    {.dynlib: "opengl32", importc: "glGetIntegerv", sideEffect, stdcall.}
    ## Read number that OpenGL holds; program for Windows links no library of it.

when not defined(windows):
  {.passL: "-lXfixes -lX11".}  # SDL3 takes both by their headers too.
  type  #  Define how server shows pointer.
    PictureOfPointer {.header: "<X11/extensions/Xfixes.h>", importc: "XFixesCursorImage".} = object
      width, height: cushort
      pixels: ptr UncheckedArray[culong]
      name: cstring

  proc openServer(name: cstring): pointer {.header: "<X11/Xlib.h>", importc: "XOpenDisplay".}
    ## Ask X server for connection of its own.

  proc closeServer(server: pointer) {.header: "<X11/Xlib.h>", importc: "XCloseDisplay".}
    ## Let connection go.

  proc readPicture(server: pointer): ptr PictureOfPointer
    {.header: "<X11/extensions/Xfixes.h>", importc: "XFixesGetCursorImage".}
    ## Read picture of pointer as server shows it.


  proc picturePointer(): Hash =
    ## Read what pointer looks like on screen, by its pixels.
    let
      server = openServer(nil)
      picture = server.readPicture
    for i in 0 ..< int(picture.width) * int(picture.height): result = result !& hash(
      picture.pixels[i]
    )
    server.closeServer
    result = !$result


  proc isPictureOther(shape: PointerShape): bool =
    ## Tell whether server names picture of pointer as style sheet names other shape.
    ##   Theme that lacks such name says nothing here.
    let
      server = openServer(nil)
      name = $server.readPicture.name
    server.closeServer
    name != $shape and PointerShape.items.toSeq.anyIt($it == name)
else:
  proc getCursor(): pointer {.sideEffect, stdcall, dynlib: "user32", importc: "GetCursor".}
    ## Read which picture this thread has for pointer.

  proc picturePointer(): Hash = hash(getCursor())
    ## Read what pointer looks like, by handle of its picture.
    ##   `GetCursorInfo` tells what shows on screen, and names none on machine that has no mouse.

proc readAttribute(attribute: uint32, value: ptr cint): bool
  {.discardable, header: "<SDL3/SDL.h>", importc: "SDL_GL_GetAttribute".}
  ## Read what context of OpenGL has, off context itself.

proc readCursor(): HandleCursor {.header: "<SDL3/SDL.h>", importc: "SDL_GetCursor".}
  ## Read which pointer SDL3 shows over windows of program, before server hears of it.

proc getHint(name: cstring): cstring {.header: "<SDL3/SDL.h>", importc: "SDL_GetHint".}
  ## Read how SDL3 does one thing, by its name.


proc awaitPicture(window: Window, before: openArray[Hash], is_new: bool): Hash =
  ## Read how pointer looks, once it is none of these, or one of them; last one where neither comes.
  var event: Event
  for _ in 1..ROUNDS_MOST:
    result = picturePointer()
    if (result notin before) == is_new: return
    discard window.awaitEvent(event, MILLISECONDS_ROUND)


proc frame(window: Window): Frame =
  ## Read place and size of window, in units of SDL3.
  var x, y, width, height: cint
  window.handle.getWindowPosition(addr x, addr y)
  window.handle.getWindowSize(addr width, addr height)
  (int(x), int(y), int(width), int(height))


proc room(window: Window): Frame =
  ## Read room of screen for window, clear of frame around it.
  ##   No manager frames window on Linux here, so room for its title is guessed.
  var
    room: Rect
    top, left, bottom, right: cint
  check getDisplayUsableBounds(window.handle.getDisplayForWindow, addr room)
  window.handle.getWindowBordersSize(addr top, addr left, addr bottom, addr right)
  if top == 0: top = cint(32 * SCALE)
  (int(room.x + left), int(room.y + top), int(room.w - left - right), int(room.h - top - bottom))


proc back(window: Window, event: Event, is_waiting = true): Event =
  ## Post event and take it again, past those that system sends meanwhile.
  window.postEvent(event)
  let taken = window.await(event.kind.toEventKind, is_waiting)
  check taken.isSome
  if taken.isSome: result = taken.get


proc hold() =
  ## Run suite inside routine, so each window closes at end of its test.
  ##   Variable of test at top of module lives until program ends.
  suite "Internal: Window":
    test "a window opens at its size of layout, on a screen of any scale":
      let window = open()
      check window.scale == SCALE
      check window.sizeLaid == SIZE
      check window.sizeDrawn == (int(round(640 * SCALE)), int(round(400 * SCALE)))
      let flags = window.handle.getWindowFlags
      check (flags and WINDOW_RESIZABLE) != 0  # So person can size it.
      check (flags and WINDOW_HIGH_PIXEL_DENSITY) != 0  # So dense screen shows each pixel of it.


    test "a window that is hidden takes a size past its screen, as a picture of it needs":
      when defined(windows): skip()  # System there cuts each window to its screen.
      else:
        var opened = openWindow(TITLE, (4000, 2500))
        check opened.isSome and opened.get.sizeLaid == (4000, 2500)


    test "a window of one size follows no scale, and stays so":
      var window = open(is_scaled = false)
      check window.scale == 1.0
      check window.sizeDrawn == SIZE and window.sizeLaid == SIZE
      check not window.followScale
      check (window.handle.getWindowFlags and WINDOW_HIGH_PIXEL_DENSITY) == 0


    test "it draws by OpenGL 3.3 core or later, into each pixel of the screen":
      let window = open()
      check ($getString(VERSION)).split({' ', '.'})[0..1].join.parseInt >= 33
      check window.isFilled
      # Depth is there, so solid things hide each other; frame is drawn behind one that shows.
      var profile, depth, is_double: cint
      readInteger(0x9126, addr profile)  # That is `GL_CONTEXT_PROFILE_MASK`; its bit 1 is core.
      readAttribute(GL_DEPTH_SIZE, addr depth)
      readAttribute(GL_DOUBLEBUFFER, addr is_double)
      check profile == 1 and depth >= 24 and is_double == 1


    test "each frame fills the window, also after a new size and past its first frame":
      let window = openShown()
      window.waitScreen(false)
      for size in [SIZE, (900, 333), (400, 600), SIZE]:
        window.resize(size)
        for _ in 1..2:
          check window.isFilled
          window.present


    test "each frame waits for the screen, unless the program says otherwise":
      let window = open()
      check framesWaited() == 1  # Each driver begins with one of two, so window asks itself.
      window.waitScreen(false)
      check framesWaited() == 0
      window.waitScreen(true)
      check framesWaited() == 1


    test "the title of a window changes while it stands open":
      proc titleOf(
        window: HandleWindow
      ): cstring {.header: "<SDL3/SDL.h>", importc: "SDL_GetWindowTitle".}
        ## Read title that system has.
      let window = openShown()
      check $titleOf(window.handle) == TITLE
      for title in ["Scene 𝐦 ∧ 𝐧", "", TITLE]:
        window.rename(title)
        check $titleOf(window.handle) == title


    test "a window says whether a person can see it":
      let window = open()
      check not window.isSeen
      window.show
      var event: Event
      while window.takeEvent(event): discard
      check window.isSeen
      when not defined(windows):  # No screen here has manager that hides window or covers it.
        for flag in [WINDOW_MINIMIZED, WINDOW_OCCLUDED, WINDOW_HIDDEN]:
          FLAGS_TOLD = flag
          check not window.isSeen
        FLAGS_TOLD = 0
        check window.isSeen


    when not defined(windows):
      const screen = 7'u32  #  Name screen that suite gives window to stand on.


      test "a loop keeps the pace of the screen, also where no driver waits for it":
        defer: (HAS_SCREEN, FLAGS_TOLD, RATE_TOLD, SCREEN_TOLD) = (true, 0'u64, 0'f32, 0'u32)
        SCREEN_TOLD = screen
        for has_screen in [false, true]:
          for (is_shown, is_waiting, flag) in [
            (true, true, 0'u64), (true, false, 0'u64), (false, true, 0'u64),
            (true, true, WINDOW_MINIMIZED), (true, false, WINDOW_MINIMIZED),
          ]:
            # Windows tells 0 or 1 where driver keeps rate to itself, and dummy screen few frames.
            for (rate, frame) in [(0'f32, 16_666_666'u64), (-1'f32, 16_666_666'u64),
                (1'f32, 16_666_666'u64), (19'f32, 16_666_666'u64), (24'f32, 41_666_666'u64),
                (59.94'f32, 16_683_350'u64), (144'f32, 6_944_444'u64)]:
              (HAS_SCREEN, FLAGS_TOLD, RATE_TOLD) = (has_screen, 0'u64, rate)
              let window = open()
              if is_shown: window.show
              window.waitScreen(is_waiting)
              window.present
              FLAGS_TOLD = flag
              PAUSES.setLen(0)
              FRAMES_SWAPPED = 0
              for drawn in [
                0'u64, 4_000_000, frame, frame - 900_000, 90_000_000, frame - 1_100_000
              ]:
                CLOCK += drawn  # Program draws for so long.
                window.present
              # Window waits for rest of frame where screen does not, or where nobody sees it.
              #   It waits once frame is out, and lets rest of under millisecond go.
              let paced = is_shown and is_waiting and (not has_screen or flag != 0)
              checkpoint $(has_screen, is_shown, is_waiting, flag, rate, PAUSES)
              check PAUSES == (
                if paced: @[(1, frame), (2, frame - 4_000_000), (6, 1_100_000)] else: @[]
              )


      test "a driver that says it waits for the screen, and does not, is found out":
        defer: (RATE_TOLD, SCREEN_TOLD) = (0'f32, 0'u32)
        (RATE_TOLD, SCREEN_TOLD) = (60'f32, screen)
        let window = open()
        window.show

        proc pausesAfter(window: Window, frames: int, drawn: openArray[uint64]): int =
          ## Draw frames that take so long in turn, and count pauses that window made.
          ##   Window comes as parameter, since routine that reaches it would hold it open.
          PAUSES.setLen(0)
          for i in 0..<frames:
            CLOCK += drawn[i mod drawn.len]
            window.present
          PAUSES.len

        # Trust one that queues three frames and then waits, and one of faster screen beside it.
        check window.pausesAfter(600, [0'u64, 0, 0, 66_000_000]) == 0
        check window.pausesAfter(600, [4_166_666'u64]) == 0  # That screen shows 240 in second.
        # Count time itself once thirty frames in row came far too early.
        check window.pausesAfter(1, [90_000_000'u64]) == 0
        check window.pausesAfter(30, [500_000'u64]) == 0
        check window.pausesAfter(60, [500_000'u64]) == 60
        # Ask driver anew where program does.
        window.waitScreen(true)
        check window.pausesAfter(29, [500_000'u64]) == 0


    test "a window that another one took OpenGL from counts no frame, and keeps no pace":
      let
        first = openShown()
        second = open()
        before = WINDOW_STANDING
      check not before.pace.has_shown  # It begins anew, though one before it was shown.
      check not first.waitScreen(false)
      check framesWaited() == 1  # Driver waits for window that stands, whatever other one asks.
      first.show
      for _ in 1..3: first.present
      check WINDOW_STANDING == before
      second.present
      check WINDOW_STANDING.frame == before.frame + 1


    test "a window that its owner let go is closed, and another one opens":
      for _ in 1..2:
        block:
          let window = open()
          check isStarted(INIT_VIDEO) and window.sizeLaid == SIZE
        check not isStarted(INIT_VIDEO)  # System behind window ends with last one.


    test "a window larger than its screen is cut to the room there, and stands in it":
      let window = openShown()
      window.fit (9000, 9000)
      let (frame, room) = (window.frame, window.room)
      check frame.x >= room.x and frame.y >= room.y
      check frame.x + frame.width <= room.x + room.width
      check frame.y + frame.height <= room.y + room.height
      # So it is cut, and not left small.
      check frame.width > room.width div 2 and frame.height > room.height div 2


    test "a window whose least size is larger than its screen is cut to the room there too":
      const large: Extent = (4000, 3000)
      var opened = openWindow(TITLE, large, large)
      check opened.isSome
      let window = move opened.get
      window.show
      window.fit large
      let (frame, room) = (window.frame, window.room)
      check frame.x >= room.x and frame.y >= room.y
      check frame.x + frame.width <= room.x + room.width
      check frame.y + frame.height <= room.y + room.height
      check frame.width > room.width div 2 and frame.height > room.height div 2


    test "a window stands in the middle of the room, also where less than its least size is asked":
      let window = openShown()
      for (asked, given) in [(SIZE, SIZE), ((10, 10), SIZE_LEAST), ((500, 10), (500, 200))]:
        window.fit asked
        check window.sizeLaid == given
        let (middle, middle_room) = (window.frame.middle, window.room.middle)
        check abs(middle.x - middle_room.x) <= 1 and abs(middle.y - middle_room.y) <= 1


    test "a least size holds from the opening on, before anything fits the window":
      for is_scaled in [true, false]:
        let window = open(is_scaled)
        window.resize (10, 10)
        check window.sizeLaid == SIZE_LEAST


    test "a new size of layout comes at once":
      let window = openShown()
      window.resize (500, 300)
      check window.sizeLaid == (500, 300)
      window.resize (10, 10)
      check window.sizeLaid == SIZE_LEAST
      check window.await(EventKind.WindowResized).isSome


    test "the pointer of a person stands where the program laid that pixel out":
      let window = openShown()
      var last = none(tuple[x, y: int])
      for (x, y) in [(30, 40), (601, 377), (333, 199)]:
        window.pointAt(x, y)
        let moved = window.await(EventKind.MouseMotion)
        check moved.isSome
        if moved.isNone: continue
        check abs(moved.get.motion.x * SCALE - float(x)) < 0.001
        check abs(moved.get.motion.y * SCALE - float(y)) < 0.001
        if last.isSome:  # Way since event before is one of layout too.
          check abs(moved.get.motion.xrel * SCALE - float(x - last.get.x)) < 0.001
          check abs(moved.get.motion.yrel * SCALE - float(y - last.get.y)) < 0.001
        last = some((x, y))
        # Press and turn say same place, so each kind is carried.
        click()
        for kind in [EventKind.MouseButtonDown, EventKind.MouseButtonUp]:
          let pressed = window.await(kind)
          check pressed.isSome and pressed.get.button.button.toMouseButton == MouseButton.Left
          check pressed.isSome and abs(pressed.get.button.x * SCALE - float(x)) < 0.001
          check pressed.isSome and abs(pressed.get.button.y * SCALE - float(y)) < 0.001
        turnWheel()
        let turned = window.await(EventKind.MouseWheel)
        check turned.isSome and turned.get.wheel.y == 1
        check turned.isSome and abs(turned.get.wheel.mouse_x * SCALE - float(x)) < 0.001
        check turned.isSome and abs(turned.get.wheel.mouse_y * SCALE - float(y)) < 0.001


    test "the pointer looks otherwise by each shape, and takes its arrow back":
      var window = openShown()
      window.pointAt(100, 100)
      check window.await(EventKind.MouseMotion).isSome

      var pictures = @[picturePointer()]
      if pictures[0] == hash(pointer(nil)): skip()  # Machine without mouse can have no pointer.
      else:
        for shape in PointerShape.Hand..PointerShape.high:
          window.showPointer shape
          let picture = window.awaitPicture(pictures, is_new = true)
          check picture notin pictures
          when not defined(windows): check not shape.isPictureOther
          pictures.add picture
          window.showPointer shape  # Asking again changes nothing.
          check picturePointer() == picture
        window.showPointer PointerShape.Arrow
        check window.awaitPicture(pictures[0..0], is_new = false) == pictures[0]


    test "a window says how the pointer looks over itself, and over no other one":
      var (window, other) = (openShown(), openWindow(TITLE, SIZE))
      check other.isSome
      window.pointAt(100, 100)
      check window.await(EventKind.MouseMotion).isSome

      let arrow = picturePointer()
      if arrow == hash(pointer(nil)) or other.isNone: skip()
      else:
        window.showPointer PointerShape.Hand
        let (hand, cursor) = (window.awaitPicture([arrow], is_new = true), readCursor())
        check hand != arrow
        for _ in 1..2:  # Each window says its own in each frame, and either can be last one.
          other.get.showPointer PointerShape.Beam
          check window.awaitPicture([hand], is_new = false) == hand and readCursor() == cursor
          window.showPointer PointerShape.Hand  # Picture that it asked for before serves again.
          check window.awaitPicture([hand], is_new = false) == hand and readCursor() == cursor


    test "the click that brings a window forward acts in it at once":
      # Wine hands it over in any case, so this holds X11 alone. SDL3 asks same hint on Windows.
      const title_other = "Other program"
      var (window, other) = (openShown(), openWindow(title_other, (160, 120)))
      check other.isSome
      if other.isSome:
        other.get.show
        other.get.focus(title_other)
        window.pointAt(5, 5)
        check window.await(EventKind.WindowFocusLost).isSome
        clickInto(TITLE)
        check window.await(EventKind.MouseButtonDown).isSome
        check window.await(EventKind.MouseButtonUp).isSome


    test "a key says its place on the keyboard, and what it prints":
      let window = openShown()
      for (hand, code, printed) in [
        (Hand.A, Scancode.KeyA, uint32(ord('a'))), (Hand.Enter, Scancode.Enter, 13'u32),
        (Hand.Escape, Scancode.Escape, 27'u32),
      ]:
        press(hand)
        for (kind, is_down) in {EventKind.KeyDown: true, EventKind.KeyUp: false}:
          let pressed = window.await(kind)
          check pressed.isSome and pressed.get.key.scancode.toScancode == code
          check pressed.isSome and pressed.get.key.keycode == printed
          check pressed.isSome and pressed.get.key.is_down == is_down


    test "each key that a keyboard writes with has a name, in any country":
      # Numbers are those of USB: 50 names one that no system tells apart from `Backslash`.
      var count = 0
      for keys in [4'u32..49'u32, 51'u32..101'u32, 103'u32..115'u32, 133'u32..133'u32,
          135'u32..139'u32, 144'u32..148'u32, 224'u32..231'u32]:
        for number in keys:
          check number.toScancode != Scancode.Unknown
          inc count
      check count == Scancode.items.toSeq.len - 1  # So test names each key that module lists.


    test "each key has the name that a page gets for it, and one that is not known has none":
      var
        codes = newSeq[string](512)  # Numbers past last key stand for keys that nobody lists.
        count = 0
      for pair in CODES_PAGE.splitWhitespace:
        let (number, name) = (pair.split('=')[0].parseInt, pair.split('=')[1])
        codes[number] = name
        inc count
      check count == Scancode.items.toSeq.len - 1
      for number, name in codes: check uint32(number).toScancode.toCode == name


    test "characters come as the layout of the person composes them":
      let window = openShown()
      check startTextInput(window.handle)
      press(Hand.A)
      let typed = window.await(EventKind.TextInput)
      check typed.isSome and $typed.get.text.text == "a"


    test "a text that a script posts stands until it is taken, though the script let it go":
      let window = open()
      proc postText(window: Window, count: int) =
        ## Post text that ends with this routine.
        var text = "text "
        text.add $count
        var event: Event
        event.text = TextInputEvent(text: cstring(text))
        event.kind = uint32(EventKind.TextInput)
        window.postEvent(event)
      var others: seq[string]
      proc takeRoom() =
        ## Take each room that texts let go, so one that is gone reads as other one.
        for _ in 1..40: others.add "junk " & $others.len
      for round in 1..3:  # Second and third text of each round stand while first is taken.
        for count in 1..3: window.postText(10 * round + count)
        takeRoom()
        for count in 1..3:
          let text = window.await(EventKind.TextInput)
          takeRoom()
          check text.isSome and $text.get.text.text == "text " & $(10 * round + count)


    test "texts that a script posted are given back as later ones are taken":
      let (window, held_before) = (open(), getOccupiedMem())
      for _ in 1..200:  # That is 20 MB, if each one stayed.
        var event: Event
        event.text = TextInputEvent(text: cstring(repeat("a", 100_000)))
        event.kind = uint32(EventKind.TextInput)
        window.postEvent(event)
        check window.await(EventKind.TextInput).isSome
      check getOccupiedMem() - held_before < 1_000_000


    test "an act that a script posts comes back as it was posted, and names the window":
      let
        window = open()
        id = window.handle.windowId
      var event: Event
      check $getHint(HINT_TOUCH_MOUSE) == "0"  # So finger and pen come once, as themselves.
      check $getHint(HINT_PEN_MOUSE) == "0"
      for (x, is_waiting) in [(0.0'f32, false), (12.5'f32, true), (639.0'f32, false)]:
        event.motion = MouseMotionEvent(x: x, y: x / 2, xrel: -x, yrel: 3)
        event.kind = uint32(EventKind.MouseMotion)
        let motion = window.back(event, is_waiting).motion
        check motion.window_id == id
        for (got, posted) in {motion.x: x, motion.y: x / 2, motion.xrel: -x, motion.yrel: 3'f32}:
          check abs(got - posted) < 0.001
        for kind in [EventKind.MouseButtonDown, EventKind.MouseButtonUp]:
          event.button = MouseButtonEvent(button: uint8(MouseButton.Right), x: x, y: 7)
          event.kind = uint32(kind)
          let button = window.back(event, is_waiting).button
          check button.window_id == id and button.button.toMouseButton == MouseButton.Right
          check abs(button.x - x) < 0.001 and abs(button.y - 7) < 0.001
        event.wheel = MouseWheelEvent(y: -2, mouse_x: x, mouse_y: 9)
        event.kind = uint32(EventKind.MouseWheel)
        let wheel = window.back(event, is_waiting).wheel
        check wheel.window_id == id and wheel.y == -2
        check abs(wheel.mouse_x - x) < 0.001 and abs(wheel.mouse_y - 9) < 0.001
      for kind in [EventKind.FingerDown, EventKind.FingerMotion, EventKind.FingerUp,
          EventKind.FingerCanceled]:
        # Finger stands at share of window, so it is same at any scale.
        event.finger = FingerEvent(finger_id: 7, x: 0.25, y: 0.75)
        event.kind = uint32(kind)
        let finger = window.back(event).finger
        check (finger.x, finger.y, finger.finger_id) == (0.25'f32, 0.75'f32, 7'u64)
        check finger.window_id == id
      for kind in [EventKind.KeyDown, EventKind.KeyUp]:
        event.key = KeyboardEvent(scancode: uint32(ord(Scancode.F5)), modifiers: MODIFIER_SHIFT)
        event.kind = uint32(kind)
        let key = window.back(event).key
        check key.window_id == id and key.scancode.toScancode == Scancode.F5
        check key.modifiers == MODIFIER_SHIFT
      event.text = TextInputEvent(text: "∧")
      event.kind = uint32(EventKind.TextInput)
      let text = window.back(event).text
      check text.window_id == id and $text.text == "∧"


    when not defined(windows):
      test "a window on a screen of another scale keeps its size of layout and its middle":
        var window = openShown()
        for size in [SIZE, (641, 403), (333, 217)]:  # Odd ones drift where scale grows alone.
          window.resize size
          let middle_before = window.frame.middle
          for told in [2.0, 1.25, 1.0, 1.5]:
            SCALE_TOLD = told
            let is_new = told != window.scale
            check window.followScale == is_new
            check window.scale == told and WINDOW_STANDING.scale == told  # Pane asks latter.
            check window.sizeLaid == size
            check window.sizeDrawn == size.sizeScaled(told)
            check abs(window.frame.middle.x - middle_before.x) <= 1
            check abs(window.frame.middle.y - middle_before.y) <= 1
            check not window.followScale  # Second read finds nothing new.
        SCALE_TOLD = 0


      test "a scale that a person sets while the program runs reaches the window":
        # Desktop tells its settings through `xsettingsd`, whose file holds dots to inch by 1024.
        func settings(scale: float): string = &"Xft/DPI {int(scale * 96 * 1024)}\n"
          ## Say scale in form of that file.
        let path = genTempPath("glazier_", ".conf")
        writeFile(path, settings(1.25))
        let desktop = startProcess(
          "xsettingsd", args = ["-c", path], options = {poStdErrToStdOut, poUsePath}
        )
        defer:
          desktop.terminate
          discard desktop.waitForExit
          desktop.close
          removeFile(path)
          discard overrideHint(HINT_SCALE, cstring($SCALE), PRIORITY_OVERRIDE)
        discard overrideHint(HINT_SCALE, "", PRIORITY_OVERRIDE)  # Else it holds `SCALE`.

        # Open window once daemon stands, as on desktop, then set each scale and see it come.
        #   SDL3 hears these settings as they change, and not at its start (PROVENANCE.md, Window).
        for line in desktop.lines:
          if "Took ownership" in line: break
        var window = open()
        for told in [2.0, 1.5]:
          writeFile(path, settings(told))
          discard kill(Pid(desktop.processID), SIGHUP)
          var
            event: Event
            rounds = 0
          while window.scale != told and rounds < ROUNDS_MOST:
            if not window.awaitEvent(event, MILLISECONDS_ROUND): inc rounds
            window.followScale
          check window.scale == told
          check window.sizeLaid == SIZE


      test "a window that fills its screen keeps the size of the system at another scale":
        for flags in [WINDOW_FULLSCREEN, WINDOW_MAXIMIZED]:
          var window = openShown()
          let drawn = window.sizeDrawn
          (SCALE_TOLD, FLAGS_TOLD) = ((if SCALE == 2: 1'f32 else: 2'f32), flags)
          check window.followScale
          check window.sizeDrawn == drawn
          check window.sizeLaid == drawn.sizeLaid(window.scale)
          (SCALE_TOLD, FLAGS_TOLD) = (0'f32, 0'u64)


      test "where the system counts in points, a place in the window is one of layout already":
        (SCALE_TOLD, DENSITY_TOLD) = (2'f32, 2'f32)
        let window = open()
        check window.sizeLaid == SIZE and window.sizeDrawn == (1280, 800)
        var width, height: cint
        window.handle.getWindowSize(addr width, addr height)
        check (width, height) == (640'i32, 400'i32)
        var event, taken: Event
        event.motion.x = 100
        event.kind = uint32(EventKind.MouseMotion)
        window.postEvent(event)
        while pollEvent(addr taken) and taken.kind.toEventKind != EventKind.MouseMotion: discard
        check taken.motion.x == 100  # Read off queue of SDL3 itself, which counts in points.
        (SCALE_TOLD, DENSITY_TOLD) = (0'f32, 1'f32)


      test "a scale that the system cannot tell leaves the last one":
        var window = open()
        SCALE_TOLD = -1
        check not window.followScale
        check window.scale == SCALE and window.sizeLaid == SIZE
        SCALE_TOLD = 0


hold()
