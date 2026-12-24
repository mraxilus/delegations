## Hold staging checks of compile time and their fixers.
##   Compile-time family carries `compileTime` alike and no runtime pragma (STYLE.md §2).
##   Branch on what build fixes is `when` (STYLE.md §3).
##   Fix settles each report.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, tables, unittest]
import ../../src/knoller/[chain, command, reports, staging]


const  #  Hold compile-time family, values its check reads, and text of each finding.
  LINES_HEAD = 4  ## Count lines `module` puts before body: doc, blank, pragma, blank.
  STAGED = "func anchor(): int {.compileTime.} = 0\n"
    ## Declare member carrying its own `compileTime`, which stages family of its module.
  PRAGMAS_RUNTIME = ["inline", "noinit", "noinline", "codegenDecl: \"$# $#$#\""]
    ## List each pragma that acts only on generated code, which compile-time routine has none of.
  MESSAGE_MEMBER = "routine compile time alone runs carries `compileTime`, as its family does; got "
    ## Open message of member lacking `compileTime`.
  MESSAGE_BRANCH = "branch on static distinction is `when`; got "
    ## Open message of `if` on what build fixes.
  HELP_MEMBER = "; help: add `compileTime` to the pragmas of the routine"
    ## Give help of member lacking `compileTime`.
  HELP_RUNTIME = "; help: remove each runtime pragma from the routine"
    ## Give help of compile-time routine carrying runtime pragma.
  CONSTANTS = @["DIMENSIONS", "IS_RIGID", "X", "Y"]
    ## List constants other modules of package export, as caller reads them.


func module(body: string): string =
  ## Wrap body in smallest module passing pragma rule.
  "## Do one thing.\n\n{.experimental: \"strictFuncs\".}\n\n" & body


func branched(condition: string): string =
  ## Read short text of finding of `if` on condition build fixes: `when` on it as value expected.
  MESSAGE_BRANCH & "`if " & condition & "`; expect `when " & condition & "`; help: write " &
    "`when` in place of `if`, since the build fixes the condition"


func families(source: string): seq[(int, string)] =
  ## Read line and message of each report of compile-time family over source.
  checkFamilies("a.nim", source).mapIt (it.line, it.brief)


func fixedFamilies(source: string): string =
  ## Fix compile-time family of source, as `koch fix` does.
  fixFamilies("a.nim", source).source


func branches(source: string): seq[(int, string)] =
  ## Read line and message of each report of branch on what build fixes, constants of package
  ##     read.
  checkBranches("a.nim", source, CONSTANTS).mapIt (it.line, it.brief)


func fixedBranches(source: string): string =
  ## Fix each branch on what build fixes, constants of package read.
  fixBranches("a.nim", source, CONSTANTS).source



