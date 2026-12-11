## Enforce form of each comment of Nim source (Article VI.10).
##   Claim opens with capital and closes with period.
##   Each path, literal and name stands in backticks.
##   Fix both (`koch fix`).
##   Comments are those `comments` of `outlines.nim` reads.
##     So doc, run of `#` lines and trailing comment group as outline groups them.
##   Commented code holds no prose:
##     - `#` comment whose first line stands at even step, or reads as code (`isCode` of
##         `outlines.nim`);
##     - `#` line that reads as code (`linesCode`).
##     Hand comments code with no space after marker, and tool with one (#980, `D3 a` on
##         commented code).
##       So both read as code.
##     Article check reads same lines (`articles.nim`).
##     Yet `#` line that reads as code below prose line that runs on continues its claim (#1213).
##       It does so only where it stands at step of that prose line or deeper.
##       So it holds prose: wrap may open with issue number, or hold call or math.
##     Doc Nim reads not, whose `#` and two spaces mark it (`KindComment.Unread`, D1 b of #1020),
##         is doc.
##       It holds prose, and no label, as `##` doc does.
##     Text after that mark that reads as code is commented code instead, so it keeps its form.
##     Nor does line without step (`isStepless`), aligned column or deeper line that continues it
##         hold prose.
##     Two spaces after closing mark, comma or semicolon space prose, and align no column.
##     Generated doc stands in string, so rule reads none, as Architect ruled on rule 2 of #443.
##   Bare span takes backticks.
##     Path is word with file extension (`EXTENSIONS_FILE`), as `cayleys.nim`, or folder that
##         slash closes, as `draw/`.
##       Backticks replace double quotes of path.
##       Capitalised name with extension and no folder, as Node.js, names product.
##     Literal is range, typed literal or hex literal, as `E1..E4`, `1'e1` or `0xFF`.
##       Literals operators part take one pair.
##     Name is Nim type that is no English word, as `seq` (`TYPES_BARE`).
##     Name is also identifier file declares in shape no English word takes.
##       That shape is `_`, digit after letter, or inner capital.
##       So capitals alone take `_` or digit.
##     Dotted name takes backticks where file declares one of its parts.
##     Backtick span is as `quotes` of `outlines.nim` reads it.
##       So span that line leaves open runs on to next line of its paragraph (`linesRun`).
##         It runs on only where later line of that paragraph closes run.
##   Span stays bare where reader cannot tell it from word:
##     - lowercase word, as `sqrt`;
##     - capitalised word, as `Basis`;
##     - enum member alone;
##     - word with letter outside ASCII, i.e. formal notation.
##     Citation stays bare, i.e. Markdown file named in capitals alone, as STYLE.md §5.
##       It stays bare since Architect ruled that charter citation takes no backticks.
##     Path with folder takes them.
##   Claim ends at last line of comment, before shallower line, line without step, or bullet.
##     There claim closes with `.`, `?`, `!`, `:` or `…`, past closing bracket or quote.
##     Before bullet, claim closes with `,` or `;` too.
##     Claim does so too before line at step of item it continues, i.e. its sibling.
##     Line running on to line of same depth or deeper is wrap, as Architect ruled.
##       Rule reads no end of wrap.
##       So line with no closing mark before capitalised line takes no report.
##   Claim starts at first line of paragraph and after claim end.
##     There claim opens with capital, and leading tag, as `TODO:`, opens it so (VI.2).
##     Lowercase line deeper than line above continues its sentence, and is no claim (VI.2).
##       Architect ruled so.
##     Bullet opens as it will, since one that ends sentence of line above may open in lowercase.
##   Label carries neither capital nor period (VI.10):
##     - trailing `#` comment;
##     - own-line `#` comment of one line that opens with no capital or hangs under code it labels;
##     - comment of one line holding one word or opening with citation.
##   Fixer writes each backtick, period and capital.
##     Claim ending on function word (`WORDS_CUT`), on other mark or on `e.g.`, is cut.
##     Lowercase line after sentence end is cut too.
##     Cuts stay for hand, since fix would hide cut.
##     Backticks and period that would widen line past `LINE_MAX` stay for hand too.
##     Capital widens nothing, so it is written.
##     Fix of `#` line that reads as code yet holds prose stays for hand (`linesHeld`).
##       So does fix of rest of its claim, since hand may have left code under unclosed line.
##       Article fixer reads same lines (`linesHeld`).
##   Where comments keep their own language, names alone are read (`checkBackticks`).
##     Rule reads names alone there since VI.10 lets that language set capitals and periods.
##     Caller decides (`chain.nim`).
##   Check and fixer share one reading (`prose`), so rule is written once (Article II.1).
##
##   Cost: name is read where file itself declares it, so name of other file stays bare.
##   Cost: two spaces between words read as aligned column, so such sentence holds no prose.
##     That holds only outside backticks and quotes, and after no closing mark, comma or semicolon.
##   Cost: `#` comment of code at odd step that reads as no code, as `# echo x`, reads as prose.
##     So does such code after `#` and two spaces, as `#  echo x`.
##   Cost: `#` line of prose that opens claim and reads as code takes no report.
##     Line of prose holding call glued to name is one such line.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, unicode]
import ./[declared, form, outlines {.all.}, reports]


