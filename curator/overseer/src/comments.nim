## Extract comment text from source by syntax, one record per physical line.
##   Hand-written scanners, not language parsers.
##     Each tracks only what hides `#` or `//` (string, char, template literals).
##     That much is enough to find comments, and nothing more.
##   Every scanner feeds one accumulator: text gathers per line, newline flushes.
##
##   Cost: slash after `++`, `--` or block comment opens regex literal, though it divides there.
##     Slash after `)` or `}` divides, though regex literal can stand there.
##     Either misreads no further than end of its line.
##   Cost: string of Kotlin that opens with several `$` reads each `${` as template.
##     It holds text there, so only quote inside such braces misreads.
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

func isPattern(source: string, i: int): bool =
  ## Decide whether slash at `i` opens regex literal of TypeScript, rather than divides.
  ##   Slash divides operand before it, i.e. name, number, literal or closed bracket.
  var j = i - 1
  while j >= 0 and source[j] in Whitespace: dec j
  if j < 0: return true
  if source[j] notin CHARS_IDENT: return source[j] notin {')', ']', '}', '"', '\'', '`', '$'}
  let last = j
  while j >= 0 and source[j] in CHARS_IDENT: dec j
  source[j + 1 .. last] in WORDS_VALUE


func scanSlash(source: string, as_kotlin = false): seq[Comment] =
  ## Scan TypeScript: `//` line, `/* */` block, string, template and regex literals.
  ##   C, C++ and schemas of protobuf hold no more than that.
  ##   Kotlin nests blocks, spells raw string as `"""`, and holds templates in each string.
  ##     Its backticks quote name, and it has no regex literal.
  ##   Template `${}` of literal holds code again, with literals and comments of its own.
  ##     So states stack, and each code state counts its open braces.
  type State {.pure.} = enum
    Code, StrDouble, StrSingle, StrTemplate, StrRaw, Name, Pattern, PatternClass, Line, Block
  const states_line = {
    State.StrDouble, State.StrSingle, State.Name, State.Pattern, State.PatternClass, State.Line,
  }  # States that end with their line.
  var
    scan = Scan(line: 1)
    states = @[State.Code]  # Innermost state comes last, and block inside block is one more.
    braces = @[0]  # Open braces of each code state in `states`.
    is_line_start = false
    i = 0
  let n = source.len
  template at(k: int): char = (if k < n: source[k] else: '\0')
  template enter(entered: State, count: int) =
    ## Enter state from opener of `count` characters.
    states.add entered
    i += count
  template leave(count: int) =
    ## Return to state around this one, past closer of `count` characters.
    discard states.pop
    i += count
  template enterTemplate() =
    ## Enter code of template from its `${`.
    braces.add 0
    enter(State.Code, 2)
  template escape() =
    ## Pass escaped character; escaped newline continues literal, and still counts its line.
    if at(i + 1) == '\n': scan.flush
    i += 2
  while i < n:
    let c = source[i]

    # Newline ends line comment, quoted string and regex literal; block and template survive it.
    if c == '\n':
      while states[^1] in states_line: leave(0)
      is_line_start = states[^1] == State.Block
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
        elif not as_kotlin and source.isPattern(i): enter(State.Pattern, 1)
        else: inc i
      of '"':
        if as_kotlin and at(i + 1) == '"' and at(i + 2) == '"': enter(State.StrRaw, 3)
        else: enter(State.StrDouble, 1)
      of '\'': enter(State.StrSingle, 1)
      of '`': enter((if as_kotlin: State.Name else: State.StrTemplate), 1)
      of '{':
        inc braces[^1]
        inc i
      of '}':
        # Brace that closes none ends template, and is passed over outside one.
        if braces[^1] == 0 and states.len > 1:
          discard braces.pop
          leave(1)
        else:
          braces[^1] = max(braces[^1] - 1, 0)
          inc i
      else: inc i
    of State.StrDouble, State.StrSingle, State.StrTemplate:
      let
        closer = case states[^1]
          of State.StrDouble: '"'
          of State.StrSingle: '\''
          else: '`'
        holding = if as_kotlin: State.StrDouble else: State.StrTemplate
      if c == '\\': escape()
      elif c == closer: leave(1)
      elif states[^1] == holding and c == '$' and at(i + 1) == '{': enterTemplate()
      else: inc i
    of State.StrRaw:
      # Last three quotes of run close raw string, so ones before them are its text.
      var quotes = 0
      while at(i + quotes) == '"': inc quotes
      if quotes >= 3: leave(quotes)
      elif c == '$' and at(i + 1) == '{': enterTemplate()
      else: i += max(quotes, 1)
    of State.Name:
      if c == '`': leave(1)
      else: inc i
    of State.Pattern:
      # Slash inside class of characters closes nothing.
      if c == '\\': escape()
      elif c == '[': enter(State.PatternClass, 1)
      elif c == '/': leave(1)
      else: inc i
    of State.PatternClass:
      if c == '\\': escape()
      elif c == ']': leave(1)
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
        leave(2)
      elif as_kotlin and c == '/' and at(i + 1) == '*':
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
  ## Extract comments of source under syntax; none for `Syntax.None`.
  case syntax
  of Syntax.None: @[]
  of Syntax.Nim: source.scanNim
  of Syntax.Hash: source.scanHash
  of Syntax.HashSpaced: source.scanHashSpaced
  of Syntax.HashLeading: source.scanHashLeading
  of Syntax.Slash, Syntax.TypeScript: source.scanSlash
  of Syntax.Kotlin: source.scanSlash(as_kotlin = true)
  of Syntax.Xml: source.scanXml
