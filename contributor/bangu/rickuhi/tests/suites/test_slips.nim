## Hold question that asks for slips, and check of its answer.
##   No authority numbers these laws, so suites take names of behaviour.
##   Test plays model, and gives each answer by hand, so no request leaves machine.
##     Not covered: how many slips model finds, and how many flags are real, which `PROVENANCE.md`
##       gives as figures.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, random, sequtils, strutils, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi
import ../../src/rickuhi/slips


const  #  Fix corpora, and floors under what passes.
  SEED = 918  ## Fix random draws, so each run reads same texts.
  WORDS_PASSAGE = 100  ## Close passage once it holds as many words, as module does.
  WORDS_HIDING = ["si", "sa", "su", "fa'o", "zoi", "la'o", "zo", "lo'u"]
    ## List words that take others out of text, or quote them unread.
  TEXTS_JOINED = 50  ## Join as many texts of corpora, to fill several passages.
  DRAWS_TEXT = 3  ## Bound how many slips each text of corpora takes.
  COUNT_TEXTS_LEAST = 1000  ## Require as many texts of corpora that read, without such word.
  COUNT_PASSAGES_LEAST = 100  ## Require as many passages of joined texts.
  COUNT_SLIPS_LEAST = 1500  ## Require as many planted slips that answer mends.
  COUNT_CHANGES_LEAST = 400  ## Require as many changes at random that leave text that reads.
  MARKS_PAIRED = [
    ("\"", "\""), ("`", "`"), ("“", "”"), ("„", "“"), ("«", "»"), ("(", ")"), ("[", "]"),
  ]  ## List pairs of quote marks and brackets.
  DRAWS_MARKED = 2  ## Bound how many slips each of those texts takes beside marks.
  WORDS_MARKED = 12  ## Bound words of text that takes marks.
  COUNT_SLIPS_MARKED_LEAST = 500  ## Require as many planted slips beside marks that answer mends.
  DIGEST_TASK = 2744617301796990861'u64
    ## Hold words of question that figures of `PROVENANCE.md` stand for; new words need new run.


type Marked = tuple[before, word, after: string]  ## Define word with marks that touch it.


func bare(text: string): seq[string] = text.splitWhitespace.mapIt(it.strip(chars = {'.'}))
  ## List words of text without pauses at their ends.


func flagged(
  sentence: int, written, meant: string, chance = 95
): JsonNode = %*{"sentence": sentence, "written": written, "meant": meant, "chance": chance}
  ## Write one flag as model does.


func answered(flags: varargs[JsonNode]): string = $(%*{"slips": flags})
  ## Write answer as model does.


proc slipsText(text, answer: string, chance_least = CHANCE_LEAST): seq[Slip] =
  ## Read answer to first question on text.
  text.slips(text.passages[0], answer, chance_least)


func lines(question: string): seq[string] =
  ## List lines of passage as question numbers them.
  for line in question.splitLines:
    let number = $(result.len + 1) & ". "
    if line.startsWith(number): result.add line[number.len..^1]


func digest(text: string): uint64 =
  ## Give FNV-1a of text, so change of one byte shows.
  result = 0xcbf29ce484222325'u64
  for letter in text: result = (result xor uint64(letter)) * 0x100000001b3'u64


proc textsReading(): seq[string] =
  ## List texts of corpora that parser reads, and that hide no word from it.
  for (_, text) in textsCorpora():
    let words = text.toLowerAscii.bare
    if words.anyIt(it in WORDS_HIDING) or words.len < 2 or not text.readText.is_read: continue
    result.add text


proc marked(draw: var Rand, words: seq[string]): seq[Marked] =
  ## Put bracketed word after some words, and pair of marks around all of them.
  let (opening, closing) = draw.sample(MARKS_PAIRED)
  for word in words:
    result.add ("", word, "")
    if draw.rand(2) == 0: result.add draw.sample([("(", "broda", ")"), ("[", "ta", "]")])
  result[0].before = opening & result[0].before
  result[^1].after.add closing
  result = @[("", "mi", ""), ("", "cusku", "")] & result


func written(words: openArray[Marked]): string =
  ## Write words with their marks.
  words.mapIt(it.before & it.word & it.after).join(" ")


let TEXTS = textsReading()  ## Hold corpora once, since parser reads each text to choose it.



