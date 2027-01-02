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
##   Free modifier or relative clause at end of sumti is no part of it, where it holds `vo'a`.
##     So `la .alis. noi lo vo'a mamta cu melbi cu klama` gives `la .alis.`.
##     Examples 7.59 to 7.62 ask so of `soi`; remark of `sei` and parenthesis of `to` hang alike.
##     Cost: one in middle, as in `lo sei vo'a cusku se'u gerku`, leaves no words that stand
##         together, so each rule passes over that bridi.
##   Description is no such bridi, so `le mamta be vo'a` looks past it.
##     Its first place is mother herself, and no writer meant that (`PROVENANCE.md`).
##   Place that holds other `vo'a` alone is seen through, to words that name something.
##     Cost: `vo'a` with clause of its own, as `vo'a noi melbi`, stays as words.
##   Place that writer left out gives no sumti, since search repeats words and names nobody.
##   `soi` with no bridi around it takes next one of its sentence (Example 7.61).
##   Quotation hides what stands around it; parenthesis of `to` and remark of `sei` hide nothing.
##     Cost: for sentence inside `to ... toi`, main bridi is still that around it.
##     Parenthesis without `toi` goes on to end of text, or of quotation around it.
##       So it hides that past its first sentence.
##       Cost: group of `tu'e` is one sentence there, so words right after it still take that bridi.
##     Cost: remark of `sei` holds bridi too, as `sei la .djan. cusku`, but parser reads none there.
##       So `vo'a` in remark takes bridi around it by both rules.
##   Prenex stands before its bridi in tree, so `vo'a` in it takes bridi around that one.
##
##   `ke'a` repeats sumti that nearest `poi`, `noi` or `voi` describes, and `ke'a xi re` next one.
##     Clause of `pe` or `goi` holds no bridi, so `ke'a` in it looks past it.
##     Free modifier right after `ku'o` is part of clause in grammar, so `ke'a` in it counts clause.
##     Parser can lose clause where it marks sentence, so repair that sentence first.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, sugar, tables]

import ricysoho except rule
import ricysoho/places

import ./pronouns


type  #  Define what walk over tree holds.
  Around = object  ## Define one bridi around word.
    bridi: int  ## Name bridi by its number.
    tail: Option[int]  ## Name part of it between `gi'e` that holds word, where one does.

  Word = object  ## Define what walk reads of one word.
    bytes: Slice[int]
    around: Option[Around]  ## Hold nearest bridi around it.
    aside: Option[int]
      ## Mark first word of nearest free modifier or relative clause around it, or `vu'o` itself.
    frees: int  ## Count free modifiers around it, where `vu'o` counts as one too.
    is_closing: bool  ## Tell that it is terminator, which adds nothing to sumti.

  Bridi = object  ## Define one bridi of text, whose number names it.
    described: Option[Slice[int]]  ## Mark sumti that nearest relative clause around it describes.
    part: Option[int]  ## Name first bridi of its `ge ... gi`, which takes sumti that both share.

  Pronoun = object  ## Define one pronoun, beside what holds it.
    reference: Reference
    words: Slice[int]  ## Mark its sumti among words of text, with indicators and subscript.
    position: int  ## Hold place that `vo'a` names, i.e. 1 for it and 2 for `vo'e`.
    asides: seq[int]
      ## Mark first word of each free modifier and relative clause that holds it, outermost first.
    around: seq[Around]  ## Hold each bridi in its quotation, outermost first.
    described: Option[Slice[int]]  ## Mark sumti that clause of `ke'a` describes.

  Walk = object  ## Define state of one walk over trees of text.
    terminals: seq[TerminalNif]  ## Hold leaves of tree, in order of text.
    firsts: seq[int]  ## Mark first word of each leaf, then count of words.
    words: seq[Word]
    bridi: seq[Bridi]
    count_tails: int  ## Count parts between `gi'e` so far, whose number names each one.
    asides: seq[int]  ## Mark first word of each free modifier and clause that walk stands in.
    count_frees: int  ## Count free modifiers among them.
    is_soi: bool  ## Tell that innermost free modifier of them opens with `soi`.
    unclosed: Option[int]  ## Give place of `to` of innermost parenthesis, where that has no `toi`.
    pronouns: seq[Pronoun]
    count_settled: int  ## Count pronouns whose bridi can no longer follow them.


