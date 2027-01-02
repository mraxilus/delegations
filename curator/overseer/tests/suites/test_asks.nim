## Replicate how request of one delegate reaches other one (GUIDE.md, How to ask another role).
##   Comments are those of row 76 of #1525, and of five days before it, shortened.
##   Suite reads routines of module through `{.all.}`, since laws of words read what one matched.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, os, sequtils, strutils, tempfiles, unittest]
import ../../src/[asks {.all.}, findings]
import ./fixtures


const
  TAILOR = "contributor/common/tailor"  ## Name role that asks.
  EDITOR = "contributor/bangu/rictaigau"  ## Name first role it asks.
  TEACHER = "curator/teacher"  ## Name second role it asks.
  ISSUE = "https://github.com/mraxilus/delegations/issues/1935"  ## Hold address of shared issue.
  LINK = ISSUE & "#issuecomment-8295841465"  ## Hold address of comment that asks.
  LINE = "**Asks:** " & TEACHER & ", " & EDITOR & ", until 2027-01-02 05:45 UTC"
    ## Hold line of that comment.


func post(role, body: string; link = LINK; created = "2027-01-02T01:33:34Z"): Post =
  ## Write post of role, whose body opens with its role line.
  Post(link: link, role: role, created: created, body: "**Role:** " & role & "\n\n" & body)


func asked(posts: openArray[Post]; messages: openArray[string] = []; since = ""): seq[string] =
  ## Read role of each request that waits, in order.
  asksOpen(posts, messages, since).mapIt(it.asked)


proc lineSent(message, id: string): string =
  ## Write transcript line of message that coordinator sent to other session.
  $(%*{"type": "assistant", "timestamp": "2027-01-02T02:22:40Z", "message": {"content": [{
    "type": "tool_use", "id": id, "name": "mcp__claude-code-remote__send_message",
    "input": {"session_id": "s", "message": message},
  }]}}) & "\n"



