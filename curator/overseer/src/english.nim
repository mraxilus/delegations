## Enforce Simplified Technical English in governed prose (Article VI.8).
##   ASD-STE100 is ASD's specification, Issue 9.
##     It holds 53 writing rules and dictionary of about 900 approved words.
##     Dictionary is ASD's and is not copied here.
##   Three rules are mechanical enough to check:
##     Sentence length.
##     Paragraph length.
##     Words outside dictionary that have one approved replacement.
##   Rest holds by reading, as `GUIDE.md` sets out.
##   Root documents and five templates are data in `PATHS_ENGLISH`.
##   Every other governed document derives from layout:
##     README of each project root and each domain.
##     Three records of each project.
##   Project or domain added later is read from its first line, not when curator remembers to
##       widen list.
##   Charter text that other repositories copy is data too, in `DIRECTORIES_CHARTER`.
##     It is each Markdown file below such directory, nested style included.
##     It is read since no check of copy reads it.
##     Cost: list names each directory, so project that starts to distil charter joins by hand.
##   Record nested below project directory is not governed yet.
##     Widening to prose under `simulation/` or `design/` reddens such project.
##     So it lands as duty 3 says, and record holds it as open question.
##   Records of project whose prose stays in its own language are not governed.
##     Its entry names suite holding that prose (`prose_own.nim`).
##     Every other check reads them.
##   Block is bullet, numbered item or run of plain lines, each read alone.
##     So list of six bullets is six blocks rather than one paragraph of six sentences.
##   Quotation is skipped whole.
##     Quoted text comes from outside this repository, so delegate may not rewrite it.
##     Finding on it could never be fixed.
##   Backticked span counts as one word, since reader takes `nim r koch check` as one name.
##
##   Cost: finding names line block opens on, never line sentence opens on.
##     Block is short by rule this check enforces, so distance is small.
##   Cost: sentence ends at stop after letter or closing bracket.
##     So abbreviation carrying period ends sentence early.
##     STE bans those abbreviations, and table below names two.
##   Cost: replacement table is short list rather than dictionary.
##     Word outside it passes, and reading catches what table misses.
##   Cost: 25 words is limit for description. Procedure's 20 goes unchecked, since check
##     cannot tell instruction from description.
##   Cost: front matter and fenced code are skipped, so `about:` line of issue template holds
##     by reading.
##   Cost: worked example inside quotation goes unchecked, such as one `GUIDE.md` carries.
##     It holds by reading, as rest of guide does.

{.experimental: "strictFuncs".}

import std/[options, sequtils, sets, strutils, tables]
import ./[domains, findings, layout, markdown, prose_own]


const  #  List texts that check reads, and bounds and words that it holds them to.
  PATHS_ENGLISH = [
    ".github/ISSUE_TEMPLATE/brief.md",
    ".github/ISSUE_TEMPLATE/process-change.md",
    ".github/ISSUE_TEMPLATE/queued-work.md",
    ".github/ISSUE_TEMPLATE/review-finding.md",
    ".github/pull_request_template.md",
    "AGENTS.md",
    "CLAUDE.md",
    "CONSTITUTION.md",
    "CONTRIBUTOR.md",
    "COORDINATOR.md",
    "CURATOR.md",
    "EXAMPLES.md",
    "GLOSSARY.md",
    "GUIDE.md",
    "README.md",
    "STYLE.md",
  ]
    ## List root documents and templates this check reads, which no rule derives.
    ##   Records joined governed set once every one was written in this register.
    ##     That was cheapest moment.
    ##     Widening costs more with every line of prose written after it.
    ##   They are derived rather than listed since then, so next project pays that cost at birth.
  DIRECTORIES_CHARTER* = ["curator/wayfarer"]
    ## List project directories that hold charter text other repositories copy.
    ##   Check reads each Markdown file below; records there it reads anyway (`FILES_PROJECT`).
    ##   Copy holds core and style alone, with no checker, so this check reads them here (#1238).
  WORDS_SENTENCE* = 25
    ## Bound words one sentence may hold, which is STE's limit for descriptive writing.
  SENTENCES_PARAGRAPH* = 6  ## Bound sentences one paragraph may hold.
  WORDS_ECHO = 8
    ## Count words finding quotes back of sentence it names, by which reader searches file.
    ##   Eight name one sentence of file for 97 in 100 of long sentences here, 3,552 of them (2026-12-27).
    ##     Six name one for 94 in 100, and ten for 98.
  WORD_SPAN = "name"
    ## Spell word backticked span collapses to, so identifier counts once however long it is.
  REPLACEMENTS = [
    ("additional", "more"),
    ("additionally", "also"),
    ("aforementioned", "this"),
    ("amongst", "among"),
    ("approximately", "about"),
    ("assist", "help"),
    ("attempt", "try"),
    ("commence", "start"),
    ("demonstrate", "show"),
    ("e.g", "for example"),
    ("eliminate", "remove"),
    ("endeavour", "try"),
    ("ensure", "make sure"),
    ("etc", "name what you mean"),
    ("facilitate", "help"),
    ("furthermore", "also"),
    ("hence", "so"),
    ("i.e", "that is"),
    ("in order to", "to"),
    ("indicate", "show"),
    ("initiate", "start"),
    ("leverage", "use"),
    ("mend", "fix, or say what changed"),
    ("mendable", "fixable, or say what would change"),
    ("mended", "fixed, or say what changed"),
    ("mending", "fixing, or say what changes"),
    ("mends", "fixes, or name the changes"),
    ("methodology", "method"),
    ("modify", "change"),
    ("moreover", "also"),
    ("mutant", "say what you changed in the code on purpose, and what should catch it"),
    ("mutants", "say what you changed in the code on purpose, and what should catch it"),
    ("nevertheless", "but"),
    ("numerous", "many"),
    ("obtain", "get"),
    ("perform", "do"),
    ("possess", "have"),
    ("prior to", "before"),
    ("purchase", "buy"),
    ("regarding", "about"),
    ("subsequently", "then"),
    ("sufficient", "enough"),
    ("terminate", "stop"),
    ("thus", "so"),
    ("utilisation", "use"),
    ("utilise", "use"),
    ("utilize", "use"),
    ("via", "by"),
    ("whilst", "while"),
  ]
    ## Pair each word outside approved dictionary with word STE approves, matched without case.
    ##   Two carry period, since token keeps period STE's own spelling holds.
    ##   Each form of `mend` and `mutant` stands here as Architect ruled on #1149.
    ##     Its help asks for plain rewording rather than one word in its place.
    ##     Ruling of 2026-12-02 there says so.


