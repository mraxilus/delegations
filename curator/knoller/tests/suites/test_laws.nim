## Hold each fixer to one law: text it writes reads as same tree as text it was given.
##   Suite of each rule compares fixed text with text written by hand, which shows no tree.
##     So fault nobody thought of passes there, and corpus here is text nobody chose.
##   Law runs each step of chain alone (`steps` of `chain.nim`), over module as given.
##     So step added to chain is under law with no line here, where some module calls for it.
##     Step that writes in no module is counted (`STEPS_SILENT`), so new one never hides.
##     Step that can widen line runs twice, free and held, as chain runs it.
##   Tree holds no comment, so fixer that loses comment passes here.
##     So does fixer that moves doc to another declaration.
##   Rule of `RULES_MOVING` moves tree on purpose, as one ordering imports does.
##     Its text holds weaker law: parser reads it.
##   Tree reads `a.f(b)` as `f(a, b)`, and group of one item as item (`spell`).
##     So rule choosing between such forms holds full law.
##   Corpus is `lib/pure` and `lib/std` beside compiler that builds suite, and `BREAKING`.
##     Parser is that compiler's own, so corpus and its grammar are of one release.
##     `BREAKING` is written by hand, for steps no module of library calls for.
##     Corpus does not cover module past `BYTES_MAX`, or fence, or type of value.
##   Hold scanner of `tokens.nim` to second law: it reads tokens of corpus as compiler's lexer does.
##     Mark of token is its first byte, its last and its kind.
##   Hold place of finding to third law: text there is text finding quotes.
##     `RULES_APART` lists rules that quote other text, and rule corpus never breaks is unread.
##     `WIDE` holds findings beside characters of several bytes, which corpus never does.
##   Hold sources of package to two laws: list of words stands once, and so does name of suite.
##   Rejected: tree of `std/macros`, which prover reads (`proofs.nim`).
##     Virtual machine of compiler would read each text, where linked parser runs as machine code.
##   Cost: suite links parser of compiler, found beside it at build (`importParser`).
##     It takes about 10 s to build and 15 s to run, alone on 4 cores (2026-12-24).

{.experimental: "strictFuncs".}

import std/[algorithm, macros, options, os, sequtils, strutils, unicode, unittest]
import ../../src/knoller/[pools, reports, rules, tokens]
from ../../src/knoller/chain {.all.} import checkSource, steps


macro importParser(): untyped =
  ## Import modules of compiler that parse, from release that builds suite.
  ##   Path is absolute, since no configuration of that release names folder of its compiler.
  let directory = getCurrentCompilerExe().parentDir.parentDir / "compiler"
  result = newStmtList()
  for name in [
    "ast", "idents", "lexer", "lineinfos", "llstream", "nimlexbase", "options", "parser",
    "pathutils",
  ]:
    result.add nnkImportStmt.newTree(newLit(directory / name))


importParser()


type  #  Define module law reads, and what it read there.
  Module = object  ## Define one module of corpus.
    path: string  ## Name module under library; `NAME_BREAKING` for source by hand.
    source: string  ## Hold its text, each line ending in LF.

  Tally = object  ## Define what law read of one module.
    is_read: bool  ## Tell whether parser reads module as given.
    changes: seq[int]  ## Count texts each step of chain wrote, by its index there.
    broken: seq[string]  ## Name each step whose text breaks law, by its rules and its module.

  Placing = object  ## Define what law of place read of one module.
    count: int  ## Count findings with place that quote its text.
    seen: set[Rule]  ## Gather their rules.
    broken: seq[string]  ## Give each finding whose place holds other text, with that text.

  Mark = tuple[line, column, ending: int, kind: KindToken]
    ## Define place of one token, by one-based line and zero-based byte column, with its kind.
    ##   `ending` is byte column after its last byte, on line where it ends.


