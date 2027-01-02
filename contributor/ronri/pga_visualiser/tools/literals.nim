## Find each word that source of front-end writes itself, instead of naming row of catalogue.
##   Catalogue is only useful while it is whole (Article XIII.9).
##     Word left beside it is copy that drifts, and that second language never reaches.
##   Reads source as text, as `catalogue` does: build script compiles no project code (#385).
##   Four rules, since four kinds of source put words in front of reader.
##     Markup: each text and each attribute that reader meets names token, or holds no word.
##       So does text that style sheet adds through `content`.
##     Script: no literal stands where script hands text to page, and no sentence stands anywhere.
##       Script is full of selectors, class names and assertion messages, so other literals pass.
##       Cost: label that travels through variable first is not seen here.
##       Drive's false language sees it where one of its states shows it (`drive/words.ts`).
##     Module whose every literal reader can meet: no literal holds word at all, but for
##       assertions, Dear ImGui ids and literals kept by name in `LITERALS_KEPT`.
##     Module full of options and paths, as bridge and entry point of window are: rule of script.
##       Cost: label that travels through variable first passes, and no drive sees one of window.
##   Word is two letters in row, so unit, figure and single key pass as notation.
##     Cost: unit of two letters, as `ms`, is refused, and goes to catalogue beside its figure.
##   Pure, so suite holds each rule to examples of its own on both backends.

{.experimental: "strictFuncs".}

import std/[parseutils, strutils]



#[ Type Definitions ]#

type  #  Define source with its literals taken out, and one word found in it.
  Dialect* {.pure.} = enum  ## Define languages front-ends are written in.
    Nim, Script

  Quoted = tuple[first, last: int, text: string]
    ## Define one literal: index of each of its quotes, and text it spells.

  Scanned = object  ## Define source as code alone, beside its literals.
    code: string  ## Hold source with every comment and literal blanked, at same indices.
    quoted: seq[Quoted]  ## List literals in order.

  Finding* = tuple[line: int, text: string]  ## Define one word found: its line, and its text.



#[ Rule Configuration ]#

const  #  Name where each kind of source hands text to reader.
  ATTRIBUTES_SHOWN = [
    "alt", "aria-description", "aria-label", "aria-roledescription", "aria-valuetext", "label",
    "placeholder", "title",
  ]
    ## List attributes of markup that reader or screen reader meets.

  MARK_KEPT = "translate=\"no\""
    ## Mark element whose text is no shown word: data, notation, or name that code declares.
    ##   Standard attribute of HTML for exactly that, so browser's own translator reads it too.

  CALLS_SCRIPT = [
    ".after(", ".append(", ".before(", ".prepend(", ".replaceChildren(", "Option(",
    "SceneUnread(", "alert(", "confirm(", "createTextNode(", "fillText(", "insertAdjacentHTML(",
    "insertAdjacentText(", "prompt(", "setCustomValidity(", "strokeText(", "toast(",
    "toastWithLink(", "writeText(",
  ]
    ## List calls through which script hands text to page.

  WRITES_SCRIPT = [
    ".alt", ".ariaLabel", ".innerHTML", ".innerText", ".label", ".placeholder", ".text",
    ".textContent", ".title",
  ]
    ## List properties through which script hands text to page.

  CALLS_AUTHOR = ["Error(", "console.error(", "console.info(", "console.log(", "console.warn("]
    ## List calls of script whose text is for person who works on code (Article XIII.2).

  CALLS_WINDOW = ["panel.say("]
    ## List calls through which entry point of window hands text to it, beside those of `gui`.

  CALLS_BRIDGE = ["appendChars(", "cstring(", "textShown(", "toShown("]
    ## List calls through which bridge hands text to page.

  CALLS_NAMING = [
    "compileOption(", "elementById(", "elementIfPresent(", "getEnv(", "querySelector(",
    "querySelectorAll(",
  ]
    ## List calls whose literal names thing that code looks up, wherever they stand.

  STATEMENTS_DEVELOPER = ["assert", "doAssert", "echo", "error", "raise", "warning"]
    ## List statements whose text is for person who works on code (Article XIII.2).

  LITERALS_KEPT = [
    ".pgascene", ".rgascene", "PGAS", "RGAS", "afterbegin", "afterend", "beforebegin", "beforeend",
  ]
    ## List literals that name format of scene file, or place that markup is set in.



