## Run `SDL3` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../tools/sdl3


const  #  Hold block on OpenGL of build config that 3.2.30 writes, on 2026-12-24.
  CONFIG_WHOLE = """
/* Enable OpenGL support */
#define SDL_VIDEO_OPENGL 1
/* #undef SDL_VIDEO_OPENGL_ES */
#define SDL_VIDEO_OPENGL_ES2 1
/* #undef SDL_VIDEO_OPENGL_CGL */
#define SDL_VIDEO_OPENGL_GLX 1
/* #undef SDL_VIDEO_OPENGL_WGL */
#define SDL_VIDEO_OPENGL_EGL 1
"""  ## Hold block where `libgl-dev` is installed.
  CONFIG_BARE = """
/* Enable OpenGL support */
/* #undef SDL_VIDEO_OPENGL */
/* #undef SDL_VIDEO_OPENGL_ES */
#define SDL_VIDEO_OPENGL_ES2 1
/* #undef SDL_VIDEO_OPENGL_CGL */
/* #undef SDL_VIDEO_OPENGL_GLX */
/* #undef SDL_VIDEO_OPENGL_WGL */
#define SDL_VIDEO_OPENGL_EGL 1
"""  ## Hold block where it is missing, as `cmake` left it with exit 0.
  LINES_NEEDED = ["#define SDL_VIDEO_OPENGL 1", "#define SDL_VIDEO_OPENGL_GLX 1"]
    ## Hold lines that desktop window needs, OpenGL itself and its interface to X11.



suite "SDL3":
  test "a build config passes only where SDL3 compiles OpenGL in":
    check findingOpengl(CONFIG_WHOLE) == ""
    let finding = findingOpengl(CONFIG_BARE)
    check "`libgl-dev`" in finding  # Package to install is named.
    check "`/* #undef SDL_VIDEO_OPENGL */`" in finding  # Line that says so is quoted.


  test "each define that the window needs is asked for, and no other define stands in for it":
    # Drop one line at time, so each name that opens with other one still stands.
    for line in CONFIG_WHOLE.splitLines:
      if line.len == 0: continue
      let is_passing = findingOpengl(CONFIG_WHOLE.replace(line & "\n", "")).len == 0
      check is_passing == (line notin LINES_NEEDED)
      check findingOpengl(line).len > 0
    # Hide `GL/glx.h` alone, as `cmake` then writes it: OpenGL stands, and no window opens.
    let config = CONFIG_WHOLE.replace(LINES_NEEDED[1], "/* #undef SDL_VIDEO_OPENGL_GLX */")
    check "`/* #undef SDL_VIDEO_OPENGL_GLX */`" in findingOpengl(config)
    check findingOpengl("").len > 0  # Config unread is finding, never pass.


  test "an SDL3 built here is kept at the pin only where its own config holds OpenGL":
    for version in ["", "3.2.28", "3.2.30"]:
      for config in ["", CONFIG_BARE, CONFIG_WHOLE]:
        let is_pinned = version == "3.2.30"
        # Prefix from before config stood beside it has none, so it is built again.
        check isKept(version, "3.2.30", is_built_here = true, config) ==
            (is_pinned and config == CONFIG_WHOLE)
        # SDL3 of machine states no config, so its version is all there is to read.
        check isKept(version, "3.2.30", is_built_here = false, config) == is_pinned
