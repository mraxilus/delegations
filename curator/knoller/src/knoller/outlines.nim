## Read each comment of Nim source as hanging outline (Article VI.2), and doc's summary (VI.1).
##   Enforce both, and fix outline (`koch fix`).
##   Comment is one of these:
##     - doc as lexer joins it (`scanComment` of `compiler/lexer.nim`).
##       It is `##` line and each next line opening with `##`, at any column.
##     - run of own-line `#` lines at one column;
##     - trailing `#` comment alone.
##   Block comment, fence marker and shebang (`#!`) are none.
##   `#` comment whose first line opens `#` and two spaces is doc Nim reads not (`Unread`; VI.9,
##       D1 b of #1020).
##     Its outline and summary read as doc's, and it is no commented code.
##     Run of `#` lines keeps kind of its first line, so line at step two below `#func` stays code.
##     Text after that mark that reads as code (`isCode`) is commented code, as in other `#`
##         comment.
##       So it keeps its form (`isDocUnread`).
##       `claims.nim` and `stages.nim` read it so.
##   Step of line: spaces between its marker and its text.
##     Text of line starts past its step, leading tag as `TODO:`, `Cost:` or `Rejected:` included.
##       Architect ruled so on #1020.
##   Parent of line: nearest line above it in its comment at smaller step that opens its sentence.
##     Nuance stands two spaces past where text of its parent starts (VI.2).
##     So line below `# TODO: Implement …` stands two spaces past where `TODO:` starts.
##   Continuation of sentence stands four spaces past where text of its first line starts (VI.2).
##     So eye tells it from nuance (VI.2, D1 of #1235).
##     It is parent of no line.
##     Line right below line of sentence that runs on may continue it (`isContinuation`).
##       It may do so at step of first line of that sentence too, since claim opens with capital
##           (VI.10).
##       Line in lowercase there continues sentence, and fix moves it four spaces deeper.
##     Line there that opens with capital of any script (`isCapital`) continues sentence or opens
##         claim.
##       Hand alone tells which (`isAmbiguous`, `D1 b` of #1280).
##       It is reported, and fix keeps it as sibling of first line of its sentence, which it moves
##           with.
##     Cost: continuation at nuance's step below `:` or `…` reads as nuance, and does not move.
##       That holds only where it opens with no lowercase.
##     Cost: sentence that closes inside emphasis or backtick span reads as one that runs on.
##   Where comments keep their own language, caller says so (`should_read_sentences` false).
##     There indent alone decides, as Architect ruled (`D3 a` of #1235).
##       Line four spaces past text of first line of sentence continues it.
##       Line two spaces past is nuance.
##     Knoller reads no end or capital there, and learns no grammar of any language.
##     Caller holds list of such files, as it holds mode of articles (`chain.nim`).
##     Doc there holds one summary line still (VI.1).
##       So line at step of summary in first paragraph is reported.
##       Indent alone tells no nuance from continuation, so hand places it.
##   Line holds no step where it is table row (`|`), diagram, or code between fences of three
##       backticks.
##     Blank line holds none.
##     Diagram stands one item each side of each arrow `->`, outside backticks (`isDiagram`).
##       So arrow that prose quotes or writes marks none.
##     Commented code holds no step either, as comment form reads it (`linesCode`).
##       It is whole `#` comment whose first line stands at even step or reads as code (`isCode`).
##       It is also `#` line that reads as code and continues no claim, so prose may open comment.
##       So `# TODO: …` above code holds outline, and code below it holds none (#1475).
##     Command call reads as code, as `echo &"…"` or `check |⊘𝐦` do (`isCommand`).
##       It is name in lowercase and one space, then `&`, `$` or `|` glued to operand, or `@[`.
##       It is also such name before quote whose literal closes line, as `echo "x"`.
##       Other operator, and quote that text follows, open prose, as `see "x" for y` does.
##   Run of backticks closes at next run of its length, as CommonMark reads it (`quotes`).
##     So ``# Used in `x.nim`.`` is one span.
##   Span that line leaves open runs on to next line of its paragraph (`runOpen`, `isClosingSpan`).
##     It runs on only where later line of that paragraph closes run.
##     So path in backticks may wrap.
##   Doc holds one summary line (VI.1).
##     In first paragraph, claim at summary step is second summary in these places (#1221):
##       - after line that closes sentence;
##       - after `:` or `…`.
##     Second summary moves two spaces past summary's sentence (#1221).
##     Summary that ends its sentence never runs on (#1221).
##     Other line there below sentence that runs on and is not summary's stays for hand.
##       It stays since move would leave it at step of that sentence, where it may continue it.
##     Capital beside first line of such sentence moves with it, as its sibling.
##     Summary whose sentence runs on at its own step reports so.
##     Fix moves line that continues it four spaces deeper.
##     Line there that opens with capital stays for hand, since hand alone knows where summary ends.
##     Paragraph after blank `##` line takes lines at summary step, as header of module does.
##   Generated doc: string literal passed as argument `docs`, by name.
##     Its first line is its summary, which ends in period, or wraps four spaces deeper to line that
##         does.
##     Else it stays for hand, since fix of string changes its value.
##   Fixer sets each line two or four spaces past where text of its parent starts.
##     It counts from parent as it stands once moved, so lines below moved line move with it.
##     Comment whose move would widen line past `LINE_MAX` stays for hand, whole.
##     Checks and fixer share one reading (`outline`), so rule is written once (Article II.1).
##     `claims.nim` reads comments as `comments` gives them.
##     It reads end of sentence as `isSentenceEnd` reads it.
##       End is closing mark past closing bracket or quote, never `e.g.` or `i.e.`.
##
##   Rejected: nuance past tag, as rule 3 of #443 read it.
##     It is rejected since nuance then hung off width of tag, and Architect wants one step under
##         any line.
##   Cost: generated doc passed by place, not by name, is unread; so is its outline past summary.
##   Cost: line of table, diagram or code stays where its parent moves.
##   Cost: double-quoted text that wraps reads as prose on each of its lines (#1310).
##     So path or name in it takes backticks there.
##   Cost: two marks of inch on one line pair as quote, so text between them reads as quote.
##   Cost: quote shields no backtick, so lone backtick in quotes opens run, as one outside does.
##   Cost: run of backticks that no line of its paragraph closes masks rest of its own line.
##     CommonMark reads such run as literal backticks.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]
from std/unicode import isUpper, runeAt
import ./[form, reports, tokens]


