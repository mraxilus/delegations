## Hold laws of search for antecedents, over texts that no example of CLL covers.
##   `referencesSlow` states count of CLL 7.6 as sentence of book does, with no list kept.
##     It takes each sumti of whole text for each `ri`, so its time grows with square of text.
##     It reads nodes of NIF, where library reads tree with each chain of rules rebuilt.
##     So library and it share rules of count, and neither walk nor form of tree.
##     Fault in reading of CLL that both share passes here; `test_antecedents.nim` holds that.
##   Texts are corpora of `ricysoho`, its records, and random texts from seed.
##     Corpora hold few `ri`, so each one runs also with pro-sumti turned into `ri`.
##   Random texts close each construct with its terminator, so grammar reads each one.
##     Not covered: elided terminators there, which corpora hold.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, os, random, sequtils, strutils, tables, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/[corpora, reader_prose]
import ../../src/rickuhi


const  #  Bound corpora and random texts.
  SEED = 0
  TEXTS_RANDOM = 100  ## Count random texts of each law.
  COUNT_REFERENCES_LEAST = 2000  ## Require as many `ri` in corpora, turned ones among them.
  COUNT_REPEATS_LEAST = 1000  ## Require as many `ri` that repeat sumti, of those.
  COUNT_USES_LEAST = 90  ## Require as many `ri` that writers wrote; run gave 99.
  COUNT_ANSWERS_LEAST = 50  ## Require as many random texts whose law compares sumti, not nothing.
  COUNT_TOPICS_LEAST = 15  ## Require as many random texts where speech differs; run gave 21.
  RECORDS = ["GLOSSARY.md", "PROVENANCE.md", "README.md"]
  DIRECTORY_PARSER = currentSourcePath().parentDir.parentDir.parentDir /
      "dependencies/ricysoho/contributor/bangu/ricysoho"



#[ Slow Reference ]#

type  #  Define what reference reads from NIF before it counts.
  Sumti = object  ## Define one sumti of text, and one `ri` among them.
    span: Slice[int]
    room: Slice[int]  ## Bound innermost quotation around it, or text.
    depth: int  ## Count nodes above, which parts two sumti that begin together.
    is_ri: bool
    is_counted: bool
    back: int  ## Count sumti that `ri` counts back; zero where subscript is no plain number.
    pronoun: Slice[int]

  Layout = object  ## Define sumti and leaves of whole text.
    sumti: seq[Sumti]
    leaves: seq[tuple[node: NodeNif, room: Slice[int]]]


func isLeaf(node: NodeNif): bool =
  ## Test whether node holds words, and no node.
  node.children.len > 0 and node.children[^1].kind == KindNif.Literal


func words(node: NodeNif): seq[tuple[span: Slice[int], text: string]] =
  ## List words of leaf, spelled as lists do.
  for k, child in node.children:
    if child.kind != KindNif.Literal: continue
    result.add (
      node.children[k - 2].number ..< node.children[k - 1].number,
      child.text.replace('h', '\'')
    )


func span(node: NodeNif): Slice[int] =
  ## Bound bytes of node, from its first word to its last.
  if node.isLeaf: return node.words[0].span.a .. node.words[^1].span.b
  result = int.high .. 0
  for child in node.children:
    if child.kind != KindNif.Compound: continue
    let inner = child.span
    result = min(result.a, inner.a) .. max(result.b, inner.b)


func rules(node: NodeNif): seq[string] =
  ## List each rule that node stands for, top first; none for leaf and for mark of error.
  if node.kind != KindNif.Compound or node.isLeaf or node.text == TAG_ERROR: return
  let rule = node.text.replace('_', '-')
  if node.children.len == 0 or node.children[0].kind != KindNif.Number: return @[rule]
  LUT_CHAIN_BY_ENDS[(node.children[0].number, LUT_NUMBER_BY_RULE[rule])].mapIt(it.rule)


func isSumti(node: NodeNif): bool = node.rules.anyIt(it.startsWith("sumti") and "tail" notin it)
  ## Test whether node stands for some rule of sumti.