type Block* = object  ## Define one prose block and lines it opens and closes on.
  text*: string  ## Hold words joined by single space, backticked spans collapsed.
  line*: int  ## Locate block by line it opens on, 1-based.
  last*: int  ## Locate block by line it closes on, 1-based.


func spansCollapsed*(text: string): string =
  ## Replace every backticked span with one word, so identifier counts once.
  var is_code = false
  for c in text:
    if c == '`':
      if not is_code: result.add WORD_SPAN
      is_code = not is_code
    elif not is_code: result.add c


func markerLen*(line: string): int =
  ## Read length of list marker line opens with; zero when line opens none.
  if line.len > 1 and line[0] in {'-', '*', '+'} and line[1] == ' ': return 2
  var i = 0
  while i < line.len and line[i] in Digits: inc i
  if i > 0 and i + 1 < line.len and line[i] in {'.', ')'} and line[i + 1] == ' ': return i + 2
  0


func matterOut(markdown: string): string =
  ## Clear front matter, i.e. lines from opening rule to next one, keeping line count.
  let lines = markdown.splitLines
  if lines.len == 0 or lines[0].strip != "---": return markdown
  var closed = -1
  for i in 1 .. lines.high:
    if lines[i].strip == "---":
      closed = i
      break
  if closed < 0: return markdown
  var kept = lines
  for i in 0 .. closed: kept[i] = ""
  kept.join("\n")


func isCarrying(line: string): bool =
  ## Decide whether line carries prose, i.e. is none of blank, rule, table row, heading, quote.
  let s = line.strip
  s.len > 0 and not s.startsWith("|") and not s.isLineHeading and
    not s.startsWith("---") and not s.startsWith(">")


func gathered(fragments: seq[string]): string =
  ## Join lines of block, then collapse spans, so span is read whole however it wraps.
  fragments.join(" ").spansCollapsed.splitWhitespace.join(" ")


func blocks*(markdown: string): seq[Block] =
  ## Collect prose blocks, each list item and each run of plain lines standing alone.
  ##   Spans collapse over whole block, since span wrapped over line end is still one name.
  var
    carried: seq[string]
    (opened, closed) = (0, 0)
  let lines = markdown.fencedOut.matterOut.splitLines
  for i, line in lines:
    let s = line.strip.multiReplace(("<!--", " "), ("-->", " ")).strip
    if not line.isCarrying or s.len == 0:
      if carried.len > 0:
        result.add Block(text: carried.gathered, line: opened, last: closed)
        carried = @[]
      continue
    let marker = s.markerLen
    if marker > 0 and carried.len > 0:
      result.add Block(text: carried.gathered, line: opened, last: closed)
      carried = @[]
    if carried.len == 0: opened = i + 1
    carried.add s[marker .. ^1]
    closed = i + 1
  if carried.len > 0: result.add Block(text: carried.gathered, line: opened, last: closed)


func linesOpening*(markdown: string, changed: HashSet[int]): HashSet[int] =
  ## Widen changed lines by line each prose block opens on where one of them falls inside it.
  ##   English finding names line block opens on (`findingsEnglish`).
  result = changed
  for b in markdown.blocks:
    for line in b.line .. b.last:
      if line in changed:
        result.incl b.line
        break


