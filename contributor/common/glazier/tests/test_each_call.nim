discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Hold saves where system refuses any one call, and where program dies before any one.
##   Linker leads each call through routine below, which counts it.
##     So each test runs same save again and again, and strikes one call later each time.
##       It ends once save makes fewer calls than that, so no call is left out.
##   Not covered: loss of power, where disk forgets bytes that system had taken.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest

when defined(linux):
  import std/[importutils, options, os, oserrors, sequtils, strutils, times]
  from std/posix import EIO, chmod, errno, exitnow, fork, Mode, waitpid, WEXITSTATUS, WIFEXITED

  import ../src/glazier
  import ../src/glazier/saves {.all.}
  import ./suites/fixtures

  privateAccess(Save)  # Test asks save under way whether it was refused.


  type
    Strike {.pure.} = enum  ## Define what happens at call that is struck.
      None,
      Refusal,  ## Refuse that call, and take half of bytes where it writes.
      Nothing,  ## Refuse that call, and take none of its bytes.
      Outage,
        ## Refuse that call and each one after it, as disk that somebody pulls out.
        ##   Removal still works, as where second file stands on other disk.
      Kinds,  ## Refuse each call whose name is listed, from that call on.
      Theft,  ## Remove second file each time that disk has its bytes, and refuse nothing.
      Death  ## End program before that call.

    Place {.pure.} = enum  ## Define what stands at path before save.
      Free,  ## Mark path that is free.
      Plain,  ## Mark file that rename replaces.
      Shared,  ## Mark file with second name, which copy goes over.
      Foreign,  ## Mark file of other owner, which copy goes over too; only root makes it.
      Linked,  ## Mark link to file, which rename replaces behind it.
      Dangling  ## Mark link that names nothing.

    Maker {.pure.} = enum  ## Define what is saved.
      Bytes, Picture, Film,
      Robbed  ## Mark bytes whose second file somebody removes before end.

  const  #  Fix samples.
    PLACES_COPIED = {Place.Shared, Place.Foreign}  ## List places that copy goes over.
    RIGHTS = 0o666
      ## Give old file rights that system takes from each new one, unless they are given again.
    LENGTHS = [0, 5, 70_000, 200_000]
      ## Set lengths of old file: none, less than each new one, and more than one or each.
    LENGTH_NEW = 100_000  ## Set length of bytes saved, past one piece of copy.
    SIDE = 180  ## Set side of picture of noise, whose file is past one piece too.
    CALLS_MOST = 1000  ## Bound calls of one save, so test ends where save never does.
    CALLS_LEAST = 8  ## Set floor for calls of one save, so test that counts none fails.
    DIED = 77  ## Name status of child that died at its call.

  var  #  Hold what routines of C below count and do; mutable, since C calls them.
    BLOW = Strike.None
    CALL_STRUCK = 0
    CALLS = 0
    NAMES: seq[string]  # Name calls of one save, in order; child that dies needs none.
    PATHS_SETTLED: seq[string]  # Name each file and folder that `fsync` was asked for.
    KINDS_STRUCK: seq[string]  # Name calls that are refused each time.
    RIGHTS_SECOND: seq[int]  # Read rights of second file at each call that gives it name or copies.


  var SECOND = ""  ## Name second file of save under way; mutable, for routine below.


  proc isStruck(symbol: string): bool =
    ## Count one call, and tell whether system refuses it; child dies here instead.
    if BLOW == Strike.None: return false
    inc CALLS
    if BLOW != Strike.Death: NAMES.add symbol
    if BLOW == Strike.Refusal and symbol in ["fread", "fwrite"]:
      let blow = BLOW
      BLOW = Strike.None  # Question below is that of test, and no call of save.
      if SECOND.fileExists: RIGHTS_SECOND.add SECOND.rightsWhole
      BLOW = blow
    if BLOW == Strike.Kinds:
      result = symbol in KINDS_STRUCK and CALLS >= CALL_STRUCK
      if result: errno = EIO
      return
    let is_out = BLOW == Strike.Outage and symbol notin ["remove", "unlink"]
    if CALLS != CALL_STRUCK and not (is_out and CALLS > CALL_STRUCK): return false
    if BLOW == Strike.Death: exitnow(DIED)
    errno = EIO
    true


  # Lead each call through its counter, whose name linker takes in place of true one.
  {.passL: "-Wl,--wrap=fopen,--wrap=fwrite,--wrap=fread,--wrap=fflush,--wrap=fclose".}
  {.passL: "-Wl,--wrap=fseeko,--wrap=ftello,--wrap=fsync,--wrap=ftruncate,--wrap=rename".}
  {.passL: "-Wl,--wrap=unlink,--wrap=fdopen,--wrap=fcntl,--wrap=fstat,--wrap=getxattr,--wrap=remove,--wrap=fchmod,--wrap=stat,--wrap=lstat".}
  {.passL: "-Wl,--wrap=listxattr,--wrap=open,--wrap=close,--wrap=readlink".}

  template lead(name: untyped; symbol: string; refused: untyped; R: typedesc) {.dirty.} =
    ## Count call of that name, which takes up to four words, and give refusal where it is struck.
    proc `name Whole`(a, b, c, d: uint): R {.cdecl, importc: "__real_" & symbol.}
    proc `name Led`(a, b, c, d: uint): R {.cdecl, exportc: "__wrap_" & symbol.} =
      if isStruck(symbol): refused else: `name Whole`(a, b, c, d)

  lead(open, "fopen", nil, pointer)
  lead(create, "open", -1, cint)
  lead(follow, "readlink", -1, int)
  lead(read, "fread", 0, csize_t)
  lead(seek, "fseeko", -1, cint)
  lead(tell, "ftello", -1, int)
  lead(cut, "ftruncate", -1, cint)
  lead(rename, "rename", -1, cint)
  lead(unlink, "unlink", -1, cint)
  lead(remove, "remove", -1, cint)
  lead(chmod, "fchmod", -1, cint)
  lead(stat, "stat", -1, cint)
  lead(lstat, "lstat", -1, cint)
  lead(attributes, "listxattr", -1, int)
  lead(label, "getxattr", -1, int)
  lead(join, "fdopen", nil, pointer)
  lead(double, "fcntl", -1, cint)
  lead(ask, "fstat", -1, cint)
  lead(flush, "fflush", -1, cint)


  proc syncWhole(file: cint): cint {.cdecl, importc: "__real_fsync".}
    ## Give bytes of file to disk.

  proc syncLed(file: cint): cint {.cdecl, exportc: "__wrap_fsync".} =
    ## Give bytes of file to disk, or name in folder, and note whose they are.
    let blow = BLOW
    BLOW = Strike.None  # Questions below are those of test, and no calls of save.
    let
      path = expandSymlink("/proc/self/fd/" & $file)
      symbol = if path.dirExists: "fsync of folder" else: "fsync"
    BLOW = blow
    if isStruck(symbol): return -1
    if BLOW == Strike.Refusal: PATHS_SETTLED.add path
    result = syncWhole(file)
    if BLOW == Strike.Theft and path.endsWith(".part"):
      BLOW = Strike.None  # Removal is that of other person, and no call of save.
      removeFile path
      BLOW = Strike.Theft

  proc writeWhole(bytes: pointer; size, count: csize_t; file: pointer): csize_t {.
    cdecl, importc: "__real_fwrite"
  .}
    ## Give bytes to C library.

  proc writeLed(bytes: pointer; size, count: csize_t; file: pointer): csize_t {.
    cdecl, exportc: "__wrap_fwrite"
  .} =
    ## Take half of bytes where call is struck, as disk does that has room for some.
    if not isStruck("fwrite"): return writeWhole(bytes, size, count, file)
    let count_taken = if BLOW == Strike.Refusal: count div 2 else: 0
    if count_taken > 0: discard writeWhole(bytes, size, count_taken, file)
    errno = EIO
    count_taken

  proc shutWhole(file: cint): cint {.cdecl, importc: "__real_close".}
    ## Close file of system.

  proc shutLed(file: cint): cint {.cdecl, exportc: "__wrap_close".} =
    ## Close file of system, and then refuse where call is struck, as Linux does.
    let is_struck = isStruck("close")
    result = shutWhole(file)
    if is_struck:
      errno = EIO
      result = -1

  proc closeWhole(file: pointer): cint {.cdecl, importc: "__real_fclose".}
    ## Close file.

  proc closeLed(file: pointer): cint {.cdecl, exportc: "__wrap_fclose".} =
    ## Close file, and then refuse where call is struck.
    let is_struck = isStruck("fclose")
    result = closeWhole(file)
    if is_struck:
      errno = EIO
      result = -1



  #[ Saves ]#

  let
    NEW = repeat('n', LENGTH_NEW)
    NOISE = Look.Noise.sample(SIDE, SIDE).bytes


  proc make(maker: Maker, path: string): Option[OSErrorCode] =
    ## Save one file of that kind at path.
    case maker
    of Maker.Bytes, Maker.Robbed:
      var save = initSave(path)
      save.add NEW.toOpenArray(0, 9)
      save.add NEW.toOpenArray(10, NEW.high)
      if maker == Maker.Robbed and save.path_second.len > 0:
        let blow = BLOW
        BLOW = Strike.None  # Removal is that of other person, and no call of save.
        removeFile save.path_second
        BLOW = blow
      save.finish
    of Maker.Picture: writePng(path, SIDE, SIDE, NOISE)
    of Maker.Film:
      var film = initFilm(path, SIDE, SIDE)
      for _ in 1..2: film.add(NOISE, initDuration(milliseconds = 80))
      film.finish


  proc prepare(folder: string; place: Place; length: int) =
    ## Put into empty folder what stands before save, as file `path` or as link of that name.
    removeDir folder
    createDir folder
    let old = repeat('o', length)
    case place
    of Place.Free: discard
    of Place.Plain: writeFile(folder / "path", old)
    of Place.Shared:
      writeFile(folder / "path", old)
      createHardlink(folder / "path", folder / "other")
    of Place.Foreign:
      writeFile(folder / "path", old)
      doAssert chown(cstring(folder / "path"), OWNER_OTHER, 0) == 0
    of Place.Linked:
      writeFile(folder / "other", old)
      createSymlink(folder / "other", folder / "path")
    of Place.Dangling: createSymlink(folder / "other", folder / "path")
    if place notin {Place.Free, Place.Dangling}:
      doAssert chmod(cstring(folder / "path"), Mode(RIGHTS)) == 0


  iterator samples(): tuple[place: Place, length: int, maker: Maker] =
    ## Walk each place with each length of old file, and each kind of new one.
    for maker in Maker:
      for place in Place:
        for length in LENGTHS:
          if place in {Place.Free, Place.Dangling} and length > 0: continue
          if place == Place.Foreign and (geteuid() != 0 or maker != Maker.Bytes): continue
          yield (place, length, maker)


  proc strike(blow: Strike; call: int; maker: Maker; path: string): Option[OSErrorCode] =
    ## Save while that call is struck, and name each call.
    (BLOW, CALL_STRUCK, CALLS) = (blow, call, 0)
    NAMES.setLen 0
    PATHS_SETTLED.setLen 0
    RIGHTS_SECOND.setLen 0
    SECOND = path.parentDir / "glazier_1.part"
    result = make(maker, path)
    BLOW = Strike.None


  proc read(path: string): Option[string] =
    ## Read file, or nothing where none stands.
    if path.fileExists: some(path.readFile) else: none(string)


  proc seconds(folder: string): seq[string] =
    ## Read each second file that stands in folder.
    toSeq(walkDir(folder)).filterIt(it.path.endsWith(".part")).mapIt(it.path.readFile)


