## Move part that scrolls as browser moves part of page, under wheel, key and finger.
##   Browser gives page all of it, and window has none, so program with window takes it from here.
##   Rules alone: nothing here opens window, reads clock or draws, so tests hold each one.
##     Program says which part stands under pointer or finger, since it laid that part out.
##   Authority is Chromium 159 on Linux. Its sources gave rules, and its pages gave frames to test.
##   |------------------|--------------------------------------|----------------------------|
##   | Name here        | Name there                           | File there                 |
##   |------------------|--------------------------------------|----------------------------|
##   | `Mover.Wheel`    | `DurationBehavior::kInverseDelta`    | `scroll_offset_animation…` |
##   | `Mover.Key`      | `DurationBehavior::kConstant`        | same                       |
##   | `secondsGlide`   | `SegmentDuration`                    | same                       |
##   | `Curve`          | `CubicBezier`                        | `cubic_bezier.cc`          |
##   | `Turns`          | `MouseWheelPhaseHandler`             | `mouse_wheel_phase_…`      |
##   | `pixelsTurn`     | `WebMouseWheelEventBuilder`          | `web_input_event_…_win.cc` |
##   | `Trail`, `speed` | `VelocityTracker`, `LSQ2_RESTRICTED` | `velocity_tracker.cc`      |
##   | `follow`         | `LinearResampling`                   | `linear_resampling.cc`     |
##   | `Run`            | `PhysicsBasedFlingCurve`             | `physics_based_fling_…`    |
##   | `Boost`          | `FlingBooster`                       | `fling_booster.cc`         |
##   |------------------|--------------------------------------|----------------------------|
##   One part moves at once, since pointer, keyboard and finger each stand on one.
##     Cost: part that is left while it moves stands at once, where browser lets it go on.
##   Part moves up and down alone, so finger that begins sideways moves nothing until it lifts.
##   Moments are seconds of one clock, and places are pixels of layout, as `px` of style sheet.

{.experimental: "strictFuncs".}

import std/[math, options]


const  #  Fix how far wheel and keys move part.
  PIXELS_TURN* = 120.0
    ## Move part this far for one notch of wheel on Linux, as page of Chromium went on 2026-12-28.
  PIXELS_LINE = 100.0 / 3.0
    ## Take so many pixels for each line that person told Windows to scroll for one notch.
  LINES_PAGE* = high(uint32)  ## Stand for whole page, as `WHEEL_PAGESCROLL` of Windows does.
  PIXELS_ARROW* = 40.0  ## Move part this far for arrow key.
  SHARE_PAGE* = 0.875  ## Move part by this share of its height for page key.

const  #  Fix curve of glide, and how long one takes.
  EASE_BY = 0.42
    ## Leave each end of curve for this share of its time, as `ease-in-out` of style sheet does.
  SECONDS_WHEEL_LONG = 12.0 / 60.0
    ## Take this long over turn of wheel that moves little, which is longest that any glide takes.
  SECONDS_WHEEL_SHORT = 6.0 / 60.0  ## Take this long over turn of wheel that moves much.
  PIXELS_WHEEL_LITTLE = 120.0  ## Take way of up to so many pixels as little.
  PIXELS_WHEEL_MUCH = 480.0  ## Take way of so many pixels or more as much.
  SECONDS_KEY = 9.0 / 60.0  ## Take this long over key, however far it moves.
  STRETCH_SPEED = 2.5
    ## Allow glide this many times what way left would take at speed that it has.
    ##   Glide that is fast and nearly there would swing past its end otherwise.
  SLOPE_MOST = 1000.0  ## Bound slope that glide sets out at, either way.
  SPEED_LEAST = 0.01  ## Take slower part as one that stands, in pixels in second.
  PIXELS_LEAST = 0.01  ## Take part that is nearer than this as there.
  STEPS_SOLVE = 40
    ## Halve span of curve this often, so its place is exact to last digit of result.

