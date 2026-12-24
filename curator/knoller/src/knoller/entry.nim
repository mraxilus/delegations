## Move body of entry block into `proc main`, so block holds no binding (Article V.10).
##   `fixBlockEntry` moves body of entry block into `proc main` above it, doc `TODO: Document.`
##       (VI.1).
##     It leaves block calling `main()`; body keeps lines and indent.
##   `blockEntry` refuses block routine would read otherwise:
##     - guard beyond `isMainModule`, which would compile body where guard fails;
##     - `{.global.}`, `{.threadvar.}` or foreign pragma;
##     - statement or export marker module level holds alone, at any depth;
##     - calling convention other than closure, whose routine captures no local;
##     - routine of block taking parameter, which generic of other module may read;
##     - name that code below block reads, or `include` there, whose text is unread;
##     - `quit` with value at block's own indent, whose code `quit main()` would carry;
##     - `main` named already.
##
##   Rejected: `proc main` inside block, which V.10 allows.
##     STYLE.md §1 and every program of tree put it at module level, and block then holds one call.
##   Cost: value bound in moved block lives on stack, not in static storage.
##     Large array there can overflow stack, which `nim check` never reads.
##   Cost: routine that reads binding becomes closure, which parameter of other convention refuses.
##     Build shows it, and `nim check` does not.
##   Cost: calling convention refuses block though its routine reads no binding.
##   Cost: value of block is destroyed where `main` ends, not where program does.
##     So `=destroy` prints earlier, and pointer to value reads freed stack below block.
##   Cost: generic that reads name of block by `mixin`, with no argument of routine there, reads
##       other name once block moves.
##   Cost: name that template or macro binds in block is unread, as is `module.name` in it.
##     Build fails where code reads either.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils]
import ./[declared, reports, tokens, views]


const  #  Spell parts of entry block, and list what may stand at module level.
  GUARD_MAIN* = "when isMainModule:"  ## Open block making module entry of program (STYLE.md §1).
  PRAGMAS_MODULE = @MARKS_FOREIGN & @["global", "threadvar"]
    ## List pragmas binding name at module level alone, or across foreign boundary
    ##     (`MARKS_FOREIGN`), never in routine.
  KEYWORDS_MODULE = ["converter", "export", "from", "import", "include", "method", "using"]
    ## List keywords opening statement module level holds alone.
    ##   Also list keywords bringing what routine may not hold.
    ##     `include` is one, as it brings exported declarations.
  CONVENTIONS = [
    "cdecl", "fastcall", "inline", "nimcall", "noconv", "safecall", "stdcall", "syscall",
    "thiscall", "thread",
  ]
    ## List pragmas whose routine reads global, and captures no local of `main`.
    ##   Each names calling convention but `thread`, whose routine `createThread` takes so too.
  ROUTINE_ENTRY* = "main"  ## Name routine entry block calls (V.10).
  HELP_ENTRY = "move the code that binds into `proc main`"
    ## Tell what reader does about binding of entry block, before why fix refuses it where it does.


type  #  Define entry block, and bindings that it holds.
  BlockEntry* = object
    ## Define entry block of module, bindings it holds, and why fix cannot move its body (V.10).
    head: int  ## Locate `when isMainModule:` by zero-based line; `-1` where none is read.
    first: int  ## Locate zero-based first line of body, leading blank lines left out.
    last: int
      ## Locate zero-based last line of body; comment opening line below it stays below block.
    indent: int  ## Count indent of body's first line of code.
    bindings*: seq[(int, string)]  ## List one-based line and name of each binding block holds.
    refusal*: string  ## Say why fix leaves block to hand; empty where body moves into `proc main`.


