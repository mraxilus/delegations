## Run `Windows` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import std/sequtils

import ./fixtures
import ../../src/desktop/outside
import ../../tools/[alike, catalogue, windows]


const PACKAGE = """
# Package description; its version = "9.9.9" is no line of its own.

version = "0.1.30"
author = "Somebody"
"""  ## Hold package description, with word that search for version could take first.



suite "Windows":
  test "a version is read from its own line of the package description":
    check versionPackage(PACKAGE) == "0.1.30"
    check versionPackage("author = \"Somebody\"") == ""  # Nothing stands in for missing one.


  test "each scale of screen that the walks ask for is one that Windows offers":
    # Windows offers steps of 25%, and its registry holds each in dots to inch.
    for (_, scale, _) in WALKS_ALIKE: check densityScreen(scale) mod 24 == 0
    check densityScreen("1") == 96
    check densityScreen("1.5") == 144


  test "the text beside the program names its version and source, in lines of Windows":
    let text = readme("0.1.30", "commit 0123")
    check "PGA Visualiser 0.1.30 for Windows" in text
    check "Source: commit 0123" in text
    check text.count('\n') == text.count("\r\n")  # No line ends as those of Linux do.
    for line in text.splitLines: check line.len <= 80


  test "the font faces inside Dear ImGui are licensed by each notice of its source":
    const source = """
// File: 'One.ttf'
// MIT License / Copyright (c) 2004 Somebody
static const int one = 1;
// MIT license / Copyright (c) 2026 Another
"""
    const licence = "The MIT License (MIT)\n\nCopyright (c) 2014 Owner\n\n" &
      "Permission is hereby granted, free of charge.\n"
    check licenceFaces(source, licence) == "The MIT License (MIT)\n\n" &
      "Copyright (c) 2004 Somebody\nCopyright (c) 2026 Another\n\n" &
      "Permission is hereby granted, free of charge.\n"
    expect AssertionDefect: discard licenceFaces("// No notice.", licence)
    expect AssertionDefect: discard licenceFaces(source, "Other terms.")


  test "a part with a licence of its own that the folder does not name is found":
    let paths = [
      "sdl3/src/hidapi/LICENSE-orig.txt", "sdl3/src/hidapi/LICENSE.txt",
      "sdl3/src/video/yuv2rgb/LICENSE", "sdl3/src/video/yuv2rgb/yuv_rgb.c",
      "sdl3/src/video/SDL_video.c",
    ]
    check paths.foldersUnnamed([]) == @["sdl3/src/hidapi", "sdl3/src/video/yuv2rgb"]
    check paths.foldersUnnamed(paths[0..0]) == @["sdl3/src/video/yuv2rgb"]  # One choice is enough.
    check paths.foldersUnnamed([paths[1], paths[2]]).len == 0


  test "each run stands on one line, its settings first, and the mouse of the system has one":
    let
      runs = @[
        (name: "a run", settings: @["PGA_FONT=/none.ttf"], flags: @["--hidden", "--drive-keys"]),
        (name: "another", settings: default(seq[string]), flags: @["--hidden"]),
      ]
      lines = runs.runsWindows.toLines.splitLines
    check lines[0] == "PGA_FONT=/none.ttf --hidden --drive-keys"
    check lines[1] == "--hidden"
    check lines[2].startsWith("--drive-outside ")
    check "--hidden" notin lines[2]  # Windows gives mouse to no window that is hidden.
    check lines[3..^1] == @[""]


  test "a blank inside a word of a run is refused, since it would part that word":
    for word in ["--load-scene:a b", ""]:
      expect AssertionDefect:
        discard @[(name: "a run", settings: default(seq[string]), flags: @[word])].toLines


  test "the tabs of help that the runs open are those of the program":
    const source = staticRead("../../src/pga_visualiser/help.nim")
    check source.keysEnum("HelpPath").mapIt(it.toLowerAscii) == HelpPath.mapIt(it.identifier)


  test "a place on the screen that the mouse is sent to falls back to its own pixel":
    # Windows gives pixel that holds share, i.e. share * extent div 65536.
    for extent in [768, 1024, 1900, 3000, 3840]:
      for pixel in 0..<extent: check pixel.toShare(extent) * extent div SHARES_SCREEN == pixel
