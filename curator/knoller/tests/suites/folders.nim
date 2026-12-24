## Write package that suite drives into its folder, and let git track it.
##   Suites share these, so each fact of set-up stands once (Article II.9).
##   Module holds no suite, so its name opens without `test_` and no run imports it alone.

{.experimental: "strictFuncs".}

import std/[os, osproc]


proc writeTree*(root: string, files: openArray[(string, string)]) =
  ## Write each file under root, path then text, creating its directory.
  for (path, text) in files:
    createDir((root / path).parentDir)
    writeFile(root / path, text)


proc trackTree*(root: string, folder = "") =
  ## Make folder repository of git, and track files of `folder` under it, or every file.
  ##   Git that fails stops test, since each run of knoller lists files through it.
  let git = "git -C " & root.quoteShell & " "
  doAssert execCmd(git & "init -q") == 0
  doAssert execCmd(git & "add -A " & folder) == 0
