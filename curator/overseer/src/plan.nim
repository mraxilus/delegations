## Select projects worth compiling for one change, and render them for CI matrix.
##   Static checks are cheap and stay whole-tree.
##   Compiling and running suites is not, and it is only cost that grows as projects arrive.
##   So test set is scoped and static pass is not.
##   Pair backing that is in PROVENANCE.md Figures and is not copied here.
##     So figure retired there leaves no stale copy behind.
##
##   Project enters test set when changed path under it is code.
##     Code is anything but its three records, `FILES_PROJECT`.
##     Rules propagation rewrites provenance and glossary in every project.
##       It changes no behaviour, so it compiles nothing.
##       Static pass still verifies every stamp.
##     README describes project and runs nothing, by same reasoning.
##     Records of project whose prose stays in its own language are its code.
##       Suite its entry names holds that prose (`prose_own.nim`).
##       Change of their stamp rows alone is not, by fact `D1 a` of curator on #1492.
##         That suite reads no table, which `test_prose_own.nim` of `ricysoho` holds.
##         Planner takes row as stamp only where its value is stamp on each side (`isStampAlone`).
##         So rules propagation compiles no project (`pathsPlanned`).
##   Change to `koch.nim`, `koch.nim.cfg`, `koch.nims` or `delegations.nimble` selects checker's
##       project, whose suites read them.
##   Change inside folder that suite walks or reads as it runs selects project of that suite
##       (`LUT_READER_BY_FOLDER`).
##     E.g. `test_mods.nim` asks engine for its verdict on each mod.
##     Check sources are that project's code, and select it as any code does.
##   Importer is project whose Nim source imports or includes folder of other project by relative
##       path.
##     E.g. `src` or `tools`.
##     Change inside that folder, or to nimble file of its project, selects importer.
##     Importers of those are selected next, until none is added, since each compiles what it
##         imports (`importersByPath`).
##     Knoller, crier, knower and tallier are imported projects: checker imports each, and knoller
##         imports crier.
##     Knower imports bouncer and checker's sources, so change to either selects knower.
##     Folder no importer imports, as its suites, reaches none.
##   Project that shows path of its page is reached by change to `README.md` of its domain.
##     Path links page of domain, which that file names first (`readersPath`).
##   Source that reads file as it compiles, by literal path, is reached by change to that file.
##     So change to `GUIDE.md` selects each project whose suite reads its samples.
##   Nothing selects every project.
##     Push run on `main` plans against push's own base, and weekly run against its window.
##     So each tests what changed and nothing else (CURATOR.md duty 11).
##     `check-package` takes no plan: it compiles every project beside rest (`package.nim`).
##     Contributor suite is contributor's to run, and static pass reads every project regardless.
##   Path inside no project, which no source imports or reads, selects nothing by itself.
##
##   Rendered plan drives one CI job per project, each installing that project's own pin.
##     So wall time is slowest changed project rather than sum of all.
##     Entry carries `kind`, since version is installed by setup action and commit is built from
##         source.
##   Cost: import and file read are taken from text of source, by one reader (`imports.nim`).
##     So path that macro or expression builds selects none.
##   Cost: folder that suite reads as it runs selects nothing until table names it.
##   Cost: patch of each changed record of own-prose project is read, one call of git each.
##     Suite of such project that came to read its table would miss change of stamp.
##       Static pass still checks each stamp.
##   Cost: rot checker change brings to unchanged project is unseen until that project next changes.
##     So is rot from outside repository, such as runner image moving under pinned compiler.
##     Weekly run tests what merged inside its window, nothing more.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, os, sequtils, strutils, tables]
import ../../knoller/src/knoller
from ../../knower/src/knower/blocks import DIRECTORY_AGENTS
import ./[
  checker, compilers, coverage, dependencies, domains, findings, font_stacks, imports, layout,
  markdown, packages_node, projects, prose_own, provenance, toolchain, tree, workflows,
]


