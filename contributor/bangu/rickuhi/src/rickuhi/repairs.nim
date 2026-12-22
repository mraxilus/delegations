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
##   | `mend`   | text with one repair made                   |                    |
##   |----------|---------------------------------------------|--------------------|
##
##   Parser decides what reads, so each repair is change that `readGrammar` accepted (CLL 21.1).
##     So search holds no rule of grammar of its own, and prefers no repair over other one.
##     Choice of repair and of word needs meaning of text, which stands outside this module.
##   Repair names class of word, since grammar sees class alone.
##     Cost: caller finds word, and reads mended text again.
##   Word stands with its indicators, and with words that it quotes, as one terminal of grammar.
##     Sign as `$` writes several words, and holds bytes of none, so no repair changes those alone.
##   Sentence is what parser cuts at `.i` and `ni'o`, so fault never reaches past it.
##     Cost: text whose sentences read alone and not together gives first such fault alone.
##   Change of one word repairs no sentence with two faults, so such sentence has no repair here.
##     Two words that no stage reads are such faults, since each one must go.
##   Parser stops at first word that no reading takes, given words before it.
##     So change past that word repairs nothing, and search tries none there.
##   Words that `si`, `sa` and `su` erase, and those after `fa'o`, are no fault (19.13, 19.15).
##     So search drops text before last `su`, which parser keeps.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ricysoho


type  #  Define fault and its repairs, and sentence that search tries them on.
  Repair* = object  ## Define change of one word that makes sentence read.
    span*: Slice[int]
      ## Hold bytes of word that change takes out.
      ##   Empty where change adds word, right before byte `span.a`.
    terminal*: Option[Terminal]  ## Hold class of word to put there; none where word goes out alone.

  Fault* = object  ## Define one sentence that parser marks.
    span*: Slice[int]  ## Hold bytes of sentence, from its first word to its last.
    repairs*: seq[Repair]  ## Hold repairs in order of text; empty where one word is not enough.

  Sentence = object  ## Define words that grammar reads together, with each word that none reads.
    terminals: seq[Terminal]
    spans: seq[Slice[int]]  ## Hold bytes of each terminal.
    unread: seq[tuple[at: int, span: Slice[int]]]
      ## Hold bytes of each word that no stage reads, and terminal that it stands before.


const  #  Name classes that repair tries, and marks that are no fault.
  TERMINALS = Selmaho.toSeq.mapIt(it.toTerminal) & @[TERMINAL_BRIVLA, TERMINAL_CMENE]
  TERMINAL_ERASED = TAG_UNREAD & " " & $Selmaho.Su  ## Name leaf that ends text before it.
  TERMINALS_SILENT = [
    TERMINAL_ERASED, TAG_UNREAD & " Erasure", TAG_UNREAD & " " & $Selmaho.Faho,
    TAG_UNREAD & " Stream " & $Selmaho.Faho,
  ]
    ## List leaves whose words CLL takes out of text, so none is fault.



#[ Sentences of Text ]#

func span(terminal: TerminalNif): Slice[int] = terminal.words[0].start ..< terminal.words[^1].finish
  ## Bound bytes of terminal, from its first word to its last.


func countLeaves(node: Node): int =
  ## Count terminals under node.
  if node.is_terminal: return 1
  for child in node.children: result += child.countLeaves


func isBroken(node: Node): bool = not node.is_terminal and node.stop.isSome
  ## Test whether grammar refused sentence that node stands for.


func isRead(terminals: openArray[Terminal]): bool = terminals.readGrammar.is_read
  ## Test whether grammar accepts terminals.


func toText(leaves: openArray[TerminalNif]): Sentence =
  ## Split leaves of text into terminals that grammar reads, and words that no stage reads.
  ##   Raise `ValueError` where grammar has no class of name of leaf.
  for leaf in leaves:
    if leaf.terminal == TERMINAL_ERASED: result = Sentence()
    if leaf.terminal in TERMINALS_SILENT: continue
    if leaf.terminal.startsWith(TAG_UNREAD):
      result.unread.add (result.terminals.len, leaf.span)
    else:
      result.terminals.add leaf.terminal.toTerminal
      result.spans.add leaf.span


func slice(text: Sentence, first, last: int): Sentence =
  ## Take sentence of terminals `first ..< last`, with unread words that stand in it.
  ##   Unread word before `.i` belongs to sentence before it.
  result.terminals = text.terminals[first ..< last]
  result.spans = text.spans[first ..< last]
  for (at, span) in text.unread:
    if at in first + 1 .. last or (at == 0 and first == 0): result.unread.add (at - first, span)


