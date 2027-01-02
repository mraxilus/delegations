## Find sumti that each pronoun of text repeats, i.e. its antecedent, by rules of CLL.
##
##   |---------------------|-------------------------------------------------|-----------------|
##   | Code                | Meaning                                         | CLL             |
##   |---------------------|-------------------------------------------------|-----------------|
##   | references          | each pronoun that caller asks for, in order     | 7.1             |
##   | KindPronoun.Ri      | `ri`, which counts sumti back                   | 7.6             |
##   | KindPronoun.Letter  | letter words of one sumti, as `dy` or `ty. my`  | 17.9            |
##   | pronoun             | bytes of `ri` or of letter words themselves     | 7.6, 17.9       |
##   | antecedent          | bytes of sumti that pronoun repeats             | 7.6, 17.9       |
##   | initials            | initials of words of sumti, which letters spell | 17.9            |
##   | WORDS_KEPT          | cmavo of KOhA that `ri` counts                  | 7.6             |
##   |---------------------|-------------------------------------------------|-----------------|
##
##   Read NIF that parser `ricysoho` writes, whole text or its parts, with its marks of error.
##   This module counts back for `ri` and letter words, and joins what two other searches find.
##     `bridi` finds what holds `vo'a` or `ke'a`, and `utterances` finds sentence before `di'u`.
##
##   Rule of `ri` counts back, and points below hold for it.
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
##   Rule of letter words has two parts (17.9), and quotation hides nothing from either one.
##     `goi` assigns letters to sumti beside them, on either side (Example 17.22).
##       Assignment counts from its `goi` on, and letters that open sumti take it at once.
##       Pronoun beside `goi`, as `ri goi dy`, gives sumti that it repeats, and not itself.
##       `da'o` and `ni'o` cancel that as they cancel sumti for `ri`, and `no'i` takes it back.
##     Letters with no assignment repeat last name or description that they spell (Example 17.23).
##       One letter spells main word of it, and more letters spell its last words (17.24).
##       So `ny` repeats `lo crino nixli`, and `cy` does not; description of event has no letter.
##       CLL says that sumti begins with that letter, and so names its first word instead.
##       Cost: search leaves words of book, since writers mean main word (`PROVENANCE.md`).
##     Such sumti ends with its main word, and what `be` adds, so its relative clause can use it.
##     Name right after `doi` or `coi` is no sumti, so letters reach it only where `la` opens it.
##     Cost: letters that repeat nothing walk back over each name of text.
##
##   CLL leaves five points of `ri` open, and search takes one reading of each:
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

import std/[algorithm, options, sequtils, strutils, tables]

import ricysoho except rule

import ./[bridi, pronouns, utterances]


type  #  Define what search holds as it walks tree.
  Candidate = object  ## Define one sumti that later `ri` counts.
    referent: Option[Slice[int]]  ## Hold bytes that `ri` repeats here; antecedent for bare `ri`.
    is_complete: bool  ## Tell whether walk left sumti, since `ri` inside it cannot repeat it.

  Name = object  ## Define one name or description, which later letter words can spell.
    first: int  ## Mark leaf that opens it.
    finish: int  ## Mark leaf after its main word and what `be` adds.
    initials: string  ## Hold initial of each word, main word last.

  Assignment = object  ## Define letter words that `goi` assigns.
    letters: string  ## Hold letter words as list of cmavo spells them.
    referent: Slice[int]  ## Hold bytes of sumti that they stand for.

  Room = object  ## Define what pronoun reaches in text, or in quotation open in it.
    floor: int  ## Mark first candidate that `ri` reaches, or first assignment in force.
    floors_prev: seq[int]  ## Hold floor before each `ni'o`, which `no'i` takes back.

  Search = object  ## Define state of one walk over tree of text.
    kinds: set[KindPronoun]  ## Hold pronouns that caller asks for.
    terminals: seq[TerminalNif]  ## Hold leaves of tree, in order of text.
    index: int  ## Mark next leaf.
    candidates: seq[Candidate]  ## Hold each sumti so far, in order they begin.
    names: seq[Name]  ## Hold each name and description so far, in order they begin.
    assignments: seq[Assignment]  ## Hold each assignment so far, in order of text.
    rooms: seq[Room]  ## Hold room of text, then of each quotation open around next leaf.
    room_letters: Room  ## Hold room of assignments, which no quotation bounds.
    count_topics: int  ## Count `ni'o` that stand in one run right before next leaf.
    topics_cancel: int  ## Count `ni'o` in one run that cancel pro-sumti here.
    references: seq[Reference]


