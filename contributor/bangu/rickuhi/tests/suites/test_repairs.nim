## Hold laws of repairs, over corpora of parser and over sentences with one word damaged.
##   No authority numbers these laws, so suites take names of behaviour.
##   Parser decides what reads, so it is reference of each law here.
##     It reads text of each repair, as caller does.
##   Words of each class are few and fixed, since words of one class read alike.
##     Not covered: whether change inside word that reads as several is each one that reads.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, strutils, tables, unittest]

import ricysoho

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/src/ricysoho/lists/cmavo
import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi
import ../../src/rickuhi/repairs


const  #  Bound texts and samples.
  SEED = 0
  TEXTS_DAMAGED = 12  ## Count damaged sentences for each kind of damage.
  TEXTS_QUOTING = 5  ## Count those that hold each quotation too.
  TEXTS_PARTED = 20  ## Count texts of two damaged sentences.
  COUNT_PARTED_LEAST = 10
    ## Require as many of those in parts, with fault past first sentence; 24 seeds gave 18 to 20.
  QUOTATIONS = ["la'o gy a B gy", "lu do klama li'u", "lu do klama"]
    ## List quotations that take place of word in those; text never closes last one.
  LENGTH_DAMAGED = 7  ## Bound words of sentence to damage, since search grows with them.
  CLASSES_ERASING = ["FAhO", "SA", "SI", "SU"]  ## List classes that hide fault, so none repairs it.
  WORDS_CUTTING = ["i", "ni'o"]
    ## List words that cut sentence in two.
    ##   Damaged sentence holds none, since change in one sentence can then repair other one.
  PARAGRAPHS_MANY = 900  ## Count paragraphs that whole tree cannot hold, since parser reads 877.
  TEXTS_QUOTED = 6  ## Count those that stand in quotation and outside, too.
  SENTENCES_MANY = 300  ## Count sentences of long quotation.
  NESTS_MANY = 40  ## Count bridi inside one another that parser refuses.
  CLASSES_BOUND = ["LIhU", "LU", "NIhO", "TO", "TOI", "TUhE", "TUhU"]
    ## List classes that read otherwise where quotation holds sentence.
    ##   Those open or close part that holds sentences, and `.i ni'o` needs one before it (21.1).
  WORDS_BOUND = ["li'u", "lu", "to", "to'i", "toi", "tu'e", "tu'u"]
    ## List words of those but `ni'o`, which opens sentence, so damaged one holds none.
  MARKS_PAIRED = [
    ("\"", "\"", "lu", "li'u"), ("`", "`", "lu", "li'u"), ("“", "”", "lu", "li'u"),
    ("„", "“", "lu", "li'u"), ("«", "»", "lu", "li'u"), ("(", ")", "to", "toi"),
    ("[", "]", "to'i", "toi"),
  ]
    ## List each pair of quote marks or brackets, beside words that it stands for.
  MARKS_TURNING = ["\"", "`", "“"]  ## List marks that open quotation after space or opening mark.
  TEXTS_WAKING = 40  ## Count texts where change can wake word that hides misspelled one.
  COUNT_WAKING_LEAST = 12  ## Require as many of those with fault and repair; run gave 18.
  WORDS_AROUND = ["mi", "cusku", "gy", "zo", "le'u", "cu"]
    ## List words that stand beside quoted word in those.
  COUNT_FAULTS_LEAST = 85  ## Require as many faults of corpora with repair; run gave 95.
  COUNT_REPAIRS_LEAST = 4000  ## Require as many repairs of those; run gave 5,901.


type Damage = enum  ## Define what happens to one word of sentence.
  Drop
  Insert
  Misspell
  Swap


#  Give words of each class, i.e. cmavo of list for each selma'o.
const LUT_WORDS_BY_CLASS = block:
  var lut = {"BRIVLA": @["broda", "brode"], "CMENE": @[".alis.", ".djan."]}.toTable
  for entry in LIST_CMAVO:
    if $entry.selmaho notin CLASSES_ERASING:
      lut[$entry.selmaho] = lut.getOrDefault($entry.selmaho) & entry.word
  lut


func faultsText(text: string): seq[Fault] = text.faults(text.readTextMarked.toNif)
  ## Find faults of lojban text, read through parser.


func isReading(text: string): bool = text.readText.is_read
  ## Test whether parser reads whole text.


func terminal(word: string): Option[Terminal] =
  ## Give class of word, digit among them, which stands for word of `PA` (18.2).
  if word.len == 1 and word[0] in Digits: some("PA".toTerminal) else: word.readWord.toTerminal


func pieces(text: string): seq[string] =
  ## List words of text as writer parts them.
  text.toLowerAscii.split(Whitespace + {'.'}).filterIt(it.len > 0)


func wordFree(text, class: string, before = ""): Option[string] =
  ## Give word of class that ends no quotation of text where it stands after `before`.
  ##   Quotation ends with word after `zoi`, so each word can end one that starts there.
  let
    pieces = text.pieces
    openings = (1..pieces.high).toSeq.filterIt(pieces[it-1] in LUT_WORDS_BY_CLASS["ZOI"])
    is_opening = before.pieces.len > 0 and before.pieces[^1] in LUT_WORDS_BY_CLASS["ZOI"]
    ends = if is_opening: pieces else: openings.mapIt(pieces[it])
  for word in LUT_WORDS_BY_CLASS[class]:
    if word.strip(chars = {'.'}) notin ends: return some(word)


func repaired(text: string, repair: Repair): string =
  ## Make repair with its word, or with word of its class.
  if repair.terminal.isNone or repair.word.len > 0: text.mend(repair)
  else:
    let before = text[0..<repair.span.a]
    text.mend(repair, text.wordFree($repair.terminal.get, before).get)


func textsRepaired(text: string, fault: Fault): seq[string] =
  ## List text with each repair of fault.
  fault.repairs.mapIt(text.repaired(it))


func textsRepaired(text: string): seq[string] =
  ## List text with each repair of its first fault.
  let faults = text.faultsText
  if faults.len > 0: result = text.textsRepaired(faults[0])


