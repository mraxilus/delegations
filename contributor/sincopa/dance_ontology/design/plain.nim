## Read prose off page, and hold it to two countable rules of Simplified Technical English.
##   Rules come from `GUIDE.md`, as Article VI.8 asks.
##
##   Two rules of subset can be counted: sentence's words and paragraph's sentences.
##     Rest of subset, from approved word to active voice, is read rather than counted.
##     So nothing here claims to check it.
##   Prose is `p` and `li` text alone.
##     Caption, swatch label and heading are set in fragments nobody writes sentences in.
##     To hold them to sentence rule would count label as sentence without full stop.
##   Cost: markup is read by line forms, never parsed, exactly as curator's record checks are.
##     Page carries no comment or fenced block inside its prose.
##     Script and style are cut before reading.

{.experimental: "strictFuncs".}

import std/strutils


const  #  Bound sentences and paragraphs, and name elements inside line of text.
  WORDS* = 25
    ## Bound words one sentence of description may hold (`GUIDE.md`, "one instruction in one
    ##     sentence").  Instruction takes 20, which is not counted apart here: page describes.
  SENTENCES* = 6  ## Bound sentences one paragraph may hold, opened by one that says topic.
  INLINE* = ["a", "abbr", "b", "cite", "code", "em", "i", "kbd", "mark", "q", "s", "small", "span",
            "strong", "sub", "sup", "u", "var"]
    ## Name each element that sits inside line of text, whose tags stand for no space.


func cut(markup, opens, shuts: string): string =
  ## Drop every element of this kind, tag to tag.
  result = markup
  while true:
    let a = result.find(opens)
    if a < 0: return
    let b = result.find(shuts, a)
    if b < 0: return
    result = result[0..<a] & " " & result[b+shuts.len .. ^1]


func plain(markup: string): string =
  ## Read text of markup: tags out, entities said as what they stand for.
  ##   Tag of element inside line (`INLINE`) stands for nothing, and any other tag for space.
  ##     Browser lays them out so: stop after `</b>` closes word it follows.
  var
    out_text = newStringOfCap(markup.len)
    is_inside = false
    is_named = false
    name = ""
  for character in markup:
    case character
    of '<':
      is_inside = true
      is_named = false
      name = ""
    of '>':
      is_inside = false
      if name notin INLINE: out_text.add ' '
    else:
      if not is_inside: out_text.add character
      elif not is_named:
        if character in Letters + Digits: name.add character.toLowerAscii
        elif character != '/' or name.len > 0: is_named = true
  out_text.multiReplace(
    ("&mdash;", "-"),
    ("&nbsp;", " "),
    ("&middot;", "-"),
    ("&amp;", "and"),
    ("&frac12;", "half"),
    ("&#189;", "half"),
    ("&#188;", "quarter"),
    ("&frac14;", "quarter"),
    ("&frac34;", "three quarters"),
    ("&#8722;", "minus"),
    ("&#10005;", "cross"),
    ("&rsquo;", "'"),
    ("&ldquo;", "\""),
    ("&rdquo;", "\""),
    ("&hellip;", "..."),
    ("&minus;", "minus"),
    ("&larr;", "left"),
    ("&rarr;", "right"),
    ("&#10003;", "tick"),
    ("&#42;", "star"),
    ("&lt;", "less"),
    ("&gt;", "more"),
  )


func prose*(markup: string): seq[string] =
  ## Read every paragraph of prose on page, as text.
  let body = markup.cut("<script", "</script>").cut("<style", "</style>")
                   .cut("<!--", "-->")
  for kind in ["p", "li"]:
    var at = 0
    while true:
      let opens = body.find("<" & kind, at)
      if opens < 0 or opens + 1 + kind.len >= body.len: break
      # Element of another kind whose name starts same way, such as `path` or `line`.
      #   Step over its opening tag alone.
      #   Closing tag reader would find is next paragraph's.
      #   Jumping there skipped every paragraph that stands behind drawing (`test_plain.nim`).
      if body[opens+1+kind.len] notin {' ', '>'}:
        at = opens + 1
        continue
      let
        head = body.find('>', opens)
        shuts = body.find("</" & kind & ">", head)
      if head < 0 or shuts < 0: break
      at = shuts + 1
      let said = body[head+1..<shuts].plain.splitWhitespace.join(" ")
      if said.len > 0: result.add said


