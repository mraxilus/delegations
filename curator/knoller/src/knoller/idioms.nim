## Enforce idioms of Nim source that one line, or one header, shows, and fix them (`koch fix`).
##   Each idiom (STYLE.md §2, §3, §5, §6; Article X.5, X.10) has one mechanical fix.
##   Rules read code-only view (`views.codeOnly`), so string and comment never trip them:
##   - `{.experimental: "strictFuncs".}` stands in this exact form before first import, in
##       every module, suite included (§2).
##   - Bracket import is alphabetised (X.5, §5).
##     Standard library comes before packages, which come before local modules (X.5, §5).
##   - Adjacent imports of one directory share one bracket, and bracket of one module drops it
##       (X.5, §5).
##     Check is `checkBracketsImport`, outside static pass until projects run fix.
##   - Pragma list of declaration, `export` list and names after `from … import` are alphabetised
##       (X.10).
##     Check is `checkLists`, read on tokens (`tokens.nim`), outside static pass until projects run
##         fix.
##     Pragma list holds bare pragmas first, then pragmas with argument, each group alphabetised.
##       E.g. `key: value`, `key(arg)`.
##   - Alphabetised means dictionary order (X.10): case and `_` ignored, tie to code point.
##     So `Facing` comes before `facing`, and `is_x` beside `isX`.
##   - Two consecutive single bindings of one keyword share that keyword (X.5).
##   - `return result` never appears: bare `return` exits early with `result` (§5).
##   - Profiler import stands on two lines, `import std/nimprof` indented under
##       `when compileOption("profiler"):` (§3).
##     These carry it right after their pragmas (§3):
##       Entry module (`when isMainModule:`).
##       Library umbrella (`src/<name>.nim` beside `<name>.nimble`).
##       Stub.
##     Check is `checkProfiler`, outside static pass until projects run fix.
##     Stub that includes file at top level takes import from it (§3, §6).
##       It does so since include makes one module of both.
##     Cost: included file is unread here, so its import is held by reading alone.
##   - Stub leaves `-r`, `batchable` and `joinable` out of its testament header (§6).
##     Stub is one of these, as testament reads category (`reports.isStub`):
##       `tests/test_*.nim` of package.
##       `t*.nim` at any depth inside directory directly under `tests` whose source opens with that
##           header.
##   Rules no fixer reaches, since each needs knowledge text does not hold (`checkPragmas`,
##       `checkTests`):
##   - `{.used.}` carries trailing comment naming its consumer (§2).
##   - `{.push.}` stands only over block of foreign bindings, which `{.pop.}` closes (§2).
##     Word of `MARKS_FOREIGN` stands among pragmas of block (`declared.nim`).
##   - Under `tests/` of package (`reports.isFileTest`):
##     Suite importing `std/random` seeds it (§6).
##     Stub carries testament header (§6).
##       So only `tests/test_*.nim` can lack it, since header makes stub of category.
##     `echo` of value without label, outside condition, is debug output (VIII.5).
##   Debug output warns, and fails no check, as Architect ruled on rule 19 of #443.
##     Fix would change what code prints (`warnDebug`).
##     Build-time printer (`PRINTERS_BUILD`), echo of syntax tree and `debugEcho` warn in any file.
##     `echo` at top level warns in library module, outside `tests` and `tools` of package.
##     Module with entry block, or that quits at top level, is program, which import never runs.
##     Commented print is no code.
##   `checkIdioms` reads every idiom static pass of `curator/audit` reads, by dialect:
##     Module reads each.
##     Script and package read those of any Nim code.
##       I.e. bindings, pragmas, return and test rules but stub.
##     `strictFuncs`, import order and stub keys are module's (`stepsIdiom` too).
##
##   Fixers read same spans, runs and constants their checks read.
##   So each rule is written once (Article II.1), and each rewrites only lines its check reports:
##   - Bracket items are sorted into slots they held, so bracket spanning lines keeps its layout.
##     Contiguous import lines are reordered by rank, stable within rank.
##   - Adjacent imports of one directory merge into one bracket at first one's line.
##     Items are alphabetised, and `{.all.}` is kept.
##     Bracket of one module drops its bracket.
##   - List out of order has its items sorted into slots they held, `key: value` item whole.
##     Trailing comment is left at line end.
##   - Run of single bindings becomes keyword alone, then each binding indented two spaces.
##     Lines continuing last binding (open bracket, deeper indent, doc under it) move too.
##   - Missing `strictFuncs` goes where X.6 puts directives.
##     That place is before first code line that is neither directive nor testament header.
##       I.e. after header docs and design notes.
##     It is also above doc of that line, i.e. run of `#` lines directly above it.
##       Run starts under blank line or file start.
##     One standing after first import moves there.
##       Blank lines above it go with it where blank lines stand below it.
##       So code after it keeps blank lines it had.
##   - `return result` ending routine that holds `result`, at its body's own indent, goes.
##     Blank lines opening its paragraph go with it.
##     Inside branch, or before more body, it becomes bare `return`.
##     Both exit with same value, and §5 keeps `return` for early exit alone.
##   - Stub's `-r` is cut from `cmd`, and line of `batchable` or `joinable` goes.
##   - Profiler import joined onto one line splits onto two.
##     Missing one goes after last pragma opening module, blank line each side.
##     Module opening with no pragma stays to hand.
##   Fixer never writes line width check reports (`form.isWide`).
##     Rewrite that would leaves its lines and finding for hand.
##   Fixer moving lines records where each came from.
##     So `chain` reports every later rewrite at line of source as given.
##   No fixer:
##     Import ranked low across lines that are not imports.
##       It has none since where it lands and what blank lines surround it are both choices.
##     Bracket holding comment, since comment belongs to item or to slot.
##     Run whose last binding opens long string, since indenting its lines changes string.
##   No fixer, and check silent:
##     Import with `except`, `as`, pragma but `{.all.}`, comment or string.
##     Statement spanning lines.
##     Imports apart across blank line, since merging them is choice.
##     List whose order may mean, i.e. pragma statement opening line and list holding user pragma.
##       Compiler applies macro pragmas in order written.
##         `semProcAnnotation` takes first macro it meets, and that macro sees rest.
##       So moving user pragma can change routine it yields.
##       Cost: such list stays as written even where its order moves nothing.
##         Reading holds its order.
##   No fixer for `return result` whose place reads no one fix:
##     Routine's only statement, whose body deletion would empty.
##     Line carrying comment, which would lose its line.
##     Line after comment, which would then name nothing.
##     End of template or macro, which returns from its caller.
##     Opener scanner cannot name, such as lambda bound to `let`.
##
##   Cost: text scanner, never parser. Import under `when` is unread, and `from … import` is
##       read for order of its names alone.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]
import ./[declared, entry, form, reports, tokens, views, wrapping]