const  #  Fix how long one run of wheel stays with part.
  SECONDS_TURNS = 0.5  ## End run once wheel has rested so long.
  PIXELS_TURNS = 10.0  ## End it once pointer stands so far from where run began.

const  #  Fix what finger does, and how its speed is read.
  PIXELS_SLOP* = 15.05
    ## Take finger that moved further than this for one that scrolls.
    ##   Chromium leaves 15, and adds this much for place that stands between two pixels.
  PIXELS_SLOP_CUT = 15.0  ## Leave this much out of first move, so part does not jump.
  RATIO_SIDEWAYS = 1.25
    ## Take finger that begins this many times further across than down for one that goes sideways.
  PIXELS_SIDEWAYS_DOWN = 30.0  ## Take it so only where it is not this far down by then.
  COUNT_TRAIL = 20  ## Keep this many places of finger.
  SECONDS_TRAIL = 0.1  ## Read speed from places of so long before last one.
  SECONDS_PAUSE = 0.04  ## Forget places before pause of so long between two moves.
  SECONDS_LIFT = 0.08
    ## Take finger that lifts so long after its last move for one that stood.
    ##   Some screens tell of lift late, so this is longer than pause.
  SPEED_RUN_MOST = 17000.0  ## Take faster finger for one of this speed.

const  #  Fix how part follows finger, which browser draws ahead of its last move.
  SECONDS_AHEAD = 0.008  ## Draw finger so long past its last move, where it is by next picture.
  SHARE_AHEAD = 0.5  ## Draw it no further ahead than this share of time between its last two moves.
  SECONDS_MOVES = (least: 0.002, most: 0.020)
    ## Take two moves for one motion where they stand so far apart, and else add last one alone.

const  #  Fix how part runs on once finger let go.
  SLOWDOWN = 2.7559e-5 * 1e6 * 96.0
    ## Take this much of speed in each second, in pixels in second in second.
    ##   Chromium has it in inches, for screen of so many pixels to inch, of which layout has 96.
    ##   Windows can tell it real size of its screen, and no call of SDL does, so 96 stands there.
  SLOWDOWN_TIME = 2300.0  ## Take time of run from speed by this one, so it ends sooner.
  SECONDS_RUN_MOST = 2.0  ## Let no run take longer.
  SECONDS_FRAME = 1.0 / 60.0
    ## Let run whose first frame comes two of these late set out one before that frame.
    ##   Finger that rested before it lifted would send part on by leap else.
  HEIGHTS_RUN_MOST = 3.0  ## Let part run by so many heights of window at most.
  CURVE_RUN = (x_first: 0.2, x_last: 0.55)  ## Set places of controls along time of run.
  SPEED_BOOST_LEAST = 350.0  ## Add speeds of two runs only where both are faster.
  SPEED_DRAG_LEAST = 150.0  ## Keep old run in mind only while finger is as fast.
  SECONDS_BOOST = 0.05  ## Forget old run where finger does nothing for so long.