const  #  Name rules and words that search reads.
  RULE_SENTENCE = LUT_NUMBER_BY_RULE["sentence"]
  RULE_SUBSENTENCE = LUT_NUMBER_BY_RULE["subsentence"]
  RULE_JOINED = LUT_NUMBER_BY_RULE["gek-sentence"]
    ## Name rule whose sentences share terms, as `ge ... gi` does (54).
  RULE_BRIDI_TAIL = LUT_NUMBER_BY_RULE["bridi-tail-3"]
    ## Name rule of one selbri and sumti after it (53).
  WORDS_REFLEXIVE = ["vo'a", "vo'e", "vo'i", "vo'o", "vo'u"]  ## List `vo'a`-series, by place.
  WORD_RELATIVIZED = "ke'a"
  BASES_CLAUSE = {Basis.Clause, Basis.Presumed}
    ## Name ways that sumti before relative clause fills place, by `ke'a` or by its lack.
  BASES_BRIDI = {Basis.Order, Basis.Tag} + BASES_CLAUSE
    ## Name ways to fill place of bridi, and not place of description or of `be`.
  TERMINATORS = collect:  # List each selma'o that grammar writes between slashes, as `/KU#/`.
    for selmaho in Selmaho:
      if "/" & $selmaho & "#/" in EBNF or "/" & $selmaho & "/" in EBNF: $selmaho



#[ Walk over Tree ]#

func isOpening(node: Node, selmaho: Selmaho, terminals: openArray[TerminalNif]): bool =
  ## Test whether node opens with leaf of selma'o.
  not node.is_terminal and node.children.len > 0 and node.children[0].is_terminal and
    terminals[node.children[0].at].isSelmaho(selmaho)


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


func bytes(walk: Walk, words: Option[Slice[int]]): Option[Slice[int]] =
  ## Find bytes from first word of sumti to last one, where there is sumti.
  if words.isSome: result = some(walk.words[words.get.a].bytes.a .. walk.words[words.get.b].bytes.b)


func core(walk: Walk, words: Slice[int]): Slice[int] =
  ## Cut free modifiers that hang from end of sumti, and `vu'o`, since they add nothing to it.
  result = words
  while walk.words[result.b].frees > walk.words[result.a].frees: dec result.b


func described(walk: Walk, node: Node, at: int, opener: Option[int]): Option[Slice[int]] =
  ## Mark sumti that relative clauses in child `at` of node describe, without clauses themselves.
  ##   Give whole of it where clauses stand right after its gadri, since words on both sides count.
  ##   `opener` is first leaf of name or description that holds node.
  let
    first =
      if node.isRule(RULES_SUMTI) or (node.isRule(RULE_TAIL) and at > 0): node.first
      elif node.isRule(RULE_TAIL, RULE_TAIL_INNER): opener
      elif node.isRule(RULE_FREE) and node.children.len > 1: node.children[1].first
      else: none(int)
    is_inside = node.isRule(RULE_SIMPLE) or (node.isRule(RULE_TAIL) and at == 0) or
      (node.isRule(RULE_FREE) and at == 1)
    last = if is_inside: node.last elif at > 0: node.children[at-1].last else: none(int)
  if first.isNone or last.isNone or first.get > last.get: return
  some(walk.core(walk.firsts[first.get] .. walk.firsts[last.get + 1] - 1))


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
    asides: walk.asides,
    around: around,
  )
  if place == 0:
    let count = node.subscript(walk.terminals)
    if count.isSome and count.get in 1..clauses.len:
      pronoun.described = clauses[^count.get]
      pronoun.reference.antecedent = walk.bytes(pronoun.described)

  # Take next bridi for `soi` that stands before it, as in Example 7.61.
  if walk.is_soi and around.len == 0: pronoun.around = @[Around(bridi: walk.bridi.len)]
  walk.pronouns.add pronoun


func settle(walk: var Walk) =
  ## Drop bridi that `soi` waits for, where sentence or quotation ends before one begins.
  for k in walk.count_settled ..< walk.pronouns.len:
    walk.pronouns[k].around.keepItIf(it.bridi < walk.bridi.len)
  walk.count_settled = walk.pronouns.len


