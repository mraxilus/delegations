## Hold fields of window to fields of page, and keys of person on their way into them.
##   `fields_page.nim` gives acts and what each one left on page; same acts are played here.
##     Those go to controls themselves. Keys and clipboard of system come in suite of its own.
##   It stands beside suites of window, since field lays out text in font face of store, and reads
##       clipboard of system.
##   Not covered: letters that person composes, since no machine here has input method.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, math, options, os, sequtils, strutils, unicode, unittest]

import ../../src/glazier/[acts, controls, fields, glyphs, lines, sdl3, typing, windows]

import ./[fields_page, hands]


privateAccess(Field)
privateAccess(Fields)  # Marks of field and its steps are for no program, and page tells of both.
privateAccess(typeof(Fields().kept[0]))

const  #  Fix window of suite, its fields, and how much of page is played.
  SIZE: Extent = (600, 400)
  TITLE = "Fields of glazier"
  NAMES = ["f", "g"]
  FRAMES: array[2, FrameLaid] = [(20.0, 20.0, 200.0, 28.0), (20.0, 80.0, 200.0, 28.0)]
  FRAME_BUTTON: FrameLaid = (20.0, 140.0, 200.0, 28.0)
  STYLE = Style(size: 16)
  INSET = 8.0
  TEXTS = ["Point a, b and c", "The quick brown fox, jumped over 3.14 lazy dogs"]
  WORD = when defined(windows): "Point " else: "Point"
    ## Hold first word of first field as second press marks it; Windows takes blank behind it too.
  SECONDS_FRAME = 1.0 / 60.0
  SECONDS_APART = 0.52  ## Leave so long before press, so it never pairs with one before it.
  FRAMES_MOST = 60  ## Stop test where controls never stand still.
  ROUNDS_MOST = 100  ## Give up after so many rounds of waiting for system.
  MILLISECONDS_ROUND = 20
  COUNT_ACTS_LEAST = 1100  ## Expect so many acts of page.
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
  texts: array[2, string]
  told: array[2, Field]
  button: Press
  now: float
  ends: string  ## Name fields that told of end since act began.
  enters: int  ## Count times that they were entered.
  is_changed, is_enabled, is_standing: bool
    ## Tell whether last act changed text, and whether first field is enabled and stands.
  bytes_most: int  ## Hold most bytes that first field takes.


func initPage(): Page =
  ## Open page as recording did.
  Page(texts: TEXTS, is_enabled: true, is_standing: true, bytes_most: BYTES_TYPED - 1)


proc lay(page: var Page) =
  ## Declare both fields and button in frame that is open.
  for i, name in NAMES:
    page.told[i] = Field()
    if i == 0 and not page.is_standing: continue
    page.told[i] = page.fields.text(
      page.controls, name, FRAMES[i], FACES, STYLE, page.texts[i], inset = INSET,
      is_enabled = i == 1 or page.is_enabled,
      bytes_most = if i == 0: page.bytes_most else: BYTES_TYPED - 1
    )
    if page.told[i].is_ended: page.ends.add name
    if page.told[i].is_entered: inc page.enters
    page.is_changed = page.is_changed or page.told[i].is_changed
  page.button = page.controls.press("button", FRAME_BUTTON)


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


func marked(page: Page): string =
  ## Read what is marked in field that has keyboard.
  let on = page.focused
  if on < 0: return
  let typed = page.fields.kept[page.told[on].rank].caret.typed
  page.texts[on][min(typed.start, typed.caret)..<max(typed.start, typed.caret)]


func toKey(name: string): KeyControl =
  ## Name key as page does.
  case name
  of "ArrowLeft": KeyControl.Left
  of "ArrowRight": KeyControl.Right
  of "ArrowUp": KeyControl.Up
  of "ArrowDown": KeyControl.Down
  of "Home": KeyControl.Home
  of "End": KeyControl.End
  of "Backspace": KeyControl.Backspace
  of "Delete": KeyControl.Delete
  of "Insert": KeyControl.Insert
  of "Tab": KeyControl.Tab
  of "Enter": KeyControl.Enter
  of "Escape": KeyControl.Escape
  of "a": KeyControl.A
  of "c": KeyControl.C
  of "v": KeyControl.V
  of "x": KeyControl.X
  of "y": KeyControl.Y
  of "z": KeyControl.Z
  else: KeyControl.Letter


