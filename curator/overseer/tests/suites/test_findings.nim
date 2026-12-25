## Replicate finding record of `findings.nim` header: its order, and how it renders.
##   It holds how report of knoller renders as finding, article where sentence of its message ends.
##   Each finding prints through renderer of crier in form asked.
##     Summary keeps its article (D1 of #1002).
##     Its short text is what each suite compares (D3 of #1002).
##   Every check reports through these, so they are held here, not only through checks.
##   Messages of knoller's checks name no article.
##     So each text koch prints with article is held here, through real check.
##     It is not held in suites of knoller.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, tables, unittest]
import ../../../crier/src/crier
import ../../../knoller/src/knoller
import ../../src/findings



suite "Findings":
  test "render locates finding, dropping parts that locate nothing":
    check finding("a/b.nim", 3, "Broke.").render == "a/b.nim:3: Broke."
    check finding("a/b.nim", 0, "Broke.").render == "a/b.nim: Broke."  # whole file
    check finding("", 0, "Broke.").render == "Broke."  # branch-level, no file to open


  test "finding carries rule, expected value, help, column and span, each where check gives it":
    let bare = finding("a.md", 3, "Broke.")
    check bare.rule.len == 0 and bare.expected.isNone and bare.help.len == 0  # none given
    check bare.column == 0 and bare.span == 0
    let full = finding(
      "a.md", 3, "Broke; got `x`.", rule = "koch.x", expected = some("y"), help = "fix it",
      column = 2, span = 1,
    )
    check (full.rule, full.expected, full.help, full.column, full.span) ==
      ("koch.x", some("y"), "fix it", 2, 1)


  test "finding reads as notice, summary keeping its article, as both forms print it":
    let words = finding(
      "a.md", 3, "Sentence holds at most 25 words (ASD-STE100); got `One two`.", rule = "koch.x",
      help = "split it",
    )
    check words.toNotice(some("One two three.")) == Notice(
      path: "a.md", line: 3, rule: "koch.x", summary: "sentence holds at most 25 words " &
        "(ASD-STE100)", actual: some("One two"), help: "split it", source: some("One two three."),
    )  # article stays in summary (D1 of #1002)
    check words.brief ==
      "sentence holds at most 25 words (ASD-STE100); got `One two`; help: split it"
    check finding("", 0, "Branch holds no commit.").brief == "branch holds no commit"


  test "findings render sorted in form asked, each with its line where caller holds its file":
    let
      found = @[
        finding("b.md", 2, "Late; got `y`.", rule = "koch.y"),
        finding("a.md", 1, "Early (X.1); got `x`.", rule = "koch.x"),
      ]
      sources = {"a.md": "first line\nsecond\n"}.toTable
    check found.rendered(Form.Line) == @[
      "a.md:1: koch.x: actual=\"x\" message=\"early (X.1)\"",
      "b.md:2: koch.y: actual=\"y\" message=\"late\"",
    ]  # pipe or log: one line each, sorted
    check found.rendered(Form.Terminal, sources = sources) == @[
      "",
      "a.md:1  koch.x\n\n  early (X.1)\n\n     1 │ first line\n\n  actual  x",
      "",
      "b.md:2  koch.y\n\n  late\n\n  actual  y",
    ]  # terminal: blank line before each, and line shown where caller holds its file
    check found.rendered(Form.Line, group = GroupNotice.Note)[0] ==
      "a.md:1: koch.x note: actual=\"x\" message=\"early (X.1)\""  # mark of note (#1127)
    check not found.rendered(Form.Terminal).anyIt("\e[" in it)  # no color unasked
    check found.rendered(Form.Terminal, is_colored = true)[1].startsWith("\e[1ma.md:1\e[0m")


  test "koch fix prints in form of knoller: rows, blocks, table and sentence, or line each":
    # Case: `koch fix` printed each finding left, then one line for each rewrite.
    #   It closed on `N to fix.` alone, at terminal too (ruling D2 of #1139).
    #   Domain: each form, fix and dry run, each group, failure of prover with no path, and run of
    #       nothing.
    let
      fixed = [
        initReport("b.nim", 4, Rule.SpacingExpression).toFinding,
        initReport("a.nim", 2, Rule.DocMissing).toFinding,
        initReport("a.nim", 1, Rule.SpacingExpression).toFinding,
      ]
      left = [initReport("a.nim", 3, Rule.Tab, "Line holds tab.").toFinding]
      warned = [initReport(
        "b.nim", 1, Rule.FenceHeld, "Fence keeps its lines as written; got lines `1` to `2`."
      ).toFinding]
      failures = [finding("", 0, "Parser proved no removal; got `0.0.1`.",
                          rule = Rule.ParenthesesNeedless.id)]
      sources = {"a.nim": "x\ny\nlet\tb = 2\n", "b.nim": "#!fix off\n"}.toTable
    for is_fixed in [false, true]:
      let
        outcome = if is_fixed: " fixed" else: " to fix"
        word = if is_fixed: "fixed" else: "auto"
        sentence = "6 findings in 2 files: 3 " & word & ", 1 manual, 2 notes."
      check linesFix(fixed, left, warned, failures, Form.Line, is_fixed) == @[
        "a.nim:1: expression-spacing (X.9)" & outcome,
        "a.nim:2: missing-doc (VI.1)" & outcome,
        "b.nim:4: expression-spacing (X.9)" & outcome,
        "a.nim:3: tab: message=\"line holds tab (X.1)\"",
        "b.nim:1: fence-held note: actual=\"lines `1` to `2`\" message=\"fence keeps its lines " &
        "as written (X.1)\"",
        "needless-parentheses note: actual=\"0.0.1\" message=\"parser proved no removal\"",
        sentence,
      ]  # pipe: one line each, rewrites first, then sentence of terminal form, with no table
      let lines =
        linesFix(fixed, left, warned, failures, Form.Terminal, is_fixed, sources = sources)
      check lines == @[
        "a.nim  :1  expression-spacing (X.9)  1 " & word,
        "       :2  missing-doc (VI.1)        1 " & word,
        "b.nim  :4  expression-spacing (X.9)  1 " & word,
        "",
        "a.nim:3  tab\n\n  line holds tab (X.1)\n\n     3 │ let␉b = 2",
        "",
        "b.nim:1  fence-held note\n\n  fence keeps its lines as written (X.1)\n\n" &
        "     1 │ #!fix off\n\n  actual  lines `1` to `2`",
        "",
        "needless-parentheses note\n\n  parser proved no removal\n\n  actual  0.0.1",
        "",
        "                      auto  manual  note",
        "expression-spacing       2       ·     ·",
        "missing-doc              1       ·     ·",
        "tab                      ·       1     ·",
        "fence-held               ·       ·     1",
        "needless-parentheses     ·       ·     1",
        "─".repeat(40),
        "total                    3       1     2",
        "",
        sentence,
      ]  # rows name rule by id and article; table names it by id, as knoller's does
    for form in [Form.Line, Form.Terminal]:
      check linesFix([], [], [], [], form, is_fixed = false) == @["0 findings."]  # run of nothing
    check not linesFix(fixed, left, warned, failures, Form.Terminal, false).anyIt("\e[" in it)
    check linesFix(fixed, [], [], [], Form.Terminal, false, is_colored = true)[0].startsWith(
      "\e[1ma.nim\e[0m  \e[1m:1\e[0m  \e[2mexpression-spacing (X.9)\e[0m")  # colored as knoller


  test "finding reads as its line form, help last, as each hook prints it (ruling 7197275206)":
    check finding("a.md", 0, Check.SuiteCheck, "Check module needs suite; got nothing.",
      help = "write `test_a.nim`").toLine == "a.md: koch.check-suite: actual=\"nothing\" " &
        "message=\"check module needs suite\" help=\"write `test_a.nim`\""
    check finding("", 0, "Fault of tool.").toLine == "message=\"fault of tool\""  # no rule, no path


  test "finding is no propagation unless check says so":
    check not finding("a/b.nim", 3, "Broke.").is_propagation  # default: whoever owns path
    check finding("a/b.nim", 3, "Broke.", is_propagation = true).is_propagation


  test "order is path, then line, then message, so reports are stable":
    let scattered = @[
      finding("b.nim", 1, "Second file."),
      finding("a.nim", 9, "Later line."),
      finding("a.nim", 2, "Zebra."),
      finding("a.nim", 2, "Apple."),
    ]
    let ordered = scattered.sorted
    check ordered[0] == finding("a.nim", 2, "Apple.")  # message breaks line tie
    check ordered[1] == finding("a.nim", 2, "Zebra.")
    check ordered[2] == finding("a.nim", 9, "Later line.")  # line breaks path tie
    check ordered[3] == finding("b.nim", 1, "Second file.")
    # Same input in another order sorts same way, which is what stable output means.
    check scattered.reversed.sorted == ordered


  test "whole-file finding sorts before first line of same file":
    # `0` marks whole file and is never line one, so it leads its own file's findings.
    let found = @[finding("a.nim", 1, "Line."), finding("a.nim", 0, "File.")].sorted
    check found[0].line == 0


  test "rewrite of knoller renders as id of its rule and article, as koch fix prints it":
    # Case: rewrite read `expression spacing (X.9)`, by name of its rule, where knoller prints
    #   its id (ruling D2 of #1139). Domain: every rule, and rule whose name holds capital or
    #   symbol.
    check initReport("a.nim", 3, Rule.SpacingExpression).toFinding ==
        finding("a.nim", 3, "expression-spacing (X.9)", rule = "expression-spacing")
    let rendered = [
      (Rule.WhitespaceTrailing, "trailing-whitespace (VIII.5)"),
      (Rule.TabInString, "tab-in-string (X.1)"),
      (Rule.ArticleInComment, "article-in-comment (VI.5)"),
      (Rule.SubjectTarget, "to-target-subject-first (STYLE.md §5)"),
      (Rule.CallGeneration, "generation-call (STYLE.md §5)"),
      (Rule.ReturnResult, "return-result (STYLE.md §5)"),
      (Rule.RankImport, "import-rank (X.5)"),
      (Rule.BracketsImport, "import-brackets (X.5)"),
      (Rule.BracketModule, "module-bracket (STYLE.md §5)"),
      (Rule.BindingsSingle, "single-bindings (X.5)"),
      (Rule.ImportProfiler, "profiler-import (STYLE.md §3)"),
      (Rule.StrictFuncs, "strictfuncs (STYLE.md §2)"),
      (Rule.PositionDoc, "doc-position (STYLE.md §5)"),
      (Rule.DocMissing, "missing-doc (VI.1)"),
      (Rule.DefaultLiteral, "literal-default (X.12)"),
      (Rule.WrappingSignature, "signature-wrapping (X.3)"),
    ]
    for (rule, message) in rendered:
      check initReport("a.nim", 1, rule).toFinding.message == message  # bytes koch prints
    for rule in Rule:
      let found = initReport("a.nim", 1, rule).toFinding
      check found.message.startsWith(rule.id & " (")  # id as knoller prints it, then article
      check found.message.endsWith(" (" & CITATIONS[rule] & ")") and found.rule == rule.id


  test "finding of knoller's check cites article where sentence ends, never propagation":
    let
      found = initReport("a.nim", 2, Rule.CommentTrailing, "Comment gap; got `1`.")
      bare = initReport("a.nim", 0, Rule.FileEnding, "File ends in one newline.")
      quoting = initReport("a.nim", 1, Rule.ValueMessage, "Ends as ``a; got `b`.``; got `c`.")
    check found.toFinding ==
      finding("a.nim", 2, "Comment gap (X.9); got `1`.", rule = "trailing-comment")
    check not found.toFinding.is_propagation  # whoever owns path fixes it
    check bare.toFinding.message == "File ends in one newline (VIII.5)."  # sentence echoes none
    check quoting.toFinding.message == "Ends as ``a; got `b`.`` (IV.4); got `c`."  # span quotes
    let reports = @[found, initReport("b.nim", 0, Rule.FileEnding)]
    check reports.toFindings.mapIt(it.path) == @["a.nim", "b.nim"]  # order kept


  test "each caller takes report of rule library takes alone (ruling 7258512260 of #1130)":
    # Case: static pass, each hook and `koch fix` read every report of knoller, experimental too.
    #   So experimental rule would gate push.
    #   Domain: each rule, left out of set caller takes.
    let reports = toSeq(Rule.items).mapIt(initReport("a.nim", 1, it, "Broke; got `x`."))
    for rule in Rule:
      check reports.toFindings(RULES_EVERY - {rule}).mapIt(it.rule) ==
        reports.filterIt(it.rule != rule).mapIt(it.rule.id)  # rule left out renders none
    check reports.toFindings.len == RULES_LIBRARY.card  # library rules by default


  test "report of knoller renders as finding under id of its rule, with value, help and place":
    let width = initReport(
      "a.nim", 7, Rule.LineWidth, "Line exceeds 100 characters; got `120`.",
      expected = some("at most 100"), help = "break line", column = 101, span = 20,
    )
    check width.toFinding == finding(
      "a.nim", 7, "Line exceeds 100 characters (X.1); got `120`.", rule = "line-width",
      expected = some("at most 100"), help = "break line", column = 101, span = 20,
    )
    check width.toFinding.brief == "line exceeds 100 characters (X.1); got `120`; expect " &
      "`at most 100`; help: break line"  # short text of D3 of #1002, article in summary


  test "value quoting `; got ` inside code span leaves article where sentence ends":
    let quoted = initReport("a.nim", 2, Rule.CommentTrailing, "Sentence; got `a; got b`.")
    check quoted.toFinding.message == "Sentence (X.9); got `a; got b`."  # first mark outside span


  test "sentence ending in code span right before `; got ` takes article after span":
    check checkNegations("a.nim", "let b = not a == 3\n").toFindings.mapIt(it.message) == @[
      "`not` over binary expression takes parentheses, since Nim reads `not a == b` as " &
      "`(not a) == b` (X.4); got `not a == 3`.",
    ]  # real message of `not-over-binary`, through its check


  test "finding of knoller's check reads as koch prints it, article where sentence ends":
    let
      fenced = "let A = 1  ## One.\n" & FENCE_OFF & "\nlet B = 1+2  ## Add.\n" & FENCE_ON & "\n"
      crossing = "let m = f(\n  " & FENCE_OFF & "\n  1,\n)\n" & FENCE_ON & "\n"
      late = "import std/os\n" & STRICT_FUNCS & "\n"
      stub = "discard \"\"\"\naction: run\ncmd: \"nim c -r $file\"\njoinable: false\n\"\"\"\n"
      found =
          checkFenceHeld("a.nims", fenced, Dialect.Script) & checkFence("a.nim", crossing.fence) &
          checkStrictFuncs("a.nim", @["import std/os"], @["import std/os"]) &
          checkStrictFuncs("a.nim", late.splitLines, late.codeOnly.splitLines) &
          checkImports("a.nim", @["import std/[strutils, os]", "import ./a", "import std/math"]) &
          checkBindings("a.nim", @["proc f() =", "  let a = 1", "  let b = 2"]) &
          checkReturns("a.nim", @["proc f(): int =", "  return result"]) &
          checkKeysStub("tests/test_a.nim", stub, "a.nimble")
    check found.toFindings.mapIt(it.message) == @[
      "Fence keeps its lines as written, and inside them definition-blank-lines breaks once " &
      "at line 3 and expression-spacing once at line 3 (X.1); got lines `2` to `4`.",
        # fence warning, of two rules
      "Fence closes outside bracket, string or comment it opens in, so fix leaves file as " &
      "written (X.1); got `#!fix off` and `#!fix on` either side.",
      "Module carries `" & STRICT_FUNCS & "` before its imports (STYLE.md §2).",
      "Module carries `" & STRICT_FUNCS & "` before its imports (STYLE.md §2); got it after.",
      "Bracket import is alphabetised (X.5); got `strutils, os`.",
      "Standard library comes first, then packages, then local modules (X.5); got `std/math`.",
      "Consecutive single bindings share one keyword (X.5); got `let` twice.",
      "Bare `return` exits early with `result`, and routine ends on value itself (STYLE.md " &
      "§5); got `return result`.",
      "Stub `cmd` leaves out `-r`, since testament runs binary itself (STYLE.md §6); got `-r`.",
      "Stub leaves out keys `testament pattern` never reads (STYLE.md §6); got `joinable`.",
    ]  # text koch prints: static pass, and `koch fix` for fence


  test "finding of knoller's check no pass of koch runs yet reads as koch would print it":
    let
      tail = "let m = \"Over \" & $LIMIT & \" bytes; got \" & $count & \".\"\n"
      found =
          checkBanners("a.nim", "x = 1\n\n\n#[ Section ]#\n\ny = 2\n") &
          checkBanners("a.nim", "x = 1\n\n\n\n#[[ Child ]]#\n\ny = 2\n") &
          checkBanners("a.nim", "x = 1\n\n\n\n#[ Section ]#\ny = 2\n") &
          checkComments("a.nim", "let a = 1 # One.\n") & checkMessages("a.nim", tail) &
          checkSpacing("a.nim", "let r = 0 .. n\n") & checkDocsMissing("a.nim", "const A = 1\n") &
          checkDocsMissing("a.nim", "func f*(): int =\n  ## TODO: Make distinct.\n  1\n") &
          checkDocsMissing("a.nim", "proc f()\n\nproc f() =\n  ## Do.\n  discard\n")
    check found.toFindings.mapIt(it.message) == @[
      "First-tier banner takes three blank lines before it (X.2); got `2`.",
      "Second-tier banner takes two blank lines before it (X.2); got `3`.",
      "Banner takes one blank line after it (X.2); got `0`.",
      "Trailing comment takes two spaces before its marker (X.9); got `1`.",
      "Message ends echoing value in backticks, as ``…; got `{value}`.`` (IV.4); got `$count`.",
      "Range operator takes no space (X.9); got `0 .. n`.",
      "Declaration takes doc comment (VI.1); got `const A`.",
      "Doc holds `TODO: Document.` and nothing else (VI.1); got `## TODO: Make distinct.`.",
      "Forward declaration takes doc of its routine, which `nim doc` reads there (VI.1); got " &
      "`proc f`.",
    ]  # text koch would print, once static pass runs these checks


  test "finding of rule whose checks state two articles cites rule's one, as its rewrite does":
    let
      sum = "  let depth = offset_x * bounds.forward.x + offset_y * bounds.forward.y + " &
          "offset_z * bounds.forward.z\n"
      found =
          checkSignatures("a.nim", "proc g(\n    a: int\n) = discard\n") &
          checkCalls("a.nim", "let x = foo(\n  1,\n  2\n)\n") & checkCalls("a.nim", sum) &
          checkBracketsImport("a.nim", "import std/[math]\n")
    check found.toFindings.mapIt(it.message) == @[
      "Signature stays on one line where it fits, else wraps its parameters onto one line of " &
      "their own, else one group to line (X.3); got `3` lines.",
      "Call stays on its line where it fits, else takes one argument to line (X.3); got `4` " &
      "lines.",
      "Line fitting nowhere breaks after its operator of lowest precedence (STYLE.md §5); got " &
      "`101` characters.",
      "Bracket of one module drops its bracket (STYLE.md §5); got `std/[math]`.",
    ]
    for (rule, article) in [
      (Rule.WrappingSignature, "X.3"),
      (Rule.WrappingCall, "X.3"),
      (Rule.WrappingOperator, "STYLE.md §5"),
      (Rule.BracketsImport, "X.5"),
      (Rule.BracketModule, "STYLE.md §5"),
    ]:
      check CITATIONS[rule] == article  # one article, which rewrite cites too


  test "every rule of knoller cites article":
    for rule in Rule: check CITATIONS[rule].len > 0  # array indexed by rule: none left out
