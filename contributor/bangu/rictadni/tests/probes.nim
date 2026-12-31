## Do once what person waits on `tagger` and `suggester` for, so `koch check-costs` can count it.
##   Probe of `tagger` takes each step of its run, from text of index file read to text written.
##   Probe of `suggester` takes steps of its run that its doc names, since network parts them.
##     Files, network and start of program are left out (`PROVENANCE.md`, Tests).
##   Tag page runs same subcommands, so probe of subcommand counts that part of its act too.
##     Cost: compiler to JavaScript makes other code of them, and nothing here counts that.
##   Each text here is fixed, or made from lists of project, so probe does same work in each run.

{.experimental: "strictFuncs".}

import std/[json, options, sequtils, strutils]

import ricysoho
import tallier/probes

import ../src/rictadni
import ../src/rictadni/lists/gismu


const  #  Fix sizes and words that probes read.
  COUNT_THINGS = 200  ## Count things of index; few million instructions read them.
  COUNT_TAGS_THING = 8
    ## Bound tags of thing made here, as trial of tag page does (`app/trial.nim`), so both read
    ##   things of one shape; things take 1 to 8 in turn.
  STRIDE_TAGS = 7  ## Hold step through list of gismu, which that trial gives reason of.
  THING = "thing/100"  ## Hold thing in middle of index, which subcommands of one thing name.
  GISMU = "cukta"  ## Hold tag that `tag` adds, and that no thing keeps before.
  LUJVO = "datnyvreji"  ## Hold tag of two gismu that `THING` keeps beside its own.
  WORD_LONG = "cizy".repeat(64) & "ci'a"
    ## Hold half of longest word of project record (`PROVENANCE.md`, Figures).
    ##   Its time grows faster than its length, so whole word would take tens of millions of
    ##       instructions.
  ENGLISH_BROAD = "than"  ## Hold English word that leads to most meanings of lists, i.e. 107.
  SENTENCE = "Alice was beginning to get very tired of sitting by her sister on the bank. "
    ## Hold sentence that passage and page repeat.
  COUNT_SENTENCES = 50
    ## Count sentences of passage and of page, i.e. about 4 kB; few million instructions read them.


func initTextIndex(count: int): string =
  ## Write index file of so many things, each with 1 to 8 gismu of list, as `tagger` writes it.
  ##   Lujvo comes last, on one thing, so `find` has one to rank and `untag` one to remove.
  var tags: seq[Tag]
  for entry in LIST_GISMU:
    let reading = entry.word.readTag
    if reading.is_tag and entry.word != GISMU: tags.add reading.tag
  var
    index: Index
    next = 0
  for k in 0..<count:
    var held: seq[Tag]
    for _ in 0 .. k mod COUNT_TAGS_THING:
      held.add tags[next]
      next = (next + STRIDE_TAGS) mod tags.len
    index.addTags("thing/" & align($k, 3, '0'), held)
  index.addTags(THING, [LUJVO.readTag.tag])
  index.toNif


func initSuggestions(count: int): seq[Suggestion] =
  ## Make so many suggestions, each of another gismu, as service gives them.
  for entry in LIST_GISMU:
    if result.len == count: break
    let reading = entry.word.readTag
    if reading.is_tag: result.add Suggestion(gismu: reading.tag.words[0], gloss: entry.keyword,
        confidence: some(50))


func initReply(suggestions: openArray[Suggestion]): Reply =
  ## Wrap suggestions in Message object, as Messages API of Claude documents it.
  let tags = suggestions.mapIt(
      %*{"gismu": $it.gismu, "gloss": it.gloss, "confidence": it.confidence.get})
  Reply(
    status: 200,
    content_type: "application/json",
    body: $ %*{
      "model": "claude", "stop_reason": "end_turn",
      "content": [{"type": "text", "text": $ %*{"tags": tags}}],
    }
  )


