## Hold search of `search.nim` to its laws.
##   Query shows what any of its terms finds, most terms first.
##   So resources satisfying every term lead as conjunction finds them.
##   More tags never lose resource.
##   Lujvo term finds what its gismu find together.
##   English finds union of meanings.
##   CLL covers no search, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   Random tags draw from twelve gismu of `POOL` alone, so resources share gismu and terms find
##       often.
##   With every gismu of list, nearly every query would find nothing (Article IX.3).
##   Half of queries name gismu of one resource index holds.
##   So tag removed from it, and tag holding every gismu query names, change what query finds often.
##   Floors hold both counts.
##   English terms are every word that keyword, hint or gloss of meaning made of `POOL` holds.
##   They are enumerated whole.
##   Each may lead to gismu outside `POOL` too, which finds nothing here.
##   Union law adds two or three resources, each tagged with gismu of one meaning of English word.
##   Meanings of that word hold two gismu sets, neither inside other.
##   So union outgrows every meaning alone often.
##   Floor holds that count.
##   Ranking law adds tag of `se` or `te` and one gismu of `POOL` to one to three names.
##   So term holding cmavo ranks some resource often.
##   To up to two names it adds that run inside tanru of three words.
##   To up to two more, tanru of three holding same cmavo and gismu apart.
##   So resource ranked by run in longer tanru alone comes often.
##   So does resource holding both words yet unranked.
##   Floors hold both counts, and count where order moved.
##   Law of glosses gives tags of random index glosses of `GLOSSES`, and asks for words of them.
##   Its oracle splits each gloss whole by `toTokens`, where search reads gloss in place.
##   Laws of tiers add same kind of tag, alone or inside tanru of three words.
##   They add it to one to three names of first pool, and its lujvo to query half time.
##   So term holding cmavo ranks at each count of terms satisfied often.
##   Floors hold counts that make each law bite.
##   Oracles share no code with what they check.
##   Conjunction reads gismu of tags itself, never through `find`.
##   Ranking compares tanru as text joined by `+`, never through `positions`.
##   Text stands for tanru units only as corpus holds no `ke` and no SE after SE.
##   Samples are drawn into pools allocated once, after one seeding per test, and served by
##     `served`.
##   Corpus holds no index of more than thirteen names: ten random, three tagged by meanings.
##   No query holds more than eight terms: four drawn, doubled where repetition is tested.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, strutils, unittest]

import ricysoho

import ../../src/rictadni/[english, index, runs, search, tags]


type  #  Define one random case of search.
  Sample = object  ## Define one random case: index, query, and changes to make.
    index: Index  ## Hold index built through `addTags`.
    terms: seq[Term]  ## Query, one to three terms, or four where `poolRanked` adds one.
    name: string  ## Name `tag` is added to.
    tag: Tag  ## Tag added: random, or holding every gismu query names as tag.
    lujvo: Tag  ## Hold random tag of two or three gismu, read back as lujvo.
    pick: int  ## Hold natural number choosing resource, and tag of it removed.