#[ Scanning ]#

func isWords*(text: string): bool =
  ## Report whether text holds word: two letters in row.
  ##   Letter past ASCII counts, so `é` does; notation of catalogue is symbols and digits.
  for i in 1..text.high:
    if text[i-1].isAlphaAscii and text[i].isAlphaAscii: return true
  false


func lineAt(source: string, at: int): int =
  ## Count line that index `at` stands on, from one.
  1 + source[0..<at].count('\n')


func clear(code: var string; first, last: int) =
  ## Write spaces over span of code, both ends included, and keep its line breaks.
  for i in first..min(last, code.high):
    if code[i] != '\n': code[i] = ' '


func isOpeningPattern(code: string, at: int): bool =
  ## Report whether `/` at index opens pattern rather than dividing.
  ##   Divisor follows operand: name, figure or closing bracket.
  var before = at - 1
  while before >= 0 and code[before] in {' ', '\n'}: dec before
  before < 0 or code[before] notin IdentChars + {')', ']', '"', '\'', '`'}


func endQuoted(source: string, at: int, dialect: Dialect): int =
  ## Find index of last character of literal that opens at `at`.
  let quote = source[at]
  if dialect == Dialect.Nim and source.continuesWith("\"\"\"", at):
    let closed = source.find("\"\"\"", at + 3)
    return if closed < 0: source.high else: closed + 2
  let is_raw = dialect == Dialect.Nim and at > 0 and source[at-1] in IdentChars
  var i = at + 1
  while i < source.len and source[i] != quote:
    if source[i] == '\\' and not is_raw: inc i
    inc i
  min(i, source.high)


func endEscape(source: string, at: int): int =
  ## Find last character of escape that backslash at `at` opens.
  ##   Code point is written three ways: `\u{1D7CF}`, `\u2026` and `\x0B`.
  if source.continuesWith("u{", at + 1): return source.find('}', at)
  let digits =
    if source.continuesWith("u", at + 1): 4
    elif source.continuesWith("x", at + 1): 2
    else: 0
  at + 1 + digits


func textQuoted(source: string, first, last: int): string =
  ## Read text of literal, with escapes and interpolations taken out.
  ##   Template and format string interpolate; no other literal does.
  let opening =
    if source[first] == '`': "${"
    elif first > 0 and source[first-1] == '&': "{"
    else: ""
  var
    i = first + 1
    depth = 0
  while i < last:
    if depth == 0 and opening.len > 0 and source.continuesWith(opening, i):
      depth = 1
      inc i, opening.len
      continue
    if depth == 0 and source[i] == '\\':
      i = source.endEscape(i) + 1
      continue
    if depth > 0:
      if source[i] == '{': inc depth
      elif source[i] == '}': dec depth
    else: result.add source[i]
    inc i


func scanned(source: string, dialect: Dialect): Scanned =
  ## Split source into its code and its literals.
  result.code = source
  let quotes = if dialect == Dialect.Nim: {'"'} else: {'"', '\'', '`'}
  var i = 0
  while i < source.len:
    let c = source[i]
    var last = i
    if dialect == Dialect.Script and source.continuesWith("/*", i):
      let closed = source.find("*/", i + 2)
      last = if closed < 0: source.high else: closed + 1
      result.code.clear(i, last)
    elif (dialect == Dialect.Script and source.continuesWith("//", i)) or
        (dialect == Dialect.Nim and c == '#'):
      let closed = source.find('\n', i)
      last = if closed < 0: source.high else: closed - 1
      result.code.clear(i, last)
    elif dialect == Dialect.Nim and c == '\'' and i + 2 < source.len and
        (source[i+2] == '\'' or source[i+1] == '\\'):
      last = source.find('\'', i + 2)  # Character, never word.
      result.code.clear(i, last)
    elif c in quotes:
      last = source.endQuoted(i, dialect)
      result.quoted.add (i, last, source.textQuoted(i, last))
      result.code.clear(i, last)
    elif dialect == Dialect.Script and c == '/' and result.code.isOpeningPattern(i):
      last = source.endQuoted(i, dialect)
      result.code.clear(i, last)
    i = last + 1



