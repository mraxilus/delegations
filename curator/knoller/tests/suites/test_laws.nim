## Hold each fixer to one law: text it writes reads as same tree as text it was given.
##   Suite of each rule compares fixed text with text written by hand, which shows no tree.
##     So fault nobody thought of passes there, and corpus here is text nobody chose.
##   Law runs each step of chain alone (`steps` of `chain.nim`), over module as given.
##     So step added to chain is under law with no line here.
##   Rule of `RULES_MOVING` moves tree on purpose, as one ordering imports does.
##     Its text holds weaker law: parser reads it.
##   Tree reads `a.f(b)` as `f(a, b)`, and group of one item as item (`spell`).
##     So rule choosing between such forms holds full law.
##   Corpus is `lib/pure` and `lib/std` beside compiler that builds suite.
##     Parser is that compiler's own, so corpus and its grammar are of one release.
##     Corpus does not cover module past `BYTES_MAX`, or fence, or type of value.
##       Steps read no answer of parser and no name of package here, so those that need them rest.
##   Rejected: tree of `std/macros`, which prover reads (`proofs.nim`).
##     Virtual machine of compiler would read each text, where linked parser runs as machine code.
##   Cost: suite links parser of compiler, found beside it at build (`importParser`).
##     Alone it takes 10 s to build and 10 s to run on 4 cores, beside `koch check` (2026-12-24).

{.experimental: "strictFuncs".}

import std/[algorithm, macros, os, sequtils, strutils, unittest]
import ../../src/knoller/[pools, reports, rules]
from ../../src/knoller/chain {.all.} import steps


macro importParser(): untyped =
  ## Import modules of compiler that parse, from release that builds suite.
  ##   Path is absolute, since no configuration of that release names folder of its compiler.
  let directory = getCurrentCompilerExe().parentDir.parentDir / "compiler"
  result = newStmtList()
  for name in ["ast", "idents", "lineinfos", "options", "parser"]:
    result.add nnkImportStmt.newTree(newLit(directory / name))


importParser()


type Tally = object  ## Define what law read of one module.
  is_read: bool  ## Tell whether parser reads module as given.
  changes: int  ## Count steps that changed module.
  broken: seq[string]  ## Name each step whose text breaks law, by its rules and its module.

const  #  Locate corpus, and bound what law reads of it.
  LIBRARY = getCurrentCompilerExe().parentDir.parentDir / "lib"
    ## Locate standard library beside compiler that builds suite.
  FOLDERS = ["pure", "std"]  ## Name folders of library law reads.
  BYTES_MAX = 40_000  ## Bound size of module law reads.
  MODULES_MIN = 150  ## Bound modules law reads from below; it reads 162 of 2.4.4.
  CHANGES_MIN = 1_700  ## Bound texts steps write from below; they write 1,819 on 2.4.4.
  RULES_MOVING = {
    Rule.BlockEntry, Rule.ValueMessage, Rule.BracesInterpolation, Rule.EchoMessage,
    Rule.ReturnResult, Rule.ImportBracket, Rule.RankImport, Rule.BracketsImport,
    Rule.BracketModule, Rule.StrictFuncs, Rule.ImportProfiler, Rule.KeysStub,
    Rule.FamilyCompileTime, Rule.StaticWhen, Rule.ListUnordered, Rule.BlockConfiguration,
    Rule.DefaultLiteral,
  }
    ## List rules whose fix writes other tree on purpose, so only parser's reading holds there.
  KNOWN = [
    # Block doc `##[` reads as line comment (K1 of #1549).
    "trailing-comment pure/base64.nim",
    "trailing-comment pure/options.nim",
    "trailing-comment pure/parsecfg.nim",
    "trailing-comment pure/parsexml.nim",
    "trailing-comment pure/strformat.nim",
    "trailing-comment pure/strscans.nim",
    "trailing-comment pure/terminal.nim",
    "trailing-comment std/importutils.nim",
    "trailing-comment std/jsonutils.nim",
    "trailing-comment std/monotimes.nim",
    "trailing-comment std/private/gitutils.nim",
    "trailing-comment std/private/globs.nim",
    "trailing-comment std/private/since.nim",
    "trailing-comment std/typedthreads.nim",
    "trailing-comment std/vmutils.nim",
    # Operator after type keyword or pragma reads as prefix operator (K17 of #1549).
    "expression-spacing pure/concurrency/atomics.nim",
    "expression-spacing pure/options.nim",
    "expression-spacing pure/sugar.nim",
    "expression-spacing std/genasts.nim",
    # Placeholder stands inside brackets of body that runs on (K20 of #1549).
    "missing-doc pure/algorithm.nim",
    "missing-doc pure/unittest.nim",
    "missing-doc std/typedthreads.nim",
  ]
    ## Name each step and module whose fault is known, and waits for repair of its fixer.
    ##   Entry goes with fault it names.

