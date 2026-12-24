## Read what SDL3 configured itself with, for driver's `sdl3` step.
##   `cmake` exits 0 where OpenGL headers are missing, and leaves OpenGL out in silence.
##     Desktop front-end then builds against library that opens no window for it.
##   So build config that `cmake` wrote is read before build that takes minutes.
##   Pure over text of that file, so suite feeds it on both backends; `cmake` stays in driver.
##   Module of its own for reason `declarations.nim` gives: driver compiles no project code.
##   Rejected: reading `CMakeCache.txt`, whose names are probes rather than what library compiles.
##   Cost: SDL3 that renames its define fails here, on bump of its pin, though it holds OpenGL.

{.experimental: "strictFuncs".}

import std/strutils


const NAME_OPENGL = "SDL_VIDEO_OPENGL"
  ## Name define SDL3 compiles desktop OpenGL under; its longer names are other interfaces.


func findingOpengl*(config: string): string =
  ## Read finding of SDL3's build config; empty where it compiles OpenGL in.
  var got = ""
  for line in config.splitLines:
    if NAME_OPENGL notin line.splitWhitespace: continue
    if line.strip == "#define " & NAME_OPENGL & " 1": return ""
    got = line.strip
  "SDL3 configured without OpenGL; install `libgl-dev`, which `system` names; got `" & got & "`."