let  #  Make inputs of probes once, so no probe counts their making.
  TEXT_INDEX = initTextIndex(COUNT_THINGS)  ## Hold text of index file.
  SUGGESTIONS = initSuggestions(COUNT_TAGS_MAX)  ## Hold as many suggestions as reader takes.
  TEXT_SUGGESTIONS = SUGGESTIONS.toNif  ## Hold what `suggester --nif` prints of them.
  REPLY = initReply(SUGGESTIONS)  ## Hold reply of service that gives them.
  SETTINGS = Settings(
    service: Service.Claude,
    endpoint: LUT_ENDPOINT_BY_SERVICE[Service.Claude],
    model: LUT_MODEL_BY_SERVICE[Service.Claude],
    effort: some(EFFORT_DEFAULT),
  )
    ## Hold settings of run that names none.
  PASSAGE = SENTENCE.repeat(COUNT_SENTENCES)  ## Hold text that person gives.
  PAGE = Reply(
    status: 200,
    content_type: "text/html; charset=utf-8",
    body: "<!DOCTYPE html><title>Alice</title>" &
        ("<p>" & SENTENCE & "</p>").repeat(COUNT_SENTENCES),
  )
    ## Hold page that person names.

var ANSWERED = 0
  ## Count bytes that probes wrote, so compiler drops none; mutable since each of them adds to it.



#[ Subcommands of Tagger ]#

proc answer(arguments: openArray[string], input = none(string), is_writing = false) =
  ## Run subcommand as `tagger` does: read index file where it asks for one, answer, and write file
  ##     where it changed index.
  ##   Subcommand that exits with failure adds nothing, so its probe fails.
  ##     So does subcommand that writes where its probe says that it writes not, or other way round.
  let
    index = if arguments.isReadingIndex: TEXT_INDEX.readIndex.index else: Index()
    outcome = run(arguments, index, input)
  if outcome.code != 0 or outcome.index.isSome != is_writing: return
  ANSWERED += outcome.output.len
  if outcome.index.isSome: ANSWERED += outcome.index.get.toNif.len

proc showThing() {.apart.} = answer(["show", THING])
  ## Print one thing, whose cost is nearly all read of index file.

proc showIndex() {.apart.} = answer(["show"])
  ## Print each thing.

proc tagThing() {.apart.} = answer(["tag", THING, GISMU], is_writing = true)
  ## Tag thing with one gismu, and write index file.


proc tagSuggested() {.apart.} =
  ## Tag thing with each suggestion of `suggester`, and write index file.
  answer(["tag", THING, "-"], some(TEXT_SUGGESTIONS), is_writing = true)

proc untagThing() {.apart.} = answer(["untag", THING, LUJVO], is_writing = true)
  ## Remove one tag, and write index file.

proc findTag() {.apart.} = answer(["find", LUJVO])
  ## Find things by tag of two gismu.

proc findEnglish() {.apart.} = answer(["find", ENGLISH_BROAD])
  ## Find things by English word of most meanings.

proc readWord() {.apart.} = answer(["read", LUJVO])
  ## Explain one lujvo.

proc readLong() {.apart.} = answer(["read", WORD_LONG])
  ## Explain long lujvo, since time of its read and of its render grows faster than its length.



#[ Steps of Suggester ]#

proc answerGiven() {.apart.} =
  ## Answer text that is tag already, which `suggester` does with no request.
  let given = LUJVO.readTagGiven
  if given.isSome and given.get.is_kept:
    ANSWERED += [given.get].suggestions.toNif.len + toReportGiven(LUJVO, given.get.tag).len


proc askText() {.apart.} =
  ## Write request for text of standard input, once it holds words and is no tag.
  if PASSAGE.toPassage.text.isBlank or PASSAGE.readTagGiven.isSome: return
  ANSWERED += SETTINGS.toBody(PASSAGE.toPassage).len


proc askPage() {.apart.} =
  ## Read text of page, and write request for it.
  let paged = readPage("https://example.org/alice", PAGE)
  if paged.is_read: ANSWERED += SETTINGS.toBody(paged.passage).len


proc readAnswer() {.apart.} =
  ## Read reply of service, then write its suggestions and its report.
  let answer = SETTINGS.service.readReply(REPLY)
  if answer.verdicts.suggestions.len < SUGGESTIONS.len: return
  ANSWERED += answer.verdicts.suggestions.toNif.len +
      answer.toReport(PASSAGE.toPassage, SETTINGS.model).len


template test(probe: untyped) =
  ## Run probe once, and leave by failure where it adds nothing, since it did not do its work.
  let before = ANSWERED
  probe()
  if ANSWERED == before: quit "Each probe must do its work; `" & astToStr(probe) & "` did not."


proc main() =
  ## Run each probe once.
  test showThing
  test showIndex
  test tagThing
  test tagSuggested
  test untagThing
  test findTag
  test findEnglish
  test readWord
  test readLong
  test answerGiven
  test askText
  test askPage
  test readAnswer


main()
