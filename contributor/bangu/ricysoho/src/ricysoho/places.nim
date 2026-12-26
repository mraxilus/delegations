## facki lo stuzi poi ro sumti cu zvati ke'a ne'i lo selbri to `D1 b` pe `#1172` toi
##   .i pa stuzi cu du lo namcu pe pa sumti be pa brivla ja'i lo liste
##
##   |---------------|-----------------------------------------------------------------------------|
##   | lo cmene      | lo smuni                                                                    |
##   |---------------|-----------------------------------------------------------------------------|
##   | `Basis`       | lo krinu be lo nu pa sumti cu zvati pa stuzi                                |
##   | `Converted`   | pa brivla .e ro cmavo be `SE` poi galfi le stuzi be ke'a                    |
##   | `Place`       | pa sumti .e pa stuzi poi le sumti cu zvati ke'a                             |
##   | `toConverted` | ro brivla poi lo cmavo be `SE` cu galfi ke'a ne'i lo se tcidu               |
##   | `toPlace`     | le stuzi pe le brivla poi pa stuzi pe le selbri cu mintu ke'a               |
##   | `toPlaces`    | ro stuzi poi lo sumti pe lo se tcidu cu zvati ke'a                          |
##   |---------------|-----------------------------------------------------------------------------|
##
## ni'o lo sumti poi na se tcita cu zvati lo stuzi ja'i le porsi to `CLL 9.2` toi
##   .i va'o lo nu no sumti cu zvati le pamoi stuzi ca lo nu le selbri cu se tcidu kei le pamoi
##       stuzi cu kunti to `CLL 9.2` toi
##   .i lo cmavo be `FA` cu cusku le stuzi pe le sumti poi le cmavo cu lidne ke'a to `CLL 9.3` toi
##   .i ba bo lo sumti poi na se tcita cu zvati lo bavla'i stuzi poi kunti to `CLL 9.3` toi
##   .i zo fi'a cu preti lo stuzi gi'e cusku no stuzi
##   .i lo cmavo be `FA` jo'u zo ku cu rinka lo nu le stuzi cu kunti
##   .i lo sumti poi pa drata tcita cu lidne ke'a cu zvati no stuzi
##
## ni'o le stuzi pe pa tanru cu stuzi le romoi pagbu to `CLL 5.7` toi
##   .i ku'i va'o lo nu zo co zvati kei le pamoi pagbu cu ponse le stuzi to `CLL 5.8` toi
##   .i ji'a lo sumti poi le selbri cu purla'i ke'a cu zvati lo stuzi pe le seltau gi'e cfari le
##       remoi stuzi to `CLL 5.8` toi
##   .i lo cmavo be `SE` cu galfi lo porsi be lo stuzi pe le bavla'i pagbu po'o to `CLL 9.4` toi
##   .i se ki'u bo `place` cu stuzi le brivla ja'i lo liste
##   .ije `position` cu stuzi le selbri
##   .i lo selbri poi lo cmavo be `JA` cu jorne cu ponse lo stuzi pe ro pagbu
##   .i lo selbri poi lo cmavo be `JAI` cu galfi cu ponse no stuzi ne'i le vi datnyvei
##
## ni'o lo sumti poi zo be .a zo bei cu jorne ke'a pa pagbu cu zvati lo stuzi pe le pagbu
##   .i le pamoi be le sumti cu zvati le remoi stuzi to `CLL 5.7` toi
##   .i lo sumti poi pa cmavo be `LE` cu krasi ke'a cu zvati le pamoi stuzi pe le selbri pe vo'a to
##       `CLL 9.4` toi
##   .i ku'i lo sumti poi skicu lo selcmi cu zvati no stuzi to `CLL 6.4` toi
##   .i zo ke'a cu sinxa le sumti poi le jufra cu skicu ke'a to `CLL 8.1` toi
##   .i va'o lo nu ge no zo ke'a cu zvati le jufra gi le pamoi stuzi cu kunti kei le sumti cu
##       zvati le pamoi stuzi to `CLL 8.1` toi
##   .i zo ke'a poi zvati pa nenri jufra cu sinxa lo drata sumti to `CLL 8.10` toi
##   .i lo sumti poi purla'i lo selbri pe lo jorne bridi cu zvati lo stuzi pe ro le selbri to
##       `CLL 14.9` .e `CLL 14.10` toi
##   .i lo sumti pe `tail-terms` poi lidne no selbri cu go'i ji'a

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ./[dictionary, grammar, prose, selmaho]