const  #  Locate corpus, and bound what law reads of it.
  LIBRARY = getCurrentCompilerExe().parentDir.parentDir / "lib"
    ## Locate standard library beside compiler that builds suite.
  FOLDERS = ["pure", "std"]  ## Name folders of library law reads.
  BYTES_MAX = 40_000  ## Bound size of module law reads.
  MODULES_MIN = 150  ## Bound modules law reads from below; it reads 163 on 2.4.4.
  CHANGES_MIN = 2_000  ## Bound texts steps write from below; they write 2,129 on 2.4.4.
  WORDS_LIST = 3  ## Count words of shortest list law reads; pair, as `true` and `false`, is none.
  LISTS_MIN = 70  ## Bound lists of words in modules from below; they hold 78 on 2026-12-24.
  SUITES_MIN = 58  ## Bound suites of package from below; it holds 61 on 2026-12-24.
  STEPS_SILENT = 3
    ## Count steps that write in no module here, since each needs what law gives none.
    ##   Needless parentheses need answer of parser.
    ##   Keys of stub, and profiler import, need nimble file above module.
  TOKENS_MIN = 250_000  ## Bound tokens law reads from below; it reads 258,206 on 2.4.4.
  NAME_FORMS = "forms.nim"  ## Name source of rare forms among modules of library.
  FORMS =
      "let a = [-1, a -1, 1'big, 0x1F'u8, 1.5e-3, 0b1_0'i8, 1'f32, .. 2]\n" &
      "proc `[]=`*[T](a: T; b: int) {.inline.} = discard a.`+`(b)\n" &
      "let b = (. a .) ∧☆ b ± -c ..< d[^1 .. ^2]\n" &
      "let c = r\"\\\" & R\"a\"\"b\" & fmt\"\\\" & \"\"\"a\"b\"\"\"\"\"\n" &
      "#[ a #[ b ]# c ]# let d = 'a' & '\\'' & '\\x41'  ##[ d ]##\n"
    ## Gather forms library writes seldom.
  RULES_APART = {
    Rule.SpacingExpression, Rule.SummaryDoc, Rule.CommandDotted, Rule.FormComment,
    Rule.LinesSentence, Rule.EchoMessage, Rule.LineWidth, Rule.OutlineDoc, Rule.CommentTrailing,
    Rule.CommentAbove, Rule.VerbDoc, Rule.AndWithOr, Rule.DefaultLiteral, Rule.VerbAction,
    Rule.ListUnordered, Rule.AlignmentTable,
  }
    ## List rules whose finding quotes other than text at its place, as count or wider text.
  BYTES_PLACED = 12_000  ## Bound size of module law of place reads, since each check reads it.
  FINDINGS_MIN = 1_100  ## Bound findings law of place reads from below; it reads 1,214 on 2.4.4.
  RULES_MIN = 10  ## Bound rules of those findings from below; these modules break 10 of them.
  FINDINGS_WIDE = 4  ## Bound findings of source of wide characters from below; it holds 4.
  NAME_WIDE = "wide.nim"  ## Name source of wide characters among modules of library.
  WIDE =
      "proc `∧`(𝐦, 𝐧: int; ctx: int; Rank: int) = discard\n" &
      "proc f(𝐦: int; quiet𝐦: bool): int = 𝐦\n"
    ## Place finding after characters of several bytes on its line, and quote one, which library
    ##     never does.
  NAME_BREAKING = "breaking.nim"  ## Name source by hand among modules of library.
  BREAKING =
      "#[ Section ]#\n" &
      "import std/strformat\n\n\n" &
      "proc toRank(a: string): string = a\n" &
      "  ## Read rank.\n" &
      "  ##   |---|\n" &
      "  ##   | a|\n\n" &
      "macro defineTable(a: int): untyped = discard\n\n" &
      "proc run(a, b: string; rank: int) =\n" &
      "  let text = \"tab\tinside\"\n" &
      "  doAssert rank > 0, \"Rank holds no value; got \" & a\n" &
      "  let label = &\"Rank `{rank}` \" & $rank\n" &
      "  let whole = (a & b).toRank\n" &
      "  rank.defineTable()\n" &
      "  echo text, label, whole\n\n" &
      "when isMainModule:\n" &
      "  let a = \"a\"\n" &
      "  run(a, a, 1)\n"
    ## Break each rule that no module of library breaks, once.
  RULES_MOVING = {
    Rule.BlockEntry, Rule.ValueMessage, Rule.BracesInterpolation, Rule.EchoMessage,
    Rule.ReturnResult, Rule.ImportBracket, Rule.RankImport, Rule.BracketsImport,
    Rule.BracketModule, Rule.StrictFuncs, Rule.ImportProfiler, Rule.KeysStub,
    Rule.FamilyCompileTime, Rule.StaticWhen, Rule.ListUnordered, Rule.BlockConfiguration,
    Rule.DefaultLiteral,
  }
    ## List rules whose fix writes other tree on purpose, so only parser's reading holds there.