const  #  Fix seed, sample counts, floors and pool of laws of search.
  SEED = 1997  ## Hold seed of every random draw, year of CLL first edition.
  SAMPLES = 400  ## Count random cases each law is checked over.
  FLOOR_GAINED = 85
    ## Bound from below cases where tag added changes what query shows; 167 read at `SEED`.
  FLOOR_LOST = 85
    ## Bound from below cases where tag removed changes what query shows; 116 read at `SEED`.
  FLOOR_LUJVO = 380
    ## Bound from below cases whose lujvo reads back as its tag; 400 read at `SEED`.
  FLOOR_ENGLISH = 10000
    ## Bound from below terms of union law read as English; 10800 read at `SEED`.
  FLOOR_WIDER = 160
    ## Bound from below cases where union outgrows every meaning alone; 228 read at `SEED`.
  FLOOR_REORDERED = 180  ## Bound from below cases where ranking moves resource; 244 read at `SEED`.
  FLOOR_INSIDE = 180
    ## Bound from below cases ranking resource by run in longer tanru; 240 read at `SEED`.
  FLOOR_APART = 155
    ## Bound from below cases leaving cmavo apart from head unranked; 208 read at `SEED`.
  FLOOR_MIXED = 115
    ## Bound from below cases whose query shows resources of two counts of terms or more; 152 read
    ##   at `SEED`.
  FLOOR_RANKED = 80
    ## Bound from below cases where rank moves resource at some count; 106 read at `SEED`.
  FLOOR_OUTRANKED = 60
    ## Bound from below cases where ranked resource follows resource satisfying more terms; 82 read
    ##   at `SEED`.
  FLOOR_FOLLOWED = 80
    ## Bound from below cases where resources satisfying fewer terms follow conjunction; 106 read
    ##   at `SEED`.
  FLOOR_KEPT = 125
    ## Bound from below cases where query shows resource, though conjunction finds none; 167 read
    ##   at `SEED`.
  LENGTH_TANRU = 4  ## Bound length of tanru `positions` is checked over, every one of three words.
  LENGTH_RUN = 3  ## Bound length of run `positions` looks for, every one of three words.
  COUNT_HOLDING = 121 * 40  ## Count pairs checked: 1+3+9+27+81 tanru, 1+3+9+27 runs.
  POOL = [
    "cukta", "datni", "gerku", "liste", "mamta", "mlatu", "papri", "patfu", "skami", "tcidu",
    "vreji", "zdani",
  ]
    ## Hold gismu random tags draw from, chosen so English of lists ties several together.
  UNKNOWN = "qwzx"  ## Hold text reading as neither tag nor English of lists.
  GLOSSES = [
    "", "", "wind", "Old book", "book of cats", "wild-goose", "data file", "the qwzx", "datni",
    "mlatu or gerku",
  ]
    ## Hold glosses that tags of law of glosses draw, one in five of them empty.
    ##   Two name gismu of `POOL`, so term in lojban that read gloss would find more than it may.
  TEXTS_GLOSS = [
    "wind", "book", "old book", "book old", "cats", "cat", "file", "goose", "wild goose", "the",
    "of wind", "window", "wind book", UNKNOWN, "WIND",
  ]
    ## Hold terms that law of glosses asks: words of glosses, phrases, function word, and words that
    ##   no gloss holds whole.
  FLOOR_FORMED = 3_500
    ## Bound from below pairs of index and word that base form alone finds, and pairs where word
    ##   keeps its form; 4,658 and 15,687 read at `SEED`.
  FLOOR_GLOSS_FORMED = 300
    ## Bound from below pairs of index and word that finds only gloss which holds other form of it;
    ##   455 read at `SEED`.
  FLOOR_GLOSSED = 2100
    ## Bound from below pairs of index and term where gloss shows thing that no gismu of it shows;
    ##   2,772 read at `SEED`.

  #  Hold words of `POOL`, as list holds them.
  WORDS_POOL = block:
    var words: seq[Word]
    for text in POOL: words.add text.word.get
    words


proc tagRandom(count = 0): Tag =
  ## Draw tag of `count` gismu of `POOL`, repeats allowed; one to three where `count` is 0.
  for _ in 1..(if count > 0: count else: rand(1..3)): result.words.add WORDS_POOL.sample


proc indexRandom(): Index =
  ## Build index of up to ten names through `addTags`, one to three tags each change.
  for _ in 1..rand(0..10):
    var tags: seq[Tag]
    for _ in 1..rand(1..3): tags.add tagRandom()
    result.addTags($rand(0..9), tags)


func englishPool(): seq[string] =
  ## List every English word some meaning made of `POOL` alone holds, sorted, none twice.
  for meaning in MEANINGS:
    if meaning.words.allIt(it in WORDS_POOL): result.add meaning.textEnglish.toTokens
  result = result.deduplicate.sorted


func isWide(text: string): bool =
  ## Test English word leads to two gismu sets, neither inside other, so union can outgrow both.
  let alternatives = readTerm(text).alternatives
  for a in alternatives:
    for b in alternatives:
      if not a.allIt(it in b) and not b.allIt(it in a): return true
  false


proc termRandom(english: openArray[string]): Term =
  ## Draw term: gismu of `POOL`, lujvo of two or three, English word, or `UNKNOWN`.
  case rand(9)
  of 0..3: readTerm(POOL.sample)
  of 4..5: readTerm($tagRandom(rand(2..3)))
  of 6..8: readTerm(english.sample)
  else: readTerm(UNKNOWN)


proc termsRandom(english: openArray[string]): seq[Term] =
  ## Draw one to three random terms.
  for _ in 1..rand(1..3): result.add termRandom(english)


func words(resource: Resource): seq[Word] =
  ## Gather every gismu any tag of resource holds, sorted, none twice.
  resource.tags.mapIt(it.gismu).concat.deduplicate.sorted


proc termsHeld(resource: Resource): seq[Term] =
  ## Draw one or two terms, each gismu resource holds, so query finds resource.
  for _ in 1..rand(1..2): result.add readTerm($resource.words.sample)


func tagCovering(terms: openArray[Term]): Tag =
  ## Build tag of every gismu that terms read as tag name; empty where none reads as tag.
  for term in terms:
    if term.reading.is_tag: result.words.add term.alternatives[0]


func held(index: Index, pick: int): (string, Tag) =
  ## Choose resource of nonempty index by `pick`, and one tag it holds.
  let resource = index.resources[pick mod index.resources.len]
  (resource.name, resource.tags[(pick div index.resources.len) mod resource.tags.len])


