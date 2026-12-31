discard """
action: reject
targets: "js"
errormsg: "Page has no file to write; record its canvas: `new MediaRecorder(canvas.captureStream())"
"""
## Hold what build says to page that asks for film, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


discard initFilm("film.png", 1, 1)