type  #  Define comment, and what its outline reports.
  KindComment* {.pure.} = enum  ## Define kind of comment, which decides how its outline reads.
    Doc  ## Mark `##` doc, as lexer joins it.
    Unread
      ## Mark doc Nim reads not: `#` comment whose first line opens `#` and two spaces (VI.9).
      ##   It counts only where its text reads as no code (`isDocUnread`).
    Plain  ## Mark `#` comment: run of own-line lines at one column, or trailing comment alone.

  LineComment* = object  ## Define one line of comment, as outline reads it.
    line*: int  ## Locate line of comment, zero-based.
    marker*: int  ## Locate comment's first `#` on its line by byte offset.
    width*: int  ## Count bytes of marker: one for `#`, two for `##`.
    step*: int  ## Count spaces between marker and text.
    text*: string  ## Hold text after marker and its spaces.
    is_trailing*: bool  ## Tell whether comment trails code on its line.

  Comment* = object  ## Define one comment by its kind and lines.
    kind*: KindComment
    lines*: seq[LineComment]

  Outline = object  ## Define what outline of one comment reports, and step fix gives each line.
    found: seq[Report]  ## List finding of each line off its step, and of summary; path left empty.
    fixable: seq[bool]  ## Tell whether fix clears each finding.
    steps: seq[int]  ## Step each line of comment takes once fixed.

  Reading = object
    ## Define what comment form reads of each line of one comment, read once.
    ##   `claims.nim` reaches its fields.
    code*: seq[bool]  ## Tell whether line holds commented code (`linesCode`).
    held*: seq[bool]  ## Tell whether fix of line stays for hand (`linesHeld`).
    runs*: seq[int]  ## Count backticks of span line opens inside (`linesRun`).
    stepless*: seq[bool]  ## Tell whether line holds no prose: no step, aligned column or code.


const  #  List marks that end sentence or claim, and steps of outline.
  MARKS_SENTENCE = {'!', '.', '?'}
    ## Mark end of sentence (VIII.2 asks question as one); `sentences.nim` reaches it too.
  CHARS_CLOSER = {'"', '\'', ')', ']', '}'}
    ## List characters past which closing mark stands; `claims.nim` reaches it too.
  MARKS_CLOSING = {'!', '.', ':', '?'}
    ## Mark end of claim (VIII.2 asks question as one).
  MARKS_RULE = {'=', '-', '~', '^', '*', '+', '#', '_'}
    ## List marks that draw rule of reStructuredText, as line under title does.
  MARKS_LISTED = {',', ';'}
    ## Mark end of bullet before bullet, as VIII writes it.
  ABBREVIATIONS_INLINE = ["e.g.", "i.e."]  ## List abbreviations whose period closes no sentence.
  STEP_NUANCE = 2  ## Count spaces nuance stands past where text of its parent starts (VI.2).
  STEP_WRAP = 4
    ## Count spaces continuation of sentence stands past text of its first line (VI.2).
    ##   So eye tells it from nuance (VI.2, D1 of #1235).
  ENDS_LISTING = [":", "…"]
    ## List ends of line after which claim may open, as list does; `sentences.nim` reaches it too.
  OPERATORS_CODE = [" != ", " &= ", " *= ", " += ", " -= ", " /= ", " = ", " == ", " =~ "]
    ## List operators between spaces that make `#` line code, where name or bracket stands before.
  MARKS_COMMAND = {'$', '&', '|'}
    ## List prefix operators that open operand of command call, as `echo &"…"` (`isCommand`).
  CHARS_NAMING = {
    '!', '$', '%', '&', '*', '+', '-', '/', '<', '=', '>', '?', '@', '\\', '^', '|', '~'
  }
    ## List characters of operator name or export marker.
    ##   So `(` or `[` glued after one opens call or signature, as `<=(` and `toggle*(` do.


func body(text: string): string =
  ## Cut closing brackets and quotes from end of text, past which closing mark stands.
  ##   `claims.nim` and `sentences.nim` reach it too.
  text.strip(leading = false, chars = CHARS_CLOSER)


func isAbbreviated(text: string): bool =
  ## Decide whether text ends on abbreviation whose period closes no sentence.
  ##   `claims.nim` and `sentences.nim` reach it too.
  let lower = text.body.toLowerAscii
  ABBREVIATIONS_INLINE.anyIt(lower == it or lower.endsWith(" " & it) or lower.endsWith("(" & it))


