## Hold chain's names to glossary they are meant to speak.
##   `GLOSSARY.md` is agreed vocabulary.
##     Every entry carries `_Avoid_` line naming words that entry replaced.
##   Nothing in project read that line, so build could print word glossary rejects and stay green.
##     That happened: chain's two middle shapes were written `X` and `box`, both under `_Avoid_`.
##     Glossary called them `Cross` and `Diamond`.
##   Law is glossary's, not this file's: document is parsed rather than restated (Article II.1).
##     So ruling made there reaches build without second edit here.
##   Every hold walks same chain (rule 31).
##     So claim is made over both holds workbench draws, never over one example (Article IX.2).

{.experimental: "strictFuncs".}

import std/[macros, math, options, os, sequtils, strutils, tables, unittest]

import ../../design/parts
import ../../src/dance_ontology/draw/terms
from ../../src/dance_ontology/rotation import nil


const  #  Locate documents, and name terms, places and samples glossary laws read.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir
    ## Locate project, whose sources and documents these laws read.
  GLOSSARY = ROOT / "GLOSSARY.md"  ## Locate vocabulary this project agreed, beside its code.
  REPORT = ROOT / "simulation" / "verdicts.md"
    ## Locate report simulation writes, which is what reader of simulation reads.
  RUNG_AT = {50: "cross", 100: "diamond", 150: "swan"}.toTable
    ## Name glossary's word for each rung of chain, by turns in hundredths.
    ##   Hundredths because report prints turns to two places, and key must
    ##       compare exactly.
  SHAPE_AT = {0: "Neutral", 5: "Cross", 10: "Diamond", 15: "Swan"}.toTable
    ## Name glossary's word for each step of chain, by wind in tenths of turn.
    ##   Tenths because wind is float and key must compare exactly.
  CHAIN_TERMS = ["Neutral", "Cross", "Diamond", "Swan"]
    ## List entries naming step of chain, which are only ones position may speak.
    ##   Rest of glossary is held to elsewhere; word another entry rejects is
    ##       no business of position's name.
  FACING_TERM = "Facing"
    ## Hold entry naming facing.
    ##   Its capitalised rejected words are names facing once carried, which no reader may meet.
    ##   Lower-case ones, such as `front`, are common words page and report say in own sense.
  DANCER_TERMS = ["Lead", "Follow"]
    ## List entries naming dancer, whose rejected words no page may say at all.
  SAID_IN = ["design", "app", "simulation", "src"]
    ## List directories whose string literals reach reader.
    ##   Literal reaches page written into markup, element set by browser, or row of report.
    ##     That report is `simulation/verdicts.md`.
    ##   Literals of `src/` reach reader through Explorer and Reference.
    ##     They draw and name what model derives.
  DOCUMENTS = ["pages" / "app" / "index.html"]
    ## List pages this project writes by hand rather than from Nim: Explorer's shell.
  HOLDS = [HAND_TO_HAND, [some Arm.Left, some Arm.Right]]
    ## List both holds workbench walks: Explorer's own frame, and its dual (rule 31).
  PAGE_TERMS = ["Explorer", "Reference"]
    ## List entries naming page, whose rejected words no page may call it by.
  RIG_VIEWER = "rig viewer"
    ## Hold project's own name for third page, which keeps `viewer` that glossary rejects for
    ##     Explorer.
    ##   Architect ruled so on 2026-10-21; it is taken out of string before its words are read.
  SAMPLE = """
let quote = '"'
let hash = '#'
let size = 0'u
let tail = r"step\"
let shown = fmt"<g class=""turn"">"
#[ "quote
   in block comment" ]#
case shape
of "Cross": discard
let pair = {"lead": "Swan"}
"""
    ## Hold each form of Nim source that reader must take as Nim takes it.
    ##   They are quote and hash as characters, suffix of number, raw strings and block comment.
    ##   So are label of case branch and key.


func rejections(source: string): Table[string, seq[string]] =
  ## Read words each entry rejects, case kept, by term entry names.
  ##   Entry opens `**Term**:` and its rejected words sit on `_Avoid_:` line
  ##       inside same entry, comma separated.
  var term = ""
  for line in source.splitLines:
    let bare = line.strip
    if bare.startsWith("**") and bare.endsWith("**:"):
      term = bare[2..<bare.len-3]
    elif bare.startsWith("_Avoid_:"):
      for word in bare["_Avoid_:".len .. ^1].split(','):
        result.mgetOrPut(term, @[]).add word.strip


func replaced(source, term: string): seq[string] =
  ## Collect capitalised words entry `term` rejects, in lower case.
  ##   They are names that thing once carried, and not common words it also rejects.
  for word in source.rejections.getOrDefault(term):
    if word.len > 0 and word[0].isUpperAscii: result.add word.toLowerAscii


