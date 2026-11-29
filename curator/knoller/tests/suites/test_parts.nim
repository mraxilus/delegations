## Hold each part finding of each rule gives (#1127): column and span where its check knows
##   where it stands, value its rule asks for, and help, what reader does; part check does not
##   know stays empty (ruling D3 of #1002, option `a`). Each rule takes source that breaks it,
##   run through its own check, and each finding of rule there holds its parts in order.
##   Case held: of 143 calls of `initReport`, 3 gave value, none gave column or span, and 3 gave
##     help, so terminal form showed neither marker nor `expect` of most findings.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]
import ../../src/knoller/[
  articles, blanks, chain, claims, fences, form, reports,
]


type Parts = tuple[column, span: int, expected: Option[string], help: string]
  ## Define parts of finding beside its message: place, value rule asks for, and help.


const  #  TODO: Document.
  NONE = none(string)  ## Value of finding whose rule asks for none.
  CODE_ABOVE = "      check camera.placed(framed).pivot =~ camera.pivot"
    ## Code of line whose trailing comment widens it, as `test_form.nim` holds it.
  COMMENT_ABOVE = "# Orbit turned; what it turns about did not."  ## That trailing comment.
  WIDE = "é ".repeat(49) & "ééé"  ## Line of 101 runes, in more bytes.


func parts(report: Report): Parts =
  ## Read parts of report beside its message.
  (report.column, report.span, report.expected, report.help)


func found(rule: Rule): seq[Report] =
  ## Run check of rule on source that breaks it, and keep each finding of rule, in order.
  let reports =
    case rule
    of Rule.FileEnding:
      checkForm("a.txt", "") & checkForm("a.txt", "x") & checkForm("a.txt", "x\n\n")
    of Rule.LineEnding, Rule.Tab, Rule.WhitespaceTrailing:
      checkForm("a.txt", "é\tx = 1 \t\r\n")
    of Rule.LineWidth: checkForm("a.txt", WIDE & "\n")
    of Rule.CommentTrailing:
      checkComments("a.nim", "let é = 1 # One.\nlet b = 2# Two.\n")
    of Rule.CommentAbove:
      checkCommentsAbove("a.nim", CODE_ABOVE & "  " & COMMENT_ABOVE & "\n")
    of Rule.SpacingBanner:
      checkBanners("a.nim", "x = 1\n\n\n#[ Section ]#\ny = 2\n")
    of Rule.Fence:
      checkFence("a.nims", "var M = f(\n  #!fix off\n  1,  0,\n)\n#!fix on\n".fence)
    of Rule.FenceHeld:
      checkFenceHeld("a.nims", "#!fix off\nlet a = 1+2\n#!fix on\n", Dialect.Script)
    of Rule.LinesBlankTest:
      checkBlanks("tests/test_a.nim", "import std/unittest\nsuite \"A\":\n  test \"a\":\n" &
        "    check true\n", "a.nimble")
    of Rule.LinesBlankHelper:
      checkBlanks("a.nim", "proc f() =\n  proc g() =\n    discard\n\n\n  g()\n")
    of Rule.LinesBlankDefinition:
      checkDefinitions("a.nim", "func f*(): int =\n  1\n\nfunc g*(): int =\n  2\n")
    of Rule.ArticleInComment: checkArticles("a.nim", "let a = 1  # Read the end.\n")
    of Rule.FormComment:
      checkClaims("a.nim", "let é = 1  # Used in cayleys.nim.\n") &
        checkClaims("a.nim", "proc f() =\n  ## convert basis to index\n  discard\n") &
        checkClaims("a.nim", "## Read file of\n") &
        checkClaims("a.nim", "## Read file.\n## then write it.\n")
    else: @[]
  reports.filterIt(it.rule == rule)



suite "Parts":
  test "form of text gives place of each rune that breaks it, and help":
    # Domain: each finding of `checkForm`, each in line holding rune of more bytes before it.
    check Rule.FileEnding.found.mapIt(it.parts) == @[
      (0, 0, NONE, "give the file its text, or remove the file"),
      (0, 0, NONE, "end the file with one newline"),
      (0, 0, NONE, "remove each blank line at the end of the file"),
    ]  # whole file, so no place
    check Rule.LineEnding.found.mapIt(it.parts) ==
      @[(10, 1, some("LF"), "end the line with LF alone")]  # CR itself
    check Rule.Tab.found.mapIt(it.parts) ==
      @[(2, 1, NONE, "write spaces in place of the tab")]  # first tab, in runes
    check Rule.WhitespaceTrailing.found.mapIt(it.parts) ==
      @[(8, 3, NONE, "remove the whitespace at the end of the line")]  # space, tab and CR
    check Rule.LineWidth.found.mapIt(it.parts) == @[(101, 1, some("at most 100"),
      "break the line by hand, or put a block of fixed shape between `#!fix off` and `#!fix on`")]


  test "comment off its gap, or widening its line, gives place of gap or of comment":
    check Rule.CommentTrailing.found.mapIt(it.parts) == @[
      (10, 1, some("2"), "put two spaces before the `#` of the comment"),  # gap of one space
      (10, 1, some("2"), "put two spaces before the `#` of the comment"),  # marker, no gap
    ]
    check Rule.CommentAbove.found.mapIt(it.parts) == @[(
      CODE_ABOVE.len + 3, COMMENT_ABOVE.len, NONE, "move the comment to its own line above"
    )]  # comment from its marker to end of line


  test "blank lines give count rule asks, and help naming what they stand beside":
    check Rule.SpacingBanner.found.mapIt(it.parts) == @[
      (0, 0, some("3"), "put three blank lines before the banner"),
      (0, 0, some("1"), "put one blank line after the banner"),
    ]
    check Rule.LinesBlankTest.found.mapIt(it.parts) ==
      @[(0, 0, some("3"), "put three blank lines before the suite")]
    check Rule.LinesBlankHelper.found.mapIt(it.parts) == @[
      (0, 0, some("1"), "put one blank line on each side of the helper"),
      (0, 0, some("1"), "put one blank line on each side of the helper"),
    ]
    check Rule.LinesBlankDefinition.found.mapIt(it.parts) ==
      @[(0, 0, some("2"), "set the blank lines before the definition to the count expected")]


  test "fence gives help where fix cannot read it, and note of fence asks no fix":
    check Rule.Fence.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "close the fence inside the bracket, string or comment that it opens in")]
    check Rule.FenceHeld.found.mapIt(it.parts) == @[(0, 0, NONE, "")]  # note gives no help


  test "comment gives help, and place and value of each word claim or span breaks":
    check Rule.ArticleInComment.found.mapIt(it.parts) ==
      @[(0, 0, NONE, "drop each article from the comment")]  # text read whole, so no place
    check Rule.FormComment.found.mapIt(it.parts) == @[
      (22, 11, some("`cayleys.nim`"), "put the path in backticks"),
      (6, 7, some("Convert"), "open the claim with a capital letter"),
      (28, 1, NONE, "close the claim with a period"),  # past last word, where period stands
      (16, 1, NONE, "write the claim to its end, and close it with a period"),  # where it ends
      (4, 4, NONE, "open the line with a capital letter, or join it to the sentence above"),
    ]
