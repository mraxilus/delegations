## Report each sentence of comment that takes more than `LINES_SENTENCE_MAX` lines (VI.2).
##   Bound is on lines, and not on characters of joined text, as Architect ruled (`D1 b` of #1490).
##     Bound of `LINE_MAX` holds width of each line, which `line-width` checks (X.1).
##     So sentence of short lines passes, whatever count of its characters.
##     Two lines keep continuation rare (VI.2), since each sentence wraps once at most.
##     Text of VI.2 still bounds sentence by characters, until root curator changes it (#1493).
##   Rule has no fix, so hand splits each such sentence, as Architect ruled (`D5 b` of #1235).
##   Sentence runs over prose lines of one comment, as comment form reads them (`linesStepless`).
##     It opens at claim start.
##     It ends at line ending sentence (`isSentenceEnd`) or opening list (`:`, `…`).
##     It ends too before bullet, line shallower than its first, or line holding no prose.
##     Lines join with one space.
##     Sentence ends inside line too, at `.`, `?` or `!` outside backticks.
##       Space then follows, then capital, digit, backtick, quote or `*`.
##       Abbreviation ends none, as `e.g.` does not, and nor does reference, as `p. 55` or
##           `et al. 2023` (`ABBREVIATIONS_REFERENCE`).
##       Mark after period ends none, so range `0 .. 22` stays whole.
##   Sentence takes each line that holds part of it, so line holding two sentences counts in both.
##   Line holding code string alone counts as no line of sentence (`isCodeString`).
##     Code string is span in backticks or URL (`D1 b` of #1272).
##     So long code string on line of its own forces no report.
##     Bracket or quote around it, and mark after it, stand aside.
##   Where comments keep their own language, rule reads no sentence (`D3 a` of #1235).
##     Caller decides (`chain.nim`).
##   Rule is fast (`rules.nim`), so static pass of `curator/audit` reads it (`prose.nim` there).
##
##   Cost: claim that runs on to capitalised line of its step joins it, as comment form reads wrap.
##     So two claims read as one sentence where hand closed first with no mark.
##   Cost: mark inside line before lowercase word, as `etc. and`, ends no sentence there.
##   Cost: code in doc outside fence reads as prose, so it joins sentence of line below it.
##   Cost: code string beside word on its line counts that line.
##     Hand then moves word, or code string to line of its own.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
from std/unicode import isUpper, runeAt
import ./[outlines {.all.}, reports]


type Sentence = object  ## Define one sentence of comment: where it opens, and lines it takes.
  line: int  ## Locate line sentence opens on, zero-based.
  first: int  ## Locate byte offset on that line where sentence opens.
  count_lines: int  ## Count lines that hold part of it, each line of code string alone aside.

const  #  Give bound and help of report, and characters that open sentence inside line.
  LINES_SENTENCE_MAX = 2  ## Bound lines that one sentence takes (`D1 b` of #1490).
  HELP_SENTENCE = "split the sentence, so that each part takes at most " & $LINES_SENTENCE_MAX &
      " lines"
  MARKS_CODE_OPENING = {'"', '(', '['}  ## List marks that may open line before its code string.
  MARKS_CODE_CLOSING = {'!', '"', ')', ',', '.', ':', ';', '?', ']'}
    ## List marks that may close line after its code string.
  CHARS_SCHEME = Letters + Digits + {'+', '-', '.'}
    ## List characters of scheme of URL after its first letter (RFC 3986, 3.1).
  CHARS_OPENING = {'"', '*', '`'} + Digits
    ## List characters besides capital that open sentence after mark inside line.
  ABBREVIATIONS_REFERENCE = ["al", "cf", "eq", "fig", "p", "pp", "vs"]
    ## List abbreviations of reference whose period ends no sentence inside line, in lowercase.


func isEnding(text: string): bool =
  ## Decide whether line ends its sentence, past closing brackets and quotes.
  ##   Sentence end ends it (`isSentenceEnd`), and so do `:` and `…`, which open list.
  text.isSentenceEnd or ENDS_LISTING.anyIt(text.strip(leading = false).body.endsWith(it))


func isEndInside(text: string, at: int): bool =
  ## Decide whether mark at byte `at` of text ends sentence inside it.
  ##   Space follows it, then capital or opener (`CHARS_OPENING`), and no abbreviation ends there.
  ##   Period stands not before it, and no reference (`ABBREVIATIONS_REFERENCE`) ends there.
  if text[at] notin MARKS_SENTENCE or (at > 0 and text[at-1] == '.'): return false
  var word_first = at  # First byte of word right before mark.
  while word_first > 0 and text[word_first-1] in Letters: dec word_first
  if text[word_first..<at].toLowerAscii in ABBREVIATIONS_REFERENCE: return false
  var after = at + 1
  while after < text.len and text[after] == ' ': inc after
  if after == at + 1 or after >= text.len: return false
  (text[after] in CHARS_OPENING or text.runeAt(after).isUpper) and not text[0..at].isAbbreviated


