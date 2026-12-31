discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
errormsg: "'=dup' is not available for type <Film>, which is inferred from unavailable '=copy'"
"""
## Hold that build refuses frame after end of film, whose file is closed then.
##   Compiler sees it once routine stands whole, so `compiles` cannot ask for it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, times]

import ../src/glazier


proc main() =
  ## Add frame after `finish`, which is line that build refuses.
  var film = initFilm("film.png", 1, 1)
  if film.finish.isSome: return
  film.add([0'u32], initDuration(milliseconds = 80))


main()