type  #  TODO: Document.
  KindSpan {.pure.} = enum  ## Define what bare span is, which its message names.
    Path, Literal, Name

  Span = object  ## Define one bare span of text of line, which takes backticks.
    kind: KindSpan
    first: int  ## Locate span by byte offset in text, quote included.
    after: int  ## Bound span by byte offset after it, quote included.
    is_quoted: bool  ## Tell whether path stands in double quotes, whose quotes backticks replace.

  KindFault {.pure.} = enum  ## Define how claim breaks its form.
    Capital  ## Mark claim opening in lowercase; fix writes capital.
    Period  ## Mark claim ending with no closing mark; fix writes period.
    Cut  ## Mark claim ending on function word, other mark or `e.g.`; hand closes it.
    Lowercase  ## Mark line opening in lowercase after sentence end; hand fixes it.

  Fault = object  ## Define one fault of claim, at its word.
    kind: KindFault
    at: int  ## Locate word by byte offset in text.
    word: string  ## Hold word message echoes.

  Prose = object  ## Define what one line of comment breaks.
    line: int  ## Locate line of comment, zero-based.
    start: int  ## Locate text by byte offset on line.
    text: string  ## Hold text after marker and step.
    spans: seq[Span]
    faults: seq[Fault]
    is_held: bool  ## Tell whether fix of line stays for hand (`linesHeld`).

  Reading = object  ## Define what comment form reads of each line of one comment, read once.
    code: seq[bool]  ## Tell whether line holds commented code (`linesCode`).
    held: seq[bool]  ## Tell whether fix of line stays for hand (`linesHeld`).
    runs: seq[int]  ## Count backticks of span line opens inside (`linesRun`).
    stepless: seq[bool]  ## Tell whether line holds no prose: no step, aligned column or code.

  Names = object  ## Define names file declares, each sorted.
    alone: seq[string]  ## List names that take backticks alone: every kind but enum member.
    every: seq[string]  ## List every name, which dotted name reads.

  Word = object  ## Define one word of text, punctuation around it cut.
    first: int  ## Locate word as cut by byte offset.
    after: int  ## Bound word as cut by byte offset after it.
    spelling: string


