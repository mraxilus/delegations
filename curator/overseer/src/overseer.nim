## Check repository against charter and CONTRIBUTOR.md; library umbrella.
##   Command line lives in root `koch.nim`, as Nim's own koch drives its repository.
##   This module composes static checks so koch holds dispatch only.
##   Module order is read from each module's own `import` line, never restated here.
##     Copy of graph drifts from graph.
##     Breaks Article I.5, which asks umbrella for `->` diagram.
##     Cost: reader derives order from imports rather than reading it in one place.
##
##   Cost: tool runs once per check, so no hot path exists.
##     So Article VII figures stay unmeasured by design.
##     Whole-tree audit time is recorded in PROVENANCE.md.
##   Cost: composition is `proc`, never `func`, since lock is read as JSON and Nim marks
##       `parseJson` effectful.
##     Every rule it composes stays pure.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, sequtils, sets, strutils, sugar, tables]
import ../../knoller/src/knoller
from ../../knoller/src/knoller/pools import mapParallel
import ./[
  checker, citations_rule, citations_section, coverage, dependencies, domains,
  duplicates, english, fences_charter, findings, font_families, form, glossary, homes,
  idioms, imports, justification, kinds, layout, names, packages_node, plan, prints, prompts, prose,
  prose_own, provenance,
  record, toolchain, tree, waits, workflows,
]
from ../../knower/src/knower import checkCap, checkFormLog, folderLog, isLog, rowsLog

export layout.Entry, layout.directoriesProject, layout.Tree


type
  RowUnread* = tuple[path, named: string]
    ## Define `Pruned` row shallow clone cannot read: its record, and commit it names.

  Context = object  ## Define what check of one file reads beside that file.
    directories: seq[string]  ## List folder of each project.
    paths: HashSet[string]  ## Hold path of each file of tree.
    glossaries: seq[(string, string)]  ## Pair path of each glossary of rules with its text.
    terms: Table[string, seq[string]]  ## Hold terms of each glossary, by its folder.
    stamp: string  ## Hold stamp of rules of tree.

  JobFile = object  ## Define one file to check, on thread that reads both in place.
    entry: ptr Entry
    context: ptr Context

  FindingsFile = object  ## Define findings of one file, in parts that report keeps apart.
    text, names, waits: seq[Finding]


func documents(tree: Tree, paths: openArray[string]): seq[string] =
  ## Read each file at paths as tree holds it, in order given; empty where absent.
  for path in paths:
    var content = ""
    for e in tree:
      if e.path == path: content = e.content
    result.add content


func documentsRules(tree: Tree): seq[string] =
  ## Read each rules document as tree holds it, in `RULES` order; empty where absent.
  tree.documents(RULES)


func stampRules*(tree: Tree): string =
  ## Compute stamp of rules documents as tree holds them, each without its sections of process.
  ##   Missing document digests empty.
  tree.documentsRules.stampRules


proc writeRowsRules*(root: string, tree: Tree): tuple[paths: seq[string], refusal: string] =
  ## Rewrite every project record's `Rules` row to tree's stamp, and list paths that changed.
  ##   Record is read from tree, as checks read it, and written back only when row moves.
  ##     So diff is that row alone, and duty 1's hand step is one subcommand.
  ##   Records are written together, whole or not at all (`writeFiles` of knoller).
  ##     Refusal says why system refuses one, and is empty where it takes each.
  let stamp_now = tree.stampRules
  var records: seq[(string, string)]
  for directory in tree.directoriesProject:
    let path = directory & "/PROVENANCE.md"
    for e in tree:
      if e.path != path: continue
      let written = e.content.rewriteRowRules(stamp_now)
      if written != e.content:
        records.add (root / path, written)
        result.paths.add path
  result.refusal = writeFiles(records)


