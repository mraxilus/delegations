## Draw line around outline: find outline of both its sides, each half its thickness away.
##   Internal of glazier: `areas.nim` draws through it, and no user imports it.
##     So its names can change with any version.
##   Port of source of Skia at milestone 159, as `walks.nim` says.
##   |--------------|-----------------------------------------------|---------------------|
##   | Name here    | Name there                                    | File there          |
##   |--------------|-----------------------------------------------|---------------------|
##   | `Line`       | `SkPathStroker`                               | `SkStroke.cpp`      |
##   | `beside`     | `quadPerpRay`, `conicPerpRay`, `cubicPerpRay` | same                |
##   | `standstill` | `cubicPerpRay`, `SkEvalCubicAt`               | same                |
##   | `bend`       | `intersectRay`                                | same                |
##   | `isNear`     | `strokeCloseEnough`                           | same                |
##   | `follow`     | `quadStroke`, `conicStroke`, `cubicStroke`    | same                |
##   | `isStraight` | `CheckQuadLinear`, `CheckCubicLinear`         | same                |
##   | `boxLine`    | `SkStroke::strokeRect`                        | same                |
##   | `join`       | `MiterJoiner`, `RoundJoiner`, `BluntJoiner`   | `SkStrokerPriv.cpp` |
##   | `addArc`     | `SkConic::BuildUnitArc`                       | `SkGeometry.cpp`    |
##   | `findBends`  | `SkFindCubicMaxCurvature`                     | same                |
##   | `findCusp`   | `SkFindCubicCusp`                             | same                |
##   |--------------|-----------------------------------------------|---------------------|
##
##   Curve is followed by quadratic curves, halved until each strays by quarter of pixel at most.
##     Rejected: many short straight steps, since walk rounds height of each to quarter of pixel.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./outlines

{.localPassC: FLAGS_INK.}


const  #  Fix what counts as none, and how far side may stray.
  NEAR = 1'f32 / 4096  ## Bound length and cosine that count as none.
  STRAY_MOST = 0.25'f32  ## Bound how far side strays from curve before it is halved, in pixels.



#[ Lines ]#

type  #  Define line, and how it goes round corners.
  Joint* {.pure.} = enum  ## Define how sides of line go round corner of outline.
    Miter,  ## Mark sides that run on until they meet, but not too far.
    Round,  ## Mark sides that keep their distance from corner.

  Side = range[0..1]  ## Define side of line: left one, seen along it on screen, then right one.

  Line* = object  ## Define line while it is drawn; its sides grow to those of longest one, once.
    sides: array[Side, Outline]
    cusps: Outline  ## Hold circles that stand where cubic turns back at one point.
    reach: float32  ## Hold half of thickness.
    miter: float32  ## Hold how many times half of thickness corner reaches at most.
    joint: Joint
    at: Point  ## Hold where line stands.
    before, first: Point  ## Hold steps of length one to its left side, there and at its start.
    count: int  ## Count pieces of part that is drawn.
    is_straight: bool  ## Tell whether piece before was straight.


func lengthen(step: Point, length: float32): Point =
  ## Give step such length; one with none points right.
  let scale = float(length) / sqrt(float(step.x) * step.x + float(step.y) * step.y)
  result = Point(x: float32(step.x * scale), y: float32(step.y * scale))
  if step == Point() or result == Point(): result = Point(x: length)

func toLeft(step: Point): Point = Point(x: step.y, y: -step.x)
  ## Turn step to left side.

func toRight(step: Point): Point = Point(x: -step.y, y: step.x)
  ## Turn step to right side.

func dot(a, b: Point): float32 = a.x * b.x + a.y * b.y
  ## Tell how far two steps go one way.

func cross(a, b: Point): float32 = a.x * b.y - a.y * b.x
  ## Tell how far second step turns off first, positive to right.



#[ Joints ]#

