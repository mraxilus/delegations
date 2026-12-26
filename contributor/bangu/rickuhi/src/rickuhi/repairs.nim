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
##   Sentence is what parser cuts at `.i` and `ni'o`, and `.i` or `ni'o` after it can go too.
##     Search cuts there inside `lu`, `to` and `tu'e` too, where parser reads all as one sentence.
##       So its time follows sentence, however long quotation around that is.
##       Sentences that open and close quotation stand around it in each text that parser reads.
##       Cost: fault in one of those hides fault inside quotation until its repair.
##       Cost: sentence whose `li'u` closes nothing is one with all before it, and takes longer.
##     Sentence reads alone with its repair too, so no repair quotes or stresses `.i` after it.
##     Text whose sentences read alone and not together shows first such fault alone.
##     Cost: such fault is hidden while other sentence has fault, so caller asks again after repair.
##   Change of one word repairs no sentence with two faults, so such sentence has no repair here.
##   Parser refuses sentence that nests its parts too deep, and calls that `RefusalText.Depth`.
##     No word of it is slip, so it is fault with no repair.
##     Parser refuses whole text of more than 877 paragraphs so too, and that is no fault.
##       Cost: fault that whole text alone shows stays hidden in such long text.
##   Parser stops at first word that no reading takes, given words before it.
##     So change past that word repairs nothing, but where `bu` or `zei` joins word right after it.
##     Search tries one word past it, and each word where no stage reads some word.
##   Words that `si`, `sa` and `su` erase, and those after `fa'o`, are no fault (19.13, 19.15).
##     So no repair adds one of those four, which would hide fault and not repair it.
##     Cost: no repair touches erased word, but where it touches other word.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strformat, strutils]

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
      ##   Empty where one word is not enough, or where parser stops at its limit of depth.

  Reading* = object  ## Define what parser says of one sentence; siblings reach it.
    span*: Slice[int]  ## Hold bytes of sentence, from its first word to its last.
    lines*: seq[Slice[int]]  ## Hold bytes of each part that `.i` or `ni'o` opens, first one too.
    is_faulty*: bool  ## Mark sentence that grammar refuses, or that holds word without reading.

  Sentence = seq[TerminalNif]  ## Define leaves that grammar reads together, unread ones among them.

  Frame = object  ## Define place of sentence among those that quotation holds.
    at: int  ## Hold place of its first terminal.
    before: seq[int]  ## Hold sentences that open quotation around it.
    after: seq[int]  ## Hold sentences that close it.
    closers: seq[Terminal]  ## Hold words of it that close quotation of sentence before it.
    openers: seq[Terminal]  ## Hold words of it that open quotation of sentence after it.
    is_stray: bool  ## Mark one whose word closes no quotation.

  SentenceInner = object  ## Define what search repairs at once, i.e. sentence of text or quotation.
    leaves: Sentence  ## Hold its leaves.
    before: seq[int]  ## Hold sentences that open quotation around it, by their places in text.
    after: seq[int]  ## Hold sentences that close it.
    is_faulty: bool  ## Mark sentence that grammar refuses beside those.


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


const  #  Name words that repair tries, and marks that are no fault.
  WORDS_BY_CLASS = constructWordsByClass()
    ## Give each class its words; search puts first one in text that ends no quotation there.
  ENDS_PIECE = Whitespace + {'.'}  ## List marks between two words that writer parts.
  TERMINALS_CUTTING = [Selmaho.I.toTerminal, Selmaho.Niho.toTerminal]
    ## List words that open sentence.
  TERMINAL_ERASED = TAG_UNREAD & " " & $Selmaho.Su  ## Name leaf that ends text before it.
  TERMINALS_SILENT = [
    TERMINAL_ERASED, TAG_UNREAD & " Erasure", TAG_UNREAD & " " & $Selmaho.Faho,
    TAG_UNREAD & " Stream " & $Selmaho.Faho,
  ]
    ## List leaves whose words CLL takes out of text, so none is fault.