#[ Markup ]#

func withoutTokens(text: string): string =
  ## Take out what markup writes in place of words: tokens `@NAME:...@` and entities `&...;`.
  var i = 0
  while i < text.len:
    if text[i] in {'@', '&'}:
      let closed = text.find(if text[i] == '@': '@' else: ';', i + 1)
      if closed > i and ' ' notin text[i..closed]:
        i = closed + 1
        continue
    result.add text[i]
    inc i


func endMark(source, mark: string, at: int): int =
  ## Find where `mark` next stands, or end of source where it stands nowhere.
  let found = source.find(mark, at)
  if found < 0: source.len else: found


func wordsTag(tag: string): seq[string] =
  ## List words that shown attributes of one tag hold.
  ##   Button of form wears its `value`, where any other field holds data in it.
  var attributes = @ATTRIBUTES_SHOWN
  for kind in ["button", "reset", "submit"]:
    if tag.startsWith("<input") and ("type=\"" & kind & "\"") in tag: attributes.add "value"
  for attribute in attributes:
    var at = tag.find(attribute & "=\"")
    while at >= 0:
      let
        opened = at + attribute.len + 2
        closed = tag.find('"', opened)
        text = tag[opened..<closed]
      if tag[at-1] in Whitespace and text.withoutTokens.isWords: result.add text
      at = tag.find(attribute & "=\"", closed)


func wordsStyle(style: string): seq[tuple[at: int, text: string]] =
  ## List words that style sheet adds before or after element, through `content`.
  const property = "content: "
  var at = style.find(property)
  while at >= 0:
    let opened = at + property.len
    if style[opened] in {'"', '\''}:
      let text = style[opened+1 ..< style.find(style[opened], opened + 1)]
      if text.isWords: result.add (opened, text)
    at = style.find(property, opened)


func wordsMarkup*(source: string): seq[Finding] =
  ## List words that markup writes itself: in text, and in each attribute that reader meets.
  ##   Script and comment hold none, and style sheet holds those that `wordsStyle` reads.
  ##   Element that carries `MARK_KEPT` is passed over.
  var
    i = 0
    kept = ""  # Tag whose element is passed over, and how many of that name stand open in it.
    depth_kept = 0
  while i < source.len:
    if source[i] != '<':
      let
        next = source.find('<', i)
        closed = if next < 0: source.high else: next - 1
        text = source[i..closed]
      if kept.len == 0 and text.withoutTokens.isWords:
        let lead = text.len - text.strip(trailing = false).len
        result.add (source.lineAt(i + lead), text.strip)
      i = closed + 1
      continue
    if source.continuesWith("<!--", i):
      i = source.endMark("-->", i) + 3
      continue
    let
      closed = source.endMark(">", i)
      tag = source[i..<min(closed + 1, source.len)]
      is_closing = tag.startsWith("</")
      name = tag.strip(chars = {'<', '/'}).split({' ', '\n', '>', '/'})[0].toLowerAscii
    if kept.len > 0:
      if name == kept: depth_kept += (if is_closing: -1 else: 1)
      if depth_kept == 0: kept = ""
    elif not is_closing:
      for text in tag.wordsTag: result.add (source.lineAt(i), text)
      if MARK_KEPT in tag: (kept, depth_kept) = (name, 1)
    i = closed + 1
    if not is_closing and name in ["style", "script"]:
      let ended = source.endMark("</" & name, i)
      if name == "style":
        for (at, text) in source[i..<ended].wordsStyle: result.add (source.lineAt(i + at), text)
      i = ended