const  #  TODO: Document.
  EXTENSIONS_FILE = [
    "c", "cfg", "cpp", "css", "csv", "h", "html", "js", "json", "lock", "md", "mjs", "nim",
    "nimble", "nims", "png", "py", "sh", "svg", "toml", "ts", "txt", "wasm", "yaml", "yml",
  ]
    ## List extensions that make word path.
  TYPES_BARE = [
    "bool", "cdouble", "cfloat", "cint", "csize_t", "cstring", "float32", "float64", "int",
    "int16", "int32", "int64", "int8", "openArray", "seq", "typedesc", "uint", "uint16", "uint32",
    "uint64", "uint8", "varargs",
  ]
    ## List Nim types that are no English word, so each is name alone; `range`, `float` and `string`
    ##     are words too.
  WORDS_CUT = [
    "a", "an", "and", "are", "as", "at", "be", "been", "but", "by", "for", "from", "if", "into",
    "is", "its", "nor", "of", "onto", "or", "so", "than", "the", "to", "was", "were", "when",
    "where", "which", "while", "whose", "with",
  ]
    ## List function words claim cannot end on, so claim ending on one is cut.
  ELLIPSES = ["...", "…"]  ## List fillers that literals operators part may hold between them.
  MARKS_CLOSING = {'!', '.', ':', '?'}  ## Mark end of claim (VIII.2 asks question as one).
  MARKS_LISTED = {',', ';'}  ## Mark end of bullet before bullet, as VIII writes it.
  CHARS_LEADING = {'"', '\'', '(', '[', '{'}  ## List characters cut from start of word.
  CHARS_TRAILING = {'!', '"', '\'', ')', ',', '.', ':', ';', '?', ']', '}'}
    ## List characters cut from end of word.
  CHARS_PROSE = {'"', '\'', '(', ')', ',', ';', '[', ']', '`', '{', '}'}
    ## List characters of prose that no operator between literals holds.
  SENTENCES_FAULT: array[KindFault, string] = [
    "Claim of comment opens with capital",
    "Claim of comment closes with period",
    "Claim of comment ends cut short, so hand closes it",
    "Line of comment opens in lowercase after sentence end, so fix it by hand",
  ]
    ## Give sentence of message of each fault, which value follows.
  LUT_HELP_BY_FAULT: array[KindFault, string] = [
    "open the claim with a capital letter",
    "close the claim with a period",
    "write the claim to its end, and close it with a period",
    "open the line with a capital letter, or join it to the sentence above",
  ]
    ## Tell what reader does about each fault.


func isFound(sorted: openArray[string], word: string): bool =
  ## Decide whether sorted list holds word.
  sorted.binarySearch(word) >= 0


func isIdentifier(word: string): bool =
  ## Decide whether word is identifier: letter or `_`, then letters, digits and `_`.
  word.len > 0 and word[0] in Letters + {'_'} and word.allIt(it in IdentChars)


func isShaped(word: string): bool =
  ## Decide whether identifier takes shape no English word takes: `_`, digit after letter, or
  ##     inner capital.
  if '_' in word: return true
  for k in 0 ..< word.high:
    if word[k] in Letters and word[k + 1] in Digits: return true
    if word[k] in {'a' .. 'z'} and word[k + 1] in {'A' .. 'Z'}: return true


func isCitation(word: string): bool =
  ## Decide whether word cites document: Markdown file named in capitals alone, as `STYLE.md`.
  word.len > 3 and word.endsWith(".md") and word[0] in {'A' .. 'Z'} and
    word[0 ..< word.len - 3].allIt(it in {'A' .. 'Z', '0' .. '9', '_'})


func isPath(word: string): bool =
  ## Decide whether word is path.
  ##   Path is name and file extension, folders before it, and no scheme.
  ##   Path is also folder that slash closes, as `draw/`.
  ##   Capitalised name with extension and no folder, as `Node.js`, names product, so it is none.
  if word.len < 2 or "://" in word or word.isCitation or
      not word.allIt(it in IdentChars + {'-', '.', '/'}):
    return false
  if word[^1] == '/': return word[0] in IdentChars
  let dot = word.rfind('.')
  if dot <= 0 or dot == word.high or word[dot - 1] in {'.', '/'}: return false
  if '/' notin word and word[0] in {'A' .. 'Z'} and word[1] in {'a' .. 'z'}: return false
  word[dot + 1 .. ^1].toLowerAscii in EXTENSIONS_FILE


