## Extract comment text from source by syntax, one record per physical line.
##   Hand-written scanners, not language parsers.
##     Each tracks only what hides `#` or `//` (string, char, template literals).
##     That much is enough to find comments, and nothing more.
##   Every scanner feeds one accumulator: text gathers per line, newline flushes.
##
##   Cost: slash of TypeScript after `}` opens regex literal, though it can divide object there.
##     It does so only where second slash closes literal on that line, so misread ends there too,
##         unless that literal hides opener of block comment.
##   Cost: raw string of C++, `R"(…)"`, reads as plain one, so quote inside it ends it.
##   Cost: markup scanner reads `<!-- -->` only.
##     So comments inside `<script>` and `<style>` stay unread.
##     Markup hosted in Nim string already carries same blind spot.
##   Cost: Nim generalized raw strings (`r"..."`, `fmt"..."`) detected by identifier character
##       before quote.
##     `"` after operator is plain string, matching lexer.
##   Cost: unterminated plain string ends at newline, as lexer would reject it anyway.
##   Cost: one scanner reads YAML and protobuf text.
##     Only YAML reads `\'` inside single quotes as backslash and close.
##     So `\'` there ends string of protobuf text early.

{.experimental: "strictFuncs".}

import std/strutils
import ./kinds


type  #  Define comment that scanner finds, and what scanner carries from line to line.
  Comment* = object  ## Define comment text found on one line, markers stripped.
    line*: int  ## Locate text by one-based line.
    text*: string  ## Hold comment text, markers removed, whitespace collapsed to single spaces.

  Scan = object  ## Define scanner accumulator: current line, pending text, emitted comments.
    line: int
    text: string
    comments: seq[Comment]


const  #  List characters of identifiers, and words that take value after them.
  CHARS_IDENT = {'a' .. 'z', 'A' .. 'Z', '0' .. '9', '_'}
    ## List characters that may precede quote in Nim generalized raw string literal.
  CHARS_NAME = CHARS_IDENT + {'$', '\x80' .. '\xff'}
    ## List characters of name in TypeScript, where each byte past ASCII is part of letter.
  WORDS_VALUE = [
    "await", "case", "delete", "do", "else", "in", "instanceof", "new", "of", "return", "throw",
    "typeof", "void", "yield",
  ]
    ## List words of TypeScript that no operand ends with, so slash after one opens literal.


func flush(scan: var Scan) =
  ## Emit pending line text when non-blank, whitespace runs collapsed, then advance line.
  let text = scan.text.splitWhitespace.join(" ")
  if text.len > 0: scan.comments.add Comment(line: scan.line, text: text)
  scan.text = ""
  inc scan.line


func addText(scan: var Scan, text: string) =
  ## Append text to pending line, space-separated from earlier comment on same line.
  if scan.text.len > 0 and text.len > 0: scan.text.add ' '
  scan.text.add text



#[ Nim ]#

func scanNim(source: string): seq[Comment] =
  ## Scan Nim: line comments, nesting block comments, string and char literals.
  type State {.pure.} = enum Code, Str, StrTriple, StrRaw, Line, Block
  var
    scan = Scan(line: 1)
    state = State.Code
    depth = 0
    i = 0
  let n = source.len
  template at(k: int): char = (if k < n: source[k] else: '\0')
  while i < n:
    let c = source[i]

    # Newline ends line comment and plain strings; block and triple forms survive it.
    if c == '\n':
      if state in {State.Line, State.Str, State.StrRaw}: state = State.Code
      scan.flush
      inc i
      continue

    case state
    of State.Code:
      if c == '#':
        if at(i + 1) == '[' or (at(i + 1) == '#' and at(i + 2) == '['):
          state = State.Block
          depth = 1
          i += (if at(i + 1) == '[': 2 else: 3)
        else:
          state = State.Line
          while i < n and source[i] == '#': inc i
        continue
      if c == '"':
        if at(i + 1) == '"' and at(i + 2) == '"':
          state = State.StrTriple
          i += 3
          continue
        state = if i > 0 and source[i - 1] in CHARS_IDENT: State.StrRaw else: State.Str
      elif c == '\'' and not (i > 0 and source[i - 1] in CHARS_IDENT):
        # Skip char literal when closing quote sits within short window; else treat as code.
        var j = i + 1
        if at(j) == '\\': inc j
        var k = j + 1
        while k < n and k <= i + 8 and source[k] != '\'' and source[k] != '\n': inc k
        if at(k) == '\'':
          i = k + 1
          continue
      inc i
    of State.Str:
      if c == '\\': i += 2
      else:
        if c == '"': state = State.Code
        inc i
    of State.StrTriple:
      if c == '"' and at(i + 1) == '"' and at(i + 2) == '"':
        # Extra quotes after closing triple belong to string, per lexer.
        var k = i + 3
        while at(k) == '"': inc k
        i = k
        state = State.Code
      else: inc i
    of State.StrRaw:
      if c == '"':
        if at(i + 1) == '"': i += 2
        else:
          state = State.Code
          inc i
      else: inc i
    of State.Line:
      scan.text.add c
      inc i
    of State.Block:
      if c == '#' and at(i + 1) == '[':
        inc depth
        i += 2
      elif c == ']' and at(i + 1) == '#':
        dec depth
        i += 2
        while at(i) == '#': inc i
        if depth == 0:
          state = State.Code
          scan.text.add ' '
      else:
        scan.text.add c
        inc i
  scan.flush
  scan.comments



