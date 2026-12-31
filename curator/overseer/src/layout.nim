## Enforce repository layout: root entries, two project roots, project shape, README views.
##   Layout is data (Article II.1):
##     `FILES_ROOT`, `DIRECTORIES_ROOT` and `FILES_PROJECT` here.
##     `ROOTS`, `DOMAINS` and `PROJECTS_CURATOR`.
##   Check derives every rule from those lists and paths git reports.
##
##   Project is `curator/<project>` or `contributor/<domain>/<project>`.
##   Both keep one shape:
##     README.md, PROVENANCE.md, GLOSSARY.md and `<project>.nimble`.
##     `tests/` holding at least one file, and `tests/probes.nim` beside it (Article VII.14).
##       Project of `DIRECTORIES_UNPROBED` holds no probe, for reason that its list gives.
##       Cost: file stands for its probes, and nothing here says which waits they leave out.
##   Project that keeps page under `pages/` names enum `Language` in its code (Article XIII.1).
##     Table of shown words takes that enum as index, so page with no such enum lacks index.
##     Name counts in code of any Nim file outside `tests/`, never in string or comment.
##       Project can import enum of other one.
##     Cost: enum that indexes no table passes, and so does word that stands beside table.
##       Drive or suite of most projects finds such word (XIII.9).
##     Cost: window passes, and so does page that program writes whole, with no file there.
##     Cost: page that shows no word would need enum too; none stands today.
##   Packages required by nimble file demand `atlas.lock`.
##   Nimble file pins its own compiler exactly (`toolchain.nim`), since no version serves every
##       project.
##   Root folders hold README.md and folders only:
##     `curator/` holds project folders.
##     `contributor/` holds domain folders.
##     Domain folders hold project folders.
##   Each is checked at its depth.
##     Unknown root directory, unregistered domain or unregistered curator project is finding.
##     It is never skipped.
##   Root README.md, root folder READMEs and domain READMEs are derived views (Article I.4):
##     domain row per `DOMAINS`, `# <name>` heading, theme line per domain.
##   Top-level GLOSSARY.md carries repository's agreed words, and every project carries its own.
##     Shape is checked here.
##     Agreement never is, since checker cannot know what Architect selected.
##   Entry file `AGENTS.md` stands at root.
##   `CLAUDE.md` imports it on line `@AGENTS.md` of its own, outside code.
##     Claude Code loads no import in code, and repository writes each path in backticks.
##     Suite alone cannot hold it, since change to `CLAUDE.md` alone selects no suite.
##   Tree without `CLAUDE.md` passes, since Claude Code then reads entry file itself.
##   Unregistered file kind anywhere is finding (Article VI.5), pointing at `kinds.nim`.
##   Committed page (Html, Svg) lives in project's `pages/` or `mockups/`.
##     `pages/` holds what project stands behind.
##     `mockups/` holds one-off exploration kept for reference.
##   Generated markup stays under ignored `build/`.
##   Separation is declared by directory, never inferred from content.
##   No tracked path lies under `DIRECTORIES_UNTRACKED` at any depth (Article XI.3).
##     Ignore file keeps them out, and forced add is what this catches.
##   Shell lives only in `DIRECTORIES_SHELL`.
##     It is curator's hook glue, and never enters project (CONTRIBUTOR.md, Boundaries).
##
##   Cost: rules read path strings, never disk.
##     So tests feed synthetic trees, and git enumeration lives in `tree.nim`.
##     Empty directories are invisible to git and so here.

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, sequtils, strutils, tables]
import ../../knoller/src/knoller
import ./[dependencies, domains, findings, kinds, markdown, toolchain]


type  #  Define file and tree as git reports them.
  Entry* = object  ## Define one file git reports: path, kind when registered, content when read.
    path*: string  ## Hold path, repository-relative, `/` separated.
    kind*: Option[Kind]  ## Name registered kind; `none` leaves content unread.
    content*: string  ## Hold file text; empty for unregistered kind and for binary one.
    size*: int  ## Count bytes of binary file, whose content stays unread; `0` for each other one.

  Tree* = seq[Entry]  ## Define whole repository as git sees it.