const  #  Name rules and words that search reads.
  RULE_LETTERS = LUT_NUMBER_BY_RULE["lerfu-string"]
    ## Name rule of letter words, which `ri` skips (7.6).
  RULE_SELBRI = LUT_NUMBER_BY_RULE["selbri"]
  RULE_INVERTED = LUT_NUMBER_BY_RULE["selbri-2"]
    ## Name rule whose `co` puts main word first (5.8).
  RULE_UNIT = LUT_NUMBER_BY_RULE["tanru-unit"]
    ## Name rule whose `cei` assigns pro-bridi to its first child.
  RULE_UNIT_INNER = LUT_NUMBER_BY_RULE["tanru-unit-2"]
    ## Name rule of one word, or of `nu`, `me` or `moi` with theirs.
  RULES_BARE = [LUT_NUMBER_BY_RULE["linkargs"], LUT_NUMBER_BY_RULE["tag"], RULE_FREE]
    ## Name rules in selbri that hold none of its words.
  SELMAHOS_BARE = [Selmaho.Nu, Selmaho.Me, Selmaho.Moi, Selmaho.Nuha]
    ## Name selma'o whose selbri says more than any word in it, as `nu` of event does.
  TERMINALS_NAMING = [
    $TERMINAL_BRIVLA, $TERMINAL_CMENE, $Selmaho.Goha, $Selmaho.Zei,
  ]
    ## Name leaves whose first word gives initial.
  LETTER_BARE = '?'  ## Stand for initial of such selbri, which no letter word spells.
  WORD_RI = "ri"
  WORD_ASSIGN = "goi"
  WORDS_KEPT = [WORD_RI, "ta", "ti", "tu"]
  WORD_TOPIC_NEW = "ni'o"
  WORD_TOPIC_OLD = "no'i"
  TOPICS_CANCEL_WRITTEN = 2  ## Count `ni'o` in one run that cancel pro-sumti in writing (19.3).
  TOPICS_CANCEL_SPOKEN = 1  ## Count as many in speech, whose levels are one fewer (19.3).



#[ Words of Terminal ]#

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


func isPossessor(node: Node): bool =
  ## Test whether node opens with possessor that relative clause describes.
  node.isRule(RULE_TAIL) and node.children.len > 1 and node.children[0].isRule(RULE_SIMPLE) and
    node.children[1].isRule(RULE_CLAUSES)



#[ Letters and Initials ]#

func wordsBare(terminal: TerminalNif): seq[WordNif] =
  ## List words of leaf without `ba'e` before them, and without indicators after them.
  let tail = terminal.indexTail
  for k, word in terminal.words:
    if word.letters.selmaho == some(Selmaho.Bahe): continue
    if k >= tail and result.len > 0: return
    result.add word


func initials(node: Node, terminals: openArray[TerminalNif]): string =
  ## Write initial of each word of selbri or name, main word last.
  if node.is_terminal:
    template terminal: untyped = terminals[node.at]
      ## Alias leaf, which `let` would copy.
    let words = terminal.wordsBare
    if words.len > 0 and terminal.terminal in TERMINALS_NAMING: result.add words[0].letters[0]
    return
  if node.isRule(RULES_BARE): return
  if node.isRule(RULE_UNIT_INNER):
    node.walkChildren(k, child):
      if child.is_terminal and SELMAHOS_BARE.anyIt(terminals[child.at].isSelmaho(it)):
        return $LETTER_BARE
  if node.isRule(RULE_UNIT): return node.children[0].initials(terminals)
  if node.isRule(RULE_INVERTED) and node.children.len > 1:
    return node.children[^1].initials(terminals) & node.children[0].initials(terminals)
  node.walkChildren(k, child): result.add child.initials(terminals)


func isLetters(node: Node): bool =
  ## Test whether node is simple sumti of letter words.
  node.isRule(RULE_SIMPLE) and node.children[0].isRule(RULE_LETTERS)


