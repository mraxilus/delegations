## pixra lo tricu be pa linji be lo selci'a be fi `NIF` ta'i lo selci'a be fi `HTML`
##   .i le papri pe lo tricu cu cpacu `NIF` po'o fi le samtci poi ro papri cu selbe'i ke'a to
##       `#1764` toi
##   .i se ki'u bo le vi datnyvei cu tcidu no lojbo selci'a gi'e pencu no dacti pe le papri
##   .i se ki'u bo lo cipra pe `tests/suites/` cu cipra ro fancu vi secau lo papri
##
##   |---------------|-----------------------------------------------------------------------------|
##   | lo cmene      | lo smuni                                                                    |
##   |---------------|-----------------------------------------------------------------------------|
##   | `Part`        | pa jufra poi le genturfa'i cu dunda pa linji be fi `NIF` ke'a               |
##   | `toParts`     | ro jufra be pa ju'agri                                                      |
##   | `settle`      | le fanmo be ro linji be fi `NIF` be'o poi stodi                             |
##   | `renew`       | lo nu basti lo jufra poi pa cenba cu galfi ke'a po'o                        |
##   | `Renewal`     | le jalge be `renew`                                                         |
##   | `origins`     | le pu stuzi be ro jufra poi stali                                           |
##   | `bounds`      | le stuzi be ro jufra be pa ju'agri                                          |
##   | `toHtmlLine`  | ro valsi pe pa jufra                                                        |
##   | `toHtmlWords` | so'o valsi pe pa jufra                                                      |
##   | `toHtmlLayer` | ro linji poi cnita ro valsi pe pa jufra ta'i pa pixra                       |
##   | `toLineDrawn` | ro da poi jdice le pixra be pa jufra                                        |
##   | `splice`      | le pagbu be pa pixra be'o poi pa cnino pagbu cu basti ke'a                  |
##   | `labels`      | le stuzi be ro cmene be lo linji                                            |
##   | `heights`     | le ni ro linji cu sraji                                                     |
##   | `toHtmlBoxes` | lo tanxe poi nenri lo tanxe                                                 |
##   | `toHtmlFaults`| lo srera .e lo notci pe pa jufra                                            |
##   | `paragraphs`  | le stuzi be ro ju'agri                                                      |
##   | `shared`      | lo ni re selci'a cu dunli bu'u le krasi                                     |
##   | `sharedEnd`   | lo ni re selci'a cu dunli bu'u le fanmo                                     |
##   | `kept`        | lo ni re liste cu dunli bu'u le krasi .e le fanmo                           |
##   | `countBehind` | lo ni lo romoi jufra cu stali ca lo nu tcidu pa se galfi                    |
##   | `isEditedBy`  | xu pa selci'a cu jalge be lo nu lo cmalu cu se jmina pa drata               |
##   | `isEditedIn`  | xu la'e di'u cu galfi pa clani jufra                                        |
##   | `isEdited`    | xu pa selci'a cu jalge be lo nu galfi pa drata                              |
##   |---------------|-----------------------------------------------------------------------------|
##
## ni'o ro linji .e ro tanxe cu krasi `toLayers`
##   .i se ki'u bo le re tarmi cu pixra le mintu tricu
##
## ni'o ro linji pe pa jufra cu du pa pixra be fi `SVG` to `toHtmlLayer` toi
##   .i le papri cu merli ro valsi gi'e ba bo pixra ro linji
##   .i se ki'u bo pa valsi cu ponse no dacti poi pixra pa linji
##   .i ki'u bo le samtci pe lo papri cu stuzi gi'e skari ro dacti ca ro lerfu to `#2074` toi
##   .i jdima fa lo nu le papri cu pixra ro linji za'u re'u ca lo nu ro valsi cu muvdu
##
## ni'o pa jufra poi le gerna cu sisti bu'u le fanmo be ke'a cu na mulno
##   .i ku'i ri na srera
##   .i ki'u bo lo bavla'i valsi cu ka'e mulgau le jufra
##   .i `GroupNotice` pe `crier` cu fendi la'e di'u
##   .i le javni cu krasi `levelError` .e `levelUnread` pe `src/browser/draw.nim` pe `rictaigau`
##
## ni'o ro srera cu ponse pa notci pe `crier` to `faults.nim` toi
##   .i le vi datnyvei cu zbasu le tanxe be pa notci po'o
##   .i lo nu le bangu cu cenba cu rinka lo nu zbasu ro notci za'u re'u

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strutils, tables]
from std/unicode import runeLen  # `strip` pe `unicode` na vimcu ro kunti bu'u pa kunti selci'a

import crier

import ../ricysoho/[
  dictionary, faults, grammar, keys, layers, merge, nif, nif_read, prose, selmaho, style, tanru,
  terms,
]
import ./[captions, markup]


