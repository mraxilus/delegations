## Enforce Conventional Commits (Article XI.1): `type(scope): lowercase imperative summary`.
##   Types are data in `TYPES`; scope must be project name or `curator`.
##     Tree must hold that project, so old name of moved one is refused (`checkScopeStanding`).
##   On project branch, contributor or curator, scope must equal project, so log replays by project.
##   Curator root branch accepts scope of each project that tree holds: rules propagation commits
##       carry each project's scope.
##   Merge commits are excluded upstream (`git log --no-merges`); reverts use type `revert`.
##   Subject is at most `SUBJECT_MAX` runes, same limit as line of source (XI.1). Branch
##     commits carry no ` (#N)` of squash merge, so check counts subject as author wrote it.
##   Regression rule is enforced here, not hoped for (CONTRIBUTOR.md, Tests are paramount).
##     Commit immediately before every `fix` is `test` of same scope.
##     One test to one fix, with nothing between them.
##     Rule holds since mistake earns test that fails before fix and passes after, committed first.
##       Log then reads as that ladder.
##     Subjects arrive newest first, so commit before element `i` is element `i + 1`.
##   Rejected: any earlier `test` of scope on branch, which one token test satisfies for every later
##       fix.
##     So it measured order of kinds, and nothing of pairing.
##   Change needing no new test is not `fix`: it is `refactor`, `chore` or `docs`. That is
##     escape, and it is honest one, since `fix` claims mistake was found.
##
##   Body (XI.4) is in sentence case, with one sentence to line.
##     Each line opens with capital, digit or code span, and ends with `.`, `!`, `?` or `:`.
##     Each line holds no second sentence.
##     Trailer block, i.e. last paragraph of `Key: value` lines, is skipped, as is fenced or
##     indented code. List marker is read past, so list item is held as sentence too.
##   Closing keyword stands before issue only in trailer, as `Closes: #N` (`closing.nim`, #1740).
##     Cost: merge commit passes here, and hook reads its message alone (`checkMessage`).
##   Record travels in `docs` commit of its own (CONTRIBUTOR.md, Branch).
##     Commit touching `FILE_RECORD` and any file but Markdown together is finding.
##
##   Each commit changing file that portable charter distils (`SOURCES_PORT`) ports, or says none.
##     Port is change of core or style in that commit or later one of branch.
##     Else trailer `TRAILER_PORT` stands there, as change of rule of coordination takes.
##     Port or trailer speaks for its commit and for each earlier one of branch, so delegate that
##         writes it weighs each of them.
##     So no change merges past last port, by one line that no merge conflicts on.
##   Rejected: stamp of those files in row of record, moved by hand.
##     Each branch moved one row, so each two branches conflicted there, and row proved no port.
##   Cost: check holds that port was weighed, and never that it is whole; stamp held no more.
##   Cost: port on one side of merge can cover change on other side, since git lists sides apart.
##   Cost: change that only merge commit makes passes unread, as each check here reads no merge.
##   Cost: change that later commit of branch reverts still takes trailer.
##
##   Cost: imperative mood unverified; check sees lowercase first letter and no final period.
##   Cost: sentence boundary is `.`, `!` or `?` then space then capital outside code span.
##     So abbreviation such as `No. 3` reads as two sentences.
##     STE writes such words out.
##   Cost: fix of mistake whose test already sits on `main` still needs test here, or another type.
##     Check reads one branch, never whole history.
##   Cost: `!` breaking marker accepted after scope; footers pass unchecked.
##   Cost: subjects on `main` from before cap run to 136 runes; check reads one branch, so
##     history stays.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
from std/unicode import runeLen
import ../../knoller/src/knoller
import ./[closing, domains, english, findings, layout, provenance]


type  #  Define commit and its subject as rules read them.
  Subject* = object  ## Define parsed commit subject.
    kind*: string  ## Name commit type, member of `TYPES`.
    scope*: string  ## Name project or `curator`.
    summary*: string  ## Hold lowercase imperative summary without final period.

  Commit* = object  ## Define one commit of branch as check reads it.
    subject*: string  ## Hold first line of message.
    body*: string  ## Hold message after subject, trailers included.
    paths*: seq[string]  ## List paths commit touches.
    projects*: seq[string]  ## List name of each project that its tree holds.


const  #  List words and bounds that rules on commits take.
  TYPES* = [
    "build", "chore", "ci", "docs", "feat", "fix", "perf", "refactor", "revert", "style", "test",
  ]
    ## List commit types accepted, alphabetical.
  SUBJECT_MAX* = LINE_MAX
    ## Bound width of commit subject, in runes: same limit as line of source (Article XI.1).
  FILE_RECORD* = "PROVENANCE.md"  ## Name record that travels in commit of its own.
  TERMINALS = {'.', '!', '?', ':'}
    ## List characters body line may end on: sentence end, or colon opening list.
  TRAILER_PORT = "Port: none"
    ## Spell trailer of commit that says portable charter carries nothing of its change, nor of
    ##     earlier one of branch that no port follows.