func avoided(source: string, terms: openArray[string]): Table[string, seq[string]] =
  ## Collect words each named entry rejects, in lower case, by term entry names.
  for term, words in source.rejections:
    if term in terms: result[term] = words.mapIt(it.toLowerAscii)


func literals(source: string): seq[tuple[said: string, is_key: bool]] {.compileTime.} =
  ## Read every string literal of Nim source as Nim's own parser reads it, and whether it keys
  ##     table.
  ##   Key is data, not text page shows: recorded answers hold `"stamp":` as key, and are read
  ##       back by that name.  Cost: gendered word written as key passes this check.
  var pending = @[(parseStmt(source), false)]
  while pending.len > 0:
    let (node, is_key) = pending.pop
    if node.kind in {nnkStrLit, nnkRStrLit, nnkTripleStrLit}:
      result.add (node.strVal, is_key)
    for at in countdown(node.len - 1, 0):
      pending.add (node[at], node.kind == nnkExprColonExpr and at == 0)


proc saidIn(): seq[tuple[file, said: string, is_key: bool]] {.compileTime.} =
  ## Read every string literal of every source whose literals reach reader (`SAID_IN`).
  ##   Folder that holds no Nim source fails build, so misnamed folder cannot pass on nothing.
  for directory in SAID_IN:
    var read = 0
    for path in walkDirRec(ROOT / directory):
      if path.splitFile.ext == ".nim":
        read += 1
        for (said, is_key) in staticRead(path).literals:
          result.add (path.extractFilename, said, is_key)
    doAssert read > 0, "Folder `" & directory & "` should hold Nim source that reaches reader."

const SAID = saidIn()  ## Hold every string literal that reaches reader, by file it stands in.


func readRungs(report: string): seq[tuple[turns: int, said, facing: string]] =
  ## Read chain table of report.
  ##   Read how far each rung is wound, word report gave that rung, and facing it stands at.
  ##   Rung cell reads `<word> (<turns>)`, under header that names its columns.
  ##     Facing cell follows it.
  var is_inside = false
  for line in report.splitLines:
    let bare = line.strip
    if bare.startsWith("| level | rung |"):
      is_inside = true
      continue
    if not is_inside: continue
    if not bare.startsWith("|"): break
    if bare.startsWith("|---"): continue
    let cells = bare.strip(chars = {'|', ' '}).split('|')
    if cells.len < 3: continue
    let
      cell = cells[1].strip
      opens = cell.find('(')
      shuts = cell.find(')')
    if opens < 0 or shuts < opens: continue
    var wound: float
    try:
      wound = parseFloat(cell[opens+1..<shuts])
    except ValueError:
      continue
    result.add (int(round(wound * 100.0)), cell[0..<opens].strip, cells[2].strip)


func isSaying(text, phrase: string): bool =
  ## Decide whether text speaks phrase as whole words, not inside longer one.
  var from_here = 0
  while true:
    let at = text.find(phrase, from_here)
    if at < 0: return false
    if (at == 0 or text[at-1] notin Letters) and
        (at + phrase.len >= text.len or text[at+phrase.len] notin Letters):
      return true
    from_here = at + 1



suite "Internal: Chain speaks glossary":
  let
    source = readFile(GLOSSARY)
    rejected = source.avoided(CHAIN_TERMS)


  test "glossary still names every step of chain":
    # Laws below are vacuous where entries they read are missing, so entries
    #     are demanded first.
    for term in CHAIN_TERMS:
      check term in rejected
      check rejected[term].len > 0


  test "no position is named by word glossary rejects":
    for holds in HOLDS:
      for position in chainFor(holds):
        let name = position.name.toLowerAscii
        for _, words in rejected:
          for word in words:
            check not name.isSaying(word)


  test "every position carries glossary's own word":
    # Wind rounded to tenths, and each step of chain counted, so law cannot pass on none.
    for holds in HOLDS:
      var seen: seq[int]
      for position in chainFor(holds):
        let tenths = int(round(abs(float(position.wind)) * 10))
        if tenths in SHAPE_AT:
          check position.name.toLowerAscii.isSaying(SHAPE_AT[tenths].toLowerAscii)
          if tenths notin seen: seen.add tenths
      check seen.len == SHAPE_AT.len



