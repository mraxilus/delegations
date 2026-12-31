## Replicate Article I.4, X.1, X.2, X.9 and VIII.5: form of source as static pass reads it.
##   Each rule holds in each kind of file that it reads.
##   Fixers of form are held in `curator/knoller/tests/suites/test_form.nim`.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/[findings, form, kinds]


const WIDTH = "; expect `at most 100`; help: break the line by hand, or put a block of fixed " &
  "shape between `#!fix off` and `#!fix on`"
  ## Hold expected value and help that finding of width gives beside its sentence.


func messages(path, source: string; kind: Kind): seq[string] =
  ## Read finding messages of source under kind.
  checkForm(path, source, kind.rule).mapIt(it.brief)



suite "Article I":
  test "I.4 plain row of comment table reads as koch prints it, in every kind of Nim":
    # Domain is each kind of Nim syntax, and one of other syntax, which reads none.
    #   `test_alignment.nim` of knoller holds each shape of table.
    const
      uneven = "## |----|\n## | ab|\n## | a  |\n"
      symbol = "## |----|\n## | 𝐦|\n"
    for (path, kind) in [
      ("a.nim", Kind.Nim), ("a.nims", Kind.NimScript), ("a.nimble", Kind.Nimble)
    ]:
      check messages(path, uneven, kind) ==
        @["cell of plain row fills its column of table (I.4); got `3`; expect `4`; help: end " &
        "cell in spaces up to bar of its column, or widen column in each row"]
      check messages(path, symbol, kind).len == 0  # Reading holds row with symbol.
    check messages("nim.cfg", uneven, Kind.Configuration).len == 0


  test "I.4 table inside fence passes, as command line of knoller passes by it":
    const
      row = "## |----|\n## | ab|\n"
      fenced = "#!fix off\n" & row & "#!fix on\n"
    check messages("a.nim", fenced, Kind.Nim).len == 0
    check messages("a.nim", fenced & "\n" & row, Kind.Nim).len == 1  # Row past fence counts.