const  #  List files and folders that layout allows or demands.
  FILE_README* = "README.md"
    ## Name index every root, every domain and every project carries, named once for all three.
  FILE_ENTRY = "AGENTS.md"  ## Name entry file: one file at root each harness reads first.
  FILE_CLAUDE = "CLAUDE.md"  ## Name file Claude Code reads on its own, which imports entry file.
  IMPORT_ENTRY = "@" & FILE_ENTRY  ## Spell line of `FILE_CLAUDE` that imports entry file, alone.
  FILE_PACKAGE* = "delegations.nimble"
    ## Name package description of whole repository, which other repository takes through Atlas.
  FILES_ROOT* = [
    FILE_README, "LICENSE.md", "CONSTITUTION.md", "STYLE.md", "EXAMPLES.md", "CURATOR.md",
    "COORDINATOR.md", "CONTRIBUTOR.md", "GUIDE.md", FILE_ENTRY, FILE_CLAUDE, "GLOSSARY.md",
    "koch.nim", "koch.nim.cfg", "koch.nims", FILE_PACKAGE, ".gitignore", ".gitattributes",
  ]
    ## List files allowed directly at root.
  DIRECTORY_HOOKS* = ".githooks"
    ## Name directory of git's own hooks, which `core.hooksPath` names from top of each worktree.
  DIRECTORIES_ROOT = [".github", ".claude", DIRECTORY_HOOKS]
    ## List root directories unchecked inside; project roots are `ROOTS`.
    ##   `.claude` holds hooks, permissions, skills and agents Claude Code loads; `.githooks`
    ##     holds git's own hooks.
  FILES_PROJECT* = [FILE_README, "PROVENANCE.md", "GLOSSARY.md"]
    ## List files every project directory must hold, besides its nimble file.
  DIRECTORIES_UNTRACKED = ["build", "dependencies", "node_modules"]
    ## List directories holding build output or vendored source, never tracked (Article XI.3).
  DIRECTORY_TESTS* = "tests"  ## Name directory every project must populate.
  PATH_PROBES* = DIRECTORY_TESTS & "/probes.nim"
    ## Name program of probes, in folder of its project, whose cost `costs.nim` counts.
  DIRECTORIES_UNPROBED* = ["curator/wayfarer"]
    ## List projects that nobody runs, so nobody waits for them.
    ##   Wayfarer is text of charter, and its code is example inside that text.
  DIRECTORIES_PAGE* = ["pages", "mockups"]
    ## List directories committed pages live in: kept pages, then one-off mock-ups.
  NAME_LANGUAGE = "Language"  ## Name enum that indexes table of shown words, by one name (XIII.1).
  DIRECTORIES_SHELL = [".claude", DIRECTORY_HOOKS]
    ## List root directories Shell may live in: command Claude Code runs, and hooks git runs.
  KINDS_PATH = "curator/overseer/src/kinds.nim"
    ## Locate registry named in finding for unregistered kind.


func nameProject*(directory: string): string =
  ## Read project folder name, i.e. last segment of project directory.
  directory.split('/')[^1]


func pathNimble*(directory: string): string =
  ## Read path of project's nimble file, which is named after its folder.
  directory & "/" & directory.nameProject & EXTENSIONS[Dialect.Package]


func directoryParent(path: string): string =
  ## Read directory part of path, empty at root.
  let cut = path.rfind('/')
  if cut < 0: "" else: path[0 ..< cut]


func directoryProject*(parts: seq[string]): string =
  ## Read project directory of path parts; empty when path lies inside no project.
  if parts[0] == CURATOR and parts.len >= 3:
    CURATOR & "/" & parts[1]
  elif parts[0] == CONTRIBUTOR and parts.len >= 4 and parts[1].findDomain.isSome:
    CONTRIBUTOR & "/" & parts[1] & "/" & parts[2]
  else:
    ""


