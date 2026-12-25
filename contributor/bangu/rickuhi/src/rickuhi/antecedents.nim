## Find sumti that each `ri` of text repeats, i.e. its antecedent, by back-counting of CLL 7.6.
##
##   |--------------|--------------------------------------------------------|-----------------|
##   | Code         | Meaning                                                | CLL             |
##   |--------------|--------------------------------------------------------|-----------------|
##   | references   | each `ri` of text, in order                            | 7.6             |
##   | pronoun      | bytes of `ri` itself                                   | 7.6             |
##   | antecedent   | bytes of sumti that `ri` repeats                       | 7.6             |
##   | RULES_SUMTI  | rules of grammar whose nodes are sumti                 | 21.1, 90 to 97  |
##   | WORDS_KEPT   | cmavo of KOhA that `ri` counts                         | 7.6             |
##   |--------------|--------------------------------------------------------|-----------------|
##
##   Read NIF that parser `ricysoho` writes, whole text or its parts, with its marks of error.
##   Each sumti is one node of tree, with its quantifier, relative clauses and `vu'o`.
##     So `ri` inside relative clause never repeats sumti that clause describes, as 7.10 says.
##     Cost: `ri` finds `re le gerku` alone, and never `le gerku` inside it.
##     Possessor and its clause, as `la .alis. noi melbi` in `le la .alis. noi melbi ku'o gerku`,
##         have no node of their own in rule 111, so search counts both as one sumti.
##   Sumti joined by connective count each, and so does whole (Example 6.59).
##   Sumti that begins last wins, and inner one where two begin together (7.6).
##     Sumti stand in list in order they begin, outer first, so count runs back over that list.
##     Cost: one pass over tree, and one step of count for each sumti still open or subscripted.
##   Bare `ri` is seen through to its antecedent, so later `ri` repeats same sumti (Example 7.33).
##     `re ri` and `ri poi` say more than `ri` does, so each counts as sumti of its own.
##   Quotation of `lu` hides text around it from `ri` inside, and shows its own sumti after (7.6).
##     Quotation with no `li'u` ends where parser ends it.
##   `da'o`, and two `ni'o` or more in one run, cancel each pro-sumti (7.13, 19.3).
##     One `ni'o` does so in speech, i.e. where tree holds any syllable with its time (19.3).
##     So `ri` past them repeats no sumti before them.
##     `no'i` takes back what `ni'o` before it cancelled, and each `no'i` more goes one `ni'o`
##         further back (19.3). Sumti after that `ni'o` count too, since no rule cancels them.
##   `su` erases text before it, and parser keeps erased nodes, so search drops them (19.13).
##
##   CLL leaves five points open, and search takes one reading of each:
##     - 7.6 says `ri` skips most of other KOhA, and names `ti`-series alone as kept.
##       So search keeps `ti`, `ta`, `tu` and `ri`, and skips each other one.
##       Later proposal of BPFK keeps `ce'u`, `ma`, `zo'e` and `zu'i` too (`PROVENANCE.md`).
##     - 7.6 names skipped words alone, and not sumti that extend them, as `re do`.
##       So search counts each such sumti, since it says more than its word does.
##     - 7.6 skips no quotation, and 19.9 says that `ri` after `lo'u ... le'u` goes past it.
##       So Example 19.47 goes against search, which counts each quotation.
##     - 7.6 lets `ri` in quotation repeat sumti of earlier quotation, where both are close.
##       Example 7.48 shows one such pair, and no rule says how close others may stand.
##       So `ri` that finds none in its own quotation finds none at all, in that example too.
##     - 19.3 labels `ni'o` and `no'i` with subscripts, which search reads past.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ricysoho


