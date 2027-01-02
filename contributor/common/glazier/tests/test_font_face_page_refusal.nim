discard """
action: reject
targets: "js"
errormsg: "Page sets its own text; name font face in style sheet, by `@font-face`."
"""
## Hold what build says to page that reads font face, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier

var FACE: FontFace  ## Hold font face that would be read.

FACE.read([0'u8])
