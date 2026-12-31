## Fix Nim source by every fixer of knoller, in one order, until it settles.
##   Report each rule those fixers clear (`checkFormatting`).
##   Name what breaks rule inside each fence (`checkFenceHeld`).
##   Built from checks (Article II.1).
##     Each fixer sits beside its check and reads that check's own data.
##     So each rule is written once.
##   Fixer runs where its check runs (`stepsIdiom`).
##     Idiom fixers of module run in module (`.nim`) alone.
##     Those of any Nim code (return, bindings) and every other fixer run in every dialect.
##   Order keeps each fixer from undoing one before it:
##   - form first (whitespace, ending, tab in string, trailing comment, banner).
##     So later fixers read clean line ends and final comment gaps, which wrapping counts in width.
##   - entry block next, whose body moves into `proc main` (V.10).
##     It moves lines and widens none, so every later fixer reads body where it stands.
##   - content next, since each fixer below changes width of its line:
##     - articles in comments;
##     - form and outline of each comment;
##     - columns of each table in comment, whose cells steps before change;
##     - backticks of IV.4 messages;
##     - parentheses of X.4 conditions;
##     - prefix call of `to<Target>` of compound argument;
##     - `to<Target>` subject first;
##     - prefix call of `define…` and `emit…`;
##     - command form of dotted call statement;
##     - needless parentheses gone.
##     Articles go before form, so claim whose article goes takes its capital after.
##     Prefix call goes before command form, which then reads no dotted call of either.
##     Parentheses go before spacing, which glues prefix operator they leave in same round.
##     Parentheses go after prefix call of compound argument too.
##       So `^(toX(|m))` loses group that call takes in same round.
##   - idioms next, since bindings indent lines and every later width reads that indent:
##     - return;
##     - stub keys;
##     - import order;
##     - import brackets;
##     - bindings;
##     - `strictFuncs`;
##     - profiler import;
##     - unordered lists.
##     Compile-time family of module goes after idioms.
##       Its pragmas widen or narrow head that wrapping lays out.
##     Branch on what build fixes goes after that family.
##       Its `when` widens its line.
##   - blank lines beside suites, tests and helpers, and between definitions;
##   - then doc position and literal defaults.
##     They run there since doc joined or type dropped changes width wrapping measures.
##   - spacing before wrapping, since spaces it adds are width wrapping measures;
##   - wrapping last, separators, signatures, calls, then continuations:
##     Layouts join groups with separator they read.
##     Call layout breaks line at operator where no call split fits.
##     Continuation indent follows lines call layout moves.
##   - missing doc after wrapping: doc joins line only as wrapping leaves it.
##     It does so since doc trailing line that opens bracket keeps call apart that wrapping
##         would join.
##   - comment next: plain `#` trailing comment of line still wide moves to own line above.
##     It moves since no wrap reads line holding comment.
##     Next round lays out line it leaves.
##   - stage comment last: placeholder above paragraph that lacks one, once comment above has moved.
##     It runs then, since comment moved above can open paragraph.
##   Chain is list of steps, and each step is one of these:
##   - fixer guarded on every line;
##   - widener (`reports.nim`), which reads held lines.
##     Tab, comment, message and condition fixers are wideners.
##     So are compile-time family, spacing, continuation and trailing separator fixers.
##   - prover step, needless parentheses, which reads answers of parser;
##   - placed fixer, which reads nimble file nearest file.
##     Stub keys, profiler import and blank lines of tests are placed fixers.
##   - reading fixer, which reads constants other modules of package export (`constants`).
##     Branch on what build fixes is reading fixer.
##     Caller passes those constants.
##   Chain stays pure: it takes answers parser gave (`Proofs`, `proofs.nim`).
##     Each source prover step read without answer is in `Fix.asked` (`proofs.nim`).
##       It stands there for caller to ask compiler and run chain again.
##     Same source and same answers give same output.
##     Idiom fixers stay guarded: import bracket has no wrap.
##   Table of comment that holds symbol stays as written: width reader sees depends on font.
##     So check reads its plain rows alone, and reading holds rest of I.4 tables (`alignment.nim`).
##   Chain runs again until it changes nothing, at most `ROUNDS_MAX` times.
##     Round can enable fixer that ran before it, as gap widened past `LINE_MAX` moves doc to
##         next line.
##     So second round writes doc there, and `koch fix` run twice writes nothing second time.
##   Rounds run inside attempts, at most `ATTEMPTS_MAX`.
##     First attempt holds no line, so each widener repairs freely and wrapping breaks line after.
##     Line still wide once rounds settle, narrow in source as given, is held in next attempt.
##       That attempt runs from source as given again.
##       Held lines are numbered there, and each step reads them through lines traced so far.
##     Last attempt holds every line, as chain did before wideners.
##     Held line never widens again, so held lines grow each attempt.
##       It never widens since widener keeps guard there, and no other fixer or wrap writes wide
##           line.
##     Inserted line left wide holds every line at once.
##   File whose last attempt still changes after `ROUNDS_MAX` rounds stays as written.
##     So half-settled file is never written.
##     Its fix says why (`Fix.unsettled`).
##     Message names no rule: fault is tool's, and no source breaks rule of style there.
##       So no article cites that fault.
##   Nimble file whose copy `atlas.lock` holds (`nimbleFile`, `nimblesLocked`) is left to caller.
##     Caller writes none of it and checks none of it.
##       Rewrite would leave lock's copy stale, and Atlas reads that as change of package.
##   Command line checks what fixers leave by every check knoller holds (`checkSource`):
##     - those `checkFormatting` holds, off fenced lines;
##     - those static pass of `curator/overseer` reads on Nim source (`checkStatic`):
##       - form;
##       - articles;
##       - verb opening each doc;
##       - entry block;
##       - names;
##       - idioms of dialect;
##       - fixed waits of drive code.
##   Fence keeps its lines from fixers alone, as static pass reads every line for those checks.
##     So finding there fails command line as it fails static pass.
##   Fence's note runs checks as dry run: same checks on source unmasked.
##     There each marker reads as plain comment and each line keeps its number.
##     So note counts what same lines report unfenced.
##     Finding fixer clears and finding left for hand count alike.
##     Each check static pass reads counts too.
##     Fixer writes no fenced line still, and note changes no exit code.
##   Caller says of each file whether its comments drop their articles (`should_drop_articles`),
##       true by default.
##     Comments in language other than English may keep them.
##     Where they keep them, chain runs neither fixer nor check of articles.
##       Nor does it run those of capitals and periods of comment form (VI.10).
##       It runs every other step, names of comment form among them.
##     Policy is caller's, as words names may take are (`names.nim`), so knoller holds none.
##     Command line sets none, so it drops articles in every file it reads.
##   Caller says too whether knoller reads sentences of each file's comments
##       (`should_read_sentences`), true by default.
##     Where comments keep their own language (`outlines.nim`, `D3 a` of #1235):
##       - indent alone tells continuation from nuance in outline;
##       - no summary of doc is read.
##     Sentence lines reads none there either (`sentences.nim`).
##     Command line sets none, so it reads sentences in every file, as it drops articles.
##   Caller names nimble file nearest each file (`nimble`), written as path is.
##     Name is empty where none stands above.
##     Lookup reads file system, so it stays with caller, and chain stays pure.
##   Caller says of each file whether it is drive code (`is_drive`), false by default.
##     Folders of drive code are habit of caller's repository, as its verbs are.
##     So knoller holds none, and command line says none, so it reads fixed waits nowhere.
##   Caller names what names of package tell rules of one file (`names`, `packages.nim`).
##     Name cut, landmark alias and calls of constructor read those names.
##     Empty names report none.
##     Their fixes stand outside chain:
##       - rename of name cut through semantic pass;
##       - alias of landmark as edit before chain, as type conversion is.
##   Caller names rules run takes (`rules`), every rule but experimental by default (#1017,
##       `RULES_LIBRARY`).
##     Step whose rewrite fixes rule left out is skipped for that round, so no fix of it is written.
##       So is step moving fenced line.
##     Prover step, which costs compile, runs only where needless parentheses do.
##     Fence note counts rules taken alone. Checks report every rule, and caller drops those
##         left out.
##
##   Rejected:
##     - nimpretty, which sets one space before trailing comment where X.9 asks two.
##       It also sets `;` between parameters where STYLE.md §5 asks `,`.
##     - fork of nimpretty's layouter, second formatter whose layout rules would drift from checks;
##     - AST printer, which loses comment placement and every layout hand chose.
##   Each holds rule twice: as check, and as layout.
##   Cost: file with fence takes checks twice, masked and as given.
##     Fenced catalogue of many calls runs near three times as long, measured (`PROVENANCE.md`,
##         Fences).
##     File with no fence takes checks once.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]
import ./[
  alignment, articles, blanks, claims, commands, configurations, constructors, cuts, declarations,
  entry, fences, form, generations, idioms, landmarks, messages, names, outlines, packages,
  parentheses, precedence, prefixes, reports, sentences, skips, spacing, stages, staging, targets,
  verbs, waits, wrapping,
]


