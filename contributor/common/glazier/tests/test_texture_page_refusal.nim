discard """
action: reject
targets: "js"
errormsg: "Page shows pixels on its canvas; call `putImageData`, and size canvas in `px`."
"""
## Hold what build says to page that makes texture, by words that it says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


discard initTexture()