func isPronoun(node: Node, terminals: openArray[TerminalNif]): bool =
  ## Test whether node is simple sumti of letter words or of `ri` alone.
  if not node.isRule(RULE_SIMPLE): return
  let word = node.wordKoha(terminals)
  node.isLetters or (word.isSome and word.get.letters == WORD_RI)


func isAssigning(node: Node, at: int): bool =
  ## Test whether child `at` of node holds relative clauses of sumti before it, where `goi` stands.
  if at == 0 or not node.children[at].isRule(RULE_CLAUSES): return
  node.isRule(RULE_TAIL_INNER) or (
    (node.isRule(RULE_TAIL) or node.isRule(RULES_SUMTI)) and not node.children[0].is_terminal
  )


func lettersWritten(node: Node, terminals: openArray[TerminalNif]): string =
  ## Write cmavo of letter words and of subscript after them, as assignment holds them.
  var words: seq[string]
  for child in node.children:
    if not child.isRule(RULE_LETTERS) and not child.isSubscript(terminals): continue
    for leaf in child.leaves: words.add terminals[leaf].wordsBare.mapIt(it.letters)
  words.join(" ")


func initialsSpelled(node: Node, terminals: openArray[TerminalNif]): string =
  ## Write initials that letter words spell, i.e. consonant of `dy` and vowel of `.abu`.
  ##   Empty where one of them spells none, as digit, `ga'e` or subscript.
  node.walkChildren(k, child):
    if child.isSubscript(terminals): return
  for leaf in node.children[0].leaves:
    let
      words = terminals[leaf].wordsBare
      len_spelling =
        if terminals[leaf].isSelmaho(Selmaho.By): 2
        elif terminals[leaf].isSelmaho(Selmaho.Bu): 1
        else: 0
    if words[0].letters.len != len_spelling: return ""
    result.add words[0].letters[0]



#[ Walk over Tree ]#

func core(node: Node): lent Node =
  ## Get simple sumti where node adds no word to it, else node that adds one.
  ##   `lent` saves copy of all that node holds, which can be whole quotation.
  if node.is_terminal or node.isRule(RULE_SIMPLE) or node.children.len != 1: return node
  node.children[0].core


func read(search: Search, node: Node, name: var Name) =
  ## Read name or description that sumti opens with, past its gadri, quantifier and possessor.
  for child in node.children:
    if child.is_terminal and search.terminals[child.at].terminal == $TERMINAL_CMENE or
        child.isRule(RULE_SELBRI):
      name.initials.add child.initials(search.terminals)
      name.finish = child.leaves[^1] + 1
    elif child.isRule(RULE_TAIL, RULE_TAIL_INNER): search.read(child, name)


func antecedentLetters(search: Search, node: Node): Option[Slice[int]] =
  ## Find sumti that letter words stand for, by assignment first and by initials else (17.9).
  let written = node.lettersWritten(search.terminals)
  for k in countdown(search.assignments.high, search.room_letters.floor):
    if search.assignments[k].letters == written: return some(search.assignments[k].referent)
  let spelled = node.initialsSpelled(search.terminals)
  if spelled.len == 0: return
  for k in countdown(search.names.high, 0):
    template name: untyped = search.names[k]
      ## Alias name, which `let` would copy.
    if name.finish > search.index or not name.initials.endsWith(spelled): continue
    return some((name.first ..< name.finish).bytes(search.terminals))


func antecedent(search: Search, count: int): Option[Slice[int]] =
  ## Find sumti that stands `count` complete sumti back.
  ##   Empty where text, or quotation around `ri`, holds fewer.
  var left = count
  for k in countdown(search.candidates.high, search.rooms[^1].floor):
    if not search.candidates[k].is_complete: continue
    dec left
    if left == 0: return search.candidates[k].referent


func referentPronoun(search: Search, node: Node): Option[Slice[int]] =
  ## Find sumti that `ri` or letter words would repeat right here.
  if node.isLetters: return search.antecedentLetters(node)
  let count = node.subscript(search.terminals)
  if count.isSome: search.antecedent(count.get) else: none(Slice[int])


