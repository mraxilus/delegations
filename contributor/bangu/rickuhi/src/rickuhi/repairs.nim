## Find repairs of each sentence that parser marks, i.e. each change of one word that makes it read.
##
##   |----------|---------------------------------------------|--------------------|
##   | Code     | Meaning                                     | Example            |
##   |----------|---------------------------------------------|--------------------|
##   | `faults` | sentences that grammar refuses,             | `mi nelci le do`   |
##   |          | or that hold word that no stage reads       |                    |
##   | `Repair` | change of one word that makes sentence read |                    |
##   |          | take word out                               | `mi nelci do`      |
##   |          | put `BRIVLA` in place of `do`               | `mi nelci le X`    |
##   |          | add `BRIVLA` before `do`                    | `mi nelci le X do` |
##   |          | add word that closes quotation of `zoi`     | `zoi gy. sun .gy.` |
##   | `mend`   | text with one repair made                   |                    |
##   |----------|---------------------------------------------|--------------------|
##
##   Parser decides what reads, so each repair is text that parser read again (CLL 21.1).
##     Search makes each change in text, with one word of each class, and beside sentences around.
##     So search holds no rule of its own, and prefers no repair over other one.
##     Classes alone say less, since `zo`, `ba'e`, `bu` and `zei` change how word beside them reads.
##     Choice of repair and of word needs meaning of text, which stands outside this module.
##   Repair names class of word, since words of one class read alike.
##     Cost: caller finds word, and reads repaired text again.
##   Repair names word itself where class is not enough, i.e. where `zoi` names its own end.
##     Search puts word that opens quotation where it can close, and later word where it can open.
##     So lost, misspelled or changed word at either end of quotation has repair (19.10).
##     Word that erases is exception, since no repair adds one.
##     Class is tried with word that ends no quotation there, so none closes one by chance.
##       Where each word of class ends one, as `cu` alone of `CU` can, repair names that word.
##   Words that touch are one word that writer wrote, and one word can take place of all.
##     So misspelled word that reads as several has repair, as `line` for `lidne`.
##   Quote marks and brackets are words too, as `"mi klama"` is `lu mi klama li'u`.
##     Parser says which marks touch each place, so search holds no list of marks.
##     What stands before `"`, `` ` `` or `“` says whether it opens quotation or closes one.
##       So no space goes between mark and its word, and repair that turns mark left in text is out.
##       Cost: no repair leaves quotation in those empty, since second one that touches opens too.
##   Sentence is what parser cuts at `.i` and `ni'o`, and `.i` or `ni'o` after it can go too.
##     Search cuts there inside `lu`, `to` and `tu'e` too, where parser reads all as one sentence.
##       So its time follows sentence, however long quotation around that is.
##       Words that open and close quotation stand around it in each text that parser reads.
##         Grammar reads each sentence there by itself, so fault of one hides none of other ones.
##       Words before quotation and after it are one bridi, whose fault can show after quotation.
##         So sentence after quotation has repairs that stand before quotation, too.
##         Fault that shows before quotation hides one of same bridi after it, as in any sentence.
##       Sentence whose `li'u` closes nothing is one with those before it, where `lu` can open.
##         Cost: such search takes square of length of all that it joins.
##         Cost: where no `lu` stands before it at all, it stays alone, as parser cuts text there.
##       Quotation without `li'u` ends at last word where its text and words around it both read.
##         Cost: change in it can move that end, so repair counts where text reads with `li'u` too.
##           Where none does so, list holds each one that parser reads.
##     Sentence reads alone with its repair too, so no repair quotes or stresses `.i` after it.
##     Text whose sentences read alone and not together shows first such fault alone.
##     Cost: such fault is hidden while other sentence has fault, so caller asks again after repair.
##   Change of one word repairs no sentence with two faults, so such sentence has no repair here.
##   Parser refuses sentence that nests its parts too deep, and calls that `RefusalText.Depth`.
##     No word of it is slip, so it is fault with no repair.
##     Parser refuses whole text of more than 877 paragraphs so too, and that is no fault.
##       Cost: fault that whole text alone shows stays hidden in such long text.
##   No reading takes first word that breaks text, given words before it.
##     So change past that word repairs nothing, but where `bu` or `zei` joins word right after it.
##     Search tries one word past it, and each word where no stage reads some word.
##     `reach` of parser names it, and `at` can name earlier one where words inside quotation break.
##   Word that is none of lojban, as `klma`, stays so but inside `zoi` or after `fa'o`.
##     So search tries each change of that word, and elsewhere only words that open such quotation.
##       Each try reads that word again, so time of other tries would be most of search.
##     Sentence can hold `zoi`, `la'o` or `fa'o` already, and change beside it can wake it.
##       So search tries each change there.
##   Words that `si`, `sa` and `su` erase, and those after `fa'o`, are no fault (19.13, 19.15).
##     So no repair adds one of those four, which would hide fault and not repair it.
##     Cost: no repair touches erased word, but where it touches other word.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strformat, strutils, sugar]

import ricysoho
import ricysoho/lists/cmavo


