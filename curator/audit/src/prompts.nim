## Hold opening prompts to CURATOR.md duty 10: short, and rules rather than diary.
##   Prompt is pasted into every delegate's first message, so every paragraph is read on every
##       start.
##   Two forms are checked:
##     Size, against `BYTES_PROMPT`.
##     Diary references, i.e. date, `#N`, `issue N`, `pull request N` or `run N` in prose.
##       Incident belongs in audit record or log, and rule alone belongs here (duty 10).
##   Code spans and fences pass, so carried-list example naming `#140` stays legal.
##   File of each role holds reading order of its role under `HEADING_READ`.
##     `start` prints that section from there, so list lives once.
##   File lacking heading is finding, since `start` would print empty list and nothing else would
##       see it.
##   `SECTIONS_PROCESS` names heading in CONTRIBUTOR.md alone, as it lists rules documents only.
##   `CLAUDE.md` imports `CONSTITUTION.md` into start of each delegate and subagent.
##     So it holds cap of its own, `BYTES_CONSTITUTION` (`D3 a` of #1192).
##   No size is right in advance, so cap is ratchet.
##     Pull request that grows constitution past it raises it, and says what new text is for.
##   `BYTES_CEILING` bounds each raise at fifth of window Architect ruled, in bytes at ratio
##       measured.
##   Raise past nine tenths of ceiling measures ratio again.
##     Nine tenths is delegate's reading of `near` in ruling, which Architect may move.
##
##   Cost: article numbers such as `II.9` and duty numbers pass by shape, and so does `2026` alone.
##     Only whole date is diary here.
##   Cost: ratio holds one text, constitution at `adc7b2f2`.
##     Four requests without import spread over 1,652 tokens.
##     So tokens measured carry error near 5%.
##   Cost: ratio moves with text and with tokenizer of model, so ceiling drifts until next measure.
##   Cost: window is intended as smallest one delegate runs on.
##     Larger window leaves more room than ceiling grants.
##   Cost: cap leaves 246 bytes over `82003253`, so nearly each growth raises it.
##   Cost: share counts constitution alone, and not `AGENTS.md` that `CLAUDE.md` imports beside it.

{.experimental: "strictFuncs".}

import std/[options, strutils]
import ./[findings, markdown, provenance, record]


const  #  Name files that open delegates, limits each is held to, and inputs of those limits.
  PATHS_PROMPT* = ["AGENTS.md", "CONTRIBUTOR.md", "COORDINATOR.md", "CURATOR.md"]
    ## Name files that open new delegates: entry file each harness reads first, and each role file.
  PATHS_ROLE* = ["CONTRIBUTOR.md", "COORDINATOR.md", "CURATOR.md"]
    ## Name files of roles, each holding reading order of its role under `HEADING_READ`.
  HEADING_READ* = "## Read first, in this order"
    ## Open reading order of each role file; `start` prints that section from there.
  BYTES_PROMPT* = 40_000
    ## Bound bytes prompt may hold; ceiling guards runaway growth, never trims by length alone.
    ##   Number is Architect's.
  WORDS_DIARY* = ["issue", "issues", "pull request", "pull requests", "run", "runs"]
    ## Name words that, followed by number, name one incident rather than rule.
  PATH_CONSTITUTION* = "CONSTITUTION.md"
    ## Name constitution, which `CLAUDE.md` imports into start of each delegate and subagent.
  BYTES_CONSTITUTION* = 60_000
    ## Bound bytes constitution may hold, as ratchet that pull request growing it raises.
    ##   Started at 54,606 bytes of `6acbb418`, rounded up to next thousand.
    ##   Raised to 60,000 for rule of identifiers in IV.2 (#1454), as Architect asked.
  TOKENS_WINDOW = 200_000
    ## Count tokens of window Architect ruled; intended as smallest window delegate runs on.
  PERCENT_CEILING = 20
    ## Bound share of that window constitution may take, as Architect ruled.
  (BYTES_MEASURED, TOKENS_MEASURED) = (54_422, 18_889)
    ## Count bytes of constitution at `adc7b2f2`, and tokens import of it added to first request.
    ##   Measured on 2026-12-06 from transcripts of subagents.
    ##     Tokens are request with import, less mean of four requests without.
  BYTES_CEILING* = TOKENS_WINDOW * PERCENT_CEILING div 100 * BYTES_MEASURED div TOKENS_MEASURED
    ## Bound each raise of `BYTES_CONSTITUTION`: 115,245 bytes at ratio measured.
    ##   Raise past nine tenths of it, 103,720 bytes, measures ratio again (`isRatioCurrent`).


