discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
errormsg: "'=copy' is not available for type <Pane>; requires a copy"
"""
## Hold that build refuses second owner of pane, since each one would give its room back.
##   Compiler sees it once routine stands whole, so `compiles` cannot ask for it.
##   Build stops before C compiler reads anything, so SDL3 need not stand here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier/panes


proc main() =
  ## Copy pane, which is line that build refuses.
  var
    pane = initPane()
    other = pane
  pane.addBox((0.0, 0.0, 9.0, 9.0), Colour())
  other.addBox((0.0, 0.0, 9.0, 9.0), Colour())


main()