type  # lo klesi pe lo stuzi
  Basis* {.pure.} = enum  ## lo krinu be lo nu pa sumti cu zvati pa stuzi
    Order  ## le porsi be lo sumti to `CLL 9.2` toi
    Tag  ## pa cmavo be `FA` poi lidne le sumti to `CLL 9.3` toi
    Linked  ## zo be .a zo bei poi jorne le sumti pa pagbu to `CLL 5.7` toi
    Description  ## pa cmavo be `LE` poi krasi le sumti to `CLL 9.4` toi
    Clause  ## zo ke'a pe pa jufra poi skicu le sumti to `CLL 8.1` toi
    Presumed  ## pa jufra poi skicu le sumti gi'e vasru no zo ke'a to `CLL 8.1` toi

  Place* = object  ## pa sumti .e pa stuzi poi le sumti cu zvati ke'a
    first*: int  ## lo stuna'u pe le pamoi valsi pe le sumti ne'i `occurrences`
    last*: int  ## lo stuna'u pe le romoi valsi pe le sumti ne'i `occurrences`
    head*: int
      ## lo stuna'u pe le pamoi valsi pe le pagbu poi ponse le stuzi
      ##   .i le stuna'u cu zvati `occurrences`
    place*: int  ## lo namcu pe le stuzi pe le brivla ja'i lo liste
    position*: int  ## lo namcu pe le stuzi pe le selbri poi lo cmavo be `SE` cu galfi ke'a
    unit*: tuple[first, last: int]
      ## le pamoi valsi .e le romoi valsi pe le pagbu poi `position` cu stuzi ke'a
      ##   .i le pagbu cu vasru le brivla .e ro cmavo be `SE` poi galfi ke'a
    basis*: Basis

  Converted* = object  ## pa brivla .e ro cmavo be `SE` poi galfi le stuzi be ke'a to `CLL 9.4` toi
    first*: int  ## lo stuna'u pe le bartu cmavo be `SE` ne'i `occurrences`
    head*: int  ## lo stuna'u pe le brivla ne'i `occurrences`
    conversions*: seq[int]
      ## lo stuzi poi lo cmavo be `SE` cu galfi ke'a .e le pamoi stuzi
      ##   .i lo bartu cu pamoi

  Span = tuple[first, last: int]  ## le pamoi valsi .e le romoi valsi pe pa sumti

  Head = object  ## pa pagbu poi ponse lo stuzi
    word: int  ## lo stuna'u pe le pamoi valsi pe le pagbu ne'i `occurrences`
    conversions: seq[int]
      ## lo stuzi poi lo cmavo be `SE` cu galfi ke'a .e le pamoi stuzi
      ##   .i lo bartu cu pamoi
    unit: Span  ## le valsi pe le pagbu .e ro cmavo be `SE` poi galfi ke'a

  Term = object  ## pa sumti poi zvati pa stuzi pe pa selbri
    span: Span
    position: int
    basis: Basis

  Part {.pure.} = enum  ## le pagbu be pa selbri poi lo sumti cu zvati lo stuzi be ke'a
    Whole  ## le selbri poi na vasru zo co
    Tertau
      ## le tertau pe pa selbri poi vasru zo co
      ##   .i lo sumti poi purla'i le selbri po'o cu zvati lo stuzi pe le tertau
    Seltau
      ## le seltau pe pa selbri poi vasru zo co
      ##   .i lo sumti poi le selbri cu purla'i ke'a po'o cu zvati lo stuzi pe le seltau

  State = object  ## lo sumti pe pa bridi ca lo nu tcidu
    heads: seq[Head]
    next: int  ## le stuzi poi le bavla'i sumti poi na se tcita cu zvati ke'a
    terms: seq[Term]
    empty: seq[int]  ## lo stuzi poi lo cmavo be `FA` jo'u zo ku cu kunti ke'a
    part: Part


