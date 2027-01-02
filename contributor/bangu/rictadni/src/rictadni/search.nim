## Find tagged resources by terms, each read as lojban tag or as English, reduced to gismu.
##
##   Term reads as lojban first (`tags.nim`), else as English (`english.nim`). Either way it
##     becomes alternatives: gismu sets, any one of which satisfies term. Term in lojban gives one
##     alternative, gismu of its tanru; English gives one per meaning it leads to.
##   Resource satisfies term where every gismu of one alternative appears in any of its tags. So
##     `vreji` finds `datnyvei`, and `datnyvei` finds what `datni` and `vreji` tag together.
##     Rejected: matching tags whole, which would make lujvo invisible to search for its gismu.
##     It would lose recall Architect asked for ("all tagged resources come up").
##     Cost: order and relation of gismu are lost.
##     Tanru `patfu mamta` and lujvo `mampa'u` hold one set, so each finds other.
##     CLL 4.5 calls tanru ambiguous for same reason.
##   Term that reads as no tag is satisfied by gloss too: English that came with suggestion of
##       tag, where one gloss holds each of its words whole.
##     So `wind` finds thing tagged `brife` whose suggestion said `wind`, though lists call `brife`
##         breeze.
##     Gloss counts as gismu do: it adds no rank, and thing that both find counts once.
##     Lojban term reads no gloss, since it names its gismu itself.
##     Rejected: gloss as meaning of its gismu everywhere, which would let sense of one text name
##         gismu of every other.
##     Cost: thing tagged by hand, or before index kept glosses, is found by its gismu alone.
##     Cost: words of two glosses of one thing satisfy no phrase.
##   English word that no resource satisfies is read by its forms, as `volcanoes` by `volcano`, and
##       `chore` by `chores` of some gloss (`findForms`).
##     First form that some resource satisfies counts (`bases` of `english.nim`).
##     So word that finds something finds what it did, and no resource leaves result.
##     Rejected: forms of every word, which find no more of simulated searches, put fewer things
##         first, and list more wrong ones (`PROVENANCE.md`, Confidences and searches).
##     Cost: phrase, as `rabbit holes` in one term, keeps its form.
##   Query finds each resource satisfying any of its terms, most terms first.
##   That is resources satisfying every term, then those satisfying one fewer, down to one.
##   Architect ruled so: term finding nothing, as English word no list holds, then empties no
##       result.
##   Resources satisfying every term come first as conjunction of terms finds them, in same order.
##     Cost: terms count alike.
##     So resource satisfying two broad terms comes before resource satisfying one narrow term.
##     Term query names twice counts twice.
##   Matching reads gismu alone, so `selci'a` finds what `ciska` finds.
##   Term in lojban holding cmavo also ranks first each resource holding matching tag (`runs.nim`).
##   Tag matches where its tanru units hold tanru units of term unbroken, in order.
##   Architect ruled that search for `selci'a` lists first each resource whose tag holds `se` right
##       before `ciska`.
##   Ruling holds wherever pair stands, as `selci'a`, `selci'avei` and `veirselci'a` do.
##   By same ruling, net result of cmavo around pair decides.
##   By same ruling, longer term ranks by unbroken run too.
##   By same ruling, search for `ciska` gives no priority.
##   English term ranks nothing, as Architect ruled.
##   That holds since ruling on rank names term typed in lojban.
##   English word may lead to several meanings.
##   One holding cmavo would rank what user may not mean.
##   E.g. `writing` would rank jokes by `xajmi se finti`.
##     Tanru units, not words: SE binds only following brivla or "equivalent unit" (CLL 9.4).
##     So `se ciska` is one tanru unit wherever it stands.
##     Folding gives what cmavo around it do.
##     `selselci'a` holds words `se ciska` yet folds to `ciska`, since two `se` cancel (12.11).
##     `selkemci'avei` holds no such tanru unit, since there `se` converts whole group.
##     Run that group around it changes does not rank.
##     Such run is its head, where conversion or abstraction binds group (5.11, 12.12).
##     It is any part too, where negation binds it (15.4), and run whose open group runs on in tag.
##     So term `selci'avei` ranks no `selselci'avei`, converse of `selci'avei`.
##     Run, not part of grouped tanru: lujvo makers often leave `ke` out (4.10, 12.11).
##     So rafsi often leave grouping out, and run is what they hold.
##     So term `selci'avei` ranks tag `vreta se ciska vreji`, where left grouping (5.3) binds
##         `vreta` to `se ciska` first.
##     Term whose cmavo all fold away, as `selselci'a`, ranks nothing, as gismu term does.
##     Cost: rank orders resources satisfying same count of terms, in two tiers, ranked then rest.
##     Each tier is in order of index.
##     Ranked resource comes after every resource satisfying more.
##   Term reading as neither lojban nor known English holds no alternative.
##   So gloss alone can satisfy it, and else query shows what its other terms find.
##   Caller reports term, so report says why it adds nothing.
##   Cost: every resource tested against every term, with no early exit at first term it fails.
##   Index of shell tool is read whole anyway.
##   So walk is small part of command (measured, Figures of PROVENANCE).
##   Words of resource are gathered once, never once for each term.
##   Gathering for each term would gather same words again for each term of query.
##     List they stand in serves each resource in turn, so walk makes one list for whole index.
##     It holds cmavo too, and word twice where two tags hold it, since neither changes answer:
##         alternative holds gismu alone, and test asks only whether word stands there.
##     Rejected: no list, each gismu sought in tags, since English word of 107 meanings then costs
##         more than list saves.
##   Tag folds into tanru units only where term ranks, as fold costs more than rest of walk.
##   Walk keeps place of each resource found, and copies resource once, in its order.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils]