type  #  Define what each rule on idioms finds.
  SpanImport = object
    ## Define one import statement as code view holds it: lines it spans, what it imports.
    first: int  ## Locate zero-based line `import` opens.
    last: int  ## Locate zero-based line statement closes on; bracket spanning lines is read whole.
    target: string  ## Hold text after `import`, lines joined.

  RunBinding = object  ## Define run of consecutive single bindings sharing keyword and indent.
    first: int  ## Locate first binding by zero-based line.
    last: int  ## Locate last binding by zero-based line.
    keyword: string  ## Name keyword each binding repeats.
    indent: int  ## Count indent each binding stands at.

  PlaceReturn {.pure.} = enum  ## Define where `return result` stands, which decides its one fix.
    Ending  ## Mark last statement of routine holding `result`, at its body's own indent: line goes.
    Early
      ## Mark place inside branch, or with more body after it: bare `return` exits with same value.
      ##   Mark also end of body whose last statement can give value that would replace `result`.
    Unread  ## Place scanner cannot name, or whose fix is not one: line stays.

  Consolidation = object
    ## Define adjacent imports of one directory to merge, or bracket of one module to drop.
    lines: seq[int]  ## Locate each statement by zero-based line; first one takes merged statement.
    prefix: string  ## Name directory every statement imports from, e.g. `std/`.
    items: seq[string]  ## List modules, pragma kept, alphabetised once all are read.
    statement: string  ## Hold statement standing in their place.

  KeyStub = object
    ## Define testament key STYLE.md §6 leaves out of stub: line, and span of `-r` to cut.
    line: int  ## Locate header by zero-based line.
    key: string  ## Name key: `-r`, `batchable` or `joinable`.
    first: int  ## Locate ` -r` by byte offset in line; `-1` where whole line goes.
    after: int  ## Bound ` -r` by byte offset in line after it; `-1` where whole line goes.

  Profiler = object
    ## Define profiler import as module holds it: joined forms, presence, and where one goes.
    lines_joined: seq[int]  ## Locate each import joined onto one line, by zero-based line.
    is_present: bool  ## Tell whether import stands at module level, on two lines or one.
    is_entry: bool
      ## Tell whether module is entry, library umbrella or test stub, so carries import.
    anchor: int
      ## Locate zero-based line of last pragma opening module, import goes after; `-1` none.

  Disorder = object  ## Define list language leaves unordered, written out of alphabetical order.
    line: int  ## Locate list by zero-based line it stands on.
    first: int  ## Locate first item by byte offset.
    after: int  ## Bound list by byte offset after last item.
    sorted: string  ## Hold items alphabetised into slots they held, separators kept.
    got: string  ## Quote items as written.


const  #  Spell lines that each idiom fixes, and keywords that show it.
  STRICT_FUNCS* = "{.experimental: \"strictFuncs\".}"
    ## Spell pragma line every module carries, in this exact form (STYLE.md §2).
  KEYWORDS_BINDING = ["const", "let", "var"]  ## List keywords opening binding.
  KEYS_STUB = ["batchable", "joinable"]
    ## List testament keys `testament pattern` never reads (STYLE.md §6).
  FLAG_RUN = " -r"  ## Flag stub's `cmd` leaves out, with space before it (STYLE.md §6).
  GUARD_PROFILER = "when compileOption(\"profiler\"):"  ## Spell first line of profiler import.
  MODULE_PROFILER = "import std/nimprof"
    ## Spell second line of profiler import, indented under first.
  IMPORT_PROFILER* = GUARD_PROFILER & "\n  " & MODULE_PROFILER
    ## Spell profiler import every entry module, umbrella and stub carries, two lines (STYLE.md §3).
  IMPORT_PROFILER_JOINED = GUARD_PROFILER & " " & MODULE_PROFILER
    ## Spell same import joined onto one line, which fix splits.
  MARK_IMPORT = "import "  ## Open import statement at module level.
  HELP_STRICT = "put `" & STRICT_FUNCS & "` before the imports of the module"
    ## Tell what reader does about module whose `strictFuncs` stands late or nowhere.
  RETURN_RESULT = "return result"
    ## Spell statement STYLE.md §5 bans, since bare `return` exits with `result`.
  KEYWORDS_NAMING = @KEYWORDS_ROUTINE & @["as", "const", "for", "let", "var"]
    ## List keywords that bind each name after them, up to its type or its value.
  KEYWORDS_EXPANDED = ["macro", "template"]
    ## List keywords of routines whose `return` leaves routine that calls them.
  KEYWORDS_BRANCH = ["do", "elif", "else", "except", "finally", "of"]
    ## List keywords opening branch of statement whose head stands above at same indent.
  KEYWORDS_VALUED = [
    "block", "case", "elif", "else", "except", "finally", "of", "try", "when",
  ]
    ## List keywords opening last branch of statement that can give value.
    ##   `if` alone gives none, and `when` alone can.
  KEYWORDS_SPREAD = [
    "block", "case", "elif", "else", "except", "for", "if", "of", "try", "while",
  ]
    ## List keywords through whose block `result = …` tells Nim that body around it gives no value.
    ##   `finally`, `defer` and branch of `when` that Nim leaves out tell it nothing.
  ROUTINES_RESULT = ["converter", "func", "method", "proc"]
    ## List routines holding implicit `result`; template and macro return from their caller.
  STRING_LONG = "\"\"\""  ## Spell delimiter of string spanning lines.
  OPENERS = {'(', '[', '{'}  ## List brackets opening span that continues line.
  CLOSERS = {')', ']', '}'}  ## List brackets closing such span.
  PRAGMA_ALL = "{.all.}"
    ## Spell pragma bracket item may carry (STYLE.md §5); any other keeps its import apart.
  PRINTERS_BUILD = ["dumpAstGen", "dumpLisp", "dumpTree", "expandMacros"]
    ## List macros printing code at build time, for debugging alone (VIII.5).
  READINGS_TREE = ["astGenRepr", "lispRepr", "treeRepr"]  ## List readings of syntax tree as text.
  PRINTS = ["debugEcho", "echo"]
    ## List calls printing value at run time, or at build time in macro.
  CONDITIONS = ["case", "elif", "else", "except", "if", "of", "when"]
    ## List openers making `echo` beneath them conditional, i.e. failure diagnostic.
  PRAGMAS_BUILT_IN = [
    "acyclic", "align", "asmnostackframe", "base", "bitsize", "booldefine", "borrow", "bycopy",
    "byref", "callsite", "cdecl", "closure", "codegendecl", "compilerproc", "compiletime",
    "completestruct", "constructor", "core", "cppnonpod", "cursor", "define", "delegator",
    "deprecated", "dirty", "discardable", "dynlib", "effectsof", "enforcenoraises", "ensures",
    "error", "explain", "exportc", "exportcpp", "exportnims", "extern", "fastcall", "final",
    "forbids", "gcsafe", "gensym", "global", "goto", "guard", "header", "importc",
    "importcompilerproc", "importcpp", "importjs", "importobjc", "incompletestruct",
    "inheritable", "inject", "inline", "intdefine", "liftlocals", "linetrace", "locks", "magic",
    "member", "nimcall", "noalias", "noconv", "nodecl", "nodestroy", "noinit", "noinline",
    "nonreloadable", "noreturn", "nosideeffect", "nosinks", "package", "packed", "partial",
    "procvar", "pure", "quirky", "raises", "redefine", "register", "requires", "requiresinit",
    "safecall", "sendable", "shallow", "sideeffect", "size", "stacktrace", "stdcall",
    "strdefine", "syscall", "systemraisesdefect", "tags", "thiscall", "thread", "threadvar",
    "unchecked", "union", "used", "varargs", "virtual", "volatile",
  ]
    ## List pragmas compiler gives declarations (`pragmas.nim`, `procPragmas` to `fieldPragmas`).
    ##   Names are lowercase with underscores dropped, as Nim compares names.
    ##   Order among them moves nothing.
    ##   User pragma may be macro, applied in order written, so list holding one stays.
    ##   Cost: pragma missing here reads as user pragma, and its list stays as written.


func wordFirst*(text: string): string =
  ## Read leading identifier of stripped text.
  let s = text.strip
  var k = 0
  while k < s.len and s[k] in {'a' .. 'z', 'A' .. 'Z', '0' .. '9', '_'}: inc k
  s[0 ..< k]


func keyDictionary(name: string): (string, string) =
  ## Read key of dictionary order: case and `_` ignored, tie to code point (`Facing`, `facing`).
  (name.toLowerAscii.replace("_", ""), name)


func rankImport(target: string): int =
  ## Rank import for order: standard library, then packages, then local modules.
  if target.startsWith("std/"): 0
  elif target.startsWith("./") or target.startsWith("../"): 2
  else: 1


