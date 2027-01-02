## Draw letter as Chromium draws it on Linux, so window sets text in pixels of page.
##   |----------|---------------------------------------------------------------------------------|
##   | Rule     | What browser does                                                               |
##   |----------|---------------------------------------------------------------------------------|
##   | Place    | Letter stands at quarter of pixel along its line, and at whole one across it    |
##   | Outline  | Points go to 1/64 of pixel, as FreeType keeps them                              |
##   | Bar      | Outline that is one rectangle keeps its heights, which others round to quarter  |
##   | Contrast | Coverage goes through table for luminance of ink, which thickens light ink      |
##   | Halo     | Line around letter is as wide on each side of outline, with round corners       |
##   | Shadow   | Letter is spread as shadow of box is, and goes through no table                 |
##   | Turn     | Turn goes to 1/1024 and size to 1/64 of pixel, and then points turn as they are |
##   |----------|---------------------------------------------------------------------------------|
##
##   Outline comes from `glyphs.nim`, or from `stb_truetype`, whose `stbtt_vertex` has same form.
##     Dear ImGui brings that one. It tells no point that font face states midway from one that it
##         leaves out, and adds parts of letter before it rounds them, so some pixels part there.
##   Program inks letter once for each size, quarter and level, and keeps pixels for next time.
##
##   Browser on Windows or macOS has its system draw letters, so window and page can part there.
##   Page draws its own, so each routine here fails its build there, and names what does it.

{.experimental: "strictFuncs".}

when not defined(js):
  import std/math

  import ./[outlines, strokes]

  {.localPassC: FLAGS_INK.}

import ./areas

export areas.Area, areas.Patch, areas.Place, areas.PLACE_MOST



#[ Types ]#

const  #  Fix forms that letter is kept in; program that keeps them counts so many.
  QUARTERS* = 4  ## Count places along one pixel that letter can stand at.
  LEVELS* = 8  ## Count luminances of ink that contrast tells apart.

type  #  Define letter, and where it stands.
  Quarter* = range[0..QUARTERS-1]  ## Define quarter of pixel along line that letter stands at.

  Level* = range[0..LEVELS-1]  ## Define luminance of ink, from black to white.

  KindStep* {.pure, size: sizeof(uint8).} = enum  ## Define what one step of outline draws.
    ##   Ordinals of first five are those of `stb_truetype`, which knows no other.
    None, Move, Line,
    Quadratic,  ## Mark curve whose end font face can have left out, as midway to next one.
    Cubic,
    QuadraticStated,  ## Mark curve whose end font face states, also where it is midway.
    Part,
      ## Mark what follows as part of letter that stands further on by `x` and `y`.
      ##   Parts right after each other add up, and one after any other step begins anew.

  StepOutline* {.bycopy.} = object  ## Define step of outline, laid out as `stbtt_vertex` is.
    x*, y*: int16  ## Set end of step, in units of font face, with height upward.
    x_first*, y_first*: int16  ## Set first point that bends curve.
    x_last*, y_last*: int16  ## Set second one, of cubic alone.
    kind*: KindStep
    padding: uint8

  Placing* = object  ## Define where outline stands, and how large it is.
    scale*: float  ## Set size of one unit of font face in pixels.
    quarter*: Quarter
    is_turned*: bool
      ## Tell whether letter points down where it pointed right, as mark of open section does.
      ##   Quarter then moves it down.
    quarter_down*: Quarter  ## Move letter down too, which one turned any other way takes.
    is_free: bool  ## Tell whether `toPlacing` turned it, whose `turn` counts then.
    turn: tuple[across, down: float32]  ## Hold where its line goes for each pixel.

static:
  doAssert sizeof(StepOutline) == 14,
    "Step must be laid out as `stbtt_vertex`; got `" & $sizeof(StepOutline) & "` bytes."


