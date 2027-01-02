## Hold fields of numbers of window to those of page, and what program learns of each number.
##   `numbers_page.nim` gives acts and what each one left on page; same acts are played here.
##     Page there has number fields of `pga_visualiser`, which browser alone lacks half of.
##   Fields of text hold what both kinds share, in `suite_fields.nim`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, math, options, os, sequtils, strutils, unittest]

import ../../src/glazier/[acts, controls, fields, glyphs, lines, sdl3, typing, windows]

import ./[hands, keys]

when defined(linux):
  import ./numbers_page  # Marks for other windows are those of Linux.


privateAccess(Field)
privateAccess(Fields)  # Marks of field are for no program, and page tells of them.
privateAccess(typeof(Fields().kept[0]))

const  #  Fix window of suite, its fields, and how much of page is played.
  SIZE: Extent = (600, 400)
  TITLE = "Fields of numbers of glazier"
  NAMES = ["f", "g"]
  FRAMES: array[2, FrameLaid] = [(20.0, 20.0, 200.0, 28.0), (20.0, 80.0, 80.0, 28.0)]
  FRAME_BUTTON: FrameLaid = (20.0, 140.0, 200.0, 28.0)
  STYLE = Style(size: 16)
  INSET = 8.0
  STEPS = [0.1, 25.0]
  NUMBERS = [1.5, 1234567.891]
  BOUNDS = (-500.0, 2e6)  ## Hold second number in these, as its program on page did.
  SECONDS_FRAME = 1.0 / 60.0
  SECONDS_APART = 0.52  ## Leave so long before press, so it never pairs with one before it.
  FRAMES_MOST = 60  ## Stop test where controls never stand still.
  ROUNDS_MOST = 100  ## Give up after so many rounds of waiting for system.
  MILLISECONDS_ROUND = 20
  COUNT_ACTS_LEAST = 500  ## Expect so many acts of page.
  SHARE_APART = 1e-12  ## Take numbers of two machines for one where they part by less.
  NANOSECONDS = 1e9

let  #  Read what command and folder of program give.
  SCALE = parseFloat(getEnv("GLAZIER_SCALE", "1"))
    ## Hold scale of screen, which command gives; see `tools/window.nim`.
  FILE = readFile(getAppDir() / "fonts" / "NotoSans-Regular.ttf")
    ## Hold font face that page drew with.

var FACES: array[1, FontFace]
  ## Hold it read, for each test; global and filled once, since reading takes time.

type Page = object  ## Define window of two fields and button, and what its last frame said.
  controls: Controls
  fields: Fields
  numbers: array[2, float]
  told: array[2, Field]
  now: float
  ends, changes: string  ## Name fields that told of end, or of change, since act began.
  is_enabled, is_standing, is_single, is_waiting: bool
    ## Tell whether first field is enabled and stands, whether program keeps its number in single
    ##     precision, and whether it takes typed one only as edits end.
  unit: string  ## Hold word that program writes after each number.
  fails: int  ## Count times that program fails yet to write number.

func initPage(): Page = Page(numbers: NUMBERS, is_enabled: true, is_standing: true)
  ## Open page as recording did.


func toFour(number: float): string =
  ## Write number in four figures, as program of page did: half goes up, and no zero ends it.
  if number == 0: return "0"
  if number.isNaN: return "nan"
  let
    parts = formatFloat(abs(number), ffScientific, 30).split('e')
    half = int(parts[0][5] >= '5')
  var
    power = parseInt(parts[1])
    digits = $(parseInt(parts[0][0..0] & parts[0][2..4]) + half)
  if digits.len > 4: inc power  # Rounding carried.
  digits = digits[0..3]
  if power in -4..3:
    digits = if power < 0: "0." & '0'.repeat(-power - 1) & digits
      else: digits[0..power] & "." & digits[power+1..^1]
  else: digits.insert ".", 1
  digits = digits.strip(leading = false, chars = {'0'}).strip(leading = false, chars = {'.'})
  if power notin -4..3:
    digits.add "e" & (if power < 0: "-" else: "+") & align($abs(power), 2, '0')
  (if number < 0: "-" else: "") & digits


proc lay(page: var Page) =
  ## Declare both fields and button in frame that is open.
  let (unit, fails) = (page.unit, addr page.fails)

  proc write(number: float): string =
    ## Write number as program does, unless it fails.
    if fails[] > 0:
      dec fails[]
      raise newException(ValueError, "No text stands for number.")
    number.toFour & unit

  for i, name in NAMES:
    page.told[i] = Field()
    if i == 0 and not page.is_standing: continue
    var number = page.numbers[i]
    page.told[i] = page.fields.number(
      page.controls, name, FRAMES[i], FACES, STYLE, number, write, step = STEPS[i],
      inset = INSET, is_enabled = i == 1 or page.is_enabled
    )
    if i == 1 or not page.is_waiting: page.numbers[i] = number
    elif page.told[i].is_dragged or page.told[i].is_ended:
      page.numbers[i] = page.told[i].number * (1 + SHARE_APART / 4)
    if page.told[i].is_ended: page.ends.add name
    if page.told[i].is_changed: page.changes.add name
    if i == 1: page.numbers[i] = clamp(page.numbers[i], BOUNDS[0], BOUNDS[1])
    elif page.is_single: page.numbers[i] = float(float32(page.numbers[i]))
  discard page.controls.press("button", FRAME_BUTTON)


proc frame(page: var Page) =
  ## Lay page out once, without window, on screen of scale 1 as recording had it.
  page.now += SECONDS_FRAME
  page.controls.begin(float(SIZE.height), page.now)
  page.lay
  page.controls.finish


proc rest(page: var Page) =
  ## Draw until controls stand still.
  page.frame
  var count = 0
  while page.controls.isMoving:
    page.frame
    inc count
    doAssert count < FRAMES_MOST, "Controls must come to rest."


template give(page: var Page, act: untyped) =
  ## Draw frame where earlier act has to be answered first, as loop of window does, then act.
  if page.controls.isAnswering: page.frame
  discard act


func focused(page: Page): int =
  ## Find field that has keyboard, or -1.
  page.told.mapIt(it.press.is_focused).find(true)

func typed(page: Page, field: int): Typed = page.fields.kept[page.told[field].rank].caret.typed
  ## Read text of field, with its marks.


func text(page: Page, field: int): string =
  ## Read text that field shows.
  let typed = page.typed(field)
  typed.text.toOpenArray(0, typed.len - 1).substr