func back(node: NodeNif): int =
  ## Read subscript of `ri` as number that its digits write, or as one where it has none.
  for child in node.children:
    if child.text != "free" or child.children[0].text != "XI": continue
    var digits = ""
    for number in child.children:
      if number.text != "number": continue
      for leaf in number.children:
        let digit = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"].find(
          leaf.words[^1].text
        )
        if digit >= 0: digits.add $digit
        elif leaf.words[^1].text.allCharsInSet({'0'..'9'}): digits.add leaf.words[^1].text
        else: return 0
    return (if digits.len == 0: 0 else: digits.parseInt)
  1


func collect(layout: var Layout; node: NodeNif, room: Slice[int], depth = 0, is_core = false) =
  ## List each sumti and leaf under node, with quotation that holds it.
  if node.kind != KindNif.Compound: return
  if node.isLeaf:
    layout.leaves.add (node, room)
    return
  let rules = node.rules
  if node.isSumti:
    let
      core = node.children.filterIt(it.kind == KindNif.Compound)[0]
      is_letters = "lerfu-string" in rules or "lerfu-string" in core.rules
      is_pro = rules[^1] == "sumti-6" and core.text == "KOhA"
      pros = (if is_pro: core.words.filterIt(it.text.selmaho == some(Selmaho.Koha)) else: @[])
    layout.sumti.add Sumti(
      span: node.span,
      room: room,
      depth: depth,
      is_ri: is_pro and pros[0].text == "ri",
      is_counted: not is_core and not is_letters and
        (not is_pro or pros[0].text in ["ri", "ti", "ta", "tu"]),
      back: node.back,
      pronoun: (if is_pro: pros[0].span else: 0 .. 0)
    )
  let is_extending = rules.len > 0 and rules[^1] != "sumti-6" and node.isSumti and
    node.children.countIt(it.isSumti) == 1

  # List possessor with its relative clause, which rule 111 puts under no node of their own.
  let is_possessor = "sumti-tail" in rules and node.children.len > 1 and
    node.children[0].isSumti and "relative-clauses" in node.children[1].rules
  if is_possessor:
    layout.sumti.add Sumti(
      span: node.children[0].span.a .. node.children[1].span.b,
      room: room,
      depth: depth,
      is_counted: true
    )

  # List what node holds, core of sumti marked as such.
  var room_inner = room
  for k, child in node.children:
    if child.text == "LIhU": room_inner = room
    if child.text == "LU": room_inner = child.span.b + 1 .. node.span.b
    layout.collect(child, room_inner, depth + 1, is_extending or (is_possessor and k == 0))


func opening(layout: Layout, ri: Sumti): int =
  ## Find byte of last word that cancels sumti before `ri`; -1 where none does.
  ##   Read leaves back from `ri`, so that each `no'i` pairs with nearest `ni'o` before it.
  func isTopic(k: int, word: string): bool =
    ## Test whether leaf opens topic with word.
    k >= 0 and layout.leaves[k].node.text == "NIhO" and
      layout.leaves[k].node.words.anyIt(it.text == word)

  var count_resumed = 0
  for k in countdown(layout.leaves.high, 0):
    let
      (leaf, room) = layout.leaves[k]
      words = leaf.words.mapIt(it.text)
      is_quoting = leaf.text in ["BU", "LOhU", "ZEI", "ZO", "ZOI"]
      is_dropping = (if is_quoting: words.len > 2 and words[^1] == "da'o" else: "da'o" in words)
    if room != ri.room or leaf.span.a >= ri.pronoun.a or leaf.text == TAG_UNREAD: continue
    if is_dropping: return leaf.span.a
    if k.isTopic("no'i"): inc count_resumed
    elif k.isTopic("ni'o") and count_resumed > 0: dec count_resumed
    elif k.isTopic("ni'o") and isTopic(k - 1, "ni'o"): return leaf.span.a
  -1


