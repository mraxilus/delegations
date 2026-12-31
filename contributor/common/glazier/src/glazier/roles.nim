## Find each literal of code, and what code does with it: show it, look something up, or report.
##   Shared by `literals.nim`, which gives its findings; `Conventions` alone is part of surface.
##     Each other `*` below lets that module reach name.
##   Code is read as text, and never compiled, so build of any compiler can ask.
##     Comments and texts are blanked first, so that bracket or name in one counts for nothing.
##     Then one walk keeps brackets, commands and writes that stand open, innermost last.
##       First of them that says something about literal, from inside out, decides.
##   Cost: code is no tree here, so operand of comparison is known by its neighbours alone.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils]

import ./[markup, words]


type  #  Define what project says of its code, and code on its way to roles.
  Call* = tuple[name: string, arguments: Slice[int]]
    ## Define routine that hands text to reader, and which of its arguments do, counted from 0.
    ##   Name stands without bracket, and may be path, as `panel.say`; `gui.` is all of module.
    ##   Name that opens with dot is that of method alone, as `.append`.

  Conventions* = object  ## Define what code of project does with text, beside what page does.
    calls_showing*: seq[Call]  ## List routines that hand text to reader.
    calls_naming*: seq[string]  ## List routines whose literal names thing that they look up.
    calls_author*: seq[string]  ## List routines whose text is for person who works on code.
    literals_kept*: seq[string]  ## List whole texts that are name, format or notation.

  Dialect* {.pure.} = enum  ## Define languages of code that are read.
    Nim, Script

  Role* {.pure.} = enum
    ## Define what code does with literal: nothing that is known, or show it.
    ##   Or it names thing by it, where whole sentence is no name and still counts.
    ##   Or it is exempt: text is for person who works on code, or code compares it or keeps it.
    Loose, Shown, Named, Exempt

  Literal* = object  ## Define one literal of code.
    first*, last*: int  ## Hold index of each of its quotes.
    text*: string  ## Hold what it spells, with `VALUE` for each value that it takes in.
    role*: Role

  Scan* = object  ## Define source as code alone, beside its literals.
    code*: string  ## Hold source with comments and texts blanked, at same indices.
    literals*: seq[Literal]  ## List literals in order of their first quotes.

  Frame = object  ## Define what stands open around place in code: bracket, call or write.
    bracket: char  ## Hold its bracket, or blank for what ends with its statement.
    name: string  ## Hold path that stands before it, or none where it is no call.
    named: string  ## Hold text of literal that names attribute, as it stands or converted.
    argument, indent: int  ## Count commas so far, and blanks before line that it opens on.
    is_branching: bool  ## Tell whether `if` or its like stands in it, so its colons end nothing.
    is_statement: bool  ## Tell whether it is command that opens statement, so its commas end none.

  Walk = object  ## Define walk through code: what stands open at its place, and what it read last.
    frames: seq[Frame]  ## Hold brackets, commands and writes, innermost last.
    path: string  ## Hold path read last, i.e. names that dots join.
    first_path, end_path: int  ## Hold where it opens, and index behind it, where call is glued.
    indent: int  ## Count blanks before present line.
    is_loop: bool  ## Tell whether `for` waits for its `in`, which compares nothing.



#[ Rule Tables ]#