proc strike(page: var Page, name: string) =
  ## Press key and let it go, with those that change it before its name.
  let
    parts = name.split('+')
    key = parts[^1].toKey
  var modifiers: set[Modifier]
  if "Shift" in parts: modifiers.incl Modifier.Shift
  if "Control" in parts: modifiers.incl Modifier.Control
  page.give page.controls.takeKeyDown(key, modifiers)
  page.give page.controls.takeKeyUp(key)


proc write(page: var Page, text: string) =
  ## Enter text, letter by letter.
  for letter in text.runes:
    page.give page.controls.takeKeyDown(KeyControl.Letter)
    page.give page.controls.takeLetters($letter)
    page.give page.controls.takeKeyUp(KeyControl.Letter)
    # End step of undo after letter that recording gave as input method does.
    if int(letter) >= 128:
      page.frame
      page.fields.steps.close


proc press(
  page: var Page;
  x, y: float;
  count = 1;
  button = ButtonMouse.Left;
  modifiers: set[Modifier] = {};
  to: openArray[(float, float)] = []
) =
  ## Press button so many times, move on with it down to each place, and let it go.
  page.now += SECONDS_APART
  for i in 1..count:
    page.give page.controls.takeButtonDown(button, x, y, page.now, modifiers)
    if i < count: page.give page.controls.takeButtonUp(button, x, y, page.now)
  var place = (x, y)
  for (x_next, y_next) in to:
    page.give page.controls.takeMotion(x_next, y_next, page.now)
    place = (x_next, y_next)
  page.give page.controls.takeButtonUp(button, place[0], place[1], page.now)

func unquoted(words: string): string = words.strip(chars = {'"'})
  ## Read text that recording puts in quotes where it holds blank.


proc act(page: var Page, act: string) =
  ## Do one act of recording, then draw until page stands still.
  let
    words = act.split(' ')
    numbers = words[1..^1].mapIt(if it.len > 0 and it[0].isDigit: it.parseFloat else: 0.0)
    rest = if words.len > 1: act[words[0].len+1 .. ^1].unquoted else: ""
  (page.ends, page.is_changed) = ("", false)
  case words[0]
  of "press": page.press(numbers[0], numbers[1], int(numbers[2]))
  of "extend": page.press(numbers[0], numbers[1], modifiers = {Modifier.Shift})
  of "drag", "words":
    let (x, y, to) = (numbers[0], numbers[1], numbers[2])
    page.press(
      x, y, if words[0] == "words": 2 else: 1, to = [(0.5 * (x + to), y), (to, y + 2)]
    )
  of "right": page.press(numbers[0], numbers[1], button = ButtonMouse.Right)
  of "middle": page.press(numbers[0], numbers[1], button = ButtonMouse.Middle)
  of "type": page.write rest
  of "key": page.strike words[1]
  of "write": page.texts[NAMES.find(words[1])] = act.split(' ', 2)[^1].unquoted
  of "focus", "select": page.controls.focus(words[1], is_marking = words[0] == "select")
  of "blur": page.controls.blur
  else: doAssert false, "Act must be known; got `" & act & "`."
  page.rest


func units(text: string, at: int): int =
  ## Count letters of 16 bits before this byte, as page does.
  for letter in text[0..<min(at, text.len)].runes: result += (if int(letter) > 0xffff: 2 else: 1)


proc state(page: Page): string =
  ## Say what last frame showed, as recording writes it.
  let on = page.focused
  var marks = "-"
  if on >= 0:
    let typed = page.fields.kept[page.told[on].rank].caret.typed
    marks = $page.texts[on].units(typed.start) & "," & $page.texts[on].units(typed.caret)
  let slides = page.told.mapIt($int(round(it.frame.x - it.x)))
  [
    (if on < 0: "-" else: NAMES[on]), marks, slides[0], slides[1],
    (if page.ends == "": "-" else: page.ends)
  ].join(" ")


proc startClipboard(): Window =
  ## Open hidden window, since clipboard of system needs one.
  restPointer()
  var opened = openWindow(TITLE, SIZE)
  doAssert opened.isSome, "Window must open; got `" & failure() & "`."
  move opened.get


type Shown = object  ## Define window with those fields, as person sees it.
  window: Window
  page: Page
  passed: seq[EventKind]  ## List kinds of events that scene got.