func textsRepairedSlow(text: string): seq[string] =
  ## List text with each change of one word that reads, with no regard to where grammar stops.
  ##   Word of text itself counts where other word of its class does not read there.
  let words = text.splitWhitespace
  func add(texts: var seq[string], words: seq[string]) =
    ## Keep change that reads.
    if words.join(" ").isReading: texts.add words.join(" ")

  for at in 0 .. words.len:
    let (left, right) = (words[0..<at], words[at..^1])
    if right.len > 0: result.add left & right[1..^1]
    for class in LUT_WORDS_BY_CLASS.keys:
      let word = text.wordFree(class, left.join(" "))
      if word.isNone: continue
      result.add left & word.get & right
      if right.len > 0: result.add left & word.get & right[1..^1]
    for word in text.pieces.deduplicate:
      let terminal = word.terminal
      if terminal.isNone or $terminal.get in CLASSES_ERASING: continue
      let other = text.wordFree($terminal.get, left.join(" "))
      for rest in [right, right[min(1, right.len)..^1]]:
        if other.isSome and (left & other.get & rest).join(" ").isReading: continue
        result.add left & word & rest
  result = result.deduplicate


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


func written(text, opening, closing, word_opening, word_closing: string): string =
  ## Write words in place of pair of marks, and leave pauses out.
  ##   Opening one follows space, and one mark can stand for both words.
  text.replace(" " & opening, " " & word_opening & " ").replace(closing, " " & word_closing)
    .pieces.join(" ")


