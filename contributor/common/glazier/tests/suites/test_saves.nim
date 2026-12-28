## Hold saves to one promise: path keeps what stood there until new file stands there whole.
##   `test_each_call.nim` strikes each call to system; this suite holds places, rights and bytes.
##   Not covered: attributes and owners on macOS, and folder on network.

{.experimental: "strictFuncs".}

import std/[importutils, options, os, oserrors, random, sequtils, strutils, unittest]

import ../../src/glazier/saves {.all.}
import ./fixtures


const  #  Fix samples.
  SAMPLES = 200  ## Count random saves over random old files.
  BYTES_MOST = 200_000  ## Bound length of random files, past several pieces of copy.
  PARTS_MOST = 5  ## Bound parts that bytes are added in.
  TURNS_KEPT = 8  ## Count saves in row.
  BYTES_KEPT_MOST = 4096  ## Bound what they may leave in use, far below one piece.


proc save(path, bytes: string): Option[OSErrorCode] =
  ## Save bytes in one part.
  var save = initSave(path)
  save.add bytes
  save.finish


proc names(folder: string): seq[string] =
  ## List what stands in folder, in no order.
  toSeq(walkDir(folder, relative = true)).mapIt(it.path)


proc bytesRandom(): string =
  ## Draw file of any length, often of none.
  result = newString(if rand(4) == 0: 0 else: rand(BYTES_MOST))
  for one in result.mitems: one = char(rand(255))


privateAccess(Save)  # Suite asks save under way whether it was refused.
randomize(0)



suite "Saves":
  test "a file holds the bytes that were added, over any old one, and nothing else is left":
    withFolder folder:
      let (path, other) = (folder / "file", folder / "other")
      for _ in 1..SAMPLES:
        let bytes = bytesRandom()
        case rand(2)  # Path is free, or holds plain file, or one that copy goes over.
        of 0: removeFile path
        of 1:
          removeFile path
          path.writeFile bytesRandom()
        else:
          removeFile path
          path.writeFile bytesRandom()
          createHardlink(path, other)
        var
          save = initSave(path)
          at = 0
        for _ in 1..rand(PARTS_MOST):
          let past = rand(at..bytes.len)
          save.add bytes.toOpenArray(at, past - 1)
          at = past
        save.add bytes.toOpenArrayByte(at, bytes.high)
        check save.move.finish.isNone
        check path.readFile == bytes
        if other.fileExists:
          check other.readFile == bytes  # Both names still name one file.
          removeFile other
        check folder.names == @["file"]


  test "the old file stands until the end, and after a save that nobody finished":
    withFolder folder:
      let path = folder / "file"
      proc leave(is_dropped: bool) =
        ## Begin save, and finish it or leave it.
        var save = initSave(path)
        save.add "new"
        check path.readFile == "old"
        let seconds = folder.names.filterIt(it != "file")
        check seconds == @["glazier_1.part"]
        if not is_dropped: check save.finish.isNone
      path.writeFile "old"
      leave(is_dropped = true)
      check path.readFile == "old"
      check folder.names == @["file"]
      leave(is_dropped = false)
      check path.readFile == "new"
      check folder.names == @["file"]


  test "a name of any length is saved, in the folder that runs the program too":
    withFolder folder:
      for length in [1, 254, 255]:  # File systems take 255 bytes for name.
        let path = folder / repeat('a', length)
        for text in ["one", "two"]:
          check path.save(text).isNone
          check path.readFile == text
      let before = getCurrentDir()
      setCurrentDir folder
      defer: setCurrentDir before
      check "file".save("one").isNone
      check readFile("file") == "one"
      check folder.names.len == 4


  test "a second file never takes a name that something has, and leaves that as it is":
    withFolder folder:
      let path = folder / "file"
      writeFile(folder / "glazier_1.part", "of a person")
      createDir folder / "glazier_2.part"
      for text in ["one", "two"]:
        var save = initSave(path)
        save.add text
        check folder.names.filterIt(it == "glazier_3.part").len == 1
        check save.move.finish.isNone
        check path.readFile == text
      check readFile(folder / "glazier_1.part") == "of a person"
      check folder.names.len == 3


  test "a save goes where its path led at the start, though the program moves since":
    withFolder folder:
      let before = getCurrentDir()
      setCurrentDir folder
      defer: setCurrentDir before
      "file".writeFile "old"
      createDir "other"
      var (save, save_free) = (initSave("file"), initSave("free"))
      setCurrentDir "other"
      for one in [addr save, addr save_free]:
        one[].add "new"
        check one[].move.finish.isNone
      check readFile(folder / "file") == "new" and readFile(folder / "free") == "new"
      check folder.names.len == 3 and names(folder / "other").len == 0


  test "a save that was never begun, or that ended, stops the program and names the call":
    withFolder folder:
      proc refuse() =
        ## Add to save that has no file, before `initSave` and after `finish`.
        var save: Save
        for _ in 1..2:
          expectStop "begin it with `initSave`":
            save.add "a"
          expectStop "begin it with `initSave`":
            discard save.move.finish
          save = initSave(folder / "file")
          check save.move.finish.isNone
      refuse()
      expectStop "no zero byte":
        discard save(folder / "cut\0tail", "a")
      check folder.names == @["file"]


  test "a call that drops the outcome does not build":
    # Statement after call makes it one whose value nobody takes, rather than value of block.
    check compiles(block: (var save = initSave("file"); discard save.finish; echo 1))
    check not compiles(block: (var save = initSave("file"); save.finish; echo 1))



