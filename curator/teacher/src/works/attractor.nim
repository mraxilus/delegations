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

import ./[faults, hoards, pairs, pictures, stages]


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
#   Implementation allows any count from 1 up to memory of machine, but for one fault.
#   Upper limit comes from `Fault.Copied`: it puts whole list on stack, 48 bytes for each point.
#     Stack of 8 MB, as Linux gives it, ends near 170,000 points.
#   Page takes 20,000, whose frame already takes over half of its budget.
#   Lift it once that fault keeps its copy on heap, and `test_works_ends.nim` with it.
static:
  doAssert POINTS_LIVE in 1..100_000,
    &"Count of points should be in range 1..100000; got `{POINTS_LIVE}`."


type  #  Define attractor and its parts.
  Wide = array[WIDTH, float]  ## Define point inside wide value, whose other numbers are zero.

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
    wide: Wide  ## Hold one storage for all points, which `Fault.Filled` alone fills.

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
  ##   Call stays out of line for `Fault.Repeated`, since compiler that sees same question twice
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



#[ Faults of Move ]#

func taken(points: Points): Points {.noinline.} = points
  ## Return whole list by value (`Fault.Copied`).

func initPoint(x, y: float): Point {.noinline.} = Point(x: x, y: y)
  ## Give point by value, as each one moves (`Fault.Copied`).
  ##   Constructor stays, since page copies what it returns; fields written into `result` are none.

func moveCalled(p: var Point, drift: Drift) {.noinline.} = p.move(drift)
  ## Move point through call that compiler may not put inline (`Fault.Called`).


func fill(wide: var Wide, p: Point) {.noinline.} =
  ## Fill wide value with zeros, then write point in it (`Fault.Filled`).
  ##   Call stays out of line, since compiler drops zeros that it sees nobody read.
  for number in wide.mitems: number = 0
  wide[0] = p.x
  wide[1] = p.y


func moveFaulted(work: var Attractor, faults: Faults): int {.noinline.} =
  ## Move points in one walk that holds each fault of set, and count steps.
  ##   Each point meets each fault, so faults compound.
  ##   Call stays out of line, so copy of list takes stack of this routine alone.
  let
    is_copied = Fault.Copied in faults
    is_built = Fault.Built in faults
    is_grown = Fault.Grown in faults
    is_filled = Fault.Filled in faults
    is_called = Fault.Called in faults
    is_repeated = Fault.Repeated in faults
    bound = (if Fault.Overrun in faults: POINTS_MAX else: work.bound)  # Rest moves for nobody.
    drift = work.angle.toDrift
  var listed: seq[Point]
  if is_copied: work.points = work.points.taken
  if is_grown:
    for i in 0..<bound: listed.add work.points[i]
  for i in 0..<bound:

    template p: untyped = work.points[i]
      ## Alias point, since page copies object that binding holds.

    if is_grown: (p.x, p.y) = (listed[i].x, listed[i].y)
    if is_copied:
      let q = initPoint(p.x, p.y)
      (p.x, p.y) = (q.x, q.y)
    if is_built:
      let pair = initPair(p.x, p.y)  # New storage for each point.
      (p.x, p.y) = (pair[0], pair[1])
    if is_filled:
      work.wide.fill(p)
      (p.x, p.y) = (work.wide[0], work.wide[1])

    # Hand drift on in place, since page copies one that binding holds.
    if is_called and is_repeated: p.moveCalled(work.angle.toDrift)
    elif is_called: p.moveCalled(drift)
    elif is_repeated: p.move(work.angle.toDrift)
    else: p.move(drift)
  1 + bound * (1 + ord(is_filled) * WIDTH + ord(is_grown) + ord(is_repeated))


func moveAll(work: var Attractor): int =
  ## Move each live point by map, and count steps: each point moved, and one answer derived.
  ##   Hot path: linear in live points, copies nothing and allocates nothing.
  let drift = work.angle.toDrift
  for i in 0..<work.bound: work.points[i].move(drift)
  1 + work.bound



#[ Frame ]#

func compute*(work: var Attractor, seconds: float, faults: Faults): int =
  ## Move points after seconds, and count steps of it.
  work.angle += seconds * TURNS_SECOND
  if faults * FAULTS_ITEM == {}: work.moveAll else: work.moveFaulted(faults)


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
  ## Keep points of this frame (`Fault.Hoarded`); copy is no step.


func turnPalette(work: var Attractor): int =
  ## Give palette colours of ramp at turn of sheet, and count steps.
  work.sheet.palette.turnTo(RAMP, work.sheet.turn)
  LEVELS_MAX


func colour*(work: var Attractor, is_turned: bool, faults: Faults): int =
  ## Turn palette where person turned colours, or each time (`Fault.Unchanged`); shade sheet, and
  ##     count steps.
  if is_turned or Fault.Unchanged in faults: result = work.turnPalette
  result += work.sheet.shade(SPAN_WHOLE, faults)


template colourStaged(work: var Attractor; is_turned: bool; faults: Faults; timed: untyped) =
  ## Colour sheet in one stage, or in stage for each row (`Fault.Clocked`).
  if Fault.Clocked in faults:
    if is_turned or Fault.Unchanged in faults: timed(Stage.Colour, work.turnPalette)
    for row in 0..<SIDE: timed(Stage.Colour, work.sheet.shade(SPAN_WHOLE.row(row), faults))
  else: timed(Stage.Colour, work.colour(is_turned, faults))


template answerStaged*(work: var Attractor, by: float, faults: Faults, timed: untyped) =
  ## Turn colours, and shade sheet at once (`Fault.Bursting`).
  work.sheet.turn += by
  work.colourStaged(true, faults, timed)


template drawStaged*(
  work: var Attractor; seconds: float; turns: openArray[float]; faults: Faults; timed: untyped
) =
  ## Draw next frame, after seconds, with each turn of colours that person asked for since.
  ##   Frame of no time moves nothing, so paused picture stands still while person turns colours.
  if seconds > 0:
    timed(Stage.Compute, work.compute(seconds, faults))
    timed(Stage.Light, work.light)
  if Fault.Hoarded in faults: timed(Stage.Keep, work.keep)

  # Answer turns of colours: once for all of them, or each at once.
  for by in turns:
    if Fault.Bursting in faults: work.answerStaged(by, faults, timed)
    else: work.sheet.turn += by
  work.colourStaged(turns.len > 0, faults, timed)


func draw*(work: var Attractor, seconds: float, turns: openArray[float], faults: Faults) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  work.drawStaged(seconds, turns, faults, untimed)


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
    discard work.moveAll
    discard work.light
