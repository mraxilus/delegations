## Name each rule knoller fixes or reports, so report carries its rule rather than wording.
##   Name is enum's string, as reports name rule (`expression spacing`).
##   Id is its slug, stable for tool reading output.
##     Slug is letters and digits in lowercase, each other run one `-` (`expression-spacing`).
##   Article citing each rule is caller's: `curator/overseer` holds `CITATIONS`, indexed by `Rule`.
##     So rule without citation fails to compile there.
##   Rule with no fixer names check alone:
##     - `LineEnding`, `Tab`, `LineWidth`, `NotOverBinary` and `VerbDoc`;
##     - `Fence`, for fence fix cannot read;
##     - `FenceHeld`, for lines fence keeps as written, which run reports as note.
##   List holds rules of style source can break, alone.
##   Fixers that do not settle are fault of tool.
##     So their fix carries message of its own (`Fix.unsettled`), and no article cites that message.
##   Each rule takes one class, which decides runs taking it (`LUT_CLASS_BY_RULE`, #1017):
##     - fast rule runs in every run;
##     - expensive one runs under `--full` or where run names it;
##     - experimental one runs where run names it alone.
##   Case over every rule builds table.
##     So rule added without class fails to compile, and author of new rule chooses class.
##   Class reads time of pass of rule on PGA library (`PROVENANCE.md`, Classes of rules):
##     Fast rules are largest set whose run stays under 1 s there.
##     Each expensive rule's pass takes seconds alone.
##   Library caller takes every rule but experimental one (`RULES_LIBRARY`, ruling 7258512260 of
##       #1130).
##     So `koch fix` keeps each fast and expensive rule.
##     Static pass of `curator/overseer` runs no `checkFormatting` yet, which waits for step 4 of
##         #443.
##     So experimental rule gates no push.
##   Command line alone chooses (`rulesTaken`).
##     It runs experimental rule only where `--rules` names it.

{.experimental: "strictFuncs".}

import std/[options, strutils]


