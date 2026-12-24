## Run `SDL3` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../tools/sdl3


const  #  Hold lines on OpenGL of build config that 3.2.30 writes, on 2026-12-24.
  CONFIG_WHOLE = """
/* Enable OpenGL support */
#define SDL_VIDEO_OPENGL 1
/* #undef SDL_VIDEO_OPENGL_ES */
#define SDL_VIDEO_OPENGL_ES2 1
#define SDL_VIDEO_OPENGL_GLX 1
#define SDL_VIDEO_OPENGL_EGL 1
"""  ## Hold lines where `libgl-dev` is installed.
  CONFIG_BARE = """
/* Enable OpenGL support */
/* #undef SDL_VIDEO_OPENGL */
/* #undef SDL_VIDEO_OPENGL_ES */
#define SDL_VIDEO_OPENGL_ES2 1
/* #undef SDL_VIDEO_OPENGL_GLX */
#define SDL_VIDEO_OPENGL_EGL 1
"""  ## Hold lines where it is missing, as `cmake` left them with exit 0.



suite "SDL3":
  test "a build config passes only where SDL3 compiles OpenGL in":
    check findingOpengl(CONFIG_WHOLE) == ""
    let finding = findingOpengl(CONFIG_BARE)
    check "`libgl-dev`" in finding  # package to install is named
    check "`/* #undef SDL_VIDEO_OPENGL */`" in finding  # line that says so is quoted


  test "no other define of the config stands in for OpenGL":
    # Drop its own line alone, so each longer name that opens with it still stands.
    for line in CONFIG_WHOLE.splitLines:
      if line.len == 0: continue
      let is_own = line == "#define SDL_VIDEO_OPENGL 1"
      check (findingOpengl(CONFIG_WHOLE.replace(line & "\n", "")) == "") != is_own
      check (findingOpengl(line) == "") == is_own
    check findingOpengl("").len > 0  # config unread is finding, never pass
