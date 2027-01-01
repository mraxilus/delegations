## Play what person did on recorded page, act by act, on controls that suite lays out alike.
##   Page of suite is object with `controls`, `now`, `place` and `pressed`.
##     Suite gives it `frame`, which lays it out once, and `change`, which does acts of its own.
##   Recording waited so long after each act that page stood still, so this draws until controls do.

{.experimental: "strictFuncs".}

import std/[math, sequtils, strutils]

import ../../src/glazier/[controls, scrolls]


const  #  Fix how long each thing is given.
  SECONDS_FRAME* = 1.0 / 60.0
  SECONDS_WHEEL = 0.56  ## Leave so long after turn of wheel, as recording did, so its run ends.
  SECONDS_HELD = 0.12  ## Leave finger so long where it went to, as recording did.
  FRAMES_TAP = 3  ## Read state so many frames after tap, while it still shows.
  FRAMES_MOST* = 300  ## Stop test where controls never stand still.


proc rest*[T](page: var T, seconds = 0.05) =
  ## Draw for so long at least, and until controls stand still.
  mixin frame
  let until = page.now + seconds
  var count = 0
  while count == 0 or page.now < until or page.controls.isMoving:
    page.frame
    inc count
    doAssert count < FRAMES_MOST, "Controls must come to rest."


func toKey(name: string): KeyControl =
  ## Name key as page does.
  case name
  of "Tab": KeyControl.Tab
  of "Space": KeyControl.Space
  of "Enter": KeyControl.Enter
  of "ArrowUp": KeyControl.Up
  of "ArrowDown": KeyControl.Down
  of "ArrowLeft": KeyControl.Left
  of "ArrowRight": KeyControl.Right
  of "PageUp": KeyControl.PageUp
  of "PageDown": KeyControl.PageDown
  of "Home": KeyControl.Home
  of "End": KeyControl.End
  else: KeyControl.Other


proc act*[T](page: var T, act: string) =
  ## Do one act of recording, then draw until page stands still, or while tap shows.
  mixin change, frame
  let
    words = act.split(' ')
    numbers = words[1..^1].mapIt(if it[0].isDigit or it[0] == '-': it.parseFloat else: 0.0)
    button = if words[^1] == "right": ButtonMouse.Right else: ButtonMouse.Left
    (x, y) = page.place
  page.pressed = "-"

  template controls: untyped = page.controls
    ## Name rules that act goes to.

  template drag(places: openArray[(float, float)]) =
    ## Land finger at first place, move it to each other one, leave it there and lift it.
    discard controls.takeFingerDown(1, places[0][0], places[0][1], page.now)
    for place in places[1..^1]:
      discard controls.takeFingerMotion(1, place[0], place[1], page.now)
    page.rest(SECONDS_HELD)
    discard controls.takeFingerUp(1, places[^1][0], places[^1][1], page.now)

  case words[0]
  of "move":
    page.place = (numbers[0], numbers[1])
    controls.takeMotion(numbers[0], numbers[1], page.now)
  of "down": discard controls.takeButtonDown(button, x, y, page.now)
  of "up": discard controls.takeButtonUp(button, x, y, page.now)
  of "strike": discard controls.takeKeyDown(words[1].toKey)
  of "lift": discard controls.takeKeyUp(words[1].toKey)
  of "key":
    let (key, is_shifted) = (words[1].split('+')[^1].toKey, '+' in words[1])
    discard controls.takeKeyDown(key, if is_shifted: {Modifier.Shift} else: {})
    discard controls.takeKeyUp(key)
  of "wheel": discard controls.takeTurn(x, y, -numbers[0] / PIXELS_TURN, page.now, {})
  of "tap":
    discard controls.takeFingerDown(1, numbers[0], numbers[1], page.now)
    discard controls.takeFingerUp(1, numbers[0], numbers[1], page.now)
  of "slide": drag([(numbers[0], numbers[1]), (numbers[0], numbers[2])])
  of "draw":
    # Finger goes across, and little way down at its end.
    drag(
      [
        (numbers[0], numbers[1]), (floor(0.5 * (numbers[0] + numbers[2])), numbers[1]),
        (numbers[2], numbers[1] + 3),
      ]
    )
  else: page.change(words[0])
  if words[0] == "tap": (for _ in 1..FRAMES_TAP: page.frame)
  else: page.rest(if words[0] == "wheel": SECONDS_WHEEL else: 0.05)
