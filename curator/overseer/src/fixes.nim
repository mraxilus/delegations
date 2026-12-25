## Fix source in place where check names one mechanical fix (`koch fix`), inside branch scope.
##   Fixers reading text of one file alone are knoller's (`curator/knoller`).
##     Knoller runs them in one chain until source settles (`formatted`).
##   This module selects files, and applies fixers that need more than one file's text.
##     It hands rest to knoller, and refuses any write outside scope.
##   Fix writes kind whose language has style guide alone (`RuleKind.has_guide`).
##     Fixer applies guide, and STYLE.md is guide of Nim alone.
##     So Nim, NimScript and nimble are written, and every other kind passes through.
##     Checks read every kind still; finding in Markdown, TypeScript, YAML or shell stays for hand.
##     Each kind of Nim is dialect of knoller: `.nim` module, `.nims` script, `.nimble` package.
##   Needless parentheses go where parser of project's own compiler proves it (X.4):
##     Knoller's chain asks (`Fix.asked`).
##     `fixProven` runs compiler of each pin asked once on all its sources (`answered`).
##     It holds answers by path in `Context`.
##     It fixes again each entry that asked, at most `ASKS_MAX` times.
##   Pin is that of project holding file, driver's for root file.
##     It is served as `resolve` of knoller serves it.
##     So each project reads with grammar of its pin.
##       2.2.12 lexes as names glyphs that 2.4.0 lexes as operators.
##     Pin nothing serves proves nothing, and run prints why.
##   Fixer whose rule needs more than text of one file runs first, once, on source as given.
##   Such fixers, from what `initContext` reads, are these:
##     Renames of abbreviation (V.6), to case of name's kind (V.1, V.11), and to cut of V.2.
##       Words of project decide cut (`cuts.nim`).
##       Each rename runs across files, planned whole or refused whole (`names.nim`,
##           `rewrites.nim`).
##       One rename stands where several rules ask at one name.
##     Type conversion `x.T` (`conversions.nim`), each from semantic pass (`symbols.nim`).
##     Alias of each landmark index (V.8), from names of project (`packages.nim`).
##     Marker of each private symbol sibling reaches, and drop of each `{.all.}` reaching none
##         (STYLE.md §5).
##       Both come from uses compiler reads (`markers.nim`).
##     `func` of each `proc` compiler proves pure (STYLE.md §1, `purity.nim`).
##     Then dead export of checker (`checker.nim`), whose `*` goes where its own module calls it.
##   Marker moves trailing doc to next line, so each later report traces back to line as given.
##   Fix of named files reads tree whole, and rename writing file it leaves out is refused.
##   File holding candidate that compiles on no backend is left to hand, with its error.
##   Nimble file whose copy `atlas.lock` holds (`nimbleFile`) is never written.
##     Layout checks read none of it.
##     Rewrite would leave lock's copy stale, and Atlas reads that as change of package.
##   File of project whose prose stays in its own language takes no fixer of articles.
##     Its fence note counts none (`prose_own.nim`).
##     Knoller takes that as mode of each file (`should_drop_articles`).
##       List is policy of this repository, which knoller holds none of.
##   Knoller reads tests, stubs and umbrella from nimble file nearest each file.
##     Its caller finds that file; koch gives that of project holding it (`nimbleProject`).
##   Knoller reads what other modules of project tell fixer of one file.
##   `initContext` reads it over tree by project:
##     Whether file declares `formatValue`.
##     Constants each module exports.
##     Defaults of configurations.
##     Names of its modules, with aliases of library it builds on.
##       No file of tree holds that library, so caller reads it from disk.
##   Uses of private symbols and pure routines come from compiler, and library from disk:
##     `readFacts` reads them under root through readers of knoller's command line.
##       Readers are `resolveMarkers`, `resolvePures` and `modulesLibrary`, so both read alike.
##     Koch passes them to `initContext`, as it passes answers of semantic pass.
##   Finding of rule resting on context that fix leaves stays for hand.
##     Knoller's command line leaves it so too.
##     Findings stay so for these:
##       Marker and `func` no edit writes.
##       Index whose alias no edit writes.
##       Call of constructor, which no fix writes (STYLE.md §5).
##   Rename refused stays as finding of its rule.
##     Reason stands as its help, and new name as value expected, none where it clashes.
##     Knoller gives them so (`helpRefused`, `expectedRefused`).
##   Entry block refused gives reason as help in words of knoller's own report (`checkBlockEntry`).
##     So no copy of them stands here.
##     Cost: one more read of entry block, in file whose move fix refuses.
##   Text refuses first, in order of knoller's planner (`planText`, ruling D1 of #1128).
##     It refuses before any answer of semantic pass.
##     So file that compiles on no backend gives clash of text in both tools.
##     So does global new name would shadow.
##   Fenced line of rule reading names counts in note of its fence, which reads names too.
##   File whose uses or pures compiler resolved none prints note, with reason.
##   Knoller reads fixed waits where its caller says file is drive code.
##     Koch says so of `tests/` and `tools/` of each project (`waits.isCodeDrive`).
##     So fence note counts them where static pass reads them.
##   `checkFormatting` holds every check whose findings these fixers clear and static pass does not
##       run yet.
##     That holds but for `comment-form` and `doc-summary`.
##       Static pass reads those off fenced lines already (`prose.nim`).
##     Pull request wiring its tree form lands once rest of tree is clean (CURATOR.md, duty 3).
##       Its tree form is one line in `auditTree`.
##     Exact banners it holds, static pass reads already (`form.nim`), since no project breaks them.
##   Fix takes every rule but experimental one (`RULES_LIBRARY`, ruling 7258512260 of #1130):
##     Pass of rule it leaves out asks nothing, and edit and fixer of it write nothing.
##     Its report renders as no finding (`toFindings`), so experimental rule gates no push.
##     Each gate reads rules its caller passes, `Context.rules` past `initContext`.
##       So suite reaches each gate with every rule but one while no rule is experimental.
##   Scope: every path fix would write goes through `scope.checkScope` for branch. One path
##     outside refuses every write, so run writes all it planned or nothing. Curator branch
##     thus never writes contributor code (`checkPropagation`), as CURATOR.md duty 11 asks.
##   Named path is file git lists, or directory holding such files.
##   Name matching nothing is finding, so typo never passes as fix of nothing.
##
##   Cost: fix reaches only what checks name; layout no check reads stays with reading.
##   Cost: `main` passes scope as merge target, so fix there writes wherever it finds rewrite.

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, sequtils, sets, strutils, tables]
import ../../knoller/src/knoller
from ../../knoller/src/knoller/command import
  Listings, modulesLibrary, resolveMarkers, resolvePures