func toSentences(text: Sentence): seq[Sentence] =
  ## Cut text into sentences as parser does, and keep each one that holds fault.
  let
    parts = text.terminals.readGrammarParts.parts
    reading = text.terminals.readGrammar
  var
    bounds = @[0]
    is_broken = false
  for part in parts:
    bounds.add bounds[^1] + part.countLeaves
    is_broken = is_broken or part.isBroken

  # Join sentences where cut hides what whole text shows.
  #   Whole can read where its parts do not, and parts can read where whole does not.
  if reading.is_read and is_broken: bounds = @[0, text.terminals.len]
  elif not reading.is_read and not is_broken:
    var last = bounds.high
    while last > 1 and bounds[last - 1] > reading.at: dec last
    var first = last - 1
    while first > 0 and text.terminals[bounds[first] ..< bounds[last]].isRead: dec first
    bounds.delete first + 1 ..< last

  for k in 1 .. bounds.high:
    let sentence = text.slice(bounds[k - 1], bounds[k])
    if sentence.unread.len > 0 or not sentence.terminals.isRead: result.add sentence



#[ Repairs of Sentence ]#

func start(sentence: Sentence, at: int): int =
  ## Find byte where terminal opens, or byte past last one.
  if at < sentence.spans.len: sentence.spans[at].a else: sentence.spans[^1].b + 1


func isWritten(sentence: Sentence, at: int): bool =
  ## Test whether terminal has bytes that change can reach, and opens past those of sign before it.
  ##   Parser gives words that sign as `$` stands for no bytes, and place where number opens.
  if at == sentence.spans.len: return true
  let span = sentence.spans[at]
  span.len > 0 and (at == 0 or sentence.spans[at-1].len > 0 or sentence.spans[at-1].a < span.a)


func repairsUnread(sentence: Sentence): seq[Repair] =
  ## Find each repair of sentence that holds one word that no stage reads.
  ##   That word must go, so each repair stands at its place.
  let (at, span) = sentence.unread[0]
  if sentence.terminals.isRead: result.add Repair(span: span)
  for terminal in TERMINALS:
    var tried = sentence.terminals
    tried.insert(terminal, at)
    if tried.isRead: result.add Repair(span: span, terminal: some(terminal))


func repairsRead(sentence: Sentence): seq[Repair] =
  ## Find each repair of sentence whose words all read, and which grammar refuses.
  ##   Read sentence once for each word up to stop, each class and each kind of change.
  let
    terminals = sentence.terminals
    stop = terminals.readGrammar.at
  for at in 0 .. min(stop, terminals.len):
    if not sentence.isWritten(at): continue
    if at < terminals.len:
      var tried = terminals
      tried.delete at
      if tried.isRead: result.add Repair(span: sentence.spans[at])
      for terminal in TERMINALS:
        tried = terminals
        tried[at] = terminal
        if tried.isRead: result.add Repair(span: sentence.spans[at], terminal: some(terminal))
    for terminal in TERMINALS:
      var tried = terminals
      tried.insert(terminal, at)
      if tried.isRead:
        let start = sentence.start(at)
        result.add Repair(span: start ..< start, terminal: some(terminal))



#[ Surface ]#

func faults*(nif: string): seq[Fault] =
  ## Find each sentence that parser marks, beside each change of one word that makes it read.
  ##   Read NIF that `toNif` or `toNifParts` of parser writes for text with marks of error.
  ##   Bytes count in text that parser read, so `text[fault.span]` gives words of sentence.
  ##   Raise `ValueError` where NIF does not read, or its tree does not follow grammar.
  var leaves: seq[TerminalNif]
  for node in nif.readModule:
    if not node.text.startsWith('.'): discard node.toTree(leaves)
  for sentence in leaves.toText.toSentences:
    let spans = sentence.spans & sentence.unread.mapIt(it.span)
    result.add Fault(
      span: spans.mapIt(it.a).min .. spans.mapIt(it.b).max,
      repairs: (
        case sentence.unread.len
        of 0: sentence.repairsRead
        of 1: sentence.repairsUnread
        else: @[]
      ),
    )


func mend*(text: string, repair: Repair, word = ""): string =
  ## Make one repair of text, with word of class that repair names.
  ##   Leave `word` empty where repair takes word out alone.
  ##   One space parts word from text on each side, and ends each run of space there.
  ##   Read result again, since nothing here checks that word has that class.
  let (before, after) = (text[0 ..< repair.span.a], text[repair.span.b + 1 .. ^1])
  [before.strip(leading = false), word, after.strip(trailing = false)]
    .filterIt(it.len > 0)
    .join(" ")
