## Hold each project buildable beside rest of tree, as importer of repository builds it.
##   Install hook of `delegations.nimble` writes modules of each project into `build/packages`.
##     Check runs that hook over tree, then compiles one program for each project.
##       Program imports umbrella of project, then each module below it, as importer can.
##     So project that lags sibling meets it as tree holds it, and never as its lock pins it.
##   Finding lies in project that breaks, at first place compiler names for its first error.
##     So it fails branch of that project alone, and each other branch lists it (`scope.nim`).
##     Architect ruled so on D1 of #1939, since delegate of project is one who can repair it.
##   Compiler reads import before module that names it, so first error is cause.
##     It names each place that instantiates generic or template before error inside.
##       So error in generic of sibling is finding of project that calls it wrongly.
##       Error in sibling with no such place is finding of sibling, whoever imports it.
##     Project that breaks through other one repeats finding of that one, and repeat drops.
##   Project whose source imports package of other repository is left out.
##     Compiler stops at that import, and lock of project names such package.
##     Import of project of this repository is never such package, though folder is gone.
##
##   Rejected: verdict from one program that imports every project.
##     Compiler crashed on one such program with errors, and named no project after that one.
##     `test_package.nim` keeps program of each project that builds, so clash of two still fails.
##   Cost: fault hidden behind first error shows once that one is repaired.
##   Cost: module for JavaScript stops read, so it and each module after it go unread.
##     Umbrella comes first, so it is always read.
##   Cost: fault of project left out goes unread here.
##   Cost: compiler is checker's, as for `check-types`, whatever project pins.
##   Cost: every project compiles on each run, on each core of machine at once.
##     `PROVENANCE.md`, Package of repository, gives time.

{.experimental: "strictFuncs".}

import std/[algorithm, os, osproc, sequtils, strutils, tempfiles]
from ../../knoller/src/knoller import FILE_LOCK
import ./[findings, lags, layout, projects]


const  #  Locate what hook writes, and spell what compiler reads and prints.
  DIRECTORY_PACKAGES* = "build/packages"  ## Name folder that hook writes and importers search.
  HOOK = """
template after(name, body: untyped) =
  when astToStr(name) == "install": body
var version, author, description, license, srcDir: string
proc requires(names: varargs[string]) = discard
include "$1"
"""
    ## Hold script Atlas runs hook through, cut to names that package file sets
    ##   (`InstallHookTemplate` of `src/runners.nim`, Atlas 0.16.3).
  EXT_NIM = ".nim"  ## Name extension of source that compiler names in each report.
  MARK_ERROR* = "Error: "  ## Mark opening of message, after place it lies at.
  MARK_DECLARED = " [type declared"
    ## Mark opening of path of declaration, which compiler adds to message.
  MARK_UNOPENED = "cannot open file: "
    ## Mark opening of message on import that names no file; path of import follows.
  MARKS_SCRIPT* = [
    "only works on the JavaScript platform", "to be used with the JavaScript backend",
  ]  ## Mark message of each module of standard library that compiles for JavaScript alone.


type  #  Define what compiler says of each project of package.
  Report* = object  ## Define one place in source that compiler names.
    path*: string  ## Hold path, repository-relative where root holds it, else as compiler gives it.
    line*: int  ## Locate place by one-based line.
    message*: string
      ## State error; empty where compiler names place that instantiates what holds one.

  Build* = object  ## Define verdict of compiler on program that imports one project alone.
    directory*: string  ## Name project directory, repository-relative.
    code*: int  ## Hold exit code of compiler.
    reports*: seq[Report]  ## Hold each place compiler names, in its order.
    has_outside*: bool  ## Tell whether lock of project names package of other repository.
    siblings*: seq[string]  ## Name each project of this repository that lock pins.


func reports*(output, root: string): seq[Report] =
  ## Read each place compiler names, from lines `<path>(<line>, <column>) <text>` of its output.
  for line in output.splitLines:
    let opening = line.find(EXT_NIM & "(")
    if opening < 0: continue
    let closing = line.find(") ", opening)
    if closing < 0: continue
    let
      path = line[0 ..< opening + EXT_NIM.len]
      number = line[opening + EXT_NIM.len + 1 ..< closing].split(',')[0]
      text = line[closing + 2 .. ^1]
    if number.len == 0 or not number.allCharsInSet(Digits): continue
    result.add Report(
      path: if path.startsWith(root & "/"): path[root.len + 1 .. ^1] else: path,
      line: number.parseInt,
      message:
        if text.startsWith(MARK_ERROR): text[MARK_ERROR.len .. ^1].split(MARK_DECLARED)[0] else: "",
    )


proc runNim*(root: string, arguments: openArray[string]): tuple[output: string, code: int] =
  ## Run checker's compiler at root, and read what it prints.
  let (output, code) =
    execCmdEx(quoteShellCommand(@["".pathNim] & @arguments), workingDir = root)
  (output, code)


proc installPackages*(root: string): tuple[output: string, code: int] =
  ## Run install hook of package file over tree at root, as Atlas runs it.
  let folder = createTempDir("hook_", "")
  defer: removeDir(folder)
  writeFile(folder / "hook.nims", HOOK % [root / FILE_PACKAGE])
  root.runNim(["e", "--hints:off", folder / "hook.nims"])


