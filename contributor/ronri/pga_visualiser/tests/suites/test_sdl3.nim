## Run `SDL3` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../tools/sdl3


const  #  Hold blocks on OpenGL and on X11 of build config that 3.2.30 writes, on 2026-12-31.
  CONFIG_WHOLE = """
/* Enable OpenGL support */
#define SDL_VIDEO_OPENGL 1
/* #undef SDL_VIDEO_OPENGL_ES */
#define SDL_VIDEO_OPENGL_ES2 1
/* #undef SDL_VIDEO_OPENGL_CGL */
#define SDL_VIDEO_OPENGL_GLX 1
/* #undef SDL_VIDEO_OPENGL_WGL */
#define SDL_VIDEO_OPENGL_EGL 1
#define SDL_VIDEO_DRIVER_X11_DYNAMIC_XFIXES "libXfixes.so.3"
#define SDL_VIDEO_DRIVER_X11_DYNAMIC_XINPUT2 "libXi.so.6"
#define SDL_VIDEO_DRIVER_X11_XFIXES 1
#define SDL_VIDEO_DRIVER_X11_XINPUT2 1
#define SDL_VIDEO_DRIVER_X11_XINPUT2_SUPPORTS_MULTITOUCH 1
"""  ## Hold blocks where each package is installed.
  CONFIG_BARE = """
/* Enable OpenGL support */
/* #undef SDL_VIDEO_OPENGL */
/* #undef SDL_VIDEO_OPENGL_ES */
#define SDL_VIDEO_OPENGL_ES2 1
/* #undef SDL_VIDEO_OPENGL_CGL */
/* #undef SDL_VIDEO_OPENGL_GLX */
/* #undef SDL_VIDEO_OPENGL_WGL */
#define SDL_VIDEO_OPENGL_EGL 1
"""  ## Hold block of OpenGL where `libgl-dev` is missing, as `cmake` left it with exit 0.
  LINES_NEEDED = [
    "#define SDL_VIDEO_OPENGL 1",
    "#define SDL_VIDEO_OPENGL_GLX 1",
    "#define SDL_VIDEO_DRIVER_X11_XFIXES 1",
    "#define SDL_VIDEO_DRIVER_X11_XINPUT2 1",
    "#define SDL_VIDEO_DRIVER_X11_XINPUT2_SUPPORTS_MULTITOUCH 1",
  ]
    ## Hold lines that desktop window needs: OpenGL, its interface to X11, and two extensions.



suite "SDL3":
  test "a build config passes only where SDL3 compiles in what the window needs":
    check findingParts(CONFIG_WHOLE) == ""
    let finding = findingParts(CONFIG_BARE)
    check "`libgl-dev`" in finding  # Package to install is named.
    check "`/* #undef SDL_VIDEO_OPENGL */`" in finding  # Line that says so is quoted.


  test "each define that the window needs is asked for, and no other define stands in for it":
    # Drop one line at time, so each name that opens with other one still stands.
    for line in CONFIG_WHOLE.splitLines:
      if line.len == 0: continue
      let is_passing = findingParts(CONFIG_WHOLE.replace(line & "\n", "")).len == 0
      check is_passing == (line notin LINES_NEEDED)
      check findingParts(line).len > 0
    # Hide `GL/glx.h` alone, as `cmake` then writes it: OpenGL stands, and no window opens.
    let config = CONFIG_WHOLE.replace(LINES_NEEDED[1], "/* #undef SDL_VIDEO_OPENGL_GLX */")
    check "`/* #undef SDL_VIDEO_OPENGL_GLX */`" in findingParts(config)
    check findingParts("").len > 0  # Config unread is finding, never pass.
    # Hide headers of each extension, and name package that brings them.
    for (line, package) in {LINES_NEEDED[2]: "`libxfixes-dev`", LINES_NEEDED[3]: "`libxi-dev`"}:
      check package in findingParts(CONFIG_WHOLE.replace(line & "\n", ""))


  test "an SDL3 built here is kept at the pin only where its own config holds each part":
    for version in ["", "3.2.28", "3.2.30"]:
      for config in ["", CONFIG_BARE, CONFIG_WHOLE]:
        let is_pinned = version == "3.2.30"
        # Prefix from before config stood beside it has none, so it is built again.
        check isKept(version, "3.2.30", is_built_here = true, config) ==
            (is_pinned and config == CONFIG_WHOLE)
        # SDL3 of machine states no config, so its version is all there is to read.
        check isKept(version, "3.2.30", is_built_here = false, config) == is_pinned