proc strike(page: var Page, name: string) =
  ## Press key and let it go, with those that change it before its name.
  let (key, modifiers) = name.toKeys
  page.give page.controls.takeKeyDown(key, modifiers)
  page.give page.controls.takeKeyUp(key)


proc write(page: var Page, text: string) =
  ## Enter text, letter by letter.
  for letter in text:
    page.give page.controls.takeKeyDown(KeyControl.Letter)
    page.give page.controls.takeLetters($letter)
    page.give page.controls.takeKeyUp(KeyControl.Letter)


proc press(
  page: var Page;
  x, y: float;
  count = 1;
  button = ButtonMouse.Left;
  modifiers: set[Modifier] = {};
  moves = ""
) =
  ## Press button so many times, and do each of `moves` before it lifts: go to place, or strike key.
  page.now += SECONDS_APART
  for i in 1..count:
    page.give page.controls.takeButtonDown(button, x, y, page.now, modifiers)
    if i < count: page.give page.controls.takeButtonUp(button, x, y, page.now)
  var place = (x, y)
  for move in moves.split(','):
    if ':' in move:
      place = (parseFloat(move.split(':')[0]), parseFloat(move.split(':')[1]))
      page.give page.controls.takeMotion(place[0], place[1], page.now)
    elif move.len == 1: page.write move
    elif move.len > 1: page.strike move
    page.frame
  page.give page.controls.takeButtonUp(button, place[0], place[1], page.now)


proc turn(page: var Page; x, y: float; turns: openArray[float]; modifiers: set[Modifier] = {}) =
  ## Turn wheel over place by so many pixels for each turn, toward person where that is over 0.
  page.now += SECONDS_APART
  for pixels in turns:
    page.give page.controls.takeTurn(x, y, -pixels / 120, page.now, modifiers)
    page.frame


proc act(page: var Page, act: string) =
  ## Do one act of recording, then draw until page stands still.
  let
    words = act.split(' ')
    has_places = words[0] in ["press", "drag", "extend", "right", "middle", "wheel", "give"]
    numbers = words[1..^1].mapIt(
      if has_places and ':' notin it and it notin NAMES: it.parseFloat else: 0.0
    )
  (page.ends, page.changes) = ("", "")
  case words[0]
  of "press": page.press(numbers[0], numbers[1], int(numbers[2]))
  of "drag": page.press(numbers[0], numbers[1], int(numbers[2]), moves = words[4])
  of "extend": page.press(numbers[0], numbers[1], modifiers = {Modifier.Shift})
  of "right": page.press(numbers[0], numbers[1], button = ButtonMouse.Right)
  of "middle": page.press(numbers[0], numbers[1], button = ButtonMouse.Middle)
  of "wheel": page.turn(numbers[0], numbers[1], numbers[2..^1])
  of "type": page.write act[5..^1]
  of "clip":
    setClipboardText(cstring(act[5..^1]))
    page.strike "Control+v"
  of "key": page.strike words[1]
  of "give": page.numbers[NAMES.find(words[1])] = numbers[1]
  of "focus", "select": page.controls.focus(words[1], is_marking = words[0] == "select")
  of "blur": page.controls.blur
  else: doAssert false, "Act must be known; got `" & act & "`."
  page.rest


proc state(page: Page): string =
  ## Say what last frame showed, as recording writes it.
  let
    on = page.focused
    marks = if on < 0: "-" else: $page.typed(on).start & "," & $page.typed(on).caret
  [
    (if on < 0: "-" else: NAMES[on]), page.text(0), page.text(1), marks,
    $int(round(page.told[0].frame.x - page.told[0].x)),
    $int(round(page.told[1].frame.x - page.told[1].x))
  ].join(" | ")

func isSame(a, b: float): bool = abs(a - b) <= SHARE_APART * max(abs(a), abs(b))
  ## Tell whether two numbers are one but for rounding.



