## Enforce glossary shape: Matt Pocock's CONTEXT.md format under name GLOSSARY.md.
##   Shape:
##     `# <Name>` heading, description, `## Standards` heading, `## Language` heading.
##     Then entries of form `**Term**:` line, definition line(s), optional `_Avoid_:` line.
##   Standards entry is `- **Name**, owner and edition: symbols` (GUIDE.md, Glossary process).
##     Each symbol stands with its table or clause.
##     Check demands bold name closed by comma and colon after it, never edition's truth.
##   Check demands both headings in that order, entry shape, and definition after every term.
##     It never judges content, which is contributor's and Architect's work.
##   Across glossaries: standard project repeats from root, or two projects both list, is finding.
##     Finding stands at later place, and names root as its home, since root holds what two
##         projects share.
##     Moving standard is propagation, so finding is curator's in any project.
##
##   Cost: zero terms and zero standards pass; format creates entries lazily as they resolve.
##   Cost: standard renamed by one word passes across check; it catches copy, never paraphrase,
##     as `duplicates.nim` does.
##
##   People words: root glossary names Architect, Delegate, Curator and Contributor.
##     It lists synonyms to avoid under each.
##     Those for people are `WORDS_PEOPLE`.
##     Root files and curator records are held to them outside code (GLOSSARY.md, Language).
##     List is people only.
##       Full avoid list holds build, rules and version, which have plain senses everywhere.

{.experimental: "strictFuncs".}

import std/[strutils, tables]
import ./[findings, markdown]


const  #  Spell headings and place of root glossary.
  HEADING_STANDARDS* = "## Standards"
    ## Spell heading under which glossary names standards its symbols come from.
  HEADING_LANGUAGE = "## Language"  ## Spell heading under which glossary defines its terms.
  GLOSSARY_ROOT* = "GLOSSARY.md"
    ## Locate root glossary, home of every standard two projects share.


const WORDS_PEOPLE = [
  "owner", "user", "session", "agent", "bot", "maintainer", "developer", "worker", "author",
  "assistant", "admin", "director", "reviewer", "persona",
]
  ## List words glossary avoids for people, matched whole and without case, plural included.
  ##   `identity`, avoided under Role, is left out: it is algebra's word in `curator/teacher`.


func isLineTerm*(line: string): bool =
  ## Decide whether line opens glossary entry, i.e. `**Term**:`.
  line.len > 5 and line.startsWith("**") and line.endsWith("**:")


func termsIn*(source: string): seq[string] =
  ## Read term of each entry of glossary, lowercase and in order, as `**Pin**:` gives `pin`.
  ##   So `english` skips word glossary defines (#1149).
  for line in source.splitLines:
    if line.isLineTerm: result.add line[2 ..< ^3].toLowerAscii


func isLineStandard*(line: string): bool =
  ## Decide whether line opens standards entry, i.e. `- **Name**, owner and edition: symbols`.
  if not line.startsWith("- **"): return false
  let close = line.find("**", 4)
  close > 4 and close + 2 < line.len and line[close + 2] == ',' and ':' in line[close + 2 .. ^1]


func standardsIn*(source: string): seq[(int, string)] =
  ## Collect one-based line and bold name of every standards entry, in order.
  var is_inside = false
  let lines = source.splitLines
  for i, line in lines:
    if line.isLineHeading:
      is_inside = line == HEADING_STANDARDS
      continue
    if is_inside and line.isLineStandard:
      result.add (i + 1, line[4 ..< line.find("**", 4)])


func checkGlossary*(path, source: string): seq[Finding] =
  ## Report missing or misplaced headings, malformed standards, and terms lacking definition.
  if not source.firstNonBlank.startsWith("# "):
    result.add finding(path, 1, Check.FormGlossary, "Glossary must open with `# <Name>` heading.")
  let headings = source.linesHeading
  if HEADING_STANDARDS notin headings:
    result.add finding(path, 0, Check.FormGlossary, "Glossary lacks `## Standards` heading.")
  if HEADING_LANGUAGE notin headings:
    result.add finding(path, 0, Check.FormGlossary, "Glossary lacks `## Language` heading.")
  if headings.find(HEADING_STANDARDS) > headings.find(HEADING_LANGUAGE) and
      HEADING_LANGUAGE in headings:
    result.add finding(
      path,
      0,
      Check.FormGlossary,
      "Glossary must put `## Standards` before `## Language`.",
    )
  let lines = source.splitLines
  var is_standards = false
  for i, line in lines:
    if line.isLineHeading: is_standards = line == HEADING_STANDARDS
    if is_standards and line.startsWith("- ") and not line.isLineStandard:
      result.add finding(
        path,
        i + 1,
        Check.FormGlossary,
        "Standard must read `- **Name**, owner and edition: symbols`; got `" & line & "`.",
      )
    if not line.isLineTerm: continue
    let
      next = if i + 1 < lines.len: lines[i + 1] else: ""
      is_defined = next.strip.len > 0 and not next.isLineHeading and
        not next.isLineTerm and not next.startsWith("_Avoid_")
    if not is_defined:
      result.add finding(
        path,
        i + 1,
        Check.FormGlossary,
        "Term lacks definition on next line; got `" & line[2 ..< line.len - 3] & "`.",
      )


