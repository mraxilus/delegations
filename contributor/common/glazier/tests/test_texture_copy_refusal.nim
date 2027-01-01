discard """
action: reject
cmd: "nim c --hints:off -d:testing $options $file"
errormsg: "'=copy' is not available for type <Texture>; requires a copy"
"""
## Hold that build refuses second owner of texture, since each one would give its room back.
##   Compiler sees it once routine stands whole, so `compiles` cannot ask for it.
##   Build stops before C compiler reads anything, so SDL3 need not stand here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../src/glazier/textures


proc main() =
  ## Copy texture, which is line that build refuses.
  var
    picture = initTexture()
    other = picture
  picture.fill(1, 1, [0'u32])
  other.fill(1, 1, [0'u32])


main()