proc findingsPruned*(
  root: string, tree: Tree; base: string; unread: var seq[RowUnread]
): seq[Finding] =
  ## Report `Pruned` row naming commit that never touched its record.
  ##   Report it too where its chain of rows misses one row of base names.
  ##   Both are read from git, and `unread` gains each row that history lacks.
  ##   Lives beside static pass rather than in it.
  ##     It lives there since form of row is pure check's, and existence of commit is git's.
  ##     Koch runs both under `check-files` and `check`.
  ##   Shallow clone lacks old commits (#1273).
  ##     So its log cannot tell commit git lacks from commit that never touched record.
  ##     Row whose commit log lacks and HEAD does not reach is unread there, and never finding.
  ##     So is row whose row of base HEAD does not reach, since commit fetched past cut reads
  ##         as no ancestor.
  ##     Koch names each (`reportUnread`), as read by hand in clone of depth 10, 2026-12-10.
  ##     Cost: wrong row passes in shallow clone, and so does row naming cut.
  ##       Log shows cut as adding each file.
  ##       `check-files` job fetches depth 0, so CI reads each row.
  ##     Cost: one `rev-parse` for each run, and in shallow clone one `merge-base` for each row
  ##         log or chain misses.
  ##     Rejected: fetch during check, which asks network of each check.
  ##   Plain log is read first, since it keeps merge commit that changed record on both sides.
  ##     Log that follows renames is read only where plain one misses.
  ##       Move of project carries record and history with it (#631), but `--follow` drops such
  ##           merge commit.
  ##     Cost: git pairs delete with similar add as rename, so such record inherits history.
  ##     Cost: second log for each row plain log misses, which true row reaches only after move.
  ##   Row of base bounds row of tree where HEAD holds base.
  ##     Chain of rows from row of tree reaches commit row of base names.
  ##       So it passes each prune of base.
  ##     Merge of base that keeps row of branch fails it (#1208).
  ##       It fails, since its chain skips what base pruned since fork.
  ##     Walk follows rows while they stay after that commit, so later edit keeping such row
  ##         fails too.
  ##     Rejected: ancestry of commit alone, which that edit passes.
  ##     Branch lacking base bounds nothing, since it lost nothing yet and row of base fails its
  ##         log.
  ##       `koch check` judges merge before push.
  ##     Base git cannot read, or whose record holds no row, bounds nothing.
  ##     Cost: one `git show` and two `merge-base` for each step of chain, and one for HEAD.
  ##     Cost: prune of branch before merge, of lines base lacks, has no chain reaching both prunes.
  ##       Such prune runs again after merge.
  proc isLogged(path, named: string; should_follow: bool): bool =
    ## Tell whether log of record holds named commit, following renames on request.
    var arguments = @["log", "-z", "--format=%H"]
    if should_follow: arguments.add "--follow"
    arguments.add ["--", path]
    fieldsGit(root, arguments).anyIt(it.strip.startsWith(named))

  proc isReaching(path, named, earlier: string): bool =
    ## Tell whether chain of rows from named commit reaches `earlier`, or commit git cannot read.
    var step = named
    while step.isIdCommit and root.isAfter(step, earlier):
      if root.isAfter(earlier, step): return true  # Same commit.
      step = root.textAt(step, path).pruned

  let
    is_holding_base = root.isAfter("HEAD", base)
    is_shallow = root.isShallow
  for directory in tree.directoriesProject:
    let path = directory & "/PROVENANCE.md"
    for e in tree:
      if e.path != path: continue
      let named = e.content.pruned
      if not named.isIdCommit: continue
      if not isLogged(path, named, should_follow = false) and
          not isLogged(path, named, should_follow = true):
        if is_shallow and not root.isReached(named):
          unread.add (path: path, named: named)
          continue
        result.add finding(
          path,
          0,
          Check.RowPruned,
          "`" & PRUNED & "` must name commit that touched this record; got `" & named & "`.",
        )
        continue
      let earlier = if is_holding_base: root.textAt(base, path).pruned else: ""
      if not earlier.isIdCommit or isReaching(path, named, earlier): continue
      if is_shallow and not root.isReached(earlier):
        unread.add (path: path, named: named)
        continue
      result.add finding(
        path,
        0,
        Check.RowPruned,
        "`" & PRUNED & "` must name `" & earlier & "`, which row of `" & base &
          "` names, or commit whose chain of rows reaches it; got `" & named & "`.",
      )


proc findingsPruned*(root: string, tree: Tree; base: string = "origin/" & MAIN): seq[Finding] =
  ## Report `Pruned` row as above, where caller names no row history lacks, as `edit` hook does.
  var unread: seq[RowUnread]
  findingsPruned(root, tree, base, unread)