func nimbleProject*(path: string): string =
  ## Read nimble file of project holding path.
  ##   Knoller reads tests, stubs and umbrella from it (`reports.nim` there).
  ##   Empty for path in no project, such as `koch.nim`.
  ##   Read from path alone: each project keeps `<project>.nimble` at its root, so file system
  ##     needs no lookup. Cost: package nested inside project reads as its project.
  let directory = path.split('/').directoryProject
  if directory.len == 0: "" else: directory.pathNimble


func directoriesProject*(tree: Tree): seq[string] =
  ## Collect project directories present, sorted.
  ##   Copied by install hook of `delegations.nimble`, which walks folders of clone.
  for e in tree:
    let directory = e.path.split('/').directoryProject
    if directory.len > 0 and directory notin result: result.add directory
  result.sort


func index(tree: Tree): Table[string, int] =
  ## Map path to position in tree.
  for i, e in tree: result[e.path] = i


func checkEntryIndex(path, child, holder, member: string): seq[Finding] =
  ## Report file directly inside folder that holds README.md and member folders only.
  if child != FILE_README:
    result.add finding(
      path,
      0,
      Check.IndexEntry,
      holder & " holds README.md and " & member & " folders only; got `" & child & "`.",
    )


func checkNameProject(path, name: string): seq[Finding] =
  ## Report project folder name outside grammar.
  if not name.isNameProject:
    result.add finding(
      path,
      0,
      Check.NameProject,
      "Project folder must match `[a-z][a-z0-9_]*`; got `" & name & "`.",
    )


func checkPage(path: string, parts: seq[string]): seq[Finding] =
  ## Report page outside project's page directories.
  let directory = parts.directoryProject
  for directory_page in DIRECTORIES_PAGE:
    if directory.len > 0 and path.startsWith(directory & "/" & directory_page & "/"): return
  result.add finding(
    path,
    0,
    Check.PlacePage,
    "Page outside `" & DIRECTORIES_PAGE.join("/` or `") & "/`; generated markup belongs under " &
      "`build/`; got `" & path & "`.",
  )


func checkEntry(e: Entry): seq[Finding] =
  ## Report entry outside layout or of unregistered kind.
  let parts = e.path.split('/')
  for directory in parts[0 ..< parts.high]:
    if directory in DIRECTORIES_UNTRACKED:
      result.add finding(
        e.path,
        0,
        Check.BuildTracked,
        "Build output and vendored source stay untracked (Article XI.3); got `" & directory & "/`.",
      )
      break
  if e.kind.isSome and e.kind.get in {Kind.Html, Kind.Svg}:
    result.add checkPage(e.path, parts)
  if e.kind.isSome and e.kind.get == Kind.Shell and parts[0] notin DIRECTORIES_SHELL:
    result.add finding(
      e.path,
      0,
      Check.PlaceShell,
      "Shell is hook glue of curator, and lives only in `" & DIRECTORIES_SHELL.join("/` or `") &
        "/` (CONTRIBUTOR.md, The language is Nim); got `" & e.path & "`.",
    )
  if e.kind.isNone:
    let (_, base, ext) = e.path.splitFile
    result.add finding(
      e.path,
      0,
      Check.KindFile,
      "File kind unread by checker; got `" & base & ext & "`.",
      help = "register it in `" & KINDS_PATH & "`",
    )
  if parts.len == 1:
    if parts[0] notin FILES_ROOT:
      result.add finding(
        e.path,
        0,
        Check.LayoutRoot,
        "Root file outside layout; got `" & parts[0] & "`.",
      )
    return
  let head = parts[0]
  if head in DIRECTORIES_ROOT: return
  if head == CURATOR:
    if parts.len == 2: result.add checkEntryIndex(e.path, parts[1], "Curator root", "project")
    elif not parts[1].isNameProject: result.add checkNameProject(e.path, parts[1])
    elif parts[1] notin PROJECTS_CURATOR:
      result.add finding(
        e.path,
        0,
        Check.RegistryCurator,
        "Curator project outside registry; got `" & parts[1] & "`.",
        help = "add it to `PROJECTS_CURATOR` of `domains.nim`",
      )
    return
  if head == CONTRIBUTOR:
    if parts.len == 2:
      result.add checkEntryIndex(e.path, parts[1], "Contributor root", "domain")
    elif parts[1].findDomain.isNone:
      result.add finding(
        e.path,
        0,
        Check.RegistryDomain,
        "Domain folder outside registry; got `" & parts[1] & "`.",
      )
    elif parts.len == 3:
      result.add checkEntryIndex(e.path, parts[2], "Domain folder", "project")
    else:
      result.add checkNameProject(e.path, parts[2])
    return
  result.add finding(
    e.path,
    0,
    Check.LayoutRoot,
    "Root directory outside layout; got `" & head & "`.",
  )