const  #  Name where code hands text to reader, and where it does something else.
  ARGUMENTS_ALL* = 0..int.high  ## Stand for each argument of call.

  CALLS_SHOWING: seq[Call] = @[
    ("Notification", 0..1), ("Option", 0..0), ("SpeechSynthesisUtterance", 0..0),
    ("alert", 0..0), ("confirm", 0..0), ("prompt", 0..1), (".after", ARGUMENTS_ALL),
    (".append", ARGUMENTS_ALL), (".before", ARGUMENTS_ALL), (".createTextNode", 0..0),
    (".fillText", 0..0), (".insertAdjacentHTML", 1..1), (".insertAdjacentText", 1..1),
    (".prepend", ARGUMENTS_ALL), (".replaceChildren", ARGUMENTS_ALL),
    (".replaceWith", ARGUMENTS_ALL), (".setCustomValidity", 0..0), (".setHTMLUnsafe", 0..0),
    (".showNotification", 0..1), (".strokeText", 0..0), ("document.write", ARGUMENTS_ALL),
    ("document.writeln", ARGUMENTS_ALL),
  ]
    ## List calls through which code hands text to page, each with arguments that reader meets.

  WRITES_SHOWN = [
    "alt", "ariaBrailleLabel", "ariaBrailleRoleDescription", "ariaColIndexText",
    "ariaDescription", "ariaLabel", "ariaPlaceholder", "ariaRoleDescription", "ariaRowIndexText",
    "ariaValueText", "download", "innerHTML", "innerText", "label", "nodeValue", "outerHTML",
    "placeholder", "text", "textContent", "title",
  ]
    ## List properties through which code hands text to page.

  CALLS_NAMING = [
    "closest", "compileOption", "createElement", "createElementNS", "getAttribute",
    "getElementById", "getElementsByClassName", "getElementsByTagName", "getEnv", "getItem",
    "getPropertyValue", "matches", "querySelector", "querySelectorAll",
  ]
    ## List calls whose literal names thing that they look up or make.

  CALLS_ATTRIBUTE = ["setAttribute", "setAttributeNS"]
    ## List calls that write attribute by its name; second one takes name space before it.

  CALLS_CONVERTING = ["", "String", "cstring"]
    ## List calls that give text on as other type; bracket alone is one.

  WORDS_COMPARING = ["in", "notin", "of"]
    ## List words that compare literals behind them, so reader never meets one.
    ##   Brackets of keys take part of `of`, as `names["build"]`, and `node{"title"}` of Nim.

  CALLS_AUTHOR: array[Dialect, seq[string]] = [
    Dialect.Nim: @[
      "PRAGMA", "assert", "debugEcho", "doAssert", "doAssertRaises", "echo", "error", "hint",
      "newException", "quit", "raise", "warning",
    ],
    Dialect.Script: @["assert"],
  ]
    ## List calls and statements whose text is for person who works on code (Article XIII.2).
    ##   Name stands alone, so `page.error` is routine of project, and may show its text.
    ##   Script has each class of error beside them, by last word of its name; `showError` is none.

  REPORTS_BROWSER = "console."  ## Name module of browser whose each routine is for such person.

  WORDS_OPERATOR = [
    "and", "as", "div", "do", "elif", "else", "from", "in", "is", "isnot", "mod", "notin", "of",
    "or", "shl", "shr", "xor",
  ]
    ## List words of Nim that stand between two operands, so none opens argument.

  WORDS_OPERAND = [
    "await", "case", "delete", "do", "else", "in", "instanceof", "new", "of", "return", "throw",
    "typeof", "void", "yield",
  ]
    ## List words of script that operand follows, so `/` behind one opens pattern.

  LETTERS_NAME: array[Dialect, set[char]] = [
    Dialect.Nim: Letters + Digits + {'_', '\x80'..'\xFF'},
    Dialect.Script: Letters + Digits + {'$', '_', '\x80'..'\xFF'},
  ]
    ## List characters of name.

  SIGNS_OPERATOR = {
    '!', '$', '%', '&', '*', '+', '-', '.', '/', ':', '<', '=', '>', '?', '@', '\\', '^', '|', '~',
  }
    ## List characters that operators of Nim are made of.

  BRACKETS_OPENING* = {'(', '[', '{'}
  BRACKETS_CLOSING* = {')', ']', '}'}



#[ Scanning ]#

func blank(code: var string; first, last: int) =
  ## Clear span of code, both ends included, and keep its line breaks.
  for i in first..min(last, code.high):
    if code[i] != '\n': code[i] = ' '


func before(code: string, at: int): int =
  ## Find last character before index that is no blank, or -1.
  result = at - 1
  while result >= 0 and code[result] in Whitespace: dec result


func after*(code: string, at: int): int =
  ## Find first character after index that is no blank, or end of code.
  result = at + 1
  while result < code.len and code[result] in Whitespace: inc result


