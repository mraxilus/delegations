## Hold each part finding of each rule gives (#1127).
##   Parts are:
##     Column and span, where its check knows where it stands.
##     Value its rule asks for.
##     Help, what reader does.
##   Part check does not know stays empty (ruling D3 of #1002, option `a`).
##   Each rule takes source that breaks it, run through its own check.
##     Each finding of rule there holds its parts in order.
##   Case held: of 143 calls of `initReport`, 3 gave value, none gave column or span, and 3 gave
##       help.
##     So terminal form showed neither marker nor `expect` of most findings.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, tables, unittest]
import ../../src/knoller/[
  alignment, articles, blanks, chain, claims, commands, configurations, constructors, conversions,
  cuts, declarations, entry, fences, form, generations, idioms, landmarks, markers, messages, names,
  outlines, parentheses, precedence, prefixes, purity, reports, sentences, skips, spacing, stages,
  staging, symbols, targets, verbs, waits, wrapping,
]
import ./sources


type Parts = tuple[column, span: int, expected: Option[string], help: string]
  ## Define parts of finding beside its message: place, value rule asks for, and help.


const  #  Hold lines and values whose parts of finding suite reads.
  NONE = none(string)  ## Give value of finding whose rule asks for none.
  CODE_ABOVE = "      check camera.placed(framed).pivot =~ camera.pivot"
    ## Quote code of line whose trailing comment widens it, as `test_form.nim` holds it.
  COMMENT_ABOVE = "# Orbit turned; what it turns about did not."  ## Quote that trailing comment.
  WIDE = "é ".repeat(49) & "ééé"  ## Hold line of 101 runes, in more bytes.
  GUARD_JOINED = "when compileOption(\"profiler\"): import std/nimprof"
    ## Spell profiler import joined onto one line.
  NIMBLE = "a.nimble"  ## Name nimble file above each path of sample, so `tests/` lies in package.
  STAGED = "func anchor(): int {.compileTime.} = 0\n"
    ## Declare member carrying its own `compileTime`, which stages family of its module.
  ALGEBRA =
    "const\n  IS_CONFORMAL* {.define: \"pga.is_conformal\".} = false\n" &
    "  IS_RIGID* = not IS_CONFORMAL\n"
    ## Quote configuration constants of PGA library, as `test_configurations.nim` holds them.
  HELP_STRICT = "put `" & STRICT_FUNCS & "` before the imports of the module"
    ## Give help of module whose `strictFuncs` stands late or nowhere.
  DECLARING = "func initElement*(b: Basis, scalar = 1.0): Multivector = discard\n"
    ## Declare constructor of package in module, as `test_constructors.nim` holds it.
  CALLING = "let a = b.initElement\nlet c = d.initElement\nlet e = initElement(f)\n"
    ## Hold calls of that constructor: two by dot, one prefix.
  MARKED = "import ./[algebra {.all.}]\n\nfunc twice(n: int): int = n * 2\n"
    ## Hold module whose `{.all.}` reaches nothing, and whose private routine sibling reaches.
  GENERATED =
      "when IS_CONFORMAL:\n  defineOperator(\n    symbols = \"|∘²\",\n" &
      "    docs = \"\"\"Get round weight squared norm of multivector,\n" &
      "  as squared size of round weight components.\"\"\",\n" &
      "    cayley = CAYLEYS_NORM_SQUARED.weight.round,\n    as_unary = true,\n  )\n"
    ## Hold generated doc of `pga/operators.nim` as `test_outlines.nim` quotes it.
    ##   Wrap of doc is moved to two spaces deep, so summary runs on (D1 of #1235).
  SUM = "  let depth = offset_x * bounds.forward.x + offset_y * bounds.forward.y + " &
    "offset_z * bounds.forward.z\n"
    ## Quote line of 101 runes that no call split fits, as `test_wrapping.nim` holds it.
  RULES_WITHOUT_FINDING = {Rule.TabInString}
    ## Mark rule whose fixer writes what finding of other rule names: tab in string is `tab`.


func parts(report: Report): Parts =
  ## Read parts of report beside its message.
  (report.column, report.span, report.expected, report.help)


