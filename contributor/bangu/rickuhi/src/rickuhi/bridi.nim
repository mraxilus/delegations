## Find sumti that `vo'a` or `ke'a` repeats, by bridi or relative clause that holds it.
##
##   |-------------------------|-----------------------------------------------|------------|
##   | Code                    | Meaning                                       | CLL        |
##   |-------------------------|-----------------------------------------------|------------|
##   | KindPronoun.Reflexive   | `vo'a` to `vo'u`, i.e. places 1 to 5 of bridi | 7.8        |
##   | KindPronoun.Relativized | `ke'a`, i.e. sumti that clause describes      | 7.10, 8.10 |
##   | referencesBridi         | each of them, beside sumti that it repeats    | 7.1        |
##   |-------------------------|-----------------------------------------------|------------|
##
##   Parser counts places of each selbri, past its `se`, `fa` and `gi'e`, so search counts none.
##     Cost: place reads as left out where parser gives none.
##       It gives none for sumti that `be` puts in selbri of bridi, as `do` in `nelci be do`.
##       It gives none for selbri with `jai`, nor for termset, i.e. `nu'i ... nu'u`.
##
##   CLL gives two rules for `vo'a`, and they part wherever one bridi holds another.
##     Its list of words says main bridi of sentence, i.e. outermost one.
##     Section 7.8 says places of same bridi, i.e. nearest one around it.
##     Search gives both, and calls first one `antecedent`, since most writers follow list.
##       Cost: records that models write follow section, so `antecedent` misses there most times.
##         `PROVENANCE.md` gives counts.
##   Each rule passes over bridi whose place is `vo'a` itself, or holds it.
##     Rule of main bridi goes inward then, and rule of nearest one goes outward.
##     So `la .alis. djica lo nu vo'a klama` gives `la .alis.` by both rules.
##   Clause is no part of sumti that it describes, so `la .alis. noi lo vo'a mamta cu melbi cu
##       klama` gives `la .alis.`.
##     Cost: with quantifier before it, as in `ci lo gerku poi`, sumti still holds `vo'a`.
##   Description is no such bridi, so `le mamta be vo'a` looks past it.
##     Its first place is mother herself, and no writer meant that (`PROVENANCE.md`).
##   Place that holds other `vo'a` alone is seen through, to words that name something.
##     Cost: `vo'a` with clause of its own, as `vo'a noi melbi`, stays as words.
##   Place that writer left out gives no sumti, since search repeats words and names nobody.
##   `soi` hangs from sumti before it, so that sumti counts without it (Examples 7.59 to 7.62).
##     So do remark of `sei` and parenthesis of `to` that hold `vo'a`.
##   Quotation hides what stands around it; parenthesis of `to` and remark of `sei` hide nothing.
##     Cost: for sentence inside `to ... toi`, main bridi is still that around it.
##   Prenex stands before its bridi in tree, so `vo'a` in it takes bridi around that one.
##
##   `ke'a` repeats sumti that nearest `poi`, `noi` or `voi` describes, and `ke'a xi re` next one.
##     Clause of `pe` or `goi` holds no bridi, so `ke'a` in it looks past it.
##     Parser can lose clause where it marks sentence, so repair that sentence first.

{.experimental: "strictFuncs".}

import std/[options, sequtils, tables]

import ricysoho
import ricysoho/places

import ./pronouns


type  #  Define what walk over tree holds.
  Around = object  ## Define one bridi around word.
    bridi: int  ## Name bridi by its number.
    tail: Option[int]  ## Name part of it between `gi'e` that holds word, where one does.

  Bridi = object  ## Define one bridi of text, whose number names it.
    described: Option[Slice[int]]  ## Hold sumti that nearest relative clause around it describes.
    part: Option[int]  ## Name first bridi of its `ge ... gi`, which takes sumti that both share.

  Pronoun = object  ## Define one pronoun, beside what holds it.
    reference: Reference
    words: Slice[int]  ## Mark its sumti among words of text, with indicators and subscript.
    position: int  ## Hold place that `vo'a` names, i.e. 1 for it and 2 for `vo'e`.
    frees: seq[int]  ## Mark first word of each free modifier that holds pronoun, outermost first.
    around: seq[Around]  ## Hold each bridi in its quotation, outermost first.
    clauses: seq[Option[Slice[int]]]  ## Hold sumti that each clause around it describes, so too.

  Walk = object  ## Define state of one walk over trees of text.
    terminals: seq[TerminalNif]  ## Hold leaves of tree, in order of text.
    firsts: seq[int]  ## Mark first word of each leaf, then count of words.
    starts: seq[int]  ## Hold byte where each word begins.
    finishes: seq[int]  ## Hold byte after each word.
    words: seq[Option[Around]]  ## Hold nearest bridi around each word.
    bridi: seq[Bridi]
    count_tails: int  ## Count parts between `gi'e` so far, whose number names each one.
    frees: seq[int]  ## Mark first word of each free modifier that walk stands in.
    is_soi: bool  ## Tell that innermost of them opens with `soi`.
    pronouns: seq[Pronoun]