suite "Asks":
  test "line names each role that post asks, and time where silence agrees":
    # Domain: one role and several, in backticks and bare, with time and with none.
    for (line, roles, until) in [
      (LINE, @[TEACHER, EDITOR], "2027-01-02 05:45 UTC"),
      ("**Asks:** `curator/teacher`, `" & EDITOR & "`", @[TEACHER, EDITOR], ""),
      ("**Asks:** curator", @["curator"], ""),
    ]:
      let ask = line.lineAsks.get.toAsk
      check ask.roles == roles and ask.until == until and ask.faults.len == 0
      check checkAsks("**Role:** " & TAILOR & "\n\n" & line & "\n", TAILOR, true).len == 0
    check ("```md\n" & LINE & "\n```").lineAsks.isNone  # example in fence asks nobody
    # Second line adds its roles, as reviewer saw it drop them in silence.
    check (LINE & "\n\n**Asks:** curator/knower").lineAsks.get.toAsk.roles ==
      @[TEACHER, EDITOR, "curator/knower"]


  test "line out of form is refused, and finding shows right one":
    # Domain: no role, name that is no role string, own role, time in other form, and second time.
    for line in [
      "", " tailor", " " & TAILOR, " curator/teacher, until 05:45", " the Architect",
      " curator/teacher, until 2027-01-02 05:45", " until 2027-01-02 05:45 UTC",
      " curator, until 2027-01-02 05:45 UTC, until 2027-01-02 06:45 UTC",
    ]:
      let found = checkAsks("**Asks:**" & line, TAILOR, true)
      check found.mapIt(it.rule) == @["koch.post-asks"]
      check "expect=\"**Asks:** curator/teacher, " in found[0].toLine
    # Line in other marks or case reaches no reader, so it is refused, as reviewer asked.
    for line in ["**Asks**: curator/teacher", "- **Asks:** curator/teacher",
        "**asks:** curator/teacher", "Asks: curator/teacher", "*Asks:* curator/teacher"]:
      checkpoint line
      check checkAsks(line, TAILOR, true).mapIt(it.rule) == @["koch.post-asks"]
    check checkAsks("Asks for nothing.\nIt asks: no one.", TAILOR, true).len == 0
    # Issue and pull request take no line, since coordinator reads comments alone.
    let found = checkAsks(LINE, TAILOR, false)
    check found.mapIt(it.rule) == @["koch.post-asks"] and "ask in comment" in found[0].toLine


  test "comment that asks in known words and names no role is refused (row 76 of #1525)":
    # Lines are of comments as found, each one of which asked other role.
    for line in [
      "I mark it ready once you answer here, or at 2027-01-02 05:45 UTC.",
      "**What I ask:** say here if your page needs another export.",
      "## What I ask", "**Please say here whether the window of glazier fits you.**",
      "`" & EDITOR & "`: object here if your window needs it.",
      "Does one of these break your project? If so, answer here with its name.",
      "Silence until 2027-01-01 08:45 UTC agrees.", "No answer by 13:30 UTC counts as yes.",
      "All five rows `fit`, and I ask you to keep one message as it is.",
      "- **If you prefer to repair them yourself:** tell me here once `main` holds them.",
    ]:
      let found = checkAsks("**Role:** " & TAILOR & "\n\n" & line & "\n", TAILOR, true)
      checkpoint line
      check found.mapIt(it.rule) == @["koch.post-asks"]
      check checkAsks(line & "\n\n" & LINE, TAILOR, true).len == 0
      check checkAsks(line, TAILOR, false).len == 0  # issue stands in queue of its label
      check checkAsks(line, "coordinator", true).len == 0  # it sends link of its own comment
    # Each word of both lists asks at start of sentence, and second list asks nowhere else.
    for words in @OPENINGS_ASKING & @OPENINGS_TOLD:
      checkpoint words
      check checkAsks(words.capitalizeAscii & " x.", TAILOR, true).len == 1
      check checkAsks("So we " & words & " x.", TAILOR, true).len == ord(words in OPENINGS_ASKING)


  test "comment that asks nobody passes, also where its words come near":
    # Lines are of comments as found, which told of request, or of what author does.
    for line in [
      "Yes, this gives what I asked for.", "I say here if one gets in the way.",
      "I write here before any later change.", "It needs no answer before `finish`.",
      "The page shows `Please wait` while it loads.", "> Please say here what does not fit.",
      "| Row | Please say here |", "The change pleases each importer.",
      "```\nPlease say here.\n```", "**`fits`.** I read your table, and nothing gets in the way.",
      "## Sign-off\n\nPlease read the state below.",
      "The heading `## Sign-off` stands below.\n\n## Sign-off\n\nSay here what it lacks.",
    ]:
      checkpoint line
      check checkAsks("**Role:** " & TAILOR & "\n\n" & line & "\n", TAILOR, true).len == 0


  test "words above sign-off of same comment ask, as reviewer saw them pass":
    check checkAsks("Please say so.\n\n## Sign-off\n\nDone.", TAILOR, true).len == 1
    check checkAsks("Please say here if `## Sign-off` fits you.", TAILOR, true).len == 1


  test "request waits for each role until message or comment shows that it knows":
    # Domain: nobody told, one told, each told; message that names other role first, links other
    #     comment, or links issue alone; answer with link and without; note of coordinator.
    let
      request = post(TAILOR, LINE)
      told = "From the coordinator to `" & EDITOR & "`. `" & TAILOR & "` waits for you: " & LINK
    check asked([request]) == @[TEACHER, EDITOR]
    check asked([request], [told]) == @[TEACHER]
    check asked([request], [told, told.replace(EDITOR, TEACHER)]).len == 0
    for message in [
      "`curator/knower` and `" & EDITOR & "` read " & LINK, told.replace(LINK, LINK & "0"),
      told.replace(LINK, ISSUE), told.replace(LINK, "#1935"), "Read " & LINK & ".",
    ]:
      check asked([request], [message]) == @[TEACHER, EDITOR]
    # Author, and `curator` as word of prose, stand before role that message tells.
    for message in [
      "From the coordinator. `" & TAILOR & "` waits for `" & EDITOR & "`: " & LINK,
      "A curator of yours, " & EDITOR & ", reads " & LINK, told.replace("/issues/", "/pull/"),
    ]:
      check asked([request], [message]) == @[TEACHER]
    check asked([post(TAILOR, "**Asks:** curator")], ["For curator: " & LINK]).len == 0
    const answer = ISSUE & "#issuecomment-8296758662"
    check asked([request, post(EDITOR, "`fits`, for [your post](" & LINK & ").", answer)]) ==
      @[TEACHER]
    check asked([request, post(EDITOR, "I work on something else.", answer)]) == @[TEACHER, EDITOR]
    let note = "Nobody works on `" & TEACHER & "` now, so [the post](" & LINK & ") waits."
    check asked([request, post("coordinator", note, answer)]) == @[EDITOR]
    check asked([request, post("coordinator", "I asked " & EDITOR & ". " & note, answer)]) ==
      @[TEACHER]
    let own = post(TAILOR, "**Asks:** coordinator")
    check asked([own], ["For " & TAILOR & ": " & LINK]) == @["coordinator"]
    check asked([own, post("coordinator", "I do so, for [this](" & LINK & ").", answer)]).len == 0
    check asked([request, post("curator/knower", note, answer)]) == @[TEACHER, EDITOR]


  test "request of earlier conversation, and one that asks its author":
    check asked([post(TAILOR, LINE)], since = "2027-01-02T01:33:35Z").len == 0
    check asked([post(TAILOR, LINE)], since = "2027-01-02T01:33:34Z").len == 2
    check asked([post(TEACHER, LINE)]) == @[EDITOR]
    # Oldest stands first, whatever list gave it.
    let older = post(TAILOR, "**Asks:** curator", LINK & "1", "2027-01-01T01:00:00Z")
    check asked([post(TAILOR, LINE), older])[0] == "curator"


  test "both hooks of coordinator give each request with its role, address, author and time":
    let open = asksOpen([post(TAILOR, LINE)], ["For " & EDITOR & ": " & LINK])
    const line = "`curator/teacher`: " & LINK & " of `contributor/common/tailor`, until " &
      "2027-01-02 05:45 UTC"
    check contextAsks(open).splitLines[1..^1] == @["- " & line]
    check contextAsks([]).len == 0
    check "`exit 1 of `gh`: refused`" in contextAsks([], "exit 1 of `gh`: refused")
    let found = checkForwarded(open)
    check found.mapIt(it.rule) == @["koch.forwarded-ask"] and line in found[0].toLine


  test "transcript gives each message that reached other session, and when it began":
    let
      refused = $(%*{"type": "user", "message": {"content": [{
        "type": "tool_result", "tool_use_id": "b", "is_error": true, "content": "No session.",
      }]}}) & "\n"
      transcript = "{\"type\":\"mode\"}\n" & lineSent("First.", "a") & lineSent("Second.", "b") &
        refused & "{\"type\":\"user\",\"message\":{\"content\":\"send_message\"}}\n"
    check transcript.messagesSent == @["First."]
    check transcript.timeOpened == "2027-01-02T02:22:40Z"
    check "".messagesSent.len == 0 and "".timeOpened.len == 0


  test "posts come from `gh`, and read that fails says why and gives none":
    # Stub `gh` prints list that real one prints by `QUERY_POSTS`, or fails.
    let
      folder = createTempDir("delegations_", "_gh")
      path = getEnv("PATH")
      listed = $(%*[{"link": LINK, "created": "2027-01-02T01:33:34Z",
        "body": "**Role:** " & TAILOR & "\n\n" & LINE}])
    defer:
      putEnv("PATH", path)
      removeDir(folder)
    putEnv("PATH", folder & PathSep & path)

    proc stub(script: string) =
      ## Write program `gh` that runs script of shell.
      folder.writeInto("gh", "#!/bin/sh\n" & script & "\n")
      inclFilePermissions(folder / "gh", {fpUserExec})

    # Both pages give same comment, as where one came between them.
    stub("echo \"$@\" >> " & (folder / "calls").quoteShell & "\necho '" & listed & "'")
    let found = readPosts(folder)
    check found.failure.len == 0 and found.posts.mapIt((it.role, it.link)) == @[(TAILOR, LINK)]
    # Each call reads one page of newest comments, and keeps those of account of repository.
    let calls = readFile(folder / "calls").strip.splitLines.sorted
    check calls.len == 2
    for k, call in calls:
      check "issues/comments?sort=created&direction=desc&per_page=100&page=" & $(k + 1) in call
      check "select(.author_association == \"OWNER\")" in call
    let opening = "{\"timestamp\":\"2027-01-02T01:00:00Z\"}\n"
    check asksWaiting(folder, opening & lineSent("For " & EDITOR & ": " & LINK, "a")).open
      .mapIt(it.asked) == @[TEACHER]
    check asksWaiting(folder, opening.replace("01:00", "01:40")).open.len == 0

    for (script, failure) in [
      ("echo 'gh: Not Found (HTTP 404)'; exit 1", "exit 1 of `gh`: gh: Not Found (HTTP 404)"),
      ("echo 'no list'", "no JSON from `gh`"),
      ("case \"$2\" in *page=2) exit 4 ;; *) echo '" & listed & "' ;; esac", "exit 4 of `gh`: "),
    ]:
      stub(script)
      let missed = readPosts(folder)
      check missed.posts.len == 0 and missed.failure == failure

    # Stop program that never answers, and say why where no program starts.
    stub("exec sleep 600")
    let late = readPosts(folder, milliseconds = 1)
    check late.posts.len == 0 and late.failure.len > 0
    let temporary = getEnv("TMPDIR")
    putEnv("TMPDIR", folder / "none")
    let unstarted = readPosts(folder)
    if temporary.len > 0: putEnv("TMPDIR", temporary) else: delEnv("TMPDIR")
    check unstarted.posts.len == 0 and unstarted.failure.startsWith("no program: ")
