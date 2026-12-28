## Read plain description of setting as its tags, with broader word of each.
##
##   |---------|-------------------------------------------------------|---------------------|
##   | Code    | Meaning                                               | Who gives it        |
##   |---------|-------------------------------------------------------|---------------------|
##   | Known   | English words of one gismu, and its broader gismu     | table, once         |
##   | Way     | one description, as `colour of the words`             | project             |
##   | Tagged  | gismu that word of description leads to               | this module         |
##   |---------|-------------------------------------------------------|---------------------|
##
##   Each tag is one gismu, as Architect asked, so one thing has one name everywhere.
##     Lujvo is several gismu in order, so it is nested topic: `taiska` is `tarmi skari`.
##     Word that lists know as lujvo alone gives each gismu of it, as "reveal" gives `mipri jarco`.
##     Cost: cmavo of lujvo is dropped, so tag tells what word is about, and not its "not".
##     Text is `ciska`, write, since no gismu means text; `selci'a` of Lojban pages is lujvo.
##   Setting carries tag of each word of its descriptions, and tag of each broader word.
##     So `colour of the words` is about `valsi`, `skari`, and so about text, language and style.
##   Word outside table is read by keyword of gismu list, and then by whole gloss of lujvo list.
##     Word that neither knows is named, and never guessed.
##     Cost: keyword can mean something else, as `ckiku`, key of lock, for "key"; page shows it.
##   Tagger is `rictadni`, and parser of lojban `ricysoho`, both of this repository.
##     Page shows how tags sort settings, as Architect asked, so it takes real lists, and no copy.
##   Rejected: language model that tags each setting (`suggester` of `rictadni`): it needs service,
##       and gives other answers on other days. It can still write rows of table.
##   Gismu and broader words of table are choice of model, and no skilled reader has checked them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import rictadni except Kind
import ricysoho

import ../src/tailor/topics


type  #  Define what words of description lead to.
  Tagged* = object  ## Define what one word of description leads to.
    word*, gismu*: string
    is_listed*: bool  ## Tell whether gismu came from lists of tagger, and not from table.
    is_broader*: bool  ## Tell whether broader word alone says it, and no word of description.

  Way* = object  ## Define description as read.
    text*: string
    tags*: seq[Tagged]  ## Hold tags of words alone, from wide to narrow, no broader one.
    unread*: seq[string]  ## Hold words that lead nowhere.


func initKnown*(names, gismu: string, broader = "", is_widest = false): Known =
  ## Build row of table, its names and its broader words apart by spaces.
  Known(
    names: names.splitWhitespace, tag: gismu, broader: broader.splitWhitespace,
    is_widest: is_widest
  )


const  #  List words that descriptions use.
  WORDS_KNOWN* = [
    initKnown("text writing", "ciska", is_widest = true),
    initKnown("style appearance", "tarmi", is_widest = true),
    initKnown("language", "bangu", is_widest = true),
    initKnown("page background sheet", "papri", is_widest = true),
    initKnown("letter character font glyph", "lerfu", "ciska"),
    initKnown("word", "valsi", "ciska bangu"),
    initKnown("sentence", "jufra", "ciska"),
    initKnown("part piece", "pagbu", "ciska"),
    initKnown("shape form", "tarmi"),
    initKnown("colour color ink", "skari", "tarmi"),
    initKnown("size height big tall", "barda", "tarmi"),
    initKnown("space spacing gap room distance", "canlu", "tarmi"),
    initKnown("weight thickness bold heavy thick", "rotsu", "tarmi"),
    initKnown("width wide broad", "ganra", "tarmi"),
    initKnown("slant lean tilt italic", "salpo", "tarmi"),
    initKnown("edge border frame outline", "korbi", "tarmi"),
    initKnown("translation translate gloss", "fanva", "bangu"),
    initKnown("English", "glico", "bangu"),
    initKnown("grammar role", "gerna", "bangu"),
    initKnown("meaning sense", "smuni", "bangu"),
    initKnown("head heading top", "stedu"),
    initKnown("name title", "cmene"),
    initKnown("kind class type sort", "klesi"),
    initKnown("line underline bar", "linji"),
  ]
    ## Hold each word that settings of this page are described by, once.
    ##   New setting whose words stand here needs no row; project adds row of missing word.
  WORDS_TURNING = [
    "above", "around", "at", "behind", "below", "between", "by", "for", "from", "in", "inside",
    "of", "on", "over", "per", "to", "under",
  ]
    ## List prepositions that put wide side after narrow one, as "size of letters".
  WORDS_DROPPED = [
    "a", "all", "an", "and", "any", "are", "as", "be", "each", "every", "i", "is", "it", "its",
    "many", "much", "my", "one", "or", "should", "show", "that", "the", "this", "three", "two",
    "very", "want", "what", "whether", "which", "with", "your",
  ]
    ## List words that carry nothing.