const  #  List files whose change selects projects, and form of stamp that plan reads.
  FIELD_STAMP = "Rules"  ## Name header row of record holding stamp, i.e. what `koch stamp` writes.
  COUNT_DIGITS_STAMP = stamp([""]).len  ## Count digits of stamp, as `stamp` renders one.
  CHARACTERS_STAMP = {'0'..'9', 'a'..'f'}  ## List digits of stamp, lowercase hex as `stamp` writes.
  FILES_CHECKER* = ["koch.nim", "koch.nim.cfg", "koch.nims", FILE_PACKAGE]
    ## List root files driving every project's checks, and package file its suite runs.
  LUT_READER_BY_FOLDER* = {
    DIRECTORY_AGENTS & "/": DIRECTORY_KNOWER,
    DIRECTORY_MODS: DIRECTORY_OVERSEER,
    DIRECTORY_WORKFLOW: DIRECTORY_OVERSEER,
  }  ## Give project whose suite reads files of folder as it runs, for each folder in no project.
     ##   Literal names file and no folder, so reader of `staticRead` finds none of these.
  SIGNS_PATH = ["name-pages", DIRECTORY_OVERSEER & "/src/homes.nim"]
    ## List words that stand in source or page of project which shows path of page.
    ##   One is subcommand of koch that prints it, and one is module whose rule copy names
    ##       (Article II.9).
  DAYS_RECENT* = 7
    ## Count days `--recent` looks back over, matching weekly cron in `check.yml`.
    ##   Both are named once; changing one means changing other, which CURATOR.md duty 9 says.
  DIRECTORY_CHECKER* = DIRECTORY_OVERSEER & "/src"
    ## Name folder of check sources driving every project.
    ##   Same folder as checker project, by coincidence of koch compiling exactly what it drives.
  FILES_KNOLLER* = [DIRECTORY_KNOLLER & "/src", DIRECTORY_KNOLLER & "/knoller.nimble"]
    ## List sources and nimble file of package checker imports by path; folder covers what it holds.
  FILES_CRIER* = [DIRECTORY_CRIER & "/src", DIRECTORY_CRIER & "/crier.nimble"]
    ## List sources and nimble file of renderer checker and knoller import by path.
  FILES_BOUNCER* = [DIRECTORY_BOUNCER & "/src", DIRECTORY_BOUNCER & "/bouncer.nimble"]
    ## List sources and nimble file of checker of identifiers knower imports by path.
  FILES_KNOWER* = [DIRECTORY_KNOWER & "/src", DIRECTORY_KNOWER & "/knower.nimble"]
    ## List sources and nimble file of log and scores of claims checker imports by path.
  FILES_TALLIER* = [DIRECTORY_TALLIER & "/src", DIRECTORY_TALLIER & "/tallier.nimble"]
    ## List sources and nimble file of profiler whose guard checker imports by path.


type Job* = object  ## Define one project to compile, with compiler it pins.
  directory*: string  ## Name project directory, repository-relative.
  pin*: string  ## Name exact Nim version, or commit, from project's nimble file.


func kind*(job: Job): string =
  ## Name how job's compiler is obtained, which CI branches on.
  if job.pin.isCommit: "commit" else: "version"


func isCode(directory, path: string): bool =
  ## Decide whether changed path is code of project, i.e. inside it and not its record.
  ##   Records are `FILES_PROJECT`, same three `layout.nim` demands.
  ##     README, provenance and glossary describe project and run nothing.
  ##     So changing one compiles nothing.
  ##   Record of project keeping its own prose is code.
  ##     Suite its entry names holds that prose (`isProseOwn`).
  if not path.startsWith(directory & "/"): return false
  path[directory.len + 1 .. ^1] notin FILES_PROJECT or path.isProseOwn


func isRecordProseOwn(path: string): bool =
  ## Decide whether path is one of `FILES_PROJECT` of project keeping its own prose.
  PROJECTS_PROSE_OWN.anyIt:
    path.startsWith(it.directory & "/") and path[it.directory.len + 1 .. ^1] in FILES_PROJECT


func isStamp(value: string): bool =
  ## Decide whether value is stamp as `stamp` renders it, i.e. 16 lowercase hex digits.
  value.len == COUNT_DIGITS_STAMP and value.allCharsInSet(CHARACTERS_STAMP)


func isStampAlone*(patch: string): bool =
  ## Decide whether patch of one record changes stamp row alone, i.e. `Rules`.
  ##   Patch is `git diff -U0` output, so each line of hunk is line added or removed.
  ##   Stamp row holds two cells: its field, then its stamp (`isStamp`).
  ##     Row whose value is anything else is code, as prose is.
  ##   Patch changing no line is not, so change of mode alone still compiles.
  var is_header = true
  for line in patch.splitLines:
    if line.startsWith("@@ "):
      is_header = false
      continue
    if is_header or line.len == 0 or line[0] notin {'+', '-'}: continue
    let rows = line[1 .. ^1].rowsTable
    if rows.len != 1 or rows[0].len != 2: return false
    let (field, value) = (rows[0][0], rows[0][1])
    if field != FIELD_STAMP or not value.isStamp: return false
    result = true


