## Do once what person waits on `tagger` and `suggester` for, so `koch check-costs` can count it.
##   Each probe takes same steps as run of its command, between read of its file and write of it.
##     So files, network and start of program are left out.
##   Tag page runs same verbs, so probe of verb counts that part of its act too.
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
  COUNT_TAGS_THING = 8  ## Bound tags of thing made here; things take 1 to 8 in turn.
  STRIDE_TAGS = 7  ## Hold step through list of gismu from tag to tag, so things differ.
  THING = "thing/100"  ## Hold thing in middle of index, which verbs of one thing name.
  GISMU = "cukta"  ## Hold tag that `tag` adds, and that no thing keeps before.
  LUJVO = "datnyvreji"  ## Hold tag of two gismu that `THING` keeps beside its own.
  WORD_LONG = "cizy".repeat(128) & "ci'a"
    ## Hold longest word of record, whose read takes most time (`PROVENANCE.md`, Figures).
  ENGLISH_BROAD = "than"  ## Hold English word that leads to most meanings of lists, i.e. 107.
  SENTENCE = "Alice was beginning to get very tired of sitting by her sister on the bank. "
    ## Hold sentence that passage and page repeat.
  COUNT_SENTENCES = 50  ## Count sentences of passage and of page, i.e. about 4 kB.


func initText(count: int): string =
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


let  #  TODO: Document.
  TEXT_INDEX = initText(COUNT_THINGS)  ## Hold index file, so no probe counts its making.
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



#[ Verbs of Tagger ]#

proc answer(arguments: openArray[string], input = "") =
  ## Run verb as `tagger` does: read index file, answer, write file where verb changed index.
  ##   Verb that exits with failure answers nothing, so its probe fails.
  let outcome = run(arguments, TEXT_INDEX.readIndex.index, input)
  if outcome.code != 0: return
  ANSWERED += outcome.output.len
  if outcome.is_changed: ANSWERED += outcome.index.toNif.len

proc showThing() {.apart.} = answer(["show", THING])
  ## Print one thing, whose cost is nearly all read of index file.

proc showIndex() {.apart.} = answer(["show"])
  ## Print each thing.

proc tagThing() {.apart.} = answer(["tag", THING, GISMU])
  ## Tag thing with one gismu, and write index file.

proc tagSuggested() {.apart.} = answer(["tag", THING, "-"], TEXT_SUGGESTIONS)
  ## Tag thing with each suggestion of `suggester`, and write index file.

proc untagThing() {.apart.} = answer(["untag", THING, LUJVO])
  ## Remove one tag, and write index file.

proc findTag() {.apart.} = answer(["find", LUJVO])
  ## Find things by tag of two gismu.

proc findEnglish() {.apart.} = answer(["find", ENGLISH_BROAD])
  ## Find things by English word of most meanings, which is slowest term.

proc readWord() {.apart.} = answer(["read", LUJVO])
  ## Explain one lujvo.


proc readLong() {.apart.} =
  ## Read longest word as tag, since time of that read grows faster than its length.
  let reading = WORD_LONG.readTag
  if reading.is_tag: ANSWERED += reading.tag.words.len



#[ Steps of Suggester ]#

proc askText() {.apart.} = ANSWERED += SETTINGS.toBody(PASSAGE.toPassage).len
  ## Write request for text given.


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


proc main() =
  ## Run each probe once, and leave by failure where one answers nothing, since it does no work.
  for k, probe in [
    showThing, showIndex, tagThing, tagSuggested, untagThing, findTag, findEnglish, readWord,
    readLong, askText, askPage, readAnswer,
  ]:
    let before = ANSWERED
    probe()
    if ANSWERED == before: quit "Each probe must answer; probe `" & $k & "` wrote nothing."


main()