type  #  Define fault and its repairs, and sentence that search tries them on.
  Repair* = object  ## Define change of one word that makes sentence read.
    span*: Slice[int]
      ## Hold bytes of word that change takes out.
      ##   Empty where change adds word, right before byte `span.a`.
    terminal*: Option[Terminal]  ## Hold class of word to put there; none where word goes out alone.
    word*: string
      ## Hold word to put there where class is not enough, as word that closes quotation of `zoi`.
      ##   Empty elsewhere.

  Fault* = object  ## Define one sentence that parser marks.
    span*: Slice[int]  ## Hold bytes of sentence, from its first word to its last.
    repairs*: seq[Repair]
      ## Hold repairs in order of text.
      ##   Some stand before sentence, where it ends quotation that opens in earlier one.
      ##   Empty where one word is not enough, or where parser stops at its limit of depth.

  Reading* = object  ## Define what parser says of one sentence; siblings reach it.
    span*: Slice[int]  ## Hold bytes of sentence, from its first word to its last.
    lines*: seq[Slice[int]]  ## Hold bytes of each part that `.i` or `ni'o` opens, first one too.
    is_faulty*: bool  ## Mark sentence that grammar refuses, or that holds word without reading.

  Sentence = seq[TerminalNif]  ## Define leaves that grammar reads together, unread ones among them.

  Mark* = tuple[bytes: Slice[int], is_opening: bool]
    ## Define quote mark or bracket, and whether it opens quotation or closes one.

  Edges* = tuple[is_opened, is_closed: bool]
    ## Define what touches place, i.e. mark that opens before it, and one that closes after it.

  Frame = object  ## Define place of sentence among those that quotation holds.
    at: int  ## Hold place of its first terminal.
    finish: int  ## Hold place of its last one outside quotation that it leaves open.
    opener: Option[int]  ## Hold place of word that opens quotation around its start.
    holder: Option[int]  ## Hold place of word that opens quotation around all of it.
    closer: Option[int]  ## Hold place of word that closes that one.
    before: seq[int]
      ## Hold places of words that open each quotation around it, and of bridi around those.
      ##   Leave out other sentences, and words inside quotation that ends before it.
    after: seq[int]  ## Hold places of words that close those, and of rest of bridi around those.
    ended: Option[int]
      ## Hold place of its last word that closes quotation of sentence before it, or closes none.
    is_stray: bool  ## Mark one whose word closes no quotation.
    level: Option[int]  ## Hold place of word that opens quotation around that word.

  SentenceInner = object  ## Define what search repairs at once, i.e. sentence of text or quotation.
    leaves: Sentence  ## Hold its leaves.
    before: string  ## Hold words that open each quotation around it, and bridi around those.
    after: string  ## Hold words that close those, and rest of bridi around those.
    before_near: string  ## Hold those that it reads between, where some of others have fault.
    after_near: string  ## Hold those that close these.
    stop: Option[int]
      ## Count its words before one that no reading takes, and those after it that come first too.
      ##   None where each reads, or where words that are left out can make them read.
    shown: Option[int]
      ## Hold byte of word past quotation that shows its fault.
      ##   Words before quotation and after it are one bridi, so change in either can repair it.
    is_inner: bool  ## Mark one of several that one sentence of text holds.
    is_faulty: bool  ## Mark sentence that grammar refuses between those, or that holds unread word.
    is_own: bool
      ## Mark one whose fault comes before end of quotation, or is unread word.
      ##   No change outside that quotation repairs it.


const SELMAHO_ERASING = {Selmaho.Faho, Selmaho.Sa, Selmaho.Si, Selmaho.Su}
  ## List selma'o that hide fault, so no repair adds one.


func constructWordsByClass(): seq[tuple[terminal: Terminal, words: seq[string]]] {.compileTime.} =
  ## List words of each class that repair tries.
  ##   First cmavo is one that names its selma'o, i.e. `ko'a` for `KOhA`.
  result = @[(TERMINAL_BRIVLA, @["broda", "brode"]), (TERMINAL_CMENE, @[".alis.", ".djan."])]
  for selmaho in Selmaho:
    if selmaho in SELMAHO_ERASING: continue
    let named = ($selmaho).toLowerAscii.replace('h', '\'')
    result.add (selmaho.toTerminal, @[named])
    for entry in LIST_CMAVO:
      if entry.selmaho == selmaho and entry.word != named: result[^1].words.add entry.word


func constructWordsHiding(): seq[string] {.compileTime.} =
  ## List words that take misspelled word out of text, where nothing quotes them.
  for entry in LIST_CMAVO:
    if entry.selmaho in {Selmaho.Faho, Selmaho.Zoi}: result.add entry.word


const  #  Name words that repair tries, and marks that are no fault.
  WORDS_BY_CLASS = constructWordsByClass()
    ## Give each class its words; search puts first one in text that ends no quotation there.
  ENDS_PIECE = Whitespace + {'.'}  ## List marks between two words that writer parts.
  CHARACTERS_WORD = tanru.LETTERS + MARKS_STREAM + Digits
    ## List characters that spell word or part two, so none is quote mark.
  TERMINALS_CUTTING = [Selmaho.I.toTerminal, Selmaho.Niho.toTerminal]
    ## List words that open sentence.
  TERMINALS_OPENING = OPENERS.mapIt(it.toTerminal)  ## List words that open quotation.
  TERMINALS_CLOSING = CLOSERS.mapIt(it.toTerminal)  ## List word that closes each one of those.
  WORD_BRIVLA = WORDS_BY_CLASS[0].words[0]  ## Give word that can stand for sentence.
  TERMINAL_ERASED = TAG_UNREAD & " " & $Selmaho.Su  ## Name leaf that ends text before it.
  TERMINALS_SILENT = [
    TERMINAL_ERASED, TAG_UNREAD & " Erasure", TAG_UNREAD & " " & $Selmaho.Faho,
    TAG_UNREAD & " Stream " & $Selmaho.Faho,
  ]
    ## List leaves whose words CLL takes out of text, so none is fault.
  TERMINALS_MISSPELLED = {Refusal.Letter .. Refusal.Slinkuhi}.mapIt(
    &"{TAG_UNREAD} {Refusal.Stream} {it}"
  )
    ## List leaves of words that are none of lojban, for their letters alone.
  WORDS_HIDING = constructWordsHiding()
    ## Name words that can wake, and hide misspelled word then.



