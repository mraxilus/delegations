## Hold `koch fix` to its contract.
##   After fix, checks report none of what it fixed.
##   Second fix writes nothing.
##   Any path outside branch scope refuses every write (CURATOR.md, duty 11).
##   Kind without style guide passes through unwritten, its findings kept for hand.
##   `LAYOUT`, `ROWS_FENCED` and `LOCK` are copied in knoller's `tests/suites/test_chain.nim`.
##     That suite drives same chain without `koch fix`.
##     Fix to one is finished only when other is checked.

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, strutils, tables, unittest]
import ../../../crier/src/crier
import ../../../knoller/src/knoller
from ../../../knoller/src/knoller/command import Listings, planRenames
import ../../src/[findings, fixes, form, glossary, kinds, symbols, toolchain, tree]
import ./fixtures


const  #  Name branches, and hold sources that fixers change or keep.
  BRANCH_CURATOR = "curator/rules"  ## Name curator root branch: every path but contributor code.
  BRANCH_CONTRIBUTOR = "contributor/ronri/alpha/work"
    ## Name contributor branch confined to `DIRECTORY_ALPHA`.
  DIRTY = "## Do.\nimport ./[b, a]\nimport std/os \n\nlet x = 1 # One.\nlet y = 2\n\n\n"
    ## Hold Nim source breaking every rule with fixer: import, bindings, pragma, gap, ending.
  LAYOUT =
    "## Do.\n\n" & STRICT_FUNCS & "\n\nimport std/os\nimport std/strutils\n\n\n" &
    "#[ Section ]#\n\n" &
    "proc f(a: int; b: string): int {.noSideEffect, inline.} = a+b.len\n" &
    "proc g(\n    a: int\n) = discard\n" &
    "let x = foo(\n  1,\n  2\n)\necho x\n" &
    "let y = @[\n  first_item_named_at_length_so_list_crosses_column,\n" &
    "  second_item_named_at_length_so_list_crosses_column\n]\necho h(q=1)\nexport y, x\n"
    ## Hold Nim source breaking each layout rule `checkFormatting` holds; static pass reads X.2
    ##   alone.
  ROWS_FENCED =
    "let m = matrix(\n  #!fix off\n  1,  0,\n\n  0,  1,\n  #!fix on\n)\n" &
    "let n = matrix(1+2)\n"
    ## Hold Nim source whose hand-shaped rows fence keeps, and whose call after fence fix reaches.
  GROUPED = "## Do.\n\n" & STRICT_FUNCS & "\n\nlet s = @(x) + @(x[0])  ## Sequences.\n"
    ## Hold Nim source holding group parser proves needless, and group it refuses.
  LOCK =
    "{\n  \"items\": {},\n  \"nimbleFile\": {\n    \"filename\": \"alpha.nimble\",\n" &
    "    \"content\": []\n  }\n}\n"
    ## Hold Atlas lock with copy of nimble file `alpha.nimble`.


proc fixEvery(
  branch: string,
  tree: Tree,
  entries: openArray[Entry],
  locked: openArray[string],
  context: Context,
  provers: ProversPin,
): tuple[fix: Fixed, failures: seq[Finding]] =
  ## Fix every entry again each round of asking.
  ##   Loop of `fixProven`, fixing entries that asked alone, is held equal to this reference
  ##       (Article IX.2).
  var known = context
  result.fix = fixEntries(branch, entries, locked, known)
  for ask in 1..ASKS_MAX:
    if result.fix.asked.len == 0: break
    for failure in known.answered(tree, result.fix.asked, provers):
      let warning = finding("", 0, failure, rule = Rule.ParenthesesNeedless.id)
      if warning notin result.failures: result.failures.add warning
    result.fix = fixEntries(branch, entries, locked, known)