from ../../knoller/src/knoller/pools import mapParallel
import ./[
  checker, findings, glossary, kinds, layout, names, plan, prose_own, scope, symbols, toolchain,
  waits,
]



type  #  Define what fixers read, what they write, and one job of pool.

  Context* = object
    ## Define what whole tree and semantic pass tell fixer of one file that its text cannot:
    ##   rule read across modules, and symbol each name resolves to.
    dead: seq[(string, string)]  ## List path and name of each export no other module names.
    answers: Table[string, Answer]  ## Hold semantic pass's answer for each file asked, by path.
    plans: seq[Plan]  ## List rename of each declaration coining abbreviation, planned or refused.
    proofs: Table[string, Proofs]  ## Hold answers of parser of project's compiler, by path.
    formatting: seq[string]
      ## List nimble file of each project declaring `formatValue`, whose interpolated strings never
      ##   join.
    configurations: Table[string, Configurations]
      ## Hold defaults of configurations of each project, read from its modules, by nimble file.
    constants: Table[string, seq[string]]
      ## List constants modules of each project export, read as fixed by build, by nimble file.
    names: Table[string, NamesPackage]
      ## Hold names of each project, aliases of library it builds on among them, by nimble file.
    uses: Table[string, Uses]
      ## Hold use of each private symbol and `{.all.}` of each file, by path.
    pures: Table[string, Pures]
      ## List each `proc` compiler checks as `func` in each file, by path.
    rules: set[Rule] = RULES_LIBRARY
      ## Select rules fix takes: pass, edit and finding of rule left out are none.

  Fixed* = tuple
    ## Define what fix of entries writes and reports, and what it asks parser.
    written: seq[Entry]  ## List each entry to write, with new text.
    fixed, refused, left: seq[Finding]  ## List rewrites, scope findings, findings left.
    warned: seq[Finding]
      ## Note fence that keeps its lines, debug output, or file fixers do not settle.
    asked: seq[(string, string)]  ## List path and source chain asks parser, no answer held yet.

  JobEntry = object
    ## Define one entry `fixEntry` fixes on thread of pool.
    ##   Locked paths and context stay in caller, read in place.
    ##     Each copy would hold names of each project and every plan.
    entry: Entry  ## Hold entry to fix.
    locked: ptr seq[string]  ## List path of each nimble file whose copy lock holds.
    context: ptr Context  ## Hold what tree, semantic pass and parser tell fixer.


const ASKS_MAX = 8
  ## Bound rounds of asking parser, as knoller's command line takes (`command.nim`).


func nimblesLocked*(tree: Tree): seq[string] =
  ## Read path of each nimble file whose copy `atlas.lock` beside it holds.
  nimblesLocked(tree.mapIt((it.path, it.content)))


