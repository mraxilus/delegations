## Draw attractor of Clifford Pickover: list of points that all move in each frame.
##   Each point moves by one map, and its cell glows where it lands:
##
##   |----|----------------------|
##   | 𝑥′ | sin(𝑎𝑦) + 𝑐 cos(𝑎𝑥) |
##   | 𝑦′ | sin(𝑏𝑥) + 𝑑 cos(𝑏𝑦) |
##   |----|----------------------|
##
##   Four numbers 𝑎, 𝑏, 𝑐 and 𝑑 drift on closed path, so figure bends slowly and comes back.
##   Points stand in list of small objects, and not in one array for each axis.
##     That is form in which program holds list of things, so copy of list costs copy of each.
##     Cost: list of plain numbers would move about as fast, and would show copy as one.
##   Glow of cell loses eighth of itself in each frame, so grain of points smooths out.
##     It is whole number, so each target draws same picture from same points.
##   Each point lands inside sheet, since map bounds it: |𝑥| ≤ 1 + |𝑐| and |𝑦| ≤ 1 + |𝑑|.
##     So count of points asks no bound, and suite holds that it needs none.

{.experimental: "strictFuncs".}

import std/[math, strformat]

import ./[forms, hoards, pairs, pictures, stages]


const  #  Fix points, drift and glow.
  POINTS_LIVE* {.define: "works.points".} = 20_000  ## Count points that move; validated below.
  POINTS_MAX* = 3 * POINTS_LIVE
    ## Bound points that list holds, i.e. live ones first, then slots that wait.
  TURNS_SECOND = 1 / 26  ## Turn drift by this share of its path in each second.
  REACH_X = 3.1  ## Bound |𝑥| of drawn points; largest |𝑐| is 2, so point reaches 3.
  REACH_Y = 1.9  ## Bound |𝑦| of drawn points; largest |𝑑| is 0.65, so point reaches 1.65.
  GLOW_POINT = 256  ## Add this glow to cell for each point that lands in it.
  SHIFT_FADE = 3  ## Take glow shifted by this many bits from cell in each frame, i.e. eighth.
  SHIFT_LEVEL = 5  ## Shift glow by this many bits to give level.
  ROUNDS_WARM = 32
    ## Count rounds of map before first frame, i.e. glow at 1 − (7/8)³² = 99% of what it reaches.
    ##   Cost: about as long as 32 frames without their shading, once, as program starts.
  WIDTH = 16  ## Count numbers of wide point, as value of algebra with 16 bases holds them.

# Validate count of points within range that is safe on every machine.
#   Implementation allows any count from 1 up to memory of machine, but for one form.
#   Upper limit comes from `Form.Copied`: it puts whole list on stack, i.e. 48 bytes for each point.
#     Stack of 8 MB, as Linux gives it, ends near 170,000 points.
#   Page takes 20,000, whose frame already takes over half of its budget.
#   Lift it once that form keeps its copy on heap, and `test_works_ends.nim` with it.
static:
  doAssert POINTS_LIVE in 1..100_000,
    &"Count of points should be in range 1..100000; got `{POINTS_LIVE}`."


type  #  Define attractor and its parts.
  Point* = object  ## Define place of one point on plane.
    x*, y*: float

  Drift* = object  ## Define four numbers of map, which drift with time.
    a*, b*, c*, d*: float

  Points* = array[POINTS_MAX, Point]  ## Define slots of points, live ones first.

  Attractor* = object  ## Define state of attractor.
    sheet*: Sheet
    points*: Points
    bound*: int  ## Mark live extent of points, where every lean walk stops.
    glow*: array[CELLS, int32]
    angle*: float  ## Hold place on path of drift, in whole turns.
    hoard*: Hoard[Points]  ## Keep past states; `studios.nim` alone drops them.

  Wide = array[WIDTH, float]  ## Define point inside wide value, whose other numbers are zero.

func bent(share: float): float = ln(1 + 127 * share) / ln(128.0)
  ## Bend place of level on ramp, so faint cells show beside bright ones.


const RAMP = constructRamp(
  [
    Stop(place: 0, code: "0d1020"),
    Stop(place: 0.12, code: "2a2a5e"),
    Stop(place: 0.35, code: "7a4b9a"),
    Stop(place: 0.6, code: "d9738a"),
    Stop(place: 0.82, code: "f5b98a"),
    Stop(place: 1, code: "fff3d6")
  ],
  bent
)
  ## Hold colours of glow, from night to candle.



#[ Map ]#

func toDrift*(angle: float): Drift {.noinline.} =
  ## Give four numbers of map at place on path of drift.
  ##   Call stays out of line for `Form.Repeated`, since compiler that sees same question twice
  ##       answers it once.
  let (c, s) = (cos(TAU * angle), sin(TAU * angle))
  result.a = -1.7 + 0.12 * c
  result.b = 1.8 + 0.12 * s
  result.c = -1.9 + 0.1 * s
  result.d = -0.4 - 0.25 * c


func move*(p: var Point, drift: Drift) {.inline.} =
  ## Move point by map, in place.
  let (x, y) = (p.x, p.y)
  p.x = sin(drift.a * y) + drift.c * cos(drift.a * x)
  p.y = sin(drift.b * x) + drift.d * cos(drift.b * y)


func cell*(p: Point, side: static int = SIDE): int {.inline.} =
  ## Give cell that point lands in, on sheet with so many cells to side.
  ##   Side is known as code compiles, so compiler works out both quotients (Article II.2).
  let
    row = int((p.y + REACH_Y) * (side / (2 * REACH_Y)))
    column = int((p.x + REACH_X) * (side / (2 * REACH_X)))
  row * side + column



