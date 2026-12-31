## Walk outline from top to foot, and give each pixel share of it that lies inside.
##   Internal of glazier: `areas.nim` fills through it, and no user imports it.
##     So its names can change with any version.
##   Port of software rasteriser of Skia at milestone 159, which Chromium 159 draws with on Linux.
##     `NOTICE.md` beside this file holds its copyright and its licence, BSD-3-Clause.
##   |-----------------|--------------------------------------|-----------------------|
##   | Name here       | Name there                           | File there            |
##   |-----------------|--------------------------------------|-----------------------|
##   | `Edge`          | `SkAnalyticEdge`, and its two curves | `SkAnalyticEdge.h`    |
##   | `begin…`, `go…` | `set…`, `update…` of same            | `SkAnalyticEdge.cpp`  |
##   | `divide`        | `quick_div`                          | same                  |
##   | `addEdges`      | `SkAnalyticEdgeBuilder`              | `SkEdgeBuilder.cpp`   |
##   | `sort…`         | `SkTIntroSort`, `SkTHeapSort`        | `SkTSort.h`           |
##   | `addQuadratic`  | `SkChopQuadAtYExtrema`               | `SkGeometry.cpp`      |
##   | `addCubic`      | `SkChopCubicAtYExtrema`              | same                  |
##   | `isConvex`      | `SkPathPriv::ComputeConvexity`       | `SkPathPriv.cpp`      |
##   | `inkTrapezoid`  | `blit_trapezoid_row`                 | `SkScan_AAAPath.cpp`  |
##   | `walkConvex`    | `aaa_walk_convex_edges`              | same                  |
##   | `walkAny`       | `aaa_walk_edges`                     | same                  |
##   | `inkRectangle`  | `blitFatAntiRect`                    | `SkBlitter.cpp`       |
##   | `inkBox`        | `antifilldot8`                       | `SkScan_Antihair.cpp` |
##   | `inkHair`       | `do_anti_hairline`                   | same                  |
##   |-----------------|--------------------------------------|-----------------------|
##
##   Numbers are whole ones, of 1/65536 of pixel, so each machine gives same pixels.
##     Rejected: exact area of each pixel, which is half as long and stands up to half tone apart.

{.experimental: "strictFuncs".}

import std/[algorithm, bitops, math, options]

import ./outlines

{.localPassC: FLAGS_INK.}



#[ Numbers ]#

type Fixed = int64  ## Define number in parts of 1/65536; wide, so sum of two never overflows.

const  #  Fix parts of pixel that heights and slopes are counted in.
  ONE: Fixed = 1 shl 16
  QUARTER = ONE div 4  ## Set height that end of edge is rounded to.
  FAR: Fixed = high(int32)  ## Mark slope that is upright, as Skia has it.
  END = 1'i64 shl 40  ## Mark place past every other, i.e. 16 million pixels off.
    ##   `1 shl 40` is 256 on 32-bit machine, where walk then never ends.

func floored(value: Fixed): int = int(ashr(value, 16))
  ## Cut number down to whole one.

func ceiled(value: Fixed): int = int(ashr(value + ONE - 1, 16))
  ## Raise number up to whole one.

func times(a, b: Fixed): Fixed = ashr(a * b, 16)
  ## Multiply two numbers.

func toQuarter(value: Fixed): Fixed = ashr(value + QUARTER div 2, 14) shl 14
  ## Round height to quarter of pixel.

func toSixths(value: Fixed): Fixed = ashr(value, 10)
  ## Cut number down to parts of 1/64, i.e. to six bits.

func inverse(sixths: Fixed): Fixed = (if sixths == 0: 0 else: (1 shl 22) div sixths)
  ## Divide one by number in parts of 1/64.


func divide(a, b: Fixed): Fixed =
  ## Divide two numbers in parts of 1/64, coarsely where both are small.
  if abs(b) in 8..<1024 and abs(a) < 4096: ashr(a * inverse(b), 6)
  elif a in -32768..32767: (a shl 16) div b
  else: ((a shl 16) div b).clamp(low(int32), high(int32))



#[ Edges ]#

type  #  Define edge, and what it was cut from.
  KindEdge {.pure.} = enum  ## Define what edge was before it was cut into steps.
    Line, Quadratic, Cubic

  Edge = object  ## Define edge of outline, and step of it that is walked now.
    next, before: int32  ## Name neighbours in list, by their ranks.
    kind: KindEdge
    winding: int  ## Tell way of edge: 1 where outline runs down, and -1 where it runs up.
    steps: int  ## Count steps of curve that are left.
    shift, shift_first: int  ## Set how often curve is halved.
    x, y: Fixed  ## Hold where walk stands on step.
    x_top, y_top, y_foot: Fixed  ## Hold start of step, and height of its end.
    slope: Fixed  ## Hold how far step goes across for each pixel of height.
    rise: Fixed  ## Hold how far it goes down for each pixel across, unsigned.
    curve_x, curve_y: Fixed  ## Hold place on curve that next step starts at.
    first_x, first_y, second_x, second_y, third_x, third_y: Fixed  ## Hold differences.
    last_x, last_y: Fixed  ## Hold end of curve.
    snapped_x, snapped_y: Fixed  ## Hold end of step before, as it was rounded.


func findRise(across, down, slope: Fixed): Fixed =
  ## Find how far step goes down for each pixel across.
  let sixths = abs(slope.toSixths)
  if across == 0 or slope == 0: FAR
  elif sixths < 1024: inverse(sixths)
  else: abs(divide(down, across))


func takeStep(edge: var Edge; x_top, y_top, x_foot, y_foot, slope: Fixed): bool =
  ## Take next step, and tell whether it has height.
  let (across, down) = (toSixths(x_foot - x_top), toSixths(y_foot - y_top))
  if down == 0: return false
  (edge.x, edge.y, edge.x_top, edge.y_top, edge.y_foot) = (x_top, y_top, x_top, y_top, y_foot)
  (edge.slope, edge.rise) = (slope, findRise(across, down, slope))
  true


func beginLine(edge: var Edge; a, b: Point): bool =
  ## Begin straight edge, and tell whether it has height.
  var
    (x_top, y_top) = (Fixed(a.x * 256) shl 8, toQuarter(Fixed(a.y * 256) shl 8))
    (x_foot, y_foot) = (Fixed(b.x * 256) shl 8, toQuarter(Fixed(b.y * 256) shl 8))
  edge = Edge(kind: KindEdge.Line, winding: 1)
  if y_top > y_foot:
    swap(x_top, x_foot)
    swap(y_top, y_foot)
    edge.winding = -1
  let down = toSixths(y_foot - y_top)
  if down == 0: return false
  let
    across = toSixths(x_foot - x_top)
    slope = divide(across, down)
  (edge.x, edge.y, edge.x_top, edge.y_top, edge.y_foot) = (x_top, y_top, x_top, y_top, y_foot)
  edge.slope = slope
  edge.rise =
    if across == 0 or slope == 0: FAR
    elif abs(slope) < 1024: inverse(abs(slope))
    else: abs(divide(down, across))
  true


func countHalvings(across, down: Fixed): int =
  ## Find how often to halve curve, from how far it bends in parts of 1/256.
  let
    (a, b) = (abs(across), abs(down))
    distance = ashr((if a > b: a + ashr(b, 1) else: b + ashr(a, 1)) + 16, 5)
  if distance == 0: 0 else: (fastLog2(distance) + 1) div 2


