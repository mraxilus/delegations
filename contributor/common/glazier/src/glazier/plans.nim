## Say what card draws for one frame of pane: boxes of coverage in their order, cut and grouped.
##   Internal of glazier: `panes.nim` draws what stands here, and no user imports it, so its names
##       can change with any version.
##   Nothing here asks card or window, so test and probe run it with neither.
##   Each patch of coverage is inked once, by `letters.nim` and `shapes.nim`.
##     `stores.nim` keeps it for next frame.
##     Box is inked as small as its corners allow, and card stretches its middle.
##   Background of box with round corners keeps off its border by rule of browser, since both soft
##       edges would show through each other.

{.experimental: "strictFuncs".}

type  #  Define how box looks, as class of style sheet has it.
  Colour* = object  ## Define light of each kind, and how much of ground it covers, in 0 .. 1.
    ##   One that is never set covers nothing, and so is never drawn.
    red*, green*, blue*, alpha*: float

  Shadow* = object
    ## Define `box-shadow`, or `text-shadow`, which has no use for `spread`, in pixels of layout.
    colour*: Colour
    x*, y*, blur*, spread*: float

  StyleBox* = object  ## Define look of box.
    radius*: float
    ground*: Colour
    border*: Colour
    thickness*: float
      ## Set thickness of border, which box cuts to whole pixels, one at least. Rectangle keeps it.
    shadow*: Shadow