func isMarkable(text, closing, word_opening, word_closing: string): bool =
  ## Test whether marks can stand for words of text.
  ##   Mark that turns opens second quotation right after one that opens, so it closes no empty one.
  ##   Mark can neither touch first word after `zoi`, which space or period ends (19.10).
  let words = text.splitWhitespace
  for at in 0..<words.high:
    if words[at+1] != word_closing: continue
    if at > 0 and words[at-1] in LUT_WORDS_BY_CLASS["ZOI"]: return false
    if words[at] == word_opening and closing in MARKS_TURNING: return false
  true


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
    for text in ["mi klama .i cu cadzu", "coi .suzan. .i pei ku", "tu'e la", "la .i mi klama"]:
      let texts = text.textsRepaired
      checkpoint text
      check texts.len > 0
      for repaired in texts:
        checkpoint repaired
        check repaired.isReading
    check "mi klama .i cadzu" in "mi klama .i cu cadzu".textsRepaired


  test "Mark `.i` that stands by mistake goes out, though next sentence holds it":
    check "le .gerku cu klama" in "le .i gerku cu klama".textsRepaired
    check "mi nelci le .zarci" in "mi nelci le .i zarci".textsRepaired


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
      check text.textsRepaired.deduplicate.sorted == text.textsRepairedSlow.sorted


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


  test "Quotation of `zoi` opens and closes with word that it names":
    for (text, repaired) in [
      ("mi cusku zoi gy. hello", "mi cusku zoi gy. hello gy"),
      ("mi cusku zoi gy. hello do", "mi cusku zoi gy. hello gy do"),
      ("mi cusku zoi gy. hello .cy. do", "mi cusku zoi gy. hello .gy. do"),
      ("mi cusku zoi hello .gy. do", "mi cusku zoi gy hello .gy. do"),
      ("mi cusku zoi cy. hello .gy. do", "mi cusku zoi gy. hello .gy. do"),
      ("mi cusku zoi zoi. hello do", "mi cusku zoi zoi. hello zoi do"),
      ("la'o gy. A mlatu la'o gy. B .gy", "la'o gy. A gy mlatu la'o gy. B .gy"),
      ("mi cusku zoi 5 hello do", "mi cusku zoi 5 hello 5 do"),
    ]:
      checkpoint text
      check repaired in text.textsRepaired


  test "Class has its repair beside quotation, though sentence holds its one word":
    let text = "le cipra uc mleca lo du'u do cu mleca la'o gy. 10 % .gy"
    check "le cipra cu mleca lo du'u do cu mleca la'o gy. 10 % .gy" in text.textsRepaired


  test "Repair names word itself only where other word of its class does not read":
    let
      text = "mi cusku zoi by. hello"
      repairs = text.faultsText[0].repairs
    check repairs.mapIt(it.word) == ["by", "by"]
    check repairs.allIt(it.terminal.isSome and $it.terminal.get == "BY")
    check "le ku".faultsText[0].repairs.allIt(it.word == "")

    # Word that sentence holds outside quotation ends none.
    let held = "le gerku ku nelci le nu klama le do".faultsText[0].repairs
    check held.anyIt(it.terminal.isSome and $it.terminal.get == "KU")
    check held.allIt(it.word == "")


  test "List holds each repair once, in order of text":
    for text in ["mi cusku zoi cu sun", "mi pobo klama", "la'o gy. A mlatu la'o gy. B .gy",
        "mi cusku zoi fa'o bu va", "mi cusku zoi fa'o ku"]:
      let
        repairs = text.faultsText[0].repairs
        changes = repairs.mapIt((it.terminal, text.repaired(it).splitWhitespace))
      checkpoint text
      check repairs.len > 0
      check changes.deduplicate == changes
      check repairs.mapIt(it.span.a).isSorted


  test "Repairs are each change of one word that reads, where text names end of quotation":
    for text in ["mi viska la'o gy A b jdice do", "la'o A b gy jdice", "zoi g A gy jdice",
        "mi viska la'o gy A jdice la'o gy B a gy do", "zoi gyr A gy melbi",
        "mi cusku zoi by hello", "mi cusku zoi zoi hello", "mi viska la'o gy", "la'o gy A gy le",
        "le mlatu uc viska le mi cu", "le mlatu uc viska la'o cu A cu", "zo zoi le cu do",
        "mi cusku zoi alis hello do", "mi cusku zoi 5 hello do", "mi cusku zoi si do",
        "mi cusku zoi fa'o do", "mi cusku zoi gy hello si do", "mi cusku gy klma gy",
        "mi cusku zo zoi gy klma gy", "mi cusku zo la'o klma do klma", "zo fa'o klma",
        "mi cusku zo fa'o klma", "mi cusku lo'u do fa'o klma"]:
      checkpoint text
      check text.textsRepaired.deduplicate.sorted == text.textsRepairedSlow.sorted


  test "Word joined to one before it can wake, and hide misspelled word":
    check "mi cusku zoi gy klma gy" in "mi cusku zozoi gy klma gy".textsRepaired
    check "fa'o klma" in "zofa'o klma".textsRepaired


  test "Class right after `zoi` that ends sentence is one whose every word reads there":
    for text in ["mi cusku zoi fa'o bu va", "mi cusku zoi gy. le su"]:
      for repair in text.faultsText[0].repairs:
        if repair.terminal.isNone or repair.word.len > 0: continue
        let class = $repair.terminal.get
        for word in LUT_WORDS_BY_CLASS[class]:
          checkpoint text & " with " & word & " of " & class
          check text.mend(repair, word).isReading


  test "Word that reads as several, or as erased, gives place to one word":
    for (text, repaired) in [
      ("mi pobo klama", "mi klama"), ("mi pobo klama", "mi broda klama"),
      ("zo lo'u line zo le'u", "zo lo'u broda zo le'u"), ("mi nelci le vasi", "mi nelci le broda"),
      ("lao gy. A .gy. melbi", "la'o gy. A .gy. melbi"), ("vasi cu klama", "ce'u cu klama"),
      ("mi klama .i mi nelci le vasi .i do cadzu", "mi klama .i mi nelci le broda .i do cadzu"),
    ]:
      checkpoint text
      check repaired in text.textsRepaired


  test "Erased word that writer parts from others is not repaired":
    # Header names it as cost.
    let text = "mi nelci va si le do"
    for repair in text.faultsText[0].repairs: check text[repair.span] notin ["va", "si"]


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


  test "Sentence that reads in its group and not alone has its repairs there":
    let
      reading = "tu'e broda .i le nu broda .i bo broda"
      text = reading & " klma"
      faults = text.faultsText
    check reading.isReading and not ".i le nu broda .i bo broda".isReading
    check faults.mapIt(text[it.span]) == ["i le nu broda .i bo broda klma"]
    check reading in text.textsRepaired(faults[0])


  test "Sentence that parser refuses for its depth is fault with no repair, found at once":
    let
      nested = "mi djica " & "lo nu mi djica ".repeat(NESTS_MANY) & "do"
      faults = nested.faultsText
    check nested.readText.refusal == RefusalText.Depth
    check faults.mapIt(it.span) == [0 .. nested.high]
    check faults.allIt(it.repairs.len == 0)
    check ("mi klama .i " & nested & " .i do sipna").faultsText.mapIt(it.repairs.len) == [0]

    # Parser refuses 27 open quotations so too, before grammar reads them.
    let quoted = "mi cusku " & "lu mi cusku ".repeat(27) & "le le zarci"
    check quoted.readText.refusal == RefusalText.Depth
    check quoted.faultsText.mapIt(it.repairs.len) == [0]


  test "Text with more paragraphs than parser reads at once has faults of its sentences alone":
    let
      paragraphs = "ni'o mi klama ".repeat(PARAGRAPHS_MANY)
      alone = "ni'o mi nelci le do".faultsText
      beside = (paragraphs & "ni'o mi nelci le do " & paragraphs).faultsText
    check paragraphs.readText.refusal == RefusalText.Depth
    check paragraphs.faultsText.len == 0
    check beside.len == 1
    check beside[0].span == paragraphs.len .. paragraphs.len + alone[0].span.b
    check beside[0].repairs.len >= alone[0].repairs.len


  test "Text that reads has no fault, and nor do words that CLL takes out":
    for text in ["", "mi klama le zarci", "mi klama si cadzu", "mi klama sa mi cadzu",
        "mi nelci le su mi klama", "mi klama fa'o le le"]:
      checkpoint text
      check text.faultsText.len == 0  # 19.13, 19.15
    check "mi nelci le do su mi nelci le do".faultsText.mapIt(it.span.a) == [18]  # 19.13


  test "Word that no stage reads is fault before `su` too, which erases only words":
    check "mi broda su mi klama" in "mi klma su mi klama".textsRepaired
    check "mi klma su mi nelci le do".textsRepaired.len == 0
    for rest in ["su gy", "su gy i"]:
      let texts = ("klma " & rest).textsRepaired
      check "broda " & rest in texts
      check "bu " & rest notin texts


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


  test "Sign that touches `.i` after it stays in its own sentence":
    for text in ["mi ponse $5.i mi nelci le", "mi nelci le $5.i mi klama", "le $5.i mi klama",
        "mi viska nu\n$5.i.", "mi ponse $5.50.i mi nelci le"]:
      checkpoint text
      let texts = text.textsRepaired
      check texts.len > 0
      for repaired in texts: check repaired.isReading
    check "mi ponse $5.i mi nelci le broda" in "mi ponse $5.i mi nelci le".textsRepaired

    # Period inside number parts nothing.
    let text = "le $5.50.i mi klama"
    for repair in text.faultsText[0].repairs:
      if repair.span.len > 0: check text[repair.span] in ["le", "$5.50", "i"]


  test "Tree of other text raises error where its words pass end of text":
    expect ValueError: discard "mi klma".faults("mi nelci le do".readTextMarked.toNif)


  test "Mend leaves one space on each side of word, and keeps rest of text":
    let text = "mi  nelci\n le do "
    check text.mend(Repair(span: 11..12)) == "mi  nelci do "
    check text.mend(Repair(span: 11..12), "lo") == "mi  nelci lo do "
    check text.mend(Repair(span: 0 .. -1), "coi") == "coi mi  nelci\n le do "
    check "mi".mend(Repair(span: 2..1), "klama") == "mi klama"


  test "Period that touches word stays beside word that takes its place":
    let text = "zoi cy. mi .cy. do"
    check text.mend(Repair(span: 4..5), "gy") == "zoi gy. mi .cy. do"
    check text.mend(Repair(span: 12..13), "gy") == "zoi cy. mi .gy. do"
    check text.mend(Repair(span: 12..13), ".alis.") == "zoi cy. mi .alis. do"
    check text.mend(Repair(span: 12..11), "klama") == "zoi cy. mi .klama cy. do"
    check text.mend(Repair(span: 12..13)) == "zoi cy. mi .do"



