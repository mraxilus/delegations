## Act on window as person does, move its time by hand, and read what it shows.
##   Each act goes on queue of system, from which program takes acts of person too (IX.5).
##     Suite alone moves time of picture, so no verdict depends on speed of machine (IX.12).
##   Checks stand in modules of their own beside this one, and share these acts.
##
##   Picture of window is held to that of other studio, which suite draws with same acts.
##     Program holds both against each other itself, as in its own trial (`trial_window.nim`).

{.experimental: "strictFuncs".}

import glazier/[textures, windows]
import glazier/opengl as gl
import glazier/sdl3 except Event

import ../../app/window as program {.all.}
import ../../app/[picks, trial_window]
import ../../src/works

export picks, textures, windows, works
export trial_window.ALIKE
export program.PICKED, program.SEEN
export sdl3.MODIFIER_ALT, sdl3.MODIFIER_COMMAND, sdl3.MODIFIER_CONTROL, sdl3.MODIFIER_SHIFT


{.passL: "-lGL".}  # Suite calls one entry of OpenGL itself (`colour`).

const SECONDS* = 1 / 64  ## Move picture by this in each frame, which binary holds whole.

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


proc colour*(bench: Bench, is_let: bool) =
  ## Let card write colours into frame, or keep it from that, as card that fails does.
  proc colorMask(is_red, is_green, is_blue, is_alpha: bool)
    {.header: "<SDL3/SDL_opengl.h>", importc: "glColorMask", sideEffect.}
    ## Say which lights card writes; glazier leaves this call out.
  colorMask(is_let, is_let, is_let, is_let)


proc hide*(bench: Bench) =
  ## Take window from screen, as person does who minimises it; `show` of glazier brings it back.
  ##   No window manager runs beside suite, and only one of those minimises window.
  proc hideWindow(window: HandleWindow): bool
    {.discardable, header: "<SDL3/SDL.h>", importc: "SDL_HideWindow", sideEffect.}
    ## Hide window; glazier leaves this call out.
  bench.window.handle.hideWindow


proc loseFocus*(bench: Bench) = bench.window.postEvent(initEvent(EventKind.WindowFocusLost))
  ## Give keyboard to other window, which then hears of each key that person lets go.


proc closeAfter*(milliseconds: int) =
  ## Close window after so long by clock of SDL3, as person does while loop of program runs.
  type Answer = proc (user: pointer; timer, milliseconds: uint32): uint32 {.cdecl.}
    ## Define what SDL3 calls once time is over, from thread of its own.
  proc addTimer(milliseconds: uint32, answer: Answer, user: pointer): uint32
    {.discardable, header: "<SDL3/SDL.h>", importc: "SDL_AddTimer", sideEffect.}
    ## Ask SDL3 to call routine later; glazier leaves this call out.
  proc close(user: pointer; timer, milliseconds: uint32): uint32 {.cdecl.} =
    ## Put end of program on queue, which takes events from any thread; 0 ends timer.
    var event = initEvent(EventKind.Quit)
    discard pushEvent(addr event)
  addTimer(uint32(milliseconds), close, nil)


proc resize*(bench: var Bench; width, height: int) =
  ## Give window other size, as person does at its edge, and draw one frame in it.
  bench.window.resize((width, height))
  bench.step(seconds = 0)



#[ Reading ]#

proc wipe*(bench: Bench) =
  ## Clear frame that stands behind window, so that `isWiped` tells whether program drew again.
  gl.clearColor(1, 0, 1, 1)
  gl.clear(gl.COLOR_BUFFER_BIT)

proc isWiped*(bench: Bench): bool =
  ## Tell whether nobody drew frame since `wipe`, by pixel in middle of window.
  let (width, height) = bench.window.sizeDrawn
  var pixel: uint32
  gl.readPixels(
    int32(width div 2), int32(height div 2), 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, addr pixel)
  pixel == 0xffff00ff'u32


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


proc apart*(bench: Bench, work: WorkDrawn): Apart = bench.window.apart(REFERENCE.sheet(work))
  ## Count where window parts from picture of reference.
  ##   Mesa copies frame to screen, so frame still stands where it was drawn.
  ##     Window of new size loses its first one there, so `resize` draws one before.
