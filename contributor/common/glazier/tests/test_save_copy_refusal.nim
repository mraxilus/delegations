discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
errormsg: "'=copy' is not available for type <Save>; requires a copy"
"""
## Hold that build refuses second owner of save, since each one would take its second file away.
##   Compiler sees it once routine stands whole, so `compiles` cannot ask for it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options

import ../src/glazier/saves


proc main() =
  ## Copy save, which is line that build refuses.
  var
    save = initSave("file")
    other = save
  save.add "new"
  if other.finish.isSome: return


main()