func nameItem(item: string): string =
  ## Read module name of bracket item, pragma dropped: `b {.all.}` gives `b`.
  item.strip.split(' ')[0]


func itemsBracket(text: string): seq[string] =
  ## Read module names inside brackets of `prefix/[a, b {.all.}]`, pragma dropped.
  ##   Text holding two brackets gives none, since items never move from one into other.
  let
    open = text.find('[')
    close = text.rfind(']')
  if open < 0 or close < open or text.count('[') > 1: return
  for item in text[open + 1 ..< close].split(','):
    let name = item.nameItem
    if name.len > 0: result.add name


func spansImport(code: seq[string]): seq[SpanImport] =
  ## Read each import statement of code view, whole where open bracket or last comma continues it.
  var i = 0
  while i < code.len:
    if not code[i].startsWith(MARK_IMPORT):
      inc i
      continue
    let first = i
    var text = code[i]
    while i + 1 < code.len and
        (text.count('[') > text.count(']') or text.strip.endsWith(",")):
      inc i
      text.add code[i]
    result.add SpanImport(first: first, last: i, target: text[MARK_IMPORT.len .. ^1].strip)
    inc i


func checkImports*(path: string, code: seq[string]): seq[Report] =
  ## Report bracket import out of order, and import ranked below one before it.
  var rank = -1
  for span in code.spansImport:
    let items = span.target.itemsBracket
    if items != items.sortedByIt(it.keyDictionary):
      result.add initReport(
        path,
        span.first + 1,
        Rule.ImportBracket,
        "Bracket import is alphabetised; got `" & items.join(", ") & "`.",
        expected = some(items.sortedByIt(it.keyDictionary).join(", ")),
        help = "sort the modules of the bracket",
      )
    let r = span.target.rankImport
    if r < rank:
      result.add initReport(
        path,
        span.first + 1,
        Rule.RankImport,
        "Standard library comes first, then packages, then local modules; got `" &
          span.target.split('[')[0] & "`.",
        help = "move the import above each import of lower rank",
      )
    rank = max(rank, r)


func isBindingSingle(line: string): bool =
  ## Decide whether line opens binding naming value on same line, e.g. `let x = 1`.
  let word = line.wordFirst
  word in KEYWORDS_BINDING and line.strip.len > word.len and line.strip[word.len] == ' '


func runsBinding(code: seq[string]): seq[RunBinding] =
  ## Find each run of two or more consecutive single bindings of one keyword at one indent.
  var i = 0
  while i + 1 < code.len:
    let
      a = code[i]
      b = code[i + 1]
    if a.isBindingSingle and b.isBindingSingle and a.wordFirst == b.wordFirst and
        a.indentWidth == b.indentWidth:
      var j = i + 1
      while j + 1 < code.len and code[j + 1].isBindingSingle and
          code[j + 1].wordFirst == a.wordFirst and code[j + 1].indentWidth == a.indentWidth:
        inc j
      result.add RunBinding(first: i, last: j, keyword: a.wordFirst, indent: a.indentWidth)
      i = j + 1
    else: inc i


func checkBindings*(path: string, code: seq[string]): seq[Report] =
  ## Report run of consecutive single bindings of one keyword at one indent, once per run.
  for run in code.runsBinding:
    result.add initReport(
      path,
      run.first + 1,
      Rule.BindingsSingle,
      "Consecutive single bindings share one keyword; got `" & run.keyword & "` twice.",
      help = "join the bindings under one `" & run.keyword & "`",
    )


func linesHeader(source: string): Slice[int] =
  ## Read zero-based lines inside stub's testament header; empty slice where none closes.
  let open = source.find(HEADER_TESTAMENT)
  if open < 0: return 1 .. 0
  let close = source.find(STRING_LONG, open + HEADER_TESTAMENT.len)
  if close < 0: return 1 .. 0
  source[0 ..< open].count('\n') + 1 .. source[0 ..< close].count('\n') - 1


func keysStub(path, source, nimble: string): seq[KeyStub] =
  ## Find each key §6 leaves out of stub's testament header: `-r` in `cmd`, whole line of
  ##     `batchable` or `joinable`. `-r` is flag alone, so space, quote or line end follows it.
  if not path.isStub(source, nimble): return
  let lines = source.split('\n')
  for i in source.linesHeader:
    let s = lines[i].strip
    if s.startsWith("cmd:"):
      var at = lines[i].find(FLAG_RUN)
      while at >= 0:
        let after = at + FLAG_RUN.len
        if after == lines[i].len or lines[i][after] in {' ', '"'}:
          result.add KeyStub(line: i, key: FLAG_RUN.strip, first: at, after: after)
        at = lines[i].find(FLAG_RUN, after)
    for key in KEYS_STUB:
      if s.startsWith(key & ":"): result.add KeyStub(line: i, key: key, first: -1, after: -1)


func checkKeysStub*(path, source: string; nimble = ""): seq[Report] =
  ## Report key stub's testament header leaves out (§6).
  ##   Keys are `-r` in `cmd`, `batchable` and `joinable`.
  ##   `nimble` is nimble file nearest path, which says where stubs lie.
  let lines = source.split('\n')
  for stub in keysStub(path, source, nimble):
    if stub.first >= 0:
      let (column, span) = lines[stub.line].placed(stub.first + 1, stub.after)  # flag past space
      result.add initReport(
        path,
        stub.line + 1,
        Rule.KeysStub,
        "Stub `cmd` leaves out `-r`, since testament runs binary itself; got `-r`.",
        help = "remove `-r` from `cmd`",
        column = column,
        span = span,
      )
    else:
      result.add initReport(
        path,
        stub.line + 1,
        Rule.KeysStub,
        "Stub leaves out keys `testament pattern` never reads; got `" & stub.key & "`.",
        help = "remove the line of `" & stub.key & "`",
      )


func importFirst(code: seq[string]): Option[int] =
  ## Find zero-based line of first `import`, `include` or `from` at module level.
  ##   Return none where module has none.
  for i, c in code:
    if c.startsWith(MARK_IMPORT) or c.startsWith("include ") or c.startsWith("from "):
      return some(i)
  none(int)


func checkStrictFuncs*(path: string; lines, code: seq[string]): seq[Report] =
  ## Report module lacking `strictFuncs` in exact form before its imports (STYLE.md §2).
  let (strict_at, import_at) = (lines.find(STRICT_FUNCS), code.importFirst)
  if strict_at < 0:
    result.add initReport(
      path,
      0,
      Rule.StrictFuncs,
      "Module carries `" & STRICT_FUNCS & "` before its imports.",
      help = HELP_STRICT,
    )
  elif import_at.isSome and strict_at > import_at.get:
    result.add initReport(
      path,
      strict_at + 1,
      Rule.StrictFuncs,
      "Module carries `" & STRICT_FUNCS & "` before its imports; got it after.",
      help = HELP_STRICT,
    )


func isNameResult(t: Token, source: string): bool =
  ## Decide whether token spells `result`, as Nim compares names, in backticks or bare.
  t.kind in {KindToken.Word, KindToken.Quoted} and
      t.spelling(source).strip(chars = {'`', ' '}).isWordAmong(["result"])