func assign(search: var Search, node: Node, at: int) =
  ## Keep what `goi` in child `at` of node assigns, to letter words on either side of it.
  ##   Pronoun on one side gives sumti that it repeats, and never itself.
  template left: untyped = node.children[0].core  ## Alias sumti, which `let` can copy.
  var leaves: seq[int]
  for k in 0..<at:
    let is_joining = node.children[k].is_terminal and
      search.terminals[node.children[k].at].isSelmaho(Selmaho.Vuho)
    if not is_joining: leaves.add node.children[k].leaves
  var owner = some((leaves[0]..leaves[^1]).bytes(search.terminals))
  if node.isRule(RULE_TAIL_INNER):  # Gadri stands outside node, so find name that ends here.
    let ending = search.names.filterIt(it.finish == leaves[^1] + 1)
    if ending.len == 0: return
    owner = some((ending[^1].first ..< ending[^1].finish).bytes(search.terminals))
  if left.isPronoun(search.terminals): owner = search.referentPronoun(left)

  # Read each clause, since `zi'e` can put other ones before that of `goi`.
  node.children[at].walkChildren(i, clause):
    if not clause.isRule(RULE_CLAUSE): continue
    let opener = search.terminals[clause.children[0].leaves[0]]
    if opener.wordsBare[0].letters != WORD_ASSIGN: continue
    var term = none(int)
    clause.walkChildren(k, child):
      if term.isNone and not child.is_terminal and not child.isRule(RULE_FREE): term = some(k)
    if term.isNone: continue
    template right: untyped = clause.children[term.get].core  ## Alias sumti, as `left` does.
    let
      inside = right.leaves
      other =
        if right.isPronoun(search.terminals): search.referentPronoun(right)
        else: some((inside[0]..inside[^1]).bytes(search.terminals))
    if right.isLetters and owner.isSome:
      search.assignments.add Assignment(
        letters: right.lettersWritten(search.terminals), referent: owner.get
      )
    elif left.isLetters and other.isSome:
      search.assignments.add Assignment(
        letters: left.lettersWritten(search.terminals), referent: other.get
      )


func move(room: var Room, terminal: TerminalNif, count: int, is_cancel: bool) =
  ## Move floor of room as leaf says, where list that room bounds holds `count` entries.
  ##   Keep floor before each `ni'o`, so that `no'i` can take it back.
  if terminal.isTopic(WORD_TOPIC_NEW):
    room.floors_prev.add room.floor
    if is_cancel: room.floor = count
  if terminal.isTopic(WORD_TOPIC_OLD) and room.floors_prev.len > 0:
    room.floor = room.floors_prev.pop
  if terminal.isCancelling: room = Room(floor: count)


func pass(search: var Search) =
  ## Step over next leaf, and do what its cmavo do to each sumti before it.
  ##   Raise `ValueError` where grammar has no class of its name, which `toTree` lets pass.
  template terminal: untyped = search.terminals[search.index]
    ## Alias next leaf, which `let` would copy.
  if terminal.isRead: discard terminal.terminal.toTerminal
  if terminal.terminal == TERMINAL_ERASED:
    search.candidates.setLen 0
    search.references.setLen 0
    search.names.setLen 0
    search.assignments.setLen 0
    search.rooms = @[Room()]
    search.room_letters = Room()

  # Move what later pronouns reach, since `ni'o`, `no'i` and `da'o` say so.
  if terminal.isTopic(WORD_TOPIC_NEW): inc search.count_topics
  else: search.count_topics = 0
  let is_cancel = search.count_topics >= search.topics_cancel
  search.rooms[^1].move(terminal, search.candidates.len, is_cancel)
  search.room_letters.move(terminal, search.assignments.len, is_cancel)
  inc search.index


