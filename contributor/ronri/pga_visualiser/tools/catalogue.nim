## Read wording catalogue's keys and words, and members of other enums page names, as text.
##   Build script compiles no project code.
##     Type check runs it on koch's compiler, never on this project's pin.
##     Importing `wording.nim` compiled that module there (#385).
##   Suite holds both readings to compiled enum and table on pin.
##     So key moved or row reworded where reading cannot follow fails `test`.
##     Such change never passes in silence.
##   Rejected: import of catalogue, which compiled project code on build script's compiler.
##   Rejected: split of enum on lines alone, which stopped at first blank line inside it.
##   Pure, so suite reaches it on both backends.

{.experimental: "strictFuncs".}

import std/[strutils, tables]



#[ Catalogue Configuration ]#

const  #  Name each mark that text of `wording.nim` is read by.
  OPENING_WORDS = "const LUT_TEXT_BY_WORDING"  ## Mark line opening table whose rows are words.
  OPENING_DEFAULT = "const LANGUAGE_DEFAULT* = Language."
    ## Mark line naming language each front-end shows where reader chose none.
  OPENING_CELL = "Language."  ## Mark cell of row, whose other half names its language.



#[ Reading ]#

func blockAfter(source, opening: string): seq[string] =
  ## Read lines after line opening with `opening`, up to first line at column zero.
  ##   Nim block ends there.
  ##   Both blocks read here are followed by section banner or closing bracket at column zero.
  let lines = source.splitLines
  var at = -1
  for i, line in lines:
    if line.startsWith(opening):
      at = i
      break
  if at < 0: raise newException(ValueError, "Source holds no `" & opening & "`.")
  for line in lines[at+1 .. ^1]:
    if line.len > 0 and line[0] notin Whitespace: break
    result.add line


func depth(line: string): int =
  ## Count spaces line is indented by.
  line.len - line.strip(trailing = false).len


func isOpeningEnum(line, name: string): bool =
  ## Report whether `line` declares enum `name`, alone at column zero or inside type section.
  var text = line.strip(trailing = false)
  if text.startsWith("type "): text = text["type ".len .. ^1]
  text.startsWith(name & "*") and "= enum" in text.split('#')[0]


func keysEnum*(source, name: string): seq[string] =
  ## Read members of enum `name` in declared order, so index is ordinal.
  ##   Members are lines deeper than declaration, up to first line that is not.
  ##     `Wording` stands alone at column zero, and `interaction.BackOut` inside type section.
  ##   Doc lines and blank lines carry none; values split on commas. Explicit ordinal is
  ##   refused, since index would then no longer be ordinal.
  ##   Text of member, as in `English = "en"`, leaves ordinal alone and is passed over.
  let lines = source.splitLines
  var at = -1
  for i, line in lines:
    if line.isOpeningEnum(name):
      at = i
      break
  if at < 0: raise newException(ValueError, "Source declares no enum `" & name & "`.")
  for line in lines[at+1 .. ^1]:
    if line.strip.len == 0: continue
    if line.depth <= lines[at].depth: break
    for field in line.split('#')[0].split(','):
      let
        parts = field.split(" = \"", maxsplit = 1)
        key = parts[0].strip
      if key.len == 0: continue
      if not key.validIdentifier:
        raise newException(ValueError, "Member is bare identifier; got `" & key & "`.")
      result.add key


func keysWording*(source: string): seq[string] =
  ## Read keys of `Wording` in declared order, so index is ordinal; see `keysEnum`.
  source.keysEnum("Wording")


func languageDefault*(source: string): string =
  ## Read language that `LANGUAGE_DEFAULT` names, as `English`.
  ##   Page's markup is filled in that one, before any script can ask reader.
  for line in source.splitLines:
    if line.startsWith(OPENING_DEFAULT):
      return line[OPENING_DEFAULT.len .. ^1].split('#')[0].strip
  raise newException(ValueError, "Source holds no `" & OPENING_DEFAULT & "`.")


func wordsByKey*(source, language: string): Table[string, string] =
  ## Read words of every row of `LUT_TEXT_BY_WORDING` in `language`, keyed by name of its key.
  ##   Row is key, colon, then one cell for each language in square brackets.
  ##   Cell is `Language.<name>`, colon, then string literals joined by `&`, on one line or several.
  ##   Comment runs from `#` outside literal to end of line.
  ##   Escape is refused: catalogue writes none, and escape read wrongly would ship wrong
  ##   words to reader.
  let text = source.blockAfter(OPENING_WORDS).join("\n")
  var
    key, cell = ""  # Row and its language that literals read next belong to.
    at = 0
  while at < text.len:
    case text[at]
    of '#':
      while at < text.len and text[at] != '\n': inc at
    of '"':
      inc at
      while at < text.len and text[at] != '"':
        if text[at] == '\\':
          raise newException(ValueError, "Row `" & key & "` holds escape, which read refuses.")
        if cell == language: result.mgetOrPut(key, "").add text[at]
        inc at
      inc at
    of IdentStartChars:
      var name = ""
      while at < text.len and text[at] in IdentChars + {'.'}:
        name.add text[at]
        inc at
      while at < text.len and text[at] == ' ': inc at
      if at >= text.len or text[at] != ':':
        raise newException(ValueError, "Row opens with key and colon; got `" & name & "`.")
      if name.startsWith(OPENING_CELL): cell = name[OPENING_CELL.len .. ^1]
      else: (key, cell) = (name, "")
      inc at
    else:
      inc at