func isInside(path_imported, path: string): bool =
  ## Decide whether changed path lies in folder importer imports, or is module or file it names.
  path.startsWith(path_imported & "/") or
    path in [path_imported, path_imported & EXTENSIONS[Dialect.Module]]


func pathNimble(directory: string): string =
  ## Name nimble file of project, whose pin and packages its source compiles with.
  directory & "/" & directory.nameProject & EXTENSIONS[Dialect.Package]


func addImporter(importers: var Table[string, seq[string]]; path, importer: string) =
  ## Add importer to those of path once, sorted.
  var found = importers.getOrDefault(path)
  if importer in found: return
  found.add importer
  found.sort
  importers[path] = found


func importersByPath*(
  tree: Tree, directories: openArray[string]
): Table[string, seq[string]] =
  ## Map each folder of project, as `src` or `tools`, to those of directories importing it.
  ##   Map each file that Nim source reads as it compiles to those of directories reading it.
  ##   Directory imports folder where its Nim source imports or includes path inside it by
  ##       relative path.
  ##   Directories are sorted.
  ##   Map is read from source by reader of `imports.nim`.
  ##     So project gains importer by its import alone.
  for e in tree:
    if not e.path.endsWith(EXTENSIONS[Dialect.Module]): continue
    let importer = e.path.split('/').directoryProject
    if importer notin directories: continue
    let folder_source = e.path.rsplit('/', maxsplit = 1)[0]
    for one in e.content.imports:
      let path = resolve(folder_source, one.target)
      if path.len == 0: continue
      let imported = path.split('/').directoryProject
      if imported.len == 0 or imported == importer: continue
      # First folder below project holds whatever import reaches through it.
      let folder = imported & "/" & path[imported.len + 1 .. ^1].split('/')[0]
      result.addImporter folder, importer
    # File keeps its whole path, since reader depends on it alone.
    for target in e.content.filesRead:
      let path = resolve(folder_source, target)
      if path.len > 0: result.addImporter path, importer


func readersPath(
  tree: Tree, directories: openArray[string]
): Table[string, seq[string]] =
  ## Map `README.md` of each domain to those of directories that show path which koch gives page.
  ##   Path links page of domain, by address that `README.md` names (`homes.nim`).
  ##     So change of that file changes page whose build asks koch for path, and none of its source.
  ##   One of `SIGNS_PATH` in Nim source or page tells of it, in comment too.
  ##     Project that spells path by hand says there what it copies, and same change breaks it.
  ##   Cost: change to `homes.nim` selects none of them, though path takes its form there.
  ##     Every change of home pages would else drive seven projects, while suite there holds form.
  for e in tree:
    if not [EXTENSIONS[Dialect.Module], ".html"].anyIt(e.path.endsWith(it)): continue
    let directory = e.path.split('/').directoryProject
    if directory notin directories or directory == DIRECTORY_OVERSEER: continue
    if SIGNS_PATH.anyIt(it in e.content):
      result.addImporter directory.parentDir & "/README.md", directory


func isReaching(path, name: string): bool =
  ## Decide whether search path reaches into folder of project of name, below root of clone.
  ##   Folder is any that can hold project, since clone of commit before move of project holds it
  ##       where it stood then (CURATOR.md, duty 13).
  ##     Search path names that folder until importer moves its pin.
  ##   Cost: two projects of one name in two folders read as one, and no check refuses such pair.
  let parts = (path & "/").split('/')
  for i in 0..parts.high:
    let directory = parts[i..^1].directoryProject
    if directory.len > 0 and directory.nameProject == name: return true


func importers*(tree: Tree, directory: string): seq[string] =
  ## Name each other project that imports from folder of project, in order of tree.
  ##   Importer does so by either way:
  ##     Relative path of its Nim source (`importersByPath`).
  ##     Search path of its `nim.cfg` or `<module>.nim.cfg`, which reaches project by its name.
  ##   Lock alone would miss importer that reaches package through clone of other package.
  ##   Cost: project that only plans to import it stays unnamed, since nothing in tree says so.
  ##   Cost: forms of search path that `searches` misreads or leaves are same here (`imports.nim`).
  ##     Path behind `@if` counts though build never takes it, so project can stand in list falsely.
  let directories = tree.directoriesProject
  var found: seq[string]
  for folder, names in tree.importersByPath(directories):
    if directory.isInside(folder): found.add names
  for e in tree:
    if not e.path.isConfiguration: continue
    if e.content.searches.anyIt(it.target.isReaching(directory.nameProject)):
      found.add e.path.split('/').directoryProject
  directories.filterIt(it != directory and it in found)


