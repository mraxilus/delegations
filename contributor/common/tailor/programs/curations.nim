## Read and change file of project: topics that are kept, and each setting in plain words.
##   Project curates two things, and both stand in one text (`editor_places.nif`).
##     Topics are written by hand; setting takes tags from its descriptions (`wordings.nim`), and
##         its place in each widest topic from tags (`topics.nim`).
##     So no path of setting is written anywhere, and widest topic moves with all that it holds.
##   Topics are written in gismu, and English or lujvo is read too.
##     Lujvo is nested topic, so `(topics (taiska))` keeps `tarmi` and `skari` inside it.
##     Page writes gismu alone, since NIF holds no `'` in name, as many lujvo have.
##   Setting without description stands in no menu; word that leads nowhere is named at its line.
##   Project teaches word of its own by `(word rotsu "chunky" tarmi)`: gismu, English, broader.
##   Cost: person who changes values never sees this file, so cannot move setting.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strformat, strutils]

import ../src/tailor

import ./wordings


type Curation*[A] = object  ## Define all that project decides about places, as read.
  tree*: seq[Topic]  ## Hold each kept topic, wide one before those inside it.
  words*: seq[Known]  ## Hold table of words, those that project teaches first.
  ways*: array[A, seq[Way]]
  tags*: array[A, seq[Tagged]]
  problems*: seq[Problem]


const  #  Name nodes of file.
  ROOT_PLACES* = "places"  ## Open list that holds everything.
  TOPICS = "topics"  ## Open list of widest topics.
  WORD = "word"  ## Open node that teaches word.



#[ Words ]#

const  #  Say how node of each kind reads.
  TOPIC_UNFIT: Words = ["A topic reads as `(ciska lerfu valsi)`.",
      "lo pagbu cu simsa zoi gy. (ciska lerfu valsi) .gy."]
  WORD_UNFIT: Words = ["A word reads as `(word rotsu \"chunky\" tarmi)`, with a gismu first.",
      "lo valsi cu simsa zoi gy. (word rotsu \"chunky\" tarmi) .gy."]


func topicTwice(name: string): Words =
  ## Say that file keeps topic twice.
  [&"The topic `{name}` stands here twice.", &"zoi gy. {name} .gy. cu zvati re da"]


func wordLost*(word: string): Words =
  ## Say that word leads to no tag.
  [&"“{word}” leads nowhere. Use another word, or teach it: `(word rotsu \"{word}\" tarmi)`.",
      &"mi na jimpe zoi gy. {word} .gy. .i ko pilno lo drata valsi"]


func settingBare(name: string): Words =
  ## Say that setting has no description.
  [&"`{name}` has no description.", &"zoi gy. {name} .gy. cu claxu lo velski"]


func topicMissing(name: string): Words =
  ## Say that no kept topic holds setting.
  [&"No topic holds `{name}`, so it stands last in the menu.",
      &"zoi gy. {name} .gy. cu romoi ki'u lo nu no da vasru"]



#[ Reading ]#

func listed*[A](curation: Curation[A]): seq[A] =
  ## List each setting that some description places.
  for setting in A:
    if curation.tags[setting].len > 0: result.add setting


func tagsListed*[A](curation: Curation[A]): seq[seq[string]] =
  ## List tags of each setting that stands in menu, in order of `listed`.
  curation.listed.mapIt(curation.tags[it].toGismu)


func placed*[A](curation: Curation[A]): seq[Placed[A]] =
  ## List each setting at each of its places.
  var tags: seq[tuple[action: A, tags: seq[string]]]
  for setting in curation.listed: tags.add (setting, curation.tags[setting].toGismu)
  tags.placed(curation.tree)


func isSame*[A](a, b: Curation[A]): bool =
  ## Tell whether two files decide same topics and same tags, however they word and order them.
  a.tree == b.tree and
      A.toSeq.allIt(a.tags[it].toGismu.sorted == b.tags[it].toGismu.sorted)


func findNodes(spans: seq[Span], name: string): seq[int] =
  ## Find each node of that first word, right under list that holds everything.
  let roots = spans.findLists(ROOT_PLACES)
  if roots.len == 0: return
  for child in spans[roots[0]].children:
    if spans[child].is_list and spans[child].children.len > 0 and
        spans[spans[child].children[0]].word == name: result.add child


func readTopics(
  spans: seq[Span], at: int, above: Topic, words: seq[Known]
): seq[tuple[topic: Topic, at: int]] =
  ## Read list as topic and topics inside it, each with its node; lost word gives empty tag.
  ##   Lujvo gives topic for each of its gismu, wide one first, so nothing stands without parent.
  template addTopics(above: Topic, name: string, at: int): Topic =
    ## Add topic for each gismu that name gives, and give last one.
    var topic = above
    let tagged = name.toLowerAscii.toTagged(words)
    for gismu in (if tagged.len > 0: tagged.toGismu else: @[""]):
      topic.add gismu
      result.add (topic, at)
    topic
  let topic = addTopics(above, spans[spans[at].children[0]].word, at)
  for child in spans[at].children[1..^1]:
    if not spans[child].is_list: discard addTopics(topic, spans[child].word, child)
    elif spans[child].children.len > 0: result.add spans.readTopics(child, topic, words)


func isTeaching(spans: seq[Span], node: int): bool =
  ## Tell whether node of word names gismu, and English that leads to it.
  let given = spans.words(node)
  given.len >= 3 and given[1].word.isGismu


