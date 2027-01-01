## fendi pa clani ju'agri lo jufra poi ka'e se tcidu ta'i lo nu sepli to `#1489` toi
##   .i pa nu cenba pa jufra cu rinka lo nu le gunka cu tcidu le jufra po'o
##   .i ro drata jufra cu ponse le se tcidu be vo'a pu le nu cenba
##   .i le se tcidu be ro jufra cu gunma le se tcidu be le mulno ju'agri
##   .i `browser/suite_layers.nim` cu cipra le du'u le re se tcidu cu mintu
##
##   |---------------|----------------------------------------------------------------------------|
##   | lo cmene      | lo smuni                                                                   |
##   |---------------|----------------------------------------------------------------------------|
##   | `toSentences` | le stuzi be ro jufra ta'i lo lerfu po'o                                    |
##   | `Sentence`    | pa jufra poi se tcidu ta'i lo nu sepli                                     |
##   | `toGroups`    | le girzu be lo jufra poi no valsi be ke'a cu galfi lo bartu be ri          |
##   | `isJoinable`  | le du'u le tricu be ro girzu cu pagbu le tricu be le mulno ju'agri         |
##   | `stopAfter`   | le stuzi poi le gerna cu sisti bu'u ke'a ba lo nu tcidu le prula'i jufra   |
##   |---------------|----------------------------------------------------------------------------|
##
## ni'o le genturfa'i ji'a cu tcidu ro pagbu be pa selci'a ta'i lo nu sepli to `grammar.nim` pe
##     `ricysoho` toi
##   .i le vi datnyvei cu fendi pa ju'agri bu'u le stuzi poi le genturfa'i cu fendi bu'u ke'a
##   .i ku'i le genturfa'i na ralte le tricu be lo pagbu
##
## ni'o jdima fa lo nu so'o ju'agri cu se tcidu ta'i lo mulno
##   .i pa valsi be ri cu sitna ja vimcu lo valsi pe pa drata jufra
##   .i ja pa jufra be ri cu vasru no bridi gi'e lidne pa jufra
##   .i ca ro la'e di'u le gunka cu masno

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ricysoho/[grammar, prose, selmaho, tanru]
from ricysoho/dictionary import selmaho


type  # lo klesi pe pa jufra
  Sentence* = ref object
    ## pa jufra .a pa girzu be lo jufra be'o poi se tcidu ta'i lo nu sepli
    ##   .i ri me `ref` ki'u lo nu `JavaScript` da'i cu fukpi ro liste be ri ca ro nu punji ri
    terminals*: seq[Terminal]  ## ro genvla ta'i le porsi
    words*: seq[int]  ## le stuna'u be le pamoi valsi be ro cmima be `terminals`
    at_stop*: int
      ## le stuna'u be le genvla poi le gerna cu sisti bu'u ke'a ku'o ne'i `terminals`
      ##   .i li -1 va'o lo nu le gerna cu curmi le jufra
    is_local*: bool  ## no valsi cu sitna ja vimcu lo valsi poi bartu le jufra to `REFUSALS_FAR` toi
    is_headed: bool  ## le tricu cu vasru pa jgena pe `RULE_PARAGRAPHS` zi'e poi vasru pa panzi po'o
    is_grouped: bool
      ## le krasi valsi .e lo zifre galfi po'o cu lidne le jgena pe `RULE_PARAGRAPHS`
    is_bare: bool
      ## zo ni'o .e lo zifre galfi po'o cu zvati le jufra
      ##   .i pa zifre galfi cu ka'e vasru pa srera

  StopNamed* = tuple[rule: string, stop: Stop]
    ## le stuzi poi le gerna cu sisti bu'u ke'a .e le cmene be le javni poi sisti

