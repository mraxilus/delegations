discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Hold writer of pictures where zlib finds no memory for its work.
##   Suite answers for zlib itself: linker takes first routine of that name, which is one below.
##     So program holds this suite alone, since no other one could pack picture.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, oserrors, tempfiles, unittest]

import ../src/glazier


const STATUS_MEMORY = cint(-4)  ## Spell answer of zlib that finds no memory, i.e. `Z_MEM_ERROR`.

proc deflateInit(
  stream: pointer; level: cint; version: cstring; size: cint
): cint {.cdecl, exportc: "deflateInit_".} = STATUS_MEMORY
  ## Find no memory, whoever asks.


suite "Internal: Memory of zlib":
  test "a picture that zlib finds no memory for is refused, and the old file stays":
    let folder = createTempDir("glazier_", "")
    defer: removeDir folder
    let path = folder / "picture.png"
    path.writeFile "old file"
    let failure = writePng(path, 1, [Rgb()])
    check failure.isSome and osErrorMsg(failure.get) == "Cannot allocate memory"
    check path.readFile == "old file"
