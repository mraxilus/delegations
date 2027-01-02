## Answer each subcommand of `tagger` as pure function of its arguments and index read before it.
##
##   |---------------------------|-------------------------------------------------------------|
##   | Subcommand                | Effect                                                      |
##   |---------------------------|-------------------------------------------------------------|
##   | tag <name> <word>...      | tag resource with each word; refuse all where one is no tag |
##   | tag <name> -              | tag resource with each suggestion of input, as NIF          |
##   |                           | `suggester --nif` prints, with gloss and confidence of each |
##   | untag <name> <word>...    | remove each tag; resource with none left leaves index       |
##   | find <term>...            | print each resource satisfying any term, most terms first;  |
##   |                           | report each term, and each finding nothing in index         |
##   | show [<name>]             | print every resource, or one, with its tags                 |
##   | read <word>...            | explain each word: rafsi, gismu, preferred form, English    |
##   |---------------------------|-------------------------------------------------------------|
##   Exit: 0 done, 1 refused or found nothing, 2 usage error; `grep` does same.
##
##   Subcommands compute; `app/tagger.nim` reads file, calls `run`, writes file where index changed,
##       and prints.
##   So suites drive every subcommand without file.
##   Tag page answers same subcommands in browser (`app/tagging.nim`), through `answer`.
##     It reads resources printed from `printed`, and word `read` explains from `toExplanation`.
##     So page never reads text of subcommand back, and `run` alone renders lines of resources.
##   One suite drives built binary too, for wiring (Article IX.5).
##   Resource prints as name, tab, then each tag in form 4.12 prefers, space apart.
##   It is line any other tool splits at tab.
##     Cost: line says nothing of how many terms of `find` its resource satisfies.
##     Cost: line leaves gloss and confidence of each tag out.
##   Flag `--nif` before subcommand prints resources as NIF (`nif.nim`), not lines, each tag whole.
##     Program then reads them as it reads index file, which `show` prints whole.
##     `find` prints by rank, so its text is no index file, whose names are in order.
##     Subcommand exiting 0 prints whole text, header alone where it prints no resource.
##     `read` prints no resource, so flag before it is usage error.
##   Report goes to standard error: how each term read, and why each refusal.
##     `find` names each term finding nothing in index.
##     Such term empties no result (`search.nim`), so output alone cannot show it.
##     Test reads resources found alone, since they hold every resource any term satisfies.
##     It counts what gloss of suggestion alone shows for term too.
##       Gismu that lists give for term then stand in no tag of thing, so list would puzzle reader.
##     Term reading as neither tag nor English of lists says so on one line of its own, with what
##         gloss of suggestion shows for it, or that none holds it.
##     Term of query of several ranks only among resources satisfying same count of terms.
##     So its report says so.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ricysoho

import ./[english, index, nif, search, tags]


type  #  Define each subcommand, its outcome, and all reader knows of one word.
  Subcommand {.pure.} = enum  ## Define subcommand by word that names it.
    Tag = "tag", Untag = "untag", Find = "find", Show = "show", Read = "read"

  Outcome* = object  ## Define what subcommand answers: exit code, output, report, changed index.
    code*: int  ## Hold exit code: 0 done, 1 refused or found nothing, 2 usage error.
    output*: string  ## Hold text for standard output.
    report*: string  ## Hold text for standard error.
    index*: Option[Index]
      ## Hold index as subcommand left it, where it changed, for caller to write; else `none`.
      ##   So subcommand changing nothing copies no index, and no caller can write one by mistake.
    printed*: seq[Resource]
      ## Hold each resource subcommand printed, in its order; empty where subcommand prints none.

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

const  #  Fix usage, words that change what subcommand reads or prints, and count of meanings shown.
  USAGE* = "Usage: tagger [--index:<path>] [--nif] <tag <name> <word>...|tag <name> -|" &
      "untag <name> <word>...|find <term>...|show [<name>]>, or\n" &
      "       tagger [--index:<path>] read <word>...\n"
    ## Hold text printed on usage error.
  FLAG_NIF = "--nif"  ## Hold flag before subcommand that prints resources as NIF.
  WORD_INPUT = "-"  ## Hold word that stands for suggestions of input.
  COUNT_MEANINGS_SHOWN = 8
    ## Count meanings report names per English term before it counts rest.
    ##   Of 4,725 English words of lists, 120 lead to more, and one leads to 107 (2026-12-28).



