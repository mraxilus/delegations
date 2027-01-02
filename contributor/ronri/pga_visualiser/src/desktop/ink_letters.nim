## Draw letter as Chromium does, so window and page set same text in same pixels.
##
##   |----------|---------------------------------------------------------------------------------|
##   | Rule     | What Skia does                                                                  |
##   |----------|---------------------------------------------------------------------------------|
##   | Place    | Letter stands at quarter of pixel along its line, and at whole one across it    |
##   | Outline  | Points go to 1/64 of pixel, as FreeType keeps them                              |
##   | Contrast | Coverage goes through table for luminance of ink, which thickens light ink      |
##   | Halo     | Line around letter is as wide on each side of outline, with round corners       |
##   | Shadow   | Letter is spread by bell curve, and goes through no table                       |
##   |----------|---------------------------------------------------------------------------------|
##
## Work happens once for each letter, size, quarter and luminance: `gui_shim.cpp` keeps result in
##   atlas of Dear ImGui, and calls `inkLetter` where it holds none.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}
when not defined(release): {.localPassC: "-O2".}  # Debug build inks each frame too; see `ink.nim`.
{.used.}  # Shim alone calls what this exports, and Nim sees no use of it.

import std/[bitops, math, strformat]

import ./ink



#[ Configuration ]#

const
  QUARTERS* = 4  ## Count places along one pixel that letter can stand at.
  LEVELS* = 8  ## Count luminances of ink that contrast tells apart.
  GAMMA = 1.2  ## Set exponent that Chromium builds Skia with on Linux.
  CONTRAST = 0.2  ## Set how much dark ink thickens, likewise.
  POINTS = 64.0  ## Count parts of pixel that point of outline is kept in.



#[ Types ]#

type
  Kind* {.pure, size: sizeof(uint8).} = enum  ## Define what one step of outline draws.
    ##   Ordinals are those of `stb_truetype`, whose outline this reads.
    None, Move, Line, Quadratic, Cubic,

  Step* {.bycopy.} = object  ## Define one step of outline, laid out as `stbtt_vertex` is.
    x*, y*: int16  # End of step, in units of font face, with height upward.
    x_first*, y_first*: int16  # First point that bends curve.
    x_last*, y_last*: int16  # Second one, of cubic alone.
    kind*: Kind
    padding: uint8

  Manner* {.pure, size: sizeof(cint).} = enum  ## Define what is drawn of letter.
    ##   Ordinal is what `gui_shim.cpp` passes.
    Letter,  ## Fill outline.
    Halo,  ## Draw line around outline.
    Shadow,  ## Fill outline, and spread it.

  Placing* = object  ## Define where outline stands in area, and how large it is.
    scale*: float  ## Set size of one unit of font face in pixels.
    quarter*: int  ## Set quarter of pixel along line that origin stands at.
    is_turned*: bool
      ## Tell whether letter points down where it pointed right, as mark of open section does.
      ##   It stands at quarter down its line instead, and at whole pixel across.
    left*, top*: float  ## Set first pixel of area from origin.

static:
  doAssert sizeof(Step) == 14, &"Step must be laid out as `stbtt_vertex`; got `{sizeof(Step)}`."



#[ Contrast ]#

func luminance*(red, green, blue: float): int =
  ## Find luminance of ink in 0 .. 255, as light rather than as number adds up.
  let light = 0.2126 * pow(red, GAMMA) + 0.7152 * pow(green, GAMMA) + 0.0722 * pow(blue, GAMMA)
  int(round(255 * pow(light, 1 / GAMMA)))


func constructCoverageInked(): array[LEVELS, array[256, uint8]] {.compileTime.} =
  ## Construct table of coverage that Skia blends with, by luminance of ink and coverage.
  ##   Ground is guessed as opposite of ink, since text does not know what it stands on.
  for level in 0..<LEVELS:
    # Repeat three bits of level through eight, so first is black and last is white.
    let
      ink = float((level shl 5) or (level shl 2) or (level shr 1)) / 255
      ground = 1 - ink
      (light_ink, light_ground) = (pow(ink, GAMMA), pow(ground, GAMMA))
      contrast = CONTRAST * light_ground
    for coverage in 0..255:
      let
        share = float(coverage) / 255
        thick = share + (1 - share) * contrast * share
        light = light_ink * thick + light_ground * (1 - thick)
        blended = (pow(light, 1 / GAMMA) - ground) / (ink - ground)
      result[level][coverage] = uint8(round(255 * clamp(blended, 0, 1)))


