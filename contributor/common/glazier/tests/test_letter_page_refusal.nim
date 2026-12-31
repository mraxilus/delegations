discard """
action: reject
targets: "js"
errormsg: "Page draws its own letters; write them into element, or on canvas: `context.fillText()`."
"""
## Hold what build says to page that inks letter, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


var  #  Hold what call would take.
  ROOM: Area  ## Hold room that letter would be inked in.
  PIXELS = [0'u8]  ## Hold its pixels.

ROOM.inkLetter(Patch(width: 1, height: 1), [StepOutline()], Placing(scale: 1), Level(0), PIXELS)
