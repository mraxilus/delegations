## Find settings by tags that describe them, by gismu or by English that leads there.
##   Search is that of tagger, unchanged: each setting is resource, and it keeps each of its tags.
##     So `lerfu` finds each setting about letters, and `translate` finds `fanva`.
##   Word that some description says counts before word that is only broader.
##     So `lerfu barda` is size of letters, though typeface is about style too.
##     Widest topic is broader word itself, so its name finds all that it holds.
##   Setting is listed once, in kept topic that holds most of words asked for.
##   Tagger reads word as lojban first, and as English only where it is no tag.
##     So English "simple", whose letters are lujvo too, would never lead to `sampu`.
##     Word whose lojban meets no setting is read as English here too (`toTerm`).
##   Cost: index is built anew for each line and each letter of search, out of about ten settings.
##     Curation can change as page runs, and state of page then stays plain values.
##   Cost: tagger matches whole words, and stems no English, so page adds match by first letters.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strutils]

import rictadni except Kind, find
import ricysoho

from rictadni/search as tagger import nil

import ../src/tailor/[lines, outlines, topics]

import ./[curations, wordings]


type Catalogue*[A] = object  ## Define each setting that menu holds, ready for search.
  curation*: Curation[A]
  listed*: seq[A]
  placed*: seq[Placed[A]]
  index: Index  ## Hold same settings as index that tagger searches.


func toTags(words: string): seq[Tag] =
  ## Read gismu apart by spaces as tags.
  for word in words.splitWhitespace:
    let reading = word.readTag
    doAssert reading.is_tag, reading.explain
    result.add reading.tag


func initCatalogue*[A: enum](curation: Curation[A]): Catalogue[A] =
  ## List each setting of menu with its tags and places.
  result.curation = curation
  result.listed = curation.listed
  result.placed = curation.placed
  for setting in result.listed:
    result.index.addTags($setting, curation.tags[setting].mapIt(it.gismu.toTags).concat)


func places*[A](catalogue: Catalogue[A], setting: A): seq[Topic] =
  ## List places of setting; first one is its home.
  catalogue.placed.filterIt(it.action == setting and it.topic.len > 0).mapIt(it.topic)


func english*[A](catalogue: Catalogue[A], gismu: string, is_first = false): string =
  ## Name gismu in English, by its place in topic.
  gismu.english(catalogue.curation.words, is_first)



#[ Words of query ]#

func toTerm[A](catalogue: Catalogue[A], word: string): Term =
  ## Read word as term of tagger, and as English too where its lojban meets no setting.
  let
    tagged = catalogue.curation.words.filterIt(it.names.anyIt(it.toLowerAscii in [word, word.bare]))
    gismu = if tagged.len > 0: tagged[0].tag else: word
  result = gismu.readTerm
  if not result.reading.is_tag: return
  let term = result
  if catalogue.index.resources.anyIt(it.isSatisfying(term)): return
  result.meanings = gismu.meanings
  result.alternatives = result.meanings.mapIt(it.words.filterIt(it.kind == Kind.Gismu))


func isMeeting(tags: seq[Tagged], term: Term): bool =
  ## Tell whether tags meet term by rule of tagger.
  let kept = tags.mapIt(it.gismu.toTags).concat.mapIt(TagKept(tag: it))
  kept.len > 0 and Resource(name: "setting", kept: kept).isSatisfying(term)


func isSaid[A](catalogue: Catalogue[A], setting: A, term: Term): bool =
  ## Tell whether description says word, or word names widest topic, which holds setting too.
  let
    tags = catalogue.curation.tags[setting]
    is_topic = term.reading.is_tag and @[$term.reading.tag] in catalogue.curation.tree
  tags.filterIt(not it.is_broader).isMeeting(term) or (is_topic and tags.isMeeting(term))


func found*[A](catalogue: Catalogue[A], words: openArray[string]): seq[A] =
  ## Find each setting that some word leads to: one that says most of words first.
  let
    terms = words.mapIt(catalogue.toTerm(it))
    names = tagger.find(catalogue.index, terms).mapIt(it.name)
  var ranked: seq[tuple[said, met: int, setting: A]]
  for setting in catalogue.listed:
    if $setting notin names: continue
    let tags = catalogue.curation.tags[setting]
    ranked.add (-terms.countIt(catalogue.isSaid(setting, it)),
      -terms.countIt(tags.isMeeting(it)), setting)
  ranked.sortedByIt((it.said, it.met)).mapIt(it.setting)


