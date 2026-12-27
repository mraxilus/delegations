## Hold package of whole repository: one `atlas use` imports each project (`delegations.nimble`).
##   Suite runs hook of that file over this tree, as Atlas runs it, then compiles importers.
##     Atlas itself is not run, since it reads commit and suite reads tree.
##     Run by hand against GitHub is in `PROVENANCE.md`, Package of repository.
##   Project whose lock lags sibling of this tree can fail to build with it (GUIDE.md, How to add
##       dependency).
##     Its own suite builds it with commit of its lock, so here it skips by name.
##   Hook writes into `build/packages`, which git ignores.

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, osproc, sequtils, strutils, tempfiles, unittest]
import ../../src/[lags, layout, tree]


const  #  Hold paths of package, and projects that need package of other repository.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    ## Name checkout suite reads, which holds package file.
  PACKAGES = ROOT / "build/packages"  ## Name folder that hook writes and importers search.
  FLOOR_MODULES = 150  ## Count modules that hook writes at least, over all projects.
  NAMES_NEEDING = ["pga_benchmark", "pga_visualiser"]
    ## List projects whose umbrella imports `pga`, which `replications` on GitLab holds.
  HOOK = """
template after(name, body: untyped) =
  when astToStr(name) == "install": body
var version, author, description, license, srcDir: string
proc requires(names: varargs[string]) = discard
include "$1"
"""
    ## Hold script Atlas runs hook through, cut to names that package file sets
    ##   (`InstallHookTemplate` of `src/runners.nim`, Atlas 0.16.3).


proc run(arguments: openArray[string]): tuple[output: string, exitCode: int] =
  ## Run compiler of this suite at root of checkout, and read what it prints.
  execCmdEx(
    quoteShellCommand(@[getCurrentCompilerExe()] & @arguments), workingDir = ROOT
  )


proc checked(source, folder: string): tuple[output: string, exitCode: int] =
  ## Check program of source, in folder outside checkout, with path that Atlas writes for it.
  ##   No configuration of project here reaches it, as none reaches importer elsewhere.
  let path = folder / "importer.nim"
  writeFile(path, source)
  run(["check", "--hints:off", "--warnings:off", "--noNimblePath", "--path:" & PACKAGES, path])



suite "Package of repository":
  let folder = createTempDir("package_", "")
  writeFile(folder / "hook.nims", HOOK % [ROOT / "delegations.nimble"])

  # Leave module of project that is gone, which earlier install wrote.
  createDir(PACKAGES)
  writeFile(PACKAGES / "gone.nim", "import ../../curator/gone/src/gone as source\n")
  let
    (output, code) = run(["e", "--hints:off", folder / "hook.nims"])
    names = ROOT.readTree.directoriesProject.mapIt(it.lastPathPart)
    held = names.filterIt(fileExists(PACKAGES / it & ".nim"))
    lagging = ROOT.readLags("HEAD").filterIt(it.count != some(0))
      .mapIt(it.locked.lock.parentDir.lastPathPart).deduplicate
      # Commit that git lacks, as in shallow checkout, counts as lag, since nothing shows it.


  test "hook writes module for each project, for each module below it, and leaves no other":
    # Each project gives module of its name, then each module below folder of that name.
    checkpoint output
    check code == 0
    check names.filterIt(it notin held) == @["wayfarer"]  # none of its modules has its name
    var expected: seq[string]
    for directory in ROOT.readTree.directoriesProject:
      let (source, name) = (ROOT / directory / "src", directory.lastPathPart)
      if name notin held: continue
      expected.add name & ".nim"
      for path in walkDirRec(source / name, relative = true):
        if path.endsWith(".nim"): expected.add name / path
    let written = toSeq(walkDirRec(PACKAGES, relative = true))
    check written.sorted == expected.sorted
    check written.len >= FLOOR_MODULES and written.anyIt(it.count(DirSep) >= 2)  # nested among them


  test "one program imports each project that lags no sibling, and only `pga` is missing from two":
    let (found, code) = checked(
      "import " & held.filterIt(it notin @NAMES_NEEDING & lagging).join(", ") & "\n", folder
    )
    checkpoint found
    check code == 0
    for name in NAMES_NEEDING:
      let (found, code) = checked("import " & name & "\n", folder)
      check code != 0 and "cannot open file: pga" in found


  test "one program imports each project that lags sibling, or run names each one that cannot":
    # Case as found on 2026-12-27: `ricysoho` changed its public form, and two projects that pin
    #   it had not moved their locks yet. So this suite failed on each branch of checker.
    let names = lagging.filterIt(it notin NAMES_NEEDING)
    if names.len > 0:
      let (found, code) = checked("import " & names.join(", ") & "\n", folder)
      if code != 0:
        # Name each one, since program where each builds alone shows clash of two projects.
        checkpoint found
        let failing = names.filterIt(checked("import " & it & "\n", folder).exitCode != 0)
        check failing.len > 0
        if failing.len > 0:  # Skip would hide check that failed.
          echo "Lags sibling, and does not build with it at this commit: ", failing.join(", ")
          skip()


  test "type of project is one, whether importer or sibling names it":
    # Case as found on 2026-12-22: knoller of one clone gave `Notice` that crier of other refused.
    let (found, code) = checked("import crier, knoller\n" &
      "echo Report(path: \"a.nim\", line: 1).toNotice.render(Form.Line)\n", folder)
    checkpoint found
    check code == 0


  removeDir(folder)
