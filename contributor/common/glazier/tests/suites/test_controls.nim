## Hold what pointer, finger and keys do to controls, as page of Chromium does it on Linux.
##   `controls_page.nim` gives acts and what each one left there; rules follow same acts here.
##   Law that page cannot show stands apart: what program asks, and what it must not do.
##   Not covered: screen that person touches, since Playwright sent each finger.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strutils, unittest]

import ../../src/glazier/[controls, lists, scrolls]

import ./[controls_page, recordings]


const  #  Fix window of test, and how long each thing is given.
  SIZE = (width: 600.0, height: 400.0)
  COUNT_ACTS_LEAST = 1360  ## Expect so many acts of page.
  COUNT_TAPS_LEAST = 400  ## Expect so many taps beside small controls.
  COUNT_TAPS_CUT_LEAST = 200  ## Expect so many taps at edges of part.
  COUNT_TOPS_LEAST = 180  ## Expect so many places of part that Tab moved.

const  #  Fix two controls and sheet, each far from others, and part at corner of window.
  FRAME_ONE: FrameLaid = (20.0, 20.0, 100.0, 30.0)
  FRAME_TWO: FrameLaid = (20.0, 80.0, 100.0, 30.0)
  FRAME_SHEET: FrameLaid = (200.0, 20.0, 200.0, 200.0)
  FRAME_PART: FrameLaid = (0.0, 0.0, 100.0, 100.0)

type  #  Define page that recording drove.
  Page = object  ## Define page of recording, and what its last frame said.
    controls: Controls
    now: float
    place: tuple[x, y: float]  ## Hold where pointer stands.
    top_s, top_i: float
    is_enabled, is_standing: bool  ## Tell whether `a` is enabled, and whether `b` stands.
    held, over, focused, ringed, pressed: string


func initPage(): Page =
  ## Open page as recording did, its pointer far from each control.
  Page(place: (590.0, 390.0), is_enabled: true, is_standing: true, pressed: "-")


proc note(page: var Page, name: string, answer: Press) =
  ## Keep name of control where answer says something of it.
  if answer.is_held: page.held = name
  if answer.is_over and name != "I": page.over = name  # Recording names controls alone there.
  if answer.is_focused: page.focused = name
  if answer.is_ringed: page.ringed = name
  if answer.is_pressed:
    check page.pressed == "-"
    page.pressed = name


proc lay(page: var Page; name: string; x, y: float; kind = KindControl.Button; is_enabled = true) =
  ## Declare control of size that each one has, and keep what it answers.
  page.note(name, page.controls.press(name, (x, y, 100.0, 30.0), kind, is_enabled = is_enabled))


proc frame(page: var Page) =
  ## Lay page out once, as its document and its style sheet have it.
  page.now += SECONDS_FRAME
  (page.held, page.over, page.focused, page.ringed) = ("-", "-", "-", "-")

  page.controls.begin(SIZE.height, page.now)
  page.note("v", page.controls.press("v", (0.0, 0.0, SIZE.width, SIZE.height), KindControl.View))
  page.lay("a", 20, 20, is_enabled = page.is_enabled)
  page.lay("n", 20, 60, KindControl.Name)
  if page.is_standing: page.lay("b", 20, 100)
  page.lay("d", 20, 140, is_enabled = false)
  page.lay("l", 20, 180, KindControl.Link)
  page.lay("t", 20, 220, KindControl.Tick)
  page.controls.part("S", (300.0, 20.0, 200.0, 200.0), 900, page.top_s):
    page.lay("s1", 320, 30 - page.top_s)
    page.controls.part("I", (320.0, 80.0 - page.top_s, 150.0, 100.0), 200, page.top_i): discard
    page.note("I", page.controls.answerPart("I"))
    page.lay("s2", 320, 620 - page.top_s)
  page.controls.sheet("P", (60.0, 170.0, 120.0, 120.0)): page.lay("p1", 70, 200)
  page.controls.finish


proc change(page: var Page, act: string) =
  ## Do act that changes page itself.
  case act
  of "remove": page.is_standing = false
  of "restore": page.is_standing = true
  of "disable": page.is_enabled = false
  of "enable": page.is_enabled = true
  else: doAssert false, "Act must be known; got `" & act & "`."


func state(page: Page): seq[string] =
  ## Say what last frame showed, as recording writes it.
  @[
    page.held, page.over, page.focused, page.ringed, page.pressed, $int(round(page.top_s)),
    $int(round(page.top_i))
  ]



