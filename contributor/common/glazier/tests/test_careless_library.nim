discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Hold writers where C library drops failure of its last write, or refuses close alone.
##   Library of Wine 9.0 drops it at `fclose`, so small picture was lost in silence there.
##     GNU library names full disk at both `fclose` and `fseeko`, and Wine at `_fseeki64` alone.
##     Routines below drop it at both, which is worst that writers can meet.
##   File system can lack what save asks for: `fsync`, and attributes of files.
##   Library of Windows can refuse with no error, and last error is then that of some call before.
##     Under Wine 9.0 it does so where disk takes part of bytes, and where 509 files are open.
##   Program answers for these routines itself: linker takes ones below in their place.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest

when defined(linux) or defined(windows):
  import std/[options, os, oserrors, times]

  import ../src/glazier/[films, pictures]
  import ./suites/fixtures


  proc failureOfFilm(path: string, count: int): Option[OSErrorCode] =
    ## Write small film, all of which stands in buffer of C library until its end.
    var film = initFilm(path, 1, 1)
    for _ in 1..count: film.add([0'u32], initDuration(milliseconds = 80))
    film.finish


when defined(linux):
  import std/[sequtils, strutils]
  from std/posix import chmod, EDQUOT, EINVAL, ENODATA, ENOSYS, ENOTSUP, errno, Mode


  var  #  Set what routines of C below do; mutable, since they alone read it.
    IS_CLOSE_REFUSED = false  ## Set whether close is refused.
    ERROR_POOR = cint(0)
      ## Set error of `fsync` where file system has neither that nor attributes, or 0 where it has.
      ##   It then lacks rename that replaces nothing too.
    LABELS: seq[string]  ## Set labels that system gives file after file, or none; `?` is refused.
    LIST = "security.selinux\0"  ## Set list of attributes that each file with label has.
    COUNT_GIVEN = 0  ## Count files that were given rights.

  proc fflush(file: File): cint {.importc, header: "<stdio.h>".}
    ## Give last bytes to system, and answer 0 where it took them all.

  proc fpurge(file: File) {.header: "<stdio_ext.h>", importc: "__fpurge".}
    ## Forget bytes that system did not take.

  proc seek(file: cint, at: clong, origin: cint): clong {.header: "<unistd.h>", importc: "lseek".}
    ## Go to place in file of system, or answer -1.

  proc fileno(file: File): cint {.importc, header: "<stdio.h>".}
    ## Name file of system behind file.


  proc writeCareless(file: File) =
    ## Write last bytes, lose those that system refused, and say nothing.
    discard fflush(file)
    fpurge(file)


  proc seekCareless(file: File, at: clong, origin: cint): cint {.cdecl, exportc: "fseeko".} =
    ## Go to place in file, after last bytes went their way.
    file.writeCareless
    if seek(file.fileno, at, origin) < 0: -1 else: 0


  proc closeCareless(file: File): cint {.cdecl, exportc: "fclose".} =
    ## Leave file open until program ends, after last bytes went their way.
    file.writeCareless
    if not IS_CLOSE_REFUSED: return 0
    errno = EDQUOT
    -1

  proc shutWhole(file: cint): cint {.cdecl, importc: "__close".}
    ## Close file of system.


  proc shutCareless(file: cint): cint {.cdecl, exportc: "close".} =
    ## Close file of system, and then refuse, as `fclose` above does, which passes this one on.
    result = shutWhole(file)
    if IS_CLOSE_REFUSED:
      errno = EDQUOT
      result = -1


  proc syncPoor(file: cint): cint {.cdecl, exportc: "fsync".} =
    ## Say that file has no such step, as some network and user file systems do.
    if ERROR_POOR == 0: return 0
    errno = ERROR_POOR
    -1

  {.passL: "-Wl,--wrap=renameat2".}  # Header of C library declares it otherwise than Nim would.

  proc renameWhole(
    folder: cint, path: cstring, folder_new: cint, path_new: cstring, flags: cuint
  ): cint {.cdecl, importc: "__real_renameat2".}
    ## Give file other name, as flags say.


  proc renamePoor(
    folder: cint, path: cstring, folder_new: cint, path_new: cstring, flags: cuint
  ): cint {.cdecl, exportc: "__wrap_renameat2".} =
    ## Say that file system cannot keep what stands at new name, as some do not.
    if ERROR_POOR == 0: return renameWhole(folder, path, folder_new, path_new, flags)
    errno = if ERROR_POOR == ENOTSUP: ENOSYS else: EINVAL  # Older system lacks whole call.
    -1


  proc giveCounted(file: cint, rights: Mode): cint {.cdecl, exportc: "fchmod".} =
    ## Give file rights, and count that.
    inc COUNT_GIVEN
    chmod(cstring("/proc/self/fd/" & $file), rights)


  proc listPoor(path: cstring, names: ptr char, room: csize_t): int {.
    cdecl, exportc: "listxattr"
  .} =
    ## Say that file system has no attributes, as FAT, or that file has label alone.
    if ERROR_POOR != 0:
      errno = ENOTSUP
      return -1
    if LABELS.len == 0: return 0
    copyMem(names, cstring(LIST), LIST.len)
    LIST.len


  proc readPoor(path, name: cstring; value: ptr char; room: csize_t): int {.
    cdecl, exportc: "getxattr"
  .} =
    ## Give label of file, i.e. next one of list.
    if LABELS.len == 0:
      errno = ENODATA
      return -1
    let label = LABELS[0]
    LABELS.delete 0
    if label == "?":
      errno = ENODATA
      return -1
    copyMem(value, cstring(label), label.len)
    label.len


when defined(windows):
  import std/widestrs


  var  #  Set what replacement does; mutable, for routine of system below.
    IS_REPLACED_HALF = false  ## Set whether it removes old file, and then fails.

  {.passL: "-Wl,--wrap=ReplaceFileW".}

  proc replaceWhole(old, second, kept: WideCString; flags: int32; a, b: pointer): int32 {.
    importc: "__real_ReplaceFileW", stdcall
  .}
    ## Put second file in place of old one.


  proc replaceHalf(old, second, kept: WideCString; flags: int32; a, b: pointer): int32 {.
    exportc: "__wrap_ReplaceFileW", stdcall
  .} =
    ## Remove old file, and fail, as system can (error 1176 of `ReplaceFileW`).
    if not IS_REPLACED_HALF: return replaceWhole(old, second, kept, flags, a, b)
    removeFile $old
    0


  type Call {.pure.} = enum  ## Define calls of C library that can refuse with no error.
    None, Write, Flush, Seek, Close

  const  #  Spell errors of Windows.
    ERROR_FILES = OSErrorCode(4)  ## Spell `ERROR_TOO_MANY_OPEN_FILES`.
    ERROR_FULL = OSErrorCode(112)  ## Spell `ERROR_DISK_FULL`.
    FILES_TRIED = 3000  ## Count films begun at once, past any bound that library has by itself.

  var CALL_REFUSED = Call.None  ## Name call that refuses; mutable, for routines of C below.

  {.passL: "-Wl,--wrap=fwrite,--wrap=fflush,--wrap=__imp__fseeki64,--wrap=fclose".}

  proc writeWhole(bytes: pointer; size, count: csize_t; file: File): csize_t {.
    cdecl, importc: "__real_fwrite"
  .}
    ## Give bytes to C library.

  proc flushWhole(file: File): cint {.cdecl, importc: "__real_fflush".}
    ## Give last bytes to system.


  var SEEK_WHOLE {.importc: "__real___imp__fseeki64".}: proc(
    file: File, at: int64, origin: cint
  ): cint {.cdecl.}
    ## Go to place in file, through pointer that library of Windows gives; linker fills it.

  proc closeWhole(file: File): cint {.cdecl, importc: "__real_fclose".}
    ## Close file.


  proc writePart(bytes: pointer; size, count: csize_t; file: File): csize_t {.
    cdecl, exportc: "__wrap_fwrite"
  .} =
    ## Take half of bytes, and name no error.
    if CALL_REFUSED == Call.Write: count div 2 else: writeWhole(bytes, size, count, file)


  proc flushSilent(file: File): cint {.cdecl, exportc: "__wrap_fflush".} =
    ## Refuse last bytes, and name no error.
    if CALL_REFUSED == Call.Flush: -1 else: flushWhole(file)


  proc seekSilent(file: File, at: int64, origin: cint): cint {.cdecl.} =
    ## Refuse place, and name no error.
    if CALL_REFUSED == Call.Seek: -1 else: SEEK_WHOLE(file, at, origin)

  var SEEK_LED {.exportc: "__wrap___imp__fseeki64".} = seekSilent
    ## Lead each call to routine above, through pointer that program calls; mutable, as C has it.


  proc closeSilent(file: File): cint {.cdecl, exportc: "__wrap_fclose".} =
    ## Close file, then refuse, and name no error.
    let answer = closeWhole(file)
    if CALL_REFUSED == Call.Close: -1 else: answer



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
        for cut in 60..<whole:  # Count stands before byte 53.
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

          # First error is cause, so refusal at close never takes its place.
          check writePng("/dev/full", 1, 1, [0'u32]) == some(OSErrorCode(ENOSPC))
          check failureOfFilm("/dev/full", 2) == some(OSErrorCode(ENOSPC))
        IS_CLOSE_REFUSED = false


  test "a file system without `fsync` and attributes still takes a file, by rename":
    when not defined(linux): skip()  # Routines above stand on Linux alone.
    else:
      withFolder folder:
        let path = folder / "picture.png"
        for error in [cint(0), EINVAL, ENOTSUP]:
          path.writeFile "old file"
          let id = path.getFileInfo.id
          ERROR_POOR = error
          let failure = writePng(path, 1, 1, [0'u32])
          ERROR_POOR = 0
          check failure.isNone
          check path.readFile != "old file"
          check path.getFileInfo.id != id  # Rename puts other file there, and copy never does.

          let path_free = folder / "free.png"
          ERROR_POOR = error
          let failure_free = writePng(path_free, 1, 1, [0'u32])
          ERROR_POOR = 0
          check failure_free.isNone and path_free.readFile == path.readFile
          removeFile path_free


  test "a file whose label is that of each new one is renamed, and one with its own is not":
    when not defined(linux): skip()  # Routines above stand on Linux alone.
    else:
      withFolder folder:
        let path = folder / "picture.png"
        for (labels, list, is_renamed) in {
          @["common", "common"]: "security.selinux\0", @["common", "mine"]: "security.selinux\0",
          @["?", "?"]: "security.selinux\0",  # System that does not tell can hide difference.
          @["common", "common"]: "security.selinux\0system.posix_acl_access\0",
        }.mapIt((it[0], it[1], it[0] == @["common", "common"] and it[1].count('\0') == 1)):
          path.writeFile "old file"
          let id = path.getFileInfo.id
          (LABELS, LIST, COUNT_GIVEN) = (labels, list, 0)
          check writePng(path, 1, 1, [0'u32]).isNone
          check (path.getFileInfo.id != id) == is_renamed
          check COUNT_GIVEN == int(is_renamed)  # Second file stays private where lists differ.
          LABELS.setLen 0


  test "a replacement that fails half way still puts the new file there":
    when not defined(windows): skip()  # Rename of other systems has no half way.
    else:
      withFolder folder:
        let path = folder / "picture.png"
        path.writeFile "old file"
        IS_REPLACED_HALF = true
        let failure = writePng(path, 1, 1, [0'u32])
        IS_REPLACED_HALF = false
        check failure.isNone
        check path.fileExists and path.readFile != "old file"
        var count = 0
        for _ in walkDir(folder): inc count
        check count == 1


  test "a second file among the temporary files stays private":
    when not defined(linux): skip()  # Routines above stand on Linux alone.
    else:
      withFolder folder:
        let path = folder / "picture.png"
        withoutRoot folder:
          path.writeFile "old file"  # Its group is that of its writer, as that of second file.
          folder.setFilePermissions {fpUserRead, fpUserExec}  # Folder takes no new file so.
          COUNT_GIVEN = 0
          check writePng(path, 1, 1, [0'u32]).isNone
          check COUNT_GIVEN == 0
          folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}
        check path.readFile != "old file"


  test "a refusal with no error is named as full disk, and never by error of call before":
    when not defined(windows): skip()  # Only library of Windows refuses so.
    else:
      withFolder folder:
        let path = folder / "film.png"
        path.writeFile "old file"
        for call in Call:
          let expected = if call == Call.None: none(OSErrorCode) else: some(ERROR_FULL)
          CALL_REFUSED = call
          let (picture, film) = (writePng(path, 1, 1, [0'u32]), failureOfFilm(path, 2))
          CALL_REFUSED = Call.None
          check picture == (if call == Call.Seek: none(OSErrorCode) else: expected)
          check film == expected

          # Program makes call of its own while film is under way, and that leaves error behind.
          proc failureOfLater(): Option[OSErrorCode] =
            ## End film whose last call is refused after one that found no folder.
            var film = initFilm(path, 1, 1)
            film.add([0'u32], initDuration(milliseconds = 80))
            check not fileExists(folder / "none" / "film.png")
            check osLastError() notin [OSErrorCode(0), ERROR_FULL]
            CALL_REFUSED = call
            result = film.move.finish
            CALL_REFUSED = Call.None
          check failureOfLater() == expected


  test "a file past those that the library holds open is named":
    when not defined(windows): skip()  # Other libraries leave that bound to system, which names it.
    else:
      withFolder folder:
        var
          films: seq[Film]
          failure = none(OSErrorCode)
        for index in 1..FILES_TRIED:
          films.add initFilm(folder / $index, 1, 1)
          failure = writePng(folder / "picture.png", 1, 1, [0'u32])
          if failure.isSome: break
        check failure == some(ERROR_FILES)
        for number in 1..2:  # Next picture lacks room for its second file, and then for question.
          films.add initFilm(folder / $(FILES_TRIED + number), 1, 1)
          check writePng(folder / "picture.png", 1, 1, [0'u32]) == some(ERROR_FILES)
        films.setLen 0  # Close each file, so folder can go.
