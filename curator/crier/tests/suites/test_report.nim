## Replicate two forms of finding of `report.nim` header (STYLE.md §3).
##   Suite replicates terminal form, line form, their color, and pick of form by terminal and flag.
##   Case held: both findings of example of #1002, drawn by hand from ruled design (2026-11-22).
##     Each text is as that example prints it.
##   Case held: both examples of ruling of 2026-11-30 on #1016.
##     Each line is as ruling prints them, color aside, in gutter of crier.
##       Ruling draws number of line two runes left of where crier indents it, as each block.
##       Crier right-aligns that number in `WIDTH_GUTTER` runes (example of #1002).
##   Reading of report of knoller, or of message of any check, as finding is knoller's
##       (`curator/knoller/tests/suites/test_reports.nim`).
##     Suite of knoller holds that reading.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, unittest]
from std/unicode import runeLen

import ../../src/crier/report


const  #  Hold findings of rulings, and text that each one prints as.
  NAME_CUT = Notice(
    path: "pga/algebra.nim", line: 186, column: 11, span: 10, rule: "name-cut",
    summary: "name puts `anti` after the word it qualifies", actual: some("antiscalar"),
    expected: some("scalar_anti"),
    help: "rename it by hand, since `scalar_anti` would hide `scalarAnti` of line 313",
    source: some("      let antiscalar = ("),
  )
    ## Hold finding of knoller in library of Architect, first of example of #1002.
  WIDTH_SUBJECT = Notice(
    rule: "koch.commit-subject-width", summary: "commit subject exceeds 100 characters",
    actual: some("106"), expected: some("at most 100"),
    help: "move the detail of the subject into the body of the commit",
  )
    ## Hold finding of koch with no file or line, second of example of #1002.
  STOP_CU = Notice(
    source_name: "live text", line: 1, column: 13, span: 2,
    spans_secondary: @[Span(column: 1, span: 11, label: "opened")], rule: "sentence",
    summary: "found `cu` where a bridi-tail must come", actual: some("cu"),
    expected: some("bridi-tail"), expected_items: toSeq(1 .. 43).mapIt("class " & $it),
    expected_noun: Noun(singular: "word class", plural: "word classes"),
    source: some("lo mlatu cu cu klama"),
  )
    ## Hold parse error of `lo mlatu cu cu klama`, first example of ruling of 2026-11-30 on #1016.
    ##   Items stand in for its 43 word classes, since their count alone prints.
  WAITING_LE = Notice(
    source_name: "live text", line: 1, column: 10, span: 2, rule: "sumti-6",
    summary: "`le` opened a sumti-6, which waits for a sumti-tail", expected: some("sumti-tail"),
    source: some("mi klama le"), group: GroupNotice.Incomplete,
  )
    ## Hold `mi klama le` while writer still types, second example of that ruling.
  PGA_AUTO = [
    ("pga.nim", "doc-outline", @[122]),
    ("pga/algebra.nim", "doc-position", @[77, 111, 116, 348]),
    ("pga/algebra.nim", "missing-doc", @[82]),
    ("pga/cayleys.nim", "doc-position", @[17, 28, 33]),
    ("pga/cayleys.nim", "doc-outline", @[26]),
    ("pga/cayleys.nim", "missing-doc", @[61, 75, 90, 110, 128, 209, 215, 222, 227, 235]),
    ("pga/multivectors.nim", "doc-outline", @[4, 5, 9, 247]),
    ("pga/multivectors.nim", "missing-doc", @[24, 133]),
    ("pga/operators.nim", "doc-outline", @[4, 17, 18, 365]),
    ("tests/suites.nim", "missing-doc", @[19, 24]),
    ("tests/suites.nim", "doc-outline", @[42]),
  ]
    ## List rows of `auto` findings of mock of PGA library at `7ef9f4db`, ruled on #1127.
  PGA_MANUAL = [
    ("pga/algebra.nim", 190, "name-cut"), ("pga/cayleys.nim", 30, "name-cut"),
    ("pga/multivectors.nim", 12, "name-cut"), ("pga/operators.nim", 226, "doc-summary"),
    ("tests/suites.nim", 8, "message-echo"),
  ]
    ## List findings of group `manual` of that mock, one place each.
  PGA_ROWS = [
    "pga.nim               :122                    doc-outline    1 auto",
    "pga/algebra.nim       :77, 111, 116, 348      doc-position   4 auto",
    "                      :82                     missing-doc    1 auto",
    "pga/cayleys.nim       :17, 28, 33             doc-position   3 auto",
    "                      :26                     doc-outline    1 auto",
    "                      :61, 75, 90, 110, 128,  missing-doc   10 auto",
    "                        209, 215, 222, 227,",
    "                        235",
    "pga/multivectors.nim  :4, 5, 9, 247           doc-outline    4 auto",
    "                      :24, 133                missing-doc    2 auto",
    "pga/operators.nim     :4, 17, 18, 365         doc-outline    4 auto",
    "tests/suites.nim      :19, 24                 missing-doc    2 auto",
    "                      :42                     doc-outline    1 auto",
  ]
    ## Spell rows that mock prints, as ruled on #1127.
  PGA_TALLY = [
    "              auto  manual  note",
    "missing-doc     15       ·     ·",
    "doc-outline     11       ·     ·",
    "doc-position     7       ·     ·",
    "name-cut         ·       3     ·",
    "doc-summary      ·       1     ·",
    "message-echo     ·       1     ·",
    "─".repeat(32),
    "total           33       5     0",
    "",
    "38 findings in 6 files: 33 auto, 5 manual.",
  ]
    ## Spell table and sentence that mock prints, as ruled on #1127.
  COUNT_PAIRS_SPAN = 21 * 21
    ## Count pairs of primary and second span inside line of 6 runes: 21 spans each.
  COUNT_ITEMS_MAX = 60  ## Bound lists verbose wrap is walked over, so lists span several lines.
  COUNT_LINES_MAX = 40  ## Bound lists of lines row wrap is walked over, of one to five digits.


