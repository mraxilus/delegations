## Write each file that run changed, or none where system refuses one.
##   `writeFile` cuts file first, and drops last answer of system (STYLE.md §7).
##     So full disk took end of source away, while run said `fixed`.
##   Bytes past end of old text go first, over all files, since they alone need new room.
##     Where system refuses them, each file is cut back to its old length, so none has changed.
##   Then text goes over old bytes, whose room stands already.
##     File is cut last, where its text is shorter than old one.
##   File is written in place, so link stays link, and rights, account and other names stay.
##   Refusal names each file that can hold part of both texts after it.
##   Two paths can name one file, as two hard links do.
##     Equal texts are written once, and run that gives two texts is refused, since one would go.
##
##   Rejected: second file beside each, which takes its name.
##     It loses link, account and other names, unless it does as `saves.nim` of
##         `contributor/common/glazier`, in over 700 lines.
##   Cost: kill while run writes leaves file that holds part of each text, as `writeFile` did.
##   Cost: disk that copies on write can refuse bytes over old ones too.
##     File then holds part of each text, since nothing could write old one back there.

{.experimental: "strictFuncs".}

import std/[options, os, oserrors, sequtils, strutils, tables]

when not defined(windows):
  import std/posix


#  Bind calls of C library whose answers standard library drops.
proc fwrite(bytes: pointer; size, count: csize_t; file: File): csize_t {.
  importc, sideEffect, header: "<stdio.h>"
.}
  ## Give bytes to C library, and count those that it took.

proc fflush(file: File): cint {.importc, sideEffect, header: "<stdio.h>".}
  ## Give system each byte held back, with answer 0 where it took them.

proc fclose(file: File): cint {.importc, sideEffect, header: "<stdio.h>".}
  ## Close file, with answer 0 where system had no complaint.

when defined(windows):
  proc setLength(file: FileHandle, length: int64): cint {.
    sideEffect, header: "<io.h>", importc: "_chsize_s"
  .}
    ## Cut file to length, with answer 0 where system did.
else:
  proc setLength(file: FileHandle, length: int64): cint = ftruncate(file, Off(length))
    ## Cut file to length, with answer 0 where system did.


const REFUSAL_WHOLE = "System refuses file, so run writes none"
  ## Open message of refused run that leaves each file as it was.


type Standing = object  ## Define file as it stands before run writes it.
  path: string
  text: string  ## Hold text that run writes over it.
  length: int  ## Count bytes that it holds.


proc reason(): Option[string] = some(osErrorMsg(osLastError()))
  ## Say why system refused last call.
  ##   Answer stands apart from text, since system can refuse and name no cause.


proc change(file: Standing; first, after: int; should_cut = false): Option[string] =
  ## Write bytes `first` to `after` of text over same bytes of file, and end file there where
  ##     `should_cut`; say why system refuses, `none` where it takes them.
  var handle: File
  if not handle.open(file.path, fmReadWriteExisting): return reason()
  let count = csize_t(max(after - first, 0))
  handle.setFilePos first
  let is_taken = (count == 0 or fwrite(addr file.text[first], 1, count, handle) == count) and
    fflush(handle) == 0 and (not should_cut or setLength(handle.getFileHandle, after) == 0)
  if not is_taken: result = reason()
  if fclose(handle) != 0 and result.isNone: result = reason()


proc restored(files: openArray[Standing]): seq[string] =
  ## Cut each file that grew back to its old length, and list path of each that system refuses.
  for file in files:
    let is_grown = try: file.path.getFileSize > file.length except OSError: false
    if is_grown and file.change(file.length, file.length, should_cut = true).isSome:
      result.add file.path


proc refusal(what, path, reason: string; broken: openArray[string] = []): string =
  ## Say what system refuses and why, then name each file that can hold part of both texts.
  result = what & (if reason.len > 0: " (" & reason & ")" else: "") & "; got `" & path & "`."
  if broken.len > 0:
    result.add "\nFile can hold part of old text and of new; got " &
        broken.mapIt("`" & it & "`").join(", ") & "."


proc writeFiles*(files: openArray[(string, string)]): string =
  ## Write text of each file over it, and say why system refuses one; empty where it takes each.
  ##   Files are given as path and text, and each stands already.
  var
    standing: seq[Standing]
    lut_place_by_id: Table[(DeviceId, FileId), int]  # Place in `standing` of file on disk.

  # Read what stands, and refuse file that is absent, or that two paths give two texts.
  for (path, text) in files:
    try:
      let info = path.getFileInfo
      if info.id in lut_place_by_id:
        if standing[lut_place_by_id[info.id]].text == text: continue
        return refusal("Two paths give one file two texts, so run writes none", path, "")
      lut_place_by_id[info.id] = standing.len
      standing.add Standing(path: path, text: text, length: int(info.size))
    except OSError as error:
      return refusal(REFUSAL_WHOLE, path, osErrorMsg(OSErrorCode(error.errorCode)))

  # Ask room for each text that is longer than its file, and give it back where one is refused.
  for file in standing:
    let reason = file.change(min(file.length, file.text.len), file.text.len)
    if reason.isSome: return refusal(REFUSAL_WHOLE, file.path, reason.get, standing.restored)

  # Write text over old bytes, which need no room, and give later files back where one is refused.
  for k, file in standing:
    let
      after = min(file.length, file.text.len)
      reason = file.change(0, after, should_cut = file.text.len < file.length)
    if reason.isSome:
      let broken = @[file.path] & standing[k..^1].restored
      return refusal(
        "System refuses file, once run wrote " & $k & " of " & $standing.len,
        file.path,
        reason.get,
        broken.deduplicate,
      )