func endComment(source: string, at: int, dialect: Dialect): int =
  ## Find last character of comment that opens at index, or `at - 1` where none does.
  let is_line = source.continuesWith(if dialect == Dialect.Nim: "#" else: "//", at)
  if dialect == Dialect.Script and source.continuesWith("/*", at):
    return min(source.findOrEnd("*/", at + 2) + 1, source.high)
  for (opening, closing) in [("##[", "]##"), ("#[", "]#")]:
    if dialect != Dialect.Nim or not source.continuesWith(opening, at): continue
    var
      depth = 0
      i = at
    while i < source.len:
      if source.continuesWith(opening, i):
        inc depth
        inc i, opening.len
      elif source.continuesWith(closing, i):
        dec depth
        inc i, closing.len
        if depth == 0: return i - 1
      else: inc i
    return source.high
  if is_line: source.findOrEnd("\n", at) - 1 else: at - 1


func isGlued(code: string, at: int): bool =
  ## Tell whether bracket at index stands right behind operand, so that it calls or finds member.
  at > 0 and code[at-1] in LETTERS_NAME[Dialect.Script] + BRACKETS_CLOSING


func endPattern(code, source: string; at: int): int =
  ## Find last character of pattern that `/` opens in script, or `at - 1` where it divides.
  ##   Operand stands before `/` that divides: name, figure, text or closing bracket.
  ##   Cost: pattern right behind closing bracket, as `if (is_open) /a/.test(b)`, reads as two
  ##       divisions, so quote in it opens text.
  var last = code.before(at)
  if last > 0 and code[last] == '!' and code.isGlued(last): dec last  # `count!` is operand too.
  if last >= 0:
    if code[last] in BRACKETS_CLOSING + {'"'}: return at - 1
    if last > 0 and code[last-1..last] in ["++", "--"]: return at - 1
    var first = last + 1
    while first > 0 and code[first-1] in LETTERS_NAME[Dialect.Script]: dec first
    if first <= last and code[first..last] notin WORDS_OPERAND: return at - 1
  var
    i = at + 1
    is_class = false
  while i < source.len and source[i] != '\n':
    case source[i]
    of '\\': inc i
    of '[': is_class = true
    of ']': is_class = false
    of '/':
      if not is_class: return i
    else: discard
    inc i
  at - 1


func readEscape(source: string, at: int, dialect: Dialect): tuple[last: int, text: string] =
  ## Read escape that backslash at index opens: its last character, and what it spells.
  ##   Code point is written as `\u{1D7CF}`, `\u2026` or `\x0B`, and in Nim as `\11` too.
  ##   Each escape of control gives blank, and line that goes on gives nothing.
  if at == source.high: return (at, "")
  let kind = source[at+1]
  if source.continuesWith("\r\n", at + 1): return (at + 2, "")
  if kind in {'\n', '\r'}: return (at + 1, "")
  let digits_most = case kind
    of 'u', 'U': 4
    of 'x', 'X': 2
    else: 0
  if digits_most > 0 or (dialect == Dialect.Nim and kind in Digits):
    let
      is_braced = source.continuesWith("{", at + 2)
      is_decimal = digits_most == 0
      first = at + 2 - ord(is_decimal) + ord(is_braced)
      most = if is_braced or is_decimal: 8 else: digits_most
    var last = first
    while last < source.len and last - first < most and
        source[last] in (if is_decimal: Digits else: HexDigits): inc last
    let digits = source[first..<last]
    if digits.len == 0: return (at + 1, "")
    let code = if is_decimal: digits.parseInt else: digits.parseHexInt
    result = (last - 1 + ord(is_braced), "")
    # Nim writes bytes with `\x` and `\11`, where script writes code points.
    if dialect == Dialect.Nim and kind notin {'u', 'U'}:
      result.text = if code in 0x20..0xFF: $char(code) else: " "
    elif code >= 0x20: result.text = toShown("&#" & $code & ";")
    else: result.text = " "
    return
  let controls = if dialect == Dialect.Nim: Letters else: {'0', 'b', 'f', 'n', 'r', 't', 'v'}
  (at + 1, if kind in controls: " " else: $kind)

func scanCode(scan: var Scan, source: string, start: int, dialect: Dialect, is_nested: bool): int
  ## Declare scan of code, since text holds code and code holds text.


func endValue(source: string, opened: int): int =
  ## Find bracket that closes value of short text of Nim, or last character of its line.
  var depth = 0
  result = opened
  while result < source.high and source[result+1] != '\n':
    if source[result] == '{': inc depth
    elif source[result] == '}': dec depth
    if depth == 0: return
    inc result