func goQuadratic(edge: var Edge): bool =
  ## Go on to next step that has height, and tell whether curve has one.
  ##   High step ends at whole row, moved along its slope, and lower one at quarter.
  const height_whole = 2 * ONE
  var
    (x, y) = (edge.curve_x, edge.curve_y)
    x_snapped, y_snapped: Fixed
  while edge.steps > 0 and not result:
    dec edge.steps
    var slope = FAR
    if edge.steps > 0:
      let (across, down) = (ashr(edge.first_x, edge.shift), ashr(edge.first_y, edge.shift))
      x += across
      y += down
      if abs(down) >= height_whole and abs(edge.first_y) shl 6 > abs(edge.first_x):
        let height = toSixths(y - edge.snapped_y)
        if height != 0: slope = divide(toSixths(x - edge.snapped_x), height)
        y_snapped = min(edge.last_y, ashr(y + ONE div 2, 16) shl 16)
        x_snapped = x - times(slope, y - y_snapped)
      else:
        y_snapped = min(edge.last_y, y.toQuarter)
        x_snapped = x
        let height = toSixths(y_snapped - edge.snapped_y)
        if height != 0: slope = divide(toSixths(x - edge.snapped_x), height)
      edge.first_x += edge.second_x
      edge.first_y += edge.second_y
    else:
      (x, y) = (edge.last_x, edge.last_y)
      (x_snapped, y_snapped) = (x, y)
      let height = toSixths(y - edge.snapped_y)
      if height != 0: slope = divide(toSixths(x - edge.snapped_x), height)
    if slope < FAR:
      result = edge.takeStep(edge.snapped_x, edge.snapped_y, x_snapped, y_snapped, slope)
  (edge.curve_x, edge.curve_y) = (x, y)
  (edge.snapped_x, edge.snapped_y) = (x_snapped, y_snapped)


func beginQuadratic(edge: var Edge; a, b, c: Point): bool =
  ## Begin quadratic curve whose height never turns, and tell whether it has height.
  edge = Edge(kind: KindEdge.Quadratic, winding: 1)
  let
    is_up = Fixed(a.y * 256) > Fixed(c.y * 256)
    (p, q) = if is_up: (c, a) else: (a, c)
    (x0, y0) = (Fixed(p.x * 256), Fixed(p.y * 256))
    (x1, y1) = (Fixed(b.x * 256), Fixed(b.y * 256))
    (x2, y2) = (Fixed(q.x * 256), Fixed(q.y * 256))
  if is_up: edge.winding = -1
  if ashr(y0 + 32, 6) == ashr(y2 + 32, 6): return false
  let shift = countHalvings(ashr(2 * x1 - x0 - x2, 2), ashr(2 * y1 - y0 - y2, 2)).clamp(1, 6)
  edge.steps = 1 shl shift
  edge.shift = shift - 1

  # Work differences out at half their size, as Skia keeps them, then drop two bits.
  func differ(v0, v1, v2: Fixed; shift: int): tuple[first, second: Fixed] =
    ## Find first and second difference along one axis.
    let (square, linear) = ((v0 - 2 * v1 + v2) shl 9, (v1 - v0) shl 10)
    (ashr(linear + ashr(square, shift), 2), ashr(ashr(square, shift - 1), 2))

  (edge.first_x, edge.second_x) = differ(x0, x1, x2, shift)
  (edge.first_y, edge.second_y) = differ(y0, y1, y2, shift)
  (edge.curve_x, edge.curve_y) = (x0 shl 8, toQuarter(y0 shl 8))
  (edge.last_x, edge.last_y) = (x2 shl 8, toQuarter(y2 shl 8))
  (edge.snapped_x, edge.snapped_y) = (edge.curve_x, edge.curve_y)
  edge.goQuadratic


func goCubic(edge: var Edge): bool =
  ## Go on to next step that has height, and tell whether curve has one.
  ##   Step with none moves start of next one, unlike that of quadratic curve.
  var (x, y) = (edge.curve_x, edge.curve_y)
  while edge.steps > 0 and not result:
    let (x_before, y_before) = (x, y)
    dec edge.steps
    if edge.steps > 0:
      x += ashr(edge.first_x, edge.shift_first)
      edge.first_x += ashr(edge.second_x, edge.shift)
      edge.second_x += edge.third_x
      y += ashr(edge.first_y, edge.shift_first)
      edge.first_y += ashr(edge.second_y, edge.shift)
      edge.second_y += edge.third_y
    else: (x, y) = (edge.last_x, edge.last_y)
    y = max(y, y_before)
    var y_snapped = y.toQuarter
    if edge.last_y < y_snapped: (y_snapped, edge.steps) = (edge.last_y, 0)
    let
      height = toSixths(y_snapped - edge.snapped_y)
      across = toSixths(x - x_before)
      slope =
        if height == 0: FAR
        elif across in -32768..32767: (across shl 16) div height
        else: ((across shl 16) div height).clamp(low(int32), high(int32))
    result = edge.takeStep(x_before, edge.snapped_y, x, y_snapped, slope)
    edge.snapped_y = y_snapped
  (edge.curve_x, edge.curve_y) = (x, y)


func bendCubic(a, b, c, d: Fixed): Fixed =
  ## Measure how far cubic stands from its chord along one axis, at third and at two thirds.
  let
    first = ashr((8 * a - 15 * b + 6 * c + d) * 19, 9)
    second = ashr((a + 6 * b - 15 * c + 8 * d) * 19, 9)
  max(abs(first), abs(second))


func beginCubic(edge: var Edge, points: array[4, Point]): bool =
  ## Begin cubic curve whose height never turns, and tell whether it has height.
  edge = Edge(kind: KindEdge.Cubic, winding: 1)
  let
    is_up = Fixed(points[0].y * 256) > Fixed(points[3].y * 256)
    p = if is_up: [points[3], points[2], points[1], points[0]] else: points
  if is_up: edge.winding = -1
  var x, y: array[4, Fixed]
  for i in 0..3: (x[i], y[i]) = (Fixed(p[i].x * 256), Fixed(p[i].y * 256))
  if ashr(y[0] + 32, 6) == ashr(y[3] + 32, 6): return false
  let
    bend_x = bendCubic(x[0], x[1], x[2], x[3])
    bend_y = bendCubic(y[0], y[1], y[2], y[3])
    shift = min(countHalvings(bend_x, bend_y) + 1, 6)
    shift_up = max(6, 10 - shift)
  edge.steps = 1 shl shift
  (edge.shift, edge.shift_first) = (shift, max(0, shift - 4))

  func differ(v: array[4, Fixed]; shift, shift_up: int): tuple[first, second, third: Fixed] =
    ## Find three differences along one axis, then drop two bits.
    let
      b = (3 * (v[1] - v[0])) shl shift_up
      c = (3 * (v[0] - 2 * v[1] + v[2])) shl shift_up
      d = (v[3] + 3 * (v[1] - v[2]) - v[0]) shl shift_up
      third = ashr(3 * d, shift - 1)
    (ashr(b + ashr(c, shift) + ashr(d, 2 * shift), 2), ashr(2 * c + third, 2), ashr(third, 2))

  (edge.first_x, edge.second_x, edge.third_x) = differ(x, shift, shift_up)
  (edge.first_y, edge.second_y, edge.third_y) = differ(y, shift, shift_up)
  (edge.curve_x, edge.curve_y) = (x[0] shl 8, toQuarter(y[0] shl 8))
  (edge.last_x, edge.last_y) = (x[3] shl 8, toQuarter(y[3] shl 8))
  edge.snapped_y = edge.curve_y
  edge.goCubic


func goOn(edge: var Edge): bool =
  ## Go on to next step of edge, and tell whether it has one.
  case edge.kind
  of KindEdge.Line: false
  of KindEdge.Quadratic: edge.steps > 0 and edge.goQuadratic
  of KindEdge.Cubic: edge.steps > 0 and edge.goCubic


func goTo(edge: var Edge, y: Fixed) =
  ## Move walk to height on its step.
  if y == edge.y + ONE: edge.x = (edge.x + edge.slope).clamp(low(int32), high(int32))
  elif y != edge.y:
    edge.x = (edge.x_top + times(edge.slope, y - edge.y_top)).clamp(low(int32), high(int32))
  edge.y = y



