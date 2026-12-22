## Hold laws of repairs, over corpora of parser and over sentences with one word damaged.
##   No authority numbers these laws, so suites take names of behaviour.
##   Parser decides what reads, so it is reference of each law here.
##     It reads text of each repair, as caller does.
##   Words of each class are few and fixed, since words of one class read alike.
##     Not covered: word whose letters join those of word beside it, as in text with no space.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, strutils, tables, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/src/ricysoho/lists/cmavo
import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi


const  #  Bound texts and samples.
  SEED = 0
  TEXTS_DAMAGED = 12  ## Count damaged sentences for each kind of damage.
  LENGTH_DAMAGED = 7  ## Bound words of sentence to damage, since search grows with them.
  CLASSES_ERASING = ["FAhO", "SA", "SI", "SU"]  ## List classes that hide fault, so none repairs it.
  WORDS_CUTTING = ["i", "ni'o"]
    ## List words that cut sentence in two.
    ##   Damaged sentence holds none, since change in one sentence can then repair other one.
  COUNT_FAULTS_LEAST = 85  ## Require as many faults of corpora with repair.
  COUNT_REPAIRS_LEAST = 4000  ## Require as many repairs of those.


type Damage = enum  ## Define what happens to one word of sentence.
  Drop
  Insert
  Misspell
  Swap


#  Give one word of each class, i.e. first cmavo of list for each selma'o.
const LUT_WORDS_BY_CLASS = block:
  var lut = {"BRIVLA": "broda", "CMENE": ".alis."}.toTable
  for entry in LIST_CMAVO:
    if $entry.selmaho notin lut and $entry.selmaho notin CLASSES_ERASING:
      lut[$entry.selmaho] = entry.word
  lut


func faultsText(text: string): seq[Fault] = text.faults(text.readTextMarked.toNif)
  ## Find faults of lojban text, read through parser.


func isReading(text: string): bool = text.readText.is_read
  ## Test whether parser reads whole text.


func repaired(text: string, repair: Repair): string =
  ## Make repair with word of its class.
  text.mend(repair, if repair.terminal.isSome: LUT_WORDS_BY_CLASS[$repair.terminal.get] else: "")


func textsRepaired(text: string, fault: Fault): seq[string] =
  ## List text with each repair of fault.
  fault.repairs.mapIt(text.repaired(it))


func textsRepaired(text: string): seq[string] =
  ## List text with each repair of its first fault.
  let faults = text.faultsText
  if faults.len > 0: result = text.textsRepaired(faults[0])


func textsRepairedSlow(text: string): seq[string] =
  ## List text with each change of one word that reads, with no regard to where grammar stops.
  let words = text.splitWhitespace
  func add(texts: var seq[string], words: seq[string]) =
    ## Keep change that reads.
    if words.join(" ").isReading: texts.add words.join(" ")

  for at in 0 .. words.len:
    let (left, right) = (words[0..<at], words[at..^1])
    if right.len > 0: result.add left & right[1..^1]
    for word in LUT_WORDS_BY_CLASS.values:
      result.add left & word & right
      if right.len > 0: result.add left & word & right[1..^1]


func sentencesShort(): seq[string] =
  ## List sentences of corpora that read and are short enough to damage.
  ##   One space parts each two words there.
  for (_, text) in textsCorpora():
    let
      words = text.readTextMarked.occurrences.mapIt(text[it.start..<it.finish])
      sentence = words.join(" ")
    if words.len notin 2..LENGTH_DAMAGED or not sentence.isReading: continue
    if words.allIt(it notin WORDS_CUTTING and it.allCharsInSet(strutils.Letters + {'\''})):
      result.add sentence


proc damaged(sentence, other: string, damage: Damage): string =
  ## Drop, insert, misspell or swap one random word, with word of other sentence where needed.
  var words = sentence.splitWhitespace
  let
    at = rand(words.high)
    word = other.splitWhitespace.sample
  case damage
  of Drop: words.delete at
  of Insert: words.insert(word, at)
  of Misspell:
    let k = rand(words[at].high)
    words[at].delete k..k
  of Swap: words[at] = word
  words.filterIt(it.len > 0).join(" ")



randomize(SEED)



