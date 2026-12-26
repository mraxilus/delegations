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
##   | `Fault`       | pa stuzi poi le gerna cu sisti bu'u ke'a gi'a na tcidu pa valsi bu'u ke'a   |
##   | `Level`       | le se jdice be pa `Fault`                                                   |
##   | `toParts`     | ro jufra be pa ju'agri                                                      |
##   | `settle`      | le fanmo be ro linji be fi `NIF` be'o poi stodi                             |
##   | `renew`       | lo nu basti lo jufra poi pa cenba cu galfi ke'a po'o                        |
##   | `bounds`      | le stuzi be ro jufra be pa ju'agri                                          |
##   | `toHtmlBars`  | lo valsi .e lo linji poi cnita ke'a                                         |
##   | `labels`      | le stuzi be ro cmene be lo linji                                            |
##   | `toHtmlBoxes` | lo tanxe poi nenri lo tanxe                                                 |
##   | `toHtmlFaults`| lo srera .e lo notci pe pa jufra                                            |
##   | `paragraphs`  | le stuzi be ro ju'agri                                                      |
##   | `shared`      | lo ni re selci'a cu dunli bu'u le krasi                                     |
##   | `kept`        | lo ni re liste cu dunli bu'u le krasi .e le fanmo                           |
##   | `isEdited`    | xu pa selci'a cu jalge be lo nu galfi pa drata                              |
##   |---------------|-----------------------------------------------------------------------------|
##
## ni'o ro linji .e ro tanxe cu krasi `toLayers`
##   .i se ki'u bo le re tarmi cu pixra le mintu tricu
##
## ni'o pa jufra poi le gerna cu sisti bu'u le fanmo be ke'a cu na mulno
##   .i ku'i ri na srera
##   .i ki'u bo lo bavla'i valsi cu ka'e mulgau le jufra
##   .i `Level` cu fendi la'e di'u
##   .i le javni cu krasi `levelError` .e `levelUnread` pe `src/browser/draw.nim` pe `rictaigau`

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
from std/unicode import runeLen  # `strip` pe `unicode` na vimcu ro kunti bu'u pa kunti selci'a

import ../ricysoho/[
  dictionary, grammar, layers, merge, nif, nif_read, prose, selmaho, style, tanru, terms,
]
import ./captions


type  # lo klesi pe lo pixra
  Level* {.pure.} = enum  ## le se jdice be pa stuzi poi le gerna cu sisti bu'u ke'a
    Note = "note"  ## na srera mu'u lo nu zo si vimcu pa valsi
    Unfinished = "open"  ## le jufra cu denpa lo bavla'i valsi
    Refused = "bad"  ## pa srera

  Fault* = object  ## pa stuzi poi le gerna cu sisti bu'u ke'a gi'a na tcidu pa valsi bu'u ke'a
    level*: Level
    word*: int
      ## le stuna'u be le valsi ne'i `words` pe le jufra
      ##   .i li -1 va'o lo nu le gerna cu sisti bu'u le fanmo
    reason*: RefusalText
    refusal*: Option[Refusal]
      ## le krinu be lo nu to'e curmi le valsi to `RefusalText.Stream` po'o toi
    expects*: seq[string]
      ## lo cmene be ro javni poi se denpa
      ##   .i va'o lo nu no javni cu se denpa kei lo cmene be ro selma'o poi se denpa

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


const  # lo stodi pe lo pixra
  LETTERS_WIDE = 40
    ## lo ni pa valsi cu se sitna gi'e clani
    ##   .i pa linji cu na ka'e vasru le valsi
    ##   .i se ki'u bo le papri cu fendi ri
  LUT_MESSAGE_BY_LEVEL: array[Level, Message] = [
    Level.Note: Message.Note, Level.Unfinished: Message.Unfinished, Level.Refused: Message.Refused,
  ]
    ## le cmene be ro se jdice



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