#[ Forms of Move ]#

func movedAll(points: Points, bound: int, drift: Drift): Points =
  ## Move live points of list, and return whole list by value (`Form.Copied`).
  result = points
  for i in 0..<bound: result[i].move(drift)

func moveCalled(p: var Point, drift: Drift) {.noinline.} = p.move(drift)
  ## Move point through call that compiler may not put inline (`Form.Called`).


func fill(wide: var Wide, p: Point) {.noinline.} =
  ## Fill wide value with zeros, then write point in it (`Form.Filled`).
  ##   Call stays out of line, since compiler drops zeros that it sees nobody read.
  for number in wide.mitems: number = 0
  wide[0] = p.x
  wide[1] = p.y


func moveAll(work: var Attractor, form: Form): int =
  ## Move each live point by map, and count steps: each point moved, and each answer derived.
  ##   Hot path: linear in live points; lean form copies nothing and allocates nothing.
  let drift = work.angle.toDrift
  result = 1 + work.bound
  case form
  of Form.Copied: work.points = movedAll(work.points, work.bound, drift)
  of Form.Built:
    for i in 0..<work.bound:
      let pair = initPair(work.points[i].x, work.points[i].y)  # New storage for each point.
      (work.points[i].x, work.points[i].y) = (pair[0], pair[1])
      work.points[i].move(drift)
  of Form.Filled:
    var wide: Wide  # One storage for all points, filled again for each.
    for i in 0..<work.bound:
      wide.fill(work.points[i])
      (work.points[i].x, work.points[i].y) = (wide[0], wide[1])
      work.points[i].move(drift)
    result += work.bound * WIDTH
  of Form.Called:
    for i in 0..<work.bound: work.points[i].moveCalled(drift)
  of Form.Overrun:
    for i in 0..<POINTS_MAX: work.points[i].move(drift)  # Slots past bound move for nobody.
    result = 1 + POINTS_MAX
  of Form.Repeated:
    for i in 0..<work.bound: work.points[i].move(work.angle.toDrift)
    result += work.bound
  of Form.Lean, Form.Searched, Form.Unread, Form.Bursting, Form.Hoarded, Form.LaidOut,
      Form.Rebuilt, Form.Blurred, Form.ReadBack:
    for i in 0..<work.bound: work.points[i].move(drift)



#[ Frame ]#

func compute*(work: var Attractor, seconds: float, form: Form): int =
  ## Move points after seconds, and count steps of it.
  work.angle += seconds * TURNS_SECOND
  work.moveAll(form)


func light*(work: var Attractor): int =
  ## Add glow to cell of each live point, then give each cell its level and fade it; count steps.
  ##   Hot path: linear in live points, then in cells, and allocates nothing.
  for i in 0..<work.bound: work.glow[work.points[i].cell] += GLOW_POINT
  for cell in 0..<CELLS:
    let glow = work.glow[cell]
    work.sheet.levels[cell] = uint8(min(glow shr SHIFT_LEVEL, LEVELS_MAX - 1))
    work.glow[cell] = glow - glow shr SHIFT_FADE
  work.bound + CELLS


func keep*(work: var Attractor): int = work.hoard.keep(work.points)
  ## Keep points of this frame (`Form.Hoarded`); copy is no step.


func colour*(work: var Attractor, is_turned: bool, form: Form): int =
  ## Turn palette where person turned colours, and shade sheet; count steps.
  if is_turned:
    work.sheet.palette.turnTo(RAMP, work.sheet.turn)
    result = LEVELS_MAX
  result += work.sheet.shade(SPAN_WHOLE, form)


template answerStaged*(work: var Attractor, by: float, timed: untyped) =
  ## Turn colours, and shade sheet at once (`Form.Bursting`).
  work.sheet.turn += by
  timed(Stage.Colour, work.colour(true, Form.Bursting))


template drawStaged*(
  work: var Attractor; seconds: float; turns: openArray[float]; form: Form; timed: untyped
) =
  ## Draw next frame, after seconds, with each turn of colours that person asked for since.
  ##   Frame of no time moves nothing, so paused picture stands still while person turns colours.
  if seconds > 0:
    timed(Stage.Compute, work.compute(seconds, form))
    timed(Stage.Light, work.light)
  if form == Form.Hoarded: timed(Stage.Keep, work.keep)

  # Answer turns of colours: once for all of them, or each at once.
  for by in turns:
    if form == Form.Bursting: work.answerStaged(by, timed)
    else: work.sheet.turn += by
  timed(Stage.Colour, work.colour(turns.len > 0, form))


func draw*(work: var Attractor, seconds: float, turns: openArray[float], form: Form) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  work.drawStaged(seconds, turns, form, untimed)


func initPoint*(i: int): Point =
  ## Give point of that number its first place; map leads each one to figure.
  result.x = sin(float(i))
  result.y = cos(1.7 * float(i))


func prepare*(work: var Attractor) =
  ## Scatter points of attractor and light them, so that it opens on picture that has formed.
  work.sheet.palette.turnTo(RAMP, 0)
  work.sheet.prepare
  work.bound = POINTS_LIVE
  for i in 0..<POINTS_MAX: work.points[i] = initPoint(i)
  for _ in 1..ROUNDS_WARM:
    discard work.moveAll(Form.Lean)
    discard work.light