suite "Internal: Each call":
  test "a call that the system refuses leaves the old file, or the new one whole":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          (path, other) = (folder / "path", folder / "other")
        for (place, length, maker) in samples():
          prepare(folder, place, length)
          let old = path.read
          check make(maker, path).isNone
          let new = path.read
          check new.isSome and new != old and folder.seconds.len == 0
          let files_before = filesOpen()

          for blow in [Strike.Refusal, Strike.Nothing, Strike.Outage]:
            if blow == Strike.Nothing and maker notin {Maker.Bytes, Maker.Robbed}:
              continue  # Copy is same for each.
            for call in 1..CALLS_MOST:
              prepare(folder, place, length)
              let failure = strike(blow, call, maker, path)
              checkpoint $(place, length, maker, blow, call, failure)
              check filesOpen() == files_before
              if old.isSome: check path.rightsWhole == RIGHTS
              if place in {Place.Linked, Place.Dangling}: check path.symlinkExists
              if place == Place.Shared: check other.read == path.read

              if failure.isNone: check path.read == new
              else:
                #   Link that system does not read gives other error, since it leads nowhere then.
                check failure == some(OSErrorCode(EIO)) or
                  (place in {Place.Linked, Place.Dangling} and failure == some(OSErrorCode(ELOOP)))
                # Mixed file stands only where disk took some byte of new one, and refused rest.
                #   New one then stands whole beside it.
                #   So it does where disk that is gone does not even cut old file back.
                if path.read == old:
                  check folder.seconds.len == 0 or
                    (blow == Strike.Outage and folder.seconds == @[new.get])
                else:
                  check place in PLACES_COPIED and folder.seconds == @[new.get]
                  check old.get.len == 0 or blow == Strike.Outage or path.read.get[0] == new.get[0]
                  check path.read == new or path.read.get.len >= old.get.len  # Rest stays too.

              # Refusal of bytes is told each time, and so is that of file that keeps them.
              if call <= NAMES.len and blow == Strike.Refusal:
                let
                  name = NAMES[call-1]
                  closes = toSeq(0..NAMES.high).filterIt(NAMES[it] == "fclose")
                  # Two questions, bytes read once more, and end of reading give nothing to lose.
                  count_idle = 2 * int(old.isSome) + int(maker == Maker.Robbed)
                if name in ["fwrite", "fread", "fflush", "fsync", "ftruncate"]: check failure.isSome
                if name == "close" and NAMES[call-2] == "fsync": check failure.isSome
                if name == "fsync of folder" and place in PLACES_COPIED: check failure.isSome
                if failure.isNone and name == "fclose":
                  check call - 1 == closes[^1] or call - 1 in closes[0..<count_idle]
              if CALLS < call:
                check failure.isNone and call > CALLS_LEAST
                break
              check call < CALLS_MOST


  test "several kinds of call that the system refuses together lose no whole file":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          path = folder / "path"
          kinds = [
            "fcntl", "rename", "lstat", "fsync", "fsync of folder", "ftruncate", "fwrite", "fchmod",
            "unlink"
          ]
        for place in [Place.Free, Place.Plain, Place.Shared]:
          for maker in [Maker.Bytes, Maker.Robbed]:
            prepare(folder, place, 5)
            let old = path.read
            check make(maker, path).isNone
            let new = path.read
            for one in kinds:
              for two in kinds:
                prepare(folder, place, 5)
                KINDS_STRUCK = @[one, two]
                let failure = strike(Strike.Kinds, 0, maker, path)
                checkpoint $(place, maker, one, two, failure)
                if failure.isNone: check path.read == new
                else: check path.read == old or folder.seconds == @[new.get]


  test "a second file that loses its name each time is refused, and the old file stays":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let folder = folder_whole / "in"
        for place in [Place.Free, Place.Plain, Place.Shared]:
          prepare(folder, place, 5)
          let old = read(folder / "path")
          check strike(Strike.Theft, 0, Maker.Bytes, folder / "path") == some(OSErrorCode(ENOENT))
          check read(folder / "path") == old and folder.seconds.len == 0


  test "the folder of a second file among the temporary files is flushed too":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder:
        let path = folder / "path"
        path.writeFile "old"
        withoutRoot folder:
          folder.setFilePermissions {fpUserRead, fpUserExec}  # Folder takes no new file so.
          check strike(Strike.Refusal, 0, Maker.Bytes, path).isNone
          check getTempDir().normalizedPath in PATHS_SETTLED
          folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}
        check path.readFile == NEW


  test "the new file stays where the old one is gone or mixed, or where nobody can tell":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          path = folder / "path"
        prepare(folder, Place.Plain, 5)
        check strike(Strike.Refusal, 0, Maker.Bytes, path).isNone
        let (named, renamed) = (NAMES.find("lstat"), NAMES.find("rename"))

        # Disk goes before rename, and later answers no question.
        prepare(folder, Place.Plain, 5)
        KINDS_STRUCK = @["lstat", "open", "rename"]
        check strike(Strike.Kinds, renamed + 1, Maker.Bytes, path).isSome
        check path.read != some(NEW) and folder.seconds == @[NEW]

        # Disk refuses to keep bytes past end of old file, and then to cut them off again.
        for (length, kinds) in {5: @["fsync", "ftruncate"], 0: @["fsync", "ftruncate", "fseeko"]}:
          prepare(folder, Place.Shared, length)
          check strike(Strike.Refusal, 0, Maker.Bytes, path).isNone
          let settled = toSeq(0..NAMES.high).filterIt(NAMES[it] == "fsync")
          prepare(folder, Place.Shared, length)
          KINDS_STRUCK = kinds
          check strike(Strike.Kinds, settled[1] + 1, Maker.Bytes, path).isSome
          check path.getFileSize > length and folder.seconds == @[NEW]

        # Old file goes, and system does not tell so where it is asked first.
        prepare(folder, Place.Plain, 5)
        (BLOW, CALL_STRUCK, CALLS) = (Strike.Refusal, named + 1, 0)
        var save = initSave(path)
        save.add NEW.toOpenArray(0, 9)
        save.add NEW.toOpenArray(10, NEW.high)
        BLOW = Strike.None
        removeFile path
        BLOW = Strike.Refusal
        let failure = save.move.finish
        BLOW = Strike.None
        check failure == some(OSErrorCode(ENOENT)) and folder.seconds == @[NEW]


  test "a link that leads nowhere the system can tell is refused before its first byte":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let folder = folder_whole / "in"
        prepare(folder, Place.Dangling, 0)
        NAMES.setLen 0
        (BLOW, CALL_STRUCK, CALLS) = (Strike.Refusal, 2, 0)  # First call looks for device.
        let save = initSave(folder / "path")
        BLOW = Strike.None
        check NAMES[1] == "readlink" and save.failure == some(OSErrorCode(ELOOP))


  test "the disk has the new bytes before the old ones go, and the new name after":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let folder = folder_whole / "in"
        for (place, length, maker) in samples():
          prepare(folder, place, length)
          check strike(Strike.Refusal, 0, maker, folder / "path").isNone
          let
            settled = toSeq(0..NAMES.high).filterIt(NAMES[it].startsWith("fsync"))
            removed = toSeq(0..NAMES.high).filterIt(NAMES[it] in ["remove", "unlink"])
            renamed = NAMES.find("rename")
          checkpoint $(place, length, maker, NAMES)
          let  # Copy asks disk for room before it, where new file is longer.
            has_room = place in PLACES_COPIED and length < getFileSize(folder / "path")
            count_settled = (if place notin PLACES_COPIED: 2 elif has_room: 4 else: 3) +
              int(maker == Maker.Robbed)  # Second file is written twice.
          check settled.len == count_settled and "fwrite" notin NAMES[settled[^1]..^1]
          for index in 0..int(maker == Maker.Robbed):  # Some disks refuse bytes only there.
            check NAMES[settled[index] + 1] == "close"
          if place notin PLACES_COPIED:
            check settled[^2] < renamed and renamed < settled[^1]
            check "lstat" in NAMES[settled[^2]..renamed]  # Name is asked for after wait for disk.
            check PATHS_SETTLED[^1] == folder
            # Rights go to disk with bytes, and only file that rename takes gets them.
            if place != Place.Free and place != Place.Dangling:
              check NAMES.find("fchmod") in 0..settled[^2]
          else:  # Second file goes once disk has each byte of old one, and it is there till then.
            check renamed < 0 and removed.len > 0 and settled[^1] < removed[0]
            check "fwrite" in NAMES[settled[0]..settled[^1]]
            # Name of second file is on disk before old one is touched.
            check PATHS_SETTLED[1 + int(maker == Maker.Robbed)] == folder
            check PATHS_SETTLED[^1] == folder / "path"
            check "fchmod" notin NAMES
            check RIGHTS_SECOND.allIt(it == 0o600)


  test "a program that dies before any call leaves the old file whole, or the new one":
    when not defined(linux): skip()  # Child of this program is that of Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          path = folder / "path"
        for (place, length, maker) in samples():
          prepare(folder, place, length)
          let old = path.read
          check make(maker, path).isNone
          let new = path.read

          for call in 1..CALLS_MOST:
            prepare(folder, place, length)
            let child = fork()
            doAssert child >= 0
            if child == 0:
              exitnow(if strike(Strike.Death, call, maker, path).isNone: 0 else: 1)
            var status: cint
            doAssert waitpid(child, status, 0) == child
            checkpoint $(place, length, maker, call)
            check WIFEXITED(status) and WEXITSTATUS(status) in [0, DIED]
            if place in PLACES_COPIED: check path.read in [old, new] or folder.seconds == @[new.get]
            else: check path.read in [old, new]
            if WEXITSTATUS(status) == 0:
              check path.read == new and folder.seconds.len == 0 and call > CALLS_LEAST
              break
            check call < CALLS_MOST