func isBinding(
  tokens: openArray[Token];
  partners: openArray[int];
  k: int;
  code: openArray[string];
  source: string;
): bool =
  ## Decide whether name at token `k` is one that `let`, `for`, routine or like form binds.
  ##   Names before it, with their brackets and pragmas, reach back to keyword that binds.
  ##     So `for i, (b, result) in` and `if (let result = a; b)` bind it.
  ##   Else name stands in section, i.e. line above at smaller indent is `var` alone or like it.
  var n = k - 1
  while n >= 0:
    let t = tokens[n]
    if t.kind == KindToken.Word and t.isKeyword(source):
      return t.spelling(source) in KEYWORDS_NAMING
    if t.line < tokens[n+1].line and t.kind notin {KindToken.Comma, KindToken.Open}: break
    if t.kind == KindToken.Close and t.spelling(source) == ".}" and partners[n] >= 0:
      n = partners[n] - 1
      continue
    if t.kind notin {KindToken.Word, KindToken.Quoted, KindToken.Comma, KindToken.Open}:
      return false
    dec n

  # Read line that opens block of line where these names start.
  let line = tokens[n+1].line
  var opener = line - 1
  while opener >= 0 and (code[opener].strip.len == 0 or
                         code[opener].indentWidth >= code[line].indentWidth):
    dec opener
  opener >= 0 and code[opener].strip in KEYWORDS_NAMING


iterator openers(code: openArray[string], i: int): int =
  ## Walk up from line `i` over each line that opens block holding it, nearest first.
  ##   Line closing signature or head, and line opening branch, stand at indent of their opener.
  ##     So walk gives both, as `else:` and then its `if`.
  var indent = code[i].indentWidth
  for n in countdown(i - 1, 0):
    let c = code[n].strip
    if c.len == 0 or code[n].indentWidth >= indent: continue
    yield n
    let is_joined = c[0] in {')', ']', '}', '.'} or c.wordFirst in KEYWORDS_BRANCH
    indent = code[n].indentWidth + int(is_joined)


func isGiven(
  tokens: openArray[Token]; partners: openArray[int]; first, i: int; source: string
): bool =
  ## Decide whether head opening at token `first` gives `result` to call whose block holds line `i`.
  ##   Such call can bind name it takes, so bare `return` would hand back other value there.
  ##   Head runs to `:` or `=` that ends line, and to last `:`, `=` or `;` before that one.
  ##     So `else: own(result):` gives it, and so does head that bracket or comma continues.
  ##   Block of `if` or `for` is its own, so its head gives nothing.
  ##   Cost: receiver and `result.x` give nothing, though macro can take them apart.
  var
    k = first
    is_inside = false  # Bracket that stays open above line `i`, as in `own(result, block:`.
    is_condition = false
  while k < tokens.len and tokens[k].line < i:
    let
      t = tokens[k]
      is_closed = partners[k] > k and tokens[partners[k]].line < i
      last = if is_closed: partners[k] else: k
    for n in k..last:
      if tokens[n].isNameResult(source) and
          not (n < tokens.high and tokens[n+1].spelling(source) == "."):
        result = true
    if t.spelling(source) in [":", "=", ";"]:
      if k == tokens.high or tokens[k+1].line > t.line: return result and not is_condition
      if not is_inside: (result, is_condition) = (false, false)
    elif t.kind == KindToken.Open and not is_closed: is_inside = true
    elif t.kind == KindToken.Word and t.spelling(source) in KEYWORDS_CONDITION: is_condition = true
    k = last + 1


func returnsResult(code: seq[string]): seq[int] =
  ## Locate each `return result` that hands back `result` of its routine, by zero-based line.
  ##   Line stays unread where routine binds its own `result` above it (`isBinding`).
  ##     Bare `return` and end of routine both hand back other one there.
  ##   Line stays unread in template and macro too, which return from routine that calls them.
  ##   Line stays unread in block of call that takes `result`, which can bind it (`isGiven`).
  ##   Routine opens on nearest line above, at smaller indent, that opens with its keyword.
  ##     Where none does, as for `let g = proc …`, whole text above line is read.
  ##   Cost: binding of block or routine beside line counts too, so `return result` stays there.
  ##   Cost: binding is unread that template injects with no `result` at its call.
  ##     It is unread too where call that takes `result` stands alone and opens no block.
  let lines = toSeq(0..code.high).filterIt(code[it].strip == RETURN_RESULT)
  if lines.len == 0: return
  let
    source = code.join("\n")
    tokens = source.tokens
    partners = tokens.partners
    names = toSeq(0..tokens.high).filterIt(tokens[it].isNameResult(source))
    bound = names.filterIt(tokens.isBinding(partners, it, code, source)).mapIt(tokens[it].line)
    starts = tokens.mapIt(it.line)
  for i in lines:
    var
      routine = 0
      is_own = true
    for n in code.openers(i):
      if code[n].wordFirst in KEYWORDS_ROUTINE:
        routine = n
        is_own = is_own and code[n].wordFirst notin KEYWORDS_EXPANDED
        break
      if isGiven(tokens, partners, starts.lowerBound(n), i, source): is_own = false
    if is_own and not bound.anyIt(it in routine..<i): result.add i


func checkReturns*(path: string, code: seq[string]): seq[Report] =
  ## Report `return result`, since bare `return` exits early with `result` (STYLE.md §5).
  for i in code.returnsResult:
    let
      c = code[i]
      (column, span) = c.placed(c.indentWidth, c.indentWidth + RETURN_RESULT.len)
    result.add initReport(
      path,
      i + 1,
      Rule.ReturnResult,
      "Bare `return` exits early with `result`, and routine ends on value " &
        "itself; got `return result`.",
      help = "write `return` alone to exit early, or end the routine on its value",
      column = column,
      span = span,
    )


func namesPragma(code: string): seq[string] =
  ## Read names inside every `{. .}` of code line: `{.borrow, used.}` gives `borrow`, `used`.
  var at = 0
  while true:
    let open = code.find("{.", at)
    if open < 0: break
    let close = code.find(".}", open + 2)
    if close < 0: break
    for p in code[open + 2 ..< close].split(','):
      let name = p.strip.split({':', ' ', '['})[0]
      if name.len > 0: result.add name
    at = close + 2


func checkPragmas(path: string; lines, code: seq[string]): seq[Report] =
  ## Report `{.used.}` without comment, and `{.push.}` over block holding no foreign binding (§2).
  for i, c in code:
    let s = c.strip
    if "used" in c.namesPragma and s != "{.used.}" and
        lines[i].find('#', c.strip(leading = false).len) < 0:
      result.add initReport(
        path,
        i + 1,
        Rule.ConsumerUsed,
        "`{.used.}` carries comment naming its consumer.",
        help = "name the consumer of the symbol in a comment after `{.used.}`",
      )
    if s.startsWith("{.push"):
      var
        j = i
        words: seq[string]  # Words among pragmas of block, push to pop.
      while j < code.len:
        words.add code[j].wordsPragma
        if j > i and code[j].strip.startsWith("{.pop"): break
        inc j
      if not words.anyIt(it.isWordAmong(MARKS_FOREIGN)):
        let (column, span) = c.placed(c.indentWidth, c.indentWidth + s.len)
        result.add initReport(
          path,
          i + 1,
          Rule.PushForeign,
          "`{.push.}` stands only over foreign bindings, which `{.pop.}` closes; got `" & s & "`.",
          help = "write each pragma on its declaration, and remove `{.push.}` and `{.pop.}`",
          column = column,
          span = span,
        )


func isUnderCondition(code: seq[string], i: int): bool =
  ## Decide whether nearest line enclosing line `i` opens condition.
  let indent = code[i].indentWidth
  var k = i - 1
  while k >= 0:
    if code[k].strip.len > 0 and code[k].indentWidth < indent:
      return code[k].wordFirst in CONDITIONS
    dec k


func isRandomImported(code: seq[string]): bool =
  ## Decide whether code imports `std/random`, alone or in bracket.
  for c in code:
    if c.startsWith(MARK_IMPORT) and
        ("std/random" in c or (c.startsWith("import std/[") and "random" in c.itemsBracket)):
      return true


func isSeeded(code: string): bool =
  ## Decide whether code seeds generator: `initRand(<seed>)`, or `randomize(<seed>)`.
  let at = code.find("randomize(")
  "initRand(" in code or (at >= 0 and at + 10 < code.len and code[at + 10] != ')')


