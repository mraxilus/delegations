discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
"""
## Hold that this project names digest of charter that it last ported; charter moved since fails.
##
##   Digest is FNV-1a 64-bit over `DOCUMENTS_CHARTER` whole and in order, CR removed, NUL between
##     documents, as 16 lowercase hex digits, as `digest` of `curator/audit/src/provenance.nim`.
##   Each document is root file that core or style draws from. Sections of process count, since
##     core carries several of them, so digest moves where stamp does not.
##   Cost: suite runs only where code of this project changes (`plan.nim`), so branch that changes
##     charter alone passes it; audit alone reaches that branch (Open questions).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unittest]


const
  DIGEST_PORTED = "bebf68ca97b9c1ef"
    ## Name digest of charter that core and styles last ported; move it after each port.
  DOCUMENTS_CHARTER = [
    "CONSTITUTION.md", "STYLE.md", "CONTRIBUTOR.md", "EXAMPLES.md", "GUIDE.md", "AGENTS.md",
    "GLOSSARY.md",
  ]
    ## Name each root file that core or style draws from, in order of digest.
  FNV_OFFSET = 0xcbf29ce484222325'u64  ## Seed digest, i.e. offset basis of FNV-1a 64-bit.
  FNV_PRIME = 0x100000001b3'u64  ## Multiply digest by prime of FNV-1a 64-bit after each byte.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir
    ## Locate root of repository, three folders above `tests`.

# Digest charter as it stands in this tree.
const DIGEST_CHARTER = block:
  var digest = FNV_OFFSET
  for k, name in DOCUMENTS_CHARTER:
    if k > 0: digest = (digest xor 0'u64) * FNV_PRIME
    for c in staticRead(ROOT / name):
      if c != '\r': digest = (digest xor uint64(ord(c))) * FNV_PRIME
  digest.toHex(16).toLowerAscii



suite "Internal: distilled charter":
  test "core names digest of charter as it stands":
    check DIGEST_PORTED == DIGEST_CHARTER  # read diff of charter, port it, then move digest
