## Hold question that model gets, and check of its answer.
##   No authority numbers these laws, so suites take names of behaviour.
##   Test plays model, and gives each answer by hand, so no request leaves machine.
##     Not covered: how often model picks right repair, which `PROVENANCE.md` gives as figure.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, options, sequtils, strformat, strutils, tables, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/src/ricysoho/lists/cmavo
import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi
import ../../src/rickuhi/picks
import ./digests


const  #  Bound texts, and give one word of each class.
  CHANCE = 97  ## Give each answer as much chance, where test asks for no other.
  LENGTH_MOST = 40  ## Bound bytes of text, since search grows with them.
  COUNT_PICKS_LEAST = 2500
    ## Require as many repairs of corpora that model can name; run gave 3,111.
  DIGEST_TASK = 10301591462217787059'u64
    ## Hold words of question that figures of `PROVENANCE.md` stand for; new words need new run.
  LUT_WORDS_BY_CLASS = block:
    var lut = {"BRIVLA": "klama", "CMENE": ".djan."}.toTable
    for entry in LIST_CMAVO: lut[$entry.selmaho] = entry.word
    lut


func faultsText(text: string): seq[Fault] = text.faults(text.readTextMarked.toNif)
  ## Find faults of lojban text, read through parser.


func answered(number: int, word = "", chance = CHANCE): string =
  ## Write answer as model does.
  $(%*{"repair": number, "word": word, "chance": chance})


func lines(question: string): seq[string] =
  ## List repairs as question numbers them.
  question.splitLines.filterIt(it.len > 0 and it[0] in Digits)


proc picksLost(text: string): tuple[count: int, lost: seq[string]] =
  ## Count repairs of text, and list line of each one that number and word do not pick.
  for fault in text.faultsText:
    let
      lines = text.question(fault).lines
      places = fault.repairs.mapIt((it.span, it.terminal.isSome, it.word)).deduplicate
    if lines.len != places.len: result.lost.add "`{lines.len}` lines; got `{places.len}`.".fmt
    for repair in fault.repairs:
      # Line takes word out, or names its class.
      let
        at = places.find((repair.span, repair.terminal.isSome, repair.word))
        is_classed = repair.terminal.isSome and repair.word == ""
        word = if is_classed: LUT_WORDS_BY_CLASS[$repair.terminal.get] else: repair.word
        picked = text.pick(fault, answered(at + 1, word))
        named =
          if is_classed: $repair.terminal.get
          elif repair.terminal.isSome: "`" & repair.word & "`"
          else: "Take"
        wanted = Pick(repair: repair, word: word, chance: CHANCE)
      if picked != some(wanted) or named notin lines[at].split:
        result.lost.add lines[at]
      inc result.count


proc texts(text, word: string): seq[string] =
  ## List text with each repair that some number picks beside word.
  let fault = text.faultsText[0]
  for number in 1..text.question(fault).lines.len:
    let pick = text.pick(fault, answered(number, word))
    if pick.isSome: result.add text.mend(pick.get.repair, pick.get.word)