#[ Hash Families ]#

func scanHash(source: string): seq[Comment] =
  ## Scan cfg: `#` opens comment anywhere unless escaped as `\#`.
  var scan = Scan(line: 1)
  for line in source.splitLines:
    var i = 0
    while i < line.len:
      if line[i] == '#' and not (i > 0 and line[i - 1] == '\\'):
        scan.addText line[i + 1 .. ^1]
        break
      inc i
    scan.flush
  scan.comments


func scanHashSpaced(source: string): seq[Comment] =
  ## Scan YAML or protobuf text: `#` opens comment at line start or after whitespace, unquoted.
  ##   Backslash inside double quotes escapes next character, as both formats read it.
  ##     So `\"` keeps string open.
  ##   Inside single quotes it escapes none, as YAML reads it.
  var scan = Scan(line: 1)
  for line in source.splitLines:
    var
      is_single = false
      is_double = false
      is_escaped = false
    for i, c in line:
      if is_escaped: is_escaped = false
      elif c == '\\' and is_double: is_escaped = true
      elif c == '"' and not is_single: is_double = not is_double
      elif c == '\'' and not is_double: is_single = not is_single
      elif c == '#' and not is_single and not is_double and
          (i == 0 or line[i - 1] in {' ', '\t'}):
        scan.addText line[i + 1 .. ^1]
        break
    scan.flush
  scan.comments


func scanHashLeading(source: string): seq[Comment] =
  ## Scan gitignore-like files: `#` as first non-blank character opens comment.
  var scan = Scan(line: 1)
  for line in source.splitLines:
    let s = line.strip(trailing = false)
    if s.startsWith("#"): scan.addText s[1 .. ^1]
    scan.flush
  scan.comments



#[ Slash ]#

func wordLast(code: string, last: int): string =
  ## Read word that ends code at `last`, past blanks; empty where other character stands there.
  var at = last
  while at >= 0 and code[at] in Whitespace: dec at
  var opening = at + 1
  while opening > 0 and code[opening-1] in CHARS_NAME: dec opening
  code[opening..at]


func isHead(code: string): bool = code.wordLast(code.high) in ["for", "if", "while", "with"]
  ## Decide whether bracket after code opens head of statement, so slash past it opens literal.


func isNumber(code: string): bool =
  ## Decide whether code ends with number right before quote, which then parts its digits.
  code.len > 0 and code[^1] in HexDigits and code.wordLast(code.high)[0] in Digits


func isValue(code: string, last: int): bool =
  ## Decide whether code up to `last` ends with value, so that slash after it divides.
  ##   Code holds each literal as `"`, and `)` that closes head of statement as `;`.
  var at = last
  while at >= 0 and code[at] in Whitespace: dec at
  if at < 0: return false
  case code[at]
  of '"', ')', ']': true
  of '.': at > 0 and code[at-1] in Digits  # `1.` is number.
  of '!': at > 0 and code[at-1] notin Whitespace and code.isValue(at - 1)  # `a!` asserts value.
  of '+', '-': at > 0 and code[at-1] == code[at] and code.isValue(at - 2)  # `a++` is value.
  elif code[at] in CHARS_NAME:
    let word = code.wordLast(at)
    word notin WORDS_VALUE or (at >= word.len and code[at-word.len] == '.')  # `a.in` is property.
  else: false