suite "Article X":
  test "X.1 width reads as koch prints it, in runes, and `LICENSE.md` is exempt":
    check messages("a.nim", "é ".repeat(49) & "éé\n", Kind.Nim).len == 0  # 100 runes pass
    check messages("a.nim", "é ".repeat(49) & "ééé\n", Kind.Nim) ==
      @["line exceeds 100 characters (X.1); got `101`" & WIDTH]  # 101 runes fail, breakable
    check messages("a.nim", "é".repeat(101) & "\n", Kind.Nim).len ==
      0  # one 101-rune token has no whitespace to break at
    check messages("LICENSE.md", "x".repeat(400) & "\n", Kind.Markdown).len == 0  # exempt
    check messages("README.md", "x ".repeat(60) & "y\n", Kind.Markdown).len == 1  # path alone


  test "X.1 width passes by each `atlas.lock`, which Atlas writes (D1 of #821)":
    # Lock holds each line of nimble file as JSON string, behind six spaces and with each quote
    #     escaped.
    #   So its line runs nine runes past its source.
    #   Nimble file keeps its own width.
    const line = "      \"" & "x ".repeat(48) & "\",\n"
    check messages("contributor/ronri/alpha/atlas.lock", line, Kind.Json).len == 0
    check messages("atlas.lock", line, Kind.Json).len == 0
    check messages("contributor/ronri/alpha/notatlas.lock", line, Kind.Json).len == 1  # name whole
    check messages("contributor/ronri/alpha/alpha.json", line, Kind.Json).len == 1


  test "X.1 width passes by each log of claims, which keeps one row to line (#1011)":
    # Row of log runs far past width, and `union` joins two logs line by line, so no row breaks.
    #   Check reads text alone, so any breakable row proves exemption.
    const row = "rows { " & "claim: \"word\" ".repeat(50) & "}\n"
    check messages("contributor/bangu/ricysoho/claims.txtpb", row, Kind.ProtobufText).len == 0
    check messages("curator/overseer/claims.txtpb", row, Kind.ProtobufText).len == 0
    check messages("claims.txtpb", row, Kind.ProtobufText).len == 0  # at root too, as `atlas.lock`
    check messages("curator/overseer/claims/log-files.txtpb", row, Kind.ProtobufText).len == 0
    # Name counts whole, so one that only ends as log does is refused.
    check messages("curator/overseer/notclaims.txtpb", row, Kind.ProtobufText).len == 1
    check messages("curator/overseer/notclaims/a.txtpb", row, Kind.ProtobufText).len == 1
    check messages("curator/overseer/scores.txtpb", row, Kind.ProtobufText).len == 1


  test "X.1 line over limit passes only when breaking cannot fix it, in every kind":
    let
      url = "https://fonts.googleapis.com/css2?family=" & "x".repeat(150)
      link = "<link rel=\"stylesheet\" href=\"" & url & "\">"
    check messages("pages/x.html", link & "\n", Kind.Html).len == 0  # URL has no whitespace
    check messages("pages/x.html", "<p>" & "word ".repeat(40) & "</p>\n", Kind.Html) ==
      @["line exceeds 100 characters (X.1); got `207`" & WIDTH]  # prose always breaks
    check messages("pages/x.svg", "<svg>" & "<circle/>".repeat(200) & "</svg>\n", Kind.Svg) ==
      @["line exceeds 100 characters (X.1); got `1811`" & WIDTH]  # minified past TOKEN_MAX


  test "X.1 tabs rejected in every kind":
    check messages("a.nim", "\tx\n", Kind.Nim) ==
      @["line holds tab (X.1); help: write spaces in place of the tab"]  # no tabs
    check messages("nim.cfg", "hints:off\t# x\n", Kind.Configuration) ==
      @["line holds tab (X.1); help: write spaces in place of the tab"]  # cfg too


  test "X.2 static pass reads banners exactly, as fixer writes them, in every kind of Nim":
    # Case held: lenient banner check of `form.nim` stood beside exact one of knoller.
    #   So static pass took two blank lines before first tier, where X.2 asks three (#557).
    #   Domain is each count exact check reads, in each kind of Nim syntax.
    #     It holds kind of other syntax too, which reads none.
    for (path, kind) in [
      ("a.nim", Kind.Nim), ("a.nims", Kind.NimScript), ("a.nimble", Kind.Nimble)
    ]:
      check messages(path, "x = 1\n\n\n#[ Section ]#\n\ny = 2\n", kind) ==
        @["first-tier banner takes three blank lines before it (X.2); got `2`; expect `3`; " &
        "help: put three blank lines before the banner"]
      check messages(path, "x = 1\n\n\n\n#[[ Child ]]#\n\ny = 2\n", kind) ==
        @["second-tier banner takes two blank lines before it (X.2); got `3`; expect `2`; " &
        "help: put two blank lines before the banner"]
      check messages(path, "x = 1\n\n\n\n#[ Section ]#\ny = 2\n", kind) ==
        @["banner takes one blank line after it (X.2); got `0`; expect `1`; help: put one " &
        "blank line after the banner"]
      check messages(path, "x = 1\n\n\n\n#[ Parent ]#\n\n\n#[[ Child ]]#\n\ny = 2\n", kind).len == 0
    check messages("nim.cfg", "x\n\n#[ Section ]#\ny\n", Kind.Configuration).len == 0


  test "X.2 banner spacing reads as koch prints it":
    let good = "x = 1\n\n\n\n#[ Section ]#\n\ny = 2\n"
    check messages("a.nim", good, Kind.Nim).len == 0  # three before, one after
    check messages("a.nim", "x = 1\n\n#[ Section ]#\n\ny = 2\n", Kind.Nim) ==
      @["first-tier banner takes three blank lines before it (X.2); got `1`; expect `3`; " &
        "help: put three blank lines before the banner"]  # one before
    check messages("a.nim", "x = 1\n\n\n\n#[ Section ]#\ny = 2\n", Kind.Nim) ==
      @["banner takes one blank line after it (X.2); got `0`; expect `1`; help: put one " &
        "blank line after the banner"]  # none after
    check messages("a.nim", "x = 1\n\n\n\n#[ Section ]#\n\n\ny = 2\n", Kind.Nim) ==
      @["banner takes one blank line after it (X.2); got `2`; expect `1`; help: put one " &
        "blank line after the banner"]  # two after
    check messages("nim.cfg", "#[ Section ]#\n", Kind.Configuration).len == 0  # Nim only


  test "X.2 banner inside fence passes, as command line of knoller passes by it":
    # Case held: static pass read banner of fenced lines, which no fixer reaches (#1915).
    const
      close = "x = 1\n#[ Section ]#\ny = 2\n"
      fenced = "#!fix off\n" & close & "#!fix on\n"
    check messages("a.nim", close, Kind.Nim).len == 2  # one count before, one after
    check messages("a.nim", fenced, Kind.Nim).len == 0
    check messages("a.nim", fenced & "\n" & close, Kind.Nim).len == 2  # Banner past fence counts.


  test "X.2 banner tiers":
    let nested = "x = 1\n\n\n\n#[ Parent ]#\n\n\n#[[ Child ]]#\n\ny = 2\n"
    check messages("a.nim", nested, Kind.Nim).len == 0  # child follows parent at once
    check messages("a.nim", "x = 1\n\n\n#[[ Child ]]#\n\ny = 2\n", Kind.Nim).len == 0  # two before
    check messages("a.nim", "x = 1\n\n#[[ Child ]]#\n\ny = 2\n", Kind.Nim) ==
      @["second-tier banner takes two blank lines before it (X.2); got `1`; expect `2`; " &
        "help: put two blank lines before the banner"]  # tier read
    check messages("a.nim", "x = 1\n\n\n#[[ Child ]]#\n\n\ny = 2\n", Kind.Nim) ==
      @["banner takes one blank line after it (X.2); got `2`; expect `1`; help: put one " &
        "blank line after the banner"]  # two after, no child
    check messages("a.nim", "x = 1\n\n\n\n#[ Parent ]#\n\n#[[ Child ]]#\n\ny = 2\n", Kind.Nim) ==
      @["second-tier banner takes two blank lines before it (X.2); got `1`; expect `2`; " &
        "help: put two blank lines before the banner"]  # child keeps two
    check messages("a.nim", "x = 1\n\n\n\n#[ A ]#\n\n\n#[ B ]#\n\ny = 2\n", Kind.Nim).len == 0


  test "X.2 side that X.2 gives no count goes unread":
    for unread in [
      "#[ Opening ]#\n\nx = 1\n",  # nothing above
      "x = 1\n\n\n\n#[ Closing ]#\n",  # nothing below
      "x = 1\n\n\n\n#[ A ]#\n#[ B ]#\n\ny = 2\n",  # banner beside banner, no parent and child
      "x = 1\n\n\n#[[ A ]]#\n\n#[ B ]#\n\ny = 2\n",
    ]:
      check messages("a.nim", unread, Kind.Nim).len == 0


  test "X.2 static pass accepts each count fixer writes":
    let exact = "x = 1\n\n\n\n#[ Parent ]#\n\n\n#[[ Child ]]#\n\ny = 2\n\n\n#[[ Sibling ]]#\n\nz\n"
    check messages("a.nim", exact, Kind.Nim).len == 0  # three before first tier, two before second


  test "X.9 waits outside static pass until projects clear it through koch fix":
    check messages("a.nim", "let a = 1 # One.\n", Kind.Nim).len == 0  # pull request after wires it



suite "Article VIII":
  test "VIII.5 whitespace and endings read as koch prints them":
    check messages("a.nim", "x = 1 \n", Kind.Nim) ==
      @["line ends with whitespace (VIII.5); help: remove the whitespace at the end of " &
        "the line"]  # trailing
    check messages("a.nim", "x = 1\r\n", Kind.Nim) ==
      @["line ends with CR (VIII.5); got `CRLF`; expect `LF`; help: end the line with LF " &
        "alone", "line ends with whitespace (VIII.5); help: remove the whitespace at the end of " &
        "the line"]  # CRLF
    check messages("a.nim", "x = 1", Kind.Nim) ==
      @["file lacks final newline (VIII.5); help: end the file with one newline"]
    check messages("a.yml", "x: 1\n\n", Kind.Yaml) == @["file ends with blank line (VIII.5); " &
      "help: remove each blank line at the end of the file"]
    check messages("a.md", "", Kind.Markdown) == @["file is empty (VIII.5); help: give the file " &
      "its text, or remove the file"]  # every kind
    check checkForm("a.nim", "x\ny \n", Kind.Nim.rule)[0].line == 2  # line numbers one-based