func addArc(outline: var Outline; at, before, after: Point; reach: float32; is_right: bool) =
  ## Go round corner by arcs of quarter of circle at most.
  const quarters = [
    Point(x: 1), Point(x: 1, y: 1), Point(y: 1), Point(x: -1, y: 1), Point(x: -1),
  ]
  let
    turn = if is_right: cross(before, after) else: -cross(before, after)
    finish = Point(x: dot(before, after), y: turn)  # Seen from `before`, which points right.
  let (along, aside) = (before * reach, before.toRight * (if is_right: reach else: -reach))

  template place(step: Point): Point =
    ## Turn step back, and find point there.
    let one = step
    Point(x: one.x * along.x + one.y * aside.x + at.x, y: one.y * aside.y + one.x * along.y + at.y)

  let count = if finish.y == 0: 2 elif finish.x <= 0: 1 else: 0
  for i in 0..<count: outline.roundTo(place(quarters[2*i+1]), place(quarters[2*i+2]))

  # Add rest, whose tangents meet on line between its ends.
  let
    start = quarters[2*count]
    cosine = dot(start, finish)
  if cosine >= 1: return
  let
    half = sqrt((1 + cosine) / 2)
    corner = lengthen(start + finish, 1 / half)
  if abs(corner.x - start.x) > NEAR or abs(corner.y - start.y) > NEAR:
    outline.roundTo(place(corner), place(finish), half)


func join(line: var Line, after: Point, is_straight: bool) =
  ## Take both sides round corner where line stands, on to piece that starts with `after`.
  ##   Inner side goes through corner itself, so pieces shorter than line is wide leave no gap.
  ##   Where line turns straight back, neither side is inner one, so left one goes round.
  ##     Skia has that for joint that can have point alone, i.e. for `miter` above 1.
  ##   Joint that never has point takes its corner where line goes straight on, too.
  let
    share = dot(line.before, after)
    is_cut = line.joint == Joint.Miter and line.miter <= 1  # No joint has point.
  if share >= 0 and 1 - share <= NEAR and not is_cut: return
  let
    is_back = line.joint == Joint.Miter and not is_cut and share < 0 and 1 + share <= NEAR
    is_right = is_back or line.before.x * after.y > line.before.y * after.x
    outer: Side = if is_right: 0 else: 1
    sign = if is_right: 1'f32 else: -1'f32
    (a, b) = (line.before * sign, after * sign)

  template side: untyped = line.sides[outer]
    ## Name outer side.

  case line.joint
  of Joint.Round: side.addArc(line.at, a, b, line.reach, is_right)
  of Joint.Miter:
    let
      half = sqrt((1 + share) / 2)  # Sine of half angle between both pieces.
      has_point = not (is_back or is_cut) and
          (if share == 0: line.miter * line.miter >= 2 else: half >= 1 / line.miter)
    if has_point:
      # Sharp corner finds its middle from difference, which is longer than sum.
      let
        turned = Point(x: b.y - a.y, y: a.x - b.x)
        middle =
          if share == 0: (a + b) * line.reach
          elif share < 0: lengthen(if is_right: turned else: turned * -1, line.reach / half)
          else: lengthen(a + b, line.reach / half)
      if line.is_straight: side.last = line.at + middle else: side.lineTo(line.at + middle)
    if not has_point or not is_straight: side.lineTo(line.at + b * line.reach)
  line.sides[1-outer].lineTo(line.at)
  line.sides[1-outer].lineTo(line.at - b * line.reach)


func addCircle(outline: var Outline, at: Point, radius: float32) =
  ## Add circle as part of its own, by its box, as Skia does; middle of box can part from `at`.
  let
    (left, top, right, foot) = (at.x - radius, at.y - radius, at.x + radius, at.y + radius)
    middle = Point(
      x: float32((float(left) + float(right)) / 2), y: float32((float(top) + float(foot)) / 2)
    )
  outline.moveTo Point(x: right, y: middle.y)
  outline.roundTo(Point(x: right, y: foot), Point(x: middle.x, y: foot))
  outline.roundTo(Point(x: left, y: foot), Point(x: left, y: middle.y))
  outline.roundTo(Point(x: left, y: top), Point(x: middle.x, y: top))
  outline.roundTo(Point(x: right, y: top), Point(x: right, y: middle.y))


