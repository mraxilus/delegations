## Hold boxes, borders, lines and shadows to those that Chromium draws, and to laws of area.
##   Page of `pictures_page.nim` is authority; test of page draws each of its shapes.
##   Chromium drew thousands of random shapes too, which stand here as digest of their pixels.
##   Reference counts samples of each pixel by definition of each shape, so it shares no code.
##   Not covered: shape that two tiles of page share, and round box at some places, which page
##       itself draws otherwise there.

{.experimental: "strictFuncs".}

import std/[math, random, sequtils, unittest]

import ../../src/glazier/shapes
import ./[fixtures, pictures_page]


const  #  Fix samples.
  SAMPLES = 400  ## Count random shapes, and patches of them.
  SAMPLES_AREA = 60  ## Count random shapes of each kind that reference counts too.
  GRAIN = 8  ## Count samples along each side of pixel.
  STRAY_MEAN = 0.02  ## Bound how far pixels stand from their area, as mean over all of one kind.
  SHARE_FAR = 0.004
    ## Bound share of pixels that stand by quarter or more from their area.
    ##   Browser rounds heights of edges to quarter of pixel, so few of its pixels do.
  SIDE = 100  ## Set sides of patch that holds each random shape.
  WHOLE = Patch(width: SIDE, height: SIDE)
  MITER = 4.0  ## Set limit of joint that style sheets have by default.
  SHAPES = 4000  ## Count random shapes that canvas drew, one kind after other.
  LUT_DIGEST_BY_KIND: array[KindShape, Digest] = [
    Digest(0x98477bb0ce89ebf5'u64), Digest(0x1c0351ff26aab41a'u64), initDigest(),
    Digest(0xe47d388fdd7e9972'u64), Digest(0xbeb9463047456862'u64),
  ]
    ## Look up digest of all pixels of kind that Chromium 159.0.8154.112 drew, on 2026-12-31.
    ##   Borders are those of skia-python 144.1, since canvas starts them at other corner than page.
    ##   Script draws each shape at corner that it is drawn at here (`PROVENANCE.md`, Ink).
  SIDE_LARGE = 160  ## Set sides of patch that cuts larger shape.
  SHAPES_LARGE = 400  ## Count random shapes that are larger than patch.
  DIGEST_LARGE = Digest(0x72b85b23f42f8068'u64)
    ## Hold digest of patches of those, each on side of its shape, drawn likewise.
  SHAPES_ALIKE = 120  ## Count shapes most of whose edges are alike, of up to 3,200 points.
  DIGEST_ALIKE = Digest(0x4c5518e7c4363ced'u64)
    ## Hold digest of all pixels of those, which canvas drew.
  SHADOWS_SHARP = 800  ## Count random shadows of sharp boxes, each shown by patch in part.
  DIGEST_SHARP = Digest(0x4739d5990fa2a985'u64)
    ## Hold digest of those patches, which skia-python drew.
    ##   Half of those boxes stand between pixels, where style sheet puts none.
  SIDE_BOXES = 240  ## Set sides of patch that holds each box of page, with its shadow.
  BOXES = 1500  ## Count random boxes, borders and shadows that page drew by style sheet.
  LUT_DIGEST_BY_RANK = [  # Boxes, borders, shadows.
    Digest(0x3c45bf8470d03d38'u64), Digest(0xf699eb63a6fb8d64'u64), Digest(0x3d70aa1b5d5cd8b4'u64),
  ]
    ## Look up digest of all pixels of those.
  MITERS = [1.0, 1.25, 2, 4, 10]  ## List limits: first two cut even right angle.

type Drawn = object  ## Define shape by its lots.
  kind: KindShape
  box: Box
  amount: float
  miter = MITER
  is_closed: bool
  points: seq[Place]

var ROOM: Area  ## Hold room that each test inks in, so none depends on fresh one.


proc ink(area: var Area, one: Drawn, patch: Patch): seq[uint8] =
  ## Draw shape as page draws it.
  result = newSeq[uint8](patch.width * patch.height)
  case one.kind
  of KindShape.Box: area.inkBox(patch, one.box, result)
  of KindShape.Border: area.inkBorder(patch, one.box, one.amount, result)
  of KindShape.Shadow: area.inkShadow(patch, one.box, one.amount / 2, result)
  of KindShape.Line:
    area.inkLine(patch, one.points, one.amount, one.miter, one.is_closed, result)
  of KindShape.Inside: area.inkInside(patch, one.points, result)


func toDrawn(one: ShapePage): Drawn = Drawn(
  kind: one.kind, box: one.box, amount: one.amount, is_closed: one.is_closed, points: one.points
)
  ## Take shape that page drew.


proc draw(kind: KindShape): Drawn =
  ## Draw lots for shape of any size and place within whole patch.
  result = Drawn(kind: kind, amount: rand(0.3..9.0), is_closed: rand(1) == 0)
  let (left, top) = (rand(10.0..60.0), rand(10.0..60.0))
  result.box = Box(left: left, top: top, right: rand(left..90.0), foot: rand(top..90.0))
  let half = min(result.box.right - left, result.box.foot - top) / 2
  if rand(3) > 0: result.box.radius = rand(0.0..half)
  if kind == KindShape.Border: result.amount = max(0.3, rand(0.0..half))
  for _ in 1..rand(2..9): result.points.add Place(x: rand(5.0..95.0), y: rand(5.0..95.0))


func moved(one: Drawn; across, down: float): Drawn =
  ## Move shape.
  result = one
  result.box = Box(
    left: one.box.left + across,
    top: one.box.top + down,
    right: one.box.right + across,
    foot: one.box.foot + down,
    radius: one.box.radius,
  )
  for point in result.points.mitems: point = Place(x: point.x + across, y: point.y + down)


func isIn(box: Box; x, y: float): bool =
  ## Tell whether point lies in box, by definition of its corners.
  if x notin box.left..box.right or y notin box.top..box.foot: return false
  let
    across = max(0, max(box.left + box.radius - x, x - box.right + box.radius))
    down = max(0, max(box.top + box.radius - y, y - box.foot + box.radius))
  across * across + down * down <= box.radius * box.radius


func isIn(points: openArray[Place]; x, y: float): bool =
  ## Tell whether outline runs around point, by crossings of ray to its right.
  var winding = 0
  for i, a in points:
    let b = points[(i+1) mod points.len]
    if (a.y <= y) == (b.y <= y): continue
    if a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x) > x: winding += (if b.y > a.y: 1 else: -1)
  winding != 0


func area(one: Drawn): seq[float] =
  ## Count share of each pixel that shape covers.
  result = newSeq[float](SIDE * SIDE)
  let inner = Box(
    left: one.box.left + one.amount,
    top: one.box.top + one.amount,
    right: one.box.right - one.amount,
    foot: one.box.foot - one.amount,
    radius: max(0, one.box.radius - one.amount),
  )
  for i, share in result.mpairs:
    for j in 0 ..< GRAIN * GRAIN:
      let
        x = float(i mod SIDE) + (float(j mod GRAIN) + 0.5) / GRAIN
        y = float(i div SIDE) + (float(j div GRAIN) + 0.5) / GRAIN
        is_in = case one.kind
          of KindShape.Border: one.box.isIn(x, y) and not inner.isIn(x, y)
          of KindShape.Inside: one.points.isIn(x, y)
          else: one.box.isIn(x, y)
      share += float(ord(is_in)) / (GRAIN * GRAIN)


proc drawPoints(lots: var Lots): seq[tuple[x, y: int]] =
  ## Draw lots for points, in parts of 1/64 of pixel.
  ##   Some pieces are level or upright, and some points are doubled, or go straight back or on.
  ##   One outline in four is rectangle, or stands so close to one that its last corner strays.
  ##     Some of those have point on side, and some have all their points at one place.
  type At = tuple[x, y: int]  #  Define point in 1/64 of pixel.

  template place(): At =
    ## Draw point.
    let x = 320 + lots.next(5760)
    (x, 320 + lots.next(5760))

  if lots.next(3) == 0:
    let
      a: At = place()
      b: At = place()
    result = @[a, (b.x, a.y), b, (a.x, b.y)]
    if lots.next(1) == 1: result[3].x += lots.next(20)
    if lots.next(1) == 1: result.add a
    let rank = lots.next(7)
    if rank < 3:
      let (before, after) = (result[rank], result[rank+1])
      result.insert(((before.x + after.x) div 2, (before.y + after.y) div 2), rank + 1)
    elif rank == 3: result = @[a, a, a, a]
    return
  result.add place()
  for i in 0 ..< 2 + lots.next(6):
    let after: At = place()
    result.add case lots.next(9)
      of 0: (after.x, result[^1].y)
      of 1: (result[^1].x, after.y)
      of 2: result[^1]
      of 3: result[max(0, i-1)]
      of 4:
        if i == 0: after
        else:
          let (a, b) = (result[^2], result[^1])
          (b.x + ashr(b.x - a.x, 1), b.y + ashr(b.y - a.y, 1))
      else: after


proc drawAny(lots: var Lots, kind: KindShape): Drawn =
  ## Draw lots for shape, in order of script that has Skia draw it, in parts of 1/64 of pixel.
  ##   Some boxes are thinner than pixel, and some borders and lines as thick as pixel or radius.
  ##   Half of all stand off those parts by some thousandths of pixel.
  let (left, top, thin) = (640 + lots.next(3200), 640 + lots.next(3200), lots.next(5))
  var (width, height) = (128 + lots.next(1920), 128 + lots.next(1920))
  if thin in [0, 2]: width = 1 + width mod 100
  if thin in [1, 2]: height = 1 + height mod 100
  let
    half = min(width, height) div 2
    corner = lots.next(3)
    radius = if corner == 0: 0 elif corner == 1: half else: lots.next(half)
  var amount = 20 + lots.next(400)
  let same = lots.next(5)
  if same == 0: amount = 64
  elif same == 1 and radius > 0: amount = if kind == KindShape.Line: min(radius, 420) else: radius
  let miter = MITERS[lots.next(4)]
  if miter == MITERS[^1]: amount = 20 + amount mod 108  # So point of joint stays on canvas.
  result = Drawn(kind: kind, amount: amount / 64, miter: miter, is_closed: lots.next(1) == 1)
  let
    points = lots.drawPoints
    is_off = lots.next(1) == 1
    strayed = lots.next(15) / 1000
    off = if is_off: strayed else: 0
  for (x, y) in points: result.points.add Place(x: x / 64 + off, y: y / 64 + off)
  result.box = Box(
    left: left / 64 + off,
    top: top / 64 + off,
    right: left / 64 + off + width / 64,
    foot: top / 64 + off + height / 64,
    radius: radius / 64,
  )


randomize(0)



suite "Internal: Shapes":
  test "a box, a border, a line and a shadow are those of the page in every pixel":
    var counts: array[KindShape, int]
    for one in SHAPES_PAGE:
      inc counts[one.kind]
      checkpoint $one.kind & " of " & $one.amount & " with radius " & $one.box.radius
      let
        whole = ROOM.ink(one.toDrawn, WHOLE)
        page = one.pixels.toBytes
      var is_same = page.len == one.patch.width * one.patch.height
      for i, pixel in page:
        let
          (x, y) = (one.patch.left + i mod one.patch.width, one.patch.top + i div one.patch.width)
        is_same = is_same and pixel == whole[y*SIDE+x]
      check is_same
    check counts.allIt(it >= 1)


  test "thousands of random shapes have the pixels that Chromium gives them":
    var
      digests: array[KindShape, Digest]
      lots = initLots()
    for digest in digests.mitems: digest = initDigest()
    for i in 0..<SHAPES:
      let one = lots.drawAny(
        [KindShape.Box, KindShape.Border, KindShape.Line, KindShape.Inside][i mod 4]
      )
      digests[one.kind].add ROOM.ink(one, WHOLE)
    check digests == LUT_DIGEST_BY_KIND


  test "a full patch on the side of a large shape has the pixels that Chromium gives it":
    const side = 64 * 1200  # Skia cuts hairline in halves until each is 511 pixels long at most.
    type At = tuple[x, y: int]  #  Define point in 1/64 of pixel.
    var
      digest = initDigest()
      lots = initLots()
    template place(): At =
      ## Draw point, in parts of 1/64 of pixel, as script does.
      let x = lots.next(side)
      (x, lots.next(side))
    for i in 0..<SHAPES_LARGE:
      let
        a: At = place()
        b: At = place()
        (left, top) = (min(a.x, b.x), min(a.y, b.y))
        (width, height) = (1 + abs(a.x - b.x), 1 + abs(a.y - b.y))
        is_thin = lots.next(1) == 1
        amount = if is_thin: 20 + lots.next(44) else: 64 + lots.next(384)
        radius = lots.next(min(width, height) div 2)
      var one = Drawn(
        kind: [KindShape.Box, KindShape.Border, KindShape.Line, KindShape.Inside][i mod 4],
        box: Box(
          left: left / 64,
          top: top / 64,
          right: (left + width) / 64,
          foot: (top + height) / 64,
          radius: radius / 64,
        ),
        amount: amount / 64,
        miter: MITER,
      )
      var points = @[a, b]
      for _ in 1..lots.next(3): points.add place()
      for (x, y) in points: one.points.add Place(x: x / 64, y: y / 64)

      # Patch stands around place on side of shape.
      let
        share = lots.next(64)
        at: At =
          if one.kind in [KindShape.Line, KindShape.Inside]:
            (a.x + floorDiv((b.x - a.x) * share, 64), a.y + floorDiv((b.y - a.y) * share, 64))
          elif lots.next(1) == 1: (left, top + height * share div 64)
          else: (left + width * share div 64, top)
        (across, down) = (lots.next(SIDE_LARGE - 1), lots.next(SIDE_LARGE - 1))
      digest.add ROOM.ink(
        one,
        Patch(
          left: at.x div 64 - across,
          top: at.y div 64 - down,
          width: SIDE_LARGE,
          height: SIDE_LARGE,
        )
      )
    check digest == DIGEST_LARGE


  test "a box, a border and a shadow of any style sheet have the pixels of the page":
    var
      digests: array[3, Digest]
      lots = initLots()
    for digest in digests.mitems: digest = initDigest()
    for i in 0..<BOXES:
      let
        (width, drawn) = (2 + lots.next(98), 2 + lots.next(98))
        height = if lots.next(5) == 0: width else: drawn  # Some are squares, and so circles.
        least = min(width, height)
        corner = lots.next(3)
      var one = Drawn(kind: [KindShape.Box, KindShape.Border, KindShape.Shadow][i mod 3])
      let radius =
        if corner == 0: 0.0 elif corner == 1: least / 2 else: lots.next(least) / 2
      one.amount =
        if one.kind == KindShape.Border: float(1 + lots.next(min(8, least div 2) - 1))
        else: lots.next(80) / 2
      # Page draws each at 16 px of its tile, and shadow further in, which its place never changes.
      let start = if one.kind == KindShape.Shadow and one.amount >= 1: 76.0 else: 16.0
      one.box = Box(
        left: start,
        top: start,
        right: start + float(width),
        foot: start + float(height),
        radius: radius,
      )
      digests[i mod 3].add ROOM.ink(one, Patch(width: SIDE_BOXES, height: SIDE_BOXES))
    check digests == LUT_DIGEST_BY_RANK


  test "a patch of a shadow of a sharp box has the pixels that Skia itself gives it":
    var
      digest = initDigest()
      lots = initLots()
    for _ in 1..SHADOWS_SHARP:
      let grain = if lots.next(1) == 1: 64 else: 1
      template side(most: int): int = (1 + lots.next(most * 64 div grain)) * grain
        ## Draw place or side, in parts of 1/64 of pixel.
      let
        (left, top) = (side(60), side(60))
        (width, height) = (side([12, 60, 300][lots.next(2)]), side([12, 60, 300][lots.next(2)]))
      var sigma = (22 + lots.next([1, 8, 20][lots.next(2)] * 64)) / 64
      if lots.next(3) == 0: sigma = (1 + lots.next(20)) / 64  # Such blur shows on sharp box too.
      let (across, down) = (lots.next(100 + width div 64) - 50, lots.next(100 + height div 64) - 50)
      digest.add ROOM.ink(
        Drawn(
          kind: KindShape.Shadow,
          amount: 2 * sigma,
          box: Box(
            left: left / 64, top: top / 64, right: (left + width) / 64, foot: (top + height) / 64
          ),
        ),
        Patch(left: across, top: down, width: SIDE, height: SIDE),
      )
    check digest == DIGEST_SHARP


  test "a shape whose edges are alike has the pixels that Chromium gives it":
    type At = tuple[x, y: int]  #  Define point in 1/64 of pixel.
    var
      digest = initDigest()
      lots = initLots()
    for i in 0..<SHAPES_ALIKE:
      var places: seq[At]
      for _ in 1 .. 3 + lots.next(12):
        let x = 320 + lots.next(5760)
        places.add (x, 320 + lots.next(5760))
      let
        count = 100 shl lots.next(5)
        way = lots.next(2)  # Points go to any place, round and round, or back and forth.
      var one = Drawn(
        kind: if i mod 3 == 0: KindShape.Line else: KindShape.Inside, amount: 2.5, miter: MITER
      )
      for j in 0..<count:
        let at =
          if way == 0: lots.next(places.high)
          elif way == 1 or (j div places.len) mod 2 == 0: j mod places.len
          else: places.high - j mod places.len
        one.points.add Place(x: places[at].x / 64, y: places[at].y / 64)
      digest.add ROOM.ink(one, WHOLE)
    check digest == DIGEST_ALIKE


  test "used room gives the pixels of new room":
    for i in 1..SAMPLES:
      let one = draw(KindShape(i mod (ord(KindShape.high) + 1)))
      var fresh: Area
      check ROOM.ink(one, WHOLE) == fresh.ink(one, WHOLE)


  test "a patch shows what the whole shape shows there":
    for i in 1..SAMPLES:
      let
        one = draw(KindShape(i mod (ord(KindShape.high) + 1)))
        whole = ROOM.ink(one, WHOLE)
        patch = Patch(
          left: rand(-20..90), top: rand(-20..90), width: rand(1..50), height: rand(1..50)
        )
        part = ROOM.ink(one, patch)
      var is_same = true
      for j, pixel in part:
        let (x, y) = (patch.left + j mod patch.width, patch.top + j div patch.width)
        if x in 0..<SIDE and y in 0..<SIDE:
          is_same = is_same and pixel == whole[y*SIDE+x]
      check is_same


  test "a shape moved by whole pixels keeps its pixels":
    for i in 1..SAMPLES:
      # Sides of line are rounded at its place, so few of its pixels can part.
      var one = draw([KindShape.Box, KindShape.Border, KindShape.Inside, KindShape.Shadow][i and 3])
      # Places in 1/64 of pixel stay exact wherever they stand.
      template grain(x: float): float = round(x * 64) / 64
        ## Round place to 1/64 of pixel.
      one.amount = grain(one.amount)
      one.box = Box(
        left: grain(one.box.left),
        top: grain(one.box.top),
        right: grain(one.box.right),
        foot: grain(one.box.foot),
        radius: grain(one.box.radius),
      )
      for point in one.points.mitems: point = Place(x: grain(point.x), y: grain(point.y))
      let (across, down) = (rand(-3000..3000), rand(-3000..3000))
      check ROOM.ink(one, WHOLE) == ROOM.ink(
        one.moved(float(across), float(down)),
        Patch(left: across, top: down, width: SIDE, height: SIDE),
      )


  test "a shape as large as places allow keeps the pixels of its end":
    for (kind, radius) in [
      (KindShape.Border, 0.0), (KindShape.Line, 0.0), (KindShape.Inside, 0.0),
      (KindShape.Shadow, 0.0), (KindShape.Shadow, 12.0),
    ]:
      for is_upright in [false, true]:
        var ends: array[2, seq[uint8]]
        for i, start in [-PLACE_MOST, PLACE_MOST - 200]:
          let
            (least, most) =
              if is_upright: (Place(x: 10, y: start), Place(x: 60, y: PLACE_MOST - 50))
              else: (Place(x: start, y: 10), Place(x: PLACE_MOST - 50, y: 60))
            corner = int(PLACE_MOST) - SIDE
            patch =
              if is_upright: Patch(top: corner, width: SIDE, height: SIDE)
              else: Patch(left: corner, width: SIDE, height: SIDE)
          var one = Drawn(kind: kind, amount: 3, is_closed: true)
          one.box =
            Box(left: least.x, top: least.y, right: most.x, foot: most.y, radius: radius)
          one.points = @[
            least, Place(x: most.x, y: least.y), most, Place(x: least.x, y: most.y),
          ]
          ends[i] = ROOM.ink(one, patch)
        check ends[0] == ends[1]
        check ends[0].anyIt(it == 0) and ends[0].anyIt(it == 255)


  test "a patch of a shadow takes room for itself alone, however round its box is":
    for (side, radius) in [(8_000.0, 3_000.0), (60_000.0, 25_000.0)]:
      let
        start = -PLACE_MOST
        # Corner of box is quarter of circle, which patch meets halfway round.
        at = int(start + radius * (1 - sqrt(0.5))) - 20
      var
        fresh: Area
        pixels: array[40*40, uint8]
      let used = getOccupiedMem()
      fresh.inkShadow(
        Patch(left: at, top: at, width: 40, height: 40),
        Box(left: start, top: start, right: start + side, foot: start + side, radius: radius),
        4,
        pixels,
      )
      check getOccupiedMem() - used < 1_000_000
      check pixels[0] == 0 and pixels[^1] == 255
      for i in 1..<40: check pixels[i*41] >= pixels[(i-1)*41]  # It darkens towards middle of box.


  test "a box takes no radius past half its side, and inks nothing where it has no width":
    for kind in [KindShape.Box, KindShape.Border, KindShape.Shadow]:
      var one = Drawn(kind: kind, amount: 4)
      one.box = Box(left: 30, top: 30, right: 60, foot: 50, radius: 10)
      let half = ROOM.ink(one, WHOLE)
      for radius in [10.5, 15, 1e9, Inf]:
        one.box.radius = radius
        check ROOM.ink(one, WHOLE) == half
      one.box.radius = 0
      let sharp = ROOM.ink(one, WHOLE)
      one.box.radius = -5
      check ROOM.ink(one, WHOLE) == sharp
      for (right, foot) in [(30.0, 50.0), (60.0, 30.0), (20.0, 50.0), (60.0, 20.0)]:
        one.box = Box(left: 30, top: 30, right: right, foot: foot, radius: 3)
        check ROOM.ink(one, WHOLE).allIt(it == 0)


  test "a pixel holds the share of it that lies inside":
    for kind in [KindShape.Box, KindShape.Border, KindShape.Inside]:
      var sum, count, count_far = 0.0
      for _ in 1..SAMPLES_AREA:
        var one = draw(kind)
        if kind == KindShape.Border: one.amount = max(1.01, one.amount)  # Not hairline.
        if kind == KindShape.Inside and one.points.len < 3: continue
        let
          inked = ROOM.ink(one, WHOLE).mapIt(float(it) / 255)
          area = one.area
        for j, share in area:
          if share == 0 and inked[j] == 0: continue
          sum += abs(share - inked[j])
          count += 1
          if abs(share - inked[j]) > 0.25: count_far += 1
      check sum <= STRAY_MEAN * count
      check count_far <= SHARE_FAR * count
      check count > 10_000


  test "the outside of a box holds what the box leaves, out to each side of the patch":
    var
      pixels = newSeq[uint8](SIDE * SIDE)
      sum, count, count_far = 0.0
    for _ in 1..SAMPLES_AREA:
      let
        box = draw(KindShape.Box).box
        taken = ROOM.ink(Drawn(kind: KindShape.Box, box: box), WHOLE)
      ROOM.inkOutside(WHOLE, box, pixels)
      for j, share in pixels:
        if share == 255 and taken[j] == 0: continue
        let apart = abs(255 - int(share) - int(taken[j])) / 255
        sum += apart
        count += 1
        if apart > 0.25: count_far += 1
    check sum <= STRAY_MEAN * count
    check count_far <= SHARE_FAR * count
    check count > 10_000
    for (left, light) in [(-400, 255'u8), (40, 0'u8), (500, 255'u8)]:
      ROOM.inkOutside(
        Patch(left: left, top: 40, width: SIDE, height: SIDE),
        Box(right: 180, foot: 180, radius: 20),
        pixels,
      )
      check pixels.allIt(it == light)


  test "a line covers what stands within half its thickness, and nothing far from it":
    for _ in 1..SAMPLES:
      var one = draw(KindShape.Line)
      one.amount = rand(1.6..9.0)
      let inked = ROOM.ink(one, WHOLE)
      for j, pixel in inked:
        let (x, y) = (float(j mod SIDE) + 0.5, float(j div SIDE) + 0.5)
        var nearest = Inf  # Hold distance to nearest point of line.
        for i in 0 .. one.points.high - ord(not one.is_closed):
          let
            (a, b) = (one.points[i], one.points[(i+1) mod one.points.len])
            (dx, dy) = (b.x - a.x, b.y - a.y)
            length = hypot(dx, dy)
            along = ((x - a.x) * dx + (y - a.y) * dy) / length
            aside = abs((x - a.x) * dy - (y - a.y) * dx) / length
            (over_x, over_y) = (
              x - a.x - dx * clamp(along / length, 0, 1),
              y - a.y - dy * clamp(along / length, 0, 1),
            )
          nearest = min(nearest, hypot(over_x, over_y))
          # Pixel reaches 0.71 from its middle, and edge can take fifth of pixel beside it.
          if along in 1.0 .. length - 1.0 and aside < one.amount / 2 - 1: check pixel >= 200
        if nearest > MITER * one.amount / 2 + 1: check pixel == 0


  test "a hairline inks less as it is thinner, and a line of one point inks nothing":
    for _ in 1..SAMPLES:
      var one = draw(KindShape.Line)
      one.points.setLen(2)  # Longer line lies over itself at its joints.
      one.is_closed = false
      one.amount = 1
      let full = ROOM.ink(one, WHOLE)
      one.amount = 0.5
      let half = ROOM.ink(one, WHOLE)
      check zip(full, half).allIt(it[1] <= it[0])
      let share = half.mapIt(float(it)).sum / full.mapIt(float(it)).sum
      check share in 0.45..0.55
      check full.anyIt(it > 0)
      one.points.setLen(1)
      for amount in [0.5, 3.0]:
        one.amount = amount
        check ROOM.ink(one, WHOLE).allIt(it == 0)


  test "a thin line of a clear colour covers more where it goes back over itself":
    # Page lays each part over one before it, so each covers its share of what is left to see.
    var there, back, both: array[SIDE*SIDE, uint8]
    for alpha in [1.0, 0.85, 0.5, 0.3, 0.1]:
      for thickness in [1.0, 0.6]:
        for _ in 1..SAMPLES_AREA:
          let (a, b) = (
            Place(x: rand(5.0..95.0), y: rand(5.0..95.0)),
            Place(x: rand(5.0..95.0), y: rand(5.0..95.0)),
          )
          ROOM.inkLine(WHOLE, [a, b], thickness, MITER, false, there, alpha)
          ROOM.inkLine(WHOLE, [b, a], thickness, MITER, false, back, alpha)
          ROOM.inkLine(WHOLE, [a, b], thickness, MITER, true, both, alpha)
          var apart = 0.0
          for i, share in both:
            let left = (255 - float(there[i])) * (255 - float(back[i])) / 255
            apart = max(apart, abs(255 - left - float(share)))
          check apart < 2


  test "a line of a clear colour covers its share of what one of a full colour does":
    var full, clear: array[SIDE*SIDE, uint8]
    for thickness in [0.4, 1.0, 1.5, 6.0]:
      for _ in 1..SAMPLES_AREA:
        let
          points = [
            Place(x: rand(5.0..95.0), y: rand(5.0..95.0)),
            Place(x: rand(5.0..95.0), y: rand(5.0..95.0)),
          ]
          alpha = rand(0.0..1.0)
        ROOM.inkLine(WHOLE, points, thickness, MITER, false, full)
        ROOM.inkLine(WHOLE, points, thickness, MITER, false, clear, alpha)
        var apart = 0.0
        for i, share in clear: apart = max(apart, abs(float(share) - alpha * float(full[i])))
        check apart < 2


  test "a border of a clear colour covers its share, and more where parts of a thin one meet":
    # Page lays each part of border of one pixel over one before it, as it does for thin line.
    var full, clear: array[SIDE*SIDE, uint8]
    for thickness in [1.0, 2.5]:
      for _ in 1..SAMPLES_AREA:
        let
          box = Box(
            left: rand(5.0..20.0),
            top: rand(5.0..20.0),
            right: rand(60.0..95.0),
            foot: rand(60.0..95.0),
            radius: rand(4.0..15.0),
          )
          alpha = rand(0.2..0.8)
        ROOM.inkBorder(WHOLE, box, thickness, full)
        ROOM.inkBorder(WHOLE, box, thickness, clear, alpha)
        var (apart, count_more) = (0.0, 0)
        for i, share in clear:
          let more = float(share) - alpha * float(full[i])
          apart = max(apart, if thickness > 1: abs(more) else: -more)
          count_more += int(more > 2)
        check apart < 2
        check (count_more > 0) == (thickness == 1)


  test "a shadow keeps the ink of its box, and a box with no blur is itself":
    for _ in 1..SAMPLES:
      var one = draw(KindShape.Shadow)
      # Sides stand between pixels, since formula of long sharp box rounds each to whole one.
      let (left, top) = (rand(30..60), rand(30..60))
      one.box = Box(
        left: float(left),
        top: float(top),
        right: float(rand(left + 4 .. 70)),
        foot: float(rand(top + 4 .. 70)),
        radius: float(rand(0..2)),
      )
      let
        soft = ROOM.ink(one, WHOLE).mapIt(float(it)).sum
        sides = 2 * (one.box.right - one.box.left + one.box.foot - one.box.top)
        # Under blur of 1 px at most, formula of sharp box adds edge outside, and takes none inside.
        edge = if one.box.radius == 0 and one.amount <= 1: 44 * sides else: 0.0
      one.amount = 0
      let sharp = ROOM.ink(one, WHOLE)
      check abs(soft - sharp.mapIt(float(it)).sum) <= 0.01 * soft + 120 + edge
      one.kind = KindShape.Box
      check sharp == ROOM.ink(one, WHOLE)


  test "a wrong call stops the program, and names what it got":
    var pixels = newSeq[uint8](SIDE * SIDE)
    let box = Box(left: 10, top: 10, right: 40, foot: 40)
    expectStop "got `10` by `0`": ROOM.inkBox(Patch(width: 10), box, pixels)
    expectStop "got `-10` by `5`": ROOM.inkBox(Patch(width: -10, height: 5), box, pixels)
    expectStop "Patch of `10` by `5` must take as many pixels; got `10000`":
      ROOM.inkBox(Patch(width: 10, height: 5), box, pixels)
    expectStop "must take as many pixels; got `0`":  # Product is zero in 32 bits.
      ROOM.inkShadow(Patch(width: 65_536, height: 65_536), box, 2, pixels.toOpenArray(0, -1))
    expectStop "Border must have thickness; got `0.0`": ROOM.inkBorder(WHOLE, box, 0, pixels)
    expectStop "Line must have thickness, and `32767.0` pixels at most; got `-1.0`":
      ROOM.inkLine(WHOLE, [Place(), Place(x: 9)], -1, MITER, false, pixels)
    expectStop "got `81.0`": ROOM.inkShadow(WHOLE, box, 81, pixels)

    # Place that window never has stops program too, before it costs time.
    for wrong in [32_768.0, -1e9, NaN, Inf]:
      expectStop "Shape must stand within `32767.0` pixels; got place `" & $wrong & "`":
        ROOM.inkBox(WHOLE, Box(left: wrong, right: wrong + 9, foot: 9), pixels)
      expectStop "got place `1.0`, `" & $wrong & "`":
        ROOM.inkLine(WHOLE, [Place(), Place(x: 1, y: wrong)], 1, MITER, false, pixels)
      if wrong != wrong or wrong > 0:
        expectStop "got `" & $wrong & "`": ROOM.inkLine(WHOLE, [], wrong, 1, false, pixels)
    expectStop "Joint must reach `32767.0` pixels at most; got `miter` of `1000000.0`":
      ROOM.inkLine(WHOLE, [], 2, 1e6, false, pixels)
    expectStop "Patch must stand within `32767.0` pixels; got `0`, `-40000`":
      ROOM.inkBox(Patch(top: -40_000, width: SIDE, height: SIDE), box, pixels)
    expectStop "Patch must stand within `32767.0` pixels; got `32768`, `0`":
      ROOM.inkBox(Patch(left: 32_768, width: SIDE, height: SIDE), box, pixels)
