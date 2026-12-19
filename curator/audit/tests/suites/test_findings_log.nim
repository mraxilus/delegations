## Replicate log of `findings_log.nim`, as Architect ruled on #1300.
##   Findings of each closing message are kept for next turn, with count of each kind over last
##       messages.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, tempfiles, unittest]
import ../../src/[findings, findings_log]


const  #  Fix findings that messages of suite hold.
  NONE: seq[Finding] = @[]  ## Hold findings of clean message.
  SESSION = "0c9e6a2f-7d41-4f4e-9a15-3f4f7c2b8d10"  ## Name conversation, as harness names one.
  AT = "2026-12-11T03:00:00Z"  ## Name time `stop` read each message of suite.


func numberBare(number: int): Finding =
  ## Construct finding of bare number, with help, as `checkNumbersBare` reports one.
  finding(
    "",
    0,
    "Message names `#" & $number & "` bare before any link to it.",
    rule = "koch.bare-number",
    help = "give first mention as one link",
  )


func sentenceLong(): Finding =
  ## Construct finding of long sentence, with help, as English check reports one.
  finding(
    "sign-off",
    4,
    "Sentence must hold at most 25 words.",
    rule = "koch.sentence-length",
    help = "split it",
  )


func lineShown(f: Finding): string =
  ## Render line of finding as reminder shows it, its help left to list of kinds.
  var shown = f
  shown.help = ""
  shown.toLine


func linesLog(messages: openArray[seq[Finding]]): string =
  ## Render log holding one line for each message, as `logFindings` writes it.
  messages.mapIt(lineMessage(it, AT)).join("\n") & "\n"



suite "Internal: Log of findings":
  test "log keeps last messages alone, clean message too, and writes whole file at once":
    let directory = createTempDir("delegations_", "_findings")
    defer: removeDir(directory)
    let path = directory / "log.jsonl"
    for i in 1 .. MESSAGES_REMINDED + 2:
      logFindings(path, (if i mod 2 == 0: @[numberBare(i)] else: NONE), AT)
    let lines = readFile(path).strip.splitLines
    check lines.len == MESSAGES_REMINDED
    check lines[0] == lineMessage(NONE, AT)  # third message, clean, is oldest kept
    check "#4" in lines[1]  # clean message stays beside others, so count says of how many
    check not fileExists(path & ".new")  # file beside it is moved, never left


  test "next turn reads findings of last message, then each kind, most first, with remedy":
    let reminders = contextReminders(linesLog([
      @[numberBare(1), sentenceLong()],
      NONE,
      @[numberBare(2), numberBare(3)],
    ]))
    check reminders.splitLines == @[
      HEADER_FINDINGS,
      numberBare(2).lineShown,
      numberBare(3).lineShown,
      HEADER_KINDS % "3 messages",
      "- `koch.bare-number` in 2 of 3: give first mention as one link",
      "- `koch.sentence-length` in 1 of 3: split it",
    ]


  test "kind of earlier message reminds next turn after clean last message":
    # Case as found: 58 of 92 refusals for bare number came right after one of same kind (#1300).
    let reminders = contextReminders(linesLog([@[numberBare(1)], NONE]))
    check HEADER_FINDINGS notin reminders  # last message holds none
    check reminders.splitLines == @[
      HEADER_KINDS % "2 messages",
      "- `koch.bare-number` in 1 of 2: give first mention as one link",
    ]


  test "log that holds no finding, or no message, reminds of nothing":
    check contextReminders(linesLog([NONE, NONE])) == ""
    check contextReminders("") == ""
    check contextReminders("not json\n[1, 2]\n") == ""  # line of no message is skipped
    check contextReminders("not json\n" & linesLog([@[numberBare(4)]])).splitLines.len == 4


  test "finding with no rule or help shows whole, and counts as no kind":
    let
      bare = finding("", 0, "Turn reads nothing.")
      helpless = finding("", 0, "Sentence is long.", rule = "koch.sentence-length")
      reminders = contextReminders(linesLog([@[bare, helpless]]))
    check bare.toLine in reminders and helpless.toLine in reminders
    check reminders.splitLines[^1] ==
      "- `koch.sentence-length` in 1 of 1: no remedy given; read finding above"
    check reminders.splitLines[3] == HEADER_KINDS % "message"  # one message, so no plural
    check reminders.splitLines.len == 5  # header, two findings, header, one kind

    # Case as found by review of #1302: remedy showed twice, in line of finding and in its kind.
    let
      helped = finding("", 0, "Turn reads nothing.", help = "read it")
      shown = contextReminders(linesLog([@[numberBare(6), helped]]))
    check shown.splitLines[1] == numberBare(6).lineShown  # remedy once, in list of kinds
    check shown.count("give first mention as one link") == 1
    check shown.splitLines[2] == helped.toLine  # finding of no kind keeps its help


  test "log of conversation lies under folder its key names, and id names no path outside it":
    let directory = createTempDir("delegations_", "_findings")
    defer: removeDir(directory)
    putEnv(KEY_FINDINGS, directory)
    defer: delEnv(KEY_FINDINGS)
    check pathFindings(SESSION) == directory / SESSION & ".jsonl"
    for session in ["", "../escape", "a/b", "a b", "a.b"]:
      check pathFindings(session) == ""
    check readReminders(SESSION) == ""  # no log yet
    logFindings(pathFindings(SESSION), [numberBare(5)], AT)
    check readReminders(SESSION).splitLines[1] == numberBare(5).lineShown
    check readReminders("../escape") == ""


  test "notice of conversation lies beside its log, and next prompt gives it once (D6 a of #1515)":
    let directory = createTempDir("delegations_", "_notice")
    defer: removeDir(directory)
    putEnv(KEY_FINDINGS, directory)
    defer: delEnv(KEY_FINDINGS)
    check pathNotice(SESSION) == directory / SESSION & ".notice"
    check pathNotice("../escape") == ""
    check takeNotice(SESSION) == ""  # no notice yet
    writeNotice(SESSION, [])
    check not fileExists(pathNotice(SESSION))  # no line writes none
    writeNotice(SESSION, ["Gap of each form:", "| some | 10 |"])
    writeNotice("../escape", ["Gap of each form:"])
    check takeNotice(SESSION) == "Gap of each form:\n| some | 10 |"
    check takeNotice(SESSION) == ""  # given once
    check toSeq(walkDir(directory)).len == 0  # id that names path outside folder writes none


  test "notice that cannot be written writes none, and raises nothing into stop":
    let file = createTempFile("delegations_", "_notice")
    file.cfile.close
    defer: removeFile(file.path)
    putEnv(KEY_FINDINGS, file.path)  # folder of logs is file, so no folder can be made under it
    defer: delEnv(KEY_FINDINGS)
    writeNotice(SESSION, ["Gap of each form:"])
    check takeNotice(SESSION) == ""