func findAll*[A](catalogue: Catalogue[A], words: openArray[string]): seq[A] =
  ## Find each setting that every word leads to; where words fit some in full, leave rest out.
  let terms = words.mapIt(catalogue.toTerm(it))
  for setting in catalogue.found(words):
    let tags = catalogue.curation.tags[setting]
    if terms.allIt(tags.isMeeting(it)): result.add setting
  let said = result.filterIt((let setting = it; terms.allIt(catalogue.isSaid(setting, it))))
  if said.len > 0: result = said


func isLoose[A](catalogue: Catalogue[A], word: string): bool =
  ## Tell whether word is English that only gloss of lujvo holds, and no keyword of gismu.
  let term = catalogue.toTerm(word)
  term.meanings.len > 0 and term.meanings.allIt(it.origin == Origin.Gloss)


func soughtTagged*[A: enum](
  catalogue: Catalogue[A], action: Option[A], words: seq[string]
): Sought[A] =
  ## Say where words lead by their tags: to one setting, or to several that fit alike.
  func isKnown(word: string): bool =
    ## Tell whether table holds word, so that it is no near miss of another one.
    catalogue.curation.words.anyIt(it.names.anyIt(it.toLowerAscii in [word, word.bare]))
  let tagged = words.filterIt(catalogue.found([it]).len > 0)
  for word in words:
    if word in tagged: continue
    if word.isKnown: result.strange.add word else: result.missed.add word
  if tagged.len == 0: return
  let found = catalogue.findAll(tagged)
  if action.isSome and action.get in found: return  # Words tell more of setting that line names.
  if found.len == 0: result.missed.add tagged
  elif found.len == 1: result.action = some(found[0])
  else: result.between = found
  result.is_unsure = tagged.anyIt(catalogue.isLoose(it))



#[ Topics of query ]#

func place*[A](catalogue: Catalogue[A], setting: A, words: openArray[string]): Topic =
  ## Give place of setting that holds most of words: home where none does, empty where it has none.
  let terms = words.mapIt(catalogue.toTerm(it))
  var most = -1
  for topic in catalogue.places(setting):
    let
      tags = topic.mapIt(Tagged(gismu: it))
      count = terms.countIt(tags.isMeeting(it))
    if count > most: (result, most) = (topic, count)


func isHolding[A](catalogue: Catalogue[A], topic: Topic): bool =
  ## Tell whether topic is kept, and holds some setting.
  topic in catalogue.curation.tree and catalogue.placed.anyIt(it.topic.isUnder(topic))


func toTopic*[A](catalogue: Catalogue[A], line: string): Option[Topic] =
  ## Read whole line as kept topic that holds some setting: by gismu, by lujvo or by English.
  ##   So `tarmi skari`, `taiska` and "style colour" open same topic.
  var topic: Topic
  for word in line.toLowerAscii.splitWhitespace:
    let tagged = word.strip(chars = {'.', ',', '!', '?'}).toTagged(catalogue.curation.words)
    if tagged.len == 0: return
    topic.add tagged.toGismu
  if catalogue.isHolding(topic): result = some(topic)


func isOpening*(names, word: string): bool =
  ## Tell whether some word of names opens with word.
  names.toLowerAscii.splitWhitespace.anyIt(it.startsWith(word.toLowerAscii))


func named*[A](catalogue: Catalogue[A], query: string): seq[Topic] =
  ## Name topic that whole query is, else each one whose own name opens with it, once by name.
  let topic = catalogue.toTopic(query)
  if topic.isSome: return @[topic.get]
  if query.len < 2: return  # One letter opens too many names.
  for topic in catalogue.curation.tree:
    let name = topic[^1]
    if result.anyIt(it[^1] == name) or not catalogue.isHolding(topic): continue
    let english = catalogue.english(name, is_first = topic.len == 1)
    if name.isOpening(query) or english.isOpening(query): result.add topic


func placeFound*[A](
  catalogue: Catalogue[A], setting: A, words: openArray[string], named: seq[Topic]
): Topic =
  ## Give place that search shows setting at: in topic that query names, else one words fit best.
  for topic in named:
    for place in catalogue.places(setting):
      if place.isUnder(topic): return place
  catalogue.place(setting, words)