func found(rule: Rule): seq[Report] =
  ## Run check of rule on source that breaks it, and keep each finding of rule, in order.
  let reports =
    case rule
    of Rule.FileEnding:
      checkForm("a.txt", "") & checkForm("a.txt", "x") & checkForm("a.txt", "x\n\n")
    of Rule.LineEnding, Rule.Tab, Rule.WhitespaceTrailing:
      checkForm("a.txt", "é\tx = 1 \t\r\n")
    of Rule.LineWidth: checkForm("a.txt", WIDE & "\n")
    of Rule.CommentTrailing:
      checkComments("a.nim", "let é = 1 # One.\nlet b = 2# Two.\n")
    of Rule.CommentAbove:
      checkCommentsAbove("a.nim", CODE_ABOVE & "  " & COMMENT_ABOVE & "\n")
    of Rule.SpacingBanner:
      checkBanners("a.nim", "x = 1\n\n\n#[ Section ]#\ny = 2\n")
    of Rule.Fence:
      checkFence("a.nims", "var M = f(\n  #!fix off\n  1,  0,\n)\n#!fix on\n".fence)
    of Rule.FenceHeld:
      checkFenceHeld("a.nims", "#!fix off\nlet a = 1+2\n#!fix on\n", Dialect.Script)
    of Rule.LinesBlankTest:
      checkBlanks("tests/test_a.nim", "import std/unittest\nsuite \"A\":\n  test \"a\":\n" &
        "    check true\n", "a.nimble")
    of Rule.LinesBlankHelper:
      checkBlanks("a.nim", "proc f() =\n  proc g() =\n    discard\n\n\n  g()\n")
    of Rule.LinesBlankDefinition:
      checkDefinitions("a.nim", "func f*(): int =\n  1\n\nfunc g*(): int =\n  2\n")
    of Rule.ArticleInComment: checkArticles("a.nim", "let a = 1  # Read the end.\n")
    of Rule.FormComment:
      checkClaims("a.nim", "let é = 1  # Used in cayleys.nim.\n") &
        checkClaims("a.nim", "proc f() =\n  ## convert basis to index\n  discard\n") &
        checkClaims("a.nim", "## Read file of\n") &
        checkClaims("a.nim", "## Read file.\n## then write it.\n")
    of Rule.ImportBracket, Rule.RankImport:
      checkIdioms("a.nim", STRICT_FUNCS & "\nimport ./b\nimport std/[os, math]\n")
    of Rule.BindingsSingle: checkIdioms("a.nims", "let a = 1\nlet b = 2\n", Dialect.Script)
    of Rule.KeysStub:
      checkKeysStub("tests/test_a.nim", "discard \"\"\"\ncmd: \"nim c -r $file\"\n" &
        "batchable: false\n\"\"\"\n", NIMBLE)
    of Rule.StrictFuncs:
      checkIdioms("a.nim", "import std/os\n") &
        checkIdioms("a.nim", "import std/os\n" & STRICT_FUNCS & "\n")
    of Rule.ReturnResult:
      checkIdioms("a.nims", "proc f(): int =\n  return result\n", Dialect.Script)
    of Rule.ConsumerUsed, Rule.PushForeign:
      checkIdioms("a.nims", "func f() {.used.} = discard\n{.push inline.}\nfunc g() = discard\n" &
        "{.pop.}\n", Dialect.Script)
    of Rule.SeedRandom:
      checkIdioms(
        "tests/suites/test_x.nim", "import std/random\nlet x = rand(1)\n", nimble = NIMBLE
      )
    of Rule.HeaderStub:
      checkIdioms("tests/test_x.nim", "include \"suites.nim\"\n", nimble = NIMBLE)
    of Rule.OutputDebug:
      checkIdioms("tests/suites/test_x.nim", "test \"a\":\n  echo x\n", nimble = NIMBLE) &
        warnDebug("a.nim", "proc f() =\n  debugEcho x\n", "")
    of Rule.BracketsImport, Rule.BracketModule:
      checkBracketsImport("a.nim", "import std/os\nimport std/math\n") &
        checkBracketsImport("a.nim", "import std/[os]\n")
    of Rule.ImportProfiler:
      checkProfiler("a.nim", GUARD_JOINED & "\n") &
        checkProfiler("src/a.nim", "let a = 1\n", NIMBLE)
    of Rule.ListUnordered: checkLists("a.nim", "func f() {.noinit, inline.} = discard\n")
    of Rule.BlockEntry:
      checkBlockEntry("a.nim", "when isMainModule:\n  let a = 1\n") &
        checkBlockEntry("a.nim", "when isMainModule:\n  var count {.global.} = 0\n")
    of Rule.CallGeneration:
      checkGenerations("a.nim", "let a = 1\ndiscard MESHES.emitObject(placed)\n")
    of Rule.CommandDotted: checkCommands("a.nim", "proc p() =\n  x.f(g(a))\n")
    of Rule.BlockConfiguration:
      let configurations = readConfigurations([ALGEBRA])
      checkConfigurations("a.nim", "type\n  F*[T] = object\n    when IS_CONFORMAL:\n" &
        "      flat*: T\n    else:\n      round*: T\n", configurations) &
        checkConfigurations("a.nim", "when IS_CONFORMAL:\n  func a*() = discard\n\n\n" &
          "when IS_CONFORMAL:\n  func b*() = discard\n", configurations)
    of Rule.ReasonSkip:
      checkSkips("tests/suites/test_x.nim", "suite \"A\":\n  test \"a\":\n    skip()\n" &
        "  test \"b\":\n    check true  # TODO: Read more.\n" &
        "  when defined(js):\n    test \"c\":\n      check true\n", NIMBLE)
    of Rule.WaitFixed: checkWaits("viewer/tests/test_view.nim", "sleep(10)\n")
    of Rule.FamilyCompileTime:
      checkFamilies("a.nim", STAGED & "func c(): int =\n  1\nconst C = c()\n") &
        checkFamilies("a.nim", "func f(): int {.compileTime, inline.} = 1\n")
    of Rule.StaticWhen: checkBranches("a.nim", "proc p() =\n  if X:\n    echo 1\n", @["X"])
    of Rule.CommentStage:
      checkStages("a.nim", "proc p() =\n  ## Do.\n  # Walk.\n  for i in 0..2:\n" &
        "    let a = i\n\n    let b = a  # Why.\n    let c = b\n    echo c\n")
    of Rule.Abbreviation: checkNames("x.nim", "proc f(buf: int) = discard\n", [])
    of Rule.VerbAction:
      checkNames("x.nim", "proc getGrade() = discard\n", []) &
        checkNames("x.nim", "template defineKind(name: untyped) = discard\n", [])
    of Rule.SuffixRoutine: checkNames("x.nim", "func gradeOf(m: int): int = m\n", [])
    of Rule.SuffixGeneric:
      checkNames("x.nim", "type ProverOf* = proc (pin: string): int {.closure.}\n", [])
    of Rule.NameCollection:
      checkNames("x.nim", "type\n  Mesh* = object\n  MeshSet* = object\n", [])
    of Rule.TableLookup: checkNames("x.nim", "const LUT_GRADE = 1\n", [])
    of Rule.HeadRepresentation:
      checkNames("x.nim", "proc f(b: int) =\n  let string_b = $b\n", [])
    of Rule.NameBoolean:
      checkNames("x.nim", "func mixed(m: int): bool = true\n", []) &
        checkNames("x.nim", "proc run() =\n  let gated = true\n", [])
    of Rule.Notation: checkNames("x.nim", "var 𝐧 = 1\n", [])
    of Rule.CaseName: checkNames("x.nim", "proc f(Count: int) = discard\n", [])
    of Rule.CaseMember: checkNames("x.nim", "type Space = enum\n  base, Anti\n", [])
    of Rule.LetterPlaceholder: checkNames("x.nim", "proc f[Key](x: Key) = discard\n", [])
    of Rule.WordGlobal: checkNames("x.nim", "type Algebra = int\nconst ALGEBRA = 1\n", [])
    of Rule.CutName:
      checkCuts("a.nim", "proc p() =\n  let antiscalar = 1\n", [], ["scalar"])
    of Rule.AliasLandmark:
      checkLandmarks("a.nim", "if b.grade == Grade(1): discard\n", landmarksDeclared([ALIASES]))
    of Rule.PrefixConversion:
      checkConstructors("a.nim", CALLING, callsConstructor([DECLARING, CALLING])) &
        checkPrefixes("a.nim", "let m = (a + b).toMultivector\n")
    of Rule.Conversion:
      var answer = Answer(path: "a.nim")
      answer.symbols[(1, 10)] = Symbol(kind: "skType")
      answer.symbols[(1, 8)] = Symbol(kind: "skLet")
      checkConversions("a.nim", "let y = x.float\n", answer)
    of Rule.UsedMarker:
      var uses = Uses()
      uses.privates[(3, 5)] = UsePrivate(siblings: @["cayleys.nim"])
      uses.imports[(1, 10)] = false
      checkMarkers("a.nim", MARKED, uses)
    of Rule.PureFunc:
      checkPure("a.nim", "proc f(x: int): int = x\nfunc g(r: ref int): int = r[]\n",
        Pures(sites: @[(1, 0)], pointing: @[(2, 0)]))
    of Rule.ValueMessage: checkMessages("a.nim", "doAssert x, &\"Bad; got {manner}.\"\n")
    of Rule.EchoMessage:
      checkEchoes("a.nim", "doAssert x, &\"Bad {a}; got `{b}`.\"\n") &
        checkEchoes("a.nim", "doAssert x, &\"{n=} must be one.\"\n")
    of Rule.BracesInterpolation:
      checkInterpolations("a.nim", "let m = &\"y is {y}, from \" & $x\n")
    of Rule.SpacingExpression: checkSpacing("a.nim", "let x = a+b\n")
    of Rule.AndWithOr: checkMixtures("a.nim", "if a and b or c: discard\n")
    of Rule.NotOverBinary: checkNegations("a.nim", "let x = not a == b\n")
    of Rule.SubjectTarget: checkTargets("a.nim", "let m = toMultivector(eye)\n")
    of Rule.ParenthesesNeedless:
      const grouped = "let c = (m) * n\n"
      checkParentheses("a.nim", grouped, Proofs(answers: {grouped: @[8]}.toTable))
    of Rule.DocMissing: checkDocsMissing("a.nim", "proc f() = discard\n")
    of Rule.VerbDoc: checkDocsUnverbed("a.nim", "const 𝐦 = 1  ## Vector of origin.\n")
    of Rule.LinesSentence:
      checkSentences("a.nim", "## Hold word\n##     word\n##     end.\n")
    of Rule.AlignmentTable:
      checkAlignment("a.nim", "## |--|--|\n## |é|a|\n## |a |b|\n## |a|\n## |-|--|\n")
    of Rule.PositionDoc:
      checkDocs("a.nim", "import std/math\n\n## Define order.\ntype Order = int\n")
    of Rule.DefaultLiteral: checkDefaults("a.nim", "proc f(n: int = 1) = discard\n")
    of Rule.OutlineDoc: checkOutlines("a.nim", "# TODO: Fit.\n#       Child.\n")
    of Rule.SummaryDoc:
      checkOutlines("a.nim", "proc f() =\n  ## Do one thing.\n  ## Do other thing.\n" &
        "  discard\n") &
        checkOutlines("a.nim", "proc f() =\n  ## Do one thing and\n  ## other thing.\n" &
          "  discard\n") & checkOutlines("a.nim", GENERATED)
    of Rule.SeparatorsParameter: checkSeparators("a.nim", "proc f(a: int; b: string) = discard\n")
    of Rule.SeparatorsTuple: checkSeparators("a.nim", "type T = tuple[a: int; b: string]\n")
    of Rule.WrappingSignature:
      checkSignatures("a.nim", "func f(\n    a: int, b: int\n): int =\n  a\n")
    of Rule.WrappingCall: checkCalls("a.nim", "foo(\n  a,\n  b\n)\n")
    of Rule.WrappingOperator: checkCalls("a.nim", SUM)
    of Rule.IndentContinuation:
      checkContinuations("a.nim", "let x = a +\n  b\n") &
        checkContinuations("a.nim", "let x = (\n  a xor\n      b\n)\n")
    of Rule.TabInString: @[]
  reports.filterIt(it.rule == rule)



