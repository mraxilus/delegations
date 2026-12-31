## Hold limit of system on size of each file, which stands in for full disk.
##   System refuses bytes past either one alike, and limit needs no disk of its own.
##     So suite runs with no right to mount one.
##   Standard error writes to `/dev/full` meanwhile, as log of hook on same disk.
##     So suite drives that case too, whatever its own output goes to.
##   By hand on 2026-12-31, disk of 64 KB with two free blocks cut log as limit does (#2138).
##   Cost: programs that body starts take limit too, as git does.
##     So case that runs git takes limit of one block at least, past each file that git writes.

{.experimental: "strictFuncs".}

import std/posix


const BLOCK* = 4096  ## Count bytes that C library holds back, and gives system at close.

let RLIMIT_FSIZE {.importc, header: "<sys/resource.h>".}: cint
  ## Name limit on size of each file that process writes.


func limitSilent*(length: int): int =
  ## Find limit under which `writeFile` cuts text of `length` bytes and gives no error.
  ##   Library gives system each whole block at once, and holds rest back until close.
  ##     So system refuses that rest alone, in answer that `writeFile` drops (STYLE.md §7).
  ##   Text of whole blocks leaves no rest, and `writeFile` gives error there, so it is refused.
  doAssert length mod BLOCK != 0, "Text must leave rest past its last block; got `" & $length &
    "` bytes."
  length div BLOCK * BLOCK


template limited*(bytes: int, body: untyped) =
  ## Run body while system refuses each byte of file past `bytes`, and each of standard error.
  ##   Signal that would end process then is ignored, so each call answers with its error.
  let
    full = posix.open("/dev/full", O_WRONLY)
    errors = dup(STDERR_FILENO)
  doAssert full >= 0 and errors >= 0 and dup2(full, STDERR_FILENO) >= 0
  var was, during: RLimit
  doAssert getrlimit(RLIMIT_FSIZE, was) == 0
  during = was
  during.rlim_cur = bytes
  let handler = signal(SIGXFSZ, SIG_IGN)
  doAssert setrlimit(RLIMIT_FSIZE, during) == 0
  try: body
  finally:
    doAssert setrlimit(RLIMIT_FSIZE, was) == 0
    discard signal(SIGXFSZ, handler)
    doAssert dup2(errors, STDERR_FILENO) >= 0 and close(errors) == 0 and close(full) == 0