#[ Rendering ]#

func toLine(resource: Resource): string =
  ## Render resource as name, tab, then each tag in preferred form.
  resource.name & "\t" & resource.tags.mapIt($it).join(" ") & "\n"


func toThings(count: int): string =
  ## Render count of resources, as report names it.
  $count & (if count == 1: " thing" else: " things")


func describe(term: Term, is_alone = true): string =
  ## Render how term read: as tag with its gismu, or as English with its meanings.
  ##   Term not alone in query ranks only among resources satisfying same count of terms.
  let text = "`" & term.text & "`"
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
  var shown: seq[string]
  for meaning in term.meanings[0..<min(term.meanings.len, COUNT_MEANINGS_SHOWN)]:
    shown.add meaning.words.mapIt($it).join("+") & " (" & meaning.textEnglish & ")"
  let rest = term.meanings.len - shown.len
  text & " reads as English: " & shown.join(", ") &
      (if rest > 0: ", and " & $rest & " more" else: "") & ".\n"


func describeUnlisted(term: Term, count: int): string =
  ## Render how term read that is neither tag nor English of lists, with count of resources that
  ##   gloss shows for it.
  "`" & term.text & "` reads as neither tag nor English of lists, " & (
    if count > 0: "but gloss of suggestion holds " &
        (if term.base.len > 0: "form of it: " else: "it: ") & count.toThings & " found."
    else: "and stands in no gloss, so finds nothing; " & term.reading.explain
  ) & "\n"



#[ Subcommands ]#

func readWords(words: openArray[string]): tuple[kept: seq[TagKept], report: string] =
  ## Read each word as tag that person typed, i.e. tag alone; report names every refusal.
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
  ## Read suggestions of input as tags, each with its gloss and confidence; report says why input
  ##   gives none.
  let read = input.readSuggestions
  if not read.is_read: return (@[], read.problem & "\n")
  if read.suggestions.len == 0:
    return (@[], "Input should hold one suggestion at least; got none.\n")
  for suggestion in read.suggestions:
    result.kept.add TagKept(
      tag: Tag(words: @[suggestion.gismu]),
      gloss: suggestion.gloss,
      confidence: suggestion.confidence,
    )


func placeSubcommand(arguments: openArray[string]): int =
  ## Find place of subcommand: after flag `--nif` where arguments open with it, else first.
  ##   Place can be past last argument, where none names subcommand.
  if arguments.len > 0 and arguments[0] == FLAG_NIF: 1 else: 0


func countGlossed(resources: openArray[Resource], term: Term): int =
  ## Count resources that gloss of some tag alone shows for term, as report says why it shows them.
  ##   Term that reads as tag counts none, and walks nothing.
  if term.tokens.len == 0: return 0
  for at in 0..<resources.len:
    if resources[at].isGlossedAlone(term): inc result


func subcommand(arguments: openArray[string]): Option[Subcommand] =
  ## Read subcommand arguments name, and whose words they hold; none where they are usage error.
  ##   So usage is told in one place, before anybody reads input or index.
  let place = arguments.placeSubcommand
  if place > arguments.high: return none(Subcommand)
  let count = arguments.high - place
  for subcommand in Subcommand:
    if arguments[place] != $subcommand: continue
    let is_fitting =
      case subcommand
      of Subcommand.Tag, Subcommand.Untag: count >= 2 and arguments[place + 1].isNameValid
      of Subcommand.Find: count >= 1
      of Subcommand.Show: count <= 1
      of Subcommand.Read: count >= 1 and place == 0  # explains words, so flag has none to print
    if is_fitting: return some(subcommand)


func isReadingInput*(arguments: openArray[string]): bool =
  ## Test arguments ask for input, i.e. `tag <name> -`, so caller reads it before `run`.
  ##   Name that `tag` refuses asks for none, so usage error waits for nothing.
  let place = arguments.placeSubcommand
  arguments.len == place + 3 and arguments[place + 2] == WORD_INPUT and
      arguments.subcommand == some(Subcommand.Tag)