suite "Internal: Places":
  test "a plain file is replaced in one step, and one with a second name is written over":
    withFolder folder:
      let (path, other) = (folder / "file", folder / "other")
      for is_shared in [false, true]:
        path.writeFile "old"
        if is_shared: createHardlink(path, other)
        let id = path.getFileInfo.id
        check path.save("new").isNone
        check path.readFile == "new"
        check (path.getFileInfo.id == id) == is_shared  # Other file stands there after rename.


  test "a link stays a link, and the file that it names takes the bytes":
    withFolder folder:
      let (path, link, link_far) = (folder / "file", folder / "link", folder / "far")
      path.writeFile "old"
      createSymlink(path, link)
      if not link.symlinkExists: skip()  # Wine 9.0 says that it made link, and makes none.
      else:
        createSymlink(link, link_far)
        for text in ["longer than old", "new"]:
          let id = path.getFileInfo.id
          check link_far.save(text).isNone
          check path.readFile == text
          check path.getFileInfo.id != id or defined(windows)  # Copy goes through link there.
        check link.symlinkExists and link_far.symlinkExists
        check folder.names.len == 3


  test "a link to nothing stays a link, and the file that it names is made":
    when defined(windows): skip()  # Wine 9.0 makes no link, and Windows says not what one names.
    else:
      withFolder folder:
        let (path, link) = (folder / "file", folder / "link")
        createSymlink(path, link)
        for text in ["one", "two"]:
          check link.save(text).isNone
          check path.readFile == text
        check link.symlinkExists
        check folder.names.len == 2


  test "a link that climbs out of a linked folder leads where the system says":
    when defined(windows): skip()  # Wine 9.0 makes no link.
    else:
      withFolder folder:
        createDir folder / "deep" / "one"
        createSymlink(folder / "deep" / "one", folder / "short")
        createSymlink("../file", folder / "deep" / "one" / "link")
        for path in [folder & "/short/link", folder & "/short/../other"]:
          var save = initSave(path)
          save.add "new"
          check fileExists(folder / "deep" / "glazier_1.part")  # File goes there, so it does too.
          check save.move.finish.isNone
          check path.readFile == "new"
        check names(folder / "deep").len == 3 and fileExists(folder / "deep" / "file")
        check names(folder / "deep" / "one") == @["link"]
        check folder.names.len == 2


  test "a link that leads to itself is refused":
    when not defined(linux): skip()  # Number of error is that of Linux here.
    else:
      withFolder folder:
        createSymlink(folder / "b", folder / "a")
        createSymlink(folder / "a", folder / "b")
        check save(folder / "a", "new") == some(OSErrorCode(ELOOP))
        check folder.names.len == 2


  test "a file keeps its rights, and its new bytes have them from the start":
    when defined(windows): skip()  # Rights there are lists, which `ReplaceFileW` keeps.
    else:
      withFolder folder:
        let path = folder / "file"
        const mine = {fpUserRead, fpUserWrite}
        for rights in [
          mine, mine + {fpUserExec}, mine + {fpGroupRead, fpOthersRead},
          mine + {fpGroupRead, fpGroupWrite, fpOthersRead, fpOthersWrite},
            # System takes last ones from each new file, unless they are given again.
        ]:
          path.writeFile "old"
          path.setFilePermissions rights
          var save = initSave(path)
          check folder.names.len == 2
          for name in folder.names: check getFilePermissions(folder / name) == rights
          save.add "new"
          check save.move.finish.isNone
          check path.getFilePermissions == rights
          check path.readFile == "new"


  test "a file keeps its attributes":
    when not defined(linux): skip()  # Calls that set them are those of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        path.writeFile "old"
        if setxattr(cstring(path), "user.note", "kept", 4, 0) != 0: skip()
        else:
          check path.save("new").isNone
          check path.readFile == "new"
          var note: array[4, char]
          check getxattr(cstring(path), "user.note", addr note[0], 4) == 4 and note == "kept"


  test "a file keeps its owner, and its group":
    when not defined(linux): skip()  # Calls that set them are those of Linux here.
    else:
      if geteuid() != 0: skip()  # Only root gives file away.
      else:
        withFolder folder:
          let path = folder / "file"
          for (owner, group) in [(int(OWNER_OTHER), 0), (0, int(OWNER_OTHER))]:
            removeFile path
            path.writeFile "old"
            doAssert chown(cstring(path), Uid(owner), Gid(group)) == 0
            check path.save("new").isNone
            check path.readFile == "new"
            var status: Stat
            check stat(cstring(path), status) == 0
            check (int(status.st_uid), int(status.st_gid)) == (owner, group)


  test "a file that nobody may write is refused, though its folder would take a new one":
    withFolder folder:
      let path = folder / "file"
      path.writeFile "old"
      path.setFilePermissions {fpUserRead}
      withoutRoot folder:
        var file: File
        if file.open(path, fmReadWriteExisting):  # Wine that root runs passes over rights.
          file.close
          skip()
        else:
          check initSave(path).failure.isSome  # It is refused before its first byte.
          check path.save("new").isSome
          check path.readFile == "old"
          check folder.names == @["file"]
      path.setFilePermissions {fpUserRead, fpUserWrite}


  test "a file is saved in a folder that takes no new one":
    when defined(windows): skip()  # Folder there has no such right.
    else:
      withFolder folder:
        let path = folder / "file"
        path.writeFile "old"
        path.setFilePermissions {fpUserRead, fpUserWrite, fpOthersRead, fpOthersWrite}
        withoutRoot folder:
          folder.setFilePermissions {fpUserRead, fpUserExec, fpOthersRead, fpOthersExec}
          for text in ["longer than old", "new"]:
            check path.save(text).isNone
            check path.readFile == text
          check initSave(folder / "free").failure.isSome  # It is refused before its first byte.
          folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}
        check folder.names == @["file"]


  test "a path that cannot be written is named, and nothing is made":
    when not defined(linux): skip()  # Numbers of errors are those of Linux here.
    else:
      withFolder folder:
        for (path, error) in {
          folder / "none" / "file": ENOENT, folder / "none/": ENOENT, "": ENOENT,
          folder: EISDIR, folder / repeat('a', 256): ENAMETOOLONG
        }:
          check initSave(path).failure == some(OSErrorCode(error))  # Told before first byte.
          check path.save("new") == some(OSErrorCode(error))
        check folder.names.len == 0

        # Film goes back at its end, also where its file could not be opened.
        var save = initSave(folder / "none" / "file")
        save.goBack 0
        check save.move.finish == some(OSErrorCode(ENOENT))


  test "a pipe that takes the path during a save stays, and the save is refused":
    when not defined(linux): skip()  # Pipe that stands as file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        var save = initSave(path)
        save.add "new"
        withPipe path:
          check save.move.finish.isSome
          check path.getFileInfo.isSpecial
        check folder.names == @["file"]


  test "a device takes the bytes itself, and its refusal is named":
    when not defined(linux): skip()  # Devices are those of Linux here.
    else:
      withFolder folder:
        check save("/dev/null", "new").isNone
        check save("/dev/full", "new") == some(OSErrorCode(ENOSPC))
        check save("/dev/full", repeat('n', 100_000)) == some(OSErrorCode(ENOSPC))
        let path = folder / "pipe"
        withPipe path:
          check path.save("new").isNone
        check path.getFileInfo.isSpecial
        check folder.names == @["pipe"]



