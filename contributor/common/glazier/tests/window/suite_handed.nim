## Hold folder that person on Windows gets, from inside program that stands in it.
##   `tools/window.nim windows` lays it out by same step that each project calls (`builds.nim`).
##     So no suite runs beside it, where program stands alone.

{.experimental: "strictFuncs".}

import std/[os, strutils, unittest, widestrs]


const  #  Name parts that need their terms, and way to try font face.
  PARTS = [
    ("gcc", "RUNTIME LIBRARY EXCEPTION"), ("mingw_w64", "winpthreads"), ("nim", "Andreas Rumpf"),
    ("sdl3", "Sam Lantinga"), ("sdl3_hidapi", "Alan Ott"), ("sdl3_yuv2rgb", "Adrien Descamps"),
    ("skia", "The Android Open Source Project"), ("zlib", "Mark Adler"),
  ]
    ## List parts that glazier brings into program, each with words that its licence holds.
  FONT_PRIVATE = 0x10  ## Ask Windows to keep font face to this program, i.e. `FR_PRIVATE`.

proc addFontFace(path: WideCString, flags: uint32, reserved: pointer): cint
  {.dynlib: "gdi32", importc: "AddFontResourceExW", stdcall.}
  ## Give Windows font face from file, and get count of those that it read.


proc countFontFaces(path: string): int =
  ## Count font faces that Windows reads from file.
  int(addFontFace(newWideCString(path), FONT_PRIVATE, nil))



suite "Folder for a Person":
  test "it holds one program, the text for a person, and each licence":
    var programs: seq[string]
    for path in walkFiles(getAppDir() / "*.exe"): programs.add path
    check programs == [getAppFilename()]
    let text = readFile(getAppDir() / "README.txt")
    check text.count("\r\n") == 2 and text.count('\n') == 2
    check "Prosperity" in readFile(getAppDir() / "LICENSE.md")
    check "SIL OPEN FONT LICENSE" in readFile(getAppDir() / "fonts" / "LICENSE.txt")
    for (part, words) in PARTS:
      checkpoint part
      check words in readFile(getAppDir() / "licences" / part & ".txt")


  test "the program names no folder of the machine that built it":
    # `check` names each file of suite whole, so file of compiler speaks for others.
    #   Its path is joined here, since program would else hold it as text of this test.
    let is_named = ["/lib/system", "orc.nim"].join("/") in readFile(getAppFilename())
    check not is_named


  test "Windows reads the font face that was unpacked for a window, and not one that is cut":
    let
      path = getAppDir() / "fonts" / "commit-mono-latin-400-normal.otf"
      path_cut = getTempDir() / "cut.otf"
      bytes = readFile(path)
    check path.countFontFaces == 1
    writeFile(path_cut, bytes[0..<bytes.len div 2])
    check path_cut.countFontFaces == 0
    removeFile(path_cut)