func begin(line: var Line, along: Point, is_straight: bool): Point =
  ## Begin piece that sets out so, and give its step of length one to left side.
  result = lengthen(along, 1).toLeft
  if line.count == 0:
    line.first = result
    line.sides[0].moveTo(line.at + result * line.reach)
    line.sides[1].moveTo(line.at - result * line.reach)
  else: line.join(result, is_straight)
  line.is_straight = is_straight


func finish(line: var Line; at, before: Point) =
  ## End piece at point.
  (line.at, line.before) = (at, before)
  inc line.count


func lineTo(line: var Line, b: Point) =
  ## Draw straight piece.
  if abs(b.x - line.at.x) <= NEAR * STRAY_MOST and abs(b.y - line.at.y) <= NEAR * STRAY_MOST:
    return
  let after = line.begin(b - line.at, is_straight = true)
  line.sides[0].lineTo(b + after * line.reach)
  line.sides[1].lineTo(b - after * line.reach)
  line.finish(b, after)



#[ Curves ]#

type  #  Define stretch of side, and what is drawn for it.
  Fit {.pure.} = enum  ## Define what stretch of side is.
    Halved, Straight, Bent

  Stretch = object  ## Define stretch of one side beside curve.
    ends: array[2, Point]  ## Hold points where it starts and ends.
    along: array[2, Point]  ## Hold steps along it there, half as long as line is thick.
    corner: Point  ## Hold point that bends it.
    shares: array[2, float32]  ## Hold shares of curve that it starts and ends at.
    is_opposed: bool  ## Tell that both steps lie on one line, and point apart.


func standstill(p: array[4, Point], t: float32): Point =
  ## Find way that cubic takes at share where it stands still, i.e. at doubled end or cusp.
  ##   At cusp, that is way in which part before it ends.
  if t <= NEAR: result = p[2] - p[0]
  elif 1 - t <= NEAR: result = p[3] - p[1]
  else:
    let
      (ab, bc, cd) = (mix(p[0], p[1], t), mix(p[1], p[2], t), mix(p[2], p[3], t))
      before = mix(ab, bc, t)
      at = mix(before, mix(bc, cd, t), t)
    for start in [before, ab, p[0]]:
      if at != start: return at - start
  if result == Point(): result = p[3] - p[0]


func evaluate(curve: Curve, t: float32): tuple[at, along: Point] =
  ## Find point at share of curve, and way that curve takes there.
  ##   Points of quadratic curve and of arc are apart, since `curveTo` draws others as lines.
  let p = curve.points
  case curve.kind
  of KindPiece.Move, KindPiece.Line: (mix(p[0], p[1], t), p[1] - p[0])
  of KindPiece.Quadratic:
    let
      (square, linear) = (p[2] - p[1] * 2 + p[0], (p[1] - p[0]) * 2)
      along = ((p[2] - p[1] - (p[1] - p[0])) * t + (p[1] - p[0])) * 2
    ((square * t + linear) * t + p[0], along)
  of KindPiece.Round:
    let
      far = p[1] * curve.weight
      (square, linear) = (p[2] - far * 2 + p[0], (far - p[0]) * 2)
      slope = 2 * (curve.weight - 1)
      whole = (-slope * t + slope) * t + 1
      point = (square * t + linear) * t + p[0]
      (across, bend) = (p[2] - p[0], (p[1] - p[0]) * curve.weight)
      along = ((across * curve.weight - across) * t + (across - bend - bend)) * t + bend
    (Point(x: point.x / whole, y: point.y / whole), along)
  of KindPiece.Cubic:
    let
      cube = p[3] + (p[1] - p[2]) * 3 - p[0]
      square = p[2] - p[1] * 2 + p[0]
      linear = p[1] - p[0]
    var along = (cube * t + square * 2) * t + linear
    if (t == 0 and p[0] == p[1]) or (t == 1 and p[2] == p[3]): along = Point()
    if along == Point(): along = p.standstill(t)
    (((cube * t + square * 3) * t + linear * 3) * t + p[0], along)


