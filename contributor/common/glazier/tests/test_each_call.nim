discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Hold saves where system refuses any call, where program dies, and where other person acts.
##   Linker leads each call through routine below, which counts it.
##     So each test runs same save again and again, and strikes one call later each time.
##       It ends once save makes fewer calls than that, so no call is left out.
##   Other person acts before each call in same way, and also where later one is refused or last.
##   Not covered: loss of power, where disk forgets bytes that system had taken.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest

when defined(linux):
  import std/[algorithm, importutils, options, os, oserrors, sequtils, strutils, times]
  from std/posix import chmod, close, dup2, EEXIST, EIO, EPERM, errno, EWOULDBLOCK, exitnow, fcntl,
    F_DUPFD, F_DUPFD_CLOEXEC, fork, mkfifo, Mode, O_CLOEXEC, O_NONBLOCK, Timespec, umask,
    waitpid, WEXITSTATUS, WIFEXITED

  import ../src/glazier/[films, pictures, saves]
  import ./suites/fixtures

  privateAccess(Save)  # Test asks save under way whether it was refused.


  type  #  Define what happens during save, and what stands at its path before.
    Strike {.pure.} = enum  ## Define what happens at call that is struck.
      None,
      Refusal,  ## Refuse that call, and take half of bytes where it writes.
      Nothing,  ## Refuse that call, and take none of its bytes.
      Outage,
        ## Refuse that call and each one after it, as disk that somebody pulls out.
        ##   Removal still works, as where second file stands on other disk.
      Kinds,  ## Refuse each call whose name is listed, from that call on.
      Death  ## End program before that call.

    Act {.pure.} = enum  ## Define what other person does in folder between two calls.
      None,
      Rob,  ## Remove second file.
      Swap,  ## Put file of theirs at name of second file.
      Take,  ## Remove what stands at path.
      Give,  ## Put private file of theirs at path.
      Lock,  ## Take right to write file at path.
      Narrow,  ## Make file at path private.
      Share,  ## Give file at path second name.
      Pipe,  ## Put pipe at path.
      Link  ## Put link at path, to file of theirs.

    Place {.pure.} = enum  ## Define what stands at path before save.
      Free,  ## Mark path that is free.
      Plain,  ## Mark file that rename replaces.
      Shared,  ## Mark file with second name, which copy goes over.
      Foreign,  ## Mark file of other owner, which copy goes over too; only root makes it.
      Linked,  ## Mark link to file, which rename replaces behind it.
      Dangling  ## Mark link that names nothing.

    Maker {.pure.} = enum  ## Define what is saved.
      Bytes, Picture, Film,
      Left,  ## Mark bytes whose save nobody finishes.
      Private  ## Mark bytes for their writer alone.

    Deed = tuple[act: Act, call: int]  ## Define what other person does before that call.

    Thing = tuple[name, kind, text: string, rights: int]
      ## Define what stands in folder at some name.

  const  #  Fix samples.
    PLACES_COPIED = {Place.Shared, Place.Foreign}  ## List places that copy goes over.
    RIGHTS = 0o666
      ## Give old file rights that system takes from each new one, unless they are given again.
    LENGTHS = [0, 5, 70_000, 200_000]
      ## Set lengths of old file: none, less than each new one, and more than one or each.
    LENGTH_NEW = 100_000  ## Set length of bytes saved, past one piece of copy.
    SIDE = 180  ## Set side of picture of noise, whose file is past one piece too.
    CALLS_MOST = 1000  ## Bound calls of one save, so test ends where save never does.
    THEIRS = "of other person"  ## Set bytes of each file that other person puts there.
    ACTS_QUESTION = 8  ## Bound calls from last question about path to rename, where act is lost.
    LEASE_LONGEST = 45_000  ## Set ms after which Linux takes file on lease back by itself.
    CALLS_LEAST = 8  ## Set floor for calls of one save, so test that counts none fails.
    DIED = 77  ## Name status of child that died at its call.
    PLACES_ACTED = [
      (Place.Free, Maker.Bytes),
      (Place.Plain, Maker.Bytes),
      (Place.Shared, Maker.Bytes),
      (Place.Free, Maker.Private),
      (Place.Plain, Maker.Private),
      (Place.Shared, Maker.Private)
    ]  ## List places where other person acts, each with what is saved there.

  var  #  Hold what routines of C below count and do; mutable, since C calls them.
    BLOW = Strike.None
    CALL_STRUCK = 0
    CALLS = 0
    ACTS: seq[Deed]  # Name what other person does, and call before which they do it.
    CLOCK = 0  # Count ms that save waited, none of which passes.
    CLOCK_LEASED = 0  # Name time until which other program has file on lease.
    NAMES: seq[string]  # Name calls of one save, in order; child that dies needs none.
    PATHS_SETTLED: seq[string]  # Name each file and folder that `fsync` was asked for.
    KINDS_STRUCK: seq[string]  # Name calls that are refused each time.
    IS_DEAF = false  # Say of each right that it is given, and give none, as disk without rights.
    IS_FOREIGN = false  # Say that each file belongs to somebody else, as disk of one owner does.
    RIGHTS_SECOND: seq[int]  # Read rights of second file at each call that gives it name or copies.

  var SECOND = ""  ## Name second file of save under way; mutable, for routine below.


  proc act(act: Act, folder: string) =
    ## Do that in folder, as other person.
    let (path, other) = (folder / "path", folder / "theirs")
    case act
    of Act.None: discard
    of Act.Rob, Act.Swap:
      var seconds = walkFiles(folder / "glazier_*.part").toSeq.filterIt(it.readFile != THEIRS)
      if seconds.len == 0 and act == Act.Swap: seconds.add folder / "glazier_1.part"
      for second in seconds:
        removeFile second
        if act == Act.Swap: second.writeFile THEIRS
    of Act.Take: removeFile path
    of Act.Give:
      other.writeFile THEIRS
      doAssert chmod(cstring(other), 0o600) == 0
      moveFile(other, path)
    of Act.Lock:
      if path.fileExists: doAssert chmod(cstring(path), 0o444) == 0
    of Act.Narrow:
      if path.fileExists: doAssert chmod(cstring(path), 0o600) == 0
    of Act.Share:
      if path.fileExists: createHardlink(path, folder / "shared")
    of Act.Pipe:
      removeFile path
      doAssert mkfifo(cstring(path), 0o600) == 0
    of Act.Link:
      other.writeFile THEIRS
      removeFile path
      createSymlink(other, path)


  proc isStruck(symbol: string): bool =
    ## Count one call, and tell whether system refuses it; child dies here instead.
    if BLOW == Strike.None: return false
    inc CALLS
    for deed in ACTS:
      if CALLS != deed.call: continue
      let blow = BLOW
      BLOW = Strike.None  # Calls of other person are no calls of save.
      act(deed.act, SECOND.parentDir)
      BLOW = blow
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
  {.passL: "-Wl,--wrap=unlink,--wrap=fdopen,--wrap=fcntl,--wrap=fstat,--wrap=getxattr".}
  {.passL: "-Wl,--wrap=remove,--wrap=fchmod,--wrap=stat,--wrap=lstat,--wrap=renameat2".}
  {.passL: "-Wl,--wrap=nanosleep".}
  {.passL: "-Wl,--wrap=listxattr,--wrap=open,--wrap=close,--wrap=readlink".}

  template lead(name: untyped, symbol: string, refused: untyped, R: typedesc) {.dirty.} =
    ## Count call of that name, which takes up to five words, and give refusal where it is struck.
    proc `name Whole`(a, b, c, d, e: uint): R {.cdecl, importc: "__real_" & symbol.}

    proc `name Led`(a, b, c, d, e: uint): R {.cdecl, exportc: "__wrap_" & symbol.} =
      if isStruck(symbol): refused else: `name Whole`(a, b, c, d, e)

  lead(open, "fopen", nil, pointer)
  lead(follow, "readlink", -1, int)
  lead(read, "fread", 0, csize_t)
  lead(seek, "fseeko", -1, cint)
  lead(tell, "ftello", -1, int)
  lead(cut, "ftruncate", -1, cint)
  lead(rename, "rename", -1, cint)
  lead(place, "renameat2", -1, cint)
  lead(unlink, "unlink", -1, cint)
  lead(remove, "remove", -1, cint)
  lead(stat, "stat", -1, cint)
  lead(lstat, "lstat", -1, cint)
  lead(attributes, "listxattr", -1, int)
  lead(label, "getxattr", -1, int)
  lead(join, "fdopen", nil, pointer)
  lead(flush, "fflush", -1, cint)

  proc createWhole(path: cstring, flags: cint, rights: Mode): cint {.
    cdecl, importc: "__real_open"
  .}
    ## Open file.


  proc createLed(path: cstring, flags: cint, rights: Mode): cint {.
    cdecl, exportc: "__wrap_open"
  .} =
    ## Open file, or say that other program has it on lease, where save asks with no wait.
    if isStruck("open"): return -1
    if BLOW != Strike.None: doAssert (flags and O_CLOEXEC) != 0, "Program started now gets file."
    if BLOW != Strike.None and CLOCK < CLOCK_LEASED and (flags and O_NONBLOCK) != 0:
      errno = EWOULDBLOCK
      return -1
    createWhole(path, flags, rights)

  proc doubleWhole(file, command, number: cint): cint {.cdecl, importc: "__real_fcntl".}
    ## Open file once more.


  proc doubleLed(file, command, number: cint): cint {.cdecl, exportc: "__wrap_fcntl".} =
    ## Open file once more, by command that keeps it from programs that this one starts.
    if isStruck("fcntl"): return -1
    if BLOW != Strike.None: doAssert command != F_DUPFD, "Program started now gets file."
    doubleWhole(file, command, number)

  proc chmodWhole(file: cint, rights: Mode): cint {.cdecl, importc: "__real_fchmod".}
    ## Give file rights.


  proc chmodLed(file: cint, rights: Mode): cint {.cdecl, exportc: "__wrap_fchmod".} =
    ## Give file rights, or only say so where disk has none.
    if isStruck("fchmod"): -1 elif IS_DEAF: 0 else: chmodWhole(file, rights)

  proc askWhole(file: cint, status: ptr Stat): cint {.cdecl, importc: "__real_fstat".}
    ## Ask what file is.


  proc askLed(file: cint, status: ptr Stat): cint {.cdecl, exportc: "__wrap_fstat".} =
    ## Ask what file is, or hear that it belongs to somebody else.
    if isStruck("fstat"): return -1
    result = askWhole(file, status)
    if IS_FOREIGN: status.st_uid = Uid(int(status.st_uid) + 1)


  proc sleepLed(time, rest: ptr Timespec): cint {.cdecl, exportc: "__wrap_nanosleep".} =
    ## Move clock of test on, and wait for nothing.
    CLOCK += int(time.tv_sec) * 1000 + int(time.tv_nsec) div 1_000_000
    0


  proc syncLed(file: cint): cint {.cdecl, exportc: "__wrap_fsync".} =
    ## Note whose bytes or names go to disk, and take that as done.
    ##   No test here cuts power, and disk would take most of their time.
    let blow = BLOW
    BLOW = Strike.None  # Questions below are those of test, and no calls of save.
    let
      path = expandSymlink("/proc/self/fd/" & $file)
      symbol = if path.dirExists: "fsync of folder" else: "fsync"
    BLOW = blow
    if isStruck(symbol): return -1
    if BLOW == Strike.Refusal: PATHS_SETTLED.add path
    0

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

  let  #  Hold what is saved.
    NEW = repeat('n', LENGTH_NEW)
    NOISE = Look.Noise.sample(SIDE, SIDE).bytes


  proc make(maker: Maker, path: string): Option[OSErrorCode] =
    ## Save one file of that kind at path.
    case maker
    of Maker.Bytes, Maker.Private:
      var save = initSave(path, is_private = maker == Maker.Private)
      save.add NEW.toOpenArray(0, 9)
      save.add NEW.toOpenArray(10, NEW.high)
      save.finish
    of Maker.Left:
      var save = initSave(path)
      save.add NEW
      none(OSErrorCode)
    of Maker.Picture: writePng(path, SIDE, SIDE, NOISE)
    of Maker.Film:
      var film = initFilm(path, SIDE, SIDE)
      for _ in 1..2: film.add(NOISE, initDuration(milliseconds = 80))
      film.finish


  proc prepare(folder: string, place: Place, length: int) =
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
    for maker in Maker.Bytes..Maker.Film:
      for place in Place:
        for length in LENGTHS:
          if place in {Place.Free, Place.Dangling} and length > 0: continue
          if place == Place.Foreign and (geteuid() != 0 or maker != Maker.Bytes): continue
          yield (place, length, maker)


  proc strike(
    blow: Strike, call: int, maker: Maker, path: string, acts: varargs[Deed]
  ): Option[OSErrorCode] =
    ## Save while that call is struck, and other person acts before other ones; name each call.
    (BLOW, CALL_STRUCK, CALLS) = (blow, call, 0)
    ACTS = @acts
    NAMES.setLen 0
    PATHS_SETTLED.setLen 0
    RIGHTS_SECOND.setLen 0
    SECOND = path.parentDir / "glazier_1.part"
    result = make(maker, path)
    BLOW = Strike.None
    ACTS.setLen 0


  proc saveBytes(path: string): Option[OSErrorCode] =
    ## Save bytes while each call goes its way.
    make(Maker.Bytes, path)


  proc read(path: string): Option[string] =
    ## Read file, or nothing where none stands.
    if path.fileExists: some(path.readFile) else: none(string)


  proc seconds(folder: string): seq[string] =
    ## Read each second file that stands in folder, but one of other person.
    walkDir(folder).toSeq.filterIt(it.path.endsWith(".part")).mapIt(it.path.readFile).filterIt(
      it != THEIRS)


  proc last(names: openArray[string], symbol: string): int =
    ## Find last call of that name, or -1.
    for index in countdown(names.high, 0):
      if names[index] == symbol: return index
    -1


  proc things(folder: string): seq[Thing] =
    ## List what stands in folder, by name.
    for (kind, path) in walkDir(folder):
      let
        is_special = kind == pcFile and path.getFileInfo.isSpecial
        text =
          if is_special: "" elif kind == pcFile: path.readFile else: path.expandSymlink
      result.add (path.extractFilename, if is_special: "pipe" else: $kind, text,
        if kind == pcFile: path.rightsWhole else: 0)
    result.sort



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

          # Refuse each call in turn, alone and with each one after it.
          for blow in [Strike.Refusal, Strike.Nothing, Strike.Outage]:
            if blow == Strike.Nothing and maker != Maker.Bytes: continue  # Copy is same for each.
            for call in 1..CALLS_MOST:
              prepare(folder, place, length)
              let failure = strike(blow, call, maker, path)
              checkpoint $(place, length, maker, blow, call, failure)
              check filesOpen() == files_before
              if old.isSome: check path.rightsWhole == RIGHTS
              if place in {Place.Linked, Place.Dangling}: check path.symlinkExists
              if place == Place.Shared: check other.read == path.read

              # Hold path to old bytes or new ones, by what save says.
              if failure.isNone: check path.read == new
              else:
                #   Link that system does not read gives other error, since it leads nowhere then.
                check failure == some(OSErrorCode(EIO)) or
                  (place in {Place.Linked, Place.Dangling} and failure == some(OSErrorCode(ELOOP)))
                # Mixed file stands only where disk took some byte of new one, and refused rest.
                #   New one then stands whole beside it.
                #   So it does where disk that is gone does not even cut old file back.
                #   Such disk does not tell either whose file second one is, so it stays then.
                #   And so it does where nothing stood at path, once system had its last byte.
                if old.isNone and path.read.isNone and "fsync" in NAMES[0..<min(call, CALLS)-1]:
                  check folder.seconds == @[new.get]
                elif path.read == old:
                  check folder.seconds.len <= int(blow == Strike.Outage)
                else:
                  check place in PLACES_COPIED and folder.seconds == @[new.get]
                  check old.get.len == 0 or blow == Strike.Outage or path.read.get[0] == new.get[0]
                  check path.read == new or path.read.get.len >= old.get.len  # Rest stays too.

              # Refusal of bytes is told each time, and so is that of file that keeps them.
              if call <= NAMES.len and blow == Strike.Refusal:
                let
                  name = NAMES[call-1]
                  closes = toSeq(0..NAMES.high).filterIt(NAMES[it] == "fclose")
                if name in ["fwrite", "fread", "fflush", "fsync", "ftruncate"]: check failure.isSome
                if name == "close" and NAMES[call-2] == "fsync": check failure.isSome
                if name in ["fsync of folder", "open"] and place in PLACES_COPIED:
                  let opens = toSeq(0..NAMES.high).filterIt(NAMES[it] == "open")
                  check failure.isSome or call - 1 == opens[1]  # Other folder takes second file.
                if name == "fstat" and NAMES[call-2] == "open": check failure.isSome
                if failure.isNone and name == "fclose":  # Two questions, or end of reading.
                  check call - 1 == closes[^1] or (old.isSome and call - 1 in closes[0..1])
              if CALLS < call:
                check failure.isNone and call > CALLS_LEAST
                break
              check call < CALLS_MOST


  test "a private file is for its writer alone wherever its save is refused or dies":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          path = folder / "path"
        var count_replaced = 0
        for (place, length, maker) in samples():
          if maker != Maker.Bytes: continue  # Places and lengths alone differ here.
          for blow in [Strike.Refusal, Strike.Nothing, Strike.Outage, Strike.Death]:
            for call in 1..CALLS_MOST:
              prepare(folder, place, length)
              let old = folder.things

              # Save in child where program dies, so this one lives on.
              var failure: Option[OSErrorCode]
              if blow == Strike.Death:
                let child = fork()
                doAssert child >= 0
                if child == 0: exitnow(if strike(blow, call, Maker.Private, path).isNone: 0 else: 1)
                var status: cint
                doAssert waitpid(child, status, 0) == child
                check WIFEXITED(status) and WEXITSTATUS(status) in [0, DIED]
                if WEXITSTATUS(status) == DIED: failure = some(OSErrorCode(DIED))
              else: failure = strike(blow, call, Maker.Private, path)
              checkpoint $(place, length, blow, call, failure)

              # Hold folder to what stood there, or to new file in place of name alone.
              let
                seconds = folder.things.filterIt(it.name.endsWith(".part"))
                rest = folder.things.filterIt(not it.name.endsWith(".part"))
                file: Thing = ("path", $pcFile, NEW, 0o600)
                new = (old.filterIt(it.name != "path") & file).sorted
              check rest == (if failure.isNone: new else: old) or rest == new
              check seconds.len <= int(failure.isSome)
              check seconds.allIt(it.rights == 0o600)
              if rest == new: check seconds.len == 0
              elif blow in [Strike.Refusal, Strike.Nothing] and path.fileExists:
                check seconds.len == 0  # Second file stays only where path holds no whole one.
              inc count_replaced, int(failure.isSome and rest == new)

              # Rights that nobody can read back are none.
              if blow == Strike.Refusal and call in 2..NAMES.len and
                  NAMES[call-2..call-1] == ["fchmod", "fstat"]:
                check failure.isSome

              # End once save makes fewer calls than that.
              if failure.isNone and (blow == Strike.Death or CALLS < call):
                check call > CALLS_LEAST
                break
              check call < CALLS_MOST
        check count_replaced > 0  # Folder that disk refuses has new name already.


  test "a private file is refused where the system gives it no rights of its own":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder:
        let path = folder / "path"
        for (is_deaf, is_foreign, error) in [
          (false, false, EIO), (true, false, EPERM), (false, true, EPERM)
        ]:
          for place in [Place.Free, Place.Plain]:
            prepare(folder, place, 5)
            let old = folder.things

            # Mask takes right to write from new file, so only call below gives it back.
            let mask = umask(0o277)
            (IS_DEAF, IS_FOREIGN) = (is_deaf, is_foreign)
            KINDS_STRUCK = if is_deaf or is_foreign: @[] else: @["fchmod"]
            let failure = strike(Strike.Kinds, 1, Maker.Private, path)
            (IS_DEAF, IS_FOREIGN) = (false, false)
            discard umask(mask)
            checkpoint $(place, is_deaf, is_foreign, failure)
            check failure == some(OSErrorCode(error))
            check folder.things == old


  test "several kinds of call that the system refuses together lose no whole file":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          path = folder / "path"
          kinds = [
            "fchmod", "fcntl", "fsync", "fsync of folder", "ftruncate", "fwrite", "lstat", "rename",
            "renameat2", "unlink"
          ]
        for place in [Place.Free, Place.Plain, Place.Shared]:
          prepare(folder, place, 5)
          let old = path.read
          for one in kinds:
            for two in kinds:
              prepare(folder, place, 5)
              KINDS_STRUCK = @[one, two]
              let failure = strike(Strike.Kinds, 0, Maker.Bytes, path)
              checkpoint $(place, one, two, failure)
              if failure.isNone: check path.read == some(NEW)
              else: check path.read == old or folder.seconds == @[NEW]


  test "what other people do during a save counts as done before it or after it":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          path = folder / "path"
        proc list(act: Act): seq[Thing] =
          ## List what stands in folder; new file is private where old one went during save.
          result = folder.things
          if act == Act.Take:
            for one in result.mitems: one.rights = 0

        # Compare act before each call with both orders of act and whole save.
        withoutRoot folder_whole:  # Root writes file that nobody may write.
          for (place, maker) in PLACES_ACTED:
            for act in Act:
              #   Take both orders, and act alone, as what refused save leaves.
              prepare(folder, place, 5)
              act(act, folder)
              let left = act.list
              let  #  Save after act; pipe is left out, since save into it waits for reader.
                failure_before =
                  if act == Act.Pipe: some(OSErrorCode(EEXIST)) else: make(maker, path)
                before = act.list
              prepare(folder, place, 5)
              check strike(Strike.Refusal, 0, maker, path).isNone
              let
                names = NAMES
                renamed = names.find("rename")
                asked = names[0..max(renamed, 0)].last("open")
              act(act, folder)
              let after = act.list

              # Act before each call in turn, and count what that loses.
              var count_lost = 0
              for call in 1 + int(act == Act.Pipe) .. names.len:
                prepare(folder, place, 5)
                let
                  failure = strike(Strike.Refusal, 0, maker, path, (act, call))
                  things = act.list
                  others = things.filterIt(not it.name.endsWith(".part") or it.text != NEW)
                  is_kept = things.len > others.len
                  is_early = call - 1 <= names.find("open")  # Refused before it takes bytes.
                  is_before = failure_before.isNone and things == before
                  is_serial =
                    if failure.isNone: is_before or things == after
                    else: others == left and (is_early or is_kept or path.fileExists)
                checkpoint $(place, maker, act, call, names[call-1], failure)
                #   Act counts for nothing between last question about path and rename.
                #     So does one on second file between question about its name, and rename or
                #         removal; new file is then lost, or their file is taken for it.
                if not is_serial and act in [Act.Rob, Act.Swap]:
                  check names[call-1] in ["rename", "renameat2", "unlink"]
                elif not is_serial:
                  #   Save renames there over what it asked about, and takes free path only free.
                  check place == Place.Plain or (place == Place.Shared and maker == Maker.Private)
                  check call - 1 in asked..renamed
                  check path.read == some(NEW)
                  inc count_lost
              check count_lost <= ACTS_QUESTION

            # Leave save that nobody finishes, while file of other person takes that name.
            prepare(folder, place, 5)
            discard strike(Strike.Refusal, 0, Maker.Left, path)
            for call in 1..NAMES.len:
              prepare(folder, place, 5)
              discard strike(Strike.Refusal, 0, Maker.Left, path, (Act.Swap, call))
              checkpoint $(place, call, NAMES[call-1])
              check NAMES[call-1] == "unlink" or read(folder / "glazier_1.part") == some(THEIRS)


  test "what they do while the second file is written once more counts too":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          path = folder / "path"
        for place in [Place.Free, Place.Plain, Place.Shared]:
          for first in [Act.Rob, Act.Swap]:
            #   Find ends of both waits for disk, where spare handle closes.
            prepare(folder, place, 5)
            check strike(Strike.Refusal, 0, Maker.Bytes, path).isNone
            let call = NAMES.find("fsync") + 2
            prepare(folder, place, 5)
            check strike(Strike.Refusal, 0, Maker.Bytes, path, (first, call)).isNone
            let
              ends = toSeq(1..NAMES.high).filterIt(NAMES[it-1] == "fsync" and NAMES[it] == "close")
              call_again = ends[1] + 1
            check path.read == some(NEW) and ends[0] + 1 == call

            #   Name goes twice, so save is refused, and file of theirs never counts as new one.
            for second in [Act.Rob, Act.Swap]:
              prepare(folder, place, 5)
              let old = path.read
              checkpoint $(place, first, second)
              check strike(Strike.Refusal, 0, Maker.Bytes, path, (first, call),
                (second, call_again)) == some(OSErrorCode(ENOENT))
              check path.read == old and folder.seconds.len == 0

            #   Path is taken in second wait, so what stands there stays.
            for second in [Act.Pipe, Act.Link]:
              prepare(folder, place, 5)
              checkpoint $(place, first, second)
              check strike(Strike.Refusal, 0, Maker.Bytes, path, (first, call),
                (second, call_again)).isSome
              if second == Act.Pipe: check path.getFileInfo.isSpecial
              else: check path.symlinkExists and path.read == some(THEIRS)

            #   Old file goes in second wait, so path is free by then.
            prepare(folder, place, 5)
            checkpoint $(place, first)
            check strike(Strike.Refusal, 0, Maker.Bytes, path, (first, call),
              (Act.Take, call_again)).isNone
            check path.read == some(NEW)


  test "no program that this one starts gets a file of a save, also where its input is closed":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          kept = fcntl(0, F_DUPFD_CLOEXEC, 0)
        doAssert kept > 0 and close(0) == 0  # Next file that opens gets that handle first.
        for place in [Place.Free, Place.Plain, Place.Shared]:
          prepare(folder, place, 5)
          check strike(Strike.Refusal, 0, Maker.Bytes, folder / "path").isNone
          check read(folder / "path") == some(NEW) and "fcntl" in NAMES
        doAssert dup2(kept, 0) == 0 and close(kept) == 0


  test "a file that takes the place of a pipe is refused, and never cut":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let folder = folder_whole / "in"
        prepare(folder, Place.Free, 0)
        act(Act.Pipe, folder)
        let failure = strike(Strike.Refusal, 0, Maker.Bytes, folder / "path", (Act.Give, 2))
        check failure == some(OSErrorCode(EEXIST))
        check read(folder / "path") == some(THEIRS) and folder.seconds.len == 0


  test "a file on lease is waited for, and refused where nobody gives it back":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let folder = folder_whole / "in"
        for (time, is_given) in {LEASE_LONGEST: true, high(int): false}:
          prepare(folder, Place.Plain, 5)
          (CLOCK, CLOCK_LEASED) = (0, time)
          let failure = strike(Strike.Refusal, 0, Maker.Bytes, folder / "path")
          CLOCK_LEASED = 0
          if is_given: check failure.isNone and read(folder / "path") == some(NEW)
          else:
            check failure == some(OSErrorCode(EWOULDBLOCK)) and CLOCK > LEASE_LONGEST
            check read(folder / "path") == some(repeat('o', 5)) and folder.seconds.len == 0


  test "a refusal or a death after what other people did leaves a whole file too":
    when not defined(linux): skip()  # Linker leads calls so on Linux here.
    else:
      withFolder folder_whole:
        let
          folder = folder_whole / "in"
          path = folder / "path"
        for (place, length) in {Place.Free: 0, Place.Plain: 5, Place.Shared: 5,
            Place.Shared: 200_000}:
          prepare(folder, place, length)
          let old = path.read
          check strike(Strike.Refusal, 0, Maker.Bytes, path).isNone
          let
            count = NAMES.len
            synced = NAMES.find("fsync")
            placed = ["fwrite", "ftruncate", "rename", "renameat2"].mapIt(NAMES.last(it)).max
            named = NAMES[0..placed].last("lstat")  # Name is asked for last time.

          # Refuse each call after act.
          for act in [Act.Rob, Act.Swap, Act.Take]:
            for call_acted in 1..count:
              #   Rename takes what stands at name by then, and copy needs second file to its end.
              if call_acted in named + 2 .. placed + 1 and
                  (act == Act.Swap or place == Place.Shared): continue
              for call in call_acted..CALLS_MOST:
                prepare(folder, place, length)
                let failure = strike(Strike.Refusal, call, Maker.Bytes, path, (act, call_acted))
                checkpoint $(place, length, act, call_acted, call, failure)
                if failure.isNone:
                  if act != Act.Take: check path.read == some(NEW)
                elif act != Act.Take:
                  check path.read in [old, some(NEW)] or folder.seconds == @[NEW]
                elif call_acted > synced + 1: check NEW in folder.seconds or path.read == some(NEW)
                #   Their file goes only just after question about name, or after making of file.
                let is_asked =
                  NAMES[max(0, call_acted-3)..call_acted-2].anyIt(it in ["lstat", "open"])
                if act == Act.Swap and not is_asked:
                  check read(folder / "glazier_1.part") == some(THEIRS)
                if CALLS < call: break

          # End program before each call after it.
          for call_acted in 1..count:
            for call in call_acted..CALLS_MOST:
              prepare(folder, place, length)
              let child = fork()
              doAssert child >= 0
              if child == 0:
                let failure = strike(Strike.Death, call, Maker.Bytes, path, (Act.Rob, call_acted))
                exitnow(if failure.isNone: 0 else: 1)
              var status: cint
              doAssert waitpid(child, status, 0) == child
              checkpoint $(place, length, call_acted, call)
              if place != Place.Shared or call_acted notin named + 2 .. placed + 1:
                check path.read in [old, some(NEW)] or folder.seconds == @[NEW]
              if WEXITSTATUS(status) != DIED: break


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
            renamed = max(NAMES.find("rename"), NAMES.find("renameat2"))
          checkpoint $(place, length, maker, NAMES)
          let  #  Copy asks disk for room before it, where new file is longer.
            has_room = place in PLACES_COPIED and length < getFileSize(folder / "path")
            count_settled = (if place notin PLACES_COPIED: 2 elif has_room: 4 else: 3)
          check settled.len == count_settled and "fwrite" notin NAMES[settled[^1]..^1]
          check NAMES[settled[0]+1] == "close"  # Some disks refuse bytes only there.
          if place notin PLACES_COPIED:
            check settled[^2] < renamed and renamed < settled[^1]
            check "lstat" in NAMES[settled[^2]..renamed]  # Name is asked for after wait for disk.
            check PATHS_SETTLED[^1] == folder
            # Rights are read once disk has bytes, and only file that rename takes gets them.
            if place != Place.Free and place != Place.Dangling:
              check NAMES.find("fchmod") in settled[0]..renamed
          else:  # Second file goes once disk has each byte of old one, and it is there till then.
            check renamed < 0 and removed.len > 0 and settled[^1] < removed[0]
            check "fwrite" in NAMES[settled[0]..settled[^1]]
            # Name of second file is on disk before old one is touched.
            check PATHS_SETTLED[1] == folder
            check PATHS_SETTLED[^1] == folder / "path"
            check "fchmod" notin NAMES
            # Name of second file is asked for between opening of old one and its first new byte.
            let copied = settled[1] + NAMES[settled[1]..^1].find("fwrite")
            check NAMES[settled[1]..copied].last("lstat") > NAMES[settled[1]..copied].last("open")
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
