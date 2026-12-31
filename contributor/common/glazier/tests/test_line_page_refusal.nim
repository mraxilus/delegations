discard """
action: reject
targets: "js"
errormsg: "Page draws its own lines; ask its canvas: `context.stroke()`, `context.fill()`."
"""
## Hold what build says to page that inks line, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


var  #  Hold what call would take.
  ROOM: Area  ## Hold room that line would be inked in.
  PIXELS = [0'u8]  ## Hold its pixels.

ROOM.inkInside(Patch(width: 1, height: 1), [Place()], PIXELS)