func isNamingLanguage(source: string): bool =
  ## Decide whether code of Nim source names enum `Language`, outside comments and strings.
  ##   String names society and book of Lojban, whose names hold that word.
  ##   Text with no such word is walked no further, since most files hold none.
  NAME_LANGUAGE in source and NAME_LANGUAGE in source.codeOnly.split(AllChars - IdentChars)


func checkLanguages(tree: Tree, directory: string): seq[Finding] =
  ## Report project whose page has no table of shown words, by first page that lacks one.
  let pages = tree.filterIt(
    it.kind == some(Kind.Html) and it.path.startsWith(directory & "/" & DIRECTORIES_PAGE[0] & "/")
  )
  if pages.len == 0: return
  let prefix_tests = directory & "/" & DIRECTORY_TESTS & "/"
  for e in tree:
    if e.kind != some(Kind.Nim) or not e.path.startsWith(directory & "/"): continue
    if not e.path.startsWith(prefix_tests) and e.content.isNamingLanguage: return
  result.add finding(
    pages[0].path,
    0,
    Check.TableWords,
    "Project shows page and names no enum `Language`, so its words stand in no table by " &
      "language (Article XIII.1).",
    help = "declare enum `Language`, and index table of each shown word by it (GUIDE.md, How to " &
      "show words)",
  )


func checkProject(tree: Tree, paths: Table[string, int], directory: string): seq[Finding] =
  ## Report missing project files, missing tests, nimble file faults, missing lock.
  for file in FILES_PROJECT:
    let path = directory & "/" & file
    if path notin paths: result.add finding(path, 0, Check.FilesProject, "Project file missing.")
  let
    prefix_tests = directory & "/" & DIRECTORY_TESTS & "/"
    probes = directory & "/" & PATH_PROBES
  if not tree.anyIt(it.path.startsWith(prefix_tests) and it.path != probes):
    result.add finding(
      directory & "/" & DIRECTORY_TESTS,
      0,
      Check.FilesProject,
      "Project tests missing.",
      help = "add at least one file under `tests/`",
    )
  if probes notin paths and directory notin DIRECTORIES_UNPROBED:
    result.add finding(
      probes,
      0,
      Check.ProbesProject,
      "Project holds no probe, so nothing says when it gets slower (Article VII.14).",
      help = "write one routine for each thing that somebody waits for (GUIDE.md, How to keep a " &
        "project from getting slower)",
    )

  # Ask that page of project takes its words from table by language.
  result.add tree.checkLanguages(directory)

  # Demand exactly one nimble file, named after project, and lock when it requires packages.
  let nimble = directory.pathNimble
  if nimble notin paths:
    result.add finding(nimble, 0, Check.FilesProject, "Project nimble file missing.")
  for e in tree:
    let is_nimble = e.path.endsWith(EXTENSIONS[Dialect.Package])
    if e.path.directoryParent == directory and is_nimble and e.path != nimble:
      result.add finding(
        e.path,
        0,
        Check.FilesProject,
        "Nimble file not named after project.",
        expected = some(nimble),
      )
  if nimble in paths:
    result.add checkPin(nimble, tree[paths[nimble]].content)
    let
      required = tree[paths[nimble]].content.requirements
      lock = directory & "/" & FILE_LOCK
    if required.len > 0 and lock notin paths:
      result.add finding(
        lock,
        0,
        Check.LockMissing,
        "Lock missing for required packages; got `" & required.join(", ") & "`.",
        help = "run `atlas pin`",
      )


