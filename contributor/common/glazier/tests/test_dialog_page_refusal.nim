discard """
action: reject
targets: "js"
errormsg: "Page asks by its browser: `<input type=file>` opens, and `<a download>` saves."
"""
## Hold what build says to page that asks for file, by words that it says.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier


discard answer()
