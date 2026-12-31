## Replicate Article X.4.
##   Condition mixing `and` with `or` is parenthesised, as parser groups it.
##   `not` over binary expression is reported for hand.
##   Fix changes nothing else, and nothing second time.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
from std/unicode import runeLen, runeSubStr
import ../../src/knoller/[form, precedence, reports]
import ./readings


func fixed(source: string): string =
  ## Fix precedence of source, as `koch fix` does.
  fixMixtures("a.nim", source).source


func isSettled(source: string): bool =
  ## Decide whether source reports no mixture and fixes to itself again.
  source.isSettledBy(checkMixtures("a.nim", source), fixMixtures("a.nim", source))



suite "Article X.4":
  test "X.4 each run of `and` between `or` takes parentheses, as parser groups it":
    check "if a and b or c: discard\n".fixed == "if (a and b) or c: discard\n"
    check "let x = a or b and c\n".fixed == "let x = a or (b and c)\n"
    check "x = a and b or c and d xor e\n".fixed == "x = (a and b) or (c and d) xor e\n"
    check "let y = not a and b.c(d) or e[0] == 1\n".fixed ==
      "let y = (not a and b.c(d)) or e[0] == 1\n"  # `not` and `==` bind inside run
    check "f(a and b or c, d)\n".fixed == "f((a and b) or c, d)\n"  # inside call
    check "if a and b or c:\n  x\n".fixed.isSettled


  test "X.4 `cast`, `addr`, `static` and `type` open one operand, on either side of `and`":
    # Case as found (K4 of #1549): fixer wrote `cast([int](a) and b) or c`, which compiles nowhere.
    check "let x = cast[int](a) and b or c\n".fixed == "let x = (cast[int](a) and b) or c\n"
    check "let x = a or cast[int](b) and c\n".fixed == "let x = a or (cast[int](b) and c)\n"
    check "check cast[bool](a) and b or c\n".fixed == "check (cast[bool](a) and b) or c\n"
    check "let x = addr(a)[] and b or c\n".fixed == "let x = (addr(a)[] and b) or c\n"
    check "let x = addr a and b or c\n".fixed == "let x = addr (a and b) or c\n"  # command call
    check "let x = type(a) is int and b or c\n".fixed == "let x = (type(a) is int and b) or c\n"
    check "let x = static(1 < 2) and b or c\n".fixed == "let x = (static(1 < 2) and b) or c\n"
    check "let x = cast [int] (a) and b or c\n".fixed == "let x = (cast [int] (a) and b) or c\n"
    check "f(a)\"b\" and c or d\n".fixed == "f(a) (\"b\" and c) or d\n"  # string is argument
    # Case as found (random sources, 2026-12-24): `)` stood above field that goes on under it.
    check "let x = a or b and c\n    .d.e\n".fixed == "let x = a or (b and c\n    .d.e)\n"
    check "let x = a or b and c.\n    d\n".fixed == "let x = a or (b and c.\n    d)\n"


  test "X.4 command call holds its expression after head; space before parenthesis kept":
    check "check a and b or c\n".fixed == "check (a and b) or c\n"
    check "doAssert x.y == 1 and z or w, \"why\"\n".fixed ==
      "doAssert (x.y == 1 and z) or w, \"why\"\n"


  test "X.4 expression spans lines, delimiters bound it, and parentheses or one operator stay":
    check "if a and\n    b or c:\n  discard\n".fixed == "if (a and\n    b) or c:\n  discard\n"
    for kept in [
      "if (a and b) or c: discard\n",  # already grouped
      "if a and (b or c): discard\n",  # `or` inside group, `and` alone outside
      "let x = a and b\nlet y = c or d\n",  # two statements
      "for x in a and b or c: discard\n".replace(" or c", ""),  # loop head, no `or`
      "let s = \"a and b or c\"  # a and b or c\n",  # string and comment
      "proc f(x: int or float) = discard\n",  # type class, no `and`
      "if x.type is int and a or b: discard\n".replace(" or b", ""),  # field keyword
    ]:
      check checkMixtures("a.nim", kept).len == 0
      check kept.fixed == kept


  test "X.4 finding names line and expression; fix never writes wide line":
    let found = checkMixtures("a.nim", "let a = 1\nif a and b or c: discard\n")
    check found.mapIt(it.line) == @[2]
    check found[0].brief.endsWith("got `a and b or c`; help: put each run of `and` in parentheses")
    let near = "if " & "x".repeat(77) & " and b or c: discard\n"  # 100 runes; parentheses 102
    check near.fixed == near
    check checkMixtures("a.nim", near).len == 1  # finding stays for hand


  test "X.4 finding echoes expression whole up to runes of one line, and cuts it there":
    # Domain: expression over two lines whose text, joined, holds `LINE_MAX` runes, then one more.
    for (count, is_cut) in [(LINE_MAX, false), (LINE_MAX + 1, true)]:
      let
        name = "𝐦".repeat(count - "a and ".len - " or c".len)  # runes, never bytes
        whole = "a and " & name & " or c"
        found = checkMixtures("a.nim", "if a and\n    " & name & " or c: discard\n")
        echoed = if is_cut: whole.runeSubStr(0, LINE_MAX) & "…" else: whole
      check whole.runeLen == count
      check found.mapIt(it.message.endsWith("got `" & echoed & "`.")) == @[true]


  test "X.4 fix held on no line widens it, and keeps width guard on held line":
    let near = "if " & "x".repeat(77) & " and b or c: discard\n"  # 100 runes; parentheses 102
    check fixMixtures("a.nim", near, Held()).source ==
        "if (" & "x".repeat(77) & " and b) or c: discard\n"  # no line held: widens
    check fixMixtures("a.nim", near, Held(lines: @[1])).source == near  # its line held


  test "X.4 `not` over binary expression is reported, since Nim reads `(not a) == b`":
    let found = checkNegations("a.nim", "let x = not a == b\nlet y = not a.b(c) in s\n")
    check found.mapIt(it.line) == @[1, 2]
    check found[0].brief.endsWith("got `not a == b`; help: put the expression that `not` reads " &
      "in parentheses, as `not (a == b)`")
    for kept in [
      "let x = not (a == b)\n",  # parenthesised
      "let x = not a and b\n",  # `and` reads as expected
      "let x = (not a) == b\n",  # intent written
      "let x = not a.b\n",  # field, no operator
    ]:
      check checkNegations("a.nim", kept).len == 0