suite "Internal: Question":
  test "Question shows broken sentence between ones beside it, and no other part of text":
    # Two sentences more than question shows stand on each side, and each one names its number.
    func counted(numbers: Slice[int]): string = numbers.mapIt("i mi klama\n li " & $it).join(" .")
    let
      count = SENTENCES_AROUND + 2
      text = "." & counted(1..count) & " .i mi nelci\n le do ." & counted(count + 1 .. 2 * count)
      question = text.question(text.faultsText[0])
      lines = question.splitLines
    check question.count("mi klama li ") == 2 * SENTENCES_AROUND
    for line in [
      "Before: " & counted(3..count).replace("\n", ""), "Broken: i mi nelci le do",
      "After: " & counted(count + 1 .. 2 * count - 2).replace("\n", ""),
    ]:
      check line in lines
    check lines[lines.find("Repairs:")+1..^1].allIt(it.len == 0 or it[0] in Digits)


  test "Question about sentence of quotation shows those beside it, inside and outside":
    for (text, before, after) in [
      ("mi klama .i do cusku lu mi citka .i mi nelci le do .i mi sipna .i do cadzu li'u .i do ba",
        "Before: mi klama .i do cusku lu mi citka", "After: i mi sipna .i do cadzu li'u .i do ba"),
      ("mi klama .i do cusku lu mi nelci le do .i mi sipna li'u .i ri mlatu", "Before: mi klama",
        "After: i mi sipna li'u .i ri mlatu"),
      ("mi klama .i do cusku lu mi citka .i mi nelci le do li'u .i ri mlatu",
        "Before: mi klama .i do cusku lu mi citka", "After: i ri mlatu"),
    ]:
      let lines = text.question(text.faultsText[0]).splitLines
      checkpoint text
      check before in lines
      check after in lines


  test "Question counts each sentence of quotation, so long one shows part beside fault alone":
    let
      told = (1 .. SENTENCES_AROUND + 2).mapIt("mi klama li " & $it)
      text = "do cusku lu " & told.join(" .i ") & " li'u .i mi nelci le do"
      question = text.question(text.faultsText[0])
    check "\nBefore: i " & told[2..^1].join(" .i ") & " li'u\n" in question


  test "Question names each part of answer that schema asks for":
    let
      text = "mi nelci le do"
      question = text.question(text.faultsText[0])
    for (name, _) in SCHEMA_PICK.parseJson["properties"].pairs:
      check "- `" & name & "`:" in question


  test "Question and form of answer are those that figures stand for":
    let
      question = "mi klma".question("mi klma".faultsText[0])
      types = SCHEMA_PICK.parseJson["properties"].pairs.toSeq.mapIt((it.key, it.val["type"].getStr))
    checkpoint $question[0 ..< question.rfind("\nBroken: ")].digest
    check question[0 ..< question.rfind("\nBroken: ")].digest == DIGEST_TASK
    check SENTENCES_AROUND == 15
    check types == [("repair", "integer"), ("word", "string"), ("chance", "integer")]
    check SCHEMA_PICK.parseJson["required"].to(seq[string]) == types.mapIt(it[0])


  test "Question leaves out sentence that text lacks on either side":
    let question = "mi nelci le do".question("mi nelci le do".faultsText[0])
    check "Before:" notin question and "After:" notin question


  test "Each line of question says what one repair does, and names its place by words around":
    let lines = "mi nelci le do".question("mi nelci le do".faultsText[0]).lines
    check "2. Take `le` out of `mi nelci le do`." in lines
    check "Take `do` out" notin lines.join
    check lines[0].startsWith("1. Put one word of ")
    check lines[0].endsWith(" in place of `nelci` in `mi nelci le do`.")
    check lines[^1].endsWith(" after `le do`.")
    check lines.anyIt(it.endsWith(" between `nelci le` and `do`."))
    check "mi do nelci le".question("mi do nelci le".faultsText[0]).lines.len > 0


  test "Question names place at start of text, and mark `.i` after sentence":
    let
      opening = "cu klama".question("cu klama".faultsText[0]).lines
      joined = "mi nelci le .i zarci".question("mi nelci le .i zarci".faultsText[0]).lines
    check opening.anyIt(it.endsWith(" before `cu klama`."))
    check joined.anyIt(it.endsWith("Take `i` out of `nelci le .i zarci`."))


  test "Question is empty where no change of one word repairs sentence":
    let text = "mi klma le zrci"
    check text.question(text.faultsText[0]) == ""
    check text.pick(text.faultsText[0], answered(1)).isNone



