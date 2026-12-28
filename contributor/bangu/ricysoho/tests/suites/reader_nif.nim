## dunda lo selci'a be fi `NIF` be'o poi lo selci'a be fi `NIF` be'o pe ro se tcidu cu se tcidu ta'i
##     ke'a
##   .i ji'a rapyzba lo tricu le selci'a
##   .i se ki'u bo lo flalu pe le cipra cu tcidu lo selci'a be le ciska
##   .i le tcidu pe le velski cu du `nif_read.nim` pe le bakfu
##   .i lo papri cu tcidu `NIF` sepi'o `nif_read.nim` ji'a
##
## ni'o le selci'a be fi `NIF` be'o poi le vi datnyvei cu dunda ke'a morna lo tarmi poi `nif.nim`
##     skicu ke'a ne'i lo krapinka pe vo'a
##   .i le morna cu selkra lo minde gi'e vasru ji'a ro porsi be lo javni .e ro genvla
##   .i ro porsi cu selci'a ta'i lo tcita be lo javni poi fanmo le porsi be'o .e lo namcu pe lo
##       javni poi krasi le porsi
##   .i ro genvla cu selci'a ta'i lo klesi pe vo'a ge'u .e lo stuzi .e lo lerfu pe ro valsi
##   .i va'o lo nu le se tcidu cu sinxa ro srera kei le morna cu vasru ji'a lo srejge .e lo pagbu
##       poi no genvla cu vasru ke'a
##
## ni'o le ciska cu dunda lo selci'a
##   .i le morna cu dunda lo jgena
##   .i se ki'u bo no le re fancu cu cipra fi vo'a
##
## ni'o lo nu rapyzba cu tcidu le selci'a gi'e rapyzba lo tricu .e lo gerna valsi to `toTree` pe
##     `merge.nim` toi
##   .i lo nu jmina lo pagbu cu tcidu `NIF` sepi'o `toTree` ji'a
##   .i le nu rapyzba cu cpacu lo namcu pe ro javni lo cmene be le javni gi'e cpacu ro javni poi
##       zvati lo jbini be le re fanmo be lo porsi ku'o `LUT_CHAIN_BY_ENDS`
##   .i `-` basti ro `_` pe lo tcita
##   .i `'` basti ro `h` pe lo valsi
##   .i se ki'u bo le flalu cu cipra lo du'u le tarmi cu cirko no pagbu be le tricu
##   .i le flalu na cipra lo du'u le ciska cu tugni le morna kei po'o
##
## ni'o le flalu pe le gacri to `isCovering` toi cu cipra lo du'u le tricu cu mapti lo stuzi pe le
##     selci'a
##   .i ro stuzi pe ro valsi cu zvati pa pezli
##   .i lo porsi be lo pezli cu mintu lo porsi be le selci'a
##   .i ro datstu cu du lo sinxa poi zvati lo jbini be lo valsi
##   .i lo cipra pe lo sinxa .e lo cipra pe lo mivyselci'a cu tcidu le flalu
##
## ni'o lo jbecipra .e lo cipra pe `JavaScript` tcidu le mitytcidu .e le mitmo'a .e le mitmupli
##   .i se ki'u bo ro le ci pagbu cu selci'a pa roi to `Article II.9` toi

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, tables]

import ../../src/ricysoho/[grammar, merge, nif, nif_read, prose, selmaho, speech, stream, tanru]

export merge, nif_read


