## Run `Ink` suites: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures


# Window alone inks letters and shapes; page has browser for that.
#   Each module binds entry point of shim, which JS backend has none of.
when not defined(js):
  import ../../src/desktop/[ink, ink_letters, ink_shapes]


  const  #  Hold what is sampled, and what page itself draws.
    SIDE_WHOLE = 96  ## Set side of area that shape is inked in at once.
    SIDE_PART = 32  ## Set side of pieces that it is inked in instead.
    TRIALS = 300  ## Count random shapes; each is compared over every pixel of area.
    THICKNESSES = [0.0, 1.0, 1.25, 1.5, 2.0, 3.0, 5.0]
    BORDER_PAGE = [
      [0, 0, 0, 0, 9, 128, 183, 231],
      [0, 0, 0, 91, 245, 110, 71, 23],
      [0, 0, 95, 171, 0, 0, 0, 0],
      [0, 91, 171, 0, 0, 0, 0, 0],
      [9, 245, 0, 0, 0, 0, 0, 0],
      [128, 110, 0, 0, 0, 0, 0, 0],
      [183, 71, 0, 0, 0, 0, 0, 0],
      [231, 23, 0, 0, 0, 0, 0, 0],
    ]
      ## Hold corner of border one pixel wide and 8 round, as Chromium 161 draws it, on 2026-12-25.
    STRAY_PAGE = 6  ## Bound difference from page in any pixel, of 255; largest is 4.

  var
    # Mutable, since area is too large for stack and is inked again for each shape.
    WHOLE, PART: Area  ## Hold shape inked at once, and one piece of it.


  proc total(area: Area): float =
    ## Add up coverage of area, in pixels.
    for row in 0..<area.height:
      for column in 0..<area.width: result += float(area.coverage(column, row)) / 255.0


  proc drawn(area: var Area; box: Box; points: openArray[Place]; thickness, x, y: float) =
    ## Draw box, or line through points where there are any, with first pixel of area at place.
    if points.len == 0:
      area.fill(
        Box(
          left: box.left - x, top: box.top - y, right: box.right - x, foot: box.foot - y,
          radius: box.radius,
        ),
        thickness,
      )
      return
    var moved: seq[Place]
    for point in points: moved.add Place(x: point.x - x, y: point.y - y)
    if thickness == 0: area.fill(moved)
    else: area.stroke(moved, is_closed = points.len mod 2 == 0, thickness, 4.0)



  suite "Ink":
    test "shape inked piece by piece is shape inked whole":
      # Reach beyond area on every side, so edges pass left of piece, over it and under it.
      var count_inked = 0
      for trial in 0..<TRIALS:
        let
          thickness = THICKNESSES[rand(THICKNESSES.high)]
          box = Box(
            left: rand(-30.0..40.0), top: rand(-30.0..40.0), right: rand(50.0..130.0),
            foot: rand(50.0..130.0), radius: rand(0.0..9.0),
          )
        var points: seq[Place]
        if trial mod 2 == 1:
          for _ in 0..rand(2..7):
            points.add Place(x: rand(-40.0..140.0), y: rand(-40.0..140.0))
        WHOLE.clear(SIDE_WHOLE, SIDE_WHOLE)
        WHOLE.drawn(box, points, thickness, 0.0, 0.0)
        if WHOLE.total > 1.0: inc count_inked
        var stray = 0
        for across in 0..<SIDE_WHOLE div SIDE_PART:
          for down in 0..<SIDE_WHOLE div SIDE_PART:
            let (left, top) = (across * SIDE_PART, down * SIDE_PART)
            PART.clear(SIDE_PART, SIDE_PART)
            PART.drawn(box, points, thickness, float(left), float(top))
            for row in 0..<SIDE_PART:
              for column in 0..<SIDE_PART:
                stray = max(stray, abs(
                  int(PART.coverage(column, row)) - int(WHOLE.coverage(left + column, top + row))
                ))
        check stray <= 1  # Fraction of 1/255 is dropped once in each.
      check count_inked > TRIALS * 9 div 10


    test "border of one pixel turns its corner as page's does":
      WHOLE.clear(40, 40)
      WHOLE.fill(Box(left: 0, top: 0, right: 40, foot: 40, radius: 8), 1.0)
      for row, shares in BORDER_PAGE:
        for column, share in shares:
          check abs(int(WHOLE.coverage(column, row)) - share) <= STRAY_PAGE
      # Every corner is one corner, mirrored.
      for row in 0..<40:
        for column in 0..<40:
          check abs(
            int(WHOLE.coverage(column, row)) - int(WHOLE.coverage(39 - column, row))
          ) <= STRAY_PAGE


    test "box fills what it encloses, and border what it leaves":
      for radius in [0.0, 4.0, 16.5]:
        let box = Box(left: 3, top: 5, right: 60, foot: 50, radius: radius)
        WHOLE.clear(SIDE_WHOLE, SIDE_WHOLE)
        WHOLE.fill(box, 0.0)
        let whole = WHOLE.total
        # Round corners take square of radius less quarter of circle, four times.
        check abs(whole - (57.0 * 45.0 - (4.0 - PI) * radius * radius)) < 0.005 * whole
        WHOLE.clear(SIDE_WHOLE, SIDE_WHOLE)
        WHOLE.fill(box, 2.0)
        let border = WHOLE.total
        WHOLE.clear(SIDE_WHOLE, SIDE_WHOLE)
        WHOLE.fill(
          Box(left: 5, top: 7, right: 58, foot: 48, radius: max(0.0, radius - 2)), 0.0
        )
        check abs(border + WHOLE.total - whole) < 0.005 * whole


    test "blur spreads shape and loses none of it":
      WHOLE.clear(SIDE_WHOLE, SIDE_WHOLE)
      WHOLE.fill(Box(left: 40, top: 40, right: 56, foot: 56, radius: 0), 0.0)
      let whole = WHOLE.total
      WHOLE.blur(4.0)
      check WHOLE.coverage(48, 48) < 255 and WHOLE.coverage(34, 48) > 0
      check abs(WHOLE.total - whole) < 0.03 * whole



  func toStep(x, y: int16; kind: ink_letters.Kind): ink_letters.Step =
    ## Write straight step of outline.
    ink_letters.Step(x: x, y: y, kind: kind)


  suite "Ink of Letters":
    test "letter that is one rectangle keeps its height, and any other rounds it to quarter":
      # Bar of 0.6 pixel, as `-` is; second bar beside it makes `=`, whose heights are rounded.
      func bar(x, y: int16): seq[ink_letters.Step] =
        ## Draw bar of 40 by 6 units from its corner, down first.
        @[
          toStep(x, y, Move), toStep(x + 40, y, Line), toStep(x + 40, y + 6, Line),
          toStep(x, y + 6, Line), toStep(x, y, Line),
        ]
      let placing = Placing(scale: 0.1, left: 0.0, top: -8.0)
      WHOLE.clear(12, 12)
      WHOLE.fill(placing, bar(10, 20))
      check abs(WHOLE.total - 4.0 * 0.6) < 0.05
      WHOLE.clear(12, 12)
      WHOLE.fill(placing, bar(10, 20) & bar(10, 50))
      check abs(WHOLE.total - 2 * 4.0 * 0.5) < 0.05


    test "quarter of pixel moves letter along its line, or down it once letter is turned":
      let steps = [toStep(0, 0, Move), toStep(40, 0, Line), toStep(0, 40, Line), toStep(0, 0, Line)]
      func middle(area: Area): Place =
        ## Find middle of what area covers.
        var sum = 0.0
        for row in 0..<area.height:
          for column in 0..<area.width:
            let share = float(area.coverage(column, row))
            sum += share
            result.x += share * (float(column) + 0.5)
            result.y += share * (float(row) + 0.5)
        result = Place(x: result.x / sum, y: result.y / sum)
      for is_turned in [false, true]:
        var places: array[2, Place]
        for i, quarter in [0, 2]:
          WHOLE.clear(24, 24)
          let placing = Placing(
            scale: 0.2, quarter: quarter, is_turned: is_turned, left: -12.0, top: -12.0
          )
          WHOLE.fill(placing, steps)
          places[i] = WHOLE.middle
        let (across, down) = (places[1].x - places[0].x, places[1].y - places[0].y)
        check abs((if is_turned: down else: across) - 0.5) < 0.1
        check abs(if is_turned: across else: down) < 0.1


    test "contrast leaves nothing and all as they are, and thickens lighter ink more":
      WHOLE.clear(3, 1)
      for column, share in [0.0, 0.5, 1.0]: WHOLE.share(column, 0, share)
      var before = 0
      for level in 0..<LEVELS:
        check WHOLE.inked(level, 0, 0) == 0
        check WHOLE.inked(level, 2, 0) == 255
        check int(WHOLE.inked(level, 1, 0)) > before
        before = int(WHOLE.inked(level, 1, 0))
      check luminance(0.0, 0.0, 0.0) == 0
      check luminance(1.0, 1.0, 1.0) == 255
