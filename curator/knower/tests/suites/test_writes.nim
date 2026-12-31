## Replicate write of `writes.nim` header.
##   File holds new text whole, or stays as it was where system refuses any part of write.
##   Limit on size of file refuses text itself (`fixtures_limits.nim`).
##   Linker of GNU wraps `fflush` and `fclose`, so each refuses alone, as library of Wine does.
##   Four places of log that write so stand in `test_claims_log.nim` and `test_claims_prior.nim`.

{.experimental: "strictFuncs".}

import std/[options, os, posix, sequtils, strutils, tempfiles, unittest]
import ../../src/knower/writes
import ./fixtures_limits


type Call {.pure.} = enum  ## Define call of C library that test refuses.
  Flush, Close

var CALL_REFUSED: Option[Call]
  ## Hold call that wrapped library refuses, none while no test asks; C reaches no local.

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

proc fflushWrapped(file: File): cint {.cdecl, exportc: "__wrap_fflush".} =
  ## Give system each byte held back, then answer as test asks.
  Call.Flush.answer(fflushReal(file))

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
        CALL_REFUSED = none(Call)
        check "No space left on device" in refusal
        check toSeq(walkDir(path.parentDir)).len == ord(has_file)
        if has_file: check readFile(path) == "old"
        removeDir(path.parentDir)


  test "file stays as it was where its place refuses new name, or folder of it is absent":
    let
      root = createTempDir("knower_", "_place")
      folder = root / "folder"
    createDir(folder / "inner")  # rename over folder that holds something is refused
    expect IOError: writeWhole(folder, "new")
    check dirExists(folder / "inner") and folder.isAlone
    expect IOError: writeWhole(root / "absent" / "a.txtpb", "new")
    check folder.isAlone
    removeDir(root)