func bare(text: string): string =
  ## Strip each escape of color from text.
  var i = 0
  while i < text.len:
    if text[i] == '\e':
      while i < text.len and text[i] != 'm': inc i
      inc i
    else:
      result.add text[i]
      inc i


func ends(line: string): seq[int] =
  ## List column after each word of line, as column of table ends there.
  for i, c in line:
    if c != ' ' and (i == line.high or line[i+1] == ' '): result.add i + 1


func pga(): seq[Notice] =
  ## Read findings of mock of PGA library, `auto` in order of file and line, then `manual`.
  for (path, rule, lines) in PGA_AUTO:
    for line in lines:
      result.add Notice(path: path, line: line, rule: rule, group: GroupNotice.Auto)
  for (path, line, rule) in PGA_MANUAL:
    result.add Notice(path: path, line: line, rule: rule, summary: "s", group: GroupNotice.Manual)



suite "Report":
  test "terminal form prints each part finding holds, as example of #1002 draws it":
    check NAME_CUT.render(Form.Terminal) == [
      "pga/algebra.nim:186:11  name-cut",
      "",
      "  name puts `anti` after the word it qualifies",
      "",
      "   186 │       let antiscalar = (",
      "       │           ──────────",
      "",
      "  actual  antiscalar",
      "  expect  scalar_anti",
      "",
      "  help: rename it by hand, since `scalar_anti` would hide `scalarAnti` of line 313",
    ].join("\n")
    check WIDTH_SUBJECT.render(Form.Terminal) == [
      "koch.commit-subject-width",
      "",
      "  commit subject exceeds 100 characters",
      "",
      "  actual  106",
      "  expect  at most 100",
      "",
      "  help: move the detail of the subject into the body of the commit",
    ].join("\n")  # no location, so no source line (ruling `D3 a` of #1002)


  test "line form prints finding on one line, each value quoted, help last (ruling 7197275206)":
    check NAME_CUT.render(Form.Line) == "pga/algebra.nim:186:11: name-cut: actual=\"antiscalar\" " &
      "expect=\"scalar_anti\" message=\"name puts `anti` after the word it qualifies\" " &
      "help=\"rename it by hand, since `scalar_anti` would hide `scalarAnti` of line 313\""
    check WIDTH_SUBJECT.render(Form.Line) == "koch.commit-subject-width: actual=\"106\" " &
      "expect=\"at most 100\" message=\"commit subject exceeds 100 characters\" " &
      "help=\"move the detail of the subject into the body of the commit\""
    check "help=" notin Notice(rule: "r", summary: "s").render(Form.Line)  # none held, none printed
    check Notice(rule: "r", summary: "s", help: "say \"hi\"").render(Form.Line) ==
      "r: message=\"s\" help=\"say \\\"hi\\\"\""  # help quoted as each value is


  test "location holds only parts finding holds, each behind part before it (D3 of #1002)":
    check Notice(rule: "tab", summary: "line holds tab").render(Form.Line) ==
      "tab: message=\"line holds tab\""
    check Notice(path: "a.nim", rule: "tab", summary: "line holds tab").render(Form.Line) ==
      "a.nim: tab: message=\"line holds tab\""
    check Notice(path: "a.nim", line: 3, rule: "tab", summary: "s").render(Form.Line) ==
      "a.nim:3: tab: message=\"s\""
    check Notice(path: "a.nim", line: 3, column: 2, rule: "tab", summary: "s").render(Form.Line) ==
      "a.nim:3:2: tab: message=\"s\""
    check Notice(path: "a.nim", line: 3, rule: "tab", summary: "s").render(Form.Terminal) ==
      "a.nim:3  tab\n\n  s"  # no text of line read, so no source line


  test "terminal form shows source line where it holds line and text, and marker where column":
    let at = Notice(path: "a.nim", line: 7, rule: "tab", summary: "s", source: some("x = 1"))
    check at.render(Form.Terminal) == "a.nim:7  tab\n\n  s\n\n     7 │ x = 1"  # no marker
    let past = Notice(
      path: "a.nim", line: 7, column: 6, rule: "trailing-whitespace", summary: "s",
      source: some("x = 1"),
    )
    check past.render(Form.Terminal).splitLines[^1] == "       │      ─"  # one rune at least
    let wide = Notice(
      path: "a.nim", line: 12345, column: 1, rule: "r", summary: "s", source: some("x")
    )
    check wide.render(Form.Terminal).splitLines[^2 .. ^1] == @["  12345 │ x", "        │ ─"]


  test "source line past window shows window around marker, each cut edge marked `…`":
    let
      text = "x".repeat(100) & "y" & "z".repeat(50)
      past = Notice(
        path: "a.nim", line: 1, column: 101, span: 1, rule: "line-width", summary: "s",
        source: some(text),
      )
    check past.render(Form.Terminal).splitLines[^2 .. ^1] == @[
      "     1 │ …" & "x".repeat(29) & "y" & "z".repeat(50),
      "       │ " & ' '.repeat(30) & "─",
    ]  # 80 runes reach end of line, so window starts 29 runes before span, and right stays whole
    let start = Notice(
      path: "a.nim", line: 1, column: 1, rule: "r", summary: "s", source: some("w".repeat(90))
    )
    check start.render(Form.Terminal).splitLines[^2] == "     1 │ " & "w".repeat(80) & "…"
    let whole = Notice(
      path: "a.nim", line: 1, rule: "r", summary: "s", source: some("v".repeat(90))
    )
    check whole.render(Form.Terminal).splitLines[^1] == "     1 │ " & "v".repeat(80) & "…"
    let middle = Notice(
      path: "a.nim", line: 1, column: 101, span: 3, rule: "r", summary: "s",
      source: some("a".repeat(100) & "bcd" & "e".repeat(100)),
    )
    check middle.render(Form.Terminal).splitLines[^2 .. ^1] == @[
      "     1 │ …" & "a".repeat(20) & "bcd" & "e".repeat(57) & "…",
      "       │ " & ' '.repeat(21) & "───",
    ]  # 20 runes before span where line runs on past window


  test "column and span count runes, as width counts them":
    let glyphs = Notice(
      path: "a.nim", line: 2, column: 5, span: 2, rule: "r", summary: "s",
      source: some("let 𝐞∞ = 1"),
    )
    check glyphs.render(Form.Terminal).splitLines[^1] == "       │     ──"


  test "control character of source line prints as its picture, so marker stays under its rune":
    let tabbed = Notice(
      path: "a.nim", line: 1, column: 1, span: 1, rule: "tab", summary: "line holds tab",
      source: some("\tx = 1\r"),
    )
    check tabbed.render(Form.Terminal).splitLines[^2 .. ^1] == @["     1 │ ␉x = 1␍", "       │ ─"]


  test "terminal form quotes value that blank or control character would hide, so empty shows":
    check Notice(rule: "r", summary: "s", actual: some(""), expected: some(" x")).render(
      Form.Terminal
    ) == "r\n\n  s\n\n  actual  \"\"\n  expect  \" x\""  # each value stays visible (IV.4)
    let tabbed = Notice(rule: "r", summary: "s", actual: some("a\tb"))
    check tabbed.render(Form.Terminal).splitLines[^1] == "  actual  \"a\\tb\""


  test "line form escapes quote, backslash and control character, and keeps other text as written":
    check "say \"hi\"\\".quoted == "\"say \\\"hi\\\"\\\\\""
    check "a\nb\r\tc".quoted == "\"a\\nb\\r\\tc\""
    check "\x01\x7F".quoted == "\"\\x01\\x7F\""
    check "𝐞∞ é".quoted == "\"𝐞∞ é\""
    for c in '\0' .. '\x7F':
      let line = Notice(path: "a.nim", rule: "r", summary: $c, actual: some($c)).render(Form.Line)
      check '\n' notin line and '\r' notin line  # one line, whatever value holds


  test "line form escapes control character of path, source name and rule, so finding is one line":
    # Case as found by review of 2026-12-24: newline of path and escape of rule printed raw.
    let found = Notice(path: "a\nb.nim", line: 2, rule: "r\x1b[31m", summary: "s")
    check found.render(Form.Line) == "a\\nb.nim:2: r\\x1B[31m: message=\"s\""
    check Notice(source_name: "x\ny", rule: "r", summary: "s").render(Form.Line) ==
      "<x\\ny>: r: message=\"s\""
    for c in '\0'..'\x7F':  # Domain: each byte of ASCII in each part of location and in rule.
      for notice in [
        Notice(path: "a" & $c, line: 1, rule: "r", summary: "s"),
        Notice(source_name: "a" & $c, line: 1, rule: "r", summary: "s"),
        Notice(path: "a.nim", rule: "r" & $c, summary: "s"),
      ]:
        let line = notice.render(Form.Line)
        check line.allIt(not (it < ' ' or it == '\x7F'))  # no control character stands raw


  test "terminal form prints no block of part finding lacks, so no line ends in blank":
    # Case as found by review of 2026-12-24: empty summary printed block of two blanks alone.
    check Notice(path: "a.nim", rule: "r").render(Form.Terminal) == "a.nim  r"
    check Notice().render(Form.Terminal) == ""  # no part, no block
    check Notice(summary: "s").render(Form.Terminal) == "  s"  # no head, summary alone
    for notice in [  # Domain: each part alone, and head beside each other part.
      Notice(path: "a.nim"), Notice(rule: "r"), Notice(summary: "s"), Notice(help: "h"),
      Notice(rule: "r", actual: some("x")), Notice(rule: "r", help: "h"),
      Notice(path: "a.nim", line: 1, rule: "r", source: some("x")),
    ]:
      for line in notice.render(Form.Terminal).splitLines:
        check not line.endsWith(" ")  # no line ends in blank (VIII.5)


  test "terminal form colors each part where asked, and color adds escapes alone":
    let colored = NAME_CUT.render(Form.Terminal, is_colored = true)
    check "\e[1mpga/algebra.nim:186:11\e[0m  \e[2mname-cut\e[0m" in colored  # bold, then dim
    check "  \e[1mname puts" in colored  # summary bold
    check "\e[1;31m──────────\e[0m" in colored  # marker bold red
    check "\e[31mantiscalar\e[0m = (" in colored  # span of source line red
    check "\e[1;31mactual\e[0m  \e[31mantiscalar\e[0m" in colored
    check "\e[1;32mexpect\e[0m  \e[32mscalar_anti\e[0m" in colored
    check "\e[1;36mhelp\e[0m: rename" in colored
    check colored.bare == NAME_CUT.render(Form.Terminal)
    check NAME_CUT.render(Form.Line, is_colored = true) == NAME_CUT.render(Form.Line)  # never


  test "note prints in both forms, marked `note` after its rule, and other group takes no mark":
    # Case: mark `warning` of ruling D2 of #1002, option `a`, gives way to `note` (#1127), in
    #   both forms.
    let held = Notice(
      path: "a.nim", line: 2, rule: "fence-held", summary: "fence keeps its lines as written",
      group: GroupNotice.Note,
    )
    check held.render(Form.Terminal) ==
      "a.nim:2  fence-held note\n\n  fence keeps its lines as written"
    check held.render(Form.Line) ==
      "a.nim:2: fence-held note: message=\"fence keeps its lines as written\""
    let colored = held.render(Form.Terminal, is_colored = true)
    check "\e[2mfence-held\e[0m \e[1;33mnote\e[0m" in colored  # dim rule, bold yellow mark
    for group in [GroupNotice.Manual, GroupNotice.Auto]:
      var other = NAME_CUT
      other.group = group
      check other.render(Form.Terminal) == NAME_CUT.render(Form.Terminal)  # no mark
      check other.render(Form.Line) == NAME_CUT.render(Form.Line)
    check Notice().group == GroupNotice.Manual  # finding of check is manual unless caller says


  test "findings print in order given: blank line between two in terminal form, none in line form":
    let pair = [Notice(rule: "a", summary: "one"), Notice(rule: "b", summary: "two")]
    check pair.render(Form.Terminal) == "a\n\n  one\n\nb\n\n  two"
    check pair.render(Form.Line) == "a: message=\"one\"\nb: message=\"two\""


  test "terminal picks form where no flag forces one, and `NO_COLOR` set to any text drops color":
    check formOutput(is_terminal = true) == Form.Terminal
    check formOutput(is_terminal = false) == Form.Line
    check formOutput(is_terminal = true, forced = some(Form.Line)) == Form.Line
    check formOutput(is_terminal = false, forced = some(Form.Terminal)) == Form.Terminal
    for term in ["xterm-256color", "", "dumb"]:
      for no_color in ["", "0", "1"]:  # any text, as no-color.org reads it
        for is_terminal in [false, true]:
          check isColored(is_terminal, no_color, term) ==
            (is_terminal and no_color.len == 0 and term != "dumb")
    check isColored(is_terminal = true, no_color = "", term = "xterm-256color")
    check not isColored(is_terminal = true, no_color = "", term = "dumb")  # prints no color


  test "short text holds each part finding holds, as test of each check compares it (`D3 c`)":
    check NAME_CUT.brief == "name puts `anti` after the word it qualifies; got `antiscalar`; " &
      "expect `scalar_anti`; help: rename it by hand, since `scalar_anti` would hide " &
      "`scalarAnti` of line 313"
    check Notice(rule: "r", summary: "s").brief == "s"  # no value, no help
    check Notice(rule: "r", summary: "s", actual: some("")).brief == "s; got ``"  # empty shows
    check Notice(rule: "r", summary: "s", actual: some("it below `x`")).brief ==
      "s; got it below `x`"  # value holding code span of its own prints bare


  test "location takes no negative line, column or span, so bad value fails where caller builds it":
    # Case as found by review of 2026-12-24: column `-1` stopped renderer deep in slice.
    check not compiles(Notice(column: -1))  # literal fails when code compiles (IV.4)
    check not compiles(Notice(line: -1))
    check not compiles(Notice(span: -1))
    check not compiles(Span(column: -1))
    check not compiles(Span(span: -1))
    let negative = -1
    expect RangeDefect: discard Notice(column: negative)  # value fails at its boundary
    expect RangeDefect: discard Span(column: negative)


  test "span of each width a `Natural` holds renders, and stops at end of line":
    # Case as found by review of #1636: span of `Natural.high` overflowed sum of column and span.
    for width in [0, 1, 3, 4, 1_000, Natural.high - 1, Natural.high]:  # Domain: edges of type.
      let
        primary = Notice(
          path: "a.nim", line: 1, column: 2, span: width, rule: "r", source: some("abc")
        )
        second = Notice(
          path: "a.nim", line: 1, column: 1, rule: "r", source: some("abc"),
          spans_secondary: @[Span(column: 2, span: width)],
        )
      check primary.render(Form.Terminal).splitLines[^1] ==
        "       │  " & "─".repeat(max(min(width, 2), 1))  # marker stops at end of line
      check second.render(Form.Terminal).splitLines[^1] ==
        "       │ ─" & "┄".repeat(max(min(width, 2), 1))



