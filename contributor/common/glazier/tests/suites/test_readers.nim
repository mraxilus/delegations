## Hold what screen reader hears of controls, and what it asks of them.
##   Chromium 159 on Linux was asked over bus of system (AT-SPI 2.52), on 2027-01-02.
##     Its page logged each event that came of that.

{.experimental: "strictFuncs".}

import std/[importutils, math, options, random, sequtils, strutils, unittest]

import ../../src/glazier/[controls {.all.}, lists]

import ./[readers_page, recordings]


const  #  Fix window of test.
  HEIGHT = 400.0
  SCENES = 400  ## Try so many random windows.
  COUNT_NAMED_LEAST = 2000  ## Expect so many names in them.
  COUNT_ASKS_LEAST = 500  ## Expect so many asks and keys of page.
  COUNT_STEPPED_LEAST = 200  ## Expect so many sliders to move.


func toLine(one: Standing): string =
  ## Write what stands there on one line, so test shows all of it at once.
  result = $one.form
  if one.form == FormStanding.Control: result.add " " & $one.kind
  result.add " " & one.name & " " & $one.index
  if one.holder.isSome: result.add " in " & one.holder.get.name & " " & $one.holder.get.index
  for (is_so, word) in [
    (not one.is_enabled, "grey"), (one.is_chosen, "chosen"), (one.is_lit, "lit"),
    (one.is_focused, "focused"), (one.is_over, "over"),
  ]:
    if is_so: result.add ", " & word


type Page = object  ## Define page that was asked, and what its last frames said.
  controls: Controls
  lists: Lists
  now, top: float
  speeds: array[2, float]
  chosen, choice: int
  is_open: bool
  ringed: string  ## Name what shows ring.
  said: seq[string]  ## Hold what was pressed or changed since act.


proc note(page: var Page, name: string, answer: Press) =
  ## Keep what answer says of this control.
  if answer.is_ringed: page.ringed = name
  if answer.is_pressed: page.said.add name


proc frame(page: var Page) =
  ## Lay page out once, as its document has it.
  page.now += SECONDS_FRAME
  page.ringed = ""
  page.controls.begin(HEIGHT, page.now)
  page.note("v", page.controls.press("v", (0.0, 0.0, 600.0, HEIGHT), KindControl.View))
  for (name, y, kind) in [
    ("a", 20.0, KindControl.Button), ("d", 50.0, KindControl.Button),
    ("l", 80.0, KindControl.Link), ("c", 110.0, KindControl.Tick),
  ]:
    page.note(
      name, page.controls.press(name, (20.0, y, 120.0, 26.0), kind, is_enabled = name != "d")
    )
  page.controls.group("g"):
    for i, name in ["r", "q"]:
      page.note(
        name,
        page.controls.press(
          name, (20 + 40 * float(i), 140.0, 20.0, 26.0), KindControl.Choice,
          is_chosen = page.choice == i
        )
      )
      if page.said.len > 0 and page.said[^1] == name: page.choice = i
  page.controls.part("p", (300.0, 20.0, 200.0, 100.0), 826, page.top):
    page.note("z", page.controls.press("z", (300.0, 420 - page.top, 120.0, 26.0)))
  page.note("t", page.controls.field("t", (20.0, 170.0, 120.0, 26.0), 0, true, false, 0))
  for i, (name, y, most, step) in [("s", 200.0, 100.0, 5.0), ("u", 230.0, 1.0, 0.0)]:
    let slide = page.controls.slide(name, (20.0, y, 120.0, 26.0), page.speeds[i], 0, most, step)
    page.note(name, slide.press)
    page.speeds[i] = slide.value
    if slide.is_ended: page.said.add name & "=" & $slide.value
  let list = page.lists.choose(
    page.controls, "e", (20.0, 260.0, 120.0, 26.0), ["one", "two", "three"], page.chosen
  )
  page.note("e", list.press)
  (page.chosen, page.is_open) = (list.index, list.is_open)
  discard page.lists.open(page.controls, (600.0, HEIGHT), 20)
  page.controls.finish


proc initPage(): Page =
  ## Open page as it was asked, and draw it once.
  result = Page(speeds: [50.0, 0.5])
  result.frame



