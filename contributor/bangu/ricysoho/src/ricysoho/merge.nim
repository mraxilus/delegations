## jmina lo pagbu be lo selci'a ja'i lo selci'a be fi `NIF` be'o pe le pagbu
##   .i lo jalge cu du lo selci'a be fi `NIF` be'o poi lo nu tcidu le mulselci'a cu dunda ke'a
##   .i se ki'u bo lo samtci poi ponse lo selci'a be fi `NIF` po'o ku'o mu'u lo papri .a lo cikre cu
##       dunda lo tricu pe lo nu tcidu le mulno se ciska to `D1 b` pe `#859` toi
##   .i va'o lo nu lo srera cu stali cu jmina ro porsi be lo pagbu poi sruri le srera ku'o gi'e to'e
##       curmi no srera to lo seljdi poi se lidne `D1 b` bu'u `#859` toi
##
##   |--------------|----------------------------------------------------------------|
##   | lo cmene     | lo smuni                                                       |
##   |--------------|----------------------------------------------------------------|
##   | `toTerminal` | lo klesi be lo genvla be'o poi selraptcidu fi lo cmene be ke'a |
##   | `toTree`     | lo jgena pe lo tricu poi selrapyzba fi lo jgena pe `NIF`       |
##   |              | .i ji'a lo genvla poi le jgena cu vasru ke'a                   |
##   | `MergeNif`   | lo selci'a be fi `NIF` be'o pe lo tricu                        |
##   |              | .i lo nu jmina cu dunda le tricu                               |
##   |              | .i ja lo selci'a be fi `NIF` cu se to'e curmi                  |
##   |              | .i le selci'a na se tcidu                                      |
##   | `mergeParts` | lo selci'a be fi `NIF` be'o pe lo tricu                        |
##   |              | .i lo nu tcidu le mulselci'a cu dunda le tricu                 |
##   |              | .i lo krasi cu du lo selci'a be fi `NIF` be'o pe lo pagbu      |
##   |--------------|----------------------------------------------------------------|
##
## ni'o lo pagbu be le selci'a cu du ro jgena poi zvati lo selci'a be fi `NIF` gi'e se lidne lo
##     minde
##   .i `toNifParts` ciska le jgena
##   .i lo mivyselci'a cu dunda le jgena ba lo nu ro pagbu cu se benji to `live.nim` toi
##
## ni'o lo nu rapyzba cu cpacu lo namcu pe ro javni poi selcme ku'o lo cmene be le javni to
##     `numberRule` toi gi'e cpacu ro javni poi zvati lo jbini be le re fanmo be lo porsi ku'o
##     `numberNext`
##   .i pa cmalu cartu cu dunda pa namcu secau lo nu zbasu pa selci'a
##   .i se to'e cuxna fa `LUT_CHAIN_BY_ENDS` ne'i lo nu pilno
##   .i ki'u bo `JavaScript` cu cpacu pa porsi `Table` ta'i lo nu pilno `BigInt` gi'e masno
##   .i `-` basti ro `_` pe lo tcita
##   .i `'` basti ro `h` pe lo valsi
##   .i ku'i lo selci'a poi zo zoi sitna ke'a ku'o .e lo selci'avla poi le porsi be lo valsi cu to'e
##       curmi ke'a stali
##   .i lo srejge cu ponse lo stuzi poi le gerna cu sisti bu'u ke'a ku'o ta'i lo stuzi pe vo'a to
##       `nif.nim` toi
##
## ni'o va'o lo nu lo jgena cu ponse lo tarmi poi le ciska na ciska ke'a kei le nu rapyzba cu renro
##     `ValueError`
##   .i lo nu jmina cu to'e curmi le selci'a gi'e cusku lo namcu pe le jgena
##
## ni'o lo nu jmina cu vimcu lo pagbu ta'i lo nu tcidu le mulno se ciska to `CLL 19.13` .e
##     `CLL 19.15` toi
##   .i le nu jmina cu vimcu ro pagbu poi se tcita `Erasure`
##   .i le pagbu cu ka'e zvati ro stuzi
##   .i le nu jmina cu vimcu zo fa'o poi fanmo le selci'a ku'o .e ro selci'avla poi se lidne zo fa'o
##       ku'o .e ro jgena poi zvati lo genja gi'e lidne zo su poi romoi
##   .i zo su poi romoi cu zvati lo genja po'o
##
## ni'o ku'i lo pagbu poi zvati le jgena gi'e rinka lo nu lo nu tcidu le mulselci'a cu to'e curmi le
##     selci'a cu stali bu'u lo krasi be lo selja'o be lo nu jmina
##   .i le pagbu cu du lo pagbu poi le porsi be lo valsi cu to'e curmi ke'a ku'o .a zo si .a zo sa
##       poi vimcu no da ku'o .a zo lo'u poi no zo le'u fanmo ke'a
##   .i ki'u bo ja'i `CLL 19.16` le genturfa'i cu tcidu le pagbu pu lo nu zo su vimcu
##   .i lo pagbu poi vasru zo lo'u po'o jarco lo du'u xu kau zo le'u se lidne le pagbu gi'e se sitna
##       no zo zo gi'e selvau no genvla pe `ZOI` to `CLL 19.9` .e `CLL 19.10` toi
##
## ni'o ro porsi be lo pagbu poi lamji gi'e se lidne zo su poi romoi ku'o gi'e vasru no srejge cu se
##     jmina fo pa tricu ta'i lo nu tcidu lo mulselci'a pe le porsi
##   .i `assembleText` zbasu le tricu lo tricu pe ro pagbu
##   .i va'o lo drata le gerna cu tcidu ro genvla pe le porsi ca pa nu tcidu
##   .i va'o lo nu le gerna cu sisti kei pa srejge cu vasru lo tricu pe ro pagbu ta'i lo nu le se
##       tcidu poi sinxa ro srera ca lo nu tcidu le mulselci'a cu dunda le tricu to
##       `readGrammarMarked` toi
##
## ni'o ro pagbu poi su'o velru'e cu to'e curmi ke'a zvati lo jgena poi traji lo ka dizlo kei gi'e
##     vasru lo pagbu poi se tcidu gi'e sruri le se to'e curmi ku'o ku'o ta'i lo nu le se tcidu poi
##     sinxa ro srera ca lo nu tcidu le mulselci'a cu punji le se to'e curmi to `placeRefused` pe
##     `prose.nim` toi
##   .i se ki'u bo le se to'e curmi cu fendi no porsi
##
## ni'o lo pagbu poi vasru pa srejge pe le gerna cu stali gi'e na cenba gi'e zvati lo jbini be lo
##     porsi
##   .i le se tcidu poi sinxa ro srera ca lo nu tcidu le mulselci'a cu ralte ro le pagbu ta'i lo nu
##       sepli kei ne'i pa srejge
##   .i se ki'u bo le gerna cu dunda no stuzi pe le tricu le pagbu
##   .i se ki'u bo va'o lo nu no srera cu stali kei lo nu jmina cu dunda lo selci'a be fi `NIF` be'o
##       poi mintu le selci'a be `readText` be'o fi ro lerfu to `is_whole` toi
##   .i va'o lo nu lo srera cu stali kei le nu jmina cu dunda lo tricu pe ro porsi ta'i lo nu tcidu
##       le mulselci'a pe le porsi to `test_merge.nim` toi
##
## ni'o jdima fa lo nu lo temci be lo nu rapyzba .e lo nu jmina cu zenba ca lo nu lo selci'a be fi
##     `NIF` cu zenba lo ka clani
##   .i le gerna cu tcidu ro genvla pe pa porsi ca pa nu tcidu va'o lo nu le javni pe le so'i nu
##       tcidu cu spofu kei po'o
##   .i lo nu jmina cu rapli ja'i lo namcu pe lo jgena
##   .i ki'u bo `items` .e lo nu cmene lo jgena cu zbasu lo fukpi be le jgena va'o lo nu fanva fi
##       `JavaScript`

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, tables]

