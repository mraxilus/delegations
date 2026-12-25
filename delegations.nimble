# Package description of whole repository, so one `atlas use` imports each project by its name.
#   Hook writes module of each project into `build/packages`, which git ignores (Article II.1).
#     Folders name projects, so no list of them stands here, and no copy of code is committed.
#     Such module imports module it is named for, inside same clone, and exports it.
#     So each project of one program comes from one clone at one commit, and its types are one.
#   Rejected: package for each project, as `?subdir=` of Atlas names it.
#     Atlas 0.16.3 drops folder from path it writes, and installs one project of repository alone.
#     Two clones give two types of one name, and program that joins them fails to build.
#   Cost: `atlas --noexec` and `atlas rep` run no hook, so `atlas install` follows them.
#   Cost: version stays, and Atlas takes first commit that holds version as its release.
#     So importer names `#head`, or commit, after address.

import std/strutils

version = "0.1.0"
author = "Emmanuel M. Smith"
description = "Each project of delegations, importable by its name."
license = "Prosperity-3.0.0"
srcDir = "build/packages"

requires "nim >= 2.4.0"

after install:
  proc forward(folder, name: string) =
    ## Write module that imports module `name` of source folder, and exports it.
    let
      path = srcDir & "/" & name & ".nim"
      climb = "../".repeat(path.count('/'))
    mkDir path[0 ..< path.rfind('/')]
    path.writeFile("import " & climb & folder & "/" & name & " as source\nexport source\n")

  proc forwardWithin(folder, name: string) =
    ## Write module for each module below folder `name` of source folder.
    for file in listFiles(folder & "/" & name):
      if file.endsWith(".nim"): forward(folder, file[folder.len + 1 .. ^5])
    for inner in listDirs(folder & "/" & name): forwardWithin(folder, inner[folder.len + 1 .. ^1])

  # Clear modules of earlier install, since project may have left its folder since.
  if dirExists(srcDir): rmDir srcDir

  # Find each project by its folder, at depth its role gives.
  #   Copy of `directoriesProject` of `curator/overseer/src/layout.nim`, which script cannot import.
  var projects = listDirs("curator")
  for domain in listDirs("contributor"): projects.add listDirs(domain)
  for project in projects:
    let
      name = project[project.rfind('/') + 1 .. ^1]
      folder = project & "/src"
    if not fileExists(folder & "/" & name & ".nim"): continue  # No module has name of project.
    forward(folder, name)
    if dirExists(folder & "/" & name): forwardWithin(folder, name)
