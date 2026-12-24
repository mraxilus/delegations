## Read Nim source as rules see it: code alone, or code and comments, with every length kept.
##   Blanking keeps each newline and byte offset.
##     So line and column of view are line and column of source.
##     So rule reads view where string or comment would trip it.
##   Forms blanked:
##     `#` to end of line.
##     `#[ ]#` nesting.
##     `"…"` with escapes.
##     `"""…"""`.
##     Raw `r"…"` with `""` escape.
##     `'c'`.
##
##   Cost: text scanner, never lexer; `tokens.nim` reads tokens where rule needs them.

{.experimental: "strictFuncs".}

import std/strutils


const  #  List characters that name is built from.
  CHARS_IDENT = {'a' .. 'z', 'A' .. 'Z', '0' .. '9', '_'}
    ## List ASCII characters identifier is built from; raw string prefix is one of them.
  CHARS_NAME* = CHARS_IDENT + {'\x80' .. '\xFF'}
    ## List bytes declared name is built from: Nim reads every non-ASCII byte as letter.


func blanked(source: string, should_keep_comments: bool): string =
  ## Clear string and char literals, and comments unless kept, keeping every newline and length.
  ##   Nim forms:
  ##     `#` to end of line.
  ##     `#[ ]#` nesting.
  ##     `"..."` with escapes.
  ##     `"""..."""`.
  ##     Raw `r"..."` with `""` escape.
  ##     `'c'`.
  result = newString(source.len)
  var
    i = 0
    depth = 0

  template blank(n: int) =
    for k in 0 ..< n:
      result[i] = (if source[i] == '\n': '\n' else: ' ')
      inc i

  template comment(n: int) =
    if should_keep_comments:
      for k in 0 ..< n:
        result[i] = source[i]
        inc i
    else: blank(n)

  while i < source.len:
    let c = source[i]
    if depth > 0:
      if c == ']' and i + 1 < source.len and source[i + 1] == '#':
        dec depth
        comment(2)
      elif c == '#' and i + 1 < source.len and source[i + 1] == '[':
        inc depth
        comment(2)
      else: comment(1)
      continue
    if c == '#':
      if i + 1 < source.len and source[i + 1] == '[':
        inc depth
        comment(2)
      else:
        while i < source.len and source[i] != '\n': comment(1)
      continue
    if c == '"':
      let is_raw = i > 0 and source[i - 1] in CHARS_IDENT
      if i + 2 < source.len and source[i + 1] == '"' and source[i + 2] == '"':
        blank(3)
        while i < source.len:
          if source[i] == '"' and i + 2 < source.len and source[i + 1] == '"' and
              source[i + 2] == '"':
            blank(3)
            break
          blank(1)
      else:
        blank(1)
        while i < source.len and source[i] != '\n':
          if source[i] == '\\' and not is_raw and i + 1 < source.len: blank(2)
          elif source[i] == '"':
            if is_raw and i + 1 < source.len and source[i + 1] == '"': blank(2)
            else:
              blank(1)
              break
          else: blank(1)
      continue
    if c == '\'' and i + 2 < source.len and (source[i + 2] == '\'' or source[i + 1] == '\\'):
      blank(1)
      while i < source.len and source[i] != '\'' and source[i] != '\n':
        if source[i] == '\\' and i + 1 < source.len: blank(2) else: blank(1)
      if i < source.len and source[i] == '\'': blank(1)
      continue
    result[i] = c
    inc i


func codeOnly*(source: string): string =
  ## Clear comments and string and char literals, keeping every newline and length.
  source.blanked(should_keep_comments = false)


func codeAndComments*(source: string): string =
  ## Clear string and char literals alone, so every `#` left opens, holds or closes comment.
  source.blanked(should_keep_comments = true)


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


func wordsPragma*(code: string): seq[string] =
  ## Read every name inside each `{. .}` of code, values included, in order.
  ##   E.g. `{.push importc, header: H.}` gives `push`, `importc`, `header`, `H`.
  ##   Name outside each `{. .}` is never read.
  var at = 0
  while true:
    let open = code.find("{.", at)
    if open < 0: break
    let close = code.find(".}", open + 2)
    if close < 0: break
    result.add code[open + 2 ..< close].wordsCode
    at = close + 2
