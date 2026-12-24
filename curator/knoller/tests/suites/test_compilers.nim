## Replicate compiler acquisition of `compilers.nim` header: what is fetched, what is built, and
##     what serves pin.

{.experimental: "strictFuncs".}

import std/[options, os, strutils, tempfiles, unittest]
from std/posix import nil
import ../../src/knoller/[compilers, pins]
when not defined(windows): import ../../src/knoller/proofs  # prover of pin, on POSIX alone


const  #  Name pin, commit and compiler of suite, and source that fake parser reads.
  PIN = "2.2.4"  ## Name compiler version suite resolves.
  COMMIT = "295bafc0d7e9a0c9a3ba0d9b39b5b0b6a4c1d2e3"
    ## Name compiler commit, forty lowercase hex, standing where suite resolves commit, not version.
  NIM = getCurrentCompilerExe()
    ## Locate compiler building suite, whose parser fake toolchain runs.
  GROUPED = "let s = @(x) + @(x[0])\n"
    ## Quote source holding group parser proves, and group it refuses.


proc captureStreams(action: proc ()): tuple[output, errors: string] =
  ## Run action with descriptors `1` and `2` written to files, and read both back.
  ##   So output of each child lands there too, as it would on terminal.
  let directory = createTempDir("knoller_", "_streams")
  defer: removeDir(directory)
  flushFile(stdout)
  flushFile(stderr)
  let
    saved = (posix.dup(1), posix.dup(2))
    files = (open(directory / "output", fmWrite), open(directory / "errors", fmWrite))
  # File handle is descriptor of C library on every platform, though typed `int` on Windows.
  discard posix.dup2(cint(files[0].getFileHandle), 1)
  discard posix.dup2(cint(files[1].getFileHandle), 2)
  try: action()
  finally:
    # Restore streams where action raises too, so runner reports it where caller reads.
    flushFile(stdout)
    flushFile(stderr)
    discard posix.dup2(saved[0], 1)
    discard posix.dup2(saved[1], 2)
    discard posix.close(saved[0])
    discard posix.close(saved[1])
    files[0].close
    files[1].close
  (readFile(directory / "output"), readFile(directory / "errors"))


proc writeTools(directory: string) =
  ## Write `curl` and `git` failing as unreachable network would, each printing on both streams.
  createDir(directory)
  for (tool, code) in [("curl", 22), ("git", 128)]:
    writeFile(
      directory / tool,
      "#!/bin/sh\necho \"" & tool & " stub ran\"\necho \"" & tool & " stub failed\" >&2\n" &
      "exit " & $code & "\n",
    )
    inclFilePermissions(directory / tool, {fpUserExec})


proc writeToolchain(root, pin: string) =
  ## Write toolchain of pin under cache root.
  ##   Toolchain's `nim` names pin as version, and runs compiler building suite for every other
  ##       command.
  ##   Commit pin stands in its line of hash, as compiler prints it.
  createDir(root / pin / "bin")
  let version =
    if pin.isCommit: "Nim Compiler Version 9.9.9 [Linux: amd64]\n\ngit hash: " & pin
    else: "Nim Compiler Version " & pin & " [Linux: amd64]"
  writeFile(
    root / pin / "bin" / "nim",
    "#!/bin/sh\nif [ \"$1\" = --version ]; then echo \"" & version & "\"; exit 0; fi\nexec " &
    NIM.quoteShell & " \"$@\"\n",
  )
  inclFilePermissions(root / pin / "bin" / "nim", {fpUserExec})


proc writeRelease(directory, pin: string; meanwhile = ":"; version = pin) =
  ## Write tarball of toolchain of pin, and `tools/curl` serving it and its digest.
  ##   `meanwhile` is shell command `curl` runs in its folder after it serves digest as `$2`.
  ##   `version` is one compiler of tarball answers.
  writeToolchain(directory / "pack", version)
  moveDir(directory / "pack" / version, directory / "pack" / ("nim-" & pin))
  let tarball = directory / "nim.tar.xz"
  doAssert execShellCmd(
    "tar cJf " & tarball.quoteShell & " -C " & quoteShell(directory / "pack") & " nim-" & pin
  ) == 0
  createDir(directory / "tools")
  writeFile(
    directory / "tools" / "curl",
    "#!/bin/sh\nfor last; do :; done\nwhile [ \"$1\" != -o ]; do shift; done\n" &
    "case \"$last\" in *.sha256) echo \"" & tarball.digest & "  nim.tar.xz\" > \"$2\"; " &
    meanwhile & ";;\n*) cp " & tarball.quoteShell & " \"$2\";; esac\n",
  )
  inclFilePermissions(directory / "tools" / "curl", {fpUserExec})