import ./[dictionary, grammar, nif, nif_read, prose, selmaho, speech, tanru]
from ./grammar {.all.} import LUT_RULE_BY_NUMBER, assembleText, isBroken, take
from ./nif_read {.all.} import isEscaped, letters, toSumti
from ./speech {.all.} import isLeaf, toLeaf


type  # lo klesi pe lo nu jmina lo pagbu
  MergeNif* = object
    ## lo jalge be lo nu jmina lo pagbu
    ##   .i le jalge cu du lo selci'a be fi `NIF` be'o pe lo tricu ge'u .a lo nu to'e curmi lo
    ##       selci'a be fi `NIF`
    case is_merged*: bool
    of true:
      nif*: string
        ## lo selci'a be fi `NIF` be'o pe lo nu jmina
        ##   .i ro pagbu poi lidne zo su poi romoi ku'o gi'e rinka lo nu lo nu tcidu le mulselci'a
        ##       cu to'e curmi le selci'a cu lidne ro datyjge
        ##   .i le datyjge cu du lo tricu pe ro porsi be lo pagbu poi vasru no srejge ge'u .e ro
        ##       pagbu poi vasru pa srejge ku'o gi'e porsi ta'i le selci'a
        ##   .i ro jgena cu zvati lo linji pe vo'a
      is_whole*: bool
        ## le selci'a cu vasru pa tricu .e no srejge .e no pagbu poi se to'e curmi ku'o gi'e du lo
        ##     selci'a be `readText`
    of false:
      part*: Option[int]
        ## lo namcu pe lo jgena poi se to'e curmi
        ##   .i li 0 cu krasi lo nu kancu lo jgena poi se lidne lo minde
        ##   .i va'o lo nu le selci'a na se tcidu kei le datnypau cu kunti
      reason*: string  ## lo seltcu be le selci'a be fi `NIF`


const  # lo selma'o .e lo minde pe lo nu jmina
  DIRECTIVES = 2
    ## lo klani be lo minde poi krasi lo selci'a be fi `NIF`
    ##   .i le minde cu cusku lo namcu pe le tarmi .e lo bangu to `HEADER` toi
  ERASERS = {Selmaho.Si, Selmaho.Sa}
    ## lo selma'o be lo cmavo poi vimcu lo valsi poi lidne le cmavo to `CLL 19.13` toi
  QUOTERS = {Selmaho.Zo, Selmaho.Zoi}
    ## lo selma'o be lo cmavo poi sitna lo valsi poi se lidne le cmavo
    ##   .i ji'a lo selma'o be lo genvla poi vasru lo valsi poi le genvla cu sitna ke'a
    ##   .i zo le'u poi pa le re klesi cu vasru ke'a fanmo no zo lo'u to `CLL 19.9` .e `CLL 19.10`
    ##       toi
  NUMBER_RULE_MOST = LUT_RULE_BY_NUMBER.high  ## le namcu poi traji be lo javni
  SLOTS_RULE = 512
    ## lo ni le cartu be lo cmene cu ponse lo stuzi
    ##   .i 88 javni cu ponse pa cmene
    ##   .i se ki'u bo pa nu sisku cu catlu su'e 5 stuzi de'i `2026-12-28`
  SLOTS_ENDS = 2048
    ## lo ni le cartu be lo porsi cu ponse lo stuzi
    ##   .i 591 porsi cu zasti
    ##   .i se ki'u bo pa nu sisku cu catlu su'e 7 stuzi de'i `2026-12-28`



func toTerminal*(name: string): Terminal =
  ## raptcidu lo klesi be lo genvla be'o fi lo cmene be le klesi mu'u `KOhA` .a `BRIVLA`
  ##   .i va'o lo nu le cmene cu cmene no klesi kei renro `ValueError`
  if name == $TERMINAL_BRIVLA: return TERMINAL_BRIVLA
  if name == $TERMINAL_CMENE: return TERMINAL_CMENE
  let named = name.toSelmaho
  if named.isNone:
    raise newException(
      ValueError, "le cmene po'u " & name.toSumti & " cu cmene no klesi be lo genvla"
    )
  named.get.toTerminal



