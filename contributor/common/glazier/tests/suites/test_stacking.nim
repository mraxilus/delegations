## Hold what stands over what, and in what order Tab walks it, as page of Chromium does.
##   Each place of page was read from version 159 on Linux, on 2027-01-02.

{.experimental: "strictFuncs".}

import std/[algorithm, random, strutils, unittest]

import ../../src/glazier/[controls {.all.}, scrolls]

import ./recordings


const  #  Fix window of test.
  HEIGHT = 400.0
  FRAME_ROUND: FrameLaid = (20.0, 20.0, 100.0, 30.0)
  SCENES = 300  ## Try so many random windows.
  ACTS = 20  ## Do so many acts on each.
  COUNT_MOVED_LEAST = 3000  ## Expect control with keyboard after so many of them.
  COUNT_GROWN_LEAST = 4000  ## Expect rows to grow in so many frames.
  COUNT_MOVING_LEAST = 2000  ## Expect part to move in so many of those.

const CORNERS_PAGE = [  #  Give place where each row of pixels of round box begins, from top down.
  (scale: 1.0, radius: 8.0, rows: "4 2 1 1 0"),
  (scale: 1.0, radius: 999.0, rows: "9 7 5 4 3 2 2 1 1 0"),
  (scale: 2.0, radius: 8.0, rows: "5 4 3 2.5 2 1.5 1 1 0.5 0.5 0"),
  (
    scale: 2.0, radius: 999.0,
    rows: "11 9.5 8 7.5 6.5 5.5 5 4.5 4 3.5 3 2.5 2.5 2 2 1.5 1 1 1 0.5 0.5 0.5 0"
  ),
]  ## Hold corners of page; rows after last one begin at edge, and each corner is alike.