var ERRORS {.threadvar.}: int
  ## Count errors of parser in one text, since its handler is plain procedure that holds no state.


proc spell(n: PNode, text: var string) =
  ## Write tree as text, comments and lines aside.
  ##   Two forms of each kind here read same in language, and parser alone tells them apart:
  ##     - declaration in section of its own, or beside others;
  ##     - call by dot, by command or by brackets;
  ##     - group of one item, or item alone;
  ##     - object whose body is comment, or that has none.
  ##   Body given to call takes mark, since language reads it apart from arguments.
  ##   Cost: `a.run()` and `a.run` read as one, where `run` can be field that holds routine.
  if n == nil or n.kind == nkCommentStmt: return
  case n.kind
  of nkIdent: text.add nimIdentNormalize(n.ident.s) & " "
  of nkCharLit..nkUInt64Lit: text.add $n.kind & ":" & $n.intVal & " "
  of nkFloatLit..nkFloat128Lit: text.add $n.kind & ":" & $n.floatVal & " "
  of nkStrLit..nkTripleStrLit: text.add $n.kind & ":" & n.strVal.escape & " "
  of nkEmpty: text.add "_ "
  of nkStmtList:
    for child in n: child.spell(text)
  of nkLetSection, nkVarSection, nkConstSection, nkTypeSection:
    for child in n:
      if child.kind == nkCommentStmt: continue
      text.add "(" & $n.kind & " "
      child.spell(text)
      text.add ") "
  of nkCall, nkCommand, nkDotExpr:
    text.add "(call "
    let (callee, first) = if n.kind == nkDotExpr: (n, 2) else: (n[0], 1)
    if callee.kind == nkDotExpr:
      callee[1].spell(text)
      callee[0].spell(text)
    else: callee.spell(text)
    for k in first..<n.len:
      if n[k].kind == nkStmtList: text.add "(body "
      n[k].spell(text)
      if n[k].kind == nkStmtList: text.add ") "
    text.add ") "
  else:
    if n.kind == nkPar and n.len == 1: n[0].spell(text)
    elif n.kind == nkRecList and n.len == 0: text.add "_ "
    else:
      text.add "(" & $n.kind & " "
      for child in n: child.spell(text)
      text.add ") "


proc count(configuration: ConfigRef, info: TLineInfo, message: TMsgKind, argument: string) =
  ## Count error of parser, as handler parser calls with each message.
  if message in errMin..errMax: inc ERRORS


proc tree(source: string): string =
  ## Read tree of source as text; empty where parser refuses source.
  ERRORS = 0
  let configuration = newConfigRef()
  configuration.errorMax = high(int)  # handler counts, and never stops program
  try: parseString(source, newIdentCache(), configuration, "a.nim", 0, count).spell(result)
  except CatchableError: inc ERRORS
  if ERRORS > 0: result = ""


func kind(kind: TokType): KindToken =
  ## Read kind scanner gives token of lexer.
  case kind
  of tkStrLit, tkRStrLit, tkTripleStrLit, tkGStrLit, tkGTripleStrLit: KindToken.Text
  of tkCharLit: KindToken.Character
  of tkIntLit..tkFloat128Lit, tkCustomLit: KindToken.Number
  of tkParLe, tkBracketLe, tkCurlyLe, tkBracketDotLe, tkCurlyDotLe, tkParDotLe, tkBracketLeColon:
    KindToken.Open
  of tkParRi, tkBracketRi, tkCurlyRi, tkBracketDotRi, tkCurlyDotRi, tkParDotRi: KindToken.Close
  of tkComma: KindToken.Comma
  of tkSemiColon: KindToken.Semicolon
  of tkColon, tkColonColon, tkEquals, tkDot, tkDotDot, tkOpr: KindToken.Operator
  of tkAccent: KindToken.Quoted
  else: KindToken.Word


proc marksLexed(source: string): seq[Mark] =
  ## Read each token of source as lexer of compiler does, comments aside; none where it refuses.
  ##   Name in backticks reads as one token, as scanner reads it.
  ERRORS = 0
  let configuration = newConfigRef()
  configuration.errorMax = high(int)  # handler counts, and never stops program
  var
    reader: Lexer
    token: lexer.Token
    is_quoted = false
  reader.errorHandler = count
  reader.openLexer(AbsoluteFile"a.nim", llStreamOpen(source), newIdentCache(), configuration)
  while true:
    reader.rawGetTok(token)
    if token.tokType == tkEof: break
    if token.tokType == tkComment: continue
    if not is_quoted: result.add (token.line, token.col, 0, token.tokType.kind)
    result[^1].ending = reader.getColNumber(reader.bufpos)
    if token.tokType == tkAccent: is_quoted = not is_quoted
  reader.closeLexer
  if ERRORS > 0: result.setLen(0)