proc isTextInputActive(window: HandleWindow): bool
  {.header: "<SDL3/SDL.h>", importc: "SDL_TextInputActive".}
  ## Ask whether system sends text of keys.

proc getTextInputArea(window: HandleWindow, area: ptr Rect, caret: ptr cint): bool
  {.header: "<SDL3/SDL.h>", importc: "SDL_GetTextInputArea".}
  ## Ask where system thinks that caret stands.


proc draw(shown: var Shown) =
  ## Lay window out once, as program does.
  shown.page.now = float(getTicks()) / NANOSECONDS
  shown.page.controls.begin(shown.window)
  shown.page.lay
  shown.page.controls.finish


proc settle(shown: var Shown) =
  ## Draw until nothing moves.
  shown.draw
  while shown.page.controls.isMoving: shown.draw


proc openShown(): Shown =
  ## Open window away from pointer, show it whole, give it keyboard, and draw it once.
  restPointer()
  var opened = openWindow(TITLE, SIZE)
  doAssert opened.isSome, "Window must open; got `" & failure() & "`."
  result = Shown(window: move opened.get, page: initPage())
  result.window.show
  result.window.fit(SIZE)
  result.window.focus(TITLE)
  var event: Event
  while result.window.takeEvent(event): discard
  result.settle


proc await(shown: var Shown, is_met: proc(page: Page): bool, kind = EventKind.Other): bool =
  ## Run loop of program until this holds of frame, and until scene got event of this kind.
  ##   It gives false where that never comes.
  for _ in 1..ROUNDS_MOST:
    var
      event: Event
      is_waiting = not shown.page.controls.isMoving
    while (
      if is_waiting: shown.page.controls.awaitEvent(shown.window, event, MILLISECONDS_ROUND)
      else: shown.page.controls.takeEvent(shown.window, event)
    ):
      is_waiting = false
      if not shown.page.controls.take(shown.window, event):
        shown.passed.add event.kind.toEventKind
    shown.draw
    if shown.page.is_met and (kind == EventKind.Other or kind in shown.passed): return true


proc pointAt(shown: Shown; x, y: int) = shown.window.pointAt(
  int(float(x) * SCALE),
  int(float(y) * SCALE)
)
  ## Move pointer of person to pixel of layout.



