## Replicate STYLE.md §5 on `to<Target>` call of compound argument.
##   Call stays prefix call, so no parentheses hide it.
##   Fix gives group's parentheses to call, and writes nothing second time.
##   Case held (rule 15 of #443): `(not b.toFlags and mask).toBasis` and `(|𝐦).toMultivector`
##       stayed by dot.
##     Case is lines 617 of `pga/cayleys.nim` and 344 of `tests/suites.nim` of PGA library at
##         `3d9696e`.
##     `test_regressions.nim` holds both through whole chain.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[prefixes, reports, rules]
import ./readings


func fixed(source: string): string =
  ## Fix `to<Target>` calls of compound argument in source, as `koch fix` does.
  fixPrefixes("a.nim", source).source


func isSettled(source: string): bool =
  ## Decide whether source reports no prefix finding and fixes to itself again.
  source.isSettledBy(checkPrefixes("a.nim", source), fixPrefixes("a.nim", source))


func nested(depth: int): string =
  ## Write line of `to<Target>` call nested `depth` deep, each around compound argument.
  result = "(a + b).toX"
  for _ in 2 .. depth: result = "(" & result & " + c).toX"
  result = "let m = " & result & "\n"



suite "Style §5: Conversion Prefix":
  test "`to<Target>` of compound argument by dot becomes prefix call, group's parentheses its own":
    for (given, written) in [
      ("let b = (not f.toFlags and mask).toBasis.toSigned\n",
       "let b = toBasis(not f.toFlags and mask).toSigned\n"),  # chain goes on after call
      ("check ^((|m).toMultivector) =~ x\n", "check ^(toMultivector(|m)) =~ x\n"),  # operator
      ("let s = ($rule).toLowerAscii\n", "let s = toLowerAscii($rule)\n"),  # `to` and capital
      ("let m = (a + b).toMultivector\n", "let m = toMultivector(a + b)\n"),
      ("let m = (-v).toMultivector\n", "let m = toMultivector(-v)\n"),
      ("let m = (a + b).toX(c)\n", "let m = toX(a + b, c)\n"),  # arguments follow group
      ("let m = (a + b).toX()\n", "let m = toX(a + b)\n"),  # empty call
      ("let m = ((a + b).toX + c).toY\n", "let m = toY(toX(a + b) + c)\n"),  # inner first
    ]:
      check given.fixed == written
      check written.isSettled
    let found = checkPrefixes("a.nim", "let a = 1\nlet m = (a + b).toMultivector\n")
    check found.mapIt((it.line, it.rule)) == @[(2, Rule.PrefixConversion)]
    check found[0].brief.endsWith("got `(a + b).toMultivector`; expect `toMultivector(a + b)`; " &
      "help: write the conversion as a prefix call")
    check fixPrefixes("a.nim", "let m = (a + b).toX\n").fixed.mapIt(it.line) == @[1]


  test "prefix call holds `@` of its group, and stands apart from word before it":
    # Case as found (K6 of #1549): `@("ab" & "c").toFirst` became `@toFirst("ab" & "c")`.
    for (given, written) in [
      ("let y = @(a & b).toY\n", "let y = toY(@(a & b))\n"),
      ("let y = a & @(b & c).toY(d)\n", "let y = a & toY(@(b & c), d)\n"),
      ("let y = not(a > b).toZ\n", "let y = not toZ(a > b)\n"),
      ("let y = a div(b + c).toY\n", "let y = a div toY(b + c)\n"),
      ("echo (a + b).toX - c\n", "echo toX(a + b) - c\n"),  # binary, so no command call
      ("echo (a + b).toX, c\n", "echo toX(a + b), c\n"),
      ("let y = (a + b).toX\nc d\n", "let y = toX(a + b)\nc d\n"),  # next line is no argument
      ("echo (a + b).toX div c\n", "echo toX(a + b) div c\n"),
    ]:
      check given.fixed == written
      check written.isSettled


  test "command call of compound argument reports, but stays; value of `cast` is no group":
    # Cases as found (K5 and K24 of #1549): `(a + b).toX c` became `toX(a + b) c`.
    #   `cast[string]("A" & "B").toLowerAscii` became `cast[string]toLowerAscii("A" & "B")`.
    # Domain:
    #   Argument of each kind of token, and each keyword that opens one.
    #   Argument after comment, and string glued after name.
    for argument in ["c", "-c", "(c)", "[c]", "{c}", "1", "\"c\"", "'c'", "`c`", "cast[int](c)",
                     "not c", "if c: 1 else: 2", "case c of 1: 1 else: 2", "when c: 1 else: 2",
                     "static(4)", "type(c)", "addr c", "nil", "proc () = discard", "block: c",
                     "#[ Note. ]# c", "#[ Note. ]# -c"]:
      let source = "echo (a + b).toX " & argument & "\n"
      check checkPrefixes("a.nim", source).len == 1
      check source.fixed == source
    check "echo (a + b).toX\"c\"\n".fixed == "echo (a + b).toX\"c\"\n"  # argument, as `\"c\"` is
    for joined in ["and c", "div c", "is int", "#[ Note. ]# - c", "{.gcsafe.}"]:
      check ("discard (a + b).toX " & joined & "\n").fixed ==
          "discard toX(a + b) " & joined & "\n"
    # Case as found (review of #1700): `type(a + b).toY` became `type toY(a + b)`, which compiled,
    #     and gave type of value in place of name of type.
    for source in ["let y = cast[int8](a + b).toY\n", "let y = f(a)(b + c).toY\n",
                   "let y = type(a + b).toY\n", "let y = addr(a + b).toY\n",
                   "let y = static(a + b).toY\n", "let y = cast[int8] (a + b).toY\n",
                   "let y = up[a](b + c).toY\n"]:
      check source.isSettled


  test "fixer takes 8 passes at most, inner call first, so one call leaves outer call of nest of 9":
    # Case of review of record: `PASSES_MAX` held no case.
    #   Each pass writes calls whose spans hold none.
    #   So one call of fixer settles nest of 8, and leaves outer call of nest of 9.
    #     Next round of chain writes that outer call.
    check nested(8).fixed.isSettled
    let left = nested(9).fixed
    check checkPrefixes("a.nim", left).len == 1
    check left.fixed.isSettled


  test "plain group, literal, tuple, call and other name stay; generic and wrapped call report":
    for kept in [
      "let m = (a).toMultivector\n",  # one plain operand: no compound
      "let m = (a.b[0]).toMultivector\n",  # plain operand with field and index
      "let m = (1).toMultivector\n",  # one literal
      "let m = (a, b).toMultivector\n",  # tuple is no group
      "let m = f(a + b).toMultivector\n",  # parentheses of call
      "let m = (a + b).len\n",  # no `to<Target>`
      "let m = (a + b).topology\n",  # no capital after `to`
      "let m = toMultivector(a + b)\n",  # prefix call already
      "let s = \"(a + b).toX\"  # (a + b).toX\n",  # string and comment
    ]:
      check kept.isSettled
    for (reported, line) in [
      ("let m = (a + b).toX[float]\n", 1),  # generic call
      ("let m = (a +\n    b).toX\n", 2),  # group spans lines
      ("let m = (a + b).toX(\n  c,\n)\n", 1),  # arguments span lines
    ]:
      check checkPrefixes("a.nim", reported).mapIt(it.line) == @[line]
      check reported.fixed == reported  # hand writes layout it chose
