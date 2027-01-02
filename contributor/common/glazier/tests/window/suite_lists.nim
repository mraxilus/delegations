## Hold that list of window opens, answers and shuts where acts come whole way, through system.
##   `test_lists.nim` holds what each act does; this suite holds that pointer, keys and letters
##       come, and in order.
##   Not covered: button that is held from field to entry, since no hand here keeps it down.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, os, sequtils, strutils, unittest]

import ../../src/glazier/[acts, controls, lists, sdl3, windows]

import ./hands


const  #  Fix window of suite, its list, and button that list covers as it opens.
  SIZE: Extent = (600, 400)
  TITLE = "Lists of glazier"
  NAMES = ["Apple", "Banana", "Cherry", "New", "New York"]
  FRAME: FrameLaid = (20.0, 20.0, 200.0, 24.0)
  FRAME_UNDER: FrameLaid = (20.0, 50.0, 200.0, 24.0)
  HEIGHT_ROW = 24.0
  ROUNDS_MOST = 100  ## Give up after so many rounds of waiting for system.
  MILLISECONDS_ROUND = 20
  NANOSECONDS = 1e9

let SCALE = parseFloat(getEnv("GLAZIER_SCALE", "1"))
  ## Hold scale of screen, which command gives; see `tools/window.nim`.

type Shown = object  ## Define window of suite, and what its last frame said.
  window: Window
  controls: Controls
  lists: Lists
  chosen: int
  list: List
  under: Press
  rows: seq[Row]
  presses: int  ## Count presses of button under list.


proc draw(shown: var Shown) =
  ## Lay window out once, as program does.
  shown.controls.begin(shown.window)
  shown.list = shown.lists.choose(shown.controls, "list", FRAME, NAMES, shown.chosen)
  shown.chosen = shown.list.index
  shown.under = shown.controls.press("under", FRAME_UNDER)
  shown.presses += int(shown.under.is_pressed)
  let open = shown.lists.open(shown.controls, (float(SIZE.width), float(SIZE.height)), HEIGHT_ROW)
  shown.rows = if open.isSome: shown.lists.rows(open.get).toSeq else: @[]
  shown.controls.finish


proc openShown(): Shown =
  ## Open window away from pointer, show it whole, give it keyboard, and draw it once.
  restPointer()
  var opened = openWindow(TITLE, SIZE)
  doAssert opened.isSome, "Window must open; got `" & failure() & "`."
  result = Shown(window: move opened.get)
  result.window.show
  result.window.fit(SIZE)
  result.window.focus(TITLE)
  result.draw


proc await(shown: var Shown, is_met: proc(shown: Shown): bool): bool =
  ## Run loop of program until this holds of frame; it gives false where that never comes.
  for _ in 1..ROUNDS_MOST:
    var
      event: Event
      is_waiting = not shown.controls.isMoving
    while (
      if is_waiting: shown.controls.awaitEvent(shown.window, event, MILLISECONDS_ROUND)
      else: shown.controls.takeEvent(shown.window, event)
    ):
      is_waiting = false
      discard shown.controls.take(shown.window, event)
    shown.draw
    if shown.is_met: return true


proc pointAt(shown: var Shown; x, y: int) =
  ## Move pointer of person to pixel of layout, and run loop until it came.
  ##   Windows can hand over click before move that hand made right before it, so each click waits.
  shown.window.pointAt(int(float(x) * SCALE), int(float(y) * SCALE))
  let place = (float(x), float(y))
  doAssert shown.await(proc(shown: Shown): bool =
    let now = shown.controls.place
    now.isSome and abs(now.get.x - place[0]) < 1 and abs(now.get.y - place[1]) < 1
  ), "Pointer must come to its place."


proc giveKeyboard(shown: var Shown) =
  ## Give keyboard to list, and draw until system sends letters too.
  shown.controls.focus "list"
  for _ in 1..2: shown.draw

proc getTextInputArea(window: HandleWindow, area: ptr Rect, caret: ptr cint): bool
  {.header: "<SDL3/SDL.h>", importc: "SDL_GetTextInputArea".}
  ## Read where system shows letters under way.


proc isAreaBeside(shown: Shown): bool =
  ## Tell whether system shows letters under way beside list.
  var
    area: Rect
    caret: cint
  doAssert shown.window.handle.getTextInputArea(addr area, addr caret), "System must tell it."
  area == Rect(
    x: cint(round(SCALE * FRAME.x)), y: cint(round(SCALE * FRAME.y)),
    w: cint(round(SCALE * FRAME.width)), h: cint(round(SCALE * FRAME.height))
  )


func lit(shown: Shown): int =
  ## Say which entry shows as lit, or -1.
  result = -1
  for row in shown.rows:
    if row.is_lit: result = row.index



suite "Internal: Hands on Lists":
  test "a person opens a list by a click, and takes an entry by another one":
    var shown = openShown()
    shown.pointAt(60, 32)
    click()
    check shown.await(proc(shown: Shown): bool = shown.list.is_open)
    check shown.chosen == 0 and shown.rows.len == NAMES.len
    shown.pointAt(60, 44 + 24 + 12)  # Second entry, over button.
    check shown.await(proc(shown: Shown): bool = shown.lit == 1)
    click()
    check shown.await(proc(shown: Shown): bool = not shown.list.is_open)
    check shown.chosen == 1 and shown.list.press.is_focused

    # Press beside open list only shuts it.
    shown.pointAt(60, 32)
    click()
    check shown.await(proc(shown: Shown): bool = shown.list.is_open)
    shown.pointAt(400, 300)
    click()
    check shown.await(proc(shown: Shown): bool = not shown.list.is_open)
    check shown.chosen == 1 and shown.presses == 0


  test "a person finds an entry by its letters, also with a blank among them":
    var shown = openShown()
    shown.giveKeyboard
    write("new y")
    check shown.await(proc(shown: Shown): bool = shown.chosen == 4)
    check not shown.list.is_open

    check shown.isAreaBeside


  test "a person opens a list by Space, which is no letter of it then, and takes an entry by Tab":
    var shown = openShown()
    shown.giveKeyboard
    press(Hand.Space)
    check shown.await(proc(shown: Shown): bool = shown.list.is_open)
    check shown.isAreaBeside
    write("b")
    check shown.await(proc(shown: Shown): bool = shown.lit == 1)
    press(Hand.Tab)
    check shown.await(proc(shown: Shown): bool = not shown.list.is_open)
    check shown.chosen == 1 and shown.list.press.is_focused
    press(Hand.Tab)
    check shown.await(proc(shown: Shown): bool = shown.under.is_focused)


  when defined(linux):  # No hand here takes window of Windows off screen.
    test "a list that is open as its window loses the keyboard shuts":
      var shown = openShown()
      shown.giveKeyboard
      press(Hand.Enter)
      check shown.await(proc(shown: Shown): bool = shown.list.is_open)
      hide(TITLE)
      check shown.await(proc(shown: Shown): bool = not shown.list.is_open)
      check shown.chosen == 0


  test "each window of this suite is closed once its test ends":
    # Next suite can stand in same program, and looks whether SDL3 ended with last window.
    check not isStarted(INIT_VIDEO)