func checkTests(
  path, source: string; lines, code: seq[string]; dialect: Dialect; nimble: string
): seq[Report] =
  ## Report faults of test file (§6, VIII.5).
  ##   Faults are unseeded random suite, stub lacking testament header, and `echo` of debug shape.
  ##   File outside `tests/` reports none.
  ##   Stub is module alone, since koch runs testament over `tests/t*.nim`.
  if not path.isFileTest(nimble): return
  if code.isRandomImported and not code.join("\n").isSeeded:
    result.add initReport(
      path,
      0,
      Rule.SeedRandom,
      "Suite seeds `std/random`, as `randomize(0)` does; got no seed.",
      help = "seed the generator once, as `randomize(0)` does",
    )
  if dialect == Dialect.Module and path.isStub(source, nimble) and
      source.find(HEADER_TESTAMENT) < 0:
    result.add initReport(
      path,
      0,
      Rule.HeaderStub,
      "Test stub carries testament header.",
      help = "open the stub with its testament header",
    )
  for i, c in code:
    if c.wordFirst == "echo" and '"' notin lines[i] and not code.isUnderCondition(i):
      let (column, span) = lines[i].placed(c.indentWidth, c.strip(leading = false).len)
      result.add initReport(
        path,
        i + 1,
        Rule.OutputDebug,
        "Test leaves no debug output; got `" & c.strip & "`.",
        help = "label the output, or print it only under a condition that fails",
        column = column,
        span = span,
      )


func warnDebug*(path, source, nimble: string): seq[Report] =
  ## Warn of build-time printer, echo of syntax tree and `debugEcho`, in any file (VIII.5).
  ##   Warn of `echo` at top level of library module too, which prints on each import (VIII.5).
  ##   `nimble` is nimble file nearest path.
  ##   No fix, since fix would change what code prints.
  let
    lines = source.splitLines
    code = source.codeOnly.splitLines
    is_program = code.anyIt(
      it.startsWith(GUARD_MAIN) or (it.indentWidth == 0 and "quit" in it.wordsCode)
    )
    is_library = path.endsWith(EXTENSIONS[Dialect.Module]) and not path.isFileTest(nimble) and
      not path.isFileTool(nimble) and not is_program
  for i, c in code:
    let
      words = c.wordsCode
      is_printer = words.anyIt(it in PRINTERS_BUILD)
      is_tree = words.anyIt(it in PRINTS) and words.anyIt(it in READINGS_TREE)
      is_top = is_library and c.indentWidth == 0 and c.wordFirst == "echo"
    if is_printer or is_tree or "debugEcho" in words or is_top:
      let (column, span) =
        lines[i].placed(lines[i].indentWidth, lines[i].strip(leading = false).len)
      result.add initReport(
        path,
        i + 1,
        Rule.OutputDebug,
        "Code leaves no debug output, which nothing reads; got `" & lines[i].strip & "`.",
        column = column,
        span = span,
      )


func checkIdioms*(
  path, source: string; dialect: Dialect = Dialect.Module; nimble = ""
): seq[Report] =
  ## Report Nim source breaking one-line idiom of STYLE.md or Article X.5.
  ##   Read idioms as static pass reads them: those fixers reach, then those none reaches.
  ##   Test file adds its own.
  ##   Script and package read idioms of any Nim code alone.
  ##   Module reads its own too: `strictFuncs`, import order and keys of stub.
  ##   `nimble` is nimble file nearest path, which says where tests and stubs lie.
  let
    lines = source.splitLines
    code = source.codeOnly.splitLines
    is_module = dialect == Dialect.Module
  if is_module:
    result.add checkStrictFuncs(path, lines, code)
    result.add checkImports(path, code)
  result.add checkBindings(path, code)
  result.add checkPragmas(path, lines, code)
  result.add checkReturns(path, code)
  if path.isFileTest(nimble):
    result.add checkTests(path, source, lines, code, dialect, nimble)
    if is_module: result.add checkKeysStub(path, source, nimble)


func isValued(code: openArray[string]; opener, i: int): bool =
  ## Decide whether body between lines `opener` and `i` can end on value once line `i` is gone.
  ##   Nim hands back value of last statement in place of `result`, as of discardable call.
  ##   It never does where body assigns `result = …`, alone or in block of `KEYWORDS_SPREAD`.
  ##   Statement that opens with keyword gives none, unless its last branch can (`KEYWORDS_VALUED`).
  ##   Cost: call on `result` is read as one that gives none, as `result.add x`.
  let indent = code[i].indentWidth
  var last = ""
  for n in opener + 1 ..< i:
    let c = code[n].strip
    if (c & " ").startsWith("result = "):
      var is_reached = true
      for head in code.openers(n):
        if head <= opener: break
        if code[head].wordFirst notin KEYWORDS_SPREAD: is_reached = false
      if is_reached: return false
    if c.len > 0 and code[n].indentWidth == indent and c[0] notin {')', ']', '}'}: last = c
  let word = last.wordFirst
  if word.isKeyword and ';' notin last: word in KEYWORDS_VALUED
  else: not word.isWordAmong(["result"])


func place(lines, code: seq[string]; i: int): PlaceReturn =
  ## Read where `return result` on line `i` stands, from line opening its block.
  ##   Opener is nearest code line above at smaller indent.
  ##   `:` opens branch.
  ##   `=` opens routine body where routine keyword stands on that line.
  ##     `=` opens it too where keyword stands on line opening signature that its `)` closes.
  ##   Any other opener is unread.
  let indent = code[i].indentWidth
  var opener = i - 1
  while opener >= 0 and (code[opener].strip.len == 0 or code[opener].indentWidth >= indent):
    dec opener
  if opener < 0: return PlaceReturn.Unread
  let head = code[opener].strip
  if head.endsWith(":"): return PlaceReturn.Early
  if not head.endsWith("="): return PlaceReturn.Unread
  var signature = opener
  if head.startsWith(")"):
    signature = opener - 1
    while signature >= 0 and
        (code[signature].strip.len == 0 or code[signature].indentWidth > code[opener].indentWidth):
      dec signature
  if signature < 0 or code[signature].wordFirst notin ROUTINES_RESULT:
    return PlaceReturn.Unread

  # Read what follows in body, and what ending line would leave behind.
  var after = i + 1
  while after < code.len and code[after].strip.len == 0: inc after
  if after < code.len and code[after].indentWidth >= indent: return PlaceReturn.Early
  let
    has_statement = (opener + 1 ..< i).toSeq.anyIt(code[it].strip.len > 0)
    has_comment = lines[i].strip != RETURN_RESULT
    is_after_comment = lines[i - 1].strip.len > 0 and code[i - 1].strip.len == 0
  if not has_statement or has_comment or is_after_comment: PlaceReturn.Unread
  elif isValued(code, opener, i): PlaceReturn.Early
  else: PlaceReturn.Ending


func fixReturnResult(path, source: string): Fix =
  ## Delete `return result` ending routine, and rewrite earlier one as bare `return`.
  ##   Both exit with same value, and STYLE.md §5 keeps `return` for early exit alone.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    returns = code.returnsResult
  var shaped: seq[string]
  for i, line in lines:
    let place = if i in returns: place(lines, code, i) else: PlaceReturn.Unread
    case place
    of PlaceReturn.Unread:
      shaped.add line
      result.origin.add i + 1
      continue
    of PlaceReturn.Ending:
      # Blank lines opening its paragraph go with it.
      while shaped.len > 0 and shaped[^1].len == 0:
        shaped.setLen(shaped.len - 1)
        result.origin.setLen(result.origin.len - 1)
    of PlaceReturn.Early:
      let at = code[i].find(RETURN_RESULT)
      shaped.add line[0 ..< at] & "return" & line[at + RETURN_RESULT.len .. ^1]
      result.origin.add i + 1
    result.fixed.add initReport(path, i + 1, Rule.ReturnResult)
  result.source = shaped.join("\n")
  if result.origin.len == lines.len: result.origin.setLen(0)