suite "Internal: Fields":
  FACES[0].read cast[seq[uint8]](FILE)


  test "each act leaves both fields as it left them on the page of Chromium":
    when not defined(linux): skip()  # Words and clipboard of what was marked are those of Linux.
    else:
      let
        window = startClipboard()
        lines = ACTS_FIELDS.splitLines
      var
        page: Page
        want: array[2, string]
        count = 0
      for i, line in lines:
        if line.len == 0 or line.startsWith("  "): continue
        if line == "#":
          (page, want) = (initPage(), TEXTS)
          setClipboardText("zz")
          setMarkedText("pp")
          page.rest
          continue
        let (act, state) = (line.split(" | ")[0], line.split(" | ")[1])
        for changed in lines.toOpenArray(i + 1, lines.high):  # Texts that act changed stand below.
          if not changed.startsWith("  "): break
          want[NAMES.find(changed[2..2])] = changed[4..^1].unquoted
        let before = page.texts
        page.act act
        inc count
        checkpoint act & " | " & page.state
        check (page.state, page.texts) == (state, want)
        check act.startsWith("write") or page.is_changed == (page.texts != before)
      check count >= COUNT_ACTS_LEAST
      discard window


  test "presses pair where they come soon and near each other, and third one marks all":
    for (seconds, x, y, marked) in [
      (0.49, 2.0, 2.0, WORD), (0.51, 0.0, 0.0, ""), (0.1, 2.5, 0.0, ""), (0.1, 0.0, -2.5, ""),
    ]:
      var page = initPage()
      page.rest
      page.press(50, 34)
      page.now += seconds - SECONDS_APART
      page.press(50 + x, 34 + y)
      page.rest
      check (seconds, x, y, page.marked) == (seconds, x, y, marked)
    var page = initPage()
    page.rest
    for marked in [WORD, TEXTS[0], TEXTS[0]]:
      page.press(50, 34, count = (if marked == WORD: 2 else: 1))
      page.now -= SECONDS_APART  # Next press comes at once.
      page.rest
      check page.marked == marked
    # Press elsewhere begins row anew, and so does one of other button.
    for act in ["middle 400 300", "press 50 154 1", "right 50 34"]:
      page = initPage()
      page.rest
      page.press(50, 34)
      page.now -= SECONDS_APART
      page.act act
      page.now -= SECONDS_APART
      page.press(50, 34)
      page.rest
      check (act, page.marked) == (act, "")


  test "a field tells of its end once, at Enter or as it is left, and of Enter each time":
    var page = initPage()
    page.rest
    page.act "press 50 34 1"
    for (act, ends, enters) in [
      ("key Enter", "", 1), ("type b", "", 1), ("key Enter", "f", 2), ("key Enter", "", 3),
      ("type c", "", 3), ("key Backspace", "", 3), ("key Tab", "", 3), ("key Shift+Tab", "", 3),
      ("type d", "", 3), ("press 50 154 1", "f", 3),
    ]:
      page.act act
      check (act, page.ends, page.enters) == (act, ends, enters)


  test "Escape gives back the text that a field had, and leaves it":
    var page = initPage()
    page.rest
    for act in ["press 50 34 1", "type bcd", "key Escape"]: page.act act
    check page.texts == TEXTS and page.is_changed and page.ends == ""
    check page.focused == -1 and not page.controls.isTyping
    # Undo finds nothing of it, in other field either.
    for act in ["press 50 94 1", "key Control+z"]: page.act act
    check page.texts == TEXTS and page.focused == 1
    # Text that was told of already stays.
    for act in ["press 50 34 1", "key End", "type b", "key Enter", "type c", "key Escape"]:
      page.act act
    check page.texts[0] == TEXTS[0] & "b"


  test "an act waits for the frame that answers one which can lead elsewhere":
    for (act, is_answering) in [
      ("type b", false), ("key ArrowLeft", false), ("key Control+a", false), ("key Enter", true),
      ("key Control+z", true), ("key Control+y", true), ("key Escape", true), ("key Tab", true),
      ("press 50 94 1", true), ("press 400 300 1", true),
    ]:
      var page = initPage()
      page.rest
      page.act "press 50 34 1"
      # Give act itself, and draw nothing after it.
      let words = act.split(' ')
      case words[0]
      of "type": discard page.controls.takeLetters(words[1])
      of "key":
        let parts = words[1].split('+')
        discard page.controls.takeKeyDown(
          parts[^1].toKey, if parts.len > 1: {Modifier.Control} else: {}
        )
      else:
        discard page.controls.takeButtonDown(
          ButtonMouse.Left, words[1].parseFloat, words[2].parseFloat, page.now
        )
      check (act, page.controls.isAnswering) == (act, is_answering)
      check page.controls.isMoving
      page.rest
      check not page.controls.isAnswering


  test "a letter is for the field from the act that gives it the keyboard until one that takes it":
    var page = initPage()
    page.rest
    check not page.controls.isTyping
    check not page.controls.takeKeyDown(KeyControl.Letter) and not page.controls.takeLetters("b")
    discard page.controls.takeButtonDown(ButtonMouse.Left, 50, 34, page.now)
    check page.controls.isTyping  # No frame came between.
    for key in [KeyControl.Letter, KeyControl.Space, KeyControl.A, KeyControl.Z]:
      check page.controls.takeKeyDown(key) and page.controls.takeKeyDown(key, {Modifier.Shift})
      # Program keeps keys that field does not know.
      check not page.controls.takeKeyDown(key, {Modifier.Alt})
    check not page.controls.takeKeyDown(KeyControl.Letter, {Modifier.Control})
    check not page.controls.takeKeyDown(KeyControl.Other)
    check not page.controls.takeKeyDown(KeyControl.C, {Modifier.Control, Modifier.Alt})
    discard page.controls.takeKeyDown(KeyControl.Escape)
    check not page.controls.isTyping and not page.controls.takeLetters("b")


  test "the caret blinks from the last act on, and window that rests wakes for it":
    var page = initPage()
    page.rest
    check page.controls.secondsRest(page.now).isNone
    page.act "press 50 34 1"
    let start = page.now
    for (seconds, width) in [(0.25, 1.0), (0.49, 1.0), (0.51, 0.0), (0.99, 0.0), (1.01, 1.0)]:
      page.now = start + seconds - SECONDS_FRAME
      page.frame
      check (seconds, page.told[0].caret.width) == (seconds, width)
    page.now = start
    page.act "key ArrowLeft"  # Each act shows it anew.
    let rest = page.controls.secondsRest(page.now)
    check rest.isSome and rest.get > 0.4 and rest.get <= 0.5
    page.controls.wake(page.now + rest.get - 0.01)
    check not page.controls.isMoving
    page.controls.wake(page.now + rest.get + 0.01)
    check page.controls.isMoving
    page.now += rest.get
    page.frame
    check page.told[0].caret.width == 0 and not page.controls.isMoving


  test "a field says where its text, its marks and its caret stand":
    var page = initPage()
    page.rest
    let
      height = page.fields.line(page.told[0]).height
      top = 20 + floor(0.5 * (28 - height))
      widths = page.fields.line(page.told[0]).letters.mapIt(it.x)
    for told in page.told:
      check told.marked.width == 0 and told.caret.width == 0  # Neither shows without keyboard.
    check page.told[0].frame == (28.0, 20.0, 184.0, 28.0)
    check (page.told[0].x, page.told[0].y) == (28.0, top)
    page.act "press 28 34 1"
    check page.told[0].caret == (28.0, top, 1.0, height)
    page.act "key Shift+ArrowRight"
    page.act "key Shift+ArrowRight"
    check page.told[0].marked == (28.0, top, widths[2], height)
    check page.told[0].caret.width == 0  # Page shows none beside marks.
    # Text that slid takes both along.
    page.act "press 50 94 1"
    page.act "key Shift+End"
    let told = page.told[1]
    check told.x < 28 and told.marked.x < 28 and told.marked.width > 184
    check abs(told.marked.x + told.marked.width - told.x - page.fields.line(told).width) < 1e-6
    page.act "blur"
    check page.told[1].x == 28 and page.told[1].marked.width == 0


  test "text and caret stand on the pixels of the screen where the page puts them":
    for (scale, size, height, base, left, top, right, foot) in PLACES:
      var
        controls: Controls
        fields: Fields
        text = "THHHEEEHH"
        told: Field
      for i in 1..3:
        controls.begin(float(SIZE.height), SECONDS_FRAME * float(i), scale)
        told = fields.text(
          controls, "f", (20.0, 20.0, 200.0, height), FACES, Style(size: size), text,
          inset = INSET
        )
        controls.finish
        if i == 1: controls.focus("f")
        if i == 2: (for _ in 1..4: discard controls.takeKeyDown(KeyControl.Left))
      let
        field = (scale, size, height)
        caret = (told.caret.x, told.caret.y, told.caret.x + told.caret.width)
      check (field, int(round(scale * (told.y + fields.line(told).baseline)))) == (field, base)
      check (field, int(round(scale * caret[0])), int(round(scale * caret[2]))) ==
          (field, left, right)
      # Cut at room of field takes what stands past it, where line is taller.
      check (field, int(round(scale * max(caret[1], 20.0)))) == (field, top)
      check (field, int(round(scale * min(caret[1] + told.caret.height, 20 + height)))) ==
          (field, foot)


  test "text slides on while the pointer holds marks at the edge of its field":
    # Each row holds where pointer stands, and how far page slid text in one frame of 60 in second.
    for (x, y, pixels) in [
      (150.0, 94.0, 0.0), (195.0, 94.0, 3.0), (210.0, 94.0, 18.0), (218.0, 94.0, 26.0),
      (225.0, 94.0, 0.0), (210.0, 70.0, 0.0),
    ]:
      var page = initPage()
      page.rest
      page.give page.controls.takeButtonDown(ButtonMouse.Left, 100, 94, page.now)
      discard page.controls.takeMotion(x, y, page.now)
      page.frame
      let slide = 28 - page.told[1].x
      check page.controls.isMoving or pixels == 0
      for _ in 1..3: page.frame
      check abs(28 - page.told[1].x - slide - 3 * pixels) < 1e-6
      # It ends at end of text, and nothing moves from there on.
      for _ in 1..FRAMES_MOST: page.frame
      check (x, 28 - page.told[1].x) == (x, if pixels > 0: 181.0 else: 0.0)
      check not page.controls.isMoving
      if pixels > 0: check "lazy" in page.marked  # Marks go on to what pointer is over.
      # Way back goes so too.
      discard page.controls.takeMotion(30, 94, page.now)
      for _ in 1..FRAMES_MOST: page.frame
      check page.told[1].x == 28


  test "a key brings the line of the caret into view, by the nearer edge of each part around it":
    # Each row holds where part stood, act, and where page of Chromium sent it. Chromium 159 ran it
    #     on 2027-01-01, for part 100 high that holds field of 28 at 150.
    for (top_before, act, top_after) in [
      (0.0, "type b", 75.0), (70.0, "key ArrowLeft", 75.0), (120.0, "type b", 120.0),
      (150.0, "key End", 150.0), (160.0, "key Backspace", 153.0), (400.0, "key Control+v", 153.0),
      (400.0, "key Control+a", 400.0), (0.0, "key Enter", 0.0), (0.0, "key Control+c", 0.0),
    ]:
      var
        page: Page
        top = 150.0
        text = TEXTS[0]

      proc frame() =
        ## Lay part and its field out once.
        page.now += SECONDS_FRAME
        page.controls.begin(float(SIZE.height), page.now)
        page.controls.part("part", (20.0, 20.0, 240.0, 100.0), 600, top):
          page.told[0] = page.fields.text(
            page.controls, "f", (30.0, 170 - top, 150.0, 28.0), FACES, STYLE, text
          )
        page.controls.finish

      # Send part where row has it, while field keeps keyboard.
      frame()
      page.controls.focus("f")
      for _ in 1..3: frame()
      top = top_before
      for _ in 1..3: frame()
      check top == top_before and page.told[0].press.is_focused  # It keeps keyboard out of view.
      let words = act.split(' ')
      if words[0] == "type": discard page.controls.takeLetters(words[1])
      else:
        let parts = words[1].split('+')
        discard page.controls.takeKeyDown(
          parts[^1].toKey, if parts.len > 1: {Modifier.Control} else: {}
        )
      for _ in 1..3: frame()
      check (top_before, act, top) == (top_before, act, top_after)


  test "a grey field shows its text and takes nothing":
    var page = initPage()
    page.is_enabled = false
    page.rest
    page.act "press 50 34 1"
    check page.focused == -1 and not page.controls.isTyping and page.controls.isPointerTaken
    page.act "key Tab"
    check page.focused == 1
    # One that turns grey tells of its end, and keeps what was typed.
    page = initPage()
    page.rest
    for act in ["press 28 34 1", "type b"]: page.act act
    page.is_enabled = false
    page.ends = ""
    page.rest
    check page.ends == "f" and page.texts[0] == "b" & TEXTS[0] and page.focused == -1


  test "a field takes no more bytes than its program allows":
    var page = initPage()
    page.bytes_most = 18
    page.rest
    page.act "press 50 34 1"
    page.act "key End"
    for (act, text) in [
      ("type 123", TEXTS[0] & "12"), ("key Backspace", TEXTS[0] & "1"), ("type é", TEXTS[0] & "1"),
      ("key Control+a", TEXTS[0] & "1"), ("type é", "é"),
    ]:
      page.act act
      check (act, page.texts[0]) == (act, text)
    # Longer text of program stays, and takes no more.
    page.act "write f a much longer text than that"
    page.act "type b"
    check page.texts[0] == "a much longer text than that"
    page.act "key Backspace"
    check page.texts[0] == "a much longer text than tha"


  test "a text longer than any field holds is shown cut, and kept until somebody edits it":
    var page = initPage()
    let text = "abcdefghi ".repeat(8)
    page.texts[0] = text
    page.rest
    page.act "press 28 34 1"
    for act in ["key End", "key Control+a", "press 50 94 1"]: page.act act
    check page.texts[0] == text and not page.is_changed
    for act in ["press 28 34 1", "type b"]: page.act act
    check page.texts[0] == text  # Full field takes no letter.
    page.act "key Delete"
    check page.texts[0] == text[1..<BYTES_TYPED-1]


  test "text of the program wins, and undo forgets that field alone":
    var page = initPage()
    page.rest
    for act in ["press 28 94 1", "type b", "press 28 34 1", "type c", "write f new"]: page.act act
    check page.state.startsWith("f 3,3") and not page.is_changed
    page.act "key Control+z"
    check page.texts == ["new", TEXTS[1]] and page.focused == 1
    page.act "key Control+y"
    check page.texts == ["new", "b" & TEXTS[1]]


  test "undo leads to the field that it changes, and never to one that left":
    var page = initPage()
    page.rest
    for act in ["press 28 34 1", "type b", "press 28 94 1", "type c"]: page.act act
    page.act "key Control+z"
    check page.texts == ["b" & TEXTS[0], TEXTS[1]] and page.focused == 1
    page.act "key Control+z"
    check page.texts == TEXTS and page.focused == 0 and page.is_changed
    page.act "key Control+y"
    page.act "press 28 94 1"
    page.is_standing = false
    page.rest
    page.act "key Control+z"
    check page.texts == ["b" & TEXTS[0], TEXTS[1]] and page.focused == 1


  test "a finger puts the caret, and its second tap marks a word":
    var page = initPage()
    page.rest
    for marked in ["", WORD]:
      discard page.controls.takeFingerDown(1, 50, 34, page.now)
      check not page.controls.isTyping or marked != ""  # It counts as it lifts.
      discard page.controls.takeFingerUp(1, 50, 34, page.now)
      page.rest
      check page.focused == 0 and page.marked == marked
    # Finger that goes far marks nothing.
    discard page.controls.takeFingerDown(1, 50, 94, page.now)
    discard page.controls.takeFingerMotion(1, 120, 94, page.now)
    discard page.controls.takeFingerUp(1, 120, 94, page.now)
    page.rest
    check page.focused == 0


  test "a program gives a field the keyboard, and marks all where it says so":
    var page = initPage()
    page.rest
    for (name, is_marking, state) in [
      ("g", false, "g 47,47 0 181 -"), ("f", true, "f 0,16 0 0 -"), ("g", false, "g 47,47 0 181 -"),
      ("g", true, "g 0,47 0 181 -"),
    ]:
      page.ends = ""
      page.controls.focus(name, is_marking = is_marking)
      page.rest
      check (name, page.state) == (name, state)
      check page.told[NAMES.find(name)].press.is_ringed



