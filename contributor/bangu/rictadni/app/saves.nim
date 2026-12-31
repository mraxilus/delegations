## Save file of person whole, or leave what stood at its path, and print what system took whole.
##   `writeFile`, `close` and exit of program drop last answer of system.
##     So full disk lost index of `tagger` and paid reply of `suggester`, and no error said so
##         (STYLE.md §7).
##   Bytes go into second file beside path, which takes its place once system has each of them.
##     So old file stands until then, and after save that disk refuses.
##     Cost: room for both files, and second one stays where program is killed, as
##         `rictadni_<letters>.writing`.
##   Each answer of C library is read here through `importc`, so no flag is needed.
##     Rejected: `-d:nimPreviewCheckedFlush` in `nim.cfg`, which reaches script of page too.
##   Runs that change one file take turns, else each would write over what others changed.
##     Rejected: file that marks turn, which run that is killed leaves behind.
##   Rejected for now: `glazier/saves`, which pinned clone lacks (`PROVENANCE.md`, Command line).

{.experimental: "strictFuncs".}

import std/[os, oserrors, tempfiles]

when defined(posix):
  from std/posix import EINVAL, ELOOP, ENOTSUP, EWOULDBLOCK, fchmod, fsync, Mode, O_CLOEXEC,
      O_RDONLY, open, stat, Stat, umask


const  #  Bound links that path leads through, and wait for other runs.
  LINKS_MOST {.used.} = 40  # Used by `pathFollowed` on POSIX.
    ## Bound links, as Linux does.
  MS_TURN_MOST = 10_000  ## Bound wait for turn; run of index of 10,000 things takes 15 ms.
  MS_TURN_ASKED = 1  ## Set ms between questions for turn, too short for person to see.


{.push header: "<stdio.h>", importc, sideEffect.}
proc fwrite(bytes: cstring; size, count: csize_t; file: File): csize_t
  ## Give bytes to C library, and count those that it took.

proc fflush(file: File): cint
  ## Give bytes so far to system, with answer 0 where it took them all.

proc fclose(file: File): cint
  ## Close file, with answer 0 where system had no complaint.

proc rename(path, path_new: cstring): cint {.used.}  # Used by `saveFile` on POSIX.
  ## Give file other name in one step, whatever had that name, with answer 0 where system did.
  ##   Library of Windows refuses name that is taken, so `moveFile` serves there.
{.pop.}

when defined(posix):
  {.push header: "<sys/file.h>", importc.}
  let  #  Name lock that one program holds alone, asked for with no wait.
    LOCK_EX: cint
    LOCK_NB: cint

  proc flock(file, act: cint): cint {.sideEffect.}
    ## Lock what handle stands for, with answer 0 where system did; end of program frees it.
  {.pop.}


template need(is_done: bool) =
  ## Raise error of system where call of C library, or of system, is refused.
  if not is_done: raiseOSError(osLastError())


proc give(file: File, text: string) =
  ## Give text to system whole, past what C library holds back, or raise.
  let count = csize_t(text.len)
  need fwrite(cstring(text), 1, count, file) == count
  need fflush(file) == 0


when defined(posix):
  proc rightsPlain(path: string): Mode =
    ## Read rights of file at path, else those that person gives each new file.
    var old: Stat
    if stat(cstring(path), old) == 0: return Mode(int(old.st_mode) and 0o7777)
    let mask = umask(Mode(0o077))  # System tells mask only as it takes other one.
    discard umask(mask)
    Mode(0o666 and not int(mask))


proc isTaken(path: string, is_followed: bool): bool =
  ## Tell whether pipe, device or folder stands at path, whose place rename would take.
  try:
    let info = path.getFileInfo(followSymlink = is_followed)
    info.isSpecial or info.kind == pcDir
  except OSError: false  # Nothing stands there.


proc pathFollowed(path: string): string =
  ## Name file that path leads to, through each link, also one that stands nowhere yet.
  ##   Text is joined as it stands, since join of library takes `..` away with name before it.
  ##   Library does not tell on Windows what link names, so save takes place of link there.
  result = path
  when defined(posix):
    for _ in 1..LINKS_MOST:
      if not result.symlinkExists: return
      let (named, head) = (result.expandSymlink, result.splitPath.head)
      result = if named.isAbsolute or head.len == 0: named else: head & "/" & named
    raiseOSError(OSErrorCode(ELOOP))


proc folder(path: string): string =
  ## Name folder of path as system does, since it follows link before `..` behind it.
  let head = path.splitPath.head
  (if head.len > 0: head else: ".").expandFilename


proc waitTurn*(path: string, ms_most: int = MS_TURN_MOST) {.raises: [OSError].} =
  ## Wait until no other run changes file at path, and hold turn until this program ends.
  ##   Turn is lock on folder, since each save puts new file at path, and folder stays.
  ##     Cost: runs over two files of one folder wait for each other too.
  ##   File system without locks gives no turn, nor does Windows, so last run wins there.
  ##   Turn past bound raises, as where other run is stopped and not ended.
  when defined(posix):
    let handle = open(cstring(path.pathFollowed.folder), O_CLOEXEC or O_RDONLY)
    if handle < 0: return  # Folder that person may write and not read has no turn.
    for _ in 0 .. ms_most div MS_TURN_ASKED:
      if flock(handle, LOCK_EX or LOCK_NB) == 0 or int32(osLastError()) != EWOULDBLOCK: return
      sleep MS_TURN_ASKED
    raise newException(OSError, "Other run holds it")


proc saveFile*(path, text: string, is_private = false) {.raises: [OSError].} =
  ## Save text at path whole, or raise `OSError` and leave what stood there.
  ##   Two runs that save at once each write second file of their own, and last rename wins.
  ##   File keeps rights of old one, and link stays link, since file that it names is saved.
  ##   Private file is for its writer alone, and link at its path is replaced, never followed.
  ##     So nobody else who may write folder leads text elsewhere.
  if path.isTaken(is_followed = not is_private): raise newException(OSError, "Not a plain file")
  let
    target = if is_private: path else: path.pathFollowed
    (file, path_new) = createTempFile("rictadni_", ".writing", target.folder)
  var is_open = true
  try:
    file.give(text)
    when defined(posix):
      # Wait for disk itself, since some disks refuse bytes only then, as one over network.
      #   File system that has no such step is taken as it is.
      need file.getFileHandle.fsync == 0 or int32(osLastError()) in [EINVAL, ENOTSUP]
      # Second file is private from its start, so refusal here leaves it private, and whole.
      if not is_private: discard file.getFileHandle.fchmod(target.rightsPlain)
    is_open = false
    need fclose(file) == 0
    when defined(posix): need rename(cstring(path_new), cstring(target)) == 0
    else: moveFile(path_new, target)
  except OSError:
    if is_open: discard fclose(file)
    discard tryRemoveFile(path_new)
    raise


proc isPrinted*(answer: string): bool =
  ## Print answer on standard output, and tell whether system took it whole; report says why not.
  ##   So `tagger show > copy` on full disk tells that copy is cut.
  try:
    stdout.give(answer)
    true
  except OSError as error:
    stderr.writeLine "Answer should reach standard output whole; got `" & error.msg & "`."
    false