func isCodeContributor(path: string, directories: openArray[string]): bool =
  ## Decide whether path is contributor's own code.
  ##   Such path is inside contributor project, and not one of its records.
  ##     Curator may write records too.
  for directory in directories:
    if directory.startsWith(CONTRIBUTOR & "/") and path.startsWith(directory & "/"):
      return path[directory.len + 1 .. ^1] notin FILES_PROJECT


proc findingsLock(tree: Tree, directories: openArray[string]): seq[Finding] =
  ## Compare each project's lock against its nimble file: copy, name of copy, and commits.
  ##   Tree is read here rather than in `layout.nim` so layout rules stay pure text over paths.
  ##     Reading lock needs JSON, which Nim marks effectful.
  for directory in directories:
    let
      path_nimble = directory.pathNimble
      path_lock = directory & "/" & FILE_LOCK
    var
      nimble, lock: string
      found_lock = false
    for e in tree:
      if e.path == path_nimble: nimble = e.content
      elif e.path == path_lock:
        lock = e.content
        found_lock = true
    if found_lock:
      result.add checkNimbleLock(path_nimble, path_lock, lock, nimble)
      result.add checkNameNimble(path_nimble, path_lock, lock)
      result.add checkCommitsLock(path_nimble, lock, nimble)


func isGlossary(path: string, directories: openArray[string]): bool =
  ## Decide whether path is glossary of rules: that of root, or one at root of project.
  path == GLOSSARY_ROOT or directories.anyIt(path == it & "/" & GLOSSARY_ROOT)


proc checkFile(job: JobFile): FindingsFile {.gcsafe.} =
  ## Run most checks that read one file at time, over file of registered kind.
  ##   It writes nothing that other thread reads, so files share cores (`pools.nim` of knoller).
  ##     Read by hand, 2026-12-27, since `gcsafe` refuses less.
  ##       Compiler then refuses global that holds memory of its own, and passes write of number,
  ##           or write through pointer of job.
  template e: untyped = job.entry[]
    ## Alias entry, since `let` would copy its text.
  template context: untyped = job.context[]
    ## Alias context, since `let` would copy it.
  if e.path.isGlossary(context.directories): result.text.add checkGlossary(e.path, e.content)
  let rule = e.kind.get.rule
  if rule.syntax == Syntax.Binary: return  # Its content is unread, and `checkPrints` holds it.
  result.text.add checkForm(e.path, e.content, rule)
  if rule.is_prose: result.text.add checkProse(e.path, e.content, rule.syntax)
  result.text.add checkJustification(e.path, e.content, rule)
  if e.kind.get == Kind.Markdown:
    result.text.add checkEnglish(e.path, e.content, e.path.termsPath(context.terms))
    # Charter teaches by fences of Nim, so checks of Nim source read each (`D2 a` of #1192).
    if e.path in RULES: result.text.add checkFencesCharter(e.path, e.content)
    # Root files and curator records are held to glossary's people words.
    #   Contributor prose is its own, and glossary itself lists words it avoids.
    let is_governed = '/' notin e.path or e.path.startsWith(CURATOR & "/")
    if is_governed and not e.path.endsWith("GLOSSARY.md"):
      result.text.add checkWordsPeople(e.path, e.content)
  if e.path in PATHS_PROMPT: result.text.add checkPrompt(e.path, e.content)
  # Constitution opens each start through import of `CLAUDE.md`, so it holds cap of its own.
  if e.path == PATH_CONSTITUTION: result.text.add checkSizeConstitution(e.path, e.content)
  # Each file of log of claims reads as figures read it (#1049).
  if e.path.isLog: result.text.add checkFormLog(e.path, e.content)
  # Checker's own project names these families as data and carries fixture pages.
  #   So it would report itself.
  #   It holds no presentation target of its own to check.
  #   Paths of one machine it names as fixtures, for same reason.
  if not e.path.startsWith(DIRECTORY_OVERSEER & "/"):
    result.text.add checkFontFamilies(e.path, e.content)
    if e.kind.get != Kind.Markdown: result.text.add checkPathsMachine(e.path, e.content)
  if rule.has_guide:
    result.text.add checkIdioms(
      e.path, e.content, e.kind.get.dialect, e.path.nimbleProject).toFindings
  for directory in context.directories:
    if e.path == directory & "/PROVENANCE.md":
      result.text.add checkProvenance(e.path, e.content, context.stamp)
      result.text.add checkCitations(
        e.path, e.content, directory & "/" & DIRECTORY_TESTS & "/", context.paths)
      result.text.add checkRecord(e.path, e.content)

  # Names: every Nim file is held to words glossaries admit, root and its own project.
  #   Acronyms are among them, which knoller reads no glossary for.
  #   Binding of entry block is its own rule.
  #   So is prefix call of verb of generation (V.3, STYLE.md §5).
  if e.kind.get in [Kind.Nim, Kind.NimScript, Kind.Nimble]:
    let exempt = context.glossaries.exemptions(e.path)
    result.names.add toFindings(checkNames(e.path, e.content, exempt))
    result.names.add toFindings(checkBlockEntry(e.path, e.content))
    result.names.add toFindings(checkGenerations(e.path, e.content))
    result.names.add checkAcronyms(e.path, e.content, exempt)

  # Fixed waits: drive code of every project, checker's own included.
  #   Its suite holds names as strings, which Nim source is read without.
  if e.path.isCodeDrive(context.directories):
    result.waits.add checkWaits(e.path, e.content, e.kind.get)