#[ Change of Text ]#

func marks*(text: string): seq[Mark] =
  ## List quote marks and brackets that parser reads as words, as it reads `"mi klama"`.
  ##   Skip reading where each character spells word, as in most texts.
  ##   `slips` and `picks` reach it.
  if text.allCharsInSet(CHARACTERS_WORD): return
  for word in text.readTextMarked.occurrences:
    let terminal = word.reading.toTerminal
    if word.sign.isNone or terminal.isNone: continue
    let is_opening = terminal.get in TERMINALS_OPENING
    if is_opening or terminal.get in TERMINALS_CLOSING:
      result.add (word.start ..< word.finish, is_opening)


func isTurned*(text, mended: string, span: Slice[int]): bool =
  ## Test whether change of bytes turns mark that it leaves, so one that closed then opens.
  ##   What stands before `"`, `` ` `` or `“` decides that, and other marks keep their word.
  ##   `slips` reaches it.
  let
    left = text.marks.filterIt(it.bytes.a > span.b)
    shift = mended.len - text.len
  if left.len == 0: return false
  for (bytes, is_opening) in mended.marks:
    if left.anyIt(it.bytes.a + shift == bytes.a and it.is_opening != is_opening): return true
  false


func marksAround*(text: string, place: Slice[int]): Edges =
  ## Find mark that opens quotation right before place, and one that closes it right after.
  ##   Period between changes nothing; `referents` reaches it.
  ##   Read what touches place alone, since space ends reach of mark.
  ##     Cost: one reading, so search asks once for each place, and not for each word there.
  var (start, finish) = (place.a, place.b)
  while start > 0 and text[start-1] notin Whitespace: dec start
  while finish < text.high and text[finish+1] notin Whitespace: inc finish
  if text[start..<place.a].allCharsInSet(CHARACTERS_WORD) and
      text[place.b+1..finish].allCharsInSet(CHARACTERS_WORD): return
  for (bytes, is_opening) in text[start..finish].marks:
    let (first, last) = (start + bytes.a, start + bytes.b)
    if last < place.a and text[last+1..<place.a].allCharsInSet({'.'}): result.is_opened = is_opening
    if first > place.b and text[place.b+1..<first].allCharsInSet({'.'}):
      result.is_closed = not is_opening


func mended(text: string, repair: Repair, word: string, edges: Edges): string =
  ## Make one repair of text beside marks that touch its place.
  var before = text[0..<repair.span.a]
  let after = text[repair.span.b+1..^1]

  # Take pause of word out with it, since mark after that would follow space, and could turn.
  if word.len == 0 and edges.is_closed:
    before = before.strip(leading = false)
    while before.len > 1 and before[^1] == '.' and before[^2] in Whitespace:
      before = before[0..^2].strip(leading = false)
  let (is_paused_before, is_paused_after) = (before.endsWith('.'), after.startsWith('.'))
  if word.len == 0 and is_paused_before:
    return before & after.strip(trailing = false, chars = ENDS_PIECE)

  # Part word from text on each side, but where mark or pause does so.
  result = before.strip(leading = false)
  let
    given = word.strip(leading = is_paused_before, trailing = is_paused_after, chars = {'.'})
    is_touching = is_paused_after or edges.is_closed or (given.len == 0 and edges.is_opened)
  for (part, is_joined) in [
    (given, is_paused_before or edges.is_opened), (after.strip(trailing = false), is_touching),
  ]:
    if part.len == 0: continue
    if result.len > 0 and not is_joined: result.add ' '
    result.add part


func mend*(text: string, repair: Repair, word = repair.word): string =
  ## Make one repair of text, with word of class that repair names.
  ##   Leave `word` out where repair takes word out alone, or names word itself.
  ##   One space parts word from text on each side, and ends each run of space there.
  ##     Period that touches old word touches new one too, and marks pause.
  ##     Quote mark or bracket that touches old word touches new one too, or word beside it.
  ##   Read result again, since nothing here checks that word has that class.
  text.mended(repair, word, text.marksAround(repair.span))



#[ Sentences of Text ]#

func countLeaves(node: Node): int =
  ## Count terminals under node.
  if node.is_terminal: return 1
  for child in node.children: result += child.countLeaves


func isErasing*(word: string): bool =
  ## Test whether word is one that hides fault, i.e. `si`, `sa`, `su` or `fa'o`.
  ##   `slips` and `speech` reach it.
  let terminal = word.readWord.toTerminal
  terminal.isSome and terminal.get in SELMAHO_ERASING.mapIt(it.toTerminal)


func isOpening*(word: string): bool =
  ## Test whether word opens sentence, i.e. `i`, `ni'o` or `no'i`; `speech` reaches it.
  let terminal = word.readWord.toTerminal
  terminal.isSome and terminal.get in TERMINALS_CUTTING


func isUnread(leaf: TerminalNif): bool = leaf.terminal.startsWith(TAG_UNREAD)
  ## Test whether no stage reads words of leaf.


func isRead(terminals: openArray[Terminal]): bool = terminals.readGrammar.is_read
  ## Test whether grammar accepts terminals.


func terminals(sentence: Sentence): seq[Terminal] =
  ## List classes of words that grammar reads.
  ##   Raise `ValueError` where grammar has no class of name of leaf.
  for leaf in sentence:
    if not leaf.isUnread: result.add leaf.terminal.toTerminal


