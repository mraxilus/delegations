## Write file whole, or leave it as it was where system refuses its text.
##   `writeFile` drops last answer of system (STYLE.md §7).
##     So full disk cut up to 4,095 bytes off end of log of claims, and rows counted as written were
##         gone (#2138).
##   Text goes to second file beside, which takes name of file only once system took each byte.
##     So process that stops between two steps leaves file whole too.
##   Each process gives its second file name of its own, so no two write one.
##     Last to rename wins, and rows that it did not read before are gone (choice).
##     Cost: process killed in middle leaves its second file, which no later write takes over.
##   Rejected: write over file in place, after system gave room for it (#2134).
##     It keeps link and rights of source, and log of claims has neither.
##     Process that stops while it writes leaves file that holds part of both texts.
##   Rejected: `saves.nim` of `contributor/common/glazier`, which keeps both, in over 700 lines.
##   Cost: disk needs room for both files at once.
##   Cost: nothing asks disk to keep text (`fsync`), so power that fails can still lose last write.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, oserrors]


#  Bind calls of C library whose answers standard library drops.
proc fflush(file: File): cint {.header: "<stdio.h>", importc, sideEffect.}
  ## Give system each byte held back, with answer 0 where it took them.
  ##   Some library drops refusal at `fclose` alone, as that of Wine 9.0 does.
proc fclose(file: File): cint {.header: "<stdio.h>", importc, sideEffect.}
  ## Close file, with answer 0 where system had no complaint.


proc pathSecond*(path: string): string =
  ## Name file that this process writes first, beside file at path.
  ##   Suite puts folder there, so that system refuses that file alone.
  path & "." & $getCurrentProcessId() & ".new"


proc writeWhole*(path, text: string) =
  ## Write text over file at path, or as new file there.
  ##   `IOError` names file and reason where system refuses it, and file then stays as it was.
  let written = path.pathSecond
  var
    file: File
    is_open = false
  try:
    is_open = file.open(written, fmWrite)
    if not is_open: raiseOSError osLastError()
    file.write text
    if fflush(file) != 0: raiseOSError osLastError()
    is_open = false  # Library frees file at `fclose`, whatever it answers.
    if fclose(file) != 0: raiseOSError osLastError()
    moveFile(written, path)
  except IOError, OSError:
    let reason = getCurrentExceptionMsg()
    if is_open: discard fclose(file)
    discard tryRemoveFile(written)
    raise newException(IOError, "System refuses file, which stays as it was (" & reason &
      "); got `" & path & "`.")
