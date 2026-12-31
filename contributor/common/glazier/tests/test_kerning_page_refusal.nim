discard """
action: reject
targets: "js"
errormsg: "Page draws its own letters, and moves their pairs; ask it: `font-kerning: normal`."
"""
## Hold what build says to page that reads how pairs of letters move, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


var  #  Hold what call would take.
  KERNING: Kerning  ## Hold moves that would be read.
  GLYPHS: Glyphs  ## Hold glyph of each letter.

KERNING.read([0'u8], GLYPHS)