const  # lo stodi pe lo stuzi
  CONVERSIONS = ["se", "te", "ve", "xe"]
    ## lo cmavo be `SE` ta'i lo porsi
    ##   .i lo ny moi be le cmavo cu rinka lo nu le pamoi stuzi .e le stuzi pe li ny su'i re cu
    ##       simxu lo ka basti to `CLL 9.4` toi
  TAGS = ["fa", "fe", "fi", "fo", "fu"]
    ## lo cmavo be `FA` ta'i lo porsi
    ##   .i lo ny moi be le cmavo cu cusku le stuzi pe li ny boi to `CLL 9.3` toi
  SETS = ["le'i", "lo'i"]
    ## lo cmavo be `LE` poi krasi pa sumti poi skicu lo selcmi
    ##   .i lo selcmi cu na ponse le ckaji be lo cmima to `CLL 6.4` toi
  RULES_SUMTI = ["sumti", "sumti-1", "sumti-2", "sumti-3", "sumti-4", "sumti-5", "sumti-6"]
    ## lo javni pe lo sumti to `CLL 21.1` toi


func first(reading: ReadingMarked, node: Node): int =
  ## le stuna'u pe le pamoi valsi pe `node`
  ##   .i va'o lo nu `node` cu vasru no valsi kei le stuna'u cu du `int.high`
  if node.is_terminal: return reading.units[node.at].words[0]
  result = int.high
  for k in 0 ..< node.children.len:
    result = reading.first(node.children[k])
    if result < int.high: return


func last(reading: ReadingMarked, node: Node): int =
  ## le stuna'u pe le romoi valsi pe `node`
  ##   .i va'o lo nu `node` cu vasru no valsi kei le stuna'u cu du li ni'u 1
  if node.is_terminal: return reading.units[node.at].words[^1]
  result = -1
  for k in countdown(node.children.high, 0):
    result = reading.last(node.children[k])
    if result >= 0: return


func span(reading: ReadingMarked, node: Node): Span = (reading.first(node), reading.last(node))
  ## le pamoi valsi .e le romoi valsi pe `node`
  ##   .i ro panzi cu porsi ja'i lo valsi to `suites/test_grammar.nim` toi
  ##   .i se ki'u bo le re korbi po'o be le tricu cu se tcidu


func isSelmaho(reading: ReadingMarked, node: Node, selmaho: Selmaho): bool =
  ## jdice lo du'u xu kau `node` genvla be `selmaho`
  node.is_terminal and reading.units[node.at].is_read and
      reading.units[node.at].terminal == selmaho.toTerminal


func text(reading: ReadingMarked, node: Node): string =
  ## le lerfu pe le pamoi valsi pe `node`
  reading.occurrences[reading.first(node)].text


func isNamed(node: Node, rules: openArray[string]): bool =
  ## jdice lo du'u xu kau `node` jgena poi pa javni pe `rules` cu cmene ke'a
  not node.is_terminal and node.rule in rules


func picked(node: Node, rules: openArray[string], is_last: bool): seq[int] =
  ## lo stuna'u pe le pamoi .a le romoi panzi poi pa javni pe `rules` cu cmene ke'a
  node.walkChildren(i, child):
    if child.isNamed(rules):
      if is_last: result = @[i] elif result.len == 0: result = @[i]


