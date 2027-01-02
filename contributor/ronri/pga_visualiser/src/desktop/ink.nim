## Draw shapes as Chromium inks them, so window and page draw one shape in same pixels.
##
## Page's letters, boxes and lines come from Skia, which Chromium draws with. Dear ImGui's own come
##   from triangles with soft edge, and differ by up to third of tone in each pixel at edge.
##   Rules below are Skia's, each held by comparison with picture of page (PROVENANCE.md, "One
##   look of both front-ends"). `ink_letters.nim` and `ink_shapes.nim` draw through them.
##
##   |-----------|------------------------------------------------------------------------------|
##   | Rule      | What Skia does                                                               |
##   |-----------|------------------------------------------------------------------------------|
##   | Edges     | Each curve turns into 2 to 64 straight steps, by how far it bends            |
##   | Heights   | Each step ends at quarter of pixel in height, and keeps its place across     |
##   | Rectangle | Outline that is one rectangle alone keeps its heights too                    |
##   | Coverage  | Pixel takes share of its area that lies inside those edges                   |
##   | Circles   | Quarter of one is one curve where that strays little, and two otherwise      |
##   | Hairlines | Line of one pixel inks two pixels beside it at each step of its longer way   |
##   |-----------|------------------------------------------------------------------------------|
##
## Skia adds coverage up by quarter of row, and drops fraction of 1/255 at each.
##   Sum here is exact, then dropped once, so it stands up to three hundredths of tone apart.
##   Corner of wide ring stands up to seven hundredths apart, since Skia rounds its steps there.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}
when not defined(release):  # Flag given here would undo `-O3` of release build.
  {.localPassC: "-O2".}  # Debug build inks each frame too; smallest routines keep no stack trace.

import std/[bitops, math, strformat]



#[ Configuration ]#

const
  SIDE_AREA_MAX* = 160
    ## Bound width and height that are inked at once: largest title on screen of density 4.
  SHIFT_STEPS_MAX = 6  ## Bound halvings of one curve, as Skia does.
  FINE = 256.0  ## Count parts of pixel that bend of curve is measured in.
  STRAY = 0.0607
    ## Bound how far one curve strays from quarter of circle, as share of its radius.
  REACH = sqrt(2.0) - 1
    ## Place where tangents of eighth of circle meet, along each axis, as share of radius.
  DIAGONAL = sqrt(0.5)  ## Place middle of quarter this far along each axis, likewise.

static:
  doAssert SIDE_AREA_MAX in 32..1024,
    &"Side of area must be in range 32..1024; got `{SIDE_AREA_MAX}`."



#[ Areas ]#

type
  Place* = object  ## Define point in pixels of area, with height downward.
    x*, y*: float

  Area* = object  ## Define share of each pixel that lies inside outline, in rows from top.
    width*, height*: int
    shares: array[SIDE_AREA_MAX * SIDE_AREA_MAX, float32]


proc clear*(area: var Area; width, height: int) =
  ## Clear area, and give it its size.
  doAssert width in 1..SIDE_AREA_MAX and height in 1..SIDE_AREA_MAX,
    &"Area must fit {SIDE_AREA_MAX} pixels each way; got `{width}x{height}`."
  (area.width, area.height) = (width, height)
  for i in 0..<width * height: area.shares[i] = 0


proc share*(area: var Area; column, row: int; share: float) {.stackTrace: off.} =
  ## Set share of one pixel.
  area.shares[row * area.width + column] = float32(share)


