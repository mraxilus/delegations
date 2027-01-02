## Hold what plan of frame says, where no pixel has to be drawn for it.
##   `tests/window/suite_panes.nim` holds its pixels, against page and against slow painter.

{.experimental: "strictFuncs".}

import std/[algorithm, math, random, sequtils, strformat, strutils, unittest]

import ../../src/glazier/[areas, extents, glyphs, letters, lines, plans, shapes, stores]
import ./letter_faces


const  #  Fix window and what is drawn in it.
  INK = Colour(red: 1, alpha: 0.5)  ## Hold colour of each thing here.
  (WIDTH, HEIGHT) = (300, 200)
  SAMPLES_LARGE = 60  ## Count random large shapes of each kind.
  SAMPLES_MOVED = 200  ## Count random boxes that stand between two pixels.
  SAMPLES_ODD = 3_000  ## Count calls with numbers that no window has.
  AREA_APART = 0.01
    ## Bound how far ink of such box stands from its area, in pixels for each pixel of its edge.
    ##   Coverage counts 255 parts, and place of edge 256.
  (APART_MOST_LINE, APART_MEAN_LINE) = (32, 3.0)
    ## Bound how far ink of line stands from that of same line with nearer end, of 255.
  SAMPLES_SIDE = 4
    ## Count samples of pixel each way, for outline that is far too large to ink whole.

type Shares = array[HEIGHT*WIDTH, int]  ## Define coverage of each pixel of window.

var  #  Hold font faces, since each is large.
  FACE: array[1, FontFace]
  FACES: array[2, array[1, FontFace]]

func begun(scale = 1.0): Plan = result.begin(scale, (WIDTH, HEIGHT))
  ## Give plan of frame on window of that size.


func inset(box: Box, by: float): Box =
  ## Give box that stands so far within other one.
  Box(
    left: box.left + by, top: box.top + by, right: box.right - by, foot: box.foot - by,
    radius: max(0.0, box.radius - by)
  )


func shown(plan: Plan, stay: Stay, is_second = false): Shares =
  ## Read coverage that card would find for each pixel, where boxes of plan lie beside each other.
  ##   `is_second` reads that of border, which stands beside first one.
  for quad in plan.quads:
    for y in int(quad.box[1])..<int(quad.box[3]):
      for x in int(quad.box[0])..<int(quad.box[2]):
        let
          across = int(quad.texel[0]) + int(quad.kind[0]) * (x - int(quad.box[0])) +
              (if is_second: int(quad.second[0]) else: 0)
          down = int(quad.texel[1]) + int(quad.kind[1]) * (y - int(quad.box[1]))
          page = plan.steps.filterIt(it.act == Act.Quads)[0].pages[stay]
        result[y*WIDTH+x] += int(plan.stores[stay].pixels(page)[down*SIDE_PAGE+across])


proc readFace() =
  ## Read font face whose one letter is triangle.
  FACE[0].read Built(
    ascent: 800,
    descent: 200,
    advances: @[900],
    glyphs: @[outlined([@[(0, 0, true), (600, 0, true), (300, 600, true)]])],
    letters: segmented([(ord('a'), ord('a'), 0)]),
  ).build


func countShadow(frame: FrameLaid, shadow: Shadow): int =
  ## Count boxes that card draws for shadow alone.
  var plan = begun()
  plan.addBox(frame, StyleBox(shadow: shadow))
  plan.quads.len