func isReadBy(directory, path: string): bool =
  ## Decide whether changed path outside each project is code that suites of directory read.
  if directory == DIRECTORY_OVERSEER and path in FILES_CHECKER: return true
  for (folder, reader) in LUT_READER_BY_FOLDER:
    if directory == reader and path.startsWith(folder): return true


func projectsTest*(
  directories, paths: openArray[string];
  importers = {
    DIRECTORY_KNOLLER & "/src": @[DIRECTORY_OVERSEER],
    DIRECTORY_CRIER & "/src": @[DIRECTORY_OVERSEER, DIRECTORY_KNOLLER],
    DIRECTORY_BOUNCER & "/src": @[DIRECTORY_KNOWER],
    DIRECTORY_KNOWER & "/src": @[DIRECTORY_OVERSEER],
    DIRECTORY_TALLIER & "/src": @[DIRECTORY_OVERSEER],
    DIRECTORY_OVERSEER & "/src": @[DIRECTORY_KNOWER],
  }.toTable,
): seq[string] =
  ## Select projects one change asks to compile, sorted.
  ##   Selection holds these:
  ##     Each project whose code changed.
  ##     Checker's project when checker's root files did.
  ##     Each project whose suite reads folder that changed, as it runs (`LUT_READER_BY_FOLDER`).
  ##     Each project importing folder that changed, or folder of project whose nimble file did.
  ##     Each project whose source reads file that changed, as it compiles.
  ##     Importers of those, until none is added.
  ##   `importers` defaults to checker importing knoller, crier, knower and tallier.
  ##     Knoller imports crier.
  ##     Knower imports bouncer, for TypeIDs of each row of log of claims.
  ##     Checker and knower import each other, as hook reads parse of blocks in knower.
  ##       Knower reads transcript and other modules of overseer, as `transcripts.nim`.
  ##     Caller holding tree reads them from it (`importersByPath`).
  for directory in directories:
    for path in paths:
      if isCode(directory, path) or isReadBy(directory, path):
        result.add directory
        break

  # Importer compiles folder it imports, by pin and packages that nimble file of its project names.
  #   So change to either reaches it.
  var reached: seq[string]
  for path_imported, found in importers:
    let project = path_imported.split('/').directoryProject
    for path in paths:
      if isInside(path_imported, path) or path == project.pathNimble:
        for importer in found:
          if importer notin reached: reached.add importer
        break
  # Importer of project reached compiles what that project compiles, so it is reached too.
  var i = 0
  while i < reached.len:
    for path_imported, found in importers:
      if path_imported.startsWith(reached[i] & "/"):
        for importer in found:
          if importer notin reached: reached.add importer
    inc i
  for directory in reached:
    if directory in directories and directory notin result: result.add directory
  result.sort


func isHolding(tree: Tree; directory, name: string): bool =
  ## Decide whether project directory holds file of that name.
  let path = directory & "/" & name
  for e in tree:
    if e.path == path: return true


func directoriesNode*(tree: Tree, directories: openArray[string]): seq[string] =
  ## Select projects type-checker reaches, i.e. those carrying node manifest and its lock.
  ##   Derived from tree rather than listed anywhere: project gains type check by carrying manifest.
  ##     `check.yml` names no project, as it names none for compiler matrix.
  ##   Lock is demanded beside manifest, since `npm ci` needs one.
  ##     Unpinned tools would be only thing here nothing pins.
  for directory in directories:
    if tree.isHolding(directory, MANIFEST_NODE) and tree.isHolding(directory, LOCK_NODE):
      result.add directory


func script(tree: Tree, directory: string): string =
  ## Read project's build script from tree; empty when project carries none.
  let path = directory & "/" & FILE_SCRIPT
  for e in tree:
    if e.path == path: return e.content
  ""