func scanLiteral(scan: var Scan, source: string, first: int, dialect: Dialect): int =
  ## Read literal that opens at index into scan, and give index of its last character.
  ##   Code of value that text takes in stays, in template of script and long text of Nim.
  ##     Elsewhere value is blanked, since its quotes are escaped; no literal is read there.
  let
    slot = scan.literals.len
    quote = source[first]
    is_nim = dialect == Dialect.Nim
    is_long = is_nim and source.continuesWith("\"\"\"", first)
    is_raw = is_long or (is_nim and first > 0 and source[first-1] in LETTERS_NAME[Dialect.Nim])
    is_joining = is_nim and first > 0 and source[first-1] == '&' and
        (first == 1 or source[first-2] notin LETTERS_NAME[Dialect.Nim] + BRACKETS_CLOSING + {'"'})
    is_formatted = is_joining or
        (is_nim and first >= 3 and source[first-3..<first] == "fmt") or quote == '`'
    opening = if is_nim: "{" else: "${"
    width = if is_long: 3 else: 1
  scan.literals.add Literal(first: first)
  var
    text = ""
    i = first + width
    last = source.high  # Text that nothing closes ends with source.
  scan.code.blank(first, i - 1)
  while i < source.len:
    let c = source[i]
    if c == quote:
      if is_long:
        if source.continuesWith("\"\"\"", i) and not source.continuesWith("\"\"\"\"", i):
          last = i + 2
          break
      elif is_raw and source.continuesWith("\"\"", i): inc i  # Two quotes spell one.
      else:
        last = i
        break
    elif c == '\n' and not is_long and quote != '`':
      last = i - 1  # No text of one line passes its end, so source is broken there.
      break
    elif c == '\\' and not is_raw:
      let escape = source.readEscape(i, dialect)
      text.add escape.text
      scan.code.blank(i, escape.last)
      i = escape.last + 1
      continue
    elif is_formatted and is_nim and (source.continuesWith("{{", i) or
        source.continuesWith("}}", i)):
      scan.code.blank(i, i)
      inc i  # Two brackets spell one.
    elif is_formatted and source.continuesWith(opening, i):
      let
        opened = i + opening.high
        closed =
          if is_nim and not is_long: source.endValue(opened)
          else: scan.scanCode(source, opened + 1, dialect, is_nested = true)
      scan.code.blank(i, if is_nim and not is_long: closed else: opened - 1)
      text.add VALUE
      for at in opened..min(closed, source.high):
        if source[at] == '\n': text.add '\n'
      i = closed + 1
      continue
    text.add source[i]
    scan.code.blank(i, i)
    inc i
  scan.code.blank(last - width + 1, last)
  scan.code[first] = '"'
  scan.code[last] = '"'
  scan.literals[slot].text = text
  scan.literals[slot].last = last
  last


func scanCode(scan: var Scan, source: string, start: int, dialect: Dialect, is_nested: bool): int =
  ## Clear comments and texts of code from index on, and read each literal.
  ##   Nested code ends at bracket that closes value of text; its index comes back.
  ##     It holds no comment in Nim, whose `#` there is part of format, as in `{count:#x}`.
  let quotes = if dialect == Dialect.Nim: {'"'} else: {'"', '\'', '`'}
  var
    depth = 0
    i = start
  while i < source.len:
    let c = source[i]
    var last = i - 1
    if not (is_nested and dialect == Dialect.Nim): last = source.endComment(i, dialect)
    if last < i and c == '/' and dialect == Dialect.Script:
      last = scan.code.endPattern(source, i)
      if last >= i:
        scan.code.blank(i, last)
        (scan.code[i], scan.code[last]) = ('"', '"')  # Pattern is operand, as text is.
    elif last >= i: scan.code.blank(i, last)
    if last >= i:
      i = last + 1
      continue

    # Pass character of Nim, and mark behind figure that gives its type.
    if c == '\'' and dialect == Dialect.Nim:
      if i == 0 or source[i-1] notin LETTERS_NAME[Dialect.Nim]:
        let closed = source.find('\'', i + (if source.continuesWith("\\", i + 1): 3 else: 2))
        if closed in i + 2 .. i + 12:
          scan.code.blank(i + 1, closed - 1)  # Quotes stay, since character is operand.
          i = closed
      inc i
      continue
    if c in quotes:
      i = scan.scanLiteral(source, i, dialect) + 1
      continue
    if c == '{': inc depth
    elif c == '}':
      if is_nested and depth == 0: return i
      dec depth
    inc i
  source.len