#[ Change of Text ]#

func mend*(text: string, repair: Repair, word = repair.word): string =
  ## Make one repair of text, with word of class that repair names.
  ##   Leave `word` out where repair takes word out alone, or names word itself.
  ##   One space parts word from text on each side, and ends each run of space there.
  ##     Period that touches old word touches new one too, and marks pause.
  ##   Read result again, since nothing here checks that word has that class.
  let
    (before, after) = (text[0..<repair.span.a], text[repair.span.b+1..^1])
    (is_paused_before, is_paused_after) = (before.endsWith('.'), after.startsWith('.'))
  if word.len == 0 and is_paused_before:
    return before & after.strip(trailing = false, chars = ENDS_PIECE)
  result = before.strip(leading = false)
  let given = word.strip(leading = is_paused_before, trailing = is_paused_after, chars = {'.'})
  for part in [(given, is_paused_before), (after.strip(trailing = false), is_paused_after)]:
    if part[0].len == 0: continue
    if result.len > 0 and not part[1]: result.add ' '
    result.add part[0]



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
  for node in nif.readModule:
    if node.text.startsWith('.'): continue
    var leaves: seq[TerminalNif]
    discard node.toTree(leaves)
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


func frames(terminals: openArray[Terminal]): seq[Frame] =
  ## Find each sentence, inside quotation too, and which ones open and close that quotation.
  ##   Quotation of `lu` is one part that holds sentences, as those of `to` and `tu'e` are.
  ##   Word that closes part closes each one inside it too, as parser has it.
  let (openers, closers) = (OPENERS.mapIt(it.toTerminal), CLOSERS.mapIt(it.toTerminal))
  var opened: seq[tuple[terminal: Terminal, k: int]]
  result = @[Frame()]
  for at, terminal in terminals:
    let k = result.high
    if terminal in openers: opened.add (terminal, k)
    elif terminal in closers:
      let opener = openers[closers.find(terminal)]
      if opened.allIt(it.terminal != opener):
        result[k].is_stray = true
        continue
      while opened[^1].terminal != opener: opened.setLen(opened.len - 1)
      let first = opened.pop.k
      if first == k: continue
      for inner in first..<k: result[inner].after.add result[k].before.filterIt(it > inner) & k
      result[k].closers.add terminal
    elif at > result[^1].at and terminals.isCutAt(at, some(terminals[at-1])):
      result[k].openers = opened.filterIt(it.k == k).mapIt(it.terminal)
      result.add Frame(at: at, before: opened.mapIt(it.k).deduplicate(isSorted = true))
  for frame in result.mitems: frame.after = frame.after.sorted.deduplicate(isSorted = true)


func forms(frame: Frame): seq[seq[Terminal]] =
  ## List least sentences that open and close same quotations.
  ##   Quotation can stand alone, or beside selbri where sentence after it needs whole bridi.
  let
    start = if frame.at > 0: @[Selmaho.I.toTerminal] else: @[]
    opening = frame.openers.mapIt(@[it, TERMINAL_BRIVLA]).concat
  result = @[start & TERMINAL_BRIVLA & frame.closers & opening]
  if frame.closers.len == 0 and opening.len > 0: result.add start & opening