#[ Forms of Outline ]#

type Walk* = object  ## Define room that walk takes.
  ##   Its list grows to that of largest outline, once.
  edges: seq[Edge]
  order: seq[int32]  ## Hold ranks of edges as walk meets them.
  is_convex: bool
  head: int32  ## Name first edge of list; both ends are edges that nothing reaches.


func isWandering(points: openArray[Point]): bool =
  ## Tell whether way through points changes its side too often to be convex.
  if points.len <= 3: return false
  var
    count_x, count_y = 0
    (before_x, before_y) = (2, 2)  # Neither is sign of number.
    at = points[0]
  for i in 1..points.len:
    let
      point = points[i mod points.len]
      (across, down) = (point.x - at.x, point.y - at.y)
    if across != 0 or down != 0:
      let (sign_x, sign_y) = (ord(across < 0), ord(down < 0))
      if sign_x != before_x: inc count_x
      if sign_y != before_y: inc count_y
      if count_x > 3 or count_y > 3: return true
      (before_x, before_y) = (sign_x, sign_y)
    at = point


func isConvex(outline: Outline): bool =
  ## Tell whether outline is one part that turns one way alone.
  if outline.pieces.len < 2: return true
  for kind in outline.pieces.toOpenArray(1, outline.pieces.high):
    if kind == KindPiece.Move: return false
  if isWandering(outline.points): return false
  var
    at = outline.points[0]
    last, first = Point()
    has_first = false
    way, count_back = 0

  template turn(vector: Point): bool =
    ## Turn into next vector, and tell whether that is way of those before.
    let cross = last.x * vector.y - last.y * vector.x
    if cross == 0:
      if last.x * vector.x + last.y * vector.y < 0:
        last = vector
        inc count_back
        count_back < 3
      else: true
    else:
      let side = if cross > 0: 1 else: -1
      if way == 0: way = side
      if way == side: last = vector
      way == side

  for i in 1..outline.points.len:
    let
      point = outline.points[i mod outline.points.len]
      vector = Point(x: point.x - at.x, y: point.y - at.y)
    if vector == Point(): continue
    if not has_first: (first, last, has_first) = (vector, vector, true)
    elif not turn(vector): return false
    at = point
  has_first and turn(first)



#[ Edges of Outline ]#

func joinUpright(last: var Edge, edge: Edge, is_convex: bool): tuple[is_joined, is_gone: bool] =
  ## Join upright edge with upright one before it, and tell whether nothing is left of both.

  func isNear(a, b: Fixed): bool = abs(a - b) < 0x100
    ## Tell whether two heights are alike.

  if last.kind != KindEdge.Line or last.slope != 0 or edge.x != last.x: return
  if edge.winding == last.winding:
    if edge.y_foot == last.y_top:
      last.y_top = edge.y_top
      last.y = last.y_top
      return (true, false)
    if isNear(edge.y_top, last.y_foot):
      last.y_foot = edge.y_foot
      return (true, false)
    return
  if is_convex: return
  if isNear(edge.y_top, last.y_top):
    if isNear(edge.y_foot, last.y_foot): return (true, true)
    if edge.y_foot < last.y_foot: last.y_top = edge.y_foot
    else: (last.y_top, last.y_foot, last.winding) = (last.y_foot, edge.y_foot, edge.winding)
    last.y = last.y_top
    return (true, false)
  if isNear(edge.y_foot, last.y_foot):
    if edge.y_top > last.y_top: last.y_foot = edge.y_top
    else:
      (last.y_foot, last.y_top, last.winding) = (last.y_top, edge.y_top, edge.winding)
      last.y = last.y_top
    return (true, false)


func addLine(walk: var Walk; a, b: Point) =
  ## Add straight edge, where it has height.
  var edge: Edge
  if not edge.beginLine(a, b): return
  if edge.slope == 0 and walk.edges.len > 0:
    let (is_joined, is_gone) = walk.edges[^1].joinUpright(edge, walk.is_convex)
    if is_gone: walk.edges.setLen(walk.edges.high)
    if is_joined: return
  walk.edges.add edge


func addQuadratic(walk: var Walk; a, b, c: Point) =
  ## Add quadratic curve, cut where its height turns.
  var
    edge: Edge
    middle = b
  let (first, second) = (a.y - b.y, b.y - c.y)
  if first == 0 or (if first < 0: -second else: second) < 0:
    let share = divideShare(a.y - b.y, a.y - b.y - b.y + c.y)
    if share.isSome:
      let
        t = share.get
        (before, after) = (mix(a, b, t), mix(b, c, t))
        cut = mix(before, after, t)
      if edge.beginQuadratic(a, Point(x: before.x, y: cut.y), cut): walk.edges.add edge
      if edge.beginQuadratic(cut, Point(x: after.x, y: cut.y), c): walk.edges.add edge
      return
    middle.y = if abs(a.y - b.y) < abs(b.y - c.y): a.y else: c.y
  if edge.beginQuadratic(a, middle, c): walk.edges.add edge


func addCubic(walk: var Walk; a, b, c, d: Point) =
  ## Add cubic curve, cut at each of two places at most where its height turns.
  let (turns, count) =
    findRoots(d.y - a.y + 3 * (b.y - c.y), 2 * (a.y - b.y - b.y + c.y), b.y - a.y)
  var edge: Edge
  if count == 0:
    if edge.beginCubic([a, b, c, d]): walk.edges.add edge
    return

  # Cut whole curve at each turn, then level points beside it, so no part turns by rounding.
  func cut(a, b, c, d: Point; t: float32): array[5, Point] =
    ## Find points that cut leaves: two before it, itself, and two after it.
    let
      (ab, bc, cd) = (mix(a, b, t), mix(b, c, t), mix(c, d, t))
      (abc, bcd) = (mix(ab, bc, t), mix(bc, cd, t))
    [ab, abc, mix(abc, bcd, t), bcd, cd]

  let first = cut(a, b, c, d, turns[0])
  if edge.beginCubic([a, first[0], Point(x: first[1].x, y: first[2].y), first[2]]):
    walk.edges.add edge
  let after = Point(x: first[3].x, y: first[2].y)
  if count == 1:
    if edge.beginCubic([first[2], after, first[4], d]): walk.edges.add edge
    return
  let
    last = cut(a, b, c, d, turns[1])
    # Middle part lies between both cuts, so each of its points mixes those of both.
    near = mix(first[1], first[3], turns[1])
    far = mix(last[1], last[3], turns[0])
    (near_level, far_level) = (Point(x: near.x, y: first[2].y), Point(x: far.x, y: last[2].y))
  if edge.beginCubic([first[2], near_level, far_level, last[2]]): walk.edges.add edge
  if edge.beginCubic([last[2], Point(x: last[3].x, y: last[2].y), last[4], d]):
    walk.edges.add edge


func isBefore(a, b: Edge): bool =
  ## Tell whether walk meets one edge before other.
  if a.y_top != b.y_top: a.y_top < b.y_top
  elif a.x != b.x: a.x < b.x
  else: a.slope < b.slope


func sortHeap(walk: var Walk; first, count: int) =
  ## Sort so many edges through heap, whose time no order of them makes long.
  ##   Edges that are alike take order that Skia leaves them in, so each step is one of its own.

  template order(rank: int): untyped = walk.order[first+rank-1]
    ## Name rank of edge, counted from one, as heap counts.

  template isBefore(a, b: int32): bool = walk.edges[a].isBefore(walk.edges[b])
    ## Tell whether walk meets one edge before other, by their ranks.

  # Build heap, whose first edge is last that walk meets.
  for start in countdown(count div 2, 1):
    let edge = order(start)
    var root = start
    while 2 * root <= count:
      var child = 2 * root
      if child < count and isBefore(order(child), order(child + 1)): inc child
      if not isBefore(edge, order(child)): break
      order(root) = order(child)
      root = child
    order(root) = edge

  # Take first edge out each time, and fill its place from below.
  for last in countdown(count - 1, 1):
    let edge = order(last + 1)
    order(last + 1) = order(1)
    var root = 1
    while 2 * root <= last:
      var child = 2 * root
      if child < last and isBefore(order(child), order(child + 1)): inc child
      order(root) = order(child)
      root = child
    while root > 1 and isBefore(order(root div 2), edge):
      order(root) = order(root div 2)
      root = root div 2
    order(root) = edge


