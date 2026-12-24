## Replicate STYLE.md §5 on calls of `define…` and `emit…`.
##   Dotted call becomes prefix call with receiver first.
##   Module path and `construct…` call stay.
##   Fix changes nothing else, and nothing second time.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[generations, reports, rules]
import ./readings


const  #  List calls that fixer writes again, keeps, or leaves for hand.
  CALLS_FIXED = [
    ("discard MESHES.emitObject(placed, tint, scale)\n",
      "discard emitObject(MESHES, placed, tint, scale)\n"),
    ("result.add node.emitFunc(name)\n", "result.add emitFunc(node, name)\n"),
    ("let n = data.emitEnum()\n", "let n = emitEnum(data)\n"),
    ("let n = data.emitEnum\n", "let n = emitEnum(data)\n"),
    ("let n = a[i].b.emitEnum(c)\n", "let n = emitEnum(a[i].b, c)\n"),
    ("let n = (a & b).emitEnum(c)\n", "let n = emitEnum(a & b, c)\n"),
    ("let n = -x.emitSigned(c)\n", "let n = -emitSigned(x, c)\n"),
    ("CAYLEY.defineOperator(symbols = \"∧\")\n", "defineOperator(CAYLEY, symbols = \"∧\")\n"),
    ("let n = x.emitA(y).emitB(z)\n", "let n = emitB(emitA(x, y), z)\n"),
    ("let n = x.emitA.len\n", "let n = emitA(x).len\n"),
    ("let n = cast[int](a + b).emitA\n", "let n = emitA(cast[int](a + b))\n"),
    ("let n = @[a].emitA(c)\n", "let n = emitA(@[a], c)\n"),
    ("let n = \"abc\"[i].emitA\n", "let n = emitA(\"abc\"[i])\n"),
    ("let n = static(3).emitA(c)\n", "let n = emitA(static(3), c)\n"),
    ("let n = a div(b + c).emitA\n", "let n = a div emitA(b + c)\n"),
    ("let n = x.emitA - c\n", "let n = emitA(x) - c\n"),
  ]
    ## Pair dotted call and prefix call fixer writes.
    ##   Cases:
    ##     Arguments, and none.
    ##     Bare name, chain and group as receiver.
    ##     Prefix operator before, named argument, call inside receiver, chain after.
    ##     `cast` and `@` as receiver, word glued before group, binary operator after.
  CALLS_KEPT = [
    "import rga_visualiser/tessellate\ndiscard tessellate.emitObject(placed)\n",
    "let anti = base.constructAnti(COMPLEMENT)\n",
    "discard emitObject(MESHES, placed)\n",
    "let e = x.emission(y)\n",
    "let e = x.emitter\n",
    "let d = x.defined\n",
    "## Doc names `MESHES.emitObject`.\n",
    "let s = \"MESHES.emitObject(x)\"\n",
  ]
    ## List source rule reads no dotted call in.
    ##   Cases: module path, `construct…` call, prefix call, verb with no capital after it, comment,
    ##       string.
  CALLS_HAND = [
    "let n = data\n  .emitEnum(c)\n",
    "let n = x.emitEnum[int](c)\n",
    "x.emitEnum c\n",
    "x.emitEnum -c\n",
    "x.emitEnum cast[int](c)\n",
    "x.emitEnum not c\n",
    "x.emitEnum static(4)\n",
    "x.emitEnum #[ Note. ]# c\n",
    "x.emitEnum\"c\"\n",
    "discard x.emitEnum(\n  c,\n)\n",
    ".emitEnum(c)\n",
  ]
    ## List dotted call check reports and fixer leaves for hand.
    ##   Cases: receiver above `.`, generic, command call, arguments below `(`,
    ##       no receiver at start of file.


func fixed(source: string): string =
  ## Fix calls of `define…` and `emit…` in source, as `koch fix` does.
  fixGenerations("a.nim", source).source


func isSettled(source: string): bool =
  ## Decide whether source reports no dotted call and fixes to itself again.
  source.isSettledBy(checkGenerations("a.nim", source), fixGenerations("a.nim", source))



suite "Style §5: Generation Call":
  test "dotted call of `define…` or `emit…` becomes prefix call, receiver first":
    for (source, prefixed) in CALLS_FIXED:
      check checkGenerations("a.nim", source).len > 0
      check source.fixed == prefixed


  test "fixed call settles: no finding, and fix writes nothing second time":
    for (_, prefixed) in CALLS_FIXED:
      check prefixed.isSettled  # idempotent


  test "module path, `construct…` call, prefix call and other words stay":
    for kept in CALLS_KEPT:
      check kept.isSettled


  test "receiver above dot, generic, command call and arguments below `(` report, but stay":
    for kept in CALLS_HAND:
      check checkGenerations("a.nim", kept).len == 1
      check kept.fixed == kept


  test "finding names rule, line and call as written, and rewrite its line":
    let found = checkGenerations("a.nim", "let a = 1\ndiscard MESHES.emitObject(placed)\n")
    check found.mapIt((it.line, it.rule)) == @[(2, Rule.CallGeneration)]
    check found[0].brief == "call of `define…` or `emit…` is prefix call, as " &
      "`emitFunc(name, docs)`; got `MESHES.emitObject`; help: write the call as a prefix call, " &
      "its receiver as first argument"
    check fixGenerations("a.nim", "\ndiscard MESHES.emitObject(placed)\n").fixed.mapIt(
      (it.line, it.rule)
    ) == @[(2, Rule.CallGeneration)]
    check checkGenerations("a.nim", CALLS_HAND[0])[0].brief.endsWith("got `.emitEnum`; help: " &
      "write the call as a prefix call, its receiver as first argument")
