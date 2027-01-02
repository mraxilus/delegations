## Read each comment that asks other role for answer or act, and tell whom nobody told yet.
##   No delegate messages other one, and comment reaches nobody who does not read it again.
##     So coordinator forwards each such comment to each role it asks, at work or idle (row 76 of
##         #1525, and GUIDE.md, How to ask another role).
##   Comment names them in one line that program reads, as `**Asks:** <role>, <role>, until <time>`.
##     `body` and `bash` hooks refuse comment that asks in known words and holds no such line
##         (`checkAsks`).
##       Of 743 comments of delegates of 2026-12-28 to 2027-01-02, those words find 98.
##         Each of them asks other role, read one by one.
##         Of 34 others, drawn by lot, one asks, by its first 420 characters.
##     Issue asks role by its label, since each delegate reads that queue before each sign-off.
##       So both hooks refuse line there, and in body of pull request, where nobody reads it.
##       List of issues took 1.1 s, where list of comments took 0.4 s (container, 2027-01-02).
##   `prompt` of coordinator lists each request that nobody told its role, and `stop` refuses turn
##       that leaves one.
##     Role counts as told once text links comment, and that text is one of these:
##       Comment of that role, which shows that it read request.
##       Message of coordinator whose first role string, past that of author, names that role.
##       Comment of coordinator that names that role so, as where no delegate has it.
##     Coordinator answers request to itself in comment that links it.
##     Request older than conversation of coordinator belongs to coordinator before it.
##   Each of both hooks reads newest comments from GitHub through `gh`, since no file holds them.
##     It reads `COMMENTS_READ` of them, each page by program of its own, both inside one limit.
##     Read that fails lists none, and `prompt` says so; it blocks no turn.
##     Only comment of owner of repository counts, since each delegate posts as owner.
##       So nobody else sends coordinator to delegate.
##
##   Cost: request in other words passes unread, and reading alone holds it.
##   Cost: report in words of request is refused, as `Silence until 05:45 UTC agreed`.
##     Author writes it otherwise, as help of finding says.
##   Cost: line that names project tree lacks passes, since check of role string reads grammar.
##     `prompt` then shows that name to coordinator, who says in comment that nobody has it.
##   Cost: time reads by its form alone, so day or hour that does not exist passes.
##   Cost: comment of coordinator that links request and names its role first counts as told, also
##       where it says something else.
##   Cost: each of both hooks of coordinator waits for GitHub, 0.5 to 1.1 s (container,
##       2027-01-02).
##   Cost: request that lies beyond newest `COMMENTS_READ` comments passes unread.
##     Most in one day were 347, so list reached back 13 h at least.
##   Cost: message that names right role first and goes to other thread passes.

{.experimental: "strictFuncs".}

import std/[
  algorithm, json, monotimes, options, os, osproc, sequtils, strutils, tempfiles, times
]
import ./[checks, findings, markdown, role, transcripts]
from ./domains import CURATOR


type
  Post* = object  ## Define one comment of issue or pull request on GitHub.
    link*: string  ## Hold its address.
    role*: string  ## Hold role string it opens with; empty where it opens with none.
    created*: string  ## Hold time of comment as GitHub gives it, in UTC, so texts sort by time.
    body*: string  ## Hold its text.

  Posts* = object  ## Define newest comments of repository, or why none came.
    posts*: seq[Post]  ## List each comment, newest first.
    failure*: string  ## Hold what GitHub said where read failed; empty where it gave comments.

  Ask = object  ## Define whom one comment asks, as its line says.
    roles*: seq[string]  ## List role string of each role it asks.
    until*: string  ## Hold time until which its author waits; empty where line gives none.
    faults*: seq[string]  ## List each part of line that is neither.

  AskOpen* = object  ## Define one request that nobody told one of its roles.
    asked*: string  ## Hold role string of role that waits for it.
    post*: Post  ## Hold comment that asks.
    until*: string  ## Hold time until which its author waits; empty where line gives none.


