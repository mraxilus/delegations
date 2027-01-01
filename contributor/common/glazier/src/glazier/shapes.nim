## Draw boxes, rings and lines as Chromium draws them, so window shows them in pixels of page.
##   |--------|---------------------------------------------------------------------------------|
##   | Shape  | What browser does                                                               |
##   |--------|---------------------------------------------------------------------------------|
##   | Border | Round one of one pixel or less is hairline; other one is line around box        |
##   | Line   | One of one pixel or less is hairline; outline of other one goes along its sides |
##   | Joint  | Outer side runs on to where both edges meet; where that is too far, it is cut   |
##   |        | Inner side goes through point of line, so short steps leave no gap              |
##   | Shadow | Formula gives that of long sharp box, and small box stands in for large round   |
##   |        | one; any other box is drawn and blurred                                         |
##   |--------|---------------------------------------------------------------------------------|
##
##   Shadow is port of source of Skia at milestone 159, as `walks.nim` says.
##   |-------------|------------------------------------------------|------------------|
##   | Name here   | Name there                                     | File there       |
##   |-------------|------------------------------------------------|------------------|
##   | `softness`  | `gaussianIntegral`                             | `SkBlurMask.cpp` |
##   | `share`     | `ComputeBlurProfile`, `ComputeBlurredScanline` | same             |
##   | `toSide`    | `filterRectsToNine`                            | `SkBlurMF.cpp`   |
##   | `inkShadow` | same, and `filterRRectToNine`                  | same             |
##   |-------------|------------------------------------------------|------------------|
##
##   Shape and patch stand in pixels of window, so large shape is inked at once or strip by strip.
##     Pixels of each patch are those of shape inked at once.
##   Colour stays with program: it gets coverage alone, and blends each pixel itself.
##
##   Page draws its own, so each routine here fails its build there, and names style that does it.

{.experimental: "strictFuncs".}

when not defined(js):
  import std/[math, options]

  import ./[outlines, strokes]

  {.localPassC: FLAGS_INK.}

import ./areas

export areas.Area, areas.Patch, areas.Place, areas.PLACE_MOST


type Box* = object  ## Define box with round corners by its edges, in pixels, height downward.
  ##   Radius past half of shorter side counts as that half, as in style sheet.
  ##   Box with no width or no height inks nothing.
  left*, top*, right*, foot*, radius*: float


