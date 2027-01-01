## Hold what person does to groups and sliders, as page of Chromium does it on Linux.
##   `choices_page.nim` gives acts and what each one left there; same acts are played here.
##   Law that page cannot show stands apart: what program is told, and what it must not do.
##   Not covered: screen that person touches, since Playwright sent each finger.

{.experimental: "strictFuncs".}

import std/[math, random, strutils, unittest]

import ../../src/glazier/controls

import ./[choices_page, recordings]


const  #  Fix window of test, and three sliders on which one pixel is hundredth of way.
  SIZE = (width: 600.0, height: 400.0)
  COUNT_ACTS_LEAST = 1320  ## Expect so many acts of page.
  COUNT_PRESSES = 2000  ## Press on so many random sliders.
  LEFT = 100.0
  THUMB = 16.0
  ROWS = [20.0, 120.0, 220.0]
  GROUND: FrameLaid = (0.0, 0.0, 400.0, 400.0)

type  #  Define page that recording drove, and window of three sliders.
  Page = object  ## Define page of recording, and what its last frame said.
    controls: Controls
    now: float
    place: tuple[x, y: float]  ## Hold where pointer stands.
    top, r, q: float
    is_enabled: bool  ## Tell whether `x2` is enabled.
    chosen_x, chosen_y, held, over, focused, ringed, pressed: string
    ends: array[2, int]  ## Count acts that ended on each slider.

  Window = object  ## Define window with three sliders, and what it was told in last frame.
    controls: Controls
    now, step: float
    values: array[3, float]
    told: array[3, Slide]
    is_enabled, is_standing: bool  ## Tell whether first one is enabled, and whether it stands.


func initPage(): Page =
  ## Open page as recording did, its pointer far from each control.
  Page(
    place: (590.0, 390.0), is_enabled: true, r: 0.5, q: 11, chosen_x: "-", chosen_y: "y2",
    pressed: "-"
  )


proc note(page: var Page, name: string, answer: Press) =
  ## Keep name of control where answer says something of it.
  if answer.is_held: page.held = name
  if answer.is_over: page.over = name
  if answer.is_focused: page.focused = name
  if answer.is_ringed: page.ringed = name
  if not answer.is_pressed: return
  case name[0]
  of 'x': page.chosen_x = name
  of 'y': page.chosen_y = name
  else: page.pressed = name


proc lay(
  page: var Page;
  name: string;
  x, y: float;
  kind = KindControl.Button;
  is_enabled = true;
  is_chosen = false
) =
  ## Declare control of size that each one has, and keep what it answers.
  page.note(
    name,
    page.controls.press(
      name, (x, y, 100.0, 30.0), kind, is_enabled = is_enabled, is_chosen = is_chosen
    )
  )


proc frame(page: var Page) =
  ## Lay page out once, as its document and its style sheet have it.
  page.now += SECONDS_FRAME
  (page.held, page.over, page.focused, page.ringed) = ("-", "-", "-", "-")
  let (x, y) = (page.chosen_x, page.chosen_y)

  page.controls.begin(SIZE.height, page.now)
  page.lay("a", 20, 20)
  page.controls.group("x"):
    for (name, top, is_enabled) in [
      ("x1", 60.0, true), ("x2", 100.0, page.is_enabled), ("x3", 140.0, false), ("x4", 180.0, true)
    ]:
      page.lay(name, 20, top, KindControl.Choice, is_enabled, is_chosen = x == name)
  page.lay("b", 20, 220)
  let r = page.controls.slide("r", (150.0, 20.0, 216.0, 20.0), page.r, 0, 1)
  page.note("r", r.press)
  page.r = r.value
  if r.is_ended: inc page.ends[0]
  page.controls.part("S", (150.0, 60.0, 240.0, 150.0), 500, page.top):
    let q = page.controls.slide("q", (160.0, 80 - page.top, 220.0, 20.0), page.q, -10, 30, 7)
    page.note("q", q.press)
    page.q = q.value
    if q.is_ended: inc page.ends[1]
    page.controls.group("y"):
      for (name, left, top) in [("y1", 160.0, 120.0), ("y2", 270.0, 120.0), ("y3", 160.0, 360.0)]:
        page.lay(name, left, top - page.top, KindControl.Choice, is_chosen = y == name)
    page.lay("e", 160, 460 - page.top)
  page.controls.finish


proc change(page: var Page, act: string) =
  ## Do act that changes page itself.
  doAssert act in ["disable", "enable"], "Act must be known; got `" & act & "`."
  page.is_enabled = act == "enable"


func state(page: Page): seq[string] =
  ## Say what last frame showed, as recording writes it.
  @[
    page.held, page.over, page.focused, page.ringed, page.chosen_x, page.chosen_y,
    page.r.formatFloat(ffDecimal, 4), $int(round(page.q)), $page.ends[0], $page.ends[1],
    page.pressed, $int(round(page.top))
  ]


proc frame(window: var Window) =
  ## Lay three sliders out once, on ground that takes each finger.
  window.now += SECONDS_FRAME
  window.controls.begin(SIZE.height, window.now)
  window.controls.sheet("ground", GROUND):
    for i, y in ROWS:
      window.told[i] = Slide()
      if i == 0 and not window.is_standing: continue
      window.told[i] = window.controls.slide(
        "slider", (LEFT, y, 100 + THUMB, 20.0), window.values[i], 0, 1, window.step, THUMB,
        index = i, is_enabled = i > 0 or window.is_enabled
      )
      window.values[i] = window.told[i].value
  window.controls.finish


proc open(step = 0.0): Window =
  ## Open window whose sliders stand at their middle, and draw it once.
  result = Window(step: step, values: [0.5, 0.5, 0.5], is_enabled: true, is_standing: true)
  result.frame

func x(value: float): float = LEFT + 0.5 * THUMB + 100 * value
  ## Say where middle of handle stands at this value.


func said(window: Window, i: int): (bool, bool) =
  ## Say whether last frame told that slider changed, and that act ended.
  (window.told[i].is_changed, window.told[i].is_ended)



