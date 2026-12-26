## Hold READMEs this project writes to two countable rules its pages are held to.
##   Article VI.8 binds every Markdown file (`CONTRIBUTOR.md`, Boundaries).
##     Repository's `english` check reads three records at project's root, and nothing nested below.
##     So no check read READMEs under `simulation/` and `design/`: 192 findings stood in them
##         (#239).
##   Held file by file as each is written again, so `WRITTEN` grows and never shrinks.
##   Words outside approved dictionary are not counted here, as they are not on pages.
##     They are read (`plain.nim`).
##   Rules design README quotes are words of Architect, so they are quoted and not rewritten.
##     `>` quotation carries no prose, so bounds skip it.
##     Its fidelity is held instead, to ledger in `rules.nim`, which holds each rule as it arrived.
##   Every text file of project is held to one more rule: none of them says where film is.
##     Architect asked that no link to film goes to GitHub (issue 1405, 2026-12-25).
##     Cost: only names of sites are known here, so name of dancer or of event is left to reader.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strformat, strutils, unittest]

import ../../design/[plain, rules]


const  #  Name READMEs held, and where ledger of rules is quoted.
  WRITTEN = ["simulation/README.md", "design/README.md"]  ## List READMEs held so far.
  RULED = "design/README.md"  ## Name README quoting ledger, one `### Rule N` heading per rule.
  HEADING = "### Rule "  ## Open heading rule's quotation sits under.
  ROOT = currentSourcePath.parentDir / ".." / ".."  ## Locate project from this file.
  FOLDERS = ["app", "capture", "claims", "couple", "design", "pages", "simulation", "src",
      "tests", "tools"]
    ## List folders whose files are committed, and none that build writes.
  KINDS = [".cfg", ".html", ".json", ".md", ".nim", ".nimble", ".ts", ".txtpb"]
    ## List kinds of text file that hold words.
  SITES = ["youtube", "youtu.be", "vimeo", "tiktok", "instagram", "facebook"]
    ## List sites that hold films, as any link or word for one spells them.
  FILES_FLOOR = 100  ## Set floor of files read for them.


func quoted(document: string): seq[tuple[rule: int, words: string]] =
  ## Read each rule heading with quotation under it, its lines joined by one space.
  ##   Quotation is first run of `>` lines below heading.
  ##   Heading with none gives empty words, so missing quotation fails as wrong one does.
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


  test "no file of this project says where film of dance is":
    # Read each text file but this one, which lists sites itself.
    var
      paths, nameds: seq[string]
      count = 0
    for kind, path in walkDir(ROOT):
      if kind == pcFile: paths.add path
    for folder in FOLDERS:
      for path in walkDirRec(ROOT / folder): paths.add path
    for path in paths:
      if path.splitFile.ext notin KINDS: continue
      if path.extractFilename == currentSourcePath.extractFilename: continue
      inc count
      let words = readFile(path).toLowerAscii
      for site in SITES:
        if site in words: nameds.add &"`{path.relativePath(ROOT)}` names `{site}`"
    checkpoint &"`{count}` files read"
    check nameds.len == 0
    if nameds.len > 0: echo "    ", nameds.join("; ")
    check count > FILES_FLOOR