suite "Internal: Passages":
  test "Corpora hold enough texts that read":
    checkpoint $TEXTS.len
    check TEXTS.len >= COUNT_TEXTS_LEAST


  test "Passages hold each word of text once, in order, and close at their count of words":
    # Join few at time, since text that ends inside quotation puts each later one into it.
    var count = 0
    for first in countup(0, TEXTS.high, TEXTS_JOINED):
      let
        text = TEXTS[first .. min(TEXTS.high, first + TEXTS_JOINED - 1)].join(" .i ")
        passages = text.passages
      var words: seq[string]
      for at, passage in passages:
        let
          lines = text.question(passage).lines
          counts = lines.mapIt(it.splitWhitespace.len)
        checkpoint lines[0]
        if at < passages.high: check counts.foldl(a + b) >= WORDS_PASSAGE
        check counts[0..^2].foldl(a + b, 0) < WORDS_PASSAGE
        words.add lines.mapIt(it.bare).concat
        inc count
      check words.filterIt(it.len > 0) == text.bare.filterIt(it.len > 0)
    checkpoint $count
    check count >= COUNT_PASSAGES_LEAST


  test "Question shows line before its passage, and none before first one":
    let
      text = "mi klama .i " & repeat("do cadzu lo foldi .i ", 25) & "ko'a sipna .i ko'e cmila"
      questions = text.passages.mapIt(text.question(it))
    check questions.len == 2
    check "\nBefore: " notin questions[0]
    check questions[0].lines[0] == "mi klama"
    check "\nBefore: " & questions[0].lines[^1] & "\n1. " in questions[1]


  test "Sentence with long quotation is cut at each `.i` and `ni'o` in it, and short one is not":
    # Quotation is part of its sentence, whatever it holds (19.9).
    let
      short = "mi cusku lu " & repeat("do klama lo zarci .i ko'a cadzu .i ", 6) & "do sipna li'u"
      long = "mi cusku lu " & repeat("do klama lo zarci .i ko'a cadzu ni'o ", 8) & "do sipna li'u"
    check short.splitWhitespace.len == 54
    check short.question(short.passages[0]).lines == [short]
    let lines = long.question(long.passages[0]).lines
    check lines.len == 17
    check lines[0..2] == ["mi cusku lu do klama lo zarci", "i ko'a cadzu", "ni'o do klama lo zarci"]


  test "Text without words gives no question":
    for text in ["", " \n", "."]:
      checkpoint text
      check text.passages.len == 0


  test "Question names each part of answer that schema asks for":
    let
      question = "mi klama".question("mi klama".passages[0])
      flag = SCHEMA_SLIPS.parseJson["properties"]["slips"]["items"]["properties"]
    check flag.len == 4
    for (name, _) in flag.pairs: check "`" & name & "`" in question


  test "Question, form of answer and least chance are those that figures stand for":
    # Model of `PROVENANCE.md` answered these words, and #918D4 rules on this chance.
    let
      question = "mi klama".question("mi klama".passages[0])
      flag = SCHEMA_SLIPS.parseJson["properties"]["slips"]["items"]
      types = flag["properties"].pairs.toSeq.mapIt((it.key, it.val["type"].getStr))
    checkpoint $question[0 ..< question.rfind("\n1. ")].digest
    check question[0 ..< question.rfind("\n1. ")].digest == DIGEST_TASK
    check types == [
      ("sentence", "integer"), ("written", "string"), ("meant", "string"), ("chance", "integer"),
    ]
    check flag["required"].to(seq[string]) == types.mapIt(it[0])
    check CHANCE_LEAST == 80