const LUT_COVERAGE_INKED_BY_LEVEL = constructCoverageInked()
  ## Look up coverage that ink of each luminance blends with.



#[ Outlines ]#

func toPoints(placing: Placing, units: int16): int =
  ## Round place in units of font face to parts of pixel, half away from zero.
  int(round(float(units) * placing.scale * POINTS))


func toPlace(placing: Placing; x, y: int): Place =
  ## Place point from its parts of pixel, turned where asked.
  let
    (across, down) = if placing.is_turned: (y, x) else: (x, -y)
    phase = placing.quarter / QUARTERS
  Place(
    x: across / int(POINTS) - placing.left + (if placing.is_turned: 0.0 else: phase),
    y: down / int(POINTS) - placing.top + (if placing.is_turned: phase else: 0.0),
  )


iterator pieces(
  placing: Placing, steps: openArray[Step]
): tuple[kind: Kind, points: array[4, Place]] =
  ## Yield each step of outline with its start, points that bend it, and its end.
  var at = Place()
  for i, step in steps:
    var until = placing.toPlace(placing.toPoints(step.x), placing.toPoints(step.y))
    # Point that font face leaves out stands midway between rounded neighbours, not rounded itself.
    if step.kind == Quadratic and i + 1 < steps.len and steps[i+1].kind == Quadratic:
      let after = steps[i+1]
      if step.x == ashr(int(step.x_first) + int(after.x_first), 1) and
          step.y == ashr(int(step.y_first) + int(after.y_first), 1):
        until = placing.toPlace(
          (placing.toPoints(step.x_first) + placing.toPoints(after.x_first)) div 2,
          (placing.toPoints(step.y_first) + placing.toPoints(after.y_first)) div 2,
        )
    let
      first = placing.toPlace(placing.toPoints(step.x_first), placing.toPoints(step.y_first))
      last = placing.toPlace(placing.toPoints(step.x_last), placing.toPoints(step.y_last))
    yield (step.kind, [at, first, last, until])
    at = until


func isRectangle(steps: openArray[Step]): bool =
  ## Tell whether outline is one rectangle alone, as those of `-`, `_` and `|` are.
  var
    sides = 0
    is_level_before = false
  for i, step in steps:
    if step.kind == Move and i == 0: continue
    if step.kind != Line: return false
    let (across, up) = (step.x != steps[i-1].x, step.y != steps[i-1].y)
    if not across and not up: continue
    if (across and up) or (sides > 0 and across == is_level_before): return false
    (is_level_before, sides) = (across, sides + 1)
  sides == 4


proc fill*(area: var Area, placing: Placing, steps: openArray[Step]) =
  ## Fill area with share of each pixel inside outline.
  if steps.isRectangle:
    var corners: array[2, Place]
    for i, rank in [0, 2]:  # Two corners that face each other.
      let corner = steps[rank]
      corners[i] = placing.toPlace(placing.toPoints(corner.x), placing.toPoints(corner.y))
    area.addRectangle(corners[0], corners[1])
    area.settle
    return
  for kind, points in placing.pieces(steps):
    case kind
    of None, Move: discard
    of Line: area.addLine(points[0], points[3])
    of Quadratic: area.addQuadraticTurning(points[0], points[1], points[3])
    of Cubic: area.addCubicTurning(points[0], points[1], points[2], points[3])
  area.settle


const (ACROSS, DOWN) = (8, 4)  ## Count samples of one pixel each way, for halo.

var SAMPLES: array[SIDE_AREA_MAX * SIDE_AREA_MAX, uint32]
  ## Hold which samples of each pixel halo covers, one for each bit; too many for stack.

