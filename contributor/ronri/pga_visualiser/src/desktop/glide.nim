## Move part that scrolls to where wheel or key sent it, gliding as browser does with page.
##
## Browser gives page this, and Dear ImGui jumps, so window does it here.
##   Law is that of `cc/animation/scroll_offset_animation_curve.cc` of Chromium 161:
##
##   | Name here            | Chromium's name                                   |
##   |----------------------|---------------------------------------------------|
##   | `Mover.Wheel`        | `DurationBehavior::kInverseDelta`                 |
##   | `Mover.Key`          | `DurationBehavior::kConstant`                     |
##   | `secondsFor`         | `ScrollOffsetAnimationCurve::SegmentDuration`     |
##   | `step` of new aim    | `ScrollOffsetAnimationCurve::UpdateTarget`        |
##   | `slope`              | first slope of `EaseInOutWithInitialSlope`        |
##   | `pixelsTurn`         | `scroll_delta` of `WebMouseWheelEventBuilder`     |
##
##   Tests hold it to frames that this browser drew under real wheel, on 2026-12-28.
## Next turn of wheel, while part still glides, keeps its speed and moves its aim.
##   So steady wheel scrolls evenly, and no turn stops part first.
## One part glides at once, since pointer and keyboard each stand on one.
##   Cost: part that is left while it glides lands at its aim, where browser lets it glide on.
##
## Pure, so tests hold it with no window; `controls.nim` holds glide and hands it to shim.

{.experimental: "strictFuncs".}

import std/[math, options]



#[ Types and Constants ]#

const  #  Fix how far one turn of wheel by one notch goes, as in browser of same system.
  PIXELS_TURN* = 120.0
    ## Move part this far for it on Linux.
    ##   Chromium 161 gave page so many pixels for real wheel there, 2026-12-28.
  PIXELS_LINE = 100.0 / 3.0
    ## Take so many pixels for each line that person told Windows to scroll for it.
    ##   Read in `web_input_event_builders_win.cc` of Chromium 161 on 2026-12-31, and never run.
  LINES_PAGE* = int(high(uint32))  ## Stand for whole page, as `WHEEL_PAGESCROLL` of Windows does.
  SHARE_PAGE = 0.875
    ## Move part by this share of its height for page.
    ##   Page keys take it too, in `scrollFocused` of shim; change both together.

const  #  Fix curve that every glide follows, and how long it takes.
  EASE_BY = 0.42
    ## Leave each end of glide along curve for this share of its time.
    ##   Style sheet's `ease-in-out`, whose far control stands at one less this share.
  STEPS_SOLVE = 8
    ## Repeat Newton's step this often.
    ##   Time never rises slower than 0.87 along curve, so each step doubles digits.
  SECONDS_WHEEL_LONG* = 12.0 / 60.0
    ## Take this long over turn of wheel that moves little, which is longest that any glide takes.
  SECONDS_WHEEL_SHORT* = 6.0 / 60.0  ## Take this long over turn of wheel that moves much.
  PIXELS_WHEEL_LITTLE = 120.0  ## Take way of up to so many pixels as little.
  PIXELS_WHEEL_MUCH = 480.0  ## Take way of so many pixels or more as much.
  SECONDS_KEY* = 9.0 / 60.0  ## Take this long over key, however far it moves.
  STRETCH_SPEED = 2.5
    ## Allow glide this many times what way left would take at speed that it has.
    ##   Glide that is fast and nearly there would swing past its end otherwise.
  SLOPE_MOST = 1000.0  ## Bound slope that glide sets out at, either way.
  SPEED_LEAST = 0.01  ## Take slower part as one that stands, in pixels in second.
  PIXELS_LEAST = 0.01  ## Take part that is nearer than this as there.

const  #  Fix how long one run of wheel stays with panel, from `mouse_wheel_phase_handler.h`.
  SECONDS_RUN = 0.5  ## End run once wheel has rested so long.
  PIXELS_RUN = 10.0  ## End it once pointer stands so far from where run began.

type
  Mover* {.pure.} = enum  ## Define what sends part on, which sets how long it glides.
    Wheel, Key,

  Glide* = object  ## Define one glide, from where part was to where it goes, in pixels from top.
    top_from, top_to: float
    slope: float  ## Hold slope of curve where it sets out, which speed of last glide sets.
    seconds: float  ## Count time since it set out.
    seconds_whole: float  ## Hold time that it takes; zero where part rests.
    aim: float  ## Hold where it was asked to go since last frame.
    mover: Mover
    is_asked: bool

  TurnRun* = object  ## Define one run of wheel: turns that follow each other, at one place.
    now: float  ## Hold moment of its last turn.
    x, y: float  ## Hold where pointer stood as it began.
    modifiers: int
    is_panel: bool  ## Tell whether panel took it, and not field of number.



#[ Turn of Wheel ]#

func pixelsTurn*(lines: Option[int]; height: float): float =
  ## Say how far one notch moves part of this height, where system says lines for it or not.
  if lines.isNone: PIXELS_TURN
  elif lines.get == LINES_PAGE: SHARE_PAGE * height
  else: float(lines.get) * PIXELS_LINE