func isSentenceEnd(text: string): bool =
  ## Decide whether text ends sentence, past closing brackets and quotes and on no abbreviation.
  ##   So line below it is new claim.
  ##   `claims.nim` reaches it too, so both read one end.
  ##   Sentence lines reaches it too (`sentences.nim`).
  let
    stripped = text.strip(leading = false)
    body = stripped.body
  body.len > 0 and body[^1] in MARKS_SENTENCE and not stripped.isAbbreviated


func opening(text: string): int =
  ## Read byte offset where claim of text opens, past bullet marker; `0` where none stands.
  ##   Sentence lines reaches it too (`sentences.nim`).
  if text.startsWith("- ") or text.startsWith("* "): return 2
  var k = 0
  while k < text.len and text[k] in Digits: inc k
  if k > 0 and k + 1 < text.len and text[k] in {')', '.'} and text[k+1] == ' ': return k + 2


func isBullet(text: string): bool =
  ## Decide whether text opens with bullet marker, as `- ` or `1. `.
  ##   `claims.nim` and `sentences.nim` reach it too.
  text.opening > 0


func isCapital(text: string): bool =
  ## Decide whether text opens with capital letter of any script, as claim does (VI.10).
  text.len > 0 and text.runeAt(0).isUpper


func isContinuation(l, head, above: LineComment; should_read_sentences: bool): bool =
  ## Decide whether line continues sentence that `head` opens, right below `above`, its last line
  ##     so far.
  ##   Where comments keep their own language, indent alone decides (`should_read_sentences`
  ##       false).
  ##     Line four spaces past text of `head` continues, and no other line does.
  ##     It is so since knoller reads no grammar there, as Architect ruled (`D3 a` of #1235).
  ##   Else sentence that `above` ends, bullet and line shallower than `head` continue none.
  ##     Line four spaces past text of `head` continues, as hand wrote it.
  ##     At other step, text decides: lowercase continues (VI.2), since claim opens with capital
  ##         (VI.10).
  ##       So does each other opening below line that ends in no `:` or `…`.
  ##       Claim may open after those ends, as list does.
  ##       Capital at step of `head` continues none, and `isAmbiguous` reports it for hand.
  let depth = l.step - head.step
  if not should_read_sentences: return depth == STEP_WRAP
  if above.text.isSentenceEnd or l.text.isBullet or depth < 0: return false
  if depth == STEP_WRAP or l.text[0] in {'a'..'z'}: return true
  if depth == 0 and l.text.isCapital: return false
  not ENDS_LISTING.anyIt(above.text.endsWith(it))


func isAmbiguous(l, head, above: LineComment): bool =
  ## Decide whether line opens with capital at step of `head`, right below `above`.
  ##   Line counts only where sentence of `above` runs on.
  ##   Such line continues that sentence or opens claim, and hand alone tells which.
  ##   Line below `:` or `…` opens claim, as list does, so it is none (`D1 b` of #1280).
  l.step == head.step and l.text.isCapital and not above.text.isSentenceEnd and
      not ENDS_LISTING.anyIt(above.text.endsWith(it))


func runAt(text: string, at: int): int =
  ## Count backticks of run that opens at byte offset.
  while at + result < text.len and text[at + result] == '`': inc result


func closer(text: string, at, run: int): Option[int] =
  ## Locate first run of `run` backticks at or past byte offset `at`; none where text holds none.
  var k = at
  while k < text.len:
    if text[k] != '`':
      inc k
      continue
    let width = text.runAt(k)
    if width == run: return some(k)
    k += width
  none(int)


func scanQuotes(text: string, run: int): (seq[Slice[int]], int) =
  ## Read byte span of each backtick span and double-quoted text of text, marks included.
  ##   Read backticks of span it leaves open at its end too.
  ##   Text opens inside span of `run` backticks where `run` exceeds `0`.
  ##   Backtick spans read before quotes, by analogy with CommonMark 0.31.2, section 6.1.
  ##     It ranks code span over each of its inline marks but HTML tag and autolink.
  ##     It has no mark of quote, so rank over quote is choice of knoller, not rule of it.
  var
    spans: seq[Slice[int]]
    run_open = 0
    k = 0

  # Read each backtick span, whatever quotes stand around or inside it.
  if run > 0:
    let close = text.closer(0, run)
    if close.isNone: return (@[0 .. text.high], run)
    spans.add 0 .. close.get + run - 1
    k = close.get + run
  while k < text.len:
    if text[k] != '`':
      inc k
      continue
    let
      width = text.runAt(k)
      close = text.closer(k + width, width)
    if close.isNone:
      spans.add k..text.high
      run_open = width
      break
    spans.add k .. close.get + width - 1
    k = close.get + width

  # Pair double quotes outside each backtick span, in order, so last with no pair opens none.
  var marks: seq[int]
  for i in 0..<text.len:
    if text[i] == '"' and not spans.anyIt(i in it): marks.add i
  for i in countup(0, marks.len - 2, 2): spans.add marks[i]..marks[i+1]

  # Order spans by start, so carried span stands first, where pairs joined them last.
  if marks.len > 1: spans.sort(func (x, y: Slice[int]): int = cmp(x.a, y.a))
  (spans, run_open)


func quotes*(text: string, run = 0): seq[Slice[int]] =
  ## Read byte span of each backtick span and double-quoted text of text, marks included.
  ##   Run of backticks closes at next run of its length, and one left open runs to end of text.
  ##   Double quotes pair in order outside each backtick span (#1310).
  ##     Last with no pair, as mark of inch, opens no span.
  ##     Quoted text may hold backtick span, and list holds both, so spans may overlap.
  ##   List runs by start, so span carried from line above stands first.
  ##   Text opens inside span of `run` backticks, which line above leaves open (`runOpen`).
  text.scanQuotes(run)[0]


