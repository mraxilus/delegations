discard """
action: reject
targets: "js"
errormsg: "Page draws its own boxes; style element: `border-radius`, `border`, `box-shadow`."
"""
## Hold what build says to page that inks box, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


var  #  Hold what call would take.
  ROOM: Area  ## Hold room that box would be inked in.
  PIXELS = [0'u8]  ## Hold its pixels.

ROOM.inkBox(Patch(width: 1, height: 1), Box(), PIXELS)
