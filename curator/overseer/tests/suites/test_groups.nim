## Replicate how one issue tracks each group of projects (COORDINATOR.md, Work that projects share).

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, tempfiles, unittest]
import ../../src/[findings, groups {.all.}]
from ../../src/lags import ADDRESS_REPOSITORY
import ./fixtures


const
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    ## Name root of repository.
  LOJBAN = ADDRESS_REPOSITORY & "/issues/1605"  ## Hold address of shared issue of one group.
  MODELS = ADDRESS_REPOSITORY & "/issues/2406"  ## Hold address of shared issue of other group.



suite "Groups":
  test "each group that list names is sub-issue of issue of all groups (row 78 of #1525)":
    # Domain: each set of both groups listed, against each set tracked.
    const sets = [newSeq[string](), @[LOJBAN], @[MODELS], @[LOJBAN, MODELS]]
    for listed in sets:
      for tracked in sets:
        let found = checkGroupsTracked(listed, tracked)
        checkpoint $listed & " against " & $tracked
        check found.mapIt(it.brief.split('`')[1]) == listed.filterIt(it notin tracked)
        check found.allIt("koch.tracked-group" in it.toLine)
    check checkGroupsTracked([LOJBAN & "#issuecomment-1"], [LOJBAN]).len == 0  # link to comment
    check checkGroupsTracked([LOJBAN], [LOJBAN & "0"]).len == 1  # longer number


  test "charter links issue that hook reads":
    # Text of charter names no number, so address alone carries it.
    check ("](" & ADDRESS_REPOSITORY & "/issues/" & $NUMBER_GROUPS & ")") in
      readFile(ROOT / "COORDINATOR.md")


  test "sub-issues come from `gh`, and read that fails or has no group reports none":
    let
      folder = createTempDir("delegations_", "_groups")
      path = getEnv("PATH")
    defer:
      putEnv("PATH", path)
      removeDir(folder)
    putEnv("PATH", folder & PathSep & path)
    proc stub(script: string) =
      ## Write program `gh` that runs script of shell.
      folder.writeInto("gh", "#!/bin/sh\n" & script & "\n")
      inclFilePermissions(folder / "gh", {fpUserExec})

    stub("echo \"$@\" >> " & (folder / "calls").quoteShell & "; echo '" & LOJBAN & "'")
    check folder.groupsUntracked([]).len == 0
    check not fileExists(folder / "calls")
    check folder.groupsUntracked([LOJBAN]).len == 0
    check folder.groupsUntracked([LOJBAN, MODELS]).len == 1
    check "issues/2407/sub_issues?per_page=100 --jq .[].html_url" in readFile(folder / "calls")
    stub("echo 'gh: Not Found (HTTP 404)'; exit 1")
    check folder.groupsUntracked([LOJBAN, MODELS]).len == 0
    stub("exit 0")
    check folder.groupsUntracked([LOJBAN]).len == 1  # issue with no sub-issue
