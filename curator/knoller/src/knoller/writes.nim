## Write each file that run changed, or none where system refuses room for one.
##   `writeFile` cuts file first, and drops last answer of system (STYLE.md §7).
##     So full disk took end of source away, while run said `fixed`.
##   Bytes past end of old text go first, over all files, since they alone need new room.
##     Where system refuses them, each file is cut back to its old length, so none has changed.
##   Then text goes over old bytes, whose room stands already.
##     File is cut last, where its text is shorter than old one.
##   File is written in place, so link stays link, and rights, account and other names stay.
##
##   Rejected: second file beside each, which takes its name.
##     It loses link, account and other names, unless it does as `saves.nim` of
##         `contributor/common/glazier`, in over 700 lines.
##   Cost: kill while run writes leaves file that holds part of each text, as `writeFile` did.
##   Cost: disk that copies on write can refuse bytes over old ones too.
##     File then holds part of each text, and refusal says so.

{.experimental: "strictFuncs".}

import std/[os, oserrors]

when not defined(windows):
  import std/posix

#  Bind calls of C library whose answers standard library drops.
proc fwrite(bytes: pointer; size, count: csize_t; file: File): csize_t {.
  header: "<stdio.h>", importc, sideEffect
.}
  ## Give bytes to C library, and count those that it took.

proc fflush(file: File): cint {.importc, sideEffect, header: "<stdio.h>".}
  ## Give system each byte held back, with answer 0 where it took them.

proc fclose(file: File): cint {.importc, sideEffect, header: "<stdio.h>".}
  ## Close file, with answer 0 where system had no complaint.

when defined(windows):
  proc setLength(file: FileHandle, length: int64): cint {.
    header: "<io.h>", importc: "_chsize_s", sideEffect
  .}
    ## Cut file to length, with answer 0 where system did.
else:
  proc setLength(file: FileHandle, length: int64): cint = ftruncate(file, Off(length))
    ## Cut file to length, with answer 0 where system did.


proc put(path, text: string; first, after: int) =
  ## Write bytes `first` to `after` of text over same bytes of file, or raise error of system.
  let
    file = open(path, fmReadWriteExisting)
    count = csize_t(max(after - first, 0))
  file.setFilePos first
  let
    is_taken = (count == 0 or fwrite(addr text[first], 1, count, file) == count) and
        fflush(file) == 0
    error = osLastError()
    is_closed = fclose(file) == 0
  if not is_taken: raiseOSError(error)
  if not is_closed: raiseOSError(osLastError())


proc cut(path: string, length: int) =
  ## Cut file to length, or raise error of system.
  let
    file = open(path, fmReadWriteExisting)
    is_cut = setLength(file.getFileHandle, length) == 0
    error = osLastError()
  discard fclose(file)  # No byte waits here.
  if not is_cut: raiseOSError(error)


proc writeFiles*(files: openArray[(string, string)]): string =
  ## Write text of each file over it, and say why system refuses one; empty where it takes each.
  ##   Files are given as path and text, and each stands already.
  var lengths: seq[int]  # Old length of each file, in order.

  # Ask room for each text that is longer than its file, and give it back where one is refused.
  for (path, text) in files:
    try:
      lengths.add int(path.getFileSize)
      path.put(text, min(lengths[^1], text.len), text.len)
    except IOError, OSError:
      let reason = getCurrentExceptionMsg()
      for k, length in lengths:
        try:
          if files[k][0].getFileSize > length: files[k][0].cut(length)
        except IOError, OSError:
          return "System refuses to cut file back, which now ends in part of new text (" &
              getCurrentExceptionMsg() & "); got `" & files[k][0] & "`."
      return "System refuses file, so run writes none (" & reason & "); got `" & path & "`."

  # Write text over old bytes, which need no room.
  for k, (path, text) in files:
    try:
      path.put(text, 0, min(lengths[k], text.len))
      if text.len < lengths[k]: path.cut(text.len)
    except IOError, OSError:
      return "System refuses rest of file, which now holds part of old text and of new (" &
          getCurrentExceptionMsg() & "); got `" & path & "`."