const  #  Bound rounds of chain, and locate copy of nimble file in lock.
  ROUNDS_MAX = 3
    ## Bound rounds of whole chain: file settles in two, and third finds nothing left
    ##     (`PROVENANCE.md`, Chosen numbers).
  ATTEMPTS_MAX = 4
    ## Bound attempts of rounds, last holding every line.
    ##   File takes three at most (`PROVENANCE.md`, Chosen numbers).
  ASKS_MAX* = ROUNDS_MAX * ATTEMPTS_MAX
    ## Bound times that caller asks parser and fixes file again.
    ##   Each round of each attempt asks about one source (`test_chain.nim`).
    ##   Each answer settles one more of them.
    ##     So file whose every ask is answered asks nothing past this.
  FILE_LOCK* = "atlas.lock"  ## Lock holding copy of project's nimble file.
  KEY_NIMBLE = "\"nimbleFile\""
    ## Spell key of lock's copy of nimble file, whose `filename` names it.


func fixOutlinesSentences(path, source: string): Fix =
  ## Move each line of comment off its step, reading end and capital of sentence.
  ##   It does so as step of chain takes fixer of path and source alone.
  fixOutlines(path, source)


func fixOutlinesIndent(path, source: string): Fix =
  ## Move each line of comment off its step, where indent alone tells continuation from nuance.
  fixOutlines(path, source, should_read_sentences = false)


