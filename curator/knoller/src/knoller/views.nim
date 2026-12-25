## Read Nim source as rules see it: code alone, or code and comments, with every length kept.
##   Blanking keeps each newline and byte offset.
##     So line and column of view are line and column of source.
##     So rule reads view where string or comment would trip it.
##   Forms blanked:
##     `#` to end of line.
##     `#[ ]#` and `##[ ]##`, each nesting its own kind.
##     `"…"` with escapes.
##     `"""…"""`, which ends at last quote of run of three or more.
##     Raw `r"…"` with `""` escape.
##     `'c'`.
##   `tokens.nim` says where each form ends, so view and token never disagree on what is code.
##     Its routines stay internal there, since rule takes view or tokens and never offsets.
##
##   Cost: each view walks source itself, beside scan that gives its tokens.
##     So which character opens which form stands twice, and law of `test_views.nim` holds both.
##     View written from tokens takes half as long again.

{.experimental: "strictFuncs".}

import std/strutils
import ./kept, ./tokens {.all.}


func blanked(source: string, should_keep_comments: bool): string =
  ## Clear string and char literals, and comments unless kept, keeping every newline and length.
  ##   Number, name and name in backticks are passed whole, since quote inside opens no literal.
  result = source
  var i = 0
  while i < source.len:
    var
      after = i + 1
      is_cleared = false
    let c = source[i]
    case c
    of '#': (after, is_cleared) = (source.commentAfter(i), not should_keep_comments)
    of '"': (after, is_cleared) = (source.textAfter(i), true)
    of '\'': (after, is_cleared) = (source.characterAfter(i), true)
    of '`': after = source.quotedAfter(i)
    of '0'..'9': after = source.numberAfter(i)
    else:
      if c in CHARS_NAME:
        let glyph = source.glyphLength(i)
        after = if glyph > 0: i + glyph else: source.wordAfter(i)
    if is_cleared:
      for k in i..<after:
        if result[k] != '\n': result[k] = ' '
    i = after


func clearAll(source: string): string = source.blanked(should_keep_comments = false)
  ## Clear comments and literals of source.

func clearLiterals(source: string): string = source.blanked(should_keep_comments = true)
  ## Clear literals of source alone.


var  #  Keep each view of last text that thread read, as `tokens.nim` keeps its tokens.
  CODE_KEPT {.threadvar.}: Kept[string]
  CODE_COMMENTED_KEPT {.threadvar.}: Kept[string]


func codeOnly*(source: string): string =
  ## Clear comments and string and char literals, keeping every newline and length.
  ##   Text that thread read last is walked no second time (`kept.nim`).
  {.cast(noSideEffect).}:  # Answer hangs from text alone, whatever stands kept.
    when nimvm: result = source.clearAll  # Compile time holds no variable of thread.
    else: result = CODE_KEPT.read(source, clearAll)


func codeAndComments*(source: string): string =
  ## Clear string and char literals alone, so every `#` left opens, holds or closes comment.
  ##   Text that thread read last is walked no second time (`kept.nim`).
  {.cast(noSideEffect).}:  # Answer hangs from text alone, whatever stands kept.
    when nimvm: result = source.clearLiterals  # Compile time holds no variable of thread.
    else: result = CODE_COMMENTED_KEPT.read(source, clearLiterals)


func indentWidth*(line: string): int =
  ## Count leading spaces.
  for c in line:
    if c != ' ': return
    inc result


func indents*(source: string): seq[int] =
  ## Read indent of each line of code, `-1` for blank or comment line.
  for line in source.codeOnly.splitLines:
    result.add(if line.strip.len == 0: -1 else: line.indentWidth)


func parents*(indents: openArray[int], line: int): seq[int] =
  ## Read each zero-based line opening block around zero-based line, nearest first.
  var depth = indents[line]
  if depth < 0: return
  for k in countdown(line - 1, 0):
    if indents[k] >= 0 and indents[k] < depth:
      result.add k
      depth = indents[k]


func identifierAt*(text: string, start: int): string =
  ## Read identifier opening at index, after optional spaces; empty where none.
  var i = start
  while i < text.len and text[i] == ' ': inc i
  var j = i
  while j < text.len and text[j] in CHARS_NAME: inc j
  text[i ..< j]


func wordsCode*(text: string): seq[string] =
  ## Read every name of code text, in order.
  ##   Each run of name characters reads once, so tail of name never reads as name of its own.
  var word = ""
  for c in text & " ":
    if c in CHARS_NAME: word.add c
    elif word.len > 0:
      result.add word
      word = ""


func identity*(name: string): string =
  ## Read name as Nim compares it: first character exact, rest without case and underscores.
  if name.len == 0: "" else: name[0] & name[1 .. ^1].replace("_", "").toLowerAscii


func linesInterpolated*(source, name: string; should_read_all = false): seq[int] =
  ## Read zero-based line of each interpolated string naming `name` inside its braces.
  ##   I.e. `&"…{x}…"` or `fmt"…{x}…"`.
  ##   Read every string literal so where `should_read_all`, since `fmt("…")` interpolates too.
  ##   `strformat` parses it from text, so no name token stands there.
  let tokens = source.tokens
  for k, t in tokens:
    if not (tokens.isInterpolated(k, source) or (should_read_all and t.kind == KindToken.Text)):
      continue
    var
      depth = 0
      word = ""
      is_named = false
    for c in t.spelling(source) & " ":
      if c == '{': inc depth
      elif c == '}' and depth > 0: dec depth
      if depth > 0 and c in CHARS_NAME:
        word.add c
        continue
      is_named = is_named or word.identity == name.identity
      word = ""
    if is_named: result.add t.line


func pragmas*(code: string): seq[string] =
  ## Read text inside each `{. .}` of code, in order, lines it spans included.
  var at = 0
  while true:
    let open = code.find("{.", at)
    if open < 0: break
    let close = code.find(".}", open + 2)
    if close < 0: break
    result.add code[open + 2 ..< close]
    at = close + 2


func wordsPragma*(code: string): seq[string] =
  ## Read every name inside each `{. .}` of code, values included, in order.
  ##   E.g. `{.push importc, header: H.}` gives `push`, `importc`, `header`, `H`.
  ##   Name outside each `{. .}` is never read.
  for pragma in code.pragmas: result.add pragma.wordsCode