func checkFormatting*(path, source: string; kind: Kind): seq[Report] =
  ## Report each rule `koch fix` clears in full in source of Nim syntax.
  ##   Source is read as knoller reads its dialect (`checkFormatting` there).
  ##   Other kind is read by none.
  if kind.rule.syntax != Syntax.Nim: return
  checkFormatting(
    path,
    source,
    kind.dialect,
    nimble = path.nimbleProject,
    should_drop_articles = not path.isProseOwn,
    should_read_sentences = not path.isProseOwn,
  )


func checkFormatting*(tree: Tree): seq[Finding] =
  ## Report each rule `koch fix` clears over every file of tree.
  ##   Nimble file whose copy `atlas.lock` holds is read by none.
  let locked = tree.nimblesLocked
  for e in tree:
    if e.kind.isNone or e.path in locked: continue
    result.add checkFormatting(e.path, e.content, e.kind.get).toFindings


func entriesNamed*(
  tree: Tree, names: openArray[string]
): tuple[entries: seq[Entry], unknown: seq[Finding]] =
  ## Select entries names give, each once: file git lists, or every file under directory.
  ##   Name matching nothing is reported, never skipped.
  var seen = initHashSet[string]()
  for name in names:
    var path = name.strip(leading = false, chars = {'/'})
    if path.startsWith("./"): path = path[2 .. ^1]
    var found_file = false
    for e in tree:
      if e.path != path and not e.path.startsWith(path & "/"): continue
      found_file = true
      if seen.containsOrIncl(e.path): continue
      result.entries.add e
    if not found_file:
      result.unknown.add finding(
        path,
        0,
        Check.NameUnknown,
        "Name matches no file git lists; got `" & name & "`.",
      )


func isKindNim(e: Entry): bool =
  ## Decide whether entry is of kind fix writes: Nim, NimScript or nimble.
  e.kind.isSome and e.kind.get.rule.has_guide


func scopeRename(tree: Tree, rename: Rename): seq[(string, string)] =
  ## Read Nim files rename may reach.
  ##   For local binding, which no other module names, that is declaring file alone.
  ##   Else it is its project, and root files, which import across projects (`koch.nim`).
  let directory = rename.path.split('/').directoryProject
  for e in tree:
    if not e.isKindNim: continue
    if rename.is_local and e.path != rename.path: continue
    if e.path.split('/').directoryProject == directory or '/' notin e.path:
      result.add (e.path, e.content)


func namesProjects(
  tree: Tree, libraries = initTable[string, seq[string]]()
): Table[string, NamesPackage] =
  ## Read names of each project from its `.nim` modules (`namesPackage`).
  ##   Read aliases of library it builds on too, as `libraries` holds its modules, by nimble file.
  ##   Empty name stands for files at root, which lie in no project.
  var modules: Table[string, seq[string]]
  for e in tree:
    if e.path.endsWith(".nim"): modules.mgetOrPut(e.path.nimbleProject, @[]).add e.content
  for project, sources in modules:
    result[project] = namesPackage(sources, libraries.getOrDefault(project))


func namesEntries*(
  tree: Tree, entries: openArray[Entry], libraries = initTable[string, seq[string]]()
): Table[string, NamesPackage] =
  ## Read names of each project entries name, as `namesProjects` reads them over whole tree.
  ##   Names of project read its own files alone.
  ##   Fixer of entry reads names of its own project alone, so other project asks none.
  let nimbles = entries.mapIt(it.path.nimbleProject).deduplicate
  tree.filterIt(it.path.nimbleProject in nimbles).namesProjects(libraries)


func renames*(
  tree: Tree,
  entries: openArray[Entry],
  locked: openArray[string],
  names: Table[string, NamesPackage],
  rules = RULES_LIBRARY,
): seq[Plan] =
  ## Read rename of each declaration in entries, and refusal known before semantic pass.
  ##   Rename is read as names check reads it, with words glossaries admit.
  ##   Kinds of rename are these:
  ##     Coined abbreviation (V.6).
  ##     Case of name's kind (V.1, V.11), which spells abbreviation out too and takes its place.
  ##     Name cut (V.2), from axis values and words of project (`names`).
  ##       Cut joins case rename of same declaration into one rename of rule of case (`composed`).
  ##   Read none of rule `rules` leaves out.
  ##   Refusal of new name itself keeps its clash (`Plan.is_clash`), so finding expects no name
  ##     that fix refused (#1138).
  let directories = tree.directoriesProject
  var glossaries: seq[(string, string)]
  for e in tree:
    if e.path == GLOSSARY_ROOT or directories.anyIt(e.path == it & "/" & GLOSSARY_ROOT):
      glossaries.add (e.path, e.content)
  for e in entries:
    if not e.isKindNim or e.path in locked: continue
    let
      exempt = glossaries.exemptions(e.path)
      package = names.getOrDefault(e.path.nimbleProject)
      cut =
        if Rule.CutName in rules: renamesCut(e.content, package.axes, package.words, exempt)
        else: @[]
      recased = renamesCase(e.content, exempt).filterIt(it.rule in rules).composed(cut)
      abbreviations =
        if Rule.Abbreviation in rules: renamesAbbreviation(e.content, exempt) else: @[]
    for (line, column, name, renamed) in abbreviations:
      if recased.anyIt(it.line == line and it.column == column): continue
      let rename = Rename(
        path: e.path,
        line: line,
        column: column,
        name: name,
        renamed: renamed,
        rule: Rule.Abbreviation,
      )
      result.add Plan(rename: rename)
    for r in recased:
      let rename = Rename(
        path: e.path,
        line: r.line,
        column: r.column,
        name: r.name,
        renamed: r.renamed,
        rule: r.rule,
        is_local: r.is_local,
      )
      result.add Plan(rename: rename, refusal: r.refusal, is_clash: r.is_clash)


