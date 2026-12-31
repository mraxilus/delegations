## Hold that build script runs before Atlas restores any package, as `koch list-packages` runs it.
##   Regression of CI job 132944576548, as found on 2026-11-15.
##   `koch list-packages` printed nothing, and stub stopped at `test_exchanges.nim:449` with
##       `/bin/sh: 1: protoc: not found`.
##   CI installs each package that `system` prints before it restores `dependencies/`
##       (`.github/workflows/check.yml`).
##   Build script that does not compile there prints none.
##   Copy of project without `dependencies/` stands in for that checkout.
##   Relative import into clone resolves wherever clone stands.
##   So compile in project itself proves nothing.
##   Cost: copy, compile and run of build script took 1.30 s to 1.53 s, three runs on 2026-11-15.
##   It stands against 94.72 s for whole stub.

{.experimental: "strictFuncs".}

import std/[os, osproc, random, sequtils, strutils, unittest]

from ../../tools/build {.all.} import SYSTEM


const  #  Locate project, and fix files, packages and names of laws of build.
  DIRECTORY_PROJECT = currentSourcePath().parentDir.parentDir.parentDir
    ## Hold folder of this project, two above `tests/suites/`.
  PATHS_COPIED = ["app", "src", "tools", "atlas.config", "atlas.lock", "nim.cfg"]
    ## Hold entries of checkout build script may read beside nimble file; `dependencies/` is not.
  PATH_NIM = getCurrentCompilerExe()
    ## Hold compiler that builds this suite, which runs build script too.
  FLOOR_PACKAGES = 6  ## Bound from below packages `system` prints: 6 printed on 2026-11-15.
  SEED_NAMES = 939  ## Hold seed of names of project folder that copy is tried under.
  COUNT_NAMES_SEEDED = 32  ## Count seeded names tried beside old name and new one.
  LENGTH_NAME_MAX = 16  ## Bound length of seeded name, first letter included.
  CHARS_NAME = {'a'..'z', '0'..'9', '_'}  ## Hold characters of seeded name past first letter.


proc nameFolder(rng: var Rand): string =
  ## Draw name of project folder of form `[a-z][a-z0-9_]*`, as audit takes it.
  result.add rng.sample({'a'..'z'})
  for _ in 2..rng.rand(1..LENGTH_NAME_MAX): result.add rng.sample(CHARS_NAME)


func pathsCopied(directory: string): seq[string] =
  ## Read each entry that build script may read in project whose folder is `directory`.
  ##   Nimble file takes name of folder, so move of folder renames it, and copy follows.
  @PATHS_COPIED & (directory.lastPathPart & ".nimble")


proc copyProject(source, target: string) =
  ## Copy each entry that build script may read from project in `source` into `target`.
  for path in pathsCopied(source):
    if dirExists(source / path):
      copyDir(source / path, target / path)
    else:
      createDir(target)
      copyFile(source / path, target / path)



suite "Build script before restore of packages":
  test "Build script prints each system package in copy of project that holds no package":
    let
      directory = getTempDir() / ("rictadni_build_script_" & $getCurrentProcessId())
      cache = directory / "nimcache"
    removeDir(directory)
    copyProject(DIRECTORY_PROJECT, directory)
    let (output, code) = execCmdEx(
      quoteShell(PATH_NIM) & " r --hints:off --nimcache:" & quoteShell(cache) &
      " tools/build.nim system",
      options = {poUsePath},
      workingDir = directory,
    )
    removeDir(directory)
    checkpoint "printed: " & output
    let printed = output.splitLines.filterIt(it.len > 0)
    check code == 0
    check printed == SYSTEM.mapIt(it[0])
    check printed.len >= FLOOR_PACKAGES
    check "protobuf-compiler" in printed


  test "Copy holds nimble file of project under each folder name, as move gives":
    #  Guard against regression of #939, as found on 2026-11-15.
    #    On branch that moves this folder to `contributor/bangu/rictadni`, copy stopped with
    #        `OSError: No such file or directory: …/rictadni/lojban_tagger.nimble`.
    #    Domain: old name, new name, and seeded names of form `[a-z][a-z0-9_]*`.
    var
      rng = initRand(SEED_NAMES)
      names = @["lojban_tagger", "rictadni"]
      missing: seq[string]
    for _ in 1..COUNT_NAMES_SEEDED: names.add rng.nameFolder
    let root = getTempDir() / ("rictadni_folders_" & $getCurrentProcessId())
    removeDir(root)
    for name in names:
      let (source, target) = (root / "source" / name, root / "target" / name)
      for path in ["app", "src", "tools"]: createDir(source / path)
      for path in ["atlas.config", "atlas.lock", "nim.cfg", name & ".nimble"]:
        writeFile(source / path, "")
      try:
        copyProject(source, target)
        if not fileExists(target / (name & ".nimble")): missing.add name
      except OSError as error:
        missing.add name & ": " & error.msg
    removeDir(root)
    checkpoint "missing: " & missing.join(", ")
    check names.len == 2 + COUNT_NAMES_SEEDED
    check missing.len == 0