proc poolSamples(english: openArray[string]): seq[Sample] =
  ## Draw `SAMPLES` random cases into pool allocated once; caller seeds first.
  ##   Query names gismu of resource `pick` chooses half time; tag added covers query half time.
  result = newSeqOfCap[Sample](SAMPLES)
  for _ in 1..SAMPLES:
    var sample = Sample(index: indexRandom(), pick: rand(int.high))
    let is_held = rand(1) == 0 and sample.index.resources.len > 0
    sample.terms = (
      if is_held: termsHeld(sample.index.resources[sample.pick mod sample.index.resources.len])
      else: termsRandom(english)
    )
    sample.name = $rand(0..9)
    sample.tag = (if rand(1) == 0: tagCovering(sample.terms) else: tagRandom())
    if sample.tag.words.len == 0: sample.tag = tagRandom()
    sample.lujvo = tagRandom(rand(2..3))
    result.add sample


proc poolUnion(wide: openArray[string]): seq[Sample] =
  ## Draw `SAMPLES` cases into pool allocated once, each random index with two or three resources
  ##     added.
  ##   Resources are tagged with gismu of one meaning of wide English word; caller seeds first.
  result = newSeqOfCap[Sample](SAMPLES)
  for _ in 1..SAMPLES:
    let term = readTerm(wide.sample)
    var index = indexRandom()
    for i in 1..rand(2..3): index.addTags("m" & $i, [Tag(words: term.meanings.sample.words)])
    result.add Sample(index: index, terms: @[term])


proc poolRanked(english: openArray[string]): seq[Sample] =
  ## Draw `SAMPLES` cases as `poolSamples` does, then tag one to three names with `se` or `te`
  ##     before gismu of `POOL`.
  ##   Tag stands alone or inside tanru of three words.
  ##   Its lujvo is added to query half time; caller seeds first.
  result = poolSamples(english)
  for sample in result.mitems:
    let converted = readTanru(["se", "te"].sample & "+" & POOL.sample).get
    for _ in 1..rand(1..3):
      let tanru =
        case rand(2)
        of 0: converted.toTanru
        of 1: POOL.sample & "+" & converted.toTanru
        else: converted.toTanru & "+" & POOL.sample
      sample.index.addTags($rand(0..9), [readTanru(tanru).get])
    if rand(1) == 0: sample.terms.insert(readTerm($converted), rand(sample.terms.len))


iterator served[T](pool: seq[T]): lent T =
  ## Serve each sample of pool in order, with no copy.
  for i in 0..<pool.len: yield pool[i]


func names(resources: openArray[Resource]): seq[string] =
  ## List names of resources, in their order.
  resources.mapIt(it.name)


func isHoldingText(tag: Tag, run: string): bool =
  ## Test tanru `run`, words joined by `+`, stands unbroken in tanru of tag, compared as text.
  ("+" & tag.toTanru & "+").contains("+" & run & "+")


func isHoldingAll(tag: Tag, words: openArray[Word]): bool =
  ## Test tag holds every word of `words`, in any order, unbroken or not.
  words.allIt(it in tag.words)


func termsGismu(words: openArray[Word]): seq[Term] =
  ## Read each gismu alone as term.
  words.mapIt readTerm($it)


func isSatisfyingAll(resource: Resource, terms: openArray[Term]): bool =
  ## Test words of tags of resource hold every gismu of some gismu set of each term.
  ##   Oracle of conjunction, sharing no code with `isSatisfying`.
  var held: seq[Word]
  for tag in resource.tags: held.add tag.words
  terms.allIt it.alternatives.anyIt(it.allIt(it in held))


func isRankedText(resource: Resource, terms: openArray[Term]): bool =
  ## Test tanru of some term read as tag holding cmavo stands unbroken in some tag of resource.
  ##   Tanru is compared as text; oracle of `isRanked` while no tag holds `ke` or SE after SE.
  for term in terms:
    if not term.reading.is_tag or term.reading.tag.isGismuAlone: continue
    let run = term.reading.tag.toTanru
    if resource.tags.anyIt(it.isHoldingText(run)): return true
  false


func isGlossed(resource: Resource, text: string): bool =
  ## Test one gloss of resource holds each token of text, as `toTokens` splits both.
  ##   Oracle of gloss, sharing no code with `isSatisfying`.
  let tokens = text.toTokens
  if tokens.len == 0: return false
  for one in resource.kept:
    let held = one.gloss.toTokens
    if tokens.allIt(it in held): return true
  false


func bare(index: Index): Index =
  ## Take gloss of each tag away.
  result = index
  for resource in result.resources.mitems:
    for one in resource.kept.mitems: one.gloss = ""