type Rule* {.pure.} = enum  ## Define one rule knoller fixes or reports, in order chain runs.
  Conversion = "type conversion"
    ## Ask that type conversion is prefix call; semantic pass settles it before chain runs.
  UsedMarker = "marker used"
    ## Ask that private symbol sibling reaches carries `{.used.}` and comment naming sibling.
    ##   Ask that `{.all.}` reaches private symbol too.
    ##   Semantic pass settles both before chain runs.
  PureFunc = "func pure"
    ## Ask that routine with no effect beyond its parameters is `func`; compiler settles it before
    ##     chain runs.
  WhitespaceTrailing = "trailing whitespace"  ## Find line ending in space, tab or CR.
  FileEnding = "file ending"  ## Ask that file ends in exactly one newline, so empty file breaks it.
  LineEnding = "line ending"  ## Ask that line holds no CR, so each line ends in LF alone.
  TabInString = "tab in string"  ## Ask that tab inside one-line plain string is written `\t`.
  Tab = "tab"  ## Ask that line holds no tab.
  LineWidth = "line width"  ## Ask that line fits in `LINE_MAX` characters, where break can fix it.
  CommentTrailing = "trailing comment"  ## Ask for two spaces before trailing comment's marker.
  SpacingBanner = "banner spacing"  ## Ask that blank lines beside banner follow its tier.
  BlockEntry = "entry block"  ## Ask that entry block holds no binding; body moves into `proc main`.
  Abbreviation = "abbreviation"  ## Ask that name coins no abbreviation; its full word stands.
  VerbAction = "action verb"  ## Ask that action is imperative verb, and property is bare noun.
  NameBoolean = "boolean name"
    ## Ask that boolean opens `is_` or its siblings; predicate opens `is`.
  TableLookup = "lookup table"  ## Ask that lookup table reads `lut_<value>_by_<key>`.
  CaseName = "name case"  ## Ask that case of name follows its kind.
  CaseMember = "member case"  ## Ask that member of enum is `PascalCase`, as its type is.
  LetterPlaceholder = "placeholder letter"
    ## Ask that placeholder of generic is one capital letter.
  Notation = "notation"  ## Ask that notation of source holds over case only for immutable global.
  WordGlobal = "global word"  ## Ask that global shares no word with type.
  HeadRepresentation = "representation head"
    ## Ask that name holding value in another representation leads with that value.
  CutName = "name cut"  ## Ask that name opens with its head where words decide order of cut.
  SuffixRoutine = "routine suffix"
    ## Ask that routine closes with `Of` only where its name spells generic type.
  SuffixGeneric = "generic suffix"
    ## Ask that type closes with `Of` only where alias of its instance takes its bare name.
  NameCollection = "collection name"  ## Ask that collection type takes plural of its member.
  AliasLandmark = "landmark alias"  ## Ask that landmark index stands as alias its type declares.
  ArticleInComment = "article in comment"  ## Ask that comment drops its articles.
  FormComment = "comment form"
    ## Ask that claim of comment opens with capital and closes with period; each name stands in
    ##     backticks.
  OutlineDoc = "doc outline"
    ## Ask that nuance stands two spaces past where parent's text starts, and continuation four.
  SummaryDoc = "doc summary"  ## Ask that doc holds one summary line, whose sentence ends in period.
  VerbDoc = "doc verb"
    ## Ask that doc opens with verb stating purpose of its declaration, and doc of type with
    ##     `Define`.
  LinesSentence = "sentence lines"
    ## Ask that sentence of comment takes at most two lines, line of code string alone aside.
  AlignmentTable = "table alignment"
    ## Ask that plain row of table in comment fills its columns, where plain row holds ASCII alone.
  ValueMessage = "message value"  ## Ask that message echoes its value in backticks.
  BracesInterpolation = "interpolation braces"
    ## Ask that interpolated string takes each value in braces, and joins none to it by `&`.
  EchoMessage = "message echo"
    ## Ask that message echoes each value in backticks, before `got` and with none, and states
    ##     claim first.
  AndWithOr = "and with or"  ## Ask that condition mixing `and` with `or` parenthesises each `and`.
  NotOverBinary = "not over binary"  ## Ask that `not` over binary expression takes parentheses.
  ParenthesesNeedless = "needless parentheses"  ## Remove parentheses parser groups anyway.
  SubjectTarget = "to<Target> subject first"  ## Ask that `to<Target>` call takes its subject first.
  PrefixConversion = "conversion prefix"
    ## Ask that conversion of compound argument is prefix call, and constructor takes one call form.
  CallGeneration = "generation call"
    ## Ask that call of `define…` or `emit…` routine is prefix call.
  CommandDotted = "dotted command"
    ## Ask that dotted call statement of one call argument drops `(`.
  ReturnResult = "return result"  ## Ask that routine never ends on `return result`.
  ImportBracket = "bracket import"  ## Ask that bracket import is alphabetised.
  RankImport = "import rank"  ## Rank imports: standard library, then packages, then local modules.
  BracketsImport = "import brackets"
    ## Ask that adjacent imports of one directory share one bracket.
  BracketModule = "module bracket"  ## Ask that bracket of one module drops its bracket.
  BindingsSingle = "single bindings"  ## Ask that consecutive single bindings share one keyword.
  StrictFuncs = "strictFuncs"  ## Ask that module carries `strictFuncs` before its imports.
  ImportProfiler = "profiler import"  ## Ask that entry module imports profiler on two lines.
  KeysStub = "stub keys"  ## Ask that test stub leaves out `-r`, `batchable` and `joinable`.
  ConsumerUsed = "used consumer"  ## Ask that `{.used.}` carries comment naming its consumer.
  PushForeign = "push foreign"
    ## Ask that `{.push.}` stands only over foreign bindings `{.pop.}` closes.
  FamilyCompileTime = "compile-time family"
    ## Ask that routine compile time alone runs carries `compileTime`, as its family does, and no
    ##     runtime pragma.
  StaticWhen = "when static"  ## Ask that branch on what build fixes is `when`, never `if`.
  SeedRandom = "random seed"  ## Ask that suite importing `std/random` seeds it.
  HeaderStub = "stub header"  ## Ask that test stub carries testament header.
  OutputDebug = "debug output"
    ## Ask that test leaves no unlabelled `echo`; other debug output warns.
  ReasonSkip = "skip reason"  ## Ask that skip gives reason, gap skips, and no test leaves run.
  WaitFixed = "fixed wait"
    ## Ask that drive code waits on condition or clock, never span of real time.
  ListUnordered = "unordered list"  ## Ask that list language leaves unordered is alphabetised.
  BlockConfiguration = "configuration block"
    ## Ask that adjacent blocks of one configuration share one, and default configuration comes
    ##     first.
  LinesBlankTest = "test blank lines"  ## Ask that blank lines beside suite and test follow tier.
  LinesBlankHelper = "helper blank lines"  ## Ask that nested helper takes one blank line each side.
  LinesBlankDefinition = "definition blank lines"
    ## Ask that blank lines before definition follow its kind.
  PositionDoc = "doc position"  ## Ask that doc stands where shape of declaration puts it.
  DefaultLiteral = "literal default"  ## Ask that parameter with literal default states no type.
  SpacingExpression = "expression spacing"
    ## Ask that space stands only where expression rule puts it.
  SeparatorsParameter = "parameter separators"
    ## Ask for commas between parameters, `;` between groups.
  SeparatorsTuple = "tuple separators"  ## Ask that tuple type takes commas between fields.
  WrappingSignature = "signature wrapping"
    ## Ask that signature wraps parameters only where it must.
  WrappingCall = "call wrapping"  ## Ask that call takes one argument to line only where it must.
  WrappingOperator = "operator wrapping"
    ## Ask that line fitting nowhere breaks after binary operator.
  IndentContinuation = "continuation indent"
    ## Ask that line after operator takes four spaces more.
  DocMissing = "missing doc"
    ## Ask that declaration takes doc, which reads `## TODO: Document.` while it waits for text.
  CommentAbove = "comment above"
    ## Ask that trailing comment that does not fit takes own line above.
  CommentStage = "stage comment"
    ## Ask that paragraph that blank line opens takes comment naming its stage's purpose.
  Fence = "fence"  ## Ask that fence closes inside bracket, string or comment it opens in.
  FenceHeld = "fence held"  ## Note that fence keeps its lines as written; run warns of each fence.