const  # lo stodi pe le tcidu be fi `NIF`
  LETTERS = {'a'..'z', 'A'..'Z'}  ## ro lerfu poi ka'e krasi pa cmene
  SIGNS_CURRENCY = ["€", "$", "£", "¢", "¥"]
    ## lo jdini sinxa poi le genturfa'i cu tcidu ke'a to `D1 a` pe `#1003` toi
    ##   .i ro stuzi pe le sinxa cu zvati no valsi
  SIGNS_NUMBER = ["+", "-", "−", "~", "%", "π", "∞", "½"]
    ## lo sinxa pe lo namcu poi le genturfa'i cu tcidu ke'a to `D4 b` pe `#1003` toi
    ##   .i lo jdini sinxa cu ka'e pencu le sinxa pe le namcu to `D7 c` toi
  TAG_ERROR = "srera"
    ## lo tcita be lo srejge
    ##   .i le tcita cu gismu ja'i lo seljdi pe `#859`
    ##   .i le morna cu dunda le tcita
  TAG_EXPECTS = "nitcu"
    ## lo tcita be lo genvla poi le gerna cu tcidu ke'a bu'u lo stuzi poi le gerna cu sisti bu'u
    ##     ke'a
    ##   .i le morna cu dunda le tcita
  TAG_UNREAD = "rivbi"
    ## lo tcita be lo pagbu poi no genvla cu vasru ke'a
    ##   .i le morna cu dunda le tcita
  NUMBERS_ENDS* = [
    "0", "-0", "007", "999999999", "-999999999", "1000000000", "2147483647", "-2147483648",
    "2147483648", "-2147483649", "9999999999", "999999999999999999", "-999999999999999999",
    "1000000000000000000", "9223372036854775807", "-9223372036854775808", "9223372036854775808",
    "-9223372036854775809", "99999999999999999999",
  ]
    ## lo mulna'u poi jibni lo jimte be `int` ne'i su'o selzba
  EXAMPLE_NIF* = (
    text: "me'o vo",  # lo mupli po'u `CLL 6.98` pe `CLL 1.1`
    module: "(.nif27)\n(.lang \"cll-21.1\")\n" &
      "(sumti_6 0 (LI 0 4 \"meho\") (number 310 (PA 5 7 \"vo\")))\n",
  )
    ## lo selci'a .e lo selci'a be fi `NIF` be'o poi ro lerfu pe ke'a mintu lo selci'a be `nif.nim`
    ##   .i lo porsi poi selkra `text<0>` gi'e selfa'o `sumti-6<97>` du pa jgena
    ##   .i lo porsi poi selkra `mex<310>` gi'e selfa'o `number<812>` go'i ji'a
    ##   .i lo tcita be `sumti-6` cu pilno `_`
    ##   .i lo valsi po'u zo me'o pilno `h`



type TreeNif* = object
  ## pa jgena pe `NIF` ta'i lo nu ralte ro selvau be vo'a
  ##   .i le bakfu cu pilno pa liste po'o to `nif_read.nim` toi
  ##   .i se ki'u bo le vi tarmi cu cipra le liste
  kind*: KindNif
  text*: string  ## le tcita .a le cmene .a le lerfu pe lo lerpoi
  number*: int
  children*: seq[TreeNif]



#[ ni'o ni'o ni'o lo tcidu poi cipra le tcidu pe le bakfu ]#

func nested(module: ModuleNif, k: int): TreeNif =
  ## dunda pa jgena .e ro selvau be ri ta'i lo tricu
  result = TreeNif(
    kind: module.nodes[k].kind, text: module.text(k), number: module.nodes[k].number,
  )
  for child in module.children(k): result.children.add module.nested(child)


func nested*(module: ModuleNif): seq[TreeNif] =
  ## dunda ro jgena pe le liste ta'i lo tricu
  for k in module.roots: result.add module.nested(k)


