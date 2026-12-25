## Replicate Article VI.2: sentence of comment takes at most two lines, as Architect ruled (#1490).
##   Each line keeps bound of 100 characters, which `line-width` checks (X.1).
##   Line holding code string alone counts not (`D1 b` of #1272).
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


func sentenceWrapped(count: int, marker = "##"): string =
  ## Write one sentence over `count` lines: claim line, then each continuation four spaces deeper.
  for k in 0..<count:
    result.add marker & (if k == 0: " Word" else: "     word") & " word".repeat(5)
    result.add (if k == count - 1: ".\n" else: "\n")


func found(source: string): seq[(int, int, string)] =
  ## Report each long sentence of source by line, column and count of lines it echoes.
  checkSentences("a.nim", source).mapIt (it.line, it.column, it.message.split('`')[^2])



suite "Article VI.2":
  test "VI.2 sentence past two lines reports at its first line, with its count of lines":
    check found(sentenceWrapped(3)) == @[(1, 4, "3")]
    check found(sentenceWrapped(4)) == @[(1, 4, "4")]
    check found(sentenceWrapped(2)).len == 0  # two lines fit
    check found(sentenceWrapped(1)).len == 0
    check found("## " & sentence(101) & "\n").len == 0  # wide line is for `line-width`
    check found("## " & sentence(70)[0 ..< ^1] & "\n##     " & sentence(70).toLowerAscii &
        "\n").len == 0  # 140 characters on two lines
    check found(sentenceWrapped(3).replace("## Word", "## - Word")) == @[(1, 6, "3")]
      # bullet marker counts not
    check found(sentenceWrapped(3).replace("## Word", "## 𝐦 is it. Word")) ==
        @[(1, 13, "3")]  # column in runes
    check found("proc f() =\n" & sentenceWrapped(3).indent(2)) == @[(2, 6, "3")]
    check checkSentences("a.nim", sentenceWrapped(3))[0].help ==
        "split the sentence, so that each part takes at most 2 lines"


  test "VI.2 sentence ends at mark inside line, at line ending sentence or list, and before " &
      "bullet or shallower line":
    const
      first = "## Word word word word\n"
      last = "##     word word word.\n"
    check found(first & "##     word word word\n" & last) == @[(1, 4, "3")]  # one sentence
    check found(first & "##     word word word.\n## Word word word.\n").len == 0
      # line that ends sentence
    check found(first & "##     word word. Word word\n" & last).len == 0
      # mark inside line: 2 lines each, line 2 in both
    check found(first & "##     word word\n##     word. Word word.\n") == @[(1, 4, "3")]
      # line of its end counts, though next sentence shares it (`D2 a` of #1490)
    check found(first & "##     word. Word word\n##     word word\n" & last) == @[(2, 14, "3")]
      # sentence opening on second line takes it
    check found(first & "##     word word. 12 word\n" & last).len == 0  # digit opens sentence
    check found(first.replace("word\n", "word:\n") & "##     word word word\n" & last).len == 0
      # list opener
    check found(first.replace("word\n", "word…\n") & "##     word word word\n" & last).len == 0
    check found(first & "##   - word word word\n" & last).len == 0  # bullet
    check found("##   Word word word\n##       word word\n## word word word.\n").len == 0
      # shallower line
    for kept in [" e.g. Word ", " 1.5 ", " (p. 55) ", " et al. 2023 ", " 0 .. 22 "]:
      check found(first & "##     word" & kept & "word\n" & last) == @[(1, 4, "3")]
        # abbreviation, number, reference and range end none


  test "VI.2 line holding code string alone counts as no line of sentence":
    # Ruling `D1 b` of #1272: code string alone stands aside, as wide token does for line (X.1).
    #   Domain: span and URL alone, with brackets, quotes and marks, beside word, first and last.
    #     Each mark that may stand beside code string, and each form of scheme (RFC 3986, 3.1).
    #     Span in double backticks holding backtick, and run that closes it early.
    const
      first = "## Word word word word\n"
      last = "##     word word word.\n"
      span = "`" & "c".repeat(78) & "`"
      url = "https://example.com/" & "p".repeat(60)
    check found(first & "##     " & span & "\n" & last).len == 0
    check found(first & "##     " & url & ",\n" & last).len == 0  # mark after it
    check found(first & "##     (" & span & "),\n" & last).len == 0  # bracket around it
    check found(first & "##     see " & span & "\n" & last) == @[(1, 4, "3")]  # word beside it
    check found(first & "##     see " & url & "\n" & last) == @[(1, 4, "3")]
    check found(first & "##     " & url & " here\n" & last) == @[(1, 4, "3")]  # word after URL
    check found(first & "##     " & span & " and " & span & "\n" & last) == @[(1, 4, "3")]
      # two spans
    check found(first & "##     word word\n##     " & span & "\n" & last) == @[(1, 4, "3")]
      # three lines of prose
    check found(first & "##     " & span[0..^2] & "\n" & last) == @[(1, 4, "3")]
      # unclosed span
    check found(first & "##     ``" & "c".repeat(78) & "``\n" & last).len == 0  # run of backticks
    check found(first & "##     \"" & span & "\",\n" & last).len == 0  # quotes around it
    check found(first & "##     see:" & url & "\n" & last) == @[(1, 4, "3")]
      # word glued before URL
    check found("## - " & span & "\n##     word word\n" & last).len == 0
      # first line, after bullet marker
    check found(first & "##     word word\n##     " & span & ".\n").len == 0  # last line
    for code in [span, url]:
      for mark in "!\"),.:;?]":  # each closing mark
        check found(first & "##     " & code & mark & "\n" & last).len == 0
      for mark in "\"([":  # each opening mark
        check found(first & "##     " & mark & code & "\n" & last).len == 0
    check found(first & "##     [" & span & "],\n" & last).len == 0  # square bracket around it
    for scheme in ["s3", "git+ssh", "view-source", "a.b"]:  # scheme of RFC 3986
      check found(first & "##     " & url.replace("https", scheme) & "\n" & last).len == 0
    check found(first & "##     " & url.replace("https", "3s") & "\n" & last) == @[(1, 4, "3")]
      # scheme opens with letter
    check found(first & "##     ``c`" & "c".repeat(76) & "``\n" & last).len == 0
      # backtick inside span of double backticks
    check found(first & "##     ``c``" & "c".repeat(74) & "``\n" & last) == @[(1, 4, "3")]
      # run of two closes span early, so two spans


  test "VI.2 line holding no prose joins no sentence":
    const
      first = "## Word word word word\n"
      last = "##     word word\n##     word word word.\n"
    for kept in [
      "##   | cell | cell |\n",  # table row
      "##   ```\n##   word word word\n##   ```\n",  # fence
      "##   a -> b -> c\n",  # diagram
    ]:
      check found(first & kept & last).len == 0
    check found("# Word word word word\n#let x = f(y)\n" & last.replace("##", "#")).len == 0
      # commented code
    check found(first & "##     word word word\n" & last) == @[(1, 4, "4")]  # all prose


  test "VI.2 sentence lines reads no sentence where comments keep their own language":
    # Ruling `D3 a` of #1235: knoller reads no end of sentence there. Domain: each dialect.
    let source = sentenceWrapped(3) & "let a = 1\n"
    for dialect in Dialect:
      let path = "a" & EXTENSIONS[dialect]
      check Rule.LinesSentence notin
          checkSource(path, source, dialect, should_read_sentences = false).mapIt(it.rule)
      check Rule.LinesSentence in checkSource(path, source, dialect).mapIt(it.rule)


  test "VI.2 lone double quote opens no span, so period in span after it ends no sentence":
    # Case of #1310 and of reviewer of #1402: lone `"` of `5"` read rest of sentence as quote.
    #   Period in span after it then ended sentence, which split three lines into two and two.
    #   Domain: lone quote before span, before and after span, and span inside quotes.
    check found("  # Cell of 5\" width reads\n  #     `a. Bx` and value of each claim\n" &
        "  #     here.\n") == @[(1, 5, "3")]
    check found("  # Cell of 5\" width reads x\n  #     and `a. Bx` and 6\" cell\n" &
        "  #     here.\n") == @[(1, 5, "3")]
    check found("  # Cell of 5\" width reads x\n  #     and `tokens of \"a. Bx\" of kind`\n" &
        "  #     here.\n") == @[(1, 5, "3")]


  test "VI.2 backtick span reads before double quotes, so `#` line of call in quotes is prose":
    # Case of second review of #1402: `#` line whose quotes held call and span read as code.
    check found("  # message reads \"call f(x) at `y`\" and each word\n  #     of each claim\n" &
        "  #     here.\n") == @[(1, 5, "3")]