func queriesSemantic*(
  tree: Tree,
  entries: openArray[Entry],
  locked: openArray[string],
  renamed: openArray[Plan],
): seq[Query] =
  ## Build what fixers of entries ask semantic pass.
  ##   They ask each type conversion candidate (STYLE.md §5).
  ##   They ask every site of each name rename would write, across its scope, as `renamed` holds
  ##       them (`renames`).
  ##     Rename is of abbreviation (V.6), case (V.1, V.11) or cut (V.2).
  ##   File fix leaves as written, and rename refused already, ask nothing.
  ##   One query holds all one file is asked.
  var asked: seq[Query]
  for e in entries:
    if e.isKindNim and e.path notin locked: asked.add queryConversion(e.path, e.content)
  for planned in renamed:
    if planned.refusal.len > 0: continue
    asked.add planned.rename.queries(tree.scopeRename(planned.rename))
  for query in asked:
    if query.sites.len == 0 and query.names.len == 0: continue
    var k = result.mapIt(it.path).find(query.path)
    if k < 0:
      result.add Query(path: query.path)
      k = result.high
    for site in query.sites:
      if site notin result[k].sites: result[k].sites.add site
    for name in query.names:
      if name notin result[k].names: result[k].names.add name


func queriesSemantic*(
  tree: Tree, entries: openArray[Entry], locked: openArray[string] = []
): seq[Query] =
  ## Build what fixers of entries ask semantic pass, as full form does.
  ##   Each rename is read from names of each project of tree.
  ##   Cut reads them so, as library adds no axis value or word.
  queriesSemantic(tree, entries, locked, renames(tree, entries, locked, tree.namesProjects))


proc checkConversions*(
  root: string, tree: Tree, directories: openArray[string], rules = RULES_LIBRARY
): tuple[found: seq[Finding], warned: seq[Finding]] =
  ## Report each type conversion `x.T` in Nim files under directories (STYLE.md §5).
  ##   Report each as semantic pass settles it, so check reports what fix rewrites (D1 of #558).
  ##   File holding no candidate asks nothing.
  ##   File pass cannot resolve gives note at its path, with reason and no article, under rule
  ##       `type-conversion`.
  ##     It finds nothing there.
  ##   Report holds none where `rules` takes no such rule.
  if Rule.Conversion notin rules: return
  var queries: seq[Query]
  for e in tree:
    if not e.isKindNim or not directories.anyIt(e.path.startsWith(it & "/")): continue
    let query = queryConversion(e.path, e.content)
    if query.sites.len > 0: queries.add query
  for answer in resolve(root, tree, queries):
    if answer.reason.len > 0:
      result.warned.add finding(
        answer.path,
        0,
        "Type conversion stays unread, since semantic pass resolved no name; got `" &
          answer.reason & "`.",
        rule = Rule.Conversion.id,
      )
      continue
    for e in tree:
      if e.path == answer.path:
        result.found.add checkConversions(e.path, e.content, answer).toFindings


