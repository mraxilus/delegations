## Replicate how pages of GitHub come through `gh`, side by side, and what failed read gives.

{.experimental: "strictFuncs".}

import std/[os, sequtils, tempfiles, unittest]
import ../../src/github
import ./fixtures



suite "GitHub":
  test "pages come in order of their addresses, and one that fails gives none":
    # Stub `gh` prints its address and query, and waits or fails where address says so.
    let
      folder = createTempDir("delegations_", "_github")
      path = getEnv("PATH")
    defer:
      putEnv("PATH", path)
      removeDir(folder)
    putEnv("PATH", folder & PathSep & path)
    folder.writeInto("gh", "#!/bin/sh\ncase \"$2\" in\n" &
      "  *slow*) sleep 0.2 ;;\n  *late*) exec sleep 600 ;;\n" &
      "  *lost*) echo \"gone: $2\"; exit 4 ;;\n  *mute*) exit 5 ;;\nesac\n" &
      "echo \"$1 $2 $3 $4\"\n")
    inclFilePermissions(folder / "gh", {fpUserExec})

    # Slow page first shows order of addresses, and not of arrival.
    for addresses in [newSeq[string](), @["a"], @["slow", "b"], @["it's", "c d", "slow"]]:
      let read = readPages(folder, addresses, ".[] | .id")
      checkpoint $addresses
      check read.failure.len == 0
      check read.pages == addresses.mapIt("api " & it & " --jq .[] | .id\n")

    for (addresses, failure) in {
      @["lost"]: "exit 4 of `gh`: gone: lost",
      @["a", "lost"]: "exit 4 of `gh`: gone: lost",
      @["mute", "lost"]: "exit 5 of `gh`: ",  # first failure stands
    }:
      let read = readPages(folder, addresses, ".")
      check read.pages.len == 0 and read.failure == failure

    # Stop program that never answers.
    let read = readPages(folder, ["late"], ".", milliseconds = 1)
    check read.pages.len == 0 and read.failure.len > 0