#[ ni'o ni'o ni'o lo cartu be lo javni ]#

func slotRule(name: openArray[char]): int =
  ## dunda lo stuzi poi le nu sisku pa javni cu cfari bu'u ke'a
  ##   .i ci lerfu .e le ni le cmene cu clani cu fendi so'a javni
  ##   .i `NIF` ciska `_` ta'i lo nu basti `-`
  ##   .i ro pilji cu selcu'a fi lo nu cipra ro namcu poi mleca li 16
  func number(letter: char): int = (if letter == '_': ord('-') else: ord(letter))
    ## dunda le namcu be pa lerfu
  (name.len + 3 * number(name[0]) + 13 * number(name[^1]) + 14 * number(name[name.len div 2])) mod
    SLOTS_RULE


func slotEnds(top, last: int): int = (799 * top + last) mod SLOTS_ENDS
  ## dunda lo stuzi poi le nu sisku pa porsi cu cfari bu'u ke'a
  ##   .i le pilji cu selcu'a fi lo nu cipra ro namcu poi mleca li 2048


func constructSlotsRule(): array[SLOTS_RULE, int16] {.compileTime.} =
  ## zbasu le cartu poi `numberRule` cu tcidu ke'a
  for number in 0 .. LUT_RULE_BY_NUMBER.high:
    if LUT_RULE_BY_NUMBER[number].len == 0: continue
    var at = slotRule(LUT_RULE_BY_NUMBER[number])
    while result[at] != 0: at = (at + 1) mod SLOTS_RULE
    result[at] = int16(number + 1)


func constructSlotsEnds(): array[SLOTS_ENDS, int32] {.compileTime.} =
  ## zbasu le cartu be lo re fanmo be ro porsi be'o poi `numberNext` cu tcidu ke'a
  for ends in LUT_CHAIN_BY_ENDS.keys:
    var at = slotEnds(ends[0], ends[1])
    while result[at] != 0: at = (at + 1) mod SLOTS_ENDS
    result[at] = int32(ends[0] * (NUMBER_RULE_MOST + 1) + ends[1] + 1)


const
  LUT_NUMBER_BY_SLOT = constructSlotsRule()
    ## lo namcu be pa javni be'o poi li 1 se jmina ke'a
    ##   .i li 0 cu sinxa lo kunti
  LUT_ENDS_BY_SLOT = constructSlotsEnds()
    ## lo re fanmo be pa porsi ta'i pa namcu
    ##   .i li 0 cu sinxa lo kunti


func constructSlotsNext(): array[SLOTS_ENDS, int16] {.compileTime.} =
  ## zbasu le cartu be lo remoi javni be ro porsi ta'i le porsi be `LUT_ENDS_BY_SLOT`
  for at in 0 ..< SLOTS_ENDS:
    if LUT_ENDS_BY_SLOT[at] == 0: continue
    let
      ends = int(LUT_ENDS_BY_SLOT[at]) - 1
      key = (ends div (NUMBER_RULE_MOST + 1), ends mod (NUMBER_RULE_MOST + 1))
    result[at] = int16(LUT_CHAIN_BY_ENDS[key][1].number)


const LUT_NEXT_BY_SLOT = constructSlotsNext()
  ## lo remoi javni be ro porsi
  ##   .i re cartu cu zasti ki'u lo nu `JavaScript` cu zbasu za'u re'u pa stodi remei ca ro nu tcidu


func numberRule(name: openArray[char]): Option[int] =
  ## dunda lo namcu be le javni poi se cmene `name`
  ##   .i `_` .e `-` mintu
  ##   .i no da va'o lo nu no javni cu se cmene
  if name.len == 0: return
  var at = name.slotRule
  while LUT_NUMBER_BY_SLOT[at] != 0:
    let number = int(LUT_NUMBER_BY_SLOT[at]) - 1
    template named: untyped = LUT_RULE_BY_NUMBER[number]
      ## datcme le cmene poi se karbi
    if named.len == name.len:
      var n = 0
      while n < name.len and (name[n] == named[n] or (name[n] == '_' and named[n] == '-')): inc n
      if n == name.len: return some(number)
    at = (at + 1) mod SLOTS_RULE


func slotChain(top, last: int): int =
  ## dunda lo stuzi pe lo porsi poi le re namcu cu fanmo ke'a
  ##   .i va'o lo nu no porsi cu se fanmo le re namcu kei le stuzi cu kunti
  let ends = int32(top * (NUMBER_RULE_MOST + 1) + last + 1)
  result = slotEnds(top, last)
  while LUT_ENDS_BY_SLOT[result] != 0 and LUT_ENDS_BY_SLOT[result] != ends:
    result = (result + 1) mod SLOTS_ENDS


func isChain(top, last: int): bool =
  ## jdice lo du'u xu kau pa porsi cu se fanmo le re namcu
  ##   .i `top` cu ka'e du ro namcu ki'u lo nu `NIF` dunda ke'a
  top in 0 .. NUMBER_RULE_MOST and LUT_ENDS_BY_SLOT[slotChain(top, last)] != 0


func numberNext(top, last: int): int =
  ## dunda lo namcu be le remoi javni be le porsi poi le re namcu cu fanmo ke'a
  ##   .i `isChain` cu bilga lo ka pu cipra le re namcu
  ##   .i se to'e cuxna fa `Option` noi ro nu dunda ke'a cu fukpi ne'i `JavaScript`
  ##   .i pa porsi secau le pamoi javni be ri cu porsi ji'a
  ##   .i se ki'u bo lo nu rapli cu dunda le mulno porsi to `test_merge.nim` toi
  let at = slotChain(top, last)
  doAssert LUT_ENDS_BY_SLOT[at] != 0, "pa porsi cu bilga lo ka se fanmo le re namcu"
  int(LUT_NEXT_BY_SLOT[at])



