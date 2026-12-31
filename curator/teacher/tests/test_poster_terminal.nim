discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=128 -d:works.points=2000"
"""
## Verify that program writes poster of each picture to file, whatever count of cores draws it.
##   Suite compiles program at its own sizes, and reads file as viewer of pictures does.
##     Reader here takes one form of PNG alone, i.e. that which `glazier/pictures` writes.
##       Suite of glazier holds each rule of format, so this one asks for right pixels.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, oserrors, osproc, sequtils, strformat, strutils, tempfiles, unittest]

import ../src/[teacher, works]
import ../src/works/posters


const  #  Locate program, and give head of each file that it writes.
  PATH_PROGRAM = currentSourcePath().parentDir.parentDir / "app" / "poster_terminal.nim"
  SIGNATURE = "\x89PNG\r\n\x1a\n"  ## Hold bytes that open each PNG file.
  STRIDE = 3 * SIDE_POSTER + 1  ## Count bytes of row: its filter, then three lights for each pixel.

var STUDIO_SUITE: Studio  ## Hold works in global, since their size would cross stack.


{.passL: "-lz".}
proc uncompress(
  into: ptr char, room: ptr culong, packed: ptr char, count: culong
): cint {.importc, header: "<zlib.h>".}
  ## Unpack whole stream of zlib, and give 0 where it ends well.


func number(bytes: string, at: int): int =
  ## Read number of four bytes, greatest first.
  for i in 0..3: result = result shl 8 or int(bytes[at+i])


proc readPixels(path: string): seq[uint32] =
  ## Read pixels of square picture of 8 bits: red, green and blue, with no part transparent.
  let bytes = readFile(path)
  doAssert bytes.startsWith(SIGNATURE), &"File should be PNG; got `{path}`."

  # Gather image data of each chunk: count of its bytes, its name, its data, then checksum.
  var
    packed = ""
    at = SIGNATURE.len
  while at < bytes.len:
    let (count, name) = (bytes.number(at), bytes[at + 4 ..< at + 8])
    if name == "IHDR": doAssert (bytes.number(at + 8), bytes.number(at + 12)) ==
        (SIDE_POSTER, SIDE_POSTER), "Picture should have side of poster."
    if name == "IDAT": packed.add bytes[at + 8 ..< at + 8 + count]
    at += 12 + count

  # Unpack rows, each behind its filter, which writer leaves at none.
  var
    rows = newString(STRIDE * SIDE_POSTER)
    room = culong(rows.len)
  doAssert uncompress(addr rows[0], addr room, addr packed[0], culong(packed.len)) == 0,
    "Image data should unpack."
  doAssert int(room) == rows.len, &"Rows should fill picture; got `{room}` bytes."
  for row in 0..<SIDE_POSTER:
    doAssert rows[row*STRIDE] == '\0', &"Row `{row}` should take no filter."
    for column in 0..<SIDE_POSTER:
      let start = row * STRIDE + 1 + 3 * column
      result.add uint32(rows[start]) or uint32(rows[start+1]) shl 8 or
        uint32(rows[start+2]) shl 16 or 0xff00_0000'u32



suite "Posters of terminal":
  test "program writes same picture as one part draws, and refuses other arguments":
    let folder = createTempDir("teacher_posters_", "")
    defer: removeDir(folder)
    let
      program = folder / "poster"
      (output, code) = execCmdEx(&"nim c --hints:off -d:release -d:teacher.modulus={MODULUS} " &
        &"-d:works.side={SIDE} -d:works.points={POINTS_LIVE} --nimcache:{folder}/cache " &
        &"-o:{program} {PATH_PROGRAM}")
    doAssert code == 0, &"Program should compile; got `{output}`."

    # Read each picture back, and hold it against same scene that suite draws in one part.
    STUDIO_SUITE.prepare
    for work in WorkDrawn.low..WorkDrawn.high:
      let path = folder / &"{work}.png"
      check execCmdEx(&"{program} {($work).toLowerAscii} {path}") == ("", 0)
      STUDIO_SUITE.draw(work, 0, [], {}, false)
      check readPixels(path) == STUDIO_SUITE.toScene(work).draw

    # Refuse what is no picture, and say which file could not be written, and why.
    for arguments in ["", "lace", "texts texts.png", &"lace {folder}/a.png more"]:
      let (printed, code) = execCmdEx(&"cd {folder} && {program} {arguments}")
      check code == 2
      check printed.startsWith("Usage: ")
    for path, error in {&"{folder}/none/a.png": 2, "/dev/full": 28}.items:  # Numbers of Linux.
      check execCmdEx(&"{program} lace {path}") == (&"Poster should be written to `{path}`; " &
        &"got `{osErrorMsg(OSErrorCode(error))}`.\n", 1)
    check folder.walkDir.toSeq.countIt(it.path.endsWith(".png")) == 3
