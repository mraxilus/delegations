discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
errormsg: "'=dup' is not available for type <Film>, which is inferred from unavailable '=copy'; requires a copy because it's not the last read of 'film'"
"""
## Hold that build refuses frame after end of film, whose file is closed then.
##   Compiler sees it once routine stands whole, so `compiles` cannot ask for it.

{.experimental: "strictFuncs".}

import std/[options, times]

import ../src/glazier


proc main() =
  ## Add frame after `finish`, which is line that build refuses.
  var film = initFilm("film.png", 1, 1)
  if film.finish.isSome: return
  film.add([Rgb()], initDuration(milliseconds = 80))


main()