#[ ni'o ni'o ni'o lo nu rapyzba lo tricu ]#

func isTerminal(module: ModuleNif, k: int): bool =
  ## jdice lo du'u xu kau lo jgena pe `NIF` cu genvla gi'a du lo pagbu poi no genvla cu vasru ke'a
  ##   .i ro le re klesi cu vasru lo lerpoi pe lo valsi
  ##   .i lo pezli pe lo nu tavla cu na genvla to `speech.nim` toi
  for child in module.children(k):
    if module.nodes[child].kind == KindNif.Literal: return not module.isLeaf(k)
  false


func isUnit(module: ModuleNif, k: int, stage: string): bool =
  ## jdice lo du'u lo jgena pe `NIF` du lo pagbu poi no genvla cu vasru ke'a zi'e poi se tcita
  ##     `stage`
  module.nodes[k].kind == KindNif.Compound and module.isNamed(k, TAG_UNREAD) and
    module.nodes[k].next > k + 1 and module.nodes[k+1].kind == KindNif.Identifier and
    module.isNamed(k + 1, stage)


func isDropped(module: ModuleNif, k: int): bool =
  ## jdice lo du'u le jgena cu du lo pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a
  ##   .i le pagbu cu vasru lo valsi poi lo nu vimcu cu vimcu ke'a ku'o .e lo cmavo poi vimcu le
  ##       valsi
  ##   .i ja le pagbu cu vasru zo fa'o poi fanmo le selci'a
  ##   .i ja le pagbu cu vasru lo selci'avla poi se lidne zo fa'o
  const
    erasure = RefusalText.Erasure.spelling
    faho = RefusalText.Faho.spelling
    stream = RefusalText.Stream.spelling
    faho_refused = Refusal.Faho.spelling
  if module.nodes[k].kind != KindNif.Compound or not module.isNamed(k, TAG_UNREAD): return false
  if module.isUnit(k, erasure) or module.isUnit(k, faho): return true
  let second = (if module.isUnit(k, stream): int(module.nodes[k+1].next) else: k)
  second > k and second < module.nodes[k].next and module.isNamed(second, faho_refused)


iterator held(module: ModuleNif, k: int, is_dropping: bool): int =
  ## le stuna'u be ro jgena poi pa jgena cu vasru ke'a
  ##   .i va'o lo nu `is_dropping` cu jetnu kei no pagbu poi `isDropped` cu curmi ke'a cu cmima
  for child in module.children(k):
    if not (is_dropping and module.isDropped(child)): yield child


func numberRule(module: ModuleNif, k: int): Option[int] =
  ## dunda lo namcu be le javni poi pa jgena cu se tcita le cmene be ke'a
  if module.isEscaped(k): module.text(k).numberRule else: module.letters(k).numberRule


template refuse(module: ModuleNif, k: int, shape: string) =
  ## to'e curmi lo jgena poi claxu `shape`
  raise newException(
    ValueError, "le jgena poi se tcita " & module.text(k).toSumti & " cu nitcu " & shape
  )


func addTerminal(module: ModuleNif, k: int, terminals: var seq[TerminalNif]) =
  ## jmina pa genvla pe lo jgena pe `NIF`
  ##   .i lo klesi .e lo valsi cu se ciska le stuzi be vo'a ne'i `terminals`
  ##   .i ki'u bo lo nu jmina pa tarmi poi pu mulno cu fukpi ro valsi be ri ne'i `JavaScript`
  ##   .i va'o lo nu renro kei `terminals` cu selfa'o lo genvla poi na mulno
  ##
  ## ni'o `'` basti ro `h` pe lo valsi
  ##   .i ku'i lo cimoi lerpoi pe `ZOI` stali
  ##   .i ro valsi cu ralte lo pezli pe lo nu tavla
  const words_needed = "lo re mulna'u .e lo lerpoi vu'o pe ro valsi"
  terminals.add (terminal: module.text(k), words: newSeq[WordNif]())
  template terminal: untyped = terminals[terminals.high].terminal
    ## datcme le klesi pe le genvla
  template words: untyped = terminals[terminals.high].words
    ## datcme le valsi pe le genvla
  var start, finish, count = 0  # le re stuzi be pa valsi .e le te kancu be ri
  for part in module.children(k):
    case module.nodes[part].kind
    of KindNif.Identifier:
      if words.len > 0 or count > 0: module.refuse(k, words_needed)
      terminal.add ' '
      terminal.add module.text(part)
    of KindNif.Number:
      (start, finish) = (finish, module.nodes[part].number)
      inc count
    of KindNif.Literal:
      if count != 2: module.refuse(k, words_needed)
      words.add (start, finish, module.text(part), newSeq[LeafSpeech]())
      count = 0
    of KindNif.Compound:
      if words.len == 0 or count > 0 or not module.isLeaf(part): module.refuse(k, words_needed)
      words[words.high].leaves.add module.toLeaf(part)
  if words.len == 0 or count > 0: module.refuse(k, words_needed)

  # basti `h`
  #   .i `h` stali va'o lo nu le genvla cu se to'e curmi .a lo nu `ZOI` sitna le valsi
  if terminal.startsWith(TAG_UNREAD & " " & RefusalText.Stream.spelling): return
  let quoted =
    if module.isNamed(k, $Selmaho.Zoi): some(words.mapIt(it.letters).indexQuoted)
    else: none(int)
  for w in 0 ..< words.len:
    if quoted == some(w): continue
    for n in 0 ..< words[w].letters.len:
      if words[w].letters[n] == 'h': words[w].letters[n] = '\''


func rebuild(
  module: ModuleNif; k: int; is_dropping: bool; tree: var Node; terminals: var seq[TerminalNif]
)


