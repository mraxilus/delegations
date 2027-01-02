## Save file of person whole, or say why not, and print what system took whole.
##   `writeFile`, `close` and exit of program drop last answer of system.
##     So full disk would lose index of `tagger` and paid reply of `suggester`, and no error would
##         say so (STYLE.md §7).
##   `glazier/saves` saves file, and this module turns its error to exception.
##     Bytes go into second file beside path, which takes its place once system has each of them.
##       So old file stands until then, and after save that full disk refuses.
##     Second file is copied over old one where rename would lose other name or owner of old one.
##       Cost: disk that fails in copy, or program killed there, leaves old file broken.
##         Second file is then whole one, and it stays there, as `glazier_1.part`.
##     Cost: room for both files.
##   Answers for output are read here through `importc`, so no flag is needed.
##     Rejected: `-d:nimPreviewCheckedFlush` in `nim.cfg`, which reaches script of page too.
##   Runs that change one file take turns, else each would write over what others changed.
##     Rejected: file that marks turn, which run that is killed leaves behind.

{.experimental: "strictFuncs".}

import std/[options, os, oserrors, strutils]

when defined(posix):
  import std/[monotimes, times]
  from std/posix import close, ELOOP, EWOULDBLOCK, O_CLOEXEC, O_RDONLY, open

import glazier/saves


type Turn* = object  ## Define turn that this run holds on file, from `waitTurn` to `endTurn`.
  handle: Option[FileHandle]
    ## Hold open folder; `none` where file system gives no turn.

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


proc isTaken(path: string): bool =
  ## Tell whether pipe, device or folder stands at path, which holds no index and no exchange.
  ##   Link there counts as what it leads to, also for private save, which would replace link.
  ##   Pipe that nobody reads would hold save for good, and device would drop what it was given.
  try:
    let info = path.getFileInfo
    info.isSpecial or info.kind == pcDir
  except OSError: false  # Nothing stands there.


proc pathFollowed(path: string): string =
  ## Name file that path leads to, through each link, also one that stands nowhere yet.
  ##   Text is joined as it stands, since join of library takes `..` away with name before it.
  ##   Library does not tell on Windows what link names, so save takes place of link there.
  result = path
  when defined(posix):
    for _ in 0..LINKS_MOST:  # Last pass asks where last link led.
      if not result.symlinkExists: return
      let (named, head) = (result.expandSymlink, result.splitPath.head)
      result = if named.isAbsolute or head.len == 0: named else: head & "/" & named
    raiseOSError(OSErrorCode(ELOOP))


proc folder(path: string): string =
  ## Name folder of path as text that library can join, i.e. with no `..` behind link.
  ##   Library takes `..` away with name before it, and system follows that name first.
  ##   System resolves path that holds `..` alone, since it refuses where writer may not pass each
  ##       folder above.
  let head = path.splitPath.head
  if head.len == 0: "."
  elif ParDir in head.split({AltSep, DirSep}): head.expandFilename
  else: head


proc waitTurn*(path: string, ms_most: int = MS_TURN_MOST): Turn {.raises: [OSError].} =
  ## Wait until no other run changes file at path, and hold turn until `endTurn`, or program ends.
  ##   Turn is lock on folder, since save can put new file at path, and folder stays.
  ##     Cost: one file that has name in each of two folders gives two turns, so change can be lost.
  ##     Cost: whoever locks folder makes runs wait, as runs over two files of one folder do.
  ##   File system without locks gives no turn, nor does Windows, so last run wins there.
  ##   Turn past bound raises, as where other run is stopped and not ended.
  when defined(posix):
    let handle = open(cstring(path.pathFollowed.folder), O_CLOEXEC or O_RDONLY)
    if handle < 0: return  # Folder that person may write and not read has no turn.
    let last = getMonoTime() + initDuration(milliseconds = ms_most)
    while true:
      if flock(handle, LOCK_EX or LOCK_NB) == 0: return Turn(handle: some(handle))
      let is_held = int32(osLastError()) == EWOULDBLOCK
      if is_held and getMonoTime() < last:
        sleep MS_TURN_ASKED
        continue
      discard handle.close
      if is_held: raise newException(OSError, "Other run holds it")
      return


proc endTurn*(turn: Turn) =
  ## Let next run change file, once this one saved its change.
  when defined(posix):
    if turn.handle.isSome: discard turn.handle.get.close


proc saveFile*(path, text: string, is_private = false) {.raises: [OSError].} =
  ## Save text at path whole, or raise `OSError`, where old file can be broken in one case.
  ##   That is where disk fails as text is copied over old file, and `glazier_1.part` is then whole.
  ##   File keeps its rights, its owner, its other names and its attributes, and link stays link.
  ##   Private file is for its writer alone, and link at its path is replaced, never followed.
  ##     So nobody else who may write folder leads text elsewhere.
  if path.isTaken: raise newException(OSError, "Not a plain file")
  var save = initSave(path, is_private)
  save.add(text)
  let failure = save.finish
  if failure.isSome: raiseOSError(failure.get)


proc isPrinted*(answer: string): bool =
  ## Print answer on standard output, and tell whether system took it whole; report says why not.
  ##   So `tagger show > copy` on full disk tells that copy is cut.
  try:
    stdout.give(answer)
    true
  except OSError as error:
    stderr.writeLine "Answer should reach standard output whole; got `" & error.msg & "`."
    false