func toLevel(
    stage: RefusalText, refusal: Option[Refusal], word: string, is_alone, is_last: bool
): Level =
  ## le se jdice be pa pagbu poi no genvla cu vasru ke'a
  ##   .i zo su .e lo nu vimcu .e zo fa'o cu na srera
  ##   .i pa valsi poi denpa lo bavla'i valsi gi'e fanmo le ju'agri cu na mulno
  ##   .i zo lo'u poi no zo le'u fanmo ke'a cu na mulno bu'u ro stuzi
  ##   .i le pagbu be ri cu vasru no drata valsi
  if stage in {RefusalText.Su, RefusalText.Erasure, RefusalText.Faho}: return Level.Note
  if refusal == some(Refusal.Faho): return Level.Note
  let selmaho = word.selmaho
  if stage == RefusalText.Quotation and is_alone and selmaho == some(Selmaho.Lohu):
    return Level.Unfinished
  if is_last and selmaho.isSome:
    if stage == RefusalText.Quotation and selmaho.get == Selmaho.Zo: return Level.Unfinished
    if stage == RefusalText.Construct and selmaho.get in {Selmaho.Zei, Selmaho.Bahe, Selmaho.Sa}:
      return Level.Unfinished
  Level.Refused


func addStops(faults: var seq[Fault], node: Node, words: openArray[WordShown], start_last: int) =
  ## jmina ro srejge pe `node` ta'i le porsi
  if node.is_terminal: return
  if node.stop.isSome:
    template stop: untyped = node.stop.get
    var fault = Fault(level: Level.Unfinished, word: -1, reason: RefusalText.Grammar)
    if stop.at <= start_last: fault.level = Level.Refused
    for w in 0 ..< words.len:
      if words[w].start == stop.at: fault.word = w
    if stop.wanted.len == 0 and stop.expected.len == 0: fault.reason = RefusalText.Depth
    if stop.wanted.len > 0: fault.expects = stop.wanted
    else:
      for terminal in stop.expected: fault.expects.add $terminal
    faults.add fault
  for k in 0 ..< node.children.len: faults.addStops(node.children[k], words, start_last)


func placeFor(part: Part, start: int): int =
  ## le stuna'u poi pa valsi poi cfari bu'u `start` cu cpacu ke'a ne'i `words`
  ##   .i `NIF` cu punji pa valsi poi se to'e curmi ba le genvla poi sruri ke'a mu'u lo se sitna be
  ##       zo zoi
  ##   .i ro drata valsi cu se jmina bu'u le fanmo
  result = part.words.len
  while result > 0 and part.words[result-1].start > start: dec result


func toPart(nif: string, tree: Node, terminals: openArray[TerminalNif], start_last: int): Part =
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
      (stage, refusal) = terminal.terminal.toStage
    var
      level = Level.Note
      unit = if is_read: Unit(is_read: true, terminal: terminal.terminal.toTerminal)
        else: Unit(is_read: false, refusal: stage)
    if not is_read and terminal.words.len > 0:
      level = toLevel(stage, refusal, terminal.words[^1].letters, terminal.words.len == 1,
          terminal.words[^1].start == start_last)
    # lo valsi poi na zvati le fanmo cu muvdu ro valsi poi se lidne ri
    if first < result.words.len:
      for unit in units.mitems:
        for w in unit.words.mitems:
          if w >= first: w += terminal.words.len
      for fault in result.faults.mitems:
        if fault.word >= first: fault.word += terminal.words.len
    for w in 0 ..< terminal.words.len:
      let
        reading = terminal.words[w].letters.readWord
        named = if is_read and not reading.is_word: terminal.terminal.toSelmaho
          else: none(Selmaho)
      var (group, gloss) = (reading.toGroup, reading.toGloss)
      # lo sinxa be pa valsi cu cmima le selma'o be le genvla
      #   .i lo selci'a poi se sitna cu na nitcu lo ka lojbo
      if named.isSome and named.get notin {Selmaho.Zo, Selmaho.Zoi, Selmaho.Lohu}:
        (group, gloss) = (named.get.toGroup, $named.get)
      elif group == Group.Refused and is_read: group = Group.Free
      if not is_read and level != Level.Unfinished:
        group = if level == Level.Refused: Group.Refused else: Group.Free
      unit.words.add first + w
      result.words.insert(WordShown(start: terminal.words[w].start,
          finish: terminal.words[w].finish, letters: terminal.words[w].letters, group: group,
          gloss: gloss), first + w)
    if not is_read:
      result.faults.add Fault(level: level, word: first, reason: stage, refusal: refusal)
    units.add unit
  result.layers = tree.toLayers(units)
  result.faults.addStops(tree, result.words, start_last)


