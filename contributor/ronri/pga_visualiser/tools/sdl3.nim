## Read what SDL3 configured itself with, for build script's `sdl3` step.
##   `cmake` exits 0 where headers of part are missing, and leaves that part out in silence.
##     Without OpenGL no window opens. Without extensions of X11 window opens, yet pastes no text
##       that another program copied, and hears no finger.
##   So build config that `cmake` wrote is read before anything is built or installed.
##   Pure over text of that file, so suite feeds it on both backends; `cmake` stays in build script.
##   Module of its own for reason `declarations.nim` gives: build script compiles no project code.
##   Rejected: reading `CMakeCache.txt`, whose names are probes rather than what library compiles.
##   Cost: SDL3 that renames define fails here, on bump of its pin, though it holds that part.

{.experimental: "strictFuncs".}

import std/strutils


const PARTS_NEEDED = [
  ("SDL_VIDEO_OPENGL", "libgl-dev"),
  ("SDL_VIDEO_OPENGL_GLX", "libgl-dev"),
  ("SDL_VIDEO_DRIVER_X11_XFIXES", "libxfixes-dev"),
  ("SDL_VIDEO_DRIVER_X11_XINPUT2", "libxi-dev"),
  ("SDL_VIDEO_DRIVER_X11_XINPUT2_SUPPORTS_MULTITOUCH", "libxi-dev"),
]
  ## List defines that desktop window needs, each with package whose headers give it.
  ##   GLX is how X11 opens window of OpenGL. XFixes tells SDL3 that another program copied text,
  ##     and it offers none until told. XInput2 brings fingers.
  ##   `cmake` probes one header for each, so any can be missing alone.


func lineNaming(config, name: string): string =
  ## Read line of build config that holds define; empty where none does.
  for line in config.splitLines:
    if name in line.splitWhitespace: return line.strip
  ""


func findingParts*(config: string): string =
  ## Read finding of SDL3's build config; empty where it compiles in all that window needs.
  for (name, package) in PARTS_NEEDED:
    let got = config.lineNaming(name)
    if got != "#define " & name & " 1":
      return "SDL3 configured without part that window needs; install `" & package &
          "`, which `system` names; got `" & got & "` for `" & name & "`."
  ""


func isKept*(version, version_pinned: string; is_built_here: bool; config: string): bool =
  ## Check that SDL3 found serves desktop as it stands, so build script builds none.
  ##   One built here carries build config beside it, and is read as fresh one is.
  ##     Prefix from before that copy carries none, so it is built again, once.
  ##   One of machine states no config, so its version is all there is to read.
  version == version_pinned and (not is_built_here or config.findingParts.len == 0)