func referencesSlow(nif: string): seq[Reference] =
  ## Find antecedent of each `ri` as 7.6 states it, over each sumti of text.
  var layout: Layout
  for node in nif.readModule:
    if not node.text.startsWith("."): layout.collect(node, 0 .. int.high)

  # Take sumti that begins last of those complete, as often as subscript says.
  #   `ri` before this one has its answer already, so this one takes that answer.
  var answers: Table[int, Option[Slice[int]]]
  for ri in layout.sumti:
    if not ri.is_ri: continue
    let opening = layout.opening(ri)
    var reached: seq[Sumti]
    for one in layout.sumti:
      let
        is_complete = one.span.b < ri.pronoun.a
        is_inside = one.span.a >= ri.room.a
      if one.is_counted and is_complete and is_inside and one.span.a > opening: reached.add one
    reached.sort(
      func (a, b: Sumti): int = cmp((a.span.a, a.depth), (b.span.a, b.depth)), Descending
    )
    answers[ri.pronoun.a] = none(Slice[int])
    if ri.back in 1 .. reached.len:
      let last = reached[ri.back - 1]
      answers[ri.pronoun.a] = (if last.is_ri: answers[last.pronoun.a] else: some(last.span))
    result.add Reference(pronoun: ri.pronoun, antecedent: answers[ri.pronoun.a])



#[ Texts ]#

proc sentence(depth: int): string


proc sumti(depth: int): string =
  ## Draw random sumti, closed by its terminators, with sumti inside it down to depth.
  const plain = [
    "ri", "ri", "ri", "ri xi re", "ri xi ci", "ri xi ro", "mi", "ti", "ko'a", "zo'e", "la .alis.",
    "le gerku ku", "re le gerku ku", "ci mlatu ku", "re ri", "zo ri", "lo'u ri le'u", "li pa lo'o",
    ".abu boi", "la'o gy. ri .gy.", "la .alis. da'o", "zo da'o", "zo ri da'o", "da'o bu boi",
    "lo'u da'o le'u", "zoi gy. da'o .gy.", "la'o gy. da'o .gy.", "le da'o zei gerku ku",
  ]  #  List sumti that hold no other.
  if depth == 0 or rand(1.0) < 0.4: return plain.sample
  let (inner, other) = (sumti(depth - 1), sumti(depth - 1))
  case rand(11)
  of 0: "le gerku be " & inner & " be'o ku"
  of 1: "le gerku poi ke'a viska " & inner & " vau ku'o ku"
  of 2: "la .alis. noi viska " & inner & " vau ku'o"
  of 3: inner & " .e " & other
  of 4: "ge " & inner & " gi " & other
  of 5:
    ["lu ", "lu ", "lu da'o "].sample & sentence(depth - 1) & " .i " & sentence(depth - 1) &
      [" li'u", " li'u", " li'u da'o"].sample
  of 6: "lu'a " & inner & " lu'u"
  of 7: "lu'a " & inner & " .e " & other & " vu'o noi viska " & sumti(0) & " vau ku'o lu'u"
  of 8: "le nu " & sentence(depth - 1) & " kei ku"
  of 9: "le " & ["ri", "mi", "la .alis."].sample & " gerku ku"
  of 10:
    "le " & ["ri", "mi", "la .alis."].sample & " noi viska " & inner & " vau ku'o gerku ku"
  else: "ri goi " & inner & " ge'u"


proc sentence(depth: int): string = sumti(depth) & " cu viska " & sumti(depth) & " vau"
  ## Draw random sentence.


proc textRandom(count_sentences = 4): string =
  ## Draw random text, whose sentences `.i`, `ni'o` or `no'i` parts.
  result = sentence(2)
  for _ in 2 .. count_sentences:
    result.add [
      " .i ", " .i ", " .i ", " .i ", " ni'o ", " ni'o ni'o ", " no'i ", " no'i no'i ", " .i da'o "
    ].sample
    result.add sentence(rand(3))


proc breakRandom(text: string): string =
  ## Drop one random word of text, so that most such texts break some rule.
  var words = text.splitWhitespace
  words.delete rand(words.high)
  words.join(" ")