func checkViewsRoot(tree: Tree, paths: Table[string, int]): seq[Finding] =
  ## Report top-level glossary missing, and root folder READMEs missing or misnamed.
  if "GLOSSARY.md" notin paths:
    result.add finding("GLOSSARY.md", 0, Check.ViewsRoot, "Top-level glossary missing.")
  for root in ROOTS:
    let path = root & "/" & FILE_README
    if path notin paths:
      result.add finding(path, 0, Check.ViewsRoot, "Root folder README missing.")
      continue
    if tree[paths[path]].content.firstNonBlank != "# " & root:
      result.add finding(
        path,
        1,
        Check.ViewsRoot,
        "Root folder README must open with `# " & root & "`.",
      )


func checkFileEntry(tree: Tree, paths: Table[string, int]): seq[Finding] =
  ## Report entry file missing, and `FILE_CLAUDE` that imports it on no line of its own, outside
  ##     code.
  ##   Line is read whole, so import indented as Markdown code counts as none.
  if FILE_ENTRY notin paths:
    result.add finding(FILE_ENTRY, 0, Check.FileEntry, "Entry file missing.")
  if FILE_CLAUDE notin paths: return
  if IMPORT_ENTRY notin tree[paths[FILE_CLAUDE]].content.fencedOut.splitLines:
    result.add finding(
      FILE_CLAUDE,
      0,
      Check.FileEntry,
      "`" & FILE_CLAUDE & "` imports entry file on line `" & IMPORT_ENTRY & "` of its own, " &
        "outside code, as Claude Code loads no import in code.",
    )


func checkViewsDomain(tree: Tree, paths: Table[string, int]): seq[Finding] =
  ## Report root and domain README files disagreeing with `DOMAINS`.
  if FILE_README in paths:
    let rows = tree[paths[FILE_README]].content.rowsTable
    for d in DOMAINS:
      if @[d.folder, d.name, d.theme] notin rows:
        result.add finding(
          FILE_README,
          0,
          Check.ViewsDomain,
          "Domain table lacks row `| " & d.folder & " | " & d.name & " | " & d.theme & " |`.",
        )
  for d in DOMAINS:
    let path = CONTRIBUTOR & "/" & d.folder & "/" & FILE_README
    if path notin paths:
      result.add finding(path, 0, Check.ViewsDomain, "Domain README missing.")
      continue
    let content = tree[paths[path]].content
    if content.firstNonBlank != "# " & d.name:
      result.add finding(
        path,
        1,
        Check.ViewsDomain,
        "Domain README must open with `# " & d.name & "`.",
      )
    if d.theme notin content.splitLines:
      result.add finding(
        path,
        0,
        Check.ViewsDomain,
        "Domain README lacks theme line `" & d.theme & "`.",
      )


func checkLayout*(tree: Tree): seq[Finding] =
  ## Report every layout violation in tree.
  let paths = tree.index
  for e in tree: result.add e.checkEntry
  for directory in tree.directoriesProject: result.add checkProject(tree, paths, directory)
  result.add checkViewsRoot(tree, paths)
  result.add checkFileEntry(tree, paths)
  result.add checkViewsDomain(tree, paths)