const  # lo stodi pe lo nu fendi pa ju'agri
  REFUSALS_FAR = {
    RefusalText.Quotation, RefusalText.Construct, RefusalText.Su, RefusalText.Erasure,
    RefusalText.Faho,
  }
    ## lo krinu be lo nu pa valsi cu ka'e galfi lo valsi pe pa drata jufra
    ##   .i mupli fa zo zo poi romoi pa jufra
    ##   .i ri cu sitna zo .i poi krasi le bavla'i jufra
  MARKS_BETWEEN = Whitespace + {'.'}  ## lo lerfu poi jbini lo valsi
  OPENINGS = [Selmaho.I, Selmaho.Niho].mapIt(it.toTerminal)  ## lo genvla poi krasi ro bavla'i jufra
  RULE_FREE = "free"
  RULE_PARAGRAPHS = "paragraphs"
  RULE_TEXT = "text-1"
  LETTERS_JOINED = {'a', 'e', 'i', 'o', 'u', 'y', 'h', 'q', 'w', 'j', '\'', ','}
    ## lo lerfu poi lo nu ke'a bavla'i zoi gy. i .gy. cu rinka lo nu no jufra cu cfari
    ##   .i so'i ri cu pagbu pa cinmo valsi
    ##   .i zoi gy. j .gy. cu krasi pa valsi poi jorne re jufra mu'u zo je
  SECTIONS_MOST = 400
    ## le traji klani be lo jufra poi zo ni'o cu krasi ke'a ne'i pa ju'agri
    ##   .i ro ri cu jmina pa jgena le tricu be le mulno ju'agri
    ##   .i le genturfa'i cu to'e curmi pa tricu poi le te kancu be lo jgena be ke'a cu dukse
    ##       to `LEVELS_MOST` .e `DEPTH_MOST` pe `grammar.nim` pe `ricysoho` toi
    ##   .i ti vujnu `LEVELS_MOST` `DEPTH_MOST`
  TERMINAL_BRIVLA = "klama".readWord.toTerminal.get  ## le genvla be ro drata valsi
  WORDS_BEFORE = ["mi", "klama"]
    ## pa jufra poi `stopAfter` cu punji ke'a pu le prula'i jufra



#[ ni'o ni'o ni'o lo stuzi be lo jufra ]#

func isSentenceAt(text: string, at: int): bool =
  ## jdice lo du'u pa valsi pe `I` .a `NIhO` ka'e cfari bu'u `at` ta'i lo lerfu po'o
  ##   .i ti ka'e srera
  ##   .i ku'i no srera be ti cu galfi pa se tcidu ki'u lo nu `toGroups` cu tcidu ro genvla
  let is_cut = at == 0 or text[at - 1] in Whitespace or (text[at] == '.' and text[at - 1] != '.')
  if not is_cut: return false
  var k = at
  while k < text.len and text[k] == '.': inc k
  if k >= text.len: return false
  case text[k].toLowerAscii
  of 'i': k + 1 >= text.len or text[k + 1].toLowerAscii notin LETTERS_JOINED
  of 'n':
    k + 3 < text.len and text[k + 1].toLowerAscii == 'i' and text[k + 2] in {'\'', 'h', 'H'} and
        text[k + 3].toLowerAscii == 'o'
  else: false


func spansWritten(text: string): seq[Slice[int]] =
  ## fendi pa ju'agri pu ro valsi poi `isSentenceAt` cu facki ke'a
  ##   .i ti tcidu pa lerfu pa roi gi'e fukpi no lerfu
  var
    first = 0
    is_blank = true  # le ca pagbu cu vasru no lerfu poi na kunti
  for at in 0..<text.len:
    if not is_blank and text.isSentenceAt(at):
      result.add first..<at
      (first, is_blank) = (at, true)
    if text[at] notin Whitespace: is_blank = false
  result.add first..<text.len



#[ ni'o ni'o ni'o pa jufra poi se tcidu ]#

func isRule(node: Node, rule: string): bool = not node.is_terminal and node.rule == rule
  ## jdice lo du'u le jgena cu ckini le javni po'u `rule`