suite "Internal: Controls as on Page":
  test "each act leaves each control as the page of Chromium left it":
    var
      page = initPage()
      is_by_finger = false
      is_grey = false  # Whether button went down while `a` was grey.
      count = 0
      history: seq[string]
    for line in ACTS_PAGE.strip.splitLines:
      if line.startsWith("# "):
        page = initPage()
        is_by_finger = line == "# finger"
        is_grey = false
        history = @[line]
        if not is_by_finger: page.controls.takeMotion(page.place.x, page.place.y, 0)
        page.rest
        continue
      let (act, expected) = (line.split(" | ")[0], line.split(" | ")[1].split(' '))
      page.act(act)
      history.add line
      inc count

      # Leave out what page shows otherwise, each for reason that `PROVENANCE.md` gives.
      var (stated, found) = (expected, page.state)
      for i in [0, 4]:
        # Scene and sheet are no control.
        if stated[i] in ["v", "d", "P", "S", "I"]: stated[i] = "-"
      if act.startsWith("down"): is_grey = not page.is_enabled
      if stated[0] == "a" and is_grey: stated[0] = "-"  # Page shows grey one held.
      # Page shows link held past its focus.
      if stated[0] == "l" and found[0] == "-": stated[0] = "-"
      if is_by_finger: (stated[0], stated[1]) = (found[0], "-")  # Look of tap has test of its own.
      if act == "down right": stated[0] = found[0]  # Page ends look at next act alone.
      checkpoint history[max(0, history.high-7)..^1].join("\n") & "\n  got " & found.join(" ")
      check found == stated
      if page.pressed == "-" and not is_by_finger: check not page.controls.isMoving
      if act.startsWith("tap"): page.rest  # Recording waited there too.
    check count >= COUNT_ACTS_LEAST


  test "a finger beside small controls presses the one that it presses on the page":
    var
      controls: Controls
      count = 0

    proc frame(controls: var Controls, now: float): string =
      ## Lay out nine controls of page, and name one that was pressed.
      result = "-"
      controls.begin(SIZE.height, now)
      controls.sheet("page", (0.0, 0.0, SIZE.width, SIZE.height)):
        for (name, frame, kind) in [
          ("k1", (100.0, 100.0, 14.0, 14.0), KindControl.Tick),
          ("k2", (118.0, 100.0, 14.0, 14.0), KindControl.Tick),
          ("k3", (100.0, 118.0, 14.0, 14.0), KindControl.Tick),
          ("w", (150.0, 100.0, 120.0, 24.0), KindControl.Button),
          ("h", (290.0, 60.0, 16.0, 90.0), KindControl.Button),
          ("l", (100.0, 150.0, 60.0, 14.0), KindControl.Link),
          ("g", (180.0, 150.0, 30.0, 30.0), KindControl.Button),
          ("u", (225.0, 160.0, 60.0, 24.0), KindControl.Button),
          ("n", (320.0, 100.0, 20.0, 20.0), KindControl.Name),
        ]:
          if controls.press(name, frame, kind, is_enabled = name != "g").is_pressed: result = name
        controls.sheet("z", (240.0, 140.0, 60.0, 60.0)): discard
      controls.finish

    discard controls.frame(0)
    for tap in TAPS_PAGE.strip.multiReplace({"\n": "; "}).split("; "):
      let
        words = tap.split(' ')
        (x, y, now) = (words[0].parseFloat, words[1].parseFloat, float(count))
      discard controls.takeFingerDown(1, x, y, now)
      discard controls.takeFingerUp(1, x, y, now)
      checkpoint tap
      check controls.frame(now) == words[2]
      inc count
    check count >= COUNT_TAPS_LEAST


  test "a finger at the edge of a part presses the row that it presses on the page":
    var count = 0
    for tap in TAPS_CUT_PAGE.strip.multiReplace({"\n": "; "}).split("; "):
      let
        words = tap.split(' ')
        (x, y) = (words[1].parseFloat, words[2].parseFloat)
      var
        controls: Controls
        top = words[0].parseFloat

      proc frame(controls: var Controls, now: float): string =
        ## Lay out part with seven buttons in it, and one below it.
        result = "-"
        controls.begin(SIZE.height, now)
        controls.sheet("page", (0.0, 0.0, SIZE.width, SIZE.height)):
          controls.part("part", (100.0, 100.0, 120.0, 80.0), 400, top):
            for i in 0..6:
              let
                left = if i mod 2 == 1: 160.0 else: 105.0
                width = if i mod 3 > 0: 50.0 else: 90.0
                frame: FrameLaid = (left, 110 + 30 * float(i) - top, width, 24.0)
              if controls.press("b", frame, index = i).is_pressed: result = "b" & $i
          if controls.press("o", (100.0, 186.0, 50.0, 20.0)).is_pressed: result = "o"
        controls.finish

      discard controls.frame(0)
      discard controls.takeFingerDown(1, x, y, 1)
      discard controls.takeFingerUp(1, x, y, 1)
      checkpoint tap
      check controls.frame(1) == words[3]
      inc count
    check count >= COUNT_TAPS_CUT_LEAST


  test "Tab shows a control of any height where the page shows it":
    var count = 0
    for row in TOPS_PAGE.strip.multiReplace({"\n": "; "}).split("; "):
      let numbers = row.split(' ').mapIt(it.parseFloat)
      var
        controls: Controls
        top = numbers[2]

      proc frame(controls: var Controls) =
        ## Lay out part with one button in it, as page has them.
        controls.begin(SIZE.height, 0)
        controls.part("part", (0.0, 40.0, 100.0, 100.0), 400, top):
          discard controls.press("it", (0.0, 40 + numbers[0] - top, 50.0, numbers[1]))
        controls.finish

      controls.frame
      check controls.takeKeyDown(KeyControl.Tab)
      controls.frame
      checkpoint row
      check top == numbers[3]
      inc count
    check count >= COUNT_TOPS_LEAST


  test "each kind of control is pressed by the keys that press it on the page":
    for kind in KindControl:
      for key in [KeyControl.Space, KeyControl.Enter]:
        var controls: Controls

        proc isPressed(controls: var Controls): bool =
          ## Draw one frame, and tell whether control was pressed before it.
          controls.begin(SIZE.height, 0)
          result = controls.press("it", (10.0, 10.0, 50.0, 20.0), kind).is_pressed
          controls.finish
        check not controls.isPressed
        let is_stop = controls.takeKeyDown(KeyControl.Tab)
        check is_stop == (kind != KindControl.Name)
        discard controls.takeKeyUp(KeyControl.Tab)
        check not controls.isPressed

        # Enter presses as it goes down, and Space as it lifts.
        let
          has_space = kind in {KindControl.Button, KindControl.Tick, KindControl.Choice}
          has_enter = kind in {KindControl.Button, KindControl.Link}
          is_pressing = if key == KeyControl.Space: has_space else: has_enter
        check controls.takeKeyDown(key) == is_pressing
        check controls.isPressed == (is_pressing and key == KeyControl.Enter)
        check controls.takeKeyDown(key, is_repeated = true) == is_pressing
        check controls.isPressed == (is_pressing and key == KeyControl.Enter)
        check controls.takeKeyUp(key) == is_pressing
        check controls.isPressed == (is_pressing and key == KeyControl.Space)


  test "a button that lifts, and a tap, end the hold of Space, as on the page":
    # Each was asked of button, tick and choice there. Both press only where Space lifts first.
    type Act {.pure.} = enum  #  Define acts; first two are of Space.
      Strike, Lift, Down, Up, Right, Away, Tap
    for (acts, pressed) in [
      (@[Act.Strike, Act.Tap, Act.Lift], @[false, true, false]),
      (@[Act.Strike, Act.Down, Act.Up, Act.Lift], @[false, false, true, false]),
      (@[Act.Strike, Act.Down, Act.Lift, Act.Up], @[false, false, true, true]),
      (@[Act.Strike, Act.Down, Act.Away, Act.Up, Act.Lift], @[false, false, false, false, false]),
      (@[Act.Strike, Act.Right, Act.Lift], @[false, false, false]),
      (@[Act.Down, Act.Strike, Act.Up, Act.Lift], @[false, false, true, false]),
      (@[Act.Down, Act.Strike, Act.Lift, Act.Up], @[false, false, true, true]),
    ]:
      var
        controls: Controls
        now = 0.0
        x = 30.0

      proc frame(controls: var Controls): Press =
        ## Lay one button out.
        now += SECONDS_FRAME
        controls.begin(SIZE.height, now)
        result = controls.press("one", FRAME_ONE)
        controls.finish

      # Do each act, and read what frame after it says.
      controls.focus("one")
      discard controls.frame
      for i, act in acts:
        case act
        of Act.Strike: discard controls.takeKeyDown(KeyControl.Space)
        of Act.Lift: discard controls.takeKeyUp(KeyControl.Space)
        of Act.Down: discard controls.takeButtonDown(ButtonMouse.Left, 30, 30, now)
        of Act.Up: discard controls.takeButtonUp(ButtonMouse.Left, x, 30, now)
        of Act.Right:
          discard controls.takeButtonDown(ButtonMouse.Right, 30, 30, now)
          discard controls.takeButtonUp(ButtonMouse.Right, 30, 30, now)
        of Act.Away:
          x = 300
          controls.takeMotion(x, 30, now)
        of Act.Tap:
          discard controls.takeFingerDown(7, 30, 30, now)
          discard controls.takeFingerUp(7, 30, 30, now)
        checkpoint $acts & " " & $act
        check controls.frame.is_pressed == pressed[i]