func sort(walk: var Walk; first, count, depth: int) =
  ## Sort so many edges as walk meets them, by their ranks.
  ##   Edges that are alike keep order of Skia, since walk takes them in that order.
  ##     So few are inserted one by one, and more are parted around middle one first.
  ##     List that parts badly `depth` times goes through heap, so alike edges cost no square.
  const most_inserted = 32

  template order: untyped = walk.order
    ## Name ranks of edges, which sort puts in order.

  template isBefore(a, b: int32): bool = walk.edges[a].isBefore(walk.edges[b])
    ## Tell whether walk meets one edge before other, by their ranks.

  var (first, count, depth) = (first, count, depth)
  while count > most_inserted:
    if depth == 0:
      walk.sortHeap(first, count)
      return
    dec depth
    let
      last = first + count - 1
      middle = first + (count - 1) div 2
      edge = order[middle]
    swap(order[middle], order[last])
    var parted = first
    for i in first..<last:
      if isBefore(order[i], edge):
        swap(order[i], order[parted])
        inc parted
    swap(order[parted], order[last])
    walk.sort(first, parted - first, depth)
    (first, count) = (parted + 1, last - parted)
  for i in first + 1 ..< first + count:
    let edge = order[i]
    var at = i
    while at > first and isBefore(edge, order[at-1]):
      order[at] = order[at-1]
      dec at
    order[at] = edge


func sort(walk: var Walk) =
  ## Sort all edges, and part them as many times as Skia does before it takes heap.
  let count = walk.order.len
  walk.sort(0, count, if count <= 2: 0 else: 2 * (fastLog2(count - 2) + 1))


func addEdges(walk: var Walk, outline: Outline) =
  ## Turn outline into edges, sorted, between two that nothing reaches.
  walk.is_convex = outline.isConvex
  walk.edges.setLen(0)
  var first, last: Point
  for curve in outline.curves:
    template p: untyped = curve.points
      ## Name points of curve.
    case curve.kind
    of KindPiece.Move:
      walk.addLine(last, first)
      first = p[0]
    of KindPiece.Line: walk.addLine(p[0], p[1])
    of KindPiece.Quadratic: walk.addQuadratic(p[0], p[1], p[2])
    of KindPiece.Round:
      for start, middle, finish in quadratics(p[0], p[1], p[2], curve.weight):
        walk.addQuadratic(start, middle, finish)
    of KindPiece.Cubic: walk.addCubic(p[0], p[1], p[2], p[3])
    last = p[LUT_COUNT_BY_KIND[curve.kind]]
  walk.addLine(last, first)
  if walk.edges.len == 0: return
  walk.order.setLen(walk.edges.len)
  for i, rank in walk.order.mpairs: rank = int32(i)
  walk.sort

  # Link edges in that order, between two that nothing reaches.
  walk.head = int32(walk.edges.len)
  walk.edges.add Edge(y_top: -END, y_foot: -END, x: -END, x_top: -END, rise: FAR, before: -1)
  walk.edges.add Edge(y_top: END, y_foot: END, x: END, x_top: END, rise: FAR, next: -1)
  var before = walk.head
  for rank in walk.order:
    walk.edges[before].next = rank
    walk.edges[rank].before = before
    before = rank
  let tail = walk.head + 1
  walk.edges[before].next = tail
  walk.edges[tail].before = before



#[ Pixels ]#

type  #  Define pixels, and how strips add up on them.
  Way {.pure.} = enum  ## Define how strips of one row add up, by size and form of outline.
    Masked,  ## Mark small outline, whose strips are added straight to its pixels.
    Convex,  ## Mark larger one that is convex, whose rows are kept apart until each is whole.
    Any,  ## Mark any other one, likewise, whose strips can lie over each other.

  FormSheet* {.pure.} = enum  ## Define what Skia inks on, where it rounds and cuts its own way.
    Page,  ## Mark page itself, for shape.
    Picture,  ## Mark picture that can be wider than its outline, for shape that is blurred next.
    PictureTight,  ## Mark one as wide as its outline, for letter, and for corners of round box.

  Sheet* = object  ## Define pixels that are inked: first one, and count each way.
    ##   Its lists grow to those of largest sheet, once.
    left*, top*, width*, height*: int
    form*: FormSheet
    picture*: Bounds  ## Hold pixels of `Picture`, whose outline is cut at its sides.
    pixels*: seq[uint8]  ## Hold coverage of each pixel, in rows from top.
    way: Way
    row: int  ## Name row whose strips are kept in `kept`.
    has_kept: bool
    kept: seq[uint8]  ## Hold sums of that row.
    kept_from, kept_until: int  ## Bound columns of sheet that outline reaches; none past is kept.


func begin*(sheet: var Sheet; left, top, width, height: int) =
  ## Clear sheet, and give it its pixels.
  (sheet.left, sheet.top, sheet.width, sheet.height) = (left, top, width, height)
  sheet.pixels.setLen(width * height)
  sheet.pixels.fill(0)
  sheet.kept.setLen(width)
  sheet.kept.fill(0)
  sheet.has_kept = false


func isShown(sheet: Sheet, row: int): bool =
  ## Tell whether row is one of sheet.
  row in sheet.top ..< sheet.top + sheet.height

func isPast(sheet: Sheet, y: Fixed): bool = y.floored >= sheet.top + sheet.height
  ## Tell whether height stands below last row of sheet, so walk can end.


func lay(sheet: var Sheet; column, row: int; alpha: int) {.inline.} =
  ## Lay ink over what pixel holds.
  ##   Skia rounds this one way on picture, and other way on page.
  let (x, y) = (column - sheet.left, row - sheet.top)
  if alpha == 0 or x notin 0..<sheet.width or y notin 0..<sheet.height: return
  let held = int(sheet.pixels[y*sheet.width+x])
  sheet.pixels[y*sheet.width+x] =
    if held == 0: uint8(alpha)
    elif sheet.form != FormSheet.Page: uint8(alpha + ((255 - alpha) * held + 128) * 257 shr 16)
    else: uint8(255 - (255 - held) * (256 - alpha) shr 8)


func set(sheet: var Sheet; column, row: int; alpha: int) {.inline.} =
  ## Give pixel its coverage, whatever it holds.
  let (x, y) = (column - sheet.left, row - sheet.top)
  if x in 0..<sheet.width and y in 0..<sheet.height:
    sheet.pixels[y*sheet.width+x] = uint8(alpha)


func setFull(sheet: var Sheet; first, last, row: int) =
  ## Give pixels of row their full coverage, from first to last, where sheet shows them.
  let (least, most) = (max(first, sheet.left), min(last, sheet.left + sheet.width - 1))
  if least > most or not sheet.isShown(row): return
  let start = (row - sheet.top) * sheet.width - sheet.left
  sheet.pixels.toOpenArray(start + least, start + most).fill(255)


func flush(sheet: var Sheet) =
  ## Lay kept row over its pixels; share near none or all counts as such.
  if not sheet.has_kept: return
  for x in sheet.kept_from..<sheet.kept_until:
    let alpha = int(sheet.kept[x])
    sheet.lay(sheet.left + x, sheet.row, if alpha > 247: 255 elif alpha < 8: 0 else: alpha)
    sheet.kept[x] = 0
  sheet.has_kept = false


