## Hold folder that person on Windows gets, from inside program that stands in it.
##   `tools/window.nim windows` lays it out by same step that each project calls (`builds.nim`).
##     So no suite runs beside it, where program stands alone.

{.experimental: "strictFuncs".}

import std/[os, strutils, unittest, widestrs]


const  #  Name parts that need their terms, and way to try font face.
  PARTS = ["gcc", "mingw_w64", "nim", "sdl3", "skia", "zlib"]
    ## List parts that glazier brings into program.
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
    for part in PARTS:
      checkpoint part
      check readFile(getAppDir() / "licences" / part & ".txt").len > 500


  test "Windows reads the font face that was unpacked for a window, and not one that is cut":
    let
      path = getAppDir() / "fonts" / "commit-mono-latin-400-normal.otf"
      path_cut = getTempDir() / "cut.otf"
      bytes = readFile(path)
    check path.countFontFaces == 1
    writeFile(path_cut, bytes[0..<bytes.len div 2])
    check path_cut.countFontFaces == 0
    removeFile(path_cut)