proc writeSource(directory, pin, meanwhile: string) =
  ## Write `tools/git` whose clone holds `build_all.sh`, which builds toolchain of pin.
  ##   `meanwhile` is shell command checkout runs, as other run would act then.
  writeToolchain(directory / "built", pin)
  createDir(directory / "tools")
  writeFile(
    directory / "tools" / "git",
    "#!/bin/sh\nfor last; do :; done\nif [ \"$1\" = clone ]; then mkdir -p \"$last\"\n" &
    "echo 'cp -R " & quoteShell(directory / "built" / pin / "bin") & " .' > " &
    "\"$last/build_all.sh\"\nelse " & meanwhile & "\nfi\n",
  )
  inclFilePermissions(directory / "tools" / "git", {fpUserExec})



suite "Compilers":
  test "platform names tarball nim-lang.org publishes, or nothing":
    check platform("linux", "amd64") == "linux_x64"  # runner and owner's machine
    check platform("macosx", "amd64") == "macosx_x64"
    check platform("linux", "arm64").len == 0  # no published build; source instead
    check platform("windows", "amd64").len == 0  # zip, not tarball this reads


  test "release is fetched as tarball, and everything else is built":
    check urlRelease("2.2.4", "linux_x64") ==
        "https://nim-lang.org/download/nim-2.2.4-linux_x64.tar.xz"
    check isBuilt(COMMIT, "linux_x64")  # commit is never published
    check isBuilt("2.2.4", "")  # unpublished platform builds from source
    check not isBuilt("2.2.4", "linux_x64")  # published release is fetched


  test "digest is published beside tarball, at same address plus suffix":
    check urlDigest("2.2.12", "linux_x64") ==
        "https://nim-lang.org/download/nim-2.2.12-linux_x64.tar.xz.sha256"
    # Digest belongs to tarball, so it is only asked for where tarball is.
    check urlDigest("2.2.12", "linux_x64").startsWith(urlRelease("2.2.12", "linux_x64"))


  test "digest is read from sidecar, and anything that is not one reads as nothing":
    # What nim-lang.org serves, verbatim: `sha256sum` output, digest then two spaces.
    const served = "7df1611449a6842af69322aa2c1206942982650a5f6bc0d37bc8ec109932f638" &
        "  nim-2.2.12-linux_x64.tar.xz\n"
    check digestPinned(served) ==
        "7df1611449a6842af69322aa2c1206942982650a5f6bc0d37bc8ec109932f638"
    check digestPinned(served).len == 64
    # Proven by breaking it:
    #   Text that is not digest reads as none rather than as digest that cannot match.
    #     It does so since mismatch and nothing published are different reports.
    check digestPinned("").len == 0  # nothing served
    check digestPinned("<html><body>404</body></html>").len == 0  # error document
    check digestPinned("7df16114  nim.tar.xz").len == 0  # truncated digest
    check digestPinned("7DF1611449A6842AF69322AA2C1206942982650A5F6BC0D37BC8EC109932F638" &
      "  nim.tar.xz").len == 0  # upper case is not what sha256sum writes
    check digestPinned("zzz1611449a6842af69322aa2c1206942982650a5f6bc0d37bc8ec109932f638" &
      "  nim.tar.xz").len == 0  # right length, not hex


  test "digest of file changes when any byte of it does, which is what guard rests on":
    when defined(windows):
      # Gap: `sha256sum` is no tool of Windows, and fetch it guards never runs there (`resolve`).
      #   So digest is read on POSIX alone.
      skip()
    else:
      # Proven by breaking it rather than by fetch that happened to succeed.
      #   Guard compares digest of what arrived against digest published for it.
      #   So what has to hold is that one byte of difference is one digest of difference.
      let (file, path) = createTempFile("knoller_", ".tar.xz")
      defer: removeFile(path)
      file.write("nim tarball, or something standing for one")
      file.close
      let whole = path.digest
      check whole.len == 64  # `sha256sum` ran, and its output parsed
      check whole == digestPinned(whole & "  " & path)  # same reader as sidecar's
      writeFile(path, "nim tarball, or something standing for onf")  # one byte
      check path.digest != whole
      check path.digest.len == 64  # still digest, just not that one
      # Absent file is nothing rather than digest, so it reports instead of matching.
      check digest(path & ".absent").len == 0


  test "cache lies outside repository, keyed by pin":
    let root = rootCache("/h/.cache/knoller/nim")
    check root == "/h/.cache/knoller/nim"
    check binCached(root, PIN) == "/h/.cache/knoller/nim" / "2.2.4" / "bin"  # joined natively
    # Audit reads untracked files, so toolchain inside checkout would be audited.
    check not binCached(root, PIN).startsWith(".")


  test "cache is knoller's, under home, and `$KNOLLER_NIM_DIR` moves it for koch too":
    check rootCache("") == getHomeDir() / ".cache/knoller/nim"  # one cache, whichever tool asks
    let (is_set, moved) = (existsEnv(KEY_CACHE), getEnv(KEY_CACHE))
    defer:
      if is_set: putEnv(KEY_CACHE, moved) else: delEnv(KEY_CACHE)
    putEnv(KEY_CACHE, "/h/toolchains")
    check KEY_CACHE == "KNOLLER_NIM_DIR"
    check initToolchains().root == "/h/toolchains"  # table koch and knoller hold reads it
    putEnv(KEY_CACHE, "")
    check initToolchains().root == getHomeDir() / ".cache/knoller/nim"  # empty moves nothing


  test "pin is served by commit for commit, by version otherwise":
    let running = Compiler(version: PIN, commit: COMMIT)
    check PIN.isServedBy(running)  # version pin reads version
    check COMMIT.isServedBy(running)  # commit pin reads hash
    check not "2.2.6".isServedBy(running)  # another version does not
    check not COMMIT.isServedBy(Compiler(version: PIN))  # compiler reporting no hash serves none


  test "resolution prints aside: its line and output of each tool it runs reach stderr alone":
    # Stub tools fail as unreachable network would, and print on both streams.
    #   Real `sh` runs them through runner resolution uses (Article IX.5).
    let directory = createTempDir("knoller_", "_aside")
    defer: removeDir(directory)
    writeTools(directory / "tools")
    let path = getEnv("PATH")
    putEnv("PATH", directory / "tools" & PathSep & path)
    defer: putEnv("PATH", path)
    var bins: seq[Option[string]]
    let streams = captureStreams(proc () =
      for pin in [PIN, COMMIT]: bins.add resolve(pin, Compiler(), directory / "cache")
    )
    check bins == @[none(string), none(string)]  # stub serves neither
    check streams.output.len == 0  # stdout holds caller's product alone
    when defined(windows):
      # Nothing is fetched or built there, and one line names both places tried.
      for pin in [PIN, COMMIT]: check ("No toolchain serves Nim " & pin) in streams.errors
      check "stub ran" notin streams.errors
    else:
      for pin in [PIN, COMMIT]: check ("== fetching Nim " & pin) in streams.errors
      check "git stub ran" in streams.errors and "git stub failed" in streams.errors  # build
      if platform(hostOS, hostCPU).len > 0:
        check "curl stub ran" in streams.errors and "curl stub failed" in streams.errors


  test "fetch replaces whatever stale thing stands at pin in cache, and erases nothing beside it":
    # Case as found (review of knoller on #1549, 2026-12-24): cache held `2.4.2/bin/nim` of junk.
    #   Fetch of tarball that checked against its digest then raised `OSError` (Directory not
    #       empty) at `moveDir`, and run exited 1.
    # Domain: tree answering nothing, tree answering other version, plain file, link to folder
    #     and link to nothing.
    when defined(windows):
      # Gap: stub `curl` and toolchain are `sh` scripts, and knoller fetches nothing on Windows.
      skip()
    else:
      if platform(hostOS, hostCPU).len == 0:
        # Gap: nim-lang.org publishes no tarball for this host, so pin is built and not fetched.
        skip()
      else:
        const pin = "9.9.7"  #  Name version stub tarball serves.
        let directory = createTempDir("knoller_", "_stale")
        defer: removeDir(directory)
        writeRelease(directory, pin)
        let path = getEnv("PATH")
        putEnv("PATH", directory / "tools" & PathSep & path)
        defer: putEnv("PATH", path)

        # Put each stale thing at pin, then resolve pin.
        for stale in ["junk", "other version", "file", "link", "link to nothing"]:
          checkpoint stale
          let
            root = createTempDir("knoller_", "_cache")
            (cache, beside) = (root / "cache", root / "beside")
          defer: removeDir(root)
          createDir(cache)
          createDir(beside / "bin")
          writeFile(beside / "bin" / "nim", "junk\n")
          case stale
          of "junk": copyDir(beside, cache / pin)
          of "other version":
            writeToolchain(cache, "9.9.6")
            moveDir(cache / "9.9.6", cache / pin)
          of "file": writeFile(cache / pin, "junk\n")
          of "link":
            createSymlink(beside, cache / pin)
            createSymlink(beside, cache / (pin & ".fetching"))  # work folder of fetch too
          else: createSymlink(root / "absent", cache / pin)
          if stale in ["junk", "other version"]:
            createDir(cache / pin / "lib")
            writeFile(cache / pin / "lib" / "old.nim", "x\n")
          var bin: Option[string]
          discard captureStreams(proc () = bin = resolve(pin, Compiler(), cache))
          check bin == some(cache / pin / "bin")  # fetched tree stands at pin
          check not fileExists(cache / pin / "lib" / "old.nim")  # no file of stale tree is left
          check readFile(beside / "bin" / "nim") == "junk\n"  # target of link keeps its files


  test "fetch serves only tarball its published digest names, holding compiler of pin":
    # Domain: digest that matches; tarball changed after digest was read; sidecar that is error
    #     page; no sidecar; and matching digest of compiler that answers other version.
    when defined(windows):
      # Gap: stub `curl` and toolchain are `sh` scripts, and knoller fetches nothing on Windows.
      skip()
    else:
      if platform(hostOS, hostCPU).len == 0:
        # Gap: nim-lang.org publishes no tarball for this host, so pin is built and not fetched.
        skip()
      else:
        const pin = "9.9.7"  #  Name version stub tarball serves.
        let path = getEnv("PATH")
        defer: putEnv("PATH", path)
        for (name, meanwhile, version, is_served) in [
          ("match", ":", pin, true),
          ("changed tarball", "echo x >> nim.tar.xz", pin, false),
          ("error page", "echo '<html>404</html>' > \"$2\"", pin, false),
          ("no sidecar", "exit 22", pin, false),
          ("other version", ":", "9.9.6", false),
        ]:
          checkpoint name
          let
            directory = createTempDir("knoller_", "_digest")
            cache = directory / "cache"
          defer: removeDir(directory)
          writeRelease(directory, pin, meanwhile, version)
          putEnv("PATH", directory / "tools" & PathSep & path)
          var bin: Option[string]
          let streams = captureStreams(proc () = bin = resolve(pin, Compiler(), cache))
          check bin == (if is_served: some(cache / pin / "bin") else: none(string))
          check dirExists(cache / pin) == is_served  # refused tree is not left in cache
          let refusal = case name
            of "changed tarball", "error page": "Digest of tarball does not match"
            of "no sidecar": "No digest published beside tarball"
            else: ""
          check refusal in streams.errors


  test "tree that other run finished meanwhile stays, whether fetch or build ends well or fails":
    # Case as found (reviews of #1665, 2026-12-24): fetch removed tree that served pin already.
    #   It did so where it ended well, then where its digest failed.
    #   Build raised `OSError` (Directory not empty) at `moveDir` there.
    # Domain: fetch of release and build of commit, each ending well and failing.
    when defined(windows):
      # Gap: stub tools and toolchain are `sh` scripts, and knoller fetches nothing on Windows.
      skip()
    else:
      let path = getEnv("PATH")
      defer: putEnv("PATH", path)
      for (pin, ending) in [
        ("9.9.7", ":"),
        ("9.9.7", "exit 22"),
        (COMMIT, ":"),
        (COMMIT, "exit 1"),
      ]:
        # Skip release where nim-lang.org publishes no tarball for this host, as it is built there.
        if not pin.isBuilt("") and platform(hostOS, hostCPU).len == 0: continue
        checkpoint pin & " " & ending
        let
          directory = createTempDir("knoller_", "_meanwhile")
          (cache, other) = (directory / "cache", directory / "other")
          meanwhile = "cp -R " & quoteShell(other / pin) & " " & cache.quoteShell & "; " & ending
        defer: removeDir(directory)
        writeToolchain(other, pin)
        writeFile(other / pin / "mark", "x\n")
        writeRelease(directory, pin, meanwhile)
        writeSource(directory, pin, meanwhile)
        putEnv("PATH", directory / "tools" & PathSep & path)
        var bin: Option[string]
        discard captureStreams(proc () = bin = resolve(pin, Compiler(), cache))
        check bin == some(cache / pin / "bin")
        check fileExists(cache / pin / "mark")  # tree of other run stands


  test "build replaces stale tree of pin in cache":
    # Domain: link to folder at pin, whose files stay; stale tree is as fetch meets it.
    when defined(windows):
      # Gap: stub `git` and toolchain are `sh` scripts, and knoller builds nothing on Windows.
      skip()
    else:
      let
        directory = createTempDir("knoller_", "_build")
        (cache, beside) = (directory / "cache", directory / "beside")
        path = getEnv("PATH")
      defer: removeDir(directory)
      createDir(cache)
      createDir(beside / "bin")
      writeFile(beside / "bin" / "nim", "junk\n")
      createSymlink(beside, cache / COMMIT)
      writeSource(directory, COMMIT, ":")
      putEnv("PATH", directory / "tools" & PathSep & path)
      defer: putEnv("PATH", path)
      var bin: Option[string]
      discard captureStreams(proc () = bin = resolve(COMMIT, Compiler(), cache))
      check bin == some(cache / COMMIT / "bin")
      check not symlinkExists(cache / COMMIT) and dirExists(cache / COMMIT)
      check readFile(beside / "bin" / "nim") == "junk\n"


  test "toolchains resolve each pin once: PATH where it serves, cache next, and failure held":
    when defined(windows):
      # Gap: stub toolchain is `sh` script, which Windows runs nowhere.
      #   So serving pin from cache is proven on POSIX alone.
      skip()
    else:
      let directory = createTempDir("knoller_", "_toolchains")
      defer: removeDir(directory)
      writeTools(directory / "tools")
      writeToolchain(directory / "cache", "9.9.9")
      let path = getEnv("PATH")
      putEnv("PATH", directory / "tools" & PathSep & path)
      defer: putEnv("PATH", path)
      var
        toolchains = initToolchains(directory / "cache", some(Compiler(version: "9.9.8")))
        bins: seq[Option[string]]
      let streams = captureStreams(proc () =
        for pin in ["9.9.8", "9.9.9", "0.0.1", "0.0.1"]: bins.add toolchains.binFor(pin)
      )
      check bins[0] == some("")  # compiler on PATH serves its own version
      check bins[1] == some(directory / "cache" / "9.9.9" / "bin")  # cache serves, no fetch
      check bins[2..3] == @[none(string), none(string)]  # nothing serves
      check streams.errors.count("== fetching Nim ") == 1  # failure held, never tried again
      check streams.output.len == 0


  test "prover of pin is parser of compiler serving it; pin nothing serves names itself":
    when defined(windows):
      # Gap: stub toolchain is `sh` script, which Windows runs nowhere.
      #   So prover of pin is proven on POSIX alone.
      #   Prover of `nim` on PATH runs on Windows (`test_command.nim`).
      skip()
    else:
      let directory = createTempDir("knoller_", "_provers")
      defer: removeDir(directory)
      writeTools(directory / "tools")
      writeToolchain(directory / "cache", "9.9.9")
      let path = getEnv("PATH")
      putEnv("PATH", directory / "tools" & PathSep & path)
      defer: putEnv("PATH", path)
      let provers =
        proversPin(initToolchains(directory / "cache", some(Compiler(version: "9.9.8"))))
      var provings: seq[Proving]
      let streams = captureStreams(proc () =
        for pin in ["9.9.9", "0.0.1"]: provings.add provers(pin)(@[GROUPED])
      )
      check provings[0].failure.len == 0 and provings[0].answers == @[@[9]]  # `@(x[0])` stays
      check provings[1].answers == @[newSeq[int]()]  # nothing proven
      check provings[1].failure ==
          "Parser proved no removal, since no compiler serves pin; got `0.0.1`."
      check streams.output.len == 0
