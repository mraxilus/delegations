## Replicate rule of `closing.nim` header: keyword closes issue only where its line holds no more.
##   Suite of hooks drives reader of posts through its hook, and suite of role drives title.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/[closing, commits, findings]


const SUBJECT = "docs(curator): say it"
  ## Hold subject of commit that closes nothing.



suite "Closing keyword":
  test "closing keyword stands before issue only in trailer (#1740)":
    # Subject as found closed fault of other project, and nobody saw it for ten hours.
    #   Domain: subject and body, each kind of keyword and issue, and each place where it passes.
    const found = "test(rictadni): mark the suite of tags under javascript as a gap until " &
      "ricysoho fixes #1635"
    let read = checkClosingMessage(found)
    check read.len == 1 and read[0].rule == "koch.closing-keyword"
    check "`Closes: #1635`" in read[0].brief and "got `fixes #1635` in `" & found in read[0].brief
    for keyword in ["close", "Closed", "FIXES", "fixed", "resolve", "resolves"]:
      for issue in ["#12", "mraxilus/delegations#12",
          "https://github.com/mraxilus/delegations/issues/12"]:
        let phrase = keyword & " " & issue
        check checkClosingMessage(SUBJECT, "It does not " & phrase & " yet.").len == 1
        check checkClosingMessage("docs(curator): " & phrase & " in passing").len == 1
    check checkClosingMessage(SUBJECT, "It fixes\n#12 at last.").len == 1  # wrapped
    check checkClosingMessage(SUBJECT, "It cites `fixes #12` whole.").len == 1

    # Pass trailer, issue put first, and words that hold keyword inside.
    const trailers = "Reason.\n\nCloses: #12\nCo-Authored-By: Name <a@b.c>"
    check checkClosingMessage(SUBJECT, trailers).len == 0
    check checkBody(SUBJECT, trailers).len == 0  # XI.4 takes it there too
    check checkBody(SUBJECT, "Reason.\n\nCloses #12").len > 0  # and not as line
    for subject in ["fix(curator): repair it (#12)", "docs(curator): keep #12 open, and fix 12",
        "docs(curator): name what prefixes #12"]:
      check checkClosingMessage(subject).len == 0
    check checkHistory("curator/work", [Commit(subject: found)]).mapIt(it.rule) ==
      @["koch.closing-keyword"]  # wired into check of branch


  test "body of post reads as Markdown, so code closes nothing there (#859)":
    check checkClosing("It does not close #859.").mapIt(it.rule) == @["koch.closing-keyword"]
    for body in ["Closes #859", "Text.\n\n  Fixed: #3  \n\nMore.", "Write `fixes #859` never.",
        "```text\nfixes #859\n```"]:
      check checkClosing(body).len == 0