func bare*(word: string): string =
  ## Cut plural of English word, so "letters" finds "letter".
  if word.len > 4 and word.endsWith("ies"): word[0..^4] & "y"
  elif word.len > 3 and word.endsWith("s") and not word.endsWith("ss"): word[0..^2]
  else: word


func isGismu*(word: string): bool =
  ## Tell whether word is one gismu, so that it can stand as tag.
  let reading = word.readTag
  reading.is_tag and reading.tag.gismu.len == 1


func toTagged*(word: string, words: openArray[Known]): seq[Tagged] =
  ## Lead word to gismu: by table, else by keyword or gloss of lists, else as lojban itself.
  let forms = [word, word.bare].deduplicate
  for form in forms:
    for known in words:
      if known.names.anyIt(it.toLowerAscii == form): return @[Tagged(word: word, gismu: known.tag)]
  for form in forms:
    for origin in Origin:
      for meaning in form.meanings:
        if meaning.origin != origin or meaning.textEnglish.toLowerAscii != form: continue
        for part in meaning.words:
          if part.kind == Kind.Gismu:
            result.add Tagged(word: word, gismu: $part, is_listed: true)
        return
  let reading = word.readTag
  if reading.is_tag: reading.tag.gismu.mapIt(Tagged(word: word, gismu: $it)) else: @[]


func readWay*(text: string, words: openArray[Known]): Way =
  ## Read description as tags from wide to narrow, each once.
  result.text = text.strip
  var
    sides = @[newSeq[string]()]  # Sides of prepositions, in order of phrase.
    is_how = false
  for raw in text.toLowerAscii.split(AllChars - {'a'..'z', '\''}):
    let word = if raw.endsWith("'s"): raw[0..^3] else: raw.strip(chars = {'\''})
    if word.len == 0 or word in WORDS_DROPPED: continue
    if word == "how": is_how = true
    elif word in WORDS_TURNING: sides.add newSeq[string]()
    else: sides[^1].add word

  # Put property last on its side, since `how big the letters are` says it first.
  if is_how and sides[0].len > 1: sides[0] = sides[0][1..^1] & sides[0][0]
  for i in countdown(sides.high, 0):
    for word in sides[i]:
      let tagged = word.toTagged(words)
      if tagged.len == 0: result.unread.add word
      for tag in tagged:
        if tag.gismu notin result.tags.mapIt(it.gismu): result.tags.add tag


func toTags*(ways: openArray[Way], words: openArray[Known]): seq[Tagged] =
  ## List each tag that descriptions give together, once, and then each broader one.
  for way in ways:
    for tag in way.tags:
      if tag.gismu notin result.mapIt(it.gismu): result.add tag
  for tag in result.mapIt(it):
    for known in words:
      if known.tag != tag.gismu: continue
      for gismu in known.broader:
        if gismu notin result.mapIt(it.gismu):
          result.add Tagged(word: tag.word, gismu: gismu, is_broader: true)


func toGismu*(tags: seq[Tagged]): seq[string] = tags.mapIt(it.gismu)
  ## Read tags as gismu that topic can hold.


func english*(gismu: string, words: openArray[Known], is_first = false): string =
  ## Name gismu in English, by its place, since `tarmi` is style as widest topic and shape else.
  for known in words:
    if known.tag == gismu and known.is_widest == is_first: return known.names[0]
  for known in words:
    if known.tag == gismu: return known.names[0]
  gismu.readTag.tag.gismu.mapIt(it.english.keyword).join(" ")


func toLujvo*(every_gismu: openArray[string]): string =
  ## Write gismu as one word: one as it stands, and several as lujvo, from wide to narrow.
  $every_gismu.mapIt(it.readTag.tag.toTanru).join("+").readTanru.get


func explain*(tagged: Tagged): string =
  ## Say how gismu list defines tag that no row of table gives.
  let words = tagged.gismu.readTag.tag.gismu
  words.mapIt($it & ": " & it.english.definition).join("; ")