func directoriesSubcommand*(
  tree: Tree, directories: openArray[string], subcommand: string
): seq[string] =
  ## Select projects whose build script dispatches that subcommand.
  ##   Derived from build script rather than listed anywhere, same reasoning as `directoriesNode`.
  ##     Project gains driven checks by carrying subcommand, and `check.yml` names no project.
  ##   Build script is read by same parser `checker.nim` reads koch's own dispatch with, since both
  ##       hold one shape.
  for directory in directories:
    if subcommand in tree.script(directory).subcommandsDispatch(CASE_SCRIPT): result.add directory


proc packagesSystem*(
  root: string, tree: Tree, directories: openArray[string], subcommand = SUBCOMMAND_SYSTEM
): tuple[packages: seq[string], failed: seq[Finding]] =
  ## Read system packages every selected project declares, sorted.
  ##   Also read finding naming each build script that fails.
  ##   Sorted so output is stable between runs: caller pipes it into installer.
  ##     List reordering itself would read as change where nothing changed.
  var targets: seq[Target]
  for directory in tree.directoriesSubcommand(directories, subcommand):
    targets.add Target(directory: directory)
  result = packagesSystem(root, targets, subcommand)
  result.packages.sort


proc packagesProject*(
  root: string; tree: Tree; directory: string; is_windows: bool
): tuple[packages: seq[string], failed: seq[Finding]] =
  ## Read packages that one project declares, sorted; for Windows, also those its build there needs.
  result = packagesSystem(root, tree, [directory])
  if not is_windows: return
  let (packages, failed) = packagesSystem(root, tree, [directory], SUBCOMMAND_SYSTEM_WINDOWS)
  result.packages = (result.packages & packages).sorted.deduplicate(isSorted = true)
  result.failed.add failed


proc systemRepository*(
  root: string, tree: Tree, directories: openArray[string]
): tuple[packages: seq[string], failed: seq[Finding]] =
  ## Read what whole machine needs: koch's own packages, plus every named project's, sorted.
  ##   Also read finding naming each build script that fails.
  ##   Answer to "what must be installed before any of this runs" is one command.
  ##     It is not prose somewhere.
  ##     That is what rule koch enforces asks of every project, koch included.
  ##   Koch's own are unconditional; project's arrive by that project declaring them.
  ##     So caller naming one project gets that project's alone, and is served by `packagesSystem`.
  for (package, _) in SYSTEM_KOCH: result.packages.add package
  let (packages, failed) = packagesSystem(root, tree, directories)
  for package in packages:
    if package notin result.packages: result.packages.add package
  result.packages.sort
  result.failed = failed


proc runJobsType*(root: string, tree: Tree, directories: openArray[string]): seq[Finding] =
  ## Restore node tools and type-check every project carrying them.
  ##   No pin is resolved and no toolchain fetched.
  ##     `tools/build.nim` compiles no project code, deriving declarations by reading source as
  ##         text.
  ##     So project's own pin buys nothing.
  ##     Building commit-pinned compiler to run build script costs minutes for no checking.
  ##     Checker's compiler runs it, as it runs whole-tree checks.
  ##   Cost: this holds only while that subcommand compiles no project code. One that did would
  ##   need its pin, and this would become matrix job like `test`.
  ##   Restore failing short-circuits.
  ##     Type check without installed tools fails again for second reason, and reports neither
  ##         clearly.
  var targets: seq[Target]
  for directory in tree.directoriesNode(directories): targets.add Target(directory: directory)
  if targets.len == 0: return
  for target in targets: result.add restoreNode(root, target)
  if result.len > 0: return
  result.add runTypes(root, targets)


func nimble(tree: Tree, directory: string): string =
  ## Read project's nimble text from tree; empty when file is absent.
  let path = directory.pathNimble
  for e in tree:
    if e.path == path: return e.content
  ""


func pin*(tree: Tree, directory: string): Option[string] =
  ## Read exact Nim pin project declares; `none` when nimble file or pin is absent.
  tree.nimble(directory).pinNim


func jobsFor*(tree: Tree, directories: openArray[string]): seq[Job] =
  ## Build one job per directory, carrying its pin.
  ##   Unpinned project is skipped, since `layout.nim` already reports it.
  ##     Matrix cannot install version nobody named.
  for directory in directories:
    let pin = tree.pin(directory)
    if pin.isSome: result.add Job(directory: directory, pin: pin.get)


