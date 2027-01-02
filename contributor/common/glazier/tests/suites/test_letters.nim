## Hold letters to those that Chromium draws, and to laws that any size and place keeps.
##   Page of `pictures_page.nim` is authority; test of page cites letter that it drew.
##   Page drew random letters too, of face that script made, which stand here as digest of pixels.
##   Letters of font faces that ship were held against page by hand (`PROVENANCE.md`, Ink).

{.experimental: "strictFuncs".}

import std/[math, random, sequtils, unittest]

import ../../src/glazier/letters
import ./[fixtures, pictures_page]


const  #  Fix samples.
  SAMPLES = 200  ## Count random letters, each with place and size of its own.
  PATCHES = 400  ## Count patches that are held against letter inked at once.
  SIZE_LEAST = 6.0  ## Bound size of random letter, in pixels for each em square.
  SIZE_MOST = 90.0
  WHOLE = Patch(left: -30, top: -120, width: 160, height: 160)
    ## Hold each random letter, its halo and its shadow.

const  #  Fix random letters that page drew too.
  LETTERS_LOTS = 1600  ## Count them; one is quadratic and next one cubic, and each third is halo.
    ##   Page drew shadow of each other one too.
  LUT_DIGEST_BY_FORM: array[KindLetter, array[2, Digest]] = [  # Quadratic one, then cubic one.
    [Digest(0x44cdc93f309c452c'u64), Digest(0xa13d7d9aa86986e4'u64)],
    [Digest(0x8c3a6991a5683dd7'u64), Digest(0xcffb977818e8bb3e'u64)],
    [Digest(0x12ef88702875b5a0'u64), Digest(0x6f5bb227c9b3e4a4'u64)],
  ]
    ## Look up digest of all pixels of form that Chromium 159.0.8154.112 drew, on 2026-12-31.
  PATCH_LOTS = Patch(left: -8, top: -60, width: 84, height: 84)
    ## Set what page was cut to for each letter.

const  #  Fix random letters that page turned.
  LETTERS_TURNED = 400  ## Count them; one is quadratic and next one cubic.
  QUARTERS_TURNED_EACH = 8  ## Turn each letter of so many by quarters of circle alone.
  SIZES_TURNED = [16.0, 11.0, 17.25, 20.5]
  UNITS_TURNED = 1024  ## Count units of font face that script made.
  DIGESTS_TURNED = [Digest(0x17f0c470f4ed13bb'u64), Digest(0x5174da29201f1c48'u64)]
    ## Hold digest of all pixels that Chromium 159.0.8154.112 drew, on 2027-01-02.
  PATCH_TURNED = Patch(left: -42, top: -42, width: 84, height: 84)

var ROOM: Area  ## Hold room that each test inks in, so none depends on fresh one.

let ROOM_LOTS = newSeq[uint8](PATCH_LOTS.width * PATCH_LOTS.height)  ## Hold pixels of empty patch.


proc isEqual(ours, page: seq[uint8]; patch: Patch): bool =
  ## Tell whether pixels are equal, and name first that is not.
  for i, one in ours:
    if one != page[i]:
      echo "    Pixel ", i mod patch.width, ", ", i div patch.width, " is ", one, ", not ", page[i]
      return false
  true


proc ink(area: var Area, one: LetterPage, patch: Patch): seq[uint8] =
  ## Draw letter as page drew it.
  result = newSeq[uint8](patch.width * patch.height)
  let
    placing = Placing(
      scale: one.size / UNITS,
      quarter: one.quarter,
      is_turned: one.is_turned,
    )
    level = levelInk(one.ink[0], one.ink[1], one.ink[2])
    outline = OUTLINES[one.shape]
  case one.kind
  of KindLetter.Fill: area.inkLetter(patch, outline, placing, level, result)
  of KindLetter.Halo: area.inkHalo(patch, outline, placing, one.amount / 2, level, result)
  of KindLetter.Shadow: area.inkShadow(patch, outline, placing, one.amount / 2, result)


proc draw(kind: KindLetter): LetterPage =
  ## Draw lots for letter of any size, at any quarter.
  LetterPage(
    shape: Shape(rand(ord(Shape.high))),
    kind: kind,
    size: rand(SIZE_LEAST..SIZE_MOST),
    quarter: rand(0..3),
    is_turned: rand(4) == 0,
    amount: rand(1.0..8.0),
  )

