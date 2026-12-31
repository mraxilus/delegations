## Run knoller from shell: `knoller [--dry-run] [--nim:path] [--form:terminal|line] [--full]
##     [--rules:id,...] [--skip:id,...] path...`, fixing each Nim file paths name.
##   Run takes fast rules alone by default (`rulesTaken`, ruling 7253963358 of #1017).
##     So release build takes under 1 s on PGA library as given.
##     `--full` takes every rule but experimental ones.
##     `--rules` takes each rule it names, alone or beside `--full`.
##     `--skip` takes none it names.
##     Pass of rule run skips never runs, so expensive rule asks no compiler there (`main`).
##     Id naming no rule, and rule both named and skipped, are usage errors, and each says which id.
##   Path names file, or directory standing for Nim files under it.
##     Those are `.nim`, `.nims` and `.nimble` files `git ls-files` lists under it, sorted.
##     File work tree lacks is left out (`listed`).
##   Named file of other extension is passed over, beside Nim file.
##   File that two paths name is read once (`filesNamed`).
##   Path naming nothing is usage error, and so are directory and run naming no Nim file.
##     So is run whose every file is locked nimble file (`locked`).
##     Error says why: directory lies outside git work tree, or work tree holds no Nim file git
##         lists under it (`listing`).
##     Silent `0 findings.` would read as clean run over files never read.
##   Git runs as direct process, its stderr read apart from paths (`runGit`).
##     So warning never glues to first of them.
##   Nimble file whose copy `atlas.lock` beside it holds is passed over (`locked`).
##   Fix writes only file that changes; `--dry-run` writes none, and reports each change due.
##     Where system refuses to write one, run writes none, and says so (`writes.nim`).
##   Each finding takes one group (`report.nim` of crier, #1127).
##     Rewrite is `auto`.
##     Finding left is `manual`, as every check of knoller reads fixed text (`checkSource`),
##         static pass's among them.
##     These findings are `note`:
##       - fence naming each rule broken inside it with count and first line, so no fenced line
##           goes unseen (`checkFenceHeld`);
##       - debug output, which no fix removes (`warnDebug`);
##       - pass or prover that resolved none.
##     Rename refused folds into finding of its rule at its line, reason as its help.
##       So problem prints once and counts once.
##   Line form, sorted by path, line, then rule id, holds these in order:
##     - `path:line: <rule-id> fixed`, or `to fix` with `--dry-run`;
##     - `path: unsettled: <message>` for file fixers do not settle (`Fix.unsettled`).
##       That file stays as written, with no line and no rule, since fault is tool's.
##     - each finding of `manual`, then of `note`, through renderer (STYLE.md §3);
##     - sentence terminal form closes on, with no table (`renderSentence`, ruling D2 of #1139).
##       So last line counts each group and each unsettled file.
##   Line `0` is whole file, so its location is path alone.
##   Terminal form holds these in order:
##     - rows of `auto` (`renderRows`), `fixed` or `auto` after count;
##     - unsettled files;
##     - block of each finding of `manual`, then of `note`, with text of its line as given;
##     - table by rule and group, and one sentence, which counts unsettled files too
##         (`renderTally`).
##   Terminal form prints at terminal, and line form in pipe or log; `--form` forces either.
##     Color shows at terminal alone (`main`).
##       `NO_COLOR` set to any text drops it, and so does `TERM` of `dumb` (`isColored` of crier).
##   Every line printed is line of file as given.
##     Finding left in fixed text is traced back through fix (`traced`), as each rewrite is.
##     Finding on line fix inserts has no line as given, so it prints at line `0`, path alone.
##       Its message echoes text of that line.
##   Exit: 0 clean; 1 finding left, file unsettled, or change due under `--dry-run`; 2 usage
##       error, or file that system refuses.
##     Note changes no exit code, since fence is escape charter grants (Article X.1).
##   `--help` prints usage on stdout and exits 0; usage error prints it on stderr.
##   No style option: rules are constants, and fence is only escape (Article X.1).
##   Needless parentheses go where parser of file's compiler proves it (`proofs.nim`).
##   Compiler of file is one `--nim` names (`groupByCompiler`).
##     Else it is compiler of pin of nearest nimble file at or above directory of file.
##       Pin is `nim == <pin>` or `nim#<commit>`, and its compiler is served from PATH, cache or
##           fetch (`compilers.nim`).
##     Else it is `nim` on `PATH`.
##   Files of one compiler form one batch, whose prover answers them once each round.
##   Pin no compiler serves, and directory holding several nimble files, prove nothing.
##     Such directory holds pin nothing can trust (nimble refuses such directory).
##     Rule removes no group in their files.
##     Run prints one note of rule `needless-parentheses` for each, before count.
##     Note changes no exit code, and no other compiler stands in silently (`GUIDE.md`, Toolchain).
##   Run fixes every file, and asks prover of each batch what its files asked.
##     Run fixes again each file that asked, at most `ASKS_MAX` times.
##   Compiler of pin is fetched where first file of it asks, so pin no file asks about costs none.
##   Fixers read each path whole, absolute and with `.` and `..` resolved (`toAbsolute`).
##     So test file, stub and umbrella read alike however command line names them.
##     Output prints path as named.
##   Rules of test file, stub and umbrella read nimble file nearest each file (`nimblesNearest`).
##     Run reads it from disk at or above directory of file, as it reads pin.
##     Directory holding several nimble files names none, as nimble refuses such directory.
##   Run reads no file as drive code and names no define for semantic pass.
##     Both are habits of caller's repository (`chain.nim`, `symbols.nim`).
##     So fixed waits stay unread, and each file compiles as its project's configuration alone
##         compiles it.
##   Fixers read text as commit stores it.
##     Where checkout wrote CRLF that commit turns back into LF, run reads LF (`isConverted`).
##       It writes CRLF back.
##       So no CR reads as trailing whitespace, and no fix rewrites line endings.
##       `core.autocrlf` writes such CRLF on Windows by default.
##     CRLF that commit keeps is read as written, and stays finding.
##   `outcome` decides what run writes and prints from text alone, so suite drives it with no file.
##   `main` reads files, runs git, writes and prints.
##
##   Cost: caller citing article maps rule id (`curator/overseer` holds `CITATIONS`).
##     It does so since rule id is stable name for tool reading output.
##   Cost: directory is read through git, so file git ignores, or does not list yet, is unread
##       there.
##     Named file is read whatever git says.
##   Cost: first run on pin machine lacks fetches release, in seconds, or builds commit, in minutes.
##     It does so once; cache serves it after (`compilers.nim`).
##   Cost: nested package pinning nothing takes `nim` on `PATH`, never pin of package around it.
##     It does so since nearest nimble file decides.

{.experimental: "strictFuncs".}

import std/[
  algorithm, options, os, osproc, parseopt, sequtils, sets, streams, strutils, tables, terminal,
]
from std/unicode import runeSubStr
import ../../../crier/src/crier
import ./[
  chain, compilers, configurations, conversions, cuts, edits, fences, idioms, landmarks, markers,
  messages, names, packages, parentheses, pins, pools, proofs, purity, reports, rewrites, rules,
  staging, symbols, views, writes,
]


const  #  Hold usage text that command prints.
  USAGE = """
Usage: knoller [--dry-run] [--nim:path] [--form:terminal|line] [--full] [--rules:id,...]
               [--skip:id,...] path...

Fix each Nim file path names; directory stands for Nim files git lists under it.
Run takes fast rules alone, unless options below name rules.

Options:
  --dry-run      write nothing; report each change due, and exit 1 where any
  --nim:path     compiler whose parser proves each parentheses removal; default:
                 compiler of pin of nearest nimble file above each file, else `nim`
  --form:terminal|line
                 print each finding in terminal form or on one line; default:
                 terminal form at terminal, one line in pipe or log
  --full         take every rule but experimental ones, expensive ones too
  --rules:id,... take each rule id names, as `name-case`, alone or beside `--full`;
                 experimental rule runs only where named so
  --skip:id,...  take no rule id names; id naming no rule, and rule both named and
                 skipped, are usage errors
  -h, --help     print this text
"""
    ## Hold text `--help` prints, and text usage error prints after its reason.
  KEYS_HELP = ["h", "help"]  ## Spell options that ask for usage alone.
  FORM_TERMINAL = "terminal"  ## Spell value of `--form` that prints each finding in terminal form.
  FORM_LINE = "line"  ## Spell value of `--form` that prints each finding on one line.
  MARK_BYTES = "\xEF\xBB\xBF"
    ## Spell byte order mark, which Nim skips as first bytes of file alone.
  FILE_CONFIGURATION = "nim.cfg"
    ## Name configuration beside nimble file, whose search path names library package builds on.