func readWords(spans: seq[Span]): seq[Known] =
  ## Read words that project teaches, then those of table.
  for node in spans.findNodes(WORD):
    if not spans.isTeaching(node): continue
    let
      given = spans.words(node)
      broader = given[3..^1].mapIt(it.word.toLowerAscii.toTagged(WORDS_KNOWN)).concat
    result.add Known(
      tag: given[1].word, names: given[2].word.toLowerAscii.splitWhitespace,
      broader: broader.toGismu
    )
  result.add WORDS_KNOWN


func readCuration*[A: enum](text: string): Curation[A] =
  ## Read topics, words and descriptions, and name each problem at its line.
  let
    spans = text.readSpans(result.problems)
    roots = spans.findLists(ROOT_PLACES)
  template report(at: int, said: Words) =
    ## Name problem at line of its node.
    result.problems.add Problem(line: spans[at].line, words: said)
  result.words = WORDS_KNOWN.toSeq
  if roots.len == 0:
    result.problems.add Problem(line: 1, words: ROOT_PLACES.rootMissing)
    result.problems = result.problems.inOrder
    return
  result.words = spans.readWords
  for node in spans.findNodes(WORD):
    if not spans.isTeaching(node): report(node, WORD_UNFIT)

  # Read topics first, since each setting takes its places from them.
  for node in spans.findNodes(TOPICS):
    for widest in spans[node].children[1..^1]:
      if not spans[widest].is_list or spans[widest].children.len == 0:
        report(widest, TOPIC_UNFIT)
        continue
      let read = spans.readTopics(widest, @[], result.words)
      for i, (topic, at) in read:
        let name = if spans[at].is_list: spans[spans[at].children[0]].word else: spans[at].word
        if "" in topic: report(at, name.wordLost)
        elif topic notin result.tree: result.tree.add topic
        # Lujvo names its wide topic again, which is no fault; its last gismu is what it adds.
        elif i == read.high or read[i + 1].at != at: report(at, name.topicTwice)

  # Read each setting as tags, and name word that leads nowhere.
  for child in spans[roots[0]].children[1..^1]:
    if not spans[child].is_list or spans[child].children.len == 0: continue
    let
      name = spans[spans[child].children[0]].word
      settings = A.toSeq.filterIt($it == name)
    if name in [TOPICS, WORD]: continue
    if settings.len == 0:
      report(child, name.actionUnknown)
      continue
    let setting = settings[0]
    for description in spans[child].children[1..^1]:
      let way = spans[description].word.readWay(result.words)
      result.ways[setting].add way
      for word in way.unread: report(description, word.wordLost)
    result.tags[setting] = result.ways[setting].toTags(result.words)
    if result.tags[setting].len == 0: report(child, name.settingBare)
    elif result.tags[setting].toGismu.places(result.tree).len == 0: report(child, name.topicMissing)
  result.problems = result.problems.inOrder



#[ Changes ]#

func without*(text: string, topic: Topic): string =
  ## Leave topic out, with each one inside it.
  var problems: seq[Problem]
  let spans = text.readSpans(problems)
  for node in spans.findNodes(TOPICS):
    for widest in spans[node].children[1..^1]:
      if not spans[widest].is_list or spans[widest].children.len == 0: continue
      for (held, at) in spans.readTopics(widest, @[], spans.readWords):
        if held != topic: continue
        var first = spans[at].first
        while first > 0 and text[first-1] in Whitespace: dec first
        return text[0 ..< first] & text[spans[at].stop .. ^1]
  text


func withTopic*(text: string, topic: Topic): string =
  ## Keep topic: add it to end of what holds it, or to end of list.
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    words = spans.readWords
    name = topic[^1]
  for node in spans.findNodes(TOPICS):
    let stop = spans[node].stop - 1
    if topic.len == 1: return text[0 ..< stop] & "\n    (" & name & ")" & text[stop .. ^1]
    for widest in spans[node].children[1..^1]:
      if not spans[widest].is_list or spans[widest].children.len == 0: continue
      for (held, at) in spans.readTopics(widest, @[], words):
        if held != topic[0..^2]: continue
        let span = spans[at]
        if span.is_list: return text[0 ..< span.stop-1] & " " & name & text[span.stop-1 .. ^1]
        return text[0 ..< span.first] & "(" & span.word & " " & name & ")" & text[span.stop .. ^1]
  text


func withTree*(text: string, tree: openArray[Topic]): string =
  ## Write topics anew, two gismu deep, and keep every byte around them.
  var
    problems: seq[Problem]
    written = "(" & TOPICS
  let spans = text.readSpans(problems)
  for widest in tree:
    if widest.len != 1: continue
    written.add "\n    (" & widest[0]
    for topic in tree:
      if topic.len == 2 and topic[0] == widest[0]: written.add " " & topic[1]
    written.add ")"
  written.add ")"
  for node in spans.findNodes(TOPICS):
    return text[0 ..< spans[node].first] & written & text[spans[node].stop .. ^1]
  text


func withDescription*(text, name, description: string): string =
  ## Add description to setting of that name, or setting itself where file lacks it.
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    roots = spans.findLists(ROOT_PLACES)
    written = description.strip.toLiteral
  if roots.len == 0: return text
  for node in spans.findNodes(name):
    let stop = spans[node].stop - 1
    return text[0 ..< stop] & " " & written & text[stop .. ^1]
  let last = spans[roots[0]].stop - 1
  text[0 ..< last] & "  (" & name & " " & written & ")\n" & text[last .. ^1]