suite "Internal: Repairs inside Quotation":
  test "Fault of quotation is its one sentence, and each repair makes whole text read":
    for (text, sentence) in [
      ("mi cusku lu mi klama .i mi nelci le do .i do sipna li'u", "i mi nelci le do"),
      ("mi cusku lu mi klama .i mi nelci le do", "i mi nelci le do"),
      ("mi klama to mi nelci le do .i do sipna toi", "mi klama to mi nelci le do"),
      ("tu'e mi klama .i do nelci le do .i do sipna tu'u", "i do nelci le do"),
      # Bridi around quotation ends after it, or other sentence joins that bridi.
      ("lu mi nelci le do .i do sipna li'u cu melbi", "lu mi nelci le do"),
      ("mi cusku lu mi nelci le do .i do sipna li'u .i je mi klama", "mi cusku lu mi nelci le do"),
      # Quotation holds parenthesis around fault, before it or after it.
      ("lu mi klama .i to do sipna .i mi nelci le do .i mi cadzu toi .i do sipna li'u cu melbi",
        "i mi nelci le do"),
      ("lu mi klama .i to do sipna .i mi cadzu toi .i mi nelci le do .i do sipna li'u",
        "i mi nelci le do"),
      ("mi cusku lu mi nelci le do .i to do sipna .i mi cadzu toi do klama li'u",
        "mi cusku lu mi nelci le do"),
    ]:
      let
        faults = text.faultsText
        texts = text.textsRepaired(faults[0])
      checkpoint text
      check faults.mapIt(text[it.span]) == [sentence]
      check text.replace("nelci le do", "nelci do") in texts
      check text.replace("nelci le do", "nelci le broda") in texts
      for repaired in texts:
        checkpoint repaired
        check repaired.isReading


  test "Each sentence of quotation with fault has its own repairs":
    let
      text = "mi cusku lu mi klama .i mi nelci le do .i do sipna .i mi klma do .i do sipna li'u"
      faults = text.faultsText
    check faults.mapIt(text[it.span]) == ["i mi nelci le do", "i mi klma do"]
    check text.replace("le do", "do") in text.textsRepaired(faults[0])
    check text.replace("klma", "broda") in text.textsRepaired(faults[1])


  test "Fault of one sentence hides none of other ones, and each has repairs that it has alone":
    # Break each choice of sentences in each kind of quotation, by grammar and by spelling.
    func written(forms: openArray[string], broken: openArray[int]): seq[string] =
      ## Write sentence of each form, with broken words or with sound ones.
      for k, form in forms:
        let words = if k in broken: ["do broda le", "do klma"] else: ["do broda", "do broda"]
        result.add form % words
    type Change = tuple[at, count: int, terminal: Option[Terminal], word: string]
      ## Define repair by its place in sentence.
    func changes(fault: Fault): seq[Change] =
      ## List repairs inside sentence of fault, by their places there.
      ##   Leave out change of its first word, which can join it to sentence before it.
      for repair in fault.repairs:
        if repair.span.a notin fault.span.a + 1 .. fault.span.b + 1: continue
        result.add (repair.span.a - fault.span.a, repair.span.len, repair.terminal, repair.word)
    for forms in [
      @["mi cusku lu $1", "i $2", "i $1 li'u"],
      @["mi klama to $2", "i $1", "i $2 toi"],
      @["tu'e $1", "i $2", "i $1 tu'u"],
      # Text never closes these two quotations, and closes this one with word of outer one.
      @["mi cusku lu $1", "i do cadzu to $2", "i $1"],
      @["mi cusku lu $2", "i do cadzu to $1", "i $2 li'u"],
      # Sentence closes two quotations, and closes one and opens next one.
      @["mi cusku lu $1", "i do cusku lu $2", "i $1 li'u li'u"],
      @["lu $1", "i $1 li'u .e lu do bajra", "i $1 li'u cu melbi"],
      @["lu $2", "i do bajra li'u .e lu $1", "i $2 li'u cu melbi"],
    ]:
      var alone = newSeq[seq[Change]](forms.len)
      for choice in 1 ..< 1 shl forms.len:
        let
          broken = (0..forms.high).toSeq.filterIt((choice shr it) mod 2 == 1)
          sentences = forms.written(broken)
          text = sentences.join(" .")
          faults = text.faultsText
        checkpoint text
        check faults.mapIt(text[it.span]) == broken.mapIt(sentences[it])
        # Sentence that is broken alone comes before each choice that holds it.
        if broken.len == 1: alone[broken[0]] = faults[0].changes
        for (fault, k) in zip(faults, broken):
          let mended = forms.written(broken.filterIt(it != k)).join(" .")
          check mended in text.textsRepaired(fault)
          check fault.changes == alone[k]


  test "Fault of bridi around quotation shows after it, and each side has repairs":
    for (text, sentences, repaired) in [
      ("mi cusku le lu mi klama .i do sipna li'u", @["i do sipna li'u"], @[
        "mi cusku lu mi klama .i do sipna li'u", "mi cusku le lu mi klama .i do sipna li'u broda"
      ]),
      ("lu mi klama .i do sipna li'u broda cu", @["i do sipna li'u broda cu"], @[
        "lu mi klama .i do sipna li'u broda"
      ]),
      # Bridi holds next quotation too, so its fault shows after that one.
      ("mi cusku lu mi klama .i do sipna li'u .e lu mi cadzu .i do bajra li'u broda",
        @["i do bajra li'u broda"],
        @["mi lu mi klama .i do sipna li'u .e lu mi cadzu .i do bajra li'u broda"]),
      # Quotation around that bridi goes on after it.
      ("mi cusku lu mi nelci le lu do klama .i do sipna li'u .i do bajra li'u",
        @["i do sipna li'u"],
        @["mi cusku lu mi nelci lu do klama .i do sipna li'u .i do bajra li'u"]),
      # Fault shows after first quotation, though bridi holds next one.
      ("le lu mi klama .i do sipna li'u .e lu mi bajra .i do cadzu li'u cu cusku mi",
        @["i do sipna li'u .e lu mi bajra"],
        @["lu mi klama .i do sipna li'u .e lu mi bajra .i do cadzu li'u cu cusku mi"]),
      # Fault inside quotation hides none of bridi around it, nor that one its repairs.
      ("mi cusku le lu mi klama .i mi nelci le do .i do sipna li'u",
        @["i mi nelci le do", "i do sipna li'u"],
        @["mi cusku le lu mi klama .i mi nelci do .i do sipna li'u",
          "mi cusku lu mi klama .i mi nelci le do .i do sipna li'u"]),
      ("lu mi klama .i mi nelci le do .i do sipna li'u broda cu",
        @["i mi nelci le do", "i do sipna li'u broda cu"],
        @["lu mi klama .i mi nelci do .i do sipna li'u broda cu",
          "lu mi klama .i mi nelci le do .i do sipna li'u broda"]),
      ("mi cusku le lu mi klama .i mi nelci le do", @["i mi nelci le do"],
        @["mi cusku le lu mi klama .i mi nelci do"]),
    ]:
      let
        faults = text.faultsText
        texts = faults.mapIt(text.textsRepaired(it)).concat
      checkpoint text
      check faults.mapIt(text[it.span]) == sentences
      for reading in repaired: check reading in texts

    # Fault of quotation inside that one has its own repairs, and nor does later fault hold them.
    let
      text = "mi cusku le lu mi klama .i do cusku le lu do bajra .i do sipna li'u .i do cadzu li'u"
      faults = text.faultsText
    check faults.mapIt(text[it.span]) == @["i do sipna li'u", "i do cadzu li'u"]
    for (fault, before) in [(faults[0], "i do cusku le lu do"), (faults[1], "mi cusku le lu mi")]:
      let start = text.find(before)
      check fault.repairs.anyIt(it.span.b < fault.span.a)
      check fault.repairs.allIt(it.span.a >= fault.span.a or it.span.a in start..start + 40)

    # Sentence that opens quotation and one that closes it can change `.i` between them.
    let
      text_joined = "cusku lu pai .i je to i toi je vasxu ki tavla"
      faults_joined = text_joined.faultsText
      repairs = faults_joined[0].repairs
    check faults_joined.mapIt(text_joined[it.span]) == ["i toi je vasxu ki tavla"]
    check repairs.len > 0
    check repairs.deduplicate == repairs


  test "Fault of words before quotation hides none inside it":
    for (text, sentences, repaired) in [
      ("la .alis. cu cu cusku lu mi klama .i mi nelci le do li'u",
        @["la .alis. cu cu cusku lu mi klama", "i mi nelci le do li'u"],
        @["la .alis. cu cusku lu mi klama .i mi nelci le do li'u",
          "la .alis. cu cu cusku lu mi klama .i mi nelci do li'u"]),
      ("mi cusku lu do cu cu sipna lu mi klama .i mi nelci le do li'u .i do bajra le li'u",
        @["mi cusku lu do cu cu sipna lu mi klama", "i mi nelci le do li'u", "i do bajra le li'u"],
        @["mi cusku lu do cu cu sipna lu mi klama .i mi nelci do li'u .i do bajra le li'u"]),
      # Quotation around that one stands between words that need each other.
      ("mi tavla be lu do cu cu sipna lu mi klama .i mi nelci le do li'u .i do cadzu li'u bei do",
        @["mi tavla be lu do cu cu sipna lu mi klama", "i mi nelci le do li'u"],
        @["mi tavla be lu do cu cu sipna lu mi klama .i mi nelci do li'u .i do cadzu li'u bei do"]),
      ("la .alis. cu cu cusku lu mi klama .i do sipna li'u li'u",
        @["la .alis. cu cu cusku lu mi klama", "i do sipna li'u li'u"],
        @["la .alis. cu cu cusku lu mi klama .i do sipna li'u"]),
      # Words after quotation need those before it, so fault there is not sure.
      ("mi cu cu tavla be lu mi klama .i do sipna li'u bei do",
        @["mi cu cu tavla be lu mi klama"],
        @["mi cu tavla be lu mi klama .i do sipna li'u bei do"]),
    ]:
      let
        faults = text.faultsText
        texts = faults.mapIt(text.textsRepaired(it)).concat
      checkpoint text
      check faults.mapIt(text[it.span]) == sentences
      for reading in repaired: check reading in texts


  test "Repair that joins sentence to one before it breaks no bridi around quotation":
    for text in [
      # `.i bo` needs bridi there, and quotation alone is none.
      "mi klama .i klma lu mi klama .i mi nelci do li'u",
      "lo se cusku be lu coi .i lu coi .i do sipna li'u cu melbi gi'e li'u cu melbi",
    ]:
      let
        faults = text.faultsText
        texts = text.textsRepaired(faults[0])
      checkpoint text
      check faults.len == 1
      check texts.len > 0
      check texts.allIt(it.isReading)


  test "Fault of bridi around quotation has no repair beside one inside its last sentence":
    # Change before quotation repairs first of them alone, as `cusku` taken out does.
    for (last, is_repaired) in [("do sipna", true), ("do nelci le", false), ("do klma", false)]:
      let
        text = "mi cusku lu mi klama .i " & last & " li'u broda"
        faults = text.faultsText
        texts = text.textsRepaired
      checkpoint text
      check faults.mapIt(text[it.span]) == @["i " & last & " li'u broda"]
      check faults[0].repairs.anyIt(it.span.b < faults[0].span.a) == is_repaired
      check ("mi lu mi klama .i " & last & " li'u broda" in texts) == is_repaired
      check texts.allIt(it.isReading)


  test "Repair leaves no end of quotation to grammar, which can move it to earlier word":
    # Quotation is `lu mi` in first one, and ends before `do` in second one.
    for (text, reading) in [
      ("mi cusku le lu mi klama .i do sipna li'u", "mi cusku le lu mi klama .i do sipna"),
      ("mi cusku lu mi nelci le do .i do sipna", "mi cusku lu mi nelci vau do .i do sipna"),
      ("nu lu tu'e do broda .i do broda li'u li'u li'u",
        "nu lu tu'e do broda .i do broda li'u zei li'u"),
    ]:
      checkpoint reading
      check reading.isReading
      check reading notin text.textsRepaired

    # Where no other change repairs it, one that parser reads counts.
    let
      reading = "tu'e broda .i le nu broda .i bo broda"
      broken = reading & " klma"
    check reading in broken.textsRepaired
    # Sentence that reads so has no fault of its own, where other one has.
    for (text, sentence) in [
      ("mi lu do cadzu cu sipna .i do klma", "i do klma"),
      ("mi djuno lo nu lu do broda le .i mi cadzu cu sipna", "mi djuno lo nu lu do broda le"),
    ]:
      checkpoint text
      check text.faultsText.mapIt(text[it.span]) == [sentence]


  test "Whole quotation is one unit where fault lies in no sentence of it alone":
    # Quotation holds no `.i ni'o`, though each of both reads there.
    let
      text = "mi cusku lu .i ni'o mi klama li'u"
      faults = text.faultsText
    check faults.mapIt(it.span) == [0 .. text.high]
    check "mi cusku lu .ni'o mi klama li'u" in text.textsRepaired(faults[0])


  test "Fault past end that grammar gives to open quotation stays in its own sentence":
    # Quotation ends before `cu`, and next sentence stands outside it.
    let
      text = "le nu lu do klama .i do cadzu cu sipna .i mi nelci le do"
      faults = text.faultsText
    check faults.mapIt(text[it.span]) == ["i mi nelci le do"]
    check "le nu lu do klama .i do cadzu cu sipna .i mi nelci do" in text.textsRepaired(faults[0])


  test "Change past word where parser stops repairs quotation, which can end before that word":
    for text in [
      "le nu lu do klama cu melbi noi",
      "lo nu do cusku lu mi klama kei cu melbi le",
      "lu re cu nanmu li'u prami do soi vo'a",  # Change can open quotation that writer closed.
      "mi nelci be to lu do klama bei ti ge",  # Two stand open, and both can end.
      "mi nelci be to to lu do klama cu melbi le",
      "lu le lu ta finpe cu melbi li'u cu",  # Inner one can end, so `li'u` ends outer one.
    ]:
      checkpoint text
      check text.textsRepaired.deduplicate.sorted == text.textsRepairedSlow.sorted


  test "Sentence with quotation that ends before word where parser stops takes no fault of other":
    for (text, sentence, repaired) in [
      ("mi cusku lu le nu lu do klama cu melbi .i mi nelci le do li'u", "i mi nelci le do li'u",
        "mi cusku lu le nu lu do klama cu melbi .i mi nelci do li'u"),
      ("mi cusku lu mi nelci be lu do klama bei do .i mi nelci le do", "i mi nelci le do",
        "mi cusku lu mi nelci be lu do klama bei do .i mi nelci do"),
      ("mi cusku lu do klama .i lo nu do cusku lu mi klama kei cu melbi le li'u .i ti melbi",
        "i lo nu do cusku lu mi klama kei cu melbi le li'u",
        "mi cusku lu do klama .i lo nu do cusku lu mi klama kei cu melbi li'u .i ti melbi"),
      ("mi cusku lu le nu lu mi nelci le mlatu .i ti melbi cu melbi li'u goi cadzu",
        "i ti melbi cu melbi li'u goi cadzu",
        "mi cusku lu le nu lu mi nelci le mlatu .i ti melbi cu melbi li'u doi cadzu"),
    ]:
      let faults = text.faultsText
      checkpoint text
      check faults.mapIt(text[it.span]) == [sentence]
      check repaired in text.textsRepaired(faults[0])

    # Two names alone read in quotation of `lu`, and not in group of `tu'e`.
    let text = "tu'e djan braun .i do klama le tu'u"
    check text.faultsText.mapIt(text[it.span]) == ["tu'e djan braun", "i do klama le tu'u"]


  test "Bridi that waits for word after quotation has fault, though text ends inside quotation":
    let text = "nu lu coi .i coi"
    check text.faultsText.mapIt(text[it.span]) == ["nu lu coi"]
    check "lu coi .i coi" in text.textsRepaired
    # Fault inside quotation comes first, and has its repairs.
    check text in (text & " klma").textsRepaired


  test "Quotation with more paragraphs than parser reads at once has no fault where each reads":
    let text = "mi cusku lu" & " ni'o mi klama".repeat(PARAGRAPHS_MANY) & " li'u"
    check text.readText.refusal == RefusalText.Depth
    check text.faultsText.len == 0


  test "Sentence of quotation is judged after other one, but where it opens quotation":
    # Quotation can open with `.i coi .i je`, and no later sentence can.
    for (text, sentences) in [
      ("mi cusku lu do sipna .i coi .i je mi klama li'u", @["i coi .i je mi klama li'u"]),
      ("mi cusku lu .i coi .i je mi klama .i do broda le li'u", @["i do broda le li'u"]),
      ("mi cusku lu do sipna .i coi .i do je mi klama li'u", @["i do je mi klama li'u"]),
      # Quotation cannot open with `.i ni'o` either, so `klma` does not go out there.
      ("mi cusku lu .i klma ni'o mi klama li'u", @["i klma"]),
    ]:
      let
        faults = text.faultsText
        texts = text.textsRepaired(faults[0])
      checkpoint text
      check faults.mapIt(text[it.span]) == sentences
      check texts.len > 0
      check texts.allIt(it.isReading)


  test "Word that lets quotation end too soon is fault of sentence that opens it":
    # `lu do klama la .alis.` can end there, so `cu cusku` reads, and `li'u` closes nothing.
    let
      text = "lu do klama la .alis. cu cusku .i mi sipna li'u"
      faults = text.faultsText
    check faults.mapIt(text[it.span]) == ["lu do klama la .alis. cu cusku"]
    check "lu do klama sei la .alis. cu cusku .i mi sipna li'u" in text.textsRepaired(faults[0])


  test "Word that closes nothing joins its sentence to those before it, since one can open there":
    for (text, sentences) in [
      ("mi cusku lu mi klama .i do sipna .i mi cadzu toi .i do melbi li'u",
        @["mi cusku lu mi klama .i do sipna .i mi cadzu toi"]),
      # Fault before it ends that run, and none of other ones hides.
      ("mi cusku lu mi klma .i do sipna .i mi cadzu toi .i do nelci le do li'u",
        @["mi cusku lu mi klma", "i do sipna .i mi cadzu toi", "i do nelci le do li'u"]),
      # Run holds quotation that ends before it, and starts at none of its sentences.
      ("mi cusku lu mi klama .i do cusku lu broda .i brode li'u .i do sipna toi li'u",
        @["mi cusku lu mi klama .i do cusku lu broda .i brode li'u .i do sipna toi li'u"]),
      ("mi cusku lu do bajra .i lu broda le .i brode .i brodi li'u .i do sipna toi",
        @["i lu broda le", "i do sipna toi"]),
      ("mi cusku lu mi klma .i mi klama .i do sipna toi li'u",
        @["mi cusku lu mi klma", "i mi klama .i do sipna toi li'u"]),
      # Word stands in other quotation, so run does not leave that one.
      ("mi cusku lu mi klama .i mi cusku lu do sipna toi li'u .i do melbi li'u",
        @["i mi cusku lu do sipna toi li'u"]),
    ]:
      let
        faults = text.faultsText
        at = sentences.mapIt("toi" in it).find(true)
      checkpoint text
      check faults.mapIt(text[it.span]) == sentences
      check text.replace("do sipna", "to do sipna") in text.textsRepaired(faults[at])


  test "Word that closes nothing hides no repair of other sentence":
    block:
      let
        text = "mi cusku lu mi klma .i do sipna li'u toi"
        faults = text.faultsText
      check faults.mapIt(text[it.span]) == ["mi cusku lu mi klma", "i do sipna li'u toi"]
      check faults.allIt(it.repairs.len > 0)

    # Sentence after joined ones stands beside words before first of those.
    let
      text = "mi cusku lu do broda to do brode .i do broda tu'u ni'o do broda tu'u .i do broda li'u"
      faults = text.faultsText
    check faults.mapIt(text[it.span]) ==
        ["mi cusku lu do broda to do brode .i do broda tu'u", "ni'o do broda tu'u"]
    check text.replace("ni'o", "ni'o tu'e") in text.textsRepaired(faults[1])


  test "Repair moves no end of quotation to later one where bridi around it still fails":
    let
      text = "mi cusku lu do broda li'u cu brodi ni'o do broda li'u cu brodi li'u cu brodi"
      faults = text.faultsText
    check faults[0].span.a == 0
    check text.replace("cusku lu", "cusku lu lu") notin text.textsRepaired(faults[0])


  test "Sentence too deep hides no fault of quotation that holds it":
    let
      deep = "i " & "mi djuno lo nu ".repeat(NESTS_MANY) & "mi klama"
      text = "mi cusku lu do sipna ." & deep & " .i do sipna .i mi nelci le do li'u"
      faults = text.faultsText
    check faults.mapIt(text[it.span]) == [deep, "i mi nelci le do li'u"]
    check faults[0].repairs.len == 0
    check text.replace("le do", "do") in text.textsRepaired(faults[1])


  test "Mark `.i` that stands by mistake goes out inside quotation too":
    for (text, repaired) in [
      ("mi cusku lu mi klama .i mi nelci le .i zarci .i do sipna li'u",
        "mi cusku lu mi klama .i mi nelci le .zarci .i do sipna li'u"),
      # Sentence after it is broken too, and closes quotation.
      ("mi cusku lu mi klama .i mi no .i roi batci li'u",
        "mi cusku lu mi klama .i mi no .roi batci li'u"),
    ]:
      checkpoint text
      check repaired in text.textsRepaired


  test "Repair stresses no `.i` after sentence of quotation, and joins no word before it":
    for (sentence, written, joined) in
        [("da vo", " vo .i", " ba'e .i"), ("su'o zo'u broda", ".i su'o", ".bu su'o")]:
      let
        text = "do cusku lu do sipna .i " & sentence & " .i do sipna li'u"
        texts = text.textsRepaired
      checkpoint text
      check texts.len > 0
      check text.replace(written, joined).isReading
      check text.replace(written, joined) notin texts


  test "Repairs are same in quotation and outside, but for words that open or close one":
    func changes(text, before, after: string): seq[string] =
      ## List sentence between two others with each repair, but for those words.
      for repair in text.faultsText.mapIt(it.repairs).concat:
        if repair.terminal.isSome and $repair.terminal.get in CLASSES_BOUND: continue
        result.add text.repaired(repair)[before.len..^(after.len+1)]
      result.sort
    let sentences = sentencesShort()
    for damage in Damage:
      var count = 0
      while count < TEXTS_QUOTED:
        let
          sentence = " .i " & sentences.sample.damaged(sentences.sample, damage)
          (before, after) = ("do sipna", " .i do sipna")
          (before_quoted, after_quoted) = ("do cusku lu do sipna", " .i do sipna li'u")
          (text, text_quoted) =
            (before & sentence & after, before_quoted & sentence & after_quoted)
        # Drawn word can join sentence to one beside it, or open and close part.
        if text.faultsText.mapIt(" ." & text[it.span]) != [sentence]: continue
        if sentence.words.anyIt(sentence[it] in WORDS_BOUND): continue
        inc count
        checkpoint sentence
        check text_quoted.faultsText.mapIt(" ." & text_quoted[it.span]) == [sentence]
        check text_quoted.changes(before_quoted, after_quoted) == text.changes(before, after)


  test "Fault at end of quotation of many sentences has repairs that it has beside one":
    # Search that reads whole quotation for each change does not end here.
    let
      opening = "mi cusku lu mi klama"
      texts = [1, SENTENCES_MANY].mapIt(opening & " .i do sipna".repeat(it) & " .i mi nelci le do")
      repairs = texts.mapIt(it.faultsText[0].repairs)
    check repairs[0].len > 0
    check repairs[0].mapIt((it.terminal, it.span.a - texts[0].len, it.span.len)) ==
        repairs[1].mapIt((it.terminal, it.span.a - texts[1].len, it.span.len))