type  #  Define options of command, and what one run reads, asks and writes.
  Options* = object  ## Define parsed command line.
    is_dry_run*: bool  ## Tell whether run reports changes due and writes none.
    nim*: string
      ## Name compiler whose parser proves each removal of parentheses; empty: none named.
    form*: Option[Form]  ## Form each finding prints in; none where terminal picks it.
    paths*: seq[string]  ## List paths named, files or directories, in order given.
    rules*: set[Rule]  ## Hold rules run takes, as `rulesTaken` reads options naming them.
    is_help*: bool  ## Tell whether `--help` asks for usage alone.

  Outcome* = object  ## Define what one run writes and prints, and its exit code.
    written*: seq[(string, string)]  ## List path and new text of each file that changes.
    lines*: seq[string]  ## Hold lines printed, in order.
    code*: int  ## Exit code: 0 clean; 1 finding left, file unsettled, change due on `--dry-run`.
    asked*: seq[string]  ## Hold source chain asked parser about and no answer holds yet.

  Batch* = object  ## Define files whose groups one compiler proves, and its prover.
    paths*: seq[string]  ## List path of each file, as named.
    prover*: Prover  ## Hold parser of compiler these files take.

  Listings* = object
    ## Define Nim files git lists in each project, read once in run (#1128).
    ##   Each pass reads listing pass before it read.
    ##   So git runs once for each project, whatever passes run.
    files: Table[string, seq[(string, string)]]
      ## Hold path, relative to project, and text of each file, by absolute directory of project.

  Pinning = object  ## Define nearest nimble file at or above directory, and pin it names.
    pin: Option[string]  ## Pin it names; `none` where no nimble file stands above, or names none.
    refusal: string  ## Name directory holding several nimble files, so no pin; empty where one.
    nimble: string
      ## Locate that nimble file by path, `/` separated.
      ##   Path is empty where none stands above, or where directory holds several, which nimble
      ##       refuses.

  Part = object  ## Define what fix of one file gives, before `joined` sorts it into outcome.
    path: string  ## Hold path as named.
    source: string  ## Hold text of file as given, whose lines findings show.
    written: seq[(string, string)]  ## Hold path and new text, where file changes.
    fixed, left, held: seq[Report]
      ## Rewrite, finding left with reason of refused rename as its help, and note, unsorted.
      ##   Note is of fence, debug output or pass that resolved none.
    unsettled: string  ## Say why fixers leave file as written (`Fix.unsettled`); empty if settled.
    asked: seq[string]  ## Hold source chain asked parser about and no answer holds yet.

  JobHints = object  ## Define module rule 7 checks with hints, so compiler names symbol never used.
    text: string  ## Hold text of module.
    directory: string  ## Name absolute directory module checks in.
    nim: string  ## Name compiler checking it.

  JobAsked = object
    ## Define one call marker pass asks before it confirms.
    ##   Call is run of `nimsuggest` of importer, or check of module with hints.
    ##   Neither reads answer of other, so pool runs both at once.
    case is_check: bool  ## Tell whether job checks module with hints.
    of true: hints: JobHints  ## Hold module checked with hints.
    of false: run: Run  ## Hold run of `nimsuggest` of importer.

  AnswerAsked = object  ## Define what one `JobAsked` answers.
    written: Written  ## Hold what run of `nimsuggest` wrote; empty for check.
    checked: Checked  ## Hold what check of module with hints said; empty for run.

  Asking = object
    ## Define what marker pass reads of one project before any call.
    ##   It also holds index of each call pass asks among calls of every project.
    ##     So two projects asking one call share it.
    project: string  ## Name absolute directory of project.
    scope: seq[(string, string)]  ## Hold path, relative to project, and text of each file it reads.
    compiler: string  ## Name compiler checking its files.
    importers: seq[string]  ## List each file opening module with `{.all.}`, in order of scope.
    modules: seq[string]  ## List each module some importer opens with `{.all.}`.
    runs: seq[(string, Run, int)]
      ## List importer, its own run of `nimsuggest`, and index of run alike it among runs of pass.
    checks: seq[int]  ## List index of check of each module with hints among checks of pass.
    confirms: seq[(string, int)]
      ## Pair importer with index of its confirmation among those of pass.
    uses: Table[string, Uses]  ## Hold uses of each file, by path relative to project.

  Planning = object
    ## Define rename planner holds while pool runs what each rename asks.
    ##   It holds plan done before any call.
    ##   Else it holds rename, its scope, and each run it asks, with index of run alike among runs.
    plan: Plan  ## Plan done, or rename waiting on its runs.
    path: string  ## Locate declaring file by path, as named; empty where plan names it already.
    project: string  ## Name absolute directory of project of declaring file.
    reach: seq[(string, string)]
      ## Hold path, relative to project, and text of each file rename reads.
    runs: seq[(Run, int)]  ## Pair each run rename asks with index of run alike among runs of pass.
    is_asked: bool  ## Tell whether rename waits on runs, else plan is done.

  JobMarkers = object
    ## Define `{.all.}` imports of one importer that pass reads reaching nothing.
    ##   Check of importer without each such import confirms it reaches nothing.
    ##   Job holds no path of importer, which names no edit.
    ##     So importer two projects confirm alike is one job.
    text: string  ## Hold text of importer.
    prefix, suffix: string  ## Hold text of includer around importer; empty where importer is entry.
    folder: string  ## Name absolute directory importer checks in.
    nim: string  ## Name compiler checking it.
    sites: seq[(int, int)]  ## Locate each such import by one-based line and zero-based byte column.

  JobPure = object  ## Define file rule 11 asks compiler about, as `provenPure` reads it.
    source: string  ## Hold text of file.
    sites: seq[(int, int)]  ## Locate each candidate by one-based line and zero-based byte column.
    directory: string  ## Name absolute directory file proves in.
    nim: string  ## Name compiler proving it.
    prefix, suffix: string  ## Hold text of includer around file; empty where file is entry.

  JobPart = object
    ## Define one file `part` fixes on thread of pool, with what it reads of run.
    ##   Proofs of its batch and plans of run stay in caller, read in place.
    ##     They stay there as each copy would hold every source asked.
    path, source: string  ## Hold path as named, and text as given.
    is_dry_run: bool  ## Tell whether run reports changes due and writes none.
    directory: string  ## Name directory path is named from.
    proofs: ptr Proofs  ## Refer to answers of parser of batch holding file.
    answer: Answer  ## Hold answer of semantic pass for file.
    uses: Uses  ## Hold use of each private symbol and `{.all.}` of file.
    pures: Pures  ## List each `proc` compiler checks as `func` in file.
    plans: ptr seq[Plan]  ## Refer to rename of each declaration of run, planned or refused.
    nimble: string  ## Name nimble file nearest file; empty where none stands above.
    has_format_value: bool  ## Tell whether package of file declares `formatValue`.
    constants: seq[string]  ## List constants other modules of package export.
    configurations: Configurations  ## Hold defaults of configurations of package.
    names: NamesPackage  ## Hold names of package, aliases of library it builds on among them.
    rules: set[Rule]  ## Hold rules run takes.


func rulesNamed(value: string): tuple[rules: seq[Rule], unknown: seq[string]] =
  ## Read each rule ids of value name, split at `,`, and each id naming none; empty id names none.
  for id in value.split(','):
    let rule = id.parseRule
    if rule.isSome: result.rules.add rule.get
    else: result.unknown.add id


func refusal(kind: CmdLineKind; key, value: string): string =
  ## Explain why run takes no option of this kind, name and value; empty where it takes it.
  ##   Kind gives dashes as typed.
  ##   Id of `--rules` and `--skip` that names no rule is `idsUnknown`'s.
  let
    name = (if kind == cmdLongOption: "--" else: "-") & key
    given = "; got `" & value & "` for `" & name & "`."
  case key
  of "dry-run", "full", KEYS_HELP: (if value.len == 0: "" else: "Option takes no value" & given)
  of "check": "Run that writes nothing takes `--dry-run`; got `" & name & "`."
  of "nim": (if value.len > 0: "" else: "Option takes path of compiler after `:`" & given)
  of "form":
    if value in [FORM_TERMINAL, FORM_LINE]: ""
    else:
      "Option takes `" & FORM_TERMINAL & "` or `" & FORM_LINE & "` after `:`" & given
  of "rules", "skip":
    if value.len > 0: "" else: "Option takes ids of rules after `:`" & given
  else: "Knoller takes no such option; got `" & name & "`."


proc parseOptions*(arguments: openArray[string]): Option[Options] =
  ## Parse command line.
  ##   `none` on unknown option, value where none belongs, `--nim` without one, or no path.
  ##   `none` too on id naming no rule, or rule both named and skipped.
  ##   `--help` asks for usage alone, so nothing after it is read.
  ##   Rules run takes are those `rulesTaken` reads from `--rules`, `--skip` and `--full`, each
  ##       repeatable.
  var
    options = Options()
    parser = initOptParser(@arguments)
    named, skipped: seq[Rule]
    is_full = false
  for kind, key, value in parser.getopt():
    case kind
    of cmdArgument: options.paths.add key
    of cmdLongOption, cmdShortOption:
      if refusal(kind, key, value).len > 0: return none(Options)
      case key
      of "dry-run": options.is_dry_run = true
      of KEYS_HELP: return some(Options(is_help: true))
      of "nim": options.nim = value
      of "form":
        options.form = some(if value == FORM_LINE: Form.Line else: Form.Terminal)
      of "full": is_full = true
      else:
        let (rules, unknown) = value.rulesNamed
        if unknown.len > 0: return none(Options)
        if key == "rules": named.add rules else: skipped.add rules
    of cmdEnd: break
  if options.paths.len == 0 or named.anyIt(it in skipped): return none(Options)
  options.rules = rulesTaken(named, skipped, is_full)
  some(options)


proc refusals*(arguments: openArray[string]): seq[string] =
  ## Explain each option no run takes, in order given, then command line that names no path.
  ##   So usage error says what to change.
  ##   `--help` needs no path, so command line that asks it lacks none.
  var
    parser = initOptParser(@arguments)
    is_lacking = true  # No path yet, and nothing that needs none.
  for kind, key, value in parser.getopt():
    if kind == cmdArgument or key in KEYS_HELP: is_lacking = false
    if kind != cmdArgument and refusal(kind, key, value).len > 0:
      result.add refusal(kind, key, value)
  if is_lacking: result.add "Run names no path of file or directory."


proc idsUnknown*(arguments: openArray[string]): seq[string] =
  ## Read each id `--rules` or `--skip` names that names no rule, in order given, so usage error
  ##     says which.
  ##   Option with no value names no id, and `refusals` says so.
  var parser = initOptParser(@arguments)
  for kind, key, value in parser.getopt():
    if kind in {cmdLongOption, cmdShortOption} and key in ["rules", "skip"] and value.len > 0:
      result.add value.rulesNamed.unknown


proc idsNamedAndSkipped*(arguments: openArray[string]): seq[string] =
  ## Read id of each rule `--rules` names and `--skip` names too, once.
  ##   Read them in order `--rules` names them, so usage error says which.
  var
    parser = initOptParser(@arguments)
    named: seq[Rule]
    skipped: set[Rule]
  for kind, key, value in parser.getopt():
    if kind notin {cmdLongOption, cmdShortOption}: continue
    if key == "rules": named.add value.rulesNamed.rules
    elif key == "skip":
      for rule in value.rulesNamed.rules: skipped.incl rule
  for rule in named.deduplicate:
    if rule in skipped: result.add rule.id