func formed(index: Index, term: Term): Term =
  ## Give term, or term of first form of its word that finds something where it finds nothing as
  ##     typed.
  ##   Oracle of forms: it splits each gloss and lists base forms of each word there.
  ##   Form that reads as lojban is left out, since no English of `POOL` leads to word of that form
  ##       alone.
  result = term
  if term.reading.is_tag or index.find([term]).len > 0: return
  let word = term.reading.text.toLowerAscii
  for form in @[word] & word.bases:
    var read = readTerm(form)
    if read.reading.is_tag: continue
    let is_glossed = index.resources.anyIt(
      it.kept.anyIt(it.gloss.toTokens.anyIt(it == form or form in it.bases))
    )
    if not is_glossed and index.find([read]).len == 0: continue
    read.base = form
    return read


func findConjunction(index: Index, terms: openArray[Term]): seq[string] =
  ## Find names of resources satisfying every term, ranked ones first, then rest.
  ##   Each tier is in order of index.
  ##   Oracle of conjunction, sharing no code with `find`; none where no term given.
  if terms.len == 0: return
  var rest: seq[string]
  for resource in index.resources:
    if not resource.isSatisfyingAll(terms): continue
    if resource.isRankedText(terms): result.add resource.name
    else: rest.add resource.name
  result.add rest


func findUnion(index: Index, terms: openArray[Term]): seq[string] =
  ## Find names some term finds alone.
  ##   Names that most terms find come first, then ranked before rest, each tier in order of index.
  ##   Union of queries of one term, ordered by ranking oracle.
  let found_each = terms.mapIt(index.find([it]).names)
  for count in countdown(terms.len, 1):
    for is_ranked in [true, false]:
      for resource in index.resources:
        if found_each.countIt(resource.name in it) == count and
            resource.isRankedText(terms) == is_ranked:
          result.add resource.name


func union(index: Index, term: Term): tuple[found: seq[string], widest: int] =
  ## Find names any meaning of term finds by its gismu, in order of index, and most one finds.
  var names_union: seq[string]
  for meaning in term.meanings:
    let found = index.findConjunction(termsGismu(meaning.words.filterIt(it.kind == Kind.Gismu)))
    names_union.add found
    result.widest = max(result.widest, found.len)
  result.found = index.resources.names.filterIt(it in names_union)



