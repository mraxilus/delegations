## Replicate Article X.1, X.2, X.9 and VIII.5 checks of knoller's form, and its fixers.
##   Suite holds form of text of any kind, and gaps, banners and fixes of Nim source.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[form, reports]


const  #  Spell short text of findings, and characters whose width misleads.
  WIDTH = "; expect `at most 100`; help: break the line by hand, or put a block of fixed " &
    "shape between `#!fix off` and `#!fix on`"
    ## Spell value and help that each finding of line width gives after its actual.
  TAB = "line holds tab; help: write spaces in place of the tab"  ## Spell short text of tab.
  WHITESPACE = "line ends with whitespace; help: remove the whitespace at the end of the line"
    ## Spell short text of trailing whitespace.
  MARKED = "\u{1D426}\u0302"  ## Spell bold `m` with circumflex, i.e. 𝐦̂: one character, two runes.
  SELECTED = "\u2611\uFE0F"  ## Spell ballot box with check as emoji, i.e. ☑️: one character.
  WORKER = "\u{1F469}\u200D\u{1F4BB}"  ## Spell woman at computer: three runes, one character.


func fixed(source: string): Fix =
  ## Fix form of Nim source, as `koch fix` does, each line held.
  result.source = source
  for step in STEPS_FORM: result = result.chain(step.run("a.nim", result.source, EVERY))


func messageGap(spaces: int): string =
  ## Render X.9 finding message for gap of given spaces.
  "trailing comment takes two spaces before its marker; got `" & $spaces & "`; expect `2`; " &
    "help: put two spaces before the `#` of the comment"


func messagesGap(source: string): seq[string] =
  ## Read X.9 finding messages of Nim source.
  checkComments("a.nim", source).mapIt(it.brief)


func findings(source: string): seq[(Rule, string)] =
  ## Read rule and message of each form finding of text.
  checkForm("a.txt", source).mapIt (it.rule, it.brief)