const  #  Name rules and words that search reads.
  RULE_SENTENCE = "sentence"
  RULE_SUBSENTENCE = "subsentence"
  RULE_JOINED = "gek-sentence"  ## Name rule whose sentences share terms, as `ge ... gi` does (54).
  RULE_BRIDI_TAIL = "bridi-tail-3"  ## Name rule of one selbri and sumti after it (53).
  WORDS_REFLEXIVE = ["vo'a", "vo'e", "vo'i", "vo'o", "vo'u"]  ## List `vo'a`-series, by place.
  WORD_RELATIVIZED = "ke'a"
  BASES_CLAUSE = {Basis.Clause, Basis.Presumed}
    ## Name ways that sumti before relative clause fills place, by `ke'a` or by its lack.
  BASES_BRIDI = {Basis.Order, Basis.Tag} + BASES_CLAUSE
    ## Name ways to fill place of bridi, and not place of description or of `be`.



#[ Walk over Tree ]#

func isRule(node: Node, rule: string): bool = not node.is_terminal and node.rule == rule
  ## Test whether node is of rule of grammar.


func isOpening(node: Node, selmaho: Selmaho, terminals: openArray[TerminalNif]): bool =
  ## Test whether node opens with leaf of selma'o.
  not node.is_terminal and node.children.len > 0 and node.children[0].is_terminal and
    terminals[node.children[0].at].isSelmaho(selmaho)


func isLink(node: Node, terminals: openArray[TerminalNif]): bool =
  ## Test whether node is `vu'o` or free modifier, which stand between sumti and its clauses.
  if node.is_terminal: terminals[node.at].isSelmaho(Selmaho.Vuho) else: node.rule == RULE_FREE


func first(node: Node): Option[int] =
  ## Get first leaf of node, where it holds one.
  if node.is_terminal: return some(node.at)
  for child in node.children:
    result = child.first
    if result.isSome: return


func last(node: Node): Option[int] =
  ## Get last leaf of node, where it holds one.
  if node.is_terminal: return some(node.at)
  for k in countdown(node.children.high, 0):
    result = node.children[k].last
    if result.isSome: return


func described(walk: Walk, node: Node, at: int, opener: Option[int]): Option[Slice[int]] =
  ## Find sumti that relative clauses in child `at` of node describe, without clauses themselves.
  ##   Give whole of it where clauses stand right after its gadri, since words on both sides count.
  ##   `opener` is first leaf of name or description that holds node.
  let
    first =
      if node.rule in RULES_SUMTI or (node.rule == RULE_TAIL and at > 0): node.first
      elif node.rule in [RULE_TAIL, RULE_TAIL_INNER]: opener
      elif node.rule == RULE_FREE and node.children.len > 1: node.children[1].first
      else: none(int)
    is_inside = node.rule == RULE_SIMPLE or (node.rule == RULE_TAIL and at == 0) or
      (node.rule == RULE_FREE and at == 1)
  var last = node.last
  if not is_inside:
    var before = at - 1
    while before > 0 and node.children[before].isLink(walk.terminals): dec before
    last = if before >= 0: node.children[before].last else: none(int)
  if first.isSome and last.isSome and first.get <= last.get:
    return some((first.get..last.get).bytes(walk.terminals))


func keep(walk: var Walk, node: Node, around: seq[Around], clauses: seq[Option[Slice[int]]]) =
  ## Keep simple sumti where it is `ke'a` or one of `vo'a`-series.
  let word = node.wordKoha(walk.terminals)
  if word.isNone: return
  let place = WORDS_REFLEXIVE.find(word.get.letters) + 1
  if place == 0 and word.get.letters != WORD_RELATIVIZED: return
  var pronoun = Pronoun(
    reference: Reference(
      kind: if place > 0: KindPronoun.Reflexive else: KindPronoun.Relativized,
      pronoun: word.get.start ..< word.get.finish,
    ),
    words: walk.firsts[node.first.get] .. walk.firsts[node.last.get + 1] - 1,
    position: place,
    frees: walk.frees,
    around: around,
    clauses: clauses,
  )
  if place == 0:
    let count = node.subscript(walk.terminals)
    if count.isSome and count.get in 1..clauses.len:
      pronoun.reference.antecedent = clauses[^count.get]

  # Take next bridi for `soi` that stands before it, as in Example 7.61.
  if walk.is_soi and around.len == 0: pronoun.around = @[Around(bridi: walk.bridi.len)]
  walk.pronouns.add pronoun