func isRead*(part: Part): bool = not part.nif.startsWith("(" & TAG_UNREAD)
  ## xu le gerna cu zbasu pa tricu be `part`
  ##   .i lo se vimcu valsi .e lo valsi poi na lojbo cu ponse no tricu


func isFixed(part: Part): bool =
  ## xu lo bavla'i valsi cu na ka'e galfi le se jdice be ro stuzi pe `part`
  part.faults.allIt(it.level == Level.Note)


func settle*[T: string | cstring](ends: var seq[int], at: int, lines: openArray[T]): int =
  ## galfi `ends` noi fanmo ro stodi linji be fi `NIF` ja'i pa cenba to `ChangeNif` toi
  ##   .i dunda le klani be lo linji poi le cenba cu na katna ke'a
  ##   .i pa stuzi cu kancu lo pagbu pe `T`
  while ends.len > 0 and ends[^1] > at: ends.setLen(ends.len - 1)
  result = ends.len
  for line in lines: ends.add (if ends.len > 0: ends[^1] else: HEADER.len) + line.len + 1


func renew*(parts: var seq[Part], ahead: int, lines: openArray[string]): int =
  ## basti ro jufra poi lidne no lo pamoi be `ahead` ku'o lo jufra poi `lines` cu krasi ke'a
  ##   .i dunda le klani be lo jufra poi stali bu'u le krasi be `parts`
  ##   .i ro linji be fi `NIF` cu vasru pa jufra
  ##   .i ro jufra poi stali cu na se tcidu za'u re'u
  ##   .i se ki'u bo le jdima be pa valsi cu na ckini le ni le ju'agri cu clani
  result = ahead
  while result - ahead < lines.len and result < parts.len and parts[result].isFixed and
      parts[result].nif == lines[result-ahead]:
    inc result
  parts.setLen(result)
  var
    trees: seq[Node]
    terminals: seq[seq[TerminalNif]]
    start_last = -1
  for k in 0 ..< parts.len:
    if parts[k].words.len > 0: start_last = max(start_last, parts[k].words[^1].start)
  for k in result - ahead ..< lines.len:
    let nodes = (VERSION & "\n" & lines[k]).readModule
    var read: seq[TerminalNif]
    trees.add nodes[^1].toTree(read)
    start_last = max(start_last, read.startLast)
    terminals.add read
  for k in 0 ..< trees.len:
    parts.add toPart(lines[result-ahead+k], trees[k], terminals[k], start_last)


func toParts*(nif: string): seq[Part] =
  ## ro jufra be pa ju'agri ta'i lo porsi
  ##   .i `nif` cu selci'a be fi `NIF` be'o gi'e cfari lo minde
  var lines: seq[string]
  for line in nif.splitLines:
    if line.len > 0 and not line.startsWith("(."): lines.add line
  discard result.renew(0, lines)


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

func escaped*(text: string): string =
  ## galfi lo selci'a tezu'e lo nu ri selpu'i pa dacti .a pa ckaji vu'o pe `HTML`
  text.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))


func toHtmlWord(part: Part, w: int, spelled: string): string =
  ## pa valsi poi ponse le skari be le girzu be vo'a gi'e se ciska ta'i `spelled`
  ##   .i le valsi poi le gerna cu sisti bu'u ke'a cu ponse `stop`
  ##   .i ro valsi poi no genvla cu vasru ke'a gi'e na srera cu ponse `tail`
  var class = "w " & CLASS_GROUP[part.words[w].group]
  for fault in part.faults:
    if fault.word != w: continue
    if fault.reason in {RefusalText.Grammar, RefusalText.Depth} and fault.level == Level.Refused:
      class.add " stop"
    if fault.level == Level.Note: class.add " tail"
  "<span class=\"" & class & "\">" & spelled.escaped & "</span>"