suite "Internal: Pick":
  test "Answer picks repair by its number, and puts its word in":
    check "mi nelci do" in "mi nelci le do".texts("")
    check "mi nelci le mlatu" in "mi nelci le do".texts("mlatu")
    check "mi nelci le mlatu" in "mi nelci le do".texts(" mlatu\n")
    check "mi nelci mlatu do" in "mi nelci le do".texts("mlatu")
    check "mi klama le zarci" in "mi klma le zarci".texts("klama")
    check "mi nelci la .alis." in "mi nelci la".texts(".alis.")
    check "mi nelci le .zarci" in "mi nelci le .i zarci".texts("")


  test "Word can hold quote mark or bracket that touches it in text":
    for word in ["klama", "klama\"", "\"klama\"", "(klama)", "klama\"."]:
      checkpoint word
      check "mi cusku \"mi klama\"" in "mi cusku \"mi klma\"".texts(word)
    check "mi klama le zarci" in "mi klma le zarci".texts("«klama»")


  test "Answer that names no repair of list picks nothing":
    let
      text = "mi nelci le do"
      fault = text.faultsText[0]
      count = text.question(fault).lines.len
    for answer in [
      "", "2", "mi nelci do", "{", "[]", "{}", "{\"repair\": \"2\"}", answered(-1), answered(0),
      answered(count + 1), answered(high(int)),
    ]:
      checkpoint answer
      check text.pick(fault, answer).isNone


  test "Pick holds chance that model gives, whatever it is":
    let
      text = "mi nelci le do"
      fault = text.faultsText[0]
    for chance in [1, 50, 99, 100]:
      check text.pick(fault, answered(2, chance = chance)).get.chance == chance


  test "Answer that gives no chance picks nothing":
    let
      text = "mi nelci le do"
      fault = text.faultsText[0]
    check text.pick(fault, """{"repair": 2, "word": ""}""").isNone
    for chance in [%0, %101, %"97", %97.5, newJNull()]:
      checkpoint $chance
      check text.pick(fault, $(%*{"repair": 2, "word": "", "chance": chance})).isNone


  test "Answer picks nothing where its word has no class of repair, or is no word alone":
    # Each word that hides fault has class that no repair names.
    for word in ["", " ", ".", "klma", "le", "klama le", "si", "su", "fa'o", "ke klama"]:
      checkpoint word
      for text in "mi nelci le do".texts(word): check text == "mi nelci do"


  test "Repair that names word itself needs no word, and takes no other one":
    # `zoi` names word that closes it, and only that word does (19.10).
    let
      text = "mi cusku zoi by. hello"
      lines = text.question(text.faultsText[0]).lines
    check lines == [
      "1. Put `by` in place of `hello` in `zoi by. hello`.", "2. Put `by` after `by. hello`.",
    ]
    for word in ["", "by", "cy"]:
      checkpoint word
      check text.texts(word) == ["mi cusku zoi by. by", "mi cusku zoi by. hello by"]


  test "Repair that names word itself takes line of its own beside classes at one place":
    let
      text = "le mlatu uc viska la'o cu A cu"
      lines = text.question(text.faultsText[0]).lines.filterIt(" in place of `uc` in " in it)
    check lines.anyIt("Put `cu` in place of" in it)
    check lines.anyIt("Put one word of" in it and "CU" notin it.split)


  test "Word that leaves text unread is no pick, though its class fits":
    # `gy` ends first quotation there, and `by` does not (19.10).
    let
      text = "la'o gy. A mlatu la'o gy. B .gy"
      fault = text.faultsText[0]
      lines = text.question(fault).lines
      place = lines.filterIt("BY" in it.split and " in place of `gy` in " in it)
    check place.len == 1
    let number = lines.find(place[0]) + 1
    check text.pick(fault, answered(number, "by")).isSome
    check text.pick(fault, answered(number, "gy")).isNone


  test "Answer picks repair of one sentence, though other one still has fault":
    let
      text = "mi nelci le .i do nelci le"
      texts = ["mi nelci le mlatu .i do nelci le", "mi nelci le .i do nelci le mlatu"]
    for k, repaired in texts:
      let
        fault = text.faultsText[k]
        number = text.question(fault).lines.len
        pick = text.pick(fault, answered(number, "mlatu"))
      check pick.isSome and text.mend(pick.get.repair, pick.get.word) == repaired


  test "Answer picks repair that adds word right before erased ones":
    for (text, repaired) in [
      ("mi cusku zoi gy. hello vasi", "mi cusku zoi gy. hello gy vasi"),
      ("mi cusku zoi gy. hello va si", "mi cusku zoi gy. hello gy va si"),
      ("mi cusku zoi gy. hello fa'o do", "mi cusku zoi gy. hello gy fa'o do"),
    ]:
      checkpoint text
      check repaired in text.texts("")


  test "Answer picks repair of word that reads as erased, on either side of sentence":
    check "ko'a cu klama" in "vasi cu klama".texts("ko'a")
    check "mi nelci le mlatu" in "mi nelci le vasi".texts("mlatu")
    check "mi klama .i ko'a cu klama" in "mi klama .i vasi cu klama".texts("ko'a")


  test "Each repair that code finds reads back from its number, over corpora":
    var count = 0
    for (key, text) in textsCorpora():
      if text.len > LENGTH_MOST: continue
      checkpoint key
      let picks = text.picksLost
      check picks.lost.len == 0
      count += picks.count
    check count >= COUNT_PICKS_LEAST


  test "Answer picks repair before quotation, though sentence between still has fault":
    let
      text = "mi cusku le lu mi klama .i mi nelci le do .i do sipna li'u"
      faults = text.faultsText
      picks = text.picksLost
    check faults.len == 2
    check faults[1].repairs.anyIt(it.span.b < faults[0].span.a)
    check picks.count > faults[0].repairs.len
    check picks.lost.len == 0