type  # lo klesi pe lo pixra
  WordShown* = object  ## pa valsi pe pa jufra
    start*: int  ## le stuzi be le pamoi lerfu ta'i `UTF-8`
    finish*: int  ## le stuzi poi se lidne le romoi lerfu ta'i `UTF-8`
    letters*: string
    group*: Group
    gloss*: string  ## le cmene be le selma'o

  Part* = object  ## pa jufra poi le genturfa'i cu dunda pa linji be fi `NIF` ke'a
    nif*: string  ## le linji be fi `NIF`
    words*: seq[WordShown]
    layers*: Layers
    faults*: seq[Fault]

  WordRead = tuple[is_word: bool, group: Group, gloss: string]
    ## le klesi be pa valsi be'o poi le lerfu po'o cu jdice ke'a

  WordsRead* = Table[KeyText, WordRead]  ## le klesi be ro valsi poi pu se tcidu

  WordDrawn* = object
    ## ro da poi jdice le pixra be pa valsi be'o .e le pixra be le kunti poi lidne le bavla'i valsi
    ##   .i re valsi poi mintu ta'i le vi dacti cu ponse le mintu selci'a be fi `HTML`
    ##   .i se ki'u bo le papri cu karbi le vi dacti gi'e na karbi `HTML` noi clani
    ##   .i le cmene be le selma'o na zvati
    ##   .i ki'u bo `spelled` .e le genvla cu jdice ri
    spelled: string
    after: string  ## le selci'a poi lidne le bavla'i valsi
    mark: int  ## le skari be le valsi .e le jalge be `toSigns` ta'i pa namcu
    count_rows: int  ## le jalge be `countRows`

  LineDrawn* = object  ## ro da poi jdice le pixra be pa jufra
    lead: string  ## le selci'a poi lidne le pamoi valsi
    words*: seq[WordDrawn]
    faults*: string  ## le tanxe be ro notci ta'i `HTML`

  Splice* = object  ## le pagbu be le pixra be pa jufra be'o poi pa cnino pagbu cu basti ke'a
    words*: Slice[int]  ## le stuna'u be ro valsi pe le cnino pagbu
    at*: int  ## le stuna'u be le pamoi dacti poi se basti
    count*: int  ## lo ni lo dacti cu se basti

  Column* = tuple[left, right, top: float]
    ## le stuzi be pa valsi ne'i le dacti be le jufra
    ##   .i `top` cu sinxa le gapru be ro linji poi cnita le valsi

  Renewal* = object
    ## le jalge be lo nu `renew` cu basti lo jufra
    ##   .i lo cnino jufra cu zvati le jbini be le re girzu be lo jufra poi stali
    stay*: int  ## lo ni lo jufra cu stali bu'u le krasi
    fresh*: int  ## lo ni lo jufra cu cnino
    judged*: seq[int]  ## le stuna'u be ro jufra poi stali gi'e vasru lo drata srera


const  # lo stodi pe lo pixra
  LETTERS_WIDE = 40
    ## lo ni pa valsi cu se sitna gi'e clani
    ##   .i pa linji cu na ka'e vasru le valsi
    ##   .i 40 lerfu cu ganra `337px`
    ##   .i le tricu cu ganra `358px` ne'i lo canko poi ganra `390px`
    ##   .i se ki'u bo le papri cu fendi ri
  TERMINALS_JOINED = [Selmaho.Zei.toTerminal, Selmaho.Bu.toTerminal]
    ## lo genvla poi ro ke'a cu vasru pa valsi poi so'i valsi cu zbasu ke'a to `REWRITES` pe
    ##     `grammar.nim` toi
    ##   .i zo zei .e zo bu no roi du le pamoi valsi pe pa genvla
  HEIGHT_LABELED = 14
    ## le ni pa linji poi se cmene cu sraji ta'i `px`
    ##   .i pa cmene cu sraji `13px` to `.bars text` toi
    ##   .i `1px` cu sepli re cmene
  HEIGHT_BARE* = HEIGHT_LABELED div 2
    ## le ni pa linji poi na se cmene cu sraji ta'i `px`
    ##   .i pa linji cu ganra `3px`
    ##   .i se ki'u bo re linji cu sepli `4px`
  GAP_LABEL* = 6.0
    ## le ni su'o pagbu be pa linji cu cliva le cmene be vo'a
    ##   .i ro fanmo be pa linji cu cukla fi `CAP_BAR`
    ##   .i se ki'u bo pa pagbu poi ganra re le cukla fanmo cu se viska ba ji'a le cmene
  INSET_BAR = 1.0
    ## le kunti poi jbini le fanmo be pa linji .e le fanmo be le valsi
    ##   .i re linji poi lamji cu sepli `2px`
  CAP_BAR = 1.5
    ## le ni le cukla fanmo be pa linji cu clani
    ##   .i le namcu cu xadba le ni pa linji cu ganra to `.bars path` toi
  MARKS_PARTED = ["dash", "dot"]
    ## lo klesi pe `CSS` pe lo linji poi vasru lo kunti
    ##   .i le farna pe le prenu na penmi lo kunti
    ##   .i se ki'u bo le linji cu se pixra re roi
    ##   .i le remoi pixra cu mulno gi'e na se viska
  OVERHANG_BAR* = 6.5
    ## le ni pa linji poi ranji fi le bavla'i linji be le selci'a cu cliva le romoi valsi
    ##   .i le namcu cu ni le kunti poi jbini re valsi cu ganra to `--gl-ch` toi
  LUT_MESSAGE_BY_LEVEL: array[GroupNotice, Message] = [
    GroupNotice.Manual: Message.Refused, GroupNotice.Auto: Message.Refused,
    GroupNotice.Note: Message.Note, GroupNotice.Incomplete: Message.Unfinished,
  ]
    ## le cmene be ro se jdice
    ##   .i no srera pe la lojban. cu du `Auto` to `faults.nim` toi



#[ ni'o ni'o ni'o lo nu tcidu ]#

func startLast(terminals: openArray[TerminalNif]): int =
  ## le stuzi be le romoi valsi
  ##   .i li -1 va'o lo nu no valsi cu zvati
  result = -1
  for k in 0 ..< terminals.len:
    for w in 0 ..< terminals[k].words.len: result = max(result, terminals[k].words[w].start)


func toStage(terminal: string): (RefusalText, Option[Refusal]) =
  ## le velru'e .e le krinu poi lo pagbu poi se tcita `rivbi` cu cmene ke'a
  let names = terminal.split(' ')
  result = (RefusalText.Stream, none(Refusal))
  for stage in RefusalText:
    if names.len > 1 and stage.spelling == names[1]: result[0] = stage
  for refusal in Refusal:
    if names.len > 2 and refusal.spelling == names[2]: result[1] = some(refusal)


func wordsNamed(unit: Unit, words: openArray[WordShown]): seq[int] =
  ## ro valsi poi pa genvla cu vasru ke'a gi'e se sinxa pa srera
  ##   .i zo ba'e na se sinxa ki'u lo nu zo ba'e no roi rinka pa srera
  ##   .i ro valsi pe pa genvla poi zo zei .a zo bu zbasu ke'a cu se sinxa
  ##   .i lo drata cu se sinxa ta'i pa valsi po'o mu'u zo zoi noi sitna ro bavla'i
  for w in unit.words:
    if words[w].letters.selmaho != some(Selmaho.Bahe): result.add w
  if unit.terminal notin TERMINALS_JOINED and result.len > 1: result.setLen(1)


