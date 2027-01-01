## Hold what list that opens does, as `<select>` of Chromium does it on Linux.
##   `lists_page.nim` gives acts and what each one left there; list follows same acts here.
##   Law that page cannot show stands apart: where it opens, what program asks, and what it must
##       not do.
##   Not covered: finger on list of page, since no tool here moves one over window of system.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, strutils, unittest]

import ../../src/glazier/[controls {.all.}, lists, scrolls]

import ./[lists_page, recordings]


const  #  Fix window of test, its list, and button that list covers as it opens.
  SIZE = (width: 800.0, height: 612.0)
  HEIGHT_ROW = 24.0
  FRAME: FrameLaid = (20.0, 30.0, 200.0, 24.0)
  FRAME_UNDER: FrameLaid = (20.0, 60.0, 200.0, 24.0)
  FRAME_BESIDE: FrameLaid = (400.0, 60.0, 100.0, 24.0)
  BESIDE = (x: 450.0, y: 72.0)  ## Stand over button beside list.
  COUNT_ACTS_LEAST = 400  ## Expect so many acts of page.
  PLACES = 4000  ## Try so many random places of field.
  COUNT_OPEN_LEAST = 1900  ## Expect so many of them in sight of window.
  ROUNDING = 1e-9  ## Let places part by so much, as sums of floats do.
  NAMES = @["Apple", "apricot", "Banana", "Blue", "Cherry"]
  MANY = (0..39).mapIt("entry " & $it)

type Shown = object  ## Define window of suite, and what its last frame said.
  controls: Controls
  lists: Lists
  now: float
  names: seq[string]
  greys: seq[bool]
  chosen: int
  list: List
  open: Option[Open]
  rows: seq[Row]
  under, beside: Press
  changes: int  ## Count frames in which person chose other entry.
  top: float
  is_there, is_enabled, is_failing: bool
  frame: FrameLaid
  rows_most: int


proc draw(shown: var Shown) =
  ## Lay window out once, with button under list and one beside it.
  shown.now += SECONDS_FRAME
  shown.controls.begin(SIZE.height, shown.now)
  if shown.is_there:
    shown.list = shown.lists.choose(
      shown.controls, "list", shown.frame, shown.names, shown.chosen, shown.greys,
      is_enabled = shown.is_enabled
    )
    shown.chosen = shown.list.index
    shown.changes += int(shown.list.is_changed)
  if shown.is_failing: raise newException(ValueError, "Program stopped.")
  shown.under = shown.controls.press("under", FRAME_UNDER)
  shown.beside = shown.controls.press("beside", FRAME_BESIDE)
  shown.open = shown.lists.open(shown.controls, SIZE, HEIGHT_ROW, shown.rows_most)
  shown.rows = if shown.open.isSome: shown.lists.rows(shown.open.get).toSeq else: @[]
  shown.controls.finish


proc rest(shown: var Shown, seconds = 0.05) =
  ## Draw for so long, and until window stands still.
  let until = shown.now + seconds
  for i in 1..FRAMES_MOST:
    shown.draw
    if shown.now >= until and not shown.controls.isMoving: return
  doAssert false, "Window must come to rest."


proc show(names: seq[string], chosen = 0, greys: seq[bool] = @[], frame = FRAME): Shown =
  ## Show window with this list.
  result = Shown(
    names: names, chosen: chosen, greys: greys, frame: frame, rows_most: ROWS_MOST,
    is_there: true, is_enabled: true
  )
  result.rest


proc key(shown: var Shown, key: KeyControl, modifiers: set[Modifier] = {}) =
  ## Strike key, with its text as system sends it, and rest.
  check shown.controls.takeKeyDown(key, modifiers)
  shown.draw
  if key == KeyControl.Space: discard shown.controls.takeLetters(" ")
  shown.draw
  check shown.controls.takeKeyUp(key)
  shown.rest


proc write(shown: var Shown, text: string) =
  ## Strike keys of these letters.
  for letter in text:
    if letter == ' ': shown.key KeyControl.Space
    else:
      check shown.controls.takeKeyDown(KeyControl.Letter)
      check shown.controls.takeLetters($letter)
      check shown.controls.takeKeyUp(KeyControl.Letter)
      shown.draw


proc press(shown: var Shown; x, y: float; button = ButtonMouse.Left) =
  ## Press and let go button there, as person does, frame after frame.
  shown.controls.takeMotion(x, y, shown.now)
  shown.draw
  discard shown.controls.takeButtonDown(button, x, y, shown.now)
  shown.draw
  discard shown.controls.takeButtonUp(button, x, y, shown.now)
  shown.rest


func middle(frame: FrameLaid): (float, float) =
  ## Find middle of box.
  (frame.x + 0.5 * frame.width, frame.y + 0.5 * frame.height)

func rowPlace(shown: Shown, rank: int): (float, float) = shown.rows[rank].frame.middle
  ## Find middle of entry that shows at this rank.

func lit(shown: Shown): seq[int] = shown.rows.filterIt(it.is_lit).mapIt(it.index)
  ## List entries that show as lit, of which there is one at most.


