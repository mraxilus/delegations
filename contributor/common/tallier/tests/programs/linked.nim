## Copy long run through library that program links.
##   `test_guards.nim` builds library of same file first, and gives its path by `-d:linked.library`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof


const SIZE = 4096  ## Count bytes of run.


when appType == "lib":
  proc copyLinked(into, source: pointer, size: csize_t) {.cdecl, dynlib, exportc.} =
    ## Copy bytes inside library, whose compiler does not know how many.
    copyMem(into, source, size)
else:
  import ../../src/tallier/probes


  const LIBRARY {.strdefine: "linked.library".} = ""  ## Locate library.
  {.passL: LIBRARY.}


  var SOURCE, INTO: array[SIZE, uint8]


  proc copyLinked(into, source: pointer, size: csize_t) {.cdecl, importc.}
    ## Name routine of library.


  proc copyAll() {.apart.} = copyLinked(addr INTO, addr SOURCE, csize_t(SIZE))
    ## Copy run through library.


  when isMainModule: copyAll()