type Class* {.pure.} = enum  ## Define what rule costs run, which decides runs taking it.
  Fast = "fast"  ## Mark rule every run takes, unless it skips it.
  Expensive = "expensive"  ## Mark rule run takes under `--full`, or where it names it.
  Experimental = "experimental"  ## Mark rule run takes where it names it alone.

const  #  Classify each rule, and hold set of every rule.
  #  Classify each rule.
  #    Markers, pure routines and cut renames each ask compiler for seconds on PGA library.
  #    Whole run of every other rule takes under 1 s there.
  LUT_CLASS_BY_RULE* = block:
    var lut: array[Rule, Class]
    for rule in Rule:
      lut[rule] =
        case rule
        of Rule.UsedMarker, Rule.PureFunc, Rule.CutName: Class.Expensive
        of Rule.Conversion, Rule.WhitespaceTrailing, Rule.FileEnding, Rule.LineEnding,
            Rule.TabInString, Rule.Tab, Rule.LineWidth, Rule.CommentTrailing, Rule.SpacingBanner,
            Rule.BlockEntry, Rule.Abbreviation, Rule.VerbAction, Rule.NameBoolean,
            Rule.TableLookup, Rule.CaseName, Rule.CaseMember, Rule.LetterPlaceholder,
            Rule.Notation, Rule.WordGlobal, Rule.HeadRepresentation, Rule.SuffixRoutine,
            Rule.SuffixGeneric, Rule.NameCollection, Rule.AliasLandmark, Rule.ArticleInComment,
            Rule.FormComment, Rule.OutlineDoc, Rule.SummaryDoc, Rule.VerbDoc, Rule.LinesSentence,
            Rule.AlignmentTable, Rule.ValueMessage, Rule.BracesInterpolation, Rule.EchoMessage,
            Rule.AndWithOr, Rule.NotOverBinary, Rule.ParenthesesNeedless, Rule.SubjectTarget,
            Rule.PrefixConversion, Rule.CallGeneration, Rule.CommandDotted, Rule.ReturnResult,
            Rule.ImportBracket, Rule.RankImport, Rule.BracketsImport, Rule.BracketModule,
            Rule.BindingsSingle, Rule.StrictFuncs, Rule.ImportProfiler, Rule.KeysStub,
            Rule.ConsumerUsed, Rule.PushForeign, Rule.FamilyCompileTime, Rule.StaticWhen,
            Rule.SeedRandom, Rule.HeaderStub, Rule.OutputDebug, Rule.ReasonSkip, Rule.WaitFixed,
            Rule.ListUnordered, Rule.BlockConfiguration, Rule.LinesBlankTest, Rule.LinesBlankHelper,
            Rule.LinesBlankDefinition, Rule.PositionDoc, Rule.DefaultLiteral,
            Rule.SpacingExpression, Rule.SeparatorsParameter, Rule.SeparatorsTuple,
            Rule.WrappingSignature, Rule.WrappingCall, Rule.WrappingOperator,
            Rule.IndentContinuation, Rule.DocMissing, Rule.CommentAbove, Rule.CommentStage,
            Rule.Fence, Rule.FenceHeld: Class.Fast
    lut
  RULES_EVERY*: set[Rule] = {Rule.low..Rule.high}  ## List every rule, experimental too.


