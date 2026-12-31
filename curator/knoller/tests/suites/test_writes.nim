## Replicate write of `writes.nim` header.
##   Text of each run stands whole on disk, or each file is as it was where system refuses room.
##   File keeps its links and rights, since it is written in place.
##   Limit of system on size of file stands in for full disk.
##     System refuses bytes past either one alike, and limit needs no disk of its own.
##   Command line that writes so stands in `test_command.nim`.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, tempfiles, unittest]
import ../../src/knoller/writes

when not defined(windows):
  import std/posix

  let RLIMIT_FSIZE {.importc, header: "<sys/resource.h>".}: cint
    ## Name limit on size of each file that process writes.

const SIZES = [0, 1, 4095, 4096, 4097, 12_000]
  ## List lengths of text: none, one byte, both sides of block that C library holds back, and more.


proc written(root: string, texts: openArray[string]): seq[(string, string)] =
  ## Write file of each text under root, and list path and text of each.
  for k, text in texts:
    result.add (root / $k & ".nim", text)
    writeFile(result[^1][0], text)


proc isStanding(files: openArray[(string, string)]): bool =
  ## Decide whether each file holds its text, whole.
  files.allIt(readFile(it[0]) == it[1])


when not defined(windows):
  proc writeLimited(files: openArray[(string, string)], limit: int): string =
    ## Write files while system refuses each byte of file past `limit`.
    ##   Signal that would end process then is ignored, so each call answers with its error.
    var was, limited: RLimit
    doAssert getrlimit(RLIMIT_FSIZE, was) == 0
    let handler = signal(SIGXFSZ, SIG_IGN)
    limited = was
    limited.rlim_cur = limit
    doAssert setrlimit(RLIMIT_FSIZE, limited) == 0
    result = writeFiles(files)
    doAssert setrlimit(RLIMIT_FSIZE, was) == 0
    discard signal(SIGXFSZ, handler)



suite "Internal: Writes":
  test "file holds new text whole, whichever of both texts is longer":
    let root = createTempDir("knoller_", "_writes")
    defer: removeDir(root)
    for old in SIZES:
      for new in SIZES:
        checkpoint $old & " to " & $new
        discard root.written([repeat('a', old), repeat('b', old)])
        let files = [(root / "0.nim", repeat('c', new)), (root / "1.nim", repeat('d', new))]
        check writeFiles(files) == ""
        check files.isStanding
    check writeFiles([]) == ""


  test "file that system refuses leaves each file of run as it was":
    # Case held (`f.nim`, 2026-12-31): file of 4,092 bytes on full disk took 4,096 of 4,594 bytes.
    #   `writeFile` gave no error, so run said `fixed` and lost last 498 bytes.
    # Domain: refused file first, between and last, beside files that grow, shrink and stay.
    when defined(windows): skip()  # Gap: Windows holds no limit on size of file.
    else:
      let root = createTempDir("knoller_", "_refused")
      defer: removeDir(root)
      for place in 0..3:
        let olds = root.written([repeat('a', 10), repeat('b', 3000), repeat('c', 50)])
        let
          news = [repeat('d', 20), repeat('e', 100), repeat('f', 50)]
          grown = root / "grown.nim"
        var files = toSeq(0..olds.high).mapIt((olds[it][0], news[it]))
        writeFile(grown, repeat('g', 4092))
        files.insert((grown, repeat('h', 4594)), place)
        let refusal = files.writeLimited(4096)
        checkpoint refusal
        check refusal.startsWith("System refuses file, so run writes none (")
        check refusal.endsWith("; got `" & grown & "`.")
        check olds.isStanding
        check readFile(grown) == repeat('g', 4092)
        check writeFiles(files) == ""  # Same run writes each file, once system gives room.
        check files.isStanding


  test "absent file refuses run before any file changes":
    let root = createTempDir("knoller_", "_absent")
    defer: removeDir(root)
    let olds = root.written(["one", "two"])
    check writeFiles([(olds[0][0], "longer"), (root / "absent.nim", "x")]).endsWith(
      "; got `" & root / "absent.nim" & "`."
    )
    check olds.isStanding
    check not fileExists(root / "absent.nim")


  test "file keeps its links and its rights":
    when defined(windows): skip()  # Gap: Windows makes link for administrator alone.
    else:
      let root = createTempDir("knoller_", "_links")
      defer: removeDir(root)
      let
        files = root.written(["old"])
        link = root / "link.nim"
        name = root / "name.nim"
        rights = {fpUserExec, fpUserRead, fpUserWrite}
      createSymlink(files[0][0], link)
      createHardlink(files[0][0], name)
      files[0][0].setFilePermissions(rights)
      check writeFiles([(link, "new text")]) == ""
      check symlinkExists(link)
      check readFile(name) == "new text"
      check files[0][0].getFilePermissions == rights


  test "file that system refuses over its old bytes, or to cut back, is named with what it holds":
    skip()  # Gap: only disk that copies on write, or that fails, refuses so, and none stands here.