type  #  Define what search gives, and what it holds as it walks tree.
  Reference* = object  ## Define one `ri` of text, beside sumti that it repeats.
    pronoun*: Slice[int]  ## Hold bytes of `ri` alone, without its subscript.
    antecedent*: Option[Slice[int]]
      ## Hold bytes of sumti that `ri` repeats.
      ##   Empty where no sumti stands that far back, or subscript is no plain number.

  Candidate = object  ## Define one sumti that later `ri` counts.
    referent: Option[Slice[int]]  ## Hold bytes that `ri` repeats here; antecedent for bare `ri`.
    is_complete: bool  ## Tell whether walk left sumti, since `ri` inside it cannot repeat it.

  Room = object  ## Define what `ri` reaches in text, or in quotation open in it.
    floor: int  ## Mark first candidate that `ri` reaches.
    floors_prev: seq[int]  ## Hold floor before each `ni'o`, which `no'i` takes back.

  Search = object  ## Define state of one walk over tree of text.
    terminals: seq[TerminalNif]  ## Hold leaves of tree, in order of text.
    index: int  ## Mark next leaf.
    candidates: seq[Candidate]  ## Hold each sumti so far, in order they begin.
    rooms: seq[Room]  ## Hold room of text, then of each quotation open around next leaf.
    count_topics: int  ## Count `ni'o` that stand in one run right before next leaf.
    topics_cancel: int  ## Count `ni'o` in one run that cancel pro-sumti here.
    references: seq[Reference]


const  #  Name rules and words that search reads.
  RULES_SUMTI = ["sumti", "sumti-1", "sumti-2", "sumti-3", "sumti-4", "sumti-5", "sumti-6"]
  RULE_SIMPLE = "sumti-6"  ## Name rule of sumti that no quantifier or relative clause extends.
  RULE_LETTERS = "lerfu-string"  ## Name rule of letter words, which `ri` skips (7.6).
  RULE_TAIL = "sumti-tail"  ## Name rule that opens with possessor and its relative clause (111).
  RULE_CLAUSES = "relative-clauses"
  RULE_NUMBER = "number"
  RULE_FREE = "free"
  WORD_RI = "ri"
  WORDS_KEPT = [WORD_RI, "ta", "ti", "tu"]
  WORD_TOPIC_NEW = "ni'o"
  WORD_TOPIC_OLD = "no'i"
  TOPICS_CANCEL_WRITTEN = 2  ## Count `ni'o` in one run that cancel pro-sumti in writing (19.3).
  TOPICS_CANCEL_SPOKEN = 1  ## Count as many in speech, whose levels are one fewer (19.3).
  DIGITS = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## List word of each digit, at its value (18.2).
  BACK_MAX = 1_000_000_000  ## Bound subscript, past count of sumti that any text here holds.
  TERMINAL_ERASED = TAG_UNREAD & " " & $Selmaho.Su  ## Name leaf that erases text before it.



#[ Words of Terminal ]#

func isRead(terminal: TerminalNif): bool = not terminal.terminal.startsWith(TAG_UNREAD)
  ## Test whether grammar read terminal, rather than passed its words by.


func isSelmaho(terminal: TerminalNif, selmaho: Selmaho): bool = terminal.terminal == $selmaho
  ## Test whether terminal is of selma'o.


func indexTail(terminal: TerminalNif): int =
  ## Count words that terminal quotes, or joins into one letter or one brivla.
  ##   Words past them are its indicators, `da'o` among them (19.3).
  ##   Words of `ba'e` before cmavo count here too.
  func indexPast(selmaho: Selmaho): int =
    ## Count words up to last one of selma'o, that one included.
    for k in 0 ..< terminal.words.len:
      if terminal.words[k].letters.selmaho == some(selmaho): result = k + 1

  if terminal.isSelmaho(Selmaho.Zo):
    while terminal.words[result].letters.selmaho != some(Selmaho.Zo): inc result
    result += 2
  elif terminal.isSelmaho(Selmaho.Zoi):
    var letters: seq[string]
    for word in terminal.words: letters.add word.letters
    result = letters.indexQuoted + 2
  elif terminal.isSelmaho(Selmaho.Lohu): result = indexPast(Selmaho.Lehu)
  elif terminal.isSelmaho(Selmaho.Bu): result = indexPast(Selmaho.Bu)
  elif terminal.isSelmaho(Selmaho.Zei): result = indexPast(Selmaho.Zei) + 1


func isCancelling(terminal: TerminalNif): bool =
  ## Test whether `da'o` stands among indicators of terminal.
  if not terminal.isRead: return false
  for k in terminal.indexTail ..< terminal.words.len:
    if terminal.words[k].letters.selmaho == some(Selmaho.Daho): return true