suite "Internal: What Stands in Frame":
  test "each thing stands in the list by its name, with what holds it":
    var
      controls: Controls
      top = 10.0
      slid = 0.0

    proc draw() =
      ## Lay out one thing of each form.
      controls.begin(HEIGHT, SECONDS_FRAME)
      discard controls.press("scene", (0.0, 0.0, 600.0, HEIGHT), KindControl.View)
      controls.sheet("panel", (20.0, 20.0, 200.0, 300.0)):
        discard controls.press("save", (20.0, 20.0, 50.0, 20.0), is_enabled = false)
        controls.part("rows", (20.0, 50.0, 200.0, 100.0), 300, top):
          controls.cut((20.0, 70.0, 200.0, 80.0)):
            for i in [7, 3]:
              discard controls.press(
                "row", (20.0, 60 + 40 * float(i div 4) - top, 200.0, 40.0), KindControl.Name, i
              )
        controls.group("sides"):
          for i, side in ["left", "right"]:
            discard controls.press(
              side,
              (20.0 + 40 * float(i), 200.0, 40.0, 20.0),
              KindControl.Choice,
              is_chosen = i == 1
            )
        slid = controls.slide("speed", (20.0, 230.0, 100.0, 20.0), 3, 0, 9).value
        discard controls.field("title", (20.0, 260.0, 100.0, 20.0), 0, true, false, 0)
        discard controls.field("size", (20.0, 290.0, 100.0, 20.0), 0, true, true, 0)
      discard controls.list("unit", (300.0, 20.0, 100.0, 20.0), 2, true, 0)
      controls.finish

    draw()
    controls.focus("size")
    controls.takeMotion(30, 75, SECONDS_FRAME)
    draw()
    let standing = controls.standing
    check standing.mapIt(it.toLine) == [
      "Control View scene 0",
      "Sheet panel 0",
      "Control Button save 0 in panel 0, grey",
      "Part rows 0 in panel 0",
      "Control Name row 7 in rows 0",  # Cut around it has no name of program.
      "Control Name row 3 in rows 0, over",
      "Group sides 0 in panel 0",
      "Control Choice left 0 in sides 0",
      "Control Choice right 0 in sides 0, chosen",
      "Slider speed 0 in panel 0",
      "Field title 0 in panel 0",
      "Number size 0 in panel 0, focused",
      "List unit 2",
    ]
    check standing[3].frame == (20.0, 50.0, 200.0, 100.0)
    check standing[4].frame == (20.0, 90.0, 200.0, 40.0)
    check standing[4].shown == (20.0, 90.0, 200.0, 40.0)
    check standing[5].frame == (20.0, 50.0, 200.0, 40.0)
    check standing[5].shown == (20.0, 70.0, 200.0, 20.0)
    check controls.focused.get == standing[11]
    # Pointer stands over nothing that it did not meet, as sheet, scene and place outside tell.
    for (x, y, line) in [
      (30.0, 95.0, "Control Name row 7 in rows 0, over"),
      (30.0, 60.0, "Part rows 0 in panel 0, over"),
      (200.0, 30.0, "Sheet panel 0, over"),
      (400.0, 300.0, "Control View scene 0, over"),
      (350.0, 30.0, "List unit 2, over"),
    ]:
      controls.takeMotion(x, y, SECONDS_FRAME)
      checkpoint line
      check controls.under.get.toLine == line
    controls.takeLeave SECONDS_FRAME
    check controls.under.isNone


  test "the list goes in the order of Tab, and nothing has the keyboard until somebody gives it":
    var controls: Controls
    check controls.standing.len == 0 and controls.focused.isNone and controls.under.isNone
    controls.begin(HEIGHT, SECONDS_FRAME)
    for (name, rank) in [("drawer", 2), ("menu", 1)]:
      controls.sheet(name, (0.0, 0.0, 90.0, 90.0), rank = rank):
        discard controls.press(name & " one", (0.0, 0.0, 20.0, 20.0))
    check controls.standing.len == 0  # Frame under way is no whole one yet.
    controls.finish
    check controls.standing.mapIt(it.name) == ["menu", "menu one", "drawer", "drawer one"]
    check controls.focused.isNone


  test "each name comes back as the program gave it, whatever letters it has":
    privateAccess(Controls)
    const words = ["", "a", "same", "señal ∧ 𝐦", "two\nlines", "zero\0in", 'x'.repeat(300)]
    var
      random = initRand(20270104)
      controls: Controls
      count = 0
    for _ in 1..SCENES:
      var given: seq[Named]
      controls.begin(HEIGHT, SECONDS_FRAME)
      for i in 0..<random.rand(12):
        given.add (words[random.rand(words.high)], random.rand(-3..3) + 10 * i)
        discard controls.press(given[^1].name, (0.0, 0.0, 20.0, 20.0), index = given[^1].index)
      controls.finish
      check controls.standing.mapIt((it.name, it.index)) == given
      check controls.words_shown.len == given.mapIt(it.name.len).sum  # Old names are gone.
      count += given.len
    check count >= COUNT_NAMED_LEAST


  test "a list that stands open has a row for each entry that shows":
    var
      controls: Controls
      lists: Lists
      chosen = 1
    const names = ["one", "two", "three", "four", "five"]

    proc draw(): Option[Open] {.discardable.} =
      ## Lay list out among others, and its entries where it stands open.
      controls.begin(HEIGHT, SECONDS_FRAME)
      controls.sheet("panel", (10.0, 10.0, 200.0, 200.0)):
        chosen = lists.choose(
          controls, "unit", (20.0, 20.0, 100.0, 20.0), names, chosen,
          greys = [false, false, true], index = 4
        ).index
        discard controls.press("under", (20.0, 40.0, 100.0, 20.0))
      result = lists.open(controls, (600.0, HEIGHT), 20, rows_most = 4)
      controls.finish

    draw()
    controls.unfold("unit", 4)
    for _ in 1..2: draw()
    controls.takeMotion(50, 50, SECONDS_FRAME)
    let open = draw()
    check controls.standing.mapIt(it.toLine) == [
      "Sheet panel 0",
      "List unit 4 in panel 0, focused",
      "Control Button under 0 in panel 0",
      "Entry unit 0 in unit 4, lit, over",
      "Entry unit 1 in unit 4, chosen",
      "Entry unit 2 in unit 4, grey",
      "Entry unit 3 in unit 4",
    ]
    for row in lists.rows(open.get):
      let one = controls.standing[3+row.index]
      check (one.index, one.frame, one.is_lit, one.is_chosen, one.is_enabled) ==
          (row.index, row.frame, row.is_lit, row.is_chosen, not row.is_grey)
    check controls.under.get.toLine == "Entry unit 0 in unit 4, lit, over"
    # Field of list, and window beside it, are nothing while it stands open.
    for (x, y) in [(50.0, 30.0), (300.0, 300.0)]:
      controls.takeMotion(x, y, SECONDS_FRAME)
      check controls.under.isNone and controls.isPointerTaken
    # Reader takes one by its place.
    check controls.takeEntry(3)
    for _ in 1..2: draw()
    check chosen == 3 and controls.standing.mapIt(it.form).count(FormStanding.Entry) == 0


  test "entries come after all else, whatever rank that has":
    var
      controls: Controls
      lists: Lists
    for _ in 1..3:
      controls.begin(HEIGHT, SECONDS_FRAME)
      discard lists.choose(controls, "unit", (20.0, 20.0, 100.0, 20.0), ["one", "two"], 0)
      controls.sheet("drawer", (200.0, 0.0, 90.0, 90.0), rank = 2):
        discard controls.press("late", (200.0, 0.0, 20.0, 20.0))
      discard lists.open(controls, (600.0, HEIGHT), 20)
      controls.finish
      controls.unfold("unit")
    check controls.standing.mapIt(it.name & " " & $it.index) ==
        ["unit 0", "drawer 0", "late 0", "unit 0", "unit 1"]


  test "entries of the last frame keep the name of their list while the next one shuts it":
    # Error can end frame between both, and program can ask in mid of one.
    for is_other in [false, true]:
      var
        controls: Controls
        lists: Lists

      proc draw(is_cut = false) =
        ## Lay out two lists, and entries of one that stands open, unless error ends frame there.
        controls.begin(HEIGHT, SECONDS_FRAME)
        for i, name in ["unit", "view"]:
          discard lists.choose(
            controls, name, (20.0 + 200 * float(i), 20.0, 100.0, 20.0), ["one", "two"], 0
          )
        if is_cut: return
        discard lists.open(controls, (600.0, HEIGHT), 20)
        controls.finish

      # Shut list by other act, and have error end that frame before its entries.
      draw()
      controls.unfold("unit")
      for _ in 1..2: draw()
      controls.takeMotion(50, 50, SECONDS_FRAME)
      let stood = controls.standing.mapIt(it.name & " " & $it.index)
      check stood == ["unit 0", "view 0", "unit 0", "unit 1"]
      if is_other: controls.unfold("view") else: check controls.takeKeyDown(KeyControl.Escape)
      draw(is_cut = true)
      check controls.standing.mapIt(it.name & " " & $it.index) == stood
      check controls.standing[^1].holder.get.name == "unit" and controls.under.get.name == "unit"


  test "what is declared first of all holds and is held as any other":
    # Cut around first control has no name, and list that stands first gives its entries one.
    var
      controls: Controls
      lists: Lists
    for _ in 1..3:
      controls.begin(HEIGHT, SECONDS_FRAME)
      discard lists.choose(controls, "unit", (20.0, 20.0, 100.0, 20.0), ["one"], 0)
      discard lists.open(controls, (600.0, HEIGHT), 20)
      controls.finish
      controls.unfold("unit")
    check controls.standing.mapIt(it.toLine) == [
      "List unit 0, focused", "Entry unit 0 in unit 0, chosen, lit"
    ]
    controls.begin(HEIGHT, SECONDS_FRAME)
    controls.cut((0.0, 0.0, 50.0, 50.0)):
      discard controls.press("one", (0.0, 0.0, 20.0, 20.0))
    controls.finish
    check controls.standing.mapIt(it.toLine) == ["Control Button one 0"]



