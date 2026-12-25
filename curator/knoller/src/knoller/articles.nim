## Find articles in comment text, and delete them from Nim comments (Article VI.5, `koch fix`).
##   Rule is data: `ARTICLES` lists banned words.
##   Tokeniser is whitespace split with surrounding punctuation stripped.
##     So `(a` and `the.` are caught while `2.2a` and URLs pass.
##   Backtick spans are removed first, so quoted identifiers `a` and `the` pass.
##   Check reads comments of Nim source from tokens, as fixer reads them (`linesComment`).
##     Check gives one finding to line.
##   Caller reading comments of other syntax passes its lines (`curator/overseer`, `prose.nim`).
##     So every kind reports in same words.
##   Fixer deletes lowercase article, with space after it, in comment of Nim syntax.
##     Fixer deletes article only outside backticks and double quotes.
##     Fixer deletes article only where word after it can open noun phrase:
##       Word starts with letter, digit or backtick.
##       Word is not one letter.
##       Word is no function word (`and`, `to`, `is`, …).
##     So `swap a and b` and `a, b` stay, since there `a` names value.
##   No fixer:
##     Capital `A`, `An` or `The`, since `A` is often label and capital opens sentence.
##     Article with punctuation glued after it (`the.`), at line end, or before word above.
##   Commented code holds no prose (VI.10).
##     So check and fixer skip each line comment form reads as code (`linesCode` of `outlines.nim`).
##       Hand comments code with no space after marker, and tool with one.
##         Architect ruled so (#980, `D3 a` on commented code).
##     So `#func <=(a, b)` names value `a`, never article.
##   Doc Nim reads not, after `#` and two spaces, holds prose, so its articles report
##       (D1 b of #1020).
##   Line comment form reads as code yet holding prose reports, but fixer leaves it.
##     Fixer leaves such line as comment form does (`linesHeld`).
##
##   Cost: variable named `a` before noun stays article to fixer, as in `scale a vector`.
##     Fix deletes it, and reading holds that case, which VI.10 asks in backticks anyway.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils]
import ./[outlines, reports, tokens]


const  #  List words and characters that search for article reads, and its help.
  ARTICLES* = ["a", "an", "the"]  ## List words telegraphic prose omits.
  HELP_ARTICLE = "drop each article from the comment"  ## Tell what reader does about article.
  PUNCTUATION = {
    '.', ',', ';', ':', '!', '?', '(', ')', '[', ']', '{', '}', '"', '\'', '*', '<', '>',
    '/', '-', '_',
  }
    ## List characters stripped from token ends before comparison.
  OPENERS = {'(', '['}  ## Hold brackets article may follow glued, which cut keeps.
  WORDS_FUNCTION = [
    "a", "an", "and", "are", "as", "at", "be", "been", "but", "by", "for", "from", "if", "in",
    "into", "is", "it", "its", "nor", "not", "of", "on", "onto", "or", "so", "than", "that",
    "the", "then", "this", "to", "was", "were", "when", "where", "which", "while", "with",
  ]
    ## List words no noun phrase opens with, so article before one is likely name of value.


func stripSpansCode(text: string): string =
  ## Remove backtick-delimited spans, leaving space so neighbours stay separate.
  var is_code = false
  for c in text:
    if c == '`':
      is_code = not is_code
      result.add ' '
    elif not is_code:
      result.add c


func findArticles*(text: string): seq[string] =
  ## Collect article tokens present in comment text, in order of appearance.
  for word in text.stripSpansCode.splitWhitespace:
    let bare = word.strip(chars = PUNCTUATION).toLowerAscii
    if bare in ARTICLES: result.add bare


func linesComment*(source: string): seq[(int, string)] =
  ## Read text comments of Nim source hold on each line, as one-based line and text.
  ##   Markers are stripped, comments of one line joined, and whitespace runs collapsed.
  ##   Line of no text is left out.
  ##   Line comment drops its run of `#`.
  ##   Block comment drops `#[`, `##[` and each nested opener, and `]#` with run of `#` after it.
  ##     Openers and closers pair as lexer pairs them (`tokens.nim`).

  template keep(line: int, text: string) =
    ## Add text to entry of its line, joined to comment before it there.
    if result.len > 0 and result[^1][0] == line: result[^1][1].add " " & text
    else: result.add (line, text)

  # Read text of each comment line by line; block comment leaves its markers out.
  for t in source.tokens:
    if t.kind != KindToken.Comment: continue
    let is_block = source.continuesWith("#[", t.first) or source.continuesWith("##[", t.first)
    var
      k = t.first
      line = t.line
      text = ""
    if source.continuesWith("##[", k): k += 3
    elif is_block: k += 2
    else:
      while k < t.after and source[k] == '#': inc k
    while k < t.after:
      if source[k] == '\n':
        keep(line + 1, text)
        text = ""
        inc line
        inc k
      elif is_block and source.continuesWith("#[", k): k += 2
      elif is_block and source.continuesWith("]#", k):
        k += 2
        while k < t.after and source[k] == '#': inc k
      else:
        text.add source[k]
        inc k
    keep(line + 1, text)

  # Collapse whitespace runs, and leave out line of no text.
  result = result.mapIt((it[0], it[1].splitWhitespace.join(" "))).filterIt(it[1].len > 0)