proc mark(width, height: int; a, b: Place; reach: float) =
  ## Mark each sample that stands within reach of straight step.
  let
    (along_x, along_y) = (b.x - a.x, b.y - a.y)
    squared = along_x * along_x + along_y * along_y
    (left, right) = (min(a.x, b.x) - reach, max(a.x, b.x) + reach)
    (top, foot) = (min(a.y, b.y) - reach, max(a.y, b.y) + reach)
    (first_row, last_row) = (int(floor(top * float(DOWN))), int(foot * float(DOWN)))
    (first_column, last_column) = (int(floor(left * float(ACROSS))), int(right * float(ACROSS)))
  for row in max(0, first_row)..min(height * DOWN - 1, last_row):
    for column in max(0, first_column)..min(width * ACROSS - 1, last_column):
      let
        (x, y) = ((float(column) + 0.5) / float(ACROSS), (float(row) + 0.5) / float(DOWN))
        t =
          if squared == 0: 0.0
          else: clamp(((x - a.x) * along_x + (y - a.y) * along_y) / squared, 0, 1)
        (off_x, off_y) = (x - a.x - t * along_x, y - a.y - t * along_y)
      if off_x * off_x + off_y * off_y > reach * reach: continue
      let pixel = row div DOWN * width + column div ACROSS
      SAMPLES[pixel] = SAMPLES[pixel] or (1'u32 shl (row mod DOWN * ACROSS + column mod ACROSS))


proc surround*(area: var Area, placing: Placing, steps: openArray[Step], reach: float) =
  ## Fill area with share of each pixel that stands within `reach` of outline.
  ##   Share is counted over samples of each pixel, since rings around neighbouring steps overlap
  ##     and areas of them would add up twice.
  const steps_curve = 4
  for i in 0..<area.width * area.height: SAMPLES[i] = 0
  for kind, points in placing.pieces(steps):
    if kind in {None, Move}: continue
    var before = points[0]
    for i in 1..steps_curve:
      let
        t = i / steps_curve
        u = 1 - t
        weights = case kind
          of Quadratic: [u * u, 2 * u * t, 0.0, t * t]
          of Cubic: [u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t]
          else: [u, 0.0, 0.0, t]
      var after = Place()
      for j, weight in weights:
        after.x += weight * points[j].x
        after.y += weight * points[j].y
      mark(area.width, area.height, before, after, reach)
      before = after
  for row in 0..<area.height:
    for column in 0..<area.width:
      let count = countSetBits(SAMPLES[row * area.width + column])
      area.share(column, row, count / (ACROSS * DOWN))


func inked*(area: Area; level, column, row: int): uint8 =
  ## Read coverage that ink of luminance `level` blends one pixel with.
  LUT_COVERAGE_INKED_BY_LEVEL[level][area.coverage(column, row)]



#[ Entries of Shim ]#

var AREA_LETTER: Area
  ## Hold letter being inked: shim inks one at once, and hundred kilobytes are too many for stack.

proc inkLetter(
  steps: ptr UncheckedArray[Step];
  count: cint;
  scale: cfloat;
  quarter: cint;
  is_turned: bool;
  level: cint;
  manner: Manner;
  reach: cfloat;
  left, top, width, height: cint;
  pixels: ptr UncheckedArray[uint8];
) {.cdecl, exportc: "inkLetter".} =
  ## Write coverage of letter to `pixels`, in rows from top, for atlas that shim keeps.
  ##   `reach` is how far halo goes beyond outline, or half of blur of shadow.
  let placing = Placing(
    scale: float(scale), quarter: int(quarter), is_turned: is_turned, left: float(left),
    top: float(top),
  )
  AREA_LETTER.clear(int(width), int(height))
  template outline: untyped = toOpenArray(steps, 0, count - 1)
  case manner
  of Manner.Letter: AREA_LETTER.fill(placing, outline)
  of Manner.Halo: AREA_LETTER.surround(placing, outline, float(reach))
  of Manner.Shadow:
    AREA_LETTER.fill(placing, outline)
    AREA_LETTER.blur(float(reach))
  for row in 0..<int(height):
    for column in 0..<int(width):
      pixels[row * int(width) + column] =
        if manner == Manner.Shadow: AREA_LETTER.coverage(column, row)
        else: AREA_LETTER.inked(int(level), column, row)


proc sideAreaMax(): cint {.cdecl, exportc: "sideAreaMax".} = cint(SIDE_AREA_MAX)
  ## Tell shim how large letter can be; larger one is Dear ImGui's own.


proc levelInk(red, green, blue: cfloat): cint {.cdecl, exportc: "levelInk".} =
  ## Find which table of contrast ink of this colour takes.
  cint(luminance(float(red), float(green), float(blue)) * LEVELS div 256)