proc play(shown: var Shown, act: string, place: var (float, float)) =
  ## Do one act of recording.
  ##   Entry is named by its rank among those that show, as recorder found it.
  let words = act.split(' ')

  template at(x, y: float) =
    ## Put pointer there, one pixel beside where it stood at last act, so that it moves.
    place = ((if place[0] == x: x + 1 else: x), y)

  template row(word: string) = at(60.0, 66 + HEIGHT_ROW * float(word.parseInt))
    ## Put pointer on entry.

  template move() =
    ## Move pointer to that place.
    shown.controls.takeMotion(place[0], place[1], shown.now)
    shown.draw

  template push(button = ButtonMouse.Left) =
    ## Press button there.
    discard shown.controls.takeButtonDown(button, place[0], place[1], shown.now)
    shown.draw

  template lift(button = ButtonMouse.Left) =
    ## Let button go there.
    discard shown.controls.takeButtonUp(button, place[0], place[1], shown.now)
    shown.draw

  case words[0]
  of "focus": shown.controls.focus "list"
  of "wait": shown.rest 1.1
  of "type": shown.write act[5..^1]
  of "key":
    var modifiers: set[Modifier]
    let parts = words[1].split('+')
    for modifier in Modifier:
      if $modifier in parts: modifiers.incl modifier
    let key = parseEnum[KeyControl](parts[^1])
    discard shown.controls.takeKeyDown(key, modifiers)
    shown.draw
    if key == KeyControl.Space: discard shown.controls.takeLetters(" ")
    shown.draw
    discard shown.controls.takeKeyUp(key)
  of "field", "other":
    let button = if words[0] == "field": ButtonMouse.Left else: ButtonMouse.Right
    if words.len == 1: at(60, 42) else: row words[1]
    move()
    push button
    lift button
  of "beside":
    at(500, 300)
    move()
    push()
    lift()
  of "away":
    at(500, 300)
    move()
  of "hover":
    row words[1]
    move()
  of "press":
    row words[1]
    move()
    push()
    lift()
  of "drag":
    if words.len == 2: at(60, 42) else: row words[1]
    move()
    push()
    row words[^1]
    move()
    lift()
  of "wheel":
    if shown.list.is_open: row "5" else: at(60, 42)
    move()
    discard shown.controls.takeTurn(place[0], place[1], parseFloat(words[1]), shown.now, {})
    shown.rest 0.5
  else: doAssert false, "Act must be known; got `" & act & "`."
  shown.rest


proc openAt(
  field: FrameLaid; size: tuple[width, height: float]; height_row, width: float; count, chosen: int
): (Option[Open], seq[Row]) =
  ## Open list of so many entries by key, and say where they stand; none where no key opens it.
  var
    controls: Controls
    lists: Lists
  for i in 1..3:
    controls.begin(size.height, float(i))
    discard lists.choose(controls, "list", field, newSeqWith(count, "entry"), chosen)
    result[0] = lists.open(controls, size, height_row, width = width)
    controls.finish
    if i == 1: controls.focus "list"
    elif i == 2: discard controls.takeKeyDown(KeyControl.F4)
  if result[0].isSome: result[1] = lists.rows(result[0].get).toSeq



suite "Internal: Lists as on Page":
  test "each act leaves the list as the page of Chromium left it":
    var count = 0
    for (names, marks, chosen, acts) in RUNS_LISTS:
      var
        shown = show(names, chosen, marks.mapIt(it == '1'))
        place = (500.0, 400.0)
      shown.controls.takeMotion(place[0], place[1], shown.now)
      shown.rest
      for line in acts.split(" | "):
        let parts = line.split(" > ")
        checkpoint line & " of " & acts & " in " & $names
        shown.play(parts[0], place)
        check $shown.chosen & (if shown.list.is_open: " open" else: "") == parts[1]
        inc count
    check count >= COUNT_ACTS_LEAST