func visit(
  walk: var Walk, node: Node, around: seq[Around], clauses: seq[Option[Slice[int]]],
  opener: Option[int], is_joined: bool
) =
  ## Walk node in order of text, and keep each pronoun beside what holds it.
  ##   `is_joined` marks sentence after `ge` or `gi`, which takes sumti of bridi around it too.
  ##     So it stands for that bridi, and does not stand inside it.
  ##   Cost: each node copies both lists, so time grows with depth too.
  if node.is_terminal:
    let is_joining = walk.terminals[node.at].isSelmaho(Selmaho.Vuho)  # As in `vu'o noi`.
    for k in walk.firsts[node.at] ..< walk.firsts[node.at + 1]:
      if around.len > 0: walk.words[k].around = some(around[^1])
      if is_joining: walk.words[k].aside = some(k)
      elif walk.asides.len > 0: walk.words[k].aside = some(walk.asides[^1])
      walk.words[k].frees = walk.count_frees + ord(is_joining)
    if SELMAHO_BREAK.anyIt(walk.terminals[node.at].isSelmaho(it)): walk.settle
    return
  var (around, clauses, opener) = (around, clauses, opener)
  if node.isRule(RULE_SENTENCE):
    if is_joined and around.len > 0:
      let whole = around.pop.bridi
      if walk.bridi[whole].part.isNone: walk.bridi[whole].part = some(walk.bridi.len)
    around.add Around(bridi: walk.bridi.len)
    walk.bridi.add Bridi(described: if clauses.len > 0: clauses[^1] else: none(Slice[int]))
  elif node.isRule(RULE_BRIDI_TAIL) and not node.children[0].isRule(RULE_JOINED) and
      around.len > 0:
    around[^1].tail = some(walk.count_tails)
    inc walk.count_tails
  elif node.isRule(RULE_SIMPLE):
    opener = node.first
    walk.keep(node, around, clauses)

  # Mark free modifier, save subscript, which is part of its word.
  let (count_asides, count_frees, is_soi) = (walk.asides.len, walk.count_frees, walk.is_soi)
  if node.isRule(RULE_FREE) and node.first.isSome and not node.isSubscript(walk.terminals):
    walk.asides.add walk.firsts[node.first.get]
    inc walk.count_frees
    walk.is_soi = node.isOpening(Selmaho.Soi, walk.terminals)

  # Hide what stands around quotation from words inside it.
  let
    is_quotation = node.isOpening(Selmaho.Lu, walk.terminals)
    unclosed = walk.unclosed
  if is_quotation:
    around.setLen 0
    clauses.setLen 0
    walk.is_soi = false
  elif node.isOpening(Selmaho.To, walk.terminals):
    walk.unclosed = node.first
    node.walkChildren(k, child):
      if child.is_terminal and walk.terminals[child.at].isSelmaho(Selmaho.Toi):
        walk.unclosed = none(int)
  node.walkChildren(k, child):
    # Hide it past first sentence of parenthesis too, where writer closes none.
    #   First one can open with `.i` too, right after `to`.
    if walk.unclosed.isSome:
      let start = child.first.get(0)
      if start > walk.unclosed.get + 1 and
          SELMAHO_BREAK.anyIt(walk.terminals[start].isSelmaho(it)):
        around.setLen 0
        clauses.setLen 0

    let is_part = child.isRule(RULE_SENTENCE, RULE_SUBSENTENCE) and
      (node.isRule(RULE_JOINED) or (is_joined and node.isRule(RULE_SUBSENTENCE)))
    if not child.isRule(RULE_CLAUSES):
      walk.visit(child, around, clauses, opener, is_part)
      continue

    # Give each clause of `poi` sumti that it describes, and pass clause of `pe` by.
    let sumti = walk.described(node, k, opener)
    walk.asides.add walk.firsts[child.first.get]
    child.walkChildren(i, clause):
      let inside = if clause.isOpening(Selmaho.Noi, walk.terminals): clauses & sumti else: clauses
      walk.visit(clause, around, inside, opener, is_joined = false)
    walk.asides.setLen walk.asides.high
  if is_quotation: walk.settle
  walk.asides.setLen count_asides
  (walk.count_frees, walk.is_soi, walk.unclosed) = (count_frees, is_soi, unclosed)



#[ Places of Bridi ]#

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


func fill(
  walk: Walk, places: seq[seq[Place]], pronoun: Pronoun, around: Around
): Option[Slice[int]] =
  ## Mark sumti in place that pronoun names, in one bridi around it.
  ##   Give nothing where writer left place out.
  ##   Read tail that holds pronoun, since each one between `gi'e` has places of its own.
  ##     Pronoun before all of them, as in `vo'e klama ti gi'e citka ta`, takes first filled one.
  var bridi = around.bridi
  while walk.bridi[bridi].part.isSome: bridi = walk.bridi[bridi].part.get
  let filling = places[bridi].filterIt(
    it.position == pronoun.position and
      (around.tail.isNone or walk.words[it.head].around.get.tail == around.tail)
  )
  if filling.len == 0: return
  if filling.anyIt(it.head == filling[0].head and it.basis in BASES_CLAUSE):
    return walk.bridi[bridi].described
  some(filling[0].first .. filling[0].last)


