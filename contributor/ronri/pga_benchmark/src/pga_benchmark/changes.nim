## Read proposed change to library from its Markdown file, and apply it to library's files at pin.
##   Change is Markdown, so reader reads it and audit checks it. It holds title, then why, then
##     one section per edit. Edit is quote and replacement, whole file with digest of what it
##     replaces, or new file:
##
##     ```
##     ## Edit `pga/operators.nim`           quote must occur once at pin, on whole lines
##     ## Replace `pga/cayleys.nim` from `9f3a...`   file at pin must hash to digest
##     ## Add `pga/scalars.nim`             file must be absent at pin; one fence holds it whole
##     ```
##
##   Edit holds quote rather than line range. Line numbers move with every library commit, and
##     quote moves only when its own lines do. So change that still applies at head is one that
##     still says what it meant. Quote found nowhere, or twice, is finding, never guess.
##   Digest guards whole-file replacement, which carries no quote. File that changed at head
##     makes replacement stale. Staleness is finding rather than silent overwrite.
##   New file guards itself by absence. File that head adds under same path makes addition
##     stale. So it is finding rather than overwrite too.
##   Application is pure over map of path to text. So tests feed synthetic library and evaluation
##     runner feeds checkout.
##
##   Cost: digest is `std/hashes` of file text, not cryptographic. It detects change, which is
##     all it is asked, and needs no process or package.

{.experimental: "strictFuncs".}

import std/[hashes, strutils, tables]

import ./[guard, markdown]


type  # Define edit of library file, and change that holds edits in order.
  KindEdit* {.pure.} = enum  ## Define how edit reaches its file.
    Quote, Replace, Add
  Edit* = object  ## Define one edit to one library file.
    kind*: KindEdit  ## Quote replaced in place, whole file replaced, or file added.
    path*: string  ## Locate file by library-relative path, as `pga/operators.nim`.
    quote*: string  ## Quote text at pin edit replaces; empty unless quote edit.
    replacement*: string  ## Hold text put in its place, whole file in its place, or new file.
    digest*: string  ## Digest file at pin must have, for whole-file replacement; empty otherwise.
    line*: int  ## Locate line of change file edit's section opens on, for findings.
  Change* = object  ## Define one proposed change: title, why, and edits in order.
    title*: string  ## Hold heading of change file.
    why*: seq[Block]  ## Give reason, as blocks between title and first edit.
    edits*: seq[Edit]  ## List edits applied in order.


const  # Spell openings of headings that name each kind of edit.
  OPENING_EDIT = "Edit `"  ## Spell opening of heading naming quote edit.
  OPENING_REPLACE = "Replace `"  ## Spell opening of heading naming whole-file replacement.
  OPENING_ADD = "Add `"  ## Spell opening of heading naming new file.
  SEPARATOR_DIGEST = "` from `"  ## Separate path and digest in replacement heading.



#[ Digests ]#

func digest*(text: string): string =
  ## Digest text as 16 hexadecimal digits.
  toHex(cast[uint64](hash(text))).toLowerAscii



#[ Parsing ]#

func pathBetween(heading, opening: string): string =
  ## Read path in backticks after opening; empty when heading does not carry one.
  if not heading.startsWith(opening): return ""
  let close = heading.find('`', opening.len)
  if close < 0: "" else: heading[opening.len..<close]


