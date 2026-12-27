## cipra le nu smadi le ni clani be le se viska to `viewport.nim` toi
##   .i `browser/suite_side.nim` cu cipra `fit` ne'i lo samtci pe lo papri

{.experimental: "strictFuncs".}

import std/unittest

import ../../src/ricysoho/viewport


const
  HEIGHTS = [320.0, 568.0, 844.0, 1080.0]  ## le ni clani be so'o canko
  STEPS = 40  ## lo te kancu be lo pagbu be ro ni clani



suite "Internal: View above a keyboard":
  test "Height is what the browser tells, or half of the page where a keyboard tells nothing":
    for most in HEIGHTS:
      for step in 1 .. STEPS:
        checkpoint $most & " " & $step
        let
          visual = most * float(step) / float(STEPS)
          typing = heightFree(visual, most, is_typing = true)
        check heightFree(visual, most, is_typing = false) == visual  # `heightFree`
        check typing <= visual  # le mlana na zenba
        # pa ni clani poi le samtci cu cusku cu jinga pa nu smadi
        if visual < SHARE_KEYBOARD * most: check typing == visual  # `SHARE_KEYBOARD`
        else: check typing == SHARE_FREE * most  # `SHARE_FREE`
