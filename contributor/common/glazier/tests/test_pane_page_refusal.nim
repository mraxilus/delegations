discard """
action: reject
targets: "js"
errormsg: "Page draws its own elements; write them in HTML, and style them in style sheet."
"""
## Hold what build says to page that makes pane, by words that it says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


discard initPane()