func addChain(
    module: ModuleNif; k, first, top, last: int; is_dropping: bool; tree: var Node;
    terminals: var seq[TerminalNif]
) =
  ## ciska ro javni be pa porsi fi le bartu fo le nenri .e ro panzi be le romoi
  ##   .i ro panzi poi lidne `first` cu selvi'u
  ##   .i `tree` cu cnino gi'e na genvla
  ##   .i se ki'u bo ro datnypau cu se ciska pa roi secau lo nu fukpi pa mulno jgena
  ##
  ## ni'o pa fancu cu ciska le javni .e le panzi
  ##   .i se to'e cuxna fa lo nu lo drata fancu cu ciska le panzi
  ##   .i ki'u bo ro nu klama pa jgena cu bilga lo ka so'u da pilno le sorcu be lo fancu to
  ##       `test_depth.nim` toi
  doAssert not tree.is_terminal, "lo cnino jgena cu bilga lo ka na genvla"
  tree.number = top
  if top != last:
    tree.children.setLen(1)
    module.addChain(
      k, first, numberNext(top, last), last, is_dropping, tree.children[0], terminals
    )
    return
  var count = 0
  for part in module.held(k, is_dropping):
    inc count
    if count <= first: continue
    if module.isTerminal(part):
      module.addTerminal(part, terminals)
      tree.children.add Node(is_terminal: true, at: terminals.high)
      continue
    tree.children.add Node(is_terminal: false)
    module.rebuild(part, is_dropping, tree.children[tree.children.high], terminals)


func rebuild(
    module: ModuleNif; k: int; is_dropping: bool; tree: var Node; terminals: var seq[TerminalNif]
) =
  ## rapyzba lo jgena pe lo tricu lo jgena poi pagbu lo selci'a be fi `NIF` be'o gi'e na genvla
  ##   .i le fancu cu cpacu lo namcu pe lo javni poi selcme ku'o lo cmene be le javni gi'e cpacu ro
  ##       porsi le re fanmo be le porsi sepi'o `numberNext`
  ##   .i le re fanmo cu du lo namcu pe lo javni poi krasi le porsi ku'o .e lo cmene be lo javni poi
  ##       fanmo le porsi
  ##   .i `-` basti ro `_` pe lo tcita
  ##   .i `is_dropping` cu vimcu ro pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a
  ##
  ## ni'o lo srejge cu ponse lo stuzi poi le gerna cu sisti bu'u ke'a ku'o ta'i lo stuzi pe vo'a
  ##   .i lo pagbu poi se tcita `rivbi` jmina `rivbi` .e lo cmene pe vo'a
  ##   .i va'o lo nu le velru'e cu du `Stream` kei lo lerfu cu stali
  ##   .i va'o lo nu le jgena cu vasru no tarmi poi `nif.nim` ciska ke'a kei renro `ValueError`
  ##
  ## ni'o ro jgena cu se ciska pa roi le stuzi be vo'a ne'i le mulno po'u `tree`
  ##   .i ki'u bo lo nu dunda pa jgena le mamta cu fukpi ro panzi be ri ne'i `JavaScript`
  ##   .i le temci be la'e di'u cu pilji le ni le tricu cu condi
  ##
  ## ni'o no fancu poi nenri le vi fancu cu pilno lo datni be le vi fancu
  ##   .i ki'u bo `C` cu fukpi ro datni poi pa nenri fancu cu pilno ke'a
  ##   .i lo nu fukpi le jgena bu'u ro jgena cu pu zenba le temci ja'i le ni le tricu cu condi
  template node(at: int): untyped = module.nodes[at]
    ## datcme pa jgena

  const rule_needed = "lo cmene be pa javni pe `CLL 21.1`"

  if node(k).kind != KindNif.Compound:
    raise newException(ValueError, "pa jgena pe le selci'a be fi `NIF` cu nitcu lo tcita")
  if module.isNamed(k, TAG_ERROR):
    var parts: seq[int]
    for part in module.held(k, is_dropping): parts.add part
    let is_error = parts.len > 3 and node(parts[0]).kind == KindNif.Number and
      node(parts[1]).kind == KindNif.Number and node(parts[2]).kind == KindNif.Identifier and
      node(parts[3]).kind == KindNif.Compound and module.isNamed(parts[3], TAG_EXPECTS)
    if not is_error:
      module.refuse(k,
        "lo stuzi poi le gerna cu sisti bu'u ke'a ku'o .e lo stuzi poi le javni poi ca'o kalri " &
          "cu krasi bu'u ke'a ku'o .e lo javni .e lo genvla poi le gerna cu nitcu ke'a bu'u le " &
          "stuzi")
    let number = module.numberRule(parts[2])
    if number.isNone: module.refuse(k, rule_needed)
    var
      expected: seq[Terminal]
      wanted: seq[string]
    for part in module.children(parts[3]):
      let tag = module.text(part)
      if tag.len > 0 and tag[0] in {'a'..'z'}:
        let named = tag.numberRule
        if named.isNone: module.refuse(k, rule_needed)
        wanted.add LUT_RULE_BY_NUMBER[named.get]
      else: expected.add tag.toTerminal
    tree = Node(
      is_terminal: false, number: number.get,
      stop: some(Stop(
        at: node(parts[0]).number, opened: node(parts[1]).number, expected: expected,
        wanted: wanted,
      )),
    )
    module.addChain(k, 4, number.get, number.get, is_dropping, tree, terminals)
    return
  let number = module.numberRule(k)
  if number.isNone: module.refuse(k, rule_needed)
  var
    count = 0  # le te kancu be lo mulna'u poi krasi le jgena
    top = number.get  # le namcu be le javni poi krasi le porsi
  for part in module.held(k, is_dropping):
    if node(part).kind != KindNif.Number: break
    top = node(part).number
    inc count
  if count > 1: module.refuse(k, "su'e pa mulna'u po'u lo namcu pe le javni poi krasi le porsi")
  if count == 1 and not isChain(top, number.get):
    module.refuse(k, "re fanmo be pa porsi pe `CLL 21.1`")
  module.addChain(k, count, top, number.get, is_dropping, tree, terminals)