func runOpen*(text: string, run = 0): int =
  ## Count backticks of span text leaves open at its end, which next line opens inside.
  ##   `0` where none stands.
  ##   Text opens inside span of `run` backticks, as `quotes` reads it.
  text.scanQuotes(run)[1]


func isClosingSpan*(text: string, run: int): bool =
  ## Decide whether text holds run of `run` backticks, which closes span line above leaves open.
  text.closer(0, run).isSome


func isCommand(text: string): bool =
  ## Decide whether text opens with command call, as `echo &"…"` or `check |⊘𝐦` do (#1475).
  ##   Call is name in lowercase and one space, then one of these:
  ##     - `&`, `$` or `|` glued to operand, which is no operator, digit or space;
  ##     - `@[`, which opens sequence;
  ##     - quote whose literal closes line, as `echo "x"`.
  ##   Other operator opens prose, as `and *never*`, `with @mention` or `point -> point` do.
  ##   Quote that text follows opens prose too, as `see "README" for usage.` does.
  if text.len == 0 or text[0] notin {'a'..'z', '_'}: return false
  var after = 0  # Byte offset past name.
  while after < text.len and text[after] in IdentChars: inc after
  if after + 2 >= text.len or text[after] != ' ': return false
  let
    (mark, operand) = (text[after + 1], text[after + 2])
    rest = text[after + 1 .. ^1].strip(leading = false)
  if mark == '"': return rest.len > 1 and rest.endsWith('"') and rest.count('"') == 2
  (mark in MARKS_COMMAND and operand notin CHARS_NAMING + Digits + Whitespace) or
      (mark == '@' and operand == '[')


func isCode*(text: string, run = 0): bool =
  ## Decide whether text of `#` comment reads as code, outside backticks and quotes (`quotes`):
  ##   - nested marker;
  ##   - call or index glued to name;
  ##   - operator name, export marker or name in backticks;
  ##   - assignment or comparison after name;
  ##   - line ending in `=`;
  ##   - keyword opening line that ends in `:`;
  ##   - command call (`isCommand`).
  ##   Text opens inside span of `run` backticks, as `quotes` reads it.
  if run == 0 and (text.startsWith("#") or text.isCommand): return true
  var plain = text
  for span in text.quotes(run):
    for k in span: plain[k] = ' '
  plain = plain.strip(leading = false)
  if plain.len == 0: return false
  for k in 1 ..< plain.len:
    let is_glued = plain[k - 1] in IdentChars + CHARS_NAMING or text[k - 1] == '`'
    if plain[k] in {'(', '['} and is_glued: return true
  for operator in OPERATORS_CODE:
    var k = plain.find(operator)
    while k > 0:
      if plain[k - 1] in IdentChars + {')', ']'}: return true
      k = plain.find(operator, k + 1)
  var after = 0  # Byte offset past first word.
  while after < plain.len and plain[after] notin Whitespace: inc after
  plain.endsWith(" =") or (plain[0 ..< after].isKeyword and plain.endsWith(":"))


func isDocUnread*(comment: string): bool =
  ## Decide whether comment is doc Nim reads not (D1 b of #1020).
  ##   It holds mark of such doc (`isUnread`), then text that reads as no code (`isCode`).
  ##     So commented code keeps its form.
  comment.isUnread and not comment[MARK_UNREAD.len .. ^1].strip(leading = false).isCode


func comments*(source: string): seq[Comment] =
  ## Read each comment of source, in order, as outline reads it.
  let
    tokens = source.tokens
    starts = source.lineStarts
  var ended = -1  # Line last code token ends on.
  for t in tokens:
    if t.kind != KindToken.Comment:
      ended = t.lineLast(source)
      continue
    let text = t.spelling(source)
    if text.startsWith("#[") or text.startsWith("##[") or text.startsWith("#!"): continue
    let
      width = if text.startsWith("##"): 2 else: 1
      kind =
        if width == 2: KindComment.Doc
        elif text.isDocUnread: KindComment.Unread
        else: KindComment.Plain
      rest = text[width .. ^1]
      step = rest.len - rest.strip(trailing = false, chars = {' '}).len
      line = LineComment(
        line: t.line,
        marker: t.first - starts[t.line],
        width: width,
        step: step,
        text: rest[step .. ^1].strip(leading = false),
        is_trailing: ended == t.line,
      )

    # Own-line line right below joins comment: any doc, or `#` line at its column, whichever step.
    #   Comment keeps kind of its first line.
    if result.len > 0 and not line.is_trailing:
      let
        previous = result[^1]
        last = previous.lines[^1]
      if last.line + 1 == t.line and last.width == width and
          (width == 2 or (not last.is_trailing and last.marker == line.marker)):
        result[^1].lines.add line
        continue
    result.add Comment(kind: kind, lines: @[line])


func isDiagram(text: string): bool =
  ## Decide whether text is line of diagram, outside backticks.
  ##   One item, i.e. name or bracket group, stands each side of each arrow `->`.
  ##   Bracket group standing alone is line of diagram too.
  if '>' notin text and '[' notin text: return false  # Holds neither, as most lines do.
  var
    plain = ""
    is_code = false
  for c in text:
    if c == '`': is_code = not is_code
    elif not is_code: plain.add c
  let items = plain.split("->").mapIt(it.strip)
  if items.len == 1: return items[0].len > 1 and items[0][0] == '[' and items[0][^1] == ']'
  items.allIt(it.len == 0 or ' ' notin it or (it[0] == '[' and it[^1] == ']'))


