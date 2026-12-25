## Ink boxes, rings and lines as Chromium does, so window draws page's own in same pixels.
##
##   |--------|---------------------------------------------------------------------------------|
##   | Rule   | What Skia does                                                                  |
##   |--------|---------------------------------------------------------------------------------|
##   | Border | One of one pixel is hairline; wider one is box less box inside it               |
##   | Stroke | Outline goes along both sides of line, and straight across its ends             |
##   | Joint  | Outer side runs on to where both edges meet; where that is too far, it is cut   |
##   |        | Inner side goes through point of line, so short steps leave no gap              |
##   |--------|---------------------------------------------------------------------------------|
##
## Places are pixels of window less those of area's first pixel, so shape larger than area is
##   inked piece by piece.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}
{.localPassC: "-O2".}  # Debug build inks each frame too.
{.push stackTrace: off.}  # Frame of each small call costs more than call does.
{.used.}  # Shim alone calls what this exports, and Nim sees no use of it.

import std/[math]

import ./ink



#[ Boxes ]#

type Box* = object  ## Define box with round corners by its edges, in pixels of area.
  left*, top*, right*, foot*, radius*: float


func within(box: Box, inset: float): Box =
  ## Shrink box by same distance on each side, corners with it.
  Box(
    left: box.left + inset, top: box.top + inset, right: box.right - inset,
    foot: box.foot - inset, radius: max(0.0, box.radius - inset),
  )


func addBox(area: var Area; box: Box; is_hole = false) =
  ## Add outline of box: left side runs down and right one up, and those of hole other way.
  let (high, low) = (box.top + box.radius, box.foot - box.radius)
  for is_right in [false, true]:
    let
      side = if is_right: box.right else: box.left
      middle = if is_right: box.right - box.radius else: box.left + box.radius
      is_downward = is_right == is_hole
      (top, foot) = (Place(x: side, y: high), Place(x: side, y: low))
    area.addArc(Place(x: middle, y: high), box.radius, is_right, false, is_downward)
    area.addArc(Place(x: middle, y: low), box.radius, is_right, true, is_downward)
    if is_downward: area.addLine(top, foot) else: area.addLine(foot, top)


func addHairBox(area: var Area, box: Box) =
  ## Add line one pixel wide along edge of box: four sides, then four corners.
  let
    (left, right) = (box.left + box.radius, box.right - box.radius)
    (top, foot) = (box.top + box.radius, box.foot - box.radius)
  area.addHair(Place(x: left, y: box.top), Place(x: right, y: box.top))
  area.addHair(Place(x: left, y: box.foot), Place(x: right, y: box.foot))
  area.addHair(Place(x: box.left, y: top), Place(x: box.left, y: foot))
  area.addHair(Place(x: box.right, y: top), Place(x: box.right, y: foot))
  for is_right in [false, true]:
    for is_low in [false, true]:
      let centre = Place(x: if is_right: right else: left, y: if is_low: foot else: top)
      area.addHairArc(centre, box.radius, is_right, is_low)


proc fill*(area: var Area, box: Box, thickness: float) =
  ## Fill area with share of each pixel inside box, or inside its border so thick.
  ##   Zero fills whole box.
  if thickness == 1: area.addHairBox(box.within(0.5))
  else:
    area.addBox(box)
    if thickness > 0: area.addBox(box.within(thickness), is_hole = true)
    area.settle



#[ Lines ]#

func normal(a, b: Place, reach: float): Place =
  ## Find step from line to its left side, `reach` long.
  let (x, y) = (b.x - a.x, b.y - a.y)
  let length = hypot(x, y)
  Place(x: reach * y / length, y: -reach * x / length)


func isApart(a, b: Place): bool = abs(a.x - b.x) + abs(a.y - b.y) > 1e-3
  ## Tell whether two points are far enough apart for line to have way.


func joint(
  at, before, after: Place; reach, miter, side: float
): tuple[points: array[3, Place], count: int] =
  ## Find points that one side of line goes through where two steps of it meet.
  ##   `before` and `after` lead from line to its left side, and `side` is -1 for right one.
  template off(step: Place, share: float): Place =
    ## Step away from line, on this side of it.
    Place(x: at.x + share * step.x, y: at.y + share * step.y)
  let
    dot = (before.x * after.x + before.y * after.y) / (reach * reach)
    turn = before.x * after.y - before.y * after.x
    is_outer = turn * side > 0
    half = sqrt(max(0.0, (1 + dot) / 2))  # Sine of half angle between steps.
  if 1 - dot < 1.0 / 4096: result = ([off(before, side), at, at], 1)
  elif not is_outer: result = ([off(before, side), at, off(after, side)], 3)
  elif half * miter < 1 or 1 + dot < 1.0 / 4096:
    result = ([off(before, side), off(after, side), at], 2)
  else:
    let sum = Place(x: before.x + after.x, y: before.y + after.y)
    result = ([off(sum, side / (2 * half * half)), at, at], 1)


