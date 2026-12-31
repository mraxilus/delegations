## Read Markdown files into blocks, and render blocks as HTML for pages.
##   Audit reads Markdown and reader edits it.
##   So files this project keeps for pages (changes, notes, proposals) are Markdown.
##   Pages render them rather than restate them, so file stays only home.
##   Subset is what those files use: headings, paragraphs, and bullet, numbered and task lists.
##     It holds pipe tables and fenced code too, and inline code, bold, italic and links.
##     Anything else renders as paragraph text, escaped. So unknown syntax degrades to words
##     rather than to markup.
##   Fence closes on run of backticks at least as long as one that opened it. So quoted code
##     holding shorter run stays whole.
##   Fence of Nim marks its keywords, declared names, comments, literals and pragmas. So
##     signature reads apart from its doc comment. Shell colours each mark.
##
##   Cost: nested lists flatten to one level. Files keep one level, and renderer says so
##     here rather than guessing indentation.
##   Cost: inline parse is left to right with no backtracking; unmatched marker renders as
##     itself.
##   Cost: Nim marks line by line. So string or comment spanning lines, and char literal of `#`,
##     mark wrongly. Fences here hold neither.

{.experimental: "strictFuncs".}

import std/strutils


type  # Define block of Markdown file, and kinds it can be.
  KindBlock* {.pure.} = enum  ## Define kinds of block file holds.
    Heading, Paragraph, Bullets, Numbers, Tasks, Table, Fence
  Block* = object  ## Define one block of file, with line it opens on for findings.
    kind*: KindBlock  ## Tell what block is.
    level*: int  ## Give heading level, one to six; zero for other kinds.
    lines*: seq[string]
      ## Hold text lines: heading text, paragraph lines, list items, table rows, or fence body.
    language*: string
      ## Hold language fence names after its opening run, as `nim`; empty for other kinds.
    line*: int  ## Locate line block opens on, counted from one.


const  # Spell marks of fences and tasks, and keywords of Nim that fence marks.
  MARK_FENCE = '`'  ## Mark fence by run of this character.
  LENGTH_FENCE_MIN = 3  ## Bound shortest run opening fence.
  MARK_TASK_OPEN = "[ ] "  ## Mark open task item.
  MARK_TASK_DONE = "[x] "  ## Mark done task item.
  KEYWORDS_NIM = [
    "addr", "and", "as", "asm", "bind", "block", "break", "case", "cast", "concept", "const",
    "continue", "converter", "defer", "discard", "distinct", "div", "do", "elif", "else", "end",
    "enum", "except", "export", "finally", "for", "from", "func", "if", "import", "in", "include",
    "interface", "is", "isnot", "iterator", "let", "macro", "method", "mixin", "mod", "nil", "not",
    "notin", "object", "of", "or", "out", "proc", "ptr", "raise", "ref", "return", "shl", "shr",
    "static", "template", "try", "tuple", "type", "using", "var", "when", "while", "xor", "yield",
  ]  ## List keywords of Nim, which fence of Nim marks.
  KEYWORDS_DECLARING = [
    "converter", "func", "iterator", "macro", "method", "proc", "template", "type",
  ]  ## List keywords whose next name fence of Nim marks as declared.



#[ Block Parsing ]#

func fence(line: string): int =
  ## Count backticks opening line; zero when fewer than fence needs.
  for c in line:
    if c != MARK_FENCE: break
    inc result
  if result < LENGTH_FENCE_MIN: result = 0


func headingLevel(line: string): int =
  ## Count `#` opening heading line; zero when line is no heading.
  for c in line:
    if c != '#': break
    inc result
  if result == 0 or result > 6 or line.len <= result or line[result] != ' ': result = 0


func isBullet(line: string): bool =
  ## Tell whether line opens bullet item.
  line.startsWith("- ") or line.startsWith("* ")


func textNumbered(line: string): int =
  ## Read offset of text after `1. ` marker; zero when line opens no numbered item.
  var i = 0
  while i < line.len and line[i].isDigit: inc i
  if i > 0 and i + 1 < line.len and line[i] == '.' and line[i+1] == ' ': i + 2 else: 0


