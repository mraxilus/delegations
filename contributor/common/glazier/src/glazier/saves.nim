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
##   Device and pipe take bytes as they come, since they hold no old ones.
##
##   Page hands file over to its browser, so `initSave` fails its build there, and names way.

{.experimental: "strictFuncs".}

import std/[options, oserrors]


when not defined(js):
  import std/os

  when defined(windows):
    import std/widestrs
    from std/winlean import closeHandle, CREATE_NEW, createFileW, ERROR_FILE_EXISTS,
      GENERIC_WRITE, INVALID_HANDLE_VALUE, moveFileExW, setLastError, WINBOOL
  else:
    import std/posix


  #[ Binding of System ]#

  {.push header: "<stdio.h>".}
  let  #  Name places that `fseek` counts from.
    SEEK_SET {.importc.}: cint
    SEEK_END {.importc.}: cint

  proc fread(bytes: ptr uint8; size, count: csize_t; file: File): csize_t {.importc, sideEffect.}
    ## Take bytes from C library, and count those that it gave.

  proc fwrite(bytes: ptr uint8; size, count: csize_t; file: File): csize_t {.importc, sideEffect.}
    ## Give bytes to C library, and count those that it took.

  proc fflush(file: File): cint {.importc, sideEffect.}
    ## Give bytes so far to system, with answer 0 where it took them all.

  proc fclose(file: File): cint {.importc, sideEffect.}
    ## Close file, with answer 0 where system had no complaint.
    ##   `close` of standard library drops that answer.

  when defined(windows):
    proc fseek(file: File; at: int64; origin: cint): cint {.importc: "_fseeki64", sideEffect.}
      ## Go to place in file, with answer 0 where file has such place.

    proc ftell(file: File): int64 {.importc: "_ftelli64", sideEffect.}
      ## Name place in file, or answer -1.
  else:
    proc fseek(file: File; at: Off; origin: cint): cint {.importc: "fseeko", sideEffect.}
      ## Go to place in file, with answer 0 where file has such place.

    proc ftell(file: File): Off {.importc: "ftello", sideEffect.}
      ## Name place in file, or answer -1.
  {.pop.}

  when defined(windows):
    proc commit(file: FileHandle): cint {.header: "<io.h>", importc: "_commit", sideEffect.}
      ## Give bytes of file to disk itself, with answer 0 where it took them.

    proc setLength(file: FileHandle, length: int64): cint {.
      header: "<io.h>", importc: "_chsize_s", sideEffect
    .}
      ## Cut file to length, with answer 0 where system did.

    proc replaceFileW(old, second, kept: WideCString; flags: int32; a, b: pointer): WINBOOL {.
      dynlib: "kernel32", importc: "ReplaceFileW", sideEffect, stdcall
    .}
      ## Put second file in place of old one, with rights and attributes of old one.

    const  #  Spell errors, two of which library of Windows leaves unnamed.
      FILES_MOST = 4  ## Spell `ERROR_TOO_MANY_OPEN_FILES`.
      DISK_FULL = 112  ## Spell `ERROR_DISK_FULL`.
      TO_DISK = 8  ## Spell `MOVEFILE_WRITE_THROUGH`, which waits until disk itself has new name.
      ERRORS_NONE = [0'i32, 183]
        ## List errors that name no refusal: none, and `ERROR_ALREADY_EXISTS`.
        ##   System sets second one where it opens file over old one, and does so with success.
  else:
    proc rename(path, path_new: cstring): cint {.header: "<stdio.h>", importc, sideEffect.}
      ## Give file other name in one step, whatever had that name, with answer 0 where system did.

    proc commit(file: FileHandle): cint {.header: "<unistd.h>", importc: "fsync", sideEffect.}
      ## Give bytes of file to disk itself, with answer 0 where it took them.

    proc setLength(file: FileHandle, length: Off): cint {.
      header: "<unistd.h>", importc: "ftruncate", sideEffect
    .}
      ## Cut file to length, with answer 0 where system did.

  when defined(linux):
    proc listxattr(path: cstring; names: ptr char; room: csize_t): int {.
      header: "<sys/xattr.h>", importc, sideEffect
    .}
      ## Write names of attributes of file, each behind zero, and count their bytes.
  elif defined(macosx):
    proc listxattr(path: cstring; names: ptr char; room: csize_t; options: cint): int {.
      header: "<sys/xattr.h>", importc, sideEffect
    .}
      ## Write names of attributes of file, each behind zero, and count their bytes.



  #[ Save ]#

  const
    BYTES_PIECE = 65536  ## Bound bytes that copy takes at once, so piece stays on stack.
    LINKS_MOST = 40  ## Bound links that path leads through, as Linux does.


  type Save* = object  ## Define file under way, from `initSave` to `finish`.
    ##   Save owns its second file, so it moves and is never copied.
    is_begun: bool  ## Tell save under way from one that was never begun, or was moved away.
    path: string  ## Hold path that file is for.
    path_second: string  ## Hold path of second file, or nothing where none stands.
    file: File  ## Hold second file, or device itself.
    failure: Option[OSErrorCode]  ## Hold first error of system, which ends writing.


  template heed(failure: var Option[OSErrorCode]; is_done: untyped; unnamed: untyped) =
    ## Make call of C library, and keep first error of system where it is refused.
    ##   Library of Windows can refuse with no error: under Wine 9.0 where disk takes part of bytes,
    ##       and where 509 files are open; `unnamed` says there what refusal means.
    ##     So last error goes first, since it is that of some call before.
    when defined(windows): setLastError(0)
    if not is_done and failure.isNone:
      var error = osLastError()
      when defined(windows):
        if int32(error) in ERRORS_NONE: error = OSErrorCode(unnamed)
      failure = some(error)


  template heed(failure: var Option[OSErrorCode], is_done: untyped) =
    ## Make call that writes, whose refusal with no error means full disk.
    failure.heed(is_done, DISK_FULL)


  proc drop(save: var Save) =
    ## Close second file and remove it; path keeps what stands there.
    if not save.file.isNil: discard fclose(save.file)
    save.file = nil
    if save.path_second.len > 0: discard tryRemoveFile(save.path_second)
    save.path_second = ""


  proc `=copy`*(target: var Save, source: Save) {.error.}
    ## Refuse second owner of file; pass save as `var`, or give it away with `move`.


  proc `=destroy`*(save: Save) =
    ## Take back save that nobody finished, so path keeps what stood there.
    if not save.file.isNil: discard fclose(save.file)
    if save.path_second.len > 0: discard tryRemoveFile(save.path_second)
    `=destroy`(save.path)
    `=destroy`(save.path_second)


  proc checkPath(path: string) =
    ## Stop program where system would cut path.
    doAssert '\0' notin path, "Path must hold no zero byte; got `" & path & "`."


  proc checkBegun(save: Save) =
    ## Stop program where save has no file, since nobody began it or it was moved away.
    doAssert save.is_begun, "Save must be under way; begin it with `initSave`."



  #[ Beginning ]#

  type Standing {.pure.} = enum  ## Define what can stand at path.
    Nothing,  ## Mark path that is free, and link that names nothing.
    Old,  ## Mark file, whose bytes stay until new ones are whole, and folder.
    Device  ## Mark device or pipe, which holds no bytes of its own.


  proc standing(path: string): Standing =
    ## Read what stands at path, past any link.
    try:
      if path.getFileInfo.isSpecial: Standing.Device else: Standing.Old
    except OSError: Standing.Nothing


  func folder(path: string): string =
    ## Name folder that file stands in; path holds one.
    ##   Text is cut and joined here as it stands, since library takes `..` away with name before it.
    ##     System follows that name first, and link can lead elsewhere.
    path.splitPath.head


  proc pathFollowed(path: string): string =
    ## Name file that path leads to, through each link, also one that stands nowhere yet.
    ##   So rename replaces file, and never link.
    ##   Path is taken from folder that program runs in now, wherever it runs at end.
    ##   Windows does not say here what link names, so copy goes through link there.
    result = path
    try:
      if path.len > 0 and not path.isAbsolute: result = getCurrentDir() & DirSep & path
      when not defined(windows):
        for _ in 1..LINKS_MOST:
          let named = result.expandSymlink
          result = if named.isAbsolute: named else: result.folder & DirSep & named
    except OSError: discard  # No link stands there, or folder that program runs in is gone.


  proc isMade(path: string, rights: int): bool =
    ## Make empty file whose name is free, and tell whether system did.
    ##   Rights that person withholds from new files are taken from those given.
    when defined(windows):
      let handle = createFileW(newWideCString(path), GENERIC_WRITE, 0, nil, CREATE_NEW, 0, 0)
      result = handle != INVALID_HANDLE_VALUE
      if result: discard handle.closeHandle  # File is empty, so its answer tells nothing.
    else:
      let file = posix.open(cstring(path), O_CREAT or O_EXCL or O_WRONLY, Mode(rights))
      result = file >= 0
      if result: discard posix.close(file)  # File is empty, so its answer tells nothing.


  proc openSecond(save: var Save, standing: Standing) =
    ## Make second file in folder of path, or among temporary files where that folder takes none.
    ##   Latter is for old file that person can write, in folder that they cannot.
    ##   Second file has rights of old one before it holds byte that others could read.
    ##     Where system refuses to give them, old file counts as not plain, and keeps its own.
    let name_taken = OSErrorCode(when defined(windows): ERROR_FILE_EXISTS else: EEXIST)
    var rights = 0o666
    when not defined(windows):  # `ReplaceFileW` keeps rights of old file by itself.
      var old: Stat
      if standing == Standing.Old and stat(cstring(save.path), old) == 0:
        rights = int(old.st_mode) and 0o7777
    for place in [save.path.folder, getTempDir()]:
      # Take first number that is free.
      var
        failure: Option[OSErrorCode]
        path_second: string
      for number in 1..high(int):
        path_second = place & DirSep & "glazier_" & $number & ".part"
        failure = none(OSErrorCode)
        failure.heed(path_second.isMade(rights), FILES_MOST)
        if failure != some(name_taken): break
      if failure.isNone:
        save.path_second = path_second
        save.failure = none(OSErrorCode)
        when not defined(windows):
          if standing == Standing.Old: discard chmod(cstring(path_second), Mode(rights))
        save.failure.heed(save.file.open(path_second, fmReadWriteExisting), FILES_MOST)
        return
      if save.failure.isNone: save.failure = failure
      if standing == Standing.Nothing: return


  proc initSave*(path: string): Save {.raises: [].} =
    ## Begin save of file at path, which keeps what stands there until `finish`.
    ##   `finish` gives error of system, one met here too.
    ##   File that nobody may write, folder, and path in no folder are refused here.
    ##   Program stops where path holds zero byte.
    checkPath(path)
    result = Save(is_begun: true, path: path.pathFollowed)
    let standing = result.path.standing
    if standing == Standing.Device:
      result.failure.heed(result.file.open(result.path, fmWrite), FILES_MOST)
      return

    # Ask system whether old file can be written, since rename would pass over that.
    #   Path without name, and link that leads nowhere, get their error so too.
    if standing == Standing.Old or path.extractFilename.len == 0 or result.path.symlinkExists:
      var old: File
      result.failure.heed(old.open(result.path, fmReadWriteExisting), FILES_MOST)
      if result.failure.isSome: return
      discard fclose(old)
    result.openSecond(standing)



  #[ Writing ]#

  proc add*[B: char | uint8](save: var Save, bytes: openArray[B]) {.raises: [].} =
    ## Write next bytes of file, any count of them.
    ##   Nothing is written once system refused some byte, and `finish` then says so.
    save.checkBegun
    if save.failure.isSome or bytes.len == 0: return
    let count = csize_t(bytes.len)
    save.failure.heed fwrite(cast[ptr uint8](addr bytes[0]), 1, count, save.file) == count


  proc goBack(save: var Save, at: int) =
    ## Go back to place in file, whose bytes next ones then replace.
    ##   Internal of glazier: `chunks.nim` reaches it, to count frames of film at its end.
    if save.failure.isSome: return
    save.failure.heed fflush(save.file) == 0  # `fseek` of some library can drop that refusal.
    save.failure.heed fseek(save.file, at, SEEK_SET) == 0


  proc settle(failure: var Option[OSErrorCode], file: File) =
    ## Give each byte so far to disk itself, so loss of power later costs none of them.
    ##   File system that has no such step is taken as it is.
    failure.heed fflush(file) == 0
    if failure.isSome: return
    failure.heed commit(file.getFileHandle) == 0
    when not defined(windows):
      if failure.isSome and int32(failure.get) in [EINVAL, ENOTSUP]:
        failure = none(OSErrorCode)


  proc close(failure: var Option[OSErrorCode], file: var File) =
    ## Close file, and read answer.
    ##   `fclose` of Wine 9.0 answers 0 on full disk, so caller flushes first.
    if file.isNil: return
    failure.heed fclose(file) == 0
    file = nil



  #[ Taking Place ]#

  proc isPlain(path, path_second: string): bool =
    ## Tell whether rename onto path changes nothing but bytes of what stands there.
    ##   Old file is plain where it has one name and no link leads to it, and where second one has
    ##       its owner and its rights, and neither has attributes that could differ.
    ##     Attribute can hold rights for more people, or mark that person gave file.
    when defined(windows):
      try:
        let old = path.getFileInfo(followSymlink = false)
        old.kind == pcFile and old.linkCount == 1
      except OSError: false
    elif defined(linux) or defined(macosx):
      proc hasAttributes(path: string): bool =
        ## Tell whether file has attribute, but for label that system gives each file by itself.
        const LABEL = when defined(linux): "security.selinux\0" else: "com.apple.provenance\0"
        var names: array[LABEL.len + 1, char]  # Longer list does not fit, and is refused so.
        let count = when defined(linux): listxattr(cstring(path), addr names[0], csize_t(names.len))
          else: listxattr(cstring(path), addr names[0], csize_t(names.len), 0)
        if count < 0: errno != ENOTSUP  # File system without attributes says so.
        else: count > 0 and names.toOpenArray(0, count - 1) != LABEL.toOpenArray(0, LABEL.high)

      var old, second: Stat
      lstat(cstring(path), old) == 0 and lstat(cstring(path_second), second) == 0 and
        S_ISREG(old.st_mode) and old.st_nlink == 1 and
        old.st_mode == second.st_mode and old.st_uid == second.st_uid and
        old.st_gid == second.st_gid and
        not path.hasAttributes and not path_second.hasAttributes
    else: false  # What rename loses on other systems is unknown here.


  proc isRenamed(path, path_second: string): bool =
    ## Put second file in place of old one in one step, and tell whether system did.
    when defined(windows):
      let (old, second) = (newWideCString(path), newWideCString(path_second))
      moveFileExW(second, old, TO_DISK) != 0 or replaceFileW(old, second, nil, 0, nil, nil) != 0
    else: rename(cstring(path_second), cstring(path)) == 0


  proc settleFolder(folder: string) =
    ## Give new name of file to disk itself, so loss of power later leaves new file at its path.
    ##   Answer is left alone, since new file stands there whole by now, and old one is gone.
    when not defined(windows):  # Rename waits for disk there by itself.
      let handle = posix.open(cstring(folder), O_RDONLY)
      if handle < 0: return
      discard commit(handle)
      discard posix.close(handle)


  proc copyPiece(failure: var Option[OSErrorCode]; source, target: File; first, past: int64) =
    ## Copy bytes from first up to one past last, to same place in other file.
    if failure.isSome or first >= past: return
    failure.heed fseek(source, first, SEEK_SET) == 0
    failure.heed fseek(target, first, SEEK_SET) == 0
    var
      piece {.noinit.}: array[BYTES_PIECE, uint8]
      at = first
    while at < past and failure.isNone:
      let count = csize_t(min(int64(piece.len), past - at))
      failure.heed fread(addr piece[0], 1, count, source) == count
      if failure.isNone: failure.heed fwrite(addr piece[0], 1, count, target) == count
      at += int64(count)


  proc length(failure: var Option[OSErrorCode], file: File): int64 =
    ## Count bytes of file.
    failure.heed fseek(file, 0, SEEK_END) == 0
    if failure.isNone:
      result = int64(ftell(file))
      failure.heed result >= 0


  proc isWrittenOver(failure: var Option[OSErrorCode]; source, target: File): bool =
    ## Write bytes of second file over target, and tell whether target lost any of its own.
    let
      length_new = failure.length(source)
      length_old = failure.length(target)
    if failure.isSome: return false

    # Ask for room that old file lacks, and give all of it back where disk refuses.
    failure.copyPiece(source, target, length_old, length_new)
    if failure.isSome:
      discard setLength(target.getFileHandle, length_old)
      return false

    # Replace bytes of old file.
    failure.copyPiece(source, target, 0, min(length_old, length_new))
    if length_new < length_old: failure.heed setLength(target.getFileHandle, length_new) == 0
    failure.settle(target)
    true


  proc copyOver(save: var Save) =
    ## Write second file over old one, which keeps its name, its owner and all else.
    ##   Full disk refuses bytes past end of old file alone, so refusal leaves old file as it was.
    ##     Disk that copies on write can refuse others too, and second file then stays.
    var source, target: File
    save.failure.heed(source.open(save.path_second, fmRead), FILES_MOST)
    if save.failure.isSome: return

    # Take no buffer, since bytes that wait in one would be written after file is cut.
    save.failure.heed(target.open(save.path, fmReadWriteExisting, bufSize = 0), FILES_MOST)
    if save.failure.isNone:
      let is_changed = save.failure.isWrittenOver(source, target)
      save.failure.close(target)
      if save.failure.isSome and is_changed: save.path_second = ""  # It stays, as only whole one.
    discard fclose(source)


  proc finish*(save: sink Save): Option[OSErrorCode] {.raises: [].} =
    ## Put file at its path, and give error of system where it does not stand there whole.
    ##   Path then keeps what stood there, unless disk refused to write over bytes that it holds.
    ##     Whole new file then stands beside old one, as `glazier_1.part` or next number.
    ##   Save is gone afterwards, so build refuses `add` that follows in routine that owns save.
    save.checkBegun
    var save = save
    if save.path_second.len == 0:  # Device has its bytes already, or nothing could be opened.
      if not save.file.isNil: save.failure.heed fflush(save.file) == 0
      save.failure.close(save.file)
      return save.failure
    save.failure.settle(save.file)
    save.failure.close(save.file)

    # Rename second file, or copy it over old one that is not plain, or that system keeps there.
    if save.failure.isNone:
      let is_old = save.path.standing == Standing.Old
      var is_renamed = false
      if not is_old or isPlain(save.path, save.path_second):
        var failure: Option[OSErrorCode]
        failure.heed isRenamed(save.path, save.path_second)
        is_renamed = failure.isNone
        if not is_old: save.failure = failure
      if is_renamed:
        save.path_second = ""
        save.path.folder.settleFolder
      elif is_old: save.copyOver
    save.drop
    save.failure

else:
  const REFUSAL =
    "Page has no file to write; hand its bytes over: `URL.createObjectURL(new Blob([bytes]))`."
    ## Name what gives file to person on page.

  type Save* = object  ## Define save that no page begins.

  proc initSave*(path: string): Save {.error: REFUSAL.}
    ## Refuse on page.

  proc add*[B: char | uint8](save: var Save, bytes: openArray[B]) {.error: REFUSAL.}
    ## Refuse on page.

  proc finish*(save: sink Save): Option[OSErrorCode] {.error: REFUSAL.}
    ## Refuse on page.
