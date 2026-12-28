## Run `Saving` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures


# Files are written by window alone: browser hands its own over as downloads.
when not defined(js):
  import std/[algorithm, os, syncio]
  import ../../src/pga_visualiser/saving

  when defined(posix):
    from std/posix import
      Mode, O_NONBLOCK, O_RDONLY, RLIMIT_NOFILE, RLimit, SIGXFSZ, SIG_IGN, geteuid, getrlimit,
      mkfifo, setrlimit, signal

  proc names(directory: string): seq[string] =
    ## List what stands in `directory`, by name.
    for _, name in walkDir(directory, relative = true): result.add name



  suite "Saving":
    test "what is written whole is what stands there after, whatever stood there before":
      let
        directory = getTempDir() / "visualiser_suite_saving"
        path = directory / "a"
      createDir directory
      defer: removeDir directory
      for text in ["first", "second and longer", ""]:
        let is_saved = path.saveWhole(file): file.write text
        check is_saved
        check readFile(path) == text
        check directory.names == @["a"]
      # Longest name that file systems take is 255 bytes.
      let
        path_long = directory / "a".repeat(255)
        is_long_saved = path_long.saveWhole(file): file.write "long"
      check is_long_saved
      check readFile(path_long) == "long"


    test "a body that fails leaves what stood there, and so does a path that takes no file":
      let
        directory = getTempDir() / "visualiser_suite_saving_failed"
        (path, path_absent) = (directory / "a", directory / "b")
      createDir directory
      defer: removeDir directory
      writeFile(path, "stood")
      for failing in [path, path_absent]:
        let is_saved = failing.saveWhole(file):
          file.write "part"
          raise newException(IOError, "Fail as write does on full disk.")
        check not is_saved
      check readFile(path) == "stood"
      # File never gives up its room, which another program can take on full disk.
      var lengths: seq[BiggestInt]
      let is_shorter_saved = path.saveWhole(file):
        lengths.add getFileSize(path)
        file.write "new"
        file.flushFile
        lengths.add getFileSize(path)
      check is_shorter_saved
      check lengths == @[BiggestInt(5), 5]
      check readFile(path) == "new"
      # Folder stands at first path, and no folder holds second.
      for refused in [directory, directory / "absent" / "a"]:
        let is_refused_saved = refused.saveWhole(file): file.write "part"
        check not is_refused_saved
      check directory.names == @["a"]


    when defined(posix):
      type LimitProcess = enum  ## Define limits of process that these tests lower.
        FileSize, FilesOpen

      # Bind constant of C, since POSIX module of library declares each limit but this one.
      var limit_size_file {.header: "<sys/resource.h>", importc: "RLIMIT_FSIZE".}: cint

      template withLimit(kind: LimitProcess; most: int; body: untyped) =
        ## Run `body` where file holds, or process opens, at most `most`; then lift it.
        ##   Write past size of file fails as one on full disk does, at same calls.
        var limit: RLimit
        let
          resource = if kind == LimitProcess.FileSize: limit_size_file else: RLIMIT_NOFILE
          answer_before = signal(SIGXFSZ, SIG_IGN)  # Else first such write ends process.
        doAssert getrlimit(resource, limit) == 0, "Limit must be readable."
        var lowered = limit
        lowered.rlim_cur = most
        doAssert setrlimit(resource, lowered) == 0, "Limit must be lowered."
        try: body
        finally:  # Fault that raises in body must fail its own test alone.
          doAssert setrlimit(resource, limit) == 0, "Limit must be lifted again."
          discard signal(SIGXFSZ, answer_before)


      proc initSceneHolding(count: int): Scene =
        ## Build scene of `count` points.
        result = initScene()
        for index in 0..<count:
          discard result.addObject(POINTS[index mod len(POINTS)], "a", Ink.Rose)


      test "a scene or a picture that the disk has no room for is not said to be saved":
        # Fault: `close` dropped answer of last write, so window said that lost scene was saved
        #   (repository issue 2024). Scene past 4 KiB ended program instead.
        let
          directory = getTempDir() / "visualiser_suite_saving_full"
          (path, path_absent) = (directory / "a", directory / "b")
        createDir directory
        defer: removeDir directory
        writeFile(path, "stood")
        var
          buffer_arena {.global.}: array[1024 * 1024, byte]
          test_arena = initArena(buffer_arena)
          pixels = newSeq[uint8](64 * 64 * 3)
        for index in 0..<len(pixels): pixels[index] = uint8((index * index) mod 251)
        for count in [1, 5, min(100, OBJECTS_MAX)]:
          let scene = initSceneHolding(count)
          for one in [path, path_absent]:
            var message = ""
            FileSize.withLimit(100): message = saveScene(scene, one, LANGUAGE_DEFAULT)
            check message == fileUnwrittenMessage(LANGUAGE_DEFAULT, one)
        for side in [4, 64]:
          var are_saved: array[2, bool]
          FileSize.withLimit(40):
            are_saved = [
              writePng(test_arena, path, side, side, pixels),
              writeGif(test_arena, path, side, side, pixels, 1, 10),
            ]
          check are_saved == [false, false]
          test_arena.reset()
        check readFile(path) == "stood"
        check directory.names == @["a"]


      when defined(linux):
        # Wrap `fclose` at link, so that test can drop its answer as C library of Wine 9.0 does.
        {.passL: "-Wl,--wrap=fclose".}
        var is_answer_dropped = false

        proc fcloseReal(file: File): cint {.cdecl, importc: "__real_fclose".}
          ## Close file of C, and answer zero where nothing of it was lost.

        proc fcloseWrapped(file: File): cint {.cdecl, exportc: "__wrap_fclose".} =
          ## Close file of C, and answer zero for every file where answer is dropped.
          let answer = fcloseReal(file)
          if is_answer_dropped: 0 else: answer

        test "a new file that the disk has no room for is not said to be saved, by any library":
          # Fault: Wine answered zero at close on full disk, so window for Windows lost small scene
          #   and said that it was saved.
          let path = getTempDir() / "visualiser_suite_saving_dropped"
          removeFile(path)  # Clear what run that failed here before left.
          defer: removeFile(path)
          for count in [1, 5]:
            let scene = initSceneHolding(count)
            var message = ""
            is_answer_dropped = true
            FileSize.withLimit(100): message = saveScene(scene, path, LANGUAGE_DEFAULT)
            is_answer_dropped = false
            check message == fileUnwrittenMessage(LANGUAGE_DEFAULT, path)
            check not path.fileExists


      test "a pipe takes a scene at once, and stays a pipe":
        # Pipe stands for each device, and fault that replaces device replaces this one alone.
        let
          directory = getTempDir() / "visualiser_suite_saving_pipe"
          (path, pipe) = (directory / "a", directory / "pipe")
        createDir directory
        defer: removeDir directory
        doAssert mkfifo(cstring(pipe), Mode(0o600)) == 0, "Pipe must be made."
        let reader = posix.open(cstring(pipe), O_RDONLY or O_NONBLOCK)
        doAssert reader >= 0, "Pipe must open for its reader, else writer waits for one."
        defer: discard posix.close(reader)
        for target in [path, pipe]:
          check saveScene(initSceneHolding(3), target, LANGUAGE_DEFAULT) ==
              sceneSavedMessage(LANGUAGE_DEFAULT, target, 3)
        check pipe.getFileInfo.isSpecial
        if pipe.getFileInfo.isSpecial:
          var bytes: array[64 * 1024, char]
          let count = posix.read(reader, addr bytes[0], len(bytes))
          check bytes.toOpenArray(0, count - 1).substr == readFile(path)


      test "a save keeps the rights of the file that stood there, and the link to it":
        let
          directory = getTempDir() / "visualiser_suite_saving_link"
          (path, link) = (directory / "a", directory / "link")
          (path_absent, dangling) = (directory / "b", directory / "dangling")
        createDir directory
        defer: removeDir directory
        writeFile(path, "stood")
        setFilePermissions(path, {fpUserRead, fpUserWrite})
        createSymlink(path, link)
        createSymlink(path_absent, dangling)
        # Save that fails leaves link that names nothing so.
        let is_saved = dangling.saveWhole(file): raise newException(IOError, "Fail as write does.")
        check not is_saved
        check directory.names.sorted == @["a", "dangling", "link"]
        for (named, whole) in {link: path, dangling: path_absent}:
          check saveScene(initSceneHolding(3), named, LANGUAGE_DEFAULT) ==
              sceneSavedMessage(LANGUAGE_DEFAULT, named, 3)
          check named.symlinkExists
          var loaded = initScene()
          check loadScene(loaded, whole, LANGUAGE_DEFAULT) ==
              fileLoadedMessage(LANGUAGE_DEFAULT, whole, 3)
        check path.getFilePermissions == {fpUserRead, fpUserWrite}


      test "a file that cannot be written, or not be read first, is refused as it stands":
        let path = getTempDir() / "visualiser_suite_saving_refused"
        writeFile(path, "stood")
        defer: removeFile(path)
        if geteuid() == 0: skip()  # Root reads and writes every file.
        else:
          for rights in [{fpUserRead}, {fpUserWrite}]:
            setFilePermissions(path, rights)
            check saveScene(initSceneHolding(3), path, LANGUAGE_DEFAULT) ==
                fileUnwrittenMessage(LANGUAGE_DEFAULT, path)
            setFilePermissions(path, {fpUserRead, fpUserWrite})
            check readFile(path) == "stood"


      test "a scene file that cannot be opened or read says so, and leaves the scene":
        # Fault: either raised, which ended program and lost scene that stood.
        let path = getTempDir() / "visualiser_suite_saving_unread.pgascene"
        check saveScene(initSceneHolding(2), path, LANGUAGE_DEFAULT).contains("Saved 2")
        defer: removeFile(path)
        var
          scene = initSceneHolding(1)
          message = ""
        let revision = scene.revision
        FilesOpen.withLimit(0): message = loadScene(scene, path, LANGUAGE_DEFAULT)
        check message == fileUnreadMessage(LANGUAGE_DEFAULT, path)
        const path_failing = "/proc/self/mem"  # Opens on Linux, and each read at its start fails.
        if path_failing.fileExists:
          check loadScene(scene, path_failing, LANGUAGE_DEFAULT) ==
              fileUnreadMessage(LANGUAGE_DEFAULT, path_failing)
        check scene.revision == revision
        check scene.len == 1