suite "Article X":
  test "X.1 width counts visible characters, not runes or bytes":
    check findings("é ".repeat(49) & "éé\n").len == 0  # 100 characters pass
    check findings("é ".repeat(49) & "ééé\n") ==
      @[(Rule.LineWidth, "line exceeds 100 characters; got `101`" & WIDTH)]  # 101 characters
    check findings("é".repeat(101) & "\n").len == 0  # one 101-character token: no break fixes it
    check findings((MARKED & " ").repeat(49) & MARKED.repeat(2) & "\n").len == 0  # #1474
    let wide = checkForm("a.txt", (MARKED & " ").repeat(49) & MARKED.repeat(3) & "\n")
    check wide.mapIt(it.brief) ==
        @["line exceeds 100 characters; got `101`" & WIDTH]  # mark joins its character
    check (wide[0].column, wide[0].span) == (152, 2)  # column, in runes, of character 101
    for joined in [SELECTED, WORKER]:
      check findings((joined & " ").repeat(49) & joined.repeat(2) & "\n").len == 0  # 100
      check findings((joined & " ").repeat(49) & joined.repeat(3) & "\n").mapIt(it[1]) ==
          @["line exceeds 100 characters; got `101`" & WIDTH]  # 101


  test "X.1 character is rune with its marks, joined runes, or pair of regional indicators":
    check "e\u0302".width == 1  # combining mark
    check "\u2611\uFE0F".width == 1  # variation selector
    check "\u{1F44D}\u{1F3FD}".width == 1  # skin tone
    check "\u{1F469}\u200D\u{1F4BB}".width == 1  # joiner and rune after it
    check "\u{1F1E9}\u{1F1EA}\u{1F1EB}\u{1F1F7}".width == 2  # two flags
    check "\u{1F3F4}\u{E0067}\u{E0062}\u{E007F}".width == 1  # tags
    check "\u0302a".width == 1  # mark opening text opens no character
    check "ab".width + "\u0302c".width == "ab\u0302c".width  # width of text is sum of its pieces
    check "\u4E2D\u6587".width == 2  # wide character counts one (#1474)


  test "X.1 line over limit passes only when breaking cannot fix it":
    let
      url = "https://fonts.googleapis.com/css2?family=" & "x".repeat(150)
      link = "<link rel=\"stylesheet\" href=\"" & url & "\">"
    check link.len > LINE_MAX and link.isUnbreakable  # one token, rest fits without it
    check findings(link & "\n").len == 0  # URL has no whitespace
    check findings("<p>" & "word ".repeat(40) & "</p>\n") ==
      @[(Rule.LineWidth, "line exceeds 100 characters; got `207`" & WIDTH)]  # prose breaks
    check findings("<svg>" & "<circle/>".repeat(200) & "</svg>\n").len == 1  # past `TOKEN_MAX`
    check not ("x".repeat(TOKEN_MAX + 1)).isUnbreakable  # machine output, not URL
    check ("x".repeat(TOKEN_MAX)).isUnbreakable  # longest token exemption covers
    check not ("x".repeat(60) & " " & "y".repeat(45)).isUnbreakable  # both fit once split
    check not ("  " & "x".repeat(90) & " " & "y".repeat(20)).isUnbreakable  # reflow fixes it


  test "X.1 tab is finding in any text, string and comment among it":
    check findings("\tx\n") == @[(Rule.Tab, TAB)]  # indent
    check findings("hints:off\t# x\n") == @[(Rule.Tab, TAB)]  # text of any kind
    check findings("let s = \"a\tb\"\n") == @[(Rule.Tab, TAB)]  # fixer's own case
    check checkForm("a.txt", "x\n\ty\n")[0].line == 2  # line numbers one-based


  test "X.9 trailing comment takes exactly two spaces before its marker":
    check messagesGap("let a = 1  # Two.\n").len == 0  # two pass
    check messagesGap("let a = 1 # One.\n") == @[messageGap(1)]  # one fails
    check messagesGap("let a = 1# None.\n") == @[messageGap(0)]  # glued fails
    check messagesGap("  a: int     ## Field.\n") == @[messageGap(5)]  # aligned column fails
    check messagesGap("let a = \"x\" # One.\n") == @[messageGap(1)]  # after string
    check checkComments("a.nim", "a = 1\nb = 2 # c\n")[0].line == 2  # line named
    check GAP_COMMENT == 2  # X.9 count, stated once


  test "X.9 reads code alone: string, whole comment and block hold no trailing comment":
    check messagesGap("let a = \"x # y\"\n").len == 0  # `#` inside string
    check messagesGap("let a = '#'\n").len == 0  # `#` as char
    check messagesGap("# Whole line.\n  ## Doc line.\n").len == 0  # no code
    check messagesGap("#[ a\nb # c\n]#\n").len == 0  # inside block comment
    check messagesGap("let a = \"\"\"\nb # c\n\"\"\"\n").len == 0  # long string
    check messagesGap("{.used.}  # Used in b.nim.\n").len == 0  # pragma


  test "X.2 exact: three blank lines before first tier, two before second, one after either":
    let exact = "x = 1\n\n\n\n#[ Parent ]#\n\n\n#[[ Child ]]#\n\ny = 2\n\n\n#[[ Sibling ]]#\n\nz\n"
    check checkBanners("a.nim", exact).len == 0
    check checkBanners("a.nim", "x = 1\n\n\n#[ Section ]#\n\ny = 2\n").mapIt(it.brief) ==
      @["first-tier banner takes three blank lines before it; got `2`; expect `3`; help: put " &
        "three blank lines before the banner"]
    check checkBanners("a.nim", "x = 1\n\n\n\n#[[ Child ]]#\n\ny = 2\n")[0].brief ==
      "second-tier banner takes two blank lines before it; got `3`; expect `2`; help: put two " &
      "blank lines before the banner"  # exactly two
    check checkBanners("a.nim", "x = 1\n\n\n\n#[ Section ]#\ny = 2\n")[0].brief ==
      "banner takes one blank line after it; got `0`; expect `1`; help: put one blank line " &
      "after the banner"
    check checkBanners("a.nim", "#[ Opening ]#\n\nx\n").len == 0  # nothing above: no count
    check checkBanners("a.nim", "x\n\n\n\n#[ A ]#\n\n\n\n#[ B ]#\n\ny\n").len == 0  # no count