func stopPattern(source: string, i: int): int =
  ## Find end of regex literal whose slash stands at `i`; `i` itself where its line ends first.
  ##   Slash inside class of characters closes nothing.
  var
    is_class = false
    at = i + 1
  while at < source.len and source[at] != '\n':
    case source[at]
    of '\\': inc at
    of '[': is_class = true
    of ']': is_class = false
    of '/':
      if not is_class: return at + 1
    else: discard
    inc at
  i


func scanSlash(source: string, syntax: Syntax): seq[Comment] =
  ## Scan `//` line and `/* */` block of C, C++, schema of protobuf, TypeScript and Kotlin.
  ##   Template `${}` of literal holds code again, with literals and comments of its own.
  ##     So states stack, and each code state counts its open braces.
  ##   TypeScript holds templates between backticks, and regex literals.
  ##   Kotlin nests blocks, spells raw string as `"""`, and holds templates in each string.
  ##     Its backticks quote name, and each `$` before string asks for one more in its templates.
  type State {.pure.} = enum
    Code, StrDouble, StrSingle, StrTemplate, StrRaw, Name, Line, Block
  const states_line = {State.StrDouble, State.StrSingle, State.Name, State.Line}
    #  Hold states that end with their line.
  let
    is_kotlin = syntax == Syntax.Kotlin
    is_script = syntax == Syntax.TypeScript
    n = source.len
  var
    scan = Scan(line: 1)
    states = @[State.Code]  # Innermost state comes last, and block inside block is one more.
    braces = @[0]  # Open braces of each code state in `states`.
    dollars = @[0]  # Count of `$` that opens template, for each open string of Kotlin.
    heads: seq[bool]  # Whether each open bracket opens head of statement, as that of `if`.
    code = ""  # Code read so far, as `isValue` takes it.
    is_line_start = false
    i = 0
  template at(k: int): char = (if k < n: source[k] else: '\0')
  template enter(entered: State, count: int) =
    ## Enter state from opener of `count` characters.
    states.add entered
    i += count
  template leave(count: int) =
    ## Return to state around this one, past closer of `count` characters.
    discard states.pop
    i += count
  template enterString(entered: State, count: int) =
    ## Enter string of Kotlin, whose templates open with as many `$` as stand before it.
    var asked = 0
    while i - asked > 0 and source[i-asked-1] == '$': inc asked
    dollars.add max(asked, 1)
    enter(entered, count)
  template enterTemplate(count: int) =
    ## Enter code of template, past opener of `count` characters.
    braces.add 0
    code.add '{'
    enter(State.Code, count)
  template leaveString(count: int) =
    ## Leave literal, which stands in code as one value.
    code.add '"'
    if is_kotlin and states[^1] in {State.StrDouble, State.StrRaw}: discard dollars.pop
    leave(count)
  template passDollars() =
    ## Pass run of `$` in string of Kotlin; enter template where enough of them open one.
    var run = 0
    while at(i + run) == '$': inc run
    if run >= dollars[^1] and at(i + run) == '{': enterTemplate(run + 1) else: i += run
  template escape() =
    ## Pass escaped character; escaped newline continues literal, and still counts its line.
    if at(i + 1) == '\n': scan.flush
    i += 2
  while i < n:
    let c = source[i]

    # Newline ends line comment, quoted string and name; block, template and raw string go on.
    if c == '\n':
      if is_kotlin and states[^1] == State.StrDouble: discard dollars.pop
      if states[^1] in states_line: leave(0)
      is_line_start = states[^1] == State.Block
      code.add ' '
      scan.flush
      inc i
      continue

    case states[^1]
    of State.Code:
      case c
      of '/':
        if at(i + 1) == '/': enter(State.Line, 2)
        elif at(i + 1) == '*':
          # Opener counts as line start so documentation `/**` sheds its second star.
          is_line_start = true
          enter(State.Block, 2)
        else:
          let stop = if is_script and not code.isValue(code.high): source.stopPattern(i) else: i
          code.add (if stop > i: '"' else: c)
          i = max(stop, i + 1)
      of '"':
        if not is_kotlin: enter(State.StrDouble, 1)
        elif at(i + 1) == '"' and at(i + 2) == '"': enterString(State.StrRaw, 3)
        else: enterString(State.StrDouble, 1)
      of '\'':
        # Quote inside number of C++ parts its digits, as in `1'000`.
        if code.isNumber: inc i
        else: enter(State.StrSingle, 1)
      of '`': enter((if is_kotlin: State.Name else: State.StrTemplate), 1)
      of '{':
        code.add c
        inc braces[^1]
        inc i
      of '}':
        # Brace that closes none ends template.
        if braces[^1] == 0 and states.len > 1:
          discard braces.pop
          leave(1)
        else:
          code.add c
          dec braces[^1]
          inc i
      of '(':
        heads.add code.isHead
        code.add c
        inc i
      of ')':
        code.add (if heads.len > 0 and heads.pop: ';' else: c)
        inc i
      else:
        code.add c
        inc i
    of State.StrDouble, State.StrSingle, State.StrTemplate:
      let closer = case states[^1]
        of State.StrDouble: '"'
        of State.StrSingle: '\''
        else: '`'
      if c == '\\': escape()
      elif c == closer: leaveString(1)
      elif is_kotlin and states[^1] == State.StrDouble and c == '$': passDollars()
      elif states[^1] == State.StrTemplate and c == '$' and at(i + 1) == '{': enterTemplate(2)
      else: inc i
    of State.StrRaw:
      # Last three quotes of run close raw string, so ones before them are its text.
      var quotes = 0
      while at(i + quotes) == '"': inc quotes
      if quotes >= 3: leaveString(quotes)
      elif c == '$': passDollars()
      else: i += max(quotes, 1)
    of State.Name:
      if c == '`': leaveString(1)
      else: inc i
    of State.Line:
      scan.text.add c
      inc i
    of State.Block:
      # Drop leading `*` of continuation lines, as documentation comments indent them.
      if is_line_start and c in {' ', '\t'}:
        inc i
        continue
      if is_line_start and c == '*' and at(i + 1) != '/':
        is_line_start = false
        inc i
        continue
      is_line_start = false
      if c == '*' and at(i + 1) == '/':
        scan.text.add ' '
        code.add ' '
        leave(2)
      elif is_kotlin and c == '/' and at(i + 1) == '*':
        scan.text.add ' '
        enter(State.Block, 2)
      else:
        scan.text.add c
        inc i
  scan.flush
  scan.comments



