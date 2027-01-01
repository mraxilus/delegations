## Hold what plan of frame says, where no pixel has to be drawn for it.
##   `tests/window/suite_panes.nim` holds its pixels, against page and against slow painter.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]

import ../../src/glazier/[areas, extents, plans, stores]

const INK = Colour(red: 1, alpha: 0.5)  ## Hold colour of each thing here.

func begun(scale = 1.0): Plan = result.begin(scale, (300, 200))
  ## Give plan of frame on window of that size.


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