suite "Internal: Fields of Numbers":
  FACES[0].read cast[seq[uint8]](FILE)


  test "each act leaves both fields as it left them on the page of Chromium":
    when not defined(linux): skip()  # Words and clipboard of what was marked are those of Linux.
    else:
      restPointer()
      let window = openWindow(TITLE, SIZE)  # Clipboard of system needs one.
      check window.isSome
      var
        page: Page
        count = 0
      for line in ACTS_NUMBERS.splitLines:
        if line.len == 0: continue
        if line == "#":
          page = initPage()
          setClipboardText("42")
          setMarkedText("7.5")
          page.rest
          continue
        let
          (act, left) = (line.split(" => ")[0], line.split(" => ")[1].split(" | "))
          before = page.numbers
        page.act act
        inc count
        checkpoint act & " | " & page.state
        check page.state == left[0..5].join(" | ")
        for i in 0..1:
          check page.numbers[i].isSame(left[6+i].parseFloat)
          # Program learns of each change of person, and of no change of its own.
          if not act.startsWith("give"):
            check page.numbers[i].isSame(before[i]) or NAMES[i] in page.changes
      check count >= COUNT_ACTS_LEAST


  test "a drag moves the number that shows, by one step for ten pixels":
    # Each row holds places that pointer goes to from 60, and number after.
    for (moves, number) in [
      ("65:34", 1.5), ("54:34", 1.44), ("66:34", 1.56), ("65:34,66:34", 1.51),
      ("65:34,54:34", 1.39), ("70:34", 1.6), ("70:34,60:34", 1.5), ("160:34", 2.5), ("-40:34", 0.5),
      ("60:300", 1.5), ("60:300,80:300", 1.7), ("70:34,71:34,72:34,73:34", 1.63),
      ("90:34,90:90,90:34", 1.8),
    ]:
      var page = initPage()
      page.rest
      page.act "drag 60 34 1 " & moves
      check (moves, page.numbers[0].toFour) == (moves, number.toFour)
      check page.numbers[0] == page.text(0).parseFloat or page.numbers[0] == 1.5
      # Press that moved nothing opened field, wherever it lifted.
      let is_opened = moves in ["65:34", "60:300"]
      check (page.focused == 0) == is_opened
      check page.ends == (if number == 1.5: "" else: "f")
      check (page.changes.len > 0) == (not is_opened)
      if is_opened: check page.typed(0).start == 0 and page.typed(0).caret == page.typed(0).len


  test "moves that come between two frames add up":
    var page = initPage()
    page.rest
    discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    for x in 61..100: discard page.controls.takeMotion(float(x), 34, page.now)
    page.frame
    # Field counts from last place before drag began.
    check page.numbers[0].toFour == "1.85" and page.changes == "f" and page.ends == ""
    for x in countdown(99, 80): discard page.controls.takeMotion(float(x), 34, page.now)
    discard page.controls.takeButtonUp(ButtonMouse.Left, 80, 34, page.now)
    page.frame
    check page.numbers[0].toFour == "1.65" and page.changes == "ff" and page.ends == "f"


  test "a drag back to its start gives back the number with all its figures, and its text":
    var page = initPage()
    page.numbers[0] = 100 / 3
    page.rest
    check page.text(0) == "33.33"
    page.act "drag 60 34 1 160:34,140:34,60:34"
    check page.numbers[0] == 100 / 3 and page.text(0) == "33.33"
    check page.changes.len == 3 and page.ends == ""
    # Text that person typed comes back too, whose figures program does not write.
    page.act "press 50 34 1"
    page.act "type 33.3456"
    page.act "press 400 300 1"
    page.act "drag 60 34 1 160:34"
    check page.text(0) == "34.35" and page.ends == "f"
    page.act "give f 33.3456"
    page.act "drag 60 34 1 160:34,60:34"
    check page.numbers[0] == 33.3456 and page.text(0) == "33.35"


  test "the pointer shows a beam over a field, and two arrows while a drag moves its number":
    var page = initPage()
    page.rest
    for (x, y, shape) in [
      (60.0, 34.0, PointerShape.Beam), (60.0, 94.0, PointerShape.Beam),
      (60.0, 150.0, PointerShape.Arrow), (400.0, 300.0, PointerShape.Arrow),
    ]:
      page.controls.takeMotion(x, y, page.now)
      check (x, y, page.controls.shape) == (x, y, shape)

    # Press alone changes nothing. Once pointer went far enough, arrows show wherever it goes.
    page.controls.takeMotion(60, 34, page.now)
    discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    for (x, y, shape) in [
      (62.0, 34.0, PointerShape.Beam), (70.0, 34.0, PointerShape.Across),
      (400.0, 300.0, PointerShape.Across), (60.0, 150.0, PointerShape.Across),
    ]:
      page.controls.takeMotion(x, y, page.now)
      page.frame
      check (x, y, page.controls.shape) == (x, y, shape)
    discard page.controls.takeButtonUp(ButtonMouse.Left, 60, 150, page.now)
    check page.controls.shape == PointerShape.Arrow
    page.is_enabled = false
    page.rest
    page.controls.takeMotion(60, 34, page.now)
    check page.controls.shape == PointerShape.Arrow


  test "a drag goes on from the bound where the program held its number":
    var page = initPage()
    page.numbers[1] = 1.99e6
    page.rest
    page.press(60, 94, moves = "99960:94")  # It goes 9,990 steps of 25.
    page.rest
    check page.numbers[1] == 2e6 and page.text(1) == "2e+06" and page.ends == "g"
    page.ends = ""
    page.act "drag 60 94 1 99960:94,98960:94"
    check page.numbers[1] == 1.998e6 and page.ends == "g"  # No way of it was lost past bound.


  test "a drag carries figures that its field does not show":
    var page = initPage()
    page.numbers[1] = 1e6
    page.rest
    let places = toSeq(1..100).mapIt($(60 + it) & ":94").join(",")
    page.act "drag 60 94 1 " & places
    # 95 moves of 2.5 each, of which none shows in four figures by itself.
    check page.numbers[1] == 1e6 and page.changes == "" and page.ends == ""
    page.act "drag 60 94 1 6060:94"
    check page.numbers[1] == 1.015e6
    # Program that keeps single precision loses none of them either.
    page = initPage()
    page.is_single = true
    page.rest
    for _ in 1..3: page.act "drag 60 34 1 " & toSeq(1..200).mapIt($(60 + it) & ":34").join(",")
    check page.text(0) == "7.35"


  test "a drag takes the keyboard from each other control and gives its field none":
    for (acts, focused) in [
      (@["key Tab"], 1), (@["key Shift+Tab"], -1), (@["type 7"], -1), (@["press 60 34 1"], 0)
    ]:
      var page = initPage()
      page.rest
      page.act "press 60 94 1"
      page.act "type 5"
      check page.controls.isTyping
      page.act "drag 60 34 1 80:34"
      check page.focused == -1 and not page.controls.isTyping
      check page.numbers == [1.7, 5.0] and page.text(1) == "5" and page.ends == "gf"
      for act in acts: page.act act
      check (acts, page.focused) == (acts, focused)
      check page.numbers == [1.7, 5.0]


  test "a drag ends as another button goes down, and as its field leaves, greys or is opened":
    for act in ["right", "grey", "focus", "again"]:
      var page = initPage()
      page.rest
      discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
      discard page.controls.takeMotion(80, 34, page.now)
      page.frame
      check page.numbers[0].toFour == "1.7" and page.told[0].press.is_held and page.ends == ""
      case act
      of "right": discard page.controls.takeButtonDown(ButtonMouse.Right, 80, 34, page.now)
      of "grey": page.is_enabled = false
      of "focus": page.controls.focus("f")
      else: discard page.controls.takeButtonDown(ButtonMouse.Left, 80, 34, page.now)
      page.rest
      check (act, page.ends) == (act, "f")
      discard page.controls.takeMotion(200, 34, page.now)
      page.rest
      check (act, page.numbers[0].toFour) == (act, if act == "again": "2.9" else: "1.7")
    # Number that was typed and not ended leaves so too, unless it says what stood.
    for (typed, is_cut) in [("7", true), ("1.5", false), ("x", false), ("", false)]:
      var page = initPage()
      page.rest
      page.act "press 60 34 1"
      page.act "type " & typed
      page.is_standing = false
      page.frame
      check (typed, page.fields.isEditCut(page.controls)) == (typed, is_cut)
    # Field that left tells of its end through `isEditCut`, and only where number changed.
    for (to, is_cut) in [(80.0, true), (62.0, false)]:
      var page = initPage()
      page.rest
      discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
      discard page.controls.takeMotion(to, 34, page.now)
      page.frame
      check not page.fields.isEditCut(page.controls)
      page.is_standing = false
      page.frame
      check page.fields.isEditCut(page.controls) == is_cut
      discard page.controls.takeMotion(90, 34, page.now)
      discard page.controls.takeButtonUp(ButtonMouse.Left, 90, 34, page.now)
      page.is_standing = true
      page.rest
      check page.numbers[0].toFour == (if is_cut: "1.7" else: "1.5") and page.focused == -1


  test "the program has each number that is typed, and its field shows what it made of that last":
    for act in ["key Enter", "press 400 300 1", "key Tab"]:
      var page = initPage()
      page.rest
      page.act "press 60 94 1"
      for (letter, number) in [("9", 9.0), ("9", 99.0), ("9", 999.0), ("e", NUMBERS[1]),
          ("4", 2e6)]:
        page.act "type " & letter
        check (letter, page.numbers[1]) == (letter, number)
        check page.ends == ""
      check page.text(1) == "999e4"  # Its program holds less by now.
      page.act act
      check (act, page.text(1), page.ends) == (act, "2e+06", "g")
      if act == "key Enter": check page.typed(1).start == 5 and page.typed(1).caret == 5
      page.act act
      check page.ends == ""


  test "the program holds the number that a field shows once its edits end, whoever set it last":
    # Program sets 8 while person is in field. They then leave text that field had, or another one.
    for (acts, number) in [
      (@["key End", "key Backspace", "type 5"], 1.5), (@["type 5", "key Control+z"], 1.5),
      (@["type 5", "key Escape"], 1.5), (@["type 9"], 9.0), (@["key Backspace"], 8.0),
      (@["type x"], 8.0), (@["type 5", "key Backspace"], 1.5),
    ]:
      for last in ["key Enter", "press 400 300 1"]:
        var page = initPage()
        page.rest
        page.act "press 60 34 1"
        page.act "give f 8"
        check page.text(0) == "1.5"
        for act in acts: page.act act
        if page.focused == 0: page.act last
        check (acts, last, page.numbers[0], page.text(0)) == (acts, last, number, number.toFour)
    # Letters that all come between two frames count too, though they leave text as it was.
    var page = initPage()
    page.rest
    page.act "press 60 34 1"
    page.act "give f 8"
    for letter in "1.5": discard page.controls.takeLetters($letter)
    page.frame
    check page.numbers[0] == 1.5


  test "a field tells its number as it is typed, and never again to what stands there at the end":
    # Press on scene picks other object, whose number stands under same name from then on.
    var page = initPage()
    page.rest
    page.act "press 60 34 1"
    page.act "type 5"
    check page.numbers[0] == 5
    page.changes = ""
    discard page.controls.takeButtonDown(ButtonMouse.Left, 400, 300, page.now)
    page.numbers[0] = 77
    page.rest
    check page.numbers[0] == 77 and page.text(0) == "77" and page.changes == ""


  test "a program that waits for the end of typing gets the number then, and a drag at once":
    # Camera gives its number anew in each frame, and derives it again, so its last bits differ.
    var page = initPage()
    page.is_waiting = true
    page.rest
    page.act "press 60 34 1"
    for (letter, number) in [("1", 1.0), ("2", 12.0), ("0", 120.0), (".", 120.0), ("0", 120.0)]:
      page.act "type " & letter
      check page.told[0].number == number and not page.told[0].is_dragged
      check page.numbers[0] == 1.5  # It follows no letter, and text stays all same.
    check page.text(0) == "120.0"
    page.frame
    discard page.controls.takeButtonDown(ButtonMouse.Left, 400, 300, page.now)
    page.frame
    check page.told[0].is_ended and page.told[0].number == 120
    check page.numbers[0].isSame(120) and page.numbers[0] != 120
    for _ in 1..3:
      check page.text(0) == "120.0"  # Text shows no older number in between.
      page.frame
    # Enter, arrow and wheel end at once.
    for (act, number) in [
      ("key Enter", 7.0), ("key ArrowUp", 7.1), ("wheel 60 34 100", 7.0), ("press 400 300 1", 8.0)
    ]:
      if act == "key Enter":
        page.act "press 60 34 1"
        page.act "type 7"
      elif act.startsWith("press"):
        page.act "key Control+a"
        page.act "type 8"
      page.act act
      check (act, page.numbers[0].isSame(number), page.text(0).parseFloat) == (act, true, number)
    # Each move of drag counts.
    discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    for (x, number) in [(70.0, 8.1), (80.0, 8.2), (80.0, 8.2)]:
      let before = page.numbers[0]
      discard page.controls.takeMotion(x, 34, page.now)
      page.frame
      check (x, page.told[0].is_dragged) == (x, not before.isSame(number))
      check page.numbers[0].isSame(number)
    discard page.controls.takeButtonUp(ButtonMouse.Left, 80, 34, page.now)
    page.frame
    check page.told[0].is_ended and not page.told[0].is_dragged and page.told[0].number == 8.2
    # Move that text hides changes none.
    page.act "give f 1234"
    discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    for (x, is_dragged) in [(70.0, false), (90.0, false), (110.0, true)]:
      discard page.controls.takeMotion(x, 34, page.now)
      page.frame
      check (x, page.told[0].is_dragged) == (x, is_dragged)
    # Number that nobody changed is given to nobody.
    page = initPage()
    (page.is_waiting, page.numbers[0]) = (true, 1 / 3)
    page.rest
    for act in ["press 60 34 1", "key End", "key Enter", "press 400 300 1"]:
      page.act act
      check (act, page.numbers[0], page.ends, page.changes) == (act, 1 / 3, "", "")


  test "a bound of the program waits for the end of what is typed right after a step":
    var page = initPage()
    page.numbers[1] = 100
    page.rest
    page.act "press 60 94 1"
    discard page.controls.takeKeyDown(KeyControl.Down)
    page.frame
    check page.numbers[1] == 75
    discard page.controls.takeKeyDown(KeyControl.Up)
    discard page.controls.takeKeyDown(KeyControl.A, {Modifier.Control})
    for letter in "-9000": discard page.controls.takeLetters($letter)
    for _ in 1..3: page.frame
    check page.text(1) == "-9000" and page.numbers[1] == BOUNDS[0]
    page.act "key Enter"
    check page.text(1) == "-500"


  test "a number of the program that reads alike leaves the caret where it is, and undo too":
    var page = initPage()
    page.rest
    page.act "press 60 34 1"
    page.act "type 1235"
    page.act "key ArrowLeft"
    page.controls.focus("f")
    discard page.controls.takeKeyDown(KeyControl.Enter)
    page.frame
    page.numbers[0] = 1234.9  # Program holds other number, which it writes so too.
    page.rest
    check page.text(0) == "1235" and page.typed(0).start == 3 and page.typed(0).caret == 3
    page.act "key Control+z"
    check page.text(0) == "1.5" and page.numbers[0] == 1.5


  test "acts that come between two frames end as one, and as none where they led nowhere":
    for (keys, is_ended, number) in [
      (@[KeyControl.Up], true, 1.6), (@[KeyControl.Up, KeyControl.Down], false, 1.5),
      (@[KeyControl.Up, KeyControl.Up, KeyControl.Down], true, 1.6),
      (@[KeyControl.Up, KeyControl.Enter], true, 1.6),
      (@[KeyControl.Up, KeyControl.Tab], true, 1.6),
      (@[KeyControl.Up, KeyControl.Down, KeyControl.Tab], false, 1.5),
    ]:
      var page = initPage()
      page.rest
      page.act "press 60 34 1"
      (page.ends, page.changes) = ("", "")
      for key in keys: discard page.controls.takeKeyDown(key)
      page.frame
      check (keys, page.ends, page.numbers[0]) == (keys, if is_ended: "f" else: "", number)
      check (keys, page.changes) == (keys, if number == 1.5: "" else: "f")
    # Drag is over with its frame, so next act finds program knowing of it.
    var page = initPage()
    page.rest
    discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    discard page.controls.takeMotion(80, 34, page.now)
    check not page.controls.isAnswering
    discard page.controls.takeButtonUp(ButtonMouse.Left, 80, 34, page.now)
    check page.controls.isAnswering


  test "a field that somebody entered, changed and left between two frames tells of that":
    var page = initPage()
    page.rest
    discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    discard page.controls.takeButtonUp(ButtonMouse.Left, 60, 34, page.now)
    discard page.controls.takeLetters("7")
    discard page.controls.takeKeyDown(KeyControl.Tab)
    page.frame
    check page.numbers[0] == 7 and page.changes == "f" and page.ends == "f"
    # Nothing of it is left to come back later.
    page.numbers[0] = 8
    page.rest
    page.act "press 60 34 1"
    page.act "key Backspace"
    page.act "key Enter"
    check page.numbers[0] == 8 and page.text(0) == "8" and page.ends == ""


  test "Enter tells of itself each time, and of an end where the number is another one":
    var page = initPage()
    page.rest
    page.act "press 60 34 1"
    for (typed, is_ended) in [("", false), ("7", true), ("", false), ("x", false)]:
      for letter in typed: discard page.controls.takeLetters($letter)
      discard page.controls.takeKeyDown(KeyControl.Enter)
      page.frame
      check (typed, page.told[0].is_entered, page.told[0].is_ended) == (typed, true, is_ended)
      page.frame
      check not page.told[0].is_entered and not page.told[0].is_ended


  test "Control with the arrow to the right leaves marks that end where the number does":
    # Chromium 159 did so on 2027-01-01, though in field of text marks go then.
    for (keys, start, caret) in [
      (@["Control+a", "Control+ArrowRight"], 0, 5), (@["Control+a", "ArrowRight"], 5, 5),
      (@["Control+a", "Control+Shift+ArrowRight"], 0, 5),
      (@["Home", "Shift+ArrowRight", "Control+ArrowRight"], 5, 5),
    ]:
      var page = initPage()
      page.numbers[0] = -1.25
      page.rest
      page.act "press 60 34 1"
      for key in keys: page.act "key " & key
      check (keys, page.typed(0).start, page.typed(0).caret) == (keys, start, caret)


  test "text that says no number leaves the one that stood, which shows again at the end":
    for (acts, text) in [
      (@["key Backspace"], "33.33"), (@["type -"], "33.33"), (@["type 5", "type e"], "33.33"),
      (@["key End", "type e"], "33.33"), (@["type 7", "key Backspace"], "33.33"),
    ]:
      for act in ["key Enter", "press 400 300 1", "key Escape"]:
        var page = initPage()
        page.numbers[0] = 100 / 3
        page.rest
        page.act "press 60 34 1"
        for earlier in acts: page.act earlier
        check (acts, page.numbers[0]) == (acts, 100 / 3)
        page.act act
        check (acts, act, page.text(0), page.ends) == (acts, act, text, "")
        check page.numbers[0] == 100 / 3
        check (page.focused == 0) == (act == "key Enter")


  test "Escape gives back number and text that field had, and leaves it":
    var page = initPage()
    page.numbers[0] = 100 / 3
    page.rest
    page.act "press 60 34 1"
    page.act "type 7"
    check page.numbers[0] == 7
    page.act "key Escape"
    check page.numbers[0] == 100 / 3 and page.text(0) == "33.33" and page.focused == -1
    check page.changes == "f" and page.ends == ""
    # Step is done as it comes, so Escape after it gives back number that it left.
    page.act "press 60 34 1"
    page.act "key ArrowUp"
    page.act "type 5"
    page.act "key Escape"
    check page.numbers[0] == 33.4 and page.text(0) == "33.4"


  test "each step is an act of its own, which ends at once":
    var page = initPage()
    page.rest
    page.act "press 60 34 1"
    for (act, number) in [
      ("key ArrowUp", 1.6), ("key Shift+ArrowUp", 1.7), ("key Control+ArrowDown", 1.6),
      ("key Alt+ArrowUp", 1.7), ("wheel 60 34 100", 1.6), ("wheel 60 34 -100 -30", 1.8),
      ("wheel 60 34 -500", 1.9),
    ]:
      page.act act
      check (act, page.numbers[0], page.ends[0..0]) == (act, number, "f")
      check page.typed(0).start == page.text(0).len and page.typed(0).caret == page.text(0).len
    for act in ["key Alt+ArrowDown", "wheel 60 34 0"]:
      page.act act
      check (act, page.numbers[0], page.ends) == (act, 1.9, "")
    # Undo takes back one step for each time.
    for number in [1.8, 1.7, 1.6, 1.7, 1.6, 1.7, 1.6, 1.5]:
      page.act "key Control+z"
      check page.numbers[0] == number
    page.act "key Control+Shift+z"
    check page.numbers[0] == 1.6
    # Text that says none steps from 0, and number that no step moves stays.
    page.act "key Control+a"
    page.act "type -"
    page.act "key ArrowUp"
    check page.numbers[0] == 0.1 and page.ends == "f"
    page.act "key Control+a"
    page.act "type 1e14"
    page.act "key ArrowUp"
    check page.numbers[0] == 1e14 and page.ends == "" and page.text(0) == "1e14"
    # Several that come between two frames are all done, and program learns of them at once.
    (page.ends, page.changes) = ("", "")
    page.act "key Control+a"
    page.act "type 5"
    for _ in 1..3: discard page.controls.takeKeyDown(KeyControl.Up)
    (page.ends, page.changes) = ("", "")
    page.frame
    check page.numbers[0] == 5.3 and page.ends == "f" and page.changes == "f"


  test "a reader writes a number as an act that is done, and text that says none changes nothing":
    # Each of these was asked of page, but for last three.
    for is_focused in [false, true]:
      var page = initPage()
      page.rest
      page.act if is_focused: "focus f" else: "focus g"
      page.act "type 7"
      let typed = page.text(0)
      check is_focused == (typed != "1.5")
      for (text, number, is_told) in [
        ("9", 9.0, true), ("9", 9.0, false), ("7.50", 7.5, true), ("fast", 7.5, false),
        ("", 7.5, false), ("1e999", 7.5, false),
      ]:
        (page.ends, page.changes) = ("", "")
        page.controls.write("f", text)
        page.rest
        checkpoint $is_focused & " " & text
        check page.numbers[0] == number
        check (page.ends, page.changes) == (if is_told: ("f", "f") else: ("", ""))
        check page.focused == (if is_focused: 0 else: 1)
      check page.text(0) == "7.50" and page.fields.shown(page.told[0]) == "7.50"
      page.act "focus f"
      page.act "key Control+z"
      check page.numbers[0] == 7.5
      page.act "key End"
      page.act "type 1"
      page.act "key Tab"
      check page.numbers[0] == 7.501 and page.ends == "f"


  test "a reader that writes the text which a number shows changes nothing":
    var page = initPage()
    page.rest
    let text = page.text(1)
    check text.parseFloat != NUMBERS[1]  # It hides figures.
    page.controls.write("g", text)
    page.rest
    check page.numbers[1] == NUMBERS[1] and (page.ends, page.changes) == ("", "")
    # What person typed before it ends, as by each other number.
    page.act "select f"
    page.act "type 7"
    check page.numbers[0] == 7 and page.changes == "f"
    (page.ends, page.changes) = ("", "")
    page.controls.write("f", "7")
    page.rest
    check page.numbers[0] == 7 and (page.ends, page.changes) == ("f", "")


  test "a drag goes on from the number that a reader writes or steps to meanwhile":
    for (is_written, number, number_last) in [(true, "50", "50.1"), (false, "2.2", "2.3")]:
      var page = initPage()
      page.rest
      check page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
      page.give page.controls.takeMotion(80, 34, page.now)
      page.rest
      check page.numbers[0].toFour == "1.7"
      if is_written: page.controls.write("f", "50") else: page.controls.stepBy("f", 5)
      page.rest
      check page.numbers[0].toFour == number and page.ends == "f"
      page.give page.controls.takeMotion(90, 34, page.now)
      page.rest
      check page.numbers[0].toFour == number_last
      # Back to where drag goes on from, and never to number before.
      page.give page.controls.takeMotion(80, 34, page.now)
      page.rest
      check page.numbers[0].toFour == number
      page.give page.controls.takeMotion(70, 34, page.now)
      page.give page.controls.takeButtonUp(ButtonMouse.Left, 70, 34, page.now)
      page.rest
      check page.ends == "ff" and page.numbers[0] < number.parseFloat


  test "a reader steps a number as an arrow does, without the keyboard, and undo takes it back":
    for (steps, ups) in [(1, 1), (-1, -1), (3, 3), (-4, -4), (0, 0)]:
      var (asked, struck) = (initPage(), initPage())
      asked.rest
      struck.rest
      struck.act "focus f"
      asked.controls.stepBy("f", steps)
      check asked.controls.isAnswering == (steps != 0)
      asked.rest
      for _ in 1..abs(ups): struck.act(if ups > 0: "key ArrowUp" else: "key ArrowDown")
      checkpoint $steps
      check asked.numbers == struck.numbers and asked.text(0) == struck.text(0)
      check asked.ends == (if steps == 0: "" else: "f") and asked.focused == -1
      if steps == 0: continue
      asked.act "focus f"
      asked.act "key Control+z"  # What reader asks for at once is one act.
      check asked.numbers[0] == NUMBERS[0]


  test "the wheel steps a number only where its run began on a field that has the keyboard":
    var
      page = initPage()
      top = 0.0

    proc frame() =
      ## Lay part with both fields out once.
      page.now += SECONDS_FRAME
      page.controls.begin(float(SIZE.height), page.now)
      page.controls.part("part", (0.0, 0.0, 300.0, 120.0), 600, top):
        for i in 0..1:
          page.told[i] = page.fields.number(
            page.controls, NAMES[i], (20.0, 20 + 60 * float(i) - top, 200.0, 28.0), FACES, STYLE,
            page.numbers[i], toFour, step = STEPS[i]
          )
      page.controls.finish

    template turn(x, y: float; pixels: float; modifiers: set[Modifier] = {}) =
      ## Turn wheel once, and draw until part stands.
      discard page.controls.takeTurn(x, y, -pixels / 120, page.now, modifiers)
      for _ in 1..30: frame()

    frame()
    page.controls.focus("f")
    for _ in 1..3: frame()
    # Over field without keyboard, and beside fields, it moves part.
    for (x, y) in [(60.0, 94.0), (250.0, 60.0)]:
      page.now += SECONDS_APART
      turn(x, y, 120)
      check top > 0 and page.numbers == NUMBERS
      page.now += SECONDS_APART
      turn(x, y, -240)
      check top == 0
    # Run that began there goes on so, though field comes under pointer.
    page.now += SECONDS_APART
    discard page.controls.takeTurn(60, 55, -12 / 120, page.now, {})
    frame()
    discard page.controls.takeTurn(60, 47, -12 / 120, page.now, {})
    frame()
    check page.numbers == NUMBERS and top > 0
    top = 0
    page.now += SECONDS_APART
    frame()
    # Run that began on field leaves part alone.
    turn(60, 40, 120)
    check page.numbers[0] == 1.4 and top == 0
    discard page.controls.takeTurn(60, 49, -1, page.now, {})
    for _ in 1..30: frame()
    check page.numbers[0] == 1.4 and top == 0
    # Browser zooms and goes across by these.
    for modifier in [Modifier.Control, Modifier.Shift]:
      page.now += SECONDS_APART
      turn(60, 34, 120, {modifier})
      check page.numbers[0] == 1.4 and top == 0


  test "text stays while it stands for the number of its program, and else that one shows":
    # Each row holds text typed, number that program makes of it, and text that field shows then.
    for (typed, number, shown) in [
      ("1234.56", 1234.56, "1234.56"), ("1234.56", float(float32(1234.56)), "1234.56"),
      ("1234.56", 1234.57, "1235"), ("5.", 5.0, "5."), ("+5", 5.0, "+5"), ("0.0", 0.0, "0.0"),
      ("1e3", 1000.0, "1e3"), ("7", NaN, "nan"), ("7", 0.0, "0"),
    ]:
      var page = initPage()
      page.rest
      page.act "press 60 34 1"
      page.act "type " & typed
      page.act "press 400 300 1"
      check page.text(0) == typed
      page.numbers[0] = number
      page.rest
      check (typed, number.toFour, page.text(0)) == (typed, number.toFour, shown)
    # Number of field that somebody is in shows once they leave, as program must not write there.
    var page = initPage()
    page.rest
    page.act "press 60 34 1"
    page.act "give f 7"
    check page.text(0) == "1.5" and page.typed(0).start == 0
    page.changes = ""
    discard page.controls.takeButtonDown(ButtonMouse.Left, 400, 300, page.now)
    page.frame  # It shows in frame that takes keyboard from field, since none has to follow.
    check page.text(0) == "7" and page.numbers[0] == 7 and page.changes == ""
    # Number that is 0 as field stands first shows too.
    page = initPage()
    page.numbers = [0.0, 0.0]
    page.frame
    check page.text(0) == "0" and page.text(1) == "0"


  test "text of the program that says no number takes none of it away":
    # It can write unit, or point as other language does. Steps and drags go on from number then.
    for (act, number) in [
      ("key ArrowUp", 1234.6), ("key ArrowDown", 1234.4), ("drag 60 34 1 160:34", 1235.5),
      ("drag 60 34 1 160:34,60:34", 1234.5), ("type x", 1234.5), ("key End", 1234.5),
    ]:
      var page = initPage()
      (page.unit, page.numbers[0]) = (" px", 1234.5)
      page.rest
      check page.text(0) == "1235 px"
      if not act.startsWith("drag"): page.act "press 60 34 1"
      page.act act
      check (act, page.numbers[0]) == (act, number)
      page.act "press 400 300 1"
      check (act, page.numbers[0]) == (act, number)
      # Program can write otherwise from then on, as in other language.
      (page.unit, page.numbers[0]) = (" m", 7.0)
      page.rest
      check page.text(0) == "7 m"


  test "an error of the program that writes a number has no act done twice":
    # Move of drag comes again with next frame, and is added once.
    var page = initPage()
    page.rest
    discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    for (x, fails, number) in [(70.0, 0, 1.6), (80.0, 1, 1.7), (90.0, 2, 1.8)]:
      discard page.controls.takeMotion(x, 34, page.now)
      page.fails = fails
      for _ in 1..fails: expect ValueError: page.frame
      page.frame
      check (x, page.numbers[0]) == (x, number)
    discard page.controls.takeButtonUp(ButtonMouse.Left, 90, 34, page.now)
    page.rest
    # Steps that stood before act which failed are done already.
    page.act "press 60 34 1"
    discard page.controls.takeKeyDown(KeyControl.Up)
    discard page.controls.takeKeyDown(KeyControl.A, {Modifier.Control})
    discard page.controls.takeLetters("-")
    discard page.controls.takeKeyDown(KeyControl.Enter)
    page.fails = 1
    expect ValueError: page.frame
    page.rest
    check page.numbers[0] == 1.9 and page.text(0) == "1.9"


  test "a step has to be over zero, and can change from frame to frame":
    for step in [0.0, -1.0, NaN, Inf]:
      var (controls, fields, number) = (Controls(), Fields(), 1.5)
      controls.begin(float(SIZE.height), 1)
      expect AssertionDefect:
        discard fields.number(controls, "f", FRAMES[0], FACES, STYLE, number, toFour, step = step)
    var (controls, fields, number, now) = (Controls(), Fields(), 1.5, 0.0)
    for (step, left) in [(0.1, 1.6), (1.0, 2.0), (5.0, 5.0)]:
      for _ in 1..3:
        now += SECONDS_FRAME
        controls.begin(float(SIZE.height), now)
        discard fields.number(controls, "f", FRAMES[0], FACES, STYLE, number, toFour, step = step)
        controls.finish
        controls.focus("f")
      discard controls.takeKeyDown(KeyControl.Up)
      now += SECONDS_FRAME
      controls.begin(float(SIZE.height), now)
      let field = fields.number(controls, "f", FRAMES[0], FACES, STYLE, number, toFour, step = step)
      controls.finish
      check (step, number, field.is_ended) == (step, left, true)


  test "a number that is none rests, and gives way to what is typed":
    var page = initPage()
    page.numbers[0] = NaN
    page.rest
    for _ in 1..3: page.frame
    check page.text(0) == "nan" and page.changes == "" and not page.controls.isMoving
    page.act "press 60 34 1"
    page.act "key ArrowUp"
    check page.numbers[0] == 0.1 and page.ends == "f"
    page.act "give f NaN"
    page.act "press 400 300 1"
    page.act "drag 60 34 1 80:34"
    check page.numbers[0] == 0.2


  test "undo leads from number to number, and forgets those that the program wrote over":
    var page = initPage()
    page.rest
    page.act "press 60 34 1"
    page.act "type 5"
    page.act "press 60 94 1"
    page.act "type 70"
    check page.numbers == [5.0, 70.0]
    page.act "key Control+z"
    check page.numbers == [5.0, NUMBERS[1]] and page.text(1) == "1.235e+06"
    page.act "key Control+z"
    check page.numbers[0] == NUMBERS[0] and page.focused == 0 and page.ends == ""
    page.act "key Control+y"
    check page.numbers[0] == 5
    page.act "press 400 300 1"
    check page.ends == ""
    # Drag writes over what was typed.
    page.act "drag 60 34 1 80:34"
    page.act "press 60 34 1"
    page.act "key Control+z"
    check page.numbers[0] == 5.2


  test "a second press on a number that the first one opened keeps all marked":
    var page = initPage()
    page.rest
    for count in 1..3:
      page.act "press 30 34 " & $count
      check page.typed(0).start == 0 and page.typed(0).caret == 3
      page.act "press 400 300 1"
    page.act "press 60 34 1"
    page.act "press 400 300 1"
    page.act "give f -12"
    page.act "press 60 34 1"
    page.act "press 40 34 2"  # Word without its sign, since field is open.
    check page.typed(0).start == 1 and page.typed(0).caret == 3


  test "a finger opens a number whole, and its second tap puts the caret":
    var page = initPage()
    page.rest
    for (start, caret) in [(0, 3), (3, 3)]:
      page.now += SECONDS_APART
      discard page.controls.takeFingerDown(1, 100, 34, page.now)
      discard page.controls.takeFingerUp(1, 100, 34, page.now)
      page.rest
      check page.focused == 0
      check (page.typed(0).start, page.typed(0).caret) == (start, caret)
    # Taps that follow each other at once leave it marked, as those on page did.
    page = initPage()
    page.rest
    for _ in 1..3:
      page.now += 0.1
      discard page.controls.takeFingerDown(1, 30, 34, page.now)
      discard page.controls.takeFingerUp(1, 30, 34, page.now)
      page.rest
      check (page.typed(0).start, page.typed(0).caret) == (0, 3)
    # Finger that goes along field moves no number, since it scrolls page.
    page = initPage()
    page.rest
    discard page.controls.takeFingerDown(1, 60, 34, page.now)
    discard page.controls.takeFingerMotion(1, 160, 34, page.now)
    discard page.controls.takeFingerUp(1, 160, 34, page.now)
    page.rest
    check page.numbers == NUMBERS and page.focused == -1


  test "a press that opens a field which a part cuts brings it into view whole":
    # Script of page calls `focus` as button lifts, and Chromium 159 then showed field so.
    for (top_before, top_after) in [(30.0, 20.0), (0.0, 0.0)]:
      var
        page = initPage()
        top = 0.0

      proc frame() =
        ## Lay part with field out once.
        page.now += SECONDS_FRAME
        page.controls.begin(float(SIZE.height), page.now)
        page.controls.part("part", (0.0, 0.0, 300.0, 120.0), 600, top):
          page.told[0] = page.fields.number(
            page.controls, "f", (20.0, 20 - top, 200.0, 28.0), FACES, STYLE, page.numbers[0],
            toFour
          )
        page.controls.finish

      # Send part to where it cuts field, then press that.
      frame()
      top = top_before
      for _ in 1..3: frame()
      check top == top_before
      discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 10 + 20 - top, page.now)
      frame()
      check top == top_before  # Press alone moves nothing, since it can become drag.
      discard page.controls.takeButtonUp(ButtonMouse.Left, 60, 10 + 20 - top, page.now)
      for _ in 1..3: frame()
      check page.told[0].press.is_focused and top == top_after


  test "a letter brings the field of a number into view, and a step does not":
    # Chromium 159 did so on 2027-01-01, also for letter that field does not take.
    for (act, is_shown) in [("type 7", true), ("type x", true), ("key ArrowUp", false)]:
      var
        page = initPage()
        top = 0.0

      proc frame() =
        ## Lay part with field out once.
        page.now += SECONDS_FRAME
        page.controls.begin(float(SIZE.height), page.now)
        page.controls.part("part", (0.0, 0.0, 300.0, 120.0), 600, top):
          page.told[0] = page.fields.number(
            page.controls, "f", (20.0, 20 - top, 200.0, 28.0), FACES, STYLE, page.numbers[0],
            toFour
          )
        page.controls.finish

      # Send part away while field keeps keyboard, then act.
      frame()
      page.controls.focus("f")
      for _ in 1..3: frame()
      top = 300
      for _ in 1..3: frame()
      check top == 300 and page.told[0].press.is_focused
      if act.startsWith("type"): discard page.controls.takeLetters(act[5..^1])
      else: discard page.controls.takeKeyDown(KeyControl.Up)
      for _ in 1..3: frame()
      check (act, top < 300) == (act, is_shown)


  test "a field that was one of text shows its number, and back":
    var
      page = initPage()
      text = "abc"
    for is_number in [false, true, false, true]:
      page.now += SECONDS_FRAME
      page.controls.begin(float(SIZE.height), page.now)
      page.told[0] =
        if is_number:
          page.fields.number(page.controls, "f", FRAMES[0], FACES, STYLE, page.numbers[0], toFour)
        else: page.fields.text(page.controls, "f", FRAMES[0], FACES, STYLE, text)
      page.controls.finish
      check page.text(0) == (if is_number: "1.5" else: "abc")
    check text == "abc" and page.numbers[0] == 1.5


  test "window that rests draws once more after each number, as its program can answer by another":
    var page = initPage()
    page.rest
    check not page.controls.isMoving
    page.act "press 60 94 1"
    page.act "type 9e9"
    discard page.controls.takeKeyDown(KeyControl.Enter)
    page.frame
    check page.text(1) == "9e9" and page.controls.isMoving
    page.frame
    check page.text(1) == "2e+06"
    page.frame
    check not page.controls.isMoving



