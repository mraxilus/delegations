## Read Markdown shapes checks depend on: pipe-table rows, headings, `##` sections, code, links.
##   Deliberately tiny: no Markdown parser, only line forms governed documents use.
##   Section is document cut at each `## ` line outside fenced code (`sections`).
##     Fence may quote heading as example, as `GUIDE.md`, Glossary process, quotes `## Standards`.
##     Stamp, drift and checker's `section` read that one cut.
##       So they never disagree on where section ends.
##       Parts joined give document back byte for byte.
##   Heading is one to six `#` at column one, then space, tab or line end (`levelHeading`).
##     Reader of heading of any level asks it.
##       So number of issue wrapped to open line, as `#310.`, stays prose (#1440).
##     Cost: heading indented one to three spaces reads none, though CommonMark reads one.
##       Reader that strips line first reads indented heading too, as prose and blocks of
##           transcript do.
##     Cost: reader of `## ` alone, as `sections`, reads no tab after marks.
##   Heading of section is two to six `#` with text (`headings`), each with its level and line.
##     Citation names subsection at any depth.
##     `#` alone titles document.
##
##   Cost: table cell holding `|` splits wrongly; no governed table carries one.
##   Cost: fenced code blocks are not skipped by table and heading readers.
##     So table inside fence counts as table.
##     Reader that must not see example composes `fencedOut` first.
##   Cost: code span and link are read inside one line, so one wrapped over line end reads as
##     text.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]


const BOLD* = "**"  ## Open and close bold text; `blocks.nim` of knower and `hooks.nim` read it.


type  #  Define parts that document divides into.
  Section* = object  ## Define one part of document, cut at `## ` line outside fenced code.
    heading*: string  ## Hold heading line, line end cut; empty for part before first heading.
    text*: string  ## Hold every line of part, heading included, line ends kept.

  Heading* = object  ## Define one heading of section: two to six `#`, space, then its text.
    level*: int  ## Count `#` heading opens with, two to six.
    text*: string  ## Hold text after `#` run and its space, ends stripped.
    line*: int  ## Locate heading by one-based line it stands on.


func isRowSeparator*(cells: openArray[string]): bool =
  ## Decide whether row is `|---|---|` rule under header.
  ##   Parse of blocks of knower reads it too (`blocks.nim`), and table of waits of `hooks.nim`.
  cells.len > 0 and cells.allIt(it.len > 0 and it.allCharsInSet({'-', ':'}))


func cellsRow*(line: string): seq[string] =
  ## Read stripped cells of pipe-table row, `\|` read as `|`; none where line opens with no `|`.
  ##   `blocks.nim` of knower reads it, and sign-off and table of waits of `hooks.nim`.
  let s = line.strip
  if not s.startsWith("|"): return
  var
    cell = ""
    i = 1
  while i < s.len:
    if s[i] == '\\' and i + 1 < s.len and s[i + 1] == '|':
      cell.add '|'
      i += 2
      continue
    if s[i] == '|':
      result.add cell.strip
      cell = ""
    else: cell.add s[i]
    inc i
  if cell.strip.len > 0: result.add cell.strip


func collapsed*(text: string): string =
  ## Read text with each run of whitespace as one space, and none at either end.
  ##   `blocks.nim` of knower reads it.
  text.splitWhitespace.join(" ")


func rowsTable*(markdown: string): seq[seq[string]] =
  ## Read every pipe-table row as stripped cells, separator rows dropped.
  for line in markdown.splitLines:
    let s = line.strip
    if not (s.startsWith("|") and s.endsWith("|")) or s.len < 2: continue
    let cells = s[1 ..< s.high].split('|').mapIt(it.strip)
    if cells.isRowSeparator: continue
    result.add cells


func levelHeading*(line: string): Option[int] =
  ## Count `#` that open heading: one to six at column one, then space, tab or line end.
  ##   Return none where line opens no heading, as `#823` and `#!fix off`.
  var level = 0
  while level < line.len and line[level] == '#': inc level
  if level in 1..6 and (level == line.len or line[level] in {' ', '\t'}): some(level)
  else: none(int)


