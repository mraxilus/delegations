## Define finding record every check emits, plus its order and report form.
##   Render each report of knoller as finding, citing article of its rule.
##   One record shape keeps umbrella trivial: collect, sort, print, count.
##   Message convention (Article IV.4): end by echoing offending value in backticks.
##   Knoller names rule of each report and cites no article.
##     `CITATIONS` holds article of each, indexed by `Rule`.
##     So rule knoller adds without citation fails to compile here.
##     Rewrite renders as `<rule-id> (<article>)`.
##       So `koch fix` names rule by id knoller prints, and cites article (ruling D2 of #1139).
##       It prints `path:line: expression-spacing (X.9) fixed` through `render`.
##       Its dry run prints `… to fix` from same report.
##     Message of knoller's check reads `<sentence>; got <value>.`, or `<sentence>.`, and names
##         no article (ruling D2 of #505).
##       Finding takes article where sentence ends, as `<sentence> (<article>); got <value>.`, which
##           `koch check` and `koch fix` print.
##     Sentence ends at first `; got ` outside code span.
##       Span runs to next run of as many backticks.
##       So sentence quoting ``…; got `{value}`.`` ends after quote.
##
##   Cost: rule takes one article, so finding of rule two articles state cites one, as its rewrite
##       does:
##     Bracket of one module cites X.5, though STYLE.md §5 states it.
##     Signature and call wrapping cite X.3, and operator wrapping STYLE.md §5, though X.1 states
##         it too.
##   Cost: line `0` marks whole-file findings, so `0` never means first line.
##   Cost: empty path marks branch-level findings (scope, commits) with no file to open.
##   Propagation flag marks finding that rules change leaves for curator wherever it lands.
##     Stale stamp in contributor record is such finding.
##     `scope.isHeld` never holds it.
##   Finding prints through renderer of crier (`report.nim` there, STYLE.md §3).
##     It prints in form caller asks.
##     Message is cut where its sentence ends, as each report of knoller is (`initNotice`).
##       So summary keeps its article (D1 of #1002).
##     Rule, expected value, help, column and span print where check gives them.
##       Report of knoller gives each of its own (`toFinding`).
##     Short text of those parts is what each suite compares (`brief`, D3 of #1002).
##   `koch fix` prints in form of run of knoller (`linesFix`, ruling D2 of #1139):
##     Rewrite, as row of knoller at terminal, and on one line of its own in pipe (`render`).
##     Then each other finding, each finding of scope among them where scope refuses.
##     Then table and sentence at terminal, sentence alone in pipe.
##   File fixers do not settle prints and counts as knoller's does.
##     Such file fails run, as it fails knoller's (`codeFix`).

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, tables]
import ../../crier/src/crier
import ../../knoller/src/knoller
import ./checks

export checks


type Finding* = object  ## Define one rule violation located at path and line.
  path*: string  ## Hold repository-relative path, `/` separated; empty for branch-level.
  line*: int  ## Locate finding by one-based line; `0` when finding concerns whole file.
  rule*: string  ## Name id of rule finding breaks; empty where check names none.
  message*: string  ## State finding in telegraphic form, ending with echoed value where one exists.
  expected*: Option[string]
    ## Show value rule asks for, beside sentence; none where check gives none.
  help*: string  ## Tell what reader does about finding; empty where check gives none.
  column*: int  ## Locate finding by one-based column, in runes; `0` where check names none.
  span*: int  ## Count runes finding covers from column; `0` where check names none.
  is_propagation*: bool
    ## Tell whether finding is curator's to fix wherever it lands: rules change carried out.
  is_scope*: bool
    ## Tell whether finding is branch's own to fix wherever it lies: path outside its scope.


