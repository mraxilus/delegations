## Act on window as person does, move its time by hand, and read what it shows.
##   Each act goes on queue of system, from which program takes acts of person too (IX.5).
##     Suite alone moves time of picture, so no verdict depends on speed of machine (IX.12).
##   Checks stand in modules of their own beside this one, and share these acts.
##
##   Picture of window is held to that of other studio, which suite draws with same acts.
##     Window smooths picture between four pixels as it grows or shrinks, and so does suite.

{.experimental: "strictFuncs".}

import std/[math, strformat]

import glazier/[textures, windows]
import glazier/opengl as gl
import glazier/sdl3 except Event

import ../../app/window as program {.all.}
import ../../app/picks
import ../../src/works

export picks, textures, windows, works
export program.PICKED, program.SEEN
export sdl3.MODIFIER_ALT, sdl3.MODIFIER_COMMAND, sdl3.MODIFIER_CONTROL, sdl3.MODIFIER_SHIFT


const  #  Fix frame of suite, and how near its picture window has to come.
  SECONDS* = 1 / 64  ## Move picture by this in each frame, which binary holds whole.
  LIGHT_APART_MOST = 2
    ## Bound how far light of smoothed pixel stands from that of suite, of 255.
    ##   Mesa cuts place between two pixels to 256ths, and rounds twice.

type Bench* = object  ## Define window under test, and picture that it draws.
  window*: Window
  texture*: Texture

var REFERENCE: Studio  ## Hold works that suite draws beside window; too large for stack.



#[ Acts ]#

proc initEvent(kind: EventKind): Event =
  ## Make event of this kind; SDL3 numbers each one.
  Event(kind: uint32(ord(kind)))


proc send(bench: Bench; kind: EventKind; key: Scancode; held: uint16; is_repeated: bool) =
  ## Give key to window, as board that prints its letter does.
  var event: Event
  let name = key.toCode
  event.key.scancode = uint32(ord(key))
  event.key.keycode = (if name.len == 4: uint32(name[3]) + 32 else: 0)  # `KeyA` prints `a`.
  event.key.modifiers = held
  event.key.is_repeated = is_repeated
  event.key.is_down = kind == EventKind.KeyDown
  event.kind = uint32(ord(kind))
  bench.window.postEvent(event)


proc hold*(bench: Bench; key: Scancode; held = 0'u16; is_repeated = false) =
  ## Press key and keep it down.
  bench.send(EventKind.KeyDown, key, held, is_repeated)

proc letGo*(bench: Bench; key: Scancode; held = 0'u16) =
  ## Let key go.
  bench.send(EventKind.KeyUp, key, held, is_repeated = false)


proc press*(bench: Bench; key: Scancode; held = 0'u16) =
  ## Press key and let it go.
  bench.hold(key, held)
  bench.letGo(key, held)


proc turnWheel*(bench: Bench, notches: float) =
  ## Turn wheel, away from person where notches are above zero.
  var event: Event
  event.wheel.y = cfloat(notches)
  event.kind = uint32(ord(EventKind.MouseWheel))
  bench.window.postEvent(event)


proc movePointer*(bench: Bench) =
  ## Move pointer over window, which asks for nothing.
  bench.window.postEvent(initEvent(EventKind.MouseMotion))


proc step*(bench: var Bench, frames = 1, seconds = SECONDS) =
  ## Draw so many frames, first of which takes acts of person.
  for frame in 0..<frames: program.step(bench.window, bench.texture, seconds)



proc await*(bench: Bench, milliseconds: int) =
  ## Wait for event of system, as answer of dialog is one, so long at most.
  var event: Event
  discard bench.window.awaitEvent(event, milliseconds)


proc resize*(bench: var Bench; width, height: int) =
  ## Give window other size, as person does at its edge, and draw one frame in it.
  bench.window.resize((width, height))
  bench.step(seconds = 0)



#[ Reading ]#

proc pixels*(bench: Bench): seq[uint32] =
  ## Read frame that window drew last, first row at top, each pixel with red in its lowest byte.
  ##   Mesa copies frame to screen, so frame still stands where it was drawn.
  ##     Window of new size loses its first one there, so `resize` draws one before.
  let (width, height) = bench.window.sizeDrawn
  var rows = newSeq[uint32](width * height)
  gl.readPixels(0, 0, int32(width), int32(height), gl.RGBA, gl.UNSIGNED_BYTE, addr rows[0])
  for row in countdown(height - 1, 0): result.add rows[row*width..<(row+1)*width]


proc title*(bench: Bench): string =
  ## Read title that system shows.
  proc titleOf(window: HandleWindow): cstring
    {.header: "<SDL3/SDL.h>", importc: "SDL_GetWindowTitle", sideEffect.}
    ## Ask SDL3 for title of window.
  $bench.window.handle.titleOf


proc drawReference*(work: WorkDrawn, frames: openArray[float], turn = 0.0) =
  ## Draw picture beside window from its opening, by seconds of each frame, and turn it at end.
  REFERENCE.restart(work)
  for seconds in frames: REFERENCE.draw(work, seconds, [], {}, is_census_open = false)
  REFERENCE.draw(work, 0, [turn], {}, is_census_open = false)


func smoothed(pixels: Pixels; x, y: int; side: int): array[3, float] =
  ## Give three lights of pixel of square with so many pixels to side, between four of picture.
  let
    (across, down) = ((float(x) + 0.5) * SIDE / float(side) - 0.5, (float(y) + 0.5) * SIDE /
      float(side) - 0.5)
    (column, row) = (int(floor(across)), int(floor(down)))
    (share_across, share_down) = (across - float(column), down - float(row))
  for (at, step_across, step_down, share) in [
    (0, 0, 0, (1 - share_across) * (1 - share_down)), (1, 1, 0, share_across * (1 - share_down)),
    (2, 0, 1, (1 - share_across) * share_down), (3, 1, 1, share_across * share_down),
  ]:
    let pixel = pixels[clamp(row + step_down, 0, SIDE - 1) * SIDE +
      clamp(column + step_across, 0, SIDE - 1)]
    for light in 0..2: result[light] += share * float(pixel shr (8 * light) and 0xff)


proc apart*(bench: Bench, work: WorkDrawn): string =
  ## Say where window parts from picture of reference in its largest square, or ground around it.
  ##   Empty where both are alike. Square ends on whole pixels of screen, by rule of glazier.
  template sheet: untyped = REFERENCE.sheet(work)
  let
    (width, height) = bench.window.sizeDrawn
    shown = bench.pixels
    side = min(width, height)
    (left, top) = ((width - side) div 2, (height - side) div 2)
  var apart, outside = 0
  for i, pixel in shown:
    let (x, y) = (i mod width - left, i div width - top)
    if x in 0..<side and y in 0..<side:
      let lights = sheet.pixels.smoothed(x, y, side)
      for light in 0..2:
        if abs(float(pixel shr (8 * light) and 0xff) - lights[light]) <= LIGHT_APART_MOST: continue
        inc apart
        break
    elif x notin -1..side or y notin -1..side:  # Edge of odd window falls between two pixels.
      if pixel != sheet.palette[0]: inc outside
  if apart > 0: result.add &"{apart} of {side * side} pixels are others. "
  if outside > 0: result.add &"{outside} pixels beside square are no ground. "