func isTopic(terminal: TerminalNif, word: string): bool =
  ## Test whether terminal opens topic with word, i.e. `ni'o` or `no'i`, both of NIhO.
  terminal.isSelmaho(Selmaho.Niho) and terminal.words.anyIt(it.letters == word)


func wordKoha(node: Node, terminals: openArray[TerminalNif]): Option[WordNif] =
  ## Get cmavo of KOhA that simple sumti is, where it is one.
  if not node.children[0].is_terminal: return
  template terminal: untyped = terminals[node.children[0].at]
    ## Alias leaf of cmavo, which `let` would copy.
  if not terminal.isSelmaho(Selmaho.Koha): return
  for word in terminal.words:
    if word.letters.selmaho == some(Selmaho.Koha): return some(word)


func digit(terminal: TerminalNif): Option[int] =
  ## Get value of digit, spelled as cmavo or as numeral.
  if not terminal.isSelmaho(Selmaho.Pa): return
  for word in terminal.words:
    let value = DIGITS.find(word.letters)
    if value >= 0: return some(value)
    if word.letters.len == 1 and word.letters[0] in {'0'..'9'}:
      return some(ord(word.letters[0]) - ord('0'))


func isSubscript(node: Node, terminals: openArray[TerminalNif]): bool =
  ## Test whether node is free modifier that `xi` opens (19.6).
  not node.is_terminal and node.rule == RULE_FREE and node.children[0].is_terminal and
    terminals[node.children[0].at].isSelmaho(Selmaho.Xi)


func isPossessor(node: Node): bool =
  ## Test whether node opens with possessor that relative clause describes.
  node.rule == RULE_TAIL and node.children.len > 1 and not node.children[0].is_terminal and
    node.children[0].rule == RULE_SIMPLE and not node.children[1].is_terminal and
    node.children[1].rule == RULE_CLAUSES


func countBack(node: Node, terminals: openArray[TerminalNif]): Option[int] =
  ## Read how many sumti `ri` counts back, i.e. 1 with no subscript.
  ##   Empty where subscript is no plain number, as letter or `ro`.
  ##   First subscript alone counts, since later one is subscript of it (18.13).
  let subscripts = node.children.filterIt(it.isSubscript(terminals))
  if subscripts.len == 0: return some(1)
  for number in subscripts[0].children:
    if number.is_terminal or number.rule != RULE_NUMBER: continue
    var count = 0
    for part in number.children:
      let digit = (if part.is_terminal: terminals[part.at].digit else: none(int))
      if digit.isNone: return
      count = min(count * 10 + digit.get, BACK_MAX)
    return some(count)



#[ Walk over Tree ]#

func antecedent(search: Search, count: int): Option[Slice[int]] =
  ## Find sumti that stands `count` complete sumti back.
  ##   Empty where text, or quotation around `ri`, holds fewer.
  var left = count
  for k in countdown(search.candidates.high, search.rooms[^1].floor):
    if not search.candidates[k].is_complete: continue
    dec left
    if left == 0: return search.candidates[k].referent


func pass(search: var Search) =
  ## Step over next leaf, and do what its cmavo do to each sumti before it.
  ##   Raise `ValueError` where grammar has no class of its name, which `toTree` lets pass.
  template terminal: untyped = search.terminals[search.index]
    ## Alias next leaf, which `let` would copy.
  template room: untyped = search.rooms[^1]
    ## Alias innermost room, so that each change lands in search.
  if terminal.isRead: discard terminal.terminal.toTerminal
  if terminal.terminal == TERMINAL_ERASED:
    search.candidates.setLen 0
    search.references.setLen 0
    search.rooms = @[Room()]

  # Keep floor before each `ni'o`, so that `no'i` can take it back.
  if terminal.isTopic(WORD_TOPIC_NEW):
    inc search.count_topics
    room.floors_prev.add room.floor
    if search.count_topics >= search.topics_cancel: room.floor = search.candidates.len
  else: search.count_topics = 0
  if terminal.isTopic(WORD_TOPIC_OLD) and room.floors_prev.len > 0:
    room.floor = room.floors_prev.pop
  if terminal.isCancelling: room = Room(floor: search.candidates.len)
  inc search.index