import ricysoho

import ./[english, index, runs, tags]


type  #  Define one term of query, as read.
  Term* = object  ## Define one term of query, as read.
    reading*: ReadingTag  ## Hold term read as lojban tag, refused or not.
    base*: string
      ## Hold form of word that term is read by where word finds nothing as typed, and else nothing.
      ##   Gloss then satisfies term by word of that form too.
    meanings*: seq[Meaning]  ## Hold meanings term leads to as English; empty where lojban read.
    alternatives*: seq[seq[Word]]  ## Hold gismu sets, any one of which satisfies term.
    tokens*: seq[string]
      ## Hold words of term that one gloss holds where it satisfies term.
      ##   Empty where term reads as tag, or holds function words alone: then gloss satisfies none.
    specific*: seq[TanruUnit]
      ## Hold tanru units of lojban term holding cmavo, which rank resources first.
      ##   Empty where term holds none, or where its cmavo all fold away.


func readEnglish(term: var Term, text: string) =
  ## Read text as English into term: its words, its meanings, and gismu sets of those.
  term.tokens = text.toTokens.deduplicate
  term.meanings = text.meanings
  for meaning in term.meanings:
    let alternative = meaning.words.filterIt(it.kind == Kind.Gismu).deduplicate.sorted
    if alternative notin term.alternatives: term.alternatives.add alternative


func readTerm*(text: string): Term =
  ## Read term as lojban tag, else as English.
  result.reading = text.readTag
  if result.reading.is_tag:
    let
      tag = result.reading.tag
      folded = tag.tanruUnits
    result.alternatives = @[tag.gismu.deduplicate.sorted]
    if folded.anyIt(it.links.len > 0 or it.part.word.kind == Kind.Cmavo): result.specific = folded
    return
  result.readEnglish(text)


func text*(term: Term): string = (if term.base.len > 0: term.base else: term.reading.text)
  ## Read text that term is read by: its form where word finds nothing as typed, else word as given.


func gather(held: var seq[Word], resource: Resource) =
  ## Gather each word of each tag of resource, in place of words held before.
  held.setLen(0)
  for at in 0..<resource.kept.len: held.add resource.kept[at].tag.words


func isSatisfying(held: openArray[Word], term: Term): bool =
  ## Test words `held`, as `gather` gives them, hold every gismu of some alternative of term.
  term.alternatives.anyIt it.allIt(it in held)


func isGlossed(resource: Resource, term: Term): bool =
  ## Test gloss of some tag of resource holds each word of term, or word of its form.
  ##   Loop walks places, since `for` over tags copies each one in JavaScript.
  if term.tokens.len == 0: return false
  for at in 0..<resource.kept.len:
    template gloss: untyped = resource.kept[at].gloss
    if (if term.base.len > 0: gloss.isHoldingForm(term.base) else: gloss.isHolding(term.tokens)):
      return true
  false


func isSatisfying*(resource: Resource, term: Term): bool =
  ## Test resource holds every gismu of some alternative of term, or gloss that holds its words.
  var held: seq[Word]
  held.gather(resource)
  held.isSatisfying(term) or resource.isGlossed(term)