type  #  Define what moves part, and how far each of them has it.
  Mover* {.pure.} = enum
    ## Define what sends part on, which sets how long it glides.
    ##   Key takes part from run and from finger, and wheel waits until they are done with it.
    Wheel, Key,

  Vector = tuple[across, down: float]  ## Define way or speed along both sides of screen.

  Curve = object  ## Define curve of Bézier from (0, 0) to (1, 1), by its two controls.
    x_first, y_first, x_last, y_last: float

  Glide = object  ## Define way of part to where wheel or key sent it.
    top_from, top_to: float
    curve: Curve
    started, seconds: float  ## Hold when it set out, and how long it takes.
    is_ending: bool  ## Tell whether next frame is its last, since finger took part from it.

  Place = object  ## Define where finger was.
    now, x, y: float

  Move = object  ## Define how far finger had moved part at one moment, in pixels.
    now, moved: float

  Trail = object  ## Define last places of finger, from which its speed is read.
    count: int  ## Count places since last pause; ring holds newest `COUNT_TRAIL`.
    places: array[COUNT_TRAIL, Place]

  Run = object  ## Define way of part once finger let it go.
    way: Vector  ## Hold how far it goes from where it was, of which part goes way down alone.
    done: float  ## Hold how far down it went.
    has_begun: bool  ## Tell whether frame showed any of it.
    is_ending: bool  ## Tell whether next frame is its last, since finger or key took part from it.
    speed: Vector  ## Hold speed at which it set out, that of run before it included.
    curve: Curve
    started, seconds: float

  Boost = object  ## Define run that finger stopped, whose speed next one can take along.
    speed: Vector  ## Hold speed at which it set out.
    until: float  ## Hold moment until which it is kept, unless finger goes on.
    moved: Option[float]  ## Hold moment of last move that went on.

  Finger = object  ## Define finger on part, or on anything else.
    name: int  ## Name it as system does.
    landed: Place
    trail: Trail
    is_scrolling: bool  ## Tell whether it stands on part that scrolls.
    has_moved: bool  ## Tell whether it left its place, and so stopped being tap.
    is_pressing: bool
      ## Tell whether it presses what stands there, if it never leaves its place.
      ##   Finger that stops run does not, nor one that another finger joins.
    moves: array[2, Move]  ## Hold its last two moves, newest first.
    count_moves: int  ## Count those of one motion.
    seen: float  ## Hold how far it had moved part by last frame.
    shown: float  ## Hold how far part went under it.

  Scroll* = object
    ## Define how part that scrolls moves: by wheel or key, by finger, or on from finger.
    top: float  ## Hold where part stood in last frame, in pixels from its top.
    ends: Option[(float, float)]  ## Hold its first and its last place, as last frame gave them.
    waiting: float  ## Hold how far finger moved it since last frame, before it lifted.
    asked: Option[(float, Mover)]  ## Hold where part was sent since last frame.
    glide: Option[Glide]
    finger: Option[Finger]
    run: Option[Run]
    boost: Option[Boost]

  Turns* = object  ## Define one run of wheel: turns that follow each other, at one place.
    turned: float  ## Hold moment of its last turn.
    x, y: float  ## Hold where pointer stood as it began.
    modifiers: int
    is_part: bool  ## Tell whether part that scrolls took it.



#[ Turn of Wheel ]#

func pixelsTurn*(lines: Option[uint32], height: float): float =
  ## Say how far one notch of wheel moves part of this height.
  ##   Windows says lines for it, and Linux says nothing.
  if lines.isNone: PIXELS_TURN
  elif lines.get == LINES_PAGE: SHARE_PAGE * height
  else: float(lines.get) * PIXELS_LINE


func isGoingOn(turns: Turns; now, x, y: float; modifiers: int): bool =
  ## Tell whether turn of wheel belongs to run of those before it, which goes on over one place.
  now - turns.turned < SECONDS_TURNS and hypot(x - turns.x, y - turns.y) < PIXELS_TURNS and
      modifiers == turns.modifiers


func isSameRun*(turns: var Turns; now, x, y: float; modifiers: int): bool =
  ## Tell whether turn of wheel belongs to run of those before it, and keep it as last of them.
  ##   Part that run moves stays same until new run begins.
  result = turns.isGoingOn(now, x, y, modifiers)
  if not result: turns = Turns(x: x, y: y, modifiers: modifiers, is_part: true)
  turns.turned = now


func isOfPart*(turns: var Turns; now, x, y: float; modifiers: int; is_taken: bool): bool =
  ## Tell whether this turn of wheel moves part that scrolls, and not what stands under pointer.
  ##   `is_taken` says that pointer stands on something that takes wheel, as field of number does.
  ##   Run that began over part stays with it, so field that comes under pointer keeps its number.
  ##   Run that began over such field asks again at each turn, since page answers each itself.
  if not (turns.is_part and turns.isGoingOn(now, x, y, modifiers)): turns = Turns(
    x: x,
    y: y,
    modifiers: modifiers,
    is_part: not is_taken
  )
  turns.turned = now
  turns.is_part



#[ Curve ]#