const CITATIONS*: array[Rule, string] = [
  Rule.Conversion: "STYLE.md §5",
  Rule.UsedMarker: "STYLE.md §5",
  Rule.PureFunc: "STYLE.md §1",
  Rule.WhitespaceTrailing: "VIII.5",
  Rule.FileEnding: "VIII.5",
  Rule.LineEnding: "VIII.5",
  Rule.TabInString: "X.1",
  Rule.Tab: "X.1",
  Rule.LineWidth: "X.1",
  Rule.CommentTrailing: "X.9",
  Rule.SpacingBanner: "X.2",
  Rule.BlockEntry: "V.10",
  Rule.Abbreviation: "V.6",
  Rule.VerbAction: "V.3",
  Rule.NameBoolean: "V.4",
  Rule.TableLookup: "V.5",
  Rule.CaseName: "V.1",
  Rule.CaseMember: "V.11",
  Rule.LetterPlaceholder: "V.12",
  Rule.Notation: "III.5",
  Rule.WordGlobal: "V.10",
  Rule.HeadRepresentation: "V.2",
  Rule.CutName: "V.2",
  Rule.SuffixRoutine: "V.3",
  Rule.SuffixGeneric: "V.13",
  Rule.NameCollection: "V.6",
  Rule.AliasLandmark: "V.8",
  Rule.ArticleInComment: "VI.5",
  Rule.FormComment: "VI.10",
  Rule.OutlineDoc: "VI.2",
  Rule.SummaryDoc: "VI.1",
  Rule.VerbDoc: "VI.1",
  Rule.LinesSentence: "VI.2",
  Rule.AlignmentTable: "I.4",
  Rule.ValueMessage: "IV.4",
  Rule.BracesInterpolation: "STYLE.md §3",
  Rule.EchoMessage: "IV.4",
  Rule.AndWithOr: "X.4",
  Rule.NotOverBinary: "X.4",
  Rule.ParenthesesNeedless: "X.4",
  Rule.SubjectTarget: "STYLE.md §5",
  Rule.PrefixConversion: "STYLE.md §5",
  Rule.CallGeneration: "STYLE.md §5",
  Rule.CommandDotted: "STYLE.md §5",
  Rule.ReturnResult: "STYLE.md §5",
  Rule.ImportBracket: "X.5",
  Rule.RankImport: "X.5",
  Rule.BracketsImport: "X.5",
  Rule.BracketModule: "STYLE.md §5",
  Rule.BindingsSingle: "X.5",
  Rule.StrictFuncs: "STYLE.md §2",
  Rule.ImportProfiler: "STYLE.md §3",
  Rule.KeysStub: "STYLE.md §6",
  Rule.ConsumerUsed: "STYLE.md §2",
  Rule.PushForeign: "STYLE.md §2",
  Rule.FamilyCompileTime: "STYLE.md §2",
  Rule.StaticWhen: "STYLE.md §3",
  Rule.SeedRandom: "STYLE.md §6",
  Rule.HeaderStub: "STYLE.md §6",
  Rule.OutputDebug: "VIII.5",
  Rule.ReasonSkip: "IX.9",
  Rule.WaitFixed: "IX.12",
  Rule.ListUnordered: "X.10",
  Rule.BlockConfiguration: "X.11",
  Rule.LinesBlankTest: "X.2",
  Rule.LinesBlankHelper: "STYLE.md §1",
  Rule.LinesBlankDefinition: "X.2",
  Rule.PositionDoc: "STYLE.md §5",
  Rule.DefaultLiteral: "X.12",
  Rule.SpacingExpression: "X.9",
  Rule.SeparatorsParameter: "STYLE.md §5",
  Rule.SeparatorsTuple: "STYLE.md §5",
  Rule.WrappingSignature: "X.3",
  Rule.WrappingCall: "X.3",
  Rule.WrappingOperator: "STYLE.md §5",
  Rule.IndentContinuation: "STYLE.md §5",
  Rule.DocMissing: "VI.1",
  Rule.CommentAbove: "X.1",
  Rule.CommentStage: "VI.4",
  Rule.Fence: "X.1",
  Rule.FenceHeld: "X.1",
]
  ## Map each rule of knoller to article it holds, as its report cites it.


func finding*(
  path: string,
  line: int,
  message: string,
  is_propagation = false,
  is_scope = false,
  rule = "",
  expected = none(string),
  help = "",
  column = 0,
  span = 0,
): Finding =
  ## Construct finding.
  Finding(
    path: path,
    line: line,
    rule: rule,
    message: message,
    expected: expected,
    help: help,
    column: column,
    span: span,
    is_propagation: is_propagation,
    is_scope: is_scope,
  )