proc readFacts*(
  root: string, entries: openArray[Entry], locked: openArray[string] = [], rules = RULES_LIBRARY
): tuple[
  uses: Table[string, Uses], pures: Table[string, Pures], libraries: Table[string, seq[string]]
] =
  ## Read, from disk under root, what fixers of entries ask beyond semantic pass.
  ##   Semantic pass here is that of `queriesSemantic`.
  ##   It reads through knoller's own readers, so `koch fix` reads them as command line does.
  ##   By path, it reads use of each private symbol and `{.all.}` (`resolveMarkers`).
  ##   By path, it reads each `proc` compiler checks as `func` (`resolvePures`).
  ##   By nimble file, it reads modules of library each project builds on (`modulesLibrary`).
  ##     They lie under each `--path` of `nim.cfg` beside its nimble file.
  ##   Each reads project of file as git lists it there, one listing for both (`Listings`).
  ##     It reads with no define, as command line names none.
  ##   File at root lies in no project, so it asks none, as nimble file `locked` names asks none.
  ##   Pass of rule `rules` leaves out runs not.
  let
    absolute = root.absolutePath
    files = entries.filterIt(
      it.isKindNim and it.path notin locked and it.path.nimbleProject.len > 0,
    ).mapIt((it.path, it.content))
  var
    toolchains = initToolchains()
    listings = Listings()
  if Rule.UsedMarker in rules:
    result.uses = files.resolveMarkers("", absolute, toolchains, listings)
  if Rule.PureFunc in rules: result.pures = files.resolvePures("", absolute, toolchains, listings)
  var nimbles = initTable[string, string]()  # Absolute path of each nimble file, by tree's.
  for (path, _) in files: nimbles[path.nimbleProject] = absolute / path.nimbleProject
  let libraries = nimbles.modulesLibrary
  for nimble, path in nimbles:
    if path in libraries: result.libraries[nimble] = libraries[path]


func initContext*(
  tree: Tree,
  entries: openArray[Entry],
  answers: openArray[Answer],
  locked: openArray[string],
  uses: Table[string, Uses],
  pures: Table[string, Pures],
  names: Table[string, NamesPackage],
  renamed: openArray[Plan],
  rules = RULES_LIBRARY,
): Context =
  ## Read what tree and semantic pass tell fixers.
  ##   Dead exports of checker are read as static pass reads them.
  ##     It reads them from its modules, `koch.nim` and its suites.
  ##   Answer of each file asked is read.
  ##   Rename of each abbreviation, case and cut in entries is read, as `renamed` holds them
  ##       (`renames`).
  ##     Rename is refused by text before pass where knoller's planner refuses it so (`planText`).
  ##     Rename is refused where it would write file entries leave out.
  ##   By project, each file declaring `formatValue` is read.
  ##     So are constants its modules export, and defaults of its configurations.
  ##   Names of modules of each project pass through as `names` holds them by nimble file.
  ##     Aliases of library it builds on are among them.
  ##   So do use of each private symbol and `{.all.}` of each file, and each `proc` compiler checks
  ##       as `func` there.
  ##     `uses` and `pures` hold them by path (`readFacts`).
  ##   Fixers of entries take `rules` alone.
  var paths, sources, suites: seq[string]
  for e in tree:
    if e.path.isExporting:
      paths.add e.path
      sources.add e.content
    if e.path.isCalling: suites.add e.content
  result.dead = exportsDead(paths, sources, suites).deduplicate
  var modules: Table[string, seq[string]]
  for e in tree:
    if not e.path.endsWith(".nim"): continue
    if e.content.isDeclaringFormatValue: result.formatting.add e.path.nimbleProject
    modules.mgetOrPut(e.path.nimbleProject, @[]).add e.content
  for project, sources in modules:
    result.configurations[project] = readConfigurations(sources)
    result.constants[project] = sources.mapIt(it.constantsExported).concat
  result.names = names
  result.uses = uses
  result.pures = pures
  result.rules = rules
  for answer in answers: result.answers[answer.path] = answer
  let named = entries.mapIt(it.path)
  for planned in renamed:
    if planned.refusal.len > 0:  # refused before pass, clash kept, as knoller's planner keeps it
      result.plans.add planned
      continue
    let
      rename = planned.rename
      scope = tree.scopeRename(rename)
    var plan = rename.planText(scope)  # text refuses first, as knoller's planner refuses
    if plan.refusal.len == 0:
      var fenced = initTable[string, seq[int]]()
      for (path, source) in scope: fenced[path] = source.fence.lines
      plan = planRename(rename, scope, result.answers, fenced)
    for path in plan.edits.keys:
      if plan.refusal.len > 0: break
      if path notin named or path in locked:
        plan.refusal = "it would write `" & path & "`, which this fix leaves alone"
    result.plans.add plan


func initContext*(
  tree: Tree,
  entries: openArray[Entry] = [],
  answers: openArray[Answer] = [],
  locked: openArray[string] = [],
  uses = initTable[string, Uses](),
  pures = initTable[string, Pures](),
  libraries = initTable[string, seq[string]](),
  rules = RULES_LIBRARY,
): Context =
  ## Read what tree and semantic pass tell fixers, as full form does.
  ##   Names of each project are read from tree, aliases of library it builds on among them.
  ##     Modules of library are as `libraries` holds them by nimble file (`namesProjects`).
  ##   Renames of entries are read from those names.
  let
    names = tree.namesProjects(libraries)
    renamed = renames(tree, entries, locked, names, rules)
  initContext(tree, entries, answers, locked, uses, pures, names, renamed, rules)