func dialect*(path: string): Option[Dialect] =
  ## Read dialect of file by its extension; `none` for file of no Nim dialect.
  for dialect in Dialect:
    if path.endsWith(EXTENSIONS[dialect]): return some(dialect)
  none(Dialect)


func toAbsolute*(path, directory: string): string =
  ## Read path whole, as fixers read it.
  ##   Path is absolute, from directory it is named from, with `.` and `..` resolved.
  ##   Separator is `/` on every platform (`slashed`).
  ##     It is so since rules split path there to find tests, stubs and umbrella.
  slashed(if path.isAbsolute: path.normalizedPath else: normalizedPath(directory / path))


func shownAs(reports: openArray[Report], path: string): seq[Report] =
  ## Map each report of one file to path as named, which output prints.
  for report in reports:
    var shown = report
    shown.path = path
    result.add shown


func located(report: Report): string =
  ## Render location and rule of report: `path:line: <rule-id>`, line `0` left out.
  let location = if report.line == 0: report.path else: report.path & ":" & $report.line
  location & ": " & report.rule.id


func `<`(a, b: Report): bool =
  ## Order reports by path, then line, then rule id, then message, so output is stable.
  if a.path != b.path: return a.path < b.path
  if a.line != b.line: return a.line < b.line
  if a.rule != b.rule: return a.rule.id < b.rule.id
  a.message < b.message


func isKeptTo(given, written: openArray[string]; line: int; report: Report): bool =
  ## Decide whether line as given reads as line fix wrote, report names.
  ##   Read from start of line to end of span of report.
  ##     So column of report stands under its rune in line as given.
  ##   Line fix inserted is kept nowhere.
  if line == 0 or line > given.len or report.line > written.len: return false
  let runes = report.column - 1 + max(report.span, 1)
  given[line - 1].runeSubStr(0, runes) == written[report.line - 1].runeSubStr(0, runes)


func folded(left: openArray[Report]; refused: openArray[Plan]; path: string): seq[Report] =
  ## Fold each rename refused at its declaration in file of path into findings at its line.
  ##   Rename folds into finding whose actual value is name as declared, and that it would settle.
  ##   It would settle finding of its rule.
  ##   Where rename of case is refused, it would settle finding of name cut and abbreviation too.
  ##     It does so since case rename takes both in (`composed`).
  ##   Other name of that rule on that line keeps its own help.
  ##   Reason becomes help (`helpRefused`), so problem prints once and counts once (#1127).
  ##   Name rule asks becomes value expected where check gives none.
  ##     Where it clashes, no finding expects it, since fix refused that very name.
  ##   Refusal no finding answers stands as finding of its own.
  ##   Later refusal wins, so cut refused on its own keeps its own reason.
  result = @left
  for plan in refused:
    let rename = plan.rename
    var settled = {rename.rule}
    if rename.rule in {Rule.CaseName, Rule.CaseMember}:
      settled.incl {Rule.CutName, Rule.Abbreviation}
    var is_folded = false
    for report in result.mitems:
      if report.path != path or report.line != rename.line or report.rule notin settled or
          report.toNotice.actual != some(rename.name):
        continue
      report.help = plan.helpRefused
      if plan.is_clash:
        if report.expected.get("").identity == rename.renamed.identity:
          report.expected = none(string)
      elif report.rule == rename.rule and report.expected.isNone:
        report.expected = some(rename.renamed)
      is_folded = true
    if is_folded: continue
    result.add initReport(
      path,
      rename.line,
      rename.rule,
      "Name takes rename to `" & rename.renamed & "`, which fix refuses; got `" & rename.name &
        "`.",
      expected = plan.expectedRefused,
      help = plan.helpRefused,
    )


func part(
  path, source: string;
  is_dry_run: bool;
  directory: string;
  proofs: Proofs;
  answer: Answer;
  uses: Uses;
  pures: Pures;
  plans: openArray[Plan];
  nimble: string;
  has_format_value: bool;
  constants: seq[string];
  configurations: Configurations;
  names: NamesPackage;
  rules: set[Rule];
): Part =
  ## Fix one file of Nim dialect, as `outcome` does: what file writes and reports, and what it
  ##     asks parser.
  ##   These are written first, from source as given:
  ##     - renames planned whole across files;
  ##     - conversion semantic pass settles;
  ##     - alias of each landmark index.
  ##   File whose candidate pass could not resolve keeps each conversion, with note saying why.
  ##   Rename refused folds its reason into finding of its rule where it is declared (`folded`).
  ##   Rules of tests, stubs and umbrella read nimble file nearest file, read whole as path is.
  ##   Interpolated strings join only where package declares no `formatValue` (`has_format_value`).
  ##   Branch on what build fixes reads `constants` other modules of package export.
  ##   Configuration blocks read defaults of package (`configurations`).
  ##   Name cut, landmark alias and calls of constructor read names of package (`names`).
  ##   Rule run skips writes no edit and no step of chain, and prints no report (`rules`).
  ##     So fact of its pass handed in stays unread.
  let
    dialect = path.dialect.get
    layout = path.toAbsolute(directory)
    nimble_layout = if nimble.len == 0: "" else: nimble.toAbsolute(directory)
    fence = source.fence
    held = checkFenceHeld(
      layout,
      source,
      dialect,
      proofs,
      nimble = nimble_layout,
      constants = constants,
      configurations = configurations,
      names = names,
      rules = rules,
    )
  result.held = (held & warnDebug(layout, source, nimble_layout)).shownAs(path)
  if fence.lines.len > 0 and Rule.ParenthesesNeedless in rules:
    result.asked.add source.questions(proofs)
  var
    renamed: seq[Edit]
    rewritten: seq[Report]
    refused: seq[Plan]  # Rename refused at its declaration, whose reason folds into finding.
  for plan in plans:
    if plan.rename.rule notin rules: continue
    if plan.refusal.len > 0:
      if plan.rename.path == path: refused.add plan
      continue
    renamed.add plan.edits.getOrDefault(path)
    for (file, line) in plan.lines:
      if file == path: rewritten.add initReport(path, line, plan.rename.rule)
  # Rule run skips reads no fact of its pass, as pass it never ran gives none.
  let
    answer = if Rule.Conversion in rules: answer else: Answer()
    uses = if Rule.UsedMarker in rules: uses else: Uses()
    pures = if Rule.PureFunc in rules: pures else: Pures()
  var semantic = renamed  # Edits of renames, conversions, aliases, markers and `func`.
  if answer.reason.len > 0:
    result.held.add initReport(
      path,
      0,
      Rule.Conversion,
      "Semantic pass resolved no name, so each type conversion stays as written; got `" &
        answer.reason & "`.",
    )
  elif answer.symbols.len > 0:
    let (edits, reports) = editsConversion(layout, source, answer, fence.lines, renamed)
    semantic.add edits
    rewritten.add reports.shownAs(path)
  if Rule.AliasLandmark in rules:
    let (aliased, aliasing) =
      editsLandmark(layout, source, names.landmarks, fence.lines, semantic)
    semantic.add aliased
    rewritten.add aliasing.shownAs(path)

  # Write markers, then `func`, beside edits before them; check of each keeps what fix leaves.
  if uses.reason.len > 0:
    result.held.add initReport(
      path,
      0,
      Rule.UsedMarker,
      "Semantic pass resolved no use, so each private symbol and `{.all.}` stays as written; " &
        "got `" & uses.reason & "`.",
    )
  if pures.reason.len > 0:
    result.held.add initReport(
      path,
      0,
      Rule.PureFunc,
      "Compiler proved no routine pure, so each `proc` stays as written; got `" & pures.reason &
        "`.",
    )
  let (marks, marked) = editsMarkers(layout, source, uses, fence.lines, semantic)
  semantic.add marks
  let (funcs, purified) = editsPure(layout, source, pures, fence.lines, semantic)
  semantic.add funcs
  rewritten.add (marked & purified).shownAs(path)
  var kept: seq[Report]  # Report of each check that no edit writes, which person fixes.
  for report in checkMarkers(layout, source, uses) & checkPure(layout, source, pures):
    if not (marked & purified).anyIt(it.line == report.line and it.rule == report.rule):
      kept.add report

  # Chain runs on what edits leave; marker moving doc to own line traces back (`chain`).
  let
    base = source.applied(semantic)
    moved = Fix(source: base, origin: source.originApplied(semantic))
    fix = moved.chain(
      formatted(
        layout,
        base,
        dialect,
        proofs,
        nimble = nimble_layout,
        has_format_value = has_format_value,
        constants = constants,
        configurations = configurations,
        rules = rules,
      ),
    )
  result.asked.add fix.asked
  var after = checkSource(
    layout,
    fix.source,
    dialect,
    proofs,
    nimble = nimble_layout,
    constants = constants,
    configurations = configurations,
    names = names,
  )
  let
    given = source.split('\n')
    written = fix.source.split('\n')
  for report in after.mitems:
    let line = fix.traced(report.line)  # Line as given.
    if report.column > 0 and not given.isKeptTo(written, line, report):
      report.column = 0
      report.span = 0
    report.line = line
  result.path = path
  result.source = source
  result.unsettled = fix.unsettled
  result.left = (kept & after).filterIt(it.rule in rules).shownAs(path).folded(refused, path)
  result.held = result.held.filterIt(it.rule in rules)
  if fix.source == source: return
  result.fixed = rewritten & fix.fixed.shownAs(path)
  if not is_dry_run: result.written.add (path, fix.source)


func fixedPart(job: JobPart): Part =
  ## Fix one file as `part` does, so thread of pool runs it.
  part(
    job.path,
    job.source,
    job.is_dry_run,
    job.directory,
    job.proofs[],
    job.answer,
    job.uses,
    job.pures,
    job.plans[],
    job.nimble,
    job.has_format_value,
    job.constants,
    job.configurations,
    job.names,
    job.rules,
  )