func finding*(
  path: string,
  line: int,
  check: Check,
  message: string,
  expected = none(string),
  help = "",
  column = 0,
  span = 0,
  is_propagation = false,
  is_scope = false,
): Finding =
  ## Construct finding of check of koch, under its id (D4 of #1002).
  finding(
    path,
    line,
    message,
    is_propagation,
    is_scope,
    check.id,
    expected,
    help,
    column,
    span,
  )


func toFinding*(report: Report): Finding =
  ## Render report of knoller as finding, citing article of its rule.
  ##   Rewrite renders as id of rule and article, i.e. `expression-spacing (X.9)`.
  ##   Check's message renders with article where sentence ends.
  ##     I.e. ``Range operator takes no space (X.9); got `0 .. n`.``.
  ##   Knoller finds where sentence ends (`sentenceEnd`), as renderer cuts message there too.
  ##   Finding takes id of rule, and expected value, help, column and span of report.
  let
    article = " (" & CITATIONS[report.rule] & ")"
    at = report.message.sentenceEnd
    message =
      if report.message.len == 0: report.rule.id & article
      else: report.message[0..<at] & article & report.message[at .. ^1]
  finding(
    report.path,
    report.line,
    message,
    rule = report.rule.id,
    expected = report.expected,
    help = report.help,
    column = report.column,
    span = report.span,
  )


func toFindings*(reports: openArray[Report], rules = RULES_LIBRARY): seq[Finding] =
  ## Render each report of knoller whose rule `rules` takes as finding, in order given.
  ##   Static pass, each hook and `koch fix` take every rule but experimental one (`RULES_LIBRARY`).
  for report in reports:
    if report.rule in rules: result.add report.toFinding


func `<`*(a, b: Finding): bool =
  ## Order findings by path, then line, then message, so reports are stable.
  if a.path != b.path: return a.path < b.path
  if a.line != b.line: return a.line < b.line
  a.message < b.message


func render*(f: Finding): string =
  ## Render finding as `path:line: message`, as rewrite prints; line omitted when `0`, path when
  ##   empty.
  if f.path.len == 0: return f.message
  let location = if f.line == 0: f.path else: f.path & ":" & $f.line
  location & ": " & f.message


func toNotice*(f: Finding, source = none(string), group = GroupNotice.Manual): Notice =
  ## Read finding as renderer prints it (STYLE.md §3).
  ##   Message is cut where its sentence ends, so summary keeps article (D1 of #1002).
  ##   It holds text of its line where caller read it, and group of who acts on it.
  ##     `note` marks it after its rule (#1127).
  initNotice(
    f.path, f.line, f.rule, f.message, f.expected, f.help, f.column, f.span, source, group
  )


func toLine*(f: Finding): string =
  ## Render finding in line form, help last, as each hook prints it (ruling 7197275206 of #1002).
  f.toNotice.render(Form.Line)


func brief*(f: Finding): string =
  ## Read short text of parts of finding, as each suite compares it (D3 of #1002).
  f.toNotice.brief


func rendered*(
  findings: openArray[Finding],
  form: Form,
  is_colored = false,
  sources = initTable[string, string](),
  group = GroupNotice.Manual,
): seq[string] =
  ## Render each finding, sorted, through renderer in form asked.
  ##   Finding takes text of its line where `sources` holds its file by path.
  ##   Terminal form takes blank line before each finding.
  for f in findings.sorted:
    let
      lines = sources.getOrDefault(f.path).split('\n')
      source =
        if f.line > 0 and f.line <= lines.len and f.path in sources: some(lines[f.line - 1])
        else: none(string)
    if form == Form.Terminal: result.add ""
    result.add f.toNotice(source, group).render(form, is_colored)


func isUnsettled(f: Finding): bool =
  ## Tell whether note of `koch fix` is file knoller's fixers do not settle (`warnUnsettled`):
  ##   only note naming no rule, since fault is tool's.
  f.rule.len == 0