func checkStandardsAcross*(glossaries: openArray[(string, string)]): seq[Finding] =
  ## Report standard project glossary repeats from root, or two project glossaries both list.
  ##   Later place is named, since earlier one is where it belongs unless root should hold it.
  var names_root: seq[string]
  for (path, source) in glossaries:
    if path == GLOSSARY_ROOT:
      for (_, name) in source.standardsIn: names_root.add name
  var lut_path_by_name = initTable[string, string]()
  for (path, source) in glossaries:
    if path == GLOSSARY_ROOT: continue
    for (line, name) in source.standardsIn:
      if name in names_root:
        result.add finding(
          path,
          line,
          Check.StandardRoot,
          "Standard is in root glossary already, so project must not repeat it; got `" &
            name & "`.",
          is_propagation = true,
        )
      elif name in lut_path_by_name:
        result.add finding(
          path,
          line,
          Check.StandardRoot,
          "Standard two projects list belongs in root glossary; got `" & name &
            "`, also in `" & lut_path_by_name[name] & "`.",
          is_propagation = true,
        )
      else: lut_path_by_name[name] = path


func withoutCode(line: string): string =
  ## Clear backticked spans of one line, so command and path pass unread.
  var is_inside = false
  for c in line:
    if c == '`': is_inside = not is_inside
    result.add(if is_inside or c == '`': ' ' else: c)


func withoutAddresses(line: string): string =
  ## Clear target of each link of one line, and each web address, since other party named its words.
  ##   Text of link stays, since writer of prose chose it.
  ##   Target runs to bracket that closes it, brackets inside counted, and one after `\` skipped.
  ##     It ends at first space too, since title of link after it is prose; `<` and `>` hold space.
  ##   Address outside link runs to space, `)`, `>` or comma.
  result = line
  var i = 0
  while i < line.len:
    var stop = i
    if line.continuesWith("](", i):
      var depth = 0
      let is_angled = i + 2 < line.len and line[i + 2] == '<'
      stop = i + 1
      while stop < line.len:
        if is_angled:
          if line[stop] == '>': break
        elif line[stop] in Whitespace: break
        elif line[stop] == '\\': inc stop
        elif line[stop] == '(': inc depth
        elif line[stop] == ')':
          dec depth
          if depth == 0: break
        inc stop
    elif line.continuesWith("https://", i) or line.continuesWith("http://", i):
      while stop < line.len and line[stop] notin Whitespace + {')', ',', '>'}: inc stop
    if stop == i:
      inc i
      continue
    for k in i ..< min(stop, line.len): result[k] = ' '
    i = stop


func isCharWord(c: char): bool =
  ## Decide whether character continues word.
  c in Letters or c in Digits or c == '_'


func wordsPeopleIn*(line: string): seq[string] =
  ## Collect people words line uses outside code and web addresses, as written, in order.
  let text = line.withoutCode.withoutAddresses
  var i = 0
  while i < text.len:
    if not text[i].isCharWord:
      inc i
      continue
    var j = i
    while j < text.len and text[j].isCharWord: inc j
    let
      word = text[i ..< j]
      bare = word.toLowerAscii.strip(leading = false, chars = {'s'})
    if bare in WORDS_PEOPLE or word.toLowerAscii in WORDS_PEOPLE: result.add word
    i = j


func isLineImport(line: string): bool =
  ## Decide whether line is import of Claude Code, i.e. `@` then path alone on its line.
  ##   Import names file and holds no prose, and Claude Code loads none inside code.
  ##     So it stands outside backticks, as `@AGENTS.md` of `CLAUDE.md` does.
  ##     Import inside sentence stays prose.
  ##   Path holds `/` or `.` before its last character.
  ##     So word alone after `@`, as `@agents` or `@agents.`, names no file and stays prose.
  ##   Cost: import of file at root with no extension reads as prose.
  let s = line.strip
  if s.len < 2 or s[0] != '@' or s.find(Whitespace) >= 0: return false
  s[1 ..< ^1].find({'.', '/'}) >= 0


func checkWordsPeople*(path, source: string): seq[Finding] =
  ## Report people word glossary avoids, outside fenced code, code spans, addresses, tables and
  ##     imports.
  let lines = source.fencedOut.splitLines
  for i, line in lines:
    if line.strip.startsWith("|") or line.isLineImport: continue
    for word in line.wordsPeopleIn:
      result.add finding(
        path,
        i + 1,
        Check.WordPeople,
        "Glossary avoids this word for people (GLOSSARY.md); got `" & word & "`.",
        help = "write agreed term",
      )
