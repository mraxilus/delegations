discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Hold writers where C library drops failure of its last write.
##   That of Wine 9.0 does so: `fclose` and `fseek` write last bytes, and answer 0 on full disk.
##     So small picture was lost in silence there, while GNU library names full disk.
##   Program answers for both routines itself: linker takes first ones of that name, i.e. below.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, oserrors, times, unittest]

import ../src/glazier

when defined(linux):
  from std/posix import ENOSPC


proc fflush(file: File): cint {.header: "<stdio.h>", importc.}
  ## Give last bytes to system, and answer 0 where it took them all.

proc closeCareless(file: File): cint {.cdecl, exportc: "fclose".} =
  ## Write last bytes, and drop what system says of them; file stays open until program ends.
  discard fflush(file)

proc seekCareless(file: File; at: clong; origin: cint): cint {.cdecl, exportc: "fseek".} =
  ## Write last bytes, and drop what system says of them; no place in full device differs.
  discard fflush(file)


suite "Internal: Careless library":
  test "a full disk is named, though the C library drops it at the end":
    when not defined(linux): skip()  # Only Linux has device that is always full.
    else:
      proc failureOfFilm(count: int): Option[OSErrorCode] =
        ## Write small film, all of which stands in buffer of C library until its end.
        var film = initFilm("/dev/full", 1, 1)
        for _ in 1..count: film.add([0'u32], initDuration(milliseconds = 80))
        film.finish
      check writePng("/dev/full", 1, 1, [0'u32]) == some(OSErrorCode(ENOSPC))
      for count in 1..3: check failureOfFilm(count) == some(OSErrorCode(ENOSPC))
