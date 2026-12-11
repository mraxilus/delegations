## Report each sentence of comment whose text passes `LINE_MAX` characters (VI.2).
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
##   Length counts runes of joined text; marker of comment, step and bullet marker stand aside.
##   Sentence passes where it fits once its longest code string is removed (`D1 b` of #1272).
##     Code string is span in backticks or URL.
##     So one code string may make sentence long, as one token may make line wide (`form.nim`).
##   Where comments keep their own language, rule reads no sentence (`D3 a` of #1235).
##     Caller decides (`chain.nim`).
##   Rule is experimental (`rules.nim`), so it gates no push.
##     Curator projects and `koch.nim` still hold long sentences, which hand splits first.
##
##   Cost: claim that runs on to capitalised line of its step joins it, as comment form reads wrap.
##     So two claims read as one sentence where hand closed first with no mark.
##   Cost: mark inside line before lowercase word, as `etc. and`, ends no sentence there.
##   Cost: code in doc outside fence reads as prose, so it joins sentence of line below it.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
from std/unicode import isUpper, runeAt, runeLen
import ./[claims, form, outlines {.all.}, reports]


type Sentence = object  ## Define one sentence of comment: where it opens, and its joined text.
  line: int  ## Locate line sentence opens on, zero-based.
  first: int  ## Locate byte offset on that line where sentence opens.
  text: string  ## Hold text of its lines, joined with one space.

const  #  Give help of report, and characters that open sentence inside line.
  HELP_SENTENCE = "split the sentence, so that each part fits in " & $LINE_MAX & " characters"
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


func widthCode(text: string): int =
  ## Count runes of longest code string of text, i.e. span in backticks or URL; `0` where none.
  for span in text.quotes:
    if text[span.a] == '`': result = max(result, text[span].runeLen)
  for token in text.splitWhitespace:
    if "://" in token: result = max(result, token.runeLen)


func sentences(c: Comment): seq[Sentence] =
  ## Read each sentence of comment, over its prose lines (`linesStepless` of `claims.nim`).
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
    for i in run:
      let
        text_line = c.lines[i].text.strip(leading = false)
        skip = if i == run[0]: text_line.opening else: 0
      if text.len > 0: text.add ' '
      starts.add text.len
      skips.add skip
      text.add text_line[skip..^1]
    for (first, part) in text.splitSentences:
      var k = starts.high
      while starts[k] > first: dec k
      let l = c.lines[run[k]]
      result.add Sentence(
        line: l.line,
        first: l.marker + l.width + l.step + skips[k] + first - starts[k],
        text: part,
      )


func checkSentences*(path, source: string): seq[Report] =
  ## Report each sentence of comment that passes `LINE_MAX` runes without its longest code string.
  let given = source.split('\n')
  for c in source.comments:
    for s in c.sentences:
      let width = s.text.runeLen
      if width <= LINE_MAX or width - s.text.widthCode <= LINE_MAX: continue
      let (column, span) = given[s.line].placed(s.first, given[s.line].len)
      result.add initReport(
        path,
        s.line + 1,
        Rule.WidthSentence,
        "Sentence of comment exceeds " & $LINE_MAX & " characters; got `" & $width & "`.",
        expected = some("at most " & $LINE_MAX),
        help = HELP_SENTENCE,
        column = column,
        span = span,
      )