func visit(
  walk: var Walk, node: Node, around: seq[Around], clauses: seq[Option[Slice[int]]],
  opener: Option[int], is_joined: bool
) =
  ## Walk node in order of text, and keep each pronoun beside what holds it.
  ##   `is_joined` marks sentence after `ge` or `gi`, which takes sumti of bridi around it too.
  ##     So it stands for that bridi, and does not stand inside it.
  ##   Cost: each node copies both lists, so time grows with depth too.
  if node.is_terminal:
    for k in walk.firsts[node.at] ..< walk.firsts[node.at + 1]:
      if around.len > 0: walk.words[k] = some(around[^1])
    return
  var (around, clauses, opener) = (around, clauses, opener)
  if node.stop.isNone:
    if node.rule == RULE_SENTENCE:
      if is_joined and around.len > 0:
        let whole = around.pop.bridi
        if walk.bridi[whole].part.isNone: walk.bridi[whole].part = some(walk.bridi.len)
      around.add Around(bridi: walk.bridi.len)
      walk.bridi.add Bridi(described: if clauses.len > 0: clauses[^1] else: none(Slice[int]))
    elif node.rule == RULE_BRIDI_TAIL and not node.children[0].isRule(RULE_JOINED) and
        around.len > 0:
      around[^1].tail = some(walk.count_tails)
      inc walk.count_tails
    elif node.rule == RULE_SIMPLE:
      opener = node.first
      walk.keep(node, around, clauses)

  # Mark free modifier, and hide what stands around quotation from words inside it.
  let (frees, is_soi) = (walk.frees, walk.is_soi)
  if node.isRule(RULE_FREE) and node.first.isSome:
    walk.frees.add walk.firsts[node.first.get]
    walk.is_soi = node.isOpening(Selmaho.Soi, walk.terminals)
  if node.isOpening(Selmaho.Lu, walk.terminals):
    around.setLen 0
    clauses.setLen 0
    walk.is_soi = false
  node.walkChildren(k, child):
    let is_part = (child.isRule(RULE_SENTENCE) or child.isRule(RULE_SUBSENTENCE)) and
      (node.rule == RULE_JOINED or (is_joined and node.rule == RULE_SUBSENTENCE))
    if not child.isRule(RULE_CLAUSES):
      walk.visit(child, around, clauses, opener, is_part)
      continue

    # Give each clause of `poi` sumti that it describes, and pass clause of `pe` by.
    let sumti = walk.described(node, k, opener)
    for clause in child.children:
      let inside = if clause.isOpening(Selmaho.Noi, walk.terminals): clauses & sumti else: clauses
      walk.visit(clause, around, inside, opener, is_joined = false)
  (walk.frees, walk.is_soi) = (frees, is_soi)



#[ Places of Bridi ]#

type Filling = object  ## Define what stands in place that `vo'a` names, in one bridi around it.
  is_own: bool  ## Tell that this sumti holds pronoun itself, so that it cannot be what it repeats.
  bytes: Option[Slice[int]]  ## Hold sumti, or nothing where writer left place out.


func reading(terminals: openArray[TerminalNif]): ReadingMarked =
  ## Write leaves of NIF as parser holds them, so that parser reads places of their tree.
  ##   Raise `ValueError` where grammar has no class of name of leaf.
  for terminal in terminals:
    var unit =
      if terminal.isRead: Unit(is_read: true, terminal: terminal.terminal.toTerminal)
      else: Unit(is_read: false)
    for word in terminal.words:
      unit.words.add result.occurrences.len
      result.occurrences.add Occurrence(start: word.start, finish: word.finish, text: word.letters)
    result.units.add unit