suite "Internal: Controls":
  type Buttons = object  #  Define window with two buttons and sheet beside them.
    controls: Controls
    now: float
    one, two: Press

  proc frame(window: var Buttons, kind = KindControl.Button, is_one = true) =
    ## Lay window out once.
    window.now += SECONDS_FRAME
    window.controls.begin(SIZE.height, window.now)
    if is_one: window.one = window.controls.press("one", FRAME_ONE, kind)
    window.two = window.controls.press("two", FRAME_TWO, kind)
    window.controls.sheet("sheet", FRAME_SHEET): discard
    window.controls.finish

  proc open(): Buttons =
    ## Open window, and draw it once.
    result.frame

  proc click(window: var Buttons; x, y: float): bool =
    ## Press and let go left button, and tell whether controls took both.
    result = window.controls.takeButtonDown(ButtonMouse.Left, x, y, window.now)
    if window.controls.takeButtonUp(ButtonMouse.Left, x, y, window.now) != result: result = false


  test "one frame answers one press, and asks for that frame first":
    var window = open()
    check not window.controls.isAnswering
    check window.click(30, 30)
    check window.controls.isAnswering and window.controls.isMoving
    window.frame
    check window.one.is_pressed and not window.two.is_pressed
    check not window.controls.isAnswering
    window.frame
    check not window.one.is_pressed


  test "a window that rests is asked for a frame by each look that changes, and by no other act":
    var window = open()

    template expectFrame(is_asked: bool, act: untyped) =
      ## Do act, and expect that it asks for frame or not; frame then shows it.
      ##   Press asks for one more, since its answer changes what same frame drew before it.
      act
      if window.controls.isAnswering:
        window.frame
      check window.controls.isMoving == is_asked
      window.frame
      check not window.controls.isMoving

    expectFrame(false): window.controls.takeMotion(150, 30, window.now)
    expectFrame(true): window.controls.takeMotion(30, 30, window.now)
    expectFrame(false): window.controls.takeMotion(40, 30, window.now)
    expectFrame(true): window.controls.takeMotion(30, 90, window.now)
    expectFrame(true):
      discard window.controls.takeButtonDown(ButtonMouse.Left, 30, 90, window.now)
    expectFrame(true): window.controls.takeMotion(31, 90, window.now)  # Bar follows pointer.
    expectFrame(true): window.controls.takeMotion(150, 30, window.now)
    expectFrame(true):
      discard window.controls.takeButtonUp(ButtonMouse.Left, 150, 30, window.now)
    expectFrame(true): discard window.controls.takeKeyDown(KeyControl.Other)  # Ring shows now.
    expectFrame(false): discard window.controls.takeKeyDown(KeyControl.Other)
    expectFrame(true): discard window.controls.takeKeyDown(KeyControl.Tab)
    expectFrame(true): discard window.controls.takeKeyDown(KeyControl.Space)
    expectFrame(true): discard window.controls.takeKeyUp(KeyControl.Space)
    expectFrame(true): window.controls.blur
    expectFrame(false): discard window.controls.takeKeyDown(KeyControl.Other)
    expectFrame(false):  # Scene has it.
      discard window.controls.takeButtonDown(ButtonMouse.Left, 150, 30, window.now)
    expectFrame(false): window.controls.takeMotion(160, 30, window.now)


  test "an error in the answer to a press leaves that press answered":
    var
      window = open()
      saves = 0

    proc frame(window: var Buttons) =
      ## Lay window out, and fail where its button is pressed.
      window.controls.begin(SIZE.height, 0)
      if window.controls.press("one", FRAME_ONE).is_pressed:
        inc saves
        raise newException(IOError, "disk is full")
      window.controls.finish

    check window.click(30, 30)
    expect IOError: window.frame
    check not window.controls.isAnswering
    for _ in 1..3: window.frame
    check saves == 1
    # Boxes of last whole frame answer acts meanwhile.
    window.controls.begin(SIZE.height, 0)
    discard window.controls.press("other", (300.0, 300.0, 50.0, 50.0))
    window.controls.begin(SIZE.height, 0)
    check window.controls.takeMotion(30, 30, 0) and not window.controls.takeMotion(310, 310, 0)


  test "a control that turns grey in the frame that answers it is not pressed":
    var window = open()
    check window.click(30, 30)
    window.controls.begin(SIZE.height, window.now)
    check not window.controls.press("one", FRAME_ONE, is_enabled = false).is_pressed
    window.controls.finish


  test "a row that is named by a number of its own keeps its press, whichever rows left before it":
    var
      controls: Controls
      rows = @[11, 12, 13, 14]
      pressed: seq[int]

    proc frame(controls: var Controls) =
      ## Lay out rows that stand below each other.
      controls.begin(SIZE.height, 0)
      for i, row in rows:
        let frame: FrameLaid = (0.0, 30.0 * float(i), 100.0, 30.0)
        if controls.press("row", frame, index = row).is_pressed: pressed.add row
      controls.finish

    controls.frame
    # Row goes up under pointer that holds it, so next one stands there as it lifts.
    check controls.takeButtonDown(ButtonMouse.Left, 5, 65, 0)
    controls.frame
    rows.delete 0
    controls.frame
    check controls.takeButtonUp(ButtonMouse.Left, 5, 65, 0)
    controls.frame
    check pressed.len == 0
    # Row goes up between act and frame that answers it.
    check controls.takeButtonDown(ButtonMouse.Left, 5, 35, 0)
    check controls.takeButtonUp(ButtonMouse.Left, 5, 35, 0)
    rows.delete 0
    controls.frame
    check pressed == [13]


  test "a press that no frame asked for is forgotten":
    var window = open()
    check window.click(30, 30)
    window.frame(is_one = false)
    check not window.two.is_pressed
    window.frame
    check not window.one.is_pressed


  test "who has the button has the pointer, wherever it goes":
    var window = open()
    # Scene keeps drag that began on it, also over sheet.
    check not window.controls.takeButtonDown(ButtonMouse.Left, 500, 300, window.now)
    check not window.controls.takeMotion(250, 100, window.now)
    check not window.controls.isPointerTaken
    check not window.controls.takeButtonUp(ButtonMouse.Left, 250, 100, window.now)
    check window.controls.isPointerTaken
    # Sheet keeps one that began on it, also over scene.
    check window.controls.takeButtonDown(ButtonMouse.Left, 250, 100, window.now)
    check window.controls.takeMotion(500, 300, window.now)
    check window.controls.isPointerTaken
    # Each button belongs to who had first one, until all are up.
    check window.controls.takeButtonDown(ButtonMouse.Right, 500, 300, window.now)
    check window.controls.takeButtonUp(ButtonMouse.Left, 500, 300, window.now)
    check window.controls.takeMotion(501, 300, window.now)
    check window.controls.takeButtonUp(ButtonMouse.Right, 500, 300, window.now)
    check not window.controls.takeMotion(500, 300, window.now)
    check not window.controls.isPointerTaken


  test "presses count in row wherever they fall, as the page counts them":
    # Hand of X11 pressed words, button and bare page of Chromium 159, on 2027-01-02.
    var window = open()
    let
      (words, bare) = ((x: 250.0, y: 100.0), (x: 500.0, y: 300.0))  # Sheet, and nothing.
      on_button = (x: 30.0, y: 30.0)
    for place in [words, bare, on_button]:
      window.now += 1
      for count in [1, 2, 3, 1, 2]:
        discard window.controls.takeButtonDown(ButtonMouse.Left, place.x, place.y, window.now)
        check window.controls.presses == count
        discard window.controls.takeButtonUp(ButtonMouse.Left, place.x, place.y, window.now)
        check window.controls.presses == count
        window.frame
      # Row ends by time, by way, and by other button.
      for (seconds, way, button, count) in [
        (0.6, 0.0, ButtonMouse.Left, 1), (0.1, 3.0, ButtonMouse.Left, 1),
        (0.1, 3.0, ButtonMouse.Left, 2), (0.1, 3.0, ButtonMouse.Right, 0),
        (0.1, 3.0, ButtonMouse.Left, 1),
      ]:
        window.now += seconds
        discard window.controls.takeButtonDown(button, place.x + way, place.y, window.now)
        discard window.controls.takeButtonUp(button, place.x + way, place.y, window.now)
        check (seconds, way, button, window.controls.presses) == (seconds, way, button, count)


  test "a pointer that left the window stands over nothing":
    var window = open()
    check window.controls.takeMotion(30, 30, window.now)
    window.frame
    check window.one.is_over and window.controls.place == some((x: 30.0, y: 30.0))
    check window.controls.takeButtonDown(ButtonMouse.Left, 30, 30, window.now)
    window.controls.takeLeave(window.now)
    window.frame
    check window.one.is_held and not window.one.is_over  # Button is down still.
    check window.controls.takeButtonUp(ButtonMouse.Left, 700, 30, window.now)
    check not window.controls.isAnswering
    window.controls.takeLeave(window.now)
    check not window.controls.isPointerTaken and window.controls.place.isNone
    window.frame
    check not window.one.is_over


  test "a control counts how long the pointer has rested over it":
    var window = open()
    window.controls.takeMotion(30, 30, window.now)
    let begun = window.now
    for _ in 1..30:
      window.frame
      check abs(window.one.rested - (window.now - begun)) < 1e-9
      check window.two.rested == 0
      window.controls.takeMotion(30, 30, window.now)  # Same place is no motion.
    window.controls.takeMotion(31, 30, window.now)
    window.frame
    check abs(window.one.rested - SECONDS_FRAME) < 1e-9
    # Control that comes under pointer counts from there.
    window.frame(is_one = false)
    window.frame
    window.frame
    check abs(window.one.rested - SECONDS_FRAME) < 1e-9


  test "a key stays with who had it first":
    var window = open()
    # Scene has Space that went down before any control had keyboard.
    check not window.controls.takeKeyDown(KeyControl.Space)
    check window.controls.takeKeyDown(KeyControl.Tab)
    check not window.controls.takeKeyDown(KeyControl.Space, is_repeated = true)
    check not window.controls.takeKeyUp(KeyControl.Space)
    window.frame
    check window.one.is_focused and not window.one.is_pressed
    # Control has Enter until it lifts, though scene took keyboard meanwhile.
    check window.controls.takeKeyDown(KeyControl.Enter)
    window.frame
    window.controls.blur
    check window.controls.takeKeyUp(KeyControl.Enter)
    check not window.controls.takeKeyUp(KeyControl.Enter)
    check not window.controls.takeKeyDown(KeyControl.Enter, is_repeated = true)


  test "a control that turns grey while it is held looks held no more, and is pressed once it may":
    for is_enabled_last in [false, true]:
      var controls: Controls

      proc frame(controls: var Controls, is_enabled: bool): Press =
        ## Lay out one control, grey or not.
        controls.begin(SIZE.height, 0)
        result = controls.press("one", FRAME_ONE, is_enabled = is_enabled)
        controls.finish

      discard controls.frame(is_enabled = true)
      check controls.takeButtonDown(ButtonMouse.Left, 30, 30, 0)
      check controls.frame(is_enabled = true).is_held
      check not controls.frame(is_enabled = false).is_held
      check not controls.frame(is_enabled_last).is_held
      check not controls.frame(is_enabled_last).is_held
      check controls.takeButtonUp(ButtonMouse.Left, 30, 30, 0)
      check controls.frame(is_enabled_last).is_pressed == is_enabled_last


  test "Enter takes the look of a hold from the control that it presses":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Left, 30, 30, window.now)
    window.frame
    check window.one.is_held
    discard window.controls.takeKeyDown(KeyControl.Enter)
    window.frame
    check window.one.is_pressed and not window.one.is_held
    check window.controls.takeButtonUp(ButtonMouse.Left, 30, 30, window.now)
    window.frame
    check window.one.is_pressed  # Press of pointer stands, as on page.


  test "a key with Control, Alt or Command is for the program":
    for modifier in [Modifier.Control, Modifier.Alt, Modifier.Command]:
      var window = open()
      for key in KeyControl: check not window.controls.takeKeyDown(key, {modifier})
      check window.controls.takeKeyDown(KeyControl.Tab)
      for key in KeyControl:
        check not window.controls.takeKeyDown(key, {modifier})
        check not window.controls.takeKeyDown(key, {modifier, Modifier.Shift})
        check not window.controls.takeKeyUp(key)
      window.frame
      check window.one.is_focused and not window.one.is_pressed and not window.one.is_held


  test "a window that lost the keyboard presses nothing by the key that was down":
    var window = open()
    discard window.controls.takeKeyDown(KeyControl.Tab)
    check window.controls.takeKeyDown(KeyControl.Space)
    window.frame
    check window.one.is_held
    window.controls.takeKeysLost
    check not window.controls.takeKeyUp(KeyControl.Space)
    window.frame
    check window.one.is_focused and not window.one.is_held and not window.one.is_pressed


  test "a program gives the keyboard away, and the ring shows where the person works by keys":
    # No act yet, as on page that just opened.
    var window = open()
    window.controls.focus("two")
    check window.controls.isMoving
    window.frame
    window.frame
    check window.two.is_focused and window.two.is_ringed
    # Pointer gave keyboard last, and no key came since, though one came before.
    discard window.controls.takeKeyDown(KeyControl.Other)
    discard window.click(30, 30)
    window.controls.focus("two")
    window.frame
    window.frame
    check window.two.is_focused and not window.two.is_ringed
    # Focus by program does not end that.
    window.controls.focus("one")
    window.frame
    window.frame
    check window.one.is_focused and not window.one.is_ringed
    window.controls.focus("two")
    window.frame
    window.frame
    check window.two.is_focused and not window.two.is_ringed
    # Key came since, whichever it was.
    discard window.controls.takeKeyDown(KeyControl.Other)
    window.controls.focus("one")
    window.frame
    window.frame
    check window.one.is_focused and window.one.is_ringed
    # Tab gave keyboard last, and press beside each control took it since.
    discard window.click(30, 30)
    discard window.controls.takeKeyDown(KeyControl.Tab)
    discard window.click(150, 30)
    window.frame
    check not window.two.is_focused
    window.controls.focus("one")
    window.frame
    window.frame
    check window.one.is_focused and window.one.is_ringed
    # Control that does not stand takes nothing away.
    window.controls.focus("three")
    window.frame
    window.frame
    check window.one.is_focused and not window.controls.isMoving


  test "a program takes the keyboard back, and Tab goes on from there":
    for is_back in [false, true]:
      var window = open()
      discard window.click(30, 30)
      window.controls.blur
      window.frame
      check not window.one.is_focused
      for key in [KeyControl.Space, KeyControl.Enter, KeyControl.Down]:
        check not window.controls.takeKeyDown(key)
        check not window.controls.takeKeyUp(key)
      check window.controls.takeKeyDown(KeyControl.Tab, if is_back: {Modifier.Shift} else: {})
      window.frame
      check (if is_back: window.one else: window.two).is_focused
      check not (if is_back: window.two else: window.one).is_focused


  test "Tab is for the program where no control takes it":
    var controls: Controls
    check not controls.takeKeyDown(KeyControl.Tab)
    controls.begin(SIZE.height, 0)
    discard controls.press("name", FRAME_ONE, KindControl.Name)
    discard controls.press("grey", FRAME_TWO, is_enabled = false)
    controls.finish
    check not controls.takeKeyDown(KeyControl.Tab)


  test "Tab sets out from where a control stood that left, both ways, whatever left with it":
    const names = ["a", "b", "c", "d", "e"]

    proc frame(controls: var Controls, standing: set[0..4]): string =
      ## Lay out those that stand, and name one that has keyboard.
      controls.begin(SIZE.height, 0)
      for i, name in names:
        if i notin standing: continue
        if controls.press(name, (0.0, 20.0 * float(i), 20.0, 20.0)).is_focused: result = name
      controls.finish

    for at in 0..4:
      for bits in 0..<32:
        for is_back in [false, true]:
          var standing: set[0..4]
          for i in 0..4:
            if i != at and (bits shr i and 1) == 1: standing.incl i
          if standing == {}: continue
          var controls: Controls
          discard controls.frame({0..4})
          for _ in 0..at: discard controls.takeKeyDown(KeyControl.Tab)
          check controls.frame({0..4}) == names[at]
          check controls.frame(standing) == ""
          check controls.frame(standing) == ""
          check controls.takeKeyDown(KeyControl.Tab, if is_back: {Modifier.Shift} else: {})
          # Find nearest one that way, and go round past end.
          var expected = at
          while expected notin standing: expected = (expected + (if is_back: 4 else: 1)) mod 5
          check controls.frame(standing) == names[expected]


  test "the pointer has the shape that the page gives it over each control":
    # Each row was read from X server on 2027-01-01, as Chromium 159 showed it by itself.
    const
      names = ["button", "grey button", "tick", "choice", "link", "name", "view", "slider", "list"]
      pressed = [
        KindControl.Button, KindControl.Button, KindControl.Tick, KindControl.Choice,
        KindControl.Link, KindControl.Name, KindControl.View,
      ]
    var
      controls: Controls
      lists: Lists
    for i in 1..2:
      controls.begin(SIZE.height, float(i))
      for rank, kind in pressed:
        discard controls.press(
          names[rank], (0.0, 20.0 * float(rank), 50.0, 20.0), kind, is_enabled = rank != 1
        )
      discard controls.slide("slider", (0.0, 140.0, 50.0, 20.0), 0, 0, 1)
      discard lists.choose(controls, "list", (0.0, 160.0, 50.0, 20.0), ["a", "b"], 0)
      discard lists.open(controls, SIZE, 20)
      controls.finish
    for rank, name in names:
      controls.takeMotion(20, 10 + 20 * float(rank), 3)
      let shape = if name == "link": PointerShape.Hand else: PointerShape.Arrow
      check (name, controls.shape) == (name, shape)
    controls.takeMotion(300, 10, 3)
    check controls.shape == PointerShape.Arrow

    # Slider that is dragged keeps its own over link, and window that pointer left has arrow.
    controls.takeMotion(20, 150, 3)
    discard controls.takeButtonDown(ButtonMouse.Left, 20, 150, 3)
    controls.takeMotion(20, 90, 3)
    check controls.shape == PointerShape.Arrow
    discard controls.takeButtonUp(ButtonMouse.Left, 20, 90, 3)
    controls.takeMotion(20, 90, 3)
    check controls.shape == PointerShape.Hand
    controls.takeLeave(3)
    check controls.shape == PointerShape.Arrow

    # Grey link is as one that leads nowhere, over which page shows arrow.
    controls.begin(SIZE.height, 3)
    discard controls.press("link", (0.0, 80.0, 50.0, 20.0), KindControl.Link, is_enabled = false)
    controls.finish
    controls.takeMotion(20, 90, 3)
    check controls.shape == PointerShape.Arrow


  test "a program gives a control its shape, and what stands on top of it hides that":
    var controls: Controls

    proc draw(now: float, is_covered: bool) =
      ## Lay out two controls, and sheet over first one.
      controls.begin(SIZE.height, now)
      discard controls.press(
        "scene",
        (0.0, 0.0, 600.0, 400.0),
        KindControl.View,
        shape = PointerShape.Across
      )
      discard controls.press("one", FRAME_ONE, shape = PointerShape.Hand)
      discard controls.press("grey", FRAME_TWO, is_enabled = false, shape = PointerShape.Hand)
      if is_covered: controls.sheet("sheet", FRAME_ONE): discard
      controls.finish

    # Shape is that of topmost control, also where it is grey.
    draw(1, is_covered = false)
    for (x, y, shape) in [
      (30.0, 30.0, PointerShape.Hand), (30.0, 90.0, PointerShape.Hand),
      (30.0, 60.0, PointerShape.Across),
    ]:
      controls.takeMotion(x, y, 1)
      check (x, y, controls.shape) == (x, y, shape)

    # Button that is held changes nothing: pointer shows what it stands over.
    controls.takeMotion(30, 30, 1)
    discard controls.takeButtonDown(ButtonMouse.Left, 30, 30, 1)
    controls.takeMotion(30, 60, 1)
    check controls.shape == PointerShape.Across
    discard controls.takeButtonUp(ButtonMouse.Left, 30, 60, 1)
    controls.takeMotion(30, 30, 1)
    draw(2, is_covered = true)
    check controls.shape == PointerShape.Arrow and controls.isMoving


  test "a control may stand past its sheet, and a part cuts what stands past it":
    var
      controls: Controls
      top = 0.0

    proc frame(controls: var Controls) =
      ## Lay out sheet with control that leaves it, and part likewise.
      controls.begin(SIZE.height, 0)
      controls.sheet("sheet", (0.0, 0.0, 50.0, 50.0)):
        discard controls.press("out", (40.0, 10.0, 60.0, 20.0))
      controls.part("part", (0.0, 100.0, 50.0, 50.0), 50, top):
        discard controls.press("cut", (40.0, 110.0, 60.0, 20.0))
        # Part within part is cut by both.
        var top_deep = 0.0
        controls.part("part deep", (40.0, 104.0, 60.0, 90.0), 90, top_deep):
          discard controls.press("cut deep", (40.0, 104.0, 60.0, 90.0))
        # Sheet within part is cut with it, and so is all on it.
        controls.sheet("inner", (10.0, 130.0, 80.0, 40.0)):
          discard controls.press("deep", (20.0, 140.0, 80.0, 20.0))
      controls.finish
    controls.frame
    for (x, y, is_ours) in [
      (90.0, 20.0, true), (49.0, 120.0, true), (51.0, 120.0, false), (49.0, 149.0, true),
      (60.0, 149.0, false), (30.0, 151.0, false), (-1.0, 20.0, false), (0.0, 0.0, true),
      (50.0, 0.0, false), (55.0, 106.0, false), (45.0, 155.0, false), (45.0, 106.0, true),
    ]:
      checkpoint $(x, y)
      check controls.takeMotion(x, y, 0) == is_ours


  test "controls of one name are told apart by their number":
    var
      controls: Controls
      pressed: seq[int]

    proc frame(controls: var Controls) =
      ## Lay out row of buttons that share their name.
      controls.begin(SIZE.height, 0)
      for i in 0..<5:
        if controls.press("row", (0.0, 20.0 * float(i), 50.0, 20.0), index = i).is_pressed:
          pressed.add i
      controls.finish
    controls.frame
    for i in [3, 0, 4]:
      discard controls.takeButtonDown(ButtonMouse.Left, 10, 20 * float(i) + 5, 0)
      discard controls.takeButtonUp(ButtonMouse.Left, 10, 20 * float(i) + 5, 0)
      controls.frame
    check pressed == [3, 0, 4]


  test "a frame that no control can answer stops the program":
    var
      controls: Controls
      top = 0.0
    expect AssertionDefect: discard controls.press("one", FRAME_ONE)  # No frame is under way.
    expect AssertionDefect: controls.finish
    controls.begin(SIZE.height, 0)
    discard controls.press("one", FRAME_ONE)
    expect AssertionDefect: discard controls.press("one", FRAME_TWO)  # Name stands twice.
    controls.beginSheet("sheet", FRAME_SHEET)
    expect AssertionDefect: controls.finish  # Sheet stands open.
    # Frame that error ended half way leaves one before it to answer.
    controls.begin(SIZE.height, 0)
    try:
      controls.part("part", FRAME_SHEET, 10, top): raise newException(ValueError, "half way")
    except ValueError: discard
    controls.finish
    expect AssertionDefect: discard controls.press("one", FRAME_ONE)  # Frame is over.
    check controls.takeMotion(210, 30, 0)