func parseBlocks*(source: string): seq[Block] =
  ## Split file into blocks, in order.

  func isStartBlock(line: string): bool =
    ## Tell whether line opens block of its own, so ends paragraph before it.
    line.headingLevel > 0 or line.fence > 0 or line.isBullet or line.textNumbered > 0 or
        line.startsWith("|")

  let lines = source.splitLines
  var i = 0
  while i < lines.len:
    let
      line = lines[i]
      stripped = line.strip
    if stripped.len == 0:
      inc i
      continue

    # Read fence whole, up to closing run of at least same length.
    let fence = line.fence
    if fence > 0:
      var body: seq[string]
      let opening = i + 1
      inc i
      while i < lines.len and lines[i].strip(leading = false).fence < fence:  # Close on run.
        body.add lines[i]
        inc i
      result.add Block(
        kind: KindBlock.Fence,
        lines: body,
        language: line[fence .. ^1].strip,
        line: opening,
      )
      inc i
      continue

    # Read heading as one line.
    let level = line.headingLevel
    if level > 0:
      result.add Block(
        kind: KindBlock.Heading,
        level: level,
        lines: @[line[level+1 .. ^1].strip],
        line: i + 1,
      )
      inc i
      continue

    # Read table rows while lines open with pipe.
    if line.startsWith("|"):
      var rows: seq[string]
      let opening = i + 1
      while i < lines.len and lines[i].startsWith("|"):
        rows.add lines[i]
        inc i
      result.add Block(kind: KindBlock.Table, lines: rows, line: opening)
      continue

    # Read list items, each with its indented continuation lines.
    if line.isBullet or line.textNumbered > 0:
      let
        is_numbered = line.textNumbered > 0
        opening = i + 1
      var
        items: seq[string]
        is_task = false
      while i < lines.len:
        let current = lines[i]
        if (is_numbered and current.textNumbered > 0) or (not is_numbered and current.isBullet):
          let text = if is_numbered: current[current.textNumbered .. ^1] else: current[2 .. ^1]
          if text.startsWith(MARK_TASK_OPEN) or text.startsWith(MARK_TASK_DONE): is_task = true
          items.add text
        elif current.startsWith("  ") and current.strip.len > 0 and items.len > 0:
          items[^1].add " " & current.strip
        else:
          break
        inc i
      let kind =
        if is_task: KindBlock.Tasks
        elif is_numbered: KindBlock.Numbers
        else: KindBlock.Bullets
      result.add Block(kind: kind, lines: items, line: opening)
      continue

    # Read paragraph up to blank line or block of its own.
    var text: seq[string]
    let opening = i + 1
    while i < lines.len and lines[i].strip.len > 0:
      if text.len > 0 and lines[i].isStartBlock: break
      text.add lines[i].strip
      inc i
    result.add Block(kind: KindBlock.Paragraph, lines: text, line: opening)



#[ Inline Rendering ]#

func escapeHtml*(text: string): string =
  ## Escape text for HTML body and attribute alike.
  for c in text:
    case c
    of '&': result.add "&amp;"
    of '<': result.add "&lt;"
    of '>': result.add "&gt;"
    of '"': result.add "&quot;"
    of '\'': result.add "&#39;"
    else: result.add c


func renderInline*(text: string): string =
  ## Render inline markup: code, bold, italic and links; everything else escaped.
  var i = 0
  while i < text.len:
    let c = text[i]

    # Render code span verbatim, escaped, up to matching backtick run.
    if c == '`':
      var run = 0
      while i + run < text.len and text[i+run] == '`': inc run
      let close = text.find(repeat('`', run), i + run)
      if close > 0:
        result.add "<code>" & escapeHtml(text[i+run..<close].strip) & "</code>"
        i = close + run
        continue
      result.add escapeHtml(text[i..<i+run])
      i += run
      continue

    # Render bold between double stars.
    if c == '*' and i + 1 < text.len and text[i+1] == '*':
      let close = text.find("**", i + 2)
      if close > i + 2:
        result.add "<strong>" & renderInline(text[i+2..<close]) & "</strong>"
        i = close + 2
        continue

    # Render italic between single stars or underscores at word edges.
    if (c == '*' or c == '_') and i + 1 < text.len and text[i+1] != ' ' and
        (i == 0 or text[i-1] in {' ', '(', '['}):
      let close = text.find(c, i + 1)
      if close > i + 1 and (close + 1 == text.len or text[close+1] notin Letters + Digits):
        result.add "<em>" & renderInline(text[i+1..<close]) & "</em>"
        i = close + 1
        continue

    # Render link from bracketed text and parenthesised address.
    if c == '[':
      let close = text.find("](", i + 1)
      if close > i:
        let finish = text.find(')', close + 2)
        if finish > close:
          let address = text[close+2..<finish]
          result.add "<a href=\"" & escapeHtml(address) & "\">" &
              renderInline(text[i+1..<close]) & "</a>"
          i = finish + 1
          continue

    result.add escapeHtml($c)
    inc i



#[ Code Rendering ]#

