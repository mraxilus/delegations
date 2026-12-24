## Hold one-line idioms of source: each rule fires on its breach and stays quiet on its form.
##   Each fixer clears its breach, changes nothing else, and changes nothing second time.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../../knoller/src/knoller
import ../../src/[findings, idioms]


const  #  Name nimble file of fixture, and count lines above its body.
  LINES_HEAD = 4  ## Count lines `module` puts before body: doc, blank, pragma, blank.
  NIMBLE = "x.nimble"  ## Name nimble file of package at root, which each path `tests/` lies in.


func module(body: string): string =
  ## Wrap body in smallest module passing pragma rule.
  "## Do one thing.\n\n" & STRICT_FUNCS & "\n\n" & body


func messages(path, source: string): seq[string] =
  ## Collect messages idioms check reports over source.
  checkIdioms(path, source, nimble = NIMBLE).toFindings.mapIt(it.brief)


func fixed(source: string): Fix =
  ## Fix idioms of source, as `koch fix` does.
  fixIdioms("a.nim", source)


func isSettled(source: string): bool =
  ## Decide whether fixed source reports no idiom finding and fixes to itself again.
  let again = fixed(source)
  messages("a.nim", source).len == 0 and again.source == source and again.fixed.len == 0



suite "Idioms":
  test "module carries strictFuncs pragma before its imports":
    check messages("a.nim", module("import std/os\n")).len == 0
    check messages("a.nim", "## Do.\n\nimport std/os\n") ==
      @["module carries `" & STRICT_FUNCS & "` before its imports (STYLE.md §2); help: put `" &
        STRICT_FUNCS & "` before the imports of the module"]
    let late = "## Do.\n\nimport std/os\n\n" & STRICT_FUNCS & "\n"
    check "got `it after`" in messages("a.nim", late)[0]


  test "bracket import is alphabetised, standard library first and local modules last":
    check messages("a.nim", module("import std/[os, strutils]\nimport ./[a, b {.all.}]\n")).len == 0
    check "got `strutils, os`" in messages("a.nim", module("import std/[strutils, os]\n"))[0]
    let local_first = module("import ./a\nimport std/os\n")
    check "got `std/os`" in messages("a.nim", local_first)[0]
    # Bracket spanning lines is read whole, as `koch.nim` writes its own.
    check "got `b, a`" in messages("a.nim", module("import ./[\n  b,\n  a,\n]\n"))[0]


  test "consecutive single bindings of one keyword share it, once per run":
    let run = module("proc f() =\n  let a = 1\n  let b = 2\n  let c = 3\n")
    check messages("a.nim", run) == @[
      "consecutive single bindings share one keyword (X.5); got `let` twice; help: join the " &
        "bindings under one `let`",
    ]  # one finding for run of three
    check messages("a.nim", module("proc f() =\n  let a = 1\n  var b = 2\n")).len == 0
    check messages("a.nim", module("proc f() =\n  let\n    a = 1\n    b = 2\n")).len == 0
    # String holding keyword is blanked first, so page template never reads as binding.
    check messages("a.nim", module("const PAGE = \"\"\"\nlet a = 1\nlet b = 2\n\"\"\"\n")).len == 0


  test "used pragma carries comment naming its consumer":
    check messages("a.nim", module("func f() {.used.} = discard\n")) ==
      @["`{.used.}` carries comment naming its consumer (STYLE.md §2); help: name the consumer " &
        "of the symbol in a comment after `{.used.}`"]  # koch's text
    check messages("a.nim", module("func f() {.used.} = discard  # Used in b.nim.\n")).len == 0
    check messages("a.nim", module("{.used.}\n")).len == 0  # module pragma, not symbol


  test "push stands only over foreign bindings":
    let ordinary = module("{.push inline.}\nfunc f() = discard\n{.pop.}\n")
    check messages("a.nim", ordinary) == @[
      "`{.push.}` stands only over foreign bindings, which `{.pop.}` closes (STYLE.md §2); " &
        "got `{.push inline.}`; help: write each pragma on its declaration, and remove " &
        "`{.push.}` and `{.pop.}`",
    ]  # text koch prints
    let foreign = module("{.push importc, header: \"<x.h>\".}\nproc f()\n{.pop.}\n")
    check messages("a.nim", foreign).len == 0


  test "return result never appears":
    let redundant = module("func f(): int =\n  return result\n")
    check "got `return result`" in messages("a.nim", redundant)[0]
    check messages("a.nim", module("func f(): int =\n  if true: return\n  result = 1\n")).len == 0


  test "suite importing std/random seeds it":
    let unseeded = module("import std/[random, unittest]\n\nlet x = rand(1)\n")
    check messages("tests/suites/test_x.nim", unseeded) ==
      @["suite seeds `std/random`, as `randomize(0)` does (STYLE.md §6); got `no seed`; help: " &
        "seed the generator once, as `randomize(0)` does"]
    let seeded = unseeded.replace("let x", "randomize(0)\nlet x")
    check messages("tests/suites/test_x.nim", seeded).len == 0
    check messages("tests/suites/test_x.nim", unseeded.replace("rand(1)", "initRand(7)")).len == 0
    check messages("src/x.nim", unseeded).len == 0  # outside `tests/`, rule is silent


  test "stub carries testament header without -r, batchable or joinable":
    let header = "discard \"\"\"\naction: run\ncmd: \"nim c $options $file\"\n\"\"\"\n"
    check messages("tests/test_x.nim", header & module("include \"suites.nim\"\n")).len == 0
    check messages("tests/test_x.nim", module("include \"suites.nim\"\n")) ==
      @["test stub carries testament header (STYLE.md §6); help: open the stub with its " &
        "testament header"]  # text koch prints
    let with_run = header.replace("nim c ", "nim c -r ") & module("")
    check "got `-r`" in messages("tests/test_x.nim", with_run)[0]
    let batched = header.replace("action: run", "action: run\nbatchable: false") & module("")
    check "got `batchable`" in messages("tests/test_x.nim", batched)[0]
    check messages("tests/suites/test_x.nim", module("")).len == 0  # suite is not stub


  test "stub's `-r` is cut from `cmd`, and line of `batchable` or `joinable` goes":
    let
      header = "discard \"\"\"\naction: run\nbatchable: false\n" &
        "cmd: \"nim c -r --hints:off -run $options $file\"\njoinable: true\n\"\"\"\n"
      body = IMPORT_PROFILER & "\n\ninclude \"suites.nim\"\n"
      stub = header & module(body)
      fix = fixIdioms("tests/test_x.nim", stub, NIMBLE)
    # Line of each key.
    check checkIdioms("tests/test_x.nim", stub, nimble = NIMBLE).mapIt(it.line) == @[3, 4, 5]
    check fix.source == "discard \"\"\"\naction: run\n" &
      "cmd: \"nim c --hints:off -run $options $file\"\n\"\"\"\n" & module(body)
    check fix.fixed.mapIt(it.line) == @[3, 4, 5]  # reports name lines as given
    # Flag alone, so `-run` stays.
    check checkIdioms("tests/test_x.nim", fix.source, nimble = NIMBLE).len == 0
    # Second fix writes nothing.
    check fixIdioms("tests/test_x.nim", fix.source, NIMBLE).fixed.len == 0
    # Stub of category (#443).
    check fixIdioms("tests/suites/test_x.nim", stub, NIMBLE).source == fix.source
    # Name opens no `t`: no stub.
    check fixIdioms("tests/suites/suites.nim", stub, NIMBLE).source == stub
    let tail = "discard \"\"\"\ncmd: \"nim c $options $file -r\"\n\"\"\"\n" & module(body)
    check fixIdioms("tests/test_x.nim", tail, NIMBLE).source ==
      "discard \"\"\"\ncmd: \"nim c $options $file\"\n\"\"\"\n" & module(body)  # before quote


  test "profiler import stands on two lines, after pragmas of entry, umbrella and stub":
    let
      joined = "when compileOption(\"profiler\"): import std/nimprof\n"
      one = module(joined & "\nproc f() {.noSideEffect, inline.} = discard\n")
    check checkProfiler("a.nim", one).mapIt(it.line) == @[LINES_HEAD + 1]
    check checkProfiler("a.nim", one)[0].brief.endsWith("got `1` line; expect `2`; help: put " &
      "`import std/nimprof` on its own line, under `when compileOption(\"profiler\"):`")
    check fixed(one).source ==
      module(IMPORT_PROFILER & "\n\nproc f() {.inline, noSideEffect.} = discard\n")
    check fixed(one).fixed.mapIt((it.line, it.rule)) == @[
      (LINES_HEAD + 1, Rule.ImportProfiler),
      (LINES_HEAD + 3, Rule.ListUnordered),
    ]  # list fixed below split reports at its line as given
    check fixed(one).source.isSettled and checkProfiler("a.nim", fixed(one).source).len == 0
    let entry = module("import std/os\n\nwhen isMainModule:\n  echo 1\n")
    check checkProfiler("a.nim", entry)[0].brief.endsWith("import profiler right after " &
      "pragmas; help: put `when compileOption(\"profiler\"):` right after the pragmas, and " &
      "`import std/nimprof` on its own line under it")
    check fixed(entry).source ==
      module(IMPORT_PROFILER & "\n\nimport std/os\n\nwhen isMainModule:\n  echo 1\n")
    check fixed(entry).source.isSettled and checkProfiler("a.nim", fixed(entry).source).len == 0
    let
      library = module("import std/os\n")
      teacher = "curator/teacher/teacher.nimble"  # Nimble file of package of umbrella.
    check checkProfiler("curator/teacher/src/teacher.nim", library, teacher).len == 1  # umbrella
    check checkProfiler("curator/teacher/src/teacher/ring.nim", library, teacher).len == 0  # below
    check checkProfiler("a.nim", library).len == 0  # neither entry nor umbrella
    let
      header = "discard \"\"\"\naction: run\n\"\"\"\n## Do.\n\n" &
        "{.warning[UnusedImport]: off.}\n\n" & STRICT_FUNCS & "\n"
      stub = fixIdioms("tests/test_x.nim", header & "import ./suites/test_a\n", NIMBLE)
    check stub.source == header & "\n" & IMPORT_PROFILER & "\n\nimport ./suites/test_a\n"
    check stub.fixed.mapIt(it.rule) == @[Rule.ImportProfiler]
    # Second fix writes nothing.
    check fixIdioms("tests/test_x.nim", stub.source, NIMBLE).fixed.len == 0
    # Stub that includes its suite takes import from it (STYLE.md §3), so fix writes nothing.
    let included = header & "include \"suites.nim\"\n"
    check fixIdioms("tests/test_x.nim", included, NIMBLE).fixed.len == 0


  test "test echo of unlabelled value is debug output; label or condition passes":
    let debug = module("test \"a\":\n  echo x\n")
    check messages("tests/suites/test_x.nim", debug) == @[
      "test leaves no debug output (VIII.5); got `echo x`; help: label the output, or print it " &
        "only under a condition that fails",
    ]  # text koch prints
    check messages("tests/suites/test_x.nim", module("test \"a\":\n  echo \"x: \", x\n")).len == 0
    let diagnostic = module("test \"a\":\n  if x > 1:\n    echo x\n")
    check messages("tests/suites/test_x.nim", diagnostic).len == 0
    check messages("src/x.nim", debug).len == 0  # program may print


  test "machine path is finding in any kind but Markdown":
    check checkPathsMachine("a.nim", "let p = \"/home/me/data\"\n")[0].line == 1
    check checkPathsMachine("a.nim", "let p = \"/home/me/data\"\n")[0].rule == "koch.machine-path"
    check checkPathsMachine("a.yml", "run: cd /Users/me\n").len == 1
    check checkPathsMachine("a.nim", "let p = getEnv(\"HOME\")\n").len == 0


  test "machine path opens where no name character stands before it, so word holding one passes":
    # Case as found on #753: word list of `lojban_tagger` defines gismu `xabju` at
    #     `location/habitat/nest/home/abode x2`.
    #   Check read `/home/` inside that text.
    let found = "  (\"xabju\", \"x1 dwells at location/habitat/nest/home/abode x2\"),\n"
    check checkPathsMachine("a.nim", found).len == 0  # CONTRIBUTOR.md, System: no path there
    for word in ["docs/home/index.html", "../home/x", "Shared/Users/x", "ABC:\\x", "~/home/x"]:
      check checkPathsMachine("a.nim", "let p = \"" & word & "\"\n").len == 0  # path runs on
    for opened in [
      "/home/me\n", "let p = r\"C:\\Users\"\n", "path=/home/me\n", "let t = `/home/me`\n",
      "let l = [\"x\",/home/me]\n", "let u = \"file:///home/me\"\n",
      "--passC:\"-I/home/me/include\"\n",
    ]:
      check checkPathsMachine("a.nim", opened).len == 1  # each opener, flag of one letter too


  test "tsconfig sets every flag to true, read as text":
    let all_set = """{
  // TypeScript admits comments, which std/json refuses.
  "compilerOptions": {"strict": true, "noUncheckedIndexedAccess": true,
    "exactOptionalPropertyTypes": true}
}"""
    check checkTsconfig("tsconfig.json", all_set).len == 0
    let one_off = all_set.replace("\"strict\": true", "\"strict\": false")
    check checkTsconfig("tsconfig.json", one_off).mapIt(it.brief).anyIt("`strict`" in it)
    check checkTsconfig("tsconfig.json", "{}").len == FLAGS_TYPESCRIPT.len
    check checkTsconfig("tsconfig.json", "{}").allIt(it.rule == "koch.typescript-config")



