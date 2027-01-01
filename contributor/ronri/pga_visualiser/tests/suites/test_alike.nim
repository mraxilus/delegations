## Run `Alike` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../tools/alike


func textAt(x, y: float; words: string; size = 11.5, ink = "139,150,163,1.00"): string =
  ## Write line of log for one text, as wide as its words at six pixels for each.
  &"text\t{x:.1f}\t{y:.1f}\t{6.0 * float(words.len):.1f}\t15.0\t0\t{size:.1f}\t{ink}\t{words}\n"

func boxAt(x, y: float; fill = "22,27,34,1.00", border = "42,50,61,1.00", sides = 15): string =
  ## Write line of log for one box.
  &"box\t{x:.1f}\t{y:.1f}\t80.0\t30.0\t8.0\t{sides}\t{fill}\t{border}\n"

func found(page, window: string): seq[string] =
  ## Compare two still frames.
  compareState(page, window, is_moving = false, alone = @[])

func foundRows(page, window: string, alone: seq[string] = @[]): seq[string] =
  ## Compare two frames whose figures move.
  compareState(page, window, is_moving = true, alone)



suite "Alike":
  test "two frames drawn alike hold no finding, whatever order each was drawn in":
    let (one, other) = (textAt(14.0, 80.0, "undo") & boxAt(4.0, 70.0), boxAt(4.0, 70.0))
    check found(one, one).len == 0
    check found(one, other & textAt(14.0, 80.0, "undo")).len == 0
    # Half pixel is what log's own digits and lengths of browser leave between two.
    check found(textAt(14.0, 80.0, "undo"), textAt(14.5, 79.5, "undo")).len == 0
    check found(textAt(14.0, 80.0, "undo"), textAt(14.0, 81.0, "undo")).len == 1


  test "each way in which one thing is drawn otherwise is named":
    let page = textAt(14.0, 80.0, "undo")
    for (window, said) in [
      (textAt(16.0, 80.0, "undo"), "stands at 16.0"),
      (textAt(14.0, 83.0, "undo"), "stands at 14.0, 83.0"),
      (textAt(14.0, 80.0, "undo", size = 12.5), "size 12.5 for 11.5"),
      (textAt(14.0, 80.0, "undo", ink = "231,236,241,1.00"), "colour 231,236,241"),
      (textAt(14.0, 80.0, "undo", ink = "139,150,163,0.60"), "colour 139,150,163,0.60"),
    ]:
      check found(page, window).len == 1
      check found(page, window)[0].contains(said)
    let box = boxAt(4.0, 70.0)
    check found(box, boxAt(4.0, 70.0, fill = "57,84,140,1.00"))[0].contains("fill 57,84,140")
    check found(box, boxAt(4.0, 70.0, border = "0,167,165,1.00"))[0].contains("border 0,167,165")
    check found(box, boxAt(4.0, 70.0, sides = 1))[0].contains("sides 1 for 15")
    # Colour that shows nothing is same in every tone.
    check found(
      boxAt(4.0, 70.0, fill = "0,0,0,0.00"), boxAt(4.0, 70.0, fill = "255,255,255,0.00")
    ).len == 0


  test "what one front end alone draws is named, and twice where it is drawn twice":
    let (one, other) = (textAt(14.0, 80.0, "undo"), textAt(14.0, 80.0, "redo"))
    check found(one, "") == @["page alone draws text `undo` at 14.0, 80.0, 24.0 by 15.0"]
    check found("", one)[0].startsWith("window alone draws text `undo`")
    check found(one, other).len == 2
    check found(one & one, one).len == 1
    # Same words far apart stand for two things.
    check found(one, textAt(14.0, 400.0, "undo")).len == 2


  test "a control that one front end says otherwise is named, wherever its figures move":
    func saidAt(y: float; name: string; states = "", told = "", role = "button"): string =
      ## Write line of log for what screen reader is told of one control.
      &"said\t14.0\t{y:.1f}\t80.0\t30.0\t{role}\t{name}\t\t{states}\t{told}\n"
    let page = saidAt(70.0, "grid", "pressed=true", "Rule a grid.")
    check found(page, page).len == 0
    check foundRows(page, page) == @["no row stands on both"]  # It reads texts apart.
    for (window, part) in [
      (saidAt(70.0, "grid", "pressed=false", "Rule a grid."), "states `pressed=false`"),
      (saidAt(70.0, "grid", "", "Rule a grid."), "states ``"),
      (saidAt(70.0, "grid", "pressed=true"), "description ``"),
    ]:
      check found(page, window).len == 1 and part in found(page, window)[0]
      check foundRows(page, window).len == 2 and part in foundRows(page, window)[1]
    # Role parts two controls at one place, and blanks that browser runs together part none.
    check found(page, saidAt(70.0, "grid", "pressed=true", "Rule a grid.", "checkbox")).len == 2
    check found(saidAt(70.0, "HD 95735"), saidAt(70.0, "HD  95735")).len == 0
    # Control that neither side names is fault of both.
    check found(saidAt(70.0, ""), saidAt(70.0, "")).len == 2
    check found(saidAt(70.0, "", role = "status"), saidAt(70.0, "", role = "status")).len == 0
    # Control of one side alone is named where figures move, unless script lists it.
    let shared = saidAt(400.0, "acts")
    check foundRows(page & shared, shared)[1].startsWith("page alone says button said `grid`")
    check foundRows(saidAt(70.0, "vsync") & shared, shared, @["vsync"]).len == 1


  test "each press of Tab is held to the control that it reaches":
    func stopAt(index: int; x: float): string =
      ## Write line of log for one place that Tab brought keyboard to.
      &"stop\t{x:.1f}\t70.0\t80.0\t30.0\t{index}\n"
    let page = stopAt(0, 4.0) & stopAt(1, 104.0)
    check found(page, page).len == 0
    # Two controls in other order are two findings, though each front end rings both.
    let turned = stopAt(0, 104.0) & stopAt(1, 4.0)
    check found(page, turned).len == 2
    check found(page, turned)[0].contains("stop 0 at 4.0") and
        found(page, turned)[0].contains("stands at 104.0")
    check found(page, stopAt(0, 4.0)) == @["page alone draws stop 1 at 104.0, 70.0, 80.0 by 30.0"]


  test "rows are judged by their names and pitch where their figures move":
    func table(top: float, figures: openArray[string]): string =
      ## Write rows of one table, 18 pixels apart, each figure ending at one edge.
      for index, name in ["build", "camera", "swap"]:
        let y = top + 18.0 * float(index)
        result.add textAt(14.0, y, name)
        result.add textAt(385.0 - 6.0 * float(figures[index].len), y + 2.0, figures[index])
    let page = table(100.0, ["0.41 (0.40) ms", "0.02 (0.01) ms", "12.00 (9.10) ms"])
    check foundRows(page, table(100.0, ["1.41 (1.40) ms", "—", "2.00 (9.10) ms"])).len == 0
    # Table that stands lower as whole is alike: row above it, on one side alone, pushed it.
    check foundRows(page, table(112.0, ["1.41 (1.40) ms", "—", "2.00 (9.10) ms"])).len == 0
    let pushed = page.replace("\t136.0\t", "\t141.0\t")  # Name of last row, and not its figure.
    check foundRows(page, pushed).len > 0
    # Triangle beside name is held to its row, and to way that it points.
    func markAt(y: float, turn = 0.0): string =
      ## Write line of log for triangle that folds row.
      &"mark\t14.0\t{y:.1f}\t8.0\t8.0\t{turn:.2f}\t139,150,163,1.00\n"
    check foundRows(page & markAt(103.0), page & markAt(103.0)).len == 0
    for other in ["", markAt(104.1), markAt(103.0, turn = 1.0)]:
      check foundRows(page & markAt(103.0), page & other).len == 1


  test "a row that one front end alone has is named, unless the script lists it":
    let
      page = textAt(14.0, 100.0, "build") & textAt(14.0, 118.0, "heap") &
          textAt(14.0, 136.0, "acts")
      window = textAt(14.0, 100.0, "build") & textAt(14.0, 118.0, "acts")
    check foundRows(page, window) == @["page alone draws row `heap`"]
    check foundRows(page, window, alone = @["heap"]).len == 0
    check foundRows(window, page) == @["window alone draws row `heap`"]
    # Two frames with no row between them are not alike in silence.
    check foundRows(page, "") == @["no row stands on both"]


  test "the script names its states, and the words that one front end alone has":
    const script = "alone\tvsync\nstate\topen\nclick\tundo\t0\nstate\tdiagnostics\tmoving\n"
    check script.states ==
      @[(name: "open", is_moving: false), ("diagnostics", true)]
    check script.wordsAlone == @["vsync"]


  test "an open list is held by the words of its entries, and its field by the one it shows":
    func entryAt(y: float; rank: int; words: string): string =
      ## Write lines of log for entry of window, and for its text.
      &"entry\t10.0\t{y:.1f}\t200.0\t20.0\t{rank}\t{words}\n" & textAt(14.0, y + 2.0, words)
    func fieldAt(shown: int; words: string): string =
      ## Write lines of log for field, whose list of two entries stands under it.
      &"field\t10.0\t90.0\t200.0\t20.0\t{shown}\n" & textAt(14.0, 92.0, words)
    const list = "list\t10.0\t110.0\t200.0\t40.0\t1\t2\n"
    let
      under = textAt(14.0, 300.0, "under")
      offered = "entry\t0\t0\t0\t0\t0\tone\nentry\t0\t0\t0\t0\t1\ttwo\n"
      page = textAt(14.0, 92.0, "one") & under & offered
      entries = entryAt(110.0, 0, "one") & entryAt(130.0, 1, "two")
      moved = list & fieldAt(1, "two") & entries  # Key moved to second entry, and field shows it.
    check found(page, moved & under).len == 0
    check found(page, moved & textAt(14.0, 300.0, "other")).len > 0
    check found(page, moved) == @["page alone draws text `under` at 14.0, 300.0, 30.0 by 15.0"]
    # Wrong word in entry or in field, entry too few, and list that one side alone opened.
    check found(page, list & fieldAt(1, "two") & entryAt(110.0, 0, "two") & under) ==
      @["entry 0 of list: window's words `two` for `one`"]
    check found(page, list & fieldAt(1, "one") & entries & under) ==
      @["field of list: window shows @[\"one\"] for `two`"]
    check found(page & "entry\t0\t0\t0\t0\t2\tthree\n", moved & under) ==
      @["list: window's holds 2 entries for 3"]
    check found(page, textAt(14.0, 92.0, "one") & under) == @["list stands open on page alone"]
    check found(textAt(14.0, 92.0, "one") & under, moved & under)[0] ==
      "list stands open on window alone"


  test "the shape of the pointer is held, though it has no place":
    func pointerAs(shape: string): string = "pointer\t0\t0\t0\t0\t" & shape & "\n"
      ## Write line of log for shape that pointer takes.
    check found(pointerAs("text"), pointerAs("text")).len == 0
    check found(pointerAs("text"), pointerAs("default")) ==
      @["pointer: window's shape default for text"]


  test "what takes the keys is held, though it has no place":
    const (control, view) = ("keys\t0\t0\t0\t0\tcontrol\n", "keys\t0\t0\t0\t0\tview\n")
    check found(control, control).len == 0
    check found(view, control) == @["keys: window's taken by control for view"]


  test "a line of log that lacks a cell stops the comparison":
    expect AssertionDefect: discard "text\t1.0\t2.0\t3.0\t4.0\t0\t11.5\n".toDrawn