func keep(sheet: var Sheet; column, row: int; alpha: int) {.inline.} =
  ## Add share of strip to its pixel.
  ##   Side that rounding moves past outline is dropped here, where whole row of convex one stands.
  let (x, y) = (column - sheet.left, row - sheet.top)
  if sheet.way == Way.Masked:
    if x notin 0..<sheet.width or y notin 0..<sheet.height: return
    let at = y * sheet.width + x
    sheet.pixels[at] = uint8(min(255, int(sheet.pixels[at]) + alpha))
    return
  if row != sheet.row or not sheet.has_kept:
    sheet.flush
    (sheet.row, sheet.has_kept) = (row, y in 0..<sheet.height)
  if x notin sheet.kept_from..<sheet.kept_until or not sheet.has_kept: return
  sheet.kept[x] = uint8(min(255, int(sheet.kept[x]) + alpha))

func toAlpha(share: Fixed): int = int(ashr(255 * share + ONE div 2, 16))
  ## Turn share of pixel into number in 0 .. 255.

func part(alpha, full: int): int = alpha * full shr 8
  ## Cut share of whole row down to that of strip.


func triangle(across, rise: Fixed): int = int(
  ashr(ashr(across, 11) * ashr(across, 11) * ashr(rise, 11), 8) and 0xff
)
  ## Find share of triangle that is so wide and rises so.

func trapezoid(first, second: Fixed): int = min(255, int(ashr((first + second) div 2, 8)))
  ## Find share of trapezoid from both its widths.


func putOne(sheet: var Sheet; column, row, alpha, full: int; is_apart: bool) =
  ## Draw one pixel of strip.
  if full == 255 and is_apart:
    if sheet.way == Way.Masked: sheet.set(column, row, alpha) else: sheet.lay(column, row, alpha)
  else: sheet.keep(column, row, part(alpha, full))


func putTwo(sheet: var Sheet; column, row, first, second, full: int; is_apart: bool) =
  ## Draw two pixels of strip.
  if full == 255 and is_apart and sheet.way != Way.Masked:
    sheet.lay(column, row, first)
    sheet.lay(column + 1, row, second)
  else:
    sheet.keep(column, row, first)
    sheet.keep(column + 1, row, second)


func putFull(sheet: var Sheet; column, row, count, full: int; is_apart: bool) =
  ## Draw run of pixels that strip covers from side to side.
  ##   Full ink fills pixel whatever it holds, so run of whole row goes straight to its pixels.
  if full == 255 and is_apart and sheet.way != Way.Masked:
    sheet.setFull(column, column + count - 1, row)
    return
  for x in max(column, sheet.left)..<min(column + count, sheet.left + sheet.width):
    sheet.keep(x, row, full)


func shareAbove(rank, count: int; first, last, rise: Fixed; full: int): int =
  ## Find share of pixel that lies above side, which falls from first pixel of run to last.
  if count == 1: return part(int(ashr((2 * ONE - first - last), 9)), full)
  let
    width_first = ONE - first
    width_last = last - Fixed(count - 1) * ONE
    height_first = times(width_first, rise)
  if rank == 0: int(ashr(times(width_first, height_first), 9)) and 0xff
  elif rank == count - 1: (full - triangle(width_last, rise)) and 0xff
  else: int(ashr(height_first + ashr(rise, 1) + Fixed(rank - 1) * rise, 8)) and 0xff


func shareBelow(rank, count: int; first, last, rise: Fixed; full: int): int =
  ## Find share of pixel that lies below side, which falls from last pixel of run to first.
  if count == 1: return part(trapezoid(first, last), full)
  let
    width_first = ONE - first
    width_last = last - Fixed(count - 1) * ONE
    height_last = times(width_last, rise)
  if rank == count - 1: int(ashr(times(width_last, height_last), 9)) and 0xff
  elif rank == 0: (full - triangle(width_first, rise)) and 0xff
  else: int(ashr(height_last + ashr(rise, 1) + Fixed(count - 2 - rank) * rise, 8)) and 0xff


func putSides(
  sheet: var Sheet;
  row: int;
  left_top, right_top, left_foot, right_foot, rise_left, rise_right: Fixed;
  full: int;
  is_apart: bool;
) =
  ## Draw strip whose sides can stand over one pixel: whole strip, less what lies past each side.
  let
    (first, last) = (left_top.floored, right_foot.ceiled)
    count = last - first
  if count == 1:
    let alpha = trapezoid(right_top - left_top, right_foot - left_foot)
    sheet.putOne(first, row, alpha, full, is_apart)
    return
  let
    (left_first, left_last) = (left_top.floored, left_foot.ceiled)
    (right_first, right_last) = (right_top.floored, right_foot.ceiled)
  for column in max(first, sheet.left)..<min(last, sheet.left + sheet.width):
    var alpha = full
    if column in left_first..<left_last:
      let share =
        if left_first + 2 == left_last:
          let width = Fixed(left_first + 1) * ONE - left_top
          if column == left_first: (full - triangle(width, rise_left)) and 0xff
          else: triangle(left_foot - left_top - width, rise_left)
        else:
          let base = Fixed(left_first) * ONE
          shareBelow(
            column - left_first,
            left_last - left_first,
            left_top - base,
            left_foot - base,
            rise_left,
            full,
          )
      alpha = max(0, alpha - share)
    if column in right_first..<right_last:
      let share =
        if right_first + 2 == right_last:
          let width = Fixed(right_first + 1) * ONE - right_top
          if column == right_first: triangle(width, rise_right)
          else: (full - triangle(right_foot - right_top - width, rise_right)) and 0xff
        else:
          let base = Fixed(right_first) * ONE
          shareAbove(
            column - right_first,
            right_last - right_first,
            right_top - base,
            right_foot - base,
            rise_right,
            full,
          )
      alpha = max(0, alpha - share)
    if full == 255 and is_apart and sheet.way != Way.Masked: sheet.lay(column, row, alpha)
    else: sheet.keep(column, row, alpha)


func inkTrapezoid(
  sheet: var Sheet;
  row: int;
  left_top, right_top, left_foot, right_foot, rise_left, rise_right: Fixed;
  full: int;
  is_apart: bool;
) =
  ## Draw strip of one row between two edges, `full` of 255 high.
  ##   `is_apart` tells that no other strip touches its pixels.
  ##   Row that sheet does not show costs nothing here, however far shape goes.
  if left_top > right_top or not sheet.isShown(row): return
  var
    (a_left, b_left) = (left_top, left_foot)
    (a_right, b_right) = (right_top, right_foot)

  # Edges that cross by rounding meet midway.
  if b_left > b_right:
    let
      (least_left, most_left) = (min(a_left, b_left), max(a_left, b_left))
      (least_right, most_right) = (min(a_right, b_right), max(a_right, b_right))
      met = (max(least_left, least_right) + min(most_left, most_right)) div 2
    (b_left, b_right) = (met, met)
  if a_left == a_right and b_left == b_right: return
  if a_left > b_left: swap(a_left, b_left)
  if a_right > b_right: swap(a_right, b_right)

  # Ink both soft sides apart, where whole pixels lie between them.
  let (from_whole, until_whole) = (Fixed(b_left.ceiled) * ONE, Fixed(a_right.floored) * ONE)
  if from_whole > until_whole:
    sheet.putSides(row, a_left, a_right, b_left, b_right, rise_left, rise_right, full, is_apart)
    return
  if a_left < from_whole:
    let count = (from_whole - a_left).ceiled
    if count == 1:
      let alpha = trapezoid(from_whole - a_left, from_whole - b_left)
      sheet.putOne(a_left.floored, row, alpha, full, is_apart)
    elif count == 2:
      let
        first = from_whole - ONE - a_left
        second = b_left - a_left - first
      sheet.putTwo(
        a_left.floored,
        row,
        triangle(first, rise_left),
        (full - triangle(second, rise_left)) and 0xff,
        full,
        is_apart,
      )
    else:
      sheet.putSides(row, a_left, from_whole, b_left, from_whole, rise_left, FAR, full, is_apart)
  if from_whole < until_whole:
    sheet.putFull(from_whole.floored, row, (until_whole - from_whole).floored, full, is_apart)
  if b_right > until_whole:
    let count = (b_right - until_whole).ceiled
    if count == 1:
      let alpha = trapezoid(a_right - until_whole, b_right - until_whole)
      sheet.putOne(until_whole.floored, row, alpha, full, is_apart)
    elif count == 2:
      let
        first = until_whole + ONE - a_right
        second = b_right - a_right - first
      sheet.putTwo(
        until_whole.floored,
        row,
        (full - triangle(first, rise_right)) and 0xff,
        triangle(second, rise_right),
        full,
        is_apart,
      )
    else:
      sheet.putSides(
        row, until_whole, a_right, until_whole, b_right, FAR, rise_right, full, is_apart
      )