proc isOfPanel*(run: var TurnRun; now, x, y: float; modifiers: int; is_field: bool): bool =
  ## Tell whether this turn moves panel, or steps number of field that pointer stands over.
  ##   Run that began over panel stays with it, so field that comes under pointer keeps its number.
  ##   Run that began over field asks again at each turn, since page answers each itself.
  if not (
    run.is_panel and now - run.now < SECONDS_RUN and
    hypot(x - run.x, y - run.y) < PIXELS_RUN and modifiers == run.modifiers
  ):
    run = TurnRun(x: x, y: y, modifiers: modifiers, is_panel: not is_field)
  run.now = now
  run.is_panel



#[ Curve ]#

func timeAt(along: float): float =
  ## Give share of time that has passed at place along curve.
  let back = 1.0 - along
  3.0 * back * back * along * EASE_BY + 3.0 * back * along * along * (1.0 - EASE_BY) +
    along * along * along


func timeSlopeAt(along: float): float =
  ## Give how fast time rises there.
  let back = 1.0 - along
  3.0 * back * back * EASE_BY + 6.0 * back * along * (1.0 - 2.0 * EASE_BY) +
    3.0 * along * along * EASE_BY


func wayAt(along, slope: float): float =
  ## Give share of way that is done there, where curve sets out at this slope.
  let back = 1.0 - along
  3.0 * back * back * along * EASE_BY * slope + 3.0 * back * along * along +
    along * along * along


func waySlopeAt(along, slope: float): float =
  ## Give how fast way rises there.
  let back = 1.0 - along
  3.0 * back * back * EASE_BY * slope + 6.0 * back * along * (1.0 - EASE_BY * slope)


func alongAt(share: float): float =
  ## Find place along curve where this share of time has passed.
  result = share
  for _ in 1..STEPS_SOLVE: result -= (result.timeAt - share) / result.timeSlopeAt



#[ Glide ]#

func isGliding*(glide: Glide): bool = glide.seconds_whole > 0.0 or glide.is_asked
  ## Tell whether part moves, or is about to.


func goal*(glide: Glide): float = (if glide.is_asked: glide.aim else: glide.top_to)
  ## Read where part goes, from which next key or turn of wheel counts.


func top(glide: Glide): float =
  ## Read where part stands.
  if glide.seconds >= glide.seconds_whole: return glide.top_to
  let along = alongAt(glide.seconds / glide.seconds_whole)
  glide.top_from + (glide.top_to - glide.top_from) * along.wayAt(glide.slope)


func speed(glide: Glide): float =
  ## Read how fast it moves there, in pixels in second.
  if glide.seconds >= glide.seconds_whole: return 0.0
  let along = alongAt(glide.seconds / glide.seconds_whole)
  (glide.top_to - glide.top_from) / glide.seconds_whole *
    along.waySlopeAt(glide.slope) / along.timeSlopeAt


func secondsFor(mover: Mover, way: float): float =
  ## Say how long way of so many pixels takes.
  if mover == Mover.Key: return SECONDS_KEY
  let much = (abs(way) - PIXELS_WHEEL_LITTLE) / (PIXELS_WHEEL_MUCH - PIXELS_WHEEL_LITTLE)
  SECONDS_WHEEL_LONG + (SECONDS_WHEEL_SHORT - SECONDS_WHEEL_LONG) * clamp(much, 0.0, 1.0)


proc rest*(glide: var Glide, top: float) =
  ## Stand part still at this place, as where finger or its bar takes it.
  glide = Glide(top_from: top, top_to: top)


proc ask*(glide: var Glide; aim: float; mover: Mover) =
  ## Send part to place; it sets out at next frame, as in browser.
  (glide.aim, glide.mover, glide.is_asked) = (aim, mover, true)


proc shift*(glide: var Glide, by: float) =
  ## Move whole glide, as where rows above what shows grew by so many pixels.
  ##   Goal at very top stays there, since nothing grows above it.
  glide.top_from += by
  if glide.top_to > 0.0: glide.top_to += by
  if glide.aim > 0.0: glide.aim += by


proc step*(glide: var Glide, seconds: float): float =
  ## Bring part on by one frame, and report where it stands.
  ##   New aim takes it from where it is by then, at speed that it has.
  glide.seconds += seconds
  result = glide.top
  if glide.seconds >= glide.seconds_whole: glide.seconds_whole = 0.0
  if not glide.is_asked: return

  # Keep speed, and take less time where glide would swing past its end otherwise.
  let (way, speed) = (glide.aim - result, glide.speed)
  glide.is_asked = false
  # Go on as before where aim is what it was, as each notch at end of panel asks.
  if glide.seconds_whole > 0.0 and abs(glide.aim - glide.top_to) < PIXELS_LEAST: return
  if abs(way) < PIXELS_LEAST:
    glide.rest(glide.aim)
    return
  var whole = secondsFor(glide.mover, way)
  if abs(speed) > SPEED_LEAST and way / speed > 0.0:
    whole = min(whole, STRETCH_SPEED * way / speed)
  (glide.top_from, glide.top_to) = (result, glide.aim)
  (glide.seconds, glide.seconds_whole) = (0.0, whole)
  glide.slope = clamp(speed * whole / way, -SLOPE_MOST, SLOPE_MOST)
