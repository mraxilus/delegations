## Replicate views of `views.nim` header: code alone and code with comments, every length kept.

{.experimental: "strictFuncs".}

import std/[random, sequtils, strutils, unittest]
import ../../src/knoller/[tokens, views]


const  #  Hold parts that sources of law are built from, and bound those sources.
  PARTS = [
    "#", "[", "]", "#[", "]#", "##[", "]##", "\"", "\"\"\"", "'", "\\", "`", "a", "0", " ", "\n",
  ]
    ## List each part that opens, holds, escapes or closes comment, string or char literal.
  PARTS_EACH = 4  ## Count parts of longest source built from every order of parts.
  PARTS_MOST = 12  ## Count parts of longest source drawn at random.
  SAMPLES_VIEW = 50_000  ## Count sources drawn at random.


func viewed(source: string, kinds: set[KindToken]): string =
  ## Clear each token of kinds, keeping newlines, as reference that views are held to.
  result = source
  for t in source.tokens:
    if t.kind notin kinds: continue
    for k in t.first..<t.after:
      if result[k] != '\n': result[k] = ' '


func isAgreeing(source: string): bool =
  ## Decide whether both views of source are those its tokens give.
  const literals = {KindToken.Text, KindToken.Character}
  source.codeOnly == source.viewed(literals + {KindToken.Comment}) and
      source.codeAndComments == source.viewed(literals)



suite "Internal: Views":
  test "views clear what tokens read as comment, string and char literal":
    # Domain: every source of up to `PARTS_EACH` parts.
    #   Law holds that walk of view and walk of tokens agree on which form opens where.
    #     Both ask same routine where form ends, so `test_tokens.nim` holds that end.
    var sources = @[""]
    for _ in 1..PARTS_EACH:
      var longer: seq[string]
      for source in sources:
        for part in PARTS: longer.add source & part
      check longer.filterIt(not it.isAgreeing).len == 0
      sources = longer

    # Domain: longer sources, drawn at random with fixed seed, so run is same each time.
    var random = initRand(1)
    let drawn = newSeqWith(
      SAMPLES_VIEW,
      newSeqWith(random.rand(PARTS_EACH + 1 .. PARTS_MOST), random.sample(PARTS)).join,
    )
    check drawn.filterIt(not it.isAgreeing).len == 0


  test "doc block of several lines is comment whole, and closes on `]##` alone":
    const source = "##[\nHold text of module.\n#[ inner ]#\n]##\nlet a = 1\n"
    check source.codeOnly.strip == "let a = 1"  # no line of doc reads as code
    check source.codeAndComments == source  # doc stays whole beside code


  test "glyph opens no name, so suffix of number after it opens no character":
    let source = "let a = ■0'u8 + ■1'u8\n"
    check source.codeOnly == source


  test "long string closes on last quote of run":
    check "f(\"\"\"a\"\"\"\", b)".codeOnly.splitWhitespace == @["f(", ",", "b)"]


  test "comments and strings are blanked, newlines kept":
    let code = ("let a = \"# not comment\" # comment\nlet b = r\"raw \"\" quote\" #[ block\n" &
      "]# c").codeOnly
    check code.splitLines.len == 3
    check "comment" notin code and "quote" notin code and "block" notin code
    check "let a =" in code and "let b =" in code and code.splitLines[2].strip == "c"


  test "code-and-comments view blanks strings alone, keeping every length":
    let
      source = "let a = \"# not comment\" # comment\nlet b = '#' #[ block\n]# c"
      kept = source.codeAndComments
    check kept.len == source.len and kept.splitLines.len == 3
    check "not" notin kept and "'#'" notin kept  # string and char blanked
    check "# comment" in kept and "#[ block" in kept and kept.splitLines[2] == "]# c"
    check kept.find('#') == source.find("# comment")  # first `#` left opens comment


  test "identifier opens at index after spaces, and compares as Nim compares it":
    check "  name_1 = 0".identifierAt(0) == "name_1"  # spaces skipped
    check "x = 𝐦".identifierAt(3) == "𝐦"  # Unicode letter is name character
    check "(a)".identifierAt(0).len == 0  # none opens there
    check "is_Wide".identity == "iswide" and "isWide".identity == "iswide"  # case and `_` fold
    check "Wide".identity != "wide".identity  # first character exact
    check "ctxFoo".identity == "ctx_foo".identity and "ctx".identity == "cTX".identity
    check "Ctx".identity != "ctx".identity  # rename planner of `curator/overseer` compares so
    check "    x".indentWidth == 4 and "x".indentWidth == 0


  test "each name among pragmas reads once":
    check "func f() {.compileTime, noinit.} =".wordsPragma == @["compileTime", "noinit"]
    check "{.push importc, header: H.}".wordsPragma == @["push", "importc", "header", "H"]
    check "{.  used, 𝐦_b.}".wordsPragma == @["used", "𝐦_b"]  # spaces and Unicode name characters
    check "proc inline() {.used.}".wordsPragma == @["used"]  # name outside pragma unread
