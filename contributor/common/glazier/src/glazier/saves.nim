## Save file whole, or leave what stood at its path.
##   Bytes go into second file beside path, which takes its place once system has each of them.
##     So old file stands while save is under way, and after one that disk refuses.
##     Cost: room for both files, and second one stays where program is killed, as
##         `glazier_1.part`, or next number whose name is free.
##   It takes place by rename where old file is plain, and whole file then stands at path always.
##     Elsewhere rename would lose other name, owner, or attributes of old file.
##       So second file is copied over it, and is there whole until copy is.
##   Rejected: writing over old file whose bytes program holds.
##     Program killed then can lose both files, and film under way is long time to be killed in.
##   Others act in same folder, so save waits for disk first, and then asks what stands there.
##     Cost: file that lost its name is written once more at end.
##   Device and pipe take bytes as they come, since rename would put file in their place.
##   Private file is that of its writer alone from its first byte, whatever stood at path.
##     So it always takes place by rename, and only that of plain file or link, never followed.
##
##   Page hands file over to its browser, so `initSave` fails its build there, and names way.

{.experimental: "strictFuncs".}

import std/[options, oserrors]


when not defined(js):
  import std/[os, strutils]

  when defined(windows):
    import std/widestrs
    from std/winlean import closeHandle, CREATE_NEW, createFileW, FILE_FLAG_BACKUP_SEMANTICS,
      FILE_SHARE_DELETE, FILE_SHARE_READ, FILE_SHARE_WRITE, GENERIC_READ, GENERIC_WRITE,
      getFullPathNameW, Handle, INVALID_HANDLE_VALUE, moveFileExW, OPEN_EXISTING, setLastError,
      WINBOOL
  else:
    import std/posix


  #[ Binding of System ]#

  {.push header: "<stdio.h>".}
  let  #  Name places that `fseek` counts from.
    SEEK_SET {.importc.}: cint
    SEEK_END {.importc.}: cint
    UNBUFFERED {.importc: "_IONBF".}: cint

  proc fread(bytes: ptr uint8; size, count: csize_t; file: File): csize_t {.importc, sideEffect.}
    ## Take bytes from C library, and count those that it gave.

  proc fwrite(bytes: ptr uint8; size, count: csize_t; file: File): csize_t {.importc, sideEffect.}
    ## Give bytes to C library, and count those that it took.

  proc fflush(file: File): cint {.importc, sideEffect.}
    ## Give bytes so far to system, with answer 0 where it took them all.

  proc setvbuf(
    file: File, buffer: pointer, mode: cint, room: csize_t
  ): cint {.discardable, importc, sideEffect.}
    ## Set how C library holds bytes back.

  proc fclose(file: File): cint {.importc, sideEffect.}
    ## Close file, with answer 0 where system had no complaint.
    ##   `close` of standard library drops that answer.

  when defined(windows):
    proc fseek(file: File, at: int64, origin: cint): cint {.sideEffect, importc: "_fseeki64".}
      ## Go to place in file, with answer 0 where file has such place.

    proc ftell(file: File): int64 {.sideEffect, importc: "_ftelli64".}
      ## Name place in file, or answer -1.
  else:
    proc fseek(file: File, at: Off, origin: cint): cint {.sideEffect, importc: "fseeko".}
      ## Go to place in file, with answer 0 where file has such place.

    proc ftell(file: File): Off {.sideEffect, importc: "ftello".}
      ## Name place in file, or answer -1.
  {.pop.}

  when defined(windows):
    proc closeOfSystem(file: FileHandle): cint {.sideEffect, header: "<io.h>", importc: "_close".}
      ## Close handle that no file of C library holds.

    proc commit(file: FileHandle): cint {.sideEffect, header: "<io.h>", importc: "_commit".}
      ## Give bytes of file to disk itself, with answer 0 where it took them.

    proc setLength(file: FileHandle, length: int64): cint {.
      header: "<io.h>", importc: "_chsize_s", sideEffect
    .}
      ## Cut file to length, with answer 0 where system did.

    proc replaceFileW(old, second, kept: WideCString; flags: int32; a, b: pointer): WINBOOL {.
      importc: "ReplaceFileW", sideEffect, stdcall
    .}
      ## Put second file in place of old one, with rights and attributes of old one.
      ##   Where it fails half way, old file can be gone, and second one has its own name still.

    proc fileType(file: Handle): int32 {.sideEffect, stdcall, importc: "GetFileType".}
      ## Tell file of disk, i.e. 1, from device, i.e. 2, and pipe, i.e. 3; 0 is unknown.

    proc handleOfLibrary(file: Handle, mode: cint): FileHandle {.
      header: "<io.h>", importc: "_open_osfhandle", sideEffect
    .}
      ## Give handle of C library for one of system, or answer -1.


    const  #  Spell errors, last two of which library of Windows leaves unnamed.
      FILE_ABSENT = 2  ## Spell `ERROR_FILE_NOT_FOUND`; path in no folder has other one.
      NAME_TAKEN = 80  ## Spell `ERROR_FILE_EXISTS`.
      FILES_MOST = 4  ## Spell `ERROR_TOO_MANY_OPEN_FILES`.
      DISK_FULL = 112  ## Spell `ERROR_DISK_FULL`.
      TO_DISK = 8  ## Spell `MOVEFILE_WRITE_THROUGH`, which waits until disk itself has new name.
  else:
    let  #  Name errors as Windows is spelled above.
      FILE_ABSENT = ENOENT
      NAME_TAKEN = EEXIST
      FOLDER_ALONE {.header: "<fcntl.h>", importc: "O_DIRECTORY".}: cint
      NO_LINK {.header: "<fcntl.h>", importc: "O_NOFOLLOW".}: cint
      TWICE {.header: "<fcntl.h>", importc: "F_DUPFD_CLOEXEC".}: cint
        # Standard library spells `F_DUPFD` so on 32 bits, and each child would hold file then.

    proc rename(path, path_new: cstring): cint {.importc, sideEffect, header: "<stdio.h>".}
      ## Give file other name in one step, whatever had that name, with answer 0 where system did.

    proc closeOfSystem(file: FileHandle): cint {.
      header: "<unistd.h>", importc: "close", sideEffect
    .}
      ## Close handle that no file of C library holds.

    proc commit(file: FileHandle): cint {.sideEffect, header: "<unistd.h>", importc: "fsync".}
      ## Give bytes of file to disk itself, with answer 0 where it took them.

    proc setLength(file: FileHandle, length: Off): cint {.
      header: "<unistd.h>", importc: "ftruncate", sideEffect
    .}
      ## Cut file to length, with answer 0 where system did.


  when defined(linux):
    let  #  Name what standard library leaves out.
      FOLDER_NOW {.header: "<fcntl.h>", importc: "AT_FDCWD".}: cint
      NEW_ALONE {.header: "<stdio.h>", importc: "RENAME_NOREPLACE".}: cuint

    proc renameNew(folder: cint, path: cstring, folder_new: cint, path_new: cstring, flags: cuint):
      cint {.sideEffect, header: "<stdio.h>", importc: "renameat2".}
      ## Give file other name, as flags say, with answer 0 where system did.

    proc listxattr(path: cstring, names: ptr char, room: csize_t): int {.
      header: "<sys/xattr.h>", importc, sideEffect
    .}
      ## Write names of attributes of file, each behind zero, and count their bytes.

    proc getxattr(path, name: cstring; value: ptr char; room: csize_t): int {.
      header: "<sys/xattr.h>", importc, sideEffect
    .}
      ## Write value of attribute, and count its bytes.



  #[ Save ]#

  const  #  Fix what save takes at once, and how long it waits.
    BYTES_PIECE = 65536  ## Bound bytes that copy takes at once, so piece stays on stack.
    LINKS_MOST = 40  ## Bound links that path leads through, as Linux does.
    HANDLE_FIRST = 3  ## Set lowest handle that save takes, past those of text that program has.
    LEASE_ASKED = 10  ## Set ms between questions for file on lease, too short for person to see.
    LEASE_MOST = 60_000  ## Bound ms of them; Linux takes lease back after 45 s by itself.

  type Save* = object  ## Define file under way, from `initSave` to `finish`.
    ##   Save owns its second file, so it moves and is never copied.
    is_begun: bool  ## Tell save under way from one that was never begun, or was moved away.
    is_old: bool  ## Tell whether file stood at path at start.
    is_private: bool  ## Tell whether file is for its writer alone.
    path: string  ## Hold path that file is for.
    path_second: string  ## Hold path of second file, or nothing where none stands.
    file: File  ## Hold second file, or device itself.
    spare: FileHandle  ## Hold second handle of second file, or 0 where there is none.
    failure: Option[OSErrorCode]  ## Hold first error of system, which ends writing.


  template heed(failure: var Option[OSErrorCode], is_done: untyped, unnamed: untyped) =
    ## Make call of C library, and keep first error of system where it is refused.
    ##   Library of Windows can refuse with no error: under Wine 9.0 where disk takes part of bytes,
    ##       and where 509 files are open; `unnamed` says there what refusal means.
    ##     So last error goes first, since it is that of some call before.
    when defined(windows): setLastError(0)
    let is_whole: bool = is_done
    if not is_whole and failure.isNone:
      var error = osLastError()
      when defined(windows):
        if int32(error) == 0: error = OSErrorCode(unnamed)
      failure = some(error)


  template heed(failure: var Option[OSErrorCode], is_done: untyped) =
    ## Make call that writes, whose refusal with no error means full disk.
    failure.heed(is_done, DISK_FULL)


  proc isNamed(failure: var Option[OSErrorCode], save: Save): bool =
    ## Tell whether second file still has its name, since others can write in its folder too.
    ##   Name can lead to nothing by then, or to file of other person, or of other save.
    when defined(windows): true  # Nobody can take its name there while it stands open.
    else:
      var held, named: Stat
      failure.heed fstat(save.file.getFileHandle, held) == 0
      if failure.isSome: return false
      failure.heed lstat(cstring(save.path_second), named) == 0
      if failure == some(OSErrorCode(FILE_ABSENT)): failure = none(OSErrorCode)
      elif failure.isNone:  # Other disk can be mounted there by then, which no test here may do.
        result = held.st_dev == named.st_dev and held.st_ino == named.st_ino


  proc release(save: Save) =
    ## Close second file, and remove it where its name still leads to it.
    ##   Where system does not tell, file stays, since other person can have that name by then.
    var failure: Option[OSErrorCode]
    let is_own = save.path_second.len > 0 and (save.file.isNil or failure.isNamed(save))

    template remove() = (if is_own: discard tryRemoveFile(save.path_second))
      ## Remove second file, right after question about its name.

    when not defined(windows): remove()
    if save.spare > 0: discard save.spare.closeOfSystem
    if not save.file.isNil: discard fclose(save.file)
    when defined(windows): remove()  # System removes no file that stands open.


  proc drop(save: var Save) =
    ## Take second file back; path keeps what stands there.
    save.release
    save.spare = 0
    save.file = nil
    save.path_second = ""

  proc `=copy`*(target: var Save, source: Save) {.error.}
    ## Refuse second owner of file; pass save as `var`, or give it away with `move`.


  proc `=destroy`*(save: Save) =
    ## Take back save that nobody finished, so path keeps what stood there.
    save.release
    when defined(gcDestructors):  # Older collector takes strings back by itself.
      `=destroy`(save.path)
      `=destroy`(save.path_second)


  func checkPath(path: string) =
    ## Stop program where system would cut path.
    doAssert '\0' notin path, "Path must hold no zero byte; got `" & path & "`."


  func checkBegun(save: Save) =
    ## Stop program where save has no file, since nobody began it or it was moved away.
    doAssert save.is_begun, "Save must be under way; begin it with `initSave`."



  #[ Beginning ]#

  when not defined(windows):
    proc openHandle(path: string, flags: cint, rights = Mode(0)): FileHandle =
      ## Open file by system, or answer -1; no program that this one starts gets it.
      ##   Handle is past three of text, since program whose output is closed gives first one next.
      ##     Its lines would then go into file.
      result = posix.open(cstring(path), flags or O_CLOEXEC, rights)
      if result in 0..2:
        let handle = fcntl(result, TWICE, HANDLE_FIRST)
        if handle >= 0:
          discard result.closeOfSystem
          result = handle


    proc isTaken(file: var File, handle: FileHandle, is_plain: bool): bool =
      ## Give open handle to C library where it leads to plain file, or to anything but one.
      ##   Kind is read by handle, since path can lead elsewhere by then.
      var stat: Stat
      if fstat(handle, stat) == 0:
        if S_ISREG(stat.st_mode) == is_plain: result = file.open(handle, fmWrite)
        else: errno = NAME_TAKEN
      if not result: discard handle.closeOfSystem


  proc isDevice(path: string): bool =
    ## Tell whether device or pipe stands at path, past any link.
    when defined(windows):
      const shared = FILE_SHARE_DELETE or FILE_SHARE_READ or FILE_SHARE_WRITE
      let handle = createFileW(
        newWideCString(path), 0, shared, nil, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, 0
      )
      if handle == INVALID_HANDLE_VALUE: return false
      result = handle.fileType in [2'i32, 3]
      discard handle.closeHandle
    else:
      try: path.getFileInfo.isSpecial
      except OSError: false


  proc isFree(path: string, is_free_else: bool): bool =
    ## Tell whether nothing stands at path, not even link; system that does not tell gives other.
    try:
      discard path.getFileInfo(followSymlink = false)
      false
    except OSError as error: (if error.errorCode == FILE_ABSENT: true else: is_free_else)


  func folder(path: string): string =
    ## Name folder that file stands in.
    ##   Text is cut and joined as it stands, since library takes `..` away with name before it.
    ##     System follows that name first, and link can lead elsewhere.
    result = path.splitPath.head
    if result.len == 0: result = "."


  proc pathWhole(path: string): string =
    ## Name path from folder that program runs in now, wherever it runs at end.
    if path.len == 0 or path.isAbsolute: return path
    try: getCurrentDir() & DirSep & path
    except OSError: path  # Folder that program runs in is gone.


  proc pathFollowed(path: string): string =
    ## Name file that path leads to, through each link, also one that stands nowhere yet.
    ##   So rename replaces file, and never link.
    ##   Path is taken from folder that program runs in now, wherever it runs at end.
    ##     Cost: person who may not pass some folder above that one is refused.
    ##   Windows does not say here what link names, so copy goes through link there.
    result = path
    when defined(windows):
      const letters_most = 32767  # System takes no longer path.
      var
        full = newWideCString(letters_most)
        name: WideCString
      let count = getFullPathNameW(newWideCString(path), letters_most, full, name)
      if count in 1..<letters_most: result = $full
    else:
      result = path.pathWhole
      try:
        for _ in 1..LINKS_MOST:
          let named = result.expandSymlink
          result = if named.isAbsolute: named else: result.folder & DirSep & named
      except OSError: discard  # No link stands there.


  proc isOpenedNew(file: var File, path: string, is_private: bool): bool =
    ## Make file whose name is free, open it, and tell whether system did.
    ##   Private one is that of its writer alone; other has rights that person gives new files.
    ##   Name is used once, so nobody can put link there between making file and opening it.
    when defined(windows):
      let one = createFileW(
        newWideCString(path), GENERIC_READ or GENERIC_WRITE, FILE_SHARE_READ, nil, CREATE_NEW, 0, 0
      )
      if one == INVALID_HANDLE_VALUE: return false
      let handle = one.handleOfLibrary(0)
      if handle < 0:
        discard one.closeHandle
        discard tryRemoveFile(path)
        return false
    else:
      let handle = openHandle(
        path, O_CREAT or O_EXCL or O_RDWR, Mode(if is_private: 0o600 else: 0o666)
      )
      if handle < 0: return false
    result = file.open(handle, fmReadWriteExisting)
    if not result:
      discard handle.closeOfSystem
      discard tryRemoveFile(path)


  proc isOpenedOver(file: var File, path: string): bool =
    ## Open old file to write over it, and tell whether system gave it.
    ##   Person can be let write file that they may not read, so nothing asks to read it.
    ##   Link is refused, since path was followed at start; one that stands there now is of other
    ##       person, and can name any file of this one.
    ##   Device and pipe are refused too, as name that is taken, and pipe holds program nowhere.
    ##   File takes no buffer, since bytes that wait in one would be written after file is cut.
    when defined(windows):
      if path.isDevice:  # Link to device can take path there; Wine makes none, so no test does.
        setLastError(NAME_TAKEN)
        return false
      result = file.open(path, fmReadWriteExisting)
    else:
      # Ask with no wait, which pipe that nobody reads would hold.
      #   File that other program has on lease, as server of files does, is asked for again.
      #     So file is that which path names now, and not one that it named before wait.
      var handle = FileHandle(-1)
      for _ in 0 .. LEASE_MOST div LEASE_ASKED:
        handle = openHandle(path, NO_LINK or O_NONBLOCK or O_WRONLY)
        if handle >= 0 or errno != EWOULDBLOCK: break
        sleep LEASE_ASKED
      if handle < 0:
        if errno == ENXIO: errno = NAME_TAKEN
        return false
      result = file.isTaken(handle, is_plain = true)
    if result: setvbuf(file, nil, UNBUFFERED, 0)


  proc isOpenedDevice(file: var File, path: string): bool =
    ## Open device or pipe, and tell whether system gave it; pipe waits there for its reader.
    ##   Plain file that took its place by then is refused, and never cut.
    when defined(windows): file.open(path, fmWrite)
    else:
      let handle = openHandle(path, O_WRONLY)
      handle >= 0 and file.isTaken(handle, is_plain = false)


  when not defined(windows):
    proc isNarrowed(handle: FileHandle): bool =
      ## Give file rights of its writer alone, and tell whether it has them and is that writer's.
      ##   Mask of person can take more than others' rights from new file, so they are given again.
      ##   File system that has no rights for each file can still give these to all.
      ##     It can also give each file to one owner, who would then read it in place of writer.
      const own = Mode(0o600)
      var stat: Stat
      let error = if fchmod(handle, own) == 0: EPERM else: errno
      if fstat(handle, stat) != 0: return false
      result = Mode(int(stat.st_mode) and 0o7777) == own and stat.st_uid == geteuid()
      if not result: errno = error


  proc openSecond(save: var Save) =
    ## Make second file in folder of path, or among temporary files where that folder takes none.
    ##   Latter is for old file that person can write, in folder that they cannot.
    ##     Private file stays in its folder, since only rename puts it at its path.
    ##   Second file is private where old one stands, whose rights and lists can be narrower than
    ##       any that it would get here.
    for place in [save.path.folder, getTempDir()]:
      # Take first number that is free, and never name of path itself.
      var
        failure: Option[OSErrorCode]
        path_second: string
      for number in 1..high(int):
        let name = "glazier_" & $number & ".part"
        if cmpIgnoreCase(name, save.path.extractFilename) == 0: continue
        path_second = place & DirSep & name
        failure = none(OSErrorCode)
        failure.heed(
          save.file.isOpenedNew(path_second, is_private = save.is_old or save.is_private),
          FILES_MOST
        )
        if failure != some(OSErrorCode(NAME_TAKEN)): break
      if failure.isNone:
        save.path_second = path_second
        save.failure = none(OSErrorCode)
        when not defined(windows):
          if save.is_private: save.failure.heed save.file.getFileHandle.isNarrowed
        return
      if save.failure.isNone: save.failure = failure
      if save.is_private or not save.is_old: return


  proc holdSpare(save: var Save) =
    ## Open second file once more, so `finish` has room for files that it opens.
    ##   Save past bound of open files is refused at start so, and not once film is made.
    if save.failure.isSome: return
    when not defined(windows):  # Library there bounds files by itself, and opens none twice.
      let handle = fcntl(save.file.getFileHandle, TWICE, HANDLE_FIRST)
      save.failure.heed handle >= 0
      save.spare = max(0, handle)


  proc ask(failure: var Option[OSErrorCode], path: string) =
    ## Ask system whether what stands at path can still be written, which rename would pass over.
    if failure.isSome: return
    var old: File
    failure.heed(old.isOpenedOver(path), FILES_MOST)
    if not old.isNil: discard fclose(old)


  when not defined(windows):
    proc askPrivate(failure: var Option[OSErrorCode], path: string) =
      ## Ask whether private file can take path: one that is free, or holds link or plain file.
      ##   Anything else is refused, as device, whose place no file may take, and so is file that
      ##       person may not write.
      ##   Folder that all share, as that of temporary files, lets nobody take name of other owner
      ##       away. So save there is refused before its first byte, and not once all are written.
      var what, folder: Stat
      if failure.isSome: return
      failure.heed lstat(cstring(path), what) == 0
      if failure == some(OSErrorCode(FILE_ABSENT)): failure = none(OSErrorCode)
      elif failure.isNone:
        if S_ISREG(what.st_mode): failure.ask(path)
        elif not S_ISLNK(what.st_mode):
          failure = some(OSErrorCode(if S_ISDIR(what.st_mode): EISDIR else: NAME_TAKEN))
        if failure.isNone and stat(cstring(path.folder), folder) == 0 and
            (int(folder.st_mode) and int(S_ISVTX)) != 0 and
            geteuid() notin [Uid(0), folder.st_uid, what.st_uid]:
          failure = some(OSErrorCode(EPERM))


  proc begin(save: var Save, path: string) =
    ## Settle path of file, and open it where it is device, which then takes bytes itself.
    if path.isDevice:  # Asked before links are followed, since that of shell leads to no path.
      save.failure.heed(save.file.isOpenedDevice(path), FILES_MOST)
      return
    save.path = path.pathFollowed

    # Ask system for old file as one to write, since rename would pass over right to do so.
    #   Free path is one that has name, and where system finds nothing.
    #   Path that system finds, and that leads nowhere, is that of open file that was removed.
    #     On Windows it can also be link to nothing.
    var
      old: File
      failure: Option[OSErrorCode]
    failure.heed(old.isOpenedOver(save.path), FILES_MOST)
    save.is_old = failure.isNone
    if save.is_old: discard fclose(old)
    elif failure != some(OSErrorCode(FILE_ABSENT)) or path.extractFilename.len == 0 or
        path.fileExists or save.path.symlinkExists:
      save.failure = failure


  when not defined(windows):
    proc beginPrivate(save: var Save, path: string) =
      ## Settle path of private file, whose link is replaced and never followed.
      save.path = path.pathWhole
      save.failure.askPrivate(save.path)
      if save.failure.isNone and path.extractFilename.len == 0:
        save.failure = some(OSErrorCode(FILE_ABSENT))  # Path names no file.


  proc initSave*(path: string, is_private = false): Save {.raises: [].} =
    ## Begin save of file at path, which keeps what stands there until `finish`.
    ##   `finish` gives error of system, one met here too.
    ##   File that person may not write, folder, and path in no folder are refused here.
    ##     So is save that system lacks two open files for.
    ##   Private file has rights 0600 from its first byte, whatever mask of person is.
    ##     It replaces plain file or link at path, which loses rights, owner and attributes.
    ##       Second name of old file keeps its bytes, and link is never followed.
    ##         So link to device is replaced too, as root can do to `/dev/stdout`.
    ##     Pipe, device and folder that takes no new file are refused. So is file system that gives
    ##         file no such rights, or other owner than its writer.
    ##     Windows gives each new file rights of its folder, so nothing is other there.
    ##   Program stops where path holds zero byte.
    checkPath(path)
    result = Save(is_begun: true, is_private: is_private and not defined(windows), path: path)
    when defined(windows): result.begin(path)
    else:
      if is_private: result.beginPrivate(path) else: result.begin(path)
    if result.failure.isSome or not result.file.isNil: return
    result.openSecond
    result.holdSpare



  #[ Writing ]#

  proc add*[B: char | uint8](save: var Save, bytes: openArray[B]) {.raises: [].} =
    ## Write next bytes of file, any count of them.
    ##   Nothing is written once system refused some byte, and `finish` then says so.
    save.checkBegun
    if save.failure.isSome or bytes.len == 0: return
    let count = csize_t(bytes.len)
    save.failure.heed fwrite(cast[ptr uint8](addr bytes[0]), 1, count, save.file) == count


  proc goBack(save: var Save, at: int) {.used.} =  # Used in `chunks.nim`.
    ## Go back to place in file, whose bytes next ones then replace.
    ##   Internal of glazier: `chunks.nim` reaches it, to count frames of film at its end.
    if save.failure.isSome: return
    save.failure.heed fflush(save.file) == 0  # `fseek` of some library can drop that refusal.
    save.failure.heed fseek(save.file, at, SEEK_SET) == 0


  proc settle(failure: var Option[OSErrorCode], handle: FileHandle) =
    ## Give bytes of file, or names of folder, to disk itself, so loss of power costs none of them.
    ##   File system that has no such step is taken as it is, and so is device or pipe.
    if failure.isSome: return
    failure.heed commit(handle) == 0
    when not defined(windows):
      if failure.isSome and int32(failure.get) in [EINVAL, ENOTSUP]: failure = none(OSErrorCode)


  proc settle(failure: var Option[OSErrorCode], file: File) =
    ## Give each byte so far to system, and then to disk itself.
    failure.heed fflush(file) == 0
    failure.settle(file.getFileHandle)


  proc close(failure: var Option[OSErrorCode], file: var File) =
    ## Close file, and read answer.
    ##   `fclose` of Wine 9.0 answers 0 on full disk, so caller flushes first.
    if file.isNil: return
    failure.heed fclose(file) == 0
    file = nil



  #[ Taking Place ]#

  proc isLikened(save: Save): bool =
    ## Give second file rights of old one, and tell whether rename then changes bytes alone.
    ##   Old file must have one name, and second one its owner and its group.
    ##   Neither may have attributes that could differ: such can hold rights for more people, or
    ##       mark that person gave file.
    ##   Rights come last, so second file never has them where owner or list differs, or where it
    ##       stands among temporary files, which everybody can look at.
    if save.path_second.folder != save.path.folder: return false
    when defined(windows):  # `ReplaceFileW` keeps rights and attributes of old file by itself.
      try:
        let old = save.path.getFileInfo(followSymlink = false)
        old.kind == pcFile and old.linkCount == 1
      except OSError: false
    elif defined(linux):
      const
        label = "security.selinux"  # System gives each file this one by itself.
        room = 256  # Longer list or label is refused, and file then counts as other.

      proc attributes(path: string): string =
        ## Read names of attributes, each behind zero, or `?` where system does not tell.
        var names: array[room, char]
        let count = listxattr(cstring(path), addr names[0], room)
        if count >= 0: names.toOpenArray(0, count - 1).substr
        elif errno == ENOTSUP: ""  # File system has no attributes.
        else: "?"

      proc labelled(path: string): string =
        ## Read label, or name of file where system does not tell, which is like no other.
        var value: array[room, char]
        let count = getxattr(cstring(path), label, addr value[0], room)
        if count >= 0: value.toOpenArray(0, count - 1).substr else: path

      var old, second: Stat
      let handle = save.file.getFileHandle
      if lstat(cstring(save.path), old) != 0 or fstat(handle, second) != 0: return false
      if old.st_nlink != 1: return false
      if old.st_uid != second.st_uid or old.st_gid != second.st_gid: return false
      let names = save.path.attributes
      if names != save.path_second.attributes: return false
      if names.len > 0 and
          (names != label & "\0" or save.path.labelled != save.path_second.labelled):
        return false
      fchmod(handle, Mode(int(old.st_mode) and 0o7777)) == 0 and fstat(handle, second) == 0 and
          old.st_mode == second.st_mode  # Mode holds kind too, so folder and pipe differ here.
    else: false  # What rename loses on other systems is unknown here, as lists of rights on macOS.


  proc isRenamed(path, path_second: string; is_free: bool): bool =
    ## Put second file in place of old one in one step, and tell whether system did.
    ##   Path that is free takes it only while nothing stands there, where system can ask so.
    when defined(windows):
      let (old, second) = (newWideCString(path), newWideCString(path_second))
      template isMoved(): bool = moveFileExW(second, old, TO_DISK) != 0
        ## Move second file onto path that is free, which this call asks for.
      # Move once more, since replacement that failed half way leaves path free.
      isMoved() or
          (not is_free and (replaceFileW(old, second, nil, 0, nil, nil) != 0 or isMoved()))
    else:
      when defined(linux):
        if is_free:
          if renameNew(FOLDER_NOW, cstring(path_second), FOLDER_NOW, cstring(path), NEW_ALONE) == 0:
            return true
          if errno notin [EINVAL, ENOSYS]: return false  # Some file systems lack that question.
      rename(cstring(path_second), cstring(path)) == 0


  proc settleFolder(failure: var Option[OSErrorCode], folder: string) =
    ## Give new name of file to disk itself, so loss of power later leaves file at that name.
    ##   Folder that person may write and not read is taken as it is, since nobody can ask there.
    when not defined(windows):  # Rename waits for disk there by itself, and new name cannot.
      let handle = openHandle(folder, FOLDER_ALONE or O_RDONLY)  # Pipe there would hold program.
      if handle < 0 and errno == EACCES: return
      failure.heed handle >= 0
      if handle < 0: return
      failure.settle(handle)
      discard handle.closeOfSystem


  proc copyPiece(
    failure: var Option[OSErrorCode]; source, target: File; first, past: int64
  ): int64 =
    ## Copy bytes from first up to one past last, to same place in other file; count those taken.
    if failure.isSome or first >= past: return
    failure.heed fseek(source, first, SEEK_SET) == 0
    failure.heed fseek(target, first, SEEK_SET) == 0
    var piece {.noinit.}: array[BYTES_PIECE, uint8]
    while first + result < past and failure.isNone:
      let count = csize_t(min(int64(piece.len), past - first - result))
      failure.heed fread(addr piece[0], 1, count, source) == count
      if failure.isSome: return
      let count_taken = fwrite(addr piece[0], 1, count, target)
      failure.heed count_taken == count
      result += int64(count_taken)


  proc length(failure: var Option[OSErrorCode], file: File): int64 =
    ## Count bytes of file.
    failure.heed fseek(file, 0, SEEK_END) == 0
    if failure.isNone:
      result = int64(ftell(file))
      failure.heed result >= 0


  proc isWrittenOver(failure: var Option[OSErrorCode]; source, target: File): bool =
    ## Write bytes of second file over target, and tell whether target is other file now.
    let
      length_new = failure.length(source)
      length_old = failure.length(target)
      is_longer = length_new > length_old
    if failure.isSome: return false

    # Ask for room that old file lacks, until disk itself has it.
    if is_longer:
      discard failure.copyPiece(source, target, length_old, length_new)
      failure.settle(target)

    # Replace bytes of old file, or give room back while each of them is there.
    let count = failure.copyPiece(source, target, 0, min(length_old, length_new))
    if failure.isSome and count == 0:
      if not is_longer: return false
      # Ask for length, since cut of Wine 9.0 is refused where nothing is left to cut.
      discard setLength(target.getFileHandle, length_old)
      var failure_asked: Option[OSErrorCode]
      return failure_asked.length(target) != length_old or failure_asked.isSome
    if failure.isNone and length_new < length_old:
      failure.heed setLength(target.getFileHandle, length_new) == 0
    failure.settle(target)
    true


  proc isCopiedOver(failure: var Option[OSErrorCode], save: Save): bool =
    ## Write second file over old one, which keeps its name, its owner and all else.
    ##   Tell whether path holds other file than before, also where failure says that it is mixed.
    ##   Full disk refuses bytes past end of old file alone, so refusal leaves old file as it was.
    ##     Disk that copies on write can refuse others too.
    ##   Two programs that copy over one file at once can mix their bytes, as with any write.
    var target: File
    failure.heed(target.isOpenedOver(save.path), FILES_MOST)
    # Ask for name last, since second file is only whole one from first byte on.
    if failure.isNone and failure.isNamed(save): result = failure.isWrittenOver(save.file, target)
    elif failure.isNone: failure = some(OSErrorCode(FILE_ABSENT))
    failure.close(target)


  proc renew(save: var Save) =
    ## Write second file once more under other name, where somebody took first one.
    let source = save.file
    save.file = nil
    save.path_second = ""  # What has that name now is not of this save.
    let length = save.failure.length(source)
    if save.failure.isNone: save.openSecond
    if save.failure.isNone: discard save.failure.copyPiece(source, save.file, 0, length)
    discard fclose(source)
    save.holdSpare


  proc finish*(save: sink Save): Option[OSErrorCode] {.raises: [].} =
    ## Put file at its path, and give error of system where it does not stand there whole.
    ##   Path then keeps what stood there, unless disk refused to write over bytes that it holds.
    ##   Whole new file stays wherever path then holds no whole one, as `glazier_1.part` or next
    ##       number, beside path, or among temporary files where folder of path takes no new file.
    ##   Save is gone afterwards, so build refuses `add` that follows in routine that owns save.
    save.checkBegun
    var save = save
    if save.path_second.len == 0:  # Device has its bytes already, or nothing could be opened.
      if not save.file.isNil:
        when defined(windows): save.failure.heed fflush(save.file) == 0  # Next step refuses device.
        else: save.failure.settle(save.file)
      save.failure.close(save.file)
      return save.failure

    # Give second file to disk, and only then see what stands at path, since disk can take long.
    #   Name of second file comes last, and file is written once more where name is gone.
    #   Rename follows at once, so nothing between those questions and it may wait.
    #   Some file systems refuse bytes only as handle closes, so answer of spare one is read.
    var is_free, is_movable, is_whole: bool
    for is_again in [false, true]:
      if is_again: save.renew
      if save.failure.isNone: save.failure.settle(save.file)
      is_whole = save.failure.isNone
      if not is_whole: break
      save.failure.heed save.spare < HANDLE_FIRST or save.spare.closeOfSystem == 0
      save.spare = 0
      is_free = save.path.isFree(is_free_else = not save.is_old)
      when not defined(windows):
        if save.is_private: save.failure.askPrivate(save.path)
      if not is_free and not save.is_private: save.failure.ask(save.path)
      is_movable = save.failure.isNone and (is_free or save.is_private or save.isLikened)
      let is_named = save.failure.isNone and save.failure.isNamed(save)
      if is_named or save.failure.isSome: break
      if is_again: save.failure = some(OSErrorCode(FILE_ABSENT))

    # Rename second file onto path that is free, or onto plain file.
    #   Windows renames no file that stands open, so it is closed there first.
    if save.failure.isNone and is_movable:
      when defined(windows): save.failure.close(save.file)
      if save.failure.isNone:
        var failure: Option[OSErrorCode]
        failure.heed isRenamed(save.path, save.path_second, is_free)
        if failure.isNone:
          save.path_second = ""
          failure.settleFolder(save.path.folder)  # Old file is gone by now, whatever disk answers.
        elif is_free or save.is_private: save.failure = failure
        else:
          when defined(windows):
            save.failure.heed(save.file.open(save.path_second, fmRead), FILES_MOST)

    # Copy it over anything else, and over file that system does not let rename replace.
    var is_changed = false
    if save.failure.isNone and save.path_second.len > 0:
      save.failure.settleFolder(save.path_second.folder)  # Disk has its name before old bytes go.
      if save.failure.isNone: is_changed = save.failure.isCopiedOver(save)

    # Leave second file where no plain file stands at path, or where system does not tell.
    if save.failure.isSome and is_whole and (is_changed or not save.path.fileExists):
      save.path_second = ""
    save.drop
    save.failure

else:
  const REFUSAL =
    "Page has no file to write; hand its bytes over: `URL.createObjectURL(new Blob([bytes]))`."
    ## Name what gives file to person on page.

  type Save* = object  ## Define save that no page begins.

  proc initSave*(path: string, is_private = false): Save {.error: REFUSAL.}
    ## Refuse on page.

  proc add*[B: char | uint8](save: var Save, bytes: openArray[B]) {.error: REFUSAL.}
    ## Refuse on page.

  proc finish*(save: sink Save): Option[OSErrorCode] {.error: REFUSAL.}
    ## Refuse on page.
