## Hold READMEs this project writes to two countable rules its pages are held to.
##   Article VI.8 binds every Markdown file (`CONTRIBUTOR.md`, Boundaries).
##     Repository's `english` check reads three records at project's root, and nothing nested below.
##     So no check read READMEs under `simulation/` and `design/`: 192 findings stood in them
##         (#239).
##   Held file by file as each is written again, so `WRITTEN` grows and never shrinks.
##   Words outside approved dictionary are not counted here, as they are not on pages.
##     They are read (`plain.nim`).
##   Rules of drawing stand in design README alone, in words of project.
##     Architect is paraphrased and never quoted there (`GUIDE.md`, Output contract).
##     So law refuses `>` quotation among them.
##       Cost: words of Architect without that mark are left to reader.
##     Rule names checks that hold it, and block of each check cites its rules.
##       Law holds two lists same, so neither goes stale alone.
##   Every text file of project is held to one more rule: none of them says where film is.
##     Architect asked that no link to film goes to GitHub (issue 1405, 2026-12-25).
##     Cost: only names of sites are known here, so name of dancer or of event is left to reader.

{.experimental: "strictFuncs".}

import std/[algorithm, os, sequtils, strformat, strutils, unittest]

import ../../design/plain


const  #  Name READMEs held, and where rules of drawing stand.
  WRITTEN = ["simulation/README.md", "design/README.md"]  ## List READMEs held so far.
  RULED = "design/README.md"  ## Name README saying rules, one `### Rule N` heading per rule.
  CHECKED = "design/checks.nim"  ## Name module checking them, one `# Check rule N` block per rule.
  RULES_COUNT = 41  ## Set how many rules drawing was given, replaced ones too.
  HEADING = "### Rule "  ## Open heading rule sits under.
  HEADING_NEXT = "## "  ## Open heading section after rules sits under.
  REPLACED = "Replaced by "  ## Open last paragraph of rule that later ones replace.
  STANDINGS = ["Held by ", "Nothing checks it.", "Replaced by ", "Replaced. ", "Retired by ",
      "The workbench does not check it."]
    ## List ways last paragraph of rule opens, so it says what holds rule.
  ROOT = currentSourcePath.parentDir / ".." / ".."  ## Locate project from this file.
  FOLDERS = ["app", "capture", "claims", "couple", "design", "pages", "simulation", "src",
      "tests", "tools"]
    ## List folders whose files are committed, and none that build writes.
  KINDS = [".cfg", ".html", ".json", ".md", ".nim", ".nimble", ".ts", ".txtpb"]
    ## List kinds of text file that hold words.
  SITES = ["youtube", "youtu.be", "vimeo", "tiktok", "instagram", "facebook"]
    ## List sites that hold films, as any link or word for one spells them.
  FILES_FLOOR = 100  ## Set floor of files read for them.


type Rule = tuple[rule: int, paragraphs: seq[string]]
  ## Define one rule as README says it: its number, then rule, then what holds it.

func ruled(document: string): seq[Rule] =
  ## Read each rule heading with paragraphs under it, lines of each joined by one space.
  ##   Rule ends at next heading, and heading of rule counts wherever it stands.
  var is_open, is_ruling = false
  for raw in document.splitLines:
    let line = raw.strip
    if line.startsWith(HEADING):
      result.add (line[HEADING.len .. ^1].parseInt, @[])
      (is_open, is_ruling) = (false, true)
    elif line.startsWith(HEADING_NEXT): is_ruling = false
    elif is_ruling:
      if line.len == 0: is_open = false
      elif is_open: result[^1].paragraphs[^1].add " " & line
      else:
        result[^1].paragraphs.add line
        is_open = true


func named(ruled: seq[Rule]): seq[tuple[rule: int, check: string]] =
  ## Read which check holds which rule, as README says it.
  ##   Rule that is replaced or retired names none here, whatever its paragraph tells.
  for (rule, paragraphs) in ruled:
    if paragraphs.len == 0 or not paragraphs[^1].startsWith(STANDINGS[0]): continue
    for word in paragraphs[^1].split('`'):
      if word.startsWith("check") and word.allCharsInSet(IdentChars): result.add (rule, word)
  result.sort
  result = result.deduplicate(isSorted = true)


func cited(source: string): seq[tuple[rule: int, check: string]] =
  ## Read which check cites which rule, as blocks of its source open.
  ##   Numbers run from `Check rule` to first word that is neither number nor `and`.
  var check = ""
  for raw in source.splitLines:
    if raw.startsWith("proc "): check = raw["proc ".len .. ^1].split({'*', '('})[0]
    let line = raw.strip
    for opening in ["# Check rule ", "# Check rules "]:
      if not line.startsWith(opening): continue
      for word in line[opening.len .. ^1].split({' ', ','}):
        let digits = word.strip(chars = {'.', ':'})
        if digits.len == 0 or digits == "and": continue
        if not digits.allCharsInSet(Digits): break
        result.add (digits.parseInt, check)
        if digits != word: break
  result.sort
  result = result.deduplicate(isSorted = true)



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


  test "design README says every rule of drawing once, in order, with no line marked as quoted":
    # Ask each rule for its words, then for what holds it.
    let
      document = readFile(ROOT / RULED)
      rules = document.ruled
    check document.splitLines.allIt(not it.strip.startsWith(">"))
    check rules.mapIt(it.rule) == toSeq(1..RULES_COUNT)
    for (rule, paragraphs) in rules:
      checkpoint &"rule `{rule}`: `{paragraphs}`"
      check paragraphs.len == 2
      check paragraphs.len > 0 and STANDINGS.anyIt(paragraphs[^1].startsWith(it))
      check paragraphs.len > 0 and not STANDINGS.anyIt(paragraphs[0].startsWith(it))

      # Ask rule that is held for check by name, and replaced one for later rule.
      if paragraphs[^1].startsWith(STANDINGS[0]): check rules.named.anyIt(it.rule == rule)
      if paragraphs[^1].startsWith(REPLACED):
        let words = paragraphs[^1][REPLACED.len .. ^1].split({' ', ':', '.'})
        check words[0] in ["rule", "rules"]
        check words[1].parseInt in rule+1..RULES_COUNT


  test "each rule names checks that cite it, and each check cites rules that name it":
    # Read both lists off their own files, so neither is written here.
    let
      nameds = readFile(ROOT / RULED).ruled.named
      citeds = readFile(ROOT / CHECKED).cited
    checkpoint &"named alone: `{nameds.filterIt(it notin citeds)}`"
    checkpoint &"cited alone: `{citeds.filterIt(it notin nameds)}`"
    check nameds == citeds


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
