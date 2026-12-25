## Find sumti that each `ri` or letter word of text repeats, i.e. its antecedent, by rules of CLL.
##
##   |---------------------|-------------------------------------------------|-----------------|
##   | Code                | Meaning                                         | CLL             |
##   |---------------------|-------------------------------------------------|-----------------|
##   | references          | each `ri` or letter word of text, in order      | 7.6, 17.9       |
##   | KindPronoun.Ri      | `ri`, which counts sumti back                   | 7.6             |
##   | KindPronoun.Letter  | letter words of one sumti, as `dy` or `ty. my`  | 17.9            |
##   | pronoun             | bytes of `ri` or of letter words themselves     | 7.6, 17.9       |
##   | antecedent          | bytes of sumti that pronoun repeats             | 7.6, 17.9       |
##   | initials            | initials of words of sumti, which letters spell | 17.9            |
##   | RULES_SUMTI         | rules of grammar whose nodes are sumti          | 21.1, 90 to 97  |
##   | WORDS_KEPT          | cmavo of KOhA that `ri` counts                  | 7.6             |
##   |---------------------|-------------------------------------------------|-----------------|
##
##   Read NIF that parser `ricysoho` writes, whole text or its parts, with its marks of error.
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

import std/[options, sequtils, strutils]

import ricysoho


type  #  Define what search gives, and what it holds as it walks tree.
  KindPronoun* {.pure.} = enum  ## Define pronouns that search reads, each by rule of its own.
    Ri  # `ri`, which counts sumti back (7.6).
    Letter  # Letter words of one sumti, which spell initials of earlier one (17.9).

  Reference* = object  ## Define one pronoun of text, beside sumti that it repeats.
    kind*: KindPronoun  ## Tell which rule finds sumti.
    pronoun*: Slice[int]  ## Hold bytes of `ri` or of letter words alone, without subscript.
    antecedent*: Option[Slice[int]]
      ## Hold bytes of sumti that pronoun repeats.
      ##   Empty where no sumti stands that far back, or subscript of `ri` is no plain number.
      ##   Empty where letter words spell no sumti before them.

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
  RULES_SUMTI = ["sumti", "sumti-1", "sumti-2", "sumti-3", "sumti-4", "sumti-5", "sumti-6"]
  RULE_SIMPLE = "sumti-6"  ## Name rule of sumti that no quantifier or relative clause extends.
  RULE_LETTERS = "lerfu-string"  ## Name rule of letter words, which `ri` skips (7.6).
  RULE_TAIL = "sumti-tail"  ## Name rule that opens with possessor and its relative clause (111).
  RULE_TAIL_INNER = "sumti-tail-1"  ## Name rule of description past its gadri and possessor (112).
  RULE_CLAUSES = "relative-clauses"
  RULE_CLAUSE = "relative-clause"
  RULE_SELBRI = "selbri"
  RULE_INVERTED = "selbri-2"  ## Name rule whose `co` puts main word first (5.8).
  RULE_UNIT = "tanru-unit"  ## Name rule whose `cei` assigns pro-bridi to its first child.
  RULE_UNIT_INNER = "tanru-unit-2"  ## Name rule of one word, or of `nu`, `me` or `moi` with theirs.
  RULE_NUMBER = "number"
  RULE_FREE = "free"
  RULES_BARE = ["linkargs", "tag", RULE_FREE]  ## Name rules in selbri that hold none of its words.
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



#[ Letters and Initials ]#

func leaves(node: Node): seq[int] =
  ## List each leaf of node, in order of text.
  if node.is_terminal: return @[node.at]
  for child in node.children: result.add child.leaves


func bytes(leaves: Slice[int], terminals: openArray[TerminalNif]): Slice[int] =
  ## Find bytes from first leaf to last one.
  terminals[leaves.a].words[0].start ..< terminals[leaves.b].words[^1].finish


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
  if node.rule in RULES_BARE: return
  if node.rule == RULE_UNIT_INNER:
    for child in node.children:
      if child.is_terminal and SELMAHOS_BARE.anyIt(terminals[child.at].isSelmaho(it)):
        return $LETTER_BARE
  if node.rule == RULE_UNIT: return node.children[0].initials(terminals)
  if node.rule == RULE_INVERTED and node.children.len > 1:
    return node.children[^1].initials(terminals) & node.children[0].initials(terminals)
  for child in node.children: result.add child.initials(terminals)


func isLetters(node: Node): bool =
  ## Test whether node is simple sumti of letter words.
  not node.is_terminal and node.rule == RULE_SIMPLE and not node.children[0].is_terminal and
    node.children[0].rule == RULE_LETTERS


