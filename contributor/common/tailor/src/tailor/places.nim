## Name every place of surface by digits, so that text, voice and keys give place as pointer does.
##   Surface is nine rows of nine cells, and place is its row and then its column: `45`.
##     Each further pair splits that cell again, so `4527` stands inside `45`.
##     So short name is broad place, and longer one is exact, as topic and topic inside it.
##   Nine is odd, so middle of cell is middle of its middle cell: `45`, `4555` and `455555` are one.
##     So each place has one shortest name, and no name needs mark for how exact it is.
##   Digits hold no size of screen, so phone and wall keep same places.
##     Cost: cell takes shape of surface, so equal steps right and down can differ in length.
##   Three pairs give 729 steps each way, about one pixel of common window.
##     Cost: wide screen shows step of several pixels, and one more pair would lift that.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils]


type  #  Define places, and ways between them.
  Point* = object  ## Define place on surface, each way in units from 0 up to `UNITS`.
    x*, y*: int

  Direction* {.pure.} = enum  ## Define four ways that thing or focus goes.
    Left, Right, Up, Down


const  #  Bound places, and slack of stroke.
  SPLIT* = 9  ## Count cells that each pair of digits splits place into, each way.
  PAIRS* = 3  ## Count pairs of digits of exact place.
  UNITS* = 729  ## Count units each way, i.e. `SPLIT` to power of `PAIRS`.
  CELL* = UNITS div SPLIT  ## Hold units of one cell.
  FINE* = CELL div SPLIT  ## Hold units of one cell of cell.
  SLACK = 3.0  ## Bound units that place of stroke can lie off line that replaces it.

static:
  doAssert SPLIT mod 2 == 1, "Cell needs middle cell; got `" & $SPLIT & "`."
  doAssert SPLIT <= 9, "Digit names each cell; got `" & $SPLIT & "`."
  doAssert SPLIT * SPLIT * SPLIT == UNITS, "Units follow split; got `" & $UNITS & "`."


func initPoint*(x, y: int): Point =
  ## Build place, kept on surface.
  Point(x: max(0, min(UNITS - 1, x)), y: max(0, min(UNITS - 1, y)))


func toPoint*(digits: string): Option[Point] =
  ## Read digits as place; none where digit is zero, or where row lacks its column.
  if digits.len notin [2, 4, 6] or not digits.allIt(it in {'1'..'9'}): return

  # Go into one cell for each pair, and into middle one for each pair that name leaves out.
  var point = Point()
  for pair in 0..<PAIRS:
    let (row, column) =
      if pair * 2 < digits.len:
        (ord(digits[pair * 2]) - ord('1'), ord(digits[pair * 2 + 1]) - ord('1'))
      else: (SPLIT div 2, SPLIT div 2)
    point = Point(x: point.x * SPLIT + column, y: point.y * SPLIT + row)
  some(point)


func toDigits*(point: Point): string =
  ## Write place by its shortest name.

  # Write each pair, from broad cell to exact one.
  var unit = CELL
  for _ in 0..<PAIRS:
    result.add char(ord('1') + point.y div unit mod SPLIT)
    result.add char(ord('1') + point.x div unit mod SPLIT)
    unit = unit div SPLIT

  # Drop each last pair that names middle, since shorter name gives same place.
  while result.len > 2 and result[^2..^1] == "55": result.setLen result.len - 2


func toCell*(point: Point): Point = point.toDigits[0..1].toPoint.get
  ## Give middle of cell that place stands in.


func stepped*(point: Point, direction: Direction, units: int = CELL): Point =
  ## Go some units; place stays where step would leave surface.
  let (x, y) =
    case direction
    of Direction.Left: (point.x - units, point.y)
    of Direction.Right: (point.x + units, point.y)
    of Direction.Up: (point.x, point.y - units)
    of Direction.Down: (point.x, point.y + units)
  if x >= 0 and x < UNITS and y >= 0 and y < UNITS: Point(x: x, y: y) else: point


func gap*(point, a, b: Point): float =
  ## Measure square of distance from place to straight piece between two others.
  let
    (dx, dy) = (float(b.x - a.x), float(b.y - a.y))
    (px, py) = (float(point.x - a.x), float(point.y - a.y))
    square = dx * dx + dy * dy
    share = if square == 0: 0.0 else: max(0.0, min(1.0, (px * dx + py * dy) / square))
    (gap_x, gap_y) = (px - share * dx, py - share * dy)
  gap_x * gap_x + gap_y * gap_y


func simplified*(stroke: seq[Point]): seq[Point] =
  ## Leave out places of stroke that lie near straight line between ones that stay.
  ##   Method of Ramer, Douglas and Peucker; first and last place always stay.
  if stroke.len < 3: return stroke

  # Find place that lies furthest off straight line between both ends.
  var (at, most) = (0, 0.0)
  for i in 1..<stroke.high:
    let gap = stroke[i].gap(stroke[0], stroke[^1])
    if gap > most: (at, most) = (i, gap)
  if most <= SLACK * SLACK: return @[stroke[0], stroke[^1]]

  # Keep that place, and treat each half alone.
  result = stroke[0..at].simplified
  result.add stroke[at..^1].simplified[1..^1]