func bracketSorted(statement: string): string =
  ## Sort items of bracket into slots they held, so whitespace and commas stay in place.
  let
    open = statement.find('[')
    close = statement.rfind(']')
    slots = statement[open + 1 ..< close].split(',')
  var items = slots.mapIt(it.strip).filterIt(it.len > 0)
  items = items.sortedByIt(it.nameItem.keyDictionary)
  var
    k = 0
    filled: seq[string]
  for slot in slots:
    let core = slot.strip
    if core.len == 0:
      filled.add slot
      continue
    let lead = slot.len - slot.strip(leading = true, trailing = false).len
    filled.add slot[0 ..< lead] & items[k] & slot[lead + core.len .. ^1]
    inc k
  statement[0 .. open] & filled.join(",") & statement[close .. ^1]


func fixImports(path, source: string): Fix =
  ## Sort each bracket import out of order, then order each block of import lines by rank.
  var lines = source.split('\n')
  let code = source.codeOnly.split('\n')

  # Sort items in place, leaving bracket holding comment or wide result to hand.
  for span in code.spansImport:
    let items = span.target.itemsBracket
    if items == items.sortedByIt(it.keyDictionary): continue
    let statement = lines[span.first .. span.last].join("\n")
    if statement != code[span.first .. span.last].join("\n"): continue
    let lines_sorted = statement.bracketSorted.split('\n')
    if lines_sorted.countIt(it.isWide) > lines[span.first .. span.last].countIt(it.isWide):
      continue
    for k, line in lines_sorted: lines[span.first + k] = line
    result.fixed.add initReport(path, span.first + 1, Rule.ImportBracket)

  # Reorder each block of adjacent import statements by rank, stable within rank.
  let spans = code.spansImport
  var i = 0
  while i < spans.len:
    var j = i
    while j + 1 < spans.len and spans[j + 1].first == spans[j].last + 1: inc j
    let
      spans_block = spans[i .. j]
      ranked = spans_block.sortedByIt(it.target.rankImport)
    if ranked != spans_block:
      var
        rank = -1
        reordered: seq[string]
      for span in spans_block:
        let r = span.target.rankImport
        if r < rank:
          result.fixed.add initReport(path, span.first + 1, Rule.RankImport)
        rank = max(rank, r)
      for span in ranked: reordered.add lines[span.first .. span.last]
      for k, line in reordered: lines[spans[i].first + k] = line
    i = j + 1
  result.source = lines.join("\n")


func partsImport(target: string): tuple[prefix: string, items: seq[string]] =
  ## Split import target into directory and items.
  ##   `std/os` gives `std/` and `os`.
  ##   `./[a, b {.all.}]` gives `./` and both items, pragma kept.
  ##   Result is empty where target names no directory, or holds `except`, `as` or second target.
  ##   Result is empty too where item carries pragma but `{.all.}`, or `;` ends statement.
  if ';' in target: return
  let open = target.find('[')
  var prefix, body: string
  if open >= 0:
    if not target.endsWith("]"): return
    (prefix, body) = (target[0 ..< open], target[open + 1 ..< target.high])
  else:
    let
      path = target.nameItem
      slash = path.rfind('/')
    if slash < 0 or ',' in target: return
    (prefix, body) = (path[0 .. slash], path[slash + 1 .. ^1] & target[path.len .. ^1])
  if not prefix.endsWith("/") or ',' in prefix or ' ' in prefix: return
  for item in body.split(','):
    let core = item.strip
    if core.len == 0: continue
    let rest = core[core.nameItem.len .. ^1].strip
    if '/' in core.nameItem or (rest.len > 0 and rest != PRAGMA_ALL): return
    result.items.add core
  if result.items.len > 0: result.prefix = prefix


func consolidations(lines, code: seq[string]): seq[Consolidation] =
  ## Find each set of adjacent imports of one directory, and each bracket of one module.
  ##   Imports are read in blocks of adjacent statements, as rank reads them.
  ##   Statement spanning lines, or holding comment or string, stays apart.
  let spans = code.spansImport
  var i = 0
  while i < spans.len:
    var j = i
    while j + 1 < spans.len and spans[j + 1].first == spans[j].last + 1: inc j
    var prefixes: seq[string]
    for span in spans[i .. j]:
      if span.first != span.last or lines[span.first] != code[span.first]: continue
      let (prefix, items) = span.target.partsImport
      if prefix.len == 0: continue
      let at = prefixes.find(prefix)
      if at < 0:
        prefixes.add prefix
        result.add Consolidation(lines: @[span.first], prefix: prefix, items: items)
      else:
        let k = result.len - prefixes.len + at
        result[k].lines.add span.first
        for item in items:
          if item notin result[k].items: result[k].items.add item
    i = j + 1

  # Keep those whose statement changes and fits its line.
  result = result.filterIt(it.lines.len > 1 or (it.items.len == 1 and '[' in lines[it.lines[0]]))
  for c in result.mitems:
    c.items = c.items.sortedByIt(it.nameItem.keyDictionary)
    c.statement = MARK_IMPORT & c.prefix &
      (if c.items.len == 1: c.items[0] else: "[" & c.items.join(", ") & "]")
  result = result.filterIt(not it.statement.isWide)


func rule(c: Consolidation): Rule =
  ## Read rule of consolidation.
  ##   Imports of one directory merge (X.5), or bracket of one module drops (STYLE.md §5).
  ##   Two articles state two rewrites.
  if c.lines.len > 1: Rule.BracketsImport else: Rule.BracketModule


func checkBracketsImport*(path, source: string): seq[Report] =
  ## Report adjacent imports of one directory standing apart (X.5).
  ##   Report bracket of one module too (STYLE.md §5).
  ##   Report each under rule of its own.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  for c in consolidations(source.split('\n'), source.codeOnly.split('\n')):
    let message =
      if c.lines.len > 1:
        "Imports of one directory share one bracket; got `" & c.prefix & "` in `" &
          $c.lines.len & "` statements."
      else: "Bracket of one module drops its bracket; got `" & c.prefix & "[" & c.items[0] & "]`."
    let help =
      if c.lines.len > 1: "join the imports of the directory into one bracket"
      else: "drop the bracket of the one module"
    result.add initReport(
      path, c.lines[0] + 1, c.rule, message, expected = some(c.statement), help = help
    )


func fixConsolidations(path, source: string): Fix =
  ## Merge each set of adjacent imports of one directory into one bracket, at first one's line.
  ##   Bracket of one module drops its bracket.
  let
    lines = source.split('\n')
    found = consolidations(lines, source.codeOnly.split('\n'))
  var
    shaped: seq[string]
    dropped: seq[int]
  for c in found:
    dropped.add c.lines[1 .. ^1]
    result.fixed.add initReport(path, c.lines[0] + 1, c.rule)
  for i, line in lines:
    if i in dropped: continue
    var statement = line
    for c in found:
      if c.lines[0] == i: statement = c.statement
    shaped.add statement
    result.origin.add i + 1
  result.source = shaped.join("\n")
  if dropped.len == 0: result.origin.setLen(0)


func depth(code: string): int =
  ## Count brackets code line opens and leaves open; negative where it closes more.
  for c in code:
    if c in OPENERS: inc result
    elif c in CLOSERS: dec result


func isSeparated(code: openArray[string]): bool =
  ## Decide whether `;` stands in lines of code outside each bracket, so it ends statement.
  var depth = 0
  for line in code:
    for c in line:
      if c in OPENERS: inc depth
      elif c in CLOSERS: dec depth
      elif c == ';' and depth == 0: return true