func along(place, first, last: float): float =
  ## Read one side of curve at place between 0 and 1, by its two controls.
  let back = 1.0 - place
  3.0 * back * back * place * first + 3.0 * back * place * place * last + place * place * place


func slopeAlong(place, first, last: float): float =
  ## Read how fast that side rises there.
  let back = 1.0 - place
  3.0 * back * back * first + 6.0 * back * place * (last - first) +
      3.0 * place * place * (1.0 - last)


func placeAt(curve: Curve, share: float): float =
  ## Find place along curve where this share of time has passed.
  ##   Time rises all along curve, since both controls stand within its span.
  var (low, high) = (0.0, 1.0)
  for _ in 1..STEPS_SOLVE:
    let middle = 0.5 * (low + high)
    if along(middle, curve.x_first, curve.x_last) < share: low = middle else: high = middle
  0.5 * (low + high)


func wayAt(curve: Curve, share: float): float =
  ## Read which share of way is done once this share of time has passed.
  along(curve.placeAt(share), curve.y_first, curve.y_last)


func slopeAt(curve: Curve, share: float): float =
  ## Read how fast way rises there, against time.
  let place = curve.placeAt(share)
  slopeAlong(place, curve.y_first, curve.y_last) / slopeAlong(place, curve.x_first, curve.x_last)



#[ Glide ]#

func secondsGlide(mover: Mover, way: float): float =
  ## Say how long glide of so many pixels takes.
  case mover
  of Mover.Key: SECONDS_KEY
  of Mover.Wheel:
    let much = (abs(way) - PIXELS_WHEEL_LITTLE) / (PIXELS_WHEEL_MUCH - PIXELS_WHEEL_LITTLE)
    SECONDS_WHEEL_LONG + (SECONDS_WHEEL_SHORT - SECONDS_WHEEL_LONG) * clamp(much, 0.0, 1.0)


func topAt(glide: Glide, now: float): float =
  ## Read where glide has part at this moment.
  let share = (now - glide.started) / glide.seconds
  if share >= 1.0: glide.top_to
  elif share <= 0.0: glide.top_from
  else: glide.top_from + (glide.top_to - glide.top_from) * glide.curve.wayAt(share)


func speedAt(glide: Glide, now: float): float =
  ## Read how fast part goes then, in pixels in second.
  let share = (now - glide.started) / glide.seconds
  if share >= 1.0: 0.0
  else: (glide.top_to - glide.top_from) / glide.seconds * glide.curve.slopeAt(max(share, 0.0))


func setOut(before: Option[Glide]; top, aim: float; mover: Mover; now: float): Option[Glide] =
  ## Send part from where it is to aim, at speed that it has; none where it is there.
  ##   Glide whose aim is what it was goes on as it is, as each notch at end of part asks.
  let way = aim - top
  if before.isSome and abs(aim - before.get.top_to) < PIXELS_LEAST: return before
  if abs(way) < PIXELS_LEAST: return
  let speed = if before.isSome: before.get.speedAt(now) else: 0.0
  var seconds = secondsGlide(mover, way)
  if abs(speed) > SPEED_LEAST and way / speed > 0.0:
    seconds = min(seconds, STRETCH_SPEED * way / speed)
  let slope = clamp(speed * seconds / way, -SLOPE_MOST, SLOPE_MOST)
  some(Glide(
    top_from: top,
    top_to: aim,
    curve: Curve(x_first: EASE_BY, y_first: EASE_BY * slope, x_last: 1.0 - EASE_BY, y_last: 1.0),
    started: now,
    seconds: seconds
  ))



#[ Speed of Finger ]#

func add(trail: var Trail, place: Place) =
  ## Keep place of finger, and forget those before pause.

  template newest: Place = trail.places[(trail.count-1) mod COUNT_TRAIL]
    ## Name last place that ring took.

  # Begin anew after pause, and put place over oldest one.
  if trail.count > 0 and place.now - newest.now >= SECONDS_PAUSE: trail.count = 0
  trail.places[trail.count mod COUNT_TRAIL] = place
  inc trail.count