func checkArticles*(path: string, lines: openArray[(int, string)]): seq[Report] =
  ## Report each comment line holding article, from one-based line and text of each (VI.5).
  ##   So caller reading comments of other syntax reports in same words.
  for (line, text) in lines:
    let found = text.findArticles
    if found.len == 0: continue
    result.add initReport(
      path,
      line,
      Rule.ArticleInComment,
      "Comment holds article; got `" & found.join(", ") & "`.",
      help = HELP_ARTICLE,
    )


func linesCode(source: string): seq[int] =
  ## Read one-based line of each comment line of source that holds commented code.
  ##   Comment form reads it so (`linesCode` of `outlines.nim`).
  for c in source.comments:
    for i, is_code in c.linesCode:
      if is_code: result.add c.lines[i].line + 1


func linesHeld(source: string): seq[int] =
  ## Read one-based line of each comment line of source whose fix stays for hand.
  ##   Comment form reads it so (`linesHeld` of `outlines.nim`).
  ##     Line reads as code yet holds prose, or continues claim of such line.
  for c in source.comments:
    for i, is_held in c.linesHeld:
      if is_held: result.add c.lines[i].line + 1


func checkArticles*(path, source: string): seq[Report] =
  ## Report each line whose comments in Nim source hold article (VI.5), commented code aside.
  let code = source.linesCode
  checkArticles(path, source.linesComment.filterIt(it[0] notin code))


func cutsArticle(source: string): seq[(int, int)] =
  ## Find byte span of each lowercase article fixer deletes, with spaces after it, in Nim comments.
  ##   Find article only outside backtick spans and double quotes, before word opening noun phrase.
  for t in source.tokens:
    if t.kind != KindToken.Comment: continue
    var
      k = t.first
      is_code = false
      is_quoted = false
    while k < t.after:
      let c = source[k]
      if c in Whitespace:
        inc k
        continue

      # Read whitespace-free word, tracking backtick and quote state across it.
      let first = k
      var is_plain = not is_code and not is_quoted
      while k < t.after and source[k] notin Whitespace:
        if source[k] == '`':
          is_code = not is_code
          is_plain = false
        elif source[k] == '"':
          is_quoted = not is_quoted
          is_plain = false
        inc k
      if not is_plain: continue
      var opening = first
      while opening < k and source[opening] in OPENERS: inc opening
      if source[opening ..< k] notin ARTICLES: continue

      # Read word after spaces of same line; it must open noun phrase.
      var next = k
      while next < t.after and source[next] in {' ', '\t'}: inc next
      if next >= t.after or source[next] in {'\n', '\r'}: continue
      var stop = next
      while stop < t.after and source[stop] notin Whitespace: inc stop
      let word = source[next ..< stop].strip(chars = PUNCTUATION)
      if source[next] notin {'a' .. 'z', 'A' .. 'Z', '0' .. '9', '`'}: continue
      if word.len <= 1 or word.toLowerAscii in WORDS_FUNCTION: continue
      result.add (opening, next)


func fixArticles*(path, source: string): Fix =
  ## Delete each article `cutsArticle` finds, last first, so earlier offsets hold.
  ##   Delete it only outside commented code and lines whose fix stays for hand (`linesHeld`).
  let
    skipped = source.linesCode & source.linesHeld
    cuts = source.cutsArticle.filterIt(source[0 ..< it[0]].count('\n') + 1 notin skipped)
  result.source = source
  var reported: seq[int]
  for (first, after) in cuts.reversed:
    result.source = result.source[0 ..< first] & result.source[after .. ^1]
  for (first, _) in cuts:
    let line = source[0 ..< first].count('\n') + 1
    if line notin reported:
      reported.add line
      result.fixed.add initReport(path, line, Rule.ArticleInComment)