func toSentencesInner(sentence: Sentence, first: int): seq[SentenceInner] =
  ## Cut sentence with fault into those that its quotations hold, and judge each one.
  ##   Give those before and after by their places in text, where sentence stands at `first`.
  ##   Judge it beside sentences that open and close its quotation, since no other one matters.
  ##     Where those do not read around least sentence, their own fault comes first.
  ##   Give whole sentence where that does not find word where grammar stops.
  ##     Do so too where word closes no quotation, since one can open anywhere before it.
  let whole = SentenceInner(leaves: sentence, is_faulty: sentence.isFaulty)
  if not whole.is_faulty or sentence.isDeep: return @[whole]
  let
    terminals = sentence.terminals
    frames = terminals.frames
    parts = sentence.cutAt(frames[1..^1].mapIt(it.at))
    reading = terminals.readGrammar
  for k, frame in frames:
    let
      before = frame.before.mapIt(parts[it]).concat
      after = frame.after.mapIt(parts[it]).concat
      is_framed = not (before & after).anyIt(it.isUnread) and
          frame.forms.anyIt((before.terminals & it & after.terminals).isRead)
    result.add SentenceInner(
      leaves: parts[k],
      before: frame.before.mapIt(it + first),
      after: frame.after.mapIt(it + first),
      is_faulty: is_framed and (before & parts[k] & after).isFaulty,
    )

  # Check first fault against word where grammar stops in whole sentence.
  #   Stop at `.i` that opens sentence is fault of one before it.
  let at = result.mapIt(it.is_faulty).find(true)
  if at < 0 or frames[at].is_stray: return @[whole]
  if reading.is_read or parts[at].anyIt(it.isUnread): return
  for k in at & frames[at].after:
    let finish = if k < frames.high: frames[k+1].at else: terminals.len
    if reading.at in frames[k].at + ord(k > 0) .. finish: return
  @[whole]


func toSentencesInner(text: Sentence): seq[SentenceInner] =
  ## Cut text into sentences, and one with fault into those that its quotations hold.
  for sentence in text.toSentences: result.add sentence.toSentencesInner(result.len)



#[ Repairs of Sentence ]#

func isParting(text: string, at: int): bool =
  ## Test whether byte parts two words, as space does, and period that stands inside no number.
  text[at] in Whitespace or (text[at] == '.' and
      not (at in 1 ..< text.high and text[at-1] in Digits and text[at+1] in Digits))


func writtenAt(text: string, at: int): Slice[int] =
  ## Bound sign that stands for words with no bytes of their own, as `$5` does.
  ##   Period ends it, so sign in `$5.i` stays apart from sentence after it.
  result = at .. at - 1
  while result.a > 0 and not text.isParting(result.a - 1): dec result.a
  while result.b < text.high and not text.isParting(result.b + 1): inc result.b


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


func shown*(text: string): string = text.splitWhitespace.join(" ")
  ## Write part of text on one line; `picks`, `referents` and `slips` reach it.


func words*(text: string): seq[Slice[int]] =
  ## Bound each word that writer wrote, erased ones among them; `picks` reaches it.
  text.merged(text.readTextMarked.occurrences.mapIt(it.start..<it.finish))


func span(places: openArray[Slice[int]]): Slice[int] = places[0].a .. places[^1].b
  ## Bound bytes of sentence, from its first word to its last.


func countTried(sentences: openArray[SentenceInner], places: openArray[Slice[int]], k: int): int =
  ## Count places where change can repair sentence.
  ##   That is one place past word where grammar stops, or each place where some word is unread.
  let
    before = sentences[k].before.mapIt(sentences[it].leaves).concat.terminals
    reading = (before & sentences[k].leaves.terminals).readGrammar
  if reading.is_read or reading.at - before.len >= sentences[k].leaves.len or
      sentences[k].leaves.anyIt(it.isUnread): return places.len + 1
  places.countIt(it.a < sentences[k].leaves[reading.at-before.len].words[^1].finish) + 1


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
  let sentences = text.readTextMarked.toNif.toSentence.toSentences
  for sentence in sentences:
    if not text.places(sentence).span.isTouching(kept): continue
    for inner in sentence.toSentencesInner(0):
      if inner.is_faulty and text.places(inner.leaves).span.isTouching(kept): return false
  true


func pieces(text: string, span: Slice[int]): seq[Slice[int]] =
  ## Bound each piece of sentence that space or period ends.
  ##   Quotation of `zoi` is one word of parser, and its words are pieces here.
  var start = span.a
  for at in span.a .. span.b + 1:
    if at <= span.b and text[at] notin ENDS_PIECE: continue
    if at > start: result.add start..<at
    start = at + 1