func steps(
  dialect: Dialect,
  should_drop_articles = true,
  should_read_sentences = true,
  has_format_value = false,
  rules: set[Rule] = RULES_LIBRARY
): seq[Step] =
  ## List steps dialect takes, in order header gives.
  ##   Fixer of articles runs only where comments drop articles, as English does.
  ##     So does fixer of capitals and periods of comment.
  ##   Fixer of interpolations runs only where project declares no `formatValue`.
  ##   Fixer of outline reads sentences only where caller says so (`should_read_sentences`).
  ##   Prover step runs only where `rules` takes needless parentheses, since each source it asks
  ##       costs compile.
  result = @STEPS_FORM
  result.add guarded(fixBlockEntry)
  if should_drop_articles: result.add @[guarded(fixArticles), guarded(fixClaims)]
  else: result.add guarded(fixBackticks)
  result.add guarded(if should_read_sentences: fixOutlinesSentences else: fixOutlinesIndent)
  result.add guarded(fixAlignment)
  if not has_format_value: result.add guarded(fixInterpolations)
  result.add @[
    widening(fixMessages), widening(fixEchoes), widening(fixMixtures), guarded(fixPrefixes),
    guarded(fixTargets), guarded(fixGenerations), guarded(fixCommands),
  ]
  if Rule.ParenthesesNeedless in rules: result.add proving(fixParentheses)
  result.add dialect.stepsIdiom
  if dialect == Dialect.Module: result.add @[widening(fixFamilies), reading(fixBranches)]
  result.add configuring(fixConfigurations)
  result.add @[
    placing(fixBlanks), guarded(fixDefinitions), guarded(fixDocs), guarded(fixDefaults),
    widening(fixSpacing),
  ]
  result.add STEPS_WRAPPING
  result.add @[guarded(fixDocsMissing), guarded(fixCommentsAbove), guarded(fixStages)]


