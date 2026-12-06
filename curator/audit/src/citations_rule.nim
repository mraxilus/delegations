## Hold each citation of rule, as `VI.5`, to rule constitution holds (CURATOR.md, duty 1).
##   Citation is run of numerals `I`, `V` and `X`, stop, then digits, as `XII.16`; `Article` may
##     open it, and `Article XII` alone cites article. Renumbered or removed rule leaves citation
##     naming nothing, and only check sees it, since reader trusts citation (`D1 a` of #1192).
##   Range, as `IX.5-6`, cites each rule from its first to its last.
##   Articles are `## Article` headings of document, and rules are numbered items at line start
##     under each, as constitution writes them; subsection of article continues its numbering.
##   Citation is held to CONSTITUTION.md at root, in every file: port of charter keeps number of
##     each rule of its source, so citation in its files names rule of source too.
##   Text read: Markdown outside fences, and comments of every kind through `comments.nim`, as
##     `citations_section.nim` reads them; each line is read alone.
##   Number after word naming part of other authority, as `Chapter II.3`, cites that authority,
##     so it passes.
##
##   Cost: citation in string literal passes unread, for reasons `citations_section.nim` gives;
##     suite holds each citation of `curator/audit/src`, literal included, since its messages
##     cite rules most. Literal of other project, as message of its build tool, passes.
##   Cost: rule of constitution after word of other authority, as `section VI.5`, passes unread;
##     plural, as `Chapters II.3`, and word parted from number by comma or backtick read citation.
##   Cost: citation wrapped after `Article` keeps its rule on next line, which is read; article
##     alone wrapped so, as `Article` then `XII`, passes unread.
##   Cost: file of port citing rule that port leaves out passes, since root holds it.
##   Cost: tree without CONSTITUTION.md at root, as fixture of other suite, reports nothing.
##   Cost: each file is scanned once more for numerals before stop and digit; comments are read
##     only where scan finds one. Time is unmeasured.

{.experimental: "strictFuncs".}

import std/[options, strutils, tables]
import ./[citations_section, comments, findings, kinds, layout, markdown]


type  #  Define rules each article holds, and citation line holds.
  Articles = Table[string, seq[int]]  ## Define rules of each article, keyed by its numerals.

  Cited = object  ## Define one citation of article or its rules, as line writes it.
    article: string  ## Hold numerals of article.
    rules: Option[Slice[int]]  ## Hold rules from first to last; none where article stands alone.
    text: string  ## Hold citation as written, `Article` out.


const  #  Name constitution, and words read before numerals of article.
  PATH_CONSTITUTION = "CONSTITUTION.md"  ## Name document whose articles each citation names.
  HEADING_ARTICLE = "## Article "  ## Open heading of article, before its numerals.
  WORD_ARTICLE = "Article "  ## Open citation, before its numerals, where it stands.
  WORDS_AUTHORITY = [
    "appendix", "book", "chapter", "equation", "figure", "page", "part", "section", "table",
    "volume",
  ]
    ## Name parts of other authority, whose number after them cites that authority.



#[ Articles ]#

func articles(markdown: string): Articles =
  ## Read numbered rules under each `## Article` heading of document, outside fences.
  ##   Heading of level one or two that names no article closes article above it.
  var article = ""
  for line in markdown.fencedOut.splitLines:
    if line.startsWith(HEADING_ARTICLE):
      let numerals = line[HEADING_ARTICLE.len .. ^1].split(':')[0].strip
      article = numerals
      result[article] = @[]
      continue
    if line.startsWith("# ") or line.startsWith("## "):
      article = ""
      continue
    if article.len == 0: continue

    # Take number of item at line start, as `12. `.
    var k = 0
    while k < line.len and line[k] in Digits: inc k
    if k > 0 and line.continuesWith(". ", k): result[article].add parseInt(line[0..<k])



#[ Citations ]#

func isCitingAny(text: string): bool =
  ## Decide whether text may hold citation: numeral before stop and digit, or word `Article`.
  if WORD_ARTICLE in text: return true
  for k in 0 ..< text.len - 2:
    if text[k] in NUMERALS_ROMAN and text[k+1] == '.' and text[k+2] in Digits: return true
  false


func wordBefore(line: string, at: int): string =
  ## Read word before offset, past spaces, in lower case; empty where none stands there.
  var last = at - 1
  while last >= 0 and line[last] == ' ': dec last
  var first = last
  while first >= 0 and line[first] in Letters: dec first
  line[first+1..last].toLowerAscii


func citations(line: string): seq[Cited] =
  ## Read each citation of rule, range or article in line, as `XII.16`, `IX.5-6` or `Article XII`.
  ##   Numerals joined to word or stop before them, as in `MIX.2` or `1.X.2`, open none.
  var i = 0
  while i < line.len:
    if line[i] notin NUMERALS_ROMAN or (i > 0 and line[i-1] in IdentChars + {'.'}):
      inc i
      continue
    var k = i
    while k < line.len and line[k] in NUMERALS_ROMAN: inc k
    let
      numerals = line[i..<k]
      is_article = line[0..<i].endsWith(WORD_ARTICLE)

    # Read rule after stop, as `XII.16`, and last rule of range after hyphen, as `IX.5-6`, unless
    #   word before names other authority.
    if k + 1 < line.len and line[k] == '.' and line[k+1] in Digits:
      var d = k + 1
      while d < line.len and line[d] in Digits: inc d
      var last = d
      if last + 1 < line.len and line[last] == '-' and line[last+1] in Digits:
        inc last
        while last < line.len and line[last] in Digits: inc last
      let is_joined = last < line.len and line[last] in IdentChars
      if not is_joined and line.wordBefore(i) notin WORDS_AUTHORITY:
        let
          rule_first = parseInt(line[k+1..<d])
          rule_last = if last > d: parseInt(line[d+1..<last]) else: rule_first
        result.add Cited(
          article: numerals,
          rules: some(rule_first..rule_last),
          text: line[i..<last],
        )
      i = last
      continue

    # Read article alone after its word, as `Article XII`.
    if is_article and (k == line.len or line[k] notin IdentChars):
      result.add Cited(article: numerals, rules: none(Slice[int]), text: numerals)
    i = k


func isHeld(cited: Cited, held: Articles): bool =
  ## Decide whether articles hold article cited, and each rule where citation names some.
  if cited.article notin held: return false
  if cited.rules.isNone: return true
  for rule in cited.rules.get:
    if rule notin held[cited.article]: return false
  true



#[ Check ]#

func checkCitationsRule*(tree: Tree): seq[Finding] =
  ## Report each citation of rule or article that constitution lacks, at line of citation
  ##   (duty 1).
  var held: Articles
  for e in tree:
    if e.path == PATH_CONSTITUTION: held = e.content.articles
  if held.len == 0: return

  for e in tree:
    if e.kind.isNone or not e.content.isCitingAny: continue

    # Read lines of text check reads: Markdown outside fences, else comments.
    var lines: seq[(int, string)]
    if e.kind.get == Kind.Markdown:
      let shown = e.content.fencedOut.splitLines
      for n, line in shown: lines.add (n + 1, line)
    else:
      for c in comments(e.content, e.kind.get.rule.syntax): lines.add (c.line, c.text)

    for (n, line) in lines:
      for cited in line.citations:
        if cited.isHeld(held): continue
        result.add finding(
          e.path,
          n,
          Check.RuleCited,
          "Cited rule is absent from `" & PATH_CONSTITUTION & "`; got `" & cited.text & "`.",
          help = "cite rule constitution holds, or name other authority before its number",
        )
