discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
errormsg: "'=copy' is not available for type <Film>; requires a copy"
"""
## Hold that build refuses second owner of film, since each one would close file.
##   Compiler sees it once routine stands whole, so `compiles` cannot ask for it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, times]

import ../src/glazier


proc main() =
  ## Copy film, which is line that build refuses.
  var
    film = initFilm("film.png", 1, 1)
    other = film
  film.add([0'u32], initDuration(milliseconds = 80))
  if other.finish.isSome: return


main()