func nimblesLocked*(files: openArray[(string, string)]): seq[string] =
  ## Read path of each nimble file whose copy `atlas.lock` beside it holds.
  ##   Read it from path and text of each file; file of another name is passed over.
  for (path, content) in files:
    if not path.endsWith("/" & FILE_LOCK) and path != FILE_LOCK: continue
    let at = content.find(KEY_NIMBLE)
    if at < 0: continue
    let
      key = content.find("\"filename\"", at)
      open = if key < 0: -1 else: content.find('"', content.find(':', key) + 1)
      close = if open < 0: -1 else: content.find('"', open + 1)
    if close < 0: continue
    result.add path[0 ..< path.len - FILE_LOCK.len] & content[open + 1 ..< close]


func checkFormattingUnfenced(
  path, view: string;
  dialect: Dialect;
  proofs: Proofs;
  nimble: string;
  should_drop_articles: bool;
  should_read_sentences: bool;
  constants: seq[string];
  configurations: Configurations;
  names: NamesPackage;
): seq[Report] =
  ## Run on view each check `checkFormatting` holds that dialect takes; fence is caller's.
  ##   Parentheses check reads answers of parser, so it names only groups they prove.
  ##   Checks of tests and profiler import read nimble file nearest file.
  ##   Comment form reads capitals and periods only where comments drop articles.
  ##   Outline reads sentences only where caller says so.
  ##     Sentence lines reads sentences only where caller says so too.
  ##   Name cut, landmark alias and calls of constructor read names of package.
  let
    checks_form = [checkComments, checkBanners, checkAlignment]
    checks_before = [
      checkInterpolations, checkMessages, checkEchoes, checkMixtures, checkNegations,
      checkPrefixes, checkTargets, checkCommands,
    ]
    checks_after = [
      checkDefinitions, checkDocs, checkDefaults, checkSpacing, checkSeparators, checkSignatures,
      checkCalls, checkContinuations, checkDocsMissing, checkCommentsAbove, checkStages,
    ]

  # Run checks in order of chain: configuration blocks, then blank lines, between.
  #   Configuration blocks read defaults of package, and blank lines read nimble file nearest file.
  result.add(if should_drop_articles: checkClaims(path, view) else: checkBackticks(path, view))
  for check in checks_form: result.add check(path, view)
  result.add checkOutlines(path, view, should_read_sentences)
  if should_read_sentences: result.add checkSentences(path, view)
  for check in checks_before: result.add check(path, view)
  result.add checkConfigurations(path, view, configurations)
  result.add checkBlanks(path, view, nimble)
  for check in checks_after: result.add check(path, view)
  result.add checkParentheses(path, view, proofs)
  result.add checkCuts(path, view, names.axes, names.words) &
      checkLandmarks(path, view, names.landmarks) & checkConstructors(path, view, names.calls)
  if dialect == Dialect.Module:
    result.add checkBracketsImport(path, view) & checkLists(path, view) &
        checkProfiler(path, view, nimble) & checkFamilies(path, view) &
        checkBranches(path, view, constants) & checkSkips(path, view, nimble)