func readNested*(text: string): seq[TreeNif] =
  ## tcidu lo selci'a be fi `NIF` ta'i lo nu pa fancu cu tcidu pa jgena gi'e rapli
  ##   .i le tcidu cu sampu gi'e masno
  ##   .i le notci pe lo nu to'e curmi cu cusku le stuzi po'o
  var at = 0
  func refuse(at: int) {.noreturn.} = raise newException(ValueError, $at)
    ## to'e curmi bu'u le stuzi

  func escape(at: var int): char =
    ## tcidu lo basysni secau le krale'u be ri
    const hex = {'0'..'9', 'A'..'F'}
    if at + 1 < text.len and text[at] in hex and text[at+1] in hex:
      at += 2
      return char(fromHex[int](text[at-2..<at]))
    let shortcut = (if at < text.len: "ntr|^".find(text[at]) else: -1)
    if shortcut < 0: refuse(at)
    inc at
    "\n\t\r\\\""[shortcut]

  func name(at: var int): string =
    ## tcidu lo tcita .a lo cmene
    while at < text.len:
      if text[at] == '\\':
        inc at
        result.add escape(at)
      elif text[at] in LETTERS + {'_', '\x80'..'\xFF'} or (text[at] in Digits and result.len > 0):
        result.add text[at]
        inc at
      else: break
    if result.len == 0: refuse(at)

  func ended(at: int) =
    ## to'e curmi lo stuzi poi na ka'e se lidne lo valsi
    if at < text.len and text[at] notin {' ', '\t', '\n', '\r', '(', ')'}: refuse(at)

  func blank(at: var int) =
    ## muvgau ba ro kutle'u
    while at < text.len and text[at] in {' ', '\t', '\n', '\r'}: inc at

  func node(at: var int): TreeNif =
    ## tcidu pa jgena
    if at >= text.len: refuse(at)
    case text[at]
    of '(':
      inc at
      let is_directive = at < text.len and text[at] == '.'
      if is_directive: inc at
      result = TreeNif(kind: KindNif.Compound, text: name(at))
      if is_directive: result.text = "." & result.text
      ended(at)
      while true:
        blank(at)
        if at >= text.len: refuse(at)
        if text[at] == ')': break
        result.children.add node(at)
      inc at
    of '"':
      inc at
      result = TreeNif(kind: KindNif.Literal)
      while true:
        if at >= text.len: refuse(at)
        if text[at] == '"': break
        if text[at] == '\\':
          inc at
          result.text.add escape(at)
        elif text[at] in {'(', ')', '[', ']', '{', '}', '~', '\'', '@', '\0'..'\x1F'} -
            {'\t', '\n', '\r'}: refuse(at)
        else:
          result.text.add text[at]
          inc at
      inc at
    of Digits, '-':
      let start = at
      if text[at] == '-': inc at
      if at >= text.len or text[at] notin Digits: refuse(at)
      while at < text.len and text[at] in Digits: inc at
      result = TreeNif(kind: KindNif.Number, number: parseInt(text[start..<at]))
    of LETTERS, '_', '\\', '\x80'..'\xFF':
      result = TreeNif(kind: KindNif.Identifier, text: name(at))
    else: refuse(at)
    ended(at)

  if not text.startsWith(VERSION): refuse(at)
  while true:
    blank(at)
    if at >= text.len: return
    result.add node(at)


func isNumberAsNested*(digits: string): bool =
  ## jdice lo du'u `readModule` cu dunda le mulna'u poi `readNested` cu dunda ke'a
  ##   .i ja le re tcidu cu to'e curmi le mulna'u
  let text = VERSION & "(a " & digits & ")"
  var flat, want = none(int)
  try: flat = some(text.readModule.nodes[2].number)
  except ValueError: discard  # le mulna'u cu dukse
  try: want = some(text.readNested[1].children[0].number)
  except ValueError: discard
  flat == want


func toText*(tree: TreeNif): string =
  ## ciska pa jgena ta'i `NIF`
  ##   .i ro lerfu poi na cfari pa cmene cu ciska ta'i lo basysni
  func spelled(text: string, kept: set[char]): string =
    ## ciska ro lerfu poi na cmima `kept` ta'i re lerfu pe li 16
    for letter in text:
      if letter in kept: result.add letter
      else: result.add "\\" & toHex(ord(letter), 2)

  case tree.kind
  of KindNif.Number: $tree.number
  of KindNif.Identifier: tree.text.spelled(LETTERS + {'_'})
  of KindNif.Literal: "\"" & tree.text.spelled(LETTERS + Digits + {' '}) & "\""
  of KindNif.Compound:
    let is_directive = tree.text.startsWith('.')
    (if is_directive: "(." else: "(") &
      tree.text[ord(is_directive)..^1].spelled(LETTERS + {'_'}) &
      tree.children.mapIt(" " & it.toText).join & ")"


func toTree*(tree: TreeNif, terminals: var seq[TerminalNif]): Node =
  ## rapyzba lo jgena pe lo tricu lo jgena poi lo cipra cu galfi ke'a
  ##   .i le fancu cu ciska le jgena gi'e tcidu le se ciska sepi'o le tcidu pe le bakfu
  (VERSION & tree.toText).readModule.toTree(1, terminals)