func isAtom(part: string): bool =
  ## Decide whether part is end of range: identifier, number or character literal.
  part.len > 0 and part.allIt(it in IdentChars + {'\''})


func isLiteral(word: string): bool =
  ## Decide whether word is literal: range, typed literal, or hex literal.
  let dots = word.find("..")
  if dots > 0:
    var right = dots + 2
    if right < word.len and word[right] == '<': inc right
    return word[0 ..< dots].isAtom and right < word.len and word[right .. ^1].isAtom
  var k = 0
  if word.len > 2 and word[0] == '0' and word[1] in {'X', 'x'}:
    k = 2
    while k < word.len and word[k] in HexDigits + {'_'}: inc k
    if k == 2: return false
    if k == word.len: return true
  else:
    while k < word.len and word[k] in Digits + {'_'}: inc k
    if k == 0: return false
    if k < word.len and word[k] == '.':
      inc k
      while k < word.len and word[k] in Digits + {'_'}: inc k
  if k + 1 >= word.len or word[k] != '\'' or word[k + 1] notin Letters: return false
  word[k + 1 .. ^1] != "s" and word[k + 1 .. ^1].allIt(it in Letters + Digits)


func isName(word: string, names: Names): bool =
  ## Decide whether word is name.
  ##   Name is Nim type of `TYPES_BARE`, or identifier file declares in its shape.
  ##   Name is also dotted name file declares part of, each part two letters or more.
  if word in TYPES_BARE: return true
  if '.' in word:
    let parts = word.split('.')
    return parts.allIt(it.len > 1 and it.isIdentifier) and parts.anyIt(names.every.isFound(it))
  word.isIdentifier and word.isShaped and names.alone.isFound(word)


func isOperator(word: string): bool =
  ## Decide whether word is operator between literals: runes that are no letter, digit or mark
  ##     of prose.
  if word.len == 0 or word in ELLIPSES: return false
  for r in word.runes:
    if r.isAlpha or r.isWhiteSpace: return false
    if int32(r) < 128 and char(int32(r)) in Digits + CHARS_PROSE: return false
  true


func names(source: string): Names =
  ## Read names source declares, enum members apart.
  for d in source.declarations:
    if d.kind != KindName.Member: result.alone.add d.name
    result.every.add d.name
  result.alone = result.alone.deduplicate.sorted
  result.every = result.every.deduplicate.sorted


func masks(text: string, run: int): (seq[bool], seq[Span]) =
  ## Mark each byte of text that no span reads, and read each path in double quotes.
  ##   Span is backtick span or quoted text (`quotes` of `outlines.nim`).
  ##   Text opens inside span of `run` backticks.
  ##   Path in double quotes reads as span its quotes hold.
  var
    masked = newSeq[bool](text.len)
    quoted: seq[Span]
  for k, span in text.quotes(run):
    for j in span: masked[j] = true
    let is_carried = k == 0 and run > 0  # Backtick span of line above, whatever its first byte.
    if not is_carried and text[span.a] == '"' and span.b > span.a and text[span.b] == '"' and
        text[span.a + 1 ..< span.b].isPath:
      quoted.add Span(kind: KindSpan.Path, first: span.a, after: span.b + 1, is_quoted: true)
  (masked, quoted)


func words(text: string, masked: seq[bool]): seq[Word] =
  ## Read each word of text outside masked bytes, punctuation around it cut.
  var k = 0
  while k < text.len:
    if masked[k] or text[k] in Whitespace:
      inc k
      continue
    var after = k
    while after < text.len and not masked[after] and text[after] notin Whitespace: inc after
    var
      first = k
      last = after
    while first < last and text[first] in CHARS_LEADING: inc first
    while last > first and text[last - 1] in CHARS_TRAILING and text[first ..< last] notin ELLIPSES:
      dec last
    if first < last: result.add Word(first: first, after: last, spelling: text[first ..< last])
    k = after