suite "Internal: Parts":
  test "form of text gives place of each rune that breaks it, and help":
    # Domain: each finding of `checkForm`, each in line holding rune of more bytes before it.
    check Rule.FileEnding.found.mapIt(it.parts) == @[
      (0, 0, NONE, "give the file its text, or remove the file"),
      (0, 0, NONE, "end the file with one newline"),
      (0, 0, NONE, "remove each blank line at the end of the file"),
    ]  # whole file, so no place
    check Rule.LineEnding.found.mapIt(it.parts) ==
      @[(10, 1, some("LF"), "end the line with LF alone")]  # CR itself
    check Rule.Tab.found.mapIt(it.parts) ==
      @[(2, 1, NONE, "write spaces in place of the tab")]  # first tab, in runes
    check Rule.WhitespaceTrailing.found.mapIt(it.parts) ==
      @[(8, 3, NONE, "remove the whitespace at the end of the line")]  # space, tab and CR
    check Rule.LineWidth.found.mapIt(it.parts) == @[(101, 1, some("at most 100"),
      "break the line by hand, or put a block of fixed shape between `#!fix off` and `#!fix on`")]


  test "comment off its gap, or widening its line, gives place of gap or of comment":
    check Rule.CommentTrailing.found.mapIt(it.parts) == @[
      (10, 1, some("2"), "put two spaces before the `#` of the comment"),  # gap of one space
      (10, 1, some("2"), "put two spaces before the `#` of the comment"),  # marker, no gap
    ]
    check Rule.CommentAbove.found.mapIt(it.parts) == @[(
      CODE_ABOVE.len + 3, COMMENT_ABOVE.len, NONE, "move the comment to its own line above"
    )]  # comment from its marker to end of line


  test "blank lines give count rule asks, and help naming what they stand beside":
    check Rule.SpacingBanner.found.mapIt(it.parts) == @[
      (0, 0, some("3"), "put three blank lines before the banner"),
      (0, 0, some("1"), "put one blank line after the banner"),
    ]
    check Rule.LinesBlankTest.found.mapIt(it.parts) ==
      @[(0, 0, some("3"), "put three blank lines before the suite")]
    check Rule.LinesBlankHelper.found.mapIt(it.parts) == @[
      (0, 0, some("1"), "put one blank line on each side of the helper"),
      (0, 0, some("1"), "put one blank line on each side of the helper"),
    ]
    check Rule.LinesBlankDefinition.found.mapIt(it.parts) ==
      @[(0, 0, some("2"), "set the blank lines before the definition to the count expected")]


  test "fence gives help where fix cannot read it, and note of fence asks no fix":
    check Rule.Fence.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "close the fence inside the bracket, string or comment that it opens in")]
    check Rule.FenceHeld.found.mapIt(it.parts) == @[(0, 0, NONE, "")]  # note gives no help


  test "comment gives help, and place and value of each word claim or span breaks":
    check Rule.ArticleInComment.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "drop each article from the comment")]  # text read whole, so no place
    check Rule.FormComment.found.mapIt(it.parts) == @[
      (22, 11, some("`cayleys.nim`"), "put the path in backticks"),
      (6, 7, some("Convert"), "open the claim with a capital letter"),
      (28, 1, NONE, "close the claim with a period"),  # past last word, where period stands
      (16, 1, NONE, "write the claim to its end, and close it with a period"),  # where it ends
      (4, 4, NONE, "open the line with a capital letter, or join it to the sentence above"),
    ]


  test "idioms of imports, bindings, pragmas and modules give value and help, and place in line":
    check Rule.ImportBracket.found.mapIt(it.parts) ==
      @[(0, 0, some("math, os"), "sort the modules of the bracket")]
    check Rule.RankImport.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "move the import above each import of lower rank")]
    check Rule.BindingsSingle.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "join the bindings under one `let`")]
    check Rule.StrictFuncs.found.mapIt(it.parts) ==
      @[(0, 0, NONE, HELP_STRICT), (0, 0, NONE, HELP_STRICT)]  # missing, then late
    check Rule.ReturnResult.found.mapIt(it.parts) == @[(3, 13, NONE,
      "write `return` alone to exit early, or end the routine on its value")]
    check Rule.ConsumerUsed.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "name the consumer of the symbol in a comment after `{.used.}`")]
    check Rule.PushForeign.found.mapIt(it.parts) == @[(1, 15, NONE,
      "write each pragma on its declaration, and remove `{.push.}` and `{.pop.}`")]
    check Rule.BracketsImport.found.mapIt(it.parts) == @[(0, 0, some("import std/[math, os]"),
      "join the imports of the directory into one bracket")]
    check Rule.BracketModule.found.mapIt(it.parts) ==
      @[(0, 0, some("import std/os"), "drop the bracket of the one module")]
    check Rule.ImportProfiler.found.mapIt(it.parts) == @[
      (0, 0, some("2"), "put `import std/nimprof` on its own line, under " &
        "`when compileOption(\"profiler\"):`"),
      (0, 0, NONE, "put `when compileOption(\"profiler\"):` right after the pragmas, and " &
        "`import std/nimprof` on its own line under it"),
    ]
    check Rule.ListUnordered.found.mapIt(it.parts) ==
      @[(12, 14, some("inline, noinit"), "sort the list, bare pragmas first")]


  test "tests and stubs give place of what breaks them, and help; note of output asks no fix":
    check Rule.KeysStub.found.mapIt(it.parts) == @[
      (13, 2, NONE, "remove `-r` from `cmd`"),  # flag itself, past its space
      (0, 0, NONE, "remove the line of `batchable`"),
    ]
    check Rule.SeedRandom.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "seed the generator once, as `randomize(0)` does")]
    check Rule.HeaderStub.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "open the stub with its testament header")]
    check Rule.OutputDebug.found.mapIt(it.parts) == @[
      (3, 6, NONE, "label the output, or print it only under a condition that fails"),
      (3, 11, NONE, ""),  # note of debug output asks no fix
    ]
    check Rule.ReasonSkip.found.mapIt(it.parts) == @[
      (5, 6, NONE, "give the reason of the skip in a comment on its line, or on the line above"),
      (0, 0, NONE, "write the gap as a test of its own that calls `skip()`"),
      (0, 0, NONE, "give the gate an `else` branch that calls `skip()` with its reason"),
    ]
    check Rule.WaitFixed.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "wait on condition, or advance clock check moves")]


  test "entry, calls, configurations and stages give help, with place and value where known":
    check Rule.BlockEntry.found.mapIt(it.parts) == @[
      (0, 0, NONE, "move the code that binds into `proc main`"),
      (0, 0, NONE, "move the code that binds into `proc main` by hand, since `{.global.}` " &
        "binds at module level alone"),
    ]  # fix refuses second, and help says why (#1127)
    check Rule.CallGeneration.found.mapIt(it.parts) ==
      @[(9, 17, NONE, "write the call as a prefix call, its receiver as first argument")]
    check Rule.CommandDotted.found.mapIt(it.parts) == @[
      (3, 9, NONE, "write a space in place of `(` of the dotted call, and remove its `)`")]
    check Rule.BlockConfiguration.found.mapIt(it.parts) == @[
      (0, 0, NONE, "put the block of the configuration that the build gets by default first"),
      (0, 0, NONE, "join the two blocks into one block of the configuration"),
    ]
    check Rule.FamilyCompileTime.found.mapIt(it.parts) == @[
      (0, 0, NONE, "add `compileTime` to the pragmas of the routine"),
      (0, 0, NONE, "remove each runtime pragma from the routine"),
    ]
    check Rule.StaticWhen.found.mapIt(it.parts) == @[
      (0, 0, some("when X"), "write `when` in place of `if`, since the build fixes the condition")]
    check Rule.CommentStage.found.mapIt(it.parts) == @[
      (5, 9, NONE, "open the paragraph with a comment that names the purpose of its stage")]


  test "names give place of name on its line, help, and name rule asks where it gives one":
    check Rule.Abbreviation.found.mapIt(it.parts) ==
      @[(8, 3, some("buffer"), "spell each word of the name in full")]
    check Rule.VerbAction.found.mapIt(it.parts) == @[
      (6, 8, NONE, "name the action by an imperative verb, and the property by a bare noun"),
      (10, 10, NONE, "name the routine by the verb of its kind"),
    ]
    check Rule.SuffixRoutine.found.mapIt(it.parts) ==
      @[(6, 7, NONE, "drop `Of` from the name of the routine")]
    check Rule.SuffixGeneric.found.mapIt(it.parts) == @[(6, 8, NONE,
      "drop `Of` from the name of the type, or give its bare name to the alias of its instance")]
    check Rule.NameCollection.found.mapIt(it.parts) ==
      @[(3, 7, NONE, "name the collection by the plural of its member")]
    check Rule.TableLookup.found.mapIt(it.parts) ==
      @[(7, 9, NONE, "name the table `lut_<value>_by_<key>`")]
    check Rule.HeadRepresentation.found.mapIt(it.parts) ==
      @[(7, 8, NONE, "lead the name with the value that it holds")]
    check Rule.NameBoolean.found.mapIt(it.parts) == @[
      (6, 5, NONE, "name the predicate `is…` in camel case"),
      (7, 5, NONE, "open the name with `is_`, `as_`, `should_`, `found_` or `has_`"),
    ]
    check Rule.Notation.found.mapIt(it.parts) ==
      @[(5, 1, NONE, "give the global the case of its kind, or make it immutable")]  # in runes
    check Rule.CaseName.found.mapIt(it.parts) ==
      @[(8, 5, some("count"), "rename it to the case of its kind")]
    check Rule.CaseMember.found.mapIt(it.parts) ==
      @[(3, 4, some("Base"), "rename it to the case of its kind")]
    check Rule.LetterPlaceholder.found.mapIt(it.parts) ==
      @[(8, 3, NONE, "name the placeholder by one capital letter")]  # letter is choice
    check Rule.WordGlobal.found.mapIt(it.parts) ==
      @[(7, 7, NONE, "give the global a word that no type takes")]
    check Rule.CutName.found.mapIt(it.parts) ==
      @[(7, 10, some("scalar_anti"), "rename it to put its words in the order of the cut")]


  test "landmarks, calls, conversions, markers and pure routines give place, value and help":
    check Rule.AliasLandmark.found.mapIt(it.parts) ==
      @[(15, 8, some("Grade.vector"), "write the landmark index by the alias of its type")]
    check Rule.PrefixConversion.found.mapIt(it.parts) == @[
      (9, 14, NONE, "write the call by dot on its first argument, as the package does"),
      (9, 21, some("toMultivector(a + b)"), "write the conversion as a prefix call"),
    ]  # call of constructor, then `to<Target>` of compound argument
    check Rule.Conversion.found.mapIt(it.parts) ==
      @[(9, 7, some("float(x)"), "write the conversion as a prefix call")]
    check Rule.UsedMarker.found.mapIt(it.parts) == @[
      (6, 5, NONE, "mark the symbol `{.used.}`, and name `cayleys.nim` in a comment beside it"),
      (11, 7, some("algebra"), "drop `{.all.}` from the import"),
    ]
    check Rule.PureFunc.found.mapIt(it.parts) == @[
      (1, 4, some("func f"), "declare the routine `func`"),
      (1, 4, some("proc g"),
        "declare the routine `proc`, since it takes a `ref` or `ptr` parameter"),
    ]


  test "messages and expressions give place of what breaks them, value fix writes, and help":
    check Rule.ValueMessage.found.mapIt(it.parts) ==
      @[(24, 8, some("`{manner}`"), "put the value in backticks")]
    check Rule.EchoMessage.found.mapIt(it.parts) == @[
      (19, 3, some("`{a}`"), "put the value in backticks"),
      (15, 4, some("`{n=}`"), "put the value in backticks"),
      (15, 4, NONE, "reword the message, so that its claim comes before its value"),
    ]  # value that opens claim, bare too, then claim it opens, at that value
    check Rule.BracesInterpolation.found.mapIt(it.parts) == @[(9, 23,
      some("&\"y is {y}, from {x}\""),
      "write each value inside braces of the interpolated string, and drop each `&`")]
    check Rule.SpacingExpression.found.mapIt(it.parts) ==
      @[(10, 1, NONE, "put one space on each side of the operator")]  # operator between gaps
    check Rule.AndWithOr.found.mapIt(it.parts) ==
      @[(4, 7, NONE, "put each run of `and` in parentheses")]
    check Rule.NotOverBinary.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "put the expression that `not` reads in parentheses, as `not (a == b)`")]
    check Rule.SubjectTarget.found.mapIt(it.parts) == @[
      (9, 18, some("eye.toMultivector"), "write the subject first, then `.` and the call")]
    check Rule.ParenthesesNeedless.found.mapIt(it.parts) ==
      @[(9, 3, some("m"), "remove the parentheses")]


  test "docs, separators and wraps give help, with place and value where their check knows it":
    check Rule.DocMissing.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "write a doc that says what the declaration is or does")]
    check Rule.PositionDoc.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "move the doc to the place that the message names")]
    check Rule.VerbDoc.found.mapIt(it.parts) == @[(17, 6, NONE, "open the doc with a verb that " &
      "completes `This declaration exists to …`, or with `TODO:` while it waits for text")]
    check Rule.DefaultLiteral.found.mapIt(it.parts) ==
      @[(9, 6, some("n = 1"), "drop the type of the parameter, since its default fixes it")]
    check Rule.OutlineDoc.found.mapIt(it.parts) == @[(2, 7, some("3"),
      "indent the nuance two spaces past where the text of its parent starts")]  # its spaces
    check Rule.SummaryDoc.found.mapIt(it.parts) == @[
      (6, 15, NONE, "indent the next claim two spaces deeper than the summary line"),
      (6, 16, NONE, "end the sentence of the summary line, or wrap it four spaces deeper"),
      (12, 48, NONE, "end the summary line of `docs` with `.`, or wrap it four spaces deeper " &
        "inside one `\"\"\"` string"),
    ]  # text of second summary, of summary run on, and first literal of generated doc
    check Rule.LinesSentence.found.mapIt(it.parts) == @[(4, 9, some("at most 2"),
      "split the sentence, so that each part takes at most 2 lines")]  # text of first line
    check Rule.AlignmentTable.found.mapIt(it.parts) == @[
      (8, 1, some("2"),
        "end cell in spaces up to bar of its column, or widen column in each row"),
      (4, 3, some("7"),
        "give row as many characters as separator row, with one cell for each column"),
      (5, 1, some("2"),
        "fill cell with `-` up to bar of its column, or widen column in each row"),
    ]  # second cell, whole row, then separator; row with symbol passes
    check Rule.SeparatorsParameter.found.mapIt(it.parts) == @[(14, 1, some(","), "write `,` there")]
    check Rule.SeparatorsTuple.found.mapIt(it.parts) ==
      @[(22, 1, some(","), "write `,` between the fields of the tuple")]
    check Rule.WrappingSignature.found.mapIt(it.parts) == @[(0, 0, some("1"),
      "keep the signature on one line where it fits, else put its parameters on one line of " &
        "their own, else one group on each line")]
    check Rule.WrappingCall.found.mapIt(it.parts) == @[(0, 0, some("1"),
      "keep the call on its line where it fits, else put one argument on each line")]
    check Rule.WrappingOperator.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "break the line after its operator of lowest precedence")]
    check Rule.IndentContinuation.found.mapIt(it.parts) == @[
      (0, 0, some("4"), "indent the line 4 spaces more than its statement line"),
      (0, 0, some("0"), "indent the line no deeper than the line where its first piece opens"),
    ]


  test "each rule gives help, and place whole or none (#1127)":
    # Domain: every rule.
    #   Case over every rule builds `found`, so rule added without source that breaks it fails to
    #       compile.
    #   Each rule but one whose finding other rule names gives finding there, each with help.
    #   Part check does not know stays empty, never in range.
    for rule in Rule:
      let found = rule.found
      check (found.len > 0) == (rule notin RULES_WITHOUT_FINDING)
      for report in found:
        check report.help.len > 0 or rule in {Rule.FenceHeld, Rule.OutputDebug}  # note asks none
        check (report.column == 0) == (report.span == 0)  # place holds both, or neither
        check report.expected.isNone or report.expected.get.len > 0
