discard """
action: reject
targets: "js"
errormsg: "Page shows each view on canvas of its own; place it in style sheet."
"""
## Hold what build says to page that draws view, by words that it says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


view(0, (0.0, 0.0, 9.0, 9.0)): discard