func isRule(text: string): bool =
  ## Decide whether text draws rule of reStructuredText: line under title, or border of table.
  ##   It repeats one mark of `MARKS_RULE` three times or more, and spaces may part its columns.
  let marks = text.replace(" ", "")
  marks.len > 2 and marks[0] in MARKS_RULE and marks.allIt(it == marks[0])


func isStepless*(lines: seq[LineComment]): seq[bool] =
  ## Decide of each line whether it holds no step.
  ##   Such line is blank, table row, rule (`isRule`) or diagram (`isDiagram`).
  ##   Code between fences of three backticks is such line too, fences included.
  ##   So is directive of reStructuredText, as `.. code-block:: nim`, and each line under it.
  ##     Lines under line that ends in `::` are its literal block, and hold none either.
  var
    is_fenced = false
    held = -1  # Step of line whose deeper lines are code; `-1` where none is open.
  for l in lines:
    if l.text.startsWith("```"):
      result.add true
      is_fenced = not is_fenced
      continue
    let is_blank = l.text.strip.len == 0
    if not is_blank and l.step <= held: held = -1
    let
      is_directive = l.text.startsWith(".. ") and "::" in l.text
      is_code = is_fenced or held >= 0
    result.add is_code or is_blank or is_directive or l.text.startsWith("|") or l.text.isRule or
        l.text.isDiagram
    if not is_code and (is_directive or l.text.strip.endsWith("::")): held = l.step


func masked(text: string, run: int): seq[bool] =
  ## Mark each byte of text inside span (`quotes`); `claims.nim` reaches it too.
  ##   Text opens inside span of `run` backticks.
  result = newSeq[bool](text.len)
  for span in text.quotes(run):
    for j in span: result[j] = true


func isAligned(text: string, run: int): bool =
  ## Decide whether text holds aligned column: two spaces or more between words.
  ##   They count only outside backticks and quotes, and after no closing mark, comma or semicolon.
  ##     Two spaces after those marks space prose.
  ##   Text opens inside span of `run` backticks.
  if "  " notin text: return false  # Holds no column, so most lines need no mask.
  let masked = text.masked(run)
  var k = 0
  while k < text.len:
    if text[k] != ' ' or masked[k]:
      inc k
      continue
    var after = k
    while after < text.len and text[after] == ' ' and not masked[after]: inc after
    if after - k > 1 and after < text.len:
      let before = text[0 ..< k].strip(leading = false, chars = CHARS_CLOSER + {'`'})
      if before.len > 0 and before[^1] notin MARKS_CLOSING + MARKS_LISTED: return true
    k = after


func isClosed(text: string, is_listed: bool): bool =
  ## Decide whether text closes claim; `claims.nim` reaches it too.
  ##   Closing mark past brackets and quotes closes it, and so does `,` or `;` before bullet.
  ##   Abbreviation closes none.
  let body = text.body
  if body.len == 0 or text.isAbbreviated: return false
  body.endsWith("…") or body[^1] in MARKS_CLOSING or (is_listed and body[^1] in MARKS_LISTED)


func linesRun(c: Comment): seq[int] =
  ## Count backticks of span each line of comment opens inside, else `0`.
  ##   Line opens inside span only where both hold:
  ##     - line above leaves span open (`runOpen`);
  ##     - line of its paragraph closes span (`isClosingSpan`).
  ##   So run that no line closes masks rest of its own line alone, and span ends with paragraph.
  result = newSeq[int](c.lines.len)
  let stepless = c.lines.isStepless
  for i in 1 ..< c.lines.len:
    if stepless[i - 1]: continue
    let run = c.lines[i - 1].text.runOpen(result[i - 1])
    if run == 0: continue
    var close = i  # First line of paragraph, from line `i` on, that closes run.
    while close < c.lines.len and not stepless[close] and
        not c.lines[close].text.isClosingSpan(run):
      inc close
    if close < c.lines.len and not stepless[close]: result[i] = run


func linesAligned(c: Comment, runs: seq[int]): seq[bool] =
  ## Decide of each line of comment whether it is aligned column, or deeper line that continues one.
  ##   Such line holds no prose.
  result = newSeq[bool](c.lines.len)
  for i, l in c.lines:
    result[i] = l.text.isAligned(runs[i]) or
      (i > 0 and result[i - 1] and l.step > c.lines[i - 1].step)