func warnUnsettled*(path: string, fix: Fix): seq[Finding] =
  ## Warn that knoller's fixers leave source as written, since they do not settle it.
  ##   Warning is message knoller gives (`Fix.unsettled`), whole file, and no article.
  ##     Fault is tool's, and no rule of style.
  ##   None stands where source settles.
  ##   `koch fix` prints and counts it as knoller does, and fails run (`linesFix`, `codeFix`).
  if fix.unsettled.len > 0: result.add finding(path, 0, fix.unsettled)


func fixSource(
  path, source: string; kind: Kind; fence: Fence; context: Context
): tuple[source: string, fixed, left, warned: seq[Finding], asked: seq[string]] =
  ## Write edits semantic pass, compiler and tree settle, off fenced lines.
  ##   Then fix rest by knoller (`formatted`).
  ##   Every report names line of source as given.
  ##     It traces through marker that moves trailing doc to next line (`originApplied`).
  ##     Then it traces through chain.
  ##   Report of rule resting on context that no edit writes is left for hand:
  ##     Marker and `func`.
  ##     Rule reading names of project off fenced lines, which note of fence counts.
  ##   Source knoller cannot settle keeps those edits alone, with note that says why
  ##       (`warnUnsettled`).
  ##     Rename planned whole reaches other files too.

  # Write edits semantic pass, names of project and compiler settle, off fenced lines.
  #   Edits are written as knoller's command line writes them:
  #     Renames, conversions, alias of each landmark index.
  #     Then markers and `func`.
  #   Marker moving trailing doc to next line alone moves line.
  var semantic: seq[Edit]
  for plan in context.plans:
    if plan.refusal.len > 0 or path notin plan.edits: continue
    semantic.add plan.edits[path]
    for (file, line) in plan.lines:
      if file == path: result.fixed.add initReport(path, line, plan.rename.rule).toFinding
  if path in context.answers and Rule.Conversion in context.rules:
    let (edits, reports) =
      editsConversion(path, source, context.answers[path], fence.lines, semantic)
    semantic.add edits
    result.fixed.add reports.toFindings(context.rules)
  let
    names = context.names.getOrDefault(path.nimbleProject)
    landmarks = if Rule.AliasLandmark in context.rules: names.landmarks else: @[]
    (aliased, aliasing) = editsLandmark(path, source, landmarks, fence.lines, semantic)
  semantic.add aliased
  result.fixed.add aliasing.toFindings(context.rules)
  let
    uses = context.uses.getOrDefault(path)
    (marks, marked) = editsMarkers(path, source, uses, fence.lines, semantic)
  semantic.add marks
  let
    pures = context.pures.getOrDefault(path)
    (funcs, purified) = editsPure(path, source, pures, fence.lines, semantic)
  semantic.add funcs
  result.fixed.add toFindings(marked & purified, context.rules)

  # Leave for hand what no edit writes, in order of lines.
  #   That is:
  #     Each marker and `func` no edit writes.
  #     Each index alias edits leave, as choice of aliases.
  #     Each call of constructor, which no fix writes.
  #   Edit of marker or `func` answers one report of its rule on its line.
  #   Index is read again from source alias edits wrote, which keeps its lines.
  #     That is as knoller reads what fixers leave.
  #   Fence note counts fenced report of rule reading names, and reads no uses or pures.
  var
    unwritten = (marked & purified).mapIt((it.line, it.rule))
    kept: seq[Report]
  for report in checkMarkers(path, source, uses) & checkPure(path, source, pures) &
      checkLandmarks(path, source.applied(aliased), names.landmarks) &
      checkConstructors(path, source, names.calls):
    let
      at = unwritten.find((report.line, report.rule))
      is_warned = report.rule notin {Rule.UsedMarker, Rule.PureFunc} and
          report.line - 1 in fence.lines
    if at >= 0: unwritten.delete at
    elif not is_warned: kept.add report
  result.left = kept.sortedByIt(it.line).toFindings(context.rules)

  # Drop `*` of dead export, fenced lines read as `FENCED`; fix moving them is skipped. Fence
  #   reads edited source, whose lines marker may move, and each report traces back.
  var base = Fix(source: source.applied(semantic), origin: source.originApplied(semantic))
  let dead = context.dead.filterIt(it[0] == path).mapIt(it[1])
  if dead.len > 0:
    let
      fenced = base.source.fence
      masked = base.source.masked(fenced)
      step = fixExportsDead(path, masked, dead)
    if step.source.shapeFence == masked.shapeFence:
      base.source = step.source.restored(base.source, fenced)
      for f in step.fixed:
        var traced = f
        traced.line = base.traced(f.line)
        result.fixed.add traced

  # Run chain of knoller's fixers until source settles; unsettled source keeps edits above.
  #   Articles stay in file of project keeping its own prose (`isProseOwn`).
  #   Interpolated strings stay split in project declaring `formatValue`.
  #   Outline of such file reads indent alone (`should_read_sentences`, `D3 a` of #1235).
  let fix = base.chain(
    formatted(
      path,
      base.source,
      kind.dialect,
      context.proofs.getOrDefault(path),
      should_drop_articles = not path.isProseOwn,
      should_read_sentences = not path.isProseOwn,
      nimble = path.nimbleProject,
      has_format_value = path.nimbleProject in context.formatting,
      configurations = context.configurations.getOrDefault(path.nimbleProject),
      constants = context.constants.getOrDefault(path.nimbleProject),
      rules = context.rules,
    ),
  )
  result.source = fix.source
  result.asked = fix.asked
  result.fixed.add fix.fixed.toFindings(context.rules)
  result.warned = warnUnsettled(path, fix)


