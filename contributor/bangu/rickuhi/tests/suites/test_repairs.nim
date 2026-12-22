## Hold laws of repairs, over corpora of parser and over sentences with one word damaged.
##   No authority numbers these laws, so suites take names of behaviour.
##   Parser decides what reads, so it is reference of each law here.
##   Words of each class are few and fixed, since grammar sees class alone.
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
  LENGTH_DAMAGED = 8  ## Bound terminals of sentence to damage, since search grows with them.
  NAMES_APART = ["CAI", "DAhO", "FUhO", "I", "NIhO", "UI", "Y"]
    ## List classes that damaged sentence leaves out.
    ##   `.i` and `ni'o` cut it in two, and indicator joins word that damage puts before it.
  COUNT_FAULTS_LEAST = 80  ## Require as many faults of corpora with repair.
  COUNT_REPAIRS_LEAST = 3000  ## Require as many repairs of those.


type  #  Define what happens to one word of sentence, and what suite reads of that word.
  Damage = enum
    Drop
    Insert
    Swap

  UnitText = tuple[terminal: Terminal, start: int, text: string]


const LUT_WORDS_BY_CLASS = block:  ## Give words of each class, whose first cmavo of list serves.
  var lut: Table[string, string]
  for entry in LIST_CMAVO:
    if $entry.selmaho notin lut: lut[$entry.selmaho] = entry.word
  for (class, words) in [
    ("BRIVLA", "broda"), ("BU", "broda bu"), ("CMENE", ".alis."), ("LOhU", "lo'u mi le'u"),
    ("Y", ".y."), ("ZEI", "broda zei broda"), ("ZO", "zo mi"), ("ZOI", "zoi gy. mi .gy."),
  ]: lut[class] = words
  lut


func faultsText(text: string): seq[Fault] = text.readTextMarked.toNif.faults
  ## Find faults of lojban text, read through parser.


func mended(text: string, repair: Repair): string =
  ## Make repair with word of its class.
  text.mend(repair, if repair.terminal.isSome: LUT_WORDS_BY_CLASS[$repair.terminal.get] else: "")


func toUnits(text: string): seq[UnitText] =
  ## Split text into its terminals, each with words that it holds.
  let marked = text.readTextMarked
  for unit in marked.units:
    let (first, last) = (marked.occurrences[unit.words[0]], marked.occurrences[unit.words[^1]])
    result.add (unit.terminal, first.start, text[first.start ..< last.finish])


func repaired(units: seq[UnitText], repair: Repair): string =
  ## Make repair on classes of words alone, as grammar sees it.
  var names: seq[string]
  for unit in units:
    let is_place = unit.start == repair.span.a
    if is_place and repair.terminal.isSome: names.add $repair.terminal.get
    if not is_place or repair.span.len == 0: names.add $unit.terminal
  if units[^1].start < repair.span.a: names.add $repair.terminal.get
  names.join(" ")


func repairedSlow(units: seq[UnitText]): seq[string] =
  ## Try each change of one word at each place, with no regard to where grammar stops.
  let terminals = units.mapIt(it.terminal)
  func add(repaired: var seq[string], tried: seq[Terminal]) =
    ## Keep change that reads.
    if tried.readGrammar.is_read: repaired.add tried.join(" ")

  for at in 0 .. terminals.len:
    let (left, right) = (terminals[0 ..< at], terminals[at..^1])
    if right.len > 0: result.add left & right[1..^1]
    for name in LUT_WORDS_BY_CLASS.keys:
      let terminal = name.toTerminal
      result.add left & terminal & right
      if right.len > 0 and right[0] != terminal: result.add left & terminal & right[1..^1]


func shifted(repairs: seq[Repair], by: int): seq[Repair] =
  ## Move each repair by count of bytes that stand before its text.
  repairs.mapIt(Repair(span: it.span.a + by .. it.span.b + by, terminal: it.terminal))


func sentencesShort(): seq[string] =
  ## List sentences of corpora that read, are short enough to damage, and hold no class apart.
  ##   Text with erased words stays out, since those have no class.
  for (_, text) in textsCorpora():
    if not text.readText.is_read or text.readTextMarked.units.anyIt(not it.is_read): continue
    let terminals = text.toUnits.mapIt(it.terminal)
    if terminals.len in 2 .. LENGTH_DAMAGED and terminals.allIt($it notin NAMES_APART):
      result.add text


proc damaged(units, others: seq[UnitText], damage: Damage): seq[UnitText] =
  ## Drop, insert or swap one random word of sentence, with word of other sentence where needed.
  let at = rand(units.high)
  result = units
  case damage
  of Drop: result.delete at
  of Insert: result.insert(others.sample, at)
  of Swap: result[at] = others.sample



randomize(SEED)



