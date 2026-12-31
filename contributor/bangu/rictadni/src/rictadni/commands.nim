## Answer each verb of `tagger` as pure function of its arguments and index read before it.
##
##   |---------------------------|-------------------------------------------------------------|
##   | Verb                      | Effect                                                      |
##   |---------------------------|-------------------------------------------------------------|
##   | tag <name> <word>...      | tag entity with each word; refuse all where one is no tag   |
##   | tag <name> -              | tag entity with each suggestion of input, as NIF            |
##   |                           | `suggester --nif` prints, and keep confidence of each       |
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
##   Tag page answers same verbs in browser (`app/tagging.nim`), through `answer`.
##     It reads entities verb printed from `printed`, and word `read` explains from `toExplanation`.
##     So page never reads text of verb back, and `run` alone renders lines of entities.
##   One suite drives built binary too, for wiring (Article IX.5).
##   Entity prints as name, tab, then each tag in form 4.12 prefers, space apart.
##   It is line any other tool splits at tab.
##     Cost: line says nothing of how many terms of `find` its entity satisfies.
##     Cost: line leaves confidence of each tag out.
##   Flag `--nif` before verb prints entities as NIF in place of lines, confidence too (`nif.nim`).
##     Program then reads them as it reads index file, which `show` prints whole.
##     `find` prints by rank, so its text is no index file, whose names are in order.
##     Verb exiting 0 prints whole text, header alone where it prints no entity.
##     `read` prints no entity, so flag before it is usage error.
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

import ./[english, index, nif, search, tags]


type  #  Define each verb, its outcome, and all reader knows of one word.
  Verb {.pure.} = enum  ## Define verb by word that names it.
    Tag = "tag", Untag = "untag", Find = "find", Show = "show", Read = "read"

  Outcome* = object  ## Define what verb answers: exit code, output, report, and index after it.
    code*: int  ## Hold exit code: 0 done, 1 refused or found nothing, 2 usage error.
    output*: string  ## Hold text for standard output.
    report*: string  ## Hold text for standard error.
    index*: Option[Index]
      ## Hold index after verb that changed it, which caller then writes; `none` after each other.
      ##   So verb that changes nothing copies no index, and no caller can write one by mistake.
    printed*: seq[Entity]
      ## Hold each entity verb printed, in its order; empty where verb prints none.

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

const  #  Fix usage, words that change what verb reads or prints, and count of meanings shown.
  USAGE* = "Usage: tagger [--index:<path>] [--nif] <tag <name> <word>...|tag <name> -|" &
      "untag <name> <word>...|find <term>...|show [<name>]>, or\n" &
      "       tagger [--index:<path>] read <word>...\n"
    ## Hold text printed on usage error.
  FLAG_NIF = "--nif"  ## Hold flag before verb that prints entities as NIF.
  WORD_INPUT = "-"  ## Hold word that stands for suggestions of input.
  COUNT_MEANINGS_SHOWN = 8
    ## Count meanings report names per English term before it counts rest.
    ##   Of 4,725 English words of lists, 120 lead to more, and one leads to 107 (2026-12-28).



#[ Rendering ]#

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

func readWords(words: openArray[string]): tuple[kept: seq[TagKept], report: string] =
  ## Read each word as tag that person typed, i.e. with no confidence; report names every refusal.
  for text in words:
    let reading = text.readTag
    if reading.is_tag: result.kept.add TagKept(tag: reading.tag)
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


func readInput(input: string): tuple[kept: seq[TagKept], report: string] =
  ## Read suggestions of input as tags, each with its confidence; report says why input gives none.
  let read = input.readSuggestions
  if not read.is_read: return (@[], read.problem & "\n")
  if read.suggestions.len == 0:
    return (@[], "Input should hold one suggestion at least; got none.\n")
  for suggestion in read.suggestions:
    result.kept.add TagKept(tag: Tag(words: @[suggestion.gismu]),
        confidence: suggestion.confidence)


func placeVerb(arguments: openArray[string]): int =
  ## Find place of verb: after flag `--nif` where arguments open with it, else first.
  ##   Place can be past last argument, where none names verb.
  if arguments.len > 0 and arguments[0] == FLAG_NIF: 1 else: 0


func verb(arguments: openArray[string]): Option[Verb] =
  ## Read verb that arguments name, and whose words they hold; none where they are usage error.
  ##   So usage is told in one place, before anybody reads input or index.
  let place = arguments.placeVerb
  if place > arguments.high: return none(Verb)
  let count = arguments.high - place
  for verb in Verb:
    if arguments[place] != $verb: continue
    let is_fitting =
      case verb
      of Verb.Tag, Verb.Untag: count >= 2 and arguments[place + 1].isNameValid
      of Verb.Find: count >= 1
      of Verb.Show: count <= 1
      of Verb.Read: count >= 1 and place == 0  # explains words, so flag has no entity to print
    if is_fitting: return some(verb)