suite "Internal: Repairs of Examples":
  test "Sentence with one fault has each kind of repair":
    let
      text = "mi nelci le do"
      faults = text.faultsText
      texts = text.textsRepaired(faults[0])
    check faults.len == 1
    check text[faults[0].span] == text
    for repaired in ["mi nelci do", "mi nelci le do broda", "mi nelci le broda"]:
      check repaired in texts
    check text notin texts


  test "Sentence beside others has repairs that it has alone, and no fault of its own beside them":
    let
      before = "mi klama .i "
      alone = "mi nelci le do".textsRepaired
      beside = before & "mi nelci le do .i do sipna"
      faults = beside.faultsText
      texts = beside.textsRepaired(faults[0])
    check faults.mapIt(it.span) == [before.len - 2 .. before.len + 13]
    for text in alone: check before & text & " .i do sipna" in texts


  test "Repair leaves whole text read, where sentence opens with `.i` or stands in group":
    for text in ["mi klama .i cu cadzu", "coi .suzan. .i ba'e pei", "tu'e la", "la .i mi klama"]:
      let texts = text.textsRepaired
      checkpoint text
      check texts.len > 0
      for repaired in texts:
        checkpoint repaired
        check repaired.isReading
    check "mi klama .i cadzu" in "mi klama .i cu cadzu".textsRepaired


  test "Mark `.i` that stands by mistake goes out, though next sentence holds it":
    check "le . gerku cu klama" in "le .i gerku cu klama".textsRepaired
    check "mi nelci le . zarci" in "mi nelci le .i zarci".textsRepaired


  test "Word `tu'e` belongs to sentence after it, so it goes out or gives place to other word":
    let
      text = "la djan tu'e klama"
      faults = text.faultsText
      texts = text.textsRepaired(faults[0])
    check faults.mapIt(text[it.span]) == [text]
    for repaired in ["la djan klama", "la djan cu klama"]: check repaired in texts


  test "Repair stresses no `.i` after sentence, though whole text then reads":
    let text = "da minde vo .i su'o da zo'u da viska mi"
    check "da minde ba'e .i su'o da zo'u da viska mi".isReading
    check "da minde ba'e .i su'o da zo'u da viska mi" notin text.textsRepaired
    check "da minde vo broda .i su'o da zo'u da viska mi" in text.textsRepaired


  test "Word that no stage reads goes out, or word of class takes its place":
    let
      text = "mi klma le zarci"
      faults = text.faultsText
      texts = text.textsRepaired(faults[0])
    for repair in faults[0].repairs: check text[repair.span] == "klma"
    check "mi broda le zarci" in texts
    check "mi le zarci" in texts


  test "Word that no stage reads has repair beside word that joins or quotes it":
    for (text, repaired) in [
      ("mi cusku zo klma", "mi cusku zo broda"), ("ba'e klma", "ba'e broda"),
      ("klma bu", "broda bu"), ("klma zei broda", "broda zei broda"), ("klma .ui", "broda .ui"),
      ("mi klma si klama", "mi broda si klama"),
    ]:
      checkpoint text
      check repaired in text.textsRepaired


  test "Each repair reads beside word that joins, quotes or erases":
    for text in ["mi cusku zo klma le", "mi klma bu", "mi ba'e klma do", "mi klma si klama",
        "mi le broda sa le do", "mi nelci le broda sa le do"]:
      let texts = text.textsRepaired
      checkpoint text
      check texts.len > 0
      for repaired in texts:
        checkpoint repaired
        check repaired.isReading


  test "Repairs are each change of one word that reads, where word quotes, joins or groups":
    for text in ["zo klma do", "lo'u mi klma le'u cu broda", "mi cusku zo klma le", "mi klma bu",
        "klma zei broda", "le zo gerku cu klama", "la djan tu'e klama"]:
      checkpoint text
      check text.textsRepaired.sorted == text.textsRepairedSlow.sorted


  test "Word that quotes goes out alone, and quotation of `lo'u` takes its end":
    check "le gerku cu klama" in "le zo gerku cu klama".textsRepaired
    check "mi cusku lo'u mi klama le'u" in "mi cusku lo'u mi klama".textsRepaired


  test "Sentence with two words that no stage reads has no repair of one word":
    let faults = "mi klma le zrci .i mi klma".faultsText
    check faults.mapIt(it.repairs.len > 0) == [false, true]


  test "Sentence with fault has its repairs beside other sentence with fault":
    let
      text = "mi nelci le do .i mi klama le"
      faults = text.faultsText
    check faults.len == 2
    check "mi nelci do .i mi klama le" in text.textsRepaired(faults[0])
    check "mi nelci le do .i mi klama le broda" in text.textsRepaired(faults[1])


  test "Quotation of `zoi` that nothing closes, and word that reads as erased, are not repaired":
    # Header names both as cost.
    check "mi cusku zoi gy. hello".textsRepaired.len == 0
    let text = "mi nelci vasi le do"
    for repair in text.faultsText[0].repairs:
      check repair.span.len == 0 or text[repair.span] != "vasi"


  test "Fault that whole text alone shows is found where grammar stops":
    # Each sentence reads alone, and no text ends with `ni'o` (21.1, rule 4).
    for (text, sentence) in [
      ("do sipna .i mi klama ni'o", "i mi klama ni'o"),
      ("do sipna .i mi klama ni'o .i do cadzu .i mi sipna", "ni'o .i do cadzu"),
      ("do sipna .i mi klama ni'o ni'o", "i mi klama ni'o ni'o"),
    ]:
      let faults = text.faultsText
      checkpoint text
      check faults.mapIt(text[it.span]) == [sentence]
      for repaired in text.textsRepaired(faults[0]): check repaired.isReading
    check "do sipna .i mi klama" in "do sipna .i mi klama ni'o".textsRepaired


  test "Such fault stays hidden while other sentence has fault, and shows after its repair":
    let
      text = "mi nelci le do .i mi klama ni'o"
      repaired = "mi nelci do .i mi klama ni'o"
      faults = text.faultsText
    check faults.mapIt(text[it.span]) == ["mi nelci le do"]
    check repaired in text.textsRepaired(faults[0])
    check repaired.faultsText.mapIt(repaired[it.span]) == ["i mi klama ni'o"]


  test "Text that reads whole and not in parts is one sentence":
    let
      reading = "tu'e broda .i le nu broda .i bo broda"
      text = reading & " klma"
      faults = text.faultsText
    check reading.isReading and not ".i le nu broda .i bo broda".isReading
    check faults.mapIt(text[it.span]) == [text]
    check reading in text.textsRepaired(faults[0])


  test "Text that reads has no fault, and nor do words that CLL takes out":
    for text in ["", "mi klama le zarci", "mi klama si cadzu", "mi klama sa mi cadzu",
        "mi nelci le su mi klama", "mi klama fa'o le le"]:
      checkpoint text
      check text.faultsText.len == 0  # 19.13, 19.15
    check "mi nelci le do su mi nelci le do".faultsText.mapIt(it.span.a) == [18]  # 19.13


  test "Word that no stage reads is fault before `su` too, which erases only words":
    check "mi broda su mi klama" in "mi klma su mi klama".textsRepaired
    check "mi klma su mi nelci le do".textsRepaired.len == 0


  test "Repair takes sign as one word, and changes digits of number":
    for text in ["mi pleji $5 le do", "le $5 le", "$5 $6 le do", "le 10 le", "mi nelci le 10%",
        "mi nelci ku 5$"]:
      let faults = text.faultsText
      checkpoint text
      check faults.len == 1 and faults[0].repairs.len > 0
      check text[faults[0].span] == text
      for repaired in text.textsRepaired(faults[0]):
        checkpoint repaired
        check repaired.isReading
        check repaired.count('$') == repaired.count({'5', '6'})


  test "Tree of other text raises error where its words pass end of text":
    expect ValueError: discard "mi klma".faults("mi nelci le do".readTextMarked.toNif)


  test "Mend leaves one space on each side of word, and keeps rest of text":
    let text = "mi  nelci\n le do "
    check text.mend(Repair(span: 11..12)) == "mi  nelci do "
    check text.mend(Repair(span: 11..12), "lo") == "mi  nelci lo do "
    check text.mend(Repair(span: 0 .. -1), "coi") == "coi mi  nelci\n le do "
    check "mi".mend(Repair(span: 2..1), "klama") == "mi klama"



