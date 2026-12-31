## Hold outline of shape, as straight and bent pieces in pixels, height downward.
##   Internal of glazier: `areas.nim` keeps outlines, `strokes.nim` draws line around one, and
##       `walks.nim` fills one. No user imports it, so its names can change with any version.
##   Port of source of Skia at milestone 159, as `walks.nim` says.
##   |-----------------|------------------------------|------------------|
##   | Name here       | Name there                   | File there       |
##   |-----------------|------------------------------|------------------|
##   | `Outline`       | `SkPath`                     | `SkPath.h`       |
##   | `findRoots`     | `SkFindUnitQuadRoots`        | `SkGeometry.cpp` |
##   | `cutRound`      | `SkConic::chop`, `subdivide` | same             |
##   | `quadratics`    | `SkConic::chopIntoQuadsPOW2` | same             |
##   | `findRectangle` | `SkPathPriv::IsRectContour`  | `SkPathPriv.cpp` |
##   |-----------------|------------------------------|------------------|

{.experimental: "strictFuncs".}

import std/[math, options]


const FLAGS_INK* = "-O2 -ffp-contract=off" &
    (when defined(i386): " -msse2 -mfpmath=sse" else: "")
  ## Tell C compiler to round each step of math alike on each machine, so pixels are equal there.
  ##   Unit of 32-bit processor else keeps more digits, and ARM rounds product and sum at once.
  ##   Debug build inks each frame too, so its smallest routines keep no trace.
  ##   Routine within routine is given all that it reads, since one that captures takes object on
  ##       heap for each call; probe `inkWord` counts those.

{.localPassC: FLAGS_INK.}



#[ Points ]#

type Point* = object  ## Define place or step in pixels, as wide as Skia keeps it.
  x*, y*: float32

func `+`*(a, b: Point): Point = Point(x: a.x + b.x, y: a.y + b.y)
  ## Add two steps.

func `-`*(a, b: Point): Point = Point(x: a.x - b.x, y: a.y - b.y)
  ## Find step from second point to first.

func `*`*(a: Point, scale: float32): Point = Point(x: a.x * scale, y: a.y * scale)
  ## Lengthen step.


func mix*(a, b: Point; t: float32): Point =
  ## Find point between two, at share `t` of way.
  Point(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)


func divideShare*(part, whole: float32): Option[float32] =
  ## Divide part by whole, where that lies between 0 and 1.
  let (a, b) = if part < 0: (-part, -whole) else: (part, whole)
  if b == 0 or a == 0 or a >= b: return
  let share = a / b
  if share > 0: result = some(share)


func findRoots*(square, slope, level: float32): tuple[shares: array[2, float32], count: int] =
  ## Find where 𝑠𝑡² + 𝑙𝑡 + 𝑐 is zero between 0 and 1, both left out, in order.

  template put(share: Option[float32]) =
    ## Keep share that lies between.
    let one = share
    if one.isSome:
      result.shares[result.count] = one.get
      inc result.count

  if square == 0:
    put(divideShare(-level, slope))
    return
  let inside = float(slope) * float(slope) - 4 * float(square) * float(level)
  if inside < 0: return
  let
    root = float32(sqrt(inside))
    half = if slope < 0: -(slope - root) / 2 else: -(slope + root) / 2
  put(divideShare(half, square))
  put(divideShare(level, half))
  if result.count < 2: return
  if result.shares[0] > result.shares[1]: swap(result.shares[0], result.shares[1])
  elif result.shares[0] == result.shares[1]: result.count = 1



#[ Outlines ]#

