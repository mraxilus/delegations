## Hold each project buildable beside rest of tree, as importer of repository builds it.
##   Install hook of `delegations.nimble` writes modules of each project into `build/packages`.
##     Check runs that hook over tree, then compiles one program for each project, importing it.
##     So project that lags sibling meets it as tree holds it, and never as its lock pins it.
##   Finding lies in project that breaks, at line where compiler stops first.
##     So it fails branch of that project alone, and each other branch lists it (`scope.nim`).
##     Architect ruled so on D1 of #1939, since delegate of project is one who can repair it.
##   Compiler checks import before module that names it, so its first error is cause.
##     Where first error lies in other project that breaks too, finding is of that one.
##       So project that breaks through it repeats that finding, and repeat drops.
##     Where it lies in project that builds alone, as in generic of sibling, finding is of
##         project that imports it.
##   Project whose source imports package of other repository is left out.
##     Compiler stops at that import, and lock of project names such package.
##
##   Rejected: verdict from one program that imports every project.
##     Compiler crashed on one such program with errors, and named no project after that one.
##     `test_package.nim` keeps program of each project that builds, so clash of two still fails.
##   Cost: fault hidden behind first error shows once that one is repaired.
##   Cost: fault of project left out shows in its own suite alone, which restores that package.
##   Cost: compiler is driver's, as for `check-types`, whatever project pins.
##   Cost: every project compiles on each run, on each core of machine at once.
##     `PROVENANCE.md`, Package of repository, gives time.

{.experimental: "strictFuncs".}

import std/[os, osproc, sequtils, strutils, tempfiles]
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
  MARK_ERROR = "Error: "  ## Mark opening of message, after place it lies at.
  MARK_DECLARED = " [type declared"
    ## Mark opening of path of declaration, which compiler adds to message.
  MARK_UNOPENED = "cannot open file: "
    ## Mark opening of message on import that names no file; path of import follows.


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
  ## Run driver's compiler at root, and read what it prints.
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


proc buildPackages(root: string, directories: openArray[string]): seq[Build] =
  ## Compile program that imports each project alone, each core of machine at once.
  ##   Directory for which hook wrote no module is left out: none of its modules has its name.
  let folder = createTempDir("importers_", "")
  defer: removeDir(folder)
  var commands: seq[string]
  for directory in directories:
    let name = directory.nameProject
    if not fileExists(root / DIRECTORY_PACKAGES / name & EXT_NIM): continue

    # Program takes name of its own, since program named as project would import itself.
    let program = folder / "import_" & name & EXT_NIM
    writeFile(program, "import " & name & "\n")
    commands.add quoteShellCommand(@["".pathNim] & argumentsCheck(root, program)) & " > " &
      quoteShell(folder / name) & " 2>&1"
    let lock = root / directory / FILE_LOCK
    result.add Build(
      directory: directory, has_outside: fileExists(lock) and lock.readFile.isNamingOutside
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


func isLeftOut(build: Build, names: openArray[string]): bool =
  ## Tell whether project stops at import of package that other repository holds.
  ##   Names are those of projects of tree, since import of one of them is never such package.
  build.has_outside and build.reports.anyIt(
    it.message.startsWith(MARK_UNOPENED) and
      it.message[MARK_UNOPENED.len .. ^1].split('/')[0] notin names
  )


func isInside(report: Report, build: Build): bool = report.path.startsWith(build.directory & "/")
  ## Tell whether place lies in project of build.


func checkBuilds*(builds: openArray[Build]): seq[Finding] =
  ## Report each project that does not build beside rest of tree, at first error compiler names.
  let
    names = builds.mapIt(it.directory.nameProject)
    broken = builds.filterIt(it.code != 0 and not it.isLeftOut(names))
  for build in broken:
    # Error is cause where it lies in project that breaks; else importer is what must change.
    let errors = build.reports.filterIt(it.message.len > 0)
    var place = Report(path: build.directory & "/src/" & build.directory.nameProject & EXT_NIM)
    if errors.len > 0 and broken.anyIt(errors[0].isInside(it)): place = errors[0]
    else:
      for report in build.reports:
        if not report.isInside(build): continue
        place = report
        break
    let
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