func isLineHeading*(line: string): bool =
  ## Decide whether line opens heading of any level.
  ##   Parse of blocks of knower reads it too (`blocks.nim`).
  line.levelHeading.isSome


func linesHeading*(markdown: string): seq[string] =
  ## Collect lines that open heading of any level.
  markdown.splitLines.filterIt(it.isLineHeading)


func headings*(markdown: string): seq[Heading] =
  ## Read each heading of section, i.e. of level two to six, in order.
  ##   Heading of no text reads none.
  let lines = markdown.splitLines
  for i, line in lines:
    let level = line.levelHeading.get(1)
    if level == 1: continue
    let text = line[level .. ^1].strip
    if text.len > 0: result.add Heading(level: level, text: text, line: i + 1)


func firstNonBlank*(markdown: string): string =
  ## Read first line holding non-whitespace; empty when none.
  for line in markdown.splitLines:
    if line.strip.len > 0: return line
  ""


func fencedOut*(markdown: string): string =
  ## Clear every line of fenced code, fences included, keeping line count and endings.
  ##   Fence is line opening with three backticks after optional indent.
  ##   Next such line closes it, and fence left open blanks to end of document.
  var is_inside = false
  for line in markdown.splitLines(keepEol = true):
    let is_fence = line.strip.startsWith("```")
    if is_fence: is_inside = not is_inside
    let body = line.strip(leading = false, chars = {'\r', '\n'})
    result.add(if is_fence or is_inside: line[body.len .. ^1] else: line)


func blankSpansCode*(line: string): string =
  ## Clear each code span of line, as CommonMark reads it.
  ##   Run of backticks opens it, and next run of same length closes it.
  ##   Run left open stays text.
  var i = 0
  while i < line.len:
    if line[i] != '`':
      result.add line[i]
      inc i
      continue
    var n = 0
    while i + n < line.len and line[i + n] == '`': inc n
    var
      j = i + n
      close = -1
    while j < line.len and close < 0:
      if line[j] != '`':
        inc j
        continue
      var m = 0
      while j + m < line.len and line[j + m] == '`': inc m
      if m == n: close = j
      j += m
    if close < 0:
      result.add line[i ..< i + n]
      i += n
    else:
      result.add ' '.repeat(close + n - i)
      i = close + n


iterator spansLink*(line: string, labels: openArray[string]): tuple[start, stop: int] =
  ## Yield span of each link of line: `[text](url)`, and `[text][label]` or `[label]` whose
  ##   label `labels` names. Bracket opening no link is passed over.
  var i = 0
  while i < line.len:
    if line[i] != '[':
      inc i
      continue
    let close = line.find(']', i + 1)
    if close < 0: break
    let text = line[i + 1 ..< close]
    var stop = -1  # Index past link; none where bracket opens no link.
    if close + 1 < line.len and line[close + 1] == '(':
      let paren = line.find(')', close + 2)
      if paren >= 0: stop = paren + 1
    elif close + 1 < line.len and line[close + 1] == '[':
      let shut = line.find(']', close + 2)
      if shut >= 0:
        let label = line[close + 2 ..< shut]
        if (if label.len == 0: text else: label).toLowerAscii in labels: stop = shut + 1
    elif text.toLowerAscii in labels: stop = close + 1
    if stop < 0: inc i
    else:
      yield (i, stop)
      i = stop


func sections*(markdown: string): seq[Section] =
  ## Cut document at each `## ` line outside fenced code, part before first heading first.
  ##   That part is empty where heading opens document.
  ##   Fence is read through `fencedOut`, which keeps line count, so line `i` of both is one line.
  result = @[Section()]
  let
    lines = markdown.splitLines(keepEol = true)
    shown = markdown.fencedOut.splitLines(keepEol = true)
  for i, line in lines:
    if shown[i].startsWith("## "):
      result.add Section(heading: line.strip(leading = false, chars = {'\r', '\n'}), text: line)
    else: result[^1].text.add line