func walk(search: var Search, node: Node, is_core = false) =
  ## Walk node in order of text, and add each sumti as it begins.
  ##   `is_core` marks sumti that quantifier or relative clause around it extends.
  ##     Whole counts, and core does not.
  if node.is_terminal:
    search.pass
    return
  let
    is_sumti = node.rule in RULES_SUMTI and node.stop.isNone
    count_inner = node.children.countIt(not it.is_terminal and it.rule in RULES_SUMTI)
    is_extending = is_sumti and node.rule != RULE_SIMPLE and count_inner == 1

  # Pass through rule that adds no word, so one sumti counts once.
  if is_extending and node.children.len == 1:
    search.walk(node.children[0], is_core)
    return

  # Find antecedent of `ri` before `ri` itself counts.
  #   NIF spells each word as lists do, with no capital of stress and no comma.
  let
    is_simple = is_sumti and node.rule == RULE_SIMPLE
    word = (if is_simple: node.wordKoha(search.terminals) else: none(WordNif))
    is_ri = word.isSome and word.get.letters == WORD_RI
  var referent = none(Slice[int])
  if is_ri:
    let count = node.countBack(search.terminals)
    if count.isSome: referent = search.antecedent(count.get)
    search.references.add Reference(
      pronoun: word.get.start ..< word.get.finish, antecedent: referent
    )

  # Add sumti where it begins, so list keeps order of beginnings.
  let
    is_letters = is_simple and not node.children[0].is_terminal and
      node.children[0].rule == RULE_LETTERS
    is_skipped = is_letters or (word.isSome and word.get.letters notin WORDS_KEPT)
    is_possessor = node.isPossessor
    is_counted = is_possessor or (is_sumti and not is_core and not is_skipped)
    closing = (if is_possessor: 1 else: node.children.high)  # Child that completes sumti.
    (first, at) = (search.index, search.candidates.len)
  if is_counted: search.candidates.add Candidate()

  # Walk what node holds, with room of its own from `lu` to right before `li'u`.
  #   So `da'o` after `lu` cancels inside quotation, and `da'o` after `li'u` outside.
  #   Leaf of `su` drops each room but one, and then none is left to drop here.
  #   Sumti completes with its last word, so that `ri` after it can repeat it.
  let depth = search.rooms.len
  for k, child in node.children:
    let name = (if child.is_terminal: search.terminals[child.at].terminal else: "")
    if name == $Selmaho.Lihu: search.rooms.setLen min(depth, search.rooms.len)
    if name == $Selmaho.Lu: search.rooms.add Room(floor: search.candidates.len)
    search.walk(child, is_core = is_extending or (is_possessor and k == 0))
    if not is_counted or k != closing: continue
    if not is_ri:
      let (opener, closer) = (search.terminals[first], search.terminals[search.index - 1])
      referent = some(opener.words[0].start ..< closer.words[^1].finish)
    search.candidates[at] = Candidate(referent: referent, is_complete: true)
  search.rooms.setLen min(depth, search.rooms.len)



#[ References ]#

func references*(nif: string): seq[Reference] =
  ## Find each `ri` of text, beside sumti that it repeats, i.e. its antecedent.
  ##   Read NIF that `toNif` or `toNifParts` of parser writes, with or without marks of error.
  ##   Bytes count in text that parser read, so `text[antecedent.get]` gives words of sumti.
  ##   Quotation of word, as `zo ri`, holds no pronoun, so it has no entry.
  ##   Tree of speech is one that holds syllable, pause or gap with its time, as `mend` gives it.
  ##   Raise `ValueError` where NIF does not read, or its tree does not follow grammar.
  ##     Leaf whose words parser cannot write, as `ZO` of one word, is out of scope.
  var
    search = Search(rooms: @[Room()])
    trees: seq[Node]
  for node in nif.readModule:
    if not node.text.startsWith('.'): trees.add node.toTree(search.terminals)

  # Tell speech from writing by whole text, since one `ni'o` can stand before first syllable.
  let is_spoken = search.terminals.anyIt(it.words.anyIt(it.leaves.len > 0))
  search.topics_cancel = if is_spoken: TOPICS_CANCEL_SPOKEN else: TOPICS_CANCEL_WRITTEN
  for tree in trees: search.walk(tree)
  search.references