type Walk = object  ## Define way along one side of line, which right side goes backwards.
  side: float
  first, last: Place
  is_begun: bool


func go(walk: var Walk; area: var Area; until: Place) =
  ## Go on along side to point, so both sides together enclose line.
  if not walk.is_begun: (walk.first, walk.is_begun) = (until, true)
  elif walk.side > 0: area.addLine(walk.last, until)
  else: area.addLine(until, walk.last)
  walk.last = until


func strokeSide(
  area: var Area; points: openArray[Place]; is_closed: bool; reach, miter, side: float
) =
  ## Add one side of line, with its half of both ends where line is open.
  let count = points.len
  var
    walk = Walk(side: side)
    before = Place()
    has_before = false
    (begin, finish) = (points[0], points[0])

  # Lead into first joint of closed line from last step that has length.
  if is_closed:
    for i in countdown(count - 1, 0):
      let (a, b) = (points[i], points[(i + 1) mod count])
      if not isApart(a, b): continue
      (before, has_before) = (normal(a, b, reach), true)
      break

  # Walk steps that have length, each from joint to joint.
  for i in 0..<(if is_closed: count else: count - 1):
    let (a, b) = (points[i], points[(i + 1) mod count])
    if not isApart(a, b): continue
    let after = normal(a, b, reach)
    if has_before:
      let (corners, number) = joint(a, before, after, reach, miter, side)
      for corner in 0..<number: walk.go(area, corners[corner])
    else:
      begin = a
      walk.go(area, Place(x: a.x + side * after.x, y: a.y + side * after.y))
    (before, has_before, finish) = (after, true, b)
  if not has_before: return
  if is_closed:
    walk.go(area, walk.first)
    return

  # Go straight across each end, between this side and middle.
  walk.go(area, Place(x: finish.x + side * before.x, y: finish.y + side * before.y))
  if side > 0:
    area.addLine(walk.last, finish)
    area.addLine(begin, walk.first)
  else:
    area.addLine(finish, walk.last)
    area.addLine(walk.first, begin)


proc stroke*(
  area: var Area; points: openArray[Place]; is_closed: bool; thickness, miter: float
) =
  ## Fill area with share of each pixel inside line so thick through points.
  ##   Joint reaches at most `miter` halves of thickness from its point.
  if points.len < 2: return
  if thickness == 1:
    for i in 1..points.high: area.addHair(points[i-1], points[i])
    if is_closed: area.addHair(points[points.high], points[0])
    return
  for side in [1, -1]:
    area.strokeSide(points, is_closed, thickness / 2, miter, float(side))
  area.settle


proc fill*(area: var Area, points: openArray[Place]) =
  ## Fill area with share of each pixel inside closed outline through points.
  for i in 0..points.high: area.addLine(points[i], points[(i + 1) mod points.len])
  area.settle



#[ Entries of Shim ]#

const POINTS_MAX = 1024  ## Bound points of one line that shim draws.

var
  AREA_SHAPE: Area  ## Hold shape being inked, since shim inks one at once and stack is small.
  PLACES: array[POINTS_MAX, Place]  ## Hold its points, moved to area.

proc inkBox(
  left, top, right, foot, radius, thickness, sigma: cfloat;
  width, height: cint;
  pixels: ptr UncheckedArray[uint8];
) {.cdecl, exportc: "inkBox".} =
  ## Write coverage of box, or of its border, or of its shadow, whose blur is twice `sigma`.
  AREA_SHAPE.clear(int(width), int(height))
  AREA_SHAPE.fill(
    Box(
      left: float(left), top: float(top), right: float(right), foot: float(foot),
      radius: float(radius),
    ),
    float(thickness),
  )
  if sigma > 0: AREA_SHAPE.blur(float(sigma))
  AREA_SHAPE.write(pixels)


proc inkLine(
  points: ptr UncheckedArray[array[2, cfloat]];
  count: cint;
  scale: cfloat;
  is_closed: bool;
  thickness, miter: cfloat;
  left, top, width, height: cint;
  pixels: ptr UncheckedArray[uint8];
) {.cdecl, exportc: "inkLine".} =
  ## Write coverage of line through points, or of what they enclose where it has no thickness.
  ##   Points are places of window, times `scale` pixels, less first pixel of area.
  AREA_SHAPE.clear(int(width), int(height))
  let held = min(int(count), POINTS_MAX)
  for i in 0..<held:
    PLACES[i] = Place(
      x: float(points[i][0]) * float(scale) - float(left),
      y: float(points[i][1]) * float(scale) - float(top),
    )
  if thickness > 0:
    AREA_SHAPE.stroke(
      PLACES.toOpenArray(0, held - 1), is_closed, float(thickness), float(miter)
    )
  else: AREA_SHAPE.fill(PLACES.toOpenArray(0, held - 1))
  AREA_SHAPE.write(pixels)
