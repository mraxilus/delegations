## Replicate Article IV.4: message ends echoing value in backticks, ``"…; got `{value}`."``.
##   Tail ending on word echoes none.
##   Fix adds backticks, and nothing else, and nothing second time.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[messages, reports]
import ./readings


func fixed(source: string): string =
  ## Fix messages of source, as `koch fix` does.
  fixMessages("a.nim", source).source


func isSettled(source: string): bool =
  ## Decide whether source reports no message finding and fixes to itself again.
  source.isSettledBy(checkMessages("a.nim", source), fixMessages("a.nim", source))



suite "Article IV":
  test "IV.4 interpolated value after `got` takes backticks":
    let source = "doAssert x, &\"Turn ended off centre; got {manner}.\"\n"
    check checkMessages("a.nim", source)[0].brief.endsWith("got `{manner}`; expect `{manner}`; " &
      "help: put the value in backticks")
    check source.fixed == "doAssert x, &\"Turn ended off centre; got `{manner}`.\"\n"
    check source.fixed.isSettled
    check "raise f(&\"Bad; got {a} against {b} for {c}.\")\n".fixed ==
      "raise f(&\"Bad; got `{a}` against `{b}` for `{c}`.\")\n"  # every value of tail
    check "let m = fmt\"Bad; got {x=}.\"\n".fixed == "let m = fmt\"Bad; got `{x=}`.\"\n"
    check "let m = &\"Bad {a}; got {{x}} `{b}`.\"\n".isSettled  # `{{` and value before tail


  test "IV.4 operand after `got` takes backtick at end of literal before, and start of one after":
    let source = "let m = \"Prompt over \" & $LIMIT & \" bytes; got \" & $count & \".\"\n"
    check checkMessages("a.nim", source).mapIt(it.brief) ==
      @["message ends echoing value in backticks, as ``…; got `{value}`.``; got " &
        "`$count`; expect `$count`; help: put the value in backticks"]  # tail alone echoes
    check source.fixed ==
      "let m = \"Prompt over \" & $LIMIT & \" bytes; got `\" & $count & \"`.\"\n"
    check source.fixed.isSettled
    check "f(\"Empty; got cell in row \" & row[0] & \".\")\n".fixed ==
      "f(\"Empty; got cell in row `\" & row[0] & \"`.\")\n"


  test "IV.4 tail spanning lines takes backticks on each line they land on":
    let source =
      "doAssert x,\n  &\"Holds at most {N} records; got \" &\n    &\"{count} at {at}.\"\n"
    check source.fixed ==
      "doAssert x,\n  &\"Holds at most {N} records; got \" &\n    &\"`{count}` at `{at}`.\"\n"
    let split = "f(\"Short; got \" &\n  $count & \" rows.\")\n"
    check split.fixed == "f(\"Short; got `\" &\n  $count & \"` rows.\")\n"
    check split.fixed.isSettled


  test "IV.4 tail ending on word echoes no value, and is no finding":
    for kept in [
      "f(\"Line ends with CR; got CRLF.\")\n",
      "f(\"Module carries pragma; got none.\")\n",
      "f(\"Checkouts differ; got exit `\" & $code & \"`.\")\n",  # backticks already
      "f(\"Name; got `\" & name & \"`.\")\n",
      "f(&\"Extent; got `{width}x{height}`.\")\n",  # one span holds both values
      "f(\"History; got `git \" & sub & \"`.\")\n",  # span text opens holds operand
      "f(\"Kind; got `\" & base & ext & \"`.\")\n",
      "f(\"Want `\" & a & \"`; got `\" & b & \"`.\")\n",  # span before `got` closed
      "# Comment; got {x}.\n",  # comment, never message
      "let detail = name & \" got \" & $count\n",  # no `; got`
    ]:
      check checkMessages("a.nim", kept).len == 0
      check kept.fixed == kept


  test "IV.4 operand glued to backtick that closes span is text of message, never value":
    for kept in [
      "check brief == \"Bad; got `x`\" & HELP\n",  # helper adds help, never value
      "check brief == &\"Bad; got `{x}`\" & HELP\n",
      "check brief == \"Bad; got `x`\" &\n  HELP\n",  # helper on next line
      "check brief == \"Bad; got `x`\" & nuance(3)\n",  # call as helper
      "check brief == \"\"\"Bad; got `x`\"\"\" & HELP\n",  # long literal
      "check brief == r\"Bad; got `x`\" & HELP\n",  # raw literal
      "f(\"Bad; got `\" & x & \"`\" & HELP)\n",  # span that operand stands in
    ]:
      check kept.isSettled
    check "f(\"Bad; got `x` for \" & key)\n".fixed ==
      "f(\"Bad; got `x` for `\" & key & \"`.\")\n"  # text between span and operand: value


  test "IV.4 operand ending message takes shape that ends message on its value":
    let ending = "f(\"Bad; got \" & $count)\n"
    check checkMessages("a.nim", ending).len == 1
    check ending.fixed == "f(\"Bad; got `\" & $count & \"`.\")\n"
    check ending.fixed.isSettled
    check "raise e(\"Exit; got `\" & $code & \"` --\\n\" & written)\n".fixed ==
        "raise e(\"Exit; got `\" & $code & \"` --\\n`\" & written & \"`.\")\n"  # span closed
    check "found.add \"Caption; got \" &\n  line.strip\n".fixed ==
        "found.add \"Caption; got `\" &\n  line.strip & \"`.\"\n"  # value on next line
    check "f(\"Rows; got \" & found.join(\", \"))\n".fixed ==
        "f(\"Rows; got `\" & found.join(\", \") & \"`.\")\n"  # call as value


  test "IV.4 value binding looser than `&`, or no literal before it, takes no shape":
    for kept in [
      "f(\"Bad; got \" & a == b)\n",  # `==` would take appended literal
      "f(\"Bad; got \" & a .. b)\n",  # range binds looser than `&` too
      "f(\"Bad; got \" & a & b)\n",  # last value follows operand, not literal
    ]:
      check kept.fixed == kept
      check checkMessages("a.nim", kept).len > 0  # finding stays for hand


  test "IV.4 command call ending message takes no shape, since `&` after it joins its argument":
    # Case as found (K26 of #1549): `up x` took `` & "`." ``, which went into `up`.
    #   So message read ``got `<b`.>`` in place of ``got `<b>`.``.
    # Domain:
    #   Command of one argument, of prefix argument, and of argument with call in it.
    #   Command that ends message, or that text, interpolation or value follows.
    #     Rest of concatenation is its argument there (review of #1693).
    for value in ["up x", "up -x", "up x.f(1)", "a.up x", "up \"b\""]:
      let source = "assert a, \"Bad; got \" & " & value & "\n"
      check checkMessages("a.nim", source).len == 1  # finding stays for hand
      check fixMessages("a.nim", source).source == source
    for rest in ["up x & \" in all\"", "up x & \" for \" & y", "up x & \" for \" & up y",
                 "up x & &\" for {y}\"", "up x & \" for \" & y & \".\"", "up &x",
                 "up &\"{x}\"", "up &\"{x}: \" & y", "up #[ Text. ]# x",
                 "up static(x) & \" in all\""]:
      let source = "assert a, \"Bad; got \" & " & rest & "\n"
      check checkMessages("a.nim", source).len > 0
      check fixMessages("a.nim", source).source == source
    check fixMessages("a.nim", "assert a, \"Bad; got \" & x & \" of \" & up y\n").source ==
        "assert a, \"Bad; got `\" & x & \"` of \" & up y\n"  # value before command
    check fixMessages("a.nim", "assert a, \"Bad; got \" & x&\" in all\"\n").source ==
        "assert a, \"Bad; got `\" & x&\"` in all\"\n"  # glued on both sides, `&` joins
    check fixMessages("a.nim", "assert a, \"Bad; got \" & x  # Note.\nf()\n").source ==
        "assert a, \"Bad; got `\" & x & \"`.\"  # Note.\nf()\n"  # next line is no argument


  test "IV.4 message ends at its line, before statement that `&` opens":
    let source = "func f(x, y: int): string =\n" &
      "  doAssert x > 0, \"Bad; got `\" & $x & \"`.\"\n" &
      "  &\"y is {y}, from \" & $x\n"
    check source.isSettled  # interpolated result on next line is no tail of message


  test "IV.4 operand at line end stops before bracket and comment, as Nim reads them":
    let bracket = "doAssert x > 0, \"Bad; got \" & $x\n  (echo \"next\")\n"
    check bracket.fixed == "doAssert x > 0, \"Bad; got `\" & $x & \"`.\"\n  (echo \"next\")\n"
    let commented = "doAssert x > 0, \"Bad; got \" &  # Value follows.\n    $x & \".\"\n"
    check commented.fixed == "doAssert x > 0, \"Bad; got `\" &  # Value follows.\n    $x & \"`.\"\n"
    check "let m = prefix&\"Bad; got {x}.\"\n".isSettled  # glued `&` joins plain literal


  test "IV.4 backtick widening line stays with finding":
    let near = "f(&\"" & "x".repeat(80) & "; got {value}.\")\n"  # 100 runes; backticks 102
    check near.fixed == near
    check checkMessages("a.nim", near).len == 1


  test "IV.4 fix held on no line widens it, and keeps width guard on held line":
    let near = "f(&\"" & "x".repeat(80) & "; got {value}.\")\n"  # 100 runes; backticks 102
    check fixMessages("a.nim", near, Held()).source == near.replace("{value}", "`{value}`")
    check fixMessages("a.nim", near, Held(lines: @[1])).source == near  # its line held