func isDeep(sentence: Sentence): bool =
  ## Test whether parser stops at its limit of depth, which no word of sentence breaks.
  let reading = sentence.terminals.readGrammar
  not reading.is_read and reading.is_deep


func isFaulty(sentence: Sentence): bool =
  ## Test whether some word has no reading, or grammar refuses rest.
  sentence.anyIt(it.isUnread) or not sentence.terminals.isRead


func toSentence(nif: string): Sentence =
  ## Read leaves of text as one sentence, without words that CLL takes out of it.
  ##   Unread word before `su` stays, since `su` erases only what reads (19.13).
  let module = nif.readModule
  for k in module.roots:
    if module.text(k).startsWith('.'): continue
    var leaves: seq[TerminalNif]
    discard module.toTree(k, leaves)
    for leaf in leaves:
      if leaf.terminal == TERMINAL_ERASED: result.keepItIf(it.isUnread)
      if leaf.terminal notin TERMINALS_SILENT: result.add leaf


func cutAt(text: Sentence, bounds: openArray[int]): seq[Sentence] =
  ## Cut text before each word that grammar reads there, by count of those before it.
  ##   Unread word before cut belongs to sentence before it.
  var count = 0
  for leaf in text:
    if result.len == 0 or (not leaf.isUnread and count in bounds): result.add @[]
    if not leaf.isUnread: inc count
    result[^1].add leaf


func toSentences(text: Sentence): seq[Sentence] =
  ## Cut text into sentences at `.i` and `ni'o`, as parser does.
  ##   Parser cuts after `tu'e` too, and that cut goes, since `tu'e` can be fault of its sentence.
  let
    terminals = text.terminals
    reading = terminals.readGrammar
  var
    bounds = @[0]
    count = 0
  for part in terminals.readGrammarParts.parts:
    count += part.countLeaves
    if count == terminals.len or terminals[count] in TERMINALS_CUTTING: bounds.add count
  let is_broken = (1..bounds.high).anyIt(not terminals[bounds[it-1]..<bounds[it]].isRead)

  # Join sentences where cut hides what whole text shows.
  #   Whole can read where its parts do not, and parts can read where whole does not.
  #   Two sentences together show fault in each text tried, so no test holds longer run.
  if reading.is_read and is_broken: bounds = @[0, terminals.len]
  elif not reading.is_read and not reading.is_deep and not is_broken:
    var last = bounds.high
    while last > 1 and bounds[last-1] > reading.at: dec last
    var first = last - 1
    while first > 0 and terminals[bounds[first]..<bounds[last]].isRead: dec first
    bounds.delete first + 1 ..< last

  text.cutAt(bounds[1..^2])


func isParting(text: string, at: int): bool =
  ## Test whether byte parts two words, as space does, and period that stands inside no number.
  text[at] in Whitespace or (text[at] == '.' and
      not (at in 1 ..< text.high and text[at-1] in Digits and text[at+1] in Digits))


func writtenAt(text: string, at: int): Slice[int] =
  ## Bound sign that stands for words with no bytes of their own, as `$5` does.
  ##   Period ends it, so sign in `$5.i` stays apart from sentence after it.
  ##   Quote mark or bracket does too, as in `($5)`.
  result = at .. at - 1
  while result.a > 0 and not text.isParting(result.a - 1): dec result.a
  while result.b < text.high and not text.isParting(result.b + 1): inc result.b
  let start = result.a
  for (bytes, _) in text[result].marks:
    if start + bytes.b < at: result.a = start + bytes.b + 1
    else: result.b = min(result.b, start + bytes.a - 1)


func merged(text: string, spans: openArray[Slice[int]]): seq[Slice[int]] =
  ## Put words in order of bytes, so sign that stands for several words is one place.
  let written = spans.mapIt(if it.len > 0: it else: text.writtenAt(it.a))
  for span in written.sortedByIt((it.a, it.b)):
    if result.len > 0 and span.a <= result[^1].b: result[^1].b = max(result[^1].b, span.b)
    else: result.add span


func places(text: string, sentence: Sentence): seq[Slice[int]] =
  ## Bound each word of sentence that writer wrote.
  ##   Leaf can hold words on each side of unread word, as `zo klma do` does, so order is of bytes.
  text.merged(sentence.mapIt(it.words).concat.mapIt(it.start..<it.finish))


func closer(opener: Terminal): Terminal = TERMINALS_CLOSING[TERMINALS_OPENING.find(opener)]
  ## Give word that closes quotation that word opens.


func openersLeft(terminals: openArray[Terminal]): seq[int] =
  ## List place of each word that opens quotation that text never closes.
  for at, terminal in terminals:
    if terminal in TERMINALS_OPENING: result.add at
    elif result.anyIt(terminals[it].closer == terminal):
      while terminals[result.pop].closer != terminal: discard


func closersMissing(terminals: openArray[Terminal]): seq[Terminal] =
  ## List words that close each quotation that text leaves open, inner one first.
  ##   Parser ends such quotation at last word where both read, and each sentence can move that end.
  ##     So sentences read apart only where those words stand.
  terminals.openersLeft.reversed.mapIt(terminals[it].closer)


func stop(terminals: seq[Terminal]): Option[int] =
  ## Count words before first one that no reading takes; none where each of them reads.
  ##   `reach` has no limit of depth, so parser itself says where it stops at that limit.
  let reading = terminals.readGrammar
  if not reading.is_read: result = some(if reading.is_deep: reading.at else: terminals.reach)