suite "Fixes":
  test "named path is file or directory git lists, each once; unknown name is finding":
    let tree = @[
      entry("curator/overseer/src/a.nim", DIRTY),
      entry("curator/overseer/src/b.nim", DIRTY),
      entry("koch.nim", DIRTY),
    ]
    let (entries, unknown) = tree.entriesNamed(
      ["curator/overseer/", "curator/overseer/src/a.nim", "./koch.nim"],
    )
    check entries.mapIt(it.path) == @[
      "curator/overseer/src/a.nim", "curator/overseer/src/b.nim", "koch.nim",
    ]  # directory, file inside it once, and `./` form
    check unknown.len == 0
    let typo = tree.entriesNamed(["curator/audi"]).unknown
    check typo.len == 1 and typo[0].brief.endsWith("got `curator/audi`")  # whole folder only
    check typo.anyIt(it.rule == "koch.unknown-name")


  test "after fix, form and idiom checks report nothing, and second fix writes nothing":
    let
      path = "curator/overseer/src/a.nim"
      (written, fixed, refused, _, _, _) = fixEntries(BRANCH_CURATOR, [entry(path, DIRTY)])
    check refused.len == 0 and written.len == 1
    let source = written[0].content
    check checkForm(path, source, Kind.Nim.rule).len == 0  # form checks report none
    check checkComments(path, source).len == 0  # X.9 too, which static pass runs later
    check checkIdioms(path, source).len == 0  # idiom checks report none
    for rule in ["trailing-whitespace", "file-ending", "trailing-comment", "bracket-import",
                 "single-bindings", "strictfuncs"]:
      check fixed.anyIt(it.brief.startsWith(rule & " ("))  # each fixer reported, by id
    check fixed.allIt(it.path == path and it.brief.endsWith(")"))  # rule alone, cited
    check fixEntries(BRANCH_CURATOR, written).written.len == 0  # idempotent


  test "curator branch never writes contributor code; one path outside refuses every write":
    let
      inside = entry("curator/overseer/src/a.nim", DIRTY)
      outside = entry(DIRECTORY_ALPHA & "/src/a.nim", DIRTY)
      both = fixEntries(BRANCH_CURATOR, [inside, outside])
    check both.written.len == 0 and both.fixed.len == 0  # nothing written, nothing fixed
    check both.refused.mapIt(it.path) == @[outside.path]  # outside path named
    check "curator writes only" in both.refused[0].brief  # `checkPropagation` reached
    check fixEntries(BRANCH_CURATOR, [inside]).written.len == 1  # inside alone writes
    let confined = fixEntries(BRANCH_CONTRIBUTOR, [inside, outside])
    check confined.refused.mapIt(it.path) == @[inside.path]  # contributor confined too
    check fixEntries("claude/setup", [inside]).refused[0].path.len == 0  # branch outside grammar


  test "refusal of scope prints where rows stand, and one sentence counts its findings":
    # Case: on detached `HEAD`, `koch fix` printed `0 findings.`, then refusal.
    #   It then printed `1 finding(s).` and `Nothing written`, and exited 1.
    #   So two counts stood, one clean (critic of #1139).
    #   Domain: each form, fix and dry run, branch outside grammar and path outside scope.
    #     Each stands alone and beside finding left.
    const
      refusal = "Nothing written; fix writes only inside branch scope."
      misnamed = "koch.branch-name: actual=\"HEAD\" message=\"branch must match " &
          "`contributor/<domain>/<project>/<name>`, `curator/<project>/<name>` or " &
          "`curator/<name>`\""
      locked = "curator/overseer/overseer.nimble: koch.locked-nimble: actual=\"its copy there\" " &
          "message=\"nimble file whose copy `atlas.lock` holds stays as written\""
      outside = "curator/overseer/src/a.nim: koch.branch-scope: message=\"path outside branch " &
          "scope `contributor/ronri/alpha/`\""
    let
      dirty = entry("curator/overseer/src/a.nim", DIRTY)
      nimble = entry("curator/overseer/overseer.nimble", "version = \"0.1.0\" \n")
      runs = [
        ("HEAD", @[dirty], @[refusal, misnamed, "1 finding: 1 manual."]),
        ("HEAD", @[dirty, nimble], @[refusal, misnamed, locked, "2 findings in 1 file: 2 manual."]),
        (
          BRANCH_CONTRIBUTOR,
          @[dirty, nimble],
          @[refusal, locked, outside, "2 findings in 2 files: 2 manual."],
        ),
      ]
    for (branch, entries, expected) in runs:
      let plan = fixEntries(branch, entries, [nimble.path])
      check plan.written.len == 0 and plan.fixed.len == 0 and plan.refused.len == 1
      for is_fixed in [false, true]:
        let
          (fixed, left, warned, refused) = (plan.fixed, plan.left, plan.warned, plan.refused)
          line = linesFix(fixed, left, warned, [], Form.Line, is_fixed, refused = refused)
          terminal = linesFix(fixed, left, warned, [], Form.Terminal, is_fixed, refused = refused)
          blocks = (left & refused).rendered(Form.Terminal)
        check line == expected  # pipe: line where rows stand, each finding, then one sentence
        check terminal[0] == refusal and terminal[^1] == expected[^1]  # one sentence, last
        check terminal[1..blocks.len] == blocks  # block of each finding, blank line before
        for lines in [line, terminal]:
          check not lines.anyIt(it.endsWith("finding(s).") or it == "0 findings.")  # one count


  test "clean entries write nothing and meet no scope, wherever they lie":
    let
      clean = entry(DIRECTORY_ALPHA & "/src/a.nim", "## Do.\n\n" & STRICT_FUNCS & "\n")
      plan = fixEntries(BRANCH_CURATOR, [clean])
    check plan.written.len == 0 and plan.fixed.len == 0 and plan.refused.len == 0
    check fixEntries(BRANCH_CURATOR, [entry("a.bin", "x \n")]).written.len == 0  # kind unread


  test "layout checks wait outside static pass, and fix clears every one in one run":
    let path = "curator/overseer/src/a.nim"
    check checkForm(path, LAYOUT, Kind.Nim.rule).mapIt(it.brief) ==
      @["first-tier banner takes three blank lines before it (X.2); got `2`; expect `3`; " &
        "help: put three blank lines before the banner"]  # X.2 alone wired
    check checkIdioms(path, LAYOUT).len == 0
    let found = checkFormatting(path, LAYOUT, Kind.Nim).toFindings
    for rule in ["(X.2)", "(X.9)", "(STYLE.md §5)", "signature stays on one line",
                 "call stays on its line", "share one bracket",
                 "alphabetised", "`=` takes", "(VI.1)"]:
      check found.anyIt(rule in it.brief)  # each rule reported
    let (written, fixed, refused, _, _, _) = fixEntries(BRANCH_CURATOR, [entry(path, LAYOUT)])
    check refused.len == 0 and written.len == 1
    check checkFormatting(path, written[0].content, Kind.Nim).len == 0  # all cleared
    check checkForm(path, written[0].content, Kind.Nim.rule).len == 0  # nothing new
    check checkIdioms(path, written[0].content).len == 0
    check fixEntries(BRANCH_CURATOR, written).written.len == 0  # second run writes nothing
    check written[0].content == "## Do.\n\n" & STRICT_FUNCS & "\n\nimport std/[os, strutils]\n" &
        "\n\n\n#[ Section ]#\n\n" &
        "proc f(a: int, b: string): int {.inline, noSideEffect.} = a + b.len\n" &
        "  ## TODO: Document.\n\nproc g(a: int) = discard\n  ## TODO: Document.\n\n" &
        "let x = foo(1, 2)  ## TODO: Document.\necho x\n" &
        "let y = @[\n  first_item_named_at_length_so_list_crosses_column,\n" &
        "  second_item_named_at_length_so_list_crosses_column\n]  ## TODO: Document.\n" &
        "echo h(q = 1)\nexport x, y\n"
    check fixed.allIt(it.line in 0 .. LAYOUT.count('\n'))  # each report names line as given


  test "layout checks read Nim syntax; import and list checks read `.nim` alone":
    let breach = "import std/os\nimport std/strutils\n\nlet a = b+c  ## Sum.\n"
      # blank line after imports, as X.2 asks
    check checkFormatting("a.nims", breach, Kind.NimScript).toFindings.allIt("X.9" in it.brief)
    check checkFormatting("a.nim", breach, Kind.Nim).len == 2  # brackets too
    check checkFormatting("a.md", breach, Kind.Markdown).len == 0


  test "range in X.9 form passes every fixer: none writes it, wrapping keeps it (X.9, X.3)":
    let
      path = "curator/overseer/src/a.nim"
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      ranged = head & "for i in 0..<n: f(s[i .. ^1], t[1..^2], i + 1 ..< n)\n" &
        "const C = {'a'..'z'}  ## Letters.\ncase c\nof 'a'..'z': discard\nelse: discard\n"
      wide = head & "let x = foo(s[0..<n], t[1 .. ^1], " & "a".repeat(40) & ", " &
        "b".repeat(26) & ")\nf(\n  s[0..<n],\n  t[1 .. ^1]\n)\nproc h(" &
        "a".repeat(20) & ": range[0..9], " & "b".repeat(24) &
        ": array[0..<4, int], c: int): int = c\n"
    check fixEntries(BRANCH_CURATOR, [entry(path, ranged)]).written.len == 0  # in X.9 form
    let spaced = ranged.replace("0..<n", "0 ..< n").replace("1..^2", "1 ..^ 2")
      .replace("'a'..'z'", "'a' .. 'z'")
    check fixEntries(BRANCH_CURATOR, [entry(path, spaced)]).written[0].content == ranged
    let (written, fixed, _, _, _, _) = fixEntries(BRANCH_CURATOR, [entry(path, wide)])
    check written[0].content == head & "let x = foo(\n  s[0..<n],\n" &
        "  t[1 .. ^1],\n  " & "a".repeat(40) & ",\n  " & "b".repeat(26) & "\n" &
        ")  ## TODO: Document.\nf(s[0..<n], t[1 .. ^1])\nproc h(\n  " & "a".repeat(20) &
        ": range[0..9], " & "b".repeat(24) & ": array[0..<4, int], c: int\n): int = c\n" &
        "  ## TODO: Document.\n"
      # split, joined and wrapped, ranges kept, and each declaration takes doc
    check not fixed.anyIt(it.brief.startsWith("expression-spacing"))  # no range respaced
    check fixEntries(BRANCH_CURATOR, written).written.len == 0  # second run writes nothing


  test "fix writes Nim kinds alone, the one language with guide; checks read every kind":
    let
      nim = entry("curator/overseer/src/a.nim", DIRTY)
      script = entry("curator/overseer/a.nimble", "version = \"0.1.0\" \n")
      others = [
        entry("curator/overseer/README.md", "# Audit \n"),
        entry("curator/overseer/tools/a.ts", "// Do. \n"),
        entry("curator/overseer/a.json", "{} \n"),
        entry(".github/workflows/a.yml", "# Do. \n"),
        entry("curator/overseer/nim.cfg", "# Do. \n"),
        entry("curator/overseer/a.sh", "# Do. \n"),
      ]
      plan = fixEntries(BRANCH_CURATOR, @[nim, script] & @others)
    check plan.written.mapIt(it.path) == @[nim.path, script.path]  # Nim and nimble alone
    for other in others:
      let rule = other.kind.get.rule
      check not rule.has_guide  # no guide, so passes through unwritten
      check checkForm(other.path, other.content, rule).len > 0  # check reports it still
      check not plan.fixed.anyIt(it.path == other.path)  # and fix reports no rewrite of it
    let clean = entry("curator/overseer/README.md", "# Text.\n")
    check fixEntries(BRANCH_CURATOR, @[clean]).fixed.len == 0  # clean Markdown passes unchanged


  test "fence keeps lines between its markers; fix and layout checks reach every other line":
    let
      path = "curator/overseer/src/a.nim"
      source = "## Do.\n\n" & STRICT_FUNCS & "\n\n" & ROWS_FENCED
      unfenced = source.replace("  " & FENCE_OFF & "\n", "").replace("  " & FENCE_ON & "\n", "")
    check checkFormatting(path, unfenced, Kind.Nim).anyIt(
      it.line == 5 and it.rule == Rule.WrappingCall,
    )  # rows join unfenced
    # after fence alone, and blank line and doc each binding takes
    check checkFormatting(path, source, Kind.Nim).mapIt((it.line, it.rule)) == @[
      (12, Rule.LinesBlankDefinition), (12, Rule.SpacingExpression), (5, Rule.DocMissing),
      (12, Rule.DocMissing),
    ]
    let plan = fixEntries(BRANCH_CURATOR, [entry(path, source)])
    check plan.written[0].content == source.replace(
      "  #!fix on\n)\n", "  #!fix on\n)  ## TODO: Document.\n"
    ).replace("let n = matrix(1+2)\n", "\nlet n = matrix(1 + 2)  ## TODO: Document.\n")
      # rows kept, blank line inside them too
    check checkFormatting(path, plan.written[0].content, Kind.Nim).len == 0
    check fixEntries(BRANCH_CURATOR, plan.written).written.len == 0
    check plan.warned.mapIt(it.render) == @[
      path & ":6: Fence keeps its lines as written, and inside them expression-spacing breaks 2 " &
        "times from line 7 (X.1); got lines `6` to `10`.",
    ]  # what breaks inside fence, by rule
    check fixEntries(BRANCH_CURATOR, [entry(path, unfenced)]).warned.len == 0  # no fence, none


  test "fix warns of each debug output, and writes none of it (VIII.5)":
    let
      path = "curator/overseer/src/a.nim"
      source = "## Do.\n\n" & STRICT_FUNCS & "\n\nexpandMacros:\n  m()\n"
      plan = fixEntries(BRANCH_CURATOR, [entry(path, source)])
    check plan.warned.mapIt(it.render) == @[
      path & ":5: Code leaves no debug output, which nothing reads (VIII.5); got `expandMacros:`.",
    ]
    check plan.written.len == 0  # source stays as written
    check plan.left.len == 0  # note, never finding


  test "fix keeps word of project keeping its own prose, and drops article elsewhere (VI.5)":
    # Case: `a` of lojban joins two names as `or`.
    #   So fix deleting it from comment of `lojban_parser` changes what comment says.
    #   Domain: comment and fence warning, in listed project and in project of same domain list
    #       leaves out.
    #     Each stands on branch of its own.
    const
      branch_parser = DIRECTORY_PARSER & "/prose"
      branch_tagger = DIRECTORY_TAGGER & "/prose"
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      source = head & "# la .alis. a la .bob. cu klama \n"
      fenced = head & FENCE_OFF & "\n# la .alis. a la .bob. cu klama\n" & FENCE_ON & "\n"
    let
      parser = fixEntries(branch_parser, [entry(DIRECTORY_PARSER & "/src/a.nim", source)])
      tagger = fixEntries(branch_tagger, [entry(DIRECTORY_TAGGER & "/src/a.nim", source)])
    check parser.refused.len == 0 and tagger.refused.len == 0  # each inside its own scope
    check parser.written.mapIt(it.content) ==
      @[head & "# la .alis. a la .bob. cu klama\n"]  # word stays, whitespace goes
    check tagger.written.mapIt(it.content) == @[head & "# la .alis. la .bob. cu klama\n"]
    check parser.fixed.mapIt(it.brief) == @["trailing-whitespace (VIII.5)"]  # other fixer runs
    check fixEntries(branch_parser, [entry(DIRECTORY_PARSER & "/src/a.nim", fenced)]).warned.mapIt(
      it.brief,
    ) == @[
      "fence keeps its lines as written, and nothing inside breaks a rule (X.1); got lines `5` " &
        "to `7`",
    ]  # fence counts no article there
    check fixEntries(branch_tagger, [entry(DIRECTORY_TAGGER & "/src/a.nim", fenced)]).warned.mapIt(
      it.brief,
    ) == @[
      "fence keeps its lines as written, and inside them article-in-comment breaks once at line " &
        "6 (X.1); got lines `5` to `7`",
    ]  # and counts it elsewhere


  test "fix reads outline of project keeping its own prose by indent alone (VI.2)":
    # Case: `koch fix` moved line 2 of `forms.nim` of `ricysoho` from four spaces deep to two.
    #   It did so since knoller read quote mark `gy.` of lojban above it as end of sentence.
    #   Architect ruled that indent alone decides there (`D3 a` of #1235).
    #   Domain: comment, its check and fence warning.
    #     Each stands in listed project and in project of same domain list leaves out.
    #     Each stands on branch of its own.
    const
      branch_parser = DIRECTORY_PARSER & "/outline"
      branch_tagger = DIRECTORY_TAGGER & "/outline"
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      comment = "# Facki zoi gy. C .gy.\n#     .e zoi gy. V .gy.\n"
      source = head & comment
      fenced = head & FENCE_OFF & "\n" & comment & FENCE_ON & "\n"
    let
      parser = fixEntries(branch_parser, [entry(DIRECTORY_PARSER & "/src/a.nim", source)])
      tagger = fixEntries(branch_tagger, [entry(DIRECTORY_TAGGER & "/src/a.nim", source)])
    check parser.refused.len == 0 and tagger.refused.len == 0  # each inside its own scope
    check parser.written.len == 0  # line stays four spaces deep
    check tagger.written.mapIt(it.content) ==
        @[head & "# Facki zoi gy. C .gy.\n#   .e zoi gy. V .gy.\n"]  # English ends sentence there
    check checkFormatting(DIRECTORY_PARSER & "/src/a.nim", source, Kind.Nim).len == 0
    check checkFormatting(DIRECTORY_TAGGER & "/src/a.nim", source, Kind.Nim).mapIt(
      (it.line, it.rule),
    ) == @[(6, Rule.OutlineDoc)]  # check of what fix clears reads both as fix does
    check fixEntries(branch_parser, [entry(DIRECTORY_PARSER & "/src/a.nim", fenced)]).warned.mapIt(
      it.brief,
    ) == @[
      "fence keeps its lines as written, and nothing inside breaks a rule (X.1); got lines `5` " &
      "to `8`",
    ]  # fence counts no outline there
    check fixEntries(branch_tagger, [entry(DIRECTORY_TAGGER & "/src/a.nim", fenced)]).warned.mapIt(
      it.brief,
    ) == @[
      "fence keeps its lines as written, and inside them doc-outline breaks once at line 7 " &
      "(X.1); got lines `5` to `8`",
    ]  # and counts it elsewhere


  test "fence warning counts fixed wait in `tests/` and `tools/` of project, as static pass reads":
    # Case held: knoller read each file under directory `tests` or `tools` as drive code.
    #   That is habit of this repository, so #886 moves it to koch.
    #     Koch names drive code of each file.
    #   Domain: `tests/` and `tools/` of project, its `src/`, and file at root.
    let fenced = "## Do.\n\n" & STRICT_FUNCS & "\n\n" & FENCE_OFF & "\nsleep(1)\n" & FENCE_ON & "\n"
    for (path, is_drive) in [
      (DIRECTORY_OVERSEER & "/tests/suites/test_a.nim", true),
      (DIRECTORY_OVERSEER & "/tools/a.nim", true),
      (DIRECTORY_OVERSEER & "/src/a.nim", false),
      ("tools/a.nim", false),  # root holds no project
    ]:
      let warned = fixEntries(BRANCH_CURATOR, [entry(path, fenced)]).warned
      check warned.len == 1  # one fence
      check warned.anyIt("fixed-wait breaks once at line 6" in it.brief) == is_drive


  test "fix reads stub, umbrella and suite of project below folder of its nimble file":
    # Koch names nimble file of project of each file it fixes.
    #   Knoller reads tests, stubs and umbrella below its folder (#886).
    #   Domain: stub, umbrella and suite of project, each fixed.
    #     It holds same text at root too, which lies in no project and so stays.
    let
      stub = "discard \"\"\"\naction: run\ncmd: \"nim c -r $file\"\n\"\"\"\n## Do.\n\n" &
        STRICT_FUNCS & "\n\ninclude \"suites.nim\"\n"
      umbrella = "## Do.\n\n" & STRICT_FUNCS & "\n\nimport std/os\n"
      suites = "## Do.\n\n" & STRICT_FUNCS & "\n\nimport std/unittest\n\nsuite \"A\":\n" &
        "  test \"a\":\n    check true\n"
      cases = [
        ("curator/teacher/tests/test_a.nim", stub, stub.replace(" -r ", " ")),  # `-r` cut
        (
          "curator/teacher/src/teacher.nim",
          umbrella,
          umbrella.replace("\n\nimport", "\n\n" & IMPORT_PROFILER & "\n\nimport"),
        ),  # profiler import added
        (
          "curator/teacher/tests/suites/test_b.nim",
          suites,
          suites.replace("\n\nsuite", "\n\n\n\nsuite"),
        ),  # three blank lines before suite
        ("tests/test_a.nim", stub, stub),  # root holds no project, so no stub
        ("src/teacher.nim", umbrella, umbrella),
        ("tests/suites/test_b.nim", suites, suites),
      ]
    for (path, source, fixed) in cases:
      let written = fixEntries(BRANCH_CURATOR, [entry(path, source)]).written.mapIt(it.content)
      check written == (if fixed == source: newSeq[string]() else: @[fixed])


  test "fence left open runs to end of file; marker inside string fences nothing":
    let
      path = "curator/overseer/a.nims"
      tail = "let a = 1+2  ## Sum.\n" & FENCE_OFF & "\nlet b = 1+2\n"
    check fixEntries(BRANCH_CURATOR, [entry(path, tail)]).written[0].content ==
      "let a = 1 + 2  ## Sum.\n" & FENCE_OFF & "\nlet b = 1+2\n"  # fence keeps doc out too
    let quoted =
      "let s = \"\"\"\n" & FENCE_OFF & "\n\"\"\"  ## Text.\nlet b = 1+2  ## Sum.\n"
    check checkFormatting(path, quoted, Kind.NimScript).mapIt((it.line, it.rule)) == @[
      (4, Rule.LinesBlankDefinition), (4, Rule.SpacingExpression),
    ]  # each check reaches line after string


  test "fence crossing bracket leaves whole file as written, and is its one finding":
    let
      path = "curator/overseer/a.nims"
      crossing = "let a = 1+2\nlet m = f(\n  " & FENCE_OFF & "\n  1,  0,\n)\n" & FENCE_ON & "\n"
      plan = fixEntries(BRANCH_CURATOR, [entry(path, crossing)])
    check plan.written.len == 0 and plan.left.mapIt(it.line) == @[2]
    check plan.warned.len == 0  # fence it cannot read is finding, and no warning
    check checkFormatting(path, crossing, Kind.NimScript).mapIt(it.line) == @[2]
    let literal = "let a = 1+2\n#!fix fenced\n"  # would be read back as fenced line
    check fixEntries(BRANCH_CURATOR, [entry(path, literal)]).left.mapIt(it.line) == @[2]


  test "file knoller's fixers do not settle warns by path alone, with no article":
    # Domain: fix that does not settle, and fix that does. No source of suite leaves chain
    #   unsettled, so fix stands for what `formatted` gives.
    const unsettled =
      "File still changes after 3 rounds of fixers, so fix leaves it as written; got `3` rounds."
    check warnUnsettled("a.nim", Fix(source: "a\n", unsettled: unsettled)).mapIt(it.render) ==
        @["a.nim: " & unsettled]  # whole file and no rule, so `koch fix` prints it as knoller
    check warnUnsettled("a.nim", Fix(source: "a\n")).len == 0  # settled source warns of nothing


  test "file fixers do not settle prints and counts as knoller's does, and fails run":
    # Case: `koch fix` printed `b.nim: note: message="…"`, counted it in row of table with no
    #     name, and exited 0 (critic of #1139).
    #   Domain: each form, fix and dry run, file alone and beside rewrite, one file and two.
    #   Domain of exit code: rewrite, refusal, note and unsettled file, each held or not, fix and
    #       dry run.
    const unsettled =
      "File still changes after 3 rounds of fixers, so fix leaves it as written; got `3` rounds."
    let
      one = warnUnsettled("b.nim", Fix(source: "b\n", unsettled: unsettled))
      two = warnUnsettled("c.nim", Fix(source: "c\n", unsettled: unsettled)) & one
      fixed = [initReport("a.nim", 1, Rule.SpacingExpression).toFinding]
      (line_b, line_c) = ("b.nim: unsettled: " & unsettled, "c.nim: unsettled: " & unsettled)
    for is_fixed in [false, true]:
      let
        word = if is_fixed: "fixed" else: "auto"
        outcome = if is_fixed: " fixed" else: " to fix"
        sentence = "1 finding in 1 file: 1 " & word & "; 1 file unsettled."
      check linesFix(fixed, [], one, [], Form.Line, is_fixed) ==
          @["a.nim:1: expression-spacing (X.9)" & outcome, line_b, sentence]  # as knoller prints
      check linesFix(fixed, [], one, [], Form.Terminal, is_fixed) == @[
        "a.nim  :1  expression-spacing (X.9)  1 " & word,
        line_b,
        "",
        "                    auto  manual  note",
        "expression-spacing     1       ·     ·",
        "─".repeat(38),
        "total                  1       0     0",
        "",
        sentence,
      ]  # row, then unsettled file, then table of each rule alone, then sentence
      check linesFix([], [], one, [], Form.Line, is_fixed) ==
          @[line_b, "0 findings; 1 file unsettled."]  # no clean count beside exit 1
      check linesFix([], [], one, [], Form.Terminal, is_fixed) ==
          @[line_b, "", "0 findings; 1 file unsettled."]
      check linesFix([], [], two, [], Form.Line, is_fixed) ==
          @[line_b, line_c, "0 findings; 2 files unsettled."]  # sorted by path
    let
      refused = fixEntries("HEAD", [entry("curator/overseer/src/a.nim", DIRTY)]).refused
      note = @[initReport(
        "b.nim", 1, Rule.FenceHeld, "Fence keeps its lines as written; got lines `1` to `2`."
      ).toFinding]
    # Exit 1 where scope refuses, where file is unsettled, or where dry run leaves change due.
    #   Note fails none.
    for has_rewrite in [false, true]:
      for has_refusal in [false, true]:
        for warned in [newSeq[Finding](), note, one, note & one]:
          for is_fixed in [false, true]:
            let
              rewrites = if has_rewrite: @fixed else: @[]
              refusal = if has_refusal: refused else: @[]
              is_failed = has_refusal or one[0] in warned or (has_rewrite and not is_fixed)
            check codeFix(rewrites, warned, refusal, is_fixed) == ord(is_failed)


  test "fixer that would move fenced lines is skipped, and its finding stays for hand":
    let
      path = "curator/overseer/src/a.nim"
      source = "## Do.\n\n" & STRICT_FUNCS & "\n\nlet a = 1  ## One.\nlet b = f(  ## Rows.\n  " &
        FENCE_OFF &
        "\n  1,  0,\n  " & FENCE_ON & "\n)\n"
    check fixEntries(BRANCH_CURATOR, [entry(path, source)]).written.len == 0  # would re-indent
    check checkIdioms(path, source).len == 1  # bindings finding left


  test "dead export of checker drops its `*` through tree context, where own module calls it":
    let
      path = "curator/overseer/src/a.nim"
      module = "## Do.\n\n" & STRICT_FUNCS & "\n\nfunc f*(): int = 1\n  ## One.\n\n" &
        "let x = f()  ## Value.\n"
      tree = @[entry(path, module), entry("curator/overseer/src/b.nim", "## Do.\n")]
      context = initContext(tree)
      plan = fixEntries(BRANCH_CURATOR, [tree[0]], context = context)
    check plan.written[0].content == module.replace("f*()", "f()")
    check plan.fixed.mapIt(it.line) == @[5]
    check fixEntries(BRANCH_CURATOR, [tree[0]]).written.len == 0  # no context: nothing known
    let again = @[plan.written[0], tree[1]]
    check fixEntries(BRANCH_CURATOR, [again[0]], context = initContext(again)).written.len == 0


  test "fix reads defaults of configurations over modules of project (X.11)":
    let
      constants = "## Do.\n\n" & STRICT_FUNCS & "\n\nconst\n" &
        "  IS_CONFORMAL* {.define: \"a.is_conformal\".} = false  ## Flat parts.\n" &
        "  IS_RIGID* = not IS_CONFORMAL  ## Round parts alone.\n"
      formal = "## Do.\n\n" & STRICT_FUNCS & "\n\ntype Formal*[T] = object  ## Hold parts.\n" &
        "  when IS_CONFORMAL:\n    flat*, round*: T\n  else:\n    round*: T\n"
      tree = @[
        entry("curator/overseer/src/a.nim", constants), entry("curator/overseer/src/b.nim", formal)
      ]
      written = fixEntries(BRANCH_CURATOR, [tree[1]], context = initContext(tree)).written
    check written.len == 1
    check "when IS_RIGID:" in written[0].content and "when IS_CONFORMAL:" notin written[0].content
    check fixEntries(BRANCH_CURATOR, [tree[1]], context = initContext(tree[1 .. 1])).written
      .allIt("when IS_CONFORMAL:" in it.content)  # project holds no constant, so no order


  test "fix reads constants other modules of project export (STYLE.md §3)":
    let
      constants = "## Do.\n\n" & STRICT_FUNCS & "\n\nconst COUNT* = 3  ## Parts.\n"
      branch = "## Do.\n\n" & STRICT_FUNCS & "\n\nimport ./a\n\n\nproc p*() =\n  ## Print.\n" &
        "  if COUNT > 2:\n    echo 1\n"
      tree = @[
        entry("curator/overseer/src/a.nim", constants), entry("curator/overseer/src/b.nim", branch)
      ]
      written = fixEntries(BRANCH_CURATOR, [tree[1]], context = initContext(tree)).written
    check written.len == 1
    check "  when COUNT > 2:" in written[0].content
    check fixEntries(BRANCH_CURATOR, [tree[1]], context = initContext(tree[1 .. 1])).written
      .allIt("  if COUNT > 2:" in it.content)  # project holds no constant, so branch is runtime


  test "landmark index takes alias its project or its library declares, through names of context":
    # Case held: `koch fix` passed no names of package.
    #   So `Grade(0)` at line 139 of `src/pga_visualiser/objects.nim` stayed bare.
    #   Yet alias of library of `pga_visualiser` names it, and knoller writes `Grade.low`
    #       (rule 9 of #443, V.8).
    #   Domain of alias:
    #     In other module of project, and in library of project alone.
    #     In other project, and nowhere.
    let
      alias = "## Do.\n\n" & STRICT_FUNCS & "\n\n" &
          "template vector*[G: Grade | GradeAnti](t: typedesc[G]): G = G(1)\n  ## Alias grade.\n"
      bare = "## Do.\n\n" & STRICT_FUNCS & "\n\nlet VECTOR = Grade(1)  ## Grade of vectors.\n"
      aliased = bare.replace("Grade(1)", "Grade.vector")
      tree = @[
        entry(DIRECTORY_OVERSEER & "/src/a.nim", alias),
        entry(DIRECTORY_OVERSEER & "/src/b.nim", bare)
      ]
      plan = fixEntries(BRANCH_CURATOR, [tree[1]], context = initContext(tree))
    check plan.written.mapIt(it.content) == @[aliased]  # V.8
    check plan.fixed.mapIt((it.line, it.brief)) == @[(5, "landmark-alias (V.8)")]
    let again = @[tree[0]] & plan.written
    check fixEntries(BRANCH_CURATOR, plan.written, context = initContext(again)).written.len == 0
    let
      libraries = {DIRECTORY_OVERSEER & "/overseer.nimble": @[alias]}.toTable
      library = initContext(tree[1..1], libraries = libraries)
    check fixEntries(BRANCH_CURATOR, [tree[1]], context = library).written.mapIt(it.content) ==
        @[aliased]  # library of project alone names alias
    let other = @[entry("curator/beta/src/a.nim", alias), tree[1]]
    check fixEntries(BRANCH_CURATOR, [tree[1]], context = initContext(other)).written.len == 0
    let alone = initContext(tree[1..1])
    check fixEntries(BRANCH_CURATOR, [tree[1]], context = alone).written.len == 0  # no alias


  test "constructor call of form fewer calls take, and index of several aliases, stay for hand":
    # Case held: `koch fix` passed no names of package.
    #   So it never reported `initMatrixViewProjection(camera, …)` at line 860 of
    #       `tests/suites/test_camera.nim` of `pga_visualiser`.
    #   Knoller leaves it for hand, since more calls take dot (rule 15 of #443, STYLE.md §5).
    #   Domain:
    #     Call of form fewer calls take, and call of form more take.
    #     Index whose aliases are several (V.8).
    #     Index inside fence, which its warning counts.
    #     No names.
    #   Fixture holds doc of section in form D1 b of #1020 gives, after `#` and two spaces.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      declaring = entry(
        DIRECTORY_OVERSEER & "/src/a.nim",
        head & "func initPoint*(x: int): int = x\n  ## Point.\n\n" &
        "template one*(t: typedesc[Grade]): Grade = Grade(1)\n  ## One.\n\n" &
        "template first*(t: typedesc[Grade]): Grade = Grade(1)\n  ## First.\n\n" &
        "template second*(t: typedesc[Grade]): Grade = Grade(2)\n  ## Second.\n",
      )
      calling = entry(
        DIRECTORY_OVERSEER & "/src/b.nim",
        head & "let  #  Points.\n  NORTH* = X.initPoint  ## North.\n" &
        "  SOUTH* = Y.initPoint  ## South.\n" &
        "  WEST* = initPoint(Z)  ## West.\n  FIRST* = Grade(1)  ## First.\n\n" & FENCE_OFF &
        "\nlet SECOND* = Grade(2)  ## Mark second.\n" & FENCE_ON & "\n",
      )
      tree = @[declaring, calling]
      plan = fixEntries(BRANCH_CURATOR, [calling], context = initContext(tree))
    check plan.written.len == 0  # no fix writes either
    check plan.left.mapIt((it.line, it.brief)) == @[
      (8, "routine takes one call form on plain first argument across package, where `2` calls " &
        "take dot (STYLE.md §5); got `initPoint(Z)`; help: write the call by dot on its first " &
        "argument, as the package does"),
      (9, "landmark index stands as one of its aliases, `Grade.one` or `Grade.first` (V.8); got " &
        "`Grade(1)`; help: write the landmark index by the alias of its type"),
    ]  # dotted calls take form more calls take, so report none
    check plan.warned.mapIt(it.brief) == @[
      "fence keeps its lines as written, and inside them landmark-alias breaks once at line 12 " &
      "(X.1); got lines `11` to `13`",
    ]  # names reach fence too
    let alone = fixEntries(BRANCH_CURATOR, [calling], context = initContext(tree[1..1]))
    check alone.left.len == 0  # project declares neither constructor nor alias
    check alone.warned.allIt("nothing inside breaks a rule" in it.brief)


  test "fenced call of constructor counts in warning of its fence, as fenced index does":
    # Case of review of record: case of fence held index alone.
    #   So fence that dropped call of constructor passed suite.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      declaring = entry(
        DIRECTORY_OVERSEER & "/src/a.nim", head & "func initPoint*(x: int): int = x\n  ## Point.\n"
      )
      calling = entry(
        DIRECTORY_OVERSEER & "/src/b.nim",
        head & "let\n  NORTH* = X.initPoint  ## North.\n  SOUTH* = Y.initPoint  ## South.\n\n" &
        FENCE_OFF & "\nlet WEST* = initPoint(Z)  ## Mark west.\n" & FENCE_ON & "\n",
      )
      plan = fixEntries(BRANCH_CURATOR, [calling], context = initContext(@[declaring, calling]))
    check plan.left.len == 0
    check plan.warned.mapIt(it.brief) == @[
      "fence keeps its lines as written, and inside them conversion-prefix breaks once at line " &
      "10 (X.1); got lines `9` to `11`",
    ]  # call of form fewer calls take, fenced


  test "index alias edit leaves stays for hand, whatever its place beside written one":
    # Case of critic of wiring: kept report matched edit by line and rule alone.
    #   So where index of several aliases stood before written one, `koch fix` kept report of
    #       written one.
    #     It dropped report of index of several aliases.
    #   Domain: index of several aliases before and after written one.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      declaring = entry(
        DIRECTORY_OVERSEER & "/src/a.nim",
        head & "template vector*(t: typedesc[Grade]): Grade = Grade(1)\n  ## Vector.\n\n" &
        "template two*(t: typedesc[Grade]): Grade = Grade(2)\n  ## Two.\n\n" &
        "template pair*(t: typedesc[Grade]): Grade = Grade(2)\n  ## Pair.\n",
      )
    for order in ["[Grade(1), Grade(2)]", "[Grade(2), Grade(1)]"]:
      let
        given = head & "let PAIR* = " & order & "  ## Pair.\n"
        calling = entry(DIRECTORY_OVERSEER & "/src/b.nim", given)
        plan = fixEntries(BRANCH_CURATOR, [calling], context = initContext(@[declaring, calling]))
      check plan.written.mapIt(it.content) == @[given.replace("Grade(1)", "Grade.vector")]
      check plan.left.mapIt((it.line, it.brief)) == @[(5, "landmark index stands as one of " &
        "its aliases, `Grade.two` or `Grade.pair` (V.8); got `Grade(2)`; help: write the " &
        "landmark index by the alias of its type")]


  test "join of interpolated string stays split in project whose file declares `formatValue`":
    let
      path = "curator/overseer/src/a.nim"
      module = "## Do.\n\n" & STRICT_FUNCS & "\n\nlet m = &\"y is {y}, from \" & $x  ## Text.\n"
      format = "## Do.\n\n" & STRICT_FUNCS & "\n\nproc formatValue*(result: var string; " &
        "value: int; specifier: string) =\n  ## Write value.\n  result.add $value\n"
      tree = @[entry(path, module), entry("curator/overseer/src/b.nim", format)]
    check fixEntries(BRANCH_CURATOR, [tree[0]], context = initContext(tree[0 .. 0])).written[0]
      .content == module.replace("from \" & $x", "from {x}\"")
    check fixEntries(BRANCH_CURATOR, [tree[0]], context = initContext(tree)).written.len == 0


  test "semantic pass settles conversion first; file compiling nowhere is left with its error":
    let
      path = "curator/overseer/src/a.nim"
      module = "## Do.\n\n" & STRICT_FUNCS & "\n\nlet Y = x.float  ## Value.\n"
      queries = queriesSemantic(@[entry(path, module)], [entry(path, module)])
    check queries.len == 1 and queries[0].sites == @[(5, 10), (5, 8)]
    var answer = Answer(path: path)
    answer.symbols[(5, 10)] = Symbol(kind: "skType")
    answer.symbols[(5, 8)] = Symbol(kind: "skLet")
    let
      tree = @[entry(path, module)]
      plan = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree, [answer]))
    check plan.written[0].content == module.replace("x.float", "float(x)")
    check plan.fixed.mapIt(it.brief) == @["type-conversion (STYLE.md §5)"]
    check fixEntries(BRANCH_CURATOR, plan.written).written.len == 0  # second fix writes nothing
    let
      failed = Answer(path: path, reason: "undeclared identifier: 'x'")
      left = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree, [failed]))
    check left.written.len == 0
    check left.left[0].brief.endsWith("got `undeclared identifier: 'x'`")
    check left.left[0].rule == "koch.compile-backend"


  test "private symbol sibling reaches takes its marker, and `{.all.}` reaching none goes, by uses":
    # Case held: `koch fix` passed no uses of private symbols.
    #   So it kept `{.all.}` of line 9 of `tests/suites/test_marker.nim` of `pga_visualiser`.
    #     `{.all.}` reaches none there, and knoller drops it (rule 7 of #443, STYLE.md §5).
    #   Domain:
    #     Symbol sibling reaches, whose trailing doc moves to next line.
    #       So later report names line as given.
    #     `{.all.}` reaching none, and one reaching symbol.
    #     Line holding plain comment, left for hand.
    #     File pass resolved none, which warns.
    #     No uses.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      module = entry(
        DIRECTORY_OVERSEER & "/src/a.nim",
        head & "const LIMIT = 3  ## Limit.\n\nfunc other(x: int): int = x  # Plain.\n" &
        "  ## Same.\n\nlet SUM* = 1+2  ## Sum.\n",
      )
      reaching = entry(
        DIRECTORY_OVERSEER & "/src/b.nim",
        head & "import ./a {.all.}\n\nlet COPY* = LIMIT  ## Copy.\n",
      )
      reaching_none = entry(DIRECTORY_OVERSEER & "/src/c.nim", head & "import ./a {.all.}\n")
      unresolved = entry(DIRECTORY_OVERSEER & "/src/d.nim", head & "import ./a {.all.}\n")
      tree = @[module, reaching, reaching_none, unresolved]
    var uses = initTable[string, Uses]()
    uses[module.path] = Uses()
    for site in [(5, 6), (7, 5)]:
      uses[module.path].privates[site] = UsePrivate(siblings: @["b.nim"])
    uses[reaching.path] = Uses()
    uses[reaching.path].imports[(5, 9)] = true
    uses[reaching_none.path] = Uses()
    uses[reaching_none.path].imports[(5, 9)] = false
    uses[unresolved.path] = Uses(reason: "nimsuggest answered nothing")
    let plan = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree, uses = uses))
    check plan.written.mapIt((it.path, it.content)) == @[
      (
        module.path,
        head & "const LIMIT {.used.} = 3  # Used in `b.nim`.\n  ## Limit.\n\n" &
        "func other(x: int): int = x  # Plain.\n  ## Same.\n\nlet SUM* = 1 + 2  ## Sum.\n",
      ),
      (reaching_none.path, head & "import ./a\n"),
    ]  # STYLE.md §5
    check plan.fixed.mapIt((it.path, it.line, it.brief)) == @[
      (module.path, 5, "marker-used (STYLE.md §5)"),
      (module.path, 10, "expression-spacing (X.9)"),  # line as given, though doc moved below 5
      (reaching_none.path, 5, "marker-used (STYLE.md §5)"),
    ]
    check plan.left.mapIt((it.path, it.line, it.brief)) == @[
      (module.path, 7, "private symbol sibling `b.nim` reaches carries `{.used.}` and comment " &
        "naming sibling (STYLE.md §5); got `func other`; help: mark the symbol `{.used.}`, and " &
        "name `b.nim` in a comment beside it"),
    ]  # plain comment holds line
    check plan.warned.mapIt((it.path, it.line, it.brief)) == @[
      (unresolved.path, 0, "semantic pass resolved no use, so each private symbol and `{.all.}` " &
        "stays as written (STYLE.md §5); got `nimsuggest answered nothing`"),
    ]
    let again = plan.written & @[reaching, unresolved]
    check fixEntries(BRANCH_CURATOR, again, context = initContext(again, again)).written.len == 0
    check fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree)).written.mapIt(
      it.path,
    ) == @[module.path]  # no uses: spacing alone


  test "`proc` compiler proves pure becomes `func`, through pures of context; fenced one stays":
    # Case held: `koch fix` passed no pures.
    #   So it kept `proc pointCorners*()` at line 1390 of `src/pga_visualiser/mesh.nim`.
    #     Compiler checks it as `func`, and knoller writes so (rule 11 of #443, STYLE.md §1).
    #   Domain:
    #     Routine pures prove.
    #     Fenced one, left for hand.
    #     File compiler proved nothing of, which warns.
    #     No pures.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      proven = entry(
        DIRECTORY_OVERSEER & "/src/a.nim",
        head & "proc twice*(x: int): int = x * 2\n  ## Double.\n\n" & FENCE_OFF &
        "\nproc thrice*(x: int): int = x * 3\n  ## Triple.\n" & FENCE_ON & "\n",
      )
      unproven = entry(
        DIRECTORY_OVERSEER & "/src/b.nim", head & "proc half*(x: int): int = x div 2\n  ## Halve.\n"
      )
      tree = @[proven, unproven]
    var pures = initTable[string, Pures]()
    pures[proven.path] = Pures(sites: @[(5, 0), (9, 0)])
    pures[unproven.path] =
      Pures(reason: "source checks clean in no configuration: undeclared identifier: 'x'")
    let plan = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree, pures = pures))
    check plan.written.mapIt((it.path, it.content)) == @[
      (proven.path, proven.content.replace("proc twice", "func twice")),
    ]  # STYLE.md §1
    check plan.fixed.mapIt((it.path, it.line, it.brief)) == @[
      (proven.path, 5, "func-pure (STYLE.md §1)"),
    ]
    check plan.left.mapIt((it.path, it.line, it.brief)) == @[
      (proven.path, 9, "routine with no effect beyond its parameters is `func` (STYLE.md §1); " &
        "got `proc thrice`; expect `func thrice`; help: declare the routine `func`"),
    ]  # fence keeps `proc`, X.1
    check plan.warned.filterIt(it.path == unproven.path).mapIt(it.brief) == @[
      "compiler proved no routine pure, so each `proc` stays as written (STYLE.md §1); got " &
      "`source checks clean in no configuration: undeclared identifier: 'x'`",
    ]
    check fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree)).written.len == 0


  test "`func` taking `ref` or `ptr` becomes `proc`, through pures of context":
    # Ruling `D5 a` of #980: rule 11 writes `proc` for `func` whose parameter type points.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\nimport std/json\n\n"
      pointing = entry(
        DIRECTORY_OVERSEER & "/src/c.nim",
        head & "func size*(n: JsonNode): int = n.len\n  ## Count.\n",
      )
      tree = @[pointing]
    var pures = initTable[string, Pures]()
    pures[pointing.path] = Pures(pointing: @[(7, 0)])
    let plan = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree, pures = pures))
    check plan.written.mapIt((it.path, it.content)) ==
        @[(pointing.path, pointing.content.replace("func size", "proc size"))]  # STYLE.md §1
    check plan.fixed.mapIt((it.path, it.line, it.brief)) ==
        @[(pointing.path, 7, "func-pure (STYLE.md §1)")]


  test "facts of each project read from disk under root, as knoller's command line reads them":
    # Case held: `koch fix` read no uses, pures or library from disk.
    #   So rules 7, 9 and 11 of #443 read nothing there.
    #   Yet knoller's command line reads each (`resolveMarkers`, `resolvePures`, `modulesLibrary`).
    #   Domain:
    #     Private symbol sibling reaches through `{.all.}`.
    #     `proc` compiler proves pure.
    #     Alias of library `nim.cfg` names, which no file of tree holds.
    #     File at root, which lies in no project and asks none.
    let
      root = repoTemp()
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      nimble = "version = \"0.1.0\"\nrequires \"nim == " & compilerRunning().version & "\"\n"
      alias = head & "template vector*[G: Grade | GradeAnti](t: typedesc[G]): G = G(1)\n" &
          "  ## Alias grade.\n"
      tree = @[
        entry("curator/fixture/fixture.nimble", nimble),
        entry(
          "curator/fixture/src/a.nim",
          head & "func helper(x: int): int = x + 1\n  ## Add one.\n\n" &
          "proc twice*(x: int): int = x * 2\n  ## Double.\n",
        ),
        entry(
          "curator/fixture/src/b.nim",
          head & "import ./a {.all.}\n\nlet ONE* = helper(0)  ## One.\n",
        ),
        entry("curator/fixture/src/c.nim", head & "let VECTOR* = Grade(1)  ## Grade of vectors.\n"),
        entry("root.nim", head & "proc thrice*(x: int): int = x * 3\n  ## Triple.\n"),
      ]
    defer: removeDir(root)
    for e in tree: writeInto(root, e.path, e.content)
    writeInto(root, "curator/fixture/nim.cfg", "--path:\"dependencies/library\"\n")
    writeInto(root, "curator/fixture/dependencies/library/algebra.nim", alias)  # git lists none
    discard root.git("add " & tree.mapIt(it.path).join(" "))
    let (uses, pures, libraries) = readFacts(root, tree)
    check uses.getOrDefault(tree[1].path).privates.values.toSeq.mapIt(it.siblings) ==
        @[@["b.nim"]]  # `b.nim` reaches `helper`, which `a.nim` never uses
    check pures.getOrDefault(tree[1].path).sites == @[(8, 0)]
    check "root.nim" notin uses and "root.nim" notin pures  # root lies in no project
    check libraries == {"curator/fixture/fixture.nimble": @[alias]}.toTable
    let
      context = initContext(tree, tree, uses = uses, pures = pures, libraries = libraries)
      written = fixEntries(BRANCH_CURATOR, tree, context = context).written
    check written.mapIt(it.path) == @[tree[1].path, tree[3].path]
    check written.anyIt(
      "func helper(x: int): int {.used.} = x + 1  # Used in `b.nim`." in it.content,
    )  # rule 7
    check written.anyIt("func twice*(x: int): int = x * 2" in it.content)  # rule 11
    check written.anyIt(it.content == tree[3].content.replace("Grade(1)", "Grade.vector"))
    let skipped = readFacts(root, tree, rules = RULES_EVERY - {Rule.UsedMarker, Rule.PureFunc})
    check skipped.uses.len == 0 and skipped.pures.len == 0  # no pass of rule left out runs
    check skipped.libraries == libraries


  test "fix runs no pass, and writes no edit or finding, of rule its rules leave out":
    # Case of critic of #1127: each gate of `koch fix` read `RULES_LIBRARY`.
    #   `RULES_LIBRARY` takes every rule while none is experimental, so no test reached it.
    #   Domain: one rule of each gated pass, left out of every rule:
    #     Rename of cut, of case and of abbreviation.
    #     Conversion in check and in fix.
    #     Alias of landmark, and refusal of entry block.
    #   Test of facts above holds uses and pures.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      words = entry(
        DIRECTORY_OVERSEER & "/src/a.nim", head & "func scalar*(): int = 1\n  ## One.\n")
      glued = entry(DIRECTORY_OVERSEER & "/src/b.nim", head & "const ANTISCALAR* = 2  ## Two.\n")
      cased = entry(DIRECTORY_OVERSEER & "/src/c.nim", head & "let Count* = 3  ## Three.\n")
      short = entry(DIRECTORY_OVERSEER & "/src/d.nim", head & "let CTX* = 4  ## Four.\n")
      tree = @[words, glued, cased, short]
      names = tree.namesEntries(tree)
    for (rule, named) in [
      (Rule.CutName, glued), (Rule.CaseName, cased), (Rule.Abbreviation, short)
    ]:
      check tree.renames([named], [], names).mapIt(it.rename.rule) == @[rule]
      check tree.renames([named], [], names, RULES_EVERY - {rule}).len == 0
    let
      converting = @[entry("curator/fixture/src/a.nim", head & "let Y = x.float  ## Value.\n")]
      checked = checkConversions("/r", converting, ["curator/fixture"])
      unchecked = checkConversions("/r", converting, ["curator/fixture"], RULES_EVERY - {
        Rule.Conversion
      })
    check checked.warned.len == 1  # project pins no compiler, so pass warns
    check unchecked.found.len == 0 and unchecked.warned.len == 0  # pass never runs
    let path = DIRECTORY_OVERSEER & "/src/a.nim"
    var answer = Answer(path: path)
    answer.symbols[(5, 10)] = Symbol(kind: "skType")
    answer.symbols[(5, 8)] = Symbol(kind: "skLet")
    let
      module = @[entry(path, head & "let Y = x.float  ## Value.\n")]
      converted = initContext(module, module, [answer])
      unconverted = initContext(module, module, [answer], rules = RULES_EVERY - {Rule.Conversion})
    check fixEntries(BRANCH_CURATOR, module, context = converted).written.len == 1
    check fixEntries(BRANCH_CURATOR, module, context = unconverted).written.len == 0
    let
      alias = head & "template vector*[G: Grade | GradeAnti](t: typedesc[G]): G = G(1)\n" &
          "  ## Alias grade.\n"
      landmarks = @[
        entry(path, alias),
        entry(DIRECTORY_OVERSEER & "/src/b.nim", head & "let VECTOR = Grade(1)  ## Grade.\n"),
      ]
      aliased = fixEntries(BRANCH_CURATOR, [landmarks[1]], context = initContext(landmarks))
      bare = fixEntries(
        BRANCH_CURATOR,
        [landmarks[1]],
        context = initContext(landmarks, rules = RULES_EVERY - {Rule.AliasLandmark}),
      )
    check aliased.written.len == 1
    check bare.written.len == 0 and bare.fixed.len == 0 and bare.left.len == 0
    let
      held = @[entry(path, head & IMPORT_PROFILER & "\n\n\nwhen isMainModule:\n" &
        "  var count {.global.} = 0\n")]
      unheld = initContext(held, held, rules = RULES_EVERY - {Rule.BlockEntry})
    check fixEntries(BRANCH_CURATOR, held).left.mapIt(it.rule) == @[Rule.BlockEntry.id]
    check fixEntries(BRANCH_CURATOR, held, context = unheld).left.len == 0


  test "abbreviation renames at every use across files, or is refused whole where fix reaches not":
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      a = entry("curator/overseer/src/a.nim", head & "let CTX* = 1  ## Count.\n")
      b = entry("curator/overseer/src/b.nim", head & "import ./a\n\nlet Y = CTX  ## Value.\n")
      tree = @[a, b]
      queries = queriesSemantic(tree, tree)
    check queries.len == 2
    check queries[0].sites == @[(5, 4)] and queries[0].names == @["CONTEXT"]
    check queries[1].sites == @[(7, 8)]
    let declared =
      Symbol(
        kind: "skLet", name: "a.CTX", file: "/r/curator/overseer/src/a.nim", line: 5, column: 4
      )
    var answers = @[Answer(path: a.path), Answer(path: b.path)]
    answers[0].symbols[(5, 4)] = declared
    answers[0].globals["CONTEXT"] = @[]
    answers[1].symbols[(7, 8)] = declared
    let plan = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree, answers))
    check plan.written.len == 2
    check plan.written[0].content == head & "let CONTEXT* = 1  ## Count.\n"
    check plan.written[1].content == head & "import ./a\n\nlet Y = CONTEXT  ## Value.\n"
    check plan.fixed.filterIt(it.brief == "abbreviation (V.6)").len == 2
    let alone = fixEntries(BRANCH_CURATOR, [a], context = initContext(tree, [a], answers))
    check alone.written.len == 0  # rename would write `b.nim`, which fix leaves alone
    check alone.left[0].help == "rename by hand, since it would write `" & b.path &
      "`, which this fix leaves alone"
    check "; got `CTX`; expect `CONTEXT`; help: " in alone.left[0].brief


  test "entry block moves into `proc main` through fix, or stays for hand with its reason":
    let
      path = "curator/overseer/src/a.nim"
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n" & IMPORT_PROFILER & "\n\n"
      plan = fixEntries(
        BRANCH_CURATOR,
        [entry(path, head & "when isMainModule:\n  let count = 1\n  echo count\n")],
      )
    check plan.written.mapIt(it.content) == @[
      head & "\nproc main() =\n  ## TODO: Document.\n  let count = 1\n  echo count\n\n\n" &
        "when isMainModule:\n  main()\n",
    ]  # V.10, and X.2 before routine after imports
    check plan.fixed.mapIt((it.line, it.brief)) == @[
      (9, "entry-block (V.10)"), (0, "definition-blank-lines (X.2)"),
    ]  # blank line before `proc main`, which fix inserts, so at line `0`
    check fixEntries(BRANCH_CURATOR, plan.written).written.len == 0  # second fix writes nothing
    let held = fixEntries(
      BRANCH_CURATOR,
      [entry(path, head & "\nwhen isMainModule:\n  var count {.global.} = 0\n")],
    )  # two blank lines after imports, as X.2 asks, so fix writes nothing
    check held.written.len == 0
    check held.left.mapIt((it.line, it.brief)) == @[
      (10, "entry block (V.10) stays for hand, since move into `proc main` is refused; got " &
        "`count`; help: move the code that binds into `proc main` by hand, since `{.global.}` " &
        "binds at module level alone"),
    ]  # V.10, reason as help, in words knoller gives (#1138)


  test "case renames at every use across files, and entry block moves into `proc main`, in one run":
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      a = entry(
        "curator/overseer/src/a.nim",
        head & "proc Run_all*(): int = 1\n  ## Run.\nconst COUNT* = 2  ## Count.\n",
      )
      b = entry(
        "curator/overseer/src/b.nim",
        head & IMPORT_PROFILER & "\n\nimport ./a\n\nwhen isMainModule:\n" &
          "  let COUNT = Run_all()\n  echo COUNT\n",
      )
      tree = @[a, b]
      queries = queriesSemantic(tree, tree)
    check queries.mapIt((it.path, it.sites, it.names)) == @[
      (a.path, @[(5, 5)], @["runAll"]),  # local `COUNT` of `b.nim` asks no other file
      (b.path, @[(11, 14), (11, 6), (12, 7)], @["count"]),
    ]
    let
      routine =
        Symbol(kind: "skProc", name: "a.Run_all", file: "/r/" & a.path, line: 5, column: 5)
      binding = Symbol(kind: "skLet", name: "b.COUNT", file: "/r/" & b.path, line: 11, column: 6)
    var answers = @[Answer(path: a.path), Answer(path: b.path)]
    answers[0].symbols[(5, 5)] = routine
    answers[0].globals["runAll"] = @[]
    answers[1].symbols[(11, 14)] = routine
    for site in [(11, 6), (12, 7)]: answers[1].symbols[site] = binding
    answers[1].globals["count"] = @[]
    let plan = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree, answers))
    check plan.written.mapIt(it.content) == @[
      head & "proc runAll*(): int = 1\n  ## Run.\n\nconst COUNT* = 2  ## Count.\n",
      head & IMPORT_PROFILER & "\n\nimport ./a\n\n\nproc main() =\n  ## TODO: Document.\n" &
        "  let count = runAll()\n  echo count\n\n\nwhen isMainModule:\n  main()\n",
    ]  # V.1, V.10
    check plan.fixed.mapIt((it.path, it.line, it.brief)) == @[
      (a.path, 5, "name-case (V.1)"),
      (a.path, 7, "definition-blank-lines (X.2)"),
      (b.path, 11, "name-case (V.1)"),
      (b.path, 11, "name-case (V.1)"),
      (b.path, 12, "name-case (V.1)"),
      (b.path, 11, "entry-block (V.10)"),
      (b.path, 0, "definition-blank-lines (X.2)"),
    ]  # each report at line of source as given, by rule knoller's check names
    check plan.left.len == 0
    let again = plan.written
    check again.mapIt(checkNames(it.path, it.content, []).len) == @[0, 0]  # V.1, V.10: none left
    check queriesSemantic(again, again).len == 0  # no rename left for second run to ask
    check fixEntries(BRANCH_CURATOR, again, context = initContext(again, again)).written.len == 0


  test "global breaking case and coining abbreviation takes one rename that settles both rules":
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      a = entry("curator/overseer/src/a.nim", head & "let tmp_dir* = \"a\"  ## Directory.\n")
      b = entry(
        "curator/overseer/src/b.nim", head & "import ./a\n\nlet PATH_HOME = tmp_dir  ## Home.\n"
      )
      tree = @[a, b]
    check queriesSemantic(tree, tree).mapIt((it.path, it.sites, it.names)) == @[
      (a.path, @[(5, 4)], @["TEMPORARY_DIRECTORY"]),
      (b.path, @[(7, 16)], newSeq[string]()),
    ]  # one rename asked, never V.6 spelling `temporary_directory` beside it
    let declared =
      Symbol(kind: "skLet", name: "a.tmp_dir", file: "/r/" & a.path, line: 5, column: 4)
    var answers = @[Answer(path: a.path), Answer(path: b.path)]
    answers[0].symbols[(5, 4)] = declared
    answers[0].globals["TEMPORARY_DIRECTORY"] = @[]
    answers[1].symbols[(7, 16)] = declared
    let plan = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree, answers))
    check plan.written.mapIt(it.content) == @[
      head & "let TEMPORARY_DIRECTORY* = \"a\"  ## Directory.\n",
      head & "import ./a\n\nlet PATH_HOME = TEMPORARY_DIRECTORY  ## Home.\n",
    ]  # V.1, V.6
    check plan.fixed.mapIt(it.brief) == @["name-case (V.1)", "name-case (V.1)"]  # one rename
    check plan.written.mapIt(checkNames(it.path, it.content, []).len) == @[0, 0]  # V.1, V.6


  test "glued `anti` renames at every use where words of project decide its cut, through context":
    # Case held: `koch fix` passed no names of package, so it planned no cut rename.
    #   It left `ANTISCALAR` at line 238 of `tests/suites/test_regressions.nim` of
    #       `curator/knoller`.
    #     Knoller renames it `SCALAR_ANTI` from words of its package (rule 8 of #443, V.2).
    #   Domain:
    #     Word other module of project declares.
    #     Word no module of project declares.
    #     Global breaking case too, whose one rename settles both rules.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      words = entry(
        DIRECTORY_OVERSEER & "/src/a.nim",
        head & "func scalar*(): int = 1\n  ## One.\n\nfunc basis*(): int = 2\n  ## Two.\n",
      )
      glued = entry(
        DIRECTORY_OVERSEER & "/src/b.nim",
        head & "const ANTISCALAR* = 2  ## Two.\n\nlet COUNT* = ANTISCALAR + 1  ## Three.\n",
      )
      cased = entry(DIRECTORY_OVERSEER & "/src/c.nim", head & "let Antibasis* = 3  ## Odd.\n")
      tree = @[words, glued, cased]
    check queriesSemantic(tree, [glued, cased]).mapIt((it.path, it.sites, it.names)) == @[
      (glued.path, @[(5, 6), (7, 13)], @["SCALAR_ANTI"]),
      (cased.path, @[(5, 4)], @["BASIS_ANTI"]),
    ]  # one rename for both rules, never case rename `ANTIBASIS` beside it
    check queriesSemantic(tree[1..2], [glued, cased]).mapIt((it.path, it.names)) ==
        @[(cased.path, @["ANTIBASIS"])]  # no module declares either word, so case rename alone
    var answers = @[Answer(path: glued.path), Answer(path: cased.path)]
    for site in [(5, 6), (7, 13)]:
      answers[0].symbols[site] =
        Symbol(kind: "skConst", name: "b.ANTISCALAR", file: "/r/" & glued.path, line: 5, column: 6)
    answers[0].globals["SCALAR_ANTI"] = @[]
    answers[1].symbols[(5, 4)] =
      Symbol(kind: "skLet", name: "c.Antibasis", file: "/r/" & cased.path, line: 5, column: 4)
    answers[1].globals["BASIS_ANTI"] = @[]
    let
      context = initContext(tree, [glued, cased], answers)
      plan = fixEntries(BRANCH_CURATOR, [glued, cased], context = context)
    check plan.written.mapIt(it.content) == @[
      glued.content.replace("ANTISCALAR", "SCALAR_ANTI"),
      cased.content.replace("Antibasis", "BASIS_ANTI"),
    ]  # V.2, V.1
    check plan.fixed.mapIt((it.path, it.line, it.brief)) == @[
      (glued.path, 5, "name-cut (V.2)"),
      (glued.path, 7, "name-cut (V.2)"),
      (cased.path, 5, "name-case (V.1)"),
    ]  # joined rename takes rule of case, as knoller names it


  test "names read once for projects entries name ask and write what names of whole tree do":
    # Case held: `koch fix` read names of every project twice, once for semantic pass and once for
    #     context.
    #   Yet fixer of file reads names of its own project alone (profile of #1001).
    #   Domain:
    #     Project entry lies in.
    #     Other project, which declares word cut would read.
    #     Library, whose word cut reads none of, since library adds landmarks alone.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      words = entry(
        DIRECTORY_OVERSEER & "/src/a.nim", head & "func scalar*(): int = 1\n  ## One.\n")
      glued = entry(DIRECTORY_OVERSEER & "/src/b.nim", head & "const ANTISCALAR* = 2  ## Two.\n")
      other = entry("curator/teacher/src/c.nim", head & "func basis*(): int = 2\n  ## Two.\n")
      tree = @[words, glued, other]
      names = tree.namesEntries([glued])
      renamed = tree.renames([glued], [], names)
    check tree.namesEntries(tree).len == 2 and names.len == 1  # project of entry alone
    check names == tree[0..1].namesEntries([glued])  # other project changes none
    check queriesSemantic(tree, [glued], [], renamed) == queriesSemantic(tree, [glued])
    check queriesSemantic(tree, [glued], [], renamed).mapIt(it.names) == @[@["SCALAR_ANTI"]]
    let
      vectored = entry(
        DIRECTORY_OVERSEER & "/src/d.nim", head & "const ANTIVECTOR* = 3  ## Three.\n")
      library = {toSeq(names.keys)[0]: @[head & "func vector*(): int = 3\n  ## Three.\n"]}.toTable
    check tree.renames([vectored], [], tree.namesEntries([vectored], library)).len == 0  # no word
    var answers = @[Answer(path: glued.path)]
    answers[0].symbols[(5, 6)] =
      Symbol(kind: "skConst", name: "b.ANTISCALAR", file: "/r/" & glued.path, line: 5, column: 6)
    answers[0].globals["SCALAR_ANTI"] = @[]
    let
      once = initContext(tree, [glued], answers, [], initTable[string, Uses](),
        initTable[string, Pures](), names, renamed)
      plan = fixEntries(BRANCH_CURATOR, [glued], context = once)
    check plan.written.mapIt(it.content) == @[glued.content.replace("ANTISCALAR", "SCALAR_ANTI")]
    check plan == fixEntries(BRANCH_CURATOR, [glued], context = initContext(tree, [glued], answers))


  test "cut rename keeps word that glossary of project lists, as case rename of overseer keeps it":
    # Case of critic of wiring: no case held which words cut rename keeps.
    #   So cut taking jargon alone passed suite.
    #   Glossary of project lists `tmp`, which V.6 spells out elsewhere.
    #   Domain: glossary of project, and none.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      words = entry(
        DIRECTORY_OVERSEER & "/src/a.nim", head & "func scalar*(): int = 1\n  ## One.\n")
      glued = entry(
        DIRECTORY_OVERSEER & "/src/b.nim", head & "const ANTISCALAR_TMP* = 2  ## Two.\n")
      glossary = entry(DIRECTORY_OVERSEER & "/" & GLOSSARY_ROOT,
        "# Glossary\n\n" & HEADING_STANDARDS & "\n\n- `tmp`: temporary.\n")
    check queriesSemantic(@[words, glued, glossary], [glued]).mapIt(it.names) ==
        @[@["SCALAR_ANTI_TMP"]]  # V.2, word glossary lists stays
    check queriesSemantic(@[words, glued], [glued]).mapIt(it.names) ==
        @[@["SCALAR_ANTI_TEMPORARY"]]  # V.2 and V.6 in one rename


  test "rename fix cannot prove stays for hand with its reason, and asks semantic pass nothing":
    # Case of critic of #1127: record of audit says each tool gives reason of refused rename as
    #     help.
    #   Knoller does so, and `koch fix` gave it in message, with no help and no value expected.
    let
      path = "curator/overseer/src/a.nim"
      source = "## Do.\n\n" & STRICT_FUNCS & "\n\ntype Def {.importc: \"b3Def\".} = object" &
        "  ## Body.\n" &
        "  enableSleep {.importc.}: bool  ## Whether body sleeps.\n"
      tree = @[entry(path, source)]
      plan = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree))
    check queriesSemantic(tree, tree).len == 0  # refused already, so nothing asked
    check plan.written.len == 0
    check plan.left.mapIt((it.line, it.brief)) == @[
      (6, "name case (V.1) stays for hand, since fix refuses rename to `enable_sleep`; got " &
        "`enableSleep`; expect `enable_sleep`; help: rename by hand, since foreign code reads " &
        "name through `importc`"),
    ]  # V.1; reason is help, as knoller gives it


  test "rename whose new name stands asks for another name, and expects none, as knoller does":
    # Case of critic of #1127: help named `scalar_anti` where file holds `scalarAnti`.
    #   Nim reads it as `scalar_anti`.
    #   Finding expected name fix refused (`pga/algebra.nim:190` at `7ef9f4db`).
    #   Domain: new name standing in file in other spelling, through semantic pass.
    #   Rename refused before pass is held above.
    let
      head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
      words = entry(
        DIRECTORY_OVERSEER & "/src/a.nim", head & "func scalar*(): int = 1\n  ## One.\n")
      glued = entry(
        DIRECTORY_OVERSEER & "/src/b.nim",
        head & "type ScalarAnti* = int  ## One.\n\nconst ANTISCALAR* = 2  ## Two.\n",
      )
      tree = @[words, glued]
    var answers = @[Answer(path: glued.path)]
    answers[0].symbols[(7, 6)] =
      Symbol(kind: "skConst", name: "b.ANTISCALAR", file: "/r/" & glued.path, line: 7, column: 6)
    answers[0].globals["SCALAR_ANTI"] = @[]
    let plan = fixEntries(BRANCH_CURATOR, [glued], context = initContext(tree, [glued], answers))
    check plan.written.allIt("SCALAR_ANTI" notin it.content)
    check plan.left.mapIt((it.line, it.brief)) == @[
      (7, "name cut (V.2) stays for hand, since fix refuses rename to `SCALAR_ANTI`; got " &
        "`ANTISCALAR`; help: rename by hand to another name, since Nim reads `SCALAR_ANTI` as " &
        "`ScalarAnti`, which already stands in `" & glued.path & "`"),
    ]  # V.2; spelling file holds, and no value expected, since fix refused that very name


  test "rename refused for its new name itself asks for another, and expects none, as knoller does":
    # Case of #1138, part 2: `renames` dropped `is_clash` of each refused case rename.
    #   So fix expected acronym or routine of entry block that it refused.
    #   Domain: each of four.
    #     Text refuses keyword and `result`.
    #     Case rename refuses acronym and routine of entry block.
    let head = "## Do.\n\n" & STRICT_FUNCS & "\n\n"
    for (source, reason) in [
      ("proc p() =\n  ## Run.\n  let Type = 1\n  discard Type\n", "`type` is keyword"),
      ("proc p() =\n  ## Run.\n  let Result = 1\n  discard Result\n",
       "`result` names implicit result of routine"),
      ("proc do_x_y*() = discard\n  ## Run.\n", "`doXY` reads `XY` as acronym"),
      ("when isMainModule:\n  let MAIN = 1\n  echo MAIN\n", "`main` names routine of entry block"),
    ]:  # 4 refusals of new name itself; clash of cut, and of name out of case, not covered yet
      let
        tree = @[entry("curator/overseer/src/a.nim", head & source)]
        left = fixEntries(BRANCH_CURATOR, tree, context = initContext(tree, tree)).left
        refused = left.filterIt(("since " & reason) in it.brief)
      checkpoint reason
      check refused.len == 1  # V.1
      check refused.allIt("; expect `" notin it.brief)  # V.1; fix refused that very name
      check refused.allIt(
        ("; help: rename by hand to another name, since " & reason) in it.brief
      )  # V.1


  test "rename whose new name stands in declaring file is refused by text first, as knoller does":
    # Case of critic of #1128 (M1): knoller refused rename of `buf` to `buffer` by text before
    #     any compiler call.
    #   It did so since `buffer` stands in declaring file.
    #   `koch fix` asked semantic pass first and gave its reason:
    #     `declaring file does not compile on its pin`, expecting `buffer`, where file compiles on
    #         no backend (input `c1`).
    #     `would shadow`, where `buffer` is global (input `c2`).
    #   Ruling D1 of #1128: both refuse by text first.
    #   Domain: both inputs, through real compiler and command line of knoller.
    #   Each tool names path as its scope does, knoller from project and `koch` from root.
    let
      nimble = "version = \"0.1.0\"\nrequires \"nim == " & compilerRunning().version & "\"\n"
      path = "curator/fixture/src/a.nim"
    for (source, is_compiling) in [
      (STRICT_FUNCS & "\n\nfunc scaled*(buf: int): int =\n  ## Scale.\n  let buffer = 2\n" &
        "  buf * buffer + missing\n", false),  # `c1`
      (STRICT_FUNCS & "\n\nlet buffer* = 3  ## Buffer.\n\nfunc scaled*(buf: int): int =\n" &
        "  ## Scale.\n  buf * 2\n", true),  # `c2`
    ]:
      let
        root = repoTemp()
        tree = @[entry("curator/fixture/fixture.nimble", nimble), entry(path, source)]
        entries = tree[1 .. 1]
      for e in tree: writeInto(root, e.path, e.content)
      discard root.git("add " & tree.mapIt(it.path).join(" "))
      var
        toolchains = initToolchains()
        listings = Listings()
      let
        plans = [(path, source)].planRenames([], "", root, toolchains, listings).filterIt(
          it.rename.name == "buf"
        )  # `c2` also renames global `buffer` by case, which neither tool refuses
        names = tree.namesEntries(entries)
        renamed = tree.renames(entries, [], names)
        answers = resolve(root, tree, tree.queriesSemantic(entries, [], renamed))
        context = initContext(tree, entries, answers, [], initTable[string, Uses](),
          initTable[string, Pures](), names, renamed)
        left = fixEntries(BRANCH_CURATOR, entries, context = context).left.filterIt(
          it.rule == Rule.Abbreviation.id
        )
      check answers.mapIt(it.reason.len == 0) == @[is_compiling]  # pass answers as found
      check plans.len == 1 and plans[0].is_clash
      check plans[0].helpRefused == "rename by hand to another name, since `buffer` already " &
        "stands in `src/a.nim`"  # knoller names path from project
      check left.len == 1
      check left[0].help == plans[0].helpRefused.replace("`src/a.nim`", "`" & path & "`")  # V.6
      check left[0].expected == plans[0].expectedRefused  # none, since fix refused that name
      removeDir(root)


  test "needless parentheses go where parser of project's pin proves it, one run for each pin":
    var pins: seq[string]
    let
      other = GROUPED.replace("@(x) + @(x[0])", "@(y) + @(y[0])")
      tree = treeGood().with(
        entry("curator/beta/beta.nimble", TEXT_NIMBLE.replace(PIN, COMMIT)),
        entry(DIRECTORY_OVERSEER & "/src/a.nim", GROUPED),
        entry(DIRECTORY_OVERSEER & "/src/b.nim", other),
        entry("curator/beta/src/a.nim", GROUPED),
      )
      entries = tree[^3 .. ^1]
      stub = proc (pin: string): Prover =
        pins.add pin
        result = proc (sources: seq[string]): Proving =
          Proving(answers: sources.mapIt(it.groupsCandidate.filterIt(it.got notin
            ["(x[0])", "(y[0])"]).mapIt(it.opening[0])))
    let unanswered = fixEntries(BRANCH_CURATOR, entries)
    check unanswered.written.len == 0  # nothing proven, nothing written
    check unanswered.asked.mapIt(it[0]) == entries.mapIt(it.path)  # each source asks
    let (fix, failures) = fixProven(BRANCH_CURATOR, tree, entries, [], initContext(tree), stub)
    check failures.len == 0
    check pins[0 .. 1] == @[PIN, COMMIT]  # first round: one run for each pin, project's own
    check fix.written.mapIt(it.content) == @[
      GROUPED.replace("@(x) +", "@x +"), other.replace("@(y) +", "@y +"),
      GROUPED.replace("@(x) +", "@x +"),
    ]  # group parser refuses stays
    check fix.fixed.filterIt("needless-parentheses" in it.brief).len == 3
    check fix.asked.len == 0
    let again = fixProven(BRANCH_CURATOR, tree, fix.written, [], initContext(tree), stub)
    check again.fix.written.len == 0  # second fix writes nothing


  test "where no compiler serves pin, nothing goes, and one warning says why":
    let
      tree = treeGood().with(entry("tools/a.nim", GROUPED))
      broken = proc (pin: string): Prover =
        result = proc (sources: seq[string]): Proving =
          Proving(answers: newSeq[seq[int]](sources.len), failure: "Compiler failed; got `x`.")
    let (fix, failures) = fixProven(BRANCH_CURATOR, tree, [tree[^1]], [], initContext(tree), broken)
    check fix.written.len == 0 and fix.fixed.len == 0
    check failures.mapIt((it.rule, it.brief)) ==
      @[("needless-parentheses", "compiler failed; got `x`")]  # checker pin asked
    let unpinned = treeGood().without(DIRECTORY_OVERSEER & "/overseer.nimble").with(
      entry("koch2.nim", GROUPED),
    )
    let alone =
      fixProven(BRANCH_CURATOR, unpinned, [unpinned[^1]], [], initContext(unpinned), broken)
    check alone.fix.written.len == 0
    check alone.failures.mapIt(it.brief) ==
      @["parser proved no removal, since project pins no compiler; got `koch2.nim`"]


  test "nimble file whose copy `atlas.lock` holds is never written, and read by no layout check":
    let
      nimble =
        entry(DIRECTORY_ALPHA & "/alpha.nimble", "version = \"0.1.0\" \nlet a = 1+2  ## Sum.\n")
      tree = @[nimble, entry(DIRECTORY_ALPHA & "/atlas.lock", LOCK)]
    check tree.nimblesLocked == @[nimble.path]
    let plan = fixEntries(BRANCH_CONTRIBUTOR, [nimble], tree.nimblesLocked)
    check plan.written.len == 0 and plan.left.len == 1 and "atlas.lock" in plan.left[0].brief
    check plan.left.anyIt(it.rule == "koch.locked-nimble")
    check checkFormatting(tree).len == 0  # silent on it
    check checkFormatting(@[nimble]).len == 1  # read where no lock holds its copy
    check fixEntries(BRANCH_CONTRIBUTOR, [nimble]).written.len == 1


  test "fix of entries that asked alone gives same fix as fix of every entry, each round":
    # Entries under two pins, some asking parser over two rounds.
    #   One asks through its fence alone, and some ask nothing.
    let
      other = GROUPED.replace("@(x) + @(x[0])", "@(y) + @(y[0])")
      fenced = "## Do.\n\n" & STRICT_FUNCS & "\n\n#!fix off\nlet b = @(x) + 1\n#!fix on\n"
      tree = treeGood().with(
        entry("curator/beta/beta.nimble", TEXT_NIMBLE.replace(PIN, COMMIT)),
        entry(DIRECTORY_OVERSEER & "/src/a.nim", GROUPED),
        entry(DIRECTORY_OVERSEER & "/src/b.nim", DIRTY),
        entry("curator/beta/src/c.nim", other & "let t = a+b\n"),
        entry("curator/beta/src/d.nim", fenced),
        entry("curator/beta/src/e.nim", "## Do.\n\n" & STRICT_FUNCS & "\n\nlet z = 1\n"),
        entry("curator/beta/README.md", "# Beta\n"),
      )
      entries = tree[^6 .. ^1]
      asking = entries.filterIt(fixEntries(BRANCH_CURATOR, [it]).asked.len > 0)
    check asking.mapIt(it.path) == @[
      DIRECTORY_OVERSEER & "/src/a.nim", "curator/beta/src/c.nim", "curator/beta/src/d.nim",
    ]  # some entries ask, and some do not
    var calls = 0
    let
      stubbed = proc (sources: seq[string]): Proving =
        Proving(answers: sources.mapIt(
          it.groupsCandidate.filterIt(it.got notin ["(x[0])", "(y[0])"]).mapIt(it.opening[0]),
        ))
      counted = proc (pin: string): Prover =
        result = proc (sources: seq[string]): Proving =
          inc calls
          stubbed(sources)
      broken = proc (pin: string): Prover =
        result = proc (sources: seq[string]): Proving =
          Proving(answers: newSeq[seq[int]](sources.len), failure: "Compiler failed; got `x`.")
      commit_broken = proc (pin: string): Prover =
        if pin == COMMIT: broken(pin) else: counted(pin)
    for provers in [counted, broken, commit_broken]:
      let
        proven = fixProven(BRANCH_CURATOR, tree, entries, [], initContext(tree), provers)
        reference = fixEvery(BRANCH_CURATOR, tree, entries, [], initContext(tree), provers)
      check proven.fix.written.mapIt((it.path, it.content)) ==
          reference.fix.written.mapIt((it.path, it.content))
      for (fast, every) in [
        (proven.fix.fixed, reference.fix.fixed),
        (proven.fix.refused, reference.fix.refused),
        (proven.fix.left, reference.fix.left),
        (proven.fix.warned, reference.fix.warned),
      ]:
        check fast.mapIt(it.render) == every.mapIt(it.render)
      check proven.fix.asked == reference.fix.asked
      check proven.failures == reference.failures
    check calls >= 4  # askers asked again in second round, under both loops
