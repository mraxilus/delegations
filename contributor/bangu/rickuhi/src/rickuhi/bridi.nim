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
##     Cost: place that `be` fills in selbri of bridi reads as left out, as `do` in `nelci be do`.
##
##   CLL gives two rules for `vo'a`, and they part wherever one bridi holds another.
##     Section 7.8 says places of same bridi, i.e. nearest one around it.
##     Its list of words says main bridi of sentence, i.e. outermost one.
##     Search gives both, and calls first one `antecedent`, since section shows it by examples.
##       Cost: translator of Oz follows list, so that first rule misses in third of that book.
##         `PROVENANCE.md` gives count.
##   Bridi whose place is `vo'a` itself, or holds it, gives nothing, so next one around it counts.
##     So `la .alis. djica lo nu vo'a klama` gives `la .alis.` by both rules.
##   Description is no such bridi, so `le mamta be vo'a` looks past it.
##     Its first place is mother herself, and no writer meant that (`PROVENANCE.md`).
##   Place that holds other `vo'a` is seen through, to words that name something.
##   Place that writer left out gives no sumti, since search repeats words and names nobody.
##   `soi` hangs from sumti before it, so that sumti counts without it (Examples 7.59 to 7.62).
##   Quotation hides what stands around it; parenthesis of `to` and remark of `sei` hide nothing.
##
##   `ke'a` repeats sumti that nearest `poi`, `noi` or `voi` describes, and `ke'a xi re` next one.
##     Clause of `pe` or `goi` holds no bridi, so `ke'a` in it looks past it.

{.experimental: "strictFuncs".}

import std/[options, sequtils, tables]

import ricysoho
import ricysoho/places

import ./pronouns


type  #  Define what walk over tree holds.
  Around = tuple[bridi, tail: int]
    ## Define one bridi around word, and tail of it between `gi'e` that holds word, or -1 for none.

  Bridi = object  ## Define one bridi of text, whose number names it.
    described: Option[Slice[int]]  ## Hold sumti that nearest relative clause around it describes.
    part: int  ## Name first bridi of its `ge ... gi`, which takes its sumti, or -1 for none.

  Pronoun = object  ## Define one pronoun, beside what holds it.
    reference: Reference
    word: int  ## Mark pronoun among words of text.
    position: int  ## Hold place that `vo'a` names, i.e. 1 for it and 2 for `vo'e`.
    soi: int  ## Mark first word of `soi` that holds pronoun, or -1 for none.
    around: seq[Around]  ## Hold each bridi in its quotation, outermost first.

  Walk = object  ## Define state of one walk over trees of text.
    kinds: set[KindPronoun]  ## Hold pronouns that caller asks for.
    terminals: seq[TerminalNif]  ## Hold leaves of tree, in order of text.
    firsts: seq[int]  ## Mark first word of each leaf, then count of words.
    starts: seq[int]  ## Hold byte where each word begins.
    finishes: seq[int]  ## Hold byte after each word.
    words: seq[Around]  ## Hold nearest bridi and tail around each word.
    bridi: seq[Bridi]
    count_tails: int  ## Count tails so far, whose number names each one.
    soi: int  ## Mark first word of `soi` that walk stands in, or -1 for none.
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

func first(node: Node): int =
  ## Get first leaf of node, or -1 where node holds none.
  if node.is_terminal: return node.at
  result = -1
  for child in node.children:
    result = child.first
    if result >= 0: return


func last(node: Node): int =
  ## Get last leaf of node, or -1 where node holds none.
  if node.is_terminal: return node.at
  result = -1
  for k in countdown(node.children.high, 0):
    result = node.children[k].last
    if result >= 0: return


func isRule(node: Node, rule: string): bool = not node.is_terminal and node.rule == rule
  ## Test whether node is of rule of grammar.


func isOpening(node: Node, selmaho: Selmaho, terminals: openArray[TerminalNif]): bool =
  ## Test whether node opens with leaf of selma'o.
  not node.is_terminal and node.children.len > 0 and node.children[0].is_terminal and
    terminals[node.children[0].at].isSelmaho(selmaho)


func isLink(node: Node, terminals: openArray[TerminalNif]): bool =
  ## Test whether node is `vu'o` or free modifier, which stand between sumti and its clauses.
  if node.is_terminal: terminals[node.at].isSelmaho(Selmaho.Vuho) else: node.rule == RULE_FREE