func continuation(run: RunBinding; lines, code: seq[string]): int =
  ## Find last line continuing run's last binding: open bracket, deeper indent, doc under it.
  ##   Blank line counts only where line after it continues too.
  result = run.last
  var
    depth = code[run.last].depth
    i = run.last + 1
  while i < lines.len:
    let
      is_code = code[i].strip.len > 0
      is_text = lines[i].strip.len > 0
    if depth > 0 or (is_code and code[i].indentWidth > run.indent) or
        (not is_code and is_text and lines[i].indentWidth > run.indent):
      depth += code[i].depth
      result = i
      inc i
    elif not is_text: inc i
    else: break


func fixBindings(path, source: string): Fix =
  ## Rewrite each run of single bindings as one keyword over bindings indented two spaces.
  ##   Last run goes first.
  ##     Run nested in continuation of earlier one is then rewritten before that continuation moves.
  ##     Every earlier run keeps its lines.
  result.source = source
  let runs = source.codeOnly.split('\n').runsBinding
  var origin = toSeq(1 .. source.count('\n') + 1)
  for run in runs.reversed:
    let
      lines = result.source.split('\n')
      code = result.source.codeOnly.split('\n')
      kept = result.source.codeAndComments.split('\n')
      last = run.continuation(lines, code)
      margin = ' '.repeat(run.indent)
    var shaped = @[margin & run.keyword]
    for k in run.first .. run.last:
      let binding = lines[k][run.indent + run.keyword.len .. ^1].strip(trailing = false)
      shaped.add margin & "  " & binding
    for k in run.last + 1 .. last:
      shaped.add(if lines[k].len == 0: "" else: "  " & lines[k])

    # Leave run to hand where its lines hold long string or `;`, or reshaping makes line wide.
    #   Section takes no `;` after binding, and one before next keyword would hide it.
    var is_string_long = false
    for k in run.first .. last:
      let at = lines[k].find(STRING_LONG)
      if at >= 0 and kept[k][at] == ' ': is_string_long = true
    let is_widened = shaped.countIt(it.isWide) > lines[run.first .. last].countIt(it.isWide)
    if is_string_long or is_widened or code[run.first..last].isSeparated: continue
    result.source = (lines[0 ..< run.first] & shaped & lines[last + 1 .. ^1]).join("\n")
    origin = origin[0 ..< run.first] & @[0] & origin[run.first .. ^1]  # Keyword line inserted.
    result.fixed.insert(initReport(path, run.first + 1, Rule.BindingsSingle), 0)
  if result.fixed.len > 0: result.origin = origin


func isDirective(code: string): bool =
  ## Decide whether line of code is directive of module: one whole pragma, and nothing after it.
  ##   `{.push.}` opens body of foreign bindings, so it is none.
  ##   Neither is pragma that heads block, `{.warning[X]: on.}:`, nor one that runs past its line.
  let close = code.find(".}")
  code.startsWith("{.") and not code.startsWith("{.push") and close >= 0 and
      code[close + 2 .. ^1].strip.len == 0


func fixStrictFuncs(path, source: string): Fix =
  ## Insert missing `strictFuncs` where X.6 puts directives, one blank line on each side.
  ##   Move one standing after first import there, as check reads it.
  ##   Doc of first line of code, i.e. run of `#` lines directly above it, stays there.
  ##     So directive goes above doc.
  ##   Line moved takes blank lines above it along where blank lines stand below it too.
  ##     So code after it keeps blank lines it had.
  ##   Module whose first line of code is indented stays, since no line at margin fits above it.
  result.source = source
  var
    lines = source.split('\n')
    origin = toSeq(1 .. lines.len)
    reported = 0
  let present = lines.find(STRICT_FUNCS)
  if present >= 0:
    let import_at = source.codeOnly.split('\n').importFirst
    if import_at.isNone or present < import_at.get: return
    var first = present
    if present + 1 < lines.len and lines[present + 1].len == 0:
      while first > 0 and lines[first - 1].len == 0: dec first
    lines = lines[0 ..< first] & lines[present + 1 .. ^1]
    origin = origin[0 ..< first] & origin[present + 1 .. ^1]
    reported = present + 1
  let code = lines.join("\n").codeOnly.split('\n')
  var at = -1
  for i, c in code:
    # Skip text, directives and testament header.
    if c.strip.len == 0 or c.isDirective or lines[i].startsWith(HEADER_TESTAMENT): continue
    at = i
    break
  if at >= 0 and code[at].startsWith(' '): return

  # Cut before that line; module without code takes directive after its last line of text.
  var cut = at
  if at < 0:
    cut = lines.len
    while cut > 0 and lines[cut - 1].len == 0: dec cut
  elif at > 0:
    # Run of `#` lines directly above, under blank line or file start, is its doc (VI.9).
    #   Shebang, source filter and fence marker keep their own lines, so none joins run.
    var first = at
    while first > 0 and lines[first - 1].startsWith('#') and
        not ["##", "#!", "#?"].anyIt(lines[first - 1].startsWith(it)):
      dec first
    if first < at and (first == 0 or lines[first - 1].len == 0): cut = first
  var inserted: seq[string]
  if cut > 0 and lines[cut - 1].len > 0: inserted.add ""
  inserted.add STRICT_FUNCS
  if at >= 0 or cut == lines.len: inserted.add ""
  result.source = (lines[0 ..< cut] & inserted & lines[cut .. ^1]).join("\n")
  result.origin = origin[0 ..< cut] & inserted.mapIt(0) & origin[cut .. ^1]
  result.fixed.add initReport(path, reported, Rule.StrictFuncs)


func isIncluding(source: string): bool =
  ## Decide whether module includes file at top level, so both compile as one module.
  source.codeOnly.splitLines.anyIt(it.startsWith("include "))


func profiler(path, source, nimble: string): Profiler =
  ## Read profiler import of module: forms joined onto one line, presence, and pragma it goes
  ##     after.
  ##   Module opens with header docs, notes and testament header.
  ##   Pragma lines after them, with blank lines between, are its directives (X.6).
  ##     Import goes after last one.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    header = source.linesHeader
  result.anchor = -1
  result.is_entry = (path.isStub(source, nimble) and not source.isIncluding) or
      path.isUmbrella(nimble)
  for i, line in lines:
    if code[i].strip.len == 0: continue
    if line.startsWith(GUARD_MAIN): result.is_entry = true
    if line == GUARD_PROFILER and i + 1 < lines.len and lines[i + 1].strip == MODULE_PROFILER and
        lines[i + 1].indentWidth > 0:
      result.is_present = true
    if line == IMPORT_PROFILER_JOINED:
      result.is_present = true
      result.lines_joined.add i

  # Find last pragma line of directives opening module, past docs, notes and testament header.
  var is_opening = true
  for i, line in lines:
    if not is_opening: break
    if code[i].strip.len == 0 or i in header or line.startsWith(HEADER_TESTAMENT): continue
    if code[i].isDirective: result.anchor = i
    else: is_opening = false


func checkProfiler*(path, source: string; nimble = ""): seq[Report] =
  ## Report profiler import joined onto one line (STYLE.md §3).
  ##   Report entry module, umbrella or stub lacking it too (STYLE.md §3).
  ##   `nimble` is nimble file nearest path, which says where they lie.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  let profiler = profiler(path, source, nimble)
  for i in profiler.lines_joined:
    result.add initReport(
      path,
      i + 1,
      Rule.ImportProfiler,
      "Profiler import stands on two lines, `" & MODULE_PROFILER & "` under `" & GUARD_PROFILER &
        "`; got `1` line.",
      expected = some("2"),
      help = "put `" & MODULE_PROFILER & "` on its own line, under `" & GUARD_PROFILER & "`",
    )
  if profiler.is_entry and not profiler.is_present:
    result.add initReport(
      path,
      0,
      Rule.ImportProfiler,
      "Entry module, library umbrella and stub that includes no suite import profiler right " &
        "after pragmas.",
      help = "put `" & GUARD_PROFILER & "` right after the pragmas, and `" & MODULE_PROFILER &
        "` on its own line under it",
    )