func checkFormatting*(
  path, source: string;
  dialect: Dialect;
  proofs = Proofs();
  nimble = "";
  should_drop_articles = true;
  should_read_sentences = true;
  constants: seq[string] = @[];
  configurations = Configurations();
  names = NamesPackage();
): seq[Report] =
  ## Report each rule `koch fix` clears in full that static pass leaves out until projects fix.
  ##   Report X.4 `not` over binary expression too, which waits with them and has no fixer.
  ##   Static pass of `curator/overseer` reads two of them already, off fenced lines
  ##       (`prose.nim` there).
  ##     They are VI.10 comment form and VI.1 summary of doc.
  ##   In every dialect:
  ##     - X.9 trailing comments and spaces;
  ##     - X.2 banners;
  ##     - I.4 tables of comments, in rows of ASCII alone;
  ##     - IV.4 messages;
  ##     - X.4 conditions and needless parentheses;
  ##     - STYLE.md §5 `to<Target>` calls and dotted call statements;
  ##     - suites and tests;
  ##     - STYLE.md §1 helpers.
  ##     Every dialect takes these too:
  ##       - X.2 blank lines between definitions;
  ##       - doc position;
  ##       - X.12 defaults;
  ##       - X.3 and STYLE.md §5 separators, signatures, calls, operator breaks and continuations;
  ##       - X.1 comments above.
  ##   On `.nim` alone, as idiom checks read it:
  ##     - X.5 import brackets;
  ##     - X.10 lists;
  ##     - STYLE.md §3 profiler import;
  ##     - STYLE.md §2 compile-time family;
  ##     - STYLE.md §3 branch on what build fixes, which reads `constants` other modules of
  ##         package export.
  ##   Fenced lines are read by none, and fence fix cannot read is reported alone.
  ##   Needless parentheses read `proofs`, so no answer reports none.
  ##   Tests and profiler import read `nimble`.
  ##   Capitals and periods of comment read where comments drop articles (`should_drop_articles`).
  ##   Outline reads sentences where caller says so (`should_read_sentences`).
  ##   In every dialect too, from names of package (`names`):
  ##     - V.2 name cut;
  ##     - V.8 landmark alias;
  ##     - STYLE.md §5 calls of constructor.
  ##     Compound `to<Target>` beside those calls reads file alone.
  let fence = source.fence
  if fence.fault >= 0: return checkFence(path, fence)
  let found = checkFormattingUnfenced(
    path,
    source.masked(fence),
    dialect,
    proofs,
    nimble,
    should_drop_articles,
    should_read_sentences,
    constants,
    configurations,
    names,
  )
  found.filterIt(it.line - 1 notin fence.lines)

func checkStatic(
  path, source: string; dialect: Dialect; should_drop_articles: bool; nimble: string; is_drive: bool
): seq[Report] =
  ## Run on source as given each check static pass of `curator/overseer` reads on Nim source.
  ##   Those checks are these:
  ##     - form;
  ##     - articles and verb opening each doc, where comments drop articles;
  ##     - entry block;
  ##     - names with no word exempt beyond `JARGON`;
  ##     - calls of `define…` and `emit…`;
  ##     - idioms of dialect;
  ##     - tests read from nimble file nearest file;
  ##     - fixed waits where caller says file is drive code.
  ##   Fence keeps no line from them.
  result = checkForm(path, source)
  if should_drop_articles: result.add checkArticles(path, source) & checkDocsUnverbed(path, source)
  result.add checkBlockEntry(path, source) & checkNames(path, source, [])
  result.add checkGenerations(path, source)
  result.add checkIdioms(path, source, dialect, nimble)
  if is_drive: result.add checkWaits(path, source)


func checkSource*(
  path, source: string;
  dialect: Dialect;
  proofs = Proofs();
  should_drop_articles = true;
  should_read_sentences = true;
  nimble = "";
  is_drive = false;
  constants: seq[string] = @[];
  configurations = Configurations();
  names = NamesPackage();
): seq[Report] =
  ## Report each rule knoller reads in source.
  ##   Rules are these:
  ##     - those `checkFormatting` holds, off fenced lines;
  ##     - those static pass of `curator/overseer` reads (`checkStatic`), on every line.
  ##   So finding fixers leave, or fence keeps from them, fails command line as it fails static
  ##       pass.
  ##   Articles and verbs of docs are read only where comments drop articles
  ##       (`should_drop_articles`).
  ##   Sentences of outline are read only where caller says so (`should_read_sentences`).
  ##   Tests are read from nimble file nearest file (`nimble`); caller says whether file is drive
  ##       code (`is_drive`).
  checkFormatting(
    path,
    source,
    dialect,
    proofs,
    nimble,
    should_drop_articles,
    should_read_sentences,
    constants,
    configurations,
    names,
  ) & checkStatic(path, source, dialect, should_drop_articles, nimble, is_drive)



func heldThrough(held: Held; fix, step: Fix): Held =
  ## Read held lines of source step leaves, numbered there.
  ##   Read them from lines of source as given that fix, then step, trace back to.
  ##   Inserted line is held only where every line is.
  if held.is_every: return held
  for line in 1 .. step.source.count('\n') + 1:
    let given = fix.traced(step.traced(line))
    if given > 0 and held.isHeld(given): result.lines.add line


