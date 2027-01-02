## Run `Saving` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures


# Files are written by window alone: browser hands its own over as downloads.
when not defined(js):
  import std/os

  when defined(posix):
    from std/posix import
      Mode, O_NONBLOCK, O_RDONLY, RLIMIT_NOFILE, RLimit, SIGXFSZ, SIG_IGN, geteuid, getrlimit,
      mkfifo, setrlimit, signal

  proc names(directory: string): seq[string] =
    ## List what stands in `directory`, by name.
    for _, name in walkDir(directory, relative = true): result.add name



  suite "Saving":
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


      test "a scene that the disk has no room for is not said to be saved":
        # Fault: `close` dropped answer of last write, so window said that lost scene was saved
        #   (repository issue 2024). Scene past 4 KiB ended program instead.
        let
          directory = getTempDir() / "visualiser_suite_saving_full"
          (path, path_absent) = (directory / "a", directory / "b")
        createDir directory
        defer: removeDir directory
        writeFile(path, "stood")
        for count in [1, 5, min(100, OBJECTS_MAX)]:
          let scene = initSceneHolding(count)
          for one in [path, path_absent]:
            var message = ""
            FileSize.withLimit(100): message = saveScene(scene, one, LANGUAGE_DEFAULT)
            check message == fileUnwrittenMessage(LANGUAGE_DEFAULT, one)
        check readFile(path) == "stood"
        check directory.names == @["a"]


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
        for (named, whole) in {link: path, dangling: path_absent}:
          check saveScene(initSceneHolding(3), named, LANGUAGE_DEFAULT) ==
              sceneSavedMessage(LANGUAGE_DEFAULT, named, 3)
          check named.symlinkExists
          var loaded = initScene()
          check loadScene(loaded, whole, LANGUAGE_DEFAULT) ==
              fileLoadedMessage(LANGUAGE_DEFAULT, whole, 3)
        check path.getFilePermissions == {fpUserRead, fpUserWrite}


      test "a file that cannot be written is refused, and one that cannot be read is saved":
        let path = getTempDir() / "visualiser_suite_saving_refused"
        writeFile(path, "stood")
        defer: removeFile(path)
        if geteuid() == 0: skip()  # Root reads and writes every file.
        else:
          setFilePermissions(path, {fpUserRead})
          check saveScene(initSceneHolding(3), path, LANGUAGE_DEFAULT) ==
              fileUnwrittenMessage(LANGUAGE_DEFAULT, path)
          check readFile(path) == "stood"
          setFilePermissions(path, {fpUserWrite})
          check saveScene(initSceneHolding(3), path, LANGUAGE_DEFAULT) ==
              sceneSavedMessage(LANGUAGE_DEFAULT, path, 3)
          check path.getFilePermissions == {fpUserWrite}
          setFilePermissions(path, {fpUserRead, fpUserWrite})
          var loaded = initScene()
          check loadScene(loaded, path, LANGUAGE_DEFAULT) ==
              fileLoadedMessage(LANGUAGE_DEFAULT, path, 3)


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
