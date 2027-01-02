## cipra lo nu fendi pa clani ju'agri lo jufra poi ka'e se tcidu ta'i lo nu sepli
##     to `sentences.nim` toi
##   .i le jufra poi sepli .e le mulno ju'agri cu dunda le mintu genvla .e le mintu valsi
##   .i ji'a ri dunda le mintu klani be lo jgena .e le mintu stuzi poi le gerna cu sisti bu'u ke'a
##   .i lo se cipra cu krasi lo mupli gi'e se galfi lo cunso cmavo
##   .i `browser/suite_layers.nim` cu cipra le linji .e le stuzi be lo sumti
##
## ni'o no papri cu casnu lo nu fendi pa ju'agri mu'i lo nu cenba ri
##   .i se ki'u bo lo cmene be le vi cipra cu cfari fi `Internal:`

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ricysoho/[grammar, prose, samples]

import ../../src/browser/sentences
from ../../src/browser/sentences {.all.} import SECTIONS_MOST


const  # lo stodi pe le cipra pe lo jufra
  CASES_CUT = [
    ("mi klama .i do cadzu", 2),
    ("mi klama\n.i do cadzu\nni'o ko'a blabi", 3),
    ("la djan.i do cadzu", 2),
    ("MI KLAMA .I DO CADZU", 2),
    ("mi klama .i je do cadzu", 1),
    ("mi klama .ije do cadzu", 1),
    ("mi klama .i ba bo do cadzu", 1),
    ("mi klama .i se ki'u bo do cadzu", 1),
    ("mi klama .ii do cadzu", 1),
    ("mi klama .ie do cadzu", 1),
    ("mi cusku lu mi klama .i do cadzu li'u .i ko'a blabi", 2),
    ("mi klama to do cadzu .i ko'a blabi toi .i do xunre", 2),
    ("mi cusku lu mi klama .i do cadzu", 1),
    ("mi klama ..i do cadzu", 2),
    ("mi klama .i", 2),
    ("mi cusku lu tu'e mi klama .i do cadzu li'u .i ko'a blabi", 2),
    ("mi klama .i do cusku lu tu'e mi cadzu .i ko'a blabi", 2),
    ("  mi klama", 1),
    ("", 1),
  ]
    ## pa ju'agri .e le klani be lo jufra poi `toSentences` cu dunda ke'a
  CASES_WHOLE = [
    "mi cusku zo .i do klama",
    "mi cusku lo'u mi klama .i do cadzu le'u",
    "mi cusku zoi gy. broda .i brode .gy.",
    "mi klama .i si do cadzu",
    "mi klama .i do sa mi cadzu",
    "mi klama .i do cadzu su mi blabi",
    "mi klama fa'o .i do cadzu",
    "mi klama ba'e .i do cadzu",
    "mi klama kuni'o do cadzu",
    "mi klama .i NI'O bo do cadzu",
    "mi klama .i tu'e do cadzu",
  ]
    ## pa ju'agri poi pa valsi be ke'a cu ka'e galfi lo valsi pe pa drata jufra
    ##   .i ji'a zo tu'e ca'o kalri ne'i pa ju'agri pe le liste
    ##   .i ji'a zo ni'o cu nenri pa selci'avla pe le liste
    ##   .i ji'a le genturfa'i na tcidu zoi gy. NI'O .gy.
  ENDING_WHOLE = " .i ko'a blabi"  ## pa jufra poi le cipra cu jmina ke'a ro cmima be `CASES_WHOLE`
  CASES_STOP = [
    ("mi klama .i cu", true, true),
    ("mi klama .i zi ku ny. zo'u mai", true, true),
    ("mi klama .i to coi klama se", true, false),
    ("mi klama .i .i se djan. bo la", true, true),
    ("mi klama .i .i bo lo la", false, true),
    ("mi klama ni'o ni'o xi vo mu cu", true, true),
  ]
    ## pa ju'agri .e le du'u `stopAfter` cu facki le stuzi be le srera .e le du'u le romoi girzu
    ##     poi sepli cu cusku pa drata stuzi .a lo drata genvla
    ##   .i pa srera poi zvati pa nenri selci'a cu na drata
    ##   .i ki'u bo le genturfa'i cu tcidu ro nenri selci'a ta'i lo nu sepli
  CASES_FIRST = [
    ("lu mi cu li'u do .i mi klama", 3),
    ("lu lo li'u goi xunre .i mi klama", 2),
    ("lu toi li'u li'u ni'o mi klama", 1),
    ("tu'e mi cu tu'u do ni'o mi klama", 3),
  ]
    ## pa ju'agri poi vasru re srera .e le stuna'u be le valsi be le pamoi be ri
    ##   .i le pamoi srera cu zvati pa selci'a poi pa famvla cu ganlo ke'a
    ##   .i le remoi srera cu bartu ri
  CASES_UNJOINED = [
    ".i .i do cadzu",
    "mi klama ni'o .i do cadzu",
    "ni'o .i ni'o do cadzu",
    "mi klama ni'o to do cadzu ke xunre .i xi blabi",
  ]
    ## pa ju'agri poi pa jufra be ke'a cu vasru no bridi gi'e na jorne le bavla'i jufra
    ##   .i ji'a le fanmo be pa selci'a poi kalri cu ka'e frica va'o lo nu no da lidne zo ni'o
  WORDS_PUT = [
    ".i", "ni'o", "lu", "li'u", "to", "toi", "tu'e", "tu'u", "zo", "si", "bu", "zei", "je", "bo",
    "ca", "na", ".ui", "lo", "ku", "cu", "klama", "mi", "la", "djan.", "kqa", "qi", ".i ni'o",
    ".i bo", ".ije", ".i ba bo", "nai", "zo'u", "sei", "se'u", "xi", "pa", "mai", "gi", ".e",
    "gi'e", "noi", "NI'O", "NI'O bo", "ni'o ni'o xi vo", ".I",
  ]
    ## lo valsi poi le cipra cu punji ke'a pa se cipra
    ##   .i le porsi be lo valsi cu to'e curmi zoi gy. kqa .gy. .e zoi gy. qi .gy.
  SEED_SENTENCES = 1489  ## lo tsiju be lo cunso se cipra
  COUNT_LAW = 300  ## lo klani be lo cunso se cipra
  COUNT_JOINED_LEAST = 150
    ## le traji cmalu klani be lo se cipra poi se tcidu ta'i ro jufra be ke'a to `IX.3` toi
  COUNT_REFUSED_LEAST = 75
    ## le traji cmalu klani be lo se cipra poi le gerna cu to'e curmi ke'a to `IX.3` toi
  SENTENCES_MOST = 5  ## le traji klani be lo jufra be pa cunso se cipra
  EDITS_MOST = 3  ## le traji klani be lo nu galfi pa cunso se cipra