func toRi(text: string): string =
  ## Turn common pro-sumti of text into `ri`, which grammar reads in their place.
  var words = text.split(' ')
  for word in words.mitems:
    if word in ["da", "do", "ko'a", "ko'e", "mi", "ta", "ti", "ke'a"]: word = "ri"
  words.join(" ")


proc textsRecords(): seq[string] =
  ## List each text of records of parser, at its pin.
  for record in RECORDS:
    for text in textsRecord(record, readFile(DIRECTORY_PARSER / record)):
      if text.text.strip.len > 0: result.add text.text


func shifted(references: seq[Reference], by: int): seq[Reference] =
  ## Move each reference by count of bytes that stand before its text.
  for one in references:
    result.add Reference(pronoun: one.pronoun.a + by .. one.pronoun.b + by)
    if one.antecedent.isSome:
      result[^1].antecedent = some(one.antecedent.get.a + by .. one.antecedent.get.b + by)


func referencesText(text: string): seq[Reference] = text.readTextMarked.toNif.references
  ## Find antecedents of lojban text, read through parser.


func referencesSpoken(text: string): seq[Reference] =
  ## Find antecedents of same text as speech, whose last word alone holds syllable that was heard.
  var reading = text.readTextMarked
  let start = text.rfind(' ') + 1
  reading.leaves = @[
    LeafSpeech(
      kind: KindSpeech.Syllable, start: start, finish: text.len, letters: text[start..^1]
    )
  ]
  reading.toNif.references



randomize(SEED)



suite "Internal: Equivalence with Reference":
  test "Search gives what 7.6 states, over corpora and records":
    var
      count = 0
      count_repeats = 0
      count_written = 0
    for text in textsCorpora().mapIt(it[1]) & textsRecords():
      for is_turned in [false, true]:
        let shown = (if is_turned: text.toRi else: text)
        if "ri" notin shown or (is_turned and shown == text): continue
        let
          nif = shown.readTextMarked.toNif
          found = nif.references
        checkpoint shown
        check found == nif.referencesSlow
        count += found.len
        count_repeats += found.countIt(it.antecedent.isSome)
        if not is_turned: count_written += found.len
    check count >= COUNT_REFERENCES_LEAST
    check count_repeats >= COUNT_REPEATS_LEAST
    check count_written >= COUNT_USES_LEAST


  test "Search gives what 7.6 states, over random texts that read":
    for _ in 1 .. TEXTS_RANDOM:
      let text = textRandom()
      checkpoint text
      check text.readText.is_read
      let nif = text.readTextMarked.toNif
      check nif.references == nif.referencesSlow


  test "Search gives what 7.6 states, over random texts that break":
    var count_broken = 0
    for _ in 1 .. TEXTS_RANDOM:
      let text = textRandom().breakRandom
      checkpoint text
      if not text.readText.is_read: inc count_broken
      let nif = text.readTextMarked.toNif
      check nif.references == nif.referencesSlow
    check count_broken >= TEXTS_RANDOM div 2



