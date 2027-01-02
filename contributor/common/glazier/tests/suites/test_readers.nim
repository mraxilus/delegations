## Hold what screen reader hears of controls, and what it asks of them.
##   Chromium 159 on Linux was asked over bus of system (AT-SPI 2.52), on 2027-01-02, as Orca asks it.
##     Its page logged each event that came of that.

{.experimental: "strictFuncs".}

import std/[importutils, math, options, random, sequtils, strutils, unittest]

import ../../src/glazier/[controls {.all.}, lists]

import ./recordings


const  #  Fix window of test.
  HEIGHT = 400.0
  SCENES = 400  ## Try so many random windows.
  COUNT_NAMED_LEAST = 2000  ## Expect so many names in them.


func toLine(one: Standing): string =
  ## Write what stands there on one line, so test shows all of it at once.
  result = $one.form
  if one.form == FormStanding.Control: result.add " " & $one.kind
  result.add " " & one.name & " " & $one.index
  if one.holder.isSome: result.add " in " & one.holder.get.name & " " & $one.holder.get.index
  for (is_so, word) in [
    (not one.is_enabled, "grey"), (one.is_chosen, "chosen"), (one.is_focused, "focused"),
    (one.is_over, "over"),
  ]:
    if is_so: result.add ", " & word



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


  test "a list that stands open is the list itself, and the window beside it is nothing":
    var
      controls: Controls
      lists: Lists
      chosen = 1

    proc draw(): Option[Open] {.discardable.} =
      ## Lay list out, and its entries where it stands open.
      controls.begin(HEIGHT, SECONDS_FRAME)
      chosen = lists.choose(
        controls, "unit", (20.0, 20.0, 100.0, 20.0), ["one", "two", "three"], chosen
      ).index
      discard controls.press("under", (20.0, 40.0, 100.0, 20.0))
      result = lists.open(controls, (600.0, HEIGHT), 20)
      controls.finish

    draw()
    controls.unfold("unit")
    for _ in 1..2: draw()
    let open = draw()
    check open.isSome
    check controls.standing.mapIt(it.toLine) == ["List unit 0, focused", "Control Button under 0"]
    for (x, y, is_list) in [(50.0, 50.0, true), (50.0, 30.0, false), (300.0, 300.0, false)]:
      controls.takeMotion(x, y, SECONDS_FRAME)
      checkpoint $x & ", " & $y
      check controls.under.isSome == is_list
      if is_list: check controls.under.get.toLine == "List unit 0, focused, over"
      check controls.isPointerTaken