func joined(
  parts: openArray[Part],
  is_dry_run: bool,
  failures: openArray[string],
  form = Form.Line,
  is_colored = false,
): Outcome =
  ## Sort reports of each file's part into lines printed, and decide exit code.
  ##   Lines print through renderer in form asked (STYLE.md §3).
  ##   Rewrite is of group `auto`, and finding left of `manual`.
  ##   Fence, debug output, pass that resolved none and each failure of prover are of `note`.
  ##   Line form prints these, as tool reads it (#1139):
  ##     - rewrite and unsettled file on one line each;
  ##     - each other finding on one line;
  ##     - then sentence of terminal form.
  ##   Terminal form prints these (`renderTally`, #1127):
  ##     - rewrites as rows, `fixed` after run that writes them;
  ##     - then unsettled files;
  ##     - then block of each other finding, blank line before each;
  ##     - then table and sentence.
  var
    fixed, left, held: seq[Report]
    unsettled: seq[string]
    texts: Table[string, seq[string]]  # Lines of each file as given, by path as named.
  for part in parts:
    result.written.add part.written
    result.asked.add part.asked
    fixed.add part.fixed
    left.add part.left
    held.add part.held
    texts[part.path] = part.source.split('\n')
    if part.unsettled.len > 0: unsettled.add part.path & ": unsettled: " & part.unsettled

  func textLine(report: Report): Option[string] =
    ## Read text of line report names, as file gives it; none for whole file or file unread.
    let lines = texts.getOrDefault(report.path)
    if report.line > 0 and report.line <= lines.len: some(lines[report.line - 1])
    else: none(string)

  var notices: seq[Notice]
  for report in left.sorted: notices.add report.toNotice(report.textLine)
  for report in held.sorted:
    notices.add report.toNotice(report.textLine, group = GroupNotice.Note)
  for failure in failures:
    if failure.len > 0:
      let report = initReport("", 0, Rule.ParenthesesNeedless, failure)
      notices.add report.toNotice(group = GroupNotice.Note)
  let autos = fixed.sorted.mapIt(it.toNotice(group = GroupNotice.Auto))
  case form
  of Form.Line:
    let outcome = if is_dry_run: " to fix" else: " fixed"
    for report in fixed.sorted: result.lines.add report.located & outcome
    for line in unsettled.sorted: result.lines.add line
    for notice in notices: result.lines.add notice.render(form)
    result.lines.add (autos & notices).renderSentence(not is_dry_run, unsettled = unsettled.len)
  of Form.Terminal:
    # Rows of `auto` first, then unsettled files, then block of each other finding, then table.
    result.lines.add autos.renderRows(not is_dry_run, is_colored)
    for line in unsettled.sorted: result.lines.add line
    for notice in notices:
      result.lines.add ""
      result.lines.add notice.render(form, is_colored)
    if result.lines.len > 0: result.lines.add ""
    result.lines.add (autos & notices).renderTally(not is_dry_run, is_colored, unsettled.len)
  result.code = if left.len + unsettled.len > 0 or (is_dry_run and fixed.len > 0): 1 else: 0
  result.asked = result.asked.deduplicate


func nimblesFormatting(
  files: openArray[(string, string)], nimbles: Table[string, string]
): seq[string] =
  ## Read nimble file of each package whose file of run declares `formatValue`.
  ##   Nimble file is named as `nimbles` holds it.
  ##   Empty name stands for files with no nimble file above.
  for (path, source) in files:
    if path.dialect.isSome and source.isDeclaringFormatValue: result.add nimbles.getOrDefault(path)


func constantsPackage(
  files: openArray[(string, string)], nimbles: Table[string, string]
): Table[string, seq[string]] =
  ## Read constants each module of run exports, by nimble file of its package.
  ##   Nimble file is named as `nimbles` holds it.
  ##   Empty name stands for files with no nimble file above.
  for (path, source) in files:
    if path.dialect == some(Dialect.Module):
      result.mgetOrPut(nimbles.getOrDefault(path), @[]).add source.constantsExported


func nimblesConfigurations(
  files: openArray[(string, string)], nimbles: Table[string, string]
): Table[string, Configurations] =
  ## Read defaults of configurations of each package from its modules of run, by nimble file.
  ##   Nimble file is named as `nimbles` holds it.
  ##   Empty name stands for files with no nimble file above.
  var sources: Table[string, seq[string]]
  for (path, source) in files:
    if path.dialect != some(Dialect.Module): continue
    sources.mgetOrPut(nimbles.getOrDefault(path), @[]).add source
  for nimble, each in sources: result[nimble] = readConfigurations(each)


func namesByPackage(
  files: openArray[(string, string)];
  nimbles: Table[string, string];
  libraries: Table[string, seq[string]];
): Table[string, NamesPackage] =
  ## Read names of each package from its modules of run, by nimble file.
  ##   Read aliases of library it builds on too (`libraries`).
  ##   Nimble file is named as `nimbles` holds it.
  ##   Empty name stands for files with no nimble file above, which read as one package.
  var sources: Table[string, seq[string]]
  for (path, source) in files:
    if path.dialect != some(Dialect.Module): continue
    sources.mgetOrPut(nimbles.getOrDefault(path), @[]).add source
  for nimble, each in sources:
    result[nimble] = namesPackage(each, libraries.getOrDefault(nimble))


func outcome*(
  files: openArray[(string, string)],
  locked: openArray[string],
  is_dry_run: bool,
  directory = "/",
  proofs = Proofs(),
  failure = "",
  answers = initTable[string, Answer](),
  plans: openArray[Plan] = [],
  nimbles = initTable[string, string](),
  uses = initTable[string, Uses](),
  pures = initTable[string, Pures](),
  libraries = initTable[string, seq[string]](),
  form = Form.Line,
  is_colored = false,
  rules = RULES_LIBRARY,
): Outcome =
  ## Fix each file of Nim dialect, as path and text, and decide what run writes and prints.
  ##   File `locked` names, or of no dialect, is passed over.
  ##   Fixers read each path whole from directory it is named from (`toAbsolute`).
  ##   Parentheses go where `proofs` prove them.
  ##     Each source no answer reaches is in `Outcome.asked`.
  ##     Source as given is there too where fence holds lines, since note of fence reads it.
  ##   Failure of prover prints as note.
  ##   Conversion goes where answer of semantic pass for path settles it (`resolveConversions`).
  ##   Rename goes where its plan writes path (`planRenames`).
  ##   Marker goes where `uses` of path ask it (`resolveMarkers`).
  ##   `func` goes where `pures` of path prove it (`resolvePures`).
  ##   Rules of tests, stubs and umbrella read nimble file nearest each path (`nimblesNearest`).
  ##     `nimbles` holds it by path as named; path it lacks has none above.
  ##   Branch on what build fixes reads constants each module of run exports, by that nimble file
  ##       (`constantsPackage`).
  ##   Configuration blocks read defaults of package by that nimble file too
  ##       (`nimblesConfigurations`).
  ##   Name cut, landmark alias and calls of constructor read names of package by that nimble file
  ##       too (`namesByPackage`).
  ##     They read aliases of library package builds on too, as `libraries` holds its modules.
  ##   Each rule `rules` leaves out writes and prints nothing, and its fact stays unread (`part`).
  let
    formatting = files.nimblesFormatting(nimbles)
    constants = files.constantsPackage(nimbles)
    configurations = files.nimblesConfigurations(nimbles)
    names = files.namesByPackage(nimbles, libraries)
  var parts: seq[Part]
  for (path, source) in files:
    if path.dialect.isNone or path in locked: continue
    parts.add part(
      path,
      source,
      is_dry_run,
      directory,
      proofs,
      answers.getOrDefault(path),
      uses.getOrDefault(path),
      pures.getOrDefault(path),
      plans,
      nimbles.getOrDefault(path),
      nimbles.getOrDefault(path) in formatting,
      constants.getOrDefault(nimbles.getOrDefault(path)),
      configurations.getOrDefault(nimbles.getOrDefault(path)),
      names.getOrDefault(nimbles.getOrDefault(path)),
      rules,
    )
  parts.joined(is_dry_run, [failure], form, is_colored)


proc outcomeProven*(
  files: openArray[(string, string)],
  locked: openArray[string],
  is_dry_run: bool,
  directory: string,
  batches: openArray[Batch],
  answers = initTable[string, Answer](),
  plans: openArray[Plan] = [],
  nimbles = initTable[string, string](),
  uses = initTable[string, Uses](),
  pures = initTable[string, Pures](),
  libraries = initTable[string, seq[string]](),
  form = Form.Line,
  is_colored = false,
  rules = RULES_LIBRARY,
): Outcome =
  ## Fix files as `outcome` does, and ask prover of each batch what its files asked.
  ##   Fix again each file that asked, at most `ASKS_MAX` times.
  ##   Prover that fails is asked no more, and its failure prints as note, one for each batch.
  ##   Each batch holds answers of its own, since two compilers can read one source otherwise.
  ##   File that asked nothing read only sources answered, and answer once held never changes.
  ##     So fixing it again would give same part.
  ##   Each fix runs on threads of pool (`pools.nim`), and parts keep order of files, as one loop
  ##       gives them.
  ##   Proofs change only between runs of pool, in caller.
  let
    read = files.filterIt(it[0].dialect.isSome and it[0] notin locked)
    formatting = files.nimblesFormatting(nimbles)
    constants = files.constantsPackage(nimbles)
    configurations = files.nimblesConfigurations(nimbles)
    names = files.namesByPackage(nimbles, libraries)
  var
    proofs = newSeq[Proofs](batches.len)
    failures = newSeq[string](batches.len)
    held = @plans  # Plans of run, which each job reads in place.
    owners: seq[int]
    jobs: seq[JobPart]
  for (path, source) in read:
    var owner = -1
    for b, batch in batches:
      if path in batch.paths: owner = b
    doAssert owner >= 0, "File reads in no batch; got `" & path & "`."
    owners.add owner
    let nimble = nimbles.getOrDefault(path)
    jobs.add JobPart(
      path: path,
      source: source,
      is_dry_run: is_dry_run,
      directory: directory,
      proofs: proofs[owner].addr,
      answer: answers.getOrDefault(path),
      uses: uses.getOrDefault(path),
      pures: pures.getOrDefault(path),
      plans: held.addr,
      nimble: nimble,
      has_format_value: nimble in formatting,
      constants: constants.getOrDefault(nimble),
      configurations: configurations.getOrDefault(nimble),
      names: names.getOrDefault(nimble),
      rules: rules,
    )

  # Fix each file once, with answers of batch holding it.
  var parts = jobs.mapParallel(fixedPart)

  # Ask prover of each batch what its files asked, then fix again each file that asked.
  for ask in 1..ASKS_MAX:
    var is_asked = false
    for b, batch in batches:
      var asked: seq[string]
      for k, part in parts:
        if owners[k] == b: asked.add part.asked
      if asked.len == 0: continue
      is_asked = true
      if failures[b].len > 0:
        for source in asked: proofs[b].answers[source] = @[]
      else: failures[b] = proofs[b].answered(asked.deduplicate, batch.prover)
    if not is_asked: break
    let again = toSeq(0..<parts.len).filterIt(parts[it].asked.len > 0)
    for k, part in again.mapIt(jobs[it]).mapParallel(fixedPart): parts[again[k]] = part
  parts.joined(is_dry_run, failures, form, is_colored)