func renderNim*(line: string): string =
  ## Render one line of Nim, marking keywords, declared name, comments, literals and pragmas.

  func span(class, text: string): string =
    ## Wrap escaped text in span of class.
    "<span class=\"" & class & "\">" & escapeHtml(text) & "</span>"

  var
    i = 0
    is_declaring = false
  while i < line.len:
    let c = line[i]
    if c == '#':
      result.add span(if line.continuesWith("##", i): "doc" else: "cm", line[i .. ^1])
      break
    elif c == '"':
      var finish = i + 1
      while finish < line.len and line[finish] != '"':
        if line[finish] == '\\': inc finish
        inc finish
      finish = min(finish, line.len - 1)
      result.add span("st", line[i .. finish])
      i = finish + 1
    elif line.continuesWith("{.", i):
      let
        close = line.find(".}", i + 2)
        finish = if close < 0: line.len - 1 else: close + 1
      result.add span("pr", line[i .. finish])
      i = finish + 1
    elif c == '`' and line.find('`', i + 1) > i:
      let finish = line.find('`', i + 1)
      result.add(if is_declaring: span("nm", line[i .. finish]) else: escapeHtml(line[i .. finish]))
      is_declaring = false
      i = finish + 1
    elif c in IdentStartChars:
      var finish = i
      while finish + 1 < line.len and line[finish + 1] in IdentChars: inc finish
      let word = line[i .. finish]
      if word in KEYWORDS_NIM:
        result.add span("kw", word)
        is_declaring = word in KEYWORDS_DECLARING
      else:
        result.add(if is_declaring: span("nm", word) else: escapeHtml(word))
        is_declaring = false
      i = finish + 1
    else:
      if c != ' ': is_declaring = false
      result.add escapeHtml($c)
      inc i



#[ Block Rendering ]#

func splitCells*(row: string): seq[string] =
  ## Split pipe table row into trimmed cells; `rows.nim` reads table of pages by it.
  var inner = row.strip
  if inner.startsWith("|"): inner = inner[1 .. ^1]
  if inner.endsWith("|"): inner = inner[0 ..< ^1]
  for cell in inner.split('|'): result.add cell.strip


func renderFence*(lines: seq[string], language: string, first = 0): string =
  ## Render fenced code, numbering lines from `first` where positive.
  result = "<pre class=\"code\" data-lang=\"" & escapeHtml(language) & "\"><code>"
  for i, line in lines:
    let
      number = if first > 0: "<span class=\"ln\">" & $(first + i) & "</span>" else: ""
      text = if language == "nim": renderNim(line) else: escapeHtml(line)
    result.add "<span class=\"cl\">" & number & text & "</span>\n"
  result.add "</code></pre>"


func renderBlock*(node: Block, offset = 1): string =
  ## Render one block; `offset` lowers heading levels so file nests under page heading.

  func renderTable(rows: seq[string]): string =
    ## Render pipe table; first row is header when second divides.

    func isDivider(row: string): bool =
      ## Tell whether table row divides header from body: dashes and colons only.
      for cell in row.splitCells:
        if cell.len == 0 or not cell.allCharsInSet({'-', ':', ' '}): return false
      true

    let has_header = rows.len > 1 and rows[1].isDivider
    result = "<div class=\"table\"><table>"
    for i, row in rows:
      if has_header and i == 1: continue
      let tag = if has_header and i == 0: "th" else: "td"
      result.add "<tr>"
      for cell in row.splitCells:
        result.add "<" & tag & ">" & renderInline(cell) & "</" & tag & ">"
      result.add "</tr>"
    result.add "</table></div>"

  case node.kind
  of KindBlock.Heading:
    let tag = "h" & $min(node.level + offset, 6)
    "<" & tag & ">" & renderInline(node.lines[0]) & "</" & tag & ">"
  of KindBlock.Paragraph:
    "<p>" & renderInline(node.lines.join(" ")) & "</p>"
  of KindBlock.Bullets, KindBlock.Numbers:
    let tag = if node.kind == KindBlock.Numbers: "ol" else: "ul"
    var html = "<" & tag & ">"
    for item in node.lines: html.add "<li>" & renderInline(item) & "</li>"
    html & "</" & tag & ">"
  of KindBlock.Tasks:
    var html = "<ul class=\"tasks\">"
    for item in node.lines:
      let (mark, text) =
        if item.startsWith(MARK_TASK_DONE): ("done", item[MARK_TASK_DONE.len .. ^1])
        elif item.startsWith(MARK_TASK_OPEN): ("open", item[MARK_TASK_OPEN.len .. ^1])
        else: ("open", item)
      html.add "<li class=\"" & mark & "\">" & renderInline(text) & "</li>"
    html & "</ul>"
  of KindBlock.Table:
    renderTable(node.lines)
  of KindBlock.Fence:
    renderFence(node.lines, node.language)


func renderBlocks*(blocks: openArray[Block], offset = 1): string =
  ## Render blocks in order.
  for b in blocks: result.add renderBlock(b, offset)