suite "Internal: Laws of Repairs":
  test "Each repair makes text read, and fault of grammar alone has one, over corpora":
    var (count_faults, count_repairs) = (0, 0)
    for (key, text) in textsCorpora():
      checkpoint key
      let faults = text.faultsText
      check (faults.len == 0) == text.isReading
      for fault in faults:
        if fault.repairs.len > 0: inc count_faults
        elif text[fault.span].readTextMarked.units.allIt(it.is_read): fail()
      if faults.len != 1: continue
      count_repairs += faults[0].repairs.len
      for repaired in text.textsRepaired(faults[0]):
        checkpoint repaired
        check repaired.isReading
    check count_faults >= COUNT_FAULTS_LEAST
    check count_repairs >= COUNT_REPAIRS_LEAST


  test "Repairs are each change of one word that reads, over damaged sentences":
    let sentences = sentencesShort()
    for damage in Damage:
      var count = 0
      while count < TEXTS_DAMAGED:
        let
          original = sentences.sample
          text = original.damaged(sentences.sample, damage)
          words = text.readTextMarked.occurrences
        if text.isReading or words.len != text.splitWhitespace.len: continue
        inc count
        checkpoint text
        let faults = text.faultsText
        check faults.len == 1
        check text.textsRepaired(faults[0]).sorted == text.textsRepairedSlow.sorted