const
  LABEL_ASKS* = "**Asks:**"  ## Open line that names each role comment asks.
  WORD_UNTIL = "until "  ## Open part of that line that gives time.
  FORM_UNTIL = "0000-00-00 00:00 UTC"  ## Show form of that time, each `0` for one digit.
  EXAMPLE_ASKS = LABEL_ASKS & " curator/teacher, contributor/common/tailor, until 2027-01-02 " &
    "05:45 UTC"
    ## Show line in full, as finding gives it.
  OPENINGS_ASKING = [
    "please", "what i ask", "i ask you", "i ask each", "a request for", "once you answer",
    "no answer by", "no answer within", "no answer until", "silence until", "silence for",
    "silence within", "counts as yes",
  ]
    ## List words that ask wherever they stand in sentence.
    ##   `what I asked` tells of earlier request, so word ends where entry does.
  OPENINGS_TOLD = [
    "say here", "say so here", "say so there", "answer here", "answer by", "object here",
    "write here", "tell me",
  ]
    ## List words that ask only where clause opens with them, as `if so, answer here` does.
    ##   `I say here` and `I write here` tell what author does.
  PAGES_COMMENTS = 2
    ## Count pages of comments that one read asks for, which reach back half day at least.
    ##   Coordinator reads threads each few minutes, and holds each request from its first read on.
    ##   Each page more costs program more, and each of them waits for network.
  COMMENTS_PAGE = 100  ## Count comments of one page, which is most that GitHub gives.
  COMMENTS_READ* = PAGES_COMMENTS * COMMENTS_PAGE  ## Count comments that one read reaches.
  MILLISECONDS_READ = 10_000
    ## Bound wait for all pages: slowest of 12 reads took 1.1 s, and lost network never answers.
  QUERY_POSTS = "[.[] | select(.author_association == \"OWNER\") | " &
    "{link: .html_url, created: .created_at, body: .body}]"
    ## Keep what this module reads of each comment, by query of `jq` that `gh` runs.
  CHARACTERS_ROLE = Letters + Digits + {'_', '/'}  ## Hold each character of role string.



#[ Line of Roles ]#

func isMoment(text: string): bool =
  ## Decide whether text gives time in form of `FORM_UNTIL`.
  text.len == FORM_UNTIL.len and toSeq(0..text.high).allIt(
    if FORM_UNTIL[it] == '0': text[it] in Digits else: text[it] == FORM_UNTIL[it]
  )


func lineAsks(body: string): Option[string] =
  ## Read text after label of line that names roles, outside fenced code.
  ##   Second such line joins first one, so no role it names goes lost.
  for line in body.fencedOut.splitLines:
    let bare = line.strip
    if not bare.startsWith(LABEL_ASKS): continue
    let text = bare[LABEL_ASKS.len .. ^1]
    result = some(if result.isSome: result.get & "," & text else: text)


func lineAlmost(body: string): string =
  ## Read first line that opens with label in other marks or case, as `- **Asks**:`; empty where
  ##     none does.
  for line in body.fencedOut.splitLines:
    let bare = line.strip
    if bare.startsWith(LABEL_ASKS): continue
    let text = bare.strip(trailing = false, chars = {'*', '-', '_', ' '}).toLowerAscii
    if text.startsWith("asks") and text.len > "asks".len and text["asks".len] in {':', '*', '_'}:
      return bare


func toAsk(line: string): Ask =
  ## Read whom line asks, and until when; role string may stand in backticks.
  for part in line.split(','):
    let text = part.strip(chars = Whitespace + {'`'})
    if text.startsWith(WORD_UNTIL) and text[WORD_UNTIL.len .. ^1].isMoment and
        result.until.len == 0:
      result.until = text[WORD_UNTIL.len .. ^1]
    elif text.isStringRole: result.roles.add text
    else: result.faults.add text



#[ Words That Ask ]#

func isAlone(text, words: string; at: int): bool =
  ## Decide whether words that stand in text at index are whole words there.
  let stop = at + words.len
  (at == 0 or text[at-1] notin Letters + Digits) and
    (stop >= text.len or words[^1] notin Letters or text[stop] notin Letters + Digits)


func isOpeningClause(text: string, at: int): bool =
  ## Decide whether clause of text opens at index: at its start, or after mark of punctuation.
  let before = text[0 ..< at].strip(leading = false, chars = Whitespace + {'*', '_'})
  before.len == 0 or before[^1] in {',', '.', ':', ';', '!', '?', '-', '(', ')'}


func wordsAsking(body: string): tuple[words, line: string] =
  ## Read first words of body that ask, from both lists, and their line; empty where none does.
  ##   Table, quote, fenced code and code span go unread, since none of them speaks for author.
  ##   Sign-off reports work, so text from its heading on goes unread too.
  for line in body.fencedOut.splitLines:
    if line.strip == HEADING_SIGNOFF: return
    if line.strip.len == 0 or line.strip[0] in {'|', '>'}: continue
    let text = line.blankSpansCode.toLowerAscii
    for (openings, is_bound) in [(@OPENINGS_ASKING, false), (@OPENINGS_TOLD, true)]:
      for words in openings:
        var at = text.find(words)
        while at >= 0:
          if text.isAlone(words, at) and (not is_bound or text.isOpeningClause(at)):
            return (words, line.strip)
          at = text.find(words, at + 1)


