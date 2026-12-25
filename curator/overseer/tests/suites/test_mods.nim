## Hold each mod of Claude Code under `.claude/mods/` to its own tests, and its marks to our hooks.
##   Mod runs inside engine of `claude`, so that engine checks and tests it.
##     Release of engine arrives with no commit here.
##       So its verdict is asked only where branch changes mod, and no release turns `main` red.
##   Cost: runner of workflow holds no `claude`, so delegate who changes mod is only one who asks.
##   Cost: tests of mod stand on stand-in for engine, which takes call that live session refuses.
##     Record of `overseer` gives live run that holds rest.

{.experimental: "strictFuncs".}

import std/[os, osproc, sequtils, strutils, unittest]
import ../../src/[packages_node, transcripts]


const
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    ## Name root of repository.
  BASE = "origin/main"  ## Name branch that change of mod is read against.


proc foldersMod(): seq[string] =
  ## List folder of each mod.
  toSeq(walkDir(ROOT / DIRECTORY_MODS)).filterIt(it.kind == pcDir).mapIt(it.path)


proc isChanged(): bool =
  ## Decide whether branch or its working tree changes any mod.
  ##   Checkout with no `BASE` reads as changed, so doubt asks engine.
  let
    git = "git -C " & ROOT.quoteShell
    committed = execCmdEx(git & " diff --quiet " & BASE & "...HEAD -- " & DIRECTORY_MODS)
    pending = execCmdEx(git & " status --porcelain -- " & DIRECTORY_MODS)
  committed.exitCode != 0 or pending.output.strip.len > 0


func passes(output: string): int =
  ## Read count of tests that test kit of engine reports as passed, i.e. `24 pass`.
  for line in output.splitLines:
    let parts = line.splitWhitespace
    if parts.len == 2 and parts[1] == "pass" and parts[0].allCharsInSet(Digits):
      return parts[0].parseInt



suite "Mods":
  test "each mod passes check and tests of engine, where branch changes one":
    # Gap: no engine stands on runner of workflow, and no change needs its verdict.
    if findExe("claude").len == 0 or not isChanged(): skip()
    else:
      for folder in foldersMod():
        for verb in ["validate", "test"]:
          let (output, code) = execCmdEx("claude plugin " & verb & " " & folder.quoteShell)
          checkpoint(output)
          check code == 0
          if verb == "test": check output.passes > 0

  test "mod that compacts after sign-off reads marks that stop hook reads":
    let text = readFile(ROOT / DIRECTORY_MODS / "compact-after-sign-off/hooks/register.ts")
    for mark in [HEADING_SIGNOFF, LABEL_WORKING]: check ("= '" & mark & "'\n") in text
