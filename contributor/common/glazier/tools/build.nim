## Answer subcommands of glazier, from its directory: `nim r tools/build.nim <subcommand>`.
##   |----------------|-------------------------------------------------------------------|
##   | Subcommand     | Does                                                              |
##   |----------------|-------------------------------------------------------------------|
##   | drive          | build SDL3, and run each suite of window (`tools/window.nim`)     |
##   | system         | print packages that parts and suites need, one per line           |
##   | system-windows | print those that `windows` needs too, so runner takes them there  |
##   | windows        | build suites of window as one program, which runs on real Windows |
##   | wine           | do same as `drive` for Windows, under Wine                        |
##   |----------------|-------------------------------------------------------------------|
##   Exit: 0 done, 1 build or suite failed, 2 usage error.
##
##   Script imports nothing past standard library, since `koch list-packages` compiles and runs it
##       before any package is restored.
##     So subcommands that open window run as program of their own.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]


const  #  Fix usage and packages.
  USAGE = "Usage: nim r tools/build.nim <drive|system|system-windows|windows|wine>\n"
    ## Hold text printed on usage error.
  SYSTEM = [
    ("cmake", "configures and builds SDL3, and unpacks its archive"),
    ("coreutils", "`sha256sum`, which holds that archive to its digest"),
    ("curl", "fetches that archive"),
    ("gcc", "compiles SDL3 and each program"),
    ("libbrotli1", "unpacks font face of page into form that window reads"),
    ("libc6-dev", "headers of C, which compiler only recommends"),
    ("libgl-dev", "headers of OpenGL, and library that window links"),
    ("libgl1-mesa-dri", "OpenGL in software, for machine with no card"),
    ("libx11-dev", "headers of X11, from which SDL3 opens its window"),
    ("libxcursor-dev", "headers by which window takes pointer of theme that person chose"),
    ("libxext-dev", "headers of extensions that this part of SDL3 asks for"),
    ("libxfixes-dev", "headers by which window hears of text that other program copied"),
    ("libxi-dev", "headers by which window takes fingers"),
    ("libxrandr-dev", "headers by which window tells one screen from next one"),
    ("make", "runs build that `cmake` configured"),
    ("nodejs", "runs suites on backend of page"),
    ("xdotool", "moves pointer and presses keys as person does, in suite of window"),
    ("xsettingsd", "tells window new scale of screen, as desktop does, in suite of window"),
    ("xvfb", "screen for run on machine that has none"),
    ("zlib1g-dev", "deflate and checksum of PNG file; codec is external concern"),
  ]
    ## List packages, each with reason (Article II.8); `system` prints names alone.
    ##   `builds.nim` lists those of window too, for each user; `test_builds.nim` compares both.
    ##   `wine` asks for Wine too, which no runner installs, since both weigh 1.1 GB there.
  SYSTEM_WINDOWS = [
    ("g++-mingw-w64-x86-64-posix", "compiles SDL3 and program for Windows"),
    ("libz-mingw-w64-dev", "deflate and checksum of PNG file, for program on Windows"),
  ]
    ## List packages that build for Windows needs beside those above, each with its reason.


proc main(): int =
  ## Run subcommand that first argument names.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  # Koch finds subcommands under line below alone, and passes any other form by in silence.
  case paramStr(1)
  of "drive": execCmd("nim r --hints:off tools/window.nim drive")
  of "windows": execCmd("nim r --hints:off tools/window.nim windows")
  of "wine": execCmd("nim r --hints:off tools/window.nim wine")
  of "system":
    for (package, _) in SYSTEM: echo package
    0
  of "system-windows":
    for (package, _) in SYSTEM_WINDOWS: echo package
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