func beside(line: Line, curve: Curve, side: Side, t: float32): tuple[at, along: Point] =
  ## Find point of side at share of curve, and step along it.
  let
    (at, way) = curve.evaluate(t)
    along = lengthen(if way == Point(): curve.points[2] - curve.points[0] else: way, line.reach)
  if side == 0: (at + along.toLeft, along) else: (at - along.toLeft, along)

func spread(a, b: Point): float32 = dot(a - b, a - b)
  ## Find distance between points, squared.


func spreadFrom(at, start, along: Point): float32 =
  ## Find distance of point from straight stretch, squared; past its ends, that from start.
  let share = dot(along, at - start) / dot(along, along)
  if share in 0'f32..1'f32: spread(start + along * share, at) else: spread(at, start)


func bend(stretch: var Stretch): Fit =
  ## Find point that bends stretch, where steps along both its ends meet.
  let
    (a, b) = (stretch.along[0], stretch.along[1])
    turn = cross(a, b)
  stretch.is_opposed = false
  if turn == 0:
    stretch.is_opposed = dot(a, b) < 0
    return Fit.Straight
  let
    between = stretch.ends[0] - stretch.ends[1]
    (near, far) = (cross(b, between), cross(a, between))
  if (near >= 0) == (far >= 0):  # Steps meet past one end.
    let stray = max(
      spreadFrom(stretch.ends[0], stretch.ends[1], b),
      spreadFrom(stretch.ends[1], stretch.ends[0], a),
    )
    return if stray <= STRAY_MOST * STRAY_MOST: Fit.Straight else: Fit.Halved
  let share = near / turn
  if share <= share - 1:  # Steps are so near one line that sum loses one.
    stretch.is_opposed = dot(a, b) < 0
    return Fit.Straight
  stretch.corner = stretch.ends[0] + a * share
  Fit.Bent


func isSharp(stretch: Stretch): bool =
  ## Tell whether bend of stretch is narrower than right angle.
  let
    (a, b) = (stretch.corner - stretch.ends[0], stretch.corner - stretch.ends[1])
    (shorter, longer) = if dot(a, a) > dot(b, b): (b, a) else: (a, b)
  shorter != Point() and dot(lengthen(shorter, dot(longer, longer)), longer) > 0


func isNear(stretch: Stretch; at, on_curve: Point): bool =
  ## Tell whether bent stretch goes by its middle point `at`, which lies beside `on_curve`.
  let
    (a, b, c) = (stretch.ends[0], stretch.corner, stretch.ends[1])
    (square, linear) = (c - b * 2 + a, (b - a) * 2)

  template on(t: float32): Point = (square * t + linear) * t + a
    ## Find point at share of stretch.

  # Take curve that passes near enough by its middle, and refuse one whose box is too far off.
  if spread(at, on(0.5)) <= STRAY_MOST * STRAY_MOST: return true
  if at.x + STRAY_MOST < min(a.x, min(b.x, c.x)) or at.x - STRAY_MOST > max(a.x, max(b.x, c.x)) or
      at.y + STRAY_MOST < min(a.y, min(b.y, c.y)) or at.y - STRAY_MOST > max(a.y, max(b.y, c.y)):
    return false

  # Measure along line from curve through point.
  let
    way = on_curve - at
    (r0, r1, r2) = (cross(way, a - at), cross(way, b - at), cross(way, c - at))
    (shares, count) = findRoots(r2 + (r0 - 2 * r1), 2 * (r1 - r0), r0)
  if count != 1: return false
  let stray = STRAY_MOST * (1 - abs(shares[0] - 0.5) * 2)
  spread(at, on(shares[0])) <= stray * stray


func isHalvable(stretch: Stretch): bool =
  ## Tell whether number stands between shares of both ends.
  let middle = (stretch.shares[0] + stretch.shares[1]) * 0.5
  stretch.shares[0] < middle and middle < stretch.shares[1]


