## Carry sizes and places between pixels of layout and pixels of screen.
##
## Person sets scale of screen in system, as 150% on small and dense one.
##   Page lays itself out in pixels of layout, and its browser draws each as 1.5 of screen.
##   Window does same: everything above this module is laid out, picked and pointed at in
##     pixels of layout, and drawn in those that screen has.
## SDL tells sizes and places in units of its own: pixels of screen on Windows and X11.
##   So each size that window takes, and each event that it reads or posts, passes here.
##   Fingers need nothing, since SDL tells them as shares of window.
## Scale itself is held by `look`, which rounds by it as browsers do. `extent` holds arithmetic.
##   Cost: one compare for each event at scale 1, and few multiplications at another.
## Desktop-only; unreachable from browser build.

{.experimental: "strictFuncs".}

import ../pga_visualiser/look

import ./[extent, sdl3]



#[ Scale ]#

const HEIGHT_TITLE = 32.0
  ## Guess height of title bar, where system does not tell frame of window before it shows.

var UNITS_PIXEL = 1.0
  ## Hold units that SDL counts in for each pixel of layout; `followScale` alone writes it.
  ##   Mutable, since window can be dragged to another screen.


proc roomScreen(window: Window): Frame =
  ## Read room that screen under window has for it, clear of its own frame; none where none is told.
  var
    room: Rect
    top, left, bottom, right: cint
  if not getDisplayUsableBounds(window.getDisplayForWindow, addr room): return
  window.getWindowBordersSize(addr top, addr left, addr bottom, addr right)
  if top == 0: top = cint(HEIGHT_TITLE * UNITS_PIXEL)
  (int(room.x + left), int(room.y + top), int(room.w - left - right), int(room.h - top - bottom))


proc stand(window: Window, frame: Frame) =
  ## Ask for window of this size at this place, and wait until system gave both.
  window.setWindowSize(cint(frame.width), cint(frame.height))
  window.setWindowPosition(cint(frame.x), cint(frame.y))
  window.syncWindow


proc frame(window: Window): Frame =
  ## Read place and size of window, without frame that system puts around it.
  var x, y, width, height: cint
  window.getWindowPosition(addr x, addr y)
  window.getWindowSize(addr width, addr height)
  (int(x), int(y), int(width), int(height))


proc followScale*(window: Window; width_least, height_least: int): bool {.discardable.} =
  ## Take scale of screen that window stands on, reporting whether it changed.
  ##   Asked each frame: window can be dragged to another screen, and person can set scale.
  ##   Window keeps its size of layout then, about its own middle, as browser's does.
  ##     System sizes window that fills its screen, so that one is left alone.
  let (scale, density) =
    (float(window.getWindowDisplayScale), float(window.getWindowPixelDensity))
  if scale <= 0.0 or density <= 0.0: return false  # System cannot tell, as of hidden screen.
  let units = scale / density
  if scale == scaleScreen() and units == UNITS_PIXEL: return false
  # Read window before its least size, told in units of SDL, can move it.
  let (frame, factor) = (window.frame, units / UNITS_PIXEL)
  setScaleScreen(scale)
  UNITS_PIXEL = units
  let least = (width_least, height_least).sizeScaled(units)
  window.setWindowMinimumSize(cint(least.width), cint(least.height))
  let room = window.roomScreen
  if factor != 1.0 and room.width > 0 and
      (window.getWindowFlags and (WINDOW_FULLSCREEN or WINDOW_MAXIMIZED)) == 0:
    window.stand((frame.width, frame.height).sizeScaled(factor).standing(frame.middle, room))
  true


proc sizeWindow*(window: Window; width, height: int) =
  ## Ask for window of this size of layout, and wait until system gave it.
  let size = (width, height).sizeScaled(UNITS_PIXEL)
  window.setWindowSize(cint(size.width), cint(size.height))
  window.syncWindow


proc fitScreen*(window: Window; width, height: int) =
  ## Ask for window of this size of layout, or what its screen has room for, in middle of it.
  ##   Dense screen can be smaller than window in pixels of layout, as laptop at 150% is.
  let room = window.roomScreen
  if room.width > 0:
    window.stand((width, height).sizeScaled(UNITS_PIXEL).standing(room.middle, room))


proc placeOnScreen*(window: Window; x, y: float): tuple[x, y: int] =
  ## Find pixel of screen under place of layout in window, for mouse of system to go to.
  let frame = window.frame
  (frame.x + int(x * UNITS_PIXEL), frame.y + int(y * UNITS_PIXEL))


proc sizeDrawn*(window: Window): Extent =
  ## Read size of window in pixels of screen.
  var width, height: cint
  window.getWindowSizeInPixels(addr width, addr height)
  (int(width), int(height))



#[ Events ]#

proc scalePointer(event: var Event; factor: cfloat) =
  ## Carry each place of mouse in event by factor.
  if event.kind == uint32(EventKind.MouseMotion):
    event.motion.x *= factor
    event.motion.y *= factor
    event.motion.xrel *= factor
    event.motion.yrel *= factor
  elif event.kind in [uint32(EventKind.MouseButtonDown), uint32(EventKind.MouseButtonUp)]:
    event.button.x *= factor
    event.button.y *= factor
  elif event.kind == uint32(EventKind.MouseWheel):
    event.wheel.mouse_x *= factor
    event.wheel.mouse_y *= factor


proc takeEvent*(event: var Event): bool =
  ## Take next queued event, its places in pixels of layout, reporting whether there was one.
  result = pollEvent(addr event)
  if result and UNITS_PIXEL != 1.0: event.scalePointer(cfloat(1.0 / UNITS_PIXEL))


proc postEvent*(event: Event) =
  ## Put event, its places in pixels of layout, on same queue that `takeEvent` drains.
  ##   Scripted gesture then reaches application through identical path real one does.
  var carried = event
  if UNITS_PIXEL != 1.0: carried.scalePointer(cfloat(UNITS_PIXEL))
  pushEvent(addr carried)