suite "Internal: Repairs beside Quote Marks":
  test "Mark stays on word beside change, since space before it turns it":
    let text = "mi cusku \"mi klma\" .i do sipna"
    proc mended(sought, word: string, is_added = false): string =
      ## Put word in place of other one, or before it.
      let first = text.find(sought)
      text.mend(Repair(span: first .. (if is_added: first - 1 else: first + sought.high)), word)

    check mended("klma", "klama") == "mi cusku \"mi klama\" .i do sipna"
    check mended("klma", "") == "mi cusku \"mi\" .i do sipna"
    check mended("mi klma", "do", true) == "mi cusku \"do mi klma\" .i do sipna"
    check mended("mi klma", "do") == "mi cusku \"do\" .i do sipna"
    check mended("\" .i", "klama", true) == "mi cusku \"mi klma klama\" .i do sipna"
    check mended("\"mi", "lu", true) == "mi cusku lu \"mi klma\" .i do sipna"
    check text.mend(Repair(span: 10..11)) == "mi cusku \"klma\" .i do sipna"
    check text.mend(Repair(span: 9..9)) == "mi cusku mi klma\" .i do sipna"
    check text.mend(Repair(span: 9..9), "zo") == "mi cusku zo mi klma\" .i do sipna"
    check text.mend(Repair(span: 17..17), "li'u") == "mi cusku \"mi klma li'u .i do sipna"
    check "(«klma»)".mend(Repair(span: 3..6), ".alis.") == "(«.alis.»)"
    # Word after closing mark, or after `lu` itself, takes space.
    check "(mi)klma".mend(Repair(span: 4..7), "klama") == "(mi) klama"
    check "\"lumi klma\"".mend(Repair(span: 3..4), "do") == "\"lu do klma\""
    # Pause goes with word that it touches, where mark stands after both.
    check "\"do .klma\"".mend(Repair(span: 5..8)) == "\"do\""
    check "\"do . .klma.\"".mend(Repair(span: 7..10)) == "\"do.\""
    check "\".alis. klma\"".mend(Repair(span: 8..11)) == "\".alis.\""
    check "\".klma.\"".mend(Repair(span: 2..5), "klama") == "\".klama.\""


  test "Mark is word of its own, beside word or sign that it touches":
    for (text, words) in [
      ("mi pleji ($5) «mi klma»", @["mi", "pleji", "(", "$5", ")", "«", "mi", "klma", "»"]),
      ("\"(-$5.5)\".i do", @["\"", "(", "-$5.5", ")", "\"", "i", "do"]),
    ]:
      checkpoint text
      check text.words.mapIt(text[it]) == words


  test "Repair takes only word of quotation out, where mark after it still closes one":
    for (opening, closing, _, _) in MARKS_PAIRED:
      # Text reads either way, since quotation can end with text, but holds other sentences then.
      let
        text = "mi cusku " & opening & "klma" & closing & " .i do sipna"
        emptied = text.replace("klma", "")
      checkpoint text
      check emptied.isReading
      check (emptied in text.textsRepaired) == (closing notin MARKS_TURNING)


  test "Quotation of `zoi` closes on each side of mark, or in place of it":
    for (opening, closing, _, _) in MARKS_PAIRED:
      let text = "mi cusku " & opening & "zoi gy. sun" & closing & " .i do sipna"
      checkpoint text
      check text.textsRepaired == [
        "zoi sun gy. sun»", "zoi sun. sun»", "zoi gy. gy»", "zoi gy. gy", "zoi gy. sun gy»",
        "zoi gy. sun gy", "zoi gy. sun» gy",
      ].mapIt("mi cusku " & opening & it.replace("»", closing) & " .i do sipna")
    check "mi cusku la'o gy. (Sun)".textsRepaired == [
      "mi cusku la'o gy. gy", "mi cusku la'o gy. (Sun gy", "mi cusku la'o gy. (Sun) gy",
    ]


  test "Repairs beside marks are those beside words for them, over damaged sentences":
    let sentences = sentencesShort().filterIt(it.splitWhitespace.allIt(it notin WORDS_BOUND))
    for k, (opening, closing, word_opening, word_closing) in MARKS_PAIRED:
      for damage in Damage:
        var text = sentences.sample.damaged(sentences.sample, damage)
        while text.isReading or text.splitWhitespace.anyIt(it.isOpening or it in WORDS_BOUND):
          text = sentences.sample.damaged(sentences.sample, damage)
        let
          # Put sentence between other ones of quotation, or alone in it, with and without pauses.
          inner = [
            text, "." & text.replace(" ", " .") & ".", "mi klama .i " & text & " .i coi",
          ][(k + ord(damage)) mod 3]
          marked = "mi cusku " & opening & inner & closing & " .i do sipna"
          worded = marked.written(opening, closing, word_opening, word_closing)
          (faults, faults_worded) = (marked.faultsText, worded.faultsText)
        checkpoint marked
        checkpoint worded
        check faults.len == faults_worded.len
        for (fault, fault_worded) in zip(faults, faults_worded):
          let
            texts = marked.textsRepaired(fault)
              .mapIt(it.written(opening, closing, word_opening, word_closing)).deduplicate
            texts_worded = worded.textsRepaired(fault_worded).mapIt(it.pieces.join(" "))
          for (some, other) in [(texts, texts_worded), (texts_worded, texts)]:
            let lost = some.filterIt(it notin other)
            check not lost.anyIt(it.isMarkable(closing, word_opening, word_closing))


  test "No character that spells word is mark, so search can skip those":
    for character in strutils.Letters + Digits + Whitespace + {'\'', ',', '.'}:
      let text = "mi cusku " & character & "mi klama" & character & " do"
      checkpoint text
      check text.readTextMarked.occurrences.allIt(
        it.reading.toTerminal.isNone or $it.reading.toTerminal.get notin CLASSES_BOUND
      )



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
          is_parted = text.words.len == text.splitWhitespace.len
        # Drawn word can cut sentence in two, and list then repairs each part alone.
        if text.isReading or text.words.anyIt(text[it].isOpening): continue
        inc count
        checkpoint text
        let
          faults = text.faultsText
          (texts, texts_slow) = (text.textsRepaired(faults[0]), text.textsRepairedSlow)
        check faults.len == 1
        if is_parted: check texts.deduplicate.sorted == texts_slow.sorted
        else: check texts_slow.allIt(it in texts)


  test "Repairs are each change of one word that reads, over damaged sentences with quotation":
    let sentences = sentencesShort()
    for quotation in QUOTATIONS:
      let quoting = sentences
        .filterIt("mi" in it.splitWhitespace and it.splitWhitespace.len < 6)
        .mapIt(it.splitWhitespace.mapIt(if it == "mi": quotation else: it).join(" "))
        .filterIt(it.isReading)
      for damage in Damage:
        var count = 0
        while count < TEXTS_QUOTING:
          let text = quoting.sample.damaged(quoting.sample, damage)
          # Drawn word can cut sentence in two there too, or hide fault.
          if text.isReading: continue
          if text.splitWhitespace.anyIt(it.words.len != 1 or it.isOpening or it.isErasing): continue
          inc count
          checkpoint text
          check text.textsRepaired.deduplicate.sorted == text.textsRepairedSlow.sorted


  test "Repairs are each change of one word that reads, where change can wake quoted word":
    var
      random = initRand(SEED)
      count = 0
    for _ in 1..TEXTS_WAKING:
      var words = @[
        random.sample(WORDS_AROUND), random.sample(["zo", "lo'u", "lo'u mi"]),
        random.sample(["fa'o", "la'o", "zoi"]), random.sample(WORDS_AROUND),
      ]
      words.insert("klma", random.rand(words.len))
      let text = words.join(" ")
      if text.faultsText.len == 0: continue
      let texts = text.textsRepairedSlow.sorted
      checkpoint text
      check text.textsRepaired.deduplicate.sorted == texts
      if texts.len > 0: inc count
    check count >= COUNT_WAKING_LEAST


  test "Parts of live text hold faults of whole text, over pairs of damaged sentences":
    let sentences = sentencesShort()
    var count = 0
    for _ in 1..TEXTS_PARTED:
      var pair: array[2, string]
      for sentence in pair.mitems:
        while sentence.isReading:  # Empty one reads, so each is drawn once.
          sentence = sentences.sample.damaged(sentences.sample, rand(Damage))
      let
        text = pair.join(" .i ")
        parts = text.readTextParts.reading
        faults = text.faultsText
      checkpoint text
      check text.faults(parts.toNifParts) == faults
      if parts.tree.children.len > 1 and faults[^1].span.a > pair[0].len: inc count
    checkpoint $count
    check count >= COUNT_PARTED_LEAST