func checkAsks*(body, role: string; is_comment: bool): seq[Finding] =
  ## Report comment whose line of roles is out of form, one that asks and holds no such line, and
  ##     other post that holds one.
  ##   Comment of coordinator needs no line, since it sends link of that comment itself.
  let
    line = body.lineAsks
    almost = body.lineAlmost
  if line.isSome and not is_comment:
    return @[finding(
      "",
      0,
      Check.PostAsks,
      "Request to other role stands in comment, since coordinator reads comments alone " &
        "(GUIDE.md, How to ask another role); got `" & LABEL_ASKS & line.get.shortened & "`.",
      help = "give issue label of role that it asks, or ask in comment below it",
    )]
  if line.isSome or (almost.len > 0 and is_comment):
    let ask = line.get("").toAsk
    if almost.len == 0 and ask.faults.len == 0 and ask.roles.len > 0 and role notin ask.roles:
      return
    let got = if almost.len > 0: almost else: LABEL_ASKS & line.get
    return @[finding(
      "",
      0,
      Check.PostAsks,
      "Line names each other role that comment asks, then time it waits for where silence agrees " &
        "(GUIDE.md, How to ask another role); got `" & got.shortened & "`.",
      expected = some(EXAMPLE_ASKS),
    )]
  if not is_comment or role == COORDINATOR: return
  let (words, sentence) = body.wordsAsking
  if words.len == 0: return
  @[finding(
    "",
    0,
    Check.PostAsks,
    "Comment that asks other role names it in line of its own, so coordinator forwards it " &
      "(GUIDE.md, How to ask another role); got `" & words & "` in `" & sentence.shortened &
      "`.",
    expected = some(EXAMPLE_ASKS),
    help = "add that line below role line; where comment asks nobody, write sentence as " &
      "statement, and ask Architect by card",
  )]



#[ Requests That Wait ]#

func isLinking(text, link: string): bool =
  ## Decide whether text links comment, by its id, and by no longer one.
  ##   GitHub gives comment of pull request under `pull` and under `issues` alike.
  let mark = link[max(0, link.find('#')) .. ^1]
  var at = text.find(mark)
  while at >= 0:
    let stop = at + mark.len
    if stop >= text.len or text[stop] notin Digits: return true
    at = text.find(mark, stop)


func isNamedFirst(open: AskOpen, text: string): bool =
  ## Decide whether text of coordinator names role of request before each other role.
  ##   Author can stand before it, as in `A waits for B`.
  ##   `curator` alone is word of prose too, so it counts only where request asks that role.
  for role in text.split(AllChars - CHARACTERS_ROLE):
    if not role.isStringRole or role in [COORDINATOR, open.post.role]: continue
    if role == CURATOR and open.asked != CURATOR: continue
    return role == open.asked


func isTold(open: AskOpen; posts: openArray[Post]; messages: openArray[string]): bool =
  ## Decide whether role of request knows of it, by message or by comment that links it.
  for message in messages:
    if message.isLinking(open.post.link) and open.isNamedFirst(message): return true
  for post in posts:
    if not post.body.isLinking(open.post.link): continue
    if post.role == open.asked: return true
    if post.role == COORDINATOR and open.isNamedFirst(post.body): return true


func asksOpen*(
  posts: openArray[Post]; messages: openArray[string]; since = ""
): seq[AskOpen] =
  ## List each request from time `since` on that nobody told its role, oldest first.
  ##   Author knows its own comment, so role that asks itself waits for nothing.
  for post in posts:
    if post.created < since: continue
    let line = post.body.lineAsks
    if line.isNone: continue
    let ask = line.get.toAsk
    for role in ask.roles.deduplicate:
      let open = AskOpen(asked: role, post: post, until: ask.until)
      if role != post.role and not open.isTold(posts, messages): result.add open
  result.sort do (a, b: AskOpen) -> int: cmp(a.post.created, b.post.created)


func lineOpen(open: AskOpen): string =
  ## Spell request as both hooks give it: its role, its address, who asks and until when.
  let asker = if open.post.role.len > 0: open.post.role else: "no role"
  "`" & open.asked & "`: " & open.post.link & " of `" & asker & "`" &
    (if open.until.len > 0: ", until " & open.until else: "")


func contextAsks*(open: openArray[AskOpen], failure = ""): string =
  ## Compose lines that `prompt` gives coordinator; empty where no request waits.
  if failure.len > 0:
    return "Requests of delegates are unread, since GitHub gave no list; got `" &
      failure.shortened & "`."
  if open.len == 0: return ""
  "Forward each request now, to role that opens its line; answer one that asks you in comment " &
    "that links it, and send nothing in hold (COORDINATOR.md, After the brief):\n" &
    open.mapIt("- " & it.lineOpen).join("\n")