func counted(node: Node): int =
  ## lo klani be lo jgena poi na genvla
  if node.is_terminal: return 0
  result = 1
  node.walkChildren(k, child): result += child.counted


func toSource(chance: var Rand, sentences: seq[string]): string =
  ## pa ju'agri poi vasru so'o jufra poi bavla'i simxu gi'e se galfi so'u roi
  let first = chance.rand(sentences.high)
  for k in 0..<chance.rand(1..SENTENCES_MOST):
    result.add " " & sentences[min(first + k, sentences.high)]
  var words = result.splitWhitespace
  for edit in 0..<chance.rand(0..EDITS_MOST):
    let at = chance.rand(words.high)
    if chance.rand(3) == 0 and words.len > 1: words.delete(at)
    else: words.insert(chance.sample(WORDS_PUT), at)
  words.join(" ")


suite "Internal: Sentences of paragraph":
  test "Each letter of paragraph stands in one sentence alone":
    var texts = CASES_CUT.mapIt(it[0]) & @CASES_WHOLE
    for (_, text) in SAMPLES: texts.add text
    for text in texts:
      var joined = ""
      for span in text.toSentences: joined.add text[span]
      check joined == text


  test "Sentence begins at i or ni'o that joins nothing, outside each quotation":
    for (text, count) in CASES_CUT:
      checkpoint text
      check text.toSentences.len == count


  test "Paragraph is read whole where word of one sentence can reach into another":
    for text in CASES_WHOLE:
      checkpoint text
      let
        long = text & ENDING_WHOLE
        spans = long.toSentences
      check spans.mapIt(long[it].readTextMarked.toSentence).toGroups.len == 0
    for text in CASES_UNJOINED:
      checkpoint text
      let sentences = text.toSentences.mapIt(text[it].readTextMarked.toSentence)
      check sentences.toGroups.len > 1
      check not sentences.isJoinable


  test "Paragraph is read whole past limit of sections, and parser reads tree of that many":
    let
      section = "ni'o broda".readTextMarked.toSentence
      whole = "ni'o broda ".repeat(SECTIONS_MOST + 1).readTextMarked
    check section.repeat(SECTIONS_MOST + 1).isJoinable
    check not section.repeat(SECTIONS_MOST + 2).isJoinable
    check whole.tree.stop.isNone


  test "Sentences read alone give words, nodes and stop of paragraph read whole":
    var
      chance = initRand(SEED_SENTENCES)
      sentences: seq[string]
      (count_joined, count_refused) = (0, 0)
    for (_, text) in SAMPLES:
      for span in text.toSentences: sentences.add text[span]
    for n in 0..<COUNT_LAW:
      let
        text = chance.toSource(sentences)
        spans = text.toSentences
        groups = spans.mapIt(text[it].readTextMarked.toSentence).toGroups
      if groups.len == 0: continue
      let
        whole = text.readTextMarked
        starts = groups.mapIt(spans[it.a].a)
        reads = groups.mapIt(text[spans[it.a].a .. spans[it.b].b].readTextMarked)
        parts = reads.mapIt(it.toSentence)
        first = whole.tree.stopFirst
      if not parts.isJoinable: continue
      checkpoint text

      # ro valsi .e ro genvla cu mintu
      var
        terminals: seq[Terminal]
        places: seq[(int, string)]
        r = -1
      for k in 0..<parts.len:
        terminals.add parts[k].terminals
        for word in reads[k].occurrences: places.add (word.start + starts[k], word.text)
        if r < 0 and parts[k].isRefused: r = k
      check terminals == whole.toSentence.terminals
      check places == whole.occurrences.mapIt((it.start, it.text))
      check parts.nodesJoined + reads.mapIt(it.tree.counted).foldl(a + b, 0) == whole.tree.counted

      # le pamoi srera cu ponse le mintu stuzi .e le mintu genvla poi le gerna cu denpa ke'a
      check (r >= 0) == first.isSome
      inc count_joined
      if r < 0: continue
      var (rule, stop) = reads[r].tree.stopFirst.get
      stop.at = parts[r].at_stop
      if r > 0:
        let after = parts[r - 1].stopAfter(parts[r], is_first = r == 1)
        if after.isNone: continue
        (rule, stop) = after.get
      let
        at = first.get.stop.at
        start = if at < whole.units.len: some(whole.units[at].words[0]) else: none(int)
        words = reads[0..<r].mapIt(it.occurrences.len).foldl(a + b, 0)
      if stop.at < parts[r].words.len: check start == some(words + parts[r].words[stop.at])
      elif r < parts.high:
        check start == some(words + reads[r].occurrences.len + parts[r + 1].words[0])
      else: check start.isNone
      check (rule, stop.expected, stop.wanted) ==
          (first.get.rule, first.get.stop.expected, first.get.stop.wanted)
      inc count_refused
    checkpoint "joined `" & $count_joined & "`, refused `" & $count_refused & "`"
    check count_joined >= COUNT_JOINED_LEAST
    check count_refused >= COUNT_REFUSED_LEAST


  test "Error that stands first in text comes first, also where quotation holds it":
    for (text, word) in CASES_FIRST:
      let spans = text.toSentences
      for part in [text, text[spans[0]]]:
        checkpoint part
        let
          reading = part.readTextMarked
          first = reading.tree.stopFirst
        check first.isSome
        if first.isSome: check reading.units[first.get.stop.at].words[0] == word


  test "Stop of sentence comes from read after sentence before it":
    for (text, is_known, is_changed) in CASES_STOP:
      checkpoint text
      let
        spans = text.toSentences
        reads = spans.mapIt(text[it].readTextMarked)
        parts = reads.mapIt(it.toSentence)
        (alone, whole) = (reads[^1].tree.stopFirst.get, text.readTextMarked.tree.stopFirst.get)
        after = parts[^2].stopAfter(parts[^1], is_first = parts.len == 2)
      check parts.toGroups.len == parts.len
      check after.isSome == is_known
      check is_changed == ((alone.rule, alone.stop.expected, alone.stop.wanted) !=
          (whole.rule, whole.stop.expected, whole.stop.wanted))
      if after.isNone: continue
      check (after.get.rule, after.get.stop.expected, after.get.stop.wanted) ==
          (whole.rule, whole.stop.expected, whole.stop.wanted)
