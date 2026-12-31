## Hold configurations to Article X.11, as Architect ruled on rule 14 of #443.
##   Definitions of one configuration standing next to each other share one block.
##   Configuration build gets by default comes first.
##   Fix joins two blocks only where nothing stands between them.
##   Fix swaps, where default stands last:
##     Branches of two-way `when`.
##     Two blocks of complementary configurations side by side (ruling `D3 a` of #980).
##   Definition never leaves its family.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, tables, unittest]
import ../../src/knoller/[chain, command, configurations, reports]


const  #  Quote blocks of PGA library, and message and help of each finding.
  ALGEBRA =
    "const\n  DIMENSIONS* {.define: \"pga.dimensions\".} = 4\n" &
    "  IS_CONFORMAL* {.define: \"pga.is_conformal\".} = false\n  IS_RIGID* = not IS_CONFORMAL\n"
    ## Quote lines 77 to 80 of `pga/algebra.nim` of PGA library at `3d9696e`: configuration
    ##     constants.
  FORMAL =
    "type\n  Formal*[T] = object\n    when IS_CONFORMAL:\n      flat*, round*: T\n" &
    "    else:\n      round*: T\n"
    ## Quote lines 33 and 36 to 40 of `pga/cayleys.nim` at `3d9696e`, type section cut to `Formal`.
  SWAPPED =
    "type\n  Formal*[T] = object\n    when IS_RIGID:\n      round*: T\n" &
    "    else:\n      flat*, round*: T\n"
    ## Hold `FORMAL` with its default first, as fix writes it.
  ORDER = "configuration build gets by default comes first; got `"
    ## Open message of branch putting default last.
  JOIN = "definitions of one configuration standing next to each other share one block; got `"
    ## Open message of blocks side by side.
  HELP_ORDER = "; help: put the block of the configuration that the build gets by default first"
    ## Give help of branch putting default last.
  HELP_JOIN = "; help: join the two blocks into one block of the configuration"
    ## Give help of blocks side by side.


func library(): Configurations =
  ## Read defaults of configurations of library, from its constants.
  readConfigurations([ALGEBRA])


func found(source: string): seq[(int, string)] =
  ## Read line and message of each report of configuration blocks in source.
  checkConfigurations("a.nim", source, library()).mapIt((it.line, it.brief))


func fixed(source: string): string =
  ## Join and order configuration blocks of source, as `koch fix` does.
  fixConfigurations("a.nim", source, library()).source