func fixEntry(e: Entry; locked: openArray[string]; context: Context): Fixed =
  ## Fix one entry as `fixEntries` does, scope left unread.
  if e.kind.isNone or not e.kind.get.rule.has_guide: return
  if e.path in locked:
    result.left.add finding(
      e.path,
      0,
      Check.NimbleLocked,
      "Nimble file whose copy `" & FILE_LOCK & "` holds stays as written; got its copy there.",
    )
    return
  let fence = e.content.fence
  if fence.fault >= 0:
    result.left.add checkFence(e.path, fence).toFindings(context.rules)
    return
  let proofs = context.proofs.getOrDefault(e.path)
  result.warned.add checkFenceHeld(
    e.path,
    e.content,
    e.kind.get.dialect,
    proofs,
    should_drop_articles = not e.path.isProseOwn,
    should_read_sentences = not e.path.isProseOwn,
    nimble = e.path.nimbleProject,
    is_drive = e.path.isCodeDrive,
    configurations = context.configurations.getOrDefault(e.path.nimbleProject),
    constants = context.constants.getOrDefault(e.path.nimbleProject),
    names = context.names.getOrDefault(e.path.nimbleProject),
    rules = context.rules,
  ).toFindings(context.rules)
  result.warned.add warnDebug(e.path, e.content, e.path.nimbleProject).toFindings(context.rules)
  let uses = context.uses.getOrDefault(e.path)
  if uses.reason.len > 0:
    result.warned.add initReport(
      e.path,
      0,
      Rule.UsedMarker,
      "Semantic pass resolved no use, so each private symbol and `{.all.}` stays as written; " &
      "got `" & uses.reason & "`.",
    ).toFinding
  let pures = context.pures.getOrDefault(e.path)
  if pures.reason.len > 0:
    result.warned.add initReport(
      e.path,
      0,
      Rule.PureFunc,
      "Compiler proved no routine pure, so each `proc` stays as written; got `" & pures.reason &
      "`.",
    ).toFinding
  if fence.lines.len > 0:
    for source in e.content.questions(proofs): result.asked.add (e.path, source)
  for plan in context.plans:
    if plan.rename.path != e.path or plan.refusal.len == 0: continue
    result.left.add finding(
      e.path,
      plan.rename.line,
      ($plan.rename.rule).capitalizeAscii & " (" & CITATIONS[plan.rename.rule] &
        ") stays for hand, since fix refuses rename to `" & plan.rename.renamed & "`; got `" &
        plan.rename.name & "`.",
      rule = plan.rename.rule.id,
      expected = plan.expectedRefused,
      help = plan.helpRefused,
    )
  let entry = e.content.blockEntry
  if entry.refusal.len > 0 and Rule.BlockEntry in context.rules:
    result.left.add finding(
      e.path,
      entry.bindings[0][0],
      "Entry block (V.10) stays for hand, since move into `proc main` is refused; got `" &
        entry.bindings[0][1] & "`.",
      rule = Rule.BlockEntry.id,
      help = checkBlockEntry(e.path, e.content)[0].help,
    )
  if e.path in context.answers and context.answers[e.path].reason.len > 0:
    result.left.add finding(
      e.path,
      0,
      Check.BackendCompile,
      "File compiles on no backend of its pin, so fixers resting on semantic pass leave it; " &
        "got `" & context.answers[e.path].reason & "`.",
    )
  let fix = fixSource(e.path, e.content, e.kind.get, fence, context)
  for source in fix.asked:
    if (e.path, source) notin result.asked: result.asked.add (e.path, source)
  result.left.add fix.left
  result.warned.add fix.warned
  if fix.source == e.content: return
  result.written.add Entry(path: e.path, kind: e.kind, content: fix.source)
  result.fixed.add fix.fixed