func slopeNewest(places: openArray[(float, float)]): float =
  ## Read how fast second number rises at last place, by parabola that fits all of them best.
  ##   First number is time before last place. Two places give line; one time alone gives zero.
  var
    sums: array[5, float]  # Of powers of time.
    rises: array[3, float]  # Of same powers, each times second number.
    times = 0
  for i, (time, value) in places:
    var power = 1.0
    if i == 0 or time != places[i-1][0]: inc times
    for k in 0..4:
      sums[k] += power
      if k < 3: rises[k] += power * value
      power *= time
  if places.len < 2 or times < min(places.len, 3): return 0.0
  if places.len == 2:
    return (sums[0] * rises[1] - sums[1] * rises[0]) / (sums[0] * sums[2] - sums[1] * sums[1])
  # Solve three equations of best fit for middle one alone, by rule of Cramer.
  let whole = sums[0] * (sums[2] * sums[4] - sums[3] * sums[3]) -
      sums[1] * (sums[1] * sums[4] - sums[3] * sums[2]) +
      sums[2] * (sums[1] * sums[3] - sums[2] * sums[2])
  (sums[0] * (rises[1] * sums[4] - sums[3] * rises[2]) -
      rises[0] * (sums[1] * sums[4] - sums[3] * sums[2]) +
      sums[2] * (sums[1] * rises[2] - rises[1] * sums[2])) / whole


func speed(trail: Trail): Vector =
  ## Read speed that finger gives part at its last place, in pixels in second.
  ##   Part goes against finger, as finger that goes up sends part down.
  ##   Zero where fit says that finger turned against way that it went.
  if trail.count == 0: return
  var
    across, down: array[COUNT_TRAIL, (float, float)]
    count = 0
    first: Place
  let newest = trail.places[(trail.count-1) mod COUNT_TRAIL]
  for back in 0..<min(trail.count, COUNT_TRAIL):
    first = trail.places[(trail.count-1-back) mod COUNT_TRAIL]
    let time = (first.now - newest.now) / SECONDS_TRAIL  # In spans, so powers stay near one.
    if time < -1.0: break
    (across[count], down[count]) = ((time, first.x), (time, first.y))
    inc count
  let
    speed_across = slopeNewest(across.toOpenArray(0, count - 1))
    speed_down = slopeNewest(down.toOpenArray(0, count - 1))
  if speed_across * (newest.x - first.x) + speed_down * (newest.y - first.y) < 0.0: return
  (
    clamp(-speed_across / SECONDS_TRAIL, -SPEED_RUN_MOST, SPEED_RUN_MOST),
    clamp(-speed_down / SECONDS_TRAIL, -SPEED_RUN_MOST, SPEED_RUN_MOST)
  )



#[ Part Under Finger ]#

func fresh(finger: Finger): float =
  ## Say how far finger moved part since last frame.
  finger.moves[0].moved - finger.seen


func pull(finger: var Finger; by, now: float) =
  ## Count how far finger moved part, which `follow` then shows.
  let last = finger.moves[0]
  if finger.count_moves > 0 and now - last.now > SECONDS_MOVES.most: finger.count_moves = 0
  finger.moves = [Move(now: now, moved: last.moved + by), last]
  finger.count_moves = min(finger.count_moves + 1, 2)


func follow(finger: var Finger): float =
  ## Say by how many pixels part goes in this frame, so it stands where finger is by next picture.
  ##   Place of finger is read off line through its last two moves.
  ##   Part never turns back while finger goes on, where that line went too far.
  let
    (last, before) = (finger.moves[0], finger.moves[1])
    fresh = finger.fresh
    span = last.now - before.now
  if fresh == 0.0: return 0.0
  finger.seen = last.moved
  result = fresh
  if finger.count_moves == 2 and span >= SECONDS_MOVES.least:
    let ahead = min(SECONDS_AHEAD, SHARE_AHEAD * span)
    result = last.moved + (last.moved - before.moved) * ahead / span - finger.shown
  if result * fresh < 0.0: result = 0.0
  finger.shown += result