suite "Internal: Groups and Sliders as on Page":
  test "each act leaves groups and sliders as the page of Chromium left them":
    var
      page = initPage()
      is_by_finger = false
      is_grey = false  # Whether button went down on grey one.
      count = 0
      history: seq[string]
    for line in ACTS_CHOICES.strip.splitLines:
      if line.startsWith("# "):
        page = initPage()
        is_by_finger = line == "# finger"
        is_grey = false
        history = @[line]
        if not is_by_finger: page.controls.takeMotion(page.place.x, page.place.y, 0)
        page.rest
        continue
      let (act, expected) = (line.split(" | ")[0], line.split(" | ")[1].split(' '))
      page.ends = [0, 0]
      page.act(act)
      history.add line
      inc count

      # Leave out what page shows otherwise, each for reason that `PROVENANCE.md` gives.
      var (stated, found) = (expected, page.state)
      stated[6] = stated[6].parseFloat.formatFloat(ffDecimal, 4)
      if act.startsWith("down"):
        is_grey = stated[0] == "x3" or (stated[0] == "x2" and not page.is_enabled)
      if act.startsWith("strike"): is_grey = false
      if is_grey: stated[0] = "-"  # Page shows grey one held.
      if is_by_finger: (stated[0], stated[1]) = (found[0], "-")  # Look of tap has test of its own.
      checkpoint history[max(0, history.high-7)..^1].join("\n") & "\n  got " & found.join(" ")
      check found == stated
      if act.startsWith("tap"): page.rest  # Recording waited there too.
    check count >= COUNT_ACTS_LEAST