func frames(terminals: openArray[Terminal], bound: int): seq[Frame] =
  ## Find each sentence, inside quotation too, and words that open and close quotation around it.
  ##   Quotation of `lu` is one part that holds sentences, as those of `to` and `tu'e` are.
  ##   Word that closes part closes each one inside it too, as parser has it.
  ##   Terminals from `bound` on are those that text lacks, so each quotation has its end.
  var
    opened: seq[tuple[at, count: int]]
    kept, strays: seq[int]
    ends = newSeq[int](terminals.len)
  template around: Option[int] = (if opened.len > 0: some(opened[^1].at) else: none(int))
    ## Give place of word that opens innermost quotation still open.
  result = @[Frame()]

  # Keep words outside each quotation that ends, and drop each sentence that ends inside one.
  for at, terminal in terminals:
    if terminal in TERMINALS_CLOSING:
      let opener = TERMINALS_OPENING[TERMINALS_CLOSING.find(terminal)]
      if opened.allIt(terminals[it.at] != opener):
        (result[^1].is_stray, result[^1].level, result[^1].ended) = (true, around, some(at))
        strays.add at
        continue
      while terminals[opened[^1].at] != opener: ends[opened.pop.at] = at
      ends[opened[^1].at] = at
      let (place, count) = opened.pop
      kept.setLen count
      # Word that text lacks ends no quotation in last sentence.
      if place < result[^1].at and at < bound:
        (result[^1].holder, result[^1].ended) = (around, some(at))
    elif opened.len > 0 and terminals.isCutAt(at, some(terminals[at-1])):
      let (place, count) = opened[^1]
      result[^1].finish = if place >= result[^1].at: place else: at - 1
      kept.setLen count
      result.add Frame(at: at, opener: some(place), holder: some(place), before: kept)
    kept.add at
    if terminal in TERMINALS_OPENING: opened.add (at, kept.len)
  result[^1].finish = terminals.high

  # Close each quotation, from last sentence to first, since one that closes can open next one.
  #   Last sentence takes no word that text lacks, since only grammar after it can end quotation.
  let starts = result.mapIt(it.at)
  for k in countdown(result.high, 0):
    if result[k].holder.isSome: result[k].closer = some(ends[result[k].holder.get])
    if k == result.high: continue
    let
      closer = ends[result[k+1].opener.get]
      last = starts.upperBound(closer) - 1
    result[k].after = (closer..result[last].finish).toSeq.filterIt(it notin strays)
    if last < result.high: result[k].after.add result[last].after


func judged(
  text: string, sentence: Sentence
): tuple[sentences: seq[SentenceInner], frames: seq[Frame]] =
  ## Read each sentence that quotations hold between words that open and close those.
  ##   No other sentence matters there.
  ##   Fault of words around quotation is their own, so leave out those that do not read.
  let
    leaves = sentence.filterIt(not it.isUnread)
    terminals = sentence.terminals & sentence.terminals.closersMissing
    frames = terminals.frames(leaves.len)
    parts = sentence.cutAt(frames.mapIt(it.at)[1..^1])
    is_read = sentence.terminals.isRead
  func written(places: seq[int]): string =
    ## Write words at places of terminals, but for those that text lacks.
    ##   Write word for quote mark, since space around mark can turn it.
    for place in places:
      if place >= leaves.len: continue
      let terminal = terminals[place]
      if terminal in TERMINALS_OPENING & TERMINALS_CLOSING:
        result.add WORDS_BY_CLASS.filterIt(it.terminal == terminal)[0].words[0] & " "
      else: result.add text.places(@[leaves[place]]).mapIt(text[it]).join(" ") & " "
  func byte(places: seq[int], at: int): Option[int] =
    ## Give first byte of word at one of places, where text holds that word.
    if places.len > at and places[at] < leaves.len: some(leaves[places[at]].words[0].start)
    else: none(int)
  func stopBetween(
    inner: seq[Terminal], before, after: seq[int], is_later: bool
  ): Option[int] =
    ## Count words of sentence before one where grammar stops, between words at places around it.
    ##   Below zero where grammar stops at one before sentence, and none where all of them read.
    let opening = before.mapIt(terminals[it]) & (if is_later: @[TERMINAL_BRIVLA] else: @[])
    (opening & inner & after.mapIt(terminals[it])).stop.map(at => at - opening.len)
  result.frames = frames
  for k, frame in frames:
    let
      # Leave out words outside quotation around sentence, where those do not read by themselves.
      (first, last) = (frame.holder.get(0), frame.closer.get(terminals.high))
      around = frame.before.filterIt(it <= first) & frame.after.filterIt(it >= last)
      is_sound = frame.holder.isNone or around.mapIt(terminals[it]).isRead
      before_sound = if is_sound: frame.before else: frame.before.filterIt(it >= first)
      after_sound = if is_sound: frame.after else: frame.after.filterIt(it <= last)
      # Put sentence after other one, since quotation can open with words that no later one can.
      is_later = k > 0 and frame.at > frame.opener.get + 1
      inner = parts[k].terminals
      at_sound = inner.stopBetween(before_sound, after_sound, is_later)
      # Leave out all but words that open quotation, where grammar stops at one before sentence.
      #   Sentence can make grammar stop there too, since it can keep quotation around it open.
      is_taken = at_sound.get(0) >= 0
      before = before_sound.filterIt(is_taken or terminals[it] in TERMINALS_OPENING)
      after = if is_taken: after_sound else: frame.after.filterIt(it <= last)
      at =
        if is_read: none(int)
        elif is_taken: at_sound
        else: inner.stopBetween(before, after, is_later)
      # Rest of bridi can need words left out, so only fault inside quotation is sure then.
      most = frame.ended.get(frame.at + inner.len) - frame.at
      stop = if is_taken or at.get(0) <= most: at else: none(int)
      is_unread = parts[k].anyIt(it.isUnread)
    result.sentences.add SentenceInner(
      leaves: parts[k],
      before: frame.before.written & (if is_later: " " & WORD_BRIVLA else: ""),
      after: frame.after.written,
      before_near: before.written,
      after_near: after.written,
      stop: stop,
      shown:
        if stop.get(0) > inner.len: after.byte(min(stop.get - inner.len, after.len) - 1)
        else: none(int),
      is_inner: frames.len > 1,
      is_faulty: is_unread or stop.get(int.high) <= inner.len,
      is_own: is_unread or stop.get(int.high) <= most,
    )