func isRatioCurrent*(cap, ceiling, measured: int): bool =
  ## Decide whether ratio measured still serves cap of constitution.
  ##   It serves cap up to nine tenths of ceiling.
  ##   Past that, only ratio measured on text within tenth of cap serves.
  ##     Ruling asks new measure near ceiling.
  cap * 10 <= ceiling * 9 or measured * 10 >= cap * 9


# Hold cap under ceiling, and cap near ceiling to ratio measured near cap, as Architect ruled.
#   Ceiling moves only by ruling that moves `PERCENT_CEILING` or `TOKENS_WINDOW`, or by new measure.
static:
  doAssert BYTES_CONSTITUTION <= BYTES_CEILING,
    "Cap of constitution passes ceiling `" & $BYTES_CEILING & "`; got `" & $BYTES_CONSTITUTION &
      "` for `BYTES_CONSTITUTION`."
  doAssert isRatioCurrent(BYTES_CONSTITUTION, BYTES_CEILING, BYTES_MEASURED),
    "Cap past nine tenths of ceiling takes ratio measured within tenth of it; got `" &
      $BYTES_MEASURED & "` for `BYTES_MEASURED`."


func withoutSpans(line: string): string =
  ## Clear backticked spans, so example in code passes.
  var is_inside = false
  for c in line:
    if c == '`': is_inside = not is_inside
    result.add(if is_inside or c == '`': ' ' else: c)


func referenceDiary*(line: string): string =
  ## Read first diary reference line carries outside code; empty when none.
  let text = line.withoutSpans
  if text.isDated:
    for i in 0 .. text.len - 10:
      if text[i ..< i + 10].isDateIso: return text[i ..< i + 10]
  for i, c in text:
    if c == '#' and i + 1 < text.len and text[i + 1] in Digits:
      var j = i + 1
      while j < text.len and text[j] in Digits: inc j
      return text[i ..< j]
  let lower = text.toLowerAscii
  for word in WORDS_DIARY:
    var at = lower.find(word & " ")
    while at >= 0:
      let
        after = at + word.len + 1
        is_bounded = at == 0 or lower[at - 1] notin Letters
      if is_bounded and after < text.len and text[after] in Digits:
        var j = after
        while j < text.len and text[j] in Digits: inc j
        return text[at ..< j]
      at = lower.find(word & " ", at + 1)
  ""


func checkDiary(path, source: string): seq[Finding] =
  ## Report prose line of prompt naming date, issue, pull request or run.
  let lines = source.fencedOut.splitLines
  for i, line in lines:
    let found = line.referenceDiary
    if found.len > 0:
      result.add finding(
        path,
        i + 1,
        Check.IncidentPrompt,
        "Prompt names incident (duty 10); got `" & found & "`.",
        help = "state rule and its cost here, and leave incident to record or log",
      )


func checkSizePrompt(path, source: string): seq[Finding] =
  ## Report prompt over `BYTES_PROMPT`.
  if source.len > BYTES_PROMPT:
    result.add finding(
      path, 0,
      Check.SizePrompt,
      "Prompt over " & $BYTES_PROMPT & " bytes (duty 10); got `" & $source.len & "`.",
      expected = some("at most " & $BYTES_PROMPT),
      help = "prune before adding",
    )


func checkSizeConstitution*(path, source: string): seq[Finding] =
  ## Report constitution over `BYTES_CONSTITUTION`, cap that pull request growing it raises.
  if source.len <= BYTES_CONSTITUTION: return
  result.add finding(
    path,
    0,
    Check.SizeConstitution,
    "Constitution over " & $BYTES_CONSTITUTION & " bytes (duty 10); got `" & $source.len & "`.",
    expected = some("at most " & $BYTES_CONSTITUTION),
    help = "prune, or raise `BYTES_CONSTITUTION` in `prompts.nim` and say what new text buys",
  )


func checkHeadingRead(path, source: string): seq[Finding] =
  ## Report file of role lacking `HEADING_READ`, which `start` prints as reading order of role.
  ##   Heading is read through `sections`, so heading that fence quotes opens nothing.
  if path notin PATHS_ROLE: return
  for part in source.sections:
    if part.heading == HEADING_READ: return
  result.add finding(
    path,
    0,
    Check.HeadingRead,
    "Reading order of role that `start` prints is absent; got `" & HEADING_READ & "`.",
    help = "restore its heading, or rename `HEADING_READ` in `prompts.nim`",
  )


func checkPrompt*(path, source: string): seq[Finding] =
  ## Run each prompt check over one prompt: diary, size, and heading of reading order of role.
  result = checkDiary(path, source)
  result.add checkSizePrompt(path, source)
  result.add checkHeadingRead(path, source)