func jobs*(tree: Tree, paths: openArray[string]): seq[Job] =
  ## Build jobs for projects one change asks to compile.
  let directories = tree.directoriesProject
  var importers = tree.importersByPath(directories)
  for path, readers in tree.readersPath(directories):
    for reader in readers: importers.addImporter path, reader
  tree.jobsFor projectsTest(directories, paths, importers)


func jobsAll*(tree: Tree): seq[Job] =
  ## Build jobs for every project, for `--all` rather than for one change.
  tree.jobsFor(tree.directoriesProject)


proc baseNamed*(given = ""): string =
  ## Name base that change is read against: one given, else env `BASE`, else `origin/main`.
  ##   Empty one counts as none, since weekly run gives `BASE` with no push before it.
  if given.len > 0: return given
  let stated = getEnv("BASE")
  if stated.len > 0: stated else: "origin/" & MAIN


proc pathsPlanned*(root, base: string; tip = "HEAD"): seq[string] =
  ## List changed paths planner reads, i.e. all but own-prose record whose stamp rows alone changed.
  ##   Rules change re-stamps such record, and its suite reads no table (fact `D1 a` of #1492).
  for path in pathsChanged(root, base, tip):
    if path.isRecordProseOwn and patchPath(root, base, path, tip).isStampAlone: continue
    result.add path


proc recentFor*(root: string, tree: Tree, days: int): seq[Job] =
  ## Build jobs for window ending now; repository younger than window runs whole.
  ##   Projects whose code merged in window, none when nothing did.
  ##   Rot arrives with merges, so week nobody merged code has nothing to find.
  ##     Week somebody did has that project to compile.
  ##   Record-only merge counts as nothing, by same rule scoped runs use.
  let base = revBefore(root, days)
  if base.len == 0: return tree.jobsAll
  tree.jobs(pathsPlanned(root, base))


proc render*(jobs: openArray[Job]): string =
  ## Render jobs as JSON array of matrix entries, escaping through `std/json`.
  var node = newJArray()
  for job in jobs: node.add %*{"dir": job.directory, "nim": job.pin, "kind": job.kind}
  $node


proc targetsFor(jobs: openArray[Job]): (seq[Target], seq[Finding]) =
  ## Resolve each job's pin to toolchain serving it, reporting pins nothing serves.
  ##   Pins differ between projects, and one machine has one compiler on PATH.
  ##     So each pin is resolved rather than assumed: PATH when it already serves, else cache, else
  ##         fetched.
  ##   Pin nothing serves is finding naming cache, and its project is dropped.
  ##     It is not run by wrong compiler.
  ##     Wrong compiler either fails confusingly, or passes without testing what CI will run.
  ##   Resolution happens once per distinct pin, since projects commonly share one (`Toolchains`
  ##   of knoller).
  if jobs.len == 0: return
  var toolchains = initToolchains()
  for job in jobs:
    let bin = toolchains.fetchBin(job.pin)
    if bin.isNone:
      result[1].add missing(job.directory, job.pin, binCached(toolchains.root, job.pin))
    else: result[0].add Target(directory: job.directory, bin: bin.get)


proc restoreJobs*(root: string, jobs: openArray[Job]): seq[Finding] =
  ## Restore each planned project's checkouts, Atlas coming from that project's toolchain.
  let (targets, found) = jobs.targetsFor
  result = found
  result.add restoreAll(root, targets)


proc runJobs*(root: string, jobs: openArray[Job]): seq[Finding] =
  ## Restore and test each planned project, each on toolchain its own pin names.
  let (targets, found) = jobs.targetsFor
  result = found
  result.add restoreAll(root, targets)
  result.add runTests(root, targets)


func carryingOnly*(tree: Tree, jobs: openArray[Job], subcommand: string): seq[Job] =
  ## Keep planned jobs of projects whose build script dispatches subcommand.
  ##   Filter over what `list-projects` already selected rather than second selection of its own.
  ##     So subcommand's set inherits scoping, `--all` and `--recent` without restating any of it.
  var directories: seq[string]
  for job in jobs: directories.add job.directory
  let carrying = tree.directoriesSubcommand(directories, subcommand)
  for job in jobs:
    if job.directory in carrying: result.add job


func drivenOnly*(tree: Tree, jobs: openArray[Job]): seq[Job] =
  ## Keep planned jobs of projects carrying driven checks.
  tree.carryingOnly(jobs, SUBCOMMAND_DRIVEN)