#[ Walk of Convex Outline ]#

func isSmooth(edge, next: Edge): bool =
  ## Tell whether step of edge goes over into next one with little turn.
  case edge.kind
  of KindEdge.Cubic:
    if edge.steps > 0:
      return ashr(abs(edge.first_x), 1) >= ashr(abs(edge.second_x), edge.shift) and
          ashr(abs(edge.first_y), 1) >= ashr(abs(edge.second_y), edge.shift) and
          ashr(edge.first_y - ashr(edge.second_y, edge.shift), edge.shift_first) >= ONE
  of KindEdge.Quadratic:
    if edge.steps > 0:
      return ashr(abs(edge.first_x), 1) >= abs(edge.second_x) and
          ashr(abs(edge.first_y), 1) >= abs(edge.second_y) and
          ashr(edge.first_y - edge.second_y, edge.shift) >= ONE
  of KindEdge.Line: discard
  abs(next.slope - edge.slope) <= ONE and next.y_foot - next.y_top >= ONE


func isSmooth(walk: Walk; left, right, next: int32; foot: Fixed): bool =
  ## Tell whether both sides go over smoothly, so walk can go on to whole row.

  template edges: untyped = walk.edges
    ## Name edges of outline.

  if edges[next].y_top >= foot: return false
  if edges[left].y_foot + ONE < edges[right].y_foot: return edges[left].isSmooth(edges[next])
  if edges[left].y_foot > edges[right].y_foot + ONE: return edges[right].isSmooth(edges[next])
  let after = edges[next].next
  if edges[after].y_top >= foot: return false
  let (a, b) = if edges[after].x_top < edges[next].x_top: (after, next) else: (next, after)
  edges[left].isSmooth(edges[a]) and edges[right].isSmooth(edges[b])


func inkUpright(sheet: var Sheet; left, right, top, foot: Fixed) =
  ## Draw rectangle between two upright edges.
  let
    (first, last) = (left.ceiled, right.floored)
    (share_left, share_right) = (Fixed(first) * ONE - left, right - Fixed(last) * ONE)
    (row_first, row_last) = (top.ceiled, foot.floored)
  var (share_top, share_foot) = (Fixed(row_first) * ONE - top, foot - Fixed(row_last) * ONE)
  if row_first > row_last:  # Rectangle stands within one row.
    share_top -= ONE - share_foot
    share_foot = 0

  template inkPart(row: int, share: Fixed) =
    ## Draw row that rectangle covers in part.
    if last >= first:
      if share_left > 0: sheet.keep(first - 1, row, times(share, share_left).toAlpha)
      for column in max(first, sheet.left)..<min(last, sheet.left + sheet.width):
        sheet.keep(column, row, share.toAlpha)
      if share_right > 0: sheet.keep(last, row, times(share, share_right).toAlpha)
    elif right > left: sheet.keep(first - 1, row, times(share, right - left).toAlpha)

  if share_top > 0: inkPart(row_first - 1, share_top)
  for row in max(row_first, sheet.top)..<min(row_last, sheet.top + sheet.height):
    if last >= first:
      if share_left > 0: sheet.set(first - 1, row, share_left.toAlpha)
      sheet.setFull(first, last - 1, row)
      if share_right > 0: sheet.set(last, row, share_right.toAlpha)
    elif right > left: sheet.set(first - 1, row, toAlpha(right - left))
  if share_foot > 0: inkPart(row_last, share_foot)


func walkConvex(walk: var Walk; sheet: var Sheet; bounds: Bounds; least, most: Fixed) =
  ## Walk outline that has one left side and one right side at each height.
  const (snap, snap_half) = (ONE div 16, ONE div 32)

  template edges: untyped = walk.edges
    ## Name edges of outline.

  func snapped(x: Fixed): Fixed = x and not (snap - 1)
    ## Cut place down to sixteenth of pixel.

  # Start with first left side and first right one, at height where both have begun.
  let foot = Fixed(bounds.foot) * ONE
  var
    left = edges[walk.head].next
    right = edges[left].next
    next = edges[right].next
    y = max(edges[left].y_top, edges[right].y_top)
  while true:
    # Take next step of each side that ends here, or next edge where curve is over.
    while edges[left].y_foot <= y or edges[right].y_foot <= y:
      template goOn(side: untyped) =
        ## Take next step of side, or next edge, until one ends past this height.
        while edges[side].y_foot <= y:
          if edges[side].goOn: continue
          if edges[next].y_top.floored >= bounds.foot: return
          side = next
          next = edges[next].next
      goOn(left)
      goOn(right)
      y = max(y, max(edges[left].y_top, edges[right].y_top))
    if y.floored >= bounds.foot or sheet.isPast(y): return
    edges[left].goTo(y)
    edges[right].goTo(y)
    if edges[left].x > edges[right].x or
        (edges[left].x == edges[right].x and edges[left].slope > edges[right].slope):
      swap(left, right)

    # Go on until either side ends, or to whole row past that where both are smooth.
    var until = min(edges[left].y_foot, edges[right].y_foot)
    if walk.isSmooth(left, right, next, foot): until = Fixed(until.ceiled) * ONE
    until = min(until, foot)
    var
      x_left = edges[left].x.clamp(least, most)
      x_right = edges[right].x.clamp(least, most)
    let (slope_left, slope_right) = (edges[left].slope, edges[right].slope)
    if slope_left == 0 and slope_right == 0:
      sheet.inkUpright(x_left, x_right, y, until)
      y = until
    else:
      x_left += snap_half
      x_right += snap_half
      while y < until and not sheet.isPast(y):
        let
          y_next = min(until, Fixed(y.floored + 1) * ONE)
          height = y_next - y
          (left_next, right_next) =
            if height == ONE: (x_left + slope_left, x_right + slope_right)
            else: (x_left + times(slope_left, height), x_right + times(slope_right, height))
          left_until = left_next.clamp(least + snap_half, most + snap_half)
          right_until = right_next.clamp(least + snap_half, most + snap_half)
        sheet.inkTrapezoid(
          y.floored,
          x_left.snapped,
          x_right.snapped,
          left_until.snapped,
          right_until.snapped,
          edges[left].rise,
          edges[right].rise,
          height.toAlpha,
          is_apart = true,
        )
        (x_left, x_right, y) = (left_until, right_until, y_next)
      x_left -= snap_half
      x_right -= snap_half
    (edges[left].x, edges[right].x) = (x_left, x_right)
    (edges[left].y, edges[right].y) = (y, y)



#[ Walk of Any Outline ]#

func remove(walk: var Walk, edge: int32) =
  ## Take edge out of list.

  template edges: untyped = walk.edges
    ## Name edges of outline.

  edges[edges[edge].before].next = edges[edge].next
  edges[edges[edge].next].before = edges[edge].before