#[ Roles ]#

func isNamed(path: string, names: openArray[string]): bool =
  ## Tell whether path ends in one of names, or stands in module that one of them gives.
  ##   Path of member opens with dot, where what holds it is no plain name.
  for name in names:
    if name.len == 0: continue
    let at = if name[^1] == '.': path.find(name) else: path.len - name.len
    if at >= 0 and (at == 0 or path[at-1] == '.' or name[0] == '.') and
        path.continuesWith(name, at): return true
  false

func placeNamed(frame: Frame): int = ord(frame.name.isNamed([CALLS_ATTRIBUTE[1]]))
  ## Tell which argument names attribute, counted from 0.


func role(frame: Frame, dialect: Dialect, conventions: Conventions): Role =
  ## Tell what call does with literal of its present argument; project's own word goes first.
  let name = frame.name
  if name.len == 0: return Role.Loose
  if name == "=": return Role.Shown
  for call in conventions.calls_showing:
    if name.isNamed([call.name]):
      return if frame.argument in call.arguments: Role.Shown else: Role.Named
  if name in WORDS_COMPARING: return Role.Exempt
  let is_error = dialect == Dialect.Script and name.endsWith("Error") and
      name[name.rfind('.')+1] in {'A'..'Z'}
  if name.isNamed(conventions.calls_naming): Role.Named
  elif is_error or name in CALLS_AUTHOR[dialect] or name.isNamed([REPORTS_BROWSER]) or
      name.isNamed(conventions.calls_author): Role.Exempt
  elif name.isNamed(CALLS_NAMING): Role.Named
  elif name.isNamed(CALLS_ATTRIBUTE):
    if frame.argument <= frame.placeNamed: Role.Named
    elif frame.named.len == 0: Role.Loose  # Variable names attribute, so nothing is known.
    elif frame.named.toLowerAscii in ATTRIBUTES_SHOWN: Role.Shown
    else: Role.Named
  else:
    for call in CALLS_SHOWING:
      if name.isNamed([call.name]):
        return if frame.argument in call.arguments: Role.Shown else: Role.Named
    Role.Loose


func isCompared(code: string; first, last: int): bool =
  ## Tell whether code compares what stands from index to index, so reader never meets it.
  let (before, after) = (code.before(first), code.after(last))
  for sign in ["==", "!="]:
    if before > 0 and code[before-1..before] == sign: return true
    if code.continuesWith(sign, after): return true
  false


func isOperand(code: string, at: int): bool =
  ## Tell whether argument of command of Nim opens at index, behind blank.
  ##   Operator stands before its operand there with no blank between, as `echo -x`.
  if at >= code.len: return false
  if code[at] in LETTERS_NAME[Dialect.Nim]:
    var last = at
    while last < code.high and code[last+1] in LETTERS_NAME[Dialect.Nim]: inc last
    return code[at..last] notin WORDS_OPERATOR
  if code[at] in BRACKETS_OPENING + {'"', '\'', '`'}: return not code.continuesWith("{.", at)
  var last = at
  while last < code.len and code[last] in SIGNS_OPERATOR: inc last
  last > at and last < code.len and code[last] notin Whitespace and code[at..<last] != "="


func isEnded(code: string, at: int, frame: Frame, dialect: Dialect): bool =
  ## Tell whether line break at index ends statement that frame opens in.
  ##   Nim goes on while next line stands deeper than line that frame opens on.
  ##   Script goes on where operator stands on either side of break.
  const signs = {'%', '&', '*', '+', ',', '-', '.', '/', ':', '<', '=', '>', '?', '^', '|'}
  let next = code.after(at)
  if next >= code.len: return true
  if dialect == Dialect.Nim: return next - code.rfind('\n', last = next) - 1 <= frame.indent
  let last = code.before(at)
  last < 0 or not (code[last] in signs or code[next] in signs)


func popStatement(frames: var seq[Frame]) =
  ## Drop each frame that ends with its statement, down to nearest bracket.
  while frames.len > 0 and frames[^1].bracket == ' ': frames.setLen frames.high


