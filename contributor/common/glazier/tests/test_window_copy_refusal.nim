discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
errormsg: "'=copy' is not available for type <Window>; requires a copy"
"""
## Hold that build refuses second owner of window, since each one would close it.
##   Compiler sees it once routine stands whole, so `compiles` cannot ask for it.
##   Build stops before C compiler reads anything, so SDL3 need not stand here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options

import ../src/glazier/windows


proc main() =
  ## Copy window, which is line that build refuses.
  var
    opened = openWindow("Window", (640, 400))
    window = move opened.get
    other = window
  window.present
  other.present


main()