suite "Idiom fixes":
  test "return result inside branch, or with body after it, becomes bare return":
    let fix = fixed(module("func f(): int =\n  if true:\n    return result  # Early.\n  1\n"))
    check fix.source == module("func f(): int =\n  if true:\n    return  # Early.\n  1\n")
    check fix.fixed.mapIt(it.line) == @[LINES_HEAD + 3]  # line check names
    check fix.fixed[0].rule == Rule.ReturnResult  # rule named
    check fix.source.isSettled  # check reports none, and second fix changes nothing
    let followed = fixed(module("proc f(): int =\n  return result\n  echo 1\n"))
    check followed.source == module("proc f(): int =\n  return\n  echo 1\n")  # exit before more
    check followed.source.isSettled


  test "return result ending routine goes, with blank line opening its paragraph":
    let ending = fixed(module("func f(): int =\n  result = 1\n  return result\n"))
    check ending.source == module("func f(): int =\n  result = 1\n")  # line deleted
    check ending.fixed.mapIt(it.line) == @[LINES_HEAD + 3]
    check ending.source.isSettled
    let spaced = "func f(): int =\n  result = 1\n\n  return result\n\n\nfunc g() = discard\n"
    check fixed(module(spaced)).source ==
      module("func f(): int =\n  result = 1\n\n\nfunc g() = discard\n")  # two blanks stay between
    let wrapped = "func f(\n  a: int\n): int =\n  result = a\n  return result\n"
    check fixed(module(wrapped)).source ==
      module("func f(\n  a: int\n): int =\n  result = a\n")  # signature on lines of its own


  test "bracket items are sorted into slots they held, so layout stays":
    let one_line = fixed(module("import std/[strutils, os]\nimport ./[b {.all.}, a]\n"))
    check one_line.source == module("import std/[os, strutils]\nimport ./[a, b {.all.}]\n")
    check one_line.fixed.mapIt(it.line) == @[LINES_HEAD + 1, LINES_HEAD + 2]  # one per bracket
    check one_line.source.isSettled
    let each_line = fixed(module("import ./[\n  c,\n  a,\n  b,\n]\n"))
    check each_line.source == module("import ./[\n  a,\n  b,\n  c,\n]\n")  # one item per line
    check each_line.source.isSettled
    let flowed = fixed(module("import ./[\n  d, c,\n  b, a,\n]\n"))
    check flowed.source == module("import ./[\n  a, b,\n  c, d,\n]\n")  # two items per line
    check flowed.source.isSettled
    let commented = module("import ./[\n  b,  # Why.\n  a,\n]\n")
    check fixed(commented).source == commented  # comment belongs to item or slot: left to hand


  test "adjacent import lines are ordered by rank, and rank split by other lines stays":
    let fix = fixed(module("import ./a\nimport pkg/x\nimport std/os\n"))
    check fix.source == module("import std/os\nimport pkg/x\nimport ./a\n")
    check fix.fixed.mapIt(it.rule) == @[Rule.RankImport, Rule.RankImport]
    check fix.source.isSettled
    let apart = module("import ./a\n\nimport std/os\n")
    check fixed(apart).source == apart  # where it lands is choice: left to hand


  test "run of single bindings shares one keyword; comment, doc and continuation move with it":
    let consts = fixed(module("const A = 1  # One.\nconst B = 2\n  ## Doc of B.\n\nlet c = 3\n"))
    check consts.source ==
      module("const\n  A = 1  # One.\n  B = 2\n    ## Doc of B.\n\nlet c = 3\n")
    check consts.fixed.mapIt(it.line) == @[LINES_HEAD + 1]  # one report per run
    check consts.fixed[0].rule == Rule.BindingsSingle
    check consts.source.isSettled
    let wrapped = fixed(module("proc f() =\n  let a = 1\n  let b = g(\n    2,\n  )\n  echo a\n"))
    check wrapped.source ==
      module("proc f() =\n  let\n    a = 1\n    b = g(\n      2,\n    )\n  echo a\n")
    check wrapped.source.isSettled
    let nested = fixed(module("let a = 1\nlet b = block:\n  let c = 2\n  let d = 3\n  c + d\n"))
    check nested.source == module(
      "let\n  a = 1\n  b = block:\n    let\n      c = 2\n      d = 3\n    c + d\n",
    )  # inner run first, then outer carries it
    check nested.source.isSettled
    let string_long = module("const A = 1\nconst B = \"\"\"\ntext\n\"\"\"\n")
    check fixed(string_long).source == string_long  # indent would change string: left to hand


  test "missing strictFuncs goes where X.6 puts directives":
    let
      strict = "\n" & STRICT_FUNCS & "\n\n"
      plain = fixed("## Do.\n\nimport std/os\n")
      profiled = IMPORT_PROFILER & "\n"
    check plain.source == "## Do.\n" & strict & "import std/os\n"  # after header docs
    check plain.fixed.mapIt(it.line) == @[0]  # whole file, as check names it
    check plain.source.isSettled
    check fixed("## Do.\n\n# Design note.\n\n" & profiled).source ==
      "## Do.\n\n# Design note.\n" & strict & profiled  # after notes, before instrumentation
    let stub = "discard \"\"\"\naction: run\n\"\"\"\n## Do.\n\nimport std/os\n"
    check fixed(stub).source ==
      "discard \"\"\"\naction: run\n\"\"\"\n## Do.\n" & strict & "import std/os\n"  # after header
    check fixed("## Do.\nimport std/os\n").source == "## Do.\n" & strict & "import std/os\n"
    check fixed("## Do.\n").source == "## Do.\n\n" & STRICT_FUNCS & "\n"  # no code yet
    let foreign = "{.push importc.}\nproc f()\n{.pop.}\n"
    check fixed("## Do.\n\n" & foreign).source == "## Do.\n" & strict & foreign  # push opens body


  test "strictFuncs after imports moves where X.6 puts directives, as check reads it":
    let
      late = "## Do.\n\nimport std/os\n\n" & STRICT_FUNCS & "\n\n\nlet a = 1\n"
      fix = fixed(late)
    check "got `it after`" in messages("a.nim", late)[0]
    check fix.source == "## Do.\n\n" & STRICT_FUNCS & "\n\nimport std/os\n\n\nlet a = 1\n"
    check fix.fixed.mapIt(it.line) == @[5]  # line check names
    check fix.source.isSettled
    let glued = "## Do.\n\nimport std/os\n" & STRICT_FUNCS & "\nlet a = 1\n"
    check fixed(glued).source == "## Do.\n\n" & STRICT_FUNCS & "\n\nimport std/os\nlet a = 1\n"
    let pushed =
      "## Do.\n\n{.push importc.}\nproc f()\n{.pop.}\nimport std/os\n" & STRICT_FUNCS & "\n"
    check fixed(pushed).source ==
      "## Do.\n\n" & STRICT_FUNCS & "\n\n{.push importc.}\nproc f()\n{.pop.}\nimport std/os\n"


  test "adjacent imports of one directory share one bracket; bracket of one module drops":
    let
      apart =
        module("import std/strutils\nimport std/[os, algorithm]\nimport ./b\nimport ./a {.all.}\n")
      fix = fixed(apart)
    check checkBracketsImport("a.nim", apart).toFindings.mapIt(it.brief) == @[
      "imports of one directory share one bracket (X.5); got `std/` in `2` statements; expect " &
        "`import std/[algorithm, os, strutils]`; help: join the imports of the directory into " &
        "one bracket",
      "imports of one directory share one bracket (X.5); got `./` in `2` statements; expect " &
        "`import ./[a {.all.}, b]`; help: join the imports of the directory into one bracket",
    ]
    check fix.source == module("import std/[algorithm, os, strutils]\nimport ./[a {.all.}, b]\n")
    check fix.fixed.filterIt(it.rule == Rule.BracketsImport).mapIt(it.line) ==
      @[LINES_HEAD + 1, LINES_HEAD + 3]  # one report to merge, at first statement
    check fix.source.isSettled
    check checkBracketsImport("a.nim", fix.source).len == 0
    check fixed(module("import std/[math]\n")).source == module("import std/math\n")
    check checkBracketsImport("a.nim", module("import std/[math]\n")).toFindings[0].brief ==
      "bracket of one module drops its bracket (STYLE.md §5); got `std/[math]`; expect " &
        "`import std/math`; help: drop the bracket of the one module"  # own rule
    check checkBracketsImport("a.nim", module("import std/[math]\n"))[0].rule ==
      Rule.BracketModule
    check fixed(module("import std/[math]\n")).fixed.mapIt(it.rule) == @[Rule.BracketModule]


  test "pragma list of declaration, export list and names after `from … import` are alphabetised":
    let
      lists = module(
        "proc f() {.importc: \"f\", header: \"a.h\", bycopy.}\nexport b, a  # Why.\n" &
          "from std/os import walkDir, getEnv\n",
      )
      fix = fixed(lists)
    check checkLists("a.nim", lists).mapIt(it.brief.split("; ")[1]) == @[
      "got `importc, header, bycopy`", "got `b, a`", "got `walkDir, getEnv`",
    ]
    check fix.source == module("proc f() {.bycopy, header: \"a.h\", importc: \"f\".}\n" &
      "export a, b  # Why.\nfrom std/os import getEnv, walkDir\n")  # whole items, comment stays
    check fix.source.isSettled


  test "alphabetised is dictionary order: case and `_` ignored, tie to code point":
    check fixed(module("export isB, is_a, facing, Facing\n")).source ==
      module("export Facing, facing, is_a, isB\n")
    check fixed(module("export layout.Tree, layout.Entry\n")).source ==
      module("export layout.Entry, layout.Tree\n")
    check "got `b_c, ba`" in messages("a.nim", module("import ./[b_c, ba]\n"))[0]
    check fixed(module("import ./[b_c, ba]\n")).source == module("import ./[ba, b_c]\n")