when not defined(js):
  #[ Contrast ]#

  const  #  Fix contrast that Chromium builds Skia with on Linux.
    GAMMA = 76 / 64  ## Set gamma of screen: 1.2, as Skia cuts it down to parts of 1/64.
    CONTRAST = 0.2  ## Set how much black ink thickens; white ink does not.

  func toInk(level: Level): int = (level shl 5) or (level shl 2) or (level shr 1)
    ## Repeat three bits of level through eight, so first is black and last is white.


  func levelInk*(red, green, blue: float): Level =
    ## Find level of ink from its colour, whose lights stand in 0 .. 1.
    ##   Browser keeps three bits of each light before it weighs them, and three of their sum.

    func cut(light: float): int = Level(int(round(light * 255)).clamp(0, 255) shr 5).toInk
      ## Cut light down to three bits.

    Level((54 * cut(red) + 183 * cut(green) + 19 * cut(blue)) shr 13)


  func constructCoveragesInked(): array[Level, array[256, uint8]] {.compileTime.} =
    ## Construct table of coverage that ink is blended with, by its level and its coverage.
    ##   Ground is guessed as opposite of ink, since text does not know what it stands on.
    for level, coverages in result.mpairs:
      let
        ink = float(level.toInk) / 255
        ground = 1 - ink
        (light_ink, light_ground) = (pow(ink, GAMMA), pow(ground, GAMMA))
        contrast = CONTRAST * light_ground
      for coverage, inked in coverages.mpairs:
        let
          share = float(coverage) / 255
          thick = share + (1 - share) * contrast * share
          light = light_ink * thick + light_ground * (1 - thick)
          blended = (pow(light, 1 / GAMMA) - ground) / (ink - ground)
        inked = uint8(round(255 * clamp(blended, 0, 1)))

  const LUT_COVERAGE_INKED_BY_LEVEL = constructCoveragesInked()
    ## Look up coverage that ink of each level is blended with.



  #[ Turns ]#

  const SHARES_TURN = 1024.0
    ## Count parts that browser rounds turn to, before it draws any letter by it.


  func sinesTurn*(degrees: float): tuple[cosine, sine: float] =
    ## Find cosine and sine of turn; those of quarter turns are exact, as browser has them.
    let
      quarters = round(degrees / 90)
      rest = degToRad(degrees - 90 * quarters)
      (cosine, sine) = (cos(rest), sin(rest))
    case int(floorMod(quarters, 4.0))
    of 0: (cosine, sine)
    of 1: (-sine, cosine)
    of 2: (-cosine, -sine)
    else: (sine, -cosine)

  func relaxed*(share: float): float32 = floor(float32(share) * SHARES_TURN + 0.5) / SHARES_TURN
    ## Round cosine or sine as browser does for shape of letter (`sk_relax`); place keeps it whole.

  func cut(size: float): float = floor(size * 64) / 64
    ## Cut size of letters to 1/64 of pixel, as browser does before it asks for outline.


  func toPlacing*(size: float, units: int, turn: tuple[cosine, sine: float]): Placing =
    ## Place letter of this size from font face of so many units, turned clockwise.
    ##   Rounded turn stretches letter, so browser takes that out of it again, as size that it cuts
    ##       to 1/64 of pixel (`computeMatrices`). Each step stands in 32 bits, as there.
    let
      (cosine, sine) = (turn.cosine.relaxed, turn.sine.relaxed)
      (across, down) = (cosine * float32(size), sine * float32(size))  # Where line goes.

    # Leave upright letter as it is, since browser does no math there.
    if sine == 0 and cosine > 0: return Placing(
      scale: size.cut / float(units),
      is_free: true,
      turn: (1'f32, 0'f32)
    )

    # Turn line back to level, and read how long it is.
    var back: tuple[cosine, sine: float32]
    if down == 0: back = (float32(across.sgn), 0'f32)
    elif across == 0: back = (0'f32, -float32(down.sgn))
    elif abs(down) > abs(across):
      let share = across / down
      back.sine = -1 / (sqrt(1 + share * share) * float32(down.sgn))
      back.cosine = -back.sine * share
    else:
      let share = down / across
      back.cosine = 1 / (sqrt(1 + share * share) * float32(across.sgn))
      back.sine = -back.cosine * share
    let
      # Browser adds both products in 64 bits.
      size_turned = float32(abs(
        float(back.cosine) * float(across) - float(back.sine) * float(down)
      ))
      part = 1 / size_turned
    Placing(
      scale: float(size_turned).cut / float(units),
      is_free: true,
      turn: (across * part, down * part),
    )



  #[ Outlines ]#

  const  #  Fix parts that FreeType counts in, by which browser reads font faces on Linux.
    POINTS = 64  ## Count parts of pixel that point of outline is kept in.
    SHARES = 65_536  ## Count parts of such part that size of one unit is kept in.

  func share(placing: Placing): int64 = int64(round(placing.scale * POINTS * SHARES))
    ## Round size of one unit of font face, before any point is.
    ##   So 602 units of 1,000 at 18 pixels are 693.4997 parts. Else they are 693.504, and go up.


  func toPoints(placing: Placing; share: int64; x, y: int16): tuple[x, y: int] =
    ## Round place in units of font face to parts of pixel, half away from zero.
    ##   `share` is that of placing, which letter asks for once.

    template rounded(units: int16): int =
      ## Round one number.
      let place = float(units) * placing.scale
      doAssert abs(place) <= PLACE_MOST,
        "Letter must stand within `" & $PLACE_MOST & "` pixels; got place `" & $place & "`."
      let parts = int((abs(int64(units)) * share + SHARES div 2) div SHARES)
      if units < 0: -parts else: parts

    (rounded(x), rounded(y))


  func toPlace(placing: Placing, at: tuple[x, y: int]): Point =
    ## Place point from its parts of pixel, turned where asked; both fit `float32` exactly.
    let phase = placing.quarter / QUARTERS
    if placing.is_free:
      # Browser turns point once it is rounded, and rounds it no more.
      let
        (x, y) = (float32(at.x / POINTS), float32(-at.y / POINTS))
        (across, down) = placing.turn
      return Point(
        x: x * across - y * down + float32(phase),
        y: x * down + y * across + float32(placing.quarter_down / QUARTERS),
      )
    if placing.is_turned: Point(x: float32(at.y / POINTS), y: float32(at.x / POINTS + phase))
    else: Point(x: float32(at.x / POINTS + phase), y: float32(-at.y / POINTS))


  func addLetter(outline: var Outline, steps: openArray[StepOutline], placing: Placing) =
    ## Add outline of letter in pixels, less each step that goes nowhere.
    ##   Browser leaves those out, and straight way back to start of part, which closes it.
    ##     Count of points matters: walk looks for no crossing in outline of many.
    type At = tuple[x, y: int]  #  Define point in 1/64 of pixel.
    const quadratics = {KindStep.Quadratic, KindStep.QuadraticStated}
    let share = placing.share
    var
      begun: StepOutline
      start, now, origin: At
      is_begun = false

    template placed(across, up: int16): At =
      ## Round point, and then move it with its part, whose place is rounded by itself.
      let at = placing.toPoints(share, across, up)
      (at.x + origin.x, at.y + origin.y)

    # Walk steps, each from end of one before it, and let parts of letter move those after them.
    for i, step in steps:
      if step.kind == KindStep.None: continue
      if step.kind == KindStep.Part:
        if i == 0 or steps[i-1].kind != KindStep.Part: origin = (0, 0)
        origin = placed(step.x, step.y)
        continue
      var until = placed(step.x, step.y)
      if step.kind == KindStep.Move:
        (begun, start, now, is_begun) = (step, until, until, false)
        continue
      let is_last = i == steps.high or steps[i+1].kind in {KindStep.Move, KindStep.Part}
      if step.kind == KindStep.Line and is_last and (step.x, step.y) == (begun.x, begun.y):
        continue

      # Point that font face leaves out is midway between rounded neighbours, cut toward zero.
      #   `stbtt_vertex` tells it from stated one by its place alone.
      if step.kind == KindStep.Quadratic and i < steps.high and
          steps[i+1].kind in quadratics:
        let after = steps[i+1]
        if step.x == ashr(int(step.x_first) + int(after.x_first), 1) and
            step.y == ashr(int(step.y_first) + int(after.y_first), 1):
          let (a, b) = (
            placed(step.x_first, step.y_first),
            placed(after.x_first, after.y_first),
          )
          until = ((a.x + b.x) div 2, (a.y + b.y) div 2)

      # Add step where it goes anywhere, and start of its part before first one.
      let
        first: At =
          if step.kind == KindStep.Line: now else: placed(step.x_first, step.y_first)
        last: At =
          if step.kind == KindStep.Cubic: placed(step.x_last, step.y_last) else: now
      if until == now and first == now and last == now: continue
      if not is_begun: outline.moveTo(placing.toPlace(start))
      (now, is_begun) = (until, true)
      let finish = placing.toPlace(until)
      case step.kind
      of KindStep.None, KindStep.Move, KindStep.Part: discard
      of KindStep.Line: outline.lineTo(finish)
      of KindStep.Quadratic, KindStep.QuadraticStated: outline.quadraticTo(
        placing.toPlace(first),
        finish
      )
      of KindStep.Cubic: outline.cubicTo(placing.toPlace(first), placing.toPlace(last), finish)



  #[ Ink ]#

  proc inkLetter*(
    area: var Area,
    patch: Patch,
    outline: openArray[StepOutline],
    placing: Placing,
    level: Level,
    pixels: var openArray[uint8],
  ) =
    ## Write coverage that ink of level blends each pixel of patch with, in rows from top.
    ##   Outline is whole letter: each part starts with `Move`, and ends where it started.
    area.beginLetter(patch, pixels.len)
    area.outline.addLetter(outline, placing)
    area.fill
    area.write(LUT_COVERAGE_INKED_BY_LEVEL[level], pixels)


  proc inkHalo*(
    area: var Area,
    patch: Patch,
    outline: openArray[StepOutline],
    placing: Placing,
    reach: float,
    level: Level,
    pixels: var openArray[uint8],
  ) =
    ## Write coverage of all that stands within `reach` pixels of outline, on both sides of it.
    ##   Corner is round, as `stroke-linejoin: round` has it, under stroke twice as wide.
    doAssert reach > 0 and reach <= PLACE_MOST,
      "Halo must reach some way, and `" & $PLACE_MOST & "` pixels at most; got `" & $reach & "`."
    area.beginLetter(patch, pixels.len)
    area.source.addLetter(outline, placing)
    area.draw(is_closed = true, thickness = 2 * reach, miter = 1, Joint.Round)
    area.fill
    area.write(LUT_COVERAGE_INKED_BY_LEVEL[level], pixels)


  func inkShadow*(
    area: var Area,
    patch: Patch,
    outline: openArray[StepOutline],
    placing: Placing,
    sigma: float,
    pixels: var openArray[uint8],
  ) =
    ## Write shadow of letter, whose blur in style sheet is twice `sigma`.
    checkSoftness(sigma)
    area.beginLetter(patch, pixels.len, as_shadow = true)
    area.outline.addLetter(outline, placing)
    area.inkSoft(sigma, pixels)

else:
  const REFUSAL =
    "Page draws its own letters; write them into element, or on canvas: `context.fillText()`."
    ## Name what draws letters on page.

  func levelInk*(red, green, blue: float): Level {.error: REFUSAL.}
    ## Refuse on page.

  proc inkLetter*(
    area: var Area,
    patch: Patch,
    outline: openArray[StepOutline],
    placing: Placing,
    level: Level,
    pixels: var openArray[uint8],
  ) {.error: REFUSAL.}
    ## Refuse on page.

  proc inkHalo*(
    area: var Area,
    patch: Patch,
    outline: openArray[StepOutline],
    placing: Placing,
    reach: float,
    level: Level,
    pixels: var openArray[uint8],
  ) {.error: REFUSAL.}
    ## Refuse on page.

  proc inkShadow*(
    area: var Area,
    patch: Patch,
    outline: openArray[StepOutline],
    placing: Placing,
    sigma: float,
    pixels: var openArray[uint8],
  ) {.error: REFUSAL.}
    ## Refuse on page.