suite "Internal: Refusal":
  test "a disk that refuses at any byte leaves the old file, in each place":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let (path, other) = (folder / "file", folder / "other")
        for is_shared in [false, true]:
          for cut in [0, 1, 2, 3, 4, 4095, 4096, 65_536, 99_999]:
            path.writeFile "old"
            if is_shared: createHardlink(path, other)
            bounded(cut, is_lifted = false):
              check path.save(repeat('n', 100_000)) == some(OSErrorCode(EFBIG))
            check path.readFile == "old"
            if is_shared: removeFile other
            check folder.names == @["file"]


  test "a save gives back what it took, whether it ends whole, refused or unfinished":
    when not defined(linux): skip()  # Count of bytes in use is that of glibc.
    else:
      withFolder folder:
        proc leave(path: string) =
          ## Begin save, and never finish it.
          var save = initSave(path)
          save.add "new"
        for path in [folder / "file", "/dev/full", folder / "none" / "file"]:
          for is_left in [false, true]:
            template turn() =
              if is_left: path.leave else: discard path.save("new")
            turn()
            let
              (bytes_before, files_before) = (bytesInUse(), filesOpen())
              texts_before = getOccupiedMem()  # Paths stand in memory of Nim itself.
            for _ in 1..TURNS_KEPT: turn()
            check getOccupiedMem() == texts_before
            check bytesInUse() - bytes_before < BYTES_KEPT_MOST
            check filesOpen() == files_before
