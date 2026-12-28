discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=128 -d:works.points=2000"
"""
## Verify that program writes poster of each picture to file, whatever count of cores draws it.
##   Suite compiles program at its own sizes, and reads file as viewer of pictures does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strformat, strutils, tempfiles, unittest]

import ../src/[teacher, works]
import ../src/works/posters


const  #  Locate program, and give head of each file that it writes.
  PATH_PROGRAM = currentSourcePath().parentDir.parentDir / "app" / "poster_terminal.nim"
  HEAD = &"P6\n{SIDE_POSTER} {SIDE_POSTER}\n255\n"  ## Hold head of square picture of 8 bits.

var STUDIO_SUITE: Studio  ## Hold works in global, since their size would cross stack.


func toPixel(bytes: string, at: int): uint32 =
  ## Read pixel of file by its place: red, green and blue, with no part transparent.
  let start = HEAD.len + 3 * at
  uint32(bytes[start]) or uint32(bytes[start+1]) shl 8 or uint32(bytes[start+2]) shl 16 or
      0xff00_0000'u32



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
      let path = folder / &"{work}.ppm"
      check execCmdEx(&"{program} {($work).toLowerAscii} {path}") == ("", 0)
      STUDIO_SUITE.draw(work, 0, [], Form.Lean, false)
      let
        bytes = readFile(path)
        pixels = STUDIO_SUITE.toScene(work).draw
      check bytes.startsWith(HEAD)
      check bytes.len == HEAD.len + 3 * CELLS_POSTER
      check toSeq(0..<CELLS_POSTER).allIt(bytes.toPixel(it) == pixels[it])

    # Refuse what is no picture, and say what file could not be written.
    for arguments in ["", "lace", "texts texts.ppm", &"lace {folder}/a.ppm more"]:
      let (printed, code) = execCmdEx(&"cd {folder} && {program} {arguments}")
      check code == 2
      check printed.startsWith("Usage: ")
    check execCmdEx(&"{program} lace {folder}/none/a.ppm").exitCode == 1
    check folder.walkDir.toSeq.countIt(it.path.endsWith(".ppm")) == 3