func scoped(branch: string; parts: openArray[Fixed]): Fixed =
  ## Join parts of entries.
  ##   Where any path to write lies outside branch scope, nothing is written or reported fixed.
  for part in parts:
    result.written.add part.written
    result.fixed.add part.fixed
    result.left.add part.left
    result.warned.add part.warned
    result.asked.add part.asked
  if result.written.len == 0: return
  result.refused = checkScope(branch, result.written.mapIt(it.path))
  if result.refused.len > 0:
    result.written.setLen(0)
    result.fixed.setLen(0)


func fixEntries*(
  branch: string, entries: openArray[Entry], locked: openArray[string] = [], context = Context()
): Fixed =
  ## Fix each entry.
  ##   Result holds these:
  ##     Entries to write, one report per rewrite, and scope findings.
  ##     Files left as written with reason (nimble file `locked` names, fence fix cannot read).
  ##     Finding left for hand of each rule resting on context that fix leaves.
  ##     One note for each fence, which keeps its lines as written.
  ##       Note names each rule broken among them (`checkFenceHeld`).
  ##     One note for each file knoller's fixers do not settle (`warnUnsettled`).
  ##   `context` carries what tree tells fixers across modules, as `initContext` reads it.
  ##     It carries answers of parser too.
  ##   Each source chain asks and no answer holds is in `asked`.
  ##     Source as given is there too where fence holds lines, since its note reads it.
  ##   Where any path to write lies outside branch scope, nothing is written or reported fixed.
  scoped(branch, entries.mapIt(it.fixEntry(locked, context)))


func pinFor(tree: Tree, path: string): string =
  ## Read pin of project holding path, driver's for file at root; empty where none is pinned.
  let directory = path.split('/').directoryProject
  tree.pin(if directory.len == 0: DIRECTORY_DRIVER else: directory).get("")


proc answered*(
  context: var Context; tree: Tree; asked: openArray[(string, string)]; provers: ProversPin
): seq[string] =
  ## Ask parser of each pin what `asked` holds and no answer holds yet.
  ##   Run once for each pin on all its sources, and hold answers by path.
  ##   Return why each run proved nothing, empty where all answered.
  ##   Path of no pin is answered none, with reason.
  var
    pins: seq[string]
    questions: seq[seq[(string, string)]]
  for (path, source) in asked:
    if source in context.proofs.getOrDefault(path).answers: continue
    let pin = tree.pinFor(path)
    var k = pins.find(pin)
    if k < 0:
      pins.add pin
      questions.add @[]
      k = pins.high
    if (path, source) notin questions[k]: questions[k].add (path, source)
  for k, pin in pins:
    let
      sources = questions[k].mapIt(it[1]).deduplicate
      proving =
        if pin.len == 0:
          Proving(
            answers: newSeq[seq[int]](sources.len),
            failure: "Parser proved no removal, since project pins no compiler; got `" &
              questions[k][0][0] & "`.",
          )
        else: provers(pin)(sources)
    for (path, source) in questions[k]:
      context.proofs.mgetOrPut(path, Proofs()).answers[source] =
        proving.answers[sources.find(source)]
    if proving.failure.len > 0 and proving.failure notin result: result.add proving.failure


func fixedEntry(job: JobEntry): Fixed =
  ## Fix one entry as `fixEntry` does, so thread of pool runs it.
  job.entry.fixEntry(job.locked[], job.context[])


proc fixProven*(
  branch: string;
  tree: Tree;
  entries: openArray[Entry];
  locked: openArray[string];
  context: Context;
  provers: ProversPin,
): tuple[fix: Fixed, failures: seq[Finding]] =
  ## Fix entries as `fixEntries` does, ask parser of each pin what fix asked, and fix again.
  ##   Fix again at most `ASKS_MAX` times.
  ##   Each run that proved nothing gives one failure, for note of rule `needless-parentheses`.
  ##     Failure takes no location and no article, as knoller prints it.
  ##   Entry that asked nothing read only sources answered, and answer once held never changes.
  ##     So each round fixes again only entries that asked.
  ##   Each fix runs on threads of pool (`pools.nim` of knoller).
  ##     Parts keep order of entries, as one loop gives them.
  ##     Answers join context only between runs of pool.
  var
    known = context
    held = @locked
    jobs = entries.mapIt(JobEntry(entry: it, locked: held.addr, context: known.addr))
    parts = jobs.mapParallel(fixedEntry)
  for ask in 1 .. ASKS_MAX:
    let asked = parts.mapIt(it.asked).concat
    if asked.len == 0: break
    for failure in known.answered(tree, asked, provers):
      let warning = finding("", 0, failure, rule = Rule.ParenthesesNeedless.id)
      if warning notin result.failures: result.failures.add warning
    let again = toSeq(0..<parts.len).filterIt(parts[it].asked.len > 0)
    for k, part in again.mapIt(jobs[it]).mapParallel(fixedEntry): parts[again[k]] = part
  result.fix = scoped(branch, parts)