func addStops(
  faults: var seq[Fault], node: Node, units: openArray[Unit], words: openArray[WordShown],
  start_last: int
) =
  ## jmina ro srejge pe `node` ta'i le porsi
  ##   .i pa srejge cu sinxa le genvla poi zvati le stuzi poi le gerna cu sisti bu'u ke'a
  ##   .i va'o lo nu no genvla pe le jufra cu zvati le stuzi kei le srejge cu sinxa le romoi valsi
  ##       poi lidne le stuzi
  if node.is_terminal: return
  if node.stop.isSome:
    template stop: untyped = node.stop.get
    var fault = Fault(level: GroupNotice.Incomplete, reason: RefusalText.Grammar, rule: node.rule,
        wanted: stop.wanted, is_end: true)
    if stop.at <= start_last: fault.level = GroupNotice.Manual
    if stop.wanted.len == 0 and stop.expected.len == 0: fault.reason = RefusalText.Depth
    for terminal in stop.expected:
      if terminal notin TERMINALS_JOINED: fault.classes.add $terminal
    for u in 0 ..< units.len:
      template unit: untyped = units[u]
        ## sinxa le pagbu ki'u lo nu `for unit in units` cu fukpi ri ne'i `JavaScript`
      if not unit.is_read or unit.words.len == 0: continue
      let start = words[unit.words[0]].start
      if start == stop.at: (fault.words, fault.is_end) = (unit.wordsNamed(words), false)
      elif start < stop.at and fault.is_end:
        fault.words = if unit.terminal in TERMINALS_JOINED: unit.wordsNamed(words)
          else: @[unit.words[^1]]
    faults.add move(fault)
  for k in 0 ..< node.children.len: faults.addStops(node.children[k], units, words, start_last)


func placeFor(part: Part, start: int): int =
  ## le stuna'u poi pa valsi poi cfari bu'u `start` cu cpacu ke'a ne'i `words`
  ##   .i `NIF` cu punji pa valsi poi se to'e curmi ba le genvla poi sruri ke'a mu'u lo se sitna be
  ##       zo zoi
  ##   .i ro drata valsi cu se jmina bu'u le fanmo
  result = part.words.len
  while result > 0 and part.words[result-1].start > start: dec result


func readAgain(words_read: var WordsRead, letters: string): WordRead =
  ## klesi pa valsi
  ##   .i le genturfa'i cu tcidu ro valsi pa roi
  let key = KeyText(letters)
  if key notin words_read:
    let reading = letters.readWord
    if words_read.len >= WORDS_KEPT_MOST: words_read.clear
    words_read[key] = (reading.is_word, reading.toGroup, reading.toGloss)
  words_read[key]


func toPart(
    words_read: var WordsRead, nif: string, tree: Node, terminals: openArray[TerminalNif],
    start_last: int
): Part =
  ## pa jufra poi `tree` .e `terminals` cu krasi ke'a
  ##   .i `start_last` cu stuzi le romoi valsi be le ju'agri
  result.nif = nif
  var units: seq[Unit]
  for k in 0 ..< terminals.len:
    template terminal: untyped = terminals[k]
      ## sinxa le genvla ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
    let
      is_read = not terminal.terminal.startsWith(TAG_UNREAD)
      first = if is_read or terminal.words.len == 0: result.words.len
        else: result.placeFor(terminal.words[0].start)
    var
      level = GroupNotice.Note
      stage: RefusalText
      refusal: Option[Refusal]
    if is_read: units.add Unit(is_read: true, terminal: terminal.terminal.toTerminal)
    else:
      (stage, refusal) = terminal.terminal.toStage
      units.add Unit(is_read: false, refusal: stage)
      if terminal.words.len > 0:
        level = toGroupNotice(stage, refusal, terminal.words[^1].letters,
            terminal.words.len == 1, terminal.words[^1].start == start_last)
    # lo valsi poi na zvati le fanmo cu muvdu ro valsi poi se lidne ri
    if first < result.words.len:
      for unit in units.mitems:
        for w in unit.words.mitems:
          if w >= first: w += terminal.words.len
      for fault in result.faults.mitems:
        for w in fault.words.mitems:
          if w >= first: w += terminal.words.len
    for w in 0 ..< terminal.words.len:
      let
        read = words_read.readAgain(terminal.words[w].letters)
        named = if is_read and not read.is_word: terminal.terminal.toSelmaho
          else: none(Selmaho)
      var (group, gloss) = (read.group, read.gloss)
      # lo sinxa be pa valsi cu cmima le selma'o be le genvla
      #   .i lo selci'a poi se sitna cu na nitcu lo ka lojbo
      if named.isSome and named.get notin {Selmaho.Zo, Selmaho.Zoi, Selmaho.Lohu}:
        (group, gloss) = (named.get.toGroup, $named.get)
      elif group == Group.Refused and is_read: group = Group.Free
      if not is_read and level != GroupNotice.Incomplete:
        group = if level == GroupNotice.Manual: Group.Refused else: Group.Free
      units[units.high].words.add first + w
      var word = WordShown(start: terminal.words[w].start, finish: terminal.words[w].finish,
          letters: terminal.words[w].letters, group: group, gloss: gloss)
      if first + w == result.words.len: result.words.add move(word)
      else: result.words.insert(word, first + w)
    if not is_read:
      let named = if terminal.words.len > 0: @[first] else: @[]
      result.faults.add Fault(level: level, words: named, reason: stage, refusal: refusal)
  var layers = tree.toLayers(units)
  swap(result.layers.bars, layers.bars)  # le nu cusku pa `Layers` cu fukpi ri ne'i `JavaScript`
  result.layers.rows = layers.rows
  result.faults.addStops(tree, units, result.words, start_last)