suite "Internal: Laws of Count":
  test "Each ri that parser reads as pro-sumti has one reference, in order":
    var count = 0
    for k in 1 .. TEXTS_RANDOM:
      let
        text = (if k mod 2 == 0: textRandom() else: textRandom().breakRandom)
        nif = text.readTextMarked.toNif
      var
        layout: Layout
        written: seq[Slice[int]]
      for node in nif.readModule:
        if not node.text.startsWith("."): layout.collect(node, 0 .. int.high)
      for (leaf, _) in layout.leaves:
        if leaf.text != "KOhA": continue
        for word in leaf.words:
          if word.text == "ri": written.add word.span
      check nif.references.mapIt(it.pronoun) == written
      count += written.len
    check count >= TEXTS_RANDOM


  test "String of ri with no sumti between always repeats one sumti":
    var count = 0
    for _ in 1 .. TEXTS_RANDOM:
      let found = (textRandom() & " .i ri cu viska ri vau .i ri melbi").referencesText
      check found[^3 .. ^1].mapIt(it.antecedent).deduplicate.len == 1  # 7.6
      if found[^1].antecedent.isSome: inc count
    check count >= COUNT_ANSWERS_LEAST


  test "Subscript counts one further past each sumti more":
    var count = 0
    for _ in 1 .. TEXTS_RANDOM:
      let
        text = textRandom()
        back = 1 + rand(4)
        near = (text & " .i ri xi " & $back & " melbi").referencesText[^1].antecedent
        far = (text & " .i lo forca cu melbi .i ri xi " & $(back + 1) & " melbi").referencesText
      check far[^1].antecedent == near  # 7.6, on 7.34
      if near.isSome: inc count
    check count >= COUNT_ANSWERS_LEAST


  test "Quotation gives ri inside it what quoted text alone gives":
    const opening = "la .alis. cu cusku lu "
    for _ in 1 .. TEXTS_RANDOM:
      let text = textRandom()
      check (opening & text & " li'u").referencesText ==
        text.referencesText.shifted(opening.len)  # 7.6, on 7.48


  test "Cancel and erasure give ri after them what text after them alone gives":
    for (mark, is_erased) in [(" ni'o ni'o ", false), (" .i da'o ", false), (" su ", true)]:
      for _ in 1 .. TEXTS_RANDOM div 3:
        let
          before = textRandom()
          # Keep `no'i` out of text after `ni'o ni'o`, since it takes that cancel back (19.3).
          after = (if "ni'o" in mark: textRandom().replace("no'i", ".i") else: textRandom())
          whole = (before & mark & after).referencesText
          tail = after.referencesText.shifted(before.len + mark.len)
          head = (if is_erased: @[] else: before.referencesText)
        check whole == head & tail  # 7.13, 19.3, 19.13


  test "Each no'i after cancel gives ri what text with no cancel gives":
    # Sentence between holds no sumti that `ri` counts, so `ri` after it reaches back past cancel.
    for _ in 1 .. TEXTS_RANDOM:
      let
        (before, after) = (textRandom(), textRandom())
        resumed = (before & " ni'o ni'o mi cu viska mi vau no'i no'i " & after).referencesText
        uncancelled = (before & " .i   .i   mi cu viska mi vau .i   .i   " & after).referencesText
      check resumed == uncancelled  # 19.3


  test "Each topic of speech does what two in one run do in writing":
    # `ri` stands right after each topic, where cancel shows.
    #   Spaces take place of second word, so bytes of both texts agree.
    const topics = ["ni'o ni'o ", "ni'o ", "no'i no'i ", "no'i "]
    var count = 0
    for _ in 1 .. TEXTS_RANDOM:
      let
        text = textRandom().multiReplace(topics.mapIt((it, it & "ri klama .i ")))
        written = text.multiReplace(("ni'o", "ni'o ni'o"), ("no'i", "no'i no'i"))
        spoken = text.multiReplace(("ni'o", "ni'o     "), ("no'i", "no'i     "))
        references = spoken.referencesSpoken
      check references == written.referencesText  # 19.3
      if references != spoken.referencesText: inc count
    checkpoint $count
    check count >= COUNT_TOPICS_LEAST


  test "Parts of live text give what whole text gives":
    for _ in 1 .. TEXTS_RANDOM:
      let text = textRandom()
      check text.readTextParts.reading.toNifParts.references == text.referencesText



suite "Internal: Input":
  test "Text that is no NIF of parser raises ValueError":
    for text in ["", "la .alis. klama", "(.nif27)\n(sumti_6", "(.nif27)\n(broda (KOhA 0 2 \"mi\"))",
        "(.nif27)\n(broda 0 2 \"mi\")", "(.nif27)\n(sumti_6 (broda 0 2 \"mi\"))"]:
      checkpoint text
      expect ValueError: discard text.references


  test "NIF with no ri gives no reference":
    check "(.nif27)\n(.lang \"cll-21.1\")\n".references.len == 0
    check "la .alis. klama zo ri".referencesText.len == 0
