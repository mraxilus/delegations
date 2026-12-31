## Replicate write of `writes.nim` header.
##   File holds new text whole, or stays as it was where system refuses any part of write.
##   Limit on size of file refuses text itself (`fixtures_limits.nim`).
##   Linker of GNU wraps `fflush` and `fclose`, so each refuses alone, as library of Wine does.
##     Other process writes same file at wrapped `fflush`, so no case waits for race.
##   Four places of log that write so stand in `test_claims_log.nim` and `test_claims_prior.nim`.

{.experimental: "strictFuncs".}

import std/[options, os, posix, sequtils, strutils, tempfiles, unittest]
import ../../src/knower/writes
import ./fixtures_limits


type Call {.pure.} = enum  ## Define call of C library that test refuses.
  Flush, Close

var  #  Hold what wrapped library does for test that asks, since C reaches no local.
  CALL_REFUSED: Option[Call]  ## Name call that library refuses; none while no test asks.
  PATH_SHARED = ""  ## Name file that other process writes at next flush; empty while none asks.

{.passL: "-Wl,--wrap=fflush,--wrap=fclose".}

proc fflushReal(file: File): cint {.cdecl, importc: "__real_fflush".}
  ## Give system each byte held back.
proc fcloseReal(file: File): cint {.cdecl, importc: "__real_fclose".}
  ## Close file.

proc answer(call: Call, real: cint): cint =
  ## Answer as full disk does where test refuses call, else as library did.
  if CALL_REFUSED != some(call): return real
  errno = ENOSPC
  -1

proc writeOther(path: string) =
  ## Write text of other process over file at path, and wait until that process ends.
  let process = fork()
  doAssert process >= 0
  if process == 0:
    let code: cint = try: (writeWhole(path, "other"); 0) except IOError: 1
    exitnow code
  var status: cint
  doAssert waitpid(process, status, 0) == process
  doAssert WIFEXITED(status) and WEXITSTATUS(status) == 0

proc fflushWrapped(file: File): cint {.cdecl, exportc: "__wrap_fflush".} =
  ## Give system each byte held back, then answer as test asks.
  result = Call.Flush.answer(fflushReal(file))
  if PATH_SHARED.len > 0:
    let path = PATH_SHARED
    PATH_SHARED = ""  # Other process flushes too, and starts no third one.
    path.writeOther

proc fcloseWrapped(file: File): cint {.cdecl, exportc: "__wrap_fclose".} =
  ## Close file, then answer as test asks.
  Call.Close.answer(fcloseReal(file))


const LENGTHS = [0, 1, BLOCK - 1, BLOCK, BLOCK + 1, 3 * BLOCK - 1]
  ## List lengths of text: none, one byte, each side of block that library holds back, and more.


proc isAlone(path: string): bool =
  ## Decide whether folder of path holds that file alone, so no second file stays.
  toSeq(walkDir(path.parentDir)).mapIt(it.path) == @[path]



suite "Internal: Writes":
  test "file holds new text whole, whichever of both texts is longer, and new file too":
    for old in LENGTHS:
      for new in LENGTHS:
        let path = createTempDir("knower_", "_whole") / "a.txtpb"
        checkpoint $old & " to " & $new
        if old > 0: writeFile(path, repeat('o', old))  # absent where old length is 0
        writeWhole(path, repeat('n', new))
        check readFile(path) == repeat('n', new)
        check path.isAlone
        removeDir(path.parentDir)


  test "file stays as it was where system refuses any byte of text, and error names it":
    # Domain: each length under each limit, so refusal comes at write and at close.
    var count_refused = 0
    for length in LENGTHS:
      for limit in LENGTHS:
        let
          path = createTempDir("knower_", "_refused") / "a.txtpb"
          (old, new) = (repeat('o', 100), repeat('n', length))
        var refusal = ""
        checkpoint $length & " under " & $limit
        writeFile(path, old)
        limit.limited:
          try: writeWhole(path, new)
          except IOError as error: refusal = error.msg
        check (refusal.len > 0) == (length > limit)
        if refusal.len > 0:
          inc count_refused
          check "File too large" in refusal and refusal.endsWith("; got `" & path & "`.")
        check readFile(path) == (if refusal.len > 0: old else: new)
        check path.isAlone
        removeDir(path.parentDir)
    check count_refused == 15  # Each pair whose length is past its limit.


  test "file stays as it was where library names refusal at flush alone, or at close alone":
    for call in Call:
      for has_file in [false, true]:
        let path = createTempDir("knower_", "_answer") / "a.txtpb"
        var refusal = ""
        checkpoint $call & " " & $has_file
        if has_file: writeFile(path, "old")
        CALL_REFUSED = some(call)
        try: writeWhole(path, "new")
        except IOError as error: refusal = error.msg
        finally: CALL_REFUSED = none(Call)  # Else each later suite of program fails too.
        check "No space left on device" in refusal
        check toSeq(walkDir(path.parentDir)).len == ord(has_file)
        if has_file: check readFile(path) == "old"
        removeDir(path.parentDir)


  test "file holds one text whole where other process writes it at same time":
    # Case held (review, 2026-12-31): both processes took one name for second file.
    #   So one renamed file that other still wrote, and reader met part of its text.
    #   Domain: other process writes whole between text and rename of first one.
    let path = createTempDir("knower_", "_shared") / "a.txtpb"
    writeFile(path, "old")
    PATH_SHARED = path
    writeWhole(path, "new")
    check PATH_SHARED.len == 0  # Other process ran.
    check readFile(path) == "new"  # Last rename wins.
    check path.isAlone
    removeDir(path.parentDir)


  test "file stays as it was where its place refuses new name, or folder of it is absent":
    let
      root = createTempDir("knower_", "_place")
      folder = root / "folder"
    createDir(folder / "inner")  # rename over folder that holds something is refused
    expect IOError: writeWhole(folder, "new")
    check dirExists(folder / "inner") and folder.isAlone
    var refusal = ""
    try: writeWhole(root / "absent" / "a.txtpb", "new")
    except IOError as error: refusal = error.msg
    check "No such file or directory" in refusal  # Reason stands where file never opened too.
    check folder.isAlone
    removeDir(root)