func joined(sentences: openArray[SentenceInner], frames: openArray[Frame]): seq[SentenceInner] =
  ## Join sentence whose word closes no quotation with those before it, since one can open there.
  ##   Join none across sentence with fault, since change of one word repairs no two.
  for k, sentence in sentences:
    result.add sentence
    if not frames[k].is_stray: continue
    let level = frames[k].level
    var first = k
    for j in countdown(k - 1, 0):
      if sentences[j].is_faulty or level.get(-1) >= frames[j+1].at: break
      if frames[j].opener == level or level.get(-1) >= frames[j].at: first = j
    let earlier = sentences[first..<k].mapIt(it.leaves).concat
    result.setLen result.len - 1 - (k - first)
    result.add sentence
    result[^1].leaves = earlier & sentence.leaves
    result[^1].before = sentences[first].before
    result[^1].before_near = sentences[first].before_near
    if sentence.stop.isSome: result[^1].stop = some(sentence.stop.get + earlier.len)


func toSentencesInner(text: string, sentence: Sentence): seq[SentenceInner] =
  ## Cut sentence with fault into those that its quotations hold, and mark each one with fault.
  ##   Give whole sentence where none of them has fault alone.
  let
    terminals = sentence.terminals
    reading = terminals.readGrammar
    is_faulty = not reading.is_read or sentence.anyIt(it.isUnread)
  template whole: untyped =
    ## Give whole sentence as one.
    ##   It takes long in quotation of many, so only where nothing else does.
    @[SentenceInner(leaves: sentence, stop: terminals.stop, is_faulty: is_faulty)]
  if not is_faulty: return whole
  let (sentences, frames) = text.judged(sentence)
  if frames.len == 1: return whole
  result = sentences

  if result.anyIt(it.is_faulty): return result.joined(frames)

  # Blame sentence that opens quotation where only end of text shows fault, or whole one.
  if reading.is_deep: return
  for inner in result.mitems: inner.is_faulty = inner.stop.isSome
  if result.allIt(not it.is_faulty): return whole



#[ Repairs of Sentence ]#

func shown*(text: string): string = text.splitWhitespace.join(" ")
  ## Write part of text on one line; `picks`, `referents` and `slips` reach it.


func words*(text: string): seq[Slice[int]] =
  ## Bound each word that writer wrote, erased ones among them; `picks` reaches it.
  text.merged(text.readTextMarked.occurrences.mapIt(it.start..<it.finish))


func span(places: openArray[Slice[int]]): Slice[int] = places[0].a .. places[^1].b
  ## Bound bytes of sentence, from its first word to its last.


func countTried(sentence: SentenceInner, places: openArray[Slice[int]]): int =
  ## Count places where change can repair sentence.
  ##   That is one place past word where grammar stops, or each place where some word is unread.
  let stop = sentence.stop.get(sentence.leaves.len)
  if stop >= sentence.leaves.len or sentence.leaves.anyIt(it.isUnread): return places.len + 1
  places.countIt(it.a < sentence.leaves[stop].words[^1].finish) + 1


func toLines(text: string, sentence: Sentence): seq[Slice[int]] =
  ## Bound each part of sentence that `.i` or `ni'o` opens, as long quotation holds many.
  ##   Part of one word joins next one, so none holds `ni'o` alone.
  var line: Sentence
  for leaf in sentence:
    let is_opening = not leaf.isUnread and leaf.terminal.toTerminal in TERMINALS_CUTTING
    if is_opening and line.len > 1:
      result.add text.places(line).span
      line.reset
    line.add leaf
  result.add text.places(line).span


func sentences*(text: string): seq[Reading] =
  ## Read each sentence of text once; `picks`, `slips` and `speech` reach it.
  for sentence in text.readTextMarked.toNif.toSentence.toSentences:
    result.add Reading(
      span: text.places(sentence).span, lines: text.toLines(sentence), is_faulty: sentence.isFaulty
    )


func isTouching(a, b: Slice[int]): bool = a.a <= b.b and a.b >= b.a
  ## Test whether two runs of bytes share one.


func isWhole*(text: string, kept: Slice[int]): bool =
  ## Test whether no sentence with fault reaches into bytes `kept` of text; `picks` reaches it.
  ##   Judge sentence only where it reaches there, since search for repairs asks for each change.
  ##   Bridi of one there can fail past quotation too, so other sentence shows its fault.
  for sentence in text.readTextMarked.toNif.toSentence.toSentences:
    if not text.places(sentence).span.isTouching(kept) or not sentence.isFaulty: continue
    let
      sentences = text.judged(sentence).sentences
      terminals = sentence.terminals
    for inner in sentences:
      if not inner.is_faulty and inner.shown.isNone: continue
      if text.places(inner.leaves).span.isTouching(kept): return false
    # Fault that no sentence shows alone lies between two of them, but where only end shows it.
    if sentences.allIt(not it.is_faulty) and terminals.stop.get(terminals.len) < terminals.len:
      return false
  true