proc outcomeProven*(
  files: openArray[(string, string)],
  locked: openArray[string],
  is_dry_run: bool,
  directory: string,
  prover: Prover,
): Outcome =
  ## Fix files as batch form does, every file proven by one prover, as `--nim` names it.
  let batch = Batch(paths: files.mapIt(it[0]), prover: prover)
  outcomeProven(files, locked, is_dry_run, directory, [batch])


proc pinning(directory: string, seen: var Table[string, Pinning]): Pinning =
  ## Read pin of nearest nimble file at or above directory, each directory read once.
  if directory in seen: return seen[directory]
  var nimbles: seq[string]
  for kind, path in walkDir(directory):
    let name = path.extractFilename
    if kind in {pcFile, pcLinkToFile} and name.len > EXTENSIONS[Dialect.Package].len and
        name.endsWith(EXTENSIONS[Dialect.Package]):
      nimbles.add path
  let parent = directory.parentDir
  result =
    if nimbles.len > 1: Pinning(refusal: directory)
    elif nimbles.len == 1: Pinning(pin: readFile(nimbles[0]).pinNim, nimble: nimbles[0].slashed)
    elif parent.len == 0 or parent == directory: Pinning()
    else: pinning(parent, seen)
  seen[directory] = result


proc nimblesNearest(paths: openArray[string], directory: string): Table[string, string] =
  ## Read nimble file nearest each path, at or above its directory, keyed by path as named.
  ##   Each path reads whole (`toAbsolute`).
  ##   Path with none above, or under directory holding several, which nimble refuses, takes none.
  ##   Lookup reads file system, so it stays here, and chain takes its answer.
  var seen = initTable[string, Pinning]()
  for path in paths:
    let nimble = pinning(path.toAbsolute(directory).parentDir, seen).nimble
    if nimble.len > 0: result[path] = nimble


proc groupByCompiler*(
  paths: openArray[string]; nim, directory: string; provers: ProversPin
): seq[Batch] =
  ## Group files by compiler proving their groups.
  ##   Compiler is one `nim` names, for every file.
  ##   Else it is compiler of pin of nearest nimble file at or above directory of file.
  ##     Each pin takes one batch, and `provers` gives its prover.
  ##   Else it is `nim` on `PATH`.
  ##   Directory holding several nimble files trusts no pin.
  ##     So its files take prover answering none, with note naming it.
  ##   Paths read from directory they are named from (`toAbsolute`); batch keeps order of first
  ##       path.
  if nim.len > 0: return @[Batch(paths: @paths, prover: proverCompiler(nim))]
  var
    keys: seq[string]
    seen = initTable[string, Pinning]()
  for path in paths:
    let
      pinning = pinning(path.toAbsolute(directory).parentDir, seen)
      key =
        if pinning.refusal.len > 0: "refusal " & pinning.refusal
        elif pinning.pin.isSome: "pin " & pinning.pin.get
        else: "path"
    var k = keys.find(key)
    if k < 0:
      keys.add key
      result.add Batch(
        prover:
          if pinning.refusal.len > 0:
            proverFailure(
              "Parser proved no removal, since directory holds several nimble files, so no " &
              "pin is trusted; got `" & pinning.refusal & "`.",
            )
          elif pinning.pin.isSome: provers(pinning.pin.get)
          else: proverCompiler(NIM),
      )
      k = keys.high
    result[k].paths.add path


func listing*(directory, output: string; code: int): tuple[files: seq[string], refusal: string] =
  ## Read Nim files git lists under directory, sorted.
  ##   Read them from output and exit code of `git ls-files -z` run there.
  ##   Refusal says why directory names none, and is empty where it names some.
  ##   Each path reads with separator `/` (`slashed`), as git lists it.
  ##     So output of one tree is same on every platform.
  if code != 0:
    result.refusal = "Directory lies outside git work tree, so git lists no file under it; got `" &
        directory & "`."
    return
  for name in output.split('\0'):
    if name.len > 0 and name.dialect.isSome: result.files.add slashed(directory / name)
  result.files.sort
  if result.files.len == 0:
    result.refusal = "Directory holds no Nim file that git lists; got `" & directory & "`."


func isConverted*(record, autocrlf: string): bool =
  ## Decide whether checkout wrote CRLF that commit turns back into LF.
  ##   Read one record of `git ls-files --eol`, and value of `core.autocrlf`.
  ##   Checkout did so where these hold:
  ##     - worktree holds CRLF;
  ##     - index holds LF or no file yet;
  ##     - git normalizes file, by `core.autocrlf` or by `text` or `eol` attribute, which `-text`
  ##         overrides.
  let
    info = record.split('\t')[0]
    at = info.find("attr/")
    attribute = if at < 0: "" else: info[at + "attr/".len .. ^1]
    words = attribute.splitWhitespace
  var index, worktree = ""
  for word in info[0 ..< (if at < 0: info.len else: at)].splitWhitespace:
    if word.startsWith("i/"): index = word["i/".len .. ^1]
    elif word.startsWith("w/"): worktree = word["w/".len .. ^1]
  let
    is_binary = "-text" in words
    is_text = words.anyIt(it == "text" or it.startsWith("text=") or it.startsWith("eol="))
    is_normalized = not is_binary and (is_text or autocrlf.strip in ["true", "input"])
  worktree in ["crlf", "mixed"] and index in ["", "lf", "none"] and is_normalized


func judged*(text: string, is_converted: bool): string =
  ## Read text as commit stores it: each CRLF turned LF where checkout converted file.
  ##   Byte order mark is dropped, so line written first in file never stands before it.
  let body = text[(if text.startsWith(MARK_BYTES): MARK_BYTES.len else: 0) .. ^1]
  if is_converted: body.replace("\r\n", "\n") else: body


func restored*(text, given: string; is_converted: bool): string =
  ## Read text to write as checkout writes it: each LF turned CRLF where checkout converted file.
  ##   Byte order mark opens it where file opened with one as `given`.
  (if given.startsWith(MARK_BYTES): MARK_BYTES else: "") &
      (if is_converted: text.replace("\n", "\r\n") else: text)


proc runGit*(
  directory: string, arguments: openArray[string]
): tuple[output, failure: string, code: int] =
  ## Run git in directory as direct process with argument list, never through shell.
  ##   Read stdout and stderr apart: output, what git says on stderr, and exit code.
  ##   Git ends warning on stderr in newline rather than NUL.
  ##     So stream carrying both would glue warning to first field of `-z` output.
  ##   Umbrella exports none of command line, so overseer reaches this proc here.
  ##     Overseer reads trees and commits through it too, in these modules:
  ##       - `tree.nim`;
  ##       - `merge.nim`;
  ##       - `sections_kept.nim`;
  ##       - `schemas.nim`;
  ##       - `dependencies.nim`.
  ##   Both pipes are drained before exit is waited on, since child blocks where pipe fills.
  ##   Git is external concern Article II.8 admits here (`PROVENANCE.md`, Git).
  ##     It alone lists files repository holds, and conversion of line endings checkout made.
  ##     `SYSTEM_KOCH` of overseer declares it.
  let process = startProcess(
    "git",
    args = @["-C", directory] & @arguments,
    options = {poUsePath},
  )
  defer: process.close
  result.output = process.outputStream.readAll
  result.failure = process.errorStream.readAll
  result.code = process.waitForExit


proc toDisk(path, directory: string): string =
  ## Read path of file on disk, each link resolved, so it tells files apart.
  ##   Path is named from directory, and separator is `/` (`slashed`).
  ##   Path that names no file reads whole, as `toAbsolute` reads it.
  ##   Windows resolves no link (`expandFilename`), so link reads as file of its own there.
  let whole = if path.isAbsolute: path else: directory & "/" & path
  if fileExists(whole): slashed(whole.expandFilename) else: path.toAbsolute(directory)


func endingShared(a, b: string): int =
  ## Count names that two paths share at their end, name of file first.
  let (a, b) = (a.split('/'), b.split('/'))
  while result < min(a.len, b.len) and a[^(result+1)] == b[^(result+1)]: inc result


proc filesDistinct(paths: openArray[string]): seq[string] =
  ## Keep one path of each file, in order given.
  ##   Path on disk tells files apart (`toDisk`).
  ##     So `./a.nim` and `a.nim` are one file, and so is link to it.
  ##   Path that ends most like path on disk stays, and first of those.
  ##     Rules read package, folder and extension from path, and link can stand in others.
  ##     So link that hid its target would hide findings of target too.
  ##     Link above folder of package changes none of these, so it costs path nothing.
  let
    directory = getCurrentDir()
    files = paths.mapIt((it, it.toDisk(directory)))
  var kept: Table[string, string]
  for (path, file) in files:
    if file notin kept or path.toAbsolute(directory).endingShared(file) >
        kept[file].toAbsolute(directory).endingShared(file):
      kept[file] = path
  for (path, file) in files:
    if kept.getOrDefault(file) != path: continue
    result.add path
    kept.del file