func isQuoting(piece: string): bool = piece.readWord.toTerminal == some(Selmaho.Zoi.toTerminal)
  ## Test whether piece is `zoi` or `la'o`.


func terminal(piece: string): Option[Terminal] =
  ## Give class of word, digit among them, which stands for word of `PA`.
  if piece.len == 1 and piece[0] in Digits: some(Selmaho.Pa.toTerminal)
  else: piece.readWord.toTerminal


func isSamePlace(text: string, a, b: Slice[int]): bool =
  ## Test whether two changes stand at one place, i.e. where nothing but space parts added words.
  a == b or (a.len == 0 and b.len == 0 and
      text[min(a.a, b.a) ..< max(a.a, b.a)].allCharsInSet(ENDS_PIECE))


func changesQuoting(text: string, pieces: openArray[Slice[int]]): seq[Repair] =
  ## List each change that puts word of sentence where it opens or closes quotation of `zoi`.
  let words = pieces.mapIt(text[it].toLowerAscii)
  for at in 0 ..< words.high:
    if not words[at].isQuoting: continue
    let opening = pieces[at+1]
    func add(changes: var seq[Repair], span: Slice[int], word: string) =
      ## Keep change where word is one of lojban, as end of quotation is, and erases nothing.
      let terminal = word.terminal
      if terminal.isNone or terminal.get in SELMAHO_ERASING.mapIt(it.toTerminal): return
      changes.add Repair(span: span, terminal: terminal, word: word)

    # Close with word that opens quotation, or open with word that can close it.
    for later in at + 2 .. words.high:
      let place = pieces[later]
      result.add place.a ..< place.a, words[at+1]
      result.add place, words[at+1]
      result.add opening.a ..< opening.a, words[later]
      result.add opening, words[later]
    result.add pieces[^1].b + 1 .. pieces[^1].b, words[at+1]
  result = result.deduplicate


func isApart(reading: ReadingText, border: int): bool =
  ## Test whether no word before border quotes, stresses or joins one after it.
  reading.units.allIt(reading.occurrences[it.words[0]].start >= border or
      reading.occurrences[it.words[^1]].start < border)


func written(text: string, places: openArray[seq[Slice[int]]], apart: openArray[int]): string =
  ## Write sentences that open or close quotation, one after other.
  for k in apart: result.add " " & text[places[k].span]