suite "Internal: What Stands over What":
  type Round {.pure.} = enum Press, Sheet, Field, List  #  Define what can have round corners.

  proc declare(controls: var Controls; form: Round; scale, radius: float) =
    ## Lay one round box out over scene.
    controls.begin(HEIGHT, SECONDS_FRAME, scale)
    discard controls.press("scene", (0.0, 0.0, 600.0, HEIGHT), KindControl.View)
    case form
    of Round.Press: discard controls.press("round", FRAME_ROUND, radius = radius)
    of Round.Sheet:
      controls.sheet("round", FRAME_ROUND, radius): discard
    of Round.Field: discard controls.field("round", FRAME_ROUND, 0, true, false, radius)
    of Round.List: discard controls.list("round", FRAME_ROUND, 0, true, radius)
    controls.finish


  test "the pointer meets a round corner where it does on the page":
    for form in Round:
      for (scale, radius, rows) in CORNERS_PAGE:
        var controls: Controls
        controls.declare(form, scale, radius)
        let
          places = rows.split(' ')
          count = int(FRAME_ROUND.height * scale)
        for row in 0..<count:
          # Upper corners are alike, and lower ones are their picture in mirror.
          let
            at = min(min(row, count - 1 - row), places.high)
            first = places[at].parseFloat
            y = FRAME_ROUND.y + float(row) / scale
          checkpoint $form & " at scale " & $scale & ", radius " & $radius & ", row " & $row
          for (x, is_met) in [
            (first - 1 / scale, false),
            (first, true),
            (50.0, true),
            (FRAME_ROUND.width - first - 1 / scale, true),
            (FRAME_ROUND.width - first, false),
          ]:
            controls.takeMotion(FRAME_ROUND.x + x, y, SECONDS_FRAME)
            check controls.isPointerTaken == is_met


  test "Tab walks sheets in the order of the document, whatever stands on top":
    # Page had three sheets with `z-index` of 1, 3 and 2, each with two buttons.
    var controls: Controls

    proc draw() =
      ## Lay sheets out from lowest to topmost, each with rank of its place in document.
      controls.begin(HEIGHT, SECONDS_FRAME)
      for (name, rank, at) in [("a", 1, 20.0), ("c", 3, 60.0), ("b", 2, 40.0)]:
        controls.sheet(name, (at, at, 200.0, 200.0), rank = rank):
          for i in 1..2:
            discard controls.press(name & $i, (at + 30.0 * float(i) - 30, at, 30.0, 20.0))
      controls.finish

    proc step(is_back: bool): string =
      ## Strike Tab, and name control that it came to.
      let modifiers = if is_back: {Modifier.Shift} else: {}
      discard controls.takeKeyDown(KeyControl.Tab, modifiers)
      draw()
      for name in ["a1", "a2", "b1", "b2", "c1", "c2"]:
        if controls.answer(name.toId(0)).is_focused: return name

    # First each in turn, and then back.
    draw()
    controls.takeMotion(150, 150, SECONDS_FRAME)
    draw()
    check controls.answer("b".toId(0)).is_over
    var walked: seq[string]
    for is_back in [false, false, false, false, false, false, true, true, true]:
      walked.add step(is_back)
    check walked.join(" ") == "a1 a2 b1 b2 c1 c2 c1 b2 b1"

    # Press on bare sheet sets out from there.
    discard controls.takeButtonDown(ButtonMouse.Left, 150, 250, SECONDS_FRAME)
    discard controls.takeButtonUp(ButtonMouse.Left, 150, 250, SECONDS_FRAME)
    check [step(false), step(true), step(true)] == ["c1", "b2", "b1"]


  test "sheets with ranks walk as sheets that were declared in that order":
    # Same sheets stand apart here, so order of frame changes nothing for pointer.
    type Sheet = object  #  Define sheet of test, and what stands on it.
      name: string
      rank, count: int
      at: float
      is_there, is_grey, is_grouped, is_part: bool

    proc draw(controls: var Controls, sheets: openArray[Sheet], as_ranked: bool) =
      ## Lay out each sheet that is there, in order that caller gives.
      controls.begin(HEIGHT, SECONDS_FRAME)
      for sheet in sheets:
        if not sheet.is_there: continue

        template fill() =
          ## Declare controls of this sheet, each in row of its own.
          for i in 0..<sheet.count:
            discard controls.press(
              sheet.name, (sheet.at, 20 * float(i), 40.0, 20.0),
              if sheet.is_grouped: KindControl.Choice else: KindControl.Button, i,
              is_enabled = not sheet.is_grey or i > 0
            )

        controls.beginSheet(
          "sheet " & sheet.name, (sheet.at, 0.0, 50.0, 200.0),
          rank = if as_ranked: sheet.rank else: 0
        )
        var top = 0.0
        if sheet.is_part:
          controls.part("part " & sheet.name, (sheet.at, 0.0, 50.0, 30.0), 90, top): fill
        elif sheet.is_grouped:
          controls.group("group " & sheet.name): fill
        else: fill()
        controls.endSheet
      controls.finish

    # Do each act on both windows, and read both alike after it.
    var
      random = initRand(20270102)
      count_moved = 0
    for _ in 1..SCENES:
      var sheets: seq[Sheet]
      for i in 0..<random.rand(2..6):
        sheets.add Sheet(
          name: $i, rank: random.rand(1..4), count: random.rand(0..3), at: 60 * float(i),
          is_there: true, is_grey: random.rand(3) == 0, is_grouped: random.rand(3) == 0,
          is_part: random.rand(3) == 0
        )
      var ranked, plain: Controls
      for act in 1..ACTS:
        # Change what stands, in both alike, and then do one act.
        if random.rand(4) == 0:
          let i = random.rand(sheets.high)
          sheets[i].is_there = not sheets[i].is_there
        ranked.draw(sheets, as_ranked = true)
        plain.draw(sheets.sortedByIt(it.rank), as_ranked = false)
        if random.rand(3) == 0:
          let (x, y) = (random.rand(0.0..360.0), random.rand(0.0..200.0))
          for button in [ButtonMouse.Left, ButtonMouse.Right]:
            for controls in [addr ranked, addr plain]:
              discard controls[].takeButtonDown(button, x, y, SECONDS_FRAME)
              discard controls[].takeButtonUp(button, x, y, SECONDS_FRAME)
        else:
          let modifiers = if random.rand(1) == 0: {Modifier.Shift} else: {}
          check ranked.takeKeyDown(KeyControl.Tab, modifiers) ==
              plain.takeKeyDown(KeyControl.Tab, modifiers)
        ranked.draw(sheets, as_ranked = true)
        plain.draw(sheets.sortedByIt(it.rank), as_ranked = false)
        for sheet in sheets:
          for i in 0..<sheet.count:
            let id = sheet.name.toId(i)
            check ranked.answer(id) == plain.answer(id)
            count_moved += int(ranked.answer(id).is_focused)
    check count_moved >= COUNT_MOVED_LEAST


  test "a sheet that says no rank has that of what holds it":
    var controls: Controls
    controls.begin(HEIGHT, SECONDS_FRAME)
    controls.sheet("late", (0.0, 0.0, 90.0, 90.0), rank = 2):
      discard controls.press("one", (0.0, 0.0, 20.0, 20.0))
      controls.sheet("inner", (0.0, 30.0, 90.0, 40.0)):
        discard controls.press("two", (0.0, 30.0, 20.0, 20.0))
    controls.sheet("early", (100.0, 0.0, 90.0, 90.0), radius = 4.0, rank = 1):
      discard controls.press("three", (100.0, 0.0, 20.0, 20.0))
      controls.sheet("last", (100.0, 30.0, 90.0, 40.0), rank = 3):
        discard controls.press("four", (100.0, 30.0, 20.0, 20.0))
    discard controls.press("none", (0.0, 200.0, 20.0, 20.0))
    controls.finish
    for name in ["none", "three", "one", "two", "four", "none"]:
      check controls.takeKeyDown(KeyControl.Tab)
      checkpoint name
      check controls.answer(name.toId(0)).is_focused


  test "a cut lets the pointer and a finger meet its controls inside its box alone":
    var
      controls: Controls
      top = 0.0

    proc draw() =
      ## Lay out heading and rows that pass under it, in part that scrolls, as its program does.
      controls.begin(HEIGHT, SECONDS_FRAME)
      controls.part("part", (0.0, 0.0, 200.0, 100.0), 400, top):
        discard controls.press("heading", (0.0, 0.0, 200.0, 20.0))
        controls.cut((0.0, 20.0, 200.0, 60.0)):
          for i in 0..3:
            discard controls.press("row", (0.0, 20 + 30 * float(i) - top, 200.0, 30.0), index = i)
      discard controls.press("under", (0.0, 100.0, 200.0, 20.0))
      controls.finish

    # Move pointer over each, where rows stand 10 pixels up.
    draw()
    top = 10  # First row stands from 10 to 40 now, and third one from 70 to 100.
    for _ in 1..2: draw()
    for (y, met, place) in [
      (15.0, "heading", 0), (19.0, "heading", 0), (20.0, "row", 0), (39.0, "row", 0),
      (40.0, "row", 1), (79.0, "row", 2), (81.0, "", 0), (99.0, "", 0), (105.0, "under", 0),
    ]:
      checkpoint "at " & $y
      check controls.takeMotion(50, y, SECONDS_FRAME)
      for (name, count) in [("heading", 1), ("row", 4), ("under", 1)]:
        for i in 0..<count:
          check controls.answer(name.toId(i)).is_over == ((name, i) == (met, place))

    # Finger beside what is cut meets what shows there.
    for (y, met) in [(12.0, "heading"), (26.0, "row"), (110.0, "under")]:
      checkpoint "finger at " & $y
      check controls.takeFingerDown(1, 50, y, SECONDS_FRAME)
      check controls.takeFingerUp(1, 50, y, SECONDS_FRAME)
      draw()
      check controls.answer(met.toId(0)).is_pressed

    # Tab comes to each in order, and wheel over bare room of cut moves part.
    controls.focus("heading")
    for _ in 1..2: draw()
    for i in 0..3:
      check controls.takeKeyDown(KeyControl.Tab)
      check controls.answer("row".toId(i)).is_focused
    draw()
    top = 10
    draw()
    check controls.takeTurn(50, 90, -1, SECONDS_FRAME, {})
    for i in 1..60:
      controls.begin(HEIGHT, float(i))
      controls.part("part", (0.0, 0.0, 200.0, 100.0), 400, top):
        controls.cut((0.0, 20.0, 200.0, 60.0)): discard
      controls.finish
    check top == 10 + PIXELS_TURN


  test "a cut takes no name that a control can have":
    var controls: Controls
    controls.begin(HEIGHT, SECONDS_FRAME)
    for i in 0..2: discard controls.press("cut", (0.0, 0.0, 20.0, 20.0), index = i)
    controls.cut((0.0, 0.0, 50.0, 50.0)):
      discard controls.press("cut", (0.0, 0.0, 20.0, 20.0), index = 3)
    controls.finish
    check controls.standing.len == 4


  test "a cut inside a cut leaves what both share, and Tab never sets out from one":
    var controls: Controls

    proc draw(is_all: bool) =
      ## Lay out two controls inside two cuts, or only those around them.
      controls.begin(HEIGHT, SECONDS_FRAME)
      discard controls.press("first", (0.0, 300.0, 50.0, 20.0))
      controls.cut((0.0, 0.0, 60.0, 60.0)):
        controls.cut((30.0, 30.0, 60.0, 60.0)):
          if is_all: discard controls.press("one", (0.0, 0.0, 200.0, 200.0))
        if is_all: discard controls.press("two", (0.0, 0.0, 200.0, 10.0))
      discard controls.press("last", (0.0, 330.0, 50.0, 20.0))
      controls.finish

    draw(is_all = true)
    for (x, y, is_one, is_two) in [
      (45.0, 45.0, true, false), (29.0, 45.0, false, false), (45.0, 29.0, false, false),
      (60.0, 45.0, false, false), (45.0, 60.0, false, false), (45.0, 5.0, false, true),
      (60.0, 5.0, false, false),
    ]:
      check controls.takeMotion(x, y, SECONDS_FRAME) == (is_one or is_two)  # Cut takes nothing.
      checkpoint "at " & $x & ", " & $y
      check controls.answer("one".toId(0)).is_over == is_one
      check controls.answer("two".toId(0)).is_over == is_two
    # Control in cut leaves, and other cuts take its place among them.
    for (is_back, name) in [(false, "last"), (true, "first")]:
      draw(is_all = true)
      controls.focus("two")
      draw(is_all = true)
      draw(is_all = false)
      check controls.takeKeyDown(KeyControl.Tab, if is_back: {Modifier.Shift} else: {})
      check controls.answer(name.toId(0)).is_focused
    # Cut of next frame has place that cut of this one had, and stands behind other control.
    for names in [@["before", "", "two", "after", "end"], @["after", "", "end"]]:
      controls.begin(HEIGHT, SECONDS_FRAME)
      for i, name in names:
        if name == "":
          controls.cut((0.0, 0.0, 60.0, 60.0)): discard
        else: discard controls.press(name, (0.0, 20 * float(i), 50.0, 20.0))
      controls.focus("two")
      controls.finish
    check controls.takeKeyDown(KeyControl.Tab)
    check controls.answer("after".toId(0)).is_focused


  test "a part whose rows above grow goes on as if they had not, whatever moves it":
    # Both windows do each act alike. Rows of one grow, and its program says so.
    type Rows = object  #  Define window with part, and how much its rows grew.
      controls: Controls
      top, grown: float

    proc draw(rows: var Rows; now, growing: float) =
      ## Lay out part, and say once its rows are laid out that so much stands above them now.
      rows.controls.begin(HEIGHT, now)
      rows.grown += growing
      rows.controls.part("part", (0.0, 0.0, 100.0, 100.0), 1e6 + rows.grown, rows.top): discard
      if growing != 0: rows.controls.shift("part", rows.top, growing)
      rows.controls.finish

    # Scroll both windows through same acts, and compare each frame.
    var
      random = initRand(20270103)
      (count_grown, count_moving) = (0, 0)
    for _ in 1..SCENES:
      var
        (still, growing) = (Rows(top: 5e5), Rows(top: 5e5))
        now = 0.0
        finger = 0
        y = 50.0
      for _ in 1..ACTS:
        # Do one act in both.
        let (act, notches) = (random.rand(5), float(random.rand(1)) - 2)
        for rows in [addr still, addr growing]:
          case act
          of 0: discard rows.controls.takeTurn(50, 50, notches, now, {})
          of 1: discard rows.controls.takeTurn(50, 50, 0.3, now, {})
          of 2:
            if rows.controls.takeButtonDown(ButtonMouse.Left, 50, 50, now):
              discard rows.controls.takeButtonUp(ButtonMouse.Left, 50, 50, now)
            discard rows.controls.takeKeyDown(KeyControl.PageDown)
            discard rows.controls.takeKeyUp(KeyControl.PageDown)
          of 3: discard rows.controls.takeFingerDown(finger, 50, y, now)
          of 4: discard rows.controls.takeFingerMotion(finger, 50, y - 40, now)
          else: discard rows.controls.takeFingerUp(finger, 50, y - 60, now)
        # Draw some frames, in some of which rows grow or shrink.
        for _ in 1..random.rand(1..4):
          now += SECONDS_FRAME
          let by = if random.rand(2) == 0: float(random.rand(-90..90)) else: 0.0
          still.draw(now, 0)
          growing.draw(now, by)
          count_grown += int(by != 0)
          count_moving += int(by != 0 and growing.controls.isMoving)
          check abs(growing.top - growing.grown - still.top) < 1e-6
          check still.controls.isMoving == growing.controls.isMoving
        # Program can say so between two frames too.
        growing.controls.shift("part", growing.top, 25)
        growing.grown += 25
    check count_grown >= COUNT_GROWN_LEAST and count_moving >= COUNT_MOVING_LEAST

    # Tab sent part to its control since last frame, which has not stood there yet.
    var
      controls: Controls
      top = 0.0
    for is_first in [true, false]:
      controls.begin(HEIGHT, 1)
      controls.part("part", (0.0, 0.0, 100.0, 100.0), 900, top):
        discard controls.press("far", (0.0, 400 - top, 100.0, 20.0))
      controls.finish
      if not is_first: break
      check controls.takeKeyDown(KeyControl.Tab)
      controls.shift("part", top, 30)
    check top == 390  # It came to middle of part, at 360, and rows grew by 30.