type At = tuple[x, y: int]  ## Define place in units of font face.


func draw(lots: var Lots, most: int): At =
  ## Draw lots for point.
  let x = lots.next(most)
  (x, lots.next(most) - most div 4)


proc add(outline: var seq[StepOutline]; kind: KindStep; a, b, until: At) =
  ## Add step, where quadratic one takes first point alone.
  let (x, y) = (int16(until.x), int16(until.y))
  outline.add case kind
    of KindStep.Move: move(x, y)
    of KindStep.Cubic: cubic(int16(a.x), int16(a.y), int16(b.x), int16(b.y), x, y)
    of KindStep.Quadratic: quadratic(int16(a.x), int16(a.y), x, y)
    else: line(x, y)


proc drawLetter(lots: var Lots, is_cubic: bool, most: int): seq[StepOutline] =
  ## Draw lots for outline, in order of script that made font face of page.
  ##   Some points are doubled, some curves lie on one line or have cusp.
  ##   One letter in five is oval, which is convex.
  # Draw one letter in five as oval, which is convex.
  if lots.next(4) == 0:
    let
      (reach_x, reach_y) = (16 * (1 + lots.next(most div 32)), 16 * (1 + lots.next(most div 32)))
      x = lots.draw(most).x div 2
      y = lots.next(most div 2) - most div 4
      sides: array[4, At] = [
        (x, y + reach_y), (x + reach_x, y + 2 * reach_y), (x + 2 * reach_x, y + reach_y),
        (x + reach_x, y),
      ]
      corners: array[4, At] = [
        (x, y + 2 * reach_y), (x + 2 * reach_x, y + 2 * reach_y), (x + 2 * reach_x, y), (x, y),
      ]
    result.add(KindStep.Move, sides[0], sides[0], sides[0])
    for i, corner in corners:
      let until = sides[(i+1) mod 4]
      template bend(side: At): At =
        ## Find point that bends cubic, which stands off its side.
        (side.x + (corner.x - side.x) div 16 * 9, side.y + (corner.y - side.y) div 16 * 9)
      if is_cubic: result.add(KindStep.Cubic, sides[i].bend, until.bend, until)
      else: result.add(KindStep.Quadratic, corner, corner, until)
    return

  # Draw any other one as parts of any steps.
  for _ in 1 .. 1 + lots.next(5):
    let start = lots.draw(most)
    var (before, now) = (start, start)
    result.add(KindStep.Move, start, start, start)
    for _ in 1 .. 1 + lots.next(5):
      let (kind, odd) = (lots.next(3), lots.next(7))
      var (a, b, until) = (lots.draw(most), lots.draw(most), lots.draw(most))
      let
        way: At = (lots.next(200) - 100, lots.next(200) - 100)
        (share_a, share_b) = (lots.next(12) - 4, lots.next(12) - 4)
      template along(start: At, share: int): At =
        ## Find point so far from other one.
        (start.x + way.x * share, start.y + way.y * share)
      case odd
      of 0: a = now
      of 1: b = until
      of 2: (a, b, until) = (now.along(share_a), now.along(share_b), now.along(4))
      of 3: (a, b) = (until.along(share_a), now.along(share_a))  # Cubic stands still in middle.
      else: discard
      if kind == 0:
        if odd == 0: until = before
        elif odd == 1: until = now
        result.add(KindStep.Line, until, until, until)
      elif is_cubic: result.add(KindStep.Cubic, a, b, until)
      elif kind < 3: result.add(KindStep.Quadratic, if odd == 1: b else: a, b, until)
      else:  # Font face leaves point between both bends out.
        result.add(KindStep.Quadratic, a, a, (ashr(a.x + b.x, 1), ashr(a.y + b.y, 1)))
        result.add(KindStep.Quadratic, b, b, until)
      (before, now) = (now, until)
    if now != start: result.add(KindStep.Line, start, start, start)


randomize(0)