func insertAfter(walk: var Walk; edge, before: int32) =
  ## Put edge into list after other one.

  template edges: untyped = walk.edges
    ## Name edges of outline.

  let next = edges[before].next
  (edges[edge].before, edges[edge].next) = (before, next)
  edges[next].before = edge
  edges[before].next = edge


func findBefore(walk: Walk, start: int32, x: Fixed): int32 =
  ## Find last edge from start backwards that stands no further right than place.
  result = start
  while walk.edges[result].before >= 0 and walk.edges[result].x > x:
    result = walk.edges[result].before


func isClose(walk: Walk; a, b: int32; foot: Fixed): bool =
  ## Tell whether two edges stand within pixel of each other before strip ends.

  template edges: untyped = walk.edges
    ## Name edges of outline.

  edges[b].y_top < foot and edges[a].x + ONE >= edges[b].x - abs(edges[b].slope)


func walkAny(
  walk: var Walk;
  sheet: var Sheet;
  bounds: Bounds;
  least, most: Fixed;
  is_plain: bool;
) =
  ## Walk outline that can have many sides at each height, by strips that no edge ends in.
  ##   Inside is what outline runs around, whichever way.
  ##   `is_plain` tells that edges end so often that nobody looks for where they cross.

  template edges: untyped = walk.edges
    ## Name edges of outline.

  # Set ends of list to sides of sheet, so no strip passes those.
  let
    head = walk.head
  (edges[head].x, edges[head].x_top) = (least, least)
  (edges[head+1].x, edges[head+1].x_top) = (most, most)
  var
    y = max(edges[edges[head].next].y_top, Fixed(bounds.top) * ONE)
    y_later = END  # Hold next height that some edge starts or ends at.

  template note(height, now: Fixed) =
    ## Keep height where it comes before others noted.
    let one = height
    if one > now and one < y_later: y_later = one

  template noteCrossing(a, b: int32; now: Fixed) =
    ## End next strip early where two neighbours cross within row.
    if edges[a].x + edges[a].slope > edges[b].x + edges[b].slope: y_later = now + QUARTER

  # Bring each edge that starts by now to first height, and find where first strip ends.
  block:
    var edge = edges[head].next
    while edges[edge].y_top <= y:
      edges[edge].goTo(y)
      note(edges[edge].y_foot, y)
      edge = edges[edge].next
    note(edges[edge].y_top, y)

  # Go down strip by strip, and ink each between its edges.
  while true:
    # Cut strip at quarter, half or whole row, whichever next height allows.
    var y_next = min(y_later, Fixed((y + 1).ceiled) * ONE)
    if ((y_next - y) and QUARTER) != 0: y_next = y + QUARTER
    elif ((y_next - y) and (ONE div 2)) != 0: y_next = y + ONE div 2
    let
      height = y_next - y
      halvings = if height == ONE: 0 elif height == QUARTER: 2 else: 1
      full = height.toAlpha
    y_later = END
    var
      winding = 0
      is_inside = false
      x_before = edges[head].x
      edge = edges[head].next
      left = head
      x_left = least
      rise_left = Fixed(0)
      column_before = least.floored

    # Ink strip from left to right, and take each edge on to next strip.
    while edges[edge].y_top <= y:
      # Ink from left side to right one, as outline goes in and out.
      let was_inside = is_inside
      winding += edges[edge].winding
      is_inside = winding != 0
      if was_inside and not is_inside:
        let x_right = min(most, edges[edge].x)
        edges[edge].x += ashr(edges[edge].slope, halvings)
        edges[edge].y = y_next
        let
          left_foot = max(least, edges[left].x)
          right_foot = min(most, edges[edge].x)
          next = edges[edge].next
          is_close = column_before > x_left.floored or column_before > edges[left].x.floored or
              walk.isClose(edge, next, y_next)
        sheet.inkTrapezoid(
          y.floored,
          x_left,
          x_right,
          left_foot,
          right_foot,
          rise_left,
          edges[edge].rise,
          full,
          is_apart = not (full == 255 and is_close),
        )
        column_before = max(x_right, edges[edge].x).ceiled
      else:
        if is_inside and not was_inside:
          (left, x_left, rise_left) = (edge, max(edges[edge].x, least), edges[edge].rise)
        edges[edge].x += ashr(edges[edge].slope, halvings)
        edges[edge].y = y_next

      # Take next step of edge that ends here, from where walk stands on it.
      let next = edges[edge].next
      while edges[edge].y_foot <= y_next and edges[edge].steps > 0:
        case edges[edge].kind
        of KindEdge.Line: break
        of KindEdge.Quadratic:
          (edges[edge].snapped_x, edges[edge].snapped_y) = (edges[edge].x, edges[edge].y)
        of KindEdge.Cubic:
          (edges[edge].curve_x, edges[edge].snapped_y) = (edges[edge].x, edges[edge].y)
        if not edges[edge].goOn: break
      if edges[edge].y_foot <= y_next: walk.remove(edge)
      else:
        note(edges[edge].y_foot, y_next)
        let x = edges[edge].x
        if x < x_before:
          let before = walk.findBefore(edges[edge].before, x)
          if edges[before].next != edge:
            walk.remove(edge)
            walk.insertAfter(edge, before)
        else: x_before = x
        let before = edges[edge].before
        if not is_plain and edges[before].before >= 0: noteCrossing(before, edge, y_next)
      edge = next

    # Ink rest of strip where outline goes on past last edge.
    if is_inside:
      sheet.inkTrapezoid(
        y.floored,
        x_left,
        most,
        max(least, edges[left].x),
        most,
        rise_left,
        0,
        full,
        is_apart = true,
      )
    y = y_next
    if y >= Fixed(bounds.foot) * ONE or sheet.isPast(y): break

    # Take in edges that start here, each at its place across.
    if edges[edge].y_top > y:
      note(edges[edge].y_top, y)
      continue
    let last = edges[edge].before
    if edges[last].x <= edges[edge].x:
      while edges[edge].y_top <= y:
        let before = edges[edge].before
        if edges[before].before >= 0: noteCrossing(before, edge, y)
        note(edges[edge].y_foot, y)
        edge = edges[edge].next
      note(edges[edge].y_top, y)
      continue
    var start = walk.findBefore(last, edges[edge].x)
    while true:
      let next = edges[edge].next
      while edges[start].next != edge and edges[edges[start].next].x < edges[edge].x:
        start = edges[start].next
      if edges[start].next != edge:
        walk.remove(edge)
        walk.insertAfter(edge, start)
      let (before, after) = (edges[edge].before, edges[edge].next)
      if edges[before].before >= 0: noteCrossing(before, edge, y)
      if edges[after].next >= 0: noteCrossing(edge, after, y)
      note(edges[edge].y_foot, y)
      (start, edge) = (edge, next)
      if edges[edge].y_top > y: break
    note(edges[edge].y_top, y)



#[ Fill ]#

func inkBox*(sheet: var Sheet; least, most: Point) =
  ## Draw sharp box between two corners, whose sides are cut to 1/256 of pixel.
  type Side = tuple[first, last: int]  #  Define both ends of box along one axis.

  func toSide(least, most: float32): Side =
    ## Cut both ends down.

    template cut(place: float32): int = int(ashr(Fixed(floor(place * 65536)) + 128, 8))
      ## Cut one end down to 1/256 of pixel, from 1/65536.

    (cut(least), cut(most))

  func share(side: Side, at: int): int =
    ## Find how much of pixel lies between ends, of 256.
    min(side.last, 256 * (at + 1)) - max(side.first, 256 * at)

  func isWithin(side: Side): bool =
    ## Tell whether both ends lie in one pixel, whose share Skia counts one less of, but for row
    ##     that box fills in part.
    ashr(side.first, 8) == ashr(side.last - 1, 8)

  let (across, down) = (toSide(least.x, most.x), toSide(least.y, most.y))
  if across.first >= across.last or down.first >= down.last: return
  for row in max(ashr(down.first, 8), sheet.top)..min(
    ashr(down.last - 1, 8), sheet.top + sheet.height - 1
  ):
    let share_down = down.share(row) - ord(down.isWithin)
    for column in max(ashr(across.first, 8), sheet.left)..min(
      ashr(across.last - 1, 8), sheet.left + sheet.width - 1
    ):
      let share_across = across.share(column)
      sheet.set(
        column, row,
        if share_down == 256: min(255, share_across - ord(across.isWithin))
        else: share_down * share_across shr 8,
      )


