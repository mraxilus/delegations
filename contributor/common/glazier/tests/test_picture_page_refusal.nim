discard """
action: reject
targets: "js"
errormsg: "Page has no file to write; ask its browser: `canvas.toBlob(take, \"image/png\")`."
"""
## Hold what build says to page that asks for file, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


discard writePng("picture.png", 1, 1, [0'u32])
