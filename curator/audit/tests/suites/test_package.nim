## Hold package of whole repository: one `atlas use` imports each project (`delegations.nimble`).
##   Suite runs hook of that file over this tree, as Atlas runs it, then compiles importers.
##     Atlas itself is not run, since it reads commit and suite reads tree.
##     Run by hand against GitHub is in `PROVENANCE.md`, Package of repository.
##   Hook writes into `build/packages`, which git ignores.

{.experimental: "strictFuncs".}

import std/[os, osproc, sequtils, strutils, tempfiles, unittest]
import ../../src/[layout, tree]


const  #  Hold paths of package, and projects that need package of other repository.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    ## Name checkout suite reads, which holds package file.
  PACKAGES = ROOT / "build/packages"  ## Name folder that hook writes and importers search.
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
  removeDir(PACKAGES)
  let
    (output, code) = run(["e", "--hints:off", folder / "hook.nims"])
    names = ROOT.readTree.directoriesProject.mapIt(it.lastPathPart)
    held = names.filterIt(fileExists(PACKAGES / it & ".nim"))


  test "hook writes module for each project that holds one, and for each module below it":
    checkpoint output
    check code == 0
    check names.filterIt(it notin held) == @["portable_charter"]  # charter holds no module
    for path in ["knoller/pins.nim", "ricysoho.nim", "assayer/command.nim"]:
      check fileExists(PACKAGES / path)


  test "one program imports each project, and only `pga` is missing from two":
    let (found, code) = checked(
      "import " & held.filterIt(it notin NAMES_NEEDING).join(", ") & "\n", folder
    )
    checkpoint found
    check code == 0
    for name in NAMES_NEEDING:
      let (found, code) = checked("import " & name & "\n", folder)
      check code != 0 and "cannot open file: pga" in found


  test "type of project is one, whether importer or sibling names it":
    # Case as found on 2026-12-22: knoller of one clone gave `Notice` that crier of other refused.
    let (found, code) = checked("import crier, knoller\n" &
      "echo Report(path: \"a.nim\", line: 1).toNotice.render(Form.Line)\n", folder)
    checkpoint found
    check code == 0


  removeDir(folder)