func described(walk: Walk, node: Node, at, opener: int): Option[Slice[int]] =
  ## Find sumti that relative clauses in child `at` of node describe, without clauses themselves.
  ##   Give whole of it where clauses stand right after its gadri, since words on both sides count.
  ##   `opener` is first leaf of name or description that holds node.
  var leaves =
    if node.rule in RULES_SUMTI or (node.rule == RULE_TAIL and at > 0): node.first .. node.last
    elif node.rule in [RULE_TAIL, RULE_TAIL_INNER]: opener .. node.last
    elif node.rule == RULE_FREE and node.children.len > 1: node.children[1].first .. node.last
    else: return
  let is_inside = node.rule == RULE_SIMPLE or (node.rule == RULE_TAIL and at == 0) or
    (node.rule == RULE_FREE and at == 1)
  if not is_inside:
    var before = at - 1
    while before > 0 and node.children[before].isLink(walk.terminals): dec before
    leaves.b = if before < 0: node.children[at].first - 1 else: node.children[before].last
  if leaves.a >= 0 and leaves.a <= leaves.b: return some(leaves.bytes(walk.terminals))


func keep(walk: var Walk, node: Node, around: seq[Around], clauses: seq[Option[Slice[int]]]) =
  ## Keep simple sumti where it is `vo'a` or `ke'a` that caller asks for.
  let word = node.wordKoha(walk.terminals)
  if word.isNone: return
  let
    place = WORDS_REFLEXIVE.find(word.get.letters) + 1
    kind = if place > 0: KindPronoun.Reflexive else: KindPronoun.Relativized
  if kind notin walk.kinds or (place == 0 and word.get.letters != WORD_RELATIVIZED): return
  var reference = Reference(kind: kind, pronoun: word.get.start ..< word.get.finish)
  if kind == KindPronoun.Relativized:
    let count = node.subscript(walk.terminals)
    if count.isSome and count.get in 1..clauses.len: reference.antecedent = clauses[^count.get]

  # Take next bridi for `soi` that stands before it, as in Example 7.61.
  let is_before = walk.soi >= 0 and around.len == 0
  walk.pronouns.add Pronoun(
    reference: reference,
    word: walk.firsts[node.children[0].at],
    position: place,
    soi: walk.soi,
    around: if is_before: @[(walk.bridi.len, -1)] else: around
  )


func visit(
  walk: var Walk, node: Node, around: seq[Around], clauses: seq[Option[Slice[int]]],
  opener: int, is_joined: bool
) =
  ## Walk node in order of text, and keep each pronoun beside what holds it.
  ##   `is_joined` marks sentence after `ge` or `gi`, which takes sumti of bridi around it too.
  ##     So it stands for that bridi, and does not stand inside it.
  if node.is_terminal:
    for k in walk.firsts[node.at] ..< walk.firsts[node.at + 1]:
      walk.words[k] = if around.len > 0: around[^1] else: (-1, -1)
    return
  var (around, clauses, opener) = (around, clauses, opener)
  if node.stop.isNone:
    if node.rule == RULE_SENTENCE:
      if is_joined and around.len > 0:
        let whole = around.pop.bridi
        if walk.bridi[whole].part < 0: walk.bridi[whole].part = walk.bridi.len
      around.add (walk.bridi.len, -1)
      walk.bridi.add Bridi(
        described: if clauses.len > 0: clauses[^1] else: none(Slice[int]), part: -1
      )
    elif node.rule == RULE_BRIDI_TAIL and not node.children[0].isRule(RULE_JOINED) and
        around.len > 0:
      around[^1].tail = walk.count_tails
      inc walk.count_tails
    elif node.rule == RULE_SIMPLE:
      opener = node.first
      walk.keep(node, around, clauses)

  # Mark `soi`, and hide what stands around quotation from words inside it.
  let soi = walk.soi
  if node.isRule(RULE_FREE) and node.isOpening(Selmaho.Soi, walk.terminals):
    walk.soi = walk.firsts[node.first]
  if node.isOpening(Selmaho.Lu, walk.terminals):
    around.setLen 0
    clauses.setLen 0
    walk.soi = -1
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
  walk.soi = soi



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