func spans(text: string, names: Names, run: int): seq[Span] =
  ## Read each bare span of text that takes backticks, in order.
  ##   Text opens inside span of `run` backticks.
  let
    (masked, quoted) = text.masks(run)
    found = text.words(masked)
  result = quoted
  var k = 0
  while k < found.len:
    let spelling = found[k].spelling
    if spelling.isLiteral:

      # Join literals operators part, fillers between them included, into one span.
      var
        last = k
        j = k + 1
      while j + 1 < found.len and found[j].spelling.isOperator and
          (found[j + 1].spelling.isLiteral or found[j + 1].spelling in ELLIPSES):
        if found[j + 1].spelling.isLiteral: last = j + 1
        j += 2
      result.add Span(kind: KindSpan.Literal, first: found[k].first, after: found[last].after)
      k = last + 1
      continue
    if spelling.isPath:
      result.add Span(kind: KindSpan.Path, first: found[k].first, after: found[k].after)
    elif not spelling.isCitation and spelling.isName(names):
      result.add Span(kind: KindSpan.Name, first: found[k].first, after: found[k].after)
    inc k
  result = result.sortedByIt(it.first)


func isAligned(text: string, run: int): bool =
  ## Decide whether text holds aligned column: two spaces or more between words.
  ##   They count only outside backticks and quotes, and after no closing mark, comma or semicolon.
  ##     Two spaces after those marks space prose.
  ##   Text opens inside span of `run` backticks.
  let (masked, _) = text.masks(run)
  var k = 0
  while k < text.len:
    if text[k] != ' ' or masked[k]:
      inc k
      continue
    var after = k
    while after < text.len and text[after] == ' ' and not masked[after]: inc after
    let before = text[0 ..< k].strip(leading = false, chars = CHARS_CLOSER + {'`'})
    if after - k > 1 and before.len > 0 and after < text.len and
        before[^1] notin MARKS_CLOSING + MARKS_LISTED:
      return true
    k = after


func isClosed(text: string, is_listed: bool): bool =
  ## Decide whether text closes claim.
  ##   Closing mark past brackets and quotes closes it, and so does `,` or `;` before bullet.
  ##   Abbreviation closes none.
  let body = text.body
  if body.len == 0 or text.isAbbreviated: return false
  body.endsWith("…") or body[^1] in MARKS_CLOSING or (is_listed and body[^1] in MARKS_LISTED)


func wordFirst(text: string, at: int): string =
  ## Read word of text that opens at byte offset.
  var after = at
  while after < text.len and text[after] notin Whitespace: inc after
  text[at ..< after]


func wordLast(text: string): string =
  ## Read last word of text.
  text[text.rfind(' ') + 1 .. ^1]


func linesRun(c: Comment): seq[int] =
  ## Count backticks of span each line of comment opens inside, else `0`.
  ##   Line opens inside span only where both hold:
  ##     - line above leaves span open (`runOpen` of `outlines.nim`);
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
  ## Read each line of comment once, as comment form reads it.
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
  ##   Width of sentence reads it (`sentences.nim`).
  c.reading.stepless


func linesHeld*(c: Comment): seq[bool] =
  ## Decide of each line of comment whether its fix stays for hand.
  ##   Fix stays for these lines (`reading`):
  ##     - `#` line that reads as code yet holds prose;
  ##     - each line after it in its claim.
  ##   Article fixer reads that decision too (`articles.nim`).
  c.reading.held


func isClosable(text: string): bool =
  ## Decide whether period fixes claim end of text.
  ##   It does where last rune is letter, digit, closer or backtick, and last word is no function
  ##       word.
  if text.isAbbreviated or text.wordLast.toLowerAscii in WORDS_CUT: return false
  let last = text.runeAt(text.runeOffset(text.runeLen - 1))
  last.isAlpha or (int32(last) < 128 and char(int32(last)) in Digits + CHARS_CLOSER + {'`'})