func pieces*(text: string, span: Slice[int], as_foreign = false): seq[Slice[int]] =
  ## Bound each piece of sentence that space or period ends, or quote mark or bracket.
  ##   Quotation of `zoi` is one word of parser, and its words are pieces here.
  ##     Mark parts none of those, so piece of foreign text keeps its marks.
  ##   `slips` reaches it.
  let marks = if as_foreign: @[] else: text[span].marks
  var start = span.a
  for at in span.a .. span.b + 1:
    let is_parting = at > span.b or text.isParting(at) or marks.anyIt(at - span.a in it.bytes)
    if not is_parting: continue
    if at > start: result.add start..<at
    start = at + 1


func spelled*(words: string): seq[string] =
  ## List words without quote marks, brackets and pauses, since model can leave those out.
  ##   `slips`, `referents` and `picks` reach it.
  for word in words.splitWhitespace: result.add word.pieces(0..word.high).mapIt(word[it])


func isQuoting(piece: string): bool = piece.readWord.toTerminal == some(Selmaho.Zoi.toTerminal)
  ## Test whether piece is `zoi` or `la'o`.


func isHiding(piece: string): bool =
  ## Test whether piece spells word that can take misspelled one out of text.
  ##   Read letters and not words, since piece can join it to others, as `zozoi` does.
  ##     Cost: search takes longer beside word such as `klazoi`.
  let letters = piece.replace(",")
  WORDS_HIDING.anyIt(it in letters)


func terminal(piece: string): Option[Terminal] =
  ## Give class of word, digit among them, which stands for word of `PA`.
  if piece.len == 1 and piece[0] in Digits: some(Selmaho.Pa.toTerminal)
  else: piece.readWord.toTerminal


func isSamePlace(text: string, a, b: Slice[int]): bool =
  ## Test whether two changes stand at one place, i.e. where nothing but space parts added words.
  a == b or (a.len == 0 and b.len == 0 and
      text[min(a.a, b.a) ..< max(a.a, b.a)].allCharsInSet(ENDS_PIECE))


func changesQuoting(text: string, span: Slice[int]): seq[Repair] =
  ## List each change that puts word of sentence where it opens or closes quotation of `zoi`.
  ##   Foreign text can hold marks, so its end can stand beside one, or take place of one.
  let
    pieces = text.pieces(span)
    words = pieces.mapIt(text[it].toLowerAscii)
    marks = text[span].marks.mapIt(it.bytes.a + span.a .. it.bytes.b + span.a)
    marked = text.pieces(span, as_foreign = true).filterIt(it notin pieces)
  for at in 0 ..< words.high:
    if not words[at].isQuoting: continue
    let opening = pieces[at+1]
    func add(changes: var seq[Repair], span: Slice[int], word: string) =
      ## Keep change where word is one of lojban, as end of quotation is, and erases nothing.
      let terminal = word.terminal
      if terminal.isNone or terminal.get in SELMAHO_ERASING.mapIt(it.toTerminal): return
      changes.add Repair(span: span, terminal: terminal, word: word)

    # Close with word that opens quotation, or open with word that can close it.
    let last = (pieces & marks).mapIt(it.b).max + 1
    for place in (pieces & marks & marked).filterIt(it.a > opening.b):
      result.add place.a ..< place.a, words[at+1]
      result.add place, words[at+1]
    result.add last ..< last, words[at+1]
    for later in words[at+2..^1]:
      result.add opening.a ..< opening.a, later
      result.add opening, later
  result = result.deduplicate


func isApart(reading: ReadingText, border: int): bool =
  ## Test whether no word before border quotes, stresses or joins one after it.
  reading.units.allIt(reading.occurrences[it.words[0]].start >= border or
      reading.occurrences[it.words[^1]].start < border)


func isReadClosed(reading: ReadingText): bool =
  ## Test whether text reads too where each quotation that it leaves open ends with it.
  let
    terminals = reading.units.filterIt(it.is_read).mapIt(it.terminal)
    missing = terminals.closersMissing
  missing.len == 0 or readGrammar(terminals & missing).is_read


func isSound(reading: ReadingText): bool =
  ## Test whether text reads with no fault before `su`, which erases only words (19.13).
  ##   Cost: text that holds `su` is never sound here, and `isWhole` then judges it.
  reading.is_read and
      reading.occurrences.allIt(it.reading.toTerminal != some(Selmaho.Su.toTerminal))