func blockEntry*(source: string): BlockEntry =
  ## Read entry block of module, each binding it holds, and why fix cannot move its body.
  ##   Body cannot move into `proc main` (V.10) where any of these holds:
  ##     - more than one block;
  ##     - guard beyond `isMainModule`;
  ##     - pragma or statement no routine holds;
  ##     - export marker;
  ##     - `quit` with value at block's own indent;
  ##     - calling convention that captures no local (`CONVENTIONS`);
  ##     - routine declared in block with parameter, which generic reads at module level alone;
  ##     - name declared in block that code below it reads, or `include` below it;
  ##     - `main` taken.
  ##   Block binding nothing reads no refusal, since nothing moves.
  result.head = -1
  let declared = source.declarations
  for d in declared:
    if d.kind == KindName.Binding and d.reach == Reach.Entry: result.bindings.add (d.line, d.name)
  if result.bindings.len == 0: return
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    tokens = source.tokens
    partners = tokens.partners
    starts = source.lineStarts
  var heads: seq[int]
  for i, line in code:
    if line.indentWidth == 0 and line.identifierAt(0) == "when" and "isMainModule" in line:
      heads.add i
  if heads.len != 1:
    result.refusal = "module holds `" & $heads.len & "` entry blocks"
    return
  result.head = heads[0]
  if code[result.head].strip != GUARD_MAIN:
    result.refusal = "`" & code[result.head].strip & "` guards more than `isMainModule`"
    return

  # Body runs to first line of code at indent 0; comment opening its line there stays below.
  var stop = result.head + 1
  while stop < code.len and (code[stop].strip.len == 0 or code[stop].indentWidth > 0): inc stop
  result.first = result.head + 1
  while lines[result.first].strip.len == 0: inc result.first
  for t in tokens:
    if t.line <= result.head or t.line >= stop: continue
    if t.kind == KindToken.Comment and t.first == starts[t.line]: continue
    result.last = max(result.last, t.lineLast(source))
  for i in result.first .. result.last:
    if code[i].strip.len == 0: continue
    result.indent = code[i].indentWidth
    break

  # Refuse what routine cannot hold, or would read otherwise than block.
  let conventions = @CONVENTIONS & code.pragmasNaming(CONVENTIONS)
  for k, t in tokens:
    if t.line < result.first or t.line > result.last: continue
    if t.kind == KindToken.Open and t.spelling(source) == "{." and partners[k] > k:
      for m in k + 1 ..< partners[k]:
        let word = tokens[m].spelling(source)
        if tokens[m].kind == KindToken.Word and word.isWordAmong(PRAGMAS_MODULE):
          result.refusal = "`{." & word & ".}` binds at module level alone"
          return
        if tokens[m].kind == KindToken.Word and word.isWordAmong(conventions):
          result.refusal = "routine under `{." & word & ".}` captures no local of `main`"
          return
    let is_marker = t.kind == KindToken.Operator and t.spelling(source) == "*" and k > 0 and
      tokens[k - 1].kind == KindToken.Word and tokens[k - 1].after == t.first
    if is_marker:
      result.refusal = "export marker of `" & tokens[k - 1].spelling(source) &
        "` stands at module level alone"
      return
  for i in result.first .. result.last:
    if code[i].strip.len == 0: continue
    let
      word = code[i].identifierAt(0)
      rest = code[i].strip[word.len .. ^1].strip
    if word in KEYWORDS_MODULE:
      result.refusal = "`" & word & "` stands at module level alone"
      return
    if code[i].indentWidth == result.indent and word == "quit" and rest notin ["", "()"]:
      result.refusal = "`quit` at block's own indent returns value, which `quit main()` would carry"
      return

  # Refuse block whose names code outside it reads, once each stands in `main`.
  let bodied = source.linesBodied  # Routine opens body, and entry block and `when` open none.
  for d in declared:
    let i = d.line - 1
    if i notin result.first..result.last: continue
    let is_shared = d.kind in {KindName.Routine, KindName.Type, KindName.Member} and not bodied[i]
    if d.reach != Reach.Entry and not is_shared: continue
    let used = tokens.filterIt(
      it.kind in {KindToken.Word, KindToken.Quoted} and
      it.spelling(source).strip(chars = {'`'}).identity == d.name.identity
    ).mapIt(it.line) & source.linesInterpolated(d.name, should_read_all = true)
    if used.anyIt(it > result.last):
      result.refusal = "code below block reads `" & d.name & "`"
      return
  for i in result.last + 1 .. code.high:
    if code[i].identifierAt(0) == "include":
      result.refusal = "code that `include` brings below block may read its names"
      return
  for head in source.heads:
    let i = head.line - 1
    if i notin result.first..result.last or bodied[i] or head.parameters.strip.len == 0: continue
    result.refusal = "generic reads routine `" & head.name & "` at module level alone"
    return
  for t in tokens:
    if t.kind == KindToken.Word and t.spelling(source).identity == ROUTINE_ENTRY:
      result.refusal = "`" & t.spelling(source) & "` stands in module already"
      return


func checkBlockEntry*(path, source: string): seq[Report] =
  ## Report each binding entry block holds, its case unjudged (V.10).
  ##   Fix moves block that `blockEntry` refuses none (#1127).
  ##     So finding after fix is block fix refuses, and its help says why.
  let
    entry = source.blockEntry
    help =
      if entry.refusal.len == 0: HELP_ENTRY
      else: HELP_ENTRY & " by hand, since " & entry.refusal
  for (line, name) in entry.bindings:
    result.add initReport(
      path, line, Rule.BlockEntry, "Entry block holds no binding; got `" & name & "`.", help = help
    )


func fixBlockEntry*(path, source: string): Fix =
  ## Move body of entry block into `proc main` above block (V.10).
  ##   Document `proc main` `TODO: Document.` (VI.1), and leave block calling `main()` (V.10).
  ##   Block whose move `blockEntry` refuses stays.
  ##   Body keeps its lines and indent, since block and routine indent body alike.
  let entry = source.blockEntry
  result.source = source
  if entry.bindings.len == 0 or entry.refusal.len > 0: return
  let
    lines = source.split('\n')
    margin = ' '.repeat(entry.indent)
  var shaped: seq[string]

  template keep(i: int) =
    shaped.add lines[i]
    result.origin.add i + 1

  template insert(line: string) =
    shaped.add line
    result.origin.add 0

  for i in 0 ..< entry.head: keep(i)
  insert "proc " & ROUTINE_ENTRY & "() ="
  insert margin & "## TODO: Document."
  for i in entry.first .. entry.last: keep(i)
  insert ""
  insert ""
  keep(entry.head)
  insert margin & ROUTINE_ENTRY & "()"
  for i in entry.last + 1 ..< lines.len: keep(i)
  result.source = shaped.join("\n")
  for (line, _) in entry.bindings: result.fixed.add initReport(path, line, Rule.BlockEntry)