suite "Internal: Groups":
  type  #  Define window of two groups and one choice in none.
    Choice = range[0..6]  # Three of each group, then one in none.

    Groups = object
      controls: Controls
      now: float
      chosen: array[3, int]  # Name chosen one of each group, or -1.
      grey: set[Choice]
      is_grouped: bool
      focused: int

  proc lay(window: var Groups, group: int) =
    ## Declare choices of group, and choose what was pressed; last one is alone.
    let chosen = window.chosen[group]
    for i in 3 * group ..< min(3 * group + 3, 7):
      let answer = window.controls.press(
        "choice", (20.0, 20 + 40 * float(i), 100.0, 30.0), KindControl.Choice, index = i,
        is_enabled = Choice(i) notin window.grey, is_chosen = i == chosen
      )
      if answer.is_focused: window.focused = i
      if answer.is_pressed: window.chosen[group] = i

  proc frame(window: var Groups) =
    ## Lay window out once.
    window.now += SECONDS_FRAME
    window.focused = -1
    window.controls.begin(SIZE.height, window.now)
    for i in 0..1:
      if window.is_grouped:
        window.controls.group($i): window.lay(i)
      else: window.lay(i)
    window.lay(2)
    window.controls.finish

  proc open(chosen = [-1, -1, -1]): Groups =
    ## Open window, and draw it once.
    result = Groups(chosen: chosen, is_grouped: true, focused: -1)
    result.frame

  proc key(
    window: var Groups, key: KeyControl, modifiers: set[Modifier] = {}
  ): bool {.discardable.} =
    ## Press key and let it go, draw, and tell whether controls took it.
    result = window.controls.takeKeyDown(key, modifiers)
    discard window.controls.takeKeyUp(key)
    window.frame

  proc ways(window: var Groups, count: int, is_back = false): seq[int] =
    ## Go on by Tab, and list what each one came to.
    for _ in 1..count:
      window.key(KeyControl.Tab, if is_back: {Modifier.Shift} else: {})
      result.add window.focused


  test "Tab stops once at each group, and at each choice that stands in none":
    var window = open([1, -1, -1])
    check window.ways(5) == @[1, 3, 6, 1, 3]
    check window.ways(2, is_back = true) == @[1, 6]
    window = open([1, -1, -1])
    window.is_grouped = false
    window.frame
    check window.ways(8) == @[0, 1, 2, 3, 4, 5, 6, 0]


  test "a button within a group takes Tab itself, and no arrow goes to it":
    var
      controls: Controls
      chosen = "one"
      focused = ""

    proc frame(controls: var Controls) =
      ## Lay out two choices, each with button that takes it away.
      focused = ""
      controls.begin(SIZE.height, 0)
      controls.group("group"):
        for i, name in ["one", "two"]:
          let
            y = 20 + 40 * float(i)
            choice = controls.press(
              name, (20.0, y, 100.0, 30.0), KindControl.Choice, is_chosen = name == chosen
            )
            remove = controls.press("remove " & name, (130.0, y, 30.0, 30.0))
          if choice.is_pressed: chosen = name
          if choice.is_focused: focused = name
          if remove.is_focused: focused = "remove " & name
      controls.finish

    controls.frame
    for expected in ["one", "remove one", "remove two", "one"]:
      discard controls.takeKeyDown(KeyControl.Tab)
      controls.frame
      check focused == expected
    for expected in ["two", "one"]:
      discard controls.takeKeyDown(KeyControl.Right)
      controls.frame
      check focused == expected and chosen == expected


  test "choices on a sheet and in no group are each one of their own":
    var
      controls: Controls
      focused: int

    proc frame(controls: var Controls) =
      ## Lay out two choices on one sheet.
      controls.begin(SIZE.height, 0)
      controls.sheet("sheet", GROUND):
        for i in 0..1:
          let answer = controls.press(
            "choice", (20.0, 20 + 40 * float(i), 100.0, 30.0), KindControl.Choice, index = i,
            is_chosen = i == 0
          )
          if answer.is_focused: focused = i
          check not answer.is_pressed
      controls.finish

    controls.frame
    for expected in [0, 1, 0]:
      for key in [KeyControl.Tab, KeyControl.Right]:
        check controls.takeKeyDown(key)
        for _ in 1..2: controls.frame
        check focused == expected


  test "Tab goes from one that is not chosen to the chosen one of its group":
    var window = open([2, -1, -1])
    window.controls.focus("choice", 0)
    window.frame
    check window.ways(2) == @[2, 3]


  test "a group where none is chosen takes Tab at its near end, and then where it was last":
    var window = open()
    check window.ways(3, is_back = true) == @[6, 5, 2]
    window.controls.focus("choice", 4)
    for _ in 1..2: window.frame
    check window.focused == 4
    check window.ways(3) == @[6, 2, 4]
    check window.ways(2, is_back = true) == @[2, 6]


  test "a chosen one that is grey leaves the group to the others, and so does one that was last":
    var window = open([1, -1, -1])
    window.grey = {1}
    window.frame
    check window.ways(1) == @[0]
    window = open()
    window.controls.focus("choice", 1)
    window.frame
    window.key(KeyControl.Tab)
    check window.focused == 3
    window.grey = {1}
    window.frame
    check window.ways(1, is_back = true) == @[2]
    window.grey = {0, 1, 2}
    window.frame
    check window.ways(2) == @[3, 6]


  test "the arrows choose within their group, round its ends and past what is grey":
    for (key, way) in {
      KeyControl.Down: 1, KeyControl.Right: 1, KeyControl.Up: -1, KeyControl.Left: -1
    }:
      for modifiers in [{}, {Modifier.Shift}]:
        var
          window = open([1, 4, -1])
          at = 4
        check window.ways(2) == @[1, 4]
        for _ in 1..4:
          check window.key(key, modifiers)
          at = 3 + euclMod(at - 3 + way, 3)
          check window.focused == at and window.chosen == [1, at, -1]
        window.grey = {Choice(3 + euclMod(at - 3 + way, 3))}
        window.frame
        window.key(key, modifiers)
        check window.chosen == [1, 3 + euclMod(at - 3 + 2 * way, 3), -1]
        # One that stands alone has key, and nothing comes of it.
        window.grey = {Choice(3), 4, 5} - {Choice(window.chosen[1])}
        window.frame
        let chosen = window.chosen
        check window.key(key, modifiers)
        check window.chosen == chosen and not window.controls.isMoving
        window.key(KeyControl.Tab)
        check window.focused == 6
        check window.key(key, modifiers)
        check window.chosen == chosen


  test "a group within another one is one of its own, also in a part":
    type Kept = object  #  Define which ones are chosen, and which one has keyboard.
      outer, inner, focused: string
      top: float

    proc lay(controls: var Controls, kept: var Kept, name: string, y: float, chosen: var string) =
      ## Declare one choice, and take what person chose.
      let answer = controls.press(
        name, (20.0, y, 100.0, 20.0), KindControl.Choice, is_chosen = name == chosen
      )
      if answer.is_focused: kept.focused = name
      if answer.is_pressed: chosen = name

    proc frame(controls: var Controls, kept: var Kept) =
      ## Lay out group of `a`, `b` and `c`, which holds part, in which group of `x` and `y` stands.
      let (outer, inner) = (kept.outer, kept.inner)
      (kept.focused, kept.outer, kept.inner) = ("", outer, inner)
      controls.begin(SIZE.height, 0)
      controls.group("outer"):
        controls.lay(kept, "a", 20, kept.outer)
        controls.part("part", (0.0, 40.0, 200.0, 60.0), 200, kept.top):
          controls.lay(kept, "b", 50 - kept.top, kept.outer)
          controls.group("inner"):
            controls.lay(kept, "x", 80 - kept.top, kept.inner)
            controls.lay(kept, "y", 160 - kept.top, kept.inner)
        controls.lay(kept, "c", 120, kept.outer)
      controls.finish

    var
      controls: Controls
      kept = Kept(outer: "b", inner: "y")
    controls.frame(kept)
    for (key, focused, outer, inner) in [
      (KeyControl.Tab, "b", "b", "y"), (KeyControl.Down, "c", "c", "y"),
      (KeyControl.Down, "a", "a", "y"), (KeyControl.Down, "b", "b", "y"),
      (KeyControl.Tab, "y", "b", "y"), (KeyControl.Down, "x", "b", "x"),
      (KeyControl.Down, "y", "b", "y"), (KeyControl.Tab, "b", "b", "y"),
    ]:
      check controls.takeKeyDown(key)
      for _ in 1..2: controls.frame(kept)
      checkpoint $key & " to " & focused
      check [kept.focused, kept.outer, kept.inner] == [focused, outer, inner]


  test "a group of which two are chosen takes Tab at the first one":
    var
      controls: Controls
      focused: int

    proc frame(controls: var Controls) =
      ## Lay out three choices, of which last two are chosen.
      focused = -1
      controls.begin(SIZE.height, 0)
      controls.group("group"):
        for i in 0..2:
          let answer = controls.press(
            "choice", (20.0, 20 + 40 * float(i), 100.0, 30.0), KindControl.Choice, index = i,
            is_chosen = i > 0
          )
          if answer.is_focused: focused = i
      controls.finish

    for modifiers in [{}, {Modifier.Shift}]:
      controls = Controls()
      controls.frame
      check controls.takeKeyDown(KeyControl.Tab, modifiers)
      controls.frame
      check focused == 1


  test "Tab stays at a group that stands alone, and is not for the program":
    for chosen in [-1, 1]:
      var
        controls: Controls
        focused: int

      proc frame(controls: var Controls) =
        ## Lay out one group and no more.
        focused = -1
        controls.begin(SIZE.height, 0)
        controls.group("group"):
          for i in 0..1:
            let answer = controls.press(
              "choice", (20.0, 20 + 40 * float(i), 100.0, 30.0), KindControl.Choice, index = i,
              is_chosen = i == chosen
            )
            if answer.is_focused: focused = i
        controls.finish

      controls.frame
      for _ in 1..3:
        check controls.takeKeyDown(KeyControl.Tab)
        controls.frame
        check focused == max(chosen, 0)


  test "a group that no frame declared for a while recalls nothing":
    var window = open()
    window.controls.focus("choice", 1)
    window.frame
    window.key(KeyControl.Tab)
    window.controls.begin(SIZE.height, window.now)
    window.controls.finish
    window.frame
    check window.ways(1) == @[0]


  test "a press on the chosen one is told too, as a click on the page":
    var window = open([1, -1, -1])
    discard window.controls.takeButtonDown(ButtonMouse.Left, 30, 70, window.now)
    discard window.controls.takeButtonUp(ButtonMouse.Left, 30, 70, window.now)
    check window.controls.isAnswering
    window.frame
    check window.chosen == [1, -1, -1]


  test "an arrow with Control, Alt or Command is for the program":
    for modifier in [Modifier.Control, Modifier.Alt, Modifier.Command]:
      var window = open([1, -1, -1])
      window.key(KeyControl.Tab)
      check not window.key(KeyControl.Down, {modifier})
      check window.chosen == [1, -1, -1]


  test "Space chooses one that is not chosen, and the pointer and a finger do too":
    var window = open([1, -1, -1])
    check window.ways(2) == @[1, 3]
    discard window.controls.takeKeyDown(KeyControl.Space)
    discard window.controls.takeKeyUp(KeyControl.Space)
    check window.controls.isAnswering
    window.frame
    check window.chosen == [1, 3, -1]
    # Chosen one looks held by it, and is not pressed again.
    window.frame
    check window.controls.takeKeyDown(KeyControl.Space) and window.controls.isMoving
    check window.controls.takeKeyUp(KeyControl.Space) and not window.controls.isAnswering
    window.frame
    discard window.controls.takeButtonDown(ButtonMouse.Left, 30, 30, window.now)
    discard window.controls.takeButtonUp(ButtonMouse.Left, 30, 30, window.now)
    window.frame
    check window.chosen == [0, 3, -1]
    discard window.controls.takeFingerDown(1, 30, 110, window.now)
    discard window.controls.takeFingerUp(1, 30, 110, window.now)
    window.frame
    check window.chosen == [2, 3, -1]