func isPronoun(node: Node, terminals: openArray[TerminalNif]): bool =
  ## Test whether node is simple sumti of letter words or of `ri` alone.
  if node.is_terminal or node.rule != RULE_SIMPLE: return
  let word = node.wordKoha(terminals)
  node.isLetters or (word.isSome and word.get.letters == WORD_RI)


func isAssigning(node: Node, at: int): bool =
  ## Test whether child `at` of node holds relative clauses of sumti before it, where `goi` stands.
  let child = node.children[at]
  if at == 0 or node.stop.isSome or child.is_terminal or child.rule != RULE_CLAUSES: return
  node.rule == RULE_TAIL_INNER or (
    (node.rule == RULE_TAIL or node.rule in RULES_SUMTI) and not node.children[0].is_terminal
  )


func lettersWritten(node: Node, terminals: openArray[TerminalNif]): string =
  ## Write cmavo of letter words and of subscript after them, as assignment holds them.
  var words: seq[string]
  for child in node.children:
    if child.is_terminal or (child.rule != RULE_LETTERS and not child.isSubscript(terminals)):
      continue
    for leaf in child.leaves: words.add terminals[leaf].wordsBare.mapIt(it.letters)
  words.join(" ")


func initialsSpelled(node: Node, terminals: openArray[TerminalNif]): string =
  ## Write initials that letter words spell, i.e. consonant of `dy` and vowel of `.abu`.
  ##   Empty where one of them spells none, as digit, `ga'e` or subscript.
  if node.children.anyIt(it.isSubscript(terminals)): return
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

func core(node: Node): Node =
  ## Get simple sumti where node adds no word to it, else node that adds one.
  result = node
  while not result.is_terminal and result.rule != RULE_SIMPLE and result.children.len == 1:
    result = result.children[0]


func read(search: Search, node: Node, name: var Name) =
  ## Read name or description that sumti opens with, past its gadri, quantifier and possessor.
  for child in node.children:
    if child.is_terminal and search.terminals[child.at].terminal == $TERMINAL_CMENE or
        (not child.is_terminal and child.rule == RULE_SELBRI):
      name.initials.add child.initials(search.terminals)
      name.finish = child.leaves[^1] + 1
    elif not child.is_terminal and child.rule in [RULE_TAIL, RULE_TAIL_INNER]:
      search.read(child, name)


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
  let count = node.countBack(search.terminals)
  if count.isSome: search.antecedent(count.get) else: none(Slice[int])


func assign(search: var Search, node: Node, at: int) =
  ## Keep what `goi` in child `at` of node assigns, to letter words on either side of it.
  ##   Pronoun on one side gives sumti that it repeats, and never itself.
  let
    left = node.children[0].core
    leaves = node.children[0..<at].filterIt(
      not it.is_terminal or not search.terminals[it.at].isSelmaho(Selmaho.Vuho)
    ).mapIt(it.leaves).concat
  var owner = some((leaves[0]..leaves[^1]).bytes(search.terminals))
  if node.rule == RULE_TAIL_INNER:  # Gadri stands outside node, so find name that ends here.
    let ending = search.names.filterIt(it.finish == leaves[^1] + 1)
    if ending.len == 0: return
    owner = some((ending[^1].first ..< ending[^1].finish).bytes(search.terminals))
  if left.isPronoun(search.terminals): owner = search.referentPronoun(left)

  # Read each clause, since `zi'e` can put other ones before that of `goi`.
  for clause in node.children[at].children:
    if clause.is_terminal or clause.rule != RULE_CLAUSE: continue
    let
      opener = search.terminals[clause.children[0].leaves[0]]
      terms = clause.children.filterIt(not it.is_terminal and it.rule != RULE_FREE)
    if opener.wordsBare[0].letters != WORD_ASSIGN or terms.len == 0: continue
    let
      right = terms[0].core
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
  for k, child in node.children:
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
  ##     Leaf whose words parser cannot write, as `ZO` of one word, is out of scope.
  var
    search = Search(kinds: kinds, rooms: @[Room()])
    trees: seq[Node]
  for node in nif.readModule:
    if not node.text.startsWith('.'): trees.add node.toTree(search.terminals)

  # Tell speech from writing by whole text, since one `ni'o` can stand before first syllable.
  let is_spoken = search.terminals.anyIt(it.words.anyIt(it.leaves.len > 0))
  search.topics_cancel = if is_spoken: TOPICS_CANCEL_SPOKEN else: TOPICS_CANCEL_WRITTEN
  for tree in trees: search.walk(tree)
  search.references