func popComparison(frames: var seq[Frame]) =
  ## Drop word that compares and stands open last, since its second operand ends here.
  ##   `of` that opens branch goes on, since commas part its values.
  while frames.len > 0 and frames[^1].bracket == ' ' and not frames[^1].is_statement and
      frames[^1].name in WORDS_COMPARING: frames.setLen frames.high


func pathBehind(code: string, last: int): string =
  ## Read path of Nim that takes literal ending at index as its first argument, as `"it".toast`.
  if last + 1 >= code.len or code[last+1] != '.': return ""
  var i = last + 2
  while i < code.len and code[i] in LETTERS_NAME[Dialect.Nim] + {'.'}: inc i
  code[last+2..<i]


func takeLiteral(
  walk: var Walk, code: string, literal: Literal, dialect: Dialect, conventions: Conventions
): Role =
  ## Tell what code does with literal at place of walk: innermost frame that says so decides.
  ##   Conversion that shows its text lets frame around it go first, since that one takes it.
  let is_glued = walk.end_path == literal.first
  var is_converted = false

  template decide(frame: Frame) =
    ## Take role of frame, where none further in has one.
    if result == Role.Loose:
      let role = frame.role(dialect, conventions)
      if role == Role.Shown and frame.name in CALLS_CONVERTING: is_converted = true
      else: result = role

  if literal.text in conventions.literals_kept or
      code.isCompared(if is_glued: walk.first_path else: literal.first, literal.last):
    result = Role.Exempt
  if is_glued: decide Frame(name: walk.path)
  if dialect == Dialect.Nim: decide Frame(name: code.pathBehind(literal.last))
  for at in countdown(walk.frames.high, 0): decide walk.frames[at]
  if result == Role.Loose and is_converted: result = Role.Shown
  for at in countdown(walk.frames.high, 0):
    if walk.frames[at].argument == walk.frames[at].placeNamed and walk.frames[at].named.len == 0:
      walk.frames[at].named = literal.text
    if walk.frames[at].name notin CALLS_CONVERTING: break


func takeCommand(walk: var Walk, code: string, dialect: Dialect, conventions: Conventions) =
  ## Open command of Nim, where path read last is one that rules know and takes argument.
  ##   Word that joins or branches changes what stands open instead.
  case walk.path
  of "block", "case", "if", "try", "when":
    if walk.frames.len > 0 and walk.frames[^1].bracket == ' ':
      walk.frames[^1].is_branching = true
    return
  of "for": walk.is_loop = true
  of "and", "or": walk.frames.popComparison
  else: discard
  let is_walking = walk.path == "in" and walk.is_loop
  if walk.path == "in": walk.is_loop = false
  let
    argument = code.after(walk.end_path - 1)
    is_apart = argument > walk.end_path and '\n' notin code[walk.end_path..<argument]
  if is_walking or not is_apart or not code.isOperand(argument) or
      Frame(name: walk.path).role(dialect, conventions) == Role.Loose: return
  let last = code.before(walk.first_path)
  walk.frames.add Frame(
    bracket: ' ',
    name: walk.path,
    indent: walk.indent,
    is_statement: last < 0 or code[last] in {':', ';', '='} or
        '\n' in code[last..<walk.first_path]
  )


func endCallee(code: string, at: int): int =
  ## Find bracket of call of script behind path that ends at index, or index where none is apart.
  ##   Marks of TypeScript stand between, as `toast?.(`, `toast!(` and `toast<string>(`.
  result = at
  if code.continuesWith("?.", result): inc result, 2
  elif code.continuesWith("!", result): inc result
  var depth = 0  # Brackets of types that stand open; comparison leaves one open, as `a<b[c>(d)]`.
  if result < code.len and code[result] == '<':
    while result < code.len and code[result] in LETTERS_NAME[Dialect.Script] +
        {' ', ',', '.', '<', '>', '[', ']', '|'}:
      if code[result] in {'<', '['}: inc depth
      elif code[result] in {'>', ']'}: dec depth
      inc result
      if depth == 0: break
  if depth > 0 or result >= code.len or code[result] != '(': return at