func follow(
  line: var Line,
  curve: Curve,
  side: Side,
  stretch: Stretch,
  depth: int,
  has_met: var bool,
) =
  ## Draw stretch of side beside curve, in halves where one curve strays too far.
  ##   `has_met` tells of cubic that steps along both ends of some stretch met.
  var
    stretch = stretch
    fit = stretch.bend
  let
    is_cubic = curve.kind == KindPiece.Cubic
    middle = (stretch.shares[0] + stretch.shares[1]) * 0.5
    beside_middle = line.beside(curve, side, middle)
  if is_cubic and not has_met:
    if fit == Fit.Bent: has_met = true
    else:
      let
        is_short = spread(stretch.ends[0], stretch.ends[1]) <= STRAY_MOST * STRAY_MOST
        stray = spreadFrom(beside_middle.at, stretch.ends[0], stretch.ends[1] - stretch.ends[0])
      fit =
        if (fit == Fit.Straight or is_short) and stray < STRAY_MOST * STRAY_MOST: Fit.Straight
        else: Fit.Halved
  elif is_cubic and fit == Fit.Straight and stretch.is_opposed: fit = Fit.Halved
  if fit == Fit.Bent:
    let is_near = stretch.isNear(beside_middle.at, curve.evaluate(middle).at)
    if not is_near or stretch.isSharp: fit = Fit.Halved

  # Draw it, or halve it; stop where it is halved often, or where half has no middle of its own.
  let depth_most = if not is_cubic: 16 elif has_met: 24 else: 15
  if fit == Fit.Halved and depth >= depth_most: fit = Fit.Straight
  case fit
  of Fit.Bent: line.sides[side].quadraticTo(stretch.corner, stretch.ends[1])
  of Fit.Straight: line.sides[side].lineTo(stretch.ends[1])
  of Fit.Halved:
    var (before, after) = (stretch, stretch)
    (before.ends[1], before.along[1], before.shares[1]) =
      (beside_middle.at, beside_middle.along, middle)
    (after.ends[0], after.along[0], after.shares[0]) =
      (beside_middle.at, beside_middle.along, middle)
    for half in [before, after]:
      if not half.isHalvable:
        line.sides[side].lineTo(stretch.ends[1])
        return
      line.follow(curve, side, half, depth + 1, has_met)

func isNone(step: Point): bool = step.x * step.x + step.y * step.y == 0
  ## Tell whether step is too short to have way.