#[ ni'o ni'o ni'o lo morna ]#

func letters(occurrence: Occurrence): string =
  ## dunda lo lerfu poi lo lerpoi pe lo selci'avla cu vasru ke'a
  ##   .i va'o lo nu le selci'avla cu valsi kei `h` basti ro `'`
  ##   .i lo selci'a poi lo nu sitna cu vasru ke'a ku'o .e lo selci'avla poi le porsi be lo valsi cu
  ##       to'e curmi ke'a stali
  if occurrence.reading.is_word: occurrence.text.replace('\'', 'h') else: occurrence.text


func quotedAt(unit: Unit, reading: ReadingText | ReadingMarked): int =
  ## dunda le stuna'u be le valsi poi zo zoi .a zo la'o sitna ke'a ne'i le pagbu
  ##   .i li -1 va'o lo nu no valsi cu se sitna
  ##   .i le se sitna cu remoi le valsi poi se lidne zo zoi .a zo la'o
  if not unit.is_read or $unit.terminal != "ZOI": return -1
  for k in 0 ..< unit.words.len:
    if reading.occurrences[unit.words[k]].text.toLowerAscii in ["zoi", "la'o"]: return k + 2
  -1


func spelled(stage: RefusalText): string =
  ## dunda lo tcita poi lo velru'e cu se tcidu ta'i ke'a
  ##   .i lo cmene be lo selma'o cu mintu lo cmene poi `CLL 20` dunda ke'a
  ##   .i lo jbovla cu selci'a ta'i lo cmale'u
  ##   .i lo glivla pe `CLL` stali to lo seljdi pe `#859` toi
  case stage
  of RefusalText.Su: "SU"
  of RefusalText.Faho: "FAhO"
  of RefusalText.Selmaho: "selmaho"
  else: $stage


func spelled(refusal: Refusal): string =
  ## dunda lo tcita poi lo nu to'e curmi pe lo porsi be lo valsi cu se tcidu ta'i ke'a
  ##   .i le tcita cu selci'a ta'i lo tcita be lo velru'e
  case refusal
  of Refusal.Faho: "FAhO"
  of Refusal.Slinkuhi: "slinkuhi"
  else: $refusal


func byteStop(reading: ReadingMarked, at: int): int =
  ## dunda lo stuzi poi le gerna cu sisti bu'u ke'a sepi'o le pagbu poi `at` sinxa ke'a
  ##   .i le stuzi cu du lo stuzi poi le pagbu cu krasi bu'u ke'a
  ##   .i va'o lo nu `at` zvati lo fanmo kei le stuzi cu du lo ni le selci'a cu barda
  if at < reading.units.len: reading.occurrences[reading.units[at].words[0]].start
  else: reading.size


func toTreeNif(leaf: LeafSpeech): TreeNif =
  ## dunda lo jgena pe `NIF` poi pa pezli pe lo nu tavla cu se tcidu ta'i ke'a to `speech.nim` toi
  func initChance(name: string, percent: int): TreeNif =
    ## zbasu lo jgena poi vasru pa cumki
    TreeNif(
      kind: KindNif.Compound, text: name,
      children: @[TreeNif(kind: KindNif.Number, number: percent)],
    )

  result = TreeNif(kind: KindNif.Compound, text: $leaf.kind)
  for number in [leaf.start, leaf.finish]:
    result.children.add TreeNif(kind: KindNif.Number, number: number)
  result.children.add TreeNif(kind: KindNif.Literal, text: leaf.letters.replace('\'', 'h'))
  for time in [leaf.time_start, leaf.time_finish]:
    result.children.add TreeNif(kind: KindNif.Number, number: int(time))
  if leaf.stress.isSome: result.children.add initChance("basna", leaf.stress.get)
  for reason in leaf.reasons: result.children.add initChance(reason.name, reason.percent)