#[ Code ]#

func endCall(code: string, at: int): int =
  ## Find bracket that closes one standing at `at`.
  var depth = 0
  for i in at..code.high:
    if code[i] in {'(', '[', '{'}: inc depth
    elif code[i] in {')', ']', '}'}:
      dec depth
      if depth == 0: return i
  code.high


func endWrite(code: string, at: int): int =
  ## Find semicolon that ends assignment standing at `at`, outside every bracket.
  var depth = 0
  for i in at..code.high:
    if code[i] in {'(', '[', '{'}: inc depth
    elif code[i] in {')', ']', '}'}: dec depth
    elif code[i] == ';' and depth == 0: return i
  code.high


func spansCall(code, opening: string): seq[Slice[int]] =
  ## List what stands between brackets of each call that `opening` spells, bracket included.
  ##   Name that `opening` starts with is whole one, rather than end of longer one.
  var at = code.find(opening)
  while at >= 0:
    let opened = at + opening.high
    if opening[0] == '.' or at == 0 or code[at-1] notin IdentChars:
      result.add opened..code.endCall(opened)
    at = code.find(opening, opened)


func spansWrite(code, property: string): seq[Slice[int]] =
  ## List what each assignment to `property` writes, whole or added to what stands.
  ##   `.title ==` compares, and hands nothing over.
  var at = code.find(property)
  while at >= 0:
    let
      named = at + property.len
      opened = named + code[named..^1].skipWhitespace
      assigned = opened + ord(code.continuesWith("+=", opened))
    if code[named] notin IdentChars and code.continuesWith("=", assigned) and
        not code.continuesWith("==", assigned) and not code.continuesWith("=>", assigned):
      result.add assigned..code.endWrite(assigned)
    at = code.find(property, named)


func spansGui(code: string, quoted: openArray[Quoted]): seq[Slice[int]] =
  ## List what each call of `gui` takes: between its brackets, or literal right after its name.
  const module = "gui."
  var at = code.find(module)
  while at >= 0:
    var i = at + module.len
    while i < code.len and code[i] in IdentChars: inc i
    if i < code.len and code[i] == '(': result.add i..code.endCall(i)
    for literal in quoted:
      if literal.first == i + 1: result.add literal.first..literal.last
    at = code.find(module, i)


func isNaming(scan: Scanned, literal: Quoted): bool =
  ## Report whether literal names thing that code looks up or compares, so reader never meets it.
  if literal.text in LITERALS_KEPT or literal.text.startsWith("##"): return true
  let
    before = scan.code[0..<literal.first].strip(leading = false)
    after = scan.code[literal.last+1..^1].strip(trailing = false)
  for call in CALLS_NAMING:
    if before.endsWith(call): return true
  # Literal alone in brackets glued to name is key, and one beside `==` is compared.
  if before.endsWith("[") and after.startsWith("]"):
    return before.len > 1 and before[^2] in IdentChars + {')', ']'}
  for sign in ["==", "!="]:
    if before.endsWith(sign) or after.startsWith(sign): return true
  false


func found(source: string, scan: Scanned, spans: openArray[Slice[int]]): seq[Finding] =
  ## List each word that literal inside any of `spans` holds, each literal once.
  ##   Literal that spells markup is read as markup, so its tags and classes pass.
  for literal in scan.quoted:
    var is_inside = false
    for span in spans: is_inside = is_inside or literal.first in span
    if not is_inside or not literal.text.isWords or scan.isNaming(literal): continue
    let line = source.lineAt(literal.first)
    if '<' in literal.text:
      for (_, text) in literal.text.wordsMarkup: result.add (line, text)
    else: result.add (line, literal.text)


