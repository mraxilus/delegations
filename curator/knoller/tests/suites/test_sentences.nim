## Replicate Article VI.2: sentence of comment fits within 100 characters (X.1).
##   Longest code string of sentence counts not, as Architect ruled (`D1 b` of #1272).
##   Rule reports, and fixes nothing.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[chain, reports, sentences]


func sentence(width: int): string =
  ## Write sentence of `width` runes: capital word, lowercase words, then period.
  result = "Word"
  while result.len + 6 <= width: result.add " word"
  result.add "x".repeat(width - 1 - result.len)
  result.add '.'


func found(source: string): seq[(int, int, string)] =
  ## Report each long sentence of source by line, column and width it echoes.
  checkSentences("a.nim", source).mapIt (it.line, it.column, it.message.split('`')[^2])



suite "Article VI":
  test "VI.2 sentence past 100 characters reports at its first line, with its width":
    check found("## " & sentence(101) & "\n") == @[(1, 4, "101")]
    check found("## " & sentence(100) & "\n").len == 0  # 100 fits
    check found("# " & sentence(100).replace("Word", "Wörd") & "\n").len == 0  # runes, not bytes
    check found("# " & sentence(100).replace("Word", "W\u0302ord") & "\n").len == 0  # mark joins
    check found("## - " & sentence(100) & "\n").len == 0  # bullet marker counts not
    check found("## - " & sentence(101) & "\n") == @[(1, 6, "101")]
    check found("## 𝐦 is it. " & sentence(101) & "\n") == @[(1, 13, "101")]  # column in runes
    let (head, tail) = (sentence(70), sentence(50).toLowerAscii)
    check found("proc f() =\n  ## " & head[0 ..< ^1] & "\n  ##     " & tail & "\n") ==
        @[(2, 6, "120")]  # lines join with one space
    check checkSentences("a.nim", "## " & sentence(101) & "\n")[0].help ==
        "split the sentence, so that each part fits in 100 characters"


  test "VI.2 sentence ends at mark inside line, at line ending sentence or list, and before " &
      "bullet or shallower line":
    let (one, two) = (sentence(80), sentence(80))
    check found("## " & one & "\n##     " & two & "\n").len == 0  # line that ends sentence
    check found("## " & one[0..<40] & "\n##     " & one[40 .. ^1] & " " & two & "\n").len ==
        0  # mark inside line
    check found("## " & one[0..<40] & "\n##     " & one[40 .. ^1] & " " & sentence(101) &
      "\n") == @[(2, 49, "101")]  # sentence opening mid-line takes its own column
    check found("## " & one[0 ..< ^1] & ":\n##   " & two & "\n").len == 0  # list opener
    check found("## " & one[0 ..< ^1] & "…\n##   " & two & "\n").len == 0
    check found("## " & one[0 ..< ^1] & "\n##   - " & two & "\n").len == 0  # bullet
    check found("##   " & one[0 ..< ^1] & "\n## " & two & "\n").len == 0  # shallower line
    check found("## " & one[0..<59] & " e.g. " & sentence(40) & "\n").len == 1
      # abbreviation ends none
    check found("## " & sentence(60) & " 12 " & sentence(60).toLowerAscii & "\n").len == 0
      # digit opens sentence
    let (head, tail) = (sentence(60)[0 ..< ^1], sentence(45).toLowerAscii)
    for kept in [" 1.5 ", " (p. 55) ", " et al. 2023 ", " 0 .. 22 "]:
      check found("## " & head & kept & tail & "\n").len == 1
        # number, reference and range end none


  test "VI.2 sentence passes where it fits once its longest code string is removed":
    # Ruling `D1 b` of #1272: one code string may make sentence long, as one token may make line
    #     wide (X.1).
    let
      span = "`" & "c".repeat(38) & "`"  # 40 runes
      short = "`" & "c".repeat(18) & "`"  # 20 runes
      url = "https://example.com/" & "p".repeat(20)  # 40 runes
    check found("## " & span & " " & sentence(89) & "\n").len == 0  # 90 without span
    check found("## " & url & " " & sentence(89) & "\n").len == 0
    check found("## " & short & " and " & short & " " & sentence(85) & "\n") ==
        @[(1, 4, "131")]  # longest alone goes, so 111 stay
    check found("## " & sentence(60)[0 ..< ^1] & " `a. B` " & sentence(40) & "\n").len == 1
      # mark inside backticks ends none


  test "VI.2 line holding no prose joins no sentence":
    let long = sentence(120)
    for kept in [
      "##   | " & long & " |\n",  # table row
      "##   ```\n##   " & long & "\n##   ```\n",  # fence
      "##   a -> b -> " & "c".repeat(110) & "\n",  # diagram
      "#let x = " & long & "\n",  # commented code
    ]:
      check found(kept).len == 0


  test "VI.2 sentence width reads no sentence where comments keep their own language":
    # Ruling `D3 a` of #1235: knoller reads no end of sentence there. Domain: each dialect.
    let source = "## " & sentence(101) & "\nlet a = 1\n"
    for dialect in Dialect:
      let path = "a" & EXTENSIONS[dialect]
      check Rule.WidthSentence notin
          checkSource(path, source, dialect, should_read_sentences = false).mapIt(it.rule)
      check Rule.WidthSentence in checkSource(path, source, dialect).mapIt(it.rule)


  test "VI.2 lone double quote opens no span, so span in backticks after it is code":
    # Case of #1310, on line of `curator/audit` that critic of group c of #1309 found.
    #   Lone `"` of `5"` read rest of sentence as quote, so its span in backticks counted.
    #   Domain: lone quote before span, and lone quote in sentence long without span.
    let span = "`tokens of each call of kind`"  # 30 runes
    check found("  # Cell of 5\" width reads value of each claim, and counts each figure it " &
        "finds before\n  #     " & span & " here.\n").len == 0  # 88 without span
    check found("## 5\" " & span & " " & sentence(89) & "\n").len == 0  # 93 without span
    check found("## 5\" " & sentence(101) & "\n") == @[(1, 4, "104")]  # no span to remove
    # Case of reviewer of #1402: period in span after lone quote ended sentence.
    check found("  # Cell of 5\" reads `a. Bx` and value of each claim, and counts each figure " &
        "it finds before it\n  #     reads more of it here.\n") ==
        @[(1, 5, "114")]  # 106 without span


  test "VI.2 backtick span reads before double quotes, so span between or inside them is code":
    # Case of reviewers of #1402: quote paired past span in backticks, so span counted.
    #   Second review: `#` line whose quotes held call and span read as code, so no sentence.
    #   Domain: span between marks, quote inside span, quote on next line, and call in quotes.
    check found("  # Cell of 5\" width reads `tokens of each call of kind` and value of each " &
        "claim, and 6\" cell\n  #     counts each figure here.\n").len == 0  # 85 without span
    check found("  # Cell of 5\" width reads value of each claim, and counts each figure it " &
        "finds before here\n  #     `tokens of \"each call\" of kind` here.\n").len == 0  # 94
    check found("  # Cell of 5\" width reads `tokens of each call of kind` and value of each " &
        "claim it finds\n  #     before \"x\" here.\n").len == 0  # 72 without span
    check found("  # message reads \"call f(x) at `y`\" and each word of each claim, and counts " &
        "each figure it finds\n  #     before it reads x.nim here.\n") == @[(1, 5, "121")]