func rebuildRoot(
    module: ModuleNif; k: int; is_dropping: bool; tree: var Node; terminals: var seq[TerminalNif]
) =
  ## rapyzba lo jgena pe lo tricu lo jgena pe `NIF`
  ##   .i lo jgena cu du lo genvla .a lo javni .a lo srejge
  ##   .i `addTerminal` .e `rebuild` cu skicu ro tarmi
  ##   .i ciska `tree`
  ##   .i ki'u bo ro fancu poi dunda lo se dunda be lo drata fancu cu fukpi le tricu ne'i
  ##       `JavaScript`
  if not module.isTerminal(k):
    module.rebuild(k, is_dropping, tree, terminals)
    return
  module.addTerminal(k, terminals)
  tree = Node(is_terminal: true, at: terminals.high)


func toTree*(module: ModuleNif, k: int, terminals: var seq[TerminalNif]): Node =
  ## rapyzba lo jgena pe lo tricu lo jgena pe `NIF`
  ##   .i va'o lo nu le jgena cu vasru no tarmi poi `nif.nim` ciska ke'a kei renro `ValueError`
  ##   .i va'o la'e di'u `terminals` cu ka'e selfa'o lo genvla poi na mulno
  module.rebuildRoot(k, is_dropping = false, result, terminals)


func isCmavo(literal: string, selmahos: set[Selmaho]): bool =
  ## jdice lo du'u lo lerpoi pe `NIF` ciska lo cmavo be pa selma'o pe `selmahos`
  ##   .i `h` se tcidu ta'i `'`
  let named = literal.replace('h', '\'').selmaho
  named.isSome and named.get in selmahos


func isHoldingError(module: ModuleNif, k: int): bool =
  ## jdice lo du'u lo jgena pe `NIF` vasru pa srejge pe le gerna
  ##   .i lo ni le srejge cu dizlo cu na vajni
  ##   .i ki'u bo pa jgena cu ka'e vasru le mulselci'a .e ro srera be ri
  if module.nodes[k].kind != KindNif.Compound: return false
  if module.isNamed(k, TAG_ERROR): return true
  for child in module.children(k):
    if module.isHoldingError(child): return true
  false


func reach(module: ModuleNif, k: int): int =
  ## dunda lo stuzi poi se lidne lo romoi valsi poi lo jgena pe `NIF` vasru ke'a
  ##   .i lo ni le valsi cu dizlo cu na vajni
  ##   .i va'o lo nu le jgena cu vasru no valsi kei dunda li 0
  ##   .i lo denpa poi pezli lo valsi na se kancu
  if module.nodes[k].kind != KindNif.Compound: return 0
  var before = k
  for child in module.children(k):
    if module.nodes[child].kind == KindNif.Literal and module.nodes[before].kind == KindNif.Number:
      result = max(result, module.nodes[before].number)
    elif module.nodes[child].kind == KindNif.Compound and not module.isLeaf(child):
      result = max(result, module.reach(child))
    before = child


func isRefused(terminal: TerminalNif): bool =
  ## jdice lo du'u lo genvla poi `NIF` dunda ke'a du lo pagbu poi no genvla cu vasru ke'a
  ##   .i su'o velru'e cu to'e curmi le pagbu
  terminal.terminal.startsWith(TAG_UNREAD)


func mergedRun(
    trees: openArray[Node], span: Slice[int], terminals: openArray[TerminalNif], ending: int
): Node =
  ## jmina lo porsi be lo tricu poi selrapyzba fi lo pagbu poi vasru no srejge be'o fo pa tricu ta'i
  ##     lo nu le se tcidu poi sinxa ro srera ca lo nu tcidu le mulselci'a cu tcidu lo selci'a pe le
  ##     tricu
  ##   .i lo genvla pe le selci'a cu du `span`
  ##   .i le gerna cu tcidu lo genvla poi se tcidu
  ##   .i ro pagbu poi su'o velru'e cu to'e curmi ke'a zvati lo jgena poi traji lo ka dizlo kei gi'e
  ##       vasru lo pagbu poi se tcidu gi'e sruri le se to'e curmi to `placeRefused` pe `prose.nim`
  ##       toi
  ##
  ## ni'o va'o lo nu lo tricu pe lo pagbu cu zbasu no tricu kei le gerna cu tcidu ro genvla ca pa nu
  ##     tcidu
  ##   .i va'o lo nu le gerna cu sisti kei pa srejge cu vasru lo tricu pe ro pagbu to
  ##       `readGrammarMarked` toi
  ##   .i le gerna cu sisti bu'u lo stuzi poi lo genvla pe le nu sisti cu krasi bu'u ke'a ku'o .a
  ##       `ending`
  func indexed(node: Node, indexes: openArray[int], is_kept: openArray[bool]): Node =
    ## dunda lo fukpi be le jgena
    ##   .i ro pezli poi `is_kept` to'e curmi ke'a selvi'u
    ##   .i ro datpezli cu ponse lo namcu pe `indexes`
    if node.is_terminal: return Node(is_terminal: true, at: indexes[node.at])
    result = Node(is_terminal: false, number: node.number, stop: node.stop)
    for k in 0 ..< node.children.len:
      template child: untyped = node.children[k]
        ## datcme le jgena
        ##   .i `let` zbasu lo fukpi be le jgena va'o lo nu fanva fi `JavaScript`
      if not child.is_terminal or is_kept[child.at]:
        result.children.add child.indexed(indexes, is_kept)

  func placed(node: var Node, globals: openArray[int], terminals: openArray[TerminalNif],
      ending: int) =
    ## galfi lo namcu pe ro pezli pe le jgena lo namcu pe lo genvla ja'i `globals` gi'e dunda ro
    ##     stuzi poi le gerna cu sisti bu'u ke'a ku'o ta'i lo stuzi poi lo genvla pe le nu sisti cu
    ##     krasi bu'u ke'a
    ##   .i va'o lo nu le gerna cu sisti ba lo romoi gerna valsi kei dunda `ending`
    ##   .i `NIF` ciska le stuzi ta'i le mintu
    if node.is_terminal:
      node.at = globals[node.at]
      return
    if node.stop.isSome:
      let (at, opened) = (node.stop.get.at, node.stop.get.opened)
      node.stop.get.at =
        if at < globals.len: terminals[globals[at]].words[0].start else: ending
      node.stop.get.opened =
        if opened < globals.len: terminals[globals[opened]].words[0].start else: ending
    for k in 0 ..< node.children.len: node.children[k].placed(globals, terminals, ending)

  var
    reads = newSeq[bool](terminals.len)  # lo genvla pe le gerna ja'i lo namcu
    indexes = newSeq[int](terminals.len)  # lo namcu ne'i lo se tcidu ja'i lo namcu
    globals: seq[int]  # lo namcu pe ro genvla poi se tcidu ku'o ta'i lo porsi
    classes: seq[Terminal]
  for g in span:
    if terminals[g].isRefused: continue
    (reads[g], indexes[g]) = (true, globals.len)
    globals.add g
    classes.add terminals[g].terminal.toTerminal
  var parts: seq[Node]
  for k in 0 ..< trees.len:
    let is_unit = trees[k].is_terminal and not reads[trees[k].at]
    if not is_unit: parts.add trees[k].indexed(indexes, reads)
  if not classes.assembleText(parts, result):
    var marked = classes.readGrammarMarked
    result.take(marked)
  result.placed(globals, terminals, ending)
  result.placeRefused(reads, span)