func toTreeNif(node: Node, top: int, reading: ReadingText | ReadingMarked): TreeNif =
  ## dunda lo jgena pe `NIF` poi lo jgena pe lo tricu cu se tcidu ta'i ke'a
  ##   .i va'o lo nu lo javni cu vasru pa javni po'o kei le fancu cu dunda le selvau ta'i lo pagbu
  ##       be lo porsi poi krasi bu'u `top`
  ##   .i lo javni poi fanmo lo porsi cu dunda lo tcita pe vo'a ge'u ce'o `top` ce'o lo jgena pe
  ##       vo'a
  ##   .i va'o lo nu le porsi cu selkra le javni poi fanmo le porsi kei `top` na seldu'a
  ##   .i lo genvla cu dunda lo klesi ce'o lo stuzi .e bo lo lerfu pe ro valsi
  ##
  ## ni'o lo srejge cu dunda `srera` ce'o lo stuzi poi le gerna cu sisti bu'u ke'a ku'o ce'o lo
  ##     cmene be lo javni be'o ce'o `nitcu` joi bo lo klesi ce'o lo jgena pe vo'a gi'e fanmo lo
  ##     porsi poi gapru le srejge
  ##   .i lo pagbu poi no genvla cu vasru ke'a dunda `rivbi` ce'o lo velru'e ce'o lo valsi pe vo'a
  ##   .i le velru'e po'u `Stream` se lidne lo nu to'e curmi pe lo porsi be lo valsi
  if node.is_terminal:
    template unit: untyped = reading.units[node.at]
      ## datcme lo pagbu pe le genvla
      ##   .i `let` zbasu lo fukpi be le pagbu va'o lo nu fanva fi `JavaScript`
    result = TreeNif(
      kind: KindNif.Compound, text: (if unit.is_read: $unit.terminal else: TAG_UNREAD)
    )
    if not unit.is_read:
      result.children.add TreeNif(kind: KindNif.Identifier, text: unit.refusal.spelled)
      if unit.refusal == RefusalText.Stream:
        let refusal = reading.occurrences[unit.words[0]].reading.refusal.spelled
        result.children.add TreeNif(kind: KindNif.Identifier, text: refusal)
    let quoted = unit.quotedAt(reading)
    for k in 0 ..< unit.words.len:
      template word: untyped = reading.occurrences[unit.words[k]]
        ## datcme lo valsi pe le pagbu
        ##   .i `let` zbasu lo fukpi be le valsi va'o lo nu fanva fi `JavaScript`
      result.children.add TreeNif(kind: KindNif.Number, number: word.start)
      result.children.add TreeNif(kind: KindNif.Number, number: word.finish)
      result.children.add TreeNif(
        kind: KindNif.Literal, text: if k == quoted: word.text else: word.letters
      )
      when reading is ReadingMarked:
        for n in reading.spanLeaves(unit.words[k]): result.children.add reading.leaves[n].toTreeNif
    return
  let is_chain = node.stop.isNone and node.children.len == 1 and
    not node.children[0].is_terminal and node.children[0].stop.isNone
  if is_chain: return node.children[0].toTreeNif(top, reading)
  let tag = node.rule.replace('-', '_')
  if node.stop.isSome:
    when reading is ReadingMarked:
      result = TreeNif(kind: KindNif.Compound, text: TAG_ERROR)
      result.children.add TreeNif(
        kind: KindNif.Number, number: reading.byteStop(node.stop.get.at)
      )
      result.children.add TreeNif(
        kind: KindNif.Number, number: reading.byteStop(node.stop.get.opened)
      )
      result.children.add TreeNif(kind: KindNif.Identifier, text: tag)
      var expects = TreeNif(kind: KindNif.Compound, text: TAG_EXPECTS)
      for rule in node.stop.get.wanted:
        expects.children.add TreeNif(kind: KindNif.Identifier, text: rule.replace('-', '_'))
      for terminal in node.stop.get.expected:
        expects.children.add TreeNif(kind: KindNif.Identifier, text: $terminal)
      result.children.add expects
    else:
      doAssert false, "le selci'a poi se tcidu cu bilga lo ka vasru no srejge"
  else:
    result = TreeNif(kind: KindNif.Compound, text: tag)
    if top != node.number: result.children.add TreeNif(kind: KindNif.Number, number: top)
  for k in 0 ..< node.children.len:
    let top_child = (if node.children[k].is_terminal: 0 else: node.children[k].number)
    result.children.add node.children[k].toTreeNif(top_child, reading)