suite "Internal: Sliders":
  test "a press beside the handle brings its middle there, and no further than each end":
    var
      random = initRand(20270101)
      count = 0
    for _ in 1..COUNT_PRESSES:
      let
        thumb = random.rand(0.0..40.0)
        frame: FrameLaid = (random.rand(0.0..200.0), 50.0, random.rand(41.0..300.0), 20.0)
        (least, span) = (random.rand(-50.0..50.0), random.rand(0.1..100.0))
        share = random.rand(0.0..1.0)
        x = random.rand(frame.x .. frame.x + frame.width - 0.001)
        room = frame.width - thumb
      var
        controls: Controls
        value = least + share * span
      if abs(x - frame.x - 0.5 * thumb - share * room) <= 0.5 * thumb + 1e-6: continue  # On handle.
      inc count

      proc tell(controls: var Controls): Slide =
        ## Draw one frame with this slider alone.
        controls.begin(SIZE.height, 0)
        result = controls.slide("it", frame, value, least, least + span, thumb = thumb)
        controls.finish
        value = result.value

      discard controls.tell
      check controls.takeButtonDown(ButtonMouse.Left, x, 60, 0)
      for to in [x, x + random.rand(-400.0..400.0), x - 1000, x + 1000]:
        controls.takeMotion(to, random.rand(0.0..400.0), 0)
        let told = controls.tell
        let
          middle = frame.x + 0.5 * thumb + (value - least) / span * room
          (first, last) = (frame.x + 0.5 * thumb, frame.x + frame.width - 0.5 * thumb)
        check abs(middle - clamp(to, first, last)) < 1e-6 and abs(told.middle - middle) < 1e-6
    check count > COUNT_PRESSES div 2


  test "the handle is found where its value stands, whatever the ends are":
    for (least, most, value, width, x, is_moved) in [
      (-10.0, 30.0, 20.0, 116.0, 75.0, false), (-10.0, 30.0, 20.0, 116.0, 74.9, true),
      (-10.0, 30.0, 20.0, 116.0, 90.9, false), (-10.0, 30.0, 20.0, 116.0, 91.0, true),
      # Handle that is as wide as its slider has no room, so nothing moves it but keys.
      (0.0, 1.0, 1.0, 10.0, 0.5, false), (0.0, 1.0, 0.0, 10.0, 9.5, false),
      (0.0, 1.0, 0.5, THUMB, 3.0, false),
    ]:
      var
        controls: Controls
        told = value

      proc tell(controls: var Controls) =
        ## Draw one frame with this slider alone.
        controls.begin(SIZE.height, 0)
        told = controls.slide("it", (0.0, 0.0, width, 20.0), told, least, most).value
        controls.finish

      controls.tell
      discard controls.takeButtonDown(ButtonMouse.Left, x, 10, 0)
      controls.tell
      checkpoint $value & " at " & $x
      check (told != value) == is_moved
      if width > THUMB: continue
      for to in [x - 300, x + 300]:
        controls.takeMotion(to, 10, 0)
        controls.tell
        check told == value


  test "a press on the handle leaves it until the pointer moves":
    for past in [-8.0, 0, 7.9]:
      var window = open()
      let begun = x(0.5) + past
      discard window.controls.takeButtonDown(ButtonMouse.Left, begun, 30, window.now)
      window.frame
      check window.values[0] == 0.5 and window.said(0) == (false, false)
      check window.told[0].press.is_held and window.told[0].press.is_focused
      window.controls.takeMotion(begun + 1, 30, window.now)
      window.frame
      check abs(window.values[0] - 0.5 - 0.01 * (past + 1)) < 1e-9
    for past in [-8.1, 8.0]:
      var window = open()
      discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.5) + past, 30, window.now)
      window.frame
      check abs(window.values[0] - 0.5 - 0.01 * past) < 1e-9


  test "each key moves a slider by its step, and no further than its ends":
    for (key, step, value, expected) in [
      (KeyControl.Right, 0.0, 0.5, 0.51), (KeyControl.Up, 0.0, 0.5, 0.51),
      (KeyControl.Left, 0.0, 0.5, 0.49), (KeyControl.Down, 0.0, 0.5, 0.49),
      (KeyControl.PageUp, 0.0, 0.5, 0.6), (KeyControl.PageDown, 0.0, 0.5, 0.4),
      (KeyControl.PageUp, 0.0, 0.95, 1.0), (KeyControl.PageDown, 0.0, 0.05, 0.0),
      (KeyControl.Home, 0.0, 0.5, 0.0), (KeyControl.End, 0.0, 0.5, 1.0),
      (KeyControl.Right, 0.3, 0.3, 0.6), (KeyControl.Right, 0.3, 0.9, 0.9),
      (KeyControl.PageUp, 0.3, 0.3, 0.6), (KeyControl.PageDown, 0.3, 0.3, 0.0),
      (KeyControl.End, 0.3, 0.3, 0.9), (KeyControl.End, 0.1, 0.5, 1.0),
      (KeyControl.PageUp, 0.04, 0.4, 0.52), (KeyControl.Right, 2.0, 0.0, 0.0),
    ]:
      for modifiers in [{}, {Modifier.Shift}]:
        var window = open(step)
        window.values[0] = value
        window.controls.focus("slider")
        window.frame
        checkpoint $key & " " & $step & " " & $value
        check window.controls.takeKeyDown(key, modifiers)
        check window.controls.isAnswering == (expected != value)
        window.frame
        check abs(window.values[0] - expected) < 1e-9
        check window.values[0] <= 1
        check window.said(0) == (expected != value, expected != value)
      var window = open(step)
      window.controls.focus("slider")
      window.frame
      check not window.controls.takeKeyDown(key, {Modifier.Control})


  test "a key goes on from the end that a value lies past":
    for (value, key, expected) in [
      (7.0, KeyControl.Left, 0.99), (7.0, KeyControl.PageDown, 0.9), (7.0, KeyControl.Right, 1.0),
      (-7.0, KeyControl.Right, 0.01), (-7.0, KeyControl.PageUp, 0.1), (-7.0, KeyControl.Left, 0.0),
    ]:
      var window = open()
      window.values[0] = value
      window.controls.focus("slider")
      window.frame
      discard window.controls.takeKeyDown(key)
      window.frame
      checkpoint $key & " at " & $value
      check abs(window.values[0] - expected) < 1e-9 and window.said(0) == (true, true)


  test "a slider with no step goes by hundredths and tenths of its own way, however little":
    for (least, most) in [(-50.0, 50.0), (10.0, 30.0), (0.0, 1e-7)]:
      var
        controls: Controls
        told: Slide
        value = 0.5 * (least + most)

      proc tell(controls: var Controls) =
        ## Draw one frame with this slider alone.
        controls.begin(SIZE.height, 0)
        told = controls.slide("it", (0.0, 0.0, 100.0, 20.0), value, least, most)
        value = told.value
        controls.finish

      controls.focus("it")
      controls.tell
      for (key, share) in {KeyControl.Right: 0.51, KeyControl.PageUp: 0.61, KeyControl.Left: 0.6}:
        discard controls.takeKeyDown(key)
        controls.tell
        check told.is_changed and told.is_ended
        check abs(value - least - share * (most - least)) < 1e-9 * (most - least)


  test "a slider that stands first of all is dragged and told as any other":
    var
      controls: Controls
      told: Slide
      value = 0.5
      (is_enabled, is_standing) = (true, true)

    proc tell(controls: var Controls) =
      ## Draw one frame with this slider alone.
      controls.begin(SIZE.height, 0)
      told = Slide(value: value)
      if is_standing:
        told = controls.slide(
          "it", (LEFT, 20.0, 100 + THUMB, 20.0), value, 0, 1, is_enabled = is_enabled
        )
      value = told.value
      controls.finish

    controls.tell
    check controls.takeFingerDown(1, x(0.3), 30, 0) and controls.takeFingerMotion(1, x(0.8), 30, 0)
    controls.tell
    check abs(value - 0.8) < 1e-9 and told.is_changed and not told.is_ended
    check controls.takeFingerUp(1, x(0.8), 30, 0)
    controls.tell
    check told.is_ended and not told.press.is_focused
    # It turns grey in mid of one drag, and leaves in mid of next one.
    for is_leaving in [false, true]:
      discard controls.takeButtonDown(ButtonMouse.Left, x(0.3), 30, 0)
      controls.tell
      (is_enabled, is_standing) = (is_leaving, not is_leaving)
      controls.tell
      check controls.isDragCut == is_leaving
      controls.tell
      check told.is_ended == not is_leaving
      discard controls.takeButtonUp(ButtonMouse.Left, x(0.3), 30, 0)
      (is_enabled, is_standing, value) = (true, true, 0.8)
      controls.tell


  test "steps count from the least value, and the last one is the end where it fits":
    for (least, most, step, count) in [
      (0.0, 0.3, 0.1, 3), (0.1, 0.7, 0.1, 6), (-10.0, 30.0, 7.0, 5), (0.0, 1.0, 0.01, 100),
      (1.0, 1.0, 0.5, 0),
    ]:
      var
        controls: Controls
        value = least

      proc tell(controls: var Controls) =
        ## Draw one frame with this slider alone.
        controls.begin(SIZE.height, 0)
        value = controls.slide("it", (0.0, 0.0, 100.0, 20.0), value, least, most, step).value
        controls.finish

      controls.focus("it")
      controls.tell
      for i in 1 .. count + 2:
        discard controls.takeKeyDown(KeyControl.Right)
        controls.tell
        check abs(value - least - step * float(min(i, count))) < 1e-9
        check value <= most
      discard controls.takeKeyDown(KeyControl.Home)
      controls.tell
      check value == least


  test "a value that differs from its step by the rounding of floats alone is no other value":
    # 3 * 0.3 is less than 0.9 by one bit, and program wrote 0.9.
    var window = open(0.3)
    window.values[0] = 0.9
    window.controls.focus("slider")
    window.frame
    for key in [KeyControl.Right, KeyControl.End]:
      discard window.controls.takeKeyDown(key)
      check not window.controls.isAnswering
      window.frame
      check window.values[0] == 0.9 and window.said(0) == (false, false)
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.3), 30, window.now)
    window.frame
    window.controls.takeMotion(x(0.9), 30, window.now)
    window.frame
    discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.9), 30, window.now)
    check not window.controls.isAnswering


  test "a drag tells each change, and its end once":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, window.now)
    window.frame
    check window.said(0) == (true, false)
    for value in [0.7, 0.6, 0.9]:
      # Frame is told of last move alone.
      window.controls.takeMotion(x(0.1), 300, window.now)
      window.controls.takeMotion(x(value), 300, window.now)
      check window.controls.isMoving and not window.controls.isAnswering
      window.frame
      check abs(window.values[0] - value) < 1e-9 and window.said(0) == (true, false)
      check window.told[0].press.is_over and window.told[0].press.is_held
    discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.9), 300, window.now)
    check window.controls.isAnswering
    window.frame
    check window.said(0) == (false, true)
    check not window.told[0].press.is_over and not window.told[0].press.is_held
    window.frame
    check window.said(0) == (false, false) and not window.controls.isMoving
    window.controls.takeMotion(x(0.2), 300, window.now)
    window.frame
    check abs(window.values[0] - 0.9) < 1e-9
    check window.said(1) == (false, false) and window.said(2) == (false, false)


  test "a drag that comes back to where it began ends with nothing to keep":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.5), 30, window.now)
    for value in [0.7, 0.5]:
      window.controls.takeMotion(x(value), 30, window.now)
      window.frame
      check window.said(0) == (true, false)
    discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.5), 30, window.now)
    check not window.controls.isAnswering
    window.frame
    check window.said(0) == (false, false)


  test "a key and Enter end what the drag changed until then, and the drag goes on":
    for act in [KeyControl.Right, KeyControl.Enter, KeyControl.Tab]:
      var window = open()
      discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, window.now)
      window.frame
      discard window.controls.takeKeyDown(act)
      check window.controls.isAnswering
      window.frame
      check window.said(0) == (act == KeyControl.Right, true)
      check window.told[0].press.is_held
      let value = if act == KeyControl.Right: 0.81 else: 0.8
      check abs(window.values[0] - value) < 1e-9
      # Nothing came since, so lift has nothing to tell; one more move does.
      for to in [0.8, 0.6]:
        discard window.controls.takeButtonUp(ButtonMouse.Left, x(to), 30, window.now)
        check window.controls.isAnswering == (to == 0.6)
        window.frame
        discard window.controls.takeButtonDown(ButtonMouse.Left, x(value), 30, window.now)
        window.frame


  test "a handle that is held while the program moves its value has nothing to keep":
    # As slider that shows how far film went, and that goes on while person holds it.
    for act in [KeyControl.Enter, KeyControl.Tab, KeyControl.Other]:
      var window = open()
      discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.5), 30, window.now)
      for _ in 1..3:
        window.values[0] += 0.01
        window.frame
      if act == KeyControl.Other:
        discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.5), 30, window.now)
      else: discard window.controls.takeKeyDown(act)
      check not window.controls.isAnswering
      window.frame
      check window.said(0) == (false, false) and abs(window.values[0] - 0.53) < 1e-9
    # Person who moves it back to where they pressed changed what program made of it since.
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.5), 30, window.now)
    window.values[0] = 0.6
    window.frame
    window.controls.takeMotion(x(0.5), 31, window.now)
    window.frame
    check window.said(0) == (true, false)
    discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.5), 31, window.now)
    window.frame
    check window.said(0) == (false, true)


  test "a press on the handle changes no value that lies between two steps, nor one that is none":
    for value in [0.5, NaN]:
      var window = open(0.3)
      window.values[0] = value
      window.frame
      let place = window.told[0].middle
      discard window.controls.takeButtonDown(ButtonMouse.Left, place, 30, window.now)
      discard window.controls.takeButtonUp(ButtonMouse.Left, place, 30, window.now)
      check not window.controls.isAnswering
      window.frame
      check window.said(0) == (false, false)


  test "a value between two steps that a drag brings to the nearest one has changed":
    var window = open(0.3)
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.5), 30, window.now)
    window.controls.takeMotion(x(0.55), 30, window.now)
    window.frame
    check abs(window.values[0] - 0.6) < 1e-9 and window.said(0) == (true, false)
    discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.55), 30, window.now)
    window.frame
    check window.said(0) == (false, true)


  test "a slider that moves under a pointer that rests keeps its value":
    var
      controls: Controls
      value = 0.5
      left = LEFT

    proc tell(controls: var Controls) =
      ## Draw one frame with this slider alone.
      controls.begin(SIZE.height, 0)
      value = controls.slide("it", (left, 20.0, 100 + THUMB, 20.0), value, 0, 1).value
      controls.finish

    controls.tell
    discard controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, 0)
    controls.tell
    left += 20
    for _ in 1..2: controls.tell
    controls.takeMotion(x(0.8), 30, 0)
    controls.tell
    check abs(value - 0.8) < 1e-9
    controls.takeMotion(x(0.8) + 1, 30, 0)
    controls.tell
    check abs(value - 0.61) < 1e-9


  test "the left button drags while the right one is down":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Right, x(0.8), 30, window.now)
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, window.now)
    window.controls.takeMotion(x(0.7), 30, window.now)
    window.frame
    check abs(window.values[0] - 0.7) < 1e-9


  test "a press whose lift never came ends its drag at the next press":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), ROWS[0] + 10, window.now)
    window.frame
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.3), ROWS[1] + 10, window.now)
    window.frame
    check window.said(0) == (false, true) and window.said(1) == (true, false)
    window.controls.takeMotion(x(0.4), 300, window.now)
    window.frame
    check abs(window.values[0] - 0.8) < 1e-9 and abs(window.values[1] - 0.4) < 1e-9
    discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.4), 300, window.now)
    window.frame
    window.controls.takeMotion(x(0.9), 300, window.now)
    window.frame
    check abs(window.values[0] - 0.8) < 1e-9 and abs(window.values[1] - 0.4) < 1e-9


  test "a finger whose lift never came ends its drag as it lands again":
    var window = open()
    for (row, value) in [(0, 0.8), (1, 0.3)]:
      discard window.controls.takeFingerDown(1, x(value), ROWS[row] + 10, window.now)
      window.frame
    check window.said(0) == (false, true) and window.said(1) == (true, false)
    discard window.controls.takeFingerMotion(1, x(0.6), ROWS[1] + 10, window.now)
    window.frame
    check abs(window.values[0] - 0.8) < 1e-9 and abs(window.values[1] - 0.6) < 1e-9
    check window.controls.takeFingerUp(1, x(0.6), ROWS[1] + 10, window.now)
    check not window.controls.takeFingerUp(1, x(0.6), ROWS[1] + 10, window.now)


  test "the right button drags nothing, and its lift ends the drag of the left one":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Right, x(0.8), 30, window.now)
    window.controls.takeMotion(x(0.9), 30, window.now)
    discard window.controls.takeButtonUp(ButtonMouse.Right, x(0.9), 30, window.now)
    window.frame
    check window.values[0] == 0.5 and window.said(0) == (false, false)
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, window.now)
    discard window.controls.takeButtonDown(ButtonMouse.Right, x(0.8), 30, window.now)
    discard window.controls.takeButtonUp(ButtonMouse.Right, x(0.7), 30, window.now)
    window.frame
    check window.said(0) == (true, true)
    window.controls.takeMotion(x(0.2), 30, window.now)
    window.frame
    check abs(window.values[0] - 0.7) < 1e-9


  test "two fingers and the mouse each drag a slider of their own, and none takes that of another":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), ROWS[0] + 10, window.now)
    for i in 1..2: discard window.controls.takeFingerDown(i, x(0.2), ROWS[i] + 10, window.now)
    # Two more fingers land on sliders that others drag.
    for i in 3..4: discard window.controls.takeFingerDown(i, x(0.1), ROWS[i-3] + 10, window.now)
    window.frame
    for i, value in [0.8, 0.2, 0.2]: check abs(window.values[i] - value) < 1e-9
    window.controls.takeMotion(x(0.6), 300, window.now)
    for i in 1..2:
      discard window.controls.takeFingerMotion(i, x(0.4), ROWS[i] + 10, window.now)
      discard window.controls.takeFingerMotion(i + 2, x(0.1) + 5, ROWS[i-1] + 10, window.now)
    window.frame
    for i, value in [0.6, 0.4, 0.4]:
      check abs(window.values[i] - value) < 1e-9 and window.said(i) == (true, false)
    # Finger that dragged nothing takes keyboard from none, and ends nothing.
    for i in 3..4:
      discard window.controls.takeFingerUp(i, x(0.1) + 5, ROWS[i-3] + 10, window.now)
      check not window.controls.isAnswering
    discard window.controls.takeFingerUp(2, x(0.4), ROWS[2] + 10, window.now)
    window.frame
    check [window.said(0), window.said(1), window.said(2)] ==
        [(false, false), (false, false), (false, true)]
    check window.told[0].press.is_focused
    discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.6), 300, window.now)
    window.frame
    check [window.said(0), window.said(1)] == [(false, true), (false, false)]


  test "a tap on a slider that the mouse drags takes no keyboard":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, window.now)
    window.frame
    discard window.controls.takeKeyDown(KeyControl.Tab)
    for _ in 1..2: window.frame
    check window.told[1].press.is_focused
    check window.controls.takeFingerDown(1, x(0.2), 30, window.now)
    check window.controls.takeFingerUp(1, x(0.2), 30, window.now)
    check not window.controls.isAnswering
    window.frame
    check window.told[1].press.is_focused and abs(window.values[0] - 0.8) < 1e-9


  test "sliders that move between two frames are each told":
    var window = open()
    window.controls.focus("slider", 1)
    window.frame
    discard window.controls.takeFingerDown(1, x(0.2), ROWS[0] + 10, window.now)
    discard window.controls.takeKeyDown(KeyControl.Right)
    window.frame
    check abs(window.values[0] - 0.2) < 1e-9 and window.said(0) == (true, false)
    check abs(window.values[1] - 0.51) < 1e-9 and window.said(1) == (true, true)


  test "a finger brings the handle to it as it lands, and takes no keyboard":
    var window = open()
    window.controls.focus("slider", 2)
    window.frame
    for (began, ended, is_cancelled) in [(0.53, 0.53, false), (0.2, 0.9, false), (0.4, 0.6, true)]:
      check window.controls.takeFingerDown(1, x(began), 30, window.now)
      window.frame
      check abs(window.values[0] - began) < 1e-9 and window.said(0) == (true, false)
      check not window.told[0].press.is_held and not window.told[0].press.is_over
      check window.controls.takeFingerMotion(1, x(ended), 30, window.now)
      window.frame
      check abs(window.values[0] - ended) < 1e-9
      check window.controls.takeFingerUp(1, x(ended), 30, window.now, is_cancelled)
      window.frame
      check window.said(0) == (false, true)
      check window.told[2].press.is_focused and not window.told[0].press.is_focused


  test "a finger slides once it went further across than down, and else it leaves the value":
    # It has to go further than 15 pixels first.
    for (across, down, is_sliding) in [
      (10.0, 10.0, false), (15.0, 0.0, false), (16.0, 0.0, true), (12.0, 11.0, true),
      (11.0, 12.0, false), (-12.0, 11.0, true), (-12.0, -11.0, true), (-11.0, -12.0, false),
      (12.0, 12.0, true), (-12.0, 12.0, true), (12.0, -12.0, true),
    ]:
      var window = open()
      discard window.controls.takeFingerDown(1, x(0.4), 30, window.now)
      discard window.controls.takeFingerMotion(1, x(0.4) + across, 30 + down, window.now)
      window.frame
      checkpoint $across & " " & $down
      check abs(window.values[0] - (if is_sliding: 0.4 + 0.01 * across else: 0.4)) < 1e-9
      # Way that it began holds until it lifts.
      discard window.controls.takeFingerMotion(1, x(0.4) + across, 30 + 3 * down, window.now)
      discard window.controls.takeFingerMotion(1, x(0.9), 30 + 3 * down, window.now)
      window.frame
      if is_sliding: check abs(window.values[0] - 0.9) < 1e-9
      elif abs(down) > abs(across): check abs(window.values[0] - 0.4) < 1e-9
      discard window.controls.takeFingerUp(1, x(0.9), 30, window.now)
      window.frame
      check window.told[0].is_ended


  test "a slider that turns grey or leaves ends its drag":
    for is_leaving in [false, true]:
      var window = open()
      discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, window.now)
      window.frame
      if is_leaving: window.is_standing = false
      else: window.is_enabled = false
      window.frame
      check not window.told[0].press.is_held
      check window.controls.isAnswering == not is_leaving  # Slider that left can tell nothing.
      window.frame
      check window.said(0) == (false, not is_leaving)
      (window.is_standing, window.is_enabled) = (true, true)
      window.frame
      window.controls.takeMotion(x(0.3), 30, window.now)
      window.frame
      check abs(window.values[0] - 0.8) < 1e-9
      discard window.controls.takeButtonUp(ButtonMouse.Left, x(0.3), 30, window.now)
      check not window.controls.isAnswering
    # Grey one takes pointer and finger, and answers neither.
    var window = open()
    window.is_enabled = false
    window.frame
    check window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, window.now)
    check window.controls.takeButtonUp(ButtonMouse.Left, x(0.8), 30, window.now)
    check window.controls.takeFingerDown(1, x(0.8), 30, window.now)
    check window.controls.takeFingerUp(1, x(0.8), 30, window.now)
    discard window.controls.takeKeyDown(KeyControl.Tab)
    window.frame
    check window.values[0] == 0.5 and window.told[1].press.is_focused


  test "a change that comes as its slider turns grey is told, and its end after it":
    var window = open()
    discard window.controls.takeButtonDown(ButtonMouse.Left, x(0.8), 30, window.now)
    window.frame
    window.controls.takeMotion(x(0.9), 30, window.now)
    window.is_enabled = false
    window.frame
    check abs(window.values[0] - 0.9) < 1e-9 and window.said(0) == (true, false)
    window.frame
    check window.said(0) == (false, true)


  test "a slider that leaves in mid of its drag has the window tell of it, once":
    for (way, is_cut) in [(@[0.8], true), (@[0.5], false), (@[0.5, 0.7, 0.5], false)]:
      var window = open()
      discard window.controls.takeButtonDown(ButtonMouse.Left, x(way[0]), 30, window.now)
      for value in way:
        window.controls.takeMotion(x(value), 30, window.now)
        window.frame
        check not window.controls.isDragCut
      window.is_standing = false
      window.frame
      check window.controls.isDragCut == is_cut and not window.controls.isAnswering
      window.frame
      check not window.controls.isDragCut


  test "a finger whose slider turns grey or leaves presses nothing as it lifts":
    for is_leaving in [false, true]:
      for has_moved in [false, true]:
        var
          controls: Controls
          value = 0.2
          (is_first, is_pressed) = (true, false)

        proc frame(controls: var Controls) =
          ## Lay slider out, or grey one, or button in its place.
          controls.begin(SIZE.height, 0)
          controls.sheet("ground", GROUND):
            let frame: FrameLaid = (LEFT, 20.0, 100 + THUMB, 20.0)
            if is_first or not is_leaving:
              value = controls.slide("slider", frame, value, 0, 1, is_enabled = is_first).value
            else: is_pressed = controls.press("button", frame).is_pressed
            # Grey slider lets finger find button that stands near it.
            if not is_leaving:
              is_pressed = controls.press("near", (LEFT, 45.0, 100 + THUMB, 20.0)).is_pressed
          controls.finish

        controls.frame
        discard controls.takeFingerDown(1, x(0.2), 30, 0)
        discard controls.takeFingerMotion(1, x(0.9), 30, 0)
        controls.frame
        is_first = false
        for _ in 1..2: controls.frame
        if has_moved: discard controls.takeFingerMotion(1, x(0.9) + 1, 30, 0)
        check controls.takeFingerUp(1, x(0.9), 36, 0)
        for _ in 1..2:
          controls.frame
          check not is_pressed
        check abs(value - 0.9) < 1e-9


  test "a finger that scrolls goes on where the slider that it landed on leaves":
    var
      controls: Controls
      (now, top) = (0.0, 0.0)
      is_standing = true

    proc frame(controls: var Controls) =
      ## Lay out part that is taller inside, with slider in it.
      now += SECONDS_FRAME
      controls.begin(SIZE.height, now)
      controls.part("part", (0.0, 0.0, 300.0, 200.0), 900, top):
        if is_standing: discard controls.slide("it", (LEFT, 100 - top, 116.0, 20.0), 0.5, 0, 1)
      controls.finish

    controls.frame
    check controls.takeFingerDown(1, x(0.5), 110, now)
    check controls.takeFingerMotion(1, x(0.5), 70, now)
    controls.frame
    let top_last = top
    is_standing = false
    controls.frame
    check controls.takeFingerMotion(1, x(0.5), 40, now)
    controls.frame
    check top_last > 0 and abs(top - top_last - 30) < 0.001


  test "an error in the answer to a slider leaves that act answered":
    var window = open()
    window.controls.focus("slider")
    window.frame
    discard window.controls.takeKeyDown(KeyControl.Right)
    window.controls.begin(SIZE.height, window.now)
    check window.controls.slide("slider", (LEFT, 20.0, 116.0, 20.0), 0.5, 0, 1).is_ended
    # Program stops here, and never comes to `finish`.
    check not window.controls.isAnswering
    window.frame
    check window.said(0) == (false, false)


  test "a slider with no way, and a value that is none, stay within the ends":
    for (value, least, most, width, expected) in [
      (0.5, 1.0, 1.0, 100.0, 1.0), (1.5, 1.0, 1.0, 100.0, 1.0), (0.5, 2.0, 1.0, 100.0, 2.0),
      (NaN, 0.0, 1.0, 100.0, 0.0), (7.5, 0.0, 1.0, 100.0, 1.0), (-7.0, 0.0, 1.0, 100.0, 0.0),
    ]:
      var
        controls: Controls
        told = value
        middle = 0.0

      proc tell(controls: var Controls) =
        ## Draw one frame with this slider alone.
        controls.begin(SIZE.height, 0)
        let answer = controls.slide("it", (0.0, 0.0, width, 20.0), told, least, most)
        (told, middle) = (answer.value, answer.middle)
        controls.finish

      # Value of program stands until person acts on it, and handle stands at nearest end.
      controls.focus("it")
      controls.tell
      check told == value or value.isNaN
      check middle == (if value == 7.5: 92.0 elif value == 0.5 and most > least: 50.0 else: 8.0)
      discard controls.takeKeyDown(if value > 1: KeyControl.Right else: KeyControl.Left)
      controls.tell
      check told == (if value == 0.5 and most > least: 0.49 else: expected)
      discard controls.takeButtonDown(ButtonMouse.Left, 5, 10, 0)
      controls.takeMotion(4, 10, 0)
      controls.tell
      check told >= least and (told <= most or told == least)
