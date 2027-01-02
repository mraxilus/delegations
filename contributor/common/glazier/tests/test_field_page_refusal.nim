discard """
action: reject
targets: "js"
errormsg: "Page has fields of its browser; listen to events of its `<input>`."
"""
## Hold what build says to page that asks for field of window, by words that it says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


var  #  Hold what page would hand over.
  CONTROLS: Controls
  FIELDS: Fields
  TEXT = "word"

discard FIELDS.text(CONTROLS, "field", (0.0, 0.0, 100.0, 30.0), [FontFace()], Style(), TEXT)