proc checkFileNamed(job: JobFile): FindingsFile {.gcsafe.} =
  ## Check file, and name it where check raises, since thread hands over message alone.
  ##   No suite reaches it, since no check raises on any text that fixtures hold.
  try: job.checkFile
  except CatchableError as error:
    raise newException(CatchableError, job.entry.path & ": " & $error.name & ": " & error.msg)


proc auditTree*(tree: Tree, only = ""): seq[Finding] =
  ## Run every static check over tree.
  ##   Path `only` asks for findings of that file alone, as `edit` hook reads after each write.
  ##     Check that reads one file at time then reads that file alone.
  ##     Check that joins files still reads tree, and its finding elsewhere drops.
  ##     Verified by `suites/test_overseer.nim`, for each file of its tree.
  ##   Checks of `checkFile` run on every core, since they take most of pass (#1953).
  ##     Findings keep order of one thread, which same suite holds.
  ##     Rest runs on one core: check that joins files, and some that read one, as `checkMentions`.
  ##     Cost: pass takes every core while it runs.
  template isAsked(path: string): bool =
    ## Decide whether finding of file at path is asked for.
    only.len == 0 or path == only
  result = tree.checkLayout

  # Checker version is derived from checker project's pin, so it is never stated twice. Every
  #   workflow installing compiler, not checker's alone: second one drifts unwatched otherwise.
  let pin_checker = tree.pin(DIRECTORY_OVERSEER)
  if pin_checker.isSome:
    for e in tree:
      if e.path.startsWith(DIRECTORY_WORKFLOW):
        result.add checkVersionChecker(e.path, e.content, pin_checker.get)
  for directory in PROJECTS_IMPORTED:
    result.add checkPinImported(directory.pathNimble, tree.pin(directory), pin_checker)

  # Every workflow, not just checker's: grant its steps outrun is `403` on runner and nothing
  #   readable here.
  for e in tree:
    if e.path.startsWith(DIRECTORY_WORKFLOW):
      result.add checkScopes(e.path, e.content)
      result.add checkWindow(e.path, e.content, DAYS_RECENT)
      result.add checkWeekday(e.path, e.content)
      result.add checkLimits(e.path, e.content)
      result.add checkGate(e.path, e.content)
    if e.path.startsWith(DIRECTORY_WORKFLOW) or e.path.startsWith(DIRECTORY_ACTION):
      result.add checkActions(e.path, e.content)

  # Checker holds itself to rules it holds everything else to, from tree as git shows it.
  var
    paths_check, sources_check, sources_suite: seq[string]
    source_koch, source_curator: string
  for e in tree:
    if e.path.isExporting:
      paths_check.add e.path
      sources_check.add e.content
    if e.path.isCalling: sources_suite.add e.content
    if e.path == PATH_KOCH: source_koch = e.content
    if e.path == PATH_CURATOR: source_curator = e.content
  result.add checkExportsDead(paths_check, sources_check, sources_suite)
  result.add checkSuites(tree.mapIt(it.path))
  result.add checkSubcommands(source_koch, source_curator)
  result.add checkOptions(source_koch)
  let
    subcommands = source_koch.subcommandsDispatch
    directories = tree.directoriesProject
  if subcommands.len > 0:
    for e in tree:
      if e.kind.isSome and e.path.isAsked and not e.path.isCodeContributor(directories):
        result.add checkMentions(e.path, e.content, subcommands)

  # Each section of process stamp leaves out stands in its document, absent document included.
  #   So list cannot rot.
  for k, document in tree.documentsRules: result.add checkSectionsProcess(RULES[k], document)
  # Each citation of section names section its document holds, in every file audit reads.
  result.add tree.checkCitationsSection
  # Each citation of rule, as `VI.5`, names rule its articles hold (`D1 a` of #1192).
  result.add tree.checkCitationsRule
  # Each project list of own prose names stands in tree, and so does each suite its entry demands.
  result.add tree.checkProjectsProseOwn(PROJECTS_PROSE_OWN)
  # Each published page that project links stands in its table of pages (#2008).
  result.add tree.checkHomes
  # Each print file is small, has its program, and has suite that repeats it (#2123).
  result.add tree.checkPrints
  # Import by path stays inside its project, but among projects of checker (D1 of #927).
  #   Build script reaches no package, since it runs before any restore (D1 of #927).
  result.add tree.checkImportsProject
  result.add tree.checkImportsScript
  # Curator project takes parser of language for its suites, and nothing else of contributor.
  result.add tree.checkImportsCurator
  # Script takes base JavaScript, Node built-ins and tools of list alone (#1045).
  result.add tree.checkPackagesNode
  result.add tree.findingsLock(directories)
  var
    context = Context(directories: directories, stamp: tree.stampRules)
    documents: seq[(string, string)]
  for e in tree:
    context.paths.incl e.path
    let (folder, name) = e.path.splitPath
    # Terms of each glossary, keyed by its folder, so prose may write word its glossary defines
    #     (#1149).
    #   Glossary below root of project keys no project, and so serves none.
    if name == GLOSSARY_ROOT: context.terms[folder] = e.content.termsIn  # Empty folder at root.
    if e.path.isGlossary(directories) and e.kind.isSome:
      context.glossaries.add (e.path, e.content)
    if e.kind == some(Kind.Markdown): documents.add (e.path, e.content)

  # Check files side by side, since checks of one file take most of pass (#1953).
  let
    jobs = collect:
      for e in tree:
        if e.kind.isSome and e.path.isAsked: JobFile(entry: e.addr, context: context.addr)
    parts = jobs.mapParallel(checkFileNamed)
  for part in parts: result.add part.text
  result.add checkStandardsAcross(context.glossaries)
  result.add checkDuplicates(documents)

  # Log of claims of each project holds at most its cap over its files (#1049, #1676).
  var rows_by_project: CountTable[string]
  for e in tree:
    if e.path.isLog: rows_by_project.inc e.path.folderLog, e.content.rowsLog
  for (folder, count) in rows_by_project.pairs: result.add checkCap(folder, count)

  # Coverage reads project whole: font faces it names anywhere against characters it writes
  #     anywhere.
  #   Checker's own project names every font face as data.
  #   So exemption of font families check holds here too.
  for directory in directories:
    if directory != DIRECTORY_OVERSEER: result.add tree.checkCoverage(directory)

  # TypeScript: project holding `.ts` carries `tsconfig.json` at its root, with its flags set.
  for directory in directories:
    if not tree.anyIt(it.path.startsWith(directory & "/") and it.path.endsWith(".ts")): continue
    let path_config = directory & "/tsconfig.json"
    var found_config = false
    for e in tree:
      if e.path == path_config:
        found_config = true
        result.add checkTsconfig(e.path, e.content)
    if not found_config:
      result.add finding(
        path_config,
        0,
        Check.ConfigTypescript,
        "Project holding TypeScript carries `tsconfig.json` at its root (CONTRIBUTOR.md, " &
          "TypeScript).",
      )

  for part in parts: result.add part.names
  for part in parts: result.add part.waits

  # Drop what checks across files found elsewhere, where one file is asked for.
  if only.len > 0: result.keepItIf(it.path == only)