proc listed*(directory: string): tuple[files: seq[string], refusal: string] =
  ## Read Nim files git lists under directory, sorted, or why it names none.
  ##   What git writes on stderr never reaches path (`runGit`).
  ##   File index holds and work tree lacks is left out, so no read of it raises.
  ##   Link whose target it lists too is left out (`filesDistinct`), so rename edits target alone.
  let
    (output, _, code) = runGit(directory, ["ls-files", "-z"])
    present = output.split('\0').filterIt(it.len > 0 and fileExists(directory / it))
  result = listing(directory, present.join("\0"), code)
  result.files = result.files.filesDistinct


proc converted*(paths: openArray[string]): HashSet[string] =
  ## Read each path whose checkout wrote CRLF that commit turns back into LF (`isConverted`).
  ##   Ask git once in each directory; path git knows nothing of is read as written.
  var groups: seq[(string, seq[string])]
  for path in paths:
    let directory = path.parentDir
    var at = groups.mapIt(it[0]).find(directory)
    if at < 0:
      groups.add (directory, @[])
      at = groups.high
    groups[at][1].add path
  for (directory, group) in groups:
    let
      names = group.mapIt(it.extractFilename)
      (listing, _, code) = runGit(
        directory,
        @["--literal-pathspecs", "ls-files", "--eol", "-z", "--cached", "--others", "--"] & names,
      )
    if code != 0: continue
    let autocrlf = runGit(directory, ["config", "--get", "core.autocrlf"]).output
    for record in listing.split('\0'):
      let fields = record.split('\t')
      if fields.len < 2: continue
      let k = names.find(fields[1])
      if k >= 0 and record.isConverted(autocrlf): result.incl group[k]


proc project(directory: string): string =
  ## Read nearest directory at or above directory holding nimble file.
  ##   Compile of file there reads configuration of that directory.
  ##   Directory itself is read where none stands above.
  var at = directory
  while true:
    for kind, path in walkDir(at):
      if kind in {pcFile, pcLinkToFile} and path.endsWith(EXTENSIONS[Dialect.Package]) and
          path.extractFilename.len > EXTENSIONS[Dialect.Package].len:
        return at
    let parent = at.parentDir
    if parent.len == 0 or parent == at: return directory
    at = parent


proc fetchBin(
  absolute, nim: string; seen: var Table[string, Pinning]; toolchains: var Toolchains
): tuple[bin, reason: string] =
  ## Fetch toolchain semantic pass of file at absolute path takes.
  ##   Toolchain is one `--nim` names.
  ##   Else it is that of pin of nearest nimble file, as parser's is (`groupByCompiler`).
  ##   Else it is `nim` on `PATH`, named by empty `bin`.
  ##   Reason says why none serves.
  if nim.len > 0: return (nim.parentDir, "")
  let pinning = pinning(absolute.parentDir, seen)
  if pinning.refusal.len > 0:
    return ("", "directory holds several nimble files, so no pin is trusted: " & pinning.refusal)
  if pinning.pin.isNone: return ("", "")
  let served = toolchains.fetchBin(pinning.pin.get)
  if served.isNone: return ("", "no compiler serves pin " & pinning.pin.get)
  (served.get, "")


proc filesListed(project: string, listings: var Listings): seq[(string, string)] =
  ## Read path, relative to project, and text of each Nim file git lists under project, once in
  ##     run (`Listings`).
  if project notin listings.files:
    let (listed, _) = project.listed
    listings.files[project] = listed.mapIt((it.relativePath(project, '/'), readFile(it)))
  listings.files[project]


proc resolveConversions*(
  files: openArray[(string, string)];
  nim, directory: string;
  toolchains: var Toolchains;
  listings: var Listings;
): Table[string, Answer] =
  ## Resolve, through semantic pass, each file of Nim dialect holding type conversion candidate.
  ##   Candidates are those `queryConversion` reads, and each file is keyed by path as named.
  ##   File holding none is asked nothing.
  ##   Pass runs in project of file, nearest directory holding nimble file, with toolchain
  ##       `fetchBin` gives.
  ##   It reads includer among Nim files git lists there, as run lists them (`Listings`).
  ##   Toolchain none serves answers file unresolved, with reason.
  var
    requests: seq[Request]
    keys: seq[string]
    projects: seq[string]  # Project of each file asking, in order of files.
    seen = initTable[string, Pinning]()
  for (path, source) in files:
    if path.dialect.isNone: continue
    let
      absolute = path.toAbsolute(directory)
      project = absolute.parentDir.project
      query = queryConversion(absolute.relativePath(project, '/'), source)
    if query.sites.len == 0: continue
    let (bin, reason) = fetchBin(absolute, nim, seen, toolchains)
    if reason.len > 0:
      result[path] = Answer(path: query.path, reason: reason)
      continue
    requests.add Request(
      query: query,
      root: project,
      directory: project,
      includer: project.filesListed(listings).includer(query.path),
      bin: bin,
    )
    keys.add path
    if project notin projects: projects.add project

  # Resolve each project apart, since path relative to project names one file within it alone.
  for project in projects:
    let asked = toSeq(0 ..< requests.len).filterIt(requests[it].root == project)
    for answer in resolve(asked.mapIt(requests[it])):
      for k in asked:
        if requests[k].query.path == answer.path: result[keys[k]] = answer


proc scopeProject(
  project: string, files: openArray[(string, string)], directory: string, listings: var Listings
): seq[(string, string)] =
  ## Read path, relative to project, and text of each Nim file git lists under project.
  ##   Text of each file named stands in place of its listed text.
  ##   Named file git does not list stands beside them.
  var named = initTable[string, string]()
  for (path, source) in files:
    let absolute = path.toAbsolute(directory)
    if absolute.startsWith(project & "/"): named[absolute.relativePath(project, '/')] = source
  for (file, text) in project.filesListed(listings):
    result.add (file, named.getOrDefault(file, text))
  for file, source in named:
    if file notin result.mapIt(it[0]): result.add (file, source)


proc asked(job: JobAsked): AnswerAsked =
  ## Answer one call marker pass asks before it confirms, so thread of pool runs it.
  ##   Call is run of `nimsuggest` (`ran`), or check of module with hints, as `checkedBackend` does.
  if not job.is_check: return AnswerAsked(written: job.run.ran)
  let hints = job.hints
  AnswerAsked(checked: checkedBackend(hints.text, hints.directory, hints.nim, [], true)[0])


proc indexAlike(runs: var seq[Run], run: Run): int =
  ## Read index of run alike run among runs (`isAlike`), adding it where none is.
  ##   So pool starts each process once.
  for k, other in runs:
    if other.isAlike(run): return k
  runs.add run
  runs.high


func indexSame[T](jobs: var seq[T], job: T): int =
  ## Read index of job equal to job among jobs, adding job where none is, so pool runs each once.
  result = jobs.find(job)
  if result < 0:
    jobs.add job
    result = jobs.high


proc reached(job: JobMarkers): seq[(int, int)] =
  ## Answer each import of `sites` importer needs all same.
  ##   Such import is one importer checks clean with, and not without.
  ##   Answer none where importer checks clean on no backend.
  let (before, defines) =
    checkedBackend(job.prefix & job.text & job.suffix, job.folder, job.nim, [])
  if not before.is_clean: return
  for site in job.sites:
    var only = Uses()
    only.imports[site] = false
    let without = job.text.applied(editsMarkers("", job.text, only, [])[0])  # path names report
    if not checked(job.prefix & without & job.suffix, job.folder, job.nim, defines).is_clean:
      result.add site


proc proved(job: JobPure): Pures =
  ## Prove one file as `provenPure` does, under no define, so thread of pool runs it.
  provenPure(
    job.source, job.sites, job.directory, job.nim, [newSeq[string]()], job.prefix, job.suffix
  )


