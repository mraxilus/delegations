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

import ../suites/[font_faces, letter_faces]
import ./[fields_page, hands, keys]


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
    page.told[i] =
      if i == 1:
        page.fields.text(page.controls, name, FRAMES[i], FACES, STYLE, page.texts[i], inset = INSET)
      else:
        page.fields.text(
          page.controls, name, FRAMES[i], FACES, STYLE, page.texts[i], inset = INSET,
          is_enabled = page.is_enabled, bytes_most = page.bytes_most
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


proc place(page: var Page; field, start: int; caret = -1; slide = 0) =
  ## Give field keyboard, and put its caret and its slide where row of page had them.
  page.controls.focus(NAMES[field])
  page.rest
  let rank = page.told[field].rank
  (page.fields.kept[rank].caret.typed.start, page.fields.kept[rank].caret.typed.caret) =
    (start, if caret < 0: start else: caret)
  page.fields.kept[rank].caret.slide = float(slide)


func shown(page: Page, field: int): string =
  ## Write text of field with its caret, or with brackets around what is marked.
  let
    typed = page.fields.kept[page.told[field].rank].caret.typed
    text = page.texts[field]
    (first, last) = (min(typed.start, typed.caret), max(typed.start, typed.caret))
  if first == last: text[0..<first] & "|" & text[first..^1]
  else: text[0..<first] & "[" & text[first..<last] & "]" & text[last..^1]


proc strike(page: var Page, name: string) =
  ## Press key and let it go, with those that change it before its name.
  let (key, modifiers) = name.toKeys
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


proc readMarked(): string =
  ## Read what was marked last in any window.
  let text = getMarkedText()
  result = $text
  freeText text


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


  test "a run of typing ends where the caret goes elsewhere, and at each key but a small arrow":
    when defined(windows): skip()  # Words end elsewhere there.
    else:
      for (at, key, left, undone) in RUNS:
        var page = initPage()
        page.texts[0] = if at == "inside": "abxy" else: "ab"
        page.rest
        page.place(0, if at == "start": 0 else: 2)
        page.act "type c"
        if at == "start": page.act "key Backspace"
        page.act "key " & key
        check (at, key, page.shown(0)) == (at, key, left)
        page.act "type e"
        page.act "key Control+z"
        check (at, key, page.shown(0)) == (at, key, undone)


  test "what erases marks begins a step of undo, and what joins that step is as on the page":
    for (acts, first, second) in [
      # Each row holds keys after `abcd|`, and what each of two undoes gives back.
      (@["key Delete", "key Backspace"], "abc|", "abc[d]"),
      (@["key Backspace", "key Backspace"], "abc[d]", "abc[d]"),
      (@["key Delete", "type e"], "abc[d]", "abc[d]"),
      (@["key Backspace", "type e"], "abc[d]", "abc[d]"),
      (@["key Control+Backspace", "type e"], "abc|", "abc[d]"),
      (@["key Control+Delete", "type e"], "abc|", "abc[d]"),
      (@["key Control+x", "type e"], "abc|", "abc[d]"),
      (@["type e", "key Backspace"], "abce|", "abc[d]"),
    ]:
      var page = initPage()
      page.texts[0] = "abcd"
      page.rest
      page.place(0, 4)
      for act in "key Shift+ArrowLeft" & acts: page.act act
      for undone in [first, second]:
        page.act "key Control+z"
        check (acts, page.shown(0)) == (acts, undone)


  test "a text slides as far as its caret needs, and back where it got shorter":
    when defined(windows): skip()  # Words end elsewhere there.
    else:
      let window = startClipboard()
      for (start, caret, slide, act, slide_after) in SLIDES:
        setClipboardText("zz")
        var page = initPage()
        page.rest
        page.place(1, start, caret, slide)
        page.act act
        checkpoint $(start, caret, slide, act)
        check round(28 - page.told[1].x) == float(slide_after)
      discard window


  test "marks go on by words after a second press, until something changes":
    when defined(windows): skip()  # Words end elsewhere there.
    else:
      for (acts, state) in [
        (@["press 88 94 2", "extend 47 94"], "g 9,0"),
        (@["press 88 94 2", "key Control+Shift+z", "extend 47 94"], "g 9,0"),
        (@["press 88 94 2", "key Shift+ArrowRight", "extend 47 94"], "g 4,2"),
        (@["press 66 94 3", "extend 145 94"], "g 0,47"), (@["words 125 94 107"], "g 10,15"),
        # Key that moves ends it also where it found no way to go, but for small arrow.
        (@["press 168 34 2", "extend 60 34"], "f 16,0"),
        (@["press 168 34 2", "key Shift+ArrowRight", "extend 60 34"], "f 16,0"),
        (@["press 168 34 2", "key Control+c", "extend 60 34"], "f 16,0"),
        (@["press 168 34 2", "key Shift+End", "extend 60 34"], "f 15,4"),
        (@["press 168 34 2", "key Control+Shift+ArrowRight", "extend 60 34"], "f 15,4"),
        (@["press 60 34 3", "key Shift+ArrowRight", "extend 60 34"], "f 0,16"),
        (@["press 60 34 3", "key Control+z", "extend 60 34"], "f 0,16"),
        (@["press 60 34 3", "key Shift+ArrowDown", "extend 60 34"], "f 0,4"),
        (@["press 60 34 3", "key Control+a", "extend 60 34"], "f 0,4"),
        (@["press 60 34 3", "select f", "extend 60 34"], "f 0,4"),
      ]:
        var page = initPage()
        page.rest
        for act in acts: page.act act
        check (acts, page.state) == (acts, state & " 0 0 -")


  test "a key that comes during a drag leaves marks to go on from, or a caret that goes along":
    when defined(windows): skip()  # Words end elsewhere there.
    else:
      let window = startClipboard()
      # Each row gives count of presses at 115, then key, text of program or place of pointer, each
      #     with marks after it. Page did so, 2027-01-01.
      for (count, steps) in [
        (2, @[("", "10,15"), ("120", "10,15"), ("ArrowLeft", "10,10"), ("150", "15,15"),
          ("160", "17,17")]),
        (2, @[("", "10,15"), ("ArrowLeft", "10,10"), ("90", "8,8"), ("116", "11,11"),
          ("150", "11,15")]),
        (2, @[("", "10,15"), ("ArrowRight", "15,15"), ("160", "17,17")]),
        (1, @[("150", "11,15"), ("ArrowLeft", "11,11"), ("160", "11,17"), ("116", "11,11"),
          ("150", "11,15")]),
        (1, @[("ArrowLeft", "10,10"), ("ArrowRight", "11,11"), ("150", "11,15")]),
        (1, @[("X", "12,12"), ("150", "15,15"), ("160", "16,16")]),
        (1, @[("X", "12,12"), ("ArrowLeft", "11,11"), ("150", "11,15")]),
        (3, @[("", "0,47"), ("ArrowLeft", "0,0"), ("150", "15,15"), ("160", "17,17")]),
        (3, @[("150", "0,47"), ("X", "1,1"), ("160", "1,1")]),
        (1, @[("150", "11,15"), ("Shift+ArrowLeft", "11,14"), ("160", "11,17")]),
        (1, @[("150", "11,15"), ("Control+c", "11,15"), ("160", "11,17")]),
        (1, @[("150", "11,15"), ("Control+a", "0,47"), ("160", "0,17")]),
        (1, @[("150", "11,15"), ("=short", "5,5"), ("60", "5,4")]),
        (1, @[("150", "11,15"), ("=a", "1,1"), ("60", "1,1")]),
        # Key that erases leaves drag as it was: it goes on from caret, or carries that along.
        (1, @[("60", "11,4"), ("Backspace", "4,4"), ("150", "4,16"), ("30", "4,0")]),
        (1, @[("60", "11,4"), ("Delete", "4,4"), ("Delete", "4,4"), ("60", "4,4"),
          ("170", "4,17")]),
        (1, @[("60", "11,4"), ("Control+x", "4,4"), ("Enter", "4,4"), ("150", "4,16")]),
        (1, @[("60", "11,4"), ("Control+Backspace", "4,4"), ("150", "4,16")]),
        (1, @[("60", "11,4"), ("Backspace", "4,4"), ("150", "4,16"), ("60", "4,4"),
          ("170", "18,18")]),
        (1, @[("60", "11,4"), ("Backspace", "4,4"), ("150", "4,16"), ("ArrowLeft", "4,4"),
          ("30", "0,0")]),
        (1, @[("60", "11,4"), ("X", "5,5"), ("Backspace", "4,4"), ("150", "16,16")]),
        (1, @[("60", "11,4"), ("Backspace", "4,4"), ("X", "5,5"), ("150", "16,16")]),
        (1, @[("60", "11,4"), ("Backspace", "4,4"), ("Control+z", "11,4"), ("Backspace", "4,4"),
          ("150", "4,16")]),
        (1, @[("Backspace", "10,10"), ("60", "4,4"), ("170", "18,18")]),
        (1, @[("Delete", "11,11"), ("60", "11,4")]),
        (1, @[("150", "11,15"), ("Control+v", "13,13"), ("60", "4,4")]),
        (2, @[("", "10,15"), ("Backspace", "10,10"), ("60", "10,4"), ("170", "10,19")]),
      ]:
        setClipboardText("zz")
        var page = initPage()
        page.rest
        page.now += SECONDS_APART
        for i in 1..count:
          page.give page.controls.takeButtonDown(ButtonMouse.Left, 115, 94, page.now)
          if i < count: page.give page.controls.takeButtonUp(ButtonMouse.Left, 115, 94, page.now)
        page.rest
        for i, (step, marks) in steps:
          if step == "": discard
          elif step[0].isDigit: page.give page.controls.takeMotion(step.parseFloat, 94, page.now)
          elif step[0] == '=': page.texts[1] = step[1..^1]
          elif step.len == 1: page.write step
          else: page.strike step
          page.rest
          let typed = page.fields.kept[page.told[1].rank].caret.typed
          check (count, steps, i, $typed.start & "," & $typed.caret) == (count, steps, i, marks)
      # Text that slid since counts as it stands under press now.
      var page = initPage()
      page.rest
      page.now += SECONDS_APART
      page.give page.controls.takeButtonDown(ButtonMouse.Left, 115, 94, page.now)
      for (step, marks) in [
        ("150", "11,15 0 0"), ("End", "47,47 0 181"), ("160", "41,41 0 181"),
        ("115", "34,34 0 181"), ("150", "34,39 0 181"),
      ]:
        if step[0].isDigit: page.give page.controls.takeMotion(step.parseFloat, 94, page.now)
        else: page.strike step
        page.rest
        check (step, page.state) == (step, "g " & marks & " -")
      discard window


  test "presses in row with Shift keep their marks, and third one marks all":
    when defined(windows): skip()  # Words end elsewhere there.
    else:
      # Each row gives marks before, place of presses, marks after each, and after move of 50.
      for (start, caret, x, marks, moved) in [
        (12, 12, 60, @["12,4", "12,4"], "12,11"), (2, 2, 140, @["2,14", "2,14"], "2,21"),
        (4, 9, 60, @["4,4", "4,9"], "4,15"), (4, 9, 75, @["4,6", "4,6"], "4,12"),
        (9, 4, 60, @["9,4", "9,4"], "9,11"), (12, 12, 75, @["12,6", "12,6", "0,47"], "0,47"),
        (4, 9, 60, @["4,4", "4,9", "0,47"], "0,47"),
      ]:
        var page = initPage()
        page.rest
        page.place(1, start, caret)
        page.now += SECONDS_APART
        for i, expected in marks:
          if i > 0: page.give page.controls.takeButtonUp(ButtonMouse.Left, float(x), 94, page.now)
          page.give page.controls.takeButtonDown(
            ButtonMouse.Left, float(x), 94, page.now, {Modifier.Shift}
          )
          page.rest
          check (start, caret, x, i, page.state) ==
              (start, caret, x, i, "g " & expected & " 0 0 -")
        page.give page.controls.takeMotion(float(x + 50), 94, page.now)
        page.rest
        check (start, caret, x, page.state) == (start, caret, x, "g " & moved & " 0 0 -")


  test "marks follow each stop of a drag, and keep their caret on the side where it was last":
    when defined(windows): skip()  # Words end elsewhere there.
    else:
      for row in DRAGS.strip.splitLines:
        let
          cells = row.split(" | ")
          presses = cells[0].split(' ')
          (count, first) = (presses[0].parseInt, presses[1].parseFloat)
          stops = cells[1].split(' ').mapIt(it.parseFloat)
        var page = initPage()
        page.rest
        page.now += SECONDS_APART
        for i in 1..count:
          page.give page.controls.takeButtonDown(ButtonMouse.Left, first, 94, page.now)
          if i == count: break
          page.give page.controls.takeButtonUp(ButtonMouse.Left, first, 94, page.now)
        for i, marks in cells[2].split(' ').toSeq:
          if i > 0: page.give page.controls.takeMotion(stops[i-1], 94, page.now)
          page.rest
          check (row, i, page.state) == (row, i, "g " & marks & " 0 0 -")


  test "a drag by words that comes back to the end of the text has its caret there":
    for (x, state) in [(139.0, "f 16,15"), (140.0, "f 15,16"), (190.0, "f 15,16")]:
      var page = initPage()
      page.rest
      page.now += SECONDS_APART
      for i in 1..2:
        page.give page.controls.takeButtonDown(ButtonMouse.Left, 168, 34, page.now)
        if i == 1: page.give page.controls.takeButtonUp(ButtonMouse.Left, 168, 34, page.now)
      for place in [60.0, x]:
        page.give page.controls.takeMotion(place, 34, page.now)
        page.rest
      check (x, page.state) == (x, state & " 0 0 -")


  test "a text slides by whole pixels, where it ends at the edge of its field too":
    for (text, slide) in EDGES:
      var page = initPage()
      page.texts[1] = text
      page.rest
      page.place(1, 0)
      page.act "key End"
      check (text, 28 - page.told[1].x) == (text, float(slide))


  test "the middle and the right button keep marks that they go down on":
    when not defined(linux): skip()  # No other system pastes by middle button.
    else:
      let window = startClipboard()
      for (button, x, marks, held, text) in PRESSES:
        var page = initPage()
        page.rest
        page.place(0, marks[0], marks[1])
        setMarkedText("PP")
        let button = if button == "middle": ButtonMouse.Middle else: ButtonMouse.Right
        page.now += SECONDS_APART
        discard page.controls.takeButtonDown(button, float(x), 34, page.now)
        page.rest
        let typed = page.fields.kept[page.told[0].rank].caret.typed
        check (x, marks, (typed.start, typed.caret)) == (x, marks, held)
        discard page.controls.takeButtonUp(button, float(x), 34, page.now)
        page.rest
        checkpoint $(button, x, marks)
        check page.shown(0) == text
      # Same holds where text slid, which takes place of pointer along.
      for (x, text) in [
        (60, "The quick brown fPP|ox, jumped over 3.14 lazy dogs"),
        (120, "The quick brown fox, jumPP|ped over 3.14 lazy dogs"),
        (180, "The quick brown fox, jumped overPP| 3.14 lazy dogs"),
      ]:
        var page = initPage()
        page.rest
        page.place(1, 10, 32, slide = 100)
        setMarkedText("PP")
        page.act "middle " & $x & " 94"
        check (page.shown(1), page.told[1].x) == (text, -72.0)
      # Marks that program made are for no other window, and those of person are.
      var page = initPage()
      page.rest
      page.controls.focus("f", is_marking = true)
      page.rest
      check readMarked() == "PP"
      page.act "key Tab"
      check readMarked() == TEXTS[1]
      discard window


  test "the middle button pastes where it went down, wherever it lifts":
    when not defined(linux): skip()  # No other system pastes by middle button.
    else:
      # Each row gives marks before, where button went down, moved and lifted, and text then.
      let window = startClipboard()
      for (marks, x, stops, text) in [
        ((16, 16), 50, @[(100, 34)], "PoiPP|nt a, b and c"),
        ((16, 16), 190, @[(50, 34)], "Point a, b and cPP|"),
        ((16, 16), 50, @[(300, 200)], "PoiPP|nt a, b and c"),
        ((0, 5), 50, @[(100, 34)], "PP| a, b and c"),
        ((0, 5), 50, @[(50, 35)], "PP| a, b and c"),
        ((0, 5), 100, @[(50, 34)], "Point a, bPP| and c"),
        ((0, 5), 50, @[(300, 200)], "PP| a, b and c"),
        ((0, 5), 50, @[(80, 34), (50, 34)], "PoiPP|nt a, b and c"),
        ((0, 16), 50, @[(190, 34)], "PP|"),
      ]:
        var page = initPage()
        page.rest
        page.place(0, marks[0], marks[1])
        setMarkedText("PP")
        page.press(
          float(x), 34, button = ButtonMouse.Middle, to = stops.mapIt((float(it[0]), float(it[1])))
        )
        page.rest
        check (marks, x, stops, page.shown(0)) == (marks, x, stops, text)
      discard window


  test "other windows hear of marks as a drag makes them, and of those that undo brings back":
    when not defined(linux): skip()  # No other system keeps what was marked last.
    else:
      let window = startClipboard()
      setMarkedText("pp")
      var page = initPage()
      page.rest
      page.now += SECONDS_APART
      page.give page.controls.takeButtonDown(ButtonMouse.Left, 100, 94, page.now)
      for x in [60.0, 150.0]:
        page.give page.controls.takeMotion(x, 94, page.now)
        page.rest
        check page.marked.len > 0
        check readMarked() == page.marked
      # Drag that ends where it began marks nothing, and leaves them what it marked on its way.
      let marked = page.marked
      page.give page.controls.takeMotion(100, 94, page.now)
      page.give page.controls.takeButtonUp(ButtonMouse.Left, 100, 94, page.now)
      page.rest
      check (page.marked, readMarked()) == ("", marked)
      # Undo leads to other field here, and gives back marks that letter stood for.
      page.act "press 50 34 2"
      page.act "type Q"
      page.act "press 35 94 2"
      check readMarked() == "The"
      page.act "key Control+z"
      check (page.shown(0), readMarked()) == ("[Point] a, b and c", "Point")
      # Same marks count again once other ones came between, and copy of them does not.
      for (act, last) in [
        ("press 35 94 2", "The"), ("press 50 34 2", "Point"), ("key Tab", TEXTS[1]),
        ("key Shift+Tab", TEXTS[0]), ("key Tab", TEXTS[1]),
      ]:
        page.act act
        check (act, readMarked()) == (act, last)
      setMarkedText("other window")
      for act in ["key Control+c", "key Shift+ArrowRight"]: page.act act
      check readMarked() == "other window"
      discard window


  test "presses pair where they come soon and near each other, and a fourth one begins anew":
    for (seconds, x, y, marked) in [
      (0.49, 2.0, 2.0, WORD), (0.5, -2.0, -2.0, WORD), (0.51, 0.0, 0.0, ""),
      (0.1, 2.5, 0.0, ""), (0.1, 0.0, -2.5, ""),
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
    for i, marked in ["", WORD, TEXTS[0], "", WORD, TEXTS[0], ""]:
      page.press(50, 34)
      page.now -= SECONDS_APART  # Next press comes at once.
      page.rest
      check (i, page.marked) == (i, marked)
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
      ("type d", "", 3), ("press 50 154 1", "f", 3), ("press 50 34 1", "", 3), ("type e", "", 3),
      ("write f new", "", 3), ("key Tab", "f", 3), ("key Shift+Tab", "", 3), ("type e", "", 3),
      # Text that stood as before when program wrote it ends nothing.
      ("key Control+z", "", 3), ("write f newer", "", 3), ("key Tab", "", 3),
    ]:
      page.act act
      check (act, page.ends, page.enters) == (act, ends, enters)


  test "a field that somebody entered, changed and left between two frames tells of that":
    for last in ["key Tab", "key Shift+Tab"]:
      var page = initPage()
      page.rest
      discard page.controls.takeButtonDown(ButtonMouse.Left, 28, 34, page.now)
      discard page.controls.takeLetters("x")
      discard page.controls.takeButtonUp(ButtonMouse.Left, 28, 34, page.now)
      let (key, modifiers) = last[4..^1].toKeys
      discard page.controls.takeKeyDown(key, modifiers)
      page.frame
      check (last, page.texts[0], page.ends) == (last, "x" & TEXTS[0], "f")
      page.rest
      check (last, page.ends) == (last, "f")
    # Text that undo brought waits for keyboard, which its field gets later.
    var page = initPage()
    page.rest
    for act in ["press 28 34 1", "type x", "press 50 94 1", "key Control+z"]: page.act act
    check page.texts[0] == TEXTS[0] and page.focused == 0 and page.ends == ""


  test "a reader writes a text whole, as an act that is done, and leaves the keyboard where it is":
    # Page did so to field of number, which alone takes text of reader on Linux.
    for is_focused in [false, true]:
      var page = initPage()
      page.rest
      page.act if is_focused: "press 50 34 1" else: "press 50 94 1"
      page.act "type b"
      for (text, stated, is_told) in [
        ("señal", "señal", true), ("señal", "señal", false), ("", "", true),
        ("two\nlines", "two lines", true), ("x\0y", "x", true),
      ]:
        (page.ends, page.is_changed) = ("", false)
        page.controls.write("f", text)
        check page.controls.isAnswering  # Save button that reader presses next has to have it.
        page.rest
        checkpoint $is_focused & " " & text
        check page.texts[0] == stated
        check page.is_changed == is_told and page.ends == (if is_told: "f" else: "")
        check page.focused == (if is_focused: 0 else: 1)
        check (page.told[0].start, page.told[0].until) == (stated.len, stated.len)
      # Undo passes it by, and can lead to other field. Person goes on after its end.
      page.act "focus f"
      page.act "key Control+z"
      check page.texts == ["x", TEXTS[1]]
      page.act "focus f"
      page.act "key End"
      page.act "type z"
      check page.texts[0] == "xz"
      page.act "key Tab"
      check page.ends == "f"


  test "a reader that writes during edits ends them, and a field takes what it has room for":
    var page = initPage()
    page.bytes_most = 5
    page.rest
    page.act "press 28 34 3"
    page.act "type b"
    page.controls.write("f", "12345678")
    page.rest
    check page.texts[0] == "12345" and page.ends == "f"
    page.act "key Tab"
    check page.ends == ""
    page.controls.write("f", "123é")  # Letter of two bytes stands whole, or not at all.
    page.rest
    check page.texts[0] == "123é"
    page.controls.write("f", "1234é")
    page.rest
    check page.texts[0] == "1234"
    page.is_enabled = false
    page.rest
    page.controls.write("f", "other")
    page.controls.write("nobody", "other")
    page.rest
    check page.texts == ["1234", TEXTS[1]]


  test "a press that a reader asks for comes after the end of the edits that it ends":
    var page = initPage()
    page.rest
    page.act "press 50 34 1"
    discard page.controls.takeLetters("b")
    page.controls.click("button")
    var (ended, pressed) = (0, 0)
    for i in 1..FRAMES_MOST:
      page.ends = ""
      page.frame
      if page.ends == "f": ended = i
      if page.button.is_pressed: pressed = i
    check (ended, pressed) == (3, 5)  # Free frame follows each one that had acts.
    check page.button.is_focused and not page.button.is_ringed


  test "a field gives its text, and the bytes between which it is marked, to who says it aloud":
    var page = initPage()
    page.texts[0] = "a é z"
    page.rest
    check page.fields.shown(page.told[0]) == "a é z"
    page.act "focus f"
    for (act, start, until) in [
      ("key Home", 0, 0), ("key ArrowRight", 1, 1), ("key ArrowRight", 2, 2),
      ("key Shift+ArrowRight", 2, 4), ("key Shift+ArrowRight", 2, 5), ("key End", 6, 6),
      ("key Shift+Home", 6, 0), ("key Control+a", 0, 6),
    ]:
      page.act act
      check (act, page.told[0].start, page.told[0].until) == (act, start, until)
    page.act "type q"
    check page.fields.shown(page.told[0]) == "q" and page.told[0].until == 1
    let told = page.told[0]
    page.frame
    expect AssertionDefect: discard page.fields.shown(told)


  test "Enter with Shift ends edits as Enter does, and one with other keys is for the program":
    for (modifiers, is_taken) in [
      ({Modifier.Shift}, true), ({Modifier.Control}, false), ({Modifier.Alt}, false),
      ({Modifier.Shift, Modifier.Control}, false),
    ]:
      var page = initPage()
      page.rest
      for act in ["press 50 34 1", "type b"]: page.act act
      check (modifiers, page.controls.takeKeyDown(KeyControl.Enter, modifiers)) ==
          (modifiers, is_taken)
      page.rest
      check (modifiers, page.ends, page.enters) ==
          (modifiers, if is_taken: "f" else: "", if is_taken: 1 else: 0)


  test "a field that leaves while somebody edits it tells of that once":
    for (acts, is_cut) in [
      (@["type b"], true), (@["type b", "key Enter"], false), (@["key End"], false),
      (@["type b", "key Backspace"], false),
    ]:
      var page = initPage()
      page.rest
      page.act "press 50 34 1"
      for act in acts: page.act act
      check not page.fields.isEditCut(page.controls)
      page.is_standing = false
      page.frame
      check (acts, page.fields.isEditCut(page.controls)) == (acts, is_cut)
      page.frame
      check not page.fields.isEditCut(page.controls)
      # Last field of all tells it too.
      page = initPage()
      page.rest
      page.act "press 50 34 1"
      for act in acts: page.act act
      for expected in [is_cut, false]:
        page.now += SECONDS_FRAME
        page.controls.begin(400, page.now)
        page.controls.finish
        check (acts, page.fields.isEditCut(page.controls)) == (acts, expected)


  test "fields of one window refuse those of another, and an answer of an earlier frame":
    var (page, other) = (initPage(), initPage())
    page.rest
    let old = page.told[0]
    page.frame
    expect AssertionDefect: discard page.fields.line(old)
    expect AssertionDefect: discard page.fields.line(Field())
    check page.fields.line(page.told[0]).width > 0
    # Other window has drawn fewer frames, or as many.
    let count = page.fields.frame
    for i in 1..count:
      other.now += 0.001
      other.controls.begin(400, other.now)
      if i in [1, count]:
        expect AssertionDefect:
          discard page.fields.text(
            other.controls, "f", FRAMES[0], FACES, STYLE, other.texts[0], inset = INSET
          )
      other.controls.finish


  test "a program that empties its field at Enter loses no letter that comes right after":
    var
      (controls, fields) = (Controls(), Fields())
      (text, now) = ("", 0.0)
      lines: seq[string]
      ends = 0

    proc frame() =
      ## Lay field out once, as program does that runs each line it gets.
      now += SECONDS_FRAME
      controls.begin(float(SIZE.height), now)
      let field = fields.text(controls, "line", FRAMES[0], FACES, STYLE, text)
      if field.is_ended: inc ends
      if field.is_entered:
        lines.add text
        text = ""
      controls.finish

    frame()
    controls.focus("line")
    frame()
    for letter in "turn\nlace\nmove":  # Each comes at once, and frame only where it has to.
      if controls.isAnswering: frame()
      if letter == '\n': check controls.takeKeyDown(KeyControl.Enter)
      else: check controls.takeLetters([letter])
    frame()
    check lines == @["turn", "lace"] and text == "move" and ends == 2
    # Undo gives back what was typed since, and no line that ran.
    for _ in 1..2:
      discard controls.takeKeyDown(KeyControl.Z, {Modifier.Control})
      frame()
    check text == ""


  test "Escape gives back the text that a field had, and leaves it":
    var page = initPage()
    page.rest
    for act in ["press 50 34 1", "type bcd", "key Escape"]: page.act act
    check page.texts == TEXTS and page.is_changed and page.ends == ""
    let typed = page.fields.kept[page.told[0].rank].caret.typed
    check (typed.start, typed.caret) == (TEXTS[0].len, TEXTS[0].len)
    check page.focused == -1 and not page.controls.isTyping
    # Undo finds nothing of it, in other field either.
    for act in ["press 50 94 1", "key Control+z"]: page.act act
    check page.texts == TEXTS and page.focused == 1
    # Text that was told of already stays.
    for act in ["press 50 34 1", "key End", "type b", "key Enter", "type c", "key Escape"]:
      page.act act
    check page.texts[0] == TEXTS[0] & "b"
    # Text that program wrote meanwhile stays too, and so does all that stood before it.
    for acts in [@["write f other"], @["write f other", "type !"]]:
      page = initPage()
      page.rest
      for act in @["press 50 34 1", "type bcd"] & acts & @["key Escape"]: page.act act
      check (acts, page.texts[0]) == (acts, "other") and page.focused == -1


  test "fields of one name stand apart by their index, also where one of them leaves":
    var
      controls: Controls
      fields: Fields
      texts = @["one", "two", "three"]
      now = 1.0

    template frames() =
      ## Draw each field until it answered.
      for _ in 1..3:
        now += SECONDS_FRAME
        controls.begin(400, now)
        for i in 0..<texts.len:
          discard fields.text(
            controls, "item", (20.0, 20.0 + 40 * float(i), 200.0, 28.0), FACES, STYLE, texts[i],
            index = i
          )
        controls.finish

    frames
    for (i, letter) in [(1, "b"), (0, "a"), (1, "c")]:
      controls.focus("item", i)
      frames
      check controls.takeLetters(letter)
      frames
    check texts == ["onea", "twobc", "three"]
    for expected in [["onea", "twob", "three"], ["one", "twob", "three"], ["one", "two", "three"]]:
      check controls.takeKeyDown(KeyControl.Z, {Modifier.Control})
      frames
      check texts == expected
    # Second one becomes third as first one goes, so Escape gives it no text of old second one.
    controls.focus("item", 1)
    frames
    check controls.takeLetters("X")
    frames
    texts.delete 0
    frames
    check controls.takeKeyDown(KeyControl.Escape)
    frames
    check texts == ["twoX", "three"]


  test "a frame that an error ended keeps what a person typed, and answers nothing twice":
    for is_declared in [false, true]:
      var page = initPage()
      page.rest
      for act in ["press 50 34 1", "type ab", "key ArrowLeft"]: page.act act
      for letter in ["X", "Y"]:
        check page.controls.takeLetters(letter)
        # Frame breaks off before program calls `finish`: before its first field, or after that one.
        page.now += SECONDS_FRAME
        page.controls.begin(400, page.now)
        if is_declared:
          discard page.fields.text(
            page.controls, "f", FRAMES[0], FACES, STYLE, page.texts[0], inset = INSET
          )
      page.rest
      check (is_declared, page.shown(0)) == (is_declared, "PoiaXY|bnt a, b and c")
      page.act "key Enter"
      check (is_declared, page.ends, page.enters) == (is_declared, "f", 1)
      page.act "key Control+z"
      check (is_declared, page.shown(0)) == (is_declared, "Poia|bnt a, b and c")
      # Enter waits too, and is answered once.
      check page.controls.takeKeyDown(KeyControl.Enter)
      page.controls.begin(400, page.now)
      page.rest
      check (is_declared, page.enters) == (is_declared, 2)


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
        let (key, modifiers) = words[1].toKeys
        discard page.controls.takeKeyDown(key, modifiers)
      else:
        discard page.controls.takeButtonDown(
          ButtonMouse.Left, words[1].parseFloat, words[2].parseFloat, page.now
        )
      check (act, page.controls.isAnswering) == (act, is_answering)
      check page.controls.isMoving
      page.rest
      check not page.controls.isAnswering


  test "marks end with the button that made them, and with the keyboard of their field":
    var page = initPage()
    page.rest
    page.act "drag 94 34 67"
    check page.state == "f 10,5 0 0 -"
    discard page.controls.takeMotion(30, 34, page.now)
    page.rest
    check page.state == "f 10,5 0 0 -" and not page.told[0].press.is_held
    # Tab takes keyboard while button is down.
    discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    page.frame
    check page.told[0].press.is_held
    page.give page.controls.takeKeyDown(KeyControl.Tab)
    page.give page.controls.takeMotion(100, 34, page.now)
    page.rest
    check page.state == "g 0,47 0 0 -"
    page.give page.controls.takeButtonUp(ButtonMouse.Left, 100, 34, page.now)
    page.rest
    check page.state == "g 0,47 0 0 -"
    # Field that leaves takes its drag along, so other one marks nothing by it.
    page = initPage()
    page.rest
    page.give page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
    page.rest
    page.is_standing = false
    page.rest
    page.controls.focus("g")
    page.rest
    page.give page.controls.takeMotion(100, 94, page.now)
    page.rest
    check page.state == "g 47,47 0 181 -"
    # Tab that comes back to field which stands alone marks nothing.
    page = initPage()
    page.now = 1
    for i in 1..8:
      page.now += SECONDS_FRAME
      page.controls.begin(400, page.now)
      page.told[0] = page.fields.text(
        page.controls, "f", FRAMES[0], FACES, STYLE, page.texts[0], inset = INSET
      )
      page.controls.finish
      if i in [1, 5]: discard page.controls.takeKeyDown(KeyControl.Tab)
      if i == 3: discard page.controls.takeKeyDown(KeyControl.Right)
    check page.shown(0) == TEXTS[0] & "|"


  test "a key that writes does nothing more, and none works with keys that it does not know":
    setClipboardText("zz")
    for (keys, modifiers, is_taken) in [
      (@[KeyControl.A, KeyControl.C, KeyControl.V, KeyControl.X, KeyControl.Y, KeyControl.Z,
        KeyControl.Letter, KeyControl.Space], {}, true),
      (@[KeyControl.A, KeyControl.C, KeyControl.V, KeyControl.X, KeyControl.Y, KeyControl.Z,
        KeyControl.Letter, KeyControl.Space], {Modifier.Shift}, true),
      (@[KeyControl.A, KeyControl.C, KeyControl.X, KeyControl.Y, KeyControl.Delete],
        {Modifier.Control, Modifier.Shift}, false),
      (@[KeyControl.Escape, KeyControl.Insert, KeyControl.PageUp, KeyControl.PageDown,
        KeyControl.Other], {Modifier.Shift}, false),
      (@[KeyControl.Insert, KeyControl.Other, KeyControl.PageDown], {}, false),
      (@[KeyControl.Enter, KeyControl.Escape, KeyControl.Tab], {Modifier.Control}, false),
      (@[KeyControl.Left, KeyControl.Home, KeyControl.Backspace, KeyControl.V], {Modifier.Alt},
        false),
    ]:
      for key in keys:
        # Shift with Insert pastes, and each other one here leaves field as it was.
        if key == KeyControl.Insert and modifiers == {Modifier.Shift}: continue
        var page = initPage()
        page.rest
        page.place(0, 2, 5)
        let taken = page.controls.takeKeyDown(key, modifiers)
        page.rest
        check (key, modifiers, taken) == (key, modifiers, is_taken)
        check (key, modifiers, page.shown(0)) == (key, modifiers, "Po[int] a, b and c")
        check (key, modifiers, page.enters, page.focused) == (key, modifiers, 0, 0)


  test "a key that is held goes on, but for Enter and Escape":
    var page = initPage()
    page.rest
    page.place(0, 5)
    for is_repeated in [false, true, true]:
      for key in [KeyControl.Left, KeyControl.Enter]:
        if page.controls.isAnswering: page.frame
        check page.controls.takeKeyDown(key, is_repeated = is_repeated)
    page.rest
    check page.shown(0) == "Po|int a, b and c" and page.enters == 1
    # Sign that Control makes of letter is no text.
    for text in ["\x01", "\x1b", "\x7f", ""]: check page.controls.takeLetters(text)
    page.rest
    check page.texts == TEXTS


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
    page.now = start + 0.7
    page.frame
    check page.told[0].caret.width == 0
    page.act "key ArrowLeft"  # Each act shows it anew.
    check page.told[0].caret.width == 1
    let rest = page.controls.secondsRest(page.now)
    check rest.isSome and rest.get > 0.4 and rest.get <= 0.5
    check abs(page.controls.secondsRest(page.now + 0.2).get - rest.get + 0.2) < 1e-9
    page.controls.wake(page.now + rest.get - 0.01)
    check not page.controls.isMoving
    page.controls.wake(page.now + rest.get + 0.01)
    check page.controls.isMoving
    page.now += rest.get
    page.frame
    check page.told[0].caret.width == 0 and not page.controls.isMoving
    # So does program that gives keyboard to other field.
    page.controls.focus("g")
    page.frame
    page.frame
    check page.told[1].caret.width == 1 and page.controls.secondsRest(page.now).get > 0.4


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
    # Caret stands inside room at both ends: Chromium 159 put it at 28 and at 211, 2027-01-01.
    page.act "press 28 94 1"
    check page.told[1].caret.x == 28
    page.act "key End"
    check page.told[1].caret.x == 211 and page.told[1].x == -153
    # Text that slid takes both along.
    page.act "key Home"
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
      (225.0, 94.0, 33.0), (300.0, 94.0, 108.0), (210.0, 70.0, 18.0), (210.0, 300.0, 18.0),
      (150.0, 300.0, 0.0),
    ]:
      var page = initPage()
      page.rest
      page.give page.controls.takeButtonDown(ButtonMouse.Left, 100, 94, page.now)
      discard page.controls.takeMotion(x, y, page.now)
      page.frame
      let slide = 28 - page.told[1].x
      check page.controls.isMoving or pixels == 0
      for _ in 1..3: page.frame
      check (x, y, abs(28 - page.told[1].x - min(slide + 3 * pixels, 181.0)) < 1e-6) == (x, y, true)
      # It ends at end of text, and nothing moves from there on.
      for _ in 1..FRAMES_MOST: page.frame
      check (x, 28 - page.told[1].x) == (x, if pixels > 0: 181.0 else: 0.0)
      check not page.controls.isMoving
      # Marks go on to what pointer is over: to start of text over its line, and to end under it.
      #   On Windows, place along line alone says where.
      let
        typed = page.fields.kept[page.told[1].rank].caret.typed
        y_heeded = when defined(windows): 94.0 else: y
      check (x, y, typed.start) == (x, y, 9)
      if y_heeded < 80: check (x, y, typed.caret) == (x, y, 0)
      elif y_heeded > 108 or x > 220: check (x, y, typed.caret) == (x, y, 47)
      elif pixels > 0: check "lazy" in page.marked
      # Way back goes so too.
      discard page.controls.takeMotion(30, 94, page.now)
      for _ in 1..FRAMES_MOST: page.frame
      check page.told[1].x == 28
      check not page.controls.isMoving
    # Text that fits stands still, and so do its controls.
    for x in [20.5, 219.5]:
      var page = initPage()
      page.rest
      page.give page.controls.takeButtonDown(ButtonMouse.Left, 100, 34, page.now)
      discard page.controls.takeMotion(x, 34, page.now)
      page.rest
      check (x, page.told[0].x) == (x, 28.0)


  test "text stands still under a press at the edge of its field until the pointer marks something":
    # Each row gives count of presses at 32, places that pointer goes to then, marks that stay, and
    #     whether text slides. Chromium 159 did so on 2027-01-01.
    for (count, places, marks, is_sliding) in [
      (1, newSeq[float](), "24,24", false), (2, newSeq[float](), "21,27", false),
      (1, @[33.0, 32.0], "24,24", false), (1, @[40.0], "24,24", false), (1, @[46.0], "", true),
      (1, @[60.0, 32.0], "", true), (2, @[33.0], "", true),
    ]:
      var page = initPage()
      page.rest
      page.act "focus g"
      check page.told[1].x == -153
      page.now += SECONDS_APART
      for i in 1..count:
        page.give page.controls.takeButtonDown(ButtonMouse.Left, 32, 94, page.now)
        if i < count: page.give page.controls.takeButtonUp(ButtonMouse.Left, 32, 94, page.now)
      page.rest
      for x in places:
        page.give page.controls.takeMotion(x, 94, page.now)
        page.frame
      for _ in 1 .. 2 * FRAMES_MOST: page.frame
      check not page.controls.isMoving
      check (count, places, page.told[1].x == -153) == (count, places, not is_sliding)
      if not is_sliding and not (defined(windows) and count == 2):  # Word ends elsewhere there.
        check (count, places, page.state) == (count, places, "g " & marks & " 0 181 -")
      # Press after that one starts anew.
      let slide = 28 - page.told[1].x
      page.give page.controls.takeButtonUp(ButtonMouse.Left, 32, 94, page.now)
      page.now += SECONDS_APART
      page.give page.controls.takeButtonDown(ButtonMouse.Left, 214, 94, page.now)
      page.rest
      check (count, places, 28 - page.told[1].x) == (count, places, slide)


  test "a second press on text that is marked leaves it so, and marks go on from there by letters":
    when defined(windows): skip()  # Words end elsewhere there.
    else:
      # Chromium 159 did so on 2027-01-01. Keys marked between both presses.
      for (key, marks, moved) in [
        ("Control+a", "0,16", "0,6"), ("Shift+End", "3,16", "3,6"), ("End", "0,5", "0,7"),
      ]:
        var page = initPage()
        page.rest
        page.now += SECONDS_APART
        page.give page.controls.takeButtonDown(ButtonMouse.Left, 50, 34, page.now)
        page.give page.controls.takeButtonUp(ButtonMouse.Left, 50, 34, page.now)
        page.strike key
        page.give page.controls.takeButtonDown(ButtonMouse.Left, 50, 34, page.now)
        page.rest
        check (key, page.state) == (key, "f " & marks & " 0 0 -")
        page.give page.controls.takeMotion(74, 34, page.now)
        page.rest
        check (key, page.state) == (key, "f " & moved & " 0 0 -")


  test "a pointer over the line of a text counts as at its start, and one under it as at its end":
    # Each row gives size of text, height of field, first and last pixel of its line from top of
    #     field, and where press at 100 and at 150 across put caret. Page did so, 2027-01-01.
    #   Browser on Windows goes by place along line alone, as switch of its habits showed here.
    for (size, height, first, last, start, place) in [
      (16.0, 28.0, 3, 24, 9, 15), (16.0, 40.0, 9, 30, 9, 15), (16.0, 22.0, 0, 21, 9, 15),
      (16.0, 16.0, -3, 18, 9, 15), (13.0, 24.0, 3, 20, 11, 19), (20.0, 28.0, 1, 27, 7, 13),
      (14.0, 27.0, 4, 22, 11, 18),
    ]:
      for (y, side) in [(first - 1, 0), (first, place), (last, place), (last + 1, 47)]:
        for is_drag in [false, true]:
          if not is_drag and (y < 0 or y >= int(height)): continue  # No field stands there.
          var
            controls: Controls
            fields: Fields
            text = TEXTS[1]
            style = STYLE
            now = 1.0
          style.size = size

          template frames() =
            ## Draw field until it answered.
            for _ in 1..3:
              now += SECONDS_FRAME
              controls.begin(400, now)
              discard fields.text(
                controls, "g", (20.0, 80.0, 200.0, height), FACES, style, text, inset = INSET
              )
              controls.finish

          # Press at 150 across, or drag there from 100.
          frames
          let middle = 80 + 0.5 * height
          if is_drag:
            discard controls.takeButtonDown(ButtonMouse.Left, 100, middle, now)
            controls.takeMotion(150, 80 + float(y), now)
          else: discard controls.takeButtonDown(ButtonMouse.Left, 150, 80 + float(y), now)
          frames
          let
            typed = fields.kept[0].caret.typed
            side = when defined(windows): place else: side
          check (size, height, y, is_drag, typed.start, typed.caret) ==
              (size, height, y, is_drag, if is_drag: start else: side, side)
    # Other buttons, press in row and press with Shift go by it too. Finger does not.
    for (act, state) in [
      ("press 150 82 2", "g 0,3"), ("press 150 105 2", "g 43,47"), ("extend 150 82", "g 0,0"),
      ("extend 150 105", "g 0,47"), ("right 150 82", "g 0,0"), ("right 150 104", "g 15,15"),
      ("right 150 105", "g 47,47"),
    ]:
      proc stateAfter(act: string): string =
        ## Do act on second field, whose caret stands at its start, and say what it left.
        var page = initPage()
        page.rest
        page.place(1, 0)
        page.act act
        page.state

      # Compare act with one on middle of line, where its place along that is all that counts.
      var words = act.split(' ')
      words[2] = "94"
      let stated = when defined(windows): words.join(" ").stateAfter else: state & " 0 0 -"
      check (act, act.stateAfter) == (act, stated)
    # Press with Shift in other field goes there, and marks from caret of that one. Page does not.
    var page = initPage()
    page.rest
    page.place(1, 4)
    page.act "focus f"
    page.act "extend 150 94"
    check page.state == "g 4,15 0 0 -"
    for y in [81.0, 94.0, 107.0]:
      var page = initPage()
      page.rest
      check page.controls.takeFingerDown(1, 150, y, page.now)
      check page.controls.takeFingerUp(1, 150, y, page.now + 0.05)
      page.rest
      check (y, page.state) == (y, "g 15,15 0 0 -")


  test "text that slides under the pointer goes on from where it stands, after a pause too":
    # Pointer leaves window or strip that slides text, or its button lifts, and comes back after
    #     second.
    for way in ["leaves", "moves inside", "lifts"]:
      var page = initPage()
      page.rest
      page.give page.controls.takeButtonDown(ButtonMouse.Left, 100, 94, page.now)
      discard page.controls.takeMotion(195, 94, page.now)
      for _ in 1..3: page.frame
      case way
      of "leaves": page.controls.takeLeave page.now
      of "moves inside": page.give page.controls.takeMotion(150, 94, page.now)
      else: page.give page.controls.takeButtonUp(ButtonMouse.Left, 195, 94, page.now)
      page.frame
      let slide = 28 - page.told[1].x
      check slide > 0
      page.now += 1
      if way == "lifts":
        page.give page.controls.takeButtonDown(ButtonMouse.Left, 160, 94, page.now)
      page.give page.controls.takeMotion(195, 94, page.now)
      page.frame
      check (way, 28 - page.told[1].x) == (way, slide)
      page.frame
      check abs(28 - page.told[1].x - slide - 3) < 1e-6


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
        let (key, modifiers) = words[1].toKeys
        discard page.controls.takeKeyDown(key, modifiers)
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
    # Program that allows more than build holds gets what that holds.
    page.bytes_most = 10 * BYTES_TYPED
    page.texts[0] = "a".repeat(BYTES_TYPED - 2)
    page.act "key End"
    page.act "type bcd"
    check page.texts[0] == "a".repeat(BYTES_TYPED - 2) & "b"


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


  test "acts that come between two frames are each done to what the one before it left":
    var page = initPage()
    page.rest
    page.place(0, 0)
    for _ in 1..2:
      check page.controls.takeLetters("bbb")
      discard page.controls.takeButtonDown(ButtonMouse.Left, 60, 34, page.now)
      discard page.controls.takeButtonUp(ButtonMouse.Left, 60, 34, page.now)
      page.now += SECONDS_APART
    check page.controls.takeLetters("X")
    page.rest
    # Pointer stands 32 pixels from start of text, and each `b` is 9.84 wide: so after third one.
    check page.shown(0) == "bbbX|bbbPoint a, b and c"


  test "a field of a font face that joins letters parts such a mark evenly":
    const (first, joined_wide) = (32, 896)  # Font face has one glyph for `fi`, of this width.
    let file = Built(
      units: 1024,
      ascent: 800,
      descent: 200,
      advances: newSeqWith(96, 512) & joined_wide,
      glyphs: outlined([@[(0, 0, true), (9, 9, true)]]) & newSeqWith(96, newSeq[uint8]()),
      letters: segmented([(first, 126, 1)]),
      others: @{
        "GSUB": layoutScripted(
          {"DFLT": @[0]},
          {"liga": @[0]},
          [lookup(4, joined([(letters: @[ord('f') - 31, ord('i') - 31], mark: 96)]))]
        )
      }
    ).build
    var
      faces: array[1, FontFace]
      (controls, fields, told) = (Controls(), Fields(), Field())
      text = "afib"
      places: seq[float]
    faces[0].read file
    for i in 0..6:
      controls.begin(400, SECONDS_FRAME * float(i))
      told = fields.text(
        controls, "f", (0.0, 0.0, 400.0, 60.0), faces, Style(size: 128), text, inset = 0
      )
      controls.finish
      if i >= 2: places.add told.caret.x
      if i == 0: controls.focus("f")
      else: discard controls.takeKeyDown(if i == 1: KeyControl.Home else: KeyControl.Right)
    check places == [0.0, 64.0, 120.0, 176.0, 240.0]  # `DejaVu Sans` in Chromium parts `fi` so.


  test "a field lays out its text anew only where something of it changed":
    var
      (controls, fields, told) = (Controls(), Fields(), Field())
      text = TEXTS[1]
      now = 0.0

    proc frame(width, size, scale: float; faces: openArray[FontFace]) =
      ## Draw field once; with no font face, any layout stops program.
      now += SECONDS_FRAME
      controls.begin(400, now, scale)
      told = fields.text(
        controls, "f", (0.0, 0.0, width, 28.0), faces, Style(size: size), text, inset = 0
      )
      controls.finish

    frame(184, 16, 1, FACES)
    controls.focus("f")
    for _ in 1..2: frame(184, 16, 1, FACES)
    discard controls.takeKeyDown(KeyControl.End)
    frame(184, 16, 1, FACES)
    check told.x == -181
    for _ in 1..3: frame(184, 16, 1, [])
    check told.x == -181
    frame(284, 16, 1, FACES)  # Wider one leaves no room behind end of text.
    check told.x == -81
    frame(284, 13, 1, FACES)
    check fields.line(told).size == 13 and told.x == -13
    frame(284, 13, 2, FACES)
    check fields.line(told).scale == 2
    text = "new"
    frame(284, 13, 2, FACES)
    check told.x == 0 and fields.line(told).letters.len == 3
    # Field with no room shows nothing, and goes on.
    frame(-4, 13, 2, FACES)
    check told.frame.width == 0


  test "pasted lines stand in one, and a full field takes what fits":
    let window = startClipboard()
    var page = initPage()
    page.texts = ["", ""]
    page.rest
    setClipboardText("one\ntwo\r\n\nthree\tfour\n")
    page.place(1, 0)
    page.act "key Control+v"
    check page.texts[1] == "one two  three\tfour"  # Chromium 159 did so, 2027-01-01.
    for (letter, count) in [("é", (BYTES_TYPED - 1) div 2), ("a", BYTES_TYPED - 1)]:
      setClipboardText(cstring(letter.repeat(2 * BYTES_TYPED)))
      page.act "key Control+a"
      page.act "key Control+v"
      check page.texts[1] == letter.repeat(count)
    discard window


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
    # Undo goes past steps of field that was away for one frame, which comes back as new one.
    page = initPage()
    page.rest
    for act in ["press 28 94 1", "type c", "press 28 34 1", "type b", "press 50 94 1"]:
      page.act act
    page.is_standing = false
    page.frame
    page.is_standing = true
    page.act "key Control+z"
    check page.texts == ["b" & TEXTS[0], TEXTS[1]] and page.focused == 1
    page.act "focus f"
    check page.shown(0) == "b" & TEXTS[0] & "|"


  test "undo leaves a grey field as it is, and goes past its step":
    # Page did so, 2027-01-01.
    var page = initPage()
    page.rest
    for act in ["press 28 94 1", "type c", "press 28 34 1", "type b", "press 28 94 1", "type d"]:
      page.act act
    page.is_enabled = false
    page.rest
    for text in ["cThe", "cThe", "The"]:
      page.act "key Control+z"
      check page.texts[0] == "b" & TEXTS[0] and page.texts[1].startsWith(text & " ")
      check page.focused == 1


  test "undo that gives a field the keyboard slides nothing":
    var page = initPage()
    page.rest
    page.place(1, TEXTS[1].len)
    for act in ["type b", "press 28 34 1", "key Control+z"]: page.act act
    check page.texts == TEXTS and page.state == "g 47,47 0 0 -"
    # Keyboard that program gives later does slide it.
    page.act "focus f"
    page.act "focus g"
    check page.state == "g 47,47 0 181 -"


  test "a run of typing ends as the field loses the keyboard, also where its caret stays":
    var page = initPage()
    page.texts[0] = "ab"
    page.rest
    for act in ["focus f", "type c", "blur", "focus f", "type e", "key Control+z"]: page.act act
    check page.shown(0) == "abc|"  # Chromium 159 did so, 2027-01-01.


  test "a finger puts the caret, and its second tap marks a word":
    var page = initPage()
    page.rest
    for marked in ["", WORD]:
      discard page.controls.takeFingerDown(1, 50, 34, page.now)
      check not page.controls.isTyping or marked != ""  # It counts as it lifts.
      discard page.controls.takeFingerUp(1, 50, 34, page.now)
      page.rest
      check page.focused == 0 and page.marked == marked
      check not page.fields.kept[0].caret.is_held
    # Finger beside field takes it, where both stand on one sheet.
    page = initPage()
    for _ in 1..2:
      page.now += SECONDS_FRAME
      page.controls.begin(float(SIZE.height), page.now)
      page.controls.sheet("sheet", (0.0, 0.0, 300.0, 300.0)): page.lay
      page.controls.finish
    discard page.controls.takeFingerDown(1, 50, 14, page.now)
    discard page.controls.takeFingerUp(1, 50, 14, page.now)
    check page.controls.isTyping
    # Finger that goes far marks nothing.
    page = initPage()
    page.rest
    discard page.controls.takeFingerDown(1, 50, 94, page.now)
    discard page.controls.takeFingerMotion(1, 120, 94, page.now)
    discard page.controls.takeFingerUp(1, 120, 94, page.now)
    page.rest
    check page.focused == -1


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
    # Caret that stands alone comes to middle of field, and marks slide nothing.
    #   Page did so at each of 191 places in four texts, 2027-01-01.
    const text = "Point a, b and Point a, b and the end"
    for (shown, start, caret, is_marking, slide) in [
      (TEXTS[1], 23, 23, false, 0), (TEXTS[1], 24, 24, false, 98), (TEXTS[1], 30, 30, false, 148),
      (TEXTS[1], 34, 34, false, 177), (TEXTS[1], 35, 35, false, 181),
      (TEXTS[1], 47, 47, false, 181), (text, 26, 26, false, 0), (text, 27, 27, false, 89),
      (text, 37, 37, false, 89), (TEXTS[1], 0, 47, false, 0), (TEXTS[1], 30, 20, false, 0),
      (TEXTS[1], 10, 47, false, 0), (TEXTS[1], 47, 25, false, 0), (TEXTS[1], 30, 30, true, 148),
      (TEXTS[1], 47, 47, true, 181), (TEXTS[1], 0, 47, true, 0), (TEXTS[1], 20, 30, true, 0),
    ]:
      page = initPage()
      page.texts[1] = shown
      page.rest
      page.place(1, start, caret)
      page.act "focus f"
      page.controls.focus("g", is_marking = is_marking)
      page.rest
      let marks = if is_marking: "0,47" else: $start & "," & $caret
      check (start, caret, is_marking, page.state) ==
          (start, caret, is_marking, "g " & marks & " 0 " & $slide & " -")
    # Field shows its ring after press too, where button does not.
    page.act "press 50 34 1"
    check page.told[0].press.is_ringed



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
    # System hears of field at once: as button goes down on it, and where program gives it keyboard.
    var event: Event
    event.button = MouseButtonEvent(button: uint8(ord(MouseButton.Left)), x: 50, y: 34)
    event.kind = uint32(ord(EventKind.MouseButtonDown))
    check shown.page.controls.take(shown.window, event)
    check shown.window.handle.isTextInputActive
    shown.page.controls.blur
    shown.settle
    check not shown.window.handle.isTextInputActive
    shown.page.controls.focus("g")
    shown.settle
    shown.draw
    check shown.window.handle.isTextInputActive
    shown.page.controls.blur
    shown.settle
    shown.draw
    shown.passed.setLen(0)
    press(Hand.A)
    check shown.await(proc(page: Page): bool = true, EventKind.KeyUp)
    check EventKind.TextInput notin shown.passed


  test "letters that come right after a program moved the keyboard go to the field that it named":
    for is_marking in [false, true]:
      for begun in ["focus f", "blur"]:
        var shown = openShown()
        shown.page.act begun
        shown.settle
        shown.page.controls.focus("g", is_marking = is_marking)
        var event: Event
        event.text = TextInputEvent(text: "new")
        event.kind = uint32(ord(EventKind.TextInput))
        pushEvent(addr event)
        check not shown.page.controls.takeEvent(shown.window, event)
        check not shown.page.controls.awaitEvent(shown.window, event, MILLISECONDS_ROUND)
        shown.draw
        check shown.await(proc(page: Page): bool = page.is_changed)
        check (begun, is_marking, shown.page.texts) ==
            (begun, is_marking, [TEXTS[0], if is_marking: "new" else: TEXTS[1] & "new"])
    # Field that has keyboard already marks at once.
    var page = initPage()
    page.rest
    page.act "focus f"
    page.controls.focus("f", is_marking = true)
    page.act "type new"
    check page.shown(0) == "new|"
    # Program that names control in each round gets its events too, be that control there or not.
    for name in ["f", "button", "nothing"]:
      var shown = openShown()
      for _ in 1..2:
        shown.page.controls.focus(name)
        shown.draw
      shown.page.controls.focus(name)
      var event: Event
      event.kind = uint32(ord(EventKind.WindowExposed))
      pushEvent(addr event)
      check (name, shown.page.controls.takeEvent(shown.window, event)) == (name, true)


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
    # Right Alt writes signs, as `@` in Germany, so its keys are for field; left one is for program.
    for (flags, is_sign) in [(0x0200'u16, true), (0x0201'u16, true), (0x0100'u16, false)]:
      for letter in ['q', 'v']:
        var shown = openShown()
        shown.page.act "focus f"
        var event: Event
        event.key = KeyboardEvent(
          scancode: uint32(ord(Scancode.KeyQ)), keycode: uint32(letter), is_down: true,
          modifiers: flags
        )
        event.kind = uint32(ord(EventKind.KeyDown))
        check (flags, letter, shown.page.controls.take(shown.window, event)) ==
            (flags, letter, is_sign)
        shown.page.rest
        check shown.page.texts == TEXTS
    # It is for program where no field has keyboard.
    block:
      var
        shown = openShown()
        event: Event
      event.key = KeyboardEvent(
        scancode: uint32(ord(Scancode.KeyQ)), keycode: uint32('q'), is_down: true,
        modifiers: 0x0200'u16
      )
      event.kind = uint32(ord(EventKind.KeyDown))
      check not shown.page.controls.take(shown.window, event)
    # Key that prints nothing goes with right Alt as with left one, so field leaves it alone.
    for scancode in [Scancode.ArrowRight, Scancode.Backspace, Scancode.Tab]:
      var shown = openShown()
      shown.page.act "focus f"
      var event: Event
      event.key = KeyboardEvent(
        scancode: uint32(ord(scancode)), keycode: 0x4000_0000'u32, is_down: true,
        modifiers: 0x0200'u16
      )
      event.kind = uint32(ord(EventKind.KeyDown))
      check (scancode, shown.page.controls.take(shown.window, event)) == (scancode, false)
      shown.page.rest
      check shown.page.state == "f 16,16 0 0 -"


  test "letters under way stand in a window of the system beside the caret":
    var shown = openShown()
    press(Hand.Tab)
    check shown.await(proc(page: Page): bool = page.focused == 0)
    var
      area: Rect
      caret: cint
      lefts: seq[cint]
    for key in [Hand.Left, Hand.Right]:
      let before = shown.page.state
      press(key)
      check shown.await(proc(page: Page): bool = page.state != before)
      shown.settle
      shown.draw  # System hears in next frame.
      check shown.window.handle.getTextInputArea(addr area, addr caret)
      # SDL3 counts area in units of its own, which are pixels of screen on both systems here.
      #   Width is that of caret as it shows, since it can be dark by now.
      let
        told = shown.page.told[0].caret
        (top, bottom) = (round(SCALE * told.y), round(SCALE * (told.y + told.height)))
      check area == Rect(
        x: cint(round(SCALE * told.x)), y: cint(top), w: cint(floor(SCALE + 0.5)),
        h: cint(bottom - top)
      )
      lefts.add area.x
    check lefts[1] > lefts[0]
