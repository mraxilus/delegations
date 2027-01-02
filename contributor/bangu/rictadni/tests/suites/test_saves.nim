## Hold that save leaves file whole or what stood there, and that refused output is told.
##   System refuses bytes past bound on size of file, as full disk does, and needs no disk for it.
##   Bound is that of whole process, so each body under it writes nothing but save.
##   CLL covers no file, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   Not held: refusal of `fsync` or of `fclose` alone, as disk over network can give.
##     Nor is loss of power, nor system that is not POSIX.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, posix, sequtils, strutils, unittest]

import ../../app/saves


let  #  Name bound on size of file, and signal that system sends past it.
  RLIMIT_FSIZE {.importc, header: "<sys/resource.h>".}: cint
  SIGXFSZ {.importc, header: "<signal.h>".}: cint

const  #  Fix texts around what C library holds back, and rights that old file can have.
  LENGTHS = [0, 1, 511, 512, 4_095, 4_096, 4_097, 100_000]
    ## Count bytes of texts tried: none, one, and each side of 512 and of 4,096 bytes.
  RIGHTS = [0o600, 0o640, 0o644, 0o664, 0o400]  ## Hold rights of old file tried.
  ID_OTHER = Uid(65_534)  ## Hold user that is not root; no name is needed.
  GROUP_OTHER = Gid(1_234)  ## Hold group that no user here is in.
  COUNT_LINKS_MOST = 42  ## Count links of longest chain, past 40 that Linux follows.
  LENGTH_NAME_REFUSED = 256  ## Count letters of name, one past what file systems take.


template bounded(bytes: int, body: untyped) =
  ## Run body while system refuses each byte of file past so many.
  block:
    var before: RLimit
    doAssert getrlimit(RLIMIT_FSIZE, before) == 0
    var during = before
    during.rlim_cur = bytes
    signal(SIGXFSZ, SIG_IGN)
    doAssert setrlimit(RLIMIT_FSIZE, during) == 0
    try: body
    finally: doAssert setrlimit(RLIMIT_FSIZE, before) == 0


proc problem(path, text: string, is_private = false): string =
  ## Save text, and give first line of error, or nothing where save held.
  try: saveFile(path, text, is_private)
  except OSError as error: result = error.msg.splitLines[0]


template inside(folder: string, body: untyped) =
  ## Run body in folder, as user that is not root.
  ##   Suite of other user than root runs body as that user.
  block:
    let
      before = getCurrentDir()
      is_root = geteuid() == 0
    setCurrentDir(folder)
    if is_root: doAssert seteuid(ID_OTHER) == 0
    try: body
    finally:
      if is_root: doAssert seteuid(Uid(0)) == 0
      setCurrentDir(before)


proc rights(path: string): int =
  ## Read rights of file at path.
  var stat: Stat
  doAssert stat(cstring(path), stat) == 0
  int(stat.st_mode) and 0o7777