func rowsAt(part: Part, w: int): seq[int] =
  ## le stuna'u be ro linji poi cnita pa valsi
  ##   .i li -1 cu sinxa lo nu no linji cu zvati pa ni gapru
  for k in 0 ..< part.layers.bars.len:
    template bar: untyped = part.layers.bars[k]
    if w < bar.first or w > bar.last: continue
    while result.len <= bar.height: result.add -1
    result[bar.height] = k


func toStyle(bar: Bar): string = "--k:" & HUE_CATEGORY[bar.category]
  ## le skari be pa linji ta'i `CSS`


func toHtmlCells(part: Part, w: int, language: Language, is_gap: bool): string =
  ## ro linji poi cnita pa valsi .a le kunti poi se lidne le valsi
  ##   .i le papri cu punji le cmene be pa linji ba lo nu ri merli to `labels` toi
  let
    rows = part.rowsAt(w)
    after = if is_gap and w < part.words.high: part.rowsAt(w + 1) else: @[]
  for row in 0 ..< rows.len:
    result.add "<span class=\"cell\" style=\"--h:var(--h" & $row & ",7px)\">"
    let k = rows[row]
    if k >= 0 and (not is_gap or row < after.len and after[row] == k):
      template bar: untyped = part.layers.bars[k]
      var class = CLASS_MARK[bar.category]
      if not is_gap and bar.first == w: class.add " s"
      if not is_gap and bar.last == w: class.add " e"
      result.add "<i class=\"" & class.strip & "\" style=\"" & bar.toStyle & "\" data-b=\"" & $k &
          "\" data-r=\"" & $row & "\" lang=\"" & $language & "\" title=\"" &
          NAMES_CATEGORY[bar.category][language].escaped & " · " & bar.rule & "\">"
      result.add "</i>"
    result.add "</span>"


type Column* = tuple[left, right, top: float]  ## le stuzi be pa valsi ne'i le papri


func labels*(part: Part, columns: openArray[Column], widths: array[Category, float]): seq[int] =
  ## le valsi poi cnita ke'a le cmene be ro linji cu se ciska
  ##   .i li -1 va'o lo nu no pagbu be le linji cu ganra le cmene
  ##   .i pa linji cu ka'e zvati so'o linji be le selci'a
  ##   .i va'o la'e di'u le cmene cu klama le pamoi pagbu poi banzu
  for k in 0 ..< part.layers.bars.len:
    template bar: untyped = part.layers.bars[k]
    result.add -1
    var first = bar.first
    for w in bar.first .. bar.last:
      if columns[w].top != columns[first].top: first = w
      if columns[w].right - columns[first].left >= widths[bar.category]:
        result[k] = first
        break


func toPadding(rows: int): string =
  ## lo ni pa valsi cu nitcu lo kunti vi'a le linji
  result = "calc(var(--gl)"
  for row in 0 ..< rows: result.add " + var(--h" & $row & ",7px)"
  result.add ")"


func toSpelled(part: Part, text: string, w: int): (string, string) =
  ## le selci'a be pa valsi be'o .e le selci'a poi cnita ri
  ##   .i pa sinxa cu ka'e sinxa so'o valsi
  ##   .i va'o la'e di'u le pamoi valsi po'o cu ponse le sinxa
  template word: untyped = part.words[w]
  let
    spelled = text[word.start ..< min(word.finish, text.len)]
    is_sign = spelled.len > 0 and (ord(spelled[0]) >= 128 or
        spelled[0] in {'!' .. '~'} - {'a' .. 'z', 'A' .. 'Z', '\'', ',', '.'})
  result = (spelled, word.gloss)
  if is_sign:
    for k in 0 ..< w:
      if part.words[k].start == word.start: result[0] = ""


func toHtmlColumn(shown, gloss, cells, padding: string, w = -1): string =
  ## pa rajypau poi vasru pa selci'a .e le cmene be le selma'o .e lo linji
  ##   .i `w` cu du le stuna'u be pa valsi
  ##   .i li -1 cu sinxa pa kunti
  "<span class=\"col" & (if w >= 0: " word\" data-w=\"" & $w else: "") & "\" style=\"--n:" &
      $gloss.runeLen & ";--pb:" & padding & "\"><span class=\"tx\">" & shown &
      "</span><span class=\"ann\"><span class=\"gl c\" data-gl=\"" & gloss.escaped &
      "\"></span>" & cells & "</span></span>"