func settled(
  path, view: string;
  steps: openArray[Step];
  held: Held;
  proofs: Proofs;
  nimble: string;
  constants: seq[string];
  configurations: Configurations;
  rules: set[Rule];
): tuple[fix: Option[Fix], asked: seq[string]] =
  ## Run steps over view until round changes nothing, at most `ROUNDS_MAX` rounds.
  ##   Wideners stay off held lines, and prover step reads proofs.
  ##   Placed fixer reads nimble file nearest file.
  ##   Fixer that would move fenced line is skipped, and so is step whose rewrite fixes rule
  ##       `rules` leaves out.
  ##   `none` where last round changes; what any round asks parser stands either way.
  let shape = view.shapeFence
  var fix = Fix(source: view)
  for round in 1 .. ROUNDS_MAX:
    var step = Fix(source: fix.source)
    for each in steps:
      let next = each.run(
        path, step.source, held.heldThrough(fix, step), proofs, nimble, constants, configurations
      )
      for asked in next.asked:
        if asked notin result.asked: result.asked.add asked
      if next.source != step.source and next.source.shapeFence != shape: continue
      if next.fixed.anyIt(it.rule notin rules): continue
      step = step.chain(next)
    if step.source == fix.source:
      fix.asked = result.asked
      result.fix = some(fix)
      return
    fix = fix.chain(step)


func widened(view: string, fix: Fix): seq[int] =
  ## Read line of view each wide line of fix traces to, where that line was narrow; `0` for
  ##     inserted line.
  let
    given = view.split('\n')
    lines = fix.source.split('\n')
  for k, line in lines:
    if not line.isWide: continue
    let traced = fix.traced(k + 1)
    if traced == 0 or not given[traced - 1].isWide: result.add traced


func attempted(
  path, view: string;
  steps: openArray[Step];
  proofs = Proofs();
  nimble = "";
  constants: seq[string] = @[];
  configurations = Configurations();
  rules = RULES_LIBRARY;
): tuple[fix: Option[Fix], attempts: int, asked: seq[string]] =
  ## Settle view, each attempt holding every line attempts before left wide, until none is left.
  ##   Last attempt holds every line.
  ##   Attempt that does not settle, holds no new line, or leaves inserted line wide, goes to last
  ##       at once.
  ##   `none` where last does not settle. What any attempt asks parser stands.
  var held = Held()
  while result.attempts + 1 < ATTEMPTS_MAX:
    inc result.attempts
    let (fix, asked) =
      settled(path, view, steps, held, proofs, nimble, constants, configurations, rules)
    for each in asked:
      if each notin result.asked: result.asked.add each
    if fix.isNone: break
    let wide = view.widened(fix.get)
    if wide.len == 0:
      result.fix = fix
      return
    let grown = (held.lines & wide).sorted.deduplicate(isSorted = true)
    if 0 in wide or grown == held.lines: break
    held.lines = grown
  inc result.attempts
  let (fix, asked) =
    settled(path, view, steps, EVERY, proofs, nimble, constants, configurations, rules)
  for each in asked:
    if each notin result.asked: result.asked.add each
  result.fix = fix


func formattedBy(
  path, source: string;
  steps: openArray[Step];
  proofs = Proofs();
  nimble = "";
  constants: seq[string] = @[];
  configurations = Configurations();
  rules = RULES_LIBRARY;
): Fix =
  ## Run steps on source until it settles, as `formatted` does.
  ##   Source that does not settle stays as written, and its fix reports why.
  ##   Fix carries what parser was asked, either way.
  let fence = source.fence
  if fence.fault >= 0: return Fix(source: source)
  let (fix, _, asked) =
    attempted(path, source.masked(fence), steps, proofs, nimble, constants, configurations, rules)
  if fix.isNone:
    let unsettled = "File still changes after " & $ROUNDS_MAX & " rounds of fixers, so fix " &
        "leaves it as written; got `" & $ROUNDS_MAX & "` rounds."
    return Fix(source: source, unsettled: unsettled, asked: asked)
  result = fix.get
  result.source = result.source.restored(source, fence)
  result.asked = asked