func isGlossedAlone*(resource: Resource, term: Term): bool =
  ## Test gloss of resource holds words of term, and its gismu satisfy no alternative of term.
  if not resource.isGlossed(term): return false
  var held: seq[Word]
  held.gather(resource)
  not held.isSatisfying(term)


func isRanked*(resource: Resource, terms: openArray[Term]): bool =
  ## Test resource holds tag whose tanru units hold specific tanru units of some term.
  ##   They hold them unbroken and unchanged.
  ##   Term that ranks nothing folds no tag, as gismu and English term do.
  for term in terms:
    if term.specific.len > 0 and
        resource.kept.anyIt(it.tag.tanruUnits.isHoldingUnchanged(term.specific)): return true
  false


func places(index: Index; terms: openArray[Term]; mets: var openArray[bool]): seq[int] =
  ## List place of each resource that satisfies any term, in order of `find`, and mark each term
  ##   that some resource satisfies.

  # Sort resources into tiers by count of terms satisfied, then by rank, in one walk of index.
  # Words of each resource are gathered once, since every term reads them.
  # Resource is alias of its place, since `for` over resources copies each one in JavaScript.
  # Tier holds two fields, never `array[bool, …]`: JavaScript indexes that by boolean itself.
  #   Nim 2.4.4 does so, and `test_javascript.nim` trips on it.
  var
    tiers = newSeq[tuple[ranked, rest: seq[int]]](terms.len + 1)
    held: seq[Word]
  for at in 0..<index.resources.len:
    template resource: untyped = index.resources[at]
    held.gather(resource)
    var count = 0
    for i in 0..<terms.len:
      if held.isSatisfying(terms[i]) or resource.isGlossed(terms[i]):
        mets[i] = true
        inc count
    if count == 0: continue
    if resource.isRanked(terms): tiers[count].ranked.add at
    else: tiers[count].rest.add at

  # Join tiers, most terms first, ranked tier before rest at each count.
  for count in countdown(terms.len, 1): result.add tiers[count].ranked & tiers[count].rest


func find*(index: Index, terms: openArray[Term]): seq[Resource] =
  ## Find every resource satisfying any term, in tiers.
  ##   Tiers put most terms satisfied first, then ranked before rest, each tier in order of index.
  ##   None where no term given.
  var mets = newSeq[bool](terms.len)
  for at in index.places(terms, mets): result.add index.resources[at]


func readForm(index: Index, term: var Term): bool =
  ## Read word that no resource satisfies by its first form that some does, and tell whether one
  ##     does.
  ##   Forms are word itself, then its base forms, as `chore`, or `files` and then `file`.
  ##     Resource satisfies form by gismu of its meanings as English, or by gloss that holds word of
  ##         that form (`isHoldingForm`).
  ##   Form is never read as lojban, since person typed no such tag.

  # Read each form; word itself adds gloss alone, since its meanings are those of word as typed.
  let token = term.tokens[0]
  var reads = @[Term(reading: term.reading, base: token, tokens: term.tokens)]
  for base in token.bases:
    reads.add Term(reading: term.reading, base: base)
    reads[^1].readEnglish(base)

  # Find first form in one walk, since each form found leaves only those before it.
  var
    held: seq[Word]
    bound = reads.len
  for at in 0..<index.resources.len:
    held.gather(index.resources[at])
    for i in 0..<bound:
      if held.isSatisfying(reads[i]) or index.resources[at].isGlossed(reads[i]):
        bound = i
        break
  result = bound < reads.len
  if bound == 0: term.base = token  # Its meanings stay, so report names them.
  elif result: term = reads[bound]


func findForms*(index: Index, terms: var openArray[Term]): seq[Resource] =
  ## Find as `find` does, and read English word that finds nothing by its form that finds something.
  ##   Term then holds that form in `base`.
  ##   Phrase keeps its form.
  ##   Cost: one more walk of index for each word that finds nothing, and one where some form did.
  ##     Word that finds something costs none.
  var
    mets = newSeq[bool](terms.len)
    is_changed = false
    found = index.places(terms, mets)
  for i in 0..<terms.len:
    if mets[i] or terms[i].tokens.len != 1: continue
    if index.readForm(terms[i]): is_changed = true
  if is_changed: found = index.places(terms, mets)
  for at in found: result.add index.resources[at]