func shape(
    reading: ReadingMarked, opening: Terminal
): tuple[is_headed, is_grouped, is_bare: bool] =
  ## le tarmi be le tricu be pa jufra poi le gerna cu curmi le bartu be ke'a to `Sentence` toi
  ##   .i `opening` cu du le pamoi genvla be le jufra
  ##   .i le genturfa'i cu cipra le mintu ca lo nu jorne ro pagbu to `assemble` pe `grammar.nim` pe
  ##       `ricysoho` toi
  ##   .i pa valsi poi se to'e curmi cu zvati le tricu gi'e jorne no da
  template tree: untyped = reading.tree
    ## sinxa le tricu ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
  if tree.children.len == 0 or not tree.children[tree.children.high].isRule(RULE_TEXT): return
  template children: untyped = tree.children[tree.children.high].children
    ## sinxa ro panzi be le jgena pe `RULE_TEXT`
  template isBare(k: int): bool =
    ## jdice lo du'u le panzi `k` cu du pa valsi poi se to'e curmi
    children[k].is_terminal and not reading.units[children[k].at].is_read
  let
    has_paragraphs = children.len > 0 and children[children.high].isRule(RULE_PARAGRAPHS)
    ending = if has_paragraphs: children.high else: children.len
  result.is_headed = has_paragraphs and children[children.high].children.len == 1

  # ro krasi valsi cu mintu `opening` gi'e lidne ro zifre galfi
  var (k, count) = (0, 0)
  while k < ending and children[k].is_terminal:
    if not isBare(k):
      if reading.units[children[k].at].terminal != opening: break
      inc count
    inc k
  result.is_grouped = tree.children.len == 1 and count > 0 and has_paragraphs == result.is_headed
  while k < ending:
    if not (isBare(k) or children[k].isRule(RULE_FREE)): result.is_grouped = false
    inc k
  result.is_bare = result.is_grouped and not has_paragraphs


func stopFirst*(tree: Node): Option[StopNamed] =
  ## le pamoi srera be le tricu .a no da
  ##   .i pa srera cu ka'e zvati ro ni condi
  ##   .i ki'u bo pa srera poi zvati pa nenri selci'a cu galfi no jgena poi bartu ri
  ##   .i ku'i le jicmu jgena be so'o jufra cu cusku le pamoi srera ji'a
  if tree.is_terminal: return none(StopNamed)
  if tree.stop.isSome: result = some((rule: tree.rule, stop: tree.stop.get))
  for k in 0..<tree.children.len:
    if tree.children[k].is_terminal: continue
    let inner = tree.children[k].stopFirst
    if inner.isNone or (result.isSome and inner.get.stop.at >= result.get.stop.at): continue
    result = inner


func toSentence*(reading: ReadingMarked): Sentence =
  ## le genvla .e le tarmi be pa jufra poi se tcidu ta'i lo nu sepli
  let
    first = reading.tree.stopFirst
    at = if first.isSome: first.get.stop.at else: -1
  var
    terminals: seq[Terminal]
    words: seq[int]
    at_stop = -1
    is_local = true
  for u in 0..<reading.units.len:
    template unit: untyped = reading.units[u]
      ## sinxa le pagbu ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
    if unit.is_read:
      if u == at: at_stop = terminals.len
      terminals.add unit.terminal
      words.add unit.words[0]
    elif unit.refusal in REFUSALS_FAR or (unit.refusal == RefusalText.Stream and
        reading.occurrences[unit.words[0]].reading.refusal == Refusal.Quotation):
      is_local = false
  if at >= 0 and at_stop < 0: at_stop = terminals.len
  let
    is_shaped = terminals.len > 0 and reading.tree.stop.isNone
    (is_headed, is_grouped, is_bare) =
      if is_shaped: reading.shape(terminals[0]) else: (false, false, false)
  Sentence(
    terminals: terminals,
    words: words,
    at_stop: at_stop,
    is_local: is_local,
    is_headed: is_headed,
    is_grouped: is_grouped,
    is_bare: is_bare,
  )


func isRefused*(sentence: Sentence): bool = sentence.at_stop >= 0
  ## jdice lo du'u le gerna cu to'e curmi le jufra



#[ ni'o ni'o ni'o lo girzu be lo jufra ]#