func heads(reading: ReadingMarked, node: Node, conversions: seq[int],
    outer: Span = (-1, -1)): seq[Head] =
  ## ro pagbu poi ponse le stuzi pe `node` to `CLL 5.7` .e `CLL 5.8` toi
  ##   .i lo selbri poi lo cmavo be `JA` cu jorne cu ponse lo stuzi pe ro pagbu
  ##   .i lo selbri poi lo cmavo be `JAI` cu galfi cu ponse no pagbu
  if node.is_terminal or node.stop.isSome: return
  var kids: seq[int]
  case node.rule
  of "selbri": kids = node.picked(["selbri-1"], false)
  of "selbri-1": kids = node.picked(["selbri-2", "selbri"], false)
  of "selbri-2": kids = node.picked(["selbri-3"], false)
  of "selbri-3": kids = node.picked(["selbri-4"], true)
  of "selbri-4":
    node.walkChildren(i, child):
      if child.isNamed(["selbri-5", "selbri-3"]): kids.add i
  of "selbri-5": kids = node.picked(["selbri-6", "selbri-5"], true)
  of "selbri-6":
    if node.picked(["guhek"], false).len > 0:
      node.walkChildren(i, child):
        if child.isNamed(["selbri", "selbri-6"]): kids.add i
    else:
      kids = node.picked(["tanru-unit", "selbri-6"], true)
  of "tanru-unit": kids = node.picked(["tanru-unit-1"], false)
  of "tanru-unit-1": kids = node.picked(["tanru-unit-2"], false)
  of "tanru-unit-2":
    let first = node.children[0]
    if reading.isSelmaho(first, Selmaho.Se):
      let conversion = CONVERSIONS.find(reading.text(first)) + 2
      for i in node.picked(["tanru-unit-2"], false):
        let unit = if conversions.len == 0: reading.span(node) else: outer
        result.add reading.heads(node.children[i], conversions & conversion, unit)
      return
    if reading.isSelmaho(first, Selmaho.Jai): return
    if reading.isSelmaho(first, Selmaho.Ke): kids = node.picked(["selbri-3"], false)
    elif reading.isSelmaho(first, Selmaho.Nahe): kids = node.picked(["tanru-unit-2"], false)
    else:
      let unit = if conversions.len == 0: reading.span(node) else: outer
      return @[Head(word: reading.span(node).first, conversions: conversions, unit: unit)]
  else: return
  for i in kids: result.add reading.heads(node.children[i], conversions, outer)


func toPlace*(position: int, conversions: seq[int]): int =
  ## le stuzi pe le brivla ja'i lo liste poi `position` pe le selbri cu mintu ke'a
  ##   .i `conversions` cu du lo stuzi poi lo cmavo be `SE` cu galfi ke'a
  ##   .i le bartu cmavo be `SE` cu galfi pu le drata to `CLL 9.4` toi
  result = position
  for conversion in conversions:
    if result == 1: result = conversion elif result == conversion: result = 1


func isFilled(state: State, position: int): bool =
  ## jdice lo du'u xu kau pa sumti cu zvati `position`
  if position in state.empty: return true
  for term in state.terms:
    if term.position == position: return true


func filled(state: var State, reading: ReadingMarked, term: Node, basis: Basis) =
  ## jmina le sumti pe `term` `state` va'o lo nu le sumti cu zvati pa stuzi
  ##   .i lo sumti poi pa tcita poi na cmavo be `FA` cu lidne ke'a cu zvati no stuzi
  ##   .i lo cmavo be `FA` jo'u zo ku cu rinka lo nu le stuzi cu kunti
  ##   .i ba bo lo sumti poi na se tcita cu zvati lo bavla'i stuzi to `CLL 9.3` toi
  if term.stop.isSome: return
  var (tag, sumti) = (-1, -1)
  term.walkChildren(i, child):
    if reading.isSelmaho(child, Selmaho.Fa): tag = TAGS.find(reading.text(child)) + 1
    elif child.isNamed(["tag"]): return
    elif child.isNamed(["sumti"]): sumti = i
  if tag > 0 and sumti < 0:
    state.empty.add tag
    state.next = tag + 1
    while state.isFilled(state.next): inc state.next
  if sumti < 0 or tag == 0: return
  let
    position = if tag > 0: tag else: state.next
    shown = if tag > 0 and basis == Basis.Order: Basis.Tag else: basis
  state.terms.add Term(span: reading.span(term.children[sumti]), position: position, basis: shown)
  state.next = position + 1
  while state.isFilled(state.next): inc state.next


func filledAll(state: var State, reading: ReadingMarked, node: Node, basis: Basis) =
  ## jmina ro sumti pe `node` `state`
  ##   .i ro pagbu be pa porsi poi zo pe'e jorne ke'a cu cfari le stuzi pe le pamoi to `CLL 14.11`
  ##       toi
  if node.is_terminal or node.stop.isSome: return
  case node.rule
  of "term": state.filled(reading, node, basis)
  of "terms-1":
    var (after, is_first) = (state, true)
    node.walkChildren(k, child):
      if not child.isNamed(["terms-2"]): continue
      var part = state
      part.filledAll(reading, child, basis)
      if is_first: after = part
      is_first = false
    state = after
  of "terms", "tail-terms", "terms-2", "linkargs", "links":
    node.walkChildren(k, child):
      if child.isNamed(["terms", "terms-1", "terms-2", "term", "links"]):
        state.filledAll(reading, child, basis)
  else: discard


