## Hold idiom checks of knoller, those static pass of `curator/audit` reads.
##   Hold idiom fixers too where fix leaves source as written, tracing their reports.
##   Tests that also read check of audit stay there, in `test_idioms.nim`.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[idioms, reports]


const  #  Name nimble file of fixture, and count lines above its body.
  LINES_HEAD = 4  ## Count lines `module` puts before body: doc, blank, pragma, blank.
  NIMBLE = "x.nimble"  ## Name nimble file of package at root, which each path here lies in.


func module(body: string): string =
  ## Wrap body in smallest module passing pragma rule.
  "## Do one thing.\n\n" & STRICT_FUNCS & "\n\n" & body


func fixed(source: string): Fix =
  ## Fix idioms of source, as `koch fix` does.
  fixIdioms("a.nim", source)


func reported(path, source: string): seq[(Rule, string)] =
  ## Read rule and message of each idiom check reports over source.
  checkIdioms(path, source, nimble = NIMBLE).mapIt (it.rule, it.brief)



suite "Idioms":
  test "STYLE.md §2 used pragma carries comment naming its consumer":
    check reported("a.nim", module("func f() {.used.} = discard\n")) == @[
      (Rule.ConsumerUsed, "`{.used.}` carries comment naming its consumer; help: name the " &
        "consumer of the symbol in a comment after `{.used.}`"),
    ]
    check checkIdioms("a.nim", module("func f() {.used.} = discard\n"))[0].line == LINES_HEAD + 1
    check reported("a.nim", module("func f() {.used.} = discard  # Used in b.nim.\n")).len == 0
    check reported("a.nim", module("{.used.}\n")).len == 0  # module pragma, not symbol
    check reported("a.nim", module("let s = \"{.used.}\"\n")).len == 0  # string unread


  test "STYLE.md §2 push stands only over foreign bindings, which pop closes":
    let ordinary = module("{.push inline.}\nfunc f() = discard\n{.pop.}\n")
    check reported("a.nim", ordinary) == @[
      (
        Rule.PushForeign,
        "`{.push.}` stands only over foreign bindings, which `{.pop.}` closes; got " &
          "`{.push inline.}`; help: write each pragma on its declaration, and remove `{.push.}` " &
          "and `{.pop.}`",
      ),
    ]
    let foreign = module("{.push importc, header: \"<x.h>\".}\nproc f()\n{.pop.}\n")
    check reported("a.nim", foreign).len == 0
    let below = module("{.push header: \"<x.h>\".}\nproc f() {.importc.}\n{.pop.}\n")
    check reported("a.nim", below).len == 0  # mark under push counts too


  test "STYLE.md §2 push over any foreign mark of one list passes, and name holding one does not":
    # Case held: marks stood three times, apart (#557).
    #   `FOREIGN_MARKS` here matched as substrings of block, beside `declared.nim` and
    #       `curator/audit` names.
    #   `{.push importobjc.}` was finding, and routine named `importcount` passed push of `inline`.
    #   Domain is each pragma of one list, and each name beside pragmas that holds one.
    for mark in ["dynlib", "exportc", "exportcpp", "extern", "header", "importc", "importcpp",
                 "importjs", "importobjc"]:
      check reported("a.nim", module("{.push " & mark & ".}\nproc f()\n{.pop.}\n")).len == 0
    let named = module("{.push inline.}\nproc importcount() = discard\n{.pop.}\n")
    check reported("a.nim", named).mapIt(it[0]) == @[Rule.PushForeign]  # name marks nothing


  test "STYLE.md §6 suite importing std/random seeds it":
    let unseeded = module("import std/[random, unittest]\n\nlet x = rand(1)\n")
    check reported("tests/suites/test_x.nim", unseeded) == @[
      (Rule.SeedRandom, "suite seeds `std/random`, as `randomize(0)` does; got `no seed`; " &
        "help: seed the generator once, as `randomize(0)` does"),
    ]
    check checkIdioms("tests/suites/test_x.nim", unseeded, nimble = NIMBLE)[0].line == 0  # file
    check reported("tests/suites/test_x.nim", unseeded.replace("let x", "randomize(0)\nlet x"))
      .len == 0
    check reported("tests/suites/test_x.nim", unseeded.replace("rand(1)", "initRand(7)")).len == 0
    check reported("tests/suites/test_x.nim", module("import std/random\n")).len == 1  # alone
    check reported("src/x.nim", unseeded).len == 0  # outside `tests/`, rule is silent


  test "STYLE.md §6 stub carries testament header":
    let header = "discard \"\"\"\naction: run\ncmd: \"nim c $options $file\"\n\"\"\"\n"
    check reported("tests/test_x.nim", header & module("include \"suites.nim\"\n")).len == 0
    check reported("tests/test_x.nim", module("include \"suites.nim\"\n")) ==
      @[(Rule.HeaderStub, "test stub carries testament header; help: open the stub with its " &
        "testament header")]
    check reported("tests/suites/test_x.nim", module("")).len == 0  # suite is not stub
    check reported("src/test_x.nim", module("")).len == 0  # outside `tests/`, no stub


  test "STYLE.md §6 stub of category opens with header, at any depth, and takes stub rules":
    # Case held (#443): stub one level down took no stub rule, as `isStub` read `tests/test_*.nim`
    #     alone.
    #   Case is `tests/rga3d/test_rga3d.nim` of PGA library.
    #   `test_regressions.nim` holds case end to end.
    #   Domain: depth, name and header of file inside category, beside flat stub.
    let
      header = "discard \"\"\"\naction: run\ncmd: \"nim c -r $options $file\"\n\"\"\"\n"
      body = module("include \"../suites.nim\"\n")
      rules_stub = @[Rule.KeysStub]  # stub takes profiler import from suite it includes (§3)
    for (path, source, rules) in [
      ("tests/rga3d/test_rga3d.nim", header & body, rules_stub),
      ("tests/rga3d/deep/test_rga3d.nim", header & body, rules_stub),  # two levels down
      ("tests/suites/test_names.nim", body, @[]),  # suite opens with no header, so no stub
      ("tests/rga3d/rga3d.nim", header & body, @[]),  # name opens no `t`
      ("tests/rga3d/test_rga3d.nim", "## Do.\n" & header & body, @[]),  # header below first line
      ("tests/test_x.nim", header & body, rules_stub),  # child of `tests`
      ("tests/test_x.nim", body, @[Rule.HeaderStub]),  # header or not
    ]:
      let found = checkIdioms(path, source, nimble = NIMBLE) & checkProfiler(path, source, NIMBLE)
      check found.mapIt(it.rule) == rules


  test "STYLE.md §3 stub that includes its suite takes profiler import from it":
    # Ruling on report of PGA library: each of eight stubs includes `tests/suites.nim`.
    #   `tests/suites.nim` carries import, so stub needs none.
    #   Domain: what makes one module of stub and suite.
    let header = "discard \"\"\"\naction: run\n\"\"\"\n"
    for (body, count) in [
      ("include \"../suites.nim\"\n", 0),  # one module of both
      ("include suites\n", 0),
      ("import ./suites/test_a\n", 1),  # import compiles apart, so stub carries its own
      ("when defined(x):\n  include \"suites.nim\"\n", 1),  # include of one configuration
      ("# include \"suites.nim\"\n", 1),  # comment includes nothing
    ]:
      let found = checkProfiler("tests/rga3d/test_rga3d.nim", header & module(body), NIMBLE)
      check found.len == count


  test "VIII.5 test echo of unlabelled value is debug output; label or condition passes":
    let debug = module("test \"a\":\n  echo x\n")
    check reported("tests/suites/test_x.nim", debug) == @[
      (
        Rule.OutputDebug,
        "test leaves no debug output; got `echo x`; help: label the output, or print it only " &
          "under a condition that fails",
      ),
    ]
    check checkIdioms("tests/suites/test_x.nim", debug, nimble = NIMBLE)[0].line == LINES_HEAD + 2
    check reported("tests/suites/test_x.nim", module("test \"a\":\n  echo \"x: \", x\n")).len == 0
    let diagnostic = module("test \"a\":\n  if x > 1:\n    echo x\n")
    check reported("tests/suites/test_x.nim", diagnostic).len == 0
    check reported("src/x.nim", debug).len == 0  # program may print


  test "idioms read each rule static pass reads, test rules in test file alone":
    let breach = "import std/[strutils, os]\nlet a = 1\nlet b = 2\nfunc f(): int =\n" &
      "  return result\n{.push inline.}\n{.pop.}\necho a\n"
    check checkIdioms("a.nim", breach).mapIt(it.rule) == @[
      Rule.StrictFuncs, Rule.ImportBracket, Rule.BindingsSingle, Rule.PushForeign,
      Rule.ReturnResult,
    ]  # order of static pass: fixers reach first five, then none
    check checkIdioms("tests/test_a.nim", breach, nimble = NIMBLE).mapIt(it.rule) == @[
      Rule.StrictFuncs, Rule.ImportBracket, Rule.BindingsSingle, Rule.PushForeign,
      Rule.ReturnResult, Rule.HeaderStub, Rule.OutputDebug,
    ]  # stub adds header and debug output