suite "Optional parts":
  test "both examples of ruling of 2026-11-30 on #1016 print line for line, color aside":
    check STOP_CU.render(Form.Terminal) == [
      "<live text>:1:13  sentence",
      "",
      "  found `cu` where a bridi-tail must come",
      "",
      "     1 │ lo mlatu cu cu klama",
      "       │ ┄┄┄┄┄┄┄┄┄┄┄ ──",
      "       │ opened",
      "",
      "  actual  cu",
      "  expect  bridi-tail (43 word classes)",
    ].join("\n")
    check WAITING_LE.render(Form.Terminal) == [
      "<live text>:1:10  sumti-6 incomplete",
      "",
      "  `le` opened a sumti-6, which waits for a sumti-tail",
      "",
      "     1 │ mi klama le",
      "       │          ──",
      "",
      "  expect  sumti-tail",
    ].join("\n")
    for notice in [STOP_CU, WAITING_LE]:
      check notice.render(Form.Terminal, is_colored = true).bare == notice.render(Form.Terminal)
    check STOP_CU.render(Form.Line) == "<live text>:1:13: sentence: actual=\"cu\" " &
      "expect=\"bridi-tail\" message=\"found `cu` where a bridi-tail must come\""
    check WAITING_LE.render(Form.Line) == "<live text>:1:10: sumti-6 incomplete: " &
      "expect=\"sumti-tail\" message=\"`le` opened a sumti-6, which waits for a sumti-tail\""


  test "name of source that is no file locates finding in angle brackets, line and column after":
    let live = Notice(source_name: "live text", line: 1, column: 13, rule: "r", summary: "s")
    check live.render(Form.Terminal).splitLines[0] == "<live text>:1:13  r"
    check live.render(Form.Line) == "<live text>:1:13: r: message=\"s\""
    check Notice(source_name: "live text", rule: "r", summary: "s").render(Form.Line) ==
      "<live text>: r: message=\"s\""  # name alone, as path alone prints
    check "\e[1m<live text>:1:13\e[0m" in live.render(Form.Terminal, is_colored = true)
    var both = live
    both.path = "a.nim"
    check both.render(Form.Line) == "a.nim:1:13: r: message=\"s\""  # path wins, as file is exact
    check [live].renderTally[^1] == "1 finding: 1 manual."  # source that is no file counts none
    var fixed = live
    fixed.group = GroupNotice.Auto
    check [fixed].renderRows == @["<live text>  :1  r  1 auto"]  # row names source as location


  test "second span prints dim marker under its span, and its label dim below, at its column":
    let opened = Notice(
      path: "a.nim", line: 1, column: 13, span: 2, rule: "r", summary: "s",
      source: some("lo mlatu cu cu klama"),
      spans_secondary: @[Span(column: 1, span: 11, label: "opened")],
    )
    check opened.render(Form.Terminal).splitLines[^3 .. ^1] == @[
      "     1 │ lo mlatu cu cu klama",
      "       │ ┄┄┄┄┄┄┄┄┄┄┄ ──",
      "       │ opened",
    ]
    let colored = opened.render(Form.Terminal, is_colored = true)
    check "\e[2m┄┄┄┄┄┄┄┄┄┄┄\e[0m \e[1;31m──\e[0m" in colored  # second dim, primary bold red
    check "\e[34m│\e[0m \e[2mopened\e[0m" in colored  # label dim
    check "lo mlatu cu \e[31mcu\e[0m klama" in colored  # primary alone takes red in source line
    check colored.bare == opened.render(Form.Terminal)
    check opened.render(Form.Line) == "a.nim:1:13: r: message=\"s\""  # no marker in line form


  test "primary span takes its label first, in color of its marker, above each other label":
    let found = Notice(
      path: "a.nim", line: 1, column: 13, span: 2, label: "found cu", rule: "r", summary: "s",
      source: some("lo mlatu cu cu klama"),
      spans_secondary: @[Span(column: 1, span: 11, label: "opened")],
    )
    check found.render(Form.Terminal).splitLines[^4 .. ^1] == @[
      "     1 │ lo mlatu cu cu klama",
      "       │ ┄┄┄┄┄┄┄┄┄┄┄ ──",
      "       │             found cu",
      "       │ opened",
    ]
    let colored = found.render(Form.Terminal, is_colored = true)
    check "\e[34m│\e[0m             \e[1;31mfound cu\e[0m" in colored  # bold red, as its marker
    check colored.bare == found.render(Form.Terminal)
    var waiting = found
    waiting.group = GroupNotice.Incomplete
    check "\e[33mfound cu\e[0m" in waiting.render(Form.Terminal, is_colored = true)  # soft
    check found.render(Form.Line) == "a.nim:1:13: r: message=\"s\""  # no label in line form
    var unplaced = found
    unplaced.column = 0
    check "found cu" notin unplaced.render(Form.Terminal)  # no column, so no marker to label


  test "each rune under primary span takes `─`, each other under second span `┄`, and none else":
    # Domain: line of 6 runes.
    #   Primary and second span each at every column and every width that stays inside line.
    const text = "abcdef"
    var count = 0
    for p in 1 .. text.len:
      for p_span in 1 .. text.len - p + 1:
        for s in 1 .. text.len:
          for s_span in 1 .. text.len - s + 1:
            let notice = Notice(
              path: "a.nim", line: 1, column: p, span: p_span, rule: "r", summary: "s",
              source: some(text), spans_secondary: @[Span(column: s, span: s_span)],
            )
            var glyphs = ""
            for i in 0 ..< text.len:
              glyphs.add(
                if i >= p - 1 and i < p - 1 + p_span: "─"
                elif i >= s - 1 and i < s - 1 + s_span: "┄"
                else: " "
              )
            check notice.render(Form.Terminal).splitLines[^1] ==
              "       │ " & glyphs.strip(leading = false)  # primary drawn over second
            inc count
    check count == COUNT_PAIRS_SPAN  # walk reached each pair


  test "second span takes one rune where its width is zero or it opens past end of line":
    let past = Notice(
      path: "a.nim", line: 1, column: 1, rule: "r", summary: "s", source: some("ab"),
      spans_secondary: @[Span(column: 3, label: "end"), Span(column: 9)],
    )
    check past.render(Form.Terminal).splitLines[^2 .. ^1] == @[
      "       │ ─ ┄", "       │   end"
    ]  # column past end stands one rune past line, as primary does
    let inside = Notice(
      path: "a.nim", line: 1, column: 2, rule: "r", summary: "s", source: some("ab"),
      spans_secondary: @[Span(column: 1)],
    )
    check inside.render(Form.Terminal).splitLines[^1] == "       │ ┄─"  # width zero inside line


  test "each label takes its own line, in order finding gives spans, and unlabelled span none":
    let spans = Notice(
      path: "a.nim", line: 1, column: 7, span: 1, rule: "r", summary: "s",
      source: some("ab cd ef"),
      spans_secondary: @[
        Span(column: 4, span: 2, label: "second"), Span(column: 1, span: 2),
        Span(column: 1, span: 1, label: "first"),
      ],
    )
    check spans.render(Form.Terminal).splitLines[^3 .. ^1] == @[
      "       │ ┄┄ ┄┄ ─", "       │    second", "       │ first"
    ]


  test "window keeps primary, cuts second span at its edge, and drops one outside it whole":
    let
      text = "x".repeat(100) & "y" & "z".repeat(50)
      cut = Notice(
        path: "a.nim", line: 1, column: 101, span: 1, rule: "r", summary: "s", source: some(text),
        spans_secondary: @[
          Span(column: 1, span: 80, label: "cut"), Span(column: 1, span: 10, label: "out"),
        ],
      )
    check cut.render(Form.Terminal).splitLines[^3 .. ^1] == @[
      "     1 │ …" & "x".repeat(29) & "y" & "z".repeat(50),
      "       │  " & "┄".repeat(9) & ' '.repeat(20) & "─",
      "       │  cut",
    ]  # window opens at rune 72, so 9 runes of first span show, and second span none


  test "window cuts each span at its right edge, and drops other span past it whole":
    let
      long = "x".repeat(100) & "y" & "z".repeat(100)
      right = Notice(
        path: "a.nim", line: 1, column: 101, span: 1, rule: "r", summary: "s", source: some(long),
        spans_secondary: @[
          Span(column: 150, span: 40, label: "right"), Span(column: 170, span: 5, label: "past"),
        ],
      )
      wide = Notice(
        path: "a.nim", line: 1, column: 101, span: 100, rule: "r", summary: "s",
        source: some("x".repeat(100) & "y".repeat(100) & "z".repeat(100)),
      )
      beyond = Notice(
        path: "a.nim", line: 1, column: 1, rule: "r", summary: "s", source: some("x".repeat(81)),
        spans_secondary: @[Span(column: 83)],
      )
    check right.render(Form.Terminal).splitLines[^3 .. ^1] == @[
      "     1 │ …" & "x".repeat(20) & "y" & "z".repeat(59) & "…",
      "       │ " & ' '.repeat(21) & "─" & ' '.repeat(48) & "┄".repeat(11),
      "       │ " & ' '.repeat(70) & "right",
    ]  # window shows runes 81 to 160, so 11 runes of first span show, and second span none
    check wide.render(Form.Terminal).splitLines[^2 .. ^1] == @[
      "     1 │ …" & "x".repeat(20) & "y".repeat(60) & "…",
      "       │ " & ' '.repeat(21) & "─".repeat(60),
    ]  # primary of 100 runes stops at right edge of window
    check beyond.render(Form.Terminal).splitLines[^1] == "       │ ─"  # past cut end, no marker


  test "second span marks nothing beside finding of no column, or where it names no column":
    let
      bare = Notice(
        path: "a.nim", line: 1, rule: "r", summary: "s", source: some("ab"),
        spans_secondary: @[Span(column: 1, label: "x")],
      )
      unplaced = Notice(
        path: "a.nim", line: 1, column: 2, rule: "r", summary: "s", source: some("ab"),
        spans_secondary: @[Span(column: 0, span: 2, label: "x")],
      )
    check bare.render(Form.Terminal).splitLines[^1] == "     1 │ ab"  # no marker line
    check unplaced.render(Form.Terminal).splitLines[^1] == "       │  ─"  # no label line


  test "incomplete prints its mark after rule in both forms, and soft block where wrong is red":
    let waiting = Notice(
      path: "a.nim", line: 1, column: 10, span: 2, rule: "sumti-6", summary: "s",
      actual: some("le"), source: some("mi klama le"), group: GroupNotice.Incomplete,
    )
    check waiting.render(Form.Terminal).splitLines[0] == "a.nim:1:10  sumti-6 incomplete"
    check waiting.render(Form.Line) ==
      "a.nim:1:10: sumti-6 incomplete: actual=\"le\" message=\"s\""
    let colored = waiting.render(Form.Terminal, is_colored = true)
    check "\e[2msumti-6\e[0m \e[1;33mincomplete\e[0m" in colored  # bold yellow, as mark of note
    check "mi klama \e[33mle\e[0m" in colored  # span soft yellow
    check "\e[33m──\e[0m" in colored  # marker soft yellow
    check "\e[33mactual\e[0m  \e[33mle\e[0m" in colored
    check "\e[31m" notin colored and "\e[1;31m" notin colored  # no red, since nothing is wrong yet
    check colored.bare == waiting.render(Form.Terminal)
    for group in [GroupNotice.Manual, GroupNotice.Auto]:
      var wrong = waiting
      wrong.group = group
      check waiting.render(Form.Terminal).replace(" incomplete", "") ==
        wrong.render(Form.Terminal)  # mark alone differs, color aside


  test "table and sentence count incomplete under note, and it takes no row, as no fix is asked":
    let
      waiting = Notice(path: "a.nim", line: 1, rule: "sumti-6", group: GroupNotice.Incomplete)
      note = Notice(path: "a.nim", line: 2, rule: "sumti-6", group: GroupNotice.Note)
    check [waiting].renderTally == @[
      "         auto  manual  note", "sumti-6     ·       ·     1", "─".repeat(27),
      "total       0       0     1", "", "1 finding in 1 file: 1 note.",
    ]
    check [waiting, note].renderTally[1] == "sumti-6     ·       ·     2"  # one row, one column
    check [waiting, note].renderTally[^1] == "2 findings in 1 file: 2 notes."
    check [waiting].renderRows.len == 0  # row holds `auto` alone


  test "expect with items prints its summary and their count, and lists them where verbose":
    let wanted = Notice(
      rule: "r", summary: "s", expected: some("bridi-tail"), expected_items: @["BAI", "CU", "KE"],
      expected_noun: Noun(singular: "word class", plural: "word classes"),
    )
    check wanted.render(Form.Terminal).splitLines[^1] == "  expect  bridi-tail (3 word classes)"
    check wanted.render(Form.Terminal, is_verbose = true).splitLines[^2 .. ^1] == @[
      "  expect  bridi-tail (3 word classes)", "          BAI, CU, KE"
    ]
    var one = wanted
    one.expected_items = @["CU"]
    check one.render(Form.Terminal).splitLines[^1] == "  expect  bridi-tail (1 word class)"
    var unnamed = wanted
    unnamed.expected_noun = Noun()
    check unnamed.render(Form.Terminal).splitLines[^1] == "  expect  bridi-tail (3)"  # count alone
    let colored = wanted.render(Form.Terminal, is_colored = true, is_verbose = true)
    check "\e[32mbridi-tail\e[0m \e[2m(3 word classes)\e[0m" in colored  # count dim
    check colored.splitLines[^1] == "          \e[32mBAI, CU, KE\e[0m"  # items green, as value
    check colored.bare == wanted.render(Form.Terminal, is_verbose = true)
    for is_verbose in [false, true]:
      check wanted.render(Form.Line, is_verbose = is_verbose) ==
        "r: expect=\"bridi-tail\" message=\"s\""  # line form gives summary alone
    check wanted.brief == "s; expect `bridi-tail`"
    check Notice(rule: "r", summary: "s", expected_items: @["CU"]).render(
      Form.Terminal, is_verbose = true
    ) == "r\n\n  s"  # items belong to `expect`, so none print without it


  test "verbose list wraps under value at 80 runes, each item once and in order, never cut":
    # Domain: lists of 1 to `COUNT_ITEMS_MAX` items of 1 to 12 runes, then these:
    #   List that fills line exactly.
    #   Item longer than line.
    #   Items that blank would hide.
    for count in 1 .. COUNT_ITEMS_MAX:
      let
        items = toSeq(1 .. count).mapIt("w".repeat(1 + it * 7 mod 12))
        notice = Notice(rule: "r", summary: "s", expected: some("x"), expected_items: items)
        lines = notice.render(Form.Terminal, is_verbose = true).splitLines
        listed = lines[lines.find("  expect  x (" & $count & ")") + 1 .. ^1]
      check listed.join(" ").replace(",", "").splitWhitespace == items  # each once, in order
      for line in listed:
        check line.startsWith(' '.repeat(10)) and line[10] != ' '  # under value of `expect`
        check line.runeLen <= 80
      for i in 0 ..< listed.high:
        check (listed[i] & " " & listed[i+1].strip.split(' ')[0]).runeLen > 80  # wraps only full
    let full = Notice(
      rule: "r", summary: "s", expected: some("x"),
      expected_items: @["w".repeat(34), "w".repeat(34)],
    )
    check full.render(Form.Terminal, is_verbose = true).splitLines[^1] ==
      ' '.repeat(10) & "w".repeat(34) & ", " & "w".repeat(34)  # line of 80 runes stays whole
    let long = Notice(
      rule: "r", summary: "s", expected: some("x"), expected_items: @["a", "b".repeat(90), "c"]
    )
    check long.render(Form.Terminal, is_verbose = true).splitLines[^3 .. ^1] == @[
      "          a,", "          " & "b".repeat(90) & ",", "          c"
    ]  # item longer than line stands alone, whole
    let hidden = Notice(rule: "r", summary: "s", expected: some("x"), expected_items: @["", " y"])
    check hidden.render(Form.Terminal, is_verbose = true).splitLines[^1] ==
      "          \"\", \" y\""  # each item stays visible (IV.4)


  test "line form prints identity after message, terminal hides it (ruling of 2026-11-30 on #1016)":
    let
      plain = Notice(rule: "r", summary: "s", help: "h")
      found = Notice(rule: "r", summary: "s", help: "h", identity: "9f2c")
    check found.render(Form.Line) == "r: message=\"s\" identity=\"9f2c\" help=\"h\""
    check plain.render(Form.Line) == "r: message=\"s\" help=\"h\""  # empty prints no key
    for is_verbose in [false, true]:
      check found.render(Form.Terminal, is_verbose = is_verbose) ==
        plain.render(Form.Terminal, is_verbose = is_verbose)
    check Notice(rule: "r", summary: "s", identity: "a\"b").render(Form.Line) ==
      "r: message=\"s\" identity=\"a\\\"b\""  # quoted as each value
    check found.brief == plain.brief  # identity names finding, and is no part of its message