suite "Configurations":
  test "constant read from define gives its default, and constant written `not` the other":
    let read = library()
    check read.defaults == {"IS_CONFORMAL": false, "IS_RIGID": true}.toTable
      # define of number names no configuration
    check read.complements == {"IS_CONFORMAL": "IS_RIGID", "IS_RIGID": "IS_CONFORMAL"}.toTable
    check readConfigurations([
      "const HAS_FORMS_DENSE* {.booldefine: \"pga_benchmark.has_forms_dense\".} = true\n",
    ]).defaults == {"HAS_FORMS_DENSE": true}.toTable  # line 45 of `measurements.nim` of benchmark
    let routine = readConfigurations(["proc p() =\n  ## Do.\n  let IS_X = not IS_CONFORMAL\n"])
    check routine.defaults.len == 0  # binding of routine names no configuration
    check readConfigurations(["const IS_FAST* {.booldefine.}: bool = false\n"]).defaults ==
      {"IS_FAST": false}.toTable  # binding that states its type


  test "two-way branch putting default last reports, and fix swaps its branches":
    check FORMAL.found == @[(3, ORDER & "when IS_CONFORMAL:` first" & HELP_ORDER)]
    check FORMAL.fixed == SWAPPED
    check SWAPPED.found.len == 0
    let own = readConfigurations(["const IS_FAST* {.booldefine.} = false\n"])
    check fixConfigurations("a.nim", "when IS_FAST:\n  a()\nelse:\n  b()\n", own).source ==
      "when not IS_FAST:\n  b()\nelse:\n  a()\n"  # no constant names complement
    check fixConfigurations("a.nim", "when not IS_FAST:\n  b()\nelse:\n  a()\n", own).fixed.len == 0


  test "branch in branch of `when` reads order, and head with comment stays for hand":
    check "when DIMENSIONS > 3:\n  when IS_CONFORMAL:\n    a()\n  else:\n    b()\n".found
      .mapIt(it[0]) == @[2]  # `when` opens no scope
    for left in [
      "when IS_CONFORMAL:  # Flat parts.\n  a()\nelse:\n  b()\n",  # comment on head of branch
      "when IS_CONFORMAL:\n  a()\nwhen IS_CONFORMAL:  # Carriers.\n  b()\n",  # on head it joins
      "when IS_CONFORMAL:\n  a()\nwhen IS_CONFORMAL:\n    b()\n",  # body at other indent
    ]:
      check left.found.len == 1
      check left.fixed == left  # fix writes no comment away, and moves no body to other indent


  test "branch whose default no define gives, or that holds no definition, passes":
    for kept in [
      "when defined(js):\n  a()\nelse:\n  b()\n",  # target sets symbol, so no define gives it
      "when IS_CONFORMAL:\n  a()\nelif DIMENSIONS > 3:\n  b()\nelse:\n  c()\n",  # three branches
      "proc p() =\n  ## Do.\n  when IS_CONFORMAL:\n    a()\n  else:\n    b()\n",  # inside routine
      "const C = block:\n  when IS_CONFORMAL:\n    1\n  else:\n    2\n",  # inside value of block
      "when IS_CONFORMAL: a()\nelse: b()\n",  # branches on lines of heads
    ]:
      check kept.found.len == 0
      check kept.fixed == kept


  test "blocks of one configuration side by side join, with blank lines between kept":
    let source = "when IS_CONFORMAL:\n  func a*() = discard\n\n\nwhen IS_CONFORMAL:\n" &
      "  func b*() = discard\n"
    check source.found == @[(5, JOIN & "when IS_CONFORMAL:` at lines `1` and `5`" & HELP_JOIN)]
    check source.fixed == "when IS_CONFORMAL:\n  func a*() = discard\n\n\n  func b*() = discard\n"
    check source.fixed.found.len == 0
    check "when IS_CONFORMAL :\n  a()\nwhen IS_CONFORMAL:\n  b()\n".found.len == 1
      # spaces aside, one configuration


  test "blocks of one configuration apart, or not alike, stay":
    for kept in [
      "when IS_CONFORMAL:\n  a()\nb()\nwhen IS_CONFORMAL:\n  c()\n",  # definition between
      "when IS_CONFORMAL:\n  a()\n# Carriers.\nwhen IS_CONFORMAL:\n  c()\n",  # comment between
      "when IS_RIGID:\n  a()\nelse:\n  b()\nwhen IS_RIGID:\n  c()\n",  # other branch, default first
      "when IS_RIGID:\n  a()\nwhen IS_CONFORMAL:\n  c()\n",  # family differing by configuration
      "when isMainModule:\n  a()\nwhen isMainModule:\n  c()\n",  # entry block, no configuration
      "when compileOption(\"x\"):\n  a()\nwhen compileOption(\"x\"):\n  b()\n",  # option, none
      "when IS_CONFORMAL:\n  let s = \"\"\"\nx\n\"\"\"\nwhen IS_CONFORMAL:\n  b()\n",
        # cost: line of string at column 0 ends body
    ]:
      check kept.found.len == 0
      check kept.fixed == kept


  test "blocks of complementary configurations side by side, default last, report and swap":
    # Ruling `D3 a` of #980: X.11 asks default first beside complement too.
    #   So pair that puts default last reports, as two-way branch does, and fix swaps blocks.
    #     Blank lines between blocks are kept.
    let source = "when IS_CONFORMAL:\n  func a*() = discard\n\n\nwhen IS_RIGID:\n" &
      "  func b*() = discard\n"
    check source.found == @[(1, ORDER & "when IS_CONFORMAL:` first" & HELP_ORDER)]
    check source.fixed == "when IS_RIGID:\n  func b*() = discard\n\n\nwhen IS_CONFORMAL:\n" &
      "  func a*() = discard\n"
    check source.fixed.found.len == 0
    check fixConfigurations("a.nim", source, library()).fixed.mapIt(it.line) == @[1]
    check fixConfigurations("a.nim", source, library()).origin == @[5, 6, 3, 4, 1, 2, 7]
    for (written, swapped) in [
      (
        "when IS_CONFORMAL:\n  a()\nwhen not IS_CONFORMAL:\n  b()\n",
        "when not IS_CONFORMAL:\n  b()\nwhen IS_CONFORMAL:\n  a()\n",
      ),  # complement written with `not`
      (
        "when not IS_RIGID:\n  a()\nwhen IS_RIGID:\n  b()\n",
        "when IS_RIGID:\n  b()\nwhen not IS_RIGID:\n  a()\n",
      ),  # first condition written with `not`
      (
        "when IS_CONFORMAL:  # Flat parts.\n  a()\nwhen IS_RIGID:  # Round parts.\n  b()\n",
        "when IS_RIGID:  # Round parts.\n  b()\nwhen IS_CONFORMAL:  # Flat parts.\n  a()\n",
      ),  # each head keeps its comment, since fix writes no head
      (
        "type\n  Formal*[T] = object\n    when IS_CONFORMAL:\n      flat*, round*: T\n" &
          "    when IS_RIGID:\n      round*: T\n",
        "type\n  Formal*[T] = object\n    when IS_RIGID:\n      round*: T\n" &
          "    when IS_CONFORMAL:\n      flat*, round*: T\n",
      ),  # `FORMAL` written as pair, among fields of object
    ]:
      checkpoint written
      check written.found.len == 1
      check written.fixed == swapped
      check swapped.found.len == 0
    let both = readConfigurations([ALGEBRA, "const HAS_DENSE* {.booldefine.} = true\n"])
    for kept in [
      "when IS_RIGID:\n  a()\nwhen IS_CONFORMAL:\n  b()\n",  # default first
      "when IS_CONFORMAL:\n  a()\nb()\nwhen IS_RIGID:\n  c()\n",  # definition between
      "when IS_CONFORMAL:\n  a()\n# Rigid.\nwhen IS_RIGID:\n  c()\n",  # comment between
      "when IS_CONFORMAL:\n  a()\nwhen IS_RIGID:\n  b()\nelse:\n  c()\n",  # other branch
      "when IS_CONFORMAL:\n  a()\nwhen HAS_DENSE:\n  b()\n",  # no complement, though default
      "when defined(js):\n  a()\nwhen not defined(js):\n  b()\n",  # no define gives default
      "when not IS_RIGID:\n  a()\nwhen not IS_CONFORMAL:\n  b()\n",
        # cost: complement written otherwise names no pair
      "proc p() =\n  ## Do.\n  when IS_CONFORMAL:\n    a()\n  when IS_RIGID:\n    b()\n",
        # inside routine
      "const C = block:\n  var c = 0\n  when IS_CONFORMAL:\n    inc c\n" &
        "  when IS_RIGID:\n    inc c, 2\n  c\n",
        # inside value of block, as `CATALOGUE` of `pga_benchmark`
    ]:
      checkpoint kept
      check checkConfigurations("a.nim", kept, both).len == 0
      check fixConfigurations("a.nim", kept, both).source == kept


  test "chain and command line read defaults of package across its modules":
    check formatted("a.nim", FORMAL, Dialect.Module, configurations = library()).source.contains(
      "when IS_RIGID:"
    )
    check formatted("a.nim", FORMAL, Dialect.Module).source.contains("when IS_CONFORMAL:")
      # no defaults, no order
    let outcome = outcome(
      [("pga/algebra.nim", ALGEBRA), ("pga/cayleys.nim", FORMAL)], [], is_dry_run = true,
      nimbles = {"pga/algebra.nim": "pga.nimble", "pga/cayleys.nim": "pga.nimble"}.toTable,
    )
    check outcome.lines.anyIt(it == "pga/cayleys.nim:3: configuration-block to fix")
    let part = outcome(
      [("pga/cayleys.nim", FORMAL)], [], is_dry_run = true,
      nimbles = {"pga/cayleys.nim": "pga.nimble"}.toTable,
    )
    check not part.lines.anyIt("configuration-block" in it)
      # run on part of package reads defaults of its own files alone