func marksScanned(source: string): seq[Mark] =
  ## Read each token of source as scanner does, comments aside.
  ##   Scanner parts `r` from its literal on purpose, and lexer does not, so both read as one here.
  let
    tokens = source.tokens
    starts = source.lineStarts
  for k, t in tokens:
    if t.kind == KindToken.Comment: continue
    let is_raw = k > 0 and t.kind == KindToken.Text and tokens[k-1].after == t.first and
        tokens[k-1].spelling(source) in ["r", "R"]
    if is_raw: result[^1].kind = KindToken.Text
    else: result.add (t.line + 1, t.first - starts[t.line], 0, t.kind)
    result[^1].ending = t.after - source.rfind('\n', last = t.after - 1) - 1


proc modulesRead(): seq[Module] =
  ## Read each module of corpus from library, its lines ending in LF.
  for folder in FOLDERS:
    for path in walkDirRec(LIBRARY / folder, relative = true):
      if path.endsWith(".nim") and getFileSize(LIBRARY / folder / path) <= BYTES_MAX:
        result.add Module(
          path: folder & "/" & path.replace('\\', '/'),
          source: readFile(LIBRARY / folder / path).replace("\r\n", "\n"),
        )


proc tally(module: Module): Tally =
  ## Run each step of chain over module, and compare trees.
  ##   Step that raises breaks law too, under message it raised.
  let
    given = module.source.tree
    steps = steps(Dialect.Module)
  result.changes = newSeq[int](steps.len)
  if given.len == 0: return
  result.is_read = true
  for k, step in steps:
    for held in (if step.kind == KindStep.Widening: @[Held(), EVERY] else: @[EVERY]):
      var fix: Fix
      try: fix = step.run("a.nim", module.source, held)
      except CatchableError, Defect:
        result.broken.add getCurrentExceptionMsg().splitLines[0] & " " & module.path
        continue
      if fix.source == module.source: continue
      inc result.changes[k]
      var fixed: set[Rule]
      for report in fix.fixed: fixed.incl report.rule
      let
        written = fix.source.tree
        is_moving = fixed.card > 0 and fixed <= RULES_MOVING
      if written.len > 0 and (written == given or is_moving): continue
      result.broken.add fixed.toSeq.mapIt(it.id).join(",") & " " & module.path


proc placed(module: Module): Placing {.gcsafe, nimcall.} =
  ## Read place of each finding of module that quotes its text, on thread of pool.
  let lines = module.source.split('\n')
  for report in checkSource("src/a.nim", module.source, Dialect.Module):
    let actual = report.toNotice.actual
    if report.column == 0 or actual.isNone or report.rule in RULES_APART: continue
    let
      runes = lines[report.line-1].toRunes
      text = $runes[report.column-1..<min(report.column-1+report.span, runes.len)]
    inc result.count
    result.seen.incl report.rule
    if text != actual.get:
      result.broken.add module.path & ":" & $report.line & ": " & report.rule.id & ": " & text


proc tallied(module: Module): Tally {.gcsafe, nimcall.} =
  ## Tally module on thread of pool.
  ##   Parser shares no global between threads: each call makes its cache and configuration.
  {.cast(gcsafe).}: module.tally


func listsWords(source: string): seq[string] =
  ## Read each literal list of `WORDS_LIST` words or more in source, sorted and joined.
  ##   Word opens with letter, so list of brackets or operators is none.
  let tokens = source.tokens
  for k, t in tokens:
    if t.kind != KindToken.Open or t.spelling(source) == "(": continue
    var
      words: seq[string]
      j = k + 1
    while j < tokens.len and tokens[j].kind in {KindToken.Text, KindToken.Comma}:
      if tokens[j].kind == KindToken.Text: words.add tokens[j].spelling(source)
      inc j
    if j == tokens.len or tokens[j].kind != KindToken.Close: continue
    if words.len >= WORDS_LIST and words.allIt(it.len > 2 and it[1] in Letters):
      result.add words.sorted.join(" ")