#[ Run After Finger ]#

func most(vector: Vector): float =
  ## Read larger side of way or speed, whichever way it goes.
  max(abs(vector.across), abs(vector.down))


func length(vector: Vector): float =
  ## Read whole length of way or speed.
  hypot(vector.across, vector.down)


func isAlike(a, b: Vector): bool =
  ## Tell whether two ways or speeds go one way, as they do where their product is above zero.
  a.across * b.across + a.down * b.down > 0.0


func setOff(speed: Vector; share_boost, height, started: float): Option[Run] =
  ## Let part run on at this speed, in window of this height.
  ##   Way is that of speed which is lost evenly, and time is cut, so part slows more at end.
  ##   Time and first speed are those of larger side, so finger that veers across sends part
  ##       on for longer, though part goes down alone.
  ##   Browser lets none run under 30 pixels in second, and leaves out steps under 0.1 pixel.
  ##     Neither shows, since such run ends within 0.2 pixel, so both are left out here.

  func wayAlong(speed: float): float =
    ## Say how far that speed goes; browser bounds way across by width, which no call here gives.
    copySign(min(speed * speed / (2.0 * SLOWDOWN), HEIGHTS_RUN_MOST * height * share_boost), speed)

  let
    way: Vector = (wayAlong(speed.across), wayAlong(speed.down))
    seconds = min(speed.most / SLOWDOWN_TIME, SECONDS_RUN_MOST)
  if abs(way.down) < PIXELS_LEAST: return
  # Set first control so that curve sets out at speed of finger.
  let slope = speed.most * seconds / way.most
  var curve = Curve(x_first: CURVE_RUN.x_first, y_first: 1.0, x_last: CURVE_RUN.x_last, y_last: 1.0)
  if slope * curve.x_first < 1.0: curve.y_first = slope * curve.x_first
  else: curve.x_first = 1.0 / slope
  some(Run(way: way, speed: speed, curve: curve, started: started, seconds: seconds))


func speedAt(run: Run, now: float): Vector =
  ## Read how fast run goes then, in pixels in second.
  let slope = run.curve.slopeAt(clamp((now - run.started) / run.seconds, 0.0, 1.0)) / run.seconds
  (run.way.across * slope, run.way.down * slope)



#[ Scroll ]#

func isScrolling(scroll: Scroll): bool =
  ## Tell whether finger moves part, and not only stands on it.
  scroll.finger.isSome and scroll.finger.get.has_moved and scroll.finger.get.is_scrolling


func isGliding(scroll: Scroll): bool =
  ## Tell whether wheel or key has part, or is about to, and no finger took it from them.
  scroll.asked.isSome or (scroll.glide.isSome and not scroll.glide.get.is_ending)

func isHeld*(scroll: Scroll): bool = scroll.finger.isSome
  ## Tell whether finger that part follows is down, so next one that lands moves nothing.


func isMoving*(scroll: Scroll): bool =
  ## Tell whether next frame can show part elsewhere, so window has to draw it.
  ##   Finger that rests moves nothing, so part under it does not move until it does.
  scroll.asked.isSome or scroll.glide.isSome or scroll.run.isSome or scroll.waiting != 0.0 or
      (scroll.finger.isSome and scroll.finger.get.fresh != 0.0)


func goal*(scroll: Scroll): float =
  ## Read where part goes, from which next turn of wheel or key counts.
  ##   It never stands past end of part, so turn back counts at once.
  result =
    if scroll.asked.isSome: scroll.asked.get[0]
    elif scroll.isGliding: scroll.glide.get.top_to
    else: scroll.top + scroll.waiting
  if scroll.ends.isSome: result = clamp(result, scroll.ends.get[0], scroll.ends.get[1])


func rest*(scroll: var Scroll, top: float) =
  ## Stand part still at this place, as where program or its bar takes it.
  ##   Ends of last frame count no more, since program can have laid part out anew.
  scroll.top = top
  scroll.ends = none((float, float))
  scroll.waiting = 0.0
  scroll.asked = none((float, Mover))
  scroll.glide = none(Glide)
  scroll.run = none(Run)


