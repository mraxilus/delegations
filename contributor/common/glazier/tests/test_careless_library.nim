discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Hold writers where C library drops failure of its last write, or refuses close alone.
##   Library of Wine 9.0 drops it at `fclose`, so small picture was lost in silence there.
##     GNU library names full disk at both `fclose` and `fseek`, and Wine at `fseek` alone.
##     Routines below drop it at both, which is worst that writers can meet.
##   Program answers for both routines itself: linker takes first ones of that name, i.e. below.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest

when defined(linux):
  import std/[options, os, oserrors, times]
  from std/posix import EDQUOT, errno

  import ../src/glazier
  import ./suites/fixtures


  var IS_CLOSE_REFUSED = false  ## Set whether close is refused; mutable, for routine of C below.

  proc fflush(file: File): cint {.header: "<stdio.h>", importc.}
    ## Give last bytes to system, and answer 0 where it took them all.

  proc fpurge(file: File) {.header: "<stdio_ext.h>", importc: "__fpurge".}
    ## Forget bytes that system did not take.

  proc seek(file: cint; at: clong; origin: cint): clong {.header: "<unistd.h>", importc: "lseek".}
    ## Go to place in file of system, or answer -1.

  proc fileno(file: File): cint {.header: "<stdio.h>", importc.}
    ## Name file of system behind file.

  proc writeCareless(file: File) =
    ## Write last bytes, lose those that system refused, and say nothing.
    discard fflush(file)
    fpurge(file)

  proc seekCareless(file: File; at: clong; origin: cint): cint {.cdecl, exportc: "fseek".} =
    ## Go to place in file, after last bytes went their way.
    file.writeCareless
    if seek(file.fileno, at, origin) < 0: -1 else: 0

  proc closeCareless(file: File): cint {.cdecl, exportc: "fclose".} =
    ## Leave file open until program ends, after last bytes went their way.
    file.writeCareless
    if not IS_CLOSE_REFUSED: return 0
    errno = EDQUOT
    -1


  proc failureOfFilm(path: string, count: int): Option[OSErrorCode] =
    ## Write small film, all of which stands in buffer of C library until its end.
    var film = initFilm(path, 1, 1)
    for _ in 1..count: film.add([0'u32], initDuration(milliseconds = 80))
    film.finish


suite "Internal: Careless library":
  test "a full disk is named, though the C library drops it at the end":
    when not defined(linux): skip()  # Only Linux has device that is always full.
    else:
      check writePng("/dev/full", 1, 1, [0'u32]) == some(OSErrorCode(ENOSPC))
      for count in 1..3: check failureOfFilm("/dev/full", count) == some(OSErrorCode(ENOSPC))


  test "a film whose end the system cuts is named, though its count fits at the start":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "film.png"
        check failureOfFilm(path, 3).isNone
        let whole = int(path.getFileSize)
        for cut in 60 ..< whole:  # Count stands before byte 53.
          bounded(cut, is_lifted = false):
            check failureOfFilm(path, 3) == some(OSErrorCode(EFBIG))


  test "a close that the system refuses is named, as over a quota of a network disk":
    when not defined(linux): skip()  # Routines above stand on Linux alone.
    else:
      withFolder folder:
        for is_refused in [false, true]:
          IS_CLOSE_REFUSED = is_refused
          let expected = if is_refused: some(OSErrorCode(EDQUOT)) else: none(OSErrorCode)
          check writePng(folder / "picture.png", 1, 1, [0'u32]) == expected
          check failureOfFilm(folder / "film.png", 2) == expected
