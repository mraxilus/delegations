## Replicate Article VI.5, VI.1, VI.2, VI.10 and X.1.
##   VI.5: comments are telegraphic, i.e. hold no articles.
##   VI.1: doc of Nim opens with verb, and its summary line ends in period.
##   VI.2: sentence of Nim comment takes at most two lines.
##   VI.10: claim of Nim comment opens with capital and closes with period, and names stand in
##       backticks.
##   X.1: fence fix cannot read is reported in place of each.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../../knoller/src/knoller
import ../../src/[findings, kinds, prose]
import ./fixtures



suite "Article VI":
  test "VI.5 lines reported with articles named, as koch prints them in every kind":
    let found =
      checkProse("x.nim", "# Fine.\n# Skip the trap.\nlet a = 1  # an alias\n", Syntax.Nim)
    check found.mapIt(it.line) == @[2, 3]  # one finding per offending line
    check found.mapIt(it.brief) == @[
      "comment holds article (VI.5); got `the`; help: drop each article from the " &
        "comment",
      "comment holds article (VI.5); got `an`; help: drop each article from the " &
        "comment",
    ]  # IV.4 echo value, article where sentence ends
    check checkProse("nim.cfg", "hints:off  # the trap\n", Syntax.Hash).mapIt(it.brief) ==
      @["comment holds article (VI.5); got `the`; help: drop each article from the " &
        "comment"]  # other syntax, same words
    let script = checkProse("a.ts", "// A row.\nlet a = 1\n", Syntax.TypeScript)
    check script.mapIt((it.line, it.brief)) ==
      @[(1, "comment holds article (VI.5); got `a`; help: drop each article from the " &
        "comment")]  # TypeScript, same words
    check checkProse("README.md", "The row.\n", Syntax.None).len == 0  # prose keeps articles


  test "VI.5 file of project keeping its own prose keeps its words, in every kind":
    # Case: `a` of lojban joins two names as `or`, so comment of `lojban_parser` reads as one
    #   holding article. Domain: Nim, cfg and TypeScript, in listed project and in project of
    #   same domain list leaves out.
    for (file, source, syntax) in [
      ("src/a.nim", "# la .alis. a la .bob. cu klama\n", Syntax.Nim),
      ("nim.cfg", "hints:off  # la .alis. a la .bob. cu klama\n", Syntax.Hash),
      ("src/a.ts", "// la .alis. a la .bob. cu klama\n", Syntax.TypeScript),
    ]:
      check checkProse(DIRECTORY_PARSER & "/" & file, source, syntax).len == 0  # own language
      check checkProse(DIRECTORY_TAGGER & "/" & file, source, syntax).mapIt(it.brief) ==
        @["comment holds article (VI.5); got `a`; help: drop each article from the " &
        "comment"]  # left out


  test "VI.1 doc of Nim opens with verb, outside project keeping its own prose":
    # Case of #1165: 29 of 42 one-line docs of values opened with noun.
    #   Doc of `ricysoho` opens with `ro` of lojban (`D1 a`).
    #   Domain:
    #     Nim in project of English.
    #     Nim in listed project and in project of same domain list leaves out.
    #     Kind holding no doc.
    const source = "const A = 1  ## Width of row.\nconst B = 2  ## Bound row.\n"
    check checkProse("x.nim", source, Syntax.Nim).mapIt((it.line, it.brief)) == @[(
      1,
      "doc opens with verb stating purpose of its declaration (VI.1); got `Width`; help: open " &
        "the doc with a verb that completes `This declaration exists to …`, or with `TODO:` " &
        "while it waits for text",
    )]  # IV.4 echo value
    check checkProse(DIRECTORY_PARSER & "/src/a.nim", "## ro lo nu cmene\n", Syntax.Nim).len == 0
    check checkProse(DIRECTORY_TAGGER & "/src/a.nim", "## ro lo nu cmene\n", Syntax.Nim).mapIt(
      it.brief.split(" (")[0]
    ) == @[
      "doc opens with verb stating purpose of its declaration",
      "claim of comment opens with capital",
      "claim of comment closes with period",
    ]  # left out, beside form of its claim (VI.10)
    check checkProse("a.ts", "/** Width of row. */\nlet a = 1\n", Syntax.TypeScript).len == 0


  test "VI.10 claim of Nim comment closes with period, and VI.1 summary of doc ends its line":
    # Case of `D1 a` on #443: docs missed their periods, as summary running on at its own depth.
    #   Cause: static pass read neither rule.
    #   Domain:
    #     Claim and summary in project of English.
    #     Fenced line.
    #     Outline of doc, which waits with step 4 of #443.
    #     Kind other than Nim.
    const source =
      "## Read rows of table, and\n## count them.\nconst A = 1  ## Hold width.\n\n" &
      "# Skip header row\nlet b = 2\n" &
      "#!fix off\n# Skip footer row\n#!fix on\n" &
      "## Count rows.\n##     Each row once.\nproc f() = discard\n"
    check checkProse("x.nim", source, Syntax.Nim).mapIt((it.line, it.brief)) == @[
      (5, "claim of comment closes with period (VI.10); got `row`; help: close the claim with a " &
        "period"),
      (1, "summary line of doc ends its sentence, or wraps four spaces deeper (VI.1); got `Read " &
        "rows of table, and`; help: end the sentence of the summary line, or wrap it four " &
        "spaces deeper"),
    ]  # IV.4 echo value; fenced line and outline take none
    check checkProse("nim.cfg", "# Skip header row\nhints:off\n", Syntax.Hash).len == 0


  test "VI.10 file whose fence fix cannot read reports its fence alone, in every project":
    # Case: claim and summary read off fenced lines, so fence fix cannot read leaves no lines to
    #     read.
    #   `koch fix` and knoller report fence there.
    #   Domain: fence crossing bracket, beside claim with no period.
    #     It stands in project of English and in project keeping its own prose.
    const source = "# Skip header row\nlet a = (1,\n#!fix off\n  2)\n#!fix on\n"
    for path in ["x.nim", DIRECTORY_PARSER & "/src/a.nim"]:
      check checkProse(path, source, Syntax.Nim).mapIt((it.line, it.brief.split(";")[0])) ==
        @[(2, "fence closes outside bracket, string or comment it opens in, so fix leaves file " &
          "as written (X.1)")]  # fault alone, at line of bracket


  test "VI.10 file of project keeping its own prose takes backticks of comment alone":
    # Case: lojban closes no sentence with stop, so comment of `lojban_parser` keeps no period.
    #   Yet path in it takes backticks as every comment does.
    #   Domain: claim with no period, summary running on and bare path.
    #     Each stands in listed project and in project list leaves out.
    const
      source = "## la .alis. cu klama\n## la .bob.\nlet a = 1  # cmene fi draw.nim\n"
      backticks =
        "path in comment stands in backticks (VI.10); got `draw.nim`; expect `draw.nim`; help: " &
          "put the path in backticks"
    check checkProse(DIRECTORY_PARSER & "/src/a.nim", source, Syntax.Nim).mapIt(
      (it.line, it.brief)
    ) == @[(3, backticks)]  # own language
    check checkProse(DIRECTORY_TAGGER & "/src/a.nim", source, Syntax.Nim).mapIt(it.line) ==
      @[1, 1, 3, 1]  # left out: verb, capital, backticks, summary


  test "VI.2 long sentence of Nim comment is reported, outside project keeping its own prose":
    # Case of #1272: comment held long sentence, which static pass read not.
    #   Sentence takes three lines, one past bound of two (#1490).
    #   Domain:
    #     Long sentence, and short one, in project of English.
    #     Sentence of two lines past 100 characters, which bound of lines passes.
    #     Same long sentence on fenced lines, and in project keeping its own prose.
    #     Kind other than Nim.
    const
      fits = "# Read rows.\n"
      wrapped = "# Read" & " rows".repeat(12) & "\n#     and" & " rows".repeat(12) & ".\n"
      long = "# Read" & " rows".repeat(8) & "\n#     and" & " rows".repeat(8) & "\n#     and" &
        " rows".repeat(8) & ".\n"
    let found = checkProse("x.nim", long, Syntax.Nim)
    check found.mapIt(it.line) == @[1]
    check found.allIt("(VI.2)" in it.brief)  # IV.4 echo value
    check checkProse("x.nim", fits, Syntax.Nim).len == 0
    check checkProse("x.nim", wrapped, Syntax.Nim).len == 0  # two lines
    check checkProse("x.nim", "#!fix off\n" & long & "#!fix on\n", Syntax.Nim).len == 0  # fenced
    check checkProse(DIRECTORY_PARSER & "/src/a.nim", long, Syntax.Nim).len == 0  # own language
    check checkProse("nim.cfg", long, Syntax.Hash).len == 0  # Nim alone



suite "Article VI fixes":
  test "VI.5 lowercase article goes from Nim comment, with space after it":
    let
      source = "## Read the file, then a row.\nlet x = 1  # Hold an index (the end).\n" &
        "#[ Skip the\n   header. ]#\n"
      fix = fixArticles("a.nim", source)
    check fix.source == "## Read file, then row.\nlet x = 1  # Hold index (end).\n" &
      "#[ Skip the\n   header. ]#\n"  # article at line end stays
    check fix.fixed.mapIt(it.line) == @[1, 2]  # one report per line
    check fix.fixed[0].rule == Rule.ArticleInComment
    check checkProse("a.nim", fix.source, Syntax.Nim).mapIt(it.line) == @[3]  # left one alone
    check fixArticles("a.nim", fix.source).fixed.len == 0  # second fix writes nothing