suite "Compile-time family":
  test "STYLE.md §2 compile-time routine carries no runtime pragma, and fix drops each":
    # Case held: PGA library at `3d9696e`, `pga/algebra.nim` 247 read
    #     `func toBasisDigits(digits: string): BasisDigits {.compileTime, inline, noinit.} =`.
    let given = module("func f(s: string): int {.compileTime, inline, noinit.} =\n  s.len\n")
    check given.families == @[
      (
        LINES_HEAD + 1,
        "compile-time routine carries no runtime pragma; got `{.compileTime, inline, noinit.}`" &
          HELP_RUNTIME,
      ),
    ]
    check given.fixedFamilies == module("func f(s: string): int {.compileTime.} =\n  s.len\n")
    for pragma in PRAGMAS_RUNTIME:
      let source = module("func f(): int {.compileTime, " & pragma & ".} = 1\n")
      check source.families.len == 1
      check source.fixedFamilies == module("func f(): int {.compileTime.} = 1\n")


  test "STYLE.md §2 fix keeps each other pragma, comment and line of compile-time routine":
    # Case held: `pga/algebra.nim` 230 carried `used` beside `noinit`, and comment after it.
    let given = module(
      "func toBasis(b: int): int {.compileTime, noinit, used.} =  # Used in \"b.nim\".\n  b\n"
    )
    check given.fixedFamilies ==
      module("func toBasis(b: int): int {.compileTime, used.} =  # Used in \"b.nim\".\n  b\n")
    let nested = module(
      "func f(): int {.compileTime.} =\n  func g(): int {.compileTime, noinit.} = 1\n  g()\n"
    )
    check nested.families == @[
      (
        LINES_HEAD + 2,
        "compile-time routine carries no runtime pragma; got `{.compileTime, noinit.}`" &
          HELP_RUNTIME,
      ),
    ]
    check nested.fixedFamilies ==
      module("func f(): int {.compileTime.} =\n  func g(): int {.compileTime.} = 1\n  g()\n")


  test "STYLE.md §2 member whose pragma block spans lines stays for hand":
    # Probe of reviewer: fix wrote block into block left open on line, which Nim refuses.
    let spanning = module(
      "func anchor(): int {.compileTime.} =\n  ## Anchor.\n  0\n\n\nfunc g(): int {.used,\n" &
        "    inline.} =\n  ## Give one.\n  1\n\nconst C = g()  ## One.\n"
    )
    check spanning.families.mapIt(it[0]) == @[LINES_HEAD + 6]  # report stays
    check spanning.fixedFamilies == spanning
    check formatted("a.nim", spanning, Dialect.Module).source == spanning


  test "STYLE.md §2 fix writes pragma before `=` opening body, however it is spaced":
    # Case held: `():auto=` in `tests/vm/tvmmisc.nim`, and two spaces before `=` in `tmisc_vm.nim`.
    #   Fix wrote pragma after `=`, which Nim refuses.
    # Domain: spaces on each side of `=`, over signature whose default and name hold `=` too.
    for signature in ["func g(): auto", "func g(a = 1): int", "func g(a: int = f(b = 1)): int"]:
      for (before, after) in [(" ", " "), ("", ""), ("  ", " "), ("", " "), (" ", "")]:
        for body in ["1", ""]:
          let
            line = signature & before & "=" & (if body.len > 0: after & body else: "")
            lines = STAGED & line & (if body.len > 0: "\n" else: "\n  1\n") & "const C = g()\n"
            wanted = signature & " {.compileTime.} =" & (if body.len > 0: after & body else: "")
          check module(lines).fixedFamilies == module(lines).replace(line, wanted)


  test "STYLE.md §2 routine runtime may call keeps its runtime pragmas":
    for pragma in PRAGMAS_RUNTIME:
      let source = module("func f(): int {." & pragma & ".} = 1\nlet x = f()\n")
      check source.families.len == 0
      check source.fixedFamilies == source


  test "STYLE.md §2 routine nested in member carries its own compileTime":
    # Case held: `pga/cayleys.nim` 279, `constructNormSquared` nests in `constructNormsSquared`.
    #   Every use of `constructNormsSquared` lies in value of `const`.
    #     So compile time alone runs both.
    let given = module(
      "func a(): int {.compileTime.} =\n" &
      "  func b(): int =\n" &
      "    1\n" &
      "  b()\n"
    )
    check given.families == @[(LINES_HEAD + 2, MESSAGE_MEMBER & "`func b`" & HELP_MEMBER)]
    check given.fixedFamilies == module(
      "func a(): int {.compileTime.} =\n" &
      "  func b(): int {.compileTime.} =\n" &
      "    1\n" &
      "  b()\n"
    )
    let in_macro = module(STAGED & "macro m(): untyped =\n  func g(): int = 1\n  newLit(g())\n")
    check in_macro.families == @[(LINES_HEAD + 3, MESSAGE_MEMBER & "`func g`" & HELP_MEMBER)]
    check in_macro.fixedFamilies ==
      module(STAGED & "macro m(): untyped =\n  func g(): int {.compileTime.} = 1\n  newLit(g())\n")


  test "STYLE.md §2 private routine every use of which compile time runs is member":
    # Case held: `pga/cayleys.nim` 273, `constructNormsSquared` carried no `compileTime`.
    #   Value of `const` alone called it: incidental const evaluation.
    let cases = [
      ("const C = c()\n", true),
      ("static:\n  discard c()\n", true),
      ("macro m(): untyped =\n  discard c()\n  newEmptyNode()\n", true),
      ("func s(): int {.compileTime.} = c()\n", true),
      ("const\n  C = 1\n  D = c() + C\n", true),
      ("let x = c()\n", false),  # runtime binding
      ("proc p() =\n  echo c()\n", false),  # runtime routine
      ("const C = c()\nlet x = c()\n", false),  # one runtime use is enough
      ("", false),  # no use, so no stage reads it
    ]
    for (uses, is_member) in cases:
      let
        source = module(STAGED & "func c(): int =\n  1\n" & uses)
        expected =
          if is_member: @[(LINES_HEAD + 2, MESSAGE_MEMBER & "`func c`" & HELP_MEMBER)] else: @[]
      check source.families == expected
      if is_member:
        check source.fixedFamilies.contains("func c(): int {.compileTime.} =\n")
    let exported = module(STAGED & "func c*(): int =\n  1\nconst C = c()\n")
    check exported.families.len == 0  # other module may call it at runtime
    let chained = module(STAGED & "func c(): int =\n  1\nfunc d(): int =\n  c()\nconst C = d()\n")
    check chained.families.mapIt(it[1]) ==
      @["c", "d"].mapIt(MESSAGE_MEMBER & "`func " & it & "`" & HELP_MEMBER)
      # use inside other private member counts as use there
    let pair = module(STAGED & "func b(n: int): int\nfunc a(n: int): int =\n  b(n)\n" &
      "func b(n: int): int =\n  a(n)\nconst C = a(3)\n")
    check pair.families.mapIt(it[1]) ==
      @["b", "a", "b"].mapIt(MESSAGE_MEMBER & "`func " & it & "`" & HELP_MEMBER)
      # greatest set: pair calling each other stays in family, forward declaration among them
    check module(STAGED & "func b(n: int): int\nfunc a(n: int): int =\n  b(n)\n" &
      "func b(n: int): int =\n  a(n)\n").families.len == 3
      # cost, probe of critic: pair with no use outside it reads as member too


  test "STYLE.md §2 routine that foreign code or compiler calls by name is no member":
    # Case held: `nimToCStringConv` of `lib/system.nim` of Nim 2.4.4, which is `compilerproc`.
    #   Compile time alone used it in module, and compiler calls it at runtime.
    # Domain: each pragma that gives routine such caller, alone, with its name and in other case.
    #   Pragma pushed above routine, or named by pragma of module, gives it such caller too.
    for pragma in [
      "compilerproc", "compilerRtl", "exportc", "exportcpp", "exportc: \"c_name\"", "exportC",
      "compiler_proc",
    ]:
      let
        head = "func c(): int {." & pragma & ".} =\n  1\nconst C = c()\n"
        pushed = "{.push " & pragma & ".}\nfunc c(): int =\n  1\n{.pop.}\nconst C = c()\n"
        named = "{.pragma: api, " & pragma & ".}\nfunc c(): int {.api.} =\n  1\nconst C = c()\n"
        parted = pushed.replace("{.push ", "{.push\n  ")  # pragma over two lines
        parted_name = named.replace("api, ", "api,\n  ")
      for body in [head, pushed, named, parted, parted_name]:
        let source = module(STAGED & body)
        check source.families.len == 0
        check source.fixedFamilies == source
    check module(
      STAGED & "{.push hint[X]: off.}\nfunc c(): int =\n  1\n{.pop.}\nconst C = c()\n"
    ).families.len == 1  # pragma that gives no caller changes nothing


  test "STYLE.md §2 declaration is no use, and file that module includes can hold one":
    # Case held: `nimSizeOverflow` of `lib/system.nim` of Nim 2.4.4.
    #   Its forward declaration read as use, and files that module includes use it at runtime.
    let twice = module(STAGED & "func c(): int\nfunc c(): int =\n  1\n")
    check twice.families.len == 0  # no use, so no stage reads it
    check module(STAGED & "func c(): int\nfunc c(): int =\n  1\nconst C = c()\n").families.len == 2
    for line in [
      "include other\n", "when X:\n  include other\n", "when X: include other\n",
    ]:
      let source = module(STAGED & "func c(): int =\n  1\nconst C = c()\n" & line)
      check source.families.len == 0
      check module(line & "func f(): int {.compileTime, inline.} = 1\n").families.len == 1


  test "STYLE.md §2 overload that calls routine of its name on its own line uses it":
    # Case held: probe of reviewer on repair of forward declaration, whose skip hid this use.
    #   Fix then wrote `compileTime` on routine that `size*` calls at runtime.
    # Domain: call on line of head, and on line below it.
    for body in ["size(x.len)", "\n  size(x.len)"]:
      let source = module(
        STAGED & "func size(x: int): int = x\nfunc size*(x: string): int = " & body &
          "\nconst C* = size(3)\n"
      )
      check source.families.len == 0
      check source.fixedFamilies == source


  test "STYLE.md §2 operator reads as member by type of its parameter":
    # Case held: `pga/cayleys.nim` 49, `func `==`(a, b: Order): bool {.borrow.}`.
    #   There, only compile-time code mentions `Order`, and no call names operator.
    let
      body =
        "type O = distinct int\n" &
        "func `==`(a, b: O): bool {.borrow.}\n" &
        "iterator items(t: typedesc[O]): O =\n" &
        "  yield O(0)\n" &
        "func f(): int {.compileTime.} =\n" &
        "  for o in O:\n" &
        "    if o == O(0): inc result\n"
      given = module(body)
    check given.families == @[(LINES_HEAD + 2, MESSAGE_MEMBER & "`func ==`" & HELP_MEMBER)]
    check given.fixedFamilies ==
      module(body.replace("{.borrow.}", "{.borrow, compileTime.}"))
    check module(body & "proc p() =\n  for o in O: echo o == O(1)\n").families.len == 0
    let field = body & "type W = object  ## Hold order.\n  o: O\n" &
      "proc p*(w: W) =\n  ## Print.\n  echo w.o == w.o\n"
    check module(field).families.len == 1
      # cost, probe of reviewer: runtime use through field names no `O`, so operator reads as member


  test "STYLE.md §2 family is module, staged where one member carries its own compileTime":
    # Case held: `pga/multivectors.nim` 39 and 44, routines nested in macro, pass.
    #   They pass only where no routine of their module carries `compileTime`.
    let body = "macro m(): untyped =\n  func g(): int = 1\n  newLit(g())\n"
    check module(body).families.len == 0
    check module(body).fixedFamilies == module(body)
    check module(STAGED & body).families.len == 1


  test "STYLE.md §2 code quote emits runs at runtime, so routine it calls or declares is none":
    # Case held:
    #   `contributor/ronri/pga_benchmark/proposals/04-basis-set-forms/laws.nim` 108, `isAgreeing`,
    #       which macro calls inside `quote do:` alone.
    #   `proposals/02-typed-multivectors/prototype.nim` 78, `bases`, which `quote do:` declares.
    for opening in ["quote do:", "quote(\"@\") do:", "genAst():", "genAst(x):"]:
      let
        calls = module(
          STAGED & "func c(): int =\n  1\nmacro m(): untyped =\n  result = " & opening &
            "\n    echo c()\n"
        )
        declares = module(
          STAGED & "macro m(): untyped =\n  result = " & opening & "\n    func g(): int = 1\n"
        )
      check calls.families.len == 0
      check calls.fixedFamilies == calls
      check declares.families.len == 0
    let outside = module(
      STAGED & "func c(): int =\n  1\nmacro m(): untyped =\n  let x = c()\n" &
        "  result = quote do:\n    echo `x`\n"
    )
    check outside.families == @[(LINES_HEAD + 2, MESSAGE_MEMBER & "`func c`" & HELP_MEMBER)]


  test "STYLE.md §2 iterator and template pass, since Nim refuses compileTime on both":
    let source = module(
      "func f(): int {.compileTime.} =\n" &
      "  template t(): int = 1\n" &
      "  iterator i(): int =\n" &
      "    yield 1\n" &
      "  for k in i(): result += k + t()\n"
    )
    check source.families.len == 0
    check source.fixedFamilies == source


  test "X.10 fix puts compileTime among bare pragmas, in order, where signature ends":
    let cases = [
      ("func c(): bool {.used.} =", "func c(): bool {.compileTime, used.} ="),
      ("func c(): bool {.borrow.} =", "func c(): bool {.borrow, compileTime.} ="),
      ("func c(): bool {.raises: [].} =", "func c(): bool {.compileTime, raises: [].} ="),
      ("func c(): bool =", "func c(): bool {.compileTime.} ="),
      ("proc c() =", "proc c() {.compileTime.} ="),
      ("func c(): bool {.inline.} =", "func c(): bool {.compileTime.} ="),  # runtime pragma goes
      ("func c(\n  x = 1,\n): bool =", "func c(\n  x = 1,\n): bool {.compileTime.} ="),
    ]
    for (given, written) in cases:
      let
        source = module(STAGED & given & "\n  true\nconst C = c()\n")
        reports = source.families
      check reports.len == 1
      check reports[0][0] == LINES_HEAD + 1 + given.count('\n') + 1  # line pragmas stand on
      check source.fixedFamilies == module(STAGED & written & "\n  true\nconst C = c()\n")


  test "X.1 fix keeps held line narrow, and writes freely off held line, as widener does":
    let
      head = "func c(" & "x".repeat(70) & ": int): int ="
      source = module(STAGED & head & "\n  1\nconst C = c(1)\n")
    check head.len + " {.compileTime.}".len > 100  # pragma would widen line past limit
    check source.families.len == 1
    check source.fixedFamilies == source  # every line held
    check fixFamilies("a.nim", source, Held()).source ==
      source.replace("): int =\n", "): int {.compileTime.} =\n")


  test "fix settles, and reports each line it rewrites by rule":
    let source = module(
      STAGED &
      "func c(): int {.noinit.} =\n  1\n" &
      "func d(): int {.compileTime, inline.} = c()\n" &
      "const C = c() + d()\n"
    )
    let fix = fixFamilies("a.nim", source)
    check fix.fixed.mapIt((it.line, it.rule)) == @[
      (LINES_HEAD + 2, Rule.FamilyCompileTime), (LINES_HEAD + 4, Rule.FamilyCompileTime),
    ]
    check checkFamilies("a.nim", fix.source).len == 0
    check fixFamilies("a.nim", fix.source).source == fix.source


  test "chain reports and fixes compile-time family in module alone":
    let
      given = module("func f(): int {.compileTime, noinit.} =\n  ## Give one.\n  1\n")
      written = module("func f(): int {.compileTime.} =\n  ## Give one.\n  1\n")
    check checkFormatting("a.nim", given, Dialect.Module).anyIt(it.rule == Rule.FamilyCompileTime)
    check formatted("a.nim", given, Dialect.Module).source == written
    check checkFormatting("a.nims", given, Dialect.Script).allIt(it.rule != Rule.FamilyCompileTime)
    check formatted("a.nims", given, Dialect.Script).source == given  # script runs in VM alone