suite "Internal: Repairs of Examples":
  test "Sentence with one fault has each kind of repair":
    let
      text = "mi nelci le do"
      faults = text.faultsText
      texts = faults[0].repairs.mapIt(text.mended(it))
    check faults.len == 1
    check text[faults[0].span] == text
    for repaired in ["mi nelci do", "mi nelci le do broda", "mi nelci le broda"]:
      check repaired in texts
    check "mi nelci le do" notin texts


  test "Sentence beside others has repairs that it has alone":
    let
      before = "mi klama .i "
      alone = "mi nelci le do".faultsText[0]
      beside = (before & "mi nelci le do .i do sipna").faultsText
    check beside.len == 1
    check beside[0].span == before.len - 2 .. alone.span.b + before.len
    check alone.repairs.shifted(before.len).allIt(it in beside[0].repairs)


  test "Word that no stage reads goes out, or word of class takes its place":
    let
      text = "mi klma le zarci"
      repairs = text.faultsText[0].repairs
    check repairs.allIt(text[it.span] == "klma")
    check "mi broda le zarci" in repairs.mapIt(text.mended(it))
    check "mi le zarci" in repairs.mapIt(text.mended(it))


  test "Sentence with two words that no stage reads has no repair of one word":
    let faults = "mi klma le zrci .i mi klma".faultsText
    check faults.mapIt(it.repairs.len > 0) == [false, true]


  test "Fault that whole text alone shows is found where grammar stops":
    # Each sentence reads alone, and no text ends with `ni'o` (21.1, rule 4).
    let text = "do sipna .i mi klama ni'o"
    check "do sipna".faultsText.len == 0
    let faults = text.faultsText
    check faults.mapIt(text[it.span]) == ["i mi klama ni'o"]
    check "do sipna .i mi klama" in faults[0].repairs.mapIt(text.mended(it))


  test "Text that reads has no fault, and nor do words that CLL takes out":
    for text in ["", "mi klama le zarci", "mi klama si cadzu", "mi klama sa mi cadzu",
        "mi nelci le su mi klama", "mi klama fa'o le le"]:
      checkpoint text
      check text.faultsText.len == 0  # 19.13, 19.15
    check "mi nelci le do su mi nelci le do".faultsText.mapIt(it.span.a) == [18]  # 19.13


  test "Repair leaves words of sign together, and changes digits of number":
    for text in ["mi pleji $5 le do", "le $5 le", "le 10 le"]:
      let faults = text.faultsText
      check faults.len == 1 and faults[0].repairs.len > 0
      for repair in faults[0].repairs:
        checkpoint text.mended(repair)
        check text.mended(repair).readText.is_read
        check "$5" notin text or "$5" in text.mended(repair)


  test "Mend leaves one space on each side of word, and keeps rest of text":
    let text = "mi  nelci\n le do "
    check text.mend(Repair(span: 11 .. 12)) == "mi  nelci do "
    check text.mend(Repair(span: 11 .. 12), "lo") == "mi  nelci lo do "
    check text.mend(Repair(span: 0 .. -1), "coi") == "coi mi  nelci\n le do "
    check "mi".mend(Repair(span: 2 .. 1), "klama") == "mi klama"



suite "Internal: Laws of Repairs":
  test "Each repair makes its sentence read, and fault of grammar alone has one, over corpora":
    var (count_faults, count_repairs) = (0, 0)
    for (key, text) in textsCorpora():
      checkpoint key
      let faults = text.faultsText
      check (faults.len == 0) == text.readText.is_read
      for fault in faults:
        let sentence = text[fault.span]
        if fault.repairs.len > 0: inc count_faults
        elif sentence.readTextMarked.units.allIt(it.is_read): fail()
        count_repairs += fault.repairs.len
        for repair in fault.repairs.shifted(-fault.span.a):
          let repaired = sentence.mended(repair)
          checkpoint repaired
          check repaired.readText.is_read
    check count_faults >= COUNT_FAULTS_LEAST
    check count_repairs >= COUNT_REPAIRS_LEAST


  test "Repairs hold each change of one word that reads, and original of damaged sentence":
    let sentences = sentencesShort()
    for damage in Damage:
      var count = 0
      while count < TEXTS_DAMAGED:
        let
          original = sentences.sample.toUnits
          damaged = original.damaged(sentences.sample.toUnits, damage)
          text = damaged.mapIt(it.text).join(" ")
          found = text.readTextMarked
        if found.units.anyIt(not it.is_read) or found.tree.stop.isNone: continue
        inc count
        checkpoint text
        let
          faults = text.faultsText
          repaired = faults[0].repairs.mapIt(text.toUnits.repaired(it))
        check faults.len == 1
        check repaired.sorted == text.toUnits.repairedSlow.sorted
        check original.mapIt(it.terminal).join(" ") in repaired
