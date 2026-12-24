## Answer each verb of `tagger` as pure function of its arguments and index read before it.
##
##   |---------------------------|-------------------------------------------------------------|
##   | Verb                      | Effect                                                      |
##   |---------------------------|-------------------------------------------------------------|
##   | tag <name> <word>...      | tag entity with each word; refuse all where one is no tag   |
##   | untag <name> <word>...    | remove each tag; entity with none left leaves index         |
##   | find <term>...            | print each entity satisfying any term, most terms first;    |
##   |                           | report each term, and each finding nothing in index         |
##   | show [<name>]             | print every entity, or one, with its tags                   |
##   | read <word>...            | explain each word: rafsi, gismu, preferred form, English    |
##   |---------------------------|-------------------------------------------------------------|
##   Exit: 0 done, 1 refused or found nothing, 2 usage error; `grep` does same.
##
##   Verbs compute; `app/tagger.nim` reads file, calls `run`, writes file where index changed,
##       and prints.
##   So suites drive every verb without file.
##   Tag page runs same verbs in browser (`app/tagging.nim`).
##     It reads entities `find` printed from `found`, and word `read` explains from `toExplanation`.
##     So page never reads text of verb back.
##   One suite drives built binary too, for wiring (Article IX.5).
##   Entity prints as name, tab, then each tag in form 4.12 prefers, space apart.
##   It is line any other tool splits at tab.
##     Cost: line says nothing of how many terms of `find` its entity satisfies.
##   Report goes to standard error: how each term read, and why each refusal.
##     `find` names each term finding nothing in index.
##     Such term empties no result (`search.nim`), so output alone cannot show it.
##     Test reads entities found alone, since they hold every entity any term satisfies.
##     Term reading as neither tag nor English says so on its own line already.
##     Term of query of several ranks only among entities satisfying same count of terms.
##     So its report says so.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ricysoho

import ./[english, index, search, tags]


type  #  Define outcome of each verb, and all reader knows of one word.
  Outcome* = object  ## Define what verb answers: exit code, output, report, and index after it.
    code*: int  ## Hold exit code: 0 done, 1 refused or found nothing, 2 usage error.
    output*: string  ## Hold text for standard output.
    report*: string  ## Hold text for standard error.
    is_changed*: bool  ## Tell whether index changed, so caller writes it.
    index*: Index  ## Hold index after verb.
    found*: seq[Entity]  ## Hold each entity `find` printed, in its order; empty for other verbs.

  Gloss* = object  ## Define English of one word of tag, as gismu list gives it.
    word*: string  ## Hold word, as gismu list spells it.
    keyword*: string  ## Hold keyword of word.
    definition*: string  ## Hold definition of word.

  Explanation* = object
    ## Define all reader knows of one word, which `read` renders and page shows.
    ##   Page reads these fields, and never text of `read` back.
    text*: string  ## Hold word as given.
    is_tag*: bool  ## Tell whether word reads as tag.
    refusal*: string  ## Hold why word is no tag, as `explain` renders it; empty for tag.
    tanru*: string  ## Hold tanru of tag, words joined by `+`; empty where no tag.
    preferred*: string  ## Hold form of tag CLL 4.12 prefers; empty where no tag.
    spelled*: string  ## Hold rafsi of word as written, joined by `-`; empty for gismu.
    glosses*: seq[Gloss]  ## Hold English of each word of tag, in order.
    meanings*: seq[Meaning]  ## Hold each meaning word leads to as English.
    english*: string  ## Hold how word reads as English, as `find` reports it; empty where none.

const  #  Fix usage, and count of meanings that each line shows.
  USAGE* = "Usage: tagger [--index:<path>] " &
      "<tag <name> <word>...|untag <name> <word>...|find <term>...|show [<name>]|read <word>...>\n"
    ## Hold text printed on usage error.
  COUNT_MEANINGS_SHOWN = 8  ## Count meanings report names per English term before it counts rest.



#[ Rendering ]#

func explain*(reading: ReadingTag): string =
  ## Render why text is no tag, ending in offending text.
  let text = reading.text
  case reading.refusal
  of RefusalTag.Empty: "Tag should hold letters; got ``."
  of RefusalTag.Letter: "Tag should hold lojban letters alone; got `" & reading.detail & "` in `" &
      text & "`."
  of RefusalTag.Cmavo: "Tag should end in gismu, as CLL 4.11 step 2 ends tanru; got cmavo `" &
      reading.detail & "` in `" & text & "`."
  of RefusalTag.Unlisted: "Gismu should be in gismu list; got `" & text & "`."
  of RefusalTag.Rafsi: "Rafsi should be assigned in gismu list; got `" & reading.detail &
      "` in `" & text & "`."
  of RefusalTag.Ambiguous: "Rafsi should name one gismu; got `" & reading.detail &
      "`, which several share, in `" & text & "`."
  of RefusalTag.Hyphen: "Hyphens should be those of CLL 4.11, i.e. `" & reading.detail &
      "`; got `" & text & "`."
  of RefusalTag.Shape: "Text should be gismu or lujvo; got `" & text & "`."


func toLine(entity: Entity): string =
  ## Render entity as name, tab, then each tag in preferred form.
  entity.name & "\t" & entity.tags.mapIt($it).join(" ") & "\n"


