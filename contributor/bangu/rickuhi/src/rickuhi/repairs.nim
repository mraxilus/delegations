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
##   Parser decides what reads, so each repair is text that parser read again (CLL 21.1).
##     Search makes each change in text, with one word of each class, and beside sentences around.
##     So search holds no rule of its own, and prefers no repair over other one.
##     Classes alone say less, since `zo`, `ba'e`, `bu` and `zei` change how word beside them reads.
##     Choice of repair and of word needs meaning of text, which stands outside this module.
##   Repair names class of word, since words of one class read alike.
##     Cost: caller finds word, and reads repaired text again.
##     Text that `zoi` opens and nothing closes has no repair, since `zoi` names its own end.
##   Sentence is what parser cuts at `.i` and `ni'o`, and `.i` or `ni'o` after it can go too.
##     Sentence reads alone with its repair too, so no repair quotes or stresses `.i` after it.
##     Text whose sentences read alone and not together shows first such fault alone.
##     Cost: such fault is hidden while other sentence has fault, so caller asks again after repair.
##   Change of one word repairs no sentence with two faults, so such sentence has no repair here.
##   Parser stops at first word that no reading takes, given words before it.
##     So change past that word repairs nothing, but where `bu` or `zei` joins word right after it.
##     Search tries one word past it, and each word where no stage reads some word.
##   Words that `si`, `sa` and `su` erase, and those after `fa'o`, are no fault (19.13, 19.15).
##     So no repair adds one of those four, which would hide fault and not repair it.
##     Cost: no repair touches erased word, though misspelled word can read as one, as `vasi` does.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strformat, strutils]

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

  Sentence = seq[TerminalNif]  ## Define leaves that grammar reads together, unread ones among them.


func wordNamed(selmaho: Selmaho): string = ($selmaho).toLowerAscii.replace('h', '\'')
  ## Give word that names its selma'o, i.e. `ko'a` for `KOhA`.


const  #  Name words that repair tries, and marks that are no fault.
  SELMAHO_ERASING = {Selmaho.Faho, Selmaho.Sa, Selmaho.Si, Selmaho.Su}
  WORDS = Selmaho.toSeq.filterIt(it notin SELMAHO_ERASING).mapIt((it.toTerminal, it.wordNamed)) &
      @[(TERMINAL_BRIVLA, "broda"), (TERMINAL_CMENE, ".alis.")]
    ## Give each class one word that search puts in text.
  TERMINALS_CUTTING = [Selmaho.I.toTerminal, Selmaho.Niho.toTerminal]
    ## List words that open sentence.
  TERMINAL_ERASED = TAG_UNREAD & " " & $Selmaho.Su  ## Name leaf that ends text before it.
  TERMINALS_SILENT = [
    TERMINAL_ERASED, TAG_UNREAD & " Erasure", TAG_UNREAD & " " & $Selmaho.Faho,
    TAG_UNREAD & " Stream " & $Selmaho.Faho,
  ]
    ## List leaves whose words CLL takes out of text, so none is fault.



#[ Change of Text ]#

func mend*(text: string, repair: Repair, word = ""): string =
  ## Make one repair of text, with word of class that repair names.
  ##   Leave `word` empty where repair takes word out alone.
  ##   One space parts word from text on each side, and ends each run of space there.
  ##     Period beside word stays, which parser reads as pause.
  ##   Read result again, since nothing here checks that word has that class.
  let (before, after) = (text[0 ..< repair.span.a], text[repair.span.b + 1 .. ^1])
  [before.strip(leading = false), word, after.strip(trailing = false)]
    .filterIt(it.len > 0)
    .join(" ")



#[ Sentences of Text ]#

func countLeaves(node: Node): int =
  ## Count terminals under node.
  if node.is_terminal: return 1
  for child in node.children: result += child.countLeaves


func isUnread(leaf: TerminalNif): bool = leaf.terminal.startsWith(TAG_UNREAD)
  ## Test whether no stage reads words of leaf.


func isRead(terminals: openArray[Terminal]): bool = terminals.readGrammar.is_read
  ## Test whether grammar accepts terminals.


func terminals(sentence: Sentence): seq[Terminal] =
  ## List classes of words that grammar reads.
  ##   Raise `ValueError` where grammar has no class of name of leaf.
  for leaf in sentence:
    if not leaf.isUnread: result.add leaf.terminal.toTerminal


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


func toSentences(text: Sentence): seq[Sentence] =
  ## Cut text into sentences at `.i` and `ni'o`, as parser does.
  ##   Parser cuts after `tu'e` too, and that cut goes, since `tu'e` can be fault of its sentence.
  ##   Unread word before `.i` belongs to sentence before it.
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
  elif not reading.is_read and not is_broken:
    var last = bounds.high
    while last > 1 and bounds[last-1] > reading.at: dec last
    var first = last - 1
    while first > 0 and terminals[bounds[first]..<bounds[last]].isRead: dec first
    bounds.delete first + 1 ..< last

  # Give each leaf to its sentence.
  count = 0
  for leaf in text:
    if result.len == 0 or (not leaf.isUnread and count in bounds[1..^2]): result.add @[]
    if not leaf.isUnread: inc count
    result[^1].add leaf



