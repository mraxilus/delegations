discard """
action: reject
targets: "js"
errormsg: "Page stands in window of its browser; lay out in `px`, and listen to `window`."
"""
## Hold what build says to page that opens window, by words that it says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


discard openWindow("Window", (640, 400))
