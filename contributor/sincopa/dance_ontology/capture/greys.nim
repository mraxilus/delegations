## Find small marks in picture of film, and find each one again in other pictures.
##
##   |----------|------------------------------------------------------------------------|
##   | Code     | Meaning                                                                |
##   |----------|------------------------------------------------------------------------|
##   | Grey     | picture in shades of grey, row by row from its top                     |
##   | Halvings | picture, and same picture at half, quarter and eighth of its size      |
##   | Spot     | place in picture, in its points: across from left, down from top       |
##   | corners  | spots that differ from all round them, so each can be found again      |
##   | followed | spot of one picture in another, near place where it is looked for      |
##   | likeness | how alike two spots look, from -1 to 1                                 |
##   |----------|------------------------------------------------------------------------|
##
##   Spot is followed by way of Lucas and Kanade: patch about it slides to where it differs least.
##     It slides through coarse picture first, so it may be far from where it is looked for.
##     Spot is then followed back, and one that does not come home is dropped.
##   Middle of point stands at whole number, so picture spans from -0.5.
##   Written for this project, since page has to run it as well as program does (Article II.8).
##     Cost: OpenCV does same by hand-written vector code, and page cannot load it as it stands.

{.experimental: "strictFuncs".}
{.localPassC: "-ffast-math".}  # Lets sums over patch run side by side; no shade is infinite.

import std/[algorithm, math, options]


type  #  Define picture, and place in it.
  Grey* = object  ## Define picture in shades of grey.
    width*, height*: int
    cells*: seq[uint8]  ## Hold shade of each point, row by row from top.

  Halvings* = seq[Grey]  ## Define picture and its halves, each half as wide as one before.

  Spot* = object  ## Define place in picture, in its points.
    x*, y*: float32

const  #  Set how spots are found and followed.
  REACH = 10  ## Hold patch of so many points to each side of its middle.
  SIDE = 2 * REACH + 1
  CELLS_PATCH = SIDE * SIDE
  SIDE_WIDE = SIDE + 2
  STEPS_MOST = 20  ## Let patch slide so many times in one picture.
  STEP_LEAST = 0.01'f32  ## Take patch as still once it slides by less, in points.
  STEP_ROUGH = 0.1'f32  ## Take it so where smaller picture goes on from there, or none needs more.
  HOME_MOST = 0.5'f32  ## Drop spot that comes home further off than this, in points.
  FIRM_LEAST = 0.25'f32
    ## Ask patch for so much slope along its weakest way, squared, on mean of its points.
    ##   Weaker one slides along its own edge, and settles anywhere on it.
  STEP_SAME = 0.03'f32
    ## Read patch as of same size where it differs by less: third of point at its edge.
  BLOCK = 3  ## Weigh corner over so many points to each side.
  SHARE_LEAST = 0.004'f32  ## Take no corner weaker than this share of strongest.

type
  Patch = array[CELLS_PATCH, float32]  ## Define shades about spot, row by row.
  PatchWide = array[SIDE_WIDE * SIDE_WIDE, float32]
    ## Define same, one point wider each way, so that slope at each point of patch lies in it.


func `-`*(a, b: Spot): Spot {.inline.} = Spot(x: a.x - b.x, y: a.y - b.y)
func `+`*(a, b: Spot): Spot {.inline.} = Spot(x: a.x + b.x, y: a.y + b.y)
func `*`*(a: Spot, k: float32): Spot {.inline.} = Spot(x: a.x * k, y: a.y * k)


func norm*(spot: Spot): float32 = sqrt(spot.x * spot.x + spot.y * spot.y)
  ## Measure how far apart two spots are, given one less other.


func isWithin*(grey: Grey, spot: Spot, edge: float32): bool =
  ## Say whether spot stands in picture, so many points or more from its edge.
  spot.x >= edge and spot.y >= edge and
    spot.x <= float32(grey.width - 1) - edge and spot.y <= float32(grey.height - 1) - edge



#[ Shades between Points ]#