func walk(search: var Search, node: Node, is_core = false) =
  ## Walk node in order of text, and add each sumti as it begins.
  ##   `is_core` marks sumti that quantifier or relative clause around it extends.
  ##     Whole counts, and core does not.
  if node.is_terminal:
    search.pass
    return
  let
    is_sumti = node.isRule(RULES_SUMTI)
    count_inner = node.children.countIt(it.isRule(RULES_SUMTI))
    is_extending = is_sumti and not node.isRule(RULE_SIMPLE) and count_inner == 1

  # Pass through rule that adds no word, so one sumti counts once.
  if is_extending and node.children.len == 1:
    search.walk(node.children[0], is_core)
    return

  # Find antecedent of `ri` before `ri` itself counts.
  #   NIF spells each word as lists do, with no capital of stress and no comma.
  let
    is_simple = node.isRule(RULE_SIMPLE)
    word = (if is_simple: node.wordKoha(search.terminals) else: none(WordNif))
    is_ri = word.isSome and word.get.letters == WORD_RI
  var referent = none(Slice[int])
  if is_ri:
    let count = node.subscript(search.terminals)
    if count.isSome: referent = search.antecedent(count.get)
    if KindPronoun.Ri in search.kinds:
      search.references.add Reference(
        kind: KindPronoun.Ri, pronoun: word.get.start ..< word.get.finish, antecedent: referent
      )

  # Read letter words by assignment and names before them, and keep name that sumti adds.
  #   Letter words that open sumti take what `goi` after them assigns, so that comes first.
  let
    is_letters = is_simple and node.isLetters
    is_reading = KindPronoun.Letter in search.kinds
  if is_reading and node.children.len > 1 and node.children[0].core.isLetters:
    for k in 1..node.children.high:
      if node.isAssigning(k): search.assign(node, k)
  if is_reading and is_letters:
    let
      leaves = node.children[0].leaves
      (opener, closer) = (search.terminals[leaves[0]], search.terminals[leaves[^1]])
    search.references.add Reference(
      kind: KindPronoun.Letter,
      pronoun: opener.wordsBare[0].start ..< closer.wordsBare[^1].finish,
      antecedent: search.antecedentLetters(node)
    )
  elif is_reading and is_sumti:
    var name = Name(first: search.index)
    search.read(node, name)
    if name.initials.len > 0: search.names.add name

  # Add sumti where it begins, so list keeps order of beginnings.
  let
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
  node.walkChildren(k, child):
    let name = (if child.is_terminal: search.terminals[child.at].terminal else: "")
    if name == $Selmaho.Lihu: search.rooms.setLen min(depth, search.rooms.len)
    if name == $Selmaho.Lu: search.rooms.add Room(floor: search.candidates.len)
    if is_reading and node.isAssigning(k): search.assign(node, k)
    search.walk(child, is_core = is_extending or (is_possessor and k == 0))
    if not is_counted or k != closing: continue
    if not is_ri:
      let (opener, closer) = (search.terminals[first], search.terminals[search.index - 1])
      referent = some(opener.words[0].start ..< closer.words[^1].finish)
    search.candidates[at] = Candidate(referent: referent, is_complete: true)
  search.rooms.setLen min(depth, search.rooms.len)



#[ References ]#

func references*(nif: string, kinds = {KindPronoun.Ri}): seq[Reference] =
  ## Find each pronoun of text, beside sumti that it repeats, i.e. its antecedent.
  ##   Give each `ri` alone where caller names no kinds, since text can hold many letter words.
  ##   Read NIF that `toNif` or `toNifParts` of parser writes, with or without marks of error.
  ##   Bytes count in text that parser read, so `text[antecedent.get]` gives words of sumti.
  ##   Quotation of word, as `zo ri`, holds no pronoun, so it has no entry.
  ##   Tree of speech is one that holds syllable, pause or gap with its time, as `mend` gives it.
  ##   Raise `ValueError` where NIF does not read, or its tree does not follow grammar.
  ##     Tree that parser cannot write is out of scope, as `ZO` of one word, or rule with no part.
  var
    search = Search(kinds: kinds, rooms: @[Room()])
    trees: seq[Node]
  let module = nif.readModule
  for k in module.roots:
    if not module.text(k).startsWith('.'): trees.add module.toTree(k, search.terminals)

  # Tell speech from writing by whole text, since one `ni'o` can stand before first syllable.
  let is_spoken = search.terminals.anyIt(it.words.anyIt(it.leaves.len > 0))
  search.topics_cancel = if is_spoken: TOPICS_CANCEL_SPOKEN else: TOPICS_CANCEL_WRITTEN
  for k in 0..trees.high: search.walk(trees[k])  # Item of `for` would copy each tree.

  # Join pronouns of bridi and sentence to those of count, save where `su` erases them.
  #   Search of bridi takes trees, so it comes last.
  var start = 0
  for terminal in search.terminals:
    if terminal.terminal == TERMINAL_ERASED: start = terminal.words[^1].finish
  var others: seq[Reference]
  if KindPronoun.Utterance in kinds: others = trees.referencesUtterance(search.terminals)
  others.add trees.referencesBridi(search.terminals, kinds)
  (search.references & others.filterIt(it.pronoun.a >= start)).sortedByIt(it.pronoun.a)
