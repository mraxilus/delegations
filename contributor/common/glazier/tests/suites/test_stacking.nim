## Hold what stands over what, and in what order Tab walks it, as page of Chromium does.
##   Each place of page was read from version 159 on Linux, on 2027-01-02.

{.experimental: "strictFuncs".}

import std/[strutils, unittest]

import ../../src/glazier/controls {.all.}

import ./recordings


const  #  Fix window of test.
  HEIGHT = 400.0
  FRAME_ROUND: FrameLaid = (20.0, 20.0, 100.0, 30.0)

const CORNERS_PAGE = [  #  Give place where each row of pixels of round box begins, from top down.
  (scale: 1.0, radius: 8.0, rows: "4 2 1 1 0"),
  (scale: 1.0, radius: 999.0, rows: "9 7 5 4 3 2 2 1 1 0"),
  (scale: 2.0, radius: 8.0, rows: "5 4 3 2.5 2 1.5 1 1 0.5 0.5 0"),
  (
    scale: 2.0, radius: 999.0,
    rows: "11 9.5 8 7.5 6.5 5.5 5 4.5 4 3.5 3 2.5 2.5 2 2 1.5 1 1 1 0.5 0.5 0.5 0"
  ),
]  ## Hold corners of page; rows after last one begin at edge, and each corner is alike.



suite "Internal: What Stands over What":
  type Round {.pure.} = enum Press, Sheet, Field, List  #  Define what can have round corners.

  proc declare(controls: var Controls; form: Round; scale, radius: float) =
    ## Lay one round box out over scene.
    controls.begin(HEIGHT, SECONDS_FRAME, scale)
    discard controls.press("scene", (0.0, 0.0, 600.0, HEIGHT), KindControl.View)
    case form
    of Round.Press: discard controls.press("round", FRAME_ROUND, radius = radius)
    of Round.Sheet:
      controls.sheet("round", FRAME_ROUND, radius): discard
    of Round.Field: discard controls.field("round", FRAME_ROUND, 0, true, false, radius)
    of Round.List: discard controls.list("round", FRAME_ROUND, 0, true, radius)
    controls.finish


  test "the pointer meets a round corner where it does on the page":
    for form in Round:
      for (scale, radius, rows) in CORNERS_PAGE:
        var controls: Controls
        controls.declare(form, scale, radius)
        let
          places = rows.split(' ')
          count = int(FRAME_ROUND.height * scale)
        for row in 0..<count:
          # Upper corners are alike, and lower ones are their picture in mirror.
          let
            at = min(min(row, count - 1 - row), places.high)
            first = places[at].parseFloat
            y = FRAME_ROUND.y + float(row) / scale
          checkpoint $form & " at scale " & $scale & ", radius " & $radius & ", row " & $row
          for (x, is_met) in [
            (first - 1 / scale, false),
            (first, true),
            (50.0, true),
            (FRAME_ROUND.width - first - 1 / scale, true),
            (FRAME_ROUND.width - first, false),
          ]:
            controls.takeMotion(FRAME_ROUND.x + x, y, SECONDS_FRAME)
            check controls.isPointerTaken == is_met