func isCutWithin(opened: var seq[int], sentence: Sentence): bool =
  ## galfi le liste be lo kravla poi ca'o kalri sepi'o ro genvla be pa jufra
  ##   .i pa famvla cu ganlo le romoi kravla poi mapti ke'a .e ro kravla poi bavla'i ke'a
  ##       to `isTracked` pe `grammar.nim` pe `ricysoho` toi
  ##   .i dunda le du'u le genturfa'i cu fendi le nenri be le jufra
  ##   .i ki'u bo `toSentences` cu tcidu lo lerfu po'o gi'e na facki zo ni'o ne'i pa selci'avla mu'u
  ##       zoi gy. kuni'o .gy.
  template terminals: untyped = sentence.terminals
    ## sinxa ro genvla ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
  for k in 0..<terminals.len:
    if k > 0 and opened.len == 0 and terminals.isCutAt(k, some(terminals[k - 1])): result = true
    for n in 0..<OPENERS.len:
      if terminals[k] == OPENERS[n].toTerminal: opened.add n
      elif terminals[k] == CLOSERS[n].toTerminal:
        var at = opened.high
        while at >= 0 and opened[at] != n: dec at
        if at >= 0: opened.setLen(at)


func toGroups*(sentences: openArray[Sentence]): seq[Slice[int]] =
  ## ro girzu be lo jufra ta'i le porsi
  ##   .i no kravla cu ca'o kalri bu'u le korbi be re girzu
  ##   .i le bavla'i girzu cu cfari zo .i .a zo ni'o poi jorne no da
  ##   .i dunda lo kunti liste va'o lo nu le gunka cu bilga lo nu tcidu le ju'agri ta'i lo mulno
  ##   .i ki'u bo pa valsi cu ka'e galfi lo valsi pe pa drata jufra
  ##   .i ja ki'u bo zo tu'e ca'o kalri
  ##   .i ca la'e di'u le genturfa'i cu fendi ji'a le selci'a poi bavla'i ri
  ##   .i ja ki'u bo pa bavla'i jufra cu krasi no cmima be `OPENINGS`
  ##   .i ki'u bo le genturfa'i na tcidu ro lerfu poi `isSentenceAt` cu tcidu ke'a mu'u zoi gy.
  ##       NI'O .gy.
  var
    opened: seq[int]
    first = 0
    before = none(Terminal)
  for k in 0..<sentences.len:
    template sentence: untyped = sentences[k]
    if not sentence.is_local: return @[]
    if k > 0 and (sentence.terminals.len == 0 or sentence.terminals[0] notin OPENINGS): return @[]
    if sentence.terminals.len == 0: continue
    if k > 0 and opened.len == 0 and sentence.terminals.isCutAt(0, before):
      result.add first..<k
      first = k
    if opened.isCutWithin(sentence): return @[]
    before = some(sentence.terminals[sentence.terminals.high])
  if opened.len > 0 and OPENERS[opened[0]] == Selmaho.Tuhe: return @[]
  result.add first..<sentences.len


func spelled(text: string, span: Slice[int]): Sentence =
  ## pa pagbu poi ro valsi be ke'a cu se tcidu ta'i lo nu sisku ri ne'i le liste be lo cmavo po'o
  ##   .i ti zmadu le genturfa'i le ka sutra
  ##   .i ku'i ti na facki lo cmavo poi jorne pa drata cmavo mu'u zoi gy. lonu .gy.
  var
    terminals: seq[Terminal]
    word = ""
  for at in span.a..span.b + 1:
    if at <= span.b and text[at] notin MARKS_BETWEEN:
      word.add text[at].toLowerAscii
      continue
    if word.len == 0: continue
    let found = word.selmaho
    terminals.add(if found.isSome: found.get.toTerminal else: TERMINAL_BRIVLA)
    word.setLen 0
  Sentence(terminals: terminals, at_stop: -1, is_local: true)


func toSentences*(text: string): seq[Slice[int]] =
  ## le stuzi be ro jufra be pa ju'agri ta'i le porsi
  ##   .i ro lerfu be `text` cu zvati pa jufra po'o
  ##   .i ti pilno lo lerfu .e le liste be lo cmavo po'o gi'e ka'e srera
  ##   .i pa srera cu rinka lo nu le gunka cu tcidu so'o jufra re roi po'o
  ##   .i ki'u bo `toGroups` cu za'u re'u cipra ro korbi sepi'o ro jufra poi se tcidu
  let
    spans = text.spansWritten
    groups = spans.mapIt(text.spelled(it)).toGroups
  if groups.len == 0: return spans
  groups.mapIt(spans[it.a].a .. spans[it.b].b)


