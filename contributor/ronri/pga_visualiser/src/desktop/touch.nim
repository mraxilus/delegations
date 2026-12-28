## Carry finger over sheets of window: tap presses, drag scrolls, and let go runs on.
##
## Browser gives page all three, and Dear ImGui knows mouse alone, so window does them here.
##   Finger that moved past `PIXELS_SLOP` presses nothing, wherever it lifts, as in browser.
##   Tap reaches Dear ImGui once finger lifts, so drag that starts on button or field is no press.
##     Cost: control under finger that rests shows no press until finger lifts.
## One finger alone is followed, as one alone scrolls page; others over sheets do nothing.
## Part that scrolls is taken where finger lands, and stays its own until it lifts.
## Rules of fingers on 3D view are `fingers.nim`'s, which both front-ends share.
##   This is no part of it: page leaves its sheets to browser.
## Desktop-only; unreachable from browser build.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../pga_visualiser/picking
import ./gui



#[ Touch Configuration ]#

const  #  Fix how far finger moves before it scrolls, and how scrolled part runs on.
  PIXELS_SLOP = 15.0
    ## Take finger that moved further than this for drag, and leave this much out of its scroll.
    ##   Chromium's own on desk: `--drive-alike` walks same drag on both.
  RATE_RUN = 3.7  ## Take this share of its speed from run each second, as Chromium does (recalled).
  SPEED_RUN_LEAST = 20.0  ## Stop run below this many pixels in second.
  SECONDS_SPEED = 0.05
    ## Read speed of finger over about this long.
    ##   Finger that stops before it lifts leaves nothing to run on.



#[ Finger On Sheets ]#

type
  SheetTouch* = object  ## Define finger that stands on sheet, and run of what it scrolled.
    finger: Option[int]  ## Name finger followed, from landing to lift.
    landed, last: ScreenPosition  ## Record where it landed, and where it is.
    has_moved: bool  ## Tell whether it left `PIXELS_SLOP`, and so stopped being tap.
    is_scrolling: bool  ## Tell whether part that scrolls stands under where it landed.
    is_stopping: bool  ## Tell whether it landed on part that still ran, which it stops alone.
    moved: float  ## Hold its pixels down since last frame.
    speed: float  ## Measure pixels in second, down, of finger or of run after it.


proc land*(touch: var SheetTouch, id: int, place: ScreenPosition) =
  ## Take finger that came down on sheet, unless one stands on it already.
  if touch.finger.isSome: return
  touch = SheetTouch(
    finger: some(id), landed: place, last: place, is_stopping: abs(touch.speed) > 0.0,
    is_scrolling: gui.scrollGrab(cfloat(place.x), cfloat(place.y)),
  )


proc move*(touch: var SheetTouch, id: int, place: ScreenPosition) =
  ## Follow that finger; `settle` scrolls by what it moved, once in frame.
  if touch.finger != some(id): return
  if touch.has_moved: touch.moved += place.y - touch.last.y
  else:
    let distance = hypot(place.x - touch.landed.x, place.y - touch.landed.y)
    if distance > PIXELS_SLOP:
      # Leave slop out, so part does not jump by it as it begins to follow.
      touch.has_moved = true
      touch.moved += (place.y - touch.landed.y) * (1.0 - PIXELS_SLOP / distance)
  touch.last = place


proc lift*(touch: var SheetTouch, id: int, is_cancelled = false) =
  ## Take that finger away: press where it stood still, and let part run on where it dragged.
  if touch.finger != some(id): return
  touch.finger = none(int)
  if touch.has_moved and not is_cancelled: return
  touch.speed = 0.0
  if not (touch.has_moved or touch.is_stopping or is_cancelled):
    gui.tap(cfloat(touch.landed.x), cfloat(touch.landed.y))


proc settle*(touch: var SheetTouch, seconds: float) =
  ## Scroll by what finger moved since last frame, or by run after it; once in each frame.
  if not touch.is_scrolling or seconds <= 0.0: return
  if touch.finger.isSome:
    # Blend speed over few frames, since one event alone reads anything.
    let share = 1.0 - exp(-seconds / SECONDS_SPEED)
    touch.speed += share * (touch.moved / seconds - touch.speed)
    if touch.moved != 0.0: discard gui.scrollBy(cfloat(touch.moved))
    touch.moved = 0.0
    return

  # Run on by what is left, and stop at either end of part.
  if touch.moved != 0.0:
    discard gui.scrollBy(cfloat(touch.moved))
    touch.moved = 0.0
  elif abs(touch.speed) < SPEED_RUN_LEAST or not gui.scrollBy(cfloat(touch.speed * seconds)):
    touch.speed = 0.0
  touch.speed *= exp(-RATE_RUN * seconds)