func isClosing(word: string): bool =
  ## Tell whether word closes sentence: stop after letter, digit, bracket or mark.
  ##   Closing quote and emphasis are stepped over first.
  ##   Make same test as repository's `english` check (`isSentenceEnd`).
  ##     So `**"Stop."**` closes sentence here as there, on page and in Markdown alike.
  ##     Ellipsis closes none.
  var i = word.high
  while i >= 0 and word[i] in {'"', '*', '_', '\''}: dec i
  if i < 1 or word[i] notin {'.', '!', '?'}: return false
  word[i-1] in Letters + Digits or word[i-1] in {')', ']', '"', '%', '*', '_'}


func sentences*(text: string): seq[string] =
  ## Split paragraph of page, or block of Markdown, into sentences where `isClosing` says.
  var words: seq[string]
  for word in text.splitWhitespace:
    words.add word
    if word.isClosing:
      result.add words.join(" ")
      words = @[]
  if words.len > 0: result.add words.join(" ")


func longSentences*(markup: string): seq[string] =
  ## Find every sentence of prose over `WORDS` words, whole, so failure names what to split.
  for paragraph in markup.prose:
    for said in paragraph.sentences:
      if said.splitWhitespace.len > WORDS: result.add said


func longParagraphs*(markup: string): seq[string] =
  ## Find every paragraph of prose over `SENTENCES` sentences, by its first sentence.
  for paragraph in markup.prose:
    let said = paragraph.sentences
    if said.len > SENTENCES: result.add said[0]



#[ Markdown ]#

func markerLength(line: string): int =
  ## Measure length of list marker line opens with; nought where it opens none.
  if line.len > 1 and line[0] in {'-', '*', '+'} and line[1] == ' ': return 2
  var i = 0
  while i < line.len and line[i] in Digits: inc i
  if i > 0 and i + 1 < line.len and line[i] in {'.', ')'} and line[i+1] == ' ': return i + 2
  0


func isHeading(line: string): bool =
  ## Decide whether line opens heading: one to six `#`, then space, tab or line end.
  ##   So number of issue that wraps to open line, as `#795.`, stays prose.
  ##   Copy of `levelHeading` in `curator/overseer/src/markdown.nim`.
  ##     For reason `markdownProse` gives.
  var level = 0
  while level < line.len and line[level] == '#': inc level
  level in 1..6 and (level == line.len or line[level] in {' ', '\t'})


func gather(fragments: openArray[string]): string =
  ## Join lines of one block as one text, each backticked span one word, since reader takes
  ##     `nim r koch check` as one name.
  var
    is_in_span = false
    text = ""
  for character in fragments.join(" "):
    if character == '`':
      if not is_in_span: text.add "name"
      is_in_span = not is_in_span
    elif not is_in_span: text.add character
  text.splitWhitespace.join(" ")


func markdownProse*(document: string): seq[string] =
  ## Read every block of prose in Markdown document, as text.
  ##   Read as repository's `english` check reads documents it governs.
  ##     Check lives in `curator/overseer/src/english.nim`.
  ##     So document passing here passes there too.
  ##     Fenced code, table row, heading, rule and `>` quotation carry no prose.
  ##     Blank line ends block, and list item opens one.
  ##     Front matter is not stepped over: no README carries it.
  ##   Rule is copied rather than imported.
  ##     Suite compiled against curator's own check would break whenever curator changed it.
  ##     Duty 3 forbids curator to do that to project.
  ##     Cost is two copies to keep agreeing, and `test_plain.nim` pins this one.
  var
    carried: seq[string]
    is_fenced = false
  for raw in document.splitLines:
    let
      line = raw.strip.multiReplace(("<!--", " "), ("-->", " ")).strip
      is_fence = raw.strip.startsWith("```")
    if is_fence: is_fenced = not is_fenced
    let
      is_prose = not is_fence and not is_fenced and line.len > 0 and
          not line.startsWith("|") and not line.isHeading and
          not line.startsWith("---") and not line.startsWith(">")
      marker = (if is_prose: line.markerLength else: 0)
    if carried.len > 0 and (not is_prose or marker > 0):
      result.add carried.gather
      carried = @[]
    if is_prose: carried.add line[marker .. ^1]
  if carried.len > 0: result.add carried.gather