func isRead*(part: Part): bool = not part.nif.startsWith("(" & TAG_UNREAD)
  ## xu le gerna cu zbasu pa tricu be `part`
  ##   .i lo se vimcu valsi .e lo valsi poi na lojbo cu ponse no tricu


func isFixed(part: Part): bool =
  ## xu lo bavla'i valsi cu na ka'e galfi le se jdice be ro stuzi pe `part`
  part.faults.allIt(it.level == GroupNotice.Note)


func settle*[T: string | cstring](ends: var seq[int], at: int, lines: openArray[T]): int =
  ## galfi `ends` noi fanmo ro stodi linji be fi `NIF` ja'i pa cenba to `ChangeNif` toi
  ##   .i dunda le klani be lo linji poi le cenba cu na katna ke'a
  ##   .i pa stuzi cu kancu lo pagbu pe `T`
  while ends.len > 0 and ends[^1] > at: ends.setLen(ends.len - 1)
  result = ends.len
  for line in lines: ends.add (if ends.len > 0: ends[^1] else: HEADER.len) + line.len + 1


func startLast(parts: openArray[Part]): int =
  ## le stuzi be le romoi valsi be ro `parts`
  ##   .i li -1 va'o lo nu no valsi cu zvati
  result = -1
  for k in 0 ..< parts.len:
    if parts[k].words.len > 0: result = max(result, parts[k].words[^1].start)


func moveBy(part: var Part, bytes: int) =
  ## jmina `bytes` ro stuzi be pa jufra
  ##   .i le tricu .e ro srera cu stali
  part.nif = part.nif.shifted(bytes)
  for w in 0 ..< part.words.len:
    part.words[w].start += bytes
    part.words[w].finish += bytes


func renew*(
    parts: var seq[Part], words_read: var WordsRead, ahead: int, lines: openArray[string],
    behind = 0, shift = 0
): Renewal =
  ## basti ro jufra poi lidne no lo pamoi be `ahead` gi'e se lidne no lo romoi be `behind` ku'o lo
  ##     jufra poi `lines` cu krasi ke'a
  ##   .i ro stuzi be ro jufra poi se lidne le se basti cu se jmina `shift`
  ##   .i pa jufra cu stali va'o lo nu `NIF` pe ri na cenba .a lo nu ro stuzi po'o cu cenba
  ##   .i ro linji be fi `NIF` cu vasru pa jufra
  ##   .i ro jufra poi stali cu na se tcidu za'u re'u
  ##   .i se ki'u bo le jdima be pa valsi cu na ckini le ni le ju'agri cu clani
  ##
  ## ni'o lo du'u xu kau pa jufra cu srera cu ka'e jalge lo bavla'i valsi to `isFixed` toi
  ##   .i se ki'u bo ro jufra poi stali gi'e na stodi cu se jdice za'u re'u
  var
    first = ahead  # le stuna'u be le pamoi jufra poi se basti
    last = parts.len - behind  # le stuna'u be le pamoi jufra poi se lidne ro se basti
    count = lines.len  # lo ni lo linji cu lidne ro linji poi krasi pa jufra poi stali
  while first < last and first - ahead < lines.len and parts[first].nif == lines[first - ahead]:
    inc first
  while last > first and count > first - ahead and
      parts[last - 1].nif.shifted(shift) == lines[count - 1]:
    dec last
    dec count
  if shift != 0:
    for k in last ..< parts.len: parts[k].moveBy(shift)

  # ro cnino linji cu se tcidu
  var
    trees: seq[Node]
    terminals: seq[seq[TerminalNif]]
    start_last = max(parts.toOpenArray(0, first - 1).startLast,
        parts.toOpenArray(last, parts.high).startLast)
  for k in first - ahead ..< count:
    let module = (VERSION & "\n" & lines[k]).readModule
    var read: seq[TerminalNif]
    trees.add module.toTree(module.roots[^1], read)
    start_last = max(start_last, read.startLast)
    terminals.add move(read)
  var
    kept: seq[Part]  # ro jufra poi se lidne ro se basti
    judged: seq[int]
  for k in last ..< parts.len: kept.add move(parts[k])
  parts.setLen(first)
  for k in 0 ..< trees.len:
    parts.add words_read.toPart(lines[first - ahead + k], trees[k], terminals[k], start_last)
  for k in 0 ..< kept.len: parts.add move(kept[k])

  # ro stali poi na stodi cu se jdice za'u re'u
  for k in 0 ..< parts.len:
    if k in first ..< first + trees.len or parts[k].isFixed: continue
    let module = (VERSION & "\n" & parts[k].nif).readModule
    var read: seq[TerminalNif]
    let
      tree = module.toTree(module.roots[^1], read)
      part = words_read.toPart(parts[k].nif, tree, read, start_last)
    if part.faults == parts[k].faults: continue
    parts[k] = part
    judged.add k
  Renewal(stay: first, fresh: trees.len, judged: judged)


func origins*(renewal: Renewal, count_before, count: int): seq[int] =
  ## le pu stuna'u be ro jufra poi stali
  ##   .i li -1 cu sinxa pa cnino jufra
  ##   .i `count_before` cu kancu le jufra pu lo nu basti
  ##   .i `count` cu kancu le jufra ba lo nu basti
  for k in 0 ..< count:
    result.add(
      if k < renewal.stay: k
      elif k < renewal.stay + renewal.fresh: -1
      else: k - count + count_before)


func toParts*(nif: string): seq[Part] =
  ## ro jufra be pa ju'agri ta'i lo porsi
  ##   .i `nif` cu selci'a be fi `NIF` be'o gi'e cfari lo minde
  var lines: seq[string]
  for line in nif.splitLines:
    if line.len > 0 and not line.startsWith("(."): lines.add line
  var words_read: WordsRead
  discard result.renew(words_read, 0, lines)