func repairs(
  text: string, texts: var TextsKept, sentences: openArray[SentenceInner],
  places: openArray[seq[Slice[int]]], k: int, should_close = false
): seq[Repair] =
  ## Find each repair of sentence `k`, by reading text for each change of word at `places[k]`.
  ##   Routine stays whole past 60 lines, since each stage reads bounds and tests of first one.
  ##   Read sentence alone first, since most changes fail there, then with sentences beside it.
  ##     Both times, words that open and close quotation around it stand there too.
  ##     Keep each quotation open to its end where asked, since change can move end of open one.
  ##   Sentence takes erased words on each side with it, since they can be one misspelled word.
  ##   `texts` keeps words and sentences that parser read, since two changes differ in one word.
  let
    count = sentences[k].countTried(places[k])
    past = places[k][^1].b + 1
    start = if k > 0: places[k-1][^1].b + 1 else: 0
    start_window = if k > 0: places[k-1][0].a else: 0
    finish = if k < places.high: places[k+1][0].a - 1 else: text.high
    finish_window = if k < places.high: places[k+1][^1].b else: text.high
    finish_tried = if count > places[k].len: finish + 1 else: places[k][count-1].b
    pieces = text.pieces(start..finish)
    words_held = pieces.mapIt(text[it].toLowerAscii)
    openings = (1..pieces.high).toSeq.filterIt(words_held[it-1].isQuoting)
    misspelled =
      if words_held.anyIt(it.isHiding): @[]
      else: sentences[k].leaves.filterIt(it.terminal in TERMINALS_MISSPELLED).mapIt(
        it.words[0].start ..< it.words[^1].finish
      )
    before = sentences[k].before_near & " "
    before_window = (if k > 0: sentences[k-1].before else: "") & " "
    after = " " & sentences[k].after_near
    # End next sentence, so fault of it stays out of words that close quotation after it.
    after_window = if k < places.high: " .i " & sentences[k+1].after else: " "

  func isMended(
    repair: Repair, texts: var TextsKept, word: string, finish: int, edges: Edges
  ): bool =
    ## Test whether bytes up to `finish` read with repair, alone and beside sentences around.
    func shifted(first: int): Slice[int] = repair.span.a - first .. repair.span.b - first
      ## Bound place of repair in part of text.
    func mended(first, last: int): string =
      ## Make repair in part of text.
      text[first..last].mended(Repair(span: first.shifted), word, edges)
    let
      sentence = mended(start, finish)
      part = before & sentence
      reading = texts.readText(part & (if finish == finish_window: after_window else: after))
    if not reading.is_read or not reading.isApart(part.len): return false
    if text[start..finish].isTurned(sentence, start.shifted): return false
    if should_close and not reading.isReadClosed: return false
    if (start_window, finish_window) == (start, finish) and reading.isSound: return true
    let window = before_window & mended(start_window, finish_window) & after_window
    if texts.readText(window).isSound: return true  # Most windows are, and `isWhole` is slower.
    window.isWhole(before_window.len + start - start_window ..
        window.high - after_window.len - (finish_window - finish))

  template tryAll(place: Slice[int], finish: int) =
    ## Keep each class whose word repairs sentence at place, and change that takes word out.
    ##   Word that opens quotation also closes it, and any later word closes one that place opens.
    let
      edges = text.marksAround(place)
      is_opening = openings.anyIt(pieces[it].a == place.a or
          text.isSamePlace(pieces[it].a ..< pieces[it].a, place))
      ends = if is_opening: words_held else: openings.mapIt(words_held[it])
      is_stuck = misspelled.anyIt(place.len == 0 or not it.isTouching(place))
    if place.len > 0 and not is_stuck and Repair(span: place).isMended(texts, "", finish, edges):
      result.add Repair(span: place)
    for (terminal, words) in WORDS_BY_CLASS:
      if is_stuck and terminal != Selmaho.Zoi.toTerminal: continue
      let
        free = words.filterIt(it.strip(chars = ENDS_PIECE) notin ends)
        (word, named) = if free.len > 0: (free[0], "") else: (words[0], words[0])
        repair = Repair(span: place, terminal: some(terminal), word: named)
      if repair.isMended(texts, word, finish, edges): result.add repair

  # Take word out, put other one in its place, and add one before it.
  for at in 0 ..< min(count, places[k].len):
    let place = places[k][at]
    place.tryAll(finish)
    (place.a ..< place.a).tryAll(finish)

  # Put one word in place of words that touch, since misspelled word can read as several.
  let words = text[start..finish].words.mapIt(it.a + start)
  for place in pieces:
    if place.a > finish_tried or words.countIt(it in place) < 2: continue
    place.tryAll(finish)

  # Reach past last word, where word can be missing, or `.i` can stand by mistake.
  if count > places[k].len:
    (past..<past).tryAll(finish)
    if k < places.high: places[k+1][0].tryAll(finish_window)

  # Open or close quotation, where class of word is not enough.
  for change in text.changesQuoting(start..finish):
    if change.span.a > finish_tried: continue
    let places_same = result.filterIt(it.terminal == change.terminal and
        text.isSamePlace(it.span, change.span))
    if places_same.anyIt(it.word in ["", change.word]): continue
    if change.isMended(texts, change.word, finish, text.marksAround(change.span)):
      result.add change

  result = result.sortedByIt(it.span.a)



#[ Surface ]#

func faults*(text, nif: string): seq[Fault] =
  ## Find each sentence with fault, beside each change of one word that makes it read.
  ##   Read NIF that `toNif` or `toNifParts` of parser writes for text, with marks of error.
  ##   Bytes count in text, so `text[fault.span]` gives words of sentence.
  ##   Raise `ValueError` where NIF does not read, holds bytes past text, or breaks grammar.
  let leaves = nif.toSentence
  if leaves.anyIt(it.words[^1].finish > text.len):
    raise newException(ValueError, &"NIF should hold bytes of its text; got `{text}`.")
  let
    sentences = leaves.toSentences.mapIt(text.toSentencesInner(it)).concat
    places = sentences.mapIt(text.places(it.leaves))
  var texts: TextsKept
  for k, sentence in sentences:
    if not sentence.is_faulty: continue
    let span = places[k].span
    var repairs: seq[Repair]
    # Search sentence before quotation too, where this one shows fault of bridi around it.
    for at in 0..k:
      if at < k and (sentence.is_own or sentences[at].shown.get(-1) notin span): continue
      if sentences[at].leaves.isDeep: continue
      let found = text.repairs(
        texts, sentences, places, at, should_close = sentences[at].is_inner
      )
      repairs.add found
      if found.len == 0 and sentences[at].is_inner:
        repairs.add text.repairs(texts, sentences, places, at)
    # Both sentences can change `.i` between them.
    result.add Fault(span: span, repairs: repairs.deduplicate)