suite "Idiom fixes":
  test "return result whose place reads no one fix stays, finding and all":
    for left in [
      "func f(): int =\n  return result\n",  # only statement: body would go empty
      "func f(): int =\n  result = 1\n  return result  # Done.\n",  # comment would lose its line
      "func f(): int =\n  result = 1\n  # Hand back.\n  return result\n",  # comment names nothing
      "template t(): int =\n  result = 1\n  return result\n",  # template returns from its caller
    ]:
      check fixed(module(left)).source == module(left)


  test "return result of name that routine binds itself stays, and is no finding":
    # Case as found (K13 of #1549): fixer dropped `return result` where body binds its own `result`.
    #   So routine compiled, and returned zero in place of value.
    # Domain:
    #   Each form that binds name, alone, among others, nested, in section and in backticks.
    #   Each as Nim compares names; return ending routine, and one leaving early.
    for binding in [
      "  var result = 3\n  inc result\n", "  let result = 3\n", "  const result = 3\n",
      "  var result {.used.} = 3\n", "  var a, result: int\n", "  var resu_lt = 3\n",
      "  var a {.used.}, result: int\n", "  let `result` = 3\n", "  let (a, result) = (1, 3)\n",
      "  let (a, (b, result)) = (1, (2, 3))\n", "  let (a,\n       result) = (1, 3)\n",
      "  let (`type`, result) = (1, 6)\n", "  let (\n    result, b) = (6, 1)\n",
      "  var\n    a = 1\n    result = a + 2\n", "  let\n    (a, result) = (1, 3)\n",
      "  var  # Note.\n    result\n      = 3\n", "  var a, b: int; var result = 3\n",
      "  template result(): int = 3\n", "  func result(): int = 3\n",
    ]:
      let ending = module("func f(): int =\n" & binding & "  return result\n")
      check fixed(ending).source == ending
      check Rule.ReturnResult notin checkIdioms("a.nim", ending).mapIt(it.rule)
      let early = module(
        "func f(a: int): int =\n" & binding & "  if a > 1:\n    return result\n  4\n"
      )
      check fixed(early).source == early


  test "return result in block that binds that name, or in template, stays":
    # Cases as found (review of #1693, 2026-12-24): each compiled as `return`, and gave other value.
    # Domain:
    #   Block whose head binds name, and call whose block can bind name that it takes.
    #     Call in parentheses or in command form, alone or after `=`, `discard` or other branch.
    #     Head on one line, and over lines that comma or bracket continues.
    #   Template and macro, whose `return` leaves routine that calls them.
    #   Routine nested between binding and return, at indent of return's block and deeper.
    for body in [
      "  for result in 1..3:\n    return result\n",
      "  for i, (b, result) in [(1, 5)]:\n    return result\n",
      "  if true:\n    var result = 5\n    return result\n",
      "  if (let result = 5; result > 1):\n    return result\n",
      "  while (let result = 5; result > 1):\n    return result\n",
      "  try: discard\n  except ValueError as result:\n    return result\n",
      "  own(result):\n    return result\n",
      "  own(1, result):\n    if true:\n      return result\n",
      "  own(result, 6):\n    return result\n",
      "  own(name = result):\n    return result\n",
      "  own result:\n    return result\n",
      "  own 1, result:\n    return result\n",
      "  1.own result:\n    return result\n",
      "  own 1,\n      result:\n    return result\n",
      "  own(1,\n    result):\n    return result\n",
      "  own(\n    1, result\n  ):\n    return result\n",
      "  own(result) do:\n    return result\n",
      "  own(1, result, block:\n    return result\n  )\n",
      "  own(name = result, body = block:\n    return result\n  )\n",
      "  discard own(result):\n    return result\n",
      "  let a = own(result):\n    return result\n",
      "  if a: discard\n  else: own(result):\n    return result\n",
      "  if a: own(result):\n    return result\n",
      "  block early: own(result):\n    return result\n",
      "  own(result):\n    discard\n  do:\n    return result\n",
      "  var result = 3\n  template early() =\n    if true:\n      return result\n  early()\n",
      "  var result = 3\n  proc g() = discard\n  if true:\n    return result\n",
      "  var result = 3\n  if true:\n    proc g() = discard\n  if true:\n    if true:\n" &
          "      return result\n",
    ]:
      let source = module("func f(): int =\n" & body & "  4\n")
      check fixed(source).source == source
      check Rule.ReturnResult notin checkIdioms("a.nim", source).mapIt(it.rule)
    for keyword in ["template", "macro"]:
      let source = module(keyword & " f(): untyped =\n  if true:\n    return result\n")
      check fixed(source).source == source


  test "return result goes below routine that binds that name, and where call reads it":
    # Domain:
    #   Signature on one line, closing on `)`, on `]` and on `.}`, below routine that binds name.
    #   Name as argument in condition, receiver, value, index and assignment.
    #     Condition alone, after `=`, and above branch that holds line.
    #   Name in head of call around routine that holds `result` of its own.
    let above = "func f(): int =\n  var result = 3\n  return result\n\n\n"
    for head in ["func g(): int =\n", "func g(\n  a: int\n): int =\n",
                 "func g[\n  T\n](a: T): T =\n", "func g(a: int): int {.\n  inline\n.} =\n"]:
      let body = head & "  result = 1\n  if result > a:\n    return result\n  4\n"
      check fixed(module(above & body)).source ==
          module(above & body.replace("return result", "return"))
    for body in [
      "  result = 1\n  if f(result):\n    ", "  let a = (b, result)\n  if a:\n    ",
      "  result.each(a):\n    ", "  for a in f(result, 1):\n    ", "  g(a, result)\n  if a:\n    ",
      "  let a = 1\n  result = a\n  if a > 1:\n    ",
      "  let a = if f(result):\n    ",
      "  case f(result)\n  of 1:\n    ", "  if f(result): discard\n  else:\n    ",
      "  own(result.len):\n    ",
      "  own(result):\n    func h(): int =\n      if a:\n        ",
      "  let b = g(if a:\n      return result\n    else: 3)\n  if a:\n    ",
    ]:
      let source = module("func g(): int =\n" & body & "return result\n  4\n")
      check fixed(source).source == source.replace("return result", "return")


  test "return result after call that can give value becomes bare return, so value stays":
    # Case as found (review of #1693, 2026-12-24): without that line, routine gave value of `h(8)`.
    # Domain:
    #   Body that assigns `result` at its indent, in branch and in loop.
    #   Body that assigns it nowhere, in nested routine, under `finally` and in branch of `when`.
    #   Last statement that is call, or whose branches each give value.
    #   Last statement that gives none: keyword, `if` alone and call on `result`.
    #   Each pair as Nim 2.4.4 read it, over 572 bodies built and run with line and without it.
    for last in ["h(8)\n", "h 8\n", "a.h\n", "h(\n    8\n  )\n", "block:\n    h(8)\n",
                 "if a:\n    h(8)\n  else:\n    h(9)\n", "let b = 1; h(8)\n",
                 "case a\n  of 1: h(8)\n  of 2: h(9)\n", "try:\n    h(8)\n  finally: g()\n",
                 "when a:\n    h(8)\n", "when a:\n    h(8)\n  elif b:\n    h(9)\n"]:
      for (body, is_kept) in [
        ("inc result\n", true), ("proc g(): int =\n    result = 1\n", true),
        ("when a: discard\n  else:\n    result = 1\n", true),
        ("try: g()\n  finally:\n    result = 1\n", true),
        ("result = 1\n", false), ("if a:\n    result = 1\n", false),
        ("for i in 1..2:\n    if a:\n      result = i\n", false),
      ]:
        let source = module("func f(a: int): int =\n  " & body & "  " & last)
        check fixed(source & "  return result\n").source ==
            source & (if is_kept: "  return\n" else: "")
    for last in ["let b = 1\n", "discard h(8)\n", "result.add 1\n",
                 "result.add(\n    1\n  )\n", "for i in 1..2:\n    h(i)\n",
                 "if a:\n    h(8)\n"]:
      let source = module("func f(a: int): int =\n  inc result\n  " & last)
      check fixed(source & "  return result\n").source == source


  test "report after deleted line names line of source as given":
    let body = "func f(): int =\n  result = 1\n  return result\n\nlet a = 1\nlet b = 2\n"
    check fixed(module(body)).fixed.mapIt(it.line) ==
      @[LINES_HEAD + 3, LINES_HEAD + 5]  # traced past deleted line


  test "run of single bindings that `;` ends stays for hand, since section takes none":
    # Case held: `fromEpochDay` of `lib/pure/times.nim` of Nim 2.4.4.
    # Domain: `;` after binding of either line, before next statement, and past continuation.
    for body in [
      "let a = 1;\nlet b = 2\n", "let a = 1\nlet b = 2;\n", "let a = 1; let c = 3\nlet b = 2\n",
      "let a = 1\nlet b = f(\n  2,\n);\n",
    ]:
      check checkIdioms("a.nim", module(body)).mapIt(it.rule) == @[Rule.BindingsSingle]
      check fixed(module(body)).source == module(body)
    let inside = "let a = proc(m: int; n: int) = discard\nlet b = 2\n"  # `;` inside bracket
    check fixed(module(inside)).source ==
        module("let\n  a = proc(m: int; n: int) = discard\n  b = 2\n")


  test "import with except, as, other pragma, comment, or apart from block stays":
    for kept in [
      "import std/os except getEnv\nimport std/strutils\n",
      "import std/os as system_os\nimport std/strutils\n",
      "import ./a {.used.}\nimport ./b\n",
      "import std/os  # Why.\nimport std/strutils\n",
      "import std/os\n\nimport std/strutils\n",
      "from std/os import getEnv\nimport std/strutils\n",
      "import ./a\nimport ../b\n",
    ]:
      check checkBracketsImport("a.nim", module(kept)).len == 0
      check fixed(module(kept)).source == module(kept)
    # Cases as found (K15 and K16 of #1549): `import std/json` above `import std/os, helper` became
    #     `import std/[helper, json, os]`, and brackets of one statement traded items.
    for kept in ["import std/json\nimport std/os, helper\n",
                 "import std/json\nimport helper, std/os\n",
                 "import std/[os, json], std/[tables, sets]\n",
                 "import std/[json], std/[tables, sets]\n"]:
      check fixed(module(kept)).source == module(kept)
    check fixed(module("import std/[os, json], helper\n")).source ==
        module("import std/[json, os], helper\n")  # one bracket, sorted where it stands
    # Cases as found by review of #1707: statement that comma continues was cut in two where it
    #     ranked, and `;` went inside bracket.
    check fixed(module("import ./a\nimport std/os,\n  std/strutils\n")).source ==
        module("import std/os,\n  std/strutils\nimport ./a\n")
    check fixed(module("import ./a\nimport std/[os],\n\n  std/json\n")).source ==
        module("import std/[os],\n\n  std/json\nimport ./a\n")  # blank line inside statement
    check fixed(module("import ./a\nimport std/os,  # Files.\n  std/json\n")).source ==
        module("import std/os,  # Files.\n  std/json\nimport ./a\n")
    check fixed(module("import std/os\nimport std/strutils;\n")).source ==
        module("import std/os\nimport std/strutils;\n")


  test "pragma list holds bare pragmas first, then pragmas with argument":
    let pragmas = module("proc f() {.raises: [], header: \"a.h\", inline, borrow.}\n")
    check fixed(pragmas).source ==
      module("proc f() {.borrow, inline, header: \"a.h\", raises: [].}\n")
    check checkLists("a.nim", module("proc f() {.inline, header: \"a.h\".}\n")).len == 0


  test "list order may mean stays: statement, user pragma, except, list spanning lines":
    for kept in [
      "{.push raises: [], gcsafe.}\nproc f()\n{.pop.}\n",
      "proc f() {.async, gcsafe.}\n",
      "export pga except wedge, dot\n",
      "proc f() {.inline,\n  borrow.}\n",
    ]:
      check checkLists("a.nim", module(kept)).len == 0
      check fixed(module(kept)).source == module(kept)


  test "missing strictFuncs goes above doc of first line of code, which stays its own (#1109)":
    # Doc directly above value, under blank line or start of file, is doc of that value.
    let body = "const TABLE = block:\n  1\n"
    for doc in ["#  Construct table,\n#    once at compile time.\n", "# Construct table.\n"]:
      check fixed("## Probe.\n\n" & doc & body).source ==
        "## Probe.\n\n" & STRICT_FUNCS & "\n\n" & doc & body
      check fixed(doc & body).source == STRICT_FUNCS & "\n\n" & doc & body
    for kept in [
      "## Probe.\nconst N = 1  ## Count.\n",  # module doc right above code stays module's
      "## Probe.\n#   Note on design.\n\nconst N = 1  ## Count.\n",  # note apart from code
      "## Probe.\n#   Note on design.\nconst N = 1  ## Count.\n",  # note joined to module doc
    ]:
      check fixed(kept).source.endsWith("\n\n" & STRICT_FUNCS & "\n\nconst N = 1  ## Count.\n")
    for opener in ["#!/usr/bin/env -S nim r\n", "#? stdtmpl\n"]:  # shebang, source filter
      check fixed(opener & "const N = 1  ## Count.\n").source.startsWith(opener & "\n")
    let late = "import std/os\n\n" & STRICT_FUNCS & "\n\nlet p = getAppDir()\n"
    check fixed("## Probe.\n\n# Paths of probe.\n" & late).source == "## Probe.\n\n" &
      STRICT_FUNCS & "\n\n# Paths of probe.\nimport std/os\n\nlet p = getAppDir()\n"


  test "missing strictFuncs passes directive of one line alone, never pragma left open or block":
    # Case held: `t23837`, `tpragmablock` and `thint` among tests of Nim 2.4.4.
    #   Fix wrote directive inside pragma left open, and between pragma block and its body.
    # Domain: pragma alone, with comment, over lines, heading block, and heading block of one line.
    const
      alone = ["{.used.}\n", "{.used.}  # Why.\n", "{.warning[X]: off, used.}\n"]
      open = [
        "{.\n  emit: \"x\".}\n", "{.warning[X]: on.}:\n  discard\n", "{.cast(raises: []).}: f()\n",
      ]
    for pragma in alone:
      check fixed(pragma & "\nlet n = 1\n").source ==
          pragma & "\n" & STRICT_FUNCS & "\n\nlet n = 1\n"
    for pragma in open:
      check fixed(pragma & "\nlet n = 1\n").source ==
          STRICT_FUNCS & "\n\n" & pragma & "\nlet n = 1\n"
    let indented = "  let i = 1\necho i\n"  # `t19662`: no line at margin fits above it
    check fixed(indented).source == indented


  test "missing profiler import goes after directive of one line alone, never inside pragma":
    # Domain: directive alone, pragma left open, and pragma heading block.
    let
      entry = "when isMainModule:\n  f()\n"
      opening = STRICT_FUNCS & "\n"
    for (between, is_after) in [
      ("", true), ("{.used.}\n", true), ("{.\n  used.}\n", false),
      ("{.warning[X]: on.}:\n  g()\n", false),
    ]:
      let wanted =
        if is_after: opening & between & "\n" & IMPORT_PROFILER & "\n\n" & entry
        else: opening & "\n" & IMPORT_PROFILER & "\n\n" & between & entry
      check fixed(opening & between & entry).source == wanted


  test "clean module passes through unchanged":
    let clean = module("import std/[os, strutils]\nimport ./[a, b]\n\nlet\n  c = 1\n  d = 2\n")
    check fixed(clean).source == clean and fixed(clean).fixed.len == 0