suite "Article VIII":
  test "VIII.5 whitespace, line ending and file ending":
    check findings("x = 1 \n") == @[(Rule.WhitespaceTrailing, WHITESPACE)]
    check findings("x = 1\r\n") == @[
      (Rule.LineEnding, "line ends with CR; got `CRLF`; expect `LF`; help: end the line with LF " &
        "alone"),
      (Rule.WhitespaceTrailing, WHITESPACE),
    ]  # CRLF: CR read, and CR is whitespace
    check findings("x = 1\ty\t\n") ==
      @[(Rule.Tab, TAB), (Rule.WhitespaceTrailing, WHITESPACE)]
    check findings("x = 1") ==
      @[(Rule.FileEnding, "file lacks final newline; help: end the file with one newline")]
    check findings("x = 1\n\n") == @[(Rule.FileEnding, "file ends with blank line; help: " &
      "remove each blank line at the end of the file")]
    check findings("") == @[(Rule.FileEnding, "file is empty; help: give the file its text, or " &
      "remove the file")]  # no fix reaches it
    check checkForm("a.txt", "x\ny \n")[0].line == 2  # line numbers one-based
    check checkForm("a.txt", "x")[0].line == 0  # whole file
    check findings("x\n").len == 0 and findings("## Do.\n\nlet a = 1  # Two.\n").len == 0