func linesFix*(
  fixed, left, warned, failures: openArray[Finding];
  form: Form;
  is_fixed: bool;
  is_colored = false;
  sources = initTable[string, string]();
  refused: openArray[Finding] = [];
): seq[string] =
  ## Render what `koch fix` prints, in form of run of knoller (ruling D2 of #1139).
  ##   It prints rewrite of group `auto`, and finding left and finding of scope `refused` holds of
  ##       `manual`.
  ##   It prints note and failure of prover of `note`.
  ##   Line form prints each rewrite as `path:line: <rule-id> (<article>) to fix`.
  ##     Rewrite takes `fixed` after run that writes it.
  ##     Then it prints each other finding on one line, then sentence alone.
  ##   Terminal form prints rewrites as rows of knoller (`renderRows`).
  ##     Then it prints block of each other finding, blank line before each.
  ##     Then it prints table and sentence (`renderTally`).
  ##   Row names rule by id and article, as its rewrite does.
  ##   Table and sentence count rule by id.
  ##     So rewrite and finding of one rule share row of table, as in knoller.
  ##   Refusal of scope writes nothing and reports no rewrite (`fixes.scoped`).
  ##     So line saying so stands where rows would.
  ##     Sentence counts each finding of scope beside findings left.
  ##       So one count closes run, last, as in knoller.
  ##       No clean count stands beside exit 1.
  ##   File fixers do not settle is no finding, and prints as knoller prints it, after rewrites:
  ##     `path: unsettled: <message>`, in both forms; sentence counts it last, as `; 1 file
  ##     unsettled`, and table names no rule for it.
  let
    ordered = fixed.sorted
    manual = @left & @refused
    notes = warned.filterIt(not it.isUnsettled)
    unsettled = warned.filterIt(it.isUnsettled).sorted.mapIt(it.path & ": unsettled: " & it.message)
    rows = ordered.mapIt(Notice(path: it.path, line: it.line, rule: it.message,
                               group: GroupNotice.Auto))
    autos = ordered.mapIt(Notice(path: it.path, line: it.line, rule: it.rule,
                                group: GroupNotice.Auto))
    notices = manual.mapIt(it.toNotice) & (notes & @failures).mapIt(
      it.toNotice(group = GroupNotice.Note)
    )
  if refused.len > 0: result.add "Nothing written; fix writes only inside branch scope."
  case form
  of Form.Line:
    let outcome = if is_fixed: " fixed" else: " to fix"
    for f in ordered: result.add f.render & outcome
  of Form.Terminal: result.add rows.renderRows(is_fixed, is_colored)
  result.add unsettled
  result.add manual.rendered(form, is_colored, sources)
  result.add notes.rendered(form, is_colored, sources, group = GroupNotice.Note)
  for failure in failures:
    result.add [failure].rendered(form, is_colored, group = GroupNotice.Note)
  case form
  of Form.Line: result.add (autos & notices).renderSentence(is_fixed, unsettled = unsettled.len)
  of Form.Terminal:
    if result.len > 0: result.add ""
    result.add (autos & notices).renderTally(is_fixed, is_colored, unsettled.len)


func codeFix*(fixed, warned, refused: openArray[Finding]; is_fixed: bool): int =
  ## Decide exit code of `koch fix`.
  ##   Code is 1 where scope refuses, where file is unsettled, or where dry run leaves change due.
  ##     Unsettled file fails run of knoller too.
  ##   Code is 0 else, so note and finding left fail none.
  ##   Sentence of `linesFix` counts each cause of 1, so no clean count stands beside it.
  if refused.len > 0 or warned.anyIt(it.isUnsettled) or (not is_fixed and fixed.len > 0): 1
  else: 0


proc report*(
  findings: seq[Finding],
  form = Form.Line,
  is_colored = false,
  sources = initTable[string, string](),
) =
  ## Print findings sorted, through renderer in form asked (`rendered`), then closing sentence.
  ##   Sentence is that of crier (`renderSentence`), as `koch fix` and knoller close their runs.
  ##   Terminal form takes blank line before sentence where any finding printed.
  for line in findings.rendered(form, is_colored, sources): echo line
  if form == Form.Terminal and findings.len > 0: echo ""
  echo findings.mapIt(it.toNotice).renderSentence(is_colored = is_colored)