func isSentenceEnd*(word: string): bool =
  ## Decide whether word closes sentence, i.e. stop after letter, digit, bracket or mark.
  var i = word.high
  while i >= 0 and word[i] in {'"', '*', '_', '\''}: dec i
  if i < 1 or word[i] notin {'.', '!', '?'}: return false
  word[i - 1] in Letters + Digits or word[i - 1] in {')', ']', '"', '%', '*', '_'}


func sentences*(text: string): seq[string] =
  ## Split block into sentences at every word that closes one.
  var words: seq[string]
  for word in text.splitWhitespace:
    words.add word
    if word.isSentenceEnd:
      result.add words.join(" ")
      words = @[]
  if words.len > 0: result.add words.join(" ")


func opening(sentence: string): string =
  ## Quote back first words of sentence, with ellipsis where more follow.
  let words = sentence.splitWhitespace
  if words.len <= WORDS_ECHO: return sentence
  words[0 ..< WORDS_ECHO].join(" ") & " ..."


func tokenised(text: string): string =
  ## Reduce prose to lowercase words joined by single space, period kept inside word.
  var plain = ""
  for c in text:
    if c in Letters: plain.add c.toLowerAscii
    elif c == '.': plain.add c
    else: plain.add ' '
  var kept: seq[string]
  for token in plain.splitWhitespace:
    let bare = token.strip(chars = {'.'})
    if bare.len > 0: kept.add bare
  " " & kept.join(" ") & " "


func isGoverned*(path: string): bool =
  ## Decide whether this check reads document at path.
  ##   Data above names root documents and templates, and directories of charter text.
  ##   Three arms beyond data above:
  ##     README of project root.
  ##     README of registered domain.
  ##     Record sitting directly in project directory.
  ##   Each derives from layout, so nothing has to be added by hand when project or domain arrives.
  ##   Record of project whose prose stays in its own language is none of them (`isProseOwn`).
  if path in PATHS_ENGLISH: return true
  if path.endsWith(".md") and DIRECTORIES_CHARTER.anyIt(path.startsWith(it & "/")): return true
  let parts = path.split('/')
  if parts[^1] == FILE_README:
    if parts.len == 2 and parts[0] in ROOTS: return true
    if parts.len == 3 and parts[0] == CONTRIBUTOR and parts[1].findDomain.isSome: return true
  let directory = parts.directoryProject
  if directory.len == 0 or path.isProseOwn: return false
  for file in FILES_PROJECT:
    if path == directory & "/" & file: return true
  false


func isForm*(word, term: string): bool =
  ## Decide whether word is term itself, or term with ending of plural, past or `-ing` form.
  ##   Case does not count.
  ##   So term of glossary covers each form of itself (#1149).
  ##   Cost: ending alone counts, so `amend` is no form of `mend`, and neither is irregular form.
  let (w, t) = (word.toLowerAscii, term.toLowerAscii)
  w == t or w in [t & "s", t & "es", t & "d", t & "ed", t & "ing"]


func termsPath*(path: string; glossaries: Table[string, seq[string]]): seq[string] =
  ## Read terms path may write whatever table of replacements says (#1149).
  ##   Terms of root glossary come first, keyed by empty folder.
  ##   Terms of glossary at root of project holding path follow.
  result = glossaries.getOrDefault("")
  let directory = path.split('/').directoryProject
  if directory.len > 0: result.add glossaries.getOrDefault(directory)


func findingsEnglish*(
  path, source: string; terms: openArray[string] = []
): seq[Finding] =
  ## Report long sentence, long paragraph and word outside approved dictionary, whatever path.
  ##   Governed files reach it through `checkEnglish`; hook reaches it with body of post.
  ##   Word that glossary defines passes as term, in each form (`isForm`).
  ##     Glossary's word wins over any other (GUIDE.md, Simplified Technical English).
  ##     Architect ruled so on #1149.
  for b in source.blocks:
    let found = b.text.sentences
    if found.len > SENTENCES_PARAGRAPH:
      result.add finding(
        path,
        b.line,
        Check.LengthParagraph,
        "Paragraph must hold at most " & $SENTENCES_PARAGRAPH &
          " sentences (ASD-STE100); got `" & $found.len & "`.",
        expected = some("at most " & $SENTENCES_PARAGRAPH),
        help = "split it",
      )
    for s in found:
      if s.splitWhitespace.len > WORDS_SENTENCE:
        result.add finding(
          path,
          b.line,
          Check.LengthSentence,
          "Sentence must hold at most " & $WORDS_SENTENCE &
            " words (ASD-STE100); got `" & s.opening & "`.",
          help = "split it",
        )
    let plain = b.text.tokenised
    for (word, approved) in REPLACEMENTS:
      if " " & word & " " in plain and not terms.anyIt(word.isForm(it)):
        result.add finding(
          path,
          b.line,
          Check.WordApproved,
          "Word is outside approved dictionary (ASD-STE100); got `" & word & "`.",
          expected = some(approved),
        )


func checkEnglish*(path, source: string; terms: openArray[string] = []): seq[Finding] =
  ## Report English findings of governed document, which may write terms; other paths pass unread.
  if path.isGoverned: findingsEnglish(path, source, terms) else: @[]