func bounds*(parts: openArray[Part], text: string): seq[Slice[int]] =
  ## le stuzi be ro jufra ne'i `text` noi selci'a be le ju'agri
  ##   .i pa jufra cu cfari bu'u le pamoi lerfu poi na kunti gi'e lidne le pamoi valsi
  ##   .i se ki'u bo me'o denpa bu cu cmima le jufra poi se lidne ke'a
  ##   .i pa jufra poi vasru no valsi cu kunti
  ##   .i pa jufra poi pa pu jufra cu sruri ke'a cu vasru ro valsi be vo'a po'o mu'u lo se sitna be
  ##       zo zoi be'o poi se to'e curmi
  var (prior, finish) = (-1, 0)
  for k in 0 ..< parts.len:
    template words: untyped = parts[k].words
    if words.len == 0:
      result.add 0 .. -1
      continue
    if prior >= 0 and words[0].start < finish:
      result.add words[0].start ..< words[^1].finish
      continue
    var first = words[0].start
    while first > finish and text[first-1] notin Whitespace: dec first
    if prior >= 0: result[prior].b = first - 1
    else: first = 0
    result.add first ..< text.len
    (prior, finish) = (k, words[^1].finish)



#[ ni'o ni'o ni'o lo selci'a be fi `HTML` ]#

func toSigns(part: Part, w: int): tuple[is_stop, is_tail: bool] =
  ## lo sinxa poi pa valsi cu ponse ke'a
  ##   .i `is_stop` jetnu va'o lo nu le gerna cu sisti bu'u le valsi
  ##   .i `is_tail` jetnu va'o lo nu le valsi na srera kei .e lo nu no genvla cu vasru le valsi
  for k in 0 ..< part.faults.len:
    template fault: untyped = part.faults[k]
      ## sinxa le srera ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
    if w notin fault.words: continue
    if fault.level == GroupNotice.Manual and
        fault.reason in {RefusalText.Grammar, RefusalText.Depth}:
      result.is_stop = true
    if fault.level == GroupNotice.Note: result.is_tail = true


func toHtmlWord(part: Part, w: int, spelled: string): string =
  ## pa valsi poi ponse le skari be le girzu be vo'a gi'e se ciska ta'i `spelled`
  ##   .i `stop` .e `tail` cu jarco le jalge be `toSigns`
  let (is_stop, is_tail) = part.toSigns(w)
  "<span class=\"w " & CLASS_GROUP[part.words[w].group] & (if is_stop: " stop" else: "") &
      (if is_tail: " tail" else: "") & "\">" & spelled.escaped & "</span>"


func countRows(part: Part, words: Slice[int]): seq[int] =
  ## lo klani be lo ni gapru be'o poi ro valsi pe `words` cu nitcu ke'a ki'u ro linji poi cnita ri
  ##   .i ro linji cu se cadzu pa roi
  result = newSeq[int](words.len)
  for k in 0 ..< part.layers.bars.len:
    template bar: untyped = part.layers.bars[k]
    for w in max(bar.first, words.a) .. min(bar.last, words.b):
      result[w-words.a] = max(result[w-words.a], bar.height + 1)


func toStyle(bar: Bar): string = "--k:" & HUE_CATEGORY[bar.category]
  ## le skari be pa linji ta'i `CSS`


func toTitle(bar: Bar, language: Language): string =
  ## le cmene be le klesi be pa linji .e le pamoi javni
  NAMES_CATEGORY[bar.category][language].escaped & " · " & bar.rule.escaped


func toPadding(rows: int, is_wide: bool): string =
  ## lo ni pa valsi cu nitcu lo kunti vi'a le linji
  ##   .i `--h` cu du le jalge be `heights`
  ##   .i le cmene be le selma'o pe pa clani valsi cu zvati le nenri be le selci'a
  let height = "var(--h" & $rows & "," & $(rows * HEIGHT_BARE) & "px)"
  if rows == 0: (if is_wide: "0px" else: "var(--gl)")
  elif is_wide: height
  else: "calc(var(--gl) + " & height & ")"


func toHtmlColumn(shown, gloss: string, count_rows: int, is_wide: bool): string =
  ## pa rajypau poi vasru pa valsi .e le cmene be le selma'o gi'e ralte lo kunti tu'a lo linji
  "<span class=\"col word\" style=\"--n:" & $gloss.runeLen & ";--pb:" &
      count_rows.toPadding(is_wide) & "\"><span class=\"tx\">" & shown &
      "</span><span class=\"ann\"><span class=\"gl c\" data-gl=\"" & gloss.escaped &
      "\"></span></span></span>"


func toHtmlGap(shown: string): string =
  ## pa rajypau poi vasru le selci'a poi se lidne pa valsi
  ##   .i le rajypau cu ganra su'o pa kunti
  "<span class=\"col\" style=\"--n:1\"><span class=\"tx\">" & shown.escaped & "</span></span>"


func textsAt(part: Part, text: string, bounds: Slice[int], w: int): tuple[word, after: string] =
  ## pa valsi .e le selci'a poi lidne le bavla'i valsi
  ##   .i le kunti poi fanmo le jufra cu se vimcu
  let
    is_last = w == part.words.high
    next = if is_last: bounds.b + 1 else: part.words[w+1].start
    after = text[min(part.words[w].finish, next) ..< next]
  (text[part.words[w].start ..< min(part.words[w].finish, text.len)],
    if is_last: after.strip(leading = false) else: after)


func lead(part: Part, text: string, bounds: Slice[int]): string =
  ## le selci'a poi lidne le pamoi valsi
  text[bounds.a ..< max(bounds.a, part.words[0].start)]


func toHtmlPlain(shown: string): string =
  ## pa selci'a poi no valsi cu cmima ke'a
  "<span class=\"tk\"><span class=\"col\"><span class=\"tx\">" & shown.escaped &
      "</span></span></span>"