func isSection*(sentence: Sentence): bool = sentence.terminals[0] == Selmaho.Niho.toTerminal
  ## jdice lo du'u zo ni'o cu krasi pa girzu poi na pamoi


func isJoinable*(groups: openArray[Sentence]): bool =
  ## jdice lo du'u le tricu be ro girzu cu pagbu le tricu be le mulno ju'agri
  ##   .i ro girzu poi bavla'i le pamoi srera cu ponse pa cipra po'o
  ##   .i ki'u bo le genturfa'i cu dunda le tricu be ro pagbu ca lo nu pa srera cu zvati
  ##   .i le pa cipra cu srana zo ni'o poi na krasi le ju'agri gi'e krasi no jufra
  ##   .i mupli fa le fanmo be zoi gy. mi klama ni'o to broda ke brode .i xi broda .gy.
  ##   .i ne'i le mulno ju'agri ri nitcu pa jufra poi bartu ro selci'a
  ##   .i se ki'u bo pa selci'a poi kalri cu ka'e fanmo bu'u pa drata valsi
  var
    sections = 0
    is_refused = false
  for k in 0..<groups.len:
    let is_section = k > 0 and groups[k].isSection
    if is_section: inc sections
    if sections > SECTIONS_MOST: return false
    if is_section and groups[k].is_bare: return false
    is_refused = is_refused or groups[k].isRefused
    if is_refused: continue
    if (k == 0 or is_section) and not groups[k].is_headed: return false
    if k > 0 and not groups[k].is_grouped: return false
  true


func nodesJoined*(groups: openArray[Sentence]): int =
  ## le klani poi le jgena be le mulno tricu cu zmadu fi ke'a le sumji be lo jgena be ro girzu
  ##   .i va'o lo nu pa srera cu zvati kei pa srejge cu vasru le tricu be ro girzu
  ##   .i va'o lo drata pa `text` .e pa `text-1` .e re jgena be ro ju'agri cu vasru ri
  ##   .i ku'i ro girzu cu ponse le mintu jgena be vo'a
  ##   .i va'o lo nu pa girzu po'o cu zvati kei le tricu be ri cu du le mulno tricu
  if groups.len == 1: return 0
  for k in 0..<groups.len:
    if groups[k].isRefused: return 1
    if k > 0: result -= (if groups[k].is_headed and not groups[k].isSection: 4 else: 2)



#[ ni'o ni'o ni'o lo stuzi poi le gerna cu sisti bu'u ke'a ]#

func stopAfter*(before, sentence: Sentence, is_first: bool): Option[StopNamed] =
  ## le stuzi be le srera be `sentence` ba lo nu tcidu le prula'i girzu po'u `before`
  ##   .i pa jufra poi sepli cu krasi pa selci'a
  ##   .i le gerna cu curmi so'o drata genvla bu'u le krasi be pa selci'a
  ##   .i se ki'u bo le genvla poi le gerna cu denpa ke'a cu ka'e frica
  ##   .i ti tcidu le genvla poi lidne le stuzi be le srera .e le genvla be le srera po'o
  ##   .i `is_first` jetnu va'o lo nu `before` cu krasi le ju'agri
  ##   .i ro drata cu se lidne `WORDS_BEFORE` ki'u lo nu `before` cu ka'e vasru no bridi
  ##   .i ro stuna'u be le stuzi cu cfari bu'u le krasi be `sentence`
  ##   .i `opened` cu na cmalu li 0
  ##   .i ki'u bo le pamoi genvla be `sentence` cu cfari pa javni be vo'a
  ##   .i no da va'o lo nu le gerna cu sisti bu'u pa drata stuzi
  var terminals: seq[Terminal]
  if not is_first:
    for word in WORDS_BEFORE: terminals.add word.readWord.toTerminal.get
  terminals.add before.terminals
  let shift = terminals.len
  for k in 0..min(sentence.at_stop, sentence.terminals.high): terminals.add sentence.terminals[k]
  result = terminals.readGrammarMarked.stopFirst
  if result.isNone or result.get.stop.at - shift != sentence.at_stop: return none(StopNamed)
  template stop: untyped = result.get.stop
  (stop.at, stop.opened) = (stop.at - shift, stop.opened - shift)
