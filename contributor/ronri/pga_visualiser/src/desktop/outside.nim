## Move mouse of Windows, press its button and turn its wheel, as hand of person does.
##
## Windows takes each act by `SendInput`, as it takes those of real mouse, and gives it to window
##     under pointer. So `--drive-outside` holds path of system too: scripts that post to queue of
##     SDL start behind it.
##   Cost: pointer of whole machine moves, so nobody can work on it beside such run.
##   Cost: button stays down where run is killed while it holds it, until next click of person.
##   Cost: on Windows alone. X11 takes same acts through `XTest`, which this build does not link.
##
## Names beside those of `winuser.h`:
##
##   | Name here              | Name there                                          |
##   |------------------------|-----------------------------------------------------|
##   | `Act`                  | `INPUT`, whose kind is `INPUT_MOUSE`                |
##   | `Mouse`                | `MOUSEINPUT`                                        |
##   | `MOVED`, `PLACED`      | `MOUSEEVENTF_MOVE`, `MOUSEEVENTF_ABSOLUTE`          |
##   | `PRESSED`              | `MOUSEEVENTF_LEFTDOWN`, `MOUSEEVENTF_RIGHTDOWN`     |
##   | `RELEASED`             | `MOUSEEVENTF_LEFTUP`, `MOUSEEVENTF_RIGHTUP`         |
##   | `TURNED`               | `MOUSEEVENTF_WHEEL`                                 |
##   | `UNITS_NOTCH`          | `WHEEL_DELTA`                                       |

{.experimental: "strictFuncs".}

when defined(windows): import glazier/[sdl3, windows]


const SHARES_SCREEN* = 65_536  ## Count parts that Windows cuts each side of screen into.

func toShare*(pixel, extent: int): int =
  ## Name middle of pixel in parts of side that is `extent` pixels long, as `SendInput` asks.
  ##   Windows cuts part back to pixel that holds it, so edge of pixel could fall to one before.
  (2 * pixel + 1) * (SHARES_SCREEN div 2) div extent


when defined(windows):
  const  #  Fix flags, unit and indices that Windows gives to acts of mouse.
    MOVED = 0x0001'u32
    PRESSED: array[bool, uint32] = [0x0002, 0x0008]  # By whether person swapped both buttons.
    RELEASED: array[bool, uint32] = [0x0004, 0x0010]
    TURNED = 0x0800'u32
    PLACED = 0x8000'u32
    UNITS_NOTCH = 120
    METRIC_WIDTH = 0'i32  # `SM_CXSCREEN`.
    METRIC_HEIGHT = 1'i32  # `SM_CYSCREEN`.
    METRIC_SWAPPED = 23'i32  # `SM_SWAPBUTTON`.

  type
    Mouse = object  ## Define what mouse did, field by field as Windows lays it out.
      x, y: int32
      turn: int32
      flags: uint32
      milliseconds: uint32  ## Say when; 0 lets Windows say it.
      extra: uint

    Act = object  ## Define one act of device; kind 0 is mouse.
      kind: uint32
      mouse: Mouse

  static: doAssert sizeof(Act) == 40, "Act must fill 40 bytes, as `INPUT` of 64-bit Windows does."

  proc sendInput(count: uint32; acts: ptr Act; bytes: int32): uint32
    {.dynlib: "user32", importc: "SendInput", sideEffect, stdcall.}
    ## Give acts to Windows, and read how many it took.

  proc getSystemMetrics(index: int32): int32
    {.dynlib: "user32", importc: "GetSystemMetrics", sideEffect, stdcall.}
    ## Read one size of system in pixels, or one setting of it.


  proc send(mouse: Mouse) =
    ## Give one act to Windows.
    ##   Count below one says that it took none. Program of higher rank can still keep act from
    ##     window and count says nothing of it, so then verdict of run does.
    var act = Act(mouse: mouse)
    let count = sendInput(1, addr act, int32(sizeof(Act)))
    doAssert count == 1, "Windows must take act of mouse; got `" & $count & "` taken."


  proc setWindowAlwaysOnTop(window: HandleWindow; is_on_top: bool): bool
    {.discardable, header: "<SDL3/SDL.h>", importc: "SDL_SetWindowAlwaysOnTop", sideEffect.}
    ## Keep window over those of other programs; `glazier` binds no such call, as no program asks.


  proc stayOnTop*(window: Window) = window.handle.setWindowAlwaysOnTop(true)
    ## Keep window over each other one, so that mouse reaches it.


  proc movePointer*(window: Window; x, y: float) =
    ## Move pointer to place of layout in window, which stands on first screen.
    var left, top: cint
    window.handle.getWindowPosition(addr left, addr top)
    let
      units = float(window.handle.getWindowDisplayScale / window.handle.getWindowPixelDensity)
      (x, y) = (int(left) + int(x * units), int(top) + int(y * units))
    send Mouse(
      x: int32(x.toShare(getSystemMetrics(METRIC_WIDTH))),
      y: int32(y.toShare(getSystemMetrics(METRIC_HEIGHT))),
      flags: MOVED or PLACED,
    )


  proc isSwapped(): bool = getSystemMetrics(METRIC_SWAPPED) != 0
    ## Tell whether person swapped both buttons, which Windows does after it takes act.


  proc pressButton*() = send Mouse(flags: PRESSED[isSwapped()])
    ## Press button that acts.


  proc releaseButton*() = send Mouse(flags: RELEASED[isSwapped()])
    ## Let it go, which does nothing where it is up.


  proc turnWheel*(notches: int) = send Mouse(turn: int32(notches * UNITS_NOTCH), flags: TURNED)
    ## Turn wheel, away from person where `notches` is above zero.