func mergeParts*(nif: string): MergeNif =
  ## zbasu lo selci'a be fi `NIF` be'o pe lo tricu poi lo nu tcidu le mulselci'a cu dunda ke'a ge'u
  ##     lo selci'a be fi `NIF` be'o pe lo pagbu be le selci'a
  ##   .i `toNifParts` .e lo mivyselci'a cu dunda le selci'a pe le pagbu
  ##
  ## ni'o le fancu cu vimcu ro pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a ku'o .e
  ##     ro jgena poi zvati lo genja gi'e lidne zo su poi romoi
  ##   .i ku'i le fancu na vimcu lo pagbu poi rinka lo nu lo nu tcidu le mulselci'a cu to'e curmi le
  ##       selci'a
  ##   .i le fancu cu jmina ro porsi be lo pagbu poi vasru no srejge ku'o ta'i lo nu tcidu le
  ##       mulselci'a kei gi'e ralte ro pagbu poi vasru pa srejge ku'o gi'e na galfi le pagbu
  ##   .i lo pezli pe lo nu tavla cu selvi'u ca lo nu le pagbu poi vasru ke'a cu selvi'u
  func refused(part: Option[int], reason: string): MergeNif =
    MergeNif(is_merged: false, part: part, reason: reason)

  func addCloser(module: ModuleNif, k: int, closer: var Option[int], is_quoted_next: var bool) =
    ## klama fo ro valsi poi le jgena cu vasru ke'a ku'o ta'i lo porsi pe le selci'a
    ##   .i le fancu cu ralte ne'i `closer` lo stuzi poi zo le'u poi romoi gi'e ka'e fanmo zo lo'u
    ##       ta'i lo nu le porsi be lo valsi cu tcidu le selci'a cu krasi bu'u ke'a
    ##   .i no zo zo poi lidne zo le'u sitna zo le'u
    ##   .i no genvla pe `ZOI` vasru zo le'u to `CLL 19.9` .e `CLL 19.10` toi
    ##   .i `is_quoted_next` jarco lo du'u xu kau lo valsi poi lidne cu sitna
    if module.nodes[k].kind != KindNif.Compound: return
    if not module.isTerminal(k):
      for child in module.children(k): module.addCloser(child, closer, is_quoted_next)
      return
    let is_quoting = module.isNamed(k, $Selmaho.Zoi)
    var before: array[2, int] = [k, k]  # le stuna'u be le re jgena poi lidne
    for child in module.children(k):
      if module.nodes[child].kind == KindNif.Literal and before[0] != k:
        let literal = module.text(child)
        if not (is_quoting or is_quoted_next) and literal.isCmavo({Selmaho.Lehu}):
          closer = some(module.nodes[before[0]].number)
        is_quoted_next = is_quoting or literal.isCmavo(QUOTERS)
      before = [before[1], child]

  func addFatal(module: ModuleNif, k: int, closer: Option[int], units: var seq[int]) =
    ## jmina le stuna'u be ro pagbu poi le jgena cu vasru ke'a zi'e poi rinka lo nu lo nu tcidu le
    ##     mulselci'a cu to'e curmi le selci'a ku'o `units`
    ##   .i ku'i zo su poi se lidne le pagbu cu vimcu le pagbu
    ##   .i le pagbu cu du lo pagbu poi le porsi be lo valsi cu to'e curmi ke'a ku'o .a zo si .a zo
    ##       sa poi vimcu no da ku'o .a zo lo'u poi no zo le'u fanmo ke'a
    ##   .i zo lo'u na selfa'o va'o lo nu no zo le'u poi `closer` dunda ke'a se lidne zo lo'u
    ##   .i ki'u bo le porsi be lo valsi cu tcidu zo su poi se lidne zo lo'u ta'i lo valsi poi zo
    ##       lo'u sitna ke'a
    if module.nodes[k].kind != KindNif.Compound or module.isDropped(k): return
    if not module.isNamed(k, TAG_UNREAD):
      for child in module.children(k): module.addFatal(child, closer, units)
      return
    let parts = module.children(k)
    if parts.len == 0: return
    var start = 0  # lo pamoi stuzi pe le pagbu zi'e poi se lidne lo cmene pe le pagbu
    while start < parts.len and module.nodes[parts[start]].kind != KindNif.Number: inc start
    var is_closed = false  # zo le'u selvau le pagbu gi'a se lidne le pagbu
    for n in start ..< parts.len:
      if module.nodes[parts[n]].kind == KindNif.Literal and
          module.text(parts[n]).isCmavo({Selmaho.Lehu}):
        is_closed = true
    if start < parts.len:
      is_closed = is_closed or
        (closer.isSome and closer.get > module.nodes[parts[start]].number)
    let
      is_first = start + 2 < parts.len
      word_first = if is_first: module.text(parts[start+2]) else: ""
      is_eraser = is_first and word_first.isCmavo(ERASERS)
      is_lohu = is_first and word_first.isCmavo({Selmaho.Lohu})
      is_fatal = module.isNamed(parts[0], RefusalText.Stream.spelling) or
        (module.isNamed(parts[0], RefusalText.Construct.spelling) and is_eraser) or
        (module.isNamed(parts[0], RefusalText.Quotation.spelling) and is_lohu and not is_closed)
    if is_fatal: units.add k

  if not nif.startsWith(HEADER):
    return refused(
      none(int), "lo minde poi `nif.nim` cu ciska ke'a cu na krasi le selci'a be fi `NIF`"
    )
  var module: ModuleNif
  try: module = nif.readModule
  except ValueError as error: return refused(none(int), error.msg)

  # zo su poi romoi ne'i lo genja
  #   .i ro jgena poi lidne zo su zvati lo selci'a poi zo su vimcu ke'a
  #   .i ku'i lo pagbu poi lo nu tcidu le mulselci'a cu to'e curmi ke'a stali
  var
    su = DIRECTIVES - 1
    closer = none(int)
    is_quoted_next = false
    fatal: seq[int]
  let roots = module.roots
  for k in DIRECTIVES ..< roots.len:
    if module.isUnit(roots[k], RefusalText.Su.spelling): su = k
    module.addCloser(roots[k], closer, is_quoted_next)
  for k in DIRECTIVES ..< su: module.addFatal(roots[k], closer, fatal)
  var faho = none(int)  # lo stuzi poi zo fa'o poi fanmo le selci'a cu krasi bu'u ke'a
  for k in su + 1 ..< roots.len:
    if faho.isSome or not module.isUnit(roots[k], RefusalText.Faho.spelling): continue
    let parts = module.children(roots[k])
    if parts.len > 1 and module.nodes[parts[1]].kind == KindNif.Number:
      faho = some(module.nodes[parts[1]].number)

  # rapyzba ro pagbu poi lidne zo su gi'e stali
  #   .i ba bo rapyzba ro jgena poi se lidne zo su
  #   .i ro klesi be lo genvla cu se tcidu
  var
    terminals: seq[TerminalNif]
    rebuilt: seq[tuple[tree: Node, span: Slice[int], has_error: bool, reach: int]]
      # `reach`
      #   .i lo stuzi poi se lidne lo romoi valsi pe le jgena .a lo pagbu poi selvi'u gi'e se lidne
      #       le jgena
  for k in 0 ..< fatal.len:
    let first = terminals.len
    try: rebuilt.add (module.toTree(fatal[k], terminals), first ..< terminals.len, true, 0)
    except ValueError as error: return refused(none(int), error.msg)
  for k in su + 1 ..< roots.len:
    let (at, reach) = (roots[k], module.reach(roots[k]))
    if module.isDropped(at):
      if rebuilt.len > 0: rebuilt[^1].reach = max(rebuilt[^1].reach, reach)
      continue
    let first = terminals.len
    try:
      var tree: Node
      module.rebuildRoot(at, is_dropping = true, tree, terminals)
      rebuilt.add (tree, first ..< terminals.len, module.isHoldingError(at), reach)
      for g in first ..< terminals.len:
        if not terminals[g].isRefused: discard terminals[g].terminal.toTerminal
    except ValueError as error: return refused(some(k - DIRECTIVES), error.msg)

  # jmina ro porsi be lo jgena poi vasru no srejge
  #   .i ralte ro jgena poi vasru pa srejge ku'o gi'e na galfi le jgena
  #
  # ni'o va'o lo nu le gerna cu sisti ba lo romoi gerna valsi pe le porsi kei le gerna cu sisti bu'u
  #     zo fa'o poi se lidne le porsi
  #   .i va'o lo drata le gerna cu sisti bu'u lo stuzi poi se lidne lo romoi valsi pe le porsi
  #   .i lo valsi poi selvi'u cu se kancu ji'a
  #   .i le se tcidu poi sinxa ro srera cu sisti ta'i le mintu bu'u lo stuzi poi le selci'a cu fanmo
  #       bu'u ke'a
  var
    trees: seq[Node]
    run: seq[Node]
    span = 0 ..< 0  # lo genvla pe le porsi
    ending = 0  # lo stuzi poi se lidne lo romoi valsi pe le porsi
  for k in 0 .. rebuilt.len:
    if k < rebuilt.len and not rebuilt[k].has_error:
      if run.len == 0: (span, ending) = (rebuilt[k].span, 0)
      span.b = rebuilt[k].span.b
      ending = max(ending, rebuilt[k].reach)
      run.add move(rebuilt[k].tree)
      continue
    if run.len > 0:
      if k == rebuilt.len and faho.isSome: ending = faho.get
      trees.add run.mergedRun(span, terminals, ending)
      run.setLen(0)
    if k < rebuilt.len: trees.add move(rebuilt[k].tree)
  # lo srejge cu zvati lo genja gi'a nenri lo tricu poi vasru lo nenri selci'a
  var is_whole = trees.len == 1 and not trees[0].is_terminal and not trees[0].isBroken
  for m in 0 ..< terminals.len: is_whole = is_whole and not terminals[m].isRefused
  MergeNif(is_merged: true, nif: trees.toNif(LeavesNif(terminals: terminals)), is_whole: is_whole)
