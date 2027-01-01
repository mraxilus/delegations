## Put recording and log on disk, in files that phone opened.
##
##   |--------|--------------------------------------------------------------|
##   | Code   | Meaning                                                      |
##   |--------|--------------------------------------------------------------|
##   | Disk   | files of recording that are open, and folder of app          |
##   | Load   | all that waited for disk at one moment                       |
##   | due    | name of file that phone should open next                     |
##   | unload | take from core what waits for disk                           |
##   | write  | put it on disk, as far as disk takes it                      |
##   | settle | tell core what disk took, and whether recording is whole now |
##   |--------|--------------------------------------------------------------|
##
##   Disk works in three steps, since caller lets core go while `write` runs.
##     So slow card never holds up radio.
##   File stays open until disk has all of it, and what disk refused goes back to core.
##   Phone opens each file itself, and hands on its number, so nothing here knows of Kotlin.
##     So suite writes real files by same code that phone runs.

{.experimental: "strictFuncs".}

import std/[options, os, posix, strformat]

import ./cores
import ../capture/forms


type
  Disk* = object  ## Define files that are open.
    folder*: string  ## Hold folder that app keeps for itself.
    handles: seq[tuple[name: string, handle: cint]]  ## Hold each file; -1 once it is closed.

  Part = object  #  Define what goes to one file.
    handle: cint
    name: string
    bytes: seq[byte]
    taken: int  ## Count bytes that disk took.
    is_closed: bool

  Load* = object  ## Define all that waited for disk.
    closed*: seq[string]  ## Name files that are whole now.
    parts: seq[Part]
    lines, trouble: string
    settings: Option[seq[byte]]
    is_anew, is_refused: bool


const
  FILE_SETTINGS* = "settings"
  FILE_DIARY* = "diary.txt"


func due*(disk: Disk, core: Core): string =
  ## Name file that recording needs next, and its kind on line of its own, or nothing.
  if core.night.isNone: return
  for file in core.night.get.files:
    var is_open = false
    for held in disk.handles: is_open = is_open or held.name == file.name
    if not is_open: return &"{file.name}\n{file.kind}"


func open*(disk: var Disk; name: string; handle: cint) = disk.handles.add (name, handle)
  ## Take file that phone opened, as number that system gave it.


func unload*(disk: Disk; core: var Core; at: uint64): Load =
  ## Take from core what waits for disk.
  result.is_refused = core.isRefused(at)
  if core.night.isSome:
    for file in core.night.get.files.mitems:
      for held in disk.handles:
        if held.name != file.name or held.handle < 0: continue
        result.parts.add Part(handle: held.handle, name: file.name, is_closed: file.is_closed)
        swap(result.parts[^1].bytes, file.bytes)
  swap(result.lines, core.diary.fresh)
  swap(result.is_anew, core.diary.is_anew)
  if core.is_dirty: result.settings = some(core.settings.toForm)
  core.is_dirty = false


proc write(handle: cint, bytes: openArray[byte]): int =
  ## Write bytes to file, and say how many of them disk took.
  while result < bytes.len:
    let count = posix.write(handle, unsafeAddr bytes[result], bytes.len - result)
    if count < 0 and errno == EINTR: continue
    if count <= 0: return
    result += count


proc write*(disk: var Disk, load: var Load) =
  ## Put load on disk, as far as disk takes it, and close each file that is whole.
  for part in load.parts.mitems:
    part.taken = part.handle.write(part.bytes)
    let is_whole = part.taken == part.bytes.len
    if not is_whole: load.trouble = $strerror(errno)
    if not part.is_closed or not (is_whole or load.is_refused): continue
    if part.handle.close != 0: load.trouble = $strerror(errno)
    load.closed.add part.name
    for held in disk.handles.mitems:
      if held.name == part.name: held.handle = -1  # Name stays, so nobody opens it again.
  try:
    if load.lines.len > 0 or load.is_anew:
      let file = open(disk.folder / FILE_DIARY, if load.is_anew: fmWrite else: fmAppend)
      defer: file.close
      file.write load.lines
    if load.settings.isSome:
      writeFile(disk.folder / (FILE_SETTINGS & ".new"), load.settings.get)
      moveFile(disk.folder / (FILE_SETTINGS & ".new"), disk.folder / FILE_SETTINGS)
  except OSError, IOError: load.trouble = getCurrentExceptionMsg()


func settle*(disk: var Disk; core: var Core; at: uint64; load: Load) =
  ## Tell core what disk took, and whether it has all of recording now.
  for part in load.parts:
    core.count part.taken
    if part.taken < part.bytes.len:
      core.giveBack part.name, part.bytes.toOpenArray(part.taken, part.bytes.high)
  var is_whole = core.night.isNone or disk.handles.len == core.night.get.files.len
  core.stored at, load.trouble, is_whole
  if core.phase != Phase.Saving: return
  for file in core.night.get.files: is_whole = is_whole and file.bytes.len == 0
  for held in disk.handles: is_whole = is_whole and held.handle < 0
  if not is_whole and not core.isRefused(at): return
  core.saved at
  disk.handles.setLen 0
