## Hold closing keywords, i.e. words before issue that GitHub reads as order to close it on merge.
##   GitHub reads them in body of pull request and in message of commit, in any sentence, negated or
##       not.
##     So "does not close #859" closes #859, as body of #860 did.
##     Subject of commit "mark gap until ricysoho fixes #1635" closed #1635 too (#1740).
##   Keyword passes only on line that holds it and its issue alone, as author means it there.
##   Two readers stand below, since body is Markdown and message of commit is plain text.
##     Title of pull request reads as message, since squash merge takes it as subject.
##   Cost: reader follows form that GitHub documents, and no test drives GitHub itself.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
import ./[findings, markdown]


const  #  List words and openings that GitHub reads as order to close issue.
  KEYWORDS_CLOSING = [
    "resolves", "resolved", "resolve", "closes", "closed", "close", "fixes", "fixed", "fix",
  ]
    ## List words GitHub reads before issue as order to close it on merge.
    ##   GitHub reads them in any case and any sentence, negated or not.
    ##   Longest comes first, so `closes` is never read as `close`.
  OPENINGS_ISSUE = ["https://github.com/", "http://github.com/"]
    ## List openings of issue URL GitHub reads after closing keyword, before
    ##   `<owner>/<repo>/issues/<N>`.
  CHARS_SLUG = IdentChars + {'.', '-'}  ## Spell owner or repository name.


func stopIssue(text: string, at: int): Option[int] =
  ## Read issue reference opening at `at` of text: `#N`, `<owner>/<repo>#N`, or issue URL.
  ##   Return index past it; none where none opens there, or word character runs on after `N`.
  var i = at
  for opening in OPENINGS_ISSUE:
    if text.continuesWith(opening, at):
      i = at + opening.len
      for part in 0 .. 1:
        let start = i
        while i < text.len and text[i] in CHARS_SLUG: inc i
        if i == start or i >= text.len or text[i] != '/': return none(int)
        inc i
      if not text.continuesWith("issues/", i): return none(int)
      i += "issues/".len
  if i == at:
    while i < text.len and text[i] in CHARS_SLUG: inc i
    if i > at:
      if i >= text.len or text[i] != '/': return none(int)
      inc i
      let start = i
      while i < text.len and text[i] in CHARS_SLUG: inc i
      if i == start: return none(int)
    if i >= text.len or text[i] != '#': return none(int)
    inc i
  let start = i
  while i < text.len and text[i] in Digits: inc i
  if i == start or (i < text.len and text[i] in IdentChars): none(int) else: some(i)


iterator phrasesClosing(text: string): tuple[start, issue, stop: int] =
  ## Yield span of each closing keyword of text with issue after it, as GitHub reads them:
  ##   keyword as whole word in any case, optional colon, whitespace across line break, issue.
  var i = 0
  while i < text.len:
    var
      issue = i  # Read only where `stop` holds index.
      stop: Option[int]
    if text[i] in Letters and (i == 0 or text[i - 1] notin IdentChars):
      for keyword in KEYWORDS_CLOSING:
        var j = i + keyword.len
        if j > text.len or text[i ..< j].toLowerAscii != keyword: continue
        if j < text.len and text[j] in IdentChars: continue
        if j < text.len and text[j] == ':': inc j
        while j < text.len and text[j] in Whitespace: inc j
        if j > i + keyword.len: (issue, stop) = (j, text.stopIssue(j))
        break
    if stop.isNone: inc i
    else:
      yield (i, issue, stop.get)
      i = stop.get


iterator phrasesLoose(text: string): tuple[phrase, issue: string] =
  ## Yield each closing keyword with its issue whose line holds more than both.
  for (start, at, stop) in text.phrasesClosing:
    let
      phrase = text[start ..< stop]
      opening = text.rfind('\n', last = start) + 1
    var closing = text.find('\n', stop)
    if closing < 0: closing = text.len
    if '\n' notin phrase and text[opening ..< closing].strip == phrase: continue
    yield (phrase.splitWhitespace.join(" "), text[at ..< stop])


func checkClosing*(body: string): seq[Finding] =
  ## Report closing keyword before issue in body of post, anywhere but on line whose whole text it
  ##     is, as `Closes #859`.
  ##   Code spans and fenced code close nothing.
  let text = body.fencedOut.splitLines.mapIt(it.blankSpansCode).join("\n")
  for (phrase, issue) in text.phrasesLoose:
    result.add finding(
      "",
      0,
      Check.KeywordClosing,
      "Body holds closing keyword before issue only on line of its own, as `Closes " & issue &
        "`, since GitHub closes issue whatever sentence says; got `" & phrase & "`.",
      help = "drop keyword, or put issue first, as `" & issue & " stays open`",
    )


func checkClosingMessage*(subject: string, body = ""): seq[Finding] =
  ## Report closing keyword before issue in message of commit, anywhere but in trailer, as
  ##     `Closes: #859` (#1740).
  ##   Line that holds keyword and issue alone passes here, and XI.4 takes it in trailers alone.
  ##   Code span reads as other text, since message is no Markdown.
  ##     Assumed: GitHub closes issue from code span there too, which its pages leave open.
  for (phrase, issue) in (subject & "\n\n" & body).phrasesLoose:
    result.add finding(
      "",
      0,
      Check.KeywordClosing,
      "Commit message holds closing keyword before issue only as trailer, as `Closes: " & issue &
        "`, since GitHub closes issue whatever sentence says; got `" & phrase & "` in `" &
        subject & "`.",
      help = "drop keyword, or put issue first, as `" & issue & " stays open`",
    )