func argumentsCheck*(root, path: string): seq[string] =
  ## List arguments that check program at path as importer elsewhere compiles it.
  ##   Program lies outside checkout, so no configuration of project here reaches it.
  @[
    "check", "--hints:off", "--warnings:off", "--noNimblePath",
    "--path:" & root / DIRECTORY_PACKAGES, path,
  ]


proc buildPackages*(root: string, directories: openArray[string]): seq[Build] =
  ## Compile program that imports each project alone, each core of machine at once.
  ##   Directory for which hook wrote no module is left out: none of its modules has its name.
  let folder = createTempDir("importers_", "")
  defer: removeDir(folder)
  var commands: seq[string]
  for directory in directories:
    let name = directory.nameProject
    if not fileExists(root / DIRECTORY_PACKAGES / name & EXT_NIM): continue

    # Import umbrella first, then each module below it, since module for JavaScript stops read.
    #   Program takes name of its own, since program named as project would import itself.
    let
      program = folder / "import_" & name & EXT_NIM
      modules = toSeq(walkDirRec(root / DIRECTORY_PACKAGES / name, relative = true)).sorted
    var source = "import " & name & "\n"
    for k, module in modules:
      source.add "import " & name & "/" & module.changeFileExt("") & " as module_" & $k & "\n"
    writeFile(program, source)
    commands.add quoteShellCommand(@["".pathNim] & argumentsCheck(root, program)) & " > " &
      quoteShell(folder / name) & " 2>&1"
    let
      path = root / directory / FILE_LOCK
      lock = if fileExists(path): path.readFile else: ""
    result.add Build(
      directory: directory,
      has_outside: lock.isNamingOutside,
      siblings: itemsRepository(FILE_LOCK, lock).mapIt(it.folder.nameProject),
    )

  # Read verdict of each program from its exit code and its output.
  var codes = newSeq[int](commands.len)
  discard execProcesses(
    commands, options = {}, afterRunEvent = proc(k: int, process: Process) =
      codes[k] = process.peekExitCode
  )
  for k, build in result.mpairs:
    build.code = codes[k]
    build.reports = readFile(folder / build.directory.nameProject).reports(root)


func isBroken*(build: Build): bool =
  ## Tell whether project does not build; module for JavaScript alone is no fault of it.
  ##   Errors after that of such module follow from it, so first error alone decides.
  if build.code == 0: return false
  let errors = build.reports.filterIt(it.message.len > 0)
  errors.len == 0 or not MARKS_SCRIPT.anyIt(it in errors[0].message)


func isLeftOut*(build: Build, names: openArray[string]): bool =
  ## Tell whether project stops at import of package that other repository holds.
  ##   Names are those of projects of tree, since import of one of them is never such package.
  ##   Nor is import of one that lock pins from this repository, which tree may have renamed.
  if not build.has_outside: return false
  for report in build.reports:
    if not report.message.startsWith(MARK_UNOPENED): continue
    let name = report.message[MARK_UNOPENED.len .. ^1].split('/')[0]
    if name notin names and name notin build.siblings: return true


func isInside(report: Report, build: Build): bool = report.path.startsWith(build.directory & "/")
  ## Tell whether place lies in project of build.


func place(build: Build, builds: openArray[Build]): Report =
  ## Find place of first error of build that lies in project, as code there has to change.
  ##   Compiler names each place that instantiates before error itself, outermost first.
  ##   Where none lies in project, it is first place in build's own, then its umbrella whole.
  for report in build.reports:
    if builds.anyIt(report.isInside(it)): return report
    if report.message.len > 0: break
  for report in build.reports:
    if report.isInside(build): return report
  Report(path: build.directory & "/src/" & build.directory.nameProject & EXT_NIM)


func checkBuilds*(builds: openArray[Build]): seq[Finding] =
  ## Report each project that does not build beside rest of tree, at first error compiler names.
  let names = builds.mapIt(it.directory.nameProject)
  for build in builds:
    if not build.isBroken or build.isLeftOut(names): continue
    let
      place = build.place(builds)
      errors = build.reports.filterIt(it.message.len > 0)
      said = if errors.len > 0: errors[0].message else: "exit code " & $build.code
      found = finding(
        place.path,
        place.line,
        Check.PackageBuild,
        "Project must build beside rest of tree, as importer of repository builds it; got `" &
          said & "`.",
        help = "take commit of `main` for each sibling its lock pins, and change what fails " &
          "(GUIDE.md, How to build on a project)",
      )
    if found notin result: result.add found


proc checkPackage*(root: string, directories: openArray[string]): seq[Finding] =
  ## Report each project that does not build beside rest of tree, or hook that fails.
  let
    path = root.expandFilename
    (output, code) = path.installPackages
  if code != 0:
    return @[finding(
      FILE_PACKAGE,
      0,
      Check.PackageBuild,
      "Install hook must write module of each project; got `" & output.strip & "`.",
    )]
  path.buildPackages(directories).checkBuilds