func toModule*(reading: ReadingText | ReadingMarked): seq[TreeNif] =
  ## dunda lo selci'a poi lo selci'a be fi `NIF` be'o pe lo se tcidu cu se tcidu ta'i ke'a
  ##   .i lo namcu pe le tarmi cu krasi le selci'a
  ##   .i lo bangu cu se lidne le namcu
  ##   .i le tricu cu se lidne le bangu
  @[
    TreeNif(kind: KindNif.Compound, text: ".nif27"),
    TreeNif(
      kind: KindNif.Compound, text: ".lang",
      children: @[TreeNif(kind: KindNif.Literal, text: "cll-21.1")],
    ),
    reading.tree.toTreeNif(reading.tree.number, reading),
  ]



#[ ni'o ni'o ni'o lo nu rapli zbasu ]#

func toTerminals(reading: ReadingText | ReadingMarked): seq[TerminalNif] =
  ## dunda lo genvla poi lo se tcidu cu vasru ke'a
  ##   .i lo klesi cu lidne lo stuzi .e lo lerfu pe ro valsi
  ##   .i lo pagbu poi no genvla cu vasru ke'a dunda `rivbi` ce'o lo velru'e
  ##   .i le velru'e po'u `Stream` se lidne lo nu to'e curmi pe lo porsi be lo valsi
  for k in 0 ..< reading.units.len:
    template unit: untyped = reading.units[k]
      ## datcme le pagbu
      ##   .i `let` zbasu lo fukpi be le pagbu va'o lo nu fanva fi `JavaScript`
    var
      terminal = (if unit.is_read: $unit.terminal else: TAG_UNREAD & " " & unit.refusal.spelled)
      words: seq[WordNif]
    if not unit.is_read and unit.refusal == RefusalText.Stream:
      terminal.add " " & reading.occurrences[unit.words[0]].reading.refusal.spelled
    for m in 0 ..< unit.words.len:
      template word: untyped = reading.occurrences[unit.words[m]]
        ## datcme lo valsi pe le pagbu
        ##   .i `let` zbasu lo fukpi be le valsi va'o lo nu fanva fi `JavaScript`
      var leaves: seq[LeafSpeech]
      when reading is ReadingMarked:
        for n in reading.spanLeaves(unit.words[m]): leaves.add reading.leaves[n]
      words.add (word.start, word.finish, word.text, leaves)
    result.add (terminal: terminal, words: words)


func isSame(a, b: Node, reading: ReadingText | ReadingMarked): bool =
  ## jdice lo du'u lo tricu po'u `a` pe lo se tcidu .e lo tricu po'u `b` poi selrapyzba cu vasru lo
  ##     mi'ujva .e lo mitna'u .e lo mitygenvla ta'i lo mitpoi
  ##   .i ji'a jdice lo du'u le re tricu cu vasru lo mitstu poi le gerna cu sisti bu'u ke'a
  ##   .i `b` vasru le stuzi ta'i lo stuzi pe le selci'a
  if a.is_terminal != b.is_terminal: return false
  if a.is_terminal: return a.at == b.at
  if a.rule != b.rule or a.number != b.number or a.children.len != b.children.len: return false
  if a.stop.isSome != b.stop.isSome: return false
  if a.stop.isSome:
    when reading is ReadingMarked:
      if reading.byteStop(a.stop.get.at) != b.stop.get.at: return false
      if a.stop.get.expected.mapIt(int(it)) != b.stop.get.expected.mapIt(int(it)): return false
    else: return false
  for k in 0 ..< a.children.len:
    if not a.children[k].isSame(b.children[k], reading): return false
  true


func addLeaves(node: Node, leaves: var seq[int]) =
  ## jmina lo namcu pe ro pezli poi le jgena cu vasru ke'a ku'o `leaves` ta'i lo porsi pe le tricu
  if node.is_terminal:
    leaves.add node.at
    return
  for k in 0 ..< node.children.len: node.children[k].addLeaves(leaves)


