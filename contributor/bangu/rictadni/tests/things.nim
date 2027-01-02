## Make index of things that both programs of probes work on: `probes.nim`, and `probes_page.nim`.
##   Index is made from list of gismu, so it is same in each run.
##   Its things have shape of those that trial of tag page makes (`app/trial.nim`).

{.experimental: "strictFuncs".}

import std/[options, strutils]

import ../src/rictadni/[index, nif, tags]
import ../src/rictadni/lists/gismu


const  #  Fix size of index, and words that probes read and write.
  COUNT_THINGS* = 200  ## Count things of index; few million instructions read them.
  COUNT_TAGS_THING = 8
    ## Bound tags of thing made here, as that trial does, so both read things of one shape; things
    ##   take 1 to 8 in turn.
  STRIDE_TAGS = 7  ## Hold step through list of gismu, which that trial gives reason of.
  THING* = "thing/100"  ## Hold thing in middle of index, which subcommands of one thing name.
  GISMU* = "cukta"  ## Hold tag that `tag` adds, and that no thing keeps before.
  LUJVO* = "datnyvreji"  ## Hold tag of two gismu that `THING` keeps beside its own.
  ENGLISH_BROAD* = "than"  ## Hold English word that leads to most meanings of lists, i.e. 107.
  ENGLISH_FORMED* = "files"  ## Hold plural that finds nothing, and whose base form finds `THING`.


func initTextIndex*(): string =
  ## Write index file of `COUNT_THINGS` things, each with 1 to 8 gismu, as `tagger` writes it.
  ##   Each gismu has gloss and confidence, as one that came from suggestion has.
  ##   Lujvo comes last, on one thing, so `find` has one to rank and `untag` one to remove.
  var tags: seq[TagKept]
  for entry in LIST_GISMU:
    let reading = entry.word.readTag
    if reading.is_tag and entry.word != GISMU:
      tags.add TagKept(tag: reading.tag, gloss: entry.keyword, confidence: some(50))
  var
    index: Index
    next = 0
  for k in 0..<COUNT_THINGS:
    var held: seq[TagKept]
    for _ in 0 .. k mod COUNT_TAGS_THING:
      held.add tags[next]
      next = (next + STRIDE_TAGS) mod tags.len
    index.addTagsKept("thing/" & align($k, 3, '0'), held)
  index.addTags(THING, [LUJVO.readTag.tag])
  index.toNif