func isKeha(reading: ReadingMarked, span: Span): bool =
  ## jdice lo du'u xu kau `span` du zo ke'a po'o
  span.first == span.last and reading.occurrences[span.first].text == "ke'a"


func added(places: var seq[Place], reading: ReadingMarked, state: State, keha: Option[Span]) =
  ## jmina ro sumti pe `state` `places` ta'i lo stuzi pe ro pagbu
  ##   .i va'o lo nu pa sumti cu du zo ke'a kei le sumti poi le jufra cu skicu ke'a cu zvati le
  ##       stuzi ji'a
  for term in state.terms:
    for head in state.heads:
      let place = term.position.toPlace(head.conversions)
      places.add Place(first: term.span.first, last: term.span.last, head: head.word, place: place,
          position: term.position, unit: head.unit, basis: term.basis)
      if keha.isSome and reading.isKeha(term.span):
        places.add Place(first: keha.get.first, last: keha.get.last, head: head.word,
            place: place, position: term.position, unit: head.unit, basis: Basis.Clause)


func seltau(reading: ReadingMarked, node: Node): Option[seq[Head]] =
  ## ro pagbu poi ponse le stuzi pe le seltau va'o lo nu zo co zvati `node` to `CLL 5.8` toi
  if node.is_terminal or node.stop.isSome: return
  case node.rule
  of "selbri":
    for i in node.picked(["selbri-1"], false): return reading.seltau(node.children[i])
  of "selbri-1":
    for i in node.picked(["selbri-2", "selbri"], false): return reading.seltau(node.children[i])
  of "selbri-2":
    node.walkChildren(k, child):
      if reading.isSelmaho(child, Selmaho.Co):
        for i in node.picked(["selbri-2"], true):
          return some(reading.heads(node.children[i], @[]))
  else: discard


func sentenceLeaves(reading: ReadingMarked, node: Node, state: State): seq[State]


func leaves(reading: ReadingMarked, node: Node, state: State): seq[State] =
  ## ro selbri pe `node` .e lo sumti pe ri
  ##   .i lo sumti pe `tail-terms` poi zvati lo jbini be lo selbri cu zvati lo stuzi pe ro lo
  ##       selbri poi purla'i ke'a to `CLL 14.9` .e `CLL 14.10` toi
  ##   .i va'o lo nu zo co zvati kei lo sumti poi le selbri purla'i cu zvati lo stuzi pe le seltau
  ##       gi'e cfari le remoi stuzi to `CLL 5.8` toi
  if node.is_terminal or node.stop.isSome: return
  let selbri = if node.rule == "bridi-tail-3": node.picked(["selbri"], false) else: @[]
  if selbri.len > 0:
    var leaf = state
    leaf.heads = reading.heads(node.children[selbri[0]], @[])
    if leaf.next == 1:
      leaf.next = 2
      while leaf.isFilled(leaf.next): inc leaf.next
    let inverted = reading.seltau(node.children[selbri[0]])
    var tail = leaf
    if inverted.isSome:
      leaf.part = Part.Tertau
      tail = State(heads: inverted.get, next: 2, part: Part.Seltau)
    for i in node.picked(["tail-terms"], false):
      tail.filledAll(reading, node.children[i], Basis.Order)
    return if inverted.isSome: @[leaf, tail] else: @[tail]
  node.walkChildren(k, child):
    if child.is_terminal: continue
    if child.rule.startsWith("bridi-tail") or child.rule == "gek-sentence":
      result.add reading.leaves(child, state)
    elif child.rule == "subsentence": result.add reading.sentenceLeaves(child, state)
    elif child.rule == "tail-terms":
      for leaf in result.mitems:
        if leaf.part != Part.Tertau: leaf.filledAll(reading, child, Basis.Order)