func toHtmlWords*(part: Part, text: string, bounds, words: Slice[int]): string =
  ## ro valsi pe `words` .e lo kunti poi lo linji cu ba zvati ke'a
  ##   .i ro nu cfari pa linji ne'i `text` cu cfari pa linji ne'i le papri
  ##
  ## ni'o pa valsi poi se lidne pa kunti po'o cu ponse pa rajypau po'o to `joined` toi
  ##   .i ki'u bo pa rajypau pe pa kunti cu jmina so'i dacti poi le samtci cu skari ke'a
  ##   .i lo drata selci'a poi se lidne pa valsi cu ponse le sevzi rajypau
  let rows = part.countRows(words)
  for w in words:
    let
      (spelled, after) = part.textsAt(text, bounds, w)
      is_wide = spelled.runeLen > LETTERS_WIDE
      lines = after.splitLines
      is_joined = after == " " and not is_wide
      class = if is_wide: " wide" elif is_joined: " joined" else: ""
    result.add "<span class=\"tk" & class & "\">" & toHtmlColumn(
      part.toHtmlWord(w, spelled), part.words[w].gloss, rows[w-words.a], is_wide)
    if is_joined: result.add after
    else: result.add lines[0].toHtmlGap
    result.add "</span>"
    for k in 1 ..< lines.len:
      result.add "<br>"
      if lines[k].len > 0: result.add lines[k].toHtmlPlain


func toHtmlLine*(part: Part, text: string, bounds: Slice[int]): string =
  ## ro valsi pe pa jufra .e lo kunti poi lo linji cu ba zvati ke'a
  ##   .i `text` cu selci'a be le ju'agri gi'e vasru le jufra bu'u `bounds`
  ##   .i ro lerfu pe `bounds` cu se pixra
  ##   .i ku'i le kunti poi fanmo cu na se pixra
  if part.words.len == 0: return
  let lead = part.lead(text, bounds)
  if lead.len > 0: result = lead.toHtmlPlain
  result.add part.toHtmlWords(text, bounds, 0 .. part.words.high)


func isLevel(a, b: Column): bool = abs(a.top - b.top) < 0.5 * float(HEIGHT_BARE)
  ## xu lo linji poi cnita re valsi cu zvati pa ni gapru
  ##   .i na go'i va'o lo nu re linji be le selci'a cu vasru le re valsi kei .a lo nu pa valsi cu
  ##       clani zmadu le tricu
  ##   .i re da poi na zvati pa ni gapru cu frica su'o le ni pa linji cu sraji


iterator pieces(bar: Bar, columns: openArray[Column]): Slice[int] =
  ## ro pagbu be pa linji be'o poi zvati pa ni gapru
  var first = bar.first
  for w in bar.first .. bar.last:
    if w < bar.last and columns[w].isLevel(columns[w+1]): continue
    yield first .. w
    first = w + 1


func labels*(part: Part, columns: openArray[Column], widths: array[Category, float]): seq[int] =
  ## le valsi poi cnita ke'a le cmene be ro linji cu se ciska
  ##   .i li -1 va'o lo nu no pagbu be le linji cu ganra le cmene
  ##   .i pa linji cu ka'e zvati so'o linji be le selci'a
  ##   .i va'o la'e di'u le cmene cu klama le pamoi pagbu poi banzu
  for k in 0 ..< part.layers.bars.len:
    template bar: untyped = part.layers.bars[k]
    result.add -1
    for piece in bar.pieces(columns):
      let width = columns[piece.b].right - columns[piece.a].left
      if width < widths[bar.category] + GAP_LABEL: continue
      result[k] = piece.a
      break


func heights*(part: Part, words_labeled: openArray[int]): seq[int] =
  ## le ni ro linji poi cnita ja mintu pa ni gapru cu sraji ta'i pa sumji
  ##   .i pa linji poi se cmene cu sraji zmadu
  ##   .i `words_labeled` cu krasi `labels`
  result = @[0]
  for k in 0 ..< words_labeled.len:
    template row: untyped = part.layers.bars[k].height + 1
    while result.len <= row: result.add HEIGHT_BARE
    if words_labeled[k] >= 0: result[row] = HEIGHT_LABELED
  for row in 1 ..< result.len: result[row] += result[row-1]


func toPixels(x: float): string = $(round(10 * x) / 10)
  ## pa stuzi ta'i lo pi pagbu be pa `px`
  ##   .i no prenu cu ka'e viska lo frica poi mleca


func toHtmlLayer*(
    part: Part, columns: openArray[Column], words_labeled: openArray[int],
    widths: array[Category, float], language: Language
): string =
  ## ro linji poi cnita ro valsi pe pa jufra ku'o .e ro cmene be ri ta'i `SVG`
  ##   .i `words_labeled` cu krasi `labels`
  ##   .i ro linji poi mintu le klesi .e le javni cu du pa dacti
  ##   .i se ki'u bo ro ri cu ponse pa cmene poi le samtci cu jarco ke'a ca lo nu farna ri
  ##   .i pa linji cu cfari ba le cmene be vo'a
  let heights = part.heights(words_labeled)
  var
    codes: seq[int]  # le klesi .e le javni be ro dacti ta'i pa namcu
    looks, heads, paths, names: seq[string]
  for k in 0 ..< part.layers.bars.len:
    template bar: untyped = part.layers.bars[k]
    let code = bar.number * (Category.high.ord + 1) + bar.category.ord
    var kind = codes.find(code)
    if kind < 0:
      kind = codes.len
      codes.add code
      looks.add CLASS_MARK[bar.category]
      heads.add "<g class=\"" & CLASS_MARK[bar.category] & "\" style=\"" & bar.toStyle &
          "\"><title>" & bar.toTitle(language) & "</title>"
      paths.add ""
      names.add ""

    # ro pagbu be pa linji cu ponse pa stuzi
    let middle = 0.5 * float(heights[bar.height] + heights[bar.height+1])
    for piece in bar.pieces(columns):
      let y = $int(columns[piece.a].top + middle)  # `CSS` cu punji pa linji le mulno `px`
      var
        left = columns[piece.a].left
        right = columns[piece.b].right
      if piece.a == bar.first: left += INSET_BAR
      right += (if piece.b == bar.last: -INSET_BAR else: OVERHANG_BAR)
      if piece.a == words_labeled[k]:
        names[kind].add "<text x=\"" & left.toPixels & "\" y=\"" & y & "\">" &
            NAMES_CATEGORY[bar.category][language].escaped & "</text>"
        left += widths[bar.category]
      paths[kind].add "M" & (left + CAP_BAR).toPixels & " " & y & "H" &
          (right - CAP_BAR).toPixels
  for kind in 0 ..< codes.len:
    let path = " d=\"" & paths[kind] & "\"/>"
    result.add heads[kind] & "<path" & path
    if looks[kind] in MARKS_PARTED: result.add "<path class=\"whole\"" & path
    result.add names[kind] & "</g>"