when not defined(js):
  #[ Boxes ]#

  func within(box: Box, inset: float): Box =
    ## Shrink box by same distance on each side, corners with it.
    Box(
      left: box.left + inset,
      top: box.top + inset,
      right: box.right - inset,
      foot: box.foot - inset,
      radius: max(0.0, box.radius - inset),
    )


  func corners(box: Box): array[4, tuple[from_side, corner, until_side: Place]] =
    ## Find corners of box clockwise, from upper left one: ends of each, and where its sides meet.
    let
      (left, right) = (box.left + box.radius, box.right - box.radius)
      (top, foot) = (box.top + box.radius, box.foot - box.radius)

    template place(across, down: float): Place = Place(x: across, y: down)
      ## Write point shortly.

    [
      (place(box.left, top), place(box.left, box.top), place(left, box.top)),
      (place(right, box.top), place(box.right, box.top), place(box.right, top)),
      (place(box.right, foot), place(box.right, box.foot), place(right, box.foot)),
      (place(left, box.foot), place(box.left, box.foot), place(box.left, foot)),
    ]


  func firstCorner(box: Box): int =
    ## Find corner that browser goes round first: upper left one, or lower right one of circle.
    ##   Order shows, since end of line is rounded from its start.
    let side = box.right - box.left
    if side == box.foot - box.top and 2 * box.radius >= side: 2 else: 0


  func addBox(outline: var Outline, box: Box, shift: Place, is_back = false) =
    ## Add outline of box, clockwise or back.

    template goTo(place: Place) =
      ## Go straight to place, or start there.
      if is_begun: outline.lineTo(place.toPoint(shift)) else: outline.moveTo(place.toPoint(shift))
      is_begun = true

    template turn(from_side, corner, until_side: Place) =
      ## Go round one corner.
      if box.radius <= 0: goTo(corner)
      else:
        if first == 0: goTo(from_side)  # Circle has no sides.
        outline.roundTo(corner.toPoint(shift), until_side.toPoint(shift))

    var is_begun = false
    let (corners, first) = (box.corners, if is_back: 0 else: box.firstCorner)
    if is_back:
      for i in countdown(corners.high, 0):
        turn(corners[i].until_side, corners[i].corner, corners[i].from_side)
    else:
      if box.radius > 0: goTo(corners[(first+3) and 3].until_side)  # Up left side first.
      for i in first .. first + 3:
        let (from_side, corner, until_side) = corners[i and 3]
        turn(from_side, corner, until_side)

  func least(box: Box): Place = Place(x: box.left, y: box.top)
    ## Find upper left corner of box.

  func most(box: Box): Place = Place(x: box.right, y: box.foot)
    ## Find lower right corner of box.


  func taken(box: Box): Option[Box] =
    ## Give box as browser takes it: none where it has nothing within.
    let half = min(box.right - box.left, box.foot - box.top) / 2
    if half <= 0: return
    result = some(box)
    result.get.radius = max(0, min(box.radius, half))


  proc fillBox(area: var Area, box: Box) =
    ## Draw box; browser has rule of its own for sharp one.
    if box.radius > 0:
      area.outline.addBox(box, area.shift)
      area.fill
    else: area.inkBox(box.least, box.most)


  proc inkBox*(area: var Area, patch: Patch, box: Box, pixels: var openArray[uint8]) =
    ## Write how much of each pixel of patch lies inside box, in rows from top, up to 255.
    let taken = box.taken
    area.beginShape(patch, [box.least, box.most], pixels.len)
    if taken.isSome: area.fillBox(taken.get)
    area.write(pixels)


  proc inkOutside*(area: var Area, patch: Patch, box: Box, pixels: var openArray[uint8]) =
    ## Write how much of each pixel of patch lies outside of box, as browser fills it in one go.
    ##   That is not all that `inkBox` leaves, since browser walks such outline another way.
    let taken = box.taken
    area.beginShape(patch, [box.least, box.most], pixels.len)
    area.outline.addBox(
      Box(
        left: min(box.left, float(patch.left)) - 2,
        top: min(box.top, float(patch.top)) - 2,
        right: max(box.right, float(patch.left + patch.width)) + 2,
        foot: max(box.foot, float(patch.top + patch.height)) + 2,
      ),
      area.shift,
    )
    if taken.isSome: area.outline.addBox(taken.get, area.shift, is_back = true)
    area.fill
    area.write(pixels)

  func isRound(box: Box, thickness: float): bool = float32(box.radius) >= float32(thickness)
    ## Tell whether border so thick has round corners inside too; browser asks in 32 bits.


  func toFull(thickness, alpha: float): int =
    ## Find how dark hairline is, of 255, whose colour covers so much.
    int(round(float(thickness.toFull) * clamp(alpha, 0.0, 1.0)))


  func dim(pixels: var openArray[uint8], alpha: float) =
    ## Let coverage hold how much its colour covers, where each pixel was drawn once.
    if alpha >= 1: return
    for share in pixels.mitems: share = uint8(round(float(share) * max(alpha, 0.0)))


  proc fillBorder(area: var Area; box: Box; thickness, alpha: float) =
    ## Draw border of box in one of four ways that browser has for it.
    let is_round = box.isRound(thickness)
    if is_round and thickness > 1:
      area.source.addBox(box.within(thickness / 2), area.shift)
      area.draw(is_closed = true, thickness, miter = 4, Joint.Miter)
      area.fill
    elif is_round:
      let
        middle = box.within(thickness / 2)
        (corners, first) = (middle.corners, middle.firstCorner)
        full = thickness.toFull(alpha)
      for i in first .. first + 3:
        let (from_side, corner, until_side) = corners[i and 3]
        area.inkHair(corners[(i+3) and 3].until_side, from_side, full)
        area.inkHairRound(from_side, corner, until_side, full)
    else:  # Browser takes box from box where inner corner is sharp.
      area.outline.addBox(box, area.shift)
      if 2 * thickness < min(box.right - box.left, box.foot - box.top):
        area.outline.addBox(box.within(thickness), area.shift, is_back = true)
      area.fill


  proc inkBorder*(
    area: var Area,
    patch: Patch,
    box: Box,
    thickness: float,
    pixels: var openArray[uint8],
    alpha = 1.0,
  ) =
    ## Write how much of each pixel of patch lies inside border of box, so thick.
    ##   Round one of one pixel or less is hairline, whose ink is as much less.
    ##   `alpha` says how much colour of border covers, and pixels hold that too, as in `inkLine`.
    doAssert thickness > 0, "Border must have thickness; got `" & $thickness & "`."
    let taken = box.taken
    area.beginShape(patch, [box.least, box.most], pixels.len)
    if taken.isSome: area.fillBorder(taken.get, thickness, alpha)
    area.write(pixels)
    if thickness > 1 or (taken.isSome and not taken.get.isRound(thickness)): pixels.dim(alpha)


  func softness(at: float32): float32 =
    ## Read share of half plane that blur leaves, so far past its edge in widths of 2 𝜎.
    ##   Three parabolas stand in for bell curve.
    ##   Each number is one of 32 bits, since wider ones round some shares to other tone.
    let
      square = at * at
      cube = square * at
      bend = 3'f32 * square * 0.25'f32
      slant = 1.125'f32 * at
    if at > 1.5'f32: 0'f32
    elif at < -1.5'f32: 1'f32
    elif at > 0.5'f32: 0.5625'f32 - (cube / 6'f32 - bend + slant)
    elif at > -0.5'f32: 0.5'f32 - (0.75'f32 * at - cube / 3'f32)
    else: 0.4375'f32 + (-cube / 6'f32 - bend - slant)

  func widthSoft(sigma: float): int = int(ceil(6 * sigma))
    ## Count pixels that soft end of long side takes, half of them past side.


  type Side = object  ## Define sharp side whose shadow comes from formula.
    ##   Browser works out shadow of shorter one, and repeats its middle pixel for what it cut.
    start, count: int  ## Set first pixel of shadow, and how many it takes.
    middle, cut: int  ## Set pixel that is repeated, and how many times.
    is_long: bool  ## Tell whether side is longer than its two soft ends, with pixel to spare.


  func toSide(first, last, sigma: float): Side =
    ## Find how browser takes side from first to last.
    let
      reach = float(widthSoft(sigma) div 2)
      side = int(ceil(last)) - int(floor(first))
    result.start = int(floor(first - reach + 0.5))
    result.count = int(floor(last + reach + 0.5)) - result.start
    result.middle = result.count - side + 2
    result.cut = side - result.middle - 1
    result.is_long = result.cut >= 0 and last - first - float(result.cut) >= 2


  func repeated(side: Side): Slice[int] =
    ## Find pixels that show middle one.
    side.start + side.middle .. side.start + side.middle + side.cut


  func share(side: Side, pixel: int, sigma: float): int =
    ## Find share of 255 that shadow of side leaves in one pixel.
    var at = pixel - side.start
    if at notin 0..<side.count: return 0
    if at >= side.middle: at = max(side.middle, at - side.cut)
    let
      size = widthSoft(sigma)
      count = side.count - side.cut
      sharp = count - size
      whole = 2'f32 * float32(sigma)
    if size > sharp:  # Side between pixels can leave ends that meet, which take other formula.
      let start = 1.5'f32 - (float32(at) + 0.5'f32) / whole
      return int(255'f32 * (softness(start) - softness(start + float32(sharp) / whole)))
    let step = max(0, ashr(abs(2 * at + 1 - count) - sharp + (size and not 1) - 1, 1))
    if step == 0: 255
    else:
      let past = (float32(size div 2 - step) - 0.5'f32) * (1'f32 / whole)
      255 - int(255'f32 * softness(past))


  proc inkShadow*(
    area: var Area, patch: Patch, box: Box, sigma: float, pixels: var openArray[uint8]
  ) =
    ## Write shadow of box, whose blur in style sheet is twice `sigma`.
    ##   Browser has three ways for it:
    ##     Shadow of long sharp box comes from formula.
    ##     That of large round box is one of small box, whose middle is stretched.
    ##     Any other is box itself, blurred.
    checkSoftness(sigma)
    checkPlaces([box.least, box.most])
    let
      taken = box.taken
      is_sharp = taken.isSome and taken.get.radius <= 0
      across = toSide(box.left, box.right, sigma)
      down = toSide(box.top, box.foot, sigma)
      is_long = is_sharp and across.is_long and down.is_long
    if taken.isNone or sigma <= 0:
      area.inkBox(patch, box, pixels)
      return
    if sigma < SIGMA_LEAST and not is_long:
      # Fill sharp box as outline too, since browser keeps its rule for that to box alone.
      area.beginShape(patch, [box.least, box.most], pixels.len)
      area.outline.addBox(taken.get, area.shift)
      area.fill
      area.write(pixels)
      return
    area.beginShadow(patch, box.least, box.most, pixels.len)
    if is_long:
      # Keep shares across in first row until its own turn, so each is worked out once.
      for column in 0..<patch.width:
        pixels[column] = uint8(across.share(patch.left + column, sigma))
      for row in countdown(patch.height - 1, 0):
        let
          share = down.share(patch.top + row, sigma)
          is_middle = patch.top + row in down.repeated
        for column in 0..<patch.width:
          let product = int(pixels[column]) * share + 128
          pixels[row*patch.width+column] =
            if is_middle and patch.left + column in across.repeated: 255
            else: uint8((product + product shr 8) shr 8)  # Divided by 255, and rounded.
      return

    # Blur small box in place of large one, where middle of its shadow is same all along.
    let
      radius = taken.get.radius
      reach = sigma.reachSoft
      side = 2 * (int(ceil(radius)) + reach) + 1
    if not is_sharp and float(side) < min(box.right - box.left, box.foot - box.top):
      let (left, top) = (int(floor(box.left)) - reach, int(floor(box.top)) - reach)
      area.outline.addBox(Box(right: float(side), foot: float(side), radius: radius), Place())
      area.inkStretched(
        sigma,
        Patch(
          left: left,
          top: top,
          width: int(ceil(box.right)) + reach - left,
          height: int(ceil(box.foot)) + reach - top,
        ),
        pixels,
      )
      return
    area.outline.addBox(taken.get, area.shift)
    area.inkSoft(sigma, pixels)



  #[ Lines ]#

  func addPoints(outline: var Outline, points: openArray[Place], shift: Place) =
    ## Add straight way through points.
    for i, point in points:
      if i == 0: outline.moveTo(point.toPoint(shift))
      else: outline.lineTo(point.toPoint(shift))


  proc inkLine*(
    area: var Area,
    patch: Patch,
    points: openArray[Place],
    thickness: float,
    miter: float,
    is_closed: bool,
    pixels: var openArray[uint8],
    alpha = 1.0,
  ) =
    ## Write how much of each pixel of patch lies inside line through points, so thick.
    ##   Line of one pixel or less is hairline, whose ink is as much less.
    ##   `alpha` says how much colour of line covers. Pixels hold that too, so draw them in full.
    ##     Browser lays each part of hairline over one before it. Where two parts of clear colour
    ##         meet, they cover more than it does, which no share of it can say.
    ##   Joint reaches at most `miter` halves of thickness from its point, and is cut past that.
    ##   Ends of open line are cut straight, and line of one point or none inks nothing.
    doAssert thickness > 0 and thickness <= PLACE_MOST,
      "Line must have thickness, and `" & $PLACE_MOST & "` pixels at most; got `" & $thickness &
      "`."
    doAssert thickness * miter <= 2 * PLACE_MOST,
      "Joint must reach `" & $PLACE_MOST & "` pixels at most; got `miter` of `" & $miter & "`."
    area.beginShape(patch, points, pixels.len)
    if thickness <= 1:
      let full = thickness.toFull(alpha)
      for i in 1..points.high: area.inkHair(points[i-1], points[i], full)
      if is_closed and points.len > 1: area.inkHair(points[^1], points[0], full)
    else:
      area.source.addPoints(points, area.shift)
      area.draw(is_closed, thickness, miter, Joint.Miter)
      area.fill
    area.write(pixels)
    if thickness > 1: pixels.dim(alpha)


  proc inkInside*(
    area: var Area, patch: Patch, points: openArray[Place], pixels: var openArray[uint8]
  ) =
    ## Write how much of each pixel of patch lies inside closed outline through points.
    area.beginShape(patch, points, pixels.len)
    area.outline.addPoints(points, area.shift)
    area.fill
    area.write(pixels)

else:
  const  #  Name what draws shape on page.
    REFUSAL_BOX =
      "Page draws its own boxes; style element: `border-radius`, `border`, `box-shadow`."
    REFUSAL_LINE = "Page draws its own lines; ask its canvas: `context.stroke()`, `context.fill()`."

  proc inkBox*(
    area: var Area, patch: Patch, box: Box, pixels: var openArray[uint8]
  ) {.error: REFUSAL_BOX.}
    ## Refuse on page.

  proc inkBorder*(
    area: var Area,
    patch: Patch,
    box: Box,
    thickness: float,
    pixels: var openArray[uint8],
    alpha = 1.0,
  ) {.error: REFUSAL_BOX.}
    ## Refuse on page.

  proc inkShadow*(
    area: var Area, patch: Patch, box: Box, sigma: float, pixels: var openArray[uint8]
  ) {.error: REFUSAL_BOX.}
    ## Refuse on page.

  proc inkLine*(
    area: var Area,
    patch: Patch,
    points: openArray[Place],
    thickness: float,
    miter: float,
    is_closed: bool,
    pixels: var openArray[uint8],
    alpha = 1.0,
  ) {.error: REFUSAL_LINE.}
    ## Refuse on page.

  proc inkInside*(
    area: var Area, patch: Patch, points: openArray[Place], pixels: var openArray[uint8]
  ) {.error: REFUSAL_LINE.}
    ## Refuse on page.