suite "Branch on what build fixes":
  test "STYLE.md §3 if expression on constant is when, and fix keeps its else":
    # Case held: PGA library at `3d9696e`, `tests/suites.nim` 173 read
    #     `let antiscalar = if DIMENSIONS != 3: 𝟙 else: -𝟙`.
    #   Constant of `pga/algebra.nim` fixes that `if`.
    let given =
      module("proc p() =\n  let antiscalar = if DIMENSIONS != 3: 1 else: -1\n  echo antiscalar\n")
    check given.branches == @[(LINES_HEAD + 2, branched("DIMENSIONS != 3"))]
    check given.fixedBranches == given.replace("= if DIMENSIONS", "= when DIMENSIONS")
    let rigid = module("proc p() =\n  let horizon = if IS_RIGID: 1 else: 2\n  echo horizon\n")
    check rigid.branches == @[(LINES_HEAD + 2, branched("IS_RIGID"))]
    check rigid.fixedBranches == rigid.replace("if IS_RIGID", "when IS_RIGID")


  test "STYLE.md §3 if statement on constant is when, and fix keeps each elif and else":
    let given = module(
      "proc p() =\n" &
      "  if X == 1:\n" &
      "    echo 1\n" &
      "  elif X == 2 or Y:\n" &
      "    echo 2\n" &
      "  else:\n" &
      "    echo 3\n"
    )
    check given.branches == @[(LINES_HEAD + 2, branched("X == 1"))]
    check given.fixedBranches == given.replace("  if X == 1:", "  when X == 1:")
    let one_line = module("proc p() =\n  if X: echo 1\n")
    check one_line.fixedBranches == one_line.replace("if X:", "when X:")


  test "STYLE.md §3 condition is static where it reads only what build fixes":
    let cases = [
      ("X", true),
      ("not X", true),
      ("X and not Y", true),
      ("DIMENSIONS >= 3 and DIMENSIONS != 4", true),
      ("X.len > 0", true),  # length of constant
      ("len(X) > 0", true),
      ("high(X) == 2 or low(X) == 0 or ord(X) == 1 or card(X) == 2", true),
      ("X in {1, 2}", true),
      ("defined(release)", true),
      ("declared(foo) and compiles(foo())", true),
      ("compileOption(\"profiler\")", true),
      ("sizeof(int) == 8", true),
      ("X > 1.5 and Y < 0x1F and X != 2'u8", true),  # literals of float, hexadecimal and suffix
      ("L == 2", true),  # local constant reaches branch
      ("x == 1", false),  # runtime binding
      ("X == x", false),
      ("f(X)", false),  # call of routine runtime may run
      ("X.field", false),  # only length, bounds, ordinal and cardinal stay static
      ("ord(x) == 1", false),
      ("X and isOn()", false),
    ]
    for (condition, is_static) in cases:
      let
        source = module(
          "proc p(x: int) =\n  const L = 2\n  if " & condition & ":\n    echo 1\n"
        )
        report = (LINES_HEAD + 3, branched(condition))
      check source.branches == (if is_static: @[report] else: @[])


  test "STYLE.md §3 static and typedesc parameters and placeholders are fixed by build":
    let cases = [
      ("proc p[N: static int]() =\n  if N > 2:\n    echo 1\n", true),
      ("proc p(n: static int) =\n  if n > 2:\n    echo 1\n", true),
      ("proc p(G: typedesc) =\n  if G is int:\n    echo 1\n", true),
      ("proc p[T](t: T) =\n  if T is SomeFloat:\n    echo 1\n", true),
      ("proc p[T](t: T) =\n  if T isnot int:\n    echo 1\n", true),
      ("proc p(n: int) =\n  if n > 2:\n    echo 1\n", false),
    ]
    for (body, is_static) in cases:
      check module(body).branches.len == (if is_static: 1 else: 0)


  test "STYLE.md §3 if where compile time alone runs passes, since it is no runtime branch":
    # Case held: `pga/operators.nim` 81 and 105 read `if not as_unary` on static parameter of
    #     macro.
    #   Nim 2.4.0 cannot evaluate that `if` as `when` there.
    let cases = [
      "const C = if X: 1 else: 2\n",  # STYLE.md §5 writes `if` under `const`
      "const\n  C = if X: 1 else: 2\n",
      "macro m(as_unary: static bool): untyped =\n  if not as_unary:\n    discard\n" &
        "  newEmptyNode()\n",
      "macro m(): untyped =\n  if X:\n    discard\n  newEmptyNode()\n",
      "static:\n  if X:\n    echo 1\n",
      "func f(): int {.compileTime.} =\n  if X: 1 else: 2\n",
      "proc p() =\n  when X:\n    echo 1\n",  # already `when`
    ]
    for body in cases:
      check module(body).branches.len == 0
      check module(body).fixedBranches == module(body)


  test "STYLE.md §3 chain is static only where if and each elif are":
    let source = module("proc p(x: int) =\n  if X:\n    echo 1\n  elif x > 1:\n    echo 2\n")
    check source.branches.len == 0
    check source.fixedBranches == source
    let
      runtime = module("proc p(x: int) =\n  let v = if X: 1 elif x > 1: 2 else: 3\n  echo v\n")
      fixed = module("proc p() =\n  let v = if X: 1 elif Y: 2 else: 3\n  echo v\n")
    check runtime.branches.len == 0  # `elif` of same line joins chain
    check fixed.fixedBranches == fixed.replace("= if X", "= when X")


  test "STYLE.md §3 if expression is static only where each elif below its line is":
    # Case held: `contributor/ronri/pga_visualiser/src/desktop/main.nim` 3145 opens `if` in
    #     binding, and puts its `elif` on line below.
    #   Reading of its own line alone missed that `elif`.
    let
      runtime = module(
        "proc p(x: int) =\n  let v = if X: 1\n    elif x > 1: 2\n    else: 3\n  echo v\n"
      )
      fixed = module(
        "proc p() =\n  let v = if X: 1\n    elif defined(linux): 2\n    else: 3\n  echo v\n"
      )
    check runtime.branches.len == 0
    check runtime.fixedBranches == runtime
    check fixed.branches == @[(LINES_HEAD + 2, branched("X"))]
    check fixed.fixedBranches == fixed.replace("= if X", "= when X")


  test "STYLE.md §1 branch that declares name stays for hand, as when opens no scope":
    let
      given = module("proc p() =\n  if X:\n    let y = 1\n    echo y\n  else:\n    echo 2\n")
      reports = checkBranches("a.nim", given, CONSTANTS)
    check reports.mapIt((it.line, it.brief)) == @[(LINES_HEAD + 2, branched("X"))]
    check fixBranches("a.nim", given, CONSTANTS).source == given
    check fixBranches("a.nim", given, CONSTANTS).fixed.len == 0


  test "STYLE.md §1 expression whose branch declares name stays for hand too":
    # Case held: `initFoo2` of `tests/arc/tmovebug.nim` of Nim 2.4.4.
    #   Both its branches declare `s`, and `when` opens no scope for either.
    # Domain: declaration on line of `if`, on line below it, and in second branch alone.
    #   It also stands in bracket of statement, as `tcontrolflow.nim` holds it.
    #   Last two hold it deeper, under line that opens no scope either.
    for body in [
      "  echo if X: (let s = 1; s) else: 2\n",
      "  echo if X:\n      let s = 1; s\n    else:\n      let s = 2; s\n",
      "  echo if X: 1\n    else:\n      var s = 2; s\n",
      "  if X: 1\n  else:\n    (var s = 2; s)\n",
      "  if X:\n    when Y:\n      let s = 1\n",
      "  if X:\n    echo(\n      (let s = 1; s),\n    )\n",
    ]:
      let given = module("proc p() =\n" & body)
      check given.branches.len == 1  # reported still
      check given.fixedBranches == given


  test "STYLE.md §1 name that scope inside branch holds never leaves it, so fix writes when":
    # Domain: each statement whose body opens scope of its own.
    for opening in ["for i in 0 .. 2:", "while f():", "block:", "if f():", "try:"]:
      let given = module("proc p() =\n  if X:\n    " & opening & "\n      let s = 1\n      g(s)\n")
      check given.fixedBranches == given.replace("  if X:", "  when X:")
    # Case held: probe of reviewer, whose nested `else` and `elif` held fix back.
    #   Each takes scope from statement it continues, so one after `when` has none.
    for (opening, is_scope) in [
      ("if f():\n      g(1)\n    else:", true),
      ("if f():\n      g(1)\n    elif h():", true),
      ("if f():\n      g(1)\n    elif h():\n      g(2)\n    else:", true),
      ("case f()\n    of 1: g(1)\n    else:", true),
      ("case f()\n      of 1: g(1)\n      else:", true),
      ("when Y:\n      g(1)\n    else:", false),
      ("when Y:\n      if f(): g(1)\n    elif X:", false),
    ]:
      let given =
        module("proc p() =\n  if X:\n    " & opening & "\n        let s = 1\n        g(s)\n")
      check checkBranches("a.nim", given, CONSTANTS).len == 1  # reported still
      check given.fixedBranches ==
          (if is_scope: given.replace("  if X:", "  when X:") else: given)


  test "STYLE.md §1 branch that calls template which can declare stays for hand":
    # Case held: probe of reviewer, whose template declared `s` in branch by its parameter.
    #   Program printed 5 and 1, and 5 twice after fix.
    # Domain: template of file that declares or defers, on one line or more, or calls one that does.
    #   Macro of file can write anything, so it counts always.
    for declaring in [
      "template declare(name: untyped) =\n  let name {.inject.} = 5\n",
      "template declare(name: untyped) = (let name {.inject.} = 5)\n",
      "template declare: untyped =\n  var s {.inject.} = f(5)\n",
      "template declare(name: untyped) =\n  defer: f()\n",
      "template a(name: untyped) =\n  let name = 5\ntemplate declare(name: untyped) =\n  a(name)\n",
      "macro declare(name: untyped): untyped =\n  result = name\n",
    ]:
      let given = module(declaring & "proc p() =\n  if X:\n    declare(s)\n    echo s\n")
      check checkBranches("a.nim", given, CONSTANTS).len == 1  # reported still
      check given.fixedBranches == given
    let plain = module(
      "template show(x: var int) =\n  echo x\nproc p() =\n  if X:\n    show(s)\n"
    )
    check plain.fixedBranches == plain.replace("  if X:", "  when X:")


  test "STYLE.md §1 branch that defers act stays for hand, as when would defer it past branch":
    # Case held: probe of reviewer, whose program printed `body` before `deferred` after fix.
    for body in ["    defer: f()\n    g()\n", "    defer:\n      f()\n    g()\n"]:
      let given = module("proc p() =\n  if X:\n" & body & "  h()\n")
      check given.branches.len == 1  # reported still
      check given.fixedBranches == given


  test "STYLE.md §1 parameter of routine on one line shadows constant of its name":
    let given = module("func f(X: bool): int = (if X: 1 else: 2)\n")
    check given.branches.len == 0
    check given.fixedBranches == given


  test "STYLE.md §3 name shadows constant however it is spelled, and on line of branch too":
    # Case held: probes of reviewer, whose fix wrote `when` that build refuses.
    for body in [
      "const isDebug = true\nproc f(is_debug: bool): int = (if isDebug: 1 else: 2)\n",
      "const isDebug = true\nproc f(): int =\n  let is_debug = g()\n  if isDebug: 1 else: 2\n",
      "let is_debug = g()\nproc f(): int =\n  if isDebug: 1 else: 2\n",
      "const X = true\nproc f(): int = (let X = g(); if X: 1 else: 2)\n",
      "const X = true\nproc f() =\n  for X in [true, false]: echo(if X: 1 else: 2)\n",
    ]:
      let given = module(body)
      check checkBranches("a.nim", given, @["isDebug"]).len == 0
      check fixBranches("a.nim", given, @["isDebug"]).source == given
    let lambda = module("const X = true\nlet f = proc (X: bool): int = (if X: 1 else: 2)\n")
    check lambda.branches.len == 1  # cost: parameter of lambda is unread, and build refuses fix


  test "STYLE.md §1 branch over code that template takes stays for hand, as that code can declare":
    # Case held: `doAssertRaises` of `lib/std/assertions.nim` of Nim 2.4.4.
    #   Its `if true:` opens scope for names of code it takes.
    # Domain: each type of parameter that takes code, no type among them, alone or in group.
    #   Branch names it on line of `if` or below it, and spells it as Nim compares names.
    for kind in ["untyped", "typed", "varargs[untyped]", "varargs[typed]"]:
      for body in [
        "  if X:\n    code\n", "  if X: code\n", "  if X:\n    try: code\n    except: f()\n",
      ]:
        for parameters in ["code: ", "a: int; code: ", "code, other: "]:
          let given = module("template t(" & parameters & kind & ") =\n" & body)
          check checkBranches("a.nim", given, CONSTANTS).len == 1  # reported still
          check given.fixedBranches == given
    for template_taking in [
      "template t(code) =\n  if X: code\n",
      "template t(a: int, code) =\n  if X: code\n",
      "template t(the_code: untyped) =\n  if X: theCode\n",
      "template t(code: untyped) = (if X: code)\n",
      "template t(code: unTyped) =\n  if X: code\n",
      "template t(`code`: untyped) =\n  if X: `code`\n",
    ]:
      let given = module(template_taking)
      check checkBranches("a.nim", given, CONSTANTS).len == 1  # reported still
      check given.fixedBranches == given
    let plain = module("template t(code: untyped) =\n  if X: f()\n")
    check plain.fixedBranches == plain.replace("if X", "when X")  # branch runs none of that code


  test "X.1 fix that would widen line past its limit stays for hand":
    let
      wide = "proc p() =\n  let v = if X: " & "1".repeat(76) & " else: 2\n"
      source = module(wide)
    check source.split('\n')[LINES_HEAD + 1].len == 100  # widest line allowed
    check source.branches.len == 1
    check source.fixedBranches == source


  test "fix settles, and reports each line it rewrites by rule":
    let
      source = module("proc p() =\n  if X:\n    echo 1\n  let v = if Y: 1 else: 2\n")
      fix = fixBranches("a.nim", source, CONSTANTS)
    check fix.fixed.mapIt((it.line, it.rule)) ==
      @[(LINES_HEAD + 2, Rule.StaticWhen), (LINES_HEAD + 4, Rule.StaticWhen)]
    check checkBranches("a.nim", fix.source, CONSTANTS).len == 0
    check fixBranches("a.nim", fix.source, CONSTANTS).source == fix.source


  test "constant is name const binds at module level and exports, for other modules":
    let source = module(
      "const X* = 1\n" &
      "const\n  Y* {.intdefine.} = 2\n  Z = 3\n" &
      "let W* = 4\n" &
      "proc p() =\n  const L* = 5\n  discard L\n" &
      "when true:\n  const V* = 6\n"
    )
    check source.constantsExported == @["X", "Y", "V"]


  test "STYLE.md §3 name that runtime parameter, binding or loop variable shadows is runtime":
    let source = module(
      "const N = 3  ## Count.\n\n\nproc p(N: int) =\n  ## Print.\n  if N > 2:\n    echo 1\n\n\n" &
        "proc q(k: int) =\n  ## Print.\n  for N in 0 ..< k:\n    if N > 1:\n      echo N\n\n\n" &
        "proc r() =\n  ## Print.\n  let N = 5\n  if N > 4:\n    echo N\n"
    )  # probe of critic: `when` there cannot evaluate `N`, so fix would break build
    check checkBranches("a.nim", source).len == 0
    check fixBranches("a.nim", source, @[]).source == source
    check module("const N = 3\nproc p() =\n  if N > 2:\n    echo 1\n").branches.len == 1
      # unshadowed, constant still reads static
    let global = module(
      "let COUNT = 5  ## Count.\n\n\nproc p() =\n  ## Print.\n  if COUNT > 2:\n    echo 1\n"
    )
    check checkBranches("a.nim", global, @["COUNT"]).len == 0
      # global `let` of file shadows constant other module exports, imported or not
    check fixBranches("a.nim", global, @["COUNT"]).source == global


  test "module reads constants it binds itself, with none from caller":
    let source = module("const Q = 3\nproc p() =\n  if Q > 2:\n    echo 1\n")
    check checkBranches("a.nim", source).mapIt(it.line) == @[LINES_HEAD + 3]
    check fixBranches("a.nim", source, @[]).source == source.replace("  if Q", "  when Q")


  test "chain reports and fixes branch on constant in module alone":
    let
      given =
        module("const Q = 3  ## Count.\n\n\nproc p() =\n  ## Print.\n  if Q > 2:\n    echo 1\n")
      written = given.replace("  if Q", "  when Q")
    check checkFormatting("a.nim", given, Dialect.Module).anyIt(it.rule == Rule.StaticWhen)
    check formatted("a.nim", given, Dialect.Module).source == written
    check formatted("a.nims", given, Dialect.Script).source == given  # script runs in VM alone


  test "command line reads constants each module of package exports":
    let
      files = @[
        ("/p/src/a.nim", module("const X* = 1  ## Count.\n")),
        (
          "/p/src/b.nim",
          module("import ./a\n\n\nproc p() =\n  ## Print.\n  if X > 0:\n    echo 1\n"),
        ),
      ]
      nimbles = {"/p/src/a.nim": "/p/p.nimble", "/p/src/b.nim": "/p/p.nimble"}.toTable
      outcome = outcome(files, [], is_check = false, nimbles = nimbles)
    check outcome.lines.anyIt(it.startsWith("/p/src/b.nim:" & $(LINES_HEAD + 6) & ": when-static"))
    check outcome.written.anyIt(it[0] == "/p/src/b.nim" and "  when X > 0:" in it[1])
    let apart = outcome(files[1 .. 1], [], is_check = false, nimbles = nimbles)
    check apart.lines.allIt("when-static" notin it)  # constant of module not run stays unread