func repairs(
  text: string, sentences: openArray[SentenceInner], places: openArray[seq[Slice[int]]], k: int
): seq[Repair] =
  ## Find each repair of sentence `k`, by reading text for each change of word at `places[k]`.
  ##   Routine stays whole past 60 lines, since each stage reads bounds and tests of first one.
  ##   Read sentence alone first, since most changes fail there, then with sentences beside it.
  ##     Both times, sentences that open and close its quotation stand around it.
  ##   Sentence takes erased words on each side with it, since they can be one misspelled word.
  let
    count = sentences.countTried(places[k], k)
    past = places[k][^1].b + 1
    start = if k > 0: places[k-1][^1].b + 1 else: 0
    start_window = if k > 0: places[k-1][0].a else: 0
    finish = if k < places.high: places[k+1][0].a - 1 else: text.high
    finish_window = if k < places.high: places[k+1][^1].b else: text.high
    finish_tried = if count > places[k].len: finish + 1 else: places[k][count-1].b
    pieces = text.pieces(start..finish)
    words_held = pieces.mapIt(text[it].toLowerAscii)
    openings = (1..pieces.high).toSeq.filterIt(words_held[it-1].isQuoting)
    before = text.written(places, sentences[k].before) & " "
    before_window =
      if k == 0: " "
      else: text.written(places, (sentences[k-1].before & sentences[k].before).filterIt(it < k - 1)
        .sorted.deduplicate(isSorted = true)) & " "
    after_whole = text.written(places, sentences[k].after)
    after_window = text.written(places, sentences[k].after.filterIt(it > k + 1))

  func isMended(repair: Repair, word: string, finish: int): bool =
    ## Test whether bytes up to `finish` read with repair, alone and beside sentences around.
    func mended(first, last: int): string =
      ## Make repair in part of text.
      let span = repair.span.a - first .. repair.span.b - first
      text[first..last].mend(Repair(span: span), word)
    let
      after = if finish == finish_window: after_window else: after_whole
      part = before & mended(start, finish)
      reading = (part & after).readText
    if not reading.is_read or not reading.isApart(before.len) or not reading.isApart(part.len):
      return false
    if (start_window, finish_window) == (start, finish): return true
    let window = before_window & mended(start_window, finish_window) & after_window
    window.isWhole(before_window.len + start - start_window ..
        window.high - after_window.len - (finish_window - finish))

  template tryAll(place: Slice[int], finish: int) =
    ## Keep each class whose word repairs sentence at place.
    ##   Word that opens quotation also closes it, and any later word closes one that place opens.
    let
      is_opening = openings.anyIt(pieces[it].a == place.a or
          text.isSamePlace(pieces[it].a ..< pieces[it].a, place))
      ends = if is_opening: words_held else: openings.mapIt(words_held[it])
    for (terminal, words) in WORDS_BY_CLASS:
      let
        free = words.filterIt(it.strip(chars = ENDS_PIECE) notin ends)
        (word, named) = if free.len > 0: (free[0], "") else: (words[0], words[0])
        repair = Repair(span: place, terminal: some(terminal), word: named)
      if repair.isMended(word, finish): result.add repair

  # Take word out, put other one in its place, and add one before it.
  for at in 0 ..< min(count, places[k].len):
    let place = places[k][at]
    if Repair(span: place).isMended("", finish): result.add Repair(span: place)
    place.tryAll(finish)
    (place.a ..< place.a).tryAll(finish)

  # Put one word in place of words that touch, since misspelled word can read as several.
  let words = text[start..finish].words.mapIt(it.a + start)
  for place in pieces:
    if place.a > finish_tried or words.countIt(it in place) < 2: continue
    if Repair(span: place).isMended("", finish): result.add Repair(span: place)
    place.tryAll(finish)

  # Reach past last word, where word can be missing, or `.i` can stand by mistake.
  if count > places[k].len:
    (past..<past).tryAll(finish)
    if k < places.high:
      let place = places[k+1][0]
      if Repair(span: place).isMended("", finish_window): result.add Repair(span: place)
      place.tryAll(finish_window)

  # Open or close quotation, where class of word is not enough.
  for change in text.changesQuoting(pieces):
    if change.span.a > finish_tried: continue
    let places_same = result.filterIt(it.terminal == change.terminal and
        text.isSamePlace(it.span, change.span))
    if places_same.anyIt(it.word in ["", change.word]): continue
    if change.isMended(change.word, finish): result.add change

  result = result.sortedByIt(it.span.a)



#[ Surface ]#

func faults*(text, nif: string): seq[Fault] =
  ## Find each sentence with fault, beside each change of one word that makes it read.
  ##   Read NIF that `toNif` or `toNifParts` of parser writes for text, with marks of error.
  ##   Bytes count in text, so `text[fault.span]` gives words of sentence.
  ##   Raise `ValueError` where NIF does not read, holds bytes past text, or breaks grammar.
  let sentences = nif.toSentence.toSentencesInner
  if sentences.anyIt(it.leaves.anyIt(it.words[^1].finish > text.len)):
    raise newException(ValueError, &"NIF should hold bytes of its text; got `{text}`.")
  let places = sentences.mapIt(text.places(it.leaves))
  for k, sentence in sentences:
    if not sentence.is_faulty: continue
    let repairs = if sentence.leaves.isDeep: @[] else: text.repairs(sentences, places, k)
    result.add Fault(span: places[k].span, repairs: repairs)