suite "Internal: Saves":
  let directory = getTempDir() / ("rictadni_suite_saves_" & $getCurrentProcessId())
  removeDir(directory)
  createDir(directory)

  let directory_open = "/tmp" / directory.extractFilename & "_open"
    # `koch` gives suite folder that root alone may pass, and some tests act as other user.
  removeDir(directory_open)
  createDir(directory_open)

  template names(): seq[string] = walkDir(directory, relative = true).toSeq.mapIt(it.path)
    ## Name each file that stands in folder.


  test "save that system refuses leaves old file whole, or path free, and nothing beside":
    var (count_refused, count_whole) = (0, 0)
    for length in LENGTHS:
      for length_bound in LENGTHS:
        for old in ["", "old"]:
          let
            path = directory / "bounded"
            text = repeat('n', length)
          if old.len > 0: writeFile(path, old)
          var said = ""
          bounded(length_bound): said = path.problem(text)
          checkpoint "length " & $length & ", bound " & $length_bound & ", old `" & old & "`"
          if length <= length_bound:
            check said == "" and readFile(path) == text  # system had room, so file is whole
            count_whole.inc
          else:
            check said == "File too large"  # words of system for what it refused
            check (if old.len > 0: readFile(path) == old else: not path.fileExists)  # as before
            count_refused.inc
          removeFile(path)
          check names().len == 0  # second file is gone either way
    check (count_refused, count_whole) == (56, 72)  # each pair of lengths, with old file and none


  test "save keeps rights of old file, and new one gets those that person gives new files":
    let path = directory / "rights"
    for mode in RIGHTS:
      # File that its owner may not write is refused; root may write each one.
      let is_refused = (mode and 0o200) == 0 and geteuid() != 0
      checkpoint mode.toOct(3)
      writeFile(path, "old")
      check chmod(cstring(path), Mode(mode)) == 0
      check path.problem("new") == (if is_refused: "Permission denied" else: "")
      check readFile(path) == (if is_refused: "old" else: "new")
      check path.rights == mode
      removeFile(path)
    let mask = umask(Mode(0o022))
    for (masked, expected) in [(0o022, 0o644), (0o077, 0o600), (0o002, 0o664)]:
      discard umask(Mode(masked))
      check path.problem("new") == ""
      check path.rights == expected
      removeFile(path)
      check path.problem("new", is_private = true) == ""
      check path.rights == 0o600  # writer alone, whatever mask gives
      check chmod(cstring(path), Mode(0o644)) == 0
      check path.problem("newer", is_private = true) == ""
      check path.rights == 0o600  # old file that others may read lends no right
      removeFile(path)
    discard umask(mask)
    check names().len == 0


  test "save keeps owner and group of old file, and refuses file that writer may not write":
    # Found in review of #2178, 2026-12-31: file of other group gave rights of that group to group
    #   of writer. Only root can give file to other group, so other user skips.
    if geteuid() != 0: skip()
    else:
      let folder = directory_open / "shared"
      createDir(folder)
      check chmod(cstring(folder), Mode(0o777)) == 0  # other user writes there too
      let path = folder / "group"

      proc owned(path: string): (Uid, Gid, int) =
        ## Read owner, group and rights of file at path.
        var stat: Stat
        doAssert stat(cstring(path), stat) == 0
        (stat.st_uid, stat.st_gid, int(stat.st_mode) and 0o7777)

      writeFile(path, "old")
      check chown(cstring(path), ID_OTHER, GROUP_OTHER) == 0
      check chmod(cstring(path), Mode(0o660)) == 0
      check path.problem("new") == "" and readFile(path) == "new"
      check path.owned == (ID_OTHER, GROUP_OTHER, 0o660)  # root gives file back

      # Save as user who may write folder, and file of root only where its rights say so.
      check chown(cstring(path), Uid(0), GROUP_OTHER) == 0
      for (mode, expected) in [(0o660, "Permission denied"), (0o666, "")]:
        check chmod(cstring(path), Mode(mode)) == 0
        var said: string
        inside(folder): said = path.extractFilename.problem("newer")
        check said == expected and readFile(path) == (if said == "": "newer" else: "new")
        check path.owned == (Uid(0), GROUP_OTHER, mode)  # nobody gains right, and nobody loses one
      check folder.walkDir.toSeq.len == 1  # nothing beside it
      removeDir(folder)


  test "save keeps each other name of file, and private one leaves it with its old text":
    let (path, other) = (directory / "one", directory / "other")
    writeFile(path, "old")
    createHardlink(path, other)
    check path.problem("new") == "" and readFile(other) == "new"
    check path.problem("private", is_private = true) == ""
    check readFile(path) == "private" and readFile(other) == "new"
    removeFile(path)
    removeFile(other)
    check names().len == 0


  test "save goes through link to file that it names, and private one takes place of link":
    let (path, named) = (directory / "link", directory / "folder" / "named")
    createDir(named.parentDir)
    writeFile(named, "old")
    createSymlink("folder" / "named", path)  # relative, so it is read from folder of link
    check path.problem("new") == ""
    check path.symlinkExists and readFile(named) == "new"  # link stands, and its file is saved
    check path.problem("private", is_private = true) == ""
    check not path.symlinkExists and readFile(path) == "private"
    check readFile(named) == "new"  # file that link named is left alone
    check named.parentDir.walkDir.toSeq.len == 1  # nothing beside it
    removeFile(path)
    removeDir(named.parentDir)
    check names().len == 0


  test "save goes through link that leads nowhere yet, and refuses links that lead in circle":
    let folder = directory / "folder"
    createDir(folder)
    createSymlink("folder" / "second", directory / "first")
    createSymlink("named", folder / "second")  # each is read from its own folder
    check (directory / "first").problem("new") == ""
    check readFile(folder / "named") == "new"  # made where links lead
    check (directory / "first").symlinkExists and (folder / "second").symlinkExists
    createSymlink("circle", directory / "circle")
    check (directory / "circle").problem("new") == "Too many levels of symbolic links"
    check (directory / "circle").symlinkExists
    check (directory / "circle").problem("new", is_private = true) == ""  # link never followed
    check readFile(directory / "circle") == "new"
    check names().len == 3 and folder.walkDir.toSeq.len == 2
    removeFile(directory / "circle")
    removeFile(directory / "first")
    removeDir(folder)


  test "save follows as many links as system does":
    var led = "end"
    for count in 1..COUNT_LINKS_MOST:
      createSymlink(led, directory / ("link" & $count))
      led = "link" & $count
    for count in 1..COUNT_LINKS_MOST:
      writeFile(directory / "end", "old")
      let
        path = directory / ("link" & $count)
        is_led = path.fileExists  # System follows links to file, or refuses.
      checkpoint $count & " links"
      check path.problem("new") == (if is_led: "" else: "Too many levels of symbolic links")
      check readFile(directory / "end") == (if is_led: "new" else: "old")
      check path.symlinkExists
    for name in names(): removeFile(directory / name)


  test "save that system refuses only at its last step leaves nothing beside":
    # Second file has short name, so rename alone meets name that is too long.
    let path = directory / repeat('n', LENGTH_NAME_REFUSED)
    for is_private in [false, true]:
      check path.problem("new", is_private) == "File name too long"
      check names().len == 0


  test "save refuses pipe, folder and path in no folder, and leaves each as it was":
    let (pipe, folder) = (directory / "pipe", directory / "folder")
    check mkfifo(cstring(pipe), Mode(0o600)) == 0
    createDir(folder)
    for is_private in [false, true]:
      check pipe.problem("new", is_private) == "Not a plain file"
      check folder.problem("new", is_private) == "Not a plain file"
      check (directory / "none" / "file").problem("new", is_private) == "No such file or directory"
    check pipe.getFileInfo.isSpecial and folder.dirExists
    check names().len == 2  # pipe and folder alone
    removeFile(pipe)
    removeDir(folder)

    # Link leads save to device, which would take text and keep none, or to folder.
    let link = directory / "link"
    for named in ["/dev/null", directory]:
      createSymlink(named, link)
      for is_private in [false, true]:
        check link.problem("new", is_private) == "Not a plain file"
      check link.symlinkExists  # private save takes place of link to plain file alone
      removeFile(link)
    check names().len == 0


  test "save writes where system leads path, past link and `..` behind it":
    # Text alone names `folder/three`, which stands nowhere, and system `folder/one/three`.
    let
      (link, one) = (directory / "link", directory / "one")
      led = link & "/../three/file"
    createDir(one / "two")
    createDir(one / "three")
    createSymlink(one / "two", link)
    for is_private in [false, true]:
      for text in ["new", "newer"]:  # path that is free, then file that stands there
        check led.problem(text, is_private) == ""
        check readFile(one / "three" / "file") == text
      removeFile(one / "three" / "file")
    check names().len == 2 and one.walkDir.toSeq.len == 2
    removeFile(link)
    removeDir(one)


  test "turn on file is held until its end, by whichever path, and other file waits not":
    # Second question of one program opens folder again, so system treats it as other run.
    let (first, second) = (directory / "first", directory / "second")
    createDir(first)
    createDir(second)
    createSymlink("first", directory / "link")
    createSymlink(".." / "first" / "file", second / "file")
    let paths = [first / "file", directory / "link" / "file", second / "file"]
    for held in paths:
      let turn = waitTurn(held, ms_most = 0)
      for path in paths:
        checkpoint held & ", then " & path
        expect OSError: discard waitTurn(path, ms_most = 0)  # each leads to file that is held
      waitTurn(second / "other", ms_most = 0).endTurn  # folder of its own
      check held.problem("new") == ""  # holder of turn saves
      turn.endTurn
    waitTurn(first / "file", ms_most = 0).endTurn  # nobody holds it now
    removeFile(directory / "link")
    for folder in [first, second]: removeDir(folder)
    check names().len == 0


  test "folder that nobody may read gives no turn, and save there holds":
    # Root reads each folder, so root takes part of other user here.
    let folder = directory_open / "closed"
    createDir(folder)
    if geteuid() == 0: check chown(cstring(folder), ID_OTHER, GROUP_OTHER) == 0
    check chmod(cstring(folder), Mode(0o300)) == 0
    var said: string
    inside(folder):
      try:
        for _ in 1..2: discard waitTurn("file", ms_most = 0)  # neither holds other up
        said = "file".problem("new")
      except OSError as error: said = error.msg
    check said == ""
    check chmod(cstring(folder), Mode(0o700)) == 0
    check readFile(folder / "file") == "new"
    removeDir(folder)


  test "save under folder that writer may not pass is refused, and leaves old file":
    # Shared save resolves whole path first, so name with no folder is refused there too.
    if geteuid() != 0: skip()  # Other user cannot stand in folder that it may not pass.
    else:
      let
        above = directory_open / "above"
        folder = above / "folder"
      createDir(folder)
      check chown(cstring(folder), ID_OTHER, GROUP_OTHER) == 0
      writeFile(folder / "file", "old")
      check chown(cstring(folder / "file"), ID_OTHER, GROUP_OTHER) == 0
      for (mode, expected) in [(0o700, "Permission denied"), (0o711, "")]:
        check chmod(cstring(above), Mode(mode)) == 0
        var said: string
        inside(folder): said = "file".problem("new")
        check said == expected and readFile(folder / "file") == (if said == "": "new" else: "old")
        check folder.walkDir.toSeq.len == 1  # nothing beside it
      removeDir(above)


  test "save takes name with no folder, which stands in folder that program runs in":
    let before = getCurrentDir()
    setCurrentDir(directory)
    defer: setCurrentDir(before)
    check "bare".problem("new") == ""
    check readFile("bare") == "new" and names() == @["bare"]
    removeFile("bare")

  removeDir(directory)
  removeDir(directory_open)
