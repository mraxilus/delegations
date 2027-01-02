## Open window of system with OpenGL 3.3 in it, and count everything in it in pixels of layout.
##   Pixel of layout is `px` of page, so program lays out, picks and points as page does.
##     Person sets scale of screen in system, as 150%; browser applies it, and SDL3 only tells it.
##     So each size that window takes, and each event that it gives or takes, passes here.
##   Window keeps its size of layout as it comes to other screen, about its own middle.
##     Browser does so too. Window that fills its screen keeps size that system gave.
##   Window has one owner, and closes as that one lets it go.
##   Fingers and pens come as themselves, since SDL3 would send first one as mouse too.
##   Cost: seven reads of SDL3 for each frame, and few multiplications for each event of mouse
##       where scale is no 1.
##   Cost: one window for each program, since events of all windows come on one queue.
##
##   Page stands in window of its browser, so `openWindow` fails its build there.
##
##   Program calls `openWindow`, then `show`, then `fit`.
##     Each frame calls `followScale`, then `takeEvent` until it gives none, then `present`.
##     Window that stands still calls `awaitEvent` first, in place of drawing same frame again.

{.experimental: "strictFuncs".}

import std/options

import ./[extents, pointers]

export extents.Extent, pointers.PointerShape


when not defined(js):
  import std/[sequtils, strutils]

  import ./[opengl, sdl3]

  export sdl3.Event, sdl3.EventKind, sdl3.MouseButton, sdl3.Scancode, sdl3.toCode,
    sdl3.toEventKind, sdl3.toMouseButton, sdl3.toScancode



  #[ Window ]#

  const  #  Fix what system tells too late, and which picture of it each shape is.
    HEIGHT_TITLE = 32.0
      ## Guess height of title bar in pixels of layout, where system tells none before window shows.
    LUT_CURSOR_BY_SHAPE = block:
      # SDL3 names each picture as style sheet does, in capitals.
      var cursors: array[PointerShape, SystemCursor]
      for shape, cursor in cursors.mpairs:
        cursor = parseEnum[SystemCursor](
          "SDL_SYSTEM_CURSOR_" & ($shape).replace('-', '_').toUpperAscii
        )
      cursors

  type  #  Define window, and what of it others of glazier reach.
    Window* = object  ## Define window of system, which closes as its owner lets it go.
      handle: HandleWindow
      context: HandleContext
      size_least: Extent  ## Hold smallest size that person can give it, in pixels of layout.
      is_scaled: bool  ## Tell whether it follows scale of screen.
      scale: float  ## Hold pixels of screen for each pixel of layout.
      units: float  ## Hold units of SDL3 for each pixel of layout.
      number: int  ## Count windows of program up to this one, so none shares its number.
      cursors: array[PointerShape, HandleCursor]  ## Hold each picture that it asked system for.

    Pace = tuple[is_waiting, has_screen, has_shown: bool, ticks: uint64, count_early: int]
      ## Define what keeps frames apart: wish of program, answer of driver, and whether window was
      ##     ever shown. `ticks` tells when last frame went out, by clock of SDL3.
      ##   `count_early` counts frames in row that came too early for any screen.

    Standing = tuple[number: int, handle: HandleWindow, scale: float, frame: int, pace: Pace]
      ## Define what other modules ask of window that OpenGL draws in; number 0 says none stands.
      ##   `frame` counts those that were shown.

  var  #  Name window whose context is current; global, as context of OpenGL is.
    NUMBER_LAST = 0  ## Hold number of last window that opened.
    WINDOW_STANDING: Standing
      ## Hold window that OpenGL draws in.
      ##   Internal of glazier: `textures.nim` reaches it, so texture knows its own window, and
      ##       `panes.nim`, so pane knows scale, size and frame that it draws for.

  proc `=copy`*(target: var Window, source: Window) {.error.}
    ## Refuse second owner of window; pass it as `var`, or give it away with `move`.


  proc `=destroy`*(window: Window) =
    ## Close window, once its context is gone.
    if not window.context.isNil:
      window.context.glDestroyContext
      if window.number == WINDOW_STANDING.number: WINDOW_STANDING = default(Standing)
    for cursor in window.cursors:
      if not cursor.isNil: cursor.destroyCursor
    if not window.handle.isNil:
      window.handle.destroyWindow
      quitSubSystem(INIT_VIDEO)



  #[ Sizes and Scale ]#

  func handle*(window: Window): HandleWindow = window.handle
    ## Read window as SDL3 knows it, for call that `sdl3.nim` binds and this module leaves out.

  func context*(window: Window): HandleContext = window.context
    ## Read context of OpenGL, for library that draws in it too.

  func scale*(window: Window): float = window.scale
    ## Read pixels of screen for each pixel of layout.


  proc sizeDrawn*(window: Window): Extent =
    ## Read size of window in pixels of screen, i.e. of what is drawn.
    var width, height: cint
    window.handle.getWindowSizeInPixels(addr width, addr height)
    (int(width), int(height))

  proc sizeLaid*(window: Window): Extent = window.sizeDrawn.sizeLaid(window.scale)
    ## Read size of window in pixels of layout, one each way at least.


  proc roomScreen(window: Window): Frame =
    ## Read room that screen under window has for it, clear of frame that system draws around it.
    ##   Width is 0 where system tells no screen.
    var
      room: Rect
      top, left, bottom, right: cint
    if not getDisplayUsableBounds(window.handle.getDisplayForWindow, addr room): return
    window.handle.getWindowBordersSize(addr top, addr left, addr bottom, addr right)
    if top == 0: top = cint(HEIGHT_TITLE * window.units)
    (int(room.x + left), int(room.y + top), int(room.w - left - right), int(room.h - top - bottom))


  proc frame(window: Window): Frame =
    ## Read place and size of window, without frame that system draws around it.
    var x, y, width, height: cint
    window.handle.getWindowPosition(addr x, addr y)
    window.handle.getWindowSize(addr width, addr height)
    (int(x), int(y), int(width), int(height))


  proc stand(window: Window, frame: Frame) =
    ## Ask for window of this size at this place, and wait until system gave both.
    window.handle.setWindowSize(cint(frame.width), cint(frame.height))
    window.handle.setWindowPosition(cint(frame.x), cint(frame.y))
    window.handle.syncWindow


  proc resize*(window: Window, size: Extent) =
    ## Ask for window of this size of layout, and wait until system gave it.
    let scaled = size.sizeScaled(window.units)
    window.handle.setWindowSize(cint(scaled.width), cint(scaled.height))
    window.handle.syncWindow


  proc limit(window: Window, room: Frame) =
    ## Let person size window down to its least size, or to room of screen where that is smaller.
    ##   Window that has to be larger than its screen would hide its own edges.
    let least = window.size_least.sizeScaled(window.units).sizeCut(room)
    window.handle.setWindowMinimumSize(cint(least.width), cint(least.height))


  proc fit*(window: Window, size: Extent) =
    ## Stand window of this size of layout in middle of its screen, cut to room that is there.
    ##   Dense screen can be smaller than window in pixels of layout, as laptop at 150% is.
    ##   Size below least one that window was opened with counts as that one.
    let room = window.roomScreen
    if room.width <= 0: return
    window.limit(room)
    let
      least = window.size_least
      raised = (max(size.width, least.width), max(size.height, least.height))
    window.stand raised.sizeScaled(window.units).standing(room.middle, room)


  proc followScale*(window: var Window): bool {.discardable.} =
    ## Take scale of screen that window stands on, and report whether it changed.
    ##   Call it before each frame: person drags window to other screen, and sets scale anew.
    ##   Window keeps its size of layout then, about its own middle.
    if not window.is_scaled: return false
    let
      scale = float(window.handle.getWindowDisplayScale)
      density = float(window.handle.getWindowPixelDensity)
    if scale <= 0.0 or density <= 0.0: return false  # System cannot tell, as of hidden screen.
    let units = scale / density
    if scale == window.scale and units == window.units: return false

    # Read window before its least size, told in units of SDL3, can move it.
    let (frame, units_prev) = (window.frame, window.units)
    (window.scale, window.units) = (scale, units)
    # Zero is window under way.
    if window.number == WINDOW_STANDING.number: WINDOW_STANDING.scale = scale
    let room = window.roomScreen
    window.limit(room)
    if units != units_prev and room.width > 0 and
        (window.handle.getWindowFlags and (WINDOW_FULLSCREEN or WINDOW_MAXIMIZED)) == 0:
      let size = (frame.width, frame.height).sizeRescaled(units_prev, units)
      window.stand size.standing(frame.middle, room)
    true



  #[ Opening ]#

  proc waitScreen*(window: Window, is_waiting: bool): bool {.discardable.} =
    ## Say whether `present` waits for screen, and report whether driver does so itself.
    ##   Window waits from its opening on, so no frame is torn and none is drawn for nobody.
    ##   Without wait, program draws as fast as it can, as its measure of speed wants.
    ##   Driver in software can have no screen to wait for, and `present` counts time then.
    ##   Window that OpenGL no longer draws in changes nothing, since driver waits for other one.
    if window.number != WINDOW_STANDING.number: return false
    result = glSetSwapInterval(if is_waiting: 1 else: 0)

    template pace: untyped = WINDOW_STANDING.pace
      ## Name what keeps frames apart.

    (pace.is_waiting, pace.has_screen, pace.count_early) = (is_waiting, result, 0)


  const  #  Fix what context of OpenGL has to have.
    ATTRIBUTES = [
      (GL_CONTEXT_MAJOR_VERSION, 3'i32), (GL_CONTEXT_MINOR_VERSION, 3'i32),
      (GL_CONTEXT_PROFILE_MASK, GL_CONTEXT_PROFILE_CORE), (GL_DOUBLEBUFFER, 1'i32),
      (GL_DEPTH_SIZE, 24'i32),
    ]
      ## Ask for core of 3.3, first one whose shaders WebGL2 of page nearly shares.
      ##   Window has depth, so program can draw solid things straight into it.
      ##   It has no samples, since program that smooths edges draws on canvas of its own.

  var REASON = ""
    ## Hold why last window was refused; global and mutable, since no window is there to hold it.

  proc failure*(): string = REASON
    ## Read why `openWindow` gave none last time, in English of SDL3.


  proc refuse(): Option[Window] =
    ## Give no window, and keep reason of it, since end of what stood half open has errors too.
    REASON = $sdl3.getError()


  proc openWindow*(
    title: string, size: Extent, size_least: Extent = (1, 1), is_scaled = true
  ): Option[Window] =
    ## Open window that is hidden still, with OpenGL current in it; none where `failure` says why.
    ##   What answers screen reader has to stand before window shows, so `show` is call of its own.
    ##   Run with no screen to look at never calls it, and reads its picture back.
    ##   Window with `is_scaled = false` has one size on every machine, as film of it needs.
    doAssert size.width >= size_least.width and size.height >= size_least.height,
      "Window must open at its least size or over it; got `" & $size & "` under `" & $size_least &
      "`."
    if not initSubSystem(INIT_VIDEO): return refuse()
    for (attribute, value) in ATTRIBUTES: glSetAttribute(attribute, value)
    for hint in [HINT_TOUCH_MOUSE, HINT_PEN_MOUSE]: setHint(cstring(hint), "0")
    # Person who comes from other program clicks once, as in browser.
    setHint(HINT_CLICK_FOCUS, "1")
    var flags = WINDOW_OPENGL or WINDOW_RESIZABLE or WINDOW_HIDDEN
    if is_scaled: flags = flags or WINDOW_HIGH_PIXEL_DENSITY
    let handle = createWindow(cstring(title), cint(size.width), cint(size.height), flags)
    if handle.isNil:
      result = refuse()
      quitSubSystem(INIT_VIDEO)
      return

    # Give window to its owner now, so each way out of here closes it.
    var window = Window(
      handle: handle, size_least: size_least, is_scaled: is_scaled, scale: 1.0, units: 1.0
    )
    handle.setWindowMinimumSize(cint(size_least.width), cint(size_least.height))
    if window.followScale: window.resize(size)

    # Make context once window has its size, since driver keeps size that it met first.
    window.context = handle.glCreateContext
    if window.context.isNil: return refuse()
    loadEntries()
    inc NUMBER_LAST
    window.number = NUMBER_LAST
    WINDOW_STANDING = (NUMBER_LAST, handle, window.scale, 0, default(Pace))
    window.waitScreen(true)
    some(move window)


  proc show*(window: Window) =
    ## Show window; call `fit` after it, since system frames window as it shows.
    window.handle.showWindow
    if window.number == WINDOW_STANDING.number: WINDOW_STANDING.pace.has_shown = true


  proc rename*(window: Window, title: string) =
    ## Change title of window that stands open.
    window.handle.setWindowTitle cstring(title)


  proc showPointer*(window: var Window, shape: PointerShape) =
    ## Show pointer of this shape while it stands over window, until other one is asked for.
    ##   Call it in each frame, with `shape` of controls: system hears of it only as it changes.
    ##   System has one pointer for all windows of program, so one that it is not over says nothing.
    ##   Shape that system has no picture for shows its arrow.
    if getMouseFocus() != window.handle: return
    if window.cursors[shape].isNil:
      window.cursors[shape] = createSystemCursor(cint(ord(LUT_CURSOR_BY_SHAPE[shape])))
    let cursor = window.cursors[shape]
    setCursor(if cursor.isNil: getDefaultCursor() else: cursor)


  proc isSeen*(window: Window): bool =
    ## Tell whether person can see window, as far as system says so.
    ##   One that is hidden, minimised or covered whole is not.
    ##     Windows and X11 tell nothing of last one, and compositor of Wayland decides itself.
    ##   Answer changes as events are taken, so program that rests calls `awaitEvent`.
    (window.handle.getWindowFlags and (WINDOW_HIDDEN or WINDOW_MINIMIZED or WINDOW_OCCLUDED)) == 0



  #[ Frames ]#

  const  #  Count time of screen.
    NANOSECONDS = 1e9  ## Count them in second.
    RATE_GUESSED = 60.0  ## Guess frames that screen shows in second, where nobody tells.
    RATE_LEAST = 20.0
      ## Take lower rate for none: film has 24, and screens of today show no fewer.
      ##   Windows tells 0 or 1 where driver keeps it to itself, and loop would stand still then.
    SLACK = 1_000_000'u64
      ## Let rest of frame under so many nanoseconds go.
      ##   Pause ends late by part of it, so screen that waits after all would lose frames else.
    SHARE_EARLY = 5'u64
      ## Take frame that came within this part of its time for one that no screen held back.
      ##   Window can stand between screens of 60 and 240, and driver waits for one of them.
    FRAMES_EARLY = 30
      ## Stop to trust driver after so many of those in row.
      ##   Driver that queues frames gives few at once, and then waits.


  proc timeFrame(window: Window): uint64 =
    ## Read how long screen under window shows one frame, in nanoseconds.
    let
      mode = window.handle.getDisplayForWindow.getCurrentDisplayMode
      rate = if mode.isNil: 0.0 else: float(mode.refresh_rate)
    uint64(NANOSECONDS / (if rate >= RATE_LEAST: rate else: RATE_GUESSED))


  proc present*(window: Window) =
    ## Show frame that was drawn, once screen takes it.
    ##   Driver that queues frames can wait in first call that draws next one instead.
    ##     That is recalled, and measured nowhere here, since driver in software waits for none.
    ##   Where no driver waits, this waits for rest of one frame, and so it does where nobody sees
    ##       window that was shown before. Else loop of program takes whole core for nobody.
    ##     Driver can say that it waits, and not do so. Frames that come far too early tell.
    ##     `waitScreen(false)` ends that, and window that was never shown waits for nothing.
    window.handle.glSwapWindow
    if window.number != WINDOW_STANDING.number: return
    inc WINDOW_STANDING.frame

    # Wait by clock where screen does not.
    template pace: untyped = WINDOW_STANDING.pace
      ## Name what keeps frames apart.

    if pace.is_waiting and pace.has_shown:
      let (past, whole) = (getTicks() - pace.ticks, window.timeFrame)
      if pace.has_screen and window.isSeen:
        pace.count_early = if past < whole div SHARE_EARLY: pace.count_early + 1 else: 0
        pace.has_screen = pace.count_early < FRAMES_EARLY
      elif past + SLACK < whole: delay(whole - past)
    pace.ticks = getTicks()



  #[ Events ]#

  func scalePointer(event: var Event, factor: cfloat) =
    ## Carry each place of mouse in event by factor.
    ##   Finger needs nothing, since SDL3 tells it as share of window.
    case event.kind.toEventKind
    of EventKind.MouseMotion:
      event.motion.x *= factor
      event.motion.y *= factor
      event.motion.xrel *= factor
      event.motion.yrel *= factor
    of EventKind.MouseButtonDown, EventKind.MouseButtonUp:
      event.button.x *= factor
      event.button.y *= factor
    of EventKind.MouseWheel:
      event.wheel.mouse_x *= factor
      event.wheel.mouse_y *= factor
    else: discard

  var TEXTS_POSTED: seq[string]
    ## Hold each text that script posted, oldest first; global, as queue of SDL3 is.
    ##   SDL3 keeps texts that it made itself, and of any other one its address alone.
    ##   Cost: nothing for program whose script posts no text.


  proc accept(window: Window, event: var Event) =
    ## Carry event that was taken to pixels of layout, and let go texts that were taken before it.
    ##   Its own text stands until later one is taken, longer than text of person does.
    if window.units != 1.0: event.scalePointer(cfloat(1.0 / window.units))
    if len(TEXTS_POSTED) == 0 or event.kind.toEventKind != EventKind.TextInput: return
    for i in 0..<len(TEXTS_POSTED):
      # Index each text, since loop over texts copies each one, and copy has address of its own.
      if cast[pointer](cstring(TEXTS_POSTED[i])) == cast[pointer](event.text.text):
        TEXTS_POSTED.delete(0..<i)  # Moves later texts, and never their letters.
        return


  proc takeEvent*(window: Window, event: var Event): bool =
    ## Take next event, its places in pixels of layout, and report whether there was one.
    result = pollEvent(addr event)
    if result: window.accept(event)


  proc awaitEvent*(window: Window, event: var Event, milliseconds: int): bool =
    ## Take next event as `takeEvent` does, and wait for it so long at most.
    ##   Answer of `dialogs.nim` ends wait too.
    result = waitEventTimeout(addr event, int32(milliseconds))
    if result: window.accept(event)


  proc postEvent*(window: Window, event: Event) =
    ## Put event, its places in pixels of layout, on queue that `takeEvent` takes from.
    ##   So act of scripted run reaches program by way that act of person does.
    ##   Event names window here, since library that draws controls drops one that names none.
    ##   Text is copied here, so script can let its own go.
    var carried = event
    let id = window.handle.windowId
    case event.kind.toEventKind
    of EventKind.KeyDown, EventKind.KeyUp: carried.key.window_id = id
    of EventKind.TextInput:
      carried.text.window_id = id
      TEXTS_POSTED.add $event.text.text
      carried.text.text = cstring(TEXTS_POSTED[^1])
    of EventKind.MouseMotion: carried.motion.window_id = id
    of EventKind.MouseButtonDown, EventKind.MouseButtonUp: carried.button.window_id = id
    of EventKind.MouseWheel: carried.wheel.window_id = id
    of EventKind.FingerDown, EventKind.FingerUp, EventKind.FingerMotion, EventKind.FingerCanceled:
      carried.finger.window_id = id
    else: discard
    if window.units != 1.0: carried.scalePointer(cfloat(window.units))
    pushEvent(addr carried)
else:
  const REFUSAL = "Page stands in window of its browser; lay out in `px`, and listen to `window`."
    ## Say what page calls in place of this module.

  type Window* = object  ## Define what window is to page, whose browser holds it.

  proc openWindow*(
    title: string, size: Extent, size_least: Extent = (1, 1), is_scaled = true
  ): Option[Window] {.error: REFUSAL.}
    ## Refuse window to page.