suite "Internal: Pages speak of the lead and the follow":
  #  Hold pages to glossary, which rejects every gendered word for dancer.
  #    Page is where reader meets word.
  #    Readout of whole-cloth panel said `her arm`, and reason turn blocked said `his reach`.
  #    Every other law passed meanwhile.
  let
    source = readFile(GLOSSARY)
    rejected = source.avoided(DANCER_TERMS)


  test "glossary still rejects a gendered word for each dancer":
    for term in DANCER_TERMS:
      check term in rejected
      check rejected[term].len > 0

  var gendered: seq[string]
  for _, words in rejected:
    for word in words: gendered.add word


  test "reader takes each literal of source as Nim reads it, and no code between them":
    # Character literal of quote put reader out of phase in eight files, read 2026-12-06:
    #   `draw/figure.nim` gave 89 literals where Nim reads 59, so code read as text and text
    #       went unread.
    const taken = literals(SAMPLE)
    check taken.mapIt(it.said) == @["step\\", "<g class=\"turn\">", "Cross", "lead", "Swan"]
    check taken.filterIt(it.is_key).mapIt(it.said) == @["lead"]


  test "no string a page shows says a gendered word":
    for (file, said, is_key) in SAID:
      if is_key: continue  # Read back by that name.
      for word in gendered:
        if said.toLowerAscii.isSaying(word):
          checkpoint file & " says `" & word & "`: " & said
          fail()


  test "no string a page shows names a facing by name glossary replaced":
    #  Keep out old names: glossary replaced Pillion and Sidecar (issue #289), and they stood on
    #      six pages.  `simulation/rigid.nim` quotes Architect's own word in comment,
    #      which no page shows.
    let names = source.replaced(FACING_TERM)
    check names.len > 0
    for (file, said, _) in SAID:
      for word in names:
        if said.toLowerAscii.isSaying(word):
          checkpoint file & " says `" & word & "`: " & said
          fail()
    for name in DOCUMENTS:
      for word in names:
        if readFile(ROOT / name).toLowerAscii.isSaying(word):
          checkpoint name & " says `" & word & "`"
          fail()


  test "no page written by hand says a gendered word":
    for name in DOCUMENTS:
      let said = readFile(ROOT / name).toLowerAscii
      for word in gendered:
        if said.isSaying(word):
          checkpoint name & " says `" & word & "`"
          fail()



suite "Internal: Pages name each page by glossary's own word":
  #  Find what rename of pages left, while every other law passed.
  #    It left `the app's frame` on card of Reference and rig viewer.
  #    It left `the viewer` in prose of Reference.
  let
    source = readFile(GLOSSARY)
    rejected = source.avoided(PAGE_TERMS)


  test "glossary still rejects a word for each page":
    for term in PAGE_TERMS:
      check term in rejected
      check rejected[term].len > 0


  test "no string a page shows calls a page by word glossary rejects for it":
    #  Skip string of one word: it is name of element or key, and no reader reads it.
    #    Such is `app` that Explorer is drawn into.
    #    Cost: shell of Explorer is not read.
    #      Its markup names element `app` and script `app.js`, and its one line of text is title.
    for (file, said, is_key) in SAID:
      if is_key or ' ' notin said: continue  # Key, or name of element.
      let words = said.toLowerAscii.replace(RIG_VIEWER, "")
      for term, rejects in rejected:
        for word in rejects:
          if words.isSaying(word):
            checkpoint file & " calls " & term & " `" & word & "`: " & said
            fail()



suite "Internal: The report speaks glossary":
  #  Chain table of `simulation/verdicts.md` names every rung.
  #    It said `X`, which entry **Cross** rejects, while `design/parts` named same rung right.
  #    So one chain had two namings, one of them wrong.
  #    Report is what reader of simulation reads.
  #      So law reads written bytes back rather than function that wrote them (Article IX.5).
  let
    source = readFile(GLOSSARY)
    rejected = source.avoided(CHAIN_TERMS)
    report = readFile(REPORT)
    rungs = readRungs(report)


  test "report still tabulates every rung of chain":
    # Laws below say nothing where table is missing or unparsed, so rows are
    #     demanded first.
    check rungs.len > 0
    for (wound, _, _) in rungs:
      check wound in RUNG_AT


  test "no rung of report is named by word glossary rejects":
    for (wound, said, _) in rungs:
      for _, words in rejected:
        for word in words:
          if said.toLowerAscii.isSaying(word):
            checkpoint "rung at " & $wound & " says `" & word & "`: " & said
            fail()


  test "every rung of report carries glossary's own word":
    for (wound, said, _) in rungs:
      check said.toLowerAscii.isSaying(RUNG_AT[wound])


  test "every rung of report stands at facing model gives its turn":
    #  Report reads facing off stance simulation winds couple to (`words.facingName`).
    #    Model reads it off turn each dancer takes on spot (`rotation.facing`).
    #    Chain rests Face-to-face and simulation turns follow, anticlockwise positive.
    #      Model counts quarters to dancer's right.
    for (wound, _, said) in rungs:
      let
        turned = [rotation.Dancer.Lead: rotation.QuarterTurns(0),
            rotation.Dancer.Follow: rotation.QuarterTurns(-(wound div 25))]
        want = rotation.facing(rotation.seenAfter(turned))
      check said == want.name


  test "no facing of report is named by name glossary replaced":
    #  Report named rest of same-name pair `pillion lead`, while every page
    #      named it otherwise.  Entry **Facing** rejects each name it replaced.
    let names = source.replaced(FACING_TERM)
    check names.len > 0
    for word in names:
      if report.toLowerAscii.isSaying(word):
        checkpoint "report says `" & word & "`"
        fail()