func addBox(html: var string, part: Part, k: int, language: Language)


func addBoxes(html: var string, part: Part, parent, first, last: int, language: Language) =
  ## jmina ro tanxe .e ro valsi poi `parent` cu vasru ke'a ta'i le porsi be lo valsi
  var w = first
  for k in 0 ..< part.layers.bars.len:
    template bar: untyped = part.layers.bars[k]
    if bar.parent != parent: continue
    while w < bar.first:
      html.addBox(part, -1 - w, language)
      inc w
    html.addBox(part, k, language)
    w = bar.last + 1
  while w <= last:
    html.addBox(part, -1 - w, language)
    inc w


func addBox(html: var string, part: Part, k: int, language: Language) =
  ## jmina le tanxe be pa linji .a pa valsi
  ##   .i `k` poi mleca li 0 cu sinxa pa valsi
  if k < 0:
    let w = -1 - k
    html.add "<div class=\"lf\">" & part.toHtmlWord(w, part.words[w].letters) &
        "<span class=\"sm\">" & part.words[w].gloss & "</span></div>"
    return
  template bar: untyped = part.layers.bars[k]
  html.add "<div class=\"n\"><span lang=\"" & $language & "\"><span class=\"sw " &
      CLASS_MARK[bar.category] & "\" style=\"" & bar.toStyle & "\"></span> <span class=\"lab\">" &
      NAMES_CATEGORY[bar.category][language].escaped & "</span> <span class=\"rule\">" &
      bar.rule.escaped & "</span></span><div class=\"r\">"
  html.addBoxes(part, k, bar.first, bar.last, language)
  html.add "</div></div>"


func toHtmlBoxes*(part: Part, language: Language): string =
  ## ro linji pe pa jufra ta'i lo tanxe poi nenri lo tanxe
  ##   .i ro tanxe cu cusku le cmene be le klesi .e le pamoi javni
  result.addBoxes(part, -1, 0, part.words.high, language)


func toHtmlNotice(notice: Notice, language: Language): string =
  ## pa notci ta'i pa porsi
  ##   .i le liste be lo selma'o cu ganlo pu lo nu le prenu cu danre le te kancu
  ##   .i ki'u bo so'i srera cu ponse za'u 40 selma'o to `PROVENANCE.md` toi
  result = "<li class=\"fault " & $notice.group & "\"><b>" &
      MESSAGES[LUT_MESSAGE_BY_LEVEL[notice.group]][language].escaped & "</b> "
  if notice.actual.isSome:
    result.add "<span class=\"said\" lang=\"jbo\">" & notice.actual.get.escaped & "</span> "
  result.add "<span>" & notice.summary.toHtmlSpans & "</span>"
  if notice.expected_items.len > 0:
    result.add " <details><summary>" & language.classes(notice.expected_items.len).escaped &
        "</summary><code>" & notice.expected_items.join(" ").escaped & "</code></details>"
  result.add "</li>"


func toNotice*(part: Part, fault: Fault, language: Language): Notice =
  ## le notci be pa srera pe pa jufra
  fault.toNotice(fault.words.mapIt(part.words[it].letters).join(" "), language)


func toHtmlFaults*(part: Part, language: Language): string =
  ## ro srera .e ro notci pe pa jufra
  ##   .i lo cmene be lo javni .a lo selma'o cu datni
  ##   .i se ki'u bo ri mintu ta'i ro bangu
  if part.faults.len == 0: return
  result = "<ul class=\"faults\" lang=\"" & $language & "\">"
  for fault in part.faults:
    result.add part.toNotice(fault, language).toHtmlNotice(language)
  result.add "</ul>"



#[ ni'o ni'o ni'o lo nu basti lo valsi poi cenba ]#

func toLineDrawn*(
    part: Part, text: string, bounds: Slice[int], language: Language
): LineDrawn =
  ## ro da poi jdice le pixra be pa jufra
  ##   .i re jufra poi mintu ta'i le vi dacti cu ponse le mintu jalge be `toHtmlLine`
  result.faults = part.toHtmlFaults(language)
  if part.words.len == 0: return
  result.lead = part.lead(text, bounds)
  result.words = newSeq[WordDrawn](part.words.len)
  let rows = part.countRows(0 .. part.words.high)
  for w in 0 ..< part.words.len:
    template word: untyped = result.words[w]
    let (is_stop, is_tail) = part.toSigns(w)
    (word.spelled, word.after) = part.textsAt(text, bounds, w)
    word.mark = 4 * part.words[w].group.ord + 2 * is_stop.ord + is_tail.ord
    word.count_rows = rows[w]


func take*(into, source: var LineDrawn) =
  ## muvgau ro da poi `source` cu vasru ke'a `into` noi kunti
  ##   .i `swap` cu fukpi le pamoi be le re dacti ne'i `JavaScript`
  ##   .i se ki'u bo pa nu muvgau pa kunti cu fukpi no da
  ##   .i ku'i `swap` cu fukpi pa mulno `object` ci roi
  swap(into.lead, source.lead)
  swap(into.words, source.words)
  swap(into.faults, source.faults)