func sumti(
  walk: Walk, places: seq[seq[Place]], pronoun: Pronoun, around: Around
): tuple[is_own: bool, bytes: Option[Slice[int]]] =
  ## Find sumti in place that pronoun names, in one bridi around it.
  ##   `is_own` tells that pronoun stands in that place itself, so bridi gives nothing.
  ##   Read tail that holds pronoun, since each one between `gi'e` has places of its own.
  ##     Pronoun before all of them, as in `vo'e klama ti gi'e citka ta`, takes first filled one.
  var bridi = around.bridi
  while walk.bridi[bridi].part >= 0: bridi = walk.bridi[bridi].part
  let filling = places[bridi].filterIt(
    it.position == pronoun.position and
      (around.tail < 0 or walk.words[it.head].tail == around.tail)
  )
  if filling.len == 0: return
  if filling.anyIt(it.head == filling[0].head and it.basis in BASES_CLAUSE):
    return (false, walk.bridi[bridi].described)
  let (first, last) = (filling[0].first, filling[0].last)
  if pronoun.soi in first + 1 .. last:  # Free modifier hangs from last word of sumti before it.
    return (false, some(walk.starts[first] ..< walk.finishes[pronoun.soi - 1]))
  if pronoun.word in first..last: return (true, none(Slice[int]))
  (false, some(walk.starts[first] ..< walk.finishes[last]))


func seenThrough(
  references: seq[Reference], numbers: Table[Slice[int], int], at: int, is_main: bool
): Option[Slice[int]] =
  ## Follow place of reference `at` from `vo'a` to `vo'a`, down to words that name something.
  ##   Give nothing where they come back to it, as in `vo'e prami vo'a` or `lo mamta be vo'e cu
  ##       prami vo'a`, since `vo'e` of both names itself.
  ##   `numbers` holds number of each `vo'a` among references, by its bytes.
  var number = at
  for _ in 0..numbers.len:
    let bytes =
      if is_main: references[number].antecedent_main
      else: references[number].antecedent
    if bytes.isNone or (number != at and references[at].pronoun.a in bytes.get): return
    if bytes.get notin numbers: return bytes
    number = numbers[bytes.get]


func referencesBridi*(
  trees: seq[Node], terminals: seq[TerminalNif], kinds: set[KindPronoun]
): seq[Reference] =
  ## Find each `vo'a` and `ke'a` of trees that caller asks for, beside sumti that it repeats.
  ##   Raise `ValueError` where grammar has no class of name of some leaf.
  if kinds * {KindPronoun.Reflexive, KindPronoun.Relativized} == {}: return
  var walk = Walk(kinds: kinds, terminals: terminals, soi: -1)
  for terminal in terminals:
    walk.firsts.add walk.starts.len
    for word in terminal.words:
      walk.starts.add word.start
      walk.finishes.add word.finish
  walk.firsts.add walk.starts.len
  walk.words.setLen walk.starts.len
  for tree in trees: walk.visit(tree, @[], @[], -1, is_joined = false)
  for pronoun in walk.pronouns.mitems:  # `soi` at end of text holds no bridi after it.
    pronoun.around.keepItIf(it.bridi < walk.bridi.len)

  # Sort places by bridi, so that each pronoun reads those of its own bridi alone.
  var places = newSeq[seq[Place]](walk.bridi.len)
  if walk.pronouns.anyIt(it.reference.kind == KindPronoun.Reflexive):
    var reading = terminals.reading
    for tree in trees:
      reading.tree = tree
      for place in reading.toPlaces:
        let bridi = walk.words[place.head].bridi
        if place.basis in BASES_BRIDI and bridi >= 0: places[bridi].add place

  # Give each `vo'a` its sumti by both rules, as place holds it.
  var numbers: Table[Slice[int], int]
  for pronoun in walk.pronouns:
    var reference = pronoun.reference
    if reference.kind == KindPronoun.Reflexive and pronoun.around.len > 0:
      for k in countdown(pronoun.around.high, 0):
        let found = walk.sumti(places, pronoun, pronoun.around[k])
        if found.is_own: continue
        reference.antecedent = found.bytes
        break
      reference.antecedent_main = walk.sumti(places, pronoun, pronoun.around[0]).bytes
      numbers[reference.pronoun] = result.len
    result.add reference

  # See through place that holds other `vo'a`, down to words that name something.
  let held = result
  for k in 0 ..< result.len:
    result[k].antecedent = held.seenThrough(numbers, k, is_main = false)
    result[k].antecedent_main = held.seenThrough(numbers, k, is_main = true)