type Shown = object  ## Define window with those fields, as person sees it.
  window: Window
  page: Page


proc draw(shown: var Shown) =
  ## Lay window out once, as program does.
  shown.page.now = float(getTicks()) / NANOSECONDS
  shown.page.controls.begin(shown.window)
  shown.page.lay
  shown.page.controls.finish


proc await(shown: var Shown, is_met: proc(page: Page): bool): bool =
  ## Run loop of program until this holds of frame; it gives false where that never comes.
  for _ in 1..ROUNDS_MOST:
    var
      event: Event
      is_waiting = not shown.page.controls.isMoving
    while (
      if is_waiting: shown.page.controls.awaitEvent(shown.window, event, MILLISECONDS_ROUND)
      else: shown.page.controls.takeEvent(shown.window, event)
    ):
      is_waiting = false
      discard shown.page.controls.take(shown.window, event)
    shown.draw
    if shown.page.is_met: return true



suite "Internal: Hands on Numbers":
  test "a person opens a number by the pointer, types another one, and turns the wheel over it":
    restPointer()
    var opened = openWindow(TITLE, SIZE)
    check opened.isSome
    var shown = Shown(window: move opened.get, page: initPage())
    shown.window.show
    shown.window.fit(SIZE)
    shown.window.focus(TITLE)
    shown.draw
    shown.window.pointAt(int(60 * SCALE), int(34 * SCALE))
    check shown.await(proc(page: Page): bool = page.told[0].press.is_over)
    click()
    check shown.await(proc(page: Page): bool = page.focused == 0)
    check shown.page.typed(0).start == 0 and shown.page.typed(0).caret == 3
    write("1,25")
    check shown.await(proc(page: Page): bool = page.numbers[0] == 125)
    turnWheel()
    check shown.await(proc(page: Page): bool = page.numbers[0] == 125.1)
    press(Hand.Backspace)
    press(Hand.Enter)
    check shown.await(proc(page: Page): bool = page.text(0) == "125.")
    check shown.page.ends.endsWith("f")


  test "each window of this suite is closed once its test ends":
    # Next suite can stand in same program, and looks whether SDL3 ended with last window.
    check not isStarted(INIT_VIDEO)