func checkForwarded*(open: openArray[AskOpen]): seq[Finding] =
  ## Report each request that turn of coordinator leaves with nobody told.
  open.mapIt(finding(
    "",
    0,
    Check.AskForwarded,
    "Coordinator forwards request to each role that it asks, at work or idle (COORDINATOR.md, " &
      "After the brief); got none for " & it.lineOpen & ".",
  ))



#[ Posts and Messages ]#

proc toPosts(listed: string): seq[Post] =
  ## Read posts of list that `gh` printed by `QUERY_POSTS`.
  ##   Proc, since `parseJson` is effect to compiler.
  for node in listed.parseJson.getElems:
    let body = node{"body"}.getStr
    result.add Post(
      link: node{"link"}.getStr,
      role: body.lineRole.replace(KEY_ROLE, "").strip,
      created: node{"created"}.getStr,
      body: body,
    )


proc timeOpened*(transcript: string): string =
  ## Read time of first entry of transcript that gives one; empty where none does.
  for line in transcript.splitLines:
    try: result = line.parseJson{"timestamp"}.getStr
    except JsonParsingError, ValueError: discard
    if result.len > 0: return


proc messagesSent*(transcript: string): seq[string] =
  ## Read text of each message that transcript sent to other session, failed ones left out.
  ##   Reads lines alone that can hold one, as `contextActs` does.
  var
    sent: seq[tuple[id, text: string]]
    failed: seq[string]
  for line in transcript.linesHolding([TOOL_SEND_MESSAGE, "\"is_error\":true"]):
    let e =
      try: line.parseJson
      except JsonParsingError, ValueError: continue
    for item in e{"message", "content"}.getElems:
      case item{"type"}.getStr
      of "tool_use":
        if item{"name"}.getStr.endsWith("__" & TOOL_SEND_MESSAGE):
          sent.add (item{"id"}.getStr, item{"input", "message"}.getStr)
      of "tool_result":
        if item{"is_error"}.getBool: failed.add item{"tool_use_id"}.getStr
      else: discard
  sent.filterIt(it.id notin failed).mapIt(it.text)


proc readPosts*(directory: string; milliseconds = MILLISECONDS_READ): Posts =
  ## Read newest comments of repository of directory, from GitHub, inside limit of time.
  ##   Pages come side by side, since each one waits for network alone.
  ##   Each prints to file, since pipe that nobody reads yet would hold its program.
  ##   Comment that comes between two pages stands in both, so each one is kept once.
  const address = "repos/{owner}/{repo}/issues/comments?sort=created&direction=desc&per_page=" &
    $COMMENTS_PAGE & "&page="
  let opened = getMonoTime()
  var runs: seq[tuple[process: Process, path: string]]
  try:
    for page in 1..PAGES_COMMENTS:
      let (written, path) = createTempFile("koch_", "_posts")
      written.close
      runs.add (startProcess(
        "cd " & directory.quoteShell & " && exec gh api " & (address & $page).quoteShell &
          " --jq " & QUERY_POSTS.quoteShell & " > " & path.quoteShell & " 2>&1",
        options = {poEvalCommand, poParentStreams},
      ), path)
  except OSError, IOError: result.failure = "no program: " & getCurrentExceptionMsg()

  # Take each page whole, and keep first failure, since missing page can hold answer.
  for (process, path) in runs:
    let
      left = milliseconds - int((getMonoTime() - opened).inMilliseconds)
      code = process.waitForExit(max(1, left))
    process.close
    try:
      let listed = readFile(path)
      removeFile(path)
      if code == 0: result.posts.add listed.toPosts
      elif result.failure.len == 0:
        result.failure = "exit " & $code & " of `gh`: " & listed.strip.splitLines[0]
    except OSError, IOError, JsonParsingError, ValueError:
      if result.failure.len == 0: result.failure = "no JSON from `gh`"
  result.posts = if result.failure.len > 0: @[] else: result.posts.deduplicate


proc asksWaiting*(directory, transcript: string): tuple[open: seq[AskOpen], failure: string] =
  ## List each request that waits for coordinator, whose transcript caller read.
  ##   Transcript is searched only where some comment of its time asks, since it can hold 100 MB.
  let
    posts = readPosts(directory)
    since = transcript.timeOpened
  result.failure = posts.failure
  if posts.posts.asksOpen([], since).len > 0:
    result.open = posts.posts.asksOpen(transcript.messagesSent, since)