func shade*(grey: Grey, spot: Spot): float32 =
  ## Read shade between points; edge goes on past itself.
  let
    x = clamp(spot.x, 0'f32, float32(grey.width - 1))
    y = clamp(spot.y, 0'f32, float32(grey.height - 1))
    (left, top) = (min(int(x), grey.width - 2), min(int(y), grey.height - 2))
    (u, v) = (x - float32(left), y - float32(top))
    at = top * grey.width + left
  template cell(i: int): float32 = float32(grey.cells[i])
    ## Read shade of one point.
  (cell(at) * (1'f32 - u) + cell(at + 1) * u) * (1'f32 - v) +
    (cell(at + grey.width) * (1'f32 - u) + cell(at + grey.width + 1) * u) * v


func mix(row: var openArray[float32]; upper, lower: openArray[uint8]; u, v: float32) =
  ## Read one row of shades between two rows of points, by share across and share down.
  ##   Rows are handed in, so compiler keeps their places and takes many points at once.
  let (a, b, c, d) = ((1'f32 - u) * (1'f32 - v), u * (1'f32 - v), (1'f32 - u) * v, u * v)
  for i in 0..row.high:
    row[i] = a * float32(upper[i]) + b * float32(upper[i+1]) + c * float32(lower[i]) +
      d * float32(lower[i+1])


func read(patch: var (Patch | PatchWide); grey: Grey; middle: Spot; step = 1'f32) =
  ## Read shades about spot, so many points apart.
  ##   Hot path: runs up to `STEPS_MOST` times for each spot, picture and size.
  ##     Allocates nothing.
  ##   At step of one all of patch shares one place between points, so its loop is straight.
  ##   Edge of picture goes on past itself: points that patch needs there are copied out first.
  ##     In small sizes most patches reach past edge.
  const side = when patch is Patch: SIDE else: SIDE_WIDE
  let
    reach = step * float32(side div 2)
    (left, top) = (middle.x - reach, middle.y - reach)
  if step != 1'f32:
    for down in 0..<side:
      for across in 0..<side:
        patch[down*side+across] =
          grey.shade(Spot(x: left + step * float32(across), y: top + step * float32(down)))
    return
  let
    (x, y) = (int(floor(left)), int(floor(top)))
    (u, v) = (left - float32(x), top - float32(y))
  if x >= 0 and y >= 0 and x + side < grey.width and y + side < grey.height:
    for down in 0..<side:
      let row = (y + down) * grey.width + x
      mix(
        patch.toOpenArray(down * side, down * side + side - 1),
        grey.cells.toOpenArray(row, row + side),
        grey.cells.toOpenArray(row + grey.width, row + grey.width + side), u, v)
    return
  var points {.noinit.}: array[(side + 1) * (side + 1), uint8]  # Every one written below.
  for down in 0..side:
    let row = clamp(y + down, 0, grey.height - 1) * grey.width
    for across in 0..side:
      points[down*(side+1)+across] = grey.cells[row+clamp(x+across, 0, grey.width-1)]
  for down in 0..<side:
    let row = down * (side + 1)
    mix(
      patch.toOpenArray(down * side, down * side + side - 1), points.toOpenArray(row, row + side),
      points.toOpenArray(row + side + 1, row + 2 * side + 1), u, v)


func evened(patch: var Patch): float32 =
  ## Take mean off patch, and give how much its shades differ: root of their squares, added up.
  var (sum, square) = (0'f32, 0'f32)
  for value in patch: sum += value
  let mean = sum / float32(CELLS_PATCH)
  for value in patch.mitems:
    value -= mean
    square += value * value
  sqrt(square)


func halved(grey: Grey): Grey =
  ## Draw picture at half its size: each point is mean of points about it, near ones for more.
  ##   Point of half lies on every other point of whole, so spot halves with no shift.
  result = Grey(width: (grey.width + 1) div 2, height: (grey.height + 1) div 2)
  result.cells = newSeq[uint8](result.width * result.height)
  let (width, last_row, last_column) = (grey.width, grey.height - 1, grey.width - 1)
  var sums = newSeq[int32](width)
  for down in 0..<result.height:
    # Add up five rows about this one, by 1, 4, 6, 4 and 1.
    let
      y = 2 * down
      (a, b) = (max(y - 2, 0) * width, max(y - 1, 0) * width)
      (c, d, e) = (y * width, min(y + 1, last_row) * width, min(y + 2, last_row) * width)
    for x in 0..<width:
      sums[x] = int32(grey.cells[a+x]) + 4 * int32(grey.cells[b+x]) + 6 * int32(grey.cells[c+x]) +
        4 * int32(grey.cells[d+x]) + int32(grey.cells[e+x])

    # Add up five of those about each point, by same shares.
    let row = down * result.width
    for across in 0..<result.width:
      let
        x = 2 * across
        sum = sums[max(x - 2, 0)] + 4 * sums[max(x - 1, 0)] + 6 * sums[x] +
          4 * sums[min(x + 1, last_column)] + sums[min(x + 2, last_column)]
      result.cells[row+across] = uint8((sum + 128) shr 8)


func halvings*(grey: sink Grey; count: int): Halvings =
  ## Draw picture at so many sizes, whole one first.
  result.add grey
  while result.len < count: result.add result[^1].halved



#[ Corners ]#

func strengths(grey: Grey): seq[float32] =
  ## Weigh how much picture changes about each point along way in which it changes least.
  ##   That is lesser root of slopes about point (Shi and Tomasi).
  ##   Linear in points of picture, whatever `BLOCK` is, since sums slide.
  let (width, height) = (grey.width, grey.height)
  result = newSeq[float32](width * height)
  var  #  Hold sums of slopes over rows of block, column by column.
    columns: array[3, seq[int32]]
    rows: array[3, seq[int32]]  #  Hold slopes of each point.
  for k in 0..2:
    columns[k] = newSeq[int32](width)
    rows[k] = newSeq[int32](width * height)
  for y in 1..height - 2:
    for x in 1..width - 2:
      let
        i = y * width + x
        slope_x = int32(grey.cells[i+1]) - int32(grey.cells[i-1])
        slope_y = int32(grey.cells[i+width]) - int32(grey.cells[i-width])
      rows[0][i] = slope_x * slope_x
      rows[1][i] = slope_x * slope_y
      rows[2][i] = slope_y * slope_y

  # Slide block down picture, then along its row.
  for y in 0..<height:
    for k in 0..2:
      for x in 0..<width:
        if y + BLOCK < height: columns[k][x] += rows[k][(y+BLOCK)*width+x]
        if y - BLOCK - 1 >= 0: columns[k][x] -= rows[k][(y-BLOCK-1)*width+x]
    if y < BLOCK or y >= height - BLOCK: continue
    var sums: array[3, int32]
    for x in 0..<width:
      for k in 0..2:
        if x + BLOCK < width: sums[k] += columns[k][x+BLOCK]
        if x == 0:
          for ahead in 0..<BLOCK: sums[k] += columns[k][ahead]
        elif x - BLOCK - 1 >= 0: sums[k] -= columns[k][x-BLOCK-1]
      if x < BLOCK or x >= width - BLOCK: continue
      let
        (a, b, c) = (float32(sums[0]), float32(sums[1]), float32(sums[2]))
        half = 0.5'f32 * (a - c)
      result[y*width+x] = 0.5'f32 * (a + c) - sqrt(half * half + b * b)


func corners*(grey: Grey; taken: openArray[Spot]; count: int; apart: float32): seq[Spot] =
  ## Find up to so many spots that differ from all round them, strongest first.
  ##   Each stands so many points or more from others, and from those that are taken.
  let (width, height) = (grey.width, grey.height)
  if count <= 0: return
  var
    strengths = grey.strengths
    strongest = 0'f32
  for strength in strengths: strongest = max(strongest, strength)
  if strongest <= 0'f32: return

  # List points that are stronger than each one beside them.
  var peaks: seq[tuple[strength: float32, at: int]]
  for y in BLOCK..<height - BLOCK:
    for x in BLOCK..<width - BLOCK:
      let
        at = y * width + x
        strength = strengths[at]
      if strength < SHARE_LEAST * strongest: continue
      if strength >= strengths[at-1] and strength > strengths[at+1] and
          strength >= strengths[at-width] and strength > strengths[at+width] and
          strength >= strengths[at-width-1] and strength > strengths[at+width+1] and
          strength >= strengths[at-width+1] and strength > strengths[at+width-1]:
        peaks.add (strength, at)
  peaks.sort func (a, b: tuple[strength: float32, at: int]): int =
    if a.strength != b.strength: cmp(b.strength, a.strength) else: cmp(a.at, b.at)

  # Take each one that has room, by cells as wide as spots must stand apart.
  let columns = int(float32(width) / apart) + 1
  var cells = newSeq[seq[Spot]](columns * (int(float32(height) / apart) + 1))
  template cell(spot: Spot): int =
    ## Name cell that spot stands in.
    clamp(int(spot.y / apart), 0, cells.len div columns - 1) * columns +
      clamp(int(spot.x / apart), 0, columns - 1)
  for spot in taken: cells[cell(spot)].add spot
  for peak in peaks:
    if result.len == count: break
    let
      spot = Spot(x: float32(peak.at mod width), y: float32(peak.at div width))
      at = cell(spot)
    var has_room = true
    for down in -1..1:
      for across in -1..1:
        let beside = at + down * columns + across
        if beside notin 0..<cells.len: continue
        for other in cells[beside]:
          if norm(other - spot) < apart: has_room = false
    if not has_room: continue
    cells[at].add spot
    result.add spot



#[ Spots Found Again ]#

func slid(source, target: Grey; at, guess: Spot; step, still: float32): Option[Spot] =
  ## Slide patch of one picture over other until it differs least, from guess on.
  ##   Point of other picture is as wide as `step` points of this one.
  ##   Patches are evened out first, so picture that is brighter or paler is no other picture.
  ##   None where patch holds no corner, or where it slides out of picture or never rests.
  var
    wide: PatchWide
    beside, shades, slopes_x, slopes_y: Patch
    (xx, xy, yy) = (0'f32, 0'f32, 0'f32)
  wide.read source, at, step
  for down in 0..<SIDE:
    for across in 0..<SIDE:
      let (i, k) = (down * SIDE + across, (down + 1) * SIDE_WIDE + across + 1)
      shades[i] = wide[k]
      slopes_x[i] = 0.5'f32 * (wide[k+1] - wide[k-1])
      slopes_y[i] = 0.5'f32 * (wide[k+SIDE_WIDE] - wide[k-SIDE_WIDE])
  let differs = shades.evened
  for i in 0..<CELLS_PATCH:
    xx += slopes_x[i] * slopes_x[i]
    xy += slopes_x[i] * slopes_y[i]
    yy += slopes_y[i] * slopes_y[i]
  let
    half = 0.5'f32 * (xx - yy)
    whole = xx * yy - xy * xy
  if 0.5'f32 * (xx + yy) - sqrt(half * half + xy * xy) < FIRM_LEAST * float32(CELLS_PATCH): return

  # Slide by what shades that differ ask for, until patch rests.
  var spot = guess
  for _ in 1..STEPS_MOST:
    if not target.isWithin(spot, 1'f32): return
    beside.read target, spot
    let differs_there = beside.evened
    if differs_there < 1'f32: return  # One shade all over holds nothing.
    let share = differs / differs_there
    var (x, y) = (0'f32, 0'f32)
    for i in 0..<CELLS_PATCH:
      let miss = share * beside[i] - shades[i]
      x += miss * slopes_x[i]
      y += miss * slopes_y[i]
    let slide = Spot(x: (xy * y - yy * x) / whole, y: (xy * x - xx * y) / whole)
    spot = spot + slide
    if norm(slide) < still: return some(spot)
  if target.isWithin(spot, 1'f32): some(spot) else: none(Spot)


func pair(size: int; ratio: float32): tuple[source: int, step: float32] =
  ## Choose size of source that draws mark most like target does at this size, and what is left.
  ##   Step within `STEP_SAME` of one is one: focus alone stretches picture that much.
  let
    halvings = int(round(log2(ratio)))
    step = ratio / pow(2'f32, float32(halvings))
  (size + halvings, (if abs(step - 1'f32) < STEP_SAME: 1'f32 else: step))


func slid(source, target: Halvings; at, guess: Spot; ratio, still: float32): Option[Spot] =
  ## Slide patch through each size that both have, coarse one first.
  ##   Coarse picture may hold no corner there, and then says nothing.
  var spot = guess
  for size in countdown(target.high, 0):
    let (from_size, step) = pair(size, ratio)
    if from_size notin 0..source.high: continue
    let
      share = 1'f32 / float32(1 shl size)
      found = source[from_size].slid(
        target[size], at * (1'f32 / float32(1 shl from_size)), spot * share, step,
        if size == 0: still else: STEP_ROUGH)
    result = none(Spot)  # Finest size alone says where spot is.
    if found.isSome:
      spot = found.get * float32(1 shl size)
      result = some(spot)


func followed*(source, target: Halvings; at, guess: Spot; ratio = 1'f32): Option[Spot] =
  ## Find spot of one picture in other, near guess; none where it does not come home from there.
  ##   `ratio` says how many times larger source draws things, as zoom or longer lens does.
  let there = source.slid(target, at, guess, ratio, STEP_LEAST)
  if there.isNone: return
  let home = target.slid(source, there.get, at, 1'f32 / ratio, STEP_ROUGH)
  if home.isSome and norm(home.get - at) < HOME_MOST * max(ratio, 1'f32): there else: none(Spot)


func likeness*(a, b: Halvings; at_a, at_b: Spot; ratio = 1'f32): float32 =
  ## Say how alike two spots look, from -1 to 1, however bright each picture is.
  ##   `ratio` says how many times larger first picture draws things.
  ##   Spot that is all one shade is like nothing, so it gives nought.
  var size = 0
  while pair(size, ratio).source < 0: inc size
  let (from_size, step) = pair(size, ratio)
  if from_size > a.high or size > b.high: return
  var one, other: Patch
  one.read a[from_size], at_a * (1'f32 / float32(1 shl from_size)), step
  other.read b[size], at_b * (1'f32 / float32(1 shl size))
  let whole = one.evened * other.evened
  if whole <= 1e-3'f32: return
  for i in 0..<CELLS_PATCH: result += one[i] * other[i] / whole
