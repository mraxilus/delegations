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


proc rights(path: string): int =
  ## Read rights of file at path.
  var stat: Stat
  doAssert stat(cstring(path), stat) == 0
  int(stat.st_mode) and 0o7777



suite "Internal: Saves":
  let directory = getTempDir() / ("rictadni_suite_saves_" & $getCurrentProcessId())
  removeDir(directory)
  createDir(directory)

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
      writeFile(path, "old")
      check chmod(cstring(path), Mode(mode)) == 0
      check path.problem("new") == "" and readFile(path) == "new"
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


  test "turn on file is held until program ends, by whichever path, and other file waits not":
    # Second question of one program opens folder again, so system treats it as other run.
    let (first, second) = (directory / "first", directory / "second")
    createDir(first)
    createDir(second)
    createSymlink("first", directory / "link")
    createSymlink(".." / "first" / "file", second / "file")
    waitTurn(first / "file", ms_most = 0)
    for path in [first / "file", directory / "link" / "file", second / "file"]:
      checkpoint path
      expect OSError: waitTurn(path, ms_most = 0)  # each leads to file whose turn is held
    waitTurn(second / "other", ms_most = 0)  # folder of its own
    check (first / "file").problem("new") == ""  # holder of turn saves
    removeFile(directory / "link")
    for folder in [first, second]: removeDir(folder)
    check names().len == 0


  test "save takes name with no folder, which stands in folder that program runs in":
    let before = getCurrentDir()
    setCurrentDir(directory)
    defer: setCurrentDir(before)
    check "bare".problem("new") == ""
    check readFile("bare") == "new" and names() == @["bare"]
    removeFile("bare")

  removeDir(directory)