func takePath(
  walk: var Walk, code: string, at: int, dialect: Dialect, conventions: Conventions
): int =
  ## Read path that opens at index, open write or command that it begins, and give index behind.
  let
    letters = LETTERS_NAME[dialect]
    is_member = at > 0 and code[at-1] == '.' and not (at > 1 and code[at-2] == '.')
  var tail = at
  result = at
  while result < code.len and code[result] in letters: inc result
  while result + 1 < code.len and code[result] == '.' and code[result+1] in letters - Digits:
    tail = result + 1
    inc result
    while result < code.len and code[result] in letters: inc result
  walk.path = (if is_member: "." else: "") & code[at..<result]
  (walk.first_path, walk.end_path) = (at, result)

  # Open write where property that reader meets takes value, whole or joined to what stands.
  if (is_member or tail > at) and code[tail..<result] in WRITES_SHOWN:
    var sign = code.after(result - 1)
    while sign < code.len and code[sign] in {'&', '+', '?', '|'}: inc sign
    if code.continuesWith("=", sign) and not code.continuesWith("==", sign) and
        not code.continuesWith("=>", sign):
      walk.frames.add Frame(bracket: ' ', name: "=", indent: walk.indent)
      return sign + 1
  if dialect == Dialect.Nim: walk.takeCommand(code, dialect, conventions)
  else:
    let bracket = code.endCallee(result)
    if bracket > result:
      walk.end_path = bracket
      return bracket


func takeBracket(walk: var Walk, code: string, at: int, dialect: Dialect) =
  ## Open bracket at index: that of call, of keys, of pragma, or one that says nothing.
  let
    is_glued = walk.end_path == at
    name =
      if code[at] == '(':
        if not is_glued: ""
        elif code.isCompared(walk.first_path, code.high): "of"
        else: walk.path
      elif code[at] == '{' and dialect == Dialect.Script: ""
      elif code.continuesWith("{.", at): "PRAGMA"
      elif code.isGlued(at) and not (is_glued and walk.path in WORDS_OPERAND): "of"
      else: ""
  walk.frames.add Frame(bracket: code[at], name: name, indent: walk.indent)


func takeSign(walk: var Walk, code: string, at: int, dialect: Dialect) =
  ## Close what sign at index ends: bracket, statement, argument or line.

  template frames: untyped = walk.frames
    ## Alias frames of walk.

  case code[at]
  of BRACKETS_CLOSING:
    frames.popStatement
    if frames.len > 0: frames.setLen frames.high
  of ';': frames.popStatement
  of ',':
    # Command inside bracket takes one argument, unless it is statement of routine there.
    frames.popComparison
    if dialect == Dialect.Script or
        (frames.anyIt(it.bracket != ' ') and not frames[^1].is_statement): frames.popStatement
    if frames.len > 0: inc frames[^1].argument
  of ':':
    while dialect == Dialect.Nim and frames.len > 0 and frames[^1].bracket == ' ' and
        not frames[^1].is_branching: frames.setLen frames.high
  of '\n':
    var next = at + 1
    while next < code.len and code[next] == ' ': inc next
    if next < code.len and code[next] == '\n': return  # Next break of line tells for both.
    while frames.len > 0 and frames[^1].bracket == ' ' and
        code.isEnded(at, frames[^1], dialect): frames.setLen frames.high
    walk.indent = next - at - 1
  else: discard


func giveRoles(scan: var Scan, dialect: Dialect, conventions: Conventions) =
  ## Find what code does with each literal: call, write or command that takes it, innermost first.
  let letters = LETTERS_NAME[dialect]
  var
    walk = Walk(end_path: -1)
    next, i = 0
  while i < scan.code.len:
    if next < scan.literals.len and i == scan.literals[next].first:
      scan.literals[next].role =
          walk.takeLiteral(scan.code, scan.literals[next], dialect, conventions)
      inc next
    elif scan.code[i] in Digits:  # Figure, with mark of its type.
      while i < scan.code.high and scan.code[i+1] in letters: inc i
    elif scan.code[i] in letters:
      i = walk.takePath(scan.code, i, dialect, conventions)
      continue
    elif scan.code[i] in BRACKETS_OPENING: walk.takeBracket(scan.code, i, dialect)
    else: walk.takeSign(scan.code, i, dialect)
    inc i


func readLiterals*(source: string, dialect: Dialect, conventions: Conventions): Scan =
  ## Read code for its literals, each with what code does with it.
  result.code = source
  discard result.scanCode(source, 0, dialect, is_nested = false)
  result.giveRoles(dialect, conventions)