func isReadingIndex*(arguments: openArray[string]): bool =
  ## Test subcommand answers from index, so caller reads it before `run`, and else gives empty one.
  ##   `read` asks word lists alone, and usage error asks nothing.
  ##     So neither waits for index, and broken one stops neither.
  ##   `case` names each subcommand, so compiler refuses new one until it says whether it asks.
  ##     Subcommand that forgot to ask would answer from empty index, and could write it over file.
  let subcommand = arguments.subcommand
  if subcommand.isNone: return false
  case subcommand.get
  of Subcommand.Tag, Subcommand.Untag, Subcommand.Find, Subcommand.Show: true
  of Subcommand.Read: false


func isChangingIndex*(arguments: openArray[string]): bool =
  ## Test subcommand can change index, so caller lets no other run change it from read to save.
  ##   Usage error changes nothing, as `isReadingIndex` has it.
  let subcommand = arguments.subcommand
  if subcommand.isNone: return false
  case subcommand.get
  of Subcommand.Tag, Subcommand.Untag: true
  of Subcommand.Find, Subcommand.Read, Subcommand.Show: false


func answer*(arguments: openArray[string]; index: Index; input = none(string)): Outcome =
  ## Answer subcommand that arguments name, its resources in `printed` alone, with no line for them.
  ##   `read` alone gives text in `output`, since it explains words and prints no resource.
  ##   `input` holds text of standard input, which `tag <name> -` alone reads (`isReadingInput`).
  ##     Caller that has none, as page has none for word typed, gives none: `-` is then no tag.
  ##   `index` answers subcommand that asks for it (`isReadingIndex`), and each other ignores it.
  let subcommand = arguments.subcommand
  if subcommand.isNone: return Outcome(code: 2, report: USAGE)
  let rest = arguments[arguments.placeSubcommand + 1 .. ^1]
  case subcommand.get
  of Subcommand.Tag, Subcommand.Untag:
    let (kept, report) =
      if input.isSome and arguments.isReadingInput: input.get.readInput
      else: rest[1 .. ^1].readWords
    if report.len > 0: return Outcome(code: 1, report: report)

    # Change copy of index where outcome holds it.
    #   JavaScript copies whole index at each binding, and twice at `some(index)` (read there).
    result.index = some(Index())
    result.index.get = index
    if subcommand.get == Subcommand.Tag: result.index.get.addTagsKept(rest[0], kept)
    else: result.index.get.removeTags(rest[0], kept.mapIt(it.tag))

    # Print resource as it now is, and drop index that holds as many of its tags as before.
    #   `tag` only adds and `untag` only removes, and neither reaches other resource.
    let resource = result.index.get.resource(rest[0])
    if resource.isSome: result.printed = @[resource.get]
    if result.index.get.countTags(rest[0]) == index.countTags(rest[0]): result.index = none(Index)
  of Subcommand.Find:
    var terms = rest.mapIt(it.readTerm)
    result.printed = index.findForms(terms)
    for term in terms:
      if term.base.len > 0:
        result.report.add "`" & term.reading.text &
            "` finds nothing as typed, so search takes each form of `" & term.base &
            "`, as English.\n"
      let count = result.printed.countGlossed(term)
      if term.alternatives.len == 0:
        result.report.add term.describeUnlisted(count)
        continue
      result.report.add term.describe(is_alone = terms.len == 1)
      if count > 0:
        result.report.add "`" & term.text & "` finds " & count.toThings &
            " by gloss of suggestion alone.\n"
      elif not result.printed.anyIt(it.isSatisfying(term)):
        result.report.add "`" & term.text & "` finds nothing in index.\n"
    result.code = (if result.printed.len > 0: 0 else: 1)
  of Subcommand.Show:
    if rest.len == 0:
      result.printed = index.resources
      return
    let resource = index.resource(rest[0])
    if resource.isNone:
      return Outcome(code: 1, report: "Resource should be in index; got `" & rest[0] & "`.\n")
    result.printed = @[resource.get]
  of Subcommand.Read:
    for text in rest: result.output.add explainWord(text)
    result.code = (if rest.allIt(it.readTag.is_tag): 0 else: 1)


func run*(arguments: openArray[string]; index: Index; input = none(string)): Outcome =
  ## Answer subcommand arguments name after flag, as `answer` does, and render resources as text.
  let as_nif = arguments.placeSubcommand == 1
  result = arguments.answer(index, input)
  if as_nif and result.code == 0: result.output = result.printed.toNif
  elif not as_nif: result.output.add result.printed.map(toLine).join