func inkRectangle(sheet: var Sheet; least, most: Point; bounds: Bounds) =
  ## Draw sharp rectangle by its sides, whose heights are not rounded.

  func toShare(share: float32): int =
    ## Turn share into number in 0 .. 255; one near none or all counts as such.
    let alpha = int(share * 255)
    if alpha > 247: 255 elif alpha < 8: 0 else: alpha

  let
    share_left = float32(bounds.left + 1) - least.x
    share_right = most.x - float32(bounds.right - 1)
    share_foot = most.y - float32(bounds.foot - 1)
    share_top =
      if bounds.foot - bounds.top == 1: most.y - least.y else: float32(bounds.top + 1) - least.y
  for row in max(bounds.top, sheet.top)..<min(bounds.foot, sheet.top + sheet.height):
    let down =
      if row == bounds.top: share_top elif row == bounds.foot - 1: share_foot else: 1.0'f32
    for column in max(bounds.left, sheet.left)..<min(bounds.right, sheet.left + sheet.width):
      let across =
        if column == bounds.left: share_left
        elif column == bounds.right - 1: share_right
        else: 1.0'f32
      sheet.set(column, row, toShare(across * down))


func fill*(walk: var Walk, outline: var Outline, sheet: var Sheet) =
  ## Draw all that outline runs around, whichever way.
  ##   Outline moves to corner of tight picture first, and otherwise only out of places below zero,
  ##       where numbers are cut other way.
  ##   Side that rounding moves past outline is cut there on tight picture, and stands elsewhere.
  if outline.isEmpty: return
  let
    place = outline.bounds
    (left, top) =
      if sheet.form == FormSheet.PictureTight: (place.left, place.top)
      else: (min(place.left, 0), min(place.top, 0))
  outline.shift(-left, -top)
  sheet.left -= left
  sheet.top -= top
  let
    bounds = outline.bounds
    (width, height) = (bounds.right - bounds.left, bounds.foot - bounds.top)
  if width > 0 and height > 0:
    let
      is_small = width <= 32 and (width + 3) div 4 * 4 * height <= 1024
      corners =
        if is_small and width >= 3: outline.findRectangle else: none(array[2, Point])
    if corners.isSome: sheet.inkRectangle(corners.get[0], corners.get[1], bounds)
    else:
      walk.addEdges(outline)
      sheet.way =
        if is_small: Way.Masked elif walk.is_convex: Way.Convex else: Way.Any
      let
        is_cut = is_small or sheet.form == FormSheet.PictureTight
        cut = if is_cut: bounds else: sheet.picture
        is_open = not is_cut and sheet.form == FormSheet.Page
        least = if is_open: -END div 2 else: Fixed(cut.left) * ONE
        most = if is_open: END div 2 else: Fixed(cut.right) * ONE
      sheet.kept_from = clamp(bounds.left - sheet.left, 0, sheet.width)
      sheet.kept_until = clamp(bounds.right - sheet.left, 0, sheet.width)
      if walk.edges.len > 2:
        if walk.is_convex and walk.edges.len >= 4: walk.walkConvex(sheet, bounds, least, most)
        else: walk.walkAny(sheet, bounds, least, most, outline.points.len > 2 * height)
      sheet.flush
  sheet.left += left
  sheet.top += top
  outline.clear



#[ Hairline ]#

func layThin(sheet: var Sheet; column, row: int; alpha, full: int; is_slanted: bool) =
  ## Lay ink that is `full` of 255 dark over what pixel holds.
  ##   Skia rounds this another way for line that is neither level nor upright.
  let (x, y) = (column - sheet.left, row - sheet.top)
  if full == 255: sheet.lay(column, row, alpha)
  elif alpha > 0 and x in 0..<sheet.width and y in 0..<sheet.height:
    let
      at = y * sheet.width + x
      thin = full * (alpha + 1)
      kept =  # Share of 256 that stays of ground.
        if is_slanted: (0xffff - thin + (0xffff - thin) shr 8) shr 8 else: 256 - thin shr 8
    sheet.pixels[at] = uint8(255 - (255 - int(sheet.pixels[at])) * kept shr 8)


func inkHair(sheet: var Sheet; a, b: tuple[x, y: Fixed]; full: int) =
  ## Draw straight line between places in 1/64 of pixel, as routine below has it.
  if max(abs(b.x - a.x), abs(b.y - a.y)) > 511 * 64:
    # Cut longer line in half, so its slope stays fine; Skia cuts half of each end down.
    let middle = (x: ashr(a.x, 1) + ashr(b.x, 1), y: ashr(a.y, 1) + ashr(b.y, 1))
    sheet.inkHair(a, middle, full)
    sheet.inkHair(middle, b, full)
    return

  func fraction(sixths: Fixed): Fixed = sixths and 63
    ## Take what stands past whole pixel.

  # Name way that line is long in, so one walk serves both.
  let
    is_level = abs(b.x - a.x) > abs(b.y - a.y)
    (p, q) = if is_level: ((a.x, a.y), (b.x, b.y)) else: ((a.y, a.x), (b.y, b.x))
    (start, finish) = if p[0] <= q[0]: (p, q) else: (q, p)
    (long, wide) = (finish[0] - start[0], finish[1] - start[1])
  if long == 0: return

  # Find where line stands beside middle of its first step, and how much of both ends it takes.
  let
    (first, last) = (int(ashr(start[0], 6)), int(ashr(finish[0] + 63, 6)))
    slope = (wide shl 16) div long
    begun = (start[1] shl 10) + ashr(slope * (32 - fraction(start[0])) + 32, 6)
    (share_first, share_last) =
      if last - first == 1: (long, Fixed(0)) else: (64 - fraction(start[0]), fraction(finish[0]))
    (edge, count) = if is_level: (sheet.left, sheet.width) else: (sheet.top, sheet.height)

  # Ink steps that sheet shows.
  for step in max(first, edge)..<min(last, edge + count):
    let
      share =
        if step == first: share_first
        elif step == last - 1 and share_last > 0: share_last
        else: 64
      place = begun + slope * Fixed(step - first) + ONE div 2
      (across, alpha) = (place.floored, int(ashr(place, 8) and 0xff))
    for (side, ink) in [(across - 1, 255 - alpha), (across, alpha)]:
      let one = int(ashr(Fixed(ink) * share, 6))
      if is_level: sheet.layThin(step, side, one, full, is_slanted = wide != 0)
      else: sheet.layThin(side, step, one, full, is_slanted = wide != 0)


func inkHair*(sheet: var Sheet; a, b: Point; full: int) =
  ## Draw straight line of one pixel's width: each step of its longer way inks two pixels beside it.
  ##   Ink is `full` of 255 dark, as line thinner than pixel has it.
  ##   Step that line enters or leaves part-way is inked by that part.

  func toSixths(place: float32): Fixed = Fixed(floor(place * 64))
    ## Cut place down to 1/64 of pixel.

  sheet.inkHair((x: a.x.toSixths, y: a.y.toSixths), (x: b.x.toSixths, y: b.y.toSixths), full)
