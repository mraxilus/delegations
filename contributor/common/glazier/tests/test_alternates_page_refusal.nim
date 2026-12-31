discard """
action: reject
targets: "js"
errormsg: "Page draws its own letters, and swaps their forms; ask it: `font-feature-settings`."
"""
## Hold what build says to page that reads forms of letters, by words that it says.
##   Program is refused at its last line, so everything before that builds as script.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier

var ALTERNATES: Alternates  ## Hold rules that would be read.

ALTERNATES.read([0'u8])
