## Read what SDL3 configured itself with, for driver's `sdl3` step.
##   `cmake` exits 0 where OpenGL headers are missing, and leaves OpenGL out in silence.
##     Once headers arrive, desktop front-end builds against library that opens no window for it.
##   So build config that `cmake` wrote is read before anything is built or installed.
##   Pure over text of that file, so suite feeds it on both backends; `cmake` stays in driver.
##   Module of its own for reason `declarations.nim` gives: driver compiles no project code.
##   Rejected: reading `CMakeCache.txt`, whose names are probes rather than what library compiles.
##   Cost: SDL3 that renames define fails here, on bump of its pin, though it holds OpenGL.

{.experimental: "strictFuncs".}

import std/strutils


const NAMES_OPENGL = ["SDL_VIDEO_OPENGL", "SDL_VIDEO_OPENGL_GLX"]
  ## Name defines that desktop window needs: OpenGL, and GLX, through which X11 opens it.
  ##   `cmake` probes one header for each, so either can be missing alone.


func lineNaming(config, name: string): string =
  ## Read line of build config that holds define; empty where none does.
  for line in config.splitLines:
    if name in line.splitWhitespace: return line.strip
  ""


func findingOpengl*(config: string): string =
  ## Read finding of SDL3's build config; empty where it compiles in all that window needs.
  for name in NAMES_OPENGL:
    let got = config.lineNaming(name)
    if got != "#define " & name & " 1":
      return "SDL3 configured without OpenGL for window; install `libgl-dev`, which `system` " &
          "names; got `" & got & "` for `" & name & "`."
  ""


func isKept*(version, version_pinned: string; is_built_here: bool; config: string): bool =
  ## Check that SDL3 found serves desktop as it stands, so driver builds none.
  ##   One built here carries build config beside it, and is read as fresh one is.
  ##     Prefix from before that copy carries none, so it is built again, once.
  ##   One of machine states no config, so its version is all there is to read.
  version == version_pinned and (not is_built_here or config.findingOpengl.len == 0)