suite "Internal: Lists":
  test "a list opens right under its field, and over it where it fits only there":
    for (field, size, height, width, count, place) in [
      # First cases stood so on page: field 24 high with 5 entries, 40, and 40 low in its window.
      ((20.0, 30.0, 200.0, 24.0), SIZE, 24.0, 0.0, 5, (20.0, 54.0, 200.0, 120.0)),
      ((20.0, 30.0, 200.0, 24.0), SIZE, 24.0, 0.0, 40, (20.0, 54.0, 200.0, 480.0)),
      ((20.0, 560.0, 200.0, 24.0), SIZE, 24.0, 0.0, 40, (20.0, 80.0, 200.0, 480.0)),
      ((20.0, 30.0, 200.0, 24.0), SIZE, 24.0, 260.0, 5, (20.0, 54.0, 260.0, 120.0)),
      # It fits to last pixel, and both sides have same room.
      ((20.0, 468.0, 200.0, 24.0), SIZE, 24.0, 0.0, 5, (20.0, 492.0, 200.0, 120.0)),
      ((20.0, 294.0, 200.0, 24.0), SIZE, 24.0, 0.0, 40, (20.0, 318.0, 200.0, 288.0)),
      # Window holds it: fewer entries on larger side, and no edge of it past that of window.
      ((20.0, 300.0, 200.0, 24.0), SIZE, 24.0, 0.0, 40, (20.0, 12.0, 200.0, 288.0)),
      ((20.0, 288.0, 200.0, 24.0), SIZE, 24.0, 0.0, 40, (20.0, 312.0, 200.0, 288.0)),
      ((700.0, 30.0, 90.0, 24.0), SIZE, 24.0, 260.0, 5, (540.0, 54.0, 260.0, 120.0)),
      ((-50.0, 30.0, 90.0, 24.0), SIZE, 24.0, 0.0, 5, (0.0, 54.0, 90.0, 120.0)),
      ((20.0, 30.0, 200.0, 24.0), SIZE, 24.0, 900.0, 5, (0.0, 54.0, 800.0, 120.0)),
      ((20.0, 30.0, 200.0, 24.0), SIZE, 24.0, 0.0, 0, (20.0, 54.0, 200.0, 24.0)),
    ].items:
      let (open, _) = openAt(field, size, height, width, count, chosen = min(0, count - 1))
      check (field, width, count, open.get.frame) == (field, width, count, place)


  test "wherever its field stands, an open list is inside the window, and over no field with room":
    var
      random = initRand(2027)
      count_open = 0
    for _ in 1..PLACES:
      let
        size = (width: random.rand(50.0..900.0), height: random.rand(40.0..900.0))
        field: FrameLaid = (
          random.rand(-100.0..900.0), random.rand(-100.0..900.0), random.rand(1.0..300.0),
          random.rand(10.0..40.0)
        )
        row = random.rand(10.0..40.0)
        count = random.rand(1..60)
        (open, rows) = openAt(field, size, row, 0, count, chosen = random.rand(count - 1))
        foot = field.y + field.height
      check open.isSome == (foot > 0 and field.y < size.height)
      if open.isNone: continue  # No key opens list whose field is out of sight.
      inc count_open
      let (frame, whole) = (open.get.frame, row * float(min(count, ROWS_MOST)))
      check frame.x >= 0 and frame.x + frame.width <= size.width + ROUNDING
      check frame.y >= 0 and frame.y + frame.height <= size.height + ROUNDING
      check frame.height <= whole + ROUNDING and rows.len >= int(round(frame.height / row))
      check rows.countIt(it.is_chosen) == 1  # It shows, wherever in list it stands.
      for shown in rows:
        if shown.is_chosen and shown.index > int(round(frame.height / row)):
          check abs(shown.frame.y + row - frame.y - frame.height) < ROUNDING
      if whole <= max(size.height - foot, field.y):
        check abs(frame.height - whole) < ROUNDING
        check abs(frame.y - foot) < ROUNDING or abs(frame.y + whole - field.y) < ROUNDING
    check count_open >= COUNT_OPEN_LEAST


  test "a list opens with its first entry on top, and with a chosen one past the end at its foot":
    for (chosen, first) in [(0, 0), (19, 0), (20, 1), (39, 20)]:
      var shown = show(MANY, chosen)
      shown.press(60, 42)
      check (shown.rows.len, shown.rows[0].index, shown.lit) == (20, first, @[chosen])
      check shown.open.get.top == HEIGHT_ROW * float(first)
      check shown.open.get.height == HEIGHT_ROW * 40


  test "a list that opens in the frame which chose its entry shows that one":
    var shown = show(MANY)
    shown.controls.focus "list"
    shown.rest
    for key in [KeyControl.End, KeyControl.Enter]: discard shown.controls.takeKeyDown(key)
    shown.draw
    check shown.chosen == 39 and shown.list.is_open
    check (shown.lit, shown.rows[0].index) == (@[39], 20)
    check shown.rows.filterIt(it.is_chosen).mapIt(it.index) == @[39]


  test "a key brings the entry that it lights into view, and no further than it has to":
    var shown = show(MANY)
    shown.press(60, 42)
    for (key, lit, first) in [
      (KeyControl.PageDown, 19, 0), (KeyControl.Down, 20, 1), (KeyControl.PageDown, 39, 20),
      (KeyControl.PageUp, 20, 20), (KeyControl.Up, 19, 19), (KeyControl.Home, 0, 0),
      (KeyControl.End, 39, 20), (KeyControl.Down, 39, 20),
    ]:
      shown.key key
      check (key, shown.lit, shown.rows[0].index) == (key, @[lit], first)
      check shown.rows.len == 20 and shown.changes == 0

    # Page is one entry less than what shows, and one entry at least.
    for (rows_most, lit) in [(3, 2), (2, 1), (1, 1)]:
      shown.key KeyControl.Home
      shown.rows_most = rows_most
      shown.rest
      shown.key KeyControl.PageDown
      check (rows_most, shown.lit) == (rows_most, @[lit])


  test "each entry that shows says what it is and where it stands":
    var shown = show(NAMES, chosen = 1, greys = @[false, false, true])  # Rest is not grey.
    check shown.open.isNone and not shown.list.is_open and shown.rows == @[]
    shown.press(60, 42)
    check shown.list.is_open
    shown.key KeyControl.Down
    for i, row in shown.rows:
      check row.index == i
      check row.frame == (20.0, 54.0 + HEIGHT_ROW * float(i), 200.0, HEIGHT_ROW)
      check (row.is_lit, row.is_chosen, row.is_grey) == (i == 3, i == 1, i == 2)

    # Program can have chosen grey one, which is lit then, and nothing is taken by it.
    shown = show(NAMES, chosen = 2, greys = @[false, false, true])
    shown.press(60, 42)
    let row = shown.rows[2]
    check row.is_lit and row.is_chosen and row.is_grey
    shown.key KeyControl.Enter
    check (shown.chosen, shown.changes, shown.list.is_open) == (2, 0, false)


  test "the field shows the entry that a key lit, and the program has it once the list shuts":
    var shown = show(NAMES, chosen = 1)
    shown.press(60, 42)
    let (x, y) = shown.rowPlace(4)
    shown.controls.takeMotion(x, y, shown.now)
    shown.rest
    check (shown.lit, shown.list.index_shown, shown.chosen) == (@[4], 1, 1)
    shown.key KeyControl.Up
    check (shown.lit, shown.list.index_shown, shown.chosen) == (@[3], 3, 1)
    shown.controls.takeMotion(x, y + 1, shown.now)
    shown.rest
    check (shown.lit, shown.list.index_shown, shown.chosen) == (@[4], 3, 1)
    shown.key KeyControl.Escape
    check (shown.list.index_shown, shown.chosen, shown.changes) == (3, 3, 1)


  test "a list asks its program for a name only as letters seek one":
    const count = 5040
    var
      controls: Controls
      lists: Lists
      (now, asked, chosen) = (0.0, 0, 0)
      list: List

    proc name(entry: int): string =
      ## Name object of program, and count that it was asked.
      inc asked
      "object " & $entry

    proc draw() =
      ## Lay list out.
      now += SECONDS_FRAME
      controls.begin(SIZE.height, now)
      list = lists.choose(controls, "list", FRAME, count, name, chosen)
      chosen = list.index
      discard lists.open(controls, SIZE, HEIGHT_ROW)
      controls.finish

    draw()
    controls.focus "list"
    draw()
    for key in [KeyControl.Down, KeyControl.F4, KeyControl.End, KeyControl.Up, KeyControl.Enter]:
      discard controls.takeKeyDown(key)
      draw()
    check (chosen, asked) == (count - 2, 0)
    for letter in "obj": discard controls.takeLetters($letter)
    draw()
    check chosen == count - 1 and asked == 3  # Each letter stops at first name that fits.


  test "an open list has the pointer over every control under it, and each press beside it":
    var shown = show(NAMES)
    shown.controls.takeMotion(BESIDE.x, BESIDE.y, shown.now)
    shown.rest
    check shown.beside.is_over
    shown.key KeyControl.Tab
    discard shown.controls.takeButtonDown(ButtonMouse.Left, 60, 42, shown.now)
    shown.draw
    check shown.list.press.is_held and shown.list.is_open
    discard shown.controls.takeButtonUp(ButtonMouse.Left, 60, 42, shown.now)
    shown.rest
    check not shown.list.press.is_held
    check shown.list.is_open and shown.list.press.is_ringed and not shown.beside.is_over
    for (x, y) in [BESIDE, (60.0, 42.0), (790.0, 600.0), (0.0, 0.0)]:
      shown.press(x, y)
      check not shown.list.is_open and shown.changes == 0
      check not shown.beside.is_held and shown.list.press.is_focused
      shown.press(60, 42)
    check shown.controls.takeTurn(BESIDE.x, BESIDE.y, -1, shown.now, {})  # So does wheel there.
    shown.rest
    check not shown.list.is_open
    shown.press(60, 42)
    let (x, y) = shown.rowPlace(0)
    shown.press(x, y)  # First entry stands over button of window.
    check not shown.under.is_focused and not shown.list.is_open
    shown.press(BESIDE.x, BESIDE.y)
    check shown.beside.is_focused


  test "an open list has each key, and a shut one leaves those that do nothing to it":
    var shown = show(NAMES)
    shown.controls.focus "list"
    shown.rest
    for (key, modifiers, is_taken) in [
      (KeyControl.Other, {}, false), (KeyControl.Backspace, {}, false),
      (KeyControl.Escape, {}, false), (KeyControl.C, {Modifier.Control}, false),
      (KeyControl.Enter, {Modifier.Control}, false), (KeyControl.C, {}, true),
      (KeyControl.C, {Modifier.Shift}, true), (KeyControl.Left, {}, true),
      (KeyControl.Left, {Modifier.Control}, false), (KeyControl.Letter, {Modifier.Alt}, false),
    ]:
      check (key, shown.controls.takeKeyDown(key, modifiers)) == (key, is_taken)
      discard shown.controls.takeKeyUp(key)
    shown.key KeyControl.F4
    for key in KeyControl:
      for modifiers in [{}, {Modifier.Control}, {Modifier.Alt}, {Modifier.Shift}]:
        if not shown.list.is_open: shown.key KeyControl.F4
        check shown.controls.takeKeyDown(key, modifiers)
        check shown.controls.takeKeyUp(key)
        shown.rest
        check shown.list.press.is_focused


  test "a letter is for the list that has the keyboard, and no caret blinks there":
    var shown = show(NAMES)
    check not shown.controls.isTyping and not shown.controls.takeLetters("b")
    shown.controls.focus "list"
    shown.rest
    check shown.controls.takeLetters("b")
    shown.rest
    check shown.chosen == 2
    check shown.controls.isTyping and shown.controls.secondsRest(shown.now).isNone
    check not shown.controls.isCaretDark
    shown.press(60, 42)
    check shown.controls.isTyping
    shown.controls.blur
    shown.rest
    check not shown.controls.isTyping and not shown.list.is_open


  test "the system shows letters under way beside the list, also where that moves while it is open":
    var shown = show(NAMES)
    shown.controls.focus "list"
    shown.rest
    check shown.controls.area == FRAME
    shown.key KeyControl.F4
    shown.frame.y += 100
    shown.rest
    check shown.list.is_open and shown.controls.area == shown.frame


  test "Space opens the list, unless it goes on with a word":
    var shown = show(@["a", "New", "New York", "York"])
    shown.controls.focus "list"
    shown.rest
    shown.write "new y"
    check shown.chosen == 2 and not shown.list.is_open
    shown.rest 1.1
    shown.write " "
    check shown.list.is_open
    shown.write "y"  # Space that opened it is no letter.
    check shown.lit == @[3]
    shown.rest 1.1
    shown.write "new"
    check shown.lit == @[1]
    shown.key(KeyControl.Space, {Modifier.Shift})
    shown.write "y"
    check shown.lit == @[2] and shown.list.is_open


  test "a blank that comes as text without its key is a letter, or opens the list":
    # Screen keyboard sends it so, and each layout that composes its letters can.
    var shown = show(@["a", "New", "New York", "York"])
    shown.controls.focus "list"
    shown.rest
    for letter in "new y":
      check shown.controls.takeLetters($letter)
      shown.draw
    check shown.chosen == 2 and not shown.list.is_open
    shown.rest 1.1
    check shown.controls.takeLetters(" ")
    shown.rest
    check shown.list.is_open
    for letter in "new y":
      check shown.controls.takeLetters($letter)
      shown.draw
    check shown.lit == @[2]
    shown.key KeyControl.Home
    shown.rest 1.1
    check shown.controls.takeLetters("new york")  # It can come whole, and begin with blank too.
    shown.draw
    check shown.lit == @[2]
    shown.rest 1.1
    check shown.controls.takeLetters(" york")
    shown.draw
    check shown.lit == @[2]

    # Blank with letter after it is no blank alone, so it opens nothing.
    shown.key KeyControl.Escape
    shown.rest 1.1
    check shown.controls.takeLetters(" y")
    shown.rest
    check not shown.list.is_open

    # Key that opened list leaves out its own text alone, also where that never came.
    for is_text_sent in [true, false]:
      shown.rest 1.1
      check shown.controls.takeKeyDown(KeyControl.Space)
      shown.draw
      if is_text_sent: check shown.controls.takeLetters(" ")
      else: check shown.controls.takeKeyDown(KeyControl.Home)
      for letter in "new y":
        check shown.controls.takeLetters($letter)
        shown.draw
      check (is_text_sent, shown.lit) == (is_text_sent, @[2])
      shown.key KeyControl.Escape


  test "the pointer that moves asks for a frame only where it comes to another entry":
    var shown = show(NAMES)
    shown.press(60, 42)
    let (x, y) = shown.rowPlace(2)
    for (y, is_asked, lit) in [
      (y, true, 2), (y + 1, false, 2), (y + HEIGHT_ROW, true, 3), (590.0, true, 3),
      (591.0, false, 3), (y + HEIGHT_ROW, true, 3),
    ]:
      shown.controls.takeMotion(x, y, shown.now)
      check (y, shown.controls.isMoving) == (y, is_asked)
      shown.rest
      check shown.lit == @[lit]
    # Entry that key left comes back as pointer moves over it, and not before.
    shown.key KeyControl.Up
    check shown.lit == @[2]
    shown.controls.takeMotion(x, y + HEIGHT_ROW + 1, shown.now)
    shown.rest
    check shown.lit == @[3]


  test "the frame that changes the choice asks for one more, since the program can have drawn it":
    var shown = show(NAMES)
    shown.controls.focus "list"
    shown.rest
    for (key, is_asked) in [
      (KeyControl.Down, true), (KeyControl.Home, true), (KeyControl.Up, false)
    ]:
      discard shown.controls.takeKeyDown(key)
      shown.draw
      check (key, shown.controls.isMoving) == (key, is_asked)
      shown.draw
      check not shown.controls.isMoving


  test "acts that come between two frames are done in their order":
    var shown = show(NAMES)
    shown.press(60, 42)
    let (x, y) = shown.rowPlace(3)
    discard shown.controls.takeKeyDown(KeyControl.Down)
    shown.controls.takeMotion(x, y, shown.now)
    shown.rest
    check shown.lit == @[3]
    shown.controls.takeMotion(x, y - HEIGHT_ROW, shown.now)
    discard shown.controls.takeKeyDown(KeyControl.Down)
    shown.rest
    check shown.lit == @[3]
    for rank in [4, 0, 2]: shown.controls.takeMotion(x, shown.rowPlace(rank)[1], shown.now)
    shown.rest
    check shown.lit == @[2]
    shown.key KeyControl.Down
    discard shown.controls.takeKeyDown(KeyControl.Down)
    discard shown.controls.takeKeyDown(KeyControl.Enter)
    check shown.controls.isAnswering  # So loop of program takes no later act before its frame.
    shown.rest
    check (shown.chosen, shown.changes, shown.list.is_open) == (4, 1, false)


  test "each act that opens a list or takes an entry waits for its frame before any later one":
    var shown = show(NAMES)
    discard shown.controls.takeButtonDown(ButtonMouse.Left, 60, 42, shown.now)
    check shown.controls.isAnswering
    shown.draw
    check not shown.controls.isAnswering
    discard shown.controls.takeButtonUp(ButtonMouse.Left, 60, 42, shown.now)
    shown.rest
    let (x, y) = shown.rowPlace(2)
    discard shown.controls.takeButtonDown(ButtonMouse.Left, x, y, shown.now)
    check not shown.controls.isAnswering
    discard shown.controls.takeButtonUp(ButtonMouse.Left, x, y, shown.now)
    check shown.controls.isAnswering
    shown.rest
    for (key, modifiers) in [
      (KeyControl.F4, {}), (KeyControl.Enter, {}), (KeyControl.Space, {}), (KeyControl.Escape, {}),
      (KeyControl.Up, {Modifier.Alt}), (KeyControl.Down, {Modifier.Alt}),
    ]:
      discard shown.controls.takeKeyDown(key, modifiers)
      check (key, shown.controls.isAnswering) == (key, true)
      shown.rest


  test "a key that is held opens the list once":
    # Enter shuts it by its next stroke, as on page, and no key opens it again until it lifts.
    for (key, is_open) in [
      (KeyControl.F4, true), (KeyControl.Space, true), (KeyControl.Enter, false)
    ]:
      checkpoint $key
      var shown = show(NAMES)
      shown.controls.focus "list"
      shown.rest
      check shown.controls.takeKeyDown(key)
      shown.rest
      check shown.list.is_open
      for _ in 1..4:
        check shown.controls.takeKeyDown(key, is_repeated = true)
        shown.rest
        check shown.list.is_open == is_open


  test "an error in the frame that answers an act has it done once":
    var shown = show(NAMES)
    shown.controls.focus "list"
    shown.rest
    for (key, chosen) in [(KeyControl.Down, 1), (KeyControl.F4, 1), (KeyControl.Down, 1)]:
      discard shown.controls.takeKeyDown(key)
      discard shown.controls.takeKeyUp(key)
      shown.is_failing = true
      expect ValueError: shown.draw
      shown.is_failing = false
      shown.rest
      check shown.chosen == chosen
    check shown.list.is_open and shown.lit == @[2]


  test "a list that loses the keyboard or turns grey shuts, and keeps what a key lit last":
    # Page takes it in each of these, though nobody pressed Enter.
    for way in ["blur", "focus", "other window", "grey"]:
      for is_by_key in [true, false]:
        checkpoint way & " " & $is_by_key
        var shown = show(NAMES)
        shown.press(60, 42)
        if is_by_key: (for _ in 1..2: shown.key KeyControl.Down)
        else: shown.controls.takeMotion(60, 54 + 2.5 * HEIGHT_ROW, shown.now)
        shown.rest
        check shown.lit == @[2]
        case way
        of "blur":
          shown.controls.blur
          shown.draw
          check shown.open.isNone  # Next frame shows it shut.
        of "focus": shown.controls.focus "beside"
        of "other window": shown.controls.setAway true
        else: shown.is_enabled = false
        shown.rest
        check not shown.list.is_open and shown.open.isNone
        check (shown.chosen, shown.changes) == (if is_by_key: (2, 1) else: (0, 0))
        shown.is_enabled = true
        shown.rest
        check not shown.list.is_open
        shown.press(BESIDE.x, BESIDE.y)
        check shown.beside.is_focused


  test "a list that leaves while it is open chooses nothing, and comes back shut":
    var shown = show(NAMES)
    shown.press(60, 42)
    shown.key KeyControl.Down
    shown.is_there = false
    shown.draw
    check shown.open.isNone
    shown.rest
    shown.is_there = true
    shown.rest
    check not shown.list.is_open and shown.chosen == 0


  test "an entry that somebody took is chosen, also where the keyboard goes before the next frame":
    for way in ["blur", "focus"]:
      checkpoint way
      var shown = show(NAMES)
      shown.press(60, 42)
      let (x, y) = shown.rowPlace(3)
      discard shown.controls.takeButtonDown(ButtonMouse.Left, x, y, shown.now)
      discard shown.controls.takeButtonUp(ButtonMouse.Left, x, y, shown.now)
      if way == "blur": shown.controls.blur else: shown.controls.focus "beside"
      shown.rest
      check (shown.chosen, shown.changes, shown.list.is_open) == (3, 1, false)


  test "no frame stays on the screen that shows a list which is shut already":
    for way in ["tap and blur", "Enter and blur", "unfold and focus", "unfold and no such control"]:
      checkpoint way
      var shown = show(NAMES)
      if way == "unfold and focus": shown.controls.focus "beside"
      if way == "Enter and blur": shown.controls.focus "list"
      shown.rest
      case way
      of "tap and blur":
        discard shown.controls.takeFingerDown(1, 60, 42, shown.now)
        discard shown.controls.takeFingerUp(1, 60, 42, shown.now)
        shown.controls.blur
      of "Enter and blur":
        discard shown.controls.takeKeyDown(KeyControl.Enter)
        shown.controls.blur
      of "unfold and focus":
        shown.controls.unfold "list"
        shown.controls.focus "beside"
      else:
        shown.controls.unfold "list"
        shown.controls.focus "none"
      # Draw as window that rests does, i.e. only while controls ask for it.
      shown.draw
      check shown.open.isNone  # Nor does it show for one frame.
      for _ in 1..FRAMES_MOST:
        if not shown.controls.isMoving: break
        shown.draw
      check shown.open.isNone and not shown.list.is_open and shown.chosen == 0


  test "a grey list answers nothing":
    var shown = show(NAMES)
    shown.is_enabled = false
    shown.rest
    shown.press(60, 42)
    check not shown.list.is_open and not shown.list.press.is_focused
    shown.controls.focus "list"
    shown.rest
    check not shown.controls.takeKeyDown(KeyControl.Down)
    shown.rest
    check shown.chosen == 0


  test "a list whose names change while it is open takes none of them that nobody lit":
    for is_by_key in [true, false]:
      for (count, key, chosen) in [
        (3, KeyControl.Enter, 1), (3, KeyControl.Escape, 1), (7, KeyControl.Enter, 1),
        (7, KeyControl.Escape, 1), (10, KeyControl.Enter, 7), (10, KeyControl.Escape, 7),
      ]:
        checkpoint $(is_by_key, count, key)
        var shown = show(MANY)
        shown.press(60, 42)
        if is_by_key: (for _ in 1..7: shown.key KeyControl.Down)
        else: shown.controls.takeMotion(60, 54 + 7.5 * HEIGHT_ROW, shown.now)
        shown.rest
        check shown.lit == @[7]
        shown.names.setLen count
        shown.chosen = 1
        shown.rest
        # Entry that went is lit no more, and chosen one is lit in its place.
        let is_set = is_by_key and count > 7
        check shown.lit == @[if count > 7: 7 else: 1]
        check shown.list.index_shown == (if is_set: 7 else: 1)
        shown.key key
        check shown.chosen == (if key == KeyControl.Enter or is_set: chosen else: 1)
        check not shown.list.is_open


  test "a list whose names are gone for one frame shows its chosen one again":
    var shown = show(NAMES, chosen = 4)
    shown.press(60, 42)
    shown.key KeyControl.Up
    shown.names.setLen 0
    shown.chosen = -1
    shown.draw
    check shown.list.index_shown == -1 and shown.rows == @[]
    (shown.names, shown.chosen) = (NAMES, 4)
    shown.draw
    check shown.list.index_shown == 4 and shown.list.is_open


  test "an empty list opens and shuts, and chooses nothing":
    var shown = show(@[], chosen = -1)
    shown.press(60, 42)
    check shown.list.is_open and shown.rows == @[]
    for key in [KeyControl.Down, KeyControl.End, KeyControl.PageUp, KeyControl.Enter]:
      shown.key key
    shown.write "a"
    check shown.chosen == -1 and not shown.list.is_open


  test "a list that is scrolled out of its part is opened by no key":
    var
      controls: Controls
      lists: Lists
      now, top = 0.0
      list: List
    proc draw() =
      ## Lay part out, whose list stands at its top.
      now += SECONDS_FRAME
      controls.begin(SIZE.height, now)
      controls.part("part", (0.0, 0.0, 300.0, 200.0), 900, top):
        list = lists.choose(controls, "list", (20.0, 30.0 - top, 200.0, 24.0), NAMES, 0)
      discard lists.open(controls, SIZE, HEIGHT_ROW)
      controls.finish
    draw()
    controls.focus "list"
    draw()
    for key in [KeyControl.F4, KeyControl.Space, KeyControl.Enter]:
      for (place, is_open) in [(500.0, false), (40.0, true)]:
        top = place
        draw()
        check controls.takeKeyDown(key)
        for _ in 1..3: draw()
        check (key, place, list.is_open) == (key, place, is_open)
      discard controls.takeKeyDown(KeyControl.Escape)
      draw()
    top = 500
    draw()
    check controls.takeLetters(" ")
    for _ in 1..3: draw()
    check not list.is_open


  test "a finger opens the list by a tap, takes an entry by another one, and drags it":
    var shown = show(MANY)

    template tap(x, y: float) =
      ## Put finger down there, and lift it.
      check shown.controls.takeFingerDown(1, x, y, shown.now)
      shown.draw
      check shown.controls.takeFingerUp(1, x, y, shown.now)
      shown.rest 0.3

    # Open list, drag it, and take entry where that stands by then.
    tap(60, 42)
    check shown.list.is_open and shown.list.press.is_focused
    discard shown.controls.takeFingerDown(1, 60, 400, shown.now)
    for i in 1..20:
      shown.draw
      discard shown.controls.takeFingerMotion(1, 60, 400 - 10 * float(i), shown.now)
    shown.rest 0.3
    discard shown.controls.takeFingerUp(1, 60, 200, shown.now)
    shown.rest
    check shown.list.is_open and shown.open.get.top > 150 and shown.changes == 0
    let row = shown.rows[5]
    tap(row.frame.middle[0], row.frame.middle[1])
    check (shown.chosen, shown.list.is_open) == (row.index, false)
    tap(60, 42)
    tap(BESIDE.x, BESIDE.y)
    check not shown.list.is_open and not shown.beside.is_focused

    # Finger close beside list shuts it too, though it covers part of entry.
    let chosen = shown.chosen
    for (x, y) in [(60.0, 53.0), (60.0, 42.0), (221.0, 100.0), (231.0, 100.0), (19.0, 100.0)]:
      tap(60, 42)
      check shown.list.is_open
      tap(x, y)
      check (x, y, shown.list.is_open, shown.chosen) == (x, y, false, chosen)


  test "lists of one name are told apart by their number, and letters of one are none of other":
    var
      controls: Controls
      lists: Lists
      now = 0.0
      chosen = [0, 0]
      open: Option[Open]
    let names = @["a", "ab", "b", "bc"]
    proc draw() =
      ## Lay both lists out.
      now += SECONDS_FRAME
      controls.begin(SIZE.height, now)
      for i in 0..1:
        let list = lists.choose(
          controls,
          "list",
          (20.0 + 300.0 * float(i), 30.0, 200.0, 24.0),
          names,
          chosen[i],
          index = i
        )
        chosen[i] = list.index
      open = lists.open(controls, SIZE, HEIGHT_ROW)
      controls.finish
    draw()
    for (i, letter) in [(0, "a"), (1, "b")]:
      controls.focus("list", i)
      draw()
      discard controls.takeLetters(letter)
      draw()
    check chosen == [1, 2]

    # Shut list that stands after open one changes nothing about that.
    controls.unfold("list", 0)
    for _ in 1..2: draw()
    check open.get.frame.x == 20
    discard controls.takeKeyDown(KeyControl.Enter)
    draw()
    check chosen == [1, 2] and open.isNone


  test "a list that the program cannot show stops it, and says why":
    var shown = show(NAMES)
    shown.press(60, 42)
    shown.chosen = 5
    expect AssertionDefect: shown.draw
    shown.chosen = -2
    expect AssertionDefect: shown.draw

    var
      controls: Controls
      lists: Lists
    proc draw(now: float, is_shown: bool, height_row = HEIGHT_ROW) =
      ## Lay list out, and show its entries or not.
      controls.begin(SIZE.height, now)
      discard lists.choose(controls, "list", FRAME, NAMES, 0)
      if is_shown: discard lists.open(controls, SIZE, height_row)
      controls.finish
    draw(1, is_shown = false)
    controls.focus "list"
    draw(2, is_shown = false)
    discard controls.takeKeyDown(KeyControl.F4)
    draw(3, is_shown = false)
    expect AssertionDefect: draw(4, is_shown = false)
    for height in [0.0, -1.0, NaN]:
      expect AssertionDefect: draw(5, is_shown = true, height)


  test "a bar over an open list is held and scrolls it, and the keyboard stays with the list":
    const frame_bar: FrameLaid = (210.0, 54.0, 10.0, 480.0)
    var
      controls: Controls
      lists: Lists
      now = 0.0
      chosen = 2
      list: List
      bar: Press
      presses = 0
      open: Option[Open]
      is_enabled = true

    proc draw() =
      ## Lay list out, with bar at its side that goes where pointer holds it.
      now += SECONDS_FRAME
      controls.begin(SIZE.height, now)
      list = lists.choose(controls, "list", FRAME, MANY, chosen)
      chosen = list.index
      open = lists.open(controls, SIZE, HEIGHT_ROW)
      if open.isSome:
        bar = controls.press("bar", frame_bar, KindControl.Name, is_enabled = is_enabled)
        presses += int(bar.is_pressed)
        if bar.is_held: lists.scrollTo(controls, 2 * (controls.place.get.y - frame_bar.y))
      controls.finish

    proc rest() =
      ## Draw until window stands still, which it has to, also while person holds bar past its end.
      for i in 1..FRAMES_MOST:
        draw()
        if not controls.isMoving: return
      doAssert false, "Window must come to rest."

    # Hold bar, and take pointer off it and past its end.
    rest()
    controls.focus "list"
    rest()
    discard controls.takeKeyDown(KeyControl.F4)
    rest()
    check controls.takeButtonDown(ButtonMouse.Left, 215, 54, now)
    for (x, y, top) in [
      (215.0, 104.0, 100.0), (60.0, 154.0, 200.0), (60.0, 600.0, 480.0), (60.0, 10.0, 0.0),
      (60.0, 300.0, 480.0),
    ]:
      controls.takeMotion(x, y, now)
      rest()
      check bar.is_held and list.is_open and list.press.is_focused
      check open.get.top == top and lists.rows(open.get).toSeq.filterIt(it.is_lit)
          .mapIt(it.index) == (if top > 72: newSeq[int]() else: @[2])
    check controls.takeButtonUp(ButtonMouse.Left, 60, 300, now)
    rest()
    check list.is_open and chosen == 2 and presses == 0 and not bar.is_held

    # Press that lifts on bar is press of it, and wheel over it scrolls list.
    discard controls.takeButtonDown(ButtonMouse.Left, 215, 60, now)
    discard controls.takeButtonUp(ButtonMouse.Left, 215, 60, now)
    rest()
    check presses == 1 and list.is_open
    lists.scrollTo(controls, 48)
    check controls.isMoving or open.get.top == 48
    draw()
    check controls.takeTurn(215, 60, -1, now, {})
    rest()
    check open.get.top == 48 + PIXELS_TURN and list.is_open

    # Right button presses no bar, and grey one is no less place over list.
    discard controls.takeButtonDown(ButtonMouse.Right, 215, 60, now)
    rest()
    check not bar.is_held
    discard controls.takeButtonUp(ButtonMouse.Right, 60, 66, now)  # It lifts over entry.
    rest()
    check presses == 1 and list.is_open and chosen == 2
    is_enabled = false
    rest()
    check controls.takeTurn(215, 60, 1, now, {})
    rest()
    check open.get.top == 48 and list.is_open
    discard controls.takeButtonDown(ButtonMouse.Left, 215, 60, now)
    discard controls.takeButtonUp(ButtonMouse.Left, 215, 60, now)
    rest()
    check presses == 1 and list.is_open
    is_enabled = true
    rest()

    # Finger taps it, and key goes to list still.
    discard controls.takeFingerDown(1, 215, 60, now)
    draw()
    discard controls.takeFingerUp(1, 215, 60, now)
    rest()
    check presses == 2 and list.is_open
    discard controls.takeKeyDown(KeyControl.Home)
    discard controls.takeKeyDown(KeyControl.Enter)
    rest()
    check chosen == 0 and not list.is_open


  test "a program opens a list and takes an entry of it, as a reader of the screen asks":
    var shown = show(NAMES, greys = @[false, false, true])
    shown.controls.unfold "list"
    check shown.controls.isMoving
    shown.rest
    check shown.list.is_open and shown.list.press.is_focused
    shown.controls.unfold "list"  # It stands open already.
    shown.rest
    check shown.list.is_open and shown.lit == @[0]
    shown.lists.scrollTo(shown.controls, 10)  # It shows whole, so it has no way to go.
    check not shown.controls.isMoving
    for entry in [2, 9, -1]:  # One is grey, and two are none, so list waits for other one.
      check shown.controls.takeEntry(entry)
      shown.rest
      check (entry, shown.chosen, shown.list.is_open) == (entry, 0, true)
    check shown.controls.takeEntry(3)
    shown.rest
    check (shown.chosen, shown.changes, shown.list.is_open) == (3, 1, false)

    # Reader can ask for both in one round, and learns where no list is there for it.
    check not shown.controls.takeEntry(1)
    shown.controls.unfold "list"
    check shown.controls.takeEntry(1)
    shown.rest
    check (shown.chosen, shown.changes, shown.list.is_open) == (1, 2, false)
    shown.is_enabled = false
    shown.controls.unfold "list"
    shown.rest
    check shown.chosen == 1 and not shown.list.is_open


  test "a program that opens a list by a key may hand that key on":
    # Loop of window takes event after program acted on it, and stops where press waits for answer.
    var shown = show(NAMES)
    shown.controls.unfold "list"
    check not shown.controls.isAnswering
    discard shown.controls.takeKeyDown(KeyControl.Other)
    shown.rest
    check shown.list.is_open
    check shown.controls.takeEntry(2) and not shown.controls.isAnswering


  test "a press alone may stand over a list, whether that is open or not":
    for is_open in [false, true]:
      for control in ["slide", "list", "sheet", "press"]:
        checkpoint $(is_open, control)
        var
          controls: Controls
          lists: Lists
          value = 0.0
        for i in 1..2:
          controls.begin(SIZE.height, float(i))
          discard lists.choose(controls, "list", FRAME, NAMES, 0)
          if is_open and i == 1: controls.unfold "list"
          check lists.open(controls, SIZE, HEIGHT_ROW).isSome == (is_open and i == 2)
          if i == 1: controls.finish

        proc declare() =
          ## Declare control after list.
          case control
          of "slide": value = controls.slide("slider", FRAME_BESIDE, value, 0, 1).value
          of "list": discard lists.choose(controls, "other", FRAME_BESIDE, NAMES, 0)
          of "sheet": controls.beginSheet("sheet", FRAME_BESIDE)
          else: discard controls.press("bar", FRAME_BESIDE)

        if control == "press": declare()
        else:
          expect AssertionDefect: declare()