#[ Repairs of Sentence ]#

func writtenAt(text: string, at: int): Slice[int] =
  ## Bound sign that stands for words with no bytes of their own, as `$5` does.
  result = at .. at - 1
  while result.a > 0 and text[result.a-1] notin Whitespace: dec result.a
  while result.b < text.high and text[result.b+1] notin Whitespace: inc result.b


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


func words*(text: string): seq[Slice[int]] =
  ## Bound each word that writer wrote, erased ones among them; `picks` reaches it.
  text.merged(text.readTextMarked.occurrences.mapIt(it.start..<it.finish))


func span(places: openArray[Slice[int]]): Slice[int] = places[0].a .. places[^1].b
  ## Bound bytes of sentence, from its first word to its last.


func countTried(sentence: Sentence, places: openArray[Slice[int]]): int =
  ## Count places where change can repair sentence.
  ##   That is one place past word where grammar stops, or each place where some word is unread.
  let reading = sentence.terminals.readGrammar
  if reading.is_read or reading.at >= sentence.len or sentence.anyIt(it.isUnread):
    return places.len + 1
  places.countIt(it.a < sentence[reading.at].words[^1].finish) + 1


func sentences*(text: string): seq[Slice[int]] =
  ## Bound each sentence of text; `picks` reaches it.
  text.readTextMarked.toNif.toSentence.toSentences.mapIt(text.places(it).span)


func isWhole*(text: string, kept: Slice[int]): bool =
  ## Test whether no sentence with fault reaches into bytes `kept` of text; `picks` reaches it.
  let sentences = text.readTextMarked.toNif.toSentence.toSentences
  for sentence in sentences:
    let span = text.places(sentence).span
    if span.a <= kept.b and span.b >= kept.a and sentence.isFaulty: return false
  true


func repairs(
  text: string, sentence: Sentence, places: openArray[seq[Slice[int]]], k: int
): seq[Repair] =
  ## Find each repair of sentence whose words stand at `places[k]`, by reading text for each change.
  ##   Read sentence alone first, since most changes fail there, then with sentences beside it.
  let
    count = sentence.countTried(places[k])
    (start, finish) = (places[k][0].a, places[k][^1].b)
    start_kept = if k > 0: places[k-1][^1].b + 1 else: 0
    start_window = if k > 0: places[k-1][0].a else: 0
    finish_next = if k < places.high: places[k+1][^1].b else: finish
    finish_window = if k < places.high: finish_next else: text.high

  func isMended(repair: Repair, word: string, finish: int): bool =
    ## Test whether bytes up to `finish` read with repair, alone and beside sentences around.
    func mended(first, last: int): string =
      ## Make repair in part of text.
      let span = repair.span.a - first .. repair.span.b - first
      text[first..last].mend(Repair(span: span), word)
    if not mended(start, finish).readText.is_read: return false
    if (start_window, finish_window) == (start, finish): return true
    let window = mended(start_window, finish_window)
    window.isWhole(start_kept - start_window .. window.high - (finish_window - finish))

  template tryAll(place: Slice[int], finish: int) =
    ## Keep each word that repairs sentence at place.
    for (terminal, word) in WORDS:
      let repair = Repair(span: place, terminal: some(terminal))
      if repair.isMended(word, finish): result.add repair

  # Take word out, put other one in its place, and add one before it.
  for at in 0 ..< min(count, places[k].len):
    let place = places[k][at]
    if Repair(span: place).isMended("", finish): result.add Repair(span: place)
    place.tryAll(finish)
    (place.a ..< place.a).tryAll(finish)

  # Reach past last word, where word can be missing, or `.i` can stand by mistake.
  if count <= places[k].len: return
  (finish + 1 ..< finish + 1).tryAll(finish)
  if k == places.high: return
  let place = places[k+1][0]
  if Repair(span: place).isMended("", finish_next): result.add Repair(span: place)
  place.tryAll(finish_next)



#[ Surface ]#

func faults*(text, nif: string): seq[Fault] =
  ## Find each sentence that parser marks, beside each change of one word that makes it read.
  ##   Read NIF that `toNif` or `toNifParts` of parser writes for text, with marks of error.
  ##   Bytes count in text, so `text[fault.span]` gives words of sentence.
  ##   Raise `ValueError` where NIF does not read, holds bytes past text, or breaks grammar.
  let sentences = nif.toSentence.toSentences
  if sentences.anyIt(it.anyIt(it.words[^1].finish > text.len)):
    raise newException(ValueError, &"NIF should hold bytes of its text; got `{text}`.")
  let places = sentences.mapIt(text.places(it))
  for k, sentence in sentences:
    if not sentence.isFaulty: continue
    result.add Fault(span: places[k].span, repairs: text.repairs(sentence, places, k))