#[ Xml ]#

func scanXml(source: string): seq[Comment] =
  ## Scan HTML and SVG: `<!-- -->` block, spanning lines, several per line.
  var
    scan = Scan(line: 1)
    is_comment = false
    i = 0
  let n = source.len
  template at(k: int): char = (if k < n: source[k] else: '\0')
  while i < n:
    let c = source[i]
    if c == '\n':
      scan.flush
      inc i
      continue
    if is_comment:
      if c == '-' and at(i + 1) == '-' and at(i + 2) == '>':
        is_comment = false
        scan.text.add ' '
        i += 3
      else:
        scan.text.add c
        inc i
    elif c == '<' and at(i + 1) == '!' and at(i + 2) == '-' and at(i + 3) == '-':
      is_comment = true
      i += 4
    else:
      inc i
  scan.flush
  scan.comments



#[ Dispatch ]#

func comments*(source: string, syntax: Syntax): seq[Comment] =
  ## Extract comments of source under syntax; none for `Syntax.None` and `Syntax.Binary`.
  case syntax
  of Syntax.Binary, Syntax.None: @[]
  of Syntax.Nim: source.scanNim
  of Syntax.Hash: source.scanHash
  of Syntax.HashSpaced: source.scanHashSpaced
  of Syntax.HashLeading: source.scanHashLeading
  of Syntax.Slash, Syntax.TypeScript, Syntax.Kotlin: source.scanSlash(syntax)
  of Syntax.Xml: source.scanXml
