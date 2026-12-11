## Report Markdown paragraph written twice, in one file or across files (duty 10).
##   Two copies of one rule drift, even under hand rule that change to either belongs in both.
##     So rule is written once and pointed at (duty 10).
##   Paragraph of `WORDS_PARAGRAPH` or more, whitespace collapsed, seen again is finding.
##     Finding stands at its later place, and names its first.
##   Fenced code, table rows and headings pass.
##     Example is quoted on purpose, table is data, and heading twice is record check's own finding.
##
##   Cost: paragraph reworded by one word passes; check catches copy, never paraphrase.

{.experimental: "strictFuncs".}

import std/[strutils, tables]
import ./[findings, markdown]


const WORDS_PARAGRAPH* = 25
  ## Bound words paragraph must hold before second copy is finding; shorter one is phrase.


type Paragraph* = object  ## Define one prose paragraph and where it starts.
  text*: string  ## Hold words joined by single space.
  line*: int  ## Locate paragraph by line it opens on, 1-based.


func paragraphs*(markdown: string): seq[Paragraph] =
  ## Collect prose paragraphs of document, fenced code, tables and headings left out.
  var
    words: seq[string]
    opened = 0
  let lines = markdown.fencedOut.splitLines
  for i, line in lines:
    let
      s = line.strip
      is_prose = s.len > 0 and not s.startsWith("|") and not s.startsWith("#")
    if is_prose:
      if words.len == 0: opened = i + 1
      words.add s.splitWhitespace
    elif words.len > 0:
      result.add Paragraph(text: words.join(" "), line: opened)
      words = @[]
  if words.len > 0: result.add Paragraph(text: words.join(" "), line: opened)


func checkDuplicates*(documents: openArray[(string, string)]): seq[Finding] =
  ## Report paragraph seen before, across documents given as path and content in order.
  var first = initTable[string, string]()
  for (path, content) in documents:
    for p in content.paragraphs:
      if p.text.count(' ') + 1 < WORDS_PARAGRAPH: continue
      if p.text in first:
        result.add finding(
          path,
          p.line,
          Check.ParagraphDuplicate,
          "Paragraph appears twice (duty 10); first at `" & first[p.text] & "`; got `" &
            p.text[0 ..< min(p.text.len, 60)] & "`.",
          help = "write it once and point at it",
        )
      else:
        first[p.text] = path & ":" & $p.line