suite "Internal: Laws":
  test "each list of words stands once in modules of package, so no two disagree (II.9)":
    # Case as found by review of 2026-12-24: `let`, `var` and `const` stood in six modules.
    #   Three lists of types of `system` differed, so rules read `cuint` otherwise.
    var lists: seq[string]
    for path in walkDirRec(currentSourcePath().parentDir / "../../src"):
      if path.endsWith(".nim"): lists.add readFile(path).listsWords
    check lists.len >= LISTS_MIN
    check lists.sorted.filterIt(lists.count(it) > 1).deduplicate == newSeq[string]()


  test "each suite of package takes name of its own, so failure names one (IX.10)":
    # Case as found by review of 2026-12-24: `Style §5` named suite of seven files.
    var names: seq[string]
    for path in walkFiles(currentSourcePath().parentDir / "test_*.nim"):
      for line in readFile(path).splitLines:
        if line.strip.startsWith("suite \""): names.add line.split('"')[1]
    check names.len >= SUITES_MIN
    check names.deduplicate == names


  test "tree tells apart texts that read otherwise, and no texts that read same":
    # Law rests on this reading, so it is held on pairs of texts first.
    for (a, b) in [
      ("x = a - b\n", "x = a -b\n"),  # operator, and command of prefix operator
      ("x = a and (b or c)\n", "x = a and b or c\n"),
      ("x = `$`(a & b)\n", "x = $a & b\n"),
      ("f(a, b)\n", "f(b, a)\n"),
      ("let a = 1\n", "var a = 1\n"),
      ("x = 1\n", "x = 1'u8\n"),
      ("f(a):\n  b\n  c\n", "f(a, b, c)\n"),
    ]: check a.tree.len > 0 and b.tree.len > 0 and a.tree != b.tree
    for (a, b) in [
      ("x = toX(a, b)\n", "x = a.toX(b)\n"),
      ("f(a)\n", "f a\n"),
      ("x = (a)\n", "x = a  # Note.\n"),
      ("let a = 1\nlet b = 2\n", "let\n  a = 1\n  b = 2\n"),
    ]: check a.tree.len > 0 and a.tree == b.tree
    check "x = (a\n".tree.len == 0  # parser refuses it


  test "scanner reads each token from its first byte to its last as lexer of compiler does":
    # Domain: each module of corpus that lexer takes, and forms library writes seldom.
    var count = 0
    for module in modulesRead() & Module(path: NAME_FORMS, source: FORMS):
      let marks = module.source.marksLexed
      if marks.len == 0: continue
      let scanned = module.source.marksScanned
      count += marks.len
      if scanned == marks: continue
      checkpoint module.path
      let k = toSeq(0..<min(marks.len, scanned.len)).filterIt(marks[it] != scanned[it])
      if k.len > 0: check scanned[k[0]] == marks[k[0]]
      check scanned.len == marks.len
    check FORMS.marksLexed.len > 0
    check count >= TOKENS_MIN


  test "place of each finding holds text finding quotes":
    # Domain: each finding with place, over small modules, but for rules quoting other text.
    #   Source by hand holds findings after wide characters, where column in bytes would differ.
    let
      wide = Module(path: NAME_WIDE, source: WIDE)
      placings = (wide & modulesRead().filterIt(it.source.len <= BYTES_PLACED)).mapParallel(placed)
    check placings.mapIt(it.broken).concat == newSeq[string]()
    check placings[0].count >= FINDINGS_WIDE
    var seen: set[Rule]
    for placing in placings: seen.incl placing.seen
    check seen.card >= RULES_MIN
    check placings.mapIt(it.count).foldl(a + b, 0) >= FINDINGS_MIN


  test "text each step of chain writes reads as same tree":
    # Read modules of library, beside source by hand, and tally each on thread of pool.
    let
      modules = Module(path: NAME_BREAKING, source: BREAKING) & modulesRead()
      tallies = modules.mapParallel(tallied)

    # Hold law on each, so failure names rule and module of each text that breaks it.
    check tallies.mapIt(it.broken).concat.deduplicate == newSeq[string]()

    # Count what law read, so walk of no module fails, and so does step that writes nowhere.
    var changes = newSeq[int](tallies[0].changes.len)
    for tally in tallies:
      for k, count in tally.changes: changes[k] += count
    check tallies[0].is_read  # parser reads source by hand
    check tallies.countIt(it.is_read) >= MODULES_MIN
    check changes.foldl(a + b, 0) >= CHANGES_MIN
    check changes.count(0) == STEPS_SILENT
