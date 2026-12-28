discard """
action: reject
targets: "js"
errormsg: "Page has no file to write; hand its bytes over: `URL.createObjectURL(new Blob([bytes]))"
"""
## Hold what build says to page that asks for save, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


discard initSave("file")