func sentenceLeaves(reading: ReadingMarked, node: Node, state: State): seq[State] =
  ## ro selbri pe `node` .e lo sumti pe ri
  ##   .i lo sumti poi purla'i lo selbri pe `node` cu jmina `state`
  if node.is_terminal or node.stop.isSome: return
  if node.rule == "subsentence":
    for i in node.picked(["subsentence", "sentence"], true):
      return reading.sentenceLeaves(node.children[i], state)
    return
  var inner = state
  for i in node.picked(["terms"], false):
    inner.filledAll(reading, node.children[i], Basis.Order)
  for i in node.picked(["bridi-tail"], false): result.add reading.leaves(node.children[i], inner)


func bridi(places: var seq[Place], reading: ReadingMarked, sentence: Node,
    keha, clause: Option[Span]) =
  ## jmina ro stuzi pe `sentence` `places`
  ##   .i va'o lo nu `clause` du pa sumti kei le sumti cu zvati le pamoi stuzi poi kunti
  for leaf in reading.sentenceLeaves(sentence, State(next: 1)):
    places.added(reading, leaf, keha)
    if clause.isNone or leaf.part == Part.Seltau or leaf.isFilled(1): continue
    for head in leaf.heads:
      places.add Place(first: clause.get.first, last: clause.get.last, head: head.word,
          place: toPlace(1, head.conversions), position: 1, unit: head.unit, basis: Basis.Presumed)


func linked(places: var seq[Place], reading: ReadingMarked, unit: Node, keha: Option[Span]) =
  ## jmina ro sumti poi zo be .a zo bei cu jorne ke'a `unit` to `CLL 5.7` toi
  let linkargs = unit.picked(["linkargs"], false)
  if linkargs.len == 0: return
  var state = State(next: 2)
  for i in unit.picked(["tanru-unit-2"], false):
    state.heads = reading.heads(unit.children[i], @[])
  state.filledAll(reading, unit.children[linkargs[0]], Basis.Linked)
  places.added(reading, state, keha)


func describedBy(places: var seq[Place], reading: ReadingMarked, span: Span, holder: Node) =
  ## jmina le pamoi stuzi pe le selbri pe `holder` `places` ta'i le sumti pe `span`
  for i in holder.picked(["selbri"], false):
    for head in reading.heads(holder.children[i], @[]):
      places.add Place(first: span.first, last: span.last, head: head.word,
          place: toPlace(1, head.conversions), position: 1, unit: head.unit,
          basis: Basis.Description)


func described(places: var seq[Place], reading: ReadingMarked, sumti: Node) =
  ## jmina le pamoi stuzi pe le selbri pe `sumti` `places` va'o lo nu `sumti` cu skicu
  ##   .i lo cmavo be `LE` .a pa klani cu krasi lo sumti poi skicu to `CLL 9.4` toi
  ##   .i lo sumti poi skicu lo selcmi cu zvati no stuzi to `CLL 6.4` toi
  let span = reading.span(sumti)
  if sumti.rule == "sumti-5":
    if sumti.picked(["quantifier"], false).len > 0: places.describedBy(reading, span, sumti)
    return
  if not reading.isSelmaho(sumti.children[0], Selmaho.Le) or
      reading.text(sumti.children[0]) in SETS:
    return
  for i in sumti.picked(["sumti-tail"], false):
    for j in sumti.children[i].picked(["sumti-tail-1"], false):
      places.describedBy(reading, span, sumti.children[i].children[j])


func isOutward(reading: ReadingMarked, at: int): bool =
  ## jdice lo du'u xu kau zo ke'a poi zvati `at` cu sinxa lo sumti pe pa bartu jufra
  ##   .i lo namcu poi zo xi cu lidne ke'a gi'e na du li 1 cu cusku di'u to `CLL 8.10` toi
  template word(k: int): untyped = reading.occurrences[k].text
  let is_numbered = at + 2 < reading.occurrences.len and word(at + 1) == "xi"
  is_numbered and (word(at + 2) != "pa" or
      at + 3 < reading.occurrences.len and word(at + 3).selmaho == some(Selmaho.Pa))