func isLabel(c: Comment, lines: seq[string]): bool =
  ## Decide whether comment is label, which carries neither capital nor period.
  ##   Label is one of these:
  ##     - trailing `#` comment;
  ##     - own-line `#` comment of one line that opens with no capital;
  ##     - own-line `#` comment of one line that stands deeper than code right above it, which it
  ##         labels;
  ##     - comment of one line holding one word or opening with citation.
  if c.lines.len != 1: return false
  let
    l = c.lines[0]
    above = if l.line > 0: lines[l.line - 1] else: ""
    is_under = above.strip.len > 0 and not above.strip.startsWith("#") and
      above.len - above.strip(trailing = false).len < l.marker
  if l.text.len == 0: return true
  if c.kind == KindComment.Plain and (l.is_trailing or l.text[0] notin {'A' .. 'Z'} or is_under):
    return true
  ' ' notin l.text or l.text.wordFirst(0).isCitation


func stepHead(c: Comment, stepless: seq[bool], i: int): int =
  ## Read step of item that line `i` continues.
  ##   Item is nearest line above it in its paragraph at smaller step; `-1` where none stands.
  for j in countdown(i - 1, 0):
    if stepless[j]: return -1
    if c.lines[j].step < c.lines[i].step: return c.lines[j].step
  -1


func faults(c: Comment, stepless: seq[bool], spans: seq[seq[Span]]): seq[seq[Fault]] =
  ## Read fault of each line of comment.
  ##   Fault is one of these:
  ##     - capital where claim starts;
  ##     - closing mark where claim ends;
  ##     - cut where claim ends on function word or other mark, or where lowercase line follows
  ##         sentence.
  result = newSeq[seq[Fault]](c.lines.len)
  for i, l in c.lines:
    if stepless[i]: continue
    let
      previous = if i > 0 and not stepless[i - 1]: i - 1 else: -1
      next = if i + 1 < c.lines.len and not stepless[i + 1]: i + 1 else: -1
      is_listed = next >= 0 and
        (c.lines[next].text.isBullet or c.lines[next].step == c.stepHead(stepless, i))
      is_start = previous < 0 or l.step < c.lines[previous].step
      is_end = next < 0 or c.lines[next].step < l.step or is_listed
      is_lower = not l.text.isBullet and l.text[0] in {'a' .. 'z'} and
        not spans[i].anyIt(it.first == 0)

    # Claim opens with capital; lowercase line after sentence end is cut.
    if is_lower and is_start:
      result[i].add Fault(kind: KindFault.Capital, at: 0, word: l.text.wordFirst(0))
    elif is_lower and c.lines[previous].text.isSentenceEnd:
      result[i].add Fault(kind: KindFault.Lowercase, at: 0, word: l.text.wordFirst(0))

    # Claim closes with closing mark; period fixes it where line is not cut short.
    if is_end and not l.text.isClosed(is_listed):
      let kind = if l.text.isClosable: KindFault.Period else: KindFault.Cut
      result[i].add Fault(kind: kind, at: l.text.len, word: l.text.wordLast)


func prose(source: string, is_full: bool): seq[Prose] =
  ## Read each line of comment of source that breaks form: spans, and faults of claims where
  ##     `is_full`.
  let
    names = source.names
    lines = source.split('\n')
  for c in source.comments:
    if c.lines.allIt(it.text.strip.len == 0): continue
    let r = c.reading
    if r.code.allIt(it): continue
    let
      spans = toSeq(0 ..< c.lines.len).mapIt(c.lines[it].text.spans(names, r.runs[it]))
      faults =
        if is_full and not c.isLabel(lines): c.faults(r.stepless, spans)
        else: newSeq[seq[Fault]](c.lines.len)
    for i, l in c.lines:
      let found = if r.stepless[i]: @[] else: spans[i]
      if found.len == 0 and faults[i].len == 0: continue
      result.add Prose(
        line: l.line,
        start: l.marker + l.width + l.step,
        text: l.text,
        spans: found,
        faults: faults[i],
        is_held: r.held[i],
      )