suite "Internal: Parts that Scroll":
  type Parts = object  #  Define two parts beside each other, each four times as tall inside.
    controls: Controls
    now: float
    tops: array[2, float]

  proc frame(window: var Parts) =
    ## Lay both out once.
    window.now += SECONDS_FRAME
    window.controls.begin(SIZE.height, window.now)
    for i in 0..1:
      let frame: FrameLaid = (200.0 * float(i), FRAME_PART.y, FRAME_PART.width, FRAME_PART.height)
      window.controls.part($i, frame, 400, window.tops[i]):
        discard window.controls.press("in", (frame.x, 20 - window.tops[i], 50.0, 20.0), index = i)
    window.controls.finish

  proc open(): Parts =
    ## Open window, and draw it once.
    result.frame

  proc rest(window: var Parts) =
    ## Draw until both stand.
    window.frame
    for _ in 1..FRAMES_MOST:
      if not window.controls.isMoving: return
      window.frame
    check false


  test "a turn of the wheel moves the part under the pointer, and a part of one moves it at once":
    var window = open()
    check window.controls.takeTurn(50, 50, -1, window.now, {})
    window.frame
    check window.tops == [0.0, 0.0]  # It sets out in frame after it.
    window.rest
    check window.tops == [PIXELS_TURN, 0.0]
    check window.controls.takeTurn(50, 50, -0.25, window.now, {})
    window.frame
    check window.tops == [1.25 * PIXELS_TURN, 0.0] and not window.controls.isMoving
    # Person told Windows how far one notch goes.
    check window.controls.takeTurn(50, 50, -1, window.now, {}, some(1'u32))
    window.rest
    check abs(window.tops[0] - 1.25 * PIXELS_TURN - 100 / 3) < 1e-9
    # No turn goes past either end.
    for (notches, top) in [(-9.0, 300.0), (9.0, 0.0), (-9.5, 300.0), (9.5, 0.0)]:
      check window.controls.takeTurn(50, 50, notches, window.now, {})
      window.rest
      check window.tops == [top, 0.0]


  test "turns that follow each other add up, and a part never leaps":
    var
      window = open()
      top_last = 0.0
    for i in 1..30:
      if i in [1, 4, 7]: discard window.controls.takeTurn(50, 50, -1, window.now, {})
      window.frame
      # Glide of one turn goes 120 pixels in 12 frames.
      check window.tops[0] - top_last in 0.0..40.0
      top_last = window.tops[0]
    window.rest
    check window.tops == [300.0, 0.0]


  test "the arrows scroll the part that was pressed last, until the program takes the keys back":
    for i in 0..1:
      var window = open()
      let x = 200 * float(i) + 10
      for y in [30.0, 90.0]:  # Control in part stands there, then nothing.
        discard window.controls.takeButtonDown(ButtonMouse.Left, x, y, window.now)
        discard window.controls.takeButtonUp(ButtonMouse.Left, x, y, window.now)
        window.frame
        let top_last = window.tops[i]
        check window.controls.takeKeyDown(KeyControl.Down)
        window.rest
        check window.tops[i] == top_last + PIXELS_ARROW and window.tops[1-i] == 0
        check window.controls.takeKeyUp(KeyControl.Down)
      check not window.controls.takeKeyDown(KeyControl.Down, {Modifier.Shift})
      window.controls.blur
      check not window.controls.takeKeyDown(KeyControl.Down)
      window.rest
      check window.tops[i] == 2 * PIXELS_ARROW


  test "a part cuts what stands past it, also where it stands first of all":
    var window = open()
    discard window.controls.takeTurn(50, 50, -1, window.now, {})
    window.rest
    check window.tops[0] == PIXELS_TURN  # Its control stands over its upper edge now.
    check not window.controls.takeMotion(10, -90, window.now)
    check window.controls.takeMotion(10, 50, window.now)
    window.tops[0] = 0
    window.frame
    window.tops[0] = 10
    window.frame
    check window.controls.takeMotion(10, 15, window.now)
    check not window.controls.takeMotion(10, 105, window.now)


  test "a sheet after the rows of a part is a heading that stays over them":
    var
      controls: Controls
      rows: array[6, Press]
      button: Press
      (now, top) = (0.0, 0.0)

    proc frame() =
      ## Lay rows out once, and heading of 20 pixels over them.
      now += SECONDS_FRAME
      controls.begin(SIZE.height, now)
      controls.part("rows", (0.0, 0.0, 200.0, 100.0), 300, top):
        for i in 0..rows.high:
          rows[i] = controls.press("row", (0.0, 20 + 40 * float(i) - top, 200.0, 40.0), index = i)
        controls.sheet("heading", (0.0, 0.0, 200.0, 20.0)):
          button = controls.press("button", (150.0, 0.0, 50.0, 20.0))
      controls.finish

    frame()
    top = 30  # First row stands from -10 to 30 now.
    for _ in 1..2: frame()
    for (x, y, is_row, is_button) in [
      (50.0, 10.0, false, false), (50.0, 25.0, true, false), (170.0, 10.0, false, true),
    ]:
      check controls.takeButtonDown(ButtonMouse.Left, x, y, now)
      check controls.takeButtonUp(ButtonMouse.Left, x, y, now)
      frame()
      check (x, y, rows[0].is_pressed, rows[0].is_over, button.is_pressed) ==
          (x, y, is_row, is_row, is_button)
      check controls.takeFingerDown(1, x, y, now) and controls.takeFingerUp(1, x, y, now)
      frame()
      check (x, y, rows[0].is_pressed, button.is_pressed) == (x, y, is_row, is_button)
    # Wheel over heading moves rows.
    check controls.takeTurn(50, 10, -1, now, {})
    for _ in 1..FRAMES_MOST: frame()
    check top == 30 + PIXELS_TURN


  test "a turn of the wheel with Shift or Control moves no part, and one over the scene is its own":
    var window = open()
    for modifier in [Modifier.Shift, Modifier.Control]:
      check window.controls.takeTurn(50, 50, -1, window.now, {modifier})
      window.rest
      check window.tops == [0.0, 0.0]
    check not window.controls.takeTurn(150, 50, -1, window.now, {})
    window.rest
    check window.tops == [0.0, 0.0]


  test "a run of the wheel stays with its part, and a new one goes to the part around it":
    var
      controls: Controls
      (top_out, top_in, now) = (0.0, 0.0, 0.0)

    proc rest(controls: var Controls) =
      ## Draw part inside part until both stand.
      for _ in 1..FRAMES_MOST:
        now += SECONDS_FRAME
        controls.begin(SIZE.height, now)
        controls.part("out", FRAME_PART, 400, top_out):
          controls.part("in", (0.0, 20.0 - top_out, 100.0, 60.0), 100, top_in): discard
        controls.finish
        if not controls.isMoving: break
    controls.rest
    discard controls.takeTurn(50, 50, -1, now, {})
    controls.rest
    check (top_out, top_in) == (0.0, 40.0)
    discard controls.takeTurn(50, 50, -1, now, {})  # Inner one is at its end, and run goes on.
    controls.rest
    check (top_out, top_in) == (0.0, 40.0)
    # Key that changes others begins new run, and so does rest of half second.
    discard controls.takeTurn(50, 50, -0.5, now, {Modifier.Alt})
    controls.rest
    check (top_out, top_in) == (0.5 * PIXELS_TURN, 40.0)
    now += 0.5
    (top_out, top_in) = (0.0, 40.0)
    controls.rest
    discard controls.takeTurn(50, 50, -1, now, {})
    controls.rest
    check (top_out, top_in) == (PIXELS_TURN, 40.0)


  test "a run that began over the outer part stays with it, though the inner one comes under":
    var
      controls: Controls
      (top_out, top_in, now) = (0.0, 0.0, 0.0)

    proc rest(controls: var Controls) =
      ## Draw outer part, whose inner one stands below pointer at first.
      for _ in 1..FRAMES_MOST:
        now += SECONDS_FRAME
        controls.begin(SIZE.height, now)
        controls.part("out", FRAME_PART, 900, top_out):
          controls.part("in", (0.0, 150.0 - top_out, 100.0, 90.0), 400, top_in): discard
        controls.finish
        if not controls.isMoving: break
    controls.rest
    for i in 1..3:
      discard controls.takeTurn(50, 50, -1, now, {})
      controls.rest
      check (top_out, top_in) == (float(i) * PIXELS_TURN, 0.0)


  test "a finger drags the part around it that has way to go":
    var
      controls: Controls
      (top_out, top_in, now) = (0.0, 0.0, 0.0)

    proc frame(controls: var Controls) =
      ## Draw part inside part, of which inner one shows all that it holds.
      now += SECONDS_FRAME
      controls.begin(SIZE.height, now)
      controls.part("out", FRAME_PART, 400, top_out):
        controls.part("in", (0.0, 20.0 - top_out, 100.0, 60.0), 60, top_in): discard
      controls.finish
    controls.frame
    check controls.takeFingerDown(1, 50, 70, now)
    check controls.takeFingerMotion(1, 50, 35, now)
    controls.frame
    check (top_out, top_in) == (20.0, 0.0)
    # Key finds it too, and Tab stops at outer one alone.
    check controls.takeFingerUp(1, 50, 35, now + 1)
    controls.frame
    check controls.takeKeyDown(KeyControl.Tab)
    controls.frame
    check controls.answerPart("out").is_ringed and not controls.answerPart("in").is_focused
    check controls.takeKeyDown(KeyControl.Tab)
    controls.frame
    check controls.answerPart("out").is_focused


  test "Tab brings a control into view in each part that holds it":
    var
      controls: Controls
      (top_out, top_in) = (0.0, 50.0)

    proc frame(controls: var Controls) =
      ## Draw part inside part, both far down, with control in middle of inner one.
      controls.begin(SIZE.height, 0)
      controls.part("out", FRAME_PART, 900, top_out):
        controls.part("in", (0.0, 300.0 - top_out, 100.0, 60.0), 400, top_in):
          discard controls.press("it", (0.0, 300.0 - top_out + 180.0 - top_in, 50.0, 20.0))
      controls.finish
    controls.frame
    check controls.takeKeyDown(KeyControl.Tab)
    check controls.isMoving
    controls.frame
    # Control stands in middle of inner one then, i.e. at 320 to 340 of outer one.
    check (top_out, top_in) == (280.0, 160.0)
    check not controls.isMoving


  test "Tab on and back between two frames leaves the part where its control shows":
    var
      controls: Controls
      top = 0.0

    proc frame(controls: var Controls) =
      ## Lay out part with one control at its top, and one far down.
      controls.begin(SIZE.height, 0)
      controls.part("part", FRAME_PART, 2000, top):
        for i, y in [10.0, 1500.0]:
          discard controls.press("it", (0.0, y - top, 50.0, 20.0), index = i)
      controls.finish

    controls.frame
    check controls.takeKeyDown(KeyControl.Tab)
    controls.frame
    check controls.takeKeyDown(KeyControl.Tab)
    check controls.takeKeyDown(KeyControl.Tab, {Modifier.Shift})
    controls.frame
    check top == 0
    for _ in 1..3: check controls.takeKeyDown(KeyControl.Tab)
    controls.frame
    check top == 1460


  test "a part that is left stands where it was sent, as the other one sets out":
    var window = open()
    discard window.controls.takeTurn(50, 50, -1, window.now, {})
    window.frame
    window.frame
    discard window.controls.takeTurn(250, 50, -2, window.now, {})
    window.frame
    check window.tops == [PIXELS_TURN, 0.0]
    window.rest
    check window.tops == [PIXELS_TURN, 2 * PIXELS_TURN]


  test "a part that leaves while it moves lets its window rest, and the next finger taps":
    for is_by_finger in [false, true]:
      var
        controls: Controls
        (top, now, is_open) = (0.0, 0.0, true)

      proc frame(controls: var Controls): bool =
        ## Lay out button, and part beside it while panel is open; tell whether button was pressed.
        now += SECONDS_FRAME
        controls.begin(SIZE.height, now)
        result = controls.press("beside", (300.0, 0.0, 50.0, 50.0)).is_pressed
        if is_open: controls.part("part", FRAME_PART, 9000, top): discard
        controls.finish

      discard controls.frame
      if is_by_finger:
        discard controls.takeFingerDown(1, 50, 90, now)
        for i in 1..4:
          discard controls.takeFingerMotion(1, 50, 90 - 20 * float(i), now + 0.008 * float(i))
        discard controls.takeFingerUp(1, 50, 10, now + 0.034)
        now += 0.034
      else: discard controls.takeTurn(50, 50, -1, now, {})
      for _ in 1..3: discard controls.frame
      check top > 0 and controls.isMoving
      is_open = false
      for _ in 1..2: discard controls.frame  # Pointer stands over what was under it then.
      check not controls.isMoving
      discard controls.takeFingerDown(2, 310, 10, now)
      discard controls.takeFingerUp(2, 310, 10, now)
      check controls.frame
      # It stands where it was as it comes back.
      is_open = true
      let top_last = top
      for _ in 1..20: discard controls.frame
      check top == top_last and not controls.isMoving


  test "a program moves a part itself, and the part goes on from there":
    var window = open()
    discard window.controls.takeTurn(50, 50, -1, window.now, {})
    for _ in 1..3: window.frame
    window.tops[0] = 200  # As where its bar is dragged.
    window.frame
    check window.tops[0] == 200 and not window.controls.isMoving
    window.tops[0] = 1000
    window.frame
    check window.tops[0] == 300
    window.tops[1] = 1000
    window.frame
    check window.tops[1] == 300


  test "a part whose size is no number yet stands at its top, and goes on once it has one":
    var
      controls: Controls
      top = 10.0

    proc frame(controls: var Controls; height, height_shown, now: float) =
      ## Lay out part of these heights.
      controls.begin(SIZE.height, now)
      controls.part("part", (0.0, 0.0, 100.0, height_shown), height, top): discard
      controls.finish

    controls.frame(400, 100, 0)
    discard controls.takeTurn(50, 50, -1, 0, {})
    controls.frame(400, 100, 0.1)
    for (height, height_shown) in [(NaN, 100.0), (400.0, NaN), (NaN, NaN)]:
      controls.frame(height, height_shown, 0.2)
      check top == 0
    top = NaN
    controls.frame(400, 100, 0.3)
    check top == 0
    discard controls.takeTurn(50, 50, -1, 1, {})
    controls.frame(400, 100, 1)
    controls.frame(400, 100, 2)
    check top == PIXELS_TURN


  test "a finger drags a part, and taps what stands in it":
    var window = open()
    # Tap shows for 150 ms, and then controls stand still.
    check window.controls.takeFingerDown(7, 10, 30, window.now)
    check window.controls.takeFingerUp(7, 10, 30, window.now + 0.01)
    let tapped = window.now + 0.01  # Moment of finger counts, and not that of frame.
    check window.controls.isAnswering
    for _ in 1..20:
      window.now += SECONDS_FRAME
      window.controls.begin(SIZE.height, window.now)
      let answer = window.controls.press("in", (0.0, 20.0, 50.0, 20.0), index = 0)
      window.controls.finish
      check answer.is_held == (window.now < tapped + 0.15) and not answer.is_over
      check window.controls.isMoving == (window.now < tapped + 0.15)
    window.frame
    # Drag moves it, and presses nothing.
    check window.controls.takeFingerDown(7, 10, 90, window.now)
    check window.controls.takeFingerMotion(7, 10, 60, window.now)
    window.frame
    window.now += 1
    check window.controls.takeFingerUp(7, 10, 60, window.now)
    check not window.controls.isAnswering
    window.rest
    check window.tops == [15.0, 0.0]


  test "a tap shows until its moment ends, and then its window rests":
    var window = open()
    check window.controls.takeFingerDown(7, 10, 30, window.now)
    check window.controls.takeFingerUp(7, 10, 30, window.now)
    let ended = window.now + 0.15
    for (now, is_shown) in [(window.now, true), (ended, false), (ended, false)]:
      window.controls.begin(SIZE.height, now)
      check window.controls.press("in", (0.0, 20.0, 50.0, 20.0)).is_held == is_shown
      window.controls.finish
    check not window.controls.isMoving


  test "a control beside a finger is under it only where both share some place":
    # Finger covers whole pixels from 237 to 263 across, and from 87 to 113 down.
    for (x, y, is_under) in [
      (263.0, 90.0, false), (262.0, 90.0, true), (187.0, 90.0, false), (188.0, 90.0, true),
      (225.0, 113.0, false), (225.0, 112.0, true), (225.0, 67.0, false), (225.0, 68.0, true),
    ]:
      var
        controls: Controls
        is_pressed: bool
      for i in 1..2:
        controls.begin(SIZE.height, SECONDS_FRAME * float(i))
        controls.sheet("sheet", FRAME_SHEET):
          is_pressed = controls.press("in", (x, y, 50.0, 20.0)).is_pressed
        controls.finish
        if i == 2: break
        check controls.takeFingerDown(7, 250, 100, SECONDS_FRAME)
        check controls.takeFingerUp(7, 250, 100, SECONDS_FRAME)
      check is_pressed == is_under


  test "a row that a part hides is under no finger past that part, also where it stands first":
    var
      controls: Controls
      top = 0.0
      answer: Press
    for i in 1..2:
      controls.begin(SIZE.height, SECONDS_FRAME * float(i))
      controls.part("part", (0.0, 0.0, 100.0, 50.0), 400, top):
        check not controls.press("row", (0.0, 56.0, 100.0, 20.0)).is_pressed
      # Sheet leaves some of finger to what stands under it, so row could count.
      controls.sheet("sheet", (45.0, 50.0, 100.0, 100.0)):
        answer = controls.press("in", (45.0, 70.0, 100.0, 8.0))
      controls.finish
      if i == 2: break
      check controls.takeFingerDown(7, 50, 66, SECONDS_FRAME)
      check controls.takeFingerUp(7, 50, 66, SECONDS_FRAME)
    check answer.is_pressed


  test "a second finger and a finger that the system takes back press nothing":
    var window = open()
    check window.controls.takeFingerDown(1, 10, 30, window.now)
    check window.controls.takeFingerDown(2, 10, 30, window.now)
    check window.controls.takeFingerUp(1, 10, 30, window.now)
    check window.controls.takeFingerUp(2, 10, 30, window.now)
    check not window.controls.isAnswering
    check window.controls.takeFingerDown(1, 10, 30, window.now)
    check window.controls.takeFingerUp(1, 10, 30, window.now, is_cancelled = true)
    check not window.controls.takeFingerMotion(1, 10, 30, window.now)  # It is gone.
    check not window.controls.isAnswering
    check window.controls.takeFingerDown(1, 10, 30, window.now)
    check window.controls.takeFingerUp(1, 10, 30, window.now)
    check window.controls.isAnswering


  test "a finger moves the part that it stands on, and no other one":
    # Third finger comes down on other part, while second one still rests on first part.
    var window = open()
    check window.controls.takeFingerDown(1, 50, 90, window.now)
    check window.controls.takeFingerDown(2, 60, 90, window.now)
    check window.controls.takeFingerMotion(2, 60, 20, window.now)  # Second one moves nothing.
    check window.controls.takeFingerUp(1, 50, 90, window.now)
    window.frame
    check window.controls.takeFingerDown(3, 250, 90, window.now)
    check window.controls.takeFingerMotion(3, 250, 20, window.now)
    window.frame
    window.frame
    check window.tops[0] == 0 and window.tops[1] > 50
    # Second finger on other part does not take that one over.
    window = open()
    check window.controls.takeFingerDown(1, 50, 90, window.now)
    check window.controls.takeFingerDown(2, 250, 90, window.now)
    check window.controls.takeFingerMotion(1, 50, 20, window.now)
    window.frame
    window.frame
    check window.tops[0] > 50 and window.tops[1] == 0
    # Wheel over other part takes its own, and finger then moves nothing.
    window = open()
    check window.controls.takeFingerDown(1, 50, 90, window.now)
    check window.controls.takeFingerMotion(1, 50, 60, window.now)
    window.frame
    window.frame
    let top_last = window.tops[0]
    check top_last > 0
    check window.controls.takeTurn(250, 50, -1, window.now, {})
    window.frame
    check window.controls.takeFingerMotion(1, 50, 10, window.now)
    window.rest
    check window.tops == [top_last, PIXELS_TURN]
    check window.controls.takeFingerUp(1, 50, 10, window.now)
    check not window.controls.isAnswering


  test "a finger belongs to who stood where it came down, until it lifts":
    var window = open()
    check not window.controls.takeFingerDown(1, 150, 30, window.now)
    check window.controls.takeFingerDown(2, 10, 30, window.now)
    check not window.controls.takeFingerMotion(1, 10, 30, window.now)
    check window.controls.takeFingerMotion(2, 150, 30, window.now)
    check not window.controls.takeFingerUp(1, 10, 30, window.now)
    check window.controls.takeFingerUp(2, 150, 30, window.now)
    check not window.controls.takeFingerUp(2, 150, 30, window.now)
    check not window.controls.takeFingerMotion(2, 150, 30, window.now)