proc resolveMarkers*(
  files: openArray[(string, string)];
  nim, directory: string;
  toolchains: var Toolchains;
  listings: var Listings;
): Table[string, Uses] =
  ## Resolve, through semantic pass, uses of private symbols and `{.all.}` imports.
  ##   Those are of modules files name, keyed by path as named.
  ##   Pass reads every Nim file git lists in project of file, as run lists them (`Listings`).
  ##     Project of file is nearest directory holding nimble file.
  ##   It asks each module some file there opens with `{.all.}`, in entry of that file.
  ##     It asks with toolchain `fetchBin` gives, as project alone compiles it.
  ##     It does so since command line names no define (`symbols.nim`).
  ##   Each module opened checks with hints.
  ##     So symbol compiler hints none of is used by module, as Q2 reads it.
  ##   Each `{.all.}` pass finds reaching nothing must check clean without it too.
  ##     Else it reaches what pass cannot read, as symbol template declares.
  ##     File checking clean on no backend confirms nothing.
  ##   `koch fix` reads uses through it too (`fixes.nim` of `curator/overseer`), so both read alike.
  ##   Pool takes each call whose inputs stand ready, across projects (`pools.nim`).
  ##     Runs of `nimsuggest` of each importer and checks of each module with hints run at once.
  ##       They do so since neither reads other.
  ##     Then confirmation of each importer runs, whose own checks run in turn.
  ##     Call two projects ask alike runs once, and each reads its answer (`isAlike`).
  ##       Check is alike by its text, folder and compiler.
  ##       Run of `nimsuggest` is alike by its toolchain, entry and commands, in one folder.
  ##         It is alike in two folders too where no configuration file stands at or above entry.
  ##     Answers keep order of loop.
  ##     Importer whose every import reaches symbol checks nothing, since its check would
  ##         confirm nothing.
  ##   Cost: confirmation waits on every run and check of every project, while its own may end
  ##       earlier.
  ##     Pass confirms few imports, and on PGA library at `7ef9f4db` none.
  var
    seen = initTable[string, Pinning]()
    gathered = initTable[string, Table[string, Uses]]()  # Uses of each file, by project.
    modules: seq[(string, string, string)]  # Path, absolute path and project of each module.
    asking: seq[Asking]  # Each project whose importers ask calls, in order of files.
    runs: seq[Run]  # Each run of `nimsuggest` of pass, once.
    checks: seq[JobHints]  # Each check of module with hints of pass, once.
    confirms: seq[JobMarkers]  # Each confirmation of pass, once.

  # Read each project, and each call its importers and modules ask, before any call.
  for (path, _) in files:
    if path.dialect != some(Dialect.Module): continue
    let
      absolute = path.toAbsolute(directory)
      project = absolute.parentDir.project
    modules.add (path, absolute, project)
    if project in gathered or asking.anyIt(it.project == project): continue
    let
      scope = project.scopeProject(files, directory, listings)
      opened = scope.modulesOpened
      (bin, reason) = fetchBin(absolute, nim, seen, toolchains)
    if opened.len == 0 or reason.len > 0:
      var uses = initTable[string, Uses]()
      for (importer, module) in opened:
        uses[importer] = Uses(reason: reason)
        uses[module] = Uses(reason: reason)
      gathered[project] = uses
      continue
    var one = Asking(
      project: project,
      scope: scope,
      compiler: if bin.len == 0: NIM else: bin / NIM,
      importers: opened.mapIt(it[0]).deduplicate,
      modules: opened.mapIt(it[1]).deduplicate,
    )
    let texts = scope.toTable
    for importer in one.importers:
      let requests = opened.filterIt(it[0] == importer).mapIt(Request(
        query: queryUses(it[1], texts[it[1]]),
        root: project,
        directory: project,
        includer: scope.includer(importer),
        bin: bin,
      ))
      for run in requests.toRuns: one.runs.add (importer, run, runs.indexAlike(run))
    for module in one.modules:
      one.checks.add checks.indexSame(JobHints(
        text: texts[module], directory: (project / module).parentDir, nim: one.compiler
      ))
    asking.add one

  # Run every run and check of every project at once, then read uses of each project.
  #   Read them from its answers.
  #   Read hints compiler gives of each module too, as compiler confirms which symbol module never
  #       uses.
  let answers = (
    runs.mapIt(JobAsked(is_check: false, run: it)) &
    checks.mapIt(JobAsked(is_check: true, hints: it))
  ).mapParallel(asked)
  for one in asking.mitems:
    var found: seq[(string, Answer)]
    for (importer, run, k) in one.runs:
      for answer in run.answered(answers[k].written): found.add (importer, answer)
    var unused = initTable[string, seq[(int, string)]]()
    for k, module in one.modules:
      let hints = answers[runs.len + one.checks[k]].checked
      if hints.is_clean: unused[module] = hints.unused
    one.uses = usesPackage(one.scope, found, one.project, unused)

    # Confirm each `{.all.}` reaching nothing: file checks clean without it, where with it.
    let texts = one.scope.toTable
    for importer in one.importers:
      if importer notin one.uses: continue
      let sites =
        one.uses[importer].imports.keys.toSeq.filterIt(not one.uses[importer].imports[it])
      if sites.len == 0: continue  # check would confirm nothing, so none runs
      let (prefix, suffix) = one.scope.enclosing(importer)
      one.confirms.add (importer, confirms.indexSame(JobMarkers(
        text: texts[importer],
        prefix: prefix,
        suffix: suffix,
        folder: (one.project / importer).parentDir,
        nim: one.compiler,
        sites: sites,
      )))
  let confirmed = confirms.mapParallel(reached)
  for one in asking:
    var uses = one.uses
    for (importer, k) in one.confirms:
      for site in confirmed[k]: uses[importer].imports[site] = true
    gathered[one.project] = uses
  for (path, absolute, project) in modules:
    result[path] = gathered[project].getOrDefault(absolute.relativePath(project, '/'))


proc resolvePures*(
  files: openArray[(string, string)];
  nim, directory: string;
  toolchains: var Toolchains;
  listings: var Listings;
): Table[string, Pures] =
  ## Prove, through compiler, each `proc` of modules files name that checks as `func`.
  ##   Prove each `func` whose parameter type points too, which stays `proc` (`isPointingAsked`).
  ##   Answers are keyed by path as named.
  ##   Candidates read across every Nim file git lists in project of file, as run lists them
  ##       (`Listings`).
  ##     Project of file is nearest directory holding nimble file.
  ##   Each proves in its own directory, with toolchain `fetchBin` gives.
  ##     So it compiles as project alone compiles it.
  ##     It does so since command line names no define (`symbols.nim`).
  ##   Included file proves inside text of file including it.
  ##   `koch fix` proves through it too (`fixes.nim` of `curator/overseer`), so both prove alike.
  ##   Each file proves on thread of pool (`pools.nim`).
  ##     Table takes answers in order of files, as loop proving one after another would give them.
  var
    seen = initTable[string, Pinning]()
    found = initTable[string, (seq[(string, string)], Table[string, seq[(int, int)]])]()
    jobs: seq[JobPure]
    placed: seq[(string, Pures, int)]
      # Path of each answer in order of files, with answer known before compiler, else index of
      #     its job.
  for (path, source) in files:
    if path.dialect != some(Dialect.Module): continue
    let
      absolute = path.toAbsolute(directory)
      project = absolute.parentDir.project
    if project notin found:
      let scope = project.scopeProject(files, directory, listings)
      found[project] = (scope, candidatesPure(scope))
    let
      (scope, candidates) = found[project]
      relative = absolute.relativePath(project, '/')
      sites = candidates.getOrDefault(relative)
    if sites.len == 0 and not source.isPointingAsked: continue
    let (bin, reason) = fetchBin(absolute, nim, seen, toolchains)
    if reason.len > 0:
      placed.add (path, Pures(reason: reason), -1)
      continue
    let (prefix, suffix) = scope.enclosing(relative)
    placed.add (path, Pures(), jobs.len)
    jobs.add JobPure(
      source: source,
      sites: sites,
      directory: absolute.parentDir,
      nim: if bin.len == 0: NIM else: bin / NIM,
      prefix: prefix,
      suffix: suffix,
    )
  let proven = jobs.mapParallel(proved)
  for (path, pures, k) in placed: result[path] = if k < 0: pures else: proven[k]


proc planRenames*(
  files: openArray[(string, string)];
  locked: openArray[string];
  nim, directory: string;
  toolchains: var Toolchains;
  listings: var Listings;
  nimbles = initTable[string, string]();
  rules = RULES_LIBRARY;
): seq[Plan] =
  ## Plan each rename rules of names ask in files of Nim dialect.
  ##   Those rules are case of name's kind (V.1, V.11), coined abbreviation (V.6) and name cut
  ##       (V.2).
  ##   Rules read as `names.nim` and `cuts.nim` read them, with jargon alone exempt.
  ##     Jargon alone is exempt since knoller reads no glossary.
  ##   One rename settles each rule declaration breaks.
  ##   Name cut reads names of package of each file, by nimble file as `nimbles` holds it.
  ##   Rename reads every Nim file git lists in project of declaring file, as run lists them
  ##       (`Listings`).
  ##     Project of declaring file is nearest directory holding nimble file.
  ##     Local binding reads its own file alone.
  ##   Rename is refused where it would write file not named (D2 of #558).
  ##     Path on disk decides (`toDisk`), so rename writes through link where run names its target.
  ##   Plan's paths are paths as named.
  ##   Rename refused before semantic pass, as `renamesCase` refuses it, is plan with reason and
  ##       its clash.
  ##   So is rename text refuses where pass would refuse it for that reason (`planText`).
  ##     Text refuses it before reason toolchain gives.
  ##   Pool runs what every other rename asks at once (`pools.nim`), each run alike once
  ##       (`isAlike`).
  ##   Each rename reads answers of its own queries; plans keep order of loop.
  ##   Rule `rules` leaves out asks no rename, so case rename joins no cut where cut is left out.
  var
    seen = initTable[string, Pinning]()
    plannings: seq[Planning]  # Each rename, in order of files and of renames of each.
    runs: seq[Run]  # Each run of `nimsuggest` of pass, once.
  let
    named = files.mapIt(it[0].toDisk(directory))
    packages = files.namesByPackage(nimbles, initTable[string, seq[string]]())
  for (path, source) in files:
    if path.dialect.isNone or path in locked: continue
    let
      absolute = path.toAbsolute(directory)
      project = absolute.parentDir.project
      relative = absolute.relativePath(project, '/')
      names = packages.getOrDefault(nimbles.getOrDefault(path))
      cut =
        if Rule.CutName in rules: renamesCut(source, names.axes, names.words, JARGON) else: @[]
      recased = renamesCase(source, JARGON).filterIt(it.rule in rules).composed(cut)
    var renames: seq[Rename]
    for r in recased:
      let rename = Rename(
        path: relative,
        line: r.line,
        column: r.column,
        name: r.name,
        renamed: r.renamed,
        rule: r.rule,
        is_local: r.is_local,
      )
      if r.refusal.len > 0:
        var early = rename
        early.path = path  # refused before pass: path as command line names it, as below
        plannings.add Planning(plan: Plan(rename: early, refusal: r.refusal, is_clash: r.is_clash))
      else: renames.add rename
    let abbreviations =
      if Rule.Abbreviation in rules: renamesAbbreviation(source, JARGON) else: @[]
    for (line, column, name, full) in abbreviations:
      if recased.anyIt(it.line == line and it.column == column): continue
      renames.add Rename(
        path: relative,
        line: line,
        column: column,
        name: name,
        renamed: full,
        rule: Rule.Abbreviation,
      )
    if renames.len == 0: continue

    # Read scope, and what semantic pass is asked of every site of it, before any call.
    let (bin, reason) = fetchBin(absolute, nim, seen, toolchains)
    var scope = if relative in project.filesListed(listings).mapIt(it[0]): @[]
                else: @[(relative, source)]
    for (file, text) in project.filesListed(listings):
      scope.add (file, if file == relative: source else: text)
    for rename in renames:
      let
        reach = if rename.is_local: scope.filterIt(it[0] == relative) else: scope
        text = rename.planText(scope)  # template of any file may take local as argument
      var planning = Planning(plan: Plan(rename: rename), path: path, project: project)
      if text.refusal.len > 0: planning.plan = text  # refused by text, so no compiler is asked
      elif reason.len > 0: planning.plan.refusal = reason
      else:
        let requests = rename.queries(reach).mapIt(Request(
          query: it,
          root: project,
          directory: project,
          includer: reach.includer(it.path),
          bin: bin,
        ))
        planning.reach = reach
        planning.is_asked = true
        for run in requests.toRuns: planning.runs.add (run, runs.indexAlike(run))
      plannings.add planning

  # Run what every rename asks at once, then plan each rename whole from its answers.
  let written = runs.mapParallel(ran)
  for planning in plannings:
    var plan = planning.plan
    if planning.is_asked:
      let project = planning.project
      var
        answers = initTable[string, Answer]()
        fenced = initTable[string, seq[int]]()
      for (run, k) in planning.runs:
        for answer in run.answered(written[k]): answers[answer.path] = answer
      for (file, text) in planning.reach: fenced[file] = text.fence.lines
      plan = planRename(plan.rename, planning.reach, answers, fenced)
      let outside = plan.edits.keys.toSeq.filterIt(it.toDisk(project) notin named)
      if plan.refusal.len == 0 and outside.len > 0:
        plan.refusal = "it would write `" & outside[0] & "`, which this run leaves alone"
        plan.edits.clear
        plan.lines.setLen(0)
    if planning.path.len > 0:
      # Name each path as command line names it.
      let project = planning.project
      plan.rename.path = planning.path
      var edits = initTable[string, seq[Edit]]()
      for file, list in plan.edits: edits[files[named.find(file.toDisk(project))][0]] = list
      plan.edits = edits
      plan.lines = plan.lines.mapIt((files[named.find(it[0].toDisk(project))][0], it[1]))
    result.add plan