func splitSentences(text: string): seq[(int, string)] =
  ## Split joined text at each sentence end inside it, outside backtick spans.
  ##   Each part comes with byte offset where it opens.
  let spans = text.quotes.filterIt(text[it.a] == '`')
  var first = 0
  for k in 0..<text.len:
    if spans.anyIt(k in it) or not text.isEndInside(k): continue
    result.add (first, text[first..k])
    first = k + 1
    while first < text.len and text[first] == ' ': inc first
  if first < text.len: result.add (first, text[first .. ^1])


func isCodeString(text: string): bool =
  ## Decide whether text holds code string alone, i.e. one span in backticks or one URL.
  ##   Marks before it (`MARKS_CODE_OPENING`) and after it (`MARKS_CODE_CLOSING`) stand aside.
  ##   Span opens and closes with one run of backticks, and holds no run as long inside.
  ##     So span in double backticks may hold backtick.
  ##   URL opens with its scheme: letter, then letters, digits, `+`, `-` or `.` (RFC 3986, 3.1).
  ##     So word joined before it by other mark, as `see:`, holds prose.
  ##     Cost: word glued before it with no mark, as `seehttps://`, reads as part of scheme.
  let bare = text.strip(trailing = false, chars = Whitespace + MARKS_CODE_OPENING).strip(
      leading = false, chars = Whitespace + MARKS_CODE_CLOSING)
  var run = 0  # Backticks that open span.
  while run < bare.len and bare[run] == '`': inc run
  if run > 0:
    if bare.len <= 2 * run or not bare.endsWith('`'.repeat(run)): return false
    let inside = bare[run ..< ^run]
    return not inside.endsWith('`') and '`'.repeat(run) notin inside
  let scheme = bare.find("://")
  scheme > 0 and bare[0] in Letters and bare[1..<scheme].allIt(it in CHARS_SCHEME) and
      not bare.anyIt(it in Whitespace)


func sentences(c: Comment): seq[Sentence] =
  ## Read each sentence of comment, over its prose lines (`linesStepless` of `outlines.nim`).
  let stepless = c.linesStepless
  var
    runs: seq[seq[int]]
    current: seq[int]  # Lines of run read so far, by index in comment.

  # Group prose lines into runs, each from claim start to line that ends its sentence.
  for i, l in c.lines:
    let is_apart = stepless[i] or l.text.isBullet or
        (current.len > 0 and l.step < c.lines[current[0]].step)
    if is_apart and current.len > 0:
      runs.add current
      current = @[]
    if stepless[i]: continue
    current.add i
    if l.text.isEnding:
      runs.add current
      current = @[]
  if current.len > 0: runs.add current

  # Join lines of each run, then split it at each sentence end inside, placed on its line.
  for run in runs:
    var
      text = ""
      starts: seq[int]  # Byte offset in `text` where each line of run opens.
      skips: seq[int]  # Bytes of bullet marker each line of run opens with, none past first.
      code_alone: seq[bool]  # Whether each line of run holds code string alone.
    for i in run:
      let
        text_line = c.lines[i].text.strip(leading = false)
        skip = if i == run[0]: text_line.opening else: 0
      if text.len > 0: text.add ' '
      starts.add text.len
      skips.add skip
      code_alone.add text_line[skip..^1].isCodeString
      text.add text_line[skip..^1]
    for (first, part) in text.splitSentences:
      var (k, last) = (starts.high, starts.high)
      while starts[k] > first: dec k
      while starts[last] > first + part.len - 1: dec last
      let l = c.lines[run[k]]
      result.add Sentence(
        line: l.line,
        first: l.marker + l.width + l.step + skips[k] + first - starts[k],
        count_lines: code_alone[k..last].count(false),
      )


func checkSentences*(path, source: string): seq[Report] =
  ## Report each sentence of comment taking more than `LINES_SENTENCE_MAX` lines.
  let given = source.split('\n')
  for c in source.comments:
    for s in c.sentences:
      if s.count_lines <= LINES_SENTENCE_MAX: continue
      let (column, span) = given[s.line].placed(s.first, given[s.line].len)
      result.add initReport(
        path,
        s.line + 1,
        Rule.WidthSentence,
        "Sentence of comment exceeds " & $LINES_SENTENCE_MAX & " lines; got `" & $s.count_lines &
        "`.",
        expected = some("at most " & $LINES_SENTENCE_MAX),
        help = HELP_SENTENCE,
        column = column,
        span = span,
      )