func isReadingInput*(arguments: openArray[string]): bool =
  ## Test arguments ask for input, i.e. `tag <name> -`, so caller reads it before `run`.
  ##   Name that `tag` refuses asks for none, so usage error waits for nothing.
  let place = arguments.placeVerb
  arguments.len == place + 3 and arguments[place + 2] == WORD_INPUT and
      arguments.verb == some(Verb.Tag)


func isReadingIndex*(arguments: openArray[string]): bool =
  ## Test verb answers from index, so caller reads it before `run`, and else gives empty one.
  ##   `read` asks word lists alone, and usage error asks nothing.
  ##     So neither waits for index, and broken one stops neither.
  ##   `case` names each verb, so compiler refuses new one until it says whether it asks.
  ##     Verb that forgot to ask would answer from empty index, and could write it over file.
  let verb = arguments.verb
  if verb.isNone: return false
  case verb.get
  of Verb.Tag, Verb.Untag, Verb.Find, Verb.Show: true
  of Verb.Read: false


func isChangingIndex*(arguments: openArray[string]): bool =
  ## Test verb can change index, so caller lets no other run change it from read to save.
  ##   Usage error changes nothing, as `isReadingIndex` has it.
  let verb = arguments.verb
  if verb.isNone: return false
  case verb.get
  of Verb.Tag, Verb.Untag: true
  of Verb.Find, Verb.Read, Verb.Show: false


func answer*(arguments: openArray[string]; index: Index; input = none(string)): Outcome =
  ## Answer verb that arguments name, its entities in `printed` alone, with no line for them.
  ##   `read` alone gives text in `output`, since it explains words and prints no entity.
  ##   `input` holds text of standard input, which `tag <name> -` alone reads (`isReadingInput`).
  ##     Caller that has none, as page has none for word typed, gives none: `-` is then no tag.
  ##   `index` answers verb that asks for it (`isReadingIndex`), and each other ignores it.
  let verb = arguments.verb
  if verb.isNone: return Outcome(code: 2, report: USAGE)
  let rest = arguments[arguments.placeVerb + 1 .. ^1]
  case verb.get
  of Verb.Tag, Verb.Untag:
    let (kept, report) =
      if input.isSome and arguments.isReadingInput: input.get.readInput
      else: rest[1 .. ^1].readWords
    if report.len > 0: return Outcome(code: 1, report: report)

    # Change copy of index where outcome holds it.
    #   JavaScript copies whole index at each binding, and twice at `some(index)` (read there).
    result.index = some(Index())
    result.index.get = index
    if verb.get == Verb.Tag: result.index.get.addTagsKept(rest[0], kept)
    else: result.index.get.removeTags(rest[0], kept.mapIt(it.tag))

    # Print thing as it now is, and drop index that holds as many of its tags as before.
    #   `tag` only adds and `untag` only removes, and neither reaches other thing.
    let entity = result.index.get.entity(rest[0])
    if entity.isSome: result.printed = @[entity.get]
    if result.index.get.countTags(rest[0]) == index.countTags(rest[0]): result.index = none(Index)
  of Verb.Find:
    let terms = rest.mapIt(it.readTerm)
    result.printed = index.find(terms)
    for term in terms:
      result.report.add term.describe(is_alone = terms.len == 1)
      if term.alternatives.len > 0 and not result.printed.anyIt(it.isSatisfying(term)):
        result.report.add "`" & term.reading.text & "` finds nothing in index.\n"
    result.code = (if result.printed.len > 0: 0 else: 1)
  of Verb.Show:
    if rest.len == 0:
      result.printed = index.entities
      return
    let entity = index.entity(rest[0])
    if entity.isNone:
      return Outcome(code: 1, report: "Entity should be in index; got `" & rest[0] & "`.\n")
    result.printed = @[entity.get]
  of Verb.Read:
    for text in rest: result.output.add explainWord(text)
    result.code = (if rest.allIt(it.readTag.is_tag): 0 else: 1)


func run*(arguments: openArray[string]; index: Index; input = none(string)): Outcome =
  ## Answer verb that arguments name after flag, as `answer` does, and render its entities as text.
  let as_nif = arguments.placeVerb == 1
  result = arguments.answer(index, input)
  if as_nif and result.code == 0: result.output = result.printed.toNif
  elif not as_nif: result.output.add result.printed.map(toLine).join