suite "Internal: What Reader Asks":
  test "each ask leaves each control as the page of Chromium left it":
    var
      page = initPage()
      history: seq[string]
      count = 0
      is_away = false  # Whether Tab left page for bar of browser, which no window has.
    for line in ASKS_PAGE.strip.splitLines:
      let
        (words, stated) = (line.split(" | ")[0].split(' '), line.split(" | ")[1].split(' '))
        name = words[1]
      page.said.setLen(0)
      case words[0]
      of "do": page.controls.click(name)
      of "focus": page.controls.focus(name)
      of "raise": page.controls.stepBy(name, 1)
      of "lower": page.controls.stepBy(name, -1)
      of "write": page.controls.write(name, words[2])
      of "key":
        let (key, modifiers) = case name
          of "Space": (KeyControl.Space, {})
          of "Tab": (KeyControl.Tab, {})
          else: (KeyControl.Tab, {Modifier.Shift})
        discard page.controls.takeKeyDown(key, modifiers)
        page.frame
        discard page.controls.takeKeyUp(key)
      else: doAssert false, "Act must be known; got `" & line & "`."
      page.rest
      history.add line
      inc count

      # Page tells of each click too, and of ticks that its browser turns itself.
      var said: seq[string]
      for word in stated[3].split(','):
        let (kind, what) = (word.split(':')[0], word.split(':')[^1])
        if (kind == "click" and what notin ["v", "t", "e"]) or '=' in what:
          said.add (if '=' in what: what.split('=')[0] & "=" & $what.split('=')[1].parseFloat
            else: what)
      if is_away and words[0] == "key" and stated[0] != "-":
        page.controls.focus(stated[0])
        page.rest
      is_away = stated[0] == "-"
      let
        on = if is_away: none(Standing) else: page.controls.focused
        found = @[
          (if on.isSome: on.get.name else: "-"),
          (if on.isSome and page.ringed == on.get.name: "ring" else: "plain"),
          $int(round(page.top)), page.said.join(","), if page.is_open: "expanded" else: "shut"
        ]
      checkpoint history[max(0, history.high-5)..^1].join("\n") & "\n  got " & found.join(" ")
      check found == [stated[0], stated[1], stated[2], said.join(","), stated[4]]
    check count >= COUNT_ASKS_LEAST


  test "clicks wait for each other and for a press before them, and none is lost":
    var page = initPage()
    page.controls.takeMotion(50, 30, page.now)
    check page.controls.takeButtonDown(ButtonMouse.Left, 50, 30, page.now)
    check page.controls.takeButtonUp(ButtonMouse.Left, 50, 30, page.now)
    for name in ["l", "c", "nobody", "d", "p", "z"]: page.controls.click(name)
    check page.controls.isMoving
    for said in [@["a"], @["a", "l"], @["a", "l", "c"], @["a", "l", "c", "z"]]:
      page.frame
      check page.said == said
      page.frame  # Frame after answer shows what came of it, and is free for next one.
      check page.said == said
    check page.controls.focused.get.name == "z"  # Part that has control in it takes none.
    # Two clicks on one control are two presses, and one that comes after error waits for frame.
    page.rest
    page.said.setLen(0)
    for _ in 1..2: page.controls.click("z")
    page.rest
    check page.said == @["z", "z"]
    page.controls.begin(HEIGHT, page.now)
    page.controls.click("a")  # Error ended that frame here.
    check page.controls.isMoving
    page.rest
    check page.said == @["z", "z", "a"]
    # One that program asks for in mid of frame is for boxes of that frame.
    page.rest
    page.said.setLen(0)
    page.controls.begin(HEIGHT, page.now)
    page.controls.click("new")
    discard page.controls.press("new", (0.0, 0.0, 20.0, 20.0))
    page.controls.finish
    check page.controls.isMoving
    page.controls.begin(HEIGHT, page.now)
    check page.controls.press("new", (0.0, 0.0, 20.0, 20.0)).is_pressed
    page.controls.finish


  test "a click takes the press of Space that is down, as on the page":
    # Page was asked so by hand, and mouse that is down kept its press there, as it does here.
    for (is_space, count) in [(true, 1), (false, 2)]:
      var page = initPage()
      page.controls.focus("a")
      page.rest
      if is_space: check page.controls.takeKeyDown(KeyControl.Space)
      else: check page.controls.takeButtonDown(ButtonMouse.Left, 50, 30, page.now)
      page.rest
      page.controls.click("a")
      page.rest
      if is_space: check page.controls.takeKeyUp(KeyControl.Space)
      else: check page.controls.takeButtonUp(ButtonMouse.Left, 50, 30, page.now)
      page.rest
      checkpoint $is_space
      check page.said == "a".repeat(count).mapIt($it)


  test "clicks on a field and on buttons leave the keyboard with the last one":
    for names in [@["t", "a"], @["a", "l", "t"], @["t", "a", "t"], @["a", "t", "l"]]:
      var page = initPage()
      for name in names: page.controls.click(name)
      page.rest
      checkpoint $names
      check page.controls.focused.get.name == names[^1]
      check page.said == names.filterIt(it != "t") and not page.controls.isMoving


  test "a click waits for the answer to an act that an error put off":
    for is_cut in [false, true]:
      var
        controls: Controls
        is_written = false
        count = 0
      for i in 0..8:
        controls.begin(HEIGHT, SECONDS_FRAME)
        count += int(controls.press("go", (0.0, 0.0, 9.0, 9.0), is_enabled = is_written).is_pressed)
        if is_cut and i == 1: continue  # Error ends frame here.
        discard controls.field("name", (0.0, 20.0, 90.0, 20.0), 0, true, false, 0)
        while controls.actFirst("name".toId(0)).isSome:
          is_written = true
          controls.dropActFirst "name".toId(0)
        controls.finish
        if i == 0:
          controls.write("name", "Point a")
          controls.click("go")
      checkpoint $is_cut
      check count == 1


  test "a click finds its control as the press before it left that":
    # First one enables second one and takes third one away, as answer of page to click does.
    var
      controls: Controls
      is_begun = false
      said: seq[string]
    for i in 0..5:
      controls.begin(HEIGHT, SECONDS_FRAME)
      for (name, is_enabled) in [("begin", true), ("end", is_begun), ("leave", true)]:
        if name == "leave" and is_begun: continue
        if controls.press(name, (0.0, 0.0, 9.0, 9.0), is_enabled = is_enabled).is_pressed:
          said.add name
          if name == "begin": is_begun = true
      controls.finish
      if i == 0:
        for name in ["begin", "end", "leave"]: controls.click(name)
    check said == ["begin", "end"] and not controls.isMoving


  test "what nobody can press takes the keyboard from nobody":
    var controls: Controls

    proc draw(): Press {.discardable.} =
      ## Lay out button, and sheet with empty part, group and grey button on it.
      controls.begin(HEIGHT, SECONDS_FRAME)
      result = controls.press("button", (0.0, 0.0, 20.0, 20.0))
      var top = 0.0
      controls.sheet("sheet", (30.0, 0.0, 90.0, 90.0)):
        controls.part("part", (30.0, 0.0, 90.0, 40.0), 400, top): discard
        controls.group("group"):
          discard controls.press(
            "grey", (30.0, 50.0, 20.0, 20.0), KindControl.Choice, is_enabled = false
          )
      controls.finish

    draw()
    controls.focus("button")
    for _ in 1..3: draw()
    for name in ["sheet", "part", "group", "grey", "nobody"]:
      controls.click(name)
      controls.write(name, "1")
      controls.stepBy(name, 1)
      checkpoint name
      check not controls.isMoving
      let press = draw()
      check press.is_focused and press.is_ringed and not press.is_pressed


  test "a slider goes by steps of a reader as by as many arrows, and tells its end each time":
    var
      random = initRand(20270105)
      count_moved = 0
    for _ in 1..SCENES:
      let
        (least, span) = (float(random.rand(-50..50)), float(random.rand(0..100)))
        step = [0.0, 0.3, 1.0, 7.0][random.rand(3)]
        value = least + random.rand(-1.0..1.2) * span
      var
        windows: array[2, Controls]  # Reader asks first one, and person strikes keys in other.
        speeds = [value, value]

      proc draw(which: int): bool {.discardable.} =
        ## Lay slider out in this window, and tell whether act ended that changed it.
        windows[which].begin(HEIGHT, SECONDS_FRAME)
        let slide = windows[which].slide(
          "speed", (0.0, 0.0, 100.0, 20.0), speeds[which], least, least + span, step
        )
        speeds[which] = slide.value
        windows[which].finish
        slide.is_ended

      # Move both by as many steps, and compare where they stand.
      for which in 0..1: draw(which)
      windows[1].focus("speed")
      draw(1)
      let
        steps = random.rand(-4..4)
        key = if steps < 0: KeyControl.Left else: KeyControl.Right
      windows[0].stepBy("speed", steps)
      for _ in 1..abs(steps):
        discard windows[1].takeKeyDown(key)
        discard windows[1].takeKeyUp(key)
        draw(1)
      checkpoint $(least, span, step, steps, value)
      check draw(0) == (speeds[0] != value)
      check abs(speeds[0] - speeds[1]) < 1e-9 * (1 + abs(speeds[1]))
      check windows[0].focused.isNone
      count_moved += int(speeds[0] != value)
    check count_moved >= COUNT_STEPPED_LEAST


  test "each step of a slider counts, wherever in a frame the program asks for it":
    for place in 0..2:  # Before slider stands in frame, after it, and after frame.
      var
        controls: Controls
        speed = 0.0
      for i in 0..8:
        controls.begin(HEIGHT, SECONDS_FRAME)
        let is_asking = i in 1..4
        if is_asking and place == 0: controls.stepBy("speed", 1)
        speed = controls.slide("speed", (0.0, 0.0, 100.0, 20.0), speed, 0, 100, 1).value
        if is_asking and place == 1: controls.stepBy("speed", 1)
        controls.finish
        if is_asking and place == 2: controls.stepBy("speed", 1)
      checkpoint $place
      check speed == 4


  test "a step or number that comes while a hand holds the slider tells one end, as an arrow does":
    for act in ["step", "number", "arrow"]:
      var
        controls: Controls
        speed = 50.0
        ends: seq[float]

      proc draw() =
        ## Lay slider out, and keep each end that it tells.
        controls.begin(HEIGHT, SECONDS_FRAME)
        let slide = controls.slide("speed", (0.0, 0.0, 100.0, 20.0), speed, 0, 100, 1)
        speed = slide.value
        if slide.is_ended: ends.add speed
        controls.finish

      draw()
      check controls.takeButtonDown(ButtonMouse.Left, 50, 10, SECONDS_FRAME)
      for _ in 1..2: draw()
      case act
      of "step": controls.stepBy("speed", 1)
      of "number": controls.write("speed", "51")
      else: check controls.takeKeyDown(KeyControl.Right)
      for _ in 1..2: draw()
      check controls.takeButtonUp(ButtonMouse.Left, 50, 10, SECONDS_FRAME)
      for _ in 1..2: draw()
      checkpoint act
      check ends == [51.0]


  test "a slider takes a number that a reader writes, and nothing else":
    var
      controls: Controls
      speed = 20.0

    proc draw(): Slide =
      ## Lay slider out.
      controls.begin(HEIGHT, SECONDS_FRAME)
      result = controls.slide("speed", (0.0, 0.0, 100.0, 20.0), speed, 0, 100, 5)
      speed = result.value
      controls.finish

    discard draw()
    for (text, stated, is_ended) in [
      ("62", 60.0, true), ("60", 60.0, false), ("61", 60.0, false), ("-5", 0.0, true),
      ("1e9", 100.0, true), ("fast", 100.0, false), ("", 100.0, false), ("7 or 8", 100.0, false),
    ]:
      controls.write("speed", text)
      let slide = draw()
      checkpoint text
      check (slide.value, slide.is_ended) == (stated, is_ended)