func report(path, line: string; p: Prose; span: Span): Report =
  ## Report bare span of line, at its place, with its text in backticks as value expected.
  let
    text = p.text[span.first ..< span.after]
    inner = if span.is_quoted: text[1 ..< ^1] else: text
    (column, size) = line.placed(p.start + span.first, p.start + span.after)
  initReport(
    path,
    p.line + 1,
    Rule.FormComment,
    $span.kind & " in comment stands in backticks; got `" & text & "`.",
    expected = some("`" & inner & "`"),
    help = "put the " & ($span.kind).toLowerAscii & " in backticks",
    column = column,
    span = size,
  )


func report(path, line: string; p: Prose; fault: Fault): Report =
  ## Report fault of claim at its word, with capital as value expected where claim lacks it.
  let
    (column, size) = line.placed(p.start + fault.at, p.start + fault.at + fault.word.len)
    expected =
      if fault.kind == KindFault.Capital: some(fault.word.capitalizeAscii) else: none(string)
  initReport(
    path,
    p.line + 1,
    Rule.FormComment,
    SENTENCES_FAULT[fault.kind] & "; got `" & fault.word & "`.",
    expected = expected,
    help = LUT_HELP_BY_FAULT[fault.kind],
    column = column,
    span = size,
  )


func reports(path, line: string; p: Prose): seq[Report] =
  ## Report each span and fault of line, in order of its byte offset.
  var found: seq[(int, Report)]
  for span in p.spans: found.add (span.first, report(path, line, p, span))
  for fault in p.faults: found.add (fault.at, report(path, line, p, fault))
  for (_, report) in found.sortedByIt(it[0]): result.add report


func shaped(p: Prose, is_held: bool): (string, int) =
  ## Write text of line with each fix, and count them.
  ##   Fixes are capital, and backticks and period unless `is_held` holds them for hand.
  var
    text = p.text
    count = 0
  if not is_held:
    for fault in p.faults:
      if fault.kind == KindFault.Period:
        text.add '.'
        inc count
    for span in p.spans.reversed:
      if span.is_quoted:
        text[span.first] = '`'
        text[span.after - 1] = '`'
      else:
        text = text[0 ..< span.first] & '`' & text[span.first ..< span.after] & '`' &
          text[span.after .. ^1]
      inc count
  for fault in p.faults:
    if fault.kind == KindFault.Capital:
      text[fault.at] = text[fault.at].toUpperAscii
      inc count
  (text, count)


func fixed(path, source: string, is_full: bool): Fix =
  ## Write each fix of lines of source, line by line, where it widens no line past `LINE_MAX`.
  var lines = source.split('\n')
  for p in source.prose(is_full):
    let
      given = lines[p.line]
      tail = given[p.start + p.text.len .. ^1]
      is_wide = (given[0 ..< p.start] & p.shaped(false)[0] & tail).isWide and not given.isWide
      (text, count) = p.shaped(is_wide or p.is_held)
    lines[p.line] = given[0 ..< p.start] & text & tail
    for _ in 1 .. count: result.fixed.add initReport(path, p.line + 1, Rule.FormComment)
  result.source = lines.join("\n")


func checkClaims*(path, source: string): seq[Report] =
  ## Report claim of comment off its form, and path, literal or name of comment out of backticks.
  ##   Static pass of `curator/audit` calls it too (`prose.nim` there, `D1 a` on #443).
  let lines = source.split('\n')
  for p in source.prose(is_full = true): result.add reports(path, lines[p.line], p)


func checkBackticks*(path, source: string): seq[Report] =
  ## Report path, literal or name of comment out of backticks alone.
  ##   It runs only where comments keep their own language.
  let lines = source.split('\n')
  for p in source.prose(is_full = false): result.add reports(path, lines[p.line], p)


func fixClaims*(path, source: string): Fix =
  ## Write capital, period and backticks check reports, where fix is not cut and widens no line.
  fixed(path, source, is_full = true)


func fixBackticks*(path, source: string): Fix =
  ## Write backticks check reports alone, where comments keep their own language.
  fixed(path, source, is_full = false)