func isHoldingKeha(reading: ReadingMarked, node: Node): bool =
  ## jdice lo du'u xu kau zo ke'a zvati `node`
  ##   .i lo jufra poi zvati ri gi'e skicu pa drata sumti cu na se cipra to `CLL 8.10` toi
  ##   .i ki'u bo zo ke'a ne'i ri cu sinxa le drata sumti
  ##   .i lu ke'a xi re li'u ne'i ri cu sinxa le vi sumti gi'e cusku no stuzi pe le vi jufra
  if node.is_terminal:
    for at in reading.units[node.at].words:
      if reading.occurrences[at].text == "ke'a" and not reading.isOutward(at): return true
    return false
  node.walkChildren(k, child):
    let is_other = child.isNamed(["relative-clause"]) and
        child.picked(["subsentence"], false).len > 0
    if not is_other and reading.isHoldingKeha(child): return true


func visited(places: var seq[Place], reading: ReadingMarked, node: Node, sumti: Span,
    keha, clause: Option[Span], is_inner: bool) =
  ## jmina ro stuzi pe `node` .e ro jgena poi `node` vasru ke'a `places`
  ##   .i `sumti` du le sumti poi traji lo ka cmalu gi'e vasru `node`
  ##   .i `keha` du le sumti poi zo ke'a sinxa ke'a
  ##   .i `clause` du le sumti poi le bavla'i jufra cu skicu ke'a gi'e vasru no zo ke'a
  ##   .i `is_inner` jetnu va'o lo nu `node` cu pagbu pa `gek-sentence`
  ##   .i le bridi poi vasru `node` cu facki ro stuzi pe `node` to `CLL 14.10` toi
  if node.is_terminal: return
  var (sumti, keha, clause) = (sumti, keha, clause)
  if node.stop.isNone:
    case node.rule
    of "sentence":
      if not is_inner: places.bridi(reading, node, keha, clause)
      clause = none(Span)
    of "tanru-unit-1": places.linked(reading, node, keha)
    of "sumti-5", "sumti-6": places.described(reading, node)
    of "relative-clause":
      if node.picked(["subsentence"], false).len > 0:
        keha = some(sumti)
        clause = if reading.isHoldingKeha(node): none(Span) else: some(sumti)
    else: discard
  if node.rule in RULES_SUMTI: sumti = reading.span(node)
  node.walkChildren(k, child):
    let
      is_sentence = child.isNamed(["subsentence", "sentence"])
      passed = if is_sentence: clause else: none(Span)
      is_part = is_sentence and (node.rule == "gek-sentence" or
          is_inner and node.rule == "subsentence")
    places.visited(reading, child, sumti, keha, passed, is_part)


func toPlaces*(reading: ReadingMarked): seq[Place] =
  ## ro stuzi poi lo sumti pe `reading` cu zvati ke'a
  ##   .i lo jgena poi le gerna cu sisti bu'u ke'a cu ponse no stuzi
  ##   .i ku'i lo jgena poi ri vasru ke'a cu ponse lo stuzi
  result.visited(reading, reading.tree, (-1, -1), none(Span), none(Span), false)


func convertedAll(converted: var seq[Converted], reading: ReadingMarked, node: Node) =
  ## jmina ro brivla poi pa cmavo be `SE` ne'i `node` cu galfi ke'a `converted`
  ##   .i le bartu cmavo be `SE` cu se tcidu pu ro drata gi'e jmina ro le drata
  ##   .i se ki'u bo pa brivla cu se jmina pa roi po'o
  if node.is_terminal: return
  if node.rule == "tanru-unit-2" and reading.isSelmaho(node.children[0], Selmaho.Se):
    for head in reading.heads(node, @[]):
      if converted.allIt(it.head != head.word):
        converted.add Converted(first: head.unit.first, head: head.word,
            conversions: head.conversions)
  for k in 0 ..< node.children.len: converted.convertedAll(reading, node.children[k])


func toConverted*(reading: ReadingMarked): seq[Converted] =
  ## ro brivla poi lo cmavo be `SE` cu galfi le stuzi be ke'a ne'i `reading` to `CLL 9.4` toi
  ##   .i pa cmavo be `SE` poi lidne pa seltau cu galfi le seltau po'o to `CLL 5.7` toi
  result.convertedAll(reading, reading.tree)
