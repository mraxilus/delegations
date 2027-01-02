## Give shapes and letters room to be inked in, and what they share: sides of lines, and softness.
##   `letters.nim` and `shapes.nim` ink through it, and `walks.nim` fills outline below it.
##     Umbrella gives `Area`, `Patch` and `Place` alone, so other names can change with any version.
##   Authority is source of Skia at milestone 159, as `walks.nim` says.
##   |----------------|-------------------------------|------------------------|
##   | Name here      | Name there                    | File there             |
##   |----------------|-------------------------------|------------------------|
##   | `inkHairRound` | `hairconic`, `hair_quad`      | `SkScan_Hairline.cpp`  |
##   | `runWide`      | `PlanGauss`                   | `SkMaskBlurFilter.cpp` |
##   | `runNarrow`    | `small_blur`, `SkGaussFilter` | same                   |
##   | `stretch`      | `draw_nine_clipped`           | `SkMaskFilterBase.cpp` |
##   |----------------|-------------------------------|------------------------|

{.experimental: "strictFuncs".}

when not defined(js):
  import std/[bitops, math]

  import ./[outlines, strokes, walks]

  {.localPassC: FLAGS_INK.}


const PLACE_MOST* = 32_767.0
  ## Bound places of shape, points of letter and thickness of line, in pixels, as Skia does.
  ##   Line around such shape stands within twice that, where `float32` still tells 1/256 of pixel.
  ##   Program cuts what goes further, e.g. line that passes behind its eye.

type  #  Define place, pixels that are inked at once, and room for it.
  Place* = object  ## Define point in pixels, with height downward.
    x*, y*: float

  Patch* = object  ## Define pixels that are inked at once: first one, and count each way.
    ##   Letter counts them from its origin, and shape from corner of window.
    left*, top*, width*, height*: int

  Area* = object  ## Define room that patch is inked in, which program keeps for next one.
    ##   Its lists grow to those of largest patch and shape, once.
    ##   Threads can ink at once, each with room of its own.
    when not defined(js):
      patch: Patch
      sheet: Sheet
      shift: Place  ## Hold how far shape is moved to one corner, in whole pixels.
      outline: Outline  ## Hold what is filled.
      source: Outline  ## Hold what line goes along.
      line: Line
      walk: Walk
      run, held: seq[int]  ## Hold pixels of one row or column, as blur leaves and finds them.