suite "Run":
  test "findings of `auto` join into one row for each file and rule, as mock of #1127 draws it":
    check pga().renderRows == @PGA_ROWS
    check pga().reversed.renderRows == @PGA_ROWS  # rows sort whatever order findings take
    check pga().filterIt(it.group != GroupNotice.Auto).renderRows.len == 0  # `auto` alone takes row


  test "rows print path and lines bold, in default color, and rule dim":
    let colored = pga().renderRows(is_colored = true)
    check colored[0] == "\e[1mpga.nim\e[0m" & ' '.repeat(15) & "\e[1m:122\e[0m" & ' '.repeat(18) &
      "  \e[2mdoc-outline\e[0m    1 auto"
    check colored[6] == ' '.repeat(22) & "\e[1m  209, 215, 222, 227,\e[0m"  # list wraps bold
    check colored.mapIt(it.bare) == @PGA_ROWS


  test "list of lines wraps under its column and is never cut":
    # Domain: lists of 1 to `COUNT_LINES_MAX` lines, each in one row of one file.
    for count in 1 .. COUNT_LINES_MAX:
      let
        lines = toSeq(1 .. count).mapIt(it * it * 7)
        notices = lines.mapIt(Notice(path: "a.nim", line: it, rule: "r", group: GroupNotice.Auto))
        rows = notices.renderRows
        column = rows.mapIt(it[7 .. ^1].split("  r  ")[0].strip(leading = false))
      check column.join(" ").multiReplace((":", ""), (",", "")).splitWhitespace ==
        lines.mapIt($it)  # each line once, in order, so none is cut
      for k, piece in column:
        check piece.runeLen <= 22  # piece holds at most `WIDTH_LINES` runes
        check piece.startsWith(if k == 0: ":" else: "  ")  # later piece stands under its `:`
      check rows[0].endsWith(" " & $count & " auto")  # count on first row alone
    let whole = Notice(path: "a.nim", line: 0, rule: "file-ending", group: GroupNotice.Auto)
    check [whole].renderRows == @["a.nim    file-ending  1 auto"]  # whole file names no line
    let twice = [3, 3].mapIt(Notice(path: "a.nim", line: it, rule: "r", group: GroupNotice.Auto))
    check twice.renderRows == @["a.nim  :3  r  2 auto"]  # two fixes of one line count two
    let joined = [0, 3].mapIt(Notice(path: "a.nim", line: it, rule: "r", group: GroupNotice.Auto))
    check joined.renderRows == @["a.nim  :3  r  2 auto"]  # whole file counts, and names no line


  test "rows of one file stand by first line, then by rule, and fit 80 runes at widest rule":
    let tied = ["z", "a"].mapIt(Notice(path: "a.nim", line: 3, rule: it, group: GroupNotice.Auto))
    check tied.renderRows == @["a.nim  :3  a  1 auto", "       :3  z  1 auto"]  # tie takes rule
    let
      path = "p".repeat(20)
      rule = "r".repeat(23)  # Length of longest rule of knoller, `to-target-subject-first`.
      wide = toSeq(1 .. 99).mapIt(Notice(path: path, line: it, rule: rule, group: GroupNotice.Auto))
    for is_fixed in [false, true]:
      for row in wide.renderRows(is_fixed = is_fixed):
        check row.runeLen <= 80  # row of count of two digits stays within 80 runes


  test "run ends with table by rule and group, then one sentence, as mock of #1127 draws it":
    check pga().renderTally == @PGA_TALLY
    let colored = pga().renderTally(is_colored = true)
    check colored[0] == "\e[2m              auto  manual  note\e[0m"  # head dim
    check colored[1] == "\e[2mmissing-doc \e[0m    15  \e[2m     ·\e[0m  \e[2m   ·\e[0m"
    check colored[8] == "\e[1mtotal       \e[0m  \e[1m  33\e[0m  \e[1m     5\e[0m  \e[2m   0\e[0m"
    check colored[^1] == "\e[1m38 findings\e[0m in 6 files: 33 auto, 5 manual."
    check colored.mapIt(it.bare) == @PGA_TALLY


  test "after run that writes fixes, row and sentence read `fixed`, and table keeps `auto`":
    check pga().renderRows(is_fixed = true)[0].endsWith("doc-outline    1 fixed")
    let tally = pga().renderTally(is_fixed = true)
    check tally[^1] == "38 findings in 6 files: 33 fixed, 5 manual."
    check tally[0] == PGA_TALLY[0]  # column names group


  test "sentence leaves out each group that holds none, and counts note too":
    let
      note = Notice(path: "a.nim", line: 2, rule: "fence-held", group: GroupNotice.Note)
      manual = Notice(path: "b.nim", line: 1, rule: "tab", group: GroupNotice.Manual)
      failure = Notice(rule: "needless-parentheses", group: GroupNotice.Note)
    check [note].renderTally[^1] == "1 finding in 1 file: 1 note."
    check [note, note, manual].renderTally[^1] == "3 findings in 2 files: 1 manual, 2 notes."
    check [failure].renderTally[^1] == "1 finding: 1 note."  # no path names file
    check renderTally([]) == @["0 findings."]  # no finding, no table
    check [note].renderTally[0 .. 3] == @[
      "            auto  manual  note", "fence-held     ·       ·     1", "─".repeat(30),
      "total          0       0     1",
    ]


  test "head of table stands over its column, where total is wider than name of its group":
    # Case as found by review of 2026-12-24: total of 10000 under `auto` moved each name left.
    var found = newSeq[Notice]()
    for _ in 1..10_000:
      found.add Notice(path: "a.nim", line: 1, rule: "r", group: GroupNotice.Auto)
    found.add Notice(path: "a.nim", line: 1, rule: "m", group: GroupNotice.Manual)
    check found.renderTally[0] == "        auto  manual  note"
    for count in [1, 10, 100, 1_000, 10_000, 100_000]:  # Domain: total of 1 to 6 digits.
      for group in [GroupNotice.Auto, GroupNotice.Manual, GroupNotice.Note]:  # Under each group.
        let
          notices = newSeqWith(count, Notice(path: "a.nim", line: 1, rule: "r", group: group))
          tally = notices.renderTally
        check tally[0].ends == tally[3].ends[1 .. ^1]  # each name ends where its total ends


  test "sentence counts each file fixers do not settle, so no clean count stands beside exit 1":
    # Case of critic of #1127: run of one unsettled file alone closed on `0 findings.`, and
    #   exited 1. Domain: unsettled file alone, two, and beside findings.
    let note = Notice(path: "a.nim", line: 2, rule: "fence-held", group: GroupNotice.Note)
    check renderTally([], unsettled = 1) == @["0 findings; 1 file unsettled."]  # no table
    check renderTally([], unsettled = 2) == @["0 findings; 2 files unsettled."]
    check [note].renderTally(unsettled = 1)[^1] == "1 finding in 1 file: 1 note; 1 file unsettled."
    check [note].renderTally(is_colored = true, unsettled = 1)[^1] ==
      "\e[1m1 finding\e[0m in 1 file: 1 note; 1 file unsettled."