func reading(c: Comment): Reading =
  ## Read each line of comment once, as comment form reads it; `claims.nim` reaches it too.
  ##   Reading gives these:
  ##     - span line opens inside;
  ##     - commented code;
  ##     - line holding no prose;
  ##     - line whose fix stays for hand.
  ##   `#` line that reads as code holds prose where it continues claim of prose line above it.
  ##     It holds only where prose line runs on, and `#` line stands at its step or deeper (#1213).
  ##   Fix of that `#` line stays for hand.
  ##   So does fix of each line after it in its claim, to sentence end.
  ##     Fix of those lines stays since hand may have left code there.
  let
    n = c.lines.len
    first = c.lines.mapIt(it.text.strip.len > 0).find(true)
  result = Reading(
    code: newSeq[bool](n),
    held: newSeq[bool](n),
    runs: c.linesRun,
    stepless: c.lines.isStepless,
  )
  let aligned = c.linesAligned(result.runs)

  # Read commented code: whole `#` comment that opens so, else each `#` line continuing no claim.
  if c.kind == KindComment.Plain and first >= 0 and
      (c.lines[first].step mod 2 == 0 or c.lines[first].text.isCode):
    result.code = newSeqWith(n, true)
  elif c.kind == KindComment.Plain:
    for i, l in c.lines:
      let
        is_code = l.text.isCode(result.runs[i])
        is_wrap = i > 0 and
          not (result.code[i - 1] or result.stepless[i - 1] or aligned[i - 1]) and
          l.step >= c.lines[i - 1].step and not c.lines[i - 1].text.isClosed(is_listed = false)
      result.code[i] = is_code and not is_wrap
      result.held[i] = is_code and is_wrap
  for i in 0 ..< n:
    if aligned[i] or result.code[i]: result.stepless[i] = true

  # Hold fix of each line after held line in its claim, to sentence end or bullet.
  for i in 1 ..< n:
    let above = c.lines[i - 1]
    if result.stepless[i] or not result.held[i - 1] or c.lines[i].step < above.step: continue
    if c.lines[i].text.isBullet or above.text.isSentenceEnd: continue
    result.held[i] = true


func linesCode*(c: Comment): seq[bool] =
  ## Decide of each line of comment whether it holds commented code, which holds no prose.
  ##   Every line of `#` comment whose first line stands at even step or reads as code (`isCode`)
  ##       holds it.
  ##   Else each `#` line that reads as code and continues no claim holds it (`reading`).
  ##   Doc holds none.
  c.reading.code


func linesStepless*(c: Comment): seq[bool] =
  ## Decide of each line of comment whether it holds no prose (`reading`).
  ##   Such line holds no step, aligned column or commented code.
  ##   Sentence lines reads it (`sentences.nim`).
  c.reading.stepless


func linesHeld*(c: Comment): seq[bool] =
  ## Decide of each line of comment whether its fix stays for hand.
  ##   Fix stays for these lines (`reading`):
  ##     - `#` line that reads as code yet holds prose;
  ##     - each line after it in its claim.
  ##   Article fixer reads that decision too (`articles.nim`).
  c.reading.held


func placedText(l: LineComment; given: openArray[string]): tuple[column, span: int] =
  ## Read place of text of line of comment, after its marker and spaces, on line as given.
  let first = l.marker + l.width + l.step
  given[l.line].placed(first, first + l.text.len)


func reportStep(c: Comment; given: openArray[string]; i, start: int; is_wrap: bool): Report =
  ## Report line `i` of comment off its step.
  ##   Continuation stands four spaces past where text of first line of its sentence starts.
  ##     That text starts at step `start`.
  ##   Nuance stands two past its parent's.
  let
    l = c.lines[i]
    spaces = l.marker + l.width
    (column, span) = given[l.line].placed(spaces, spaces + l.step)
    got = "; got `" & $l.step & "` spaces after `" & '#'.repeat(l.width) & "`, "
  initReport(
    "",
    l.line + 1,
    Rule.OutlineDoc,
    if is_wrap:
      "Line that continues sentence indents four spaces past where its sentence's text starts" &
          got & "sentence's text at `" & $start & "`."
    else:
      "Nuance indents two spaces past where its parent's text starts" & got &
          "parent's text at `" & $start & "`.",
    expected = some($(start + (if is_wrap: STEP_WRAP else: STEP_NUANCE))),
    help =
      if is_wrap: "indent the line four spaces past where the text of its sentence starts"
      else: "indent the nuance two spaces past where the text of its parent starts",
    column = column,
    span = span,
  )


func reportAmbiguous(c: Comment; given: openArray[string]; i: int): Report =
  ## Report line `i` of comment that opens with capital at step of sentence that runs on, for hand.
  let
    l = c.lines[i]
    spaces = l.marker + l.width
    (column, span) = given[l.line].placed(spaces, spaces + l.step)
  initReport(
    "",
    l.line + 1,
    Rule.OutlineDoc,
    "Line that opens with capital at step of sentence that runs on continues it four spaces " &
        "deeper, or opens claim below end of that sentence; got `" & l.text & "` at `" & $l.step &
        "` spaces after `" & '#'.repeat(l.width) & "`.",
    help = "indent the line four spaces past where the text of its sentence starts, or end that " &
        "sentence on the line above",
    column = column,
    span = span,
  )


func reportRunOn(c: Comment, given: openArray[string], summary: int): Report =
  ## Report summary of doc whose sentence runs on at its own step.
  let (column, span) = c.lines[summary].placedText(given)
  initReport(
    "",
    c.lines[summary].line + 1,
    Rule.SummaryDoc,
    "Summary line of doc ends its sentence, or wraps four spaces deeper; got `" &
    c.lines[summary].text & "`.",
    help = "end the sentence of the summary line, or wrap it four spaces deeper",
    column = column,
    span = span,
  )


func reportSummaryStep(c: Comment; given: openArray[string]; i: int): Report =
  ## Report line `i` of doc at summary step below sentence that runs on and is not summary's.
  ##   Report it for hand: it is second summary, or continuation of that sentence.
  let (column, span) = c.lines[i].placedText(given)
  initReport(
    "",
    c.lines[i].line + 1,
    Rule.SummaryDoc,
    "Line at summary step below sentence that runs on is second summary, two spaces deeper, or " &
        "continues that sentence, four spaces past its text; got `" & c.lines[i].text & "`.",
    help = "indent the line two spaces deeper than the summary line, or four spaces past where " &
        "the text of the sentence above starts",
    column = column,
    span = span,
  )