func ask*(scroll: var Scroll, aim: float, mover: Mover) =
  ## Send part to place by wheel or key; it sets out at next frame.
  ##   Wheel does nothing while part runs on, or while finger moves it.
  ##   Key ends run, and finger moves nothing until part is where key sent it.
  let is_running = scroll.run.isSome and not scroll.run.get.is_ending
  if mover == Mover.Wheel and (is_running or scroll.isScrolling): return
  if is_running: scroll.run.get.is_ending = true
  scroll.asked = some((aim, mover))


func shift*(scroll: var Scroll, by: float) =
  ## Move part and all that it does, as where rows above what shows grew by so many pixels.
  ##   Goal at very top stays there, since nothing grows above it.
  scroll.top += by
  if scroll.ends.isSome: scroll.ends.get[1] += by
  if scroll.glide.isSome:
    scroll.glide.get.top_from += by
    if scroll.glide.get.top_to > 0.0: scroll.glide.get.top_to += by
  if scroll.asked.isSome and scroll.asked.get[0] > 0.0: scroll.asked.get[0] += by


func land*(scroll: var Scroll; finger: int; x, y, now: float; is_scrolling = true) =
  ## Take finger that came down; part follows first one alone, until it lifts.
  ##   Part that ran on stands after next frame, and that finger then presses nothing.
  ##   Second finger has first one press nothing.
  ##   `is_scrolling` says that finger stands on part that scrolls; else it can only press.
  if scroll.finger.isSome:
    scroll.finger.get.is_pressing = false
    return
  let place = Place(now: now, x: x, y: y)
  var taken = Finger(
    name: finger, landed: place, is_scrolling: is_scrolling, is_pressing: scroll.run.isNone
  )
  taken.trail.add place
  scroll.finger = some(taken)
  scroll.boost = none(Boost)
  if scroll.run.isNone: return
  scroll.run.get.is_ending = true
  if is_scrolling and scroll.run.get.speedAt(now).length >= SPEED_BOOST_LEAST:
    scroll.boost = some(Boost(speed: scroll.run.get.speed, until: now + SECONDS_BOOST))


func move*(scroll: var Scroll; finger: int; x, y, now: float) =
  ## Follow that finger; part moves by it at next frame.
  ##   Finger that stands where it was makes no move, as where it only presses harder.
  if scroll.finger.isNone or scroll.finger.get.name != finger: return

  template taken: Finger = scroll.finger.get
    ## Name finger that is down, which moves in place.

  # Take way since last place, or since slop where finger only now begins to scroll.
  let before = taken.trail.places[(taken.trail.count-1) mod COUNT_TRAIL]
  if x == before.x and y == before.y: return
  taken.trail.add Place(now: now, x: x, y: y)
  var moved: Vector = (before.x - x, before.y - y)
  if not taken.has_moved:
    moved = (taken.landed.x - x, taken.landed.y - y)
    let (distance, across, down) = (moved.length, abs(moved.across), abs(moved.down))
    if distance <= PIXELS_SLOP: return
    taken.has_moved = true
    if across > RATIO_SIDEWAYS * down and down < PIXELS_SIDEWAYS_DOWN: taken.is_scrolling = false
    let share = 1.0 - PIXELS_SLOP_CUT / distance
    moved = (moved.across * share, moved.down * share)
    # Take part from wheel or key that sent it before.
    if taken.is_scrolling:
      scroll.asked = none((float, Mover))
      if scroll.glide.isSome: scroll.glide.get.is_ending = true
  if not taken.is_scrolling or scroll.isGliding: return
  taken.pull(moved.down, now)

  # Leave where no run was stopped, which next one could take along.
  if scroll.boost.isNone: return

  template boost: Boost = scroll.boost.get
    ## Name run that finger stopped.

  # Hold it on by each move that is fast enough, and goes its way.
  let is_slow = boost.moved.isSome and now > boost.moved.get and
      moved.length / (now - boost.moved.get) < SPEED_DRAG_LEAST
  if now > boost.until or is_slow or not moved.isAlike(boost.speed): scroll.boost = none(Boost)
  else: (boost.moved, boost.until) = (some(now), now + SECONDS_BOOST)