func countHosts(word: WordDrawn): int =
  ## lo ni lo dacti pe le papri cu pixra pa valsi .e le selci'a poi se lidne ri
  result = 1
  let lines = word.after.splitLines
  for k in 1 ..< lines.len: result += 1 + ord(lines[k].len > 0)


func kept*[T](before, after: openArray[T]): tuple[ahead, behind: int] =
  ## lo ni re liste cu dunli bu'u le krasi .e le fanmo
  ##   .i no da poi se liste cu se kancu re roi
  let most = min(before.len, after.len)
  while result.ahead < most and before[result.ahead] == after[result.ahead]: inc result.ahead
  while result.behind < most - result.ahead and
      before[before.high - result.behind] == after[after.high - result.behind]: inc result.behind


func splice*(before, after: LineDrawn): Option[Splice] =
  ## le pagbu be `before` be'o poi pa pagbu be `after` cu bilga lo ka basti ke'a
  ##   .i no da va'o lo nu le mulno pixra cu se basti
  if before.words.len == 0 or after.words.len == 0 or before.lead != after.lead: return
  let (ahead, behind) = kept(before.words, after.words)
  var spliced = Splice(words: ahead ..< after.words.len - behind, at: ord(before.lead.len > 0))
  for w in 0 ..< before.words.len - behind:
    if w < ahead: spliced.at += before.words[w].countHosts
    else: spliced.count += before.words[w].countHosts
  some(spliced)



#[ ni'o ni'o ni'o lo selci'a be le prenu ]#

func isOpening(line: string): bool =
  ## xu pa linji cu cfari zo ni'o
  ##   .i lo brale'u cu sinxa lo nu basna
  line.strip(trailing = false, chars = Whitespace + {'.'}).toLowerAscii.startsWith("ni'o")


func paragraphs*(text: string): seq[Slice[int]] =
  ## le stuzi be ro ju'agri
  ##   .i pa kunti linji cu fendi re ju'agri
  ##   .i no kunti linji cu pagbu pa ju'agri
  ##   .i ji'a pa linji poi cfari zo ni'o cu cfari pa cnino ju'agri to `CLL 19.3` toi
  ##   .i se ki'u bo pa nu sitna poi na se fanmo cu kuspe le romoi be pa clani cukta no roi
  ##   .i pa ju'agri cu vasru le fanmo be le romoi linji be vo'a
  ##   .i se ki'u bo le genturfa'i cu djuno lo du'u le romoi valsi cu mulno
  var
    at = 0
    first = -1
    last = -1
  while at < text.len:
    var close = text.find('\n', at) + 1
    if close == 0: close = text.len
    if text[at ..< close].isEmptyOrWhitespace:
      if first >= 0: result.add first ..< last
      first = -1
    else:
      if first >= 0 and text[at ..< close].isOpening:
        result.add first ..< last
        first = -1
      if first < 0: first = at
      last = close
    at = close
  if first >= 0: result.add first ..< last


func shared*(a, b: string): int =
  ## lo ni re selci'a cu dunli bu'u le krasi ta'i `UTF-8`
  ##   .i le jalge cu no roi fendi pa lerfu
  while result < min(a.len, b.len) and a[result] == b[result]: inc result
  while result > 0 and result < max(a.len, b.len) and
      ((result < a.len and (ord(a[result]) and 0xC0) == 0x80) or
      (result < b.len and (ord(b[result]) and 0xC0) == 0x80)): dec result


func sharedEnd*(a, b: string, ahead: int): int =
  ## lo ni re selci'a cu dunli bu'u le fanmo ta'i `UTF-8`
  ##   .i ro lerfu poi lidne `ahead` na se kancu
  ##   .i le jalge cu no roi fendi pa lerfu
  let most = min(a.len, b.len) - ahead
  while result < most and a[^(result + 1)] == b[^(result + 1)]: inc result
  while result > 0 and (ord(a[^result]) and 0xC0) == 0x80: dec result


func countBehind*(
    parts: openArray[Part], bounds: openArray[Slice[int]], before, after: string, finish: int
): int =
  ## lo ni lo romoi jufra cu stali va'o lo nu `after` cu basti `before` gi'e na mulno se tcidu
  ##   .i `parts` .e `bounds` cu krasi `before`
  ##   .i le genturfa'i cu pu tcidu `after` bi'o `finish` po'o
  ##   .i pa jufra cu se kancu va'o lo nu ro lerfu be ri cu dunli kei .e lo nu ri na lidne `finish`
  ##   .i ku'i pa jufra poi vasru no valsi cu sisti lo nu kancu
  let limit = max(before.len - sharedEnd(before, after, 0), finish - (after.len - before.len))
  while result < parts.len and parts[^(result + 1)].words.len > 0 and
      bounds[^(result + 1)].a >= limit: inc result


func isEditedBy*(before, after: string, most: int): bool =
  ## xu `after` cu jalge be lo nu pa selci'a poi clani su'e `most` cu basti pa pagbu be `before`
  let ahead = shared(before, after)
  after.len - ahead - sharedEnd(before, after, ahead) <= most


func isEditedIn*(
    bounds: openArray[Slice[int]], before, after: string, most: int
): bool =
  ## xu `after` cu jalge be lo nu galfi pa jufra poi clani zmadu `most`
  ##   .i `bounds` cu stuzi ro jufra ne'i `before`
  ##   .i pa cenba poi zvati le korbi be pa jufra cu galfi ri ji'a
  let
    ahead = shared(before, after)
    finish = before.len - sharedEnd(before, after, ahead)
  for bound in bounds:
    if bound.len > most and bound.a <= finish and bound.b + 1 >= ahead: return true


func isEdited*(before, after: string): bool =
  ## xu `after` cu jalge be lo nu le prenu cu galfi `before`
  ##   .i le re selci'a cu dunli bu'u su'o le xadba be le cmalu
  ##   .i se ki'u bo le papri cu jarco le pu tricu ca le nu tcidu to `kept` toi
  let
    least = min(before.len, after.len)
    ahead = shared(before, after)
  2 * (ahead + sharedEnd(before, after, ahead)) >= least