func formatted*(
  path, source: string;
  dialect: Dialect;
  proofs = Proofs();
  should_drop_articles = true;
  should_read_sentences = true;
  nimble = "";
  has_format_value = false;
  constants: seq[string] = @[];
  configurations = Configurations();
  rules = RULES_LIBRARY;
): Fix =
  ## Run on source each fixer dialect takes, in order header gives, until source settles.
  ##   Fenced lines read as `FENCED`, and fixer that would move them is skipped.
  ##   Source whose fence cannot be read stays as written, and `checkFormatting` reports why.
  ##   Source that does not settle stays as written too, and its fix says why (`Fix.unsettled`).
  ##   Needless parentheses go where `proofs` prove them.
  ##     Each source no answer reaches is in `Fix.asked`, for caller to ask parser and run again.
  ##   Articles go only where comments drop them (`should_drop_articles`).
  ##   Outline reads sentences where caller says so (`should_read_sentences`).
  ##   Fixers of tests, stubs and umbrella read nimble file nearest file (`nimble`).
  ##   Interpolated strings join only where project declares no `formatValue` (`has_format_value`).
  ##   Branch on what build fixes reads `constants` other modules of package export.
  ##   Configuration blocks read default of each configuration of package (`configurations`).
  ##   Rule `rules` leaves out writes nothing: step whose rewrite fixes it is skipped (`settled`).
  formattedBy(
    path,
    source,
    dialect.steps(should_drop_articles, should_read_sentences, has_format_value, rules),
    proofs,
    nimble,
    constants,
    configurations,
    rules,
  )


func checkFenceHeld*(
  path, source: string;
  dialect: Dialect;
  proofs = Proofs();
  should_drop_articles = true;
  should_read_sentences = true;
  nimble = "";
  is_drive = false;
  constants: seq[string] = @[];
  configurations = Configurations();
  names = NamesPackage();
  rules = RULES_LIBRARY;
): seq[Report] =
  ## Report each run of fenced lines, markers included, as one note at its first line.
  ##   Note gives each rule broken inside run, in order of `Rule`, with count and first line.
  ##     So whoever runs fix sees what fence keeps.
  ##   Fence fix cannot read gives none, since `checkFormatting` reports it alone.
  ##   Note counts each rule `rules` takes alone, and run that leaves out `fence-held` gives none.
  ##   Checks read source unmasked, so marker reads as plain comment and each line keeps its number.
  ##     They are each check `checkSource` holds, those static pass reads among them.
  ##   Source with no fence runs none.
  ##   Needless parentheses count where `proofs` answer for source as given (`questions`).
  ##   Articles count where comments drop them (`should_drop_articles`).
  ##   Sentences of outline count where caller says so (`should_read_sentences`).
  ##   Tests count where nimble file nearest file puts them (`nimble`).
  ##   Fixed waits count where caller says file is drive code (`is_drive`).
  ##   Rules reading names of package count where caller names them.
  let fence = source.fence
  if fence.fault >= 0 or fence.lines.len == 0 or Rule.FenceHeld notin rules: return
  let found = checkFormattingUnfenced(
    path,
    source,
    dialect,
    proofs,
    nimble,
    should_drop_articles,
    should_read_sentences,
    constants,
    configurations,
    names,
  ) & checkStatic(path, source, dialect, should_drop_articles, nimble, is_drive)

  # Count each rule broken inside each run, keep its first line, and name each in `Rule` order.
  for run in fence.runs:
    var counts, firsts: array[Rule, int]
    for report in found:
      if report.line - 1 notin run or report.rule notin rules: continue
      if counts[report.rule] == 0 or report.line < firsts[report.rule]:
        firsts[report.rule] = report.line
      inc counts[report.rule]
    var breaks: seq[string]
    for rule in Rule:
      if counts[rule] == 0: continue
      let
        verb = if breaks.len == 0: " breaks " else: " "
        times = if counts[rule] == 1: "once at line " else: $counts[rule] & " times from line "
      breaks.add rule.id & verb & times & $firsts[rule]
    let inside =
      if breaks.len == 0: "nothing inside breaks a rule"
      elif breaks.len == 1: "inside them " & breaks[0]
      else: "inside them " & breaks[0 .. ^2].join(", ") & " and " & breaks[^1]
    result.add initReport(
      path,
      run.a + 1,
      Rule.FenceHeld,
      "Fence keeps its lines as written, and " & inside & "; got lines `" & $(run.a + 1) &
        "` to `" & $(run.b + 1) & "`.",
    )
