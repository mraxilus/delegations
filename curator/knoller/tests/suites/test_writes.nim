## Replicate write of `writes.nim` header.
##   Text of each run stands whole on disk, or each file is as it was where system refuses room.
##   File keeps its links and rights, since it is written in place.
##   Limit of system on size of file stands in for full disk.
##     System refuses bytes past either one alike, and limit needs no disk of its own.
##   Command line that writes so stands in `test_command.nim`.

{.experimental: "strictFuncs".}

import std/[os, oserrors, sequtils, strutils, tempfiles, unittest]
import ../../src/knoller/writes

when not defined(windows):
  import std/posix

  let RLIMIT_FSIZE {.importc, header: "<sys/resource.h>".}: cint
    ## Name limit on size of each file that process writes.

when defined(linux):
  type
    Call {.pure.} = enum  ## Define call of C library that test refuses.
      Write, Flush, Cut, Close
    Refused = tuple  ## Define which call is refused, and at which of its turns.
      call: Call
      turn: int  ## Count turns until call is refused; zero or less once it was.
      is_every_later: bool  ## Tell whether each later turn of call is refused too.
      is_armed: bool  ## Tell whether test runs, so that no other write is refused.

  var CALL_REFUSED: Refused  ## Hold call that wrapped library refuses, since C reaches no local.

  {.passL: "-Wl,--wrap=fwrite,--wrap=fflush,--wrap=ftruncate,--wrap=fclose".}

  proc isRefused(call: Call): bool =
    ## Count turn of call, and decide whether system refuses it, as disk that is full.
    if not CALL_REFUSED.is_armed or CALL_REFUSED.call != call: return false
    dec CALL_REFUSED.turn
    result = CALL_REFUSED.turn == 0 or (CALL_REFUSED.is_every_later and CALL_REFUSED.turn < 0)
    if result: errno = ENOSPC

  proc fwriteReal(bytes: pointer; size, count: csize_t; file: File): csize_t {.
    cdecl, importc: "__real_fwrite"
  .}
    ## Give bytes to C library.
  proc fflushReal(file: File): cint {.cdecl, importc: "__real_fflush".}
    ## Give system each byte held back.
  proc ftruncateReal(file: cint, length: Off): cint {.cdecl, importc: "__real_ftruncate".}
    ## Cut file to length.
  proc fcloseReal(file: File): cint {.cdecl, importc: "__real_fclose".}
    ## Close file.

  proc fwriteWrapped(bytes: pointer; size, count: csize_t; file: File): csize_t {.
    cdecl, exportc: "__wrap_fwrite"
  .} =
    ## Give half of bytes to C library where call is refused, and all of them elsewhere.
    if Call.Write.isRefused: fwriteReal(bytes, size, count div 2, file)
    else: fwriteReal(bytes, size, count, file)

  proc fflushWrapped(file: File): cint {.cdecl, exportc: "__wrap_fflush".} =
    ## Answer other than 0 where call is refused.
    let answer = fflushReal(file)
    if Call.Flush.isRefused: -1 else: answer

  proc ftruncateWrapped(file: cint, length: Off): cint {.cdecl, exportc: "__wrap_ftruncate".} =
    ## Cut nothing where call is refused.
    if Call.Cut.isRefused: -1 else: ftruncateReal(file, length)

  proc fcloseWrapped(file: File): cint {.cdecl, exportc: "__wrap_fclose".} =
    ## Close file, and answer other than 0 where call is refused.
    let answer = fcloseReal(file)
    if Call.Close.isRefused: -1 else: answer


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
        check refusal == "System refuses file, so run writes none (File too large); got `" & grown &
            "`."
        check olds.isStanding
        check readFile(grown) == repeat('g', 4092)
        check writeFiles(files) == ""  # Same run writes each file, once system gives room.
        check files.isStanding


  test "file that is absent, or that nobody can write, refuses run before any file changes":
    let root = createTempDir("knoller_", "_absent")
    defer: removeDir(root)
    let olds = root.written(["one", "two"])
    createDir(root / "folder")
    for (name, reason) in {"absent.nim": osErrorMsg(OSErrorCode(2)), "folder": ""}:
      let refusal = writeFiles([(olds[0][0], "longer"), (root / name, "x"), (olds[1][0], "more")])
      checkpoint refusal
      check refusal.startsWith("System refuses file, so run writes none (" & reason)
      check refusal.endsWith("; got `" & root / name & "`.")
      check olds.isStanding
    check not fileExists(root / "absent.nim")


  test "file that two paths name is written once, and refused where they give it two texts":
    # Case held (review, 2026-12-31): file of 100 bytes given texts of 50 and of 200 bytes.
    #   Cut to first text took end of second away, and run said nothing.
    when defined(windows): skip()  # Gap: Windows makes link for administrator alone.
    else:
      let root = createTempDir("knoller_", "_twice")
      defer: removeDir(root)
      let
        olds = root.written([repeat('o', 100), "other"])
        (path, name, link) = (olds[0][0], root / "name.nim", root / "link.nim")
      createHardlink(path, name)
      createSymlink(path, link)
      for other in [path, name, link]:
        check writeFiles([(olds[1][0], "x"), (path, repeat('s', 50)), (other, repeat('l', 200))]) ==
          "Two paths give one file two texts, so run writes none; got `" & other & "`."
        check olds.isStanding
      check writeFiles([(path, repeat('l', 200)), (name, repeat('l', 200))]) == ""
      check readFile(path) == repeat('l', 200)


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


  test "run that system refuses a second time names each file that can hold part of both texts":
    # Case held (review, 2026-12-31): refusal named one file of three that stayed too long.
    # Domain: each call that writes, cuts or closes, refused at each of its turns.
    when not defined(linux): skip()  # Gap: linker of GNU alone wraps call of C library.
    else:
      let root = createTempDir("knoller_", "_again")
      defer: removeDir(root)
      var count_refused = 0
      for call in Call:
        for turn in 1..12:
          for is_every_later in [false, true]:
            let
              olds = root.written([repeat('a', 10), repeat('b', 30), repeat('c', 10), "same"])
              news = @[repeat('d', 14), repeat('e', 20), repeat('f', 12), "same"]
              files = toSeq(0..olds.high).mapIt((olds[it][0], news[it]))
            CALL_REFUSED = (call: call, turn: turn, is_every_later: is_every_later, is_armed: true)
            let refusal = writeFiles(files)
            CALL_REFUSED.is_armed = false
            checkpoint $call & " " & $turn & " " & $is_every_later & ": " & refusal
            if refusal.len == 0:
              check files.isStanding
              check CALL_REFUSED.turn > 0  # No call was refused.
              continue
            inc count_refused

            # Each file is whole, old or new, or refusal names it.
            for k, (path, old) in olds:
              let text = readFile(path)
              check text in [old, news[k]] or "`" & path & "`" in refusal.splitLines[^1]
            if "so run writes none" in refusal and refusal.splitLines.len == 1:
              check olds.isStanding
      check count_refused > 40  # Floor holds law from passing over runs that nothing refused.