func isCovering*(marked: ReadingMarked, text: string): bool =
  ## jdice lo du'u ro stuzi pe ro valsi pe le selci'a cu zvati pa pezli pe le tricu
  ##   .i ji'a jdice lo du'u lo porsi be lo pezli cu mintu lo porsi be le selci'a ja'i lo pamoi
  ##       stuzi pe ro pezli
  ##   .i ji'a jdice lo du'u ro stuzi poi no pezli cu vasru ke'a du lo sinxa poi zvati lo jbini be
  ##       lo valsi .a lo lerfu po'u slaka bu poi zvati lo jbini be re valsi pe pa se ciska valsi to
  ##       `CLL 3.3` toi
  ##
  ## ni'o lo pezli poi vasru no stuzi cu sinxa lo valsi poi lo jdini sinxa cu sinxa ke'a
  ##   .i se ki'u bo le pamoi stuzi pe le pezli poi se lidne cu ka'e mintu le pamoi stuzi pe le
  ##       pezli
  ##   .i ji'a ro stuzi pe lo jdini sinxa pe `SIGNS_CURRENCY` poi pencu lo namcu cu ka'e zvati no
  ##       pezli
  var
    counts = newSeq[int](text.len)  # lo klani be lo pezli poi vasru lo stuzi
    last = -1  # lo pamoi stuzi pe lo pezli poi lidne
    is_last_empty = false  # lo du'u xu kau le pezli poi lidne cu vasru no stuzi
    leaves: seq[int]
  marked.tree.addLeaves(leaves)
  for u in leaves:
    template unit: untyped = marked.units[u]
      ## datcme le pagbu
      ##   .i `let` zbasu lo fukpi be le pagbu
    let
      first = marked.occurrences[unit.words[0]].start
      is_empty =
        unit.words.allIt(marked.occurrences[it].start == marked.occurrences[it].finish)
    if first < last or (first == last and not is_last_empty): return false
    (last, is_last_empty) = (first, is_empty)
    for w in unit.words:
      template word: untyped = marked.occurrences[w]
        ## datcme le valsi
        ##   .i `let` zbasu lo fukpi be le valsi
      if word.start > word.finish or word.finish > text.len: return false  # lo kutselsitna
      for b in word.start ..< word.finish: inc counts[b]
  var b = 0
  while b < text.len:
    if counts[b] > 1: return false
    if counts[b] == 0 and text[b] notin MARKS_BOUNDARY and text[b] != ',':
      # lo jdini sinxa poi pencu lo lerfu .a lo sinxa pe lo namcu cu zvati no pezli
      let signs = SIGNS_CURRENCY.filterIt(text.continuesWith(it, b))
      if signs.len == 0: return false
      let
        after = b + signs[0].len  # le stuzi poi se lidne le jdini sinxa
        is_after = b > 0 and (text[b - 1] in Digits or
          SIGNS_NUMBER.anyIt(b >= it.len and text.continuesWith(it, b - it.len)))
        # zoi gy. % .gy. cu krasi no namcu
        is_before = after < text.len and (text[after] in Digits or
          SIGNS_NUMBER.anyIt(it != "%" and text.continuesWith(it, after)))
      if not is_after and not is_before: return false
      for s in b ..< b + signs[0].len:
        if counts[s] != 0: return false
      b += signs[0].len
      continue
    inc b
  true


func isReadBack*(reading: ReadingText | ReadingMarked): bool =
  ## jdice lo du'u lo selci'a be fi `NIF` be'o pe lo se tcidu cu mapti lo seldu'a be le morna be le
  ##     tarmi
  ##   .i ji'a jdice lo du'u lo nu tcidu le selci'a cu rapyzba le multricu .e ro genvla pe le se
  ##       tcidu
  ##   .i ro le re cipra cu cipra le vi flalu
  var module: seq[TreeNif]
  try: module = reading.toNif.readModule.nested
  except ValueError: return false
  if module != reading.toModule: return false
  var terminals: seq[TerminalNif]
  let tree = module[^1].toTree(terminals)
  reading.tree.isSame(tree, reading) and terminals == reading.toTerminals
