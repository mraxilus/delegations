discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Hold writers of pictures and films where zlib finds no memory for its work.
##   Suite answers for zlib itself: linker takes first routine of that name, which is one below.
##     So program holds this suite alone, since no other one could pack anything.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, oserrors, tempfiles, times, unittest]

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
    let failure = writePng(path, 1, 1, [0'u32])
    check failure.isSome and osErrorMsg(failure.get) == "Cannot allocate memory"
    check path.readFile == "old file"


  test "a film that zlib finds no memory for is refused at its end":
    let folder = createTempDir("glazier_", "")
    defer: removeDir folder
    proc failureOfFilm(): Option[OSErrorCode] =
      ## Write film of two frames, neither of which can be packed.
      var film = initFilm(folder / "film.png", 1, 1)
      for _ in 1..2: film.add([0'u32], initDuration(milliseconds = 80))
      film.finish
    let failure = failureOfFilm()
    check failure.isSome and osErrorMsg(failure.get) == "Cannot allocate memory"
