discard """
action: reject
targets: "js"
errormsg: "Page has controls of its browser; listen to events of its elements."
"""
## Hold what build says to page that takes events for controls, by words that it says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


var  #  Hold what page would hand over; it has no event of window, so number stands for one.
  CONTROLS: Controls
  EVENT = 0

discard CONTROLS.takeEvent(Window(), EVENT)