func outline(c: Comment, given: openArray[string], should_read_sentences: bool): Outline =
  ## Read each line of comment off its step, and summary of doc that is not one line.
  ##   Read step each line takes once fixed too.
  ##   Place of each finding reads lines as given.
  ##   End of summary is read only where sentences are (`should_read_sentences`).
  ##     It is so since its rule reads end of sentence (VI.1).
  ##     Elsewhere line at its step is reported for hand alone.
  ##   Commented code holds no step, as comment form reads it (`linesCode`).
  let
    n = c.lines.len
    (stepless_layout, code) = (c.lines.isStepless, c.linesCode)
    stepless = toSeq(0..<n).mapIt(stepless_layout[it] or code[it])
    stepped = toSeq(0..<n).filterIt(not stepless[it])
  result.steps = c.lines.mapIt(it.step)
  if stepped.len == 0: return
  let
    summary = stepped[0]
    has_summary = c.kind != KindComment.Plain
  var
    is_first_paragraph = true
    run_on = -1  # Finding of summary that runs on at its own step, once found.
    previous = -1  # Last line above that holds step.
    heads = toSeq(0..<n)  # Line opening sentence of each line.
  for i in 0..<n:
    if i > summary and c.lines[i].text.strip.len == 0: is_first_paragraph = false
    if stepless[i]: continue

    # Place continuation four spaces past text of first line of its sentence.
    #   Summary that runs on at its own step reports so too, and its fix moves continuation.
    let
      l = c.lines[i]
      head = if i > 0 and not stepless[i-1]: heads[i-1] else: -1  # first line of sentence above
    if head >= 0 and l.isContinuation(c.lines[head], c.lines[i-1], should_read_sentences):
      let start = c.lines[head].step
      heads[i] = head
      result.steps[i] = result.steps[head] + STEP_WRAP
      if l.step != start + STEP_WRAP:
        result.found.add c.reportStep(given, i, start, is_wrap = true)
        result.fixable.add true
      if has_summary and head == summary and l.step == start and run_on < 0:
        run_on = result.found.len
        result.found.add c.reportRunOn(given, summary)
        result.fixable.add true
      previous = i
      continue

    # Report capital at step of sentence that runs on.
    #   It is reported since hand alone tells continuation from claim.
    #   Line in summary's sentence reads as summary's, which reports so already.
    let is_ambiguous = head >= 0 and should_read_sentences and
        not (has_summary and head == summary) and l.isAmbiguous(c.lines[head], c.lines[i-1])
    if is_ambiguous:
      result.found.add c.reportAmbiguous(given, i)
      result.fixable.add false

    # Find parent: nearest line above at smaller step that opens its sentence (VI.2).
    var parent = -1
    for j in countdown(i - 1, 0):
      if not stepless[j] and heads[j] == j and c.lines[j].step < l.step:
        parent = j
        break

    # Place nuance two spaces past parent's text.
    if parent >= 0:
      let start = c.lines[parent].step
      result.steps[i] = result.steps[parent] + STEP_NUANCE
      if l.step != start + STEP_NUANCE:
        result.found.add c.reportStep(given, i, start, is_wrap = false)
        result.fixable.add true

    # Read line at summary step in first paragraph of doc.
    #   Capital beside first line of sentence that runs on moves with it.
    #   Line below summary's sentence that runs on wraps it, which hand alone ends.
    #   Claim below sentence end, or below `:` or `…`, is second summary.
    #   Other line below sentence that runs on, and each line where indent alone decides, stays for
    #       hand.
    elif has_summary and i > summary and is_first_paragraph:
      if not should_read_sentences:
        let (column, span) = l.placedText(given)
        result.found.add initReport(
          "",
          l.line + 1,
          Rule.SummaryDoc,
          "Doc holds one summary line, so next line indents two spaces, or four where it " &
          "continues; got `" & l.text & "`.",
          help = "indent the line two spaces deeper than the summary line, or four where it " &
          "continues its sentence",
          column = column,
          span = span,
        )
        result.fixable.add false
      elif is_ambiguous: result.steps[i] = result.steps[head]  # Sibling of `head`, moved with it.
      elif heads[previous] == summary and not c.lines[previous].text.isSentenceEnd:
        heads[i] = summary  # Line joins summary's sentence, which runs on.
        if run_on < 0:
          run_on = result.found.len
          result.found.add c.reportRunOn(given, summary)
          result.fixable.add false
        else: result.fixable[run_on] = false
      elif c.lines[previous].text.isSentenceEnd or (l.text[0] notin {'a'..'z'} and
          ENDS_LISTING.anyIt(c.lines[previous].text.endsWith(it))):
        result.steps[i] = result.steps[summary] + STEP_NUANCE
        let (column, span) = l.placedText(given)
        result.found.add initReport(
          "",
          l.line + 1,
          Rule.SummaryDoc,
          "Doc holds one summary line, so next claim indents two spaces; got `" & l.text & "`.",
          help = "indent the next claim two spaces deeper than the summary line",
          column = column,
          span = span,
        )
        result.fixable.add true
      else:
        result.found.add c.reportSummaryStep(given, i)
        result.fixable.add false
    previous = i


