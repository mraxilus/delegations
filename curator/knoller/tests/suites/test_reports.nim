## Hold reading of report and of message of any check as finding renderer prints (`reports.nim`):
##     sentence with first letter lowercase as summary, value after `; got ` as actual, under id
##     of rule.
##   Renderer is crier's, and its suite holds each form (`curator/crier/tests/suites/`).

{.experimental: "strictFuncs".}

import std/[options, unittest]
import ../../../crier/src/crier
import ../../src/knoller/[reports, rules]



suite "Internal: Reports":
  test "report reads as notice: sentence lowercase as summary, value after `; got ` as actual":
    let width = initReport(
      "a.nim", 3, Rule.LineWidth, "Line exceeds 100 characters; got `101`.",
      expected = some("at most 100"),
    )
    check width.toNotice == Notice(
      path: "a.nim", line: 3, rule: "line-width", summary: "line exceeds 100 characters",
      actual: some("101"), expected: some("at most 100"),
    )
    check width.brief == "line exceeds 100 characters; got `101`; expect `at most 100`"
    check initReport("a.nim", 0, Rule.FileEnding, "File is empty.").brief == "file is empty"
    check initReport("a.nim", 1, Rule.LineEnding, "Line ends with CR; got CRLF.").toNotice.actual ==
      some("CRLF")  # value echoed bare stays as written
    check initReport("a.nim", 1, Rule.Tab, "Line holds tab; got ``.").toNotice.actual == some("")
    check initReport("a.nim", 1, Rule.Tab, "CRLF ends line.").toNotice.summary ==
      "CRLF ends line"  # word in capitals keeps its case
    let quoting = initReport(
      "a.nim", 2, Rule.ValueMessage, "Message reads ``…; got `{v}`.``; got `x`."
    )
    check quoting.toNotice.summary == "message reads ``…; got `{v}`.``"  # quote holds its `; got `
    check quoting.toNotice.actual == some("x")
    check initReport("a.nim", 4, Rule.FenceHeld, "Fence holds.").toNotice(group = GroupNotice.Note).
      render(Form.Line) == "a.nim:4: fence-held note: message=\"fence holds\""


  test "message of check of another tool reads as notice, under id its caller gives":
    # Domain: check whose rule no `Rule` names, as each check of koch (D4 of #1002).
    let words = initNotice(
      "a.md", 3, "koch.sentence-words",
      "Sentence holds at most 25 words (ASD-STE100); got `One two`.", help = "split it",
    )
    check words == Notice(
      path: "a.md", line: 3, rule: "koch.sentence-words",
      summary: "sentence holds at most 25 words (ASD-STE100)", actual: some("One two"),
      help: "split it",
    )  # article stays in summary, as koch cites it (D1 of #1002)
    check initNotice("", 0, "koch.x", "Branch holds no commit.").brief == "branch holds no commit"
    let tab = initReport("a.nim", 2, Rule.Tab, "Line holds tab; got `x`.", column = 5, span = 1)
    check tab.toNotice(some("a\tb"), group = GroupNotice.Note) == initNotice(
      "a.nim", 2, "tab", "Line holds tab; got `x`.", column = 5, span = 1, source = some("a\tb"),
      group = GroupNotice.Note,
    )  # report reads as its message does, under id of its rule
