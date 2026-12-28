## Save file whole, or put back what stood at its path.
##
## Answer of every write is read, those of `fflush` and `fclose` among them.
##   `close` of standard library drops it, and last 4 KiB of file reach system only there.
##     So full disk lost small scene whole, and window said that it was saved.
## File is written over what stood there, whose bytes are held in memory until system has new ones.
##   So link, rights and owner stay as they were, and file that is read-only is refused.
##   File is cut to its new length last, so full disk never takes back room of old bytes.
##   Cost: memory for file that stood there, and program killed mid-save leaves two files mixed.
## System has each byte, and disk may not yet: loss of power right after can still cost file.
## Native alone: browser hands its files over as downloads, and answers for them itself.

{.experimental: "strictFuncs".}

import std/[os, syncio]


const BYTES_HELD_MOST = 1 shl 30
  ## Refuse to write over file larger than this, since its bytes are held in memory.
  ##   1 GiB is over any file that window writes, and expected under free memory of its machine.



#[ File Under Way ]#

type
  Standing {.pure.} = enum  ## Define what can stand at path before file is written there.
    Nothing,  ## Mark path that is free, or link that names nothing yet.
    Bytes,  ## Mark file whose bytes are held.
    Device,  ## Mark device or pipe, which takes what is written and keeps none of it.
    Refused,  ## Mark folder, and file whose bytes cannot be held.

  StoodBefore = object  ## Define what stood at path before file was written there.
    standing: Standing
    bytes: string  ## Hold file that stood there.


proc stoodBefore(path: string): StoodBefore =
  ## Read what stands at `path`, past any link that names it.
  try:
    if path.getFileInfo.isSpecial: return StoodBefore(standing: Standing.Device)
    if path.getFileSize > BYTES_HELD_MOST: return StoodBefore(standing: Standing.Refused)
    StoodBefore(standing: Standing.Bytes, bytes: readFile(path))
  except OSError:
    StoodBefore(standing: if fileExists(path): Standing.Refused else: Standing.Nothing)
  except IOError: StoodBefore(standing: Standing.Refused)


proc openOver(before: StoodBefore; path: string; file: var File): bool =
  ## Open `path` to be written from its start, and tell whether system gave it.
  ##   File that stands there keeps its bytes, so its room is given up by nobody.
  case before.standing
  of Standing.Nothing, Standing.Device: open(file, path, fmWrite)
  of Standing.Bytes: open(file, path, fmReadWriteExisting)
  of Standing.Refused: false


proc fflush(file: File): cint {.header: "<stdio.h>", importc.}
  ## Give system what is held of file, and answer zero where nothing of it was lost.


proc cutHere(file: File): bool =
  ## End file where its last write ended, and tell whether system did.
  if fflush(file) != 0: return false
  when defined(windows):
    proc chsize(handle: FileHandle, count: int64): cint {.header: "<io.h>", importc: "_chsize_s".}
      ## Set length of file, and answer zero where it was set.
  else:
    proc chsize(handle: FileHandle, count: int64): cint {.
      header: "<unistd.h>", importc: "ftruncate"
    .}
      ## Set length of file, and answer zero where it was set.
  chsize(file.getFileHandle, file.getFilePos) == 0


proc closeAnswered(file: File): bool =
  ## Close file, and tell whether system took each byte that was written to it.
  ##   Last bytes are given before close, whose answer C library of Wine 9.0 drops on full disk.
  ##   Error that earlier write met is read too, since `write` of one letter drops its own.
  ##     No test reaches that one: C library of Linux keeps such error until `fclose`.
  proc ferror(file: File): cint {.header: "<stdio.h>", importc.}
    ## Read mark of C that write to file failed; zero where none did.
  proc fclose(file: File): cint {.header: "<stdio.h>", importc.}
    ## Close file of C, and answer zero where nothing of it was lost.
  let is_given = fflush(file) == 0 and ferror(file) == 0
  fclose(file) == 0 and is_given


proc putBack(before: StoodBefore, path: string) =
  ## Put back at `path` what stood there, after write that failed.
  ##   Fits on full disk, since bytes go where they stood.
  ##     Disk that copies on write or compresses can refuse them even so.
  case before.standing
  of Standing.Nothing:
    # Remove what link names, and never link, whose target Windows does not say here.
    if defined(windows) and path.symlinkExists: return
    try: discard tryRemoveFile(path.expandFilename)
    except OSError: discard
  of Standing.Bytes:
    var file: File
    if not open(file, path, fmReadWriteExisting): return
    try:
      file.write before.bytes
      discard cutHere(file)
    except IOError, OSError: discard  # Nothing more can be done for it here.
    discard closeAnswered(file)
  of Standing.Device, Standing.Refused: discard



#[ Saving ]#

template saveWhole*(path: string; file, body: untyped): bool =
  ## Run `body`, which writes `file`, and tell whether system took each byte for `path`.
  ##   Raises nothing for file that cannot be opened or written, and leaves what stood there.
  ##   `body` says that write failed by `IOError`, as each write of standard library does.
  ##     It writes from start to end and never seeks, since file is cut where last write ended.
  block:
    let before = stoodBefore(path)
    var
      file: File
      is_whole = openOver(before, path, file)
    if is_whole:
      try:
        body
        if before.standing == Standing.Bytes: is_whole = cutHere(file)
      except IOError: is_whole = false
      is_whole = closeAnswered(file) and is_whole
      if not is_whole: putBack(before, path)
    is_whole