proc runDriven*(root: string, tree: Tree, targets: openArray[Target]): seq[Finding] =
  ## Drive each project through real events, through build script that project carries.
  ##   Then judge font faces its pages draw (`font_stacks.nim`).
  ##   Same shape as `runTypes` of `projects.nim`: subcommand is project's, koch names it and
  ##       nothing else.
  ##   What that subcommand builds first is project's own business (CONTRIBUTOR.md,
  ##       "System dependencies").
  ##     So is what browser it reaches for.
  ##   Control page is written before subcommand, which reads it. Verdict follows subcommand that
  ##       passed.
  ##     One that failed may leave its file half written, and its run is red already.
  ##   Project building no page (`isBuildingPages`) gets subcommand alone, and line that says so.
  ##     Line is only sign of page that reading missed, and no suite reads it.
  ##   Drives run beside each other (`runDrives`), so each control page stands before first one
  ##       starts, and verdicts follow last one.
  for target in targets:
    if tree.isBuildingPages(target.directory): writeControl(root, target.directory)
  let failed = root.runDrives(targets)
  for target in targets:
    let own = failed.filterIt(it.path == target.directory & "/" & FILE_SCRIPT)
    result.add own
    if not tree.isBuildingPages(target.directory):
      echo "`" & target.directory & "` builds no page, so no font face is judged."
    elif own.len == 0:
      result.add checkFontFaces(root, target.directory)


proc runJobsDriven*(root: string, tree: Tree, jobs: openArray[Job]): seq[Finding] =
  ## Restore and drive each planned project carrying driven checks, on its own pin.
  ##   Pin is resolved as `runJobs` resolves it, not skipped as `runJobsType` skips it.
  ##     Driven subcommand compiles project code: it builds page through JS backend.
  ##     So project following its dependency onto compiler commit cannot be driven by checker's own.
  ##     That is exactly cost `runJobsType` records against itself, arriving.
  ##   Node restore joins Atlas restore for project carrying manifest, since harness runs
  ##       under node.
  ##   Either restore failing short-circuits.
  ##     Driving without installed tools fails again for second reason, and reports neither clearly.
  let driven = tree.drivenOnly(jobs)
  if driven.len == 0: return
  let (targets, found) = driven.targetsFor
  result = found
  result.add restoreAll(root, targets)
  for target in targets:
    if tree.directoriesNode([target.directory]).len > 0: result.add restoreNode(root, target)
  if result.len > 0: return
  result.add runDriven(root, tree, targets)


proc runJobsHead*(root: string, tree: Tree, jobs: openArray[Job]): seq[Finding] =
  ## Restore and run `head` of each planned project carrying it, on its own pin.
  ##   Pin is resolved as `runJobsDriven` resolves it, since subcommand compiles project code.
  ##   Restore failing short-circuits for reason it does there.
  ##   No node restore: subcommand reads reference, and builds no page.
  ##   `check` and `runJobsCi` never call this.
  ##     Verdict varies with reference rather than with code.
  ##     So only `head.yml` runs it, daily, off every path merge waits on.
  let held = tree.carryingOnly(jobs, SUBCOMMAND_HEAD)
  if held.len == 0: return
  let (targets, found) = held.targetsFor
  result = found
  result.add restoreAll(root, targets)
  if result.len > 0: return
  result.add runHead(root, targets)


proc runJobsCi*(root: string, tree: Tree, jobs: openArray[Job]): seq[Finding] =
  ## Restore each planned project once, test it, then drive those carrying driven checks.
  ##   One restore serves both, rather than `runJobs` then `runJobsDriven` each restoring driven
  ##       project.
  ##     Second restore is Atlas confirming nothing moved, seconds per project.
  ##     Work nobody asked for is still work.
  ##   Restore failing stops driving alone, as `runJobsDriven` stops.
  ##     Driving unrestored project fails again for second reason.
  let (targets, found) = jobs.targetsFor
  result = found
  let restored = restoreAll(root, targets)
  result.add restored
  result.add runTests(root, targets)
  var driven: seq[Target]
  for job in tree.drivenOnly(jobs):
    for target in targets:
      if target.directory == job.directory: driven.add target
  if driven.len == 0 or found.len > 0 or restored.len > 0: return
  var findings_node: seq[Finding]
  for target in driven:
    if tree.directoriesNode([target.directory]).len > 0: findings_node.add restoreNode(root, target)
  result.add findings_node
  if findings_node.len == 0: result.add runDriven(root, tree, driven)