func describe(term: Term, is_alone = true): string =
  ## Render how term read: as tag with its gismu, as English with its meanings, or as nothing.
  ##   Term not alone in query ranks only among entities satisfying same count of terms.
  let text = "`" & term.reading.text & "`"
  if term.reading.is_tag:
    let
      tanru = term.reading.tag.toTanru
      ranking =
        if term.specific.len > 0:
          ", matched by its gismu; things whose tag holds `" & tanru & "` unchanged come first" &
              (if is_alone: "" else: " among things meeting same count of terms")
        elif not term.reading.tag.isGismuAlone:
          ", matched by its gismu; its cmavo only group or cancel, so nothing comes first"
        else: ""
    return text & " reads as tag `" & tanru & "`" & ranking & ".\n"
  if term.meanings.len == 0:
    return text & " reads as neither tag nor English of lists, so finds nothing; " &
        term.reading.explain & "\n"
  var shown: seq[string]
  for meaning in term.meanings[0..<min(term.meanings.len, COUNT_MEANINGS_SHOWN)]:
    shown.add meaning.words.mapIt($it).join("+") & " (" & meaning.textEnglish & ")"
  let rest = term.meanings.len - shown.len
  text & " reads as English: " & shown.join(", ") &
      (if rest > 0: ", and " & $rest & " more" else: "") & ".\n"



#[ Verbs ]#

func readWords(words: openArray[string]): tuple[tags: seq[Tag], report: string] =
  ## Read each word as tag; report names every refusal.
  for text in words:
    let reading = text.readTag
    if reading.is_tag: result.tags.add reading.tag
    else: result.report.add reading.explain & "\n"


func toExplanation*(text: string): Explanation =
  ## Read everything reader knows of one word: as tag, as English, or why neither.
  let reading = text.readTag
  result = Explanation(text: reading.text, is_tag: reading.is_tag)
  if not reading.is_tag:
    result.refusal = reading.explain
  else:
    result.tanru = reading.tag.toTanru
    result.preferred = $reading.tag
    result.spelled = reading.pieces.mapIt(it.rafsi & LUT_LETTER_BY_HYPHEN[it.hyphen]).join("-")
    for w in reading.tag.words:
      result.glosses.add Gloss(word: $w, keyword: w.english.keyword,
          definition: w.english.definition)
  result.meanings = text.meanings
  if result.meanings.len > 0: result.english = text.readTerm.describe


func explainWord(text: string): string =
  ## Render everything reader knows of one word, from its explanation.
  let explanation = text.toExplanation
  if not explanation.is_tag:
    result = explanation.refusal & "\n"
  else:
    let spelled = explanation.spelled
    result = "`" & explanation.text & "`: tag `" & explanation.tanru & "`, preferred form `" &
        explanation.preferred & "`" & (if spelled.len > 0: ", spelled `" & spelled & "`" else: "") &
        ".\n"
    for gloss in explanation.glosses:
      result.add "  " & gloss.word & ": " & gloss.keyword & "; " & gloss.definition & "\n"
  result.add explanation.english


func run*(arguments: openArray[string], index: Index): Outcome =
  ## Answer verb named by first argument, against index read before it.
  result = Outcome(index: index)
  if arguments.len == 0:
    return Outcome(code: 2, report: USAGE, index: index)
  let rest = arguments[1 .. ^1]
  case arguments[0]
  of "tag", "untag":
    if rest.len < 2 or not rest[0].isNameValid:
      return Outcome(code: 2, report: USAGE, index: index)
    let (tags, report) = readWords(rest[1 .. ^1])
    if report.len > 0: return Outcome(code: 1, report: report, index: index)
    if arguments[0] == "tag": result.index.addTags(rest[0], tags)
    else: result.index.removeTags(rest[0], tags)
    result.is_changed = result.index != index
    let entity = result.index.entity(rest[0])
    if entity.isSome: result.output = entity.get.toLine
  of "find":
    if rest.len == 0: return Outcome(code: 2, report: USAGE, index: index)
    let
      terms = rest.mapIt(it.readTerm)
      found = index.find(terms)
    for term in terms:
      result.report.add term.describe(is_alone = terms.len == 1)
      if term.alternatives.len > 0 and not found.anyIt(it.isSatisfying(term)):
        result.report.add "`" & term.reading.text & "` finds nothing in index.\n"
    for entity in found: result.output.add entity.toLine
    result.found = found
    result.code = (if found.len > 0: 0 else: 1)
  of "show":
    if rest.len > 1: return Outcome(code: 2, report: USAGE, index: index)
    if rest.len == 0:
      for entity in index.entities: result.output.add entity.toLine
      return
    let entity = index.entity(rest[0])
    if entity.isNone:
      return Outcome(code: 1, report: "Entity should be in index; got `" & rest[0] & "`.\n",
          index: index)
    result.output = entity.get.toLine
  of "read":
    if rest.len == 0: return Outcome(code: 2, report: USAGE, index: index)
    for text in rest: result.output.add explainWord(text)
    result.code = (if rest.allIt(it.readTag.is_tag): 0 else: 1)
  else:
    return Outcome(code: 2, report: USAGE, index: index)