suite "Internal: Search":
  test "more tags never lose resource, fewer never gain one, and change moves its resource alone":
    randomize(SEED)
    let pool = poolSamples(englishPool())
    var (count_gained, count_lost) = (0, 0)
    for sample in served(pool):
      let found = sample.index.find(sample.terms).names
      var added = sample.index
      added.addTags(sample.name, [sample.tag])
      let found_added = added.find(sample.terms).names
      check found.allIt(it in found_added)  # monotonic in tags added
      check found_added.allIt(it in found or it == sample.name)  # resource tagged alone joins
      check found_added.filterIt(it != sample.name) ==
          found.filterIt(it != sample.name)  # resource tagged alone moves, rest keep their order
      if found_added != found: inc count_gained
      if sample.index.resources.len == 0: continue
      let (name, tag) = sample.index.held(sample.pick)
      var removed = sample.index
      removed.removeTags(name, [tag])
      let found_removed = removed.find(sample.terms).names
      check found_removed.allIt(it in found)  # monotonic in tags removed
      check found.allIt(it in found_removed or it == name)  # resource stripped alone leaves
      check found_removed.filterIt(it != name) ==
          found.filterIt(it != name)  # resource stripped alone moves, rest keep their order
      if found_removed != found: inc count_lost
    check count_gained >= FLOOR_GAINED  # tag added changes what query finds often
    check count_lost >= FLOOR_LOST  # tag removed changes what query finds often


  test "query shows what any of its terms finds, most terms first, then ranked first":
    randomize(SEED)
    let pool = poolRanked(englishPool())
    var (count_mixed, count_ranked, count_outranked) = (0, 0, 0)
    for sample in served(pool):
      let
        found = sample.index.find(sample.terms).names
        repeated = sample.terms & sample.terms[0]
      check found == sample.index.findUnion(sample.terms)  # ruling: union, most terms first
      check sample.index.find(repeated).names ==
          sample.index.findUnion(repeated)  # term query names twice counts twice
      check sample.index.find(sample.terms.reversed).names == found  # order of terms is free
      check sample.index.find(sample.terms & sample.terms).names == found  # repeat changes nothing
      let found_each = sample.terms.mapIt(sample.index.find([it]).names)
      var (counts, ranks) = (newSeq[int](), newSeq[bool]())
      for name in found:
        counts.add found_each.countIt(name in it)
        ranks.add sample.index.resource(name).get.isRankedText(sample.terms)
      if counts.deduplicate.len > 1: inc count_mixed
      if (1..<found.len).anyIt(counts[it-1] == counts[it] and found[it-1] > found[it]):
        inc count_ranked  # names of index sort, so only rank breaks their order at one count
      let at_rest = ranks.find(false)
      if at_rest >= 0 and ranks[at_rest .. ^1].anyIt(it): inc count_outranked
    check count_mixed >= FLOOR_MIXED  # query shows resources of several counts often
    check count_ranked >= FLOOR_RANKED  # rank moves resource at some count often
    check count_outranked >= FLOOR_OUTRANKED  # count of terms outweighs rank often


  test "resources satisfying every term come first, as conjunction of terms finds them":
    randomize(SEED)
    let pool = poolRanked(englishPool())
    var (count_followed, count_kept) = (0, 0)
    for sample in served(pool):
      let
        found = sample.index.find(sample.terms)
        conjunction = sample.index.findConjunction(sample.terms)
        leading = found.names[0..<min(found.len, conjunction.len)]
      check leading == conjunction  # ruling: every term first, in order conjunction gives
      check found[leading.len .. ^1].allIt(
          not it.isSatisfyingAll(sample.terms))  # rest miss some term, so first tier is exact
      if conjunction.len > 0 and found.len > conjunction.len: inc count_followed
      if conjunction.len == 0 and found.len > 0: inc count_kept
    check count_followed >= FLOOR_FOLLOWED  # resources satisfying fewer terms follow often
    check count_kept >= FLOOR_KEPT  # ruling: query keeps what some term finds, often


  test "lujvo term finds what its gismu terms find together":
    randomize(SEED)
    let pool = poolSamples(englishPool())
    var passed = 0
    for sample in served(pool):
      let term = readTerm($sample.lujvo)
      if not term.reading.is_tag or term.reading.tag != sample.lujvo: continue
      inc passed
      let expected = sample.index.findConjunction(termsGismu(sample.lujvo.words))
      check sample.index.find([term]).names == expected  # lujvo reduces to conjunction of gismu
    check passed >= FLOOR_LUJVO  # guard leaves enough lujvo reading back as their tag


  test "English term finds union of what each of its meanings finds":
    randomize(SEED)
    let
      english = englishPool()
      terms_english = english.mapIt(readTerm(it))
      pool = poolUnion(english.filterIt(it.isWide))
    var (passed, count_wider) = (0, 0)
    for sample in served(pool):
      for term in sample.terms & terms_english:  # sampled term, then every English word of `POOL`
        if term.reading.is_tag or term.meanings.len == 0: continue
        inc passed
        check sample.index.find([term]).names == sample.index.union(term).found  # disjunction
      let (found, widest) = sample.index.union(sample.terms[0])
      if found.len > widest: inc count_wider
    check passed >= FLOOR_ENGLISH  # guard leaves enough English read as English
    check count_wider >= FLOOR_WIDER  # union outgrows every meaning alone often


  test "English term finds what its gismu find, and each thing with gloss that holds its words":
    randomize(SEED)
    let
      pool = poolRanked(englishPool())
      terms = TEXTS_GLOSS.mapIt(it.readTerm)
    var count_glossed = 0
    for sample in served(pool):
      var index = sample.index
      for resource in index.resources.mitems:
        for one in resource.kept.mitems: one.gloss = GLOSSES.sample
      let index_bare = index.bare
      for k, text in TEXTS_GLOSS:
        let
          by_gismu = index_bare.find([terms[k]]).names
          expected = index.resources.filterIt(it.name in by_gismu or it.isGlossed(text)).names
        check index.find([terms[k]]).names == expected  # union, in order of index
        if expected.len > by_gismu.len: inc count_glossed
      for term in sample.terms:
        if term.reading.is_tag:
          check index.find([term]).names == index_bare.find([term]).names  # lojban reads no gloss
      let query = @[terms.sample, terms.sample] & sample.terms
      check index.find(query).names == index.findUnion(query)  # tiers hold, whatever finds thing
    check count_glossed >= FLOOR_GLOSSED  # gloss shows thing that gismu do not, often


  test "gloss holds word whole and in any case, and phrase in one gloss alone":
    var index: Index
    for (name, tanru, gloss) in [
      ("a/wind", "brife", "Wind"),
      ("b/goose", "cipni", "wild-goose"),
      ("c/window", "canko", "window"),
      ("d/apart", "cukta", "book"), ("d/apart", "slabu", "old"),
      ("e/phrase", "cukta", "old book"),
      ("f/lojban", "cukta", "brife"),
      ("g/typed", "brife", ""),
    ]:
      index.addTagsKept(name, [TagKept(tag: readTanru(tanru).get, gloss: gloss)])
    for (text, found) in [
      ("wind", @["a/wind"]),  # lists lead it to `brife kluza` and others, and never `brife` alone
      ("WIND", @["a/wind"]), ("the wind", @["a/wind"]),  # case and function words mean nothing
      ("goose", @["b/goose"]), ("wild goose", @["b/goose"]),  # hyphen parts words
      ("win", @[]), ("the", @[]),  # part of word, and function word alone
      ("old book", @["e/phrase"]),  # words of two glosses make no phrase
      ("brife", @["a/wind", "g/typed"]),  # term that reads as lojban reads no gloss
      ("breeze", @["a/wind", "g/typed"]),  # keyword of gismu finds both, gloss or none
    ]:
      checkpoint text
      check index.find([readTerm(text)]).names == found


  test "word that finds nothing is read by its first form that finds something, and no other is":
    randomize(SEED)
    let
      english = englishPool()
      pool = poolSamples(english)
    var (count_formed, count_gloss, count_kept) = (0, 0, 0)
    for sample in served(pool):
      var index = sample.index
      for resource in index.resources.mitems:
        for one in resource.kept.mitems:
          one.gloss = (if rand(1) == 0: GLOSSES.sample else: english.sample & "s")
      for word in english:
        for text in [word, word & "s"]:
          # Ask word beside other terms, and compare each with term that oracle reads in its place.
          let asked = @[readTerm(text)] & sample.terms
          var terms = asked
          let
            found = index.findForms(terms).names
            expected = asked.mapIt(index.formed(it))
          check terms.mapIt((it.base, it.alternatives)) ==
              expected.mapIt((it.base, it.alternatives))
          check terms.mapIt(it.reading.text) == asked.mapIt(it.reading.text)  # as typed
          check found == index.find(expected).names
          if terms[0].base.len == 0: inc count_kept
          elif terms[0].base == text: inc count_gloss
          else: inc count_formed
    check count_formed >= FLOOR_FORMED and count_kept >= FLOOR_FORMED
    check count_gloss >= FLOOR_GLOSS_FORMED


  test "form is read as English alone, and phrase and lojban word keep what person typed":
    var index: Index
    index.addTagsKept("a/list", [TagKept(tag: readTanru("liste").get)])
    index.addTagsKept("b/leaf", [TagKept(tag: readTanru("pezli").get, gloss: "oak leaf")])
    index.addTagsKept("c/leave", [TagKept(tag: readTanru("cliva").get)])
    index.addTagsKept("d/home", [TagKept(tag: readTanru("gunka").get, gloss: "Daily chores")])
    for (text, base, found) in [
      ("listing", "list", @["a/list"]),  # `liste` comes first, and is lojban that nobody typed
      ("oaks", "oak", @["b/leaf"]),  # gloss alone holds base form
      ("leaves", "leaf", @["b/leaf"]),  # `leaf` before `leave`, which finds other thing
      ("oak leaves", "", @[]), ("leaves oak", "", @[]),  # phrase keeps its form, at cost
      ("chores", "", @["d/home"]),  # as typed, so no form is asked
      ("chore", "chore", @["d/home"]), ("Chore", "chore", @["d/home"]),  # gloss holds its plural
      ("choring", "chore", @["d/home"]),  # both have one base form
      ("liste", "", @["a/list"]),
      (UNKNOWN & "s", "", @[]),
    ]:
      checkpoint text
      var terms = @[readTerm(text)]
      check index.findForms(terms).names == found
      check terms[0].base == base and terms[0].reading.text == text.toLowerAscii  # as typed


  test "unknown English finds nothing yet empties no query, and empty query finds nothing":
    check readTerm(UNKNOWN).alternatives.len == 0  # neither tag nor English of lists
    check readTerm("the of").alternatives.len == 0  # function words alone lead nowhere
    randomize(SEED)
    let pool = poolSamples(englishPool())
    for sample in served(pool):
      check sample.index.find([readTerm(UNKNOWN)]).len == 0  # unknown term finds nothing
      check sample.index.find(sample.terms & readTerm(UNKNOWN)).names ==
          sample.index.find(sample.terms).names  # ruling: it empties no query, and moves nothing
      check sample.index.find(newSeq[Term]()).len == 0  # empty query finds nothing


  test "gismu finds resource tagged with lujvo holding it":
    let datnyvei = readTag("datnyvei").tag
    var index: Index
    index.addTags("notes", [datnyvei])
    index.addTags("photo", [readTag("pixra").tag])
    check index.find([readTerm("vreji")]).names == @["notes"]  # head of tanru finds it
    check index.find([readTerm("datni")]).names == @["notes"]  # modifier of tanru finds it
    check index.find([readTerm("datnyvreji")]).names == @["notes"]  # other spelling, one tag
    check index.find([readTerm("file")]).names == @["notes"]  # English of gloss finds it


  test "lujvo finds resource holding its gismu in separate tags, at cost of relation":
    let (datni, vreji) = (readTag("datni").tag, readTag("vreji").tag)
    var index: Index
    index.addTags("apart", [datni, vreji])
    index.addTags("data", [datni])
    index.addTags("record", [vreji])
    check index.find([readTerm("datnyvei")]).names == @["apart"]  # gismu held apart satisfy it
    check index.find([readTerm("datni"), readTerm("vreji")]).names ==
        @["apart", "data", "record"]  # ruling: both gismu first, as lujvo finds, then either
    check index.find([readTerm("datni")]).names == @["apart", "data"]  # gismu alone finds more


  test "lojban term holding cmavo ranks its own tag first, as Architect ruled":
    let
      selcia = readTag("selci'a").tag
      (ciska, notci) = (readTag("ciska").tag, readTag("notci").tag)
    var index: Index
    index.addTags("a/writer", [ciska])
    index.addTags("m/notes", [ciska, notci])
    index.addTags("z/letter", [selcia, notci])
    check index.find([readTerm("selci'a")]).names ==
        @["z/letter", "a/writer", "m/notes"]  # ruling: own tag first, rest in order of index
    check index.find([readTerm("ciska")]).names ==
        @["a/writer", "m/notes", "z/letter"]  # ruling: gismu term ranks nothing
    check index.find([readTerm("selci'a"), readTerm("notci")]).names ==
        @["z/letter", "m/notes", "a/writer"]  # ruling: both terms first, ranked tier first there
    check readTerm("selci'a").alternatives == readTerm("ciska").alternatives  # acts as `ciska`
    check readTerm("selci'a").specific == selcia.tanruUnits  # term keeps tanru units it ranks by
    check readTerm("ciska").specific.len == 0  # gismu term holds no tanru to rank by
    check readTerm("write").specific.len == 0  # ruling: English term ranks nothing


  test "English term ranks nothing, though meaning it leads to holds cmavo, as Architect ruled":
    var index: Index
    index.addTags("a/desk", [readTanru("ciska+jubme").get])
    index.addTags("b/humor", [readTanru("xajmi+finti").get])
    index.addTags("c/joke", [readTanru("xajmi+se+finti").get])
    check readTerm("writing").meanings.filterIt(it.words.anyIt(it.kind == Kind.Cmavo)).mapIt(
        it.words) == @[readTanru("xajmi+se+finti").get.words]  # only joke holds cmavo: `se`
    check readTerm("writing").specific.len == 0  # ruling: no tanru units to rank by
    check index.find([readTerm("writing")]).names ==
        @["a/desk", "b/humor", "c/joke"]  # ruling: English term ranks nothing
    check index.find([readTerm("xamselfi'i")]).names ==
        @["c/joke", "b/humor"]  # same tanru typed in lojban ranks its tag first


  test "lojban term holding cmavo ranks tag holding its tanru units unbroken, as Architect ruled":
    var index: Index
    for (name, text) in [
      ("a/jobs", "ci'arseljibri"),  # `ciska` then `se jibri`: both held, `se` not before `ciska`
      ("b/record", "selci'avei"),  # `se ciska` opens tanru
      ("c/plain", "ciska"),
      ("d/apart", "selveici'a"),  # `se vreji ciska`: `se` and `ciska` apart
      ("e/minutes", "veirselci'a"),  # `se ciska` closes tanru
      ("f/grouped", "selkemci'avei"),  # `se ke ciska vreji`: `se` converts group (5.11)
      ("g/cancel", "selselci'a"),  # `se se ciska` is `ciska` (12.11)
      ("h/medium", "terselci'a"),  # `te se ciska`: x1 is medium (9.4)
      ("i/negated", "nalselci'a"),  # `na'e` negates `se ciska` (15.4)
      ("j/closed", "selci'aveike'egu'a"),  # `ke'e` implies `ke` after `se` (15.4)
      ("k/converse", "selselci'avei"),  # `se ke se ciska vreji` keeps `se ciska` (12.11)
      ("l/figure", "pevyselci'a"),  # cost: `pe'a` binds nothing, though figurative (13.13)
      ("m/reclining", "vreselci'avei"),  # cost: run read whole, though `vreta` groups first
      ("n/head", "selkemveiselci'a"),  # `se ke vreji se ciska`: `se` converts head (5.11)
      ("o/denied", "nalkemselci'avei"),  # `na'e ke se ciska vreji`: group denied (15.4)
    ]:
      index.addTags(name, [readTag(text).tag])
    check index.find([readTerm("selci'a")]).names == @[
      "b/record", "e/minutes", "k/converse", "l/figure", "m/reclining", "a/jobs", "c/plain",
      "d/apart", "f/grouped", "g/cancel", "h/medium", "i/negated", "j/closed", "n/head",
      "o/denied",
    ]  # ruling: tanru unit `se ciska` ranks first wherever it stands, net of cmavo around it
    check index.find([readTerm("ciska")]).names ==
        index.resources.names  # ruling: gismu term ranks nothing
    check index.find([readTerm("selselci'a")]).names ==
        index.resources.names  # term whose cmavo fold away ranks nothing, as `ciska`
    check readTerm("selselci'a").specific.len == 0  # its two `se` cancel (12.11)
    check index.find([readTerm("selci'avei")]).names == @[
      "b/record", "m/reclining", "d/apart", "e/minutes", "f/grouped", "j/closed", "k/converse",
      "n/head", "o/denied",
    ]  # ruling: tanru units of longer term stand unbroken; `k/converse` converts them whole (12.11)
    check index.find([readTerm("selci'a"), readTerm("vreji")]).names == @[
      "b/record", "e/minutes", "k/converse", "m/reclining", "d/apart", "f/grouped", "j/closed",
      "n/head", "o/denied", "l/figure", "a/jobs", "c/plain", "g/cancel", "h/medium", "i/negated",
    ]  # ruling: both terms first, then `selci'a` alone, ranked tier first at each count


  test "run across `co` ranks nothing, since fold keeps order written, though `co` inverts it":
    var index: Index
    for (name, text) in [
      ("a/inverted", "selci'acolvei"),  # `se ciska co vreji`, i.e. `vreji se ciska` (5.8)
      ("b/written", "veirselci'a"),  # `vreji se ciska`, as term writes it
    ]:
      index.addTags(name, [readTag(text).tag])
    check index.find([readTerm("veirselci'a")]).names ==
        @["b/written", "a/inverted"]  # cost: run read as written, so `co` inverts nothing (5.8)


  test "lojban term whose only cmavo binds nothing ranks tag holding its tanru units":
    let figure = readTag("pevrisnyjelca").tag
    var index: Index
    index.addTags("a/burn", [readTag("risnyjelca").tag])
    index.addTags("b/figure", [figure])
    check readTerm("pevrisnyjelca").specific == figure.tanruUnits  # `pe'a` is tanru unit, at cost
    check index.find([readTerm("pevrisnyjelca")]).names ==
        @["b/figure", "a/burn"]  # its own tag first, though `pe'a` binds nothing
    check index.find([readTerm("risnyjelca")]).names ==
        @["a/burn", "b/figure"]  # gismu term ranks nothing


  test "run stands in tanru exactly where its text does, over every short tanru":
    let alphabet = ["se", "ciska", "vreji"].mapIt(it.word.get)
    var tanru: seq[seq[Word]] = @[newSeq[Word]()]
    for length in 1..LENGTH_TANRU:
      for prefix in tanru.filterIt(it.len == length - 1):
        for word in alphabet: tanru.add prefix & word
    var count = 0
    for words in tanru:
      for run in tanru.filterIt(it.len <= LENGTH_RUN):
        inc count
        let text = Tag(words: run).toTanru
        var expected: seq[int]
        if run.len > 0:
          for start in 0 .. words.len - run.len:
            if Tag(words: words[start..<start+run.len]).toTanru == text: expected.add start
        check words.positions(run) == expected  # every place run stands, unbroken, in order
        check (expected.len > 0) ==
            (run.len > 0 and Tag(words: words).isHoldingText(text))  # oracles agree
    check count == COUNT_HOLDING  # every pair of short tanru and run checked


  test "ranking reorders what gismu find, never adds or drops":
    randomize(SEED)
    var samples: seq[tuple[index: Index, term, plain: Term]]
    for _ in 1..SAMPLES:
      var index = indexRandom()
      let
        (cmavo, head) = (["se", "te"].sample, POOL.sample)
        converted = readTanru(cmavo & "+" & head).get
      for _ in 1..rand(1..3): index.addTags($rand(0..9), [converted])
      for _ in 1..rand(0..2):  # tanru holding run, after or before other gismu
        let other = POOL.sample
        index.addTags($rand(0..9), [readTanru(
          if rand(1) == 0: other & "+" & converted.toTanru else: converted.toTanru & "+" & other
        ).get])
      for _ in 1..rand(0..2):  # tanru holding cmavo and head apart
        index.addTags($rand(0..9), [readTanru(cmavo & "+" & POOL.sample & "+" & head).get])
      samples.add (index, readTerm($converted), readTerm(head))
    var (count_reordered, count_inside, count_apart) = (0, 0, 0)
    for sample in samples.served:
      let
        specific = sample.term.reading.tag.words
        run = Tag(words: specific).toTanru
        found = sample.index.find([sample.term])
        found_plain = sample.index.find([sample.plain])
        ranked = found_plain.filterIt(it.tags.anyIt(it.isHoldingText(run)))
      check found.names.sorted == found_plain.names.sorted  # ruling: matched by gismu alone
      check found.names ==
          ranked.names & found_plain.filterIt(it notin ranked).names  # run first, tiers kept
      check found_plain.names ==
          sample.index.resources.names.filterIt(it in found_plain.names)  # gismu term ranks none
      if found.names != found_plain.names: inc count_reordered
      if ranked.anyIt(it.tags.allIt(it.words != specific)): inc count_inside
      if found_plain.anyIt(it notin ranked and it.tags.anyIt(it.isHoldingAll(specific))):
        inc count_apart
    check count_reordered >= FLOOR_REORDERED  # ranking moves resources often enough to test
    check count_inside >= FLOOR_INSIDE  # run inside longer tanru ranks often
    check count_apart >= FLOOR_APART  # cmavo apart from head leaves resource unranked often