func slug*(name: string): string =
  ## Read slug of name.
  ##   Slug is name in lowercase, each run of other characters one `-`, none at either end.
  ##   Caller naming checks of its own, as koch, reads its ids so.
  for c in name.toLowerAscii:
    if c in {'a' .. 'z', '0' .. '9'}: result.add c
    elif result.len > 0 and result[^1] != '-': result.add '-'
  result.removeSuffix('-')


func id*(rule: Rule): string =
  ## Read stable id of rule: slug of its name.
  slug($rule)


func parseRule*(id: string): Option[Rule] =
  ## Read rule id names, as output prints it; `none` where it names no rule.
  for rule in Rule:
    if rule.id == id: return some(rule)
  none(Rule)


func rulesLibrary*(classes = LUT_CLASS_BY_RULE): set[Rule] =
  ## Read rules each library caller takes: every rule but experimental one, as `--full` takes.
  for rule in Rule:
    if classes[rule] != Class.Experimental: result.incl rule


const RULES_LIBRARY* = rulesLibrary()
  ## List rules each library caller takes by default: static pass, each hook, `koch check`,
  ##     `koch fix`.


func rulesTaken*(
  named, skipped: openArray[Rule]; is_full: bool; classes = LUT_CLASS_BY_RULE
): set[Rule] =
  ## Read rules run takes.
  ##   It takes each rule named, beside every rule but experimental under `is_full`.
  ##   It takes fast rules alone where it names none and is not full.
  ##   It never takes rule skipped.
  for rule in Rule:
    let
      class = classes[rule]
      is_default = named.len == 0 and not is_full and class == Class.Fast
    if rule in named or is_default or (is_full and class != Class.Experimental): result.incl rule
  for rule in skipped: result.excl rule