func parseChange*(path, source: string): (Change, seq[Finding]) =
  ## Read change file at path; malformed section is finding naming its line.
  let blocks = parseBlocks(source)
  var
    change: Change
    findings: seq[Finding]
    i = 0

  # Take title from first heading, which must be level one.
  if blocks.len == 0 or blocks[0].kind != KindBlock.Heading or blocks[0].level != 1:
    return (change, @[Finding(path: path, line: 1, message: "Change needs `# Title`; got none.")])
  change.title = blocks[0].lines[0]
  i = 1

  # Take why up to first edit section.
  while i < blocks.len and not (blocks[i].kind == KindBlock.Heading and blocks[i].level == 2):
    change.why.add blocks[i]
    inc i

  # Take each edit section with its fences.
  while i < blocks.len:
    let heading = blocks[i]
    inc i
    if heading.kind != KindBlock.Heading or heading.level != 2: continue
    var fences: seq[Block]
    while i < blocks.len and blocks[i].kind == KindBlock.Fence:
      fences.add blocks[i]
      inc i
    let
      text = heading.lines[0]
      path_edit = text.pathBetween(OPENING_EDIT)
      path_replace = text.pathBetween(OPENING_REPLACE)
      path_add = text.pathBetween(OPENING_ADD)
    if path_edit.len > 0:
      if fences.len != 2:
        findings.add Finding(
          path: path,
          line: heading.line,
          message: "Edit needs quote and replacement fences; got `" & $fences.len & "`.",
        )
        continue
      change.edits.add Edit(
        kind: KindEdit.Quote,
        path: path_edit,
        quote: fences[0].lines.join("\n"),
        replacement: fences[1].lines.join("\n"),
        line: heading.line,
      )
    elif path_replace.len > 0:
      let
        opening = OPENING_REPLACE & path_replace & SEPARATOR_DIGEST
        digest = if text.startsWith(opening): text[opening.len .. ^1].strip(chars = {'`'}) else: ""
      if digest.len == 0 or fences.len != 1:
        findings.add Finding(
          path: path,
          line: heading.line,
          message: "Replace needs digest and one fence; got `" & text & "`.",
        )
        continue
      change.edits.add Edit(
        kind: KindEdit.Replace,
        path: path_replace,
        replacement: fences[0].lines.join("\n") & "\n",
        digest: digest,
        line: heading.line,
      )
    elif path_add.len > 0:
      if fences.len != 1:
        findings.add Finding(
          path: path,
          line: heading.line,
          message: "Add needs one fence; got `" & $fences.len & "`.",
        )
        continue
      change.edits.add Edit(
        kind: KindEdit.Add,
        path: path_add,
        replacement: fences[0].lines.join("\n") & "\n",
        line: heading.line,
      )
    else:
      findings.add Finding(
        path: path,
        line: heading.line,
        message: "Section is neither Edit, Replace nor Add; got `" & text & "`.",
      )
  (change, findings)



#[ Application ]#

func linePartial(text, quote: string): string =
  ## Read line that quote holds part of; empty where quote opens and closes on ends of lines.
  ##   Replacement of part leaves rest of line behind, so it damages line that another change grew.
  let
    first = text.find(quote)
    last = first + quote.len  # Past end of quote.
    is_cut_before = first > 0 and text[first-1] != '\n'
    is_cut_after = last < text.len and text[last] != '\n' and not quote.endsWith('\n')
  if not (is_cut_before or is_cut_after): return
  let
    at = if is_cut_before: first else: last  # Never 0, so line before it is there to search.
    closes = text.find('\n', at)
  text[text.rfind('\n', last = at - 1) + 1 ..< (if closes < 0: text.len else: closes)]


func applyChange*(files: var Table[string, string], change: Change, source: string): seq[Finding] =
  ## Apply change to map of library path to text, in order; each misfit is finding.
  ##   Quote must occur exactly once, on whole lines; whole-file digest must match text at pin; new
  ##     file must be absent.
  for edit in change.edits:
    # Add new file where none stands; any other edit needs file it reaches.
    if edit.kind == KindEdit.Add:
      if edit.path in files:
        result.add Finding(
          path: source,
          line: edit.line,
          message: "Library holds file already; got `" & edit.path & "`.",
        )
        continue
      files[edit.path] = edit.replacement
      continue
    if edit.path notin files:
      result.add Finding(
        path: source,
        line: edit.line,
        message: "Library holds no such file; got `" & edit.path & "`.",
      )
      continue

    # Replace file whole where its digest still holds, or quote where it occurs once.
    let text = files[edit.path]
    if edit.kind == KindEdit.Replace:
      let digest = text.digest
      if digest != edit.digest:
        result.add Finding(
          path: source,
          line: edit.line,
          message: "File changed since replacement was written; got digest `" & digest & "`.",
        )
        continue
      files[edit.path] = edit.replacement
      continue
    let count = text.count(edit.quote)
    if count != 1:
      result.add Finding(
        path: source,
        line: edit.line,
        message: "Quote must occur once in `" & edit.path & "`; got `" & $count & "`.",
      )
      continue
    let line = text.linePartial(edit.quote)
    if line.len > 0:
      result.add Finding(
        path: source,
        line: edit.line,
        message: "Quote must hold whole lines of `" & edit.path & "`; got part of `" & line & "`.",
      )
      continue
    files[edit.path] = text.replace(edit.quote, edit.replacement)


func lineQuoted*(text, quote: string): int =
  ## Read line quote opens on, counted from one; zero where quote is absent.
  let at = text.find(quote)
  if at < 0: 0 else: text[0..<at].count('\n') + 1
