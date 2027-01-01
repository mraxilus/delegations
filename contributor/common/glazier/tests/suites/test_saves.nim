## Hold saves to one promise: path keeps what stood there until new file stands there whole.
##   `test_each_call.nim` strikes each call to system; this suite holds places, rights and bytes.
##   Not covered: attributes and owners on macOS, and folder on network.

{.experimental: "strictFuncs".}

import std/[importutils, options, os, oserrors, random, sequtils, strformat, strutils, unittest]

import ../../src/glazier/saves {.all.}
import ./fixtures

when defined(linux):
  from std/posix import alarm, chmod, close, dup2, EACCES, EEXIST, EMFILE, EPERM, exitnow,
    fcntl, FD_CLOEXEC, F_DUPFD, F_GETFD, fork, F_UNLCK, F_WRLCK, getrlimit, lchown, lstat, mkfifo,
    Mode, Nlink, O_NONBLOCK, open, O_RDONLY, O_RDWR, pipe, read, RLimit, RLIMIT_NOFILE, seteuid,
    setrlimit, SIG_IGN, signal, S_ISREG, umask, usleep, waitpid, WEXITSTATUS, WIFEXITED, write


  let  #  Name what standard library leaves out.
    F_GETLEASE {.importc, header: "<fcntl.h>".}: cint
    F_SETLEASE {.importc, header: "<fcntl.h>".}: cint
    SIGIO {.importc, header: "<signal.h>".}: cint

const  #  Fix samples.
  SAMPLES = 200  ## Count random saves over random old files.
  BYTES_MOST = 200_000  ## Bound length of random files, past several pieces of copy.
  PARTS_MOST = 5  ## Bound parts that bytes are added in.
  TURNS_KEPT = 8  ## Count saves in row.
  SECONDS_WAITED = 20  ## Bound wait for pipe, past which system ends program that hangs.
  FILES_KEPT = 100  ## Set handle past those that suite opens, for output of program meanwhile.
  FILES_ASKED = 1024  ## Bound handles that are looked through, past any that suite opens.
  BYTES_KEPT_MOST = 4096  ## Bound what they may leave in use, far below one piece.


proc save(path, bytes: string): Option[OSErrorCode] =
  ## Save bytes in one part.
  var save = initSave(path)
  save.add bytes
  save.finish