func rest(walk: Walk, words: Slice[int], pronoun: Pronoun): Option[Slice[int]] =
  ## Mark what is left of sumti without free modifier or clause that holds pronoun.
  ##   Give all of it where it holds no such pronoun.
  ##   Give nothing where pronoun stands in sumti itself, which it cannot repeat then.
  if pronoun.words.a notin words: return some(words)

  # Find nearest one that hangs from end of sumti, so that no word of sumti follows it.
  #   One inside event of sumti stands in other bridi, so it hangs from no word of sumti itself.
  for k in countdown(pronoun.asides.high, 0):
    let aside = pronoun.asides[k]
    if aside notin words.a + 1 .. words.b: continue
    if walk.words[aside].around != walk.words[words.a].around: continue
    let is_last = (aside..words.b).allIt(
      walk.words[it].is_closing or
        (walk.words[it].aside.isSome and walk.words[it].aside.get notin pronoun.asides[0..<k])
    )
    if is_last: return some(walk.core(words.a .. aside - 1))


func seenThrough(
  walk: Walk, fillings: seq[Option[Slice[int]]], numbers: Table[Slice[int], int], at: int
): Option[Slice[int]] =
  ## Follow place of pronoun `at` from pronoun to pronoun, down to words that name something.
  ##   Give nothing where they come back to it, as in `vo'e prami vo'a` or `lo mamta be vo'e cu
  ##       prami vo'a`, since `vo'e` of both names itself.
  ##   `numbers` holds number of each pronoun of text, by words of its sumti.
  var number = at
  for _ in 0..fillings.len:
    if fillings[number].isNone: return
    let words = walk.rest(fillings[number].get, walk.pronouns[at])
    if words.isNone: return
    let core = walk.core(words.get)
    if core notin numbers: return words
    number = numbers[core]


func referencesBridi*(
  trees: var seq[Node], terminals: seq[TerminalNif], kinds: set[KindPronoun]
): seq[Reference] =
  ## Find each `vo'a` and `ke'a` of trees that caller asks for, beside sumti that it repeats.
  ##   Take trees, so read them before this call: parser reads places from tree that it holds,
  ##       and copy of whole text for it costs more than walk over it.
  ##   Raise `ValueError` where grammar has no class of name of some leaf.
  if kinds * {KindPronoun.Reflexive, KindPronoun.Relativized} == {}: return
  var walk = Walk(terminals: terminals)
  for terminal in terminals:
    walk.firsts.add walk.words.len
    let is_closing = terminal.terminal in TERMINATORS
    for word in terminal.words:
      walk.words.add Word(bytes: word.start ..< word.finish, is_closing: is_closing)
  walk.firsts.add walk.words.len
  for k in 0..trees.high: walk.visit(trees[k], @[], @[], none(int), is_joined = false)
  walk.settle
  result = walk.pronouns.mapIt(it.reference)
  if KindPronoun.Reflexive notin kinds: return result.filterIt(it.kind in kinds)

  # Sort places by bridi, so that each pronoun reads those of its own bridi alone.
  #   One node of no rule holds each tree, since text in parts has several.
  #   Constructor takes what `move` gives, and assignment of object always copies in JavaScript.
  var
    places = newSeq[seq[Place]](walk.bridi.len)
    words = terminals.reading
  let reading = ReadingMarked(
    occurrences: move words.occurrences,
    tree: Node(is_terminal: false, children: move trees),
    units: move words.units
  )
  for place in reading.toPlaces:
    let around = walk.words[place.head].around
    if place.basis in BASES_BRIDI and around.isSome: places[around.get.bridi].add place

  # Fill place of each `vo'a` by both rules, from main bridi inward and from nearest one outward.
  #   Pass over bridi whose place holds `vo'a` in sumti itself.
  var
    numbers: Table[Slice[int], int]
    fillings, fillings_near = newSeq[Option[Slice[int]]](walk.pronouns.len)
  for k, pronoun in walk.pronouns:
    if pronoun.reference.kind == KindPronoun.Relativized:
      if pronoun.described.isNone: continue  # Such `ke'a` stands for itself alone.
      (fillings[k], fillings_near[k]) = (pronoun.described, pronoun.described)
    else:
      var around: seq[Option[Slice[int]]]
      for one in pronoun.around:
        let words = walk.fill(places, pronoun, one)
        if words.isNone: around.add words
        elif (let rest = walk.rest(words.get, pronoun); rest.isSome): around.add rest
      if around.len > 0: (fillings[k], fillings_near[k]) = (around[0], around[^1])
    numbers[walk.core(pronoun.words)] = k

  # See through each place that other pronoun fills.
  for k, reference in result.mpairs:
    if reference.kind != KindPronoun.Reflexive: continue
    reference.antecedent = walk.bytes(walk.seenThrough(fillings, numbers, k))
    reference.antecedent_near = walk.bytes(walk.seenThrough(fillings_near, numbers, k))
  result.keepItIf(it.kind in kinds)