var ERRORS {.threadvar.}: int
  ## Count errors of parser in one text, since its handler is plain procedure that holds no state.


proc spell(n: PNode, text: var string) =
  ## Write tree as text, comments and lines aside.
  ##   Two forms of each kind here read same in language, and parser alone tells them apart:
  ##     - declaration in section of its own, or beside others;
  ##     - call by dot, by command or by brackets;
  ##     - group of one item, or item alone;
  ##     - object whose body is comment, or that has none.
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
    for k in first..<n.len: n[k].spell(text)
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


proc tally(path: string): Tally =
  ## Run each step of chain over module of library, and compare trees.
  ##   Step that raises breaks law too, under message it raised.
  let
    source = readFile(LIBRARY / path).replace("\r\n", "\n")
    given = source.tree
  if given.len == 0: return
  result.is_read = true
  for step in steps(Dialect.Module):
    var fix: Fix
    try: fix = step.run("a.nim", source, EVERY)
    except CatchableError, Defect:
      result.broken.add getCurrentExceptionMsg().splitLines[0] & " " & path
      continue
    if fix.source == source: continue
    inc result.changes
    var fixed: set[Rule]
    for report in fix.fixed: fixed.incl report.rule
    let written = fix.source.tree
    if written.len > 0 and (written == given or fixed <= RULES_MOVING): continue
    result.broken.add fixed.toSeq.mapIt(it.id).join(",") & " " & path


proc tallied(path: string): Tally {.gcsafe, nimcall.} =
  ## Tally module on thread of pool.
  ##   Parser shares no global between threads: each call makes its cache and configuration.
  {.cast(gcsafe).}: path.tally



suite "Internal: Laws":
  test "tree tells apart texts that read otherwise, and no texts that read same":
    # Law rests on this reading, so it is held on pairs of texts first.
    for (a, b) in [
      ("x = a - b\n", "x = a -b\n"),  # operator, and command of prefix operator
      ("x = a and (b or c)\n", "x = a and b or c\n"),
      ("x = `$`(a & b)\n", "x = $a & b\n"),
      ("f(a, b)\n", "f(b, a)\n"),
      ("let a = 1\n", "var a = 1\n"),
      ("x = 1\n", "x = 1'u8\n"),
    ]: check a.tree.len > 0 and b.tree.len > 0 and a.tree != b.tree
    for (a, b) in [
      ("x = toX(a, b)\n", "x = a.toX(b)\n"),
      ("f(a)\n", "f a\n"),
      ("x = (a)\n", "x = a  # Note.\n"),
      ("let a = 1\nlet b = 2\n", "let\n  a = 1\n  b = 2\n"),
    ]: check a.tree.len > 0 and a.tree == b.tree
    check "x = (a\n".tree.len == 0  # parser refuses it


  test "text each step of chain writes reads as same tree":
    # Find modules of library, and tally each on thread of pool.
    var paths: seq[string]
    for folder in FOLDERS:
      for path in walkDirRec(LIBRARY / folder, relative = true):
        if path.endsWith(".nim") and getFileSize(LIBRARY / folder / path) <= BYTES_MAX:
          paths.add folder & "/" & path.replace('\\', '/')
    paths.sort
    let tallies = paths.mapParallel(tallied)

    # Hold law on each, and count what it read, so walk of no module fails.
    check tallies.mapIt(it.broken).concat.filterIt(it notin KNOWN) == newSeq[string]()
    check tallies.countIt(it.is_read) >= MODULES_MIN
    check tallies.foldl(a + b.changes, 0) >= CHANGES_MIN
