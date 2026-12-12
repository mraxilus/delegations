## Hold READMEs this project writes to two countable rules its pages are held to.
##   Article VI.8 binds every Markdown file (`CONTRIBUTOR.md`, Boundaries).  Repository's
##     `english` check reads three records at project's root and nothing nested below it, so
##     READMEs under `simulation/` and `design/` were read by nothing: 192 findings stood in them,
##     issue #239.
##   Held file by file as each is written again, so `WRITTEN` grows and never shrinks.
##   Words outside approved dictionary are not counted here, as they are not on pages: they
##     are read (`plain.nim`).
##   Rules design README quotes are words of Architect, so they are quoted and not rewritten.
##     `>` quotation carries no prose, so bounds skip it; its fidelity is held instead, to
##     ledger in `rules.nim`, which holds each rule as it arrived.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]

import ../../design/[plain, rules]


const  #  Name READMEs held, and where ledger of rules is quoted.
  WRITTEN = ["simulation/README.md", "design/README.md"]  ## List READMEs held so far.
  RULED = "design/README.md"  ## Name README quoting ledger, one `### Rule N` heading per rule.
  HEADING = "### Rule "  ## Open heading rule's quotation sits under.


func quoted(document: string): seq[tuple[rule: int, words: string]] =
  ## Read each rule heading with quotation under it, its lines joined by one space.
  ##   Quotation is first run of `>` lines below heading; heading with none gives empty
  ##     words, so missing quotation fails as wrong one does.
  var is_quoting, is_closed = false
  for raw in document.splitLines:
    let line = raw.strip
    if line.startsWith(HEADING):
      result.add (line[HEADING.len .. ^1].parseInt, "")
      is_quoting = false
      is_closed = false
    elif result.len > 0 and not is_closed:
      if line.startsWith(">"):
        let words = line[1 .. ^1].strip
        result[^1].words = (if is_quoting: result[^1].words & " " & words else: words)
        is_quoting = true
      elif is_quoting:
        is_closed = true



suite "Internal: This project's own Markdown":
  test "every README held keeps each sentence and each paragraph to its bound":
    #  Report file and sentence on failure, so it says what to split.
    for document in WRITTEN:
      for said in readFile(currentSourcePath.parentDir / ".." / ".." / document).markdownProse:
        let found = said.sentences
        if found.len > SENTENCES:
          echo "    ", document, ": paragraph of ", found.len, " sentences, from: ", found[0]
        check found.len <= SENTENCES
        for sentence in found:
          if sentence.splitWhitespace.len > WORDS:
            echo "    ", document, ": sentence of ", sentence.splitWhitespace.len,
              " words: ", sentence
          check sentence.splitWhitespace.len <= WORDS


  test "design README quotes every rule of ledger once, in order, word for word":
    #  Report rule and both wordings on failure, so it says which copy moved.
    var numbers: seq[int]
    for (rule, words) in readFile(currentSourcePath.parentDir / ".." / ".." / RULED).quoted:
      numbers.add rule
      let ledger = (if rule in 1..RULES.len: RULES[rule-1] else: "")
      if words != ledger:
        echo "    rule ", rule, " quoted: ", words
        echo "    rule ", rule, " ledger: ", ledger
      check words == ledger
    check numbers == toSeq(1..RULES.len)