suite "Internal: Slips":
  test "Answer that names planted slip gives back text of writer, over corpora":
    var
      count = 0
      draw = initRand(SEED)
    for text in TEXTS:
      let words = text.splitWhitespace
      for _ in 1..DRAWS_TEXT:
        # Plant other word of same text, and answer with one word on each side.
        let (at, other) = (draw.rand(words.high), draw.sample(words))
        if other.bare in [words[at].bare, @[""]] or words[at].bare == @[""]: continue
        let
          (first, last) = (max(0, at - 1), min(words.high, at + 1))
          damaged = words[0..<at] & @[other] & words[at+1..^1]
          planted = damaged.join(" ")
          (written, meant) = (damaged[first..last].join(" "), words[first..last].join(" "))
        if not planted.readText.is_read: continue

        # Name each line, since answer that names wrong one gives nothing.
        let
          passage = planted.passages[0]
          flags = (1..planted.question(passage).lines.len).mapIt(flagged(it, written, meant))
          slips = planted.slips(passage, answered(flags))
        if slips.len == 0: continue
        checkpoint planted & " | " & written & " | " & meant
        check slips.anyIt(planted.mend(it).bare == words.join(" ").bare)
        inc count
    checkpoint $count
    check count >= COUNT_SLIPS_LEAST


  test "Slip gives bytes of its words in text, whatever parts them there":
    let text = "mi viska\n  lo   troci .i tu clani"
    for written in ["lo troci", "lo troci.", " lo  troci "]:
      let slips = text.slipsText(answered(flagged(1, written, "lo tricu")))
      check slips == [Slip(span: 11..20, meant: "lo tricu", chance: 95)]
      check text[slips[0].span] == "lo   troci"
      check text.mend(slips[0]) == "mi viska lo tricu .i tu clani"


  test "Change keeps pause on each side of name, whether or not answer writes it":
    let text = "la .gindas. cu clani"
    for (written, meant) in [
      ("la .gindas. cu", "la .glindas. cu"), ("la .gindas.", "la .glindas."),
      ("la .gindas", "la .glindas"), (".gindas. cu", ".glindas. cu"), ("gindas. cu", "glindas. cu"),
      ("gindas", "glindas"),
    ]:
      checkpoint written
      let slips = text.slipsText(answered(flagged(1, written, meant)))
      check slips.len == 1 and text.mend(slips[0]) == "la .glindas. cu clani"


  test "Change keeps quote mark on each side of word, whether or not answer writes it":
    let text = "la .alis. cusku \"mi viska lo (barda) troci (to'o ta)\". .i do klama"
    for (written, meant, sought, mended) in [
      ("mi viska", "mi catlu", "viska", "catlu"), ("\"mi viska", "\"mi catlu", "viska", "catlu"),
      ("\"mi viska", "mi catlu", "viska", "catlu"), ("mi viska", "\"mi catlu", "viska", "catlu"),
      ("troci", "tricu", "troci", "tricu"), ("\"troci\"", "\"tricu\"", "troci", "tricu"),
      ("\"troci\"", "tricu", "troci", "tricu"), ("(barda)", "(cmalu)", "barda", "cmalu"),
      ("(barda", "(cmalu", "barda", "cmalu"), ("barda)", "cmalu)", "barda", "cmalu"),
      ("barda", "(cmalu)", "barda", "cmalu"), ("ta", "tu", " ta", " tu"),
      ("ta)", "tu)", " ta", " tu"), ("ta)\".", "tu)\"", " ta", " tu"),
      ("ta)\"", "tu", " ta", " tu"), ("(ta)", "(tu)", " ta", " tu"),
      ("(to'o)", "(ta'o)", "to'o", "ta'o"),
      # Change takes marks out, or puts them in, where they stand in pairs.
      ("(barda)", "cmalu", "(barda)", "cmalu"),
      ("troci", "troci (cmalu) tricu", "troci", "troci (cmalu) tricu"),
      ("lo (barda) troci", "ta", "lo (barda) troci", "ta"),
      ("lo (barda", "lo (cmalu", "barda", "cmalu"),
      ("troci (to'o ta)", "tricu", "troci (to'o ta)", "tricu"),
      ("troci (to'o ta)\"", "tricu (to'o ta)\"", "troci", "tricu"),
      ("viska lo (barda) troci (to'o ta)", "klama (to'o ta)", "viska lo (barda) troci", "klama"),
    ]:
      checkpoint written & " -> " & meant
      let slips = text.slipsText(answered(flagged(1, written, meant)))
      check slips.mapIt(text.mend(it)) == @[text.replace(sought, mended)]


  test "Answer gives back text of writer whether or not it writes marks, over corpora":
    var
      count = 0
      draw = initRand(SEED)
    for k in 0 ..< DRAWS_MARKED * TEXTS.len:
      let
        text = TEXTS[k mod TEXTS.len]
        words = text.splitWhitespace
      if words.len > WORDS_MARKED: continue
      if not text.allCharsInSet(strutils.Letters + {'\'', ' '}): continue

      # Plant other word in some run of words.
      let
        meant = draw.marked(words)
        first = draw.rand(meant.high)
        last = min(meant.high, first + draw.rand(3))
      var planted = meant
      planted[draw.rand(first..last)].word = draw.sample(words)
      let line = planted.written
      if planted == meant or not [line, meant.written].allIt(it.readText.is_read): continue

      # Leave marks at ends of run out of one answer, or out of both where one pair can hold run.
      var runs = [planted[first..last], meant[first..last]]
      let is_paired = runs[0][0].before.len > 0 and runs[0][^1].after.len > 0
      for is_before in [false, true]:
        let is_bare = [draw.rand(1) == 0, draw.rand(1) == 0]
        for at, run in runs.mpairs:
          if not is_bare[if is_paired: 0 else: at]: continue
          if is_before: run[0].before = "" else: run[^1].after = ""

      # Skip words that stand twice, and text that `.i` cuts.
      let answer = flagged(1, runs[0].written, runs[1].written)
      if line.places(0..line.high, runs[0].written).len != 1: continue
      if line.question(line.passages[0]).lines.len != 1: continue
      checkpoint line & " | " & $answer
      check line.slipsText(answered(answer)).mapIt(line.mend(it)) == @[meant.written]
      inc count
    checkpoint $count
    check count >= COUNT_SLIPS_MARKED_LEAST


  test "Mark goes out with its partner inside words, and other marks stay":
    for (text, written, meant, mended) in [
      ("mi cusku \"(barda) mi viska\"", "(barda) mi", "do", "mi cusku \"do viska\""),
      ("mi cusku \"ko'a (barda) klama (melbi) do\"", "(barda) klama (melbi) do\"", "cadzu\"",
        "mi cusku \"ko'a cadzu\""),
      ("mi cusku \"ko'a (barda) klama (melbi) do\"", "\"ko'a (barda) klama (melbi)", "\"ta",
        "mi cusku \"ta do\""),
      ("mi klama (lo barda(to'o ta) zarci)", "(lo barda)", "do", "mi klama (do (to'o ta) zarci)"),
    ]:
      checkpoint written & " -> " & meant
      check text.slipsText(answered(flagged(1, written, meant))).mapIt(text.mend(it)) == @[mended]


  test "Change that leaves half of pair in text gives no slip":
    let text = "mi klama lo zarci (to'o ta) do"
    for (written, meant) in [
      ("zarci (to'o", "zdani"), ("ta) do", "ti"), ("zarci", "zdani (barda"),
      ("zarci", "barda) zdani"),
    ]:
      checkpoint written & " -> " & meant
      check text.slipsText(answered(flagged(1, written, meant))).len == 0


  test "Words take pair of marks around them where answer writes it, and partner of mark inside":
    for (text, written, place) in [
      ("mi cusku (lo mlatu)", "lo mlatu", "lo mlatu"),
      ("mi cusku (lo mlatu)", "(lo mlatu)", "(lo mlatu)"),
      ("mi cusku \"(mi) viska lo mlatu (barda)\"", "mi viska", "(mi) viska"),
      ("mi cusku \"(mi) viska lo mlatu (barda)\"", "lo mlatu barda", "lo mlatu (barda)"),
      # Empty quotation holds no word, so marks past it hold others too.
      ("mi cusku («»ti)", "(ti)", "ti"), ("mi cusku (ti«»)", "(ti)", "ti"),
    ]:
      checkpoint text
      check text.places(0..text.high, written).mapIt(text[it]) == @[place]


  test "Change can put mark in, and turns no mark that it leaves":
    let text = "mi cusku \"mi\" ti"
    check text.slipsText(answered(flagged(1, "ti", "\"ta\""))).mapIt(text.mend(it)) ==
      @["mi cusku \"mi\" \"ta\""]
    for (text, count) in {
      "mi cusku \"klama\" .i do sipna": 0, "mi cusku «klama» .i do sipna": 1,
    }:
      checkpoint text
      check text.slipsText(answered(flagged(1, "klama", ""))).len == count


  test "Word that touches mark on far side has its place too":
    let text = "mi klama(do sipna) .i do cadzu"
    for (written, meant) in [
      ("klama", "tavla"), ("klama(do sipna)", "tavla(do sipna)"), ("mi klama(do", "mi tavla (do"),
    ]:
      let slips = text.slipsText(answered(flagged(1, written, meant)))
      checkpoint written
      check slips.mapIt(text.mend(it).replace(" (", "(")) == @[text.replace("klama", "tavla")]


  test "Name keeps pauses that answer gives it":
    check "coi do".slipsText(answered(flagged(1, "do", ".alis."))).mapIt("coi do".mend(it)) ==
      @["coi .alis."]


  test "Slip can take word out, or put one in":
    let text = "mi pu pu klama lo zarci"
    for (written, meant, mended) in [
      ("mi pu pu klama", "mi pu klama", "mi pu klama lo zarci"),
      ("lo zarci", "lo barda zarci", "mi pu pu klama lo barda zarci"),
      ("lo zarci", "", "mi pu pu klama"),
    ]:
      checkpoint meant
      let slips = text.slipsText(answered(flagged(1, written, meant)))
      check slips.len == 1 and text.mend(slips[0]) == mended


  test "Flag counts from least chance, which caller can set":
    let text = "mi viska lo troci"
    for (chance, chance_least, count) in [
      (CHANCE_LEAST, CHANCE_LEAST, 1), (CHANCE_LEAST - 1, CHANCE_LEAST, 0), (100, CHANCE_LEAST, 1),
      (101, CHANCE_LEAST, 0), (50, 50, 1), (49, 50, 0),
    ]:
      checkpoint $chance
      let answer = answered(flagged(1, "lo troci", "lo tricu", chance))
      check text.slipsText(answer, chance_least).len == count


  test "Answer that names no words of its line, or changes none, gives no slip":
    let text = "mi viska lo troci .i do viska lo tricu"
    for answer in [
      "", "{", "[]", "{}", "{\"slips\": 1}", "{\"slips\": [1]}", answered(),
      answered(flagged(2, "lo troci", "lo tricu")), answered(flagged(0, "lo troci", "lo tricu")),
      answered(flagged(3, "lo troci", "lo tricu")), answered(flagged(-1, "lo troci", "lo tricu")),
      answered(flagged(1, "lo tro", "lo tri")), answered(flagged(1, "o troci", "o tricu")),
      answered(flagged(1, "", "lo tricu")), answered(flagged(1, ".", "lo tricu")),
      answered(flagged(1, "lo troci", "lo troci")), answered(flagged(1, "lo troci", "lo  troci.")),
      answered(flagged(1, "mi viska lo troci do", "mi viska lo tricu do")),
    ]:
      checkpoint answer
      check text.slipsText(answer).len == 0


  test "Flag of other form than schema gives no slip, though its other parts fit":
    let text = "mi viska lo troci"
    check text.slipsText(answered(flagged(1, "lo troci", "lo tricu"))).len == 1
    for name in ["sentence", "written", "meant", "chance"]:
      for value in [newJNull(), %*[1], %*{"a": 1}, %true, %1.5]:
        var flag = flagged(1, "lo troci", "lo tricu")
        flag[name] = value
        checkpoint $flag
        check text.slipsText(answered(flag)).len == 0
      var flag = flagged(1, "lo troci", "lo tricu")
      flag.delete name
      checkpoint $flag
      check text.slipsText(answered(flag)).len == 0


  test "Change that breaks its sentence gives no slip":
    let text = "mi viska lo troci .i tu clani"
    for meant in ["le do", "lo trci", "li'u troci", "lo troci cu", "lo troci .i cu"]:
      checkpoint meant
      check text.slipsText(answered(flagged(1, "lo troci", meant))).len == 0


  test "Change that breaks text around its sentence gives no slip":
    # Sentence without its `.i` joins one before it.
    for text in ["mi klama .i do viska lo troci", "do cadzu .i mi klama\n.i do viska lo troci"]:
      let number = text.question(text.passages[0]).lines.len
      check text.slipsText(answered(flagged(number, "i do", "do"))).len == 0
      check text.slipsText(answered(flagged(number, "i do", "i ko'a"))).len == 1

    # `no'i` stands well at end of text, and not before `.i`.
    let (text, flag) = ("doi la djan.", flagged(1, "la djan.", "la djan. no'i"))
    check text.slipsText(answered(flag)).len == 1
    check (text & " .i mi klama").slipsText(answered(flag)).len == 0


  test "Change at random that gives slip leaves whole text that reads, over corpora":
    var
      count = 0
      draw = initRand(SEED)
    for first in countup(0, TEXTS.high - 2, 5):
      let
        text = TEXTS[first..first+2].join(" .i ")
        words = text.splitWhitespace
      if not text.readText.is_read: continue
      for passage in text.passages:
        let lines = text.question(passage).lines
        for number, line in lines:
          # Take word out, or put other word of text in its place.
          let
            held = line.splitWhitespace
            at = draw.rand(held.high)
            (start, finish) = (max(0, at - 1), min(held.high, at + 1))
            other = if draw.rand(1) == 0: @[] else: @[draw.sample(words)]
            meant = (held[start..<at] & other & held[at+1..finish]).join(" ")
          let flag = flagged(number + 1, held[start..finish].join(" "), meant)
          for slip in text.slips(passage, answered(flag)):
            checkpoint text & " | " & $flag
            check text.mend(slip).readText.is_read
            inc count
    checkpoint $count
    check count >= COUNT_CHANGES_LEAST


  test "Change that adds word which erases others, or ends text, gives no slip":
    # Text reads then, but `si`, `sa` and `su` erase words, and `fa'o` hides rest (19.13, 19.15).
    let text = "mi klama lo zarci .i do clani"
    for (number, written, meant) in [
      (1, "mi klama", "mi klama fa'o"), (2, "i do", "i su do"), (1, "lo zarci", "lo zarci si"),
      (1, "lo zarci", "lo zarci sa lo tricu"), (1, "lo zarci", "losi zarci"),
      (1, "mi klama", "mi klama FA'O"),
    ]:
      checkpoint meant
      check text.slipsText(answered(flagged(number, written, meant))).len == 0


  test "Change of great length gives no slip, and leaves parser alone":
    let text = "mi viska lo troci"
    for word in ["nu ", "nu", "ke ", "lo tricu "]:
      let meant = "lo " & repeat(word, 5000) & "tricu"
      check text.slipsText(answered(flagged(1, "lo troci", meant))).len == 0


  test "Likeliest flag of one place stays alone, since two changes there spoil each other":
    let text = "mi klama lo zarci .i do clani"
    for (first, second, mended) in [
      (90, 85, "mi pu klama lo zarci .i do clani"), (85, 90, "mi klama .i do clani"),
      (90, 90, "mi pu klama lo zarci .i do clani"),
    ]:
      let slips = text.slipsText(
        answered(
          flagged(1, "mi klama lo", "mi pu klama lo", first),
          flagged(1, "klama lo zarci", "klama", second), flagged(2, "do clani", "ko'a clani"),
        )
      )
      check slips.len == 2
      check text.mend(slips[0]) == mended


  test "Words that stand twice in line give no slip, since answer names no place":
    let text = "mi viska lo troci gi'e tavla lo troci"
    check text.slipsText(answered(flagged(1, "lo troci", "lo tricu"))).len == 0
    check text.slipsText(answered(flagged(1, "viska lo troci", "viska lo tricu"))).len == 1


  test "Flag in sentence that parser marks gives no slip, and one beside it does":
    let
      text = "mi viska lo troci .i mi nelci le do klama le .i do viska lo troci"
      flags = (1..3).mapIt(flagged(it, "lo troci", "lo tricu"))
      marked = flagged(2, "mi nelci", "do nelci")
    check text.slipsText(answered(flags & marked)).mapIt(it.span.a) == [9, 57]


  test "Change that repairs marked sentence is no slip, since `faults` lists it":
    let text = "mi nelci le .i tu clani"
    check not text.readText.is_read
    check "mi nelci le mlatu .i tu clani".readText.is_read
    check text.slipsText(answered(flagged(1, "nelci le", "nelci le mlatu"))).len == 0


  test "Slip in last line of long quotation counts, though line alone does not read":
    # `li'u` closes quotation that earlier line opens (19.9).
    let
      text = "mi cusku lu " & repeat("do klama lo zarci .i ", 16) & "do viska lo troci li'u"
      count = text.question(text.passages[0]).lines.len
      slips = text.slipsText(answered(flagged(count, "lo troci", "lo tricu")))
    check count == 17 and not "do viska lo troci li'u".readText.is_read
    check slips.len == 1 and text.mend(slips[0]).endsWith("do viska lo tricu li'u")


  test "Slips come in order of text, so caller mends from last to first":
    let
      text = "mi viska lo troci .i do viska lo troci"
      slips = text.slipsText(
        answered(flagged(2, "lo troci", "lo tricu bu'u ti"), flagged(1, "lo troci", "lo prenu"))
      )
    check slips.mapIt(it.meant) == ["lo prenu", "lo tricu bu'u ti"]
    check text.mend(slips[1]).mend(slips[0]) == "mi viska lo prenu .i do viska lo tricu bu'u ti"