func lift*(scroll: var Scroll; finger: int; height, now: float; is_cancelled = false): bool =
  ## Take that finger away, and tell whether it was tap, so program presses what stands there.
  ##   Part that it moved runs on, in window of this height.
  ##   Finger that system takes back, `is_cancelled`, presses nothing and lets nothing run.
  if scroll.finger.isNone or scroll.finger.get.name != finger: return false
  let
    taken = scroll.finger.get
    boost = scroll.boost
    last = taken.trail.places[(taken.trail.count-1) mod COUNT_TRAIL]
  scroll.finger = none(Finger)
  scroll.boost = none(Boost)
  if not taken.has_moved: return taken.is_pressing and not is_cancelled
  scroll.waiting += taken.fresh  # Moves that no frame showed come as they are.
  if is_cancelled or not taken.is_scrolling or scroll.isGliding: return false
  if now - last.now >= SECONDS_LIFT: return false

  # Add speed of run that it stopped, where both go one way and are fast.
  var
    speed = taken.trail.speed
    share = 1.0
  if boost.isSome and now <= boost.get.until and speed.isAlike(boost.get.speed) and
      speed.length >= SPEED_BOOST_LEAST:
    let own = speed.most
    speed = (speed.across + boost.get.speed.across, speed.down + boost.get.speed.down)
    share = speed.most / own
  scroll.run = setOff(speed, share, height, last.now)
  false


func runOn(scroll: var Scroll, now: float) =
  ## Bring part that runs on to this moment.

  template run: Run = scroll.run.get
    ## Name run in its place, since it keeps how far it went.

  if not run.has_begun and now - run.started >= 2.0 * SECONDS_FRAME:
    run.started = now - SECONDS_FRAME
  run.has_begun = true
  let share = (now - run.started) / run.seconds
  if share > 0.0 and share < 1.0:
    let done = run.way.down * run.curve.wayAt(share)
    scroll.top += done - run.done
    run.done = done
  if share >= 1.0 or run.is_ending: scroll.run = none(Run)  # Browser too leaves out last step.


func step*(scroll: var Scroll; now, least, most: float): float =
  ## Bring part to this moment, and say where it stands; once in each frame.
  ##   `least` and `most` are its ends, where it stops.
  let most = max(least, most)
  scroll.ends = some((least, most))

  # Go on by what had part before this frame, and then by what finger did since last one.
  if scroll.run.isSome: scroll.runOn now
  if scroll.glide.isSome:
    scroll.top = scroll.glide.get.topAt(now)
    if scroll.glide.get.is_ending: scroll.glide = none(Glide)
  scroll.top += scroll.waiting
  scroll.waiting = 0.0
  if scroll.finger.isSome: scroll.top += scroll.finger.get.follow

  # Set out for where wheel or key sent it since then.
  if scroll.asked.isSome:
    let
      (aim, mover) = scroll.asked.get
      goal = clamp(aim, least, most)
    scroll.glide = scroll.glide.setOut(scroll.top, goal, mover, now)
    if scroll.glide.isNone: scroll.top = goal  # It is there but for hundredth of pixel.
    scroll.asked = none((float, Mover))

  # Stop at end of part, and at end of glide.
  let
    place = clamp(scroll.top, least, most)
    past = scroll.top - place  # Zero unless part went past one of its ends.
  if scroll.run.isSome and scroll.run.get.way.down * past > 0.0: scroll.run = none(Run)
  if scroll.glide.isSome:
    let glide = scroll.glide.get
    if now >= glide.started + glide.seconds or (glide.top_to - glide.top_from) * past > 0.0:
      scroll.glide = none(Glide)
  scroll.top = place
  place