proc locked(paths: openArray[string]): seq[string] =
  ## Read each nimble file of paths whose copy `atlas.lock` beside it holds, as paths name it.
  ##   Lock beside link and lock beside its target each count, since fix writes target.
  let directory = getCurrentDir()
  for path in paths:
    if path.dialect != some(Dialect.Package): continue
    for file in [path, path.toDisk(directory)].deduplicate:
      let lock = file.parentDir / FILE_LOCK
      if not fileExists(lock): continue
      if file.extractFilename notin nimblesLocked([(FILE_LOCK, readFile(lock))]): continue
      result.add path
      break


func pathConfigured(line: string): string =
  ## Read directory line of `nim.cfg` adds to search path; empty where line adds none.
  ##   Line reads `--path:"x"`, `-p:x` or `path = "x"`.
  let text = line.strip
  for opening in ["--path", "-p", "path"]:
    if not text.startsWith(opening): continue
    let rest = text[opening.len .. ^1].strip
    if rest.len == 0 or rest[0] notin {':', '='}: continue
    return rest[1 .. ^1].strip.strip(chars = {'"'})


proc modulesLibrary*(nimbles: Table[string, string]): Table[string, seq[string]] =
  ## Read source of each module of library each package builds on, by nimble file.
  ##   Library stands under each directory `nim.cfg` beside its nimble file adds to search path.
  ##   Nimble file is named as `nimbles` holds it.
  ##   Path holding variable, or naming no directory, reads none, as library not restored does.
  ##   `koch fix` reads library through it too (`fixes.nim` of `curator/overseer`).
  for nimble in toSeq(nimbles.values).deduplicate:
    let
      root = nimble.parentDir
      configuration = root / FILE_CONFIGURATION
    if not fileExists(configuration): continue
    var sources: seq[string]
    for line in readFile(configuration).splitLines:
      let held = line.pathConfigured
      if held.len == 0 or '$' in held: continue
      let library = if held.isAbsolute: held else: root / held
      if not dirExists(library): continue
      for path in walkDirRec(library):
        if path.endsWith(EXTENSIONS[Dialect.Module]): sources.add readFile(path)
    if sources.len > 0: result[nimble] = sources


func got(paths: openArray[string]): string =
  ## Render what refusal of paths got: first path, and count of others.
  ##   So refusal stays one line that prints whole, however many paths run names.
  let others = if paths.len > 1: " and " & $(paths.len - 1) & " more" else: ""
  "; got `" & paths[0] & "`" & others & "."


proc filesNamed(paths: openArray[string]): tuple[files: seq[string], refusal: string] =
  ## Read each file paths of command line name, once, or why run refuses them.
  ##   Command line names one path or more (`parseOptions`).
  ##   Directory gives Nim files git lists under it (`listed`).
  ##   File that two paths name is read once (`filesDistinct`).
  ##     Read twice, it would take two plans of each rename, which write one edit twice.
  ##   File of no Nim dialect is passed over, before link to it could be.
  ##   Run that reads no file is refused, since `0 findings.` would read as clean run.
  ##     So run is refused that names no Nim file, or locked nimble files alone (`locked`).
  var named: seq[string]
  for path in paths:
    if dirExists(path):
      let (listed, refusal) = path.listed
      if refusal.len > 0: return (@[], refusal)
      named.add listed
    elif fileExists(path): named.add path
    else: return (@[], "Path names no file or directory" & [path].got)
  let files = named.filterIt(it.dialect.isSome).filesDistinct
  if files.len == 0: return (@[], "No path names Nim file" & named.got)
  if files.locked.len == files.len:
    return (@[], "Lock holds each file that paths name, so run reads none" & files.got)
  (files, "")


type  #  Define stages of one run, and watcher that takes none of them.
  Stage* {.pure.} = enum  ## Define stages of one run, in order `main` runs them.
    Read,  ## Read files from disk, and turn CRLF that commit drops back into LF.
    Conversions,  ## Ask semantic pass of each candidate `x.T`.
    Pins,  ## Find nimble file and compiler of each file, and package its library is of.
    Markers,  ## Ask semantic pass who uses each private symbol.
    Pures,  ## Ask compiler which `proc` is `func`.
    Renames,  ## Plan rename of each name that breaks case or abbreviates.
    Fixers,  ## Fix and check each file, on one thread for each core.
    Write,  ## Write files that changed, and print each line.
  Unwatched* = object  ## Define watcher of ordinary run, which takes nothing and costs nothing.

template stage*(watcher: Unwatched, name: Stage, body: untyped): untyped = body
  ## Run body as it stands, and give its value where it has one.


proc main*[W](watcher: var W): int =
  ## Fix files command line names; print outcome; return exit code.
  ##   Each stage runs through `stage` of watcher, so `tools/tally.nim` can time and count it.
  ##     So this module imports no profiler, and koch and overseer compile it with no package.
  mixin stage
  let options = parseOptions(commandLineParams())
  if options.isNone:
    for refusal in refusals(commandLineParams()): stderr.write refusal & "\n"
    for id in idsUnknown(commandLineParams()):
      stderr.write "Rule id names no rule of knoller; got `" & id & "`.\n"
    for id in idsNamedAndSkipped(commandLineParams()):
      stderr.write "Run both names and skips rule; got `" & id & "`.\n"
    stderr.write USAGE
    return 2
  if options.get.is_help:
    stdout.write USAGE
    return 0
  let (paths, refusal) = options.get.paths.filesNamed
  if refusal.len > 0:
    stderr.write refusal & "\n"
    stderr.write USAGE
    return 2

  # Resolve conversion candidates, uses of private symbols and pure routines.
  # Read nimble file nearest each file, and plan renames.
  # Group files by compiler proving their groups, then fix them, each batch asking its own.
  # Library each package builds on gives aliases of its landmarks.
  # Pass of rule run skips never runs, so it asks no compiler.
  var
    toolchains = initToolchains()
    listings = Listings()
  let
    rules = options.get.rules
    nim = options.get.nim
    is_terminal = stdout.isatty
    form = formOutput(is_terminal, options.get.form)
    is_colored = form == Form.Terminal and
      isColored(is_terminal, getEnv("NO_COLOR"), getEnv("TERM"))
    directory = getCurrentDir()
    (converted, given) = watcher.stage(Stage.Read):
      (paths.converted, paths.mapIt((it, readFile(it))).toTable)
    files = watcher.stage(Stage.Read): paths.mapIt((it, given[it].judged(it in converted)))
    answers =
      if Rule.Conversion notin rules: initTable[string, Answer]()
      else:
        watcher.stage(Stage.Conversions):
          files.resolveConversions(nim, directory, toolchains, listings)
    nimbles = watcher.stage(Stage.Pins): paths.nimblesNearest(directory)
    uses =
      if Rule.UsedMarker notin rules: initTable[string, Uses]()
      else:
        watcher.stage(Stage.Markers): files.resolveMarkers(nim, directory, toolchains, listings)
    pures =
      if Rule.PureFunc notin rules: initTable[string, Pures]()
      else:
        watcher.stage(Stage.Pures): files.resolvePures(nim, directory, toolchains, listings)
    plans = watcher.stage(Stage.Renames):
      files.planRenames(paths.locked, nim, directory, toolchains, listings, nimbles, rules)
    (batches, modules) = watcher.stage(Stage.Pins):
      (paths.groupByCompiler(nim, directory, proversPin(toolchains)), nimbles.modulesLibrary)
    outcome = watcher.stage(Stage.Fixers):
      outcomeProven(
        files,
        paths.locked,
        options.get.is_dry_run,
        directory,
        batches,
        answers,
        plans,
        nimbles,
        uses,
        pures,
        modules,
        form,
        is_colored,
        rules,
      )
  var refused = ""  # Why system refuses file, once files are written.
  watcher.stage(Stage.Write):
    refused = writeFiles(
      outcome.written.mapIt((it[0], it[1].restored(given[it[0]], it[0] in converted)))
    )
    if refused.len == 0:
      for line in outcome.lines: echo line
  if refused.len > 0:
    stderr.write refused & "\n"
    return 2
  outcome.code


proc main*(): int =
  ## Run command line with no watcher, as `knoller` does.
  var unwatched = Unwatched()
  main(unwatched)