suite "Internal: Plans":
  test "a corner grows with the spread of its shadow, and a small one by less":
    # CSS Backgrounds and Borders 3, `box-shadow`: 1 - (1 - radius / spread)³ of spread.
    for width in [50, 100, 1_000]: check radiusSpread(0, 9, width, 20) == 0
    for (radius, spread) in {5.0: 2.0, 5.0: 5.0, 9.0: 1.0, 9.0: -4.0, 3.0: 0.0}:
      check radiusSpread(radius, spread, 1_000, 1_000) == radius + spread
    check radiusSpread(3, -4, 1_000, 1_000) == 0
    for (radius, wanted) in {1.0: 2.75, 0.5: 1.65625, 1.5: 3.46875}:
      # Box is so large that its corner takes no share of its side.
      check abs(radiusSpread(radius, 2, 1_000_000, 90) - wanted) < 1e-9
    check abs(radiusSpread(3, 8, 10, 12) - 9.291015625) < 1e-9  # It takes half of longer side.
    check radiusSpread(8, 20, 10, 12) == 28  # Corner takes more than side, so box is round.


  test "a shadow shows until its spread shrinks it to nothing":
    for (width, height, spread, is_shown) in [
      (10.0, 40.0, -4.0, true), (40.0, 10.0, -4.0, true), (10.0, 40.0, -5.0, false),
      (40.0, 10.0, -5.0, false), (10.0, 40.0, -6.0, false), (40.0, 10.0, -6.0, false),
      (9.0, 40.0, -4.0, true), (40.0, 9.0, -4.0, true),  # One pixel is left.
    ]:
      let shadow = Shadow(colour: INK, x: 50, y: 60, spread: spread)
      check (countShadow((20.0, 20.0, width, height), shadow) > 0) == is_shown


  test "a box of one pixel each way shows, as line between two rows":
    for (width, height) in [(30.0, 1.0), (1.0, 30.0), (1.0, 1.0)]:
      for radius in [0.0, 4.0]:
        var plan = begun()
        plan.addBox((20.0, 20.0, width, height), StyleBox(ground: INK, radius: radius))
        check plan.quads.len > 0


  test "one step takes all that reads one page of each store, and order stays":
    var plan = begun()
    for i in 0..<5: plan.addBox((10.0 * float(i), 5.0, 8.0, 8.0), StyleBox(ground: INK, radius: 3))
    plan.addBox((0.0, 50.0, 30.0, 9.0), StyleBox(ground: INK))
    check plan.steps.mapIt(it.act) == [Act.Quads]
    check plan.steps[0].count == plan.quads.len
    plan.addPicture(0, (5.0, 5.0, 20.0, 20.0))
    plan.addBox((0.0, 50.0, 30.0, 9.0), StyleBox(ground: INK))
    plan.beginFade(0.5)
    plan.addBox((0.0, 50.0, 30.0, 9.0), StyleBox(ground: INK))
    plan.addBox((40.0, 20.0, 30.0, 9.0), StyleBox(ground: INK))
    check plan.isOpen
    plan.endFade
    check not plan.isOpen
    check plan.steps.mapIt(it.act) ==
        [Act.Quads, Act.Picture, Act.Quads, Act.Begin, Act.Quads, Act.Finish]
    check plan.steps[^1].bounds == Bounds(left: 0, top: 20, right: 70, foot: 59)
    check plan.steps[^1].bounds == plan.steps[3].bounds
    plan.clean
    check plan.steps.len == 0 and plan.quads.len == 0 and not plan.isBegun


  test "what a cut hides takes no box, and a group around it covers nothing":
    for scale in [1.0, 1.5]:
      var plan = begun(scale)
      plan.beginCut (10.0, 10.0, 20.0, 20.0)
      plan.beginCut (25.0, 5.0, 20.0, 20.0)
      plan.addBox((0.0, 0.0, 90.0, 90.0), StyleBox(ground: INK))
      let box = FrameLaid((25.0, 10.0, 5.0, 15.0)).frameDrawn(scale)
      check plan.quads.mapIt(it.box.mapIt(int(it))) ==
          [[box.x, box.y, box.x + box.width, box.y + box.height].toSeq]
      plan.beginFade(0.5)
      plan.addBox((50.0, 50.0, 9.0, 9.0), StyleBox(ground: INK))
      plan.endFade
      check plan.steps.len == 1 and plan.quads.len == 1


  test "a letter of parts shows all its ink, wherever each part stands":
    let mark: seq[Dot] = @[(0, 0, true), (90, 0, true), (40, 80, true)]
    FACE[0].read Built(
      ascent: 800,
      descent: 200,
      advances: @[900],
      glyphs: @[
        outlined([mark]), composed([at(0, 300, -150), at(0, -200, 700)]),
        composed([at(1, 400, 250), at(0, -350, -90), at(1, -60, 10)]),
      ],
      letters: segmented([(ord('a'), ord('c'), 0)]),
    ).build
    for letter in ["a", "b", "c"]:
      for size in [20.0, 90.0]:
        var
          (line, plan) = (Line(), begun())
          steps: seq[StepOutline]
          area: Area
        line.lay(FACE, Style(size: size), letter)
        plan.addText(FACE, line, 100, 60, INK)
        FACE[0].outline(line.letters[0].glyph, steps)
        var whole = newSeq[uint8](WIDTH * HEIGHT)
        area.inkLetter(
          Patch(left: -100, top: -60 - int(line.baseline), width: WIDTH, height: HEIGHT),
          steps, Placing(scale: size / 1000), levelInk(1, 0, 0), whole
        )
        checkpoint &"{letter} at {size}"
        check whole.mapIt(int(it)) == @(plan.shown(Stay.Kept)) and whole.anyIt(it > 0)


  test "each number that changes the look of a shape has ink of its own":
    var plan: Plan
    proc count(add: proc (plan: var Plan)): int =
      ## Count tiles that are kept once frame with one shape was added.
      plan.begin(1, (WIDTH, HEIGHT))
      plan.add
      plan.clean
      for store in plan.stores: result += store.rank

    proc addLook(plan: var Plan, look: array[10, float]) =
      ## Add box whose every number comes from test.
      plan.addBox(
        (20.0, 20.0, look[0], look[1]),
        StyleBox(
          radius: look[2],
          ground: Colour(red: 1, alpha: look[3]),
          border: Colour(alpha: look[4]),
          thickness: look[5],
          shadow: Shadow(colour: INK, x: look[6], y: look[7], blur: look[8], spread: look[9])
        )
      )

    proc addSide(plan: var Plan, look: array[5, float]) =
      ## Add line of steep joint whose every number comes from test.
      plan.addLine(
        [Place(x: 20, y: 20), Place(x: 90 + look[0], y: 30 + look[1]), Place(x: 20, y: 40)],
        INK, look[2], look[3], is_closed = look[4] > 0
      )

    # Change one number of box after other, and count tiles that come of it.
    let
      look = [60.0, 40, 8, 0.5, 0.5, 3, 2, 3, 6, 1]
      others = [61.0, 41, 9, 1, 1, 4, 3, 4, 7, 2]
      line = [0.0, 0, 3, 9, 0]
      lines = [0.05, 0.05, 4, 2, 1]  # Small part of pixel counts too.
    var before = count(proc (plan: var Plan) = plan.addLook(look))
    check before > 0 and count(proc (plan: var Plan) = plan.addLook(look)) == before
    for rank, other in others:
      var changed = look
      changed[rank] = other
      let after = count(proc (plan: var Plan) = plan.addLook(changed))
      checkpoint &"number {rank} of box"
      check after > before
      before = after
    # So does where box stands between two pixels, for its edge and for its shadow alike.
    for style in [StyleBox(radius: 7, ground: INK), StyleBox(shadow: Shadow(colour: INK, blur: 5))]:
      for (x, y) in [(0.25, 0.0), (0.5, 0.0), (0.5, 0.25)]:
        let after = count(proc (plan: var Plan) =
          plan.addBox((20.0, 20.0, 60.0, 40.0), style, moved = Place(x: x, y: y))
        )
        checkpoint &"box at {x}, {y}"
        check after > before
        before = after
    # Ink of thin border holds alpha of its colour, and that of thick one does not.
    for (thickness, count_wanted) in [(1.0, 2), (3.0, 1)]:
      var counts: seq[int]
      for alpha in [0.5, 0.25]:
        counts.add count(proc (plan: var Plan) =
          plan.addBox(
            (20.0, 20.0, 50.0, 50.0),
            StyleBox(radius: 9, border: Colour(red: 1, alpha: alpha), thickness: thickness)
          )
        )
      check counts.deduplicate.len == count_wanted
    before = count(proc (plan: var Plan) = plan.addSide(line))
    for rank, other in lines:
      var changed = line
      changed[rank] = other
      let after = count(proc (plan: var Plan) = plan.addSide(changed))
      checkpoint &"number {rank} of line"
      check after > before
      before = after
    # Line that ends where it began is cut straight there, and closed one has joint.
    let corners = [Place(x: 20, y: 20), Place(x: 90, y: 30), Place(x: 20, y: 40)]
    before = count(proc (plan: var Plan) = plan.addLine(corners, INK, 9, is_closed = true))
    check count(proc (plan: var Plan) = plan.addLine(@corners & corners[0], INK, 9)) > before

    proc addMoved(plan: var Plan, look: array[4, float]) =
      ## Add box between two pixels, whose clear border lies over its background.
      plan.addBox(
        (20.0, 20.0, 60.0, 40.0),
        StyleBox(radius: 8, ground: INK, border: Colour(alpha: look[2]), thickness: look[3]),
        moved = Place(x: look[0], y: look[1])
      )

    # Place between two pixels counts for box, and so does how clear border over background is.
    let moved = [0.25, 0.5, 0.5, 2]
    before = count(proc (plan: var Plan) = plan.addMoved(moved))
    check count(proc (plan: var Plan) = plan.addMoved(moved)) == before
    for rank, other in [0.5, 0.75, 0.25, 3]:
      var changed = moved
      changed[rank] = other
      let after = count(proc (plan: var Plan) = plan.addMoved(changed))
      checkpoint &"number {rank} of moved box"
      check after > before
      before = after


  test "each look of a letter has ink of its own, and what stands still has it once":
    readFace()
    var
      line: Line
      plan: Plan
    line.lay(FACE, Style(size: 20), "a")

    proc count(add: proc ()): int =
      ## Count tiles that are kept once frame with one letter was added.
      plan.begin(1, (WIDTH, HEIGHT))
      add()
      plan.clean
      for store in plan.stores: result += store.rank

    const
      black = Colour(alpha: 0.5)  # Its contrast is none, and so is that of each shadow.
      about = Place(x: 55, y: 45)
    var before = 0
    for is_again in [false, true]:
      # Ring reaches as far as shadow is soft, so their numbers are same.
      for rank, add in [
        proc () = plan.addText(FACE, line, 50, 40, black),
        proc () = plan.addHalo(FACE, line, 50, 40, black, 2),
        proc () = plan.addShade(FACE, line, 50, 40, Shadow(colour: black, blur: 4)),
        proc () = plan.addShade(FACE, line, 50, 40, Shadow(colour: black, blur: 6)),
        proc () = plan.addTextTurned(FACE, line, 50, 40, black, 30, about),
        proc () = plan.addTextTurned(FACE, line, 50, 40, black, 31, about),
        # Turned letter goes down by quarter of pixel, and then across by one.
        proc () = plan.addTextTurned(FACE, line, 50, 40, black, 90, about),
        proc () = plan.addTextTurned(FACE, line, 50, 40, black, 90, Place(x: 55.125, y: 44.875)),
        proc () = plan.addTextTurned(FACE, line, 50, 40, black, 180, about),
        proc () = plan.addTextTurned(FACE, line, 50, 40, black, 180, Place(x: 55.125, y: 45)),
      ]:
        let after = count(add)
        checkpoint &"look {rank}"
        check (after == before) == is_again
        before = after


  test "text, its ring and its shadow move as one, by whole pixels and by parts of one":
    readFace()
    var line: Line
    line.lay(FACE, Style(size: 20), "a")
    const shadow = Shadow(colour: INK, blur: 4)
    for (moved, stood) in [
      (Place(x: 7, y: -3), Place(x: 57, y: 37)), (Place(x: 0.25, y: 2), Place(x: 50.25, y: 42)),
    ]:
      var moves, stands: array[3, Plan]
      for plan in moves.mitems: plan = begun()
      for plan in stands.mitems: plan = begun()
      moves[0].addText(FACE, line, 50, 40, INK, moved)
      stands[0].addText(FACE, line, stood.x, stood.y, INK)
      moves[1].addHalo(FACE, line, 50, 40, INK, 2, moved)
      stands[1].addHalo(FACE, line, stood.x, stood.y, INK, 2)
      moves[2].addShade(FACE, line, 50, 40, shadow, moved)
      stands[2].addShade(FACE, line, stood.x, stood.y, shadow)
      for i in 0..2: check moves[i].quads == stands[i].quads and moves[i].quads.len > 0


  test "a line that fills the window has ink of its own for each limit of its joints":
    # Window cuts both to same pixels, so nothing but limit tells them apart.
    var
      plan: Plan
      shares: array[2, Shares]
    for i, miter in [9.0, 2.0]:
      plan.begin(1, (WIDTH, HEIGHT))
      plan.addLine(
        [
          Place(x: -90, y: -60), Place(x: 200, y: 100), Place(x: -90, y: 260),
          Place(x: 390, y: 260),
        ],
        INK,
        30,
        miter
      )
      shares[i] = plan.shown(Stay.Moving)
      plan.clean
    check shares[0] != shares[1] and shares[1].anyIt(it > 0)


  test "letters of two font faces never show each other":
    for i, face in FACES.mpairs:
      # Each holds one letter by same rank, and only shape of it differs.
      face[0].read Built(
        ascent: 800,
        descent: 200,
        advances: @[900],
        glyphs: @[outlined([@[(0, 0, true), (600, 0, true), (300 * i, 600, true)]])],
        letters: segmented([(ord('a'), ord('a'), 0)]),
      ).build
    var
      plan = begun()
      shares: array[2, Shares]
    for i, face in FACES:
      var line: Line
      line.lay(face, Style(size: 40), "a")
      plan.addText(face, line, 50, 50, INK)
      shares[i] = plan.shown(Stay.Kept)
      plan.clean
      plan.begin(1, (WIDTH, HEIGHT))
    check shares[0] != shares[1] and shares[0].anyIt(it > 0) and shares[1].anyIt(it > 0)


  test "a number that is none draws nothing, or counts as zero in a style":
    proc shown(frame: FrameLaid, style: StyleBox, share = 1.0): seq[int] =
      ## Read boxes that card draws for one box in one group.
      var plan = begun()
      plan.beginFade(share)
      plan.addBox(frame, style)
      plan.endFade
      for quad in plan.quads:
        for one in quad.box: result.add int(one)
        for one in quad.ground: result.add int(one)

    let place: FrameLaid = (20.0, 30.0, 60.0, 40.0)
    func style(radius, thickness, x, y, blur, spread, light: float): StyleBox =
      ## Give style whose every number comes from test.
      StyleBox(
        radius: radius, ground: Colour(red: light, green: 0.5, alpha: 0.5), thickness: thickness,
        border: INK, shadow: Shadow(colour: INK, x: x, y: y, blur: blur, spread: spread)
      )
    for wrong in [NaN, Inf, -Inf]:
      for rank in 0..6:
        var (numbers, zeros) = ([8.0, 2, 3, 4, 5, 6, 0.3], [8.0, 2, 3, 4, 5, 6, 0.3])
        (numbers[rank], zeros[rank]) = (wrong, 0.0)
        if rank == 6 and wrong == Inf: zeros[rank] = 1  # Light is cut to most that there is.
        template filled(a: array[7, float]): StyleBox = style(
          a[0],
          a[1],
          a[2],
          a[3],
          a[4],
          a[5],
          a[6]
        )
          ## Give numbers to style one by one.

        # Expect number that is none to show as zero does, and box to show at all.
        check place.shown(numbers.filled) == place.shown(zeros.filled)
        check place.shown(zeros.filled).len > 0
      check place.shown(StyleBox(ground: INK), share = wrong).len == (if wrong == Inf: 8 else: 0)
      check place.shown(StyleBox(ground: Colour(red: 1, alpha: wrong))).len ==
          (if wrong == Inf: 8 else: 0)

    # Text at no place shows nowhere, and neither does what stands too far away for any window.
    readFace()
    var line: Line
    line.lay(FACE, Style(size: 20), "a")
    for wrong in [NaN, Inf, -Inf, 1e30, -1e30]:
      for (x, y) in [(wrong, 50.0), (50.0, wrong)]:
        var plan = begun()
        plan.addText(FACE, line, x, y, INK)
        plan.addHalo(FACE, line, x, y, INK, 2)
        plan.addBox((x, y, 30.0, 30.0), StyleBox(radius: 4, ground: INK, border: INK, thickness: 1))
        plan.addLine([Place(x: x, y: y), Place(x: 1, y: wrong)], INK)
        check plan.quads.len == 0


  test "a box that moves by whole pixels is the box that stands there":
    for radius in [0.0, 9.0]:
      let style = StyleBox(
        radius: radius, ground: INK, border: INK, thickness: 2, shadow: Shadow(colour: INK, blur: 4)
      )
      for scale in [1.0, 2.0]:
        var (moved, stood) = (begun(scale), begun(scale))
        moved.addBox((20.0, 30.0, 40.0, 20.0), style, moved = Place(x: 7.5 * scale, y: -3))
        stood.addBox((20.0 + 7.5 * scale, 27.0, 40.0, 20.0), style)
        check (moved.quads == stood.quads) == (scale == 2)  # Half pixel is none of scale 1.


  test "a box between two pixels covers as much as it is large, wherever it stands":
    randomize(20270102)
    for i in 1..SAMPLES_MOVED:
      let
        moved = Place(  # Every third one moves along one axis alone.
          x: if i mod 3 == 1: 0.0 else: rand(-9.0..9.0),
          y: if i mod 3 == 2: 0.0 else: rand(-9.0..9.0)
        )
        (wide, high, thick) = (float(rand(8..60)), float(rand(8..60)), float(rand(1..3)))
        frame: FrameLaid = (40.0, 40.0, wide, high)
        opaque = Colour(red: 1, alpha: 1)
      for is_moved in [false, true]:
        var (full, ring) = (begun(), begun())
        if is_moved:
          full.addBox(frame, StyleBox(ground: opaque), moved)
          ring.addBox(frame, StyleBox(border: opaque, thickness: thick), moved)
        else:
          let stood: FrameLaid = (40 + moved.x, 40 + moved.y, wide, high)
          full.addRectangle(stood, StyleBox(ground: opaque))
          ring.addRectangle(stood, StyleBox(border: opaque, thickness: thick))
        let
          (area, sum) = (wide * high, float(full.shown(Stay.Moving).sum) / 255)
          # Border of page stands within its box, and that of drawing astride its edge.
          area_ring =
            if is_moved: area - (wide - 2 * thick) * (high - 2 * thick)
            else: 2 * thick * (wide + high)
          sum_ring = float(ring.shown(Stay.Moving).sum) / 255
        checkpoint $(i, is_moved, moved, wide, high, thick, sum, sum_ring)
        check abs(sum - area) < AREA_APART * (wide + high)
        check abs(sum_ring - area_ring) < 2 * AREA_APART * (wide + high)


  test "a rectangle without size shows nothing, and one without a border has none":
    let style = StyleBox(radius: 3, ground: INK, border: INK, thickness: 3)
    for (wide, high) in [(0.0, 20.0), (20.0, 0.0), (-5.0, 20.0), (20.0, -5.0)]:
      var plan = begun()
      plan.addRectangle((20.5, 20.5, wide, high), style)
      check plan.quads.len == 0
    for (border, thickness) in [(INK, 0.0), (INK, -3.0), (Colour(red: 1), 3.0)]:
      var (plan, bare) = (begun(), begun())
      plan.addRectangle(
        (20.5, 20.5, 40.0, 30.0),
        StyleBox(radius: 3, ground: INK, border: border, thickness: thickness)
      )
      bare.addRectangle((20.5, 20.5, 40.0, 30.0), StyleBox(radius: 3, ground: INK))
      check plan.quads == bare.quads and plan.quads.len > 0


  test "odd numbers stop no program, but where a shape is larger than any window or far from it":
    const odds = [NaN, Inf, -Inf, 1e30, -1e7, 1e-9, 0.0, -0.0]
    readFace()
    randomize(5)
    var
      plan: Plan
      count_stops = 0

    proc odd(): float =
      ## Draw lots for number, every third one of which is none that window has.
      case rand(5)
      of 0, 1: sample(odds)
      of 2: 40_000 * rand(-1.0..1.0)
      else: 90 * rand(-0.3..1.0)

    for i in 1..SAMPLES_ODD:
      let
        scale = sample([1.0, 1.25, 2.0])
        place = Place(x: odd(), y: odd())
        frame: FrameLaid = (odd(), odd(), odd(), odd())
        style = StyleBox(
          radius: odd(), thickness: odd(), ground: INK, border: INK,
          shadow: Shadow(colour: INK, x: odd(), y: odd(), blur: rand(9.0), spread: odd())
        )
      var line: Line
      line.lay(FACE, Style(size: 20), "a", scale)
      plan.begin(scale, (WIDTH, HEIGHT))
      try:
        case i mod 5
        of 0: plan.addBox(frame, style, place)
        of 1: plan.addRectangle(frame, style)
        of 2: plan.addTextTurned(FACE, line, odd(), odd(), INK, odd(), place)
        of 3: plan.addShade(FACE, line, odd(), odd(), style.shadow, place)
        else: plan.addText(FACE, line, odd(), odd(), INK, place)
      except AssertionDefect as stop:
        inc count_stops
        check "Shape must stand within" in stop.msg
      plan.clean
      plan.endFrame
    check count_stops in 1 ..< SAMPLES_ODD div 20


  test "text that goes along an axis stands on whole pixels across it, and no other text does":
    readFace()
    var line: Line
    line.lay(FACE, Style(size: 20), "a")
    # Move place about which line turns so that line goes 0.4 pixels across itself, and none along.
    for (turn, way, is_whole) in [(90.0, 0.2, true), (270.0, -0.2, true), (45.0, 0.2, false)]:
      var shown: array[2, Shares]
      for i in 0..1:
        let about = Place(x: 60 + 0.2 * float(i), y: 45 + way * float(i))
        var plan = begun()
        plan.addTextTurned(FACE, line, 50, 40, INK, turn, about)
        shown[i] = plan.shown(Stay.Moving)
      check (shown[0] == shown[1]) == is_whole


  test "text that turns by nothing, and a shadow without blur, are text where it stands":
    readFace()
    var line: Line
    line.lay(FACE, Style(size: 20), "aa")
    for (x, y) in [(50.0, 40.0), (50.25, 40.0), (50.5, 41.0)]:
      var (text, turned, shade) = (begun(), begun(), begun())
      text.addText(FACE, line, x + 3, y - 2, INK)
      shade.addShade(FACE, line, x, y, Shadow(colour: INK, x: 3, y: -2, spread: 9))
      check text.shown(Stay.Kept) == shade.shown(Stay.Kept)
      # Page sets what it turns on whole pixel first, but leaves what turns by nothing.
      for turn in [0.0, 360.0, -720.0]:
        turned = begun()
        turned.addTextTurned(FACE, line, x + 3, y - 2, INK, turn, Place(x: 9, y: 7))
        check text.quads == turned.quads


  test "a turn or a way that is none draws text as it stands, or not at all":
    readFace()
    var line: Line
    line.lay(FACE, Style(size: 20), "a")
    for wrong in [NaN, Inf, -Inf]:
      var (turned, moved, stood) = (begun(), begun(), begun())
      turned.addTextTurned(FACE, line, 50, 40, INK, wrong, Place(x: 50, y: 40))
      check turned.quads.len == 0
      for place in [Place(x: wrong), Place(y: wrong)]:
        turned.addTextTurned(FACE, line, 50, 40, INK, 30, place)
        check turned.quads.len == 0
        (moved, stood) = (begun(), begun())
        moved.addText(FACE, line, 50, 40, INK, moved = place)
        moved.addBox((20.0, 30.0, 40.0, 20.0), StyleBox(ground: INK), moved = place)
        stood.addText(FACE, line, 50, 40, INK)
        stood.addBox((20.0, 30.0, 40.0, 20.0), StyleBox(ground: INK))
        check moved.quads == stood.quads


  test "a border thicker than its box fills it":
    for (radius, thickness) in [(0.0, 1e9), (9.0, 1e9), (9.0, 25.0)]:
      var (thick, full) = (begun(), begun())
      thick.addBox(
        (20.0, 30.0, 60.0, 40.0), StyleBox(radius: radius, border: INK, thickness: thickness)
      )
      full.addBox((20.0, 30.0, 60.0, 40.0), StyleBox(radius: radius, ground: INK))
      let stay = if radius > 0: Stay.Moving else: Stay.Kept
      var most = 0
      for i, share in thick.shown(stay): most = max(most, abs(share - full.shown(stay)[i]))
      checkpoint &"{radius}, {thickness}: {most}"
      check most <= 64

      # Border that lets its background through lies over all of it too.
      thick.clean
      thick.begin(1, (WIDTH, HEIGHT))
      thick.addBox(
        (20.0, 30.0, 60.0, 40.0),
        StyleBox(radius: radius, ground: INK, border: INK, thickness: thickness)
      )
      if radius > 0:
        let over = thick.shown(Stay.Moving, is_second = true)
        check over[50*WIDTH+50] == 255 and over[31*WIDTH+50] == 255


  test "a shadow with a blur or a place that no browser takes is refused by its words":
    for (shadow, words) in [
      (Shadow(colour: INK, blur: -1), "Shadow must have `sigma`"),
      (Shadow(colour: INK, blur: 161), "Shadow must have `sigma`"),
      (Shadow(colour: INK, blur: 1e30), "Shadow must have `sigma`"),
      (Shadow(colour: INK, x: 1e30), "Shape must stand within"),
      (Shadow(colour: INK, y: -40_000), "Shape must stand within"),
    ]:
      var
        plan = begun()
        said = ""
      try: plan.addBox((20.0, 20.0, 50.0, 50.0), StyleBox(shadow: shadow))
      except AssertionDefect as failed: said = failed.msg
      checkpoint $shadow
      check words in said


  test "a line that moves by whole pixels keeps its ink, and so does a colour that changes":
    var plan: Plan
    proc count(across: float; thickness, alpha: float): int =
      ## Count tiles that are kept once frame with one line was added.
      plan.begin(1, (300, 200))
      plan.addLine(
        [Place(x: 9.25 + across, y: 9), Place(x: 80.5 + across, y: 60.25)],
        Colour(red: across / 100, alpha: alpha), thickness
      )
      plan.clean
      plan.stores[Stay.Moving].rank
    let thick = count(0, 3, 0.5)
    check thick > 0 and count(17, 3, 0.25) == thick
    check count(0.5, 3, 0.5) > thick
    let thin = count(0, 1, 0.5)
    check count(17, 1, 0.5) == thin
    check count(17, 1, 0.25) > thin  # Ink of thin line holds alpha of its colour.


  test "a shape larger than any page of coverage shows what its whole ink would show":
    # Each piece shares its page with others, so window here holds no more than one of them.
    randomize(11)
    var
      area: Area
      ink, hole = newSeq[uint8](WIDTH * HEIGHT)
    for kind in ["box", "border", "both", "shadow"]:
      for _ in 1..SAMPLES_LARGE:
        let
          is_circle = rand(3) == 0  # Small one still fills more than page with both coverages.
          wide = if is_circle: rand(1_100..4_000) else: rand(2_100..9_000)
          high = if is_circle: wide else: rand(2_100..9_000)
          radius = if is_circle: wide / 2 else: float(rand(1_000 .. min(wide, high) div 2))
          # Let end of box, of its corner or of some block stand in window, or at its first pixel.
          block_last = 512 * rand(1..3) - 2
          x = rand(-20..299) * rand(1) -
              sample([0, block_last, int(radius), wide div 2, wide - int(radius), wide])
          y = rand(-20..199) * rand(1) -
              sample([0, block_last, int(radius), high div 2, high - int(radius), high])
          seen = Patch(left: -x, top: -y, width: WIDTH, height: HEIGHT)
          edge = Box(right: float(wide), foot: float(high), radius: radius)
          frame: FrameLaid = (float(x), float(y), float(wide), float(high))
          thick = float(rand(2..9))
        var
          plan = begun()
          count_apart = 0
        checkpoint &"{kind} of {wide} by {high} at {x}, {y}, radius {radius}, {thick} thick"
        case kind
        of "box":
          plan.addBox(frame, INK, radius)
          area.inkBox(seen, edge, ink)
        of "border":
          plan.addBox(frame, StyleBox(radius: radius, border: INK, thickness: thick))
          area.inkBorder(seen, edge, thick, ink)
        of "both":
          plan.addBox(frame, StyleBox(radius: radius, border: INK, ground: INK, thickness: thick))
          area.inkBox(seen, edge, ink)
          area.inkOutside(seen, edge.inset(thick), hole)
          if plan.steps.len > 0:
            # Nothing of border shows where box has no ink.
            for i, share in plan.shown(Stay.Moving, is_second = true):
              if ink[i] > 0: count_apart += int(share != int(hole[i]))
        else:
          let
            (small, blur) = (float(rand(20..200)), rand(0.0..40.0))
            spread = float(rand(600..9_000))
            box: FrameLaid = (float(rand(-50..250)), float(rand(-50..150)), small, small)
            seen = Patch(left: -int(box.x), top: -int(box.y), width: WIDTH, height: HEIGHT)
            radius = float(rand(0 .. int(small) div 2))
          plan.addBox(
            box, StyleBox(radius: radius, shadow: Shadow(colour: INK, blur: blur, spread: spread))
          )
          area.inkShadow(
            seen,
            Box(
              left: -spread, top: -spread, right: small + spread, foot: small + spread,
              radius: radius.radiusSpread(spread, int(small), int(small))
            ),
            blur / 2,
            ink
          )
          area.inkBox(seen, Box(right: small, foot: small, radius: radius), hole)
          for i, share in ink.mpairs:
            share = uint8((int(share) * (255 - int(hole[i])) + 127) div 255)
        check plan.steps.len <= 1
        check count_apart == 0
        if plan.steps.len > 0: check @(plan.shown(Stay.Moving)) == ink.mapIt(int(it))
        else: check ink.allIt(it == 0)


  test "a large shape that moves is inked only where it comes into sight":
    var plan: Plan
    proc count(at: float): int =
      ## Count tiles that are kept once frame with one large shape was added there.
      plan.begin(1, (WIDTH, HEIGHT))
      plan.addBox(
        (at, -400.0, 3_000.0, 3_000.0),
        StyleBox(radius: 1_500, border: INK, ground: INK, thickness: 4)
      )
      plan.clean
      plan.stores[Stay.Moving].rank
    let first = count(-200)
    check first > 0 and count(-200) == first
    check count(-203) == first  # Same blocks show.
    check count(-700) in first + 1 .. first + 4
    check count(-200) in first + 1 .. first + 4


  test "a shadow that spreads past the window covers all around its box":
    for scale in [1.0, 3.0]:
      for spread in [9_999.0, 30_000.0, 1e9]:
        for radius in [0.0, 6.0]:
          var plan = begun(scale)
          plan.addBox(
            (20.0, 15.0, 40.0, 30.0),
            StyleBox(radius: radius, shadow: Shadow(colour: INK, spread: spread))
          )
          let box = FrameLaid((20.0, 15.0, 40.0, 30.0)).frameDrawn(scale)
          var count_wrong = 0
          for i, share in plan.shown(Stay.Moving):
            let
              (across, down) = (i mod WIDTH - box.x, i div WIDTH - box.y)
              is_inside = across in 0..<box.width and down in 0..<box.height
              is_middle = across in 20 ..< box.width - 20 and down in 20 ..< box.height - 20
            count_wrong += int((not is_inside and share != 255) or (is_middle and share != 0))
          check count_wrong == 0


  test "a box longer than any number of Skia shows both its ends":
    for (is_tall, style) in [
      (true, StyleBox(radius: 12, ground: INK)),
      (false, StyleBox(radius: 30, border: INK, thickness: 3)),
      (true, StyleBox(radius: 5, shadow: Shadow(colour: INK, x: 2, y: 3, blur: 9, spread: 2))),
      (false, StyleBox(radius: 5, shadow: Shadow(colour: INK, x: 2, y: 3, blur: 9, spread: 2))),
    ]:
      for (at, at_near) in [(20.0, 20.0), (-99_900.0, -900.0), (-50_000.0, -500.0)]:
        for moved in [Place(), Place(x: 0.25, y: -0.5)]:
          # Longer one and shorter one stand with same end in window, or with middle there.
          var (plan, near) = (begun(), begun())
          if is_tall:
            plan.addBox((40.0, at, 90.0, 100_000.0), style, moved)
            near.addBox((40.0, at_near, 90.0, 1_000.0), style, moved)
          else:
            plan.addBox((at, 40.0, 100_000.0, 90.0), style, moved)
            near.addBox((at_near, 40.0, 1_000.0, 90.0), style, moved)
          check plan.shown(Stay.Moving) == near.shown(Stay.Moving)
          check plan.shown(Stay.Moving).anyIt(it > 0)


  test "a line larger than the window shows its whole ink, wherever it slides to":
    randomize(14)
    var
      area: Area
      ink = newSeq[uint8](WIDTH * HEIGHT)
    for _ in 1..SAMPLES_LARGE:
      let
        (is_inside, is_closed, thick) = (rand(3) == 0, rand(1) == 0, sample([0.7, 1.0, 1.5, 6.0]))
        alpha = sample([0.4, 1.0])  # Ink of thin line holds it.
        # Places stand on grid that adds up with way slid, since sum that is rounded moves ink.
        points = newSeqWith(
          rand(2..40), Place(x: rand(-32_000..51_200) / 64, y: rand(-25_600..38_400) / 64)
        )
      var plan: Plan
      for frame in 0..5:
        # It stays as near to window as line may run uncut, or stands still while its cut changes.
        let
          slides = ord(frame > 2)
          (across, down) = (rand(-300..300) * slides, rand(-200..200) * rand(slides))
          (wide, high) = (sample([WIDTH, 40, 150]), sample([HEIGHT, 30, 90]))
        plan.begin(1, (WIDTH, HEIGHT))
        plan.beginCut (0.0, 0.0, float(wide), float(high))
        let moved = points.mapIt(Place(x: it.x + float(across), y: it.y + float(down)))
        if is_inside:
          plan.addInside(moved, INK)
          area.inkInside(Patch(width: WIDTH, height: HEIGHT), moved, ink)
        else:
          plan.addLine(moved, Colour(red: 1, alpha: alpha), thick, is_closed = is_closed)
          area.inkLine(
            Patch(width: WIDTH, height: HEIGHT), moved, thick, 4, is_closed, ink,
            if thick <= 1: alpha else: 1
          )
        plan.endCut
        for i, share in ink.mpairs:
          if i mod WIDTH >= wide or i div WIDTH >= high: share = 0
        checkpoint &"{points} by {across}, {down}, {thick} thick, closed: {is_closed}"
        if plan.steps.len > 0: check @(plan.shown(Stay.Moving)) == ink.mapIt(int(it))
        else: check ink.allIt(it == 0)
        plan.clean
        plan.endFrame


  test "a line that slides is inked only where it comes into sight":
    for scale in [1.0, 1.1, 1.75]:  # Other ones round each place, and otherwise once it slid.
      var plan: Plan
      proc count(across: float): int =
        ## Count tiles that are kept once frame with graph of 30,000 pixels was added there.
        ##   Some of its places stand where digest would go up or down by half of its step.
        let points = (-1_500..1_500).mapIt(
          Place(
            x: 10 * float(it) + (float(it mod 5) / 2_048 + across) / scale,
            y: float(50 + it mod 9) / scale
          )
        )
        plan.begin(scale, (WIDTH, HEIGHT))
        plan.addLine(points, INK)
        plan.clean
        plan.endFrame
        plan.stores[Stay.Moving].rank
      let first = count(0)
      checkpoint &"scale {scale}, {first} at first"
      check first > 0 and count(0) == first
      let slid = count(-7)  # It takes blocks once it slides, which serve from here on.
      check slid > first
      for across in 2..9: check count(-7 * float(across)) <= slid + 2  # One block at most.
      let second = count(-63)
      check second == count(0) and second == count(-63)  # What was inked serves again.
      check count(-1_500) in second + 1 .. second + 6


  test "a line that changes in each frame is inked only as far as it shows, and so is its outline":
    var
      plan: Plan
      ranks: seq[int]
    for frame in 0..9:
      let points = (-50..50).mapIt(
        Place(x: 30 * float(it), y: float(110 + it * (it + frame) mod 9))
      )
      plan.begin(1, (WIDTH, HEIGHT))
      plan.beginCut (100.0, 100.0, 20.0, 20.0)
      for thickness in [4.0, 1.5]: plan.addLine(points, INK, thickness)
      plan.endCut
      plan.clean
      plan.endFrame
      ranks.add plan.stores[Stay.Moving].rank
    check ranks == toSeq(1..10).mapIt(2 * it)  # It is one small tile for each, and no block.


  test "a line that comes back after a pause is new, so the plan recalls none for good":
    var
      plan: Plan
      ranks: seq[int]
    for (turn, left) in [(1, 100.0), (2, 100.0), (3, 100.0), (1, 160.0)]:
      plan.begin(1, (WIDTH, HEIGHT))
      plan.beginCut (left, 100.0, 20.0, 20.0)
      plan.addLine(
        (-50..50).mapIt(Place(x: 30 * float(it), y: float(110 + it * (it + turn) mod 9))), INK
      )
      plan.endCut
      plan.clean
      plan.endFrame
      ranks.add plan.stores[Stay.Moving].rank
    check ranks == [1, 2, 3, 4]


  test "a line that fills several pages of ink is inked once or twice as it slides, and no more":
    var
      plan: Plan
      ranks: seq[int]
    for frame in 0..9:
      plan.begin(1, (2_880, 1_800))
      plan.addLine(
        (0..3_000).mapIt(
          Place(x: 0.9 * float(it) + float(7 * frame), y: 900 + 880 * sin(float(it) / 9))
        ),
        INK
      )
      plan.clean
      let (rank, count_pages) = (plan.stores[Stay.Moving].rank, plan.stores[Stay.Moving].count)
      plan.endFrame
      ranks.add rank
      if frame == 0: check count_pages > 1
    check ranks[4..9].deduplicate.len == 1


  test "a line that runs far past the window shows what it shows where it ends near":
    randomize(12)
    for _ in 1..SAMPLES_LARGE:
      let
        (x, y) = (rand(0.0..300.0), rand(0.0..200.0))
        (turn, far) = (rand(0.0 .. 2 * PI), sample([40_000.0, 1e6, 1e9]))
        thickness = sample([0.7, 1.0, 5.0])
        # Line can begin at place that shows, and its third side passes far from window.
        (first, is_closed) = (rand(2), rand(1) == 0)
      var shares: array[2, Shares]
      for i, length in [2_000.0, far]:
        var
          plan = begun()
          points = @[
            Place(x: x + length * cos(turn), y: y + length * sin(turn)),
            Place(x: x, y: y),
            Place(x: x - length * sin(turn), y: y + length * cos(turn)),
          ]
        if is_closed: points.rotateLeft(first)
        plan.addLine(points, Colour(red: 1, alpha: 0.6), thickness, is_closed = is_closed)
        shares[i] = plan.shown(Stay.Moving)
      # Ink follows ends of side at quarter of pixel, so other end gives other rounding all along.
      #   Both stood as far from true area: 2 to 5 of 255 in mean, and 18 to 32 at most.
      var (most, sum, count) = (0, 0, 0)
      for i, share in shares[0]:
        let apart = abs(share - shares[1][i])
        (most, sum) = (max(most, apart), sum + apart)
        count += int(share > 0)
      checkpoint &"{x}, {y}, {turn}, {far}, {thickness}: {most} of 255 apart, {sum / count} in mean"
      check count > 0 and most <= APART_MOST_LINE and sum / count < APART_MEAN_LINE


  test "a line slides as any other one where its ends stand as far off as a number can say":
    for frame in 0..2:
      var shares: array[3, Shares]
      for i, far in [2_000.0, 1e12, 1e300]:
        var plan: Plan
        for before in 0..frame:  # It takes blocks from second frame on.
          plan.clean
          plan.endFrame
          plan.begin(1, (WIDTH, HEIGHT))
          let across = float(7 * before)
          plan.addLine([Place(x: across - far, y: 50), Place(x: across + far, y: 50)], INK, 3)
        shares[i] = plan.shown(Stay.Moving)
      checkpoint &"frame {frame}"
      check shares[0].anyIt(it == 255) and shares[1] == shares[0] and shares[2] == shares[0]


  test "a line that turns straight back before it runs far off shows all its way":
    for is_across in [false, true]:
      for far in [-9_000.0, 9_000.0]:
        # It goes toward far end last, so what it shows before that lies on same way.
        let ways = [100.0, if far > 0: 20 else: 180, far]
        var
          plan = begun()
          points = ways.mapIt(Place(x: it, y: 60))
        if not is_across: points.applyIt(Place(x: it.y, y: it.x))
        plan.addLine(points, INK, 4)
        let shares = plan.shown(Stay.Moving)
        for at in [30, 90, 150]:
          let is_drawn = if far > 0: at > 20 else: at < 180
          checkpoint &"across: {is_across}, far {far}, {at}"
          check shares[if is_across: 60*WIDTH+at else: at*WIDTH+60] == 255 * ord(is_drawn)


  test "a line as thick as any window is wide shows, on a large window too":
    var plan: Plan
    plan.begin(1, (2_880, 1_800))
    plan.addLine([Place(x: -9e5, y: 900), Place(x: 9e5, y: 900)], INK, 16_000)
    check plan.quads.mapIt(int(it.box[2] - it.box[0]) * int(it.box[3] - it.box[1])).foldl(a + b) ==
        2_880 * 1_800
    for (thickness, miter, words) in [(1e300, 4.0, "Line must have"), (4.0, 1e300, "Joint must")]:
      var said = ""
      try: plan.addLine([Place(x: 9, y: 9), Place(x: 90, y: 9)], INK, thickness, miter)
      except AssertionDefect as failed: said = failed.msg
      checkpoint said
      check words in said


  test "a line whose middle stands far off shows its edge where that is in the window":
    for (far, thickness) in [(100_000.0, 10_100.0), (3_000.0, 10_100.0)]:
      var plan = begun()
      plan.addLine([Place(x: -far, y: -5_000), Place(x: far, y: -5_000)], INK, thickness)
      for i, share in plan.shown(Stay.Moving):
        if i div WIDTH in [0, 49, 50, 199] and i mod WIDTH in [0, 150, 299]:
          check share == (if i div WIDTH < 50: 255 else: 0)


  test "an outline that runs around the window fills what it runs around":
    randomize(13)
    for _ in 1 .. SAMPLES_LARGE div 3:
      var points: seq[Place]
      for _ in 1..rand(3..7):
        let reach = sample([100.0, 100.0, 50_000.0, 1e6])
        points.add Place(x: 150 + rand(-reach..reach), y: 100 + rand(-reach..reach))
      var plan = begun()
      plan.addInside(points, INK)
      let got = plan.shown(Stay.Moving)
      var apart = 0.0
      for y in 0..<HEIGHT:
        for x in 0..<WIDTH:
          if x mod 7 != 0 or y mod 7 != 0: continue  # One pixel of 49 tells enough.
          var count = 0
          for at in 0 ..< SAMPLES_SIDE * SAMPLES_SIDE:
            # Count how often outline runs around sample, by its sides that ray to right meets.
            let
              at_x = float(x) + (float(at mod SAMPLES_SIDE) + 0.5) / float(SAMPLES_SIDE)
              at_y = float(y) + (float(at div SAMPLES_SIDE) + 0.5) / float(SAMPLES_SIDE)
            var turns = 0
            for i, a in points:
              let b = points[(i+1) mod points.len]
              if (a.y <= at_y) == (b.y <= at_y): continue
              if a.x + (at_y - a.y) / (b.y - a.y) * (b.x - a.x) > at_x:
                turns += (if b.y > a.y: 1 else: -1)
            count += int(turns != 0)
          apart += abs(count / (SAMPLES_SIDE * SAMPLES_SIDE) - got[y*WIDTH+x] / 255)
      checkpoint &"{points}: {apart}"
      check apart / float(WIDTH * HEIGHT div 49) < 0.02
