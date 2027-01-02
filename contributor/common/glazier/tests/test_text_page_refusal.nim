discard """
action: reject
targets: "js"
errormsg: "Page sets its own text; write it into element, and style it in style sheet."
"""
## Hold what build says to page that lays out line of text, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


var  #  Hold what call would take.
  FACES: array[1, FontFace]  ## Hold font face that line would be set in.
  LINE: Line  ## Hold line that would be laid out.

LINE.lay(FACES, Style(size: 16), "point p")