when not defined(js):
  import std/[algorithm, math, sets]

  import ./[areas, extents, glyphs, letters, lines, shapes, stores]


  const  #  Bound what is drawn.
    SHARES = 65_535  ## Count parts of light and of alpha that card gets.
    PLACE_SHOWN_MOST = 1e7  ## Bound places that any window shows, so those past it draw nothing.

  type  #  Define what is added, and what card does with it.
    Bounds* = object  ## Define box on screen by its edges, in whole pixels.
      left*, top*, right*, foot*: int

    Stay* {.pure.} = enum Kept, Moving  ## Define where coverage stays: for long, or for few frames.

    Tint = array[4, uint16]  ## Define colour as card adds it up: lights times alpha, then alpha.

    Quad* = object  ## Define one box that card draws, laid out as shader reads it.
      box*: array[4, int16]
      texel*: array[2, uint16]
      kind*: array[4, uint8]  ## Hold steps across and down, and store; last one fills up.
      second*: array[2, uint16]  ## Hold way to coverage of border; last one fills up.
      ground*, border*: Tint

    Act* {.pure.} = enum Quads, Picture, Begin, Finish  ## Define what card does at one step.

    Step* = object  ## Define one thing that card does, in order of program.
      act*: Act
      first*, count*: int  ## Name quads; group names first one that it could hold.
      pages*: array[Stay, int]  ## Name page of each store that they read, or -1.
      bounds*: Bounds  ## Set what picture is cut to, or what group covers.
      share*: float
      picture*: int  ## Name picture by its rank among those of frame.
      box*: Frame

    Plan* = object  ## Define what is drawn in one frame, and what is kept for next ones.
      scale: float
      drawn*: Extent
      stores*: array[Stay, Store]
      quads*: seq[Quad]
      steps*: seq[Step]
      cuts: seq[Bounds]  ## Hold boxes that what is added now is cut to, last one within others.
      groups: seq[int]  ## Hold steps that groups began with.
      area: Area
      pixels, pixels_other: seq[uint8]
      outline: seq[StepOutline]
      points, points_near: seq[Place]
      paths, paths_before: HashSet[uint64]
        ## Hold digest of each line that this frame drew, and that last one did.

  static:
    doAssert sizeof(Quad) == 36, "Quad must have no gap; got `" & $sizeof(Quad) & "` bytes."



  #[ Order of Drawing ]#

  func isEmpty(bounds: Bounds): bool = bounds.right <= bounds.left or bounds.foot <= bounds.top
    ## Tell whether box holds no pixel.


  func within(a, b: Bounds): Bounds =
    ## Cut one box to other one.
    Bounds(
      left: max(a.left, b.left),
      top: max(a.top, b.top),
      right: min(a.right, b.right),
      foot: min(a.foot, b.foot),
    )


  func around(a, b: Bounds): Bounds =
    ## Find box that holds both; empty one counts for nothing.
    if a.isEmpty: return b
    if b.isEmpty: return a
    Bounds(
      left: min(a.left, b.left),
      top: min(a.top, b.top),
      right: max(a.right, b.right),
      foot: max(a.foot, b.foot),
    )


  func toBounds(box: Frame): Bounds =
    ## Give box by its edges.
    Bounds(left: box.x, top: box.y, right: box.x + box.width, foot: box.y + box.height)

  func isBegun*(plan: Plan): bool = plan.cuts.len > 0
    ## Tell whether frame was begun.

  func isOpen*(plan: Plan): bool = plan.cuts.len > 1 or plan.groups.len > 0
    ## Tell whether cut or group is open still.


  func begin*(plan: var Plan, scale: float, drawn: Extent) =
    ## Begin frame on window so large, in pixels of screen, and of that scale.
    (plan.scale, plan.drawn) = (scale, drawn)
    plan.cuts.add Bounds(right: drawn.width, foot: drawn.height)


  func clean*(plan: var Plan) =
    ## Make plan ready for what is drawn next, and keep its ink.
    plan.quads.setLen(0)
    plan.steps.setLen(0)
    plan.cuts.setLen(0)
    plan.groups.setLen(0)


  func endFrame*(plan: var Plan) =
    ## Forget ink that frames show no more, once it fills more room than they need.
    for store in plan.stores.mitems: store.clean
    swap(plan.paths, plan.paths_before)
    plan.paths.clear


  func cover(plan: var Plan, bounds: Bounds) =
    ## Take note that group which is open covers box.
    if plan.groups.len == 0: return

    template group: untyped = plan.steps[plan.groups[^1]]
      ## Name step that open group began with.

    group.bounds = group.bounds.around(bounds)

  func orZero(value: float): float = (if abs(value) < Inf: value else: 0.0)
    ## Take number of style that is none as zero.

  func toShare(value: float): float = (if value > 0: min(value, 1.0) else: 0.0)
    ## Cut light or alpha to what it can be; one that is no number is none.


  func full(colour: Colour): Colour =
    ## Give colour that covers all, for ink that holds its alpha.
    Colour(red: colour.red, green: colour.green, blue: colour.blue, alpha: 1)


  func toTint(colour: Colour): Tint =
    ## Give colour as card adds it up: lights times alpha, then alpha.
    let alpha = colour.alpha.toShare
    for i, light in [colour.red, colour.green, colour.blue, 1.0]:
      result[i] = uint16(round(light.toShare * alpha * SHARES))


  func addQuad(
    plan: var Plan;
    stay: Stay;
    page: int;
    bounds: Bounds;
    x, y, step_x, step_y: int;
    ground: Tint;
    border = default(Tint);
    second = 0;
  ) =
    ## Draw box whose coverage starts at pixel of page, as far as cut lets it show.
    let shown = bounds.within(plan.cuts[^1])
    if shown.isEmpty: return
    plan.cover(shown)
    if plan.steps.len == 0 or plan.steps[^1].act != Act.Quads or
        plan.steps[^1].pages[stay] notin [-1, page]:
      plan.steps.add Step(act: Act.Quads, first: plan.quads.len, pages: [-1, -1])
    plan.steps[^1].pages[stay] = page
    inc plan.steps[^1].count
    plan.quads.add Quad(
      box: [int16(shown.left), int16(shown.top), int16(shown.right), int16(shown.foot)],
      texel: [
        uint16(x + step_x * (shown.left - bounds.left)),
        uint16(y + step_y * (shown.top - bounds.top)),
      ],
      kind: [uint8(step_x), uint8(step_y), uint8(ord(stay)), 0],
      second: [uint16(second), 0],
      ground: ground,
      border: border,
    )


  func addFlat(plan: var Plan, bounds: Bounds, colour: Colour) =
    ## Draw box that is full, by corner of page.
    plan.stores[Stay.Kept].begin
    plan.addQuad(Stay.Kept, plan.stores[Stay.Kept].count - 1, bounds, 0, 0, 0, 0, colour.toTint)


  func addTiles(
    plan: var Plan;
    stay: Stay;
    tiles: Slice[int];
    x, y: int;
    ground: Tint;
    border = default(Tint);
  ) =
    ## Draw patch whose own place is counted from this pixel of screen.
    ##   It takes colours as card does, since many patches share one, and each light takes math.
    for rank in tiles:
      let
        tile = plan.stores[stay].tile(rank)
        (left, top) = (x + tile.patch.left, y + tile.patch.top)
      plan.addQuad(
        stay,
        tile.page,
        Bounds(left: left, top: top, right: left + tile.patch.width, foot: top + tile.patch.height),
        tile.x,
        tile.y,
        tile.step_x,
        tile.step_y,
        ground,
        border,
        tile.second,
      )



  #[ Boxes ]#

  const  #  Bound what is inked of large box.
    SIDE_BLOCK = 512  ## Set side of blocks that large corner comes in, 16 of them to page.
    SIDE_BLOCK_LINE = 256
      ## Set side of blocks that line comes in.
      ##   All that lack ink get it in one go, so small ones cost no more and hide less ink.
      ##   Smaller ones would take more boxes of card, whose tiles are half as wide.
    SIDE_INKED = 16_384  ## Bound side that is inked as long as it is, where `areas.nim` takes it.
    SPREAD_MOST = 20_000.0
      ## Bound spread of shadow, which then covers any window around its box, and border of drawing.

  type  #  Define where box stands, and in what parts its sides are inked.
    Edges = object  ## Define box by whole pixels that it touches, and by its edges in those.
      box: Frame
      within: Box
      is_whole: bool  ## Tell whether it stands on whole ones, so nothing has to ask its edges.

    Piece = tuple[shown, wide, first, inked: int]
      ## Define part of side: first pixel that it shows and count, then first one inked and count.


  func mix(digest: var uint64, value: float) =
    ## Add number to digest. Each step keeps digests apart that were, so two of them meet by chance.
    digest = (digest xor uint64(cast[uint32](float32(value)))) * 0x9e3779b97f4a7c15'u64
    digest = digest xor (digest shr 29)


  func middle(side, region, corner: int): int =
    ## Count pixels of long side that ink leaves out, all of them from its middle.
    ##   `region` is how much box takes of window along that side, with its shadow.
    if side <= SIDE_INKED: 0 else: clamp(region - (2 * corner + 1), 0, side - SIDE_INKED)


  iterator pieces(side, more, corner: int; has_blocks: bool; seen: Slice[int]): Piece =
    ## Walk side that shows `more` pixels than are inked: first corner, what lies between from one
    ##     pixel of it, and last corner.
    ##   Large corner comes in blocks, and those that nobody sees stay out.
    let
      whole = side + more
      is_split = whole > 2 * corner + 1
      parts: array[3, Piece] = [
        (0, if is_split: corner else: whole, 0, if is_split: corner else: side),
        (corner, whole - 2 * corner, corner, 1),
        (whole - corner, corner, side - corner, corner),
      ]
    for i in 0..(if is_split: 2 else: 0):
      let part = parts[i]
      if part.inked == 1 or not has_blocks:
        yield part
        continue
      for at in countup(0, part.inked - 1, SIDE_BLOCK):
        let count = min(SIDE_BLOCK, part.inked - at)
        if part.shown + at <= seen.b and part.shown + at + count > seen.a:
          yield (part.shown + at, count, part.first + at, count)


  template addFramed(
    plan: var Plan;
    key: Key;
    region: Patch;
    more: Extent;
    corner: int;
    has_second: bool;
    x, y: int;
    ground, border: Colour;
    ink: untyped;
  ) =
    ## Draw box at that pixel by its corners and one pixel of each side, and ink what no frame had.
    ##   `ink` writes coverage of `piece` into `plan.pixels`; `piece` is part of whole box, since
    ##       browser rounds each edge by whole outline, and small box has other corners.
    ##   All pieces share one key, but blocks of large corner have one each.
    ##     So box that moves inks those alone that come into sight.
    let
      has_blocks = (1 + ord(has_second)) * (2 * corner + 1) >= SIDE_PAGE
      seen = plan.cuts[^1]
      (from_x, from_y) = (x + region.left, y + region.top)
      (ground_tint, border_tint) = (ground.toTint, border.toTint)

    template store: untyped = plan.stores[Stay.Moving]
      ## Name where coverage of boxes stays.

    var
      tiles: Slice[int]
      key_piece = key
    if has_blocks or not store.find(key, tiles):
      var begun = store.rank
      for (top, high, first_y, inked_y) in pieces(
        region.height, more.height, corner, has_blocks, seen.top - from_y ..< seen.foot - from_y
      ):
        for (left, wide, first_x, inked_x) in pieces(
          region.width, more.width, corner, has_blocks, seen.left - from_x ..< seen.right - from_x
        ):
          if has_blocks:
            key_piece.path = key.path
            key_piece.path.mix float(first_x)
            key_piece.path.mix float(first_y)
            if store.find(key_piece, tiles):
              plan.addTiles(Stay.Moving, tiles, x, y, ground_tint, border_tint)
              continue
            begun = store.rank
          let piece {.inject.} = Patch(
            left: region.left + first_x, top: region.top + first_y, width: inked_x, height: inked_y
          )
          plan.pixels.setLen((if has_second: 2 else: 1) * inked_x * inked_y)
          ink
          store.addStretched(
            Patch(left: region.left + left, top: region.top + top, width: wide, height: high),
            inked_x,
            inked_y,
            plan.pixels,
            has_second,
          )
          if has_blocks:
            plan.addTiles(Stay.Moving, store.keep(key_piece, begun), x, y, ground_tint, border_tint)
      if not has_blocks: tiles = store.keep(key, begun)
    if not has_blocks: plan.addTiles(Stay.Moving, tiles, x, y, ground_tint, border_tint)


  func radiusSpread*(radius, spread: float; width, height: int): float =
    ## Grow corner of shadow with its spread, by rule of style sheets.
    ##   Small corner grows by less than spread, so sharp box keeps sharp shadow.
    if radius <= 0 or spread == 0: return max(0.0, radius)
    let coverage = 2 * radius / float(max(width, height))
    if radius > spread or coverage > 1: return max(0.0, radius + spread)
    radius + spread * (1 - pow(1 - radius / spread, 3) * (1 - pow(coverage, 3)))


  func toEdges(box: Frame): Edges =
    ## Give box that stands on whole pixels by its edges.
    Edges(box: box, within: Box(right: float(box.width), foot: float(box.height)), is_whole: true)


  func toEdges(box: Box): Edges =
    ## Give box that stands anywhere by whole pixels that it touches, and its edges in those.
    let (left, top) = (floor(box.left), floor(box.top))
    Edges(
      box: (int(left), int(top), int(ceil(box.right - left)), int(ceil(box.foot - top))),
      within: Box(
        left: box.left - left,
        top: box.top - top,
        right: box.right - left,
        foot: box.foot - top,
      ),
    )


  func mix(digest: var uint64, edges: Edges) =
    ## Add to digest where edges stand between two pixels; box on whole ones adds nothing.
    if edges.is_whole: return
    let within = edges.within
    for place in [within.left, within.top, within.right, within.foot]: digest.mix(place)

  func cut(edge, radius: float): float = (if radius > 0: edge else: floor(edge + 0.5))
    ## Round edge of sharp box to whole pixel, since browser cuts that out of its shadow so.


  proc addShadow(plan: var Plan, edges: Edges, style: StyleBox, radius: float) =
    ## Draw shadow of box, and leave out what lies under box, as browser does.
    ##   Under opaque box it leaves out one pixel less on each side, so no ground shows between.
    let
      (box, within) = (edges.box, edges.within)
      shadow = style.shadow
      (x, y) = (shadow.x.orZero * plan.scale, shadow.y.orZero * plan.scale)
      spread = min(shadow.spread.orZero * plan.scale, SPREAD_MOST)
      sigma = shadow.blur.orZero * plan.scale / 2
    checkSoftness(sigma)
    checkPlaces([Place(x: x, y: y)])
    # Browser draws none that shrinks to nothing, and none that is hidden.
    if float(min(box.width, box.height)) + 2 * spread <= 0: return
    if x == 0 and y == 0 and sigma == 0 and spread == 0: return
    let
      radius_shadow = radius.radiusSpread(spread, box.width, box.height)
      reach = float(max(sigma.reachSoft, int(ceil(3 * sigma))) + 1)
      inset = if style.ground.alpha >= 1: 1.0 else: 0.0
      (left, top) = (int(floor(x - spread - reach)), int(floor(y - spread - reach)))
      (width, height) = (
        int(ceil(float(box.width) + x + spread + reach)) - left,
        int(ceil(float(box.height) + y + spread + reach)) - top,
      )
      corner = 2 + int(
        ceil(2 * max(abs(x), abs(y)) + 2 * abs(spread) + max(radius, radius_shadow) + 2 * reach)
      )
      more: Extent = (
        box.width.middle(width, corner), box.height.middle(height, corner)
      )
      region = Patch(left: left, top: top, width: width - more.width, height: height - more.height)
    var digest = 0'u64
    for value in [x, y, spread, radius_shadow, inset]: digest.mix(value)
    digest.mix(edges)
    let
      key = Key(
        kind: Kind.Shadow,
        width: int32(box.width),
        height: int32(box.height),
        radius: float32(radius),
        amount: float32(sigma),
        path: digest,
      )
      (right, foot) = (within.right - float(more.width), within.foot - float(more.height))

      radius_hole = max(0.0, radius - inset)
      cast_shadow = Box(
        left: within.left + x - spread,
        top: within.top + y - spread,
        right: right + x + spread,
        foot: foot + y + spread,
        radius: radius_shadow,
      )
      hole = Box(
        left: (within.left + inset).cut(radius_hole),
        top: (within.top + inset).cut(radius_hole),
        right: (right - inset).cut(radius_hole),
        foot: (foot - inset).cut(radius_hole),
        radius: radius_hole,
      )
    plan.addFramed(
      key, region, more, corner, has_second = false, box.x, box.y, shadow.colour, Colour()
    ):
      # Take box itself out of shadow, by coverage of its edge.
      plan.area.inkShadow(piece, cast_shadow, sigma, plan.pixels)
      plan.pixels_other.setLen(plan.pixels.len)
      plan.area.inkBox(piece, hole, plan.pixels_other)
      for i, share in plan.pixels.mpairs:
        share = uint8((int(share) * (255 - int(plan.pixels_other[i])) + 127) div 255)


  proc addRound(
    plan: var Plan;
    edges: Edges;
    kind: Kind;
    radius, amount: float;
    ground: Colour;
    border = Colour()
  ) =
    ## Draw box by its edges: all of it, its border, or both where they share one edge.
    ##   `amount` is how far box keeps off its edge, or how thick border is.
    let (box, place) = (edges.box, edges.within)
    var digest = 0'u64
    let
      is_sharp = kind == Kind.Border and radius <= 0
      is_thin = kind == Kind.Border and amount <= 1 and not is_sharp  # Ink holds alpha of colour.
    if is_thin: digest.mix(ground.alpha)
    if kind == Kind.Under: digest.mix(border.alpha)
    digest.mix(edges)
    let
      # Curve that ends between two pixels leaves trace past its edge, and page shows it.
      #   Page cuts box whose border lets background through to its edge, so that one shows none.
      past = if kind in {Kind.Ring, Kind.Under, Kind.Over}: 0 else: 1
      corner = int(ceil(max(radius, amount))) + 2 + past
      more: Extent = (
        box.width.middle(box.width + 2 * past, corner),
        box.height.middle(box.height + 2 * past, corner),
      )
      (right, foot) = (place.right - float(more.width), place.foot - float(more.height))
      key = Key(
        kind: kind,
        width: int32(box.width),
        height: int32(box.height),
        radius: float32(radius),
        amount: float32(amount),
        path: digest,
      )
      edge = Box(left: place.left, top: place.top, right: right, foot: foot, radius: radius)
      within = Box(
        left: place.left + amount,
        top: place.top + amount,
        right: right - amount,
        foot: foot - amount,
        radius: max(0.0, radius - amount),
      )
      region = Patch(
        left: -past,
        top: -past,
        width: box.width - more.width + 2 * past,
        height: box.height - more.height + 2 * past,
      )
      colour = if is_thin: ground.full else: ground
    plan.addFramed(
      key, region, more, corner, has_second = kind == Kind.Ring, box.x, box.y, colour, border
    ):
      case kind
      of Kind.Border:
        if is_sharp:  # Take box within from box, each by its exact edges.
          plan.area.inkBox(piece, edge, plan.pixels)
          plan.pixels_other.setLen(plan.pixels.len)
          plan.area.inkBox(piece, within, plan.pixels_other)
          for i, share in plan.pixels.mpairs: share -= min(share, plan.pixels_other[i])
        else:
          plan.area.inkBorder(
            piece, edge, amount, plan.pixels, if is_thin: ground.alpha else: 1
          )
      of Kind.Ring:
        # Stand coverage of outer edge beside that of all outside of inner one.
        let (width, count) = (piece.width, piece.width * piece.height)
        plan.pixels_other.setLen(2 * count)
        plan.area.inkBox(piece, edge, plan.pixels_other.toOpenArray(0, count - 1))
        plan.area.inkOutside(piece, within, plan.pixels_other.toOpenArray(count, 2 * count - 1))
        for i in 0..<count:
          let at = 2 * width * (i div width) + i mod width
          plan.pixels[at] = plan.pixels_other[i]
          plan.pixels[at+width] = plan.pixels_other[count+i]
      of Kind.Under, Kind.Over:
        # Page fills sharp box and border over it, then cuts both by outer edge.
        let count = piece.width * piece.height
        plan.area.inkBox(piece, edge, plan.pixels)
        plan.pixels_other.setLen(2 * count)
        plan.area.inkOutside(piece, within, plan.pixels_other.toOpenArray(0, count - 1))
        plan.area.inkBox(
          piece,
          Box(left: edge.left, top: edge.top, right: edge.right, foot: edge.foot),
          plan.pixels_other.toOpenArray(count, 2 * count - 1),
        )
        for i, share in plan.pixels.mpairs:
          let over = float(share) * float(plan.pixels_other[i]) / 255
          share = uint8(round(
            if kind == Kind.Over: over
            else:
              let alpha = border.alpha * float(plan.pixels_other[i]) / 255
              float(share) * float(plan.pixels_other[count+i]) / 255 * (1 - alpha) /
                  (1 - border.alpha * over / 255)
          ))
      else: plan.area.inkBox(piece, within, plan.pixels)


  proc addMoved(plan: var Plan; edges: Edges; radius, thickness: float; ground, border: Colour) =
    ## Draw box whose edges stand between two pixels, and its border inside them.
    # Keep background off round border alone, as where box stands on whole pixels.
    if radius > 0 and ground.alpha > 0 and thickness > 0 and border.alpha < 1:
      plan.addRound(edges, Kind.Under, radius, thickness, ground, border)
      plan.addRound(edges, Kind.Over, radius, thickness, border)
      return
    if ground.alpha > 0:
      plan.addRound(edges, Kind.Box, radius, if radius > 0: thickness / 2 else: 0.0, ground)
    if thickness > 0: plan.addRound(edges, Kind.Border, radius, thickness, border)


  proc addBox*(plan: var Plan, frame: FrameLaid, style: StyleBox, moved = Place()) =
    ## Draw box as element of page with such style shows it: shadow, background, then border.
    ##   Its edges end on whole pixels of screen, by rule of browser (`extents.nim`), and `moved`
    ##       takes them on from there, as `translate` of page does, to between two pixels too.
    ##   Border stands within box, as `box-sizing: border-box` has it.
    var box = frame.frameDrawn(plan.scale)
    let (ground, border) = (style.ground, style.border)
    if box.width <= 0 or box.height <= 0: return
    var edges = box.toEdges
    if moved != Place():
      # Take box on by whole pixels first, so one that ends on such is drawn as any other.
      let
        (across, down) = (moved.x.orZero * plan.scale, moved.y.orZero * plan.scale)
        (more_across, more_down) = (across - floor(across), down - floor(down))
      if not (abs(across) + abs(down) < PLACE_SHOWN_MOST): return
      (box.x, box.y) = (box.x + int(floor(across)), box.y + int(floor(down)))
      edges = box.toEdges
      if more_across != 0 or more_down != 0:
        let (left, top) = (float(box.x) + more_across, float(box.y) + more_down)
        edges = toEdges(Box(
          left: left,
          top: top,
          right: left + float(box.width),
          foot: top + float(box.height),
        ))
    let
      side = min(box.width, box.height)
      radius = clamp(style.radius.orZero * plan.scale, 0.0, side / 2)
      thick = min(style.thickness.orZero * plan.scale, float((side + 1) div 2))  # That fills box.
      thickness = if thick > 0 and border.alpha > 0: max(1, int(thick)) else: 0
      (is_grounded, is_bordered) = (ground.alpha > 0, thickness > 0)
      edge = box.toBounds
    if style.shadow.colour.alpha > 0: plan.addShadow(edges, style, radius)
    if not edges.is_whole:
      plan.addMoved(edges, radius, float(thickness), ground, border)
      return

    # Draw sharp box as few full ones.
    if radius <= 0:
      if is_grounded: plan.addFlat(edge, ground)
      if not is_bordered: return
      if 2 * thickness >= side:
        plan.addFlat(edge, border)
        return
      let (top, foot) = (edge.top + thickness, edge.foot - thickness)
      plan.addFlat(Bounds(left: edge.left, top: edge.top, right: edge.right, foot: top), border)
      plan.addFlat(Bounds(left: edge.left, top: foot, right: edge.right, foot: edge.foot), border)
      plan.addFlat(
        Bounds(left: edge.left, top: top, right: edge.left + thickness, foot: foot), border
      )
      plan.addFlat(
        Bounds(left: edge.right - thickness, top: top, right: edge.right, foot: foot), border
      )
      return

    # Keep background off round border: half under opaque one, and by one shared edge else.
    if is_grounded and is_bordered and border.alpha < 1:
      plan.addRound(edges, Kind.Ring, radius, float(thickness), ground, border)
      return
    if is_grounded: plan.addRound(edges, Kind.Box, radius, thickness / 2, ground)
    if is_bordered: plan.addRound(edges, Kind.Border, radius, float(thickness), border)


  proc addBox*(plan: var Plan, frame: FrameLaid, colour: Colour, radius = 0.0) =
    ## Draw box of one colour.
    plan.addBox(frame, StyleBox(ground: colour, radius: radius))


  proc addRectangle*(plan: var Plan, frame: FrameLaid, style: StyleBox) =
    ## Draw rectangle as `rect` of drawing in page shows it: its edges stay where they fall, and its
    ##     border stands astride them, as thick as style says.
    ##   `shadow` of style has no use here, as there.
    let sum = abs(frame.x) + abs(frame.y) + abs(frame.width) + abs(frame.height)
    if not (sum * plan.scale < PLACE_SHOWN_MOST): return
    let
      edges = Box(
        left: frame.x * plan.scale,
        top: frame.y * plan.scale,
        right: (frame.x + frame.width) * plan.scale,
        foot: (frame.y + frame.height) * plan.scale,
      )
      side = min(edges.right - edges.left, edges.foot - edges.top)
      radius = clamp(style.radius.orZero * plan.scale, 0.0, max(0.0, side / 2))
      thickness = min(style.thickness.orZero * plan.scale, SPREAD_MOST)
      half = thickness / 2
    if side <= 0: return
    if style.ground.alpha > 0: plan.addRound(edges.toEdges, Kind.Box, radius, 0, style.ground)
    if thickness > 0 and style.border.alpha > 0: plan.addRound(
      toEdges(
        Box(
          left: edges.left - half,
          top: edges.top - half,
          right: edges.right + half,
          foot: edges.foot + half,
        )
      ),
      Kind.Border,
      if radius > 0: radius + half else: 0.0,
      thickness,
      style.border,
    )



  #[ Text ]#

  func bounds(
    steps: openArray[StepOutline],
    placing: Placing,
    reach: float,
    turn: tuple[cosine, sine: float] = (1.0, 0.0),
  ): Patch =
    ## Find pixels that letter can touch, by all its points, with ink that reaches so far past them.
    var
      (left, top, right, foot) = (Inf, Inf, -Inf, -Inf)
      (across, up) = (0, 0)
      is_part = false
    for step in steps:
      if step.kind == KindStep.Part:
        if not is_part: (across, up) = (0, 0)
        (across, up, is_part) = (across + step.x, up + step.y, true)
        continue
      is_part = false
      if step.kind == KindStep.None: continue
      var points = [(step.x, step.y), (step.x_first, step.y_first), (step.x_last, step.y_last)]
      if step.kind in {KindStep.Move, KindStep.Line}: points[1] = points[0]
      if step.kind != KindStep.Cubic: points[2] = points[0]
      for (x, y) in points:
        let
          (at_x, at_y) = (float(x + across) * placing.scale, -float(y + up) * placing.scale)
          (place_x, place_y) = (
            at_x * turn.cosine - at_y * turn.sine, at_x * turn.sine + at_y * turn.cosine
          )
        (left, right) = (min(left, place_x), max(right, place_x))
        (top, foot) = (min(top, place_y), max(foot, place_y))
    if left > right: return
    let (first, last) = (int(floor(left - reach)) - 1, int(ceil(right + reach)) + 2)
    result.left = first
    result.width = last - first
    result.top = int(floor(top - reach)) - 1
    result.height = int(ceil(foot + reach)) + 1 - result.top


  proc addLetters(
    plan: var Plan;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    colour: Colour;
    reach: float;
    moved: Place;
    sigma = 0.0;
  ) =
    ## Draw letters of line, or ring around each that reaches so far, or shadow so soft.
    ##   Runs for each letter of each frame: one look into table, and ink for new ones alone.
    if not (colour.alpha > 0) or line.letters.len == 0: return
    # No test on x86 reaches this, since number that is none turns to lowest whole one there.
    #   It turns to zero on ARM, so text would stand in corner of window.
    let moved = Place(x: moved.x.orZero, y: moved.y.orZero)
    if not (abs(x) + abs(y) + abs(moved.x) + abs(moved.y) < PLACE_SHOWN_MOST): return
    doAssert line.scale == plan.scale, "Line must be laid out for scale of window, i.e. `" &
        $plan.scale & "`; got one for `" & $line.scale & "`."
    let
      (size, scale) = (line.size, plan.scale)
      level = levelInk(colour.red.toShare, colour.green.toShare, colour.blue.toShare)
      tint = colour.toTint
      # What moves text takes it on from where it stands on screen, so that is rounded first.
      left = floor(x * scale * 64) / 64
      across = float32(moved.x * scale)
      baseline = int(floor(y * scale + 0.5)) + int(round(line.baseline * scale)) +
          int(floor(moved.y * scale + 0.5))
    for letter in line.letters:
      let
        # Browser adds this up in 32 bits, which says where letter between two quarters goes.
        quarters = int(floor((float32(left + letter.x * scale) + across + 0.125'f32) * 4))
        (at, quarter) = (floorDiv(quarters, 4), floorMod(quarters, 4))
        key = Key(
          kind: if sigma > 0: Kind.Shade elif reach > 0: Kind.Halo else: Kind.Letter,
          quarter: uint8(quarter),
          level: if sigma > 0: 0'u8 else: uint8(level),  # Shadow goes through no table.
          glyph: letter.glyph,
          face: faces[letter.face].digest,
          size: float32(size),
          amount: float32(if sigma > 0: sigma else: reach),
        )
      var tiles: Slice[int]
      if not plan.stores[Stay.Kept].find(key, tiles):
        let placing = Placing(
          scale: size / float(faces[letter.face].units), quarter: Quarter(quarter)
        )
        faces[letter.face].outline(letter.glyph, plan.outline)
        let patch = plan.outline.bounds(
          placing,
          if sigma > 0: float(sigma.reachSoft) + 1 else: reach
        )
        plan.pixels.setLen(patch.width * patch.height)
        if plan.pixels.len > 0:
          if sigma > 0: plan.area.inkShadow(patch, plan.outline, placing, sigma, plan.pixels)
          elif reach > 0:
            plan.area.inkHalo(patch, plan.outline, placing, reach, level, plan.pixels)
          else: plan.area.inkLetter(patch, plan.outline, placing, level, plan.pixels)
        tiles = plan.stores[Stay.Kept].keepPatch(key, patch, plan.pixels)
      plan.addTiles(Stay.Kept, tiles, at, baseline, tint)


  func rounded(place: float, is_whole: bool): tuple[at: int, quarter: Quarter] =
    ## Round place of letter to quarter of pixel, or to whole one.
    if is_whole: return (int(floor(place + 0.5)), Quarter(0))
    let quarters = int(floor(QUARTERS * place + 0.5))
    (floorDiv(quarters, QUARTERS), Quarter(floorMod(quarters, QUARTERS)))


  proc addTextTurned*(
    plan: var Plan;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    colour: Colour;
    turn: float;
    about: Place
  ) =
    ## Draw line of text turned about place, by so many degrees clockwise.
    ##   Runs for each letter: one look into table, and ink for new ones alone. Turn that goes on
    ##       inks each letter anew in each frame, so it is for mark or for few words.
    if not (colour.alpha > 0) or line.letters.len == 0: return
    if not (abs(x) + abs(y) + abs(about.x) + abs(about.y) < PLACE_SHOWN_MOST): return
    if not (abs(turn) < Inf): return
    if floorMod(turn, 360.0) == 0:  # Page leaves what turns by nothing where it stands.
      plan.addLetters(faces, line, x, y, colour, reach = 0, moved = Place())
      return
    doAssert line.scale == plan.scale, "Line must be laid out for scale of window, i.e. `" &
        $plan.scale & "`; got one for `" & $line.scale & "`."
    let
      (size, scale) = (line.size, plan.scale)
      turn = floorMod(turn, 360.0)
      level = levelInk(colour.red.toShare, colour.green.toShare, colour.blue.toShare)
      tint = colour.toTint
      (cosine, sine) = turn.sinesTurn
      (is_level, is_upright) = (sine.relaxed == 0, cosine.relaxed == 0)
      # Page sets corner of what it turns on whole pixel, and then place about which it turns.
      (left, top) = (floor(x * scale + 0.5), floor(y * scale + 0.5))
      # It counts way between both in 32 bits, where last bits of larger places are gone.
      (across, down) = (
        left + float32((about.x - x) * scale), top + float32((about.y - y) * scale)
      )
      baseline = top + round(line.baseline * scale)
    for letter in line.letters:
      let
        (way_x, way_y) = (left + letter.x * scale - across, baseline - down)
        # Browser sets letter at whole pixel across its line, where that line goes along axis.
        at_x = rounded(across + way_x * cosine - way_y * sine, is_whole = is_upright)
        at_y = rounded(down + way_x * sine + way_y * cosine, is_whole = is_level)
      var digest = 0'u64
      for value in [turn, float(at_y.quarter)]: digest.mix(value)
      let key = Key(
        kind: Kind.Letter,
        quarter: uint8(at_x.quarter),
        level: uint8(level),
        glyph: letter.glyph,
        face: faces[letter.face].digest,
        size: float32(size),
        path: digest,
      )
      var tiles: Slice[int]
      if not plan.stores[Stay.Moving].find(key, tiles):
        var placing = line.sizeAsked.toPlacing(faces[letter.face].units, (cosine, sine))
        (placing.quarter, placing.quarter_down) = (at_x.quarter, at_y.quarter)
        faces[letter.face].outline(letter.glyph, plan.outline)
        let patch = plan.outline.bounds(placing, 0, (cosine, sine))
        plan.pixels.setLen(patch.width * patch.height)
        if plan.pixels.len > 0:
          plan.area.inkLetter(patch, plan.outline, placing, level, plan.pixels)
        tiles = plan.stores[Stay.Moving].keepPatch(key, patch, plan.pixels)
      plan.addTiles(Stay.Moving, tiles, at_x.at, at_y.at, tint)


  proc addShade*(
    plan: var Plan;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    shadow: Shadow;
    moved = Place()
  ) =
    ## Draw shadow of each letter of line that stands there; add text itself after it.
    let sigma = shadow.blur.orZero * plan.scale / 2
    checkSoftness(sigma)
    plan.addLetters(
      faces, line, x, y, shadow.colour, reach = 0,
      Place(x: moved.x.orZero + shadow.x.orZero, y: moved.y.orZero + shadow.y.orZero), sigma
    )


  proc addText*(
    plan: var Plan;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    colour: Colour;
    moved = Place()
  ) =
    ## Draw line of text, by upper left corner of its box, and `moved` on from there.
    ##   Font faces and scale are those that `lay` took.
    plan.addLetters(faces, line, x, y, colour, reach = 0, moved)


  proc addHalo*(
    plan: var Plan;
    faces: openArray[FontFace];
    line: Line;
    x, y: float;
    colour: Colour;
    reach: float;
    moved = Place()
  ) =
    ## Draw ring around each letter of line, which reaches so far past it; add text itself after it.
    if reach > 0: plan.addLetters(faces, line, x, y, colour, reach * plan.scale, moved)



  #[ Lines ]#

  const  #  Bound how lines are cut, and what counts as one place.
    PAST_CUT = 1_024.0
      ## Set how far past its blocks line is cut.
      ##   Ends of side stand at quarter of pixel, and its slope has 16 bits, in browser too. So
      ##       side that ends near turns by first rule, and one that ends far off by second.
      ##   Edges of lines stood as near to true area with this one as with less, and nearer than
      ##       with more.
    PAST_FAR = 2.0^28
      ## Set how far past window line is cut, so numbers of 32 bits count its blocks.
    STEPS_PIXEL = 1024.0
      ## Count places of each pixel that digest tells apart.
      ##   Sum of place and way is rounded, so finer ones would take line that slid for new one.
    SPLIT_STEP = 0.4142
      ## Set at which share of step digest counts on to next one.
      ##   Half would do, but places of some grid can all stand there, as those of 1/2048 pixel.
      ##     Each would go up or down as it is rounded, so line that slid would be new.

  type Way = object  ## Define line or outline that is drawn, in pixels of screen.
    key: Key  ## Hold all that tells its ink from others, but for block.
    thick, miter: float
    alpha: float  ## Set how much its ink covers, where that holds alpha of its colour.
    is_closed: bool


  func addNear(points: var seq[Place]; a, b, least, most: Place) =
    ## Add way from one place to next, and bring what lies outside of box to its edge.
    ##   Each place outside goes to nearest one of box. So way inside stays as it is, and outline
    ##       runs around each place inside as often as before.
    ##   Way is parted where it crosses lines of edges, since it stays straight between them alone.
    ##   Of ways that go on along one edge, ends alone stay.
    var shares = [1.0, 1.0, 1.0, 1.0, 1.0]
    for i, (edge, at, length) in [
      (least.x, a.x, b.x - a.x), (most.x, a.x, b.x - a.x),
      (least.y, a.y, b.y - a.y), (most.y, a.y, b.y - a.y),
    ]:
      if length != 0 and (edge - at) / length > 0: shares[i] = min(1.0, (edge - at) / length)
    shares.sort
    for share in shares:
      let
        on_way = if share >= 1: b else: Place(
          x: a.x + share * (b.x - a.x), y: a.y + share * (b.y - a.y)
        )
        place = Place(x: clamp(on_way.x, least.x, most.x), y: clamp(on_way.y, least.y, most.y))
        last = points.high
      if last >= 1 and (
        (place.x in [least.x, most.x] and points[last].x == place.x and
            points[last-1].x == place.x) or
        (place.y in [least.y, most.y] and points[last].y == place.y and
            points[last-1].y == place.y)
      ): points[last] = place
      else: points.add place
      if share >= 1: return


  func bringNear(brought: var seq[Place], points: openArray[Place], near: Patch, past: float) =
    ## Cut way through points to box that stands so far past patch.
    ##   Runs for each point of each line that lacks ink, and adds most of them as they are.
    let
      least = Place(x: float(near.left) - past, y: float(near.top) - past)
      most = Place(x: float(near.left + near.width) + past, y: float(near.top + near.height) + past)
    brought.setLen(0)
    var is_inside_before = false
    for i, point in points:
      let is_inside = point.x >= least.x and point.x <= most.x and point.y >= least.y and
          point.y <= most.y
      if is_inside and (is_inside_before or i == 0): brought.add point
      else: brought.addNear(points[max(0, i-1)], point, least, most)
      is_inside_before = is_inside


  func corners(points: openArray[Place]): tuple[least, most: Place] =
    ## Find corners of box that holds each point.
    result = (Place(x: Inf, y: Inf), Place(x: -Inf, y: -Inf))
    for point in points:
      result.least = Place(x: min(result.least.x, point.x), y: min(result.least.y, point.y))
      result.most = Place(x: max(result.most.x, point.x), y: max(result.most.y, point.y))

  func toSteps(value: float): float = floor(value * STEPS_PIXEL + SPLIT_STEP)
    ## Count steps of digest up to place.


  func digest(points: openArray[Place]): uint64 =
    ## Mix places of line, counted from its corner.
    ##   Runs for each point of each frame, so one that shows again costs this alone.
    result = uint64(points.len)
    for point in points:
      for value in [point.x, point.y]:
        result = (result xor cast[uint64](int64(value.toSteps))) * 0x9e3779b97f4a7c15'u64
        result = result xor (result shr 29)


  proc ink(plan: var Plan, way: Way, patch: Patch) =
    ## Write ink of line that patch shows into `plan.pixels`.
    let
      reach = way.thick * max(1.0, way.miter) / 2
      room = (PLACE_MOST - float(max(patch.width, patch.height))) / 2 - 1
      own = Patch(width: patch.width, height: patch.height)
    plan.points_near.bringNear(plan.points, patch, min(max(PAST_CUT, reach + 2), room))
    for point in plan.points_near.mitems:
      point = Place(x: point.x - float(patch.left), y: point.y - float(patch.top))
    plan.pixels.setLen(patch.width * patch.height)
    # Closed line holds its first point twice, so its way back was cut too.
    let last = plan.points_near.high - ord(way.is_closed)
    if way.key.kind == Kind.Inside:
      plan.area.inkInside(own, plan.points_near.toOpenArray(0, last), plan.pixels)
    else: plan.area.inkLine(
      own, plan.points_near.toOpenArray(0, last), way.thick, way.miter, way.is_closed, plan.pixels,
      way.alpha
    )


  proc addWay(plan: var Plan; way: Way; region: Bounds; x, y: int; colour: Colour) =
    ## Draw line whose ink lies all in `region`, counted from that pixel of window.
    ##   Line that is new is inked as far as it shows, since it can have changed in next frame.
    ##   One that last frame drew elsewhere is inked in blocks, which serve wherever it slides to.
    ##     Block is inked whole, past edge of window too.
    ##     Cost: line is inked once more as it begins to slide. It is twice where both inks fill
    ##         store, which then forgets them.
    ##   Each pixel is that of ink of whole line, as far as line was not cut.
    let
      (wide, high) = (region.right - region.left, region.foot - region.top)
      cut = plan.cuts[^1]
      shown = Bounds(
        left: cut.left - x - region.left,
        top: cut.top - y - region.top,
        right: cut.right - x - region.left,
        foot: cut.foot - y - region.top,
      ).within(Bounds(right: wide, foot: high))
    if shown.isEmpty: return

    func patch(bounds: Bounds): Patch =
      ## Find pixels of box whose place is counted from corner of region.
      Patch(
        left: region.left + bounds.left,
        top: region.top + bounds.top,
        width: bounds.right - bounds.left,
        height: bounds.foot - bounds.top,
      )

    func key(across, down: int): Key =
      ## Name block of line.
      result = way.key
      (result.width, result.height) = (int32(across), int32(down))

    template store: untyped = plan.stores[Stay.Moving]
      ## Name where coverage of lines stays.

    # Draw what this line showed before, or what new one shows.
    let is_new = way.key.path notin plan.paths_before and way.key.path notin plan.paths
    plan.paths.incl way.key.path
    var
      tiles: Slice[int]
      key_shown = way.key
    for side in [shown.left, shown.top, shown.right, shown.foot]: key_shown.path.mix float(side)
    if not store.find(key_shown, tiles) and is_new:
      plan.ink(way, shown.patch)
      store.keepPatch(key_shown, shown.patch, plan.pixels)
    if store.find(key_shown, tiles):
      plan.addTiles(Stay.Moving, tiles, x, y, colour.toTint)
      return

    # Find which blocks show, since line goes on to other part of itself.
    let blocks = Bounds(
      left: shown.left div SIDE_BLOCK_LINE,
      top: shown.top div SIDE_BLOCK_LINE,
      right: (shown.right - 1) div SIDE_BLOCK_LINE + 1,
      foot: (shown.foot - 1) div SIDE_BLOCK_LINE + 1,
    )

    func toPixels(blocks: Bounds): Bounds =
      ## Give box of blocks in pixels, cut to region.
      Bounds(
        left: blocks.left * SIDE_BLOCK_LINE,
        top: blocks.top * SIDE_BLOCK_LINE,
        right: min(wide, blocks.right * SIDE_BLOCK_LINE),
        foot: min(high, blocks.foot * SIDE_BLOCK_LINE),
      )

    func at(across, down: int): Bounds =
      ## Give one block by its edges, counted in blocks.
      Bounds(left: across, top: down, right: across + 1, foot: down + 1)

    # Ink all blocks that lack it in one go, since each go walks whole line.
    var lack: Bounds
    for down in blocks.top..<blocks.foot:
      for across in blocks.left..<blocks.right:
        if not store.find(key(across, down), tiles): lack = lack.around(at(across, down))
    if not lack.isEmpty:
      let whole = lack.toPixels.patch
      plan.ink(way, whole)
      for down in lack.top..<lack.foot:
        for across in lack.left..<lack.right:
          if store.find(key(across, down), tiles): continue
          store.keepPart(key(across, down), at(across, down).toPixels.patch, whole, plan.pixels)

    # Draw what shows, in order that stands for every frame.
    for down in blocks.top..<blocks.foot:
      for across in blocks.left..<blocks.right:
        if store.find(key(across, down), tiles): plan.addTiles(
          Stay.Moving,
          tiles,
          x,
          y,
          colour.toTint
        )


  proc addPoints(
    plan: var Plan,
    points: openArray[Place],
    colour: Colour,
    kind: Kind,
    thickness: float,
    miter: float,
    is_closed: bool,
  ) =
    ## Draw line through points, or all within it.
    if not (colour.alpha > 0): return
    let
      thick = thickness * plan.scale
      is_thin = kind == Kind.Line and thick <= 1  # Its ink holds alpha of colour (`inkLine`).
      reach = if kind == Kind.Inside: 0.0 elif is_thin: 1.0 else: thick * max(1.0, miter) / 2
    if kind == Kind.Line: checkLine(thick, miter)
    plan.points.setLen(0)
    for point in points:
      let place = Place(x: point.x * plan.scale, y: point.y * plan.scale)
      if not (abs(place.x) < Inf and abs(place.y) < Inf): continue  # Canvas leaves it out too.
      plan.points.add place
    if plan.points.len < 2: return
    if is_closed: plan.points.add plan.points[0]

    # Cut what runs so far past window that no number of 32 bits counts its blocks.
    var (least, most) = plan.points.corners
    if max([-least.x, -least.y, most.x, most.y]) > PAST_FAR:
      swap(plan.points, plan.points_near)
      plan.points.bringNear(
        plan.points_near, Patch(width: plan.drawn.width, height: plan.drawn.height), PAST_FAR
      )
      (least, most) = plan.points.corners

    # Count everything from whole pixel at its corner, so line that moves by whole ones is kept.
    let (left, top) = (
      floor(least.x + SPLIT_STEP / STEPS_PIXEL), floor(least.y + SPLIT_STEP / STEPS_PIXEL)
    )
    for point in plan.points.mitems: point = Place(x: point.x - left, y: point.y - top)
    var path = plan.points.digest
    for value in [
      float(ord(kind)), thick, miter, float(ord(is_closed)), if is_thin: colour.alpha else: 1
    ]: path.mix(value)
    let way = Way(
      key: Key(kind: kind, amount: float32(thick), path: path),
      thick: thick,
      miter: miter,
      alpha: if is_thin: colour.alpha else: 1,
      is_closed: is_closed,
    )
    plan.addWay(
      way,
      Bounds(
        left: int(floor(toSteps(least.x - left) / STEPS_PIXEL - reach)) - 1,
        top: int(floor(toSteps(least.y - top) / STEPS_PIXEL - reach)) - 1,
        right: int(ceil(toSteps(most.x - left) / STEPS_PIXEL + reach)) + 1,
        foot: int(ceil(toSteps(most.y - top) / STEPS_PIXEL + reach)) + 1,
      ),
      int(left),
      int(top),
      if is_thin: colour.full else: colour,
    )


  proc addLine*(
    plan: var Plan,
    points: openArray[Place],
    colour: Colour,
    thickness = 1.0,
    miter = 4.0,
    is_closed = false,
  ) =
    ## Draw line through points, in pixels of layout.
    ##   Line that stays as it is, or moves by whole pixels of screen, is inked once.
    ##     What comes into sight as it moves is inked then, in blocks.
    if thickness > 0: plan.addPoints(points, colour, Kind.Line, thickness, miter, is_closed)


  proc addInside*(plan: var Plan, points: openArray[Place], colour: Colour) =
    ## Fill outline through points.
    plan.addPoints(points, colour, Kind.Inside, thickness = 0, miter = 0, is_closed = true)



  #[ Pictures and Groups ]#

  func addPicture*(plan: var Plan, picture: int, frame: FrameLaid) =
    ## Draw picture of that rank into box, over what was added before it.
    let
      box = frame.frameDrawn(plan.scale)
      shown = box.toBounds.within(plan.cuts[^1])
    if shown.isEmpty: return
    plan.cover(shown)
    plan.steps.add Step(act: Act.Picture, picture: picture, box: box, bounds: shown)


  proc beginCut*(plan: var Plan, frame: FrameLaid) =
    ## Cut what is added from here on to box; `cut` calls it.
    plan.cuts.add frame.frameDrawn(plan.scale).toBounds.within(plan.cuts[^1])

  func endCut*(plan: var Plan) = plan.cuts.setLen(plan.cuts.high)
    ## Go back to box before; `cut` calls it.


  proc beginFade*(plan: var Plan, share: float) =
    ## Draw what is added from here on apart; `fade` calls it.
    plan.groups.add plan.steps.len
    plan.steps.add Step(act: Act.Begin, first: plan.quads.len, share: share.toShare)


  proc endFade*(plan: var Plan) =
    ## Lay group that is open over what stands below it; `fade` calls it.
    let
      begun = plan.groups.pop
      (bounds, share) = (plan.steps[begun].bounds, plan.steps[begun].share)
    if bounds.isEmpty or share <= 0:
      # Take its quads back too, since step before it counts on from its own last one.
      plan.quads.setLen(plan.steps[begun].first)
      plan.steps.setLen(begun)
      return
    plan.steps.add Step(act: Act.Finish, share: share, bounds: bounds)
    plan.cover(bounds)