func parseSubject*(subject: string): Option[Subject] =
  ## Parse `type(scope)!?: summary`; `none` when any part breaks grammar.
  let
    open = subject.find('(')
    close = subject.find(')')
  if open <= 0 or close < open: return none(Subject)
  let
    kind = subject[0 ..< open]
    scope = subject[open + 1 ..< close]
  var rest = subject[close + 1 .. ^1]
  if rest.startsWith("!"): rest = rest[1 .. ^1]
  if not rest.startsWith(": "): return none(Subject)
  let
    summary = rest[2 .. ^1]
    is_summary = summary.len > 0 and summary[0] in {'a' .. 'z', '0' .. '9'} and
      not summary.endsWith(".")
  if kind notin TYPES or not (scope == CURATOR or scope.isNameProject) or not is_summary:
    return none(Subject)
  some(Subject(kind: kind, scope: scope, summary: summary))


func scopeRequired*(branch: string): Option[string] =
  ## Name scope every commit of branch carries.
  ##   Scope is its project on project branch, and none on curator root branch.
  ##     Rules propagation of that root branch carries each project's scope.
  let parsed = branch.parseBranch
  if parsed.isSome and parsed.get.role != Role.Curator: some(parsed.get.scope)
  else: none(string)


func checkCommits*(branch: string, subjects: openArray[string]): seq[Finding] =
  ## Report subjects outside grammar and, on project branch, scopes not its project.
  let expected = branch.scopeRequired
  # Regression rule: `test` of same scope is commit immediately before `fix` it covers.
  for i in countdown(subjects.high, 0):
    let parsed = subjects[i].parseSubject
    if parsed.isNone or parsed.get.kind != "fix": continue
    let
      before = if i < subjects.high: subjects[i + 1].parseSubject else: none(Subject)
      is_paired = before.isSome and before.get.kind == "test" and
        before.get.scope == parsed.get.scope
    if not is_paired:
      result.add finding(
        "",
        0,
        Check.FixTested,
        "Fix needs `test(" & parsed.get.scope & ")` as commit immediately before it; mistake " &
          "earns test that fails before fix (CONTRIBUTOR.md, Tests are paramount); got `" &
          subjects[i] & "`.",
      )

  for s in subjects:
    let parsed = s.parseSubject
    if parsed.isNone:
      result.add finding(
        "",
        0,
        Check.SubjectCommit,
        "Commit subject must match `type(scope): lowercase summary` without final period; got `" &
          s & "`.",
      )
    elif expected.isSome and parsed.get.scope != expected.get:
      result.add finding(
        "",
        0,
        Check.ScopeCommit,
        "Commit scope must be `" & expected.get & "`; got `" & s & "`.",
      )
    if s.runeLen > SUBJECT_MAX:
      result.add finding(
        "",
        0,
        Check.WidthSubject,
        "Commit subject exceeds " & $SUBJECT_MAX & " characters; got `" & $s.runeLen & "`.",
        expected = some("at most " & $SUBJECT_MAX),
      )


func isTrailer(line: string): bool =
  ## Decide whether line is git trailer, i.e. `Key: value` with hyphenated key.
  let colon = line.find(": ")
  colon > 0 and line[0] in {'A' .. 'Z', 'a' .. 'z'} and
    line[0 ..< colon].allCharsInSet({'A' .. 'Z', 'a' .. 'z', '0' .. '9', '-'})


func paragraphs(body: string): seq[seq[string]] =
  ## Read body as paragraphs, i.e. runs of lines that hold text.
  result = @[@[]]
  for line in body.splitLines:
    if line.strip.len == 0:
      if result[^1].len > 0: result.add @[]
    else: result[^1].add line
  if result[^1].len == 0: result.setLen(result.len - 1)


func linesTrailer*(body: string): seq[string] =
  ## Read trailer block of body, i.e. last paragraph where each line is trailer; empty where none.
  ##   `costs.nim` reaches it too.
  let read = body.paragraphs
  if read.len > 0 and read[^1].allIt(it.isTrailer): read[^1] else: @[]


func linesSentence(body: string): seq[string] =
  ## Read body lines held to XI.4: trailer block, blank, fenced and indented lines dropped.
  var paragraphs = body.paragraphs
  if body.linesTrailer.len > 0: paragraphs.setLen(paragraphs.len - 1)
  var is_fence = false
  for paragraph in paragraphs:
    for line in paragraph:
      if line.strip.startsWith("```"):
        is_fence = not is_fence
        continue
      if is_fence or line.startsWith("    "): continue
      result.add line