suite "Fixes":
  test "trailing whitespace is cut, CR of CRLF ending among it, and nothing else":
    let fix = fixed("a = 1 \nb = 2\r\nc = 3\t\n  # Keep  this.\nd = \" \"\n")
    check fix.source == "a = 1\nb = 2\nc = 3\n  # Keep  this.\nd = \" \"\n"  # those three alone
    check fix.fixed.mapIt(it.line) == @[1, 2, 3]  # one report per line
    check fix.fixed[0].rule == Rule.WhitespaceTrailing  # rule named
    check checkForm("a.nim", fix.source).len == 0  # check reports none
    check fixed(fix.source).source == fix.source and fixed(fix.source).fixed.len == 0  # idempotent


  test "whitespace ending line of long string stays for hand, since string would change value":
    # Case held: `lib/system/jssys.nim` of Nim 2.4.4, whose long string holds such line.
    let source = "let s = \"\"\"a \nb  \nc\"\"\" \nlet t = 1\r\n"
    check fixed(source).source == "let s = \"\"\"a \nb  \nc\"\"\"\nlet t = 1\n"
    check fixed(source).fixed.mapIt(it.line) == @[3, 4]  # line closing string, and line of code
    check checkForm("a.nim", fixed(source).source).mapIt(it.line) == @[1, 2]  # both reported


  test "ending becomes exactly one newline; empty file has no one fix":
    for dirty in ["a = 1\nb = 2", "a = 1\nb = 2\n\n\n"]:  # lacking, then blank lines
      let fix = fixed(dirty)
      check fix.source == "a = 1\nb = 2\n"  # body kept
      check fix.fixed.mapIt(it.line) == @[0]  # whole file
      check checkForm("a.nim", fix.source).len == 0  # check reports none
      check fixed(fix.source).fixed.len == 0  # idempotent
    check fixed("").source == "" and fixed("").fixed.len == 0  # empty stays, finding and all
    check checkForm("a.nim", "").mapIt(it.rule) == @[Rule.FileEnding]


  test "X.9 gap becomes two spaces, and code, string and comment text stay":
    let
      dirty = "let a = \"# x\" # One.\nlet b = 2     ## Aligned.\nlet c = 3  # Two.\n" &
        "# Whole  line.\nlet d = 4#Glued.\n"
      fix = fixed(dirty)
    check fix.source == "let a = \"# x\"  # One.\nlet b = 2  ## Aligned.\nlet c = 3  # Two.\n" &
      "# Whole  line.\nlet d = 4  #Glued.\n"  # gaps alone move
    check fix.fixed.mapIt(it.line) == @[1, 2, 5]  # one report per line
    check checkComments("a.nim", fix.source).len == 0  # check reports none
    check checkForm("a.nim", fix.source).len == 0  # nor does rest of form
    check fixed(fix.source).source == fix.source  # idempotent


  test "X.2 run beside banner takes count exact check reads, and nothing else moves":
    let
      dirty = "x = 1\n#[ Parent ]#\n#[[ Child ]]#\n\n\n\ny = 2\n\n\n\n\n#[[ Sibling ]]#\nz\n"
      fix = fixed(dirty)
    check fix.source ==
      "x = 1\n\n\n\n#[ Parent ]#\n\n\n#[[ Child ]]#\n\ny = 2\n\n\n#[[ Sibling ]]#\n\nz\n"
    check fix.fixed.mapIt(it.line) == @[2, 3, 3, 12, 12]  # banner each run stands beside
    check checkBanners("a.nim", fix.source).len == 0
    check fixed(fix.source).source == fix.source  # idempotent
    for unread in [
      "#[ Opening ]#\n\nx = 1\n",  # nothing above
      "x = 1\n\n\n\n#[ Closing ]#\n",  # nothing below
      "x = 1\n\n\n\n#[ A ]#\n#[ B ]#\n\ny = 2\n",  # banner beside banner, no parent and child
      "x = 1\n\n\n#[[ A ]]#\n\n#[ B ]#\n\ny = 2\n",
    ]:
      check fixed(unread).source == unread and checkBanners("a.nim", unread).len == 0  # no count


  test "X.2 banner spelled inside string or comment is text of it, and no banner":
    # Case as found (K32 of #1549): fixer set blank lines round `#[ Section ]#` of long string.
    #   So program compiled, and printed 6 lines in place of 2.
    # Domain: long string and raw long string; banner of each tier on its first, inner and last
    #     line; blank run inside it; block comment, whose inner line is no banner either.
    for (open, close) in [("const T = \"\"\"", "\"\"\"\n"), ("const T = r\"\"\"", "\"\"\"\n"),
                          ("#[\n", "]#\n")]:
      for inner in [
        "\n#[ Section ]#\nx = 1\n", "\nx = 1\n#[[ Section ]]#\n", "a\n\n\n#[ A ]#\n\n\nb\n",
      ]:
        let source = "y = 1\n" & open & inner & close & "z = 1\n"
        check fixed(source).source == source
        check checkBanners("a.nim", source).len == 0
    let closing = "y = 1\n#[\nx = 1\n#[ A ]# ]#\nz = 1\n"  # line that closes comment
    check fixed(closing).source == closing
    let after = "const T = \"\"\"\n#[ A ]#\n\"\"\"\n#[ B ]#\nx = 1\n"  # banner below string
    check fixed(after).source ==
        "const T = \"\"\"\n#[ A ]#\n\"\"\"\n\n\n\n#[ B ]#\n\nx = 1\n"


  test "X.1 tab in one-line string that is neither raw nor long is written `\\t`, and no other":
    let
      plain = "let s = \"a\tb\"\nlet c = &\"x\t{y}\"\n"
      fix = fixed(plain)
    check fix.source == "let s = \"a\\tb\"\nlet c = &\"x\\t{y}\"\n"  # escape reads same byte
    check fix.fixed.mapIt(it.rule) == @[Rule.TabInString, Rule.TabInString]
    check checkForm("a.nim", fix.source).len == 0  # check reports none after fix
    check fixed(fix.source).fixed.len == 0  # second fix writes nothing
    for kept in [
      "let s = r\"a\tb\"\n",  # raw: `\\t` reads as two characters
      "let s = fmt\"a\tb\"\n",  # generalised raw
      "let s = \"\"\"a\tb\"\"\"\n",  # long string
      "let s = 1  # a\tb\n",  # comment
      "\tlet s = 1\n",  # indent: width is guess
    ]:
      check fixed(kept).source == kept
      check checkForm("a.nim", kept).mapIt(it.rule) == @[Rule.Tab]  # finding stays


  test "fix never writes line width check reports":
    let near = "x".repeat(LINE_MAX - 4) & " # c\n"  # 100 runes; two-space gap makes 101
    check fixed(near).source == near  # left to hand
    check messagesGap(near) == @[messageGap(1)]  # finding stays


  test "fix held on no line widens it, and keeps width guard on held line":
    let
      near = "x".repeat(LINE_MAX - 4) & " # c\n"  # 100 runes; two-space gap makes 101
      spaced = "x".repeat(LINE_MAX - 4) & "  # c\n"
      tab = "let s = \"" & "x".repeat(LINE_MAX - 12) & "\t\"\n"  # 99 runes; escaped, 100
      tab_wide = "let s = \"" & "x".repeat(LINE_MAX - 11) & "\t\"\n"  # 100 runes; escaped, 101
    check fixComments("a.nim", near, Held()).source == spaced  # no line held: widens
    check fixComments("a.nim", near, Held(lines: @[1])).source == near  # its line held
    check fixComments("a.nim", near, EVERY).source == near  # every line held
    var step = Fix(source: tab_wide)
    for each in STEPS_FORM: step = step.chain(each.run("a.nim", step.source, Held()))
    check step.source == tab_wide.replace("\t", "\\t")  # tab escape widens off held lines
    check fixed(tab_wide).source == tab_wide  # and stays where every line is held
    check fixed(tab).source == tab.replace("\t", "\\t")  # escape that fits is written


  test "X.1 plain trailing comment widening its line takes own line above, where it fits":
    let
      code = "      check camera.placed(framed).pivot =~ camera.pivot"
      comment = "# Orbit turned; what it turns about did not."
      wide = code & "  " & comment & "\n"  # 101 runes
      fix = fixCommentsAbove("a.nim", "x = 1\n" & wide)
    check fix.source == "x = 1\n      " & comment & "\n" & code & "\n"  # indent of its line
    check fix.fixed.mapIt(it.line) == @[2] and fix.origin == @[1, 2, 2, 3]  # both trace to it
    check checkCommentsAbove("a.nim", wide).mapIt(it.rule) == @[Rule.CommentAbove]
    for kept in [
      code & "  " & comment.replace("# ", "## ") & "\n",  # doc, which doc position moves
      code & "  # Fits.\n",  # narrow line
      code & "  # " & "x".repeat(42) & " " & "y".repeat(51) & "\n",  # comment fits no line
      "let s = \"\"\"\nx\"\"\" & " & "y".repeat(80) & "  # Inside long string.\n",  # no line above
    ]:
      check fixCommentsAbove("a.nim", kept).source == kept
      check checkCommentsAbove("a.nim", kept).len == 0


  test "X.1 doc Nim reads not that widens its line takes own line above keyword of section alone":
    # Ruling D1 b of #1020: `#` and two spaces mark doc Nim reads not.
    #   Above keyword, such doc stands where STYLE.md §5 puts doc of section too long for its line.
    #   Trailing other declaration, such doc stands where doc position puts it, as `##` doc does.
    let
      doc = "#  Count " & "x".repeat(40) & " " & "y".repeat(44) & "."  # 95 runes
      keyword = "proc f*() =\n  ## Do.\n  const  " & doc & "\n    n = 1\n  discard n\n"
      binding = "proc f*() =\n  ## Do.\n  let n = 1  " & doc & "\n  discard n\n"
    check checkCommentsAbove("a.nim", keyword).mapIt(it.line) == @[3]
    check fixCommentsAbove("a.nim", keyword).source ==
      keyword.replace("  const  " & doc, "  " & doc & "\n  const")
    check checkCommentsAbove("a.nim", binding).len == 0
    check fixCommentsAbove("a.nim", binding).source == binding


  test "clean source passes through unchanged":
    let clean = "## Do.\n\nlet a = \"x # y\"  # Two.\n# Whole line.\n"
    check fixed(clean).source == clean and fixed(clean).fixed.len == 0  # nothing rewritten
