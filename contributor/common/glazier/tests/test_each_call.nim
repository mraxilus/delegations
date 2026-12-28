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
  from std/posix import EIO, errno, fork, waitpid, exitnow, WEXITSTATUS, WIFEXITED

  import ../src/glazier
  import ../src/glazier/saves {.all.}
  import ./suites/fixtures

  privateAccess(Save)  # Test asks save under way whether it was refused.


  type
    Strike {.pure.} = enum  ## Define what happens at call that is struck.
      None, Refusal, Death

    Place {.pure.} = enum  ## Define what stands at path before save.
      Free,  ## Mark path that is free.
      Plain,  ## Mark file that rename replaces.
      Shared,  ## Mark file with second name, which copy goes over.
      Linked,  ## Mark link to file, which rename replaces behind it.
      Dangling  ## Mark link that names nothing.

    Maker {.pure.} = enum  ## Define what is saved.
      Bytes, Picture, Film

  const  #  Fix samples.
    RIGHTS = {fpUserRead, fpUserWrite, fpGroupRead, fpGroupWrite, fpOthersRead, fpOthersWrite}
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


  proc isStruck(symbol: string): bool =
    ## Count one call, and tell whether system refuses it; child dies here instead.
    if BLOW == Strike.None: return false
    inc CALLS
    if BLOW != Strike.Death: NAMES.add symbol
    if CALLS != CALL_STRUCK: return false
    if BLOW == Strike.Death: exitnow(DIED)
    errno = EIO
    true


  # Lead each call through its counter, whose name linker takes in place of true one.
  {.passL: "-Wl,--wrap=fopen,--wrap=fwrite,--wrap=fread,--wrap=fflush,--wrap=fclose".}
  {.passL: "-Wl,--wrap=fseeko,--wrap=ftello,--wrap=fsync,--wrap=ftruncate,--wrap=rename".}
  {.passL: "-Wl,--wrap=unlink,--wrap=remove,--wrap=chmod,--wrap=stat,--wrap=lstat".}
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
  lead(sync, "fsync", -1, cint)
  lead(cut, "ftruncate", -1, cint)
  lead(rename, "rename", -1, cint)
  lead(unlink, "unlink", -1, cint)
  lead(remove, "remove", -1, cint)
  lead(chmod, "chmod", -1, cint)
  lead(stat, "stat", -1, cint)
  lead(lstat, "lstat", -1, cint)
  lead(attributes, "listxattr", -1, int)
  lead(flush, "fflush", -1, cint)


  proc writeWhole(bytes: pointer; size, count: csize_t; file: pointer): csize_t {.
    cdecl, importc: "__real_fwrite"
  .}
    ## Give bytes to C library.

  proc writeLed(bytes: pointer; size, count: csize_t; file: pointer): csize_t {.
    cdecl, exportc: "__wrap_fwrite"
  .} =
    ## Take half of bytes where call is struck, as disk does that has room for some.
    if not isStruck("fwrite"): return writeWhole(bytes, size, count, file)
    discard writeWhole(bytes, size, count div 2, file)
    errno = EIO
    count div 2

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
    of Maker.Bytes:
      var save = initSave(path)
      save.add NEW.toOpenArray(0, 9)
      save.add NEW.toOpenArray(10, NEW.high)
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
    of Place.Linked:
      writeFile(folder / "other", old)
      createSymlink(folder / "other", folder / "path")
    of Place.Dangling: createSymlink(folder / "other", folder / "path")
    if place notin {Place.Free, Place.Dangling}: setFilePermissions(folder / "path", RIGHTS)


  iterator samples(): tuple[place: Place, length: int, maker: Maker] =
    ## Walk each place with each length of old file, and each kind of new one.
    for maker in Maker:
      for place in Place:
        for length in LENGTHS:
          if place in {Place.Free, Place.Dangling} and length > 0: continue
          yield (place, length, maker)


  proc strike(blow: Strike; call: int; maker: Maker; path: string): Option[OSErrorCode] =
    ## Save while that call is struck, and name each call.
    (BLOW, CALL_STRUCK, CALLS) = (blow, call, 0)
    NAMES.setLen 0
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
          path = folder / "path"
        for (place, length, maker) in samples():
          prepare(folder, place, length)
          let old = path.read
          check make(maker, path).isNone
          let new = path.read
          check new.isSome and new != old and folder.seconds.len == 0
          let files_before = filesOpen()

          for call in 1..CALLS_MOST:
            prepare(folder, place, length)
            let failure = strike(Strike.Refusal, call, maker, path)
            checkpoint $(place, length, maker, call, failure)
            check filesOpen() == files_before
            if old.isSome: check path.getFilePermissions == RIGHTS
            if failure.isNone:
              check path.read == new
              # Refusal of bytes is told each time; first `fsync` is that of second file.
              if call <= NAMES.len:
                check NAMES[call-1] notin ["fwrite", "fread", "fflush", "ftruncate"]
                check NAMES.find("fsync") != call - 1
            else:
              # Mixed file stands only where disk refused bytes that it holds, and new one with it.
              #   Link to nothing that system does not read gives other error: no file stands there.
              check failure == some(OSErrorCode(EIO)) or
                (place == Place.Dangling and failure == some(OSErrorCode(ENOENT)))
              if path.read == old: check folder.seconds.len == 0
              else: check old.isSome and folder.seconds == @[new.get]
            if path.read notin [old, new]: check place in {Place.Shared, Place.Linked}
            if place in {Place.Linked, Place.Dangling}: check path.symlinkExists
            if CALLS < call:
              check failure.isNone and call > CALLS_LEAST
              break
            check call < CALLS_MOST


  test "a link that leads nowhere the system can tell is refused before its first byte":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let folder = folder_whole / "in"
        prepare(folder, Place.Dangling, 0)
        (BLOW, CALL_STRUCK, CALLS) = (Strike.Refusal, 1, 0)  # First call reads link.
        let save = initSave(folder / "path")
        BLOW = Strike.None
        check NAMES[^1] != "fwrite" and save.failure == some(OSErrorCode(ENOENT))


  test "the disk has the new bytes before the old ones go, and the new name after":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let folder = folder_whole / "in"
        for (place, length, maker) in samples():
          prepare(folder, place, length)
          check strike(Strike.Refusal, 0, maker, folder / "path").isNone
          let
            settled = toSeq(0..NAMES.high).filterIt(NAMES[it] == "fsync")
            removed = toSeq(0..NAMES.high).filterIt(NAMES[it] in ["remove", "unlink"])
            renamed = NAMES.find("rename")
          checkpoint $(place, length, maker, NAMES)
          check settled.len == 2 and "fwrite" notin NAMES[settled[1]..^1]
          if place != Place.Shared:
            check settled[0] < renamed and renamed < settled[1]
          else:  # Second file goes once disk has each byte of old one, and it is there till then.
            check renamed < 0 and removed.len > 0 and settled[1] < removed[0]
            check "fwrite" in NAMES[settled[0]..settled[1]]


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
            if place == Place.Shared: check path.read in [old, new] or folder.seconds == @[new.get]
            else: check path.read in [old, new]
            if WEXITSTATUS(status) == 0:
              check path.read == new and folder.seconds.len == 0 and call > CALLS_LEAST
              break
            check call < CALLS_MOST