suite "Internal: Letters":
  test "a letter, its halo and its shadow are those of the page in every pixel":
    var counts: array[KindLetter, int]
    for one in LETTERS_PAGE:
      inc counts[one.kind]
      checkpoint $one.shape & " " & $one.kind & " at " & $one.size
      check ROOM.ink(one, one.patch).isEqual(one.pixels.toBytes, one.patch)
    check counts.allIt(it >= 2)


  test "a thousand random letters have the pixels that the page itself gives them":
    # Scale makes unit 1/64 of pixel, and script draws numbers in this order.
    var
      digests: array[KindLetter, array[2, Digest]]
      lots = initLots()
    for row in digests.mitems:
      for digest in row.mitems: digest = initDigest()
    for i in 0..<LETTERS_LOTS:
      let
        (is_cubic, is_halo) = (i mod 2 == 1, i div 2 mod 3 == 2)
        most = [600, 1400, 4200][lots.next(2)]
        outline = lots.drawLetter(is_cubic, most)
        placing = Placing(scale: 1 / 64, quarter: lots.next(3))
        reach = (32 + lots.next(160)) / 64
      var pixels = newSeq[uint8](PATCH_LOTS.width * PATCH_LOTS.height)
      if is_halo:
        ROOM.inkHalo(PATCH_LOTS, outline, placing, reach, 0, pixels)
        digests[KindLetter.Halo][ord(is_cubic)].add pixels
        continue
      ROOM.inkLetter(PATCH_LOTS, outline, placing, 0, pixels)
      digests[KindLetter.Fill][ord(is_cubic)].add pixels
      ROOM.inkShadow(PATCH_LOTS, outline, placing, 2 * reach, pixels)
      digests[KindLetter.Shadow][ord(is_cubic)].add pixels
    check digests == LUT_DIGEST_BY_FORM


  test "random letters at random turns have the pixels that the page itself gives them":
    var
      digests = [initDigest(), initDigest()]
      lots = initLots()
      count_turned = 0
    for i in 0..<LETTERS_TURNED:
      let
        most = [600, 1400, 2400][lots.next(2)]
        outline = lots.drawLetter(is_cubic = i mod 2 == 1, most)
        turn =
          if i mod QUARTERS_TURNED_EACH == 0: float(90 * lots.next(3))
          else: float(lots.next(35_999)) / 100
        size = SIZES_TURNED[lots.next(3)]
        (across, down) = (lots.next(3), lots.next(3))
        (cosine, sine) = turn.sinesTurn

      # Stand letter at whole pixel across line that goes along axis, and at quarters else.
      var
        placing = size.toPlacing(UNITS_TURNED, (cosine, sine))
        patch = PATCH_TURNED
        pixels = newSeq[uint8](PATCH_TURNED.width * PATCH_TURNED.height)
      if cosine.relaxed == 0: patch.left -= (across + 2) div QUARTERS
      else: placing.quarter = across
      if sine.relaxed == 0: patch.top -= (down + 2) div QUARTERS
      else: placing.quarter_down = down
      ROOM.inkLetter(patch, outline, placing, 0, pixels)
      digests[i mod 2].add pixels
      count_turned += int(cosine.relaxed != 0 and sine.relaxed != 0)
    check digests == DIGESTS_TURNED and count_turned > LETTERS_TURNED div 2


  test "a turn by a quarter of a circle is exact, and none at all leaves a letter as it is":
    for turn in [0.0, 90.0, 180.0, 270.0, 360.0, -90.0, 450.0]:
      let (cosine, sine) = turn.sinesTurn
      check min(abs(cosine), abs(sine)) == 0 and abs(cosine + sine) == 1
    const size_even = 32.0  # Each step of turn is exact at it.
    for shape in Shape:
      for (turn, is_turned) in [(0.0, false), (90.0, true)]:
        var a, b = newSeq[uint8](WHOLE.width * WHOLE.height)
        ROOM.inkLetter(WHOLE, OUTLINES[shape], size_even.toPlacing(1024, turn.sinesTurn), 0, a)
        ROOM.inkLetter(
          WHOLE, OUTLINES[shape], Placing(scale: size_even / 1024, is_turned: is_turned), 0, b
        )
        check a == b and a.anyIt(it > 0)


  test "each point and each part is rounded as FreeType does, whose scale is in 1/65,536":
    func rounded(place: int16, share: int): int16 =
      ## Round place as `FT_MulFix` does, half away from zero.
      let parts = (abs(int64(place)) * int64(share) + 32_768) shr 16
      int16(if place < 0: -parts else: parts)

    # Draw lots for letters, and ink each of them twice.
    var
      lots = initLots()
      count_moved = 0
    for i in 0..<SAMPLES:
      # First letter has 602 units at 18 pixels: 693.4997 parts of 1/64, and 693.504 unrounded.
      let
        units = [1_000, 2_048, 1_024, 2_000][i mod 4]
        size = if i == 0: 18 * 64 else: 512 + lots.next(3_000)  # In 1/64 of pixel.
        share = int((int64(size) * 65_536 + units div 2) div units)
        placing = Placing(scale: size / (64 * units))
      var outline, points: seq[StepOutline]

      # Take letter of one kind of curve, whose ends are all stated, or one of three parts.
      if i == 0: outline = @[move(0, 0), line(602, 714), line(365, 0), line(0, 0)]
      else:
        for part in 0..<(if i mod 3 == 0: 3 else: 1):
          if i mod 3 == 0:  # Second part stands in part that stands elsewhere.
            for _ in 0..ord(part == 1):
              let (x, y) = lots.draw(units div 4)
              outline.add StepOutline(kind: KindStep.Part, x: int16(x), y: int16(y))
          for step in lots.drawLetter(is_cubic = i mod 2 == 1, units):
            outline.add step
            if step.kind == KindStep.Quadratic: outline[^1].kind = KindStep.QuadraticStated

      # Round each place by itself, and only then move points of part.
      var x, y = 0'i16
      for rank, step in outline:
        var point = step
        for place in [addr point.x, addr point.y, addr point.x_first, addr point.y_first,
            addr point.x_last, addr point.y_last]:
          let whole = int(round(float(place[]) * placing.scale * 64))
          place[] = place[].rounded(share)
          count_moved += ord(int(place[]) != whole)
        if step.kind == KindStep.Part:
          if rank == 0 or outline[rank-1].kind != KindStep.Part: (x, y) = (0'i16, 0'i16)
          (x, y) = (x + point.x, y + point.y)
          continue
        for (across, up) in [
          (addr point.x, addr point.y), (addr point.x_first, addr point.y_first),
          (addr point.x_last, addr point.y_last),
        ]: (across[], up[]) = (across[] + x, up[] + y)
        points.add point

      # Hold letter against one whose points are whole already.
      var (ours, expected) = (ROOM_LOTS, ROOM_LOTS)
      ROOM.inkLetter(PATCH_LOTS, outline, placing, 0, ours)
      ROOM.inkLetter(PATCH_LOTS, points, Placing(scale: 1 / 64), 0, expected)
      checkpoint $i
      check ours.isEqual(expected, PATCH_LOTS)
    check count_moved > 10  # Rules part in so few points that count shows that any do.


  test "a stated point midway between its neighbours stays where the font face has it":
    # Ends are rounded first, and middle is cut down then; stated one is rounded by itself.
    let (a, b) = ((x: 11'i16, y: 40'i16), (x: 52'i16, y: 41'i16))
    var inks: array[2, seq[uint8]]
    for i, kind in [KindStep.Quadratic, KindStep.QuadraticStated]:
      var middle = quadratic(a.x, a.y, (a.x + b.x) shr 1, (a.y + b.y) shr 1)
      middle.kind = kind
      let outline = [move(0, 0), middle, quadratic(b.x, b.y, 60, 0), line(0, 0)]
      inks[i] = ROOM_LOTS
      ROOM.inkLetter(PATCH_LOTS, outline, Placing(scale: 0.51), 0, inks[i])
    check inks[0] != inks[1]


  test "steps that go nowhere ink nothing, and change no pixel of others":
    let
      nowhere = @[move(9, 9), line(9, 9), quadratic(9, 9, 9, 9), cubic(9, 9, 9, 9, 9, 9)]
      patch = Patch(left: -4, top: -4, width: 9, height: 9)
    for outline in [@[], @[move(9, 9)], nowhere]:
      var pixels = newSeqWith(81, 7'u8)
      ROOM.inkLetter(patch, outline, Placing(scale: 1), 0, pixels)
      check pixels.allIt(it == 0)
      ROOM.inkHalo(patch, outline, Placing(scale: 1), reach = 2, 0, pixels)
      check pixels.allIt(it == 0)
      ROOM.inkShadow(patch, outline, Placing(scale: 1), sigma = 2, pixels)
      check pixels.allIt(it == 0)
    for shape in Shape:
      for size in [9, 40]:
        var
          a, b = newSeq[uint8](WHOLE.width * WHOLE.height)
          outline: seq[StepOutline]
        for i, step in OUTLINES[shape]:
          outline.add step
          let is_last = i == OUTLINES[shape].high or OUTLINES[shape][i+1].kind == KindStep.Move
          if not is_last and step.kind in [KindStep.Move, KindStep.Line]:
            outline.add line(step.x, step.y)
        outline.add nowhere
        let placing = Placing(scale: float(size) / UNITS)
        ROOM.inkLetter(WHOLE, OUTLINES[shape], placing, 0, a)
        ROOM.inkLetter(WHOLE, outline, placing, 0, b)
        check a == b
        ROOM.inkHalo(WHOLE, OUTLINES[shape], placing, reach = 2, 0, a)
        ROOM.inkHalo(WHOLE, outline, placing, reach = 2, 0, b)
        check a == b


  test "used room gives the pixels of new room":
    for one in LETTERS_PAGE:
      discard ROOM.ink(draw(KindLetter(rand(ord(KindLetter.high)))), WHOLE)
      var fresh: Area
      check ROOM.ink(one, one.patch) == fresh.ink(one, one.patch)


  test "a patch shows what the whole letter shows there":
    for i in 1..PATCHES:
      let
        one = draw(KindLetter(i mod (ord(KindLetter.high) + 1)))
        whole = ROOM.ink(one, WHOLE)
        patch = Patch(
          left: rand(-30..90), top: rand(-120..0), width: rand(1..40), height: rand(1..40)
        )
        part = ROOM.ink(one, patch)
      var is_same = true
      for i, pixel in part:
        let (x, y) = (
          patch.left + i mod patch.width - WHOLE.left, patch.top + i div patch.width - WHOLE.top
        )
        if x in 0..<WHOLE.width and y in 0..<WHOLE.height:
          is_same = is_same and pixel == whole[y*WHOLE.width+x]
      check is_same


  test "a quarter moves a letter by a quarter of a pixel, along its line":
    for turned in [false, true]:
      for quarter in Quarter.low..Quarter.high:
        for shape in Shape:
          # Unit is 1/64 of pixel, so quarter of pixel is 16 of them.
          var moved = OUTLINES[shape]
          for step in moved.mitems:
            for x in [addr step.x, addr step.x_first, addr step.x_last]:
              x[] += int16(16 * quarter)
          var a, b = newSeq[uint8](WHOLE.width * WHOLE.height)
          let placing = Placing(scale: 1 / 64, quarter: quarter, is_turned: turned)
          ROOM.inkLetter(WHOLE, OUTLINES[shape], placing, 0, a)
          ROOM.inkLetter(WHOLE, moved, Placing(scale: 1 / 64, is_turned: turned), 0, b)
          check a == b
          check a.anyIt(it > 0)


  test "contrast keeps empty and full pixels, and never turns the order of others":
    var tables: seq[seq[uint8]]
    for level in Level.low..Level.high:
      var table = newSeq[uint8](256)
      for size in 6..60:  # Shadow with no blur is coverage before contrast.
        let placing = Placing(scale: float(size) / UNITS, quarter: size mod QUARTERS)
        for shape in Shape:
          var plain, inked = newSeq[uint8](WHOLE.width * WHOLE.height)
          ROOM.inkShadow(WHOLE, OUTLINES[shape], placing, sigma = 0, plain)
          ROOM.inkLetter(WHOLE, OUTLINES[shape], placing, level, inked)
          for i, share in plain: table[share] = inked[i]
      check table[0] == 0 and table[255] == 255
      var before = 0'u8
      for one in table:
        if one > 0:  # Share that no letter has stays 0.
          check one >= before
          before = one
      check table notin tables
      tables.add table


  test "a halo takes the contrast of its ink as a letter does":
    for level in Level.low..Level.high:
      # Note what level makes of each coverage that black ink gives, by letters.
      var pairs: array[uint8, set[uint8]]
      for is_halo in [false, true]:
        for size in 6..60:
          let placing = Placing(scale: float(size) / UNITS, quarter: size mod QUARTERS)
          for shape in Shape:
            var black, inked = newSeq[uint8](WHOLE.width * WHOLE.height)
            for (one, pixels) in [(Level(0), addr black), (level, addr inked)]:
              if is_halo: ROOM.inkHalo(WHOLE, OUTLINES[shape], placing, reach = 2, one, pixels[])
              else: ROOM.inkLetter(WHOLE, OUTLINES[shape], placing, one, pixels[])
            var is_same = true
            for i, pixel in black:
              if not is_halo: pairs[pixel].incl inked[i]
              elif pairs[pixel].card > 0: is_same = is_same and inked[i] in pairs[pixel]
            check is_same


  test "the level of an ink follows its light, and green gives most of that":
    check levelInk(0, 0, 0) == Level.low
    check levelInk(1, 1, 1) == Level.high
    check levelInk(0, 1, 0) > levelInk(1, 0, 0)
    check levelInk(1, 0, 0) > levelInk(0, 0, 1)
    check levelInk(0, 0.4, 1) > levelInk(0, 0.4, 0)
    for i in 1..255:
      check levelInk(i / 255, i / 255, i / 255) >= levelInk((i - 1) / 255, (i - 1) / 255, 0)


  test "a halo holds all that stands within its reach, and nothing past it":
    var counts: array[bool, int]
    for _ in 1..SAMPLES:
      var one = draw(KindLetter.Halo)
      one.shape = [Shape.Bar, Shape.Bars, Shape.Cross][rand(2)]  # Straight, so distance is easy.
      one.is_turned = false
      let
        halo = ROOM.ink(one, WHOLE)
        outline = OUTLINES[one.shape]
      template place(step: StepOutline): (float, float) =
        ## Find point of outline in pixels.
        (
          float(step.x) * one.size / UNITS + one.quarter / 4,
          float(-step.y) * one.size / UNITS,
        )
      for i, pixel in halo:
        let (x, y) = (
          float(WHOLE.left + i mod WHOLE.width) + 0.5, float(WHOLE.top + i div WHOLE.width) + 0.5
        )
        var nearest = Inf
        for j in 1..outline.high:
          if outline[j].kind != KindStep.Line: continue
          let
            ((ax, ay), (bx, by)) = (outline[j-1].place, outline[j].place)
            (dx, dy) = (bx - ax, by - ay)
            t = clamp(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
          nearest = min(nearest, hypot(x - ax - t * dx, y - ay - t * dy))
        # Pixel reaches 0.71 from its middle, and heights are rounded to quarter of pixel.
        if nearest < one.amount / 2 - 1.1:
          inc counts[true]
          check pixel == 255
        elif nearest > one.amount / 2 + 1.1:
          inc counts[false]
          check pixel == 0
    check counts[true] > 1000 and counts[false] > 1000


  test "a letter that no window shows stops the program, and names what it got":
    var pixels = newSeq[uint8](WHOLE.width * WHOLE.height)
    let outline = OUTLINES[Shape.Bar]
    for scale in [1e6, NaN, Inf]:
      expectStop "Letter must stand within `32767.0` pixels; got place":
        ROOM.inkLetter(WHOLE, outline, Placing(scale: scale), 0, pixels)
    for reach in [0.0, -1, 1e6, NaN]:
      expectStop "Halo must reach some way, and `32767.0` pixels at most; got `" & $reach & "`":
        ROOM.inkHalo(WHOLE, outline, Placing(scale: 0.01), reach, 0, pixels)
    for sigma in [-1.0, 80.5, NaN]:
      expectStop "got `" & $sigma & "`":
        ROOM.inkShadow(WHOLE, outline, Placing(scale: 0.01), sigma, pixels)


  test "a shadow keeps the ink of its letter":
    for _ in 1..SAMPLES:
      var one = draw(KindLetter.Shadow)
      one.size = rand(SIZE_LEAST..40.0)  # So patch holds all of blur.
      let soft = ROOM.ink(one, WHOLE).mapIt(float(it)).sum
      one.amount = 0
      let sharp = ROOM.ink(one, WHOLE).mapIt(float(it)).sum
      check abs(soft - sharp) <= 0.02 * sharp + 200