proc names(folder: string): seq[string] =
  ## List what stands in folder, in no order.
  walkDir(folder, relative = true).toSeq.mapIt(it.path)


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
        let is_private = rand(3) == 0
        var
          save = initSave(path, is_private)
          at = 0
        for _ in 1..rand(PARTS_MOST):
          let past = rand(at..bytes.len)
          save.add bytes.toOpenArray(at, past - 1)
          at = past
        save.add bytes.toOpenArrayByte(at, bytes.high)
        check save.move.finish.isNone
        check path.readFile == bytes
        if other.fileExists:
          if not is_private: check other.readFile == bytes  # Both names still name one file.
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


  test "a path that has the name of a second file is saved too":
    withFolder folder:
      for has_list in [false, true]:
        when defined(linux):
          if has_list and not folder.isGivenList: break
        for name in ["glazier_1.part", "Glazier_1.Part"]:
          let path = folder / name
          var save = initSave(path)
          save.add "new"
          check not path.fileExists  # Path holds nothing until end.
          check save.move.finish.isNone
          check path.fileExists and path.readFile == "new"
          check folder.names == @[name]
          removeFile path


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

      # Drive with no separator after it names folder that program runs in on that drive.
      when defined(windows):
        setCurrentDir folder
        var save_drive = initSave(folder[0] & ":file")
        setCurrentDir "other"
        save_drive.add "newer"
        check save_drive.move.finish.isNone
        check readFile(folder / "file") == "newer" and names(folder / "other").len == 0


  test "a save from a folder that is gone is refused, and leaves nothing elsewhere":
    when defined(windows): skip()  # Windows removes no folder that program runs in.
    else:
      withFolder folder:
        let before = getCurrentDir()
        createDir folder / "gone"
        setCurrentDir folder / "gone"
        defer: setCurrentDir before
        removeDir folder / "gone"
        let save = initSave("file")
        check save.failure.isSome and save.path_second.len == 0

        # Folder above is there still, so save goes to it, and through link that stands there.
        writeFile(folder / "named", "old")
        createSymlink("named", folder / "link")
        check save("../link", "new").isNone
        check readFile(folder / "named") == "new" and (folder / "link").symlinkExists
        var private = initSave("../link", is_private = true)
        private.add "newer"
        check private.move.finish.isNone
        check readFile(folder / "named") == "new" and not (folder / "link").symlinkExists
        check readFile(folder / "link") == "newer"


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


  test "a file keeps its rights, and its second file is that of its writer alone":
    when not defined(linux): skip()  # Rights are numbers of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        withoutRoot folder:  # Write by others than root takes bits of owner away.
          for rights in [0o600, 0o644, 0o666, 0o700, 0o1644, 0o6755]:
            path.writeFile "old"
            doAssert chmod(cstring(path), Mode(rights)) == 0
            let id = path.getFileInfo.id
            var save = initSave(path)
            check save.path_second.rightsWhole == 0o600
            save.add "new"
            check save.move.finish.isNone
            check path.rightsWhole == rights
            check path.readFile == "new"
            check path.getFileInfo.id != id  # Rename replaced it, since second one has rights now.
            removeFile path

          # New file has rights that system gives each new one.
          writeFile(folder / "plain", "")
          check path.save("new").isNone
          check path.rightsWhole == rightsWhole(folder / "plain")


  test "a file that its writer may not read is saved, and so is one whose owner may not write":
    when not defined(linux): skip()  # Rights are numbers of Linux here.
    else:
      if geteuid() != 0: skip()  # Only root gives file away.
      else:
        withFolder folder:
          let path = folder / "file"
          for (owner, rights) in [(int(OWNER_OTHER), 0o200), (1234, 0o460), (1234, 0o620)]:
            withoutRoot folder:
              path.writeFile "old"
              doAssert chmod(cstring(path), Mode(rights)) == 0
              doAssert seteuid(0) == 0
              doAssert chown(cstring(path), Uid(owner), 0) == 0
              doAssert seteuid(OWNER_OTHER) == 0
              check path.save("new").isNone
              doAssert seteuid(0) == 0
              check path.readFile == "new" and path.rightsWhole == rights
              removeFile path
              doAssert seteuid(OWNER_OTHER) == 0
            check folder.names.len == 0


  test "a file keeps its attributes":
    when not defined(linux): skip()  # Calls that set them are those of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        path.writeFile "old"
        if not isGiven(cstring(path), "user.note", "kept", 4): skip()
        else:
          for name in ["user.note", "user.note.whose.name.is.longer.than.any.label"]:
            removeFile path
            path.writeFile "old"
            doAssert isGiven(cstring(path), cstring(name), "kept", 4)
            check path.save("new").isNone
            check path.readFile == "new" and path.attribute(name) == some("kept")

          # Longer list than reader has room for counts as other too.
          for number in 1..30:
            doAssert isGiven(cstring(path), cstring("user.note" & $number), "", 0)
          check path.save("newer").isNone
          check path.readFile == "newer" and path.attribute("user.note30") == some("")

        # Label that system gives by itself can be set by hand too, by root alone.
        if geteuid() == 0:
          removeFile path
          path.writeFile "old"
          if isGiven(cstring(path), "security.selinux", "mine", 4):
            check path.save("new").isNone
            check path.attribute("security.selinux") == some("mine")


  test "a folder that gives rights to each new file gives none to an old one":
    when not defined(linux): skip()  # Calls that set them are those of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        path.writeFile "old"
        if not folder.isGivenList: skip()
        else:
          check path.save("new").isNone
          check path.readFile == "new"
          check path.attribute("system.posix_acl_access").isNone
          check save(folder / "free", "new").isNone
          check attribute(folder / "free", "system.posix_acl_access").isSome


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


  test "a device of Windows takes the bytes itself, in each folder":
    when not defined(windows): skip()  # Device stands in each folder there alone.
    else:
      withFolder folder:
        for path in ["NUL", folder / "NUL"]: check path.save("new").isNone
        check folder.names.len == 0


  test "a long chain of links is followed":
    when defined(windows): skip()  # Wine 9.0 makes no link.
    else:
      withFolder folder:
        writeFile(folder / "0", "old")
        for number in 1 .. LINKS_MOST - 1: createSymlink($(number - 1), folder / $number)
        let id = getFileInfo(folder / "0").id
        check save(folder / $(LINKS_MOST - 1), "new").isNone
        check readFile(folder / "0") == "new"
        check getFileInfo(folder / "0").id != id  # Rename replaced file at end of chain.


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


  test "a file that is made read-only during a save stays, and the save is refused":
    when not defined(posix): skip()  # Wine that root runs passes over rights.
    else:
      withFolder folder:
        let path = folder / "file"
        withoutRoot folder:
          for is_old in [false, true]:
            if is_old: path.writeFile "old"
            var save = initSave(path)
            save.add "new"
            path.writeFile "old"
            path.setFilePermissions {fpUserRead}
            check save.move.finish.isSome
            check path.readFile == "old"
            check folder.names == @["file"]
            path.setFilePermissions {fpUserRead, fpUserWrite}


  test "nobody can put other bytes in the place of the second file, or of the old one":
    when not defined(linux): skip()  # Folder without that right is one of Linux here.
    else:
      withFolder folder:
        let (path, other, secret) = (folder / "file", folder / "other", folder / "secret")
        secret.writeFile "secret"
        for (is_old, is_shared) in [(false, false), (true, false), (true, true)]:
          for place in ["gone", "secret", "taken", "other bytes"]:
            if is_old: path.writeFile "old"
            if is_shared: createHardlink(path, other)
            var save = initSave(path)
            save.add "new"
            # Do what other person can in folder that they may write: leave nothing at name of
            #     second file, link to private file, link to second file itself, or other file.
            let second = save.path_second
            moveFile(second, folder / "taken")
            case place
            of "gone": discard
            of "other bytes": second.writeFile place
            else: createSymlink(folder / place, second)
            check save.move.finish.isNone
            check path.readFile == "new" and not path.symlinkExists
            check secret.readFile == "secret"
            if place == "other bytes": check second.readFile == place  # That file is not of save.
            for name in ["taken", "glazier_1.part", "file", "other"]: removeFile folder / name

        # Second save in same folder can have that name by then.
        path.writeFile "old"
        var save_one = initSave(path)
        removeFile save_one.path_second
        var save_two = initSave(other)
        check save_two.path_second.extractFilename == "glazier_1.part"
        save_two.add "two"
        save_one.add "one"
        check save_one.move.finish.isNone and save_two.move.finish.isNone
        check path.readFile == "one" and other.readFile == "two"
        for one in [path, other]: removeFile one
        proc leave() =
          ## Begin save whose second file goes, and leave it while other file has that name.
          let save = initSave(path)
          removeFile save.path_second
          save.path_second.writeFile "of a person"
        leave()
        check readFile(folder / "glazier_1.part") == "of a person"
        removeFile folder / "glazier_1.part"

        # Link that takes path itself is no way to file that it names.
        path.writeFile "old"
        createHardlink(path, other)
        var save = initSave(path)
        save.add "new"
        removeFile path
        createSymlink(secret, path)
        check save.move.finish.isSome
        check secret.readFile == "secret" and other.readFile == "old"


  test "a file that goes during a save leaves the new one whole somewhere":
    when not defined(posix): skip()  # Folder of Windows has no such right.
    else:
      withFolder folder:
        let path = folder / "file"
        path.writeFile "old"
        withoutRoot folder:
          folder.setFilePermissions {fpUserRead, fpUserExec}
          var save = initSave(path)
          save.add "new"
          let second = save.path_second
          folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}
          removeFile path
          folder.setFilePermissions {fpUserRead, fpUserExec}
          check save.move.finish.isSome
          check second.fileExists and second.readFile == "new"
          removeFile second
          folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}


  test "a private file is that of its writer alone from its first byte, whatever stood there":
    when not defined(linux): skip()  # Rights are numbers of Linux here.
    else:
      withFolder folder:
        let (path, other) = (folder / "file", folder / "other")
        for mask in [0, 0o22, 0o77, 0o277, 0o777]:
          for place in ["free", "plain", "shared", "owned", "listed", "link", "link to nothing"]:
            case place
            of "free": discard
            of "link", "link to nothing":
              if place == "link": other.writeFile "old"
              createSymlink(other, path)
            else:
              path.writeFile "old"
              doAssert chmod(cstring(path), 0o666) == 0
              if place == "shared": createHardlink(path, other)
              if place == "owned" and geteuid() == 0:
                doAssert chown(cstring(path), OWNER_OTHER, Gid(OWNER_OTHER)) == 0
              if place == "listed": discard isGiven(cstring(path), "user.note", "kept", 4)
            let other_old = if other.fileExists: some(other.readFile) else: none(string)

            # Nobody else reads second file at any time, and mask of person takes nothing more.
            let mask_before = umask(Mode(mask))
            var save = initSave(path, is_private = true)
            checkpoint place & " under " & mask.toOct(3)
            check save.failure.isNone and save.path_second.rightsWhole == 0o600
            save.add "new"
            check save.move.finish.isNone
            discard umask(mask_before)
            var status: Stat
            check lstat(cstring(path), status) == 0 and S_ISREG(status.st_mode)
            check path.rightsWhole == 0o600 and path.readFile == "new"
            check (status.st_uid, status.st_nlink) == (geteuid(), Nlink(1))
            check path.attribute("user.note").isNone
            check (if other.fileExists: some(other.readFile) else: none(string)) == other_old
            check folder.names.len == 1 + int(other_old.isSome)
            for one in [path, other]: removeFile one

        # Path from folder of program is that of file, though program goes elsewhere.
        let folder_before = getCurrentDir()
        setCurrentDir folder
        var save = initSave("file", is_private = true)
        setCurrentDir folder_before
        save.add "new"
        check save.move.finish.isNone and path.readFile == "new"

        # List of folder lets somebody else read each new file there, and not this one.
        if folder.isGivenList:
          save = initSave(path, is_private = true)
          save.add "newer"
          check save.move.finish.isNone and path.readFile == "newer"
          check path.attribute("system.posix_acl_access").isSome and path.rightsWhole == 0o600
          other.writeFile "other"
          check (other.rightsWhole and 0o070) != 0


  test "a private file takes the place of no folder and no pipe, and goes to no other folder":
    when not defined(linux): skip()  # Numbers of errors are those of Linux here.
    else:
      withFolder folder:
        let (path, other) = (folder / "file", folder / "other")
        createDir path
        check initSave(path, is_private = true).failure == some(OSErrorCode(EISDIR))
        for wrong in ["", folder / "none" / "file", folder / "none/"]:
          check initSave(wrong, is_private = true).failure == some(OSErrorCode(ENOENT))
        check folder.names == @["file"]
        removeDir path
        doAssert mkfifo(cstring(path), 0o600) == 0
        discard alarm(SECONDS_WAITED)  # Pipe that nobody reads holds its writer for ever.
        check initSave(path, is_private = true).failure == some(OSErrorCode(EEXIST))
        discard alarm(0)
        check folder.names == @["file"] and path.getFileInfo.isSpecial
        removeFile path

        # Folder that takes no new file refuses, and file that others may look at stays as it is.
        path.writeFile "old"
        doAssert chmod(cstring(path), 0o666) == 0
        withoutRoot folder:
          folder.setFilePermissions {fpUserRead, fpUserExec}
          let save = initSave(path, is_private = true)
          check save.failure == some(OSErrorCode(EACCES)) and save.path_second.len == 0
          folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}
          check path.readFile == "old" and path.rightsWhole == 0o666

          # So does file that its writer may not write.
          path.setFilePermissions {fpUserRead}
          check initSave(path, is_private = true).failure.isSome
          check path.readFile == "old" and folder.names == @["file"]
          path.setFilePermissions {fpUserRead, fpUserWrite}

        # Folder that all share lets owner alone take name away, so save there is refused at once.
        if geteuid() == 0:
          withoutRoot folder:
            for (is_own, is_folder_own, is_shared) in [
              (false, false, true), (true, false, true), (false, true, true), (false, false, false)
            ]:
              for place in ["file", "link", "link to nothing"]:
                removeFile path
                if place == "file":
                  path.writeFile "old"
                  doAssert chmod(cstring(path), 0o666) == 0
                else: createSymlink(other, path)
                if place == "link": other.writeFile "theirs"
                doAssert seteuid(0) == 0
                if not is_own: doAssert lchown(cstring(path), 0, 0) == 0
                if not is_folder_own: doAssert chown(cstring(folder), 0, 0) == 0
                doAssert chmod(cstring(folder), if is_shared: 0o1777 else: 0o777) == 0
                doAssert seteuid(OWNER_OTHER) == 0
                var save = initSave(path, is_private = true)
                checkpoint &"{place}, {is_own}, {is_folder_own}, {is_shared}"
                if is_own or is_folder_own or not is_shared:
                  save.add "new"
                  check save.move.finish.isNone and path.readFile == "new"
                else: check save.failure == some(OSErrorCode(EPERM)) and save.path_second.len == 0
                doAssert seteuid(0) == 0
                for one in [path, other]: removeFile one
                doAssert chown(cstring(folder), OWNER_OTHER, 0) == 0
                doAssert seteuid(OWNER_OTHER) == 0
          # Root takes each name away.
          path.writeFile "old"
          for one in [path, folder]: doAssert chown(cstring(one), OWNER_OTHER, 0) == 0
          doAssert chmod(cstring(folder), 0o1777) == 0
          var save = initSave(path, is_private = true)
          save.add "new"
          check save.move.finish.isNone and path.readFile == "new"
          doAssert chown(cstring(folder), 0, 0) == 0
          folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}
          path.writeFile "old"

        # What takes path meanwhile is asked for once more: pipe stays, and link is replaced.
        for place in ["pipe", "folder", "link"]:
          removeFile path
          var save = initSave(path, is_private = true)
          save.add "new"
          case place
          of "pipe": doAssert mkfifo(cstring(path), 0o600) == 0
          of "folder": createDir path
          else:
            other.writeFile "theirs"
            createSymlink(other, path)
          let failure = save.move.finish
          checkpoint place
          if place == "link":
            check failure.isNone and not path.symlinkExists and path.readFile == "new"
            check other.readFile == "theirs"
          else:
            check failure.isSome
            check (if place == "pipe": path.getFileInfo.isSpecial else: path.dirExists)
            if place == "folder": removeDir path
          for name in folder.names:
            if name.endsWith(".part"): removeFile folder / name


  test "a save to an open file that was removed is refused":
    when not defined(linux): skip()  # Names of open files are those of Linux here.
    else:
      withFolder folder:
        let file = open(folder / "file", fmWrite)
        removeFile folder / "file"
        check initSave("/proc/self/fd/" & $file.getFileHandle).failure.isSome
        file.close
        check folder.names.len == 0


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
            var save = initSave(path)
            check save.path_second.startsWith(getTempDir())  # Everybody can look there.
            when defined(linux): check save.path_second.rightsWhole == 0o600
            save.add text
            check save.move.finish.isNone
            check path.readFile == text
          check initSave(folder / "free").failure.isSome  # It is refused before its first byte.
          folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}
        check folder.names == @["file"]


  test "a file is saved in a folder that its writer may not list":
    when not defined(linux): skip()  # Rights are read as Linux gives them.
    else:
      withFolder folder:
        let (path, other) = (folder / "file", folder / "other")
        withoutRoot folder:
          for is_shared in [false, true]:
            path.writeFile "old"
            if is_shared: createHardlink(path, other)
            folder.setFilePermissions {fpUserWrite, fpUserExec}
            check path.save("new").isNone
            folder.setFilePermissions {fpUserRead, fpUserWrite, fpUserExec}
            check path.readFile == "new"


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


  test "a save without room for its open files is refused at its start, and never later":
    when not defined(linux): skip()  # Bound on open files is that of Linux here.
    else:
      withFolder folder:
        let (path, other) = (folder / "file", folder / "other")
        for (is_old, is_shared) in [(false, false), (true, false), (true, true)]:
          for (count_free, is_robbed, is_private) in [
            (0, false, false), (1, false, false), (2, false, false), (2, true, false),
            (0, false, true), (1, false, true), (2, false, true), (2, true, true)
          ]:
            if is_old: path.writeFile "old"
            if is_shared: createHardlink(path, other)

            # Leave program that many files to open, and count holes between those that it has.
            var
              before: RLimit
              (bound, count) = (0, 0)
            while count < count_free or fcntl(cint(bound), F_GETFD) >= 0:
              if fcntl(cint(bound), F_GETFD) < 0: inc count
              inc bound
            doAssert getrlimit(RLIMIT_NOFILE, before) == 0
            var during = before
            during.rlim_cur = bound
            doAssert setrlimit(RLIMIT_NOFILE, during) == 0
            var save = initSave(path, is_private)
            let is_refused = save.failure.isSome
            save.add "new"
            if is_robbed: removeFile save.path_second
            let failure = save.move.finish
            doAssert setrlimit(RLIMIT_NOFILE, before) == 0

            # Hold that save is refused at its start or not at all, and leaves no file of its own.
            checkpoint $(is_old, is_shared, count_free, is_robbed, is_private, failure)
            check is_refused == (count_free < 2)
            check failure == (if is_refused: some(OSErrorCode(EMFILE)) else: none(OSErrorCode))
            if not is_refused: check path.readFile == "new"
            elif is_old: check path.readFile == "old"
            check folder.names.len == int(is_shared) + int(is_old or not is_refused)
            for one in [path, other]: removeFile one


  test "a pipe that takes the path during a save stays, and the save is refused":
    when not defined(linux): skip()  # Pipe that stands as file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        for is_read in [false, true]:
          var save = initSave(path)
          save.add "new"
          doAssert mkfifo(cstring(path), 0o600) == 0
          let reader = if is_read: open(cstring(path), O_NONBLOCK or O_RDONLY) else: -1
          discard alarm(SECONDS_WAITED)  # Pipe that nobody reads holds its writer for ever.
          let second = save.path_second
          check save.move.finish == some(OSErrorCode(EEXIST))
          discard alarm(0)
          check path.getFileInfo.isSpecial
          check second.readFile == "new"  # Nothing else is whole.
          if is_read: doAssert reader.close == 0
          for one in [path, second]: removeFile one


  test "a file that other program has on lease is saved once that one gives it back":
    when not defined(linux): skip()  # Leases are those of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        path.writeFile "old"
        var ends: array[2, cint]
        doAssert pipe(ends) == 0
        let holder = fork()
        doAssert holder >= 0
        if holder == 0:  # Holder gives lease back once somebody asks for file.
          discard alarm(SECONDS_WAITED)
          signal(SIGIO, SIG_IGN)
          let file = open(cstring(path), O_RDWR)
          if fcntl(file, F_SETLEASE, F_WRLCK) != 0: exitnow(1)
          discard write(ends[1], cstring("."), 1)
          while fcntl(file, F_GETLEASE) == F_WRLCK: discard usleep(1000)
          exitnow(if fcntl(file, F_SETLEASE, F_UNLCK) == 0: 0 else: 1)
        doAssert close(ends[1]) == 0
        var ready: array[1, char]
        let has_lease = read(ends[0], addr ready[0], 1) == 1
        doAssert close(ends[0]) == 0
        discard alarm(SECONDS_WAITED)
        let failure = path.save("new")
        discard alarm(0)
        var status: cint
        doAssert waitpid(holder, status, 0) == holder
        check has_lease and WIFEXITED(status) and WEXITSTATUS(status) == 0
        check failure.isNone and path.readFile == "new"


  test "a program that this one starts during a save gets none of its files":
    when not defined(linux): skip()  # Handles are those of Linux here.
    else:
      withFolder folder:
        proc handles(): seq[cint] = toSeq(0..<FILES_ASKED).mapIt(cint(it)).filterIt(
          fcntl(it, F_GETFD) >= 0)
          ## List handles that stand open.
        let before = handles()
        var save = initSave(folder / "file")
        let taken = handles().filterIt(it notin before)
        check taken.len > 0 and taken.allIt((fcntl(it, F_GETFD) and FD_CLOEXEC) != 0)
        check save.move.finish.isNone
        check handles() == before


  test "what a program writes to its closed output never goes into a file that it saves":
    when not defined(linux): skip()  # Handles are those of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        for numbers in [@[cint(0)], @[cint(1)], @[cint(2)], @[cint(0), 1, 2]]:
          let kept = numbers.mapIt(fcntl(it, F_DUPFD, FILES_KEPT))
          for number in numbers: doAssert close(number) == 0
          var save = initSave(path)
          save.add "new"
          let
            counts = numbers.mapIt(write(it, cstring("line"), 4))
            failure = save.move.finish
          for index, number in numbers:
            doAssert dup2(kept[index], number) == number and close(kept[index]) == 0
          check failure.isNone and path.readFile == "new"
          check counts.allIt(it < 0)  # Nothing stands open there.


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

        # Shell names pipe by link that leads to no path, as `/dev/stdout` does.
        var ends: array[2, cint]
        doAssert pipe(ends) == 0
        let failure = save("/proc/self/fd/" & $ends[1], "new")
        check failure.isNone
        if failure.isNone:  # Pipe without bytes would hold reader for ever.
          var bytes: array[4, char]
          check read(ends[0], addr bytes[0], 4) == 3 and bytes[0..2] == "new"
        for one in ends: discard close(one)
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


  test "a cut second file goes, though the old file went during the save":
    when not defined(linux): skip()  # Limit on size of file is that of Linux here.
    else:
      withFolder folder:
        let path = folder / "file"
        path.writeFile "old"
        bounded(1, is_lifted = false):
          var save = initSave(path)
          save.add "new"
          removeFile path
          check save.move.finish == some(OSErrorCode(EFBIG))
        check folder.names.len == 0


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
              ## Leave save or end it, as loop asks.
              if is_left: path.leave else: discard path.save("new")
            turn()
            let
              (bytes_before, files_before) = (bytesInUse(), filesOpen())
              texts_before = getOccupiedMem()  # Paths stand in memory of Nim itself.
            for _ in 1..TURNS_KEPT: turn()
            when defined(gcDestructors): check getOccupiedMem() == texts_before
            check bytesInUse() - bytes_before < BYTES_KEPT_MOST
            check filesOpen() == files_before