func unescaped(inner: string): string =
  ## Read value Nim builds from text between quotes of plain string literal.
  ##   `\n` breaks line, and `\\`, `\"`, `\'` and `\t` give their character.
  ##   Other escapes stay as written.
  var k = 0
  while k < inner.len:
    if inner[k] != '\\' or k + 1 == inner.len:
      result.add inner[k]
      inc k
      continue
    case inner[k + 1]
    of 'n', 'l': result.add '\n'
    of 't': result.add '\t'
    of '\\', '"', '\'': result.add inner[k + 1]
    else: result.add inner[k .. k + 1]
    k += 2


func docsGenerated*(source: string): seq[tuple[line, first, after: int, texts: seq[string]]] =
  ## Read zero-based line and bytes of first literal of each value passed as argument `docs`.
  ##   Read lines of value Nim builds too: plain literals of `&` chain, joined.
  ##   Chain that joins value other than plain literal gives none, since its text is unknown.
  let tokens = source.tokens
  for k in 0 ..< tokens.len - 2:
    if tokens[k].kind != KindToken.Word or tokens[k].spelling(source) != "docs": continue
    if tokens[k + 1].spelling(source) != "=": continue
    var before = k - 1
    while before >= 0 and tokens[before].kind == KindToken.Comment: dec before
    if before < 0 or
        not (tokens[before].kind == KindToken.Comma or tokens[before].spelling(source) == "("):
      continue
    var value = k + 2
    if tokens[value].kind != KindToken.Text and value + 1 < tokens.len and
        tokens.isInterpolated(value + 1, source):
      inc value
    if tokens[value].kind != KindToken.Text: continue
    var
      joined = ""
      last = value
      is_known = true
    while true:
      let
        spelled = tokens[last].spelling(source)
        quote = if spelled.startsWith("\"\"\""): 3 else: 1
      if spelled.len < 2 * quote:
        is_known = false
        break
      let inner = spelled[quote ..< spelled.len - quote]
      joined.add(if quote == 3: inner else: inner.unescaped)
      var join = last + 1
      while join < tokens.len and tokens[join].kind == KindToken.Comment: inc join
      if join == tokens.len or tokens[join].spelling(source) != "&": break
      var operand = join + 1
      while operand < tokens.len and tokens[operand].kind == KindToken.Comment: inc operand
      if operand == tokens.len or tokens[operand].kind != KindToken.Text or
          tokens.isInterpolated(operand, source):
        is_known = false
        break
      last = operand
    if is_known:
      result.add (tokens[value].line, tokens[value].first, tokens[value].after, joined.split('\n'))


func outlines(
  source: string, should_read_sentences: bool
): tuple[found: seq[Report], fixable: seq[bool], lines: seq[string]] =
  ## Read every finding of outline and summary in source, and whether fix clears each.
  ##   Read lines fix writes too: each comment moved where no line of it widens past `LINE_MAX`.
  ##   End of summary of doc, and summary of generated doc, are read only where sentences are
  ##       (`should_read_sentences`).
  result.lines = source.split('\n')
  let given = result.lines
  for c in source.comments:
    let o = c.outline(given, should_read_sentences)
    var
      moved: seq[(int, string)]
      is_wide = false
    for i, l in c.lines:
      if o.steps[i] == l.step: continue
      let
        given = result.lines[l.line]
        shaped = given[0 ..< l.marker + l.width] & ' '.repeat(o.steps[i]) &
          given[l.marker + l.width + l.step .. ^1]
      if shaped.isWide and not given.isWide: is_wide = true
      moved.add (l.line, shaped)
    for (line, shaped) in (if is_wide: @[] else: moved): result.lines[line] = shaped
    result.found.add o.found
    result.fixable.add o.fixable.mapIt(it and not is_wide)

  # Summary of generated doc ends in period, or wraps four spaces deeper to line that does.
  if not should_read_sentences: return
  for (line, first, after, texts) in source.docsGenerated:
    var k = 0
    while not texts[k].isSentenceEnd and k + 1 < texts.len and
        texts[k+1].len - texts[k+1].strip(trailing = false).len == STEP_WRAP:
      inc k
    if texts[k].isSentenceEnd: continue
    let (column, span) = source.placedIn(first, after)  # first line of literal, quotes and all
    result.found.add initReport(
      "",
      line + 1,
      Rule.SummaryDoc,
      "Summary line of generated doc ends in period; got `" & texts[0].strip & "`.",
      help = "end the summary line of `docs` with `.`, or wrap it four spaces deeper inside one " &
        "`\"\"\"` string",
      column = column,
      span = span,
    )
    result.fixable.add false


func checkOutlines*(path, source: string; should_read_sentences = true): seq[Report] =
  ## Report each line off its step (VI.2).
  ##   Report each summary of doc that is not one line whose sentence ends in period (VI.1).
  ##   Where comments keep their own language, caller passes `should_read_sentences = false`:
  ##       indent alone then tells continuation from nuance, and no end of summary is read.
  ##   Static pass of `curator/overseer` calls it too, for summary alone (`prose.nim` there, `D1 a`
  ##       on #443).
  for report in source.outlines(should_read_sentences).found:
    var located = report
    located.path = path
    result.add located


func fixOutlines*(path, source: string; should_read_sentences = true): Fix =
  ## Move each line off its step, with lines below it, where no line widens past `LINE_MAX`.
  ##   Lines keep their numbers.
  ##   Mode reads as `checkOutlines` reads it.
  let (found, fixable, lines) = source.outlines(should_read_sentences)
  result.source = lines.join("\n")
  for k, report in found:
    if fixable[k]: result.fixed.add initReport(path, report.line, report.rule)