func coverage*(area: Area; column, row: int): uint8 {.stackTrace: off.} =
  ## Read share of one pixel as number in 0 .. 255.
  uint8(255 * min(1.0'f32, abs(area.shares[row * area.width + column])) + 1e-3)



proc write*(area: Area, pixels: ptr UncheckedArray[uint8]) =
  ## Write coverage of area to pixels, in rows from top.
  for row in 0..<area.height:
    for column in 0..<area.width:
      pixels[row * area.width + column] = area.coverage(column, row)



#[ Edges ]#

func toQuarter(height: float): float {.stackTrace: off.} = floor(height * 4 + 0.5) / 4
  ## Round height to quarter of pixel, as Skia does with end of each step.


func toRight(side, left, right: float): float {.stackTrace: off.} =
  ## Measure area between edge of height one and side of pixel, where edge runs from left to right.
  if side <= left: 0.0
  elif side >= right: side - (left + right) / 2
  else: (side - left)^2 / (2 * (right - left))


func addEdge(area: var Area; a, b: Place) {.stackTrace: off.} =
  ## Add change that edge makes to each pixel over one before it, signed by its way.
  ##   Edge covers all that lies right of it, and that is one change however wide area is.
  ##     So cost is linear in pixels that edge passes; `settle` adds changes up once.
  if a.y == b.y: return
  let
    (top, foot, sign) = if a.y < b.y: (a, b, 1.0) else: (b, a, -1.0)
    slope = (foot.x - top.x) / (foot.y - top.y)
  for row in max(0, int(floor(top.y)))..<min(area.height, int(ceil(foot.y))):
    # Cut edge to this row.
    let
      (from_y, until_y) = (max(top.y, float(row)), min(foot.y, float(row + 1)))
      (from_x, until_x) = (top.x + (from_y - top.y) * slope, top.x + (until_y - top.y) * slope)
      (left, right) = (min(from_x, until_x), max(from_x, until_x))
      weight = sign * (until_y - from_y)
      first = max(0, int(floor(left)))

    # Pixel takes area up to its right side less area up to its left one; past edge both grow
    #   alike, so change ends with pixel after edge, or with first one for edge left of area.
    var
      held = toRight(float(first), left, right)
      share_before = 0.0
    for column in first..min(area.width - 1, max(first, int(floor(right)) + 1)):
      let
        until = toRight(float(column + 1), left, right)
        share = until - held
      area.shares[row * area.width + column] += float32(weight * (share - share_before))
      (held, share_before) = (until, share)


func settle*(area: var Area) =
  ## Add up changes along each row, once every edge is added: each pixel then holds its share.
  for row in 0..<area.height:
    var sum = 0.0'f32
    for column in 0..<area.width:
      sum += area.shares[row * area.width + column]
      area.shares[row * area.width + column] = sum


func addRectangle*(area: var Area; a, b: Place) =
  ## Add rectangle between two corners, whose sides Skia keeps where they are.
  area.addEdge(Place(x: min(a.x, b.x), y: a.y), Place(x: min(a.x, b.x), y: b.y))
  area.addEdge(Place(x: max(a.x, b.x), y: b.y), Place(x: max(a.x, b.x), y: a.y))


func addLine*(area: var Area; a, b: Place) {.stackTrace: off.} =
  ## Add straight step, each end at quarter of pixel in height.
  area.addEdge(Place(x: a.x, y: a.y.toQuarter), Place(x: b.x, y: b.y.toQuarter))


func shiftSteps(bend_x, bend_y: int): int =
  ## Find how often to halve curve, from how far it bends in 1/256 of pixel.
  let
    (across, down) = (abs(bend_x), abs(bend_y))
    distance = (if across > down: across + down div 2 else: down + across div 2) + 16
  if distance shr 5 == 0: 0 else: (fastLog2(distance shr 5) + 1) div 2


func addQuadratic*(area: var Area; start, middle, finish: Place) =
  ## Add curve whose height never turns, walked downward.
  ##   Step that ends at height it began at is left out, and next one starts where it did.
  let
    is_up = start.y > finish.y
    (a, c) = if is_up: (finish, start) else: (start, finish)
    drop = a.y.toQuarter - a.y  # Skia walks whole curve from rounded start.
    last = c.y.toQuarter
    bend_x = 2 * int(middle.x * FINE) - int(a.x * FINE) - int(c.x * FINE)
    bend_y = 2 * int(middle.y * FINE) - int(a.y * FINE) - int(c.y * FINE)
    shift = shiftSteps(ashr(bend_x, 2), ashr(bend_y, 2))
    count = 1 shl clamp(shift, 1, SHIFT_STEPS_MAX)
  var from_step = Place(x: a.x, y: a.y.toQuarter)
  for i in 1..count:
    let
      t = i / count
      u = 1 - t
      y = u * u * a.y + 2 * u * t * middle.y + t * t * c.y + drop
      until_step = Place(
        x: u * u * a.x + 2 * u * t * middle.x + t * t * c.x,
        y: if i == count: last else: min(last, y.toQuarter),
      )
    if until_step.y == from_step.y: continue
    if is_up: area.addEdge(until_step, from_step) else: area.addEdge(from_step, until_step)
    from_step = until_step


func bendCubic(a, b, c, d: int): int =
  ## Measure how far cubic stands from its chord along one axis, at third and at two thirds.
  let
    first = ashr((8 * a - 15 * b + 6 * c + d) * 19, 9)
    second = ashr((a + 6 * b - 15 * c + 8 * d) * 19, 9)
  max(abs(first), abs(second))


func addCubic(area: var Area, points: array[4, Place]) =
  ## Add cubic whose height never turns, walked downward.
  ##   Step that ends at height it began at moves next one's start, unlike that of quadratic.
  let
    is_up = points[0].y > points[3].y
    p = if is_up: [points[3], points[2], points[1], points[0]] else: points
    (first, last) = (p[0].y.toQuarter, p[3].y.toQuarter)
  if first == last: return
  var fine: array[4, tuple[x, y: int]]
  for i, point in p: fine[i] = (int(point.x * FINE), int(point.y * FINE))
  let
    bend_x = bendCubic(fine[0].x, fine[1].x, fine[2].x, fine[3].x)
    bend_y = bendCubic(fine[0].y, fine[1].y, fine[2].y, fine[3].y)
    count = 1 shl min(shiftSteps(bend_x, bend_y) + 1, SHIFT_STEPS_MAX)
  var
    from_step = Place(x: p[0].x, y: first)
    y_before = first
  for i in 1..count:
    let
      t = i / count
      u = 1 - t
      (w0, w1, w2, w3) = (u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t)
      y =
        if i == count: last
        else: w0 * p[0].y + w1 * p[1].y + w2 * p[2].y + w3 * p[3].y + first - p[0].y
    y_before = max(y, y_before)
    let until_step = Place(
      x: w0 * p[0].x + w1 * p[1].x + w2 * p[2].x + w3 * p[3].x,
      y: min(last, y_before.toQuarter),
    )
    if is_up: area.addEdge(until_step, from_step) else: area.addEdge(from_step, until_step)
    from_step = until_step
    if y_before.toQuarter > last: break


func mix(a, b: Place, t: float): Place =
  ## Find point between two, at share `t` of way.
  Place(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)


func addQuadraticTurning*(area: var Area; a, b, c: Place) =
  ## Add any quadratic, cut where its height turns.
  let
    bend = a.y - 2 * b.y + c.y
    t = if bend == 0: 0.0 else: (a.y - b.y) / bend
  if (a.y - b.y) * (b.y - c.y) >= 0 or t <= 0 or t >= 1:
    area.addQuadratic(a, b, c)
    return

  # Level points beside cut, so neither part turns by rounding.
  let
    (before, after) = (mix(a, b, t), mix(b, c, t))
    cut = mix(before, after, t)
  area.addQuadratic(a, Place(x: before.x, y: cut.y), cut)
  area.addQuadratic(cut, Place(x: after.x, y: cut.y), c)


func addCubicTurning*(area: var Area; a, b, c, d: Place) =
  ## Add any cubic, cut at each of two places at most where its height turns.
  let
    edge = 1e-6  # Turn this near end is that end.
    square = d.y - a.y + 3 * (b.y - c.y)
    slope = 2 * (a.y - 2 * b.y + c.y)
    level = b.y - a.y
  var
    turns = [1.0, 1.0]
    rest = [a, b, c, d]
    cut_before = 0.0

  # Solve for where height stands still; share outside curve stays at its end.
  if abs(square) < 1e-9:
    if slope != 0: turns[0] = -level / slope
  else:
    let inside = slope * slope - 4 * square * level
    if inside >= 0:
      let half = -0.5 * (slope + (if slope < 0: -sqrt(inside) else: sqrt(inside)))
      turns[0] = half / square
      if half != 0: turns[1] = level / half
  if turns[0] > turns[1]: swap(turns[0], turns[1])

  # Cut from front, so each cut leaves shorter curve behind it.
  for turn in turns:
    if turn <= cut_before + edge or turn >= 1 - edge: continue
    let
      t = (turn - cut_before) / (1 - cut_before)
      (ab, bc, cd) = (mix(rest[0], rest[1], t), mix(rest[1], rest[2], t), mix(rest[2], rest[3], t))
      (abc, bcd) = (mix(ab, bc, t), mix(bc, cd, t))
      cut = mix(abc, bcd, t)
      height_first = if cut_before > 0: rest[0].y else: ab.y
    area.addCubic([rest[0], Place(x: ab.x, y: height_first), Place(x: abc.x, y: cut.y), cut])
    rest = [cut, Place(x: bcd.x, y: cut.y), cd, rest[3]]
    cut_before = turn
  area.addCubic(rest)



#[ Hairlines ]#

func addTouch(area: var Area; column, row: int; share: float) {.stackTrace: off.} =
  ## Lay share of ink over what pixel holds already, as each step of hairline is drawn on its own.
  if column notin 0..<area.width or row notin 0..<area.height: return
  let held = area.shares[row * area.width + column]
  area.shares[row * area.width + column] = held + float32(share) * (1 - held)


func addHair*(area: var Area; a, b: Place) {.stackTrace: off.} =
  ## Add line of one pixel's width: along longer way, each step inks two pixels beside line.
  ##   Step that line enters or leaves part-way is inked by that part.
  let
    is_level = abs(b.x - a.x) > abs(b.y - a.y)
    (p, q) = if is_level: ((a.x, a.y), (b.x, b.y)) else: ((a.y, a.x), (b.y, b.x))
    (start, finish) = if p[0] <= q[0]: (p, q) else: (q, p)
    (first, last) = (int(floor(start[0])), int(ceil(finish[0])))
  if finish[0] - start[0] < 1e-6: return  # Line of no length has no way to go.
  let slope = (finish[1] - start[1]) / (finish[0] - start[0])
  for step in first..<last:
    let
      part = min(finish[0], float(step + 1)) - max(start[0], float(step))
      off = start[1] + slope * (float(step) + 0.5 - start[0]) + 0.5
      (low, share) = (int(floor(off)), off - floor(off))
    for (across, ink) in [(low - 1, (1 - share) * part), (low, share * part)]:
      if is_level: area.addTouch(step, across, ink) else: area.addTouch(across, step, ink)


func addHairQuadratic(area: var Area; a, b, c: Place) =
  ## Add curve one pixel wide, halved until each step strays by less than pixel.
  let
    (far_x, far_y) = (int(ceil(abs((a.x + c.x) / 2 - b.x))), int(ceil(abs((a.y + c.y) / 2 - b.y))))
    stray = if far_x > far_y: far_x + far_y div 2 else: far_y + far_x div 2
    count = 1 shl (if stray == 0: 0 else: (fastLog2(stray) + 2) div 2)
  var before = a
  for i in 1..count:
    let
      t = i / count
      u = 1 - t
      after = if i == count: c else: Place(
        x: u * u * a.x + 2 * u * t * b.x + t * t * c.x,
        y: u * u * a.y + 2 * u * t * b.y + t * t * c.y,
      )
    area.addHair(before, after)
    before = after



#[ Circles ]#

iterator curves(centre: Place; radius: float; is_right, is_low: bool): array[3, Place] =
  ## Yield curves that Skia bends through quarter of circle, from its side to its pole.
  let
    across = if is_right: radius else: -radius
    down = if is_low: radius else: -radius
    side = Place(x: centre.x + across, y: centre.y)
    pole = Place(x: centre.x, y: centre.y + down)
    middle = Place(x: centre.x + across * DIAGONAL, y: centre.y + down * DIAGONAL)
  if STRAY * radius <= 0.25: yield [side, Place(x: side.x, y: pole.y), pole]
  else:
    yield [side, Place(x: side.x, y: centre.y + down * REACH), middle]
    yield [middle, Place(x: centre.x + across * REACH, y: pole.y), pole]


func addArc*(
  area: var Area; centre: Place; radius: float; is_right, is_low, is_downward: bool
) =
  ## Add quarter of circle in one corner of box, walked up or down.
  if radius <= 0: return
  for curve in curves(centre, radius, is_right, is_low):
    if is_low == is_downward: area.addQuadratic(curve[0], curve[1], curve[2])
    else: area.addQuadratic(curve[2], curve[1], curve[0])


func addHairArc*(area: var Area; centre: Place; radius: float; is_right, is_low: bool) =
  ## Add quarter of circle one pixel wide.
  if radius <= 0: return
  for curve in curves(centre, radius, is_right, is_low):
    area.addHairQuadratic(curve[0], curve[1], curve[2])



#[ Softness ]#

func blurLine(line: var openArray[float32], weights: openArray[float]) =
  ## Mix each value of line with its neighbours by weights, whose middle is its own.
  var held {.noinit.}: array[SIDE_AREA_MAX, float32]
  for i, value in line: held[i] = value
  let reach = weights.len div 2
  for i in 0..line.high:
    var sum = 0.0
    for step, weight in weights:
      let at = i + step - reach
      if at in 0..line.high: sum += weight * float(held[at])
    line[i] = float32(sum)


proc blur*(area: var Area, sigma: float) =
  ## Blur area as shadow of page is, whose blur is twice `sigma`.
  ##   Skia spreads wide one by three runs of equal weights, and narrow one by bell curve.
  const weights_max = 63
  var
    weights: array[weights_max, float]
    line: array[SIDE_AREA_MAX, float32]
  let
    is_wide = sigma >= 2
    count =
      if is_wide: int(floor(sigma * 3 * sqrt(2 * PI) / 4 + 0.5)) or 1
      else: 2 * int(ceil(3 * sigma)) + 1
    passes = if is_wide: 3 else: 1
  doAssert count <= weights_max, &"Blur must reach at most {weights_max} pixels; got `{count}`."
  var sum = 0.0
  for i in 0..<count:
    let off = float(i - count div 2)
    weights[i] = if is_wide: 1.0 else: exp(-off * off / (2 * sigma * sigma))
    sum += weights[i]
  for i in 0..<count: weights[i] /= sum
  for _ in 1..passes:
    for row in 0..<area.height:
      let first = row * area.width
      area.shares.toOpenArray(first, first + area.width - 1).blurLine(
        weights.toOpenArray(0, count - 1)
      )
    for column in 0..<area.width:
      for row in 0..<area.height: line[row] = area.shares[row * area.width + column]
      line.toOpenArray(0, area.height - 1).blurLine(weights.toOpenArray(0, count - 1))
      for row in 0..<area.height: area.shares[row * area.width + column] = line[row]