const WEIGHT_QUARTER* = sqrt(0.5'f32)  ## Set weight of arc that is quarter of circle.

type  #  Define outline, and pieces that it is made of.
  KindPiece* {.pure.} = enum  ## Define what piece of outline draws.
    Move, Line, Quadratic, Round, Cubic

  Outline* = object  ## Define outline that is filled or gone round.
    ##   Its lists grow to those of largest outline, once.
    pieces*: seq[KindPiece]
    points*: seq[Point]  ## Hold points that each piece adds, its end last.
    weights: seq[float32]  ## Hold weight of each round piece.

  Curve* = object  ## Define one piece with its start, i.e. `points[0]`, and points that it adds.
    kind*: KindPiece
    points*: array[4, Point]
    weight*: float32  ## Hold cosine of half turn of round piece.

  Bounds* = object  ## Define whole pixels that outline stands in: first ones, and those past last.
    left*, top*, right*, foot*: int

const LUT_COUNT_BY_KIND*: array[KindPiece, int] = [1, 1, 2, 2, 3]
  ## Look up how many points piece adds.


func clear*(outline: var Outline) =
  ## Forget outline, and keep its room.
  outline.pieces.setLen(0)
  outline.points.setLen(0)
  outline.weights.setLen(0)


func moveTo*(outline: var Outline, a: Point) =
  ## Start part of outline; part before it is closed by straight line where outline is filled.
  outline.pieces.add KindPiece.Move
  outline.points.add a


func lineTo*(outline: var Outline, b: Point) =
  ## Go straight to point.
  outline.pieces.add KindPiece.Line
  outline.points.add b


func quadraticTo*(outline: var Outline; b, c: Point) =
  ## Go to second point by curve that first one bends.
  outline.pieces.add KindPiece.Quadratic
  outline.points.add b
  outline.points.add c


func roundTo*(outline: var Outline; b, c: Point; weight = WEIGHT_QUARTER) =
  ## Go to second point by arc of circle, whose tangents meet at first one.
  outline.pieces.add KindPiece.Round
  outline.points.add b
  outline.points.add c
  outline.weights.add weight


func cubicTo*(outline: var Outline; b, c, d: Point) =
  ## Go to third point by curve that first two bend.
  outline.pieces.add KindPiece.Cubic
  outline.points.add b
  outline.points.add c
  outline.points.add d

func last*(outline: var Outline): var Point = outline.points[^1]
  ## Reach point that outline stands at.

func isEmpty*(outline: Outline): bool = outline.points.len == 0
  ## Tell whether outline holds nothing.


iterator curves*(outline: Outline): Curve =
  ## Walk pieces of outline, each with point that one before it ends at.
  var
    curve: Curve
    at, round = 0
  for kind in outline.pieces:
    let count = LUT_COUNT_BY_KIND[kind]
    curve.kind = kind
    for i in 1..count: curve.points[i] = outline.points[at+i-1]
    if kind == KindPiece.Move: curve.points[0] = curve.points[1]
    if kind == KindPiece.Round:
      curve.weight = outline.weights[round]
      inc round
    yield curve
    curve.points[0] = curve.points[count]
    at += count


func add*(outline: var Outline, other: Outline) =
  ## Add each part of other outline.
  outline.pieces.add other.pieces
  outline.points.add other.points
  outline.weights.add other.weights


func addBack*(outline: var Outline, side: Outline, is_apart: bool) =
  ## Add one part from its end to its start, as part of its own or straight on from last point.
  ##   Side of line holds no cubic, since quadratic curves follow each curve.
  var (at, round) = (side.points.high, side.weights.len)
  if at < 0: return
  if is_apart: outline.moveTo(side.points[at])
  else: outline.lineTo(side.points[at])

  template before(count: int): Point = side.points[at-count]
    ## Read point that stands so many before.

  for i in countdown(side.pieces.high, 0):
    let kind = side.pieces[i]
    case kind
    of KindPiece.Move, KindPiece.Cubic: discard
    of KindPiece.Line: outline.lineTo(before(1))
    of KindPiece.Quadratic: outline.quadraticTo(before(1), before(2))
    of KindPiece.Round:
      dec round
      outline.roundTo(before(1), before(2), side.weights[round])
    at -= LUT_COUNT_BY_KIND[kind]


func bounds*(outline: Outline): Bounds =
  ## Find whole pixels that points of outline stand in, those that bend curves among them.
  var (least, most) = (outline.points[0], outline.points[0])
  for point in outline.points:
    (least.x, least.y) = (min(least.x, point.x), min(least.y, point.y))
    (most.x, most.y) = (max(most.x, point.x), max(most.y, point.y))
  Bounds(
    left: int(floor(least.x)),
    top: int(floor(least.y)),
    right: int(ceil(most.x)),
    foot: int(ceil(most.y)),
  )


func shift*(outline: var Outline; across, down: int) =
  ## Move outline by whole pixels.
  for point in outline.points.mitems:
    point.x += float32(across)
    point.y += float32(down)


func findRectangle*(outline: Outline): Option[array[2, Point]] =
  ## Find least and most corner of outline that is one sharp rectangle with level, upright sides.
  ##   Side can hold points between its ends, and last side can be step that closes outline.

  template p: untyped = outline.points
    ## Name points of outline.

  # Refuse outline that is not one part of straight pieces.
  if p.len < 4 or outline.pieces[0] != KindPiece.Move: return
  for kind in outline.pieces.toOpenArray(1, outline.pieces.high):
    if kind != KindPiece.Line: return

  # Follow sides, each of which goes other way than one before last.
  var
    ways: array[4, int]
    count = 0
    (at, first, third) = (p[0], p[0], p[0])
  for i in 1..p.len:
    let
      is_closing = i == p.len
      finish = if is_closing: p[0] else: p[i]
      step = finish - at
    if step.x != 0 and step.y != 0: return
    if step == Point(): continue
    let way = ord(step.x != 0) + 2 * ord(step.x > 0 or step.y > 0)
    if is_closing and count > 0 and way == ways[0]: break
    if count > 0 and way == ways[count-1]:
      if count == 3 and not is_closing: third = finish
    else:
      if count == 4 or (count >= 2 and (way xor ways[count-2]) != 2): return
      ways[count] = way
      inc count
      if count == 2: first = at elif count == 3: third = finish
    at = finish
  if count < 3: return
  some(
    [
      Point(x: min(first.x, third.x), y: min(first.y, third.y)),
      Point(x: max(first.x, third.x), y: max(first.y, third.y)),
    ]
  )



#[ Arcs ]#

func cutRound(a, b, c: Point; weight: float32): tuple[before, middle, after: Point] =
  ## Cut arc in half, and find point that bends each half, and one between them.
  ##   Chromium builds Skia with `SK_SUPPORT_LEGACY_CONIC_CHOP`, whose sums are rounded other way.
  ##     So few pixels of round box part from those of Skia built without it.
  ##   Rounding leaves height of each in its order, since edge must never turn.

  func order(first, middle, last: float32): float32 =
    ## Move height that stands beyond both others to nearer one.
    if (first - middle) * (last - middle) <= 0: middle
    elif abs(middle - first) < abs(middle - last): first
    else: last

  let scale = 1'f32 / (1'f32 + weight)

  func between(first, middle, last, weight, scale: float32): tuple[
    before, middle, after: float32
  ] =
    ## Cut arc along one axis.
    let bend = weight * middle
    (
      (first + bend) * scale,
      (first + 2'f32 * bend + last) * scale * 0.5'f32,
      (bend + last) * scale,
    )

  let (x, y) = (
    between(a.x, b.x, c.x, weight, scale), between(a.y, b.y, c.y, weight, scale)
  )
  result = (
    Point(x: x.before, y: y.before), Point(x: x.middle, y: y.middle),
    Point(x: x.after, y: y.after),
  )
  if (a.y - b.y) * (c.y - b.y) > 0: return
  result.middle.y = order(a.y, result.middle.y, c.y)
  if (a.y - result.before.y) * (result.middle.y - result.before.y) > 0: result.before.y = a.y
  if (result.middle.y - result.after.y) * (c.y - result.after.y) > 0: result.after.y = c.y


iterator quadratics*(a, b, c: Point; weight = WEIGHT_QUARTER): tuple[start, middle, finish: Point] =
  ## Walk quadratic curves that arc of circle is cut into, whose tangents meet at second point.
  ##   It is halved until curves should stray from it by quarter of pixel at most.
  let
    share = (weight - 1) / (4 * (2 + (weight - 1)))
    (across, down) = (share * (a.x - 2 * b.x + c.x), share * (a.y - 2 * b.y + c.y))
  var
    stray = sqrt(across * across + down * down)
    halvings = 0
  while halvings < 5 and stray > 0.25:
    stray *= 0.25
    inc halvings

  # Halve each arc in turn, so list of curves doubles in its own room.
  var
    curves: array[32, array[3, Point]]
    weight_now = weight
  curves[0] = [a, b, c]
  for level in 0..<halvings:
    for i in countdown((1 shl level) - 1, 0):
      let
        curve = curves[i]
        (before, middle, after) = cutRound(curve[0], curve[1], curve[2], weight_now)
      curves[2*i] = [curve[0], before, middle]
      curves[2*i+1] = [middle, after, curve[2]]
    weight_now = sqrt(0.5'f32 + weight_now * 0.5'f32)
  for i in 0 ..< 1 shl halvings: yield (curves[i][0], curves[i][1], curves[i][2])