func checkBody*(subject, body: string): seq[Finding] =
  ## Report body line outside sentence case, or holding other than one sentence (XI.4).
  for line in body.linesSentence:
    var text = line.strip
    for marker in ["- ", "* "]:
      if text.startsWith(marker): text = text[marker.len .. ^1]
    var
      prose = ""
      is_span = false
    for c in text:
      if c == '`': is_span = not is_span
      elif not is_span: prose.add c
    let excerpt = (if text.len > 60: text[0 ..< 60] & "…" else: text)
    if text.len > 0 and text[0] notin {'A' .. 'Z', '0' .. '9', '`', '"'}:
      result.add finding(
        "",
        0,
        Check.BodyCommit,
        "Commit body is in sentence case (XI.4); got `" & excerpt & "` in `" & subject & "`.",
      )
    if text.len > 0 and text[^1] notin TERMINALS:
      result.add finding(
        "",
        0,
        Check.BodyCommit,
        "Commit body holds one sentence to line, and this one runs on (XI.4); got `" & excerpt &
          "` in `" & subject & "`.",
      )
    for k in 0 ..< prose.len - 2:
      if prose[k] in {'.', '!', '?'} and prose[k + 1] == ' ' and prose[k + 2] in {'A' .. 'Z'}:
        result.add finding(
          "",
          0,
          Check.BodyCommit,
          "Commit body holds one sentence to line (XI.4); got two in `" & excerpt & "` in `" &
            subject & "`.",
        )
        break


func checkClosingMessage*(subject, body: string): seq[Finding] =
  ## Report closing keyword before issue in message of commit, anywhere but in trailer that holds
  ##     nothing more, as `Closes: #859` (#1740).
  ##   Code reads as other text, since message is no Markdown.
  ##     Assumed: GitHub closes issue from code there too, which its pages leave open.
  let trailers = body.linesTrailer.mapIt(it.strip)
  for (phrase, issue, line) in (subject & "\n\n" & body).keywordsClosing:
    if line == phrase and line in trailers: continue
    result.add finding(
      "",
      0,
      Check.KeywordClosing,
      "Commit message holds closing keyword before issue only as trailer, as `Closes: " & issue &
        "`, since GitHub closes issue whatever sentence says; got `" & phrase & "` in `" &
        subject & "`.",
      help = "drop keyword, or put word between, as `keeps " & issue & " open`",
    )


func checkCommitRecord*(subject: string, paths: openArray[string]): seq[Finding] =
  ## Report commit touching record and code together (CONTRIBUTOR.md, Branch).
  let
    has_record = paths.anyIt(it == FILE_RECORD or it.endsWith("/" & FILE_RECORD))
    code = paths.filterIt(not it.endsWith(".md"))
  if has_record and code.len > 0:
    result.add finding(
      "",
      0,
      Check.CommitRecord,
      "Record travels in `docs` commit of its own (CONTRIBUTOR.md, Branch); got `" & code[0] &
        "` beside it in `" & subject & "`.",
    )


func isPort(path: string): bool =
  ## Decide whether path is core or style of portable charter, i.e. charter text that is no record.
  path.endsWith(".md") and DIRECTORIES_CHARTER.anyIt(path.startsWith(it & "/")) and
    path.rsplit('/', 1)[^1] notin FILES_PROJECT


func checkPorts*(commits: openArray[Commit]): seq[Finding] =
  ## Report source of portable charter that commit changes, where branch neither ports it nor says
  ##   that nothing ports (CURATOR.md, duty 1).
  ##   Commits come newest first, so port or trailer covers its own commit and each after it here.
  ##   Finding names each such source once, and rests on whole branch, so it names no path.
  var changed: seq[string]
  for c in commits:
    let is_said = c.body.linesTrailer.anyIt(it.strip == TRAILER_PORT)
    if is_said or c.paths.anyIt(it.isPort): break
    for path in c.paths:
      if path in SOURCES_PORT and path notin changed: changed.add path
  if changed.len == 0: return
  @[finding(
    "",
    0,
    Check.PortMissing,
    "Branch changes charter file that portable charter distils, and ports nothing after it; got " &
      changed.mapIt("`" & it & "`").join(", ") & ".",
    help = "port it (`curator/wayfarer/README.md`, Follow the charter), or close body of " &
      "commit with trailer `" & TRAILER_PORT & "`",
  )]


func checkScopeStanding*(branch, subject: string; projects: openArray[string]): seq[Finding] =
  ## Report scope that names no project of tree, as name that project held before move.
  ##   Projects are those of tree that subject lands in.
  ##   Project branch passes, since `checkCommits` and `checkTitle` hold it to its one scope.
  ##   Subject outside grammar passes, since both name it too.
  ##   Case as found: habit gives old name after move, and each word in lowercase passed (#1565).
  let parsed = subject.parseSubject
  if branch.scopeRequired.isSome or parsed.isNone: return
  if parsed.get.scope == CURATOR or parsed.get.scope in projects: return
  @[finding(
    "",
    0,
    Check.ScopeCommit,
    "Scope must be `curator` or name project that tree holds; got `" & subject & "`.",
    help = "take name of its folder, or `curator` where commit removes project",
  )]


func checkHistory*(branch: string, commits: openArray[Commit]): seq[Finding] =
  ## Run every commit check over branch's commits, newest first: subject, ladder, scope, body,
  ##     closing keyword, paths, port.
  result = checkCommits(branch, commits.mapIt(it.subject))
  for c in commits:
    result.add checkScopeStanding(branch, c.subject, c.projects)
    result.add checkBody(c.subject, c.body)
    result.add checkClosingMessage(c.subject, c.body)
    result.add checkCommitRecord(c.subject, c.paths)
  result.add checkPorts(commits)