func fixProfiler(path, source, nimble: string): Fix =
  ## Split each profiler import joined onto one line into two lines.
  ##   Insert one after module's last opening pragma, where entry module, umbrella or stub lacks it.
  ##   Module without such pragma stays.
  ##   Both lines of split import trace to line it was joined on.
  let profiler = profiler(path, source, nimble)
  result.source = source
  if profiler.lines_joined.len == 0 and (profiler.is_present or not profiler.is_entry or
      profiler.anchor < 0):
    return
  let
    lines = source.split('\n')
    lines_import = IMPORT_PROFILER.split('\n')
  var shaped: seq[string]
  for i, line in lines:
    if i in profiler.lines_joined:
      shaped.add lines_import
      result.origin.add [i + 1, i + 1]
    else:
      shaped.add line
      result.origin.add i + 1
    if i == profiler.anchor and not profiler.is_present:
      shaped.add @[""] & lines_import
      result.origin.add [0, 0, 0]
      if i + 1 < lines.len and lines[i + 1].strip.len > 0:
        shaped.add ""
        result.origin.add 0
  result.source = shaped.join("\n")
  for i in profiler.lines_joined: result.fixed.add initReport(path, i + 1, Rule.ImportProfiler)
  if not profiler.is_present: result.fixed.add initReport(path, 0, Rule.ImportProfiler)


func fixKeysStub(path, source, nimble: string): Fix =
  ## Cut `-r` from stub's `cmd`, and delete line of `batchable` or `joinable`, as check reads them.
  let found = keysStub(path, source, nimble)
  result.source = source
  if found.len == 0: return
  var
    lines = source.split('\n')
    dropped: seq[int]
  for stub in found.reversed:
    if stub.first < 0: dropped.add stub.line
    else: lines[stub.line] = lines[stub.line][0 ..< stub.first] & lines[stub.line][stub.after .. ^1]
  var shaped: seq[string]
  for i, line in lines:
    if i in dropped: continue
    shaped.add line
    result.origin.add i + 1
  result.source = shaped.join("\n")
  if dropped.len == 0: result.origin.setLen(0)
  for stub in found: result.fixed.add initReport(path, stub.line + 1, Rule.KeysStub)


func disorders(source: string): seq[Disorder] =
  ## Find each list out of dictionary order.
  ##   List is pragma list of declaration, `export` list or names of `from … import`.
  ##   Pragma list holds bare pragmas first, then pragmas with argument.
  ##   List on one line alone is read.
  ##   Pragma statement opening line (`{.push.}`, `{.pop.}`, `{.emit.}`, `{.experimental.}`) stays.
  ##   List holding user pragma or `except` stays too.
  let
    tokens = source.tokens
    partners = tokens.partners
  for k, t in tokens:
    let
      is_line_first = k == 0 or tokens[k - 1].lineLast(source) < t.line
      is_pragma = t.spelling(source) == "{."
    var
      spans: seq[(int, int)]
      first = k + 1
      stop = -1
    if is_pragma and not is_line_first and partners[k] > k and tokens[partners[k]].line == t.line:
      stop = partners[k]
    elif t.spelling(source) in ["export", "from"] and is_line_first:
      stop = k + 1
      while stop < tokens.len and tokens[stop].line == t.line and
          tokens[stop].kind != KindToken.Comment:
        inc stop
      if tokens[stop - 1].kind == KindToken.Comma: continue
      if t.spelling(source) == "from":
        while first < stop and tokens[first].spelling(source) != "import": inc first
        inc first
    else: continue

    # Split items at commas outside nested brackets.
    var m = first
    while m < stop:
      let opening = m
      while m < stop and tokens[m].kind != KindToken.Comma:
        if tokens[m].kind == KindToken.Open and partners[m] > m: m = partners[m]
        inc m
      spans.add (opening, m - 1)
      inc m
    let names = spans.mapIt(tokens[it[0]].spelling(source))
    if spans.len < 2 or spans.anyIt(it[1] < it[0]): continue
    if is_pragma:
      if names.anyIt(it.toLowerAscii.replace("_", "") notin PRAGMAS_BUILT_IN): continue
    elif toSeq(k ..< stop).anyIt(tokens[it].spelling(source) == "except"): continue

    # Sort item texts into slots they held: bare pragma before one with argument, then by name.
    let
      texts = spans.mapIt(source[tokens[it[0]].first ..< tokens[it[1]].after])
      keys = if is_pragma: names else: texts
      order = toSeq(0 ..< texts.len).sortedByIt(
        (is_pragma and spans[it][1] > spans[it][0], keys[it].keyDictionary, it),
      )
    if order == toSeq(0 ..< texts.len): continue
    var sorted = texts[order[0]]
    for i in 1 ..< spans.len:
      sorted.add source[tokens[spans[i - 1][1]].after ..< tokens[spans[i][0]].first]
      sorted.add texts[order[i]]
    result.add Disorder(
      line: t.line,
      first: tokens[spans[0][0]].first,
      after: tokens[spans[^1][1]].after,
      sorted: sorted,
      got: names.join(", "),
    )


func checkLists*(path, source: string): seq[Report] =
  ## Report list out of dictionary order, bare pragmas first (X.10).
  ##   List is pragma list of declaration, `export` list or names of `from … import`.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  for d in source.disorders:
    let (column, span) = source.placedIn(d.first, d.after)
    result.add initReport(
      path,
      d.line + 1,
      Rule.ListUnordered,
      "List language leaves unordered is alphabetised, bare pragmas first; got `" & d.got & "`.",
      expected = some(d.sorted),
      help = "sort the list, bare pragmas first",
      column = column,
      span = span,
    )


func fixLists(path, source: string): Fix =
  ## Alphabetise each list check reports, last first, so earlier offsets hold; width is kept.
  let found = source.disorders
  result.source = source
  for d in found.reversed:
    result.source = result.source[0 ..< d.first] & d.sorted & result.source[d.after .. ^1]
  for d in found: result.fixed.add initReport(path, d.line + 1, Rule.ListUnordered)


const STEPS_IDIOM: array[8, Step] = [
  guarded(fixReturnResult),
  placing(fixKeysStub),
  guarded(fixImports),
  guarded(fixConsolidations),
  guarded(fixBindings),
  guarded(fixStrictFuncs),
  placing(fixProfiler),
  guarded(fixLists),
]
  ## List idiom fixers in order they run.
  ##   Brackets merge after rank orders blocks, so merged statement takes first rank's place.
  ##   Profiler import goes after pragma `strictFuncs` fixer places.
  ##   Stub keys and profiler import read nimble file nearest file.


func stepsIdiom*(dialect: Dialect): seq[Step] =
  ## List steps of idiom fixers dialect takes, in order they run.
  ##   Module takes each.
  ##   Script and package take those whose check reads any Nim code (`checkIdioms`).
  ##     I.e. return and bindings.
  if dialect == Dialect.Module: @STEPS_IDIOM
  else: @[guarded(fixReturnResult), guarded(fixBindings)]


func fixIdioms*(path, source: string; nimble = ""): Fix =
  ## Rewrite Nim source so each idiom with one mechanical fix holds; report each rewrite.
  ##   `chain` traces each report through lines earlier fixers moved, to source as given.
  ##   `nimble` is nimble file nearest path, which says where stubs and umbrella lie.
  result.source = source
  for step in STEPS_IDIOM:
    result = result.chain(step.run(path, result.source, EVERY, nimble = nimble))