suite "Internal: Keys of Fields":
  test "a person types, marks, copies and pastes by keys of the system":
    var shown = openShown()
    shown.pointAt(100, 34)
    check shown.await(proc(page: Page): bool = page.told[0].press.is_over)
    click()
    check shown.await(proc(page: Page): bool = page.focused == 0)
    shown.page.texts[0] = ""
    write("ab c")
    check shown.await(proc(page: Page): bool = page.texts[0] == "ab c")
    press(Hand.A, {Turn.Control})
    check shown.await(proc(page: Page): bool = page.marked == "ab c")
    press(Hand.C, {Turn.Control})
    press(Hand.Right)
    check shown.await(proc(page: Page): bool = page.marked == "")
    press(Hand.V, {Turn.Control})
    check shown.await(proc(page: Page): bool = page.texts[0] == "ab cab c")
    press(Hand.Left, {Turn.Control, Turn.Shift})
    check shown.await(proc(page: Page): bool = page.marked == "c")
    press(Hand.Backspace)
    check shown.await(proc(page: Page): bool = page.texts[0] == "ab cab ")
    press(Hand.Z, {Turn.Control})
    check shown.await(proc(page: Page): bool = page.texts[0] == "ab cab c")
    press(Hand.Tab)
    check shown.await(proc(page: Page): bool = page.marked == TEXTS[1])
    check shown.page.ends == "f"
    check EventKind.TextInput notin shown.passed  # Scene gets Control and Shift by themselves.


  test "the system sends text of keys while a field has the keyboard, and else keys alone":
    var shown = openShown()
    press(Hand.A)
    check shown.await(proc(page: Page): bool = true, EventKind.KeyUp)
    check EventKind.KeyDown in shown.passed and EventKind.TextInput notin shown.passed
    check not shown.window.handle.isTextInputActive
    press(Hand.Tab)
    check shown.await(proc(page: Page): bool = page.focused == 0)
    check shown.window.handle.isTextInputActive
    press(Hand.A)
    check shown.await(proc(page: Page): bool = page.texts[0] == "a")
    press(Hand.Escape)
    check shown.await(proc(page: Page): bool = page.focused == -1)
    check not shown.window.handle.isTextInputActive and shown.page.texts == TEXTS
    shown.passed.setLen(0)
    press(Hand.A)
    check shown.await(proc(page: Page): bool = true, EventKind.KeyUp)
    check EventKind.TextInput notin shown.passed


  test "the middle button pastes what was marked last, on Linux alone":
    var shown = openShown()
    shown.pointAt(50, 34)
    check shown.await(proc(page: Page): bool = page.told[0].press.is_over)
    click()
    click()
    check shown.await(proc(page: Page): bool = page.marked == WORD)
    shown.pointAt(215, 94)
    check shown.await(proc(page: Page): bool = page.told[1].press.is_over)
    click(2)
    check shown.await(proc(page: Page): bool = page.focused == 1)
    if defined(linux):
      check shown.await(proc(page: Page): bool = page.texts[1].count("Point") == 1)
    else:
      for _ in 1..10: discard shown.await(proc(page: Page): bool = true)
      check shown.page.texts[1] == TEXTS[1]


  test "a window that rests wakes as the caret blinks, and not for each event before":
    var shown = openShown()
    press(Hand.Tab)
    check shown.await(proc(page: Page): bool = page.focused == 0)
    press(Hand.Right)
    check shown.await(proc(page: Page): bool = page.marked == "")
    for is_dark in [true, false]:
      shown.settle
      var event: Event
      # Wait is for ten seconds, and caret ends it each half one.
      let begun = getTicks()
      while not shown.page.controls.isMoving:
        discard shown.page.controls.awaitEvent(shown.window, event, 10_000)
      check float(getTicks() - begun) / NANOSECONDS < 5
      shown.draw
      check (shown.page.told[0].caret.width == 0) == is_dark


  test "the caret is hidden while another window has the keyboard":
    var shown = openShown()
    press(Hand.Tab)
    check shown.await(proc(page: Page): bool = page.focused == 0)
    press(Hand.Right)
    check shown.await(proc(page: Page): bool = page.told[0].caret.width > 0)
    var other = openWindow("Other window of suite", SIZE)
    doAssert other.isSome, "Window must open; got `" & failure() & "`."
    other.get.show
    other.get.focus("Other window of suite")
    check shown.await(proc(page: Page): bool = page.controls.secondsRest(page.now).isNone)
    for _ in 1..3: check shown.await(proc(page: Page): bool = page.told[0].caret.width == 0)
    check shown.page.focused == 0  # Field keeps keyboard for when its window has that again.


  test "a key is named by what the layout of the person prints on it":
    # Each row holds place of key, what it prints, flags of other keys, and what it does to field.
    const num = MODIFIER_NUMPAD
    for (scancode, keycode, flags, marks) in [
      (Scancode.KeyQ, uint32('a'), 0x40'u16, "f 0,16"),  # French layout.
      (Scancode.KeyA, uint32('q'), 0x40'u16, "f 2,2"),
      (Scancode.KeyA, uint32('a'), 0x40'u16, "f 0,16"),
      (Scancode.Numpad4, 0x4000_005c'u32, 0'u16, "f 1,1"),
      (Scancode.Numpad4, 0x4000_005c'u32, num, "f 2,2"),
      (Scancode.Numpad7, 0x4000_005f'u32, 1'u16, "f 2,0"),
    ]:
      var shown = openShown()
      shown.page.act "focus f"
      for act in ["key Home", "key ArrowRight", "key ArrowRight"]: shown.page.act act
      var event: Event
      event.key = KeyboardEvent(
        scancode: uint32(ord(scancode)), keycode: keycode, is_down: true, modifiers: flags
      )
      event.kind = uint32(ord(EventKind.KeyDown))
      let is_taken = shown.page.controls.take(shown.window, event)
      shown.page.rest
      check (scancode, flags, shown.page.state) == (scancode, flags, marks & " 0 0 -")
      check is_taken == (keycode != uint32('q'))  # Program keeps Control with any other letter.


  test "letters under way stand in a window of the system beside the caret":
    var shown = openShown()
    press(Hand.Tab)
    check shown.await(proc(page: Page): bool = page.focused == 0)
    press(Hand.Right)
    check shown.await(proc(page: Page): bool = page.marked == "")
    shown.settle
    var
      area: Rect
      caret: cint
    check shown.window.handle.getTextInputArea(addr area, addr caret)
    let told = shown.page.told[0]
    check area == Rect(
      x: cint(told.caret.x), y: cint(told.caret.y), w: 1, h: cint(told.caret.height)
    )