func isSentence(text: string): bool =
  ## Report whether text reads as sentence: words from capital letter to mark that ends one.
  text.isWords and ' ' in text and text[0] in {'A'..'Z'} and
      (text[^1] in {'.', '!', '?'} or text.endsWith("…"))


func statementAt(code: string, at: int): string =
  ## Read opening of statement that index `at` belongs to.
  ##   Statement goes on past line that ends in comma, operator or open bracket, as Nim reads it.
  var first = code.rfind('\n', last = at) + 1
  while first > 0:
    let
      above = code.rfind('\n', last = max(0, first - 2)) + 1
      line = code[above..<first].strip
    if line.len == 0 or line[^1] notin {',', '&', '(', '[', '='} and
        not line.endsWith(" and") and not line.endsWith(" or"):
      break
    first = above
  code[first..at].strip(trailing = false)


func isDeveloper(statement: string): bool =
  ## Report whether statement is for person who works on code, alone or after colon that opens it.
  if "{." in statement and ".}" notin statement: return true  # Pragma, as `error` is.
  for opening in STATEMENTS_DEVELOPER:
    var at = statement.find(opening)
    while at >= 0:
      let
        after = at + opening.len
        is_opened = at == 0 or statement[0..<at].endsWith(": ")
      if is_opened and (after > statement.high or statement[after] notin IdentChars): return true
      at = statement.find(opening, after)
  false


func spansSentence(scan: Scanned): seq[Slice[int]] =
  ## List each sentence of Nim source but those for person who works on code.
  for literal in scan.quoted:
    if literal.text.isSentence and not scan.code.statementAt(literal.first).isDeveloper:
      result.add literal.first..literal.last


func wordsScript*(source: string): seq[Finding] =
  ## List words that script writes itself where it hands text to page.
  ##   Sentence counts wherever it stands, but in call for person who works on code.
  let scan = source.scanned(Dialect.Script)
  var spans, spans_author: seq[Slice[int]]
  for call in CALLS_SCRIPT: spans.add scan.code.spansCall(call)
  for property in WRITES_SCRIPT: spans.add scan.code.spansWrite(property)
  for call in CALLS_AUTHOR: spans_author.add scan.code.spansCall(call)
  # Attribute is named by first argument, so call counts where that names shown one.
  for span in scan.code.spansCall("setAttribute("):
    for literal in scan.quoted:
      if literal.first in span and literal.text in ATTRIBUTES_SHOWN:
        spans.add literal.last+1..span.b
  for literal in scan.quoted:
    var is_author = false
    for span in spans_author: is_author = is_author or literal.first in span
    if not is_author and literal.text.isSentence: spans.add literal.first..literal.last
  source.found(scan, spans)


func wordsWindow*(source: string): seq[Finding] =
  ## List words that entry point of window writes itself where it hands text to window.
  ##   Sentence counts wherever it stands, as in script.
  let scan = source.scanned(Dialect.Nim)
  var spans = scan.code.spansGui(scan.quoted) & scan.spansSentence
  for call in CALLS_WINDOW: spans.add scan.code.spansCall(call)
  source.found(scan, spans)


func wordsBridge*(source: string): seq[Finding] =
  ## List words that bridge writes itself where it hands text to page.
  ##   Sentence counts wherever it stands, as in script.
  let scan = source.scanned(Dialect.Nim)
  var spans = scan.spansSentence
  for call in CALLS_BRIDGE: spans.add scan.code.spansCall(call)
  source.found(scan, spans)


func wordsModule*(source: string): seq[Finding] =
  ## List words of module whose every literal reader can meet.
  ##   Passed over: Dear ImGui id, statement for person who works on code, pragma, and literal
  ##   that names thing (`isNaming`).
  let scan = source.scanned(Dialect.Nim)
  for literal in scan.quoted:
    if not literal.text.isWords or scan.isNaming(literal): continue
    if scan.code.statementAt(literal.first).isDeveloper: continue
    result.add (source.lineAt(literal.first), literal.text)
