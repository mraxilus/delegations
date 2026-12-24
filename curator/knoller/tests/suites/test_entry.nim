## Replicate entry block of `entry.nim` header.
##   Binding in entry block is reported, and body moved into `proc main`, or left with reason.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]
import ../../src/knoller/[entry, names, reports]
import ./sources



suite "Entry block":
  test "V.10 entry block stays where routine would read it otherwise, and refusal says why":
    let refused = [
      ("when isMainModule:\n  var count {.global.} = 0\n",
        "`{.global.}` binds at module level alone"),
      ("when isMainModule:\n  let code = run()\n  quit code\n",
        "`quit` at block's own indent returns value, which `quit main()` would carry"),
      (ENTRY_BINDS, "`main` stands in module already"),
      ("when isMainModule and defined(js):\n  let a = 1\n",
        "`when isMainModule and defined(js):` guards more than `isMainModule`"),
      ("when isMainModule:\n  import std/os\n  let a = paramStr(1)\n",
        "`import` stands at module level alone"),
      ("when isMainModule:\n  when defined(posix):\n    import std/posix\n  let a = 1\n",
        "`import` stands at module level alone"),  # at any depth of block
      ("when isMainModule:\n  proc shown*() = discard\n  let a = 1\n",
        "export marker of `shown` stands at module level alone"),
      ("when isMainModule:\n  let a = 1\nwhen isMainModule:\n  echo 2\n",
        "module holds `2` entry blocks"),
      ("when isMainModule:\n  let a = 1\n\necho a\n",
        "code below block reads `a`"),  # case as found (K28 of #1549): `a` was undeclared there
      ("import std/strformat\nwhen isMainModule:\n  let a_b = 1\nstdout.write &\"{aB}\"\n",
        "code below block reads `a_b`"),  # inside braces, and in other spelling of name
      ("when isMainModule:\n  when true:\n    let a = 1\necho `a`\n",
        "code below block reads `a`"),
      ("when isMainModule:\n  func f(): int = 1\n  let a = f()\necho f()\n",
        "code below block reads `f`"),  # routine moves too
      # Cases as found by review of #1707, each read below block: name under `when` or in section
      #     of types, member, and name that `fmt` reads from literal unglued.
      ("when isMainModule:\n  let a = 1\n  when true:\n    func f(): int = 1\necho f()\n",
        "code below block reads `f`"),
      ("when isMainModule:\n  type\n    Foo = object\n  let a = Foo()\necho Foo()\n",
        "code below block reads `Foo`"),
      ("when isMainModule:\n  type Kind = enum\n    First, Second\n  let a = First\necho Second\n",
        "code below block reads `Second`"),
      ("import std/strformat\nwhen isMainModule:\n  let a = 1\necho fmt(\"{a}\")\n",
        "code below block reads `a`"),
      ("import std/strformat\nwhen isMainModule:\n  let a = 1\necho \"{a}\".fmt\n",
        "code below block reads `a`"),
      ("when isMainModule:\n  let a = 1\n\ninclude other\n",
        "code that `include` brings below block may read its names"),
      ("when isMainModule:\n  var count = 0\n" &
        "  setControlCHook(proc () {.noconv.} = echo count)\n",
        "routine under `{.noconv.}` captures no local of `main`"),  # case as found (K29 of #1549)
      # Cases as found by review of #1707: convention in other spelling, of thread, and by pragma
      #     module declares.
      ("when isMainModule:\n  var count = 0\n" &
        "  setControlCHook(proc () {.noConv.} = echo count)\n",
        "routine under `{.noConv.}` captures no local of `main`"),
      ("when isMainModule:\n  var count = 0\n  proc work() {.thread.} = inc count\n",
        "routine under `{.thread.}` captures no local of `main`"),
      ("{.pragma: callback, raises: [], cdecl.}\nwhen isMainModule:\n  var count = 0\n" &
        "  proc work() {.call_back.} = inc count\n",
        "routine under `{.call_back.}` captures no local of `main`"),
      ("when isMainModule:\n  using n: int\n  let a = 1\n",
        "`using` stands at module level alone"),
      # Case as found by review of #1707: `@[foo]` printed field in place of `$` block declares,
      #     since generic of other module reads routines of module level alone.
      ("when isMainModule:\n  type Foo = object\n  func `$`(foo: Foo): string = \"foo\"\n" &
        "  let a = @[Foo()]\n  echo a\n",
        "generic reads routine `$` at module level alone"),
      ("when isMainModule:\n  let a = 1\n  when true:\n    proc show(b: int) = echo b\n  show a\n",
        "generic reads routine `show` at module level alone"),  # at any depth of block
    ]
    for (source, refusal) in refused:
      check source.blockEntry.refusal == refusal  # V.10
      check fixBlockEntry("a.nim", source).source == source  # V.10, block stays
    check ENTRY_CALLS.blockEntry.refusal.len == 0  # V.10, block binding nothing moves nothing
    check fixBlockEntry("a.nim", ENTRY_CALLS).source == ENTRY_CALLS  # V.10


  test "V.10 entry block holds no binding, each one finding, and block of calls passes":
    let found = checkBlockEntry("a.nim", ENTRY_BINDS)
    check found.mapIt((it.line, it.rule)) == @[
      (6, Rule.BlockEntry), (7, Rule.BlockEntry), (8, Rule.BlockEntry), (10, Rule.BlockEntry),
    ]  # `let`, `for`, `let` under it, `except … as`; routine inside block is local
    for (name, report) in zip(["verb", "path", "shown", "error"], found):
      check report.brief == "entry block holds no binding; got `" & name &
        "`; help: move the code that binds into `proc main` by hand, since `main` stands in " &
        "module already"  # V.10, name echoed, and why fix refuses block (#1127)
    check checkBlockEntry("a.nim", ENTRY_CALLS).len == 0  # V.10, calls bind nothing
    check checkBlockEntry("a.nim", "when isMainModule:\n  quit main()\n").len == 0  # V.10
    let refused = "when isMainModule:\n  var count {.global.} = 0\n"
    check checkBlockEntry("a.nim", refused).len == 1  # block fix leaves still reports
    check checkBlockEntry("a.nim", fixBlockEntry("a.nim", "when isMainModule:\n  let a = 1\n")
      .source).len == 0  # block fix moves reports none


  test "V.10 entry block moves into documented `proc main`, and block calls it":
    const
      entry = "import std/os\n\n\nwhen isMainModule:\n  let verb = paramStr(1)\n" &
        "  for path in [verb]:\n    echo path\n# After block.\n"
      moved = "import std/os\n\n\nproc main() =\n  ## TODO: Document.\n  let verb = paramStr(1)\n" &
        "  for path in [verb]:\n    echo path\n\n\nwhen isMainModule:\n  main()\n# After block.\n"
    let fix = fixBlockEntry("a.nim", entry)
    check fix.source == moved  # V.10
    check fix.fixed.mapIt(it.line) == @[5, 6]  # V.10, each binding check names
    check fix.origin == @[1, 2, 3, 0, 0, 5, 6, 7, 0, 0, 4, 0, 8, 9]  # report traces to source
    check checkBlockEntry("a.nim", entry).len == 2  # V.10, each binding
    check checkBlockEntry("a.nim", moved).len == 0 and checkNames("a.nim", moved, []).len == 0
    check fixBlockEntry("a.nim", moved).source == moved  # V.10, second fix changes nothing
    const branched = "when isMainModule:  # Run.\n  let a = 1\n  echo a\nelse:\n  discard\n"
    check fixBlockEntry("a.nim", branched).source == "proc main() =\n  ## TODO: Document.\n" &
      "  let a = 1\n  echo a\n\n\nwhen isMainModule:  # Run.\n  main()\nelse:\n  discard\n"
    const nested = "when isMainModule:\n  let code = run()\n  if code != 0: quit code\n"
    check nested.blockEntry.refusal.len == 0  # V.10, `quit` inside branch moves
    const apart = "include other\nwhen true:\n  func g(): int = 1\n  func i(j: int): int = j\n\n" &
        "when isMainModule:\n  let a = g()\n" &
        "  proc f() =\n    func h(b: int): int = b\n    echo h(a)\n  f()\n\n" &
        "let b = \"a\"  # a\nfunc h(): int = g()\necho b.len, h()\n"
    check apart.blockEntry.refusal.len == 0
      # parameter, nested routine, string, comment, and routine or `include` above name nothing