func toHtmlBars*(part: Part, text: string, bounds: Slice[int], language: Language): string =
  ## ro valsi .e ro linji pe pa jufra
  ##   .i `text` cu selci'a be le ju'agri gi'e vasru le jufra bu'u `bounds`
  ##   .i ro lerfu pe `bounds` cu se pixra
  ##   .i ku'i le kunti poi fanmo cu na se pixra
  ##   .i ro nu cfari pa linji ne'i `text` cu cfari pa linji ne'i le papri
  if part.words.len == 0: return
  let lead = text[bounds.a ..< max(bounds.a, part.words[0].start)]
  if lead.len > 0:
    result.add "<span class=\"tk\"><span class=\"col\"><span class=\"tx\">" & lead.escaped &
        "</span></span></span>"
  for w in 0 ..< part.words.len:
    let
      is_last = w == part.words.high
      next = if is_last: bounds.b + 1 else: part.words[w+1].start
      (spelled, gloss) = part.toSpelled(text, w)
      is_wide = spelled.runeLen > LETTERS_WIDE
      padding = if is_wide: "0px" else: part.rowsAt(w).len.toPadding
      after = text[min(part.words[w].finish, next) ..< next]
      lines = (if is_last: after.strip(leading = false) else: after).splitLines
    result.add "<span class=\"tk" & (if is_wide: " wide" else: "") & "\">" &
        toHtmlColumn(part.toHtmlWord(w, spelled), gloss,
            part.toHtmlCells(w, language, is_gap = false), padding, w) &
        toHtmlColumn(lines[0].escaped, " ", part.toHtmlCells(w, language, is_gap = true),
            padding) & "</span>"
    for k in 1 ..< lines.len:
      result.add "<br>"
      if lines[k].len > 0:
        result.add "<span class=\"tk\"><span class=\"col\"><span class=\"tx\">" &
            lines[k].escaped & "</span></span></span>"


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


func toHtmlFaults*(part: Part, language: Language): string =
  ## ro srera .e ro notci pe pa jufra
  ##   .i lo cmene be lo javni .a lo selma'o cu datni
  ##   .i se ki'u bo ri mintu ta'i ro bangu
  if part.faults.len == 0: return
  result = "<ul class=\"faults\" lang=\"" & $language & "\">"
  for fault in part.faults:
    result.add "<li class=\"fault " & $fault.level & "\"><b>" &
        MESSAGES[LUT_MESSAGE_BY_LEVEL[fault.level]][language].escaped & "</b> "
    if fault.word >= 0:
      result.add "<span class=\"said\" lang=\"jbo\">" &
          part.words[fault.word].letters.escaped & "</span> "
    result.add "<span>" & REASONS_UNIT[fault.reason][language].escaped & "</span>"
    if fault.refusal.isSome:
      result.add " <span>" & REASONS_WORD[fault.refusal.get][language].escaped & "</span>"
    if fault.expects.len > 0:
      result.add " <span>" & MESSAGES[Message.Waits][language].escaped & "</span>"
      for expected in fault.expects: result.add " <code>" & expected.escaped & "</code>"
    result.add "</li>"
  result.add "</ul>"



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


func kept*(before, after: openArray[string]): tuple[ahead, behind: int] =
  ## lo ni re liste be lo ju'agri cu dunli bu'u le krasi .e le fanmo
  ##   .i no ju'agri cu se kancu re roi
  let most = min(before.len, after.len)
  while result.ahead < most and before[result.ahead] == after[result.ahead]: inc result.ahead
  while result.behind < most - result.ahead and
      before[before.high - result.behind] == after[after.high - result.behind]: inc result.behind


func isEdited*(before, after: string): bool =
  ## xu `after` cu jalge be lo nu le prenu cu galfi `before`
  ##   .i le re selci'a cu dunli bu'u su'o le xadba be le cmalu
  ##   .i se ki'u bo le papri cu jarco le pu tricu ca le nu tcidu to `kept` toi
  let
    least = min(before.len, after.len)
    ahead = shared(before, after)
  var behind = 0
  while behind < least - ahead and before[^(behind + 1)] == after[^(behind + 1)]: inc behind
  2 * (ahead + behind) >= least