func findBends(curve: Curve): tuple[shares: array[3, float32], count: int] =
  ## Find shares of curve, between 0 and 1, where it bends most, in order.
  ##   Curve that lies on one line can turn back there alone.

  template p: untyped = curve.points
    ## Name points of curve.

  template put(share: float32) =
    ## Keep share that lies between, and that none before it equals.
    let one = share
    if one > 0 and one < 1 and (result.count == 0 or result.shares[result.count-1] != one):
      result.shares[result.count] = one
      inc result.count

  # Take quadratic curve and arc, which bend most at one place.
  if curve.kind != KindPiece.Cubic:
    let (a, b) = (p[1] - p[0], p[0] - p[1] - p[1] + p[2])
    if dot(b, b) != 0: put(-dot(a, b) / dot(b, b))
    return

  # Solve 𝐹′ · 𝐹″ = 0, which is cubic equation.
  let
    (a, b) = (p[1] - p[0], p[2] - p[1] * 2 + p[0])
    c = p[3] + (p[1] - p[2]) * 3 - p[0]
    (cube, square) = (c.x * c.x + c.y * c.y, 3 * b.x * c.x + 3 * b.y * c.y)
    slope = 2 * b.x * b.x + c.x * a.x + (2 * b.y * b.y + c.y * a.y)
    level = a.x * b.x + a.y * b.y
  if abs(cube) <= NEAR:
    let (shares, count) = findRoots(square, slope, level)
    for i in 0..<count: put(shares[i])
    return
  let
    inverse = 1 / cube
    (u, v, w) = (square * inverse, slope * inverse, level * inverse)
    q = (u * u - v * 3) / 9
    r = (2 * u * u * u - 9 * u * v + 27 * w) / 54
    inside = r * r - q * q * q
    third = u / 3
  if inside < 0:
    let
      turn = arccos(clamp(r / sqrt(q * q * q), -1, 1))
      reach = -2 * sqrt(q)
    for around in [0'f32, -2 * PI, 2 * PI]:  # Shares rise in this order.
      put(reach * cos((turn + around) / 3) - third)
  else:
    var root = pow(abs(r) + sqrt(inside), 0.3333333'f32)
    if r > 0: root = -root
    if root != 0: root += q / root
    put(root - third)


func isStraight(curve: Curve): bool =
  ## Tell whether curve lies on one line.
  let last = LUT_COUNT_BY_KIND[curve.kind]
  var
    (from_index, until_index) = (0, 1)
    most = -1'f32

  template p: untyped = curve.points
    ## Name points of curve.

  for i in 0..<last:
    for j in i + 1 .. last:
      let far = max(abs(p[j].x - p[i].x), abs(p[j].y - p[i].y))
      if far > most: (from_index, until_index, most) = (i, j, far)
  let slack = most * most * (if curve.kind == KindPiece.Cubic: 0.00001'f32 else: 0.000005'f32)
  for i in 0..last:
    if i notin [from_index, until_index] and
        spreadFrom(p[i], p[from_index], p[until_index] - p[from_index]) > slack:
      return false
  true


func findCusp(curve: Curve): Option[float32] =
  ## Find share of cubic where its way turns back at one point.
  ##   That takes handles that cross, and curve that stands still there.

  template p: untyped = curve.points
    ## Name points of curve.

  func isOneSide(origin, way, a, b: Point): bool =
    ## Tell whether two points stand on one side of line.
    cross(way, a - origin) * cross(way, b - origin) >= 0

  if p[0] == p[1] or p[2] == p[3] or isOneSide(p[2], p[3] - p[2], p[0], p[1]) or
      isOneSide(p[0], p[1] - p[0], p[2], p[3]):
    return
  let
    still = (spread(p[1], p[0]) + spread(p[2], p[1]) + spread(p[3], p[2])) * 1e-8'f32
    (shares, count) = curve.findBends
  for i in 0..<count:
    let
      t = shares[i]
      along = ((p[3] + (p[1] - p[2]) * 3 - p[0]) * t + (p[2] - p[1] * 2 + p[0]) * 2) * t +
          (p[1] - p[0])
    if dot(along, along) < still: return some(t)


func curveTo(line: var Line, source: Curve) =
  ## Draw bent piece.
  ##   It starts where line stands, which can be rounding away from end of piece before.
  var curve = source
  curve.points[0] = line.at

  template p: untyped = curve.points
    ## Name points of curve.

  # Draw curve of doubled points as straight line.
  let
    last = LUT_COUNT_BY_KIND[curve.kind]
    is_cubic = curve.kind == KindPiece.Cubic
  var count_none = 0
  for i in 1..last: count_none += ord(isNone(p[i] - p[i-1]))
  if count_none >= last - 1:
    line.lineTo(p[last])
    return
  if curve.isStraight:  # Line goes to each place where it can turn back, and round it.
    let
      joint = line.joint
      (bends, count_bends) = curve.findBends
    for i in 0..<count_bends:
      let place = curve.evaluate(bends[i]).at
      if place == p[0] or place == p[last]: continue
      line.lineTo(place)
      line.joint = Joint.Round
    line.lineTo(p[last])
    line.joint = joint
    return

  # Follow both sides, whose halves start where cubic changes its bend.
  let start = p[if is_cubic and isNone(p[1]-p[0]): 2 else: 1] - p[0]
  if start.isNone:
    line.lineTo(p[last])
    return
  let before = line.begin(start, is_straight = false)
  var
    shares = [0'f32, 1, 1, 1]
    count = 1
  if is_cubic:
    let
      (a, b) = (p[1] - p[0], p[2] - p[1] * 2 + p[0])
      c = p[3] + (p[1] - p[2]) * 3 - p[0]
      (bends, count_bends) = findRoots(cross(b, c), cross(a, c), cross(a, b))
    for i in 0..<count_bends: shares[i+1] = bends[i]
    count += count_bends
  for i in 0..<count:
    for side in 0..1:
      var stretch: Stretch
      stretch.shares = [shares[i], shares[i+1]]
      for j in 0..1:
        (stretch.ends[j], stretch.along[j]) = line.beside(curve, side, stretch.shares[j])
      var has_met = false
      line.follow(curve, side, stretch, 0, has_met)
  if is_cubic:
    let cusp = curve.findCusp
    if cusp.isSome: line.cusps.addCircle(curve.evaluate(cusp.get).at, line.reach)
  var finish = p[last] - p[last-1]
  if is_cubic and finish.isNone: finish = p[3] - p[1]
  line.finish(p[last], if finish.isNone: before else: lengthen(finish, 1).toLeft)



#[ Parts ]#

func close(line: var Line, outline: var Outline, is_closed: bool) =
  ## Add both sides of part to outline: apart where it is closed, and as one part where it is open.
  if line.count > 0:
    if is_closed: line.join(line.first, line.is_straight)
    outline.add line.sides[0]
    outline.addBack(line.sides[1], is_apart = is_closed)
    if not is_closed: outline.lineTo(line.sides[0].points[0])  # Count of points matters to walk.
    outline.add line.cusps
  for side in line.sides.mitems: side.clear
  line.cusps.clear
  line.count = 0


func boxLine(line: Line; outline: var Outline; least, most: Point) =
  ## Draw line around rectangle as larger one less smaller one.
  let
    is_cut = line.joint == Joint.Miter and line.miter < sqrt(2'f32)  # Not even right angle.
    ways = [Point(x: 1), Point(y: 1), Point(x: -1), Point(y: -1)]

  func corners(least, most: Point; reach: float32): array[4, Point] =
    ## Find corners of box that stands so far past rectangle, clockwise from first.
    ##   It is given both corners, since routine that captures them takes memory for each call.
    let
      (left, top) = (least.x - reach, least.y - reach)
      (right, foot) = (most.x + reach, most.y + reach)
    [
      Point(x: left, y: top), Point(x: right, y: top), Point(x: right, y: foot),
      Point(x: left, y: foot),
    ]

  template goTo(place: Point, is_first: bool) =
    ## Go straight to place, or start there.
    if is_first: outline.moveTo(place) else: outline.lineTo(place)

  for i, corner in corners(least, most, line.reach):
    let (start, finish) = (corner - ways[(i+3) and 3] * line.reach, corner + ways[i] * line.reach)
    if line.joint == Joint.Miter and not is_cut: goTo(corner, i == 0)
    elif is_cut:
      if i > 0: goTo(start, false)
      goTo(finish, i == 0)
    else:
      goTo(start, i == 0)
      outline.roundTo(corner, finish)
  if is_cut: goTo(corners(least, most, line.reach)[0] + Point(y: line.reach), false)
  if 2 * line.reach < min(most.x - least.x, most.y - least.y):
    let within = corners(least, most, -line.reach)
    for i in countdown(3, 0): goTo(within[i], i == 3)


func addLine*(
  outline: var Outline;
  line: var Line;
  source: Outline;
  is_closed: bool;
  thickness, miter: float;
  joint: Joint;
) =
  ## Add outline of line so thick along source, whose parts are all closed or all open.
  ##   Ends of open part are cut straight, and part of one point adds nothing.
  (line.reach, line.miter, line.joint) = (float32(thickness) / 2, float32(miter), joint)
  line.count = 0
  for side in line.sides.mitems: side.clear
  line.cusps.clear
  let corners = if is_closed: source.findRectangle else: none(array[2, Point])
  if corners.isSome:
    line.boxLine(outline, corners.get[0], corners.get[1])
    return
  var start: Point
  line.at = start  # Part before first one has no way back.

  template finish() =
    ## Draw straight way back to start where part is closed, and end part.
    if is_closed: line.lineTo(start)
    line.close(outline, is_closed)

  for curve in source.curves:
    case curve.kind
    of KindPiece.Move:
      finish()
      start = curve.points[0]
      line.at = start
    of KindPiece.Line: line.lineTo(curve.points[1])
    else: line.curveTo(curve)
  finish()
