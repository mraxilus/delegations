## Replicate rule of `closing.nim` header: keyword closes issue only where its line holds no more.
##   Suite of hooks drives reader of posts through its hook, and suite of role drives title.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/[closing, commits, findings]


const SUBJECT = "docs(curator): say it"
  ## Hold subject of commit that closes nothing.



suite "Closing keyword":
  test "message of commit closes issue only in trailer (#1740)":
    # Subject as found closed fault of other project, and nobody saw it for ten hours.
    #   Domain: subject and body, each keyword with each kind of issue, and each place of line.
    const found = "test(rictadni): mark the suite of tags under javascript as a gap until " &
      "ricysoho fixes #1635"
    let read = checkClosingMessage(found, "")
    check read.len == 1 and read[0].rule == "koch.closing-keyword"
    check "`Closes: #1635`" in read[0].brief and "got `fixes #1635` in `" & found in read[0].brief
    for keyword in ["close", "closes", "Closed", "FIX", "fixes", "fixed", "resolve", "Resolves",
        "resolved"]:
      for issue in ["#12", "mraxilus/delegations#12",
          "https://github.com/mraxilus/delegations/issues/12"]:
        let phrase = keyword & " " & issue
        check checkClosingMessage(SUBJECT, "It does not " & phrase & " yet.").len == 1
        check checkClosingMessage("docs(curator): " & phrase & " in passing", "").len == 1
    for body in [
      "It fixes\n#12 at last.",  # wrapped
      "It cites `fixes #12` whole.",
      "Closes #12",  # line of its own, which XI.4 refuses too
      "    fixes #12",  # code, which XI.4 leaves out
      "```text\nfixes #12\n```",
      "Closes: #12\n\nReason.",  # not last paragraph
      "Reason.\n\nNote: it fixes #12\nCo-Authored-By: Name <a@b.c>",  # trailer that holds more
    ]:
      checkpoint body
      check checkClosingMessage(SUBJECT, body).len == 1

    # Pass trailer, words that help of finding gives, and words that hold keyword inside.
    const trailers = "Reason.\n\nCloses: #12\nCo-Authored-By: Name <a@b.c>"
    check checkClosingMessage(SUBJECT, trailers).len == 0
    check checkBody(SUBJECT, trailers).len == 0  # XI.4 takes it there too
    check "`keeps #1635 open`" in read[0].help
    check checkClosingMessage(SUBJECT, "It keeps #12 open.").len == 0
    check checkBody(SUBJECT, "It keeps #12 open.").len == 0
    for subject in ["fix(curator): repair it (#12)", "docs(curator): keep #12 open, and fix 12",
        "docs(curator): name what prefixes #12"]:
      check checkClosingMessage(subject, "").len == 0
    let commits = [Commit(subject: found, projects: @["rictadni"])]
    check checkHistory("curator/work", commits).mapIt(it.rule) ==
      @["koch.closing-keyword"]  # wired into check of branch


  test "body of post reads as Markdown, so code closes nothing there (#859)":
    check checkClosing("It does not close #859.").mapIt(it.rule) == @["koch.closing-keyword"]
    check checkClosing("Closes\n#859").len == 1  # wraps, so no line holds both
    check checkClosing("Closes  #859").len == 0  # two spaces
    for body in ["Closes #859", "Text.\n\n  Fixed: #3  \n\nMore.", "Write `fixes #859` never.",
        "```text\nfixes #859\n```"]:
      check checkClosing(body).len == 0