when not defined(js):
  #[ Pixels ]#

  func toPoint*(place, shift: Place): Point =
    ## Give place in numbers that browser keeps it in, moved as whole shape is.
    Point(x: float32(place.x + shift.x), y: float32(place.y + shift.y))


  func checkRoom(patch: Patch, count: int) =
    ## Stop program where patch holds none, or program has other room than for its pixels.
    doAssert patch.width > 0 and patch.height > 0,
      "Patch must hold pixels each way; got `" & $patch.width & "` by `" & $patch.height & "`."
    doAssert int64(patch.width) * int64(patch.height) == count,  # Product can leave 32 bits.
      "Patch of `" & $patch.width & "` by `" & $patch.height & "` must take as many pixels; got `" &
      $count & "`."
    doAssert abs(float(patch.left)) <= PLACE_MOST and abs(float(patch.top)) <= PLACE_MOST,
      "Patch must stand within `" & $PLACE_MOST & "` pixels; got `" & $patch.left & "`, `" &
      $patch.top & "`."


  func checkPlaces*(places: openArray[Place]) =
    ## Stop program where place is further than shape can stand, or is no number.
    for place in places:
      doAssert abs(place.x) <= PLACE_MOST and abs(place.y) <= PLACE_MOST,
        "Shape must stand within `" & $PLACE_MOST & "` pixels; got place `" & $place.x & "`, `" &
        $place.y & "`."


  func checkLine*(thickness, miter: float) =
    ## Refuse line that no number here holds.
    doAssert thickness > 0 and thickness <= PLACE_MOST,
      "Line must have thickness, and `" & $PLACE_MOST & "` pixels at most; got `" & $thickness &
      "`."
    doAssert thickness * miter <= 2 * PLACE_MOST,
      "Joint must reach `" & $PLACE_MOST & "` pixels at most; got `miter` of `" & $miter & "`."


  func begin(area: var Area, patch: Patch, count: int) =
    ## Clear outlines, and give area its patch, whose pixels program has room for so many of.
    patch.checkRoom(count)
    area.patch = patch
    area.sheet.form = FormSheet.Page
    area.shift = Place()
    area.outline.clear
    area.source.clear


  func beginSheet(area: var Area) =
    ## Clear sheet, which shows patch alone.
    let (left, top) = (int(area.shift.x), int(area.shift.y))
    area.sheet.begin(
      area.patch.left + left, area.patch.top + top, area.patch.width, area.patch.height
    )


  func beginLetter*(area: var Area, patch: Patch, count: int, as_shadow = false) =
    ## Clear area for letter, which patch counts from its origin.
    ##   Shadow has sheet of its own, which `soften` begins.
    area.begin(patch, count)
    area.sheet.form = FormSheet.PictureTight
    if not as_shadow: area.beginSheet

  const CORNER = 16.0
    ## Set place that least corner of shape moves to, each way.
    ##   Page rounds numbers by their size, so same shape has other pixels at some places of page.
    ##     Shape here has those of one place, near start of tile, where numbers are finest.
    ##   Chosen as place where page drew each shape that suites hold.


  func beginShape*(area: var Area, patch: Patch, places: openArray[Place], count: int) =
    ## Clear area for shape, and move it so its places start in one pixel.
    ##   So shape keeps its pixels wherever it stands, and program can keep them too.
    area.begin(patch, count)
    checkPlaces(places)
    if places.len > 0:
      var least = places[0]
      for place in places: least = Place(x: min(least.x, place.x), y: min(least.y, place.y))
      area.shift = Place(x: CORNER - floor(least.x), y: CORNER - floor(least.y))
    area.beginSheet


  func beginShadow*(area: var Area; patch: Patch; least, most: Place; count: int) =
    ## Clear area for shadow of shape between two corners, and move it to corner of its own picture.
    ##   Caller has checked both corners.
    ##   Picture starts whole pixel before that which holds place half pixel before shape.
    area.begin(patch, count)
    area.sheet.form = FormSheet.Picture
    area.shift = Place(x: -floor(least.x - 0.5), y: -floor(least.y - 0.5))
    area.sheet.picture = Bounds(
      right: int(ceil(most.x + area.shift.x + 0.5)), foot: int(ceil(most.y + area.shift.y + 0.5))
    )

  template shift*(area: Area): Place = area.shift
    ## Read how far shape is moved to its corner.

  template outline*(area: var Area): var Outline = area.outline
    ## Reach outline that is filled, which shape adds itself to.

  template source*(area: var Area): var Outline = area.source
    ## Reach outline that line goes along, which shape adds itself to.


  func draw*(area: var Area; is_closed: bool; thickness, miter: float; joint: Joint) =
    ## Add line so thick along source to outline.
    area.outline.addLine(area.line, area.source, is_closed, thickness, miter, joint)


  func inkBox*(area: var Area; least, most: Place) =
    ## Draw sharp box between two corners.
    area.sheet.inkBox(least.toPoint(area.shift), most.toPoint(area.shift))

  func fill*(area: var Area) = area.walk.fill(area.outline, area.sheet)
    ## Draw all that outline runs around, and forget it.


  func write*(area: Area, pixels: var openArray[uint8]) =
    ## Write coverage of each pixel, in rows from top.
    ##   Both hold as many, as `begin` has checked, so they go over at once.
    copyMem(addr pixels[0], addr area.sheet.pixels[0], pixels.len)


  func write*(area: Area, inked: array[256, uint8], pixels: var openArray[uint8]) =
    ## Write what table gives for coverage of each pixel, in rows from top.
    for i in 0..pixels.high: pixels[i] = inked[area.sheet.pixels[i]]



  #[ Hairlines ]#

  func toFull*(thickness: float): int = 255 * int(thickness * 256) shr 8
    ## Find how dark hairline is, of 255, that stands for line no thicker than one pixel.


  func inkHair*(area: var Area; a, b: Place; full: int) =
    ## Draw straight line of one pixel's width, so dark.
    area.sheet.inkHair(a.toPoint(area.shift), b.toPoint(area.shift), full)


  func inkHairRound*(area: var Area; from_side, corner, until_side: Place; full: int) =
    ## Draw quarter of circle of one pixel's width, so dark, as many short lines.
    for a, b, c in quadratics(
      from_side.toPoint(area.shift), corner.toPoint(area.shift), until_side.toPoint(area.shift)
    ):
      let
        (far_x, far_y) = (
          int(ceil(abs((a.x + c.x) / 2 - b.x))), int(ceil(abs((a.y + c.y) / 2 - b.y)))
        )
        stray = if far_x > far_y: far_x + far_y div 2 else: far_y + far_x div 2
        count = 1 shl (if stray == 0: 0 else: (fastLog2(stray) + 2) div 2)
        square = c - b * 2 + a
        linear = (b - a) * 2
      var before = a
      for i in 1..count:
        let
          t = float32(i) / float32(count)
          after = if i == count: c else: (square * t + linear) * t + a
        area.sheet.inkHair(before, after, full)
        before = after



  #[ Softness ]#

  const  #  Fix how shadow is spread.
    SIGMA_LEAST* = 1 / 3  ## Bound softness that blurs at all.
    SIGMA_WIDE = 2.0  ## Bound softness from which shadow is spread by runs.
    SIGMA_MOST* = 80.0  ## Bound softness, so sums of three runs stay whole in 64 bits.
    WEIGHT_LEAST = 0.01  ## Bound weight that bell curve still has.
    WEIGHTS_MOST = 6  ## Bound weights of bell curve at `SIGMA_WIDE`, from its middle on.

  func widthRun(sigma: float): int = max(1, int(floor(sigma * 3 * sqrt(2 * PI) / 4 + 0.5)))
    ## Count pixels that first two runs of wide blur add up.


  func bessel(order: int, at: float): float =
    ## Compute modified function of Bessel of first kind, as series sums it up.
    var factor = 1.0
    for i in 1..order: factor *= at / 2 / float(i)
    result = factor
    for k in 1..20:  # Factor falls below last digit of `result` by then, for `at` below 4.
      factor *= at * at / 4 / float(k * (k + order))
      result += factor


  func bells(sigma: float): tuple[bells: array[WEIGHTS_MOST, float], reach: int] =
    ## Weigh bell curve for whole steps, i.e. 𝑒^−𝜎² 𝐼ₙ(𝜎²), and tell how far it has weight.
    for i, bell in result.bells.mpairs:
      bell = bessel(i, sigma * sigma) / exp(sigma * sigma)
      if i > 0 and bell <= WEIGHT_LEAST: break
      result.reach = i


  func reachSoft*(sigma: float): int =
    ## Count pixels that blur moves ink by at most.
    if sigma < SIGMA_LEAST: return 0
    if sigma < SIGMA_WIDE: return sigma.bells.reach
    let width = sigma.widthRun
    3 * (width div 2) - (if width mod 2 == 0: 1 else: 0)


  func runWide(run, held: var openArray[int]; sigma: float) =
    ## Blur line by three runs of equal weights, added up whole and divided once.
    ##   Run of even width leans to one side, so second leans to other, and third is one wider.
    let
      width = sigma.widthRun
      widths = [width, width, width div 2 * 2 + 1]
      reaches = [width div 2, (width - 1) div 2, width div 2]
      weight = int64(round(float(1'i64 shl 32) / float(width * width * widths[2])))
    for i in 0..2:
      var sum = 0
      for at, share in run: held[at] = share
      for at in reaches[i] - widths[i] + 1 .. run.high:
        # Pixel enters sum as run reaches it, and leaves once run is past it.
        let (first, last) = (at - reaches[i], at - reaches[i] + widths[i] - 1)
        if last in 0..run.high: sum += held[last]
        if at in 0..run.high: run[at] = sum
        if first in 0..run.high: sum -= held[first]
    for share in run.mitems: share = int(ashr(int64(share) * weight + (1'i64 shl 31), 32))


  func runNarrow(run, held: var openArray[int]; sigma: float) =
    ## Blur line by bell curve, in parts of 1/65536.
    let (bells, reach) = sigma.bells
    var
      weights: array[WEIGHTS_MOST, int64]  # Product leaves 32 bits.
      sum = 0.0
      middle = 1.0
    for i in countdown(reach, 1): sum += 2 * bells[i]
    sum += bells[0]
    for i in 1..reach:
      weights[i] = int64(round(bells[i] / sum * 65536))
      middle -= 2 * bells[i] / sum
    weights[0] = int64(round(middle * 65536))
    for at, share in run: held[at] = share
    for at, share in run.mpairs:
      var sum = 128'i64
      for i in -reach..reach:
        if at + i in 0..held.high: sum += (held[at+i] shl 8) * weights[abs(i)] shr 16
      share = int(min(255, sum shr 8))


  func checkSoftness*(sigma: float) =
    ## Stop program where softness is none that shadow can have.
    doAssert sigma in 0.0..SIGMA_MOST,
      "Shadow must have `sigma` in 0 .. `" & $SIGMA_MOST & "`; got `" & $sigma & "`."


  func blur(sheet: var Sheet; run, held: var seq[int]; rows, columns: Slice[int]; sigma: float) =
    ## Blur sheet, whose ink stands in such rows and columns.

    template blurAxis(lines: Slice[int], count: int, pixel: untyped) =
      ## Blur each line of one axis, whose pixels `pixel` reaches.
      run.setLen(count)
      held.setLen(count)
      for line {.inject.} in lines:
        for at {.inject.}, share in run.mpairs: share = int(pixel)
        if sigma >= SIGMA_WIDE: run.runWide(held, sigma) else: run.runNarrow(held, sigma)
        for at {.inject.}, share in run: pixel = uint8(share)

    # Take axes in order of browser, since each is rounded; second one meets ink in every line.
    let width = sheet.width
    if sigma >= SIGMA_WIDE:
      blurAxis(rows, sheet.width, sheet.pixels[line*width+at])
      blurAxis(0..<sheet.width, sheet.height, sheet.pixels[at*width+line])
    else:
      blurAxis(columns, sheet.height, sheet.pixels[at*width+line])
      blurAxis(0..<sheet.height, sheet.width, sheet.pixels[line*width+at])


  func soften(area: var Area, sigma: float, seen: Patch) =
    ## Fill outline, and blur it as shadow of page is, whose blur is twice `sigma`.
    ##   Sheet goes past pixels that are seen as far as blur reaches, since that ink blurs in.
    if area.outline.isEmpty or seen.width <= 0 or seen.height <= 0:  # Space has no outline.
      area.sheet.begin(0, 0, 0, 0)
      return
    let
      reach = sigma.reachSoft
      ink =
        if area.sheet.form == FormSheet.Picture: area.sheet.picture else: area.outline.bounds
      left = max(ink.left, seen.left) - reach
      top = max(ink.top, seen.top) - reach
      right = min(ink.right, seen.left + seen.width) + reach
      foot = min(ink.foot, seen.top + seen.height) + reach
    area.sheet.begin(left, top, max(0, right - left), max(0, foot - top))
    if area.sheet.pixels.len == 0: return  # Patch stands past shadow.
    area.fill
    if reach == 0: return
    area.sheet.blur(
      area.run,
      area.held,
      max(0, ink.top - top) ..< min(foot, ink.foot) - top,
      max(0, ink.left - left) ..< min(right, ink.right) - left,
      sigma,
    )


  func stretch(at, count, whole: int): int =
    ## Find line of small shadow that stands for line of whole one, whose middle its middle fills.
    let middle = count div 2
    if at < middle: at elif at >= whole - middle: at - whole + count else: middle


  func write(area: Area; whole, small: Patch; pixels: var openArray[uint8]) =
    ## Write part of whole shadow that patch shows, from small one, of which sheet holds that part.
    let (patch, sheet_left, sheet_width) = (area.patch, area.sheet.left, area.sheet.width)
    var i = 0
    for y in patch.top - whole.top ..< patch.top - whole.top + patch.height:
      let row = stretch(y, small.height, whole.height) + small.top - area.sheet.top
      for x in patch.left - whole.left ..< patch.left - whole.left + patch.width:
        let column = stretch(x, small.width, whole.width) + small.left - sheet_left
        pixels[i] =
          if y notin 0..<whole.height or x notin 0..<whole.width: 0
          else: area.sheet.pixels[row*sheet_width+column]
        inc i


  func inkSoft*(area: var Area, sigma: float, pixels: var openArray[uint8]) =
    ## Write outline, blurred as shadow of page is, whose blur is twice `sigma`.
    let (across, down) = (int(area.shift.x), int(area.shift.y))
    var seen = area.patch
    seen.left += across
    seen.top += down
    area.soften(sigma, seen)
    let small = Patch(
      left: area.sheet.left,
      top: area.sheet.top,
      width: area.sheet.width,
      height: area.sheet.height,
    )
    var whole = small
    whole.left -= across
    whole.top -= down
    area.write(whole, small, pixels)


  func inkStretched*(area: var Area, sigma: float, whole: Patch, pixels: var openArray[uint8]) =
    ## Write whole shadow, whose middle is stretched from that of outline, which starts at zero.
    ##   Sheet holds alone what patch shows of it, so large corner costs no more than small one.
    let
      (patch, reach, ink) = (area.patch, sigma.reachSoft, area.outline.bounds)
      small = Patch(
        left: -reach, top: -reach, width: ink.right + 2 * reach, height: ink.foot + 2 * reach
      )

    func seen(first, count, start, whole, small, reach: int): tuple[first, count: int] =
      ## Find lines of outline that patch shows along one axis: first one, and count.
      let (least, most) = (max(first, start) - start, min(first + count, start + whole) - start - 1)
      if least > most: return
      result.first = stretch(least, small, whole) - reach
      result.count = stretch(most, small, whole) - reach - result.first + 1

    let
      across = seen(patch.left, patch.width, whole.left, whole.width, small.width, reach)
      down = seen(patch.top, patch.height, whole.top, whole.height, small.height, reach)
    area.sheet.form = FormSheet.PictureTight
    area.soften(
      sigma,
      Patch(left: across.first, top: down.first, width: across.count, height: down.count),
    )
    area.write(whole, small, pixels)