func fill(walk: Walk, places: seq[seq[Place]], pronoun: Pronoun, around: Around): Filling =
  ## Find what stands in place that pronoun names, in one bridi around it.
  ##   Read tail that holds pronoun, since each one between `gi'e` has places of its own.
  ##     Pronoun before all of them, as in `vo'e klama ti gi'e citka ta`, takes first filled one.
  var bridi = around.bridi
  while walk.bridi[bridi].part.isSome: bridi = walk.bridi[bridi].part.get
  let filling = places[bridi].filterIt(
    it.position == pronoun.position and
      (around.tail.isNone or walk.words[it.head].get.tail == around.tail)
  )
  if filling.len == 0: return
  if filling.anyIt(it.head == filling[0].head and it.basis in BASES_CLAUSE):
    return Filling(bytes: walk.bridi[bridi].described)
  let words = filling[0].first .. filling[0].last
  result = Filling(
    is_own: pronoun.words.a in words,
    bytes: some(walk.starts[words.a] ..< walk.finishes[words.b])
  )
  if not result.is_own: return

  # Cut free modifier that hangs from word of sumti, and clause that describes whole of it.
  for free in pronoun.frees:
    if free in words.a + 1 .. words.b:
      return Filling(bytes: some(walk.starts[words.a] ..< walk.finishes[free-1]))
  for described in pronoun.clauses:
    if described.isSome and described.get.a == walk.starts[words.a] and
        pronoun.reference.pronoun.a notin described.get:
      return Filling(bytes: described)


func seenThrough(
  fillings: seq[Filling], references: seq[Reference], numbers: Table[Slice[int], int], at: int
): Option[Slice[int]] =
  ## Follow place of pronoun `at` from pronoun to pronoun, down to words that name something.
  ##   Give nothing where they come back to it, as in `vo'e prami vo'a` or `lo mamta be vo'e cu
  ##       prami vo'a`, since `vo'e` of both names itself.
  ##   `numbers` holds number of each pronoun of text, by bytes of its sumti.
  var number = at
  for _ in 0..fillings.len:
    let bytes = fillings[number].bytes
    if bytes.isNone or (number != at and references[at].pronoun.a in bytes.get): return
    if bytes.get notin numbers: return bytes
    number = numbers[bytes.get]


func referencesBridi*(
  trees: seq[Node], terminals: seq[TerminalNif], kinds: set[KindPronoun]
): seq[Reference] =
  ## Find each `vo'a` and `ke'a` of trees that caller asks for, beside sumti that it repeats.
  ##   Raise `ValueError` where grammar has no class of name of some leaf.
  if kinds * {KindPronoun.Reflexive, KindPronoun.Relativized} == {}: return
  var walk = Walk(terminals: terminals)
  for terminal in terminals:
    walk.firsts.add walk.starts.len
    for word in terminal.words:
      walk.starts.add word.start
      walk.finishes.add word.finish
  walk.firsts.add walk.starts.len
  walk.words.setLen walk.starts.len
  for tree in trees: walk.visit(tree, @[], @[], none(int), is_joined = false)
  for pronoun in walk.pronouns.mitems:  # `soi` at end of text holds no bridi after it.
    pronoun.around.keepItIf(it.bridi < walk.bridi.len)
  let references = walk.pronouns.mapIt(it.reference)
  if KindPronoun.Reflexive notin kinds: return references.filterIt(it.kind in kinds)

  # Sort places by bridi, so that each pronoun reads those of its own bridi alone.
  var
    places = newSeq[seq[Place]](walk.bridi.len)
    reading = terminals.reading
  for tree in trees:
    reading.tree = tree
    for place in reading.toPlaces:
      let around = walk.words[place.head]
      if place.basis in BASES_BRIDI and around.isSome: places[around.get.bridi].add place

  # Fill place of each `vo'a` by both rules, from main bridi inward and from nearest one outward.
  var
    numbers: Table[Slice[int], int]
    (fillings, fillings_near) = (newSeq[Filling](references.len), newSeq[Filling](references.len))
  for k, pronoun in walk.pronouns:
    let
      bytes = walk.starts[pronoun.words.a] ..< walk.finishes[pronoun.words.b]
      described = Filling(bytes: pronoun.reference.antecedent)
    if pronoun.reference.kind == KindPronoun.Relativized:
      if described.bytes.isSome: numbers[bytes] = k  # Other `ke'a` stands for itself alone.
      (fillings[k], fillings_near[k]) = (described, described)
      continue
    numbers[bytes] = k
    let around = pronoun.around.mapIt(walk.fill(places, pronoun, it)).filterIt(not it.is_own)
    if around.len > 0: (fillings[k], fillings_near[k]) = (around[0], around[^1])

  # See through each place that other pronoun fills.
  for k, reference in references:
    if reference.kind notin kinds: continue
    result.add reference
    if reference.kind != KindPronoun.Reflexive: continue
    result[^1].antecedent = fillings.seenThrough(references, numbers, k)
    result[^1].antecedent_near = fillings_near.seenThrough(references, numbers, k)
